import SwiftUI

@main
struct NasqaRideApp: App {
    @State private var locationService = LocationService()
    @State private var routeService = RouteService()
    @State private var searchService = SearchService()
    @State private var voiceService = VoiceNavigationService()
    @State private var tileCacheService = TileCacheService()
    @State private var rideRecordingService = RideRecordingService()
    @State private var gpxService = GPXService()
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
                    .environment(rideRecordingService)
                    .environment(gpxService)
            } else {
                OnboardingView(
                    onComplete: { hasCompletedOnboarding = true }
                )
                .environment(locationService)
                .environment(routeService)
                .environment(searchService)
                .environment(voiceService)
                .environment(tileCacheService)
                .environment(rideRecordingService)
                .environment(gpxService)
            }
        }
    }
}
