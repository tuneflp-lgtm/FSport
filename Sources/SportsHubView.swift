import SwiftUI

struct SportsHubView: View {
    @EnvironmentObject var appState: AppState
    @ObservedObject private var vpnMonitor = VPNMonitor.shared

    @State private var subTab: SportsSubTab = .mySports
    @State private var selectedCategory: SportCategory = .soccer
    @State private var selectedEvent: SportEvent?

    private var leaguesInCategory: [SportLeague] {
        appState.orderedLeagues(for: selectedCategory)
    }

    private var liveCount: Int {
        appState.allKnownEvents.filter { $0.isLive }.count
    }

    private var displayedEvents: [SportEvent] {
        if subTab == .mySports {
            return appState.allFavoriteEvents
        }
        return appState.sportEvents
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                FSportBrandHeader(vpnConnected: vpnMonitor.isConnected) {
                    appState.isMultiViewPresented = true
                }

                // Header controls (Hide Scores + Refresh)
                HStack {
                    Text("Sports Hub")
                        .font(.title2.bold())
                        .foregroundStyle(.white)
                    Spacer()
                    Button {
                        appState.hideScores.toggle()
                    } label: {
                        Label(appState.hideScores ? "Scores Hidden" : "Hide Scores", systemImage: appState.hideScores ? "eye.slash.fill" : "eye.fill")
                            .font(.caption.bold())
                            .foregroundStyle(appState.hideScores ? FjordTheme.iceCyan : Color.white)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(FjordTheme.cardElevated, in: Capsule())
                    }
                    .buttonStyle(.plain)

                    Button {
                        Task {
                            if subTab == .mySports {
                                await appState.refreshMySportsAcrossLeagues()
                            } else {
                                await appState.refreshSports()
                            }
                            if subTab == .tables {
                                await appState.refreshStandings()
                            }
                        }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                            .font(.caption.bold())
                            .foregroundStyle(FjordTheme.iceCyan)
                            .frame(width: 32, height: 32)
                            .background(FjordTheme.cardElevated, in: Circle())
                    }
                    .buttonStyle(.plain)
                }

                // Nuvio-Style 4 Top Sports Views
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(SportsSubTab.allCases) { tab in
                            let active = subTab == tab
                            Button {
                                subTab = tab
                                if tab == .tables {
                                    Task { await appState.refreshStandings() }
                                } else if tab == .mySports && appState.allFavoriteEvents.isEmpty {
                                    Task { await appState.refreshMySportsAcrossLeagues() }
                                }
                            } label: {
                                HStack(spacing: 5) {
                                    Text(tab.rawValue)
                                    if tab == .mySports && liveCount > 0 {
                                        Text("\(liveCount)")
                                            .font(.caption2.bold())
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 1)
                                            .background(FjordTheme.liveRed, in: Capsule())
                                            .foregroundStyle(.white)
                                    }
                                }
                                .font(.caption.weight(.bold))
                                .padding(.horizontal, 13)
                                .padding(.vertical, 8)
                                .background(active ? FjordTheme.electricBlue : FjordTheme.card, in: Capsule())
                                .overlay(Capsule().stroke(active ? FjordTheme.iceCyan : FjordTheme.border, lineWidth: 1))
                                .foregroundStyle(.white)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                // Day Switcher Strip (Yesterday through +5 days)
                if subTab == .mySports || subTab == .allEvents {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(-1...5, id: \.self) { offset in
                                let active = appState.selectedDayOffset == offset
                                Button {
                                    Task {
                                        if subTab == .mySports {
                                            await appState.refreshMySportsAcrossLeagues(dayOffset: offset)
                                        } else {
                                            await appState.refreshSports(dayOffset: offset)
                                        }
                                    }
                                } label: {
                                    Text(dayLabel(for: offset))
                                        .font(.caption.weight(.semibold))
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 6)
                                        .background(active ? FjordTheme.electricBlue.opacity(0.25) : FjordTheme.card, in: Capsule())
                                        .overlay(Capsule().stroke(active ? FjordTheme.electricBlue : FjordTheme.border, lineWidth: 1))
                                        .foregroundStyle(active ? FjordTheme.iceCyan : Color.secondary)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }

                // Sport Category & League Filter Pills (shown for All Events & Tables)
                if subTab == .allEvents || subTab == .tables {
                    Picker("Category", selection: $selectedCategory) {
                        ForEach(SportCategory.allCases) { category in
                            Text(category.rawValue).tag(category)
                        }
                    }
                    .pickerStyle(.segmented)
                    .onChange(of: selectedCategory) { _, newCategory in
                        if let first = appState.orderedLeagues(for: newCategory).first {
                            Task {
                                await appState.refreshSports(for: first)
                                if subTab == .tables {
                                    await appState.refreshStandings(for: first)
                                }
                            }
                        }
                    }

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(leaguesInCategory) { league in
                                let active = appState.selectedLeague == league
                                Button {
                                    Task {
                                        await appState.refreshSports(for: league)
                                        if subTab == .tables {
                                            await appState.refreshStandings(for: league)
                                        }
                                    }
                                } label: {
                                    HStack(spacing: 4) {
                                        if appState.favoriteLeagues.contains(league) {
                                            Image(systemName: "star.fill")
                                                .font(.system(size: 9))
                                                .foregroundStyle(active ? Color.white : FjordTheme.iceCyan)
                                        }
                                        Text(league.displayName)
                                    }
                                    .font(.caption.weight(.semibold))
                                    .padding(.horizontal, 13)
                                    .padding(.vertical, 7)
                                    .background(active ? FjordTheme.electricBlue : FjordTheme.card, in: Capsule())
                                    .overlay(Capsule().stroke(active ? FjordTheme.iceCyan : FjordTheme.border, lineWidth: 1))
                                    .foregroundStyle(active ? Color.white : Color.primary)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }

                // Main Content Area
                switch subTab {
                case .mySports, .allEvents:
                    eventsSection
                case .tables:
                    standingsSection
                case .networks:
                    networksSection
                }
            }
            .padding(.horizontal)
            .padding(.top, 10)
            .padding(.bottom, 120)
        }
        .background(FjordTheme.backgroundGradient.ignoresSafeArea())
        .sheet(item: $selectedEvent) { event in
            EventChannelsSheet(event: event)
                .environmentObject(appState)
        }
        .task {
            selectedCategory = appState.selectedLeague.category
            if appState.allFavoriteEvents.isEmpty {
                await appState.refreshMySportsAcrossLeagues()
            }
            if appState.sportEvents.isEmpty {
                await appState.refreshSports()
            }
        }
        .task(id: appState.scoreRefreshInterval) {
            guard appState.scoreRefreshInterval != .manual else { return }
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: UInt64(appState.scoreRefreshInterval.rawValue) * 1_000_000_000)
                if !Task.isCancelled {
                    if subTab == .mySports {
                        await appState.refreshMySportsAcrossLeagues()
                    } else if subTab == .allEvents {
                        await appState.refreshSports()
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var eventsSection: some View {
        let loading = (subTab == .mySports) ? appState.isLoadingMySports : appState.isLoadingSports
        if loading && displayedEvents.isEmpty {
            HStack {
                Spacer()
                ProgressView(subTab == .mySports ? "Loading Your Favorite Leagues..." : "Loading \(appState.selectedLeague.displayName)...")
                    .tint(FjordTheme.iceCyan)
                    .padding(.vertical, 40)
                Spacer()
            }
        } else if displayedEvents.isEmpty {
            ContentUnavailableView(
                subTab == .mySports ? "No Favorite League Fixtures" : "No \(appState.selectedLeague.displayName) Fixtures",
                systemImage: "sportscourt",
                description: Text(subTab == .mySports ? "Switch days, or star more leagues in My Fjord → Favorite & Hidden Leagues." : "Switch days or pick another league above.")
            )
            .padding(.vertical, 40)
        } else {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 300), spacing: 12)], spacing: 12) {
                ForEach(displayedEvents) { event in
                    CompactMatchCard(
                        event: event,
                        matchedChannels: appState.matchedChannels(for: event),
                        hideScores: appState.hideScores,
                        isPinned: appState.isEventPinned(event),
                        hasAlert: appState.scheduledAlertEventIDs.contains(event.id),
                        showLeagueBadge: subTab == .mySports,
                        onToggleAlert: { Task { await appState.toggleKickoffAlert(for: event) } }
                    )
                    .onTapGesture { selectedEvent = event }
                }
            }
        }
    }

    @ViewBuilder
    private var standingsSection: some View {
        if appState.isLoadingStandings {
            HStack {
                Spacer()
                ProgressView("Loading \(appState.selectedLeague.displayName) Table...")
                    .tint(FjordTheme.iceCyan)
                    .padding(.vertical, 40)
                Spacer()
            }
        } else if appState.standingsGroups.isEmpty {
            ContentUnavailableView(
                "No Table Available",
                systemImage: "list.number",
                description: Text("Standings are not published for \(appState.selectedLeague.displayName) right now.")
            )
            .padding(.vertical, 40)
        } else {
            VStack(spacing: 16) {
                ForEach(appState.standingsGroups) { group in
                    VStack(alignment: .leading, spacing: 8) {
                        Text(group.name)
                            .font(.subheadline.bold())
                            .foregroundStyle(FjordTheme.iceCyan)

                        HStack {
                            Text("#").frame(width: 24, alignment: .leading)
                            Text("Team").frame(maxWidth: .infinity, alignment: .leading)
                            Text("P").frame(width: 26, alignment: .trailing)
                            Text("W").frame(width: 26, alignment: .trailing)
                            Text("L").frame(width: 26, alignment: .trailing)
                            Text("GD").frame(width: 34, alignment: .trailing)
                            Text("PTS").frame(width: 36, alignment: .trailing)
                        }
                        .font(.caption2.bold())
                        .foregroundStyle(.secondary)

                        Divider().overlay(FjordTheme.border)

                        ForEach(group.entries) { entry in
                            HStack(spacing: 4) {
                                Text("\(entry.rank)")
                                    .font(.caption.monospacedDigit().bold())
                                    .foregroundStyle(entry.rank <= 4 ? FjordTheme.iceCyan : Color.secondary)
                                    .frame(width: 24, alignment: .leading)

                                HStack(spacing: 6) {
                                    AsyncImage(url: entry.teamLogo) { img in
                                        img.resizable().scaledToFit()
                                    } placeholder: {
                                        Circle().fill(FjordTheme.cardElevated)
                                    }
                                    .frame(width: 18, height: 18)

                                    Text(entry.teamName)
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(.white)
                                        .lineLimit(1)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)

                                Text(entry.played).frame(width: 26, alignment: .trailing)
                                Text(entry.wins).frame(width: 26, alignment: .trailing)
                                Text(entry.losses).frame(width: 26, alignment: .trailing)
                                Text(entry.diff).frame(width: 34, alignment: .trailing)
                                Text(entry.pointsOrPct)
                                    .fontWeight(.bold)
                                    .foregroundStyle(.white)
                                    .frame(width: 36, alignment: .trailing)
                            }
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                            .padding(.vertical, 2)
                        }
                    }
                    .padding()
                    .fjordCard()
                }
            }
        }
    }

    @ViewBuilder
    private var networksSection: some View {
        if appState.leagueNetworks.isEmpty {
            ContentUnavailableView(
                "No Sports Networks Detected",
                systemImage: "antenna.radiowaves.left.and.right",
                description: Text("Load your IPTV playlist in My Fjord to surface ESPN, Sky Sports, TNT Sports, NFL Network, NBA TV, and more.")
            )
            .padding(.vertical, 40)
        } else {
            LazyVStack(spacing: 8) {
                ForEach(appState.leagueNetworks) { channel in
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
    }

    private func dayLabel(for offset: Int) -> String {
        switch offset {
        case -1: return "Yesterday"
        case 0: return "Today"
        case 1: return "Tomorrow"
        default:
            let d = Calendar.current.date(byAdding: .day, value: offset, to: Date()) ?? Date()
            let df = DateFormatter()
            df.dateFormat = "EEE d"
            return df.string(from: d)
        }
    }
}

struct CompactMatchCard: View {
    let event: SportEvent
    let matchedChannels: [Channel]
    let hideScores: Bool
    let isPinned: Bool
    let hasAlert: Bool
    var showLeagueBadge: Bool = false
    let onToggleAlert: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                if showLeagueBadge {
                    Text(event.league.displayName)
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(FjordTheme.iceCyan)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2)
                        .background(FjordTheme.electricBlue.opacity(0.22), in: Capsule())
                }

                if event.isLive {
                    HStack(spacing: 5) {
                        Circle().fill(FjordTheme.liveRed).frame(width: 7, height: 7)
                        Text("LIVE • \(event.statusText)")
                            .font(.caption2.bold())
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(FjordTheme.liveRed.opacity(0.18), in: Capsule())
                    .foregroundStyle(FjordTheme.liveRed)
                } else {
                    Text(event.statusText)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                if isPinned {
                    Image(systemName: "pin.fill")
                        .font(.caption2)
                        .foregroundStyle(FjordTheme.iceCyan)
                }

                Spacer()

                if event.state == .pre {
                    Button(action: onToggleAlert) {
                        Image(systemName: hasAlert ? "bell.fill" : "bell")
                            .font(.caption)
                            .foregroundStyle(hasAlert ? FjordTheme.iceCyan : Color.secondary)
                    }
                    .buttonStyle(.plain)
                }

                HStack(spacing: 4) {
                    Circle()
                        .fill(matchedChannels.isEmpty ? Color.secondary : FjordTheme.matchGreen)
                        .frame(width: 6, height: 6)
                    Text("\(matchedChannels.count) feed\(matchedChannels.count == 1 ? "" : "s")")
                        .font(.caption2.bold())
                        .foregroundStyle(matchedChannels.isEmpty ? Color.secondary : FjordTheme.matchGreen)
                }
            }

            VStack(spacing: 7) {
                teamRow(name: event.awayTeam, logo: event.awayLogo, score: event.awayScore)
                teamRow(name: event.homeTeam, logo: event.homeLogo, score: event.homeScore)
            }

            // Bottom broadcast / matched channel pill
            HStack(spacing: 6) {
                Image(systemName: "tv.fill")
                    .font(.system(size: 10))
                    .foregroundStyle(FjordTheme.iceCyan)
                if let topChannel = matchedChannels.first {
                    Text(ChannelNameCleaner.cleanedName(topChannel.name))
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(FjordTheme.iceCyan)
                        .lineLimit(1)
                } else if !event.broadcastNetworks.isEmpty {
                    Text(event.broadcastNetworks.joined(separator: " • "))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                } else {
                    Text("Tap for Match Center & streams")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(FjordTheme.cardElevated, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
        .padding(14)
        .fjordCard(highlighted: event.isLive, cornerRadius: 16)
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
                .font(.subheadline.weight(.bold))
                .foregroundStyle(.white)
                .lineLimit(1)

            Spacer()

            Text(hideScores ? "—" : score)
                .font(.title3.monospacedDigit().bold())
                .foregroundStyle(hideScores ? Color.secondary : Color.white)
        }
    }
}

// MARK: - Match Center Sheet (Streams + Live Stats + Timeline + Lineups)

enum MatchCenterTab: String, CaseIterable, Identifiable {
    case streams = "Streams"
    case stats = "Stats"
    case timeline = "Timeline"
    case lineups = "Lineups"
    var id: String { rawValue }
}

struct EventChannelsSheet: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) private var dismiss
    let event: SportEvent

    @State private var selectedTab: MatchCenterTab = .streams
    @State private var searchText = ""
    @State private var searchResults: [Channel] = []
    @State private var summary: MatchSummary?
    @State private var isLoadingSummary: Bool = false

    private var matchedChannels: [Channel] {
        appState.matchedChannels(for: event)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Match Scoreboard Banner
                VStack(spacing: 8) {
                    HStack {
                        Text(event.league.displayName)
                            .font(.caption2.bold())
                            .foregroundStyle(FjordTheme.iceCyan)
                        Spacer()
                        Text(event.isLive ? "LIVE • \(event.statusText)" : event.statusText)
                            .font(.caption2.bold())
                            .foregroundStyle(event.isLive ? FjordTheme.liveRed : Color.secondary)
                    }

                    HStack(spacing: 12) {
                        VStack(spacing: 4) {
                            AsyncImage(url: event.awayLogo) { img in
                                img.resizable().scaledToFit()
                            } placeholder: {
                                Image(systemName: "shield.fill").foregroundStyle(.secondary)
                            }
                            .frame(width: 34, height: 34)
                            Text(event.awayTeam)
                                .font(.caption.bold())
                                .foregroundStyle(.white)
                                .lineLimit(1)
                        }
                        .frame(maxWidth: .infinity)

                        Text(appState.hideScores ? "— : —" : "\(event.awayScore) - \(event.homeScore)")
                            .font(.title2.monospacedDigit().bold())
                            .foregroundStyle(.white)

                        VStack(spacing: 4) {
                            AsyncImage(url: event.homeLogo) { img in
                                img.resizable().scaledToFit()
                            } placeholder: {
                                Image(systemName: "shield.fill").foregroundStyle(.secondary)
                            }
                            .frame(width: 34, height: 34)
                            Text(event.homeTeam)
                                .font(.caption.bold())
                                .foregroundStyle(.white)
                                .lineLimit(1)
                        }
                        .frame(maxWidth: .infinity)
                    }

                    if let venue = summary?.venue, !venue.isEmpty {
                        Text(venue)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }

                    Picker("Match Center", selection: $selectedTab) {
                        ForEach(MatchCenterTab.allCases) { tab in
                            Text(tab.rawValue).tag(tab)
                        }
                    }
                    .pickerStyle(.segmented)
                }
                .padding()
                .background(FjordTheme.card)

                switch selectedTab {
                case .streams:
                    streamsTab
                case .stats:
                    statsTab
                case .timeline:
                    timelineTab
                case .lineups:
                    lineupsTab
                }
            }
            .background(FjordTheme.canvas.ignoresSafeArea())
            .navigationTitle("Match Center")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
            .task {
                isLoadingSummary = true
                summary = try? await SportsService.shared.fetchMatchSummary(for: event)
                isLoadingSummary = false
            }
            .task(id: searchText) {
                try? await Task.sleep(nanoseconds: 150_000_000)
                searchResults = await appState.searchChannelsAsync(query: searchText, limit: 30)
            }
        }
    }

    private var streamsTab: some View {
        List {
            Section("Auto-Matched Channels") {
                if matchedChannels.isEmpty {
                    Text("No automatic matches found. Search below to fix & pin a channel manually.")
                        .foregroundStyle(.secondary)
                        .font(.subheadline)
                } else {
                    ForEach(matchedChannels) { channel in
                        Button {
                            appState.play(channel, expand: true, forEvent: event)
                            dismiss()
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(appState.displayName(for: channel))
                                        .font(.subheadline.bold())
                                        .foregroundStyle(.white)
                                    HStack(spacing: 6) {
                                        Text(channel.group)
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                        ForEach(appState.qualityBadges(for: channel), id: \.self) { badge in
                                            Text(badge)
                                                .font(.system(size: 9, weight: .bold))
                                                .foregroundStyle(FjordTheme.iceCyan)
                                                .padding(.horizontal, 5)
                                                .padding(.vertical, 1)
                                                .background(FjordTheme.electricBlue.opacity(0.2), in: Capsule())
                                        }
                                    }
                                }
                                Spacer()
                                Image(systemName: "play.circle.fill")
                                    .font(.title3)
                                    .foregroundStyle(FjordTheme.electricBlue)
                            }
                        }
                    }
                }
            }

            Section("Fix Channel (Pin Override)") {
                TextField("Search playlist...", text: $searchText)
                ForEach(searchResults) { channel in
                    Button {
                        appState.setManualOverride(eventID: event.id, channelID: channel.id)
                        appState.play(channel, expand: true, forEvent: event)
                        dismiss()
                    } label: {
                        HStack {
                            VStack(alignment: .leading) {
                                Text(appState.displayName(for: channel))
                                Text(channel.group).font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            Image(systemName: "pin.fill").foregroundStyle(FjordTheme.iceCyan)
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var statsTab: some View {
        if isLoadingSummary {
            Spacer()
            ProgressView("Loading Match Stats...").tint(FjordTheme.iceCyan)
            Spacer()
        } else if let stats = summary?.stats, !stats.isEmpty {
            List(stats) { row in
                HStack {
                    Text(row.awayValue)
                        .font(.subheadline.monospacedDigit().bold())
                        .foregroundStyle(.white)
                        .frame(width: 68, alignment: .leading)
                    Text(row.label)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .center)
                    Text(row.homeValue)
                        .font(.subheadline.monospacedDigit().bold())
                        .foregroundStyle(FjordTheme.iceCyan)
                        .frame(width: 68, alignment: .trailing)
                }
            }
        } else {
            Spacer()
            ContentUnavailableView("No Stats Yet", systemImage: "chart.bar", description: Text("Team stats appear once the match begins."))
            Spacer()
        }
    }

    @ViewBuilder
    private var timelineTab: some View {
        if isLoadingSummary {
            Spacer()
            ProgressView("Loading Match Timeline...").tint(FjordTheme.iceCyan)
            Spacer()
        } else if let events = summary?.keyEvents, !events.isEmpty {
            List(events) { item in
                HStack(alignment: .top, spacing: 10) {
                    Text(item.clock)
                        .font(.caption.monospacedDigit().bold())
                        .foregroundStyle(FjordTheme.iceCyan)
                        .frame(width: 48, alignment: .leading)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(item.title)
                            .font(.subheadline.bold())
                            .foregroundStyle(.white)
                        if !item.detail.isEmpty && item.detail != item.title {
                            Text(item.detail)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
        } else {
            Spacer()
            ContentUnavailableView("No Timeline Events", systemImage: "clock", description: Text("Goals, cards, and scoring plays will appear here."))
            Spacer()
        }
    }

    @ViewBuilder
    private var lineupsTab: some View {
        if isLoadingSummary {
            Spacer()
            ProgressView("Loading Lineups...").tint(FjordTheme.iceCyan)
            Spacer()
        } else if let lineups = summary?.lineups, !lineups.isEmpty {
            List {
                ForEach(lineups) { team in
                    Section(team.formation.isEmpty ? team.teamName : "\(team.teamName) (\(team.formation))") {
                        ForEach(team.players.filter { $0.isStarter }) { player in
                            HStack {
                                Text(player.jersey.isEmpty ? "•" : "#\(player.jersey)")
                                    .font(.caption.monospacedDigit().bold())
                                    .foregroundStyle(FjordTheme.iceCyan)
                                    .frame(width: 34, alignment: .leading)
                                Text(player.name)
                                    .font(.subheadline)
                                    .foregroundStyle(.white)
                                Spacer()
                                Text(player.position)
                                    .font(.caption2.bold())
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
        } else {
            Spacer()
            ContentUnavailableView("Lineups Not Published", systemImage: "person.3", description: Text("Starting lineups typically post 60 minutes before kickoff."))
            Spacer()
        }
    }
}
