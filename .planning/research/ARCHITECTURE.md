# Architecture Research

**Domain:** iOS motorcycle navigation app with offline maps, background GPS, media controls
**Researched:** 2026-02-07
**Confidence:** MEDIUM (iOS-specific patterns well-documented; some areas like offline tile caching have fewer authoritative sources)

## Standard Architecture

### System Overview

```
+-----------------------------------------------------------------------+
|                          UI Layer (SwiftUI)                            |
|  +------------+  +------------+  +------------+  +------------+       |
|  |  Map View  |  |  Ride View |  | Media View |  |Settings    |       |
|  |  Screen    |  |  Screen    |  |  Screen    |  |  Screen    |       |
|  +-----+------+  +-----+------+  +-----+------+  +-----+------+      |
|        |               |               |               |              |
+--------+---------------+---------------+---------------+--------------+
|                     ViewModel Layer                                    |
|  +------------+  +------------+  +------------+  +------------+       |
|  |  MapVM     |  |  RideVM    |  |  MediaVM   |  | SettingsVM |       |
|  +-----+------+  +-----+------+  +-----+------+  +-----+------+      |
|        |               |               |               |              |
+--------+---------------+---------------+---------------+--------------+
|                     Service Layer (Managers)                           |
|  +--------------+  +-----------+  +------------+  +-------------+     |
|  | Location     |  | Map/Tile  |  | Audio      |  | Route       |     |
|  | Service      |  | Service   |  | Service    |  | Service     |     |
|  +--------------+  +-----------+  +------------+  +-------------+     |
|                                                                       |
+-----------------------------------------------------------------------+
|                     Data Layer                                         |
|  +----------------+  +----------------+  +------------------+         |
|  | SwiftData      |  | File-Based     |  | UserDefaults     |        |
|  | (Rides, Routes)|  | Tile Cache     |  | (Settings)       |        |
|  +----------------+  +----------------+  +------------------+         |
+-----------------------------------------------------------------------+
|                     iOS System Frameworks                              |
|  CoreLocation  |  MapKit  |  AVFoundation  |  MediaPlayer             |
+-----------------------------------------------------------------------+
```

### Architecture Pattern: MVVM with Service Layer

**Recommendation:** Use MVVM (Model-View-ViewModel) with a thin Service layer beneath the ViewModels. This is the dominant pattern for SwiftUI apps and the best fit for a first-time iOS developer.

**Why MVVM for this project:**
- SwiftUI is designed around MVVM. The `@Observable` macro (iOS 17+) and `@State` property wrapper directly support it.
- It keeps Views declarative and thin -- Views describe what to show, ViewModels decide what data to expose.
- Service classes encapsulate iOS framework complexity (CoreLocation delegates, AVAudioSession configuration) away from UI logic.
- It is well-documented with abundant tutorials, unlike more advanced patterns (TCA, VIPER) that would slow down a first-time developer.

**Why NOT more complex patterns:**
- **TCA (The Composable Architecture):** Excellent for large teams and complex state, but steep learning curve. Overkill for a solo developer learning iOS. Consider later if the app grows significantly.
- **VIPER/Clean Architecture:** Too many layers and protocols for a solo beginner project. Adds ceremony without proportional benefit at this scale.
- **Coordinator Pattern for navigation:** Not needed here. The app uses a paged/swipeable layout, not deep hierarchical navigation stacks. SwiftUI's `TabView` with `.page` style handles the primary navigation natively.

**Confidence:** HIGH -- MVVM for SwiftUI is universally recommended across Apple documentation, Hacking with Swift, SwiftLee, Kodeco, and community consensus.

### Component Responsibilities

| Component | Responsibility | Typical Implementation |
|-----------|----------------|------------------------|
| **Views** (SwiftUI structs) | Render UI, capture gestures, display state | SwiftUI `View` structs. Thin -- no business logic. Read from ViewModel. |
| **ViewModels** (@Observable classes) | Prepare data for display, handle user actions, coordinate services | `@Observable` class held in `@State` by the owning View. Calls into Services. |
| **LocationService** | Manage CLLocationManager, permissions, background tracking, GPS breadcrumbs | Singleton-like service. Wraps CoreLocation delegates. Publishes location stream. |
| **MapTileService** | Manage offline tile cache, tile overlay rendering, cache eviction | Wraps MKTileOverlay subclass. Manages disk-based tile storage. |
| **AudioService** | AVAudioSession configuration, Bluetooth routing, audio interruption handling | Singleton. Configures audio category/mode. Observes route changes. |
| **MediaControlService** | MPNowPlayingInfoCenter, MPRemoteCommandCenter integration | Updates Now Playing info. Registers command handlers (play/pause/skip). |
| **RouteService** | Route calculation, rerouting logic, turn-by-turn directions | Uses MKDirections API. Monitors deviation from route. Triggers reroute. |
| **RideRecordingService** | Start/stop ride, record GPS breadcrumbs, compute ride statistics | Consumes LocationService stream. Writes to SwiftData. Computes distance/speed. |
| **Data Models** (SwiftData @Model) | Ride, Route, Waypoint, TileCacheEntry persistence | SwiftData `@Model` classes for offline storage. |
| **Settings** | User preferences (units, map style, audio preferences) | `@AppStorage` for simple key-value preferences. |

## Recommended Project Structure

```
NasqaRide/
+-- App/
|   +-- NasqaRideApp.swift          # @main entry point, app lifecycle
|   +-- AppState.swift              # Shared app-level state (if needed)
|
+-- Features/
|   +-- Map/
|   |   +-- MapView.swift           # Map screen with MKMapView
|   |   +-- MapViewModel.swift      # Map state, annotations, user location
|   |   +-- MapOverlayView.swift    # HUD overlay on map (speed, heading)
|   |
|   +-- Ride/
|   |   +-- RideView.swift          # Active ride dashboard screen
|   |   +-- RideViewModel.swift     # Ride recording state, stats
|   |   +-- RideHistoryView.swift   # Past rides list
|   |   +-- RideDetailView.swift    # Single ride detail
|   |
|   +-- Media/
|   |   +-- MediaView.swift         # Media control screen
|   |   +-- MediaViewModel.swift    # Now Playing state, controls
|   |
|   +-- Settings/
|       +-- SettingsView.swift      # Settings screen
|       +-- SettingsViewModel.swift # Preferences management
|
+-- Services/
|   +-- LocationService.swift       # CoreLocation wrapper
|   +-- MapTileService.swift        # Offline tile caching
|   +-- AudioService.swift          # AVAudioSession + Bluetooth
|   +-- MediaControlService.swift   # MPRemoteCommandCenter
|   +-- RouteService.swift          # MKDirections + rerouting
|   +-- RideRecordingService.swift  # Breadcrumb recording + stats
|
+-- Models/
|   +-- Ride.swift                  # SwiftData @Model
|   +-- Route.swift                 # SwiftData @Model
|   +-- Waypoint.swift              # SwiftData @Model (GPS breadcrumb)
|   +-- LocationUpdate.swift        # Lightweight struct for live data
|
+-- UI/
|   +-- Components/
|   |   +-- GloveButton.swift       # Large touch target button
|   |   +-- SpeedDisplay.swift      # Speed readout component
|   |   +-- DirectionArrow.swift    # Navigation arrow component
|   |   +-- SwipePageContainer.swift# Paged TabView wrapper
|   |
|   +-- Theme/
|       +-- Colors.swift            # App color palette
|       +-- Fonts.swift             # Typography scale
|       +-- Spacing.swift           # Touch target sizes, padding
|
+-- Resources/
|   +-- Assets.xcassets             # Images, colors
|   +-- Info.plist                  # Permissions, background modes
|
+-- Extensions/
    +-- CLLocation+Extensions.swift # Distance, bearing helpers
    +-- MKMapView+Extensions.swift  # Map convenience methods
```

### Structure Rationale

- **Features/:** Feature-based grouping keeps related View + ViewModel together. When working on the Map feature, everything needed is in one folder. This is the recommended modern approach for SwiftUI projects (multiple 2025-2026 sources agree).
- **Services/:** Separate from Features because services are shared across features. LocationService feeds both MapViewModel and RideViewModel. AudioService feeds MediaViewModel but also affects ride recording.
- **Models/:** Shared data models used by multiple features and services. Kept separate to avoid circular dependencies between features.
- **UI/Components/:** Reusable view components shared across features. The glove-friendly button component will be used on every screen.
- **Extensions/:** Swift extensions on framework types. Keeps framework augmentations discoverable and separate from app logic.

## Architectural Patterns

### Pattern 1: @Observable ViewModel with @State Ownership

**What:** Each screen has an `@Observable` class ViewModel that the View owns via `@State`. The ViewModel exposes published properties that the View reads, and methods the View calls for user actions.

**When to use:** Every screen in the app. This is the fundamental building block.

**Trade-offs:**
- Pro: SwiftUI only re-renders when properties the View actually reads change (fine-grained reactivity)
- Pro: Clean separation -- View is declarative, ViewModel is imperative
- Con: Requires iOS 17+ (uses `@Observable` macro). Falls back to `ObservableObject` + `@Published` for iOS 16.

**Example:**
```swift
// ViewModel
@Observable
@MainActor
class RideViewModel {
    var isRecording = false
    var currentSpeed: Double = 0.0
    var totalDistance: Double = 0.0
    var elapsedTime: TimeInterval = 0

    private let locationService: LocationService
    private let rideRecordingService: RideRecordingService

    init(locationService: LocationService, rideRecordingService: RideRecordingService) {
        self.locationService = locationService
        self.rideRecordingService = rideRecordingService
    }

    func startRide() {
        isRecording = true
        rideRecordingService.startRecording()
    }

    func stopRide() {
        isRecording = false
        rideRecordingService.stopRecording()
    }
}

// View
struct RideView: View {
    @State private var viewModel: RideViewModel

    init(locationService: LocationService, rideRecordingService: RideRecordingService) {
        _viewModel = State(initialValue: RideViewModel(
            locationService: locationService,
            rideRecordingService: rideRecordingService
        ))
    }

    var body: some View {
        VStack(spacing: 24) {
            SpeedDisplay(speed: viewModel.currentSpeed)

            GloveButton(action: {
                if viewModel.isRecording {
                    viewModel.stopRide()
                } else {
                    viewModel.startRide()
                }
            }) {
                Text(viewModel.isRecording ? "Stop Ride" : "Start Ride")
            }
        }
    }
}
```

**Confidence:** HIGH -- Apple documentation explicitly recommends `@Observable` + `@State` for iOS 17+ ViewModels. Multiple authoritative sources (Apple migration guide, SwiftLee, Hacking with Swift) confirm this pattern.

### Pattern 2: Service as Long-Lived @Observable Singleton

**What:** Services that manage iOS framework state (location, audio) are long-lived `@Observable` objects created at app launch and injected into ViewModels via initializer injection or SwiftUI Environment.

**When to use:** For services that must outlive any single screen: LocationService, AudioService, RideRecordingService.

**Trade-offs:**
- Pro: Single source of truth for framework state (one CLLocationManager, one AVAudioSession configuration)
- Pro: Services survive screen transitions and continue in background
- Con: Singleton-like lifecycle -- but this is appropriate here because iOS frameworks (CLLocationManager, AVAudioSession) are inherently single-instance

**Example:**
```swift
@Observable
class LocationService {
    var currentLocation: CLLocation?
    var authorizationStatus: CLAuthorizationStatus = .notDetermined
    var isTrackingInBackground = false

    private let manager = CLLocationManager()
    private var delegate: LocationDelegate?

    init() {
        delegate = LocationDelegate(service: self)
        manager.delegate = delegate
    }

    func requestPermission() {
        manager.requestWhenInUseAuthorization()
    }

    func startTracking() {
        manager.desiredAccuracy = kCLLocationAccuracyBest
        manager.distanceFilter = 10 // meters
        manager.allowsBackgroundLocationUpdates = true
        manager.showsBackgroundLocationIndicator = true
        manager.startUpdatingLocation()
    }
}

// In App entry point
@main
struct NasqaRideApp: App {
    @State private var locationService = LocationService()
    @State private var audioService = AudioService()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(locationService)
                .environment(audioService)
        }
    }
}

// In a ViewModel or View that needs it
struct MapView: View {
    @Environment(LocationService.self) private var locationService

    var body: some View {
        // Use locationService.currentLocation
    }
}
```

**Confidence:** HIGH -- SwiftUI's `@Environment` with `@Observable` is Apple's recommended DI mechanism for shared services. Documented in Apple's migration guide and widely adopted.

### Pattern 3: CLLocationManager Delegate Bridge

**What:** CoreLocation uses the delegate pattern (Objective-C era). Wrap it in a Swift class that bridges delegate callbacks into observable properties or async streams for consumption by SwiftUI ViewModels.

**When to use:** LocationService must bridge CLLocationManagerDelegate callbacks into the reactive SwiftUI world.

**Trade-offs:**
- Pro: Isolates all delegate complexity in one place
- Pro: Rest of the app works with clean observable properties
- Con: The delegate class must be a separate `NSObject` subclass (Swift limitation)
- Con: The modern async `CLLocationUpdate.liveUpdates()` API (iOS 17+) avoids this, but has known bugs prior to iOS 18

**Critical decision -- delegate vs async API:**

| Aspect | CLLocationManagerDelegate (Recommended) | CLLocationUpdate.liveUpdates() |
|--------|----------------------------------------|-------------------------------|
| iOS version | iOS 2+ | iOS 17+ (stable on iOS 18+) |
| Background support | Well-established, reliable | Requires CLBackgroundActivitySession (iOS 18+) |
| Control | distanceFilter, desiredAccuracy built in | No built-in filtering |
| Stability | Battle-tested for 15+ years | Known bugs on iOS 17 (full accuracy returns no results) |
| Code style | Callback-based (more code) | Async/await (cleaner code) |

**Recommendation:** Use the **delegate-based approach** for this project. It works on all target iOS versions, is battle-tested for background location, and every tutorial and Stack Overflow answer covers it. The async API is elegant but too new and has documented bugs. A first-time developer needs reliability over elegance.

**Confidence:** HIGH -- The twocentstudios.com deep-dive (Dec 2024) explicitly recommends preferring CLLocationManager delegates and documents specific bugs in the async APIs on iOS 17. Apple's own documentation still primarily covers the delegate approach.

### Pattern 4: UIKit Bridge for MapKit (UIViewRepresentable)

**What:** MapKit's `MKMapView` is a UIKit component. SwiftUI requires wrapping it in `UIViewRepresentable` to use it. This is necessary because SwiftUI's native `Map` view has limited functionality -- it does not support tile overlays, custom annotation clustering, or the fine-grained control needed for a navigation app.

**When to use:** The Map screen. This is the most complex integration point in the app.

**Trade-offs:**
- Pro: Full access to MKMapView APIs (overlays, annotations, camera control, user tracking)
- Pro: MKTileOverlay for offline tile caching works with MKMapView, not SwiftUI Map
- Con: UIViewRepresentable has a learning curve (Coordinator pattern for delegates, makeUIView/updateUIView lifecycle)
- Con: Bridging state between SwiftUI and UIKit requires careful design

**Example structure:**
```swift
struct MapViewRepresentable: UIViewRepresentable {
    let region: MKCoordinateRegion
    let tileOverlay: MKTileOverlay?
    let routeOverlay: MKPolyline?
    let userTrackingMode: MKUserTrackingMode

    func makeUIView(context: Context) -> MKMapView {
        let mapView = MKMapView()
        mapView.delegate = context.coordinator
        mapView.showsUserLocation = true
        if let overlay = tileOverlay {
            mapView.addOverlay(overlay, level: .aboveLabels)
        }
        return mapView
    }

    func updateUIView(_ mapView: MKMapView, context: Context) {
        // Update overlays, region, tracking mode
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    class Coordinator: NSObject, MKMapViewDelegate {
        var parent: MapViewRepresentable

        init(_ parent: MapViewRepresentable) {
            self.parent = parent
        }

        func mapView(_ mapView: MKMapView,
                     rendererFor overlay: MKOverlay) -> MKOverlayRenderer {
            if let tileOverlay = overlay as? MKTileOverlay {
                return MKTileOverlayRenderer(overlay: tileOverlay)
            }
            if let polyline = overlay as? MKPolyline {
                let renderer = MKPolylineRenderer(polyline: polyline)
                renderer.strokeColor = .systemBlue
                renderer.lineWidth = 5
                return renderer
            }
            return MKOverlayRenderer(overlay: overlay)
        }
    }
}
```

**Confidence:** HIGH -- UIViewRepresentable for MKMapView is a well-documented, standard pattern. SwiftUI's native Map view is confirmed to lack tile overlay support across Apple documentation and community sources.

### Pattern 5: Swipeable Page Navigation with TabView

**What:** Use SwiftUI `TabView` with `.tabViewStyle(.page)` to create the primary swipeable multi-screen interface. Each "page" is a full-screen view (Map, Ride Dashboard, Media Controls).

**When to use:** The root navigation of the app. Motorcycle riders swipe between screens with gloved hands rather than tapping small tab bar icons.

**Trade-offs:**
- Pro: Built into SwiftUI -- no third-party library needed
- Pro: Natural swipe gesture fits gloved hands perfectly
- Pro: Smooth, physics-based paging out of the box
- Con: Limited customization of page indicators
- Con: All pages are kept in memory (fine for 3-4 screens)

**Example:**
```swift
struct ContentView: View {
    @State private var selectedPage = 1 // Start on map

    var body: some View {
        TabView(selection: $selectedPage) {
            RideView()
                .tag(0)

            MapView()
                .tag(1)

            MediaView()
                .tag(2)
        }
        .tabViewStyle(.page(indexDisplayMode: .automatic))
        .ignoresSafeArea()
    }
}
```

**Confidence:** HIGH -- Apple documentation for TabView with PageTabViewStyle. Multiple tutorials confirm this approach (Hacking with Swift, AppCoda, SwiftUI Recipes).

## Data Flow

### Location Update Flow (Core of the App)

```
CLLocationManager
    | (delegate callback: didUpdateLocations)
    v
LocationService (@Observable)
    | updates: currentLocation, heading, speed
    +------> MapViewModel (reads currentLocation to center map)
    +------> RideViewModel (reads location stream for breadcrumbs)
    |            |
    |            v
    |        RideRecordingService
    |            | (writes GPS breadcrumbs)
    |            v
    |        SwiftData (Waypoint records)
    |
    +------> RouteService (compares location to route, detects deviation)
                 | (if off-route)
                 v
             MKDirections (recalculate route)
                 |
                 v
             MapViewModel (updates route overlay on map)
```

### Audio / Media Control Flow

```
User taps Play/Pause on MediaView (or lock screen / Bluetooth button)
    |
    v
MPRemoteCommandCenter (system-level command handler)
    |
    v
MediaControlService
    | updates: isPlaying, trackTitle, artist, artwork
    | configures: MPNowPlayingInfoCenter.default().nowPlayingInfo
    v
MediaViewModel (reads state for UI)
    v
MediaView (displays current track, play/pause state)

Bluetooth Route Change:
    AVAudioSession.routeChangeNotification
        |
        v
    AudioService (detects Bluetooth connect/disconnect)
        | updates: currentOutputRoute, isBluetoothConnected
        | reconfigures: audio category if needed
        v
    MediaViewModel (updates UI to show audio route)
```

### Offline Tile Cache Flow

```
MKMapView requests tile at (x, y, zoom)
    |
    v
CachedTileOverlay (custom MKTileOverlay subclass)
    |
    +-- Check disk cache: tiles/{zoom}/{x}/{y}.png
    |       |
    |       +-- HIT: Return cached tile from disk
    |       |
    |       +-- MISS: Fetch from tile server URL
    |                   |
    |                   +-- SUCCESS: Save to disk cache, return tile
    |                   |
    |                   +-- FAILURE (offline): Return placeholder or blank
    |
    +-- Cache eviction: LRU when cache exceeds size limit
```

### Key Data Flows Summary

1. **Location -> Everywhere:** LocationService is the heartbeat of the app. It feeds the map, ride recording, route deviation detection, and speed display. It must work reliably in background.
2. **User gesture -> ViewModel -> Service:** All user actions flow through ViewModels into Services. Views never call Services directly.
3. **Service -> ViewModel -> View:** State changes flow upward. Services update their `@Observable` properties, ViewModels read them, Views render.
4. **SwiftData is write-heavy, read-light:** During a ride, GPS breadcrumbs are written frequently (every few seconds). Reading happens after the ride ends (history, statistics). This is an append-heavy pattern.

## iOS Minimum Version Decision

**Recommendation:** Target **iOS 17.0** as the minimum deployment target.

| Feature | iOS 16 | iOS 17 | iOS 18 |
|---------|--------|--------|--------|
| SwiftUI `@Observable` macro | No | Yes | Yes |
| SwiftData | No | Yes | Yes |
| NavigationStack | Yes | Yes | Yes |
| `TabView(.page)` | Yes | Yes | Yes |
| `CLLocationUpdate.liveUpdates()` | No | Buggy | Stable |
| `CLBackgroundActivitySession` | No | No | Yes |
| CLLocationManager delegates | Yes | Yes | Yes |

**Rationale:**
- iOS 17 unlocks `@Observable` (dramatically simpler state management) and SwiftData (simpler persistence than CoreData).
- The project description mentioned iOS 13+ but this would require `ObservableObject` + `@Published`, CoreData instead of SwiftData, and forgoing many SwiftUI improvements. The added complexity is not worth it for a learning project.
- As of early 2026, iOS 17+ covers the vast majority of active iPhones. iOS 16 and below represent a small and shrinking share.
- We use CLLocationManager delegates (not the async API), so background location works reliably without requiring iOS 18.

**Confidence:** MEDIUM -- The exact iOS version adoption percentages would need verification from Apple's official data, but multiple sources confirm iOS 17+ covers most active devices by 2025-2026.

## Scaling Considerations

This is a single-user, on-device app. "Scaling" means handling long rides, large tile caches, and battery life -- not server load.

| Concern | Short ride (30 min) | Long ride (8 hours) | Multi-day tour |
|---------|---------------------|----------------------|----------------|
| GPS breadcrumbs | ~360 points (every 5s) | ~5,760 points | ~46,000+ points |
| SwiftData writes | Trivial | May need batch inserts | Batch inserts essential |
| Tile cache size | ~50 MB | ~200 MB | ~1-2 GB |
| Battery drain | Minimal concern | Major concern | Must optimize aggressively |
| Memory pressure | No issue | Monitor for leaks | Lazy-load ride history |

### Scaling Priorities

1. **First bottleneck: Battery life.** Background GPS is the largest battery drain. Use `distanceFilter` (10-25m) to reduce update frequency. Reduce `desiredAccuracy` when not actively navigating. Stop updates when user is stationary.
2. **Second bottleneck: Tile cache disk space.** Implement cache size limits (e.g., 500 MB default) with LRU eviction. Let users configure the limit. Provide a "clear cache" option.
3. **Third bottleneck: SwiftData performance on long rides.** Batch GPS breadcrumb writes rather than saving on every location update. Write in batches of 10-20 points. Use background ModelContext for writes to avoid blocking UI.

## Anti-Patterns

### Anti-Pattern 1: God ViewModel

**What people do:** Put all app logic into a single massive ViewModel that manages location, map, ride recording, media, and settings.
**Why it is wrong:** Becomes untestable, un-navigable, and impossible to reason about. A single change can break unrelated features. Common trap for beginners who start with one ViewModel and keep adding to it.
**Do this instead:** One ViewModel per screen. Shared logic goes into Services. Each ViewModel is focused on what its View needs.

### Anti-Pattern 2: Views Calling System Frameworks Directly

**What people do:** Call `CLLocationManager.startUpdatingLocation()` or configure `AVAudioSession` directly in SwiftUI View body or onAppear.
**Why it is wrong:** View body can be called many times by SwiftUI. System framework configuration is imperative and stateful -- it must happen once, in a controlled manner. Calling it from Views leads to duplicate managers, permission prompts firing unexpectedly, and race conditions.
**Do this instead:** Encapsulate all framework interaction in Service classes. ViewModels call Services. Views only read state and trigger ViewModel methods.

### Anti-Pattern 3: Storing GPS Data in Memory Arrays

**What people do:** Append location updates to an in-memory `[CLLocation]` array during a ride, then save everything at the end.
**Why it is wrong:** If the app crashes or is terminated by iOS during a long ride, all data is lost. On an 8-hour ride, this could be thousands of data points gone. iOS can terminate background apps at any time for memory pressure.
**Do this instead:** Write breadcrumbs to SwiftData (disk) in small batches as they arrive. The data survives app termination. Use a background ModelContext to avoid blocking the UI thread.

### Anti-Pattern 4: Fighting UIKit Integration

**What people do:** Try to do everything in pure SwiftUI, avoiding UIViewRepresentable for MKMapView. Use SwiftUI's `Map` view and then struggle with its limitations.
**Why it is wrong:** SwiftUI's `Map` view does not support tile overlays, custom overlay rendering, or the level of camera control needed for a navigation app. Trying to force it leads to workarounds that are more complex than just using UIViewRepresentable properly.
**Do this instead:** Accept that MKMapView via UIViewRepresentable is the correct approach for a navigation app. SwiftUI's `Map` is suitable for simple map displays (showing a location pin) but not for this use case.

### Anti-Pattern 5: Requesting "Always" Location Permission Upfront

**What people do:** Ask for `.authorizeAlways` location permission on first launch to enable background tracking.
**Why it is wrong:** iOS shows a scary system dialog. Users often deny "Always" permission, especially on first launch when they do not yet trust the app. Apple's App Store review guidelines discourage requesting Always permission without clear justification shown in-app.
**Do this instead:** Start with `.requestWhenInUseAuthorization()`. When the user starts their first ride, explain why background location is needed, then request `.requestAlwaysAuthorization()` upgrade. iOS allows "provisional always" (appears as When In Use, upgrades after the system confirms the app uses it responsibly). The delegate-based approach with `allowsBackgroundLocationUpdates = true` works with When In Use permission as long as the app started tracking while in the foreground.

## Integration Points

### iOS System Framework Integration

| Framework | Integration Pattern | Key Considerations |
|-----------|---------------------|---------------------|
| **CoreLocation** | CLLocationManager + delegate in LocationService | Must handle all authorization states. Background mode requires Info.plist entry. `showsBackgroundLocationIndicator = true` for the blue status bar pill. |
| **MapKit** | MKMapView via UIViewRepresentable | MKTileOverlay subclass for offline caching. MKPolylineRenderer for route display. MKPointAnnotation for waypoints. |
| **AVFoundation** | AVAudioSession singleton configuration in AudioService | Set category to `.playback` for music. Handle route change notifications. Bluetooth A2DP vs HFP profile switching (mono quality drops when microphone activates). |
| **MediaPlayer** | MPRemoteCommandCenter + MPNowPlayingInfoCenter in MediaControlService | Register command handlers at app launch. Update nowPlayingInfo dictionary when track changes. Must have active audio session to appear on lock screen. |
| **SwiftData** | ModelContainer in App, ModelContext in Services | Create container at app launch. Use `@ModelActor` for background writes. `@Query` in Views for reading ride history. |

### Internal Component Boundaries

| Boundary | Communication Pattern | Notes |
|----------|----------------------|-------|
| View <-> ViewModel | `@Observable` properties + method calls | View reads properties in `body`. View calls ViewModel methods on user action. One-directional data flow. |
| ViewModel <-> Service | Direct method calls + reading @Observable properties | ViewModel holds reference to Service. Reads Service state. Calls Service methods. |
| Service <-> Service | Minimal direct communication | LocationService does NOT call RideRecordingService. Instead, RideRecordingService reads from LocationService. Avoid circular dependencies. |
| Service <-> SwiftData | ModelContext for writes, @Query or fetch for reads | Services use background ModelContext. Views use @Query for reactive reads. |
| Service <-> iOS Framework | Delegates, notifications, singleton APIs | Each Service wraps exactly one iOS framework concern. All delegate/notification complexity stays inside the Service. |

## Build Order Implications

Based on the architecture and dependencies, the recommended build order is:

### Phase 1: Foundation (Must Build First)

1. **Project structure** -- Create folder layout, configure Xcode project, set deployment target to iOS 17
2. **SwiftUI TabView shell** -- Paged navigation between placeholder screens
3. **LocationService** -- CLLocationManager wrapper with permission handling. Everything depends on this.
4. **Basic Map screen** -- MKMapView via UIViewRepresentable showing user location

**Rationale:** Location is the foundation everything else builds upon. The map is the primary screen. Get these working and you have a functional skeleton.

### Phase 2: Core Navigation

5. **MapTileService** -- MKTileOverlay subclass for custom/cached tiles
6. **RouteService** -- MKDirections for route calculation
7. **Route display on map** -- MKPolyline overlay rendering
8. **Turn-by-turn state** -- Route step tracking (which instruction is current)

**Rationale:** Navigation is the core feature. Offline tiles and routing build on the Map foundation from Phase 1.

### Phase 3: Ride Recording

9. **RideRecordingService** -- GPS breadcrumb recording
10. **SwiftData models** -- Ride, Waypoint persistence
11. **Ride dashboard screen** -- Speed, distance, elapsed time
12. **Ride history** -- List of past rides with basic stats

**Rationale:** Ride recording depends on LocationService (Phase 1) and benefits from route awareness (Phase 2) but can be developed somewhat independently.

### Phase 4: Audio and Media

13. **AudioService** -- AVAudioSession configuration, Bluetooth detection
14. **MediaControlService** -- MPRemoteCommandCenter, Now Playing info
15. **Media control screen** -- Play/pause, track info display
16. **Bluetooth routing UI** -- Show connected audio device

**Rationale:** Media features are independent of navigation/ride recording. They enhance the experience but are not foundational. Build last so the core app works without them.

### Phase 5: Polish and Offline

17. **Offline tile pre-downloading** -- Download tiles for planned routes
18. **Glove-friendly UI refinement** -- Large touch targets, high contrast, gesture tuning
19. **Battery optimization** -- Adaptive accuracy, pause detection
20. **Error handling and edge cases** -- Permission denied, Bluetooth disconnects, GPS loss

**Rationale:** Polish comes after features work. Offline pre-downloading is an enhancement over the browse-and-cache approach from Phase 2.

## Sources

- [Apple Developer Documentation: Handling location updates in the background](https://developer.apple.com/documentation/corelocation/handling-location-updates-in-the-background) (HIGH confidence)
- [Apple Developer Documentation: MKTileOverlay](https://developer.apple.com/documentation/mapkit/mktileoverlay) (HIGH confidence)
- [Apple Developer Documentation: Responding to audio route changes](https://developer.apple.com/documentation/avfaudio/avaudiosession/responding_to_audio_session_route_changes) (HIGH confidence)
- [Apple Developer Documentation: MPNowPlayingInfoCenter](https://developer.apple.com/documentation/mediaplayer/mpnowplayinginfocenter) (HIGH confidence)
- [Apple Developer Documentation: Migrating from ObservableObject to @Observable](https://developer.apple.com/documentation/SwiftUI/Migrating-from-the-observable-object-protocol-to-the-observable-macro) (HIGH confidence)
- [Apple Developer Documentation: SwiftData](https://developer.apple.com/documentation/swiftdata) (HIGH confidence)
- [Apple Developer Documentation: TabViewStyle](https://developer.apple.com/documentation/swiftui/tabviewstyle) (HIGH confidence)
- [Core Location Modern API Tips - twocentstudios.com (Dec 2024)](https://twocentstudios.com/2024/12/02/core-location-modern-api-tips/) -- Critical practical insights on CLLocationUpdate bugs (MEDIUM confidence, single source but highly detailed)
- [SwiftLee: @Observable Macro Performance](https://www.avanderlee.com/swiftui/observable-macro-performance-increase-observableobject/) (MEDIUM confidence)
- [How to Structure a SwiftUI Project in 2026 - DEV Community](https://dev.to/__be2942592/how-to-structure-a-swiftui-project-in-2026-41m8) (MEDIUM confidence)
- [Hacking with Swift: MVVM in SwiftUI](https://www.hackingwithswift.com/books/ios-swiftui/introducing-mvvm-into-your-swiftui-project) (MEDIUM confidence)
- [MapCache: Offline tile caching for iOS](https://github.com/merlos/MapCache) (MEDIUM confidence, open-source implementation reference)
- [Understanding AVAudioSession Routes - Medium (Dec 2025)](https://medium.com/@mehsamadi/understanding-avaudiosession-routes-on-ios-7718d934d0c0) (LOW confidence, single blog source)

---
*Architecture research for: iOS motorcycle navigation app (Nasqa Ride)*
*Researched: 2026-02-07*
