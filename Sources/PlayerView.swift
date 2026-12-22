import SwiftUI
import AVKit

struct PlayerView: View {
    @EnvironmentObject var appState: AppState
    let channel: Channel
    @State private var player: AVPlayer?

    var body: some View {
        ZStack(alignment: .topLeading) {
            Color.black.ignoresSafeArea()

            if let player = player {
                VideoPlayer(player: player)
                    .ignoresSafeArea()
            } else {
                ProgressView("Tuning \(channel.name)...")
                    .tint(.white)
            }

            HStack {
                Button {
                    appState.isPlayerExpanded = false
                } label: {
                    Label("Back", systemImage: "chevron.down.circle.fill")
                        .font(.title3)
                        .padding(10)
                        .background(.ultraThinMaterial, in: Capsule())
                }
                .buttonStyle(.plain)

                Spacer()

                VStack(alignment: .trailing) {
                    Text(channel.name)
                        .font(.headline)
                    Text(channel.group)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
            }
            .padding()
        }
        .onAppear {
            let item = AVPlayerItem(url: channel.streamURL)
            let avPlayer = AVPlayer(playerItem: item)
            player = avPlayer
            avPlayer.play()
        }
        .onChange(of: channel.id) { _, _ in
            let item = AVPlayerItem(url: channel.streamURL)
            player?.replaceCurrentItem(with: item)
            player?.play()
        }
        .onDisappear {
            player?.pause()
        }
    }
}
