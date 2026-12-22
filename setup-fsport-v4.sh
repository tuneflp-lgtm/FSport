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
        CFBundleShortVersionString: "4.0"
        CFBundleVersion: "4"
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
FS_EOF

cat << 'FS_EOF' > "Sources/ChannelMatcher.swift"
import Foundation

struct ChannelMatcher {

    // MARK: - Word-Boundary Tokenization

    static func tokenize(_ text: String) -> Set<String> {
        let parts = text
            .lowercased()
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { !$0.isEmpty }
        return Set(parts)
    }

    private static func containsPhrase(_ haystack: String, tokens: Set<String>, phrase: String) -> Bool {
        let p = phrase.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        guard !p.isEmpty else { return false }
        let words = p.components(separatedBy: CharacterSet.alphanumerics.inverted).filter { !$0.isEmpty }
        guard !words.isEmpty else { return false }
        if words.count == 1 {
            return tokens.contains(words[0])
        }
        // Multi-word phrase: all words must exist in token set AND appear in sequence
        guard words.allSatisfy({ tokens.contains($0) }) else { return false }
        let normalizedPhrase = words.joined(separator: " ")
        let normalizedHaystack = haystack
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { !$0.isEmpty }
            .joined(separator: " ")
        return normalizedHaystack.contains(normalizedPhrase)
    }

    // MARK: - Strict Cross-Sport & Cross-League Veto

    private static let soccerExclusivePhrases: [String] = [
        "champions league", "uefa", "ucl", "europa league", "conference league",
        "premier league", "epl", "la liga", "laliga", "serie a", "bundesliga",
        "ligue 1", "eredivisie", "primeira liga", "fa cup", "carabao", "copa del rey",
        "libertadores", "nwsl", "wsl", "mls", "liga mx", "soccer", "golazo",
        "sky sports premier", "sky sports football", "mutv", "lfctv", "chelsea tv",
        "barca tv", "real madrid tv"
    ]

    private static let basketballExclusivePhrases: [String] = [
        "nba", "wnba", "ncaab", "ncaaw", "basketball", "league pass", "nbatv", "nba tv"
    ]

    private static let americanFootballExclusivePhrases: [String] = [
        "nfl", "ncaaf", "redzone", "sunday ticket", "nfl network", "sky sports nfl"
    ]

    private static let hockeyExclusivePhrases: [String] = [
        "nhl", "hockey", "center ice", "nhl network"
    ]

    private static let baseballExclusivePhrases: [String] = [
        "mlb", "baseball", "extra innings", "mlb network"
    ]

    private static let otherSportsExclusivePhrases: [String] = [
        "ufc", "mma", "boxing", "f1", "formula 1", "f1tv", "sky sports f1",
        "tennis", "atp", "wta", "golf", "pga", "cricket", "rugby", "darts",
        "snooker", "motogp", "nascar", "indycar", "wwe", "aew", "cycling"
    ]

    /// Returns true if the channel explicitly belongs to a DIFFERENT sport or incompatible league.
    private static func isConflictingSportChannel(item: IndexedChannel, for league: SportLeague) -> Bool {
        let hay = item.haystackLower
        let toks = item.tokens

        let hasSoccer = soccerExclusivePhrases.contains { containsPhrase(hay, tokens: toks, phrase: $0) }
        let hasBasketball = basketballExclusivePhrases.contains { containsPhrase(hay, tokens: toks, phrase: $0) }
        let hasFootball = americanFootballExclusivePhrases.contains { containsPhrase(hay, tokens: toks, phrase: $0) }
        let hasHockey = hockeyExclusivePhrases.contains { containsPhrase(hay, tokens: toks, phrase: $0) }
        let hasBaseball = baseballExclusivePhrases.contains { containsPhrase(hay, tokens: toks, phrase: $0) }
        let hasOther = otherSportsExclusivePhrases.contains { containsPhrase(hay, tokens: toks, phrase: $0) }

        // UK/EU "TNT Sports" carries soccer/UFC/rugby — NEVER US TNT (NBA/NHL/MLB)
        let isUKTNTSports = containsPhrase(hay, tokens: toks, phrase: "tnt sports")

        switch league.sportPath {
        case "basketball":
            if hasSoccer || hasFootball || hasHockey || hasBaseball || hasOther || isUKTNTSports {
                return true
            }
            // Don't cross-match WNBA <-> NBA dedicated channels
            if league == .nba && containsPhrase(hay, tokens: toks, phrase: "wnba") && !containsPhrase(hay, tokens: toks, phrase: "nba") {
                return true
            }
            return false

        case "football":
            if hasSoccer || hasBasketball || hasHockey || hasBaseball || hasOther || isUKTNTSports {
                return true
            }
            return false

        case "hockey":
            if hasSoccer || hasBasketball || hasFootball || hasBaseball || hasOther || isUKTNTSports {
                return true
            }
            return false

        case "baseball":
            if hasSoccer || hasBasketball || hasFootball || hasHockey || hasOther || isUKTNTSports {
                return true
            }
            return false

        case "soccer":
            if hasBasketball || hasFootball || hasHockey || hasBaseball || hasOther {
                return true
            }
            // Prevent cross-league soccer collisions (e.g. a dedicated "UCL" channel matching an "MLS" game)
            let conflictingSoccerLeagues: [(SportLeague, [String])] = [
                (.championsLeague, ["champions league", "ucl", "uefa champions"]),
                (.europaLeague, ["europa league", "uel"]),
                (.premierLeague, ["premier league", "epl", "sky sports premier"]),
                (.laLiga, ["la liga", "laliga"]),
                (.serieA, ["serie a"]),
                (.bundesliga, ["bundesliga"]),
                (.ligue1, ["ligue 1"]),
                (.mls, ["mls"]),
                (.nwsl, ["nwsl"]),
                (.ligaMX, ["liga mx"])
            ]
            for (otherLeague, markers) in conflictingSoccerLeagues where otherLeague != league {
                if markers.contains(where: { containsPhrase(hay, tokens: toks, phrase: $0) }) {
                    // Only allow if it also explicitly mentions the target league
                    let matchesTarget = league.dedicatedChannelPhrases.contains { containsPhrase(hay, tokens: toks, phrase: $0) }
                    if !matchesTarget {
                        return true
                    }
                }
            }
            return false

        case "racing":
            if hasSoccer || hasBasketball || hasFootball || hasHockey || hasBaseball { return true }
            if ["ufc", "mma", "tennis", "golf", "cricket", "rugby"].contains(where: { containsPhrase(hay, tokens: toks, phrase: $0) }) { return true }
            return false

        case "mma":
            if hasSoccer || hasBasketball || hasFootball || hasHockey || hasBaseball { return true }
            if ["f1", "formula 1", "tennis", "golf", "cricket", "rugby"].contains(where: { containsPhrase(hay, tokens: toks, phrase: $0) }) { return true }
            return false

        case "tennis":
            if hasSoccer || hasBasketball || hasFootball || hasHockey || hasBaseball { return true }
            if ["ufc", "mma", "f1", "formula 1", "golf", "cricket", "rugby"].contains(where: { containsPhrase(hay, tokens: toks, phrase: $0) }) { return true }
            return false

        case "golf":
            if hasSoccer || hasBasketball || hasFootball || hasHockey || hasBaseball { return true }
            if ["ufc", "mma", "f1", "formula 1", "tennis", "cricket", "rugby"].contains(where: { containsPhrase(hay, tokens: toks, phrase: $0) }) { return true }
            return false

        default:
            return false
        }
    }

    // MARK: - Network Matching (Disambiguates US TNT vs UK TNT Sports, etc.)

    private static func matchesOfficialBroadcastNetwork(
        networkRaw: String,
        item: IndexedChannel,
        league: SportLeague
    ) -> Bool {
        let net = networkRaw.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        guard net.count >= 2 else { return false }
        let hay = item.haystackLower
        let toks = item.tokens

        // Special disambiguation: US "TNT" (NBA/NHL/MLB) must NEVER match UK "TNT Sports"
        if net == "tnt" && league.category == .usSports {
            if containsPhrase(hay, tokens: toks, phrase: "tnt sports") { return false }
            return toks.contains("tnt")
        }

        // Special disambiguation: "ION" must be an exact whole word, NEVER substring of "Champions"
        if net == "ion" || net == "ion television" {
            return toks.contains("ion")
        }

        // Special disambiguation: "USA" / "USA Net" / "USA Network"
        if net == "usa" || net == "usa net" || net == "usa network" {
            return containsPhrase(hay, tokens: toks, phrase: "usa network") ||
                   (toks.contains("usa") && !toks.contains("espn") && !toks.contains("fox") && !toks.contains("cbs") && !toks.contains("nbc") && !toks.contains("tnt") && (toks.contains("network") || toks.contains("net") || item.cleanName.lowercased() == "usa"))
        }

        // Special disambiguation: "Sky Sports"
        if net.contains("sky sports") {
            return containsPhrase(hay, tokens: toks, phrase: net)
        }

        // General exact phrase / token match
        return containsPhrase(hay, tokens: toks, phrase: net)
    }

    // MARK: - Public Matcher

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
        let homeTokens = normalizeTeam(event.homeTeam)
        let awayTokens = normalizeTeam(event.awayTeam)
        let dedicatedPhrases = event.league.dedicatedChannelPhrases

        var scored: [(channel: Channel, score: Int)] = []

        for item in indexed {
            if let excludingID, item.channel.id == excludingID { continue }

            let hay = item.haystackLower
            let toks = item.tokens

            let matchesHome = !homeTokens.isEmpty && homeTokens.allSatisfy { toks.contains($0) }
            let matchesAway = !awayTokens.isEmpty && awayTokens.allSatisfy { toks.contains($0) }

            // Hard Veto: reject any channel explicitly belonging to another sport/league
            // unless BOTH team names literally appear in this channel's title/EPG
            if !(matchesHome && matchesAway) && isConflictingSportChannel(item: item, for: event.league) {
                continue
            }

            var coreScore = 0

            // 1. Direct team name match (highest confidence)
            if matchesHome { coreScore += 60 }
            if matchesAway { coreScore += 60 }

            // 2. Official ESPN broadcast network match (exact word/phrase boundary)
            for net in event.broadcastNetworks {
                if matchesOfficialBroadcastNetwork(networkRaw: net, item: item, league: event.league) {
                    coreScore += 35
                    break
                }
            }

            // 3. Dedicated league channel match (e.g., NBA League Pass, NFL RedZone, Sky Sports Premier League)
            if dedicatedPhrases.contains(where: { containsPhrase(hay, tokens: toks, phrase: $0) }) {
                coreScore += 30
            }

            // High-confidence gate: ONLY channels with a verified team, official network, or dedicated league match pass
            guard coreScore >= 30 else { continue }

            var finalScore = coreScore
            if !preferredRegions.isEmpty && !item.regions.isDisjoint(with: preferredRegions) {
                finalScore += 16
            }
            if prioritizeQuality {
                finalScore += item.qualityScore
            }
            scored.append((item.channel, finalScore))
        }

        return scored
            .sorted { $0.score > $1.score }
            .prefix(12)
            .map { $0.channel }
    }

    static func detectLeagueNetworks(from indexed: [IndexedChannel], prioritizeQuality: Bool = true) -> [Channel] {
        let networkPhrases = [
            "nfl network", "nfl redzone", "nba tv", "nbatv", "nhl network", "mlb network",
            "espn", "sky sports", "tnt sports", "cbs sports", "fox sports", "fs1", "fs2",
            "nbc sports", "usa network", "bein sports", "dazn", "nwsl",
            "tennis channel", "golf channel", "ufc", "formula 1", "sky sports f1",
            "premier sports", "tsn", "sportsnet"
        ]
        let matched = indexed.filter { item in
            networkPhrases.contains { containsPhrase(item.haystackLower, tokens: item.tokens, phrase: $0) }
        }
        if prioritizeQuality {
            return Array(matched.sorted { $0.qualityScore > $1.qualityScore }.prefix(60).map { $0.channel })
        }
        return Array(matched.prefix(60).map { $0.channel })
    }

    private static func normalizeTeam(_ text: String) -> [String] {
        let stopWords: Set<String> = [
            "fc", "sc", "cf", "ac", "as", "rc", "cd", "ud", "sd", "fk", "sk",
            "united", "city", "town", "athletic", "club", "sporting", "real",
            "the", "of", "and", "de", "la", "el", "los", "las", "san", "st", "new"
        ]
        return text
            .lowercased()
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { $0.count >= 3 && !stopWords.contains($0) }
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

cat << 'FS_EOF' > "Sources/SportsHubView.swift"
import SwiftUI

struct SportsHubView: View {
    @EnvironmentObject var appState: AppState
    @ObservedObject private var vpnMonitor = VPNMonitor.shared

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

                        Circle()
                            .fill(vpnMonitor.isConnected ? FjordTheme.matchGreen : FjordTheme.amber)
                            .frame(width: 7, height: 7)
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
            HStack {
                Spacer()
                ProgressView("Loading Followed Leagues...")
                    .tint(FjordTheme.iceCyan)
                    .padding(.vertical, 44)
                Spacer()
            }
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
                HStack {
                    Spacer()
                    ProgressView("Loading \(appState.selectedLeague.displayName)...")
                        .tint(FjordTheme.iceCyan)
                        .padding(.vertical, 40)
                    Spacer()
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
                description: Text("No games found for your pinned teams (\(appState.pinnedTeams.sorted().joined(separator: ", "))) on \(dayLabel(for: appState.selectedDayOffset)). Add teams in My Fjord.")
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

git add .
git commit -m "F Sport v4: Nuvio Sports Hub display + strict sport-aware channel matching"
git push
echo "F Sport v4 pushed to FSport! Check the Actions tab on GitHub."
