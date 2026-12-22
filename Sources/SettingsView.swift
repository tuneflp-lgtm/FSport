import SwiftUI
import UniformTypeIdentifiers

struct SettingsView: View {
    @EnvironmentObject var appState: AppState
    @ObservedObject private var vpnMonitor = VPNMonitor.shared

    @State private var showAddPlaylistSheet = false
    @State private var editingPlaylist: PlaylistConfig?
    @State private var showRegionsSheet = false
    @State private var showLeaguesSheet = false
    @State private var showHiddenCategoriesSheet = false
    @State private var newPinnedTeam = ""

    @State private var isExportingBackup = false
    @State private var isImportingBackup = false
    @State private var exportDocument = BackupDocument(data: Data())
    @State private var backupStatusMessage: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                FSportBrandHeader(vpnConnected: vpnMonitor.isConnected) {
                    appState.isMultiViewPresented = true
                }

                Text("My Fjord")
                    .font(.title2.bold())
                    .foregroundStyle(.white)

                // 1. Playlists & Providers
                settingsCard(title: "Playlists & Providers", icon: "antenna.radiowaves.left.and.right") {
                    if appState.playlists.isEmpty {
                        Text("No providers added yet. Add your Xtream Codes login or M3U URL below.")
                            .font(.caption)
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
                                .tint(FjordTheme.electricBlue)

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
                                        .foregroundStyle(FjordTheme.iceCyan)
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
                                .padding(.vertical, 10)
                                .background(FjordTheme.electricBlue, in: RoundedRectangle(cornerRadius: 12))
                                .foregroundStyle(.white)
                        }
                        .buttonStyle(.plain)

                        Button {
                            Task { await appState.refreshAllPlaylists() }
                        } label: {
                            Label(appState.isLoadingChannels ? "Loading..." : "Refresh (\(appState.channels.count))", systemImage: "arrow.clockwise")
                                .font(.caption.bold())
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                                .background(FjordTheme.cardElevated, in: RoundedRectangle(cornerRadius: 12))
                                .foregroundStyle(FjordTheme.iceCyan)
                        }
                        .buttonStyle(.plain)
                    }

                    Picker("Auto-Refresh Schedule", selection: $appState.playlistRefreshInterval) {
                        ForEach(PlaylistRefreshInterval.allCases) { item in
                            Text(item.label).tag(item)
                        }
                    }
                    .pickerStyle(.menu)
                }

                // 2. Languages & Countries
                settingsCard(title: "Languages & Countries", icon: "globe") {
                    Button {
                        showRegionsSheet = true
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Selected Regions")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.white)
                                Text(appState.selectedRegions.isEmpty ? "All Regions Shown" : appState.selectedRegions.map { "\($0.flag) \($0.rawValue)" }.sorted().joined(separator: ", "))
                                    .font(.caption2)
                                    .foregroundStyle(FjordTheme.iceCyan)
                                    .lineLimit(2)
                            }
                            Spacer()
                            Image(systemName: "chevron.right").foregroundStyle(.secondary)
                        }
                    }
                    .buttonStyle(.plain)

                    Toggle("Always Keep Unlabeled & Sports/PPV", isOn: $appState.keepUnlabeledAndSports)
                        .font(.subheadline)
                    Toggle("Clean Messy Channel Names", isOn: $appState.cleanChannelNames)
                        .font(.subheadline)

                    if !appState.hiddenCategories.isEmpty {
                        Button {
                            showHiddenCategoriesSheet = true
                        } label: {
                            HStack {
                                Text("Hidden Categories (\(appState.hiddenCategories.count))")
                                    .font(.subheadline)
                                    .foregroundStyle(.white)
                                Spacer()
                                Text("Manage").font(.caption.bold()).foregroundStyle(FjordTheme.iceCyan)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }

                // 3. Playback & Buffer (Level 2 Dual Engine)
                settingsCard(title: "Playback & Buffer (Level 2)", icon: "play.rectangle.fill") {
                    Picker("Player Engine", selection: $appState.defaultEngine) {
                        ForEach(PlayerEngine.allCases) { eng in
                            Text(eng.rawValue).tag(eng)
                        }
                    }
                    .pickerStyle(.menu)

                    Picker("Pre-Buffer Length", selection: $appState.bufferPreset) {
                        ForEach(BufferPreset.allCases) { bp in
                            Text(bp.label).tag(bp)
                        }
                    }
                    .pickerStyle(.menu)

                    Toggle("Wait to Minimize Stalling", isOn: $appState.minimizeStalling)
                        .font(.subheadline)
                    Toggle("Keep Buffering While Paused", isOn: $appState.bufferWhilePaused)
                        .font(.subheadline)

                    Picker("Auto-Reconnect on Stall", selection: $appState.autoReconnectSeconds) {
                        Text("Off").tag(0)
                        Text("After 5s").tag(5)
                        Text("After 8s").tag(8)
                        Text("After 15s").tag(15)
                    }
                    .pickerStyle(.menu)

                    Picker("Default Aspect Ratio", selection: $appState.defaultAspectMode) {
                        ForEach(VideoAspectMode.allCases) { mode in
                            Text(mode.rawValue).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)

                    Toggle("Keep Screen Awake", isOn: $appState.keepScreenAwake)
                        .font(.subheadline)

                    Picker("Sleep Timer", selection: $appState.sleepTimer) {
                        ForEach(SleepTimerOption.allCases) { opt in
                            Text(opt.label).tag(opt)
                        }
                    }
                    .pickerStyle(.menu)

                    Picker("External Backup Player", selection: $appState.externalPlayer) {
                        ForEach(ExternalPlayerApp.allCases) { ext in
                            Text(ext.rawValue).tag(ext)
                        }
                    }
                    .pickerStyle(.menu)

                    // Optional HTTP Proxy (VLCKit)
                    Divider().overlay(FjordTheme.border)
                    Toggle("Use HTTP Proxy (VLCKit)", isOn: $appState.proxyConfig.isEnabled)
                        .font(.subheadline)
                    if appState.proxyConfig.isEnabled {
                        TextField("Proxy Host (e.g. 1.2.3.4)", text: $appState.proxyConfig.host)
                            .textFieldStyle(.roundedBorder)
                        TextField("Port (e.g. 8080)", text: $appState.proxyConfig.port)
                            .textFieldStyle(.roundedBorder)
                        TextField("Username (optional)", text: $appState.proxyConfig.username)
                            .textFieldStyle(.roundedBorder)
                        SecureField("Password (optional)", text: $appState.proxyConfig.password)
                            .textFieldStyle(.roundedBorder)
                    }
                }

                // 4. VPN Protection
                settingsCard(title: "VPN Protection", icon: "lock.shield.fill") {
                    HStack {
                        Text("Current Status")
                            .font(.subheadline)
                        Spacer()
                        Text(vpnMonitor.isConnected ? "Connected" : "Not Detected")
                            .font(.subheadline.bold())
                            .foregroundStyle(vpnMonitor.isConnected ? FjordTheme.matchGreen : FjordTheme.amber)
                    }

                    Toggle("Block Streams Unless VPN Is Connected", isOn: $appState.vpnKillSwitchEnabled)
                        .font(.subheadline)

                    Text("Tip: In Apple Shortcuts → Automation, set \"When F Sport is Opened\" → \"Set VPN: Connect\" for automatic hands-free VPN.")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }

                // 5. Sports Hub Settings
                settingsCard(title: "Sports Hub", icon: "sportscourt.fill") {
                    Toggle("Hide Scores (Spoiler-Free)", isOn: $appState.hideScores)
                        .font(.subheadline)
                    Toggle("Prioritize 4K / 60FPS / FHD Feeds", isOn: $appState.qualityPriorityEnabled)
                        .font(.subheadline)

                    Picker("Live Score Auto-Refresh", selection: $appState.scoreRefreshInterval) {
                        ForEach(ScoreRefreshInterval.allCases) { s in
                            Text(s.label).tag(s)
                        }
                    }
                    .pickerStyle(.menu)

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
                        .foregroundStyle(FjordTheme.iceCyan)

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
                    }
                }

                // 6. Backup & Data
                settingsCard(title: "Backup & Data", icon: "externaldrive.fill") {
                    HStack(spacing: 10) {
                        Button {
                            exportDocument = BackupDocument(data: appState.exportBackupData())
                            isExportingBackup = true
                        } label: {
                            Label("Export Backup", systemImage: "square.and.arrow.up")
                                .font(.caption.bold())
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                                .background(FjordTheme.electricBlue, in: RoundedRectangle(cornerRadius: 12))
                                .foregroundStyle(.white)
                        }
                        .buttonStyle(.plain)

                        Button {
                            isImportingBackup = true
                        } label: {
                            Label("Restore Backup", systemImage: "square.and.arrow.down")
                                .font(.caption.bold())
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                                .background(FjordTheme.cardElevated, in: RoundedRectangle(cornerRadius: 12))
                                .foregroundStyle(FjordTheme.iceCyan)
                        }
                        .buttonStyle(.plain)
                    }

                    if let backupStatusMessage {
                        Text(backupStatusMessage)
                            .font(.caption2)
                            .foregroundStyle(FjordTheme.iceCyan)
                    }

                    Button {
                        appState.clearChannelCache()
                    } label: {
                        Label("Clear Local Channel Cache", systemImage: "trash")
                            .font(.caption.bold())
                            .foregroundStyle(FjordTheme.liveRed)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal)
            .padding(.top, 10)
            .padding(.bottom, 120)
        }
        .background(FjordTheme.backgroundGradient.ignoresSafeArea())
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
        .sheet(isPresented: $showRegionsSheet) {
            RegionsPickerSheet().environmentObject(appState)
        }
        .sheet(isPresented: $showLeaguesSheet) {
            LeaguesManagerSheet().environmentObject(appState)
        }
        .sheet(isPresented: $showHiddenCategoriesSheet) {
            HiddenCategoriesSheet().environmentObject(appState)
        }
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

    private func settingsCard<Content: View>(title: String, icon: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(title, systemImage: icon)
                .font(.subheadline.bold())
                .foregroundStyle(FjordTheme.iceCyan)
            content()
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .fjordCard()
    }
}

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
                                        .foregroundStyle(FjordTheme.electricBlue)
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
                                        .foregroundStyle(isFav ? FjordTheme.iceCyan : Color.secondary)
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
                        .foregroundStyle(FjordTheme.iceCyan)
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
