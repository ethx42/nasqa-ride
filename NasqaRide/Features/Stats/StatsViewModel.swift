import Foundation

/// State management for the Stats screen.
/// Delegates all data operations to services passed via method parameters
/// (not stored) for testability.
@Observable
@MainActor
class StatsViewModel {
    // MARK: - State

    var showingGPXImport: Bool = false
    var showingExporter: Bool = false
    var gpxExportDocument: GPXDocument?
    var selectedRideForExport: RecordedRide?
    var importErrorMessage: String?
    var showingImportError: Bool = false

    // MARK: - Data Loading

    /// Loads both recorded rides and imported GPX routes from disk.
    func loadData(rideService: RideRecordingService, gpxService: GPXService) {
        rideService.loadRides()
        gpxService.loadImportedRoutes()
    }

    // MARK: - Ride Operations

    /// Deletes a recorded ride via the service.
    func deleteRide(_ ride: RecordedRide, service: RideRecordingService) {
        service.deleteRide(ride)
    }

    /// Prepares a ride for GPX export by generating the GPX document.
    func prepareExport(ride: RecordedRide, gpxService: GPXService) {
        let gpxString = gpxService.generateGPX(from: ride)
        gpxExportDocument = GPXDocument(gpxString: gpxString)
        selectedRideForExport = ride
        showingExporter = true
    }

    // MARK: - GPX Route Operations

    /// Deletes an imported GPX route via the service.
    func deleteGPXRoute(_ route: ImportedGPXRoute, service: GPXService) {
        service.deleteImportedRoute(route)
    }

    /// Handles the result of a file importer for GPX files.
    /// For each selected URL, accesses the security-scoped resource and
    /// delegates the actual import to gpxService.importGPXFile(url:).
    func handleGPXImport(result: Result<[URL], Error>, gpxService: GPXService) {
        switch result {
        case let .success(urls):
            Task {
                for url in urls {
                    do {
                        try await gpxService.importGPXFile(url: url)
                    } catch {
                        importErrorMessage = error.localizedDescription
                        showingImportError = true
                    }
                }
            }
        case let .failure(error):
            importErrorMessage = error.localizedDescription
            showingImportError = true
        }
    }
}
