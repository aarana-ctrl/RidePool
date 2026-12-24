// DesignSystem.swift – RidePool
// The ride out, after dark. Same colours as web/styles.css.
// The pictures carry the colour; everything around them stays neutral.
// School-bus yellow (rpYou) marks the person using the app and the one action
// that gets them a seat.

import SwiftUI

extension Color {
    init(hex: UInt32) {
        self.init(red: Double(hex >> 16 & 0xFF) / 255, green: Double(hex >> 8 & 0xFF) / 255, blue: Double(hex & 0xFF) / 255)
    }

    static let rpInk     = Color(hex: 0xF5F5F3)
    static let rpInk2    = Color(hex: 0xC3C5CC)   // supporting text
    static let rpInk3    = Color(hex: 0x989BA6)   // quiet text
    static let rpGround  = Color(hex: 0x0D0E10)
    static let rpSurface = Color(hex: 0x17181C)
    static let rpRaised  = Color(hex: 0x23252B)
    static let rpLine    = Color(hex: 0x2B2D34)
    static let rpBorder  = Color(hex: 0x6C707B)
    static let rpYou     = Color(hex: 0xFFC01E)
    static let rpYouInk  = Color(hex: 0x1A1300)
    static let rpBad     = Color(hex: 0xFF8276)
}

// MARK: - Buttons

struct RPButtonStyle: ButtonStyle {
    /// `seat` is only for getting or giving a seat.
    enum Kind { case main, seat, line }
    var kind = Kind.main
    var isWide = false
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.semibold))
            .foregroundStyle(ink)
            .padding(.horizontal, 22)
            .frame(maxWidth: isWide ? .infinity : nil, minHeight: 48)
            .background(fill, in: .capsule)
            .contentShape(.capsule)
            .opacity(isEnabled ? 1 : 0.45)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.snappy(duration: 0.18), value: configuration.isPressed)
    }

    private var ink: Color { switch kind { case .main: .rpGround; case .seat: .rpYouInk; case .line: .rpInk } }
    private var fill: Color { switch kind { case .main: .rpInk; case .seat: .rpYou; case .line: .rpRaised } }
}

extension ButtonStyle where Self == RPButtonStyle {
    static func rp(_ kind: RPButtonStyle.Kind = .main, wide: Bool = false) -> RPButtonStyle {
        RPButtonStyle(kind: kind, isWide: wide)
    }
}

// MARK: - Layout pieces

struct SectionTitle: View {
    let text: String
    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text).font(.title2.weight(.bold)).tracking(-0.4).accessibilityAddTraits(.isHeader)
    }
}

struct Hairline: View {
    var color = Color.rpLine
    var body: some View { Rectangle().fill(color).frame(height: 1) }
}

/// "You're driving", "Riding with Marcus". Always about the person using the app.
struct YouLabel: View {
    let text: String
    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text)
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(Color.rpYouInk)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(Color.rpYou, in: .capsule)
    }
}

struct EmptyStateView: View {
    let title: String
    let message: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.title2.weight(.bold))
            Text(message).foregroundStyle(Color.rpInk2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 20)
    }
}

// MARK: - Toast

extension View {
    func toastOverlay(message: String?) -> some View {
        overlay(alignment: .bottom) {
            if let message {
                Text(message)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.rpGround)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 14)
                    .background(Color.rpInk, in: .rect(cornerRadius: 24))
                    .padding(.horizontal, 20)
                    .padding(.bottom, 70)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .id(message)
            }
        }
        .animation(.snappy(duration: 0.35), value: message)
    }
}
