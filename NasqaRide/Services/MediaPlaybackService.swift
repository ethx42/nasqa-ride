import Foundation
import MediaPlayer
import UIKit

/// Universal media playback service using MPNowPlayingInfoCenter for metadata
/// and MPMusicPlayerController.systemMusicPlayer for transport controls.
///
/// Works with ANY music app -- Spotify, YouTube Music, Apple Music, and more.
/// The systemMusicPlayer transport commands (play/pause/skip) dispatch to whatever
/// app currently owns the audio session. MPNowPlayingInfoCenter provides metadata
/// from the active audio source regardless of which app is playing.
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
    @ObservationIgnored private nonisolated(unsafe) var pollTimer: Timer?

    // MARK: - Initialization

    init() {
        // Playback state change notification (works cross-app for system player)
        NotificationCenter.default.addObserver(
            forName: .MPMusicPlayerControllerPlaybackStateDidChange,
            object: player,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.updatePlaybackState()
                self?.updateNowPlaying()
            }
        }

        // Poll now-playing info every 2 seconds for cross-app metadata.
        // MPNowPlayingInfoCenter does not post notifications to other apps,
        // so polling is required to pick up metadata from Spotify, YouTube Music, etc.
        pollTimer = Timer.scheduledTimer(withTimeInterval: 2.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.updateNowPlaying()
                self?.updatePlaybackState()
            }
        }

        player.beginGeneratingPlaybackNotifications()
        updateNowPlaying()
        updatePlaybackState()
    }

    deinit {
        pollTimer?.invalidate()
        player.endGeneratingPlaybackNotifications()
    }

    // MARK: - Controls

    /// Toggles between play and pause based on current playback state.
    /// Dispatches to whatever app currently owns the audio session.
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
        // First try MPNowPlayingInfoCenter (works with any app)
        if let nowPlayingInfo = MPNowPlayingInfoCenter.default().nowPlayingInfo,
           !nowPlayingInfo.isEmpty
        {
            trackTitle = (nowPlayingInfo[MPMediaItemPropertyTitle] as? String) ?? "Unknown"
            artistName = (nowPlayingInfo[MPMediaItemPropertyArtist] as? String) ?? "Unknown Artist"

            if let artwork = nowPlayingInfo[MPMediaItemPropertyArtwork] as? MPMediaItemArtwork {
                artworkImage = artwork.image(at: CGSize(width: 200, height: 200))
            } else {
                artworkImage = nil
            }
            return
        }

        // Fallback to MPMusicPlayerController (Apple Music)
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
