---
phase: 03-ride-recording
plan: 01
subsystem: recording
tags: [gpx, xml-parser, breadcrumb, ride-recording, corelocation, filedocument]

# Dependency graph
requires:
  - phase: 01-foundation
    provides: LocationService, CodableCoordinate model
provides:
  - BreadcrumbPoint, RecordedRide, ImportedGPXRoute, GPXDocument models
  - RideRecordingService with start/stop/flush/recover/CRUD
  - GPXService with parse/generate/import/export
  - UTType.gpx and Info.plist document type declarations
  - LocationService recording mode (pausesLocationUpdatesAutomatically=false)
affects: [03-02, 03-03, 03-04, 05-polish]

# Tech tracking
tech-stack:
  added: [XMLParser (Foundation), UniformTypeIdentifiers, FileDocument]
  patterns: [60s periodic disk flush for crash recovery, security-scoped URL access for file import, XMLParserDelegate for GPX parsing]

key-files:
  created:
    - NasqaRide/Models/BreadcrumbPoint.swift
    - NasqaRide/Models/RecordedRide.swift
    - NasqaRide/Models/ImportedGPXRoute.swift
    - NasqaRide/Models/GPXDocument.swift
    - NasqaRide/Config/UTType+GPX.swift
    - NasqaRide/Services/RideRecordingService.swift
    - NasqaRide/Services/GPXService.swift
  modified:
    - NasqaRide/Services/LocationService.swift
    - NasqaRide/Info.plist

key-decisions:
  - "BreadcrumbPoint created from CLLocation with horizontalAccuracy filter at 50m threshold"
  - "RecordedRide totalDistance filters points with accuracy > 50m before calculation (GPS jitter protection)"
  - "ImportedGPXRoute reuses CodableCoordinate from CachedRoute.swift for consistency"
  - "GPXXMLParser is a plain NSObject + XMLParserDelegate, NOT @Observable (parser helper only)"
  - "GPX parsing runs on Task.detached to avoid blocking main actor"
  - "ActiveRecording flushed to current_recording.json every 60s with atomic write for crash recovery"
  - "Recording mode: pausesLocationUpdatesAutomatically=false prevents gaps in breadcrumb trails"
  - "Navigation mode takes priority over recording mode; UI layer orchestrates mode switching"

patterns-established:
  - "Documents directory subdirectories for domain data: rides/, gpx_routes/"
  - "Crash recovery via periodic flush of in-progress data to well-known JSON file"
  - "Security-scoped URL access pattern for file import (startAccessingSecurityScopedResource/defer stop)"
  - "GPX 1.1 XML generation with proper escaping (&amp; &lt; &gt; &quot; &apos;)"

# Metrics
duration: 4min
completed: 2026-02-09
---

# Phase 3 Plan 1: Data Models & Services Summary

**Ride recording service with 60s crash-recovery flush, GPX 1.1 parser/generator with multi-track support, and 4 Codable models for breadcrumbs, rides, and imported routes**

## Performance

- **Duration:** 4 min
- **Started:** 2026-02-09T03:42:06Z
- **Completed:** 2026-02-09T03:46:07Z
- **Tasks:** 2
- **Files modified:** 9 (6 created, 1 modified, 2 pbxproj/plist updated)

## Accomplishments
- Complete data model layer: BreadcrumbPoint, RecordedRide, ImportedGPXRoute, GPXDocument
- RideRecordingService with full recording lifecycle, periodic disk flush, and crash recovery
- GPXService with XMLParser-based GPX 1.1 parsing (multi-track), XML generation, and file import/export
- LocationService recording mode with pausesLocationUpdatesAutomatically=false for gap-free breadcrumbs
- UTType.gpx registered in code and Info.plist with document type declaration

## Task Commits

Each task was committed atomically:

1. **Task 1: Data models and UTType extension** - `3c1d770` (feat)
2. **Task 2: RideRecordingService and GPXService** - `147fd10` (feat)

## Files Created/Modified
- `NasqaRide/Models/BreadcrumbPoint.swift` - GPS point struct with CLLocation convenience init
- `NasqaRide/Models/RecordedRide.swift` - Completed ride with computed distance/duration/speed
- `NasqaRide/Models/ImportedGPXRoute.swift` - Imported GPX route reusing CodableCoordinate
- `NasqaRide/Models/GPXDocument.swift` - FileDocument for .fileExporter GPX export
- `NasqaRide/Config/UTType+GPX.swift` - UTType.gpx as com.topografix.gpx conforming to .xml
- `NasqaRide/Services/RideRecordingService.swift` - Recording lifecycle, 60s flush, crash recovery, ride CRUD
- `NasqaRide/Services/GPXService.swift` - GPX parsing (XMLParserDelegate), generation, import/export
- `NasqaRide/Services/LocationService.swift` - Added startRecordingMode/stopRecordingMode
- `NasqaRide/Info.plist` - UTImportedTypeDeclarations and CFBundleDocumentTypes for GPX

## Decisions Made
- BreadcrumbPoint uses convenience init from CLLocation for clean conversion
- RecordedRide filters points with horizontalAccuracy > 50m in totalDistance calculation (GPS jitter per research)
- GPXXMLParser is a plain NSObject, not @Observable -- it is a parsing helper only
- GPX parsing dispatched to Task.detached to avoid blocking the main actor
- ActiveRecording uses a simple Codable struct (not the full RecordedRide) for minimal flush overhead
- Rides stored as individual JSON files in rides/ directory (not a single array file) for better crash resilience
- Config group added to Xcode project for UTType+GPX.swift

## Deviations from Plan
None - plan executed exactly as written.

## Issues Encountered
None.

## User Setup Required
None - no external service configuration required.

## Next Phase Readiness
- All data models and services ready for Wave 2 UI plans (03-02, 03-03, 03-04)
- RideRecordingService and GPXService need to be injected via .environment() in NasqaRideApp when UI is wired
- Recording mode/navigation mode conflict resolution documented but deferred to UI layer (Plan 03-03)

---
*Phase: 03-ride-recording*
*Completed: 2026-02-09*
