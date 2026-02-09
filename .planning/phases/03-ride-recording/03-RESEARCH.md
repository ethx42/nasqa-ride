# Phase 3: Ride Recording - Research

**Researched:** 2026-02-08
**Domain:** GPS breadcrumb recording, ride statistics, GPX import/export, background location persistence
**Confidence:** HIGH

## Summary

Phase 3 adds ride recording (GPS breadcrumb trails with periodic disk persistence), ride statistics viewing, GPX file export, and GPX file import. The codebase already has solid foundations: `LocationService` with background location capability and `enableBackgroundUpdates()` prepared for this phase, `CodableCoordinate` for serializing coordinates, documents directory persistence patterns from `CachedRoute`, and MapKit's `MapPolyline` for drawing coordinate arrays on the map.

The primary technical challenges are: (1) ensuring breadcrumb data survives app crashes by writing incrementally to disk, (2) GPX file parsing and generation including multi-track support, and (3) properly registering the app as a GPX document handler for iOS file import/export via the Files app.

**Primary recommendation:** Hand-roll GPX parsing with Foundation's `XMLParser` (no third-party dependencies; GPX 1.1 is a simple, well-defined XML schema) and use SwiftUI's native `.fileImporter`/`.fileExporter` modifiers for file I/O. Store breadcrumbs as append-friendly JSON files in the documents directory, flushing every 60 seconds per REC-03.

## Standard Stack

The established libraries/tools for this domain:

### Core
| Library | Version | Purpose | Why Standard |
|---------|---------|---------|--------------|
| Foundation XMLParser | Built-in | Parse GPX XML files | GPX is simple XML; avoids third-party dependency; project currently has zero SPM packages |
| SwiftUI `.fileImporter` / `.fileExporter` | iOS 17+ | Import/export GPX files from Files app | Native SwiftUI modifiers; no UIKit bridging needed |
| SwiftUI `MapPolyline` | iOS 17+ | Display breadcrumb trails and GPX routes on map | Already used for route display in MapScreenView |
| CoreLocation CLLocationManager | Built-in | Background GPS recording | Already configured in LocationService with `enableBackgroundUpdates()` |
| Foundation FileManager | Built-in | Persistent storage of ride data | Already used for CachedRoute and tile cache |
| UniformTypeIdentifiers UTType | Built-in | Define GPX file type for import/export | Required for `.fileImporter` allowedContentTypes |

### Supporting
| Library | Version | Purpose | When to Use |
|---------|---------|---------|-------------|
| SwiftUI `ShareLink` | iOS 16+ | Share exported GPX files | Alternative to `.fileExporter` for quick sharing |

### Alternatives Considered
| Instead of | Could Use | Tradeoff |
|------------|-----------|----------|
| Hand-rolled GPX parser | CoreGPX (SPM) | CoreGPX is the standard library (v0.9.3, pure Swift, GPX 1.0+1.1). However, GPX is simple XML -- adding a first SPM dependency just for XML parsing is not justified when Foundation XMLParser handles it cleanly. CoreGPX would be warranted if the app needed full GPX extensions, route planning features, or complex multi-schema support. |
| Hand-rolled GPX writer | CoreGPX | Same reasoning. Writing GPX XML strings is straightforward for the export use case (single track with trackpoints). |
| `.fileExporter` | UIActivityViewController | `.fileExporter` is the modern SwiftUI approach. UIActivityViewController requires UIKit bridging. Use `.fileExporter` for "Save to Files" and `ShareLink` for "Share with other apps". |
| JSON ride storage | SwiftData / Core Data | JSON files in documents directory match the existing CachedRoute pattern. No database ORM needed for simple ride list + coordinate arrays. SwiftData would add complexity for minimal benefit at this data scale. |

**Installation:**
```bash
# No new dependencies required. All functionality uses built-in frameworks.
```

## Architecture Patterns

### Recommended Project Structure
```
NasqaRide/
├── Features/
│   └── Stats/                      # Replaces Placeholder/StatsPlaceholderView.swift
│       ├── StatsView.swift          # Ride list + imported GPX list
│       ├── StatsViewModel.swift     # Drives stats screen state
│       ├── RideDetailView.swift     # Individual ride on map + stats
│       └── GPXRouteDetailView.swift # Imported GPX route on map
├── Models/
│   ├── RecordedRide.swift           # Codable model for a completed ride
│   ├── BreadcrumbPoint.swift        # Single GPS point with timestamp
│   ├── ImportedGPXRoute.swift       # Codable model for imported GPX
│   └── GPXDocument.swift            # FileDocument for .fileExporter
├── Services/
│   ├── RideRecordingService.swift   # Start/stop recording, breadcrumb collection, disk flush
│   └── GPXService.swift             # Parse/generate GPX XML, import/export logic
└── UI/
    └── Components/
        └── RideRecordingButton.swift # Start/stop toggle on map screen
```

### Pattern 1: Append-Friendly Breadcrumb Storage
**What:** Store active recording breadcrumbs in a "current_recording.json" file, appending new points every 60 seconds. On recording stop, move to a permanent ride file.
**When to use:** Active ride recording that must survive crashes (REC-03, REC-04).
**Example:**
```swift
// Source: Established pattern from CachedRoute persistence in RouteService.swift
struct BreadcrumbPoint: Codable {
    let latitude: Double
    let longitude: Double
    let altitude: Double
    let timestamp: Date
    let speed: Double        // m/s from CLLocation
    let horizontalAccuracy: Double
}

struct ActiveRecording: Codable {
    let startDate: Date
    var points: [BreadcrumbPoint]
}

// Every 60 seconds, encode full array and write atomically
func flushToDisk() throws {
    let data = try JSONEncoder().encode(activeRecording)
    try data.write(to: activeRecordingURL, options: .atomic)
}
```

### Pattern 2: @Observable Service with Environment Injection
**What:** New services follow the existing `@Observable` + `@Environment` pattern used throughout the app.
**When to use:** All new services (RideRecordingService, GPXService).
**Example:**
```swift
// Source: Existing pattern from RouteService, LocationService, etc.
@Observable
@MainActor
class RideRecordingService {
    var isRecording: Bool = false
    var currentRide: ActiveRecording?
    var recordedRides: [RecordedRide] = []
    // ...
}

// In NasqaRideApp.swift:
@State private var rideRecordingService = RideRecordingService()
// ... .environment(rideRecordingService)
```

### Pattern 3: GPX Parsing with XMLParser
**What:** Event-driven SAX parsing using Foundation's XMLParser for GPX files.
**When to use:** Importing GPX files (GPX-01 through GPX-07).
**Example:**
```swift
// Source: Foundation XMLParser documentation
class GPXParser: NSObject, XMLParserDelegate {
    private var tracks: [[CLLocationCoordinate2D]] = []
    private var currentTrack: [CLLocationCoordinate2D] = []
    private var currentElement = ""
    private var currentLat: Double?
    private var currentLon: Double?

    func parse(data: Data) throws -> [[CLLocationCoordinate2D]] {
        let parser = XMLParser(data: data)
        parser.delegate = self
        guard parser.parse() else {
            throw GPXParseError.malformedXML(parser.parserError?.localizedDescription ?? "Unknown")
        }
        return tracks
    }

    func parser(_ parser: XMLParser, didStartElement elementName: String, ...) {
        switch elementName {
        case "trkseg": currentTrack = []
        case "trkpt":
            currentLat = Double(attributeDict["lat"] ?? "")
            currentLon = Double(attributeDict["lon"] ?? "")
        default: break
        }
    }

    func parser(_ parser: XMLParser, didEndElement elementName: String, ...) {
        switch elementName {
        case "trkpt":
            if let lat = currentLat, let lon = currentLon {
                currentTrack.append(CLLocationCoordinate2D(latitude: lat, longitude: lon))
            }
        case "trkseg":
            if !currentTrack.isEmpty { tracks.append(currentTrack) }
        default: break
        }
    }
}
```

### Pattern 4: SwiftUI fileImporter with Security-Scoped Access
**What:** Use `.fileImporter` modifier with proper security-scoped URL access.
**When to use:** GPX import from Files app (GPX-01).
**Example:**
```swift
// Source: Apple documentation + SwiftUI fileImporter pattern
.fileImporter(
    isPresented: $showingGPXImport,
    allowedContentTypes: [.gpx],
    allowsMultipleSelection: false
) { result in
    switch result {
    case .success(let urls):
        guard let url = urls.first else { return }
        // CRITICAL: Must access security-scoped resource
        guard url.startAccessingSecurityScopedResource() else { return }
        defer { url.stopAccessingSecurityScopedResource() }

        do {
            let data = try Data(contentsOf: url)
            let route = try gpxService.parseGPX(data: data, fileName: url.lastPathComponent)
            gpxService.saveImportedRoute(route)
        } catch {
            importError = error
        }
    case .failure(let error):
        importError = error
    }
}
```

### Pattern 5: GPX UTType Registration
**What:** Register `com.topografix.gpx` as an imported type in Info.plist.
**When to use:** Required for `.fileImporter` to recognize GPX files (GPX-01).
**Example (Info.plist additions):**
```xml
<key>UTImportedTypeDeclarations</key>
<array>
    <dict>
        <key>UTTypeIdentifier</key>
        <string>com.topografix.gpx</string>
        <key>UTTypeDescription</key>
        <string>GPS Exchange Format (GPX)</string>
        <key>UTTypeConformsTo</key>
        <array>
            <string>public.xml</string>
        </array>
        <key>UTTypeTagSpecification</key>
        <dict>
            <key>public.filename-extension</key>
            <array>
                <string>gpx</string>
            </array>
            <key>public.mime-type</key>
            <string>application/gpx+xml</string>
        </dict>
    </dict>
</array>
<key>CFBundleDocumentTypes</key>
<array>
    <dict>
        <key>CFBundleTypeName</key>
        <string>GPS Exchange Format (GPX)</string>
        <key>CFBundleTypeRole</key>
        <string>Viewer</string>
        <key>LSHandlerRank</key>
        <string>Alternate</string>
        <key>LSItemContentTypes</key>
        <array>
            <string>com.topografix.gpx</string>
        </array>
    </dict>
</array>
```

### Anti-Patterns to Avoid
- **Storing breadcrumbs only in memory:** If the app crashes or iOS terminates it, all recording data is lost. Always persist to disk periodically (REC-03: every 60 seconds).
- **Using Core Data/SwiftData for simple ride storage:** Overengineering for what is essentially a list of JSON files. Match the existing CachedRoute pattern.
- **Parsing GPX with regex:** GPX is XML; use a proper XML parser. Regex on XML is fragile and will break on multi-track files, namespaces, or extensions.
- **Blocking UI during GPX import/parse:** Large GPX files (multi-hour rides) can have thousands of points. Parse on a background task.
- **Forgetting security-scoped URL access:** fileImporter returns security-scoped URLs. Without calling `startAccessingSecurityScopedResource()`, reading will fail on device.

## Don't Hand-Roll

Problems that look simple but have existing solutions:

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| Distance calculation between CLLocation points | Custom haversine formula | `CLLocation.distance(from:)` | Apple's implementation handles Earth curvature, altitude, and coordinate system correctly |
| File picker UI | Custom document browser | SwiftUI `.fileImporter` modifier | Native system UI, handles iCloud, local files, security scoping |
| File save dialog | Custom save flow | SwiftUI `.fileExporter` modifier | System-managed save location selection |
| GPX XML generation | Manual string concatenation | Template-based string interpolation with proper XML escaping | String concatenation misses XML entity escaping (`&`, `<`, `>`) leading to invalid files |
| Background location setup | Custom background task scheduling | `LocationService.enableBackgroundUpdates()` + existing Info.plist `UIBackgroundModes: location` | Already configured in Phase 1; just activate it |
| Ride duration tracking | Manual Timer | Store `startDate` on recording start, compute `Date().timeIntervalSince(startDate)` | Timer-based approaches drift, don't survive backgrounding, and add complexity |

**Key insight:** The existing codebase already has most infrastructure for this phase: background location, coordinate serialization, documents directory persistence, and map polyline display. The new work is primarily the recording lifecycle, statistics computation, and GPX I/O.

## Common Pitfalls

### Pitfall 1: Breadcrumb Data Loss on App Termination
**What goes wrong:** iOS terminates the app (memory pressure, user force-quit) and all recorded breadcrumbs since last save are lost.
**Why it happens:** Data stored only in memory without periodic disk writes.
**How to avoid:** Write to disk every 60 seconds (REC-03). Use `.atomic` write option to prevent partial writes. On app launch, check for `current_recording.json` -- if it exists, the previous recording was interrupted and should be recovered (REC-04).
**Warning signs:** `activeRecording` only exists as an in-memory property with no flush timer.

### Pitfall 2: Security-Scoped URL Access for File Import
**What goes wrong:** GPX file import works in Simulator but fails on device with permission errors.
**Why it happens:** `.fileImporter` returns security-scoped URLs that require explicit access grants.
**How to avoid:** Always call `url.startAccessingSecurityScopedResource()` before reading, and `url.stopAccessingSecurityScopedResource()` in a `defer` block after.
**Warning signs:** Import works in Simulator (no sandboxing) but crashes on device.

### Pitfall 3: Large GPX Files Blocking UI
**What goes wrong:** Importing a long ride GPX (50,000+ trackpoints) freezes the UI for several seconds.
**Why it happens:** XMLParser runs synchronously on the calling thread.
**How to avoid:** Parse GPX data in a `Task { }` block or use `Task.detached`. Show a loading indicator during parsing.
**Warning signs:** No async/await wrapper around the GPX parsing call.

### Pitfall 4: GPX Files with Multiple Tracks/Segments
**What goes wrong:** Only the first track or segment is imported, losing data from multi-track GPX files.
**Why it happens:** Parser assumes one `<trk>` element when GPX-07 requires multi-track support.
**How to avoid:** Collect ALL `<trkseg>` elements across ALL `<trk>` elements. Flatten segments into a single coordinate array for display, or keep separate tracks for more detail.
**Warning signs:** Parser returns after first `</trk>` end tag.

### Pitfall 5: Background Location Stopping After Extended Period
**What goes wrong:** After 20+ minutes in background, location updates stop arriving.
**Why it happens:** iOS 16.4+ changed background location behavior. `pausesLocationUpdatesAutomatically` defaults to true.
**How to avoid:** For ride recording mode, set `pausesLocationUpdatesAutomatically = false` and `showsBackgroundLocationIndicator = true` (shows blue status bar pill). This is already prepared in `LocationService.enableBackgroundUpdates()` but verify it sets `pausesLocationUpdatesAutomatically = true` -- for recording, this should be `false`. The existing method has this set to `true` which may cause issues. Consider a dedicated `startRecordingMode()` method.
**Warning signs:** Recording works for short rides but mysteriously stops on longer ones.

### Pitfall 6: Info.plist GPX Type Not Declared
**What goes wrong:** `.fileImporter` shows GPX files as grayed out / unselectable, especially from iCloud Drive.
**Why it happens:** The app hasn't declared `com.topografix.gpx` as an imported UTType.
**How to avoid:** Add both `UTImportedTypeDeclarations` and `CFBundleDocumentTypes` to Info.plist before implementing file import.
**Warning signs:** Files selectable in Simulator but grayed out on device or iCloud.

### Pitfall 7: Incorrect Distance Accumulation
**What goes wrong:** Total ride distance is significantly longer than actual distance ridden.
**Why it happens:** GPS jitter while stationary adds phantom distance. Low-accuracy readings (horizontalAccuracy > 50m) included in calculations.
**How to avoid:** Filter out points with `horizontalAccuracy > 50` meters. Optionally filter out points where `speed < 1.0` m/s (essentially stationary). Calculate distance as sum of consecutive point-to-point distances using `CLLocation.distance(from:)`.
**Warning signs:** Ride shows 5km when motorcycle was parked the entire time.

## Code Examples

Verified patterns from official sources and existing codebase:

### Ride Statistics Calculation
```swift
// Source: CLLocation.distance(from:) + existing CodableCoordinate pattern
struct RecordedRide: Codable, Identifiable {
    let id: UUID
    let startDate: Date
    let endDate: Date
    let points: [BreadcrumbPoint]

    var duration: TimeInterval {
        endDate.timeIntervalSince(startDate)
    }

    var totalDistance: CLLocationDistance {
        guard points.count >= 2 else { return 0 }
        var distance: CLLocationDistance = 0
        for i in 1..<points.count {
            let prev = CLLocation(latitude: points[i-1].latitude, longitude: points[i-1].longitude)
            let curr = CLLocation(latitude: points[i].latitude, longitude: points[i].longitude)
            distance += curr.distance(from: prev)
        }
        return distance
    }

    var averageSpeed: Double {
        guard duration > 0 else { return 0 }
        return totalDistance / duration  // m/s
    }

    var coordinates: [CLLocationCoordinate2D] {
        points.map { CLLocationCoordinate2D(latitude: $0.latitude, longitude: $0.longitude) }
    }
}
```

### GPX Generation for Export
```swift
// Source: GPX 1.1 schema (topografix.com/gpx/1/1)
func generateGPX(from ride: RecordedRide) -> String {
    let dateFormatter = ISO8601DateFormatter()
    var gpx = """
    <?xml version="1.0" encoding="UTF-8"?>
    <gpx version="1.1" creator="NasqaRide"
         xmlns="http://www.topografix.com/GPX/1/1">
      <metadata>
        <name>\(xmlEscape(ride.name))</name>
        <time>\(dateFormatter.string(from: ride.startDate))</time>
      </metadata>
      <trk>
        <name>\(xmlEscape(ride.name))</name>
        <trkseg>
    """

    for point in ride.points {
        gpx += "      <trkpt lat=\"\(point.latitude)\" lon=\"\(point.longitude)\">\n"
        gpx += "        <ele>\(point.altitude)</ele>\n"
        gpx += "        <time>\(dateFormatter.string(from: point.timestamp))</time>\n"
        gpx += "      </trkpt>\n"
    }

    gpx += """
        </trkseg>
      </trk>
    </gpx>
    """
    return gpx
}

private func xmlEscape(_ string: String) -> String {
    string
        .replacingOccurrences(of: "&", with: "&amp;")
        .replacingOccurrences(of: "<", with: "&lt;")
        .replacingOccurrences(of: ">", with: "&gt;")
        .replacingOccurrences(of: "\"", with: "&quot;")
        .replacingOccurrences(of: "'", with: "&apos;")
}
```

### UTType Extension for GPX
```swift
// Source: UniformTypeIdentifiers framework + com.topografix.gpx standard
import UniformTypeIdentifiers

extension UTType {
    static var gpx: UTType {
        UTType(importedAs: "com.topografix.gpx", conformingTo: .xml)
    }
}
```

### FileDocument for GPX Export
```swift
// Source: SwiftUI FileDocument protocol
import SwiftUI
import UniformTypeIdentifiers

struct GPXDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.gpx] }

    var gpxString: String

    init(gpxString: String) {
        self.gpxString = gpxString
    }

    init(configuration: ReadConfiguration) throws {
        if let data = configuration.file.regularFileContents {
            gpxString = String(decoding: data, as: UTF8.self)
        } else {
            gpxString = ""
        }
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: Data(gpxString.utf8))
    }
}
```

### Displaying Breadcrumb Trail on Map
```swift
// Source: Existing MapScreenView.swift MapPolyline pattern
Map(position: $viewModel.cameraPosition) {
    UserAnnotation()

    // Breadcrumb trail from recorded/imported ride
    if let coordinates = selectedRide?.coordinates, !coordinates.isEmpty {
        MapPolyline(coordinates: coordinates)
            .stroke(.orange, lineWidth: 4)
    }
}
```

### Crash Recovery on App Launch
```swift
// Source: Pattern derived from CachedRoute persistence
func recoverInterruptedRecording() -> RecordedRide? {
    let url = documentsDirectory.appendingPathComponent("current_recording.json")
    guard FileManager.default.fileExists(atPath: url.path),
          let data = try? Data(contentsOf: url),
          let active = try? JSONDecoder().decode(ActiveRecording.self, from: data) else {
        return nil
    }

    // Convert interrupted recording to completed ride
    let ride = RecordedRide(
        id: UUID(),
        startDate: active.startDate,
        endDate: active.points.last?.timestamp ?? active.startDate,
        points: active.points
    )

    // Clean up active recording file
    try? FileManager.default.removeItem(at: url)
    return ride
}
```

### Recording Mode for LocationService
```swift
// Source: Existing LocationService.swift enableBackgroundUpdates() + startNavigationMode() patterns
// NOTE: enableBackgroundUpdates() sets pausesLocationUpdatesAutomatically = true
// For recording, we need it false to avoid gaps. Create dedicated method:
func startRecordingMode() {
    manager.desiredAccuracy = kCLLocationAccuracyBest  // Not BestForNavigation (battery)
    manager.distanceFilter = 10  // Same as default (battery efficient)
    manager.allowsBackgroundLocationUpdates = true
    manager.showsBackgroundLocationIndicator = true
    manager.pausesLocationUpdatesAutomatically = false  // CRITICAL: must be false for recording
    manager.activityType = .automotiveNavigation
}

func stopRecordingMode() {
    manager.desiredAccuracy = kCLLocationAccuracyBest
    manager.distanceFilter = 10
    manager.allowsBackgroundLocationUpdates = false
    manager.showsBackgroundLocationIndicator = false
    manager.pausesLocationUpdatesAutomatically = true
}
```

## State of the Art

| Old Approach | Current Approach | When Changed | Impact |
|--------------|------------------|--------------|--------|
| UIDocumentPickerViewController | SwiftUI `.fileImporter` / `.fileExporter` | iOS 17 | No UIKit bridging needed; native SwiftUI |
| UIActivityViewController for sharing | SwiftUI `ShareLink` | iOS 16 | Declarative sharing with `Transferable` protocol |
| Core Data for local storage | JSON files / SwiftData | iOS 17 | JSON files simpler for this use case; matches existing patterns |
| MKOverlayRenderer for polylines | SwiftUI `MapPolyline` | iOS 17 | Already used in project; declarative map content |
| Manual background task management | `allowsBackgroundLocationUpdates` property | iOS 9+ | Well-established; already configured |

**Deprecated/outdated:**
- `UIDocumentInteractionController`: Replaced by `ShareLink` and `.fileExporter` in SwiftUI
- `MKOverlayView`: Replaced by `MKOverlayRenderer` and now SwiftUI `MapPolyline`

## Open Questions

Things that could not be fully resolved:

1. **GPX Navigation Following (GPX-03)**
   - What we know: Imported GPX routes can be displayed as polylines on the map. The app already has turn-by-turn navigation via MapKit's `MKDirections`.
   - What's unclear: "Following" a GPX route is fundamentally different from MapKit navigation. GPX routes are raw coordinate arrays with no turn-by-turn instructions. True GPX following means displaying the route and showing the user's position relative to it, not generating voice directions.
   - Recommendation: Implement GPX-03 as "display GPX route on map with user position visible" rather than actual turn-by-turn navigation. The user sees the pink/colored GPX line and follows it visually. This matches how motorcycle GPS apps like Scenic and Calimoto handle GPX routes. If voice directions are needed, that would require reverse-engineering the GPX into MKDirections waypoints, which is a Phase 5+ enhancement.

2. **Background Location Reliability on iOS 16.4+**
   - What we know: iOS 16.4 changed background location behavior. Apps with `showsBackgroundLocationIndicator = true` and `pausesLocationUpdatesAutomatically = false` still work reliably when started in foreground.
   - What's unclear: The exact edge cases where iOS might terminate the app during a multi-hour ride.
   - Recommendation: Set `showsBackgroundLocationIndicator = true` (shows blue pill in status bar) and `pausesLocationUpdatesAutomatically = false` during recording. The 60-second disk flush provides crash recovery. If the app is terminated and relaunched, recover the partial recording. For ultimate reliability, consider `startMonitoringSignificantLocationChanges()` as a fallback that can relaunch the app, but this trades GPS accuracy for relaunch capability and may not be needed if standard background updates work.

3. **LocationService Mode Conflicts**
   - What we know: LocationService already has `startNavigationMode()` (high accuracy, never pauses) and `enableBackgroundUpdates()` (pauses allowed). Recording needs its own mode.
   - What's unclear: What happens if the user is navigating AND recording simultaneously?
   - Recommendation: Navigation mode takes priority (higher accuracy, never pauses). Recording should piggyback on whatever location mode is active. When navigation stops but recording continues, switch to recording mode. Add a `startRecordingMode()` method to LocationService.

4. **Existing `enableBackgroundUpdates()` has `pausesLocationUpdatesAutomatically = true`**
   - What we know: The current implementation allows iOS to pause updates, which can create gaps in breadcrumb trails.
   - What's unclear: Whether this was intentional or an oversight.
   - Recommendation: Create a new `startRecordingMode()` that sets `pausesLocationUpdatesAutomatically = false`. Do NOT modify `enableBackgroundUpdates()` as it may be used elsewhere with different intent.

## Sources

### Primary (HIGH confidence)
- Existing codebase: `LocationService.swift`, `CachedRoute.swift`, `RouteService.swift`, `MapScreenView.swift` -- established patterns for services, models, persistence, and map display
- [GPX 1.1 Schema](https://www.topografix.com/gpx/1/1/) -- official GPX format specification
- [Apple: Handling location updates in the background](https://developer.apple.com/documentation/corelocation/handling-location-updates-in-the-background) -- background location requirements
- [Apple: UIDocumentPickerViewController](https://developer.apple.com/documentation/uikit/uidocumentpickerviewcontroller) -- file import documentation
- [Apple: CLLocation.distance(from:)](https://developer.apple.com/documentation/corelocation/cllocation/1423689-distance) -- distance calculation

### Secondary (MEDIUM confidence)
- [SwiftUI file importing and exporting](https://swiftwithmajid.com/2023/05/10/file-importing-and-exporting-in-swiftui/) -- fileImporter/fileExporter patterns with code examples
- [iOS Open GPX Tracker](https://github.com/merlos/iOS-Open-GPX-Tracker) -- production GPX app Info.plist configuration reference
- [CoreGPX](https://github.com/vincentneo/CoreGPX) -- reference for GPX parsing API design patterns
- [How to properly share/export GPX files on iOS](https://aplus.rs/2014/how-to-properly-share-slash-export-gpx-files-on-ios/) -- UTImportedTypeDeclarations configuration
- [Core Location Modern API Tips](https://twocentstudios.com/2024/12/02/core-location-modern-api-tips/) -- iOS 17/18 CLBackgroundActivitySession, modern patterns

### Tertiary (LOW confidence)
- [Apple Developer Forums: Background Location Tracking challenges](https://developer.apple.com/forums/thread/750422) -- community reports of iOS 16.4+ behavior changes
- [Apple Developer Forums: fileImporter and custom UTType](https://developer.apple.com/forums/thread/688402) -- GPX files grayed out in iCloud Drive workaround

## Metadata

**Confidence breakdown:**
- Standard stack: HIGH -- uses only built-in frameworks matching existing codebase patterns; no new dependencies
- Architecture: HIGH -- extends established @Observable service + Environment injection pattern; file structure mirrors existing Features/ layout
- GPX parsing: HIGH -- GPX 1.1 is a well-documented XML schema; Foundation XMLParser is proven
- GPX file I/O: MEDIUM -- SwiftUI fileImporter/fileExporter known to have edge cases with custom UTTypes on device vs simulator; Info.plist configuration is well-documented but fiddly
- Background location recording: MEDIUM -- works reliably with correct configuration, but iOS version-specific behavior changes create uncertainty for multi-hour rides
- Pitfalls: HIGH -- well-documented from open source projects and developer forums

**Research date:** 2026-02-08
**Valid until:** 2026-03-08 (stable domain; GPX spec is frozen, iOS APIs mature)
