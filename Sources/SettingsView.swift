import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var appState: AppState
    @State private var name = ""
    @State private var type: PlaylistSourceType = .xtream
    @State private var serverURL = ""
    @State private var username = ""
    @State private var password = ""
    @State private var newPinnedTeam = ""

    var body: some View {
        Form {
            Section("Add Playlist") {
                Picker("Format", selection: $type) {
                    ForEach(PlaylistSourceType.allCases) { item in
                        Text(item.rawValue).tag(item)
                    }
                }
                TextField("Playlist Name", text: $name)
                TextField(type == .xtream ? "Server URL (e.g. http://host:8080)" : "M3U URL", text: $serverURL)
                if type == .xtream {
                    TextField("Username", text: $username)
                    SecureField("Password", text: $password)
                }
                Button("Save & Load Channels") {
                    let config = PlaylistConfig(
                        name: name.isEmpty ? "My Playlist" : name,
                        type: type,
                        serverURL: serverURL,
                        username: username,
                        password: password
                    )
                    appState.playlists.append(config)
                    name = ""
                    serverURL = ""
                    username = ""
                    password = ""
                    Task { await appState.refreshAllPlaylists() }
                }
                .disabled(serverURL.trimmingCharacters(in: .whitespaces).isEmpty)
            }

            Section("Saved Playlists (\(appState.channels.count) channels loaded)") {
                ForEach(appState.playlists) { playlist in
                    HStack {
                        VStack(alignment: .leading) {
                            Text(playlist.name).font(.headline)
                            Text("\(playlist.type.rawValue) • \(playlist.serverURL)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                    }
                }
                .onDelete { indexSet in
                    appState.playlists.remove(atOffsets: indexSet)
                    Task { await appState.refreshAllPlaylists() }
                }

                if !appState.playlists.isEmpty {
                    Button {
                        Task { await appState.refreshAllPlaylists() }
                    } label: {
                        Label("Refresh All Playlists", systemImage: "arrow.clockwise")
                    }
                }
            }

            Section("Pinned Teams (Sorted to Top of Sports Hub)") {
                ForEach(Array(appState.pinnedTeams).sorted(), id: \.self) { team in
                    HStack {
                        Text(team)
                        Spacer()
                        Button(role: .destructive) {
                            appState.togglePinnedTeam(team)
                        } label: {
                            Image(systemName: "trash")
                        }
                        .buttonStyle(.plain)
                    }
                }
                HStack {
                    TextField("Add team name (e.g. Arsenal, Lakers)", text: $newPinnedTeam)
                    Button("Add") {
                        let trimmed = newPinnedTeam.trimmingCharacters(in: .whitespaces)
                        if !trimmed.isEmpty {
                            appState.togglePinnedTeam(trimmed)
                            newPinnedTeam = ""
                        }
                    }
                }
            }
        }
        .navigationTitle("Settings")
    }
}
