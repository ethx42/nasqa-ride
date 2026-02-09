import SwiftUI

/// Full music screen with glove-friendly transport controls for any music app.
/// Displays now-playing info, play/pause/skip controls, and system volume slider.
/// Works with Spotify, YouTube Music, Apple Music, and any currently-playing audio source.
struct MusicView: View {
    @Environment(MediaPlaybackService.self) private var mediaService
    @State private var viewModel = MusicViewModel()

    var body: some View {
        VStack(spacing: 24) {
            Spacer()

            // MARK: - Now Playing Section

            nowPlayingSection

            Spacer()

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
                    "The transport controls (play, pause, skip) work with any music app that is currently playing -- Spotify, YouTube Music, Apple Music, and more. The volume slider adjusts the system volume."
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
