import SwiftUI

enum SidebarTab: String, CaseIterable, Identifiable {
    case sports = "Sports Hub"
    case liveTV = "Live TV"
    case settings = "Settings"

    var id: String { rawValue }
    var icon: String {
        switch self {
        case .sports: return "sportscourt.fill"
        case .liveTV: return "tv.fill"
        case .settings: return "gearshape.fill"
        }
    }
}

struct ContentView: View {
    @EnvironmentObject var appState: AppState
    @State private var selectedTab: SidebarTab? = .sports

    var body: some View {
        ZStack(alignment: .bottom) {
            NavigationSplitView {
                List(SidebarTab.allCases, selection: $selectedTab) { tab in
                    Label(tab.rawValue, systemImage: tab.icon)
                        .tag(tab)
                }
                .navigationTitle("Fjord Sports")
            } detail: {
                switch selectedTab {
                case .sports:
                    SportsHubView()
                case .liveTV:
                    LiveTVView()
                case .settings:
                    SettingsView()
                case .none:
                    SportsHubView()
                }
            }

            // Floating mini-player bar when watching in background
            if let channel = appState.activeChannel, !appState.isPlayerExpanded {
                HStack {
                    Image(systemName: "play.tv.fill").foregroundStyle(.green)
                    VStack(alignment: .leading) {
                        Text(channel.name).font(.subheadline.bold())
                        Text(channel.group).font(.caption2).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button("Expand") { appState.isPlayerExpanded = true }
                        .buttonStyle(.borderedProminent)
                    Button {
                        appState.activeChannel = nil
                    } label: {
                        Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                }
                .padding()
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
                .padding()
            }
        }
        #if os(iOS) || os(tvOS)
        .fullScreenCover(isPresented: $appState.isPlayerExpanded) {
            if let channel = appState.activeChannel {
                PlayerView(channel: channel)
                    .environmentObject(appState)
            }
        }
        #else
        .sheet(isPresented: $appState.isPlayerExpanded) {
            if let channel = appState.activeChannel {
                PlayerView(channel: channel)
                    .environmentObject(appState)
                    .frame(minWidth: 960, minHeight: 540)
            }
        }
        #endif
    }
}
