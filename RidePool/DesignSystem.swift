// DesignSystem.swift – RidePool
// Brand: black + white. Clean, minimal, no heavy color accents.

import SwiftUI

// MARK: - Brand Colors

extension Color {
    /// Brand black — primary actions, active states, labels
    static let rpPrimary     = Color(red: 0.08, green: 0.08, blue: 0.10)
    /// Sage green — success / earning (semantic, not brand)
    static let rpEmerald     = Color(red: 0.22, green: 0.58, blue: 0.43)
    /// Muted red — danger / alerts (semantic)
    static let rpRose        = Color(red: 0.78, green: 0.24, blue: 0.34)
    /// App background — near-white off-white
    static let rpBackground  = Color(red: 0.965, green: 0.963, blue: 0.968)
    /// Surface — pure white cards
    static let rpSurface     = Color.white
    /// Subtle tint used behind icons / pills — neutral light gray
    static let rpPrimaryTint = Color(red: 0.08, green: 0.08, blue: 0.10).opacity(0.07)
    /// Medium gray for secondary elements
    static let rpGray        = Color(red: 0.55, green: 0.55, blue: 0.57)
}

// MARK: - Matte Event Colors
// Soft, desaturated — used for event icon squares only.

extension Color {
    static let rpTerracotta  = Color(red: 0.80, green: 0.54, blue: 0.42)
    static let rpSlateBlue   = Color(red: 0.44, green: 0.60, blue: 0.80)
    static let rpDustyViolet = Color(red: 0.54, green: 0.50, blue: 0.80)
    static let rpSage        = Color(red: 0.36, green: 0.67, blue: 0.52)
    static let rpGoldMatte   = Color(red: 0.78, green: 0.63, blue: 0.38)
    static let rpRoseMatte   = Color(red: 0.78, green: 0.45, blue: 0.52)
}

// MARK: - Shadow helpers

extension View {
    /// Standard floating card shadow
    func cardShadow() -> some View {
        self.shadow(color: Color.black.opacity(0.07), radius: 16, x: 0, y: 5)
    }
    func subtleShadow() -> some View {
        self.shadow(color: Color.black.opacity(0.04), radius: 8, x: 0, y: 3)
    }
}

// MARK: - Card modifier

extension View {
    func rpCard(padding: CGFloat = 16, radius: CGFloat = 18) -> some View {
        self
            .padding(padding)
            .background(Color.rpSurface)
            .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
            .cardShadow()
    }
}

// MARK: - Button Styles

struct RPButtonStyle: ButtonStyle {
    var isFullWidth: Bool = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 15, weight: .semibold))
            .foregroundColor(.white)
            .padding(.vertical, 14)
            .padding(.horizontal, 20)
            .frame(maxWidth: isFullWidth ? .infinity : nil)
            .background(Color.rpPrimary)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.spring(response: 0.2), value: configuration.isPressed)
    }
}

struct RPOutlineButtonStyle: ButtonStyle {
    var isFullWidth: Bool = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 15, weight: .semibold))
            .foregroundColor(.rpPrimary)
            .padding(.vertical, 13)
            .padding(.horizontal, 20)
            .frame(maxWidth: isFullWidth ? .infinity : nil)
            .background(Color.rpSurface)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(Color.rpPrimary.opacity(0.25), lineWidth: 1.5)
            )
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.spring(response: 0.2), value: configuration.isPressed)
    }
}

// MARK: - Tag badge colors (muted, content-level — not brand)

extension String {
    var tagColor: Color {
        switch self {
        case "Dance":       return Color.rpDustyViolet
        case "Social":      return Color.rpSlateBlue
        case "Cultural":    return Color.rpTerracotta
        case "Food":        return Color.rpSage
        case "Tech":        return Color.rpSlateBlue
        case "Club":        return Color.rpRoseMatte
        case "Sports":      return Color.rpGoldMatte
        case "Arts":        return Color.rpDustyViolet
        case "Exhibition":  return Color.rpTerracotta
        case "Academic":    return Color.rpSlateBlue
        default:            return Color.rpGray
        }
    }
}

// MARK: - Toast

struct ToastModifier: ViewModifier {
    @Binding var message: String?

    func body(content: Content) -> some View {
        ZStack(alignment: .bottom) {
            content
            if let msg = message {
                Text(msg)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 12)
                    .background(Capsule().fill(Color.rpPrimary))
                    .padding(.bottom, 90)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .animation(.spring(response: 0.4), value: message)
                    .zIndex(999)
            }
        }
        .animation(.spring(response: 0.4), value: message)
    }
}

extension View {
    func toastOverlay(message: Binding<String?>) -> some View {
        self.modifier(ToastModifier(message: message))
    }
}

// MARK: - Legacy compatibility

struct CardModifier: ViewModifier {
    var padding: CGFloat = 16
    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(Color.rpSurface)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .cardShadow()
    }
}

extension View {
    func cardStyle(padding: CGFloat = 16) -> some View {
        self.modifier(CardModifier(padding: padding))
    }
}
