import CoreLocation

/// An imported GPX route with coordinates parsed from a GPX file.
/// Reuses CodableCoordinate from CachedRoute for consistency.
struct ImportedGPXRoute: Codable, Identifiable {
    let id: UUID
    let name: String
    let fileName: String
    let importDate: Date
    let coordinates: [CodableCoordinate]

    /// Converts CodableCoordinate array to CLLocationCoordinate2D for MapKit.
    var clCoordinates: [CLLocationCoordinate2D] {
        coordinates.map { $0.coordinate }
    }
}
