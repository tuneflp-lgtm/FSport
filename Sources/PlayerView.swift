import SwiftUI
import UIKit
import AVKit
import AVFoundation
#if canImport(MobileVLCKit)
import MobileVLCKit
#endif

// MARK: - Fullscreen Player

struct PlayerView: View {
    @EnvironmentObject var appState: AppState
    let channel: Channel

    @State private var activeEngine: PlayerEngine = .avplayer
    @State private var aspectMode: VideoAspectMode = .fit
    @State private var isMuted: Bool = false
    @State private var showControls: Bool = true
    @State private var reloadToken: UUID = UUID()
    @State private var audioTracks: [PlayerTrack] = []
    @State private var subtitleTracks: [PlayerTrack] = []
    @State private var selectedAudioTrackID: String?
    @State private var selectedSubtitleTrackID: String?
    @State private var showTracksSheet: Bool = false
    @State private var statusMessage: String?

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            DualEnginePlayerSurface(
                channel: channel,
                engine: activeEngine,
                aspectMode: aspectMode,
                isMuted: isMuted,
                reloadToken: reloadToken,
                selectedAudioTrackID: selectedAudioTrackID,
                selectedSubtitleTrackID: selectedSubtitleTrackID,
                showsNativeControls: activeEngine == .avplayer,
                onTracksLoaded: { audio, subs in
                    audioTracks = audio
                    subtitleTracks = subs
                },
                onStatusChange: { msg in
                    statusMessage = msg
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
                    // Top bar
                    HStack(spacing: 10) {
                        Button {
                            appState.isPlayerExpanded = false
                        } label: {
                            Image(systemName: "chevron.down")
                                .font(.headline.bold())
                                .foregroundStyle(.white)
                                .frame(width: 38, height: 38)
                                .background(.ultraThinMaterial, in: Circle())
                        }
                        .buttonStyle(.plain)

                        VStack(alignment: .leading, spacing: 2) {
                            Text(channel.displayName(clean: appState.cleanChannelNames))
                                .font(.headline)
                                .foregroundStyle(.white)
                                .lineLimit(1)
                            HStack(spacing: 6) {
                                Text(channel.group)
                                    .font(.caption2)
                                    .foregroundStyle(Color.white.opacity(0.75))
                                if let statusMessage {
                                    Text("• \(statusMessage)")
                                        .font(.caption2.bold())
                                        .foregroundStyle(FjordTheme.iceCyan)
                                }
                            }
                        }

                        Spacer()

                        // Engine Switcher (AVPlayer <-> VLCKit)
                        Button {
                            activeEngine = (activeEngine == .vlc) ? .avplayer : .vlc
                            reloadToken = UUID()
                        } label: {
                            Text(activeEngine == .vlc ? "VLC" : "AVP")
                                .font(.caption.bold())
                                .foregroundStyle(.white)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(FjordTheme.electricBlue.opacity(0.85), in: Capsule())
                        }
                        .buttonStyle(.plain)

                        // Aspect Ratio Cycle
                        Button {
                            let all = VideoAspectMode.allCases
                            if let idx = all.firstIndex(of: aspectMode) {
                                aspectMode = all[(idx + 1) % all.count]
                            }
                        } label: {
                            Text(aspectMode.rawValue)
                                .font(.caption.bold())
                                .foregroundStyle(.white)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(.ultraThinMaterial, in: Capsule())
                        }
                        .buttonStyle(.plain)

                        // Audio / Subtitles Picker
                        Button {
                            showTracksSheet = true
                        } label: {
                            Image(systemName: "captions.bubble.fill")
                                .font(.subheadline)
                                .foregroundStyle(.white)
                                .frame(width: 36, height: 36)
                                .background(.ultraThinMaterial, in: Circle())
                        }
                        .buttonStyle(.plain)

                        // Multi-View + External Player Menu
                        Menu {
                            Button {
                                reloadToken = UUID()
                            } label: {
                                Label("Reconnect Stream", systemImage: "arrow.clockwise")
                            }
                            Button {
                                appState.isPlayerExpanded = false
                                appState.isMultiViewPresented = true
                            } label: {
                                Label("Open in 2-Screen Multi-View", systemImage: "rectangle.split.2x1")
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
                                .font(.subheadline.bold())
                                .foregroundStyle(.white)
                                .frame(width: 36, height: 36)
                                .background(.ultraThinMaterial, in: Circle())
                        }
                    }
                    .padding()
                    .background(
                        LinearGradient(colors: [Color.black.opacity(0.75), Color.clear], startPoint: .top, endPoint: .bottom)
                    )

                    Spacer()
                }
            }
        }
        .gesture(
            DragGesture(minimumDistance: 40)
                .onEnded { value in
                    if value.translation.height > 80 {
                        appState.isPlayerExpanded = false
                    }
                }
        )
        .onAppear {
            activeEngine = appState.resolvedEngine(for: channel)
            aspectMode = appState.defaultAspectMode
        }
        .onChange(of: channel.id) { _, _ in
            activeEngine = appState.resolvedEngine(for: channel)
            selectedAudioTrackID = nil
            selectedSubtitleTrackID = nil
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
    }
}

// MARK: - Reusable Inline / Multi-View Dual Engine Surface

struct DualEnginePlayerSurface: View {
    @EnvironmentObject var appState: AppState
    let channel: Channel
    let engine: PlayerEngine
    let aspectMode: VideoAspectMode
    let isMuted: Bool
    let reloadToken: UUID
    var selectedAudioTrackID: String? = nil
    var selectedSubtitleTrackID: String? = nil
    var showsNativeControls: Bool = false
    var onTracksLoaded: (([PlayerTrack], [PlayerTrack]) -> Void)? = nil
    var onStatusChange: ((String?) -> Void)? = nil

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
                    reloadToken: reloadToken,
                    selectedAudioTrackID: selectedAudioTrackID,
                    selectedSubtitleTrackID: selectedSubtitleTrackID,
                    onTracksLoaded: onTracksLoaded,
                    onStatusChange: onStatusChange
                )
                #else
                AVPlayerRepresentable(
                    url: channel.streamURL,
                    userAgent: channel.userAgent ?? "",
                    bufferSeconds: Double(appState.bufferPreset.rawValue),
                    minimizeStalling: appState.minimizeStalling,
                    bufferWhilePaused: appState.bufferWhilePaused,
                    autoReconnectSeconds: appState.autoReconnectSeconds,
                    aspectMode: aspectMode,
                    isMuted: isMuted,
                    showsPlaybackControls: showsNativeControls,
                    reloadToken: reloadToken,
                    selectedAudioTrackID: selectedAudioTrackID,
                    selectedSubtitleTrackID: selectedSubtitleTrackID,
                    onTracksLoaded: onTracksLoaded,
                    onStatusChange: onStatusChange
                )
                #endif
            } else {
                AVPlayerRepresentable(
                    url: channel.streamURL,
                    userAgent: channel.userAgent ?? "",
                    bufferSeconds: Double(appState.bufferPreset.rawValue),
                    minimizeStalling: appState.minimizeStalling,
                    bufferWhilePaused: appState.bufferWhilePaused,
                    autoReconnectSeconds: appState.autoReconnectSeconds,
                    aspectMode: aspectMode,
                    isMuted: isMuted,
                    showsPlaybackControls: showsNativeControls,
                    reloadToken: reloadToken,
                    selectedAudioTrackID: selectedAudioTrackID,
                    selectedSubtitleTrackID: selectedSubtitleTrackID,
                    onTracksLoaded: onTracksLoaded,
                    onStatusChange: onStatusChange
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

// MARK: - Native AVPlayerViewController Representable (PiP + Buffer + Auto-Reconnect + Tracks)

struct AVPlayerRepresentable: UIViewControllerRepresentable {
    let url: URL
    let userAgent: String
    let bufferSeconds: Double
    let minimizeStalling: Bool
    let bufferWhilePaused: Bool
    let autoReconnectSeconds: Int
    let aspectMode: VideoAspectMode
    let isMuted: Bool
    let showsPlaybackControls: Bool
    let reloadToken: UUID
    let selectedAudioTrackID: String?
    let selectedSubtitleTrackID: String?
    let onTracksLoaded: (([PlayerTrack], [PlayerTrack]) -> Void)?
    let onStatusChange: ((String?) -> Void)?

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIViewController(context: Context) -> AVPlayerViewController {
        let controller = AVPlayerViewController()
        controller.allowsPictureInPicturePlayback = true
        controller.canStartPictureInPictureAutomaticallyFromInline = true
        controller.showsPlaybackControls = showsPlaybackControls
        controller.view.backgroundColor = .black
        context.coordinator.controller = controller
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
            onStatusChange: onStatusChange
        )
        return controller
    }

    func updateUIViewController(_ uiViewController: AVPlayerViewController, context: Context) {
        uiViewController.showsPlaybackControls = showsPlaybackControls
        switch aspectMode {
        case .fit: uiViewController.videoGravity = .resizeAspect
        case .fill: uiViewController.videoGravity = .resizeAspectFill
        case .wide16x9: uiViewController.videoGravity = .resize
        }
        context.coordinator.player?.isMuted = isMuted
        context.coordinator.applySelectedTracks(audioID: selectedAudioTrackID, subtitleID: selectedSubtitleTrackID)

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
                onStatusChange: onStatusChange
            )
        }
    }

    static func dismantleUIViewController(_ uiViewController: AVPlayerViewController, coordinator: Coordinator) {
        coordinator.teardown()
    }

    final class Coordinator {
        weak var controller: AVPlayerViewController?
        var player: AVPlayer?
        var currentURL: URL?
        var currentReloadToken: UUID?
        private var stallTimer: Timer?
        private var stallElapsed: Int = 0
        private var audibleGroup: AVMediaSelectionGroup?
        private var legibleGroup: AVMediaSelectionGroup?
        private var lastAudioID: String?
        private var lastSubtitleID: String?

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
            onStatusChange: ((String?) -> Void)?
        ) {
            stallTimer?.invalidate()
            stallElapsed = 0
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
            controller?.player = avPlayer
            avPlayer.play()

            DispatchQueue.main.async { onStatusChange?("Buffering...") }

            Task { [weak self] in
                let audioGroup = try? await asset.loadMediaSelectionGroup(for: .audible)
                let subGroup = try? await asset.loadMediaSelectionGroup(for: .legible)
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
                }
            }

            if autoReconnectSeconds > 0 {
                stallTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
                    guard let self, let av = self.player, let currentItem = av.currentItem else { return }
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

        func teardown() {
            stallTimer?.invalidate()
            stallTimer = nil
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
    let reloadToken: UUID
    let selectedAudioTrackID: String?
    let selectedSubtitleTrackID: String?
    let onTracksLoaded: (([PlayerTrack], [PlayerTrack]) -> Void)?
    let onStatusChange: ((String?) -> Void)?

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
            onStatusChange: onStatusChange
        )
        return view
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        context.coordinator.setMuted(isMuted)
        context.coordinator.applySelectedTracks(audioID: selectedAudioTrackID, subtitleID: selectedSubtitleTrackID)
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
                onStatusChange: onStatusChange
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

        func loadStream(
            url: URL,
            userAgent: String,
            bufferMilliseconds: Int,
            proxyURL: String?,
            autoReconnectSeconds: Int,
            isMuted: Bool,
            reloadToken: UUID,
            onTracksLoaded: (([PlayerTrack], [PlayerTrack]) -> Void)?,
            onStatusChange: ((String?) -> Void)?
        ) {
            monitorTimer?.invalidate()
            stallElapsed = 0
            tracksReported = false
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
                let state = self.vlcPlayer.state
                if state == .playing {
                    self.stallElapsed = 0
                    DispatchQueue.main.async { onStatusChange?(nil) }
                    if !self.tracksReported {
                        self.tracksReported = true
                        self.reportTracks(onTracksLoaded: onTracksLoaded)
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

        private func reportTracks(onTracksLoaded: (([PlayerTrack], [PlayerTrack]) -> Void)?) {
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

            DispatchQueue.main.async {
                onTracksLoaded?(audioTracks, subTracks)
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

// MARK: - 2-Screen Multi-View Player

struct MultiViewPlayerView: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) private var dismiss
    @State private var focusedSlot: Int = 1
    @State private var pickerSlot: Int?
    @State private var searchText: String = ""
    @State private var reload1 = UUID()
    @State private var reload2 = UUID()

    var body: some View {
        GeometryReader { geo in
            let isLandscape = geo.size.width > geo.size.height

            ZStack {
                FjordTheme.canvas.ignoresSafeArea()

                VStack(spacing: 8) {
                    HStack {
                        Button {
                            appState.isMultiViewPresented = false
                            dismiss()
                        } label: {
                            Label("Close", systemImage: "xmark.circle.fill")
                                .font(.subheadline.bold())
                                .foregroundStyle(.white)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(FjordTheme.cardElevated, in: Capsule())
                        }
                        .buttonStyle(.plain)

                        Spacer()

                        Text("MULTI-VIEW (TAP SCREEN FOR AUDIO)")
                            .font(.caption2.bold())
                            .tracking(1.2)
                            .foregroundStyle(FjordTheme.iceCyan)

                        Spacer()

                        Button {
                            let temp = appState.activeChannel
                            appState.activeChannel = appState.secondaryChannel
                            appState.secondaryChannel = temp
                        } label: {
                            Image(systemName: "arrow.left.arrow.right")
                                .font(.subheadline.bold())
                                .foregroundStyle(.white)
                                .frame(width: 34, height: 34)
                                .background(FjordTheme.cardElevated, in: Circle())
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal)
                    .padding(.top, 8)

                    if isLandscape {
                        HStack(spacing: 8) {
                            slotView(slot: 1, channel: appState.activeChannel, reload: reload1)
                            slotView(slot: 2, channel: appState.secondaryChannel, reload: reload2)
                        }
                        .padding(.horizontal, 8)
                        .padding(.bottom, 8)
                    } else {
                        VStack(spacing: 8) {
                            slotView(slot: 1, channel: appState.activeChannel, reload: reload1)
                            slotView(slot: 2, channel: appState.secondaryChannel, reload: reload2)
                        }
                        .padding(.horizontal, 8)
                        .padding(.bottom, 8)
                    }
                }
            }
        }
        .sheet(isPresented: Binding(get: { pickerSlot != nil }, set: { if !$0 { pickerSlot = nil } })) {
            NavigationStack {
                List(Array(appState.filteredChannels.filter {
                    searchText.isEmpty ||
                    $0.name.localizedCaseInsensitiveContains(searchText) ||
                    $0.group.localizedCaseInsensitiveContains(searchText)
                }.prefix(80))) { channel in
                    Button {
                        if pickerSlot == 1 {
                            appState.activeChannel = channel
                            reload1 = UUID()
                        } else {
                            appState.secondaryChannel = channel
                            reload2 = UUID()
                        }
                        pickerSlot = nil
                    } label: {
                        VStack(alignment: .leading) {
                            Text(channel.displayName(clean: appState.cleanChannelNames))
                                .foregroundStyle(.white)
                            Text(channel.group)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .searchable(text: $searchText, prompt: "Search channels...")
                .navigationTitle("Pick Screen \(pickerSlot ?? 1) Channel")
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") { pickerSlot = nil }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func slotView(slot: Int, channel: Channel?, reload: UUID) -> some View {
        let isFocused = focusedSlot == slot
        ZStack(alignment: .topLeading) {
            Color.black

            if let channel {
                DualEnginePlayerSurface(
                    channel: channel,
                    engine: appState.resolvedEngine(for: channel),
                    aspectMode: appState.defaultAspectMode,
                    isMuted: !isFocused,
                    reloadToken: reload,
                    showsNativeControls: false
                )
            } else {
                VStack(spacing: 10) {
                    Image(systemName: "plus.tv")
                        .font(.largeTitle)
                        .foregroundStyle(FjordTheme.electricBlue)
                    Text("Tap to Pick Channel \(slot)")
                        .font(.subheadline.bold())
                        .foregroundStyle(.white)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(Rectangle())
                .onTapGesture { pickerSlot = slot }
            }

            HStack {
                HStack(spacing: 6) {
                    Image(systemName: isFocused ? "speaker.wave.2.fill" : "speaker.slash.fill")
                        .font(.caption2)
                        .foregroundStyle(isFocused ? FjordTheme.iceCyan : Color.secondary)
                    Text(channel?.displayName(clean: appState.cleanChannelNames) ?? "Screen \(slot)")
                        .font(.caption.bold())
                        .foregroundStyle(.white)
                        .lineLimit(1)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(.ultraThinMaterial, in: Capsule())

                Spacer()

                Button {
                    pickerSlot = slot
                } label: {
                    Text("Change")
                        .font(.caption2.bold())
                        .foregroundStyle(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(FjordTheme.electricBlue.opacity(0.85), in: Capsule())
                }
                .buttonStyle(.plain)
            }
            .padding(8)
        }
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(isFocused ? FjordTheme.electricBlue : FjordTheme.border, lineWidth: isFocused ? 2 : 1)
        )
        .onTapGesture {
            focusedSlot = slot
        }
    }
}
