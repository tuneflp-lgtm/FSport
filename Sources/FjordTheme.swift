import SwiftUI

enum FjordTheme {
    // Black & Blue palette matched to the F SPORT metallic blue logo
    static let canvas = Color(red: 0.02, green: 0.024, blue: 0.032)          // #050608 OLED Black
    static let canvasDeep = Color(red: 0.035, green: 0.055, blue: 0.085)     // Subtle deep fjord navy wash
    static let card = Color(red: 0.055, green: 0.072, blue: 0.10)            // #0E121A
    static let cardElevated = Color(red: 0.08, green: 0.108, blue: 0.15)     // #141B26
    static let border = Color.white.opacity(0.08)
    static let electricBlue = Color(red: 0.09, green: 0.66, blue: 0.94)      // #18A8F0 logo metallic blue
    static let iceCyan = Color(red: 0.25, green: 0.82, blue: 1.0)            // #40D1FF logo highlight
    static let deepBlue = Color(red: 0.05, green: 0.30, blue: 0.56)          // #0D4D8F logo shadow blue
    static let liveRed = Color(red: 0.96, green: 0.22, blue: 0.28)           // Live game status dot
    static let matchGreen = Color(red: 0.16, green: 0.82, blue: 0.48)        // Confirmed matched feed
    static let amber = Color(red: 0.96, green: 0.64, blue: 0.12)             // Hide / warning action

    static var backgroundGradient: LinearGradient {
        LinearGradient(
            colors: [canvasDeep, canvas, canvas],
            startPoint: .top,
            endPoint: .bottom
        )
    }

    static var blueAccentGradient: LinearGradient {
        LinearGradient(
            colors: [iceCyan, electricBlue, deepBlue],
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
                        highlighted ? FjordTheme.electricBlue : FjordTheme.border,
                        lineWidth: highlighted ? 1.6 : 1
                    )
            )
    }
}

extension View {
    func fjordCard(highlighted: Bool = false, cornerRadius: CGFloat = 16) -> some View {
        modifier(FjordCardStyle(highlighted: highlighted, cornerRadius: cornerRadius))
    }
}

struct FSportBrandHeader: View {
    let vpnConnected: Bool
    var onMultiViewTap: (() -> Void)? = nil

    var body: some View {
        HStack(spacing: 12) {
            // Geometric F-Slash mark matching the metallic blue logo
            HStack(spacing: 3) {
                RoundedRectangle(cornerRadius: 2)
                    .fill(FjordTheme.blueAccentGradient)
                    .frame(width: 4, height: 22)
                    .rotationEffect(.degrees(16))
                RoundedRectangle(cornerRadius: 2)
                    .fill(FjordTheme.iceCyan)
                    .frame(width: 4, height: 18)
                    .rotationEffect(.degrees(16))
                    .offset(y: 2)
            }

            HStack(spacing: 5) {
                Text("F")
                    .font(.system(size: 20, weight: .black, design: .rounded))
                    .foregroundStyle(FjordTheme.blueAccentGradient)
                Text("SPORT")
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .tracking(4)
                    .foregroundStyle(.white)
            }

            Spacer()

            // Live VPN Status Indicator
            HStack(spacing: 5) {
                Image(systemName: vpnConnected ? "lock.shield.fill" : "shield.slash.fill")
                    .font(.caption2.bold())
                Text(vpnConnected ? "VPN" : "NO VPN")
                    .font(.caption2.weight(.bold))
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 5)
            .background(
                (vpnConnected ? FjordTheme.electricBlue : FjordTheme.amber).opacity(0.18),
                in: Capsule()
            )
            .overlay(
                Capsule().stroke(
                    (vpnConnected ? FjordTheme.electricBlue : FjordTheme.amber).opacity(0.5),
                    lineWidth: 1
                )
            )
            .foregroundStyle(vpnConnected ? FjordTheme.iceCyan : FjordTheme.amber)

            if let onMultiViewTap {
                Button(action: onMultiViewTap) {
                    Image(systemName: "rectangle.split.2x1.fill")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white)
                        .frame(width: 34, height: 34)
                        .background(FjordTheme.cardElevated, in: Circle())
                        .overlay(Circle().stroke(FjordTheme.border, lineWidth: 1))
                }
                .buttonStyle(.plain)
            }
        }
    }
}
