import Foundation

struct ChannelMatcher {
    static func matchChannels(
        for event: SportEvent,
        from channels: [Channel],
        manualOverrideID: String?
    ) -> [Channel] {
        if let overrideID = manualOverrideID,
           let pinned = channels.first(where: { $0.id == overrideID }) {
            let others = scoreAndSort(event: event, channels: channels.filter { $0.id != overrideID })
            return [pinned] + others
        }
        return scoreAndSort(event: event, channels: channels)
    }

    private static func scoreAndSort(event: SportEvent, channels: [Channel]) -> [Channel] {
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
                scored.append((channel, score))
            }
        }

        return scored
            .sorted { $0.score > $1.score }
            .prefix(8)
            .map { $0.channel }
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
