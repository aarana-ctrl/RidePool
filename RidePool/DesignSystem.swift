// DesignSystem.swift – RidePool
// Black, with one red. Same colours as web/styles.css.
// Photographs carry the colour. Red is only ever you: your route, your seat,
// and the control you slide to ask for one.

import SwiftUI

extension Color {
    init(hex: UInt32) {
        self.init(red: Double(hex >> 16 & 0xFF) / 255, green: Double(hex >> 8 & 0xFF) / 255, blue: Double(hex & 0xFF) / 255)
    }

    static let rpInk     = Color.white
    static let rpInk2    = Color(hex: 0xCFCFD5)   // supporting text
    static let rpInk3    = Color(hex: 0xA4A4AD)   // quiet text
    static let rpGround  = Color(hex: 0x050506)
    static let rpSurface = Color(hex: 0x161618)
    static let rpRaised  = Color(hex: 0x232326)
    static let rpLine    = Color.white.opacity(0.13)
    static let rpBorder  = Color(hex: 0x77777F)
    static let rpRed     = Color(hex: 0xFF3322)
    static let rpOnRed   = Color(hex: 0x160100)
    static let rpAlert   = Color(hex: 0xFF8D80)
}

extension CGFloat {
    /// Space between the content and the sides of the screen.
    static let gutter: CGFloat = 26
}

// MARK: - Buttons

struct RPButtonStyle: ButtonStyle {
    enum Kind { case main, line, quiet }
    var kind = Kind.main
    var isWide = false
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.semibold))
            .foregroundStyle(kind == .main ? Color.rpGround : kind == .line ? .rpInk : .rpInk3)
            .padding(.horizontal, kind == .quiet && !isWide ? 0 : 26)
            .frame(maxWidth: isWide ? .infinity : nil, minHeight: 52)
            .background(kind == .main ? Color.rpInk : kind == .line ? .rpRaised : .clear, in: .capsule)
            .contentShape(.capsule)
            .opacity(isEnabled ? 1 : 0.45)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.snappy(duration: 0.18), value: configuration.isPressed)
    }
}

extension ButtonStyle where Self == RPButtonStyle {
    static func rp(_ kind: RPButtonStyle.Kind = .main, wide: Bool = false) -> RPButtonStyle {
        RPButtonStyle(kind: kind, isWide: wide)
    }
}

/// A button that shows it's working, and shakes if it didn't work.
struct WorkButton: View {
    let title: String
    var kind = RPButtonStyle.Kind.main
    var isWide = false
    let action: () async -> Bool
    @State private var isWorking = false
    @State private var failures = 0

    var body: some View {
        Button {
            Task {
                isWorking = true
                if await !action() { failures += 1 }
                isWorking = false
            }
        } label: {
            Text(title)
                .opacity(isWorking ? 0 : 1)
                .overlay { if isWorking { ProgressView().tint(kind == .main ? .rpGround : .rpInk) } }
        }
        .buttonStyle(.rp(kind, wide: isWide))
        .allowsHitTesting(!isWorking)
        .shake(on: failures)
    }
}

extension View {
    func shake(on count: Int) -> some View {
        keyframeAnimator(initialValue: 0.0, trigger: count) { $0.offset(x: $1) } keyframes: { _ in
            LinearKeyframe(-7, duration: 0.07)
            LinearKeyframe(6, duration: 0.09)
            LinearKeyframe(-3, duration: 0.09)
            SpringKeyframe(0, duration: 0.15)
        }
        .sensoryFeedback(.error, trigger: count)
    }
}

// MARK: - Layout pieces

struct SectionTitle: View {
    let text: String
    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text).font(.title2.weight(.bold)).tracking(-0.5).accessibilityAddTraits(.isHeader)
    }
}

struct Hairline: View {
    var body: some View { Rectangle().fill(Color.rpLine).frame(height: 1) }
}

struct EmptyStateView: View {
    let title: String
    let message: String

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title).font(.title2.weight(.bold)).tracking(-0.5)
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
                    .padding(.bottom, 84)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .id(message)
                    .allowsHitTesting(false)
            }
        }
        .animation(.snappy(duration: 0.35), value: message)
    }
}
