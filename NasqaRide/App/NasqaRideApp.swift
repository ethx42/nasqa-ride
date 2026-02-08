import SwiftUI

@main
struct NasqaRideApp: App {
    @State private var locationService = LocationService()
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false

    var body: some Scene {
        WindowGroup {
            if hasCompletedOnboarding {
                MainTabView()
                    .environment(locationService)
            } else {
                OnboardingView(
                    onComplete: { hasCompletedOnboarding = true }
                )
                .environment(locationService)
            }
        }
    }
}
