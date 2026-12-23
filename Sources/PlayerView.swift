import SwiftUI
import UIKit
import AVKit
import AVFoundation
import CoreMedia

// MARK: - AirPlay Route Picker Button

struct AirPlayRoutePickerButton: UIViewRepresentable {
    var accent: UIColor = UIColor(red: 0.16, green: 0.80, blue: 0.44, alpha: 1.0)

    func makeUIView(context: Context) -> AVRoutePickerView {
        let picker = AVRoutePickerView()
        picker.activeTintColor = accent
        picker.tintColor = .white
        picker.prioritizesVideoDevices = true
        return picker
    }

    func updateUIView(_ uiView: AVRoutePickerView, context: Context) {
        uiView.activeTintColor = accent
    }
}

// MARK: - Persistent AVPlayerLayer Container View

final class PiPPlayerContainerView: UIView {
    override class var layerClass: AnyClass {
        AVPlayerLayer.self
    }

    var playerLayer: AVPlayerLayer {
        layer as! AVPlayerLayer
    }
}

// MARK: - Single Shared Persistent AVPlayer Session (Zero Cut / Zero Re-Buffer Across Fullscreen, In-App PiP & Inline)

@MainActor
final class PlaybackController: NSObject, ObservableObject, AVPictureInPictureControllerDelegate {
    static let shared = PlaybackController()

    let player: AVPlayer = AVPlayer()
    let playerView: PiPPlayerContainerView = PiPPlayerContainerView()
    private var pipController: AVPictureInPictureController?

    @Published private(set) var currentChannelID: String?
    @Published var isPaused: Bool = false
    @Published var isMuted: Bool = false {
        didSet { player.isMuted = isMuted }
    }
    @Published var aspectMode: VideoAspectMode = .fit {
        didSet { applyAspectMode() }
    }
    @Published private(set) var statusMessage: String? = nil
    @Published private(set) var isSystemPiPActive: Bool = false
    @Published private(set) var techInfo: StreamTechInfo = StreamTechInfo()
    @Published private(set) var audioTracks: [PlayerTrack] = []
    @Published private(set) var subtitleTracks: [PlayerTrack] = []
    @Published var selectedAudioTrackID: String? {
        didSet { applySelectedTracks() }
    }
    @Published var selectedSubtitleTrackID: String? {
        didSet { applySelectedTracks() }
    }

    var onRestorePlayerUI: (() -> Void)?

    private var audibleGroup: AVMediaSelectionGroup?
    private var legibleGroup: AVMediaSelectionGroup?
    private var stallTimer: Timer?
    private var stallElapsed: Int = 0
    private var lastURL: URL?
    private var lastUserAgent: String = ""
    private var lastBufferSeconds: Double = 10
    private var lastMinimizeStalling: Bool = true
    private var lastBufferWhilePaused: Bool = true
    private var lastAutoReconnectSeconds: Int = 8
    private var lastQualityCap: StreamQualityCap = .max
    private var cushionUpgradeTask: Task<Void, Never>?
    private var stallObserver: NSObjectProtocol?
    private var liveEdgeRecoveryAttempted: Bool = false

    private override init() {
        super.init()
        playerView.backgroundColor = .black
        playerView.playerLayer.player = player
        playerView.playerLayer.videoGravity = .resizeAspect

        if AVPictureInPictureController.isPictureInPictureSupported() {
            let pip = AVPictureInPictureController(playerLayer: playerView.playerLayer)
            pip?.delegate = self
            pip?.canStartPictureInPictureAutomaticallyFromInline = true
            self.pipController = pip
        }

        // Carry live video (including In-App PiP!) out into System PiP automatically when leaving the app
        NotificationCenter.default.addObserver(
            forName: UIApplication.willResignActiveNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.startSystemPiPForBackgroundIfNeeded()
            }
        }
    }

    func refreshAutoPiPRegistration() {
        pipController?.canStartPictureInPictureAutomaticallyFromInline = true
    }

    func startSystemPiPForBackgroundIfNeeded() {
        guard currentChannelID != nil, !isPaused, player.currentItem != nil else { return }
        guard let pip = pipController else { return }
        pip.canStartPictureInPictureAutomaticallyFromInline = true
        if !pip.isPictureInPictureActive && pip.isPictureInPicturePossible {
            pip.startPictureInPicture()
        }
    }

    func load(
        channel: Channel,
        bufferSeconds: Double,
        minimizeStalling: Bool,
        bufferWhilePaused: Bool,
        autoReconnectSeconds: Int,
        aspectMode: VideoAspectMode,
        qualityCap: StreamQualityCap = .max,
        forceReload: Bool = false
    ) {
        if !forceReload && currentChannelID == channel.id && player.currentItem != nil {
            if !isPaused { player.play() }
            return
        }

        currentChannelID = channel.id
        lastURL = channel.streamURL
        lastUserAgent = channel.userAgent ?? ""
        lastBufferSeconds = bufferSeconds
        lastMinimizeStalling = minimizeStalling
        lastBufferWhilePaused = bufferWhilePaused
        lastAutoReconnectSeconds = autoReconnectSeconds
        lastQualityCap = qualityCap
        self.aspectMode = aspectMode

        cushionUpgradeTask?.cancel()
        if let obs = stallObserver { NotificationCenter.default.removeObserver(obs) }
        liveEdgeRecoveryAttempted = false
        stallTimer?.invalidate()
        stallElapsed = 0
        isPaused = false
        selectedAudioTrackID = nil
        selectedSubtitleTrackID = nil
        techInfo = StreamTechInfo()
        statusMessage = "Buffering..."

        var options: [String: Any] = [:]
        if !lastUserAgent.isEmpty {
            options["AVURLAssetHTTPHeaderFieldsKey"] = ["User-Agent": lastUserAgent]
        }
        let asset = AVURLAsset(url: channel.streamURL, options: options)
        let item = AVPlayerItem(asset: asset)
        // Two-stage buffering: fast 2s first-frame start, then upgrade to deep cushion once playing
        item.preferredForwardBufferDuration = bufferSeconds > 0 ? min(2.0, bufferSeconds) : 0
        item.canUseNetworkResourcesForLiveStreamingWhilePaused = bufferWhilePaused
        item.startsOnFirstEligibleVariant = true
        applyQualityCap(to: item, cap: qualityCap)

        player.automaticallyWaitsToMinimizeStalling = minimizeStalling
        player.isMuted = isMuted
        player.replaceCurrentItem(with: item)
        player.play()

        stallObserver = NotificationCenter.default.addObserver(
            forName: .AVPlayerItemPlaybackStalled,
            object: item,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.attemptLiveEdgeRecovery()
            }
        }

        if bufferSeconds > 2.0 {
            cushionUpgradeTask = Task { [weak self, weak item] in
                try? await Task.sleep(nanoseconds: 3_000_000_000)
                guard !Task.isCancelled, let self, let item else { return }
                if self.player.timeControlStatus == .playing {
                    item.preferredForwardBufferDuration = bufferSeconds
                }
            }
        }

        inspectTracksAndTech(for: asset, channelID: channel.id)
        startStallMonitor(url: channel.streamURL, options: options)
    }

    func reconnect() {
        guard let url = lastURL else { return }
        stallTimer?.invalidate()
        stallElapsed = 0
        statusMessage = "Reconnecting..."
        var options: [String: Any] = [:]
        if !lastUserAgent.isEmpty {
            options["AVURLAssetHTTPHeaderFieldsKey"] = ["User-Agent": lastUserAgent]
        }
        let asset = AVURLAsset(url: url, options: options)
        let item = AVPlayerItem(asset: asset)
        item.preferredForwardBufferDuration = lastBufferSeconds
        item.canUseNetworkResourcesForLiveStreamingWhilePaused = lastBufferWhilePaused
        player.replaceCurrentItem(with: item)
        player.play()
        isPaused = false
        startStallMonitor(url: url, options: options)
    }

    func togglePlayPause() {
        isPaused.toggle()
        if isPaused {
            player.pause()
        } else {
            player.play()
        }
    }

    func seekBy(seconds: Double) {
        let current = player.currentTime()
        guard current.isNumeric else { return }
        let targetSec = max(0, CMTimeGetSeconds(current) + seconds)
        player.seek(to: CMTime(seconds: targetSec, preferredTimescale: 600))
    }

    func setAspectMode(_ mode: VideoAspectMode) {
        aspectMode = mode
    }

    private func applyAspectMode() {
        switch aspectMode {
        case .fit: playerView.playerLayer.videoGravity = .resizeAspect
        case .fill: playerView.playerLayer.videoGravity = .resizeAspectFill
        case .wide16x9: playerView.playerLayer.videoGravity = .resize
        }
    }

    func toggleSystemPiP() {
        guard let pip = pipController else { return }
        if pip.isPictureInPictureActive {
            pip.stopPictureInPicture()
        } else if pip.isPictureInPicturePossible {
            pip.startPictureInPicture()
        } else {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
                guard let pip = self?.pipController, pip.isPictureInPicturePossible, !pip.isPictureInPictureActive else { return }
                pip.startPictureInPicture()
            }
        }
    }

    func stopSystemPiP() {
        if pipController?.isPictureInPictureActive == true {
            pipController?.stopPictureInPicture()
        }
    }

    private func applyQualityCap(to item: AVPlayerItem, cap: StreamQualityCap) {
        if cap == .max {
            item.preferredMaximumResolution = .zero
            item.preferredPeakBitRate = 0
        } else {
            item.preferredMaximumResolution = cap.maxResolution
            item.preferredPeakBitRate = cap.peakBitRate
        }
    }

    private func attemptLiveEdgeRecovery() {
        guard !liveEdgeRecoveryAttempted, let item = player.currentItem else { return }
        liveEdgeRecoveryAttempted = true
        if let range = item.seekableTimeRanges.last?.timeRangeValue, range.duration.isNumeric {
            let edge = CMTimeAdd(range.start, range.duration)
            let target = CMTimeSubtract(edge, CMTime(seconds: 1.5, preferredTimescale: 600))
            if target.isNumeric && CMTimeGetSeconds(target) > 0 {
                statusMessage = "Syncing live edge..."
                player.seek(to: target, toleranceBefore: .zero, toleranceAfter: .zero) { [weak self] _ in
                    Task { @MainActor [weak self] in
                        self?.player.play()
                        self?.statusMessage = nil
                    }
                }
            }
        }
    }

    func streamHealthSummary() -> String {
        guard let item = player.currentItem,
              let event = item.accessLog()?.events.last else {
            return "Buffer target: \(Int(lastBufferSeconds))s • Cap: \(lastQualityCap.rawValue)"
        }
        let mbps = event.indicatedBitrate > 0 ? String(format: "%.1f Mbps", event.indicatedBitrate / 1_000_000) : "Auto"
        let bufSec = event.segmentsDownloadedDuration > 0 ? String(format: "%.0fs", event.segmentsDownloadedDuration) : "\(Int(lastBufferSeconds))s"
        return "\(mbps) • Cushion: \(bufSec) • Drops: \(event.numberOfStalls)"
    }

    func stop() {
        cushionUpgradeTask?.cancel()
        if let obs = stallObserver { NotificationCenter.default.removeObserver(obs); stallObserver = nil }
        stallTimer?.invalidate()
        stallTimer = nil
        stopSystemPiP()
        player.pause()
        player.replaceCurrentItem(with: nil)
        currentChannelID = nil
        statusMessage = nil
        isPaused = false
        techInfo = StreamTechInfo()
    }

    private func inspectTracksAndTech(for asset: AVURLAsset, channelID: String) {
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
                guard let self, self.currentChannelID == channelID else { return }
                self.audibleGroup = audioGroup
                self.legibleGroup = subGroup
                self.audioTracks = (audioGroup?.options ?? []).enumerated().map { idx, opt in
                    PlayerTrack(id: "av-a-\(idx)", index: Int32(idx), name: opt.displayName)
                }
                self.subtitleTracks = (subGroup?.options ?? []).enumerated().map { idx, opt in
                    PlayerTrack(id: "av-s-\(idx)", index: Int32(idx), name: opt.displayName)
                }
                self.techInfo = info
            }
        }
    }

    private func startStallMonitor(url: URL, options: [String: Any]) {
        guard lastAutoReconnectSeconds > 0 else { return }
        stallTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self, let currentItem = self.player.currentItem else { return }
                if self.isPaused { return }
                if currentItem.status == .failed {
                    self.stallElapsed += 2
                } else if self.player.timeControlStatus == .waitingToPlayAtSpecifiedRate {
                    self.stallElapsed += 1
                } else if self.player.timeControlStatus == .playing {
                    self.stallElapsed = 0
                    if self.statusMessage != nil { self.statusMessage = nil }
                    return
                }
                if self.stallElapsed >= self.lastAutoReconnectSeconds {
                    self.stallElapsed = 0
                    self.statusMessage = "Reconnecting..."
                    let freshAsset = AVURLAsset(url: url, options: options)
                    let freshItem = AVPlayerItem(asset: freshAsset)
                    freshItem.preferredForwardBufferDuration = self.lastBufferSeconds
                    freshItem.canUseNetworkResourcesForLiveStreamingWhilePaused = self.lastBufferWhilePaused
                    self.player.replaceCurrentItem(with: freshItem)
                    self.player.play()
                }
            }
        }
    }

    private func applySelectedTracks() {
        guard let item = player.currentItem else { return }
        if let group = audibleGroup, let audioID = selectedAudioTrackID,
           let idxStr = audioID.split(separator: "-").last,
           let idx = Int(idxStr), idx < group.options.count {
            item.select(group.options[idx], in: group)
        }
        if let group = legibleGroup {
            if let subID = selectedSubtitleTrackID,
               let idxStr = subID.split(separator: "-").last,
               let idx = Int(idxStr), idx < group.options.count {
                item.select(group.options[idx], in: group)
            } else {
                item.select(nil, in: group)
            }
        }
    }

    // MARK: - AVPictureInPictureControllerDelegate

    nonisolated func pictureInPictureControllerWillStartPictureInPicture(_ pictureInPictureController: AVPictureInPictureController) {
        Task { @MainActor in
            self.isSystemPiPActive = true
        }
    }

    nonisolated func pictureInPictureControllerDidStopPictureInPicture(_ pictureInPictureController: AVPictureInPictureController) {
        Task { @MainActor in
            self.isSystemPiPActive = false
        }
    }

    nonisolated func pictureInPictureController(
        _ pictureInPictureController: AVPictureInPictureController,
        restoreUserInterfaceForPictureInPictureStopWithCompletionHandler completionHandler: @escaping (Bool) -> Void
    ) {
        Task { @MainActor in
            self.isSystemPiPActive = false
            self.onRestorePlayerUI?()
            completionHandler(true)
        }
    }
}

// MARK: - Persistent Video Host (Reparents the ONE Live AVPlayerLayer — Zero Cut, Zero Re-Buffer!)

struct PersistentVideoHostView: UIViewRepresentable {
    var aspectMode: VideoAspectMode = .fit

    func makeUIView(context: Context) -> UIView {
        let host = UIView()
        host.backgroundColor = .black
        host.clipsToBounds = true
        attachSharedPlayer(to: host)
        return host
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        attachSharedPlayer(to: uiView)
        switch aspectMode {
        case .fit: PlaybackController.shared.playerView.playerLayer.videoGravity = .resizeAspect
        case .fill: PlaybackController.shared.playerView.playerLayer.videoGravity = .resizeAspectFill
        case .wide16x9: PlaybackController.shared.playerView.playerLayer.videoGravity = .resize
        }
    }

    private func attachSharedPlayer(to host: UIView) {
        let pv = PlaybackController.shared.playerView
        if pv.superview !== host {
            pv.removeFromSuperview()
            pv.translatesAutoresizingMaskIntoConstraints = false
            host.addSubview(pv)
            NSLayoutConstraint.activate([
                pv.leadingAnchor.constraint(equalTo: host.leadingAnchor),
                pv.trailingAnchor.constraint(equalTo: host.trailingAnchor),
                pv.topAnchor.constraint(equalTo: host.topAnchor),
                pv.bottomAnchor.constraint(equalTo: host.bottomAnchor)
            ])
            PlaybackController.shared.refreshAutoPiPRegistration()
        }
    }
}

// MARK: - Nuvio-Style Fullscreen Player Overlay (Zero-Crowding, Screen Lock, Bottom Full-Width Title & Utility Strip)

struct PlayerView: View {
    @EnvironmentObject var appState: AppState
    @ObservedObject private var playback = PlaybackController.shared
    @ObservedObject private var castManager = CastManager.shared
    let channel: Channel

    @State private var showControls: Bool = true
    @State private var isScreenLocked: Bool = false
    @State private var showTracksSheet: Bool = false
    @State private var showFeedsSheet: Bool = false

    private var primaryQualityTag: String? {
        let badges = playback.techInfo.badges(fallbackChannelName: channel.name)
        return badges.first
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            PersistentVideoHostView(aspectMode: playback.aspectMode)
                .ignoresSafeArea()
                .contentShape(Rectangle())
                .onTapGesture {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        showControls.toggle()
                    }
                }

            if showControls {
                if isScreenLocked {
                    // Screen Locked State — floating unlock button only
                    VStack {
                        HStack {
                            Spacer()
                            Button {
                                HapticsManager.light()
                                isScreenLocked = false
                            } label: {
                                HStack(spacing: 6) {
                                    Image(systemName: "lock.fill")
                                        .font(.system(size: 14, weight: .bold))
                                    Text("Unlock")
                                        .font(.system(size: 13, weight: .semibold))
                                }
                                .foregroundStyle(.white)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 9)
                                .background(Color.black.opacity(0.68), in: Capsule())
                                .overlay(Capsule().stroke(Color.white.opacity(0.25), lineWidth: 1))
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.horizontal, 18)
                        .padding(.top, 16)
                        Spacer()
                    }
                } else {
                    VStack(spacing: 0) {
                        // Top-Right Minimal 3-Button Cluster (Multi-View, Screen Lock, Back/Minimize)
                        HStack(spacing: 14) {
                            Spacer()

                            Button {
                                HapticsManager.light()
                                appState.isPlayerExpanded = false
                                appState.isInAppPiP = false
                                appState.isMultiViewPresented = true
                            } label: {
                                Image(systemName: "rectangle.split.2x2")
                                    .font(.system(size: 17, weight: .semibold))
                                    .foregroundStyle(.white)
                                    .frame(width: 38, height: 38)
                                    .background(Color.black.opacity(0.45), in: Circle())
                            }
                            .buttonStyle(.plain)

                            Button {
                                HapticsManager.light()
                                isScreenLocked = true
                            } label: {
                                Image(systemName: "lock.fill")
                                    .font(.system(size: 17, weight: .semibold))
                                    .foregroundStyle(.white)
                                    .frame(width: 38, height: 38)
                                    .background(Color.black.opacity(0.45), in: Circle())
                            }
                            .buttonStyle(.plain)

                            Button {
                                HapticsManager.light()
                                withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
                                    appState.isInAppPiP = true
                                    appState.isPlayerExpanded = false
                                }
                            } label: {
                                Image(systemName: "arrow.left")
                                    .font(.system(size: 18, weight: .bold))
                                    .foregroundStyle(.white)
                                    .frame(width: 38, height: 38)
                                    .background(Color.black.opacity(0.45), in: Circle())
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.horizontal, 16)
                        .padding(.top, 14)
                        .padding(.bottom, 10)
                        .background(
                            LinearGradient(colors: [Color.black.opacity(0.72), Color.clear], startPoint: .top, endPoint: .bottom)
                        )

                        Spacer()

                        // Center Playback Controls (-10s / Large Pause-Play / +10s)
                        HStack(spacing: 42) {
                            Button {
                                playback.seekBy(seconds: -10)
                            } label: {
                                Image(systemName: "gobackward.10")
                                    .font(.system(size: 26, weight: .semibold))
                                    .foregroundStyle(.white)
                                    .frame(width: 52, height: 52)
                                    .background(Color.black.opacity(0.38), in: Circle())
                            }
                            .buttonStyle(.plain)

                            Button {
                                playback.togglePlayPause()
                            } label: {
                                Image(systemName: playback.isPaused ? "play.fill" : "pause.fill")
                                    .font(.system(size: 34, weight: .bold))
                                    .foregroundStyle(.white)
                                    .frame(width: 70, height: 70)
                                    .background(Color.black.opacity(0.45), in: Circle())
                            }
                            .buttonStyle(.plain)

                            Button {
                                playback.seekBy(seconds: 10)
                            } label: {
                                Image(systemName: "goforward.10")
                                    .font(.system(size: 26, weight: .semibold))
                                    .foregroundStyle(.white)
                                    .frame(width: 52, height: 52)
                                    .background(Color.black.opacity(0.38), in: Circle())
                            }
                            .buttonStyle(.plain)
                        }

                        Spacer()

                        // Nuvio Bottom Stack: Full-Width Channel Title + Sleek Live Bar + Single-Row Utility Icons
                        VStack(alignment: .leading, spacing: 10) {
                            // Full-width channel name + quality tag + optional event/buffering subtitle
                            VStack(alignment: .leading, spacing: 3) {
                                HStack(alignment: .firstTextBaseline, spacing: 8) {
                                    Text(appState.displayName(for: channel).uppercased())
                                        .font(NuvioTypography.playerTitle)
                                        .foregroundStyle(.white)
                                        .lineLimit(1)

                                    if let tag = primaryQualityTag {
                                        Text(tag)
                                            .font(.system(size: 11, weight: .heavy))
                                            .tracking(1.0)
                                            .foregroundStyle(Color.white.opacity(0.9))
                                    }
                                }

                                HStack(spacing: 8) {
                                    if let ev = appState.activeEvent {
                                        Text("\(ev.awayTeam) vs \(ev.homeTeam)")
                                            .font(.system(size: 13, weight: .semibold))
                                            .foregroundStyle(appState.appTheme.secondaryAccent)
                                            .lineLimit(1)
                                    }
                                    if let statusMessage = playback.statusMessage {
                                        Text("• \(statusMessage)")
                                            .font(.system(size: 12, weight: .bold))
                                            .foregroundStyle(appState.appTheme.secondaryAccent)
                                    }
                                }
                            }

                            // Sleek Edge-to-Edge Live Progress Bar
                            Capsule()
                                .fill(Color.white.opacity(0.28))
                                .frame(height: 4)
                                .overlay(alignment: .leading) {
                                    Capsule()
                                        .fill(Color.white)
                                        .frame(height: 4)
                                }

                            // Single-Row Nuvio Utility Icon Strip + LIVE Indicator
                            HStack(spacing: 14) {
                                // CC / Subtitles & Audio
                                Button {
                                    showTracksSheet = true
                                } label: {
                                    Image(systemName: "captions.bubble")
                                        .font(.system(size: 18, weight: .semibold))
                                        .foregroundStyle(.white)
                                }
                                .buttonStyle(.plain)

                                // Mute / Audio
                                Button {
                                    playback.isMuted.toggle()
                                } label: {
                                    Image(systemName: playback.isMuted ? "speaker.slash.fill" : "speaker.wave.2.fill")
                                        .font(.system(size: 18, weight: .semibold))
                                        .foregroundStyle(playback.isMuted ? FjordTheme.liveRed : Color.white)
                                }
                                .buttonStyle(.plain)

                                // Backup Feeds (compact icon + count badge, never wraps!)
                                if appState.activeEventFeeds.count > 1 {
                                    Button {
                                        HapticsManager.light()
                                        showFeedsSheet = true
                                    } label: {
                                        HStack(spacing: 3) {
                                            Image(systemName: "antenna.radiowaves.left.and.right")
                                                .font(.system(size: 15, weight: .bold))
                                            Text("\(appState.activeEventFeeds.count)")
                                                .font(.system(size: 11, weight: .heavy).monospacedDigit())
                                        }
                                        .foregroundStyle(FjordTheme.matchGreen)
                                    }
                                    .buttonStyle(.plain)
                                }

                                // In-App Floating PiP
                                Button {
                                    HapticsManager.light()
                                    withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
                                        appState.isInAppPiP = true
                                        appState.isPlayerExpanded = false
                                    }
                                } label: {
                                    Image(systemName: "rectangle.inset.bottomright.filled")
                                        .font(.system(size: 18, weight: .semibold))
                                        .foregroundStyle(.white)
                                }
                                .buttonStyle(.plain)

                                // System PiP
                                Button {
                                    HapticsManager.light()
                                    playback.toggleSystemPiP()
                                } label: {
                                    Image(systemName: playback.isSystemPiPActive ? "pip.exit" : "pip.enter")
                                        .font(.system(size: 18, weight: .semibold))
                                        .foregroundStyle(playback.isSystemPiPActive ? appState.appTheme.accentColor : Color.white)
                                }
                                .buttonStyle(.plain)

                                // Aspect Ratio
                                Button {
                                    let all = VideoAspectMode.allCases
                                    if let idx = all.firstIndex(of: playback.aspectMode) {
                                        playback.aspectMode = all[(idx + 1) % all.count]
                                        appState.showToast("Aspect: \(playback.aspectMode.rawValue)")
                                    }
                                } label: {
                                    Image(systemName: "aspectratio")
                                        .font(.system(size: 18, weight: .semibold))
                                        .foregroundStyle(.white)
                                }
                                .buttonStyle(.plain)

                                // Chromecast
                                CastRouteButton(tint: castManager.isConnected ? UIColor(appState.appTheme.accentColor) : .white)
                                    .frame(width: 24, height: 24)

                                // AirPlay
                                AirPlayRoutePickerButton(accent: UIColor(appState.appTheme.accentColor))
                                    .frame(width: 24, height: 24)

                                // More / Reconnect / External Players
                                Menu {
                                    Button {
                                        playback.reconnect()
                                    } label: {
                                        Label("Reconnect Stream", systemImage: "arrow.clockwise")
                                    }
                                    Button {
                                        appState.showToast(playback.streamHealthSummary())
                                    } label: {
                                        Label("Stream Health & Buffer", systemImage: "gauge.with.dots.needle.67percent")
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
                                    Image(systemName: "wrench.and.screwdriver")
                                        .font(.system(size: 16, weight: .semibold))
                                        .foregroundStyle(.white)
                                }

                                Spacer(minLength: 4)

                                // Right LIVE Indicator
                                HStack(spacing: 5) {
                                    Circle().fill(FjordTheme.liveRed).frame(width: 7, height: 7)
                                    Text("LIVE")
                                        .font(.system(size: 13, weight: .bold).monospacedDigit())
                                        .foregroundStyle(.white)
                                }
                            }
                            .padding(.top, 2)
                        }
                        .padding(.horizontal, 18)
                        .padding(.top, 16)
                        .padding(.bottom, 18)
                        .background(
                            LinearGradient(colors: [Color.clear, Color.black.opacity(0.86)], startPoint: .top, endPoint: .bottom)
                        )
                    }
                }
            }
        }
        .gesture(
            DragGesture(minimumDistance: 40)
                .onEnded { value in
                    if !isScreenLocked && value.translation.height > 80 {
                        HapticsManager.light()
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
                            appState.isInAppPiP = true
                            appState.isPlayerExpanded = false
                        }
                    }
                }
        )
        .onAppear {
            playback.onRestorePlayerUI = {
                appState.isInAppPiP = false
                appState.isPlayerExpanded = true
            }
        }
        .sheet(isPresented: $showTracksSheet) {
            TrackSelectionSheet(
                audioTracks: playback.audioTracks,
                subtitleTracks: playback.subtitleTracks,
                selectedAudioID: $playback.selectedAudioTrackID,
                selectedSubtitleID: $playback.selectedSubtitleTrackID
            )
            .environmentObject(appState)
            .presentationDetents([.medium])
        }
        .sheet(isPresented: $showFeedsSheet) {
            BackupFeedsSheet(currentChannel: channel)
                .environmentObject(appState)
                .presentationDetents([.medium])
        }
    }
}

// MARK: - Draggable In-App Floating PiP Video Window (Uses Shared Persistent AVPlayer — Zero Cut, Zero Double PiP!)

struct InAppPiPOverlayView: View {
    @EnvironmentObject var appState: AppState
    @ObservedObject private var playback = PlaybackController.shared
    let channel: Channel

    @State private var showOverlayControls: Bool = true
    @State private var positionOffset: CGSize = .zero
    @GestureState private var dragDelta: CGSize = .zero

    var body: some View {
        let pipWidth: CGFloat = 224
        let pipHeight: CGFloat = 126
        let fullWidth: CGFloat = max(UIScreen.main.bounds.width, 390)
        let fullHeight: CGFloat = fullWidth * (9.0 / 16.0)
        let scaleFactor: CGFloat = pipWidth / fullWidth

        ZStack {
            Color.black

            // Keep AVPlayerLayer's real bounds full-width (16:9) and shrink visually via scaleEffect
            // so iOS's canStartPictureInPictureAutomaticallyFromInline carries it outside the app on swipe-home!
            PersistentVideoHostView(aspectMode: .fill)
                .frame(width: fullWidth, height: fullHeight)
                .scaleEffect(scaleFactor)
                .frame(width: pipWidth, height: pipHeight)

            if showOverlayControls && !playback.isSystemPiPActive {
                VStack {
                    HStack(spacing: 6) {
                        Text(appState.displayName(for: channel))
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                        Spacer()
                        Button {
                            HapticsManager.light()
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
                            playback.togglePlayPause()
                        } label: {
                            Image(systemName: playback.isPaused ? "play.fill" : "pause.fill")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(.white)
                                .frame(width: 26, height: 26)
                                .background(Color.black.opacity(0.6), in: Circle())
                        }
                        .buttonStyle(.plain)

                        Button {
                            playback.isMuted.toggle()
                        } label: {
                            Image(systemName: playback.isMuted ? "speaker.slash.fill" : "speaker.wave.2.fill")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(.white)
                                .frame(width: 26, height: 26)
                                .background(Color.black.opacity(0.6), in: Circle())
                        }
                        .buttonStyle(.plain)

                        Spacer()

                        // Pop out to System iOS PiP
                        Button {
                            HapticsManager.light()
                            playback.toggleSystemPiP()
                        } label: {
                            Image(systemName: "pip.enter")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(.white)
                                .frame(width: 26, height: 26)
                                .background(Color.black.opacity(0.6), in: Circle())
                        }
                        .buttonStyle(.plain)

                        // Expand back to Fullscreen (Zero Buffer!)
                        Button {
                            HapticsManager.light()
                            withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
                                appState.isInAppPiP = false
                                appState.isPlayerExpanded = true
                            }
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
                .stroke(appState.appTheme.accentColor, lineWidth: 1.6)
        )
        .shadow(color: Color.black.opacity(0.65), radius: 14, y: 6)
        // Hide visual box when System PiP is active so you NEVER see 2 PiP windows!
        .opacity(playback.isSystemPiPActive ? 0.01 : 1.0)
        .allowsHitTesting(!playback.isSystemPiPActive)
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
                    positionOffset.width = min(max(positionOffset.width, -160), 24)
                    positionOffset.height = min(max(positionOffset.height, -520), 20)
                }
        )
        .onAppear {
            playback.onRestorePlayerUI = {
                appState.isInAppPiP = false
                appState.isPlayerExpanded = true
            }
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
                            HapticsManager.light()
                            appState.play(feed, expand: true, forEvent: appState.activeEvent)
                            dismiss()
                        } label: {
                            HStack(spacing: 10) {
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(appState.displayName(for: feed))
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(isCurrent ? appState.appTheme.accentColor : Color.white)
                                    HStack(spacing: 6) {
                                        Text(feed.group)
                                            .font(.caption2)
                                            .foregroundStyle(.secondary)
                                        ForEach(appState.qualityBadges(for: feed), id: \.self) { badge in
                                            Text(badge)
                                                .font(.system(size: 9, weight: .bold))
                                                .foregroundStyle(.white)
                                                .padding(.horizontal, 5)
                                                .padding(.vertical, 1)
                                                .background(appState.appTheme.accentColor.opacity(0.28), in: Capsule())
                                        }
                                    }
                                }
                                Spacer()
                                if isCurrent {
                                    Image(systemName: "waveform")
                                        .foregroundStyle(appState.appTheme.accentColor)
                                } else {
                                    Image(systemName: "play.circle.fill")
                                        .foregroundStyle(appState.appTheme.accentColor)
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

// MARK: - Audio & Subtitle Track Sheet

struct TrackSelectionSheet: View {
    @EnvironmentObject var appState: AppState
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
                                        Image(systemName: "checkmark").foregroundStyle(appState.appTheme.accentColor)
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
                                Image(systemName: "checkmark").foregroundStyle(appState.appTheme.accentColor)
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
                                    Image(systemName: "checkmark").foregroundStyle(appState.appTheme.accentColor)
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

// MARK: - Standalone Lightweight AVPlayer Surface for 2-Screen & 4-Screen Quad Multi-View

struct MultiViewAVPlayerSurface: UIViewRepresentable {
    let channel: Channel
    let bufferSeconds: Double
    let isMuted: Bool
    let reloadToken: UUID

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> PiPPlayerContainerView {
        let view = PiPPlayerContainerView()
        view.backgroundColor = .black
        let av = AVPlayer()
        av.isMuted = isMuted
        view.playerLayer.player = av
        view.playerLayer.videoGravity = .resizeAspect
        context.coordinator.player = av
        context.coordinator.load(channel: channel, bufferSeconds: bufferSeconds, reloadToken: reloadToken)
        return view
    }

    func updateUIView(_ uiView: PiPPlayerContainerView, context: Context) {
        context.coordinator.player?.isMuted = isMuted
        if context.coordinator.lastChannelID != channel.id || context.coordinator.lastReloadToken != reloadToken {
            context.coordinator.load(channel: channel, bufferSeconds: bufferSeconds, reloadToken: reloadToken)
        }
    }

    static func dismantleUIView(_ uiView: PiPPlayerContainerView, coordinator: Coordinator) {
        coordinator.player?.pause()
        coordinator.player?.replaceCurrentItem(with: nil)
    }

    final class Coordinator {
        var player: AVPlayer?
        var lastChannelID: String?
        var lastReloadToken: UUID?

        func load(channel: Channel, bufferSeconds: Double, reloadToken: UUID) {
            lastChannelID = channel.id
            lastReloadToken = reloadToken
            var options: [String: Any] = [:]
            if let ua = channel.userAgent, !ua.isEmpty {
                options["AVURLAssetHTTPHeaderFieldsKey"] = ["User-Agent": ua]
            }
            let asset = AVURLAsset(url: channel.streamURL, options: options)
            let item = AVPlayerItem(asset: asset)
            item.preferredForwardBufferDuration = bufferSeconds
            player?.replaceCurrentItem(with: item)
            player?.play()
        }
    }
}

// MARK: - 2-Screen & 4-Screen Quad Multi-View Player (Pure Hardware-Decoded AVPlayer)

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
                Color.black.ignoresSafeArea()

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
                            .foregroundStyle(appState.appTheme.secondaryAccent)

                        Spacer()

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
                            .background(appState.appTheme.accentColor.opacity(0.85), in: Capsule())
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
            PlaybackController.shared.player.pause()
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
        .onDisappear {
            if appState.activeChannel != nil && !PlaybackController.shared.isPaused {
                PlaybackController.shared.player.play()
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
                MultiViewAVPlayerSurface(
                    channel: channel,
                    bufferSeconds: Double(appState.bufferPreset.rawValue),
                    isMuted: !isFocused,
                    reloadToken: reloadTokens[slot]
                )
            } else {
                VStack(spacing: 8) {
                    Image(systemName: "plus.tv")
                        .font(isQuadMode ? .title2 : .largeTitle)
                        .foregroundStyle(appState.appTheme.accentColor)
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
                        .foregroundStyle(isFocused ? appState.appTheme.accentColor : Color.secondary)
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
                        .background(appState.appTheme.accentColor.opacity(0.85), in: Capsule())
                }
                .buttonStyle(.plain)
            }
            .padding(6)
        }
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(isFocused ? appState.appTheme.accentColor : FjordTheme.border, lineWidth: isFocused ? 2 : 1)
        )
        .onTapGesture {
            focusedSlot = slot
        }
    }
}
