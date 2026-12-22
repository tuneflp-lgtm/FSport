import SwiftUI

struct SportsHubView: View {
    @EnvironmentObject var appState: AppState
    @ObservedObject private var vpnMonitor = VPNMonitor.shared

    @State private var subTab: SportsSubTab = .allEvents
    @State private var selectedCategory: SportCategory = .soccer
    @State private var selectedEvent: SportEvent?

    private var leaguesInCategory: [SportLeague] {
        appState.orderedLeagues(for: selectedCategory)
    }

    private var liveCount: Int {
        appState.sportEvents.filter { $0.isLive }.count
    }

    private var displayedEvents: [SportEvent] {
        if subTab == .mySports {
            let pinned = appState.sportEvents.filter { appState.isEventPinned($0) || $0.isLive }
            return pinned.isEmpty ? appState.sportEvents : pinned
        }
        return appState.sportEvents
    }

    private var leagueNetworks: [Channel] {
        ChannelMatcher.detectLeagueNetworks(
            from: appState.filteredChannels,
            prioritizeQuality: appState.qualityPriorityEnabled
        )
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
                            await appState.refreshSports()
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
                                }
                            } label: {
                                HStack(spacing: 5) {
                                    Text(tab.rawValue)
                                    if tab == .allEvents && liveCount > 0 {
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
                                    Task { await appState.refreshSports(dayOffset: offset) }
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

                // Sport Category & League Filter Pills (shown for Events & Tables)
                if subTab != .networks {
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
            if appState.sportEvents.isEmpty {
                await appState.refreshSports()
            }
        }
        .task(id: appState.scoreRefreshInterval) {
            guard appState.scoreRefreshInterval != .manual else { return }
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: UInt64(appState.scoreRefreshInterval.rawValue) * 1_000_000_000)
                if !Task.isCancelled && (subTab == .allEvents || subTab == .mySports) {
                    await appState.refreshSports()
                }
            }
        }
    }

    @ViewBuilder
    private var eventsSection: some View {
        if appState.isLoadingSports {
            HStack {
                Spacer()
                ProgressView("Loading \(appState.selectedLeague.displayName)...")
                    .tint(FjordTheme.iceCyan)
                    .padding(.vertical, 40)
                Spacer()
            }
        } else if displayedEvents.isEmpty {
            ContentUnavailableView(
                "No \(appState.selectedLeague.displayName) Fixtures",
                systemImage: "sportscourt",
                description: Text("Switch days or pick another league above.")
            )
            .padding(.vertical, 40)
        } else {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 300), spacing: 12)], spacing: 12) {
                ForEach(displayedEvents) { event in
                    let matched = ChannelMatcher.matchChannels(
                        for: event,
                        from: appState.filteredChannels,
                        manualOverrideID: appState.manualChannelOverrides[event.id],
                        preferredRegions: appState.selectedRegions,
                        prioritizeQuality: appState.qualityPriorityEnabled
                    )
                    CompactMatchCard(
                        event: event,
                        matchedChannels: matched,
                        hideScores: appState.hideScores,
                        isPinned: appState.isEventPinned(event),
                        hasAlert: appState.scheduledAlertEventIDs.contains(event.id),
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
        if leagueNetworks.isEmpty {
            ContentUnavailableView(
                "No Sports Networks Detected",
                systemImage: "antenna.radiowaves.left.and.right",
                description: Text("Load your IPTV playlist in My Fjord to surface ESPN, Sky Sports, TNT Sports, NFL Network, NBA TV, and more.")
            )
            .padding(.vertical, 40)
        } else {
            LazyVStack(spacing: 8) {
                ForEach(leagueNetworks) { channel in
                    ChannelRowCard(
                        channel: channel,
                        cleanName: appState.cleanChannelNames,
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
    let onToggleAlert: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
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
                    Text("Tap to assign channel")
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

struct EventChannelsSheet: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) private var dismiss
    let event: SportEvent
    @State private var searchText = ""

    var matchedChannels: [Channel] {
        ChannelMatcher.matchChannels(
            for: event,
            from: appState.filteredChannels,
            manualOverrideID: appState.manualChannelOverrides[event.id],
            preferredRegions: appState.selectedRegions,
            prioritizeQuality: appState.qualityPriorityEnabled
        )
    }

    var allFiltered: [Channel] {
        if searchText.isEmpty { return [] }
        return appState.filteredChannels.filter {
            $0.name.localizedCaseInsensitiveContains(searchText) ||
            $0.group.localizedCaseInsensitiveContains(searchText)
        }
    }

    var body: some View {
        NavigationStack {
            List {
                Section("Auto-Matched Channels") {
                    if matchedChannels.isEmpty {
                        Text("No automatic matches found. Search below to fix & pin a channel manually.")
                            .foregroundStyle(.secondary)
                            .font(.subheadline)
                    } else {
                        ForEach(matchedChannels) { channel in
                            Button {
                                appState.play(channel)
                                dismiss()
                            } label: {
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(channel.displayName(clean: appState.cleanChannelNames))
                                            .font(.headline)
                                            .foregroundStyle(.white)
                                        Text(channel.group)
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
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
                    ForEach(Array(allFiltered.prefix(25))) { channel in
                        Button {
                            appState.setManualOverride(eventID: event.id, channelID: channel.id)
                            appState.play(channel)
                            dismiss()
                        } label: {
                            HStack {
                                VStack(alignment: .leading) {
                                    Text(channel.displayName(clean: appState.cleanChannelNames))
                                    Text(channel.group).font(.caption).foregroundStyle(.secondary)
                                }
                                Spacer()
                                Image(systemName: "pin.fill").foregroundStyle(FjordTheme.iceCyan)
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
    }
}
