import SwiftUI
import AVFoundation

@main
struct FjordSportsApp: App {
    @StateObject private var appState = AppState()

    init() {
        configureAudioSession()
        CastManager.shared.configure()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(appState)
                .preferredColorScheme(.dark)
                .tint(appState.appTheme.accentColor)
        }
    }

    private func configureAudioSession() {
        #if os(iOS)
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .moviePlayback, options: [.allowAirPlay])
            try session.setActive(true)
        } catch {
            print("Audio session setup error: \(error.localizedDescription)")
        }
        #endif
    }
}
