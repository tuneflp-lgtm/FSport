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
