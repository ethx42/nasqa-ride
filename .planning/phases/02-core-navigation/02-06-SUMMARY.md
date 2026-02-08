---
phase: 02-core-navigation
plan: 06
subsystem: ui
tags: [swiftui, offline-maps, tile-caching, mapkit, uiviewrepresentable]

# Dependency graph
requires:
  - phase: 02-core-navigation (plan 05)
    provides: TileCacheService, TileDownloadView, OfflineMapView, CachedTileOverlay, CachedRoute persistence
  - phase: 02-core-navigation (plan 03)
    provides: MapScreenView, MapScreenViewModel, RoutePreviewView
provides:
  - Download button in RoutePreviewView triggering TileDownloadView sheet
  - Conditional map layer switching between SwiftUI Map and OfflineMapView
  - Offline mode toggle button (visible when cached tiles exist)
  - Offline Mode badge indicator
  - Full UI path to offline map components
affects: [03-ride-recording, 05-polish]

# Tech tracking
tech-stack:
  added: []
  patterns:
    - "Conditional @ViewBuilder for online/offline map rendering"
    - "Closure-based action passing from parent view to child view for sheet presentation"

key-files:
  created: []
  modified:
    - NasqaRide/Features/Map/MapScreenView.swift
    - NasqaRide/Features/Map/MapScreenViewModel.swift
    - NasqaRide/Features/Navigation/RoutePreviewView.swift

key-decisions:
  - "Download button in RoutePreviewView (not NavigationHUD) -- user downloads before starting navigation"
  - "Download button hidden during active download to prevent double-trigger"
  - "Offline toggle in bottom-right VStack with recenter button for thumb-reachable placement"

patterns-established:
  - "Closure forwarding pattern: MapScreenView passes onDownloadMaps closure to RoutePreviewView"
  - "Conditional map display: @ViewBuilder with if/else for offline/online map switching"

# Metrics
duration: 4min
completed: 2026-02-08
---

# Phase 2 Plan 6: Offline Map UI Wiring Summary

**Wired TileDownloadView and OfflineMapView into MapScreenView with download button in route preview, offline mode toggle, and offline indicator badge**

## Performance

- **Duration:** 4 min
- **Started:** 2026-02-08T22:41:25Z
- **Completed:** 2026-02-08T22:45:08Z
- **Tasks:** 1
- **Files modified:** 3

## Accomplishments
- Download button in RoutePreviewView opens TileDownloadView sheet for pre-caching route tiles
- MapScreenView conditionally renders OfflineMapView (UIKit MKMapView) when offline mode active
- Offline mode toggle button appears when cached tiles exist (cacheSize > 0)
- Yellow "Offline Mode" capsule badge displayed at top of screen when in offline mode
- Full project compiles with only a pre-existing Sendable warning

## Task Commits

Each task was committed atomically:

1. **Task 1: Add offline state to ViewModel and wire TileDownloadView + OfflineMapView into MapScreenView** - `a8ed904` (feat)

**Plan metadata:** (pending)

## Files Created/Modified
- `NasqaRide/Features/Map/MapScreenViewModel.swift` - Added showingTileDownload and isOfflineMode state properties
- `NasqaRide/Features/Map/MapScreenView.swift` - Added TileCacheService environment, conditional mapLayer, offline badge, offline toggle button, TileDownloadView sheet, onDownloadMaps closure to RoutePreviewView
- `NasqaRide/Features/Navigation/RoutePreviewView.swift` - Added TileCacheService environment, onDownloadMaps closure parameter, Download button with arrow.down.circle icon

## Decisions Made
- Download button placed in RoutePreviewView (not NavigationHUD) because users should download tiles before starting navigation, not during active turn-by-turn
- Download button hidden during active download (`!tileCacheService.isDownloading`) to prevent triggering multiple simultaneous downloads
- Offline toggle placed in bottom-right VStack alongside recenter button for consistent thumb-reachable glove-friendly placement
- Used `.foregroundStyle(.secondary)` for download button to visually distinguish it as a secondary action versus the green "Start" primary action

## Deviations from Plan

None - plan executed exactly as written.

## Issues Encountered
- External linter reverted uncommitted changes from prior sessions (TileCacheService, MainTabView, MapScreenViewModel) to their committed state. Resolved by restoring all files to committed state via `git checkout` before applying changes, then immediately staging after writes.

## User Setup Required

None - no external service configuration required. (Stadia Maps API key setup was handled in plan 02-05.)

## Next Phase Readiness
- All offline map UI paths are now connected -- user can search destination, preview route, download tiles, start navigation, and toggle offline mode
- Success criterion #4 (offline map functionality) UI path is complete
- Ready for Phase 3 (Ride Recording) or remaining gap closure plans

---
*Phase: 02-core-navigation*
*Completed: 2026-02-08*
