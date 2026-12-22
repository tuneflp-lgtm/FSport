import Foundation

final class PlaylistService {
    static let shared = PlaylistService()
    private init() {}

    private var cacheURL: URL {
        let dir = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return dir.appendingPathComponent("fjordsports_channels_cache.json")
    }

    func saveCachedChannels(_ channels: [Channel]) {
        Task.detached(priority: .utility) { [cacheURL] in
            if let data = try? JSONEncoder().encode(channels) {
                try? data.write(to: cacheURL, options: .atomic)
            }
        }
    }

    func loadCachedChannels() -> [Channel] {
        guard let data = try? Data(contentsOf: cacheURL),
              let channels = try? JSONDecoder().decode([Channel].self, from: data) else {
            return []
        }
        return channels
    }

    func clearCache() {
        try? FileManager.default.removeItem(at: cacheURL)
    }

    private func makeRequest(url: URL, userAgent: String) -> URLRequest {
        var req = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 35)
        let ua = userAgent.trimmingCharacters(in: .whitespacesAndNewlines)
        if !ua.isEmpty {
            req.setValue(ua, forHTTPHeaderField: "User-Agent")
        }
        return req
    }

    func fetchChannels(for config: PlaylistConfig) async throws -> [Channel] {
        let ua = config.userAgent.trimmingCharacters(in: .whitespacesAndNewlines)
        switch config.type {
        case .m3u:
            guard let url = URL(string: config.serverURL.trimmingCharacters(in: .whitespacesAndNewlines)) else {
                throw URLError(.badURL)
            }
            let (data, _) = try await URLSession.shared.data(for: makeRequest(url: url, userAgent: ua))
            guard let text = String(data: data, encoding: .utf8) ?? String(data: data, encoding: .ascii) else {
                return []
            }
            return parseM3U(text, userAgent: ua.isEmpty ? nil : ua)

        case .xtream:
            return try await fetchXtreamLiveChannels(config: config)
        }
    }

    // MARK: - M3U / M3U8 Parser
    func parseM3U(_ content: String, userAgent: String? = nil) -> [Channel] {
        var channels: [Channel] = []
        let lines = content.components(separatedBy: .newlines)

        var currentName: String?
        var currentLogo: URL?
        var currentGroup: String = "Uncategorized"
        var currentTvgID: String?

        for rawLine in lines {
            let line = rawLine.trimmingCharacters(in: .whitespacesAndNewlines)
            if line.isEmpty { continue }

            if line.hasPrefix("#EXTINF:") {
                currentLogo = extractAttribute("tvg-logo", from: line).flatMap { URL(string: $0) }
                currentGroup = extractAttribute("group-title", from: line) ?? "Uncategorized"
                currentTvgID = extractAttribute("tvg-id", from: line)

                if let commaIndex = line.lastIndex(of: ",") {
                    currentName = String(line[line.index(after: commaIndex)...]).trimmingCharacters(in: .whitespaces)
                } else {
                    currentName = "Unknown Channel"
                }
            } else if !line.hasPrefix("#"), let streamURL = URL(string: line) {
                let name = currentName ?? "Channel \(channels.count + 1)"
                let id = "\(name)-\(streamURL.absoluteString)"
                channels.append(
                    Channel(
                        id: id,
                        name: name,
                        streamURL: streamURL,
                        logoURL: currentLogo,
                        group: currentGroup.isEmpty ? "Uncategorized" : currentGroup,
                        epgID: currentTvgID,
                        nowPlaying: nil,
                        userAgent: userAgent
                    )
                )
                currentName = nil
                currentLogo = nil
                currentGroup = "Uncategorized"
                currentTvgID = nil
            }
        }
        return channels
    }

    private func extractAttribute(_ name: String, from line: String) -> String? {
        let pattern = "\(name)=\"([^\"]*)\""
        guard let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive) else { return nil }
        let range = NSRange(line.startIndex..., in: line)
        guard let match = regex.firstMatch(in: line, range: range),
              let attrRange = Range(match.range(at: 1), in: line) else { return nil }
        return String(line[attrRange])
    }

    // MARK: - Xtream Codes API
    private struct XtreamCategory: Decodable {
        let category_id: String
        let category_name: String
    }

    private struct XtreamStream: Decodable {
        let stream_id: Int
        let name: String
        let stream_icon: String?
        let epg_channel_id: String?
        let category_id: String?
    }

    private func fetchXtreamLiveChannels(config: PlaylistConfig) async throws -> [Channel] {
        var base = config.serverURL.trimmingCharacters(in: .whitespacesAndNewlines)
        if base.hasSuffix("/") { base.removeLast() }
        let ua = config.userAgent.trimmingCharacters(in: .whitespacesAndNewlines)

        let user = config.username.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? config.username
        let pass = config.password.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? config.password

        guard let catURL = URL(string: "\(base)/player_api.php?username=\(user)&password=\(pass)&action=get_live_categories"),
              let streamsURL = URL(string: "\(base)/player_api.php?username=\(user)&password=\(pass)&action=get_live_streams") else {
            throw URLError(.badURL)
        }

        async let catData = URLSession.shared.data(for: makeRequest(url: catURL, userAgent: ua))
        async let streamData = URLSession.shared.data(for: makeRequest(url: streamsURL, userAgent: ua))

        let (cBytes, _) = try await catData
        let (sBytes, _) = try await streamData

        let categories = (try? JSONDecoder().decode([XtreamCategory].self, from: cBytes)) ?? []
        let categoryMap = Dictionary(uniqueKeysWithValues: categories.map { ($0.category_id, $0.category_name) })
        let streams = try JSONDecoder().decode([XtreamStream].self, from: sBytes)

        let ext = config.xtreamFormat.rawValue

        return streams.compactMap { stream in
            guard let url = URL(string: "\(base)/live/\(user)/\(pass)/\(stream.stream_id).\(ext)") else { return nil }
            let groupName = stream.category_id.flatMap { categoryMap[$0] } ?? "Live TV"
            let logoURL = stream.stream_icon.flatMap { $0.isEmpty ? nil : URL(string: $0) }

            return Channel(
                id: "xtream-\(config.id.uuidString)-\(stream.stream_id)",
                name: stream.name,
                streamURL: url,
                logoURL: logoURL,
                group: groupName,
                epgID: stream.epg_channel_id,
                nowPlaying: nil,
                userAgent: ua.isEmpty ? nil : ua
            )
        }
    }
}
