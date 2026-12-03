import SwiftUI

/// ParkinKind's Velvet Sunrise palette. Semantic colours adapt to system appearance.
enum PDColors {
    static let page = adaptive(0xFBF5F4, dark: 0x211923)
    static let surface = adaptive(0xFFFFFF, dark: 0x302331)
    static let ink = adaptive(0x342535, dark: 0xFAF2F5)
    static let teal = adaptive(0x492641, dark: 0xF0BDCF)
    static let actionFill = Color(red: 0x49 / 255.0, green: 0x26 / 255.0, blue: 0x41 / 255.0)
    static let onAction = Color.white
    static let jade = adaptive(0x78405E, dark: 0xE3A6A0)
    static let sage = adaptive(0xF5DFE7, dark: 0x483247)
    static let navy = adaptive(0x492641, dark: 0xF0BDCF)
    static let blue = adaptive(0x78405E, dark: 0xE3A6A0)
    static let blueFill = adaptive(0x78405E, dark: 0x78405E)
    static let chartSurface = adaptive(0xFFFFFF, dark: 0x302331)
    static let line = Color(uiColor: .separator)
    static let danger = adaptive(0x92342B, dark: 0xFF8576)
    static let cardGradient = LinearGradient(
        colors: [surface, sage], startPoint: .topLeading, endPoint: .bottomTrailing
    )
    static let brandGradient = LinearGradient(
        colors: [
            adaptive(0x492641, dark: 0xF5DFE7),
            adaptive(0x78405E, dark: 0xE3A6A0),
            adaptive(0xE3A6A0, dark: 0xF0BDCF)
        ],
        startPoint: .leading,
        endPoint: .trailing
    )
    static let welcomeGradient = LinearGradient(
        colors: [adaptive(0xFBF5F4, dark: 0x211923), adaptive(0xF5DFE7, dark: 0x483247),
                 adaptive(0xE3A6A0, dark: 0x78405E)],
        startPoint: .topLeading, endPoint: .bottomTrailing
    )

    private static func adaptive(_ light: UInt32, dark: UInt32) -> Color {
        Color(uiColor: UIColor { traits in
            let hex = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: CGFloat((hex >> 16) & 0xFF) / 255,
                           green: CGFloat((hex >> 8) & 0xFF) / 255,
                           blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
        })
    }
}

enum PDLayout {
    static let screenPadding: CGFloat = 20
    static let sectionSpacing: CGFloat = 20
    static let cardRadius: CGFloat = 18
    static let primaryTarget: CGFloat = 64
}

/// Calm, predictable animation defaults for the ParkinKind native interface.
/// Each token is intentionally short and highly damped. Callers must pass the
/// system Reduce Motion setting; the returned `nil` removes app-authored motion.
enum ParkinKindMotion {
    enum Token {
        case buttonPress
        case selection
        case cardExpansion
        case screenTransition
        case modalPresentation
        case bottomSheet
        case chartUpdate
        case audioMeter
        case successConfirmation
        case loadingTransition
        case welcome
        case logo
    }

    static func animation(_ token: Token, reduceMotion: Bool) -> Animation? {
        guard !reduceMotion else { return nil }
        switch token {
        case .buttonPress:
            return .spring(response: 0.20, dampingFraction: 0.94, blendDuration: 0.02)
        case .selection:
            return .spring(response: 0.30, dampingFraction: 0.92, blendDuration: 0.02)
        case .cardExpansion:
            return .spring(response: 0.34, dampingFraction: 0.94, blendDuration: 0.02)
        case .screenTransition:
            return .spring(response: 0.28, dampingFraction: 0.96, blendDuration: 0.02)
        case .modalPresentation:
            return .spring(response: 0.36, dampingFraction: 0.94, blendDuration: 0.02)
        case .bottomSheet:
            return .spring(response: 0.40, dampingFraction: 0.96, blendDuration: 0.02)
        case .chartUpdate:
            return .spring(response: 0.40, dampingFraction: 0.96, blendDuration: 0.02)
        case .audioMeter:
            return .easeOut(duration: 0.14)
        case .successConfirmation:
            return .easeOut(duration: 0.18)
        case .loadingTransition:
            return .easeInOut(duration: 0.20)
        case .welcome:
            return .spring(response: 0.46, dampingFraction: 0.96, blendDuration: 0.03)
        case .logo:
            return .spring(response: 0.56, dampingFraction: 0.97, blendDuration: 0.03)
        }
    }
}

/// Original scalable double-arch mark. The geometry is shared with the
/// checked-in SVG and generated raster app icons.
struct PDBridgeArch: Shape {
    let secondary: Bool

    func path(in rect: CGRect) -> Path {
        func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: rect.minX + rect.width * x, y: rect.minY + rect.height * y)
        }
        var path = Path()
        if secondary {
            path.move(to: point(0.43, 0.70))
            path.addCurve(to: point(0.90, 0.70), control1: point(0.55, 0.37), control2: point(0.77, 0.37))
            path.addLine(to: point(0.75, 0.70))
            path.addCurve(to: point(0.57, 0.70), control1: point(0.68, 0.54), control2: point(0.61, 0.54))
        } else {
            path.move(to: point(0.10, 0.70))
            path.addCurve(to: point(0.73, 0.70), control1: point(0.23, 0.27), control2: point(0.55, 0.27))
            path.addLine(to: point(0.57, 0.70))
            path.addCurve(to: point(0.26, 0.70), control1: point(0.49, 0.49), control2: point(0.35, 0.49))
        }
        path.closeSubpath()
        return path
    }
}

struct PDBridgeMark: View {
    var tiled = false

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                if tiled {
                    RoundedRectangle(cornerRadius: geometry.size.width * 0.22, style: .continuous)
                        .fill(PDColors.surface)
                }
                PDBridgeArch(secondary: false)
                    .fill(PDColors.brandGradient)
                PDBridgeArch(secondary: true)
                    .fill(PDColors.brandGradient)
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
    }
}

struct PDWelcomeLandscape: View {
    var body: some View {
        GeometryReader { geometry in
            let width = geometry.size.width
            let height = geometry.size.height
            ZStack {
                Path { path in
                    path.move(to: CGPoint(x: 0, y: height * 0.30))
                    path.addCurve(to: CGPoint(x: width, y: height * 0.44),
                                  control1: CGPoint(x: width * 0.35, y: height * 0.31),
                                  control2: CGPoint(x: width * 0.53, y: height * 0.68))
                    path.addLine(to: CGPoint(x: width, y: height))
                    path.addLine(to: CGPoint(x: 0, y: height))
                }.fill(PDColors.welcomeGradient)
                Path { path in
                    path.move(to: CGPoint(x: 0, y: height * 0.68))
                    path.addCurve(to: CGPoint(x: width, y: height * 0.37),
                                  control1: CGPoint(x: width * 0.42, y: height * 0.98),
                                  control2: CGPoint(x: width * 0.68, y: height * 0.12))
                    path.addLine(to: CGPoint(x: width, y: height))
                    path.addLine(to: CGPoint(x: 0, y: height))
                }.fill(LinearGradient(
                    colors: [PDColors.jade.opacity(0.24), PDColors.sage.opacity(0.72)],
                    startPoint: .topTrailing, endPoint: .bottomLeading
                ))
            }
        }
        .accessibilityHidden(true)
    }
}

struct PDSymptomCard: View {
    let title: String
    let symbol: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 7) {
                Image(systemName: symbol)
                    .font(.system(size: 28, weight: .medium))
                    .accessibilityHidden(true)
                Text(title)
                    .font(.headline.weight(.semibold))
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .foregroundColor(PDColors.teal)
            .frame(maxWidth: .infinity, minHeight: 84)
            .padding(6)
            .background(PDColors.cardGradient)
            .clipShape(RoundedRectangle(cornerRadius: PDLayout.cardRadius))
            .shadow(color: PDColors.ink.opacity(0.08), radius: 10, x: 0, y: 4)
            .contentShape(RoundedRectangle(cornerRadius: PDLayout.cardRadius))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
    }
}
