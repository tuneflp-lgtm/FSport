import SwiftUI
import Combine

@MainActor
final class AppState: ObservableObject {
    @Published var playlists: [PlaylistConfig] = [] {
        didSet { savePlaylists() }
    }
    @Published var channels: [Channel] = []
    @Published var favoriteChannelIDs: Set<String> = [] {
        didSet { UserDefaults.standard.set(Array(favoriteChannelIDs), forKey: "favoriteChannelIDs") }
    }
    @Published var pinnedTeams: Set<String> = ["Man United"] {
        didSet { UserDefaults.standard.set(Array(pinnedTeams), forKey: "pinnedTeams") }
    }
    @Published var manualChannelOverrides: [String: String] = [:] {
        didSet { UserDefaults.standard.set(manualChannelOverrides, forKey: "manualChannelOverrides") }
    }
    @Published var hideScores: Bool = false {
        didSet { UserDefaults.standard.set(hideScores, forKey: "hideScores") }
    }

    @Published var selectedLeague: SportLeague = .premierLeague
    @Published var sportEvents: [SportEvent] = []
    @Published var isLoadingChannels: Bool = false
    @Published var isLoadingSports: Bool = false
    @Published var lastError: String?

    @Published var activeChannel: Channel?
    @Published var isPlayerExpanded: Bool = false

    init() {
        loadPersistedState()
    }

    var channelGroups: [String] {
        let unique = Set(channels.map { $0.group })
        return ["All", "Favorites"] + unique.sorted()
    }

    func play(_ channel: Channel, expand: Bool = true) {
        activeChannel = channel
        isPlayerExpanded = expand
    }

    func toggleFavorite(_ channel: Channel) {
        if favoriteChannelIDs.contains(channel.id) {
            favoriteChannelIDs.remove(channel.id)
        } else {
            favoriteChannelIDs.insert(channel.id)
        }
    }

    func togglePinnedTeam(_ team: String) {
        if pinnedTeams.contains(team) {
            pinnedTeams.remove(team)
        } else {
            pinnedTeams.insert(team)
        }
    }

    func setManualOverride(eventID: String, channelID: String) {
        manualChannelOverrides[eventID] = channelID
    }

    func refreshAllPlaylists() async {
        guard !playlists.isEmpty else { return }
        isLoadingChannels = true
        lastError = nil
        var loaded: [Channel] = []

        for config in playlists {
            do {
                let items = try await PlaylistService.shared.fetchChannels(for: config)
                loaded.append(contentsOf: items)
            } catch {
                lastError = "Failed to load \(config.name): \(error.localizedDescription)"
            }
        }
        channels = loaded
        isLoadingChannels = false
    }

    func refreshSports(for league: SportLeague? = nil) async {
        let target = league ?? selectedLeague
        selectedLeague = target
        isLoadingSports = true
        do {
            let events = try await SportsService.shared.fetchEvents(for: target)
            // Sort pinned teams & live games to the top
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

    func isEventPinned(_ event: SportEvent) -> Bool {
        pinnedTeams.contains { team in
            event.homeTeam.localizedCaseInsensitiveContains(team) ||
            event.awayTeam.localizedCaseInsensitiveContains(team)
        }
    }

    private func savePlaylists() {
        if let data = try? JSONEncoder().encode(playlists) {
            UserDefaults.standard.set(data, forKey: "playlists")
        }
    }

    private func loadPersistedState() {
        if let data = UserDefaults.standard.data(forKey: "playlists"),
           let saved = try? JSONDecoder().decode([PlaylistConfig].self, from: data) {
            playlists = saved
        }
        if let favs = UserDefaults.standard.array(forKey: "favoriteChannelIDs") as? [String] {
            favoriteChannelIDs = Set(favs)
        }
        if let pinned = UserDefaults.standard.array(forKey: "pinnedTeams") as? [String] {
            pinnedTeams = Set(pinned)
        }
        if let overrides = UserDefaults.standard.dictionary(forKey: "manualChannelOverrides") as? [String: String] {
            manualChannelOverrides = overrides
        }
        hideScores = UserDefaults.standard.bool(forKey: "hideScores")
    }
}
