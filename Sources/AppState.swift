import SwiftUI
import Combine
#if os(iOS)
import UIKit
#endif

@MainActor
final class AppState: ObservableObject {
    // MARK: - Playlists & Channels
    @Published var playlists: [PlaylistConfig] = [] {
        didSet { saveCodable(playlists, key: "playlists") }
    }
    @Published var channels: [Channel] = []
    @Published var favoriteChannelIDs: Set<String> = [] {
        didSet { UserDefaults.standard.set(Array(favoriteChannelIDs), forKey: "favoriteChannelIDs") }
    }
    @Published var recentChannelIDs: [String] = [] {
        didSet { UserDefaults.standard.set(recentChannelIDs, forKey: "recentChannelIDs") }
    }
    @Published var pinnedCategories: Set<String> = [] {
        didSet { UserDefaults.standard.set(Array(pinnedCategories), forKey: "pinnedCategories") }
    }
    @Published var hiddenCategories: Set<String> = [] {
        didSet { UserDefaults.standard.set(Array(hiddenCategories), forKey: "hiddenCategories") }
    }
    @Published var categorySortMode: CategorySortMode = .pinnedFirst {
        didSet { UserDefaults.standard.set(categorySortMode.rawValue, forKey: "categorySortMode") }
    }

    // MARK: - Language & Country Filtering
    @Published var selectedRegions: Set<RegionFilter> = [] {
        didSet { saveCodable(Array(selectedRegions), key: "selectedRegions") }
    }
    @Published var keepUnlabeledAndSports: Bool = true {
        didSet { UserDefaults.standard.set(keepUnlabeledAndSports, forKey: "keepUnlabeledAndSports") }
    }
    @Published var cleanChannelNames: Bool = true {
        didSet { UserDefaults.standard.set(cleanChannelNames, forKey: "cleanChannelNames") }
    }

    // MARK: - Level 2 Playback & Buffer Settings
    @Published var defaultEngine: PlayerEngine = .auto {
        didSet { UserDefaults.standard.set(defaultEngine.rawValue, forKey: "defaultEngine") }
    }
    @Published var bufferPreset: BufferPreset = .balanced {
        didSet { UserDefaults.standard.set(bufferPreset.rawValue, forKey: "bufferPreset") }
    }
    @Published var minimizeStalling: Bool = true {
        didSet { UserDefaults.standard.set(minimizeStalling, forKey: "minimizeStalling") }
    }
    @Published var bufferWhilePaused: Bool = true {
        didSet { UserDefaults.standard.set(bufferWhilePaused, forKey: "bufferWhilePaused") }
    }
    @Published var autoReconnectSeconds: Int = 8 {
        didSet { UserDefaults.standard.set(autoReconnectSeconds, forKey: "autoReconnectSeconds") }
    }
    @Published var defaultAspectMode: VideoAspectMode = .fit {
        didSet { UserDefaults.standard.set(defaultAspectMode.rawValue, forKey: "defaultAspectMode") }
    }
    @Published var keepScreenAwake: Bool = true {
        didSet {
            UserDefaults.standard.set(keepScreenAwake, forKey: "keepScreenAwake")
            applyIdleTimer()
        }
    }
    @Published var externalPlayer: ExternalPlayerApp = .vlc {
        didSet { UserDefaults.standard.set(externalPlayer.rawValue, forKey: "externalPlayer") }
    }
    @Published var proxyConfig: ProxyConfig = ProxyConfig() {
        didSet { saveCodable(proxyConfig, key: "proxyConfig") }
    }
    @Published var vpnKillSwitchEnabled: Bool = false {
        didSet { UserDefaults.standard.set(vpnKillSwitchEnabled, forKey: "vpnKillSwitchEnabled") }
    }
    @Published var sleepTimer: SleepTimerOption = .off {
        didSet { configureSleepTimer() }
    }
    @Published var sleepTimerEndsAt: Date?

    // MARK: - Refresh & Cache Settings
    @Published var playlistRefreshInterval: PlaylistRefreshInterval = .hours12 {
        didSet { UserDefaults.standard.set(playlistRefreshInterval.rawValue, forKey: "playlistRefreshInterval") }
    }
    @Published var lastPlaylistRefreshDate: Date? {
        didSet {
            if let d = lastPlaylistRefreshDate {
                UserDefaults.standard.set(d.timeIntervalSince1970, forKey: "lastPlaylistRefreshDate")
            }
        }
    }

    // MARK: - Sports Hub State & Settings
    @Published var pinnedTeams: Set<String> = ["Man United"] {
        didSet { UserDefaults.standard.set(Array(pinnedTeams), forKey: "pinnedTeams") }
    }
    @Published var manualChannelOverrides: [String: String] = [:] {
        didSet { UserDefaults.standard.set(manualChannelOverrides, forKey: "manualChannelOverrides") }
    }
    @Published var hideScores: Bool = false {
        didSet { UserDefaults.standard.set(hideScores, forKey: "hideScores") }
    }
    @Published var qualityPriorityEnabled: Bool = true {
        didSet { UserDefaults.standard.set(qualityPriorityEnabled, forKey: "qualityPriorityEnabled") }
    }
    @Published var scoreRefreshInterval: ScoreRefreshInterval = .seconds60 {
        didSet { UserDefaults.standard.set(scoreRefreshInterval.rawValue, forKey: "scoreRefreshInterval") }
    }
    @Published var defaultSportCategory: SportCategory = .soccer {
        didSet { UserDefaults.standard.set(defaultSportCategory.rawValue, forKey: "defaultSportCategory") }
    }
    @Published var favoriteLeagues: [SportLeague] = [.premierLeague, .championsLeague, .nwsl, .nfl, .nba] {
        didSet { saveCodable(favoriteLeagues, key: "favoriteLeagues") }
    }
    @Published var hiddenLeagues: Set<SportLeague> = [] {
        didSet { saveCodable(Array(hiddenLeagues), key: "hiddenLeagues") }
    }
    @Published var scheduledAlertEventIDs: Set<String> = [] {
        didSet { UserDefaults.standard.set(Array(scheduledAlertEventIDs), forKey: "scheduledAlertEventIDs") }
    }

    @Published var selectedLeague: SportLeague = .premierLeague
    @Published var selectedDayOffset: Int = 0
    @Published var sportEvents: [SportEvent] = []
    @Published var standingsGroups: [StandingGroup] = []
    @Published var isLoadingChannels: Bool = false
    @Published var isLoadingSports: Bool = false
    @Published var isLoadingStandings: Bool = false
    @Published var lastError: String?

    // MARK: - Active Playback & Navigation
    @Published var activeChannel: Channel? {
        didSet { applyIdleTimer() }
    }
    @Published var secondaryChannel: Channel?
    @Published var isPlayerExpanded: Bool = false
    @Published var isMultiViewPresented: Bool = false
    @Published var vpnBlockedAlertVisible: Bool = false

    private var sleepTask: Task<Void, Never>?

    init() {
        loadPersistedState()
        channels = PlaylistService.shared.loadCachedChannels()
        Task { await autoRefreshIfNeeded() }
    }

    // MARK: - Filtered Channels & Categories

    var filteredChannels: [Channel] {
        channels.filter { channel in
            if hiddenCategories.contains(channel.group) { return false }
            guard !selectedRegions.isEmpty else { return true }
            let detected = ChannelNameCleaner.detectedRegions(name: channel.name, group: channel.group)
            if !detected.isDisjoint(with: selectedRegions) {
                return true
            }
            if detected.isEmpty && keepUnlabeledAndSports {
                return true
            }
            if keepUnlabeledAndSports && ChannelNameCleaner.isSportsOrEventGroup(channel.group, name: channel.name) {
                return true
            }
            return false
        }
    }

    var favoriteChannels: [Channel] {
        filteredChannels.filter { favoriteChannelIDs.contains($0.id) }
    }

    var recentChannels: [Channel] {
        let lookup = Dictionary(uniqueKeysWithValues: channels.map { ($0.id, $0) })
        return recentChannelIDs.compactMap { lookup[$0] }
    }

    var visibleCategories: [(name: String, count: Int, isPinned: Bool)] {
        let counts = Dictionary(grouping: filteredChannels, by: { $0.group }).mapValues { $0.count }
        let items = counts.map { (name: $0.key, count: $0.value, isPinned: pinnedCategories.contains($0.key)) }
        switch categorySortMode {
        case .pinnedFirst:
            return items.sorted { a, b in
                if a.isPinned != b.isPinned { return a.isPinned }
                return a.name.localizedCaseInsensitiveCompare(b.name) == .orderedAscending
            }
        case .alphabetical:
            return items.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        case .channelCount:
            return items.sorted { a, b in
                if a.count != b.count { return a.count > b.count }
                return a.name.localizedCaseInsensitiveCompare(b.name) == .orderedAscending
            }
        }
    }

    var channelGroups: [String] {
        ["All", "Favorites"] + visibleCategories.map { $0.name }
    }

    func orderedLeagues(for category: SportCategory) -> [SportLeague] {
        let base = SportLeague.allCases.filter { $0.category == category && !hiddenLeagues.contains($0) }
        return base.sorted { a, b in
            let ia = favoriteLeagues.firstIndex(of: a)
            let ib = favoriteLeagues.firstIndex(of: b)
            switch (ia, ib) {
            case let (x?, y?): return x < y
            case (_?, nil): return true
            case (nil, _?): return false
            case (nil, nil): return false
            }
        }
    }

    // MARK: - Playback Controls

    func resolvedEngine(for channel: Channel) -> PlayerEngine {
        switch defaultEngine {
        case .avplayer: return .avplayer
        case .vlc: return .vlc
        case .auto:
            let lower = channel.streamURL.absoluteString.lowercased()
            if lower.hasSuffix(".ts") || lower.contains("mpegts") || proxyConfig.isEnabled {
                return .vlc
            }
            return .avplayer
        }
    }

    func play(_ channel: Channel, expand: Bool = true) {
        VPNMonitor.shared.refresh()
        if vpnKillSwitchEnabled && !VPNMonitor.shared.isConnected {
            vpnBlockedAlertVisible = true
            return
        }
        activeChannel = channel
        recordRecent(channel)
        isPlayerExpanded = expand
    }

    func openInMultiView(secondary channel: Channel) {
        VPNMonitor.shared.refresh()
        if vpnKillSwitchEnabled && !VPNMonitor.shared.isConnected {
            vpnBlockedAlertVisible = true
            return
        }
        if activeChannel == nil {
            activeChannel = channel
        } else {
            secondaryChannel = channel
        }
        recordRecent(channel)
        isMultiViewPresented = true
    }

    private func recordRecent(_ channel: Channel) {
        recentChannelIDs.removeAll { $0 == channel.id }
        recentChannelIDs.insert(channel.id, at: 0)
        if recentChannelIDs.count > 20 {
            recentChannelIDs = Array(recentChannelIDs.prefix(20))
        }
    }

    func toggleFavorite(_ channel: Channel) {
        if favoriteChannelIDs.contains(channel.id) {
            favoriteChannelIDs.remove(channel.id)
        } else {
            favoriteChannelIDs.insert(channel.id)
        }
    }

    func togglePinCategory(_ category: String) {
        if pinnedCategories.contains(category) {
            pinnedCategories.remove(category)
        } else {
            pinnedCategories.insert(category)
        }
    }

    func hideCategory(_ category: String) {
        hiddenCategories.insert(category)
        pinnedCategories.remove(category)
    }

    func unhideCategory(_ category: String) {
        hiddenCategories.remove(category)
    }

    func toggleRegion(_ region: RegionFilter) {
        if selectedRegions.contains(region) {
            selectedRegions.remove(region)
        } else {
            selectedRegions.insert(region)
        }
    }

    func togglePinnedTeam(_ team: String) {
        if pinnedTeams.contains(team) {
            pinnedTeams.remove(team)
        } else {
            pinnedTeams.insert(team)
        }
    }

    func toggleFavoriteLeague(_ league: SportLeague) {
        if let idx = favoriteLeagues.firstIndex(of: league) {
            favoriteLeagues.remove(at: idx)
        } else {
            favoriteLeagues.append(league)
        }
    }

    func toggleHiddenLeague(_ league: SportLeague) {
        if hiddenLeagues.contains(league) {
            hiddenLeagues.remove(league)
        } else {
            hiddenLeagues.insert(league)
            favoriteLeagues.removeAll { $0 == league }
        }
    }

    func setManualOverride(eventID: String, channelID: String) {
        manualChannelOverrides[eventID] = channelID
    }

    func toggleKickoffAlert(for event: SportEvent) async {
        if scheduledAlertEventIDs.contains(event.id) {
            NotificationManager.shared.cancelKickoffAlert(eventID: event.id)
            scheduledAlertEventIDs.remove(event.id)
        } else {
            let ok = await NotificationManager.shared.scheduleKickoffAlert(for: event)
            if ok {
                scheduledAlertEventIDs.insert(event.id)
            }
        }
    }

    // MARK: - Networking

    func autoRefreshIfNeeded() async {
        guard !playlists.isEmpty, playlistRefreshInterval != .manual else { return }
        if channels.isEmpty {
            await refreshAllPlaylists()
            return
        }
        if let last = lastPlaylistRefreshDate {
            let hoursElapsed = Date().timeIntervalSince(last) / 3600.0
            if hoursElapsed >= Double(playlistRefreshInterval.rawValue) {
                await refreshAllPlaylists()
            }
        }
    }

    func refreshAllPlaylists() async {
        let activeProviders = playlists.filter { $0.isEnabled }
        guard !activeProviders.isEmpty else {
            channels = []
            PlaylistService.shared.clearCache()
            return
        }
        isLoadingChannels = true
        lastError = nil
        var loaded: [Channel] = []

        for config in activeProviders {
            do {
                let items = try await PlaylistService.shared.fetchChannels(for: config)
                loaded.append(contentsOf: items)
            } catch {
                lastError = "Failed to load \(config.name): \(error.localizedDescription)"
            }
        }
        channels = loaded
        lastPlaylistRefreshDate = Date()
        PlaylistService.shared.saveCachedChannels(loaded)
        isLoadingChannels = false
    }

    func clearChannelCache() {
        PlaylistService.shared.clearCache()
        channels = []
    }

    func targetDate(for offset: Int? = nil) -> Date {
        let dayOffset = offset ?? selectedDayOffset
        return Calendar.current.date(byAdding: .day, value: dayOffset, to: Date()) ?? Date()
    }

    func refreshSports(for league: SportLeague? = nil, dayOffset: Int? = nil) async {
        let target = league ?? selectedLeague
        let offset = dayOffset ?? selectedDayOffset
        selectedLeague = target
        selectedDayOffset = offset
        isLoadingSports = true
        do {
            let events = try await SportsService.shared.fetchEvents(for: target, date: targetDate(for: offset))
            sportEvents = events.sorted { a, b in
                let aPinned = isEventPinned(a)
                let bPinned = isEventPinned(b)
                if aPinned != bPinned { return aPinned }
                if a.isLive != b.isLive { return a.isLive }
                return a.startTime < b.startTime
            }
        } catch {
            lastError = "Sports refresh failed: \(error.localizedDescription)"
        }
        isLoadingSports = false
    }

    func refreshStandings(for league: SportLeague? = nil) async {
        let target = league ?? selectedLeague
        isLoadingStandings = true
        do {
            standingsGroups = try await SportsService.shared.fetchStandings(for: target)
        } catch {
            standingsGroups = []
        }
        isLoadingStandings = false
    }

    func isEventPinned(_ event: SportEvent) -> Bool {
        pinnedTeams.contains { team in
            event.homeTeam.localizedCaseInsensitiveContains(team) ||
            event.awayTeam.localizedCaseInsensitiveContains(team)
        }
    }

    // MARK: - Sleep Timer & Screen Awake

    private func applyIdleTimer() {
        #if os(iOS)
        UIApplication.shared.isIdleTimerDisabled = keepScreenAwake && (activeChannel != nil || isMultiViewPresented)
        #endif
    }

    private func configureSleepTimer() {
        sleepTask?.cancel()
        guard sleepTimer != .off else {
            sleepTimerEndsAt = nil
            return
        }
        let seconds = TimeInterval(sleepTimer.rawValue * 60)
        sleepTimerEndsAt = Date().addingTimeInterval(seconds)
        sleepTask = Task {
            try? await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
            guard !Task.isCancelled else { return }
            await MainActor.run {
                self.activeChannel = nil
                self.secondaryChannel = nil
                self.isPlayerExpanded = false
                self.isMultiViewPresented = false
                self.sleepTimer = .off
            }
        }
    }

    // MARK: - JSON Backup & Restore

    func exportBackupData() -> Data {
        let payload = AppBackupPayload(
            playlists: playlists,
            favoriteChannelIDs: Array(favoriteChannelIDs),
            pinnedTeams: Array(pinnedTeams),
            manualChannelOverrides: manualChannelOverrides,
            hideScores: hideScores,
            selectedRegions: Array(selectedRegions),
            keepUnlabeledAndSports: keepUnlabeledAndSports,
            pinnedCategories: Array(pinnedCategories),
            hiddenCategories: Array(hiddenCategories),
            cleanChannelNames: cleanChannelNames,
            defaultEngine: defaultEngine,
            bufferPreset: bufferPreset,
            minimizeStalling: minimizeStalling,
            bufferWhilePaused: bufferWhilePaused,
            autoReconnectSeconds: autoReconnectSeconds,
            defaultAspectMode: defaultAspectMode,
            keepScreenAwake: keepScreenAwake,
            externalPlayer: externalPlayer,
            proxyConfig: proxyConfig,
            vpnKillSwitchEnabled: vpnKillSwitchEnabled,
            qualityPriorityEnabled: qualityPriorityEnabled,
            scoreRefreshInterval: scoreRefreshInterval,
            playlistRefreshInterval: playlistRefreshInterval,
            defaultSportCategory: defaultSportCategory.rawValue,
            favoriteLeagues: favoriteLeagues,
            hiddenLeagues: Array(hiddenLeagues)
        )
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return (try? encoder.encode(payload)) ?? Data()
    }

    func importBackupData(_ data: Data) throws {
        let payload = try JSONDecoder().decode(AppBackupPayload.self, from: data)
        playlists = payload.playlists
        favoriteChannelIDs = Set(payload.favoriteChannelIDs)
        pinnedTeams = Set(payload.pinnedTeams)
        manualChannelOverrides = payload.manualChannelOverrides
        hideScores = payload.hideScores
        selectedRegions = Set(payload.selectedRegions)
        keepUnlabeledAndSports = payload.keepUnlabeledAndSports
        pinnedCategories = Set(payload.pinnedCategories)
        hiddenCategories = Set(payload.hiddenCategories)
        cleanChannelNames = payload.cleanChannelNames
        defaultEngine = payload.defaultEngine
        bufferPreset = payload.bufferPreset
        minimizeStalling = payload.minimizeStalling
        bufferWhilePaused = payload.bufferWhilePaused
        autoReconnectSeconds = payload.autoReconnectSeconds
        defaultAspectMode = payload.defaultAspectMode
        keepScreenAwake = payload.keepScreenAwake
        externalPlayer = payload.externalPlayer
        proxyConfig = payload.proxyConfig
        vpnKillSwitchEnabled = payload.vpnKillSwitchEnabled
        qualityPriorityEnabled = payload.qualityPriorityEnabled
        scoreRefreshInterval = payload.scoreRefreshInterval
        playlistRefreshInterval = payload.playlistRefreshInterval
        defaultSportCategory = SportCategory(rawValue: payload.defaultSportCategory) ?? .soccer
        favoriteLeagues = payload.favoriteLeagues
        hiddenLeagues = Set(payload.hiddenLeagues)
    }

    // MARK: - Persistence Helpers

    private func saveCodable<T: Encodable>(_ value: T, key: String) {
        if let data = try? JSONEncoder().encode(value) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }

    private func loadCodable<T: Decodable>(_ type: T.Type, key: String) -> T? {
        guard let data = UserDefaults.standard.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }

    private func loadPersistedState() {
        let ud = UserDefaults.standard
        if let saved = loadCodable([PlaylistConfig].self, key: "playlists") { playlists = saved }
        if let favs = ud.array(forKey: "favoriteChannelIDs") as? [String] { favoriteChannelIDs = Set(favs) }
        if let recents = ud.array(forKey: "recentChannelIDs") as? [String] { recentChannelIDs = recents }
        if let pinnedCats = ud.array(forKey: "pinnedCategories") as? [String] { pinnedCategories = Set(pinnedCats) }
        if let hiddenCats = ud.array(forKey: "hiddenCategories") as? [String] { hiddenCategories = Set(hiddenCats) }
        if let sortRaw = ud.string(forKey: "categorySortMode"), let mode = CategorySortMode(rawValue: sortRaw) {
            categorySortMode = mode
        }
        if let regions = loadCodable([RegionFilter].self, key: "selectedRegions") { selectedRegions = Set(regions) }
        if ud.object(forKey: "keepUnlabeledAndSports") != nil { keepUnlabeledAndSports = ud.bool(forKey: "keepUnlabeledAndSports") }
        if ud.object(forKey: "cleanChannelNames") != nil { cleanChannelNames = ud.bool(forKey: "cleanChannelNames") }

        if let engRaw = ud.string(forKey: "defaultEngine"), let eng = PlayerEngine(rawValue: engRaw) { defaultEngine = eng }
        if ud.object(forKey: "bufferPreset") != nil, let bp = BufferPreset(rawValue: ud.integer(forKey: "bufferPreset")) { bufferPreset = bp }
        if ud.object(forKey: "minimizeStalling") != nil { minimizeStalling = ud.bool(forKey: "minimizeStalling") }
        if ud.object(forKey: "bufferWhilePaused") != nil { bufferWhilePaused = ud.bool(forKey: "bufferWhilePaused") }
        if ud.object(forKey: "autoReconnectSeconds") != nil { autoReconnectSeconds = ud.integer(forKey: "autoReconnectSeconds") }
        if let aspectRaw = ud.string(forKey: "defaultAspectMode"), let aspect = VideoAspectMode(rawValue: aspectRaw) { defaultAspectMode = aspect }
        if ud.object(forKey: "keepScreenAwake") != nil { keepScreenAwake = ud.bool(forKey: "keepScreenAwake") }
        if let extRaw = ud.string(forKey: "externalPlayer"), let ext = ExternalPlayerApp(rawValue: extRaw) { externalPlayer = ext }
        if let proxy = loadCodable(ProxyConfig.self, key: "proxyConfig") { proxyConfig = proxy }
        vpnKillSwitchEnabled = ud.bool(forKey: "vpnKillSwitchEnabled")

        if ud.object(forKey: "playlistRefreshInterval") != nil, let pri = PlaylistRefreshInterval(rawValue: ud.integer(forKey: "playlistRefreshInterval")) {
            playlistRefreshInterval = pri
        }
        let ts = ud.double(forKey: "lastPlaylistRefreshDate")
        if ts > 0 { lastPlaylistRefreshDate = Date(timeIntervalSince1970: ts) }

        if let pinned = ud.array(forKey: "pinnedTeams") as? [String] { pinnedTeams = Set(pinned) }
        if let overrides = ud.dictionary(forKey: "manualChannelOverrides") as? [String: String] { manualChannelOverrides = overrides }
        hideScores = ud.bool(forKey: "hideScores")
        if ud.object(forKey: "qualityPriorityEnabled") != nil { qualityPriorityEnabled = ud.bool(forKey: "qualityPriorityEnabled") }
        if ud.object(forKey: "scoreRefreshInterval") != nil, let sri = ScoreRefreshInterval(rawValue: ud.integer(forKey: "scoreRefreshInterval")) {
            scoreRefreshInterval = sri
        }
        if let catRaw = ud.string(forKey: "defaultSportCategory"), let cat = SportCategory(rawValue: catRaw) {
            defaultSportCategory = cat
        }
        if let favLeagues = loadCodable([SportLeague].self, key: "favoriteLeagues") { favoriteLeagues = favLeagues }
        if let hidLeagues = loadCodable([SportLeague].self, key: "hiddenLeagues") { hiddenLeagues = Set(hidLeagues) }
        if let alerts = ud.array(forKey: "scheduledAlertEventIDs") as? [String] { scheduledAlertEventIDs = Set(alerts) }
    }
}
