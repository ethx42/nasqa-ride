# Phase 1: Foundation & Location - Research

**Researched:** 2026-02-08
**Domain:** SwiftUI app skeleton, CoreLocation, MapKit, glove-friendly UI, permission UX
**Confidence:** HIGH

## Summary

Phase 1 builds the app skeleton: a 5-screen swipeable navigation shell, live GPS location on a map with heading-following rotation, a permission/onboarding flow, and the glove-friendly design system foundation. This research focuses on HOW to implement these specific pieces and in what order -- the project-level research (STACK.md, ARCHITECTURE.md, PITFALLS.md) already covers WHY decisions were made.

The critical discovery is that **SwiftUI's native Map view (iOS 17+) is sufficient for Phase 1**. The native `Map` supports `MapCameraPosition.userLocation(followsHeading: true, fallback:)`, `.mapStyle()` for standard/imagery/hybrid switching, built-in `mapControls` (compass, user location button, scale), and `UserAnnotation()`. The `MKMapView` via `UIViewRepresentable` approach is only needed starting Phase 2 when tile overlays are required. This significantly simplifies Phase 1 implementation.

The build order should be: (1) Xcode project + Info.plist, (2) SwiftUI TabView paged shell with 5 placeholder screens, (3) LocationService with CLLocationManager delegate, (4) Map screen with native SwiftUI Map, (5) Permission/onboarding flow, (6) Glove-friendly design system components, (7) Map style switching + heading rotation, (8) Background location setup.

**Primary recommendation:** Start with the SwiftUI paged TabView shell and LocationService, then layer in the native SwiftUI Map. Defer UIViewRepresentable MKMapView wrapping to Phase 2 when tile overlays are needed.

## Standard Stack

Phase 1 uses only Apple system frameworks -- no third-party dependencies needed yet.

### Core
| Library | Version | Purpose | Why Standard |
|---------|---------|---------|--------------|
| SwiftUI | iOS 17+ (system) | UI framework -- all views, navigation, layout | Apple's declarative UI framework. TabView page style, @Observable, MapKit integration all built in. |
| MapKit | iOS 17+ (system) | Native SwiftUI Map view with MapContentBuilder | iOS 17 rebuilt MapKit for SwiftUI. Supports mapStyle, mapControls, MapCameraPosition, UserAnnotation. |
| CoreLocation | iOS 17+ (system) | GPS location, heading, authorization | CLLocationManager delegate pattern for reliable background location. Battle-tested. |

### Supporting
| Library | Version | Purpose | When to Use |
|---------|---------|---------|-------------|
| SF Symbols | 5+ (system) | Icons for UI (location, settings, music, etc.) | All screen icons, button icons, empty state illustrations |
| UIKit (UIPageControl) | System | Page indicator appearance customization | Only for customizing TabView page dots color via UIPageControl.appearance() |

### Not Needed in Phase 1
| Library | Why Deferred |
|---------|-------------|
| GRDB.swift | GPS breadcrumb recording is Phase 3 |
| SwiftData | User data persistence is Phase 3 |
| MKMapView/UIViewRepresentable | Tile overlays needed in Phase 2, not Phase 1. Native SwiftUI Map covers Phase 1 needs. |
| Spotify SDK / MusicKit | Media controls are Phase 4 |
| AVFoundation | Audio session management is Phase 2/4 |

**Installation:**
```bash
# Phase 1 requires NO external dependencies
# All functionality comes from Apple system frameworks:
# import SwiftUI
# import MapKit
# import CoreLocation
```

## Architecture Patterns

### Phase 1 Project Structure
```
NasqaRide/
+-- App/
|   +-- NasqaRideApp.swift              # @main, creates services, injects via .environment()
|
+-- Features/
|   +-- Onboarding/
|   |   +-- OnboardingView.swift        # First-run welcome + vibration warning + permission explanation
|   |   +-- OnboardingViewModel.swift   # Tracks onboarding state, triggers permission requests
|   |
|   +-- Map/
|   |   +-- MapScreenView.swift         # Map screen with native SwiftUI Map
|   |   +-- MapScreenViewModel.swift    # Camera position, map style, heading mode state
|   |
|   +-- Placeholder/
|   |   +-- MusicPlaceholderView.swift  # "Coming soon" empty state for Music screen
|   |   +-- CallsPlaceholderView.swift  # "Coming soon" empty state for Calls screen
|   |   +-- StatsPlaceholderView.swift  # "Coming soon" empty state for Stats screen
|   |
|   +-- Settings/
|       +-- SettingsView.swift          # Basic settings (map style default, about, vibration warning link)
|       +-- SettingsViewModel.swift     # @AppStorage-backed preferences
|
+-- Services/
|   +-- LocationService.swift           # CLLocationManager delegate wrapper, @Observable
|
+-- Navigation/
|   +-- MainTabView.swift               # TabView with .page style, 5 screens
|   +-- PageIndicatorView.swift         # Custom page indicator dots (glove-visible)
|
+-- UI/
|   +-- Components/
|   |   +-- GloveButton.swift           # 60pt+ minimum touch target button
|   |   +-- GloveFriendlyModifier.swift # ViewModifier for applying minimum touch targets
|   |   +-- ScreenHeaderView.swift      # Consistent screen title/header
|   |
|   +-- Theme/
|       +-- NasqaTheme.swift            # Colors, spacing constants, touch target sizes
|       +-- Typography.swift            # Font scale for glove-friendly readability
|
+-- Resources/
    +-- Assets.xcassets                 # Colors, app icon
    +-- Info.plist                      # Permission strings, background modes
```

### Pattern 1: Native SwiftUI Map with MapCameraPosition (Phase 1 approach)

**What:** Use SwiftUI's native `Map` view with `MapCameraPosition` binding for camera control, `.mapStyle()` for view switching, and `mapControls` for compass/user location button. No UIViewRepresentable wrapping needed in Phase 1.

**When to use:** Phase 1 only. Switch to MKMapView via UIViewRepresentable in Phase 2 when tile overlays are required.

**Why this matters:** Dramatically simplifies Phase 1. The native Map handles user location display, heading following, map style switching, and built-in controls without any UIKit bridging.

**Example:**
```swift
// Source: Apple MapKit for SwiftUI docs + swiftwithmajid.com/2023/12/12/mastering-mapkit-in-swiftui-camera/
import SwiftUI
import MapKit

@Observable
@MainActor
class MapScreenViewModel {
    var cameraPosition: MapCameraPosition = .userLocation(
        followsHeading: true,
        fallback: .automatic
    )
    var selectedMapStyle: MapStyleOption = .standard
    var isFollowingUser: Bool = true

    enum MapStyleOption: String, CaseIterable, Identifiable {
        case standard = "Standard"
        case satellite = "Satellite"
        case hybrid = "Hybrid"
        var id: String { rawValue }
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
}

struct MapScreenView: View {
    @State private var viewModel = MapScreenViewModel()
    @Environment(LocationService.self) private var locationService

    var body: some View {
        ZStack {
            Map(position: $viewModel.cameraPosition) {
                UserAnnotation()
            }
            .mapStyle(viewModel.mapStyle)
            .mapControls {
                MapCompass()
                MapScaleView()
            }

            // Map style picker overlay (glove-friendly)
            VStack {
                Spacer()
                HStack {
                    Spacer()
                    mapStylePicker
                    recenterButton
                }
                .padding()
            }
        }
    }

    private var mapStylePicker: some View {
        // Segmented picker for map style
        Picker("Map Style", selection: $viewModel.selectedMapStyle) {
            ForEach(MapScreenViewModel.MapStyleOption.allCases) { style in
                Text(style.rawValue).tag(style)
            }
        }
        .pickerStyle(.segmented)
        .frame(maxWidth: 240)
    }

    private var recenterButton: some View {
        GloveButton(action: { viewModel.recenterOnUser() }) {
            Image(systemName: "location.fill")
        }
    }
}
```

**Confidence:** HIGH -- `MapCameraPosition.userLocation(followsHeading:fallback:)`, `.mapStyle()`, and `mapControls` are all verified in Apple's iOS 17 MapKit documentation and multiple authoritative tutorials.

### Pattern 2: LocationService with CLLocationManager Delegate Bridge

**What:** A single `@Observable` service class that wraps CLLocationManager, handles all delegate callbacks, manages authorization state, and publishes location/heading data reactively for SwiftUI consumption.

**When to use:** Created at app launch, injected via SwiftUI `.environment()`, consumed by any screen that needs location data.

**Example:**
```swift
// Source: Apple CLLocationManagerDelegate docs + advancedswift.com/user-location-in-swift
import CoreLocation
import SwiftUI

@Observable
class LocationService: NSObject, CLLocationManagerDelegate {
    // Published state for SwiftUI
    var currentLocation: CLLocation?
    var currentHeading: CLHeading?
    var authorizationStatus: CLAuthorizationStatus = .notDetermined
    var locationError: Error?

    // Computed convenience
    var isAuthorized: Bool {
        authorizationStatus == .authorizedWhenInUse || authorizationStatus == .authorizedAlways
    }
    var hasAlwaysPermission: Bool {
        authorizationStatus == .authorizedAlways
    }
    var isDenied: Bool {
        authorizationStatus == .denied
    }

    private let manager = CLLocationManager()

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
        manager.activityType = .automotiveNavigation
        manager.distanceFilter = 10 // meters -- reduces update frequency for battery
    }

    // MARK: - Permission Requests

    func requestWhenInUsePermission() {
        manager.requestWhenInUseAuthorization()
    }

    func requestAlwaysPermission() {
        manager.requestAlwaysAuthorization()
    }

    // MARK: - Location Tracking

    func startTracking() {
        guard isAuthorized else { return }
        manager.startUpdatingLocation()
        manager.startUpdatingHeading()
    }

    func stopTracking() {
        manager.stopUpdatingLocation()
        manager.stopUpdatingHeading()
    }

    func enableBackgroundUpdates() {
        manager.allowsBackgroundLocationUpdates = true
        manager.showsBackgroundLocationIndicator = true
        manager.pausesLocationUpdatesAutomatically = true
    }

    func disableBackgroundUpdates() {
        manager.allowsBackgroundLocationUpdates = false
    }

    // MARK: - CLLocationManagerDelegate

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        authorizationStatus = manager.authorizationStatus
        if isAuthorized {
            startTracking()
        }
    }

    func locationManager(_ manager: CLLocationManager,
                         didUpdateLocations locations: [CLLocation]) {
        currentLocation = locations.last
    }

    func locationManager(_ manager: CLLocationManager,
                         didUpdateHeading newHeading: CLHeading) {
        currentHeading = newHeading
    }

    func locationManager(_ manager: CLLocationManager,
                         didFailWithError error: Error) {
        locationError = error
    }
}
```

**Confidence:** HIGH -- CLLocationManager delegate pattern is the most documented iOS pattern. This specific structure combines Apple docs, Hacking with Swift, and the ARCHITECTURE.md recommendation.

### Pattern 3: TabView with Page Style for 5-Screen Navigation

**What:** Use SwiftUI `TabView` with `.tabViewStyle(.page)` for the primary swipeable interface. Five full-screen pages: Map, Music, Calls, Stats, Settings. Custom page indicators sized for glove visibility.

**When to use:** Root navigation container for the entire app.

**Example:**
```swift
// Source: hackingwithswift.com TabView page style + codewithchris.com page control
struct MainTabView: View {
    @State private var selectedScreen: Int = 0  // Start on Map
    @Environment(LocationService.self) private var locationService

    var body: some View {
        ZStack {
            TabView(selection: $selectedScreen) {
                MapScreenView()
                    .tag(0)

                MusicPlaceholderView()
                    .tag(1)

                CallsPlaceholderView()
                    .tag(2)

                StatsPlaceholderView()
                    .tag(3)

                SettingsView()
                    .tag(4)
            }
            .tabViewStyle(.page(indexDisplayMode: .never))  // Hide default dots
            .ignoresSafeArea()

            // Custom glove-visible page indicator
            VStack {
                PageIndicatorView(
                    totalPages: 5,
                    currentPage: selectedScreen,
                    labels: ["Map", "Music", "Calls", "Stats", "Settings"]
                )
                .padding(.top, 8)
                Spacer()
            }
        }
    }
}
```

**Confidence:** HIGH -- TabView with `.page` style is well-documented by Apple and multiple authoritative sources. The pattern of hiding default indicators and replacing with custom ones is a standard approach.

### Pattern 4: @Observable ViewModel with @State Ownership

**What:** Each screen's ViewModel is an `@Observable` class held by the View via `@State`. Services are injected from the environment. The ViewModel coordinates between user actions and services.

**When to use:** Every screen (MapScreenViewModel, OnboardingViewModel, SettingsViewModel).

**Confidence:** HIGH -- This is the iOS 17+ standard per Apple docs and ARCHITECTURE.md.

### Pattern 5: ContentUnavailableView for Phase 1 Empty Screens

**What:** Use `ContentUnavailableView` (iOS 17+) for the Music, Calls, and Stats placeholder screens. This is Apple's built-in empty state component with icon, title, and description.

**When to use:** Phase 1 placeholder screens that will gain real content in later phases.

**Example:**
```swift
// Source: avanderlee.com/swiftui/contentunavailableview-handling-empty-states/
struct MusicPlaceholderView: View {
    var body: some View {
        ContentUnavailableView(
            "Music Controls",
            systemImage: "music.note",
            description: Text("Control your music while riding.\nComing in a future update.")
        )
    }
}

struct CallsPlaceholderView: View {
    var body: some View {
        ContentUnavailableView(
            "Call Management",
            systemImage: "phone.fill",
            description: Text("Manage calls with glove-friendly controls.\nComing in a future update.")
        )
    }
}

struct StatsPlaceholderView: View {
    var body: some View {
        ContentUnavailableView(
            "Ride Statistics",
            systemImage: "chart.bar.fill",
            description: Text("Track your rides and view statistics.\nComing in a future update.")
        )
    }
}
```

**Confidence:** HIGH -- ContentUnavailableView is Apple's official iOS 17+ empty state component. Verified via Apple docs and SwiftLee.

### Anti-Patterns to Avoid

- **Wrapping MKMapView in UIViewRepresentable for Phase 1:** The native SwiftUI Map covers all Phase 1 requirements (user location, heading following, map styles, controls). Adding UIViewRepresentable complexity is premature -- save it for Phase 2 when tile overlays are needed.
- **Requesting Always permission on first launch:** Start with WhenInUse. Upgrade to Always only when user starts their first ride (Phase 3). See Permission Flow section.
- **Starting location updates immediately on app launch:** Only start after permission is granted AND user is on the map screen. Unnecessary background GPS wastes battery.
- **Using ObservableObject instead of @Observable:** iOS 17+ target means we use the modern @Observable macro exclusively. It is more performant and eliminates @Published boilerplate.
- **Creating LocationService as a local @State in a View:** LocationService must outlive any single view. Create it in the @main App struct and inject via .environment().

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| Map view with location tracking | Custom MKMapView wrapper | SwiftUI `Map` with `MapCameraPosition.userLocation(followsHeading:)` | Native SwiftUI Map handles heading, user location, map styles, and controls. UIViewRepresentable adds unnecessary complexity in Phase 1. |
| Page indicator dots | Custom UIPageControl wrapper | `TabView(.page)` with hidden default + custom SwiftUI dot indicators | TabView handles all paging physics. Custom dots are just a simple HStack of circles. |
| Empty state screens | Custom "coming soon" views | `ContentUnavailableView` | Apple's built-in iOS 17+ component with icon + title + description. Consistent with system design. |
| Location permission state machine | Manual state tracking with flags | `CLLocationManager.authorizationStatus` + `locationManagerDidChangeAuthorization` delegate | The delegate fires on every status change including initial state. No manual tracking needed. |
| Map style enum | Extending MapStyle with Equatable | Create a custom `MapStyleOption` enum that maps to `MapStyle` | MapStyle does not conform to Equatable. Use a simple enum with a computed property that returns the right MapStyle. |
| Settings persistence | Custom UserDefaults wrapper | `@AppStorage` property wrapper | SwiftUI's built-in persistence for simple key-value settings. Automatic binding to views. |

**Key insight:** Phase 1 is exclusively Apple frameworks. Every problem has a system solution. The temptation is to over-engineer with UIKit bridges and custom controls -- resist it. Phase 2 is where custom solutions become necessary (tile overlays, offline maps).

## Common Pitfalls

### Pitfall 1: Starting with UIViewRepresentable MKMapView when Native Map Suffices

**What goes wrong:** Developer wraps MKMapView in UIViewRepresentable from day one based on project-level research that says "UIViewRepresentable for MKMapView -- SwiftUI's native Map lacks tile overlay support." This is true for Phase 2+, but Phase 1 does not need tile overlays.
**Why it happens:** Project-level research correctly flags the tile overlay limitation but doesn't distinguish between phases. Phase 1 needs: user location on map, heading following, map style switching. The native SwiftUI Map does all of this.
**How to avoid:** Use native SwiftUI `Map` with `MapCameraPosition` for Phase 1. Plan to migrate to MKMapView UIViewRepresentable in Phase 2 when tile overlays are added. This keeps Phase 1 simple and lets the developer learn SwiftUI fundamentals before tackling UIKit bridging.
**Warning signs:** If you find yourself writing `makeUIView`, `updateUIView`, `Coordinator` in Phase 1, you are over-engineering.

### Pitfall 2: Permission Dialog Firing Before User Understands Why

**What goes wrong:** App calls `requestWhenInUseAuthorization()` immediately on launch or in `onAppear`. User sees the system dialog with no context, selects "Don't Allow", and is permanently stuck without location. The app shows a blank map.
**Why it happens:** Developer puts the permission request in `LocationService.init()` or the Map screen's `onAppear`. iOS fires the system dialog instantly.
**How to avoid:** Show a custom pre-permission screen FIRST (OnboardingView) that explains: "Nasqa Ride needs your location to show you on the map and navigate your rides." Include a big "Enable Location" button. Only call `requestWhenInUseAuthorization()` when the user taps that button. If denied, show a recovery screen with a button to open Settings.
**Warning signs:** System permission dialog appears before any app content is visible.

### Pitfall 3: TabView Page Style Losing State on Swipe

**What goes wrong:** The Map screen's state (zoom level, camera position, tracking mode) resets every time the user swipes away and back.
**Why it happens:** If the Map view recreates its ViewModel on every appearance, state is lost. TabView with .page style keeps pages in memory, but if @State is improperly scoped, it can reinitialize.
**How to avoid:** The MapScreenViewModel must be created ONCE and held by the parent (MainTabView) or injected via environment. Use `@State private var mapVM = MapScreenViewModel()` at the MainTabView level and pass it down, or use the pattern of creating it in `@State` in the View that owns the TabView.
**Warning signs:** Map zoom/position resets when swiping back to the map screen.

### Pitfall 4: Heading Updates Without Permission

**What goes wrong:** `startUpdatingHeading()` called before location authorization is granted. On some devices this silently fails; on others it works but the map shows the heading arrow without a user location dot, creating a confusing UX.
**How to avoid:** Only call `startUpdatingHeading()` after `locationManagerDidChangeAuthorization` confirms `.authorizedWhenInUse` or `.authorizedAlways`. Gate heading updates behind the same authorization check as location updates.
**Warning signs:** Compass/heading arrow visible but no user location dot on the map.

### Pitfall 5: Ignoring Location Accuracy for Battery in Phase 1

**What goes wrong:** Developer sets `kCLLocationAccuracyBestForNavigation` and `distanceFilter = 0` (every movement triggers an update). Battery drains rapidly even in Phase 1 with just map display (no active navigation).
**Why it happens:** Phase 1 only shows the user's position on a map -- it does not need navigation-grade accuracy. But the developer copies settings from a navigation tutorial.
**How to avoid:** For Phase 1 map display: `desiredAccuracy = kCLLocationAccuracyBest` (NOT `BestForNavigation`) and `distanceFilter = 10` (meters). `BestForNavigation` activates additional sensors and is only needed during active turn-by-turn guidance (Phase 2).
**Warning signs:** Location updates firing more than once per second while the user is stationary.

### Pitfall 6: Background Location Enabled Before It Is Needed

**What goes wrong:** Developer enables `allowsBackgroundLocationUpdates = true` in Phase 1, triggering the background location indicator and draining battery when the app is backgrounded. Phase 1 has no background location use case.
**How to avoid:** In Phase 1, do NOT set `allowsBackgroundLocationUpdates = true`. Only enable background updates in Phase 3 when ride recording is implemented. Phase 1 should stop location updates when the app enters background (via `scenePhase` observation).
**Warning signs:** Blue location indicator pill in the status bar when the app is in the background.

## Code Examples

### App Entry Point with Service Injection
```swift
// NasqaRideApp.swift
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
```

### Custom Page Indicator (Glove-Visible)
```swift
struct PageIndicatorView: View {
    let totalPages: Int
    let currentPage: Int
    let labels: [String]

    var body: some View {
        HStack(spacing: 16) {
            ForEach(0..<totalPages, id: \.self) { index in
                VStack(spacing: 4) {
                    Circle()
                        .fill(index == currentPage ? Color.accentColor : Color.gray.opacity(0.5))
                        .frame(width: 12, height: 12)  // Larger than default 7pt dots
                    if index == currentPage {
                        Text(labels[index])
                            .font(.caption2)
                            .fontWeight(.bold)
                    }
                }
            }
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
        .background(.ultraThinMaterial, in: Capsule())
    }
}
```

### Glove-Friendly Button Component
```swift
struct GloveButton<Label: View>: View {
    let action: () -> Void
    @ViewBuilder let label: () -> Label

    var body: some View {
        Button(action: action) {
            label()
                .frame(minWidth: 60, minHeight: 60)  // 60pt = ~21mm at @2x, 16mm at @3x
                .contentShape(Rectangle())
        }
        .buttonStyle(GloveButtonStyle())
    }
}

struct GloveButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(configuration.isPressed ? Color.accentColor.opacity(0.3) : Color(.systemGray5))
            )
            .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
    }
}

// ViewModifier for making any view glove-friendly
struct GloveFriendlyModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .frame(minWidth: 60, minHeight: 60)
            .contentShape(Rectangle())
    }
}

extension View {
    func gloveFriendly() -> some View {
        modifier(GloveFriendlyModifier())
    }
}
```

### Onboarding View with Pre-Permission and Vibration Warning
```swift
struct OnboardingView: View {
    let onComplete: () -> Void
    @Environment(LocationService.self) private var locationService
    @State private var currentStep = 0

    var body: some View {
        TabView(selection: $currentStep) {
            // Step 0: Welcome
            welcomeStep.tag(0)

            // Step 1: Vibration Warning
            vibrationWarningStep.tag(1)

            // Step 2: Location Permission
            locationPermissionStep.tag(2)
        }
        .tabViewStyle(.page(indexDisplayMode: .always))
        .indexViewStyle(.page(backgroundDisplayMode: .always))
    }

    private var welcomeStep: some View {
        VStack(spacing: 32) {
            Image(systemName: "motorcycle")
                .font(.system(size: 80))
                .foregroundStyle(.accent)
            Text("Welcome to Nasqa Ride")
                .font(.largeTitle.bold())
            Text("Your glove-friendly motorcycle companion")
                .font(.title3)
                .foregroundStyle(.secondary)
            GloveButton(action: { currentStep = 1 }) {
                Text("Get Started")
                    .font(.headline)
            }
        }
        .padding(32)
    }

    private var vibrationWarningStep: some View {
        VStack(spacing: 24) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 60))
                .foregroundStyle(.orange)
            Text("Vibration Warning")
                .font(.title.bold())
            Text("Mounting your iPhone on motorcycle handlebars can damage the camera's optical image stabilization system due to engine vibrations.")
                .multilineTextAlignment(.center)
            Text("Apple recommends using a vibration-dampening mount.")
                .font(.callout)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Link("Read Apple's Official Warning",
                 destination: URL(string: "https://support.apple.com/en-us/102175")!)
                .font(.callout)
            GloveButton(action: { currentStep = 2 }) {
                Text("I Understand")
                    .font(.headline)
            }
        }
        .padding(32)
    }

    private var locationPermissionStep: some View {
        VStack(spacing: 24) {
            Image(systemName: "location.fill")
                .font(.system(size: 60))
                .foregroundStyle(.blue)
            Text("Location Access")
                .font(.title.bold())
            Text("Nasqa Ride needs your precise location to show you on the map and navigate your rides.")
                .multilineTextAlignment(.center)

            if locationService.isDenied {
                // Recovery path: permission was denied
                Text("Location access was denied. Please enable it in Settings to use Nasqa Ride.")
                    .foregroundStyle(.red)
                    .multilineTextAlignment(.center)
                GloveButton(action: openSettings) {
                    Text("Open Settings")
                        .font(.headline)
                }
            } else if locationService.isAuthorized {
                // Permission already granted
                GloveButton(action: onComplete) {
                    Text("Continue to Map")
                        .font(.headline)
                }
            } else {
                // Request permission
                GloveButton(action: {
                    locationService.requestWhenInUsePermission()
                }) {
                    Text("Enable Location")
                        .font(.headline)
                }
            }
        }
        .padding(32)
        .onChange(of: locationService.authorizationStatus) { _, newStatus in
            if newStatus == .authorizedWhenInUse || newStatus == .authorizedAlways {
                // Short delay then complete onboarding
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    onComplete()
                }
            }
        }
    }

    private func openSettings() {
        if let url = URL(string: UIApplication.openSettingsURLString) {
            UIApplication.shared.open(url)
        }
    }
}
```

### Settings View (Phase 1 - Basic)
```swift
struct SettingsView: View {
    @AppStorage("defaultMapStyle") private var defaultMapStyle = "standard"
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = true

    var body: some View {
        NavigationStack {
            List {
                Section("Map") {
                    Picker("Default Map Style", selection: $defaultMapStyle) {
                        Text("Standard").tag("standard")
                        Text("Satellite").tag("satellite")
                        Text("Hybrid").tag("hybrid")
                    }
                }

                Section("Safety") {
                    Link(destination: URL(string: "https://support.apple.com/en-us/102175")!) {
                        Label("Vibration Warning", systemImage: "exclamationmark.triangle")
                    }
                }

                Section("About") {
                    LabeledContent("Version", value: "1.0.0")
                    Button("Show Onboarding Again") {
                        hasCompletedOnboarding = false
                    }
                }
            }
            .navigationTitle("Settings")
        }
    }
}
```

## Build Order

The recommended implementation sequence with dependency rationale:

### Step 1: Xcode Project Setup (no dependencies)
- Create Xcode project: iOS App, SwiftUI, Swift
- Set deployment target: iOS 17.0
- Configure Info.plist: `NSLocationWhenInUseUsageDescription`, `NSLocationAlwaysAndWhenInUseUsageDescription`
- Add background mode capability: `location` (but do NOT enable in code yet)
- Create folder structure per Architecture Patterns above
- Create NasqaTheme.swift with spacing/sizing constants

### Step 2: TabView Shell + Placeholder Screens (no dependencies)
- Build MainTabView with `.tabViewStyle(.page)`
- Create 5 placeholder views (simple Text or ContentUnavailableView)
- Build custom PageIndicatorView
- Verify swipe navigation works between all 5 screens

### Step 3: LocationService (depends on: Info.plist from Step 1)
- Build LocationService class with CLLocationManager delegate
- Implement authorization request methods
- Implement location + heading update handlers
- Wire into NasqaRideApp.swift via `.environment()`
- Test permission flow in simulator and on device

### Step 4: Onboarding Flow (depends on: LocationService from Step 3)
- Build OnboardingView with 3 steps: Welcome, Vibration Warning, Location Permission
- Track onboarding completion with `@AppStorage`
- Handle all authorization states: notDetermined, denied, authorizedWhenInUse
- Include Settings redirect for denied state

### Step 5: Map Screen (depends on: LocationService from Step 3, TabView from Step 2)
- Build MapScreenView with native SwiftUI Map
- Set up MapCameraPosition.userLocation(followsHeading: true)
- Add UserAnnotation() for user location dot
- Add mapControls: MapCompass, MapScaleView
- Verify map shows user location with heading arrow

### Step 6: Glove-Friendly Design System (parallel with Steps 4-5)
- Build GloveButton component with 60pt+ touch targets
- Build GloveFriendlyModifier
- Create NasqaTheme with sizing constants
- Apply to all existing screens
- Test with thick gloves on physical device

### Step 7: Map Style Switching + Map Enhancements (depends on: Map Screen from Step 5)
- Add MapStyleOption enum with standard/satellite/hybrid
- Add glove-friendly style picker overlay on map
- Add recenter-on-user button
- Implement heading-following toggle
- Test all three map styles

### Step 8: Settings + Polish (depends on: all previous steps)
- Build Settings screen with map style default, vibration warning link, about section
- Replace remaining placeholder content
- Empty state screens with ContentUnavailableView for Music/Calls/Stats
- Final integration testing

### Dependency Graph
```
Step 1 (Project Setup)
    |
    +-> Step 2 (TabView Shell)
    |       |
    +-> Step 3 (LocationService) --+
            |                       |
            +-> Step 4 (Onboarding) |
            |                       |
            +-> Step 5 (Map Screen)-+
            |                       |
            +-> Step 6 (Design System) -- parallel with 4,5
                                    |
                                    +-> Step 7 (Map Styles)
                                    |
                                    +-> Step 8 (Settings + Polish)
```

## Permission Flow

### Progressive Authorization Strategy

Phase 1 requests **When In Use** permission only. **Always** permission is deferred to Phase 3 (ride recording).

**Flow:**
1. App launches. First-run check: show Onboarding if `hasCompletedOnboarding == false`.
2. Onboarding Step 1: Welcome screen. No permissions requested.
3. Onboarding Step 2: Vibration warning. No permissions requested.
4. Onboarding Step 3: Location explanation. Custom screen explains WHY location is needed. User taps "Enable Location" button.
5. System dialog appears: `requestWhenInUseAuthorization()`.
6. If user grants: `locationManagerDidChangeAuthorization` fires with `.authorizedWhenInUse`. Onboarding completes. Map shows user location.
7. If user denies: Show recovery UI with "Open Settings" button.
8. If user selects "Allow Once": Same flow as WhenInUse but permission reverts after app suspension. The delegate will fire with `.authorizedWhenInUse` initially, then `.notDetermined` or `.denied` later.

**Authorization states to handle:**
| Status | UI State | Action |
|--------|----------|--------|
| `.notDetermined` | Onboarding permission step | Show explanation + "Enable Location" button |
| `.restricted` | Disabled state | Show message: "Location restricted by parental controls or MDM" |
| `.denied` | Recovery state | Show "Open Settings" button with explanation |
| `.authorizedWhenInUse` | Fully functional | Map works. Background location NOT active (Phase 1). |
| `.authorizedAlways` | Fully functional + background | Same as WhenInUse for Phase 1. Background location deferred to Phase 3. |

**Confidence:** HIGH -- Progressive permission flow is documented in Apple's WWDC sessions and the deep dive from notificare.com. The "provisional always" upgrade path (calling requestAlwaysAuthorization after WhenInUse is granted) is verified across Apple docs and community sources.

## Glove-First UI Guidelines

### Touch Target Sizing
| Element | Minimum Size (pt) | Recommended Size (pt) | Physical Size (@3x) |
|---------|-------------------|-----------------------|---------------------|
| Apple minimum | 44 x 44 | -- | ~11mm x 11mm |
| Nasqa minimum | 60 x 60 | 80 x 80 | ~16mm / ~21mm |
| Primary action buttons | 80 x 80 | 100 x 80 | ~21mm x 21mm |
| Map controls | 60 x 60 | -- | ~16mm x 16mm |
| Page indicator dots | 12 x 12 | -- | ~3mm (visual), wider tap area |

### Spacing Rules
- Minimum spacing between tappable elements: 16pt (prevents accidental taps with thick gloves)
- Padding inside buttons: 12pt minimum
- Screen edge margins: 16pt minimum (gloves are less precise near edges)

### Contrast and Readability
- Use system dynamic type: `.headline` minimum for action labels
- High contrast colors: prefer `.primary` and `.accentColor` over subtle grays
- Map overlay UI: use `.ultraThinMaterial` background for legibility over any map style
- Avoid thin hairline separators -- use 2pt+ dividers if needed

### SwiftUI Implementation
```swift
// NasqaTheme.swift
enum NasqaTheme {
    // Touch targets
    static let minimumTouchTarget: CGFloat = 60  // ~20mm at @2x
    static let recommendedTouchTarget: CGFloat = 80  // ~21mm at @3x
    static let primaryButtonHeight: CGFloat = 56
    static let primaryButtonCornerRadius: CGFloat = 16

    // Spacing
    static let minimumInterElementSpacing: CGFloat = 16
    static let screenEdgeMargin: CGFloat = 16
    static let buttonInternalPadding: CGFloat = 12

    // Page indicator
    static let pageDotSize: CGFloat = 12
    static let pageDotSpacing: CGFloat = 16
}
```

**Confidence:** MEDIUM-HIGH -- Apple's 44pt minimum is well-documented. The 60pt+ recommendation for gloved use comes from the project-level PITFALLS.md research citing 60-80pt for glove-friendly UIs. Physical device testing with actual motorcycle gloves is essential for validation.

## State of the Art

| Old Approach | Current Approach | When Changed | Impact |
|--------------|------------------|--------------|--------|
| `ObservableObject` + `@Published` | `@Observable` macro | iOS 17 (2023) | Simpler code, better performance, fewer unnecessary re-renders |
| SwiftUI `Map` (iOS 14) with `MKCoordinateRegion` | SwiftUI `Map` (iOS 17) with `MapCameraPosition` + `MapContentBuilder` | iOS 17 (2023) | Completely new API. Old API deprecated. New one supports heading, styles, controls. |
| `CLLocationManager.authorizationStatus()` class method | `locationManagerDidChangeAuthorization(_:)` delegate | iOS 14 (2020) | Instance-based. Old method deprecated. Delegate fires on init and every change. |
| `.tabViewStyle(PageTabViewStyle())` | `.tabViewStyle(.page)` | iOS 15+ | Simpler syntax, same functionality. |
| Custom empty state views | `ContentUnavailableView` | iOS 17 (2023) | Built-in system component for empty states. |
| `MKMapType` enum | `.mapStyle()` modifier with `MapStyle` | iOS 17 (2023) | Richer configuration (elevation, POIs, traffic). MapStyle is NOT Equatable -- use wrapper enum. |

**Deprecated/outdated:**
- `Map(coordinateRegion:)` (iOS 14 API): Deprecated in iOS 17. Use `Map(position:)` with `MapCameraPosition`.
- `locationManager(_:didChangeAuthorization:)`: Deprecated. Use `locationManagerDidChangeAuthorization(_:)`.
- `ObservableObject` / `@Published` / `@ObservedObject`: Still works but `@Observable` is the modern replacement for iOS 17+.

## Open Questions

1. **MapStyle not Equatable -- workaround validation needed**
   - What we know: `MapStyle` does not conform to `Equatable`, so it cannot be used directly with SwiftUI Picker binding.
   - What's unclear: Whether using a wrapper enum (as shown in code examples) has any edge cases with SwiftUI state management.
   - Recommendation: Use the `MapStyleOption` enum pattern shown in the code examples. This is the community-standard workaround. LOW risk.

2. **TabView .page style memory behavior with Map**
   - What we know: TabView with `.page` style keeps all pages in memory. With 5 screens including a Map, this should be fine for memory.
   - What's unclear: Whether the native SwiftUI Map continues rendering and consuming resources when it is not the visible page.
   - Recommendation: Test memory usage with Instruments after implementation. If the Map is expensive while hidden, add `.onDisappear` to pause tracking and `.onAppear` to resume.

3. **Native SwiftUI Map to MKMapView migration path (Phase 1 -> Phase 2)**
   - What we know: Phase 1 uses native SwiftUI Map. Phase 2 needs MKMapView for tile overlays.
   - What's unclear: How disruptive the migration will be. The APIs are conceptually similar but syntactically different.
   - Recommendation: Keep the MapScreenViewModel interface stable. The ViewModel exposes: cameraPosition, mapStyle, isFollowingUser. Phase 2 changes the View implementation but the ViewModel interface should stay the same. Design the ViewModel with this migration in mind.

4. **Heading following behavior when user manually pans the map**
   - What we know: `MapCameraPosition.userLocation(followsHeading: true)` follows the user. But if the user manually pans/zooms, `MapCameraPosition` becomes `.positionedByUser`.
   - What's unclear: Whether there is a clean way to detect this transition and update UI (e.g., show a "recenter" button).
   - Recommendation: Use `onChange(of: cameraPosition)` and check `.positionedByUser` property. When true, show the recenter button. When user taps recenter, reset to `.userLocation(followsHeading: true)`.

## Sources

### Primary (HIGH confidence)
- [Apple: MapCameraPosition.userLocation(followsHeading:fallback:)](https://developer.apple.com/documentation/mapkit/mapcameraposition/4231718-userlocation) -- iOS 17+ heading-following camera
- [Apple: CLLocationManagerDelegate](https://developer.apple.com/documentation/corelocation/cllocationmanagerdelegate) -- Delegate method signatures
- [Apple: requestWhenInUseAuthorization](https://developer.apple.com/documentation/corelocation/cllocationmanager/requestwheninuseauthorization()) -- Permission flow
- [Apple: requestAlwaysAuthorization](https://developer.apple.com/documentation/corelocation/cllocationmanager/requestalwaysauthorization()) -- Upgrade flow
- [Apple: TabViewStyle.page](https://developer.apple.com/documentation/swiftui/tabviewstyle) -- Page-style tab view
- [Apple: ContentUnavailableView](https://developer.apple.com/documentation/swiftui/contentunavailableview) -- Empty state component
- [Apple: MapKit for SwiftUI](https://developer.apple.com/documentation/mapkit/mapkit-for-swiftui) -- Map, mapStyle, mapControls

### Secondary (MEDIUM confidence)
- [Swift with Majid: Mastering MapKit Camera](https://swiftwithmajid.com/2023/12/12/mastering-mapkit-in-swiftui-camera/) -- MapCameraPosition code examples
- [SwiftLee: ContentUnavailableView](https://www.avanderlee.com/swiftui/contentunavailableview-handling-empty-states/) -- Empty state patterns
- [Hacking with Swift: TabView page style](https://www.hackingwithswift.com/quick-start/swiftui/how-to-create-scrolling-pages-of-content-using-tabviewstyle) -- TabView .page examples
- [CodeWithChris: Page Control](https://codewithchris.com/swiftui-page-control-pagetabviewstyle/) -- Custom page indicator
- [UseYourLoaf: MapKit for SwiftUI](https://useyourloaf.com/blog/mapkit-for-swiftui/) -- Map controls, styles
- [Advanced Swift: User Location](https://www.advancedswift.com/user-location-in-swift/) -- CLLocationManager setup
- [Create with Swift: Map Controls](https://www.createwithswift.com/adding-map-controls-to-a-map-view-with-swiftui-and-mapkit/) -- MapCompass, MapUserLocationButton
- [Notificare: iOS Location Permission Deep Dive](https://notificare.com/blog/2023/05/19/deep-dive-into-ios-location-permission/) -- Permission upgrade flow
- [LogRocket: Accessible Touch Target Sizes](https://blog.logrocket.com/ux-design/all-accessible-touch-target-sizes/) -- Touch target guidelines

### Tertiary (LOW confidence)
- MapStyle Equatable workaround (community pattern from Apple Developer Forums, not officially documented)
- TabView .page memory behavior with Map view (based on general SwiftUI knowledge, needs validation with Instruments)

## Metadata

**Confidence breakdown:**
- Build order: HIGH -- Dependencies between steps are clear and logical
- LocationService: HIGH -- CLLocationManager delegate pattern is exhaustively documented
- Map integration: HIGH -- Native SwiftUI Map with MapCameraPosition verified in Apple docs and multiple tutorials
- TabView navigation: HIGH -- .page style well-documented
- Permission flow: HIGH -- Progressive authorization verified across Apple docs and community
- Onboarding: MEDIUM-HIGH -- Pattern is standard but specific UX decisions (vibration warning placement, step order) are engineering judgment
- Glove-first UI: MEDIUM -- 60pt+ sizing is reasonable but needs physical device validation with actual gloves
- Empty states: HIGH -- ContentUnavailableView is Apple's official iOS 17+ solution

**Research date:** 2026-02-08
**Valid until:** 2026-03-08 (30 days -- stable Apple frameworks, unlikely to change)
