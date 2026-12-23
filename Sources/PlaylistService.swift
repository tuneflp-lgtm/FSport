import Foundation

final class PlaylistService {
    static let shared = PlaylistService()
    private init() {
        let mem = 40 * 1024 * 1024
        let disk = 250 * 1024 * 1024
        URLCache.shared = URLCache(memoryCapacity: mem, diskCapacity: disk, diskPath: "FSportURLCache")
    }

    func cacheSizeBytes() -> Int64 {
        let fm = FileManager.default
        let vals = try? fm.attributesOfItem(atPath: cacheURL.path)
        return (vals?[.size] as? NSNumber)?.int64Value ?? 0
    }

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

    func loadCachedChannels() async -> [Channel] {
        let url = cacheURL
        return await Task.detached(priority: .userInitiated) {
            guard let data = try? Data(contentsOf: url),
                  let channels = try? JSONDecoder().decode([Channel].self, from: data) else {
                return []
            }
            return Self.deduplicate(channels)
        }.value
    }

    func clearCache() {
        try? FileManager.default.removeItem(at: cacheURL)
    }

    nonisolated static func deduplicate(_ channels: [Channel]) -> [Channel] {
        var seen = Set<String>()
        seen.reserveCapacity(channels.count)
        var result: [Channel] = []
        result.reserveCapacity(channels.count)
        for ch in channels {
            if seen.insert(ch.id).inserted {
                result.append(ch)
            }
        }
        return result
    }

    private func makeRequest(url: URL, userAgent: String) -> URLRequest {
        var req = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 45)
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
            return await Task.detached(priority: .userInitiated) {
                guard let text = String(data: data, encoding: .utf8) ?? String(data: data, encoding: .ascii) else {
                    return []
                }
                return Self.parseM3U(text, playlistID: config.id.uuidString, userAgent: ua.isEmpty ? nil : ua)
            }.value

        case .xtream:
            return try await fetchXtreamLiveChannels(config: config)
        }
    }

    // MARK: - Fast M3U / M3U8 Parser (Zero Regexes, Strictly Unique IDs)
    nonisolated static func parseM3U(_ content: String, playlistID: String = "m3u", userAgent: String? = nil) -> [Channel] {
        var channels: [Channel] = []
        var seenIDs = Set<String>()
        let lines = content.components(separatedBy: .newlines)
        channels.reserveCapacity(lines.count / 2)

        var currentName: String?
        var currentLogo: URL?
        var currentGroup: String = "Uncategorized"
        var currentTvgID: String?

        for rawLine in lines {
            let line = rawLine.trimmingCharacters(in: .whitespacesAndNewlines)
            if line.isEmpty { continue }

            if line.hasPrefix("#EXTINF:") {
                if let logoStr = extractAttributeFast("tvg-logo", from: line), !logoStr.isEmpty {
                    currentLogo = URL(string: logoStr)
                } else {
                    currentLogo = nil
                }
                currentGroup = extractAttributeFast("group-title", from: line) ?? "Uncategorized"
                currentTvgID = extractAttributeFast("tvg-id", from: line)

                if let commaIndex = line.lastIndex(of: ",") {
                    currentName = String(line[line.index(after: commaIndex)...]).trimmingCharacters(in: .whitespaces)
                } else {
                    currentName = "Unknown Channel"
                }
            } else if !line.hasPrefix("#"), let streamURL = URL(string: line) {
                let name = currentName ?? "Channel \(channels.count + 1)"
                let baseID = "\(playlistID)-\(name)-\(streamURL.absoluteString)"
                // Skip exact duplicate entries from messy M3U lists so IDs are 100% unique
                if seenIDs.insert(baseID).inserted {
                    channels.append(
                        Channel(
                            id: baseID,
                            name: name,
                            streamURL: streamURL,
                            logoURL: currentLogo,
                            group: currentGroup.isEmpty ? "Uncategorized" : currentGroup,
                            epgID: currentTvgID,
                            nowPlaying: nil,
                            userAgent: userAgent,
                            playlistID: playlistID
                        )
                    )
                }
                currentName = nil
                currentLogo = nil
                currentGroup = "Uncategorized"
                currentTvgID = nil
            }
        }
        return channels
    }

    nonisolated private static func extractAttributeFast(_ name: String, from line: String) -> String? {
        let token = "\(name)=\""
        guard let startRange = line.range(of: token, options: [.caseInsensitive]) else { return nil }
        let after = startRange.upperBound
        guard let endQuote = line[after...].firstIndex(of: "\"") else { return nil }
        return String(line[after..<endQuote])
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
        let ext = config.xtreamFormat.rawValue
        let configID = config.id.uuidString

        return try await Task.detached(priority: .userInitiated) {
            let categories = (try? JSONDecoder().decode([XtreamCategory].self, from: cBytes)) ?? []
            let categoryMap = Dictionary(categories.map { ($0.category_id, $0.category_name) }, uniquingKeysWith: { first, _ in first })
            let streams = try JSONDecoder().decode([XtreamStream].self, from: sBytes)

            var seen = Set<String>()
            var result: [Channel] = []
            result.reserveCapacity(streams.count)

            for stream in streams {
                let id = "xtream-\(configID)-\(stream.stream_id)"
                guard seen.insert(id).inserted,
                      let url = URL(string: "\(base)/live/\(user)/\(pass)/\(stream.stream_id).\(ext)") else { continue }
                let groupName = stream.category_id.flatMap { categoryMap[$0] } ?? "Live TV"
                let logoURL = stream.stream_icon.flatMap { $0.isEmpty ? nil : URL(string: $0) }

                result.append(
                    Channel(
                        id: id,
                        name: stream.name,
                        streamURL: url,
                        logoURL: logoURL,
                        group: groupName,
                        epgID: stream.epg_channel_id,
                        nowPlaying: nil,
                        userAgent: ua.isEmpty ? nil : ua,
                        playlistID: configID
                    )
                )
            }
            return result
        }.value
    }
}
