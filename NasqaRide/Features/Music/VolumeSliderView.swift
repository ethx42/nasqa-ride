import MediaPlayer
import SwiftUI

/// Wraps the system MPVolumeView for SwiftUI, providing hardware volume control.
///
/// Note: The volume slider is non-functional in the iOS Simulator.
/// It only works on a physical device where system volume can be adjusted.
struct VolumeSliderView: UIViewRepresentable {
    func makeUIView(context _: Context) -> MPVolumeView {
        let volumeView = MPVolumeView(frame: .zero)
        volumeView.showsVolumeSlider = true
        volumeView.showsRouteButton = false
        volumeView.tintColor = .systemBlue
        return volumeView
    }

    func updateUIView(_: MPVolumeView, context _: Context) {}
}
