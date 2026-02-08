import CoreLocation

/// A Codable representation of a route for offline navigation.
/// Captures the essential geometry and step data from an MKRoute
/// so navigation can continue without network connectivity.
struct CachedRoute: Codable {
    let polylineCoordinates: [CodableCoordinate]
    let steps: [CachedStep]
    let totalDistance: CLLocationDistance
    let expectedTravelTime: TimeInterval
    let destinationName: String
}

/// A Codable wrapper for CLLocationCoordinate2D.
struct CodableCoordinate: Codable {
    let latitude: Double
    let longitude: Double

    init(latitude: Double, longitude: Double) {
        self.latitude = latitude
        self.longitude = longitude
    }

    init(from coordinate: CLLocationCoordinate2D) {
        self.latitude = coordinate.latitude
        self.longitude = coordinate.longitude
    }

    /// Converts back to a CLLocationCoordinate2D for MapKit usage.
    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
}

/// A Codable representation of a single route step (turn instruction).
struct CachedStep: Codable {
    let instructions: String
    let distance: CLLocationDistance
    let polylineCoordinates: [CodableCoordinate]
}
