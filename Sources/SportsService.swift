import Foundation

final class SportsService {
    static let shared = SportsService()
    private init() {}

    /// Robust UTC parser for ESPN timestamps (ESPN frequently omits seconds: "2026-12-23T00:00Z")
    private static func parseESPNDate(_ raw: String) -> Date? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        let posix = Locale(identifier: "en_US_POSIX")
        let utc = TimeZone(secondsFromGMT: 0)

        let formats = [
            "yyyy-MM-dd'T'HH:mm'Z'",
            "yyyy-MM-dd'T'HH:mm:ss'Z'",
            "yyyy-MM-dd'T'HH:mm:ss.SSS'Z'",
            "yyyy-MM-dd'T'HH:mmZZZZZ",
            "yyyy-MM-dd'T'HH:mm:ssZZZZZ"
        ]
        let df = DateFormatter()
        df.locale = posix
        df.timeZone = utc
        for fmt in formats {
            df.dateFormat = fmt
            if let d = df.date(from: trimmed) {
                return d
            }
        }
        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let d = iso.date(from: trimmed) { return d }
        let isoBasic = ISO8601DateFormatter()
        return isoBasic.date(from: trimmed)
    }

    func fetchEvents(for league: SportLeague, date: Date = Date()) async throws -> [SportEvent] {
        let df = DateFormatter()
        df.calendar = Calendar(identifier: .gregorian)
        df.dateFormat = "yyyyMMdd"
        let dateParam = df.string(from: date)

        let urlString = "https://site.api.espn.com/apis/site/v2/sports/\(league.sportPath)/\(league.rawValue)/scoreboard?dates=\(dateParam)"
        guard let url = URL(string: urlString) else { throw URLError(.badURL) }

        let (data, _) = try await URLSession.shared.data(from: url)
        let decoded = try JSONDecoder().decode(ESPNScoreboardResponse.self, from: data)

        return decoded.events.compactMap { event in
            guard let comp = event.competitions.first,
                  let home = comp.competitors.first(where: { $0.homeAway == "home" }) ?? comp.competitors.first,
                  let away = comp.competitors.first(where: { $0.homeAway == "away" }) ?? comp.competitors.last else {
                return nil
            }

            let parsedDate = Self.parseESPNDate(event.date) ?? date
            let state = SportEvent.EventState(rawValue: event.status.type.state) ?? .pre
            let networks = comp.broadcasts?.flatMap { $0.names } ?? []

            return SportEvent(
                id: event.id,
                league: league,
                title: event.name,
                homeTeam: home.team.shortDisplayName ?? home.team.displayName,
                awayTeam: away.team.shortDisplayName ?? away.team.displayName,
                homeFullName: home.team.displayName,
                awayFullName: away.team.displayName,
                homeAbbrev: home.team.abbreviation ?? "",
                awayAbbrev: away.team.abbreviation ?? "",
                homeColorHex: home.team.color,
                awayColorHex: away.team.color,
                homeAltColorHex: home.team.alternateColor,
                awayAltColorHex: away.team.alternateColor,
                homeScore: home.score ?? "0",
                awayScore: away.score ?? "0",
                homeRecord: home.records?.first?.summary ?? "",
                awayRecord: away.records?.first?.summary ?? "",
                homeLogo: home.team.logo.flatMap { URL(string: $0) },
                awayLogo: away.team.logo.flatMap { URL(string: $0) },
                statusText: event.status.type.shortDetail,
                state: state,
                startTime: parsedDate,
                broadcastNetworks: networks
            )
        }
    }

    func fetchEventsAcrossLeagues(_ leagues: [SportLeague], date: Date = Date()) async -> [SportEvent] {
        var combined: [SportEvent] = []
        await withTaskGroup(of: [SportEvent].self) { group in
            for league in leagues {
                group.addTask {
                    (try? await self.fetchEvents(for: league, date: date)) ?? []
                }
            }
            for await batch in group {
                combined.append(contentsOf: batch)
            }
        }
        var seen = Set<String>()
        return combined.filter { seen.insert($0.id).inserted }
    }

    /// Fetch official team list for "Pick your teams" in the Following tab
    func fetchTeams(for league: SportLeague) async -> [ESPNTeamInfo] {
        let urlString = "https://site.api.espn.com/apis/site/v2/sports/\(league.sportPath)/\(league.rawValue)/teams?limit=100"
        guard let url = URL(string: urlString) else { return [] }
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            guard let root = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let sports = root["sports"] as? [[String: Any]],
                  let leaguesArr = sports.first?["leagues"] as? [[String: Any]],
                  let teamsArr = leaguesArr.first?["teams"] as? [[String: Any]] else {
                return []
            }
            return teamsArr.compactMap { wrapper -> ESPNTeamInfo? in
                guard let t = wrapper["team"] as? [String: Any],
                      let id = t["id"] as? String,
                      let displayName = t["displayName"] as? String else { return nil }
                let shortName = (t["shortDisplayName"] as? String) ?? displayName
                let color = t["color"] as? String
                var logoURL: URL? = nil
                if let logos = t["logos"] as? [[String: Any]], let href = logos.first?["href"] as? String {
                    logoURL = URL(string: href)
                }
                return ESPNTeamInfo(
                    id: "\(league.rawValue)-\(id)",
                    name: displayName,
                    shortName: shortName,
                    league: league,
                    logoURL: logoURL,
                    colorHex: color
                )
            }
            .sorted { $0.shortName < $1.shortName }
        } catch {
            return []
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

    // MARK: - Match Center Summary (Stats, Key Events / Timeline, Lineups)

    func fetchMatchSummary(for event: SportEvent) async throws -> MatchSummary {
        let urlString = "https://site.api.espn.com/apis/site/v2/sports/\(event.league.sportPath)/\(event.league.rawValue)/summary?event=\(event.id)"
        guard let url = URL(string: urlString) else { throw URLError(.badURL) }

        let (data, _) = try await URLSession.shared.data(from: url)
        guard let root = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return MatchSummary(eventID: event.id, stats: [], keyEvents: [], lineups: [], venue: nil)
        }

        var venueName: String?
        if let gameInfo = root["gameInfo"] as? [String: Any],
           let venue = gameInfo["venue"] as? [String: Any],
           let fullName = venue["fullName"] as? String {
            venueName = fullName
        }

        var statsRows: [MatchStatRow] = []
        if let boxscore = root["boxscore"] as? [String: Any],
           let teams = boxscore["teams"] as? [[String: Any]], teams.count >= 2 {
            var awayStats = (teams[0]["statistics"] as? [[String: Any]]) ?? []
            var homeStats = (teams[1]["statistics"] as? [[String: Any]]) ?? []
            if let t0 = teams[0]["team"] as? [String: Any],
               let name0 = (t0["shortDisplayName"] as? String) ?? (t0["displayName"] as? String),
               name0.localizedCaseInsensitiveContains(event.homeTeam) {
                swap(&awayStats, &homeStats)
            }
            let homeLookup: [String: String] = Dictionary(
                homeStats.compactMap { stat -> (String, String)? in
                    guard let label = (stat["label"] as? String) ?? (stat["name"] as? String),
                          let val = stat["displayValue"] as? String else { return nil }
                    return (label, val)
                },
                uniquingKeysWith: { first, _ in first }
            )
            for (idx, stat) in awayStats.enumerated() {
                guard let label = (stat["label"] as? String) ?? (stat["name"] as? String),
                      let awayVal = stat["displayValue"] as? String else { continue }
                let homeVal = homeLookup[label] ?? "-"
                statsRows.append(MatchStatRow(id: "stat-\(idx)-\(label)", label: label, awayValue: awayVal, homeValue: homeVal))
            }
        }

        var timeline: [MatchKeyEvent] = []
        if let keyEvents = root["keyEvents"] as? [[String: Any]] {
            for (idx, item) in keyEvents.enumerated() {
                let clock = ((item["clock"] as? [String: Any])?["displayValue"] as? String) ?? ""
                let typeText = ((item["type"] as? [String: Any])?["text"] as? String) ?? "Event"
                let text = (item["text"] as? String) ?? typeText
                let teamName = ((item["team"] as? [String: Any])?["displayName"] as? String) ?? ""
                let icon = Self.iconForEvent(typeText: typeText)
                timeline.append(
                    MatchKeyEvent(
                        id: "ke-\(idx)-\(clock)",
                        clock: clock.isEmpty ? "•" : clock,
                        title: typeText,
                        detail: text,
                        teamName: teamName,
                        iconName: icon
                    )
                )
            }
        } else if let scoringPlays = root["scoringPlays"] as? [[String: Any]] {
            for (idx, item) in scoringPlays.enumerated() {
                let clock = ((item["clock"] as? [String: Any])?["displayValue"] as? String) ?? ""
                let period = ((item["period"] as? [String: Any])?["number"] as? Int).map { "P\($0)" } ?? ""
                let title = ((item["type"] as? [String: Any])?["text"] as? String) ?? "Score"
                let text = (item["text"] as? String) ?? ""
                let teamName = ((item["team"] as? [String: Any])?["displayName"] as? String) ?? ""
                timeline.append(
                    MatchKeyEvent(
                        id: "sp-\(idx)-\(clock)",
                        clock: [period, clock].filter { !$0.isEmpty }.joined(separator: " "),
                        title: title,
                        detail: text,
                        teamName: teamName,
                        iconName: "flame.fill"
                    )
                )
            }
        }

        var teamLineups: [TeamLineup] = []
        if let rosters = root["rosters"] as? [[String: Any]] {
            for (rIdx, rosterObj) in rosters.enumerated() {
                let teamDict = rosterObj["team"] as? [String: Any]
                let tName = (teamDict?["shortDisplayName"] as? String) ?? (teamDict?["displayName"] as? String) ?? "Team \(rIdx + 1)"
                let formation = (rosterObj["formation"] as? String) ?? ""
                let rawPlayers = (rosterObj["roster"] as? [[String: Any]]) ?? []
                let players: [LineupPlayer] = rawPlayers.enumerated().compactMap { pIdx, pObj in
                    let athlete = pObj["athlete"] as? [String: Any]
                    let pName = (athlete?["displayName"] as? String) ?? (athlete?["shortName"] as? String)
                    guard let pName, !pName.isEmpty else { return nil }
                    let jersey = (pObj["jersey"] as? String) ?? (athlete?["jersey"] as? String) ?? ""
                    let pos = ((pObj["position"] as? [String: Any])?["abbreviation"] as? String) ?? ""
                    let starter = (pObj["starter"] as? Bool) ?? true
                    return LineupPlayer(
                        id: "p-\(rIdx)-\(pIdx)-\(pName)",
                        name: pName,
                        jersey: jersey,
                        position: pos,
                        isStarter: starter
                    )
                }
                if !players.isEmpty {
                    teamLineups.append(TeamLineup(id: "lu-\(rIdx)-\(tName)", teamName: tName, formation: formation, players: players))
                }
            }
        }

        return MatchSummary(
            eventID: event.id,
            stats: statsRows,
            keyEvents: timeline,
            lineups: teamLineups,
            venue: venueName
        )
    }

    private static func iconForEvent(typeText: String) -> String {
        let lower = typeText.lowercased()
        if lower.contains("goal") || lower.contains("penalty - scored") { return "soccerball" }
        if lower.contains("yellow") { return "rectangle.portrait.fill" }
        if lower.contains("red") { return "rectangle.portrait.fill" }
        if lower.contains("sub") { return "arrow.left.arrow.right" }
        return "clock.fill"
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
                        if let found = stats.first(where: {
                            ($0["name"] as? String)?.lowercased() == target.lowercased() ||
                            ($0["abbreviation"] as? String)?.lowercased() == target.lowercased()
                        }) {
                            if let disp = found["displayValue"] as? String, !disp.isEmpty { return disp }
                            if let val = found["value"] as? NSNumber { return val.stringValue }
                        }
                    }
                    return "-"
                }

                let rankStr = statValue(["rank", "playoffSeed"])
                let rankInt = Int(rankStr) ?? (idx + 1)

                let winsVal = statValue(["wins", "W"])
                let lossesVal = statValue(["losses", "L"])
                let drawsVal = statValue(["ties", "draws", "T", "D", "otLosses", "OTL"])
                var playedVal = statValue(["gamesPlayed", "GP"])
                if playedVal == "-", let w = Int(winsVal), let l = Int(lossesVal) {
                    let d = Int(drawsVal) ?? 0
                    playedVal = "\(w + l + d)"
                }

                let winPctVal = statValue(["winPercent", "PCT"])
                let gbVal = statValue(["gamesBehind", "GB"])
                let ptsVal = statValue(["points", "PTS"])
                let diffVal = statValue(["pointDifferential", "differential", "GD", "DIFF"])

                return StandingEntry(
                    id: "\(nodeName)-\(teamName)-\(idx)",
                    rank: rankInt,
                    teamName: teamName,
                    teamLogo: logoURL,
                    played: playedVal,
                    wins: winsVal,
                    drawsOrTies: drawsVal,
                    losses: lossesVal,
                    diff: diffVal,
                    pointsOrPct: ptsVal != "-" ? ptsVal : winPctVal,
                    winPct: winPctVal,
                    gamesBehind: gbVal
                )
            }
            // ALWAYS sort ascending by rank (#1 at the top!)
            let sortedEntries = parsed.sorted { a, b in
                if a.rank != b.rank { return a.rank < b.rank }
                return a.teamName < b.teamName
            }
            if !sortedEntries.isEmpty {
                groups.append(StandingGroup(id: "\(nodeName)-\(groups.count)", name: nodeName, entries: sortedEntries))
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

    private struct ESPNRecord: Decodable {
        let summary: String?
    }

    private struct ESPNCompetitor: Decodable {
        let homeAway: String
        let score: String?
        let records: [ESPNRecord]?
        let team: ESPNTeam
    }

    private struct ESPNTeam: Decodable {
        let displayName: String
        let shortDisplayName: String?
        let abbreviation: String?
        let color: String?
        let alternateColor: String?
        let logo: String?
    }

    private struct ESPNBroadcast: Decodable {
        let names: [String]
    }
}
