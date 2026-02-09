import Foundation
import Security
import SpotifyiOS
import UIKit

/// Wraps SPTAppRemote to provide Spotify playback control: authentication, connection
/// lifecycle, transport controls (play/pause/skip/seek), and real-time player state
/// subscriptions via delegate callbacks.
///
/// Follows the same nonisolated delegate + Task @MainActor dispatch pattern as
/// CallObserverService. All delegate methods are `nonisolated` with `Task { @MainActor in }`
/// dispatch to safely update @Observable state from Objective-C callbacks.
///
/// Important: SPTAppRemote communicates with the Spotify app via IPC. The Spotify app must
/// be installed on the device and music must be playing (or recently paused) for the
/// connection to succeed. This service does NOT play audio itself -- all playback, networking,
/// caching, and DRM happen in the Spotify app.
///
/// Does NOT create or manage any AVAudioSession -- the Spotify app handles its own audio.
@Observable
@MainActor
class SpotifyService: NSObject {
    // MARK: - Configuration

    private static let clientID = Secrets.spotifyClientID
    private static let redirectURL = URL(string: "nasqaride://spotify-callback")!

    // MARK: - Published State

    /// Whether SPTAppRemote is connected to the Spotify app.
    var isConnected: Bool = false
    /// Whether Spotify is currently playing audio (from delegate state updates).
    var isSpotifyPlaying: Bool = false
    /// Track name from the current player state.
    var spotifyTrackTitle: String = ""
    /// Artist name from the current player state.
    var spotifyArtistName: String = ""
    /// Artwork image fetched via SPTAppRemote.imageAPI.
    var spotifyArtworkImage: UIImage?
    /// Error message if Spotify authorization fails (e.g., Spotify not installed).
    var spotifyError: String?

    // MARK: - Private

    @ObservationIgnored private lazy var configuration: SPTConfiguration = .init(clientID: Self.clientID, redirectURL: Self.redirectURL)

    @ObservationIgnored private(set) lazy var appRemote: SPTAppRemote = {
        let remote = SPTAppRemote(configuration: configuration, logLevel: .none)
        remote.delegate = self
        return remote
    }()

    @ObservationIgnored private var accessToken: String? {
        didSet {
            appRemote.connectionParameters.accessToken = accessToken
        }
    }

    /// Caches the last track URI to avoid refetching artwork on every state update.
    @ObservationIgnored private var lastFetchedTrackURI: String?

    // MARK: - Keychain Helper

    /// Secure storage for the Spotify access token using the Security framework.
    /// Tokens are stored in the iOS Keychain rather than UserDefaults for security.
    private enum SpotifyKeychain {
        private static let service = "com.nasqaride.spotify"
        private static let account = "access_token"

        static func store(_ token: String) {
            let data = Data(token.utf8)
            let query: [String: Any] = [
                kSecClass as String: kSecClassGenericPassword,
                kSecAttrService as String: service,
                kSecAttrAccount as String: account,
                kSecValueData as String: data,
            ]
            // Delete any existing token before adding new one
            SecItemDelete(query as CFDictionary)
            SecItemAdd(query as CFDictionary, nil)
        }

        static func load() -> String? {
            let query: [String: Any] = [
                kSecClass as String: kSecClassGenericPassword,
                kSecAttrService as String: service,
                kSecAttrAccount as String: account,
                kSecReturnData as String: true,
                kSecMatchLimit as String: kSecMatchLimitOne,
            ]
            var result: AnyObject?
            guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
                  let data = result as? Data
            else { return nil }
            return String(data: data, encoding: .utf8)
        }

        static func delete() {
            let query: [String: Any] = [
                kSecClass as String: kSecClassGenericPassword,
                kSecAttrService as String: service,
                kSecAttrAccount as String: account,
            ]
            SecItemDelete(query as CFDictionary)
        }
    }

    // MARK: - Initialization

    override init() {
        super.init()
        print("🎵 SpotifyService initialized")
    }

    // MARK: - Authentication

    /// Opens the Spotify app for user authorization via app-to-app OAuth.
    /// Passes an empty URI to resume user's last track or play a random track.
    /// The actual access token arrives via the URL callback (handleOpenURL).
    ///
    /// The completion handler indicates whether Spotify is installed. If not installed,
    /// spotifyError will be set with a user-friendly message.
    func authorize() {
        spotifyError = nil // Clear any previous error
        appRemote.authorizeAndPlayURI("", asRadio: false) { [weak self] spotifyInstalled in
            guard let self else { return }
            Task { @MainActor in
                if !spotifyInstalled {
                    self.spotifyError = "Spotify app not installed. Please install Spotify from the App Store to use this feature."
                    print("⚠️ SpotifyService: Spotify app not installed")
                } else {
                    print("✅ SpotifyService: Spotify app detected, waiting for OAuth callback...")
                }
            }
        }
    }

    /// Handles the OAuth callback URL from Spotify after authorization.
    /// Extracts the access token, stores it in Keychain, and initiates connection.
    /// Call this from SwiftUI's `.onOpenURL` modifier in NasqaRideApp.
    func handleOpenURL(_ url: URL) {
        guard let params = appRemote.authorizationParameters(from: url) else { return }
        if let token = params[SPTAppRemoteAccessTokenKey] {
            accessToken = token
            SpotifyKeychain.store(token)
            appRemote.connect()
        }
    }

    // MARK: - Connection Lifecycle

    /// Attempts to connect to Spotify using a previously stored token.
    /// Call on app activation (scenePhase .active).
    func connect() {
        if let token = SpotifyKeychain.load() {
            accessToken = token
            appRemote.connect()
        }
    }

    /// Disconnects from the Spotify app.
    /// Call when app goes to background (scenePhase .inactive / .background).
    /// The SDK requires disconnecting when the app resigns active to prevent connection errors.
    func disconnect() {
        if appRemote.isConnected {
            appRemote.disconnect()
        }
    }

    // MARK: - Transport Controls

    /// Toggles between play and pause based on current Spotify playback state.
    func togglePlayPause() {
        guard isConnected else { return }
        if isSpotifyPlaying {
            appRemote.playerAPI?.pause(nil)
        } else {
            appRemote.playerAPI?.resume(nil)
        }
    }

    /// Skips to the next track in Spotify's playback queue.
    func skipToNext() {
        guard isConnected else { return }
        appRemote.playerAPI?.skip(toNext: nil)
    }

    /// Skips to the previous track in Spotify's playback queue.
    func skipToPrevious() {
        guard isConnected else { return }
        appRemote.playerAPI?.skip(toPrevious: nil)
    }

    /// Seeks to a specific position in the current track.
    /// - Parameter positionMs: Position in milliseconds.
    func seek(to positionMs: Int) {
        guard isConnected else { return }
        appRemote.playerAPI?.seek(toPosition: positionMs, callback: nil)
    }

    // MARK: - Artwork Fetching

    /// Fetches artwork for the given track via SPTAppRemote.imageAPI.
    /// Only fetches when the track URI changes to avoid redundant network calls.
    private func fetchArtwork(for track: SPTAppRemoteTrack) {
        guard isConnected else { return }
        guard track.uri != lastFetchedTrackURI else { return }
        lastFetchedTrackURI = track.uri

        appRemote.imageAPI?.fetchImage(
            forItem: track,
            with: CGSize(width: 200, height: 200)
        ) { [weak self] result, _ in
            Task { @MainActor in
                if let image = result as? UIImage {
                    self?.spotifyArtworkImage = image
                }
            }
        }
    }
}

// MARK: - SPTAppRemoteDelegate

extension SpotifyService: SPTAppRemoteDelegate {
    nonisolated func appRemoteDidEstablishConnection(_ appRemote: SPTAppRemote) {
        Task { @MainActor in
            self.isConnected = true
            // Subscribe to player state updates for real-time track info
            appRemote.playerAPI?.delegate = self
            appRemote.playerAPI?.subscribe(toPlayerState: { _, error in
                if let error {
                    print("Spotify subscribe error: \(error)")
                }
            })
        }
    }

    nonisolated func appRemote(_: SPTAppRemote, didDisconnectWithError _: Error?) {
        Task { @MainActor in
            self.isConnected = false
            self.isSpotifyPlaying = false
        }
    }

    nonisolated func appRemote(_: SPTAppRemote, didFailConnectionAttemptWithError error: Error?) {
        Task { @MainActor in
            self.isConnected = false
            // Error code -1000 typically indicates an expired token
            if let error, (error as NSError).code == -1000 {
                SpotifyKeychain.delete()
                self.accessToken = nil
            }
        }
    }
}

// MARK: - SPTAppRemotePlayerStateDelegate

extension SpotifyService: SPTAppRemotePlayerStateDelegate {
    nonisolated func playerStateDidChange(_ playerState: SPTAppRemotePlayerState) {
        Task { @MainActor in
            self.isSpotifyPlaying = !playerState.isPaused
            self.spotifyTrackTitle = playerState.track.name
            self.spotifyArtistName = playerState.track.artist.name
            self.fetchArtwork(for: playerState.track)
        }
    }
}
