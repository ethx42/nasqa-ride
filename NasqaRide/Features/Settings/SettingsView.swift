import MessageUI
import SwiftUI

struct SettingsView: View {
    @State private var viewModel = SettingsViewModel()
    @Environment(ThemeManager.self) private var themeManager

    // MARK: - Navigation

    @AppStorage(SettingsKey.voiceNavigationEnabled.rawValue)
    private var voiceNavigationEnabled = SettingsDefaults.voiceNavigationEnabled

    @AppStorage(SettingsKey.voiceVolume.rawValue)
    private var voiceVolume = SettingsDefaults.voiceVolume

    @AppStorage(SettingsKey.defaultMapStyle.rawValue)
    private var defaultMapStyle = SettingsDefaults.defaultMapStyle

    // MARK: - Display & Appearance

    @AppStorage(SettingsKey.highContrastEnabled.rawValue)
    private var highContrastEnabled = SettingsDefaults.highContrastEnabled

    @AppStorage(SettingsKey.autoBrightnessDetection.rawValue)
    private var autoBrightnessDetection = SettingsDefaults.autoBrightnessDetection

    @AppStorage(SettingsKey.nightModeEnabled.rawValue)
    private var nightModeEnabled = SettingsDefaults.nightModeEnabled

    // MARK: - Screen Lock

    @AppStorage(SettingsKey.autoLockEnabled.rawValue)
    private var autoLockEnabled = SettingsDefaults.autoLockEnabled

    @AppStorage(SettingsKey.autoLockSpeedThreshold.rawValue)
    private var autoLockSpeedThreshold = SettingsDefaults.autoLockSpeedThreshold

    @AppStorage(SettingsKey.hapticFeedbackEnabled.rawValue)
    private var hapticFeedbackEnabled = SettingsDefaults.hapticFeedbackEnabled

    // MARK: - General

    @AppStorage(SettingsKey.hasCompletedOnboarding.rawValue)
    private var hasCompletedOnboarding = true

    // MARK: - Mail State

    @State private var showFeedbackMail = false

    var body: some View {
        NavigationStack {
            List {
                navigationSection
                displaySection
                screenLockSection
                safetySection
                aboutSection
                resetSection
            }
            .navigationTitle("Settings")
            .onChange(of: highContrastEnabled) { _, _ in
                themeManager.syncFromDefaults()
            }
            .onChange(of: autoBrightnessDetection) { _, _ in
                themeManager.syncFromDefaults()
            }
            .onChange(of: nightModeEnabled) { _, _ in
                themeManager.syncFromDefaults()
            }
            .confirmationDialog(
                "Reset All Settings?",
                isPresented: $viewModel.showResetConfirmation,
                titleVisibility: .visible
            ) {
                Button("Reset All", role: .destructive) {
                    viewModel.resetAllSettings()
                    themeManager.syncFromDefaults()
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This will restore all settings to their default values. This cannot be undone.")
            }
            .sheet(isPresented: $showFeedbackMail) {
                FeedbackEmailView()
            }
        }
    }

    // MARK: - Navigation Section

    private var navigationSection: some View {
        Section("Navigation") {
            Toggle("Voice Navigation", isOn: $voiceNavigationEnabled)

            if voiceNavigationEnabled {
                HStack {
                    Image(systemName: "speaker.fill")
                        .foregroundStyle(.secondary)
                    Slider(value: $voiceVolume, in: 0 ... 1, step: 0.1)
                    Image(systemName: "speaker.wave.3.fill")
                        .foregroundStyle(.secondary)
                }
            }

            Picker("Default Map Style", selection: $defaultMapStyle) {
                Text("Standard").tag("standard")
                Text("Satellite").tag("satellite")
                Text("Hybrid").tag("hybrid")
            }
        }
    }

    // MARK: - Display & Appearance Section

    private var displaySection: some View {
        Section {
            Toggle("High-Contrast Mode", isOn: $highContrastEnabled)

            Toggle(isOn: $autoBrightnessDetection) {
                VStack(alignment: .leading) {
                    Text("Auto Brightness Detection")
                    Text("Auto-enable high contrast in bright conditions")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Toggle(isOn: $nightModeEnabled) {
                VStack(alignment: .leading) {
                    Text("Night Mode")
                    Text("Red-tinted display for night riding")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        } header: {
            Text("Display & Appearance")
        }
    }

    // MARK: - Screen Lock Section

    private var screenLockSection: some View {
        Section("Screen Lock") {
            Toggle("Auto-Lock", isOn: $autoLockEnabled)

            if autoLockEnabled {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Speed Threshold")
                        Spacer()
                        Text("\(Int(autoLockSpeedThreshold)) km/h")
                            .foregroundStyle(.secondary)
                    }
                    Slider(value: $autoLockSpeedThreshold, in: 0 ... 120, step: 5)
                }
            }

            Toggle("Haptic Feedback", isOn: $hapticFeedbackEnabled)
        }
    }

    // MARK: - Safety Section

    private var safetySection: some View {
        Section("Safety") {
            Link(destination: URL(string: "https://support.apple.com/en-us/102175")!) {
                Label("Vibration Warning", systemImage: "exclamationmark.triangle")
            }
        }
    }

    // MARK: - About Section

    private var aboutSection: some View {
        Section("About") {
            NavigationLink {
                AboutView()
            } label: {
                Label("About Nasqa Ride", systemImage: "info.circle")
            }

            NavigationLink {
                PrivacyPolicyView()
            } label: {
                Label("Privacy Policy", systemImage: "hand.raised")
            }

            Button {
                if MFMailComposeViewController.canSendMail() {
                    showFeedbackMail = true
                } else {
                    openMailtoFallback()
                }
            } label: {
                Label("Send Feedback", systemImage: "envelope")
            }
        }
    }

    // MARK: - Reset Section

    private var resetSection: some View {
        Section("Reset") {
            Button(role: .destructive) {
                viewModel.showResetConfirmation = true
            } label: {
                Label("Reset All Settings", systemImage: "arrow.counterclockwise")
            }

            Button("Show Onboarding Again") {
                hasCompletedOnboarding = false
            }
        }
    }

    // MARK: - Helpers

    private func openMailtoFallback() {
        let version = viewModel.appVersion
        let build = viewModel.buildNumber
        let iosVersion = UIDevice.current.systemVersion
        let device = UIDevice.current.model

        let subject = "Nasqa Ride Feedback v\(version)"
            .addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        let body = """
        \n\n---\nApp: Nasqa Ride v\(version) (\(build))\niOS: \(iosVersion)\nDevice: \(device)
        """.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""

        if let url = URL(string: "mailto:feedback@nasqaride.app?subject=\(subject)&body=\(body)") {
            UIApplication.shared.open(url)
        }
    }
}
