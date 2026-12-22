import SwiftUI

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

// MARK: - Hex Color Parsing for Real ESPN Club Colors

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

    /// Returns a rich, readable version of a team hex color (avoids near-white or near-black washes)
    static func clubColor(primaryHex: String?, alternateHex: String?, fallback: Color) -> Color {
        func usable(_ hex: String?) -> Color? {
            guard let raw = hex?.trimmingCharacters(in: CharacterSet.alphanumerics.inverted),
                  raw.count == 6,
                  let val = UInt64(raw, radix: 16) else { return nil }
            let r = Double((val >> 16) & 0xFF) / 255.0
            let g = Double((val >> 8) & 0xFF) / 255.0
            let b = Double(val & 0xFF) / 255.0
            let luminance = 0.2126 * r + 0.7152 * g + 0.0722 * b
            // Avoid almost pure white or pure black on dark cards
            if luminance > 0.86 || luminance < 0.05 { return nil }
            return Color(red: r, green: g, blue: b)
        }
        return usable(primaryHex) ?? usable(alternateHex) ?? fallback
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
    static let amber = Color(red: 0.96, green: 0.64, blue: 0.12)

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
            .font(.system(size: 32, weight: .heavy, design: .default))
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
