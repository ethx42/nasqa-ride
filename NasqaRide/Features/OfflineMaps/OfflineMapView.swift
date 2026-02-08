import SwiftUI
import MapKit

/// A UIViewRepresentable wrapper around MKMapView for offline tile display.
/// Required because SwiftUI's native Map does not support MKTileOverlay.
struct OfflineMapView: UIViewRepresentable {
    let tileOverlay: MKTileOverlay
    let routeCoordinates: [CLLocationCoordinate2D]
    let userLocation: CLLocationCoordinate2D?

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> MKMapView {
        let mapView = MKMapView()
        mapView.delegate = context.coordinator
        mapView.showsUserLocation = true

        // Add tile overlay above labels so cached tiles replace the base map
        mapView.addOverlay(tileOverlay, level: .aboveLabels)

        // Add route polyline if coordinates exist
        if !routeCoordinates.isEmpty {
            let polyline = MKPolyline(coordinates: routeCoordinates, count: routeCoordinates.count)
            mapView.addOverlay(polyline, level: .aboveRoads)
            context.coordinator.currentPolyline = polyline

            // Zoom to fit route
            mapView.setVisibleMapRect(
                polyline.boundingMapRect,
                edgePadding: UIEdgeInsets(top: 60, left: 40, bottom: 60, right: 40),
                animated: false
            )
        }

        return mapView
    }

    func updateUIView(_ mapView: MKMapView, context: Context) {
        // Update route polyline if coordinates changed
        let newCount = routeCoordinates.count
        let oldCount = context.coordinator.currentPolyline?.pointCount ?? 0

        if newCount != oldCount {
            // Remove old polyline
            if let oldPolyline = context.coordinator.currentPolyline {
                mapView.removeOverlay(oldPolyline)
            }

            // Add new polyline
            if !routeCoordinates.isEmpty {
                let polyline = MKPolyline(coordinates: routeCoordinates, count: newCount)
                mapView.addOverlay(polyline, level: .aboveRoads)
                context.coordinator.currentPolyline = polyline
            } else {
                context.coordinator.currentPolyline = nil
            }
        }
    }

    // MARK: - Coordinator

    class Coordinator: NSObject, MKMapViewDelegate {
        var currentPolyline: MKPolyline?

        func mapView(_ mapView: MKMapView, rendererFor overlay: MKOverlay) -> MKOverlayRenderer {
            if let tileOverlay = overlay as? MKTileOverlay {
                return MKTileOverlayRenderer(overlay: tileOverlay)
            }

            if let polyline = overlay as? MKPolyline {
                let renderer = MKPolylineRenderer(polyline: polyline)
                renderer.strokeColor = .systemBlue
                renderer.lineWidth = 6
                return renderer
            }

            return MKOverlayRenderer(overlay: overlay)
        }
    }
}
