import SwiftUI
import UniformTypeIdentifiers

// MARK: - Nuvio-Style Grouped "My Settings" Hub

struct SettingsView: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    // Section 1: Personalization
                    VStack(spacing: 0) {
                        NavigationLink {
                            AppearanceSettingsView().environmentObject(appState)
                        } label: {
                            SettingsHubRow(
                                icon: "paintpalette.fill",
                                title: "Appearance",
                                subtitle: "\(appState.appTheme.rawValue) • \(appState.cardGradientStyle.rawValue)"
                            )
                        }
                        .buttonStyle(.plain)

                        Divider().overlay(FjordTheme.border).padding(.leading, 66)

                        NavigationLink {
                            RegionsSettingsView().environmentObject(appState)
                        } label: {
                            SettingsHubRow(
                                icon: "globe",
                                title: "Languages & Countries",
                                subtitle: appState.selectedRegions.isEmpty
                                    ? "All regions shown"
                                    : "\(appState.selectedRegions.count) regions selected"
                            )
                        }
                        .buttonStyle(.plain)
                    }
                    .background(FjordTheme.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(FjordTheme.border, lineWidth: 1))

                    // Section 2: Streaming & Sports
                    VStack(spacing: 0) {
                        NavigationLink {
                            ProvidersSettingsView().environmentObject(appState)
                        } label: {
                            SettingsHubRow(
                                icon: "tv.fill",
                                title: "Live TV & Providers",
                                subtitle: "\(appState.playlists.count) playlist\(appState.playlists.count == 1 ? "" : "s") • \(appState.channels.count) channels"
                            )
                        }
                        .buttonStyle(.plain)

                        Divider().overlay(FjordTheme.border).padding(.leading, 66)

                        NavigationLink {
                            PlaybackSettingsView().environmentObject(appState)
                        } label: {
                            SettingsHubRow(
                                icon: "play.fill",
                                title: "Playback & Casting",
                                subtitle: "Pure AVPlayer • \(appState.bufferPreset.label) • Chromecast"
                            )
                        }
                        .buttonStyle(.plain)

                        Divider().overlay(FjordTheme.border).padding(.leading, 66)

                        NavigationLink {
                            SportsSettingsView().environmentObject(appState)
                        } label: {
                            SettingsHubRow(
                                icon: "sportscourt.fill",
                                title: "Sports Hub",
                                subtitle: "\(appState.favoriteLeagues.count) leagues • \(appState.pinnedTeams.count) pinned team\(appState.pinnedTeams.count == 1 ? "" : "s")"
                            )
                        }
                        .buttonStyle(.plain)
                    }
                    .background(FjordTheme.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(FjordTheme.border, lineWidth: 1))

                    // Section 3: Data
                    VStack(spacing: 0) {
                        NavigationLink {
                            BackupSettingsView().environmentObject(appState)
                        } label: {
                            SettingsHubRow(
                                icon: "externaldrive.fill",
                                title: "Backup & Data",
                                subtitle: "Export JSON, restore settings, and manage cache"
                            )
                        }
                        .buttonStyle(.plain)
                    }
                    .background(FjordTheme.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(FjordTheme.border, lineWidth: 1))
                }
                .padding(.horizontal)
                .padding(.top, 10)
                .padding(.bottom, 60)
            }
            .background(appState.appTheme.backgroundGradient.ignoresSafeArea())
            .navigationTitle("My Settings")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .fontWeight(.bold)
                        .foregroundStyle(appState.appTheme.accentColor)
                }
            }
        }
    }
}

struct SettingsHubRow: View {
    let icon: String
    let title: String
    let subtitle: String

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .fill(FjordTheme.cardElevated)
                    .frame(width: 40, height: 40)
                Image(systemName: icon)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.white)
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(NuvioTypography.rowTitle)
                    .foregroundStyle(.white)
                Text(subtitle)
                    .font(NuvioTypography.rowSubtitle)
                    .foregroundStyle(FjordTheme.mutedText)
                    .lineLimit(2)
            }

            Spacer()

            Image(systemName: "chevron.right")
                .font(.caption.bold())
                .foregroundStyle(FjordTheme.mutedText)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 13)
        .contentShape(Rectangle())
    }
}

// MARK: - Sub-Screen 1: Appearance (6 App Themes + Match Card Gradient Style)

struct AppearanceSettingsView: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 12) {
                    Text("App Theme")
                        .font(.headline.bold())
                        .foregroundStyle(.white)

                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                        ForEach(AppTheme.allCases) { theme in
                            let selected = appState.appTheme == theme
                            Button {
                                HapticsManager.selection()
                                withAnimation(.easeInOut(duration: 0.2)) {
                                    appState.appTheme = theme
                                }
                            } label: {
                                VStack(alignment: .leading, spacing: 10) {
                                    HStack {
                                        Circle()
                                            .fill(theme.accentColor)
                                            .frame(width: 24, height: 24)
                                            .overlay(Circle().stroke(Color.white.opacity(0.3), lineWidth: 1))
                                        Spacer()
                                        if selected {
                                            Image(systemName: "checkmark.circle.fill")
                                                .foregroundStyle(theme.accentColor)
                                        }
                                    }
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(theme.rawValue)
                                            .font(.subheadline.bold())
                                            .foregroundStyle(.white)
                                        Text(theme.subtitle)
                                            .font(.caption2)
                                            .foregroundStyle(FjordTheme.mutedText)
                                            .lineLimit(2)
                                    }
                                }
                                .padding(14)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(
                                    LinearGradient(
                                        colors: [theme.canvasTopColor, FjordTheme.card],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    ),
                                    in: RoundedRectangle(cornerRadius: 16, style: .continuous)
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .stroke(selected ? theme.accentColor : FjordTheme.border, lineWidth: selected ? 1.8 : 1)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 12) {
                    Text("Match Card Gradients")
                        .font(.headline.bold())
                        .foregroundStyle(.white)

                    Picker("Gradient Style", selection: $appState.cardGradientStyle) {
                        ForEach(CardGradientStyle.allCases) { style in
                            Text(style.rawValue).tag(style)
                        }
                    }
                    .pickerStyle(.segmented)

                    Text("Team Colors blends each club's official colors from ESPN on Sports Hub cards and the Home hero banner.")
                        .font(.caption)
                        .foregroundStyle(FjordTheme.mutedText)
                }
                .padding(16)
                .fjordCard(cornerRadius: 18)
            }
            .padding()
        }
        .background(appState.appTheme.backgroundGradient.ignoresSafeArea())
        .navigationTitle("Appearance")
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Sub-Screen 2: Languages & Countries

struct RegionsSettingsView: View {
    @EnvironmentObject var appState: AppState
    @State private var showRegionsSheet = false
    @State private var showHiddenCategoriesSheet = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 14) {
                    Button {
                        showRegionsSheet = true
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Selected Regions")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.white)
                                Text(appState.selectedRegions.isEmpty ? "All Regions Shown" : appState.selectedRegions.map { "\($0.flag) \($0.rawValue)" }.sorted().joined(separator: ", "))
                                    .font(.caption)
                                    .foregroundStyle(appState.appTheme.secondaryAccent)
                                    .lineLimit(3)
                            }
                            Spacer()
                            Image(systemName: "chevron.right").foregroundStyle(.secondary)
                        }
                    }
                    .buttonStyle(.plain)

                    Divider().overlay(FjordTheme.border)

                    Toggle("Always Keep Unlabeled & Sports/PPV", isOn: $appState.keepUnlabeledAndSports)
                        .font(.subheadline)
                        .tint(appState.appTheme.accentColor)

                    Toggle("Clean Messy Channel Names", isOn: $appState.cleanChannelNames)
                        .font(.subheadline)
                        .tint(appState.appTheme.accentColor)

                    if !appState.hiddenCategories.isEmpty {
                        Divider().overlay(FjordTheme.border)
                        Button {
                            showHiddenCategoriesSheet = true
                        } label: {
                            HStack {
                                Text("Hidden Categories (\(appState.hiddenCategories.count))")
                                    .font(.subheadline)
                                    .foregroundStyle(.white)
                                Spacer()
                                Text("Manage").font(.caption.bold()).foregroundStyle(appState.appTheme.accentColor)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(16)
                .fjordCard(cornerRadius: 18)
            }
            .padding()
        }
        .background(appState.appTheme.backgroundGradient.ignoresSafeArea())
        .navigationTitle("Languages & Countries")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showRegionsSheet) {
            RegionsPickerSheet().environmentObject(appState)
        }
        .sheet(isPresented: $showHiddenCategoriesSheet) {
            HiddenCategoriesSheet().environmentObject(appState)
        }
    }
}

// MARK: - Sub-Screen 3: Live TV & Providers

struct ProvidersSettingsView: View {
    @EnvironmentObject var appState: AppState
    @State private var showAddPlaylistSheet = false
    @State private var editingPlaylist: PlaylistConfig?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 12) {
                    if appState.playlists.isEmpty {
                        Text("No providers added yet. Add your Xtream Codes login or M3U URL below.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(appState.playlists) { playlist in
                            HStack(spacing: 10) {
                                Toggle("", isOn: Binding(
                                    get: { playlist.isEnabled },
                                    set: { newVal in
                                        if let idx = appState.playlists.firstIndex(where: { $0.id == playlist.id }) {
                                            appState.playlists[idx].isEnabled = newVal
                                            Task { await appState.refreshAllPlaylists() }
                                        }
                                    }
                                ))
                                .labelsHidden()
                                .tint(appState.appTheme.accentColor)

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(playlist.name)
                                        .font(.subheadline.bold())
                                        .foregroundStyle(.white)
                                    Text("\(playlist.type.rawValue) • \(playlist.xtreamFormat.label)")
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                        .lineLimit(1)
                                }

                                Spacer()

                                Button {
                                    editingPlaylist = playlist
                                } label: {
                                    Image(systemName: "pencil")
                                        .foregroundStyle(appState.appTheme.secondaryAccent)
                                }
                                .buttonStyle(.plain)

                                Button {
                                    appState.playlists.removeAll { $0.id == playlist.id }
                                    Task { await appState.refreshAllPlaylists() }
                                } label: {
                                    Image(systemName: "trash")
                                        .foregroundStyle(FjordTheme.liveRed)
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(.vertical, 4)
                        }
                    }

                    HStack(spacing: 10) {
                        Button {
                            showAddPlaylistSheet = true
                        } label: {
                            Label("Add Provider", systemImage: "plus.circle.fill")
                                .font(.caption.bold())
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 11)
                                .background(appState.appTheme.accentColor, in: RoundedRectangle(cornerRadius: 12))
                                .foregroundStyle(.white)
                        }
                        .buttonStyle(.plain)

                        Button {
                            Task { await appState.refreshAllPlaylists() }
                        } label: {
                            Label(appState.isLoadingChannels ? "Loading..." : "Refresh (\(appState.channels.count))", systemImage: "arrow.clockwise")
                                .font(.caption.bold())
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 11)
                                .background(FjordTheme.cardElevated, in: RoundedRectangle(cornerRadius: 12))
                                .foregroundStyle(.white)
                        }
                        .buttonStyle(.plain)
                    }

                    Divider().overlay(FjordTheme.border)

                    HStack {
                        Text("Auto-Refresh Schedule")
                            .font(.subheadline)
                            .foregroundStyle(.white)
                        Spacer()
                        Picker("Auto-Refresh Schedule", selection: $appState.playlistRefreshInterval) {
                            ForEach(PlaylistRefreshInterval.allCases) { item in
                                Text(item.label).tag(item)
                            }
                        }
                        .pickerStyle(.menu)
                        .tint(appState.appTheme.accentColor)
                    }
                }
                .padding(16)
                .fjordCard(cornerRadius: 18)
            }
            .padding()
        }
        .background(appState.appTheme.backgroundGradient.ignoresSafeArea())
        .navigationTitle("Live TV & Providers")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showAddPlaylistSheet) {
            PlaylistEditorSheet(existing: nil) { config in
                appState.playlists.append(config)
                Task { await appState.refreshAllPlaylists() }
            }
        }
        .sheet(item: $editingPlaylist) { playlist in
            PlaylistEditorSheet(existing: playlist) { updated in
                if let idx = appState.playlists.firstIndex(where: { $0.id == updated.id }) {
                    appState.playlists[idx] = updated
                    Task { await appState.refreshAllPlaylists() }
                }
            }
        }
    }
}

// MARK: - Sub-Screen 4: Playback & Casting (Pure AVPlayer + Chromecast Local Relay)

struct PlaybackSettingsView: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        Text("Player Engine")
                            .font(.subheadline)
                            .foregroundStyle(.white)
                        Spacer()
                        Text("Pure AVPlayer (Hardware)")
                            .font(.caption.bold())
                            .foregroundStyle(appState.appTheme.accentColor)
                    }

                    Divider().overlay(FjordTheme.border)

                    HStack {
                        Text("Pre-Buffer Length")
                            .font(.subheadline)
                            .foregroundStyle(.white)
                        Spacer()
                        Picker("Pre-Buffer Length", selection: $appState.bufferPreset) {
                            ForEach(BufferPreset.allCases) { bp in
                                Text(bp.label).tag(bp)
                            }
                        }
                        .pickerStyle(.menu)
                        .tint(appState.appTheme.accentColor)
                    }

                    Toggle("Wait to Minimize Stalling", isOn: $appState.minimizeStalling)
                        .font(.subheadline)
                        .tint(appState.appTheme.accentColor)

                    Toggle("Keep Buffering While Paused", isOn: $appState.bufferWhilePaused)
                        .font(.subheadline)
                        .tint(appState.appTheme.accentColor)

                    HStack {
                        Text("Auto-Reconnect on Stall")
                            .font(.subheadline)
                            .foregroundStyle(.white)
                        Spacer()
                        Picker("Auto-Reconnect on Stall", selection: $appState.autoReconnectSeconds) {
                            Text("Off").tag(0)
                            Text("After 5s").tag(5)
                            Text("After 8s").tag(8)
                            Text("After 15s").tag(15)
                        }
                        .pickerStyle(.menu)
                        .tint(appState.appTheme.accentColor)
                    }

                    Divider().overlay(FjordTheme.border)

                    Text("Default Aspect Ratio")
                        .font(.caption.bold())
                        .foregroundStyle(FjordTheme.mutedText)
                    Picker("Default Aspect Ratio", selection: $appState.defaultAspectMode) {
                        ForEach(VideoAspectMode.allCases) { mode in
                            Text(mode.rawValue).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)

                    Toggle("Keep Screen Awake", isOn: $appState.keepScreenAwake)
                        .font(.subheadline)
                        .tint(appState.appTheme.accentColor)

                    HStack {
                        Text("Sleep Timer")
                            .font(.subheadline)
                            .foregroundStyle(.white)
                        Spacer()
                        Picker("Sleep Timer", selection: $appState.sleepTimer) {
                            ForEach(SleepTimerOption.allCases) { opt in
                                Text(opt.label).tag(opt)
                            }
                        }
                        .pickerStyle(.menu)
                        .tint(appState.appTheme.accentColor)
                    }

                    HStack {
                        Text("External Backup Player")
                            .font(.subheadline)
                            .foregroundStyle(.white)
                        Spacer()
                        Picker("External Backup Player", selection: $appState.externalPlayer) {
                            ForEach(ExternalPlayerApp.allCases) { ext in
                                Text(ext.rawValue).tag(ext)
                            }
                        }
                        .pickerStyle(.menu)
                        .tint(appState.appTheme.accentColor)
                    }

                    HStack {
                        Text("Quality / Bitrate Cap")
                            .font(.subheadline)
                            .foregroundStyle(.white)
                        Spacer()
                        Picker("Quality / Bitrate Cap", selection: $appState.streamQualityCap) {
                            ForEach(StreamQualityCap.allCases) { cap in
                                Text(cap.rawValue).tag(cap)
                            }
                        }
                        .pickerStyle(.menu)
                        .tint(appState.appTheme.accentColor)
                    }
                }
                .padding(16)
                .fjordCard(cornerRadius: 18)

                // Chromecast Section
                VStack(alignment: .leading, spacing: 10) {
                    Label("Chromecast", systemImage: "tv.badge.wifi")
                        .font(.subheadline.bold())
                        .foregroundStyle(appState.appTheme.secondaryAccent)

                    Toggle("Local iPhone Cast Relay (IPTV CORS Fix)", isOn: $appState.useLocalCastRelay)
                        .font(.subheadline)
                        .tint(appState.appTheme.accentColor)

                    Text("Turn this ON if your Chromecast fails to load a channel directly. F Sport relays the stream over your Wi-Fi with CORS headers and your custom User-Agent.")
                        .font(.caption)
                        .foregroundStyle(FjordTheme.mutedText)
                }
                .padding(16)
                .fjordCard(cornerRadius: 18)
            }
            .padding()
        }
        .background(appState.appTheme.backgroundGradient.ignoresSafeArea())
        .navigationTitle("Playback & Casting")
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Sub-Screen 5: Sports Hub Settings

struct SportsSettingsView: View {
    @EnvironmentObject var appState: AppState
    @State private var showLeaguesSheet = false
    @State private var newPinnedTeam = ""

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 14) {
                    Toggle("Hide Scores (Spoiler-Free)", isOn: $appState.hideScores)
                        .font(.subheadline)
                        .tint(appState.appTheme.accentColor)

                    Toggle("Prioritize 4K / 60FPS / FHD Feeds", isOn: $appState.qualityPriorityEnabled)
                        .font(.subheadline)
                        .tint(appState.appTheme.accentColor)

                    HStack {
                        Text("Live Score Auto-Refresh")
                            .font(.subheadline)
                            .foregroundStyle(.white)
                        Spacer()
                        Picker("Live Score Auto-Refresh", selection: $appState.scoreRefreshInterval) {
                            ForEach(ScoreRefreshInterval.allCases) { s in
                                Text(s.label).tag(s)
                            }
                        }
                        .pickerStyle(.menu)
                        .tint(appState.appTheme.accentColor)
                    }

                    Divider().overlay(FjordTheme.border)

                    Button {
                        showLeaguesSheet = true
                    } label: {
                        HStack {
                            Text("Favorite & Hidden Leagues")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.white)
                            Spacer()
                            Image(systemName: "chevron.right").foregroundStyle(.secondary)
                        }
                    }
                    .buttonStyle(.plain)

                    Divider().overlay(FjordTheme.border)

                    Text("Pinned Teams")
                        .font(.caption.bold())
                        .foregroundStyle(appState.appTheme.secondaryAccent)

                    ForEach(Array(appState.pinnedTeams).sorted(), id: \.self) { team in
                        HStack {
                            Text(team).font(.subheadline)
                            Spacer()
                            Button {
                                appState.togglePinnedTeam(team)
                            } label: {
                                Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary)
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    HStack {
                        TextField("Add team (e.g. Man United, Arsenal)", text: $newPinnedTeam)
                            .textFieldStyle(.roundedBorder)
                        Button("Add") {
                            let trimmed = newPinnedTeam.trimmingCharacters(in: .whitespaces)
                            if !trimmed.isEmpty {
                                appState.togglePinnedTeam(trimmed)
                                newPinnedTeam = ""
                            }
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(appState.appTheme.accentColor)
                    }
                }
                .padding(16)
                .fjordCard(cornerRadius: 18)
            }
            .padding()
        }
        .background(appState.appTheme.backgroundGradient.ignoresSafeArea())
        .navigationTitle("Sports Hub")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showLeaguesSheet) {
            LeaguesManagerSheet().environmentObject(appState)
        }
    }
}

// MARK: - Sub-Screen 6: Backup & Data

struct BackupSettingsView: View {
    @EnvironmentObject var appState: AppState
    @State private var isExportingBackup = false
    @State private var isImportingBackup = false
    @State private var exportDocument = BackupDocument(data: Data())
    @State private var backupStatusMessage: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 10) {
                        Button {
                            exportDocument = BackupDocument(data: appState.exportBackupData())
                            isExportingBackup = true
                        } label: {
                            Label("Export Backup", systemImage: "square.and.arrow.up")
                                .font(.caption.bold())
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 11)
                                .background(appState.appTheme.accentColor, in: RoundedRectangle(cornerRadius: 12))
                                .foregroundStyle(.white)
                        }
                        .buttonStyle(.plain)

                        Button {
                            isImportingBackup = true
                        } label: {
                            Label("Restore Backup", systemImage: "square.and.arrow.down")
                                .font(.caption.bold())
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 11)
                                .background(FjordTheme.cardElevated, in: RoundedRectangle(cornerRadius: 12))
                                .foregroundStyle(.white)
                        }
                        .buttonStyle(.plain)
                    }

                    if let backupStatusMessage {
                        Text(backupStatusMessage)
                            .font(.caption)
                            .foregroundStyle(appState.appTheme.secondaryAccent)
                    }

                    Divider().overlay(FjordTheme.border)

                    Divider().overlay(FjordTheme.border)

                    VStack(alignment: .leading, spacing: 10) {
                        Text("On-Device Storage & Cache")
                            .font(.caption.bold())
                            .foregroundStyle(appState.appTheme.secondaryAccent)
                        Text(appState.storageSummaryText())
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(FjordTheme.mutedText)

                        HStack {
                            Text("Logo Cache Limit")
                                .font(.subheadline)
                                .foregroundStyle(.white)
                            Spacer()
                            Picker("Logo Cache Limit", selection: $appState.maxCacheSizeMB) {
                                Text("250 MB").tag(250)
                                Text("500 MB").tag(500)
                                Text("1024 MB").tag(1024)
                            }
                            .pickerStyle(.menu)
                            .tint(appState.appTheme.accentColor)
                        }
                    }

                    Divider().overlay(FjordTheme.border)

                    HStack(spacing: 16) {
                        Button {
                            appState.clearLogoDiskCache()
                        } label: {
                            Label("Clear Logo Cache", systemImage: "photo.on.rectangle.angled")
                                .font(.caption.bold())
                                .foregroundStyle(FjordTheme.amber)
                        }
                        .buttonStyle(.plain)

                        Spacer()

                        Button {
                            appState.clearChannelCache()
                            appState.showToast("Channel cache cleared")
                        } label: {
                            Label("Clear Channel Cache", systemImage: "trash")
                                .font(.caption.bold())
                                .foregroundStyle(FjordTheme.liveRed)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(16)
                .fjordCard(cornerRadius: 18)
            }
            .padding()
        }
        .background(appState.appTheme.backgroundGradient.ignoresSafeArea())
        .navigationTitle("Backup & Data")
        .navigationBarTitleDisplayMode(.inline)
        .fileExporter(
            isPresented: $isExportingBackup,
            document: exportDocument,
            contentType: .json,
            defaultFilename: "FSport-Backup"
        ) { result in
            switch result {
            case .success:
                backupStatusMessage = "Backup saved to Files."
            case .failure(let err):
                backupStatusMessage = "Export failed: \(err.localizedDescription)"
            }
        }
        .fileImporter(
            isPresented: $isImportingBackup,
            allowedContentTypes: [.json]
        ) { result in
            switch result {
            case .success(let url):
                let accessed = url.startAccessingSecurityScopedResource()
                defer { if accessed { url.stopAccessingSecurityScopedResource() } }
                do {
                    let data = try Data(contentsOf: url)
                    try appState.importBackupData(data)
                    backupStatusMessage = "Backup restored! Refreshing playlists..."
                    Task { await appState.refreshAllPlaylists() }
                } catch {
                    backupStatusMessage = "Restore failed: \(error.localizedDescription)"
                }
            case .failure(let err):
                backupStatusMessage = "Import failed: \(err.localizedDescription)"
            }
        }
    }
}

// MARK: - Supporting Editor & Picker Sheets (All Preserved)

struct PlaylistEditorSheet: View {
    @Environment(\.dismiss) private var dismiss
    let existing: PlaylistConfig?
    let onSave: (PlaylistConfig) -> Void

    @State private var name = ""
    @State private var type: PlaylistSourceType = .xtream
    @State private var serverURL = ""
    @State private var username = ""
    @State private var password = ""
    @State private var userAgent = ""
    @State private var xtreamFormat: XtreamStreamFormat = .hls

    var body: some View {
        NavigationStack {
            Form {
                Section("Provider Details") {
                    Picker("Format", selection: $type) {
                        ForEach(PlaylistSourceType.allCases) { item in
                            Text(item.rawValue).tag(item)
                        }
                    }
                    TextField("Playlist Name", text: $name)
                    TextField(type == .xtream ? "Server URL (http://host:8080)" : "M3U URL", text: $serverURL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    if type == .xtream {
                        TextField("Username", text: $username)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                        SecureField("Password", text: $password)
                        Picker("Stream Container", selection: $xtreamFormat) {
                            ForEach(XtreamStreamFormat.allCases) { fmt in
                                Text(fmt.label).tag(fmt)
                            }
                        }
                    }
                }

                Section("Advanced") {
                    TextField("Custom User-Agent (optional)", text: $userAgent)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }
            }
            .navigationTitle(existing == nil ? "Add Provider" : "Edit Provider")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        let config = PlaylistConfig(
                            id: existing?.id ?? UUID(),
                            name: name.isEmpty ? "My Playlist" : name,
                            type: type,
                            serverURL: serverURL,
                            username: username,
                            password: password,
                            epgURL: existing?.epgURL ?? "",
                            isEnabled: existing?.isEnabled ?? true,
                            userAgent: userAgent,
                            xtreamFormat: xtreamFormat
                        )
                        onSave(config)
                        dismiss()
                    }
                    .disabled(serverURL.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .onAppear {
                if let existing {
                    name = existing.name
                    type = existing.type
                    serverURL = existing.serverURL
                    username = existing.username
                    password = existing.password
                    userAgent = existing.userAgent
                    xtreamFormat = existing.xtreamFormat
                }
            }
        }
    }
}

struct RegionsPickerSheet: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section("Select Countries / Languages (Leave Empty for All)") {
                    ForEach(RegionFilter.allCases) { region in
                        let selected = appState.selectedRegions.contains(region)
                        Button {
                            appState.toggleRegion(region)
                        } label: {
                            HStack {
                                Text("\(region.flag) \(region.rawValue)")
                                    .foregroundStyle(.white)
                                Spacer()
                                if selected {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(appState.appTheme.accentColor)
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Languages & Countries")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Clear All") { appState.selectedRegions.removeAll() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

struct LeaguesManagerSheet: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                ForEach(SportCategory.allCases) { category in
                    Section(category.rawValue) {
                        ForEach(SportLeague.allCases.filter { $0.category == category }) { league in
                            let isFav = appState.favoriteLeagues.contains(league)
                            let isHidden = appState.hiddenLeagues.contains(league)
                            HStack {
                                Text(league.displayName)
                                    .foregroundStyle(isHidden ? Color.secondary : Color.white)
                                Spacer()
                                Button {
                                    appState.toggleFavoriteLeague(league)
                                } label: {
                                    Image(systemName: isFav ? "star.fill" : "star")
                                        .foregroundStyle(isFav ? appState.appTheme.accentColor : Color.secondary)
                                }
                                .buttonStyle(.plain)

                                Button {
                                    appState.toggleHiddenLeague(league)
                                } label: {
                                    Image(systemName: isHidden ? "eye.slash.fill" : "eye")
                                        .foregroundStyle(isHidden ? FjordTheme.amber : Color.secondary)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Manage Leagues")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

struct HiddenCategoriesSheet: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                ForEach(Array(appState.hiddenCategories).sorted(), id: \.self) { category in
                    HStack {
                        Text(category)
                        Spacer()
                        Button("Unhide") {
                            appState.unhideCategory(category)
                        }
                        .foregroundStyle(appState.appTheme.accentColor)
                    }
                }
            }
            .navigationTitle("Hidden Categories")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
