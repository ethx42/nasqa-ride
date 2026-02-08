import SwiftUI

struct MusicPlaceholderView: View {
    var body: some View {
        ContentUnavailableView(
            "Music Controls",
            systemImage: "music.note",
            description: Text("Control your music while riding.\nComing in a future update.")
        )
    }
}
