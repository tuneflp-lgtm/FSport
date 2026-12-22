#!/usr/bin/env bash
set -e
mkdir -p Sources

cat << 'FS_EOF' > "project.yml"
name: FjordSports
options:
  bundleIdPrefix: com.fjordsports
  deploymentTarget:
    iOS: "17.0"
  createIntermediateGroups: true

packages:
  GoogleCast:
    url: https://github.com/googlecast/google-cast-ios-sdk
    from: 4.8.6

settings:
  base:
    PRODUCT_NAME: FjordSports
    SWIFT_VERSION: "5.9"
    CODE_SIGN_IDENTITY: ""
    CODE_SIGNING_REQUIRED: "NO"
    CODE_SIGNING_ALLOWED: "NO"
    DEVELOPMENT_TEAM: ""
    GENERATE_INFOPLIST_FILE: "NO"
    ENABLE_USER_SCRIPT_SANDBOXING: "NO"

targets:
  FjordSports-iOS:
    type: application
    platform: iOS
    sources:
      - path: Sources
      - path: Resources
    dependencies:
      - package: GoogleCast
        product: GoogleCastDynamic
    scheme: {}
    settings:
      base:
        PRODUCT_BUNDLE_IDENTIFIER: com.fjordsports.ios
        TARGETED_DEVICE_FAMILY: "1,2"
        SUPPORTS_MACCATALYST: "NO"
        ASSETCATALOG_COMPILER_APPICON_NAME: AppIcon
    info:
      path: Info-iOS.plist
      properties:
        CFBundleDisplayName: F Sport
        CFBundleShortVersionString: "8.0"
        CFBundleVersion: "8"
        LSRequiresIPhoneOS: true
        UILaunchScreen:
          UIColorName: ""
        UIBackgroundModes:
          - audio
        NSLocalNetworkUsageDescription: "F Sport uses your local Wi-Fi network to discover Chromecast devices and stream live video to your TV."
        NSBonjourServices:
          - _googlecast._tcp
          - _CC1AD845._googlecast._tcp
        LSApplicationQueriesSchemes:
          - vlc-x-callback
          - outplayer
          - infuse
        UISupportedInterfaceOrientations:
          - UIInterfaceOrientationPortrait
          - UIInterfaceOrientationLandscapeLeft
          - UIInterfaceOrientationLandscapeRight
        UISupportedInterfaceOrientations~ipad:
          - UIInterfaceOrientationPortrait
          - UIInterfaceOrientationPortraitUpsideDown
          - UIInterfaceOrientationLandscapeLeft
          - UIInterfaceOrientationLandscapeRight
        NSAppTransportSecurity:
          NSAllowsArbitraryLoads: true
FS_EOF

cat << 'FS_EOF' > "Sources/FjordTheme.swift"
import SwiftUI
import UIKit

// MARK: - Nuvio Exact Typography Scale (SF Pro Display / SF Pro Text — Zero Rounded Variants)

enum NuvioTypography {
    static let screenTitle = Font.system(size: 34, weight: .bold)
    static let sectionHeader = Font.system(size: 18, weight: .bold)
    static let barTitle = Font.system(size: 17, weight: .bold)
    static let barSubtitle = Font.system(size: 13, weight: .regular)
    static let pill = Font.system(size: 14, weight: .semibold)
    static let teamName = Font.system(size: 16, weight: .bold)
    static let cardHeader = Font.system(size: 12, weight: .bold)
    static let cardFooter = Font.system(size: 13, weight: .semibold)
    static let heroScore = Font.system(size: 32, weight: .bold)
    static let rowTitle = Font.system(size: 16, weight: .semibold)
    static let rowSubtitle = Font.system(size: 13, weight: .regular)
    static let playerTitle = Font.system(size: 20, weight: .heavy)
    static let tabLabel = Font.system(size: 10, weight: .semibold)
}

// MARK: - 6 Selectable App Themes

enum AppTheme: String, Codable, CaseIterable, Identifiable {
    case nuvioPure = "Nuvio Pure"
    case fSportBlue = "F Sport Blue"
    case midnightPurple = "Midnight Purple"
    case pitchEmerald = "Pitch Emerald"
    case crimsonMatchday = "Crimson Matchday"
    case amberGold = "Amber Gold"

    var id: String { rawValue }

    var subtitle: String {
        switch self {
        case .nuvioPure: return "OLED Black • Emerald toggles"
        case .fSportBlue: return "Deep Navy • Metallic Cyan"
        case .midnightPurple: return "OLED Black • Violet accents"
        case .pitchEmerald: return "OLED Black • Turf Green"
        case .crimsonMatchday: return "OLED Black • Matchday Red"
        case .amberGold: return "OLED Black • Broadcast Gold"
        }
    }

    /// High-contrast accent used for Toggles, active highlights, and tint — NEVER pure white
    var accentColor: Color {
        switch self {
        case .nuvioPure: return Color(red: 0.16, green: 0.80, blue: 0.44)      // Crisp Emerald Green
        case .fSportBlue: return Color(red: 0.10, green: 0.66, blue: 0.96)     // Metallic Cyan #18A8F0
        case .midnightPurple: return Color(red: 0.56, green: 0.36, blue: 0.98) // Violet #8B5CF6
        case .pitchEmerald: return Color(red: 0.06, green: 0.76, blue: 0.52)   // Turf Green #10B981
        case .crimsonMatchday: return Color(red: 0.94, green: 0.26, blue: 0.30)// Crimson #EF4444
        case .amberGold: return Color(red: 0.96, green: 0.66, blue: 0.14)      // Broadcast Gold #F59E0B
        }
    }

    var secondaryAccent: Color {
        switch self {
        case .nuvioPure: return Color(red: 0.22, green: 0.88, blue: 0.54)
        case .fSportBlue: return Color(red: 0.25, green: 0.82, blue: 1.0)
        case .midnightPurple: return Color(red: 0.72, green: 0.54, blue: 1.0)
        case .pitchEmerald: return Color(red: 0.24, green: 0.90, blue: 0.66)
        case .crimsonMatchday: return Color(red: 1.0, green: 0.44, blue: 0.46)
        case .amberGold: return Color(red: 1.0, green: 0.80, blue: 0.32)
        }
    }

    var canvasTopColor: Color {
        switch self {
        case .fSportBlue: return Color(red: 0.03, green: 0.055, blue: 0.095)
        case .midnightPurple: return Color(red: 0.055, green: 0.035, blue: 0.085)
        case .pitchEmerald: return Color(red: 0.025, green: 0.06, blue: 0.045)
        case .crimsonMatchday: return Color(red: 0.075, green: 0.025, blue: 0.03)
        case .amberGold: return Color(red: 0.065, green: 0.05, blue: 0.02)
        case .nuvioPure: return Color.black
        }
    }

    var backgroundGradient: LinearGradient {
        LinearGradient(
            colors: [canvasTopColor, Color.black, Color.black],
            startPoint: .top,
            endPoint: .bottom
        )
    }
}

enum CardGradientStyle: String, Codable, CaseIterable, Identifiable {
    case teamColors = "Team Colors"
    case subtle = "Subtle"
    case minimal = "Minimal"
    var id: String { rawValue }
}

// MARK: - Built-in Club Color Directory + Clash Protection for Vibrant Nuvio Dual-Club Gradients

struct ClubRGB {
    let r: Double
    let g: Double
    let b: Double

    var color: Color { Color(red: r, green: g, blue: b) }

    func distance(to other: ClubRGB) -> Double {
        let dr = r - other.r
        let dg = g - other.g
        let db = b - other.b
        return sqrt(dr * dr + dg * dg + db * db)
    }
}

enum ClubColorDirectory {
    /// Built-in primary & alternate hex colors for major soccer & global clubs where ESPN often leaves hex blank
    private static let knownClubs: [String: (primary: String, alt: String)] = [
        // Premier League
        "man city": ("6CABDD", "1C2C5B"),
        "manchester city": ("6CABDD", "1C2C5B"),
        "man united": ("DA291C", "1F1F23"),
        "manchester united": ("DA291C", "1F1F23"),
        "arsenal": ("EF0107", "063672"),
        "liverpool": ("C8102E", "00B2A9"),
        "chelsea": ("034694", "DBA111"),
        "tottenham": ("132257", "3F5E96"),
        "spurs": ("132257", "3F5E96"),
        "aston villa": ("670E36", "95BFE5"),
        "everton": ("003399", "2456B8"),
        "newcastle": ("241F20", "41B6E6"),
        "west ham": ("7A263A", "1BB1E7"),
        "brighton": ("0057B8", "FFCD00"),
        "wolves": ("FDB913", "231F20"),
        "crystal palace": ("1B458F", "C4122E"),
        "fulham": ("2D2D32", "CC0000"),
        "brentford": ("E30613", "FBB800"),
        "nottingham forest": ("DD0000", "2C3E50"),
        "bournemouth": ("DA291C", "231F20"),
        "leicester": ("003090", "FDBE11"),
        "leeds": ("1D428A", "FFCD00"),
        "sunderland": ("EB172B", "211E1F"),
        "ipswich": ("0044A9", "DE2C37"),
        "southampton": ("D71920", "130C0E"),
        // La Liga
        "barcelona": ("A50044", "004D98"),
        "real madrid": ("00529F", "FEBE10"),
        "atletico": ("CB3524", "272E61"),
        "atlético": ("CB3524", "272E61"),
        "sevilla": ("D41926", "2B2B30"),
        "real sociedad": ("0067B1", "1D3C6A"),
        "villarreal": ("FFE667", "005187"),
        "athletic": ("EE2523", "222226"),
        "betis": ("00954C", "145A32"),
        "valencia": ("EE3524", "F5A623"),
        "rayo": ("E53027", "1F2937"),
        "levante": ("005CA9", "B4053F"),
        // UCL / Europe
        "bayern": ("DC052D", "0066B2"),
        "dortmund": ("FDE100", "1D1D1F"),
        "leverkusen": ("E32221", "1F1F23"),
        "leipzig": ("DD0741", "001F47"),
        "psg": ("004170", "DA291C"),
        "paris": ("004170", "DA291C"),
        "inter": ("010E80", "1E64C8"),
        "milan": ("FB090B", "1C1C20"),
        "juventus": ("2C2C32", "D4AF37"),
        "napoli": ("12A0D7", "003C82"),
        "roma": ("8E1F2F", "F0BC42"),
        "lazio": ("87D8F7", "1F3A68"),
        "galatasaray": ("A90432", "FDB912"),
        "feyenoord": ("EE1C25", "1F1F24"),
        "bodo": ("F6C90E", "2A2A20"),
        "bodø": ("F6C90E", "2A2A20"),
        "benfica": ("E83030", "1E2430"),
        "porto": ("00428C", "246EB9"),
        "sporting": ("008057", "0F4C3A"),
        "ajax": ("D2122E", "222831"),
        "celtic": ("018749", "0F4C29"),
        "rangers": ("1B458F", "CC0000"),
        // MLS & NWSL
        "inter miami": ("F7B5CD", "231F20"),
        "lafc": ("C39E6D", "1C1C1E"),
        "la galaxy": ("00245D", "FFD200"),
        "washington spirit": ("C8102E", "041E42"),
        "gotham": ("A7F1F5", "181A1F"),
        "angel city": ("F29688", "202024"),
        "orlando pride": ("633492", "00A9E0"),
        "kansas city current": ("64CCC9", "BA0C2F")
    ]

    static func parseRGB(_ hex: String?) -> ClubRGB? {
        guard let raw = hex?.trimmingCharacters(in: CharacterSet.alphanumerics.inverted),
              raw.count == 6,
              let val = UInt64(raw, radix: 16) else { return nil }
        let r = Double((val >> 16) & 0xFF) / 255.0
        let g = Double((val >> 8) & 0xFF) / 255.0
        let b = Double(val & 0xFF) / 255.0
        let luminance = 0.2126 * r + 0.7152 * g + 0.0722 * b
        if luminance > 0.88 || luminance < 0.04 { return nil }
        return ClubRGB(r: r, g: g, b: b)
    }

    static func lookupBuiltIn(teamName: String) -> (primary: ClubRGB?, alt: ClubRGB?) {
        let lower = teamName.lowercased()
        for (key, pair) in knownClubs {
            if lower.contains(key) {
                return (parseRGB(pair.primary), parseRGB(pair.alt))
            }
        }
        return (nil, nil)
    }

    /// Returns a guaranteed distinct dual-club color pair (left team -> right team) with clash protection
    static func matchColors(for event: SportEvent, fallbackPair: (ClubRGB, ClubRGB)) -> (Color, Color) {
        let awayBuiltIn = lookupBuiltIn(teamName: event.awayTeam + " " + event.awayFullName)
        let homeBuiltIn = lookupBuiltIn(teamName: event.homeTeam + " " + event.homeFullName)

        let awayPrimary = parseRGB(event.awayColorHex) ?? awayBuiltIn.primary ?? parseRGB(event.awayAltColorHex) ?? awayBuiltIn.alt ?? fallbackPair.0
        let homePrimary = parseRGB(event.homeColorHex) ?? homeBuiltIn.primary ?? parseRGB(event.homeAltColorHex) ?? homeBuiltIn.alt ?? fallbackPair.1

        // Same-color clash protection: if both clubs share a similar primary hue, swap right side to its alternate color
        if awayPrimary.distance(to: homePrimary) < 0.26 {
            let homeAlt = parseRGB(event.homeAltColorHex) ?? homeBuiltIn.alt
            if let alt = homeAlt, awayPrimary.distance(to: alt) >= 0.24 {
                return (awayPrimary.color, alt.color)
            }
            let awayAlt = parseRGB(event.awayAltColorHex) ?? awayBuiltIn.alt
            if let alt = awayAlt, alt.distance(to: homePrimary) >= 0.24 {
                return (alt.color, homePrimary.color)
            }
            return (awayPrimary.color, fallbackPair.1.color)
        }
        return (awayPrimary.color, homePrimary.color)
    }

    static func singleTeamColor(teamName: String, hex: String? = nil, altHex: String? = nil) -> Color {
        let builtIn = lookupBuiltIn(teamName: teamName)
        if let rgb = parseRGB(hex) ?? builtIn.primary ?? parseRGB(altHex) ?? builtIn.alt {
            return rgb.color
        }
        return Color(red: 0.14, green: 0.24, blue: 0.42)
    }
}

// MARK: - Hex Color Extension

extension Color {
    init?(hex: String?) {
        guard let raw = hex?.trimmingCharacters(in: CharacterSet.alphanumerics.inverted),
              raw.count == 6,
              let value = UInt64(raw, radix: 16) else { return nil }
        let r = Double((value >> 16) & 0xFF) / 255.0
        let g = Double((value >> 8) & 0xFF) / 255.0
        let b = Double(value & 0xFF) / 255.0
        self.init(red: r, green: g, blue: b)
    }
}

// MARK: - Fast Cached Remote Logo Loader (Zero Flicker on Official League, Team & Network Logos)

final class RemoteImageCache {
    static let shared = RemoteImageCache()
    let cache = NSCache<NSString, UIImage>()
    private init() {
        cache.countLimit = 400
    }
}

struct CachedLogoImage<Placeholder: View>: View {
    let url: URL?
    let placeholder: () -> Placeholder

    @State private var loadedImage: UIImage?

    var body: some View {
        Group {
            if let loadedImage {
                Image(uiImage: loadedImage)
                    .resizable()
                    .scaledToFit()
            } else {
                placeholder()
            }
        }
        .task(id: url?.absoluteString) {
            guard let url else {
                loadedImage = nil
                return
            }
            let key = url.absoluteString as NSString
            if let cached = RemoteImageCache.shared.cache.object(forKey: key) {
                loadedImage = cached
                return
            }
            do {
                let (data, _) = try await URLSession.shared.data(from: url)
                if let img = UIImage(data: data) {
                    RemoteImageCache.shared.cache.setObject(img, forKey: key)
                    await MainActor.run {
                        self.loadedImage = img
                    }
                }
            } catch {
                // Keep placeholder silently on network error
            }
        }
    }
}

/// Official League Emblem View (uses ESPN official PNG with crisp dark-mode contrast tile & SF Symbol fallback)
struct OfficialLeagueLogoView: View {
    let league: SportLeague
    var size: CGFloat = 38
    var cornerRadius: CGFloat = 10

    private var tileColor: Color {
        switch league {
        case .premierLeague: return Color(red: 0.28, green: 0.08, blue: 0.44)
        case .championsLeague: return Color(red: 0.06, green: 0.16, blue: 0.48)
        case .laLiga: return Color(red: 0.88, green: 0.22, blue: 0.20)
        case .serieA: return Color(red: 0.06, green: 0.36, blue: 0.68)
        case .bundesliga: return Color(red: 0.72, green: 0.10, blue: 0.14)
        case .carabaoCup: return Color(red: 0.04, green: 0.44, blue: 0.24)
        case .nba, .wnba: return Color(red: 0.08, green: 0.24, blue: 0.56)
        case .nfl, .collegeFootball: return Color(red: 0.06, green: 0.18, blue: 0.42)
        case .nhl: return Color(red: 0.14, green: 0.14, blue: 0.17)
        case .mlb: return Color(red: 0.08, green: 0.18, blue: 0.38)
        default: return Color(red: 0.16, green: 0.16, blue: 0.19)
        }
    }

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .fill(tileColor)
                .frame(width: size, height: size)

            CachedLogoImage(url: league.officialLogoURL) {
                Image(systemName: league.sportSymbol)
                    .font(.system(size: size * 0.45, weight: .bold))
                    .foregroundStyle(.white)
            }
            .padding(size * 0.12)
            .frame(width: size, height: size)
        }
    }
}

enum FjordTheme {
    // Nuvio-matched OLED Black & Neutral Charcoal base tokens
    static let canvas = Color.black
    static let canvasDeep = Color(red: 0.04, green: 0.04, blue: 0.045)
    static let card = Color(red: 0.082, green: 0.082, blue: 0.09)
    static let cardElevated = Color(red: 0.125, green: 0.125, blue: 0.135)
    static let border = Color.white.opacity(0.09)
    static let borderStrong = Color.white.opacity(0.22)

    static let electricBlue = Color(red: 0.10, green: 0.66, blue: 0.96)
    static let iceCyan = Color.white
    static let deepBlue = Color(red: 0.16, green: 0.16, blue: 0.18)
    static let mutedText = Color(white: 0.62)

    static let liveRed = Color(red: 0.96, green: 0.24, blue: 0.28)
    static let matchGreen = Color(red: 0.18, green: 0.82, blue: 0.48)
    static let amber = Color(red: 0.96, green: 0.72, blue: 0.16)
    static let starGold = Color(red: 1.0, green: 0.80, blue: 0.18)

    static var backgroundGradient: LinearGradient {
        LinearGradient(colors: [canvas, canvas], startPoint: .top, endPoint: .bottom)
    }

    static var blueAccentGradient: LinearGradient {
        LinearGradient(colors: [Color.white, Color(white: 0.78)], startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}

struct FjordCardStyle: ViewModifier {
    var highlighted: Bool = false
    var highlightColor: Color = Color.white.opacity(0.45)
    var cornerRadius: CGFloat = 16

    func body(content: Content) -> some View {
        content
            .background(FjordTheme.card, in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(
                        highlighted ? highlightColor : FjordTheme.border,
                        lineWidth: highlighted ? 1.4 : 1
                    )
            )
    }
}

extension View {
    func fjordCard(highlighted: Bool = false, highlightColor: Color = Color.white.opacity(0.45), cornerRadius: CGFloat = 16) -> some View {
        modifier(FjordCardStyle(highlighted: highlighted, highlightColor: highlightColor, cornerRadius: cornerRadius))
    }

    func nuvioDisplayTitle() -> some View {
        self
            .font(NuvioTypography.screenTitle)
            .tracking(-0.6)
            .foregroundStyle(.white)
    }
}

// MARK: - Nuvio Top-Right Circular "My Settings" Button

struct NuvioSettingsButton: View {
    let action: () -> Void

    var body: some View {
        Button {
            HapticsManager.light()
            action()
        } label: {
            ZStack {
                Circle()
                    .fill(FjordTheme.cardElevated)
                    .frame(width: 38, height: 38)
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.white)
            }
            .overlay(
                Circle().stroke(Color.white.opacity(0.16), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel("My Settings")
    }
}

// MARK: - Skeleton Shimmer Loading Components

struct SkeletonShimmerModifier: ViewModifier {
    @State private var phase: CGFloat = 0.35

    func body(content: Content) -> some View {
        content
            .opacity(phase)
            .onAppear {
                withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) {
                    phase = 0.82
                }
            }
    }
}

extension View {
    func skeletonShimmer() -> some View {
        modifier(SkeletonShimmerModifier())
    }
}

struct SkeletonMatchCard: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                RoundedRectangle(cornerRadius: 6).fill(FjordTheme.cardElevated).frame(width: 54, height: 12)
                Spacer()
                RoundedRectangle(cornerRadius: 6).fill(FjordTheme.cardElevated).frame(width: 96, height: 12)
            }
            VStack(spacing: 10) {
                HStack(spacing: 10) {
                    Circle().fill(FjordTheme.cardElevated).frame(width: 26, height: 26)
                    RoundedRectangle(cornerRadius: 6).fill(FjordTheme.cardElevated).frame(width: 120, height: 14)
                    Spacer()
                }
                HStack(spacing: 10) {
                    Circle().fill(FjordTheme.cardElevated).frame(width: 26, height: 26)
                    RoundedRectangle(cornerRadius: 6).fill(FjordTheme.cardElevated).frame(width: 100, height: 14)
                    Spacer()
                }
            }
            HStack {
                RoundedRectangle(cornerRadius: 6).fill(FjordTheme.cardElevated).frame(width: 130, height: 12)
                Spacer()
                RoundedRectangle(cornerRadius: 10).fill(FjordTheme.cardElevated).frame(width: 34, height: 34)
            }
        }
        .padding(14)
        .background(FjordTheme.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(FjordTheme.border, lineWidth: 1))
        .skeletonShimmer()
    }
}

// MARK: - Floating Toast Pill

struct NuvioToastPill: View {
    let message: String
    var accent: Color = FjordTheme.matchGreen

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "checkmark.circle.fill")
                .font(.caption.bold())
                .foregroundStyle(accent)
            Text(message)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.white)
                .lineLimit(1)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(Color(red: 0.14, green: 0.14, blue: 0.16).opacity(0.96), in: Capsule())
        .overlay(Capsule().stroke(Color.white.opacity(0.18), lineWidth: 1))
        .shadow(color: Color.black.opacity(0.55), radius: 12, y: 4)
    }
}
FS_EOF

cat << 'FS_EOF' > "Sources/Models.swift"
import Foundation

// MARK: - Playlist & Channels

enum PlaylistSourceType: String, Codable, CaseIterable, Identifiable {
    case m3u = "M3U URL"
    case xtream = "Xtream Codes"
    var id: String { rawValue }
}

enum XtreamStreamFormat: String, Codable, CaseIterable, Identifiable {
    case hls = "m3u8"
    case mpegTS = "ts"
    var id: String { rawValue }
    var label: String {
        switch self {
        case .hls: return "HLS (.m3u8)"
        case .mpegTS: return "MPEG-TS (.ts)"
        }
    }
}

struct PlaylistConfig: Codable, Identifiable, Equatable {
    var id: UUID = UUID()
    var name: String
    var type: PlaylistSourceType
    var serverURL: String
    var username: String = ""
    var password: String = ""
    var epgURL: String = ""
    var isEnabled: Bool = true
    var userAgent: String = ""
    var xtreamFormat: XtreamStreamFormat = .hls

    enum CodingKeys: String, CodingKey {
        case id, name, type, serverURL, username, password, epgURL, isEnabled, userAgent, xtreamFormat
    }

    init(
        id: UUID = UUID(),
        name: String,
        type: PlaylistSourceType,
        serverURL: String,
        username: String = "",
        password: String = "",
        epgURL: String = "",
        isEnabled: Bool = true,
        userAgent: String = "",
        xtreamFormat: XtreamStreamFormat = .hls
    ) {
        self.id = id
        self.name = name
        self.type = type
        self.serverURL = serverURL
        self.username = username
        self.password = password
        self.epgURL = epgURL
        self.isEnabled = isEnabled
        self.userAgent = userAgent
        self.xtreamFormat = xtreamFormat
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        name = try c.decode(String.self, forKey: .name)
        type = try c.decode(PlaylistSourceType.self, forKey: .type)
        serverURL = try c.decode(String.self, forKey: .serverURL)
        username = try c.decodeIfPresent(String.self, forKey: .username) ?? ""
        password = try c.decodeIfPresent(String.self, forKey: .password) ?? ""
        epgURL = try c.decodeIfPresent(String.self, forKey: .epgURL) ?? ""
        isEnabled = try c.decodeIfPresent(Bool.self, forKey: .isEnabled) ?? true
        userAgent = try c.decodeIfPresent(String.self, forKey: .userAgent) ?? ""
        xtreamFormat = try c.decodeIfPresent(XtreamStreamFormat.self, forKey: .xtreamFormat) ?? .hls
    }
}

struct Channel: Identifiable, Hashable, Codable {
    let id: String
    let name: String
    let streamURL: URL
    let logoURL: URL?
    let group: String
    let epgID: String?
    var nowPlaying: String?
    var userAgent: String?
    var playlistID: String?

    init(
        id: String,
        name: String,
        streamURL: URL,
        logoURL: URL?,
        group: String,
        epgID: String?,
        nowPlaying: String?,
        userAgent: String? = nil,
        playlistID: String? = nil
    ) {
        self.id = id
        self.name = name
        self.streamURL = streamURL
        self.logoURL = logoURL
        self.group = group
        self.epgID = epgID
        self.nowPlaying = nowPlaying
        self.userAgent = userAgent
        self.playlistID = playlistID
    }

    func displayName(clean: Bool) -> String {
        clean ? ChannelNameCleaner.cleanedName(name) : name
    }

    var qualityBadges: [String] {
        ChannelNameCleaner.qualityBadges(for: name)
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }

    static func == (lhs: Channel, rhs: Channel) -> Bool {
        lhs.id == rhs.id
    }
}

struct EPGProgram: Identifiable, Codable {
    var id: String { "\(channelID)-\(start.timeIntervalSince1970)" }
    let channelID: String
    let title: String
    let description: String
    let start: Date
    let end: Date
}

// MARK: - Settings & Playback Models

enum PlayerEngine: String, Codable, CaseIterable, Identifiable {
    case auto = "Auto (Smart)"
    case avplayer = "AVPlayer (Native)"
    case vlc = "VLCKit (Level 2)"
    var id: String { rawValue }
}

enum BufferPreset: Int, Codable, CaseIterable, Identifiable {
    case auto = 0
    case fast = 3
    case balanced = 10
    case antiFreeze = 20
    case max = 30

    var id: Int { rawValue }
    var label: String {
        switch self {
        case .auto: return "Auto (0s)"
        case .fast: return "Fast Start (3s)"
        case .balanced: return "Balanced (10s)"
        case .antiFreeze: return "Anti-Freeze (20s)"
        case .max: return "Max (30s)"
        }
    }

    var vlcMilliseconds: Int {
        switch self {
        case .auto: return 1500
        case .fast: return 3000
        case .balanced: return 10000
        case .antiFreeze: return 20000
        case .max: return 30000
        }
    }
}

enum VideoAspectMode: String, Codable, CaseIterable, Identifiable {
    case fit = "Fit"
    case fill = "Fill"
    case wide16x9 = "16:9"
    var id: String { rawValue }
}

enum ExternalPlayerApp: String, Codable, CaseIterable, Identifiable {
    case vlc = "VLC"
    case outplayer = "Outplayer"
    case infuse = "Infuse"
    var id: String { rawValue }
}

enum PlaylistRefreshInterval: Int, Codable, CaseIterable, Identifiable {
    case manual = 0
    case hours6 = 6
    case hours12 = 12
    case hours24 = 24

    var id: Int { rawValue }
    var label: String {
        switch self {
        case .manual: return "Manual Only"
        case .hours6: return "Every 6 Hours"
        case .hours12: return "Every 12 Hours"
        case .hours24: return "Every 24 Hours"
        }
    }
}

enum ScoreRefreshInterval: Int, Codable, CaseIterable, Identifiable {
    case manual = 0
    case seconds30 = 30
    case seconds60 = 60

    var id: Int { rawValue }
    var label: String {
        switch self {
        case .manual: return "Manual"
        case .seconds30: return "Every 30s"
        case .seconds60: return "Every 60s"
        }
    }
}

enum SleepTimerOption: Int, Codable, CaseIterable, Identifiable {
    case off = 0
    case min30 = 30
    case min60 = 60
    case min90 = 90

    var id: Int { rawValue }
    var label: String {
        self == .off ? "Off" : "\(rawValue) min"
    }
}

enum CategorySortMode: String, Codable, CaseIterable, Identifiable {
    case pinnedFirst = "Pinned First"
    case alphabetical = "A–Z"
    case channelCount = "Most Channels"
    var id: String { rawValue }
}

struct ProxyConfig: Codable, Equatable {
    var isEnabled: Bool = false
    var host: String = ""
    var port: String = ""
    var username: String = ""
    var password: String = ""

    var formattedURL: String? {
        guard isEnabled, !host.trimmingCharacters(in: .whitespaces).isEmpty else { return nil }
        let cleanHost = host.trimmingCharacters(in: .whitespaces)
        let cleanPort = port.trimmingCharacters(in: .whitespaces)
        let auth: String
        if !username.isEmpty {
            auth = "\(username):\(password)@"
        } else {
            auth = ""
        }
        let portPart = cleanPort.isEmpty ? "" : ":\(cleanPort)"
        return "http://\(auth)\(cleanHost)\(portPart)"
    }
}

enum RegionFilter: String, Codable, CaseIterable, Identifiable, Hashable {
    case us = "United States"
    case uk = "United Kingdom"
    case ca = "Canada"
    case english = "International / English"
    case es = "Spain"
    case mx = "Mexico / LatAm"
    case fr = "France"
    case de = "Germany"
    case it = "Italy"
    case pt = "Portugal"
    case br = "Brazil"
    case nl = "Netherlands"
    case ar = "Arabic"
    case nordic = "Nordic (NO/SE/DK)"

    var id: String { rawValue }

    var flag: String {
        switch self {
        case .us: return "🇺🇸"
        case .uk: return "🇬🇧"
        case .ca: return "🇨🇦"
        case .english: return "🌐"
        case .es: return "🇪🇸"
        case .mx: return "🇲🇽"
        case .fr: return "🇫🇷"
        case .de: return "🇩🇪"
        case .it: return "🇮🇹"
        case .pt: return "🇵🇹"
        case .br: return "🇧🇷"
        case .nl: return "🇳🇱"
        case .ar: return "🇸🇦"
        case .nordic: return "🇳🇴"
        }
    }

    var matchPatterns: [String] {
        switch self {
        case .us: return [" US ", "US|", "US:", "USA", "UNITED STATES", "|US|", "[US]"]
        case .uk: return [" UK ", "UK|", "UK:", "UNITED KINGDOM", "GB|", "GB:", "[UK]"]
        case .ca: return [" CA ", "CA|", "CA:", "CANADA", "CAN|", "[CA]"]
        case .english: return [" EN ", "EN|", "EN:", "ENG|", "ENGLISH", "INTL", "WORLD"]
        case .es: return [" ES ", "ES|", "ES:", "SPAIN", "ESP", "SPANISH"]
        case .mx: return [" MX ", "MX|", "MX:", "MEXICO", "LATINO", "LATAM"]
        case .fr: return [" FR ", "FR|", "FR:", "FRANCE", "FRENCH"]
        case .de: return [" DE ", "DE|", "DE:", "GERMANY", "GER|", "DEUTSCH"]
        case .it: return [" IT ", "IT|", "IT:", "ITALY", "ITA|"]
        case .pt: return [" PT ", "PT|", "PT:", "PORTUGAL"]
        case .br: return [" BR ", "BR|", "BR:", "BRAZIL", "BRASIL"]
        case .nl: return [" NL ", "NL|", "NL:", "NETHERLANDS", "DUTCH"]
        case .ar: return [" AR ", "AR|", "AR:", "ARABIC", "BEIN AR", "MENA"]
        case .nordic: return [" NO|", " NO:", " SE|", " SE:", " DK|", " DK:", "NORDIC", "NORWAY", "SWEDEN", "DENMARK"]
        }
    }
}

struct PlayerTrack: Identifiable, Hashable {
    let id: String
    let index: Int32
    let name: String
}

struct AppBackupPayload: Codable {
    var version: Int = 7
    var exportedAt: Date = Date()
    var playlists: [PlaylistConfig]
    var favoriteChannelIDs: [String]
    var pinnedTeams: [String]
    var manualChannelOverrides: [String: String]
    var hideScores: Bool
    var selectedRegions: [RegionFilter]
    var keepUnlabeledAndSports: Bool
    var pinnedCategories: [String]
    var hiddenCategories: [String]
    var cleanChannelNames: Bool
    var bufferPreset: BufferPreset
    var minimizeStalling: Bool
    var bufferWhilePaused: Bool
    var autoReconnectSeconds: Int
    var defaultAspectMode: VideoAspectMode
    var keepScreenAwake: Bool
    var externalPlayer: ExternalPlayerApp
    var qualityPriorityEnabled: Bool
    var scoreRefreshInterval: ScoreRefreshInterval
    var playlistRefreshInterval: PlaylistRefreshInterval
    var defaultSportCategory: String
    var favoriteLeagues: [SportLeague]
    var hiddenLeagues: [SportLeague]
    var appTheme: AppTheme?
    var cardGradientStyle: CardGradientStyle?
    var useLocalCastRelay: Bool?
    var excludedTitles: [String]?
    var manualNetworkOverrides: [String: String]?
}

// MARK: - Sports Hub Models

enum SportCategory: String, CaseIterable, Identifiable, Codable {
    case soccer = "Soccer"
    case usSports = "US Sports"
    case combatAndOther = "Other Sports"
    var id: String { rawValue }
}

enum SportsSubTab: String, CaseIterable, Identifiable {
    case mySports = "My Sports"
    case allEvents = "All Events"
    case following = "Following"
    case networks = "Networks"
    var id: String { rawValue }
}

enum SportLeague: String, CaseIterable, Identifiable, Codable {
    // Soccer — Domestic Leagues
    case premierLeague = "eng.1"
    case laLiga = "esp.1"
    case serieA = "ita.1"
    case bundesliga = "ger.1"
    case ligue1 = "fra.1"
    case mls = "usa.1"
    case nwsl = "usa.nwsl"
    case wsl = "eng.w.1"
    case ligaMX = "mex.1"
    case eredivisie = "ned.1"
    case primeiraLiga = "por.1"
    case championship = "eng.2"

    // Soccer — Cups & International Tournaments
    case championsLeague = "uefa.champions"
    case europaLeague = "uefa.europa"
    case conferenceLeague = "uefa.europa.conf"
    case womensChampionsLeague = "uefa.wchampions"
    case faCup = "eng.fa"
    case carabaoCup = "eng.league_cup"
    case copaDelRey = "esp.copa_del_rey"
    case worldCup = "fifa.world"
    case womensWorldCup = "fifa.wwc"
    case euros = "uefa.euro"
    case copaAmerica = "conmebol.america"
    case concacafGoldCup = "concacaf.gold"
    case concacafChampionsCup = "concacaf.champions"
    case copaLibertadores = "conmebol.libertadores"

    // Major US Sports
    case nfl = "nfl"
    case collegeFootball = "college-football"
    case nba = "nba"
    case wnba = "wnba"
    case mensCollegeBasketball = "mens-college-basketball"
    case womensCollegeBasketball = "womens-college-basketball"
    case nhl = "nhl"
    case mlb = "mlb"

    // Motorsport, Combat & Global
    case f1 = "f1"
    case ufc = "ufc"
    case atp = "atp"
    case wta = "wta"
    case pga = "pga"

    var id: String { rawValue }

    var category: SportCategory {
        switch self {
        case .premierLeague, .laLiga, .serieA, .bundesliga, .ligue1, .mls, .nwsl, .wsl,
             .ligaMX, .eredivisie, .primeiraLiga, .championship,
             .championsLeague, .europaLeague, .conferenceLeague, .womensChampionsLeague,
             .faCup, .carabaoCup, .copaDelRey, .worldCup, .womensWorldCup,
             .euros, .copaAmerica, .concacafGoldCup, .concacafChampionsCup, .copaLibertadores:
            return .soccer
        case .nfl, .collegeFootball, .nba, .wnba, .mensCollegeBasketball,
             .womensCollegeBasketball, .nhl, .mlb:
            return .usSports
        case .f1, .ufc, .atp, .wta, .pga:
            return .combatAndOther
        }
    }

    var displayName: String {
        switch self {
        case .premierLeague: return "Premier League"
        case .laLiga: return "La Liga"
        case .serieA: return "Serie A"
        case .bundesliga: return "Bundesliga"
        case .ligue1: return "Ligue 1"
        case .mls: return "MLS"
        case .nwsl: return "NWSL"
        case .wsl: return "WSL"
        case .ligaMX: return "Liga MX"
        case .eredivisie: return "Eredivisie"
        case .primeiraLiga: return "Primeira Liga"
        case .championship: return "EFL Championship"
        case .championsLeague: return "UCL"
        case .europaLeague: return "Europa League"
        case .conferenceLeague: return "Conference League"
        case .womensChampionsLeague: return "UWCL"
        case .faCup: return "FA Cup"
        case .carabaoCup: return "Carabao Cup"
        case .copaDelRey: return "Copa del Rey"
        case .worldCup: return "World Cup"
        case .womensWorldCup: return "Women's World Cup"
        case .euros: return "UEFA Euro"
        case .copaAmerica: return "Copa América"
        case .concacafGoldCup: return "Gold Cup"
        case .concacafChampionsCup: return "CONCACAF Cup"
        case .copaLibertadores: return "Libertadores"
        case .nfl: return "NFL"
        case .collegeFootball: return "NCAAF"
        case .nba: return "NBA"
        case .wnba: return "WNBA"
        case .mensCollegeBasketball: return "NCAAB"
        case .womensCollegeBasketball: return "NCAAW"
        case .nhl: return "NHL"
        case .mlb: return "MLB"
        case .f1: return "Formula 1"
        case .ufc: return "UFC"
        case .atp: return "ATP Tennis"
        case .wta: return "WTA Tennis"
        case .pga: return "PGA Golf"
        }
    }

    var sportPath: String {
        switch self {
        case .premierLeague, .laLiga, .serieA, .bundesliga, .ligue1, .mls, .nwsl, .wsl,
             .ligaMX, .eredivisie, .primeiraLiga, .championship,
             .championsLeague, .europaLeague, .conferenceLeague, .womensChampionsLeague,
             .faCup, .carabaoCup, .copaDelRey, .worldCup, .womensWorldCup,
             .euros, .copaAmerica, .concacafGoldCup, .concacafChampionsCup, .copaLibertadores:
            return "soccer"
        case .nfl, .collegeFootball:
            return "football"
        case .nba, .wnba, .mensCollegeBasketball, .womensCollegeBasketball:
            return "basketball"
        case .nhl:
            return "hockey"
        case .mlb:
            return "baseball"
        case .f1:
            return "racing"
        case .ufc:
            return "mma"
        case .atp, .wta:
            return "tennis"
        case .pga:
            return "golf"
        }
    }

    var shortCode: String {
        switch self {
        case .premierLeague: return "EPL"
        case .laLiga: return "LALIGA"
        case .serieA: return "SERIE A"
        case .bundesliga: return "BUNDESLIGA"
        case .ligue1: return "LIGUE 1"
        case .mls: return "MLS"
        case .nwsl: return "NWSL"
        case .wsl: return "WSL"
        case .ligaMX: return "LIGA MX"
        case .eredivisie: return "EREDIVISIE"
        case .primeiraLiga: return "LIGA PT"
        case .championship: return "EFL"
        case .championsLeague: return "UCL"
        case .europaLeague: return "UEL"
        case .conferenceLeague: return "UECL"
        case .womensChampionsLeague: return "UWCL"
        case .faCup: return "FA CUP"
        case .carabaoCup: return "EFL CUP"
        case .copaDelRey: return "COPA"
        case .worldCup: return "WC"
        case .womensWorldCup: return "WWC"
        case .euros: return "EURO"
        case .copaAmerica: return "COPA"
        case .concacafGoldCup: return "GOLD CUP"
        case .concacafChampionsCup: return "CCC"
        case .copaLibertadores: return "LIBERTADORES"
        case .nfl: return "NFL"
        case .collegeFootball: return "NCAAF"
        case .nba: return "NBA"
        case .wnba: return "WNBA"
        case .mensCollegeBasketball: return "NCAAB"
        case .womensCollegeBasketball: return "NCAAW"
        case .nhl: return "NHL"
        case .mlb: return "MLB"
        case .f1: return "F1"
        case .ufc: return "UFC"
        case .atp: return "ATP"
        case .wta: return "WTA"
        case .pga: return "PGA"
        }
    }

    var sportSymbol: String {
        switch sportPath {
        case "soccer": return "soccerball"
        case "football": return "football.fill"
        case "basketball": return "basketball.fill"
        case "hockey": return "hockey.puck.fill"
        case "baseball": return "baseball.fill"
        case "racing": return "flag.checkered"
        case "mma": return "figure.boxing"
        case "tennis": return "tennisball.fill"
        case "golf": return "figure.golf"
        default: return "sportscourt.fill"
        }
    }

    var dedicatedChannelPhrases: [String] {
        switch self {
        case .premierLeague: return ["premier league", "sky sports premier", "sky sports pl", "epl", "peacock"]
        case .championship: return ["efl", "sky sports football", "championship"]
        case .faCup: return ["fa cup"]
        case .carabaoCup: return ["carabao", "efl cup"]
        case .nwsl: return ["nwsl", "nwsl+"]
        case .wsl: return ["wsl", "women super league"]
        case .laLiga: return ["laliga", "la liga", "laligatv", "espn deportes"]
        case .copaDelRey: return ["copa del rey"]
        case .serieA: return ["serie a"]
        case .bundesliga: return ["bundesliga"]
        case .ligue1: return ["ligue 1"]
        case .eredivisie: return ["eredivisie"]
        case .primeiraLiga: return ["primeira liga", "liga portugal"]
        case .mls: return ["mls", "mls season pass"]
        case .ligaMX: return ["liga mx", "tudn", "univision"]
        case .championsLeague: return ["champions league", "ucl", "uefa champions"]
        case .europaLeague: return ["europa league", "uel"]
        case .conferenceLeague: return ["conference league", "uecl"]
        case .womensChampionsLeague: return ["uwcl", "women champions"]
        case .worldCup: return ["world cup", "fifa"]
        case .womensWorldCup: return ["women world cup", "wwc"]
        case .euros: return ["uefa euro"]
        case .copaAmerica: return ["copa america"]
        case .concacafGoldCup: return ["gold cup"]
        case .concacafChampionsCup: return ["concacaf"]
        case .copaLibertadores: return ["libertadores"]
        case .nfl: return ["nfl network", "nfl redzone", "nfl sunday", "sky sports nfl", "nfl"]
        case .collegeFootball: return ["sec network", "big ten", "acc network", "espn u", "espnu", "ncaaf"]
        case .nba: return ["nba tv", "nbatv", "nba league pass", "nba pass", "sky sports nba", "nba"]
        case .wnba: return ["wnba", "wnba league pass"]
        case .mensCollegeBasketball: return ["ncaab", "march madness", "espn u", "espnu", "big ten", "sec network"]
        case .womensCollegeBasketball: return ["ncaaw", "sec network", "acc network"]
        case .nhl: return ["nhl network", "nhl center ice", "nhl"]
        case .mlb: return ["mlb network", "mlb extra innings", "mlb"]
        case .f1: return ["sky sports f1", "formula 1", "f1 tv", "f1tv"]
        case .ufc: return ["ufc", "ufc fight pass", "ufc ppv"]
        case .atp, .wta: return ["tennis channel", "sky sports tennis"]
        case .pga: return ["golf channel", "sky sports golf", "pga tour"]
        }
    }

    var broadcastKeywords: [String] {
        switch self {
        case .premierLeague, .championship, .faCup, .carabaoCup:
            return ["sky sports", "tnt sports", "usa", "nbc", "peacock", "bein", "dazn", "premier", "epl", "espn+"]
        case .nwsl:
            return ["nwsl", "ion", "prime", "cbs", "abc", "espn", "paramount", "nwsl+", "scripps"]
        case .wsl, .womensChampionsLeague, .womensWorldCup:
            return ["dazn", "sky sports", "bbc", "espn", "fox", "paramount", "cbs", "wsl"]
        case .laLiga, .copaDelRey:
            return ["espn", "espn+", "espn deportes", "dazn", "laliga", "premier sports", "bein"]
        case .serieA:
            return ["paramount", "cbs", "tnt sports", "dazn", "bein", "serie a"]
        case .bundesliga:
            return ["espn", "espn+", "sky", "dazn", "bundesliga", "sat.1"]
        case .ligue1, .eredivisie, .primeiraLiga:
            return ["bein", "espn", "espn+", "dazn", "ligue 1", "goltv"]
        case .mls:
            return ["apple", "mls", "fox", "fs1", "tsn", "rds"]
        case .ligaMX:
            return ["univision", "tudn", "telemundo", "vix", "fox deportes", "espn"]
        case .championsLeague, .europaLeague, .conferenceLeague:
            return ["tnt sports", "cbs", "paramount", "tudn", "univision", "bein", "dazn", "ucl", "uefa"]
        case .worldCup, .euros, .copaAmerica, .concacafGoldCup, .concacafChampionsCup, .copaLibertadores:
            return ["fox", "fs1", "telemundo", "univision", "tudn", "bein", "espn", "bbc", "itv", "tsn"]
        case .nfl, .collegeFootball:
            return ["nfl", "cbs", "fox", "nbc", "espn", "abc", "redzone", "prime", "sec", "big ten", "fs1"]
        case .nba, .wnba, .mensCollegeBasketball, .womensCollegeBasketball:
            return ["nba", "wnba", "espn", "tnt", "abc", "ion", "tbs", "tru", "cbssn", "fs1", "msg", "yes"]
        case .nhl:
            return ["nhl", "espn", "tnt", "tbs", "abc", "sportsnet", "tsn"]
        case .mlb:
            return ["mlb", "fox", "fs1", "espn", "tbs", "apple", "roku"]
        case .f1:
            return ["f1", "formula 1", "espn", "sky sports f1", "tsn"]
        case .ufc:
            return ["ufc", "espn", "ppv", "tnt sports", "fight pass"]
        case .atp, .wta:
            return ["tennis", "espn", "sky sports", "tnt sports", "tc"]
        case .pga:
            return ["golf", "pga", "cbs", "nbc", "espn"]
        }
    }
}

struct SportEvent: Identifiable, Hashable {
    let id: String
    let league: SportLeague
    let title: String
    let homeTeam: String
    let awayTeam: String
    let homeFullName: String
    let awayFullName: String
    let homeAbbrev: String
    let awayAbbrev: String
    let homeColorHex: String?
    let awayColorHex: String?
    let homeAltColorHex: String?
    let awayAltColorHex: String?
    let homeScore: String
    let awayScore: String
    let homeRecord: String
    let awayRecord: String
    let homeLogo: URL?
    let awayLogo: URL?
    let statusText: String
    let state: EventState
    let startTime: Date
    let broadcastNetworks: [String]

    enum EventState: String {
        case pre, `in`, post
    }

    var isLive: Bool { state == .in }
}

struct StandingEntry: Identifiable, Hashable {
    let id: String
    let rank: Int
    let teamName: String
    let teamLogo: URL?
    let played: String
    let wins: String
    let drawsOrTies: String
    let losses: String
    let diff: String
    let pointsOrPct: String
    let winPct: String
    let gamesBehind: String
}

struct StandingGroup: Identifiable, Hashable {
    let id: String
    let name: String
    let entries: [StandingEntry]
}


// MARK: - Match Center Models (Stats, Timeline & Lineups)

struct MatchStatRow: Identifiable, Hashable {
    let id: String
    let label: String
    let awayValue: String
    let homeValue: String
}

struct MatchKeyEvent: Identifiable, Hashable {
    let id: String
    let clock: String
    let title: String
    let detail: String
    let teamName: String
    let iconName: String
}

struct LineupPlayer: Identifiable, Hashable {
    let id: String
    let name: String
    let jersey: String
    let position: String
    let isStarter: Bool
}

struct TeamLineup: Identifiable, Hashable {
    let id: String
    let teamName: String
    let formation: String
    let players: [LineupPlayer]
}

struct MatchSummary: Hashable {
    let eventID: String
    let stats: [MatchStatRow]
    let keyEvents: [MatchKeyEvent]
    let lineups: [TeamLineup]
    let venue: String?
}

struct IndexedChannel {
    let channel: Channel
    let cleanName: String
    let qualityBadges: [String]
    let qualityScore: Int
    let regions: Set<RegionFilter>
    let isSportsOrEvent: Bool
    let haystackLower: String
    let tokens: Set<String>
}


// MARK: - Live Stream Technical Info Badges (FHD / FPS / Codec / Audio)

struct StreamTechInfo: Equatable {
    var resolution: String?
    var fps: String?
    var videoCodec: String?
    var audioChannels: String?
    var audioCodec: String?

    func badges(fallbackChannelName: String) -> [String] {
        var result: [String] = []
        if let res = resolution, !res.isEmpty {
            result.append(res)
        } else {
            let upper = fallbackChannelName.uppercased()
            if upper.contains("4K") || upper.contains("UHD") || upper.contains("2160") {
                result.append("4K")
            } else if upper.contains("FHD") || upper.contains("1080") {
                result.append("FHD")
            } else if upper.contains("HD") || upper.contains("720") {
                result.append("HD")
            }
        }
        if let fps = fps, !fps.isEmpty {
            result.append(fps)
        } else {
            let upper = fallbackChannelName.uppercased()
            if upper.contains("60FPS") || upper.contains("60 FPS") { result.append("60 FPS") }
            else if upper.contains("50FPS") || upper.contains("50 FPS") { result.append("50 FPS") }
        }
        if let vc = videoCodec, !vc.isEmpty { result.append(vc) }
        if let ac = audioChannels, !ac.isEmpty { result.append(ac) }
        if let aud = audioCodec, !aud.isEmpty { result.append(aud) }
        return result
    }
}


// MARK: - Nuvio Live TV Group Card, Library & Discover Models

struct CategorySummary: Identifiable, Hashable {
    var id: String { name }
    let name: String
    let count: Int
    let isPinned: Bool
    let previewLogoURLs: [URL]
}

enum LibrarySubTab: String, CaseIterable, Identifiable {
    case channels = "Channels"
    case teamsAndLeagues = "Teams & Leagues"
    case reminders = "Reminders"
    var id: String { rawValue }
}

enum DiscoverFilter: String, CaseIterable, Identifiable {
    case sports = "Sports"
    case uhd4k = "4K / UHD"
    case favorites = "Saved"
    case all = "All TV"
    var id: String { rawValue }
}


// MARK: - Tiered Event-to-Stream Match Metadata

enum MatchReason: String, Hashable {
    case pinned = "Pinned"
    case directMatchup = "Direct Match"
    case teamEvent = "Team Feed"
    case officialNetwork = "Official TV"
    case leagueBroadcaster = "League Feed"
}

struct MatchedChannel: Identifiable, Hashable {
    var id: String { channel.id }
    let channel: Channel
    let reason: MatchReason
    let score: Int
}

// MARK: - Multi-Category Search & Discover Dropdown Filters

enum DiscoverGenre: String, CaseIterable, Identifiable, Hashable {
    case all = "All Categories"
    case sports = "Sports"
    case movies = "Movies"
    case entertainment = "Entertainment"
    case news = "News"
    case kids = "Kids & Family"
    case documentary = "Documentary"
    case music = "Music"
    case twentyFourSeven = "24/7"

    var id: String { rawValue }

    var keywords: [String] {
        switch self {
        case .all: return []
        case .sports: return ["sport", "espn", "sky sport", "tnt sport", "bein", "dazn", "nfl", "nba", "nhl", "mlb", "epl", "ucl", "ppv", "ufc", "f1", "soccer", "football", "tennis", "golf", "nwsl", "fox sport", "cbs sport"]
        case .movies: return ["movie", "cinema", "film", "hbo", "showtime", "starz", "cinemax", "amc", "tcm", "box office", "sky cinema", "action", "thriller", "comedy"]
        case .entertainment: return ["entertainment", "drama", "comedy", "usa", "tbs", "tnt", "fx", "syfy", "bravo", "tlc", "mtv", "itv", "bbc", "abc", "nbc", "cbs", "fox", "cw"]
        case .news: return ["news", "cnn", "msnbc", "fox news", "bbc news", "sky news", "cnbc", "bloomberg", "al jazeera", "euronews", "weather"]
        case .kids: return ["kids", "disney", "nickelodeon", "nick", "cartoon", "boomerang", "pbs kids", "family", "junior", "cbeebies", "baby"]
        case .documentary: return ["doc", "discovery", "national geographic", "nat geo", "history", "animal planet", "science", "nature", "travel", "smithsonian"]
        case .music: return ["music", "mtv", "vh1", "vevo", "concert", "radio", "hits", "club"]
        case .twentyFourSeven: return ["24/7", "24x7", "marathon"]
        }
    }
}

enum DiscoverQualityFilter: String, CaseIterable, Identifiable, Hashable {
    case all = "All Quality"
    case uhd4k = "4K / UHD"
    case fhd60 = "FHD / 60FPS"
    case savedOnly = "Saved Only"
    var id: String { rawValue }
}


// MARK: - Official League Logo URLs (ESPN Official CDN — Fast Cached PNGs)

extension SportLeague {
    var officialLogoURL: URL? {
        let path: String
        switch self {
        case .premierLeague: path = "https://a.espncdn.com/i/leaguelogos/soccer/500/23.png"
        case .laLiga: path = "https://a.espncdn.com/i/leaguelogos/soccer/500/15.png"
        case .serieA: path = "https://a.espncdn.com/i/leaguelogos/soccer/500/12.png"
        case .bundesliga: path = "https://a.espncdn.com/i/leaguelogos/soccer/500/10.png"
        case .ligue1: path = "https://a.espncdn.com/i/leaguelogos/soccer/500/9.png"
        case .mls: path = "https://a.espncdn.com/i/leaguelogos/soccer/500/19.png"
        case .nwsl: path = "https://a.espncdn.com/i/leaguelogos/soccer/500/2323.png"
        case .wsl: path = "https://a.espncdn.com/i/leaguelogos/soccer/500/2315.png"
        case .ligaMX: path = "https://a.espncdn.com/i/leaguelogos/soccer/500/22.png"
        case .eredivisie: path = "https://a.espncdn.com/i/leaguelogos/soccer/500/11.png"
        case .primeiraLiga: path = "https://a.espncdn.com/i/leaguelogos/soccer/500/14.png"
        case .championship: path = "https://a.espncdn.com/i/leaguelogos/soccer/500/24.png"
        case .championsLeague: path = "https://a.espncdn.com/i/leaguelogos/soccer/500/2.png"
        case .europaLeague: path = "https://a.espncdn.com/i/leaguelogos/soccer/500/2310.png"
        case .conferenceLeague: path = "https://a.espncdn.com/i/leaguelogos/soccer/500/20296.png"
        case .womensChampionsLeague: path = "https://a.espncdn.com/i/leaguelogos/soccer/500/2313.png"
        case .faCup: path = "https://a.espncdn.com/i/leaguelogos/soccer/500/40.png"
        case .carabaoCup: path = "https://a.espncdn.com/i/leaguelogos/soccer/500/41.png"
        case .copaDelRey: path = "https://a.espncdn.com/i/leaguelogos/soccer/500/80.png"
        case .worldCup: path = "https://a.espncdn.com/i/leaguelogos/soccer/500/4.png"
        case .womensWorldCup: path = "https://a.espncdn.com/i/leaguelogos/soccer/500/2306.png"
        case .euros: path = "https://a.espncdn.com/i/leaguelogos/soccer/500/74.png"
        case .copaAmerica: path = "https://a.espncdn.com/i/leaguelogos/soccer/500/83.png"
        case .concacafGoldCup: path = "https://a.espncdn.com/i/leaguelogos/soccer/500/79.png"
        case .concacafChampionsCup: path = "https://a.espncdn.com/i/leaguelogos/soccer/500/42.png"
        case .copaLibertadores: path = "https://a.espncdn.com/i/leaguelogos/soccer/500/13.png"
        case .nfl: path = "https://a.espncdn.com/i/teamlogos/leagues/500/nfl.png"
        case .collegeFootball: path = "https://a.espncdn.com/i/teamlogos/ncaa/500/ncaa.png"
        case .nba: path = "https://a.espncdn.com/i/teamlogos/leagues/500/nba.png"
        case .wnba: path = "https://a.espncdn.com/i/teamlogos/leagues/500/wnba.png"
        case .mensCollegeBasketball: path = "https://a.espncdn.com/i/teamlogos/ncaa/500/ncaa.png"
        case .womensCollegeBasketball: path = "https://a.espncdn.com/i/teamlogos/ncaa/500/ncaa.png"
        case .nhl: path = "https://a.espncdn.com/i/teamlogos/leagues/500/nhl.png"
        case .mlb: path = "https://a.espncdn.com/i/teamlogos/leagues/500/mlb.png"
        case .f1: path = "https://a.espncdn.com/i/teamlogos/leagues/500/f1.png"
        case .ufc: path = "https://a.espncdn.com/i/teamlogos/leagues/500/ufc.png"
        case .atp: path = "https://a.espncdn.com/i/teamlogos/leagues/500/atp.png"
        case .wta: path = "https://a.espncdn.com/i/teamlogos/leagues/500/wta.png"
        case .pga: path = "https://a.espncdn.com/i/teamlogos/leagues/500/pga.png"
        }
        return URL(string: path)
    }

    var sportDisplayLabel: String {
        switch sportPath {
        case "soccer": return "Football"
        case "football": return "American Football"
        case "basketball": return "Basketball"
        case "hockey": return "Hockey"
        case "baseball": return "Baseball"
        case "racing": return "Motorsport"
        case "mma": return "Combat Sports"
        case "tennis": return "Tennis"
        case "golf": return "Golf"
        default: return "Sports"
        }
    }
}

// MARK: - Nuvio All Events Sport Icon Filter Pills

enum AllEventsSportFilter: String, CaseIterable, Identifiable {
    case all = "All"
    case football = "American Football"
    case basketball = "Basketball"
    case hockey = "Hockey"
    case soccer = "Soccer"
    case baseball = "Baseball"
    case other = "More Sports"

    var id: String { rawValue }

    var emoji: String? {
        switch self {
        case .all: return nil
        case .football: return "🏈"
        case .basketball: return "🏀"
        case .hockey: return "🏒"
        case .soccer: return "⚽"
        case .baseball: return "⚾"
        case .other: return "🏁"
        }
    }

    func matches(league: SportLeague) -> Bool {
        switch self {
        case .all: return true
        case .football: return league.sportPath == "football"
        case .basketball: return league.sportPath == "basketball"
        case .hockey: return league.sportPath == "hockey"
        case .soccer: return league.sportPath == "soccer"
        case .baseball: return league.sportPath == "baseball"
        case .other: return ["racing", "mma", "tennis", "golf"].contains(league.sportPath)
        }
    }
}

// MARK: - ESPN Team Picker Model (for "Pick your teams" in Following tab)

struct ESPNTeamInfo: Identifiable, Hashable {
    let id: String
    let name: String
    let shortName: String
    let league: SportLeague
    let logoURL: URL?
    let colorHex: String?
}

// MARK: - Nuvio Grouped Sports Networks Catalog (Football, Basketball, Baseball, Hockey, Soccer, etc.)

struct SportsNetworkDefinition: Identifiable, Hashable {
    let id: String
    let sportGroup: String
    let name: String
    let monogram: String
    let badgeHex: String
    let officialLogoURL: URL?
    let matchPhrases: [String]

    static let catalog: [SportsNetworkDefinition] = [
        // Football
        SportsNetworkDefinition(
            id: "nfl-network", sportGroup: "Football", name: "NFL Network", monogram: "NFL", badgeHex: "013369",
            officialLogoURL: URL(string: "https://a.espncdn.com/i/teamlogos/leagues/500/nfl.png"),
            matchPhrases: ["nfl network", "nfl net"]
        ),
        SportsNetworkDefinition(
            id: "nfl-redzone", sportGroup: "Football", name: "NFL RedZone", monogram: "RZ", badgeHex: "C8102E",
            officialLogoURL: URL(string: "https://a.espncdn.com/i/teamlogos/leagues/500/nfl.png"),
            matchPhrases: ["redzone", "red zone"]
        ),
        // Basketball
        SportsNetworkDefinition(
            id: "nba-tv", sportGroup: "Basketball", name: "NBA TV", monogram: "NBA", badgeHex: "1D428A",
            officialLogoURL: URL(string: "https://a.espncdn.com/i/teamlogos/leagues/500/nba.png"),
            matchPhrases: ["nba tv", "nbatv"]
        ),
        SportsNetworkDefinition(
            id: "nba-tv-ca", sportGroup: "Basketball", name: "NBA TV Canada", monogram: "NBA", badgeHex: "5A32A3",
            officialLogoURL: URL(string: "https://a.espncdn.com/i/teamlogos/leagues/500/nba.png"),
            matchPhrases: ["nba tv canada", "nbatv canada", "nba tv ca"]
        ),
        // Baseball
        SportsNetworkDefinition(
            id: "mlb-network", sportGroup: "Baseball", name: "MLB Network", monogram: "MLB", badgeHex: "041E42",
            officialLogoURL: URL(string: "https://a.espncdn.com/i/teamlogos/leagues/500/mlb.png"),
            matchPhrases: ["mlb network", "mlb net"]
        ),
        SportsNetworkDefinition(
            id: "mlb-strike-zone", sportGroup: "Baseball", name: "MLB Strike Zone", monogram: "SZ", badgeHex: "1C3F6E",
            officialLogoURL: URL(string: "https://a.espncdn.com/i/teamlogos/leagues/500/mlb.png"),
            matchPhrases: ["strike zone", "strikezone"]
        ),
        // Hockey
        SportsNetworkDefinition(
            id: "nhl-network", sportGroup: "Hockey", name: "NHL Network", monogram: "NHL", badgeHex: "22252A",
            officialLogoURL: URL(string: "https://a.espncdn.com/i/teamlogos/leagues/500/nhl.png"),
            matchPhrases: ["nhl network", "nhl net"]
        ),
        // Soccer
        SportsNetworkDefinition(
            id: "sky-sports-pl", sportGroup: "Soccer", name: "Sky Sports Premier League", monogram: "SKY", badgeHex: "38003C",
            officialLogoURL: URL(string: "https://a.espncdn.com/i/leaguelogos/soccer/500/23.png"),
            matchPhrases: ["sky sports premier", "sky sports pl", "sky sports main event"]
        ),
        SportsNetworkDefinition(
            id: "tnt-sports", sportGroup: "Soccer", name: "TNT Sports", monogram: "TNT", badgeHex: "1F2958",
            officialLogoURL: URL(string: "https://a.espncdn.com/i/leaguelogos/soccer/500/2.png"),
            matchPhrases: ["tnt sports 1", "tnt sports 2", "tnt sports 3", "tnt sports"]
        ),
        SportsNetworkDefinition(
            id: "bein-sports", sportGroup: "Soccer", name: "beIN SPORTS", monogram: "beIN", badgeHex: "5C2D91",
            officialLogoURL: nil,
            matchPhrases: ["bein sports", "bein sport"]
        ),
        SportsNetworkDefinition(
            id: "cbs-golazo", sportGroup: "Soccer", name: "CBS Sports Golazo", monogram: "CBS", badgeHex: "0E4C92",
            officialLogoURL: nil,
            matchPhrases: ["golazo", "cbs sports"]
        ),
        // Motorsport & Combat
        SportsNetworkDefinition(
            id: "sky-sports-f1", sportGroup: "Motorsport & Combat", name: "Sky Sports F1", monogram: "F1", badgeHex: "E10600",
            officialLogoURL: URL(string: "https://a.espncdn.com/i/teamlogos/leagues/500/f1.png"),
            matchPhrases: ["sky sports f1", "f1 tv", "f1tv", "formula 1"]
        ),
        SportsNetworkDefinition(
            id: "ufc-fight-pass", sportGroup: "Motorsport & Combat", name: "UFC Fight Pass", monogram: "UFC", badgeHex: "D20A0A",
            officialLogoURL: URL(string: "https://a.espncdn.com/i/teamlogos/leagues/500/ufc.png"),
            matchPhrases: ["ufc", "fight pass"]
        ),
        // Major Sports Channels
        SportsNetworkDefinition(
            id: "espn", sportGroup: "Major Networks", name: "ESPN", monogram: "ESPN", badgeHex: "CC0000",
            officialLogoURL: nil,
            matchPhrases: ["espn"]
        ),
        SportsNetworkDefinition(
            id: "fox-sports", sportGroup: "Major Networks", name: "Fox Sports / FS1", monogram: "FS1", badgeHex: "003580",
            officialLogoURL: nil,
            matchPhrases: ["fs1", "fs2", "fox sports"]
        )
    ]

    static var groupedCatalog: [(sport: String, networks: [SportsNetworkDefinition])] {
        let order = ["Football", "Basketball", "Baseball", "Hockey", "Soccer", "Motorsport & Combat", "Major Networks"]
        return order.compactMap { sport in
            let items = catalog.filter { $0.sportGroup == sport }
            return items.isEmpty ? nil : (sport: sport, networks: items)
        }
    }
}
FS_EOF

cat << 'FS_EOF' > "Sources/SportsService.swift"
import Foundation

final class SportsService {
    static let shared = SportsService()
    private init() {}

    /// Robust UTC parser for ESPN timestamps (ESPN frequently omits seconds: "2026-12-23T00:00Z")
    private static func parseESPNDate(_ raw: String) -> Date? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        let posix = Locale(identifier: "en_US_POSIX")
        let utc = TimeZone(secondsFromGMT: 0)

        let formats = [
            "yyyy-MM-dd'T'HH:mm'Z'",
            "yyyy-MM-dd'T'HH:mm:ss'Z'",
            "yyyy-MM-dd'T'HH:mm:ss.SSS'Z'",
            "yyyy-MM-dd'T'HH:mmZZZZZ",
            "yyyy-MM-dd'T'HH:mm:ssZZZZZ"
        ]
        let df = DateFormatter()
        df.locale = posix
        df.timeZone = utc
        for fmt in formats {
            df.dateFormat = fmt
            if let d = df.date(from: trimmed) {
                return d
            }
        }
        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let d = iso.date(from: trimmed) { return d }
        let isoBasic = ISO8601DateFormatter()
        return isoBasic.date(from: trimmed)
    }

    func fetchEvents(for league: SportLeague, date: Date = Date()) async throws -> [SportEvent] {
        let df = DateFormatter()
        df.calendar = Calendar(identifier: .gregorian)
        df.dateFormat = "yyyyMMdd"
        let dateParam = df.string(from: date)

        let urlString = "https://site.api.espn.com/apis/site/v2/sports/\(league.sportPath)/\(league.rawValue)/scoreboard?dates=\(dateParam)"
        guard let url = URL(string: urlString) else { throw URLError(.badURL) }

        let (data, _) = try await URLSession.shared.data(from: url)
        let decoded = try JSONDecoder().decode(ESPNScoreboardResponse.self, from: data)

        return decoded.events.compactMap { event in
            guard let comp = event.competitions.first,
                  let home = comp.competitors.first(where: { $0.homeAway == "home" }) ?? comp.competitors.first,
                  let away = comp.competitors.first(where: { $0.homeAway == "away" }) ?? comp.competitors.last else {
                return nil
            }

            let parsedDate = Self.parseESPNDate(event.date) ?? date
            let state = SportEvent.EventState(rawValue: event.status.type.state) ?? .pre
            let networks = comp.broadcasts?.flatMap { $0.names } ?? []

            return SportEvent(
                id: event.id,
                league: league,
                title: event.name,
                homeTeam: home.team.shortDisplayName ?? home.team.displayName,
                awayTeam: away.team.shortDisplayName ?? away.team.displayName,
                homeFullName: home.team.displayName,
                awayFullName: away.team.displayName,
                homeAbbrev: home.team.abbreviation ?? "",
                awayAbbrev: away.team.abbreviation ?? "",
                homeColorHex: home.team.color,
                awayColorHex: away.team.color,
                homeAltColorHex: home.team.alternateColor,
                awayAltColorHex: away.team.alternateColor,
                homeScore: home.score ?? "0",
                awayScore: away.score ?? "0",
                homeRecord: home.records?.first?.summary ?? "",
                awayRecord: away.records?.first?.summary ?? "",
                homeLogo: home.team.logo.flatMap { URL(string: $0) },
                awayLogo: away.team.logo.flatMap { URL(string: $0) },
                statusText: event.status.type.shortDetail,
                state: state,
                startTime: parsedDate,
                broadcastNetworks: networks
            )
        }
    }

    func fetchEventsAcrossLeagues(_ leagues: [SportLeague], date: Date = Date()) async -> [SportEvent] {
        var combined: [SportEvent] = []
        await withTaskGroup(of: [SportEvent].self) { group in
            for league in leagues {
                group.addTask {
                    (try? await self.fetchEvents(for: league, date: date)) ?? []
                }
            }
            for await batch in group {
                combined.append(contentsOf: batch)
            }
        }
        var seen = Set<String>()
        return combined.filter { seen.insert($0.id).inserted }
    }

    /// Fetch official team list for "Pick your teams" in the Following tab
    func fetchTeams(for league: SportLeague) async -> [ESPNTeamInfo] {
        let urlString = "https://site.api.espn.com/apis/site/v2/sports/\(league.sportPath)/\(league.rawValue)/teams?limit=100"
        guard let url = URL(string: urlString) else { return [] }
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            guard let root = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let sports = root["sports"] as? [[String: Any]],
                  let leaguesArr = sports.first?["leagues"] as? [[String: Any]],
                  let teamsArr = leaguesArr.first?["teams"] as? [[String: Any]] else {
                return []
            }
            return teamsArr.compactMap { wrapper -> ESPNTeamInfo? in
                guard let t = wrapper["team"] as? [String: Any],
                      let id = t["id"] as? String,
                      let displayName = t["displayName"] as? String else { return nil }
                let shortName = (t["shortDisplayName"] as? String) ?? displayName
                let color = t["color"] as? String
                var logoURL: URL? = nil
                if let logos = t["logos"] as? [[String: Any]], let href = logos.first?["href"] as? String {
                    logoURL = URL(string: href)
                }
                return ESPNTeamInfo(
                    id: "\(league.rawValue)-\(id)",
                    name: displayName,
                    shortName: shortName,
                    league: league,
                    logoURL: logoURL,
                    colorHex: color
                )
            }
            .sorted { $0.shortName < $1.shortName }
        } catch {
            return []
        }
    }

    func fetchStandings(for league: SportLeague) async throws -> [StandingGroup] {
        let urlString = "https://site.api.espn.com/apis/v2/sports/\(league.sportPath)/\(league.rawValue)/standings"
        guard let url = URL(string: urlString) else { throw URLError(.badURL) }

        let (data, _) = try await URLSession.shared.data(from: url)
        guard let root = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return []
        }

        var groups: [StandingGroup] = []
        collectStandingGroups(from: root, defaultName: league.displayName, into: &groups)
        return groups
    }

    // MARK: - Match Center Summary (Stats, Key Events / Timeline, Lineups)

    func fetchMatchSummary(for event: SportEvent) async throws -> MatchSummary {
        let urlString = "https://site.api.espn.com/apis/site/v2/sports/\(event.league.sportPath)/\(event.league.rawValue)/summary?event=\(event.id)"
        guard let url = URL(string: urlString) else { throw URLError(.badURL) }

        let (data, _) = try await URLSession.shared.data(from: url)
        guard let root = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return MatchSummary(eventID: event.id, stats: [], keyEvents: [], lineups: [], venue: nil)
        }

        var venueName: String?
        if let gameInfo = root["gameInfo"] as? [String: Any],
           let venue = gameInfo["venue"] as? [String: Any],
           let fullName = venue["fullName"] as? String {
            venueName = fullName
        }

        var statsRows: [MatchStatRow] = []
        if let boxscore = root["boxscore"] as? [String: Any],
           let teams = boxscore["teams"] as? [[String: Any]], teams.count >= 2 {
            var awayStats = (teams[0]["statistics"] as? [[String: Any]]) ?? []
            var homeStats = (teams[1]["statistics"] as? [[String: Any]]) ?? []
            if let t0 = teams[0]["team"] as? [String: Any],
               let name0 = (t0["shortDisplayName"] as? String) ?? (t0["displayName"] as? String),
               name0.localizedCaseInsensitiveContains(event.homeTeam) {
                swap(&awayStats, &homeStats)
            }
            let homeLookup: [String: String] = Dictionary(
                homeStats.compactMap { stat -> (String, String)? in
                    guard let label = (stat["label"] as? String) ?? (stat["name"] as? String),
                          let val = stat["displayValue"] as? String else { return nil }
                    return (label, val)
                },
                uniquingKeysWith: { first, _ in first }
            )
            for (idx, stat) in awayStats.enumerated() {
                guard let label = (stat["label"] as? String) ?? (stat["name"] as? String),
                      let awayVal = stat["displayValue"] as? String else { continue }
                let homeVal = homeLookup[label] ?? "-"
                statsRows.append(MatchStatRow(id: "stat-\(idx)-\(label)", label: label, awayValue: awayVal, homeValue: homeVal))
            }
        }

        var timeline: [MatchKeyEvent] = []
        if let keyEvents = root["keyEvents"] as? [[String: Any]] {
            for (idx, item) in keyEvents.enumerated() {
                let clock = ((item["clock"] as? [String: Any])?["displayValue"] as? String) ?? ""
                let typeText = ((item["type"] as? [String: Any])?["text"] as? String) ?? "Event"
                let text = (item["text"] as? String) ?? typeText
                let teamName = ((item["team"] as? [String: Any])?["displayName"] as? String) ?? ""
                let icon = Self.iconForEvent(typeText: typeText)
                timeline.append(
                    MatchKeyEvent(
                        id: "ke-\(idx)-\(clock)",
                        clock: clock.isEmpty ? "•" : clock,
                        title: typeText,
                        detail: text,
                        teamName: teamName,
                        iconName: icon
                    )
                )
            }
        } else if let scoringPlays = root["scoringPlays"] as? [[String: Any]] {
            for (idx, item) in scoringPlays.enumerated() {
                let clock = ((item["clock"] as? [String: Any])?["displayValue"] as? String) ?? ""
                let period = ((item["period"] as? [String: Any])?["number"] as? Int).map { "P\($0)" } ?? ""
                let title = ((item["type"] as? [String: Any])?["text"] as? String) ?? "Score"
                let text = (item["text"] as? String) ?? ""
                let teamName = ((item["team"] as? [String: Any])?["displayName"] as? String) ?? ""
                timeline.append(
                    MatchKeyEvent(
                        id: "sp-\(idx)-\(clock)",
                        clock: [period, clock].filter { !$0.isEmpty }.joined(separator: " "),
                        title: title,
                        detail: text,
                        teamName: teamName,
                        iconName: "flame.fill"
                    )
                )
            }
        }

        var teamLineups: [TeamLineup] = []
        if let rosters = root["rosters"] as? [[String: Any]] {
            for (rIdx, rosterObj) in rosters.enumerated() {
                let teamDict = rosterObj["team"] as? [String: Any]
                let tName = (teamDict?["shortDisplayName"] as? String) ?? (teamDict?["displayName"] as? String) ?? "Team \(rIdx + 1)"
                let formation = (rosterObj["formation"] as? String) ?? ""
                let rawPlayers = (rosterObj["roster"] as? [[String: Any]]) ?? []
                let players: [LineupPlayer] = rawPlayers.enumerated().compactMap { pIdx, pObj in
                    let athlete = pObj["athlete"] as? [String: Any]
                    let pName = (athlete?["displayName"] as? String) ?? (athlete?["shortName"] as? String)
                    guard let pName, !pName.isEmpty else { return nil }
                    let jersey = (pObj["jersey"] as? String) ?? (athlete?["jersey"] as? String) ?? ""
                    let pos = ((pObj["position"] as? [String: Any])?["abbreviation"] as? String) ?? ""
                    let starter = (pObj["starter"] as? Bool) ?? true
                    return LineupPlayer(
                        id: "p-\(rIdx)-\(pIdx)-\(pName)",
                        name: pName,
                        jersey: jersey,
                        position: pos,
                        isStarter: starter
                    )
                }
                if !players.isEmpty {
                    teamLineups.append(TeamLineup(id: "lu-\(rIdx)-\(tName)", teamName: tName, formation: formation, players: players))
                }
            }
        }

        return MatchSummary(
            eventID: event.id,
            stats: statsRows,
            keyEvents: timeline,
            lineups: teamLineups,
            venue: venueName
        )
    }

    private static func iconForEvent(typeText: String) -> String {
        let lower = typeText.lowercased()
        if lower.contains("goal") || lower.contains("penalty - scored") { return "soccerball" }
        if lower.contains("yellow") { return "rectangle.portrait.fill" }
        if lower.contains("red") { return "rectangle.portrait.fill" }
        if lower.contains("sub") { return "arrow.left.arrow.right" }
        return "clock.fill"
    }

    private func collectStandingGroups(from node: [String: Any], defaultName: String, into groups: inout [StandingGroup]) {
        let nodeName = (node["name"] as? String) ?? defaultName

        if let standings = node["standings"] as? [String: Any],
           let rawEntries = standings["entries"] as? [[String: Any]], !rawEntries.isEmpty {
            let parsed: [StandingEntry] = rawEntries.enumerated().compactMap { idx, item in
                guard let team = item["team"] as? [String: Any] else { return nil }
                let teamName = (team["shortDisplayName"] as? String) ?? (team["displayName"] as? String) ?? "Team"
                var logoURL: URL?
                if let logos = team["logos"] as? [[String: Any]], let href = logos.first?["href"] as? String {
                    logoURL = URL(string: href)
                }
                let stats = (item["stats"] as? [[String: Any]]) ?? []
                func statValue(_ names: [String]) -> String {
                    for target in names {
                        if let found = stats.first(where: {
                            ($0["name"] as? String)?.lowercased() == target.lowercased() ||
                            ($0["abbreviation"] as? String)?.lowercased() == target.lowercased()
                        }) {
                            if let disp = found["displayValue"] as? String, !disp.isEmpty { return disp }
                            if let val = found["value"] as? NSNumber { return val.stringValue }
                        }
                    }
                    return "-"
                }

                let rankStr = statValue(["rank", "playoffSeed"])
                let rankInt = Int(rankStr) ?? (idx + 1)

                let winsVal = statValue(["wins", "W"])
                let lossesVal = statValue(["losses", "L"])
                let drawsVal = statValue(["ties", "draws", "T", "D", "otLosses", "OTL"])
                var playedVal = statValue(["gamesPlayed", "GP"])
                if playedVal == "-", let w = Int(winsVal), let l = Int(lossesVal) {
                    let d = Int(drawsVal) ?? 0
                    playedVal = "\(w + l + d)"
                }

                let winPctVal = statValue(["winPercent", "PCT"])
                let gbVal = statValue(["gamesBehind", "GB"])
                let ptsVal = statValue(["points", "PTS"])
                let diffVal = statValue(["pointDifferential", "differential", "GD", "DIFF"])

                return StandingEntry(
                    id: "\(nodeName)-\(teamName)-\(idx)",
                    rank: rankInt,
                    teamName: teamName,
                    teamLogo: logoURL,
                    played: playedVal,
                    wins: winsVal,
                    drawsOrTies: drawsVal,
                    losses: lossesVal,
                    diff: diffVal,
                    pointsOrPct: ptsVal != "-" ? ptsVal : winPctVal,
                    winPct: winPctVal,
                    gamesBehind: gbVal
                )
            }
            // ALWAYS sort ascending by rank (#1 at the top!)
            let sortedEntries = parsed.sorted { a, b in
                if a.rank != b.rank { return a.rank < b.rank }
                return a.teamName < b.teamName
            }
            if !sortedEntries.isEmpty {
                groups.append(StandingGroup(id: "\(nodeName)-\(groups.count)", name: nodeName, entries: sortedEntries))
            }
        }

        if let children = node["children"] as? [[String: Any]] {
            for child in children {
                collectStandingGroups(from: child, defaultName: nodeName, into: &groups)
            }
        }
    }

    // MARK: - ESPN JSON DTOs
    private struct ESPNScoreboardResponse: Decodable {
        let events: [ESPNEvent]
    }

    private struct ESPNEvent: Decodable {
        let id: String
        let name: String
        let date: String
        let status: ESPNStatus
        let competitions: [ESPNCompetition]
    }

    private struct ESPNStatus: Decodable {
        let type: ESPNStatusType
    }

    private struct ESPNStatusType: Decodable {
        let state: String
        let shortDetail: String
    }

    private struct ESPNCompetition: Decodable {
        let competitors: [ESPNCompetitor]
        let broadcasts: [ESPNBroadcast]?
    }

    private struct ESPNRecord: Decodable {
        let summary: String?
    }

    private struct ESPNCompetitor: Decodable {
        let homeAway: String
        let score: String?
        let records: [ESPNRecord]?
        let team: ESPNTeam
    }

    private struct ESPNTeam: Decodable {
        let displayName: String
        let shortDisplayName: String?
        let abbreviation: String?
        let color: String?
        let alternateColor: String?
        let logo: String?
    }

    private struct ESPNBroadcast: Decodable {
        let names: [String]
    }
}
FS_EOF

cat << 'FS_EOF' > "Sources/AppState.swift"
import SwiftUI
import Combine
#if os(iOS)
import UIKit
#endif

@MainActor
final class AppState: ObservableObject {
    // MARK: - Playlists & Channels
    @Published var playlists: [PlaylistConfig] = [] {
        didSet { saveCodable(playlists, key: "playlists") }
    }
    @Published var channels: [Channel] = [] {
        didSet { scheduleReindexChannels() }
    }
    @Published var favoriteChannelIDs: Set<String> = [] {
        didSet {
            UserDefaults.standard.set(Array(favoriteChannelIDs), forKey: "favoriteChannelIDs")
            rebuildQuickLists()
        }
    }
    @Published var recentChannelIDs: [String] = [] {
        didSet {
            UserDefaults.standard.set(recentChannelIDs, forKey: "recentChannelIDs")
            rebuildQuickLists()
        }
    }
    @Published var pinnedCategories: Set<String> = [] {
        didSet {
            UserDefaults.standard.set(Array(pinnedCategories), forKey: "pinnedCategories")
            scheduleFilterAndMatch()
        }
    }
    @Published var hiddenCategories: Set<String> = [] {
        didSet {
            UserDefaults.standard.set(Array(hiddenCategories), forKey: "hiddenCategories")
            scheduleFilterAndMatch()
        }
    }
    @Published var categorySortMode: CategorySortMode = .pinnedFirst {
        didSet {
            UserDefaults.standard.set(categorySortMode.rawValue, forKey: "categorySortMode")
            scheduleFilterAndMatch()
        }
    }

    // MARK: - Appearance & Theme Settings (v7)
    @Published var appTheme: AppTheme = .nuvioPure {
        didSet { UserDefaults.standard.set(appTheme.rawValue, forKey: "appTheme") }
    }
    @Published var cardGradientStyle: CardGradientStyle = .teamColors {
        didSet { UserDefaults.standard.set(cardGradientStyle.rawValue, forKey: "cardGradientStyle") }
    }

    // MARK: - Precomputed Fast Projections (Computed Off-Main-Thread — Zero UI Lag)
    @Published private(set) var filteredChannels: [Channel] = []
    @Published private(set) var favoriteChannels: [Channel] = []
    @Published private(set) var recentChannels: [Channel] = []
    @Published private(set) var visibleCategories: [(name: String, count: Int, isPinned: Bool)] = []
    @Published private(set) var visibleCategorySummaries: [CategorySummary] = []
    @Published private(set) var leagueNetworks: [Channel] = []
    @Published private(set) var matchedChannelsByEventID: [String: [Channel]] = [:]
    @Published private(set) var matchedDetailsByEventID: [String: [MatchedChannel]] = [:]
    @Published private(set) var cleanNameCache: [String: String] = [:]
    @Published private(set) var qualityBadgesCache: [String: [String]] = [:]

    private var indexedAllChannels: [IndexedChannel] = []
    private var indexedFilteredChannels: [IndexedChannel] = []
    private var channelsByID: [String: Channel] = [:]
    private var reindexTask: Task<Void, Never>?
    private var filterTask: Task<Void, Never>?
    private var matchTask: Task<Void, Never>?

    // MARK: - Language & Country Filtering (5 Default Regions Pre-Enabled)
    @Published var selectedRegions: Set<RegionFilter> = [.us, .uk, .ca, .english, .es] {
        didSet {
            saveCodable(Array(selectedRegions), key: "selectedRegions")
            scheduleFilterAndMatch()
        }
    }
    @Published var keepUnlabeledAndSports: Bool = true {
        didSet {
            UserDefaults.standard.set(keepUnlabeledAndSports, forKey: "keepUnlabeledAndSports")
            scheduleFilterAndMatch()
        }
    }
    @Published var cleanChannelNames: Bool = true {
        didSet { UserDefaults.standard.set(cleanChannelNames, forKey: "cleanChannelNames") }
    }

    // MARK: - Pure AVPlayer Playback, Buffer & Chromecast Settings
    @Published var bufferPreset: BufferPreset = .balanced {
        didSet { UserDefaults.standard.set(bufferPreset.rawValue, forKey: "bufferPreset") }
    }
    @Published var minimizeStalling: Bool = true {
        didSet { UserDefaults.standard.set(minimizeStalling, forKey: "minimizeStalling") }
    }
    @Published var bufferWhilePaused: Bool = true {
        didSet { UserDefaults.standard.set(bufferWhilePaused, forKey: "bufferWhilePaused") }
    }
    @Published var autoReconnectSeconds: Int = 8 {
        didSet { UserDefaults.standard.set(autoReconnectSeconds, forKey: "autoReconnectSeconds") }
    }
    @Published var defaultAspectMode: VideoAspectMode = .fit {
        didSet {
            UserDefaults.standard.set(defaultAspectMode.rawValue, forKey: "defaultAspectMode")
            PlaybackController.shared.setAspectMode(defaultAspectMode)
        }
    }
    @Published var keepScreenAwake: Bool = true {
        didSet {
            UserDefaults.standard.set(keepScreenAwake, forKey: "keepScreenAwake")
            applyIdleTimer()
        }
    }
    @Published var externalPlayer: ExternalPlayerApp = .vlc {
        didSet { UserDefaults.standard.set(externalPlayer.rawValue, forKey: "externalPlayer") }
    }
    @Published var useLocalCastRelay: Bool = false {
        didSet { UserDefaults.standard.set(useLocalCastRelay, forKey: "useLocalCastRelay") }
    }
    @Published var sleepTimer: SleepTimerOption = .off {
        didSet { configureSleepTimer() }
    }
    @Published var sleepTimerEndsAt: Date?

    // MARK: - Refresh & Cache Settings
    @Published var playlistRefreshInterval: PlaylistRefreshInterval = .hours12 {
        didSet { UserDefaults.standard.set(playlistRefreshInterval.rawValue, forKey: "playlistRefreshInterval") }
    }
    @Published var lastPlaylistRefreshDate: Date? {
        didSet {
            if let d = lastPlaylistRefreshDate {
                UserDefaults.standard.set(d.timeIntervalSince1970, forKey: "lastPlaylistRefreshDate")
            }
        }
    }

    // MARK: - Sports Hub State & Settings
    @Published var pinnedTeams: Set<String> = ["Man United"] {
        didSet { UserDefaults.standard.set(Array(pinnedTeams), forKey: "pinnedTeams") }
    }
    @Published var manualChannelOverrides: [String: String] = [:] {
        didSet {
            UserDefaults.standard.set(manualChannelOverrides, forKey: "manualChannelOverrides")
            scheduleEventMatching()
        }
    }
    @Published var hideScores: Bool = false {
        didSet { UserDefaults.standard.set(hideScores, forKey: "hideScores") }
    }
    @Published var qualityPriorityEnabled: Bool = true {
        didSet {
            UserDefaults.standard.set(qualityPriorityEnabled, forKey: "qualityPriorityEnabled")
            scheduleFilterAndMatch()
        }
    }
    @Published var scoreRefreshInterval: ScoreRefreshInterval = .seconds60 {
        didSet { UserDefaults.standard.set(scoreRefreshInterval.rawValue, forKey: "scoreRefreshInterval") }
    }
    @Published var defaultSportCategory: SportCategory = .soccer {
        didSet { UserDefaults.standard.set(defaultSportCategory.rawValue, forKey: "defaultSportCategory") }
    }
    @Published var favoriteLeagues: [SportLeague] = [.premierLeague, .championsLeague, .nwsl, .nfl, .nba] {
        didSet { saveCodable(favoriteLeagues, key: "favoriteLeagues") }
    }
    @Published var hiddenLeagues: Set<SportLeague> = [] {
        didSet { saveCodable(Array(hiddenLeagues), key: "hiddenLeagues") }
    }
    @Published var scheduledAlertEventIDs: Set<String> = [] {
        didSet { UserDefaults.standard.set(Array(scheduledAlertEventIDs), forKey: "scheduledAlertEventIDs") }
    }
    @Published var pinnedTeamsOrder: [String] = ["Man United"] {
        didSet { UserDefaults.standard.set(pinnedTeamsOrder, forKey: "pinnedTeamsOrder") }
    }
    @Published var excludedTitles: [String] = [] {
        didSet { UserDefaults.standard.set(excludedTitles, forKey: "excludedTitles") }
    }
    @Published var manualNetworkOverrides: [String: String] = [:] {
        didSet { UserDefaults.standard.set(manualNetworkOverrides, forKey: "manualNetworkOverrides") }
    }
    @Published var teamLogoCache: [String: String] = [:] {
        didSet { UserDefaults.standard.set(teamLogoCache, forKey: "teamLogoCache") }
    }
    @Published var teamLeagueCache: [String: String] = [:] {
        didSet { UserDefaults.standard.set(teamLeagueCache, forKey: "teamLeagueCache") }
    }
    @Published var allEventsBoard: [SportEvent] = [] {
        didSet {
            cacheTeamMetadata(from: allEventsBoard)
            scheduleEventMatching()
        }
    }
    @Published var isLoadingAllEventsBoard: Bool = false

    @Published var selectedLeague: SportLeague = .premierLeague
    @Published var selectedDayOffset: Int = 0
    @Published var sportEvents: [SportEvent] = [] {
        didSet {
            cacheTeamMetadata(from: sportEvents)
            scheduleEventMatching()
        }
    }
    @Published var allFavoriteEvents: [SportEvent] = [] {
        didSet {
            cacheTeamMetadata(from: allFavoriteEvents)
            scheduleEventMatching()
        }
    }
    @Published var standingsGroups: [StandingGroup] = []
    @Published var isLoadingChannels: Bool = false
    @Published var isLoadingSports: Bool = false
    @Published var isLoadingMySports: Bool = false
    @Published var isLoadingStandings: Bool = false
    @Published var lastError: String?

    // MARK: - Active Playback, Backup Feeds & 4-Screen Quad Multi-View
    @Published var activeChannel: Channel? {
        didSet {
            multiViewChannels[0] = activeChannel
            applyIdleTimer()
            if activeChannel == nil {
                PlaybackController.shared.stop()
            }
        }
    }
    @Published var secondaryChannel: Channel? {
        didSet { multiViewChannels[1] = secondaryChannel }
    }
    @Published var multiViewChannels: [Channel?] = [nil, nil, nil, nil]
    @Published var activeEvent: SportEvent?
    @Published var activeEventFeeds: [Channel] = []
    @Published var isPlayerExpanded: Bool = false
    @Published var isInAppPiP: Bool = false
    @Published var isMultiViewPresented: Bool = false
    @Published var isSettingsPresented: Bool = false
    @Published var toastMessage: String? = nil
    private var toastTask: Task<Void, Never>?

    private var sleepTask: Task<Void, Never>?

    init() {
        loadPersistedState()
        Task {
            let cached = await PlaylistService.shared.loadCachedChannels()
            if !cached.isEmpty {
                self.channels = cached
            }
            await autoRefreshIfNeeded()
        }
    }

    // MARK: - Fast Display Helpers (O(1) Lookup)

    func displayName(for channel: Channel) -> String {
        guard cleanChannelNames else { return channel.name }
        return cleanNameCache[channel.id] ?? channel.name
    }

    func qualityBadges(for channel: Channel) -> [String] {
        qualityBadgesCache[channel.id] ?? []
    }

    func matchedChannels(for event: SportEvent) -> [Channel] {
        matchedChannelsByEventID[event.id] ?? []
    }

    func matchedDetails(for event: SportEvent) -> [MatchedChannel] {
        matchedDetailsByEventID[event.id] ?? []
    }

    var allKnownEvents: [SportEvent] {
        var seen = Set<String>()
        var combined: [SportEvent] = []
        for ev in allFavoriteEvents + allEventsBoard + sportEvents {
            if seen.insert(ev.id).inserted {
                combined.append(ev)
            }
        }
        return combined
    }

    // MARK: - Background Channel Indexing, Filtering & Event Matching

    private func scheduleReindexChannels() {
        reindexTask?.cancel()
        let rawChannels = channels
        reindexTask = Task {
            let result = await Task.detached(priority: .userInitiated) { () -> ([IndexedChannel], [String: Channel], [String: String], [String: [String]]) in
                var indexed: [IndexedChannel] = []
                indexed.reserveCapacity(rawChannels.count)
                var byID: [String: Channel] = [:]
                byID.reserveCapacity(rawChannels.count)
                var cleanMap: [String: String] = [:]
                cleanMap.reserveCapacity(rawChannels.count)
                var badgeMap: [String: [String]] = [:]
                badgeMap.reserveCapacity(rawChannels.count)

                for ch in rawChannels {
                    if byID[ch.id] != nil { continue }
                    byID[ch.id] = ch
                    let clean = ChannelNameCleaner.cleanedName(ch.name)
                    let badges = ChannelNameCleaner.qualityBadges(for: ch.name)
                    let qScore = ChannelNameCleaner.qualityScore(for: ch.name)
                    let regions = ChannelNameCleaner.detectedRegions(name: ch.name, group: ch.group)
                    let isSports = ChannelNameCleaner.isSportsOrEventGroup(ch.group, name: ch.name)
                    let hay = "\(ch.name) \(ch.group) \(ch.nowPlaying ?? "")".lowercased()

                    cleanMap[ch.id] = clean
                    if !badges.isEmpty { badgeMap[ch.id] = badges }

                    let toks = ChannelMatcher.tokenize(hay)
                    indexed.append(
                        IndexedChannel(
                            channel: ch,
                            cleanName: clean,
                            qualityBadges: badges,
                            qualityScore: qScore,
                            regions: regions,
                            isSportsOrEvent: isSports,
                            haystackLower: hay,
                            tokens: toks
                        )
                    )
                }
                return (indexed, byID, cleanMap, badgeMap)
            }.value

            guard !Task.isCancelled else { return }
            self.indexedAllChannels = result.0
            self.channelsByID = result.1
            self.cleanNameCache = result.2
            self.qualityBadgesCache = result.3
            self.scheduleFilterAndMatch()
        }
    }

    private func scheduleFilterAndMatch() {
        filterTask?.cancel()
        let allIndexed = indexedAllChannels
        let hidden = hiddenCategories
        let pinned = pinnedCategories
        let regions = selectedRegions
        let keepUnlabeled = keepUnlabeledAndSports
        let sortMode = categorySortMode
        let prioritizeQ = qualityPriorityEnabled

        filterTask = Task {
            let result = await Task.detached(priority: .userInitiated) { () -> ([IndexedChannel], [Channel], [(name: String, count: Int, isPinned: Bool)], [CategorySummary], [Channel]) in
                var filteredIdx: [IndexedChannel] = []
                filteredIdx.reserveCapacity(allIndexed.count)
                var counts: [String: Int] = [:]
                var previewLogos: [String: [URL]] = [:]

                for item in allIndexed {
                    let group = item.channel.group
                    if hidden.contains(group) { continue }
                    if !regions.isEmpty {
                        let matchesRegion = !item.regions.isDisjoint(with: regions)
                        let allowUnlabeled = keepUnlabeled && (item.regions.isEmpty || item.isSportsOrEvent)
                        if !matchesRegion && !allowUnlabeled { continue }
                    }
                    filteredIdx.append(item)
                    counts[group, default: 0] += 1
                    if let logo = item.channel.logoURL {
                        var arr = previewLogos[group] ?? []
                        if arr.count < 4 && !arr.contains(logo) {
                            arr.append(logo)
                            previewLogos[group] = arr
                        }
                    }
                }

                let rawFiltered = filteredIdx.map { $0.channel }
                let cats = counts.map { (name: $0.key, count: $0.value, isPinned: pinned.contains($0.key)) }
                let sortedCats: [(name: String, count: Int, isPinned: Bool)]
                switch sortMode {
                case .pinnedFirst:
                    sortedCats = cats.sorted { a, b in
                        if a.isPinned != b.isPinned { return a.isPinned }
                        return a.name.localizedCaseInsensitiveCompare(b.name) == .orderedAscending
                    }
                case .alphabetical:
                    sortedCats = cats.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
                case .channelCount:
                    sortedCats = cats.sorted { a, b in
                        if a.count != b.count { return a.count > b.count }
                        return a.name.localizedCaseInsensitiveCompare(b.name) == .orderedAscending
                    }
                }

                let summaries = sortedCats.map { item in
                    CategorySummary(
                        name: item.name,
                        count: item.count,
                        isPinned: item.isPinned,
                        previewLogoURLs: previewLogos[item.name] ?? []
                    )
                }

                let networks = ChannelMatcher.detectLeagueNetworks(from: filteredIdx, prioritizeQuality: prioritizeQ)
                return (filteredIdx, rawFiltered, sortedCats, summaries, networks)
            }.value

            guard !Task.isCancelled else { return }
            self.indexedFilteredChannels = result.0
            self.filteredChannels = result.1
            self.visibleCategories = result.2
            self.visibleCategorySummaries = result.3
            self.leagueNetworks = result.4
            self.rebuildQuickLists()
            self.scheduleEventMatching()
        }
    }

    private func rebuildQuickLists() {
        let favs = favoriteChannelIDs
        favoriteChannels = filteredChannels.filter { favs.contains($0.id) }
        recentChannels = recentChannelIDs.compactMap { channelsByID[$0] }
    }

    private func scheduleEventMatching() {
        matchTask?.cancel()
        let events = allKnownEvents
        let indexed = indexedFilteredChannels
        let overrides = manualChannelOverrides
        let regions = selectedRegions
        let prioritizeQ = qualityPriorityEnabled

        guard !events.isEmpty, !indexed.isEmpty else {
            matchedChannelsByEventID = [:]
            matchedDetailsByEventID = [:]
            return
        }

        matchTask = Task {
            let detailMap = await Task.detached(priority: .userInitiated) { () -> [String: [MatchedChannel]] in
                var out: [String: [MatchedChannel]] = [:]
                out.reserveCapacity(events.count)
                for ev in events {
                    if Task.isCancelled { return [:] }
                    out[ev.id] = ChannelMatcher.matchChannelsDetailed(
                        for: ev,
                        from: indexed,
                        manualOverrideID: overrides[ev.id],
                        preferredRegions: regions,
                        prioritizeQuality: prioritizeQ
                    )
                }
                return out
            }.value

            guard !Task.isCancelled else { return }
            self.matchedDetailsByEventID = detailMap
            self.matchedChannelsByEventID = detailMap.mapValues { $0.map { $0.channel } }
            if let currentEvent = self.activeEvent, let updated = self.matchedChannelsByEventID[currentEvent.id] {
                self.activeEventFeeds = updated
            }
        }
    }

    func searchChannelsAsync(query: String, limit: Int = 60) async -> [Channel] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !trimmed.isEmpty else { return [] }
        let indexed = indexedFilteredChannels
        return await Task.detached(priority: .userInitiated) {
            var hits: [Channel] = []
            hits.reserveCapacity(min(limit, 60))
            for item in indexed {
                if item.haystackLower.contains(trimmed) {
                    hits.append(item.channel)
                    if hits.count >= limit { break }
                }
            }
            return hits
        }.value
    }

    /// Multi-category Discover query (Genre OR exact Playlist Group + Quality + Playlist filter)
    func discoverChannelsAsync(
        genre: DiscoverGenre,
        selectedGroup: String?,
        quality: DiscoverQualityFilter,
        playlistID: String?,
        limit: Int = 90
    ) async -> [Channel] {
        let indexed = indexedFilteredChannels
        let favs = favoriteChannelIDs
        let keywords = genre.keywords
        return await Task.detached(priority: .userInitiated) {
            var hits: [Channel] = []
            hits.reserveCapacity(min(limit, 90))
            for item in indexed {
                if let playlistID, item.channel.playlistID != playlistID {
                    continue
                }
                if let selectedGroup {
                    if item.channel.group != selectedGroup { continue }
                } else if genre != .all {
                    if !keywords.contains(where: { item.haystackLower.contains($0) }) {
                        continue
                    }
                }
                switch quality {
                case .all:
                    break
                case .uhd4k:
                    if !item.qualityBadges.contains("4K") { continue }
                case .fhd60:
                    let hasHigh = item.qualityBadges.contains("FHD") || item.qualityBadges.contains("4K") || item.qualityBadges.contains("60FPS")
                    if !hasHigh { continue }
                case .savedOnly:
                    if !favs.contains(item.channel.id) { continue }
                }
                hits.append(item.channel)
                if hits.count >= limit { break }
            }
            return hits
        }.value
    }

    var channelGroups: [String] {
        ["All", "Favorites"] + visibleCategories.map { $0.name }
    }

    func orderedLeagues(for category: SportCategory) -> [SportLeague] {
        let base = SportLeague.allCases.filter { $0.category == category && !hiddenLeagues.contains($0) }
        return base.sorted { a, b in
            let ia = favoriteLeagues.firstIndex(of: a)
            let ib = favoriteLeagues.firstIndex(of: b)
            switch (ia, ib) {
            case let (x?, y?): return x < y
            case (_?, nil): return true
            case (nil, _?): return false
            case (nil, nil): return false
            }
        }
    }

    // MARK: - Playback Controls (Shared Persistent AVPlayer Session + Chromecast)

    func play(_ channel: Channel, expand: Bool = true, forEvent event: SportEvent? = nil) {
        activeChannel = channel
        if let event {
            activeEvent = event
            var feeds = matchedChannels(for: event)
            if !feeds.contains(where: { $0.id == channel.id }) {
                feeds.insert(channel, at: 0)
            }
            activeEventFeeds = feeds
        } else {
            activeEvent = nil
            activeEventFeeds = []
        }
        recordRecent(channel)
        isInAppPiP = false
        isPlayerExpanded = expand

        // Load into the single persistent AVPlayer (zero re-buffer on PiP/fullscreen transitions)
        PlaybackController.shared.load(
            channel: channel,
            bufferSeconds: Double(bufferPreset.rawValue),
            minimizeStalling: minimizeStalling,
            bufferWhilePaused: bufferWhilePaused,
            autoReconnectSeconds: autoReconnectSeconds,
            aspectMode: defaultAspectMode
        )

        // If connected to Chromecast, also send the stream to the TV
        if CastManager.shared.isConnected {
            CastManager.shared.cast(
                channel: channel,
                displayName: displayName(for: channel),
                useLocalRelay: useLocalCastRelay
            )
            showToast("Casting to \(CastManager.shared.connectedDeviceName ?? "TV")")
        }
    }

    func openInMultiView(secondary channel: Channel) {
        if activeChannel == nil {
            activeChannel = channel
        } else if secondaryChannel == nil {
            secondaryChannel = channel
        } else if multiViewChannels[2] == nil {
            multiViewChannels[2] = channel
        } else {
            multiViewChannels[3] = channel
        }
        recordRecent(channel)
        isMultiViewPresented = true
    }

    private func recordRecent(_ channel: Channel) {
        recentChannelIDs.removeAll { $0 == channel.id }
        recentChannelIDs.insert(channel.id, at: 0)
        if recentChannelIDs.count > 20 {
            recentChannelIDs = Array(recentChannelIDs.prefix(20))
        }
    }

    // MARK: - Floating Toast Feedback

    func showToast(_ message: String) {
        toastTask?.cancel()
        withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
            toastMessage = message
        }
        toastTask = Task {
            try? await Task.sleep(nanoseconds: 2_000_000_000)
            guard !Task.isCancelled else { return }
            await MainActor.run {
                withAnimation(.easeOut(duration: 0.25)) {
                    self.toastMessage = nil
                }
            }
        }
    }

    func toggleFavorite(_ channel: Channel) {
        HapticsManager.light()
        if favoriteChannelIDs.contains(channel.id) {
            favoriteChannelIDs.remove(channel.id)
            showToast("Removed from Library")
        } else {
            favoriteChannelIDs.insert(channel.id)
            showToast("Saved to Library")
        }
    }

    func togglePinCategory(_ category: String) {
        HapticsManager.light()
        if pinnedCategories.contains(category) {
            pinnedCategories.remove(category)
            showToast("Unpinned group")
        } else {
            pinnedCategories.insert(category)
            showToast("Pinned group to top")
        }
    }

    func hideCategory(_ category: String) {
        hiddenCategories.insert(category)
        pinnedCategories.remove(category)
    }

    func unhideCategory(_ category: String) {
        hiddenCategories.remove(category)
    }

    func toggleRegion(_ region: RegionFilter) {
        if selectedRegions.contains(region) {
            selectedRegions.remove(region)
        } else {
            selectedRegions.insert(region)
        }
    }

    func togglePinnedTeam(_ team: String, logoURL: URL? = nil, leagueName: String? = nil) {
        if pinnedTeams.contains(team) {
            pinnedTeams.remove(team)
            pinnedTeamsOrder.removeAll { $0.caseInsensitiveCompare(team) == .orderedSame }
        } else {
            pinnedTeams.insert(team)
            if !pinnedTeamsOrder.contains(where: { $0.caseInsensitiveCompare(team) == .orderedSame }) {
                pinnedTeamsOrder.append(team)
            }
            if let logoURL { teamLogoCache[team.lowercased()] = logoURL.absoluteString }
            if let leagueName { teamLeagueCache[team.lowercased()] = leagueName }
        }
    }

    func movePinnedTeam(_ team: String, up: Bool) {
        guard let idx = pinnedTeamsOrder.firstIndex(of: team) else { return }
        let target = up ? idx - 1 : idx + 1
        guard target >= 0 && target < pinnedTeamsOrder.count else { return }
        pinnedTeamsOrder.swapAt(idx, target)
    }

    func moveFavoriteLeague(_ league: SportLeague, up: Bool) {
        guard let idx = favoriteLeagues.firstIndex(of: league) else { return }
        let target = up ? idx - 1 : idx + 1
        guard target >= 0 && target < favoriteLeagues.count else { return }
        favoriteLeagues.swapAt(idx, target)
    }

    func addExcludedTitle(_ keyword: String) {
        let trimmed = keyword.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        if !excludedTitles.contains(where: { $0.caseInsensitiveCompare(trimmed) == .orderedSame }) {
            excludedTitles.append(trimmed)
        }
    }

    func removeExcludedTitle(_ keyword: String) {
        excludedTitles.removeAll { $0 == keyword }
    }

    func isEventExcluded(_ event: SportEvent) -> Bool {
        guard !excludedTitles.isEmpty else { return false }
        let hay = "\(event.title) \(event.awayTeam) \(event.homeTeam) \(event.league.displayName)".lowercased()
        return excludedTitles.contains { hay.contains($0.lowercased()) }
    }

    func setManualNetworkOverride(networkID: String, channelID: String?) {
        if let channelID {
            manualNetworkOverrides[networkID] = channelID
        } else {
            manualNetworkOverrides.removeValue(forKey: networkID)
        }
    }

    func matchedChannels(forNetwork def: SportsNetworkDefinition) -> [Channel] {
        var results: [Channel] = []
        if let overrideID = manualNetworkOverrides[def.id],
           let ch = channelsByID[overrideID] {
            results.append(ch)
        }
        let phrases = def.matchPhrases
        let auto = indexedFilteredChannels.filter { item in
            if results.contains(where: { $0.id == item.channel.id }) { return false }
            let hay = item.haystackLower
            return phrases.contains { hay.contains($0) }
        }
        let sorted = qualityPriorityEnabled
            ? auto.sorted { $0.qualityScore > $1.qualityScore }
            : auto
        results.append(contentsOf: sorted.map { $0.channel })
        return results
    }

    func cachedLogoURL(forTeam team: String) -> URL? {
        if let str = teamLogoCache[team.lowercased()], let url = URL(string: str) {
            return url
        }
        for (k, v) in teamLogoCache where k.contains(team.lowercased()) || team.lowercased().contains(k) {
            if let url = URL(string: v) { return url }
        }
        return nil
    }

    func cachedLeagueName(forTeam team: String) -> String {
        if let name = teamLeagueCache[team.lowercased()], !name.isEmpty { return name }
        for (k, v) in teamLeagueCache where k.contains(team.lowercased()) || team.lowercased().contains(k) {
            if !v.isEmpty { return v }
        }
        return "Followed Team"
    }

    private func cacheTeamMetadata(from events: [SportEvent]) {
        var logoUpdates: [String: String] = [:]
        var leagueUpdates: [String: String] = [:]
        for ev in events {
            if let url = ev.homeLogo?.absoluteString {
                logoUpdates[ev.homeTeam.lowercased()] = url
                logoUpdates[ev.homeFullName.lowercased()] = url
            }
            if let url = ev.awayLogo?.absoluteString {
                logoUpdates[ev.awayTeam.lowercased()] = url
                logoUpdates[ev.awayFullName.lowercased()] = url
            }
            leagueUpdates[ev.homeTeam.lowercased()] = ev.league.displayName
            leagueUpdates[ev.awayTeam.lowercased()] = ev.league.displayName
        }
        if !logoUpdates.isEmpty {
            for (k, v) in logoUpdates where teamLogoCache[k] != v {
                teamLogoCache[k] = v
            }
        }
        if !leagueUpdates.isEmpty {
            for (k, v) in leagueUpdates where teamLeagueCache[k] != v {
                teamLeagueCache[k] = v
            }
        }
    }

    func refreshAllEventsBoard(dayOffset: Int? = nil) async {
        let offset = dayOffset ?? selectedDayOffset
        selectedDayOffset = offset
        let coreLeagues: [SportLeague] = [
            .nfl, .collegeFootball, .nba, .mensCollegeBasketball, .nhl, .mlb,
            .premierLeague, .championsLeague, .laLiga, .serieA, .bundesliga, .mls, .nwsl, .ufc, .f1
        ]
        var merged = coreLeagues
        for fav in favoriteLeagues where !merged.contains(fav) {
            merged.append(fav)
        }
        let target = merged.filter { !hiddenLeagues.contains($0) }
        isLoadingAllEventsBoard = true
        let events = await SportsService.shared.fetchEventsAcrossLeagues(target, date: targetDate(for: offset))
        allEventsBoard = sortEvents(events)
        isLoadingAllEventsBoard = false
    }

    func toggleFavoriteLeague(_ league: SportLeague) {
        if let idx = favoriteLeagues.firstIndex(of: league) {
            favoriteLeagues.remove(at: idx)
        } else {
            favoriteLeagues.append(league)
        }
    }

    func toggleHiddenLeague(_ league: SportLeague) {
        if hiddenLeagues.contains(league) {
            hiddenLeagues.remove(league)
        } else {
            hiddenLeagues.insert(league)
            favoriteLeagues.removeAll { $0 == league }
        }
    }

    func setManualOverride(eventID: String, channelID: String) {
        manualChannelOverrides[eventID] = channelID
    }

    func toggleKickoffAlert(for event: SportEvent) async {
        HapticsManager.light()
        if scheduledAlertEventIDs.contains(event.id) {
            NotificationManager.shared.cancelKickoffAlert(eventID: event.id)
            scheduledAlertEventIDs.remove(event.id)
            showToast("Kickoff reminder removed")
        } else {
            let ok = await NotificationManager.shared.scheduleKickoffAlert(for: event)
            if ok {
                scheduledAlertEventIDs.insert(event.id)
                showToast("Reminder set (10m before kickoff)")
            }
        }
    }

    // MARK: - Networking

    func autoRefreshIfNeeded() async {
        guard !playlists.isEmpty, playlistRefreshInterval != .manual else { return }
        if channels.isEmpty {
            await refreshAllPlaylists()
            return
        }
        if let last = lastPlaylistRefreshDate {
            let hoursElapsed = Date().timeIntervalSince(last) / 3600.0
            if hoursElapsed >= Double(playlistRefreshInterval.rawValue) {
                await refreshAllPlaylists()
            }
        }
    }

    func refreshAllPlaylists() async {
        let activeProviders = playlists.filter { $0.isEnabled }
        guard !activeProviders.isEmpty else {
            channels = []
            PlaylistService.shared.clearCache()
            return
        }
        isLoadingChannels = true
        lastError = nil
        var loaded: [Channel] = []

        for config in activeProviders {
            do {
                let items = try await PlaylistService.shared.fetchChannels(for: config)
                loaded.append(contentsOf: items)
            } catch {
                lastError = "Failed to load \(config.name): \(error.localizedDescription)"
            }
        }
        let deduped = PlaylistService.deduplicate(loaded)
        channels = deduped
        lastPlaylistRefreshDate = Date()
        PlaylistService.shared.saveCachedChannels(deduped)
        isLoadingChannels = false
    }

    func clearChannelCache() {
        PlaylistService.shared.clearCache()
        channels = []
    }

    func targetDate(for offset: Int? = nil) -> Date {
        let dayOffset = offset ?? selectedDayOffset
        return Calendar.current.date(byAdding: .day, value: dayOffset, to: Date()) ?? Date()
    }

    func refreshSports(for league: SportLeague? = nil, dayOffset: Int? = nil) async {
        let target = league ?? selectedLeague
        let offset = dayOffset ?? selectedDayOffset
        selectedLeague = target
        selectedDayOffset = offset
        isLoadingSports = true
        do {
            let events = try await SportsService.shared.fetchEvents(for: target, date: targetDate(for: offset))
            sportEvents = sortEvents(events)
        } catch {
            lastError = "Sports refresh failed: \(error.localizedDescription)"
        }
        isLoadingSports = false
    }

    func refreshMySportsAcrossLeagues(dayOffset: Int? = nil) async {
        let offset = dayOffset ?? selectedDayOffset
        selectedDayOffset = offset
        let targetLeagues = favoriteLeagues.isEmpty
            ? [SportLeague.premierLeague, .championsLeague, .nwsl, .nfl, .nba]
            : favoriteLeagues
        isLoadingMySports = true
        let events = await SportsService.shared.fetchEventsAcrossLeagues(targetLeagues, date: targetDate(for: offset))
        allFavoriteEvents = sortEvents(events)
        isLoadingMySports = false
    }

    private func sortEvents(_ events: [SportEvent]) -> [SportEvent] {
        events.sorted { a, b in
            let aPinned = isEventPinned(a)
            let bPinned = isEventPinned(b)
            if aPinned != bPinned { return aPinned }
            if a.isLive != b.isLive { return a.isLive }
            return a.startTime < b.startTime
        }
    }

    func refreshStandings(for league: SportLeague? = nil) async {
        let target = league ?? selectedLeague
        isLoadingStandings = true
        do {
            standingsGroups = try await SportsService.shared.fetchStandings(for: target)
        } catch {
            standingsGroups = []
        }
        isLoadingStandings = false
    }

    func isEventPinned(_ event: SportEvent) -> Bool {
        pinnedTeams.contains { team in
            event.homeTeam.localizedCaseInsensitiveContains(team) ||
            event.awayTeam.localizedCaseInsensitiveContains(team) ||
            event.homeFullName.localizedCaseInsensitiveContains(team) ||
            event.awayFullName.localizedCaseInsensitiveContains(team)
        }
    }

    // MARK: - Sleep Timer & Screen Awake

    private func applyIdleTimer() {
        #if os(iOS)
        UIApplication.shared.isIdleTimerDisabled = keepScreenAwake && (activeChannel != nil || isMultiViewPresented)
        #endif
    }

    private func configureSleepTimer() {
        sleepTask?.cancel()
        guard sleepTimer != .off else {
            sleepTimerEndsAt = nil
            return
        }
        let seconds = TimeInterval(sleepTimer.rawValue * 60)
        sleepTimerEndsAt = Date().addingTimeInterval(seconds)
        sleepTask = Task {
            try? await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
            guard !Task.isCancelled else { return }
            await MainActor.run {
                self.activeChannel = nil
                self.secondaryChannel = nil
                self.multiViewChannels = [nil, nil, nil, nil]
                self.isPlayerExpanded = false
                self.isInAppPiP = false
                self.isMultiViewPresented = false
                self.sleepTimer = .off
            }
        }
    }

    // MARK: - JSON Backup & Restore

    func exportBackupData() -> Data {
        let payload = AppBackupPayload(
            playlists: playlists,
            favoriteChannelIDs: Array(favoriteChannelIDs),
            pinnedTeams: Array(pinnedTeams),
            manualChannelOverrides: manualChannelOverrides,
            hideScores: hideScores,
            selectedRegions: Array(selectedRegions),
            keepUnlabeledAndSports: keepUnlabeledAndSports,
            pinnedCategories: Array(pinnedCategories),
            hiddenCategories: Array(hiddenCategories),
            cleanChannelNames: cleanChannelNames,
            bufferPreset: bufferPreset,
            minimizeStalling: minimizeStalling,
            bufferWhilePaused: bufferWhilePaused,
            autoReconnectSeconds: autoReconnectSeconds,
            defaultAspectMode: defaultAspectMode,
            keepScreenAwake: keepScreenAwake,
            externalPlayer: externalPlayer,
            qualityPriorityEnabled: qualityPriorityEnabled,
            scoreRefreshInterval: scoreRefreshInterval,
            playlistRefreshInterval: playlistRefreshInterval,
            defaultSportCategory: defaultSportCategory.rawValue,
            favoriteLeagues: favoriteLeagues,
            hiddenLeagues: Array(hiddenLeagues),
            appTheme: appTheme,
            cardGradientStyle: cardGradientStyle,
            useLocalCastRelay: useLocalCastRelay,
            excludedTitles: excludedTitles,
            manualNetworkOverrides: manualNetworkOverrides
        )
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return (try? encoder.encode(payload)) ?? Data()
    }

    func importBackupData(_ data: Data) throws {
        let payload = try JSONDecoder().decode(AppBackupPayload.self, from: data)
        playlists = payload.playlists
        favoriteChannelIDs = Set(payload.favoriteChannelIDs)
        pinnedTeams = Set(payload.pinnedTeams)
        manualChannelOverrides = payload.manualChannelOverrides
        hideScores = payload.hideScores
        selectedRegions = Set(payload.selectedRegions)
        keepUnlabeledAndSports = payload.keepUnlabeledAndSports
        pinnedCategories = Set(payload.pinnedCategories)
        hiddenCategories = Set(payload.hiddenCategories)
        cleanChannelNames = payload.cleanChannelNames
        bufferPreset = payload.bufferPreset
        minimizeStalling = payload.minimizeStalling
        bufferWhilePaused = payload.bufferWhilePaused
        autoReconnectSeconds = payload.autoReconnectSeconds
        defaultAspectMode = payload.defaultAspectMode
        keepScreenAwake = payload.keepScreenAwake
        externalPlayer = payload.externalPlayer
        qualityPriorityEnabled = payload.qualityPriorityEnabled
        scoreRefreshInterval = payload.scoreRefreshInterval
        playlistRefreshInterval = payload.playlistRefreshInterval
        defaultSportCategory = SportCategory(rawValue: payload.defaultSportCategory) ?? .soccer
        favoriteLeagues = payload.favoriteLeagues
        hiddenLeagues = Set(payload.hiddenLeagues)
        if let theme = payload.appTheme { appTheme = theme }
        if let grad = payload.cardGradientStyle { cardGradientStyle = grad }
        if let relay = payload.useLocalCastRelay { useLocalCastRelay = relay }
        if let excl = payload.excludedTitles { excludedTitles = excl }
        if let netOv = payload.manualNetworkOverrides { manualNetworkOverrides = netOv }
        pinnedTeamsOrder = Array(pinnedTeams).sorted()
    }

    // MARK: - Persistence Helpers

    private func saveCodable<T: Encodable>(_ value: T, key: String) {
        if let data = try? JSONEncoder().encode(value) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }

    private func loadCodable<T: Decodable>(_ type: T.Type, key: String) -> T? {
        guard let data = UserDefaults.standard.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }

    private func loadPersistedState() {
        let ud = UserDefaults.standard
        if let saved = loadCodable([PlaylistConfig].self, key: "playlists") { playlists = saved }
        if let favs = ud.array(forKey: "favoriteChannelIDs") as? [String] { favoriteChannelIDs = Set(favs) }
        if let recents = ud.array(forKey: "recentChannelIDs") as? [String] { recentChannelIDs = recents }
        if let pinnedCats = ud.array(forKey: "pinnedCategories") as? [String] { pinnedCategories = Set(pinnedCats) }
        if let hiddenCats = ud.array(forKey: "hiddenCategories") as? [String] { hiddenCategories = Set(hiddenCats) }
        if let sortRaw = ud.string(forKey: "categorySortMode"), let mode = CategorySortMode(rawValue: sortRaw) {
            categorySortMode = mode
        }
        if let themeRaw = ud.string(forKey: "appTheme"), let theme = AppTheme(rawValue: themeRaw) {
            appTheme = theme
        }
        if let gradRaw = ud.string(forKey: "cardGradientStyle"), let style = CardGradientStyle(rawValue: gradRaw) {
            cardGradientStyle = style
        }
        if let regions = loadCodable([RegionFilter].self, key: "selectedRegions") {
            selectedRegions = Set(regions)
        } else {
            selectedRegions = [.us, .uk, .ca, .english, .es]
        }
        if ud.object(forKey: "keepUnlabeledAndSports") != nil { keepUnlabeledAndSports = ud.bool(forKey: "keepUnlabeledAndSports") }
        if ud.object(forKey: "cleanChannelNames") != nil { cleanChannelNames = ud.bool(forKey: "cleanChannelNames") }

        if ud.object(forKey: "bufferPreset") != nil, let bp = BufferPreset(rawValue: ud.integer(forKey: "bufferPreset")) { bufferPreset = bp }
        if ud.object(forKey: "minimizeStalling") != nil { minimizeStalling = ud.bool(forKey: "minimizeStalling") }
        if ud.object(forKey: "bufferWhilePaused") != nil { bufferWhilePaused = ud.bool(forKey: "bufferWhilePaused") }
        if ud.object(forKey: "autoReconnectSeconds") != nil { autoReconnectSeconds = ud.integer(forKey: "autoReconnectSeconds") }
        if let aspectRaw = ud.string(forKey: "defaultAspectMode"), let aspect = VideoAspectMode(rawValue: aspectRaw) { defaultAspectMode = aspect }
        if ud.object(forKey: "keepScreenAwake") != nil { keepScreenAwake = ud.bool(forKey: "keepScreenAwake") }
        if let extRaw = ud.string(forKey: "externalPlayer"), let ext = ExternalPlayerApp(rawValue: extRaw) { externalPlayer = ext }
        useLocalCastRelay = ud.bool(forKey: "useLocalCastRelay")

        if ud.object(forKey: "playlistRefreshInterval") != nil, let pri = PlaylistRefreshInterval(rawValue: ud.integer(forKey: "playlistRefreshInterval")) {
            playlistRefreshInterval = pri
        }
        let ts = ud.double(forKey: "lastPlaylistRefreshDate")
        if ts > 0 { lastPlaylistRefreshDate = Date(timeIntervalSince1970: ts) }

        if let pinned = ud.array(forKey: "pinnedTeams") as? [String] { pinnedTeams = Set(pinned) }
        if let overrides = ud.dictionary(forKey: "manualChannelOverrides") as? [String: String] { manualChannelOverrides = overrides }
        hideScores = ud.bool(forKey: "hideScores")
        if ud.object(forKey: "qualityPriorityEnabled") != nil { qualityPriorityEnabled = ud.bool(forKey: "qualityPriorityEnabled") }
        if ud.object(forKey: "scoreRefreshInterval") != nil, let sri = ScoreRefreshInterval(rawValue: ud.integer(forKey: "scoreRefreshInterval")) {
            scoreRefreshInterval = sri
        }
        if let catRaw = ud.string(forKey: "defaultSportCategory"), let cat = SportCategory(rawValue: catRaw) {
            defaultSportCategory = cat
        }
        if let favLeagues = loadCodable([SportLeague].self, key: "favoriteLeagues") { favoriteLeagues = favLeagues }
        if let hidLeagues = loadCodable([SportLeague].self, key: "hiddenLeagues") { hiddenLeagues = Set(hidLeagues) }
        if let alerts = ud.array(forKey: "scheduledAlertEventIDs") as? [String] { scheduledAlertEventIDs = Set(alerts) }
        if let order = ud.array(forKey: "pinnedTeamsOrder") as? [String] {
            pinnedTeamsOrder = order.filter { pinnedTeams.contains($0) }
            for t in pinnedTeams where !pinnedTeamsOrder.contains(t) { pinnedTeamsOrder.append(t) }
        } else {
            pinnedTeamsOrder = Array(pinnedTeams).sorted()
        }
        if let excl = ud.array(forKey: "excludedTitles") as? [String] { excludedTitles = excl }
        if let netOv = ud.dictionary(forKey: "manualNetworkOverrides") as? [String: String] { manualNetworkOverrides = netOv }
        if let tLogos = ud.dictionary(forKey: "teamLogoCache") as? [String: String] { teamLogoCache = tLogos }
        if let tLeagues = ud.dictionary(forKey: "teamLeagueCache") as? [String: String] { teamLeagueCache = tLeagues }
    }
}
FS_EOF

cat << 'FS_EOF' > "Sources/PlayerView.swift"
import SwiftUI
import UIKit
import AVKit
import AVFoundation
import CoreMedia

// MARK: - AirPlay Route Picker Button

struct AirPlayRoutePickerButton: UIViewRepresentable {
    var accent: UIColor = UIColor(red: 0.16, green: 0.80, blue: 0.44, alpha: 1.0)

    func makeUIView(context: Context) -> AVRoutePickerView {
        let picker = AVRoutePickerView()
        picker.activeTintColor = accent
        picker.tintColor = .white
        picker.prioritizesVideoDevices = true
        return picker
    }

    func updateUIView(_ uiView: AVRoutePickerView, context: Context) {
        uiView.activeTintColor = accent
    }
}

// MARK: - Persistent AVPlayerLayer Container View

final class PiPPlayerContainerView: UIView {
    override class var layerClass: AnyClass {
        AVPlayerLayer.self
    }

    var playerLayer: AVPlayerLayer {
        layer as! AVPlayerLayer
    }
}

// MARK: - Single Shared Persistent AVPlayer Session (Zero Cut / Zero Re-Buffer Across Fullscreen, In-App PiP & Inline)

@MainActor
final class PlaybackController: NSObject, ObservableObject, AVPictureInPictureControllerDelegate {
    static let shared = PlaybackController()

    let player: AVPlayer = AVPlayer()
    let playerView: PiPPlayerContainerView = PiPPlayerContainerView()
    private var pipController: AVPictureInPictureController?

    @Published private(set) var currentChannelID: String?
    @Published var isPaused: Bool = false
    @Published var isMuted: Bool = false {
        didSet { player.isMuted = isMuted }
    }
    @Published var aspectMode: VideoAspectMode = .fit {
        didSet { applyAspectMode() }
    }
    @Published private(set) var statusMessage: String? = nil
    @Published private(set) var isSystemPiPActive: Bool = false
    @Published private(set) var techInfo: StreamTechInfo = StreamTechInfo()
    @Published private(set) var audioTracks: [PlayerTrack] = []
    @Published private(set) var subtitleTracks: [PlayerTrack] = []
    @Published var selectedAudioTrackID: String? {
        didSet { applySelectedTracks() }
    }
    @Published var selectedSubtitleTrackID: String? {
        didSet { applySelectedTracks() }
    }

    var onRestorePlayerUI: (() -> Void)?

    private var audibleGroup: AVMediaSelectionGroup?
    private var legibleGroup: AVMediaSelectionGroup?
    private var stallTimer: Timer?
    private var stallElapsed: Int = 0
    private var lastURL: URL?
    private var lastUserAgent: String = ""
    private var lastBufferSeconds: Double = 10
    private var lastMinimizeStalling: Bool = true
    private var lastBufferWhilePaused: Bool = true
    private var lastAutoReconnectSeconds: Int = 8

    private override init() {
        super.init()
        playerView.backgroundColor = .black
        playerView.playerLayer.player = player
        playerView.playerLayer.videoGravity = .resizeAspect

        if AVPictureInPictureController.isPictureInPictureSupported() {
            let pip = AVPictureInPictureController(playerLayer: playerView.playerLayer)
            pip?.delegate = self
            pip?.canStartPictureInPictureAutomaticallyFromInline = true
            self.pipController = pip
        }

        // Carry live video (including In-App PiP!) out into System PiP automatically when leaving the app
        NotificationCenter.default.addObserver(
            forName: UIApplication.willResignActiveNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.startSystemPiPForBackgroundIfNeeded()
            }
        }
    }

    func startSystemPiPForBackgroundIfNeeded() {
        guard currentChannelID != nil, !isPaused, player.currentItem != nil else { return }
        guard let pip = pipController, !pip.isPictureInPictureActive else { return }
        if pip.isPictureInPicturePossible {
            pip.startPictureInPicture()
        }
    }

    func load(
        channel: Channel,
        bufferSeconds: Double,
        minimizeStalling: Bool,
        bufferWhilePaused: Bool,
        autoReconnectSeconds: Int,
        aspectMode: VideoAspectMode,
        forceReload: Bool = false
    ) {
        if !forceReload && currentChannelID == channel.id && player.currentItem != nil {
            if !isPaused { player.play() }
            return
        }

        currentChannelID = channel.id
        lastURL = channel.streamURL
        lastUserAgent = channel.userAgent ?? ""
        lastBufferSeconds = bufferSeconds
        lastMinimizeStalling = minimizeStalling
        lastBufferWhilePaused = bufferWhilePaused
        lastAutoReconnectSeconds = autoReconnectSeconds
        self.aspectMode = aspectMode

        stallTimer?.invalidate()
        stallElapsed = 0
        isPaused = false
        selectedAudioTrackID = nil
        selectedSubtitleTrackID = nil
        techInfo = StreamTechInfo()
        statusMessage = "Buffering..."

        var options: [String: Any] = [:]
        if !lastUserAgent.isEmpty {
            options["AVURLAssetHTTPHeaderFieldsKey"] = ["User-Agent": lastUserAgent]
        }
        let asset = AVURLAsset(url: channel.streamURL, options: options)
        let item = AVPlayerItem(asset: asset)
        item.preferredForwardBufferDuration = bufferSeconds
        item.canUseNetworkResourcesForLiveStreamingWhilePaused = bufferWhilePaused

        player.automaticallyWaitsToMinimizeStalling = minimizeStalling
        player.isMuted = isMuted
        player.replaceCurrentItem(with: item)
        player.play()

        inspectTracksAndTech(for: asset, channelID: channel.id)
        startStallMonitor(url: channel.streamURL, options: options)
    }

    func reconnect() {
        guard let url = lastURL else { return }
        stallTimer?.invalidate()
        stallElapsed = 0
        statusMessage = "Reconnecting..."
        var options: [String: Any] = [:]
        if !lastUserAgent.isEmpty {
            options["AVURLAssetHTTPHeaderFieldsKey"] = ["User-Agent": lastUserAgent]
        }
        let asset = AVURLAsset(url: url, options: options)
        let item = AVPlayerItem(asset: asset)
        item.preferredForwardBufferDuration = lastBufferSeconds
        item.canUseNetworkResourcesForLiveStreamingWhilePaused = lastBufferWhilePaused
        player.replaceCurrentItem(with: item)
        player.play()
        isPaused = false
        startStallMonitor(url: url, options: options)
    }

    func togglePlayPause() {
        isPaused.toggle()
        if isPaused {
            player.pause()
        } else {
            player.play()
        }
    }

    func seekBy(seconds: Double) {
        let current = player.currentTime()
        guard current.isNumeric else { return }
        let targetSec = max(0, CMTimeGetSeconds(current) + seconds)
        player.seek(to: CMTime(seconds: targetSec, preferredTimescale: 600))
    }

    func setAspectMode(_ mode: VideoAspectMode) {
        aspectMode = mode
    }

    private func applyAspectMode() {
        switch aspectMode {
        case .fit: playerView.playerLayer.videoGravity = .resizeAspect
        case .fill: playerView.playerLayer.videoGravity = .resizeAspectFill
        case .wide16x9: playerView.playerLayer.videoGravity = .resize
        }
    }

    func toggleSystemPiP() {
        guard let pip = pipController else { return }
        if pip.isPictureInPictureActive {
            pip.stopPictureInPicture()
        } else if pip.isPictureInPicturePossible {
            pip.startPictureInPicture()
        } else {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
                guard let pip = self?.pipController, pip.isPictureInPicturePossible, !pip.isPictureInPictureActive else { return }
                pip.startPictureInPicture()
            }
        }
    }

    func stopSystemPiP() {
        if pipController?.isPictureInPictureActive == true {
            pipController?.stopPictureInPicture()
        }
    }

    func stop() {
        stallTimer?.invalidate()
        stallTimer = nil
        stopSystemPiP()
        player.pause()
        player.replaceCurrentItem(with: nil)
        currentChannelID = nil
        statusMessage = nil
        isPaused = false
        techInfo = StreamTechInfo()
    }

    private func inspectTracksAndTech(for asset: AVURLAsset, channelID: String) {
        Task { [weak self] in
            let audioGroup = try? await asset.loadMediaSelectionGroup(for: .audible)
            let subGroup = try? await asset.loadMediaSelectionGroup(for: .legible)

            var info = StreamTechInfo()
            if let vTrack = (try? await asset.loadTracks(withMediaType: .video))?.first {
                if let size = try? await vTrack.load(.naturalSize) {
                    let h = max(abs(size.height), abs(size.width) * 9.0 / 16.0)
                    if h >= 2000 { info.resolution = "4K" }
                    else if h >= 1000 { info.resolution = "FHD" }
                    else if h >= 700 { info.resolution = "HD" }
                    else if h > 0 { info.resolution = "SD" }
                }
                if let fps = try? await vTrack.load(.nominalFrameRate), fps > 1 {
                    info.fps = "\(Int(round(fps))) FPS"
                }
                if let descs = try? await vTrack.load(.formatDescriptions), let first = descs.first {
                    let sub = CMFormatDescriptionGetMediaSubType(first)
                    if sub == kCMVideoCodecType_HEVC || sub == kCMVideoCodecType_HEVCWithAlpha {
                        info.videoCodec = "HEVC"
                    } else if sub == kCMVideoCodecType_H264 {
                        info.videoCodec = "H.264"
                    }
                }
            }
            if let aTrack = (try? await asset.loadTracks(withMediaType: .audio))?.first,
               let descs = try? await aTrack.load(.formatDescriptions), let first = descs.first {
                let sub = CMFormatDescriptionGetMediaSubType(first)
                if sub == kAudioFormatMPEG4AAC { info.audioCodec = "AAC" }
                else if sub == kAudioFormatAC3 { info.audioCodec = "AC3" }
                else if sub == kAudioFormatEnhancedAC3 { info.audioCodec = "EAC3" }
                if let asbd = CMAudioFormatDescriptionGetStreamBasicDescription(first)?.pointee {
                    if asbd.mChannelsPerFrame >= 6 { info.audioChannels = "5.1" }
                    else if asbd.mChannelsPerFrame == 2 { info.audioChannels = "Stereo" }
                }
            }

            await MainActor.run {
                guard let self, self.currentChannelID == channelID else { return }
                self.audibleGroup = audioGroup
                self.legibleGroup = subGroup
                self.audioTracks = (audioGroup?.options ?? []).enumerated().map { idx, opt in
                    PlayerTrack(id: "av-a-\(idx)", index: Int32(idx), name: opt.displayName)
                }
                self.subtitleTracks = (subGroup?.options ?? []).enumerated().map { idx, opt in
                    PlayerTrack(id: "av-s-\(idx)", index: Int32(idx), name: opt.displayName)
                }
                self.techInfo = info
            }
        }
    }

    private func startStallMonitor(url: URL, options: [String: Any]) {
        guard lastAutoReconnectSeconds > 0 else { return }
        stallTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self, let currentItem = self.player.currentItem else { return }
                if self.isPaused { return }
                if currentItem.status == .failed {
                    self.stallElapsed += 2
                } else if self.player.timeControlStatus == .waitingToPlayAtSpecifiedRate {
                    self.stallElapsed += 1
                } else if self.player.timeControlStatus == .playing {
                    self.stallElapsed = 0
                    if self.statusMessage != nil { self.statusMessage = nil }
                    return
                }
                if self.stallElapsed >= self.lastAutoReconnectSeconds {
                    self.stallElapsed = 0
                    self.statusMessage = "Reconnecting..."
                    let freshAsset = AVURLAsset(url: url, options: options)
                    let freshItem = AVPlayerItem(asset: freshAsset)
                    freshItem.preferredForwardBufferDuration = self.lastBufferSeconds
                    freshItem.canUseNetworkResourcesForLiveStreamingWhilePaused = self.lastBufferWhilePaused
                    self.player.replaceCurrentItem(with: freshItem)
                    self.player.play()
                }
            }
        }
    }

    private func applySelectedTracks() {
        guard let item = player.currentItem else { return }
        if let group = audibleGroup, let audioID = selectedAudioTrackID,
           let idxStr = audioID.split(separator: "-").last,
           let idx = Int(idxStr), idx < group.options.count {
            item.select(group.options[idx], in: group)
        }
        if let group = legibleGroup {
            if let subID = selectedSubtitleTrackID,
               let idxStr = subID.split(separator: "-").last,
               let idx = Int(idxStr), idx < group.options.count {
                item.select(group.options[idx], in: group)
            } else {
                item.select(nil, in: group)
            }
        }
    }

    // MARK: - AVPictureInPictureControllerDelegate

    nonisolated func pictureInPictureControllerWillStartPictureInPicture(_ pictureInPictureController: AVPictureInPictureController) {
        Task { @MainActor in
            self.isSystemPiPActive = true
        }
    }

    nonisolated func pictureInPictureControllerDidStopPictureInPicture(_ pictureInPictureController: AVPictureInPictureController) {
        Task { @MainActor in
            self.isSystemPiPActive = false
        }
    }

    nonisolated func pictureInPictureController(
        _ pictureInPictureController: AVPictureInPictureController,
        restoreUserInterfaceForPictureInPictureStopWithCompletionHandler completionHandler: @escaping (Bool) -> Void
    ) {
        Task { @MainActor in
            self.isSystemPiPActive = false
            self.onRestorePlayerUI?()
            completionHandler(true)
        }
    }
}

// MARK: - Persistent Video Host (Reparents the ONE Live AVPlayerLayer — Zero Cut, Zero Re-Buffer!)

struct PersistentVideoHostView: UIViewRepresentable {
    var aspectMode: VideoAspectMode = .fit

    func makeUIView(context: Context) -> UIView {
        let host = UIView()
        host.backgroundColor = .black
        host.clipsToBounds = true
        attachSharedPlayer(to: host)
        return host
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        attachSharedPlayer(to: uiView)
        switch aspectMode {
        case .fit: PlaybackController.shared.playerView.playerLayer.videoGravity = .resizeAspect
        case .fill: PlaybackController.shared.playerView.playerLayer.videoGravity = .resizeAspectFill
        case .wide16x9: PlaybackController.shared.playerView.playerLayer.videoGravity = .resize
        }
    }

    private func attachSharedPlayer(to host: UIView) {
        let pv = PlaybackController.shared.playerView
        if pv.superview !== host {
            pv.removeFromSuperview()
            pv.translatesAutoresizingMaskIntoConstraints = false
            host.addSubview(pv)
            NSLayoutConstraint.activate([
                pv.leadingAnchor.constraint(equalTo: host.leadingAnchor),
                pv.trailingAnchor.constraint(equalTo: host.trailingAnchor),
                pv.topAnchor.constraint(equalTo: host.topAnchor),
                pv.bottomAnchor.constraint(equalTo: host.bottomAnchor)
            ])
        }
    }
}

// MARK: - Nuvio-Style Fullscreen Player Overlay (Zero-Crowding, Screen Lock, Bottom Full-Width Title & Utility Strip)

struct PlayerView: View {
    @EnvironmentObject var appState: AppState
    @ObservedObject private var playback = PlaybackController.shared
    @ObservedObject private var castManager = CastManager.shared
    let channel: Channel

    @State private var showControls: Bool = true
    @State private var isScreenLocked: Bool = false
    @State private var showTracksSheet: Bool = false
    @State private var showFeedsSheet: Bool = false

    private var primaryQualityTag: String? {
        let badges = playback.techInfo.badges(fallbackChannelName: channel.name)
        return badges.first
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            PersistentVideoHostView(aspectMode: playback.aspectMode)
                .ignoresSafeArea()
                .contentShape(Rectangle())
                .onTapGesture {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        showControls.toggle()
                    }
                }

            if showControls {
                if isScreenLocked {
                    // Screen Locked State — floating unlock button only
                    VStack {
                        HStack {
                            Spacer()
                            Button {
                                HapticsManager.light()
                                isScreenLocked = false
                            } label: {
                                HStack(spacing: 6) {
                                    Image(systemName: "lock.fill")
                                        .font(.system(size: 14, weight: .bold))
                                    Text("Unlock")
                                        .font(.system(size: 13, weight: .semibold))
                                }
                                .foregroundStyle(.white)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 9)
                                .background(Color.black.opacity(0.68), in: Capsule())
                                .overlay(Capsule().stroke(Color.white.opacity(0.25), lineWidth: 1))
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.horizontal, 18)
                        .padding(.top, 16)
                        Spacer()
                    }
                } else {
                    VStack(spacing: 0) {
                        // Top-Right Minimal 3-Button Cluster (Multi-View, Screen Lock, Back/Minimize)
                        HStack(spacing: 14) {
                            Spacer()

                            Button {
                                HapticsManager.light()
                                appState.isPlayerExpanded = false
                                appState.isInAppPiP = false
                                appState.isMultiViewPresented = true
                            } label: {
                                Image(systemName: "rectangle.split.2x2")
                                    .font(.system(size: 17, weight: .semibold))
                                    .foregroundStyle(.white)
                                    .frame(width: 38, height: 38)
                                    .background(Color.black.opacity(0.45), in: Circle())
                            }
                            .buttonStyle(.plain)

                            Button {
                                HapticsManager.light()
                                isScreenLocked = true
                            } label: {
                                Image(systemName: "lock.fill")
                                    .font(.system(size: 17, weight: .semibold))
                                    .foregroundStyle(.white)
                                    .frame(width: 38, height: 38)
                                    .background(Color.black.opacity(0.45), in: Circle())
                            }
                            .buttonStyle(.plain)

                            Button {
                                HapticsManager.light()
                                withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
                                    appState.isInAppPiP = true
                                    appState.isPlayerExpanded = false
                                }
                            } label: {
                                Image(systemName: "arrow.left")
                                    .font(.system(size: 18, weight: .bold))
                                    .foregroundStyle(.white)
                                    .frame(width: 38, height: 38)
                                    .background(Color.black.opacity(0.45), in: Circle())
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.horizontal, 16)
                        .padding(.top, 14)
                        .padding(.bottom, 10)
                        .background(
                            LinearGradient(colors: [Color.black.opacity(0.72), Color.clear], startPoint: .top, endPoint: .bottom)
                        )

                        Spacer()

                        // Center Playback Controls (-10s / Large Pause-Play / +10s)
                        HStack(spacing: 42) {
                            Button {
                                playback.seekBy(seconds: -10)
                            } label: {
                                Image(systemName: "gobackward.10")
                                    .font(.system(size: 26, weight: .semibold))
                                    .foregroundStyle(.white)
                                    .frame(width: 52, height: 52)
                                    .background(Color.black.opacity(0.38), in: Circle())
                            }
                            .buttonStyle(.plain)

                            Button {
                                playback.togglePlayPause()
                            } label: {
                                Image(systemName: playback.isPaused ? "play.fill" : "pause.fill")
                                    .font(.system(size: 34, weight: .bold))
                                    .foregroundStyle(.white)
                                    .frame(width: 70, height: 70)
                                    .background(Color.black.opacity(0.45), in: Circle())
                            }
                            .buttonStyle(.plain)

                            Button {
                                playback.seekBy(seconds: 10)
                            } label: {
                                Image(systemName: "goforward.10")
                                    .font(.system(size: 26, weight: .semibold))
                                    .foregroundStyle(.white)
                                    .frame(width: 52, height: 52)
                                    .background(Color.black.opacity(0.38), in: Circle())
                            }
                            .buttonStyle(.plain)
                        }

                        Spacer()

                        // Nuvio Bottom Stack: Full-Width Channel Title + Sleek Live Bar + Single-Row Utility Icons
                        VStack(alignment: .leading, spacing: 10) {
                            // Full-width channel name + quality tag + optional event/buffering subtitle
                            VStack(alignment: .leading, spacing: 3) {
                                HStack(alignment: .firstTextBaseline, spacing: 8) {
                                    Text(appState.displayName(for: channel).uppercased())
                                        .font(NuvioTypography.playerTitle)
                                        .foregroundStyle(.white)
                                        .lineLimit(1)

                                    if let tag = primaryQualityTag {
                                        Text(tag)
                                            .font(.system(size: 11, weight: .heavy))
                                            .tracking(1.0)
                                            .foregroundStyle(Color.white.opacity(0.9))
                                    }
                                }

                                HStack(spacing: 8) {
                                    if let ev = appState.activeEvent {
                                        Text("\(ev.awayTeam) vs \(ev.homeTeam)")
                                            .font(.system(size: 13, weight: .semibold))
                                            .foregroundStyle(appState.appTheme.secondaryAccent)
                                            .lineLimit(1)
                                    }
                                    if let statusMessage = playback.statusMessage {
                                        Text("• \(statusMessage)")
                                            .font(.system(size: 12, weight: .bold))
                                            .foregroundStyle(appState.appTheme.secondaryAccent)
                                    }
                                }
                            }

                            // Sleek Edge-to-Edge Live Progress Bar
                            Capsule()
                                .fill(Color.white.opacity(0.28))
                                .frame(height: 4)
                                .overlay(alignment: .leading) {
                                    Capsule()
                                        .fill(Color.white)
                                        .frame(height: 4)
                                }

                            // Single-Row Nuvio Utility Icon Strip + LIVE Indicator
                            HStack(spacing: 14) {
                                // CC / Subtitles & Audio
                                Button {
                                    showTracksSheet = true
                                } label: {
                                    Image(systemName: "captions.bubble")
                                        .font(.system(size: 18, weight: .semibold))
                                        .foregroundStyle(.white)
                                }
                                .buttonStyle(.plain)

                                // Mute / Audio
                                Button {
                                    playback.isMuted.toggle()
                                } label: {
                                    Image(systemName: playback.isMuted ? "speaker.slash.fill" : "speaker.wave.2.fill")
                                        .font(.system(size: 18, weight: .semibold))
                                        .foregroundStyle(playback.isMuted ? FjordTheme.liveRed : Color.white)
                                }
                                .buttonStyle(.plain)

                                // Backup Feeds (compact icon + count badge, never wraps!)
                                if appState.activeEventFeeds.count > 1 {
                                    Button {
                                        HapticsManager.light()
                                        showFeedsSheet = true
                                    } label: {
                                        HStack(spacing: 3) {
                                            Image(systemName: "antenna.radiowaves.left.and.right")
                                                .font(.system(size: 15, weight: .bold))
                                            Text("\(appState.activeEventFeeds.count)")
                                                .font(.system(size: 11, weight: .heavy).monospacedDigit())
                                        }
                                        .foregroundStyle(FjordTheme.matchGreen)
                                    }
                                    .buttonStyle(.plain)
                                }

                                // In-App Floating PiP
                                Button {
                                    HapticsManager.light()
                                    withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
                                        appState.isInAppPiP = true
                                        appState.isPlayerExpanded = false
                                    }
                                } label: {
                                    Image(systemName: "rectangle.inset.bottomright.filled")
                                        .font(.system(size: 18, weight: .semibold))
                                        .foregroundStyle(.white)
                                }
                                .buttonStyle(.plain)

                                // System PiP
                                Button {
                                    HapticsManager.light()
                                    playback.toggleSystemPiP()
                                } label: {
                                    Image(systemName: playback.isSystemPiPActive ? "pip.exit" : "pip.enter")
                                        .font(.system(size: 18, weight: .semibold))
                                        .foregroundStyle(playback.isSystemPiPActive ? appState.appTheme.accentColor : Color.white)
                                }
                                .buttonStyle(.plain)

                                // Aspect Ratio
                                Button {
                                    let all = VideoAspectMode.allCases
                                    if let idx = all.firstIndex(of: playback.aspectMode) {
                                        playback.aspectMode = all[(idx + 1) % all.count]
                                        appState.showToast("Aspect: \(playback.aspectMode.rawValue)")
                                    }
                                } label: {
                                    Image(systemName: "aspectratio")
                                        .font(.system(size: 18, weight: .semibold))
                                        .foregroundStyle(.white)
                                }
                                .buttonStyle(.plain)

                                // Chromecast
                                CastRouteButton(tint: castManager.isConnected ? UIColor(appState.appTheme.accentColor) : .white)
                                    .frame(width: 24, height: 24)

                                // AirPlay
                                AirPlayRoutePickerButton(accent: UIColor(appState.appTheme.accentColor))
                                    .frame(width: 24, height: 24)

                                // More / Reconnect / External Players
                                Menu {
                                    Button {
                                        playback.reconnect()
                                    } label: {
                                        Label("Reconnect Stream", systemImage: "arrow.clockwise")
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
                                    Image(systemName: "wrench.and.screwdriver")
                                        .font(.system(size: 16, weight: .semibold))
                                        .foregroundStyle(.white)
                                }

                                Spacer(minLength: 4)

                                // Right LIVE Indicator
                                HStack(spacing: 5) {
                                    Circle().fill(FjordTheme.liveRed).frame(width: 7, height: 7)
                                    Text("LIVE")
                                        .font(.system(size: 13, weight: .bold).monospacedDigit())
                                        .foregroundStyle(.white)
                                }
                            }
                            .padding(.top, 2)
                        }
                        .padding(.horizontal, 18)
                        .padding(.top, 16)
                        .padding(.bottom, 18)
                        .background(
                            LinearGradient(colors: [Color.clear, Color.black.opacity(0.86)], startPoint: .top, endPoint: .bottom)
                        )
                    }
                }
            }
        }
        .gesture(
            DragGesture(minimumDistance: 40)
                .onEnded { value in
                    if !isScreenLocked && value.translation.height > 80 {
                        HapticsManager.light()
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
                            appState.isInAppPiP = true
                            appState.isPlayerExpanded = false
                        }
                    }
                }
        )
        .onAppear {
            playback.onRestorePlayerUI = {
                appState.isInAppPiP = false
                appState.isPlayerExpanded = true
            }
        }
        .sheet(isPresented: $showTracksSheet) {
            TrackSelectionSheet(
                audioTracks: playback.audioTracks,
                subtitleTracks: playback.subtitleTracks,
                selectedAudioID: $playback.selectedAudioTrackID,
                selectedSubtitleID: $playback.selectedSubtitleTrackID
            )
            .environmentObject(appState)
            .presentationDetents([.medium])
        }
        .sheet(isPresented: $showFeedsSheet) {
            BackupFeedsSheet(currentChannel: channel)
                .environmentObject(appState)
                .presentationDetents([.medium])
        }
    }
}

// MARK: - Draggable In-App Floating PiP Video Window (Uses Shared Persistent AVPlayer — Zero Cut, Zero Double PiP!)

struct InAppPiPOverlayView: View {
    @EnvironmentObject var appState: AppState
    @ObservedObject private var playback = PlaybackController.shared
    let channel: Channel

    @State private var showOverlayControls: Bool = true
    @State private var positionOffset: CGSize = .zero
    @GestureState private var dragDelta: CGSize = .zero

    var body: some View {
        let pipWidth: CGFloat = 224
        let pipHeight: CGFloat = 126

        ZStack {
            Color.black

            PersistentVideoHostView(aspectMode: .fill)

            if showOverlayControls && !playback.isSystemPiPActive {
                VStack {
                    HStack(spacing: 6) {
                        Text(appState.displayName(for: channel))
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                        Spacer()
                        Button {
                            HapticsManager.light()
                            appState.activeChannel = nil
                            appState.isInAppPiP = false
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(.white)
                                .frame(width: 24, height: 24)
                                .background(Color.black.opacity(0.6), in: Circle())
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(6)

                    Spacer()

                    HStack(spacing: 8) {
                        Button {
                            playback.togglePlayPause()
                        } label: {
                            Image(systemName: playback.isPaused ? "play.fill" : "pause.fill")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(.white)
                                .frame(width: 26, height: 26)
                                .background(Color.black.opacity(0.6), in: Circle())
                        }
                        .buttonStyle(.plain)

                        Button {
                            playback.isMuted.toggle()
                        } label: {
                            Image(systemName: playback.isMuted ? "speaker.slash.fill" : "speaker.wave.2.fill")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(.white)
                                .frame(width: 26, height: 26)
                                .background(Color.black.opacity(0.6), in: Circle())
                        }
                        .buttonStyle(.plain)

                        Spacer()

                        // Pop out to System iOS PiP
                        Button {
                            HapticsManager.light()
                            playback.toggleSystemPiP()
                        } label: {
                            Image(systemName: "pip.enter")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(.white)
                                .frame(width: 26, height: 26)
                                .background(Color.black.opacity(0.6), in: Circle())
                        }
                        .buttonStyle(.plain)

                        // Expand back to Fullscreen (Zero Buffer!)
                        Button {
                            HapticsManager.light()
                            withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
                                appState.isInAppPiP = false
                                appState.isPlayerExpanded = true
                            }
                        } label: {
                            Image(systemName: "arrow.up.left.and.arrow.down.right")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(.black)
                                .frame(width: 26, height: 26)
                                .background(Color.white.opacity(0.92), in: Circle())
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(6)
                }
                .background(
                    LinearGradient(
                        colors: [Color.black.opacity(0.55), Color.clear, Color.black.opacity(0.6)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
            }
        }
        .frame(width: pipWidth, height: pipHeight)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(appState.appTheme.accentColor, lineWidth: 1.6)
        )
        .shadow(color: Color.black.opacity(0.65), radius: 14, y: 6)
        // Hide visual box when System PiP is active so you NEVER see 2 PiP windows!
        .opacity(playback.isSystemPiPActive ? 0.01 : 1.0)
        .allowsHitTesting(!playback.isSystemPiPActive)
        .offset(
            x: positionOffset.width + dragDelta.width,
            y: positionOffset.height + dragDelta.height
        )
        .onTapGesture {
            withAnimation(.easeInOut(duration: 0.18)) {
                showOverlayControls.toggle()
            }
        }
        .gesture(
            DragGesture()
                .updating($dragDelta) { value, state, _ in
                    state = value.translation
                }
                .onEnded { value in
                    positionOffset.width += value.translation.width
                    positionOffset.height += value.translation.height
                    positionOffset.width = min(max(positionOffset.width, -160), 24)
                    positionOffset.height = min(max(positionOffset.height, -520), 20)
                }
        )
        .onAppear {
            playback.onRestorePlayerUI = {
                appState.isInAppPiP = false
                appState.isPlayerExpanded = true
            }
        }
    }
}

// MARK: - In-Player Backup Feeds Switcher Sheet

struct BackupFeedsSheet: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) private var dismiss
    let currentChannel: Channel

    var body: some View {
        NavigationStack {
            List {
                Section(appState.activeEvent.map { "\($0.awayTeam) vs \($0.homeTeam) Feeds" } ?? "Matched Feeds") {
                    ForEach(appState.activeEventFeeds) { feed in
                        let isCurrent = feed.id == currentChannel.id
                        Button {
                            HapticsManager.light()
                            appState.play(feed, expand: true, forEvent: appState.activeEvent)
                            dismiss()
                        } label: {
                            HStack(spacing: 10) {
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(appState.displayName(for: feed))
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(isCurrent ? appState.appTheme.accentColor : Color.white)
                                    HStack(spacing: 6) {
                                        Text(feed.group)
                                            .font(.caption2)
                                            .foregroundStyle(.secondary)
                                        ForEach(appState.qualityBadges(for: feed), id: \.self) { badge in
                                            Text(badge)
                                                .font(.system(size: 9, weight: .bold))
                                                .foregroundStyle(.white)
                                                .padding(.horizontal, 5)
                                                .padding(.vertical, 1)
                                                .background(appState.appTheme.accentColor.opacity(0.28), in: Capsule())
                                        }
                                    }
                                }
                                Spacer()
                                if isCurrent {
                                    Image(systemName: "waveform")
                                        .foregroundStyle(appState.appTheme.accentColor)
                                } else {
                                    Image(systemName: "play.circle.fill")
                                        .foregroundStyle(appState.appTheme.accentColor)
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Switch Backup Feed")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
        }
    }
}

// MARK: - Audio & Subtitle Track Sheet

struct TrackSelectionSheet: View {
    @EnvironmentObject var appState: AppState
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
                                        Image(systemName: "checkmark").foregroundStyle(appState.appTheme.accentColor)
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
                                Image(systemName: "checkmark").foregroundStyle(appState.appTheme.accentColor)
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
                                    Image(systemName: "checkmark").foregroundStyle(appState.appTheme.accentColor)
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

// MARK: - Standalone Lightweight AVPlayer Surface for 2-Screen & 4-Screen Quad Multi-View

struct MultiViewAVPlayerSurface: UIViewRepresentable {
    let channel: Channel
    let bufferSeconds: Double
    let isMuted: Bool
    let reloadToken: UUID

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> PiPPlayerContainerView {
        let view = PiPPlayerContainerView()
        view.backgroundColor = .black
        let av = AVPlayer()
        av.isMuted = isMuted
        view.playerLayer.player = av
        view.playerLayer.videoGravity = .resizeAspect
        context.coordinator.player = av
        context.coordinator.load(channel: channel, bufferSeconds: bufferSeconds, reloadToken: reloadToken)
        return view
    }

    func updateUIView(_ uiView: PiPPlayerContainerView, context: Context) {
        context.coordinator.player?.isMuted = isMuted
        if context.coordinator.lastChannelID != channel.id || context.coordinator.lastReloadToken != reloadToken {
            context.coordinator.load(channel: channel, bufferSeconds: bufferSeconds, reloadToken: reloadToken)
        }
    }

    static func dismantleUIView(_ uiView: PiPPlayerContainerView, coordinator: Coordinator) {
        coordinator.player?.pause()
        coordinator.player?.replaceCurrentItem(with: nil)
    }

    final class Coordinator {
        var player: AVPlayer?
        var lastChannelID: String?
        var lastReloadToken: UUID?

        func load(channel: Channel, bufferSeconds: Double, reloadToken: UUID) {
            lastChannelID = channel.id
            lastReloadToken = reloadToken
            var options: [String: Any] = [:]
            if let ua = channel.userAgent, !ua.isEmpty {
                options["AVURLAssetHTTPHeaderFieldsKey"] = ["User-Agent": ua]
            }
            let asset = AVURLAsset(url: channel.streamURL, options: options)
            let item = AVPlayerItem(asset: asset)
            item.preferredForwardBufferDuration = bufferSeconds
            player?.replaceCurrentItem(with: item)
            player?.play()
        }
    }
}

// MARK: - 2-Screen & 4-Screen Quad Multi-View Player (Pure Hardware-Decoded AVPlayer)

struct MultiViewPlayerView: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) private var dismiss
    @State private var isQuadMode: Bool = false
    @State private var focusedSlot: Int = 0
    @State private var pickerSlot: Int?
    @State private var searchText: String = ""
    @State private var searchResults: [Channel] = []
    @State private var reloadTokens: [UUID] = [UUID(), UUID(), UUID(), UUID()]

    var body: some View {
        GeometryReader { geo in
            let isLandscape = geo.size.width > geo.size.height

            ZStack {
                Color.black.ignoresSafeArea()

                VStack(spacing: 8) {
                    HStack(spacing: 10) {
                        Button {
                            appState.isMultiViewPresented = false
                            dismiss()
                        } label: {
                            Label("Close", systemImage: "xmark.circle.fill")
                                .font(.caption.bold())
                                .foregroundStyle(.white)
                                .padding(.horizontal, 11)
                                .padding(.vertical, 6)
                                .background(FjordTheme.cardElevated, in: Capsule())
                        }
                        .buttonStyle(.plain)

                        Spacer()

                        Text(isQuadMode ? "QUAD 4-SCREEN" : "DUAL 2-SCREEN")
                            .font(.caption2.bold())
                            .tracking(1.2)
                            .foregroundStyle(appState.appTheme.secondaryAccent)

                        Spacer()

                        Button {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                isQuadMode.toggle()
                                if !isQuadMode && focusedSlot > 1 { focusedSlot = 0 }
                            }
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: isQuadMode ? "rectangle.split.2x1.fill" : "rectangle.split.2x2.fill")
                                Text(isQuadMode ? "2x" : "4x")
                            }
                            .font(.caption.bold())
                            .foregroundStyle(.white)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(appState.appTheme.accentColor.opacity(0.85), in: Capsule())
                        }
                        .buttonStyle(.plain)

                        Button {
                            let temp = appState.multiViewChannels[0]
                            appState.multiViewChannels[0] = appState.multiViewChannels[1]
                            appState.multiViewChannels[1] = temp
                            appState.activeChannel = appState.multiViewChannels[0]
                            appState.secondaryChannel = appState.multiViewChannels[1]
                        } label: {
                            Image(systemName: "arrow.left.arrow.right")
                                .font(.caption.bold())
                                .foregroundStyle(.white)
                                .frame(width: 32, height: 32)
                                .background(FjordTheme.cardElevated, in: Circle())
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal)
                    .padding(.top, 8)

                    if isQuadMode {
                        VStack(spacing: 6) {
                            HStack(spacing: 6) {
                                slotView(slot: 0)
                                slotView(slot: 1)
                            }
                            HStack(spacing: 6) {
                                slotView(slot: 2)
                                slotView(slot: 3)
                            }
                        }
                        .padding(.horizontal, 6)
                        .padding(.bottom, 8)
                    } else if isLandscape {
                        HStack(spacing: 8) {
                            slotView(slot: 0)
                            slotView(slot: 1)
                        }
                        .padding(.horizontal, 8)
                        .padding(.bottom, 8)
                    } else {
                        VStack(spacing: 8) {
                            slotView(slot: 0)
                            slotView(slot: 1)
                        }
                        .padding(.horizontal, 8)
                        .padding(.bottom, 8)
                    }
                }
            }
        }
        .onAppear {
            PlaybackController.shared.player.pause()
            if appState.multiViewChannels[0] == nil {
                appState.multiViewChannels[0] = appState.activeChannel
            }
            if appState.multiViewChannels[1] == nil {
                appState.multiViewChannels[1] = appState.secondaryChannel
            }
            if appState.multiViewChannels[2] != nil || appState.multiViewChannels[3] != nil {
                isQuadMode = true
            }
        }
        .onDisappear {
            if appState.activeChannel != nil && !PlaybackController.shared.isPaused {
                PlaybackController.shared.player.play()
            }
        }
        .sheet(isPresented: Binding(get: { pickerSlot != nil }, set: { if !$0 { pickerSlot = nil } })) {
            NavigationStack {
                List(searchText.isEmpty ? Array(appState.filteredChannels.prefix(80)) : searchResults) { channel in
                    Button {
                        if let slot = pickerSlot, slot >= 0, slot < 4 {
                            appState.multiViewChannels[slot] = channel
                            if slot == 0 { appState.activeChannel = channel }
                            if slot == 1 { appState.secondaryChannel = channel }
                            reloadTokens[slot] = UUID()
                        }
                        pickerSlot = nil
                    } label: {
                        VStack(alignment: .leading) {
                            Text(appState.displayName(for: channel))
                                .foregroundStyle(.white)
                            Text(channel.group)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .searchable(text: $searchText, prompt: "Search channels...")
                .task(id: searchText) {
                    try? await Task.sleep(nanoseconds: 150_000_000)
                    searchResults = await appState.searchChannelsAsync(query: searchText, limit: 80)
                }
                .navigationTitle("Pick Screen \((pickerSlot ?? 0) + 1) Channel")
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") { pickerSlot = nil }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func slotView(slot: Int) -> some View {
        let channel = appState.multiViewChannels[slot]
        let isFocused = focusedSlot == slot
        ZStack(alignment: .topLeading) {
            Color.black

            if let channel {
                MultiViewAVPlayerSurface(
                    channel: channel,
                    bufferSeconds: Double(appState.bufferPreset.rawValue),
                    isMuted: !isFocused,
                    reloadToken: reloadTokens[slot]
                )
            } else {
                VStack(spacing: 8) {
                    Image(systemName: "plus.tv")
                        .font(isQuadMode ? .title2 : .largeTitle)
                        .foregroundStyle(appState.appTheme.accentColor)
                    Text("Pick Screen \(slot + 1)")
                        .font(.caption.bold())
                        .foregroundStyle(.white)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(Rectangle())
                .onTapGesture { pickerSlot = slot }
            }

            HStack(spacing: 4) {
                HStack(spacing: 4) {
                    Image(systemName: isFocused ? "speaker.wave.2.fill" : "speaker.slash.fill")
                        .font(.caption2)
                        .foregroundStyle(isFocused ? appState.appTheme.accentColor : Color.secondary)
                    Text(channel.map { appState.displayName(for: $0) } ?? "Screen \(slot + 1)")
                        .font(.caption2.bold())
                        .foregroundStyle(.white)
                        .lineLimit(1)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(.ultraThinMaterial, in: Capsule())

                Spacer()

                Button {
                    pickerSlot = slot
                } label: {
                    Text("Pick")
                        .font(.caption2.bold())
                        .foregroundStyle(.white)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(appState.appTheme.accentColor.opacity(0.85), in: Capsule())
                }
                .buttonStyle(.plain)
            }
            .padding(6)
        }
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(isFocused ? appState.appTheme.accentColor : FjordTheme.border, lineWidth: isFocused ? 2 : 1)
        )
        .onTapGesture {
            focusedSlot = slot
        }
    }
}
FS_EOF

cat << 'FS_EOF' > "Sources/SportsHubView.swift"
import SwiftUI

struct SportsHubView: View {
    @EnvironmentObject var appState: AppState

    @State private var subTab: SportsSubTab = .mySports
    @State private var allEventsSportFilter: AllEventsSportFilter = .all
    @State private var expandedAllLeagues: Set<SportLeague> = []
    @State private var selectedEvent: SportEvent?
    @State private var tableSheetLeague: SportLeague?
    @State private var showLeaguesSheet: Bool = false
    @State private var showPickTeamsSheet: Bool = false
    @State private var showFollowNameAlert: Bool = false
    @State private var showExcludeSheet: Bool = false
    @State private var newFollowName: String = ""
    @State private var assignNetworkTarget: SportsNetworkDefinition?
    @State private var networkFeedsTarget: (def: SportsNetworkDefinition, channels: [Channel])?
    @State private var inlineQuery: String = ""
    @State private var myHeroIndex: Int = 0
    @State private var allHeroIndex: Int = 0

    private var currentTimeString: String {
        let df = DateFormatter()
        df.dateFormat = "h:mma"
        return df.string(from: Date()).uppercased()
    }

    private func matchesInlineQuery(_ event: SportEvent) -> Bool {
        if appState.isEventExcluded(event) { return false }
        let q = inlineQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return true }
        return event.homeTeam.localizedCaseInsensitiveContains(q) ||
               event.awayTeam.localizedCaseInsensitiveContains(q) ||
               event.homeFullName.localizedCaseInsensitiveContains(q) ||
               event.awayFullName.localizedCaseInsensitiveContains(q) ||
               event.league.displayName.localizedCaseInsensitiveContains(q) ||
               event.league.shortCode.localizedCaseInsensitiveContains(q)
    }

    // MARK: - My Sports Projections

    private var pinnedTeamEvents: [SportEvent] {
        appState.allKnownEvents.filter { appState.isEventPinned($0) && matchesInlineQuery($0) }
    }

    private var mySportsUpcoming: [SportEvent] {
        let pool = appState.allFavoriteEvents.isEmpty ? appState.allKnownEvents : appState.allFavoriteEvents
        return pool.filter { matchesInlineQuery($0) }
    }

    private var mySportsGroupedByLeague: [(league: SportLeague, events: [SportEvent])] {
        let filtered = mySportsUpcoming
        let grouped = Dictionary(grouping: filtered, by: { $0.league })
        let orderedKeys = appState.favoriteLeagues.filter { !(grouped[$0]?.isEmpty ?? true) }
        let remainingKeys = grouped.keys.filter { !orderedKeys.contains($0) }.sorted { $0.displayName < $1.displayName }
        return (orderedKeys + remainingKeys).compactMap { league in
            guard let evs = grouped[league], !evs.isEmpty else { return nil }
            return (league: league, events: evs)
        }
    }

    // MARK: - All Events Projections

    private var allEventsFilteredPool: [SportEvent] {
        let source = appState.allEventsBoard.isEmpty ? appState.allKnownEvents : appState.allEventsBoard
        return source.filter { ev in
            allEventsSportFilter.matches(league: ev.league) && matchesInlineQuery(ev)
        }
    }

    private var allEventsLiveHero: [SportEvent] {
        let live = allEventsFilteredPool.filter { $0.isLive }
        return Array((live.isEmpty ? allEventsFilteredPool : live).prefix(6))
    }

    private var liveOnYourChannels: [SportEvent] {
        allEventsFilteredPool.filter { !appState.matchedChannels(for: $0).isEmpty && ($0.isLive || $0.state == .pre) }
    }

    private var filteredLeaguesDirectory: [SportLeague] {
        SportLeague.allCases.filter { !appState.hiddenLeagues.contains($0) && allEventsSportFilter.matches(league: $0) }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                // Nuvio Top Utility Row
                HStack(spacing: 10) {
                    Text("F SPORT")
                        .font(.system(size: 16, weight: .black))
                        .tracking(2.0)
                        .foregroundStyle(.white)

                    Spacer()

                    Button {
                        HapticsManager.light()
                        appState.isMultiViewPresented = true
                    } label: {
                        Image(systemName: "rectangle.grid.2x2")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(width: 34, height: 34)
                    }
                    .buttonStyle(.plain)

                    Button {
                        HapticsManager.light()
                        Task {
                            if subTab == .allEvents {
                                await appState.refreshAllEventsBoard()
                            } else {
                                await appState.refreshMySportsAcrossLeagues()
                            }
                        }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(width: 34, height: 34)
                    }
                    .buttonStyle(.plain)

                    Button {
                        HapticsManager.light()
                        showLeaguesSheet = true
                    } label: {
                        Image(systemName: "slider.horizontal.3")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(width: 34, height: 34)
                    }
                    .buttonStyle(.plain)

                    VStack(alignment: .trailing, spacing: 2) {
                        NuvioSettingsButton {
                            appState.isSettingsPresented = true
                        }
                        Text(currentTimeString)
                            .font(.system(size: 11, weight: .semibold).monospacedDigit())
                            .foregroundStyle(FjordTheme.mutedText)
                    }
                }

                // Nuvio 4 Outlined Sub-Tabs + Hide Scores Eye Icon
                HStack(spacing: 8) {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(SportsSubTab.allCases) { tab in
                                let active = subTab == tab
                                Button {
                                    HapticsManager.selection()
                                    subTab = tab
                                    if tab == .mySports && appState.allFavoriteEvents.isEmpty {
                                        Task { await appState.refreshMySportsAcrossLeagues() }
                                    } else if tab == .allEvents && appState.allEventsBoard.isEmpty {
                                        Task { await appState.refreshAllEventsBoard() }
                                    }
                                } label: {
                                    Text(tab.rawValue)
                                        .font(NuvioTypography.pill)
                                        .lineLimit(1)
                                        .padding(.horizontal, 14)
                                        .padding(.vertical, 8)
                                        .background(
                                            active ? FjordTheme.cardElevated : Color.clear,
                                            in: RoundedRectangle(cornerRadius: 11, style: .continuous)
                                        )
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 11, style: .continuous)
                                                .stroke(
                                                    active ? Color.white : Color.white.opacity(0.18),
                                                    lineWidth: active ? 1.4 : 1
                                                )
                                        )
                                        .foregroundStyle(active ? Color.white : FjordTheme.mutedText)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    Button {
                        HapticsManager.light()
                        appState.hideScores.toggle()
                    } label: {
                        Image(systemName: appState.hideScores ? "eye.slash.fill" : "eye.fill")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(appState.hideScores ? appState.appTheme.accentColor : Color.white)
                            .frame(width: 36, height: 36)
                            .background(FjordTheme.card, in: Circle())
                            .overlay(Circle().stroke(FjordTheme.border, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }

                // Inline Search Bar (My Sports & All Events)
                if subTab == .mySports || subTab == .allEvents {
                    HStack(spacing: 10) {
                        TextField("Search games, teams, leagues...", text: $inlineQuery)
                            .font(.system(size: 15))
                            .foregroundStyle(.white)
                            .autocorrectionDisabled()
                        if !inlineQuery.isEmpty {
                            Button {
                                inlineQuery = ""
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundStyle(FjordTheme.mutedText)
                            }
                            .buttonStyle(.plain)
                        } else {
                            Image(systemName: "magnifyingglass")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(FjordTheme.mutedText)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .background(FjordTheme.card, in: Capsule())
                    .overlay(Capsule().stroke(FjordTheme.border, lineWidth: 1))
                }

                // Main Content per Sub-Tab
                switch subTab {
                case .mySports:
                    mySportsSection
                case .allEvents:
                    allEventsSection
                case .following:
                    followingSection
                case .networks:
                    networksSection
                }
            }
            .padding(.horizontal)
            .padding(.top, 6)
            .padding(.bottom, 120)
        }
        .background(appState.appTheme.backgroundGradient.ignoresSafeArea())
        .sheet(item: $selectedEvent) { event in
            EventChannelsSheet(event: event)
                .environmentObject(appState)
        }
        .sheet(item: $tableSheetLeague) { league in
            LeagueStandingsSheet(league: league)
                .environmentObject(appState)
        }
        .sheet(isPresented: $showLeaguesSheet) {
            LeaguesManagerSheet()
                .environmentObject(appState)
        }
        .sheet(isPresented: $showPickTeamsSheet) {
            PickTeamsSheet()
                .environmentObject(appState)
        }
        .sheet(isPresented: $showExcludeSheet) {
            ExcludeTitlesSheet()
                .environmentObject(appState)
        }
        .sheet(item: $assignNetworkTarget) { def in
            AssignNetworkChannelSheet(network: def)
                .environmentObject(appState)
        }
        .sheet(isPresented: Binding(get: { networkFeedsTarget != nil }, set: { if !$0 { networkFeedsTarget = nil } })) {
            if let target = networkFeedsTarget {
                NetworkFeedsPickerSheet(network: target.def, channels: target.channels)
                    .environmentObject(appState)
                    .presentationDetents([.medium, .large])
            }
        }
        .alert("Follow a Team or Name", isPresented: $showFollowNameAlert) {
            TextField("e.g. Man United, Lakers, Arsenal", text: $newFollowName)
            Button("Cancel", role: .cancel) { newFollowName = "" }
            Button("Follow") {
                let trimmed = newFollowName.trimmingCharacters(in: .whitespacesAndNewlines)
                if !trimmed.isEmpty {
                    appState.togglePinnedTeam(trimmed)
                    appState.showToast("Following \(trimmed)")
                }
                newFollowName = ""
            }
        }
        .task {
            if appState.allFavoriteEvents.isEmpty {
                await appState.refreshMySportsAcrossLeagues()
            }
        }
        .task(id: appState.scoreRefreshInterval) {
            guard appState.scoreRefreshInterval != .manual else { return }
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: UInt64(appState.scoreRefreshInterval.rawValue) * 1_000_000_000)
                if !Task.isCancelled {
                    if subTab == .mySports {
                        await appState.refreshMySportsAcrossLeagues()
                    } else if subTab == .allEvents {
                        await appState.refreshAllEventsBoard()
                    }
                }
            }
        }
    }

    // MARK: - 1. Nuvio "My Sports" Tab (Pinned-Team Hero + Live & Upcoming + Per-Team & Per-League Sections)

    @ViewBuilder
    private var mySportsSection: some View {
        VStack(alignment: .leading, spacing: 18) {
            daySwitcherRow(forAllEvents: false)

            if appState.isLoadingMySports && mySportsUpcoming.isEmpty {
                VStack(spacing: 14) {
                    ForEach(0..<3, id: \.self) { _ in SkeletonMatchCard() }
                }
            } else if mySportsUpcoming.isEmpty {
                ContentUnavailableView(
                    "No Fixtures for \(dayLabel(for: appState.selectedDayOffset))",
                    systemImage: "sportscourt",
                    description: Text("Switch days above or tap the slider icon at the top right to follow more leagues.")
                )
                .padding(.vertical, 40)
            } else {
                // Pinned-Team Hero Carousel ("Your teams • Premier League")
                let heroEvents = pinnedTeamEvents.isEmpty ? Array(mySportsUpcoming.prefix(4)) : Array(pinnedTeamEvents.prefix(5))
                if !heroEvents.isEmpty {
                    TabView(selection: $myHeroIndex) {
                        ForEach(Array(heroEvents.enumerated()), id: \.element.id) { idx, event in
                            NuvioMyTeamsHeroCard(
                                event: event,
                                isAwayPinned: isTeamPinned(event.awayTeam, full: event.awayFullName),
                                isHomePinned: isTeamPinned(event.homeTeam, full: event.homeFullName),
                                matchedChannels: appState.matchedChannels(for: event),
                                hideScores: appState.hideScores,
                                gradientStyle: appState.cardGradientStyle,
                                pageIndex: idx,
                                totalPages: heroEvents.count
                            )
                            .onTapGesture { selectedEvent = event }
                            .tag(idx)
                        }
                    }
                    .tabViewStyle(.page(indexDisplayMode: .never))
                    .frame(height: 232)
                }

                // "Live & Upcoming" Horizontal Row
                VStack(alignment: .leading, spacing: 12) {
                    Text("Live & Upcoming")
                        .font(NuvioTypography.sectionHeader)
                        .foregroundStyle(.white)

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 12) {
                            ForEach(Array(mySportsUpcoming.prefix(12))) { event in
                                NuvioGradientMatchCard(
                                    event: event,
                                    matchedChannels: appState.matchedChannels(for: event),
                                    hideScores: appState.hideScores,
                                    isAwayPinned: isTeamPinned(event.awayTeam, full: event.awayFullName),
                                    isHomePinned: isTeamPinned(event.homeTeam, full: event.homeFullName),
                                    hasAlert: appState.scheduledAlertEventIDs.contains(event.id),
                                    gradientStyle: appState.cardGradientStyle,
                                    onToggleAlert: { Task { await appState.toggleKickoffAlert(for: event) } }
                                )
                                .frame(width: 282)
                                .onTapGesture { selectedEvent = event }
                            }
                        }
                    }
                }

                // Per-Team Club-Tinted Sections (e.g. Man United / Man City)
                ForEach(appState.pinnedTeamsOrder, id: \.self) { team in
                    let teamGames = mySportsUpcoming.filter {
                        $0.homeTeam.localizedCaseInsensitiveContains(team) ||
                        $0.awayTeam.localizedCaseInsensitiveContains(team) ||
                        $0.homeFullName.localizedCaseInsensitiveContains(team) ||
                        $0.awayFullName.localizedCaseInsensitiveContains(team)
                    }
                    if let firstGame = teamGames.first {
                        VStack(alignment: .leading, spacing: 12) {
                            NuvioTeamHeaderBar(
                                teamName: team,
                                subtitle: "\(firstGame.league.displayName) • \(teamGames.count) game\(teamGames.count == 1 ? "" : "s")",
                                logoURL: appState.cachedLogoURL(forTeam: team),
                                tintColor: ClubColorDirectory.singleTeamColor(teamName: team),
                                onTableTap: { tableSheetLeague = firstGame.league }
                            )

                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 12) {
                                    ForEach(teamGames) { event in
                                        NuvioGradientMatchCard(
                                            event: event,
                                            matchedChannels: appState.matchedChannels(for: event),
                                            hideScores: appState.hideScores,
                                            isAwayPinned: isTeamPinned(event.awayTeam, full: event.awayFullName),
                                            isHomePinned: isTeamPinned(event.homeTeam, full: event.homeFullName),
                                            hasAlert: appState.scheduledAlertEventIDs.contains(event.id),
                                            gradientStyle: appState.cardGradientStyle,
                                            onToggleAlert: { Task { await appState.toggleKickoffAlert(for: event) } }
                                        )
                                        .frame(width: 282)
                                        .onTapGesture { selectedEvent = event }
                                    }
                                }
                            }
                        }
                    }
                }

                // Followed League Sections (Official League Logo + Table > + Horizontal Match Cards)
                ForEach(mySportsGroupedByLeague, id: \.league.id) { section in
                    VStack(alignment: .leading, spacing: 12) {
                        NuvioLeagueHeaderBar(
                            league: section.league,
                            subtitle: "League you follow • \(section.events.count) game\(section.events.count == 1 ? "" : "s")",
                            onTableTap: { tableSheetLeague = section.league }
                        )

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
                                ForEach(section.events) { event in
                                    NuvioGradientMatchCard(
                                        event: event,
                                        matchedChannels: appState.matchedChannels(for: event),
                                        hideScores: appState.hideScores,
                                        isAwayPinned: isTeamPinned(event.awayTeam, full: event.awayFullName),
                                        isHomePinned: isTeamPinned(event.homeTeam, full: event.homeFullName),
                                        hasAlert: appState.scheduledAlertEventIDs.contains(event.id),
                                        gradientStyle: appState.cardGradientStyle,
                                        onToggleAlert: { Task { await appState.toggleKickoffAlert(for: event) } }
                                    )
                                    .frame(width: 282)
                                    .onTapGesture { selectedEvent = event }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // MARK: - 2. Nuvio "All Events" Tab (Sport Icon Pills + Day Strip + Live Hero + Live on Your Channels + Leagues Directory)

    @ViewBuilder
    private var allEventsSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Sport Icon Filter Pills (All, American Football, Basketball, Hockey, Soccer, Baseball, More)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(AllEventsSportFilter.allCases) { filter in
                        let active = allEventsSportFilter == filter
                        Button {
                            HapticsManager.selection()
                            allEventsSportFilter = filter
                        } label: {
                            HStack(spacing: 6) {
                                if let emoji = filter.emoji {
                                    Text(emoji).font(.system(size: 14))
                                }
                                Text(filter.rawValue)
                                    .font(NuvioTypography.pill)
                                    .lineLimit(1)
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(active ? FjordTheme.cardElevated : Color.clear, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 11, style: .continuous)
                                    .stroke(active ? Color.white : Color.white.opacity(0.18), lineWidth: active ? 1.4 : 1)
                            )
                            .foregroundStyle(active ? Color.white : FjordTheme.mutedText)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            // Day Switcher Row
            daySwitcherRow(forAllEvents: true)

            if appState.isLoadingAllEventsBoard && allEventsFilteredPool.isEmpty {
                VStack(spacing: 12) {
                    ForEach(0..<3, id: \.self) { _ in SkeletonMatchCard() }
                }
            } else {
                // Live Featured Hero Carousel (Nuvio Style: LIVE + Amber Clock, Crests, 32pt Score, Records, Channel Strip)
                if !allEventsLiveHero.isEmpty {
                    TabView(selection: $allHeroIndex) {
                        ForEach(Array(allEventsLiveHero.enumerated()), id: \.element.id) { idx, event in
                            NuvioAllEventsHeroCard(
                                event: event,
                                matchedChannels: appState.matchedChannels(for: event),
                                hideScores: appState.hideScores,
                                gradientStyle: appState.cardGradientStyle,
                                pageIndex: idx,
                                totalPages: allEventsLiveHero.count
                            )
                            .onTapGesture { selectedEvent = event }
                            .tag(idx)
                        }
                    }
                    .tabViewStyle(.page(indexDisplayMode: .never))
                    .frame(height: 238)
                }

                // "Live on your channels" Shelf
                if !liveOnYourChannels.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 8) {
                            Image(systemName: "play.tv")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(.white)
                            Text("Live on your channels")
                                .font(NuvioTypography.sectionHeader)
                                .foregroundStyle(.white)
                            Text("\(liveOnYourChannels.count)")
                                .font(.system(size: 14, weight: .semibold).monospacedDigit())
                                .foregroundStyle(FjordTheme.mutedText)
                        }

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
                                ForEach(Array(liveOnYourChannels.prefix(15))) { event in
                                    let channels = appState.matchedChannels(for: event)
                                    NuvioLiveOnChannelCard(
                                        event: event,
                                        channels: channels,
                                        displayName: channels.first.map { appState.displayName(for: $0) } ?? "",
                                        hideScores: appState.hideScores,
                                        onWatchTap: {
                                            HapticsManager.light()
                                            if let first = channels.first {
                                                appState.play(first, expand: true, forEvent: event)
                                            } else {
                                                selectedEvent = event
                                            }
                                        }
                                    )
                                    .onTapGesture { selectedEvent = event }
                                }
                            }
                        }
                    }
                }

                // "Leagues" Directory Header + Edit League List + Open all
                VStack(alignment: .leading, spacing: 12) {
                    HStack(alignment: .firstTextBaseline) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Leagues")
                                .font(NuvioTypography.sectionHeader)
                                .foregroundStyle(.white)
                            Text("Showing \(filteredLeaguesDirectory.count) leagues")
                                .font(NuvioTypography.barSubtitle)
                                .foregroundStyle(FjordTheme.mutedText)
                        }
                        Spacer()
                        Button("Edit League List") {
                            showLeaguesSheet = true
                        }
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.white)
                        .buttonStyle(.plain)

                        Button(expandedAllLeagues.isEmpty ? "Open all" : "Collapse") {
                            HapticsManager.selection()
                            if expandedAllLeagues.isEmpty {
                                expandedAllLeagues = Set(filteredLeaguesDirectory)
                            } else {
                                expandedAllLeagues.removeAll()
                            }
                        }
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.leading, 10)
                        .buttonStyle(.plain)
                    }

                    ForEach(filteredLeaguesDirectory) { league in
                        let leagueEvents = allEventsFilteredPool.filter { $0.league == league }
                        let liveInLeague = leagueEvents.filter { $0.isLive }.count
                        let isExpanded = expandedAllLeagues.contains(league)

                        VStack(spacing: 10) {
                            HStack(spacing: 12) {
                                OfficialLeagueLogoView(league: league, size: 36, cornerRadius: 10)

                                VStack(alignment: .leading, spacing: 2) {
                                    HStack(spacing: 6) {
                                        Text(league.displayName)
                                            .font(NuvioTypography.barTitle)
                                            .foregroundStyle(.white)
                                        if liveInLeague > 0 {
                                            Text("\(liveInLeague) live")
                                                .font(.system(size: 10, weight: .heavy))
                                                .foregroundStyle(.white)
                                                .padding(.horizontal, 6)
                                                .padding(.vertical, 2)
                                                .background(FjordTheme.liveRed, in: Capsule())
                                        }
                                    }
                                    Text("\(leagueEvents.count) game\(leagueEvents.count == 1 ? "" : "s") • \(dayLabel(for: appState.selectedDayOffset))")
                                        .font(NuvioTypography.barSubtitle)
                                        .foregroundStyle(FjordTheme.mutedText)
                                }

                                Spacer()

                                Button {
                                    tableSheetLeague = league
                                } label: {
                                    Text("Table >")
                                        .font(.system(size: 13, weight: .semibold))
                                        .foregroundStyle(FjordTheme.mutedText)
                                }
                                .buttonStyle(.plain)

                                Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                                    .font(.caption.bold())
                                    .foregroundStyle(FjordTheme.mutedText)
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 10)
                            .background(FjordTheme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(FjordTheme.border, lineWidth: 1))
                            .contentShape(Rectangle())
                            .onTapGesture {
                                HapticsManager.selection()
                                withAnimation(.easeInOut(duration: 0.2)) {
                                    if expandedAllLeagues.contains(league) {
                                        expandedAllLeagues.remove(league)
                                    } else {
                                        expandedAllLeagues.insert(league)
                                        if leagueEvents.isEmpty {
                                            Task {
                                                if let fetched = try? await SportsService.shared.fetchEvents(for: league, date: appState.targetDate()) {
                                                    let existing = Set(appState.allEventsBoard.map { $0.id })
                                                    let newOnes = fetched.filter { !existing.contains($0.id) }
                                                    appState.allEventsBoard.append(contentsOf: newOnes)
                                                }
                                            }
                                        }
                                    }
                                }
                            }

                            if isExpanded {
                                if leagueEvents.isEmpty {
                                    Text("No \(league.displayName) fixtures scheduled for \(dayLabel(for: appState.selectedDayOffset)).")
                                        .font(.caption)
                                        .foregroundStyle(FjordTheme.mutedText)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .padding(.horizontal, 6)
                                } else {
                                    ScrollView(.horizontal, showsIndicators: false) {
                                        HStack(spacing: 12) {
                                            ForEach(leagueEvents) { event in
                                                NuvioGradientMatchCard(
                                                    event: event,
                                                    matchedChannels: appState.matchedChannels(for: event),
                                                    hideScores: appState.hideScores,
                                                    isAwayPinned: isTeamPinned(event.awayTeam, full: event.awayFullName),
                                                    isHomePinned: isTeamPinned(event.homeTeam, full: event.homeFullName),
                                                    hasAlert: appState.scheduledAlertEventIDs.contains(event.id),
                                                    gradientStyle: appState.cardGradientStyle,
                                                    onToggleAlert: { Task { await appState.toggleKickoffAlert(for: event) } }
                                                )
                                                .frame(width: 282)
                                                .onTapGesture { selectedEvent = event }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // MARK: - 3. Nuvio "Following" Tab (3-Button Action Row + Reorderable Teams & Leagues)

    @ViewBuilder
    private var followingSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            // 3-Button Outlined Action Row
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    Button {
                        HapticsManager.light()
                        showPickTeamsSheet = true
                    } label: {
                        Text("Pick your teams")
                            .font(NuvioTypography.pill)
                            .foregroundStyle(.white)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 9)
                            .background(FjordTheme.card, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 11, style: .continuous).stroke(Color.white.opacity(0.22), lineWidth: 1))
                    }
                    .buttonStyle(.plain)

                    Button {
                        HapticsManager.light()
                        showFollowNameAlert = true
                    } label: {
                        Text("Follow a name")
                            .font(NuvioTypography.pill)
                            .foregroundStyle(.white)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 9)
                            .background(FjordTheme.card, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 11, style: .continuous).stroke(Color.white.opacity(0.22), lineWidth: 1))
                    }
                    .buttonStyle(.plain)

                    Button {
                        HapticsManager.light()
                        showExcludeSheet = true
                    } label: {
                        Text(appState.excludedTitles.isEmpty ? "Exclude a title..." : "Excluded (\(appState.excludedTitles.count))")
                            .font(NuvioTypography.pill)
                            .foregroundStyle(.white)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 9)
                            .background(FjordTheme.card, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 11, style: .continuous).stroke(Color.white.opacity(0.22), lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }
            }

            // Followed Teams (with Club-Color Wash + Real Crest + Reorder + Star)
            ForEach(appState.pinnedTeamsOrder, id: \.self) { team in
                let clubTint = ClubColorDirectory.singleTeamColor(teamName: team)
                HStack(spacing: 12) {
                    ZStack {
                        Circle()
                            .fill(Color.white.opacity(0.95))
                            .frame(width: 40, height: 40)
                        CachedLogoImage(url: appState.cachedLogoURL(forTeam: team)) {
                            Image(systemName: "shield.fill")
                                .font(.system(size: 18))
                                .foregroundStyle(.gray)
                        }
                        .padding(5)
                        .frame(width: 38, height: 38)
                    }

                    VStack(alignment: .leading, spacing: 2) {
                        Text(team)
                            .font(NuvioTypography.rowTitle)
                            .foregroundStyle(.white)
                        Text(appState.cachedLeagueName(forTeam: team))
                            .font(NuvioTypography.rowSubtitle)
                            .foregroundStyle(FjordTheme.mutedText)
                    }

                    Spacer()

                    Menu {
                        Button { appState.movePinnedTeam(team, up: true) } label: { Label("Move Up", systemImage: "arrow.up") }
                        Button { appState.movePinnedTeam(team, up: false) } label: { Label("Move Down", systemImage: "arrow.down") }
                    } label: {
                        Image(systemName: "equal")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(FjordTheme.mutedText)
                            .frame(width: 32, height: 32)
                    }

                    Button {
                        HapticsManager.light()
                        appState.togglePinnedTeam(team)
                        appState.showToast("Unfollowed \(team)")
                    } label: {
                        Image(systemName: "star.fill")
                            .font(.system(size: 18))
                            .foregroundStyle(.white)
                            .frame(width: 32, height: 32)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background {
                    ZStack {
                        FjordTheme.card
                        LinearGradient(
                            colors: [clubTint.opacity(0.42), FjordTheme.card],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                }
                .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(FjordTheme.border, lineWidth: 1))
            }

            // Followed Leagues (Official League Logo + Sport Subtitle + Reorder + Star)
            ForEach(appState.favoriteLeagues) { league in
                HStack(spacing: 12) {
                    OfficialLeagueLogoView(league: league, size: 40, cornerRadius: 11)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(league.displayName)
                            .font(NuvioTypography.rowTitle)
                            .foregroundStyle(.white)
                        Text(league.sportDisplayLabel)
                            .font(NuvioTypography.rowSubtitle)
                            .foregroundStyle(FjordTheme.mutedText)
                    }

                    Spacer()

                    Menu {
                        Button { appState.moveFavoriteLeague(league, up: true) } label: { Label("Move Up", systemImage: "arrow.up") }
                        Button { appState.moveFavoriteLeague(league, up: false) } label: { Label("Move Down", systemImage: "arrow.down") }
                    } label: {
                        Image(systemName: "equal")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(FjordTheme.mutedText)
                            .frame(width: 32, height: 32)
                    }

                    Button {
                        HapticsManager.light()
                        appState.toggleFavoriteLeague(league)
                        appState.showToast("Unfollowed \(league.displayName)")
                    } label: {
                        Image(systemName: "star.fill")
                            .font(.system(size: 18))
                            .foregroundStyle(.white)
                            .frame(width: 32, height: 32)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(FjordTheme.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(FjordTheme.border, lineWidth: 1))
            }
        }
    }

    // MARK: - 4. Nuvio "Networks" Tab (Grouped by Sport, Official/Stream Logos, +X more & Manual Assign)

    @ViewBuilder
    private var networksSection: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Each league's own channel, found in your playlists by name.")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(FjordTheme.mutedText)

            ForEach(SportsNetworkDefinition.groupedCatalog, id: \.sport) { group in
                VStack(alignment: .leading, spacing: 10) {
                    Text(group.sport)
                        .font(NuvioTypography.sectionHeader)
                        .foregroundStyle(.white)

                    ForEach(group.networks) { def in
                        let matches = appState.matchedChannels(forNetwork: def)
                        let primary = matches.first
                        let extraCount = max(0, matches.count - 1)

                        Button {
                            HapticsManager.light()
                            if let primary {
                                if matches.count > 1 {
                                    networkFeedsTarget = (def: def, channels: matches)
                                } else {
                                    appState.play(primary)
                                }
                            } else {
                                assignNetworkTarget = def
                            }
                        } label: {
                            HStack(spacing: 14) {
                                // Network Logo Tile: Stream tvg-logo -> Official Network Logo -> Monogram Badge
                                ZStack {
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .fill(primary == nil ? (Color(hex: def.badgeHex) ?? FjordTheme.cardElevated) : Color.black.opacity(0.6))
                                        .frame(width: 50, height: 50)

                                    if let logoURL = primary?.logoURL ?? def.officialLogoURL {
                                        CachedLogoImage(url: logoURL) {
                                            Text(def.monogram)
                                                .font(.system(size: 13, weight: .heavy))
                                                .foregroundStyle(.white)
                                        }
                                        .padding(6)
                                        .frame(width: 48, height: 48)
                                    } else {
                                        Text(def.monogram)
                                            .font(.system(size: 13, weight: .heavy))
                                            .foregroundStyle(.white)
                                    }
                                }

                                VStack(alignment: .leading, spacing: 3) {
                                    HStack(spacing: 6) {
                                        Text(def.name)
                                            .font(NuvioTypography.rowTitle)
                                            .foregroundStyle(primary == nil ? FjordTheme.mutedText : Color.white)
                                            .lineLimit(1)
                                        if extraCount > 0 {
                                            Text("+\(extraCount) more")
                                                .font(.system(size: 13, weight: .semibold))
                                                .foregroundStyle(FjordTheme.mutedText)
                                        }
                                    }
                                    if let primary {
                                        Text(appState.displayName(for: primary))
                                            .font(NuvioTypography.rowSubtitle)
                                            .foregroundStyle(FjordTheme.mutedText)
                                            .lineLimit(1)
                                    } else {
                                        Text("Not found. Choose a channel")
                                            .font(NuvioTypography.rowSubtitle)
                                            .foregroundStyle(FjordTheme.mutedText.opacity(0.8))
                                    }
                                }

                                Spacer()
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 12)
                            .background(FjordTheme.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(FjordTheme.border, lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                        .contextMenu {
                            if let primary {
                                Button { appState.play(primary) } label: { Label("Play Now", systemImage: "play.fill") }
                            }
                            Button { assignNetworkTarget = def } label: { Label("Choose / Pin Channel", systemImage: "pin") }
                            if appState.manualNetworkOverrides[def.id] != nil {
                                Button(role: .destructive) {
                                    appState.setManualNetworkOverride(networkID: def.id, channelID: nil)
                                } label: { Label("Clear Pinned Channel", systemImage: "trash") }
                            }
                        }
                    }
                }
            }
        }
    }

    // MARK: - Shared Helpers

    private func daySwitcherRow(forAllEvents: Bool) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(-1...5, id: \.self) { offset in
                    let active = appState.selectedDayOffset == offset
                    Button {
                        HapticsManager.selection()
                        Task {
                            if forAllEvents {
                                await appState.refreshAllEventsBoard(dayOffset: offset)
                            } else {
                                await appState.refreshMySportsAcrossLeagues(dayOffset: offset)
                            }
                        }
                    } label: {
                        Text(dayLabel(for: offset))
                            .font(NuvioTypography.pill)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 7)
                            .background(active ? FjordTheme.cardElevated : Color.clear, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .stroke(active ? Color.white : Color.white.opacity(0.16), lineWidth: active ? 1.3 : 1)
                            )
                            .foregroundStyle(active ? Color.white : FjordTheme.mutedText)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func isTeamPinned(_ short: String, full: String) -> Bool {
        appState.pinnedTeams.contains { team in
            short.localizedCaseInsensitiveContains(team) || full.localizedCaseInsensitiveContains(team)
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

// MARK: - Nuvio My Sports Pinned-Team Hero Card

struct NuvioMyTeamsHeroCard: View {
    let event: SportEvent
    let isAwayPinned: Bool
    let isHomePinned: Bool
    let matchedChannels: [Channel]
    let hideScores: Bool
    var gradientStyle: CardGradientStyle = .teamColors
    let pageIndex: Int
    let totalPages: Int

    private var colors: (Color, Color) {
        if gradientStyle == .minimal { return (FjordTheme.card, FjordTheme.card) }
        let pair = ClubColorDirectory.matchColors(
            for: event,
            fallbackPair: (ClubRGB(r: 0.14, g: 0.22, blue: 0.42), ClubRGB(r: 0.36, g: 0.10, blue: 0.14))
        )
        let alpha: Double = (gradientStyle == .teamColors) ? 0.72 : 0.38
        return (pair.0.opacity(alpha), pair.1.opacity(alpha))
    }

    private var formattedKickoff: String {
        if event.isLive { return "LIVE • \(event.statusText)" }
        if event.state == .post { return event.statusText }
        let df = DateFormatter()
        df.dateFormat = "EEE d MMM h:mm a"
        return df.string(from: event.startTime)
    }

    var body: some View {
        VStack(spacing: 14) {
            HStack {
                HStack(spacing: 8) {
                    OfficialLeagueLogoView(league: event.league, size: 24, cornerRadius: 6)
                    Text("Your teams • \(event.league.displayName)")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                }
                Spacer()
                Text(formattedKickoff)
                    .font(.system(size: 12, weight: .bold).monospacedDigit())
                    .foregroundStyle(.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(event.isLive ? FjordTheme.liveRed : Color.black.opacity(0.45), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            }

            HStack(spacing: 16) {
                VStack(spacing: 8) {
                    ZStack {
                        Circle().fill(Color.white.opacity(0.95)).frame(width: 64, height: 64)
                        CachedLogoImage(url: event.awayLogo) {
                            Image(systemName: "shield.fill").font(.title2).foregroundStyle(.gray)
                        }
                        .padding(8)
                        .frame(width: 60, height: 60)
                    }
                    HStack(spacing: 4) {
                        Text(event.awayTeam)
                            .font(NuvioTypography.teamName)
                            .foregroundStyle(.white)
                            .lineLimit(1)
                        if isAwayPinned {
                            Image(systemName: "star.fill")
                                .font(.system(size: 11))
                                .foregroundStyle(FjordTheme.starGold)
                        }
                    }
                }
                .frame(maxWidth: .infinity)

                if event.state == .pre {
                    Text("v")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundStyle(Color.white.opacity(0.75))
                } else {
                    Text(hideScores ? "— – —" : "\(event.awayScore) – \(event.homeScore)")
                        .font(NuvioTypography.heroScore.monospacedDigit())
                        .foregroundStyle(.white)
                }

                VStack(spacing: 8) {
                    ZStack {
                        Circle().fill(Color.white.opacity(0.95)).frame(width: 64, height: 64)
                        CachedLogoImage(url: event.homeLogo) {
                            Image(systemName: "shield.fill").font(.title2).foregroundStyle(.gray)
                        }
                        .padding(8)
                        .frame(width: 60, height: 60)
                    }
                    HStack(spacing: 4) {
                        Text(event.homeTeam)
                            .font(NuvioTypography.teamName)
                            .foregroundStyle(.white)
                            .lineLimit(1)
                        if isHomePinned {
                            Image(systemName: "star.fill")
                                .font(.system(size: 11))
                                .foregroundStyle(FjordTheme.starGold)
                        }
                    }
                }
                .frame(maxWidth: .infinity)
            }

            HStack {
                HStack(spacing: 6) {
                    Image(systemName: "play.tv")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Color.white.opacity(0.85))
                    if let first = matchedChannels.first {
                        Text(ChannelNameCleaner.cleanedName(first.name))
                            .font(NuvioTypography.cardFooter)
                            .foregroundStyle(.white)
                            .lineLimit(1)
                    } else if !event.broadcastNetworks.isEmpty {
                        Text(event.broadcastNetworks.joined(separator: ", "))
                            .font(NuvioTypography.cardFooter)
                            .foregroundStyle(Color.white.opacity(0.85))
                            .lineLimit(1)
                    } else {
                        Text("Tap for match center & streams")
                            .font(NuvioTypography.cardFooter)
                            .foregroundStyle(Color.white.opacity(0.65))
                            .lineLimit(1)
                    }
                }
                Spacer()
                if totalPages > 1 {
                    HStack(spacing: 5) {
                        ForEach(0..<totalPages, id: \.self) { i in
                            Circle()
                                .fill(i == pageIndex ? Color.white : Color.white.opacity(0.35))
                                .frame(width: 6, height: 6)
                        }
                    }
                }
            }
        }
        .padding(16)
        .background {
            ZStack {
                FjordTheme.card
                LinearGradient(colors: [colors.0, colors.1], startPoint: .leading, endPoint: .trailing)
                LinearGradient(colors: [Color.clear, Color.black.opacity(0.45)], startPoint: .top, endPoint: .bottom)
            }
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        }
        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(Color.white.opacity(0.12), lineWidth: 1))
    }
}

// MARK: - Nuvio All Events Live Hero Card (LIVE + Amber Clock, Crests, 32pt Score, Records, Channel Strip)

struct NuvioAllEventsHeroCard: View {
    let event: SportEvent
    let matchedChannels: [Channel]
    let hideScores: Bool
    var gradientStyle: CardGradientStyle = .teamColors
    let pageIndex: Int
    let totalPages: Int

    private var colors: (Color, Color) {
        if gradientStyle == .minimal { return (FjordTheme.card, FjordTheme.card) }
        let pair = ClubColorDirectory.matchColors(
            for: event,
            fallbackPair: (ClubRGB(r: 0.36, g: 0.28, blue: 0.06), ClubRGB(r: 0.08, g: 0.18, blue: 0.38))
        )
        let alpha: Double = (gradientStyle == .teamColors) ? 0.78 : 0.40
        return (pair.0.opacity(alpha), pair.1.opacity(alpha))
    }

    private var formattedKickoff: String {
        let df = DateFormatter()
        df.dateFormat = "EEE d MMM h:mm a"
        return df.string(from: event.startTime)
    }

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                HStack(spacing: 8) {
                    OfficialLeagueLogoView(league: event.league, size: 24, cornerRadius: 6)
                    Text(event.league.displayName)
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(.white)
                }
                Spacer()
                if event.isLive {
                    HStack(spacing: 6) {
                        HStack(spacing: 4) {
                            Circle().fill(Color.white).frame(width: 6, height: 6)
                            Text("LIVE")
                                .font(.system(size: 11, weight: .heavy))
                                .foregroundStyle(.white)
                        }
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(FjordTheme.liveRed, in: RoundedRectangle(cornerRadius: 7, style: .continuous))

                        Text(event.statusText)
                            .font(.system(size: 11, weight: .heavy).monospacedDigit())
                            .foregroundStyle(.black)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 4)
                            .background(FjordTheme.amber, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                    }
                } else {
                    Text(event.state == .post ? event.statusText : formattedKickoff)
                        .font(.system(size: 12, weight: .bold).monospacedDigit())
                        .foregroundStyle(.white)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(Color.black.opacity(0.45), in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                }
            }

            HStack(spacing: 12) {
                VStack(spacing: 5) {
                    ZStack {
                        Circle().fill(Color.white.opacity(0.95)).frame(width: 62, height: 62)
                        CachedLogoImage(url: event.awayLogo) {
                            Image(systemName: "shield.fill").font(.title2).foregroundStyle(.gray)
                        }
                        .padding(8)
                        .frame(width: 58, height: 58)
                    }
                    Text(event.awayTeam)
                        .font(NuvioTypography.teamName)
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    if !event.awayRecord.isEmpty {
                        Text(event.awayRecord)
                            .font(.system(size: 12, weight: .semibold).monospacedDigit())
                            .foregroundStyle(Color.white.opacity(0.75))
                    }
                }
                .frame(maxWidth: .infinity)

                if event.state == .pre {
                    Text("VS")
                        .font(.system(size: 20, weight: .black))
                        .foregroundStyle(Color.white.opacity(0.7))
                } else {
                    Text(hideScores ? "— – —" : "\(event.awayScore) – \(event.homeScore)")
                        .font(NuvioTypography.heroScore.monospacedDigit())
                        .foregroundStyle(.white)
                }

                VStack(spacing: 5) {
                    ZStack {
                        Circle().fill(Color.white.opacity(0.95)).frame(width: 62, height: 62)
                        CachedLogoImage(url: event.homeLogo) {
                            Image(systemName: "shield.fill").font(.title2).foregroundStyle(.gray)
                        }
                        .padding(8)
                        .frame(width: 58, height: 58)
                    }
                    Text(event.homeTeam)
                        .font(NuvioTypography.teamName)
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    if !event.homeRecord.isEmpty {
                        Text(event.homeRecord)
                            .font(.system(size: 12, weight: .semibold).monospacedDigit())
                            .foregroundStyle(Color.white.opacity(0.75))
                    }
                }
                .frame(maxWidth: .infinity)
            }

            HStack {
                HStack(spacing: 6) {
                    Image(systemName: "play.tv")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Color.white.opacity(0.85))
                    if let first = matchedChannels.first {
                        Text(ChannelNameCleaner.cleanedName(first.name))
                            .font(NuvioTypography.cardFooter)
                            .foregroundStyle(.white)
                            .lineLimit(1)
                    } else if !event.broadcastNetworks.isEmpty {
                        Text(event.broadcastNetworks.joined(separator: ", "))
                            .font(NuvioTypography.cardFooter)
                            .foregroundStyle(Color.white.opacity(0.85))
                            .lineLimit(1)
                    } else {
                        Text("Not on your channels")
                            .font(NuvioTypography.cardFooter)
                            .foregroundStyle(Color.white.opacity(0.65))
                    }
                }
                Spacer()
                if totalPages > 1 {
                    HStack(spacing: 5) {
                        ForEach(0..<totalPages, id: \.self) { i in
                            Circle()
                                .fill(i == pageIndex ? Color.white : Color.white.opacity(0.35))
                                .frame(width: 6, height: 6)
                        }
                    }
                }
            }
        }
        .padding(16)
        .background {
            ZStack {
                FjordTheme.card
                LinearGradient(colors: [colors.0, colors.1], startPoint: .leading, endPoint: .trailing)
                LinearGradient(colors: [Color.clear, Color.black.opacity(0.45)], startPoint: .top, endPoint: .bottom)
            }
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        }
        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(Color.white.opacity(0.14), lineWidth: 1))
    }
}

// MARK: - Nuvio "Live on your channels" Horizontal Card

struct NuvioLiveOnChannelCard: View {
    let event: SportEvent
    let channels: [Channel]
    let displayName: String
    let hideScores: Bool
    let onWatchTap: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            // Channel Logo + Name + LIVE badge
            HStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(FjordTheme.cardElevated)
                        .frame(width: 34, height: 34)
                    CachedLogoImage(url: channels.first?.logoURL) {
                        Image(systemName: "tv.fill").font(.caption).foregroundStyle(.secondary)
                    }
                    .padding(4)
                    .frame(width: 32, height: 32)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(displayName)
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    if channels.count > 1 {
                        Text("+\(channels.count - 1) more channel\(channels.count - 1 == 1 ? "" : "s")")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(FjordTheme.mutedText)
                    } else {
                        Text(event.league.displayName)
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(FjordTheme.mutedText)
                    }
                }

                Spacer()

                if event.isLive {
                    Text("LIVE")
                        .font(.system(size: 10, weight: .heavy))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(FjordTheme.liveRed, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                }
            }

            // Two Team Rows with Records & Scores
            VStack(spacing: 7) {
                compactTeamRow(name: event.awayTeam, logo: event.awayLogo, record: event.awayRecord, score: event.awayScore)
                compactTeamRow(name: event.homeTeam, logo: event.homeLogo, record: event.homeRecord, score: event.homeScore)
            }

            // Sleek Progress Line
            Capsule()
                .fill(Color.white.opacity(0.14))
                .frame(height: 3)
                .overlay(alignment: .leading) {
                    Capsule()
                        .fill(Color.white.opacity(0.65))
                        .frame(width: event.isLive ? 110 : 40, height: 3)
                }

            // Footer: Watch CTA + Clock
            HStack {
                Button(action: onWatchTap) {
                    HStack(spacing: 5) {
                        Image(systemName: "play.fill").font(.system(size: 11))
                        Text("Watch").font(.system(size: 13, weight: .bold))
                    }
                    .foregroundStyle(.white)
                }
                .buttonStyle(.plain)

                Spacer()

                Text(event.statusText)
                    .font(.system(size: 12, weight: .semibold).monospacedDigit())
                    .foregroundStyle(FjordTheme.mutedText)
                    .lineLimit(1)
            }
        }
        .padding(14)
        .frame(width: 248)
        .background(FjordTheme.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(FjordTheme.border, lineWidth: 1))
    }

    private func compactTeamRow(name: String, logo: URL?, record: String, score: String) -> some View {
        HStack(spacing: 8) {
            ZStack {
                Circle().fill(Color.white.opacity(0.92)).frame(width: 22, height: 22)
                CachedLogoImage(url: logo) {
                    Image(systemName: "shield.fill").font(.system(size: 9)).foregroundStyle(.gray)
                }
                .padding(3)
                .frame(width: 20, height: 20)
            }
            Text(name)
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(.white)
                .lineLimit(1)
            Spacer()
            if !record.isEmpty {
                Text(record)
                    .font(.system(size: 12, weight: .medium).monospacedDigit())
                    .foregroundStyle(FjordTheme.mutedText)
            }
            if event.state != .pre {
                Text(hideScores ? "—" : score)
                    .font(.system(size: 15, weight: .bold).monospacedDigit())
                    .foregroundStyle(.white)
                    .frame(minWidth: 22, alignment: .trailing)
            }
        }
    }
}

// MARK: - Nuvio League Header Pill (Official League Logo + "Table >")

struct NuvioLeagueHeaderBar: View {
    let league: SportLeague
    let subtitle: String
    let onTableTap: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            OfficialLeagueLogoView(league: league, size: 38, cornerRadius: 10)

            VStack(alignment: .leading, spacing: 2) {
                Text(league.displayName)
                    .font(NuvioTypography.barTitle)
                    .foregroundStyle(.white)
                    .lineLimit(1)
                Text(subtitle)
                    .font(NuvioTypography.barSubtitle)
                    .foregroundStyle(FjordTheme.mutedText)
                    .lineLimit(1)
            }

            Spacer()

            Button(action: onTableTap) {
                HStack(spacing: 4) {
                    Text("Table")
                        .font(.system(size: 14, weight: .semibold))
                    Image(systemName: "chevron.right")
                        .font(.system(size: 11, weight: .bold))
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(FjordTheme.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(FjordTheme.border, lineWidth: 1)
        )
    }
}

// MARK: - Nuvio Per-Team Club-Tinted Header Bar

struct NuvioTeamHeaderBar: View {
    let teamName: String
    let subtitle: String
    let logoURL: URL?
    let tintColor: Color
    let onTableTap: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle().fill(Color.white.opacity(0.95)).frame(width: 38, height: 38)
                CachedLogoImage(url: logoURL) {
                    Image(systemName: "shield.fill").font(.subheadline).foregroundStyle(.gray)
                }
                .padding(5)
                .frame(width: 36, height: 36)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(teamName)
                    .font(NuvioTypography.barTitle)
                    .foregroundStyle(.white)
                    .lineLimit(1)
                Text(subtitle)
                    .font(NuvioTypography.barSubtitle)
                    .foregroundStyle(Color.white.opacity(0.75))
                    .lineLimit(1)
            }

            Spacer()

            Button(action: onTableTap) {
                HStack(spacing: 4) {
                    Text("Table")
                        .font(.system(size: 14, weight: .semibold))
                    Image(systemName: "chevron.right")
                        .font(.system(size: 11, weight: .bold))
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(Color.black.opacity(0.28), in: Capsule())
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background {
            ZStack {
                FjordTheme.card
                LinearGradient(
                    colors: [tintColor.opacity(0.45), FjordTheme.card],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            }
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(FjordTheme.border, lineWidth: 1)
        )
    }
}

// MARK: - Nuvio Vibrant Dual-Club Left-to-Right Gradient Match Card (Official Logos + Clash Protection + Real Kickoff Time)

struct NuvioGradientMatchCard: View {
    let event: SportEvent
    let matchedChannels: [Channel]
    let hideScores: Bool
    var isPinned: Bool = false
    var isAwayPinned: Bool = false
    var isHomePinned: Bool = false
    let hasAlert: Bool
    var gradientStyle: CardGradientStyle = .teamColors
    let onToggleAlert: () -> Void

    private static let fallbackPalettes: [(ClubRGB, ClubRGB)] = [
        (ClubRGB(r: 0.06, g: 0.20, b: 0.62), ClubRGB(r: 0.56, g: 0.08, b: 0.14)),
        (ClubRGB(r: 0.44, g: 0.34, b: 0.06), ClubRGB(r: 0.48, g: 0.10, b: 0.14)),
        (ClubRGB(r: 0.34, g: 0.10, b: 0.44), ClubRGB(r: 0.10, g: 0.18, b: 0.28)),
        (ClubRGB(r: 0.52, g: 0.08, b: 0.16), ClubRGB(r: 0.08, g: 0.28, b: 0.44)),
        (ClubRGB(r: 0.06, g: 0.38, b: 0.30), ClubRGB(r: 0.16, g: 0.14, b: 0.26))
    ]

    private var cardGradientColors: [Color] {
        if gradientStyle == .minimal {
            return [FjordTheme.card, FjordTheme.card]
        }
        let hash = abs((event.awayTeam + event.homeTeam).hashValue)
        let fallback = Self.fallbackPalettes[hash % Self.fallbackPalettes.count]
        let pair = ClubColorDirectory.matchColors(for: event, fallbackPair: fallback)
        let intensity: Double = (gradientStyle == .teamColors) ? 0.78 : 0.40
        return [pair.0.opacity(intensity), pair.1.opacity(intensity)]
    }

    private var formattedKickoff: String {
        if event.isLive { return "LIVE • \(event.statusText)" }
        if event.state == .post { return event.statusText }
        let df = DateFormatter()
        df.dateFormat = "EEE d MMM h:mm a"
        return df.string(from: event.startTime)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Top Row: Official League Emblem + Short Code + Real Kickoff Time / LIVE
            HStack(spacing: 6) {
                HStack(spacing: 5) {
                    CachedLogoImage(url: event.league.officialLogoURL) {
                        Image(systemName: event.league.sportSymbol)
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(.white)
                    }
                    .frame(width: 15, height: 15)

                    Text(event.league.shortCode)
                        .font(NuvioTypography.cardHeader)
                        .foregroundStyle(Color.white.opacity(0.9))
                }

                Spacer()

                if event.isLive {
                    HStack(spacing: 4) {
                        Circle().fill(FjordTheme.liveRed).frame(width: 6, height: 6)
                        Text(formattedKickoff)
                            .font(NuvioTypography.cardHeader.monospacedDigit())
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(FjordTheme.liveRed.opacity(0.24), in: Capsule())
                    .foregroundStyle(FjordTheme.liveRed)
                } else {
                    Text(formattedKickoff)
                        .font(NuvioTypography.cardHeader.monospacedDigit())
                        .foregroundStyle(Color.white.opacity(0.95))
                        .lineLimit(1)
                }
            }

            // Middle: Two Teams with circular white-backed crests, gold star if followed, & scores
            VStack(spacing: 9) {
                teamRow(name: event.awayTeam, logo: event.awayLogo, score: event.awayScore, starred: isAwayPinned)
                teamRow(name: event.homeTeam, logo: event.homeLogo, score: event.homeScore, starred: isHomePinned)
            }

            Spacer(minLength: 2)

            // Bottom Row: Matched channel / "Not on your channels" + Bell Button
            HStack(alignment: .center, spacing: 8) {
                if let topChannel = matchedChannels.first {
                    HStack(spacing: 5) {
                        Circle().fill(FjordTheme.matchGreen).frame(width: 6, height: 6)
                        Text(ChannelNameCleaner.cleanedName(topChannel.name))
                            .font(NuvioTypography.cardFooter)
                            .foregroundStyle(.white)
                            .lineLimit(1)
                        if matchedChannels.count > 1 {
                            Text("+\(matchedChannels.count - 1)")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(FjordTheme.matchGreen)
                        }
                    }
                } else {
                    Text("Not on your channels")
                        .font(NuvioTypography.cardFooter)
                        .foregroundStyle(Color.white.opacity(0.55))
                        .lineLimit(1)
                }

                Spacer()

                Button(action: onToggleAlert) {
                    Image(systemName: hasAlert ? "bell.fill" : "bell")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(hasAlert ? FjordTheme.starGold : Color.white.opacity(0.85))
                        .frame(width: 34, height: 34)
                        .background(Color.black.opacity(0.35), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .stroke(Color.white.opacity(0.14), lineWidth: 1)
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(14)
        .background {
            ZStack {
                FjordTheme.card
                LinearGradient(
                    colors: cardGradientColors,
                    startPoint: .leading,
                    endPoint: .trailing
                )
                LinearGradient(
                    colors: [Color.clear, Color.black.opacity(0.42)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(
                    event.isLive ? FjordTheme.liveRed.opacity(0.7) : Color.white.opacity(0.11),
                    lineWidth: event.isLive ? 1.5 : 1
                )
        )
    }

    private func teamRow(name: String, logo: URL?, score: String, starred: Bool) -> some View {
        HStack(spacing: 10) {
            ZStack {
                Circle()
                    .fill(Color.white.opacity(0.94))
                    .frame(width: 26, height: 26)
                CachedLogoImage(url: logo) {
                    Image(systemName: "shield.fill")
                        .font(.caption2)
                        .foregroundStyle(.gray)
                }
                .padding(3)
                .frame(width: 24, height: 24)
            }

            HStack(spacing: 5) {
                Text(name)
                    .font(NuvioTypography.teamName)
                    .foregroundStyle(.white)
                    .lineLimit(1)
                if starred {
                    Image(systemName: "star.fill")
                        .font(.system(size: 11))
                        .foregroundStyle(FjordTheme.starGold)
                }
            }

            Spacer()

            if event.state != .pre {
                Text(hideScores ? "—" : score)
                    .font(.system(size: 17, weight: .bold).monospacedDigit())
                    .foregroundStyle(hideScores ? Color.secondary : Color.white)
            }
        }
    }
}

// MARK: - Fixed Standings Table Sheet (#1 at Top, Sport-Specific Columns, Zero Wrapping)

struct LeagueStandingsSheet: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) private var dismiss
    let league: SportLeague

    @State private var groups: [StandingGroup] = []
    @State private var isLoading: Bool = true

    private var isSoccer: Bool { league.sportPath == "soccer" }
    private var isHockey: Bool { league.sportPath == "hockey" }

    var body: some View {
        NavigationStack {
            Group {
                if isLoading {
                    ProgressView("Loading \(league.displayName) Table...")
                        .tint(appState.appTheme.accentColor)
                } else if groups.isEmpty {
                    ContentUnavailableView(
                        "No Table Available",
                        systemImage: "list.number",
                        description: Text("Standings are not published for \(league.displayName) right now.")
                    )
                } else {
                    ScrollView {
                        VStack(spacing: 16) {
                            ForEach(groups) { group in
                                VStack(alignment: .leading, spacing: 10) {
                                    HStack(spacing: 8) {
                                        OfficialLeagueLogoView(league: league, size: 24, cornerRadius: 6)
                                        Text(group.name)
                                            .font(NuvioTypography.barTitle)
                                            .foregroundStyle(.white)
                                    }

                                    // Sport-Specific Header Row
                                    HStack(spacing: 4) {
                                        Text("#").frame(width: 24, alignment: .leading)
                                        Text("Team").frame(maxWidth: .infinity, alignment: .leading)
                                        if isSoccer {
                                            Text("P").frame(width: 26, alignment: .trailing)
                                            Text("W").frame(width: 26, alignment: .trailing)
                                            Text("D").frame(width: 26, alignment: .trailing)
                                            Text("L").frame(width: 26, alignment: .trailing)
                                            Text("GD").frame(width: 36, alignment: .trailing)
                                            Text("PTS").frame(width: 36, alignment: .trailing)
                                        } else if isHockey {
                                            Text("GP").frame(width: 28, alignment: .trailing)
                                            Text("W").frame(width: 26, alignment: .trailing)
                                            Text("L").frame(width: 26, alignment: .trailing)
                                            Text("OTL").frame(width: 30, alignment: .trailing)
                                            Text("DIFF").frame(width: 38, alignment: .trailing)
                                            Text("PTS").frame(width: 34, alignment: .trailing)
                                        } else {
                                            // NBA, NFL, MLB, WNBA
                                            Text("W").frame(width: 28, alignment: .trailing)
                                            Text("L").frame(width: 28, alignment: .trailing)
                                            Text("PCT").frame(width: 42, alignment: .trailing)
                                            Text("GB").frame(width: 34, alignment: .trailing)
                                            Text("DIFF").frame(width: 44, alignment: .trailing)
                                        }
                                    }
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundStyle(FjordTheme.mutedText)

                                    Divider().overlay(FjordTheme.border)

                                    ForEach(group.entries) { entry in
                                        HStack(spacing: 4) {
                                            Text("\(entry.rank)")
                                                .font(.system(size: 13, weight: .bold).monospacedDigit())
                                                .foregroundStyle(entry.rank <= 4 ? appState.appTheme.secondaryAccent : FjordTheme.mutedText)
                                                .frame(width: 24, alignment: .leading)
                                                .lineLimit(1)

                                            HStack(spacing: 6) {
                                                CachedLogoImage(url: entry.teamLogo) {
                                                    Circle().fill(FjordTheme.cardElevated)
                                                }
                                                .frame(width: 20, height: 20)

                                                Text(entry.teamName)
                                                    .font(.system(size: 13, weight: .semibold))
                                                    .foregroundStyle(.white)
                                                    .lineLimit(1)
                                            }
                                            .frame(maxWidth: .infinity, alignment: .leading)

                                            if isSoccer {
                                                statCell(entry.played, width: 26)
                                                statCell(entry.wins, width: 26)
                                                statCell(entry.drawsOrTies, width: 26)
                                                statCell(entry.losses, width: 26)
                                                statCell(entry.diff, width: 36)
                                                statCell(entry.pointsOrPct, width: 36, bold: true)
                                            } else if isHockey {
                                                statCell(entry.played, width: 28)
                                                statCell(entry.wins, width: 26)
                                                statCell(entry.losses, width: 26)
                                                statCell(entry.drawsOrTies, width: 30)
                                                statCell(entry.diff, width: 38)
                                                statCell(entry.pointsOrPct, width: 34, bold: true)
                                            } else {
                                                statCell(entry.wins, width: 28)
                                                statCell(entry.losses, width: 28)
                                                statCell(entry.winPct, width: 42, bold: true)
                                                statCell(entry.gamesBehind, width: 34)
                                                statCell(entry.diff, width: 44)
                                            }
                                        }
                                        .padding(.vertical, 3)
                                    }
                                }
                                .padding(14)
                                .fjordCard(cornerRadius: 18)
                            }
                        }
                        .padding()
                    }
                }
            }
            .background(appState.appTheme.backgroundGradient.ignoresSafeArea())
            .navigationTitle("\(league.displayName) Table")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                        .foregroundStyle(appState.appTheme.accentColor)
                }
            }
            .task {
                isLoading = true
                groups = (try? await SportsService.shared.fetchStandings(for: league)) ?? []
                isLoading = false
            }
        }
    }

    private func statCell(_ text: String, width: CGFloat, bold: Bool = false) -> some View {
        Text(text)
            .font(.system(size: 13, weight: bold ? .bold : .regular).monospacedDigit())
            .foregroundStyle(bold ? Color.white : FjordTheme.mutedText)
            .lineLimit(1)
            .minimumScaleFactor(0.75)
            .frame(width: width, alignment: .trailing)
    }
}

// MARK: - Supporting Sheets for Following & Networks

struct PickTeamsSheet: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) private var dismiss
    @State private var selectedLeague: SportLeague = .premierLeague
    @State private var teams: [ESPNTeamInfo] = []
    @State private var isLoading: Bool = false
    @State private var search: String = ""

    private var filteredTeams: [ESPNTeamInfo] {
        let q = search.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return teams }
        return teams.filter { $0.name.localizedCaseInsensitiveContains(q) || $0.shortName.localizedCaseInsensitiveContains(q) }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach([SportLeague.premierLeague, .championsLeague, .laLiga, .serieA, .bundesliga, .nba, .nfl, .nhl, .mlb, .mls, .nwsl]) { lg in
                            let active = selectedLeague == lg
                            Button {
                                selectedLeague = lg
                            } label: {
                                HStack(spacing: 6) {
                                    OfficialLeagueLogoView(league: lg, size: 20, cornerRadius: 5)
                                    Text(lg.displayName).font(.system(size: 13, weight: .semibold))
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(active ? FjordTheme.cardElevated : FjordTheme.card, in: Capsule())
                                .overlay(Capsule().stroke(active ? Color.white : FjordTheme.border, lineWidth: 1))
                                .foregroundStyle(active ? Color.white : FjordTheme.mutedText)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal)
                    .padding(.vertical, 10)
                }

                if isLoading {
                    Spacer()
                    ProgressView("Loading \(selectedLeague.displayName) Teams...")
                        .tint(appState.appTheme.accentColor)
                    Spacer()
                } else {
                    List(filteredTeams) { team in
                        let followed = appState.pinnedTeams.contains(team.shortName)
                        Button {
                            HapticsManager.selection()
                            appState.togglePinnedTeam(team.shortName, logoURL: team.logoURL, leagueName: team.league.displayName)
                        } label: {
                            HStack(spacing: 12) {
                                ZStack {
                                    Circle().fill(Color.white.opacity(0.95)).frame(width: 34, height: 34)
                                    CachedLogoImage(url: team.logoURL) {
                                        Image(systemName: "shield.fill").foregroundStyle(.gray)
                                    }
                                    .padding(4)
                                    .frame(width: 32, height: 32)
                                }
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(team.shortName)
                                        .font(NuvioTypography.rowTitle)
                                        .foregroundStyle(.white)
                                    Text(team.name)
                                        .font(NuvioTypography.rowSubtitle)
                                        .foregroundStyle(FjordTheme.mutedText)
                                }
                                Spacer()
                                Image(systemName: followed ? "star.fill" : "star")
                                    .foregroundStyle(followed ? FjordTheme.starGold : FjordTheme.mutedText)
                            }
                        }
                    }
                    .searchable(text: $search, prompt: "Search teams...")
                }
            }
            .background(appState.appTheme.backgroundGradient.ignoresSafeArea())
            .navigationTitle("Pick Your Teams")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .foregroundStyle(appState.appTheme.accentColor)
                }
            }
            .task(id: selectedLeague) {
                isLoading = true
                teams = await SportsService.shared.fetchTeams(for: selectedLeague)
                isLoading = false
            }
        }
    }
}

struct ExcludeTitlesSheet: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) private var dismiss
    @State private var newExclusion: String = ""

    var body: some View {
        NavigationStack {
            List {
                Section("Add Title or Keyword to Hide") {
                    HStack {
                        TextField("e.g. Preseason, U21, Women", text: $newExclusion)
                        Button("Exclude") {
                            appState.addExcludedTitle(newExclusion)
                            newExclusion = ""
                        }
                        .foregroundStyle(appState.appTheme.accentColor)
                    }
                }
                Section("Excluded Titles") {
                    if appState.excludedTitles.isEmpty {
                        Text("No excluded titles yet.").foregroundStyle(.secondary)
                    } else {
                        ForEach(appState.excludedTitles, id: \.self) { item in
                            HStack {
                                Text(item)
                                Spacer()
                                Button {
                                    appState.removeExcludedTitle(item)
                                } label: {
                                    Image(systemName: "trash").foregroundStyle(FjordTheme.liveRed)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Exclude Titles")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

struct AssignNetworkChannelSheet: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) private var dismiss
    let network: SportsNetworkDefinition
    @State private var query: String = ""
    @State private var results: [Channel] = []

    var body: some View {
        NavigationStack {
            List(query.isEmpty ? Array(appState.filteredChannels.prefix(60)) : results) { channel in
                Button {
                    appState.setManualNetworkOverride(networkID: network.id, channelID: channel.id)
                    appState.showToast("Assigned \(network.name)")
                    dismiss()
                } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(appState.displayName(for: channel))
                            .font(NuvioTypography.rowTitle)
                            .foregroundStyle(.white)
                        Text(channel.group)
                            .font(NuvioTypography.rowSubtitle)
                            .foregroundStyle(FjordTheme.mutedText)
                    }
                }
            }
            .searchable(text: $query, prompt: "Search playlist for \(network.name)...")
            .task(id: query) {
                try? await Task.sleep(nanoseconds: 150_000_000)
                results = await appState.searchChannelsAsync(query: query, limit: 60)
            }
            .navigationTitle("Choose \(network.name)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }
}

struct NetworkFeedsPickerSheet: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) private var dismiss
    let network: SportsNetworkDefinition
    let channels: [Channel]

    var body: some View {
        NavigationStack {
            List(channels) { channel in
                Button {
                    HapticsManager.light()
                    appState.play(channel)
                    dismiss()
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(appState.displayName(for: channel))
                                .font(NuvioTypography.rowTitle)
                                .foregroundStyle(.white)
                            HStack(spacing: 6) {
                                Text(channel.group)
                                    .font(.caption)
                                    .foregroundStyle(FjordTheme.mutedText)
                                ForEach(appState.qualityBadges(for: channel), id: \.self) { badge in
                                    Text(badge)
                                        .font(.system(size: 9, weight: .bold))
                                        .foregroundStyle(.white)
                                        .padding(.horizontal, 5)
                                        .padding(.vertical, 1)
                                        .background(appState.appTheme.accentColor.opacity(0.35), in: Capsule())
                                }
                            }
                        }
                        Spacer()
                        Image(systemName: "play.circle.fill")
                            .font(.title3)
                            .foregroundStyle(appState.appTheme.accentColor)
                    }
                }
            }
            .navigationTitle("\(network.name) (\(channels.count))")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
        }
    }
}

// MARK: - Match Center Sheet (Streams with Match Reason Badges + Live Stats + Timeline + Lineups)

enum MatchCenterTab: String, CaseIterable, Identifiable {
    case streams = "Streams"
    case stats = "Stats"
    case timeline = "Timeline"
    case lineups = "Lineups"
    var id: String { rawValue }
}

struct EventChannelsSheet: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) private var dismiss
    let event: SportEvent

    @State private var selectedTab: MatchCenterTab = .streams
    @State private var searchText = ""
    @State private var searchResults: [Channel] = []
    @State private var summary: MatchSummary?
    @State private var isLoadingSummary: Bool = false

    private var matchedDetails: [MatchedChannel] {
        appState.matchedDetails(for: event)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                VStack(spacing: 8) {
                    HStack {
                        HStack(spacing: 6) {
                            OfficialLeagueLogoView(league: event.league, size: 18, cornerRadius: 4)
                            Text(event.league.displayName)
                                .font(.caption2.bold())
                                .foregroundStyle(.white)
                        }
                        Spacer()
                        Text(event.isLive ? "LIVE • \(event.statusText)" : event.statusText)
                            .font(.caption2.bold())
                            .foregroundStyle(event.isLive ? FjordTheme.liveRed : Color.secondary)
                    }

                    HStack(spacing: 12) {
                        VStack(spacing: 4) {
                            CachedLogoImage(url: event.awayLogo) {
                                Image(systemName: "shield.fill").foregroundStyle(.secondary)
                            }
                            .frame(width: 34, height: 34)
                            Text(event.awayTeam)
                                .font(.caption.bold())
                                .foregroundStyle(.white)
                                .lineLimit(1)
                        }
                        .frame(maxWidth: .infinity)

                        Text(appState.hideScores ? "— : —" : "\(event.awayScore) - \(event.homeScore)")
                            .font(.title2.monospacedDigit().bold())
                            .foregroundStyle(.white)

                        VStack(spacing: 4) {
                            CachedLogoImage(url: event.homeLogo) {
                                Image(systemName: "shield.fill").foregroundStyle(.secondary)
                            }
                            .frame(width: 34, height: 34)
                            Text(event.homeTeam)
                                .font(.caption.bold())
                                .foregroundStyle(.white)
                                .lineLimit(1)
                        }
                        .frame(maxWidth: .infinity)
                    }

                    if let venue = summary?.venue, !venue.isEmpty {
                        Text(venue)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }

                    Picker("Match Center", selection: $selectedTab) {
                        ForEach(MatchCenterTab.allCases) { tab in
                            Text(tab.rawValue).tag(tab)
                        }
                    }
                    .pickerStyle(.segmented)
                }
                .padding()
                .background(FjordTheme.card)

                switch selectedTab {
                case .streams:
                    streamsTab
                case .stats:
                    statsTab
                case .timeline:
                    timelineTab
                case .lineups:
                    lineupsTab
                }
            }
            .background(FjordTheme.canvas.ignoresSafeArea())
            .navigationTitle("Match Center")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
            .task {
                isLoadingSummary = true
                summary = try? await SportsService.shared.fetchMatchSummary(for: event)
                isLoadingSummary = false
            }
            .task(id: searchText) {
                try? await Task.sleep(nanoseconds: 150_000_000)
                searchResults = await appState.searchChannelsAsync(query: searchText, limit: 30)
            }
        }
    }

    private var streamsTab: some View {
        List {
            Section("Verified Matched Channels") {
                if matchedDetails.isEmpty {
                    Text("Not on your channels automatically. Search your playlist below to assign & pin a stream for this game.")
                        .foregroundStyle(.secondary)
                        .font(.subheadline)
                } else {
                    ForEach(matchedDetails) { item in
                        let channel = item.channel
                        Button {
                            HapticsManager.light()
                            appState.play(channel, expand: true, forEvent: event)
                            dismiss()
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 3) {
                                    HStack(spacing: 6) {
                                        Text(appState.displayName(for: channel))
                                            .font(NuvioTypography.rowTitle)
                                            .foregroundStyle(.white)
                                            .lineLimit(1)
                                        Text(item.reason.rawValue)
                                            .font(.system(size: 9, weight: .heavy))
                                            .foregroundStyle(item.reason == .directMatchup || item.reason == .pinned ? Color.black : Color.white)
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 2)
                                            .background(
                                                (item.reason == .directMatchup || item.reason == .pinned ? FjordTheme.matchGreen : appState.appTheme.accentColor.opacity(0.45)),
                                                in: Capsule()
                                            )
                                    }
                                    HStack(spacing: 6) {
                                        Text(channel.group)
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                        ForEach(appState.qualityBadges(for: channel), id: \.self) { badge in
                                            Text(badge)
                                                .font(.system(size: 9, weight: .bold))
                                                .foregroundStyle(.white)
                                                .padding(.horizontal, 5)
                                                .padding(.vertical, 1)
                                                .background(Color.white.opacity(0.16), in: Capsule())
                                        }
                                    }
                                }
                                Spacer()
                                Image(systemName: "play.circle.fill")
                                    .font(.title3)
                                    .foregroundStyle(appState.appTheme.accentColor)
                            }
                        }
                    }
                }
            }

            Section("Fix Channel (Pin Override)") {
                TextField("Search playlist...", text: $searchText)
                ForEach(searchResults) { channel in
                    Button {
                        appState.setManualOverride(eventID: event.id, channelID: channel.id)
                        appState.play(channel, expand: true, forEvent: event)
                        dismiss()
                    } label: {
                        HStack {
                            VStack(alignment: .leading) {
                                Text(appState.displayName(for: channel))
                                Text(channel.group).font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            Image(systemName: "pin.fill").foregroundStyle(appState.appTheme.accentColor)
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var statsTab: some View {
        if isLoadingSummary {
            Spacer()
            ProgressView("Loading Match Stats...").tint(appState.appTheme.accentColor)
            Spacer()
        } else if let stats = summary?.stats, !stats.isEmpty {
            List(stats) { row in
                HStack {
                    Text(row.awayValue)
                        .font(.subheadline.monospacedDigit().bold())
                        .foregroundStyle(.white)
                        .frame(width: 68, alignment: .leading)
                    Text(row.label)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .center)
                    Text(row.homeValue)
                        .font(.subheadline.monospacedDigit().bold())
                        .foregroundStyle(appState.appTheme.secondaryAccent)
                        .frame(width: 68, alignment: .trailing)
                }
            }
        } else {
            Spacer()
            ContentUnavailableView("No Stats Yet", systemImage: "chart.bar", description: Text("Team stats appear once the match begins."))
            Spacer()
        }
    }

    @ViewBuilder
    private var timelineTab: some View {
        if isLoadingSummary {
            Spacer()
            ProgressView("Loading Match Timeline...").tint(appState.appTheme.accentColor)
            Spacer()
        } else if let events = summary?.keyEvents, !events.isEmpty {
            List(events) { item in
                HStack(alignment: .top, spacing: 10) {
                    Text(item.clock)
                        .font(.caption.monospacedDigit().bold())
                        .foregroundStyle(appState.appTheme.secondaryAccent)
                        .frame(width: 48, alignment: .leading)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(item.title)
                            .font(.subheadline.bold())
                            .foregroundStyle(.white)
                        if !item.detail.isEmpty && item.detail != item.title {
                            Text(item.detail)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
        } else {
            Spacer()
            ContentUnavailableView("No Timeline Events", systemImage: "clock", description: Text("Goals, cards, and scoring plays will appear here."))
            Spacer()
        }
    }

    @ViewBuilder
    private var lineupsTab: some View {
        if isLoadingSummary {
            Spacer()
            ProgressView("Loading Lineups...").tint(appState.appTheme.accentColor)
            Spacer()
        } else if let lineups = summary?.lineups, !lineups.isEmpty {
            List {
                ForEach(lineups) { team in
                    Section(team.formation.isEmpty ? team.teamName : "\(team.teamName) (\(team.formation))") {
                        ForEach(team.players.filter { $0.isStarter }) { player in
                            HStack {
                                Text(player.jersey.isEmpty ? "•" : "#\(player.jersey)")
                                    .font(.caption.monospacedDigit().bold())
                                    .foregroundStyle(appState.appTheme.secondaryAccent)
                                    .frame(width: 34, alignment: .leading)
                                Text(player.name)
                                    .font(.subheadline)
                                    .foregroundStyle(.white)
                                Spacer()
                                Text(player.position)
                                    .font(.caption2.bold())
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
        } else {
            Spacer()
            ContentUnavailableView("Lineups Not Published", systemImage: "person.3", description: Text("Starting lineups typically post 60 minutes before kickoff."))
            Spacer()
        }
    }
}
FS_EOF

cat << 'FS_EOF' > "Sources/HomeView.swift"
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
                            .font(NuvioTypography.sectionHeader)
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
                        .font(NuvioTypography.sectionHeader)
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

    private static let heroPalettes: [(ClubRGB, ClubRGB)] = [
        (ClubRGB(r: 0.14, g: 0.22, b: 0.48), ClubRGB(r: 0.42, g: 0.10, b: 0.16)),
        (ClubRGB(r: 0.30, g: 0.12, b: 0.38), ClubRGB(r: 0.10, g: 0.20, b: 0.34)),
        (ClubRGB(r: 0.38, g: 0.22, b: 0.08), ClubRGB(r: 0.14, g: 0.14, b: 0.26)),
        (ClubRGB(r: 0.08, g: 0.30, b: 0.28), ClubRGB(r: 0.26, g: 0.12, b: 0.18))
    ]

    private var gradientPair: (Color, Color) {
        let idx = abs((event.awayTeam + event.homeTeam).hashValue) % Self.heroPalettes.count
        return ClubColorDirectory.matchColors(for: event, fallbackPair: Self.heroPalettes[idx])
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
FS_EOF

cat << 'FS_EOF' > "Sources/SettingsView.swift"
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

                    Button {
                        appState.clearChannelCache()
                        appState.showToast("Channel cache cleared")
                    } label: {
                        Label("Clear Local Channel Cache", systemImage: "trash")
                            .font(.subheadline.bold())
                            .foregroundStyle(FjordTheme.liveRed)
                    }
                    .buttonStyle(.plain)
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
FS_EOF

cat << 'FS_EOF' > "Sources/LibraryView.swift"
import SwiftUI

struct LibraryView: View {
    @EnvironmentObject var appState: AppState
    @State private var selectedSubTab: LibrarySubTab = .channels
    @State private var newTeamName: String = ""
    @State private var selectedEvent: SportEvent?

    private var reminderEvents: [SportEvent] {
        appState.allKnownEvents
            .filter { appState.scheduledAlertEventIDs.contains($0.id) }
            .sorted { $0.startTime < $1.startTime }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                // Top-Right Nuvio Settings Avatar Row
                HStack {
                    Spacer()
                    NuvioSettingsButton {
                        appState.isSettingsPresented = true
                    }
                }

                // Bold Nuvio Display Title
                HStack(alignment: .center) {
                    Text("Library")
                        .nuvioDisplayTitle()
                    Spacer()
                    Button {
                        HapticsManager.light()
                        appState.isMultiViewPresented = true
                    } label: {
                        Image(systemName: "rectangle.grid.2x2")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(Color.white.opacity(0.85))
                            .frame(width: 36, height: 36)
                    }
                    .buttonStyle(.plain)
                }

                // Outlined Nuvio Sub-Tab Pills
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(LibrarySubTab.allCases) { tab in
                            let active = selectedSubTab == tab
                            Button {
                                HapticsManager.selection()
                                selectedSubTab = tab
                            } label: {
                                Text(tab.rawValue)
                                    .font(.subheadline.weight(active ? .bold : .semibold))
                                    .padding(.horizontal, 16)
                                    .padding(.vertical, 8)
                                    .background(
                                        active ? FjordTheme.cardElevated : Color.clear,
                                        in: Capsule()
                                    )
                                    .overlay(
                                        Capsule().stroke(
                                            active ? Color.white.opacity(0.7) : Color.white.opacity(0.18),
                                            lineWidth: active ? 1.3 : 1
                                        )
                                    )
                                    .foregroundStyle(active ? Color.white : FjordTheme.mutedText)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                // Content
                switch selectedSubTab {
                case .channels:
                    savedChannelsSection
                case .teamsAndLeagues:
                    teamsAndLeaguesSection
                case .reminders:
                    remindersSection
                }
            }
            .padding(.horizontal)
            .padding(.top, 6)
            .padding(.bottom, 120)
        }
        .background(appState.appTheme.backgroundGradient.ignoresSafeArea())
        .sheet(item: $selectedEvent) { event in
            EventChannelsSheet(event: event)
                .environmentObject(appState)
        }
    }

    @ViewBuilder
    private var savedChannelsSection: some View {
        if appState.favoriteChannels.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Text("Your library is empty")
                    .font(.headline.bold())
                    .foregroundStyle(.white)
                Text("Saved channels will appear here after you tap the bookmark icon in Live TV or Search.")
                    .font(.subheadline)
                    .foregroundStyle(FjordTheme.mutedText)
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .fjordCard(cornerRadius: 18)
        } else {
            LazyVStack(spacing: 0) {
                ForEach(appState.favoriteChannels) { channel in
                    ChannelRowCard(
                        channel: channel,
                        displayName: appState.displayName(for: channel),
                        qualityBadges: appState.qualityBadges(for: channel),
                        isPlaying: appState.activeChannel?.id == channel.id,
                        isFavorite: true,
                        onToggleFavorite: { appState.toggleFavorite(channel) }
                    )
                    .onTapGesture {
                        HapticsManager.light()
                        appState.play(channel)
                    }
                }
            }
            .background(FjordTheme.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(FjordTheme.border, lineWidth: 1))
        }
    }

    private var teamsAndLeaguesSection: some View {
        VStack(alignment: .leading, spacing: 18) {
            // Pinned Teams Card
            VStack(alignment: .leading, spacing: 12) {
                Text("Pinned Teams")
                    .font(.headline.bold())
                    .foregroundStyle(.white)

                if appState.pinnedTeams.isEmpty {
                    Text("Add your favorite teams below to prioritize their matches in Home, Sports, and Following.")
                        .font(.caption)
                        .foregroundStyle(FjordTheme.mutedText)
                } else {
                    ForEach(Array(appState.pinnedTeams).sorted(), id: \.self) { team in
                        HStack {
                            Image(systemName: "pin.fill")
                                .font(.caption)
                                .foregroundStyle(.white)
                            Text(team)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.white)
                            Spacer()
                            Button {
                                HapticsManager.light()
                                appState.togglePinnedTeam(team)
                                appState.showToast("Unpinned \(team)")
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundStyle(FjordTheme.mutedText)
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.vertical, 4)
                    }
                }

                HStack(spacing: 8) {
                    TextField("Add team (e.g. Man United, Arsenal)", text: $newTeamName)
                        .font(.subheadline)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 9)
                        .background(FjordTheme.cardElevated, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .foregroundStyle(.white)
                    Button("Add") {
                        let trimmed = newTeamName.trimmingCharacters(in: .whitespacesAndNewlines)
                        if !trimmed.isEmpty {
                            HapticsManager.light()
                            appState.togglePinnedTeam(trimmed)
                            appState.showToast("Pinned \(trimmed)")
                            newTeamName = ""
                        }
                    }
                    .font(.subheadline.bold())
                    .padding(.horizontal, 16)
                    .padding(.vertical, 9)
                    .background(Color.white, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .foregroundStyle(.black)
                    .buttonStyle(.plain)
                }
            }
            .padding(16)
            .fjordCard(cornerRadius: 18)

            // Followed Leagues Quick Picker
            VStack(alignment: .leading, spacing: 12) {
                Text("Followed Leagues")
                    .font(.headline.bold())
                    .foregroundStyle(.white)

                ForEach(SportCategory.allCases) { category in
                    Text(category.rawValue.uppercased())
                        .font(.caption2.bold())
                        .tracking(1.1)
                        .foregroundStyle(FjordTheme.mutedText)
                        .padding(.top, 4)

                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 135), spacing: 8)], spacing: 8) {
                        ForEach(SportLeague.allCases.filter { $0.category == category }) { league in
                            let isFav = appState.favoriteLeagues.contains(league)
                            Button {
                                HapticsManager.selection()
                                appState.toggleFavoriteLeague(league)
                                appState.showToast(isFav ? "Unfollowed \(league.displayName)" : "Following \(league.displayName)")
                            } label: {
                                HStack(spacing: 6) {
                                    OfficialLeagueLogoView(league: league, size: 20, cornerRadius: 5)
                                    Text(league.displayName)
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(isFav ? Color.white : FjordTheme.mutedText)
                                        .lineLimit(1)
                                    Spacer()
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 9)
                                .background(isFav ? FjordTheme.cardElevated : Color.clear, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                                        .stroke(isFav ? Color.white.opacity(0.45) : FjordTheme.border, lineWidth: 1)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .padding(16)
            .fjordCard(cornerRadius: 18)
        }
    }

    @ViewBuilder
    private var remindersSection: some View {
        if reminderEvents.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Text("No kickoff reminders")
                    .font(.headline.bold())
                    .foregroundStyle(.white)
                Text("Tap the bell icon on any upcoming match card in Sports to get notified 10 minutes before kickoff.")
                    .font(.subheadline)
                    .foregroundStyle(FjordTheme.mutedText)
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .fjordCard(cornerRadius: 18)
        } else {
            LazyVStack(spacing: 12) {
                ForEach(reminderEvents) { event in
                    NuvioGradientMatchCard(
                        event: event,
                        matchedChannels: appState.matchedChannels(for: event),
                        hideScores: appState.hideScores,
                        isPinned: appState.isEventPinned(event),
                        hasAlert: true,
                        gradientStyle: appState.cardGradientStyle,
                        onToggleAlert: { Task { await appState.toggleKickoffAlert(for: event) } }
                    )
                    .onTapGesture { selectedEvent = event }
                }
            }
        }
    }
}
FS_EOF

cat << 'FS_EOF' > "Sources/ContentView.swift"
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
                                    .font(.system(size: 17, weight: .semibold))
                                Text(tab.rawValue)
                                    .font(NuvioTypography.tabLabel)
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
FS_EOF

git add -A
git commit -m "F Sport v8: Full Nuvio Sports Hub UI, official logos, club-color gradients, Nuvio typography, Nuvio player overlay, background PiP handoff, real kickoff times & fixed standings" || echo "No changes to commit"
git push
echo "F Sport v8 pushed to FSport! Check the Actions tab on GitHub."
