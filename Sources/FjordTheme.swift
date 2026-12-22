import SwiftUI

enum FjordTheme {
    // Nuvio-matched OLED Black & Neutral Charcoal palette
    static let canvas = Color.black                                         // #000000 Pure OLED Black
    static let canvasDeep = Color(red: 0.04, green: 0.04, blue: 0.045)      // Subtle top charcoal wash
    static let card = Color(red: 0.082, green: 0.082, blue: 0.09)           // #151517 Nuvio dark card
    static let cardElevated = Color(red: 0.125, green: 0.125, blue: 0.135)  // #202022 Elevated pill/card
    static let border = Color.white.opacity(0.09)
    static let borderStrong = Color.white.opacity(0.22)

    // Neutral Nuvio accents (crisp white & soft silver)
    static let electricBlue = Color.white.opacity(0.92)                     // Primary crisp highlight
    static let iceCyan = Color.white                                        // Secondary crisp highlight
    static let deepBlue = Color(red: 0.16, green: 0.16, blue: 0.18)         // Neutral charcoal badge fill
    static let mutedText = Color(white: 0.62)

    // Semantic status accents (only for live status, matched feeds, and warnings)
    static let liveRed = Color(red: 0.96, green: 0.24, blue: 0.28)
    static let matchGreen = Color(red: 0.18, green: 0.82, blue: 0.48)
    static let amber = Color(red: 0.96, green: 0.64, blue: 0.12)

    static var backgroundGradient: LinearGradient {
        LinearGradient(
            colors: [canvas, canvas],
            startPoint: .top,
            endPoint: .bottom
        )
    }

    static var blueAccentGradient: LinearGradient {
        LinearGradient(
            colors: [Color.white, Color(white: 0.78)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
}

struct FjordCardStyle: ViewModifier {
    var highlighted: Bool = false
    var cornerRadius: CGFloat = 16

    func body(content: Content) -> some View {
        content
            .background(FjordTheme.card, in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(
                        highlighted ? Color.white.opacity(0.45) : FjordTheme.border,
                        lineWidth: highlighted ? 1.4 : 1
                    )
            )
    }
}

extension View {
    func fjordCard(highlighted: Bool = false, cornerRadius: CGFloat = 16) -> some View {
        modifier(FjordCardStyle(highlighted: highlighted, cornerRadius: cornerRadius))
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

struct SkeletonRowPlaceholder: View {
    var body: some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 10).fill(FjordTheme.cardElevated).frame(width: 44, height: 44)
            VStack(alignment: .leading, spacing: 6) {
                RoundedRectangle(cornerRadius: 5).fill(FjordTheme.cardElevated).frame(width: 150, height: 13)
                RoundedRectangle(cornerRadius: 5).fill(FjordTheme.cardElevated).frame(width: 90, height: 10)
            }
            Spacer()
        }
        .padding(12)
        .fjordCard(cornerRadius: 14)
        .skeletonShimmer()
    }
}

// MARK: - Floating Toast Pill

struct NuvioToastPill: View {
    let message: String

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "checkmark.circle.fill")
                .font(.caption.bold())
                .foregroundStyle(.white)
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
