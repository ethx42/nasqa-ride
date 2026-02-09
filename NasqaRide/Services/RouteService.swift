import CoreLocation
import MapKit

/// Provides route calculation, step tracking, off-route detection, and navigation state management.
/// This is the core data layer that search, voice, map display, and offline features wire into.
@Observable
@MainActor
class RouteService {
    // MARK: - Navigation State

    var navigationState: NavigationState = .idle
    var currentRoute: MKRoute?
    var routeSteps: [MKRoute.Step] = []
    var currentStepIndex: Int = 0
    var isCalculating: Bool = false
    var routeError: Error?
    var destination: MKMapItem?
    var destinationName: String = ""

    // MARK: - Off-Route Tracking

    /// Number of consecutive GPS updates where rider is off-route.
    private var offRouteCount: Int = 0

    /// Require 5 consecutive off-route readings before rerouting (~10 seconds at distanceFilter=5).
    static let offRouteConsecutiveThreshold: Int = 5

    /// Prevents multiple simultaneous reroute requests.
    var isRerouting: Bool = false

    // MARK: - Thresholds

    /// Distance in meters from the route polyline before the rider is considered off-route.
    static let offRouteThresholdMeters: CLLocationDistance = 50

    /// Distance in meters from a step endpoint to advance to the next step.
    private static let stepAdvanceThresholdMeters: CLLocationDistance = 30

    /// Distance in meters from the final step endpoint to trigger arrival.
    private static let arrivalThresholdMeters: CLLocationDistance = 50

    // MARK: - Route Calculation

    /// Calculates a route from the origin coordinate to the destination map item using MKDirections.
    /// On success, sets currentRoute, routeSteps, and transitions to .previewing state.
    /// On failure, sets routeError.
    func calculateRoute(from origin: CLLocationCoordinate2D, to destination: MKMapItem) async {
        isCalculating = true
        routeError = nil

        let request = MKDirections.Request()
        request.source = MKMapItem(placemark: MKPlacemark(coordinate: origin))
        request.destination = destination
        request.transportType = .automobile
        request.requestsAlternateRoutes = false

        let directions = MKDirections(request: request)

        do {
            let response = try await directions.calculate()
            if let route = response.routes.first {
                currentRoute = route
                routeSteps = route.steps
                currentStepIndex = 0
                self.destination = destination
                destinationName = destination.name ?? destination.placemark.title ?? "Destination"
                navigationState = .previewing(route: route)
            }
        } catch {
            routeError = error
        }

        isCalculating = false
    }

    // MARK: - Navigation Control

    /// Transitions from previewing to active navigation and persists route for offline use.
    func startNavigation() {
        guard let route = currentRoute else { return }
        navigationState = .navigating(route: route)
        try? saveRouteToCache()
    }

    /// Cancels navigation and resets all state to idle.
    func cancelNavigation() {
        navigationState = .idle
        currentRoute = nil
        routeSteps = []
        currentStepIndex = 0
        isCalculating = false
        routeError = nil
        destination = nil
        destinationName = ""
        offRouteCount = 0
        isRerouting = false
    }

    /// Marks the navigation as arrived at destination.
    func handleArrival() {
        navigationState = .arrived
    }

    // MARK: - Navigation Loop

    /// Main navigation loop method called on every GPS update.
    /// Advances steps, checks off-route status, and triggers rerouting when needed.
    func handleLocationUpdate(currentLocation: CLLocation) async {
        guard case .navigating = navigationState, currentRoute != nil else { return }

        // Advance steps based on current location
        updateNavigationProgress(currentLocation: currentLocation)

        // Check off-route status
        let offRoute = checkOffRoute(currentLocation: currentLocation)
        if offRoute {
            offRouteCount += 1
            if offRouteCount >= Self.offRouteConsecutiveThreshold, !isRerouting {
                await reroute(from: currentLocation)
            }
        } else {
            offRouteCount = 0
        }
    }

    /// Calculates a new route from the current location to the stored destination.
    /// Sets state to rerouting during calculation, then back to navigating on success.
    func reroute(from location: CLLocation) async {
        guard let destination = destination else { return }

        isRerouting = true
        navigationState = .rerouting

        let request = MKDirections.Request()
        request.source = MKMapItem(placemark: MKPlacemark(coordinate: location.coordinate))
        request.destination = destination
        request.transportType = .automobile
        request.requestsAlternateRoutes = false

        let directions = MKDirections(request: request)

        do {
            let response = try await directions.calculate()
            if let route = response.routes.first {
                currentRoute = route
                routeSteps = route.steps
                currentStepIndex = 0
                offRouteCount = 0
                navigationState = .navigating(route: route)
            }
        } catch let error as MKError where error.code == .loadingThrottled {
            // Throttled by Apple -- will retry on next location update cycle after threshold
            print("[RouteService] Reroute throttled by MKDirections, will retry")
        } catch {
            routeError = error
        }

        isRerouting = false
    }

    // MARK: - Step Tracking

    /// Updates navigation progress based on the rider's current location.
    /// Advances to the next step when within 30m of the current step's endpoint.
    /// Triggers arrival when within 50m of the final step's endpoint.
    func updateNavigationProgress(currentLocation: CLLocation) {
        guard !routeSteps.isEmpty,
              currentStepIndex < routeSteps.count else { return }

        let currentStep = routeSteps[currentStepIndex]
        let stepEndpoint = currentStep.polyline.coordinates.last
            ?? currentStep.polyline.coordinate

        let distanceToStepEnd = currentLocation.distance(
            from: CLLocation(
                latitude: stepEndpoint.latitude,
                longitude: stepEndpoint.longitude
            )
        )

        if currentStepIndex < routeSteps.count - 1 {
            // Not the last step: advance when close enough
            if distanceToStepEnd < Self.stepAdvanceThresholdMeters {
                currentStepIndex += 1
            }
        } else {
            // Last step: trigger arrival when close enough
            if distanceToStepEnd < Self.arrivalThresholdMeters {
                handleArrival()
            }
        }
    }

    // MARK: - Distance / ETA Calculations

    /// The current step's instructions (e.g., "Turn left on Main Street").
    var nextInstruction: String {
        guard currentStepIndex < routeSteps.count else { return "" }
        return routeSteps[currentStepIndex].instructions
    }

    /// The distance of the current step (simplified; full implementation would track progress along step polyline).
    var distanceToNextManeuver: CLLocationDistance {
        guard currentStepIndex < routeSteps.count else { return 0 }
        return routeSteps[currentStepIndex].distance
    }

    /// Sum of remaining step distances from the current step onward.
    var remainingDistance: CLLocationDistance {
        guard !routeSteps.isEmpty, currentStepIndex < routeSteps.count else { return 0 }
        return routeSteps[currentStepIndex...].reduce(0.0) { $0 + $1.distance }
    }

    /// Estimated time remaining based on remaining distance relative to total route.
    var estimatedTimeRemaining: TimeInterval {
        guard let route = currentRoute, route.distance > 0 else { return 0 }
        let fraction = remainingDistance / route.distance
        return route.expectedTravelTime * fraction
    }

    // MARK: - Off-Route Detection

    /// Calculates the minimum distance from a location to any segment of the route polyline.
    func distanceFromRoute(location: CLLocation, routePolyline: MKPolyline) -> CLLocationDistance {
        let coords = routePolyline.coordinates
        guard coords.count >= 2 else {
            if let first = coords.first {
                return location.distance(from: CLLocation(
                    latitude: first.latitude,
                    longitude: first.longitude
                ))
            }
            return .greatestFiniteMagnitude
        }

        var minDistance: CLLocationDistance = .greatestFiniteMagnitude

        for i in 0 ..< (coords.count - 1) {
            let segStart = coords[i]
            let segEnd = coords[i + 1]
            let distance = perpendicularDistance(
                point: location.coordinate,
                segmentStart: segStart,
                segmentEnd: segEnd
            )
            minDistance = min(minDistance, distance)
        }

        return minDistance
    }

    /// Returns true if the rider is more than offRouteThresholdMeters from the current route.
    func checkOffRoute(currentLocation: CLLocation) -> Bool {
        guard let route = currentRoute else { return false }
        let distance = distanceFromRoute(
            location: currentLocation,
            routePolyline: route.polyline
        )
        return distance > Self.offRouteThresholdMeters
    }

    // MARK: - Route Caching

    /// Converts the current MKRoute to a CachedRoute for offline persistence.
    /// Returns nil if there is no current route.
    func cacheCurrentRoute() -> CachedRoute? {
        guard let route = currentRoute else { return nil }
        return CachedRoute(
            polylineCoordinates: route.polyline.coordinates.map {
                CodableCoordinate(from: $0)
            },
            steps: route.steps.map { step in
                CachedStep(
                    instructions: step.instructions,
                    distance: step.distance,
                    polylineCoordinates: step.polyline.coordinates.map {
                        CodableCoordinate(from: $0)
                    }
                )
            },
            totalDistance: route.distance,
            expectedTravelTime: route.expectedTravelTime,
            destinationName: destinationName
        )
    }

    // MARK: - Route Persistence

    /// The file URL for cached route JSON in the documents directory.
    private var cachedRouteURL: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
            .appendingPathComponent("cached_route.json")
    }

    /// Encodes the current route to JSON and writes to disk for offline navigation.
    func saveRouteToCache() throws {
        guard let cachedRoute = cacheCurrentRoute() else { return }
        let data = try JSONEncoder().encode(cachedRoute)
        try data.write(to: cachedRouteURL, options: .atomic)
    }

    /// Loads a previously cached route from disk. Returns nil if no cache exists.
    func loadCachedRoute() -> CachedRoute? {
        guard let data = try? Data(contentsOf: cachedRouteURL) else { return nil }
        return try? JSONDecoder().decode(CachedRoute.self, from: data)
    }

    /// Removes the cached route file from disk.
    func deleteCachedRoute() {
        try? FileManager.default.removeItem(at: cachedRouteURL)
    }

    /// Loads the cached route and transitions to offline navigation mode.
    /// Used when connectivity is lost and the rider needs to fall back to cached data.
    func startOfflineNavigation() {
        guard let cachedRoute = loadCachedRoute() else { return }
        navigationState = .offlineNavigating(cachedRoute: cachedRoute)
    }

    // MARK: - Private Helpers

    /// Calculates the perpendicular distance from a point to a line segment using dot product projection.
    /// For the distances involved (50m threshold at non-polar latitudes), the lat/lng approximation is sufficient.
    private func perpendicularDistance(
        point: CLLocationCoordinate2D,
        segmentStart: CLLocationCoordinate2D,
        segmentEnd: CLLocationCoordinate2D
    ) -> CLLocationDistance {
        let pointLoc = CLLocation(latitude: point.latitude, longitude: point.longitude)
        let startLoc = CLLocation(latitude: segmentStart.latitude, longitude: segmentStart.longitude)
        let endLoc = CLLocation(latitude: segmentEnd.latitude, longitude: segmentEnd.longitude)

        let segmentLength = startLoc.distance(from: endLoc)
        guard segmentLength > 0 else {
            return pointLoc.distance(from: startLoc)
        }

        // Project point onto segment using dot product in coordinate space
        let dx = segmentEnd.longitude - segmentStart.longitude
        let dy = segmentEnd.latitude - segmentStart.latitude
        let px = point.longitude - segmentStart.longitude
        let py = point.latitude - segmentStart.latitude

        let t = max(0, min(1, (px * dx + py * dy) / (dx * dx + dy * dy)))

        let closestLat = segmentStart.latitude + t * dy
        let closestLng = segmentStart.longitude + t * dx
        let closestPoint = CLLocation(latitude: closestLat, longitude: closestLng)

        return pointLoc.distance(from: closestPoint)
    }
}

// MARK: - MKPolyline Extension

extension MKPolyline {
    /// Extracts all coordinates from the polyline.
    var coordinates: [CLLocationCoordinate2D] {
        var coords = [CLLocationCoordinate2D](
            repeating: CLLocationCoordinate2D(),
            count: pointCount
        )
        getCoordinates(&coords, range: NSRange(location: 0, length: pointCount))
        return coords
    }
}
