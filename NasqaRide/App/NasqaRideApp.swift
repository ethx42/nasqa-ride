import SwiftUI

@main
struct NasqaRideApp: App {
    @State private var locationService = LocationService()

    var body: some Scene {
        WindowGroup {
            MainTabView()
                .environment(locationService)
        }
    }
}
