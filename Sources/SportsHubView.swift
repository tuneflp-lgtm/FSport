import SwiftUI

struct SportsHubView: View {
    @EnvironmentObject var appState: AppState

    @State private var subTab: SportsSubTab = .mySports
    @State private var allEventsSportFilter: AllEventsSportFilter = .all
    @State private var expandedAllLeagues: Set<SportLeague> = []
    @State private var selectedEvent: SportEvent?
    @State private var tableSheetLeague: SportLeague?
    @State private var showLeaguesSheet: Bool = false
    @State private var showPickTeamsSheet: Bool = false
    @State private var showFollowNameAlert: Bool = false
    @State private var showExcludeSheet: Bool = false
    @State private var newFollowName: String = ""
    @State private var assignNetworkTarget: SportsNetworkDefinition?
    @State private var networkFeedsTarget: (def: SportsNetworkDefinition, channels: [Channel])?
    @State private var inlineQuery: String = ""
    @State private var myHeroIndex: Int = 0
    @State private var allHeroIndex: Int = 0

    private var currentTimeString: String {
        let df = DateFormatter()
        df.dateFormat = "h:mma"
        return df.string(from: Date()).uppercased()
    }

    private func matchesInlineQuery(_ event: SportEvent) -> Bool {
        if appState.isEventExcluded(event) { return false }
        let q = inlineQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return true }
        return event.homeTeam.localizedCaseInsensitiveContains(q) ||
               event.awayTeam.localizedCaseInsensitiveContains(q) ||
               event.homeFullName.localizedCaseInsensitiveContains(q) ||
               event.awayFullName.localizedCaseInsensitiveContains(q) ||
               event.league.displayName.localizedCaseInsensitiveContains(q) ||
               event.league.shortCode.localizedCaseInsensitiveContains(q)
    }

    // MARK: - My Sports Projections

    private var pinnedTeamEvents: [SportEvent] {
        appState.allKnownEvents.filter { appState.isEventPinned($0) && matchesInlineQuery($0) }
    }

    private var mySportsUpcoming: [SportEvent] {
        let pool = appState.allFavoriteEvents.isEmpty ? appState.allKnownEvents : appState.allFavoriteEvents
        return pool.filter { matchesInlineQuery($0) }
    }

    private var mySportsGroupedByLeague: [(league: SportLeague, events: [SportEvent])] {
        let filtered = mySportsUpcoming
        let grouped = Dictionary(grouping: filtered, by: { $0.league })
        let orderedKeys = appState.favoriteLeagues.filter { !(grouped[$0]?.isEmpty ?? true) }
        let remainingKeys = grouped.keys.filter { !orderedKeys.contains($0) }.sorted { $0.displayName < $1.displayName }
        return (orderedKeys + remainingKeys).compactMap { league in
            guard let evs = grouped[league], !evs.isEmpty else { return nil }
            return (league: league, events: evs)
        }
    }

    // MARK: - All Events Projections

    private var allEventsFilteredPool: [SportEvent] {
        let source = appState.allEventsBoard.isEmpty ? appState.allKnownEvents : appState.allEventsBoard
        return source.filter { ev in
            allEventsSportFilter.matches(league: ev.league) && matchesInlineQuery(ev)
        }
    }

    private var allEventsLiveHero: [SportEvent] {
        let live = allEventsFilteredPool.filter { $0.isLive }
        return Array((live.isEmpty ? allEventsFilteredPool : live).prefix(6))
    }

    private var liveOnYourChannels: [SportEvent] {
        allEventsFilteredPool.filter { !appState.matchedChannels(for: $0).isEmpty && ($0.isLive || $0.state == .pre) }
    }

    private var filteredLeaguesDirectory: [SportLeague] {
        SportLeague.allCases.filter { !appState.hiddenLeagues.contains($0) && allEventsSportFilter.matches(league: $0) }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                // Nuvio Top Utility Row
                HStack(spacing: 10) {
                    Text("F SPORT")
                        .font(.system(size: 16, weight: .black))
                        .tracking(2.0)
                        .foregroundStyle(.white)

                    Spacer()

                    Button {
                        HapticsManager.light()
                        appState.isMultiViewPresented = true
                    } label: {
                        Image(systemName: "rectangle.grid.2x2")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(width: 34, height: 34)
                    }
                    .buttonStyle(.plain)

                    Button {
                        HapticsManager.light()
                        Task {
                            if subTab == .allEvents {
                                await appState.refreshAllEventsBoard()
                            } else {
                                await appState.refreshMySportsAcrossLeagues()
                            }
                        }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(width: 34, height: 34)
                    }
                    .buttonStyle(.plain)

                    Button {
                        HapticsManager.light()
                        showLeaguesSheet = true
                    } label: {
                        Image(systemName: "slider.horizontal.3")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(width: 34, height: 34)
                    }
                    .buttonStyle(.plain)

                    VStack(alignment: .trailing, spacing: 2) {
                        NuvioSettingsButton {
                            appState.isSettingsPresented = true
                        }
                        Text(currentTimeString)
                            .font(.system(size: 11, weight: .semibold).monospacedDigit())
                            .foregroundStyle(FjordTheme.mutedText)
                    }
                }

                // Nuvio 4 Outlined Sub-Tabs + Hide Scores Eye Icon
                HStack(spacing: 8) {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(SportsSubTab.allCases) { tab in
                                let active = subTab == tab
                                Button {
                                    HapticsManager.selection()
                                    subTab = tab
                                    if tab == .mySports && appState.allFavoriteEvents.isEmpty {
                                        Task { await appState.refreshMySportsAcrossLeagues() }
                                    } else if tab == .allEvents && appState.allEventsBoard.isEmpty {
                                        Task { await appState.refreshAllEventsBoard() }
                                    }
                                } label: {
                                    Text(tab.rawValue)
                                        .font(NuvioTypography.pill)
                                        .lineLimit(1)
                                        .padding(.horizontal, 14)
                                        .padding(.vertical, 8)
                                        .background(
                                            active ? FjordTheme.cardElevated : Color.clear,
                                            in: RoundedRectangle(cornerRadius: 11, style: .continuous)
                                        )
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 11, style: .continuous)
                                                .stroke(
                                                    active ? Color.white : Color.white.opacity(0.18),
                                                    lineWidth: active ? 1.4 : 1
                                                )
                                        )
                                        .foregroundStyle(active ? Color.white : FjordTheme.mutedText)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    Button {
                        HapticsManager.light()
                        appState.hideScores.toggle()
                    } label: {
                        Image(systemName: appState.hideScores ? "eye.slash.fill" : "eye.fill")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(appState.hideScores ? appState.appTheme.accentColor : Color.white)
                            .frame(width: 36, height: 36)
                            .background(FjordTheme.card, in: Circle())
                            .overlay(Circle().stroke(FjordTheme.border, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }

                // Inline Search Bar (My Sports & All Events)
                if subTab == .mySports || subTab == .allEvents {
                    HStack(spacing: 10) {
                        TextField("Search games, teams, leagues...", text: $inlineQuery)
                            .font(.system(size: 15))
                            .foregroundStyle(.white)
                            .autocorrectionDisabled()
                        if !inlineQuery.isEmpty {
                            Button {
                                inlineQuery = ""
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundStyle(FjordTheme.mutedText)
                            }
                            .buttonStyle(.plain)
                        } else {
                            Image(systemName: "magnifyingglass")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(FjordTheme.mutedText)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .background(FjordTheme.card, in: Capsule())
                    .overlay(Capsule().stroke(FjordTheme.border, lineWidth: 1))
                }

                // Main Content per Sub-Tab
                switch subTab {
                case .mySports:
                    mySportsSection
                case .allEvents:
                    allEventsSection
                case .following:
                    followingSection
                case .networks:
                    networksSection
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
        .sheet(item: $tableSheetLeague) { league in
            LeagueStandingsSheet(league: league)
                .environmentObject(appState)
        }
        .sheet(isPresented: $showLeaguesSheet) {
            LeaguesManagerSheet()
                .environmentObject(appState)
        }
        .sheet(isPresented: $showPickTeamsSheet) {
            PickTeamsSheet()
                .environmentObject(appState)
        }
        .sheet(isPresented: $showExcludeSheet) {
            ExcludeTitlesSheet()
                .environmentObject(appState)
        }
        .sheet(item: $assignNetworkTarget) { def in
            AssignNetworkChannelSheet(network: def)
                .environmentObject(appState)
        }
        .sheet(isPresented: Binding(get: { networkFeedsTarget != nil }, set: { if !$0 { networkFeedsTarget = nil } })) {
            if let target = networkFeedsTarget {
                NetworkFeedsPickerSheet(network: target.def, channels: target.channels)
                    .environmentObject(appState)
                    .presentationDetents([.medium, .large])
            }
        }
        .alert("Follow a Team or Name", isPresented: $showFollowNameAlert) {
            TextField("e.g. Man United, Lakers, Arsenal", text: $newFollowName)
            Button("Cancel", role: .cancel) { newFollowName = "" }
            Button("Follow") {
                let trimmed = newFollowName.trimmingCharacters(in: .whitespacesAndNewlines)
                if !trimmed.isEmpty {
                    appState.togglePinnedTeam(trimmed)
                    appState.showToast("Following \(trimmed)")
                }
                newFollowName = ""
            }
        }
        .task {
            if appState.allFavoriteEvents.isEmpty {
                await appState.refreshMySportsAcrossLeagues()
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
                        await appState.refreshAllEventsBoard()
                    }
                }
            }
        }
    }

    // MARK: - 1. Nuvio "My Sports" Tab (Pinned-Team Hero + Live & Upcoming + Per-Team & Per-League Sections)

    @ViewBuilder
    private var mySportsSection: some View {
        VStack(alignment: .leading, spacing: 18) {
            daySwitcherRow(forAllEvents: false)

            if appState.isLoadingMySports && mySportsUpcoming.isEmpty {
                VStack(spacing: 14) {
                    ForEach(0..<3, id: \.self) { _ in SkeletonMatchCard() }
                }
            } else if mySportsUpcoming.isEmpty {
                ContentUnavailableView(
                    "No Fixtures for \(dayLabel(for: appState.selectedDayOffset))",
                    systemImage: "sportscourt",
                    description: Text("Switch days above or tap the slider icon at the top right to follow more leagues.")
                )
                .padding(.vertical, 40)
            } else {
                // Pinned-Team Hero Carousel ("Your teams • Premier League")
                let heroEvents = pinnedTeamEvents.isEmpty ? Array(mySportsUpcoming.prefix(4)) : Array(pinnedTeamEvents.prefix(5))
                if !heroEvents.isEmpty {
                    TabView(selection: $myHeroIndex) {
                        ForEach(Array(heroEvents.enumerated()), id: \.element.id) { idx, event in
                            NuvioMyTeamsHeroCard(
                                event: event,
                                isAwayPinned: isTeamPinned(event.awayTeam, full: event.awayFullName),
                                isHomePinned: isTeamPinned(event.homeTeam, full: event.homeFullName),
                                matchedChannels: appState.matchedChannels(for: event),
                                hideScores: appState.hideScores,
                                gradientStyle: appState.cardGradientStyle,
                                pageIndex: idx,
                                totalPages: heroEvents.count
                            )
                            .onTapGesture { selectedEvent = event }
                            .tag(idx)
                        }
                    }
                    .tabViewStyle(.page(indexDisplayMode: .never))
                    .frame(height: 232)
                }

                // "Live & Upcoming" Horizontal Row
                VStack(alignment: .leading, spacing: 12) {
                    Text("Live & Upcoming")
                        .font(NuvioTypography.sectionHeader)
                        .foregroundStyle(.white)

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 12) {
                            ForEach(Array(mySportsUpcoming.prefix(12))) { event in
                                NuvioGradientMatchCard(
                                    event: event,
                                    matchedChannels: appState.matchedChannels(for: event),
                                    hideScores: appState.hideScores,
                                    isAwayPinned: isTeamPinned(event.awayTeam, full: event.awayFullName),
                                    isHomePinned: isTeamPinned(event.homeTeam, full: event.homeFullName),
                                    hasAlert: appState.scheduledAlertEventIDs.contains(event.id),
                                    gradientStyle: appState.cardGradientStyle,
                                    onToggleAlert: { Task { await appState.toggleKickoffAlert(for: event) } }
                                )
                                .frame(width: 282)
                                .onTapGesture { selectedEvent = event }
                            }
                        }
                    }
                }

                // Per-Team Club-Tinted Sections (e.g. Man United / Man City)
                ForEach(appState.pinnedTeamsOrder, id: \.self) { team in
                    let teamGames = mySportsUpcoming.filter {
                        $0.homeTeam.localizedCaseInsensitiveContains(team) ||
                        $0.awayTeam.localizedCaseInsensitiveContains(team) ||
                        $0.homeFullName.localizedCaseInsensitiveContains(team) ||
                        $0.awayFullName.localizedCaseInsensitiveContains(team)
                    }
                    if let firstGame = teamGames.first {
                        VStack(alignment: .leading, spacing: 12) {
                            NuvioTeamHeaderBar(
                                teamName: team,
                                subtitle: "\(firstGame.league.displayName) • \(teamGames.count) game\(teamGames.count == 1 ? "" : "s")",
                                logoURL: appState.cachedLogoURL(forTeam: team),
                                tintColor: ClubColorDirectory.singleTeamColor(teamName: team),
                                onTableTap: { tableSheetLeague = firstGame.league }
                            )

                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 12) {
                                    ForEach(teamGames) { event in
                                        NuvioGradientMatchCard(
                                            event: event,
                                            matchedChannels: appState.matchedChannels(for: event),
                                            hideScores: appState.hideScores,
                                            isAwayPinned: isTeamPinned(event.awayTeam, full: event.awayFullName),
                                            isHomePinned: isTeamPinned(event.homeTeam, full: event.homeFullName),
                                            hasAlert: appState.scheduledAlertEventIDs.contains(event.id),
                                            gradientStyle: appState.cardGradientStyle,
                                            onToggleAlert: { Task { await appState.toggleKickoffAlert(for: event) } }
                                        )
                                        .frame(width: 282)
                                        .onTapGesture { selectedEvent = event }
                                    }
                                }
                            }
                        }
                    }
                }

                // Followed League Sections (Official League Logo + Table > + Horizontal Match Cards)
                ForEach(mySportsGroupedByLeague, id: \.league.id) { section in
                    VStack(alignment: .leading, spacing: 12) {
                        NuvioLeagueHeaderBar(
                            league: section.league,
                            subtitle: "League you follow • \(section.events.count) game\(section.events.count == 1 ? "" : "s")",
                            onTableTap: { tableSheetLeague = section.league }
                        )

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
                                ForEach(section.events) { event in
                                    NuvioGradientMatchCard(
                                        event: event,
                                        matchedChannels: appState.matchedChannels(for: event),
                                        hideScores: appState.hideScores,
                                        isAwayPinned: isTeamPinned(event.awayTeam, full: event.awayFullName),
                                        isHomePinned: isTeamPinned(event.homeTeam, full: event.homeFullName),
                                        hasAlert: appState.scheduledAlertEventIDs.contains(event.id),
                                        gradientStyle: appState.cardGradientStyle,
                                        onToggleAlert: { Task { await appState.toggleKickoffAlert(for: event) } }
                                    )
                                    .frame(width: 282)
                                    .onTapGesture { selectedEvent = event }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // MARK: - 2. Nuvio "All Events" Tab (Sport Icon Pills + Day Strip + Live Hero + Live on Your Channels + Leagues Directory)

    @ViewBuilder
    private var allEventsSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Sport Icon Filter Pills (All, American Football, Basketball, Hockey, Soccer, Baseball, More)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(AllEventsSportFilter.allCases) { filter in
                        let active = allEventsSportFilter == filter
                        Button {
                            HapticsManager.selection()
                            allEventsSportFilter = filter
                        } label: {
                            HStack(spacing: 6) {
                                if let emoji = filter.emoji {
                                    Text(emoji).font(.system(size: 14))
                                }
                                Text(filter.rawValue)
                                    .font(NuvioTypography.pill)
                                    .lineLimit(1)
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(active ? FjordTheme.cardElevated : Color.clear, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 11, style: .continuous)
                                    .stroke(active ? Color.white : Color.white.opacity(0.18), lineWidth: active ? 1.4 : 1)
                            )
                            .foregroundStyle(active ? Color.white : FjordTheme.mutedText)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            // Day Switcher Row
            daySwitcherRow(forAllEvents: true)

            if appState.isLoadingAllEventsBoard && allEventsFilteredPool.isEmpty {
                VStack(spacing: 12) {
                    ForEach(0..<3, id: \.self) { _ in SkeletonMatchCard() }
                }
            } else {
                // Live Featured Hero Carousel (Nuvio Style: LIVE + Amber Clock, Crests, 32pt Score, Records, Channel Strip)
                if !allEventsLiveHero.isEmpty {
                    TabView(selection: $allHeroIndex) {
                        ForEach(Array(allEventsLiveHero.enumerated()), id: \.element.id) { idx, event in
                            NuvioAllEventsHeroCard(
                                event: event,
                                matchedChannels: appState.matchedChannels(for: event),
                                hideScores: appState.hideScores,
                                gradientStyle: appState.cardGradientStyle,
                                pageIndex: idx,
                                totalPages: allEventsLiveHero.count
                            )
                            .onTapGesture { selectedEvent = event }
                            .tag(idx)
                        }
                    }
                    .tabViewStyle(.page(indexDisplayMode: .never))
                    .frame(height: 238)
                }

                // "Live on your channels" Shelf
                if !liveOnYourChannels.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 8) {
                            Image(systemName: "play.tv")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(.white)
                            Text("Live on your channels")
                                .font(NuvioTypography.sectionHeader)
                                .foregroundStyle(.white)
                            Text("\(liveOnYourChannels.count)")
                                .font(.system(size: 14, weight: .semibold).monospacedDigit())
                                .foregroundStyle(FjordTheme.mutedText)
                        }

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
                                ForEach(Array(liveOnYourChannels.prefix(15))) { event in
                                    let channels = appState.matchedChannels(for: event)
                                    NuvioLiveOnChannelCard(
                                        event: event,
                                        channels: channels,
                                        displayName: channels.first.map { appState.displayName(for: $0) } ?? "",
                                        hideScores: appState.hideScores,
                                        onWatchTap: {
                                            HapticsManager.light()
                                            if let first = channels.first {
                                                appState.play(first, expand: true, forEvent: event)
                                            } else {
                                                selectedEvent = event
                                            }
                                        }
                                    )
                                    .onTapGesture { selectedEvent = event }
                                }
                            }
                        }
                    }
                }

                // "Leagues" Directory Header + Edit League List + Open all
                VStack(alignment: .leading, spacing: 12) {
                    HStack(alignment: .firstTextBaseline) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Leagues")
                                .font(NuvioTypography.sectionHeader)
                                .foregroundStyle(.white)
                            Text("Showing \(filteredLeaguesDirectory.count) leagues")
                                .font(NuvioTypography.barSubtitle)
                                .foregroundStyle(FjordTheme.mutedText)
                        }
                        Spacer()
                        Button("Edit League List") {
                            showLeaguesSheet = true
                        }
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.white)
                        .buttonStyle(.plain)

                        Button(expandedAllLeagues.isEmpty ? "Open all" : "Collapse") {
                            HapticsManager.selection()
                            if expandedAllLeagues.isEmpty {
                                expandedAllLeagues = Set(filteredLeaguesDirectory)
                            } else {
                                expandedAllLeagues.removeAll()
                            }
                        }
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.leading, 10)
                        .buttonStyle(.plain)
                    }

                    ForEach(filteredLeaguesDirectory) { league in
                        let leagueEvents = allEventsFilteredPool.filter { $0.league == league }
                        let liveInLeague = leagueEvents.filter { $0.isLive }.count
                        let isExpanded = expandedAllLeagues.contains(league)

                        VStack(spacing: 10) {
                            HStack(spacing: 12) {
                                OfficialLeagueLogoView(league: league, size: 36, cornerRadius: 10)

                                VStack(alignment: .leading, spacing: 2) {
                                    HStack(spacing: 6) {
                                        Text(league.displayName)
                                            .font(NuvioTypography.barTitle)
                                            .foregroundStyle(.white)
                                        if liveInLeague > 0 {
                                            Text("\(liveInLeague) live")
                                                .font(.system(size: 10, weight: .heavy))
                                                .foregroundStyle(.white)
                                                .padding(.horizontal, 6)
                                                .padding(.vertical, 2)
                                                .background(FjordTheme.liveRed, in: Capsule())
                                        }
                                    }
                                    Text("\(leagueEvents.count) game\(leagueEvents.count == 1 ? "" : "s") • \(dayLabel(for: appState.selectedDayOffset))")
                                        .font(NuvioTypography.barSubtitle)
                                        .foregroundStyle(FjordTheme.mutedText)
                                }

                                Spacer()

                                Button {
                                    tableSheetLeague = league
                                } label: {
                                    Text("Table >")
                                        .font(.system(size: 13, weight: .semibold))
                                        .foregroundStyle(FjordTheme.mutedText)
                                }
                                .buttonStyle(.plain)

                                Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                                    .font(.caption.bold())
                                    .foregroundStyle(FjordTheme.mutedText)
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 10)
                            .background(FjordTheme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(FjordTheme.border, lineWidth: 1))
                            .contentShape(Rectangle())
                            .onTapGesture {
                                HapticsManager.selection()
                                withAnimation(.easeInOut(duration: 0.2)) {
                                    if expandedAllLeagues.contains(league) {
                                        expandedAllLeagues.remove(league)
                                    } else {
                                        expandedAllLeagues.insert(league)
                                        if leagueEvents.isEmpty {
                                            Task {
                                                if let fetched = try? await SportsService.shared.fetchEvents(for: league, date: appState.targetDate()) {
                                                    let existing = Set(appState.allEventsBoard.map { $0.id })
                                                    let newOnes = fetched.filter { !existing.contains($0.id) }
                                                    appState.allEventsBoard.append(contentsOf: newOnes)
                                                }
                                            }
                                        }
                                    }
                                }
                            }

                            if isExpanded {
                                if leagueEvents.isEmpty {
                                    Text("No \(league.displayName) fixtures scheduled for \(dayLabel(for: appState.selectedDayOffset)).")
                                        .font(.caption)
                                        .foregroundStyle(FjordTheme.mutedText)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .padding(.horizontal, 6)
                                } else {
                                    ScrollView(.horizontal, showsIndicators: false) {
                                        HStack(spacing: 12) {
                                            ForEach(leagueEvents) { event in
                                                NuvioGradientMatchCard(
                                                    event: event,
                                                    matchedChannels: appState.matchedChannels(for: event),
                                                    hideScores: appState.hideScores,
                                                    isAwayPinned: isTeamPinned(event.awayTeam, full: event.awayFullName),
                                                    isHomePinned: isTeamPinned(event.homeTeam, full: event.homeFullName),
                                                    hasAlert: appState.scheduledAlertEventIDs.contains(event.id),
                                                    gradientStyle: appState.cardGradientStyle,
                                                    onToggleAlert: { Task { await appState.toggleKickoffAlert(for: event) } }
                                                )
                                                .frame(width: 282)
                                                .onTapGesture { selectedEvent = event }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // MARK: - 3. Nuvio "Following" Tab (3-Button Action Row + Reorderable Teams & Leagues)

    @ViewBuilder
    private var followingSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            // 3-Button Outlined Action Row
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    Button {
                        HapticsManager.light()
                        showPickTeamsSheet = true
                    } label: {
                        Text("Pick your teams")
                            .font(NuvioTypography.pill)
                            .foregroundStyle(.white)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 9)
                            .background(FjordTheme.card, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 11, style: .continuous).stroke(Color.white.opacity(0.22), lineWidth: 1))
                    }
                    .buttonStyle(.plain)

                    Button {
                        HapticsManager.light()
                        showFollowNameAlert = true
                    } label: {
                        Text("Follow a name")
                            .font(NuvioTypography.pill)
                            .foregroundStyle(.white)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 9)
                            .background(FjordTheme.card, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 11, style: .continuous).stroke(Color.white.opacity(0.22), lineWidth: 1))
                    }
                    .buttonStyle(.plain)

                    Button {
                        HapticsManager.light()
                        showExcludeSheet = true
                    } label: {
                        Text(appState.excludedTitles.isEmpty ? "Exclude a title..." : "Excluded (\(appState.excludedTitles.count))")
                            .font(NuvioTypography.pill)
                            .foregroundStyle(.white)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 9)
                            .background(FjordTheme.card, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 11, style: .continuous).stroke(Color.white.opacity(0.22), lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }
            }

            // Followed Teams (with Club-Color Wash + Real Crest + Reorder + Star)
            ForEach(appState.pinnedTeamsOrder, id: \.self) { team in
                let clubTint = ClubColorDirectory.singleTeamColor(teamName: team)
                HStack(spacing: 12) {
                    ZStack {
                        Circle()
                            .fill(Color.white.opacity(0.95))
                            .frame(width: 40, height: 40)
                        CachedLogoImage(url: appState.cachedLogoURL(forTeam: team)) {
                            Image(systemName: "shield.fill")
                                .font(.system(size: 18))
                                .foregroundStyle(.gray)
                        }
                        .padding(5)
                        .frame(width: 38, height: 38)
                    }

                    VStack(alignment: .leading, spacing: 2) {
                        Text(team)
                            .font(NuvioTypography.rowTitle)
                            .foregroundStyle(.white)
                        Text(appState.cachedLeagueName(forTeam: team))
                            .font(NuvioTypography.rowSubtitle)
                            .foregroundStyle(FjordTheme.mutedText)
                    }

                    Spacer()

                    Menu {
                        Button { appState.movePinnedTeam(team, up: true) } label: { Label("Move Up", systemImage: "arrow.up") }
                        Button { appState.movePinnedTeam(team, up: false) } label: { Label("Move Down", systemImage: "arrow.down") }
                    } label: {
                        Image(systemName: "equal")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(FjordTheme.mutedText)
                            .frame(width: 32, height: 32)
                    }

                    Button {
                        HapticsManager.light()
                        appState.togglePinnedTeam(team)
                        appState.showToast("Unfollowed \(team)")
                    } label: {
                        Image(systemName: "star.fill")
                            .font(.system(size: 18))
                            .foregroundStyle(.white)
                            .frame(width: 32, height: 32)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background {
                    ZStack {
                        FjordTheme.card
                        LinearGradient(
                            colors: [clubTint.opacity(0.42), FjordTheme.card],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                }
                .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(FjordTheme.border, lineWidth: 1))
            }

            // Followed Leagues (Official League Logo + Sport Subtitle + Reorder + Star)
            ForEach(appState.favoriteLeagues) { league in
                HStack(spacing: 12) {
                    OfficialLeagueLogoView(league: league, size: 40, cornerRadius: 11)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(league.displayName)
                            .font(NuvioTypography.rowTitle)
                            .foregroundStyle(.white)
                        Text(league.sportDisplayLabel)
                            .font(NuvioTypography.rowSubtitle)
                            .foregroundStyle(FjordTheme.mutedText)
                    }

                    Spacer()

                    Menu {
                        Button { appState.moveFavoriteLeague(league, up: true) } label: { Label("Move Up", systemImage: "arrow.up") }
                        Button { appState.moveFavoriteLeague(league, up: false) } label: { Label("Move Down", systemImage: "arrow.down") }
                    } label: {
                        Image(systemName: "equal")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(FjordTheme.mutedText)
                            .frame(width: 32, height: 32)
                    }

                    Button {
                        HapticsManager.light()
                        appState.toggleFavoriteLeague(league)
                        appState.showToast("Unfollowed \(league.displayName)")
                    } label: {
                        Image(systemName: "star.fill")
                            .font(.system(size: 18))
                            .foregroundStyle(.white)
                            .frame(width: 32, height: 32)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(FjordTheme.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(FjordTheme.border, lineWidth: 1))
            }
        }
    }

    // MARK: - 4. Nuvio "Networks" Tab (Grouped by Sport, Official/Stream Logos, +X more & Manual Assign)

    @ViewBuilder
    private var networksSection: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Each league's own channel, found in your playlists by name.")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(FjordTheme.mutedText)

            ForEach(SportsNetworkDefinition.groupedCatalog, id: \.sport) { group in
                VStack(alignment: .leading, spacing: 10) {
                    Text(group.sport)
                        .font(NuvioTypography.sectionHeader)
                        .foregroundStyle(.white)

                    ForEach(group.networks) { def in
                        let matches = appState.matchedChannels(forNetwork: def)
                        let primary = matches.first
                        let extraCount = max(0, matches.count - 1)

                        Button {
                            HapticsManager.light()
                            if let primary {
                                if matches.count > 1 {
                                    networkFeedsTarget = (def: def, channels: matches)
                                } else {
                                    appState.play(primary)
                                }
                            } else {
                                assignNetworkTarget = def
                            }
                        } label: {
                            HStack(spacing: 14) {
                                // Network Logo Tile: Stream tvg-logo -> Official Network Logo -> Monogram Badge
                                ZStack {
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .fill(primary == nil ? (Color(hex: def.badgeHex) ?? FjordTheme.cardElevated) : Color.black.opacity(0.6))
                                        .frame(width: 50, height: 50)

                                    if let logoURL = primary?.logoURL ?? def.officialLogoURL {
                                        CachedLogoImage(url: logoURL) {
                                            Text(def.monogram)
                                                .font(.system(size: 13, weight: .heavy))
                                                .foregroundStyle(.white)
                                        }
                                        .padding(6)
                                        .frame(width: 48, height: 48)
                                    } else {
                                        Text(def.monogram)
                                            .font(.system(size: 13, weight: .heavy))
                                            .foregroundStyle(.white)
                                    }
                                }

                                VStack(alignment: .leading, spacing: 3) {
                                    HStack(spacing: 6) {
                                        Text(def.name)
                                            .font(NuvioTypography.rowTitle)
                                            .foregroundStyle(primary == nil ? FjordTheme.mutedText : Color.white)
                                            .lineLimit(1)
                                        if extraCount > 0 {
                                            Text("+\(extraCount) more")
                                                .font(.system(size: 13, weight: .semibold))
                                                .foregroundStyle(FjordTheme.mutedText)
                                        }
                                    }
                                    if let primary {
                                        Text(appState.displayName(for: primary))
                                            .font(NuvioTypography.rowSubtitle)
                                            .foregroundStyle(FjordTheme.mutedText)
                                            .lineLimit(1)
                                    } else {
                                        Text("Not found. Choose a channel")
                                            .font(NuvioTypography.rowSubtitle)
                                            .foregroundStyle(FjordTheme.mutedText.opacity(0.8))
                                    }
                                }

                                Spacer()
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 12)
                            .background(FjordTheme.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(FjordTheme.border, lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                        .contextMenu {
                            if let primary {
                                Button { appState.play(primary) } label: { Label("Play Now", systemImage: "play.fill") }
                            }
                            Button { assignNetworkTarget = def } label: { Label("Choose / Pin Channel", systemImage: "pin") }
                            if appState.manualNetworkOverrides[def.id] != nil {
                                Button(role: .destructive) {
                                    appState.setManualNetworkOverride(networkID: def.id, channelID: nil)
                                } label: { Label("Clear Pinned Channel", systemImage: "trash") }
                            }
                        }
                    }
                }
            }
        }
    }

    // MARK: - Shared Helpers

    private func daySwitcherRow(forAllEvents: Bool) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(-1...5, id: \.self) { offset in
                    let active = appState.selectedDayOffset == offset
                    Button {
                        HapticsManager.selection()
                        Task {
                            if forAllEvents {
                                await appState.refreshAllEventsBoard(dayOffset: offset)
                            } else {
                                await appState.refreshMySportsAcrossLeagues(dayOffset: offset)
                            }
                        }
                    } label: {
                        Text(dayLabel(for: offset))
                            .font(NuvioTypography.pill)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 7)
                            .background(active ? FjordTheme.cardElevated : Color.clear, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .stroke(active ? Color.white : Color.white.opacity(0.16), lineWidth: active ? 1.3 : 1)
                            )
                            .foregroundStyle(active ? Color.white : FjordTheme.mutedText)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func isTeamPinned(_ short: String, full: String) -> Bool {
        appState.pinnedTeams.contains { team in
            short.localizedCaseInsensitiveContains(team) || full.localizedCaseInsensitiveContains(team)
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

// MARK: - Nuvio My Sports Pinned-Team Hero Card

struct NuvioMyTeamsHeroCard: View {
    let event: SportEvent
    let isAwayPinned: Bool
    let isHomePinned: Bool
    let matchedChannels: [Channel]
    let hideScores: Bool
    var gradientStyle: CardGradientStyle = .teamColors
    let pageIndex: Int
    let totalPages: Int

    private var colors: (Color, Color) {
        if gradientStyle == .minimal { return (FjordTheme.card, FjordTheme.card) }
        let pair = ClubColorDirectory.matchColors(
            for: event,
            fallbackPair: (ClubRGB(r: 0.14, g: 0.22, blue: 0.42), ClubRGB(r: 0.36, g: 0.10, blue: 0.14))
        )
        let alpha: Double = (gradientStyle == .teamColors) ? 0.72 : 0.38
        return (pair.0.opacity(alpha), pair.1.opacity(alpha))
    }

    private var formattedKickoff: String {
        if event.isLive { return "LIVE • \(event.statusText)" }
        if event.state == .post { return event.statusText }
        let df = DateFormatter()
        df.dateFormat = "EEE d MMM h:mm a"
        return df.string(from: event.startTime)
    }

    var body: some View {
        VStack(spacing: 14) {
            HStack {
                HStack(spacing: 8) {
                    OfficialLeagueLogoView(league: event.league, size: 24, cornerRadius: 6)
                    Text("Your teams • \(event.league.displayName)")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                }
                Spacer()
                Text(formattedKickoff)
                    .font(.system(size: 12, weight: .bold).monospacedDigit())
                    .foregroundStyle(.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(event.isLive ? FjordTheme.liveRed : Color.black.opacity(0.45), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            }

            HStack(spacing: 16) {
                VStack(spacing: 8) {
                    ZStack {
                        Circle().fill(Color.white.opacity(0.95)).frame(width: 64, height: 64)
                        CachedLogoImage(url: event.awayLogo) {
                            Image(systemName: "shield.fill").font(.title2).foregroundStyle(.gray)
                        }
                        .padding(8)
                        .frame(width: 60, height: 60)
                    }
                    HStack(spacing: 4) {
                        Text(event.awayTeam)
                            .font(NuvioTypography.teamName)
                            .foregroundStyle(.white)
                            .lineLimit(1)
                        if isAwayPinned {
                            Image(systemName: "star.fill")
                                .font(.system(size: 11))
                                .foregroundStyle(FjordTheme.starGold)
                        }
                    }
                }
                .frame(maxWidth: .infinity)

                if event.state == .pre {
                    Text("v")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundStyle(Color.white.opacity(0.75))
                } else {
                    Text(hideScores ? "— – —" : "\(event.awayScore) – \(event.homeScore)")
                        .font(NuvioTypography.heroScore.monospacedDigit())
                        .foregroundStyle(.white)
                }

                VStack(spacing: 8) {
                    ZStack {
                        Circle().fill(Color.white.opacity(0.95)).frame(width: 64, height: 64)
                        CachedLogoImage(url: event.homeLogo) {
                            Image(systemName: "shield.fill").font(.title2).foregroundStyle(.gray)
                        }
                        .padding(8)
                        .frame(width: 60, height: 60)
                    }
                    HStack(spacing: 4) {
                        Text(event.homeTeam)
                            .font(NuvioTypography.teamName)
                            .foregroundStyle(.white)
                            .lineLimit(1)
                        if isHomePinned {
                            Image(systemName: "star.fill")
                                .font(.system(size: 11))
                                .foregroundStyle(FjordTheme.starGold)
                        }
                    }
                }
                .frame(maxWidth: .infinity)
            }

            HStack {
                HStack(spacing: 6) {
                    Image(systemName: "play.tv")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Color.white.opacity(0.85))
                    if let first = matchedChannels.first {
                        Text(ChannelNameCleaner.cleanedName(first.name))
                            .font(NuvioTypography.cardFooter)
                            .foregroundStyle(.white)
                            .lineLimit(1)
                    } else if !event.broadcastNetworks.isEmpty {
                        Text(event.broadcastNetworks.joined(separator: ", "))
                            .font(NuvioTypography.cardFooter)
                            .foregroundStyle(Color.white.opacity(0.85))
                            .lineLimit(1)
                    } else {
                        Text("Tap for match center & streams")
                            .font(NuvioTypography.cardFooter)
                            .foregroundStyle(Color.white.opacity(0.65))
                            .lineLimit(1)
                    }
                }
                Spacer()
                if totalPages > 1 {
                    HStack(spacing: 5) {
                        ForEach(0..<totalPages, id: \.self) { i in
                            Circle()
                                .fill(i == pageIndex ? Color.white : Color.white.opacity(0.35))
                                .frame(width: 6, height: 6)
                        }
                    }
                }
            }
        }
        .padding(16)
        .background {
            ZStack {
                FjordTheme.card
                LinearGradient(colors: [colors.0, colors.1], startPoint: .leading, endPoint: .trailing)
                LinearGradient(colors: [Color.clear, Color.black.opacity(0.45)], startPoint: .top, endPoint: .bottom)
            }
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        }
        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(Color.white.opacity(0.12), lineWidth: 1))
    }
}

// MARK: - Nuvio All Events Live Hero Card (LIVE + Amber Clock, Crests, 32pt Score, Records, Channel Strip)

struct NuvioAllEventsHeroCard: View {
    let event: SportEvent
    let matchedChannels: [Channel]
    let hideScores: Bool
    var gradientStyle: CardGradientStyle = .teamColors
    let pageIndex: Int
    let totalPages: Int

    private var colors: (Color, Color) {
        if gradientStyle == .minimal { return (FjordTheme.card, FjordTheme.card) }
        let pair = ClubColorDirectory.matchColors(
            for: event,
            fallbackPair: (ClubRGB(r: 0.36, g: 0.28, blue: 0.06), ClubRGB(r: 0.08, g: 0.18, blue: 0.38))
        )
        let alpha: Double = (gradientStyle == .teamColors) ? 0.78 : 0.40
        return (pair.0.opacity(alpha), pair.1.opacity(alpha))
    }

    private var formattedKickoff: String {
        let df = DateFormatter()
        df.dateFormat = "EEE d MMM h:mm a"
        return df.string(from: event.startTime)
    }

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                HStack(spacing: 8) {
                    OfficialLeagueLogoView(league: event.league, size: 24, cornerRadius: 6)
                    Text(event.league.displayName)
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(.white)
                }
                Spacer()
                if event.isLive {
                    HStack(spacing: 6) {
                        HStack(spacing: 4) {
                            Circle().fill(Color.white).frame(width: 6, height: 6)
                            Text("LIVE")
                                .font(.system(size: 11, weight: .heavy))
                                .foregroundStyle(.white)
                        }
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(FjordTheme.liveRed, in: RoundedRectangle(cornerRadius: 7, style: .continuous))

                        Text(event.statusText)
                            .font(.system(size: 11, weight: .heavy).monospacedDigit())
                            .foregroundStyle(.black)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 4)
                            .background(FjordTheme.amber, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                    }
                } else {
                    Text(event.state == .post ? event.statusText : formattedKickoff)
                        .font(.system(size: 12, weight: .bold).monospacedDigit())
                        .foregroundStyle(.white)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(Color.black.opacity(0.45), in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                }
            }

            HStack(spacing: 12) {
                VStack(spacing: 5) {
                    ZStack {
                        Circle().fill(Color.white.opacity(0.95)).frame(width: 62, height: 62)
                        CachedLogoImage(url: event.awayLogo) {
                            Image(systemName: "shield.fill").font(.title2).foregroundStyle(.gray)
                        }
                        .padding(8)
                        .frame(width: 58, height: 58)
                    }
                    Text(event.awayTeam)
                        .font(NuvioTypography.teamName)
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    if !event.awayRecord.isEmpty {
                        Text(event.awayRecord)
                            .font(.system(size: 12, weight: .semibold).monospacedDigit())
                            .foregroundStyle(Color.white.opacity(0.75))
                    }
                }
                .frame(maxWidth: .infinity)

                if event.state == .pre {
                    Text("VS")
                        .font(.system(size: 20, weight: .black))
                        .foregroundStyle(Color.white.opacity(0.7))
                } else {
                    Text(hideScores ? "— – —" : "\(event.awayScore) – \(event.homeScore)")
                        .font(NuvioTypography.heroScore.monospacedDigit())
                        .foregroundStyle(.white)
                }

                VStack(spacing: 5) {
                    ZStack {
                        Circle().fill(Color.white.opacity(0.95)).frame(width: 62, height: 62)
                        CachedLogoImage(url: event.homeLogo) {
                            Image(systemName: "shield.fill").font(.title2).foregroundStyle(.gray)
                        }
                        .padding(8)
                        .frame(width: 58, height: 58)
                    }
                    Text(event.homeTeam)
                        .font(NuvioTypography.teamName)
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    if !event.homeRecord.isEmpty {
                        Text(event.homeRecord)
                            .font(.system(size: 12, weight: .semibold).monospacedDigit())
                            .foregroundStyle(Color.white.opacity(0.75))
                    }
                }
                .frame(maxWidth: .infinity)
            }

            HStack {
                HStack(spacing: 6) {
                    Image(systemName: "play.tv")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Color.white.opacity(0.85))
                    if let first = matchedChannels.first {
                        Text(ChannelNameCleaner.cleanedName(first.name))
                            .font(NuvioTypography.cardFooter)
                            .foregroundStyle(.white)
                            .lineLimit(1)
                    } else if !event.broadcastNetworks.isEmpty {
                        Text(event.broadcastNetworks.joined(separator: ", "))
                            .font(NuvioTypography.cardFooter)
                            .foregroundStyle(Color.white.opacity(0.85))
                            .lineLimit(1)
                    } else {
                        Text("Not on your channels")
                            .font(NuvioTypography.cardFooter)
                            .foregroundStyle(Color.white.opacity(0.65))
                    }
                }
                Spacer()
                if totalPages > 1 {
                    HStack(spacing: 5) {
                        ForEach(0..<totalPages, id: \.self) { i in
                            Circle()
                                .fill(i == pageIndex ? Color.white : Color.white.opacity(0.35))
                                .frame(width: 6, height: 6)
                        }
                    }
                }
            }
        }
        .padding(16)
        .background {
            ZStack {
                FjordTheme.card
                LinearGradient(colors: [colors.0, colors.1], startPoint: .leading, endPoint: .trailing)
                LinearGradient(colors: [Color.clear, Color.black.opacity(0.45)], startPoint: .top, endPoint: .bottom)
            }
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        }
        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(Color.white.opacity(0.14), lineWidth: 1))
    }
}

// MARK: - Nuvio "Live on your channels" Horizontal Card

struct NuvioLiveOnChannelCard: View {
    let event: SportEvent
    let channels: [Channel]
    let displayName: String
    let hideScores: Bool
    let onWatchTap: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            // Channel Logo + Name + LIVE badge
            HStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(FjordTheme.cardElevated)
                        .frame(width: 34, height: 34)
                    CachedLogoImage(url: channels.first?.logoURL) {
                        Image(systemName: "tv.fill").font(.caption).foregroundStyle(.secondary)
                    }
                    .padding(4)
                    .frame(width: 32, height: 32)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(displayName)
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    if channels.count > 1 {
                        Text("+\(channels.count - 1) more channel\(channels.count - 1 == 1 ? "" : "s")")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(FjordTheme.mutedText)
                    } else {
                        Text(event.league.displayName)
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(FjordTheme.mutedText)
                    }
                }

                Spacer()

                if event.isLive {
                    Text("LIVE")
                        .font(.system(size: 10, weight: .heavy))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(FjordTheme.liveRed, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                }
            }

            // Two Team Rows with Records & Scores
            VStack(spacing: 7) {
                compactTeamRow(name: event.awayTeam, logo: event.awayLogo, record: event.awayRecord, score: event.awayScore)
                compactTeamRow(name: event.homeTeam, logo: event.homeLogo, record: event.homeRecord, score: event.homeScore)
            }

            // Sleek Progress Line
            Capsule()
                .fill(Color.white.opacity(0.14))
                .frame(height: 3)
                .overlay(alignment: .leading) {
                    Capsule()
                        .fill(Color.white.opacity(0.65))
                        .frame(width: event.isLive ? 110 : 40, height: 3)
                }

            // Footer: Watch CTA + Clock
            HStack {
                Button(action: onWatchTap) {
                    HStack(spacing: 5) {
                        Image(systemName: "play.fill").font(.system(size: 11))
                        Text("Watch").font(.system(size: 13, weight: .bold))
                    }
                    .foregroundStyle(.white)
                }
                .buttonStyle(.plain)

                Spacer()

                Text(event.statusText)
                    .font(.system(size: 12, weight: .semibold).monospacedDigit())
                    .foregroundStyle(FjordTheme.mutedText)
                    .lineLimit(1)
            }
        }
        .padding(14)
        .frame(width: 248)
        .background(FjordTheme.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(FjordTheme.border, lineWidth: 1))
    }

    private func compactTeamRow(name: String, logo: URL?, record: String, score: String) -> some View {
        HStack(spacing: 8) {
            ZStack {
                Circle().fill(Color.white.opacity(0.92)).frame(width: 22, height: 22)
                CachedLogoImage(url: logo) {
                    Image(systemName: "shield.fill").font(.system(size: 9)).foregroundStyle(.gray)
                }
                .padding(3)
                .frame(width: 20, height: 20)
            }
            Text(name)
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(.white)
                .lineLimit(1)
            Spacer()
            if !record.isEmpty {
                Text(record)
                    .font(.system(size: 12, weight: .medium).monospacedDigit())
                    .foregroundStyle(FjordTheme.mutedText)
            }
            if event.state != .pre {
                Text(hideScores ? "—" : score)
                    .font(.system(size: 15, weight: .bold).monospacedDigit())
                    .foregroundStyle(.white)
                    .frame(minWidth: 22, alignment: .trailing)
            }
        }
    }
}

// MARK: - Nuvio League Header Pill (Official League Logo + "Table >")

struct NuvioLeagueHeaderBar: View {
    let league: SportLeague
    let subtitle: String
    let onTableTap: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            OfficialLeagueLogoView(league: league, size: 38, cornerRadius: 10)

            VStack(alignment: .leading, spacing: 2) {
                Text(league.displayName)
                    .font(NuvioTypography.barTitle)
                    .foregroundStyle(.white)
                    .lineLimit(1)
                Text(subtitle)
                    .font(NuvioTypography.barSubtitle)
                    .foregroundStyle(FjordTheme.mutedText)
                    .lineLimit(1)
            }

            Spacer()

            Button(action: onTableTap) {
                HStack(spacing: 4) {
                    Text("Table")
                        .font(.system(size: 14, weight: .semibold))
                    Image(systemName: "chevron.right")
                        .font(.system(size: 11, weight: .bold))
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

// MARK: - Nuvio Per-Team Club-Tinted Header Bar

struct NuvioTeamHeaderBar: View {
    let teamName: String
    let subtitle: String
    let logoURL: URL?
    let tintColor: Color
    let onTableTap: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle().fill(Color.white.opacity(0.95)).frame(width: 38, height: 38)
                CachedLogoImage(url: logoURL) {
                    Image(systemName: "shield.fill").font(.subheadline).foregroundStyle(.gray)
                }
                .padding(5)
                .frame(width: 36, height: 36)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(teamName)
                    .font(NuvioTypography.barTitle)
                    .foregroundStyle(.white)
                    .lineLimit(1)
                Text(subtitle)
                    .font(NuvioTypography.barSubtitle)
                    .foregroundStyle(Color.white.opacity(0.75))
                    .lineLimit(1)
            }

            Spacer()

            Button(action: onTableTap) {
                HStack(spacing: 4) {
                    Text("Table")
                        .font(.system(size: 14, weight: .semibold))
                    Image(systemName: "chevron.right")
                        .font(.system(size: 11, weight: .bold))
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(Color.black.opacity(0.28), in: Capsule())
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background {
            ZStack {
                FjordTheme.card
                LinearGradient(
                    colors: [tintColor.opacity(0.45), FjordTheme.card],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            }
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(FjordTheme.border, lineWidth: 1)
        )
    }
}

// MARK: - Nuvio Vibrant Dual-Club Left-to-Right Gradient Match Card (Official Logos + Clash Protection + Real Kickoff Time)

struct NuvioGradientMatchCard: View {
    let event: SportEvent
    let matchedChannels: [Channel]
    let hideScores: Bool
    var isPinned: Bool = false
    var isAwayPinned: Bool = false
    var isHomePinned: Bool = false
    let hasAlert: Bool
    var gradientStyle: CardGradientStyle = .teamColors
    let onToggleAlert: () -> Void

    private static let fallbackPalettes: [(ClubRGB, ClubRGB)] = [
        (ClubRGB(r: 0.06, g: 0.20, b: 0.62), ClubRGB(r: 0.56, g: 0.08, b: 0.14)),
        (ClubRGB(r: 0.44, g: 0.34, b: 0.06), ClubRGB(r: 0.48, g: 0.10, b: 0.14)),
        (ClubRGB(r: 0.34, g: 0.10, b: 0.44), ClubRGB(r: 0.10, g: 0.18, b: 0.28)),
        (ClubRGB(r: 0.52, g: 0.08, b: 0.16), ClubRGB(r: 0.08, g: 0.28, b: 0.44)),
        (ClubRGB(r: 0.06, g: 0.38, b: 0.30), ClubRGB(r: 0.16, g: 0.14, b: 0.26))
    ]

    private var cardGradientColors: [Color] {
        if gradientStyle == .minimal {
            return [FjordTheme.card, FjordTheme.card]
        }
        let hash = abs((event.awayTeam + event.homeTeam).hashValue)
        let fallback = Self.fallbackPalettes[hash % Self.fallbackPalettes.count]
        let pair = ClubColorDirectory.matchColors(for: event, fallbackPair: fallback)
        let intensity: Double = (gradientStyle == .teamColors) ? 0.78 : 0.40
        return [pair.0.opacity(intensity), pair.1.opacity(intensity)]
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
            // Top Row: Official League Emblem + Short Code + Real Kickoff Time / LIVE
            HStack(spacing: 6) {
                HStack(spacing: 5) {
                    CachedLogoImage(url: event.league.officialLogoURL) {
                        Image(systemName: event.league.sportSymbol)
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(.white)
                    }
                    .frame(width: 15, height: 15)

                    Text(event.league.shortCode)
                        .font(NuvioTypography.cardHeader)
                        .foregroundStyle(Color.white.opacity(0.9))
                }

                Spacer()

                if event.isLive {
                    HStack(spacing: 4) {
                        Circle().fill(FjordTheme.liveRed).frame(width: 6, height: 6)
                        Text(formattedKickoff)
                            .font(NuvioTypography.cardHeader.monospacedDigit())
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(FjordTheme.liveRed.opacity(0.24), in: Capsule())
                    .foregroundStyle(FjordTheme.liveRed)
                } else {
                    Text(formattedKickoff)
                        .font(NuvioTypography.cardHeader.monospacedDigit())
                        .foregroundStyle(Color.white.opacity(0.95))
                        .lineLimit(1)
                }
            }

            // Middle: Two Teams with circular white-backed crests, gold star if followed, & scores
            VStack(spacing: 9) {
                teamRow(name: event.awayTeam, logo: event.awayLogo, score: event.awayScore, starred: isAwayPinned)
                teamRow(name: event.homeTeam, logo: event.homeLogo, score: event.homeScore, starred: isHomePinned)
            }

            Spacer(minLength: 2)

            // Bottom Row: Matched channel / "Not on your channels" + Bell Button
            HStack(alignment: .center, spacing: 8) {
                if let topChannel = matchedChannels.first {
                    HStack(spacing: 5) {
                        Circle().fill(FjordTheme.matchGreen).frame(width: 6, height: 6)
                        Text(ChannelNameCleaner.cleanedName(topChannel.name))
                            .font(NuvioTypography.cardFooter)
                            .foregroundStyle(.white)
                            .lineLimit(1)
                        if matchedChannels.count > 1 {
                            Text("+\(matchedChannels.count - 1)")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(FjordTheme.matchGreen)
                        }
                    }
                } else {
                    Text("Not on your channels")
                        .font(NuvioTypography.cardFooter)
                        .foregroundStyle(Color.white.opacity(0.55))
                        .lineLimit(1)
                }

                Spacer()

                Button(action: onToggleAlert) {
                    Image(systemName: hasAlert ? "bell.fill" : "bell")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(hasAlert ? FjordTheme.starGold : Color.white.opacity(0.85))
                        .frame(width: 34, height: 34)
                        .background(Color.black.opacity(0.35), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .stroke(Color.white.opacity(0.14), lineWidth: 1)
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
                    startPoint: .leading,
                    endPoint: .trailing
                )
                LinearGradient(
                    colors: [Color.clear, Color.black.opacity(0.42)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(
                    event.isLive ? FjordTheme.liveRed.opacity(0.7) : Color.white.opacity(0.11),
                    lineWidth: event.isLive ? 1.5 : 1
                )
        )
    }

    private func teamRow(name: String, logo: URL?, score: String, starred: Bool) -> some View {
        HStack(spacing: 10) {
            ZStack {
                Circle()
                    .fill(Color.white.opacity(0.94))
                    .frame(width: 26, height: 26)
                CachedLogoImage(url: logo) {
                    Image(systemName: "shield.fill")
                        .font(.caption2)
                        .foregroundStyle(.gray)
                }
                .padding(3)
                .frame(width: 24, height: 24)
            }

            HStack(spacing: 5) {
                Text(name)
                    .font(NuvioTypography.teamName)
                    .foregroundStyle(.white)
                    .lineLimit(1)
                if starred {
                    Image(systemName: "star.fill")
                        .font(.system(size: 11))
                        .foregroundStyle(FjordTheme.starGold)
                }
            }

            Spacer()

            if event.state != .pre {
                Text(hideScores ? "—" : score)
                    .font(.system(size: 17, weight: .bold).monospacedDigit())
                    .foregroundStyle(hideScores ? Color.secondary : Color.white)
            }
        }
    }
}

// MARK: - Fixed Standings Table Sheet (#1 at Top, Sport-Specific Columns, Zero Wrapping)

struct LeagueStandingsSheet: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) private var dismiss
    let league: SportLeague

    @State private var groups: [StandingGroup] = []
    @State private var isLoading: Bool = true

    private var isSoccer: Bool { league.sportPath == "soccer" }
    private var isHockey: Bool { league.sportPath == "hockey" }

    var body: some View {
        NavigationStack {
            Group {
                if isLoading {
                    ProgressView("Loading \(league.displayName) Table...")
                        .tint(appState.appTheme.accentColor)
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
                                VStack(alignment: .leading, spacing: 10) {
                                    HStack(spacing: 8) {
                                        OfficialLeagueLogoView(league: league, size: 24, cornerRadius: 6)
                                        Text(group.name)
                                            .font(NuvioTypography.barTitle)
                                            .foregroundStyle(.white)
                                    }

                                    // Sport-Specific Header Row
                                    HStack(spacing: 4) {
                                        Text("#").frame(width: 24, alignment: .leading)
                                        Text("Team").frame(maxWidth: .infinity, alignment: .leading)
                                        if isSoccer {
                                            Text("P").frame(width: 26, alignment: .trailing)
                                            Text("W").frame(width: 26, alignment: .trailing)
                                            Text("D").frame(width: 26, alignment: .trailing)
                                            Text("L").frame(width: 26, alignment: .trailing)
                                            Text("GD").frame(width: 36, alignment: .trailing)
                                            Text("PTS").frame(width: 36, alignment: .trailing)
                                        } else if isHockey {
                                            Text("GP").frame(width: 28, alignment: .trailing)
                                            Text("W").frame(width: 26, alignment: .trailing)
                                            Text("L").frame(width: 26, alignment: .trailing)
                                            Text("OTL").frame(width: 30, alignment: .trailing)
                                            Text("DIFF").frame(width: 38, alignment: .trailing)
                                            Text("PTS").frame(width: 34, alignment: .trailing)
                                        } else {
                                            // NBA, NFL, MLB, WNBA
                                            Text("W").frame(width: 28, alignment: .trailing)
                                            Text("L").frame(width: 28, alignment: .trailing)
                                            Text("PCT").frame(width: 42, alignment: .trailing)
                                            Text("GB").frame(width: 34, alignment: .trailing)
                                            Text("DIFF").frame(width: 44, alignment: .trailing)
                                        }
                                    }
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundStyle(FjordTheme.mutedText)

                                    Divider().overlay(FjordTheme.border)

                                    ForEach(group.entries) { entry in
                                        HStack(spacing: 4) {
                                            Text("\(entry.rank)")
                                                .font(.system(size: 13, weight: .bold).monospacedDigit())
                                                .foregroundStyle(entry.rank <= 4 ? appState.appTheme.secondaryAccent : FjordTheme.mutedText)
                                                .frame(width: 24, alignment: .leading)
                                                .lineLimit(1)

                                            HStack(spacing: 6) {
                                                CachedLogoImage(url: entry.teamLogo) {
                                                    Circle().fill(FjordTheme.cardElevated)
                                                }
                                                .frame(width: 20, height: 20)

                                                Text(entry.teamName)
                                                    .font(.system(size: 13, weight: .semibold))
                                                    .foregroundStyle(.white)
                                                    .lineLimit(1)
                                            }
                                            .frame(maxWidth: .infinity, alignment: .leading)

                                            if isSoccer {
                                                statCell(entry.played, width: 26)
                                                statCell(entry.wins, width: 26)
                                                statCell(entry.drawsOrTies, width: 26)
                                                statCell(entry.losses, width: 26)
                                                statCell(entry.diff, width: 36)
                                                statCell(entry.pointsOrPct, width: 36, bold: true)
                                            } else if isHockey {
                                                statCell(entry.played, width: 28)
                                                statCell(entry.wins, width: 26)
                                                statCell(entry.losses, width: 26)
                                                statCell(entry.drawsOrTies, width: 30)
                                                statCell(entry.diff, width: 38)
                                                statCell(entry.pointsOrPct, width: 34, bold: true)
                                            } else {
                                                statCell(entry.wins, width: 28)
                                                statCell(entry.losses, width: 28)
                                                statCell(entry.winPct, width: 42, bold: true)
                                                statCell(entry.gamesBehind, width: 34)
                                                statCell(entry.diff, width: 44)
                                            }
                                        }
                                        .padding(.vertical, 3)
                                    }
                                }
                                .padding(14)
                                .fjordCard(cornerRadius: 18)
                            }
                        }
                        .padding()
                    }
                }
            }
            .background(appState.appTheme.backgroundGradient.ignoresSafeArea())
            .navigationTitle("\(league.displayName) Table")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                        .foregroundStyle(appState.appTheme.accentColor)
                }
            }
            .task {
                isLoading = true
                groups = (try? await SportsService.shared.fetchStandings(for: league)) ?? []
                isLoading = false
            }
        }
    }

    private func statCell(_ text: String, width: CGFloat, bold: Bool = false) -> some View {
        Text(text)
            .font(.system(size: 13, weight: bold ? .bold : .regular).monospacedDigit())
            .foregroundStyle(bold ? Color.white : FjordTheme.mutedText)
            .lineLimit(1)
            .minimumScaleFactor(0.75)
            .frame(width: width, alignment: .trailing)
    }
}

// MARK: - Supporting Sheets for Following & Networks

struct PickTeamsSheet: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) private var dismiss
    @State private var selectedLeague: SportLeague = .premierLeague
    @State private var teams: [ESPNTeamInfo] = []
    @State private var isLoading: Bool = false
    @State private var search: String = ""

    private var filteredTeams: [ESPNTeamInfo] {
        let q = search.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return teams }
        return teams.filter { $0.name.localizedCaseInsensitiveContains(q) || $0.shortName.localizedCaseInsensitiveContains(q) }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach([SportLeague.premierLeague, .championsLeague, .laLiga, .serieA, .bundesliga, .nba, .nfl, .nhl, .mlb, .mls, .nwsl]) { lg in
                            let active = selectedLeague == lg
                            Button {
                                selectedLeague = lg
                            } label: {
                                HStack(spacing: 6) {
                                    OfficialLeagueLogoView(league: lg, size: 20, cornerRadius: 5)
                                    Text(lg.displayName).font(.system(size: 13, weight: .semibold))
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(active ? FjordTheme.cardElevated : FjordTheme.card, in: Capsule())
                                .overlay(Capsule().stroke(active ? Color.white : FjordTheme.border, lineWidth: 1))
                                .foregroundStyle(active ? Color.white : FjordTheme.mutedText)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal)
                    .padding(.vertical, 10)
                }

                if isLoading {
                    Spacer()
                    ProgressView("Loading \(selectedLeague.displayName) Teams...")
                        .tint(appState.appTheme.accentColor)
                    Spacer()
                } else {
                    List(filteredTeams) { team in
                        let followed = appState.pinnedTeams.contains(team.shortName)
                        Button {
                            HapticsManager.selection()
                            appState.togglePinnedTeam(team.shortName, logoURL: team.logoURL, leagueName: team.league.displayName)
                        } label: {
                            HStack(spacing: 12) {
                                ZStack {
                                    Circle().fill(Color.white.opacity(0.95)).frame(width: 34, height: 34)
                                    CachedLogoImage(url: team.logoURL) {
                                        Image(systemName: "shield.fill").foregroundStyle(.gray)
                                    }
                                    .padding(4)
                                    .frame(width: 32, height: 32)
                                }
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(team.shortName)
                                        .font(NuvioTypography.rowTitle)
                                        .foregroundStyle(.white)
                                    Text(team.name)
                                        .font(NuvioTypography.rowSubtitle)
                                        .foregroundStyle(FjordTheme.mutedText)
                                }
                                Spacer()
                                Image(systemName: followed ? "star.fill" : "star")
                                    .foregroundStyle(followed ? FjordTheme.starGold : FjordTheme.mutedText)
                            }
                        }
                    }
                    .searchable(text: $search, prompt: "Search teams...")
                }
            }
            .background(appState.appTheme.backgroundGradient.ignoresSafeArea())
            .navigationTitle("Pick Your Teams")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .foregroundStyle(appState.appTheme.accentColor)
                }
            }
            .task(id: selectedLeague) {
                isLoading = true
                teams = await SportsService.shared.fetchTeams(for: selectedLeague)
                isLoading = false
            }
        }
    }
}

struct ExcludeTitlesSheet: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) private var dismiss
    @State private var newExclusion: String = ""

    var body: some View {
        NavigationStack {
            List {
                Section("Add Title or Keyword to Hide") {
                    HStack {
                        TextField("e.g. Preseason, U21, Women", text: $newExclusion)
                        Button("Exclude") {
                            appState.addExcludedTitle(newExclusion)
                            newExclusion = ""
                        }
                        .foregroundStyle(appState.appTheme.accentColor)
                    }
                }
                Section("Excluded Titles") {
                    if appState.excludedTitles.isEmpty {
                        Text("No excluded titles yet.").foregroundStyle(.secondary)
                    } else {
                        ForEach(appState.excludedTitles, id: \.self) { item in
                            HStack {
                                Text(item)
                                Spacer()
                                Button {
                                    appState.removeExcludedTitle(item)
                                } label: {
                                    Image(systemName: "trash").foregroundStyle(FjordTheme.liveRed)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Exclude Titles")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

struct AssignNetworkChannelSheet: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) private var dismiss
    let network: SportsNetworkDefinition
    @State private var query: String = ""
    @State private var results: [Channel] = []

    var body: some View {
        NavigationStack {
            List(query.isEmpty ? Array(appState.filteredChannels.prefix(60)) : results) { channel in
                Button {
                    appState.setManualNetworkOverride(networkID: network.id, channelID: channel.id)
                    appState.showToast("Assigned \(network.name)")
                    dismiss()
                } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(appState.displayName(for: channel))
                            .font(NuvioTypography.rowTitle)
                            .foregroundStyle(.white)
                        Text(channel.group)
                            .font(NuvioTypography.rowSubtitle)
                            .foregroundStyle(FjordTheme.mutedText)
                    }
                }
            }
            .searchable(text: $query, prompt: "Search playlist for \(network.name)...")
            .task(id: query) {
                try? await Task.sleep(nanoseconds: 150_000_000)
                results = await appState.searchChannelsAsync(query: query, limit: 60)
            }
            .navigationTitle("Choose \(network.name)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }
}

struct NetworkFeedsPickerSheet: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) private var dismiss
    let network: SportsNetworkDefinition
    let channels: [Channel]

    var body: some View {
        NavigationStack {
            List(channels) { channel in
                Button {
                    HapticsManager.light()
                    appState.play(channel)
                    dismiss()
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(appState.displayName(for: channel))
                                .font(NuvioTypography.rowTitle)
                                .foregroundStyle(.white)
                            HStack(spacing: 6) {
                                Text(channel.group)
                                    .font(.caption)
                                    .foregroundStyle(FjordTheme.mutedText)
                                ForEach(appState.qualityBadges(for: channel), id: \.self) { badge in
                                    Text(badge)
                                        .font(.system(size: 9, weight: .bold))
                                        .foregroundStyle(.white)
                                        .padding(.horizontal, 5)
                                        .padding(.vertical, 1)
                                        .background(appState.appTheme.accentColor.opacity(0.35), in: Capsule())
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
            .navigationTitle("\(network.name) (\(channels.count))")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
        }
    }
}

// MARK: - Match Center Sheet (Streams with Match Reason Badges + Live Stats + Timeline + Lineups)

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
                VStack(spacing: 8) {
                    HStack {
                        HStack(spacing: 6) {
                            OfficialLeagueLogoView(league: event.league, size: 18, cornerRadius: 4)
                            Text(event.league.displayName)
                                .font(.caption2.bold())
                                .foregroundStyle(.white)
                        }
                        Spacer()
                        Text(event.isLive ? "LIVE • \(event.statusText)" : event.statusText)
                            .font(.caption2.bold())
                            .foregroundStyle(event.isLive ? FjordTheme.liveRed : Color.secondary)
                    }

                    HStack(spacing: 12) {
                        VStack(spacing: 4) {
                            CachedLogoImage(url: event.awayLogo) {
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
                            CachedLogoImage(url: event.homeLogo) {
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
                                            .font(NuvioTypography.rowTitle)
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
                            Image(systemName: "pin.fill").foregroundStyle(appState.appTheme.accentColor)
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
            ProgressView("Loading Match Stats...").tint(appState.appTheme.accentColor)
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
                        .foregroundStyle(appState.appTheme.secondaryAccent)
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
            ProgressView("Loading Match Timeline...").tint(appState.appTheme.accentColor)
            Spacer()
        } else if let events = summary?.keyEvents, !events.isEmpty {
            List(events) { item in
                HStack(alignment: .top, spacing: 10) {
                    Text(item.clock)
                        .font(.caption.monospacedDigit().bold())
                        .foregroundStyle(appState.appTheme.secondaryAccent)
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
            ProgressView("Loading Lineups...").tint(appState.appTheme.accentColor)
            Spacer()
        } else if let lineups = summary?.lineups, !lineups.isEmpty {
            List {
                ForEach(lineups) { team in
                    Section(team.formation.isEmpty ? team.teamName : "\(team.teamName) (\(team.formation))") {
                        ForEach(team.players.filter { $0.isStarter }) { player in
                            HStack {
                                Text(player.jersey.isEmpty ? "•" : "#\(player.jersey)")
                                    .font(.caption.monospacedDigit().bold())
                                    .foregroundStyle(appState.appTheme.secondaryAccent)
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
