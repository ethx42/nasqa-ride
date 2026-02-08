import SwiftUI
import MapKit

struct MapScreenView: View {
    @State private var viewModel = MapScreenViewModel()
    @Environment(LocationService.self) private var locationService

    var body: some View {
        ZStack {
            mapLayer
            controlsLayer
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

    // MARK: - Helpers

    private func handleCameraChange() {
        // MapCameraPosition.followsUserLocation is true when the map is
        // tracking the user's position. When the user manually pans or zooms,
        // the system sets this to false. We use it to show/hide the recenter button.
        viewModel.isFollowingUser = viewModel.cameraPosition.followsUserLocation
    }
}
