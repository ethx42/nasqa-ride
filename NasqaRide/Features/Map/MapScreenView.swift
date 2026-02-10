import MapKit
import SwiftUI

struct MapScreenView: View {
    @State private var viewModel = MapScreenViewModel()
    @Environment(LocationService.self) private var locationService
    @Environment(RouteService.self) private var routeService
    @Environment(SearchService.self) private var searchService
    @Environment(VoiceNavigationService.self) private var voiceService
    @Environment(TileCacheService.self) private var tileCacheService
    @Environment(RideRecordingService.self) private var rideRecordingService
    @Environment(ScreenLockService.self) private var screenLockService
    @Environment(ThemeManager.self) private var themeManager

    var body: some View {
        ZStack {
            mapLayer
            controlsLayer
            navigationOverlays
        }
        .sheet(isPresented: $viewModel.showingSearch) {
            searchSheet
        }
        .sheet(isPresented: $viewModel.showingTileDownload) {
            TileDownloadView(onDismiss: { viewModel.showingTileDownload = false })
        }
        .onMapCameraChange { _ in
            handleCameraChange()
        }
        .onAppear {
            viewModel.loadDefaultMapStyle()
            locationService.startTracking()
        }
        .onChange(of: locationService.currentLocation) { _, newLocation in
            handleLocationUpdate(newLocation)
        }
        .onChange(of: routeService.currentStepIndex) { oldIndex, newIndex in
            handleStepChange(from: oldIndex, to: newIndex)
        }
    }

    // MARK: - Map Layer

    @ViewBuilder
    private var mapLayer: some View {
        if viewModel.isOfflineMode {
            OfflineMapView(
                tileOverlay: tileCacheService.createTileOverlay(),
                routeCoordinates: routeService.currentRoute?.polyline.coordinates ?? [],
                userLocation: locationService.currentLocation?.coordinate
            )
        } else {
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
    }

    // MARK: - Controls Layer

    private var controlsLayer: some View {
        VStack {
            if viewModel.isOfflineMode {
                offlineBadge
            }

            searchButton

            Spacer()

            HStack(alignment: .bottom) {
                VStack(spacing: 12) {
                    // Hide recording button and map style during active navigation
                    if !isNavigatingOrRerouting {
                        RideRecordingButton(
                            isRecording: rideRecordingService.isRecording,
                            elapsedTime: rideRecordingService.elapsedTime,
                            onToggle: { toggleRecording() }
                        )
                        mapStylePicker
                    }
                }

                Spacer()

                VStack(spacing: 12) {
                    if tileCacheService.cacheSize > 0 {
                        offlineToggleButton
                    }

                    if !viewModel.isFollowingUser {
                        recenterButton
                    }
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
        .background(NasqaColors.hudBackground(isHighContrast: themeManager.isHighContrastEnabled), in: RoundedRectangle(cornerRadius: 12))
    }

    // MARK: - Recenter Button

    private var recenterButton: some View {
        GloveButton(action: { viewModel.recenterOnUser() }) {
            Image(systemName: "location.fill")
                .font(.title2)
        }
    }

    // MARK: - Offline Mode Controls

    private var offlineBadge: some View {
        Text("Offline Mode")
            .font(.caption)
            .fontWeight(.bold)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(.yellow, in: Capsule())
            .foregroundStyle(.black)
            .padding(.top, NasqaTheme.screenEdgeMargin)
    }

    private var offlineToggleButton: some View {
        GloveButton(action: { viewModel.isOfflineMode.toggle() }) {
            Image(systemName: viewModel.isOfflineMode ? "network" : "arrow.down.circle.fill")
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

    // MARK: - Recording

    private func toggleRecording() {
        if rideRecordingService.isRecording {
            // Stop recording
            _ = rideRecordingService.stopRecording()
            // Only stop recording mode if NOT currently navigating
            if isIdle || isPreviewing {
                locationService.stopRecordingMode()
            }
        } else {
            // Start recording
            rideRecordingService.startRecording()
            // Only start recording mode if NOT already in navigation mode
            // (navigation mode is higher accuracy, takes priority)
            if !isNavigatingOrRerouting {
                locationService.startRecordingMode()
            }
        }
    }

    // MARK: - Navigation Loop

    /// Called on every location update. Drives the navigation loop when active.
    private func handleLocationUpdate(_ newLocation: CLLocation?) {
        // Forward speed to ScreenLockService for auto-lock/unlock
        screenLockService.handleSpeedUpdate(speedMps: newLocation?.speed ?? 0)

        // Breadcrumb recording (always, when recording is active)
        if let location = newLocation, rideRecordingService.isRecording {
            rideRecordingService.addBreadcrumb(from: location)
        }

        // Navigation loop (only when navigating)
        guard let location = newLocation, isNavigatingOrRerouting else { return }

        Task { @MainActor in
            await routeService.handleLocationUpdate(currentLocation: location)

            // Generate and speak voice prompt based on current progress
            if let prompt = voiceService.voicePromptForStep(
                instruction: routeService.nextInstruction,
                distanceToManeuver: routeService.distanceToNextManeuver,
                currentSpeed: location.speed
            ) {
                voiceService.speak(prompt)
            }

            // Check if arrived
            if case .arrived = routeService.navigationState {
                voiceService.speak("You have arrived at your destination.")
                locationService.stopNavigationMode()
                // If still recording, switch to recording mode (lower accuracy than navigation)
                if rideRecordingService.isRecording {
                    locationService.startRecordingMode()
                }
            }
        }
    }

    /// Called when the current step index changes. Resets voice prompt state for the new step.
    private func handleStepChange(from oldIndex: Int, to newIndex: Int) {
        guard oldIndex != newIndex else { return }
        voiceService.resetPromptState()
    }

    // MARK: - Navigation Overlays (with state transitions)

    private var navigationOverlays: some View {
        VStack {
            Spacer()

            if isPreviewing {
                RoutePreviewView(
                    onStartNavigation: {
                        routeService.startNavigation()
                        locationService.startNavigationMode()
                        let firstInstruction = routeService.nextInstruction
                        if !firstInstruction.isEmpty {
                            voiceService.speak("Navigation started. \(firstInstruction)")
                        } else {
                            voiceService.speak("Navigation started.")
                        }
                    },
                    onCancel: {
                        routeService.cancelNavigation()
                        viewModel.destinationCoordinate = nil
                    },
                    onDownloadMaps: {
                        viewModel.showingTileDownload = true
                    }
                )
            }

            if isNavigatingOrRerouting {
                NavigationHUDView(
                    cancelAction: {
                        locationService.stopNavigationMode()
                        // If still recording, switch to recording mode
                        if rideRecordingService.isRecording {
                            locationService.startRecordingMode()
                        }
                        voiceService.stopSpeaking()
                        routeService.cancelNavigation()
                        viewModel.destinationCoordinate = nil
                    }
                )
            }
        }
    }
}
