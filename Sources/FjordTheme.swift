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

// MARK: - Static Date Formatters (Zero Allocation on Scroll)

enum NuvioDateFormatters {
    static let clockShort: DateFormatter = {
        let df = DateFormatter()
        df.dateFormat = "h:mma"
        return df
    }()

    static let heroMeta: DateFormatter = {
        let df = DateFormatter()
        df.dateFormat = "EEE h:mm a"
        return df
    }()

    static let cardKickoff: DateFormatter = {
        let df = DateFormatter()
        df.dateFormat = "EEE d MMM h:mm a"
        return df
    }()

    static let dayPill: DateFormatter = {
        let df = DateFormatter()
        df.dateFormat = "EEE d"
        return df
    }()
}

// MARK: - Fast Disk + Memory Cached Logo Loader with ImageIO Downsampling (Zero Flicker, Low RAM)

final class RemoteImageCache {
    static let shared = RemoteImageCache()
    let cache = NSCache<NSString, UIImage>()
    private let diskDir: URL
    private let ioQueue = DispatchQueue(label: "com.fjordsports.logodisk", qos: .utility)

    private init() {
        cache.countLimit = 800
        let caches = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        diskDir = caches.appendingPathComponent("FSportLogos", isDirectory: true)
        try? FileManager.default.createDirectory(at: diskDir, withIntermediateDirectories: true)
    }

    private func fileURL(for url: URL) -> URL {
        let digest = url.absoluteString.utf8.reduce(into: UInt64(14695981039346656037)) { hash, byte in
            hash ^= UInt64(byte)
            hash &*= 1099511628211
        }
        return diskDir.appendingPathComponent("\(String(digest, radix: 16)).thumb")
    }

    func loadThumbnail(for url: URL, maxPixelSize: CGFloat = 144) async -> UIImage? {
        let key = "\(url.absoluteString)|\(Int(maxPixelSize))" as NSString
        if let cached = cache.object(forKey: key) {
            return cached
        }
        let diskURL = fileURL(for: url)
        if let diskImage = await Task.detached(priority: .utility, operation: { () -> UIImage? in
            guard FileManager.default.fileExists(atPath: diskURL.path),
                  let data = try? Data(contentsOf: diskURL) else { return nil }
            return Self.downsample(data: data, maxPixelSize: maxPixelSize)
        }).value {
            cache.setObject(diskImage, forKey: key)
            return diskImage
        }

        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            guard let img = await Task.detached(priority: .utility, operation: { () -> UIImage? in
                let thumb = Self.downsample(data: data, maxPixelSize: maxPixelSize)
                if let thumb, let png = thumb.pngData() {
                    try? png.write(to: diskURL, options: .atomic)
                }
                return thumb
            }).value else { return nil }
            cache.setObject(img, forKey: key)
            return img
        } catch {
            return nil
        }
    }

    nonisolated private static func downsample(data: Data, maxPixelSize: CGFloat) -> UIImage? {
        let options: [CFString: Any] = [kCGImageSourceShouldCache: false]
        guard let src = CGImageSourceCreateWithData(data as CFData, options as CFDictionary) else {
            return UIImage(data: data)
        }
        let thumbOpts: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixelSize
        ]
        if let cg = CGImageSourceCreateThumbnailAtIndex(src, 0, thumbOpts as CFDictionary) {
            return UIImage(cgImage: cg)
        }
        return UIImage(data: data)
    }

    func diskCacheBytes() -> Int64 {
        let fm = FileManager.default
        guard let files = try? fm.contentsOfDirectory(at: diskDir, includingPropertiesForKeys: [.fileSizeKey]) else {
            return 0
        }
        return files.reduce(0) { total, url in
            let size = (try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
            return total + Int64(size)
        }
    }

    func clearDiskCache() {
        cache.removeAllObjects()
        try? FileManager.default.removeItem(at: diskDir)
        try? FileManager.default.createDirectory(at: diskDir, withIntermediateDirectories: true)
    }

    func pruneIfNeeded(maxMB: Int) {
        let limitBytes = Int64(maxMB) * 1024 * 1024
        ioQueue.async { [diskDir] in
            let fm = FileManager.default
            guard let urls = try? fm.contentsOfDirectory(at: diskDir, includingPropertiesForKeys: [.contentModificationDateKey, .fileSizeKey]) else { return }
            var total: Int64 = 0
            var entries: [(url: URL, date: Date, size: Int64)] = []
            for u in urls {
                let vals = try? u.resourceValues(forKeys: [.contentModificationDateKey, .fileSizeKey])
                let sz = Int64(vals?.fileSize ?? 0)
                let dt = vals?.contentModificationDate ?? .distantPast
                total += sz
                entries.append((u, dt, sz))
            }
            guard total > limitBytes else { return }
            entries.sort { $0.date < $1.date }
            for entry in entries {
                try? fm.removeItem(at: entry.url)
                total -= entry.size
                if total <= limitBytes { break }
            }
        }
    }
}

struct CachedLogoImage<Placeholder: View>: View {
    let url: URL?
    var maxPixelSize: CGFloat = 144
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
            if let img = await RemoteImageCache.shared.loadThumbnail(for: url, maxPixelSize: maxPixelSize) {
                await MainActor.run {
                    self.loadedImage = img
                }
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
