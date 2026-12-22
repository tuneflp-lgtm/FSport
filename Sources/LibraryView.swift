import SwiftUI

struct LibraryView: View {
    @EnvironmentObject var appState: AppState
    @State private var selectedSubTab: LibrarySubTab = .channels
    @State private var newTeamName: String = ""
    @State private var selectedEvent: SportEvent?

    private var reminderEvents: [SportEvent] {
        appState.allKnownEvents
            .filter { appState.scheduledAlertEventIDs.contains($0.id) }
            .sorted { $0.startTime < $1.startTime }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                // Top-Right Nuvio Settings Avatar Row
                HStack {
                    Spacer()
                    NuvioSettingsButton {
                        appState.isSettingsPresented = true
                    }
                }

                // Bold Nuvio Display Title
                HStack(alignment: .center) {
                    Text("Library")
                        .nuvioDisplayTitle()
                    Spacer()
                    Button {
                        HapticsManager.light()
                        appState.isMultiViewPresented = true
                    } label: {
                        Image(systemName: "rectangle.grid.2x2")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(Color.white.opacity(0.85))
                            .frame(width: 36, height: 36)
                    }
                    .buttonStyle(.plain)
                }

                // Outlined Nuvio Sub-Tab Pills
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(LibrarySubTab.allCases) { tab in
                            let active = selectedSubTab == tab
                            Button {
                                HapticsManager.selection()
                                selectedSubTab = tab
                            } label: {
                                Text(tab.rawValue)
                                    .font(.subheadline.weight(active ? .bold : .semibold))
                                    .padding(.horizontal, 16)
                                    .padding(.vertical, 8)
                                    .background(
                                        active ? FjordTheme.cardElevated : Color.clear,
                                        in: Capsule()
                                    )
                                    .overlay(
                                        Capsule().stroke(
                                            active ? Color.white.opacity(0.7) : Color.white.opacity(0.18),
                                            lineWidth: active ? 1.3 : 1
                                        )
                                    )
                                    .foregroundStyle(active ? Color.white : FjordTheme.mutedText)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                // Content
                switch selectedSubTab {
                case .channels:
                    savedChannelsSection
                case .teamsAndLeagues:
                    teamsAndLeaguesSection
                case .reminders:
                    remindersSection
                }
            }
            .padding(.horizontal)
            .padding(.top, 6)
            .padding(.bottom, 120)
        }
        .background(appState.appTheme.backgroundGradient.ignoresSafeArea())
        .sheet(item: $selectedEvent) { event in
            EventChannelsSheet(event: event)
                .environmentObject(appState)
        }
    }

    @ViewBuilder
    private var savedChannelsSection: some View {
        if appState.favoriteChannels.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Text("Your library is empty")
                    .font(.headline.bold())
                    .foregroundStyle(.white)
                Text("Saved channels will appear here after you tap the bookmark icon in Live TV or Search.")
                    .font(.subheadline)
                    .foregroundStyle(FjordTheme.mutedText)
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .fjordCard(cornerRadius: 18)
        } else {
            LazyVStack(spacing: 0) {
                ForEach(appState.favoriteChannels) { channel in
                    ChannelRowCard(
                        channel: channel,
                        displayName: appState.displayName(for: channel),
                        qualityBadges: appState.qualityBadges(for: channel),
                        isPlaying: appState.activeChannel?.id == channel.id,
                        isFavorite: true,
                        onToggleFavorite: { appState.toggleFavorite(channel) }
                    )
                    .onTapGesture {
                        HapticsManager.light()
                        appState.play(channel)
                    }
                }
            }
            .background(FjordTheme.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(FjordTheme.border, lineWidth: 1))
        }
    }

    private var teamsAndLeaguesSection: some View {
        VStack(alignment: .leading, spacing: 18) {
            // Pinned Teams Card
            VStack(alignment: .leading, spacing: 12) {
                Text("Pinned Teams")
                    .font(.headline.bold())
                    .foregroundStyle(.white)

                if appState.pinnedTeams.isEmpty {
                    Text("Add your favorite teams below to prioritize their matches in Home, Sports, and Following.")
                        .font(.caption)
                        .foregroundStyle(FjordTheme.mutedText)
                } else {
                    ForEach(Array(appState.pinnedTeams).sorted(), id: \.self) { team in
                        HStack {
                            Image(systemName: "pin.fill")
                                .font(.caption)
                                .foregroundStyle(.white)
                            Text(team)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.white)
                            Spacer()
                            Button {
                                HapticsManager.light()
                                appState.togglePinnedTeam(team)
                                appState.showToast("Unpinned \(team)")
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundStyle(FjordTheme.mutedText)
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.vertical, 4)
                    }
                }

                HStack(spacing: 8) {
                    TextField("Add team (e.g. Man United, Arsenal)", text: $newTeamName)
                        .font(.subheadline)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 9)
                        .background(FjordTheme.cardElevated, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .foregroundStyle(.white)
                    Button("Add") {
                        let trimmed = newTeamName.trimmingCharacters(in: .whitespacesAndNewlines)
                        if !trimmed.isEmpty {
                            HapticsManager.light()
                            appState.togglePinnedTeam(trimmed)
                            appState.showToast("Pinned \(trimmed)")
                            newTeamName = ""
                        }
                    }
                    .font(.subheadline.bold())
                    .padding(.horizontal, 16)
                    .padding(.vertical, 9)
                    .background(Color.white, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .foregroundStyle(.black)
                    .buttonStyle(.plain)
                }
            }
            .padding(16)
            .fjordCard(cornerRadius: 18)

            // Followed Leagues Quick Picker
            VStack(alignment: .leading, spacing: 12) {
                Text("Followed Leagues")
                    .font(.headline.bold())
                    .foregroundStyle(.white)

                ForEach(SportCategory.allCases) { category in
                    Text(category.rawValue.uppercased())
                        .font(.caption2.bold())
                        .tracking(1.1)
                        .foregroundStyle(FjordTheme.mutedText)
                        .padding(.top, 4)

                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 135), spacing: 8)], spacing: 8) {
                        ForEach(SportLeague.allCases.filter { $0.category == category }) { league in
                            let isFav = appState.favoriteLeagues.contains(league)
                            Button {
                                HapticsManager.selection()
                                appState.toggleFavoriteLeague(league)
                                appState.showToast(isFav ? "Unfollowed \(league.displayName)" : "Following \(league.displayName)")
                            } label: {
                                HStack(spacing: 6) {
                                    Image(systemName: isFav ? "star.fill" : "star")
                                        .font(.caption2)
                                        .foregroundStyle(isFav ? Color.white : FjordTheme.mutedText)
                                    Text(league.displayName)
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(isFav ? Color.white : FjordTheme.mutedText)
                                        .lineLimit(1)
                                    Spacer()
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 9)
                                .background(isFav ? FjordTheme.cardElevated : Color.clear, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                                        .stroke(isFav ? Color.white.opacity(0.45) : FjordTheme.border, lineWidth: 1)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .padding(16)
            .fjordCard(cornerRadius: 18)
        }
    }

    @ViewBuilder
    private var remindersSection: some View {
        if reminderEvents.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Text("No kickoff reminders")
                    .font(.headline.bold())
                    .foregroundStyle(.white)
                Text("Tap the bell icon on any upcoming match card in Sports to get notified 10 minutes before kickoff.")
                    .font(.subheadline)
                    .foregroundStyle(FjordTheme.mutedText)
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .fjordCard(cornerRadius: 18)
        } else {
            LazyVStack(spacing: 12) {
                ForEach(reminderEvents) { event in
                    NuvioGradientMatchCard(
                        event: event,
                        matchedChannels: appState.matchedChannels(for: event),
                        hideScores: appState.hideScores,
                        isPinned: appState.isEventPinned(event),
                        hasAlert: true,
                        gradientStyle: appState.cardGradientStyle,
                        onToggleAlert: { Task { await appState.toggleKickoffAlert(for: event) } }
                    )
                    .onTapGesture { selectedEvent = event }
                }
            }
        }
    }
}
