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
