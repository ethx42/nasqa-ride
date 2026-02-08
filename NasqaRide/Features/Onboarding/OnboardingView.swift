import SwiftUI

struct OnboardingView: View {
    let onComplete: () -> Void
    @Environment(LocationService.self) private var locationService
    @State private var viewModel = OnboardingViewModel()

    var body: some View {
        TabView(selection: $viewModel.currentStep) {
            // Step 0: Welcome
            welcomeStep.tag(0)

            // Step 1: Vibration Warning
            vibrationWarningStep.tag(1)

            // Step 2: Location Permission
            locationPermissionStep.tag(2)
        }
        .tabViewStyle(.page(indexDisplayMode: .always))
        .indexViewStyle(.page(backgroundDisplayMode: .always))
    }

    // MARK: - Step 0: Welcome

    private var welcomeStep: some View {
        VStack(spacing: 32) {
            Spacer()

            Image(systemName: "motorcycle")
                .font(.system(size: 80))
                .foregroundStyle(Color.accentColor)

            Text("Welcome to Nasqa Ride")
                .font(.largeTitle.bold())
                .multilineTextAlignment(.center)

            Text("Your glove-friendly motorcycle companion")
                .font(.title3)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            GloveButton(action: { viewModel.advanceTo(1) }) {
                Text("Get Started")
                    .font(.headline)
            }

            Spacer()
        }
        .padding(32)
    }

    // MARK: - Step 1: Vibration Warning

    private var vibrationWarningStep: some View {
        VStack(spacing: 24) {
            Spacer()

            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 60))
                .foregroundStyle(.orange)

            Text("Vibration Warning")
                .font(.title.bold())

            Text("Mounting your iPhone on motorcycle handlebars can damage the camera's optical image stabilization system due to engine vibrations.")
                .multilineTextAlignment(.center)

            Text("Apple recommends using a vibration-dampening mount.")
                .font(.callout)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            Link("Read Apple's Official Warning",
                 destination: URL(string: "https://support.apple.com/en-us/102175")!)
                .font(.callout)

            GloveButton(action: { viewModel.advanceTo(2) }) {
                Text("I Understand")
                    .font(.headline)
            }

            Spacer()
        }
        .padding(32)
    }

    // MARK: - Step 2: Location Permission

    private var locationPermissionStep: some View {
        VStack(spacing: 24) {
            Spacer()

            Image(systemName: "location.fill")
                .font(.system(size: 60))
                .foregroundStyle(.blue)

            Text("Location Access")
                .font(.title.bold())

            Text("Nasqa Ride needs your precise location to show you on the map and navigate your rides.")
                .multilineTextAlignment(.center)

            if locationService.isDenied {
                // State B: Permission denied -- show recovery path
                Text("Location access was denied. Please enable it in Settings to use Nasqa Ride.")
                    .foregroundStyle(.red)
                    .multilineTextAlignment(.center)

                GloveButton(action: openSettings) {
                    Text("Open Settings")
                        .font(.headline)
                }
            } else if locationService.isAuthorized {
                // State C: Permission already granted
                GloveButton(action: onComplete) {
                    Text("Continue to Map")
                        .font(.headline)
                }
            } else {
                // State A: Not determined -- request permission
                GloveButton(action: {
                    locationService.requestWhenInUsePermission()
                }) {
                    Text("Enable Location")
                        .font(.headline)
                }
            }

            Spacer()
        }
        .padding(32)
        .onChange(of: locationService.authorizationStatus) { _, newStatus in
            if newStatus == .authorizedWhenInUse || newStatus == .authorizedAlways {
                // Short delay then complete onboarding
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    onComplete()
                }
            }
        }
    }

    // MARK: - Helpers

    private func openSettings() {
        if let url = URL(string: UIApplication.openSettingsURLString) {
            UIApplication.shared.open(url)
        }
    }
}
