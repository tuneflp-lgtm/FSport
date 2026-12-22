import SwiftUI

struct SportsHubView: View {
    @EnvironmentObject var appState: AppState
    @State private var selectedCategory: SportCategory = .soccer
    @State private var selectedEvent: SportEvent?

    private var leaguesInCategory: [SportLeague] {
        SportLeague.allCases.filter { $0.category == selectedCategory }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                // Header & Spoiler Toggle
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Sports Hub")
                            .font(.largeTitle.bold())
                        Text("Live scores auto-matched to your IPTV channels")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Toggle(isOn: $appState.hideScores) {
                        Label("Hide Scores", systemImage: appState.hideScores ? "eye.slash.fill" : "eye.fill")
                    }
                    .toggleStyle(.button)
                    .tint(.secondary)

                    Button {
                        Task { await appState.refreshSports() }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                    }
                    .buttonStyle(.bordered)
                }

                // Category Segmented Picker (Soccer / US Sports / Other Sports)
                Picker("Category", selection: $selectedCategory) {
                    ForEach(SportCategory.allCases) { category in
                        Text(category.rawValue).tag(category)
                    }
                }
                .pickerStyle(.segmented)
                .onChange(of: selectedCategory) { _, newCategory in
                    if let first = SportLeague.allCases.first(where: { $0.category == newCategory }) {
                        Task { await appState.refreshSports(for: first) }
                    }
                }

                // League Filter Chips inside selected category
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(leaguesInCategory) { league in
                            let active = appState.selectedLeague == league
                            Button {
                                Task { await appState.refreshSports(for: league) }
                            } label: {
                                Text(league.displayName)
                                    .font(.subheadline.weight(.semibold))
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 8)
                                    .background(active ? Color.accentColor : Color.secondary.opacity(0.2), in: Capsule())
                                    .foregroundStyle(active ? .white : .primary)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                if appState.isLoadingSports {
                    HStack {
                        Spacer()
                        ProgressView("Loading \(appState.selectedLeague.displayName)...")
                            .padding(.vertical, 40)
                        Spacer()
                    }
                } else if appState.sportEvents.isEmpty {
                    ContentUnavailableView(
                        "No \(appState.selectedLeague.displayName) Fixtures Today",
                        systemImage: "sportscourt",
                        description: Text("Try another league or refresh to check upcoming games.")
                    )
                    .padding(.vertical, 40)
                } else {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 320), spacing: 16)], spacing: 16) {
                        ForEach(appState.sportEvents) { event in
                            SportEventCard(
                                event: event,
                                matchedCount: ChannelMatcher.matchChannels(
                                    for: event,
                                    from: appState.channels,
                                    manualOverrideID: appState.manualChannelOverrides[event.id]
                                ).count,
                                hideScores: appState.hideScores,
                                isPinned: appState.isEventPinned(event)
                            )
                            .onTapGesture {
                                selectedEvent = event
                            }
                        }
                    }
                }
            }
            .padding()
        }
        .sheet(item: $selectedEvent) { event in
            EventChannelsSheet(event: event)
                .environmentObject(appState)
        }
        .task {
            selectedCategory = appState.selectedLeague.category
            if appState.sportEvents.isEmpty {
                await appState.refreshSports()
            }
        }
    }
}

struct SportEventCard: View {
    let event: SportEvent
    let matchedCount: Int
    let hideScores: Bool
    let isPinned: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                if event.isLive {
                    HStack(spacing: 5) {
                        Circle().fill(.red).frame(width: 7, height: 7)
                        Text("LIVE")
                            .font(.caption2.bold())
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Color.red.opacity(0.2), in: Capsule())
                    .foregroundStyle(.red)
                } else {
                    Text(event.statusText)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                }

                if isPinned {
                    Image(systemName: "pin.fill")
                        .font(.caption2)
                        .foregroundStyle(.orange)
                }

                Spacer()

                Label("\(matchedCount) feed\(matchedCount == 1 ? "" : "s")", systemImage: "tv")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(matchedCount > 0 ? .green : .secondary)
            }

            VStack(spacing: 8) {
                teamRow(name: event.awayTeam, logo: event.awayLogo, score: event.awayScore)
                teamRow(name: event.homeTeam, logo: event.homeLogo, score: event.homeScore)
            }

            if !event.broadcastNetworks.isEmpty {
                Text("TV: \(event.broadcastNetworks.joined(separator: ", "))")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
        .padding()
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(event.isLive ? Color.red.opacity(0.4) : Color.white.opacity(0.08), lineWidth: 1)
        )
    }

    private func teamRow(name: String, logo: URL?, score: String) -> some View {
        HStack(spacing: 10) {
            AsyncImage(url: logo) { image in
                image.resizable().scaledToFit()
            } placeholder: {
                Image(systemName: "shield.fill").foregroundStyle(.secondary)
            }
            .frame(width: 24, height: 24)

            Text(name)
                .font(.headline)
                .lineLimit(1)

            Spacer()

            Text(hideScores ? "—" : score)
                .font(.title3.monospacedDigit().bold())
                .foregroundStyle(hideScores ? .secondary : .primary)
        }
    }
}

struct EventChannelsSheet: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) private var dismiss
    let event: SportEvent
    @State private var searchText = ""

    var matchedChannels: [Channel] {
        ChannelMatcher.matchChannels(
            for: event,
            from: appState.channels,
            manualOverrideID: appState.manualChannelOverrides[event.id]
        )
    }

    var allFiltered: [Channel] {
        if searchText.isEmpty { return [] }
        return appState.channels.filter {
            $0.name.localizedCaseInsensitiveContains(searchText) ||
            $0.group.localizedCaseInsensitiveContains(searchText)
        }
    }

    var body: some View {
        NavigationStack {
            List {
                Section("Auto-Matched Channels") {
                    if matchedChannels.isEmpty {
                        Text("No automatic matches found in your playlist. Search below to pin a channel manually.")
                            .foregroundStyle(.secondary)
                            .font(.subheadline)
                    } else {
                        ForEach(matchedChannels) { channel in
                            Button {
                                appState.play(channel)
                                dismiss()
                            } label: {
                                HStack {
                                    VStack(alignment: .leading) {
                                        Text(channel.name).font(.headline)
                                        Text(channel.group).font(.caption).foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    Image(systemName: "play.circle.fill").font(.title3)
                                }
                            }
                        }
                    }
                }

                Section("Pin Different Channel") {
                    TextField("Search playlist...", text: $searchText)
                    ForEach(allFiltered.prefix(20)) { channel in
                        Button {
                            appState.setManualOverride(eventID: event.id, channelID: channel.id)
                            appState.play(channel)
                            dismiss()
                        } label: {
                            HStack {
                                VStack(alignment: .leading) {
                                    Text(channel.name)
                                    Text(channel.group).font(.caption).foregroundStyle(.secondary)
                                }
                                Spacer()
                                Image(systemName: "pin.fill").foregroundStyle(.orange)
                            }
                        }
                    }
                }
            }
            .navigationTitle("\(event.awayTeam) vs \(event.homeTeam)")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
        }
        #if os(macOS)
        .frame(minWidth: 460, minHeight: 420)
        #endif
    }
}
