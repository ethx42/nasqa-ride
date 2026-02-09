import SwiftUI
import UniformTypeIdentifiers

/// FileDocument conformance for GPX export via .fileExporter.
/// Wraps a GPX XML string for system file export dialogs.
struct GPXDocument: FileDocument {
    static var readableContentTypes: [UTType] {
        [.gpx]
    }

    var gpxString: String

    /// Creates a GPXDocument from a GPX XML string.
    init(gpxString: String) {
        self.gpxString = gpxString
    }

    /// Reads a GPX file from a ReadConfiguration.
    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents,
              let string = String(data: data, encoding: .utf8)
        else {
            throw CocoaError(.fileReadCorruptFile)
        }
        gpxString = string
    }

    /// Writes the GPX XML string to a file wrapper.
    func fileWrapper(configuration _: WriteConfiguration) throws -> FileWrapper {
        guard let data = gpxString.data(using: .utf8) else {
            throw CocoaError(.fileWriteUnknown)
        }
        return FileWrapper(regularFileWithContents: data)
    }
}
