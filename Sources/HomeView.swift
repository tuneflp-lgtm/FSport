import SwiftUI

struct HomeView: View {
    @EnvironmentObject var appState: AppState
    @State private var selectedEvent: SportEvent?
    @State private var heroIndex: Int = 0

    private var featuredEvents: [SportEvent] {
        let source = appState.allFavoriteEvents.isEmpty ? appState.sportEvents : appState.allFavoriteEvents
        return Array(source.prefix(7))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                // Full-Bleed Nuvio-Style Featured Match Hero Carousel
                ZStack(alignment: .topTrailing) {
                    if appState.isLoadingMySports && featuredEvents.isEmpty {
                        RoundedRectangle(cornerRadius: 0)
                            .fill(FjordTheme.card)
                            .frame(height: 390)
                            .skeletonShimmer()
                    } else if featuredEvents.isEmpty {
                        emptyHeroBanner
                    } else {
                        VStack(spacing: 12) {
                            TabView(selection: $heroIndex) {
                                ForEach(Array(featuredEvents.enumerated()), id: \.element.id) { idx, event in
                                    FeaturedMatchHeroSlide(
                                        event: event,
                                        matchedChannels: appState.matchedChannels(for: event),
                                        hideScores: appState.hideScores,
                                        onPrimaryAction: {
                                            HapticsManager.light()
                                            if let firstFeed = appState.matchedChannels(for: event).first {
                                                appState.play(firstFeed, expand: true, forEvent: event)
                                            } else {
                                                selectedEvent = event
                                            }
                                        },
                                        onDetailsTap: {
                                            selectedEvent = event
                                        }
                                    )
                                    .tag(idx)
                                }
                            }
                            .tabViewStyle(.page(indexDisplayMode: .never))
                            .frame(height: 375)

                            // Nuvio-Style Custom Pagination Dots (active white pill + muted dots)
                            HStack(spacing: 7) {
                                ForEach(0..<featuredEvents.count, id: \.self) { idx in
                                    Capsule()
                                        .fill(idx == heroIndex ? Color.white : Color.white.opacity(0.32))
                                        .frame(width: idx == heroIndex ? 22 : 7, height: 6)
                                        .animation(.easeInOut(duration: 0.2), value: heroIndex)
                                }
                            }
                        }
                    }

                    // Floating Top-Right Nuvio Settings Avatar Button
                    NuvioSettingsButton {
                        appState.isSettingsPresented = true
                    }
                    .padding(.top, 12)
                    .padding(.trailing, 16)
                }

                // Continue Watching Shelf (Wide Dark Nuvio Cards)
                if !appState.recentChannels.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Continue Watching")
                            .font(.title3.bold())
                            .foregroundStyle(.white)
                            .padding(.horizontal)

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
                                ForEach(appState.recentChannels) { channel in
                                    ContinueWatchingCard(
                                        channel: channel,
                                        displayName: appState.displayName(for: channel),
                                        qualityBadges: appState.qualityBadges(for: channel),
                                        isActive: appState.activeChannel?.id == channel.id
                                    )
                                    .onTapGesture {
                                        HapticsManager.light()
                                        appState.play(channel)
                                    }
                                }
                            }
                            .padding(.horizontal)
                        }
                    }
                }

                // Saved / Pinned Channels Shelf
                VStack(alignment: .leading, spacing: 12) {
                    Text("Saved Channels")
                        .font(.title3.bold())
                        .foregroundStyle(.white)
                        .padding(.horizontal)

                    if appState.favoriteChannels.isEmpty {
                        Text("Bookmark channels in Live TV or Search to pin them here for 1-tap launch.")
                            .font(.subheadline)
                            .foregroundStyle(FjordTheme.mutedText)
                            .padding(16)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .fjordCard(cornerRadius: 16)
                            .padding(.horizontal)
                    } else {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
                                ForEach(appState.favoriteChannels) { channel in
                                    PinnedChannelTile(
                                        channel: channel,
                                        displayName: appState.displayName(for: channel),
                                        isActive: appState.activeChannel?.id == channel.id
                                    )
                                    .onTapGesture {
                                        HapticsManager.light()
                                        appState.play(channel)
                                    }
                                }
                            }
                            .padding(.horizontal)
                        }
                    }
                }
            }
            .padding(.bottom, 120)
        }
        .background(appState.appTheme.backgroundGradient.ignoresSafeArea())
        .sheet(item: $selectedEvent) { event in
            EventChannelsSheet(event: event)
                .environmentObject(appState)
        }
        .task {
            if appState.allFavoriteEvents.isEmpty {
                await appState.refreshMySportsAcrossLeagues()
            }
        }
    }

    private var emptyHeroBanner: some View {
        ZStack(alignment: .bottom) {
            LinearGradient(
                colors: [Color(red: 0.14, green: 0.14, blue: 0.18), Color.black],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(height: 310)

            VStack(spacing: 10) {
                Image(systemName: "sportscourt.fill")
                    .font(.system(size: 36))
                    .foregroundStyle(.white.opacity(0.85))
                Text("F SPORT")
                    .font(.system(size: 28, weight: .black))
                    .tracking(4)
                    .foregroundStyle(.white)
                Text("No featured fixtures today • Open Sports to browse upcoming matchdays")
                    .font(.caption)
                    .foregroundStyle(FjordTheme.mutedText)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
            }
            .padding(.bottom, 34)
        }
    }
}

struct FeaturedMatchHeroSlide: View {
    let event: SportEvent
    let matchedChannels: [Channel]
    let hideScores: Bool
    let onPrimaryAction: () -> Void
    let onDetailsTap: () -> Void

    private static let heroPalettes: [(Color, Color)] = [
        (Color(red: 0.14, green: 0.22, blue: 0.42), Color(red: 0.36, green: 0.10, blue: 0.14)),
        (Color(red: 0.28, green: 0.12, blue: 0.34), Color(red: 0.10, green: 0.18, blue: 0.28)),
        (Color(red: 0.34, green: 0.20, blue: 0.08), Color(red: 0.14, green: 0.12, blue: 0.22)),
        (Color(red: 0.08, green: 0.26, blue: 0.26), Color(red: 0.22, green: 0.12, blue: 0.16))
    ]

    private var gradientPair: (Color, Color) {
        let idx = abs((event.awayTeam + event.homeTeam).hashValue) % Self.heroPalettes.count
        let fallback = Self.heroPalettes[idx]
        let away = Color.clubColor(primaryHex: event.awayColorHex, alternateHex: event.awayAltColorHex, fallback: fallback.0)
        let home = Color.clubColor(primaryHex: event.homeColorHex, alternateHex: event.homeAltColorHex, fallback: fallback.1)
        return (away, home)
    }

    private var metaLine: String {
        let timeStr: String
        if event.isLive {
            timeStr = "LIVE • \(event.statusText)"
        } else if event.state == .post {
            timeStr = event.statusText
        } else {
            let df = DateFormatter()
            df.dateFormat = "EEE h:mm a"
            timeStr = df.string(from: event.startTime)
        }
        return "\(event.league.displayName)  •  \(timeStr)"
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            // Dual-team color backdrop fading cleanly into OLED black
            LinearGradient(
                colors: [gradientPair.0.opacity(0.9), gradientPair.1.opacity(0.65), Color.black],
                startPoint: .topLeading,
                endPoint: .bottom
            )

            VStack(spacing: 16) {
                Spacer()

                // Large Team Crests + Score / VS
                HStack(spacing: 24) {
                    VStack(spacing: 8) {
                        ZStack {
                            Circle()
                                .fill(Color.white.opacity(0.95))
                                .frame(width: 70, height: 70)
                            AsyncImage(url: event.awayLogo) { img in
                                img.resizable().scaledToFit().padding(10)
                            } placeholder: {
                                Image(systemName: "shield.fill").font(.title).foregroundStyle(.gray)
                            }
                            .frame(width: 64, height: 64)
                        }
                        Text(event.awayTeam)
                            .font(.subheadline.bold())
                            .foregroundStyle(.white)
                            .lineLimit(1)
                    }
                    .frame(width: 110)

                    VStack(spacing: 4) {
                        if event.state == .pre {
                            Text("VS")
                                .font(.title2.weight(.black))
                                .foregroundStyle(Color.white.opacity(0.7))
                        } else {
                            Text(hideScores ? "— : —" : "\(event.awayScore) - \(event.homeScore)")
                                .font(.system(size: 30, weight: .black).monospacedDigit())
                                .foregroundStyle(.white)
                        }
                        if event.isLive {
                            HStack(spacing: 4) {
                                Circle().fill(FjordTheme.liveRed).frame(width: 6, height: 6)
                                Text("LIVE")
                                    .font(.system(size: 10, weight: .heavy))
                                    .foregroundStyle(FjordTheme.liveRed)
                            }
                        }
                    }

                    VStack(spacing: 8) {
                        ZStack {
                            Circle()
                                .fill(Color.white.opacity(0.95))
                                .frame(width: 70, height: 70)
                            AsyncImage(url: event.homeLogo) { img in
                                img.resizable().scaledToFit().padding(10)
                            } placeholder: {
                                Image(systemName: "shield.fill").font(.title).foregroundStyle(.gray)
                            }
                            .frame(width: 64, height: 64)
                        }
                        Text(event.homeTeam)
                            .font(.subheadline.bold())
                            .foregroundStyle(.white)
                            .lineLimit(1)
                    }
                    .frame(width: 110)
                }

                // Metadata strip (matches Nuvio's "Movie • Action • 2h 29m • 2018" line)
                Text(metaLine)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color.white.opacity(0.85))
                    .lineLimit(1)

                // Crisp White Nuvio Pill CTA ("Watch Live" or "View Details")
                HStack(spacing: 10) {
                    Button(action: onPrimaryAction) {
                        HStack(spacing: 6) {
                            Image(systemName: matchedChannels.isEmpty ? "sportscourt.fill" : "play.fill")
                                .font(.caption.bold())
                            Text(matchedChannels.isEmpty ? "View Details" : "Watch Live")
                                .font(.subheadline.bold())
                        }
                        .foregroundStyle(.black)
                        .padding(.horizontal, 26)
                        .padding(.vertical, 12)
                        .background(Color.white, in: Capsule())
                    }
                    .buttonStyle(.plain)

                    if !matchedChannels.isEmpty {
                        Button(action: onDetailsTap) {
                            Text("Details")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 18)
                                .padding(.vertical, 12)
                                .background(Color.white.opacity(0.14), in: Capsule())
                                .overlay(Capsule().stroke(Color.white.opacity(0.22), lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.bottom, 16)
            }
            .padding(.horizontal)
        }
    }
}

struct ContinueWatchingCard: View {
    let channel: Channel
    let displayName: String
    let qualityBadges: [String]
    let isActive: Bool

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(FjordTheme.card)
                .frame(width: 215, height: 122)

            // Centered faint logo backdrop
            AsyncImage(url: channel.logoURL) { image in
                image.resizable().scaledToFit().padding(22)
            } placeholder: {
                Image(systemName: "tv.fill")
                    .font(.title)
                    .foregroundStyle(Color.white.opacity(0.2))
            }
            .frame(width: 215, height: 122)
            .opacity(0.85)

            LinearGradient(
                colors: [Color.clear, Color.black.opacity(0.88)],
                startPoint: .top,
                endPoint: .bottom
            )
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Spacer()
                    Text(qualityBadges.first ?? "LIVE")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(Color.black.opacity(0.65), in: Capsule())
                }
                Spacer()
                Text(displayName)
                    .font(.caption.bold())
                    .foregroundStyle(.white)
                    .lineLimit(1)
                Text(channel.group)
                    .font(.caption2)
                    .foregroundStyle(FjordTheme.mutedText)
                    .lineLimit(1)
            }
            .padding(10)
        }
        .frame(width: 215, height: 122)
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(isActive ? Color.white : FjordTheme.border, lineWidth: isActive ? 1.5 : 1)
        )
    }
}

struct PinnedChannelTile: View {
    let channel: Channel
    let displayName: String
    let isActive: Bool

    var body: some View {
        VStack(spacing: 8) {
            ZStack {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(FjordTheme.card)
                    .frame(width: 96, height: 96)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(isActive ? Color.white : FjordTheme.border, lineWidth: isActive ? 1.6 : 1)
                    )

                AsyncImage(url: channel.logoURL) { image in
                    image.resizable().scaledToFit().padding(14)
                } placeholder: {
                    Image(systemName: "tv.fill")
                        .font(.title2)
                        .foregroundStyle(Color.white.opacity(0.45))
                }
                .frame(width: 88, height: 88)
            }

            Text(displayName)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(.white)
                .lineLimit(2)
                .multilineTextAlignment(.center)
                .frame(width: 96)
        }
    }
}
