# Project Research Summary

**Project:** Nasqa Ride
**Domain:** iOS motorcycle navigation app
**Researched:** 2026-02-07
**Confidence:** MEDIUM-HIGH

## Executive Summary

Nasqa Ride is a glove-friendly motorcycle navigation app that combines turn-by-turn GPS navigation, offline maps, ride recording, and integrated music/call controls. The research reveals this is a hybrid product: part navigation app (like Scenic/Calimoto), part cockpit interface (unique positioning). The recommended approach is to build on modern iOS 17+ APIs (SwiftUI, MapKit, SwiftData) with a dual-persistence strategy: GRDB for high-frequency GPS breadcrumbs and SwiftData for user data.

The core technical challenge is offline map capability. MapKit provides routing and display but has zero built-in offline support for third-party apps. This requires a custom MKTileOverlay subclass with route-corridor tile pre-downloading and offline-aware rerouting logic. The second major challenge is Bluetooth audio session management—voice navigation, music controls, and phone calls all compete for the same audio channel and must be orchestrated carefully to avoid killing the user's music playback.

Critical risks center on battery life (background GPS can drain 100% in 4-6 hours without proper power management) and App Store rejection for background mode misuse. Both are preventable with proper architecture: adaptive GPS accuracy, pause detection, and well-documented Info.plist justifications. The unique opportunity here is the "cockpit positioning"—no competitor combines navigation + music + calls + screen lock in a truly glove-first interface.

## Key Findings

### Recommended Stack

Target iOS 17.0 minimum to unlock the modern Apple stack: SwiftUI with @Observable macro, SwiftData for persistence, and the rebuilt MapKit SwiftUI API with MapContentBuilder. Use Swift 6.2.3 in Swift 5 language mode initially (strict concurrency creates too much friction for a first-time iOS developer). The stack is intentionally conservative—SwiftUI + Apple frameworks only, with just two SPM dependencies: GRDB.swift for GPS breadcrumb storage and Spotify iOS SDK for music control.

**Core technologies:**
- **SwiftUI (iOS 17+):** Primary UI framework—declarative layout makes giant glove-friendly buttons trivial
- **MapKit (iOS 17+):** Maps and routing—use MKTileOverlay subclass for offline tile caching (MapKit has no offline routing API, only display)
- **CoreLocation (iOS 17+, prefer 18+):** GPS tracking—use CLLocationManager delegate pattern (more reliable than CLLocationUpdate async API which has known iOS 17 bugs)
- **GRDB.swift 7.9.0:** High-frequency GPS breadcrumb storage—direct SQLite with WAL mode for concurrent reads/writes during background recording
- **SwiftData (iOS 17+):** User-facing data (saved routes, preferences)—tight SwiftUI integration via @Query property wrapper
- **AVAudioSession + MPRemoteCommandCenter:** Media control integration—critical for Bluetooth helmet audio routing

**Why two persistence layers:** Deliberate split. GRDB handles the "hot path"—background GPS writes every second with minimal overhead. SwiftData handles the "warm path"—user data that changes infrequently but needs SwiftUI binding. Trying to use SwiftData for breadcrumbs would create performance issues.

**Critical stack decision:** iOS 17 is the inflection point. The entire modern Apple stack arrives here—SwiftUI MapKit rebuilt with MapContentBuilder, SwiftData replaces Core Data, and async CoreLocation APIs land. iOS 17+ covers 90%+ of active devices in Feb 2026.

### Expected Features

The user's proposed v1 scope is well-targeted but has critical gaps. Voice turn-by-turn navigation is missing from the spec but is THE primary way riders consume navigation (riders cannot safely look at screen while riding). Screen lock mode was deferred to v2 but should be v1—rain and vibration cause ghost touches constantly, and a basic touch lock is trivially simple to implement.

**Must have (table stakes):**
- Turn-by-turn voice navigation via Bluetooth headset—primary rider interface, more important than visual map
- Real-time map with route display—visual confirmation
- Automatic rerouting (must work offline)—standard GPS behavior
- Offline map tile caching with pre-download—cellular dead zones are where the best riding happens
- Glove-operable interface (60pt+ touch targets, not just 20mm)—THE core differentiator
- GPS breadcrumb recording in background—survives app switches
- Screen lock mode—disable touches except unlock gesture; essential for rain/vibration
- Sunlight-readable display mode—high contrast, thick route lines
- Avoid road type preferences (avoid highways, unpaved)—motorcycle-specific routing

**Should have (competitive advantage):**
- Integrated music controls—no competitor offers this; riders currently switch between nav app and Spotify (dangerous at speed)
- Integrated call management—glove-friendly accept/reject with Siri speed-dial
- 5-screen swipe architecture—radical simplification vs. cluttered competitor UIs
- Background ride recording that survives app switches—many apps stop when backgrounded

**Defer (v2+):**
- Social community/route sharing—massive engineering investment; export GPX for v1, community later
- Curvy/twisty road algorithm—requires custom routing engine; standard routing for v1
- Lean angle measurement—phone-based lean angle is inaccurate and misleading
- Crash detection—Apple already does this (iPhone 14+); high liability risk
- Built-in dashcam—competing with GoPro on a phone is futile

**Critical insight from competitor analysis:** No app combines navigation + music + calls + screen lock in a glove-first interface. Every app is navigation-first with glove support as an afterthought. Nasqa's opportunity is being the **motorcycle cockpit app**—the single app opened before every ride and never left.

### Architecture Approach

Use MVVM (Model-View-ViewModel) with a thin Service layer. This is the dominant pattern for SwiftUI apps and the best fit for a first-time iOS developer. Views are declarative SwiftUI structs, ViewModels are @Observable classes owned by Views via @State, and Services are long-lived singletons injected via SwiftUI Environment.

**Major components:**
1. **LocationService** — Wraps CLLocationManager delegate, publishes location stream, manages background tracking and power states. This is the heartbeat of the app—feeds map, ride recording, route deviation detection.
2. **MapTileService** — Custom MKTileOverlay subclass for offline tile caching. Checks disk cache first, falls back to network. LRU eviction when cache exceeds size limit.
3. **RouteService** — MKDirections for route calculation, rerouting logic, turn-by-turn state. Critical limitation: MKDirections requires network—must pre-cache full route polyline and maneuver list for offline.
4. **AudioService** — AVAudioSession configuration, Bluetooth routing detection. Must dynamically switch between .playback (music/nav) and .playAndRecord (calls) to maintain A2DP stereo quality.
5. **MediaControlService** — MPRemoteCommandCenter + MPNowPlayingInfoCenter integration. Acts as remote for Spotify/Apple Music.
6. **RideRecordingService** — Consumes LocationService stream, writes GPS breadcrumbs to GRDB, computes ride statistics.

**Key architecture patterns:**
- @Observable ViewModel with @State ownership (iOS 17+)—fine-grained reactivity, cleaner than ObservableObject
- CLLocationManager delegate bridge (not async API)—more reliable for background location on iOS 17
- UIViewRepresentable for MKMapView—SwiftUI's native Map lacks tile overlay support
- TabView with .page style—swipeable screen navigation, perfect for gloved hands

**Build order implication:** Location and Map are foundation (Phase 1). Navigation/routing builds on that (Phase 2). Ride recording is somewhat independent (Phase 3). Media/audio comes last (Phase 4)—enhances experience but not foundational.

### Critical Pitfalls

1. **Background GPS draining battery in hours** — Continuous high-accuracy GPS without power management kills battery in 4-6 hours. Prevention: Use adaptive accuracy (best accuracy only within 500m of maneuver, degrade on straights), set pausesLocationUpdatesAutomatically = true, configure activityType = .automotiveNavigation, only enable allowsBackgroundLocationUpdates during active navigation. Test on real device unplugged. Address in Phase 1—power states must be designed into LocationService architecture from the start.

2. **Location permission denial cascade** — Requesting "Always Allow" upfront shows scary dialog, users deny, app permanently stuck. Prevention: Show custom pre-permission screen explaining WHY, start with requestWhenInUseAuthorization(), only upgrade to requestAlwaysAuthorization() after user starts first ride (experienced value), handle all 5 authorization states gracefully, provide Settings redirect for denied state. Address in Phase 1—permission flow is part of onboarding UX.

3. **MapKit cannot do offline routing** — MKDirections.calculate() requires network. Apple Maps app has offline maps but MapKit framework doesn't expose this to third-party apps. Prevention: Pre-calculate and cache full route polyline + maneuver list before ride starts (while online), implement "route following" logic that tracks GPS against cached route, use OSRM or Mapbox SDK if true offline re-routing is needed. Address in Phase 1—this is a FOUNDATIONAL decision that affects entire navigation data layer.

4. **App Store rejection for background mode abuse** — Declaring UIBackgroundModes without justification gets rejected. Prevention: Only declare background modes that are actively used (location for turn-by-turn, audio for voice directions), write detailed Review Notes explaining motorcycle navigation use case, ensure NSLocationAlwaysAndWhenInUseUsageDescription specifically mentions motorcycle navigation, include complete Privacy Manifest. Address in Phase 2-3—need working background navigation before justification is credible.

5. **Audio session conflicts killing user's music** — Activating AVAudioSession with .playback category silences user's music, and music doesn't resume after nav prompt. Prevention: Use category .playback with options .duckOthers AND .interruptSpokenAudioAndMixWithOthers, only activate session when voice prompt plays, deactivate with setActive(false, options: .notifyOthersOnDeactivation) after prompt finishes, do NOT register for MPRemoteCommandCenter for nav prompts (only for media control feature). Address in Phase 2—audio session lifecycle must be designed when voice directions are implemented.

6. **iPhone camera damage from motorcycle vibration** — Not a code pitfall but product risk. High-frequency engine vibrations permanently damage iPhone OIS/autofocus. Apple published official warning. Prevention: Include in-app warning during onboarding citing Apple support article, design audio-first navigation to reduce screen-viewing incentive, recommend vibration-dampening mounts. Address in Phase 1—fundamental UX decision (audio-first vs. screen-first) affects entire architecture.

## Implications for Roadmap

Based on research, suggested phase structure:

### Phase 1: Foundation & Location
**Rationale:** Location is the heartbeat—everything depends on it. Map display is the primary screen. Get these working and you have a functional skeleton. This phase addresses the 3 critical architectural decisions that cannot be deferred: power management strategy, permission flow, and offline approach.

**Delivers:**
- Project structure, SwiftUI TabView shell with paged navigation
- LocationService with CLLocationManager delegate, permission handling, and power states
- Basic Map screen (MKMapView via UIViewRepresentable) showing user location
- Onboarding flow with custom pre-permission screen and vibration warning

**Addresses (from FEATURES.md):**
- Glove-first UI system (60pt+ touch targets, design system established)
- 5-screen swipe architecture (framework for all content)
- Screen lock mode (basic implementation—one giant lock button)

**Avoids (from PITFALLS.md):**
- Battery drain (power management designed in from start)
- Permission denial cascade (progressive permission UX)
- Camera damage liability (onboarding warning)

### Phase 2: Core Navigation
**Rationale:** Navigation is the core feature. Offline tiles and routing build on the Map foundation from Phase 1. This phase resolves the offline routing challenge—either accept MapKit limitations (online-only routing, pre-cached routes for offline) or integrate OSRM/Mapbox for true offline routing.

**Delivers:**
- MapTileService with custom MKTileOverlay for offline tile caching
- RouteService using MKDirections for route calculation
- Route display on map (MKPolyline overlay)
- Turn-by-turn voice navigation via Bluetooth
- Automatic rerouting with offline awareness
- Destination search (online with offline fallback)
- Route corridor tile pre-downloading

**Uses (from STACK.md):**
- MapKit MKDirections, MKTileOverlay, MKPolyline
- AVAudioSession + AVSpeechSynthesizer for voice prompts
- OpenStreetMap tiles as overlay source

**Implements (from ARCHITECTURE.md):**
- RouteService component
- MapTileService component
- Audio session lifecycle management (transient activation for voice prompts)

**Avoids (from PITFALLS.md):**
- MapKit offline routing gap (pre-cache strategy)
- Audio session killing music (proper duck/deactivate cycle)

### Phase 3: Ride Recording
**Rationale:** Ride recording depends on LocationService (Phase 1) and benefits from route awareness (Phase 2) but can be developed somewhat independently. This phase introduces the dual-persistence strategy (GRDB + SwiftData).

**Delivers:**
- RideRecordingService with GPS breadcrumb recording
- GRDB integration for breadcrumb storage
- SwiftData models (Ride, Route, Waypoint)
- Ride dashboard screen (speed, distance, elapsed time, elevation)
- Ride history with basic stats
- GPX export functionality

**Uses (from STACK.md):**
- GRDB.swift 7.9.0 for high-frequency writes
- SwiftData for ride metadata
- Background ModelContext for non-blocking writes

**Implements (from ARCHITECTURE.md):**
- RideRecordingService component
- Dual-persistence pattern
- Background location that survives app switches

**Avoids (from PITFALLS.md):**
- SwiftData performance issues (GRDB for hot path)
- Data loss on crash (write to disk in batches, not memory)

### Phase 4: Media & Call Integration
**Rationale:** Media features are independent of navigation/ride recording. They enhance the experience but are not foundational. Build last so core app works without them. This is the differentiator—no competitor has integrated music controls in a glove-friendly nav interface.

**Delivers:**
- AudioService with Bluetooth detection and A2DP/HFP routing
- MediaControlService (MPRemoteCommandCenter integration)
- Media control screen (play/pause, skip, track info)
- Call management screen (accept/reject via CallKit)
- Siri speed dial integration
- Bluetooth routing UI (show connected device)

**Uses (from STACK.md):**
- AVAudioSession with category switching (.playback for music, .playAndRecord for calls)
- MPRemoteCommandCenter + MPNowPlayingInfoCenter
- Spotify iOS SDK 5.0.1 for Spotify control
- MusicKit for Apple Music
- CallKit for call state monitoring

**Implements (from ARCHITECTURE.md):**
- MediaControlService component
- AudioService with dynamic category management
- Bluetooth A2DP maintenance (avoid HFP quality drop)

**Avoids (from PITFALLS.md):**
- Bluetooth audio quality drop (use .playback for music, not .playAndRecord)
- Audio session conflicts (separate sessions for nav vs. media)

### Phase 5: Polish & Optimization
**Rationale:** Polish comes after features work. This phase addresses the remaining table-stakes features and optimization for real-world motorcycle conditions.

**Delivers:**
- Sunlight-readable display mode (high contrast, auto-brightness)
- Night mode (dark map theme)
- Avoid road type routing preferences (Settings integration)
- Battery optimization (adaptive accuracy refinement)
- Thermal management (CPU throttling when phone overheats in sun)
- Memory pressure handling (tile cache eviction under load)
- Error handling polish (permission denied, Bluetooth disconnects, GPS loss)
- Waypoint support (3-5 via-points for multi-stop rides)

**Addresses (from FEATURES.md):**
- Sunlight readability (critical for motorcycles)
- Motorcycle-specific routing
- Weather widget (Stats screen)
- Fuel station POI overlay

**Avoids (from PITFALLS.md):**
- Thermal throttling (monitor ProcessInfo.thermalState)
- OLED burn-in (screen dimming, element shifting)
- Memory leaks during long rides (Instruments profiling)

### Phase Ordering Rationale

- **Phase 1 first:** Location and Map are hard dependencies for everything else. Permission flow and power management cannot be retrofitted—they must be designed into the foundation.
- **Phase 2 before Phase 3:** Ride recording benefits from route awareness (knowing if rider is on/off route). Navigation is the core value proposition—get it working before secondary features.
- **Phase 3 before Phase 4:** Ride recording is more central to the motorcycle nav experience than media controls. Riders want their rides tracked; media controls are nice-to-have.
- **Phase 4 last:** Media/call integration is the unique differentiator but not foundational. The app must work as a nav app without these features. Building them last ensures the core is solid.
- **Phase 5 is polish:** No new features, just optimization and edge case handling. Requires the full app to be functional for meaningful testing.

### Research Flags

Phases likely needing deeper research during planning:

- **Phase 2 (Offline Maps):** Complex integration. The offline tile corridor pre-download logic is custom work with sparse authoritative sources. The offline routing decision (accept MapKit limitations vs. integrate OSRM) requires prototype validation. Medium confidence on implementation approach.

- **Phase 4 (Audio Integration):** Bluetooth A2DP/HFP routing, AVAudioSession category juggling, and Spotify SDK integration all have nuanced edge cases. Multiple audio sources competing requires holistic design. Medium-high confidence but likely needs iteration.

Phases with standard patterns (skip research-phase):

- **Phase 1 (Foundation):** Well-documented. CLLocationManager delegate pattern, SwiftUI basics, permission flows are all covered extensively in Apple docs and tutorials. High confidence.

- **Phase 3 (Ride Recording):** Straightforward CoreLocation recording, GRDB is well-documented, SwiftData integration is standard. High confidence.

- **Phase 5 (Polish):** Optimization patterns are well-established (Instruments profiling, thermal monitoring, memory warnings). High confidence.

## Confidence Assessment

| Area | Confidence | Notes |
|------|------------|-------|
| Stack | HIGH | Core stack (SwiftUI, MapKit, CoreLocation) verified via Apple docs and multiple authoritative sources. GRDB and Spotify SDK versions confirmed via GitHub releases. iOS 17 deployment target rationale solid (90%+ device coverage). |
| Features | MEDIUM | Competitor feature analysis based on app reviews and comparison articles (not direct hands-on testing). Voice nav importance validated by multiple rider forums. Screen lock gap identified from user pain points. |
| Architecture | MEDIUM-HIGH | MVVM for SwiftUI universally recommended. CLLocationManager delegate approach confirmed reliable. UIViewRepresentable for MKMapView is standard pattern. Some uncertainty on optimal offline tile caching strategy (custom implementation). |
| Pitfalls | HIGH | Majority verified with Apple official docs (battery, permissions, background modes, audio sessions). Community sources (twocentstudios.com CoreLocation tips) provide practical validation. Camera damage confirmed by Apple support article. |

**Overall confidence:** MEDIUM-HIGH

### Gaps to Address

Research areas where confidence is lower or validation needed during implementation:

- **Offline routing engine decision:** MapKit provides routing but requires network. For true offline re-routing, need OSRM or Mapbox. Research documents the limitation but doesn't prescribe solution. Decision point: Accept online-only routing with pre-cached routes (simpler, fewer dependencies) or integrate offline routing engine (full offline capability, added complexity). Recommend prototyping both in Phase 2 planning.

- **Route corridor tile pre-download algorithm:** Which tiles to download for a route corridor (zoom levels, buffer distance, storage estimation) is custom logic with no authoritative source. Recommend research-phase spike during Phase 2 to validate tile density and storage requirements for typical motorcycle routes.

- **Spotify SDK vs. MusicKit priority:** User requested music control but didn't specify Spotify vs. Apple Music priority. Spotify SDK requires Spotify app installed and acts as remote. MusicKit plays directly. Both should be supported, but which to build first affects Phase 4 sequencing. Validate with user during planning.

- **iOS 17 vs. iOS 18 minimum:** Research recommends iOS 17 for @Observable and SwiftData, but flags iOS 18 for stable CLLocationUpdate and CLBackgroundActivitySession. If development starts mid-2026, iOS 18 minimum becomes viable (iOS 17 share drops). Reassess deployment target at planning time based on current adoption data.

- **CarPlay entitlement timing:** Research flags CarPlay as Phase 5 (v2+) but Apple entitlement approval takes days-to-weeks. If CarPlay is desired for v1, apply for entitlement early in Phase 1 even if implementation happens later. Confirm user priority.

## Sources

### Primary (HIGH confidence)

**Apple Official Documentation:**
- [MapKit for SwiftUI](https://developer.apple.com/documentation/mapkit/mapkit-for-swiftui) — iOS 17+ MapContentBuilder API
- [CLBackgroundActivitySession](https://developer.apple.com/documentation/corelocation/clbackgroundactivitysession-3mzv3) — Background location sessions
- [Handling location updates in the background](https://developer.apple.com/documentation/corelocation/handling-location-updates-in-the-background) — Background GPS requirements
- [MPNowPlayingInfoCenter](https://developer.apple.com/documentation/mediaplayer/mpnowplayinginfocenter) — Now Playing metadata
- [MKDirections](https://developer.apple.com/documentation/mapkit/mkdirections) — Route calculation
- [MKTileOverlay](https://developer.apple.com/documentation/mapkit/mktileoverlay) — Custom tile overlays
- [AVAudioSession allowBluetoothA2DP](https://developer.apple.com/documentation/avfaudio/avaudiosessioncategoryoptions/avaudiosessioncategoryoptionallowbluetootha2dp) — Bluetooth audio routing
- [Audio Guidelines By App Type](https://developer.apple.com/library/archive/documentation/Audio/Conceptual/AudioSessionProgrammingGuide/AudioGuidelinesByAppType/AudioGuidelinesByAppType.html) — Navigation app audio recommendations
- [App Store Review Guidelines](https://developer.apple.com/app-store/review/guidelines/) — Background mode requirements
- [iPhone Camera Vibration Warning](https://support.apple.com/en-us/102175) — Official Apple warning

**Package Repositories:**
- [GRDB.swift v7.9.0](https://github.com/groue/GRDB.swift) — SQLite toolkit, released Dec 2025
- [Spotify iOS SDK v5.0.1](https://github.com/spotify/ios-sdk/releases) — Released Aug 2025

### Secondary (MEDIUM confidence)

**Community Technical Resources:**
- [Core Location Modern API Tips](https://twocentstudios.com/2024/12/02/core-location-modern-api-tips/) — Practical iOS 17/18 CoreLocation guidance, documents CLLocationUpdate bugs
- [TelemetryDeck iOS Market Share](https://telemetrydeck.com/survey/apple/iOS/majorSystemVersions/) — iOS version adoption data
- [Hacking with Swift: MVVM in SwiftUI](https://www.hackingwithswift.com/books/ios-swiftui/introducing-mvvm-into-your-swiftui-project) — Architecture pattern guidance
- [SwiftLee: @Observable Macro](https://www.avanderlee.com/swiftui/observable-macro-performance-increase-observableobject/) — iOS 17+ state management

**Competitor Analysis:**
- [Scenic Motorcycle Navigation](https://scenic.app/) — Glove-friendly design, offline maps, community routes
- [Calimoto](https://calimoto.com/en) — Curvy routing, lean angle, premium features
- [REVER](https://apps.apple.com/us/app/rever-motorcycle-gps-rides/id975571447) — Community routes, ride recording
- [Motobit: 5 Best Motorcycle Apps 2025](https://www.getmotobit.com/the-5-best-motorcycle-apps/) — Competitor comparison
- [CarPlay Motorcycle: Best Apps 2025](https://carplaymotorcycle.com/blogs/all/best-motorcycle-navigation-apps-in-2025) — Feature comparison

### Tertiary (LOW confidence, needs validation)

**Market Data (WebSearch-sourced):**
- iOS 26 = iOS 19 rebrand with year-based versioning — multiple sources confirm but details may evolve
- Xcode 26 mandatory for App Store submission April 2026 — check Apple Upcoming Requirements closer to date
- iOS 18 adoption at 28% as of Feb 2026 — TelemetryDeck data, validate during planning

---
*Research completed: 2026-02-07*
*Ready for roadmap: yes*
