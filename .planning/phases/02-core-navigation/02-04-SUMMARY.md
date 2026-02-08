---
phase: 02-core-navigation
plan: 04
subsystem: navigation
tags: [mapkit, mkdirections, rerouting, avspeechsynthesizer, voice-navigation, background-mode, cllocationmanager]

# Dependency graph
requires:
  - phase: 02-core-navigation
    plan: 01
    provides: "RouteService with route calculation, step tracking, off-route detection, NavigationState"
  - phase: 02-core-navigation
    plan: 02
    provides: "VoiceNavigationService with speed-based prompt timing and audio ducking"
  - phase: 02-core-navigation
    plan: 03
    provides: "MapScreenView with route polyline, HUD, preview, and environment-injected services"
provides:
  - "Off-route detection with 5-consecutive-update debounce and automatic MKDirections rerouting"
  - "Voice navigation loop driven by location updates with speed-proportional prompt timing"
  - "LocationService navigation mode (kCLLocationAccuracyBestForNavigation, distanceFilter=5, background)"
  - "Background navigation via audio background mode in Info.plist"
  - "Navigation state transitions wired to voice announcements and LocationService mode switching"
affects: [03-ride-recording, 05-polish]

# Tech tracking
tech-stack:
  added: []
  patterns:
    - "Navigation loop via onChange(of: CLLocation) driving async routeService + voiceService pipeline"
    - "Off-route debounce with consecutive threshold counter reset on back-on-route"
    - "MKError.loadingThrottled graceful handling with automatic retry on next update cycle"
    - "LocationService mode switching between battery-efficient and navigation-grade accuracy"

key-files:
  created: []
  modified:
    - NasqaRide/Services/RouteService.swift
    - NasqaRide/Services/LocationService.swift
    - NasqaRide/Features/Map/MapScreenView.swift
    - NasqaRide/Info.plist

key-decisions:
  - "Off-route debounce requires 5 consecutive readings (~10s at distanceFilter=5) before triggering reroute"
  - "MKError.loadingThrottled handled gracefully: log warning and retry on next update cycle after threshold"
  - "Navigation mode separate from Phase 3 background updates: more aggressive (never pauses, higher accuracy)"
  - "Voice announces first instruction on navigation start and arrival on destination reach"

patterns-established:
  - "onChange(of: CLLocation) -> async handleLocationUpdate -> routeService -> voiceService pipeline"
  - "LocationService mode switching: startNavigationMode/stopNavigationMode as paired lifecycle methods"

# Metrics
duration: 3min
completed: 2026-02-08
---

# Phase 2 Plan 4: Voice Navigation Loop + Rerouting Summary

**Off-route rerouting with 5-update debounce, voice navigation loop driven by location updates with speed-proportional prompts, and LocationService navigation mode with background audio support**

## Performance

- **Duration:** 3 min
- **Started:** 2026-02-08T21:42:54Z
- **Completed:** 2026-02-08T21:45:35Z
- **Tasks:** 2
- **Files modified:** 4

## Accomplishments
- RouteService gains handleLocationUpdate as the main navigation loop method: advances steps, tracks off-route with 5-consecutive-update debounce, and triggers automatic MKDirections rerouting
- RouteService.reroute(from:) recalculates route from current location to destination, gracefully handles MKError.loadingThrottled
- LocationService gains startNavigationMode/stopNavigationMode for high-accuracy navigation with background updates
- MapScreenView wires navigation loop via onChange(of: currentLocation) driving routeService + voiceService pipeline
- Navigation start announces first instruction, arrival announces destination reached, cancel stops voice and reverts location mode
- Step index changes reset voice prompt state so preparatory prompts fire for new steps
- Info.plist gains audio background mode for voice prompts when app is backgrounded

## Task Commits

Each task was committed atomically:

1. **Task 1: Add off-route detection with debounce and automatic rerouting to RouteService** - `bdf0f55` (feat)
2. **Task 2: Wire voice prompts into navigation loop, upgrade LocationService, enable background navigation** - `a5171a6` (feat)

## Files Created/Modified
- `NasqaRide/Services/RouteService.swift` - Added offRouteCount tracking, handleLocationUpdate nav loop, reroute(from:) with MKDirections, reset on cancel
- `NasqaRide/Services/LocationService.swift` - Added startNavigationMode (bestForNavigation accuracy, distanceFilter=5, background) and stopNavigationMode (revert to battery-efficient)
- `NasqaRide/Features/Map/MapScreenView.swift` - Added VoiceNavigationService environment, onChange location/step observers, navigation loop, state transition voice/location wiring
- `NasqaRide/Info.plist` - Added audio to UIBackgroundModes array for voice prompts when backgrounded

## Decisions Made
- Off-route debounce set to 5 consecutive readings (~10 seconds at distanceFilter=5) before triggering reroute -- prevents false positives from GPS jitter
- MKError.loadingThrottled handled by logging and allowing natural retry on next update cycle -- avoids aggressive retry loops that would worsen throttling
- Navigation mode methods kept separate from Phase 3 enableBackgroundUpdates -- navigation mode is more aggressive (never pauses, higher accuracy, distanceFilter=5 vs 10)
- Voice announces "Navigation started. {first instruction}" on start and "You have arrived at your destination." on arrival for clear rider feedback
- Cancel action calls stopNavigationMode and stopSpeaking BEFORE cancelNavigation to ensure clean state teardown

## Deviations from Plan

None - plan executed exactly as written.

## Issues Encountered

None.

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness
- Phase 2 Core Navigation is now complete: search, voice, route display, and active navigation with rerouting all wired together
- Full navigation flow: search destination -> preview route -> start navigation -> voice prompts at speed-appropriate distances -> off-route detection -> automatic rerouting -> arrival announcement
- Background navigation supported via audio + location background modes
- Ready for Phase 3 (Ride Recording) which builds on LocationService background capabilities
- No blockers for subsequent phases

---
*Phase: 02-core-navigation*
*Completed: 2026-02-08*
