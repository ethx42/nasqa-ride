---
phase: 02-core-navigation
verified: 2026-02-08T22:30:00Z
status: gaps_found
score: 4/5 success criteria verified
gaps:
  - truth: "User can pre-download map tiles along a planned route, and the map and route display continue working when cellular connectivity is lost"
    status: failed
    reason: "Offline map infrastructure exists but is not accessible from the UI - no way for users to trigger tile downloads or switch to offline map view"
    artifacts:
      - path: "NasqaRide/Features/OfflineMaps/TileDownloadView.swift"
        issue: "Component exists but is never instantiated in MapScreenView or any other view"
      - path: "NasqaRide/Features/OfflineMaps/OfflineMapView.swift"
        issue: "UIViewRepresentable wrapper exists but MapScreenView continues using SwiftUI Map, not OfflineMapView"
    missing:
      - "Button or UI element in MapScreenView to open TileDownloadView sheet/overlay"
      - "Logic to switch from SwiftUI Map to OfflineMapView when offline mode is needed"
      - "User indication of offline mode status (currently no UI shows when in offline mode)"
known_issues:
  - issue: "Map interferes with horizontal swipe gestures between screens"
    severity: "blocking"
    impact: "User cannot swipe to navigate between Map/Music/Calls/Stats/Settings screens because map gestures intercept swipes"
    location: "NasqaRide/Features/Map/MapScreenView.swift"
    note: "Reported by user - requires gesture priority or conflict resolution fix"
---

# Phase 2: Core Navigation Verification Report

**Phase Goal:** User can search for a destination, follow a calculated route with voice turn-by-turn directions, and navigate offline in areas without cellular connectivity

**Verified:** 2026-02-08T22:30:00Z
**Status:** gaps_found
**Re-verification:** No — initial verification

## Goal Achievement

### Observable Truths

| # | Truth | Status | Evidence |
|---|-------|--------|----------|
| 1 | User can search for a destination, see a calculated route displayed as a colored line on the map, and view distance/ETA continuously during navigation | ✓ VERIFIED | SearchService + DestinationSearchView provide search with MKLocalSearchCompleter; RouteService.calculateRoute creates MKRoute; MapScreenView displays MapPolyline(route); NavigationHUDView shows remaining distance + ETA from routeService.remainingDistance/estimatedTimeRemaining |
| 2 | App delivers voice turn-by-turn directions through Bluetooth audio (AirPods or helmet intercom) with correctly timed prompts that duck music volume and restore it after | ✓ VERIFIED | VoiceNavigationService uses AVSpeechSynthesizer with usesApplicationAudioSession=false for automatic audio ducking; voicePromptForStep calculates speed-based prompt timing (preparatory at 15s travel, final at 5s); MapScreenView wires voice prompts to location updates; Info.plist includes audio background mode |
| 3 | App detects when rider goes off-route and automatically recalculates a new route without rider intervention | ✓ VERIFIED | RouteService.handleLocationUpdate calls checkOffRoute using perpendicular distance to polyline; 5-consecutive-update debounce (offRouteCount) prevents false positives; reroute(from:) calls MKDirections.calculate with graceful MKError.loadingThrottled handling |
| 4 | User can pre-download map tiles along a planned route, and the map and route display continue working when cellular connectivity is lost | ✗ FAILED | Infrastructure exists (TileCacheService with slippy map math, CachedTileOverlay with disk cache, OfflineMapView UIViewRepresentable, route persistence in RouteService) BUT not wired to UI — TileDownloadView never instantiated, OfflineMapView never used, no button to trigger downloads, MapScreenView always uses SwiftUI Map instead of OfflineMapView |
| 5 | Navigation persists when app is backgrounded and can be cancelled at any time | ✓ VERIFIED | Info.plist contains location + audio background modes; LocationService.startNavigationMode sets allowsBackgroundLocationUpdates=true, showsBackgroundLocationIndicator=true, pausesLocationUpdatesAutomatically=false; MapScreenView navigation loop continues via onChange(of: currentLocation); NavigationHUDView provides glove-friendly cancel button that calls stopNavigationMode + cancelNavigation |

**Score:** 4/5 truths verified (80%)

### Required Artifacts

| Artifact | Expected | Status | Details |
|----------|----------|--------|---------|
| `NasqaRide/Models/NavigationState.swift` | Navigation state machine enum | ✓ VERIFIED | 33 lines, 7 cases (idle/searching/previewing/navigating/rerouting/offlineNavigating/arrived), isActive/isNavigating computed properties, substantive, used in RouteService and MapScreenView |
| `NasqaRide/Models/CachedRoute.swift` | Codable route model for offline persistence | ✓ VERIFIED | 41 lines, CachedRoute/CodableCoordinate/CachedStep structs, all Codable, used by RouteService.saveRouteToCache/loadCachedRoute |
| `NasqaRide/Services/RouteService.swift` | Route calculation, step tracking, off-route detection | ✓ VERIFIED | 368 lines, calculateRoute with MKDirections, handleLocationUpdate navigation loop, checkOffRoute with perpendicular distance, reroute with debounce, step tracking with thresholds, route persistence methods, wired into MapScreenView environment |
| `NasqaRide/Services/SearchService.swift` | Destination search with autocomplete | ✓ VERIFIED | 58 lines, MKLocalSearchCompleter wrapper, delegate-to-Observable bridge, resolveCompletion async method, wired into DestinationSearchView environment |
| `NasqaRide/Services/VoiceNavigationService.swift` | Voice prompts with audio ducking | ✓ VERIFIED | 86 lines, AVSpeechSynthesizer with usesApplicationAudioSession=false, voicePromptForStep with speed-proportional timing, resetPromptState, wired into MapScreenView environment |
| `NasqaRide/Services/LocationService.swift` | High-accuracy navigation mode with background | ✓ VERIFIED | 122 lines, startNavigationMode sets kCLLocationAccuracyBestForNavigation + distanceFilter=5 + allowsBackgroundLocationUpdates=true, stopNavigationMode reverts to battery-efficient, called from MapScreenView on navigation start/end |
| `NasqaRide/Services/TileCacheService.swift` | Tile download and cache management | ✓ VERIFIED | 172 lines, calculateTileSet using slippy map math, downloadTilesForRoute with progress tracking, createTileOverlay, calculateCacheSize, clearCache, wired into app environment BUT never called from UI |
| `NasqaRide/Features/Navigation/DestinationSearchView.swift` | Search UI with glove-friendly rows | ✓ VERIFIED | 108 lines, search bar with TextField, MKLocalSearchCompletion list with 60pt+ row heights, onDestinationSelected callback, presented as sheet from MapScreenView |
| `NasqaRide/Features/Navigation/RoutePreviewView.swift` | Route summary with Start/Cancel buttons | ✓ VERIFIED | 75 lines, displays destinationName + distance + ETA, green Start button, cancel button, onStartNavigation/onCancel callbacks, wired into MapScreenView for .previewing state |
| `NasqaRide/Features/Navigation/NavigationHUDView.swift` | Turn-by-turn HUD with direction icon + distance + ETA | ✓ VERIFIED | 113 lines, turn icon parsing from instruction text (left/right/u-turn/straight), distanceToNextManeuver + remainingDistance + ETA display, cancel button, wired into MapScreenView for .navigating/.rerouting state |
| `NasqaRide/Features/OfflineMaps/CachedTileOverlay.swift` | MKTileOverlay with disk caching | ⚠️ ORPHANED | 60 lines, loadTile checks disk before network, saveTile writes z/x/y.png structure, substantive implementation BUT never added to any MKMapView - MapScreenView uses SwiftUI Map which doesn't support tile overlays |
| `NasqaRide/Features/OfflineMaps/OfflineMapView.swift` | UIViewRepresentable MKMapView for offline tiles | ⚠️ ORPHANED | 83 lines, wraps MKMapView with Coordinator, adds tile overlay, renders route polyline, substantive BUT never instantiated - MapScreenView always uses SwiftUI Map |
| `NasqaRide/Features/OfflineMaps/TileDownloadView.swift` | Download progress UI with cache management | ⚠️ ORPHANED | 141 lines, download progress bar, cancel button, cache size display, clear cache button, substantive BUT never presented - no button or trigger to open this view |
| `NasqaRide/Features/Map/MapScreenView.swift` | Map with route display and navigation overlays | ✓ VERIFIED | 236 lines, SwiftUI Map with MapPolyline for route, Marker for destination, search button, RoutePreviewView + NavigationHUDView overlays, search sheet, onChange location/step observers, navigation loop wiring, all services injected |
| `NasqaRide/App/NasqaRideApp.swift` | Service dependency injection | ✓ VERIFIED | 34 lines, instantiates RouteService, SearchService, VoiceNavigationService, LocationService, TileCacheService, injects all via .environment() into MainTabView and OnboardingView |
| `NasqaRide/Info.plist` | Background modes configuration | ✓ VERIFIED | Contains UIBackgroundModes array with "location" and "audio" for voice prompts + location updates when backgrounded |

### Key Link Verification

| From | To | Via | Status | Details |
|------|----|----|--------|---------|
| DestinationSearchView → SearchService | SearchService.updateSearch | TextField onChange → updateSearch(query:) | WIRED | Text binding updates search query, completions array rendered in list |
| DestinationSearchView → RouteService | MKMapItem callback → calculateRoute | onDestinationSelected closure in MapScreenView | WIRED | Selected mapItem passed to routeService.calculateRoute(from:to:), route calculated and displayed |
| MapScreenView → RouteService | Location updates → navigation loop | onChange(locationService.currentLocation) → handleLocationUpdate | WIRED | Every location update triggers RouteService.handleLocationUpdate which advances steps, checks off-route, triggers rerouting |
| RouteService → VoiceNavigationService | Step changes → voice prompts | MapScreenView voicePromptForStep → speak | WIRED | MapScreenView checks voiceService.voicePromptForStep on location updates, speaks prompts at speed-appropriate distances |
| RouteService → LocationService | Navigation state → accuracy mode | startNavigation → startNavigationMode | WIRED | MapScreenView calls locationService.startNavigationMode when navigation starts, stopNavigationMode when cancelled/arrived |
| MapScreenView → NavigationHUDView | NavigationState → HUD display | if isNavigatingOrRerouting { NavigationHUDView(...) } | WIRED | HUD displayed when state is .navigating or .rerouting, reads routeService properties |
| RouteService → Disk | Route persistence | startNavigation → saveRouteToCache | WIRED | saveRouteToCache called in startNavigation, writes CachedRoute JSON to documents directory |
| TileCacheService → CachedTileOverlay | Tile download | downloadTilesForRoute → loadTile | PARTIAL | TileCacheService.downloadTilesForRoute calls overlay.loadTile BUT never triggered from UI |
| MapScreenView → OfflineMapView | Offline mode display | - | NOT_WIRED | OfflineMapView exists but MapScreenView never instantiates it, always uses SwiftUI Map |
| MapScreenView → TileDownloadView | Tile download trigger | - | NOT_WIRED | TileDownloadView exists but no button or sheet to present it |

### Requirements Coverage

Requirements from REQUIREMENTS.md mapped to Phase 2:

| Requirement | Status | Blocking Issue |
|-------------|--------|----------------|
| NAV-01: User can enter destination address or search for location | ✓ SATISFIED | SearchService + DestinationSearchView provide search UI |
| NAV-02: App calculates route from current location to destination | ✓ SATISFIED | RouteService.calculateRoute uses MKDirections |
| NAV-03: Route displays as colored line overlay on map | ✓ SATISFIED | MapPolyline(route).stroke(.blue, lineWidth: 6) in MapScreenView |
| NAV-04: App detects when user goes off-route | ✓ SATISFIED | RouteService.checkOffRoute with 50m threshold |
| NAV-05: App automatically recalculates route when off-course | ✓ SATISFIED | RouteService.reroute with 5-update debounce |
| NAV-06: Turn-by-turn instructions display on map screen | ✓ SATISFIED | NavigationHUDView shows nextInstruction with turn icon |
| NAV-07: Distance and ETA to destination display continuously | ✓ SATISFIED | NavigationHUDView shows remainingDistance + estimatedTimeRemaining |
| NAV-08: User can cancel active navigation | ✓ SATISFIED | NavigationHUDView cancel button → stopNavigationMode + cancelNavigation |
| NAV-09: Navigation persists across app backgrounding | ✓ SATISFIED | Info.plist audio + location background modes, startNavigationMode sets allowsBackgroundLocationUpdates=true |
| VOX-01: App delivers voice turn-by-turn directions through Bluetooth audio | ✓ SATISFIED | VoiceNavigationService with AVSpeechSynthesizer, usesApplicationAudioSession=false routes to Bluetooth |
| VOX-02: Voice prompts include distance and direction | ✓ SATISFIED | voicePromptForStep returns "In X meters, {instruction}" |
| VOX-03: Voice prompts time correctly before maneuvers | ✓ SATISFIED | Speed-proportional timing: preparatory at max(200,min(1000,speed*15)), final at max(50,min(300,speed*5)) |
| VOX-04: App ducks music volume during voice prompts | ✓ SATISFIED | usesApplicationAudioSession=false enables system-managed audio ducking |
| VOX-05: App restores music volume after voice prompt completes | ✓ SATISFIED | System handles restoration when usesApplicationAudioSession=false |
| VOX-06: Voice prompts work with AirPods | ✓ SATISFIED | AVSpeechSynthesizer routes to system audio, which includes AirPods |
| VOX-07: Voice prompts work with Bluetooth helmet intercoms | ✓ SATISFIED | AVSpeechSynthesizer routes to all Bluetooth audio devices |
| VOX-08: User can enable/disable voice navigation in settings | ? NEEDS HUMAN | VoiceNavigationService has isVoiceEnabled property, but no settings UI to toggle it (Phase 5) |
| OFF-01: App auto-downloads map tiles along planned route | ✗ BLOCKED | TileCacheService.downloadTilesForRoute exists but no UI trigger to call it |
| OFF-02: Downloaded map tiles persist for offline use | ✓ SATISFIED | CachedTileOverlay writes tiles to disk cache (z/x/y.png structure) |
| OFF-03: User can view offline maps when network unavailable | ✗ BLOCKED | OfflineMapView exists but never instantiated, MapScreenView always uses SwiftUI Map |
| OFF-04: Route display works offline with cached tiles | ✗ BLOCKED | OfflineMapView can render route polyline from CachedRoute, but view is not wired |
| OFF-05: App indicates when offline mode is active | ✗ BLOCKED | No UI indication of offline mode status |
| OFF-06: User can clear cached map tiles to free storage | ✗ BLOCKED | TileDownloadView has clear cache button, but view is not accessible |
| OFF-07: App shows storage used by offline maps | ✗ BLOCKED | TileCacheService.cacheSize tracks storage, TileDownloadView displays it, but not accessible |

**Coverage:** 18/25 requirements satisfied (72%), 5 blocked by offline UI gap, 1 deferred to Phase 5, 1 needs human verification

### Anti-Patterns Found

| File | Line | Pattern | Severity | Impact |
|------|------|---------|----------|--------|
| - | - | - | - | No TODOs, FIXMEs, placeholders, or stub patterns found in navigation code |

### Human Verification Required

#### 1. Voice Prompt Audio Ducking

**Test:** Play music on AirPods, start navigation, trigger a voice prompt
**Expected:** Music volume reduces by ~70% during prompt, restores to full volume after prompt completes
**Why human:** Audio ducking requires real Bluetooth device and playing media to verify system behavior

#### 2. Background Navigation Persistence

**Test:** Start navigation, press home button to background the app, continue riding for 2+ minutes
**Expected:** Voice prompts continue speaking through Bluetooth, navigation HUD updates immediately when app is foregrounded
**Why human:** Background mode behavior requires physical device testing with actual location changes

#### 3. Off-Route Detection and Rerouting

**Test:** Start navigation, deliberately deviate >50m from route for 10+ seconds
**Expected:** App announces "Rerouting" and calculates new route to destination without manual intervention
**Why human:** Off-route detection requires real-world GPS movement and route deviation

#### 4. Navigation Step Advancement

**Test:** Follow a route with multiple turns, approach within 30m of each turn
**Expected:** HUD updates to show next turn instruction, voice prompt fires at appropriate distance before each turn
**Why human:** Step tracking requires real-world movement along a route with actual turn-by-turn instructions

#### 5. Horizontal Swipe Gesture Conflict (Known Issue)

**Test:** On map screen with route displayed, attempt to swipe left/right to navigate to Music/Stats screens
**Expected:** TabView screen transition should occur
**Actual:** Map intercepts gesture, screen does not change
**Why human:** Gesture conflict requires manual testing on device to reproduce

#### 6. Search Result Selection

**Test:** Tap search button, type "coffee", select a result from completions list
**Expected:** Search sheet dismisses, route calculates, route preview displays with distance/ETA, map shows blue route polyline
**Why human:** Full search flow requires manual interaction with UI and keyboard

#### 7. Route Preview Start Button

**Test:** After route calculates, tap green "Start" button in route preview
**Expected:** Route preview dismisses, navigation HUD appears at top showing first turn instruction, voice announces "Navigation started. {instruction}"
**Why human:** UI interaction and timing of voice prompt requires manual testing

#### 8. Navigation Cancel

**Test:** During active navigation, tap red X button in navigation HUD
**Expected:** Navigation HUD dismisses, route polyline disappears, map returns to idle state, voice stops speaking
**Why human:** Cancel flow and state cleanup requires manual testing

### Gaps Summary

**Primary Gap: Offline Maps Not Accessible from UI**

All offline infrastructure is implemented and substantive:
- TileCacheService with slippy map tile calculation, progress tracking, cache management
- CachedTileOverlay with disk-first caching (z/x/y.png structure)
- OfflineMapView UIViewRepresentable wrapping MKMapView for tile overlay support
- TileDownloadView with download progress, cancel, cache size display, clear cache
- RouteService route persistence (saveRouteToCache/loadCachedRoute)

BUT none of this is wired to the user interface:

1. **No trigger to download tiles:** TileDownloadView exists but is never presented. User has no way to initiate tile download for a route. Need a button (e.g., in RoutePreviewView or NavigationHUDView) to open TileDownloadView as a sheet.

2. **Offline map view never used:** MapScreenView always uses SwiftUI Map, never switches to OfflineMapView. When cellular connectivity is lost, the app continues using SwiftUI Map which cannot display cached tiles. Need logic to:
   - Detect connectivity loss
   - Replace SwiftUI Map with OfflineMapView
   - Load CachedRoute if available
   - Display OfflineMapView with tileOverlay + cached route polyline

3. **No offline mode indication:** User has no visibility into whether offline mode is active, how many tiles are cached, or whether navigation will work offline. TileDownloadView shows cache size, but isn't accessible.

**Impact:** Success criterion #4 fails. User cannot pre-download tiles or navigate offline despite complete infrastructure. 5 requirements (OFF-01, OFF-03, OFF-04, OFF-05, OFF-06, OFF-07) are blocked.

**Known Issue: Swipe Gesture Conflict (Reported by User)**

Map gestures intercept horizontal swipes, preventing TabView screen transitions. User cannot swipe from Map screen to Music/Calls/Stats/Settings screens. This is a blocking UX issue that affects Phase 1 success criterion #2 ("User can swipe horizontally between five distinct screens").

Likely fix: Configure Map gesture recognizers to allow simultaneous recognition, or add gesture priority to TabView swipe over Map pan/zoom gestures.

---

_Verified: 2026-02-08T22:30:00Z_
_Verifier: Claude (gsd-verifier)_
