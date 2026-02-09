import CoreLocation

/// A completed ride recording with computed metrics.
/// Contains all breadcrumb points collected during the ride and derives
/// distance, duration, speed, and coordinate arrays for display.
struct RecordedRide: Codable, Identifiable {
    let id: UUID
    let name: String
    let startDate: Date
    let endDate: Date
    let points: [BreadcrumbPoint]

    /// Duration of the ride in seconds.
    var duration: TimeInterval {
        endDate.timeIntervalSince(startDate)
    }

    /// Total distance in meters, calculated from consecutive point-to-point distances.
    /// Filters out points with horizontalAccuracy > 50m to prevent GPS jitter inflation.
    var totalDistance: CLLocationDistance {
        let accuratePoints = points.filter { $0.horizontalAccuracy <= 50 }
        guard accuratePoints.count >= 2 else { return 0 }

        var distance: CLLocationDistance = 0
        for i in 1 ..< accuratePoints.count {
            let prev = CLLocation(
                latitude: accuratePoints[i - 1].latitude,
                longitude: accuratePoints[i - 1].longitude
            )
            let curr = CLLocation(
                latitude: accuratePoints[i].latitude,
                longitude: accuratePoints[i].longitude
            )
            distance += curr.distance(from: prev)
        }
        return distance
    }

    /// Average speed in m/s based on total distance and duration.
    var averageSpeed: Double {
        guard duration > 0 else { return 0 }
        return totalDistance / duration
    }

    /// All breadcrumb points as CLLocationCoordinate2D for map overlay.
    var coordinates: [CLLocationCoordinate2D] {
        points.map { $0.coordinate }
    }
}
