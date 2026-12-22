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
        guard words.allSatisfy({ tokens.contains($0) }) else { return false }
        let normalizedPhrase = words.joined(separator: " ")
        let normalizedHaystack = haystack
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { !$0.isEmpty }
            .joined(separator: " ")
        return normalizedHaystack.contains(normalizedPhrase)
    }

    // MARK: - Non-Match Noise Filter (Blocks News, Replays, Classic, 24/7, Radio, Betting)

    private static let noiseMarkers: [String] = [
        "sky sports news", "espn news", "espnews", "sports news", "news",
        "replay", "replays", "classic", "classics", "24/7", "24x7",
        "radio", "betting", "odds", "highlights", "documentary", "talksport"
    ]

    private static func isNonMatchNoise(item: IndexedChannel) -> Bool {
        let hay = item.haystackLower
        let toks = item.tokens
        return noiseMarkers.contains { containsPhrase(hay, tokens: toks, phrase: $0) }
    }

    // MARK: - Common IPTV Team Aliases

    private static let teamAliases: [String: [String]] = [
        "manchester united": ["man utd", "man united", "mufc"],
        "man united": ["man utd", "manchester united", "mufc"],
        "manchester city": ["man city", "mcfc"],
        "man city": ["manchester city", "mcfc"],
        "tottenham hotspur": ["spurs", "tottenham"],
        "tottenham": ["spurs", "tottenham hotspur"],
        "wolverhampton wanderers": ["wolves", "wolverhampton"],
        "wolves": ["wolverhampton"],
        "nottingham forest": ["forest", "nottm forest"],
        "newcastle united": ["newcastle", "nufc"],
        "aston villa": ["villa"],
        "crystal palace": ["palace"],
        "west ham united": ["west ham"],
        "brighton": ["brighton", "albion"],
        "barcelona": ["barca", "fcb"],
        "real madrid": ["madrid", "rmcf"],
        "atletico madrid": ["atleti", "atletico"],
        "inter milan": ["inter", "internazionale"],
        "ac milan": ["milan"],
        "juventus": ["juve"],
        "paris saint germain": ["psg", "paris"],
        "bayern munich": ["bayern"],
        "borussia dortmund": ["dortmund", "bvb"],
        "los angeles lakers": ["lakers", "lal"],
        "boston celtics": ["celtics", "bos"],
        "golden state warriors": ["warriors", "gsw"],
        "new york knicks": ["knicks", "nyk"],
        "oklahoma city thunder": ["thunder", "okc"],
        "philadelphia 76ers": ["sixers", "76ers", "phi"],
        "milwaukee bucks": ["bucks", "mil"],
        "phoenix suns": ["suns", "phx"],
        "dallas mavericks": ["mavs", "mavericks", "dal"],
        "denver nuggets": ["nuggets", "den"],
        "minnesota timberwolves": ["timberwolves", "wolves", "min"],
        "miami heat": ["heat", "mia"],
        "kansas city chiefs": ["chiefs", "kc"],
        "san francisco 49ers": ["49ers", "niners", "sf"],
        "baltimore ravens": ["ravens", "bal"],
        "buffalo bills": ["bills", "buf"],
        "detroit lions": ["lions", "det"],
        "green bay packers": ["packers", "gb"],
        "los angeles rams": ["rams", "lar"],
        "los angeles chargers": ["chargers", "lac"],
        "dallas cowboys": ["cowboys", "dal"],
        "philadelphia eagles": ["eagles", "phi"]
    ]

    private static func candidatePhrasesForTeam(short: String, full: String, abbrev: String) -> [String] {
        var phrases: [String] = []
        let s = short.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        let f = full.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        let a = abbrev.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)

        if !s.isEmpty { phrases.append(s) }
        if !f.isEmpty && f != s { phrases.append(f) }

        // Distinct non-stopword team nickname tokens
        let stopWords: Set<String> = [
            "fc", "sc", "cf", "ac", "as", "rc", "cd", "ud", "sd", "fk", "sk",
            "united", "city", "town", "athletic", "club", "sporting", "real",
            "the", "of", "and", "de", "la", "el", "los", "las", "san", "st", "new",
            "inter", "north", "south", "east", "west"
        ]
        for raw in [s, f] {
            let toks = raw.components(separatedBy: CharacterSet.alphanumerics.inverted)
                .filter { $0.count >= 4 && !stopWords.contains($0) }
            phrases.append(contentsOf: toks)
        }

        // IPTV Aliases
        if let extra = teamAliases[f] { phrases.append(contentsOf: extra) }
        if let extra = teamAliases[s] { phrases.append(contentsOf: extra) }

        // 3+ char abbreviation (only safe for team matching when paired with another signal or vs/@)
        if a.count >= 3 { phrases.append(a) }

        var seen = Set<String>()
        return phrases.filter { seen.insert($0).inserted }
    }

    private static func matchesTeam(item: IndexedChannel, phrases: [String]) -> Bool {
        let hay = item.haystackLower
        let toks = item.tokens
        return phrases.contains { containsPhrase(hay, tokens: toks, phrase: $0) }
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

    private static func isConflictingSportChannel(item: IndexedChannel, for league: SportLeague) -> Bool {
        let hay = item.haystackLower
        let toks = item.tokens

        let hasSoccer = soccerExclusivePhrases.contains { containsPhrase(hay, tokens: toks, phrase: $0) }
        let hasBasketball = basketballExclusivePhrases.contains { containsPhrase(hay, tokens: toks, phrase: $0) }
        let hasFootball = americanFootballExclusivePhrases.contains { containsPhrase(hay, tokens: toks, phrase: $0) }
        let hasHockey = hockeyExclusivePhrases.contains { containsPhrase(hay, tokens: toks, phrase: $0) }
        let hasBaseball = baseballExclusivePhrases.contains { containsPhrase(hay, tokens: toks, phrase: $0) }
        let hasOther = otherSportsExclusivePhrases.contains { containsPhrase(hay, tokens: toks, phrase: $0) }
        let isUKTNTSports = containsPhrase(hay, tokens: toks, phrase: "tnt sports")

        switch league.sportPath {
        case "basketball":
            if hasSoccer || hasFootball || hasHockey || hasBaseball || hasOther || isUKTNTSports { return true }
            if league == .nba && containsPhrase(hay, tokens: toks, phrase: "wnba") && !containsPhrase(hay, tokens: toks, phrase: "nba") { return true }
            return false
        case "football":
            return hasSoccer || hasBasketball || hasHockey || hasBaseball || hasOther || isUKTNTSports
        case "hockey":
            return hasSoccer || hasBasketball || hasFootball || hasBaseball || hasOther || isUKTNTSports
        case "baseball":
            return hasSoccer || hasBasketball || hasFootball || hasHockey || hasOther || isUKTNTSports
        case "soccer":
            if hasBasketball || hasFootball || hasHockey || hasBaseball || hasOther { return true }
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
                    let matchesTarget = league.dedicatedChannelPhrases.contains { containsPhrase(hay, tokens: toks, phrase: $0) }
                    if !matchesTarget { return true }
                }
            }
            return false
        case "racing":
            return hasSoccer || hasBasketball || hasFootball || hasHockey || hasBaseball ||
                   ["ufc", "mma", "tennis", "golf", "cricket", "rugby"].contains { containsPhrase(hay, tokens: toks, phrase: $0) }
        case "mma":
            return hasSoccer || hasBasketball || hasFootball || hasHockey || hasBaseball ||
                   ["f1", "formula 1", "tennis", "golf", "cricket", "rugby"].contains { containsPhrase(hay, tokens: toks, phrase: $0) }
        case "tennis":
            return hasSoccer || hasBasketball || hasFootball || hasHockey || hasBaseball ||
                   ["ufc", "mma", "f1", "formula 1", "golf", "cricket", "rugby"].contains { containsPhrase(hay, tokens: toks, phrase: $0) }
        case "golf":
            return hasSoccer || hasBasketball || hasFootball || hasHockey || hasBaseball ||
                   ["ufc", "mma", "f1", "formula 1", "tennis", "cricket", "rugby"].contains { containsPhrase(hay, tokens: toks, phrase: $0) }
        default:
            return false
        }
    }

    // MARK: - Official Broadcast Network & Regional Broadcaster Matching

    private static func matchesOfficialBroadcastNetwork(
        networkRaw: String,
        item: IndexedChannel,
        league: SportLeague
    ) -> Bool {
        let net = networkRaw.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        guard net.count >= 2 else { return false }
        let hay = item.haystackLower
        let toks = item.tokens

        if net == "tnt" && league.category == .usSports {
            if containsPhrase(hay, tokens: toks, phrase: "tnt sports") { return false }
            return toks.contains("tnt")
        }
        if net == "ion" || net == "ion television" {
            return toks.contains("ion")
        }
        if net == "usa" || net == "usa net" || net == "usa network" {
            return containsPhrase(hay, tokens: toks, phrase: "usa network") ||
                   (toks.contains("usa") && !toks.contains("espn") && !toks.contains("fox") && !toks.contains("cbs") && !toks.contains("nbc") && !toks.contains("tnt") && (toks.contains("network") || toks.contains("net") || item.cleanName.lowercased() == "usa"))
        }
        if net.contains("sky sports") {
            return containsPhrase(hay, tokens: toks, phrase: net)
        }
        return containsPhrase(hay, tokens: toks, phrase: net)
    }

    private static func regionalBroadcasterPhrases(for league: SportLeague, preferredRegions: Set<RegionFilter>) -> [String] {
        var out = league.dedicatedChannelPhrases
        let wantsUK = preferredRegions.isEmpty || preferredRegions.contains(.uk)
        let wantsES = preferredRegions.isEmpty || preferredRegions.contains(.es)
        let wantsCA = preferredRegions.isEmpty || preferredRegions.contains(.ca)

        switch league {
        case .premierLeague:
            if wantsUK { out += ["sky sports main event", "tnt sports 1", "tnt sports 2"] }
            if wantsCA { out += ["fubo"] }
            if wantsES { out += ["dazn espana", "dazn 1"] }
        case .championsLeague, .europaLeague, .conferenceLeague:
            if wantsUK { out += ["tnt sports 1", "tnt sports 2", "tnt sports 3", "tnt sports 4"] }
            if wantsES { out += ["movistar liga de campeones", "m+ liga de campeones"] }
            if wantsCA { out += ["dazn"] }
        case .laLiga:
            if wantsES { out += ["movistar laliga", "m+ laliga", "dazn laliga"] }
            if wantsUK { out += ["premier sports 1", "premier sports 2"] }
        case .nba:
            if wantsUK { out += ["tnt sports"] } // Note: still filtered by hard veto unless dedicated NBA
            if wantsCA { out += ["tsn", "sportsnet"] }
        case .nhl:
            if wantsCA { out += ["sportsnet", "tsn"] }
        case .nfl:
            if wantsUK { out += ["sky sports nfl", "sky sports action"] }
            if wantsCA { out += ["tsn", "dazn"] }
        default:
            break
        }
        return out
    }

    // MARK: - Public Tiered Matcher

    static func matchChannelsDetailed(
        for event: SportEvent,
        from indexed: [IndexedChannel],
        manualOverrideID: String?,
        preferredRegions: Set<RegionFilter> = [],
        prioritizeQuality: Bool = true
    ) -> [MatchedChannel] {
        var results: [MatchedChannel] = []
        if let overrideID = manualOverrideID,
           let pinned = indexed.first(where: { $0.channel.id == overrideID })?.channel {
            results.append(MatchedChannel(channel: pinned, reason: .pinned, score: 1000))
        }
        let scored = scoreAndSortDetailed(
            event: event,
            indexed: indexed,
            excludingID: manualOverrideID,
            preferredRegions: preferredRegions,
            prioritizeQuality: prioritizeQuality
        )
        results.append(contentsOf: scored)
        return Array(results.prefix(12))
    }

    static func matchChannels(
        for event: SportEvent,
        from indexed: [IndexedChannel],
        manualOverrideID: String?,
        preferredRegions: Set<RegionFilter> = [],
        prioritizeQuality: Bool = true
    ) -> [Channel] {
        matchChannelsDetailed(
            for: event,
            from: indexed,
            manualOverrideID: manualOverrideID,
            preferredRegions: preferredRegions,
            prioritizeQuality: prioritizeQuality
        ).map { $0.channel }
    }

    private static func scoreAndSortDetailed(
        event: SportEvent,
        indexed: [IndexedChannel],
        excludingID: String?,
        preferredRegions: Set<RegionFilter>,
        prioritizeQuality: Bool
    ) -> [MatchedChannel] {
        let homePhrases = candidatePhrasesForTeam(short: event.homeTeam, full: event.homeFullName, abbrev: event.homeAbbrev)
        let awayPhrases = candidatePhrasesForTeam(short: event.awayTeam, full: event.awayFullName, abbrev: event.awayAbbrev)
        let regionalPhrases = regionalBroadcasterPhrases(for: event.league, preferredRegions: preferredRegions)

        var scored: [MatchedChannel] = []

        for item in indexed {
            if let excludingID, item.channel.id == excludingID { continue }
            if isNonMatchNoise(item: item) { continue }

            let hay = item.haystackLower
            let toks = item.tokens

            let matchesHome = matchesTeam(item: item, phrases: homePhrases)
            let matchesAway = matchesTeam(item: item, phrases: awayPhrases)

            // Hard Veto: reject conflicting sport/league unless BOTH teams literally appear
            if !(matchesHome && matchesAway) && isConflictingSportChannel(item: item, for: event.league) {
                continue
            }

            let isEventFormat = toks.contains("vs") || toks.contains("v") || hay.contains(" @ ") || toks.contains("ppv") || toks.contains("event") || toks.contains("live")
            let matchesOfficial = event.broadcastNetworks.contains {
                matchesOfficialBroadcastNetwork(networkRaw: $0, item: item, league: event.league)
            }
            let matchesRegionalLeague = regionalPhrases.contains {
                containsPhrase(hay, tokens: toks, phrase: $0)
            }

            var tierScore = 0
            var reason: MatchReason? = nil

            // Tier 1: Direct Matchup Feed (BOTH teams appear in title/EPG)
            if matchesHome && matchesAway {
                tierScore = 240
                reason = .directMatchup
            }
            // Tier 2: Single-Team Event Feed (1 team + event marker inside sports/league group)
            else if (matchesHome || matchesAway) && (isEventFormat || matchesRegionalLeague) {
                tierScore = 160
                reason = .teamEvent
            }
            // Tier 3: Verified Official ESPN Broadcast Network
            else if matchesOfficial {
                tierScore = 110
                reason = .officialNetwork
            }
            // Tier 4: Dedicated League / Regional Broadcaster Fallback
            else if matchesRegionalLeague {
                tierScore = 75
                reason = .leagueBroadcaster
            }

            guard let finalReason = reason, tierScore > 0 else { continue }

            var finalScore = tierScore
            if !preferredRegions.isEmpty && !item.regions.isDisjoint(with: preferredRegions) {
                finalScore += 18
            }
            if prioritizeQuality {
                finalScore += item.qualityScore
            }
            scored.append(MatchedChannel(channel: item.channel, reason: finalReason, score: finalScore))
        }

        return scored
            .sorted { $0.score > $1.score }
            .prefix(12)
            .map { $0 }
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
            !isNonMatchNoise(item: item) &&
            networkPhrases.contains { containsPhrase(item.haystackLower, tokens: item.tokens, phrase: $0) }
        }
        if prioritizeQuality {
            return Array(matched.sorted { $0.qualityScore > $1.qualityScore }.prefix(60).map { $0.channel })
        }
        return Array(matched.prefix(60).map { $0.channel })
    }
}
