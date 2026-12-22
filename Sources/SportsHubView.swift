import SwiftUI

struct SportsHubView: View {
    @EnvironmentObject var appState: AppState

    @State private var subTab: SportsSubTab = .mySports
    @State private var selectedCategory: SportCategory = .soccer
    @State private var selectedEvent: SportEvent?
    @State private var tableSheetLeague: SportLeague?
    @State private var showLeaguesSheet: Bool = false
    @State private var inlineQuery: String = ""

    private var leaguesInCategory: [SportLeague] {
        appState.orderedLeagues(for: selectedCategory)
    }

    private var liveCount: Int {
        appState.allKnownEvents.filter { $0.isLive }.count
    }

    private var currentTimeString: String {
        let df = DateFormatter()
        df.dateFormat = "h:mma"
        return df.string(from: Date()).uppercased()
    }

    private func matchesInlineQuery(_ event: SportEvent) -> Bool {
        let q = inlineQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return true }
        return event.homeTeam.localizedCaseInsensitiveContains(q) ||
               event.awayTeam.localizedCaseInsensitiveContains(q) ||
               event.league.displayName.localizedCaseInsensitiveContains(q) ||
               event.league.shortCode.localizedCaseInsensitiveContains(q)
    }

    /// Grouped-by-league sections for Nuvio-style "My Sports"
    private var mySportsGrouped: [(league: SportLeague, events: [SportEvent])] {
        let filtered = appState.allFavoriteEvents.filter { matchesInlineQuery($0) }
        let grouped = Dictionary(grouping: filtered, by: { $0.league })
        let orderedKeys = appState.favoriteLeagues.filter { !(grouped[$0]?.isEmpty ?? true) }
        let remainingKeys = grouped.keys.filter { !orderedKeys.contains($0) }.sorted { $0.displayName < $1.displayName }
        return (orderedKeys + remainingKeys).compactMap { league in
            guard let evs = grouped[league], !evs.isEmpty else { return nil }
            return (league: league, events: evs)
        }
    }

    private var followingEvents: [SportEvent] {
        appState.allKnownEvents.filter { appState.isEventPinned($0) && matchesInlineQuery($0) }
    }

    private var allEventsFiltered: [SportEvent] {
        appState.sportEvents.filter { matchesInlineQuery($0) }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                // Nuvio-Style Top Utility Bar + F Sport Brand
                HStack(spacing: 10) {
                    // Compact F Sport mark + VPN pill
                    HStack(spacing: 6) {
                        HStack(spacing: 2.5) {
                            RoundedRectangle(cornerRadius: 2)
                                .fill(FjordTheme.blueAccentGradient)
                                .frame(width: 3.5, height: 19)
                                .rotationEffect(.degrees(16))
                            RoundedRectangle(cornerRadius: 2)
                                .fill(FjordTheme.iceCyan)
                                .frame(width: 3.5, height: 15)
                                .rotationEffect(.degrees(16))
                                .offset(y: 2)
                        }
                        Text("F SPORT")
                            .font(.system(size: 15, weight: .black, design: .rounded))
                            .tracking(2.5)
                            .foregroundStyle(.white)

                    }

                    Spacer()

                    // Multiview
                    Button {
                        appState.isMultiViewPresented = true
                    } label: {
                        Image(systemName: "rectangle.grid.2x2")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(width: 34, height: 34)
                    }
                    .buttonStyle(.plain)

                    // Refresh
                    Button {
                        Task {
                            if subTab == .mySports || subTab == .following {
                                await appState.refreshMySportsAcrossLeagues()
                            } else {
                                await appState.refreshSports()
                            }
                        }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(width: 34, height: 34)
                    }
                    .buttonStyle(.plain)

                    // Manage Followed Leagues
                    Button {
                        showLeaguesSheet = true
                    } label: {
                        Image(systemName: "slider.horizontal.3")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(width: 34, height: 34)
                    }
                    .buttonStyle(.plain)

                    Text(currentTimeString)
                        .font(.caption.monospacedDigit().weight(.semibold))
                        .foregroundStyle(.secondary)

                    NuvioSettingsButton {
                        appState.isSettingsPresented = true
                    }
                }

                // Nuvio Outlined Sub-Tabs + Hide Scores Eye Icon
                HStack(spacing: 8) {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(SportsSubTab.allCases) { tab in
                                let active = subTab == tab
                                Button {
                                    subTab = tab
                                    if (tab == .mySports || tab == .following) && appState.allFavoriteEvents.isEmpty {
                                        Task { await appState.refreshMySportsAcrossLeagues() }
                                    }
                                } label: {
                                    HStack(spacing: 5) {
                                        Text(tab.rawValue)
                                        if tab == .allEvents && liveCount > 0 {
                                            Text("\(liveCount)")
                                                .font(.system(size: 10, weight: .bold))
                                                .padding(.horizontal, 5)
                                                .padding(.vertical, 1)
                                                .background(FjordTheme.liveRed, in: Capsule())
                                                .foregroundStyle(.white)
                                        }
                                    }
                                    .font(.subheadline.weight(active ? .bold : .semibold))
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 8)
                                    .background(
                                        active ? FjordTheme.cardElevated : Color.clear,
                                        in: RoundedRectangle(cornerRadius: 11, style: .continuous)
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 11, style: .continuous)
                                            .stroke(
                                                active ? FjordTheme.iceCyan : Color.white.opacity(0.18),
                                                lineWidth: active ? 1.4 : 1
                                            )
                                    )
                                    .foregroundStyle(active ? Color.white : Color.secondary)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    // Nuvio Hide Scores Eye Toggle
                    Button {
                        appState.hideScores.toggle()
                    } label: {
                        Image(systemName: appState.hideScores ? "eye.slash.fill" : "eye.fill")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(appState.hideScores ? FjordTheme.iceCyan : Color.white)
                            .frame(width: 36, height: 36)
                            .background(FjordTheme.card, in: Circle())
                            .overlay(Circle().stroke(FjordTheme.border, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }

                // Nuvio Inline Search Pill
                if subTab != .networks {
                    HStack(spacing: 10) {
                        TextField("Search games, teams, leagues...", text: $inlineQuery)
                            .font(.subheadline)
                            .foregroundStyle(.white)
                            .autocorrectionDisabled()
                        if !inlineQuery.isEmpty {
                            Button {
                                inlineQuery = ""
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundStyle(.secondary)
                            }
                            .buttonStyle(.plain)
                        } else {
                            Image(systemName: "magnifyingglass")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .background(FjordTheme.card, in: Capsule())
                    .overlay(Capsule().stroke(FjordTheme.border, lineWidth: 1))
                }

                // Day Switcher Strip (Yesterday through +5 days)
                if subTab != .networks {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(-1...5, id: \.self) { offset in
                                let active = appState.selectedDayOffset == offset
                                Button {
                                    Task {
                                        if subTab == .mySports || subTab == .following {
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
                                        .background(active ? FjordTheme.electricBlue.opacity(0.24) : FjordTheme.card, in: Capsule())
                                        .overlay(Capsule().stroke(active ? FjordTheme.electricBlue : FjordTheme.border, lineWidth: 1))
                                        .foregroundStyle(active ? FjordTheme.iceCyan : Color.secondary)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }

                // Category & League Picker (All Events tab)
                if subTab == .allEvents {
                    Picker("Category", selection: $selectedCategory) {
                        ForEach(SportCategory.allCases) { category in
                            Text(category.rawValue).tag(category)
                        }
                    }
                    .pickerStyle(.segmented)
                    .onChange(of: selectedCategory) { _, newCategory in
                        if let first = appState.orderedLeagues(for: newCategory).first {
                            Task { await appState.refreshSports(for: first) }
                        }
                    }

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(leaguesInCategory) { league in
                                let active = appState.selectedLeague == league
                                Button {
                                    Task { await appState.refreshSports(for: league) }
                                } label: {
                                    HStack(spacing: 4) {
                                        if appState.favoriteLeagues.contains(league) {
                                            Image(systemName: "star.fill")
                                                .font(.system(size: 9))
                                                .foregroundStyle(active ? Color.black : Color.white)
                                        }
                                        Text(league.displayName)
                                    }
                                    .font(.caption.weight(.semibold))
                                    .padding(.horizontal, 13)
                                    .padding(.vertical, 7)
                                    .background(active ? Color.white : FjordTheme.card, in: Capsule())
                                    .overlay(Capsule().stroke(active ? Color.white : FjordTheme.border, lineWidth: 1))
                                    .foregroundStyle(active ? Color.black : Color.white)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }

                // Main Content Area
                switch subTab {
                case .mySports:
                    mySportsNuvioSection
                case .allEvents:
                    allEventsSection
                case .following:
                    followingSection
                case .networks:
                    networksSection
                }
            }
            .padding(.horizontal)
            .padding(.top, 8)
            .padding(.bottom, 120)
        }
        .background(appState.appTheme.backgroundGradient.ignoresSafeArea())
        .sheet(item: $selectedEvent) { event in
            EventChannelsSheet(event: event)
                .environmentObject(appState)
        }
        .sheet(item: $tableSheetLeague) { league in
            LeagueStandingsSheet(league: league)
                .environmentObject(appState)
        }
        .sheet(isPresented: $showLeaguesSheet) {
            LeaguesManagerSheet()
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
                    if subTab == .mySports || subTab == .following {
                        await appState.refreshMySportsAcrossLeagues()
                    } else if subTab == .allEvents {
                        await appState.refreshSports()
                    }
                }
            }
        }
    }

    // MARK: - Nuvio-Style Grouped-by-League "My Sports" View

    @ViewBuilder
    private var mySportsNuvioSection: some View {
        if appState.isLoadingMySports && mySportsGrouped.isEmpty {
            VStack(spacing: 14) {
                ForEach(0..<3, id: \.self) { _ in
                    SkeletonMatchCard()
                }
            }
            .padding(.top, 8)
        } else if mySportsGrouped.isEmpty {
            ContentUnavailableView(
                "No Fixtures for \(dayLabel(for: appState.selectedDayOffset))",
                systemImage: "sportscourt",
                description: Text("Try another day pill above, or tap the slider icon at the top right to follow more leagues.")
            )
            .padding(.vertical, 40)
        } else {
            VStack(alignment: .leading, spacing: 20) {
                ForEach(mySportsGrouped, id: \.league.id) { section in
                    VStack(alignment: .leading, spacing: 12) {
                        // Nuvio League Pill Header with "Table >"
                        NuvioLeagueHeaderBar(
                            league: section.league,
                            subtitle: "League you follow • \(section.events.count) game\(section.events.count == 1 ? "" : "s")",
                            onTableTap: { tableSheetLeague = section.league }
                        )

                        // Horizontal Carousel of Gradient Match Cards
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
                                ForEach(section.events) { event in
                                    NuvioGradientMatchCard(
                                        event: event,
                                        matchedChannels: appState.matchedChannels(for: event),
                                        hideScores: appState.hideScores,
                                        isPinned: appState.isEventPinned(event),
                                        hasAlert: appState.scheduledAlertEventIDs.contains(event.id),
                                        gradientStyle: appState.cardGradientStyle,
                                        onToggleAlert: { Task { await appState.toggleKickoffAlert(for: event) } }
                                    )
                                    .frame(width: 278)
                                    .onTapGesture { selectedEvent = event }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // MARK: - All Events View (Single Selected League + Table > button)

    @ViewBuilder
    private var allEventsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            NuvioLeagueHeaderBar(
                league: appState.selectedLeague,
                subtitle: "\(allEventsFiltered.count) game\(allEventsFiltered.count == 1 ? "" : "s") • \(dayLabel(for: appState.selectedDayOffset))",
                onTableTap: { tableSheetLeague = appState.selectedLeague }
            )

            if appState.isLoadingSports && allEventsFiltered.isEmpty {
                VStack(spacing: 12) {
                    ForEach(0..<3, id: \.self) { _ in
                        SkeletonMatchCard()
                    }
                }
            } else if allEventsFiltered.isEmpty {
                ContentUnavailableView(
                    "No \(appState.selectedLeague.displayName) Fixtures",
                    systemImage: "sportscourt",
                    description: Text("Switch days or pick another league above.")
                )
                .padding(.vertical, 36)
            } else {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 300), spacing: 12)], spacing: 12) {
                    ForEach(allEventsFiltered) { event in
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
            }
        }
    }

    // MARK: - Following View (Pinned Teams Across All Leagues)

    @ViewBuilder
    private var followingSection: some View {
        if followingEvents.isEmpty {
            ContentUnavailableView(
                "No Pinned Team Games",
                systemImage: "pin.slash",
                description: Text("No games found for your pinned teams (\(appState.pinnedTeams.sorted().joined(separator: ", "))) on \(dayLabel(for: appState.selectedDayOffset)). Add teams in My Settings.")
            )
            .padding(.vertical, 40)
        } else {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 300), spacing: 12)], spacing: 12) {
                ForEach(followingEvents) { event in
                    NuvioGradientMatchCard(
                        event: event,
                        matchedChannels: appState.matchedChannels(for: event),
                        hideScores: appState.hideScores,
                        isPinned: true,
                        hasAlert: appState.scheduledAlertEventIDs.contains(event.id),
                        onToggleAlert: { Task { await appState.toggleKickoffAlert(for: event) } }
                    )
                    .onTapGesture { selectedEvent = event }
                }
            }
        }
    }

    // MARK: - League Networks View

    @ViewBuilder
    private var networksSection: some View {
        if appState.leagueNetworks.isEmpty {
            ContentUnavailableView(
                "No Sports Networks Detected",
                systemImage: "antenna.radiowaves.left.and.right",
                description: Text("Load your IPTV playlist in My Settings to surface ESPN, Sky Sports, TNT Sports, NFL Network, NBA TV, and more.")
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

// MARK: - Nuvio League Header Pill ("Premier League / League you follow / Table >")

struct NuvioLeagueHeaderBar: View {
    let league: SportLeague
    let subtitle: String
    let onTableTap: () -> Void

    private var badgeColor: Color {
        switch league {
        case .premierLeague: return Color(red: 0.38, green: 0.12, blue: 0.62)
        case .championsLeague: return Color(red: 0.08, green: 0.24, blue: 0.68)
        case .laLiga: return Color(red: 0.88, green: 0.22, blue: 0.20)
        case .serieA: return Color(red: 0.06, green: 0.48, blue: 0.82)
        case .bundesliga: return Color(red: 0.78, green: 0.12, blue: 0.16)
        case .nba, .wnba: return Color(red: 0.10, green: 0.36, blue: 0.76)
        case .nfl, .collegeFootball: return Color(red: 0.07, green: 0.28, blue: 0.54)
        case .nwsl, .wsl: return Color(red: 0.08, green: 0.56, blue: 0.78)
        default: return FjordTheme.deepBlue
        }
    }

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(badgeColor)
                    .frame(width: 38, height: 38)
                Image(systemName: league.sportSymbol)
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(.white)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(league.displayName)
                    .font(.headline.bold())
                    .foregroundStyle(.white)
                    .lineLimit(1)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer()

            Button(action: onTableTap) {
                HStack(spacing: 4) {
                    Text("Table")
                        .font(.subheadline.weight(.semibold))
                    Image(systemName: "chevron.right")
                        .font(.caption.bold())
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(FjordTheme.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(FjordTheme.border, lineWidth: 1)
        )
    }
}

// MARK: - Nuvio-Style Dual-Tone Gradient Match Card

struct NuvioGradientMatchCard: View {
    let event: SportEvent
    let matchedChannels: [Channel]
    let hideScores: Bool
    let isPinned: Bool
    let hasAlert: Bool
    var gradientStyle: CardGradientStyle = .teamColors
    let onToggleAlert: () -> Void

    private static let palettes: [(Color, Color)] = [
        (Color(red: 0.06, green: 0.18, blue: 0.54), Color(red: 0.42, green: 0.07, blue: 0.12)), // Royal Blue / Crimson
        (Color(red: 0.36, green: 0.28, blue: 0.06), Color(red: 0.36, green: 0.09, blue: 0.12)), // Gold / Atlético Red
        (Color(red: 0.28, green: 0.10, blue: 0.36), Color(red: 0.10, green: 0.12, blue: 0.18)), // Plum / Charcoal
        (Color(red: 0.42, green: 0.08, blue: 0.14), Color(red: 0.08, green: 0.22, blue: 0.36)), // Ruby / Navy
        (Color(red: 0.06, green: 0.32, blue: 0.28), Color(red: 0.12, green: 0.12, blue: 0.18)), // Emerald / Slate
        (Color(red: 0.08, green: 0.26, blue: 0.48), Color(red: 0.30, green: 0.16, blue: 0.08))  // Ocean / Amber
    ]

    private var cardGradientColors: [Color] {
        if gradientStyle == .minimal {
            return [FjordTheme.card, FjordTheme.card]
        }
        let hash = abs((event.awayTeam + event.homeTeam).hashValue)
        let fallback = Self.palettes[hash % Self.palettes.count]
        let away = Color.clubColor(primaryHex: event.awayColorHex, alternateHex: event.awayAltColorHex, fallback: fallback.0)
        let home = Color.clubColor(primaryHex: event.homeColorHex, alternateHex: event.homeAltColorHex, fallback: fallback.1)
        let intensity: Double = (gradientStyle == .teamColors) ? 0.68 : 0.36
        return [away.opacity(intensity), home.opacity(intensity)]
    }

    private var formattedKickoff: String {
        if event.isLive { return "LIVE • \(event.statusText)" }
        if event.state == .post { return event.statusText }
        let df = DateFormatter()
        df.dateFormat = "EEE d MMM h:mm a"
        return df.string(from: event.startTime)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Top Row: League code + Kickoff time / LIVE pill
            HStack(spacing: 6) {
                HStack(spacing: 5) {
                    Image(systemName: event.league.sportSymbol)
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(FjordTheme.iceCyan)
                    Text(event.league.shortCode)
                        .font(.caption.weight(.heavy))
                        .foregroundStyle(Color.white.opacity(0.85))
                }

                if isPinned {
                    Image(systemName: "pin.fill")
                        .font(.system(size: 10))
                        .foregroundStyle(FjordTheme.iceCyan)
                }

                Spacer()

                if event.isLive {
                    HStack(spacing: 4) {
                        Circle().fill(FjordTheme.liveRed).frame(width: 6, height: 6)
                        Text(formattedKickoff)
                            .font(.caption2.bold())
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(FjordTheme.liveRed.opacity(0.22), in: Capsule())
                    .foregroundStyle(FjordTheme.liveRed)
                } else {
                    Text(formattedKickoff)
                        .font(.caption.weight(.bold))
                        .foregroundStyle(Color.white.opacity(0.92))
                        .lineLimit(1)
                }
            }

            // Middle: Two Teams with circular white-backed badges + scores
            VStack(spacing: 9) {
                teamRow(name: event.awayTeam, logo: event.awayLogo, score: event.awayScore)
                teamRow(name: event.homeTeam, logo: event.homeLogo, score: event.homeScore)
            }

            Spacer(minLength: 2)

            // Bottom Row: Channel status ("Matched channel" or "Not on your channels") + Bell square button
            HStack(alignment: .center, spacing: 8) {
                if let topChannel = matchedChannels.first {
                    HStack(spacing: 5) {
                        Circle().fill(FjordTheme.matchGreen).frame(width: 6, height: 6)
                        Text(ChannelNameCleaner.cleanedName(topChannel.name))
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(FjordTheme.iceCyan)
                            .lineLimit(1)
                        if matchedChannels.count > 1 {
                            Text("+\(matchedChannels.count - 1)")
                                .font(.caption2.bold())
                                .foregroundStyle(FjordTheme.matchGreen)
                        }
                    }
                } else {
                    Text("Not on your channels")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(Color.white.opacity(0.55))
                        .lineLimit(1)
                }

                Spacer()

                Button(action: onToggleAlert) {
                    Image(systemName: hasAlert ? "bell.fill" : "bell")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(hasAlert ? FjordTheme.iceCyan : Color.white.opacity(0.85))
                        .frame(width: 34, height: 34)
                        .background(Color.black.opacity(0.35), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .stroke(Color.white.opacity(0.12), lineWidth: 1)
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(14)
        .background {
            ZStack {
                FjordTheme.card
                LinearGradient(
                    colors: cardGradientColors,
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                LinearGradient(
                    colors: [Color.black.opacity(0.15), Color.black.opacity(0.45)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(
                    event.isLive ? FjordTheme.electricBlue : Color.white.opacity(0.10),
                    lineWidth: event.isLive ? 1.6 : 1
                )
        )
    }

    private func teamRow(name: String, logo: URL?, score: String) -> some View {
        HStack(spacing: 10) {
            ZStack {
                Circle()
                    .fill(Color.white.opacity(0.92))
                    .frame(width: 26, height: 26)
                AsyncImage(url: logo) { image in
                    image.resizable().scaledToFit().padding(3)
                } placeholder: {
                    Image(systemName: "shield.fill")
                        .font(.caption2)
                        .foregroundStyle(.gray)
                }
                .frame(width: 24, height: 24)
            }

            Text(name)
                .font(.subheadline.weight(.bold))
                .foregroundStyle(.white)
                .lineLimit(1)

            Spacer()

            if event.state != .pre {
                Text(hideScores ? "—" : score)
                    .font(.headline.monospacedDigit().bold())
                    .foregroundStyle(hideScores ? Color.secondary : Color.white)
            }
        }
    }
}

// Keep CompactMatchCard alias for HomeView / SearchView compatibility
struct CompactMatchCard: View {
    let event: SportEvent
    let matchedChannels: [Channel]
    let hideScores: Bool
    let isPinned: Bool
    let hasAlert: Bool
    var showLeagueBadge: Bool = false
    let onToggleAlert: () -> Void

    var body: some View {
        NuvioGradientMatchCard(
            event: event,
            matchedChannels: matchedChannels,
            hideScores: hideScores,
            isPinned: isPinned,
            hasAlert: hasAlert,
            onToggleAlert: onToggleAlert
        )
    }
}

// MARK: - Dedicated Standings Table Sheet (Opened from "Table >" on any League Header)

struct LeagueStandingsSheet: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) private var dismiss
    let league: SportLeague

    @State private var groups: [StandingGroup] = []
    @State private var isLoading: Bool = true

    var body: some View {
        NavigationStack {
            Group {
                if isLoading {
                    ProgressView("Loading \(league.displayName) Table...")
                        .tint(FjordTheme.iceCyan)
                } else if groups.isEmpty {
                    ContentUnavailableView(
                        "No Table Available",
                        systemImage: "list.number",
                        description: Text("Standings are not published for \(league.displayName) right now.")
                    )
                } else {
                    ScrollView {
                        VStack(spacing: 16) {
                            ForEach(groups) { group in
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
                        .padding()
                    }
                }
            }
            .background(Color.black.ignoresSafeArea())
            .navigationTitle("\(league.displayName) Table")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
            .task {
                isLoading = true
                groups = (try? await SportsService.shared.fetchStandings(for: league)) ?? []
                isLoading = false
            }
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

    private var matchedDetails: [MatchedChannel] {
        appState.matchedDetails(for: event)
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
            Section("Verified Matched Channels") {
                if matchedDetails.isEmpty {
                    Text("Not on your channels automatically. Search your playlist below to assign & pin a stream for this game.")
                        .foregroundStyle(.secondary)
                        .font(.subheadline)
                } else {
                    ForEach(matchedDetails) { item in
                        let channel = item.channel
                        Button {
                            HapticsManager.light()
                            appState.play(channel, expand: true, forEvent: event)
                            dismiss()
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 3) {
                                    HStack(spacing: 6) {
                                        Text(appState.displayName(for: channel))
                                            .font(.subheadline.bold())
                                            .foregroundStyle(.white)
                                            .lineLimit(1)
                                        Text(item.reason.rawValue)
                                            .font(.system(size: 9, weight: .heavy))
                                            .foregroundStyle(item.reason == .directMatchup || item.reason == .pinned ? Color.black : Color.white)
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 2)
                                            .background(
                                                (item.reason == .directMatchup || item.reason == .pinned ? FjordTheme.matchGreen : appState.appTheme.accentColor.opacity(0.45)),
                                                in: Capsule()
                                            )
                                    }
                                    HStack(spacing: 6) {
                                        Text(channel.group)
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                        ForEach(appState.qualityBadges(for: channel), id: \.self) { badge in
                                            Text(badge)
                                                .font(.system(size: 9, weight: .bold))
                                                .foregroundStyle(.white)
                                                .padding(.horizontal, 5)
                                                .padding(.vertical, 1)
                                                .background(Color.white.opacity(0.16), in: Capsule())
                                        }
                                    }
                                }
                                Spacer()
                                Image(systemName: "play.circle.fill")
                                    .font(.title3)
                                    .foregroundStyle(appState.appTheme.accentColor)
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
