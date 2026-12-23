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
    var playlistID: String?

    init(
        id: String,
        name: String,
        streamURL: URL,
        logoURL: URL?,
        group: String,
        epgID: String?,
        nowPlaying: String?,
        userAgent: String? = nil,
        playlistID: String? = nil
    ) {
        self.id = id
        self.name = name
        self.streamURL = streamURL
        self.logoURL = logoURL
        self.group = group
        self.epgID = epgID
        self.nowPlaying = nowPlaying
        self.userAgent = userAgent
        self.playlistID = playlistID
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
    case deep45 = 45
    case deep60 = 60

    var id: Int { rawValue }
    var label: String {
        switch self {
        case .auto: return "Auto (0s)"
        case .fast: return "Fast Start (3s)"
        case .balanced: return "Balanced (10s)"
        case .antiFreeze: return "Anti-Freeze (20s)"
        case .max: return "Max (30s)"
        case .deep45: return "Deep Cushion (45s)"
        case .deep60: return "Ultra Cushion (60s)"
        }
    }

    var vlcMilliseconds: Int {
        switch self {
        case .auto: return 1500
        case .fast: return 3000
        case .balanced: return 10000
        case .antiFreeze: return 20000
        case .max: return 30000
        case .deep45: return 45000
        case .deep60: return 60000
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
    var version: Int = 7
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
    var bufferPreset: BufferPreset
    var minimizeStalling: Bool
    var bufferWhilePaused: Bool
    var autoReconnectSeconds: Int
    var defaultAspectMode: VideoAspectMode
    var keepScreenAwake: Bool
    var externalPlayer: ExternalPlayerApp
    var qualityPriorityEnabled: Bool
    var scoreRefreshInterval: ScoreRefreshInterval
    var playlistRefreshInterval: PlaylistRefreshInterval
    var defaultSportCategory: String
    var favoriteLeagues: [SportLeague]
    var hiddenLeagues: [SportLeague]
    var appTheme: AppTheme?
    var cardGradientStyle: CardGradientStyle?
    var useLocalCastRelay: Bool?
    var excludedTitles: [String]?
    var manualNetworkOverrides: [String: String]?
    var streamQualityCap: StreamQualityCap?
    var maxCacheSizeMB: Int?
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
    let homeFullName: String
    let awayFullName: String
    let homeAbbrev: String
    let awayAbbrev: String
    let homeColorHex: String?
    let awayColorHex: String?
    let homeAltColorHex: String?
    let awayAltColorHex: String?
    let homeScore: String
    let awayScore: String
    let homeRecord: String
    let awayRecord: String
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
    let winPct: String
    let gamesBehind: String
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


// MARK: - Tiered Event-to-Stream Match Metadata

enum MatchReason: String, Hashable {
    case pinned = "Pinned"
    case directMatchup = "Direct Match"
    case teamEvent = "Team Feed"
    case officialNetwork = "Official TV"
    case leagueBroadcaster = "League Feed"
}

struct MatchedChannel: Identifiable, Hashable {
    var id: String { channel.id }
    let channel: Channel
    let reason: MatchReason
    let score: Int
}

// MARK: - Multi-Category Search & Discover Dropdown Filters

enum DiscoverGenre: String, CaseIterable, Identifiable, Hashable {
    case all = "All Categories"
    case sports = "Sports"
    case movies = "Movies"
    case entertainment = "Entertainment"
    case news = "News"
    case kids = "Kids & Family"
    case documentary = "Documentary"
    case music = "Music"
    case twentyFourSeven = "24/7"

    var id: String { rawValue }

    var keywords: [String] {
        switch self {
        case .all: return []
        case .sports: return ["sport", "espn", "sky sport", "tnt sport", "bein", "dazn", "nfl", "nba", "nhl", "mlb", "epl", "ucl", "ppv", "ufc", "f1", "soccer", "football", "tennis", "golf", "nwsl", "fox sport", "cbs sport"]
        case .movies: return ["movie", "cinema", "film", "hbo", "showtime", "starz", "cinemax", "amc", "tcm", "box office", "sky cinema", "action", "thriller", "comedy"]
        case .entertainment: return ["entertainment", "drama", "comedy", "usa", "tbs", "tnt", "fx", "syfy", "bravo", "tlc", "mtv", "itv", "bbc", "abc", "nbc", "cbs", "fox", "cw"]
        case .news: return ["news", "cnn", "msnbc", "fox news", "bbc news", "sky news", "cnbc", "bloomberg", "al jazeera", "euronews", "weather"]
        case .kids: return ["kids", "disney", "nickelodeon", "nick", "cartoon", "boomerang", "pbs kids", "family", "junior", "cbeebies", "baby"]
        case .documentary: return ["doc", "discovery", "national geographic", "nat geo", "history", "animal planet", "science", "nature", "travel", "smithsonian"]
        case .music: return ["music", "mtv", "vh1", "vevo", "concert", "radio", "hits", "club"]
        case .twentyFourSeven: return ["24/7", "24x7", "marathon"]
        }
    }
}

enum DiscoverQualityFilter: String, CaseIterable, Identifiable, Hashable {
    case all = "All Quality"
    case uhd4k = "4K / UHD"
    case fhd60 = "FHD / 60FPS"
    case savedOnly = "Saved Only"
    var id: String { rawValue }
}


// MARK: - Official League Logo URLs (ESPN Official CDN — Fast Cached PNGs)

extension SportLeague {
    var officialLogoURL: URL? {
        let path: String
        switch self {
        case .premierLeague: path = "https://a.espncdn.com/i/leaguelogos/soccer/500/23.png"
        case .laLiga: path = "https://a.espncdn.com/i/leaguelogos/soccer/500/15.png"
        case .serieA: path = "https://a.espncdn.com/i/leaguelogos/soccer/500/12.png"
        case .bundesliga: path = "https://a.espncdn.com/i/leaguelogos/soccer/500/10.png"
        case .ligue1: path = "https://a.espncdn.com/i/leaguelogos/soccer/500/9.png"
        case .mls: path = "https://a.espncdn.com/i/leaguelogos/soccer/500/19.png"
        case .nwsl: path = "https://a.espncdn.com/i/leaguelogos/soccer/500/2323.png"
        case .wsl: path = "https://a.espncdn.com/i/leaguelogos/soccer/500/2315.png"
        case .ligaMX: path = "https://a.espncdn.com/i/leaguelogos/soccer/500/22.png"
        case .eredivisie: path = "https://a.espncdn.com/i/leaguelogos/soccer/500/11.png"
        case .primeiraLiga: path = "https://a.espncdn.com/i/leaguelogos/soccer/500/14.png"
        case .championship: path = "https://a.espncdn.com/i/leaguelogos/soccer/500/24.png"
        case .championsLeague: path = "https://a.espncdn.com/i/leaguelogos/soccer/500/2.png"
        case .europaLeague: path = "https://a.espncdn.com/i/leaguelogos/soccer/500/2310.png"
        case .conferenceLeague: path = "https://a.espncdn.com/i/leaguelogos/soccer/500/20296.png"
        case .womensChampionsLeague: path = "https://a.espncdn.com/i/leaguelogos/soccer/500/2313.png"
        case .faCup: path = "https://a.espncdn.com/i/leaguelogos/soccer/500/40.png"
        case .carabaoCup: path = "https://a.espncdn.com/i/leaguelogos/soccer/500/41.png"
        case .copaDelRey: path = "https://a.espncdn.com/i/leaguelogos/soccer/500/80.png"
        case .worldCup: path = "https://a.espncdn.com/i/leaguelogos/soccer/500/4.png"
        case .womensWorldCup: path = "https://a.espncdn.com/i/leaguelogos/soccer/500/2306.png"
        case .euros: path = "https://a.espncdn.com/i/leaguelogos/soccer/500/74.png"
        case .copaAmerica: path = "https://a.espncdn.com/i/leaguelogos/soccer/500/83.png"
        case .concacafGoldCup: path = "https://a.espncdn.com/i/leaguelogos/soccer/500/79.png"
        case .concacafChampionsCup: path = "https://a.espncdn.com/i/leaguelogos/soccer/500/42.png"
        case .copaLibertadores: path = "https://a.espncdn.com/i/leaguelogos/soccer/500/13.png"
        case .nfl: path = "https://a.espncdn.com/i/teamlogos/leagues/500/nfl.png"
        case .collegeFootball: path = "https://a.espncdn.com/i/teamlogos/ncaa/500/ncaa.png"
        case .nba: path = "https://a.espncdn.com/i/teamlogos/leagues/500/nba.png"
        case .wnba: path = "https://a.espncdn.com/i/teamlogos/leagues/500/wnba.png"
        case .mensCollegeBasketball: path = "https://a.espncdn.com/i/teamlogos/ncaa/500/ncaa.png"
        case .womensCollegeBasketball: path = "https://a.espncdn.com/i/teamlogos/ncaa/500/ncaa.png"
        case .nhl: path = "https://a.espncdn.com/i/teamlogos/leagues/500/nhl.png"
        case .mlb: path = "https://a.espncdn.com/i/teamlogos/leagues/500/mlb.png"
        case .f1: path = "https://a.espncdn.com/i/teamlogos/leagues/500/f1.png"
        case .ufc: path = "https://a.espncdn.com/i/teamlogos/leagues/500/ufc.png"
        case .atp: path = "https://a.espncdn.com/i/teamlogos/leagues/500/atp.png"
        case .wta: path = "https://a.espncdn.com/i/teamlogos/leagues/500/wta.png"
        case .pga: path = "https://a.espncdn.com/i/teamlogos/leagues/500/pga.png"
        }
        return URL(string: path)
    }

    var sportDisplayLabel: String {
        switch sportPath {
        case "soccer": return "Football"
        case "football": return "American Football"
        case "basketball": return "Basketball"
        case "hockey": return "Hockey"
        case "baseball": return "Baseball"
        case "racing": return "Motorsport"
        case "mma": return "Combat Sports"
        case "tennis": return "Tennis"
        case "golf": return "Golf"
        default: return "Sports"
        }
    }
}

// MARK: - Nuvio All Events Sport Icon Filter Pills

enum AllEventsSportFilter: String, CaseIterable, Identifiable {
    case all = "All"
    case football = "American Football"
    case basketball = "Basketball"
    case hockey = "Hockey"
    case soccer = "Soccer"
    case baseball = "Baseball"
    case other = "More Sports"

    var id: String { rawValue }

    var emoji: String? {
        switch self {
        case .all: return nil
        case .football: return "🏈"
        case .basketball: return "🏀"
        case .hockey: return "🏒"
        case .soccer: return "⚽"
        case .baseball: return "⚾"
        case .other: return "🏁"
        }
    }

    func matches(league: SportLeague) -> Bool {
        switch self {
        case .all: return true
        case .football: return league.sportPath == "football"
        case .basketball: return league.sportPath == "basketball"
        case .hockey: return league.sportPath == "hockey"
        case .soccer: return league.sportPath == "soccer"
        case .baseball: return league.sportPath == "baseball"
        case .other: return ["racing", "mma", "tennis", "golf"].contains(league.sportPath)
        }
    }
}

// MARK: - ESPN Team Picker Model (for "Pick your teams" in Following tab)

struct ESPNTeamInfo: Identifiable, Hashable {
    let id: String
    let name: String
    let shortName: String
    let league: SportLeague
    let logoURL: URL?
    let colorHex: String?
}

// MARK: - Nuvio Grouped Sports Networks Catalog (Football, Basketball, Baseball, Hockey, Soccer, etc.)

struct SportsNetworkDefinition: Identifiable, Hashable {
    let id: String
    let sportGroup: String
    let name: String
    let monogram: String
    let badgeHex: String
    let officialLogoURL: URL?
    let matchPhrases: [String]

    static let catalog: [SportsNetworkDefinition] = [
        // Football
        SportsNetworkDefinition(
            id: "nfl-network", sportGroup: "Football", name: "NFL Network", monogram: "NFL", badgeHex: "013369",
            officialLogoURL: URL(string: "https://a.espncdn.com/i/teamlogos/leagues/500/nfl.png"),
            matchPhrases: ["nfl network", "nfl net"]
        ),
        SportsNetworkDefinition(
            id: "nfl-redzone", sportGroup: "Football", name: "NFL RedZone", monogram: "RZ", badgeHex: "C8102E",
            officialLogoURL: URL(string: "https://a.espncdn.com/i/teamlogos/leagues/500/nfl.png"),
            matchPhrases: ["redzone", "red zone"]
        ),
        // Basketball
        SportsNetworkDefinition(
            id: "nba-tv", sportGroup: "Basketball", name: "NBA TV", monogram: "NBA", badgeHex: "1D428A",
            officialLogoURL: URL(string: "https://a.espncdn.com/i/teamlogos/leagues/500/nba.png"),
            matchPhrases: ["nba tv", "nbatv"]
        ),
        SportsNetworkDefinition(
            id: "nba-tv-ca", sportGroup: "Basketball", name: "NBA TV Canada", monogram: "NBA", badgeHex: "5A32A3",
            officialLogoURL: URL(string: "https://a.espncdn.com/i/teamlogos/leagues/500/nba.png"),
            matchPhrases: ["nba tv canada", "nbatv canada", "nba tv ca"]
        ),
        // Baseball
        SportsNetworkDefinition(
            id: "mlb-network", sportGroup: "Baseball", name: "MLB Network", monogram: "MLB", badgeHex: "041E42",
            officialLogoURL: URL(string: "https://a.espncdn.com/i/teamlogos/leagues/500/mlb.png"),
            matchPhrases: ["mlb network", "mlb net"]
        ),
        SportsNetworkDefinition(
            id: "mlb-strike-zone", sportGroup: "Baseball", name: "MLB Strike Zone", monogram: "SZ", badgeHex: "1C3F6E",
            officialLogoURL: URL(string: "https://a.espncdn.com/i/teamlogos/leagues/500/mlb.png"),
            matchPhrases: ["strike zone", "strikezone"]
        ),
        // Hockey
        SportsNetworkDefinition(
            id: "nhl-network", sportGroup: "Hockey", name: "NHL Network", monogram: "NHL", badgeHex: "22252A",
            officialLogoURL: URL(string: "https://a.espncdn.com/i/teamlogos/leagues/500/nhl.png"),
            matchPhrases: ["nhl network", "nhl net"]
        ),
        // Soccer
        SportsNetworkDefinition(
            id: "sky-sports-pl", sportGroup: "Soccer", name: "Sky Sports Premier League", monogram: "SKY", badgeHex: "38003C",
            officialLogoURL: URL(string: "https://a.espncdn.com/i/leaguelogos/soccer/500/23.png"),
            matchPhrases: ["sky sports premier", "sky sports pl", "sky sports main event"]
        ),
        SportsNetworkDefinition(
            id: "tnt-sports", sportGroup: "Soccer", name: "TNT Sports", monogram: "TNT", badgeHex: "1F2958",
            officialLogoURL: URL(string: "https://a.espncdn.com/i/leaguelogos/soccer/500/2.png"),
            matchPhrases: ["tnt sports 1", "tnt sports 2", "tnt sports 3", "tnt sports"]
        ),
        SportsNetworkDefinition(
            id: "bein-sports", sportGroup: "Soccer", name: "beIN SPORTS", monogram: "beIN", badgeHex: "5C2D91",
            officialLogoURL: nil,
            matchPhrases: ["bein sports", "bein sport"]
        ),
        SportsNetworkDefinition(
            id: "cbs-golazo", sportGroup: "Soccer", name: "CBS Sports Golazo", monogram: "CBS", badgeHex: "0E4C92",
            officialLogoURL: nil,
            matchPhrases: ["golazo", "cbs sports"]
        ),
        // Motorsport & Combat
        SportsNetworkDefinition(
            id: "sky-sports-f1", sportGroup: "Motorsport & Combat", name: "Sky Sports F1", monogram: "F1", badgeHex: "E10600",
            officialLogoURL: URL(string: "https://a.espncdn.com/i/teamlogos/leagues/500/f1.png"),
            matchPhrases: ["sky sports f1", "f1 tv", "f1tv", "formula 1"]
        ),
        SportsNetworkDefinition(
            id: "ufc-fight-pass", sportGroup: "Motorsport & Combat", name: "UFC Fight Pass", monogram: "UFC", badgeHex: "D20A0A",
            officialLogoURL: URL(string: "https://a.espncdn.com/i/teamlogos/leagues/500/ufc.png"),
            matchPhrases: ["ufc", "fight pass"]
        ),
        // Major Sports Channels
        SportsNetworkDefinition(
            id: "espn", sportGroup: "Major Networks", name: "ESPN", monogram: "ESPN", badgeHex: "CC0000",
            officialLogoURL: nil,
            matchPhrases: ["espn"]
        ),
        SportsNetworkDefinition(
            id: "fox-sports", sportGroup: "Major Networks", name: "Fox Sports / FS1", monogram: "FS1", badgeHex: "003580",
            officialLogoURL: nil,
            matchPhrases: ["fs1", "fs2", "fox sports"]
        )
    ]

    static var groupedCatalog: [(sport: String, networks: [SportsNetworkDefinition])] {
        let order = ["Football", "Basketball", "Baseball", "Hockey", "Soccer", "Motorsport & Combat", "Major Networks"]
        return order.compactMap { sport in
            let items = catalog.filter { $0.sportGroup == sport }
            return items.isEmpty ? nil : (sport: sport, networks: items)
        }
    }
}


// MARK: - v10 Adaptive Quality Cap & On-Device Cache Budget

enum StreamQualityCap: String, Codable, CaseIterable, Identifiable {
    case max = "Max (4K/UHD)"
    case fhd1080 = "1080p Smooth"
    case saver720 = "720p Data Saver"

    var id: String { rawValue }

    var maxResolution: CGSize {
        switch self {
        case .max: return .zero
        case .fhd1080: return CGSize(width: 1920, height: 1080)
        case .saver720: return CGSize(width: 1280, height: 720)
        }
    }

    var peakBitRate: Double {
        switch self {
        case .max: return 0
        case .fhd1080: return 6_500_000
        case .saver720: return 3_200_000
        }
    }
}
