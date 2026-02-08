import SwiftUI

struct SettingsView: View {
    @State private var viewModel = SettingsViewModel()
    @AppStorage("defaultMapStyle") private var defaultMapStyle = "standard"
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = true

    var body: some View {
        NavigationStack {
            List {
                Section("Map") {
                    Picker("Default Map Style", selection: $defaultMapStyle) {
                        Text("Standard").tag("standard")
                        Text("Satellite").tag("satellite")
                        Text("Hybrid").tag("hybrid")
                    }
                }

                Section("Safety") {
                    Link(destination: URL(string: "https://support.apple.com/en-us/102175")!) {
                        Label("Vibration Warning", systemImage: "exclamationmark.triangle")
                    }
                }

                Section("About") {
                    LabeledContent("Version", value: viewModel.appVersion)
                    LabeledContent("Build", value: viewModel.buildNumber)

                    Button("Show Onboarding Again") {
                        hasCompletedOnboarding = false
                    }
                }
            }
            .navigationTitle("Settings")
        }
    }
}
