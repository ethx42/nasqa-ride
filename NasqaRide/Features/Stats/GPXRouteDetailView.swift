import MapKit
import SwiftUI

struct GPXRouteDetailView: View {
    let route: ImportedGPXRoute

    var body: some View {
        if route.clCoordinates.isEmpty {
            ContentUnavailableView(
                "No GPS Data",
                systemImage: "location.slash",
                description: Text("This GPX route has no track points.")
            )
            .navigationTitle(route.name)
            .navigationBarTitleDisplayMode(.inline)
        } else {
            ScrollView {
                VStack(spacing: 0) {
                    routeMap
                    infoCard
                }
            }
            .navigationTitle(route.name)
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    // MARK: - Map

    private var routeMap: some View {
        Map {
            MapPolyline(coordinates: route.clCoordinates)
                .stroke(.purple, lineWidth: 4)
        }
        .frame(height: UIScreen.main.bounds.height * 0.7)
        .allowsHitTesting(false)
    }

    // MARK: - Info Card

    private var infoCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Route Info")
                .font(.headline)

            LabeledContent("Name") {
                Text(route.name)
            }

            LabeledContent("File") {
                Text(route.fileName)
            }

            LabeledContent("Imported") {
                Text(route.importDate.formatted(date: .complete, time: .shortened))
            }

            LabeledContent("Points") {
                Text("\(route.coordinates.count)")
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
        .padding()
    }
}
