import Foundation

/// ViewModel for MusicView handling UI-specific state.
///
/// Intentionally thin -- MediaPlaybackService holds the real playback state.
/// This ViewModel exists for UI-specific concerns like sheet presentation.
@Observable
@MainActor
class MusicViewModel {
    // MARK: - UI State

    /// Controls the Apple Music info sheet presentation.
    var showingAppleMusicInfo: Bool = false

    // MARK: - Actions

    /// Toggles the Apple Music info sheet.
    func toggleAppleMusicInfo() {
        showingAppleMusicInfo.toggle()
    }
}
