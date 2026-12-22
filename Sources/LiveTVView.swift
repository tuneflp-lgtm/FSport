import SwiftUI

struct LiveTVView: View {
    @EnvironmentObject var appState: AppState
    @ObservedObject private var vpnMonitor = VPNMonitor.shared

    @State private var selectedGroup: String = "All"
    @State private var showCategoryDrawer: Bool = false
    @State private var inlineEngine: PlayerEngine = .avplayer
    @State private var inlineReloadToken = UUID()
    @State private var inlinePiPTrigger: UUID? = nil
    @State private var pendingInlinePiP: Bool = false
    @State private var inlineMuted = false
    @State private var visibleLimit: Int = 150

    private var groupChannels: [Channel] {
        let source = appState.filteredChannels
        if selectedGroup == "All" {
            return source
        } else if selectedGroup == "Favorites" {
            return appState.favoriteChannels
        } else {
            return source.filter { $0.group == selectedGroup }
        }
    }

    var body: some View {
        let allInGroup = groupChannels
        let displayedSlice = Array(allInGroup.prefix(visibleLimit))

        ZStack(alignment: .leading) {
            FjordTheme.backgroundGradient.ignoresSafeArea()

            VStack(spacing: 0) {
                // Top Bar with Category Drawer button
                HStack(spacing: 12) {
                    Button {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                            showCategoryDrawer.toggle()
                        }
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "sidebar.left")
                            Text(selectedGroup)
                                .lineLimit(1)
                        }
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(FjordTheme.cardElevated, in: Capsule())
                        .overlay(Capsule().stroke(FjordTheme.electricBlue.opacity(0.5), lineWidth: 1))
                    }
                    .buttonStyle(.plain)

                    Spacer()

                    Text("\(allInGroup.count) ch")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)

                    Button {
                        appState.isMultiViewPresented = true
                    } label: {
                        Image(systemName: "rectangle.split.2x2.fill")
                            .foregroundStyle(FjordTheme.iceCyan)
                            .frame(width: 34, height: 34)
                            .background(FjordTheme.cardElevated, in: Circle())
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal)
                .padding(.vertical, 10)

                // Fjord Inline Pinned Video Player at the Top (with Portrait PiP button)
                if let active = appState.activeChannel, !appState.isPlayerExpanded && !appState.isMultiViewPresented {
                    ZStack(alignment: .bottomLeading) {
                        DualEnginePlayerSurface(
                            channel: active,
                            engine: inlineEngine,
                            aspectMode: appState.defaultAspectMode,
                            isMuted: inlineMuted,
                            reloadToken: inlineReloadToken,
                            pipToggleTrigger: inlinePiPTrigger,
                            showsNativeControls: false,
                            onStatusChange: { msg in
                                if pendingInlinePiP && msg == nil && inlineEngine == .avplayer {
                                    pendingInlinePiP = false
                                    inlinePiPTrigger = UUID()
                                }
                            }
                        )
                        .frame(maxWidth: .infinity)
                        .aspectRatio(16.0 / 9.0, contentMode: .fit)
                        .background(Color.black)

                        HStack(spacing: 8) {
                            Text(appState.displayName(for: active))
                                .font(.caption.bold())
                                .foregroundStyle(.white)
                                .lineLimit(1)
                            Spacer()
                            Button {
                                inlineMuted.toggle()
                            } label: {
                                Image(systemName: inlineMuted ? "speaker.slash.fill" : "speaker.wave.2.fill")
                                    .font(.caption)
                                    .foregroundStyle(.white)
                                    .padding(7)
                                    .background(.ultraThinMaterial, in: Circle())
                            }
                            .buttonStyle(.plain)

                            // Portrait PiP trigger right from inline Live TV
                            Button {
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
                                    .padding(7)
                                    .background(.ultraThinMaterial, in: Circle())
                            }
                            .buttonStyle(.plain)

                            Button {
                                inlineEngine = (inlineEngine == .vlc) ? .avplayer : .vlc
                                inlineReloadToken = UUID()
                            } label: {
                                Text(inlineEngine == .vlc ? "VLC" : "AVP")
                                    .font(.caption2.bold())
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 5)
                                    .background(FjordTheme.electricBlue.opacity(0.85), in: Capsule())
                            }
                            .buttonStyle(.plain)

                            Button {
                                appState.isPlayerExpanded = true
                            } label: {
                                Image(systemName: "arrow.up.left.and.arrow.down.right")
                                    .font(.caption.bold())
                                    .foregroundStyle(.white)
                                    .padding(7)
                                    .background(.ultraThinMaterial, in: Circle())
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(10)
                        .background(
                            LinearGradient(colors: [Color.clear, Color.black.opacity(0.75)], startPoint: .top, endPoint: .bottom)
                        )
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .stroke(FjordTheme.electricBlue, lineWidth: 1.5)
                    )
                    .padding(.horizontal)
                    .padding(.bottom, 8)
                    .onAppear {
                        inlineEngine = appState.resolvedEngine(for: active)
                        PiPRetainer.shared.onRestorePlayerUI = {
                            appState.isPlayerExpanded = true
                        }
                    }
                    .onChange(of: active.id) { _, _ in
                        inlineEngine = appState.resolvedEngine(for: active)
                        inlineReloadToken = UUID()
                    }
                }

                // Channel List (Paged for buttery scrolling on 10k-30k+ channel playlists)
                if appState.filteredChannels.isEmpty {
                    Spacer()
                    ContentUnavailableView(
                        "No Channels Loaded",
                        systemImage: "tv.slash",
                        description: Text("Add an M3U URL or Xtream Codes provider in My Fjord.")
                    )
                    Spacer()
                } else {
                    ScrollView {
                        LazyVStack(spacing: 8) {
                            ForEach(displayedSlice) { channel in
                                let isPlaying = appState.activeChannel?.id == channel.id
                                ChannelRowCard(
                                    channel: channel,
                                    displayName: appState.displayName(for: channel),
                                    qualityBadges: appState.qualityBadges(for: channel),
                                    isPlaying: isPlaying,
                                    isFavorite: appState.favoriteChannelIDs.contains(channel.id),
                                    onToggleFavorite: { appState.toggleFavorite(channel) }
                                )
                                .onTapGesture {
                                    if isPlaying {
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
                                            appState.favoriteChannelIDs.contains(channel.id) ? "Unpin from Home" : "Pin to Home",
                                            systemImage: "star"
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

                            if displayedSlice.count < allInGroup.count {
                                Button {
                                    visibleLimit += 150
                                } label: {
                                    Text("Load More (\(allInGroup.count - displayedSlice.count) remaining)")
                                        .font(.caption.bold())
                                        .foregroundStyle(FjordTheme.iceCyan)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 12)
                                        .fjordCard(cornerRadius: 12)
                                }
                                .buttonStyle(.plain)
                                .onAppear {
                                    visibleLimit += 150
                                }
                            }
                        }
                        .padding(.horizontal)
                        .padding(.bottom, 120)
                    }
                }
            }

            // Fjord Slide-Over Category Drawer with Pin & Hide Swipe Actions
            if showCategoryDrawer {
                Color.black.opacity(0.6)
                    .ignoresSafeArea()
                    .onTapGesture {
                        withAnimation(.easeOut(duration: 0.2)) { showCategoryDrawer = false }
                    }

                CategoryDrawerView(
                    selectedGroup: $selectedGroup,
                    isPresented: $showCategoryDrawer
                )
                .frame(width: 295)
                .transition(.move(edge: .leading))
            }
        }
        .onChange(of: selectedGroup) { _, _ in
            visibleLimit = 150
        }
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
        HStack(spacing: 12) {
            AsyncImage(url: channel.logoURL) { image in
                image.resizable().scaledToFit()
            } placeholder: {
                Image(systemName: "tv")
                    .foregroundStyle(isPlaying ? FjordTheme.iceCyan : Color.secondary)
            }
            .frame(width: 42, height: 42)
            .padding(4)
            .background(FjordTheme.cardElevated, in: RoundedRectangle(cornerRadius: 10, style: .continuous))

            VStack(alignment: .leading, spacing: 3) {
                Text(displayName)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)

                HStack(spacing: 6) {
                    Text(channel.group)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)

                    ForEach(qualityBadges, id: \.self) { badge in
                        Text(badge)
                            .font(.system(size: 9, weight: .bold))
                            .foregroundStyle(FjordTheme.iceCyan)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 2)
                            .background(FjordTheme.electricBlue.opacity(0.2), in: Capsule())
                    }
                }
            }

            Spacer()

            if isPlaying {
                Image(systemName: "waveform")
                    .font(.caption.bold())
                    .foregroundStyle(FjordTheme.iceCyan)
            }

            Button(action: onToggleFavorite) {
                Image(systemName: isFavorite ? "star.fill" : "star")
                    .foregroundStyle(isFavorite ? FjordTheme.iceCyan : Color.secondary)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .fjordCard(highlighted: isPlaying, cornerRadius: 14)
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
                        .foregroundStyle(FjordTheme.iceCyan)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(FjordTheme.cardElevated, in: Capsule())
                }
            }
            .padding()

            List {
                Group {
                    drawerRow(title: "All", count: appState.filteredChannels.count, isPinned: false)
                    drawerRow(title: "Favorites", count: appState.favoriteChannels.count, isPinned: false)
                }
                .listRowBackground(Color.clear)

                ForEach(appState.visibleCategories, id: \.name) { item in
                    drawerRow(title: item.name, count: item.count, isPinned: item.isPinned)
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
                            .tint(FjordTheme.electricBlue)
                        }
                }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
        }
        .background(FjordTheme.canvasDeep.opacity(0.97))
        .overlay(alignment: .trailing) {
            Rectangle().fill(FjordTheme.border).frame(width: 1)
        }
    }

    private func drawerRow(title: String, count: Int, isPinned: Bool) -> some View {
        let active = selectedGroup == title
        return Button {
            selectedGroup = title
            withAnimation(.easeOut(duration: 0.2)) { isPresented = false }
        } label: {
            HStack {
                if isPinned {
                    Image(systemName: "pin.fill")
                        .font(.caption2)
                        .foregroundStyle(FjordTheme.iceCyan)
                }
                Text(title)
                    .font(.subheadline.weight(active ? .bold : .medium))
                    .foregroundStyle(active ? FjordTheme.iceCyan : Color.white)
                    .lineLimit(1)
                Spacer()
                Text("\(count)")
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
        }
    }
}
