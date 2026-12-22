import SwiftUI

struct LiveTVView: View {
    @EnvironmentObject var appState: AppState
    @State private var selectedGroup = "All"
    @State private var searchText = ""

    var filteredChannels: [Channel] {
        appState.channels.filter { channel in
            let matchesGroup: Bool
            if selectedGroup == "All" {
                matchesGroup = true
            } else if selectedGroup == "Favorites" {
                matchesGroup = appState.favoriteChannelIDs.contains(channel.id)
            } else {
                matchesGroup = channel.group == selectedGroup
            }
            let matchesSearch = searchText.isEmpty ||
                channel.name.localizedCaseInsensitiveContains(searchText) ||
                channel.group.localizedCaseInsensitiveContains(searchText)
            return matchesGroup && matchesSearch
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            // Group filter bar
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(appState.channelGroups, id: \.self) { group in
                        let active = selectedGroup == group
                        Button {
                            selectedGroup = group
                        } label: {
                            Text(group)
                                .font(.caption.weight(.semibold))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(active ? Color.accentColor : Color.secondary.opacity(0.2), in: Capsule())
                                .foregroundStyle(active ? .white : .primary)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal)
                .padding(.vertical, 10)
            }

            if appState.channels.isEmpty {
                ContentUnavailableView(
                    "No Channels Loaded",
                    systemImage: "tv.slash",
                    description: Text("Add an M3U URL or Xtream Codes login in Settings to load your playlist.")
                )
            } else {
                List(filteredChannels) { channel in
                    HStack(spacing: 12) {
                        AsyncImage(url: channel.logoURL) { image in
                            image.resizable().scaledToFit()
                        } placeholder: {
                            Image(systemName: "tv").foregroundStyle(.secondary)
                        }
                        .frame(width: 40, height: 40)
                        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 8))

                        VStack(alignment: .leading, spacing: 2) {
                            Text(channel.name)
                                .font(.headline)
                            Text(channel.group)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }

                        Spacer()

                        Button {
                            appState.toggleFavorite(channel)
                        } label: {
                            Image(systemName: appState.favoriteChannelIDs.contains(channel.id) ? "star.fill" : "star")
                                .foregroundStyle(appState.favoriteChannelIDs.contains(channel.id) ? .yellow : .secondary)
                        }
                        .buttonStyle(.plain)
                    }
                    .contentShape(Rectangle())
                    .onTapGesture {
                        appState.play(channel)
                    }
                }
                .listStyle(.inset)
            }
        }
        .navigationTitle("Live TV")
        .searchable(text: $searchText, prompt: "Search channels...")
    }
}
