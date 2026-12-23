import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

enum GumroadColor {
    static let black = Color(hex: 0x000000)
    static let dark = Color(hex: 0x111111)
    static let card = Color(hex: 0x111111)
    static let cardElevated = Color(hex: 0x1A1A1A)
    static let border = Color(hex: 0x222222)
    static let borderLight = Color(hex: 0x333333)
    static let pink = Color(hex: 0xFF90E8)
    static let pinkDark = Color(hex: 0xE072C8)
    static let yellow = Color(hex: 0xFFD026)
    static let green = Color(hex: 0x22C55E)
    static let cyan = Color(hex: 0x38BDF8)
    static let purple = Color(hex: 0xA78BFA)
    static let textWhite = Color(hex: 0xFFFFFF)
    static let textMuted = Color(hex: 0x888888)
    static let textSubtle = Color(hex: 0x666666)
    static let textDim = Color(hex: 0x444444)
    static let textDark = Color(hex: 0x000000)
}

extension Color {
    init(hex: UInt32, alpha: Double = 1.0) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: alpha)
    }
}

enum GumroadFont {
    static func bold(_ size: CGFloat) -> Font { .system(size: size, weight: .bold) }
    static func semibold(_ size: CGFloat) -> Font { .system(size: size, weight: .semibold) }
    static func medium(_ size: CGFloat) -> Font { .system(size: size, weight: .medium) }
    static func regular(_ size: CGFloat) -> Font { .system(size: size, weight: .regular) }
    static func mono(_ size: CGFloat, weight: Font.Weight = .semibold) -> Font { .system(size: size, weight: weight, design: .monospaced) }
}

struct CardBackground: ViewModifier {
    var radius: CGFloat = 16
    var padding: CGFloat = 16
    var fill: Color = GumroadColor.card
    var border: Color = GumroadColor.border

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(fill, in: RoundedRectangle(cornerRadius: radius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .stroke(border, lineWidth: 1)
            )
    }
}

extension View {
    func cardStyle(radius: CGFloat = 16, padding: CGFloat = 16, fill: Color = GumroadColor.card, border: Color = GumroadColor.border) -> some View {
        modifier(CardBackground(radius: radius, padding: padding, fill: fill, border: border))
    }
}

#if canImport(UIKit)
enum Haptics {
    static func light() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }
    static func medium() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }
    static func success() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }
}
#endif
