# Project State

## Project Reference

See: .planning/PROJECT.md (updated 2026-02-07)

**Core value:** Glove-friendly control of essential riding functions without losing map visibility
**Current focus:** Phase 2 - Core Navigation gap closure (6/7 plans delivered)

## Current Position

Phase: 2 of 5 (Core Navigation)
Plan: 6 of 7 in current phase
Status: In progress (gap closure)
Last activity: 2026-02-08 -- Completed 02-06-PLAN.md (Wire offline maps UI into MapScreenView)

Progress: [█████████████░░░░░] 9/18 (50%)

## Performance Metrics

**Velocity:**
- Total plans completed: 9
- Average duration: 4min
- Total execution time: 0.60 hours

**By Phase:**

| Phase | Plans | Total | Avg/Plan |
|-------|-------|-------|----------|
| 1. Foundation & Location | 3/3 | 18min | 6min |
| 2. Core Navigation | 6/7 | 20min | 3min |

**Recent Trend:**
- Last 5 plans: 02-02 (3min), 02-03 (2min), 02-04 (3min), 02-05 (5min), 02-06 (4min)
- Trend: Stable (~3min/plan)

*Updated after each plan completion*

## Accumulated Context

### Decisions

Decisions are logged in PROJECT.md Key Decisions table.
Recent decisions affecting current work:

- [Roadmap]: 5 phases derived from 12 requirement categories -- Foundation, Navigation, Recording, Media, Polish
- [Roadmap]: Phases 2/3/4 are independent after Phase 1; Phase 5 depends on 1/2/4
- [01-01]: Build verification via swiftc -typecheck (iOS Simulator runtime not installed; xcodebuild unavailable for full builds)
- [01-01]: GloveButton uses NasqaTheme.minimumTouchTarget constant (60pt) rather than hardcoded literal
- [01-02]: Used Color.accentColor instead of .accent shorthand for ShapeStyle compatibility with iOS 17 SDK
- [01-02]: OnboardingViewModel kept minimal (step tracking only); main logic stays in view for permission callback access
- [01-03]: Used followsUserLocation property instead of MapCameraPosition pattern matching for detecting user pan
- [01-03]: Used onMapCameraChange instead of onChange(of: cameraPosition) for camera change detection
- [01-03]: MapScreenView body decomposed into computed properties to help Swift compiler type inference
- [01-03]: loadDefaultMapStyle() bridges @AppStorage string to ViewModel MapStyleOption enum
- [02-01]: NavigationState is NOT Equatable because MKRoute is not Equatable
- [02-01]: Off-route threshold 50m, step advance threshold 30m, arrival threshold 50m (industry standard starting values)
- [02-01]: Lat/lng dot-product projection for perpendicular distance (sufficient for 50m threshold at non-polar latitudes)
- [02-01]: CodableCoordinate as top-level struct for reusability across models
- [02-02]: usesApplicationAudioSession=false for system-managed audio ducking instead of manual AVAudioSession management
- [02-02]: Speed-based prompt timing: preparatory at 15s travel distance, final at 5s travel distance with clamped ranges
- [02-03]: NavigationState checked via if-case pattern matching (computed Bool properties) since MKRoute prevents Equatable conformance
- [02-03]: Search presented as .sheet(isPresented:) for standard iOS modal dismissal behavior
- [02-03]: Start Navigation button uses green background for visual prominence
- [02-04]: Off-route debounce: 5 consecutive readings (~10s) before triggering reroute to prevent GPS jitter false positives
- [02-04]: MKError.loadingThrottled handled by logging + natural retry on next update cycle (no aggressive retry)
- [02-04]: Navigation mode methods separate from Phase 3 background updates (more aggressive: never pauses, higher accuracy)
- [02-04]: Cancel teardown order: stopNavigationMode -> stopSpeaking -> cancelNavigation for clean state
- [02-05]: UIViewRepresentable MKMapView for offline maps because SwiftUI Map does not support MKTileOverlay
- [02-05]: Stadia Maps outdoors style tiles for motorcycle navigation readability
- [02-05]: 500m buffer around route corridor for tile download coverage
- [02-05]: Zoom levels 10-15 default for route corridor tile download (balance of detail vs storage)
- [02-05]: CachedRoute persisted to documents directory as JSON for offline navigation fallback
- [02-06]: Download button in RoutePreviewView (not NavigationHUD) -- user downloads before starting navigation
- [02-06]: Download button hidden during active download to prevent double-trigger
- [02-06]: Offline toggle in bottom-right VStack with recenter button for thumb-reachable placement

### Pending Todos

None.

### Blockers/Concerns

- [Research]: Offline routing limitation -- MapKit requires network for MKDirections. Strategy decided: pre-cache routes while online. Offline rerouting deferred.
- [Research]: Spotify SDK vs MusicKit priority -- both supported, build order for Phase 4 TBD. Validate with user during Phase 4 planning.
- [01-01]: iOS Simulator runtime not installed -- user needs to download iOS runtime in Xcode (Settings > Platforms) before running in Simulator.
- [Environment]: External linter interferes with pbxproj and Swift source files during builds -- reverts files to git state. Requires immediate staging/committing after writes.
- [02-05]: Stadia Maps API key required for offline tile downloads -- user must create account at stadiamaps.com and configure key.

## Session Continuity

Last session: 2026-02-08 22:45 UTC
Stopped at: Completed 02-06-PLAN.md (Offline map UI wiring -- download button, mode toggle, offline badge)
Resume file: None
