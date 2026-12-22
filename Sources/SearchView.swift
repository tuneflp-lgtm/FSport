import SwiftUI

struct SearchView: View {
    @EnvironmentObject var appState: AppState
    @State private var query: String = ""
    @State private var matchingChannels: [Channel] = []
    @State private var discoverFilter: DiscoverFilter = .sports
    @State private var selectedEvent: SportEvent?

    private var matchingEvents: [SportEvent] {
        let q = query.trimmingCharacters(in: .whitespaces)
        guard !q.isEmpty else { return [] }
        return appState.allKnownEvents.filter {
            $0.homeTeam.localizedCaseInsensitiveContains(q) ||
            $0.awayTeam.localizedCaseInsensitiveContains(q) ||
            $0.league.displayName.localizedCaseInsensitiveContains(q)
        }
    }

    private var discoverChannels: [Channel] {
        switch discoverFilter {
        case .sports:
            let base = appState.discoverSportsChannels.isEmpty ? appState.leagueNetworks : appState.discoverSportsChannels
            return Array(base.prefix(60))
        case .uhd4k:
            return Array(appState.discoverUHDChannels.prefix(60))
        case .favorites:
            return Array(appState.favoriteChannels.prefix(60))
        case .all:
            return Array(appState.filteredChannels.prefix(60))
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                // Top-right My Settings button
                HStack {
                    Spacer()
                    NuvioSettingsButton {
                        appState.isSettingsPresented = true
                    }
                }

                Text("Search")
                    .nuvioDisplayTitle()

                // Nuvio Top Rounded Search Input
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
                    // Nuvio Discover Section (3-Column Poster-Style Channel Grid)
                    Text("Discover")
                        .font(.system(size: 26, weight: .heavy))
                        .tracking(-0.4)
                        .foregroundStyle(.white)
                        .padding(.top, 4)

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(DiscoverFilter.allCases) { filter in
                                let active = discoverFilter == filter
                                Button {
                                    HapticsManager.selection()
                                    discoverFilter = filter
                                } label: {
                                    HStack(spacing: 5) {
                                        Text(filter.rawValue)
                                        Image(systemName: "chevron.down")
                                            .font(.system(size: 9, weight: .bold))
                                    }
                                    .font(.caption.weight(.semibold))
                                    .padding(.horizontal, 13)
                                    .padding(.vertical, 8)
                                    .background(active ? FjordTheme.cardElevated : FjordTheme.card, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                                            .stroke(active ? Color.white.opacity(0.55) : FjordTheme.border, lineWidth: 1)
                                    )
                                    .foregroundStyle(active ? Color.white : FjordTheme.mutedText)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    if discoverChannels.isEmpty {
                        ContentUnavailableView(
                            "No Channels Yet",
                            systemImage: "tv.slash",
                            description: Text("Add a playlist in My Settings (top-right gear) to populate Discover.")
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
        .background(Color.black.ignoresSafeArea())
        .task(id: query) {
            try? await Task.sleep(nanoseconds: 180_000_000)
            guard !Task.isCancelled else { return }
            matchingChannels = await appState.searchChannelsAsync(query: query, limit: 60)
        }
        .sheet(item: $selectedEvent) { event in
            EventChannelsSheet(event: event)
                .environmentObject(appState)
        }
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
