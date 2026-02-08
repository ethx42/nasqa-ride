import SwiftUI

struct MapScreenView: View {
    var body: some View {
        ZStack {
            Color(.systemBackground)
            VStack {
                Image(systemName: "map.fill")
                    .font(.system(size: 60))
                    .foregroundStyle(.secondary)
                Text("Map")
                    .font(.title)
                    .foregroundStyle(.secondary)
                Text("Loading map...")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
        }
    }
}
