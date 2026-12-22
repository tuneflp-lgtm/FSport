import SwiftUI

struct SearchView: View {
    @EnvironmentObject var appState: AppState
    @State private var query: String = ""
    @State private var matchingChannels: [Channel] = []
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

    var body: some View {
        ZStack(alignment: .bottom) {
            FjordTheme.backgroundGradient.ignoresSafeArea()

            VStack(spacing: 0) {
                HStack {
                    Text("Search")
                        .font(.title2.bold())
                        .foregroundStyle(.white)
                    Spacer()
                }
                .padding(.horizontal)
                .padding(.top, 12)

                if query.trimmingCharacters(in: .whitespaces).isEmpty {
                    Spacer()
                    ContentUnavailableView(
                        "Search Channels & All Leagues",
                        systemImage: "magnifyingglass",
                        description: Text("Type a team, league, or channel name in the thumb bar below.")
                    )
                    Spacer()
                } else if matchingEvents.isEmpty && matchingChannels.isEmpty {
                    Spacer()
                    ContentUnavailableView(
                        "No Results for \"\(query)\"",
                        systemImage: "tv.slash",
                        description: Text("Try a shorter keyword or check your region filters in My Fjord.")
                    )
                    Spacer()
                } else {
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 12) {
                            if !matchingEvents.isEmpty {
                                Text("Sports Fixtures (\(matchingEvents.count))")
                                    .font(.caption.bold())
                                    .foregroundStyle(FjordTheme.iceCyan)
                                ForEach(matchingEvents) { event in
                                    CompactMatchCard(
                                        event: event,
                                        matchedChannels: appState.matchedChannels(for: event),
                                        hideScores: appState.hideScores,
                                        isPinned: appState.isEventPinned(event),
                                        hasAlert: appState.scheduledAlertEventIDs.contains(event.id),
                                        showLeagueBadge: true,
                                        onToggleAlert: { Task { await appState.toggleKickoffAlert(for: event) } }
                                    )
                                    .onTapGesture { selectedEvent = event }
                                }
                            }

                            if !matchingChannels.isEmpty {
                                Text("Live TV Channels (\(matchingChannels.count))")
                                    .font(.caption.bold())
                                    .foregroundStyle(FjordTheme.iceCyan)
                                ForEach(matchingChannels) { channel in
                                    ChannelRowCard(
                                        channel: channel,
                                        displayName: appState.displayName(for: channel),
                                        qualityBadges: appState.qualityBadges(for: channel),
                                        isPlaying: appState.activeChannel?.id == channel.id,
                                        isFavorite: appState.favoriteChannelIDs.contains(channel.id),
                                        onToggleFavorite: { appState.toggleFavorite(channel) }
                                    )
                                    .onTapGesture { appState.play(channel) }
                                }
                            }
                        }
                        .padding(.horizontal)
                        .padding(.top, 10)
                        .padding(.bottom, 180)
                    }
                }
            }

            // Fjord Bottom-Anchored Thumb Search Bar
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(FjordTheme.iceCyan)
                TextField("Search channels, teams, leagues...", text: $query)
                    .foregroundStyle(.white)
                    .autocorrectionDisabled()
                if !query.isEmpty {
                    Button {
                        query = ""
                        matchingChannels = []
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 13)
            .background(FjordTheme.cardElevated, in: Capsule())
            .overlay(Capsule().stroke(FjordTheme.electricBlue.opacity(0.65), lineWidth: 1.2))
            .padding(.horizontal)
            .padding(.bottom, 86)
        }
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
