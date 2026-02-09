import SwiftUI

struct AboutView: View {
    private var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0.1.0"
    }

    private var buildNumber: String {
        Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
    }

    var body: some View {
        List {
            Section("App") {
                LabeledContent("Version", value: appVersion)
                LabeledContent("Build", value: buildNumber)
            }

            Section("Credits") {
                Text("Developed by Santiago Torres")
            }

            Section("Open Source") {
                VStack(alignment: .leading, spacing: 4) {
                    Text("SpotifyiOS SDK")
                        .font(.headline)
                    Text("Copyright (c) 2024 Spotify AB. Licensed under the Apache License 2.0.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Section("Legal") {
                Text("Copyright \u{00A9} 2026 Nasqa Ride. All rights reserved.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .navigationTitle("About")
        .navigationBarTitleDisplayMode(.inline)
    }
}
