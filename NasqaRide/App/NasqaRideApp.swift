import SwiftUI

@main
struct NasqaRideApp: App {
    @State private var locationService = LocationService()
    @State private var routeService = RouteService()
    @State private var searchService = SearchService()
    @State private var voiceService = VoiceNavigationService()
    @State private var tileCacheService = TileCacheService()
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false

    var body: some Scene {
        WindowGroup {
            if hasCompletedOnboarding {
                MainTabView()
                    .environment(locationService)
                    .environment(routeService)
                    .environment(searchService)
                    .environment(voiceService)
                    .environment(tileCacheService)
            } else {
                OnboardingView(
                    onComplete: { hasCompletedOnboarding = true }
                )
                .environment(locationService)
                .environment(routeService)
                .environment(searchService)
                .environment(voiceService)
                .environment(tileCacheService)
            }
        }
    }
}
