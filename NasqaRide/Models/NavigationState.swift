import MapKit

/// Models the full navigation lifecycle from idle through arrival.
/// Used by RouteService to track the current navigation phase.
enum NavigationState {
    case idle
    case searching
    case previewing(route: MKRoute)
    case navigating(route: MKRoute)
    case rerouting
    case offlineNavigating(cachedRoute: CachedRoute)
    case arrived

    /// True when the user is actively in a navigation session (navigating, rerouting, or offline navigating).
    var isActive: Bool {
        switch self {
        case .navigating, .rerouting, .offlineNavigating:
            return true
        default:
            return false
        }
    }

    /// True only when the user is following a route (navigating or offline navigating).
    var isNavigating: Bool {
        switch self {
        case .navigating, .offlineNavigating:
            return true
        default:
            return false
        }
    }
}
