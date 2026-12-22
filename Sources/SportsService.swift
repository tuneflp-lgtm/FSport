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
