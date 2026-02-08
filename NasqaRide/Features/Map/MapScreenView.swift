import SwiftUI
import MapKit

struct MapScreenView: View {
    @State private var viewModel = MapScreenViewModel()
    @Environment(LocationService.self) private var locationService
    @Environment(RouteService.self) private var routeService
    @Environment(SearchService.self) private var searchService

    var body: some View {
        ZStack {
            mapLayer
            controlsLayer
            navigationOverlays
        }
        .sheet(isPresented: $viewModel.showingSearch) {
            searchSheet
        }
        .onMapCameraChange { _ in
            handleCameraChange()
        }
        .onAppear {
            viewModel.loadDefaultMapStyle()
            locationService.startTracking()
        }
    }

    // MARK: - Map Layer

    private var mapLayer: some View {
        Map(position: $viewModel.cameraPosition) {
            UserAnnotation()

            if let route = routeService.currentRoute {
                MapPolyline(route)
                    .stroke(.blue, lineWidth: 6)
            }

            if let dest = viewModel.destinationCoordinate {
                Marker(routeService.destinationName, coordinate: dest)
                    .tint(.red)
            }
        }
        .mapStyle(viewModel.mapStyle)
        .mapControls {
            MapCompass()
            MapScaleView()
        }
    }

    // MARK: - Controls Layer

    private var controlsLayer: some View {
        VStack {
            searchButton

            Spacer()

            HStack(alignment: .bottom) {
                mapStylePicker

                Spacer()

                if !viewModel.isFollowingUser {
                    recenterButton
                }
            }
            .padding(.horizontal, NasqaTheme.screenEdgeMargin)
            .padding(.bottom, NasqaTheme.screenEdgeMargin + 16)
        }
    }

    // MARK: - Search Button

    private var searchButton: some View {
        HStack {
            Spacer()

            if isIdle {
                GloveButton(action: { viewModel.showingSearch = true }) {
                    Image(systemName: "magnifyingglass")
                        .font(.title2)
                }
                .padding(.trailing, NasqaTheme.screenEdgeMargin)
                .padding(.top, NasqaTheme.screenEdgeMargin)
            }
        }
    }

    // MARK: - Navigation Overlays

    private var navigationOverlays: some View {
        VStack {
            Spacer()

            if isPreviewing {
                RoutePreviewView(
                    onStartNavigation: {
                        routeService.startNavigation()
                    },
                    onCancel: {
                        routeService.cancelNavigation()
                        viewModel.destinationCoordinate = nil
                    }
                )
            }

            if isNavigatingOrRerouting {
                NavigationHUDView(
                    cancelAction: {
                        routeService.cancelNavigation()
                        viewModel.destinationCoordinate = nil
                    }
                )
            }
        }
    }

    // MARK: - Search Sheet

    private var searchSheet: some View {
        DestinationSearchView(
            onDestinationSelected: { mapItem in
                viewModel.showingSearch = false
                viewModel.destinationCoordinate = mapItem.placemark.coordinate
                routeService.destination = mapItem
                routeService.destinationName = mapItem.name ?? "Destination"
                Task {
                    await routeService.calculateRoute(
                        from: locationService.currentLocation?.coordinate ?? CLLocationCoordinate2D(),
                        to: mapItem
                    )
                }
            },
            onDismiss: {
                viewModel.showingSearch = false
            }
        )
    }

    // MARK: - Map Style Picker

    private var mapStylePicker: some View {
        Picker("Map Style", selection: $viewModel.selectedMapStyle) {
            ForEach(MapScreenViewModel.MapStyleOption.allCases) { style in
                Text(style.rawValue).tag(style)
            }
        }
        .pickerStyle(.segmented)
        .frame(maxWidth: 240)
        .padding(8)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
    }

    // MARK: - Recenter Button

    private var recenterButton: some View {
        GloveButton(action: { viewModel.recenterOnUser() }) {
            Image(systemName: "location.fill")
                .font(.title2)
        }
    }

    // MARK: - Navigation State Helpers

    private var isIdle: Bool {
        if case .idle = routeService.navigationState { return true }
        return false
    }

    private var isPreviewing: Bool {
        if case .previewing = routeService.navigationState { return true }
        return false
    }

    private var isNavigatingOrRerouting: Bool {
        if case .navigating = routeService.navigationState { return true }
        if case .rerouting = routeService.navigationState { return true }
        return false
    }

    // MARK: - Helpers

    private func handleCameraChange() {
        viewModel.isFollowingUser = viewModel.cameraPosition.followsUserLocation
    }
}
