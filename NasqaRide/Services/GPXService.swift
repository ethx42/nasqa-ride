import CoreLocation
import Foundation

/// Manages GPX file parsing, generation, import, and export.
/// Handles multi-track GPX 1.1 files and produces valid GPX XML output.
@Observable
@MainActor
class GPXService {
    // MARK: - Published State

    var importedRoutes: [ImportedGPXRoute] = []
    var importError: Error?
    var isImporting: Bool = false

    // MARK: - File Paths

    private var documentsDirectory: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
    }

    private var gpxDirectoryURL: URL {
        documentsDirectory.appendingPathComponent("gpx_routes")
    }

    // MARK: - Initialization

    init() {
        ensureGPXDirectoryExists()
    }

    // MARK: - GPX Parsing

    /// Parses GPX data and creates an ImportedGPXRoute.
    /// Runs parsing off the main actor to avoid blocking UI.
    func parseGPX(data: Data, fileName: String) async throws -> ImportedGPXRoute {
        let (name, coordinates) = try await Task.detached {
            let parser = GPXXMLParser(data: data)
            return try parser.parse()
        }.value

        let routeName = name ?? fileName.replacingOccurrences(
            of: ".gpx",
            with: "",
            options: .caseInsensitive
        )

        return ImportedGPXRoute(
            id: UUID(),
            name: routeName,
            fileName: fileName,
            importDate: Date(),
            coordinates: coordinates
        )
    }

    /// Imports a GPX file from a security-scoped URL (e.g., from document picker).
    func importGPXFile(url: URL) async throws {
        isImporting = true
        importError = nil

        defer {
            isImporting = false
        }

        let didStartAccessing = url.startAccessingSecurityScopedResource()
        defer {
            if didStartAccessing {
                url.stopAccessingSecurityScopedResource()
            }
        }

        do {
            let data = try Data(contentsOf: url)
            let fileName = url.lastPathComponent
            let route = try await parseGPX(data: data, fileName: fileName)
            saveImportedRoute(route)
        } catch {
            importError = error
            throw error
        }
    }

    // MARK: - GPX Generation

    /// Generates a valid GPX 1.1 XML string from a RecordedRide.
    /// Includes proper XML escaping and ISO8601 timestamps.
    func generateGPX(from ride: RecordedRide) -> String {
        let isoFormatter = ISO8601DateFormatter()
        isoFormatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]

        var xml = """
        <?xml version="1.0" encoding="UTF-8"?>
        <gpx version="1.1" creator="NasqaRide"
          xmlns="http://www.topografix.com/GPX/1/1"
          xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"
          xsi:schemaLocation="http://www.topografix.com/GPX/1/1 http://www.topografix.com/GPX/1/1/gpx.xsd">
          <metadata>
            <name>\(escapeXML(ride.name))</name>
            <time>\(isoFormatter.string(from: ride.startDate))</time>
          </metadata>
          <trk>
            <name>\(escapeXML(ride.name))</name>
            <trkseg>

        """

        // Generate track points
        for point in ride.points {
            xml += "      <trkpt lat=\"\(point.latitude)\" lon=\"\(point.longitude)\">\n"
            xml += "        <ele>\(point.altitude)</ele>\n"
            xml += "        <time>\(isoFormatter.string(from: point.timestamp))</time>\n"
            xml += "      </trkpt>\n"
        }

        print("[GPXService] Generated GPX with \(ride.points.count) points")

        xml += """
            </trkseg>
          </trk>
        </gpx>
        """

        return xml
    }

    // MARK: - Route CRUD

    /// Saves an imported route to the gpx_routes/ directory.
    func saveImportedRoute(_ route: ImportedGPXRoute) {
        do {
            let data = try JSONEncoder().encode(route)
            let fileURL = gpxDirectoryURL.appendingPathComponent("\(route.id.uuidString).json")
            try data.write(to: fileURL, options: .atomic)
            importedRoutes.insert(route, at: 0)
        } catch {
            print("[GPXService] Save imported route failed: \(error)")
        }
    }

    /// Loads all imported routes from the gpx_routes/ directory, sorted by importDate descending.
    func loadImportedRoutes() {
        let fileManager = FileManager.default
        guard let files = try? fileManager.contentsOfDirectory(
            at: gpxDirectoryURL,
            includingPropertiesForKeys: nil
        ) else { return }

        let decoder = JSONDecoder()
        var routes: [ImportedGPXRoute] = []

        for file in files where file.pathExtension == "json" {
            if let data = try? Data(contentsOf: file),
               let route = try? decoder.decode(ImportedGPXRoute.self, from: data)
            {
                routes.append(route)
            }
        }

        importedRoutes = routes.sorted { $0.importDate > $1.importDate }
    }

    /// Deletes an imported route from disk and removes it from the in-memory array.
    func deleteImportedRoute(_ route: ImportedGPXRoute) {
        let fileURL = gpxDirectoryURL.appendingPathComponent("\(route.id.uuidString).json")
        try? FileManager.default.removeItem(at: fileURL)
        importedRoutes.removeAll { $0.id == route.id }
    }

    // MARK: - Private Helpers

    private func ensureGPXDirectoryExists() {
        try? FileManager.default.createDirectory(
            at: gpxDirectoryURL,
            withIntermediateDirectories: true
        )
    }

    /// Escapes special XML characters in a string.
    private func escapeXML(_ string: String) -> String {
        string
            .replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
            .replacingOccurrences(of: "\"", with: "&quot;")
            .replacingOccurrences(of: "'", with: "&apos;")
    }
}

// MARK: - GPX XML Parser

/// Parses GPX 1.1 XML data using XMLParser.
/// Supports multi-track files by collecting ALL tracks and ALL segments.
class GPXXMLParser: NSObject, XMLParserDelegate {
    // MARK: - Parse Errors

    enum GPXParseError: LocalizedError {
        case malformedXML(String)
        case noTrackPoints
        case fileReadError(String)

        var errorDescription: String? {
            switch self {
            case let .malformedXML(detail):
                return "The GPX file is malformed: \(detail)"
            case .noTrackPoints:
                return "The GPX file contains no track points."
            case let .fileReadError(detail):
                return "Could not read the GPX file: \(detail)"
            }
        }
    }

    // MARK: - State

    private let data: Data
    private var coordinates: [CodableCoordinate] = []
    private var trackName: String?
    private var metadataName: String?

    // Parsing state
    private var currentElement: String = ""
    private var currentText: String = ""
    private var currentLat: Double?
    private var currentLon: Double?
    private var insideTrack: Bool = false
    private var insideMetadata: Bool = false
    private var parseError: Error?

    // MARK: - Init

    init(data: Data) {
        self.data = data
        super.init()
    }

    // MARK: - Parse

    /// Parses the GPX data and returns the track name (if any) and coordinate array.
    func parse() throws -> (name: String?, coordinates: [CodableCoordinate]) {
        let parser = XMLParser(data: data)
        parser.delegate = self
        parser.shouldProcessNamespaces = false

        guard parser.parse() else {
            if let error = parseError {
                throw error
            }
            throw GPXParseError.malformedXML("XML parsing failed")
        }

        print("[GPXService] Parsed GPX: found \(coordinates.count) coordinates")

        guard !coordinates.isEmpty else {
            // Log GPX content for debugging
            if let gpxString = String(data: data, encoding: .utf8) {
                print("[GPXService] GPX with no coordinates:\n\(gpxString.prefix(500))")
            }
            throw GPXParseError.noTrackPoints
        }

        let name = trackName ?? metadataName
        return (name: name, coordinates: coordinates)
    }

    // MARK: - XMLParserDelegate

    func parser(_: XMLParser, didStartElement elementName: String,
                namespaceURI _: String?, qualifiedName _: String?,
                attributes: [String: String] = [:])
    {
        currentElement = elementName
        currentText = ""

        switch elementName {
        case "trk":
            insideTrack = true
        case "metadata":
            insideMetadata = true
        case "trkpt":
            if let latStr = attributes["lat"], let lonStr = attributes["lon"],
               let lat = Double(latStr), let lon = Double(lonStr)
            {
                currentLat = lat
                currentLon = lon
            }
        default:
            break
        }
    }

    func parser(_: XMLParser, foundCharacters string: String) {
        currentText += string
    }

    func parser(_: XMLParser, didEndElement elementName: String,
                namespaceURI _: String?, qualifiedName _: String?)
    {
        let trimmed = currentText.trimmingCharacters(in: .whitespacesAndNewlines)

        switch elementName {
        case "trkpt":
            if let lat = currentLat, let lon = currentLon {
                coordinates.append(CodableCoordinate(latitude: lat, longitude: lon))
            }
            currentLat = nil
            currentLon = nil
        case "name":
            if insideTrack, trackName == nil {
                trackName = trimmed
            } else if insideMetadata {
                metadataName = trimmed
            }
        case "trk":
            insideTrack = false
        case "metadata":
            insideMetadata = false
        default:
            break
        }
    }

    func parser(_: XMLParser, parseErrorOccurred error: Error) {
        parseError = GPXParseError.malformedXML(error.localizedDescription)
    }
}
