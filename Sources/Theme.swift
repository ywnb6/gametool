import SwiftUI

enum Theme {
    static let primary = Color(red: 0.22, green: 0.45, blue: 0.93)
    static let primaryDark = Color(red: 0.16, green: 0.36, blue: 0.86)
    static let cardBG = Color.white
    static let pageBG = LinearGradient(
        colors: [Color(red: 0.93, green: 0.96, blue: 1.0), Color(red: 0.98, green: 0.99, blue: 1.0)],
        startPoint: .top, endPoint: .bottom)
    static let border = Color(red: 0.88, green: 0.91, blue: 0.96)
    static let ok = Color(red: 0.18, green: 0.72, blue: 0.38)
    static let danger = Color(red: 0.90, green: 0.26, blue: 0.26)
    static let subtitle = Color.black.opacity(0.45)
}

struct AppCardBorder: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(RoundedRectangle(cornerRadius: 16).fill(Theme.cardBG))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.border, lineWidth: 1))
    }
}
extension View { func appCard() -> some View { modifier(AppCardBorder()) } }

struct ProminentButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundColor(.white)
            .frame(maxWidth: .infinity, minHeight: 50)
            .background(RoundedRectangle(cornerRadius: 12)
                .fill(LinearGradient(colors: [Theme.primary, Theme.primaryDark],
                                     startPoint: .leading, endPoint: .trailing)))
            .opacity(configuration.isPressed ? 0.85 : 1)
    }
}

struct OutlinedButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundColor(Theme.primary)
            .frame(maxWidth: .infinity, minHeight: 50)
            .background(RoundedRectangle(cornerRadius: 12).fill(Color(red: 0.95, green: 0.97, blue: 1.0)))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.primary.opacity(0.4), lineWidth: 1))
            .opacity(configuration.isPressed ? 0.85 : 1)
    }
}
