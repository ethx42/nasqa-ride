import Foundation
import MediaPlayer
import UIKit

/// Audio source currently controlling playback.
/// Used by MediaPlaybackService to route transport controls to the correct player.
enum AudioSource {
    case appleMusic
    case spotify
    case none
}

/// Dual-source media playback facade that routes transport controls to either Spotify
/// (via SpotifyService) or Apple Music (via MPMusicPlayerController.systemMusicPlayer)
/// based on which source is currently active.
///
/// Source detection priority:
/// 1. Spotify connected AND playing -> route to Spotify
/// 2. Apple Music playing -> route to Apple Music
/// 3. Spotify connected but paused -> route to Spotify (user likely wants to resume)
/// 4. None -> fall back to MPNowPlayingInfoCenter metadata display only
///
/// Important: Does NOT create or activate any AVAudioSession. Both Spotify and
/// systemMusicPlayer handle their own audio sessions independently.
@Observable
@MainActor
class MediaPlaybackService {
    // MARK: - Published State

    var trackTitle: String = "No Music Playing"
    var artistName: String = ""
    var artworkImage: UIImage?
    var isPlaying: Bool = false
    var activeSource: AudioSource = .none

    // MARK: - Private

    private let player = MPMusicPlayerController.systemMusicPlayer
    @ObservationIgnored private nonisolated(unsafe) var pollTimer: Timer?
    @ObservationIgnored private var spotifyService: SpotifyService?

    // MARK: - Configuration

    /// Injects SpotifyService reference for dual-source routing.
    /// Called from NasqaRideApp .task block after both services are initialized.
    func configureSpotify(_ service: SpotifyService) {
        spotifyService = service
    }

    // MARK: - Initialization

    init() {
        // Playback state change notification (works cross-app for system player)
        NotificationCenter.default.addObserver(
            forName: .MPMusicPlayerControllerPlaybackStateDidChange,
            object: player,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.detectActiveSource()
            }
        }

        // Poll now-playing info every 2 seconds for cross-app metadata.
        // MPNowPlayingInfoCenter does not post notifications to other apps,
        // so polling is required to pick up metadata from Spotify, YouTube Music, etc.
        pollTimer = Timer.scheduledTimer(withTimeInterval: 2.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.detectActiveSource()
            }
        }

        player.beginGeneratingPlaybackNotifications()
        detectActiveSource()
    }

    deinit {
        pollTimer?.invalidate()
        player.endGeneratingPlaybackNotifications()
    }

    // MARK: - Controls

    /// Toggles between play and pause based on current playback state.
    /// Routes to Spotify when connected, Apple Music otherwise.
    func togglePlayPause() {
        switch activeSource {
        case .spotify:
            spotifyService?.togglePlayPause()
        case .appleMusic:
            if player.playbackState == .playing {
                player.pause()
            } else {
                player.play()
            }
        case .none:
            // Try Apple Music as fallback
            player.play()
        }
    }

    /// Skips to the next item in the playback queue.
    func skipToNext() {
        switch activeSource {
        case .spotify:
            spotifyService?.skipToNext()
        case .appleMusic, .none:
            player.skipToNextItem()
        }
    }

    /// Skips to the previous item in the playback queue.
    func skipToPrevious() {
        switch activeSource {
        case .spotify:
            spotifyService?.skipToPrevious()
        case .appleMusic, .none:
            player.skipToPreviousItem()
        }
    }

    // MARK: - Source Detection

    /// Detects the active audio source and updates metadata accordingly.
    /// Priority: Spotify playing > Apple Music playing > Spotify paused > MPNowPlayingInfoCenter.
    private func detectActiveSource() {
        if let spotify = spotifyService, spotify.isConnected, spotify.isSpotifyPlaying {
            activeSource = .spotify
            trackTitle = spotify.spotifyTrackTitle.isEmpty ? "Spotify" : spotify.spotifyTrackTitle
            artistName = spotify.spotifyArtistName
            artworkImage = spotify.spotifyArtworkImage
            isPlaying = true
        } else if player.playbackState == .playing {
            activeSource = .appleMusic
            updateFromAppleMusic()
            isPlaying = true
        } else if let spotify = spotifyService, spotify.isConnected {
            activeSource = .spotify
            trackTitle = spotify.spotifyTrackTitle.isEmpty ? "Spotify (Paused)" : spotify.spotifyTrackTitle
            artistName = spotify.spotifyArtistName
            artworkImage = spotify.spotifyArtworkImage
            isPlaying = false
        } else {
            activeSource = .none
            updateFromNowPlayingCenter()
        }
    }

    // MARK: - Apple Music Metadata

    /// Reads metadata from MPMusicPlayerController's now-playing item.
    /// Falls back to MPNowPlayingInfoCenter if no Apple Music item is available.
    private func updateFromAppleMusic() {
        guard let item = player.nowPlayingItem else {
            updateFromNowPlayingCenter()
            return
        }
        trackTitle = item.title ?? "Unknown"
        artistName = item.artist ?? "Unknown Artist"
        artworkImage = item.artwork?.image(at: CGSize(width: 200, height: 200))
    }

    // MARK: - MPNowPlayingInfoCenter Fallback

    /// Reads metadata from MPNowPlayingInfoCenter (works with any audio app).
    /// This is the final fallback when neither Spotify nor Apple Music is active.
    private func updateFromNowPlayingCenter() {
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
            isPlaying = false
        } else {
            trackTitle = "No Music Playing"
            artistName = ""
            artworkImage = nil
            isPlaying = false
        }
    }
}
