#!/usr/bin/env bash
set -e
mkdir -p Sources .github/workflows Resources/Assets.xcassets/AppIcon.appiconset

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
        CFBundleShortVersionString: "3.0"
        CFBundleVersion: "3"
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

cat << 'FS_EOF' > "Sources/Utilities.swift"
import Foundation
import SwiftUI
import CFNetwork
import UniformTypeIdentifiers
import UserNotifications
#if os(iOS)
import UIKit
#endif

// MARK: - VPN Detector (No special entitlements needed)

@MainActor
final class VPNMonitor: ObservableObject {
    static let shared = VPNMonitor()
    @Published private(set) var isConnected: Bool = false
    private var timer: Timer?

    private init() {
        refresh()
        timer = Timer.scheduledTimer(withTimeInterval: 4.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.refresh()
            }
        }
    }

    func refresh() {
        isConnected = Self.detectActiveVPN()
    }

    static func detectActiveVPN() -> Bool {
        guard let cfDict = CFNetworkCopySystemProxySettings()?.takeRetainedValue() as? [String: Any],
              let scopes = cfDict["__SCOPED__"] as? [String: Any] else {
            return false
        }
        let vpnPrefixes = ["tap", "tun", "ppp", "ipsec", "utun"]
        for key in scopes.keys {
            let lower = key.lowercased()
            if vpnPrefixes.contains(where: { lower.hasPrefix($0) }) {
                return true
            }
        }
        return false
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
    var version: Int = 2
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
    var vpnKillSwitchEnabled: Bool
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
    case tables = "Tables"
    case networks = "League Networks"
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
}
FS_EOF

cat << 'FS_EOF' > "Sources/PlaylistService.swift"
import Foundation

final class PlaylistService {
    static let shared = PlaylistService()
    private init() {}

    private var cacheURL: URL {
        let dir = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return dir.appendingPathComponent("fjordsports_channels_cache.json")
    }

    func saveCachedChannels(_ channels: [Channel]) {
        Task.detached(priority: .utility) { [cacheURL] in
            if let data = try? JSONEncoder().encode(channels) {
                try? data.write(to: cacheURL, options: .atomic)
            }
        }
    }

    func loadCachedChannels() async -> [Channel] {
        let url = cacheURL
        return await Task.detached(priority: .userInitiated) {
            guard let data = try? Data(contentsOf: url),
                  let channels = try? JSONDecoder().decode([Channel].self, from: data) else {
                return []
            }
            return Self.deduplicate(channels)
        }.value
    }

    func clearCache() {
        try? FileManager.default.removeItem(at: cacheURL)
    }

    nonisolated static func deduplicate(_ channels: [Channel]) -> [Channel] {
        var seen = Set<String>()
        seen.reserveCapacity(channels.count)
        var result: [Channel] = []
        result.reserveCapacity(channels.count)
        for ch in channels {
            if seen.insert(ch.id).inserted {
                result.append(ch)
            }
        }
        return result
    }

    private func makeRequest(url: URL, userAgent: String) -> URLRequest {
        var req = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 45)
        let ua = userAgent.trimmingCharacters(in: .whitespacesAndNewlines)
        if !ua.isEmpty {
            req.setValue(ua, forHTTPHeaderField: "User-Agent")
        }
        return req
    }

    func fetchChannels(for config: PlaylistConfig) async throws -> [Channel] {
        let ua = config.userAgent.trimmingCharacters(in: .whitespacesAndNewlines)
        switch config.type {
        case .m3u:
            guard let url = URL(string: config.serverURL.trimmingCharacters(in: .whitespacesAndNewlines)) else {
                throw URLError(.badURL)
            }
            let (data, _) = try await URLSession.shared.data(for: makeRequest(url: url, userAgent: ua))
            return await Task.detached(priority: .userInitiated) {
                guard let text = String(data: data, encoding: .utf8) ?? String(data: data, encoding: .ascii) else {
                    return []
                }
                return Self.parseM3U(text, playlistID: config.id.uuidString, userAgent: ua.isEmpty ? nil : ua)
            }.value

        case .xtream:
            return try await fetchXtreamLiveChannels(config: config)
        }
    }

    // MARK: - Fast M3U / M3U8 Parser (Zero Regexes, Strictly Unique IDs)
    nonisolated static func parseM3U(_ content: String, playlistID: String = "m3u", userAgent: String? = nil) -> [Channel] {
        var channels: [Channel] = []
        var seenIDs = Set<String>()
        let lines = content.components(separatedBy: .newlines)
        channels.reserveCapacity(lines.count / 2)

        var currentName: String?
        var currentLogo: URL?
        var currentGroup: String = "Uncategorized"
        var currentTvgID: String?

        for rawLine in lines {
            let line = rawLine.trimmingCharacters(in: .whitespacesAndNewlines)
            if line.isEmpty { continue }

            if line.hasPrefix("#EXTINF:") {
                if let logoStr = extractAttributeFast("tvg-logo", from: line), !logoStr.isEmpty {
                    currentLogo = URL(string: logoStr)
                } else {
                    currentLogo = nil
                }
                currentGroup = extractAttributeFast("group-title", from: line) ?? "Uncategorized"
                currentTvgID = extractAttributeFast("tvg-id", from: line)

                if let commaIndex = line.lastIndex(of: ",") {
                    currentName = String(line[line.index(after: commaIndex)...]).trimmingCharacters(in: .whitespaces)
                } else {
                    currentName = "Unknown Channel"
                }
            } else if !line.hasPrefix("#"), let streamURL = URL(string: line) {
                let name = currentName ?? "Channel \(channels.count + 1)"
                let baseID = "\(playlistID)-\(name)-\(streamURL.absoluteString)"
                // Skip exact duplicate entries from messy M3U lists so IDs are 100% unique
                if seenIDs.insert(baseID).inserted {
                    channels.append(
                        Channel(
                            id: baseID,
                            name: name,
                            streamURL: streamURL,
                            logoURL: currentLogo,
                            group: currentGroup.isEmpty ? "Uncategorized" : currentGroup,
                            epgID: currentTvgID,
                            nowPlaying: nil,
                            userAgent: userAgent
                        )
                    )
                }
                currentName = nil
                currentLogo = nil
                currentGroup = "Uncategorized"
                currentTvgID = nil
            }
        }
        return channels
    }

    nonisolated private static func extractAttributeFast(_ name: String, from line: String) -> String? {
        let token = "\(name)=\""
        guard let startRange = line.range(of: token, options: [.caseInsensitive]) else { return nil }
        let after = startRange.upperBound
        guard let endQuote = line[after...].firstIndex(of: "\"") else { return nil }
        return String(line[after..<endQuote])
    }

    // MARK: - Xtream Codes API
    private struct XtreamCategory: Decodable {
        let category_id: String
        let category_name: String
    }

    private struct XtreamStream: Decodable {
        let stream_id: Int
        let name: String
        let stream_icon: String?
        let epg_channel_id: String?
        let category_id: String?
    }

    private func fetchXtreamLiveChannels(config: PlaylistConfig) async throws -> [Channel] {
        var base = config.serverURL.trimmingCharacters(in: .whitespacesAndNewlines)
        if base.hasSuffix("/") { base.removeLast() }
        let ua = config.userAgent.trimmingCharacters(in: .whitespacesAndNewlines)

        let user = config.username.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? config.username
        let pass = config.password.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? config.password

        guard let catURL = URL(string: "\(base)/player_api.php?username=\(user)&password=\(pass)&action=get_live_categories"),
              let streamsURL = URL(string: "\(base)/player_api.php?username=\(user)&password=\(pass)&action=get_live_streams") else {
            throw URLError(.badURL)
        }

        async let catData = URLSession.shared.data(for: makeRequest(url: catURL, userAgent: ua))
        async let streamData = URLSession.shared.data(for: makeRequest(url: streamsURL, userAgent: ua))

        let (cBytes, _) = try await catData
        let (sBytes, _) = try await streamData
        let ext = config.xtreamFormat.rawValue
        let configID = config.id.uuidString

        return try await Task.detached(priority: .userInitiated) {
            let categories = (try? JSONDecoder().decode([XtreamCategory].self, from: cBytes)) ?? []
            let categoryMap = Dictionary(categories.map { ($0.category_id, $0.category_name) }, uniquingKeysWith: { first, _ in first })
            let streams = try JSONDecoder().decode([XtreamStream].self, from: sBytes)

            var seen = Set<String>()
            var result: [Channel] = []
            result.reserveCapacity(streams.count)

            for stream in streams {
                let id = "xtream-\(configID)-\(stream.stream_id)"
                guard seen.insert(id).inserted,
                      let url = URL(string: "\(base)/live/\(user)/\(pass)/\(stream.stream_id).\(ext)") else { continue }
                let groupName = stream.category_id.flatMap { categoryMap[$0] } ?? "Live TV"
                let logoURL = stream.stream_icon.flatMap { $0.isEmpty ? nil : URL(string: $0) }

                result.append(
                    Channel(
                        id: id,
                        name: stream.name,
                        streamURL: url,
                        logoURL: logoURL,
                        group: groupName,
                        epgID: stream.epg_channel_id,
                        nowPlaying: nil,
                        userAgent: ua.isEmpty ? nil : ua
                    )
                )
            }
            return result
        }.value
    }
}
FS_EOF

cat << 'FS_EOF' > "Sources/SportsService.swift"
import Foundation

final class SportsService {
    static let shared = SportsService()
    private init() {}

    func fetchEvents(for league: SportLeague, date: Date = Date()) async throws -> [SportEvent] {
        let df = DateFormatter()
        df.calendar = Calendar(identifier: .gregorian)
        df.dateFormat = "yyyyMMdd"
        let dateParam = df.string(from: date)

        let urlString = "https://site.api.espn.com/apis/site/v2/sports/\(league.sportPath)/\(league.rawValue)/scoreboard?dates=\(dateParam)"
        guard let url = URL(string: urlString) else { throw URLError(.badURL) }

        let (data, _) = try await URLSession.shared.data(from: url)
        let decoded = try JSONDecoder().decode(ESPNScoreboardResponse.self, from: data)

        let isoFormatter = ISO8601DateFormatter()
        isoFormatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let fallbackFormatter = ISO8601DateFormatter()

        return decoded.events.compactMap { event in
            guard let comp = event.competitions.first,
                  let home = comp.competitors.first(where: { $0.homeAway == "home" }) ?? comp.competitors.first,
                  let away = comp.competitors.first(where: { $0.homeAway == "away" }) ?? comp.competitors.last else {
                return nil
            }

            let parsedDate = isoFormatter.date(from: event.date) ?? fallbackFormatter.date(from: event.date) ?? date
            let state = SportEvent.EventState(rawValue: event.status.type.state) ?? .pre
            let networks = comp.broadcasts?.flatMap { $0.names } ?? []

            return SportEvent(
                id: event.id,
                league: league,
                title: event.name,
                homeTeam: home.team.shortDisplayName ?? home.team.displayName,
                awayTeam: away.team.shortDisplayName ?? away.team.displayName,
                homeScore: home.score ?? "0",
                awayScore: away.score ?? "0",
                homeLogo: home.team.logo.flatMap { URL(string: $0) },
                awayLogo: away.team.logo.flatMap { URL(string: $0) },
                statusText: event.status.type.shortDetail,
                state: state,
                startTime: parsedDate,
                broadcastNetworks: networks
            )
        }
    }

    func fetchEventsAcrossLeagues(_ leagues: [SportLeague], date: Date = Date()) async -> [SportEvent] {
        var combined: [SportEvent] = []
        await withTaskGroup(of: [SportEvent].self) { group in
            for league in leagues {
                group.addTask {
                    (try? await self.fetchEvents(for: league, date: date)) ?? []
                }
            }
            for await batch in group {
                combined.append(contentsOf: batch)
            }
        }
        var seen = Set<String>()
        return combined.filter { seen.insert($0.id).inserted }
    }

    func fetchStandings(for league: SportLeague) async throws -> [StandingGroup] {
        let urlString = "https://site.api.espn.com/apis/v2/sports/\(league.sportPath)/\(league.rawValue)/standings"
        guard let url = URL(string: urlString) else { throw URLError(.badURL) }

        let (data, _) = try await URLSession.shared.data(from: url)
        guard let root = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return []
        }

        var groups: [StandingGroup] = []
        collectStandingGroups(from: root, defaultName: league.displayName, into: &groups)
        return groups
    }

    // MARK: - Match Center Summary (Stats, Key Events / Timeline, Lineups)

    func fetchMatchSummary(for event: SportEvent) async throws -> MatchSummary {
        let urlString = "https://site.api.espn.com/apis/site/v2/sports/\(event.league.sportPath)/\(event.league.rawValue)/summary?event=\(event.id)"
        guard let url = URL(string: urlString) else { throw URLError(.badURL) }

        let (data, _) = try await URLSession.shared.data(from: url)
        guard let root = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return MatchSummary(eventID: event.id, stats: [], keyEvents: [], lineups: [], venue: nil)
        }

        // Venue
        var venueName: String?
        if let gameInfo = root["gameInfo"] as? [String: Any],
           let venue = gameInfo["venue"] as? [String: Any],
           let fullName = venue["fullName"] as? String {
            venueName = fullName
        }

        // 1. Boxscore Team Statistics
        var statsRows: [MatchStatRow] = []
        if let boxscore = root["boxscore"] as? [String: Any],
           let teams = boxscore["teams"] as? [[String: Any]], teams.count >= 2 {
            // Match away/home order against event team names if possible
            var awayStats = (teams[0]["statistics"] as? [[String: Any]]) ?? []
            var homeStats = (teams[1]["statistics"] as? [[String: Any]]) ?? []
            if let t0 = teams[0]["team"] as? [String: Any],
               let name0 = (t0["shortDisplayName"] as? String) ?? (t0["displayName"] as? String),
               name0.localizedCaseInsensitiveContains(event.homeTeam) {
                swap(&awayStats, &homeStats)
            }
            let homeLookup: [String: String] = Dictionary(
                homeStats.compactMap { stat -> (String, String)? in
                    guard let label = (stat["label"] as? String) ?? (stat["name"] as? String),
                          let val = stat["displayValue"] as? String else { return nil }
                    return (label, val)
                },
                uniquingKeysWith: { first, _ in first }
            )
            for (idx, stat) in awayStats.enumerated() {
                guard let label = (stat["label"] as? String) ?? (stat["name"] as? String),
                      let awayVal = stat["displayValue"] as? String else { continue }
                let homeVal = homeLookup[label] ?? "-"
                statsRows.append(MatchStatRow(id: "stat-\(idx)-\(label)", label: label, awayValue: awayVal, homeValue: homeVal))
            }
        }

        // 2. Key Events / Timeline (Soccer keyEvents or US Sports scoringPlays)
        var timeline: [MatchKeyEvent] = []
        if let keyEvents = root["keyEvents"] as? [[String: Any]] {
            for (idx, item) in keyEvents.enumerated() {
                let clock = ((item["clock"] as? [String: Any])?["displayValue"] as? String) ?? ""
                let typeText = ((item["type"] as? [String: Any])?["text"] as? String) ?? "Event"
                let text = (item["text"] as? String) ?? typeText
                let teamName = ((item["team"] as? [String: Any])?["displayName"] as? String) ?? ""
                let icon = Self.iconForEvent(typeText: typeText)
                timeline.append(
                    MatchKeyEvent(
                        id: "ke-\(idx)-\(clock)",
                        clock: clock.isEmpty ? "•" : clock,
                        title: typeText,
                        detail: text,
                        teamName: teamName,
                        iconName: icon
                    )
                )
            }
        } else if let scoringPlays = root["scoringPlays"] as? [[String: Any]] {
            for (idx, item) in scoringPlays.enumerated() {
                let clock = ((item["clock"] as? [String: Any])?["displayValue"] as? String) ?? ""
                let period = ((item["period"] as? [String: Any])?["number"] as? Int).map { "P\($0)" } ?? ""
                let title = ((item["type"] as? [String: Any])?["text"] as? String) ?? "Score"
                let text = (item["text"] as? String) ?? ""
                let teamName = ((item["team"] as? [String: Any])?["displayName"] as? String) ?? ""
                timeline.append(
                    MatchKeyEvent(
                        id: "sp-\(idx)-\(clock)",
                        clock: [period, clock].filter { !$0.isEmpty }.joined(separator: " "),
                        title: title,
                        detail: text,
                        teamName: teamName,
                        iconName: "flame.fill"
                    )
                )
            }
        }

        // 3. Lineups / Rosters
        var teamLineups: [TeamLineup] = []
        if let rosters = root["rosters"] as? [[String: Any]] {
            for (rIdx, rosterObj) in rosters.enumerated() {
                let teamDict = rosterObj["team"] as? [String: Any]
                let tName = (teamDict?["shortDisplayName"] as? String) ?? (teamDict?["displayName"] as? String) ?? "Team \(rIdx + 1)"
                let formation = (rosterObj["formation"] as? String) ?? ""
                let rawPlayers = (rosterObj["roster"] as? [[String: Any]]) ?? []
                let players: [LineupPlayer] = rawPlayers.enumerated().compactMap { pIdx, pObj in
                    let athlete = pObj["athlete"] as? [String: Any]
                    let pName = (athlete?["displayName"] as? String) ?? (athlete?["shortName"] as? String)
                    guard let pName, !pName.isEmpty else { return nil }
                    let jersey = (pObj["jersey"] as? String) ?? (athlete?["jersey"] as? String) ?? ""
                    let pos = ((pObj["position"] as? [String: Any])?["abbreviation"] as? String) ?? ""
                    let starter = (pObj["starter"] as? Bool) ?? true
                    return LineupPlayer(
                        id: "p-\(rIdx)-\(pIdx)-\(pName)",
                        name: pName,
                        jersey: jersey,
                        position: pos,
                        isStarter: starter
                    )
                }
                if !players.isEmpty {
                    teamLineups.append(TeamLineup(id: "lu-\(rIdx)-\(tName)", teamName: tName, formation: formation, players: players))
                }
            }
        }

        return MatchSummary(
            eventID: event.id,
            stats: statsRows,
            keyEvents: timeline,
            lineups: teamLineups,
            venue: venueName
        )
    }

    private static func iconForEvent(typeText: String) -> String {
        let lower = typeText.lowercased()
        if lower.contains("goal") || lower.contains("penalty - scored") { return "soccerball" }
        if lower.contains("yellow") { return "rectangle.portrait.fill" }
        if lower.contains("red") { return "rectangle.portrait.fill" }
        if lower.contains("sub") { return "arrow.left.arrow.right" }
        return "clock.fill"
    }

    private func collectStandingGroups(from node: [String: Any], defaultName: String, into groups: inout [StandingGroup]) {
        let nodeName = (node["name"] as? String) ?? defaultName

        if let standings = node["standings"] as? [String: Any],
           let rawEntries = standings["entries"] as? [[String: Any]], !rawEntries.isEmpty {
            let parsed: [StandingEntry] = rawEntries.enumerated().compactMap { idx, item in
                guard let team = item["team"] as? [String: Any] else { return nil }
                let teamName = (team["shortDisplayName"] as? String) ?? (team["displayName"] as? String) ?? "Team"
                var logoURL: URL?
                if let logos = team["logos"] as? [[String: Any]], let href = logos.first?["href"] as? String {
                    logoURL = URL(string: href)
                }
                let stats = (item["stats"] as? [[String: Any]]) ?? []
                func statValue(_ names: [String]) -> String {
                    for target in names {
                        if let found = stats.first(where: { ($0["name"] as? String)?.lowercased() == target.lowercased() || ($0["abbreviation"] as? String)?.lowercased() == target.lowercased() }) {
                            if let disp = found["displayValue"] as? String, !disp.isEmpty { return disp }
                            if let val = found["value"] as? NSNumber { return val.stringValue }
                        }
                    }
                    return "-"
                }

                let rankStr = statValue(["rank", "playoffSeed"])
                let rankInt = Int(rankStr) ?? (idx + 1)

                return StandingEntry(
                    id: "\(nodeName)-\(teamName)-\(idx)",
                    rank: rankInt,
                    teamName: teamName,
                    teamLogo: logoURL,
                    played: statValue(["gamesPlayed", "GP"]),
                    wins: statValue(["wins", "W"]),
                    drawsOrTies: statValue(["ties", "draws", "T", "D", "otLosses"]),
                    losses: statValue(["losses", "L"]),
                    diff: statValue(["pointDifferential", "differential", "GD", "DIFF"]),
                    pointsOrPct: statValue(["points", "PTS", "winPercent", "PCT"])
                )
            }
            if !parsed.isEmpty {
                groups.append(StandingGroup(id: "\(nodeName)-\(groups.count)", name: nodeName, entries: parsed))
            }
        }

        if let children = node["children"] as? [[String: Any]] {
            for child in children {
                collectStandingGroups(from: child, defaultName: nodeName, into: &groups)
            }
        }
    }

    // MARK: - ESPN JSON DTOs
    private struct ESPNScoreboardResponse: Decodable {
        let events: [ESPNEvent]
    }

    private struct ESPNEvent: Decodable {
        let id: String
        let name: String
        let date: String
        let status: ESPNStatus
        let competitions: [ESPNCompetition]
    }

    private struct ESPNStatus: Decodable {
        let type: ESPNStatusType
    }

    private struct ESPNStatusType: Decodable {
        let state: String
        let shortDetail: String
    }

    private struct ESPNCompetition: Decodable {
        let competitors: [ESPNCompetitor]
        let broadcasts: [ESPNBroadcast]?
    }

    private struct ESPNCompetitor: Decodable {
        let homeAway: String
        let score: String?
        let team: ESPNTeam
    }

    private struct ESPNTeam: Decodable {
        let displayName: String
        let shortDisplayName: String?
        let logo: String?
    }

    private struct ESPNBroadcast: Decodable {
        let names: [String]
    }
}
FS_EOF

cat << 'FS_EOF' > "Sources/ChannelMatcher.swift"
import Foundation

struct ChannelMatcher {
    static func matchChannels(
        for event: SportEvent,
        from indexed: [IndexedChannel],
        manualOverrideID: String?,
        preferredRegions: Set<RegionFilter> = [],
        prioritizeQuality: Bool = true
    ) -> [Channel] {
        if let overrideID = manualOverrideID,
           let pinned = indexed.first(where: { $0.channel.id == overrideID })?.channel {
            let others = scoreAndSort(
                event: event,
                indexed: indexed,
                excludingID: overrideID,
                preferredRegions: preferredRegions,
                prioritizeQuality: prioritizeQuality
            )
            return [pinned] + others
        }
        return scoreAndSort(
            event: event,
            indexed: indexed,
            excludingID: nil,
            preferredRegions: preferredRegions,
            prioritizeQuality: prioritizeQuality
        )
    }

    private static func scoreAndSort(
        event: SportEvent,
        indexed: [IndexedChannel],
        excludingID: String?,
        preferredRegions: Set<RegionFilter>,
        prioritizeQuality: Bool
    ) -> [Channel] {
        let homeTokens = normalize(event.homeTeam)
        let awayTokens = normalize(event.awayTeam)
        let networkTokens = event.broadcastNetworks.flatMap { normalize($0) }
        let leagueKeywords = event.league.broadcastKeywords

        var scored: [(channel: Channel, score: Int)] = []

        for item in indexed {
            if let excludingID, item.channel.id == excludingID { continue }
            let haystack = item.haystackLower
            var score = 0

            // Strong match: team names in channel title or EPG
            if containsAll(haystack, tokens: homeTokens) && !homeTokens.isEmpty { score += 50 }
            if containsAll(haystack, tokens: awayTokens) && !awayTokens.isEmpty { score += 50 }

            // Medium match: official broadcast network name (e.g., TNT, USA, CBS, Sky Sports)
            for net in networkTokens where net.count >= 2 && haystack.contains(net) {
                score += 25
            }

            // Light match: league/sport channel group keywords
            for kw in leagueKeywords where haystack.contains(kw) {
                score += 10
            }

            if score >= 20 {
                if !preferredRegions.isEmpty && !item.regions.isDisjoint(with: preferredRegions) {
                    score += 18
                }
                if prioritizeQuality {
                    score += item.qualityScore
                }
                scored.append((item.channel, score))
            }
        }

        return scored
            .sorted { $0.score > $1.score }
            .prefix(12)
            .map { $0.channel }
    }

    static func detectLeagueNetworks(from indexed: [IndexedChannel], prioritizeQuality: Bool = true) -> [Channel] {
        let networkKeywords = [
            "nfl network", "nfl redzone", "nba tv", "nhl network", "mlb network",
            "espn", "sky sports", "tnt sports", "cbs sports", "fox sports", "fs1", "fs2",
            "nbc sports", "usa network", "bein sports", "dazn", "nwsl", "ion",
            "tennis channel", "golf channel", "ufc", "f1", "formula 1", "premier sports", "tsn", "sportsnet"
        ]
        let matched = indexed.filter { item in
            networkKeywords.contains { item.haystackLower.contains($0) }
        }
        if prioritizeQuality {
            return Array(matched.sorted { $0.qualityScore > $1.qualityScore }.prefix(60).map { $0.channel })
        }
        return Array(matched.prefix(60).map { $0.channel })
    }

    private static func normalize(_ text: String) -> [String] {
        let stopWords: Set<String> = ["fc", "sc", "cf", "united", "city", "the", "of", "and"]
        return text
            .lowercased()
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { $0.count >= 3 && !stopWords.contains($0) }
    }

    private static func containsAll(_ haystack: String, tokens: [String]) -> Bool {
        guard !tokens.isEmpty else { return false }
        return tokens.allSatisfy { haystack.contains($0) }
    }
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
    @Published var selectedRegions: Set<RegionFilter> = [] {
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
    @Published var vpnKillSwitchEnabled: Bool = false {
        didSet { UserDefaults.standard.set(vpnKillSwitchEnabled, forKey: "vpnKillSwitchEnabled") }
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
    @Published var isMultiViewPresented: Bool = false
    @Published var vpnBlockedAlertVisible: Bool = false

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

                    indexed.append(
                        IndexedChannel(
                            channel: ch,
                            cleanName: clean,
                            qualityBadges: badges,
                            qualityScore: qScore,
                            regions: regions,
                            isSportsOrEvent: isSports,
                            haystackLower: hay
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
            let result = await Task.detached(priority: .userInitiated) { () -> ([IndexedChannel], [Channel], [(name: String, count: Int, isPinned: Bool)], [Channel]) in
                var filteredIdx: [IndexedChannel] = []
                filteredIdx.reserveCapacity(allIndexed.count)
                var counts: [String: Int] = [:]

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

                let networks = ChannelMatcher.detectLeagueNetworks(from: filteredIdx, prioritizeQuality: prioritizeQ)
                return (filteredIdx, rawFiltered, sortedCats, networks)
            }.value

            guard !Task.isCancelled else { return }
            self.indexedFilteredChannels = result.0
            self.filteredChannels = result.1
            self.visibleCategories = result.2
            self.leagueNetworks = result.3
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
        VPNMonitor.shared.refresh()
        if vpnKillSwitchEnabled && !VPNMonitor.shared.isConnected {
            vpnBlockedAlertVisible = true
            return
        }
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
        isPlayerExpanded = expand
    }

    func openInMultiView(secondary channel: Channel) {
        VPNMonitor.shared.refresh()
        if vpnKillSwitchEnabled && !VPNMonitor.shared.isConnected {
            vpnBlockedAlertVisible = true
            return
        }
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

    func toggleFavorite(_ channel: Channel) {
        if favoriteChannelIDs.contains(channel.id) {
            favoriteChannelIDs.remove(channel.id)
        } else {
            favoriteChannelIDs.insert(channel.id)
        }
    }

    func togglePinCategory(_ category: String) {
        if pinnedCategories.contains(category) {
            pinnedCategories.remove(category)
        } else {
            pinnedCategories.insert(category)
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
        if scheduledAlertEventIDs.contains(event.id) {
            NotificationManager.shared.cancelKickoffAlert(eventID: event.id)
            scheduledAlertEventIDs.remove(event.id)
        } else {
            let ok = await NotificationManager.shared.scheduleKickoffAlert(for: event)
            if ok {
                scheduledAlertEventIDs.insert(event.id)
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
            vpnKillSwitchEnabled: vpnKillSwitchEnabled,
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
        vpnKillSwitchEnabled = payload.vpnKillSwitchEnabled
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
        if let regions = loadCodable([RegionFilter].self, key: "selectedRegions") { selectedRegions = Set(regions) }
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
        vpnKillSwitchEnabled = ud.bool(forKey: "vpnKillSwitchEnabled")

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

cat << 'FS_EOF' > "Sources/PlayerView.swift"
import SwiftUI
import UIKit
import AVKit
import AVFoundation
#if canImport(MobileVLCKit)
import MobileVLCKit
#endif

// MARK: - PiP Session Holder (keeps AVPlayer + PiP alive if SwiftUI dismisses while PiP is active)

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

// MARK: - Fullscreen Player (Level 2 Dual Engine + Portrait PiP + Backup Feeds Switcher)

struct PlayerView: View {
    @EnvironmentObject var appState: AppState
    let channel: Channel

    @State private var activeEngine: PlayerEngine = .avplayer
    @State private var aspectMode: VideoAspectMode = .fit
    @State private var isMuted: Bool = false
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

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            DualEnginePlayerSurface(
                channel: channel,
                engine: activeEngine,
                aspectMode: aspectMode,
                isMuted: isMuted,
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
                    HStack(spacing: 8) {
                        Button {
                            appState.isPlayerExpanded = false
                        } label: {
                            Image(systemName: "chevron.down")
                                .font(.headline.bold())
                                .foregroundStyle(.white)
                                .frame(width: 36, height: 36)
                                .background(.ultraThinMaterial, in: Circle())
                        }
                        .buttonStyle(.plain)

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

                        // In-Player Backup Feeds Switcher (shown when playing a Sports Hub match)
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

                        // Portrait & Landscape Picture-in-Picture Button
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
                                .background(.ultraThinMaterial, in: Circle())
                        }
                        .buttonStyle(.plain)

                        // Engine Switcher (AVPlayer <-> VLCKit)
                        Button {
                            activeEngine = (activeEngine == .vlc) ? .avplayer : .vlc
                            reloadToken = UUID()
                        } label: {
                            Text(activeEngine == .vlc ? "VLC" : "AVP")
                                .font(.caption2.bold())
                                .foregroundStyle(.white)
                                .padding(.horizontal, 9)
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
                                .font(.caption2.bold())
                                .foregroundStyle(.white)
                                .padding(.horizontal, 9)
                                .padding(.vertical, 6)
                                .background(.ultraThinMaterial, in: Capsule())
                        }
                        .buttonStyle(.plain)

                        // Audio / Subtitles Picker
                        Button {
                            showTracksSheet = true
                        } label: {
                            Image(systemName: "captions.bubble.fill")
                                .font(.caption)
                                .foregroundStyle(.white)
                                .frame(width: 34, height: 34)
                                .background(.ultraThinMaterial, in: Circle())
                        }
                        .buttonStyle(.plain)

                        // Multi-View + External Player Menu
                        Menu {
                            Button {
                                isMuted.toggle()
                            } label: {
                                Label(isMuted ? "Unmute" : "Mute", systemImage: isMuted ? "speaker.wave.2" : "speaker.slash")
                            }
                            Button {
                                reloadToken = UUID()
                            } label: {
                                Label("Reconnect Stream", systemImage: "arrow.clockwise")
                            }
                            Button {
                                appState.isPlayerExpanded = false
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
                                .font(.subheadline.bold())
                                .foregroundStyle(.white)
                                .frame(width: 34, height: 34)
                                .background(.ultraThinMaterial, in: Circle())
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 14)
                    .background(
                        LinearGradient(colors: [Color.black.opacity(0.8), Color.clear], startPoint: .top, endPoint: .bottom)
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
            PiPRetainer.shared.onRestorePlayerUI = {
                appState.isPlayerExpanded = true
            }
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
        .sheet(isPresented: $showFeedsSheet) {
            BackupFeedsSheet(currentChannel: channel)
                .environmentObject(appState)
                .presentationDetents([.medium])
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
    let reloadToken: UUID
    var pipToggleTrigger: UUID? = nil
    var selectedAudioTrackID: String? = nil
    var selectedSubtitleTrackID: String? = nil
    var showsNativeControls: Bool = false
    var onTracksLoaded: (([PlayerTrack], [PlayerTrack]) -> Void)? = nil
    var onStatusChange: ((String?) -> Void)? = nil
    var onPiPStateChange: ((Bool) -> Void)? = nil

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
                AVPlayerLayerRepresentable(
                    url: channel.streamURL,
                    userAgent: channel.userAgent ?? "",
                    bufferSeconds: Double(appState.bufferPreset.rawValue),
                    minimizeStalling: appState.minimizeStalling,
                    bufferWhilePaused: appState.bufferWhilePaused,
                    autoReconnectSeconds: appState.autoReconnectSeconds,
                    aspectMode: aspectMode,
                    isMuted: isMuted,
                    reloadToken: reloadToken,
                    pipToggleTrigger: pipToggleTrigger,
                    selectedAudioTrackID: selectedAudioTrackID,
                    selectedSubtitleTrackID: selectedSubtitleTrackID,
                    onTracksLoaded: onTracksLoaded,
                    onStatusChange: onStatusChange,
                    onPiPStateChange: onPiPStateChange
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
                    reloadToken: reloadToken,
                    pipToggleTrigger: pipToggleTrigger,
                    selectedAudioTrackID: selectedAudioTrackID,
                    selectedSubtitleTrackID: selectedSubtitleTrackID,
                    onTracksLoaded: onTracksLoaded,
                    onStatusChange: onStatusChange,
                    onPiPStateChange: onPiPStateChange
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
    let reloadToken: UUID
    let pipToggleTrigger: UUID?
    let selectedAudioTrackID: String?
    let selectedSubtitleTrackID: String?
    let onTracksLoaded: (([PlayerTrack], [PlayerTrack]) -> Void)?
    let onStatusChange: ((String?) -> Void)?
    let onPiPStateChange: ((Bool) -> Void)?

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
            onStatusChange: onStatusChange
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

        func togglePiP() {
            guard let pip = pipController else { return }
            if pip.isPictureInPictureActive {
                pip.stopPictureInPicture()
            } else if pip.isPictureInPicturePossible {
                pip.startPictureInPicture()
            } else {
                // Retry briefly once video frames render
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
            containerView?.playerLayer.player = avPlayer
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
            // Keep stream playing if floating in Picture-in-Picture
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
                            .background(FjordTheme.electricBlue.opacity(0.85), in: Capsule())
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

cat << 'FS_EOF' > "Sources/HomeView.swift"
import SwiftUI

struct HomeView: View {
    @EnvironmentObject var appState: AppState
    @ObservedObject private var vpnMonitor = VPNMonitor.shared
    @State private var selectedEvent: SportEvent?

    private var liveOrUpcomingSports: [SportEvent] {
        let source = appState.allFavoriteEvents.isEmpty ? appState.sportEvents : appState.allFavoriteEvents
        return Array(source.prefix(10))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                FSportBrandHeader(vpnConnected: vpnMonitor.isConnected) {
                    appState.isMultiViewPresented = true
                }

                // Live Sports Now Shelf (Cross-League)
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Label("Live & Featured Sports", systemImage: "sportscourt.fill")
                            .font(.headline.bold())
                            .foregroundStyle(.white)
                        Spacer()
                        Button {
                            Task { await appState.refreshMySportsAcrossLeagues() }
                        } label: {
                            Image(systemName: "arrow.clockwise")
                                .font(.caption.bold())
                                .foregroundStyle(FjordTheme.iceCyan)
                        }
                    }

                    if liveOrUpcomingSports.isEmpty {
                        HStack(spacing: 12) {
                            Image(systemName: "sportscourt")
                                .font(.title2)
                                .foregroundStyle(FjordTheme.electricBlue)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("No fixtures loaded yet")
                                    .font(.subheadline.bold())
                                    .foregroundStyle(.white)
                                Text("Open the Sports tab to browse leagues and upcoming days.")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                        }
                        .padding()
                        .fjordCard()
                    } else {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
                                ForEach(liveOrUpcomingSports) { event in
                                    CompactMatchCard(
                                        event: event,
                                        matchedChannels: appState.matchedChannels(for: event),
                                        hideScores: appState.hideScores,
                                        isPinned: appState.isEventPinned(event),
                                        hasAlert: appState.scheduledAlertEventIDs.contains(event.id),
                                        showLeagueBadge: true,
                                        onToggleAlert: { Task { await appState.toggleKickoffAlert(for: event) } }
                                    )
                                    .frame(width: 285)
                                    .onTapGesture { selectedEvent = event }
                                }
                            }
                        }
                    }
                }

                // Pinned / Favorite Channels (Fjord Square Logo Tiles)
                VStack(alignment: .leading, spacing: 12) {
                    Text("Pinned Channels")
                        .font(.headline.bold())
                        .foregroundStyle(.white)

                    if appState.favoriteChannels.isEmpty {
                        Text("Star channels in Live TV to pin them here as quick-launch tiles.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .padding()
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .fjordCard()
                    } else {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
                                ForEach(appState.favoriteChannels) { channel in
                                    PinnedChannelTile(
                                        channel: channel,
                                        displayName: appState.displayName(for: channel),
                                        isActive: appState.activeChannel?.id == channel.id
                                    )
                                    .onTapGesture { appState.play(channel) }
                                }
                            }
                        }
                    }
                }

                // Recent Channels Shelf
                if !appState.recentChannels.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Recent Channels")
                            .font(.headline.bold())
                            .foregroundStyle(.white)

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
                                ForEach(appState.recentChannels) { channel in
                                    PinnedChannelTile(
                                        channel: channel,
                                        displayName: appState.displayName(for: channel),
                                        isActive: appState.activeChannel?.id == channel.id
                                    )
                                    .onTapGesture { appState.play(channel) }
                                }
                            }
                        }
                    }
                }
            }
            .padding(.horizontal)
            .padding(.top, 10)
            .padding(.bottom, 120)
        }
        .background(FjordTheme.backgroundGradient.ignoresSafeArea())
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
                            .stroke(isActive ? FjordTheme.electricBlue : FjordTheme.border, lineWidth: isActive ? 2 : 1)
                    )

                AsyncImage(url: channel.logoURL) { image in
                    image.resizable().scaledToFit().padding(14)
                } placeholder: {
                    Image(systemName: "tv.fill")
                        .font(.title2)
                        .foregroundStyle(FjordTheme.electricBlue.opacity(0.7))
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

cat << 'FS_EOF' > "Sources/LiveTVView.swift"
import SwiftUI

struct LiveTVView: View {
    @EnvironmentObject var appState: AppState
    @ObservedObject private var vpnMonitor = VPNMonitor.shared

    @State private var selectedGroup: String = "All"
    @State private var showCategoryDrawer: Bool = false
    @State private var inlineEngine: PlayerEngine = .avplayer
    @State private var inlineReloadToken = UUID()
    @State private var inlinePiPTrigger: UUID? = nil
    @State private var pendingInlinePiP: Bool = false
    @State private var inlineMuted = false
    @State private var visibleLimit: Int = 150

    private var groupChannels: [Channel] {
        let source = appState.filteredChannels
        if selectedGroup == "All" {
            return source
        } else if selectedGroup == "Favorites" {
            return appState.favoriteChannels
        } else {
            return source.filter { $0.group == selectedGroup }
        }
    }

    var body: some View {
        let allInGroup = groupChannels
        let displayedSlice = Array(allInGroup.prefix(visibleLimit))

        ZStack(alignment: .leading) {
            FjordTheme.backgroundGradient.ignoresSafeArea()

            VStack(spacing: 0) {
                // Top Bar with Category Drawer button
                HStack(spacing: 12) {
                    Button {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                            showCategoryDrawer.toggle()
                        }
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "sidebar.left")
                            Text(selectedGroup)
                                .lineLimit(1)
                        }
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(FjordTheme.cardElevated, in: Capsule())
                        .overlay(Capsule().stroke(FjordTheme.electricBlue.opacity(0.5), lineWidth: 1))
                    }
                    .buttonStyle(.plain)

                    Spacer()

                    Text("\(allInGroup.count) ch")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)

                    Button {
                        appState.isMultiViewPresented = true
                    } label: {
                        Image(systemName: "rectangle.split.2x2.fill")
                            .foregroundStyle(FjordTheme.iceCyan)
                            .frame(width: 34, height: 34)
                            .background(FjordTheme.cardElevated, in: Circle())
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal)
                .padding(.vertical, 10)

                // Fjord Inline Pinned Video Player at the Top (with Portrait PiP button)
                if let active = appState.activeChannel, !appState.isPlayerExpanded && !appState.isMultiViewPresented {
                    ZStack(alignment: .bottomLeading) {
                        DualEnginePlayerSurface(
                            channel: active,
                            engine: inlineEngine,
                            aspectMode: appState.defaultAspectMode,
                            isMuted: inlineMuted,
                            reloadToken: inlineReloadToken,
                            pipToggleTrigger: inlinePiPTrigger,
                            showsNativeControls: false,
                            onStatusChange: { msg in
                                if pendingInlinePiP && msg == nil && inlineEngine == .avplayer {
                                    pendingInlinePiP = false
                                    inlinePiPTrigger = UUID()
                                }
                            }
                        )
                        .frame(maxWidth: .infinity)
                        .aspectRatio(16.0 / 9.0, contentMode: .fit)
                        .background(Color.black)

                        HStack(spacing: 8) {
                            Text(appState.displayName(for: active))
                                .font(.caption.bold())
                                .foregroundStyle(.white)
                                .lineLimit(1)
                            Spacer()
                            Button {
                                inlineMuted.toggle()
                            } label: {
                                Image(systemName: inlineMuted ? "speaker.slash.fill" : "speaker.wave.2.fill")
                                    .font(.caption)
                                    .foregroundStyle(.white)
                                    .padding(7)
                                    .background(.ultraThinMaterial, in: Circle())
                            }
                            .buttonStyle(.plain)

                            // Portrait PiP trigger right from inline Live TV
                            Button {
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
                                    .padding(7)
                                    .background(.ultraThinMaterial, in: Circle())
                            }
                            .buttonStyle(.plain)

                            Button {
                                inlineEngine = (inlineEngine == .vlc) ? .avplayer : .vlc
                                inlineReloadToken = UUID()
                            } label: {
                                Text(inlineEngine == .vlc ? "VLC" : "AVP")
                                    .font(.caption2.bold())
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 5)
                                    .background(FjordTheme.electricBlue.opacity(0.85), in: Capsule())
                            }
                            .buttonStyle(.plain)

                            Button {
                                appState.isPlayerExpanded = true
                            } label: {
                                Image(systemName: "arrow.up.left.and.arrow.down.right")
                                    .font(.caption.bold())
                                    .foregroundStyle(.white)
                                    .padding(7)
                                    .background(.ultraThinMaterial, in: Circle())
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(10)
                        .background(
                            LinearGradient(colors: [Color.clear, Color.black.opacity(0.75)], startPoint: .top, endPoint: .bottom)
                        )
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .stroke(FjordTheme.electricBlue, lineWidth: 1.5)
                    )
                    .padding(.horizontal)
                    .padding(.bottom, 8)
                    .onAppear {
                        inlineEngine = appState.resolvedEngine(for: active)
                        PiPRetainer.shared.onRestorePlayerUI = {
                            appState.isPlayerExpanded = true
                        }
                    }
                    .onChange(of: active.id) { _, _ in
                        inlineEngine = appState.resolvedEngine(for: active)
                        inlineReloadToken = UUID()
                    }
                }

                // Channel List (Paged for buttery scrolling on 10k-30k+ channel playlists)
                if appState.filteredChannels.isEmpty {
                    Spacer()
                    ContentUnavailableView(
                        "No Channels Loaded",
                        systemImage: "tv.slash",
                        description: Text("Add an M3U URL or Xtream Codes provider in My Fjord.")
                    )
                    Spacer()
                } else {
                    ScrollView {
                        LazyVStack(spacing: 8) {
                            ForEach(displayedSlice) { channel in
                                let isPlaying = appState.activeChannel?.id == channel.id
                                ChannelRowCard(
                                    channel: channel,
                                    displayName: appState.displayName(for: channel),
                                    qualityBadges: appState.qualityBadges(for: channel),
                                    isPlaying: isPlaying,
                                    isFavorite: appState.favoriteChannelIDs.contains(channel.id),
                                    onToggleFavorite: { appState.toggleFavorite(channel) }
                                )
                                .onTapGesture {
                                    if isPlaying {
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
                                            appState.favoriteChannelIDs.contains(channel.id) ? "Unpin from Home" : "Pin to Home",
                                            systemImage: "star"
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

                            if displayedSlice.count < allInGroup.count {
                                Button {
                                    visibleLimit += 150
                                } label: {
                                    Text("Load More (\(allInGroup.count - displayedSlice.count) remaining)")
                                        .font(.caption.bold())
                                        .foregroundStyle(FjordTheme.iceCyan)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 12)
                                        .fjordCard(cornerRadius: 12)
                                }
                                .buttonStyle(.plain)
                                .onAppear {
                                    visibleLimit += 150
                                }
                            }
                        }
                        .padding(.horizontal)
                        .padding(.bottom, 120)
                    }
                }
            }

            // Fjord Slide-Over Category Drawer with Pin & Hide Swipe Actions
            if showCategoryDrawer {
                Color.black.opacity(0.6)
                    .ignoresSafeArea()
                    .onTapGesture {
                        withAnimation(.easeOut(duration: 0.2)) { showCategoryDrawer = false }
                    }

                CategoryDrawerView(
                    selectedGroup: $selectedGroup,
                    isPresented: $showCategoryDrawer
                )
                .frame(width: 295)
                .transition(.move(edge: .leading))
            }
        }
        .onChange(of: selectedGroup) { _, _ in
            visibleLimit = 150
        }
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
        HStack(spacing: 12) {
            AsyncImage(url: channel.logoURL) { image in
                image.resizable().scaledToFit()
            } placeholder: {
                Image(systemName: "tv")
                    .foregroundStyle(isPlaying ? FjordTheme.iceCyan : Color.secondary)
            }
            .frame(width: 42, height: 42)
            .padding(4)
            .background(FjordTheme.cardElevated, in: RoundedRectangle(cornerRadius: 10, style: .continuous))

            VStack(alignment: .leading, spacing: 3) {
                Text(displayName)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)

                HStack(spacing: 6) {
                    Text(channel.group)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)

                    ForEach(qualityBadges, id: \.self) { badge in
                        Text(badge)
                            .font(.system(size: 9, weight: .bold))
                            .foregroundStyle(FjordTheme.iceCyan)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 2)
                            .background(FjordTheme.electricBlue.opacity(0.2), in: Capsule())
                    }
                }
            }

            Spacer()

            if isPlaying {
                Image(systemName: "waveform")
                    .font(.caption.bold())
                    .foregroundStyle(FjordTheme.iceCyan)
            }

            Button(action: onToggleFavorite) {
                Image(systemName: isFavorite ? "star.fill" : "star")
                    .foregroundStyle(isFavorite ? FjordTheme.iceCyan : Color.secondary)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .fjordCard(highlighted: isPlaying, cornerRadius: 14)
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
                        .foregroundStyle(FjordTheme.iceCyan)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(FjordTheme.cardElevated, in: Capsule())
                }
            }
            .padding()

            List {
                Group {
                    drawerRow(title: "All", count: appState.filteredChannels.count, isPinned: false)
                    drawerRow(title: "Favorites", count: appState.favoriteChannels.count, isPinned: false)
                }
                .listRowBackground(Color.clear)

                ForEach(appState.visibleCategories, id: \.name) { item in
                    drawerRow(title: item.name, count: item.count, isPinned: item.isPinned)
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
                            .tint(FjordTheme.electricBlue)
                        }
                }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
        }
        .background(FjordTheme.canvasDeep.opacity(0.97))
        .overlay(alignment: .trailing) {
            Rectangle().fill(FjordTheme.border).frame(width: 1)
        }
    }

    private func drawerRow(title: String, count: Int, isPinned: Bool) -> some View {
        let active = selectedGroup == title
        return Button {
            selectedGroup = title
            withAnimation(.easeOut(duration: 0.2)) { isPresented = false }
        } label: {
            HStack {
                if isPinned {
                    Image(systemName: "pin.fill")
                        .font(.caption2)
                        .foregroundStyle(FjordTheme.iceCyan)
                }
                Text(title)
                    .font(.subheadline.weight(active ? .bold : .medium))
                    .foregroundStyle(active ? FjordTheme.iceCyan : Color.white)
                    .lineLimit(1)
                Spacer()
                Text("\(count)")
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
        }
    }
}
FS_EOF

cat << 'FS_EOF' > "Sources/SportsHubView.swift"
import SwiftUI

struct SportsHubView: View {
    @EnvironmentObject var appState: AppState
    @ObservedObject private var vpnMonitor = VPNMonitor.shared

    @State private var subTab: SportsSubTab = .mySports
    @State private var selectedCategory: SportCategory = .soccer
    @State private var selectedEvent: SportEvent?

    private var leaguesInCategory: [SportLeague] {
        appState.orderedLeagues(for: selectedCategory)
    }

    private var liveCount: Int {
        appState.allKnownEvents.filter { $0.isLive }.count
    }

    private var displayedEvents: [SportEvent] {
        if subTab == .mySports {
            return appState.allFavoriteEvents
        }
        return appState.sportEvents
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                FSportBrandHeader(vpnConnected: vpnMonitor.isConnected) {
                    appState.isMultiViewPresented = true
                }

                // Header controls (Hide Scores + Refresh)
                HStack {
                    Text("Sports Hub")
                        .font(.title2.bold())
                        .foregroundStyle(.white)
                    Spacer()
                    Button {
                        appState.hideScores.toggle()
                    } label: {
                        Label(appState.hideScores ? "Scores Hidden" : "Hide Scores", systemImage: appState.hideScores ? "eye.slash.fill" : "eye.fill")
                            .font(.caption.bold())
                            .foregroundStyle(appState.hideScores ? FjordTheme.iceCyan : Color.white)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(FjordTheme.cardElevated, in: Capsule())
                    }
                    .buttonStyle(.plain)

                    Button {
                        Task {
                            if subTab == .mySports {
                                await appState.refreshMySportsAcrossLeagues()
                            } else {
                                await appState.refreshSports()
                            }
                            if subTab == .tables {
                                await appState.refreshStandings()
                            }
                        }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                            .font(.caption.bold())
                            .foregroundStyle(FjordTheme.iceCyan)
                            .frame(width: 32, height: 32)
                            .background(FjordTheme.cardElevated, in: Circle())
                    }
                    .buttonStyle(.plain)
                }

                // Nuvio-Style 4 Top Sports Views
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(SportsSubTab.allCases) { tab in
                            let active = subTab == tab
                            Button {
                                subTab = tab
                                if tab == .tables {
                                    Task { await appState.refreshStandings() }
                                } else if tab == .mySports && appState.allFavoriteEvents.isEmpty {
                                    Task { await appState.refreshMySportsAcrossLeagues() }
                                }
                            } label: {
                                HStack(spacing: 5) {
                                    Text(tab.rawValue)
                                    if tab == .mySports && liveCount > 0 {
                                        Text("\(liveCount)")
                                            .font(.caption2.bold())
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 1)
                                            .background(FjordTheme.liveRed, in: Capsule())
                                            .foregroundStyle(.white)
                                    }
                                }
                                .font(.caption.weight(.bold))
                                .padding(.horizontal, 13)
                                .padding(.vertical, 8)
                                .background(active ? FjordTheme.electricBlue : FjordTheme.card, in: Capsule())
                                .overlay(Capsule().stroke(active ? FjordTheme.iceCyan : FjordTheme.border, lineWidth: 1))
                                .foregroundStyle(.white)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                // Day Switcher Strip (Yesterday through +5 days)
                if subTab == .mySports || subTab == .allEvents {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(-1...5, id: \.self) { offset in
                                let active = appState.selectedDayOffset == offset
                                Button {
                                    Task {
                                        if subTab == .mySports {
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
                                        .background(active ? FjordTheme.electricBlue.opacity(0.25) : FjordTheme.card, in: Capsule())
                                        .overlay(Capsule().stroke(active ? FjordTheme.electricBlue : FjordTheme.border, lineWidth: 1))
                                        .foregroundStyle(active ? FjordTheme.iceCyan : Color.secondary)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }

                // Sport Category & League Filter Pills (shown for All Events & Tables)
                if subTab == .allEvents || subTab == .tables {
                    Picker("Category", selection: $selectedCategory) {
                        ForEach(SportCategory.allCases) { category in
                            Text(category.rawValue).tag(category)
                        }
                    }
                    .pickerStyle(.segmented)
                    .onChange(of: selectedCategory) { _, newCategory in
                        if let first = appState.orderedLeagues(for: newCategory).first {
                            Task {
                                await appState.refreshSports(for: first)
                                if subTab == .tables {
                                    await appState.refreshStandings(for: first)
                                }
                            }
                        }
                    }

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(leaguesInCategory) { league in
                                let active = appState.selectedLeague == league
                                Button {
                                    Task {
                                        await appState.refreshSports(for: league)
                                        if subTab == .tables {
                                            await appState.refreshStandings(for: league)
                                        }
                                    }
                                } label: {
                                    HStack(spacing: 4) {
                                        if appState.favoriteLeagues.contains(league) {
                                            Image(systemName: "star.fill")
                                                .font(.system(size: 9))
                                                .foregroundStyle(active ? Color.white : FjordTheme.iceCyan)
                                        }
                                        Text(league.displayName)
                                    }
                                    .font(.caption.weight(.semibold))
                                    .padding(.horizontal, 13)
                                    .padding(.vertical, 7)
                                    .background(active ? FjordTheme.electricBlue : FjordTheme.card, in: Capsule())
                                    .overlay(Capsule().stroke(active ? FjordTheme.iceCyan : FjordTheme.border, lineWidth: 1))
                                    .foregroundStyle(active ? Color.white : Color.primary)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }

                // Main Content Area
                switch subTab {
                case .mySports, .allEvents:
                    eventsSection
                case .tables:
                    standingsSection
                case .networks:
                    networksSection
                }
            }
            .padding(.horizontal)
            .padding(.top, 10)
            .padding(.bottom, 120)
        }
        .background(FjordTheme.backgroundGradient.ignoresSafeArea())
        .sheet(item: $selectedEvent) { event in
            EventChannelsSheet(event: event)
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
                    if subTab == .mySports {
                        await appState.refreshMySportsAcrossLeagues()
                    } else if subTab == .allEvents {
                        await appState.refreshSports()
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var eventsSection: some View {
        let loading = (subTab == .mySports) ? appState.isLoadingMySports : appState.isLoadingSports
        if loading && displayedEvents.isEmpty {
            HStack {
                Spacer()
                ProgressView(subTab == .mySports ? "Loading Your Favorite Leagues..." : "Loading \(appState.selectedLeague.displayName)...")
                    .tint(FjordTheme.iceCyan)
                    .padding(.vertical, 40)
                Spacer()
            }
        } else if displayedEvents.isEmpty {
            ContentUnavailableView(
                subTab == .mySports ? "No Favorite League Fixtures" : "No \(appState.selectedLeague.displayName) Fixtures",
                systemImage: "sportscourt",
                description: Text(subTab == .mySports ? "Switch days, or star more leagues in My Fjord → Favorite & Hidden Leagues." : "Switch days or pick another league above.")
            )
            .padding(.vertical, 40)
        } else {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 300), spacing: 12)], spacing: 12) {
                ForEach(displayedEvents) { event in
                    CompactMatchCard(
                        event: event,
                        matchedChannels: appState.matchedChannels(for: event),
                        hideScores: appState.hideScores,
                        isPinned: appState.isEventPinned(event),
                        hasAlert: appState.scheduledAlertEventIDs.contains(event.id),
                        showLeagueBadge: subTab == .mySports,
                        onToggleAlert: { Task { await appState.toggleKickoffAlert(for: event) } }
                    )
                    .onTapGesture { selectedEvent = event }
                }
            }
        }
    }

    @ViewBuilder
    private var standingsSection: some View {
        if appState.isLoadingStandings {
            HStack {
                Spacer()
                ProgressView("Loading \(appState.selectedLeague.displayName) Table...")
                    .tint(FjordTheme.iceCyan)
                    .padding(.vertical, 40)
                Spacer()
            }
        } else if appState.standingsGroups.isEmpty {
            ContentUnavailableView(
                "No Table Available",
                systemImage: "list.number",
                description: Text("Standings are not published for \(appState.selectedLeague.displayName) right now.")
            )
            .padding(.vertical, 40)
        } else {
            VStack(spacing: 16) {
                ForEach(appState.standingsGroups) { group in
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
        }
    }

    @ViewBuilder
    private var networksSection: some View {
        if appState.leagueNetworks.isEmpty {
            ContentUnavailableView(
                "No Sports Networks Detected",
                systemImage: "antenna.radiowaves.left.and.right",
                description: Text("Load your IPTV playlist in My Fjord to surface ESPN, Sky Sports, TNT Sports, NFL Network, NBA TV, and more.")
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

struct CompactMatchCard: View {
    let event: SportEvent
    let matchedChannels: [Channel]
    let hideScores: Bool
    let isPinned: Bool
    let hasAlert: Bool
    var showLeagueBadge: Bool = false
    let onToggleAlert: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                if showLeagueBadge {
                    Text(event.league.displayName)
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(FjordTheme.iceCyan)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2)
                        .background(FjordTheme.electricBlue.opacity(0.22), in: Capsule())
                }

                if event.isLive {
                    HStack(spacing: 5) {
                        Circle().fill(FjordTheme.liveRed).frame(width: 7, height: 7)
                        Text("LIVE • \(event.statusText)")
                            .font(.caption2.bold())
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(FjordTheme.liveRed.opacity(0.18), in: Capsule())
                    .foregroundStyle(FjordTheme.liveRed)
                } else {
                    Text(event.statusText)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                if isPinned {
                    Image(systemName: "pin.fill")
                        .font(.caption2)
                        .foregroundStyle(FjordTheme.iceCyan)
                }

                Spacer()

                if event.state == .pre {
                    Button(action: onToggleAlert) {
                        Image(systemName: hasAlert ? "bell.fill" : "bell")
                            .font(.caption)
                            .foregroundStyle(hasAlert ? FjordTheme.iceCyan : Color.secondary)
                    }
                    .buttonStyle(.plain)
                }

                HStack(spacing: 4) {
                    Circle()
                        .fill(matchedChannels.isEmpty ? Color.secondary : FjordTheme.matchGreen)
                        .frame(width: 6, height: 6)
                    Text("\(matchedChannels.count) feed\(matchedChannels.count == 1 ? "" : "s")")
                        .font(.caption2.bold())
                        .foregroundStyle(matchedChannels.isEmpty ? Color.secondary : FjordTheme.matchGreen)
                }
            }

            VStack(spacing: 7) {
                teamRow(name: event.awayTeam, logo: event.awayLogo, score: event.awayScore)
                teamRow(name: event.homeTeam, logo: event.homeLogo, score: event.homeScore)
            }

            // Bottom broadcast / matched channel pill
            HStack(spacing: 6) {
                Image(systemName: "tv.fill")
                    .font(.system(size: 10))
                    .foregroundStyle(FjordTheme.iceCyan)
                if let topChannel = matchedChannels.first {
                    Text(ChannelNameCleaner.cleanedName(topChannel.name))
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(FjordTheme.iceCyan)
                        .lineLimit(1)
                } else if !event.broadcastNetworks.isEmpty {
                    Text(event.broadcastNetworks.joined(separator: " • "))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                } else {
                    Text("Tap for Match Center & streams")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(FjordTheme.cardElevated, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
        .padding(14)
        .fjordCard(highlighted: event.isLive, cornerRadius: 16)
    }

    private func teamRow(name: String, logo: URL?, score: String) -> some View {
        HStack(spacing: 10) {
            AsyncImage(url: logo) { image in
                image.resizable().scaledToFit()
            } placeholder: {
                Image(systemName: "shield.fill").foregroundStyle(.secondary)
            }
            .frame(width: 24, height: 24)

            Text(name)
                .font(.subheadline.weight(.bold))
                .foregroundStyle(.white)
                .lineLimit(1)

            Spacer()

            Text(hideScores ? "—" : score)
                .font(.title3.monospacedDigit().bold())
                .foregroundStyle(hideScores ? Color.secondary : Color.white)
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
            Section("Auto-Matched Channels") {
                if matchedChannels.isEmpty {
                    Text("No automatic matches found. Search below to fix & pin a channel manually.")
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

cat << 'FS_EOF' > "Sources/SearchView.swift"
import SwiftUI

struct SearchView: View {
    @EnvironmentObject var appState: AppState
    @State private var query: String = ""
    @State private var matchingChannels: [Channel] = []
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

    var body: some View {
        ZStack(alignment: .bottom) {
            FjordTheme.backgroundGradient.ignoresSafeArea()

            VStack(spacing: 0) {
                HStack {
                    Text("Search")
                        .font(.title2.bold())
                        .foregroundStyle(.white)
                    Spacer()
                }
                .padding(.horizontal)
                .padding(.top, 12)

                if query.trimmingCharacters(in: .whitespaces).isEmpty {
                    Spacer()
                    ContentUnavailableView(
                        "Search Channels & All Leagues",
                        systemImage: "magnifyingglass",
                        description: Text("Type a team, league, or channel name in the thumb bar below.")
                    )
                    Spacer()
                } else if matchingEvents.isEmpty && matchingChannels.isEmpty {
                    Spacer()
                    ContentUnavailableView(
                        "No Results for \"\(query)\"",
                        systemImage: "tv.slash",
                        description: Text("Try a shorter keyword or check your region filters in My Fjord.")
                    )
                    Spacer()
                } else {
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 12) {
                            if !matchingEvents.isEmpty {
                                Text("Sports Fixtures (\(matchingEvents.count))")
                                    .font(.caption.bold())
                                    .foregroundStyle(FjordTheme.iceCyan)
                                ForEach(matchingEvents) { event in
                                    CompactMatchCard(
                                        event: event,
                                        matchedChannels: appState.matchedChannels(for: event),
                                        hideScores: appState.hideScores,
                                        isPinned: appState.isEventPinned(event),
                                        hasAlert: appState.scheduledAlertEventIDs.contains(event.id),
                                        showLeagueBadge: true,
                                        onToggleAlert: { Task { await appState.toggleKickoffAlert(for: event) } }
                                    )
                                    .onTapGesture { selectedEvent = event }
                                }
                            }

                            if !matchingChannels.isEmpty {
                                Text("Live TV Channels (\(matchingChannels.count))")
                                    .font(.caption.bold())
                                    .foregroundStyle(FjordTheme.iceCyan)
                                ForEach(matchingChannels) { channel in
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
                        .padding(.horizontal)
                        .padding(.top, 10)
                        .padding(.bottom, 180)
                    }
                }
            }

            // Fjord Bottom-Anchored Thumb Search Bar
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(FjordTheme.iceCyan)
                TextField("Search channels, teams, leagues...", text: $query)
                    .foregroundStyle(.white)
                    .autocorrectionDisabled()
                if !query.isEmpty {
                    Button {
                        query = ""
                        matchingChannels = []
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 13)
            .background(FjordTheme.cardElevated, in: Capsule())
            .overlay(Capsule().stroke(FjordTheme.electricBlue.opacity(0.65), lineWidth: 1.2))
            .padding(.horizontal)
            .padding(.bottom, 86)
        }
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
FS_EOF

cat << 'FS_EOF' > "Sources/ContentView.swift"
import SwiftUI

enum FjordTab: String, CaseIterable, Identifiable {
    case home = "Home"
    case liveTV = "Live TV"
    case sports = "Sports"
    case search = "Search"
    case myFjord = "My Fjord"

    var id: String { rawValue }
    var icon: String {
        switch self {
        case .home: return "house.fill"
        case .liveTV: return "tv.fill"
        case .sports: return "sportscourt.fill"
        case .search: return "magnifyingglass"
        case .myFjord: return "slider.horizontal.3"
        }
    }
}

struct ContentView: View {
    @EnvironmentObject var appState: AppState
    @State private var selectedTab: FjordTab = .sports

    var body: some View {
        ZStack(alignment: .bottom) {
            Group {
                switch selectedTab {
                case .home:
                    HomeView()
                case .liveTV:
                    LiveTVView()
                case .sports:
                    SportsHubView()
                case .search:
                    SearchView()
                case .myFjord:
                    SettingsView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            VStack(spacing: 10) {
                // Floating Mini-Player Bar (when playing outside Live TV)
                if let channel = appState.activeChannel, selectedTab != .liveTV, !appState.isPlayerExpanded {
                    HStack(spacing: 12) {
                        Image(systemName: "play.tv.fill")
                            .foregroundStyle(FjordTheme.iceCyan)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(appState.displayName(for: channel))
                                .font(.caption.bold())
                                .foregroundStyle(.white)
                                .lineLimit(1)
                            Text(channel.group)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                        Spacer()
                        Button("Watch") {
                            appState.isPlayerExpanded = true
                        }
                        .font(.caption.bold())
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(FjordTheme.electricBlue, in: Capsule())
                        .foregroundStyle(.white)

                        Button {
                            appState.activeChannel = nil
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundStyle(.secondary)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .stroke(FjordTheme.electricBlue.opacity(0.6), lineWidth: 1)
                    )
                    .padding(.horizontal, 16)
                }

                // Fjord Floating Smoked-Glass Capsule Tab Bar (Black & Blue)
                HStack(spacing: 4) {
                    ForEach(FjordTab.allCases) { tab in
                        let active = selectedTab == tab
                        Button {
                            withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) {
                                selectedTab = tab
                            }
                        } label: {
                            VStack(spacing: 3) {
                                Image(systemName: tab.icon)
                                    .font(.system(size: 16, weight: .semibold))
                                Text(tab.rawValue)
                                    .font(.system(size: 10, weight: .bold))
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(
                                active ? FjordTheme.electricBlue.opacity(0.26) : Color.clear,
                                in: Capsule()
                            )
                            .overlay(
                                Capsule().stroke(
                                    active ? FjordTheme.electricBlue.opacity(0.75) : Color.clear,
                                    lineWidth: 1
                                )
                            )
                            .foregroundStyle(active ? FjordTheme.iceCyan : Color.white.opacity(0.65))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 6)
                .background(.ultraThinMaterial, in: Capsule())
                .background(FjordTheme.card.opacity(0.75), in: Capsule())
                .overlay(Capsule().stroke(FjordTheme.border, lineWidth: 1))
                .shadow(color: .black.opacity(0.5), radius: 14, y: 6)
                .padding(.horizontal, 14)
                .padding(.bottom, 6)
            }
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
        .alert("VPN Kill-Switch Active", isPresented: $appState.vpnBlockedAlertVisible) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Stream playback is blocked until a VPN connection is detected. Connect your VPN or disable the kill-switch in My Fjord.")
        }
    }
}
FS_EOF

git add .
git commit -m "F Sport v3: Fix Home crash, background channel indexing, portrait PiP, Match Center & Quad Multi-View"
git push
echo "F Sport v3 pushed! Check the Actions tab on GitHub."
