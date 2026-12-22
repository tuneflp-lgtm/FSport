import SwiftUI

enum FjordTab: String, CaseIterable, Identifiable {
    case home = "Home"
    case search = "Search"
    case library = "Library"
    case liveTV = "Live TV"
    case sports = "Sports"

    var id: String { rawValue }
    var icon: String {
        switch self {
        case .home: return "house.fill"
        case .search: return "magnifyingglass"
        case .library: return "square.stack.fill"
        case .liveTV: return "tv.fill"
        case .sports: return "sportscourt.fill"
        }
    }
}

struct ContentView: View {
    @EnvironmentObject var appState: AppState
    @ObservedObject private var playback = PlaybackController.shared
    @Environment(\.scenePhase) private var scenePhase
    @State private var selectedTab: FjordTab = .home

    private var shouldShowInAppPiP: Bool {
        guard appState.activeChannel != nil else { return false }
        guard !appState.isPlayerExpanded && !appState.isMultiViewPresented else { return false }
        return selectedTab != .liveTV || appState.isInAppPiP
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            Group {
                switch selectedTab {
                case .home:
                    HomeView()
                case .search:
                    SearchView()
                case .library:
                    LibraryView()
                case .liveTV:
                    LiveTVView()
                case .sports:
                    SportsHubView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            // Draggable In-App Floating PiP Video Window (Hidden automatically if System PiP is active)
            if shouldShowInAppPiP, let channel = appState.activeChannel {
                VStack {
                    Spacer()
                    HStack {
                        Spacer()
                        InAppPiPOverlayView(channel: channel)
                            .environmentObject(appState)
                    }
                    .padding(.trailing, 14)
                    .padding(.bottom, 86)
                }
                .transition(.scale(scale: 0.85).combined(with: .opacity))
            }

            // Nuvio Floating Smoked-Glass Capsule Tab Bar (Home -> Search -> Library -> Live TV -> Sports)
            if !appState.isPlayerExpanded {
                HStack(spacing: 4) {
                    ForEach(FjordTab.allCases) { tab in
                        let active = selectedTab == tab
                        Button {
                            HapticsManager.selection()
                            withAnimation(.spring(response: 0.25, dampingFraction: 0.82)) {
                                selectedTab = tab
                                if tab == .liveTV {
                                    appState.isInAppPiP = false
                                }
                            }
                        } label: {
                            VStack(spacing: 3) {
                                Image(systemName: tab.icon)
                                    .font(.system(size: 16, weight: .semibold))
                                Text(tab.rawValue)
                                    .font(.system(size: 10, weight: .semibold))
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(
                                active ? (appState.appTheme == .nuvioPure ? Color.white.opacity(0.16) : appState.appTheme.accentColor.opacity(0.24)) : Color.clear,
                                in: Capsule()
                            )
                            .foregroundStyle(active ? (appState.appTheme == .nuvioPure ? Color.white : appState.appTheme.secondaryAccent) : Color.white.opacity(0.58))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 6)
                .background(.ultraThinMaterial, in: Capsule())
                .background(Color(red: 0.08, green: 0.08, blue: 0.09).opacity(0.84), in: Capsule())
                .overlay(Capsule().stroke(Color.white.opacity(0.10), lineWidth: 1))
                .shadow(color: Color.black.opacity(0.65), radius: 14, y: 6)
                .padding(.horizontal, 14)
                .padding(.bottom, 6)
            }

            // Seamless Fullscreen Player Overlay (Reparents the exact same live AVPlayerLayer — ZERO cut/re-buffer!)
            if appState.isPlayerExpanded, let channel = appState.activeChannel {
                PlayerView(channel: channel)
                    .environmentObject(appState)
                    .transition(.opacity)
                    .zIndex(50)
            }

            // Top Floating Toast Pill Overlay
            if let toast = appState.toastMessage {
                VStack {
                    NuvioToastPill(message: toast, accent: appState.appTheme.accentColor)
                        .padding(.top, 12)
                    Spacer()
                }
                .transition(.move(edge: .top).combined(with: .opacity))
                .allowsHitTesting(false)
                .zIndex(100)
            }
        }
        .onChange(of: scenePhase) { _, newPhase in
            // Auto-dock System PiP back into our single in-app window when returning to F Sport!
            if newPhase == .active && playback.isSystemPiPActive {
                playback.stopSystemPiP()
            }
        }
        .sheet(isPresented: $appState.isSettingsPresented) {
            SettingsView()
                .environmentObject(appState)
        }
        .fullScreenCover(isPresented: $appState.isMultiViewPresented) {
            MultiViewPlayerView()
                .environmentObject(appState)
        }
    }
}
