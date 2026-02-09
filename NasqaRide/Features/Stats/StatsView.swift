import SwiftUI
import UniformTypeIdentifiers

struct StatsView: View {
    @Environment(RideRecordingService.self) private var rideService
    @Environment(GPXService.self) private var gpxService
    @State private var viewModel = StatsViewModel()

    var body: some View {
        NavigationStack {
            List {
                ridesSection
                gpxRoutesSection
            }
            .navigationTitle("Stats")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        viewModel.showingGPXImport = true
                    } label: {
                        Image(systemName: "folder.badge.plus")
                            .font(.title2)
                            .frame(
                                minWidth: NasqaTheme.minimumTouchTarget,
                                minHeight: NasqaTheme.minimumTouchTarget
                            )
                    }
                }
            }
            .fileImporter(
                isPresented: $viewModel.showingGPXImport,
                allowedContentTypes: [.gpx],
                allowsMultipleSelection: false
            ) { result in
                viewModel.handleGPXImport(result: result, gpxService: gpxService)
            }
            .fileExporter(
                isPresented: $viewModel.showingExporter,
                document: viewModel.gpxExportDocument,
                contentType: .gpx,
                defaultFilename: exportFilename
            ) { _ in
                viewModel.gpxExportDocument = nil
                viewModel.selectedRideForExport = nil
            }
            .alert("Import Error", isPresented: $viewModel.showingImportError) {
                Button("OK", role: .cancel) {}
            } message: {
                if let message = viewModel.importErrorMessage {
                    Text(message)
                }
            }
            .onAppear {
                viewModel.loadData(rideService: rideService, gpxService: gpxService)
            }
        }
    }

    // MARK: - Sections

    private var ridesSection: some View {
        Section {
            if rideService.recordedRides.isEmpty {
                ContentUnavailableView(
                    "No Recorded Rides",
                    systemImage: "bicycle",
                    description: Text("Your recorded rides will appear here.")
                )
            } else {
                ForEach(rideService.recordedRides) { ride in
                    NavigationLink {
                        RideDetailView(ride: ride)
                    } label: {
                        rideRow(ride)
                    }
                    .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                        Button(role: .destructive) {
                            viewModel.deleteRide(ride, service: rideService)
                        } label: {
                            Label("Delete", systemImage: "trash")
                        }
                    }
                    .swipeActions(edge: .leading) {
                        Button {
                            viewModel.prepareExport(ride: ride, gpxService: gpxService)
                        } label: {
                            Label("Export GPX", systemImage: "square.and.arrow.up")
                        }
                        .tint(.blue)
                    }
                }
            }
        } header: {
            Text("Recorded Rides")
        }
    }

    private var gpxRoutesSection: some View {
        Section {
            if gpxService.importedRoutes.isEmpty {
                ContentUnavailableView(
                    "No Imported Routes",
                    systemImage: "map",
                    description: Text("Import GPX files to see routes here.")
                )
            } else {
                ForEach(gpxService.importedRoutes) { route in
                    NavigationLink {
                        GPXRouteDetailView(route: route)
                    } label: {
                        gpxRouteRow(route)
                    }
                    .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                        Button(role: .destructive) {
                            viewModel.deleteGPXRoute(route, service: gpxService)
                        } label: {
                            Label("Delete", systemImage: "trash")
                        }
                    }
                }
            }
        } header: {
            Text("Imported Routes")
        }
    }

    // MARK: - Row Views

    private func rideRow(_ ride: RecordedRide) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(ride.name)
                .font(.headline)

            Text(ride.startDate, style: .date)
                .font(.subheadline)
                .foregroundStyle(.secondary)

            HStack(spacing: 16) {
                Label(formatDistance(ride.totalDistance), systemImage: "road.lanes")
                Label(formatDuration(ride.duration), systemImage: "clock")
                Label(formatSpeed(ride.averageSpeed), systemImage: "speedometer")
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        }
        .padding(.vertical, 4)
        .frame(minHeight: NasqaTheme.minimumTouchTarget)
    }

    private func gpxRouteRow(_ route: ImportedGPXRoute) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(route.name)
                .font(.headline)

            Text(route.fileName)
                .font(.subheadline)
                .foregroundStyle(.secondary)

            HStack(spacing: 16) {
                Label(route.importDate.formatted(date: .abbreviated, time: .omitted), systemImage: "calendar")
                Label("\(route.coordinates.count) points", systemImage: "mappin.and.ellipse")
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        }
        .padding(.vertical, 4)
        .frame(minHeight: NasqaTheme.minimumTouchTarget)
    }

    // MARK: - Format Helpers

    private var exportFilename: String {
        guard let ride = viewModel.selectedRideForExport else { return "ride.gpx" }
        return ride.name.replacingOccurrences(of: " ", with: "_") + ".gpx"
    }

    private func formatDistance(_ meters: Double) -> String {
        let km = meters / 1000.0
        return String(format: "%.1f km", km)
    }

    private func formatDuration(_ seconds: TimeInterval) -> String {
        let hours = Int(seconds) / 3600
        let minutes = (Int(seconds) % 3600) / 60
        let secs = Int(seconds) % 60
        return String(format: "%02d:%02d:%02d", hours, minutes, secs)
    }

    private func formatSpeed(_ metersPerSec: Double) -> String {
        let kmh = metersPerSec * 3.6
        return String(format: "%.1f km/h", kmh)
    }
}
