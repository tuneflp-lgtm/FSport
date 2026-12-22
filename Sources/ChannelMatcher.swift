import Foundation

struct ChannelMatcher {
    static func matchChannels(
        for event: SportEvent,
        from channels: [Channel],
        manualOverrideID: String?,
        preferredRegions: Set<RegionFilter> = [],
        prioritizeQuality: Bool = true
    ) -> [Channel] {
        if let overrideID = manualOverrideID,
           let pinned = channels.first(where: { $0.id == overrideID }) {
            let others = scoreAndSort(
                event: event,
                channels: channels.filter { $0.id != overrideID },
                preferredRegions: preferredRegions,
                prioritizeQuality: prioritizeQuality
            )
            return [pinned] + others
        }
        return scoreAndSort(
            event: event,
            channels: channels,
            preferredRegions: preferredRegions,
            prioritizeQuality: prioritizeQuality
        )
    }

    private static func scoreAndSort(
        event: SportEvent,
        channels: [Channel],
        preferredRegions: Set<RegionFilter>,
        prioritizeQuality: Bool
    ) -> [Channel] {
        let homeTokens = normalize(event.homeTeam)
        let awayTokens = normalize(event.awayTeam)
        let networkTokens = event.broadcastNetworks.flatMap { normalize($0) }
        let leagueKeywords = event.league.broadcastKeywords

        var scored: [(channel: Channel, score: Int)] = []

        for channel in channels {
            let haystack = "\(channel.name) \(channel.group) \(channel.nowPlaying ?? "")".lowercased()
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
                // Boost preferred countries/languages
                if !preferredRegions.isEmpty {
                    let chRegions = ChannelNameCleaner.detectedRegions(name: channel.name, group: channel.group)
                    if !chRegions.isDisjoint(with: preferredRegions) {
                        score += 18
                    }
                }
                // Boost 4K / UHD / FHD / 60FPS feeds
                if prioritizeQuality {
                    score += ChannelNameCleaner.qualityScore(for: channel.name)
                }
                scored.append((channel, score))
            }
        }

        return scored
            .sorted { $0.score > $1.score }
            .prefix(10)
            .map { $0.channel }
    }

    static func detectLeagueNetworks(from channels: [Channel], prioritizeQuality: Bool = true) -> [Channel] {
        let networkKeywords = [
            "nfl network", "nfl redzone", "nba tv", "nhl network", "mlb network",
            "espn", "sky sports", "tnt sports", "cbs sports", "fox sports", "fs1", "fs2",
            "nbc sports", "usa network", "bein sports", "dazn", "nwsl", "ion",
            "tennis channel", "golf channel", "ufc", "f1", "formula 1", "premier sports", "tsn", "sportsnet"
        ]
        let matched = channels.filter { channel in
            let lower = "\(channel.name) \(channel.group)".lowercased()
            return networkKeywords.contains { lower.contains($0) }
        }
        if prioritizeQuality {
            return Array(matched.sorted {
                ChannelNameCleaner.qualityScore(for: $0.name) > ChannelNameCleaner.qualityScore(for: $1.name)
            }.prefix(60))
        }
        return Array(matched.prefix(60))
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
