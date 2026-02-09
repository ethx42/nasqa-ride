import SwiftUI

/// Full music screen with glove-friendly transport controls for any music app.
/// Displays now-playing info, play/pause/skip controls, and system volume slider.
/// Works with Spotify, YouTube Music, Apple Music, and any currently-playing audio source.
struct MusicView: View {
    @Environment(MediaPlaybackService.self) private var mediaService
    @Environment(SpotifyService.self) private var spotifyService
    @State private var viewModel = MusicViewModel()

    var body: some View {
        VStack(spacing: 24) {
            Spacer()

            // MARK: - Now Playing Section

            nowPlayingSection

            Spacer()

            // MARK: - Spotify Status

            spotifyStatusBar

            // MARK: - Transport Controls

            transportControls

            // MARK: - Volume Slider

            VolumeSliderView()
                .frame(height: 60)
                .padding(.horizontal, NasqaTheme.screenEdgeMargin)

            Spacer()

            // MARK: - Music Info Note

            musicInfoNote
        }
        .padding(NasqaTheme.screenEdgeMargin)
        .sheet(isPresented: $viewModel.showingMusicInfo) {
            musicInfoSheet
        }
    }

    // MARK: - Now Playing Section

    private var nowPlayingSection: some View {
        VStack(spacing: 8) {
            // Album artwork or placeholder
            if let artwork = mediaService.artworkImage {
                Image(uiImage: artwork)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 200, height: 200)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
            } else {
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color(.systemGray5))
                    .frame(width: 200, height: 200)
                    .overlay {
                        Image(systemName: "music.note")
                            .font(.system(size: 64))
                            .foregroundStyle(.secondary)
                    }
            }

            // Track title
            Text(mediaService.trackTitle)
                .font(.title)
                .fontWeight(.bold)
                .lineLimit(1)
                .minimumScaleFactor(0.7)

            // Artist name
            Text(mediaService.artistName)
                .font(.title3)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
    }

    // MARK: - Transport Controls

    private var transportControls: some View {
        HStack(spacing: 32) {
            GloveButton(action: { mediaService.skipToPrevious() }) {
                Image(systemName: "backward.fill")
                    .font(.system(size: 36))
            }

            GloveButton(action: { mediaService.togglePlayPause() }) {
                Image(systemName: mediaService.isPlaying ? "pause.fill" : "play.fill")
                    .font(.system(size: 48))
            }

            GloveButton(action: { mediaService.skipToNext() }) {
                Image(systemName: "forward.fill")
                    .font(.system(size: 36))
            }
        }
    }

    // MARK: - Music Info Note

    private var musicInfoNote: some View {
        Button(action: { viewModel.toggleMusicInfo() }) {
            Text("Controls current music playback")
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
    }

    // MARK: - Spotify Status Bar

    private var spotifyStatusBar: some View {
        HStack(spacing: 12) {
            Circle()
                .fill(spotifyService.isSpotifyInstalled ? (spotifyService.isConnected ? Color.green : Color.orange) : Color.red)
                .frame(width: 12, height: 12)

            if spotifyService.isSpotifyInstalled {
                Text(spotifyService.isConnected ? "Spotify Connected" : "Spotify Available")
                    .font(.body)
                    .fontWeight(.medium)
            } else {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Spotify Not Detected")
                        .font(.body)
                        .fontWeight(.medium)
                        .foregroundStyle(.secondary)
                    Text("Check Xcode console for debug info")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }
            }

            Spacer()

            if spotifyService.isSpotifyInstalled && !spotifyService.isConnected {
                Button(action: { spotifyService.authorize() }) {
                    Text("Connect")
                        .font(.body)
                        .fontWeight(.semibold)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(Color.green.opacity(0.2))
                        .clipShape(Capsule())
                }
            }
        }
        .padding(.horizontal, NasqaTheme.screenEdgeMargin)
        .padding(.vertical, 12)
        .background(Color(.systemGray6))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .padding(.horizontal, NasqaTheme.screenEdgeMargin)
    }

    // MARK: - Music Info Sheet

    private var musicInfoSheet: some View {
        NavigationStack {
            VStack(spacing: 16) {
                Image(systemName: "music.note")
                    .font(.system(size: 48))
                    .foregroundStyle(.secondary)
                    .padding(.top, 32)

                Text("Music Controls")
                    .font(.title2)
                    .fontWeight(.bold)

                Text(
                    "The transport controls (play, pause, skip) work with Apple Music and Spotify. When Spotify is connected, controls go directly to Spotify. Otherwise, controls use the system music player. The volume slider adjusts the system volume."
                )
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)

                Spacer()
            }
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        viewModel.showingMusicInfo = false
                    }
                }
            }
        }
        .presentationDetents([.medium])
    }
}
