import SwiftUI

extension Color {
    init(hex: String, alpha: Double = 1.0) {
        let h = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: h).scanHexInt64(&int)
        let r, g, b: UInt64
        switch h.count {
        case 6: (r,g,b) = ((int >> 16) & 0xFF, (int >> 8) & 0xFF, int & 0xFF)
        default: (r,g,b) = (0,0,0)
        }
        self.init(.sRGB, red: Double(r)/255, green: Double(g)/255, blue: Double(b)/255, opacity: alpha)
    }

    static let appBackground = Color(hex: "080808")
    static let appSurface = Color(hex: "121212")
    static let appCard = Color(hex: "191919")
    static let appCardAlt = Color(hex: "1E1E1E")
    static let appAccent = Color(hex: "E50914")
    static let appAccentDark = Color(hex: "A00008")
    static let appText = Color.white
    static let appTextSecondary = Color(hex: "A0A0A0")
    static let appBorder = Color(hex: "292929")
    static let appSuccess = Color(hex: "34C759")
    static let appWarning = Color(hex: "FFB020")
}

enum AppFont {
    static func hero() -> Font { .system(size: 30, weight: .bold, design: .rounded) }
    static func title() -> Font { .system(size: 24, weight: .bold, design: .rounded) }
    static func section() -> Font { .system(size: 18, weight: .semibold, design: .rounded) }
    static func body() -> Font { .system(size: 15, weight: .regular, design: .default) }
    static func bodyBold() -> Font { .system(size: 15, weight: .semibold, design: .default) }
    static func caption() -> Font { .system(size: 13, weight: .medium, design: .default) }
    static func small() -> Font { .system(size: 12, weight: .regular, design: .default) }
}

struct AppCardModifier: ViewModifier {
    var padding: CGFloat = 16
    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(Color.appCard)
            .overlay(RoundedRectangle(cornerRadius: 18).stroke(Color.appBorder, lineWidth: 1))
            .clipShape(RoundedRectangle(cornerRadius: 18))
    }
}

extension View {
    func appCard(padding: CGFloat = 16) -> some View { modifier(AppCardModifier(padding: padding)) }
    func appScreenBackground() -> some View {
        self.background(Color.appBackground.ignoresSafeArea())
    }
}

struct PrimaryButtonStyle: ButtonStyle {
    var filled: Bool = true
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 16, weight: .semibold, design: .rounded))
            .foregroundColor(filled ? .white : .appAccent)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(filled ? Color.appAccent : Color.clear)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(Color.appAccent, lineWidth: filled ? 0 : 1.5)
            )
            .scaleEffect(configuration.isPressed ? 0.97 : 1.0)
            .opacity(configuration.isPressed ? 0.9 : 1.0)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

struct ChipStyle: ViewModifier {
    var selected: Bool
    func body(content: Content) -> some View {
        content
            .font(.system(size: 13, weight: .semibold))
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(selected ? Color.appAccent.opacity(0.18) : Color.appSurface)
            .foregroundColor(selected ? .white : .appTextSecondary)
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(selected ? Color.appAccent : Color.appBorder, lineWidth: 1))
            .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

extension View {
    func chipStyle(selected: Bool) -> some View { modifier(ChipStyle(selected: selected)) }
}
