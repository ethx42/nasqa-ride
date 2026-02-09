import CoreLocation
import Foundation

/// Manages ride recording lifecycle: start, stop, breadcrumb collection,
/// periodic disk flush, crash recovery, and ride CRUD operations.
@Observable
@MainActor
class RideRecordingService {
    // MARK: - Published State

    var isRecording: Bool = false
    var currentRecording: ActiveRecording?
    var recordedRides: [RecordedRide] = []
    var elapsedTime: TimeInterval = 0

    // MARK: - Private

    private var flushTimer: Timer?
    private var elapsedTimer: Timer?

    // MARK: - Internal Types

    struct ActiveRecording: Codable {
        let startDate: Date
        var points: [BreadcrumbPoint]
    }

    // MARK: - File Paths

    private var documentsDirectory: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
    }

    private var activeRecordingURL: URL {
        documentsDirectory.appendingPathComponent("current_recording.json")
    }

    private var ridesDirectoryURL: URL {
        documentsDirectory.appendingPathComponent("rides")
    }

    // MARK: - Initialization

    init() {
        ensureRidesDirectoryExists()
    }

    // MARK: - Recording Lifecycle

    /// Starts a new ride recording. Creates an ActiveRecording, starts the 60-second
    /// flush timer, and starts the 1-second elapsed time timer.
    func startRecording() {
        currentRecording = ActiveRecording(startDate: Date(), points: [])
        isRecording = true
        elapsedTime = 0

        // Note: Initial flush happens after first breadcrumb is collected (see addBreadcrumb)
        // This ensures we don't save empty recordings

        // Flush breadcrumbs to disk every 60 seconds for crash recovery
        flushTimer = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.flushToDisk()
            }
        }

        // Update elapsed time every second for UI display
        elapsedTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self, let recording = self.currentRecording else { return }
                self.elapsedTime = Date().timeIntervalSince(recording.startDate)
            }
        }
    }

    /// Stops the current recording and returns the completed RecordedRide.
    /// Saves the ride to disk, cleans up the active recording file, and resets state.
    func stopRecording() -> RecordedRide? {
        flushTimer?.invalidate()
        flushTimer = nil
        elapsedTimer?.invalidate()
        elapsedTimer = nil

        guard let recording = currentRecording else {
            isRecording = false
            return nil
        }

        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d, yyyy HH:mm"
        let name = "Ride \(formatter.string(from: recording.startDate))"

        let ride = RecordedRide(
            id: UUID(),
            name: name,
            startDate: recording.startDate,
            endDate: Date(),
            points: recording.points
        )

        saveRide(ride)
        recordedRides.insert(ride, at: 0)

        // Clean up active recording
        try? FileManager.default.removeItem(at: activeRecordingURL)
        currentRecording = nil
        isRecording = false
        elapsedTime = 0

        return ride
    }

    // MARK: - Breadcrumb Collection

    /// Adds a breadcrumb point from a CLLocation update.
    /// Accepts points with accuracy up to 100m, marking poor accuracy with flag.
    /// Very poor readings (> 100m) are still rejected.
    func addBreadcrumb(from location: CLLocation) {
        guard isRecording, currentRecording != nil else { return }
        // Relaxed threshold: accept up to 100m accuracy
        // This allows indoor/urban canyon recordings while still rejecting very poor GPS
        guard location.horizontalAccuracy <= 100, location.horizontalAccuracy >= 0 else { return }

        let point = BreadcrumbPoint(from: location)
        currentRecording?.points.append(point)

        let pointCount = currentRecording?.points.count ?? 0
        print("[RideRecording] Added breadcrumb #\(pointCount) - accuracy: \(location.horizontalAccuracy)m")

        // Flush immediately on first point for crash recovery
        if pointCount == 1 {
            flushToDisk()
        }
    }

    // MARK: - Disk Persistence

    /// Flushes the current active recording to disk with atomic write.
    /// Called every 60 seconds by the flush timer for crash recovery.
    func flushToDisk() {
        guard let recording = currentRecording else { return }

        do {
            let data = try JSONEncoder().encode(recording)
            try data.write(to: activeRecordingURL, options: .atomic)
        } catch {
            print("[RideRecordingService] Flush to disk failed: \(error)")
        }
    }

    /// Loads all saved rides from the rides/ directory, sorted by startDate descending.
    func loadRides() {
        let fileManager = FileManager.default
        guard let files = try? fileManager.contentsOfDirectory(
            at: ridesDirectoryURL,
            includingPropertiesForKeys: nil
        ) else { return }

        let decoder = JSONDecoder()
        var rides: [RecordedRide] = []

        for file in files where file.pathExtension == "json" {
            if let data = try? Data(contentsOf: file),
               let ride = try? decoder.decode(RecordedRide.self, from: data)
            {
                rides.append(ride)
            }
        }

        recordedRides = rides.sorted { $0.startDate > $1.startDate }
    }

    /// Deletes a ride from disk and removes it from the in-memory array.
    func deleteRide(_ ride: RecordedRide) {
        let fileURL = ridesDirectoryURL.appendingPathComponent("\(ride.id.uuidString).json")
        try? FileManager.default.removeItem(at: fileURL)
        recordedRides.removeAll { $0.id == ride.id }
    }

    /// Recovers an interrupted recording from current_recording.json.
    /// Called on app launch to salvage rides interrupted by crashes or force-quits.
    func recoverInterruptedRecording() -> RecordedRide? {
        let fileManager = FileManager.default
        guard fileManager.fileExists(atPath: activeRecordingURL.path) else { return nil }

        do {
            let data = try Data(contentsOf: activeRecordingURL)
            let recording = try JSONDecoder().decode(ActiveRecording.self, from: data)

            let formatter = DateFormatter()
            formatter.dateFormat = "MMM d, yyyy HH:mm"
            let name = "Recovered Ride \(formatter.string(from: recording.startDate))"

            let endDate = recording.points.last?.timestamp ?? recording.startDate

            let ride = RecordedRide(
                id: UUID(),
                name: name,
                startDate: recording.startDate,
                endDate: endDate,
                points: recording.points
            )

            saveRide(ride)
            try? fileManager.removeItem(at: activeRecordingURL)

            return ride
        } catch {
            print("[RideRecordingService] Recovery failed: \(error)")
            try? fileManager.removeItem(at: activeRecordingURL)
            return nil
        }
    }

    // MARK: - Private Helpers

    private func ensureRidesDirectoryExists() {
        try? FileManager.default.createDirectory(
            at: ridesDirectoryURL,
            withIntermediateDirectories: true
        )
    }

    private func saveRide(_ ride: RecordedRide) {
        do {
            let data = try JSONEncoder().encode(ride)
            let fileURL = ridesDirectoryURL.appendingPathComponent("\(ride.id.uuidString).json")
            try data.write(to: fileURL, options: .atomic)
        } catch {
            print("[RideRecordingService] Save ride failed: \(error)")
        }
    }
}
