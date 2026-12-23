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
    @Published var channels: [Channel] = [] {
        didSet { scheduleReindexChannels() }
    }
    @Published var favoriteChannelIDs: Set<String> = [] {
        didSet {
            UserDefaults.standard.set(Array(favoriteChannelIDs), forKey: "favoriteChannelIDs")
            rebuildQuickLists()
        }
    }
    @Published var recentChannelIDs: [String] = [] {
        didSet {
            UserDefaults.standard.set(recentChannelIDs, forKey: "recentChannelIDs")
            rebuildQuickLists()
        }
    }
    @Published var pinnedCategories: Set<String> = [] {
        didSet {
            UserDefaults.standard.set(Array(pinnedCategories), forKey: "pinnedCategories")
            scheduleFilterAndMatch()
        }
    }
    @Published var hiddenCategories: Set<String> = [] {
        didSet {
            UserDefaults.standard.set(Array(hiddenCategories), forKey: "hiddenCategories")
            scheduleFilterAndMatch()
        }
    }
    @Published var categorySortMode: CategorySortMode = .pinnedFirst {
        didSet {
            UserDefaults.standard.set(categorySortMode.rawValue, forKey: "categorySortMode")
            scheduleFilterAndMatch()
        }
    }

    // MARK: - Appearance & Theme Settings (v7)
    @Published var appTheme: AppTheme = .nuvioPure {
        didSet { UserDefaults.standard.set(appTheme.rawValue, forKey: "appTheme") }
    }
    @Published var cardGradientStyle: CardGradientStyle = .teamColors {
        didSet { UserDefaults.standard.set(cardGradientStyle.rawValue, forKey: "cardGradientStyle") }
    }

    // MARK: - Precomputed Fast Projections (Computed Off-Main-Thread — Zero UI Lag)
    @Published private(set) var filteredChannels: [Channel] = []
    @Published private(set) var favoriteChannels: [Channel] = []
    @Published private(set) var recentChannels: [Channel] = []
    @Published private(set) var visibleCategories: [(name: String, count: Int, isPinned: Bool)] = []
    @Published private(set) var visibleCategorySummaries: [CategorySummary] = []
    @Published private(set) var channelsByGroup: [String: [Channel]] = [:]
    @Published private(set) var leagueNetworks: [Channel] = []
    @Published private(set) var matchedChannelsByEventID: [String: [Channel]] = [:]
    @Published private(set) var matchedDetailsByEventID: [String: [MatchedChannel]] = [:]
    @Published private(set) var cleanNameCache: [String: String] = [:]
    @Published private(set) var qualityBadgesCache: [String: [String]] = [:]

    private var indexedAllChannels: [IndexedChannel] = []
    private var indexedFilteredChannels: [IndexedChannel] = []
    private var indexedSportsChannels: [IndexedChannel] = []
    private var channelsByID: [String: Channel] = [:]
    private var reindexTask: Task<Void, Never>?
    private var filterTask: Task<Void, Never>?
    private var matchTask: Task<Void, Never>?

    // MARK: - Language & Country Filtering (5 Default Regions Pre-Enabled)
    @Published var selectedRegions: Set<RegionFilter> = [.us, .uk, .ca, .english, .es] {
        didSet {
            saveCodable(Array(selectedRegions), key: "selectedRegions")
            scheduleFilterAndMatch()
        }
    }
    @Published var keepUnlabeledAndSports: Bool = true {
        didSet {
            UserDefaults.standard.set(keepUnlabeledAndSports, forKey: "keepUnlabeledAndSports")
            scheduleFilterAndMatch()
        }
    }
    @Published var cleanChannelNames: Bool = true {
        didSet { UserDefaults.standard.set(cleanChannelNames, forKey: "cleanChannelNames") }
    }

    // MARK: - Pure AVPlayer Playback, Buffer & Chromecast Settings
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
        didSet {
            UserDefaults.standard.set(defaultAspectMode.rawValue, forKey: "defaultAspectMode")
            PlaybackController.shared.setAspectMode(defaultAspectMode)
        }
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
    @Published var useLocalCastRelay: Bool = false {
        didSet { UserDefaults.standard.set(useLocalCastRelay, forKey: "useLocalCastRelay") }
    }
    @Published var streamQualityCap: StreamQualityCap = .max {
        didSet { UserDefaults.standard.set(streamQualityCap.rawValue, forKey: "streamQualityCap") }
    }
    @Published var maxCacheSizeMB: Int = 500 {
        didSet {
            UserDefaults.standard.set(maxCacheSizeMB, forKey: "maxCacheSizeMB")
            RemoteImageCache.shared.pruneIfNeeded(maxMB: maxCacheSizeMB)
        }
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
        didSet {
            UserDefaults.standard.set(manualChannelOverrides, forKey: "manualChannelOverrides")
            scheduleEventMatching()
        }
    }
    @Published var hideScores: Bool = false {
        didSet { UserDefaults.standard.set(hideScores, forKey: "hideScores") }
    }
    @Published var qualityPriorityEnabled: Bool = true {
        didSet {
            UserDefaults.standard.set(qualityPriorityEnabled, forKey: "qualityPriorityEnabled")
            scheduleFilterAndMatch()
        }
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
    @Published var pinnedTeamsOrder: [String] = ["Man United"] {
        didSet { UserDefaults.standard.set(pinnedTeamsOrder, forKey: "pinnedTeamsOrder") }
    }
    @Published var excludedTitles: [String] = [] {
        didSet { UserDefaults.standard.set(excludedTitles, forKey: "excludedTitles") }
    }
    @Published var manualNetworkOverrides: [String: String] = [:] {
        didSet { UserDefaults.standard.set(manualNetworkOverrides, forKey: "manualNetworkOverrides") }
    }
    @Published var teamLogoCache: [String: String] = [:] {
        didSet { UserDefaults.standard.set(teamLogoCache, forKey: "teamLogoCache") }
    }
    @Published var teamLeagueCache: [String: String] = [:] {
        didSet { UserDefaults.standard.set(teamLeagueCache, forKey: "teamLeagueCache") }
    }
    @Published var allEventsBoard: [SportEvent] = [] {
        didSet {
            cacheTeamMetadata(from: allEventsBoard)
            scheduleEventMatching()
        }
    }
    @Published var isLoadingAllEventsBoard: Bool = false

    @Published var selectedLeague: SportLeague = .premierLeague
    @Published var selectedDayOffset: Int = 0
    @Published var sportEvents: [SportEvent] = [] {
        didSet {
            cacheTeamMetadata(from: sportEvents)
            scheduleEventMatching()
        }
    }
    @Published var allFavoriteEvents: [SportEvent] = [] {
        didSet {
            cacheTeamMetadata(from: allFavoriteEvents)
            scheduleEventMatching()
        }
    }
    @Published var standingsGroups: [StandingGroup] = []
    @Published var isLoadingChannels: Bool = false
    @Published var isLoadingSports: Bool = false
    @Published var isLoadingMySports: Bool = false
    @Published var isLoadingStandings: Bool = false
    @Published var lastError: String?

    // MARK: - Active Playback, Backup Feeds & 4-Screen Quad Multi-View
    @Published var activeChannel: Channel? {
        didSet {
            multiViewChannels[0] = activeChannel
            applyIdleTimer()
            if activeChannel == nil {
                PlaybackController.shared.stop()
            }
        }
    }
    @Published var secondaryChannel: Channel? {
        didSet { multiViewChannels[1] = secondaryChannel }
    }
    @Published var multiViewChannels: [Channel?] = [nil, nil, nil, nil]
    @Published var activeEvent: SportEvent?
    @Published var activeEventFeeds: [Channel] = []
    @Published var isPlayerExpanded: Bool = false
    @Published var isInAppPiP: Bool = false
    @Published var isMultiViewPresented: Bool = false
    @Published var isSettingsPresented: Bool = false
    @Published var toastMessage: String? = nil
    private var toastTask: Task<Void, Never>?

    private var sleepTask: Task<Void, Never>?

    init() {
        loadPersistedState()
        Task {
            let cached = await PlaylistService.shared.loadCachedChannels()
            if !cached.isEmpty {
                self.channels = cached
            }
            await autoRefreshIfNeeded()
        }
    }

    // MARK: - Fast Display Helpers (O(1) Lookup)

    func displayName(for channel: Channel) -> String {
        guard cleanChannelNames else { return channel.name }
        return cleanNameCache[channel.id] ?? channel.name
    }

    func qualityBadges(for channel: Channel) -> [String] {
        qualityBadgesCache[channel.id] ?? []
    }

    func matchedChannels(for event: SportEvent) -> [Channel] {
        matchedChannelsByEventID[event.id] ?? []
    }

    func matchedDetails(for event: SportEvent) -> [MatchedChannel] {
        matchedDetailsByEventID[event.id] ?? []
    }

    var allKnownEvents: [SportEvent] {
        var seen = Set<String>()
        var combined: [SportEvent] = []
        for ev in allFavoriteEvents + allEventsBoard + sportEvents {
            if seen.insert(ev.id).inserted {
                combined.append(ev)
            }
        }
        return combined
    }

    // MARK: - Background Channel Indexing, Filtering & Event Matching

    private func scheduleReindexChannels() {
        reindexTask?.cancel()
        let rawChannels = channels
        reindexTask = Task {
            let result = await Task.detached(priority: .userInitiated) { () -> ([IndexedChannel], [String: Channel], [String: String], [String: [String]]) in
                var indexed: [IndexedChannel] = []
                indexed.reserveCapacity(rawChannels.count)
                var byID: [String: Channel] = [:]
                byID.reserveCapacity(rawChannels.count)
                var cleanMap: [String: String] = [:]
                cleanMap.reserveCapacity(rawChannels.count)
                var badgeMap: [String: [String]] = [:]
                badgeMap.reserveCapacity(rawChannels.count)

                for ch in rawChannels {
                    if byID[ch.id] != nil { continue }
                    byID[ch.id] = ch
                    let clean = ChannelNameCleaner.cleanedName(ch.name)
                    let badges = ChannelNameCleaner.qualityBadges(for: ch.name)
                    let qScore = ChannelNameCleaner.qualityScore(for: ch.name)
                    let regions = ChannelNameCleaner.detectedRegions(name: ch.name, group: ch.group)
                    let isSports = ChannelNameCleaner.isSportsOrEventGroup(ch.group, name: ch.name)
                    let hay = "\(ch.name) \(ch.group) \(ch.nowPlaying ?? "")".lowercased()

                    cleanMap[ch.id] = clean
                    if !badges.isEmpty { badgeMap[ch.id] = badges }

                    let toks = ChannelMatcher.tokenize(hay)
                    indexed.append(
                        IndexedChannel(
                            channel: ch,
                            cleanName: clean,
                            qualityBadges: badges,
                            qualityScore: qScore,
                            regions: regions,
                            isSportsOrEvent: isSports,
                            haystackLower: hay,
                            tokens: toks
                        )
                    )
                }
                return (indexed, byID, cleanMap, badgeMap)
            }.value

            guard !Task.isCancelled else { return }
            self.indexedAllChannels = result.0
            self.channelsByID = result.1
            self.cleanNameCache = result.2
            self.qualityBadgesCache = result.3
            self.scheduleFilterAndMatch()
        }
    }

    private func scheduleFilterAndMatch() {
        filterTask?.cancel()
        let allIndexed = indexedAllChannels
        let hidden = hiddenCategories
        let pinned = pinnedCategories
        let regions = selectedRegions
        let keepUnlabeled = keepUnlabeledAndSports
        let sortMode = categorySortMode
        let prioritizeQ = qualityPriorityEnabled

        filterTask = Task {
            let result = await Task.detached(priority: .userInitiated) { () -> ([IndexedChannel], [IndexedChannel], [Channel], [String: [Channel]], [(name: String, count: Int, isPinned: Bool)], [CategorySummary], [Channel]) in
                var filteredIdx: [IndexedChannel] = []
                filteredIdx.reserveCapacity(allIndexed.count)
                var sportsIdx: [IndexedChannel] = []
                var byGroup: [String: [Channel]] = [:]
                var counts: [String: Int] = [:]
                var previewLogos: [String: [URL]] = [:]

                // Broadcast networks that carry live games even outside "Sports" groups
                let broadcastHints = ["abc", "cbs", "nbc", "fox", "tnt", "tbs", "usa", "ion", "espn", "sky", "dazn", "bein", "tsn", "sportsnet", "prime", "peacock", "paramount", "movistar", "tudn", "univision", "telemundo", "bbc", "itv", "premier"]

                for item in allIndexed {
                    let group = item.channel.group
                    if hidden.contains(group) { continue }
                    if !regions.isEmpty {
                        let matchesRegion = !item.regions.isDisjoint(with: regions)
                        let allowUnlabeled = keepUnlabeled && (item.regions.isEmpty || item.isSportsOrEvent)
                        if !matchesRegion && !allowUnlabeled { continue }
                    }
                    filteredIdx.append(item)
                    byGroup[group, default: []].append(item.channel)
                    counts[group, default: 0] += 1

                    if item.isSportsOrEvent || broadcastHints.contains(where: { item.tokens.contains($0) }) {
                        sportsIdx.append(item)
                    }

                    if let logo = item.channel.logoURL {
                        var arr = previewLogos[group] ?? []
                        if arr.count < 4 && !arr.contains(logo) {
                            arr.append(logo)
                            previewLogos[group] = arr
                        }
                    }
                }

                let rawFiltered = filteredIdx.map { $0.channel }
                let cats = counts.map { (name: $0.key, count: $0.value, isPinned: pinned.contains($0.key)) }
                let sortedCats: [(name: String, count: Int, isPinned: Bool)]
                switch sortMode {
                case .pinnedFirst:
                    sortedCats = cats.sorted { a, b in
                        if a.isPinned != b.isPinned { return a.isPinned }
                        return a.name.localizedCaseInsensitiveCompare(b.name) == .orderedAscending
                    }
                case .alphabetical:
                    sortedCats = cats.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
                case .channelCount:
                    sortedCats = cats.sorted { a, b in
                        if a.count != b.count { return a.count > b.count }
                        return a.name.localizedCaseInsensitiveCompare(b.name) == .orderedAscending
                    }
                }

                let summaries = sortedCats.map { item in
                    CategorySummary(
                        name: item.name,
                        count: item.count,
                        isPinned: item.isPinned,
                        previewLogoURLs: previewLogos[item.name] ?? []
                    )
                }

                let sportsPool = sportsIdx.isEmpty ? filteredIdx : sportsIdx
                let networks = ChannelMatcher.detectLeagueNetworks(from: sportsPool, prioritizeQuality: prioritizeQ)
                return (filteredIdx, sportsPool, rawFiltered, byGroup, sortedCats, summaries, networks)
            }.value

            guard !Task.isCancelled else { return }
            self.indexedFilteredChannels = result.0
            self.indexedSportsChannels = result.1
            self.filteredChannels = result.2
            self.channelsByGroup = result.3
            self.visibleCategories = result.4
            self.visibleCategorySummaries = result.5
            self.leagueNetworks = result.6
            self.rebuildQuickLists()
            self.scheduleEventMatching()
        }
    }

    private func rebuildQuickLists() {
        let favs = favoriteChannelIDs
        favoriteChannels = filteredChannels.filter { favs.contains($0.id) }
        recentChannels = recentChannelIDs.compactMap { channelsByID[$0] }
    }

    private func scheduleEventMatching() {
        matchTask?.cancel()
        let events = allKnownEvents
        let indexed = indexedSportsChannels.isEmpty ? indexedFilteredChannels : indexedSportsChannels
        let overrides = manualChannelOverrides
        let regions = selectedRegions
        let prioritizeQ = qualityPriorityEnabled

        guard !events.isEmpty, !indexed.isEmpty else {
            matchedChannelsByEventID = [:]
            matchedDetailsByEventID = [:]
            return
        }

        matchTask = Task {
            let detailMap = await Task.detached(priority: .userInitiated) { () -> [String: [MatchedChannel]] in
                var out: [String: [MatchedChannel]] = [:]
                out.reserveCapacity(events.count)
                for ev in events {
                    if Task.isCancelled { return [:] }
                    out[ev.id] = ChannelMatcher.matchChannelsDetailed(
                        for: ev,
                        from: indexed,
                        manualOverrideID: overrides[ev.id],
                        preferredRegions: regions,
                        prioritizeQuality: prioritizeQ
                    )
                }
                return out
            }.value

            guard !Task.isCancelled else { return }
            self.matchedDetailsByEventID = detailMap
            self.matchedChannelsByEventID = detailMap.mapValues { $0.map { $0.channel } }
            if let currentEvent = self.activeEvent, let updated = self.matchedChannelsByEventID[currentEvent.id] {
                self.activeEventFeeds = updated
            }
        }
    }

    func searchChannelsAsync(query: String, limit: Int = 60) async -> [Channel] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !trimmed.isEmpty else { return [] }
        let indexed = indexedFilteredChannels
        return await Task.detached(priority: .userInitiated) {
            var hits: [Channel] = []
            hits.reserveCapacity(min(limit, 60))
            for item in indexed {
                if item.haystackLower.contains(trimmed) {
                    hits.append(item.channel)
                    if hits.count >= limit { break }
                }
            }
            return hits
        }.value
    }

    /// Multi-category Discover query (Genre OR exact Playlist Group + Quality + Playlist filter)
    func discoverChannelsAsync(
        genre: DiscoverGenre,
        selectedGroup: String?,
        quality: DiscoverQualityFilter,
        playlistID: String?,
        limit: Int = 90
    ) async -> [Channel] {
        let indexed = indexedFilteredChannels
        let favs = favoriteChannelIDs
        let keywords = genre.keywords
        return await Task.detached(priority: .userInitiated) {
            var hits: [Channel] = []
            hits.reserveCapacity(min(limit, 90))
            for item in indexed {
                if let playlistID, item.channel.playlistID != playlistID {
                    continue
                }
                if let selectedGroup {
                    if item.channel.group != selectedGroup { continue }
                } else if genre != .all {
                    if !keywords.contains(where: { item.haystackLower.contains($0) }) {
                        continue
                    }
                }
                switch quality {
                case .all:
                    break
                case .uhd4k:
                    if !item.qualityBadges.contains("4K") { continue }
                case .fhd60:
                    let hasHigh = item.qualityBadges.contains("FHD") || item.qualityBadges.contains("4K") || item.qualityBadges.contains("60FPS")
                    if !hasHigh { continue }
                case .savedOnly:
                    if !favs.contains(item.channel.id) { continue }
                }
                hits.append(item.channel)
                if hits.count >= limit { break }
            }
            return hits
        }.value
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

    // MARK: - Playback Controls (Shared Persistent AVPlayer Session + Chromecast)

    func play(_ channel: Channel, expand: Bool = true, forEvent event: SportEvent? = nil) {
        activeChannel = channel
        if let event {
            activeEvent = event
            var feeds = matchedChannels(for: event)
            if !feeds.contains(where: { $0.id == channel.id }) {
                feeds.insert(channel, at: 0)
            }
            activeEventFeeds = feeds
        } else {
            activeEvent = nil
            activeEventFeeds = []
        }
        recordRecent(channel)
        isInAppPiP = false
        isPlayerExpanded = expand

        // Load into the single persistent AVPlayer (zero re-buffer on PiP/fullscreen transitions)
        PlaybackController.shared.load(
            channel: channel,
            bufferSeconds: Double(bufferPreset.rawValue),
            minimizeStalling: minimizeStalling,
            bufferWhilePaused: bufferWhilePaused,
            autoReconnectSeconds: autoReconnectSeconds,
            aspectMode: defaultAspectMode,
            qualityCap: streamQualityCap
        )

        // If connected to Chromecast, also send the stream to the TV
        if CastManager.shared.isConnected {
            CastManager.shared.cast(
                channel: channel,
                displayName: displayName(for: channel),
                useLocalRelay: useLocalCastRelay
            )
            showToast("Casting to \(CastManager.shared.connectedDeviceName ?? "TV")")
        }
    }

    func openInMultiView(secondary channel: Channel) {
        if activeChannel == nil {
            activeChannel = channel
        } else if secondaryChannel == nil {
            secondaryChannel = channel
        } else if multiViewChannels[2] == nil {
            multiViewChannels[2] = channel
        } else {
            multiViewChannels[3] = channel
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

    // MARK: - Floating Toast Feedback

    func showToast(_ message: String) {
        toastTask?.cancel()
        withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
            toastMessage = message
        }
        toastTask = Task {
            try? await Task.sleep(nanoseconds: 2_000_000_000)
            guard !Task.isCancelled else { return }
            await MainActor.run {
                withAnimation(.easeOut(duration: 0.25)) {
                    self.toastMessage = nil
                }
            }
        }
    }

    func toggleFavorite(_ channel: Channel) {
        HapticsManager.light()
        if favoriteChannelIDs.contains(channel.id) {
            favoriteChannelIDs.remove(channel.id)
            showToast("Removed from Library")
        } else {
            favoriteChannelIDs.insert(channel.id)
            showToast("Saved to Library")
        }
    }

    func togglePinCategory(_ category: String) {
        HapticsManager.light()
        if pinnedCategories.contains(category) {
            pinnedCategories.remove(category)
            showToast("Unpinned group")
        } else {
            pinnedCategories.insert(category)
            showToast("Pinned group to top")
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

    func togglePinnedTeam(_ team: String, logoURL: URL? = nil, leagueName: String? = nil) {
        if pinnedTeams.contains(team) {
            pinnedTeams.remove(team)
            pinnedTeamsOrder.removeAll { $0.caseInsensitiveCompare(team) == .orderedSame }
        } else {
            pinnedTeams.insert(team)
            if !pinnedTeamsOrder.contains(where: { $0.caseInsensitiveCompare(team) == .orderedSame }) {
                pinnedTeamsOrder.append(team)
            }
            if let logoURL { teamLogoCache[team.lowercased()] = logoURL.absoluteString }
            if let leagueName { teamLeagueCache[team.lowercased()] = leagueName }
        }
    }

    func movePinnedTeam(_ team: String, up: Bool) {
        guard let idx = pinnedTeamsOrder.firstIndex(of: team) else { return }
        let target = up ? idx - 1 : idx + 1
        guard target >= 0 && target < pinnedTeamsOrder.count else { return }
        pinnedTeamsOrder.swapAt(idx, target)
    }

    func moveFavoriteLeague(_ league: SportLeague, up: Bool) {
        guard let idx = favoriteLeagues.firstIndex(of: league) else { return }
        let target = up ? idx - 1 : idx + 1
        guard target >= 0 && target < favoriteLeagues.count else { return }
        favoriteLeagues.swapAt(idx, target)
    }

    func addExcludedTitle(_ keyword: String) {
        let trimmed = keyword.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        if !excludedTitles.contains(where: { $0.caseInsensitiveCompare(trimmed) == .orderedSame }) {
            excludedTitles.append(trimmed)
        }
    }

    func removeExcludedTitle(_ keyword: String) {
        excludedTitles.removeAll { $0 == keyword }
    }

    func isEventExcluded(_ event: SportEvent) -> Bool {
        guard !excludedTitles.isEmpty else { return false }
        let hay = "\(event.title) \(event.awayTeam) \(event.homeTeam) \(event.league.displayName)".lowercased()
        return excludedTitles.contains { hay.contains($0.lowercased()) }
    }

    func setManualNetworkOverride(networkID: String, channelID: String?) {
        if let channelID {
            manualNetworkOverrides[networkID] = channelID
        } else {
            manualNetworkOverrides.removeValue(forKey: networkID)
        }
    }

    func matchedChannels(forNetwork def: SportsNetworkDefinition) -> [Channel] {
        var results: [Channel] = []
        if let overrideID = manualNetworkOverrides[def.id],
           let ch = channelsByID[overrideID] {
            results.append(ch)
        }
        let phrases = def.matchPhrases
        let auto = indexedFilteredChannels.filter { item in
            if results.contains(where: { $0.id == item.channel.id }) { return false }
            let hay = item.haystackLower
            return phrases.contains { hay.contains($0) }
        }
        let sorted = qualityPriorityEnabled
            ? auto.sorted { $0.qualityScore > $1.qualityScore }
            : auto
        results.append(contentsOf: sorted.map { $0.channel })
        return results
    }

    func cachedLogoURL(forTeam team: String) -> URL? {
        if let str = teamLogoCache[team.lowercased()], let url = URL(string: str) {
            return url
        }
        for (k, v) in teamLogoCache where k.contains(team.lowercased()) || team.lowercased().contains(k) {
            if let url = URL(string: v) { return url }
        }
        return nil
    }

    func cachedLeagueName(forTeam team: String) -> String {
        if let name = teamLeagueCache[team.lowercased()], !name.isEmpty { return name }
        for (k, v) in teamLeagueCache where k.contains(team.lowercased()) || team.lowercased().contains(k) {
            if !v.isEmpty { return v }
        }
        return "Followed Team"
    }

    private func cacheTeamMetadata(from events: [SportEvent]) {
        var logoUpdates: [String: String] = [:]
        var leagueUpdates: [String: String] = [:]
        for ev in events {
            if let url = ev.homeLogo?.absoluteString {
                logoUpdates[ev.homeTeam.lowercased()] = url
                logoUpdates[ev.homeFullName.lowercased()] = url
            }
            if let url = ev.awayLogo?.absoluteString {
                logoUpdates[ev.awayTeam.lowercased()] = url
                logoUpdates[ev.awayFullName.lowercased()] = url
            }
            leagueUpdates[ev.homeTeam.lowercased()] = ev.league.displayName
            leagueUpdates[ev.awayTeam.lowercased()] = ev.league.displayName
        }
        if !logoUpdates.isEmpty {
            for (k, v) in logoUpdates where teamLogoCache[k] != v {
                teamLogoCache[k] = v
            }
        }
        if !leagueUpdates.isEmpty {
            for (k, v) in leagueUpdates where teamLeagueCache[k] != v {
                teamLeagueCache[k] = v
            }
        }
    }

    func refreshAllEventsBoard(dayOffset: Int? = nil) async {
        let offset = dayOffset ?? selectedDayOffset
        selectedDayOffset = offset
        let coreLeagues: [SportLeague] = [
            .nfl, .collegeFootball, .nba, .mensCollegeBasketball, .nhl, .mlb,
            .premierLeague, .championsLeague, .laLiga, .serieA, .bundesliga, .mls, .nwsl, .ufc, .f1
        ]
        var merged = coreLeagues
        for fav in favoriteLeagues where !merged.contains(fav) {
            merged.append(fav)
        }
        let target = merged.filter { !hiddenLeagues.contains($0) }
        isLoadingAllEventsBoard = true
        let events = await SportsService.shared.fetchEventsAcrossLeagues(target, date: targetDate(for: offset))
        allEventsBoard = sortEvents(events)
        isLoadingAllEventsBoard = false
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
        HapticsManager.light()
        if scheduledAlertEventIDs.contains(event.id) {
            NotificationManager.shared.cancelKickoffAlert(eventID: event.id)
            scheduledAlertEventIDs.remove(event.id)
            showToast("Kickoff reminder removed")
        } else {
            let ok = await NotificationManager.shared.scheduleKickoffAlert(for: event)
            if ok {
                scheduledAlertEventIDs.insert(event.id)
                showToast("Reminder set (10m before kickoff)")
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
        var firstError: String? = nil

        await withTaskGroup(of: (String, Result<[Channel], Error>).self) { group in
            for config in activeProviders {
                group.addTask {
                    do {
                        let items = try await PlaylistService.shared.fetchChannels(for: config)
                        return (config.name, .success(items))
                    } catch {
                        return (config.name, .failure(error))
                    }
                }
            }
            for await (name, res) in group {
                switch res {
                case .success(let items):
                    loaded.append(contentsOf: items)
                case .failure(let err):
                    if firstError == nil {
                        firstError = "Failed to load \(name): \(err.localizedDescription)"
                    }
                }
            }
        }
        if let firstError { lastError = firstError }
        let deduped = PlaylistService.deduplicate(loaded)
        channels = deduped
        lastPlaylistRefreshDate = Date()
        PlaylistService.shared.saveCachedChannels(deduped)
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
            sportEvents = sortEvents(events)
        } catch {
            lastError = "Sports refresh failed: \(error.localizedDescription)"
        }
        isLoadingSports = false
    }

    func refreshMySportsAcrossLeagues(dayOffset: Int? = nil) async {
        let offset = dayOffset ?? selectedDayOffset
        selectedDayOffset = offset
        let targetLeagues = favoriteLeagues.isEmpty
            ? [SportLeague.premierLeague, .championsLeague, .nwsl, .nfl, .nba]
            : favoriteLeagues
        isLoadingMySports = true
        let events = await SportsService.shared.fetchEventsAcrossLeagues(targetLeagues, date: targetDate(for: offset))
        allFavoriteEvents = sortEvents(events)
        isLoadingMySports = false
    }

    private func sortEvents(_ events: [SportEvent]) -> [SportEvent] {
        events.sorted { a, b in
            let aPinned = isEventPinned(a)
            let bPinned = isEventPinned(b)
            if aPinned != bPinned { return aPinned }
            if a.isLive != b.isLive { return a.isLive }
            return a.startTime < b.startTime
        }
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
            event.awayTeam.localizedCaseInsensitiveContains(team) ||
            event.homeFullName.localizedCaseInsensitiveContains(team) ||
            event.awayFullName.localizedCaseInsensitiveContains(team)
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
                self.multiViewChannels = [nil, nil, nil, nil]
                self.isPlayerExpanded = false
                self.isInAppPiP = false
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
            bufferPreset: bufferPreset,
            minimizeStalling: minimizeStalling,
            bufferWhilePaused: bufferWhilePaused,
            autoReconnectSeconds: autoReconnectSeconds,
            defaultAspectMode: defaultAspectMode,
            keepScreenAwake: keepScreenAwake,
            externalPlayer: externalPlayer,
            qualityPriorityEnabled: qualityPriorityEnabled,
            scoreRefreshInterval: scoreRefreshInterval,
            playlistRefreshInterval: playlistRefreshInterval,
            defaultSportCategory: defaultSportCategory.rawValue,
            favoriteLeagues: favoriteLeagues,
            hiddenLeagues: Array(hiddenLeagues),
            appTheme: appTheme,
            cardGradientStyle: cardGradientStyle,
            useLocalCastRelay: useLocalCastRelay,
            excludedTitles: excludedTitles,
            manualNetworkOverrides: manualNetworkOverrides,
            streamQualityCap: streamQualityCap,
            maxCacheSizeMB: maxCacheSizeMB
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
        bufferPreset = payload.bufferPreset
        minimizeStalling = payload.minimizeStalling
        bufferWhilePaused = payload.bufferWhilePaused
        autoReconnectSeconds = payload.autoReconnectSeconds
        defaultAspectMode = payload.defaultAspectMode
        keepScreenAwake = payload.keepScreenAwake
        externalPlayer = payload.externalPlayer
        qualityPriorityEnabled = payload.qualityPriorityEnabled
        scoreRefreshInterval = payload.scoreRefreshInterval
        playlistRefreshInterval = payload.playlistRefreshInterval
        defaultSportCategory = SportCategory(rawValue: payload.defaultSportCategory) ?? .soccer
        favoriteLeagues = payload.favoriteLeagues
        hiddenLeagues = Set(payload.hiddenLeagues)
        if let theme = payload.appTheme { appTheme = theme }
        if let grad = payload.cardGradientStyle { cardGradientStyle = grad }
        if let relay = payload.useLocalCastRelay { useLocalCastRelay = relay }
        if let excl = payload.excludedTitles { excludedTitles = excl }
        if let netOv = payload.manualNetworkOverrides { manualNetworkOverrides = netOv }
        if let cap = payload.streamQualityCap { streamQualityCap = cap }
        if let maxMB = payload.maxCacheSizeMB { maxCacheSizeMB = maxMB }
        pinnedTeamsOrder = Array(pinnedTeams).sorted()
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
        if let themeRaw = ud.string(forKey: "appTheme"), let theme = AppTheme(rawValue: themeRaw) {
            appTheme = theme
        }
        if let gradRaw = ud.string(forKey: "cardGradientStyle"), let style = CardGradientStyle(rawValue: gradRaw) {
            cardGradientStyle = style
        }
        if let regions = loadCodable([RegionFilter].self, key: "selectedRegions") {
            selectedRegions = Set(regions)
        } else {
            selectedRegions = [.us, .uk, .ca, .english, .es]
        }
        if ud.object(forKey: "keepUnlabeledAndSports") != nil { keepUnlabeledAndSports = ud.bool(forKey: "keepUnlabeledAndSports") }
        if ud.object(forKey: "cleanChannelNames") != nil { cleanChannelNames = ud.bool(forKey: "cleanChannelNames") }

        if ud.object(forKey: "bufferPreset") != nil, let bp = BufferPreset(rawValue: ud.integer(forKey: "bufferPreset")) { bufferPreset = bp }
        if ud.object(forKey: "minimizeStalling") != nil { minimizeStalling = ud.bool(forKey: "minimizeStalling") }
        if ud.object(forKey: "bufferWhilePaused") != nil { bufferWhilePaused = ud.bool(forKey: "bufferWhilePaused") }
        if ud.object(forKey: "autoReconnectSeconds") != nil { autoReconnectSeconds = ud.integer(forKey: "autoReconnectSeconds") }
        if let aspectRaw = ud.string(forKey: "defaultAspectMode"), let aspect = VideoAspectMode(rawValue: aspectRaw) { defaultAspectMode = aspect }
        if ud.object(forKey: "keepScreenAwake") != nil { keepScreenAwake = ud.bool(forKey: "keepScreenAwake") }
        if let extRaw = ud.string(forKey: "externalPlayer"), let ext = ExternalPlayerApp(rawValue: extRaw) { externalPlayer = ext }
        useLocalCastRelay = ud.bool(forKey: "useLocalCastRelay")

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
        if let order = ud.array(forKey: "pinnedTeamsOrder") as? [String] {
            pinnedTeamsOrder = order.filter { pinnedTeams.contains($0) }
            for t in pinnedTeams where !pinnedTeamsOrder.contains(t) { pinnedTeamsOrder.append(t) }
        } else {
            pinnedTeamsOrder = Array(pinnedTeams).sorted()
        }
        if let excl = ud.array(forKey: "excludedTitles") as? [String] { excludedTitles = excl }
        if let netOv = ud.dictionary(forKey: "manualNetworkOverrides") as? [String: String] { manualNetworkOverrides = netOv }
        if let tLogos = ud.dictionary(forKey: "teamLogoCache") as? [String: String] { teamLogoCache = tLogos }
        if let tLeagues = ud.dictionary(forKey: "teamLeagueCache") as? [String: String] { teamLeagueCache = tLeagues }
        if let capRaw = ud.string(forKey: "streamQualityCap"), let cap = StreamQualityCap(rawValue: capRaw) { streamQualityCap = cap }
        let savedMaxMB = ud.integer(forKey: "maxCacheSizeMB")
        if savedMaxMB > 0 { maxCacheSizeMB = savedMaxMB }
        RemoteImageCache.shared.pruneIfNeeded(maxMB: maxCacheSizeMB)
    }

    func storageSummaryText() -> String {
        let logoMB = Double(RemoteImageCache.shared.diskCacheBytes()) / (1024 * 1024)
        let dbMB = Double(PlaylistService.shared.cacheSizeBytes()) / (1024 * 1024)
        let urlMB = Double(URLCache.shared.currentDiskUsage) / (1024 * 1024)
        return String(format: "Logos: %.1f MB • Channels: %.1f MB • HTTP: %.1f MB", logoMB, dbMB, urlMB)
    }

    func clearLogoDiskCache() {
        RemoteImageCache.shared.clearDiskCache()
        showToast("Logo disk cache cleared")
    }
}
