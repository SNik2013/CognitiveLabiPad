import SwiftUI

// MARK: - Colours
extension Color {
    static let appBg       = Color(red: 0.059, green: 0.090, blue: 0.165)
    static let card        = Color(red: 0.118, green: 0.161, blue: 0.235)
    static let card2       = Color(red: 0.149, green: 0.204, blue: 0.290)
    static let card3       = Color(red: 0.200, green: 0.255, blue: 0.333)
    static let appBorder   = Color(red: 0.200, green: 0.255, blue: 0.333)
    static let appSuccess  = Color(red: 0.133, green: 0.773, blue: 0.369)
    static let appDanger   = Color(red: 0.937, green: 0.267, blue: 0.267)
    static let appWarning  = Color(red: 0.961, green: 0.620, blue: 0.043)
    static let textMuted   = Color(white: 0.58)
    static let textDim     = Color(white: 0.39)
}

// MARK: - Corner radius
extension CGFloat {
    static let r: CGFloat    = 12
    static let rSm: CGFloat  = 8
    static let rLg: CGFloat  = 16
}

// MARK: - ViewModifiers
struct CardStyle: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(Color.card)
            .clipShape(RoundedRectangle(cornerRadius: .r))
            .overlay(RoundedRectangle(cornerRadius: .r).stroke(Color.appBorder, lineWidth: 1))
    }
}

struct PrimaryButtonStyle: ButtonStyle {
    var color: Color = .blue
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundColor(.white)
            .padding(.vertical, 14)
            .padding(.horizontal, 28)
            .background(color.opacity(configuration.isPressed ? 0.75 : 1))
            .clipShape(RoundedRectangle(cornerRadius: .rSm))
    }
}

struct SecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundColor(.primary)
            .padding(.vertical, 14)
            .padding(.horizontal, 28)
            .background(Color.card3.opacity(configuration.isPressed ? 0.6 : 1))
            .clipShape(RoundedRectangle(cornerRadius: .rSm))
            .overlay(RoundedRectangle(cornerRadius: .rSm).stroke(Color.appBorder, lineWidth: 1))
    }
}

extension View {
    func cardStyle() -> some View { modifier(CardStyle()) }
}
