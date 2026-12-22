import SwiftUI

struct HomeView: View {
    @EnvironmentObject var appState: AppState
    @ObservedObject private var vpnMonitor = VPNMonitor.shared
    @State private var selectedEvent: SportEvent?

    private var liveOrUpcomingSports: [SportEvent] {
        Array(appState.sportEvents.prefix(8))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                FSportBrandHeader(vpnConnected: vpnMonitor.isConnected) {
                    appState.isMultiViewPresented = true
                }

                // Live Sports Now Shelf
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Label("Live & Featured Sports", systemImage: "sportscourt.fill")
                            .font(.headline.bold())
                            .foregroundStyle(.white)
                        Spacer()
                        Button {
                            Task { await appState.refreshSports() }
                        } label: {
                            Image(systemName: "arrow.clockwise")
                                .font(.caption.bold())
                                .foregroundStyle(FjordTheme.iceCyan)
                        }
                    }

                    if liveOrUpcomingSports.isEmpty {
                        HStack(spacing: 12) {
                            Image(systemName: "sportscourt")
                                .font(.title2)
                                .foregroundStyle(FjordTheme.electricBlue)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("No \(appState.selectedLeague.displayName) fixtures today")
                                    .font(.subheadline.bold())
                                    .foregroundStyle(.white)
                                Text("Open the Sports tab to browse leagues and upcoming days.")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                        }
                        .padding()
                        .fjordCard()
                    } else {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
                                ForEach(liveOrUpcomingSports) { event in
                                    CompactMatchCard(
                                        event: event,
                                        matchedChannels: ChannelMatcher.matchChannels(
                                            for: event,
                                            from: appState.filteredChannels,
                                            manualOverrideID: appState.manualChannelOverrides[event.id],
                                            preferredRegions: appState.selectedRegions,
                                            prioritizeQuality: appState.qualityPriorityEnabled
                                        ),
                                        hideScores: appState.hideScores,
                                        isPinned: appState.isEventPinned(event),
                                        hasAlert: appState.scheduledAlertEventIDs.contains(event.id),
                                        onToggleAlert: { Task { await appState.toggleKickoffAlert(for: event) } }
                                    )
                                    .frame(width: 285)
                                    .onTapGesture { selectedEvent = event }
                                }
                            }
                        }
                    }
                }

                // Pinned / Favorite Channels (Fjord Square Logo Tiles)
                VStack(alignment: .leading, spacing: 12) {
                    Text("Pinned Channels")
                        .font(.headline.bold())
                        .foregroundStyle(.white)

                    if appState.favoriteChannels.isEmpty {
                        Text("Star channels in Live TV to pin them here as quick-launch tiles.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .padding()
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .fjordCard()
                    } else {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
                                ForEach(appState.favoriteChannels) { channel in
                                    PinnedChannelTile(
                                        channel: channel,
                                        cleanNames: appState.cleanChannelNames,
                                        isActive: appState.activeChannel?.id == channel.id
                                    )
                                    .onTapGesture { appState.play(channel) }
                                }
                            }
                        }
                    }
                }

                // Recent Channels Shelf
                if !appState.recentChannels.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Recent Channels")
                            .font(.headline.bold())
                            .foregroundStyle(.white)

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
                                ForEach(appState.recentChannels) { channel in
                                    PinnedChannelTile(
                                        channel: channel,
                                        cleanNames: appState.cleanChannelNames,
                                        isActive: appState.activeChannel?.id == channel.id
                                    )
                                    .onTapGesture { appState.play(channel) }
                                }
                            }
                        }
                    }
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
            if appState.sportEvents.isEmpty {
                await appState.refreshSports()
            }
        }
    }
}

struct PinnedChannelTile: View {
    let channel: Channel
    let cleanNames: Bool
    let isActive: Bool

    var body: some View {
        VStack(spacing: 8) {
            ZStack {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(FjordTheme.card)
                    .frame(width: 96, height: 96)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(isActive ? FjordTheme.electricBlue : FjordTheme.border, lineWidth: isActive ? 2 : 1)
                    )

                AsyncImage(url: channel.logoURL) { image in
                    image.resizable().scaledToFit().padding(14)
                } placeholder: {
                    Image(systemName: "tv.fill")
                        .font(.title2)
                        .foregroundStyle(FjordTheme.electricBlue.opacity(0.7))
                }
                .frame(width: 88, height: 88)
            }

            Text(channel.displayName(clean: cleanNames))
                .font(.caption2.weight(.semibold))
                .foregroundStyle(.white)
                .lineLimit(2)
                .multilineTextAlignment(.center)
                .frame(width: 96)
        }
    }
}
