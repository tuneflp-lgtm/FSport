import Foundation
import SwiftUI
import CFNetwork
import UniformTypeIdentifiers
import UserNotifications
#if os(iOS)
import UIKit
#endif

// MARK: - VPN Detector (No special entitlements needed)

@MainActor
final class VPNMonitor: ObservableObject {
    static let shared = VPNMonitor()
    @Published private(set) var isConnected: Bool = false
    private var timer: Timer?

    private init() {
        refresh()
        timer = Timer.scheduledTimer(withTimeInterval: 4.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.refresh()
            }
        }
    }

    func refresh() {
        isConnected = Self.detectActiveVPN()
    }

    static func detectActiveVPN() -> Bool {
        guard let cfDict = CFNetworkCopySystemProxySettings()?.takeRetainedValue() as? [String: Any],
              let scopes = cfDict["__SCOPED__"] as? [String: Any] else {
            return false
        }
        let vpnPrefixes = ["tap", "tun", "ppp", "ipsec", "utun"]
        for key in scopes.keys {
            let lower = key.lowercased()
            if vpnPrefixes.contains(where: { lower.hasPrefix($0) }) {
                return true
            }
        }
        return false
    }
}

// MARK: - Channel Name Cleanup & Quality/Region Tagging (Pre-compiled Regexes for Fast Large Playlists)

struct ChannelNameCleaner {
    private static let prefixRegexes: [NSRegularExpression] = [
        try? NSRegularExpression(pattern: #"^\s*[\[\(]?[A-Z]{2,4}[\]\)]?\s*[:|\-–—]\s*"#, options: [.caseInsensitive]),
        try? NSRegularExpression(pattern: #"^\s*(VIP|RAW|HEVC|UHD|FHD|HD|SD|4K|60FPS|BACKUP|LIVE)\s*[:|\-–—]\s*"#, options: [.caseInsensitive])
    ].compactMap { $0 }

    private static let noiseRegexes: [NSRegularExpression] = [
        try? NSRegularExpression(pattern: #"\b(RAW|HEVC|H\.?265|H\.?264|VIP|MULTI-SUB|4K|UHD|FHD|HD|SD|60\s?FPS|50\s?FPS|1080P|720P)\b"#, options: [.caseInsensitive]),
        try? NSRegularExpression(pattern: #"[\|\[\]\(\)]"#, options: [])
    ].compactMap { $0 }

    private static let whitespaceRegex: NSRegularExpression? = try? NSRegularExpression(pattern: #"\s{2,}"#, options: [])
    private static let trimChars = CharacterSet.whitespacesAndNewlines.union(CharacterSet(charactersIn: "-:|•"))

    private static let sportsHints: [String] = [
        "sport", "ppv", "epl", "premier", "ucl", "uefa", "nwsl", "wsl", "mls",
        "nfl", "nba", "wnba", "nhl", "mlb", "ufc", "mma", "f1", "formula",
        "tennis", "golf", "pga", "soccer", "football", "boxing", "dazn", "espn",
        "sky sports", "tnt sports", "bein", "peacock", "paramount", "redzone"
    ]

    static func cleanedName(_ raw: String) -> String {
        var text = raw
        for regex in prefixRegexes {
            let range = NSRange(text.startIndex..., in: text)
            text = regex.stringByReplacingMatches(in: text, range: range, withTemplate: "")
        }

        for regex in noiseRegexes {
            let range = NSRange(text.startIndex..., in: text)
            text = regex.stringByReplacingMatches(in: text, range: range, withTemplate: " ")
        }

        if let ws = whitespaceRegex {
            let range = NSRange(text.startIndex..., in: text)
            text = ws.stringByReplacingMatches(in: text, range: range, withTemplate: " ")
        }

        let collapsed = text.trimmingCharacters(in: trimChars)
        return collapsed.isEmpty ? raw : collapsed
    }

    static func qualityBadges(for raw: String) -> [String] {
        let upper = raw.uppercased()
        var badges: [String] = []
        if upper.contains("4K") || upper.contains("UHD") || upper.contains("2160") {
            badges.append("4K")
        } else if upper.contains("FHD") || upper.contains("1080") {
            badges.append("FHD")
        } else if upper.contains("RAW") || upper.contains("HEVC") {
            badges.append("RAW")
        } else if upper.contains(" HD") || upper.hasSuffix("HD") || upper.contains("720") {
            badges.append("HD")
        }
        if upper.contains("60FPS") || upper.contains("60 FPS") {
            badges.append("60FPS")
        } else if upper.contains("50FPS") || upper.contains("50 FPS") {
            badges.append("50FPS")
        }
        return badges
    }

    static func qualityScore(for raw: String) -> Int {
        let upper = raw.uppercased()
        var score = 0
        if upper.contains("4K") || upper.contains("UHD") || upper.contains("2160") { score += 20 }
        else if upper.contains("FHD") || upper.contains("1080") || upper.contains("RAW") { score += 14 }
        else if upper.contains("HD") || upper.contains("720") { score += 8 }
        if upper.contains("60FPS") || upper.contains("60 FPS") || upper.contains("50FPS") { score += 10 }
        if upper.contains("SD") || upper.contains("LOW") { score -= 8 }
        return score
    }

    static func detectedRegions(name: String, group: String) -> Set<RegionFilter> {
        let combined = " \(group.uppercased()) \(name.uppercased()) "
        var found: Set<RegionFilter> = []
        for region in RegionFilter.allCases {
            for tag in region.matchPatterns {
                if combined.contains(tag) {
                    found.insert(region)
                    break
                }
            }
        }
        return found
    }

    static func isSportsOrEventGroup(_ group: String, name: String) -> Bool {
        let lower = "\(group) \(name)".lowercased()
        return sportsHints.contains { lower.contains($0) }
    }
}

// MARK: - Local Kickoff Notifications (No paid APNs required)

final class NotificationManager {
    static let shared = NotificationManager()
    private init() {}

    func requestAuthorization() async -> Bool {
        do {
            return try await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])
        } catch {
            return false
        }
    }

    func scheduleKickoffAlert(for event: SportEvent) async -> Bool {
        let granted = await requestAuthorization()
        guard granted else { return false }

        let fireDate = event.startTime.addingTimeInterval(-600) // 10 minutes before kickoff
        let targetDate = fireDate > Date() ? fireDate : Date().addingTimeInterval(5)

        let content = UNMutableNotificationContent()
        content.title = "\(event.league.displayName) Kickoff Soon"
        content.body = "\(event.awayTeam) vs \(event.homeTeam) starts in 10 minutes."
        content.sound = .default

        let components = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute, .second], from: targetDate)
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        let request = UNNotificationRequest(identifier: "kickoff-\(event.id)", content: content, trigger: trigger)

        do {
            try await UNUserNotificationCenter.current().add(request)
            return true
        } catch {
            return false
        }
    }

    func cancelKickoffAlert(eventID: String) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["kickoff-\(eventID)"])
    }
}

// MARK: - External Player Handoff

enum ExternalPlayerLauncher {
    @MainActor
    static func open(channel: Channel, in player: ExternalPlayerApp) {
        #if os(iOS)
        let raw = channel.streamURL.absoluteString
        let encoded = raw.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? raw
        let urlString: String
        switch player {
        case .vlc:
            urlString = "vlc-x-callback://x-callback-url/stream?url=\(encoded)"
        case .outplayer:
            urlString = "outplayer://\(raw)"
        case .infuse:
            urlString = "infuse://x-callback-url/play?url=\(encoded)"
        }
        if let target = URL(string: urlString) {
            UIApplication.shared.open(target)
        }
        #endif
    }
}

// MARK: - JSON Backup FileDocument

struct BackupDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    var data: Data

    init(data: Data) {
        self.data = data
    }

    init(configuration: ReadConfiguration) throws {
        self.data = configuration.file.regularFileContents ?? Data()
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}
