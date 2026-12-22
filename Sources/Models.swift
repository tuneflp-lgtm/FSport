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
