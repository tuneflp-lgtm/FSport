import SwiftUI
import UIKit
import AVKit
import AVFoundation
import CoreMedia
#if canImport(MobileVLCKit)
import MobileVLCKit
#endif

// MARK: - Seek Request Token

struct PlayerSeekRequest: Equatable {
    let id = UUID()
    let deltaSeconds: Double
}

// MARK: - AirPlay Route Picker Button

struct AirPlayRoutePickerButton: UIViewRepresentable {
    func makeUIView(context: Context) -> AVRoutePickerView {
        let picker = AVRoutePickerView()
        picker.activeTintColor = UIColor(red: 0.25, green: 0.82, blue: 1.0, alpha: 1.0)
        picker.tintColor = .white
        picker.prioritizesVideoDevices = true
        return picker
    }

    func updateUIView(_ uiView: AVRoutePickerView, context: Context) {}
}

// MARK: - PiP Session Holder (keeps AVPlayer + PiP alive if SwiftUI dismisses while System PiP is active)

@MainActor
final class PiPRetainer {
    static let shared = PiPRetainer()
    var activePlayer: AVPlayer?
    var activePiPController: AVPictureInPictureController?
    var onRestorePlayerUI: (() -> Void)?
    private init() {}

    func retain(player: AVPlayer?, pip: AVPictureInPictureController?) {
        activePlayer = player
        activePiPController = pip
    }

    func releaseIfInactive() {
        if activePiPController?.isPictureInPictureActive != true {
            activePlayer = nil
            activePiPController = nil
        }
    }
}

// MARK: - Fullscreen Player (Level 2 Dual Engine + Fjord Controls + System PiP + In-App PiP + Backup Feeds)

struct PlayerView: View {
    @EnvironmentObject var appState: AppState
    let channel: Channel

    @State private var activeEngine: PlayerEngine = .avplayer
    @State private var aspectMode: VideoAspectMode = .fit
    @State private var isMuted: Bool = false
    @State private var isPaused: Bool = false
    @State private var seekRequest: PlayerSeekRequest? = nil
    @State private var showControls: Bool = true
    @State private var reloadToken: UUID = UUID()
    @State private var pipToggleTrigger: UUID? = nil
    @State private var pendingPiPAfterSwitch: Bool = false
    @State private var isPiPActive: Bool = false
    @State private var audioTracks: [PlayerTrack] = []
    @State private var subtitleTracks: [PlayerTrack] = []
    @State private var selectedAudioTrackID: String?
    @State private var selectedSubtitleTrackID: String?
    @State private var showTracksSheet: Bool = false
    @State private var showFeedsSheet: Bool = false
    @State private var statusMessage: String?
    @State private var techInfo: StreamTechInfo = StreamTechInfo()

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            DualEnginePlayerSurface(
                channel: channel,
                engine: activeEngine,
                aspectMode: aspectMode,
                isMuted: isMuted,
                isPaused: isPaused,
                seekRequest: seekRequest,
                reloadToken: reloadToken,
                pipToggleTrigger: pipToggleTrigger,
                selectedAudioTrackID: selectedAudioTrackID,
                selectedSubtitleTrackID: selectedSubtitleTrackID,
                showsNativeControls: false,
                onTracksLoaded: { audio, subs in
                    audioTracks = audio
                    subtitleTracks = subs
                },
                onStatusChange: { msg in
                    statusMessage = msg
                    if pendingPiPAfterSwitch && msg == nil && activeEngine == .avplayer {
                        pendingPiPAfterSwitch = false
                        pipToggleTrigger = UUID()
                    }
                },
                onPiPStateChange: { active in
                    isPiPActive = active
                },
                onTechInfoUpdate: { info in
                    techInfo = info
                }
            )
            .ignoresSafeArea()
            .contentShape(Rectangle())
            .onTapGesture {
                withAnimation(.easeInOut(duration: 0.2)) {
                    showControls.toggle()
                }
            }

            if showControls {
                VStack {
                    // Top bar (Fjord Style)
                    HStack(spacing: 8) {
                        // Overflow Menu (3 vertical dots)
                        Menu {
                            Button {
                                HapticsManager.light()
                                activeEngine = (activeEngine == .vlc) ? .avplayer : .vlc
                                reloadToken = UUID()
                                appState.showToast(activeEngine == .vlc ? "Switched to VLCKit" : "Switched to AVPlayer")
                            } label: {
                                Label("Switch Engine (\(activeEngine == .vlc ? "to AVPlayer" : "to VLCKit"))", systemImage: "cpu")
                            }
                            Button {
                                let all = VideoAspectMode.allCases
                                if let idx = all.firstIndex(of: aspectMode) {
                                    aspectMode = all[(idx + 1) % all.count]
                                }
                            } label: {
                                Label("Aspect Ratio: \(aspectMode.rawValue)", systemImage: "aspectratio")
                            }
                            Button {
                                showTracksSheet = true
                            } label: {
                                Label("Audio & Subtitles", systemImage: "captions.bubble")
                            }
                            Button {
                                reloadToken = UUID()
                            } label: {
                                Label("Reconnect Stream", systemImage: "arrow.clockwise")
                            }
                            Button {
                                appState.isPlayerExpanded = false
                                appState.isInAppPiP = false
                                appState.isMultiViewPresented = true
                            } label: {
                                Label("Open in Multi-View", systemImage: "rectangle.split.2x2")
                            }
                            Divider()
                            ForEach(ExternalPlayerApp.allCases) { ext in
                                Button {
                                    ExternalPlayerLauncher.open(channel: channel, in: ext)
                                } label: {
                                    Label("Open in \(ext.rawValue)", systemImage: "arrow.up.right.square")
                                }
                            }
                        } label: {
                            Image(systemName: "ellipsis")
                                .rotationEffect(.degrees(90))
                                .font(.subheadline.bold())
                                .foregroundStyle(.white)
                                .frame(width: 36, height: 36)
                                .background(Color.black.opacity(0.45), in: Circle())
                        }

                        VStack(alignment: .leading, spacing: 2) {
                            Text(appState.displayName(for: channel))
                                .font(.subheadline.bold())
                                .foregroundStyle(.white)
                                .lineLimit(1)
                            HStack(spacing: 6) {
                                if let ev = appState.activeEvent {
                                    Text("\(ev.awayTeam) vs \(ev.homeTeam)")
                                        .font(.caption2.weight(.semibold))
                                        .foregroundStyle(FjordTheme.iceCyan)
                                        .lineLimit(1)
                                } else {
                                    Text(channel.group)
                                        .font(.caption2)
                                        .foregroundStyle(Color.white.opacity(0.75))
                                        .lineLimit(1)
                                }
                                if let statusMessage {
                                    Text("• \(statusMessage)")
                                        .font(.caption2.bold())
                                        .foregroundStyle(FjordTheme.iceCyan)
                                }
                            }
                        }

                        Spacer()

                        // In-Player Backup Feeds Switcher
                        if appState.activeEventFeeds.count > 1 {
                            Button {
                                showFeedsSheet = true
                            } label: {
                                HStack(spacing: 4) {
                                    Image(systemName: "antenna.radiowaves.left.and.right")
                                        .font(.caption2)
                                    Text("Feeds (\(appState.activeEventFeeds.count))")
                                        .font(.caption2.bold())
                                }
                                .foregroundStyle(.white)
                                .padding(.horizontal, 9)
                                .padding(.vertical, 6)
                                .background(FjordTheme.matchGreen.opacity(0.85), in: Capsule())
                            }
                            .buttonStyle(.plain)
                        }

                        // AirPlay Button
                        AirPlayRoutePickerButton()
                            .frame(width: 34, height: 34)
                            .background(Color.black.opacity(0.45), in: Circle())

                        // In-App Floating PiP (minimize while browsing F Sport)
                        Button {
                            appState.isInAppPiP = true
                            appState.isPlayerExpanded = false
                        } label: {
                            Image(systemName: "rectangle.inset.bottomright.filled")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.white)
                                .frame(width: 34, height: 34)
                                .background(Color.black.opacity(0.45), in: Circle())
                        }
                        .buttonStyle(.plain)

                        // Native System PiP (watch outside the app)
                        Button {
                            if activeEngine == .vlc {
                                activeEngine = .avplayer
                                pendingPiPAfterSwitch = true
                                reloadToken = UUID()
                            } else {
                                pipToggleTrigger = UUID()
                            }
                        } label: {
                            Image(systemName: isPiPActive ? "pip.exit" : "pip.enter")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(isPiPActive ? FjordTheme.iceCyan : Color.white)
                                .frame(width: 34, height: 34)
                                .background(Color.black.opacity(0.45), in: Circle())
                        }
                        .buttonStyle(.plain)

                        // Close / Minimize to In-App PiP
                        Button {
                            appState.isInAppPiP = true
                            appState.isPlayerExpanded = false
                        } label: {
                            Image(systemName: "xmark")
                                .font(.subheadline.bold())
                                .foregroundStyle(.white)
                                .frame(width: 34, height: 34)
                                .background(Color.black.opacity(0.45), in: Circle())
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 14)
                    .background(
                        LinearGradient(colors: [Color.black.opacity(0.8), Color.clear], startPoint: .top, endPoint: .bottom)
                    )

                    Spacer()

                    // Center Playback Controls (-10s / Play-Pause / +10s)
                    HStack(spacing: 36) {
                        Button {
                            seekRequest = PlayerSeekRequest(deltaSeconds: -10)
                        } label: {
                            Image(systemName: "gobackward.10")
                                .font(.system(size: 22, weight: .semibold))
                                .foregroundStyle(.white)
                                .frame(width: 48, height: 48)
                                .background(Color.black.opacity(0.42), in: Circle())
                        }
                        .buttonStyle(.plain)

                        Button {
                            isPaused.toggle()
                        } label: {
                            Image(systemName: isPaused ? "play.fill" : "pause.fill")
                                .font(.system(size: 28, weight: .bold))
                                .foregroundStyle(.white)
                                .frame(width: 64, height: 64)
                                .background(Color.black.opacity(0.5), in: Circle())
                        }
                        .buttonStyle(.plain)

                        Button {
                            seekRequest = PlayerSeekRequest(deltaSeconds: 10)
                        } label: {
                            Image(systemName: "goforward.10")
                                .font(.system(size: 22, weight: .semibold))
                                .foregroundStyle(.white)
                                .frame(width: 48, height: 48)
                                .background(Color.black.opacity(0.42), in: Circle())
                        }
                        .buttonStyle(.plain)
                    }

                    Spacer()

                    // Bottom Bar: Waveform/Mute + LIVE pill + Tech Badges + Engine pill
                    HStack(spacing: 10) {
                        Button {
                            isMuted.toggle()
                        } label: {
                            Image(systemName: isMuted ? "speaker.slash.fill" : "waveform")
                                .font(.subheadline.bold())
                                .foregroundStyle(.white)
                                .frame(width: 36, height: 36)
                                .background(Color.black.opacity(0.45), in: Circle())
                        }
                        .buttonStyle(.plain)

                        HStack(spacing: 5) {
                            Circle().fill(FjordTheme.liveRed).frame(width: 7, height: 7)
                            Text("LIVE")
                                .font(.caption.bold())
                                .foregroundStyle(.white)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Color.black.opacity(0.55), in: Capsule())

                        let badges = techInfo.badges(fallbackChannelName: channel.name)
                        if !badges.isEmpty {
                            HStack(spacing: 5) {
                                ForEach(badges.prefix(4), id: \.self) { badge in
                                    Text(badge)
                                        .font(.system(size: 10, weight: .bold))
                                        .foregroundStyle(Color.white.opacity(0.9))
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 3)
                                        .background(Color.white.opacity(0.14), in: RoundedRectangle(cornerRadius: 5, style: .continuous))
                                }
                            }
                        }

                        Spacer()

                        Button {
                            HapticsManager.light()
                            activeEngine = (activeEngine == .vlc) ? .avplayer : .vlc
                            reloadToken = UUID()
                            appState.showToast(activeEngine == .vlc ? "Switched to VLCKit" : "Switched to AVPlayer")
                        } label: {
                            Text(activeEngine == .vlc ? "VLC" : "AVP")
                                .font(.caption2.bold())
                                .foregroundStyle(.black)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(Color.white.opacity(0.92), in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 14)
                    .background(
                        LinearGradient(colors: [Color.clear, Color.black.opacity(0.8)], startPoint: .top, endPoint: .bottom)
                    )
                }
            }
        }
        .gesture(
            DragGesture(minimumDistance: 40)
                .onEnded { value in
                    if value.translation.height > 80 {
                        appState.isInAppPiP = true
                        appState.isPlayerExpanded = false
                    }
                }
        )
        .onAppear {
            activeEngine = appState.resolvedEngine(for: channel)
            aspectMode = appState.defaultAspectMode
            PiPRetainer.shared.onRestorePlayerUI = {
                appState.isPlayerExpanded = true
            }
        }
        .onChange(of: channel.id) { _, _ in
            activeEngine = appState.resolvedEngine(for: channel)
            selectedAudioTrackID = nil
            selectedSubtitleTrackID = nil
            isPaused = false
            techInfo = StreamTechInfo()
            reloadToken = UUID()
        }
        .sheet(isPresented: $showTracksSheet) {
            TrackSelectionSheet(
                audioTracks: audioTracks,
                subtitleTracks: subtitleTracks,
                selectedAudioID: $selectedAudioTrackID,
                selectedSubtitleID: $selectedSubtitleTrackID
            )
            .presentationDetents([.medium])
        }
        .sheet(isPresented: $showFeedsSheet) {
            BackupFeedsSheet(currentChannel: channel)
                .environmentObject(appState)
                .presentationDetents([.medium])
        }
    }
}

// MARK: - Draggable In-App Floating PiP Video Window (Watch While Browsing Any Tab)

struct InAppPiPOverlayView: View {
    @EnvironmentObject var appState: AppState
    let channel: Channel

    @State private var activeEngine: PlayerEngine = .avplayer
    @State private var isMuted: Bool = false
    @State private var isPaused: Bool = false
    @State private var reloadToken = UUID()
    @State private var pipToggleTrigger: UUID? = nil
    @State private var pendingPiP: Bool = false
    @State private var showOverlayControls: Bool = true
    @State private var positionOffset: CGSize = .zero
    @GestureState private var dragDelta: CGSize = .zero

    var body: some View {
        let pipWidth: CGFloat = 224
        let pipHeight: CGFloat = 126

        ZStack {
            Color.black

            DualEnginePlayerSurface(
                channel: channel,
                engine: activeEngine,
                aspectMode: .fill,
                isMuted: isMuted,
                isPaused: isPaused,
                reloadToken: reloadToken,
                pipToggleTrigger: pipToggleTrigger,
                showsNativeControls: false,
                onStatusChange: { msg in
                    if pendingPiP && msg == nil && activeEngine == .avplayer {
                        pendingPiP = false
                        pipToggleTrigger = UUID()
                    }
                }
            )

            if showOverlayControls {
                VStack {
                    HStack(spacing: 6) {
                        Text(appState.displayName(for: channel))
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                        Spacer()
                        Button {
                            appState.activeChannel = nil
                            appState.isInAppPiP = false
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(.white)
                                .frame(width: 24, height: 24)
                                .background(Color.black.opacity(0.6), in: Circle())
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(6)

                    Spacer()

                    HStack(spacing: 8) {
                        Button {
                            isPaused.toggle()
                        } label: {
                            Image(systemName: isPaused ? "play.fill" : "pause.fill")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(.white)
                                .frame(width: 26, height: 26)
                                .background(Color.black.opacity(0.6), in: Circle())
                        }
                        .buttonStyle(.plain)

                        Button {
                            isMuted.toggle()
                        } label: {
                            Image(systemName: isMuted ? "speaker.slash.fill" : "speaker.wave.2.fill")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(.white)
                                .frame(width: 26, height: 26)
                                .background(Color.black.opacity(0.6), in: Circle())
                        }
                        .buttonStyle(.plain)

                        Spacer()

                        // Pop out to System iOS PiP
                        Button {
                            if activeEngine == .vlc {
                                activeEngine = .avplayer
                                pendingPiP = true
                                reloadToken = UUID()
                            } else {
                                pipToggleTrigger = UUID()
                            }
                        } label: {
                            Image(systemName: "pip.enter")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(.white)
                                .frame(width: 26, height: 26)
                                .background(Color.black.opacity(0.6), in: Circle())
                        }
                        .buttonStyle(.plain)

                        // Expand back to Fullscreen
                        Button {
                            HapticsManager.light()
                            appState.isInAppPiP = false
                            appState.isPlayerExpanded = true
                        } label: {
                            Image(systemName: "arrow.up.left.and.arrow.down.right")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(.black)
                                .frame(width: 26, height: 26)
                                .background(Color.white.opacity(0.92), in: Circle())
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(6)
                }
                .background(
                    LinearGradient(
                        colors: [Color.black.opacity(0.55), Color.clear, Color.black.opacity(0.6)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
            }
        }
        .frame(width: pipWidth, height: pipHeight)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(FjordTheme.electricBlue, lineWidth: 1.6)
        )
        .shadow(color: Color.black.opacity(0.65), radius: 14, y: 6)
        .offset(
            x: positionOffset.width + dragDelta.width,
            y: positionOffset.height + dragDelta.height
        )
        .onTapGesture {
            withAnimation(.easeInOut(duration: 0.18)) {
                showOverlayControls.toggle()
            }
        }
        .gesture(
            DragGesture()
                .updating($dragDelta) { value, state, _ in
                    state = value.translation
                }
                .onEnded { value in
                    positionOffset.width += value.translation.width
                    positionOffset.height += value.translation.height
                    // Keep floating window within sensible bounds
                    positionOffset.width = min(max(positionOffset.width, -160), 24)
                    positionOffset.height = min(max(positionOffset.height, -520), 20)
                }
        )
        .onAppear {
            activeEngine = appState.resolvedEngine(for: channel)
            PiPRetainer.shared.onRestorePlayerUI = {
                appState.isInAppPiP = false
                appState.isPlayerExpanded = true
            }
        }
        .onChange(of: channel.id) { _, _ in
            activeEngine = appState.resolvedEngine(for: channel)
            reloadToken = UUID()
        }
    }
}

// MARK: - In-Player Backup Feeds Switcher Sheet

struct BackupFeedsSheet: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) private var dismiss
    let currentChannel: Channel

    var body: some View {
        NavigationStack {
            List {
                Section(appState.activeEvent.map { "\($0.awayTeam) vs \($0.homeTeam) Feeds" } ?? "Matched Feeds") {
                    ForEach(appState.activeEventFeeds) { feed in
                        let isCurrent = feed.id == currentChannel.id
                        Button {
                            appState.play(feed, expand: true, forEvent: appState.activeEvent)
                            dismiss()
                        } label: {
                            HStack(spacing: 10) {
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(appState.displayName(for: feed))
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(isCurrent ? FjordTheme.iceCyan : Color.white)
                                    HStack(spacing: 6) {
                                        Text(feed.group)
                                            .font(.caption2)
                                            .foregroundStyle(.secondary)
                                        ForEach(appState.qualityBadges(for: feed), id: \.self) { badge in
                                            Text(badge)
                                                .font(.system(size: 9, weight: .bold))
                                                .foregroundStyle(FjordTheme.iceCyan)
                                                .padding(.horizontal, 5)
                                                .padding(.vertical, 1)
                                                .background(FjordTheme.electricBlue.opacity(0.22), in: Capsule())
                                        }
                                    }
                                }
                                Spacer()
                                if isCurrent {
                                    Image(systemName: "waveform")
                                        .foregroundStyle(FjordTheme.iceCyan)
                                } else {
                                    Image(systemName: "play.circle.fill")
                                        .foregroundStyle(FjordTheme.electricBlue)
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Switch Backup Feed")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
        }
    }
}

// MARK: - Reusable Inline / Multi-View Dual Engine Surface

struct DualEnginePlayerSurface: View {
    @EnvironmentObject var appState: AppState
    let channel: Channel
    let engine: PlayerEngine
    let aspectMode: VideoAspectMode
    let isMuted: Bool
    var isPaused: Bool = false
    var seekRequest: PlayerSeekRequest? = nil
    let reloadToken: UUID
    var pipToggleTrigger: UUID? = nil
    var selectedAudioTrackID: String? = nil
    var selectedSubtitleTrackID: String? = nil
    var showsNativeControls: Bool = false
    var onTracksLoaded: (([PlayerTrack], [PlayerTrack]) -> Void)? = nil
    var onStatusChange: ((String?) -> Void)? = nil
    var onPiPStateChange: ((Bool) -> Void)? = nil
    var onTechInfoUpdate: ((StreamTechInfo) -> Void)? = nil

    var body: some View {
        Group {
            if engine == .vlc {
                #if canImport(MobileVLCKit)
                VLCPlayerRepresentable(
                    url: channel.streamURL,
                    userAgent: channel.userAgent ?? "",
                    bufferMilliseconds: appState.bufferPreset.vlcMilliseconds,
                    proxyURL: appState.proxyConfig.formattedURL,
                    autoReconnectSeconds: appState.autoReconnectSeconds,
                    isMuted: isMuted,
                    isPaused: isPaused,
                    seekRequest: seekRequest,
                    reloadToken: reloadToken,
                    selectedAudioTrackID: selectedAudioTrackID,
                    selectedSubtitleTrackID: selectedSubtitleTrackID,
                    onTracksLoaded: onTracksLoaded,
                    onStatusChange: onStatusChange,
                    onTechInfoUpdate: onTechInfoUpdate
                )
                #else
                AVPlayerLayerRepresentable(
                    url: channel.streamURL,
                    userAgent: channel.userAgent ?? "",
                    bufferSeconds: Double(appState.bufferPreset.rawValue),
                    minimizeStalling: appState.minimizeStalling,
                    bufferWhilePaused: appState.bufferWhilePaused,
                    autoReconnectSeconds: appState.autoReconnectSeconds,
                    aspectMode: aspectMode,
                    isMuted: isMuted,
                    isPaused: isPaused,
                    seekRequest: seekRequest,
                    reloadToken: reloadToken,
                    pipToggleTrigger: pipToggleTrigger,
                    selectedAudioTrackID: selectedAudioTrackID,
                    selectedSubtitleTrackID: selectedSubtitleTrackID,
                    onTracksLoaded: onTracksLoaded,
                    onStatusChange: onStatusChange,
                    onPiPStateChange: onPiPStateChange,
                    onTechInfoUpdate: onTechInfoUpdate
                )
                #endif
            } else {
                AVPlayerLayerRepresentable(
                    url: channel.streamURL,
                    userAgent: channel.userAgent ?? "",
                    bufferSeconds: Double(appState.bufferPreset.rawValue),
                    minimizeStalling: appState.minimizeStalling,
                    bufferWhilePaused: appState.bufferWhilePaused,
                    autoReconnectSeconds: appState.autoReconnectSeconds,
                    aspectMode: aspectMode,
                    isMuted: isMuted,
                    isPaused: isPaused,
                    seekRequest: seekRequest,
                    reloadToken: reloadToken,
                    pipToggleTrigger: pipToggleTrigger,
                    selectedAudioTrackID: selectedAudioTrackID,
                    selectedSubtitleTrackID: selectedSubtitleTrackID,
                    onTracksLoaded: onTracksLoaded,
                    onStatusChange: onStatusChange,
                    onPiPStateChange: onPiPStateChange,
                    onTechInfoUpdate: onTechInfoUpdate
                )
            }
        }
        .modifier(AspectModeContainerModifier(aspectMode: aspectMode, applyAtSwiftUILayer: engine == .vlc))
    }
}

private struct AspectModeContainerModifier: ViewModifier {
    let aspectMode: VideoAspectMode
    let applyAtSwiftUILayer: Bool

    func body(content: Content) -> some View {
        if !applyAtSwiftUILayer {
            content
        } else {
            switch aspectMode {
            case .fit:
                content.aspectRatio(16.0 / 9.0, contentMode: .fit)
            case .fill:
                content.aspectRatio(16.0 / 9.0, contentMode: .fill).clipped()
            case .wide16x9:
                content.aspectRatio(16.0 / 9.0, contentMode: .fit)
            }
        }
    }
}

// MARK: - Custom AVPlayerLayer UIView for Reliable Portrait & Landscape PiP

final class PiPPlayerContainerView: UIView {
    override class var layerClass: AnyClass {
        AVPlayerLayer.self
    }

    var playerLayer: AVPlayerLayer {
        layer as! AVPlayerLayer
    }
}

struct AVPlayerLayerRepresentable: UIViewRepresentable {
    let url: URL
    let userAgent: String
    let bufferSeconds: Double
    let minimizeStalling: Bool
    let bufferWhilePaused: Bool
    let autoReconnectSeconds: Int
    let aspectMode: VideoAspectMode
    let isMuted: Bool
    let isPaused: Bool
    let seekRequest: PlayerSeekRequest?
    let reloadToken: UUID
    let pipToggleTrigger: UUID?
    let selectedAudioTrackID: String?
    let selectedSubtitleTrackID: String?
    let onTracksLoaded: (([PlayerTrack], [PlayerTrack]) -> Void)?
    let onStatusChange: ((String?) -> Void)?
    let onPiPStateChange: ((Bool) -> Void)?
    let onTechInfoUpdate: ((StreamTechInfo) -> Void)?

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> PiPPlayerContainerView {
        let view = PiPPlayerContainerView()
        view.backgroundColor = .black
        context.coordinator.attach(to: view, onPiPStateChange: onPiPStateChange)
        context.coordinator.loadStream(
            url: url,
            userAgent: userAgent,
            bufferSeconds: bufferSeconds,
            minimizeStalling: minimizeStalling,
            bufferWhilePaused: bufferWhilePaused,
            autoReconnectSeconds: autoReconnectSeconds,
            isMuted: isMuted,
            reloadToken: reloadToken,
            onTracksLoaded: onTracksLoaded,
            onStatusChange: onStatusChange,
            onTechInfoUpdate: onTechInfoUpdate
        )
        return view
    }

    func updateUIView(_ uiView: PiPPlayerContainerView, context: Context) {
        switch aspectMode {
        case .fit: uiView.playerLayer.videoGravity = .resizeAspect
        case .fill: uiView.playerLayer.videoGravity = .resizeAspectFill
        case .wide16x9: uiView.playerLayer.videoGravity = .resize
        }
        context.coordinator.player?.isMuted = isMuted
        context.coordinator.setPaused(isPaused)
        context.coordinator.applySelectedTracks(audioID: selectedAudioTrackID, subtitleID: selectedSubtitleTrackID)

        if let req = seekRequest, req.id != context.coordinator.lastSeekID {
            context.coordinator.lastSeekID = req.id
            context.coordinator.seekBy(seconds: req.deltaSeconds)
        }

        if context.coordinator.currentURL != url || context.coordinator.currentReloadToken != reloadToken {
            context.coordinator.loadStream(
                url: url,
                userAgent: userAgent,
                bufferSeconds: bufferSeconds,
                minimizeStalling: minimizeStalling,
                bufferWhilePaused: bufferWhilePaused,
                autoReconnectSeconds: autoReconnectSeconds,
                isMuted: isMuted,
                reloadToken: reloadToken,
                onTracksLoaded: onTracksLoaded,
                onStatusChange: onStatusChange,
                onTechInfoUpdate: onTechInfoUpdate
            )
        }

        if let trigger = pipToggleTrigger, trigger != context.coordinator.lastPiPTrigger {
            context.coordinator.lastPiPTrigger = trigger
            context.coordinator.togglePiP()
        }
    }

    static func dismantleUIView(_ uiView: PiPPlayerContainerView, coordinator: Coordinator) {
        coordinator.teardown()
    }

    final class Coordinator: NSObject, AVPictureInPictureControllerDelegate {
        weak var containerView: PiPPlayerContainerView?
        var player: AVPlayer?
        var pipController: AVPictureInPictureController?
        var currentURL: URL?
        var currentReloadToken: UUID?
        var lastPiPTrigger: UUID?
        var lastSeekID: UUID?
        private var lastPaused: Bool = false
        private var onPiPStateChange: ((Bool) -> Void)?
        private var stallTimer: Timer?
        private var stallElapsed: Int = 0
        private var audibleGroup: AVMediaSelectionGroup?
        private var legibleGroup: AVMediaSelectionGroup?
        private var lastAudioID: String?
        private var lastSubtitleID: String?

        func attach(to view: PiPPlayerContainerView, onPiPStateChange: ((Bool) -> Void)?) {
            self.containerView = view
            self.onPiPStateChange = onPiPStateChange
            let avPlayer = AVPlayer()
            self.player = avPlayer
            view.playerLayer.player = avPlayer
            view.playerLayer.videoGravity = .resizeAspect

            if AVPictureInPictureController.isPictureInPictureSupported() {
                let pip = AVPictureInPictureController(playerLayer: view.playerLayer)
                pip?.delegate = self
                pip?.canStartPictureInPictureAutomaticallyFromInline = true
                self.pipController = pip
            }
        }

        func setPaused(_ paused: Bool) {
            guard paused != lastPaused else { return }
            lastPaused = paused
            if paused {
                player?.pause()
            } else {
                player?.play()
            }
        }

        func seekBy(seconds: Double) {
            guard let av = player else { return }
            let current = av.currentTime()
            guard current.isNumeric else { return }
            let targetSec = max(0, CMTimeGetSeconds(current) + seconds)
            let target = CMTime(seconds: targetSec, preferredTimescale: 600)
            av.seek(to: target)
        }

        func togglePiP() {
            guard let pip = pipController else { return }
            if pip.isPictureInPictureActive {
                pip.stopPictureInPicture()
            } else if pip.isPictureInPicturePossible {
                pip.startPictureInPicture()
            } else {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { [weak self] in
                    guard let pip = self?.pipController, pip.isPictureInPicturePossible, !pip.isPictureInPictureActive else { return }
                    pip.startPictureInPicture()
                }
            }
        }

        func loadStream(
            url: URL,
            userAgent: String,
            bufferSeconds: Double,
            minimizeStalling: Bool,
            bufferWhilePaused: Bool,
            autoReconnectSeconds: Int,
            isMuted: Bool,
            reloadToken: UUID,
            onTracksLoaded: (([PlayerTrack], [PlayerTrack]) -> Void)?,
            onStatusChange: ((String?) -> Void)?,
            onTechInfoUpdate: ((StreamTechInfo) -> Void)?
        ) {
            stallTimer?.invalidate()
            stallElapsed = 0
            lastPaused = false
            currentURL = url
            currentReloadToken = reloadToken

            var options: [String: Any] = [:]
            if !userAgent.isEmpty {
                options["AVURLAssetHTTPHeaderFieldsKey"] = ["User-Agent": userAgent]
            }
            let asset = AVURLAsset(url: url, options: options)
            let item = AVPlayerItem(asset: asset)
            item.preferredForwardBufferDuration = bufferSeconds
            item.canUseNetworkResourcesForLiveStreamingWhilePaused = bufferWhilePaused

            let avPlayer = player ?? AVPlayer()
            avPlayer.automaticallyWaitsToMinimizeStalling = minimizeStalling
            avPlayer.isMuted = isMuted
            avPlayer.replaceCurrentItem(with: item)
            player = avPlayer
            containerView?.playerLayer.player = avPlayer
            avPlayer.play()

            DispatchQueue.main.async { onStatusChange?("Buffering...") }

            Task { [weak self] in
                let audioGroup = try? await asset.loadMediaSelectionGroup(for: .audible)
                let subGroup = try? await asset.loadMediaSelectionGroup(for: .legible)

                var info = StreamTechInfo()
                if let vTrack = (try? await asset.loadTracks(withMediaType: .video))?.first {
                    if let size = try? await vTrack.load(.naturalSize) {
                        let h = max(abs(size.height), abs(size.width) * 9.0 / 16.0)
                        if h >= 2000 { info.resolution = "4K" }
                        else if h >= 1000 { info.resolution = "FHD" }
                        else if h >= 700 { info.resolution = "HD" }
                        else if h > 0 { info.resolution = "SD" }
                    }
                    if let fps = try? await vTrack.load(.nominalFrameRate), fps > 1 {
                        info.fps = "\(Int(round(fps))) FPS"
                    }
                    if let descs = try? await vTrack.load(.formatDescriptions), let first = descs.first {
                        let sub = CMFormatDescriptionGetMediaSubType(first)
                        if sub == kCMVideoCodecType_HEVC || sub == kCMVideoCodecType_HEVCWithAlpha {
                            info.videoCodec = "HEVC"
                        } else if sub == kCMVideoCodecType_H264 {
                            info.videoCodec = "H.264"
                        }
                    }
                }
                if let aTrack = (try? await asset.loadTracks(withMediaType: .audio))?.first,
                   let descs = try? await aTrack.load(.formatDescriptions), let first = descs.first {
                    let sub = CMFormatDescriptionGetMediaSubType(first)
                    if sub == kAudioFormatMPEG4AAC { info.audioCodec = "AAC" }
                    else if sub == kAudioFormatAC3 { info.audioCodec = "AC3" }
                    else if sub == kAudioFormatEnhancedAC3 { info.audioCodec = "EAC3" }
                    if let asbd = CMAudioFormatDescriptionGetStreamBasicDescription(first)?.pointee {
                        if asbd.mChannelsPerFrame >= 6 { info.audioChannels = "5.1" }
                        else if asbd.mChannelsPerFrame == 2 { info.audioChannels = "Stereo" }
                    }
                }

                await MainActor.run {
                    self?.audibleGroup = audioGroup
                    self?.legibleGroup = subGroup
                    let aTracks = (audioGroup?.options ?? []).enumerated().map { idx, opt in
                        PlayerTrack(id: "av-a-\(idx)", index: Int32(idx), name: opt.displayName)
                    }
                    let sTracks = (subGroup?.options ?? []).enumerated().map { idx, opt in
                        PlayerTrack(id: "av-s-\(idx)", index: Int32(idx), name: opt.displayName)
                    }
                    onTracksLoaded?(aTracks, sTracks)
                    onTechInfoUpdate?(info)
                }
            }

            if autoReconnectSeconds > 0 {
                stallTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
                    guard let self, let av = self.player, let currentItem = av.currentItem else { return }
                    if self.lastPaused { return }
                    if currentItem.status == .failed {
                        self.stallElapsed += 2
                    } else if av.timeControlStatus == .waitingToPlayAtSpecifiedRate {
                        self.stallElapsed += 1
                    } else if av.timeControlStatus == .playing {
                        if self.stallElapsed > 0 {
                            self.stallElapsed = 0
                        }
                        DispatchQueue.main.async { onStatusChange?(nil) }
                        return
                    }

                    if self.stallElapsed >= autoReconnectSeconds {
                        self.stallElapsed = 0
                        DispatchQueue.main.async { onStatusChange?("Reconnecting...") }
                        let freshAsset = AVURLAsset(url: url, options: options)
                        let freshItem = AVPlayerItem(asset: freshAsset)
                        freshItem.preferredForwardBufferDuration = bufferSeconds
                        freshItem.canUseNetworkResourcesForLiveStreamingWhilePaused = bufferWhilePaused
                        av.replaceCurrentItem(with: freshItem)
                        av.play()
                    }
                }
            }
        }

        func applySelectedTracks(audioID: String?, subtitleID: String?) {
            guard let item = player?.currentItem else { return }
            if audioID != lastAudioID {
                lastAudioID = audioID
                if let group = audibleGroup, let audioID,
                   let idxStr = audioID.split(separator: "-").last,
                   let idx = Int(idxStr), idx < group.options.count {
                    item.select(group.options[idx], in: group)
                }
            }
            if subtitleID != lastSubtitleID {
                lastSubtitleID = subtitleID
                if let group = legibleGroup {
                    if let subtitleID,
                       let idxStr = subtitleID.split(separator: "-").last,
                       let idx = Int(idxStr), idx < group.options.count {
                        item.select(group.options[idx], in: group)
                    } else {
                        item.select(nil, in: group)
                    }
                }
            }
        }

        // MARK: - AVPictureInPictureControllerDelegate

        func pictureInPictureControllerWillStartPictureInPicture(_ pictureInPictureController: AVPictureInPictureController) {
            Task { @MainActor [weak self] in
                PiPRetainer.shared.retain(player: self?.player, pip: pictureInPictureController)
                self?.onPiPStateChange?(true)
            }
        }

        func pictureInPictureControllerDidStopPictureInPicture(_ pictureInPictureController: AVPictureInPictureController) {
            Task { @MainActor [weak self] in
                self?.onPiPStateChange?(false)
                PiPRetainer.shared.releaseIfInactive()
            }
        }

        func pictureInPictureController(
            _ pictureInPictureController: AVPictureInPictureController,
            restoreUserInterfaceForPictureInPictureStopWithCompletionHandler completionHandler: @escaping (Bool) -> Void
        ) {
            Task { @MainActor in
                PiPRetainer.shared.onRestorePlayerUI?()
                completionHandler(true)
            }
        }

        func teardown() {
            stallTimer?.invalidate()
            stallTimer = nil
            if pipController?.isPictureInPictureActive == true {
                Task { @MainActor [weak self] in
                    PiPRetainer.shared.retain(player: self?.player, pip: self?.pipController)
                }
                return
            }
            player?.pause()
            player?.replaceCurrentItem(with: nil)
        }
    }
}

// MARK: - Level 2 MobileVLCKit Representable

#if canImport(MobileVLCKit)
struct VLCPlayerRepresentable: UIViewRepresentable {
    let url: URL
    let userAgent: String
    let bufferMilliseconds: Int
    let proxyURL: String?
    let autoReconnectSeconds: Int
    let isMuted: Bool
    let isPaused: Bool
    let seekRequest: PlayerSeekRequest?
    let reloadToken: UUID
    let selectedAudioTrackID: String?
    let selectedSubtitleTrackID: String?
    let onTracksLoaded: (([PlayerTrack], [PlayerTrack]) -> Void)?
    let onStatusChange: ((String?) -> Void)?
    let onTechInfoUpdate: ((StreamTechInfo) -> Void)?

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> UIView {
        let view = UIView()
        view.backgroundColor = .black
        context.coordinator.attach(to: view)
        context.coordinator.loadStream(
            url: url,
            userAgent: userAgent,
            bufferMilliseconds: bufferMilliseconds,
            proxyURL: proxyURL,
            autoReconnectSeconds: autoReconnectSeconds,
            isMuted: isMuted,
            reloadToken: reloadToken,
            onTracksLoaded: onTracksLoaded,
            onStatusChange: onStatusChange,
            onTechInfoUpdate: onTechInfoUpdate
        )
        return view
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        context.coordinator.setMuted(isMuted)
        context.coordinator.setPaused(isPaused)
        context.coordinator.applySelectedTracks(audioID: selectedAudioTrackID, subtitleID: selectedSubtitleTrackID)

        if let req = seekRequest, req.id != context.coordinator.lastSeekID {
            context.coordinator.lastSeekID = req.id
            context.coordinator.seekBy(seconds: req.deltaSeconds)
        }

        if context.coordinator.currentURL != url || context.coordinator.currentReloadToken != reloadToken {
            context.coordinator.loadStream(
                url: url,
                userAgent: userAgent,
                bufferMilliseconds: bufferMilliseconds,
                proxyURL: proxyURL,
                autoReconnectSeconds: autoReconnectSeconds,
                isMuted: isMuted,
                reloadToken: reloadToken,
                onTracksLoaded: onTracksLoaded,
                onStatusChange: onStatusChange,
                onTechInfoUpdate: onTechInfoUpdate
            )
        }
    }

    static func dismantleUIView(_ uiView: UIView, coordinator: Coordinator) {
        coordinator.teardown()
    }

    final class Coordinator {
        let vlcPlayer = VLCMediaPlayer()
        var currentURL: URL?
        var currentReloadToken: UUID?
        var lastSeekID: UUID?
        private var lastPaused: Bool = false
        private var monitorTimer: Timer?
        private var stallElapsed: Int = 0
        private var tracksReported = false
        private var lastAudioID: String?
        private var lastSubtitleID: String?

        func attach(to view: UIView) {
            vlcPlayer.drawable = view
        }

        func setMuted(_ muted: Bool) {
            vlcPlayer.audio?.volume = muted ? 0 : 100
        }

        func setPaused(_ paused: Bool) {
            guard paused != lastPaused else { return }
            lastPaused = paused
            if paused {
                vlcPlayer.pause()
            } else {
                vlcPlayer.play()
            }
        }

        func seekBy(seconds: Double) {
            let delta = Int32(seconds)
            if delta < 0 {
                vlcPlayer.jumpBackward(abs(delta))
            } else if delta > 0 {
                vlcPlayer.jumpForward(delta)
            }
        }

        func loadStream(
            url: URL,
            userAgent: String,
            bufferMilliseconds: Int,
            proxyURL: String?,
            autoReconnectSeconds: Int,
            isMuted: Bool,
            reloadToken: UUID,
            onTracksLoaded: (([PlayerTrack], [PlayerTrack]) -> Void)?,
            onStatusChange: ((String?) -> Void)?,
            onTechInfoUpdate: ((StreamTechInfo) -> Void)?
        ) {
            monitorTimer?.invalidate()
            stallElapsed = 0
            tracksReported = false
            lastPaused = false
            currentURL = url
            currentReloadToken = reloadToken

            vlcPlayer.stop()
            let optionalMedia: VLCMedia? = VLCMedia(url: url)
            guard let media = optionalMedia else { return }
            media.addOption(":network-caching=\(bufferMilliseconds)")
            media.addOption(":live-caching=\(bufferMilliseconds)")
            media.addOption(":http-reconnect=true")
            media.addOption(":clock-jitter=0")
            if !userAgent.isEmpty {
                media.addOption(":http-user-agent=\(userAgent)")
            }
            if let proxyURL {
                media.addOption(":http-proxy=\(proxyURL)")
            }

            vlcPlayer.media = media
            vlcPlayer.play()
            setMuted(isMuted)

            DispatchQueue.main.async { onStatusChange?("VLC Buffering...") }

            monitorTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
                guard let self else { return }
                if self.lastPaused { return }
                let state = self.vlcPlayer.state
                if state == .playing {
                    self.stallElapsed = 0
                    DispatchQueue.main.async { onStatusChange?(nil) }
                    if !self.tracksReported {
                        self.tracksReported = true
                        self.reportTracksAndInfo(onTracksLoaded: onTracksLoaded, onTechInfoUpdate: onTechInfoUpdate)
                    }
                } else if state == .error || state == .ended || state == .buffering || state == .opening {
                    if autoReconnectSeconds > 0 {
                        self.stallElapsed += (state == .error || state == .ended) ? 2 : 1
                        if self.stallElapsed >= autoReconnectSeconds {
                            self.stallElapsed = 0
                            DispatchQueue.main.async { onStatusChange?("VLC Reconnecting...") }
                            self.vlcPlayer.stop()
                            self.vlcPlayer.play()
                        }
                    }
                }
            }
        }

        private func reportTracksAndInfo(
            onTracksLoaded: (([PlayerTrack], [PlayerTrack]) -> Void)?,
            onTechInfoUpdate: ((StreamTechInfo) -> Void)?
        ) {
            let aNames = (vlcPlayer.audioTrackNames as? [String]) ?? []
            let aIndexes = (vlcPlayer.audioTrackIndexes as? [NSNumber])?.map { $0.int32Value } ?? []
            let audioTracks = zip(aIndexes, aNames).filter { $0.0 >= 0 }.map { idx, name in
                PlayerTrack(id: "vlc-a-\(idx)", index: idx, name: name)
            }

            let sNames = (vlcPlayer.videoSubTitlesNames as? [String]) ?? []
            let sIndexes = (vlcPlayer.videoSubTitlesIndexes as? [NSNumber])?.map { $0.int32Value } ?? []
            let subTracks = zip(sIndexes, sNames).filter { $0.0 >= 0 }.map { idx, name in
                PlayerTrack(id: "vlc-s-\(idx)", index: idx, name: name)
            }

            var info = StreamTechInfo()
            let size = vlcPlayer.videoSize
            if size.height >= 2000 { info.resolution = "4K" }
            else if size.height >= 1000 { info.resolution = "FHD" }
            else if size.height >= 700 { info.resolution = "HD" }
            else if size.height > 0 { info.resolution = "SD" }
            info.videoCodec = "VLC"

            DispatchQueue.main.async {
                onTracksLoaded?(audioTracks, subTracks)
                onTechInfoUpdate?(info)
            }
        }

        func applySelectedTracks(audioID: String?, subtitleID: String?) {
            if audioID != lastAudioID {
                lastAudioID = audioID
                if let audioID, let raw = audioID.split(separator: "-").last, let idx = Int32(raw) {
                    vlcPlayer.currentAudioTrackIndex = idx
                }
            }
            if subtitleID != lastSubtitleID {
                lastSubtitleID = subtitleID
                if let subtitleID, let raw = subtitleID.split(separator: "-").last, let idx = Int32(raw) {
                    vlcPlayer.currentVideoSubTitleIndex = idx
                } else {
                    vlcPlayer.currentVideoSubTitleIndex = -1
                }
            }
        }

        func teardown() {
            monitorTimer?.invalidate()
            monitorTimer = nil
            vlcPlayer.stop()
        }
    }
}
#endif

// MARK: - Audio & Subtitle Track Sheet

struct TrackSelectionSheet: View {
    @Environment(\.dismiss) private var dismiss
    let audioTracks: [PlayerTrack]
    let subtitleTracks: [PlayerTrack]
    @Binding var selectedAudioID: String?
    @Binding var selectedSubtitleID: String?

    var body: some View {
        NavigationStack {
            List {
                Section("Audio Tracks") {
                    if audioTracks.isEmpty {
                        Text("Default stream audio active")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(audioTracks) { track in
                            Button {
                                selectedAudioID = track.id
                                dismiss()
                            } label: {
                                HStack {
                                    Text(track.name)
                                    Spacer()
                                    if selectedAudioID == track.id {
                                        Image(systemName: "checkmark").foregroundStyle(FjordTheme.electricBlue)
                                    }
                                }
                            }
                        }
                    }
                }

                Section("Subtitles / Captions") {
                    Button {
                        selectedSubtitleID = nil
                        dismiss()
                    } label: {
                        HStack {
                            Text("Off")
                            Spacer()
                            if selectedSubtitleID == nil {
                                Image(systemName: "checkmark").foregroundStyle(FjordTheme.electricBlue)
                            }
                        }
                    }
                    ForEach(subtitleTracks) { track in
                        Button {
                            selectedSubtitleID = track.id
                            dismiss()
                        } label: {
                            HStack {
                                Text(track.name)
                                Spacer()
                                if selectedSubtitleID == track.id {
                                    Image(systemName: "checkmark").foregroundStyle(FjordTheme.electricBlue)
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Audio & Subtitles")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

// MARK: - 2-Screen & 4-Screen Quad Multi-View Player

struct MultiViewPlayerView: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) private var dismiss
    @State private var isQuadMode: Bool = false
    @State private var focusedSlot: Int = 0
    @State private var pickerSlot: Int?
    @State private var searchText: String = ""
    @State private var searchResults: [Channel] = []
    @State private var reloadTokens: [UUID] = [UUID(), UUID(), UUID(), UUID()]

    var body: some View {
        GeometryReader { geo in
            let isLandscape = geo.size.width > geo.size.height

            ZStack {
                FjordTheme.canvas.ignoresSafeArea()

                VStack(spacing: 8) {
                    HStack(spacing: 10) {
                        Button {
                            appState.isMultiViewPresented = false
                            dismiss()
                        } label: {
                            Label("Close", systemImage: "xmark.circle.fill")
                                .font(.caption.bold())
                                .foregroundStyle(.white)
                                .padding(.horizontal, 11)
                                .padding(.vertical, 6)
                                .background(FjordTheme.cardElevated, in: Capsule())
                        }
                        .buttonStyle(.plain)

                        Spacer()

                        Text(isQuadMode ? "QUAD 4-SCREEN" : "DUAL 2-SCREEN")
                            .font(.caption2.bold())
                            .tracking(1.2)
                            .foregroundStyle(FjordTheme.iceCyan)

                        Spacer()

                        // Toggle 2-Screen vs 4-Screen Quad Grid
                        Button {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                isQuadMode.toggle()
                                if !isQuadMode && focusedSlot > 1 { focusedSlot = 0 }
                            }
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: isQuadMode ? "rectangle.split.2x1.fill" : "rectangle.split.2x2.fill")
                                Text(isQuadMode ? "2x" : "4x")
                            }
                            .font(.caption.bold())
                            .foregroundStyle(.white)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(Color.white.opacity(0.22), in: Capsule())
                        }
                        .buttonStyle(.plain)

                        Button {
                            let temp = appState.multiViewChannels[0]
                            appState.multiViewChannels[0] = appState.multiViewChannels[1]
                            appState.multiViewChannels[1] = temp
                            appState.activeChannel = appState.multiViewChannels[0]
                            appState.secondaryChannel = appState.multiViewChannels[1]
                        } label: {
                            Image(systemName: "arrow.left.arrow.right")
                                .font(.caption.bold())
                                .foregroundStyle(.white)
                                .frame(width: 32, height: 32)
                                .background(FjordTheme.cardElevated, in: Circle())
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal)
                    .padding(.top, 8)

                    if isQuadMode {
                        VStack(spacing: 6) {
                            HStack(spacing: 6) {
                                slotView(slot: 0)
                                slotView(slot: 1)
                            }
                            HStack(spacing: 6) {
                                slotView(slot: 2)
                                slotView(slot: 3)
                            }
                        }
                        .padding(.horizontal, 6)
                        .padding(.bottom, 8)
                    } else if isLandscape {
                        HStack(spacing: 8) {
                            slotView(slot: 0)
                            slotView(slot: 1)
                        }
                        .padding(.horizontal, 8)
                        .padding(.bottom, 8)
                    } else {
                        VStack(spacing: 8) {
                            slotView(slot: 0)
                            slotView(slot: 1)
                        }
                        .padding(.horizontal, 8)
                        .padding(.bottom, 8)
                    }
                }
            }
        }
        .onAppear {
            if appState.multiViewChannels[0] == nil {
                appState.multiViewChannels[0] = appState.activeChannel
            }
            if appState.multiViewChannels[1] == nil {
                appState.multiViewChannels[1] = appState.secondaryChannel
            }
            if appState.multiViewChannels[2] != nil || appState.multiViewChannels[3] != nil {
                isQuadMode = true
            }
        }
        .sheet(isPresented: Binding(get: { pickerSlot != nil }, set: { if !$0 { pickerSlot = nil } })) {
            NavigationStack {
                List(searchText.isEmpty ? Array(appState.filteredChannels.prefix(80)) : searchResults) { channel in
                    Button {
                        if let slot = pickerSlot, slot >= 0, slot < 4 {
                            appState.multiViewChannels[slot] = channel
                            if slot == 0 { appState.activeChannel = channel }
                            if slot == 1 { appState.secondaryChannel = channel }
                            reloadTokens[slot] = UUID()
                        }
                        pickerSlot = nil
                    } label: {
                        VStack(alignment: .leading) {
                            Text(appState.displayName(for: channel))
                                .foregroundStyle(.white)
                            Text(channel.group)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .searchable(text: $searchText, prompt: "Search channels...")
                .task(id: searchText) {
                    try? await Task.sleep(nanoseconds: 150_000_000)
                    searchResults = await appState.searchChannelsAsync(query: searchText, limit: 80)
                }
                .navigationTitle("Pick Screen \((pickerSlot ?? 0) + 1) Channel")
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") { pickerSlot = nil }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func slotView(slot: Int) -> some View {
        let channel = appState.multiViewChannels[slot]
        let isFocused = focusedSlot == slot
        ZStack(alignment: .topLeading) {
            Color.black

            if let channel {
                DualEnginePlayerSurface(
                    channel: channel,
                    engine: appState.resolvedEngine(for: channel),
                    aspectMode: appState.defaultAspectMode,
                    isMuted: !isFocused,
                    reloadToken: reloadTokens[slot],
                    showsNativeControls: false
                )
            } else {
                VStack(spacing: 8) {
                    Image(systemName: "plus.tv")
                        .font(isQuadMode ? .title2 : .largeTitle)
                        .foregroundStyle(FjordTheme.electricBlue)
                    Text("Pick Screen \(slot + 1)")
                        .font(.caption.bold())
                        .foregroundStyle(.white)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(Rectangle())
                .onTapGesture { pickerSlot = slot }
            }

            HStack(spacing: 4) {
                HStack(spacing: 4) {
                    Image(systemName: isFocused ? "speaker.wave.2.fill" : "speaker.slash.fill")
                        .font(.caption2)
                        .foregroundStyle(isFocused ? FjordTheme.iceCyan : Color.secondary)
                    Text(channel.map { appState.displayName(for: $0) } ?? "Screen \(slot + 1)")
                        .font(.caption2.bold())
                        .foregroundStyle(.white)
                        .lineLimit(1)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(.ultraThinMaterial, in: Capsule())

                Spacer()

                Button {
                    pickerSlot = slot
                } label: {
                    Text("Pick")
                        .font(.caption2.bold())
                        .foregroundStyle(.white)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(FjordTheme.electricBlue.opacity(0.85), in: Capsule())
                }
                .buttonStyle(.plain)
            }
            .padding(6)
        }
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(isFocused ? FjordTheme.electricBlue : FjordTheme.border, lineWidth: isFocused ? 2 : 1)
        )
        .onTapGesture {
            focusedSlot = slot
        }
    }
}
