// Components.swift – RidePool
// Pieces shared by several screens.

import SwiftUI

/// Without this the keyboard stays up over the tab bar when a form is replaced by the app.
@MainActor func dismissKeyboard() {
    UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
}

extension String {
    var initials: String { split(separator: " ").prefix(2).compactMap(\.first).map(String.init).joined().uppercased() }
    var capitalizedFirst: String { prefix(1).uppercased() + dropFirst() }
    var firstName: String { split(separator: " ").first.map(String.init) ?? self }
}

extension Int {
    /// "1 seat", "3 seats"
    func counted(_ one: String, _ many: String? = nil) -> String { "\(self) \(self == 1 ? one : many ?? one + "s")" }
}

// MARK: - Photos

/// Fills whatever space it's given, cropping the photo rather than the layout.
struct ArtView: View {
    let name: String
    init(_ name: String) { self.name = name }

    var body: some View {
        Color.rpSurface
            .overlay { Image(name).resizable().scaledToFill() }
            .clipped()
            .accessibilityHidden(true)
    }
}

/// The photo at the top of a page. It runs to the edges of the screen, fades
/// into black behind the title, and stretches when you pull the page down.
struct PhotoHeader<Content: View>: View {
    let art: String
    var height: CGFloat = 430
    /// Keeps a very long title out from under the navigation bar.
    var topRoom: CGFloat = 110
    @ViewBuilder let content: Content

    var body: some View {
        content
            .padding(.horizontal, 18)
            .padding(.top, topRoom)
            .frame(maxWidth: .infinity, minHeight: height, alignment: .bottomLeading)
            .background(alignment: .top) {
                ArtView(art)
                    .frame(height: height - 20)
                    .overlay {
                        LinearGradient(colors: [.rpGround.opacity(0.75), .clear], startPoint: .top, endPoint: .init(x: 0.5, y: 0.4))
                        LinearGradient(colors: [.clear, .rpGround.opacity(0.55)], startPoint: .init(x: 0.5, y: 0.25), endPoint: .init(x: 0.5, y: 0.75))
                    }
                    .mask { LinearGradient(stops: [.init(color: .black, location: 0.4), .init(color: .clear, location: 1)], startPoint: .top, endPoint: .bottom) }
                    .visualEffect { view, box in
                        let pull = max(box.frame(in: .scrollView).minY, 0)
                        return view.scaleEffect(1 + pull / box.size.height, anchor: .bottom)
                    }
            }
    }
}

extension View {
    /// Once a page has scrolled past its photo, keeps text from running under the clock.
    func solidStatusBar(after offset: CGFloat) -> some View { modifier(SolidStatusBar(offset: offset)) }
}

private struct SolidStatusBar: ViewModifier {
    let offset: CGFloat
    @State private var isPastPhoto = false

    func body(content: Content) -> some View {
        content
            .onScrollGeometryChange(for: Bool.self) { $0.contentOffset.y > offset } action: { isPastPhoto = $1 }
            .overlay(alignment: .top) {
                Color.rpGround.frame(height: 0).background(Color.rpGround, ignoresSafeAreaEdges: .top)
                    .opacity(isPastPhoto ? 1 : 0).animation(.easeOut(duration: 0.2), value: isPastPhoto)
                    .allowsHitTesting(false)
            }
    }
}

/// An event's name, as big as its length allows.
struct BigTitle: View {
    let text: String
    init(_ text: String) { self.text = text }
    @ScaledMetric(relativeTo: .largeTitle) private var size: CGFloat = 40

    var body: some View {
        Text(text)
            .font(.system(size: text.count > 60 ? size * 0.62 : text.count > 24 ? size * 0.78 : size, weight: .bold)).tracking(-1.2)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityAddTraits(.isHeader)
    }
}

// MARK: - Event rows

/// Photo, name, a detail, and where your ride stands.
struct EventRow: View {
    let event: RPEvent
    var title: String?
    let detail: String
    var status: Status?

    struct Status {
        enum Kind { case quiet, yours, maybe, needed }
        let text: String
        var kind = Kind.quiet
    }

    var body: some View {
        HStack(spacing: 14) {
            ArtView(event.art).frame(width: 76, height: 76).clipShape(.rect(cornerRadius: 14))
            VStack(alignment: .leading, spacing: 3) {
                Text(title ?? event.name).font(.headline)
                Text(detail).font(.subheadline).foregroundStyle(Color.rpInk3)
                if let status {
                    HStack(spacing: 7) {
                        if status.kind == .yours { Circle().fill(Color.rpRed).frame(width: 9, height: 9) }
                        if status.kind == .maybe { Circle().strokeBorder(Color.rpRed, lineWidth: 2).frame(width: 9, height: 9) }
                        Text(status.text)
                            .fontWeight(status.kind == .yours || status.kind == .maybe ? .semibold : .regular)
                            .foregroundStyle(status.kind == .needed ? Color.rpRed : status.kind == .quiet ? .rpInk3 : .rpInk)
                    }
                    .font(.subheadline)
                }
            }
            Spacer(minLength: 0)
        }
        .foregroundStyle(Color.rpInk)
        .multilineTextAlignment(.leading)
        .padding(.vertical, 10)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}

extension AppState {
    func rideStatus(for event: RPEvent) -> EventRow.Status {
        switch plan(for: event.id) {
        case .driving: return .init(text: "You're driving", kind: .yours)
        case .riding(let offer, _): return .init(text: "Riding with \(offer.driverName.firstName)", kind: .yours)
        case .asked(let offer, _): return .init(text: "Asked \(offer.driverName.firstName)", kind: .maybe)
        case nil:
            let cars = cars(for: event.id).count, open = openSeats(for: event.id)
            if cars == 0 { return .init(text: "Needs a driver", kind: .needed) }
            if open == 0 { return .init(text: cars > 1 ? "All \(cars) cars are full" : "The only car is full") }
            return .init(text: "\(open.counted("seat")) open")
        }
    }
}

// MARK: - Someone asking for a seat

struct AskRow: View {
    let request: RideRequest
    var showsEvent = false
    @EnvironmentObject private var state: AppState

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Text(verbatim: request.fromUserName.initials)
                .font(.subheadline.weight(.semibold))
                .frame(width: 46, height: 46)
                .background(Color.rpRaised, in: .circle)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(request.fromUserName).font(.headline)
                Text(showsEvent ? "\(state.eventName(request.eventId)), \(request.timeAgo)" : "Asked \(request.timeAgo)")
                    .font(.subheadline).foregroundStyle(Color.rpInk3)
                if request.status == .pending {
                    HStack(spacing: 8) {
                        WorkButton(title: "Accept") { await state.respond(to: request, accept: true) }
                        WorkButton(title: "Decline", kind: .line) { await state.respond(to: request, accept: false) }
                    }
                    .padding(.top, 8)
                } else {
                    Text(request.status == .accepted ? "Riding with you" : "Declined").font(.subheadline.weight(.semibold)).padding(.top, 2)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, 14)
    }
}

// MARK: - Forms

extension Text {
    /// Hint text inside an empty field, bright enough to read.
    static func hint(_ text: String) -> Text { Text(text).foregroundStyle(Color.rpInk3) }
}

/// A label above a plain field, so the label never disappears while typing.
struct LabeledField<Content: View>: View {
    let label: String
    var isFocused = false
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label).font(.subheadline.weight(.semibold))
            content
                .padding(.horizontal, 15)
                .frame(minHeight: 52)
                .background(Color.rpSurface, in: .rect(cornerRadius: 14))
                .overlay { RoundedRectangle(cornerRadius: 14).strokeBorder(isFocused ? Color.rpInk : .rpBorder, lineWidth: isFocused ? 2 : 1) }
        }
    }
}

struct RolePicker: View {
    @Binding var role: UserRole

    var body: some View {
        Section {
            Picker("Role", selection: $role) {
                ForEach(UserRole.allCases) { role in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(role.displayName)
                        Text(role.subtitle).font(.subheadline).foregroundStyle(Color.rpInk3)
                    }
                    .tag(role)
                }
            }
            .pickerStyle(.inline)
            .labelsHidden()
        } header: { Text("I'm a") } footer: {
            Text("Posting events needs approval first. You can use everything else right away.")
        }
    }
}

struct YearPicker: View {
    @Binding var year: String
    private static let years = ["Freshman", "Sophomore", "Junior", "Senior", "Graduate Student", "Faculty / Staff"]

    var body: some View {
        Picker("Year", selection: $year) {
            Text("Choose").tag("")
            // Keep an older, typed-in year selectable.
            ForEach(year.isEmpty || Self.years.contains(year) ? Self.years : [year] + Self.years, id: \.self) { Text($0).tag($0) }
        }
    }
}

struct ErrorNote: View {
    let message: String?

    var body: some View {
        if let message {
            Text(message)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color.rpAlert)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(13)
                .background(Color.rpSurface, in: .rect(cornerRadius: 14))
        }
    }
}
