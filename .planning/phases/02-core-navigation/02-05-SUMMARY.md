---
phase: 02-core-navigation
plan: 05
subsystem: offline-maps
tags: [mapkit, mktileoverlay, stadia-maps, uiviewrepresentable, tile-caching, offline-navigation]

# Dependency graph
requires:
  - phase: 02-core-navigation/02-03
    provides: "RouteService, MapScreenView, navigation state management"
provides:
  - "CachedTileOverlay with disk-based tile caching for offline map display"
  - "TileCacheService with route corridor tile download and progress tracking"
  - "OfflineMapView UIViewRepresentable wrapper for MKMapView with tile overlays"
  - "TileDownloadView with download progress UI and cache management"
  - "Route persistence to disk for offline turn-by-turn navigation"
affects: [05-polish]

# Tech tracking
tech-stack:
  added: [stadia-maps-tiles]
  patterns: [uiviewrepresentable-wrapping, tile-cache-disk-storage, slippy-map-tile-math, route-corridor-buffering]

key-files:
  created:
    - NasqaRide/Features/OfflineMaps/CachedTileOverlay.swift
    - NasqaRide/Features/OfflineMaps/OfflineMapView.swift
    - NasqaRide/Features/OfflineMaps/TileDownloadView.swift
    - NasqaRide/Services/TileCacheService.swift
  modified:
    - NasqaRide/Services/RouteService.swift
    - NasqaRide/App/NasqaRideApp.swift
    - NasqaRide.xcodeproj/project.pbxproj

key-decisions:
  - "UIViewRepresentable MKMapView for offline maps because SwiftUI Map does not support MKTileOverlay"
  - "Stadia Maps outdoors style tiles for motorcycle navigation readability"
  - "500m buffer around route corridor for tile download coverage"
  - "Zoom levels 10-15 default for route corridor tile download (balance of detail vs storage)"
  - "CachedRoute persisted to documents directory as JSON for offline navigation fallback"

patterns-established:
  - "UIViewRepresentable: OfflineMapView wraps MKMapView with Coordinator for MKMapViewDelegate"
  - "Slippy map tile math: standard x/y tile coordinate calculation from lat/lng at zoom level"
  - "Disk cache layout: cacheDirectory/z/x/y.png for tile storage"

# Metrics
duration: 5min
completed: 2026-02-08
---

# Phase 2 Plan 5: Offline Maps Summary

**Stadia Maps tile caching with route corridor download, UIViewRepresentable MKMapView for offline display, and route data persistence for cellular dead zones**

## Performance

- **Duration:** ~5 min (continuation from checkpoint)
- **Started:** 2026-02-08
- **Completed:** 2026-02-08
- **Tasks:** 3 (2 auto + 1 human-verify checkpoint)
- **Files modified:** 7

## Accomplishments
- CachedTileOverlay subclasses MKTileOverlay with disk-first caching (check cache before network fetch)
- TileCacheService calculates route corridor tiles using slippy map math with 500m buffer and downloads with cancellable progress
- OfflineMapView wraps MKMapView via UIViewRepresentable for tile overlay and route polyline rendering
- TileDownloadView provides glove-friendly download progress UI with cancel and cache clear
- RouteService now persists CachedRoute to disk on navigation start for offline fallback

## Task Commits

Each task was committed atomically:

1. **Task 1: Create CachedTileOverlay, TileCacheService, and OfflineMapView** - `f58a1e9` (feat)
2. **Task 2: Create TileDownloadView, add route caching to RouteService, wire into app** - `8fd2077` (feat)
3. **Task 3: Human verification checkpoint** - approved by user (no commit)

## Files Created/Modified
- `NasqaRide/Features/OfflineMaps/CachedTileOverlay.swift` - MKTileOverlay subclass with disk cache (z/x/y.png layout)
- `NasqaRide/Features/OfflineMaps/OfflineMapView.swift` - UIViewRepresentable MKMapView with tile overlay and route polyline
- `NasqaRide/Features/OfflineMaps/TileDownloadView.swift` - Download progress UI with cancel, cache size display, clear cache
- `NasqaRide/Services/TileCacheService.swift` - Route corridor tile calculation, download with progress, cache management
- `NasqaRide/Services/RouteService.swift` - Added saveRouteToCache/loadCachedRoute/deleteCachedRoute for offline persistence
- `NasqaRide/App/NasqaRideApp.swift` - TileCacheService injected into SwiftUI environment
- `NasqaRide.xcodeproj/project.pbxproj` - New file references added

## Decisions Made
- Used UIViewRepresentable to wrap MKMapView because SwiftUI native Map does not support MKTileOverlay for custom tile sources
- Stadia Maps "outdoors" tile style chosen for motorcycle navigation readability (terrain + roads)
- 500m buffer around route corridor ensures adequate tile coverage for GPS drift and minor detours
- Zoom levels 10-15 as default range balances detail for navigation with reasonable download/storage size
- Route data persisted to documents directory (survives app restarts) vs caches directory (tiles can be re-downloaded)
- API key stored in UserDefaults for simplicity; production would use Keychain

## Deviations from Plan

None - plan executed exactly as written.

## User Setup Required

**External services require manual configuration.** Stadia Maps API key needed for tile downloads:
- Create account at https://client.stadiamaps.com/signup
- Generate API key from Dashboard -> API Keys
- Enter key in app settings (stored in UserDefaults)
- Free tier: 200K credits/month

## Next Phase Readiness
- Offline map infrastructure complete and ready for use
- Route caching enables offline navigation when cellular connectivity is lost
- Phase 2 (Core Navigation) is now fully complete with all 5 plans delivered
- Ready to proceed to Phase 3 (Recording) or Phase 4 (Media) which are independent

---
*Phase: 02-core-navigation*
*Completed: 2026-02-08*
