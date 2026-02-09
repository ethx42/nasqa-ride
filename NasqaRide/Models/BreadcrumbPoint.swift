import CoreLocation

/// A single GPS breadcrumb point captured during ride recording.
/// Contains the essential location data needed for route playback and analysis.
struct BreadcrumbPoint: Codable {
    let latitude: Double
    let longitude: Double
    let altitude: Double
    let timestamp: Date
    let speed: Double // m/s from CLLocation
    let horizontalAccuracy: Double

    /// Creates a BreadcrumbPoint from a CLLocation.
    init(from location: CLLocation) {
        latitude = location.coordinate.latitude
        longitude = location.coordinate.longitude
        altitude = location.altitude
        timestamp = location.timestamp
        speed = location.speed
        horizontalAccuracy = location.horizontalAccuracy
    }

    /// Memberwise initializer for testing and manual construction.
    init(latitude: Double, longitude: Double, altitude: Double,
         timestamp: Date, speed: Double, horizontalAccuracy: Double)
    {
        self.latitude = latitude
        self.longitude = longitude
        self.altitude = altitude
        self.timestamp = timestamp
        self.speed = speed
        self.horizontalAccuracy = horizontalAccuracy
    }

    /// Converts to CLLocationCoordinate2D for MapKit usage.
    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
}
