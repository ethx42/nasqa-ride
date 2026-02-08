import SwiftUI

/// Tile download progress UI for offline map caching.
/// Shows download status, progress bar, cache size, and action buttons.
struct TileDownloadView: View {
    @Environment(TileCacheService.self) private var tileCacheService
    @Environment(RouteService.self) private var routeService
    let onDismiss: () -> Void

    var body: some View {
        VStack(spacing: NasqaTheme.minimumInterElementSpacing) {
            // Header with dismiss
            HStack {
                Text("Download Offline Maps")
                    .font(.title2.bold())
                Spacer()
                Button(action: onDismiss) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title2)
                        .foregroundStyle(.secondary)
                }
                .frame(minWidth: NasqaTheme.minimumTouchTarget,
                       minHeight: NasqaTheme.minimumTouchTarget)
            }

            Divider()

            if tileCacheService.isDownloading {
                downloadingContent
            } else {
                readyContent
            }

            Divider()

            // Cache info
            cacheInfoContent
        }
        .padding(NasqaTheme.screenEdgeMargin)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: NasqaTheme.primaryButtonCornerRadius))
        .padding(NasqaTheme.screenEdgeMargin)
    }

    // MARK: - Subviews

    private var downloadingContent: some View {
        VStack(spacing: 12) {
            ProgressView(value: tileCacheService.downloadProgress)
                .progressViewStyle(.linear)

            Text("\(Int(tileCacheService.downloadProgress * 100))%")
                .font(.headline.monospacedDigit())

            Text("\(tileCacheService.tilesDownloaded) / \(tileCacheService.totalTilesToDownload) tiles")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            GloveButton(action: {
                tileCacheService.cancelDownload()
            }) {
                Text("Cancel")
                    .font(.headline)
                    .foregroundStyle(.red)
                    .frame(maxWidth: .infinity)
            }
        }
    }

    private var readyContent: some View {
        VStack(spacing: 12) {
            if let route = routeService.currentRoute {
                Text("Download tiles for your route (\(formattedDistance(route.distance)))")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            } else {
                Text("No active route. Start navigation first.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            if tileCacheService.downloadError != nil {
                Text("Download failed. Try again.")
                    .font(.caption)
                    .foregroundStyle(.red)
            }

            GloveButton(action: {
                if let route = routeService.currentRoute {
                    let coords = route.polyline.coordinates
                    tileCacheService.downloadTilesForRoute(coordinates: coords)
                }
            }) {
                Text("Download")
                    .font(.headline)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
            }
            .disabled(routeService.currentRoute == nil)
        }
    }

    private var cacheInfoContent: some View {
        HStack {
            Text("Cache: \(formattedSize(tileCacheService.cacheSize))")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            Spacer()

            Button(action: {
                try? tileCacheService.clearCache()
            }) {
                Text("Clear Cache")
                    .font(.subheadline)
                    .foregroundStyle(.red)
            }
            .frame(minHeight: NasqaTheme.minimumTouchTarget)
        }
    }

    // MARK: - Formatters

    private func formattedDistance(_ meters: Double) -> String {
        if meters >= 1000 {
            return String(format: "%.1f km", meters / 1000)
        }
        return "\(Int(meters)) m"
    }

    private func formattedSize(_ bytes: Int64) -> String {
        let mb = Double(bytes) / (1024 * 1024)
        if mb < 1 {
            let kb = Double(bytes) / 1024
            return String(format: "%.0f KB", kb)
        }
        return String(format: "%.1f MB", mb)
    }
}
