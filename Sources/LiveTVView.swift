import SwiftUI

struct LiveTVView: View {
    @EnvironmentObject var appState: AppState

    @State private var expandedGroups: Set<String> = []
    @State private var showRecentExpanded: Bool = false
    @State private var selectedGroupFilter: String? = nil
    @State private var showCategoryDrawer: Bool = false
    @State private var showSearchField: Bool = false
    @State private var inlineSearchText: String = ""
    @State private var searchResults: [Channel] = []

    // Fjord Inline Player States
    @State private var inlineEngine: PlayerEngine = .avplayer
    @State private var inlineReloadToken = UUID()
    @State private var inlinePiPTrigger: UUID? = nil
    @State private var pendingInlinePiP: Bool = false
    @State private var inlineMuted = false
    @State private var inlinePaused = false
    @State private var inlineSeekRequest: PlayerSeekRequest? = nil
    @State private var showInlineControls = true
    @State private var inlineTechInfo = StreamTechInfo()
    @State private var inlineAudioTracks: [PlayerTrack] = []
    @State private var inlineSubtitleTracks: [PlayerTrack] = []
    @State private var inlineSelectedAudioID: String?
    @State private var inlineSelectedSubtitleID: String?
    @State private var showInlineTracksSheet: Bool = false
    @State private var groupPageLimits: [String: Int] = [:]

    private var displayedGroups: [CategorySummary] {
        if let filter = selectedGroupFilter {
            return appState.visibleCategorySummaries.filter { $0.name == filter }
        }
        return appState.visibleCategorySummaries
    }

    var body: some View {
        ZStack(alignment: .leading) {
            Color.black.ignoresSafeArea()

            VStack(spacing: 0) {
                // Top-Right Nuvio Settings Avatar
                HStack {
                    Spacer()
                    NuvioSettingsButton {
                        appState.isSettingsPresented = true
                    }
                }
                .padding(.horizontal)
                .padding(.top, 6)

                // Bold Nuvio "Live TV" Header + Overflow Menu
                HStack(alignment: .center) {
                    Text("Live TV")
                        .nuvioDisplayTitle()
                    Spacer()
                    Menu {
                        Button {
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                                showCategoryDrawer = true
                            }
                        } label: {
                            Label("Open Category Drawer", systemImage: "sidebar.left")
                        }
                        Picker("Sort Groups", selection: $appState.categorySortMode) {
                            ForEach(CategorySortMode.allCases) { mode in
                                Text(mode.rawValue).tag(mode)
                            }
                        }
                        Button {
                            Task { await appState.refreshAllPlaylists() }
                        } label: {
                            Label("Refresh Playlists", systemImage: "arrow.clockwise")
                        }
                    } label: {
                        Image(systemName: "ellipsis")
                            .rotationEffect(.degrees(90))
                            .font(.title3.weight(.semibold))
                            .foregroundStyle(.white)
                            .frame(width: 36, height: 36)
                    }
                }
                .padding(.horizontal)
                .padding(.bottom, 8)

                // Fjord Edge-to-Edge Inline Video Player + Now Playing Strip (pins cleanly when playing)
                if let active = appState.activeChannel,
                   !appState.isPlayerExpanded && !appState.isMultiViewPresented && !appState.isInAppPiP {
                    inlinePlayerSection(active: active)
                }

                // Main Scrollable Nuvio Live TV Area
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        // Nuvio Quick-Action Icon Row
                        HStack(spacing: 0) {
                            quickActionButton(icon: "magnifyingglass", title: "Search", active: showSearchField) {
                                withAnimation(.easeInOut(duration: 0.2)) {
                                    showSearchField.toggle()
                                    if !showSearchField {
                                        inlineSearchText = ""
                                        searchResults = []
                                    }
                                }
                            }
                            quickActionButton(icon: "line.3.horizontal", title: "Groups", active: showCategoryDrawer) {
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                                    showCategoryDrawer = true
                                }
                            }
                            quickActionButton(icon: "rectangle.grid.2x2", title: "Multiview", active: false) {
                                appState.isMultiViewPresented = true
                            }
                            quickActionButton(icon: "bookmark.fill", title: "Saved", active: selectedGroupFilter == "__FAVS__") {
                                selectedGroupFilter = (selectedGroupFilter == "__FAVS__") ? nil : "__FAVS__"
                            }
                            quickActionButton(icon: "arrow.clockwise", title: "Refresh", active: appState.isLoadingChannels) {
                                Task { await appState.refreshAllPlaylists() }
                            }
                        }
                        .padding(.vertical, 2)

                        // Nuvio "All playlists | X groups" Bar
                        Button {
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                                showCategoryDrawer = true
                            }
                        } label: {
                            HStack {
                                Image(systemName: "text.badge.checkmark")
                                    .font(.subheadline)
                                    .foregroundStyle(.white)
                                Text(selectedGroupFilter == nil ? "All playlists" : (selectedGroupFilter == "__FAVS__" ? "Saved Channels" : (selectedGroupFilter ?? "All playlists")))
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.white)
                                    .lineLimit(1)
                                Spacer()
                                Text("\(appState.visibleCategorySummaries.count) groups")
                                    .font(.subheadline)
                                    .foregroundStyle(FjordTheme.mutedText)
                                Image(systemName: "chevron.down")
                                    .font(.caption.bold())
                                    .foregroundStyle(FjordTheme.mutedText)
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 13)
                            .background(FjordTheme.card, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(FjordTheme.border, lineWidth: 1))
                        }
                        .buttonStyle(.plain)

                        // Inline Search Field (when Search quick-action is active)
                        if showSearchField {
                            HStack(spacing: 10) {
                                Image(systemName: "magnifyingglass")
                                    .foregroundStyle(FjordTheme.mutedText)
                                TextField("Filter channels...", text: $inlineSearchText)
                                    .font(.subheadline)
                                    .foregroundStyle(.white)
                                    .autocorrectionDisabled()
                                if !inlineSearchText.isEmpty {
                                    Button {
                                        inlineSearchText = ""
                                        searchResults = []
                                    } label: {
                                        Image(systemName: "xmark.circle.fill")
                                            .foregroundStyle(FjordTheme.mutedText)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 11)
                            .background(FjordTheme.cardElevated, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(FjordTheme.border, lineWidth: 1))
                        }

                        // Clean Dismissible Inline Error Banner (like Nuvio's red notice)
                        if let err = appState.lastError, !err.isEmpty {
                            HStack(alignment: .top, spacing: 10) {
                                Text(err)
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(FjordTheme.liveRed)
                                    .lineLimit(2)
                                Spacer()
                                Button {
                                    appState.lastError = nil
                                } label: {
                                    Image(systemName: "xmark")
                                        .font(.caption2.bold())
                                        .foregroundStyle(FjordTheme.liveRed)
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(FjordTheme.liveRed.opacity(0.12), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        }

                        // Body: Search Results OR Saved Channels OR Nuvio Expandable Group Cards
                        if !inlineSearchText.trimmingCharacters(in: .whitespaces).isEmpty {
                            if searchResults.isEmpty {
                                ContentUnavailableView("No Matching Channels", systemImage: "magnifyingglass")
                                    .padding(.vertical, 36)
                            } else {
                                LazyVStack(spacing: 0) {
                                    ForEach(searchResults) { channel in
                                        channelRow(channel)
                                    }
                                }
                                .background(FjordTheme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(FjordTheme.border, lineWidth: 1))
                            }
                        } else if appState.filteredChannels.isEmpty {
                            ContentUnavailableView(
                                "No Channels Loaded",
                                systemImage: "tv.slash",
                                description: Text("Tap the top-right gear icon to open My Settings and add your M3U or Xtream provider.")
                            )
                            .padding(.vertical, 44)
                        } else if selectedGroupFilter == "__FAVS__" {
                            if appState.favoriteChannels.isEmpty {
                                ContentUnavailableView(
                                    "No Saved Channels",
                                    systemImage: "bookmark",
                                    description: Text("Bookmark channels to access them quickly here.")
                                )
                                .padding(.vertical, 36)
                            } else {
                                LazyVStack(spacing: 0) {
                                    ForEach(appState.favoriteChannels) { channel in
                                        channelRow(channel)
                                    }
                                }
                                .background(FjordTheme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(FjordTheme.border, lineWidth: 1))
                            }
                        } else {
                            // 1. "Recently watched" Nuvio Expandable Group Card
                            if !appState.recentChannels.isEmpty && selectedGroupFilter == nil {
                                NuvioExpandableGroupCard(
                                    iconName: "clock.arrow.circlepath",
                                    title: "Recently watched",
                                    count: appState.recentChannels.count,
                                    previewLogos: Array(appState.recentChannels.compactMap { $0.logoURL }.prefix(4)),
                                    isPinned: nil,
                                    isExpanded: showRecentExpanded,
                                    onToggleExpand: {
                                        HapticsManager.selection()
                                        withAnimation(.easeInOut(duration: 0.2)) {
                                            showRecentExpanded.toggle()
                                        }
                                    },
                                    onTogglePin: nil
                                ) {
                                    ForEach(appState.recentChannels) { channel in
                                        channelRow(channel)
                                    }
                                }
                            }

                            // 2. Playlist Category Expandable Group Cards
                            LazyVStack(spacing: 10) {
                                ForEach(displayedGroups) { group in
                                    let isExpanded = expandedGroups.contains(group.name) || selectedGroupFilter == group.name
                                    NuvioExpandableGroupCard(
                                        iconName: iconForGroup(group.name),
                                        title: group.name,
                                        count: group.count,
                                        previewLogos: group.previewLogoURLs,
                                        isPinned: group.isPinned,
                                        isExpanded: isExpanded,
                                        onToggleExpand: {
                                            HapticsManager.selection()
                                            withAnimation(.easeInOut(duration: 0.2)) {
                                                if expandedGroups.contains(group.name) {
                                                    expandedGroups.remove(group.name)
                                                } else {
                                                    expandedGroups.insert(group.name)
                                                }
                                            }
                                        },
                                        onTogglePin: {
                                            appState.togglePinCategory(group.name)
                                        }
                                    ) {
                                        let groupList = appState.filteredChannels.filter { $0.group == group.name }
                                        let limit = groupPageLimits[group.name] ?? 80
                                        let slice = Array(groupList.prefix(limit))
                                        ForEach(slice) { channel in
                                            channelRow(channel)
                                        }
                                        if slice.count < groupList.count {
                                            Button {
                                                groupPageLimits[group.name] = limit + 100
                                            } label: {
                                                Text("Load More (\(groupList.count - slice.count) remaining)")
                                                    .font(.caption.bold())
                                                    .foregroundStyle(.white)
                                                    .frame(maxWidth: .infinity)
                                                    .padding(.vertical, 12)
                                            }
                                            .buttonStyle(.plain)
                                        }
                                    }
                                }
                            }
                        }
                    }
                    .padding(.horizontal)
                    .padding(.bottom, 125)
                }
            }

            // Slide-Over Category Drawer with Pin & Hide Swipe Actions
            if showCategoryDrawer {
                Color.black.opacity(0.65)
                    .ignoresSafeArea()
                    .onTapGesture {
                        withAnimation(.easeOut(duration: 0.2)) { showCategoryDrawer = false }
                    }

                CategoryDrawerView(
                    selectedGroup: Binding(
                        get: { selectedGroupFilter ?? "All" },
                        set: { newVal in
                            if newVal == "All" {
                                selectedGroupFilter = nil
                            } else if newVal == "Favorites" {
                                selectedGroupFilter = "__FAVS__"
                            } else {
                                selectedGroupFilter = newVal
                                expandedGroups.insert(newVal)
                            }
                        }
                    ),
                    isPresented: $showCategoryDrawer
                )
                .frame(width: 295)
                .transition(.move(edge: .leading))
            }
        }
        .task(id: inlineSearchText) {
            try? await Task.sleep(nanoseconds: 160_000_000)
            guard !Task.isCancelled else { return }
            searchResults = await appState.searchChannelsAsync(query: inlineSearchText, limit: 80)
        }
        .sheet(isPresented: $showInlineTracksSheet) {
            TrackSelectionSheet(
                audioTracks: inlineAudioTracks,
                subtitleTracks: inlineSubtitleTracks,
                selectedAudioID: $inlineSelectedAudioID,
                selectedSubtitleID: $inlineSelectedSubtitleID
            )
            .presentationDetents([.medium])
        }
    }

    // MARK: - Quick Action Button

    private func quickActionButton(icon: String, title: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button {
            HapticsManager.light()
            action()
        } label: {
            VStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 19, weight: .semibold))
                    .foregroundStyle(active ? Color.white : Color.white.opacity(0.85))
                Text(title)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(active ? Color.white : FjordTheme.mutedText)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 6)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Channel Row Helper

    private func channelRow(_ channel: Channel) -> some View {
        let isPlaying = appState.activeChannel?.id == channel.id
        return ChannelRowCard(
            channel: channel,
            displayName: appState.displayName(for: channel),
            qualityBadges: appState.qualityBadges(for: channel),
            isPlaying: isPlaying,
            isFavorite: appState.favoriteChannelIDs.contains(channel.id),
            onToggleFavorite: { appState.toggleFavorite(channel) }
        )
        .onTapGesture {
            HapticsManager.light()
            if isPlaying {
                appState.isInAppPiP = false
                appState.isPlayerExpanded = true
            } else {
                appState.play(channel, expand: false)
            }
        }
        .contextMenu {
            Button {
                appState.play(channel, expand: true)
            } label: {
                Label("Play Fullscreen", systemImage: "play.fill")
            }
            Button {
                appState.openInMultiView(secondary: channel)
            } label: {
                Label("Add to Multi-View", systemImage: "rectangle.split.2x2")
            }
            Button {
                appState.toggleFavorite(channel)
            } label: {
                Label(
                    appState.favoriteChannelIDs.contains(channel.id) ? "Remove from Library" : "Save to Library",
                    systemImage: "bookmark"
                )
            }
            Divider()
            ForEach(ExternalPlayerApp.allCases) { ext in
                Button {
                    ExternalPlayerLauncher.open(channel: channel, in: ext)
                } label: {
                    Label("Open in \(ext.rawValue)", systemImage: "arrow.up.right.square")
                }
            }
        }
    }

    // MARK: - Fjord Inline Video Player + Now Playing Info Strip

    private func inlinePlayerSection(active: Channel) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            ZStack {
                DualEnginePlayerSurface(
                    channel: active,
                    engine: inlineEngine,
                    aspectMode: appState.defaultAspectMode,
                    isMuted: inlineMuted,
                    isPaused: inlinePaused,
                    seekRequest: inlineSeekRequest,
                    reloadToken: inlineReloadToken,
                    pipToggleTrigger: inlinePiPTrigger,
                    selectedAudioTrackID: inlineSelectedAudioID,
                    selectedSubtitleTrackID: inlineSelectedSubtitleID,
                    showsNativeControls: false,
                    onTracksLoaded: { audio, subs in
                        inlineAudioTracks = audio
                        inlineSubtitleTracks = subs
                    },
                    onStatusChange: { msg in
                        if pendingInlinePiP && msg == nil && inlineEngine == .avplayer {
                            pendingInlinePiP = false
                            inlinePiPTrigger = UUID()
                        }
                    },
                    onTechInfoUpdate: { info in
                        inlineTechInfo = info
                    }
                )
                .frame(maxWidth: .infinity)
                .aspectRatio(16.0 / 9.0, contentMode: .fit)
                .background(Color.black)
                .contentShape(Rectangle())
                .onTapGesture {
                    withAnimation(.easeInOut(duration: 0.18)) {
                        showInlineControls.toggle()
                    }
                }

                if showInlineControls {
                    VStack {
                        HStack(spacing: 8) {
                            Menu {
                                Button {
                                    HapticsManager.light()
                                    inlineEngine = (inlineEngine == .vlc) ? .avplayer : .vlc
                                    inlineReloadToken = UUID()
                                    appState.showToast(inlineEngine == .vlc ? "Switched to VLCKit" : "Switched to AVPlayer")
                                } label: {
                                    Label("Switch Engine (\(inlineEngine == .vlc ? "to AVPlayer" : "to VLCKit"))", systemImage: "cpu")
                                }
                                Button {
                                    showInlineTracksSheet = true
                                } label: {
                                    Label("Audio & Subtitles", systemImage: "captions.bubble")
                                }
                                Button {
                                    inlineReloadToken = UUID()
                                } label: {
                                    Label("Reconnect Stream", systemImage: "arrow.clockwise")
                                }
                                Button {
                                    HapticsManager.light()
                                    appState.isInAppPiP = true
                                } label: {
                                    Label("Float as In-App PiP", systemImage: "rectangle.inset.bottomright.filled")
                                }
                                Button {
                                    appState.isMultiViewPresented = true
                                } label: {
                                    Label("Open in Multi-View", systemImage: "rectangle.split.2x2")
                                }
                                Divider()
                                ForEach(ExternalPlayerApp.allCases) { ext in
                                    Button {
                                        ExternalPlayerLauncher.open(channel: active, in: ext)
                                    } label: {
                                        Label("Open in \(ext.rawValue)", systemImage: "arrow.up.right.square")
                                    }
                                }
                            } label: {
                                Image(systemName: "ellipsis")
                                    .rotationEffect(.degrees(90))
                                    .font(.subheadline.bold())
                                    .foregroundStyle(.white)
                                    .frame(width: 34, height: 34)
                                    .background(Color.black.opacity(0.45), in: Circle())
                            }

                            Spacer()

                            AirPlayRoutePickerButton()
                                .frame(width: 32, height: 32)
                                .background(Color.black.opacity(0.45), in: Circle())

                            Button {
                                HapticsManager.light()
                                if inlineEngine == .vlc {
                                    inlineEngine = .avplayer
                                    pendingInlinePiP = true
                                    inlineReloadToken = UUID()
                                } else {
                                    inlinePiPTrigger = UUID()
                                }
                            } label: {
                                Image(systemName: "pip.enter")
                                    .font(.caption.bold())
                                    .foregroundStyle(.white)
                                    .frame(width: 32, height: 32)
                                    .background(Color.black.opacity(0.45), in: Circle())
                            }
                            .buttonStyle(.plain)

                            Button {
                                HapticsManager.light()
                                appState.isInAppPiP = true
                            } label: {
                                Image(systemName: "rectangle.inset.bottomright.filled")
                                    .font(.caption.bold())
                                    .foregroundStyle(.white)
                                    .frame(width: 32, height: 32)
                                    .background(Color.black.opacity(0.45), in: Circle())
                            }
                            .buttonStyle(.plain)

                            Button {
                                appState.activeChannel = nil
                            } label: {
                                Image(systemName: "xmark")
                                    .font(.caption.bold())
                                    .foregroundStyle(.white)
                                    .frame(width: 32, height: 32)
                                    .background(Color.black.opacity(0.45), in: Circle())
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.horizontal, 10)
                        .padding(.top, 8)

                        Spacer()

                        HStack(spacing: 28) {
                            Button {
                                inlineSeekRequest = PlayerSeekRequest(deltaSeconds: -10)
                            } label: {
                                Image(systemName: "gobackward.10")
                                    .font(.system(size: 18, weight: .semibold))
                                    .foregroundStyle(.white)
                                    .frame(width: 40, height: 40)
                                    .background(Color.black.opacity(0.42), in: Circle())
                            }
                            .buttonStyle(.plain)

                            Button {
                                inlinePaused.toggle()
                            } label: {
                                Image(systemName: inlinePaused ? "play.fill" : "pause.fill")
                                    .font(.system(size: 24, weight: .bold))
                                    .foregroundStyle(.white)
                                    .frame(width: 56, height: 56)
                                    .background(Color.black.opacity(0.5), in: Circle())
                            }
                            .buttonStyle(.plain)

                            Button {
                                inlineSeekRequest = PlayerSeekRequest(deltaSeconds: 10)
                            } label: {
                                Image(systemName: "goforward.10")
                                    .font(.system(size: 18, weight: .semibold))
                                    .foregroundStyle(.white)
                                    .frame(width: 40, height: 40)
                                    .background(Color.black.opacity(0.42), in: Circle())
                            }
                            .buttonStyle(.plain)
                        }

                        Spacer()

                        HStack(spacing: 8) {
                            Button {
                                inlineMuted.toggle()
                            } label: {
                                Image(systemName: inlineMuted ? "speaker.slash.fill" : "waveform")
                                    .font(.caption.bold())
                                    .foregroundStyle(.white)
                                    .frame(width: 32, height: 32)
                                    .background(Color.black.opacity(0.45), in: Circle())
                            }
                            .buttonStyle(.plain)

                            HStack(spacing: 5) {
                                Circle().fill(FjordTheme.liveRed).frame(width: 6, height: 6)
                                Text("LIVE")
                                    .font(.caption2.bold())
                                    .foregroundStyle(.white)
                            }
                            .padding(.horizontal, 9)
                            .padding(.vertical, 5)
                            .background(Color.black.opacity(0.55), in: Capsule())

                            Spacer()

                            Button {
                                appState.isPlayerExpanded = true
                            } label: {
                                Image(systemName: "arrow.up.left.and.arrow.down.right")
                                    .font(.caption.bold())
                                    .foregroundStyle(.white)
                                    .frame(width: 32, height: 32)
                                    .background(Color.black.opacity(0.45), in: Circle())
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.horizontal, 10)
                        .padding(.bottom, 8)
                    }
                    .background(
                        LinearGradient(
                            colors: [Color.black.opacity(0.5), Color.clear, Color.black.opacity(0.55)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                }
            }

            // Now Playing Title + Bookmark + Tech Spec Badges
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 10) {
                    Text(appState.displayName(for: active).uppercased())
                        .font(.headline.bold())
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    Spacer()
                    Button {
                        appState.toggleFavorite(active)
                    } label: {
                        let isFav = appState.favoriteChannelIDs.contains(active.id)
                        Image(systemName: isFav ? "bookmark.fill" : "bookmark")
                            .font(.title3.weight(.semibold))
                            .foregroundStyle(isFav ? Color.white : FjordTheme.mutedText)
                    }
                    .buttonStyle(.plain)
                }

                let badges = inlineTechInfo.badges(fallbackChannelName: active.name)
                if !badges.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(badges, id: \.self) { badge in
                                Text(badge)
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundStyle(Color.white.opacity(0.9))
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(FjordTheme.cardElevated, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(Color.black)

            Divider().overlay(FjordTheme.border)
        }
        .onAppear {
            inlineEngine = appState.resolvedEngine(for: active)
            inlinePaused = false
            PiPRetainer.shared.onRestorePlayerUI = {
                appState.isPlayerExpanded = true
            }
        }
        .onChange(of: active.id) { _, _ in
            inlineEngine = appState.resolvedEngine(for: active)
            inlinePaused = false
            inlineTechInfo = StreamTechInfo()
            inlineReloadToken = UUID()
        }
    }

    private func iconForGroup(_ name: String) -> String {
        let lower = name.lowercased()
        if lower.contains("sport") || lower.contains("soccer") || lower.contains("epl") || lower.contains("ucl") || lower.contains("nfl") || lower.contains("nba") {
            return "soccerball"
        }
        if lower.contains("24/7") || lower.contains("movie") || lower.contains("cinema") || lower.contains("vod") {
            return "film"
        }
        return "tv"
    }
}

// MARK: - Nuvio Expandable Group Card (4 Mini Logo Previews + Count + Star + Chevron)

struct NuvioExpandableGroupCard<Content: View>: View {
    let iconName: String
    let title: String
    let count: Int
    let previewLogos: [URL]
    let isPinned: Bool?
    let isExpanded: Bool
    let onToggleExpand: () -> Void
    let onTogglePin: (() -> Void)?
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(FjordTheme.cardElevated)
                        .frame(width: 44, height: 44)
                    Image(systemName: iconName)
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(.white)
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text(title)
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.white)
                        .lineLimit(1)

                    HStack(spacing: 6) {
                        ForEach(previewLogos.prefix(4), id: \.self) { url in
                            AsyncImage(url: url) { img in
                                img.resizable().scaledToFit().padding(2)
                            } placeholder: {
                                Color.white.opacity(0.08)
                            }
                            .frame(width: 24, height: 18)
                            .background(Color.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 4, style: .continuous))
                        }

                        Text("\(count) channel\(count == 1 ? "" : "s")")
                            .font(.caption)
                            .foregroundStyle(FjordTheme.mutedText)
                            .lineLimit(1)
                    }
                }

                Spacer()

                if let isPinned, let onTogglePin {
                    Button(action: onTogglePin) {
                        Image(systemName: isPinned ? "star.fill" : "star")
                            .font(.subheadline)
                            .foregroundStyle(isPinned ? Color.white : FjordTheme.mutedText)
                            .frame(width: 30, height: 30)
                    }
                    .buttonStyle(.plain)
                }

                Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                    .font(.caption.bold())
                    .foregroundStyle(FjordTheme.mutedText)
            }
            .padding(14)
            .contentShape(Rectangle())
            .onTapGesture(perform: onToggleExpand)

            if isExpanded {
                Divider().overlay(FjordTheme.border)
                LazyVStack(spacing: 0) {
                    content()
                }
            }
        }
        .background(FjordTheme.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(FjordTheme.border, lineWidth: 1)
        )
    }
}

struct ChannelRowCard: View {
    let channel: Channel
    let displayName: String
    let qualityBadges: [String]
    let isPlaying: Bool
    let isFavorite: Bool
    let onToggleFavorite: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 14) {
                AsyncImage(url: channel.logoURL) { image in
                    image.resizable().scaledToFit().padding(4)
                } placeholder: {
                    Image(systemName: "tv")
                        .foregroundStyle(isPlaying ? Color.white : FjordTheme.mutedText)
                }
                .frame(width: 48, height: 48)
                .background(FjordTheme.cardElevated, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .stroke(isPlaying ? Color.white : FjordTheme.border, lineWidth: isPlaying ? 1.4 : 1)
                )

                VStack(alignment: .leading, spacing: 4) {
                    Text(displayName)
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.white)
                        .lineLimit(1)

                    HStack(spacing: 6) {
                        Text(channel.group)
                            .font(.caption)
                            .foregroundStyle(FjordTheme.mutedText)
                            .lineLimit(1)

                        ForEach(qualityBadges, id: \.self) { badge in
                            Text(badge)
                                .font(.system(size: 9, weight: .bold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 5)
                                .padding(.vertical, 2)
                                .background(Color.white.opacity(0.14), in: Capsule())
                        }
                    }
                }

                Spacer()

                if isPlaying {
                    Image(systemName: "waveform")
                        .font(.caption.bold())
                        .foregroundStyle(.white)
                }

                Button(action: onToggleFavorite) {
                    Image(systemName: isFavorite ? "bookmark.fill" : "bookmark")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(isFavorite ? Color.white : FjordTheme.mutedText)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 11)

            Divider()
                .overlay(FjordTheme.border)
                .padding(.leading, 76)
        }
    }
}

struct CategoryDrawerView: View {
    @EnvironmentObject var appState: AppState
    @Binding var selectedGroup: String
    @Binding var isPresented: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("Categories")
                    .font(.title3.bold())
                    .foregroundStyle(.white)
                Spacer()
                Menu {
                    Picker("Sort", selection: $appState.categorySortMode) {
                        ForEach(CategorySortMode.allCases) { mode in
                            Text(mode.rawValue).tag(mode)
                        }
                    }
                } label: {
                    Label("Sort", systemImage: "arrow.up.arrow.down")
                        .font(.caption.bold())
                        .foregroundStyle(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(FjordTheme.cardElevated, in: Capsule())
                }
            }
            .padding()

            List {
                Group {
                    drawerRow(title: "All", displayTitle: "All Playlists", count: appState.filteredChannels.count, isPinned: false)
                    drawerRow(title: "Favorites", displayTitle: "Saved Channels", count: appState.favoriteChannels.count, isPinned: false)
                }
                .listRowBackground(Color.clear)

                ForEach(appState.visibleCategories, id: \.name) { item in
                    drawerRow(title: item.name, displayTitle: item.name, count: item.count, isPinned: item.isPinned)
                        .listRowBackground(Color.clear)
                        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                            Button {
                                appState.hideCategory(item.name)
                                if selectedGroup == item.name { selectedGroup = "All" }
                            } label: {
                                Label("Hide", systemImage: "eye.slash")
                            }
                            .tint(FjordTheme.amber)

                            Button {
                                appState.togglePinCategory(item.name)
                            } label: {
                                Label(item.isPinned ? "Unpin" : "Pin", systemImage: item.isPinned ? "pin.slash" : "pin")
                            }
                            .tint(Color(white: 0.35))
                        }
                }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
        }
        .background(Color(red: 0.06, green: 0.06, blue: 0.07))
        .overlay(alignment: .trailing) {
            Rectangle().fill(FjordTheme.border).frame(width: 1)
        }
    }

    private func drawerRow(title: String, displayTitle: String, count: Int, isPinned: Bool) -> some View {
        let active = selectedGroup == title
        return Button {
            HapticsManager.selection()
            selectedGroup = title
            withAnimation(.easeOut(duration: 0.2)) { isPresented = false }
        } label: {
            HStack {
                if isPinned {
                    Image(systemName: "pin.fill")
                        .font(.caption2)
                        .foregroundStyle(.white)
                }
                Text(displayTitle)
                    .font(.subheadline.weight(active ? .bold : .medium))
                    .foregroundStyle(active ? Color.white : FjordTheme.mutedText)
                    .lineLimit(1)
                Spacer()
                Text("\(count)")
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(FjordTheme.mutedText)
            }
        }
    }
}
