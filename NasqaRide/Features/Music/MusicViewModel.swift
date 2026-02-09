import Foundation

/// ViewModel for MusicView handling UI-specific state.
///
/// Intentionally thin -- MediaPlaybackService holds the real playback state.
/// This ViewModel exists for UI-specific concerns like sheet presentation.
@Observable
@MainActor
class MusicViewModel {
    // MARK: - UI State

    /// Controls the music info sheet presentation.
    var showingMusicInfo: Bool = false

    // MARK: - Actions

    /// Toggles the music info sheet.
    func toggleMusicInfo() {
        showingMusicInfo.toggle()
    }
}
