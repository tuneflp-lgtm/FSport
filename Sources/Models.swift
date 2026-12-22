import Foundation

// MARK: - Playlist & Channels

enum PlaylistSourceType: String, Codable, CaseIterable, Identifiable {
    case m3u = "M3U URL"
    case xtream = "Xtream Codes"
    var id: String { rawValue }
}

struct PlaylistConfig: Codable, Identifiable, Equatable {
    var id: UUID = UUID()
    var name: String
    var type: PlaylistSourceType
    var serverURL: String
    var username: String = ""
    var password: String = ""
    var epgURL: String = ""
}

struct Channel: Identifiable, Hashable, Codable {
    let id: String
    let name: String
    let streamURL: URL
    let logoURL: URL?
    let group: String
    let epgID: String?
    var nowPlaying: String?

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

// MARK: - Sports Hub Models

enum SportCategory: String, CaseIterable, Identifiable {
    case soccer = "Soccer"
    case usSports = "US Sports"
    case combatAndOther = "Other Sports"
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
