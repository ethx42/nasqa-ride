# Stack Research

**Domain:** iOS motorcycle navigation app with offline maps, background GPS, and media control
**Researched:** 2026-02-07
**Confidence:** MEDIUM-HIGH (core stack verified; some edge cases need phase-specific validation)

---

## Deployment Target Recommendation

**Target iOS 17.0 as minimum deployment.**

| Factor | iOS 16 | iOS 17 | iOS 18 |
|--------|--------|--------|--------|
| Market share (Feb 2026) | ~5% | ~10-15% | ~28% (declining, most migrated to iOS 26) |
| SwiftData | Not available | Available (first release) | Available (improved) |
| MapKit SwiftUI rewrite | Old deprecated API | **New MapContentBuilder API** | Minor additions |
| CLLocationUpdate (modern) | Not available | Available (buggy) | Available (stable) |
| CLBackgroundActivitySession | Not available | Partial | **Full support** |
| Swift Concurrency maturity | Basic | Good | Excellent |

**Rationale:** iOS 17 is the inflection point where the entire modern Apple stack arrives: SwiftUI MapKit gets rebuilt from scratch with MapContentBuilder, SwiftData replaces Core Data, and the new async CoreLocation APIs land. Targeting iOS 16 means you lose all of these and must write legacy code paths. Since Nasqa Ride is a greenfield project and the combined iOS 17+ population exceeds 90% of active devices, iOS 17 is the right floor.

**However, prefer iOS 18+ APIs where possible** via `if #available(iOS 18, *)` checks. The modern CoreLocation APIs (CLLocationUpdate, CLServiceSession) are only reliable starting iOS 18. The background GPS tracking feature should use the iOS 18 path as primary and fall back to CLLocationManager for iOS 17.

**Confidence: HIGH** -- Verified via TelemetryDeck adoption data, Apple developer documentation, and multiple sources confirming the iOS 17 MapKit rewrite.

---

## Recommended Stack

### Core Technologies

| Technology | Version | Purpose | Why Recommended | Confidence |
|------------|---------|---------|-----------------|------------|
| **Swift** | 6.2.3 | Language | The only language for new iOS projects. Xcode 26.2 ships Swift 6.2.3. Start with Swift 5 language mode (set `SWIFT_STRICT_CONCURRENCY=targeted`) and adopt Swift 6 strict concurrency incrementally. A first-time developer should not fight the concurrency checker from day one. | HIGH |
| **SwiftUI** | iOS 17+ | UI framework | SwiftUI is the standard for new projects in 2026. For Nasqa Ride specifically: declarative layout makes giant glove-friendly buttons trivial, `.frame(minWidth: 80, minHeight: 80)` plus padding. Motorcycle UI is mostly simple large controls -- SwiftUI excels here. Use UIKit via `UIViewRepresentable` only for the map view if SwiftUI MapKit gaps require it. | HIGH |
| **MapKit** | iOS 17+ | Maps & routing | Project requirement. The iOS 17 rewrite delivers MapContentBuilder, MapCameraPosition, MapPolyline for route display, and MKDirections for routing. This covers Nasqa Ride's core map needs. Does NOT provide offline tiles natively (see Offline Maps section below). | HIGH |
| **CoreLocation** | iOS 17+ (prefer 18+) | GPS tracking | Dual approach: Use modern `CLLocationUpdate` async stream (iOS 18+) as primary, with `CLLocationManager` delegate fallback for iOS 17. `CLBackgroundActivitySession` enables background GPS without a Live Activity. Set `activityType = .automotiveNavigation` for motorcycle use. | HIGH |
| **Xcode** | 26.2+ (26.3 RC available) | IDE | Required for App Store submission starting April 2026. Ships iOS 26 SDK. Includes AI-assisted coding tools. | HIGH |

### Data Persistence

| Technology | Version | Purpose | Why Recommended | Confidence |
|------------|---------|---------|-----------------|------------|
| **GRDB.swift** | 7.9.0 | GPS breadcrumb storage | **Use GRDB, not SwiftData, for GPS breadcrumbs.** Breadcrumb recording happens in the background at high frequency (1-2 updates/sec). GRDB provides direct SQLite access with WAL mode for concurrent reads/writes, which is critical when the background location task writes while the UI reads. SwiftData is slower than Core Data, which is slower than direct SQLite. For a write-heavy workload like breadcrumb logging, GRDB is the right tool. Requires iOS 13+, Swift 6.1+, SPM support. | HIGH |
| **SwiftData** | iOS 17+ | User data (saved routes, preferences, waypoints) | Use SwiftData for user-facing data that integrates with SwiftUI views via `@Query`. Saved routes, favorite locations, ride history -- all benefit from SwiftData's automatic SwiftUI integration and `@Model` macro. Keep the two databases separate: GRDB for high-frequency writes, SwiftData for structured user data. | MEDIUM |

**Why two persistence layers?** This is a deliberate split:
- **GRDB** handles the "hot path" -- background GPS writes that happen every second, even when the app is backgrounded. WAL mode, direct SQLite, minimal overhead.
- **SwiftData** handles the "warm path" -- user data that changes infrequently but needs tight SwiftUI binding. The `@Query` property wrapper gives you live-updating views for free.

Trying to use SwiftData for breadcrumbs would create performance issues. Trying to use GRDB for everything would mean losing SwiftUI integration benefits.

### Media & Audio

| Technology | Version | Purpose | Why Recommended | Confidence |
|------------|---------|---------|-----------------|------------|
| **MPRemoteCommandCenter** | iOS 7.1+ | System media control | This is how you intercept play/pause/next/previous from the Lock Screen, Control Center, and Bluetooth headset buttons. Register command handlers for `.playCommand`, `.pauseCommand`, `.nextTrackCommand`, `.previousTrackCommand`. These commands work regardless of which app is playing audio -- they forward to whatever has the "Now Playing" session. | HIGH |
| **MPNowPlayingInfoCenter** | iOS 5+ | Now Playing metadata | Display current track info (title, artist, artwork, duration) on Lock Screen and Control Center. Update this whenever the playing track changes. Works with both Spotify and Apple Music. | HIGH |
| **AVAudioSession** | iOS 3+ | Audio session config | Configure with category `.playback` (not `.playAndRecord`) and options `.allowBluetooth`, `.allowBluetoothA2DP`. For music-only playback, `.playback` category maintains A2DP (high-quality stereo Bluetooth). Only switch to `.playAndRecord` if you need microphone input (calls), which drops to HFP (mono, low-quality). | HIGH |
| **Spotify iOS SDK** | 5.0.1 | Spotify playback control | App Remote SDK -- acts as a remote control for the Spotify app running on the same device. Requires Spotify app installed. Supports play/pause/skip, metadata, and album art. Min iOS 12. SPM supported. **Key limitation:** Spotify must be running; your app cannot play Spotify audio independently. | HIGH |
| **MusicKit** | iOS 15+ | Apple Music integration | `ApplicationMusicPlayer` provides native Apple Music playback control. Unlike Spotify SDK, this plays directly through your app. Requires Apple Music subscription for full catalog access. Use for Apple Music users. | MEDIUM |

**Audio Architecture Note for Bluetooth Helmets:**
Motorcycle helmet intercoms (Cardo, Sena, etc.) connect via Bluetooth A2DP for music and HFP for calls. Critical insight: **do NOT use `.playAndRecord` category for music** -- it forces HFP which is mono and terrible for music. Only switch to `.playAndRecord` when a call comes in, then switch back to `.playback` when the call ends. This requires active `AVAudioSession` category management.

**Confidence: HIGH** -- MPRemoteCommandCenter and AVAudioSession are stable, well-documented Apple APIs. Spotify SDK version verified via GitHub releases.

### Offline Maps

| Technology | Version | Purpose | Why Recommended | Confidence |
|------------|---------|---------|-----------------|------------|
| **Custom MKTileOverlay subclass** | iOS 7+ | Offline tile caching | **Build a custom CachedTileOverlay that subclasses MKTileOverlay.** Override `url(forTilePath:)` to check local disk cache first, fall back to network. This is the standard pattern for offline MapKit apps. Apple does NOT expose the Maps app's offline map data to third-party developers. | HIGH |
| **OpenStreetMap tiles** | N/A | Tile source | Use OSM raster tiles as overlay source: `https://tile.openstreetmap.org/{z}/{x}/{y}.png`. Free, no API key required (but respect usage policy -- max 2 req/sec, require attribution). For production, consider self-hosting or using a commercial provider (MapTiler, Stadia Maps) for higher rate limits. | MEDIUM |
| **Route corridor pre-download** | Custom | Offline along route | Before a ride, calculate which tiles cover the route corridor (route polyline + buffer zone), then download those tiles at relevant zoom levels (typically z13-z17 for road navigation). Store in app's Documents directory with LRU eviction. This is custom logic -- no library does exactly this for MapKit. | MEDIUM |

**The Offline Maps Challenge:** This is the hardest technical problem in Nasqa Ride. Apple's MapKit has zero built-in offline support for third-party apps. You must:
1. Overlay custom tiles on top of the base map (or replace the base map entirely when offline)
2. Build a tile downloader that pre-fetches a corridor around the planned route
3. Manage disk cache (tiles are ~20-50KB each; a route corridor might be 50-200MB depending on length and zoom levels)
4. Handle the transition between online (Apple Maps base + overlay) and offline (overlay only)

**Alternatives considered:** Mapbox SDK offers excellent offline support but adds a large dependency, costs money at scale, and means NOT using MapKit (contradicting project requirements). The MapCache library (github.com/merlos/MapCache) provides a ready-made caching MKTileOverlay but hasn't been updated recently and uses CocoaPods. The custom approach gives full control.

**Confidence: MEDIUM** -- The approach is well-established (MKTileOverlay subclass + OSM tiles), but the route corridor pre-download logic is custom work that will need careful implementation. Flag for deeper research during the offline maps phase.

### Background Processing

| Technology | Version | Purpose | Why Recommended | Confidence |
|------------|---------|---------|-----------------|------------|
| **CLBackgroundActivitySession** | iOS 17+ | Background GPS indicator | Creates the blue indicator bar showing the user that location is being tracked. Required for continuous background location without a Live Activity. Assign to a property (not a local variable) to keep the session alive. | HIGH |
| **Background Modes** | iOS 4+ | Entitlements | Enable `location` in UIBackgroundModes (Info.plist). Required for any background location work. Also enable `audio` if you want background audio playback/control. | HIGH |
| **BGTaskScheduler** | iOS 13+ | Background tasks | Use for periodic background work like syncing ride data or cleaning tile cache. Not needed for continuous GPS (that uses location background mode). | MEDIUM |

### Navigation & Routing

| Technology | Version | Purpose | Why Recommended | Confidence |
|------------|---------|---------|-----------------|------------|
| **MKDirections** | iOS 7+ | Route calculation | Calculates driving routes between two points. Returns `MKRoute` objects containing polyline geometry, step-by-step instructions, distance, and ETA. Free to use (Apple Maps data), no API key. Rate-limited but sufficient for single-user navigation. | HIGH |
| **MapPolyline** (SwiftUI) | iOS 17+ | Route display | `MapPolyline(route).stroke(.blue, lineWidth: 5)` -- renders the route directly on the SwiftUI Map. Part of the iOS 17 MapContentBuilder API. | HIGH |
| **MKRoute.Step** | iOS 7+ | Turn instructions | Each route step contains `.instructions` (human-readable text like "Turn left on Main St"), `.polyline`, `.distance`, and `.transportType`. Use these for turn-by-turn guidance display. | HIGH |

**Turn-by-Turn Limitation:** MapKit provides route calculation and step-by-step instructions, but does NOT provide real-time turn-by-turn navigation (the "in 200 meters, turn left" experience). For that, you either: (a) build it yourself by comparing GPS position against route steps and calculating distance to next maneuver, or (b) hand off to Apple Maps via `MKMapItem.openInMaps()`. For V1, recommend option (b) for actual navigation and use MapKit for route preview/visualization.

### Phone Call Management

| Technology | Version | Purpose | Why Recommended | Confidence |
|------------|---------|---------|-----------------|------------|
| **CallKit** | iOS 10+ | Call UI integration | `CXCallObserver` lets you detect incoming/active calls. Use this to trigger audio session switches (`.playback` to `.playAndRecord` for calls, then back). Cannot initiate or answer calls programmatically for non-VoIP apps. | MEDIUM |
| **CXCallObserver** | iOS 10+ | Call state monitoring | Monitor call state changes to manage audio routing and UI state. When a call starts, pause music playback and switch audio session. When call ends, resume. | MEDIUM |

### Dependency Management

| Tool | Purpose | Why |
|------|---------|-----|
| **Swift Package Manager** | All dependencies | SPM is the standard in 2026. Built into Xcode, no additional tooling needed. CocoaPods is effectively deprecated for new projects. Every library recommended here supports SPM. |

### Development Tools

| Tool | Purpose | Notes |
|------|---------|-------|
| **Xcode 26.2+** | IDE, build, debug | Required. Includes Instruments for profiling GPS power usage. Use the Location simulation feature extensively. |
| **Instruments (Energy Log)** | Battery profiling | Critical for a GPS-heavy app. Profile background location impact early. |
| **Xcode Previews** | SwiftUI iteration | Use previews heavily for the giant-button UI. Much faster than simulator for layout work. |
| **iOS Simulator** | Testing | Good for UI but useless for GPS. Background location, Bluetooth, and real GPS require a physical device. |
| **TestFlight** | Beta testing | Essential for testing real-world motorcycle scenarios. GPS accuracy, background behavior, and Bluetooth audio all need real-device testing. |

---

## Alternatives Considered

| Category | Recommended | Alternative | Why Not the Alternative |
|----------|-------------|-------------|------------------------|
| UI Framework | SwiftUI | UIKit | SwiftUI is faster for a solo developer, better for simple large-button layouts. Only use UIKit via UIViewRepresentable if SwiftUI MapKit has gaps (custom tile overlays). |
| UI Framework | SwiftUI | SwiftUI + UIKit hybrid | Likely needed for the map view (MKMapView via UIViewRepresentable) to access tile overlay features not yet in SwiftUI MapKit. This is fine -- use SwiftUI as primary, UIKit as escape hatch. |
| Map SDK | MapKit | Mapbox | Mapbox has better offline support but costs money, adds large binary size, contradicts project requirement of MapKit, and is overkill for single-user app. |
| Map SDK | MapKit | Google Maps SDK | Same issues as Mapbox plus Google Maps styling doesn't match iOS well. Not needed. |
| GPS Breadcrumbs | GRDB | SwiftData | SwiftData is measurably slower for high-frequency writes. GPS breadcrumbs are a write-heavy, append-only workload where raw SQLite performance matters. |
| GPS Breadcrumbs | GRDB | Core Data | Core Data is faster than SwiftData but still slower than GRDB for this specific workload, and adds unnecessary complexity compared to GRDB's straightforward SQL-based approach. |
| User Data | SwiftData | GRDB for everything | SwiftData's `@Query` integration with SwiftUI views is worth the tradeoff for user-facing data. Different tools for different jobs. |
| Tile Source | OSM Raster | Vector tiles (OpenMapTiles) | Vector tiles are smaller and more flexible but require MapLibre GL for rendering, which means abandoning MapKit. Raster tiles work directly with MKTileOverlay. |
| Dependency Mgmt | SPM | CocoaPods | CocoaPods is legacy. SPM is built into Xcode. All recommended libraries support SPM. |
| Language Mode | Swift 5 mode | Swift 6 strict | Swift 6 strict concurrency is the future but creates a wall of compiler errors for a first-time iOS developer. Start in Swift 5 mode with `targeted` concurrency checking, upgrade later. |

---

## What NOT to Use

| Avoid | Why | Use Instead |
|-------|-----|-------------|
| **Objective-C** | Dead language for new projects. All modern APIs, tutorials, and community support are Swift-first. | Swift |
| **Storyboards / Interface Builder** | Legacy UI approach. SwiftUI is faster to iterate, easier to version control, and better documented for new developers in 2026. | SwiftUI |
| **CocoaPods** | Effectively deprecated. Adds complexity (Workspace files, Ruby dependency). SPM is built into Xcode. | Swift Package Manager |
| **Realm** | Third-party database that adds binary size, has its own threading model, and is unnecessary when GRDB + SwiftData cover all needs. | GRDB + SwiftData |
| **Google Maps SDK / Mapbox SDK** | Unnecessary complexity and cost. MapKit is free, built-in, and sufficient for this use case when combined with custom tile overlay for offline. | MapKit + custom tile overlay |
| **CoreData** (for new code) | SwiftData replaces Core Data for user-facing data with better SwiftUI integration. Core Data's NSManagedObject subclassing and fetch request boilerplate is unnecessary for a new project. | SwiftData |
| **Combine** (for new code) | Swift Concurrency (async/await, AsyncStream) replaces Combine for new code in 2026. Combine still works but is not the direction Apple is investing in. | async/await, AsyncStream |
| **UIKit navigation** (UINavigationController) | SwiftUI's `NavigationStack` (iOS 16+) handles the screen-swipe navigation Nasqa Ride needs. No need to bridge to UIKit navigation. | SwiftUI NavigationStack |
| **`.playAndRecord` audio for music** | Forces Bluetooth to HFP (mono, low quality). Terrible for helmet speakers during music playback. Only use for active phone calls. | `.playback` category with `.allowBluetoothA2DP` |

---

## Stack Patterns by Variant

**If you decide to support iOS 16 (not recommended):**
- Lose SwiftData -- must use Core Data instead
- Lose MapContentBuilder -- must use deprecated SwiftUI Map API or UIViewRepresentable
- Lose CLLocationUpdate/CLBackgroundActivitySession -- must use only CLLocationManager
- GRDB still works (iOS 13+)
- Adds significant complexity for ~5% of users

**If you decide iOS 18 minimum instead:**
- Gain stable CLLocationUpdate and CLServiceSession (no iOS 17 bugs)
- Gain improved SwiftData performance
- Lose ~15% of potential users (iOS 17 holdouts)
- Recommended if development starts after mid-2026 when iOS 18 share drops further

**If you want real turn-by-turn navigation (not just route preview):**
- Must build custom distance-to-next-maneuver logic
- Compare GPS position against MKRoute.Step polylines
- Calculate bearing and distance to next instruction point
- Display "In 200m, turn left" style instructions
- Significantly more complex -- defer to post-MVP

---

## Version Compatibility Matrix

| Package | Version | Swift | iOS Min | Notes |
|---------|---------|-------|---------|-------|
| GRDB.swift | 7.9.0 | 6.1+ | 13.0+ | Xcode 16.3+ required |
| Spotify iOS SDK | 5.0.1 | N/A (XCFramework) | 12.0+ | Requires Spotify app installed |
| SwiftData | (system) | (system) | 17.0+ | Ships with iOS, no separate install |
| MapKit | (system) | (system) | 2.0+ (new API: 17.0+) | New SwiftUI API requires iOS 17 |
| CoreLocation | (system) | (system) | 2.0+ (new API: 17.0+) | Modern async API: iOS 17+, stable: iOS 18+ |
| MusicKit | (system) | (system) | 15.0+ | Apple Music subscription needed for playback |
| CallKit | (system) | (system) | 10.0+ | CXCallObserver for monitoring |

---

## Installation

```bash
# Project setup (Xcode 26.2+)
# 1. Create new Xcode project: iOS > App > SwiftUI > Swift
# 2. Set minimum deployment target: iOS 17.0

# Swift Package Manager dependencies:
# In Xcode: File > Add Package Dependencies...

# GRDB.swift (GPS breadcrumb database)
# URL: https://github.com/groue/GRDB.swift
# Version: 7.9.0 (Up to Next Major)

# Spotify iOS SDK (Spotify playback control)
# URL: https://github.com/spotify/ios-sdk
# Version: 5.0.1 (Up to Next Major)

# That's it. Everything else is Apple system frameworks:
# - MapKit (import MapKit)
# - CoreLocation (import CoreLocation)
# - MediaPlayer (import MediaPlayer)
# - AVFoundation (import AVFoundation)
# - MusicKit (import MusicKit)
# - CallKit (import CallKit)
# - SwiftData (import SwiftData)
```

**Info.plist keys required:**
```xml
<!-- Background modes -->
<key>UIBackgroundModes</key>
<array>
    <string>location</string>
    <string>audio</string>
</array>

<!-- Location usage descriptions -->
<key>NSLocationWhenInUseUsageDescription</key>
<string>Nasqa Ride needs your location to show your position on the map and record your ride.</string>
<key>NSLocationAlwaysAndWhenInUseUsageDescription</key>
<string>Nasqa Ride needs background location access to record your ride even when the app is in the background.</string>

<!-- Spotify URL scheme -->
<key>LSApplicationQueriesSchemes</key>
<array>
    <string>spotify</string>
</array>

<!-- MusicKit usage -->
<key>NSAppleMusicUsageDescription</key>
<string>Nasqa Ride needs access to Apple Music to control your music during rides.</string>
```

---

## Learning Path for First-Time iOS Developer

**Phase 1 (Week 1-2): Swift + SwiftUI Fundamentals**
- [Hacking with Swift - 100 Days of SwiftUI](https://www.hackingwithswift.com/100/swiftui) (do first 30 days)
- Focus on: Views, modifiers, state management, NavigationStack, property wrappers

**Phase 2 (Week 2-3): MapKit + CoreLocation**
- [Apple WWDC23: Meet MapKit for SwiftUI](https://developer.apple.com/videos/play/wwdc2023/10043/)
- [Apple: Handling location updates in the background](https://developer.apple.com/documentation/corelocation/handling-location-updates-in-the-background)
- Focus on: Map view, annotations, overlays, location permissions, background tracking

**Phase 3 (Week 3-4): Audio + Media**
- [Apple: Becoming a Now Playing app](https://developer.apple.com/documentation/mediaplayer/becoming-a-now-playing-app)
- Focus on: AVAudioSession configuration, MPRemoteCommandCenter, MPNowPlayingInfoCenter

**Phase 4 (As needed): Advanced Topics**
- [GRDB Documentation](https://groue.github.io/GRDB.swift/)
- [Spotify iOS SDK Quick Start](https://developer.spotify.com/documentation/ios/getting-started)
- [Core Location Modern API Tips](https://twocentstudios.com/2024/12/02/core-location-modern-api-tips/) (essential reading for iOS 17/18 differences)

---

## Sources

**Official Apple Documentation (HIGH confidence):**
- [MapKit for SwiftUI](https://developer.apple.com/documentation/mapkit/mapkit-for-swiftui) -- iOS 17+ MapContentBuilder API
- [CLBackgroundActivitySession](https://developer.apple.com/documentation/corelocation/clbackgroundactivitysession-3mzv3) -- Background location sessions
- [Handling location updates in the background](https://developer.apple.com/documentation/corelocation/handling-location-updates-in-the-background) -- Background GPS requirements
- [MPNowPlayingInfoCenter](https://developer.apple.com/documentation/mediaplayer/mpnowplayinginfocenter) -- Now Playing metadata
- [MKDirections](https://developer.apple.com/documentation/mapkit/mkdirections) -- Route calculation
- [MKTileOverlay](https://developer.apple.com/documentation/mapkit/mktileoverlay) -- Custom tile overlays
- [AVAudioSession allowBluetoothA2DP](https://developer.apple.com/documentation/avfaudio/avaudiosessioncategoryoptions/avaudiosessioncategoryoptionallowbluetootha2dp) -- Bluetooth audio routing
- [Adopting strict concurrency in Swift 6](https://developer.apple.com/documentation/swift/adoptingswift6) -- Concurrency migration
- [SwiftData](https://developer.apple.com/documentation/swiftdata) -- iOS 17+ data persistence

**GitHub / Package Repos (HIGH confidence):**
- [GRDB.swift v7.9.0](https://github.com/groue/GRDB.swift) -- SQLite toolkit, released Dec 2025
- [Spotify iOS SDK v5.0.1](https://github.com/spotify/ios-sdk/releases) -- Released Aug 2025
- [MapCache](https://github.com/merlos/MapCache) -- Reference implementation for tile caching (not recommended for production use due to age)

**Verified Web Sources (MEDIUM confidence):**
- [Core Location Modern API Tips](https://twocentstudios.com/2024/12/02/core-location-modern-api-tips/) -- Practical iOS 17/18 CoreLocation guidance, Dec 2024
- [TelemetryDeck iOS Market Share](https://telemetrydeck.com/survey/apple/iOS/majorSystemVersions/) -- iOS 26: 66%, iOS 18: 28%, Feb 2026
- [Xcode Releases](https://xcodereleases.com/) -- Xcode 26.2 ships Swift 6.2.3, Dec 2025
- [Understanding AVAudioSession Routes](https://medium.com/@mehsamadi/understanding-avaudiosession-routes-on-ios-7718d934d0c0) -- A2DP vs HFP Bluetooth routing

**WebSearch-only (LOW confidence, flagged for validation):**
- iOS 26 = iOS 19 rebrand, year-based versioning from WWDC 2025 -- multiple sources confirm but details may evolve
- Xcode 26 mandatory for App Store submission April 2026 -- check [Apple Upcoming Requirements](https://developer.apple.com/news/upcoming-requirements/) closer to date

---
*Stack research for: Nasqa Ride -- iOS motorcycle navigation app*
*Researched: 2026-02-07*
