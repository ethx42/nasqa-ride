# Phase 2: Core Navigation - Research

**Researched:** 2026-02-08
**Domain:** Route calculation, turn-by-turn voice navigation, off-route detection, offline maps, background navigation, destination search
**Confidence:** MEDIUM-HIGH

## Summary

Phase 2 transforms the Phase 1 map display into a full navigation system. The user needs to search for a destination, see a route on the map, hear voice turn-by-turn directions through Bluetooth audio, get automatic rerouting when off-route, and have offline map tiles for dead zones. This research covers the eight critical technical domains required to plan this phase.

The most important architectural finding is that **SwiftUI's native Map view (iOS 17+) can handle route display via MapPolyline but CANNOT do offline tile overlays**. Phase 2 therefore splits naturally into two map strategies: (1) use native SwiftUI Map with MapPolyline for route display and online navigation (the majority of the work), and (2) use MKMapView via UIViewRepresentable only for the offline tile overlay layer. A hybrid approach is recommended: build everything on SwiftUI native Map first, then add UIViewRepresentable MKMapView wrapper specifically and only for the offline tile feature. Alternatively, the entire map can migrate to UIViewRepresentable early to avoid maintaining two map implementations. This is a critical decision the planner must resolve.

The second major finding is that **offline routing is NOT possible with MapKit**. MKDirections requires network. The recommended strategy is to pre-cache the full route (polyline + steps + instructions) while online, then follow the cached route offline. Automatic rerouting will only work when connectivity is available; offline rerouting would require OSRM integration, which is out of scope for Phase 2.

**Primary recommendation:** Build route calculation, display, voice navigation, and search using native SwiftUI Map APIs first. Add offline tile caching as a separate sub-phase using UIViewRepresentable MKMapView. Pre-cache routes while online for offline navigation continuity.

## Standard Stack

Phase 2 uses Apple system frameworks plus one optional third-party tile provider.

### Core
| Library | Version | Purpose | Why Standard |
|---------|---------|---------|--------------|
| MapKit (MKDirections) | iOS 17+ (system) | Route calculation between origin and destination | Apple's native routing API. Free, no API key. Returns MKRoute with polyline, steps, distance, ETA. |
| MapKit (MapPolyline) | iOS 17+ (system) | Display route as colored line on SwiftUI Map | Native SwiftUI Map content. `MapPolyline(route).stroke(.blue, lineWidth: 5)`. No UIViewRepresentable needed. |
| MapKit (MKLocalSearchCompleter) | iOS 17+ (system) | Destination search autocomplete | No rate limit on completions. Returns suggestions as user types. Uses MKLocalSearch to resolve coordinates. |
| AVFoundation (AVSpeechSynthesizer) | iOS 17+ (system) | Text-to-speech for turn-by-turn voice prompts | Apple's built-in TTS. Supports `usesApplicationAudioSession = false` for automatic audio ducking. |
| AVFoundation (AVAudioSession) | iOS 17+ (system) | Audio session management for voice prompts | Controls ducking, mixing, and Bluetooth routing for navigation prompts. |
| CoreLocation (CLLocationManager) | iOS 17+ (system) | GPS position for route following and off-route detection | Already built in Phase 1. Needs upgrade to `kCLLocationAccuracyBestForNavigation` during active navigation. |

### Supporting
| Library | Version | Purpose | When to Use |
|---------|---------|---------|-------------|
| MapKit (MKTileOverlay) | iOS 7+ (system) | Offline tile overlay rendering | Only for offline tile caching. Requires MKMapView via UIViewRepresentable (not available in SwiftUI native Map). |
| Stadia Maps MapKit Layers | Latest | Pre-built MKTileOverlay with caching for third-party tiles | If choosing Stadia Maps as tile provider. Swift package: `https://github.com/stadiamaps/mapkit-layers`. Free tier: 200K credits/month. |

### Alternatives Considered
| Instead of | Could Use | Tradeoff |
|------------|-----------|----------|
| MKDirections | OSRM (offline routing) | OSRM enables offline rerouting but requires bundling routing data (100MB+ per region). Massive complexity increase. Defer to Phase 5 if needed. |
| AVSpeechSynthesizer | Pre-recorded audio files | More natural voice, but cannot generate dynamic street names. TTS is more flexible for navigation. |
| MKLocalSearchCompleter | Custom geocoding API | MKLocalSearchCompleter is free, no API key, no rate limit on completions. No reason to use alternatives. |
| Custom MKTileOverlay | Stadia Maps package | Stadia provides ready-made caching overlay + API. Custom gives full control. Choose based on offline pre-download needs. |
| Custom MKTileOverlay | MapCache library | MapCache (github.com/merlos/MapCache) provides LRU caching but uses CocoaPods, hasn't been updated recently. Not recommended. |

**Installation:**
```bash
# Phase 2 requires NO external dependencies for core navigation
# All functionality comes from Apple system frameworks:
# import MapKit
# import AVFoundation
# import CoreLocation

# OPTIONAL: For offline tiles with Stadia Maps
# Add SPM package: https://github.com/stadiamaps/mapkit-layers
```

## Architecture Patterns

### Phase 2 Project Structure Additions
```
NasqaRide/
+-- Services/
|   +-- LocationService.swift           # EXISTING (Phase 1) -- upgraded for navigation accuracy
|   +-- RouteService.swift              # NEW -- route calculation, step tracking, off-route detection
|   +-- VoiceNavigationService.swift    # NEW -- AVSpeechSynthesizer + audio session management
|   +-- SearchService.swift             # NEW -- MKLocalSearchCompleter + MKLocalSearch wrapper
|   +-- TileCacheService.swift          # NEW -- offline tile download and cache management
|
+-- Features/
|   +-- Map/
|   |   +-- MapScreenView.swift         # MODIFIED -- add route overlay, navigation HUD
|   |   +-- MapScreenViewModel.swift    # MODIFIED -- add route state, navigation mode
|   |
|   +-- Navigation/
|   |   +-- NavigationHUDView.swift     # NEW -- distance, ETA, next turn display
|   |   +-- DestinationSearchView.swift # NEW -- search bar + autocomplete list
|   |   +-- RoutePreviewView.swift      # NEW -- route summary before starting navigation
|   |
|   +-- OfflineMaps/
|       +-- OfflineMapView.swift        # NEW -- UIViewRepresentable MKMapView (only if needed)
|       +-- TileDownloadView.swift      # NEW -- tile pre-download progress UI
|
+-- Models/
|   +-- NavigationState.swift           # NEW -- enum for idle/previewing/navigating/rerouting
|   +-- CachedRoute.swift              # NEW -- serializable route data for offline use
```

### Pattern 1: Route Calculation with MKDirections

**What:** Use MKDirections to calculate a route from user's current location to a destination. The response provides MKRoute containing polyline geometry, step-by-step instructions, total distance, and ETA.

**When to use:** When user selects a destination and requests navigation.

**Example:**
```swift
// Source: Apple MKDirections docs + createwithswift.com/getting-directions-in-mapkit-with-swiftui
import MapKit

@Observable
@MainActor
class RouteService {
    var currentRoute: MKRoute?
    var routeSteps: [MKRoute.Step] = []
    var currentStepIndex: Int = 0
    var isCalculating: Bool = false
    var routeError: Error?

    func calculateRoute(
        from origin: CLLocationCoordinate2D,
        to destination: MKMapItem
    ) async {
        isCalculating = true
        routeError = nil

        let request = MKDirections.Request()
        request.source = MKMapItem(placemark: MKPlacemark(coordinate: origin))
        request.destination = destination
        request.transportType = .automobile  // Closest to motorcycle routing
        request.requestsAlternateRoutes = false  // Single route for simplicity

        let directions = MKDirections(request: request)

        do {
            let response = try await directions.calculate()
            currentRoute = response.routes.first
            routeSteps = currentRoute?.steps ?? []
            currentStepIndex = 0
        } catch {
            routeError = error
        }

        isCalculating = false
    }

    // Cache route data for offline use
    func cacheCurrentRoute() -> CachedRoute? {
        guard let route = currentRoute else { return nil }
        return CachedRoute(
            polylineCoordinates: route.polyline.coordinates,
            steps: route.steps.map { step in
                CachedStep(
                    instructions: step.instructions,
                    distance: step.distance,
                    polylineCoordinates: step.polyline.coordinates
                )
            },
            totalDistance: route.distance,
            expectedTravelTime: route.expectedTravelTime
        )
    }
}

// Helper to extract coordinates from MKPolyline
extension MKPolyline {
    var coordinates: [CLLocationCoordinate2D] {
        var coords = [CLLocationCoordinate2D](
            repeating: CLLocationCoordinate2D(),
            count: pointCount
        )
        getCoordinates(&coords, range: NSRange(location: 0, length: pointCount))
        return coords
    }
}
```

**Confidence:** HIGH -- MKDirections async/await API verified via Apple docs and multiple tutorials.

### Pattern 2: Route Display with MapPolyline (Native SwiftUI Map)

**What:** Display the calculated route as a colored polyline directly on the native SwiftUI Map using MapPolyline. No UIViewRepresentable needed for route display.

**When to use:** Showing the route on the map during navigation preview and active navigation.

**Example:**
```swift
// Source: createwithswift.com + Apple WWDC23 MapKit for SwiftUI
struct MapScreenView: View {
    @State private var viewModel = MapScreenViewModel()
    @Environment(LocationService.self) private var locationService
    @Environment(RouteService.self) private var routeService

    var body: some View {
        ZStack {
            Map(position: $viewModel.cameraPosition) {
                UserAnnotation()

                // Route polyline overlay
                if let route = routeService.currentRoute {
                    MapPolyline(route)
                        .stroke(.blue, lineWidth: 6)
                }

                // Destination marker
                if let destination = viewModel.destination {
                    Marker("Destination", coordinate: destination)
                        .tint(.red)
                }
            }
            .mapStyle(viewModel.mapStyle)
            .mapControls {
                MapCompass()
                MapScaleView()
            }

            // Navigation HUD overlay
            if routeService.currentRoute != nil {
                NavigationHUDView()
            }
        }
    }
}
```

**Confidence:** HIGH -- MapPolyline with MKRoute is native iOS 17+ SwiftUI, verified in Apple WWDC23 session and multiple tutorials.

### Pattern 3: Turn-by-Turn Step Tracking

**What:** Track the rider's GPS position against the current MKRoute.Step array. Advance to the next step when the rider is close to the step's endpoint. Trigger voice prompts at appropriate distances before each maneuver.

**When to use:** During active navigation.

**Example:**
```swift
// Custom logic -- no built-in Apple API for this
extension RouteService {
    // Call this on every location update during navigation
    func updateNavigationProgress(currentLocation: CLLocation) {
        guard !routeSteps.isEmpty,
              currentStepIndex < routeSteps.count else { return }

        let currentStep = routeSteps[currentStepIndex]
        let stepEndpoint = currentStep.polyline.coordinates.last
            ?? currentStep.polyline.coordinate

        let distanceToStepEnd = currentLocation.distance(
            from: CLLocation(
                latitude: stepEndpoint.latitude,
                longitude: stepEndpoint.longitude
            )
        )

        // Advance to next step when within 30 meters of step endpoint
        if distanceToStepEnd < 30 && currentStepIndex < routeSteps.count - 1 {
            currentStepIndex += 1
        }
    }

    var distanceToNextManeuver: CLLocationDistance {
        guard currentStepIndex < routeSteps.count else { return 0 }
        // Simplified: use step distance minus progress
        // Full implementation needs point-to-polyline distance
        return routeSteps[currentStepIndex].distance
    }

    var nextInstruction: String {
        guard currentStepIndex < routeSteps.count else { return "" }
        return routeSteps[currentStepIndex].instructions
    }

    var remainingDistance: CLLocationDistance {
        guard let route = currentRoute else { return 0 }
        let remaining = routeSteps[currentStepIndex...].reduce(0.0) { $0 + $1.distance }
        return remaining
    }

    var estimatedTimeRemaining: TimeInterval {
        guard let route = currentRoute else { return 0 }
        // Simple ratio: remaining distance / total distance * total time
        let fraction = remainingDistance / route.distance
        return route.expectedTravelTime * fraction
    }
}
```

**Confidence:** MEDIUM -- MKRoute.Step structure is well-documented but the step-tracking logic (when to advance, distance calculation) is custom engineering. No Apple API provides real-time step tracking. Needs refinement with real-world testing.

### Pattern 4: Voice Navigation with AVSpeechSynthesizer

**What:** Speak turn-by-turn directions through the system audio output (including Bluetooth). Use `usesApplicationAudioSession = false` to let the system handle audio ducking automatically, or manage it manually for more control.

**When to use:** During active navigation, triggered by distance-based thresholds before each maneuver.

**Example:**
```swift
// Source: Apple WWDC20 + WWDC18 AVSpeechSynthesizer sessions
import AVFoundation

@Observable
class VoiceNavigationService: NSObject, AVSpeechSynthesizerDelegate {
    private let synthesizer = AVSpeechSynthesizer()
    var isSpeaking: Bool = false
    var isVoiceEnabled: Bool = true

    override init() {
        super.init()
        synthesizer.delegate = self

        // OPTION A: Let system handle audio ducking (simpler)
        // Music volume automatically lowers during speech, restores after
        synthesizer.usesApplicationAudioSession = false

        // OPTION B: Manual audio session control (more control)
        // See "Manual Audio Ducking" pattern below
    }

    func speak(_ text: String) {
        guard isVoiceEnabled, !text.isEmpty else { return }

        // Cancel any in-progress speech
        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }

        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = AVSpeechSynthesisVoice(language: "en-US")
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate
        utterance.volume = 1.0
        utterance.pitchMultiplier = 1.0

        synthesizer.speak(utterance)
    }

    func stopSpeaking() {
        synthesizer.stopSpeaking(at: .immediate)
    }

    // MARK: - AVSpeechSynthesizerDelegate

    func speechSynthesizer(
        _ synthesizer: AVSpeechSynthesizer,
        didStart utterance: AVSpeechUtterance
    ) {
        isSpeaking = true
    }

    func speechSynthesizer(
        _ synthesizer: AVSpeechSynthesizer,
        didFinish utterance: AVSpeechUtterance
    ) {
        isSpeaking = false
        // If using manual audio session (Option B):
        // deactivateAudioSession()
    }
}
```

**Confidence:** HIGH for basic TTS. MEDIUM for audio ducking -- `usesApplicationAudioSession = false` is the simplest approach and Apple's recommendation for navigation. Known issue: synthesizer may not properly deactivate session, causing music to stay ducked. The delegate `didFinish` callback is the place to handle cleanup.

### Pattern 5: Manual Audio Ducking (Alternative to usesApplicationAudioSession = false)

**What:** Manually activate the audio session with `.duckOthers` before speaking, then deactivate with `.notifyOthersOnDeactivation` after speech finishes. Gives more control but more code.

**When to use:** If `usesApplicationAudioSession = false` has issues with music not restoring properly.

**Example:**
```swift
// Source: Apple Audio Guidelines By App Type (navigation section) + PITFALLS.md
extension VoiceNavigationService {
    private func activateAudioSession() {
        let session = AVAudioSession.sharedInstance()
        do {
            // .playback category: does NOT activate microphone (stays A2DP for Bluetooth)
            // .duckOthers: lowers music volume during speech
            // .interruptSpokenAudioAndMixWithOthers: pauses podcasts, mixes with music
            try session.setCategory(
                .playback,
                mode: .voicePrompt,  // iOS 12+, optimized for navigation prompts
                options: [.duckOthers, .interruptSpokenAudioAndMixWithOthers]
            )
            try session.setActive(true)
        } catch {
            print("Failed to activate audio session: \(error)")
        }
    }

    private func deactivateAudioSession() {
        let session = AVAudioSession.sharedInstance()
        do {
            // .notifyOthersOnDeactivation tells music app to restore volume
            try session.setActive(false, options: .notifyOthersOnDeactivation)
        } catch {
            print("Failed to deactivate audio session: \(error)")
        }
    }
}
```

**Critical Bluetooth insight:** Use `.playback` category, NOT `.playAndRecord`. The `.playAndRecord` category forces Bluetooth to switch from A2DP (stereo, high quality) to HFP (mono, phone-call quality). Navigation apps speak directions -- they do not record audio. Keep `.playback` to maintain stereo music quality on helmet intercoms.

**Confidence:** HIGH -- Apple's Audio Guidelines By App Type documentation explicitly covers navigation apps with this exact pattern.

### Pattern 6: Destination Search with MKLocalSearchCompleter

**What:** Provide autocomplete search suggestions as the user types a destination. MKLocalSearchCompleter provides suggestions without rate limiting. MKLocalSearch resolves a suggestion to coordinates.

**When to use:** The destination search screen before navigation starts.

**Example:**
```swift
// Source: polpiella.dev/mapkit-and-swiftui-searchable-map + Apple MKLocalSearchCompleter docs
import MapKit

@Observable
class SearchService: NSObject, MKLocalSearchCompleterDelegate {
    private let completer = MKLocalSearchCompleter()
    var completions: [MKLocalSearchCompletion] = []
    var isSearching: Bool = false

    override init() {
        super.init()
        completer.delegate = self
        completer.resultTypes = [.address, .pointOfInterest]
    }

    func updateSearch(query: String) {
        guard !query.isEmpty else {
            completions = []
            return
        }
        completer.queryFragment = query
    }

    // Resolve a completion to coordinates
    func resolveCompletion(_ completion: MKLocalSearchCompletion) async -> MKMapItem? {
        let request = MKLocalSearch.Request(completion: completion)
        let search = MKLocalSearch(request: request)
        do {
            let response = try await search.start()
            return response.mapItems.first
        } catch {
            return nil
        }
    }

    // MARK: - MKLocalSearchCompleterDelegate

    func completerDidUpdateResults(_ completer: MKLocalSearchCompleter) {
        completions = completer.results
    }

    func completer(
        _ completer: MKLocalSearchCompleter,
        didFailWithError error: Error
    ) {
        // Handle error -- search may fail offline
        completions = []
    }
}
```

**Confidence:** HIGH -- MKLocalSearchCompleter is well-documented. Key advantage: no rate limit on the completer (unlike MKLocalSearch which has server-side limits).

### Pattern 7: Off-Route Detection

**What:** On every GPS update during navigation, calculate the rider's distance from the route polyline. If the distance exceeds a threshold (e.g., 50 meters), trigger automatic rerouting.

**When to use:** During active navigation, checked on every location update.

**Example:**
```swift
// Custom algorithm -- no Apple API for point-to-polyline distance
extension RouteService {
    /// Calculate minimum distance from a point to any segment of the route polyline
    func distanceFromRoute(
        location: CLLocation,
        routePolyline: MKPolyline
    ) -> CLLocationDistance {
        let coords = routePolyline.coordinates
        guard coords.count >= 2 else {
            return location.distance(from: CLLocation(
                latitude: coords.first?.latitude ?? 0,
                longitude: coords.first?.longitude ?? 0
            ))
        }

        var minDistance: CLLocationDistance = .greatestFiniteMagnitude

        // Check distance to each line segment
        for i in 0..<(coords.count - 1) {
            let segStart = coords[i]
            let segEnd = coords[i + 1]
            let distance = perpendicularDistance(
                point: location.coordinate,
                segmentStart: segStart,
                segmentEnd: segEnd
            )
            minDistance = min(minDistance, distance)
        }

        return minDistance
    }

    /// Perpendicular distance from point to line segment
    private func perpendicularDistance(
        point: CLLocationCoordinate2D,
        segmentStart: CLLocationCoordinate2D,
        segmentEnd: CLLocationCoordinate2D
    ) -> CLLocationDistance {
        let pointLoc = CLLocation(latitude: point.latitude, longitude: point.longitude)
        let startLoc = CLLocation(latitude: segmentStart.latitude, longitude: segmentStart.longitude)
        let endLoc = CLLocation(latitude: segmentEnd.latitude, longitude: segmentEnd.longitude)

        let segmentLength = startLoc.distance(from: endLoc)
        guard segmentLength > 0 else {
            return pointLoc.distance(from: startLoc)
        }

        // Project point onto segment using dot product
        let dx = endLoc.coordinate.longitude - startLoc.coordinate.longitude
        let dy = endLoc.coordinate.latitude - startLoc.coordinate.latitude
        let px = point.longitude - startLoc.coordinate.longitude
        let py = point.latitude - startLoc.coordinate.latitude

        let t = max(0, min(1, (px * dx + py * dy) / (dx * dx + dy * dy)))

        let closestLat = segmentStart.latitude + t * dy
        let closestLng = segmentStart.longitude + t * dx
        let closestPoint = CLLocation(latitude: closestLat, longitude: closestLng)

        return pointLoc.distance(from: closestPoint)
    }

    // Off-route threshold
    static let offRouteThresholdMeters: CLLocationDistance = 50

    func checkOffRoute(
        currentLocation: CLLocation
    ) -> Bool {
        guard let route = currentRoute else { return false }
        let distance = distanceFromRoute(
            location: currentLocation,
            routePolyline: route.polyline
        )
        return distance > Self.offRouteThresholdMeters
    }
}
```

**Confidence:** MEDIUM -- The point-to-polyline distance algorithm is standard computational geometry, but the simplified lat/lng projection above is an approximation. For short distances (50m threshold) at non-polar latitudes, this approximation is sufficient. For production, consider using `MKMapPoint` for proper Mercator projection math. The 50m threshold is an industry-standard starting point (Mapbox uses 50m by default).

### Pattern 8: Offline Tile Caching with MKTileOverlay

**What:** Download and cache third-party map tiles (OpenStreetMap or Stadia Maps) for offline use. Requires MKMapView via UIViewRepresentable since SwiftUI native Map does NOT support MKTileOverlay.

**When to use:** When user requests offline maps for a planned route. The tile overlay replaces or augments the base map when offline.

**Key constraint:** OpenStreetMap's tile.openstreetmap.org **prohibits** bulk pre-downloading and offline use. Must use a commercial tile provider (Stadia Maps, MapTiler) or self-hosted tiles for the pre-download feature.

**Example:**
```swift
// Source: MapCache reference + Stadia Maps docs + Apple MKTileOverlay docs
import MapKit

class CachedTileOverlay: MKTileOverlay {
    private let cacheDirectory: URL
    private let maxCacheSize: Int // bytes

    init(
        urlTemplate: String,
        cacheDirectory: URL,
        maxCacheSize: Int = 500 * 1024 * 1024 // 500MB default
    ) {
        self.cacheDirectory = cacheDirectory
        self.maxCacheSize = maxCacheSize
        super.init(urlTemplate: urlTemplate)
        self.canReplaceMapContent = true  // Replace Apple Maps when offline
    }

    override func loadTile(
        at path: MKTileOverlayPath,
        result: @escaping (Data?, Error?) -> Void
    ) {
        let cachedFile = tileFilePath(for: path)

        // Check disk cache first
        if let data = try? Data(contentsOf: cachedFile) {
            result(data, nil)
            return
        }

        // Fetch from network
        guard let url = self.url(forTilePath: path) else {
            result(nil, TileCacheError.invalidURL)
            return
        }

        URLSession.shared.dataTask(with: url) { [weak self] data, _, error in
            if let data = data {
                // Save to disk cache
                self?.saveTile(data: data, for: path)
                result(data, nil)
            } else {
                result(nil, error)
            }
        }.resume()
    }

    private func tileFilePath(for path: MKTileOverlayPath) -> URL {
        cacheDirectory
            .appendingPathComponent("\(path.z)")
            .appendingPathComponent("\(path.x)")
            .appendingPathComponent("\(path.y).png")
    }

    private func saveTile(data: Data, for path: MKTileOverlayPath) {
        let file = tileFilePath(for: path)
        try? FileManager.default.createDirectory(
            at: file.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        try? data.write(to: file)
    }
}
```

**Confidence:** MEDIUM -- MKTileOverlay subclassing is well-documented. The route corridor pre-download algorithm (calculating which tiles cover a route buffer) is custom work that needs careful implementation.

### Anti-Patterns to Avoid

- **Calling MKDirections.calculate() on every GPS update for rerouting:** MKDirections has server-side rate limits. Apple will throttle with `MKError.loadingThrottled`. Only recalculate when the rider is confirmed off-route (>50m from polyline for >5 seconds).
- **Re-creating AVSpeechSynthesizer for each prompt:** Creates startup latency and may clip the first syllable. Create ONE instance at navigation start, reuse for all prompts.
- **Using .playAndRecord audio category for voice navigation:** Forces Bluetooth to HFP (mono, terrible quality). Use `.playback` with `.duckOthers`. Navigation apps speak, they don't record.
- **Leaving audio session active between voice prompts:** Music stays ducked permanently. Deactivate with `.notifyOthersOnDeactivation` after each prompt finishes.
- **Downloading tiles from tile.openstreetmap.org for offline use:** Violates their usage policy. They explicitly prohibit bulk downloading and offline use. Use a commercial provider.
- **Building full offline rerouting in Phase 2:** OSRM integration is massive scope. Pre-cache routes while online. Accept that rerouting requires connectivity. Flag to user when offline and off-route.
- **Migrating entire Map to UIViewRepresentable just for route display:** MapPolyline works natively in SwiftUI Map. Only migrate if/when tile overlay is needed.

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| Route calculation | Custom routing algorithm | `MKDirections` async API | Apple's servers handle routing, traffic, road data. Free, no API key. |
| Route polyline display | Custom drawing on map | `MapPolyline(route).stroke(.blue, lineWidth: 6)` | Native SwiftUI Map content, one line of code. |
| Search autocomplete | Custom geocoding + debouncing | `MKLocalSearchCompleter` | No rate limit, automatic as-you-type suggestions, delegate-based. |
| Text-to-speech engine | Custom audio file generation | `AVSpeechSynthesizer` | Built-in, supports all languages, works with Bluetooth audio routing. |
| Audio ducking | Manual volume control of other apps | `AVAudioSession` with `.duckOthers` option | System-level ducking, works with all audio apps automatically. |
| Tile file format/storage | Custom binary tile format | Standard `{z}/{x}/{y}.png` slippy map convention | Universal format, compatible with all tile servers and renderers. |

**Key insight:** Phase 2's complexity is in the orchestration (when to speak, when to reroute, when to cache), not in the individual APIs. Each API is straightforward; wiring them together with correct timing and state management is the real engineering challenge.

## Common Pitfalls

### Pitfall 1: MKDirections Rate Throttling During Rerouting

**What goes wrong:** App calls `MKDirections.calculate()` every time the GPS updates and the rider is slightly off-route. Apple throttles requests, returning `MKError.loadingThrottled`. Rerouting stops working entirely for a cooldown period.
**Why it happens:** No debouncing or confirmation before triggering reroute.
**How to avoid:** Only reroute when rider has been >50m off-route for >5 consecutive GPS updates (approximately 10 seconds at `distanceFilter = 10`). Implement exponential backoff on throttle errors. Cache the last failed request and retry after delay.
**Warning signs:** `MKError.loadingThrottled` appearing in logs during testing.

### Pitfall 2: Voice Prompts Firing Too Late or Too Early

**What goes wrong:** "Turn left" announces 5 meters before the turn (too late at 60mph) or 2km before the turn (too early, rider forgets).
**Why it happens:** Fixed distance threshold for all prompts regardless of speed.
**How to avoid:** Scale prompt distance based on current speed. At 30 km/h, announce 100m before. At 100 km/h, announce 500m before. Formula: `promptDistance = max(100, currentSpeed * 8)` (8 seconds of travel time). Give a preparatory prompt ("In 500 meters, turn left") and a final prompt ("Turn left now").
**Warning signs:** Prompts feel wrong when testing at different speeds.

### Pitfall 3: Audio Session Not Deactivating After Speech

**What goes wrong:** Music stays permanently ducked (quiet) after a voice prompt. Rider has to manually adjust volume.
**Why it happens:** `AVSpeechSynthesizer` activates the audio session but does NOT deactivate it after speaking. This is a known behavior documented in Apple Developer Forums.
**How to avoid:** Implement `AVSpeechSynthesizerDelegate.speechSynthesizer(_:didFinish:)` and call `AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)` in the callback. Alternatively, use `usesApplicationAudioSession = false` which delegates session management to the system.
**Warning signs:** Music volume stays low after navigation prompt finishes.

### Pitfall 4: SwiftUI Map Cannot Display Tile Overlays

**What goes wrong:** Developer tries to add MKTileOverlay to the native SwiftUI Map and discovers there is no API for it. Native SwiftUI Map supports MapPolyline, MapCircle, MapPolygon, Marker, and Annotation -- but NOT MKTileOverlay.
**Why it happens:** Apple has not added tile overlay support to SwiftUI MapKit as of iOS 18/WWDC25.
**How to avoid:** Use UIViewRepresentable MKMapView wrapper ONLY for the offline tile feature. Keep the native SwiftUI Map for online navigation (it handles MapPolyline, UserAnnotation, and all the needed content). This creates two map implementations but keeps each focused.
**Warning signs:** Searching for "SwiftUI Map tile overlay" and finding no results.

### Pitfall 5: Offline Navigation Assumes Rerouting Works

**What goes wrong:** Rider goes offline, takes a wrong turn, expects automatic rerouting. App cannot reroute because MKDirections requires network. Rider is lost.
**Why it happens:** Architecture assumes MKDirections works offline (it does not).
**How to avoid:** Pre-cache the complete route (polyline + all steps + instructions) before navigation starts. When offline and off-route, display a clear warning: "No connectivity -- cannot reroute. Follow the original route." Show a compass pointing back toward the nearest point on the cached route. Only trigger reroute when connectivity returns.
**Warning signs:** No offline rerouting error handling in the navigation state machine.

### Pitfall 6: Background Navigation Stops When App Is Backgrounded

**What goes wrong:** User switches to Spotify or locks phone. Navigation stops -- no voice prompts, no location tracking.
**Why it happens:** `allowsBackgroundLocationUpdates` not set to `true`, or background mode not enabled in Info.plist, or location manager pauses updates.
**How to avoid:** During active navigation: (1) set `allowsBackgroundLocationUpdates = true`, (2) set `showsBackgroundLocationIndicator = true`, (3) set `pausesLocationUpdatesAutomatically = false` (navigation must not pause), (4) switch to `kCLLocationAccuracyBestForNavigation`. When navigation ends, reverse all of these.
**Warning signs:** Blue location indicator disappears from status bar when app is backgrounded.

### Pitfall 7: Search Works But Has No Glove-Friendly Input

**What goes wrong:** Search requires typing on the standard keyboard. Rider must remove gloves to type, which defeats the purpose of the app.
**Why it happens:** Standard TextField with standard keyboard is the default.
**How to avoid:** Design search for pre-ride use (before gloves go on). Keep search results as recently-used destinations for one-tap access during ride. Consider voice input via system dictation (microphone button on keyboard). Make search result rows large (60pt+ height) for glove-tap selection.
**Warning signs:** Search UI tested only without gloves.

## Code Examples

### Navigation State Machine
```swift
// Central state management for the navigation lifecycle
enum NavigationState: Equatable {
    case idle                           // No navigation active
    case searching                      // User is searching for destination
    case previewing(MKRoute)           // Route calculated, showing preview
    case navigating(MKRoute)           // Active turn-by-turn navigation
    case rerouting                     // Off-route, recalculating
    case offlineNavigating(CachedRoute) // Following cached route without connectivity
    case arrived                       // Reached destination
}

// Serializable route data for offline use
struct CachedRoute: Codable {
    let polylineCoordinates: [CodableCoordinate]
    let steps: [CachedStep]
    let totalDistance: CLLocationDistance
    let expectedTravelTime: TimeInterval

    struct CodableCoordinate: Codable {
        let latitude: Double
        let longitude: Double
    }
}

struct CachedStep: Codable {
    let instructions: String
    let distance: CLLocationDistance
    let polylineCoordinates: [CachedRoute.CodableCoordinate]
}
```

### Voice Prompt Timing Logic
```swift
// Determine when to speak the next instruction
extension RouteService {
    struct VoicePromptThresholds {
        // Preparatory prompt: "In X meters, turn left"
        static func preparatoryDistance(atSpeed speedMps: Double) -> CLLocationDistance {
            // 15 seconds of travel, minimum 200m, maximum 1000m
            return max(200, min(1000, speedMps * 15))
        }

        // Final prompt: "Turn left now"
        static func finalDistance(atSpeed speedMps: Double) -> CLLocationDistance {
            // 5 seconds of travel, minimum 50m, maximum 300m
            return max(50, min(300, speedMps * 5))
        }
    }

    func voicePromptForCurrentStep(
        distanceToManeuver: CLLocationDistance,
        currentSpeed: CLLocationDistance // meters per second
    ) -> String? {
        let prepDist = VoicePromptThresholds.preparatoryDistance(atSpeed: currentSpeed)
        let finalDist = VoicePromptThresholds.finalDistance(atSpeed: currentSpeed)

        let instruction = routeSteps[currentStepIndex].instructions
        guard !instruction.isEmpty else { return nil }

        if distanceToManeuver <= finalDist {
            return instruction  // "Turn left on Main Street"
        } else if distanceToManeuver <= prepDist {
            let meters = Int(distanceToManeuver)
            return "In \(meters) meters, \(instruction.lowercased())"
        }

        return nil  // Not close enough yet
    }
}
```

### Navigation HUD (Glove-Friendly)
```swift
// Overlay showing distance, ETA, and next turn during navigation
struct NavigationHUDView: View {
    @Environment(RouteService.self) private var routeService

    var body: some View {
        VStack {
            // Top bar: next instruction
            HStack {
                Image(systemName: turnIcon)
                    .font(.system(size: 36, weight: .bold))
                VStack(alignment: .leading) {
                    Text(distanceText)
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                    Text(routeService.nextInstruction)
                        .font(.headline)
                        .lineLimit(2)
                }
                Spacer()
            }
            .padding(16)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
            .padding(.horizontal, NasqaTheme.screenEdgeMargin)

            Spacer()

            // Bottom bar: remaining distance + ETA
            HStack(spacing: 32) {
                VStack {
                    Text(remainingDistanceText)
                        .font(.system(size: 24, weight: .bold, design: .rounded))
                    Text("remaining")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                VStack {
                    Text(etaText)
                        .font(.system(size: 24, weight: .bold, design: .rounded))
                    Text("ETA")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                // Cancel navigation button (glove-friendly)
                GloveButton(action: { /* cancel navigation */ }) {
                    Image(systemName: "xmark")
                        .font(.title2)
                        .foregroundStyle(.red)
                }
            }
            .padding(16)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
            .padding(.horizontal, NasqaTheme.screenEdgeMargin)
            .padding(.bottom, NasqaTheme.screenEdgeMargin + 16)
        }
    }

    // Helper computed properties for formatting
    private var turnIcon: String {
        let instruction = routeService.nextInstruction.lowercased()
        if instruction.contains("left") { return "arrow.turn.up.left" }
        if instruction.contains("right") { return "arrow.turn.up.right" }
        if instruction.contains("u-turn") { return "arrow.uturn.left" }
        return "arrow.up"
    }

    private var distanceText: String {
        let meters = routeService.distanceToNextManeuver
        if meters > 1000 {
            return String(format: "%.1f km", meters / 1000)
        }
        return "\(Int(meters)) m"
    }

    private var remainingDistanceText: String {
        let meters = routeService.remainingDistance
        if meters > 1000 {
            return String(format: "%.1f km", meters / 1000)
        }
        return "\(Int(meters)) m"
    }

    private var etaText: String {
        let seconds = routeService.estimatedTimeRemaining
        let formatter = DateComponentsFormatter()
        formatter.allowedUnits = [.hour, .minute]
        formatter.unitsStyle = .abbreviated
        return formatter.string(from: seconds) ?? "--"
    }
}
```

### Destination Search View (Glove-Friendly)
```swift
struct DestinationSearchView: View {
    @Environment(SearchService.self) private var searchService
    @State private var searchText: String = ""
    let onDestinationSelected: (MKMapItem) -> Void

    var body: some View {
        VStack(spacing: 0) {
            // Search bar
            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)
                TextField("Search destination", text: $searchText)
                    .autocorrectionDisabled()
                    .textFieldStyle(.plain)
                    .font(.headline)

                if !searchText.isEmpty {
                    Button(action: { searchText = "" }) {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                    }
                    .frame(minWidth: 44, minHeight: 44)
                }
            }
            .padding(16)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
            .padding(.horizontal, NasqaTheme.screenEdgeMargin)

            // Results list (glove-friendly row height)
            ScrollView {
                LazyVStack(spacing: 8) {
                    ForEach(
                        searchService.completions,
                        id: \.self
                    ) { completion in
                        Button {
                            Task {
                                if let mapItem = await searchService.resolveCompletion(completion) {
                                    onDestinationSelected(mapItem)
                                }
                            }
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(completion.title)
                                        .font(.headline)
                                    Text(completion.subtitle)
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .foregroundStyle(.secondary)
                            }
                            .padding(16)
                            .frame(minHeight: 60) // Glove-friendly row height
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, NasqaTheme.screenEdgeMargin)
            }
        }
        .onChange(of: searchText) { _, newValue in
            searchService.updateSearch(query: newValue)
        }
    }
}
```

### LocationService Upgrade for Navigation Mode
```swift
// Additions to existing LocationService for Phase 2
extension LocationService {
    /// Switch to high-accuracy navigation mode with background support
    func startNavigationMode() {
        manager.desiredAccuracy = kCLLocationAccuracyBestForNavigation
        manager.distanceFilter = 5  // More frequent updates during navigation
        manager.allowsBackgroundLocationUpdates = true
        manager.showsBackgroundLocationIndicator = true
        manager.pausesLocationUpdatesAutomatically = false  // Never pause during navigation
        manager.activityType = .automotiveNavigation
    }

    /// Switch back to battery-efficient mode when navigation ends
    func stopNavigationMode() {
        manager.desiredAccuracy = kCLLocationAccuracyBest
        manager.distanceFilter = 10
        manager.allowsBackgroundLocationUpdates = false
        manager.showsBackgroundLocationIndicator = false
        manager.pausesLocationUpdatesAutomatically = true
    }
}
```

## State of the Art

| Old Approach | Current Approach | When Changed | Impact |
|--------------|------------------|--------------|--------|
| MKMapView + UIViewRepresentable for route display | `MapPolyline(route).stroke()` in native SwiftUI Map | iOS 17 (2023) | Route display is now 1 line of SwiftUI code. No UIKit bridging needed. |
| MKDirections with completion handler | `try await directions.calculate()` async/await | iOS 16 (2022) | Cleaner async route calculation, proper error handling. |
| `AVSpeechSynthesizer` manual audio session | `usesApplicationAudioSession = false` | iOS 13+ (but stable from iOS 15+) | System handles audio ducking automatically. Less code, fewer bugs. |
| Custom search with CLGeocoder | `MKLocalSearchCompleter` + `MKLocalSearch` | iOS 9.3+ (improved iOS 17) | Rate-limit-free autocomplete, direct MapKit integration. |
| `MKMapType` enum for map styles | `.mapStyle()` modifier | iOS 17 (2023) | Richer configuration with MapStyle. |

**Deprecated/outdated:**
- `MKDirections.calculate(completionHandler:)` -- still works but prefer async/await version
- Manual `CLGeocoder` for search -- MKLocalSearchCompleter is better for autocomplete
- Building route display with UIViewRepresentable MKMapView when only route polyline is needed -- MapPolyline covers this natively

## Critical Decisions for Planning

These decisions need to be made before creating PLAN.md files:

### Decision 1: Map Implementation Strategy

**Option A: Keep SwiftUI native Map, add UIViewRepresentable only for offline tiles**
- Pro: Simpler for the majority of navigation features (route display, markers, camera control)
- Pro: Keeps Phase 1 code intact
- Con: Two map implementations to maintain
- Con: Switching between maps when going offline is jarring

**Option B: Migrate entirely to UIViewRepresentable MKMapView**
- Pro: Single map implementation that handles both online and offline
- Pro: Full control over overlays, camera, rendering
- Con: Significant Phase 1 rewrite (MapCameraPosition, .mapStyle(), mapControls all need manual UIKit equivalents)
- Con: More complex code for simple things that SwiftUI Map handles natively

**Recommendation:** Option A (keep SwiftUI Map) for Phase 2 core navigation. Route display, search, and HUD all work with native SwiftUI Map. Defer offline tile overlay to a separate sub-phase. If offline tile integration becomes too complex with two maps, migrate to Option B at that point.

### Decision 2: Offline Routing Strategy

**Option A: Pre-cache route only (no offline rerouting)**
- Pro: Simple. Cache the MKRoute data (polyline + steps) before ride starts.
- Pro: Route display and voice directions work offline using cached data.
- Con: If rider goes off-route while offline, cannot reroute. Must show "return to route" guidance.
- Recommendation: **This is the right choice for Phase 2.**

**Option B: OSRM integration for full offline routing**
- Pro: Full offline rerouting capability
- Con: Massive scope increase (bundling OSRM, downloading regional routing data, compiling C++ library for iOS)
- Con: Regional data files are 100MB+ per country
- Recommendation: Defer to Phase 5 or later if user demand justifies it.

### Decision 3: Tile Provider for Offline Maps

**Option A: Stadia Maps (recommended)**
- Pro: Swift package for MapKit integration already exists
- Pro: Built-in caching
- Pro: Free tier: 200K credits/month (sufficient for solo development and small user base)
- Pro: Explicitly allows offline use (unlike OSM tile servers)
- Con: Paid at scale

**Option B: MapTiler**
- Pro: High quality tiles, generous free tier
- Con: No ready-made MapKit Swift package

**Option C: Self-hosted OSM tiles**
- Pro: Full control, no usage limits
- Con: Requires server infrastructure (contradicts "no custom backend" constraint)

**Recommendation:** Stadia Maps for Phase 2. Simple integration, offline-friendly terms, free tier sufficient for development.

## Open Questions

1. **Voice prompt language and customization**
   - What we know: AVSpeechSynthesizer supports multiple languages and voice variants.
   - What's unclear: Should the app match the device language, or have a separate navigation language setting?
   - Recommendation: Default to device language. Add a voice language setting in Phase 5 polish.

2. **MKDirections rate limits**
   - What we know: Apple throttles rapid requests with `MKError.loadingThrottled`. No published numerical limit.
   - What's unclear: Exact threshold before throttling occurs. Community reports suggest ~50 rapid calls trigger it.
   - Recommendation: Implement 10-second debounce on rerouting. Track throttle errors and implement exponential backoff.

3. **Step advancement accuracy**
   - What we know: MKRoute.Step has instructions, distance, and polyline.
   - What's unclear: The exact logic for determining "rider has completed this step" is not provided by Apple. Custom distance-to-endpoint checking is needed.
   - Recommendation: Advance when within 30m of step endpoint AND heading roughly matches next step direction. Needs real-world tuning.

4. **AVSpeechSynthesizer iOS 17 stability**
   - What we know: There were reports of AVSpeechSynthesizer breaking on iOS 17.0-17.0.2 (certain strings cause it to stop speaking mid-sentence).
   - What's unclear: Whether this was fully fixed in iOS 17.1+.
   - Recommendation: Target iOS 17.2+ minimum and test thoroughly. Have a fallback: if TTS fails, show visual-only instructions.

5. **SwiftUI Map camera behavior during navigation**
   - What we know: `MapCameraPosition.userLocation(followsHeading: true)` works for passive map viewing.
   - What's unclear: How to smoothly transition the camera when the map needs to show both the route preview (zoomed out) and active navigation (zoomed in, heading-following).
   - Recommendation: Use `.userLocation(followsHeading: true)` during navigation. Use `.automatic` or `.camera(MapCamera(...))` for route preview zoom. Animate transitions.

## Sources

### Primary (HIGH confidence)
- [Apple: MKDirections](https://developer.apple.com/documentation/mapkit/mkdirections) -- Route calculation API
- [Apple: MKRoute](https://developer.apple.com/documentation/mapkit/mkroute) -- Route data structure with steps, distance, ETA
- [Apple: MKRoute.Step](https://developer.apple.com/documentation/mapkit/mkroute/step) -- Turn-by-turn step data
- [Apple: MKLocalSearchCompleter](https://developer.apple.com/documentation/mapkit/mklocalsearchcompleter) -- Search autocomplete
- [Apple: AVSpeechSynthesizer](https://developer.apple.com/documentation/avfaudio/avspeechsynthesizer) -- Text-to-speech
- [Apple: usesApplicationAudioSession](https://developer.apple.com/documentation/avfaudio/avspeechsynthesizer/usesapplicationaudiosession) -- System-managed audio ducking
- [Apple: MKTileOverlay](https://developer.apple.com/documentation/mapkit/mktileoverlay) -- Custom tile overlays
- [Apple: Audio Guidelines By App Type](https://developer.apple.com/library/archive/documentation/Audio/Conceptual/AudioSessionProgrammingGuide/AudioGuidelinesByAppType/AudioGuidelinesByAppType.html) -- Navigation audio session pattern
- [Apple: WWDC20 Create a seamless speech experience](https://developer.apple.com/videos/play/wwdc2020/10022/) -- AVSpeechSynthesizer best practices
- [Apple: WWDC18 AVSpeechSynthesizer: Making iOS Talk](https://developer.apple.com/videos/play/wwdc2018/236/) -- Delegate pattern, audio session lifecycle
- [Apple: WWDC23 Meet MapKit for SwiftUI](https://developer.apple.com/videos/play/wwdc2023/10043/) -- MapPolyline, MapContentBuilder
- [Apple: Handling location updates in the background](https://developer.apple.com/documentation/corelocation/handling-location-updates-in-the-background) -- Background modes
- [Apple: Energy Efficiency Guide - Location Best Practices](https://developer.apple.com/library/archive/documentation/Performance/Conceptual/EnergyGuide-iOS/LocationBestPractices.html) -- Battery optimization
- [OpenStreetMap Tile Usage Policy](https://operations.osmfoundation.org/policies/tiles/) -- Prohibits offline pre-downloading

### Secondary (MEDIUM confidence)
- [Create with Swift: Getting Directions in MapKit with SwiftUI](https://www.createwithswift.com/getting-directions-in-mapkit-with-swiftui/) -- MKDirections + MapPolyline code examples
- [Create with Swift: Using MapPolyline overlays](https://www.createwithswift.com/using-mappolyline-overlays-in-mapkit-with-swiftui/) -- MapPolyline styling (stroke, dash, gradient)
- [Polpiella: Building a searchable map with SwiftUI](https://www.polpiella.dev/mapkit-and-swiftui-searchable-map/) -- MKLocalSearchCompleter + SwiftUI integration pattern
- [Stadia Maps: Using tiles in MapKit](https://docs.stadiamaps.com/tutorials/using-stadia-maps-tile-layers-in-mapkit/) -- Tile overlay integration with caching
- [MapCache GitHub](https://github.com/merlos/MapCache) -- Reference implementation for CachedTileOverlay pattern
- [ASCIIwwdc: WWDC18 Session 236](https://asciiwwdc.com/2018/sessions/236) -- AVSpeechSynthesizer delegate lifecycle
- [Mapbox Navigation SDK: Rerouting](https://docs.mapbox.com/ios/navigation/guides/turn-by-turn-navigation/rerouting/) -- Industry standard 50m off-route threshold reference
- [Stadia Maps Pricing](https://stadiamaps.com/pricing/) -- Free tier: 200K credits/month

### Tertiary (LOW confidence)
- AVSpeechSynthesizer iOS 17 bugs -- reported in Apple Developer Forums but unclear fix status
- Point-to-polyline distance algorithm -- standard geometry but the lat/lng approximation needs validation
- Voice prompt distance thresholds (8-second rule) -- based on navigation industry convention, not Apple-documented
- MKDirections throttle limit (~50 rapid calls) -- community-reported, no official Apple documentation

## Metadata

**Confidence breakdown:**
- Route calculation (MKDirections): HIGH -- stable, well-documented Apple API
- Route display (MapPolyline): HIGH -- native SwiftUI iOS 17+, verified with multiple sources
- Turn-by-turn logic: MEDIUM -- MKRoute.Step data is documented, but step-tracking logic is custom
- Voice navigation: HIGH for basic TTS, MEDIUM for audio ducking lifecycle
- Off-route detection: MEDIUM -- algorithm is custom, threshold needs real-world tuning
- Offline tiles: MEDIUM -- MKTileOverlay pattern is known, but route corridor pre-download is custom
- Background navigation: HIGH -- well-documented iOS background modes
- Search: HIGH -- MKLocalSearchCompleter is stable and well-documented

**Research date:** 2026-02-08
**Valid until:** 2026-03-08 (30 days -- stable Apple frameworks)
