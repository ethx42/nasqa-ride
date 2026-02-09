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
    @State private var mediaPlaybackService = MediaPlaybackService()
    @State private var callObserverService = CallObserverService()
    @State private var contactsService = ContactsService()
    @State private var spotifyService = SpotifyService()
    @State private var screenLockService = ScreenLockService()
    @State private var themeManager = ThemeManager()
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            Group {
                if hasCompletedOnboarding {
                    MainTabView()
                } else {
                    OnboardingView(
                        onComplete: { hasCompletedOnboarding = true }
                    )
                }
            }
            .nightModeFilter(isEnabled: themeManager.isNightModeEnabled)
            .environment(themeManager)
            .environment(locationService)
            .environment(routeService)
            .environment(searchService)
            .environment(voiceService)
            .environment(tileCacheService)
            .environment(rideRecordingService)
            .environment(gpxService)
            .environment(mediaPlaybackService)
            .environment(callObserverService)
            .environment(contactsService)
            .environment(spotifyService)
            .environment(screenLockService)
            .onOpenURL { url in
                spotifyService.handleOpenURL(url)
            }
            .onChange(of: scenePhase) { _, newPhase in
                switch newPhase {
                case .active:
                    spotifyService.connect()
                case .inactive, .background:
                    spotifyService.disconnect()
                @unknown default:
                    break
                }
            }
            .task {
                // Start brightness monitoring for auto high-contrast mode
                themeManager.startMonitoring()
                // Wire SpotifyService into MediaPlaybackService for dual-source routing
                mediaPlaybackService.configureSpotify(spotifyService)
                // Recover any interrupted recording from a previous session
                if let recovered = rideRecordingService.recoverInterruptedRecording() {
                    rideRecordingService.recordedRides.append(recovered)
                }
                // Pre-load ride and GPX data
                rideRecordingService.loadRides()
                gpxService.loadImportedRoutes()

                // Wire CallObserverService -> ContactsService for deferred outgoing call records.
                // RecentCall entries are only created when a call actually connects, not when
                // the user taps the call button.
                callObserverService.onOutgoingCallConnected = { [contactsService] phoneNumber, contactName in
                    Task { @MainActor in
                        contactsService.recordOutgoingCall(phoneNumber: phoneNumber, contactName: contactName)
                    }
                }
            }
        }
    }
}
