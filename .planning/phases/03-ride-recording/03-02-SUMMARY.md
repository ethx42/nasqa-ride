---
phase: 03-ride-recording
plan: 02
subsystem: ui
tags: [swiftui, stats, ride-list, gpx-import, gpx-export, map-polyline, navigation-stack]

# Dependency graph
requires:
  - phase: 03-01
    provides: RecordedRide, ImportedGPXRoute, GPXDocument models, RideRecordingService, GPXService
  - phase: 01-foundation
    provides: NasqaTheme, GloveButton, LocationService
provides:
  - StatsView with two-section ride/GPX list, swipe delete, GPX import/export
  - StatsViewModel with service-delegating state management
  - RideDetailView with orange breadcrumb polyline and stats card
  - GPXRouteDetailView with purple route polyline and info card
  - RideRecordingService and GPXService environment injection in NasqaRideApp
affects: [03-03, 03-04, 05-polish]

# Tech tracking
tech-stack:
  added: [fileImporter, fileExporter, MapPolyline (coordinates:)]
  patterns: [NavigationStack + List sections for data browsing, service injection via method params for ViewModel testability]

key-files:
  created:
    - NasqaRide/Features/Stats/StatsView.swift
    - NasqaRide/Features/Stats/StatsViewModel.swift
    - NasqaRide/Features/Stats/RideDetailView.swift
    - NasqaRide/Features/Stats/GPXRouteDetailView.swift
  modified:
    - NasqaRide/Navigation/MainTabView.swift
    - NasqaRide/App/NasqaRideApp.swift
    - NasqaRide.xcodeproj/project.pbxproj

key-decisions:
  - "Services injected via method params (not stored properties) in StatsViewModel for testability"
  - "Orange polyline for recorded rides, purple for imported GPX routes (distinct from blue navigation routes)"
  - "ContentUnavailableView for empty coordinates and empty list states"
  - "GPXService.importGPXFile handles security-scoped access internally -- ViewModel delegates without duplication"
  - "UIScreen.main.bounds.height * 0.6/0.7 for map height in detail views"

patterns-established:
  - "NavigationStack + List with sections for data browsing screens"
  - "Swipe-to-delete and swipe-to-export gesture patterns for list rows"
  - "Detail view pattern: Map (60-70%) + stats card below with .ultraThinMaterial"
  - "Format helpers as private methods for distance (km), duration (HH:mm:ss), speed (km/h)"

# Metrics
duration: 4min
completed: 2026-02-09
---

# Phase 3 Plan 2: Stats Screen UI Summary

**Stats screen with two-section ride/GPX list, swipe delete/export, GPX file import, and detail views showing orange/purple polylines on maps with stats cards**

## Performance

- **Duration:** 4 min
- **Started:** 2026-02-09T03:48:12Z
- **Completed:** 2026-02-09T03:52:21Z
- **Tasks:** 2
- **Files modified:** 7 (4 created, 3 modified)

## Accomplishments
- Stats screen replaces placeholder with functional NavigationStack + List UI
- Two-section list: Recorded Rides (distance, duration, speed) and Imported GPX Routes
- RideDetailView shows breadcrumb trail as orange MapPolyline with stats card
- GPXRouteDetailView shows imported route as purple MapPolyline with info card
- GPX import via .fileImporter and export via .fileExporter with GPXDocument
- Swipe-to-delete for both rides and routes, swipe-to-export for rides
- RideRecordingService and GPXService wired into environment in NasqaRideApp

## Task Commits

Each task was committed atomically:

1. **Task 1: StatsView and StatsViewModel** - `5ef0fbf` (feat)
2. **Task 2: RideDetailView and GPXRouteDetailView** - `7ef3b42` (feat)

## Files Created/Modified
- `NasqaRide/Features/Stats/StatsView.swift` - Main stats screen with two-section list, GPX import/export, swipe actions
- `NasqaRide/Features/Stats/StatsViewModel.swift` - Observable state management delegating to services via method params
- `NasqaRide/Features/Stats/RideDetailView.swift` - Map with orange breadcrumb polyline + ride statistics card
- `NasqaRide/Features/Stats/GPXRouteDetailView.swift` - Map with purple GPX route polyline + route info card
- `NasqaRide/Navigation/MainTabView.swift` - Replaced StatsPlaceholderView with StatsView
- `NasqaRide/App/NasqaRideApp.swift` - Added RideRecordingService and GPXService environment injection
- `NasqaRide.xcodeproj/project.pbxproj` - Added Stats group with 4 new files

## Decisions Made
- Services injected via method parameters in StatsViewModel (not stored) for testability consistency with existing pattern
- Orange polyline for recorded rides, purple for imported GPX (distinct from blue navigation routes in MapScreenView)
- GPXService.importGPXFile already handles security-scoped access internally, so ViewModel delegates without duplication
- Map heights use screen percentage (60% rides, 70% GPX) rather than fixed heights for device adaptability
- ContentUnavailableView used for both empty list states and empty coordinate states in detail views

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 3 - Blocking] Added RideRecordingService and GPXService to environment**
- **Found during:** Task 1 (StatsView creation)
- **Issue:** StatsView uses @Environment(RideRecordingService.self) and @Environment(GPXService.self) but these services were not injected in NasqaRideApp.swift
- **Fix:** Added @State properties and .environment() modifiers for both services in NasqaRideApp
- **Files modified:** NasqaRide/App/NasqaRideApp.swift
- **Verification:** Type-check passes with all environment dependencies
- **Committed in:** 5ef0fbf (Task 1 commit)

---

**Total deviations:** 1 auto-fixed (1 blocking)
**Impact on plan:** Essential for StatsView to function. No scope creep.

## Issues Encountered
None.

## User Setup Required
None - no external service configuration required.

## Next Phase Readiness
- Stats screen fully functional for viewing, deleting, importing, and exporting rides/routes
- Recording UI (03-03) can build on this foundation for start/stop recording controls
- Ride history (03-04) may extend stats with filtering/sorting
- Recording mode orchestration (navigation vs recording priority) deferred to 03-03

---
*Phase: 03-ride-recording*
*Completed: 2026-02-09*
