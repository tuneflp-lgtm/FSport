import SwiftUI

struct SearchView: View {
    @EnvironmentObject var appState: AppState
    @State private var query: String = ""
    @State private var matchingChannels: [Channel] = []

    // 3 Real Stackable Discover Dropdown Filters
    @State private var selectedGenre: DiscoverGenre = .sports
    @State private var selectedGroupName: String? = nil
    @State private var selectedQuality: DiscoverQualityFilter = .all
    @State private var selectedPlaylistID: String? = nil
    @State private var discoverChannels: [Channel] = []

    @State private var selectedEvent: SportEvent?

    private var matchingEvents: [SportEvent] {
        let q = query.trimmingCharacters(in: .whitespaces)
        guard !q.isEmpty else { return [] }
        return appState.allKnownEvents.filter {
            $0.homeTeam.localizedCaseInsensitiveContains(q) ||
            $0.awayTeam.localizedCaseInsensitiveContains(q) ||
            $0.homeFullName.localizedCaseInsensitiveContains(q) ||
            $0.awayFullName.localizedCaseInsensitiveContains(q) ||
            $0.league.displayName.localizedCaseInsensitiveContains(q)
        }
    }

    private var categoryLabel: String {
        selectedGroupName ?? selectedGenre.rawValue
    }

    private var playlistLabel: String {
        if let pid = selectedPlaylistID,
           let match = appState.playlists.first(where: { $0.id.uuidString == pid }) {
            return match.name
        }
        return "All Playlists"
    }

    private var discoverTaskID: String {
        "\(selectedGenre.rawValue)-\(selectedGroupName ?? "")-\(selectedQuality.rawValue)-\(selectedPlaylistID ?? "")-\(appState.filteredChannels.count)"
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Spacer()
                    NuvioSettingsButton {
                        appState.isSettingsPresented = true
                    }
                }

                Text("Search")
                    .nuvioDisplayTitle()

                // Top Rounded Search Input
                HStack(spacing: 10) {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(FjordTheme.mutedText)
                    TextField("Search channels, teams, leagues...", text: $query)
                        .font(.subheadline)
                        .foregroundStyle(.white)
                        .autocorrectionDisabled()
                    if !query.isEmpty {
                        Button {
                            query = ""
                            matchingChannels = []
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundStyle(FjordTheme.mutedText)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 13)
                .background(FjordTheme.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(FjordTheme.border, lineWidth: 1))

                if query.trimmingCharacters(in: .whitespaces).isEmpty {
                    Text("Discover")
                        .font(.system(size: 26, weight: .heavy))
                        .tracking(-0.4)
                        .foregroundStyle(.white)
                        .padding(.top, 4)

                    // 3 Real Dropdown Menus (Category + Playlist Groups, Quality, Playlist)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            // Dropdown 1: Category / Genre + Actual Playlist Groups
                            Menu {
                                Section("Categories") {
                                    ForEach(DiscoverGenre.allCases) { genre in
                                        Button {
                                            HapticsManager.selection()
                                            selectedGroupName = nil
                                            selectedGenre = genre
                                        } label: {
                                            if selectedGroupName == nil && selectedGenre == genre {
                                                Label(genre.rawValue, systemImage: "checkmark")
                                            } else {
                                                Text(genre.rawValue)
                                            }
                                        }
                                    }
                                }

                                if !appState.visibleCategorySummaries.isEmpty {
                                    Section("Your Playlist Groups") {
                                        ForEach(appState.visibleCategorySummaries.prefix(40)) { group in
                                            Button {
                                                HapticsManager.selection()
                                                selectedGroupName = group.name
                                            } label: {
                                                if selectedGroupName == group.name {
                                                    Label("\(group.name) (\(group.count))", systemImage: "checkmark")
                                                } else {
                                                    Text("\(group.name) (\(group.count))")
                                                }
                                            }
                                        }
                                    }
                                }
                            } label: {
                                dropdownPill(
                                    title: categoryLabel,
                                    active: selectedGroupName != nil || selectedGenre != .all
                                )
                            }

                            // Dropdown 2: Quality / Saved Filter
                            Menu {
                                ForEach(DiscoverQualityFilter.allCases) { q in
                                    Button {
                                        HapticsManager.selection()
                                        selectedQuality = q
                                    } label: {
                                        if selectedQuality == q {
                                            Label(q.rawValue, systemImage: "checkmark")
                                        } else {
                                            Text(q.rawValue)
                                        }
                                    }
                                }
                            } label: {
                                dropdownPill(
                                    title: selectedQuality.rawValue,
                                    active: selectedQuality != .all
                                )
                            }

                            // Dropdown 3: Playlist Filter
                            Menu {
                                Button {
                                    HapticsManager.selection()
                                    selectedPlaylistID = nil
                                } label: {
                                    if selectedPlaylistID == nil {
                                        Label("All Playlists", systemImage: "checkmark")
                                    } else {
                                        Text("All Playlists")
                                    }
                                }

                                ForEach(appState.playlists.filter { $0.isEnabled }) { pl in
                                    Button {
                                        HapticsManager.selection()
                                        selectedPlaylistID = pl.id.uuidString
                                    } label: {
                                        if selectedPlaylistID == pl.id.uuidString {
                                            Label(pl.name, systemImage: "checkmark")
                                        } else {
                                            Text(pl.name)
                                        }
                                    }
                                }
                            } label: {
                                dropdownPill(
                                    title: playlistLabel,
                                    active: selectedPlaylistID != nil
                                )
                            }
                        }
                    }

                    if discoverChannels.isEmpty {
                        ContentUnavailableView(
                            "No Channels Match Filters",
                            systemImage: "tv.slash",
                            description: Text("Try switching Category or Quality above, or add a playlist in My Settings.")
                        )
                        .padding(.vertical, 36)
                    } else {
                        LazyVGrid(
                            columns: [
                                GridItem(.flexible(), spacing: 10),
                                GridItem(.flexible(), spacing: 10),
                                GridItem(.flexible(), spacing: 10)
                            ],
                            spacing: 14
                        ) {
                            ForEach(discoverChannels) { channel in
                                DiscoverPosterCard(
                                    channel: channel,
                                    displayName: appState.displayName(for: channel),
                                    qualityBadges: appState.qualityBadges(for: channel)
                                )
                                .onTapGesture {
                                    HapticsManager.light()
                                    appState.play(channel)
                                }
                            }
                        }
                    }
                } else if matchingEvents.isEmpty && matchingChannels.isEmpty {
                    ContentUnavailableView(
                        "No Results for \"\(query)\"",
                        systemImage: "tv.slash",
                        description: Text("Try a shorter keyword or check your region filters in My Settings.")
                    )
                    .padding(.vertical, 44)
                } else {
                    if !matchingEvents.isEmpty {
                        Text("Sports Fixtures (\(matchingEvents.count))")
                            .font(.caption.bold())
                            .foregroundStyle(FjordTheme.mutedText)
                        ForEach(matchingEvents) { event in
                            NuvioGradientMatchCard(
                                event: event,
                                matchedChannels: appState.matchedChannels(for: event),
                                hideScores: appState.hideScores,
                                isPinned: appState.isEventPinned(event),
                                hasAlert: appState.scheduledAlertEventIDs.contains(event.id),
                                gradientStyle: appState.cardGradientStyle,
                                onToggleAlert: { Task { await appState.toggleKickoffAlert(for: event) } }
                            )
                            .onTapGesture { selectedEvent = event }
                        }
                    }

                    if !matchingChannels.isEmpty {
                        Text("Live TV Channels (\(matchingChannels.count))")
                            .font(.caption.bold())
                            .foregroundStyle(FjordTheme.mutedText)
                        LazyVStack(spacing: 0) {
                            ForEach(matchingChannels) { channel in
                                ChannelRowCard(
                                    channel: channel,
                                    displayName: appState.displayName(for: channel),
                                    qualityBadges: appState.qualityBadges(for: channel),
                                    isPlaying: appState.activeChannel?.id == channel.id,
                                    isFavorite: appState.favoriteChannelIDs.contains(channel.id),
                                    onToggleFavorite: { appState.toggleFavorite(channel) }
                                )
                                .onTapGesture {
                                    HapticsManager.light()
                                    appState.play(channel)
                                }
                            }
                        }
                        .background(FjordTheme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(FjordTheme.border, lineWidth: 1))
                    }
                }
            }
            .padding(.horizontal)
            .padding(.top, 6)
            .padding(.bottom, 120)
        }
        .background(appState.appTheme.backgroundGradient.ignoresSafeArea())
        .task(id: query) {
            try? await Task.sleep(nanoseconds: 180_000_000)
            guard !Task.isCancelled else { return }
            matchingChannels = await appState.searchChannelsAsync(query: query, limit: 60)
        }
        .task(id: discoverTaskID) {
            discoverChannels = await appState.discoverChannelsAsync(
                genre: selectedGenre,
                selectedGroup: selectedGroupName,
                quality: selectedQuality,
                playlistID: selectedPlaylistID,
                limit: 90
            )
        }
        .sheet(item: $selectedEvent) { event in
            EventChannelsSheet(event: event)
                .environmentObject(appState)
        }
    }

    private func dropdownPill(title: String, active: Bool) -> some View {
        HStack(spacing: 5) {
            Text(title)
                .lineLimit(1)
            Image(systemName: "chevron.down")
                .font(.system(size: 9, weight: .bold))
        }
        .font(.caption.weight(.semibold))
        .padding(.horizontal, 13)
        .padding(.vertical, 8)
        .background(active ? FjordTheme.cardElevated : FjordTheme.card, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(active ? appState.appTheme.accentColor.opacity(0.8) : FjordTheme.border, lineWidth: 1)
        )
        .foregroundStyle(active ? Color.white : FjordTheme.mutedText)
    }
}

struct DiscoverPosterCard: View {
    let channel: Channel
    let displayName: String
    let qualityBadges: [String]

    private var badgeText: String {
        if qualityBadges.contains("4K") { return "UHD" }
        if qualityBadges.contains("FHD") { return "FHD" }
        return "LIVE"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            VStack(spacing: 6) {
                HStack {
                    Text(channel.group)
                        .font(.system(size: 8, weight: .bold))
                        .foregroundStyle(FjordTheme.mutedText)
                        .lineLimit(1)
                    Spacer()
                    Text(badgeText)
                        .font(.system(size: 8, weight: .heavy))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 2)
                        .background(Color.white.opacity(0.16), in: Capsule())
                }

                ZStack {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(Color.white.opacity(0.95))
                        .frame(height: 68)
                    AsyncImage(url: channel.logoURL) { img in
                        img.resizable().scaledToFit().padding(6)
                    } placeholder: {
                        Image(systemName: "tv.fill")
                            .font(.title3)
                            .foregroundStyle(.gray)
                    }
                    .frame(height: 60)
                }

                Text(displayName)
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(.white)
                    .lineLimit(2)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(8)
            .background(FjordTheme.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(FjordTheme.border, lineWidth: 1))

            Text(displayName)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(Color.white.opacity(0.88))
                .lineLimit(1)
        }
    }
}
