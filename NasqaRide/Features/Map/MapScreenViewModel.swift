import MapKit
import SwiftUI

@Observable
@MainActor
class MapScreenViewModel {
    var cameraPosition: MapCameraPosition = .userLocation(
        followsHeading: true,
        fallback: .automatic
    )
    var selectedMapStyle: MapStyleOption = .standard
    var isFollowingUser: Bool = true
    var showingSearch: Bool = false
    var showingTileDownload: Bool = false
    var isOfflineMode: Bool = false
    var destinationCoordinate: CLLocationCoordinate2D?

    enum MapStyleOption: String, CaseIterable, Identifiable {
        case standard = "Standard"
        case satellite = "Satellite"
        case hybrid = "Hybrid"
        var id: String {
            rawValue
        }
    }

    var mapStyle: MapStyle {
        switch selectedMapStyle {
        case .standard: return .standard(elevation: .realistic)
        case .satellite: return .imagery(elevation: .realistic)
        case .hybrid: return .hybrid(elevation: .realistic)
        }
    }

    func recenterOnUser() {
        cameraPosition = .userLocation(
            followsHeading: true,
            fallback: .automatic
        )
        isFollowingUser = true
    }

    /// Loads the user's default map style preference from UserDefaults
    func loadDefaultMapStyle() {
        let stored = UserDefaults.standard.string(forKey: "defaultMapStyle") ?? "standard"
        switch stored.lowercased() {
        case "satellite": selectedMapStyle = .satellite
        case "hybrid": selectedMapStyle = .hybrid
        default: selectedMapStyle = .standard
        }
    }
}
