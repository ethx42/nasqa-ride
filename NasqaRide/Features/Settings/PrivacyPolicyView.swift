import SwiftUI

struct PrivacyPolicyView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text("Privacy Policy")
                    .font(.largeTitle)
                    .fontWeight(.bold)

                Text("Last updated: February 2026")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                policySection(
                    title: "Data Collection",
                    content: """
                    Nasqa Ride collects the following data to provide core app functionality:

                    Location Data: Your GPS location is used in real-time for turn-by-turn navigation and ride recording. Location data is processed on-device and is never transmitted to external servers.

                    Ride Recordings: When you record a ride, GPS breadcrumb points (latitude, longitude, altitude, speed, timestamp) are stored locally on your device. This data is used to display ride history, statistics, and route playback.

                    Contacts: If you grant permission, Nasqa Ride accesses your contacts to enable the quick-call feature for emergency or frequent contacts. Contact data is read on-demand and never stored or transmitted.
                    """
                )

                policySection(
                    title: "Data Usage",
                    content: """
                    Your data is used exclusively to provide app features:

                    Navigation: Location data powers turn-by-turn directions, off-route detection, and map display.

                    Ride Statistics: Recorded rides are analyzed locally to compute distance, duration, average speed, and elevation gain.

                    Offline Maps: Tile data is cached locally for offline navigation. No personal data is included in tile requests.
                    """
                )

                policySection(
                    title: "Data Sharing",
                    content: """
                    Nasqa Ride does not share your personal data with any third parties. No analytics, advertising, or tracking services are integrated into the app.

                    Map tile requests are made to Stadia Maps for offline map downloads. These requests contain only geographic coordinates and zoom levels -- no personal identifiers.

                    Spotify integration communicates with Spotify's API solely for music playback control. No ride or location data is shared with Spotify.
                    """
                )

                policySection(
                    title: "Data Storage",
                    content: """
                    All personal data is stored locally on your device:

                    Ride recordings are saved as JSON files in the app's documents directory.

                    Settings and preferences are stored in UserDefaults.

                    Cached map tiles are stored in the app's cache directory.

                    Spotify authentication tokens are stored in the iOS Keychain.

                    No data is uploaded to cloud servers or remote databases. Uninstalling the app removes all locally stored data.
                    """
                )

                policySection(
                    title: "Your Rights",
                    content: """
                    You can revoke location and contacts permissions at any time in iOS Settings. The app will continue to function with reduced features.

                    You can delete all ride recordings from the Stats screen within the app.

                    You can reset all settings to defaults from the Settings screen.
                    """
                )

                policySection(
                    title: "Contact",
                    content: """
                    If you have questions about this privacy policy or your data, please contact us at:

                    feedback@nasqaride.app
                    """
                )
            }
            .padding()
        }
        .navigationTitle("Privacy Policy")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func policySection(title: String, content: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.title2)
                .fontWeight(.semibold)
            Text(content)
                .font(.body)
                .foregroundStyle(.primary)
        }
    }
}
