#!/usr/bin/env bash
set -e
mkdir -p Sources .github/workflows

cat << 'FS_EOF' > ".github/workflows/build-ipa.yml"
name: Build Unsigned IPA (iOS)

on:
  workflow_dispatch:
  push:
    branches:
      - main

permissions:
  contents: write

jobs:
  build-ios:
    name: Build iOS IPA
    runs-on: macos-latest
    steps:
      - name: Checkout repository
        uses: actions/checkout@v4

      - name: Prepare App Icon if uploaded to repo root
        run: |
          ICON_SRC=""
          for f in AppIcon.png AppIcon.jpg AppIcon.jpeg appicon.png appicon.jpg appicon.jpeg; do
            if [ -f "$f" ]; then
              ICON_SRC="$f"
              break
            fi
          done
          if [ -n "$ICON_SRC" ]; then
            echo "Found icon: $ICON_SRC — converting to 1024x1024 PNG"
            mkdir -p Resources/Assets.xcassets/AppIcon.appiconset
            sips -s format png -z 1024 1024 "$ICON_SRC" --out Resources/Assets.xcassets/AppIcon.appiconset/AppIcon.png
            cat << 'ICONJSON' > Resources/Assets.xcassets/AppIcon.appiconset/Contents.json
          {
            "images" : [
              {
                "filename" : "AppIcon.png",
                "idiom" : "universal",
                "platform" : "ios",
                "size" : "1024x1024"
              }
            ],
            "info" : {
              "author" : "xcode",
              "version" : 1
            }
          }
          ICONJSON
          fi

      - name: Install XcodeGen
        run: brew install xcodegen

      - name: Ensure CocoaPods is installed
        run: |
          if ! command -v pod &> /dev/null; then
            brew install cocoapods
          fi

      - name: Generate Xcode project
        run: xcodegen generate

      - name: Install MobileVLCKit via CocoaPods
        run: pod install --repo-update

      - name: Build unsigned iOS app
        run: |
          set -o pipefail
          xcodebuild \
            -workspace FjordSports.xcworkspace \
            -scheme FjordSports-iOS \
            -configuration Release \
            -sdk iphoneos \
            -destination 'generic/platform=iOS' \
            -derivedDataPath build/ios \
            CODE_SIGN_IDENTITY="" \
            CODE_SIGNING_REQUIRED=NO \
            CODE_SIGNING_ALLOWED=NO \
            build 2>&1 | tee xcodebuild.log || {
              echo "========== SWIFT / XCODE ERRORS =========="
              grep -E "error:|fatal error:|Undefined symbol" xcodebuild.log || true
              exit 65
            }

      - name: Package iOS IPA
        run: |
          mkdir -p output/ios/Payload
          cp -R build/ios/Build/Products/Release-iphoneos/FjordSports.app output/ios/Payload/
          cd output/ios
          zip -r ../../FjordSports-iOS-unsigned.ipa Payload

      - name: Upload iOS IPA artifact
        uses: actions/upload-artifact@v4
        with:
          name: FjordSports-iOS-unsigned
          path: FjordSports-iOS-unsigned.ipa
          retention-days: 30

  publish-release:
    name: Publish Raw IPA to GitHub Release
    needs: [build-ios]
    runs-on: ubuntu-latest
    steps:
      - name: Download built IPA
        uses: actions/download-artifact@v4
        with:
          path: release-files
          merge-multiple: true

      - name: Create GitHub Release with raw IPA
        env:
          GH_TOKEN: ${{ secrets.GITHUB_TOKEN }}
        run: |
          shopt -s nullglob
          files=(release-files/*.ipa)
          if [ ${#files[@]} -eq 0 ]; then
            echo "No IPA files found to release."
            exit 1
          fi
          gh release create "build-${{ github.run_number }}" "${files[@]}" \
            --repo "${{ github.repository }}" \
            --target "${{ github.sha }}" \
            --title "F Sport Build #${{ github.run_number }}" \
            --notes "Unsigned Level 2 (AVPlayer + MobileVLCKit) IPA build from commit ${{ github.sha }}." \
            --latest
FS_EOF

cat << 'FS_EOF' > "Sources/ContentView.swift"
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
FS_EOF

cat << 'FS_EOF' > "Sources/LiveTVView.swift"
import SwiftUI

struct LiveTVView: View {
    @EnvironmentObject var appState: AppState
    @ObservedObject private var vpnMonitor = VPNMonitor.shared

    @State private var selectedGroup: String = "All"
    @State private var showCategoryDrawer: Bool = false
    @State private var inlineEngine: PlayerEngine = .avplayer
    @State private var inlineReloadToken = UUID()
    @State private var inlineMuted = false

    private var filteredChannels: [Channel] {
        let source = appState.filteredChannels
        if selectedGroup == "All" {
            return source
        } else if selectedGroup == "Favorites" {
            return source.filter { appState.favoriteChannelIDs.contains($0.id) }
        } else {
            return source.filter { $0.group == selectedGroup }
        }
    }

    var body: some View {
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

                    Text("\(filteredChannels.count) ch")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)

                    Button {
                        appState.isMultiViewPresented = true
                    } label: {
                        Image(systemName: "rectangle.split.2x1.fill")
                            .foregroundStyle(FjordTheme.iceCyan)
                            .frame(width: 34, height: 34)
                            .background(FjordTheme.cardElevated, in: Circle())
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal)
                .padding(.vertical, 10)

                // Fjord Inline Pinned Video Player at the Top
                if let active = appState.activeChannel, !appState.isPlayerExpanded && !appState.isMultiViewPresented {
                    ZStack(alignment: .bottomLeading) {
                        DualEnginePlayerSurface(
                            channel: active,
                            engine: inlineEngine,
                            aspectMode: appState.defaultAspectMode,
                            isMuted: inlineMuted,
                            reloadToken: inlineReloadToken,
                            showsNativeControls: false
                        )
                        .frame(maxWidth: .infinity)
                        .aspectRatio(16.0 / 9.0, contentMode: .fit)
                        .background(Color.black)

                        HStack(spacing: 8) {
                            Text(active.displayName(clean: appState.cleanChannelNames))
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
                    }
                    .onChange(of: active.id) { _, _ in
                        inlineEngine = appState.resolvedEngine(for: active)
                        inlineReloadToken = UUID()
                    }
                }

                // Channel List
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
                            ForEach(filteredChannels) { channel in
                                let isPlaying = appState.activeChannel?.id == channel.id
                                ChannelRowCard(
                                    channel: channel,
                                    cleanName: appState.cleanChannelNames,
                                    isPlaying: isPlaying,
                                    isFavorite: appState.favoriteChannelIDs.contains(channel.id),
                                    onToggleFavorite: { appState.toggleFavorite(channel) }
                                )
                                .onTapGesture {
                                    // Tap tunes inline immediately; tap active channel expands fullscreen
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
                                        Label("Add to 2-Screen Multi-View", systemImage: "rectangle.split.2x1")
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
    }
}

struct ChannelRowCard: View {
    let channel: Channel
    let cleanName: Bool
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
                Text(channel.displayName(clean: cleanName))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)

                HStack(spacing: 6) {
                    Text(channel.group)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)

                    ForEach(channel.qualityBadges, id: \.self) { badge in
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
FS_EOF

cat << 'FS_EOF' > "Sources/PlayerView.swift"
import SwiftUI
import UIKit
import AVKit
import AVFoundation
#if canImport(MobileVLCKit)
import MobileVLCKit
#endif

// MARK: - Fullscreen Player

struct PlayerView: View {
    @EnvironmentObject var appState: AppState
    let channel: Channel

    @State private var activeEngine: PlayerEngine = .avplayer
    @State private var aspectMode: VideoAspectMode = .fit
    @State private var isMuted: Bool = false
    @State private var showControls: Bool = true
    @State private var reloadToken: UUID = UUID()
    @State private var audioTracks: [PlayerTrack] = []
    @State private var subtitleTracks: [PlayerTrack] = []
    @State private var selectedAudioTrackID: String?
    @State private var selectedSubtitleTrackID: String?
    @State private var showTracksSheet: Bool = false
    @State private var statusMessage: String?

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            DualEnginePlayerSurface(
                channel: channel,
                engine: activeEngine,
                aspectMode: aspectMode,
                isMuted: isMuted,
                reloadToken: reloadToken,
                selectedAudioTrackID: selectedAudioTrackID,
                selectedSubtitleTrackID: selectedSubtitleTrackID,
                showsNativeControls: activeEngine == .avplayer,
                onTracksLoaded: { audio, subs in
                    audioTracks = audio
                    subtitleTracks = subs
                },
                onStatusChange: { msg in
                    statusMessage = msg
                }
            )
            .ignoresSafeArea()
            .contentShape(Rectangle())
            .onTapGesture {
                withAnimation(.easeInOut(duration: 0.2)) {
                    showControls.toggle()
                }
            }

            if showControls {
                VStack {
                    // Top bar
                    HStack(spacing: 10) {
                        Button {
                            appState.isPlayerExpanded = false
                        } label: {
                            Image(systemName: "chevron.down")
                                .font(.headline.bold())
                                .foregroundStyle(.white)
                                .frame(width: 38, height: 38)
                                .background(.ultraThinMaterial, in: Circle())
                        }
                        .buttonStyle(.plain)

                        VStack(alignment: .leading, spacing: 2) {
                            Text(channel.displayName(clean: appState.cleanChannelNames))
                                .font(.headline)
                                .foregroundStyle(.white)
                                .lineLimit(1)
                            HStack(spacing: 6) {
                                Text(channel.group)
                                    .font(.caption2)
                                    .foregroundStyle(Color.white.opacity(0.75))
                                if let statusMessage {
                                    Text("• \(statusMessage)")
                                        .font(.caption2.bold())
                                        .foregroundStyle(FjordTheme.iceCyan)
                                }
                            }
                        }

                        Spacer()

                        // Engine Switcher (AVPlayer <-> VLCKit)
                        Button {
                            activeEngine = (activeEngine == .vlc) ? .avplayer : .vlc
                            reloadToken = UUID()
                        } label: {
                            Text(activeEngine == .vlc ? "VLC" : "AVP")
                                .font(.caption.bold())
                                .foregroundStyle(.white)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(FjordTheme.electricBlue.opacity(0.85), in: Capsule())
                        }
                        .buttonStyle(.plain)

                        // Aspect Ratio Cycle
                        Button {
                            let all = VideoAspectMode.allCases
                            if let idx = all.firstIndex(of: aspectMode) {
                                aspectMode = all[(idx + 1) % all.count]
                            }
                        } label: {
                            Text(aspectMode.rawValue)
                                .font(.caption.bold())
                                .foregroundStyle(.white)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(.ultraThinMaterial, in: Capsule())
                        }
                        .buttonStyle(.plain)

                        // Audio / Subtitles Picker
                        Button {
                            showTracksSheet = true
                        } label: {
                            Image(systemName: "captions.bubble.fill")
                                .font(.subheadline)
                                .foregroundStyle(.white)
                                .frame(width: 36, height: 36)
                                .background(.ultraThinMaterial, in: Circle())
                        }
                        .buttonStyle(.plain)

                        // Multi-View + External Player Menu
                        Menu {
                            Button {
                                reloadToken = UUID()
                            } label: {
                                Label("Reconnect Stream", systemImage: "arrow.clockwise")
                            }
                            Button {
                                appState.isPlayerExpanded = false
                                appState.isMultiViewPresented = true
                            } label: {
                                Label("Open in 2-Screen Multi-View", systemImage: "rectangle.split.2x1")
                            }
                            Divider()
                            ForEach(ExternalPlayerApp.allCases) { ext in
                                Button {
                                    ExternalPlayerLauncher.open(channel: channel, in: ext)
                                } label: {
                                    Label("Open in \(ext.rawValue)", systemImage: "arrow.up.right.square")
                                }
                            }
                        } label: {
                            Image(systemName: "ellipsis")
                                .font(.subheadline.bold())
                                .foregroundStyle(.white)
                                .frame(width: 36, height: 36)
                                .background(.ultraThinMaterial, in: Circle())
                        }
                    }
                    .padding()
                    .background(
                        LinearGradient(colors: [Color.black.opacity(0.75), Color.clear], startPoint: .top, endPoint: .bottom)
                    )

                    Spacer()
                }
            }
        }
        .gesture(
            DragGesture(minimumDistance: 40)
                .onEnded { value in
                    if value.translation.height > 80 {
                        appState.isPlayerExpanded = false
                    }
                }
        )
        .onAppear {
            activeEngine = appState.resolvedEngine(for: channel)
            aspectMode = appState.defaultAspectMode
        }
        .onChange(of: channel.id) { _, _ in
            activeEngine = appState.resolvedEngine(for: channel)
            selectedAudioTrackID = nil
            selectedSubtitleTrackID = nil
            reloadToken = UUID()
        }
        .sheet(isPresented: $showTracksSheet) {
            TrackSelectionSheet(
                audioTracks: audioTracks,
                subtitleTracks: subtitleTracks,
                selectedAudioID: $selectedAudioTrackID,
                selectedSubtitleID: $selectedSubtitleTrackID
            )
            .presentationDetents([.medium])
        }
    }
}

// MARK: - Reusable Inline / Multi-View Dual Engine Surface

struct DualEnginePlayerSurface: View {
    @EnvironmentObject var appState: AppState
    let channel: Channel
    let engine: PlayerEngine
    let aspectMode: VideoAspectMode
    let isMuted: Bool
    let reloadToken: UUID
    var selectedAudioTrackID: String? = nil
    var selectedSubtitleTrackID: String? = nil
    var showsNativeControls: Bool = false
    var onTracksLoaded: (([PlayerTrack], [PlayerTrack]) -> Void)? = nil
    var onStatusChange: ((String?) -> Void)? = nil

    var body: some View {
        Group {
            if engine == .vlc {
                #if canImport(MobileVLCKit)
                VLCPlayerRepresentable(
                    url: channel.streamURL,
                    userAgent: channel.userAgent ?? "",
                    bufferMilliseconds: appState.bufferPreset.vlcMilliseconds,
                    proxyURL: appState.proxyConfig.formattedURL,
                    autoReconnectSeconds: appState.autoReconnectSeconds,
                    isMuted: isMuted,
                    reloadToken: reloadToken,
                    selectedAudioTrackID: selectedAudioTrackID,
                    selectedSubtitleTrackID: selectedSubtitleTrackID,
                    onTracksLoaded: onTracksLoaded,
                    onStatusChange: onStatusChange
                )
                #else
                AVPlayerRepresentable(
                    url: channel.streamURL,
                    userAgent: channel.userAgent ?? "",
                    bufferSeconds: Double(appState.bufferPreset.rawValue),
                    minimizeStalling: appState.minimizeStalling,
                    bufferWhilePaused: appState.bufferWhilePaused,
                    autoReconnectSeconds: appState.autoReconnectSeconds,
                    aspectMode: aspectMode,
                    isMuted: isMuted,
                    showsPlaybackControls: showsNativeControls,
                    reloadToken: reloadToken,
                    selectedAudioTrackID: selectedAudioTrackID,
                    selectedSubtitleTrackID: selectedSubtitleTrackID,
                    onTracksLoaded: onTracksLoaded,
                    onStatusChange: onStatusChange
                )
                #endif
            } else {
                AVPlayerRepresentable(
                    url: channel.streamURL,
                    userAgent: channel.userAgent ?? "",
                    bufferSeconds: Double(appState.bufferPreset.rawValue),
                    minimizeStalling: appState.minimizeStalling,
                    bufferWhilePaused: appState.bufferWhilePaused,
                    autoReconnectSeconds: appState.autoReconnectSeconds,
                    aspectMode: aspectMode,
                    isMuted: isMuted,
                    showsPlaybackControls: showsNativeControls,
                    reloadToken: reloadToken,
                    selectedAudioTrackID: selectedAudioTrackID,
                    selectedSubtitleTrackID: selectedSubtitleTrackID,
                    onTracksLoaded: onTracksLoaded,
                    onStatusChange: onStatusChange
                )
            }
        }
        .modifier(AspectModeContainerModifier(aspectMode: aspectMode, applyAtSwiftUILayer: engine == .vlc))
    }
}

private struct AspectModeContainerModifier: ViewModifier {
    let aspectMode: VideoAspectMode
    let applyAtSwiftUILayer: Bool

    func body(content: Content) -> some View {
        if !applyAtSwiftUILayer {
            content
        } else {
            switch aspectMode {
            case .fit:
                content.aspectRatio(16.0 / 9.0, contentMode: .fit)
            case .fill:
                content.aspectRatio(16.0 / 9.0, contentMode: .fill).clipped()
            case .wide16x9:
                content.aspectRatio(16.0 / 9.0, contentMode: .fit)
            }
        }
    }
}

// MARK: - Native AVPlayerViewController Representable (PiP + Buffer + Auto-Reconnect + Tracks)

struct AVPlayerRepresentable: UIViewControllerRepresentable {
    let url: URL
    let userAgent: String
    let bufferSeconds: Double
    let minimizeStalling: Bool
    let bufferWhilePaused: Bool
    let autoReconnectSeconds: Int
    let aspectMode: VideoAspectMode
    let isMuted: Bool
    let showsPlaybackControls: Bool
    let reloadToken: UUID
    let selectedAudioTrackID: String?
    let selectedSubtitleTrackID: String?
    let onTracksLoaded: (([PlayerTrack], [PlayerTrack]) -> Void)?
    let onStatusChange: ((String?) -> Void)?

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIViewController(context: Context) -> AVPlayerViewController {
        let controller = AVPlayerViewController()
        controller.allowsPictureInPicturePlayback = true
        controller.canStartPictureInPictureAutomaticallyFromInline = true
        controller.showsPlaybackControls = showsPlaybackControls
        controller.view.backgroundColor = .black
        context.coordinator.controller = controller
        context.coordinator.loadStream(
            url: url,
            userAgent: userAgent,
            bufferSeconds: bufferSeconds,
            minimizeStalling: minimizeStalling,
            bufferWhilePaused: bufferWhilePaused,
            autoReconnectSeconds: autoReconnectSeconds,
            isMuted: isMuted,
            reloadToken: reloadToken,
            onTracksLoaded: onTracksLoaded,
            onStatusChange: onStatusChange
        )
        return controller
    }

    func updateUIViewController(_ uiViewController: AVPlayerViewController, context: Context) {
        uiViewController.showsPlaybackControls = showsPlaybackControls
        switch aspectMode {
        case .fit: uiViewController.videoGravity = .resizeAspect
        case .fill: uiViewController.videoGravity = .resizeAspectFill
        case .wide16x9: uiViewController.videoGravity = .resize
        }
        context.coordinator.player?.isMuted = isMuted
        context.coordinator.applySelectedTracks(audioID: selectedAudioTrackID, subtitleID: selectedSubtitleTrackID)

        if context.coordinator.currentURL != url || context.coordinator.currentReloadToken != reloadToken {
            context.coordinator.loadStream(
                url: url,
                userAgent: userAgent,
                bufferSeconds: bufferSeconds,
                minimizeStalling: minimizeStalling,
                bufferWhilePaused: bufferWhilePaused,
                autoReconnectSeconds: autoReconnectSeconds,
                isMuted: isMuted,
                reloadToken: reloadToken,
                onTracksLoaded: onTracksLoaded,
                onStatusChange: onStatusChange
            )
        }
    }

    static func dismantleUIViewController(_ uiViewController: AVPlayerViewController, coordinator: Coordinator) {
        coordinator.teardown()
    }

    final class Coordinator {
        weak var controller: AVPlayerViewController?
        var player: AVPlayer?
        var currentURL: URL?
        var currentReloadToken: UUID?
        private var stallTimer: Timer?
        private var stallElapsed: Int = 0
        private var audibleGroup: AVMediaSelectionGroup?
        private var legibleGroup: AVMediaSelectionGroup?
        private var lastAudioID: String?
        private var lastSubtitleID: String?

        func loadStream(
            url: URL,
            userAgent: String,
            bufferSeconds: Double,
            minimizeStalling: Bool,
            bufferWhilePaused: Bool,
            autoReconnectSeconds: Int,
            isMuted: Bool,
            reloadToken: UUID,
            onTracksLoaded: (([PlayerTrack], [PlayerTrack]) -> Void)?,
            onStatusChange: ((String?) -> Void)?
        ) {
            stallTimer?.invalidate()
            stallElapsed = 0
            currentURL = url
            currentReloadToken = reloadToken

            var options: [String: Any] = [:]
            if !userAgent.isEmpty {
                options["AVURLAssetHTTPHeaderFieldsKey"] = ["User-Agent": userAgent]
            }
            let asset = AVURLAsset(url: url, options: options)
            let item = AVPlayerItem(asset: asset)
            item.preferredForwardBufferDuration = bufferSeconds
            item.canUseNetworkResourcesForLiveStreamingWhilePaused = bufferWhilePaused

            let avPlayer = player ?? AVPlayer()
            avPlayer.automaticallyWaitsToMinimizeStalling = minimizeStalling
            avPlayer.isMuted = isMuted
            avPlayer.replaceCurrentItem(with: item)
            player = avPlayer
            controller?.player = avPlayer
            avPlayer.play()

            DispatchQueue.main.async { onStatusChange?("Buffering...") }

            Task { [weak self] in
                let audioGroup = try? await asset.loadMediaSelectionGroup(for: .audible)
                let subGroup = try? await asset.loadMediaSelectionGroup(for: .legible)
                await MainActor.run {
                    self?.audibleGroup = audioGroup
                    self?.legibleGroup = subGroup
                    let aTracks = (audioGroup?.options ?? []).enumerated().map { idx, opt in
                        PlayerTrack(id: "av-a-\(idx)", index: Int32(idx), name: opt.displayName)
                    }
                    let sTracks = (subGroup?.options ?? []).enumerated().map { idx, opt in
                        PlayerTrack(id: "av-s-\(idx)", index: Int32(idx), name: opt.displayName)
                    }
                    onTracksLoaded?(aTracks, sTracks)
                }
            }

            if autoReconnectSeconds > 0 {
                stallTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
                    guard let self, let av = self.player, let currentItem = av.currentItem else { return }
                    if currentItem.status == .failed {
                        self.stallElapsed += 2
                    } else if av.timeControlStatus == .waitingToPlayAtSpecifiedRate {
                        self.stallElapsed += 1
                    } else if av.timeControlStatus == .playing {
                        if self.stallElapsed > 0 {
                            self.stallElapsed = 0
                        }
                        DispatchQueue.main.async { onStatusChange?(nil) }
                        return
                    }

                    if self.stallElapsed >= autoReconnectSeconds {
                        self.stallElapsed = 0
                        DispatchQueue.main.async { onStatusChange?("Reconnecting...") }
                        let freshAsset = AVURLAsset(url: url, options: options)
                        let freshItem = AVPlayerItem(asset: freshAsset)
                        freshItem.preferredForwardBufferDuration = bufferSeconds
                        freshItem.canUseNetworkResourcesForLiveStreamingWhilePaused = bufferWhilePaused
                        av.replaceCurrentItem(with: freshItem)
                        av.play()
                    }
                }
            }
        }

        func applySelectedTracks(audioID: String?, subtitleID: String?) {
            guard let item = player?.currentItem else { return }
            if audioID != lastAudioID {
                lastAudioID = audioID
                if let group = audibleGroup, let audioID,
                   let idxStr = audioID.split(separator: "-").last,
                   let idx = Int(idxStr), idx < group.options.count {
                    item.select(group.options[idx], in: group)
                }
            }
            if subtitleID != lastSubtitleID {
                lastSubtitleID = subtitleID
                if let group = legibleGroup {
                    if let subtitleID,
                       let idxStr = subtitleID.split(separator: "-").last,
                       let idx = Int(idxStr), idx < group.options.count {
                        item.select(group.options[idx], in: group)
                    } else {
                        item.select(nil, in: group)
                    }
                }
            }
        }

        func teardown() {
            stallTimer?.invalidate()
            stallTimer = nil
            player?.pause()
            player?.replaceCurrentItem(with: nil)
        }
    }
}

// MARK: - Level 2 MobileVLCKit Representable

#if canImport(MobileVLCKit)
struct VLCPlayerRepresentable: UIViewRepresentable {
    let url: URL
    let userAgent: String
    let bufferMilliseconds: Int
    let proxyURL: String?
    let autoReconnectSeconds: Int
    let isMuted: Bool
    let reloadToken: UUID
    let selectedAudioTrackID: String?
    let selectedSubtitleTrackID: String?
    let onTracksLoaded: (([PlayerTrack], [PlayerTrack]) -> Void)?
    let onStatusChange: ((String?) -> Void)?

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> UIView {
        let view = UIView()
        view.backgroundColor = .black
        context.coordinator.attach(to: view)
        context.coordinator.loadStream(
            url: url,
            userAgent: userAgent,
            bufferMilliseconds: bufferMilliseconds,
            proxyURL: proxyURL,
            autoReconnectSeconds: autoReconnectSeconds,
            isMuted: isMuted,
            reloadToken: reloadToken,
            onTracksLoaded: onTracksLoaded,
            onStatusChange: onStatusChange
        )
        return view
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        context.coordinator.setMuted(isMuted)
        context.coordinator.applySelectedTracks(audioID: selectedAudioTrackID, subtitleID: selectedSubtitleTrackID)
        if context.coordinator.currentURL != url || context.coordinator.currentReloadToken != reloadToken {
            context.coordinator.loadStream(
                url: url,
                userAgent: userAgent,
                bufferMilliseconds: bufferMilliseconds,
                proxyURL: proxyURL,
                autoReconnectSeconds: autoReconnectSeconds,
                isMuted: isMuted,
                reloadToken: reloadToken,
                onTracksLoaded: onTracksLoaded,
                onStatusChange: onStatusChange
            )
        }
    }

    static func dismantleUIView(_ uiView: UIView, coordinator: Coordinator) {
        coordinator.teardown()
    }

    final class Coordinator {
        let vlcPlayer = VLCMediaPlayer()
        var currentURL: URL?
        var currentReloadToken: UUID?
        private var monitorTimer: Timer?
        private var stallElapsed: Int = 0
        private var tracksReported = false
        private var lastAudioID: String?
        private var lastSubtitleID: String?

        func attach(to view: UIView) {
            vlcPlayer.drawable = view
        }

        func setMuted(_ muted: Bool) {
            vlcPlayer.audio?.volume = muted ? 0 : 100
        }

        func loadStream(
            url: URL,
            userAgent: String,
            bufferMilliseconds: Int,
            proxyURL: String?,
            autoReconnectSeconds: Int,
            isMuted: Bool,
            reloadToken: UUID,
            onTracksLoaded: (([PlayerTrack], [PlayerTrack]) -> Void)?,
            onStatusChange: ((String?) -> Void)?
        ) {
            monitorTimer?.invalidate()
            stallElapsed = 0
            tracksReported = false
            currentURL = url
            currentReloadToken = reloadToken

            vlcPlayer.stop()
            let optionalMedia: VLCMedia? = VLCMedia(url: url)
            guard let media = optionalMedia else { return }
            media.addOption(":network-caching=\(bufferMilliseconds)")
            media.addOption(":live-caching=\(bufferMilliseconds)")
            media.addOption(":http-reconnect=true")
            media.addOption(":clock-jitter=0")
            if !userAgent.isEmpty {
                media.addOption(":http-user-agent=\(userAgent)")
            }
            if let proxyURL {
                media.addOption(":http-proxy=\(proxyURL)")
            }

            vlcPlayer.media = media
            vlcPlayer.play()
            setMuted(isMuted)

            DispatchQueue.main.async { onStatusChange?("VLC Buffering...") }

            monitorTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
                guard let self else { return }
                let state = self.vlcPlayer.state
                if state == .playing {
                    self.stallElapsed = 0
                    DispatchQueue.main.async { onStatusChange?(nil) }
                    if !self.tracksReported {
                        self.tracksReported = true
                        self.reportTracks(onTracksLoaded: onTracksLoaded)
                    }
                } else if state == .error || state == .ended || state == .buffering || state == .opening {
                    if autoReconnectSeconds > 0 {
                        self.stallElapsed += (state == .error || state == .ended) ? 2 : 1
                        if self.stallElapsed >= autoReconnectSeconds {
                            self.stallElapsed = 0
                            DispatchQueue.main.async { onStatusChange?("VLC Reconnecting...") }
                            self.vlcPlayer.stop()
                            self.vlcPlayer.play()
                        }
                    }
                }
            }
        }

        private func reportTracks(onTracksLoaded: (([PlayerTrack], [PlayerTrack]) -> Void)?) {
            let aNames = (vlcPlayer.audioTrackNames as? [String]) ?? []
            let aIndexes = (vlcPlayer.audioTrackIndexes as? [NSNumber])?.map { $0.int32Value } ?? []
            let audioTracks = zip(aIndexes, aNames).filter { $0.0 >= 0 }.map { idx, name in
                PlayerTrack(id: "vlc-a-\(idx)", index: idx, name: name)
            }

            let sNames = (vlcPlayer.videoSubTitlesNames as? [String]) ?? []
            let sIndexes = (vlcPlayer.videoSubTitlesIndexes as? [NSNumber])?.map { $0.int32Value } ?? []
            let subTracks = zip(sIndexes, sNames).filter { $0.0 >= 0 }.map { idx, name in
                PlayerTrack(id: "vlc-s-\(idx)", index: idx, name: name)
            }

            DispatchQueue.main.async {
                onTracksLoaded?(audioTracks, subTracks)
            }
        }

        func applySelectedTracks(audioID: String?, subtitleID: String?) {
            if audioID != lastAudioID {
                lastAudioID = audioID
                if let audioID, let raw = audioID.split(separator: "-").last, let idx = Int32(raw) {
                    vlcPlayer.currentAudioTrackIndex = idx
                }
            }
            if subtitleID != lastSubtitleID {
                lastSubtitleID = subtitleID
                if let subtitleID, let raw = subtitleID.split(separator: "-").last, let idx = Int32(raw) {
                    vlcPlayer.currentVideoSubTitleIndex = idx
                } else {
                    vlcPlayer.currentVideoSubTitleIndex = -1
                }
            }
        }

        func teardown() {
            monitorTimer?.invalidate()
            monitorTimer = nil
            vlcPlayer.stop()
        }
    }
}
#endif

// MARK: - Audio & Subtitle Track Sheet

struct TrackSelectionSheet: View {
    @Environment(\.dismiss) private var dismiss
    let audioTracks: [PlayerTrack]
    let subtitleTracks: [PlayerTrack]
    @Binding var selectedAudioID: String?
    @Binding var selectedSubtitleID: String?

    var body: some View {
        NavigationStack {
            List {
                Section("Audio Tracks") {
                    if audioTracks.isEmpty {
                        Text("Default stream audio active")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(audioTracks) { track in
                            Button {
                                selectedAudioID = track.id
                                dismiss()
                            } label: {
                                HStack {
                                    Text(track.name)
                                    Spacer()
                                    if selectedAudioID == track.id {
                                        Image(systemName: "checkmark").foregroundStyle(FjordTheme.electricBlue)
                                    }
                                }
                            }
                        }
                    }
                }

                Section("Subtitles / Captions") {
                    Button {
                        selectedSubtitleID = nil
                        dismiss()
                    } label: {
                        HStack {
                            Text("Off")
                            Spacer()
                            if selectedSubtitleID == nil {
                                Image(systemName: "checkmark").foregroundStyle(FjordTheme.electricBlue)
                            }
                        }
                    }
                    ForEach(subtitleTracks) { track in
                        Button {
                            selectedSubtitleID = track.id
                            dismiss()
                        } label: {
                            HStack {
                                Text(track.name)
                                Spacer()
                                if selectedSubtitleID == track.id {
                                    Image(systemName: "checkmark").foregroundStyle(FjordTheme.electricBlue)
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Audio & Subtitles")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

// MARK: - 2-Screen Multi-View Player

struct MultiViewPlayerView: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) private var dismiss
    @State private var focusedSlot: Int = 1
    @State private var pickerSlot: Int?
    @State private var searchText: String = ""
    @State private var reload1 = UUID()
    @State private var reload2 = UUID()

    var body: some View {
        GeometryReader { geo in
            let isLandscape = geo.size.width > geo.size.height

            ZStack {
                FjordTheme.canvas.ignoresSafeArea()

                VStack(spacing: 8) {
                    HStack {
                        Button {
                            appState.isMultiViewPresented = false
                            dismiss()
                        } label: {
                            Label("Close", systemImage: "xmark.circle.fill")
                                .font(.subheadline.bold())
                                .foregroundStyle(.white)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(FjordTheme.cardElevated, in: Capsule())
                        }
                        .buttonStyle(.plain)

                        Spacer()

                        Text("MULTI-VIEW (TAP SCREEN FOR AUDIO)")
                            .font(.caption2.bold())
                            .tracking(1.2)
                            .foregroundStyle(FjordTheme.iceCyan)

                        Spacer()

                        Button {
                            let temp = appState.activeChannel
                            appState.activeChannel = appState.secondaryChannel
                            appState.secondaryChannel = temp
                        } label: {
                            Image(systemName: "arrow.left.arrow.right")
                                .font(.subheadline.bold())
                                .foregroundStyle(.white)
                                .frame(width: 34, height: 34)
                                .background(FjordTheme.cardElevated, in: Circle())
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal)
                    .padding(.top, 8)

                    if isLandscape {
                        HStack(spacing: 8) {
                            slotView(slot: 1, channel: appState.activeChannel, reload: reload1)
                            slotView(slot: 2, channel: appState.secondaryChannel, reload: reload2)
                        }
                        .padding(.horizontal, 8)
                        .padding(.bottom, 8)
                    } else {
                        VStack(spacing: 8) {
                            slotView(slot: 1, channel: appState.activeChannel, reload: reload1)
                            slotView(slot: 2, channel: appState.secondaryChannel, reload: reload2)
                        }
                        .padding(.horizontal, 8)
                        .padding(.bottom, 8)
                    }
                }
            }
        }
        .sheet(isPresented: Binding(get: { pickerSlot != nil }, set: { if !$0 { pickerSlot = nil } })) {
            NavigationStack {
                List(Array(appState.filteredChannels.filter {
                    searchText.isEmpty ||
                    $0.name.localizedCaseInsensitiveContains(searchText) ||
                    $0.group.localizedCaseInsensitiveContains(searchText)
                }.prefix(80))) { channel in
                    Button {
                        if pickerSlot == 1 {
                            appState.activeChannel = channel
                            reload1 = UUID()
                        } else {
                            appState.secondaryChannel = channel
                            reload2 = UUID()
                        }
                        pickerSlot = nil
                    } label: {
                        VStack(alignment: .leading) {
                            Text(channel.displayName(clean: appState.cleanChannelNames))
                                .foregroundStyle(.white)
                            Text(channel.group)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .searchable(text: $searchText, prompt: "Search channels...")
                .navigationTitle("Pick Screen \(pickerSlot ?? 1) Channel")
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") { pickerSlot = nil }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func slotView(slot: Int, channel: Channel?, reload: UUID) -> some View {
        let isFocused = focusedSlot == slot
        ZStack(alignment: .topLeading) {
            Color.black

            if let channel {
                DualEnginePlayerSurface(
                    channel: channel,
                    engine: appState.resolvedEngine(for: channel),
                    aspectMode: appState.defaultAspectMode,
                    isMuted: !isFocused,
                    reloadToken: reload,
                    showsNativeControls: false
                )
            } else {
                VStack(spacing: 10) {
                    Image(systemName: "plus.tv")
                        .font(.largeTitle)
                        .foregroundStyle(FjordTheme.electricBlue)
                    Text("Tap to Pick Channel \(slot)")
                        .font(.subheadline.bold())
                        .foregroundStyle(.white)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(Rectangle())
                .onTapGesture { pickerSlot = slot }
            }

            HStack {
                HStack(spacing: 6) {
                    Image(systemName: isFocused ? "speaker.wave.2.fill" : "speaker.slash.fill")
                        .font(.caption2)
                        .foregroundStyle(isFocused ? FjordTheme.iceCyan : Color.secondary)
                    Text(channel?.displayName(clean: appState.cleanChannelNames) ?? "Screen \(slot)")
                        .font(.caption.bold())
                        .foregroundStyle(.white)
                        .lineLimit(1)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(.ultraThinMaterial, in: Capsule())

                Spacer()

                Button {
                    pickerSlot = slot
                } label: {
                    Text("Change")
                        .font(.caption2.bold())
                        .foregroundStyle(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(FjordTheme.electricBlue.opacity(0.85), in: Capsule())
                }
                .buttonStyle(.plain)
            }
            .padding(8)
        }
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(isFocused ? FjordTheme.electricBlue : FjordTheme.border, lineWidth: isFocused ? 2 : 1)
        )
        .onTapGesture {
            focusedSlot = slot
        }
    }
}
FS_EOF

cat << 'FS_EOF' > "Sources/SettingsView.swift"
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
FS_EOF

cat << 'FS_EOF' > "Sources/SportsHubView.swift"
import SwiftUI

struct SportsHubView: View {
    @EnvironmentObject var appState: AppState
    @ObservedObject private var vpnMonitor = VPNMonitor.shared

    @State private var subTab: SportsSubTab = .allEvents
    @State private var selectedCategory: SportCategory = .soccer
    @State private var selectedEvent: SportEvent?

    private var leaguesInCategory: [SportLeague] {
        appState.orderedLeagues(for: selectedCategory)
    }

    private var liveCount: Int {
        appState.sportEvents.filter { $0.isLive }.count
    }

    private var displayedEvents: [SportEvent] {
        if subTab == .mySports {
            let pinned = appState.sportEvents.filter { appState.isEventPinned($0) || $0.isLive }
            return pinned.isEmpty ? appState.sportEvents : pinned
        }
        return appState.sportEvents
    }

    private var leagueNetworks: [Channel] {
        ChannelMatcher.detectLeagueNetworks(
            from: appState.filteredChannels,
            prioritizeQuality: appState.qualityPriorityEnabled
        )
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                FSportBrandHeader(vpnConnected: vpnMonitor.isConnected) {
                    appState.isMultiViewPresented = true
                }

                // Header controls (Hide Scores + Refresh)
                HStack {
                    Text("Sports Hub")
                        .font(.title2.bold())
                        .foregroundStyle(.white)
                    Spacer()
                    Button {
                        appState.hideScores.toggle()
                    } label: {
                        Label(appState.hideScores ? "Scores Hidden" : "Hide Scores", systemImage: appState.hideScores ? "eye.slash.fill" : "eye.fill")
                            .font(.caption.bold())
                            .foregroundStyle(appState.hideScores ? FjordTheme.iceCyan : Color.white)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(FjordTheme.cardElevated, in: Capsule())
                    }
                    .buttonStyle(.plain)

                    Button {
                        Task {
                            await appState.refreshSports()
                            if subTab == .tables {
                                await appState.refreshStandings()
                            }
                        }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                            .font(.caption.bold())
                            .foregroundStyle(FjordTheme.iceCyan)
                            .frame(width: 32, height: 32)
                            .background(FjordTheme.cardElevated, in: Circle())
                    }
                    .buttonStyle(.plain)
                }

                // Nuvio-Style 4 Top Sports Views
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(SportsSubTab.allCases) { tab in
                            let active = subTab == tab
                            Button {
                                subTab = tab
                                if tab == .tables {
                                    Task { await appState.refreshStandings() }
                                }
                            } label: {
                                HStack(spacing: 5) {
                                    Text(tab.rawValue)
                                    if tab == .allEvents && liveCount > 0 {
                                        Text("\(liveCount)")
                                            .font(.caption2.bold())
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 1)
                                            .background(FjordTheme.liveRed, in: Capsule())
                                            .foregroundStyle(.white)
                                    }
                                }
                                .font(.caption.weight(.bold))
                                .padding(.horizontal, 13)
                                .padding(.vertical, 8)
                                .background(active ? FjordTheme.electricBlue : FjordTheme.card, in: Capsule())
                                .overlay(Capsule().stroke(active ? FjordTheme.iceCyan : FjordTheme.border, lineWidth: 1))
                                .foregroundStyle(.white)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                // Day Switcher Strip (Yesterday through +5 days)
                if subTab == .mySports || subTab == .allEvents {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(-1...5, id: \.self) { offset in
                                let active = appState.selectedDayOffset == offset
                                Button {
                                    Task { await appState.refreshSports(dayOffset: offset) }
                                } label: {
                                    Text(dayLabel(for: offset))
                                        .font(.caption.weight(.semibold))
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 6)
                                        .background(active ? FjordTheme.electricBlue.opacity(0.25) : FjordTheme.card, in: Capsule())
                                        .overlay(Capsule().stroke(active ? FjordTheme.electricBlue : FjordTheme.border, lineWidth: 1))
                                        .foregroundStyle(active ? FjordTheme.iceCyan : Color.secondary)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }

                // Sport Category & League Filter Pills (shown for Events & Tables)
                if subTab != .networks {
                    Picker("Category", selection: $selectedCategory) {
                        ForEach(SportCategory.allCases) { category in
                            Text(category.rawValue).tag(category)
                        }
                    }
                    .pickerStyle(.segmented)
                    .onChange(of: selectedCategory) { _, newCategory in
                        if let first = appState.orderedLeagues(for: newCategory).first {
                            Task {
                                await appState.refreshSports(for: first)
                                if subTab == .tables {
                                    await appState.refreshStandings(for: first)
                                }
                            }
                        }
                    }

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(leaguesInCategory) { league in
                                let active = appState.selectedLeague == league
                                Button {
                                    Task {
                                        await appState.refreshSports(for: league)
                                        if subTab == .tables {
                                            await appState.refreshStandings(for: league)
                                        }
                                    }
                                } label: {
                                    HStack(spacing: 4) {
                                        if appState.favoriteLeagues.contains(league) {
                                            Image(systemName: "star.fill")
                                                .font(.system(size: 9))
                                                .foregroundStyle(active ? Color.white : FjordTheme.iceCyan)
                                        }
                                        Text(league.displayName)
                                    }
                                    .font(.caption.weight(.semibold))
                                    .padding(.horizontal, 13)
                                    .padding(.vertical, 7)
                                    .background(active ? FjordTheme.electricBlue : FjordTheme.card, in: Capsule())
                                    .overlay(Capsule().stroke(active ? FjordTheme.iceCyan : FjordTheme.border, lineWidth: 1))
                                    .foregroundStyle(active ? Color.white : Color.primary)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }

                // Main Content Area
                switch subTab {
                case .mySports, .allEvents:
                    eventsSection
                case .tables:
                    standingsSection
                case .networks:
                    networksSection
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
            selectedCategory = appState.selectedLeague.category
            if appState.sportEvents.isEmpty {
                await appState.refreshSports()
            }
        }
        .task(id: appState.scoreRefreshInterval) {
            guard appState.scoreRefreshInterval != .manual else { return }
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: UInt64(appState.scoreRefreshInterval.rawValue) * 1_000_000_000)
                if !Task.isCancelled && (subTab == .allEvents || subTab == .mySports) {
                    await appState.refreshSports()
                }
            }
        }
    }

    @ViewBuilder
    private var eventsSection: some View {
        if appState.isLoadingSports {
            HStack {
                Spacer()
                ProgressView("Loading \(appState.selectedLeague.displayName)...")
                    .tint(FjordTheme.iceCyan)
                    .padding(.vertical, 40)
                Spacer()
            }
        } else if displayedEvents.isEmpty {
            ContentUnavailableView(
                "No \(appState.selectedLeague.displayName) Fixtures",
                systemImage: "sportscourt",
                description: Text("Switch days or pick another league above.")
            )
            .padding(.vertical, 40)
        } else {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 300), spacing: 12)], spacing: 12) {
                ForEach(displayedEvents) { event in
                    let matched = ChannelMatcher.matchChannels(
                        for: event,
                        from: appState.filteredChannels,
                        manualOverrideID: appState.manualChannelOverrides[event.id],
                        preferredRegions: appState.selectedRegions,
                        prioritizeQuality: appState.qualityPriorityEnabled
                    )
                    CompactMatchCard(
                        event: event,
                        matchedChannels: matched,
                        hideScores: appState.hideScores,
                        isPinned: appState.isEventPinned(event),
                        hasAlert: appState.scheduledAlertEventIDs.contains(event.id),
                        onToggleAlert: { Task { await appState.toggleKickoffAlert(for: event) } }
                    )
                    .onTapGesture { selectedEvent = event }
                }
            }
        }
    }

    @ViewBuilder
    private var standingsSection: some View {
        if appState.isLoadingStandings {
            HStack {
                Spacer()
                ProgressView("Loading \(appState.selectedLeague.displayName) Table...")
                    .tint(FjordTheme.iceCyan)
                    .padding(.vertical, 40)
                Spacer()
            }
        } else if appState.standingsGroups.isEmpty {
            ContentUnavailableView(
                "No Table Available",
                systemImage: "list.number",
                description: Text("Standings are not published for \(appState.selectedLeague.displayName) right now.")
            )
            .padding(.vertical, 40)
        } else {
            VStack(spacing: 16) {
                ForEach(appState.standingsGroups) { group in
                    VStack(alignment: .leading, spacing: 8) {
                        Text(group.name)
                            .font(.subheadline.bold())
                            .foregroundStyle(FjordTheme.iceCyan)

                        HStack {
                            Text("#").frame(width: 24, alignment: .leading)
                            Text("Team").frame(maxWidth: .infinity, alignment: .leading)
                            Text("P").frame(width: 26, alignment: .trailing)
                            Text("W").frame(width: 26, alignment: .trailing)
                            Text("L").frame(width: 26, alignment: .trailing)
                            Text("GD").frame(width: 34, alignment: .trailing)
                            Text("PTS").frame(width: 36, alignment: .trailing)
                        }
                        .font(.caption2.bold())
                        .foregroundStyle(.secondary)

                        Divider().overlay(FjordTheme.border)

                        ForEach(group.entries) { entry in
                            HStack(spacing: 4) {
                                Text("\(entry.rank)")
                                    .font(.caption.monospacedDigit().bold())
                                    .foregroundStyle(entry.rank <= 4 ? FjordTheme.iceCyan : Color.secondary)
                                    .frame(width: 24, alignment: .leading)

                                HStack(spacing: 6) {
                                    AsyncImage(url: entry.teamLogo) { img in
                                        img.resizable().scaledToFit()
                                    } placeholder: {
                                        Circle().fill(FjordTheme.cardElevated)
                                    }
                                    .frame(width: 18, height: 18)

                                    Text(entry.teamName)
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(.white)
                                        .lineLimit(1)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)

                                Text(entry.played).frame(width: 26, alignment: .trailing)
                                Text(entry.wins).frame(width: 26, alignment: .trailing)
                                Text(entry.losses).frame(width: 26, alignment: .trailing)
                                Text(entry.diff).frame(width: 34, alignment: .trailing)
                                Text(entry.pointsOrPct)
                                    .fontWeight(.bold)
                                    .foregroundStyle(.white)
                                    .frame(width: 36, alignment: .trailing)
                            }
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                            .padding(.vertical, 2)
                        }
                    }
                    .padding()
                    .fjordCard()
                }
            }
        }
    }

    @ViewBuilder
    private var networksSection: some View {
        if leagueNetworks.isEmpty {
            ContentUnavailableView(
                "No Sports Networks Detected",
                systemImage: "antenna.radiowaves.left.and.right",
                description: Text("Load your IPTV playlist in My Fjord to surface ESPN, Sky Sports, TNT Sports, NFL Network, NBA TV, and more.")
            )
            .padding(.vertical, 40)
        } else {
            LazyVStack(spacing: 8) {
                ForEach(leagueNetworks) { channel in
                    ChannelRowCard(
                        channel: channel,
                        cleanName: appState.cleanChannelNames,
                        isPlaying: appState.activeChannel?.id == channel.id,
                        isFavorite: appState.favoriteChannelIDs.contains(channel.id),
                        onToggleFavorite: { appState.toggleFavorite(channel) }
                    )
                    .onTapGesture { appState.play(channel) }
                }
            }
        }
    }

    private func dayLabel(for offset: Int) -> String {
        switch offset {
        case -1: return "Yesterday"
        case 0: return "Today"
        case 1: return "Tomorrow"
        default:
            let d = Calendar.current.date(byAdding: .day, value: offset, to: Date()) ?? Date()
            let df = DateFormatter()
            df.dateFormat = "EEE d"
            return df.string(from: d)
        }
    }
}

struct CompactMatchCard: View {
    let event: SportEvent
    let matchedChannels: [Channel]
    let hideScores: Bool
    let isPinned: Bool
    let hasAlert: Bool
    let onToggleAlert: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                if event.isLive {
                    HStack(spacing: 5) {
                        Circle().fill(FjordTheme.liveRed).frame(width: 7, height: 7)
                        Text("LIVE • \(event.statusText)")
                            .font(.caption2.bold())
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(FjordTheme.liveRed.opacity(0.18), in: Capsule())
                    .foregroundStyle(FjordTheme.liveRed)
                } else {
                    Text(event.statusText)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.secondary)
                }

                if isPinned {
                    Image(systemName: "pin.fill")
                        .font(.caption2)
                        .foregroundStyle(FjordTheme.iceCyan)
                }

                Spacer()

                if event.state == .pre {
                    Button(action: onToggleAlert) {
                        Image(systemName: hasAlert ? "bell.fill" : "bell")
                            .font(.caption)
                            .foregroundStyle(hasAlert ? FjordTheme.iceCyan : Color.secondary)
                    }
                    .buttonStyle(.plain)
                }

                HStack(spacing: 4) {
                    Circle()
                        .fill(matchedChannels.isEmpty ? Color.secondary : FjordTheme.matchGreen)
                        .frame(width: 6, height: 6)
                    Text("\(matchedChannels.count) feed\(matchedChannels.count == 1 ? "" : "s")")
                        .font(.caption2.bold())
                        .foregroundStyle(matchedChannels.isEmpty ? Color.secondary : FjordTheme.matchGreen)
                }
            }

            VStack(spacing: 7) {
                teamRow(name: event.awayTeam, logo: event.awayLogo, score: event.awayScore)
                teamRow(name: event.homeTeam, logo: event.homeLogo, score: event.homeScore)
            }

            // Bottom broadcast / matched channel pill
            HStack(spacing: 6) {
                Image(systemName: "tv.fill")
                    .font(.system(size: 10))
                    .foregroundStyle(FjordTheme.iceCyan)
                if let topChannel = matchedChannels.first {
                    Text(ChannelNameCleaner.cleanedName(topChannel.name))
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(FjordTheme.iceCyan)
                        .lineLimit(1)
                } else if !event.broadcastNetworks.isEmpty {
                    Text(event.broadcastNetworks.joined(separator: " • "))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                } else {
                    Text("Tap to assign channel")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(FjordTheme.cardElevated, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
        .padding(14)
        .fjordCard(highlighted: event.isLive, cornerRadius: 16)
    }

    private func teamRow(name: String, logo: URL?, score: String) -> some View {
        HStack(spacing: 10) {
            AsyncImage(url: logo) { image in
                image.resizable().scaledToFit()
            } placeholder: {
                Image(systemName: "shield.fill").foregroundStyle(.secondary)
            }
            .frame(width: 24, height: 24)

            Text(name)
                .font(.subheadline.weight(.bold))
                .foregroundStyle(.white)
                .lineLimit(1)

            Spacer()

            Text(hideScores ? "—" : score)
                .font(.title3.monospacedDigit().bold())
                .foregroundStyle(hideScores ? Color.secondary : Color.white)
        }
    }
}

struct EventChannelsSheet: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) private var dismiss
    let event: SportEvent
    @State private var searchText = ""

    var matchedChannels: [Channel] {
        ChannelMatcher.matchChannels(
            for: event,
            from: appState.filteredChannels,
            manualOverrideID: appState.manualChannelOverrides[event.id],
            preferredRegions: appState.selectedRegions,
            prioritizeQuality: appState.qualityPriorityEnabled
        )
    }

    var allFiltered: [Channel] {
        if searchText.isEmpty { return [] }
        return appState.filteredChannels.filter {
            $0.name.localizedCaseInsensitiveContains(searchText) ||
            $0.group.localizedCaseInsensitiveContains(searchText)
        }
    }

    var body: some View {
        NavigationStack {
            List {
                Section("Auto-Matched Channels") {
                    if matchedChannels.isEmpty {
                        Text("No automatic matches found. Search below to fix & pin a channel manually.")
                            .foregroundStyle(.secondary)
                            .font(.subheadline)
                    } else {
                        ForEach(matchedChannels) { channel in
                            Button {
                                appState.play(channel)
                                dismiss()
                            } label: {
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(channel.displayName(clean: appState.cleanChannelNames))
                                            .font(.headline)
                                            .foregroundStyle(.white)
                                        Text(channel.group)
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    Image(systemName: "play.circle.fill")
                                        .font(.title3)
                                        .foregroundStyle(FjordTheme.electricBlue)
                                }
                            }
                        }
                    }
                }

                Section("Fix Channel (Pin Override)") {
                    TextField("Search playlist...", text: $searchText)
                    ForEach(Array(allFiltered.prefix(25))) { channel in
                        Button {
                            appState.setManualOverride(eventID: event.id, channelID: channel.id)
                            appState.play(channel)
                            dismiss()
                        } label: {
                            HStack {
                                VStack(alignment: .leading) {
                                    Text(channel.displayName(clean: appState.cleanChannelNames))
                                    Text(channel.group).font(.caption).foregroundStyle(.secondary)
                                }
                                Spacer()
                                Image(systemName: "pin.fill").foregroundStyle(FjordTheme.iceCyan)
                            }
                        }
                    }
                }
            }
            .navigationTitle("\(event.awayTeam) vs \(event.homeTeam)")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
        }
    }
}
FS_EOF

cat << 'FS_EOF' > "Sources/Utilities.swift"
import Foundation
import SwiftUI
import CFNetwork
import UniformTypeIdentifiers
import UserNotifications
#if os(iOS)
import UIKit
#endif

// MARK: - VPN Detector (No special entitlements needed)

@MainActor
final class VPNMonitor: ObservableObject {
    static let shared = VPNMonitor()
    @Published private(set) var isConnected: Bool = false
    private var timer: Timer?

    private init() {
        refresh()
        timer = Timer.scheduledTimer(withTimeInterval: 4.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.refresh()
            }
        }
    }

    func refresh() {
        isConnected = Self.detectActiveVPN()
    }

    static func detectActiveVPN() -> Bool {
        guard let cfDict = CFNetworkCopySystemProxySettings()?.takeRetainedValue() as? [String: Any],
              let scopes = cfDict["__SCOPED__"] as? [String: Any] else {
            return false
        }
        let vpnPrefixes = ["tap", "tun", "ppp", "ipsec", "utun"]
        for key in scopes.keys {
            let lower = key.lowercased()
            if vpnPrefixes.contains(where: { lower.hasPrefix($0) }) {
                return true
            }
        }
        return false
    }
}

// MARK: - Channel Name Cleanup & Quality/Region Tagging

struct ChannelNameCleaner {
    static func cleanedName(_ raw: String) -> String {
        var text = raw
        // Strip leading country/region prefixes like "US | ", "UK: ", "[EN] ", "VIP - "
        let prefixPatterns = [
            #"^\s*[\[\(]?[A-Z]{2,4}[\]\)]?\s*[:|\-–—]\s*"#,
            #"^\s*(VIP|RAW|HEVC|UHD|FHD|HD|SD|4K|60FPS|BACKUP|LIVE)\s*[:|\-–—]\s*"#
        ]
        for pattern in prefixPatterns {
            if let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) {
                let range = NSRange(text.startIndex..., in: text)
                text = regex.stringByReplacingMatches(in: text, range: range, withTemplate: "")
            }
        }

        // Strip trailing bracketed/tagged quality words that we display as pills instead
        let noiseTokens = [
            #"\b(RAW|HEVC|H\.?265|H\.?264|VIP|MULTI-SUB|4K|UHD|FHD|HD|SD|60\s?FPS|50\s?FPS|1080P|720P)\b"#,
            #"[\|\[\]\(\)]"#
        ]
        for pattern in noiseTokens {
            if let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) {
                let range = NSRange(text.startIndex..., in: text)
                text = regex.stringByReplacingMatches(in: text, range: range, withTemplate: " ")
            }
        }

        let collapsed = text
            .replacingOccurrences(of: #"\s{2,}"#, with: " ", options: .regularExpression)
            .trimmingCharacters(in: CharacterSet.whitespacesAndNewlines.union(CharacterSet(charactersIn: "-:|•")))

        return collapsed.isEmpty ? raw : collapsed
    }

    static func qualityBadges(for raw: String) -> [String] {
        let upper = raw.uppercased()
        var badges: [String] = []
        if upper.contains("4K") || upper.contains("UHD") || upper.contains("2160") {
            badges.append("4K")
        } else if upper.contains("FHD") || upper.contains("1080") {
            badges.append("FHD")
        } else if upper.contains("RAW") || upper.contains("HEVC") {
            badges.append("RAW")
        } else if upper.contains(" HD") || upper.hasSuffix("HD") || upper.contains("720") {
            badges.append("HD")
        }
        if upper.contains("60FPS") || upper.contains("60 FPS") {
            badges.append("60FPS")
        } else if upper.contains("50FPS") || upper.contains("50 FPS") {
            badges.append("50FPS")
        }
        return badges
    }

    static func qualityScore(for raw: String) -> Int {
        let upper = raw.uppercased()
        var score = 0
        if upper.contains("4K") || upper.contains("UHD") || upper.contains("2160") { score += 20 }
        else if upper.contains("FHD") || upper.contains("1080") || upper.contains("RAW") { score += 14 }
        else if upper.contains("HD") || upper.contains("720") { score += 8 }
        if upper.contains("60FPS") || upper.contains("60 FPS") || upper.contains("50FPS") { score += 10 }
        if upper.contains("SD") || upper.contains("LOW") { score -= 8 }
        return score
    }

    static func detectedRegions(name: String, group: String) -> Set<RegionFilter> {
        let combined = " \(group.uppercased()) \(name.uppercased()) "
        var found: Set<RegionFilter> = []
        for region in RegionFilter.allCases {
            for tag in region.matchPatterns {
                if combined.contains(tag) {
                    found.insert(region)
                    break
                }
            }
        }
        return found
    }

    static func isSportsOrEventGroup(_ group: String, name: String) -> Bool {
        let lower = "\(group) \(name)".lowercased()
        let hints = [
            "sport", "ppv", "epl", "premier", "ucl", "uefa", "nwsl", "wsl", "mls",
            "nfl", "nba", "wnba", "nhl", "mlb", "ufc", "mma", "f1", "formula",
            "tennis", "golf", "pga", "soccer", "football", "boxing", "dazn", "espn",
            "sky sports", "tnt sports", "bein", "peacock", "paramount", "redzone"
        ]
        return hints.contains { lower.contains($0) }
    }
}

// MARK: - Local Kickoff Notifications (No paid APNs required)

final class NotificationManager {
    static let shared = NotificationManager()
    private init() {}

    func requestAuthorization() async -> Bool {
        do {
            return try await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])
        } catch {
            return false
        }
    }

    func scheduleKickoffAlert(for event: SportEvent) async -> Bool {
        let granted = await requestAuthorization()
        guard granted else { return false }

        let fireDate = event.startTime.addingTimeInterval(-600) // 10 minutes before kickoff
        let targetDate = fireDate > Date() ? fireDate : Date().addingTimeInterval(5)

        let content = UNMutableNotificationContent()
        content.title = "\(event.league.displayName) Kickoff Soon"
        content.body = "\(event.awayTeam) vs \(event.homeTeam) starts in 10 minutes."
        content.sound = .default

        let components = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute, .second], from: targetDate)
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        let request = UNNotificationRequest(identifier: "kickoff-\(event.id)", content: content, trigger: trigger)

        do {
            try await UNUserNotificationCenter.current().add(request)
            return true
        } catch {
            return false
        }
    }

    func cancelKickoffAlert(eventID: String) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["kickoff-\(eventID)"])
    }
}

// MARK: - External Player Handoff

enum ExternalPlayerLauncher {
    @MainActor
    static func open(channel: Channel, in player: ExternalPlayerApp) {
        #if os(iOS)
        let raw = channel.streamURL.absoluteString
        let encoded = raw.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? raw
        let urlString: String
        switch player {
        case .vlc:
            urlString = "vlc-x-callback://x-callback-url/stream?url=\(encoded)"
        case .outplayer:
            urlString = "outplayer://\(raw)"
        case .infuse:
            urlString = "infuse://x-callback-url/play?url=\(encoded)"
        }
        if let target = URL(string: urlString) {
            UIApplication.shared.open(target)
        }
        #endif
    }
}

// MARK: - JSON Backup FileDocument

struct BackupDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    var data: Data

    init(data: Data) {
        self.data = data
    }

    init(configuration: ReadConfiguration) throws {
        self.data = configuration.file.regularFileContents ?? Data()
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}
FS_EOF

git add .
git commit -m "Fix SwiftUI ShapeStyle ternary types and VLCMedia optional unwrap"
git push
echo "Compile fix pushed! Check the Actions tab on GitHub."
