import SwiftUI

enum FjordTab: String, CaseIterable, Identifiable {
    case home = "Home"
    case liveTV = "Live TV"
    case sports = "Sports"
    case search = "Search"
    case myFjord = "My Fjord"

    var id: String { rawValue }
    var icon: String {
        switch self {
        case .home: return "house.fill"
        case .liveTV: return "tv.fill"
        case .sports: return "sportscourt.fill"
        case .search: return "magnifyingglass"
        case .myFjord: return "slider.horizontal.3"
        }
    }
}

struct ContentView: View {
    @EnvironmentObject var appState: AppState
    @State private var selectedTab: FjordTab = .sports

    var body: some View {
        ZStack(alignment: .bottom) {
            Group {
                switch selectedTab {
                case .home:
                    HomeView()
                case .liveTV:
                    LiveTVView()
                case .sports:
                    SportsHubView()
                case .search:
                    SearchView()
                case .myFjord:
                    SettingsView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            VStack(spacing: 10) {
                // Floating Mini-Player Bar (when playing outside Live TV)
                if let channel = appState.activeChannel, selectedTab != .liveTV, !appState.isPlayerExpanded {
                    HStack(spacing: 12) {
                        Image(systemName: "play.tv.fill")
                            .foregroundStyle(FjordTheme.iceCyan)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(channel.displayName(clean: appState.cleanChannelNames))
                                .font(.caption.bold())
                                .foregroundStyle(.white)
                                .lineLimit(1)
                            Text(channel.group)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                        Spacer()
                        Button("Watch") {
                            appState.isPlayerExpanded = true
                        }
                        .font(.caption.bold())
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(FjordTheme.electricBlue, in: Capsule())
                        .foregroundStyle(.white)

                        Button {
                            appState.activeChannel = nil
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundStyle(.secondary)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .stroke(FjordTheme.electricBlue.opacity(0.6), lineWidth: 1)
                    )
                    .padding(.horizontal, 16)
                }

                // Fjord Floating Smoked-Glass Capsule Tab Bar (Black & Blue)
                HStack(spacing: 4) {
                    ForEach(FjordTab.allCases) { tab in
                        let active = selectedTab == tab
                        Button {
                            withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) {
                                selectedTab = tab
                            }
                        } label: {
                            VStack(spacing: 3) {
                                Image(systemName: tab.icon)
                                    .font(.system(size: 16, weight: .semibold))
                                Text(tab.rawValue)
                                    .font(.system(size: 10, weight: .bold))
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(
                                active ? FjordTheme.electricBlue.opacity(0.26) : Color.clear,
                                in: Capsule()
                            )
                            .overlay(
                                Capsule().stroke(
                                    active ? FjordTheme.electricBlue.opacity(0.75) : Color.clear,
                                    lineWidth: 1
                                )
                            )
                            .foregroundStyle(active ? FjordTheme.iceCyan : Color.white.opacity(0.65))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 6)
                .background(.ultraThinMaterial, in: Capsule())
                .background(FjordTheme.card.opacity(0.75), in: Capsule())
                .overlay(Capsule().stroke(FjordTheme.border, lineWidth: 1))
                .shadow(color: .black.opacity(0.5), radius: 14, y: 6)
                .padding(.horizontal, 14)
                .padding(.bottom, 6)
            }
        }
        .fullScreenCover(isPresented: $appState.isPlayerExpanded) {
            if let channel = appState.activeChannel {
                PlayerView(channel: channel)
                    .environmentObject(appState)
            }
        }
        .fullScreenCover(isPresented: $appState.isMultiViewPresented) {
            MultiViewPlayerView()
                .environmentObject(appState)
        }
        .alert("VPN Kill-Switch Active", isPresented: $appState.vpnBlockedAlertVisible) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Stream playback is blocked until a VPN connection is detected. Connect your VPN or disable the kill-switch in My Fjord.")
        }
    }
}
