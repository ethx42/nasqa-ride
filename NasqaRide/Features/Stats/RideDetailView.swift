import MapKit
import SwiftUI

struct RideDetailView: View {
    let ride: RecordedRide

    var body: some View {
        if ride.coordinates.isEmpty {
            ContentUnavailableView(
                "No GPS Data",
                systemImage: "location.slash",
                description: Text("This ride has no recorded GPS points.")
            )
            .navigationTitle(ride.name)
            .navigationBarTitleDisplayMode(.inline)
        } else {
            ScrollView {
                VStack(spacing: 0) {
                    rideMap
                    statsCard
                }
            }
            .navigationTitle(ride.name)
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    // MARK: - Map

    private var rideMap: some View {
        Map {
            MapPolyline(coordinates: ride.coordinates)
                .stroke(.orange, lineWidth: 4)
        }
        .frame(height: UIScreen.main.bounds.height * 0.6)
        .allowsHitTesting(false)
    }

    // MARK: - Stats Card

    private var statsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Ride Details")
                .font(.headline)

            LabeledContent("Date") {
                Text(ride.startDate.formatted(date: .complete, time: .shortened))
            }

            LabeledContent("Distance") {
                Text(formatDistance(ride.totalDistance))
            }

            LabeledContent("Duration") {
                Text(formatDuration(ride.duration))
            }

            LabeledContent("Average Speed") {
                Text(formatSpeed(ride.averageSpeed))
            }

            LabeledContent("Points Recorded") {
                Text("\(ride.points.count)")
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
        .padding()
    }

    // MARK: - Format Helpers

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
