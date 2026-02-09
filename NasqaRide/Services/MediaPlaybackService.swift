import Foundation
import MediaPlayer
import UIKit

/// Wraps MPMusicPlayerController.systemMusicPlayer with reactive @Observable state.
/// Provides play/pause, skip forward/backward, and now-playing metadata.
///
/// Note: This service only controls Apple Music. For other media apps (Spotify, YouTube Music),
/// users should use Control Center or Siri.
///
/// Important: Does NOT create or activate any AVAudioSession. The systemMusicPlayer handles
/// its own audio session. The app already uses usesApplicationAudioSession = false for voice
/// navigation, and the system manages audio ducking automatically.
@Observable
@MainActor
class MediaPlaybackService {
    // MARK: - Published State

    var trackTitle: String = "No Music Playing"
    var artistName: String = ""
    var artworkImage: UIImage?
    var isPlaying: Bool = false

    // MARK: - Private

    private let player = MPMusicPlayerController.systemMusicPlayer

    // MARK: - Initialization

    init() {
        NotificationCenter.default.addObserver(
            forName: .MPMusicPlayerControllerNowPlayingItemDidChange,
            object: player,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.updateNowPlaying()
            }
        }

        NotificationCenter.default.addObserver(
            forName: .MPMusicPlayerControllerPlaybackStateDidChange,
            object: player,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.updatePlaybackState()
            }
        }

        player.beginGeneratingPlaybackNotifications()
        updateNowPlaying()
        updatePlaybackState()
    }

    deinit {
        player.endGeneratingPlaybackNotifications()
    }

    // MARK: - Controls

    /// Toggles between play and pause based on current playback state.
    func togglePlayPause() {
        if player.playbackState == .playing {
            player.pause()
        } else {
            player.play()
        }
    }

    /// Skips to the next item in the playback queue.
    func skipToNext() {
        player.skipToNextItem()
    }

    /// Skips to the previous item in the playback queue.
    func skipToPrevious() {
        player.skipToPreviousItem()
    }

    // MARK: - Private State Updates

    private func updateNowPlaying() {
        guard let item = player.nowPlayingItem else {
            trackTitle = "No Music Playing"
            artistName = ""
            artworkImage = nil
            return
        }

        trackTitle = item.title ?? "Unknown"
        artistName = item.artist ?? "Unknown Artist"
        artworkImage = item.artwork?.image(at: CGSize(width: 200, height: 200))
    }

    private func updatePlaybackState() {
        isPlaying = player.playbackState == .playing
    }
}
