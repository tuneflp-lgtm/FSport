#!/usr/bin/env bash
set -e
mkdir -p Sources

cat << 'FS_EOF' > "project.yml"
name: FjordSports
options:
  bundleIdPrefix: com.fjordsports
  deploymentTarget:
    iOS: "17.0"
  createIntermediateGroups: true

settings:
  base:
    PRODUCT_NAME: FjordSports
    SWIFT_VERSION: "5.9"
    CODE_SIGN_IDENTITY: ""
    CODE_SIGNING_REQUIRED: "NO"
    CODE_SIGNING_ALLOWED: "NO"
    DEVELOPMENT_TEAM: ""
    GENERATE_INFOPLIST_FILE: "NO"
    ENABLE_USER_SCRIPT_SANDBOXING: "NO"

targets:
  FjordSports-iOS:
    type: application
    platform: iOS
    sources:
      - path: Sources
      - path: Resources
    scheme: {}
    settings:
      base:
        PRODUCT_BUNDLE_IDENTIFIER: com.fjordsports.ios
        TARGETED_DEVICE_FAMILY: "1,2"
        SUPPORTS_MACCATALYST: "NO"
        ASSETCATALOG_COMPILER_APPICON_NAME: AppIcon
    info:
      path: Info-iOS.plist
      properties:
        CFBundleDisplayName: F Sport
        CFBundleShortVersionString: "6.0"
        CFBundleVersion: "6"
        LSRequiresIPhoneOS: true
        UILaunchScreen:
          UIColorName: ""
        UIBackgroundModes:
          - audio
        LSApplicationQueriesSchemes:
          - vlc-x-callback
          - outplayer
          - infuse
        UISupportedInterfaceOrientations:
          - UIInterfaceOrientationPortrait
          - UIInterfaceOrientationLandscapeLeft
          - UIInterfaceOrientationLandscapeRight
        UISupportedInterfaceOrientations~ipad:
          - UIInterfaceOrientationPortrait
          - UIInterfaceOrientationPortraitUpsideDown
          - UIInterfaceOrientationLandscapeLeft
          - UIInterfaceOrientationLandscapeRight
        NSAppTransportSecurity:
          NSAllowsArbitraryLoads: true
FS_EOF

cat << 'FS_EOF' > "Sources/FjordSportsApp.swift"
import SwiftUI
import AVFoundation

@main
struct FjordSportsApp: App {
    @StateObject private var appState = AppState()

    init() {
        configureAudioSession()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(appState)
                .preferredColorScheme(.dark)
                .tint(.white)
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
FS_EOF

cat << 'FS_EOF' > "Sources/FjordTheme.swift"
import SwiftUI

enum FjordTheme {
    // Nuvio-matched OLED Black & Neutral Charcoal palette
    static let canvas = Color.black                                         // #000000 Pure OLED Black
    static let canvasDeep = Color(red: 0.04, green: 0.04, blue: 0.045)      // Subtle top charcoal wash
    static let card = Color(red: 0.082, green: 0.082, blue: 0.09)           // #151517 Nuvio dark card
    static let cardElevated = Color(red: 0.125, green: 0.125, blue: 0.135)  // #202022 Elevated pill/card
    static let border = Color.white.opacity(0.09)
    static let borderStrong = Color.white.opacity(0.22)

    // Neutral Nuvio accents (crisp white & soft silver)
    static let electricBlue = Color.white.opacity(0.92)                     // Primary crisp highlight
    static let iceCyan = Color.white                                        // Secondary crisp highlight
    static let deepBlue = Color(red: 0.16, green: 0.16, blue: 0.18)         // Neutral charcoal badge fill
    static let mutedText = Color(white: 0.62)

    // Semantic status accents (only for live status, matched feeds, and warnings)
    static let liveRed = Color(red: 0.96, green: 0.24, blue: 0.28)
    static let matchGreen = Color(red: 0.18, green: 0.82, blue: 0.48)
    static let amber = Color(red: 0.96, green: 0.64, blue: 0.12)

    static var backgroundGradient: LinearGradient {
        LinearGradient(
            colors: [canvas, canvas],
            startPoint: .top,
            endPoint: .bottom
        )
    }

    static var blueAccentGradient: LinearGradient {
        LinearGradient(
            colors: [Color.white, Color(white: 0.78)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
}

struct FjordCardStyle: ViewModifier {
    var highlighted: Bool = false
    var cornerRadius: CGFloat = 16

    func body(content: Content) -> some View {
        content
            .background(FjordTheme.card, in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(
                        highlighted ? Color.white.opacity(0.45) : FjordTheme.border,
                        lineWidth: highlighted ? 1.4 : 1
                    )
            )
    }
}

extension View {
    func fjordCard(highlighted: Bool = false, cornerRadius: CGFloat = 16) -> some View {
        modifier(FjordCardStyle(highlighted: highlighted, cornerRadius: cornerRadius))
    }

    func nuvioDisplayTitle() -> some View {
        self
            .font(.system(size: 32, weight: .heavy, design: .default))
            .tracking(-0.6)
            .foregroundStyle(.white)
    }
}

// MARK: - Nuvio Top-Right Circular "My Settings" Button

struct NuvioSettingsButton: View {
    let action: () -> Void

    var body: some View {
        Button {
            HapticsManager.light()
            action()
        } label: {
            ZStack {
                Circle()
                    .fill(FjordTheme.cardElevated)
                    .frame(width: 38, height: 38)
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.white)
            }
            .overlay(
                Circle().stroke(Color.white.opacity(0.16), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel("My Settings")
    }
}

// MARK: - Skeleton Shimmer Loading Components

struct SkeletonShimmerModifier: ViewModifier {
    @State private var phase: CGFloat = 0.35

    func body(content: Content) -> some View {
        content
            .opacity(phase)
            .onAppear {
                withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) {
                    phase = 0.82
                }
            }
    }
}

extension View {
    func skeletonShimmer() -> some View {
        modifier(SkeletonShimmerModifier())
    }
}

struct SkeletonMatchCard: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                RoundedRectangle(cornerRadius: 6).fill(FjordTheme.cardElevated).frame(width: 54, height: 12)
                Spacer()
                RoundedRectangle(cornerRadius: 6).fill(FjordTheme.cardElevated).frame(width: 96, height: 12)
            }
            VStack(spacing: 10) {
                HStack(spacing: 10) {
                    Circle().fill(FjordTheme.cardElevated).frame(width: 26, height: 26)
                    RoundedRectangle(cornerRadius: 6).fill(FjordTheme.cardElevated).frame(width: 120, height: 14)
                    Spacer()
                }
                HStack(spacing: 10) {
                    Circle().fill(FjordTheme.cardElevated).frame(width: 26, height: 26)
                    RoundedRectangle(cornerRadius: 6).fill(FjordTheme.cardElevated).frame(width: 100, height: 14)
                    Spacer()
                }
            }
            HStack {
                RoundedRectangle(cornerRadius: 6).fill(FjordTheme.cardElevated).frame(width: 130, height: 12)
                Spacer()
                RoundedRectangle(cornerRadius: 10).fill(FjordTheme.cardElevated).frame(width: 34, height: 34)
            }
        }
        .padding(14)
        .background(FjordTheme.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(FjordTheme.border, lineWidth: 1))
        .skeletonShimmer()
    }
}

struct SkeletonRowPlaceholder: View {
    var body: some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 10).fill(FjordTheme.cardElevated).frame(width: 44, height: 44)
            VStack(alignment: .leading, spacing: 6) {
                RoundedRectangle(cornerRadius: 5).fill(FjordTheme.cardElevated).frame(width: 150, height: 13)
                RoundedRectangle(cornerRadius: 5).fill(FjordTheme.cardElevated).frame(width: 90, height: 10)
            }
            Spacer()
        }
        .padding(12)
        .fjordCard(cornerRadius: 14)
        .skeletonShimmer()
    }
}

// MARK: - Floating Toast Pill

struct NuvioToastPill: View {
    let message: String

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "checkmark.circle.fill")
                .font(.caption.bold())
                .foregroundStyle(.white)
            Text(message)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.white)
                .lineLimit(1)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(Color(red: 0.14, green: 0.14, blue: 0.16).opacity(0.96), in: Capsule())
        .overlay(Capsule().stroke(Color.white.opacity(0.18), lineWidth: 1))
        .shadow(color: Color.black.opacity(0.55), radius: 12, y: 4)
    }
}
FS_EOF

cat << 'FS_EOF' > "Sources/Utilities.swift"
import Foundation
import SwiftUI
import UniformTypeIdentifiers
import UserNotifications
#if os(iOS)
import UIKit
#endif

// MARK: - Subtle Tactile Haptics

enum HapticsManager {
    @MainActor
    static func light() {
        #if os(iOS)
        let gen = UIImpactFeedbackGenerator(style: .light)
        gen.impactOccurred()
        #endif
    }

    @MainActor
    static func medium() {
        #if os(iOS)
        let gen = UIImpactFeedbackGenerator(style: .medium)
        gen.impactOccurred()
        #endif
    }

    @MainActor
    static func selection() {
        #if os(iOS)
        let gen = UISelectionFeedbackGenerator()
        gen.selectionChanged()
        #endif
    }

    @MainActor
    static func success() {
        #if os(iOS)
        let gen = UINotificationFeedbackGenerator()
        gen.notificationOccurred(.success)
        #endif
    }
}

// MARK: - Channel Name Cleanup & Quality/Region Tagging (Pre-compiled Regexes for Fast Large Playlists)

struct ChannelNameCleaner {
    private static let prefixRegexes: [NSRegularExpression] = [
        try? NSRegularExpression(pattern: #"^\s*[\[\(]?[A-Z]{2,4}[\]\)]?\s*[:|\-–—]\s*"#, options: [.caseInsensitive]),
        try? NSRegularExpression(pattern: #"^\s*(VIP|RAW|HEVC|UHD|FHD|HD|SD|4K|60FPS|BACKUP|LIVE)\s*[:|\-–—]\s*"#, options: [.caseInsensitive])
    ].compactMap { $0 }

    private static let noiseRegexes: [NSRegularExpression] = [
        try? NSRegularExpression(pattern: #"\b(RAW|HEVC|H\.?265|H\.?264|VIP|MULTI-SUB|4K|UHD|FHD|HD|SD|60\s?FPS|50\s?FPS|1080P|720P)\b"#, options: [.caseInsensitive]),
        try? NSRegularExpression(pattern: #"[\|\[\]\(\)]"#, options: [])
    ].compactMap { $0 }

    private static let whitespaceRegex: NSRegularExpression? = try? NSRegularExpression(pattern: #"\s{2,}"#, options: [])
    private static let trimChars = CharacterSet.whitespacesAndNewlines.union(CharacterSet(charactersIn: "-:|•"))

    private static let sportsHints: [String] = [
        "sport", "ppv", "epl", "premier", "ucl", "uefa", "nwsl", "wsl", "mls",
        "nfl", "nba", "wnba", "nhl", "mlb", "ufc", "mma", "f1", "formula",
        "tennis", "golf", "pga", "soccer", "football", "boxing", "dazn", "espn",
        "sky sports", "tnt sports", "bein", "peacock", "paramount", "redzone"
    ]

    static func cleanedName(_ raw: String) -> String {
        var text = raw
        for regex in prefixRegexes {
            let range = NSRange(text.startIndex..., in: text)
            text = regex.stringByReplacingMatches(in: text, range: range, withTemplate: "")
        }

        for regex in noiseRegexes {
            let range = NSRange(text.startIndex..., in: text)
            text = regex.stringByReplacingMatches(in: text, range: range, withTemplate: " ")
        }

        if let ws = whitespaceRegex {
            let range = NSRange(text.startIndex..., in: text)
            text = ws.stringByReplacingMatches(in: text, range: range, withTemplate: " ")
        }

        let collapsed = text.trimmingCharacters(in: trimChars)
        return collapsed.isEmpty ? raw : collapsed
    }

    static func qualityBadges(for raw: String) -> [String] {
        let upper = raw.uppercased()
        var badges: [String] = []
        if upper.contains("4K") || upper.contains("UHD") || upper.contains("2160") {
            badges.append("4K")
        } else if upper.contains("FHD") || upper.contains("1080") {
            badges.append("FHD")
        } else if upper.contains("RAW") || upper.contains("HEVC") {
            badges.append("RAW")
        } else if upper.contains(" HD") || upper.hasSuffix("HD") || upper.contains("720") {
            badges.append("HD")
        }
        if upper.contains("60FPS") || upper.contains("60 FPS") {
            badges.append("60FPS")
        } else if upper.contains("50FPS") || upper.contains("50 FPS") {
            badges.append("50FPS")
        }
        return badges
    }

    static func qualityScore(for raw: String) -> Int {
        let upper = raw.uppercased()
        var score = 0
        if upper.contains("4K") || upper.contains("UHD") || upper.contains("2160") { score += 20 }
        else if upper.contains("FHD") || upper.contains("1080") || upper.contains("RAW") { score += 14 }
        else if upper.contains("HD") || upper.contains("720") { score += 8 }
        if upper.contains("60FPS") || upper.contains("60 FPS") || upper.contains("50FPS") { score += 10 }
        if upper.contains("SD") || upper.contains("LOW") { score -= 8 }
        return score
    }

    static func detectedRegions(name: String, group: String) -> Set<RegionFilter> {
        let combined = " \(group.uppercased()) \(name.uppercased()) "
        var found: Set<RegionFilter> = []
        for region in RegionFilter.allCases {
            for tag in region.matchPatterns {
                if combined.contains(tag) {
                    found.insert(region)
                    break
                }
            }
        }
        return found
    }

    static func isSportsOrEventGroup(_ group: String, name: String) -> Bool {
        let lower = "\(group) \(name)".lowercased()
        return sportsHints.contains { lower.contains($0) }
    }
}

// MARK: - Local Kickoff Notifications (No paid APNs required)

final class NotificationManager {
    static let shared = NotificationManager()
    private init() {}

    func requestAuthorization() async -> Bool {
        do {
            return try await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])
        } catch {
            return false
        }
    }

    func scheduleKickoffAlert(for event: SportEvent) async -> Bool {
        let granted = await requestAuthorization()
        guard granted else { return false }

        let fireDate = event.startTime.addingTimeInterval(-600) // 10 minutes before kickoff
        let targetDate = fireDate > Date() ? fireDate : Date().addingTimeInterval(5)

        let content = UNMutableNotificationContent()
        content.title = "\(event.league.displayName) Kickoff Soon"
        content.body = "\(event.awayTeam) vs \(event.homeTeam) starts in 10 minutes."
        content.sound = .default

        let components = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute, .second], from: targetDate)
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        let request = UNNotificationRequest(identifier: "kickoff-\(event.id)", content: content, trigger: trigger)

        do {
            try await UNUserNotificationCenter.current().add(request)
            return true
        } catch {
            return false
        }
    }

    func cancelKickoffAlert(eventID: String) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["kickoff-\(eventID)"])
    }
}

// MARK: - External Player Handoff

enum ExternalPlayerLauncher {
    @MainActor
    static func open(channel: Channel, in player: ExternalPlayerApp) {
        #if os(iOS)
        let raw = channel.streamURL.absoluteString
        let encoded = raw.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? raw
        let urlString: String
        switch player {
        case .vlc:
            urlString = "vlc-x-callback://x-callback-url/stream?url=\(encoded)"
        case .outplayer:
            urlString = "outplayer://\(raw)"
        case .infuse:
            urlString = "infuse://x-callback-url/play?url=\(encoded)"
        }
        if let target = URL(string: urlString) {
            UIApplication.shared.open(target)
        }
        #endif
    }
}

// MARK: - JSON Backup FileDocument

struct BackupDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    var data: Data

    init(data: Data) {
        self.data = data
    }

    init(configuration: ReadConfiguration) throws {
        self.data = configuration.file.regularFileContents ?? Data()
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}
FS_EOF

cat << 'FS_EOF' > "Sources/Models.swift"
import Foundation

// MARK: - Playlist & Channels

enum PlaylistSourceType: String, Codable, CaseIterable, Identifiable {
    case m3u = "M3U URL"
    case xtream = "Xtream Codes"
    var id: String { rawValue }
}

enum XtreamStreamFormat: String, Codable, CaseIterable, Identifiable {
    case hls = "m3u8"
    case mpegTS = "ts"
    var id: String { rawValue }
    var label: String {
        switch self {
        case .hls: return "HLS (.m3u8)"
        case .mpegTS: return "MPEG-TS (.ts)"
        }
    }
}

struct PlaylistConfig: Codable, Identifiable, Equatable {
    var id: UUID = UUID()
    var name: String
    var type: PlaylistSourceType
    var serverURL: String
    var username: String = ""
    var password: String = ""
    var epgURL: String = ""
    var isEnabled: Bool = true
    var userAgent: String = ""
    var xtreamFormat: XtreamStreamFormat = .hls

    enum CodingKeys: String, CodingKey {
        case id, name, type, serverURL, username, password, epgURL, isEnabled, userAgent, xtreamFormat
    }

    init(
        id: UUID = UUID(),
        name: String,
        type: PlaylistSourceType,
        serverURL: String,
        username: String = "",
        password: String = "",
        epgURL: String = "",
        isEnabled: Bool = true,
        userAgent: String = "",
        xtreamFormat: XtreamStreamFormat = .hls
    ) {
        self.id = id
        self.name = name
        self.type = type
        self.serverURL = serverURL
        self.username = username
        self.password = password
        self.epgURL = epgURL
        self.isEnabled = isEnabled
        self.userAgent = userAgent
        self.xtreamFormat = xtreamFormat
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        name = try c.decode(String.self, forKey: .name)
        type = try c.decode(PlaylistSourceType.self, forKey: .type)
        serverURL = try c.decode(String.self, forKey: .serverURL)
        username = try c.decodeIfPresent(String.self, forKey: .username) ?? ""
        password = try c.decodeIfPresent(String.self, forKey: .password) ?? ""
        epgURL = try c.decodeIfPresent(String.self, forKey: .epgURL) ?? ""
        isEnabled = try c.decodeIfPresent(Bool.self, forKey: .isEnabled) ?? true
        userAgent = try c.decodeIfPresent(String.self, forKey: .userAgent) ?? ""
        xtreamFormat = try c.decodeIfPresent(XtreamStreamFormat.self, forKey: .xtreamFormat) ?? .hls
    }
}

struct Channel: Identifiable, Hashable, Codable {
    let id: String
    let name: String
    let streamURL: URL
    let logoURL: URL?
    let group: String
    let epgID: String?
    var nowPlaying: String?
    var userAgent: String?

    init(
        id: String,
        name: String,
        streamURL: URL,
        logoURL: URL?,
        group: String,
        epgID: String?,
        nowPlaying: String?,
        userAgent: String? = nil
    ) {
        self.id = id
        self.name = name
        self.streamURL = streamURL
        self.logoURL = logoURL
        self.group = group
        self.epgID = epgID
        self.nowPlaying = nowPlaying
        self.userAgent = userAgent
    }

    func displayName(clean: Bool) -> String {
        clean ? ChannelNameCleaner.cleanedName(name) : name
    }

    var qualityBadges: [String] {
        ChannelNameCleaner.qualityBadges(for: name)
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }

    static func == (lhs: Channel, rhs: Channel) -> Bool {
        lhs.id == rhs.id
    }
}

struct EPGProgram: Identifiable, Codable {
    var id: String { "\(channelID)-\(start.timeIntervalSince1970)" }
    let channelID: String
    let title: String
    let description: String
    let start: Date
    let end: Date
}

// MARK: - Settings & Playback Models

enum PlayerEngine: String, Codable, CaseIterable, Identifiable {
    case auto = "Auto (Smart)"
    case avplayer = "AVPlayer (Native)"
    case vlc = "VLCKit (Level 2)"
    var id: String { rawValue }
}

enum BufferPreset: Int, Codable, CaseIterable, Identifiable {
    case auto = 0
    case fast = 3
    case balanced = 10
    case antiFreeze = 20
    case max = 30

    var id: Int { rawValue }
    var label: String {
        switch self {
        case .auto: return "Auto (0s)"
        case .fast: return "Fast Start (3s)"
        case .balanced: return "Balanced (10s)"
        case .antiFreeze: return "Anti-Freeze (20s)"
        case .max: return "Max (30s)"
        }
    }

    var vlcMilliseconds: Int {
        switch self {
        case .auto: return 1500
        case .fast: return 3000
        case .balanced: return 10000
        case .antiFreeze: return 20000
        case .max: return 30000
        }
    }
}

enum VideoAspectMode: String, Codable, CaseIterable, Identifiable {
    case fit = "Fit"
    case fill = "Fill"
    case wide16x9 = "16:9"
    var id: String { rawValue }
}

enum ExternalPlayerApp: String, Codable, CaseIterable, Identifiable {
    case vlc = "VLC"
    case outplayer = "Outplayer"
    case infuse = "Infuse"
    var id: String { rawValue }
}

enum PlaylistRefreshInterval: Int, Codable, CaseIterable, Identifiable {
    case manual = 0
    case hours6 = 6
    case hours12 = 12
    case hours24 = 24

    var id: Int { rawValue }
    var label: String {
        switch self {
        case .manual: return "Manual Only"
        case .hours6: return "Every 6 Hours"
        case .hours12: return "Every 12 Hours"
        case .hours24: return "Every 24 Hours"
        }
    }
}

enum ScoreRefreshInterval: Int, Codable, CaseIterable, Identifiable {
    case manual = 0
    case seconds30 = 30
    case seconds60 = 60

    var id: Int { rawValue }
    var label: String {
        switch self {
        case .manual: return "Manual"
        case .seconds30: return "Every 30s"
        case .seconds60: return "Every 60s"
        }
    }
}

enum SleepTimerOption: Int, Codable, CaseIterable, Identifiable {
    case off = 0
    case min30 = 30
    case min60 = 60
    case min90 = 90

    var id: Int { rawValue }
    var label: String {
        self == .off ? "Off" : "\(rawValue) min"
    }
}

enum CategorySortMode: String, Codable, CaseIterable, Identifiable {
    case pinnedFirst = "Pinned First"
    case alphabetical = "A–Z"
    case channelCount = "Most Channels"
    var id: String { rawValue }
}

struct ProxyConfig: Codable, Equatable {
    var isEnabled: Bool = false
    var host: String = ""
    var port: String = ""
    var username: String = ""
    var password: String = ""

    var formattedURL: String? {
        guard isEnabled, !host.trimmingCharacters(in: .whitespaces).isEmpty else { return nil }
        let cleanHost = host.trimmingCharacters(in: .whitespaces)
        let cleanPort = port.trimmingCharacters(in: .whitespaces)
        let auth: String
        if !username.isEmpty {
            auth = "\(username):\(password)@"
        } else {
            auth = ""
        }
        let portPart = cleanPort.isEmpty ? "" : ":\(cleanPort)"
        return "http://\(auth)\(cleanHost)\(portPart)"
    }
}

enum RegionFilter: String, Codable, CaseIterable, Identifiable, Hashable {
    case us = "United States"
    case uk = "United Kingdom"
    case ca = "Canada"
    case english = "International / English"
    case es = "Spain"
    case mx = "Mexico / LatAm"
    case fr = "France"
    case de = "Germany"
    case it = "Italy"
    case pt = "Portugal"
    case br = "Brazil"
    case nl = "Netherlands"
    case ar = "Arabic"
    case nordic = "Nordic (NO/SE/DK)"

    var id: String { rawValue }

    var flag: String {
        switch self {
        case .us: return "🇺🇸"
        case .uk: return "🇬🇧"
        case .ca: return "🇨🇦"
        case .english: return "🌐"
        case .es: return "🇪🇸"
        case .mx: return "🇲🇽"
        case .fr: return "🇫🇷"
        case .de: return "🇩🇪"
        case .it: return "🇮🇹"
        case .pt: return "🇵🇹"
        case .br: return "🇧🇷"
        case .nl: return "🇳🇱"
        case .ar: return "🇸🇦"
        case .nordic: return "🇳🇴"
        }
    }

    var matchPatterns: [String] {
        switch self {
        case .us: return [" US ", "US|", "US:", "USA", "UNITED STATES", "|US|", "[US]"]
        case .uk: return [" UK ", "UK|", "UK:", "UNITED KINGDOM", "GB|", "GB:", "[UK]"]
        case .ca: return [" CA ", "CA|", "CA:", "CANADA", "CAN|", "[CA]"]
        case .english: return [" EN ", "EN|", "EN:", "ENG|", "ENGLISH", "INTL", "WORLD"]
        case .es: return [" ES ", "ES|", "ES:", "SPAIN", "ESP", "SPANISH"]
        case .mx: return [" MX ", "MX|", "MX:", "MEXICO", "LATINO", "LATAM"]
        case .fr: return [" FR ", "FR|", "FR:", "FRANCE", "FRENCH"]
        case .de: return [" DE ", "DE|", "DE:", "GERMANY", "GER|", "DEUTSCH"]
        case .it: return [" IT ", "IT|", "IT:", "ITALY", "ITA|"]
        case .pt: return [" PT ", "PT|", "PT:", "PORTUGAL"]
        case .br: return [" BR ", "BR|", "BR:", "BRAZIL", "BRASIL"]
        case .nl: return [" NL ", "NL|", "NL:", "NETHERLANDS", "DUTCH"]
        case .ar: return [" AR ", "AR|", "AR:", "ARABIC", "BEIN AR", "MENA"]
        case .nordic: return [" NO|", " NO:", " SE|", " SE:", " DK|", " DK:", "NORDIC", "NORWAY", "SWEDEN", "DENMARK"]
        }
    }
}

struct PlayerTrack: Identifiable, Hashable {
    let id: String
    let index: Int32
    let name: String
}

struct AppBackupPayload: Codable {
    var version: Int = 6
    var exportedAt: Date = Date()
    var playlists: [PlaylistConfig]
    var favoriteChannelIDs: [String]
    var pinnedTeams: [String]
    var manualChannelOverrides: [String: String]
    var hideScores: Bool
    var selectedRegions: [RegionFilter]
    var keepUnlabeledAndSports: Bool
    var pinnedCategories: [String]
    var hiddenCategories: [String]
    var cleanChannelNames: Bool
    var defaultEngine: PlayerEngine
    var bufferPreset: BufferPreset
    var minimizeStalling: Bool
    var bufferWhilePaused: Bool
    var autoReconnectSeconds: Int
    var defaultAspectMode: VideoAspectMode
    var keepScreenAwake: Bool
    var externalPlayer: ExternalPlayerApp
    var proxyConfig: ProxyConfig
    var qualityPriorityEnabled: Bool
    var scoreRefreshInterval: ScoreRefreshInterval
    var playlistRefreshInterval: PlaylistRefreshInterval
    var defaultSportCategory: String
    var favoriteLeagues: [SportLeague]
    var hiddenLeagues: [SportLeague]
}

// MARK: - Sports Hub Models

enum SportCategory: String, CaseIterable, Identifiable, Codable {
    case soccer = "Soccer"
    case usSports = "US Sports"
    case combatAndOther = "Other Sports"
    var id: String { rawValue }
}

enum SportsSubTab: String, CaseIterable, Identifiable {
    case mySports = "My Sports"
    case allEvents = "All Events"
    case following = "Following"
    case networks = "Networks"
    var id: String { rawValue }
}

enum SportLeague: String, CaseIterable, Identifiable, Codable {
    // Soccer — Domestic Leagues
    case premierLeague = "eng.1"
    case laLiga = "esp.1"
    case serieA = "ita.1"
    case bundesliga = "ger.1"
    case ligue1 = "fra.1"
    case mls = "usa.1"
    case nwsl = "usa.nwsl"
    case wsl = "eng.w.1"
    case ligaMX = "mex.1"
    case eredivisie = "ned.1"
    case primeiraLiga = "por.1"
    case championship = "eng.2"

    // Soccer — Cups & International Tournaments
    case championsLeague = "uefa.champions"
    case europaLeague = "uefa.europa"
    case conferenceLeague = "uefa.europa.conf"
    case womensChampionsLeague = "uefa.wchampions"
    case faCup = "eng.fa"
    case carabaoCup = "eng.league_cup"
    case copaDelRey = "esp.copa_del_rey"
    case worldCup = "fifa.world"
    case womensWorldCup = "fifa.wwc"
    case euros = "uefa.euro"
    case copaAmerica = "conmebol.america"
    case concacafGoldCup = "concacaf.gold"
    case concacafChampionsCup = "concacaf.champions"
    case copaLibertadores = "conmebol.libertadores"

    // Major US Sports
    case nfl = "nfl"
    case collegeFootball = "college-football"
    case nba = "nba"
    case wnba = "wnba"
    case mensCollegeBasketball = "mens-college-basketball"
    case womensCollegeBasketball = "womens-college-basketball"
    case nhl = "nhl"
    case mlb = "mlb"

    // Motorsport, Combat & Global
    case f1 = "f1"
    case ufc = "ufc"
    case atp = "atp"
    case wta = "wta"
    case pga = "pga"

    var id: String { rawValue }

    var category: SportCategory {
        switch self {
        case .premierLeague, .laLiga, .serieA, .bundesliga, .ligue1, .mls, .nwsl, .wsl,
             .ligaMX, .eredivisie, .primeiraLiga, .championship,
             .championsLeague, .europaLeague, .conferenceLeague, .womensChampionsLeague,
             .faCup, .carabaoCup, .copaDelRey, .worldCup, .womensWorldCup,
             .euros, .copaAmerica, .concacafGoldCup, .concacafChampionsCup, .copaLibertadores:
            return .soccer
        case .nfl, .collegeFootball, .nba, .wnba, .mensCollegeBasketball,
             .womensCollegeBasketball, .nhl, .mlb:
            return .usSports
        case .f1, .ufc, .atp, .wta, .pga:
            return .combatAndOther
        }
    }

    var displayName: String {
        switch self {
        case .premierLeague: return "Premier League"
        case .laLiga: return "La Liga"
        case .serieA: return "Serie A"
        case .bundesliga: return "Bundesliga"
        case .ligue1: return "Ligue 1"
        case .mls: return "MLS"
        case .nwsl: return "NWSL"
        case .wsl: return "WSL"
        case .ligaMX: return "Liga MX"
        case .eredivisie: return "Eredivisie"
        case .primeiraLiga: return "Primeira Liga"
        case .championship: return "EFL Championship"
        case .championsLeague: return "UCL"
        case .europaLeague: return "Europa League"
        case .conferenceLeague: return "Conference League"
        case .womensChampionsLeague: return "UWCL"
        case .faCup: return "FA Cup"
        case .carabaoCup: return "Carabao Cup"
        case .copaDelRey: return "Copa del Rey"
        case .worldCup: return "World Cup"
        case .womensWorldCup: return "Women's World Cup"
        case .euros: return "UEFA Euro"
        case .copaAmerica: return "Copa América"
        case .concacafGoldCup: return "Gold Cup"
        case .concacafChampionsCup: return "CONCACAF Cup"
        case .copaLibertadores: return "Libertadores"
        case .nfl: return "NFL"
        case .collegeFootball: return "NCAAF"
        case .nba: return "NBA"
        case .wnba: return "WNBA"
        case .mensCollegeBasketball: return "NCAAB"
        case .womensCollegeBasketball: return "NCAAW"
        case .nhl: return "NHL"
        case .mlb: return "MLB"
        case .f1: return "Formula 1"
        case .ufc: return "UFC"
        case .atp: return "ATP Tennis"
        case .wta: return "WTA Tennis"
        case .pga: return "PGA Golf"
        }
    }

    var sportPath: String {
        switch self {
        case .premierLeague, .laLiga, .serieA, .bundesliga, .ligue1, .mls, .nwsl, .wsl,
             .ligaMX, .eredivisie, .primeiraLiga, .championship,
             .championsLeague, .europaLeague, .conferenceLeague, .womensChampionsLeague,
             .faCup, .carabaoCup, .copaDelRey, .worldCup, .womensWorldCup,
             .euros, .copaAmerica, .concacafGoldCup, .concacafChampionsCup, .copaLibertadores:
            return "soccer"
        case .nfl, .collegeFootball:
            return "football"
        case .nba, .wnba, .mensCollegeBasketball, .womensCollegeBasketball:
            return "basketball"
        case .nhl:
            return "hockey"
        case .mlb:
            return "baseball"
        case .f1:
            return "racing"
        case .ufc:
            return "mma"
        case .atp, .wta:
            return "tennis"
        case .pga:
            return "golf"
        }
    }

    var shortCode: String {
        switch self {
        case .premierLeague: return "EPL"
        case .laLiga: return "LALIGA"
        case .serieA: return "SERIE A"
        case .bundesliga: return "BUNDESLIGA"
        case .ligue1: return "LIGUE 1"
        case .mls: return "MLS"
        case .nwsl: return "NWSL"
        case .wsl: return "WSL"
        case .ligaMX: return "LIGA MX"
        case .eredivisie: return "EREDIVISIE"
        case .primeiraLiga: return "LIGA PT"
        case .championship: return "EFL"
        case .championsLeague: return "UCL"
        case .europaLeague: return "UEL"
        case .conferenceLeague: return "UECL"
        case .womensChampionsLeague: return "UWCL"
        case .faCup: return "FA CUP"
        case .carabaoCup: return "EFL CUP"
        case .copaDelRey: return "COPA"
        case .worldCup: return "WC"
        case .womensWorldCup: return "WWC"
        case .euros: return "EURO"
        case .copaAmerica: return "COPA"
        case .concacafGoldCup: return "GOLD CUP"
        case .concacafChampionsCup: return "CCC"
        case .copaLibertadores: return "LIBERTADORES"
        case .nfl: return "NFL"
        case .collegeFootball: return "NCAAF"
        case .nba: return "NBA"
        case .wnba: return "WNBA"
        case .mensCollegeBasketball: return "NCAAB"
        case .womensCollegeBasketball: return "NCAAW"
        case .nhl: return "NHL"
        case .mlb: return "MLB"
        case .f1: return "F1"
        case .ufc: return "UFC"
        case .atp: return "ATP"
        case .wta: return "WTA"
        case .pga: return "PGA"
        }
    }

    var sportSymbol: String {
        switch sportPath {
        case "soccer": return "soccerball"
        case "football": return "football.fill"
        case "basketball": return "basketball.fill"
        case "hockey": return "hockey.puck.fill"
        case "baseball": return "baseball.fill"
        case "racing": return "flag.checkered"
        case "mma": return "figure.boxing"
        case "tennis": return "tennisball.fill"
        case "golf": return "figure.golf"
        default: return "sportscourt.fill"
        }
    }

    var dedicatedChannelPhrases: [String] {
        switch self {
        case .premierLeague: return ["premier league", "sky sports premier", "sky sports pl", "epl", "peacock"]
        case .championship: return ["efl", "sky sports football", "championship"]
        case .faCup: return ["fa cup"]
        case .carabaoCup: return ["carabao", "efl cup"]
        case .nwsl: return ["nwsl", "nwsl+"]
        case .wsl: return ["wsl", "women super league"]
        case .laLiga: return ["laliga", "la liga", "laligatv", "espn deportes"]
        case .copaDelRey: return ["copa del rey"]
        case .serieA: return ["serie a"]
        case .bundesliga: return ["bundesliga"]
        case .ligue1: return ["ligue 1"]
        case .eredivisie: return ["eredivisie"]
        case .primeiraLiga: return ["primeira liga", "liga portugal"]
        case .mls: return ["mls", "mls season pass"]
        case .ligaMX: return ["liga mx", "tudn", "univision"]
        case .championsLeague: return ["champions league", "ucl", "uefa champions"]
        case .europaLeague: return ["europa league", "uel"]
        case .conferenceLeague: return ["conference league", "uecl"]
        case .womensChampionsLeague: return ["uwcl", "women champions"]
        case .worldCup: return ["world cup", "fifa"]
        case .womensWorldCup: return ["women world cup", "wwc"]
        case .euros: return ["uefa euro"]
        case .copaAmerica: return ["copa america"]
        case .concacafGoldCup: return ["gold cup"]
        case .concacafChampionsCup: return ["concacaf"]
        case .copaLibertadores: return ["libertadores"]
        case .nfl: return ["nfl network", "nfl redzone", "nfl sunday", "sky sports nfl", "nfl"]
        case .collegeFootball: return ["sec network", "big ten", "acc network", "espn u", "espnu", "ncaaf"]
        case .nba: return ["nba tv", "nbatv", "nba league pass", "nba pass", "sky sports nba", "nba"]
        case .wnba: return ["wnba", "wnba league pass"]
        case .mensCollegeBasketball: return ["ncaab", "march madness", "espn u", "espnu", "big ten", "sec network"]
        case .womensCollegeBasketball: return ["ncaaw", "sec network", "acc network"]
        case .nhl: return ["nhl network", "nhl center ice", "nhl"]
        case .mlb: return ["mlb network", "mlb extra innings", "mlb"]
        case .f1: return ["sky sports f1", "formula 1", "f1 tv", "f1tv"]
        case .ufc: return ["ufc", "ufc fight pass", "ufc ppv"]
        case .atp, .wta: return ["tennis channel", "sky sports tennis"]
        case .pga: return ["golf channel", "sky sports golf", "pga tour"]
        }
    }

    var broadcastKeywords: [String] {
        switch self {
        case .premierLeague, .championship, .faCup, .carabaoCup:
            return ["sky sports", "tnt sports", "usa", "nbc", "peacock", "bein", "dazn", "premier", "epl", "espn+"]
        case .nwsl:
            return ["nwsl", "ion", "prime", "cbs", "abc", "espn", "paramount", "nwsl+", "scripps"]
        case .wsl, .womensChampionsLeague, .womensWorldCup:
            return ["dazn", "sky sports", "bbc", "espn", "fox", "paramount", "cbs", "wsl"]
        case .laLiga, .copaDelRey:
            return ["espn", "espn+", "espn deportes", "dazn", "laliga", "premier sports", "bein"]
        case .serieA:
            return ["paramount", "cbs", "tnt sports", "dazn", "bein", "serie a"]
        case .bundesliga:
            return ["espn", "espn+", "sky", "dazn", "bundesliga", "sat.1"]
        case .ligue1, .eredivisie, .primeiraLiga:
            return ["bein", "espn", "espn+", "dazn", "ligue 1", "goltv"]
        case .mls:
            return ["apple", "mls", "fox", "fs1", "tsn", "rds"]
        case .ligaMX:
            return ["univision", "tudn", "telemundo", "vix", "fox deportes", "espn"]
        case .championsLeague, .europaLeague, .conferenceLeague:
            return ["tnt sports", "cbs", "paramount", "tudn", "univision", "bein", "dazn", "ucl", "uefa"]
        case .worldCup, .euros, .copaAmerica, .concacafGoldCup, .concacafChampionsCup, .copaLibertadores:
            return ["fox", "fs1", "telemundo", "univision", "tudn", "bein", "espn", "bbc", "itv", "tsn"]
        case .nfl, .collegeFootball:
            return ["nfl", "cbs", "fox", "nbc", "espn", "abc", "redzone", "prime", "sec", "big ten", "fs1"]
        case .nba, .wnba, .mensCollegeBasketball, .womensCollegeBasketball:
            return ["nba", "wnba", "espn", "tnt", "abc", "ion", "tbs", "tru", "cbssn", "fs1", "msg", "yes"]
        case .nhl:
            return ["nhl", "espn", "tnt", "tbs", "abc", "sportsnet", "tsn"]
        case .mlb:
            return ["mlb", "fox", "fs1", "espn", "tbs", "apple", "roku"]
        case .f1:
            return ["f1", "formula 1", "espn", "sky sports f1", "tsn"]
        case .ufc:
            return ["ufc", "espn", "ppv", "tnt sports", "fight pass"]
        case .atp, .wta:
            return ["tennis", "espn", "sky sports", "tnt sports", "tc"]
        case .pga:
            return ["golf", "pga", "cbs", "nbc", "espn"]
        }
    }
}

struct SportEvent: Identifiable, Hashable {
    let id: String
    let league: SportLeague
    let title: String
    let homeTeam: String
    let awayTeam: String
    let homeScore: String
    let awayScore: String
    let homeLogo: URL?
    let awayLogo: URL?
    let statusText: String
    let state: EventState
    let startTime: Date
    let broadcastNetworks: [String]

    enum EventState: String {
        case pre, `in`, post
    }

    var isLive: Bool { state == .in }
}

struct StandingEntry: Identifiable, Hashable {
    let id: String
    let rank: Int
    let teamName: String
    let teamLogo: URL?
    let played: String
    let wins: String
    let drawsOrTies: String
    let losses: String
    let diff: String
    let pointsOrPct: String
}

struct StandingGroup: Identifiable, Hashable {
    let id: String
    let name: String
    let entries: [StandingEntry]
}


// MARK: - Match Center Models (Stats, Timeline & Lineups)

struct MatchStatRow: Identifiable, Hashable {
    let id: String
    let label: String
    let awayValue: String
    let homeValue: String
}

struct MatchKeyEvent: Identifiable, Hashable {
    let id: String
    let clock: String
    let title: String
    let detail: String
    let teamName: String
    let iconName: String
}

struct LineupPlayer: Identifiable, Hashable {
    let id: String
    let name: String
    let jersey: String
    let position: String
    let isStarter: Bool
}

struct TeamLineup: Identifiable, Hashable {
    let id: String
    let teamName: String
    let formation: String
    let players: [LineupPlayer]
}

struct MatchSummary: Hashable {
    let eventID: String
    let stats: [MatchStatRow]
    let keyEvents: [MatchKeyEvent]
    let lineups: [TeamLineup]
    let venue: String?
}

struct IndexedChannel {
    let channel: Channel
    let cleanName: String
    let qualityBadges: [String]
    let qualityScore: Int
    let regions: Set<RegionFilter>
    let isSportsOrEvent: Bool
    let haystackLower: String
    let tokens: Set<String>
}


// MARK: - Live Stream Technical Info Badges (FHD / FPS / Codec / Audio)

struct StreamTechInfo: Equatable {
    var resolution: String?
    var fps: String?
    var videoCodec: String?
    var audioChannels: String?
    var audioCodec: String?

    func badges(fallbackChannelName: String) -> [String] {
        var result: [String] = []
        if let res = resolution, !res.isEmpty {
            result.append(res)
        } else {
            let upper = fallbackChannelName.uppercased()
            if upper.contains("4K") || upper.contains("UHD") || upper.contains("2160") {
                result.append("4K")
            } else if upper.contains("FHD") || upper.contains("1080") {
                result.append("FHD")
            } else if upper.contains("HD") || upper.contains("720") {
                result.append("HD")
            }
        }
        if let fps = fps, !fps.isEmpty {
            result.append(fps)
        } else {
            let upper = fallbackChannelName.uppercased()
            if upper.contains("60FPS") || upper.contains("60 FPS") { result.append("60 FPS") }
            else if upper.contains("50FPS") || upper.contains("50 FPS") { result.append("50 FPS") }
        }
        if let vc = videoCodec, !vc.isEmpty { result.append(vc) }
        if let ac = audioChannels, !ac.isEmpty { result.append(ac) }
        if let aud = audioCodec, !aud.isEmpty { result.append(aud) }
        return result
    }
}


// MARK: - Nuvio Live TV Group Card, Library & Discover Models

struct CategorySummary: Identifiable, Hashable {
    var id: String { name }
    let name: String
    let count: Int
    let isPinned: Bool
    let previewLogoURLs: [URL]
}

enum LibrarySubTab: String, CaseIterable, Identifiable {
    case channels = "Channels"
    case teamsAndLeagues = "Teams & Leagues"
    case reminders = "Reminders"
    var id: String { rawValue }
}

enum DiscoverFilter: String, CaseIterable, Identifiable {
    case sports = "Sports"
    case uhd4k = "4K / UHD"
    case favorites = "Saved"
    case all = "All TV"
    var id: String { rawValue }
}
FS_EOF

cat << 'FS_EOF' > "Sources/AppState.swift"
import SwiftUI
import Combine
#if os(iOS)
import UIKit
#endif

@MainActor
final class AppState: ObservableObject {
    // MARK: - Playlists & Channels
    @Published var playlists: [PlaylistConfig] = [] {
        didSet { saveCodable(playlists, key: "playlists") }
    }
    @Published var channels: [Channel] = [] {
        didSet { scheduleReindexChannels() }
    }
    @Published var favoriteChannelIDs: Set<String> = [] {
        didSet {
            UserDefaults.standard.set(Array(favoriteChannelIDs), forKey: "favoriteChannelIDs")
            rebuildQuickLists()
        }
    }
    @Published var recentChannelIDs: [String] = [] {
        didSet {
            UserDefaults.standard.set(recentChannelIDs, forKey: "recentChannelIDs")
            rebuildQuickLists()
        }
    }
    @Published var pinnedCategories: Set<String> = [] {
        didSet {
            UserDefaults.standard.set(Array(pinnedCategories), forKey: "pinnedCategories")
            scheduleFilterAndMatch()
        }
    }
    @Published var hiddenCategories: Set<String> = [] {
        didSet {
            UserDefaults.standard.set(Array(hiddenCategories), forKey: "hiddenCategories")
            scheduleFilterAndMatch()
        }
    }
    @Published var categorySortMode: CategorySortMode = .pinnedFirst {
        didSet {
            UserDefaults.standard.set(categorySortMode.rawValue, forKey: "categorySortMode")
            scheduleFilterAndMatch()
        }
    }

    // MARK: - Precomputed Fast Projections (Computed Off-Main-Thread — Zero UI Lag)
    @Published private(set) var filteredChannels: [Channel] = []
    @Published private(set) var favoriteChannels: [Channel] = []
    @Published private(set) var recentChannels: [Channel] = []
    @Published private(set) var visibleCategories: [(name: String, count: Int, isPinned: Bool)] = []
    @Published private(set) var visibleCategorySummaries: [CategorySummary] = []
    @Published private(set) var discoverSportsChannels: [Channel] = []
    @Published private(set) var discoverUHDChannels: [Channel] = []
    @Published private(set) var leagueNetworks: [Channel] = []
    @Published private(set) var matchedChannelsByEventID: [String: [Channel]] = [:]
    @Published private(set) var cleanNameCache: [String: String] = [:]
    @Published private(set) var qualityBadgesCache: [String: [String]] = [:]

    private var indexedAllChannels: [IndexedChannel] = []
    private var indexedFilteredChannels: [IndexedChannel] = []
    private var channelsByID: [String: Channel] = [:]
    private var reindexTask: Task<Void, Never>?
    private var filterTask: Task<Void, Never>?
    private var matchTask: Task<Void, Never>?

    // MARK: - Language & Country Filtering
    @Published var selectedRegions: Set<RegionFilter> = [.us, .uk, .ca, .english, .es] {
        didSet {
            saveCodable(Array(selectedRegions), key: "selectedRegions")
            scheduleFilterAndMatch()
        }
    }
    @Published var keepUnlabeledAndSports: Bool = true {
        didSet {
            UserDefaults.standard.set(keepUnlabeledAndSports, forKey: "keepUnlabeledAndSports")
            scheduleFilterAndMatch()
        }
    }
    @Published var cleanChannelNames: Bool = true {
        didSet { UserDefaults.standard.set(cleanChannelNames, forKey: "cleanChannelNames") }
    }

    // MARK: - Level 2 Playback & Buffer Settings
    @Published var defaultEngine: PlayerEngine = .auto {
        didSet { UserDefaults.standard.set(defaultEngine.rawValue, forKey: "defaultEngine") }
    }
    @Published var bufferPreset: BufferPreset = .balanced {
        didSet { UserDefaults.standard.set(bufferPreset.rawValue, forKey: "bufferPreset") }
    }
    @Published var minimizeStalling: Bool = true {
        didSet { UserDefaults.standard.set(minimizeStalling, forKey: "minimizeStalling") }
    }
    @Published var bufferWhilePaused: Bool = true {
        didSet { UserDefaults.standard.set(bufferWhilePaused, forKey: "bufferWhilePaused") }
    }
    @Published var autoReconnectSeconds: Int = 8 {
        didSet { UserDefaults.standard.set(autoReconnectSeconds, forKey: "autoReconnectSeconds") }
    }
    @Published var defaultAspectMode: VideoAspectMode = .fit {
        didSet { UserDefaults.standard.set(defaultAspectMode.rawValue, forKey: "defaultAspectMode") }
    }
    @Published var keepScreenAwake: Bool = true {
        didSet {
            UserDefaults.standard.set(keepScreenAwake, forKey: "keepScreenAwake")
            applyIdleTimer()
        }
    }
    @Published var externalPlayer: ExternalPlayerApp = .vlc {
        didSet { UserDefaults.standard.set(externalPlayer.rawValue, forKey: "externalPlayer") }
    }
    @Published var proxyConfig: ProxyConfig = ProxyConfig() {
        didSet { saveCodable(proxyConfig, key: "proxyConfig") }
    }
    @Published var sleepTimer: SleepTimerOption = .off {
        didSet { configureSleepTimer() }
    }
    @Published var sleepTimerEndsAt: Date?

    // MARK: - Refresh & Cache Settings
    @Published var playlistRefreshInterval: PlaylistRefreshInterval = .hours12 {
        didSet { UserDefaults.standard.set(playlistRefreshInterval.rawValue, forKey: "playlistRefreshInterval") }
    }
    @Published var lastPlaylistRefreshDate: Date? {
        didSet {
            if let d = lastPlaylistRefreshDate {
                UserDefaults.standard.set(d.timeIntervalSince1970, forKey: "lastPlaylistRefreshDate")
            }
        }
    }

    // MARK: - Sports Hub State & Settings
    @Published var pinnedTeams: Set<String> = ["Man United"] {
        didSet { UserDefaults.standard.set(Array(pinnedTeams), forKey: "pinnedTeams") }
    }
    @Published var manualChannelOverrides: [String: String] = [:] {
        didSet {
            UserDefaults.standard.set(manualChannelOverrides, forKey: "manualChannelOverrides")
            scheduleEventMatching()
        }
    }
    @Published var hideScores: Bool = false {
        didSet { UserDefaults.standard.set(hideScores, forKey: "hideScores") }
    }
    @Published var qualityPriorityEnabled: Bool = true {
        didSet {
            UserDefaults.standard.set(qualityPriorityEnabled, forKey: "qualityPriorityEnabled")
            scheduleFilterAndMatch()
        }
    }
    @Published var scoreRefreshInterval: ScoreRefreshInterval = .seconds60 {
        didSet { UserDefaults.standard.set(scoreRefreshInterval.rawValue, forKey: "scoreRefreshInterval") }
    }
    @Published var defaultSportCategory: SportCategory = .soccer {
        didSet { UserDefaults.standard.set(defaultSportCategory.rawValue, forKey: "defaultSportCategory") }
    }
    @Published var favoriteLeagues: [SportLeague] = [.premierLeague, .championsLeague, .nwsl, .nfl, .nba] {
        didSet { saveCodable(favoriteLeagues, key: "favoriteLeagues") }
    }
    @Published var hiddenLeagues: Set<SportLeague> = [] {
        didSet { saveCodable(Array(hiddenLeagues), key: "hiddenLeagues") }
    }
    @Published var scheduledAlertEventIDs: Set<String> = [] {
        didSet { UserDefaults.standard.set(Array(scheduledAlertEventIDs), forKey: "scheduledAlertEventIDs") }
    }

    @Published var selectedLeague: SportLeague = .premierLeague
    @Published var selectedDayOffset: Int = 0
    @Published var sportEvents: [SportEvent] = [] {
        didSet { scheduleEventMatching() }
    }
    @Published var allFavoriteEvents: [SportEvent] = [] {
        didSet { scheduleEventMatching() }
    }
    @Published var standingsGroups: [StandingGroup] = []
    @Published var isLoadingChannels: Bool = false
    @Published var isLoadingSports: Bool = false
    @Published var isLoadingMySports: Bool = false
    @Published var isLoadingStandings: Bool = false
    @Published var lastError: String?

    // MARK: - Active Playback, Backup Feeds & 4-Screen Quad Multi-View
    @Published var activeChannel: Channel? {
        didSet {
            multiViewChannels[0] = activeChannel
            applyIdleTimer()
        }
    }
    @Published var secondaryChannel: Channel? {
        didSet { multiViewChannels[1] = secondaryChannel }
    }
    @Published var multiViewChannels: [Channel?] = [nil, nil, nil, nil]
    @Published var activeEvent: SportEvent?
    @Published var activeEventFeeds: [Channel] = []
    @Published var isPlayerExpanded: Bool = false
    @Published var isInAppPiP: Bool = false
    @Published var isMultiViewPresented: Bool = false
    @Published var isSettingsPresented: Bool = false
    @Published var toastMessage: String? = nil
    private var toastTask: Task<Void, Never>?

    private var sleepTask: Task<Void, Never>?

    init() {
        loadPersistedState()
        Task {
            let cached = await PlaylistService.shared.loadCachedChannels()
            if !cached.isEmpty {
                self.channels = cached
            }
            await autoRefreshIfNeeded()
        }
    }

    // MARK: - Fast Display Helpers (O(1) Lookup)

    func displayName(for channel: Channel) -> String {
        guard cleanChannelNames else { return channel.name }
        return cleanNameCache[channel.id] ?? channel.name
    }

    func qualityBadges(for channel: Channel) -> [String] {
        qualityBadgesCache[channel.id] ?? []
    }

    func matchedChannels(for event: SportEvent) -> [Channel] {
        matchedChannelsByEventID[event.id] ?? []
    }

    var allKnownEvents: [SportEvent] {
        var seen = Set<String>()
        var combined: [SportEvent] = []
        for ev in allFavoriteEvents + sportEvents {
            if seen.insert(ev.id).inserted {
                combined.append(ev)
            }
        }
        return combined
    }

    // MARK: - Background Channel Indexing, Filtering & Event Matching

    private func scheduleReindexChannels() {
        reindexTask?.cancel()
        let rawChannels = channels
        reindexTask = Task {
            let result = await Task.detached(priority: .userInitiated) { () -> ([IndexedChannel], [String: Channel], [String: String], [String: [String]]) in
                var indexed: [IndexedChannel] = []
                indexed.reserveCapacity(rawChannels.count)
                var byID: [String: Channel] = [:]
                byID.reserveCapacity(rawChannels.count)
                var cleanMap: [String: String] = [:]
                cleanMap.reserveCapacity(rawChannels.count)
                var badgeMap: [String: [String]] = [:]
                badgeMap.reserveCapacity(rawChannels.count)

                for ch in rawChannels {
                    if byID[ch.id] != nil { continue }
                    byID[ch.id] = ch
                    let clean = ChannelNameCleaner.cleanedName(ch.name)
                    let badges = ChannelNameCleaner.qualityBadges(for: ch.name)
                    let qScore = ChannelNameCleaner.qualityScore(for: ch.name)
                    let regions = ChannelNameCleaner.detectedRegions(name: ch.name, group: ch.group)
                    let isSports = ChannelNameCleaner.isSportsOrEventGroup(ch.group, name: ch.name)
                    let hay = "\(ch.name) \(ch.group) \(ch.nowPlaying ?? "")".lowercased()

                    cleanMap[ch.id] = clean
                    if !badges.isEmpty { badgeMap[ch.id] = badges }

                    let toks = ChannelMatcher.tokenize(hay)
                    indexed.append(
                        IndexedChannel(
                            channel: ch,
                            cleanName: clean,
                            qualityBadges: badges,
                            qualityScore: qScore,
                            regions: regions,
                            isSportsOrEvent: isSports,
                            haystackLower: hay,
                            tokens: toks
                        )
                    )
                }
                return (indexed, byID, cleanMap, badgeMap)
            }.value

            guard !Task.isCancelled else { return }
            self.indexedAllChannels = result.0
            self.channelsByID = result.1
            self.cleanNameCache = result.2
            self.qualityBadgesCache = result.3
            self.scheduleFilterAndMatch()
        }
    }

    private func scheduleFilterAndMatch() {
        filterTask?.cancel()
        let allIndexed = indexedAllChannels
        let hidden = hiddenCategories
        let pinned = pinnedCategories
        let regions = selectedRegions
        let keepUnlabeled = keepUnlabeledAndSports
        let sortMode = categorySortMode
        let prioritizeQ = qualityPriorityEnabled

        filterTask = Task {
            let result = await Task.detached(priority: .userInitiated) { () -> ([IndexedChannel], [Channel], [(name: String, count: Int, isPinned: Bool)], [CategorySummary], [Channel], [Channel], [Channel]) in
                var filteredIdx: [IndexedChannel] = []
                filteredIdx.reserveCapacity(allIndexed.count)
                var counts: [String: Int] = [:]
                var previewLogos: [String: [URL]] = [:]
                var sportsDisc: [Channel] = []
                var uhdDisc: [Channel] = []

                for item in allIndexed {
                    let group = item.channel.group
                    if hidden.contains(group) { continue }
                    if !regions.isEmpty {
                        let matchesRegion = !item.regions.isDisjoint(with: regions)
                        let allowUnlabeled = keepUnlabeled && (item.regions.isEmpty || item.isSportsOrEvent)
                        if !matchesRegion && !allowUnlabeled { continue }
                    }
                    filteredIdx.append(item)
                    counts[group, default: 0] += 1
                    if let logo = item.channel.logoURL {
                        var arr = previewLogos[group] ?? []
                        if arr.count < 4 && !arr.contains(logo) {
                            arr.append(logo)
                            previewLogos[group] = arr
                        }
                    }
                    if item.isSportsOrEvent && sportsDisc.count < 90 {
                        sportsDisc.append(item.channel)
                    }
                    if item.qualityBadges.contains("4K") && uhdDisc.count < 90 {
                        uhdDisc.append(item.channel)
                    }
                }

                let rawFiltered = filteredIdx.map { $0.channel }
                let cats = counts.map { (name: $0.key, count: $0.value, isPinned: pinned.contains($0.key)) }
                let sortedCats: [(name: String, count: Int, isPinned: Bool)]
                switch sortMode {
                case .pinnedFirst:
                    sortedCats = cats.sorted { a, b in
                        if a.isPinned != b.isPinned { return a.isPinned }
                        return a.name.localizedCaseInsensitiveCompare(b.name) == .orderedAscending
                    }
                case .alphabetical:
                    sortedCats = cats.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
                case .channelCount:
                    sortedCats = cats.sorted { a, b in
                        if a.count != b.count { return a.count > b.count }
                        return a.name.localizedCaseInsensitiveCompare(b.name) == .orderedAscending
                    }
                }

                let summaries = sortedCats.map { item in
                    CategorySummary(
                        name: item.name,
                        count: item.count,
                        isPinned: item.isPinned,
                        previewLogoURLs: previewLogos[item.name] ?? []
                    )
                }

                let networks = ChannelMatcher.detectLeagueNetworks(from: filteredIdx, prioritizeQuality: prioritizeQ)
                return (filteredIdx, rawFiltered, sortedCats, summaries, networks, sportsDisc, uhdDisc)
            }.value

            guard !Task.isCancelled else { return }
            self.indexedFilteredChannels = result.0
            self.filteredChannels = result.1
            self.visibleCategories = result.2
            self.visibleCategorySummaries = result.3
            self.leagueNetworks = result.4
            self.discoverSportsChannels = result.5
            self.discoverUHDChannels = result.6
            self.rebuildQuickLists()
            self.scheduleEventMatching()
        }
    }

    private func rebuildQuickLists() {
        let favs = favoriteChannelIDs
        favoriteChannels = filteredChannels.filter { favs.contains($0.id) }
        // Safe lookup via channelsByID — NEVER crashes on duplicate channel IDs
        recentChannels = recentChannelIDs.compactMap { channelsByID[$0] }
    }

    private func scheduleEventMatching() {
        matchTask?.cancel()
        let events = allKnownEvents
        let indexed = indexedFilteredChannels
        let overrides = manualChannelOverrides
        let regions = selectedRegions
        let prioritizeQ = qualityPriorityEnabled

        guard !events.isEmpty, !indexed.isEmpty else {
            matchedChannelsByEventID = [:]
            return
        }

        matchTask = Task {
            let map = await Task.detached(priority: .userInitiated) { () -> [String: [Channel]] in
                var out: [String: [Channel]] = [:]
                out.reserveCapacity(events.count)
                for ev in events {
                    if Task.isCancelled { return [:] }
                    out[ev.id] = ChannelMatcher.matchChannels(
                        for: ev,
                        from: indexed,
                        manualOverrideID: overrides[ev.id],
                        preferredRegions: regions,
                        prioritizeQuality: prioritizeQ
                    )
                }
                return out
            }.value

            guard !Task.isCancelled else { return }
            self.matchedChannelsByEventID = map
            if let currentEvent = self.activeEvent, let updated = map[currentEvent.id] {
                self.activeEventFeeds = updated
            }
        }
    }

    func searchChannelsAsync(query: String, limit: Int = 60) async -> [Channel] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !trimmed.isEmpty else { return [] }
        let indexed = indexedFilteredChannels
        return await Task.detached(priority: .userInitiated) {
            var hits: [Channel] = []
            hits.reserveCapacity(min(limit, 60))
            for item in indexed {
                if item.haystackLower.contains(trimmed) {
                    hits.append(item.channel)
                    if hits.count >= limit { break }
                }
            }
            return hits
        }.value
    }

    var channelGroups: [String] {
        ["All", "Favorites"] + visibleCategories.map { $0.name }
    }

    func orderedLeagues(for category: SportCategory) -> [SportLeague] {
        let base = SportLeague.allCases.filter { $0.category == category && !hiddenLeagues.contains($0) }
        return base.sorted { a, b in
            let ia = favoriteLeagues.firstIndex(of: a)
            let ib = favoriteLeagues.firstIndex(of: b)
            switch (ia, ib) {
            case let (x?, y?): return x < y
            case (_?, nil): return true
            case (nil, _?): return false
            case (nil, nil): return false
            }
        }
    }

    // MARK: - Playback Controls

    func resolvedEngine(for channel: Channel) -> PlayerEngine {
        switch defaultEngine {
        case .avplayer: return .avplayer
        case .vlc: return .vlc
        case .auto:
            let lower = channel.streamURL.absoluteString.lowercased()
            if lower.hasSuffix(".ts") || lower.contains("mpegts") || proxyConfig.isEnabled {
                return .vlc
            }
            return .avplayer
        }
    }

    func play(_ channel: Channel, expand: Bool = true, forEvent event: SportEvent? = nil) {
        activeChannel = channel
        if let event {
            activeEvent = event
            var feeds = matchedChannels(for: event)
            if !feeds.contains(where: { $0.id == channel.id }) {
                feeds.insert(channel, at: 0)
            }
            activeEventFeeds = feeds
        } else {
            activeEvent = nil
            activeEventFeeds = []
        }
        recordRecent(channel)
        isInAppPiP = false
        isPlayerExpanded = expand
    }

    func openInMultiView(secondary channel: Channel) {
        if activeChannel == nil {
            activeChannel = channel
        } else if secondaryChannel == nil {
            secondaryChannel = channel
        } else if multiViewChannels[2] == nil {
            multiViewChannels[2] = channel
        } else {
            multiViewChannels[3] = channel
        }
        recordRecent(channel)
        isMultiViewPresented = true
    }

    private func recordRecent(_ channel: Channel) {
        recentChannelIDs.removeAll { $0 == channel.id }
        recentChannelIDs.insert(channel.id, at: 0)
        if recentChannelIDs.count > 20 {
            recentChannelIDs = Array(recentChannelIDs.prefix(20))
        }
    }


    // MARK: - Floating Toast Feedback

    func showToast(_ message: String) {
        toastTask?.cancel()
        withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
            toastMessage = message
        }
        toastTask = Task {
            try? await Task.sleep(nanoseconds: 2_000_000_000)
            guard !Task.isCancelled else { return }
            await MainActor.run {
                withAnimation(.easeOut(duration: 0.25)) {
                    self.toastMessage = nil
                }
            }
        }
    }

    func toggleFavorite(_ channel: Channel) {
        HapticsManager.light()
        if favoriteChannelIDs.contains(channel.id) {
            favoriteChannelIDs.remove(channel.id)
            showToast("Removed from Library")
        } else {
            favoriteChannelIDs.insert(channel.id)
            showToast("Saved to Library")
        }
    }

    func togglePinCategory(_ category: String) {
        HapticsManager.light()
        if pinnedCategories.contains(category) {
            pinnedCategories.remove(category)
            showToast("Unpinned group")
        } else {
            pinnedCategories.insert(category)
            showToast("Pinned group to top")
        }
    }

    func hideCategory(_ category: String) {
        hiddenCategories.insert(category)
        pinnedCategories.remove(category)
    }

    func unhideCategory(_ category: String) {
        hiddenCategories.remove(category)
    }

    func toggleRegion(_ region: RegionFilter) {
        if selectedRegions.contains(region) {
            selectedRegions.remove(region)
        } else {
            selectedRegions.insert(region)
        }
    }

    func togglePinnedTeam(_ team: String) {
        if pinnedTeams.contains(team) {
            pinnedTeams.remove(team)
        } else {
            pinnedTeams.insert(team)
        }
    }

    func toggleFavoriteLeague(_ league: SportLeague) {
        if let idx = favoriteLeagues.firstIndex(of: league) {
            favoriteLeagues.remove(at: idx)
        } else {
            favoriteLeagues.append(league)
        }
    }

    func toggleHiddenLeague(_ league: SportLeague) {
        if hiddenLeagues.contains(league) {
            hiddenLeagues.remove(league)
        } else {
            hiddenLeagues.insert(league)
            favoriteLeagues.removeAll { $0 == league }
        }
    }

    func setManualOverride(eventID: String, channelID: String) {
        manualChannelOverrides[eventID] = channelID
    }

    func toggleKickoffAlert(for event: SportEvent) async {
        HapticsManager.light()
        if scheduledAlertEventIDs.contains(event.id) {
            NotificationManager.shared.cancelKickoffAlert(eventID: event.id)
            scheduledAlertEventIDs.remove(event.id)
            showToast("Kickoff reminder removed")
        } else {
            let ok = await NotificationManager.shared.scheduleKickoffAlert(for: event)
            if ok {
                scheduledAlertEventIDs.insert(event.id)
                showToast("Reminder set (10m before kickoff)")
            }
        }
    }

    // MARK: - Networking

    func autoRefreshIfNeeded() async {
        guard !playlists.isEmpty, playlistRefreshInterval != .manual else { return }
        if channels.isEmpty {
            await refreshAllPlaylists()
            return
        }
        if let last = lastPlaylistRefreshDate {
            let hoursElapsed = Date().timeIntervalSince(last) / 3600.0
            if hoursElapsed >= Double(playlistRefreshInterval.rawValue) {
                await refreshAllPlaylists()
            }
        }
    }

    func refreshAllPlaylists() async {
        let activeProviders = playlists.filter { $0.isEnabled }
        guard !activeProviders.isEmpty else {
            channels = []
            PlaylistService.shared.clearCache()
            return
        }
        isLoadingChannels = true
        lastError = nil
        var loaded: [Channel] = []

        for config in activeProviders {
            do {
                let items = try await PlaylistService.shared.fetchChannels(for: config)
                loaded.append(contentsOf: items)
            } catch {
                lastError = "Failed to load \(config.name): \(error.localizedDescription)"
            }
        }
        let deduped = PlaylistService.deduplicate(loaded)
        channels = deduped
        lastPlaylistRefreshDate = Date()
        PlaylistService.shared.saveCachedChannels(deduped)
        isLoadingChannels = false
    }

    func clearChannelCache() {
        PlaylistService.shared.clearCache()
        channels = []
    }

    func targetDate(for offset: Int? = nil) -> Date {
        let dayOffset = offset ?? selectedDayOffset
        return Calendar.current.date(byAdding: .day, value: dayOffset, to: Date()) ?? Date()
    }

    func refreshSports(for league: SportLeague? = nil, dayOffset: Int? = nil) async {
        let target = league ?? selectedLeague
        let offset = dayOffset ?? selectedDayOffset
        selectedLeague = target
        selectedDayOffset = offset
        isLoadingSports = true
        do {
            let events = try await SportsService.shared.fetchEvents(for: target, date: targetDate(for: offset))
            sportEvents = sortEvents(events)
        } catch {
            lastError = "Sports refresh failed: \(error.localizedDescription)"
        }
        isLoadingSports = false
    }

    func refreshMySportsAcrossLeagues(dayOffset: Int? = nil) async {
        let offset = dayOffset ?? selectedDayOffset
        selectedDayOffset = offset
        let targetLeagues = favoriteLeagues.isEmpty
            ? [SportLeague.premierLeague, .championsLeague, .nwsl, .nfl, .nba]
            : favoriteLeagues
        isLoadingMySports = true
        let events = await SportsService.shared.fetchEventsAcrossLeagues(targetLeagues, date: targetDate(for: offset))
        allFavoriteEvents = sortEvents(events)
        isLoadingMySports = false
    }

    private func sortEvents(_ events: [SportEvent]) -> [SportEvent] {
        events.sorted { a, b in
            let aPinned = isEventPinned(a)
            let bPinned = isEventPinned(b)
            if aPinned != bPinned { return aPinned }
            if a.isLive != b.isLive { return a.isLive }
            return a.startTime < b.startTime
        }
    }

    func refreshStandings(for league: SportLeague? = nil) async {
        let target = league ?? selectedLeague
        isLoadingStandings = true
        do {
            standingsGroups = try await SportsService.shared.fetchStandings(for: target)
        } catch {
            standingsGroups = []
        }
        isLoadingStandings = false
    }

    func fetchUpcomingWeekForMySports() async {
        let targetLeagues = favoriteLeagues.isEmpty
            ? [SportLeague.premierLeague, .championsLeague, .laLiga, .nwsl, .nfl, .nba]
            : favoriteLeagues
        isLoadingMySports = true
        let events = await SportsService.shared.fetchEventsAcrossLeagues(targetLeagues, date: targetDate(for: selectedDayOffset))
        allFavoriteEvents = sortEvents(events)
        isLoadingMySports = false
    }

    func isEventPinned(_ event: SportEvent) -> Bool {
        pinnedTeams.contains { team in
            event.homeTeam.localizedCaseInsensitiveContains(team) ||
            event.awayTeam.localizedCaseInsensitiveContains(team)
        }
    }

    // MARK: - Sleep Timer & Screen Awake

    private func applyIdleTimer() {
        #if os(iOS)
        UIApplication.shared.isIdleTimerDisabled = keepScreenAwake && (activeChannel != nil || isMultiViewPresented)
        #endif
    }

    private func configureSleepTimer() {
        sleepTask?.cancel()
        guard sleepTimer != .off else {
            sleepTimerEndsAt = nil
            return
        }
        let seconds = TimeInterval(sleepTimer.rawValue * 60)
        sleepTimerEndsAt = Date().addingTimeInterval(seconds)
        sleepTask = Task {
            try? await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
            guard !Task.isCancelled else { return }
            await MainActor.run {
                self.activeChannel = nil
                self.secondaryChannel = nil
                self.multiViewChannels = [nil, nil, nil, nil]
                self.isPlayerExpanded = false
                self.isInAppPiP = false
                self.isMultiViewPresented = false
                self.sleepTimer = .off
            }
        }
    }

    // MARK: - JSON Backup & Restore

    func exportBackupData() -> Data {
        let payload = AppBackupPayload(
            playlists: playlists,
            favoriteChannelIDs: Array(favoriteChannelIDs),
            pinnedTeams: Array(pinnedTeams),
            manualChannelOverrides: manualChannelOverrides,
            hideScores: hideScores,
            selectedRegions: Array(selectedRegions),
            keepUnlabeledAndSports: keepUnlabeledAndSports,
            pinnedCategories: Array(pinnedCategories),
            hiddenCategories: Array(hiddenCategories),
            cleanChannelNames: cleanChannelNames,
            defaultEngine: defaultEngine,
            bufferPreset: bufferPreset,
            minimizeStalling: minimizeStalling,
            bufferWhilePaused: bufferWhilePaused,
            autoReconnectSeconds: autoReconnectSeconds,
            defaultAspectMode: defaultAspectMode,
            keepScreenAwake: keepScreenAwake,
            externalPlayer: externalPlayer,
            proxyConfig: proxyConfig,
            qualityPriorityEnabled: qualityPriorityEnabled,
            scoreRefreshInterval: scoreRefreshInterval,
            playlistRefreshInterval: playlistRefreshInterval,
            defaultSportCategory: defaultSportCategory.rawValue,
            favoriteLeagues: favoriteLeagues,
            hiddenLeagues: Array(hiddenLeagues)
        )
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return (try? encoder.encode(payload)) ?? Data()
    }

    func importBackupData(_ data: Data) throws {
        let payload = try JSONDecoder().decode(AppBackupPayload.self, from: data)
        playlists = payload.playlists
        favoriteChannelIDs = Set(payload.favoriteChannelIDs)
        pinnedTeams = Set(payload.pinnedTeams)
        manualChannelOverrides = payload.manualChannelOverrides
        hideScores = payload.hideScores
        selectedRegions = Set(payload.selectedRegions)
        keepUnlabeledAndSports = payload.keepUnlabeledAndSports
        pinnedCategories = Set(payload.pinnedCategories)
        hiddenCategories = Set(payload.hiddenCategories)
        cleanChannelNames = payload.cleanChannelNames
        defaultEngine = payload.defaultEngine
        bufferPreset = payload.bufferPreset
        minimizeStalling = payload.minimizeStalling
        bufferWhilePaused = payload.bufferWhilePaused
        autoReconnectSeconds = payload.autoReconnectSeconds
        defaultAspectMode = payload.defaultAspectMode
        keepScreenAwake = payload.keepScreenAwake
        externalPlayer = payload.externalPlayer
        proxyConfig = payload.proxyConfig
        qualityPriorityEnabled = payload.qualityPriorityEnabled
        scoreRefreshInterval = payload.scoreRefreshInterval
        playlistRefreshInterval = payload.playlistRefreshInterval
        defaultSportCategory = SportCategory(rawValue: payload.defaultSportCategory) ?? .soccer
        favoriteLeagues = payload.favoriteLeagues
        hiddenLeagues = Set(payload.hiddenLeagues)
    }

    // MARK: - Persistence Helpers

    private func saveCodable<T: Encodable>(_ value: T, key: String) {
        if let data = try? JSONEncoder().encode(value) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }

    private func loadCodable<T: Decodable>(_ type: T.Type, key: String) -> T? {
        guard let data = UserDefaults.standard.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }

    private func loadPersistedState() {
        let ud = UserDefaults.standard
        if let saved = loadCodable([PlaylistConfig].self, key: "playlists") { playlists = saved }
        if let favs = ud.array(forKey: "favoriteChannelIDs") as? [String] { favoriteChannelIDs = Set(favs) }
        if let recents = ud.array(forKey: "recentChannelIDs") as? [String] { recentChannelIDs = recents }
        if let pinnedCats = ud.array(forKey: "pinnedCategories") as? [String] { pinnedCategories = Set(pinnedCats) }
        if let hiddenCats = ud.array(forKey: "hiddenCategories") as? [String] { hiddenCategories = Set(hiddenCats) }
        if let sortRaw = ud.string(forKey: "categorySortMode"), let mode = CategorySortMode(rawValue: sortRaw) {
            categorySortMode = mode
        }
        if let regions = loadCodable([RegionFilter].self, key: "selectedRegions") {
            selectedRegions = Set(regions)
        } else {
            selectedRegions = [.us, .uk, .ca, .english, .es]
        }
        if ud.object(forKey: "keepUnlabeledAndSports") != nil { keepUnlabeledAndSports = ud.bool(forKey: "keepUnlabeledAndSports") }
        if ud.object(forKey: "cleanChannelNames") != nil { cleanChannelNames = ud.bool(forKey: "cleanChannelNames") }

        if let engRaw = ud.string(forKey: "defaultEngine"), let eng = PlayerEngine(rawValue: engRaw) { defaultEngine = eng }
        if ud.object(forKey: "bufferPreset") != nil, let bp = BufferPreset(rawValue: ud.integer(forKey: "bufferPreset")) { bufferPreset = bp }
        if ud.object(forKey: "minimizeStalling") != nil { minimizeStalling = ud.bool(forKey: "minimizeStalling") }
        if ud.object(forKey: "bufferWhilePaused") != nil { bufferWhilePaused = ud.bool(forKey: "bufferWhilePaused") }
        if ud.object(forKey: "autoReconnectSeconds") != nil { autoReconnectSeconds = ud.integer(forKey: "autoReconnectSeconds") }
        if let aspectRaw = ud.string(forKey: "defaultAspectMode"), let aspect = VideoAspectMode(rawValue: aspectRaw) { defaultAspectMode = aspect }
        if ud.object(forKey: "keepScreenAwake") != nil { keepScreenAwake = ud.bool(forKey: "keepScreenAwake") }
        if let extRaw = ud.string(forKey: "externalPlayer"), let ext = ExternalPlayerApp(rawValue: extRaw) { externalPlayer = ext }
        if let proxy = loadCodable(ProxyConfig.self, key: "proxyConfig") { proxyConfig = proxy }

        if ud.object(forKey: "playlistRefreshInterval") != nil, let pri = PlaylistRefreshInterval(rawValue: ud.integer(forKey: "playlistRefreshInterval")) {
            playlistRefreshInterval = pri
        }
        let ts = ud.double(forKey: "lastPlaylistRefreshDate")
        if ts > 0 { lastPlaylistRefreshDate = Date(timeIntervalSince1970: ts) }

        if let pinned = ud.array(forKey: "pinnedTeams") as? [String] { pinnedTeams = Set(pinned) }
        if let overrides = ud.dictionary(forKey: "manualChannelOverrides") as? [String: String] { manualChannelOverrides = overrides }
        hideScores = ud.bool(forKey: "hideScores")
        if ud.object(forKey: "qualityPriorityEnabled") != nil { qualityPriorityEnabled = ud.bool(forKey: "qualityPriorityEnabled") }
        if ud.object(forKey: "scoreRefreshInterval") != nil, let sri = ScoreRefreshInterval(rawValue: ud.integer(forKey: "scoreRefreshInterval")) {
            scoreRefreshInterval = sri
        }
        if let catRaw = ud.string(forKey: "defaultSportCategory"), let cat = SportCategory(rawValue: catRaw) {
            defaultSportCategory = cat
        }
        if let favLeagues = loadCodable([SportLeague].self, key: "favoriteLeagues") { favoriteLeagues = favLeagues }
        if let hidLeagues = loadCodable([SportLeague].self, key: "hiddenLeagues") { hiddenLeagues = Set(hidLeagues) }
        if let alerts = ud.array(forKey: "scheduledAlertEventIDs") as? [String] { scheduledAlertEventIDs = Set(alerts) }
    }
}
FS_EOF

cat << 'FS_EOF' > "Sources/LibraryView.swift"
import SwiftUI

struct LibraryView: View {
    @EnvironmentObject var appState: AppState
    @State private var selectedSubTab: LibrarySubTab = .channels
    @State private var newTeamName: String = ""
    @State private var selectedEvent: SportEvent?

    private var reminderEvents: [SportEvent] {
        appState.allKnownEvents
            .filter { appState.scheduledAlertEventIDs.contains($0.id) }
            .sorted { $0.startTime < $1.startTime }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                // Top-Right Nuvio Settings Avatar Row
                HStack {
                    Spacer()
                    NuvioSettingsButton {
                        appState.isSettingsPresented = true
                    }
                }

                // Bold Nuvio Display Title
                HStack(alignment: .center) {
                    Text("Library")
                        .nuvioDisplayTitle()
                    Spacer()
                    Button {
                        HapticsManager.light()
                        appState.isMultiViewPresented = true
                    } label: {
                        Image(systemName: "rectangle.grid.2x2")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(Color.white.opacity(0.85))
                            .frame(width: 36, height: 36)
                    }
                    .buttonStyle(.plain)
                }

                // Outlined Nuvio Sub-Tab Pills
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(LibrarySubTab.allCases) { tab in
                            let active = selectedSubTab == tab
                            Button {
                                HapticsManager.selection()
                                selectedSubTab = tab
                            } label: {
                                Text(tab.rawValue)
                                    .font(.subheadline.weight(active ? .bold : .semibold))
                                    .padding(.horizontal, 16)
                                    .padding(.vertical, 8)
                                    .background(
                                        active ? FjordTheme.cardElevated : Color.clear,
                                        in: Capsule()
                                    )
                                    .overlay(
                                        Capsule().stroke(
                                            active ? Color.white.opacity(0.7) : Color.white.opacity(0.18),
                                            lineWidth: active ? 1.3 : 1
                                        )
                                    )
                                    .foregroundStyle(active ? Color.white : FjordTheme.mutedText)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                // Content
                switch selectedSubTab {
                case .channels:
                    savedChannelsSection
                case .teamsAndLeagues:
                    teamsAndLeaguesSection
                case .reminders:
                    remindersSection
                }
            }
            .padding(.horizontal)
            .padding(.top, 6)
            .padding(.bottom, 120)
        }
        .background(Color.black.ignoresSafeArea())
        .sheet(item: $selectedEvent) { event in
            EventChannelsSheet(event: event)
                .environmentObject(appState)
        }
    }

    @ViewBuilder
    private var savedChannelsSection: some View {
        if appState.favoriteChannels.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Text("Your library is empty")
                    .font(.headline.bold())
                    .foregroundStyle(.white)
                Text("Saved channels will appear here after you tap the bookmark icon in Live TV or Search.")
                    .font(.subheadline)
                    .foregroundStyle(FjordTheme.mutedText)
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .fjordCard(cornerRadius: 18)
        } else {
            LazyVStack(spacing: 0) {
                ForEach(appState.favoriteChannels) { channel in
                    ChannelRowCard(
                        channel: channel,
                        displayName: appState.displayName(for: channel),
                        qualityBadges: appState.qualityBadges(for: channel),
                        isPlaying: appState.activeChannel?.id == channel.id,
                        isFavorite: true,
                        onToggleFavorite: { appState.toggleFavorite(channel) }
                    )
                    .onTapGesture {
                        HapticsManager.light()
                        appState.play(channel)
                    }
                }
            }
            .background(FjordTheme.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(FjordTheme.border, lineWidth: 1))
        }
    }

    private var teamsAndLeaguesSection: some View {
        VStack(alignment: .leading, spacing: 18) {
            // Pinned Teams Card
            VStack(alignment: .leading, spacing: 12) {
                Text("Pinned Teams")
                    .font(.headline.bold())
                    .foregroundStyle(.white)

                if appState.pinnedTeams.isEmpty {
                    Text("Add your favorite teams below to prioritize their matches in Home, Sports, and Following.")
                        .font(.caption)
                        .foregroundStyle(FjordTheme.mutedText)
                } else {
                    ForEach(Array(appState.pinnedTeams).sorted(), id: \.self) { team in
                        HStack {
                            Image(systemName: "pin.fill")
                                .font(.caption)
                                .foregroundStyle(.white)
                            Text(team)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.white)
                            Spacer()
                            Button {
                                HapticsManager.light()
                                appState.togglePinnedTeam(team)
                                appState.showToast("Unpinned \(team)")
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundStyle(FjordTheme.mutedText)
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.vertical, 4)
                    }
                }

                HStack(spacing: 8) {
                    TextField("Add team (e.g. Man United, Arsenal)", text: $newTeamName)
                        .font(.subheadline)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 9)
                        .background(FjordTheme.cardElevated, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .foregroundStyle(.white)
                    Button("Add") {
                        let trimmed = newTeamName.trimmingCharacters(in: .whitespacesAndNewlines)
                        if !trimmed.isEmpty {
                            HapticsManager.light()
                            appState.togglePinnedTeam(trimmed)
                            appState.showToast("Pinned \(trimmed)")
                            newTeamName = ""
                        }
                    }
                    .font(.subheadline.bold())
                    .padding(.horizontal, 16)
                    .padding(.vertical, 9)
                    .background(Color.white, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .foregroundStyle(.black)
                    .buttonStyle(.plain)
                }
            }
            .padding(16)
            .fjordCard(cornerRadius: 18)

            // Followed Leagues Quick Picker
            VStack(alignment: .leading, spacing: 12) {
                Text("Followed Leagues")
                    .font(.headline.bold())
                    .foregroundStyle(.white)

                ForEach(SportCategory.allCases) { category in
                    Text(category.rawValue.uppercased())
                        .font(.caption2.bold())
                        .tracking(1.1)
                        .foregroundStyle(FjordTheme.mutedText)
                        .padding(.top, 4)

                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 135), spacing: 8)], spacing: 8) {
                        ForEach(SportLeague.allCases.filter { $0.category == category }) { league in
                            let isFav = appState.favoriteLeagues.contains(league)
                            Button {
                                HapticsManager.selection()
                                appState.toggleFavoriteLeague(league)
                                appState.showToast(isFav ? "Unfollowed \(league.displayName)" : "Following \(league.displayName)")
                            } label: {
                                HStack(spacing: 6) {
                                    Image(systemName: isFav ? "star.fill" : "star")
                                        .font(.caption2)
                                        .foregroundStyle(isFav ? Color.white : FjordTheme.mutedText)
                                    Text(league.displayName)
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(isFav ? Color.white : FjordTheme.mutedText)
                                        .lineLimit(1)
                                    Spacer()
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 9)
                                .background(isFav ? FjordTheme.cardElevated : Color.clear, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                                        .stroke(isFav ? Color.white.opacity(0.45) : FjordTheme.border, lineWidth: 1)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .padding(16)
            .fjordCard(cornerRadius: 18)
        }
    }

    @ViewBuilder
    private var remindersSection: some View {
        if reminderEvents.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Text("No kickoff reminders")
                    .font(.headline.bold())
                    .foregroundStyle(.white)
                Text("Tap the bell icon on any upcoming match card in Sports to get notified 10 minutes before kickoff.")
                    .font(.subheadline)
                    .foregroundStyle(FjordTheme.mutedText)
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .fjordCard(cornerRadius: 18)
        } else {
            LazyVStack(spacing: 12) {
                ForEach(reminderEvents) { event in
                    NuvioGradientMatchCard(
                        event: event,
                        matchedChannels: appState.matchedChannels(for: event),
                        hideScores: appState.hideScores,
                        isPinned: appState.isEventPinned(event),
                        hasAlert: true,
                        onToggleAlert: { Task { await appState.toggleKickoffAlert(for: event) } }
                    )
                    .onTapGesture { selectedEvent = event }
                }
            }
        }
    }
}
FS_EOF

cat << 'FS_EOF' > "Sources/HomeView.swift"
import SwiftUI

struct HomeView: View {
    @EnvironmentObject var appState: AppState
    @State private var selectedEvent: SportEvent?
    @State private var heroIndex: Int = 0

    private var featuredEvents: [SportEvent] {
        let source = appState.allFavoriteEvents.isEmpty ? appState.sportEvents : appState.allFavoriteEvents
        return Array(source.prefix(7))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                // Full-Bleed Nuvio-Style Featured Match Hero Carousel
                ZStack(alignment: .topTrailing) {
                    if appState.isLoadingMySports && featuredEvents.isEmpty {
                        RoundedRectangle(cornerRadius: 0)
                            .fill(FjordTheme.card)
                            .frame(height: 390)
                            .skeletonShimmer()
                    } else if featuredEvents.isEmpty {
                        emptyHeroBanner
                    } else {
                        VStack(spacing: 12) {
                            TabView(selection: $heroIndex) {
                                ForEach(Array(featuredEvents.enumerated()), id: \.element.id) { idx, event in
                                    FeaturedMatchHeroSlide(
                                        event: event,
                                        matchedChannels: appState.matchedChannels(for: event),
                                        hideScores: appState.hideScores,
                                        onPrimaryAction: {
                                            HapticsManager.light()
                                            if let firstFeed = appState.matchedChannels(for: event).first {
                                                appState.play(firstFeed, expand: true, forEvent: event)
                                            } else {
                                                selectedEvent = event
                                            }
                                        },
                                        onDetailsTap: {
                                            selectedEvent = event
                                        }
                                    )
                                    .tag(idx)
                                }
                            }
                            .tabViewStyle(.page(indexDisplayMode: .never))
                            .frame(height: 375)

                            // Nuvio-Style Custom Pagination Dots (active white pill + muted dots)
                            HStack(spacing: 7) {
                                ForEach(0..<featuredEvents.count, id: \.self) { idx in
                                    Capsule()
                                        .fill(idx == heroIndex ? Color.white : Color.white.opacity(0.32))
                                        .frame(width: idx == heroIndex ? 22 : 7, height: 6)
                                        .animation(.easeInOut(duration: 0.2), value: heroIndex)
                                }
                            }
                        }
                    }

                    // Floating Top-Right Nuvio Settings Avatar Button
                    NuvioSettingsButton {
                        appState.isSettingsPresented = true
                    }
                    .padding(.top, 12)
                    .padding(.trailing, 16)
                }

                // Continue Watching Shelf (Wide Dark Nuvio Cards)
                if !appState.recentChannels.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Continue Watching")
                            .font(.title3.bold())
                            .foregroundStyle(.white)
                            .padding(.horizontal)

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
                                ForEach(appState.recentChannels) { channel in
                                    ContinueWatchingCard(
                                        channel: channel,
                                        displayName: appState.displayName(for: channel),
                                        qualityBadges: appState.qualityBadges(for: channel),
                                        isActive: appState.activeChannel?.id == channel.id
                                    )
                                    .onTapGesture {
                                        HapticsManager.light()
                                        appState.play(channel)
                                    }
                                }
                            }
                            .padding(.horizontal)
                        }
                    }
                }

                // Saved / Pinned Channels Shelf
                VStack(alignment: .leading, spacing: 12) {
                    Text("Saved Channels")
                        .font(.title3.bold())
                        .foregroundStyle(.white)
                        .padding(.horizontal)

                    if appState.favoriteChannels.isEmpty {
                        Text("Bookmark channels in Live TV or Search to pin them here for 1-tap launch.")
                            .font(.subheadline)
                            .foregroundStyle(FjordTheme.mutedText)
                            .padding(16)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .fjordCard(cornerRadius: 16)
                            .padding(.horizontal)
                    } else {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
                                ForEach(appState.favoriteChannels) { channel in
                                    PinnedChannelTile(
                                        channel: channel,
                                        displayName: appState.displayName(for: channel),
                                        isActive: appState.activeChannel?.id == channel.id
                                    )
                                    .onTapGesture {
                                        HapticsManager.light()
                                        appState.play(channel)
                                    }
                                }
                            }
                            .padding(.horizontal)
                        }
                    }
                }
            }
            .padding(.bottom, 120)
        }
        .background(Color.black.ignoresSafeArea())
        .sheet(item: $selectedEvent) { event in
            EventChannelsSheet(event: event)
                .environmentObject(appState)
        }
        .task {
            if appState.allFavoriteEvents.isEmpty {
                await appState.refreshMySportsAcrossLeagues()
            }
        }
    }

    private var emptyHeroBanner: some View {
        ZStack(alignment: .bottom) {
            LinearGradient(
                colors: [Color(red: 0.14, green: 0.14, blue: 0.18), Color.black],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(height: 310)

            VStack(spacing: 10) {
                Image(systemName: "sportscourt.fill")
                    .font(.system(size: 36))
                    .foregroundStyle(.white.opacity(0.85))
                Text("F SPORT")
                    .font(.system(size: 28, weight: .black))
                    .tracking(4)
                    .foregroundStyle(.white)
                Text("No featured fixtures today • Open Sports to browse upcoming matchdays")
                    .font(.caption)
                    .foregroundStyle(FjordTheme.mutedText)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
            }
            .padding(.bottom, 34)
        }
    }
}

struct FeaturedMatchHeroSlide: View {
    let event: SportEvent
    let matchedChannels: [Channel]
    let hideScores: Bool
    let onPrimaryAction: () -> Void
    let onDetailsTap: () -> Void

    private static let heroPalettes: [(Color, Color)] = [
        (Color(red: 0.14, green: 0.22, blue: 0.42), Color(red: 0.36, green: 0.10, blue: 0.14)),
        (Color(red: 0.28, green: 0.12, blue: 0.34), Color(red: 0.10, green: 0.18, blue: 0.28)),
        (Color(red: 0.34, green: 0.20, blue: 0.08), Color(red: 0.14, green: 0.12, blue: 0.22)),
        (Color(red: 0.08, green: 0.26, blue: 0.26), Color(red: 0.22, green: 0.12, blue: 0.16))
    ]

    private var gradientPair: (Color, Color) {
        let idx = abs((event.awayTeam + event.homeTeam).hashValue) % Self.heroPalettes.count
        return Self.heroPalettes[idx]
    }

    private var metaLine: String {
        let timeStr: String
        if event.isLive {
            timeStr = "LIVE • \(event.statusText)"
        } else if event.state == .post {
            timeStr = event.statusText
        } else {
            let df = DateFormatter()
            df.dateFormat = "EEE h:mm a"
            timeStr = df.string(from: event.startTime)
        }
        return "\(event.league.displayName)  •  \(timeStr)"
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            // Dual-team color backdrop fading cleanly into OLED black
            LinearGradient(
                colors: [gradientPair.0.opacity(0.9), gradientPair.1.opacity(0.65), Color.black],
                startPoint: .topLeading,
                endPoint: .bottom
            )

            VStack(spacing: 16) {
                Spacer()

                // Large Team Crests + Score / VS
                HStack(spacing: 24) {
                    VStack(spacing: 8) {
                        ZStack {
                            Circle()
                                .fill(Color.white.opacity(0.95))
                                .frame(width: 70, height: 70)
                            AsyncImage(url: event.awayLogo) { img in
                                img.resizable().scaledToFit().padding(10)
                            } placeholder: {
                                Image(systemName: "shield.fill").font(.title).foregroundStyle(.gray)
                            }
                            .frame(width: 64, height: 64)
                        }
                        Text(event.awayTeam)
                            .font(.subheadline.bold())
                            .foregroundStyle(.white)
                            .lineLimit(1)
                    }
                    .frame(width: 110)

                    VStack(spacing: 4) {
                        if event.state == .pre {
                            Text("VS")
                                .font(.title2.weight(.black))
                                .foregroundStyle(Color.white.opacity(0.7))
                        } else {
                            Text(hideScores ? "— : —" : "\(event.awayScore) - \(event.homeScore)")
                                .font(.system(size: 30, weight: .black).monospacedDigit())
                                .foregroundStyle(.white)
                        }
                        if event.isLive {
                            HStack(spacing: 4) {
                                Circle().fill(FjordTheme.liveRed).frame(width: 6, height: 6)
                                Text("LIVE")
                                    .font(.system(size: 10, weight: .heavy))
                                    .foregroundStyle(FjordTheme.liveRed)
                            }
                        }
                    }

                    VStack(spacing: 8) {
                        ZStack {
                            Circle()
                                .fill(Color.white.opacity(0.95))
                                .frame(width: 70, height: 70)
                            AsyncImage(url: event.homeLogo) { img in
                                img.resizable().scaledToFit().padding(10)
                            } placeholder: {
                                Image(systemName: "shield.fill").font(.title).foregroundStyle(.gray)
                            }
                            .frame(width: 64, height: 64)
                        }
                        Text(event.homeTeam)
                            .font(.subheadline.bold())
                            .foregroundStyle(.white)
                            .lineLimit(1)
                    }
                    .frame(width: 110)
                }

                // Metadata strip (matches Nuvio's "Movie • Action • 2h 29m • 2018" line)
                Text(metaLine)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color.white.opacity(0.85))
                    .lineLimit(1)

                // Crisp White Nuvio Pill CTA ("Watch Live" or "View Details")
                HStack(spacing: 10) {
                    Button(action: onPrimaryAction) {
                        HStack(spacing: 6) {
                            Image(systemName: matchedChannels.isEmpty ? "sportscourt.fill" : "play.fill")
                                .font(.caption.bold())
                            Text(matchedChannels.isEmpty ? "View Details" : "Watch Live")
                                .font(.subheadline.bold())
                        }
                        .foregroundStyle(.black)
                        .padding(.horizontal, 26)
                        .padding(.vertical, 12)
                        .background(Color.white, in: Capsule())
                    }
                    .buttonStyle(.plain)

                    if !matchedChannels.isEmpty {
                        Button(action: onDetailsTap) {
                            Text("Details")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 18)
                                .padding(.vertical, 12)
                                .background(Color.white.opacity(0.14), in: Capsule())
                                .overlay(Capsule().stroke(Color.white.opacity(0.22), lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.bottom, 16)
            }
            .padding(.horizontal)
        }
    }
}

struct ContinueWatchingCard: View {
    let channel: Channel
    let displayName: String
    let qualityBadges: [String]
    let isActive: Bool

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(FjordTheme.card)
                .frame(width: 215, height: 122)

            // Centered faint logo backdrop
            AsyncImage(url: channel.logoURL) { image in
                image.resizable().scaledToFit().padding(22)
            } placeholder: {
                Image(systemName: "tv.fill")
                    .font(.title)
                    .foregroundStyle(Color.white.opacity(0.2))
            }
            .frame(width: 215, height: 122)
            .opacity(0.85)

            LinearGradient(
                colors: [Color.clear, Color.black.opacity(0.88)],
                startPoint: .top,
                endPoint: .bottom
            )
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Spacer()
                    Text(qualityBadges.first ?? "LIVE")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(Color.black.opacity(0.65), in: Capsule())
                }
                Spacer()
                Text(displayName)
                    .font(.caption.bold())
                    .foregroundStyle(.white)
                    .lineLimit(1)
                Text(channel.group)
                    .font(.caption2)
                    .foregroundStyle(FjordTheme.mutedText)
                    .lineLimit(1)
            }
            .padding(10)
        }
        .frame(width: 215, height: 122)
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(isActive ? Color.white : FjordTheme.border, lineWidth: isActive ? 1.5 : 1)
        )
    }
}

struct PinnedChannelTile: View {
    let channel: Channel
    let displayName: String
    let isActive: Bool

    var body: some View {
        VStack(spacing: 8) {
            ZStack {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(FjordTheme.card)
                    .frame(width: 96, height: 96)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(isActive ? Color.white : FjordTheme.border, lineWidth: isActive ? 1.6 : 1)
                    )

                AsyncImage(url: channel.logoURL) { image in
                    image.resizable().scaledToFit().padding(14)
                } placeholder: {
                    Image(systemName: "tv.fill")
                        .font(.title2)
                        .foregroundStyle(Color.white.opacity(0.45))
                }
                .frame(width: 88, height: 88)
            }

            Text(displayName)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(.white)
                .lineLimit(2)
                .multilineTextAlignment(.center)
                .frame(width: 96)
        }
    }
}
FS_EOF

cat << 'FS_EOF' > "Sources/SearchView.swift"
import SwiftUI

struct SearchView: View {
    @EnvironmentObject var appState: AppState
    @State private var query: String = ""
    @State private var matchingChannels: [Channel] = []
    @State private var discoverFilter: DiscoverFilter = .sports
    @State private var selectedEvent: SportEvent?

    private var matchingEvents: [SportEvent] {
        let q = query.trimmingCharacters(in: .whitespaces)
        guard !q.isEmpty else { return [] }
        return appState.allKnownEvents.filter {
            $0.homeTeam.localizedCaseInsensitiveContains(q) ||
            $0.awayTeam.localizedCaseInsensitiveContains(q) ||
            $0.league.displayName.localizedCaseInsensitiveContains(q)
        }
    }

    private var discoverChannels: [Channel] {
        switch discoverFilter {
        case .sports:
            let base = appState.discoverSportsChannels.isEmpty ? appState.leagueNetworks : appState.discoverSportsChannels
            return Array(base.prefix(60))
        case .uhd4k:
            return Array(appState.discoverUHDChannels.prefix(60))
        case .favorites:
            return Array(appState.favoriteChannels.prefix(60))
        case .all:
            return Array(appState.filteredChannels.prefix(60))
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                // Top-right My Settings button
                HStack {
                    Spacer()
                    NuvioSettingsButton {
                        appState.isSettingsPresented = true
                    }
                }

                Text("Search")
                    .nuvioDisplayTitle()

                // Nuvio Top Rounded Search Input
                HStack(spacing: 10) {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(FjordTheme.mutedText)
                    TextField("Search channels, teams, leagues...", text: $query)
                        .font(.subheadline)
                        .foregroundStyle(.white)
                        .autocorrectionDisabled()
                    if !query.isEmpty {
                        Button {
                            query = ""
                            matchingChannels = []
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundStyle(FjordTheme.mutedText)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 13)
                .background(FjordTheme.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(FjordTheme.border, lineWidth: 1))

                if query.trimmingCharacters(in: .whitespaces).isEmpty {
                    // Nuvio Discover Section (3-Column Poster-Style Channel Grid)
                    Text("Discover")
                        .font(.system(size: 26, weight: .heavy))
                        .tracking(-0.4)
                        .foregroundStyle(.white)
                        .padding(.top, 4)

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(DiscoverFilter.allCases) { filter in
                                let active = discoverFilter == filter
                                Button {
                                    HapticsManager.selection()
                                    discoverFilter = filter
                                } label: {
                                    HStack(spacing: 5) {
                                        Text(filter.rawValue)
                                        Image(systemName: "chevron.down")
                                            .font(.system(size: 9, weight: .bold))
                                    }
                                    .font(.caption.weight(.semibold))
                                    .padding(.horizontal, 13)
                                    .padding(.vertical, 8)
                                    .background(active ? FjordTheme.cardElevated : FjordTheme.card, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                                            .stroke(active ? Color.white.opacity(0.55) : FjordTheme.border, lineWidth: 1)
                                    )
                                    .foregroundStyle(active ? Color.white : FjordTheme.mutedText)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    if discoverChannels.isEmpty {
                        ContentUnavailableView(
                            "No Channels Yet",
                            systemImage: "tv.slash",
                            description: Text("Add a playlist in My Settings (top-right gear) to populate Discover.")
                        )
                        .padding(.vertical, 36)
                    } else {
                        LazyVGrid(
                            columns: [
                                GridItem(.flexible(), spacing: 10),
                                GridItem(.flexible(), spacing: 10),
                                GridItem(.flexible(), spacing: 10)
                            ],
                            spacing: 14
                        ) {
                            ForEach(discoverChannels) { channel in
                                DiscoverPosterCard(
                                    channel: channel,
                                    displayName: appState.displayName(for: channel),
                                    qualityBadges: appState.qualityBadges(for: channel)
                                )
                                .onTapGesture {
                                    HapticsManager.light()
                                    appState.play(channel)
                                }
                            }
                        }
                    }
                } else if matchingEvents.isEmpty && matchingChannels.isEmpty {
                    ContentUnavailableView(
                        "No Results for \"\(query)\"",
                        systemImage: "tv.slash",
                        description: Text("Try a shorter keyword or check your region filters in My Settings.")
                    )
                    .padding(.vertical, 44)
                } else {
                    if !matchingEvents.isEmpty {
                        Text("Sports Fixtures (\(matchingEvents.count))")
                            .font(.caption.bold())
                            .foregroundStyle(FjordTheme.mutedText)
                        ForEach(matchingEvents) { event in
                            NuvioGradientMatchCard(
                                event: event,
                                matchedChannels: appState.matchedChannels(for: event),
                                hideScores: appState.hideScores,
                                isPinned: appState.isEventPinned(event),
                                hasAlert: appState.scheduledAlertEventIDs.contains(event.id),
                                onToggleAlert: { Task { await appState.toggleKickoffAlert(for: event) } }
                            )
                            .onTapGesture { selectedEvent = event }
                        }
                    }

                    if !matchingChannels.isEmpty {
                        Text("Live TV Channels (\(matchingChannels.count))")
                            .font(.caption.bold())
                            .foregroundStyle(FjordTheme.mutedText)
                        LazyVStack(spacing: 0) {
                            ForEach(matchingChannels) { channel in
                                ChannelRowCard(
                                    channel: channel,
                                    displayName: appState.displayName(for: channel),
                                    qualityBadges: appState.qualityBadges(for: channel),
                                    isPlaying: appState.activeChannel?.id == channel.id,
                                    isFavorite: appState.favoriteChannelIDs.contains(channel.id),
                                    onToggleFavorite: { appState.toggleFavorite(channel) }
                                )
                                .onTapGesture {
                                    HapticsManager.light()
                                    appState.play(channel)
                                }
                            }
                        }
                        .background(FjordTheme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(FjordTheme.border, lineWidth: 1))
                    }
                }
            }
            .padding(.horizontal)
            .padding(.top, 6)
            .padding(.bottom, 120)
        }
        .background(Color.black.ignoresSafeArea())
        .task(id: query) {
            try? await Task.sleep(nanoseconds: 180_000_000)
            guard !Task.isCancelled else { return }
            matchingChannels = await appState.searchChannelsAsync(query: query, limit: 60)
        }
        .sheet(item: $selectedEvent) { event in
            EventChannelsSheet(event: event)
                .environmentObject(appState)
        }
    }
}

struct DiscoverPosterCard: View {
    let channel: Channel
    let displayName: String
    let qualityBadges: [String]

    private var badgeText: String {
        if qualityBadges.contains("4K") { return "UHD" }
        if qualityBadges.contains("FHD") { return "FHD" }
        return "LIVE"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            VStack(spacing: 6) {
                HStack {
                    Text(channel.group)
                        .font(.system(size: 8, weight: .bold))
                        .foregroundStyle(FjordTheme.mutedText)
                        .lineLimit(1)
                    Spacer()
                    Text(badgeText)
                        .font(.system(size: 8, weight: .heavy))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 2)
                        .background(Color.white.opacity(0.16), in: Capsule())
                }

                ZStack {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(Color.white.opacity(0.95))
                        .frame(height: 68)
                    AsyncImage(url: channel.logoURL) { img in
                        img.resizable().scaledToFit().padding(6)
                    } placeholder: {
                        Image(systemName: "tv.fill")
                            .font(.title3)
                            .foregroundStyle(.gray)
                    }
                    .frame(height: 60)
                }

                Text(displayName)
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(.white)
                    .lineLimit(2)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(8)
            .background(FjordTheme.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(FjordTheme.border, lineWidth: 1))

            Text(displayName)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(Color.white.opacity(0.88))
                .lineLimit(1)
        }
    }
}
FS_EOF

cat << 'FS_EOF' > "Sources/LiveTVView.swift"
import SwiftUI

struct LiveTVView: View {
    @EnvironmentObject var appState: AppState

    @State private var expandedGroups: Set<String> = []
    @State private var showRecentExpanded: Bool = false
    @State private var selectedGroupFilter: String? = nil
    @State private var showCategoryDrawer: Bool = false
    @State private var showSearchField: Bool = false
    @State private var inlineSearchText: String = ""
    @State private var searchResults: [Channel] = []

    // Fjord Inline Player States
    @State private var inlineEngine: PlayerEngine = .avplayer
    @State private var inlineReloadToken = UUID()
    @State private var inlinePiPTrigger: UUID? = nil
    @State private var pendingInlinePiP: Bool = false
    @State private var inlineMuted = false
    @State private var inlinePaused = false
    @State private var inlineSeekRequest: PlayerSeekRequest? = nil
    @State private var showInlineControls = true
    @State private var inlineTechInfo = StreamTechInfo()
    @State private var inlineAudioTracks: [PlayerTrack] = []
    @State private var inlineSubtitleTracks: [PlayerTrack] = []
    @State private var inlineSelectedAudioID: String?
    @State private var inlineSelectedSubtitleID: String?
    @State private var showInlineTracksSheet: Bool = false
    @State private var groupPageLimits: [String: Int] = [:]

    private var displayedGroups: [CategorySummary] {
        if let filter = selectedGroupFilter {
            return appState.visibleCategorySummaries.filter { $0.name == filter }
        }
        return appState.visibleCategorySummaries
    }

    var body: some View {
        ZStack(alignment: .leading) {
            Color.black.ignoresSafeArea()

            VStack(spacing: 0) {
                // Top-Right Nuvio Settings Avatar
                HStack {
                    Spacer()
                    NuvioSettingsButton {
                        appState.isSettingsPresented = true
                    }
                }
                .padding(.horizontal)
                .padding(.top, 6)

                // Bold Nuvio "Live TV" Header + Overflow Menu
                HStack(alignment: .center) {
                    Text("Live TV")
                        .nuvioDisplayTitle()
                    Spacer()
                    Menu {
                        Button {
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                                showCategoryDrawer = true
                            }
                        } label: {
                            Label("Open Category Drawer", systemImage: "sidebar.left")
                        }
                        Picker("Sort Groups", selection: $appState.categorySortMode) {
                            ForEach(CategorySortMode.allCases) { mode in
                                Text(mode.rawValue).tag(mode)
                            }
                        }
                        Button {
                            Task { await appState.refreshAllPlaylists() }
                        } label: {
                            Label("Refresh Playlists", systemImage: "arrow.clockwise")
                        }
                    } label: {
                        Image(systemName: "ellipsis")
                            .rotationEffect(.degrees(90))
                            .font(.title3.weight(.semibold))
                            .foregroundStyle(.white)
                            .frame(width: 36, height: 36)
                    }
                }
                .padding(.horizontal)
                .padding(.bottom, 8)

                // Fjord Edge-to-Edge Inline Video Player + Now Playing Strip (pins cleanly when playing)
                if let active = appState.activeChannel,
                   !appState.isPlayerExpanded && !appState.isMultiViewPresented && !appState.isInAppPiP {
                    inlinePlayerSection(active: active)
                }

                // Main Scrollable Nuvio Live TV Area
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        // Nuvio Quick-Action Icon Row
                        HStack(spacing: 0) {
                            quickActionButton(icon: "magnifyingglass", title: "Search", active: showSearchField) {
                                withAnimation(.easeInOut(duration: 0.2)) {
                                    showSearchField.toggle()
                                    if !showSearchField {
                                        inlineSearchText = ""
                                        searchResults = []
                                    }
                                }
                            }
                            quickActionButton(icon: "line.3.horizontal", title: "Groups", active: showCategoryDrawer) {
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                                    showCategoryDrawer = true
                                }
                            }
                            quickActionButton(icon: "rectangle.grid.2x2", title: "Multiview", active: false) {
                                appState.isMultiViewPresented = true
                            }
                            quickActionButton(icon: "bookmark.fill", title: "Saved", active: selectedGroupFilter == "__FAVS__") {
                                selectedGroupFilter = (selectedGroupFilter == "__FAVS__") ? nil : "__FAVS__"
                            }
                            quickActionButton(icon: "arrow.clockwise", title: "Refresh", active: appState.isLoadingChannels) {
                                Task { await appState.refreshAllPlaylists() }
                            }
                        }
                        .padding(.vertical, 2)

                        // Nuvio "All playlists | X groups" Bar
                        Button {
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                                showCategoryDrawer = true
                            }
                        } label: {
                            HStack {
                                Image(systemName: "text.badge.checkmark")
                                    .font(.subheadline)
                                    .foregroundStyle(.white)
                                Text(selectedGroupFilter == nil ? "All playlists" : (selectedGroupFilter == "__FAVS__" ? "Saved Channels" : (selectedGroupFilter ?? "All playlists")))
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.white)
                                    .lineLimit(1)
                                Spacer()
                                Text("\(appState.visibleCategorySummaries.count) groups")
                                    .font(.subheadline)
                                    .foregroundStyle(FjordTheme.mutedText)
                                Image(systemName: "chevron.down")
                                    .font(.caption.bold())
                                    .foregroundStyle(FjordTheme.mutedText)
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 13)
                            .background(FjordTheme.card, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(FjordTheme.border, lineWidth: 1))
                        }
                        .buttonStyle(.plain)

                        // Inline Search Field (when Search quick-action is active)
                        if showSearchField {
                            HStack(spacing: 10) {
                                Image(systemName: "magnifyingglass")
                                    .foregroundStyle(FjordTheme.mutedText)
                                TextField("Filter channels...", text: $inlineSearchText)
                                    .font(.subheadline)
                                    .foregroundStyle(.white)
                                    .autocorrectionDisabled()
                                if !inlineSearchText.isEmpty {
                                    Button {
                                        inlineSearchText = ""
                                        searchResults = []
                                    } label: {
                                        Image(systemName: "xmark.circle.fill")
                                            .foregroundStyle(FjordTheme.mutedText)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 11)
                            .background(FjordTheme.cardElevated, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(FjordTheme.border, lineWidth: 1))
                        }

                        // Clean Dismissible Inline Error Banner (like Nuvio's red notice)
                        if let err = appState.lastError, !err.isEmpty {
                            HStack(alignment: .top, spacing: 10) {
                                Text(err)
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(FjordTheme.liveRed)
                                    .lineLimit(2)
                                Spacer()
                                Button {
                                    appState.lastError = nil
                                } label: {
                                    Image(systemName: "xmark")
                                        .font(.caption2.bold())
                                        .foregroundStyle(FjordTheme.liveRed)
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(FjordTheme.liveRed.opacity(0.12), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        }

                        // Body: Search Results OR Saved Channels OR Nuvio Expandable Group Cards
                        if !inlineSearchText.trimmingCharacters(in: .whitespaces).isEmpty {
                            if searchResults.isEmpty {
                                ContentUnavailableView("No Matching Channels", systemImage: "magnifyingglass")
                                    .padding(.vertical, 36)
                            } else {
                                LazyVStack(spacing: 0) {
                                    ForEach(searchResults) { channel in
                                        channelRow(channel)
                                    }
                                }
                                .background(FjordTheme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(FjordTheme.border, lineWidth: 1))
                            }
                        } else if appState.filteredChannels.isEmpty {
                            ContentUnavailableView(
                                "No Channels Loaded",
                                systemImage: "tv.slash",
                                description: Text("Tap the top-right gear icon to open My Settings and add your M3U or Xtream provider.")
                            )
                            .padding(.vertical, 44)
                        } else if selectedGroupFilter == "__FAVS__" {
                            if appState.favoriteChannels.isEmpty {
                                ContentUnavailableView(
                                    "No Saved Channels",
                                    systemImage: "bookmark",
                                    description: Text("Bookmark channels to access them quickly here.")
                                )
                                .padding(.vertical, 36)
                            } else {
                                LazyVStack(spacing: 0) {
                                    ForEach(appState.favoriteChannels) { channel in
                                        channelRow(channel)
                                    }
                                }
                                .background(FjordTheme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(FjordTheme.border, lineWidth: 1))
                            }
                        } else {
                            // 1. "Recently watched" Nuvio Expandable Group Card
                            if !appState.recentChannels.isEmpty && selectedGroupFilter == nil {
                                NuvioExpandableGroupCard(
                                    iconName: "clock.arrow.circlepath",
                                    title: "Recently watched",
                                    count: appState.recentChannels.count,
                                    previewLogos: Array(appState.recentChannels.compactMap { $0.logoURL }.prefix(4)),
                                    isPinned: nil,
                                    isExpanded: showRecentExpanded,
                                    onToggleExpand: {
                                        HapticsManager.selection()
                                        withAnimation(.easeInOut(duration: 0.2)) {
                                            showRecentExpanded.toggle()
                                        }
                                    },
                                    onTogglePin: nil
                                ) {
                                    ForEach(appState.recentChannels) { channel in
                                        channelRow(channel)
                                    }
                                }
                            }

                            // 2. Playlist Category Expandable Group Cards
                            LazyVStack(spacing: 10) {
                                ForEach(displayedGroups) { group in
                                    let isExpanded = expandedGroups.contains(group.name) || selectedGroupFilter == group.name
                                    NuvioExpandableGroupCard(
                                        iconName: iconForGroup(group.name),
                                        title: group.name,
                                        count: group.count,
                                        previewLogos: group.previewLogoURLs,
                                        isPinned: group.isPinned,
                                        isExpanded: isExpanded,
                                        onToggleExpand: {
                                            HapticsManager.selection()
                                            withAnimation(.easeInOut(duration: 0.2)) {
                                                if expandedGroups.contains(group.name) {
                                                    expandedGroups.remove(group.name)
                                                } else {
                                                    expandedGroups.insert(group.name)
                                                }
                                            }
                                        },
                                        onTogglePin: {
                                            appState.togglePinCategory(group.name)
                                        }
                                    ) {
                                        let groupList = appState.filteredChannels.filter { $0.group == group.name }
                                        let limit = groupPageLimits[group.name] ?? 80
                                        let slice = Array(groupList.prefix(limit))
                                        ForEach(slice) { channel in
                                            channelRow(channel)
                                        }
                                        if slice.count < groupList.count {
                                            Button {
                                                groupPageLimits[group.name] = limit + 100
                                            } label: {
                                                Text("Load More (\(groupList.count - slice.count) remaining)")
                                                    .font(.caption.bold())
                                                    .foregroundStyle(.white)
                                                    .frame(maxWidth: .infinity)
                                                    .padding(.vertical, 12)
                                            }
                                            .buttonStyle(.plain)
                                        }
                                    }
                                }
                            }
                        }
                    }
                    .padding(.horizontal)
                    .padding(.bottom, 125)
                }
            }

            // Slide-Over Category Drawer with Pin & Hide Swipe Actions
            if showCategoryDrawer {
                Color.black.opacity(0.65)
                    .ignoresSafeArea()
                    .onTapGesture {
                        withAnimation(.easeOut(duration: 0.2)) { showCategoryDrawer = false }
                    }

                CategoryDrawerView(
                    selectedGroup: Binding(
                        get: { selectedGroupFilter ?? "All" },
                        set: { newVal in
                            if newVal == "All" {
                                selectedGroupFilter = nil
                            } else if newVal == "Favorites" {
                                selectedGroupFilter = "__FAVS__"
                            } else {
                                selectedGroupFilter = newVal
                                expandedGroups.insert(newVal)
                            }
                        }
                    ),
                    isPresented: $showCategoryDrawer
                )
                .frame(width: 295)
                .transition(.move(edge: .leading))
            }
        }
        .task(id: inlineSearchText) {
            try? await Task.sleep(nanoseconds: 160_000_000)
            guard !Task.isCancelled else { return }
            searchResults = await appState.searchChannelsAsync(query: inlineSearchText, limit: 80)
        }
        .sheet(isPresented: $showInlineTracksSheet) {
            TrackSelectionSheet(
                audioTracks: inlineAudioTracks,
                subtitleTracks: inlineSubtitleTracks,
                selectedAudioID: $inlineSelectedAudioID,
                selectedSubtitleID: $inlineSelectedSubtitleID
            )
            .presentationDetents([.medium])
        }
    }

    // MARK: - Quick Action Button

    private func quickActionButton(icon: String, title: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button {
            HapticsManager.light()
            action()
        } label: {
            VStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 19, weight: .semibold))
                    .foregroundStyle(active ? Color.white : Color.white.opacity(0.85))
                Text(title)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(active ? Color.white : FjordTheme.mutedText)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 6)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Channel Row Helper

    private func channelRow(_ channel: Channel) -> some View {
        let isPlaying = appState.activeChannel?.id == channel.id
        return ChannelRowCard(
            channel: channel,
            displayName: appState.displayName(for: channel),
            qualityBadges: appState.qualityBadges(for: channel),
            isPlaying: isPlaying,
            isFavorite: appState.favoriteChannelIDs.contains(channel.id),
            onToggleFavorite: { appState.toggleFavorite(channel) }
        )
        .onTapGesture {
            HapticsManager.light()
            if isPlaying {
                appState.isInAppPiP = false
                appState.isPlayerExpanded = true
            } else {
                appState.play(channel, expand: false)
            }
        }
        .contextMenu {
            Button {
                appState.play(channel, expand: true)
            } label: {
                Label("Play Fullscreen", systemImage: "play.fill")
            }
            Button {
                appState.openInMultiView(secondary: channel)
            } label: {
                Label("Add to Multi-View", systemImage: "rectangle.split.2x2")
            }
            Button {
                appState.toggleFavorite(channel)
            } label: {
                Label(
                    appState.favoriteChannelIDs.contains(channel.id) ? "Remove from Library" : "Save to Library",
                    systemImage: "bookmark"
                )
            }
            Divider()
            ForEach(ExternalPlayerApp.allCases) { ext in
                Button {
                    ExternalPlayerLauncher.open(channel: channel, in: ext)
                } label: {
                    Label("Open in \(ext.rawValue)", systemImage: "arrow.up.right.square")
                }
            }
        }
    }

    // MARK: - Fjord Inline Video Player + Now Playing Info Strip

    private func inlinePlayerSection(active: Channel) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            ZStack {
                DualEnginePlayerSurface(
                    channel: active,
                    engine: inlineEngine,
                    aspectMode: appState.defaultAspectMode,
                    isMuted: inlineMuted,
                    isPaused: inlinePaused,
                    seekRequest: inlineSeekRequest,
                    reloadToken: inlineReloadToken,
                    pipToggleTrigger: inlinePiPTrigger,
                    selectedAudioTrackID: inlineSelectedAudioID,
                    selectedSubtitleTrackID: inlineSelectedSubtitleID,
                    showsNativeControls: false,
                    onTracksLoaded: { audio, subs in
                        inlineAudioTracks = audio
                        inlineSubtitleTracks = subs
                    },
                    onStatusChange: { msg in
                        if pendingInlinePiP && msg == nil && inlineEngine == .avplayer {
                            pendingInlinePiP = false
                            inlinePiPTrigger = UUID()
                        }
                    },
                    onTechInfoUpdate: { info in
                        inlineTechInfo = info
                    }
                )
                .frame(maxWidth: .infinity)
                .aspectRatio(16.0 / 9.0, contentMode: .fit)
                .background(Color.black)
                .contentShape(Rectangle())
                .onTapGesture {
                    withAnimation(.easeInOut(duration: 0.18)) {
                        showInlineControls.toggle()
                    }
                }

                if showInlineControls {
                    VStack {
                        HStack(spacing: 8) {
                            Menu {
                                Button {
                                    HapticsManager.light()
                                    inlineEngine = (inlineEngine == .vlc) ? .avplayer : .vlc
                                    inlineReloadToken = UUID()
                                    appState.showToast(inlineEngine == .vlc ? "Switched to VLCKit" : "Switched to AVPlayer")
                                } label: {
                                    Label("Switch Engine (\(inlineEngine == .vlc ? "to AVPlayer" : "to VLCKit"))", systemImage: "cpu")
                                }
                                Button {
                                    showInlineTracksSheet = true
                                } label: {
                                    Label("Audio & Subtitles", systemImage: "captions.bubble")
                                }
                                Button {
                                    inlineReloadToken = UUID()
                                } label: {
                                    Label("Reconnect Stream", systemImage: "arrow.clockwise")
                                }
                                Button {
                                    HapticsManager.light()
                                    appState.isInAppPiP = true
                                } label: {
                                    Label("Float as In-App PiP", systemImage: "rectangle.inset.bottomright.filled")
                                }
                                Button {
                                    appState.isMultiViewPresented = true
                                } label: {
                                    Label("Open in Multi-View", systemImage: "rectangle.split.2x2")
                                }
                                Divider()
                                ForEach(ExternalPlayerApp.allCases) { ext in
                                    Button {
                                        ExternalPlayerLauncher.open(channel: active, in: ext)
                                    } label: {
                                        Label("Open in \(ext.rawValue)", systemImage: "arrow.up.right.square")
                                    }
                                }
                            } label: {
                                Image(systemName: "ellipsis")
                                    .rotationEffect(.degrees(90))
                                    .font(.subheadline.bold())
                                    .foregroundStyle(.white)
                                    .frame(width: 34, height: 34)
                                    .background(Color.black.opacity(0.45), in: Circle())
                            }

                            Spacer()

                            AirPlayRoutePickerButton()
                                .frame(width: 32, height: 32)
                                .background(Color.black.opacity(0.45), in: Circle())

                            Button {
                                HapticsManager.light()
                                if inlineEngine == .vlc {
                                    inlineEngine = .avplayer
                                    pendingInlinePiP = true
                                    inlineReloadToken = UUID()
                                } else {
                                    inlinePiPTrigger = UUID()
                                }
                            } label: {
                                Image(systemName: "pip.enter")
                                    .font(.caption.bold())
                                    .foregroundStyle(.white)
                                    .frame(width: 32, height: 32)
                                    .background(Color.black.opacity(0.45), in: Circle())
                            }
                            .buttonStyle(.plain)

                            Button {
                                HapticsManager.light()
                                appState.isInAppPiP = true
                            } label: {
                                Image(systemName: "rectangle.inset.bottomright.filled")
                                    .font(.caption.bold())
                                    .foregroundStyle(.white)
                                    .frame(width: 32, height: 32)
                                    .background(Color.black.opacity(0.45), in: Circle())
                            }
                            .buttonStyle(.plain)

                            Button {
                                appState.activeChannel = nil
                            } label: {
                                Image(systemName: "xmark")
                                    .font(.caption.bold())
                                    .foregroundStyle(.white)
                                    .frame(width: 32, height: 32)
                                    .background(Color.black.opacity(0.45), in: Circle())
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.horizontal, 10)
                        .padding(.top, 8)

                        Spacer()

                        HStack(spacing: 28) {
                            Button {
                                inlineSeekRequest = PlayerSeekRequest(deltaSeconds: -10)
                            } label: {
                                Image(systemName: "gobackward.10")
                                    .font(.system(size: 18, weight: .semibold))
                                    .foregroundStyle(.white)
                                    .frame(width: 40, height: 40)
                                    .background(Color.black.opacity(0.42), in: Circle())
                            }
                            .buttonStyle(.plain)

                            Button {
                                inlinePaused.toggle()
                            } label: {
                                Image(systemName: inlinePaused ? "play.fill" : "pause.fill")
                                    .font(.system(size: 24, weight: .bold))
                                    .foregroundStyle(.white)
                                    .frame(width: 56, height: 56)
                                    .background(Color.black.opacity(0.5), in: Circle())
                            }
                            .buttonStyle(.plain)

                            Button {
                                inlineSeekRequest = PlayerSeekRequest(deltaSeconds: 10)
                            } label: {
                                Image(systemName: "goforward.10")
                                    .font(.system(size: 18, weight: .semibold))
                                    .foregroundStyle(.white)
                                    .frame(width: 40, height: 40)
                                    .background(Color.black.opacity(0.42), in: Circle())
                            }
                            .buttonStyle(.plain)
                        }

                        Spacer()

                        HStack(spacing: 8) {
                            Button {
                                inlineMuted.toggle()
                            } label: {
                                Image(systemName: inlineMuted ? "speaker.slash.fill" : "waveform")
                                    .font(.caption.bold())
                                    .foregroundStyle(.white)
                                    .frame(width: 32, height: 32)
                                    .background(Color.black.opacity(0.45), in: Circle())
                            }
                            .buttonStyle(.plain)

                            HStack(spacing: 5) {
                                Circle().fill(FjordTheme.liveRed).frame(width: 6, height: 6)
                                Text("LIVE")
                                    .font(.caption2.bold())
                                    .foregroundStyle(.white)
                            }
                            .padding(.horizontal, 9)
                            .padding(.vertical, 5)
                            .background(Color.black.opacity(0.55), in: Capsule())

                            Spacer()

                            Button {
                                appState.isPlayerExpanded = true
                            } label: {
                                Image(systemName: "arrow.up.left.and.arrow.down.right")
                                    .font(.caption.bold())
                                    .foregroundStyle(.white)
                                    .frame(width: 32, height: 32)
                                    .background(Color.black.opacity(0.45), in: Circle())
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.horizontal, 10)
                        .padding(.bottom, 8)
                    }
                    .background(
                        LinearGradient(
                            colors: [Color.black.opacity(0.5), Color.clear, Color.black.opacity(0.55)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                }
            }

            // Now Playing Title + Bookmark + Tech Spec Badges
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 10) {
                    Text(appState.displayName(for: active).uppercased())
                        .font(.headline.bold())
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    Spacer()
                    Button {
                        appState.toggleFavorite(active)
                    } label: {
                        let isFav = appState.favoriteChannelIDs.contains(active.id)
                        Image(systemName: isFav ? "bookmark.fill" : "bookmark")
                            .font(.title3.weight(.semibold))
                            .foregroundStyle(isFav ? Color.white : FjordTheme.mutedText)
                    }
                    .buttonStyle(.plain)
                }

                let badges = inlineTechInfo.badges(fallbackChannelName: active.name)
                if !badges.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(badges, id: \.self) { badge in
                                Text(badge)
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundStyle(Color.white.opacity(0.9))
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(FjordTheme.cardElevated, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(Color.black)

            Divider().overlay(FjordTheme.border)
        }
        .onAppear {
            inlineEngine = appState.resolvedEngine(for: active)
            inlinePaused = false
            PiPRetainer.shared.onRestorePlayerUI = {
                appState.isPlayerExpanded = true
            }
        }
        .onChange(of: active.id) { _, _ in
            inlineEngine = appState.resolvedEngine(for: active)
            inlinePaused = false
            inlineTechInfo = StreamTechInfo()
            inlineReloadToken = UUID()
        }
    }

    private func iconForGroup(_ name: String) -> String {
        let lower = name.lowercased()
        if lower.contains("sport") || lower.contains("soccer") || lower.contains("epl") || lower.contains("ucl") || lower.contains("nfl") || lower.contains("nba") {
            return "soccerball"
        }
        if lower.contains("24/7") || lower.contains("movie") || lower.contains("cinema") || lower.contains("vod") {
            return "film"
        }
        return "tv"
    }
}

// MARK: - Nuvio Expandable Group Card (4 Mini Logo Previews + Count + Star + Chevron)

struct NuvioExpandableGroupCard<Content: View>: View {
    let iconName: String
    let title: String
    let count: Int
    let previewLogos: [URL]
    let isPinned: Bool?
    let isExpanded: Bool
    let onToggleExpand: () -> Void
    let onTogglePin: (() -> Void)?
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(FjordTheme.cardElevated)
                        .frame(width: 44, height: 44)
                    Image(systemName: iconName)
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(.white)
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text(title)
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.white)
                        .lineLimit(1)

                    HStack(spacing: 6) {
                        ForEach(previewLogos.prefix(4), id: \.self) { url in
                            AsyncImage(url: url) { img in
                                img.resizable().scaledToFit().padding(2)
                            } placeholder: {
                                Color.white.opacity(0.08)
                            }
                            .frame(width: 24, height: 18)
                            .background(Color.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 4, style: .continuous))
                        }

                        Text("\(count) channel\(count == 1 ? "" : "s")")
                            .font(.caption)
                            .foregroundStyle(FjordTheme.mutedText)
                            .lineLimit(1)
                    }
                }

                Spacer()

                if let isPinned, let onTogglePin {
                    Button(action: onTogglePin) {
                        Image(systemName: isPinned ? "star.fill" : "star")
                            .font(.subheadline)
                            .foregroundStyle(isPinned ? Color.white : FjordTheme.mutedText)
                            .frame(width: 30, height: 30)
                    }
                    .buttonStyle(.plain)
                }

                Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                    .font(.caption.bold())
                    .foregroundStyle(FjordTheme.mutedText)
            }
            .padding(14)
            .contentShape(Rectangle())
            .onTapGesture(perform: onToggleExpand)

            if isExpanded {
                Divider().overlay(FjordTheme.border)
                LazyVStack(spacing: 0) {
                    content()
                }
            }
        }
        .background(FjordTheme.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(FjordTheme.border, lineWidth: 1)
        )
    }
}

struct ChannelRowCard: View {
    let channel: Channel
    let displayName: String
    let qualityBadges: [String]
    let isPlaying: Bool
    let isFavorite: Bool
    let onToggleFavorite: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 14) {
                AsyncImage(url: channel.logoURL) { image in
                    image.resizable().scaledToFit().padding(4)
                } placeholder: {
                    Image(systemName: "tv")
                        .foregroundStyle(isPlaying ? Color.white : FjordTheme.mutedText)
                }
                .frame(width: 48, height: 48)
                .background(FjordTheme.cardElevated, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .stroke(isPlaying ? Color.white : FjordTheme.border, lineWidth: isPlaying ? 1.4 : 1)
                )

                VStack(alignment: .leading, spacing: 4) {
                    Text(displayName)
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.white)
                        .lineLimit(1)

                    HStack(spacing: 6) {
                        Text(channel.group)
                            .font(.caption)
                            .foregroundStyle(FjordTheme.mutedText)
                            .lineLimit(1)

                        ForEach(qualityBadges, id: \.self) { badge in
                            Text(badge)
                                .font(.system(size: 9, weight: .bold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 5)
                                .padding(.vertical, 2)
                                .background(Color.white.opacity(0.14), in: Capsule())
                        }
                    }
                }

                Spacer()

                if isPlaying {
                    Image(systemName: "waveform")
                        .font(.caption.bold())
                        .foregroundStyle(.white)
                }

                Button(action: onToggleFavorite) {
                    Image(systemName: isFavorite ? "bookmark.fill" : "bookmark")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(isFavorite ? Color.white : FjordTheme.mutedText)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 11)

            Divider()
                .overlay(FjordTheme.border)
                .padding(.leading, 76)
        }
    }
}

struct CategoryDrawerView: View {
    @EnvironmentObject var appState: AppState
    @Binding var selectedGroup: String
    @Binding var isPresented: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("Categories")
                    .font(.title3.bold())
                    .foregroundStyle(.white)
                Spacer()
                Menu {
                    Picker("Sort", selection: $appState.categorySortMode) {
                        ForEach(CategorySortMode.allCases) { mode in
                            Text(mode.rawValue).tag(mode)
                        }
                    }
                } label: {
                    Label("Sort", systemImage: "arrow.up.arrow.down")
                        .font(.caption.bold())
                        .foregroundStyle(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(FjordTheme.cardElevated, in: Capsule())
                }
            }
            .padding()

            List {
                Group {
                    drawerRow(title: "All", displayTitle: "All Playlists", count: appState.filteredChannels.count, isPinned: false)
                    drawerRow(title: "Favorites", displayTitle: "Saved Channels", count: appState.favoriteChannels.count, isPinned: false)
                }
                .listRowBackground(Color.clear)

                ForEach(appState.visibleCategories, id: \.name) { item in
                    drawerRow(title: item.name, displayTitle: item.name, count: item.count, isPinned: item.isPinned)
                        .listRowBackground(Color.clear)
                        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                            Button {
                                appState.hideCategory(item.name)
                                if selectedGroup == item.name { selectedGroup = "All" }
                            } label: {
                                Label("Hide", systemImage: "eye.slash")
                            }
                            .tint(FjordTheme.amber)

                            Button {
                                appState.togglePinCategory(item.name)
                            } label: {
                                Label(item.isPinned ? "Unpin" : "Pin", systemImage: item.isPinned ? "pin.slash" : "pin")
                            }
                            .tint(Color(white: 0.35))
                        }
                }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
        }
        .background(Color(red: 0.06, green: 0.06, blue: 0.07))
        .overlay(alignment: .trailing) {
            Rectangle().fill(FjordTheme.border).frame(width: 1)
        }
    }

    private func drawerRow(title: String, displayTitle: String, count: Int, isPinned: Bool) -> some View {
        let active = selectedGroup == title
        return Button {
            HapticsManager.selection()
            selectedGroup = title
            withAnimation(.easeOut(duration: 0.2)) { isPresented = false }
        } label: {
            HStack {
                if isPinned {
                    Image(systemName: "pin.fill")
                        .font(.caption2)
                        .foregroundStyle(.white)
                }
                Text(displayTitle)
                    .font(.subheadline.weight(active ? .bold : .medium))
                    .foregroundStyle(active ? Color.white : FjordTheme.mutedText)
                    .lineLimit(1)
                Spacer()
                Text("\(count)")
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(FjordTheme.mutedText)
            }
        }
    }
}
FS_EOF

cat << 'FS_EOF' > "Sources/SportsHubView.swift"
import SwiftUI

struct SportsHubView: View {
    @EnvironmentObject var appState: AppState

    @State private var subTab: SportsSubTab = .mySports
    @State private var selectedCategory: SportCategory = .soccer
    @State private var selectedEvent: SportEvent?
    @State private var tableSheetLeague: SportLeague?
    @State private var showLeaguesSheet: Bool = false
    @State private var inlineQuery: String = ""

    private var leaguesInCategory: [SportLeague] {
        appState.orderedLeagues(for: selectedCategory)
    }

    private var liveCount: Int {
        appState.allKnownEvents.filter { $0.isLive }.count
    }

    private var currentTimeString: String {
        let df = DateFormatter()
        df.dateFormat = "h:mma"
        return df.string(from: Date()).uppercased()
    }

    private func matchesInlineQuery(_ event: SportEvent) -> Bool {
        let q = inlineQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return true }
        return event.homeTeam.localizedCaseInsensitiveContains(q) ||
               event.awayTeam.localizedCaseInsensitiveContains(q) ||
               event.league.displayName.localizedCaseInsensitiveContains(q) ||
               event.league.shortCode.localizedCaseInsensitiveContains(q)
    }

    /// Grouped-by-league sections for Nuvio-style "My Sports"
    private var mySportsGrouped: [(league: SportLeague, events: [SportEvent])] {
        let filtered = appState.allFavoriteEvents.filter { matchesInlineQuery($0) }
        let grouped = Dictionary(grouping: filtered, by: { $0.league })
        let orderedKeys = appState.favoriteLeagues.filter { !(grouped[$0]?.isEmpty ?? true) }
        let remainingKeys = grouped.keys.filter { !orderedKeys.contains($0) }.sorted { $0.displayName < $1.displayName }
        return (orderedKeys + remainingKeys).compactMap { league in
            guard let evs = grouped[league], !evs.isEmpty else { return nil }
            return (league: league, events: evs)
        }
    }

    private var followingEvents: [SportEvent] {
        appState.allKnownEvents.filter { appState.isEventPinned($0) && matchesInlineQuery($0) }
    }

    private var allEventsFiltered: [SportEvent] {
        appState.sportEvents.filter { matchesInlineQuery($0) }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                // Nuvio-Style Top Utility Bar + F Sport Brand
                HStack(spacing: 10) {
                    // Compact F Sport mark + VPN pill
                    HStack(spacing: 6) {
                        HStack(spacing: 2.5) {
                            RoundedRectangle(cornerRadius: 2)
                                .fill(FjordTheme.blueAccentGradient)
                                .frame(width: 3.5, height: 19)
                                .rotationEffect(.degrees(16))
                            RoundedRectangle(cornerRadius: 2)
                                .fill(FjordTheme.iceCyan)
                                .frame(width: 3.5, height: 15)
                                .rotationEffect(.degrees(16))
                                .offset(y: 2)
                        }
                        Text("F SPORT")
                            .font(.system(size: 15, weight: .black, design: .rounded))
                            .tracking(2.5)
                            .foregroundStyle(.white)

                    }

                    Spacer()

                    // Multiview
                    Button {
                        appState.isMultiViewPresented = true
                    } label: {
                        Image(systemName: "rectangle.grid.2x2")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(width: 34, height: 34)
                    }
                    .buttonStyle(.plain)

                    // Refresh
                    Button {
                        Task {
                            if subTab == .mySports || subTab == .following {
                                await appState.refreshMySportsAcrossLeagues()
                            } else {
                                await appState.refreshSports()
                            }
                        }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(width: 34, height: 34)
                    }
                    .buttonStyle(.plain)

                    // Manage Followed Leagues
                    Button {
                        showLeaguesSheet = true
                    } label: {
                        Image(systemName: "slider.horizontal.3")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(width: 34, height: 34)
                    }
                    .buttonStyle(.plain)

                    Text(currentTimeString)
                        .font(.caption.monospacedDigit().weight(.semibold))
                        .foregroundStyle(.secondary)

                    NuvioSettingsButton {
                        appState.isSettingsPresented = true
                    }
                }

                // Nuvio Outlined Sub-Tabs + Hide Scores Eye Icon
                HStack(spacing: 8) {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(SportsSubTab.allCases) { tab in
                                let active = subTab == tab
                                Button {
                                    subTab = tab
                                    if (tab == .mySports || tab == .following) && appState.allFavoriteEvents.isEmpty {
                                        Task { await appState.refreshMySportsAcrossLeagues() }
                                    }
                                } label: {
                                    HStack(spacing: 5) {
                                        Text(tab.rawValue)
                                        if tab == .allEvents && liveCount > 0 {
                                            Text("\(liveCount)")
                                                .font(.system(size: 10, weight: .bold))
                                                .padding(.horizontal, 5)
                                                .padding(.vertical, 1)
                                                .background(FjordTheme.liveRed, in: Capsule())
                                                .foregroundStyle(.white)
                                        }
                                    }
                                    .font(.subheadline.weight(active ? .bold : .semibold))
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 8)
                                    .background(
                                        active ? FjordTheme.cardElevated : Color.clear,
                                        in: RoundedRectangle(cornerRadius: 11, style: .continuous)
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 11, style: .continuous)
                                            .stroke(
                                                active ? FjordTheme.iceCyan : Color.white.opacity(0.18),
                                                lineWidth: active ? 1.4 : 1
                                            )
                                    )
                                    .foregroundStyle(active ? Color.white : Color.secondary)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    // Nuvio Hide Scores Eye Toggle
                    Button {
                        appState.hideScores.toggle()
                    } label: {
                        Image(systemName: appState.hideScores ? "eye.slash.fill" : "eye.fill")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(appState.hideScores ? FjordTheme.iceCyan : Color.white)
                            .frame(width: 36, height: 36)
                            .background(FjordTheme.card, in: Circle())
                            .overlay(Circle().stroke(FjordTheme.border, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }

                // Nuvio Inline Search Pill
                if subTab != .networks {
                    HStack(spacing: 10) {
                        TextField("Search games, teams, leagues...", text: $inlineQuery)
                            .font(.subheadline)
                            .foregroundStyle(.white)
                            .autocorrectionDisabled()
                        if !inlineQuery.isEmpty {
                            Button {
                                inlineQuery = ""
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundStyle(.secondary)
                            }
                            .buttonStyle(.plain)
                        } else {
                            Image(systemName: "magnifyingglass")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .background(FjordTheme.card, in: Capsule())
                    .overlay(Capsule().stroke(FjordTheme.border, lineWidth: 1))
                }

                // Day Switcher Strip (Yesterday through +5 days)
                if subTab != .networks {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(-1...5, id: \.self) { offset in
                                let active = appState.selectedDayOffset == offset
                                Button {
                                    Task {
                                        if subTab == .mySports || subTab == .following {
                                            await appState.refreshMySportsAcrossLeagues(dayOffset: offset)
                                        } else {
                                            await appState.refreshSports(dayOffset: offset)
                                        }
                                    }
                                } label: {
                                    Text(dayLabel(for: offset))
                                        .font(.caption.weight(.semibold))
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 6)
                                        .background(active ? FjordTheme.electricBlue.opacity(0.24) : FjordTheme.card, in: Capsule())
                                        .overlay(Capsule().stroke(active ? FjordTheme.electricBlue : FjordTheme.border, lineWidth: 1))
                                        .foregroundStyle(active ? FjordTheme.iceCyan : Color.secondary)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }

                // Category & League Picker (All Events tab)
                if subTab == .allEvents {
                    Picker("Category", selection: $selectedCategory) {
                        ForEach(SportCategory.allCases) { category in
                            Text(category.rawValue).tag(category)
                        }
                    }
                    .pickerStyle(.segmented)
                    .onChange(of: selectedCategory) { _, newCategory in
                        if let first = appState.orderedLeagues(for: newCategory).first {
                            Task { await appState.refreshSports(for: first) }
                        }
                    }

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(leaguesInCategory) { league in
                                let active = appState.selectedLeague == league
                                Button {
                                    Task { await appState.refreshSports(for: league) }
                                } label: {
                                    HStack(spacing: 4) {
                                        if appState.favoriteLeagues.contains(league) {
                                            Image(systemName: "star.fill")
                                                .font(.system(size: 9))
                                                .foregroundStyle(active ? Color.black : Color.white)
                                        }
                                        Text(league.displayName)
                                    }
                                    .font(.caption.weight(.semibold))
                                    .padding(.horizontal, 13)
                                    .padding(.vertical, 7)
                                    .background(active ? Color.white : FjordTheme.card, in: Capsule())
                                    .overlay(Capsule().stroke(active ? Color.white : FjordTheme.border, lineWidth: 1))
                                    .foregroundStyle(active ? Color.black : Color.white)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }

                // Main Content Area
                switch subTab {
                case .mySports:
                    mySportsNuvioSection
                case .allEvents:
                    allEventsSection
                case .following:
                    followingSection
                case .networks:
                    networksSection
                }
            }
            .padding(.horizontal)
            .padding(.top, 8)
            .padding(.bottom, 120)
        }
        .background(Color.black.ignoresSafeArea())
        .sheet(item: $selectedEvent) { event in
            EventChannelsSheet(event: event)
                .environmentObject(appState)
        }
        .sheet(item: $tableSheetLeague) { league in
            LeagueStandingsSheet(league: league)
                .environmentObject(appState)
        }
        .sheet(isPresented: $showLeaguesSheet) {
            LeaguesManagerSheet()
                .environmentObject(appState)
        }
        .task {
            selectedCategory = appState.selectedLeague.category
            if appState.allFavoriteEvents.isEmpty {
                await appState.refreshMySportsAcrossLeagues()
            }
            if appState.sportEvents.isEmpty {
                await appState.refreshSports()
            }
        }
        .task(id: appState.scoreRefreshInterval) {
            guard appState.scoreRefreshInterval != .manual else { return }
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: UInt64(appState.scoreRefreshInterval.rawValue) * 1_000_000_000)
                if !Task.isCancelled {
                    if subTab == .mySports || subTab == .following {
                        await appState.refreshMySportsAcrossLeagues()
                    } else if subTab == .allEvents {
                        await appState.refreshSports()
                    }
                }
            }
        }
    }

    // MARK: - Nuvio-Style Grouped-by-League "My Sports" View

    @ViewBuilder
    private var mySportsNuvioSection: some View {
        if appState.isLoadingMySports && mySportsGrouped.isEmpty {
            VStack(spacing: 14) {
                ForEach(0..<3, id: \.self) { _ in
                    SkeletonMatchCard()
                }
            }
            .padding(.top, 8)
        } else if mySportsGrouped.isEmpty {
            ContentUnavailableView(
                "No Fixtures for \(dayLabel(for: appState.selectedDayOffset))",
                systemImage: "sportscourt",
                description: Text("Try another day pill above, or tap the slider icon at the top right to follow more leagues.")
            )
            .padding(.vertical, 40)
        } else {
            VStack(alignment: .leading, spacing: 20) {
                ForEach(mySportsGrouped, id: \.league.id) { section in
                    VStack(alignment: .leading, spacing: 12) {
                        // Nuvio League Pill Header with "Table >"
                        NuvioLeagueHeaderBar(
                            league: section.league,
                            subtitle: "League you follow • \(section.events.count) game\(section.events.count == 1 ? "" : "s")",
                            onTableTap: { tableSheetLeague = section.league }
                        )

                        // Horizontal Carousel of Gradient Match Cards
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
                                ForEach(section.events) { event in
                                    NuvioGradientMatchCard(
                                        event: event,
                                        matchedChannels: appState.matchedChannels(for: event),
                                        hideScores: appState.hideScores,
                                        isPinned: appState.isEventPinned(event),
                                        hasAlert: appState.scheduledAlertEventIDs.contains(event.id),
                                        onToggleAlert: { Task { await appState.toggleKickoffAlert(for: event) } }
                                    )
                                    .frame(width: 278)
                                    .onTapGesture { selectedEvent = event }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // MARK: - All Events View (Single Selected League + Table > button)

    @ViewBuilder
    private var allEventsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            NuvioLeagueHeaderBar(
                league: appState.selectedLeague,
                subtitle: "\(allEventsFiltered.count) game\(allEventsFiltered.count == 1 ? "" : "s") • \(dayLabel(for: appState.selectedDayOffset))",
                onTableTap: { tableSheetLeague = appState.selectedLeague }
            )

            if appState.isLoadingSports && allEventsFiltered.isEmpty {
                VStack(spacing: 12) {
                    ForEach(0..<3, id: \.self) { _ in
                        SkeletonMatchCard()
                    }
                }
            } else if allEventsFiltered.isEmpty {
                ContentUnavailableView(
                    "No \(appState.selectedLeague.displayName) Fixtures",
                    systemImage: "sportscourt",
                    description: Text("Switch days or pick another league above.")
                )
                .padding(.vertical, 36)
            } else {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 300), spacing: 12)], spacing: 12) {
                    ForEach(allEventsFiltered) { event in
                        NuvioGradientMatchCard(
                            event: event,
                            matchedChannels: appState.matchedChannels(for: event),
                            hideScores: appState.hideScores,
                            isPinned: appState.isEventPinned(event),
                            hasAlert: appState.scheduledAlertEventIDs.contains(event.id),
                            onToggleAlert: { Task { await appState.toggleKickoffAlert(for: event) } }
                        )
                        .onTapGesture { selectedEvent = event }
                    }
                }
            }
        }
    }

    // MARK: - Following View (Pinned Teams Across All Leagues)

    @ViewBuilder
    private var followingSection: some View {
        if followingEvents.isEmpty {
            ContentUnavailableView(
                "No Pinned Team Games",
                systemImage: "pin.slash",
                description: Text("No games found for your pinned teams (\(appState.pinnedTeams.sorted().joined(separator: ", "))) on \(dayLabel(for: appState.selectedDayOffset)). Add teams in My Settings.")
            )
            .padding(.vertical, 40)
        } else {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 300), spacing: 12)], spacing: 12) {
                ForEach(followingEvents) { event in
                    NuvioGradientMatchCard(
                        event: event,
                        matchedChannels: appState.matchedChannels(for: event),
                        hideScores: appState.hideScores,
                        isPinned: true,
                        hasAlert: appState.scheduledAlertEventIDs.contains(event.id),
                        onToggleAlert: { Task { await appState.toggleKickoffAlert(for: event) } }
                    )
                    .onTapGesture { selectedEvent = event }
                }
            }
        }
    }

    // MARK: - League Networks View

    @ViewBuilder
    private var networksSection: some View {
        if appState.leagueNetworks.isEmpty {
            ContentUnavailableView(
                "No Sports Networks Detected",
                systemImage: "antenna.radiowaves.left.and.right",
                description: Text("Load your IPTV playlist in My Settings to surface ESPN, Sky Sports, TNT Sports, NFL Network, NBA TV, and more.")
            )
            .padding(.vertical, 40)
        } else {
            LazyVStack(spacing: 8) {
                ForEach(appState.leagueNetworks) { channel in
                    ChannelRowCard(
                        channel: channel,
                        displayName: appState.displayName(for: channel),
                        qualityBadges: appState.qualityBadges(for: channel),
                        isPlaying: appState.activeChannel?.id == channel.id,
                        isFavorite: appState.favoriteChannelIDs.contains(channel.id),
                        onToggleFavorite: { appState.toggleFavorite(channel) }
                    )
                    .onTapGesture { appState.play(channel) }
                }
            }
        }
    }

    private func dayLabel(for offset: Int) -> String {
        switch offset {
        case -1: return "Yesterday"
        case 0: return "Today"
        case 1: return "Tomorrow"
        default:
            let d = Calendar.current.date(byAdding: .day, value: offset, to: Date()) ?? Date()
            let df = DateFormatter()
            df.dateFormat = "EEE d"
            return df.string(from: d)
        }
    }
}

// MARK: - Nuvio League Header Pill ("Premier League / League you follow / Table >")

struct NuvioLeagueHeaderBar: View {
    let league: SportLeague
    let subtitle: String
    let onTableTap: () -> Void

    private var badgeColor: Color {
        switch league {
        case .premierLeague: return Color(red: 0.38, green: 0.12, blue: 0.62)
        case .championsLeague: return Color(red: 0.08, green: 0.24, blue: 0.68)
        case .laLiga: return Color(red: 0.88, green: 0.22, blue: 0.20)
        case .serieA: return Color(red: 0.06, green: 0.48, blue: 0.82)
        case .bundesliga: return Color(red: 0.78, green: 0.12, blue: 0.16)
        case .nba, .wnba: return Color(red: 0.10, green: 0.36, blue: 0.76)
        case .nfl, .collegeFootball: return Color(red: 0.07, green: 0.28, blue: 0.54)
        case .nwsl, .wsl: return Color(red: 0.08, green: 0.56, blue: 0.78)
        default: return FjordTheme.deepBlue
        }
    }

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(badgeColor)
                    .frame(width: 38, height: 38)
                Image(systemName: league.sportSymbol)
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(.white)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(league.displayName)
                    .font(.headline.bold())
                    .foregroundStyle(.white)
                    .lineLimit(1)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer()

            Button(action: onTableTap) {
                HStack(spacing: 4) {
                    Text("Table")
                        .font(.subheadline.weight(.semibold))
                    Image(systemName: "chevron.right")
                        .font(.caption.bold())
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(FjordTheme.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(FjordTheme.border, lineWidth: 1)
        )
    }
}

// MARK: - Nuvio-Style Dual-Tone Gradient Match Card

struct NuvioGradientMatchCard: View {
    let event: SportEvent
    let matchedChannels: [Channel]
    let hideScores: Bool
    let isPinned: Bool
    let hasAlert: Bool
    let onToggleAlert: () -> Void

    private static let palettes: [(Color, Color)] = [
        (Color(red: 0.16, green: 0.10, blue: 0.22), Color(red: 0.09, green: 0.09, blue: 0.11)), // Plum / Charcoal
        (Color(red: 0.06, green: 0.14, blue: 0.44), Color(red: 0.34, green: 0.07, blue: 0.10)), // Royal Blue / Crimson
        (Color(red: 0.24, green: 0.22, blue: 0.08), Color(red: 0.18, green: 0.09, blue: 0.09)), // Olive Gold / Maroon
        (Color(red: 0.32, green: 0.07, blue: 0.12), Color(red: 0.08, green: 0.14, blue: 0.20)), // Ruby / Slate Blue
        (Color(red: 0.06, green: 0.24, blue: 0.38), Color(red: 0.07, green: 0.09, blue: 0.14)), // Electric Fjord Navy
        (Color(red: 0.06, green: 0.24, blue: 0.20), Color(red: 0.10, green: 0.10, blue: 0.14))  // Deep Emerald / Dark
    ]

    private var cardGradientColors: [Color] {
        let hash = abs((event.awayTeam + event.homeTeam).hashValue)
        let pair = Self.palettes[hash % Self.palettes.count]
        return [pair.0, pair.1]
    }

    private var formattedKickoff: String {
        if event.isLive { return "LIVE • \(event.statusText)" }
        if event.state == .post { return event.statusText }
        let df = DateFormatter()
        df.dateFormat = "EEE d MMM h:mm a"
        return df.string(from: event.startTime)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Top Row: League code + Kickoff time / LIVE pill
            HStack(spacing: 6) {
                HStack(spacing: 5) {
                    Image(systemName: event.league.sportSymbol)
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(FjordTheme.iceCyan)
                    Text(event.league.shortCode)
                        .font(.caption.weight(.heavy))
                        .foregroundStyle(Color.white.opacity(0.85))
                }

                if isPinned {
                    Image(systemName: "pin.fill")
                        .font(.system(size: 10))
                        .foregroundStyle(FjordTheme.iceCyan)
                }

                Spacer()

                if event.isLive {
                    HStack(spacing: 4) {
                        Circle().fill(FjordTheme.liveRed).frame(width: 6, height: 6)
                        Text(formattedKickoff)
                            .font(.caption2.bold())
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(FjordTheme.liveRed.opacity(0.22), in: Capsule())
                    .foregroundStyle(FjordTheme.liveRed)
                } else {
                    Text(formattedKickoff)
                        .font(.caption.weight(.bold))
                        .foregroundStyle(Color.white.opacity(0.92))
                        .lineLimit(1)
                }
            }

            // Middle: Two Teams with circular white-backed badges + scores
            VStack(spacing: 9) {
                teamRow(name: event.awayTeam, logo: event.awayLogo, score: event.awayScore)
                teamRow(name: event.homeTeam, logo: event.homeLogo, score: event.homeScore)
            }

            Spacer(minLength: 2)

            // Bottom Row: Channel status ("Matched channel" or "Not on your channels") + Bell square button
            HStack(alignment: .center, spacing: 8) {
                if let topChannel = matchedChannels.first {
                    HStack(spacing: 5) {
                        Circle().fill(FjordTheme.matchGreen).frame(width: 6, height: 6)
                        Text(ChannelNameCleaner.cleanedName(topChannel.name))
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(FjordTheme.iceCyan)
                            .lineLimit(1)
                        if matchedChannels.count > 1 {
                            Text("+\(matchedChannels.count - 1)")
                                .font(.caption2.bold())
                                .foregroundStyle(FjordTheme.matchGreen)
                        }
                    }
                } else {
                    Text("Not on your channels")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(Color.white.opacity(0.55))
                        .lineLimit(1)
                }

                Spacer()

                Button(action: onToggleAlert) {
                    Image(systemName: hasAlert ? "bell.fill" : "bell")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(hasAlert ? FjordTheme.iceCyan : Color.white.opacity(0.85))
                        .frame(width: 34, height: 34)
                        .background(Color.black.opacity(0.35), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .stroke(Color.white.opacity(0.12), lineWidth: 1)
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(14)
        .background(
            LinearGradient(
                colors: cardGradientColors,
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: RoundedRectangle(cornerRadius: 20, style: .continuous)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(
                    event.isLive ? FjordTheme.electricBlue : Color.white.opacity(0.10),
                    lineWidth: event.isLive ? 1.6 : 1
                )
        )
    }

    private func teamRow(name: String, logo: URL?, score: String) -> some View {
        HStack(spacing: 10) {
            ZStack {
                Circle()
                    .fill(Color.white.opacity(0.92))
                    .frame(width: 26, height: 26)
                AsyncImage(url: logo) { image in
                    image.resizable().scaledToFit().padding(3)
                } placeholder: {
                    Image(systemName: "shield.fill")
                        .font(.caption2)
                        .foregroundStyle(.gray)
                }
                .frame(width: 24, height: 24)
            }

            Text(name)
                .font(.subheadline.weight(.bold))
                .foregroundStyle(.white)
                .lineLimit(1)

            Spacer()

            if event.state != .pre {
                Text(hideScores ? "—" : score)
                    .font(.headline.monospacedDigit().bold())
                    .foregroundStyle(hideScores ? Color.secondary : Color.white)
            }
        }
    }
}

// Keep CompactMatchCard alias for HomeView / SearchView compatibility
struct CompactMatchCard: View {
    let event: SportEvent
    let matchedChannels: [Channel]
    let hideScores: Bool
    let isPinned: Bool
    let hasAlert: Bool
    var showLeagueBadge: Bool = false
    let onToggleAlert: () -> Void

    var body: some View {
        NuvioGradientMatchCard(
            event: event,
            matchedChannels: matchedChannels,
            hideScores: hideScores,
            isPinned: isPinned,
            hasAlert: hasAlert,
            onToggleAlert: onToggleAlert
        )
    }
}

// MARK: - Dedicated Standings Table Sheet (Opened from "Table >" on any League Header)

struct LeagueStandingsSheet: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) private var dismiss
    let league: SportLeague

    @State private var groups: [StandingGroup] = []
    @State private var isLoading: Bool = true

    var body: some View {
        NavigationStack {
            Group {
                if isLoading {
                    ProgressView("Loading \(league.displayName) Table...")
                        .tint(FjordTheme.iceCyan)
                } else if groups.isEmpty {
                    ContentUnavailableView(
                        "No Table Available",
                        systemImage: "list.number",
                        description: Text("Standings are not published for \(league.displayName) right now.")
                    )
                } else {
                    ScrollView {
                        VStack(spacing: 16) {
                            ForEach(groups) { group in
                                VStack(alignment: .leading, spacing: 8) {
                                    Text(group.name)
                                        .font(.subheadline.bold())
                                        .foregroundStyle(FjordTheme.iceCyan)

                                    HStack {
                                        Text("#").frame(width: 24, alignment: .leading)
                                        Text("Team").frame(maxWidth: .infinity, alignment: .leading)
                                        Text("P").frame(width: 26, alignment: .trailing)
                                        Text("W").frame(width: 26, alignment: .trailing)
                                        Text("L").frame(width: 26, alignment: .trailing)
                                        Text("GD").frame(width: 34, alignment: .trailing)
                                        Text("PTS").frame(width: 36, alignment: .trailing)
                                    }
                                    .font(.caption2.bold())
                                    .foregroundStyle(.secondary)

                                    Divider().overlay(FjordTheme.border)

                                    ForEach(group.entries) { entry in
                                        HStack(spacing: 4) {
                                            Text("\(entry.rank)")
                                                .font(.caption.monospacedDigit().bold())
                                                .foregroundStyle(entry.rank <= 4 ? FjordTheme.iceCyan : Color.secondary)
                                                .frame(width: 24, alignment: .leading)

                                            HStack(spacing: 6) {
                                                AsyncImage(url: entry.teamLogo) { img in
                                                    img.resizable().scaledToFit()
                                                } placeholder: {
                                                    Circle().fill(FjordTheme.cardElevated)
                                                }
                                                .frame(width: 18, height: 18)

                                                Text(entry.teamName)
                                                    .font(.caption.weight(.semibold))
                                                    .foregroundStyle(.white)
                                                    .lineLimit(1)
                                            }
                                            .frame(maxWidth: .infinity, alignment: .leading)

                                            Text(entry.played).frame(width: 26, alignment: .trailing)
                                            Text(entry.wins).frame(width: 26, alignment: .trailing)
                                            Text(entry.losses).frame(width: 26, alignment: .trailing)
                                            Text(entry.diff).frame(width: 34, alignment: .trailing)
                                            Text(entry.pointsOrPct)
                                                .fontWeight(.bold)
                                                .foregroundStyle(.white)
                                                .frame(width: 36, alignment: .trailing)
                                        }
                                        .font(.caption.monospacedDigit())
                                        .foregroundStyle(.secondary)
                                        .padding(.vertical, 2)
                                    }
                                }
                                .padding()
                                .fjordCard()
                            }
                        }
                        .padding()
                    }
                }
            }
            .background(Color.black.ignoresSafeArea())
            .navigationTitle("\(league.displayName) Table")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
            .task {
                isLoading = true
                groups = (try? await SportsService.shared.fetchStandings(for: league)) ?? []
                isLoading = false
            }
        }
    }
}

// MARK: - Match Center Sheet (Streams + Live Stats + Timeline + Lineups)

enum MatchCenterTab: String, CaseIterable, Identifiable {
    case streams = "Streams"
    case stats = "Stats"
    case timeline = "Timeline"
    case lineups = "Lineups"
    var id: String { rawValue }
}

struct EventChannelsSheet: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) private var dismiss
    let event: SportEvent

    @State private var selectedTab: MatchCenterTab = .streams
    @State private var searchText = ""
    @State private var searchResults: [Channel] = []
    @State private var summary: MatchSummary?
    @State private var isLoadingSummary: Bool = false

    private var matchedChannels: [Channel] {
        appState.matchedChannels(for: event)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Match Scoreboard Banner
                VStack(spacing: 8) {
                    HStack {
                        Text(event.league.displayName)
                            .font(.caption2.bold())
                            .foregroundStyle(FjordTheme.iceCyan)
                        Spacer()
                        Text(event.isLive ? "LIVE • \(event.statusText)" : event.statusText)
                            .font(.caption2.bold())
                            .foregroundStyle(event.isLive ? FjordTheme.liveRed : Color.secondary)
                    }

                    HStack(spacing: 12) {
                        VStack(spacing: 4) {
                            AsyncImage(url: event.awayLogo) { img in
                                img.resizable().scaledToFit()
                            } placeholder: {
                                Image(systemName: "shield.fill").foregroundStyle(.secondary)
                            }
                            .frame(width: 34, height: 34)
                            Text(event.awayTeam)
                                .font(.caption.bold())
                                .foregroundStyle(.white)
                                .lineLimit(1)
                        }
                        .frame(maxWidth: .infinity)

                        Text(appState.hideScores ? "— : —" : "\(event.awayScore) - \(event.homeScore)")
                            .font(.title2.monospacedDigit().bold())
                            .foregroundStyle(.white)

                        VStack(spacing: 4) {
                            AsyncImage(url: event.homeLogo) { img in
                                img.resizable().scaledToFit()
                            } placeholder: {
                                Image(systemName: "shield.fill").foregroundStyle(.secondary)
                            }
                            .frame(width: 34, height: 34)
                            Text(event.homeTeam)
                                .font(.caption.bold())
                                .foregroundStyle(.white)
                                .lineLimit(1)
                        }
                        .frame(maxWidth: .infinity)
                    }

                    if let venue = summary?.venue, !venue.isEmpty {
                        Text(venue)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }

                    Picker("Match Center", selection: $selectedTab) {
                        ForEach(MatchCenterTab.allCases) { tab in
                            Text(tab.rawValue).tag(tab)
                        }
                    }
                    .pickerStyle(.segmented)
                }
                .padding()
                .background(FjordTheme.card)

                switch selectedTab {
                case .streams:
                    streamsTab
                case .stats:
                    statsTab
                case .timeline:
                    timelineTab
                case .lineups:
                    lineupsTab
                }
            }
            .background(FjordTheme.canvas.ignoresSafeArea())
            .navigationTitle("Match Center")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
            .task {
                isLoadingSummary = true
                summary = try? await SportsService.shared.fetchMatchSummary(for: event)
                isLoadingSummary = false
            }
            .task(id: searchText) {
                try? await Task.sleep(nanoseconds: 150_000_000)
                searchResults = await appState.searchChannelsAsync(query: searchText, limit: 30)
            }
        }
    }

    private var streamsTab: some View {
        List {
            Section("Verified Matched Channels") {
                if matchedChannels.isEmpty {
                    Text("Not on your channels automatically. Search your playlist below to assign & pin a stream for this game.")
                        .foregroundStyle(.secondary)
                        .font(.subheadline)
                } else {
                    ForEach(matchedChannels) { channel in
                        Button {
                            appState.play(channel, expand: true, forEvent: event)
                            dismiss()
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(appState.displayName(for: channel))
                                        .font(.subheadline.bold())
                                        .foregroundStyle(.white)
                                    HStack(spacing: 6) {
                                        Text(channel.group)
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                        ForEach(appState.qualityBadges(for: channel), id: \.self) { badge in
                                            Text(badge)
                                                .font(.system(size: 9, weight: .bold))
                                                .foregroundStyle(FjordTheme.iceCyan)
                                                .padding(.horizontal, 5)
                                                .padding(.vertical, 1)
                                                .background(FjordTheme.electricBlue.opacity(0.2), in: Capsule())
                                        }
                                    }
                                }
                                Spacer()
                                Image(systemName: "play.circle.fill")
                                    .font(.title3)
                                    .foregroundStyle(FjordTheme.electricBlue)
                            }
                        }
                    }
                }
            }

            Section("Fix Channel (Pin Override)") {
                TextField("Search playlist...", text: $searchText)
                ForEach(searchResults) { channel in
                    Button {
                        appState.setManualOverride(eventID: event.id, channelID: channel.id)
                        appState.play(channel, expand: true, forEvent: event)
                        dismiss()
                    } label: {
                        HStack {
                            VStack(alignment: .leading) {
                                Text(appState.displayName(for: channel))
                                Text(channel.group).font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            Image(systemName: "pin.fill").foregroundStyle(FjordTheme.iceCyan)
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var statsTab: some View {
        if isLoadingSummary {
            Spacer()
            ProgressView("Loading Match Stats...").tint(FjordTheme.iceCyan)
            Spacer()
        } else if let stats = summary?.stats, !stats.isEmpty {
            List(stats) { row in
                HStack {
                    Text(row.awayValue)
                        .font(.subheadline.monospacedDigit().bold())
                        .foregroundStyle(.white)
                        .frame(width: 68, alignment: .leading)
                    Text(row.label)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .center)
                    Text(row.homeValue)
                        .font(.subheadline.monospacedDigit().bold())
                        .foregroundStyle(FjordTheme.iceCyan)
                        .frame(width: 68, alignment: .trailing)
                }
            }
        } else {
            Spacer()
            ContentUnavailableView("No Stats Yet", systemImage: "chart.bar", description: Text("Team stats appear once the match begins."))
            Spacer()
        }
    }

    @ViewBuilder
    private var timelineTab: some View {
        if isLoadingSummary {
            Spacer()
            ProgressView("Loading Match Timeline...").tint(FjordTheme.iceCyan)
            Spacer()
        } else if let events = summary?.keyEvents, !events.isEmpty {
            List(events) { item in
                HStack(alignment: .top, spacing: 10) {
                    Text(item.clock)
                        .font(.caption.monospacedDigit().bold())
                        .foregroundStyle(FjordTheme.iceCyan)
                        .frame(width: 48, alignment: .leading)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(item.title)
                            .font(.subheadline.bold())
                            .foregroundStyle(.white)
                        if !item.detail.isEmpty && item.detail != item.title {
                            Text(item.detail)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
        } else {
            Spacer()
            ContentUnavailableView("No Timeline Events", systemImage: "clock", description: Text("Goals, cards, and scoring plays will appear here."))
            Spacer()
        }
    }

    @ViewBuilder
    private var lineupsTab: some View {
        if isLoadingSummary {
            Spacer()
            ProgressView("Loading Lineups...").tint(FjordTheme.iceCyan)
            Spacer()
        } else if let lineups = summary?.lineups, !lineups.isEmpty {
            List {
                ForEach(lineups) { team in
                    Section(team.formation.isEmpty ? team.teamName : "\(team.teamName) (\(team.formation))") {
                        ForEach(team.players.filter { $0.isStarter }) { player in
                            HStack {
                                Text(player.jersey.isEmpty ? "•" : "#\(player.jersey)")
                                    .font(.caption.monospacedDigit().bold())
                                    .foregroundStyle(FjordTheme.iceCyan)
                                    .frame(width: 34, alignment: .leading)
                                Text(player.name)
                                    .font(.subheadline)
                                    .foregroundStyle(.white)
                                Spacer()
                                Text(player.position)
                                    .font(.caption2.bold())
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
        } else {
            Spacer()
            ContentUnavailableView("Lineups Not Published", systemImage: "person.3", description: Text("Starting lineups typically post 60 minutes before kickoff."))
            Spacer()
        }
    }
}
FS_EOF

cat << 'FS_EOF' > "Sources/SettingsView.swift"
import SwiftUI
import UniformTypeIdentifiers

struct SettingsView: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) private var dismiss

    @State private var showAddPlaylistSheet = false
    @State private var editingPlaylist: PlaylistConfig?
    @State private var showRegionsSheet = false
    @State private var showLeaguesSheet = false
    @State private var showHiddenCategoriesSheet = false
    @State private var newPinnedTeam = ""

    @State private var isExportingBackup = false
    @State private var isImportingBackup = false
    @State private var exportDocument = BackupDocument(data: Data())
    @State private var backupStatusMessage: String?

    var body: some View {
        NavigationStack {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {

                // 1. Playlists & Providers
                settingsCard(title: "Playlists & Providers", icon: "antenna.radiowaves.left.and.right") {
                    if appState.playlists.isEmpty {
                        Text("No providers added yet. Add your Xtream Codes login or M3U URL below.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(appState.playlists) { playlist in
                            HStack(spacing: 10) {
                                Toggle("", isOn: Binding(
                                    get: { playlist.isEnabled },
                                    set: { newVal in
                                        if let idx = appState.playlists.firstIndex(where: { $0.id == playlist.id }) {
                                            appState.playlists[idx].isEnabled = newVal
                                            Task { await appState.refreshAllPlaylists() }
                                        }
                                    }
                                ))
                                .labelsHidden()
                                .tint(.white)

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(playlist.name)
                                        .font(.subheadline.bold())
                                        .foregroundStyle(.white)
                                    Text("\(playlist.type.rawValue) • \(playlist.xtreamFormat.label)")
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                        .lineLimit(1)
                                }

                                Spacer()

                                Button {
                                    editingPlaylist = playlist
                                } label: {
                                    Image(systemName: "pencil")
                                        .foregroundStyle(FjordTheme.iceCyan)
                                }
                                .buttonStyle(.plain)

                                Button {
                                    appState.playlists.removeAll { $0.id == playlist.id }
                                    Task { await appState.refreshAllPlaylists() }
                                } label: {
                                    Image(systemName: "trash")
                                        .foregroundStyle(FjordTheme.liveRed)
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(.vertical, 4)
                        }
                    }

                    HStack(spacing: 10) {
                        Button {
                            showAddPlaylistSheet = true
                        } label: {
                            Label("Add Provider", systemImage: "plus.circle.fill")
                                .font(.caption.bold())
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                                .background(Color.white, in: RoundedRectangle(cornerRadius: 12))
                                .foregroundStyle(.black)
                        }
                        .buttonStyle(.plain)

                        Button {
                            Task { await appState.refreshAllPlaylists() }
                        } label: {
                            Label(appState.isLoadingChannels ? "Loading..." : "Refresh (\(appState.channels.count))", systemImage: "arrow.clockwise")
                                .font(.caption.bold())
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                                .background(FjordTheme.cardElevated, in: RoundedRectangle(cornerRadius: 12))
                                .foregroundStyle(FjordTheme.iceCyan)
                        }
                        .buttonStyle(.plain)
                    }

                    Picker("Auto-Refresh Schedule", selection: $appState.playlistRefreshInterval) {
                        ForEach(PlaylistRefreshInterval.allCases) { item in
                            Text(item.label).tag(item)
                        }
                    }
                    .pickerStyle(.menu)
                }

                // 2. Languages & Countries
                settingsCard(title: "Languages & Countries", icon: "globe") {
                    Button {
                        showRegionsSheet = true
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Selected Regions")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.white)
                                Text(appState.selectedRegions.isEmpty ? "All Regions Shown" : appState.selectedRegions.map { "\($0.flag) \($0.rawValue)" }.sorted().joined(separator: ", "))
                                    .font(.caption2)
                                    .foregroundStyle(FjordTheme.iceCyan)
                                    .lineLimit(2)
                            }
                            Spacer()
                            Image(systemName: "chevron.right").foregroundStyle(.secondary)
                        }
                    }
                    .buttonStyle(.plain)

                    Toggle("Always Keep Unlabeled & Sports/PPV", isOn: $appState.keepUnlabeledAndSports)
                        .font(.subheadline)
                    Toggle("Clean Messy Channel Names", isOn: $appState.cleanChannelNames)
                        .font(.subheadline)

                    if !appState.hiddenCategories.isEmpty {
                        Button {
                            showHiddenCategoriesSheet = true
                        } label: {
                            HStack {
                                Text("Hidden Categories (\(appState.hiddenCategories.count))")
                                    .font(.subheadline)
                                    .foregroundStyle(.white)
                                Spacer()
                                Text("Manage").font(.caption.bold()).foregroundStyle(FjordTheme.iceCyan)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }

                // 3. Playback & Buffer (Level 2 Dual Engine)
                settingsCard(title: "Playback & Buffer (Level 2)", icon: "play.rectangle.fill") {
                    Picker("Player Engine", selection: $appState.defaultEngine) {
                        ForEach(PlayerEngine.allCases) { eng in
                            Text(eng.rawValue).tag(eng)
                        }
                    }
                    .pickerStyle(.menu)

                    Picker("Pre-Buffer Length", selection: $appState.bufferPreset) {
                        ForEach(BufferPreset.allCases) { bp in
                            Text(bp.label).tag(bp)
                        }
                    }
                    .pickerStyle(.menu)

                    Toggle("Wait to Minimize Stalling", isOn: $appState.minimizeStalling)
                        .font(.subheadline)
                    Toggle("Keep Buffering While Paused", isOn: $appState.bufferWhilePaused)
                        .font(.subheadline)

                    Picker("Auto-Reconnect on Stall", selection: $appState.autoReconnectSeconds) {
                        Text("Off").tag(0)
                        Text("After 5s").tag(5)
                        Text("After 8s").tag(8)
                        Text("After 15s").tag(15)
                    }
                    .pickerStyle(.menu)

                    Picker("Default Aspect Ratio", selection: $appState.defaultAspectMode) {
                        ForEach(VideoAspectMode.allCases) { mode in
                            Text(mode.rawValue).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)

                    Toggle("Keep Screen Awake", isOn: $appState.keepScreenAwake)
                        .font(.subheadline)

                    Picker("Sleep Timer", selection: $appState.sleepTimer) {
                        ForEach(SleepTimerOption.allCases) { opt in
                            Text(opt.label).tag(opt)
                        }
                    }
                    .pickerStyle(.menu)

                    Picker("External Backup Player", selection: $appState.externalPlayer) {
                        ForEach(ExternalPlayerApp.allCases) { ext in
                            Text(ext.rawValue).tag(ext)
                        }
                    }
                    .pickerStyle(.menu)

                    // Optional HTTP Proxy (VLCKit)
                    Divider().overlay(FjordTheme.border)
                    Toggle("Use HTTP Proxy (VLCKit)", isOn: $appState.proxyConfig.isEnabled)
                        .font(.subheadline)
                    if appState.proxyConfig.isEnabled {
                        TextField("Proxy Host (e.g. 1.2.3.4)", text: $appState.proxyConfig.host)
                            .textFieldStyle(.roundedBorder)
                        TextField("Port (e.g. 8080)", text: $appState.proxyConfig.port)
                            .textFieldStyle(.roundedBorder)
                        TextField("Username (optional)", text: $appState.proxyConfig.username)
                            .textFieldStyle(.roundedBorder)
                        SecureField("Password (optional)", text: $appState.proxyConfig.password)
                            .textFieldStyle(.roundedBorder)
                    }
                }

                // 5. Sports Hub Settings
                settingsCard(title: "Sports Hub", icon: "sportscourt.fill") {
                    Toggle("Hide Scores (Spoiler-Free)", isOn: $appState.hideScores)
                        .font(.subheadline)
                    Toggle("Prioritize 4K / 60FPS / FHD Feeds", isOn: $appState.qualityPriorityEnabled)
                        .font(.subheadline)

                    Picker("Live Score Auto-Refresh", selection: $appState.scoreRefreshInterval) {
                        ForEach(ScoreRefreshInterval.allCases) { s in
                            Text(s.label).tag(s)
                        }
                    }
                    .pickerStyle(.menu)

                    Button {
                        showLeaguesSheet = true
                    } label: {
                        HStack {
                            Text("Favorite & Hidden Leagues")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.white)
                            Spacer()
                            Image(systemName: "chevron.right").foregroundStyle(.secondary)
                        }
                    }
                    .buttonStyle(.plain)

                    Divider().overlay(FjordTheme.border)
                    Text("Pinned Teams")
                        .font(.caption.bold())
                        .foregroundStyle(FjordTheme.iceCyan)

                    ForEach(Array(appState.pinnedTeams).sorted(), id: \.self) { team in
                        HStack {
                            Text(team).font(.subheadline)
                            Spacer()
                            Button {
                                appState.togglePinnedTeam(team)
                            } label: {
                                Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary)
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    HStack {
                        TextField("Add team (e.g. Man United, Arsenal)", text: $newPinnedTeam)
                            .textFieldStyle(.roundedBorder)
                        Button("Add") {
                            let trimmed = newPinnedTeam.trimmingCharacters(in: .whitespaces)
                            if !trimmed.isEmpty {
                                appState.togglePinnedTeam(trimmed)
                                newPinnedTeam = ""
                            }
                        }
                        .buttonStyle(.borderedProminent)
                    }
                }

                // 6. Backup & Data
                settingsCard(title: "Backup & Data", icon: "externaldrive.fill") {
                    HStack(spacing: 10) {
                        Button {
                            exportDocument = BackupDocument(data: appState.exportBackupData())
                            isExportingBackup = true
                        } label: {
                            Label("Export Backup", systemImage: "square.and.arrow.up")
                                .font(.caption.bold())
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                                .background(Color.white, in: RoundedRectangle(cornerRadius: 12))
                                .foregroundStyle(.black)
                        }
                        .buttonStyle(.plain)

                        Button {
                            isImportingBackup = true
                        } label: {
                            Label("Restore Backup", systemImage: "square.and.arrow.down")
                                .font(.caption.bold())
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                                .background(FjordTheme.cardElevated, in: RoundedRectangle(cornerRadius: 12))
                                .foregroundStyle(FjordTheme.iceCyan)
                        }
                        .buttonStyle(.plain)
                    }

                    if let backupStatusMessage {
                        Text(backupStatusMessage)
                            .font(.caption2)
                            .foregroundStyle(FjordTheme.iceCyan)
                    }

                    Button {
                        appState.clearChannelCache()
                    } label: {
                        Label("Clear Local Channel Cache", systemImage: "trash")
                            .font(.caption.bold())
                            .foregroundStyle(FjordTheme.liveRed)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal)
            .padding(.top, 10)
            .padding(.bottom, 120)
        }
        .background(FjordTheme.backgroundGradient.ignoresSafeArea())
        .sheet(isPresented: $showAddPlaylistSheet) {
            PlaylistEditorSheet(existing: nil) { config in
                appState.playlists.append(config)
                Task { await appState.refreshAllPlaylists() }
            }
        }
        .sheet(item: $editingPlaylist) { playlist in
            PlaylistEditorSheet(existing: playlist) { updated in
                if let idx = appState.playlists.firstIndex(where: { $0.id == updated.id }) {
                    appState.playlists[idx] = updated
                    Task { await appState.refreshAllPlaylists() }
                }
            }
        }
        .sheet(isPresented: $showRegionsSheet) {
            RegionsPickerSheet().environmentObject(appState)
        }
        .sheet(isPresented: $showLeaguesSheet) {
            LeaguesManagerSheet().environmentObject(appState)
        }
        .sheet(isPresented: $showHiddenCategoriesSheet) {
            HiddenCategoriesSheet().environmentObject(appState)
        }
        .fileExporter(
            isPresented: $isExportingBackup,
            document: exportDocument,
            contentType: .json,
            defaultFilename: "FSport-Backup"
        ) { result in
            switch result {
            case .success:
                backupStatusMessage = "Backup saved to Files."
            case .failure(let err):
                backupStatusMessage = "Export failed: \(err.localizedDescription)"
            }
        }
        .fileImporter(
            isPresented: $isImportingBackup,
            allowedContentTypes: [.json]
        ) { result in
            switch result {
            case .success(let url):
                let accessed = url.startAccessingSecurityScopedResource()
                defer { if accessed { url.stopAccessingSecurityScopedResource() } }
                do {
                    let data = try Data(contentsOf: url)
                    try appState.importBackupData(data)
                    backupStatusMessage = "Backup restored! Refreshing playlists..."
                    Task { await appState.refreshAllPlaylists() }
                } catch {
                    backupStatusMessage = "Restore failed: \(error.localizedDescription)"
                }
            case .failure(let err):
                backupStatusMessage = "Import failed: \(err.localizedDescription)"
            }
        }
        .navigationTitle("My Settings")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Done") { dismiss() }
                    .fontWeight(.bold)
            }
        }
        }
    }

    private func settingsCard<Content: View>(title: String, icon: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(title, systemImage: icon)
                .font(.subheadline.bold())
                .foregroundStyle(FjordTheme.iceCyan)
            content()
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .fjordCard()
    }
}

struct PlaylistEditorSheet: View {
    @Environment(\.dismiss) private var dismiss
    let existing: PlaylistConfig?
    let onSave: (PlaylistConfig) -> Void

    @State private var name = ""
    @State private var type: PlaylistSourceType = .xtream
    @State private var serverURL = ""
    @State private var username = ""
    @State private var password = ""
    @State private var userAgent = ""
    @State private var xtreamFormat: XtreamStreamFormat = .hls

    var body: some View {
        NavigationStack {
            Form {
                Section("Provider Details") {
                    Picker("Format", selection: $type) {
                        ForEach(PlaylistSourceType.allCases) { item in
                            Text(item.rawValue).tag(item)
                        }
                    }
                    TextField("Playlist Name", text: $name)
                    TextField(type == .xtream ? "Server URL (http://host:8080)" : "M3U URL", text: $serverURL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    if type == .xtream {
                        TextField("Username", text: $username)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                        SecureField("Password", text: $password)
                        Picker("Stream Container", selection: $xtreamFormat) {
                            ForEach(XtreamStreamFormat.allCases) { fmt in
                                Text(fmt.label).tag(fmt)
                            }
                        }
                    }
                }

                Section("Advanced") {
                    TextField("Custom User-Agent (optional)", text: $userAgent)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }
            }
            .navigationTitle(existing == nil ? "Add Provider" : "Edit Provider")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        let config = PlaylistConfig(
                            id: existing?.id ?? UUID(),
                            name: name.isEmpty ? "My Playlist" : name,
                            type: type,
                            serverURL: serverURL,
                            username: username,
                            password: password,
                            epgURL: existing?.epgURL ?? "",
                            isEnabled: existing?.isEnabled ?? true,
                            userAgent: userAgent,
                            xtreamFormat: xtreamFormat
                        )
                        onSave(config)
                        dismiss()
                    }
                    .disabled(serverURL.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .onAppear {
                if let existing {
                    name = existing.name
                    type = existing.type
                    serverURL = existing.serverURL
                    username = existing.username
                    password = existing.password
                    userAgent = existing.userAgent
                    xtreamFormat = existing.xtreamFormat
                }
            }
        }
    }
}

struct RegionsPickerSheet: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section("Select Countries / Languages (Leave Empty for All)") {
                    ForEach(RegionFilter.allCases) { region in
                        let selected = appState.selectedRegions.contains(region)
                        Button {
                            appState.toggleRegion(region)
                        } label: {
                            HStack {
                                Text("\(region.flag) \(region.rawValue)")
                                    .foregroundStyle(.white)
                                Spacer()
                                if selected {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(FjordTheme.electricBlue)
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Languages & Countries")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Clear All") { appState.selectedRegions.removeAll() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

struct LeaguesManagerSheet: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                ForEach(SportCategory.allCases) { category in
                    Section(category.rawValue) {
                        ForEach(SportLeague.allCases.filter { $0.category == category }) { league in
                            let isFav = appState.favoriteLeagues.contains(league)
                            let isHidden = appState.hiddenLeagues.contains(league)
                            HStack {
                                Text(league.displayName)
                                    .foregroundStyle(isHidden ? Color.secondary : Color.white)
                                Spacer()
                                Button {
                                    appState.toggleFavoriteLeague(league)
                                } label: {
                                    Image(systemName: isFav ? "star.fill" : "star")
                                        .foregroundStyle(isFav ? FjordTheme.iceCyan : Color.secondary)
                                }
                                .buttonStyle(.plain)

                                Button {
                                    appState.toggleHiddenLeague(league)
                                } label: {
                                    Image(systemName: isHidden ? "eye.slash.fill" : "eye")
                                        .foregroundStyle(isHidden ? FjordTheme.amber : Color.secondary)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Manage Leagues")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

struct HiddenCategoriesSheet: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                ForEach(Array(appState.hiddenCategories).sorted(), id: \.self) { category in
                    HStack {
                        Text(category)
                        Spacer()
                        Button("Unhide") {
                            appState.unhideCategory(category)
                        }
                        .foregroundStyle(FjordTheme.iceCyan)
                    }
                }
            }
            .navigationTitle("Hidden Categories")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
FS_EOF

cat << 'FS_EOF' > "Sources/PlayerView.swift"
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
FS_EOF

cat << 'FS_EOF' > "Sources/ContentView.swift"
import SwiftUI

enum FjordTab: String, CaseIterable, Identifiable {
    case home = "Home"
    case search = "Search"
    case library = "Library"
    case liveTV = "Live TV"
    case sports = "Sports"

    var id: String { rawValue }
    var icon: String {
        switch self {
        case .home: return "house.fill"
        case .search: return "magnifyingglass"
        case .library: return "square.stack.fill"
        case .liveTV: return "tv.fill"
        case .sports: return "sportscourt.fill"
        }
    }
}

struct ContentView: View {
    @EnvironmentObject var appState: AppState
    @State private var selectedTab: FjordTab = .home

    private var shouldShowInAppPiP: Bool {
        guard appState.activeChannel != nil else { return false }
        guard !appState.isPlayerExpanded && !appState.isMultiViewPresented else { return false }
        return selectedTab != .liveTV || appState.isInAppPiP
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            Group {
                switch selectedTab {
                case .home:
                    HomeView()
                case .search:
                    SearchView()
                case .library:
                    LibraryView()
                case .liveTV:
                    LiveTVView()
                case .sports:
                    SportsHubView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            // Draggable In-App Floating PiP Video Window (watch live video while browsing any tab)
            if shouldShowInAppPiP, let channel = appState.activeChannel {
                VStack {
                    Spacer()
                    HStack {
                        Spacer()
                        InAppPiPOverlayView(channel: channel)
                            .environmentObject(appState)
                    }
                    .padding(.trailing, 14)
                    .padding(.bottom, 86)
                }
                .transition(.scale(scale: 0.85).combined(with: .opacity))
            }

            // Nuvio Floating Smoked-Glass Capsule Tab Bar (Home -> Search -> Library -> Live TV -> Sports)
            HStack(spacing: 4) {
                ForEach(FjordTab.allCases) { tab in
                    let active = selectedTab == tab
                    Button {
                        HapticsManager.selection()
                        withAnimation(.spring(response: 0.25, dampingFraction: 0.82)) {
                            selectedTab = tab
                            if tab == .liveTV {
                                appState.isInAppPiP = false
                            }
                        }
                    } label: {
                        VStack(spacing: 3) {
                            Image(systemName: tab.icon)
                                .font(.system(size: 16, weight: .semibold))
                            Text(tab.rawValue)
                                .font(.system(size: 10, weight: .semibold))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(
                            active ? Color.white.opacity(0.16) : Color.clear,
                            in: Capsule()
                        )
                        .foregroundStyle(active ? Color.white : Color.white.opacity(0.58))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
            .background(.ultraThinMaterial, in: Capsule())
            .background(Color(red: 0.08, green: 0.08, blue: 0.09).opacity(0.84), in: Capsule())
            .overlay(Capsule().stroke(Color.white.opacity(0.10), lineWidth: 1))
            .shadow(color: Color.black.opacity(0.65), radius: 14, y: 6)
            .padding(.horizontal, 14)
            .padding(.bottom, 6)

            // Top Floating Toast Pill Overlay
            if let toast = appState.toastMessage {
                VStack {
                    NuvioToastPill(message: toast)
                        .padding(.top, 12)
                    Spacer()
                }
                .transition(.move(edge: .top).combined(with: .opacity))
                .allowsHitTesting(false)
            }
        }
        .sheet(isPresented: $appState.isSettingsPresented) {
            SettingsView()
                .environmentObject(appState)
        }
        .fullScreenCover(isPresented: $appState.isPlayerExpanded) {
            if let channel = appState.activeChannel {
                PlayerView(channel: channel)
                    .environmentObject(appState)
            }
        }
        .fullScreenCover(isPresented: $appState.isMultiViewPresented) {
            MultiViewPlayerView()
                .environmentObject(appState)
        }
    }
}
FS_EOF

git add .
git commit -m "F Sport v6: Nuvio UI, OLED monochrome theme, Library tab, My Settings top-right & remove VPN"
git push
echo "F Sport v6 pushed to FSport! Check the Actions tab on GitHub."
