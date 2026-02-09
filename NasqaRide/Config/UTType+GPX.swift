import UniformTypeIdentifiers

extension UTType {
    /// The GPX (GPS Exchange Format) file type.
    /// Registered as an imported type declaration in Info.plist.
    static var gpx: UTType {
        UTType(importedAs: "com.topografix.gpx", conformingTo: .xml)
    }
}
