// Components.swift – RidePool
// Pieces shared by several screens.

import SwiftUI

/// Without this the keyboard stays up over the tab bar when a form is replaced by the app.
@MainActor func dismissKeyboard() {
    UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
}

extension String {
    var initials: String { split(separator: " ").prefix(2).compactMap(\.first).map(String.init).joined().uppercased() }
    var firstName: String { split(separator: " ").first.map(String.init) ?? self }
}

extension Int {
    /// "1 seat", "3 seats"
    func counted(_ one: String, _ many: String? = nil) -> String { "\(self) \(self == 1 ? one : many ?? one + "s")" }
}

// MARK: - Person

struct PersonBadge: View {
    let name: String
    var isYou = false
    var size: CGFloat = 44

    var body: some View {
        Text(verbatim: name.initials)
            .font(.system(size: size * 0.35, weight: .semibold))
            .foregroundStyle(isYou ? Color.rpYouInk : .rpInk)
            .frame(width: size, height: size)
            .background(isYou ? Color.rpYou : .rpRaised, in: .circle)
            .accessibilityHidden(true)
    }
}

// MARK: - Event pictures

/// Fills whatever space it's given, cropping the picture rather than the layout.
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

/// The picture with the event's name over its darker lower half.
struct PosterView: View {
    let name: String
    let when: String
    let place: String
    let art: String
    var height: CGFloat = 250
    var font = Font.system(size: 40, weight: .bold)

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(name).font(font).tracking(-1).accessibilityAddTraits(.isHeader)
            Text("\(when)\n\(place)").font(.body).foregroundStyle(Color(hex: 0xE6E7EA))
        }
        .foregroundStyle(.white)
        .multilineTextAlignment(.leading)
        .padding(20)
        .frame(maxWidth: .infinity, minHeight: height, alignment: .bottomLeading)
        .background {
            ArtView(art).overlay {
                LinearGradient(stops: [.init(color: .clear, location: 0.3), .init(color: Color(hex: 0x08090B).opacity(0.88), location: 1)],
                               startPoint: .top, endPoint: .bottom)
            }
        }
    }
}

// MARK: - Event card

struct EventCard: View {
    let event: RPEvent
    @EnvironmentObject private var state: AppState

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ArtView(event.art)
                .aspectRatio(3 / 2, contentMode: .fit)
                .overlay(alignment: .topLeading) { date.padding(12) }
                .overlay(alignment: .bottomLeading) { mine.padding(12) }
                .clipShape(.rect(cornerRadius: 22))
            Text(event.name).font(.title3.weight(.bold)).tracking(-0.3).padding(.top, 13)
            Text("\(day) at \(event.time), \(event.location)").font(.subheadline).foregroundStyle(Color.rpInk3).padding(.top, 3)
            if let seats { Text(seats).font(.subheadline).padding(.top, 3) }
        }
        .foregroundStyle(Color.rpInk)
        .multilineTextAlignment(.leading)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(.rect)
    }

    private var day: String {
        let calendar = Calendar.current
        return calendar.isDateInToday(event.date) ? "Today" : calendar.isDateInTomorrow(event.date) ? "Tomorrow"
            : event.date.formatted(.dateTime.weekday(.wide))
    }

    private var date: some View {
        VStack(spacing: 1) {
            Text(event.date, format: .dateTime.day()).font(.title2.weight(.bold)).monospacedDigit()
            Text(event.date, format: .dateTime.month(.abbreviated)).font(.footnote).foregroundStyle(Color.rpInk2)
        }
        .frame(minWidth: 38)
        .padding(.horizontal, 9)
        .padding(.vertical, 6)
        .background(Color.rpGround, in: .rect(cornerRadius: 14))
        .accessibilityHidden(true)
    }

    @ViewBuilder private var mine: some View {
        switch state.plan(for: event.id) {
        case .driving: YouLabel("You're driving")
        case .riding(let offer, _): YouLabel("Riding with \(offer.driverName.firstName)")
        default: EmptyView()
        }
    }

    private var seats: String? {
        switch state.plan(for: event.id) {
        case .driving, .riding: return nil
        case .asked(let offer, _): return "Waiting for \(offer.driverName.firstName) to answer"
        case nil:
            let cars = state.cars(for: event.id).count, open = state.openSeats(for: event.id)
            if cars == 0 { return "Needs a driver" }
            if open == 0 { return cars > 1 ? "All \(cars) cars are full" : "The only car is full" }
            return "\(open.counted("seat")) open in \(cars.counted("car"))"
        }
    }
}

/// A small picture beside a line of text, for history and lists.
struct EventLine: View {
    let event: RPEvent
    let title: String
    let detail: String
    var trailing = ""

    var body: some View {
        HStack(spacing: 14) {
            ArtView(event.art).frame(width: 78, height: 54).clipShape(.rect(cornerRadius: 10))
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.headline)
                Text(detail).font(.subheadline).foregroundStyle(Color.rpInk3)
            }
            Spacer(minLength: 0)
            Text(trailing).font(.subheadline).foregroundStyle(Color.rpInk3).multilineTextAlignment(.trailing)
        }
        .foregroundStyle(Color.rpInk)
        .multilineTextAlignment(.leading)
        .padding(.vertical, 12)
        .contentShape(.rect)
    }
}

// MARK: - Someone asking for a seat

struct AskRow: View {
    let request: RideRequest
    var showsEvent = false
    @EnvironmentObject private var state: AppState

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            PersonBadge(name: request.fromUserName)
            VStack(alignment: .leading, spacing: 2) {
                Text(request.fromUserName).font(.headline)
                Text(showsEvent ? "\(state.eventName(request.eventId)), \(request.timeAgo)" : "Asked \(request.timeAgo)")
                    .font(.subheadline).foregroundStyle(Color.rpInk3)
                if request.status == .pending {
                    HStack(spacing: 8) {
                        Button("Accept") { state.respond(to: request, accept: true) }.buttonStyle(.rp())
                        Button("Decline") { state.respond(to: request, accept: false) }.buttonStyle(.rp(.line))
                    }
                    .padding(.top, 8)
                } else {
                    Text(request.status == .accepted ? "Riding with you" : "Declined").font(.subheadline.weight(.semibold))
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, 14)
    }
}

// MARK: - Forms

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
                .frame(minHeight: 50)
                .background(Color.rpSurface, in: .rect(cornerRadius: 14))
                .overlay { RoundedRectangle(cornerRadius: 14).strokeBorder(isFocused ? Color.rpYou : .rpBorder, lineWidth: isFocused ? 2 : 1) }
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
                .foregroundStyle(Color(hex: 0xFFB4AC))
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(13)
                .background(Color(hex: 0x3B1613), in: .rect(cornerRadius: 14))
        }
    }
}
