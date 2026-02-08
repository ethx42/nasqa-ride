import MapKit
import CoreLocation

/// Manages offline map tile downloading, caching, and cache size tracking.
/// Calculates the tile coordinates for a route corridor and downloads them from Stadia Maps.
@Observable
@MainActor
class TileCacheService {

    // MARK: - Download State

    var isDownloading: Bool = false
    var downloadProgress: Double = 0.0
    var totalTilesToDownload: Int = 0
    var tilesDownloaded: Int = 0
    var downloadError: Error?
    var cacheSize: Int64 = 0

    // MARK: - Configuration

    /// Stadia Maps API key. Read from UserDefaults on init, or empty string if not set.
    var apiKey: String = ""

    // MARK: - Private

    private var downloadTask: Task<Void, Never>?
    private let cacheDirectory: URL

    init() {
        cacheDirectory = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first!
            .appendingPathComponent("MapTiles")
        apiKey = UserDefaults.standard.string(forKey: "stadiaAPIKey") ?? ""
        cacheSize = calculateCacheSize()
    }

    // MARK: - Tile URL Template

    /// The Stadia Maps outdoors tile URL template.
    private var tileURLTemplate: String {
        "https://tiles.stadiamaps.com/tiles/outdoors/{z}/{x}/{y}.png?api_key=\(apiKey)"
    }

    // MARK: - Download

    /// Downloads map tiles for a corridor around the given route coordinates.
    /// - Parameters:
    ///   - coordinates: The route polyline coordinates.
    ///   - zoomLevels: The zoom level range to download (default 10...15).
    func downloadTilesForRoute(
        coordinates: [CLLocationCoordinate2D],
        zoomLevels: ClosedRange<Int> = 10...15
    ) {
        guard !coordinates.isEmpty else { return }

        downloadTask?.cancel()

        downloadTask = Task {
            isDownloading = true
            downloadProgress = 0.0
            tilesDownloaded = 0
            downloadError = nil

            // Calculate tile set for the route corridor
            let tileSet = calculateTileSet(for: coordinates, zoomLevels: zoomLevels)
            totalTilesToDownload = tileSet.count

            guard totalTilesToDownload > 0 else {
                isDownloading = false
                return
            }

            let overlay = createTileOverlay()

            for tile in tileSet {
                if Task.isCancelled { break }

                let path = MKTileOverlayPath(x: tile.x, y: tile.y, z: tile.z, contentScaleFactor: 1.0)

                await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
                    overlay.loadTile(at: path) { _, _ in
                        continuation.resume()
                    }
                }

                tilesDownloaded += 1
                downloadProgress = Double(tilesDownloaded) / Double(totalTilesToDownload)
            }

            cacheSize = calculateCacheSize()
            isDownloading = false
        }
    }

    /// Cancels the current tile download and resets progress.
    func cancelDownload() {
        downloadTask?.cancel()
        downloadTask = nil
        isDownloading = false
        downloadProgress = 0.0
        tilesDownloaded = 0
        totalTilesToDownload = 0
    }

    /// Removes all cached tiles from disk.
    func clearCache() throws {
        if FileManager.default.fileExists(atPath: cacheDirectory.path) {
            try FileManager.default.removeItem(at: cacheDirectory)
        }
        cacheSize = 0
    }

    /// Calculates the total size of cached tiles on disk.
    func calculateCacheSize() -> Int64 {
        guard FileManager.default.fileExists(atPath: cacheDirectory.path) else { return 0 }
        let enumerator = FileManager.default.enumerator(at: cacheDirectory, includingPropertiesForKeys: [.fileSizeKey])
        var totalSize: Int64 = 0
        while let fileURL = enumerator?.nextObject() as? URL {
            if let size = try? fileURL.resourceValues(forKeys: [.fileSizeKey]).fileSize {
                totalSize += Int64(size)
            }
        }
        return totalSize
    }

    /// Creates a CachedTileOverlay configured with the Stadia Maps URL template and cache directory.
    func createTileOverlay() -> CachedTileOverlay {
        CachedTileOverlay(
            urlTemplate: tileURLTemplate,
            cacheDirectory: cacheDirectory
        )
    }

    // MARK: - Tile Calculation

    /// Represents a single tile coordinate (x, y, z).
    private struct TileCoordinate: Hashable {
        let x: Int
        let y: Int
        let z: Int
    }

    /// Calculates the set of tiles covering the route corridor at the given zoom levels.
    /// Expands by 1 tile in each direction for a buffer zone.
    private func calculateTileSet(
        for coordinates: [CLLocationCoordinate2D],
        zoomLevels: ClosedRange<Int>
    ) -> Set<TileCoordinate> {
        var tiles = Set<TileCoordinate>()

        for zoom in zoomLevels {
            let n = pow(2.0, Double(zoom))

            for coord in coordinates {
                let x = Int(floor((coord.longitude + 180.0) / 360.0 * n))
                let latRad = coord.latitude * .pi / 180.0
                let y = Int(floor((1.0 - log(tan(latRad) + 1.0 / cos(latRad)) / .pi) / 2.0 * n))

                // Add tile and 1-tile buffer in each direction
                for dx in -1...1 {
                    for dy in -1...1 {
                        let tileX = max(0, min(Int(n) - 1, x + dx))
                        let tileY = max(0, min(Int(n) - 1, y + dy))
                        tiles.insert(TileCoordinate(x: tileX, y: tileY, z: zoom))
                    }
                }
            }
        }

        return tiles
    }
}
