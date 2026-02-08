import MapKit

/// An MKTileOverlay subclass that serves tiles from a disk cache before falling back to network.
/// Used by OfflineMapView for offline tile display with Stadia Maps.
class CachedTileOverlay: MKTileOverlay {

    private let cacheDirectory: URL
    private let maxCacheSize: Int

    /// Creates a tile overlay with disk caching support.
    /// - Parameters:
    ///   - urlTemplate: The tile URL template with {z}/{x}/{y} placeholders.
    ///   - cacheDirectory: The directory to store cached tile images.
    ///   - maxCacheSize: Maximum cache size in bytes (default 500MB).
    init(urlTemplate: String?, cacheDirectory: URL, maxCacheSize: Int = 500 * 1024 * 1024) {
        self.cacheDirectory = cacheDirectory
        self.maxCacheSize = maxCacheSize
        super.init(urlTemplate: urlTemplate)
        self.canReplaceMapContent = true
    }

    override func loadTile(at path: MKTileOverlayPath, result: @escaping (Data?, Error?) -> Void) {
        let filePath = tileFilePath(for: path)

        // Check disk cache first
        if let data = try? Data(contentsOf: filePath) {
            result(data, nil)
            return
        }

        // Fetch from network
        let tileURL = url(forTilePath: path)
        URLSession.shared.dataTask(with: tileURL) { [weak self] data, _, error in
            if let data = data, error == nil {
                self?.saveTile(data: data, for: path)
                result(data, nil)
            } else {
                result(nil, error)
            }
        }.resume()
    }

    // MARK: - Private Helpers

    /// Returns the file URL for a cached tile at the given path: cacheDirectory/z/x/y.png
    private func tileFilePath(for path: MKTileOverlayPath) -> URL {
        cacheDirectory
            .appendingPathComponent("\(path.z)")
            .appendingPathComponent("\(path.x)")
            .appendingPathComponent("\(path.y).png")
    }

    /// Saves tile data to disk, creating intermediate directories as needed.
    private func saveTile(data: Data, for path: MKTileOverlayPath) {
        let filePath = tileFilePath(for: path)
        let directory = filePath.deletingLastPathComponent()
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try? data.write(to: filePath, options: .atomic)
    }
}
