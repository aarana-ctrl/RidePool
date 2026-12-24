// RouteView.swift – RidePool
// How you get there: a line from the driver to the event. Solid when the ride
// is certain, dashed while someone still has to answer. And seats, as dots.

import SwiftUI

struct RouteView: View {
    struct End { let title, detail: String }
    let from: End
    let to: End
    let isSure: Bool
    /// Same key as last time: already drawn, so it just appears.
    var key: String?
    @EnvironmentObject private var state: AppState
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var progress = 1.0

    var body: some View {
        VStack(spacing: 12) {
            HStack(alignment: .top, spacing: 24) {
                end(from, .leading)
                Spacer(minLength: 0)
                end(to, .trailing)
            }
            ZStack {
                Line().trim(to: progress)
                    .stroke(Color.rpRed, style: .init(lineWidth: 2.5, dash: isSure ? [] : [8, 6]))
                    .padding(.leading, 7).padding(.trailing, 14)
                HStack {
                    Circle().fill(Color.rpRed).frame(width: 14)
                    Spacer()
                    Circle().strokeBorder(Color.rpRed, lineWidth: 2.5).frame(width: 14)
                        .scaleEffect(progress < 1 ? 0.4 : 1).opacity(progress < 1 ? 0 : 1)
                        .animation(.snappy(duration: 0.3).delay(progress < 1 ? 0 : 0.8), value: progress)
                }
            }
            .frame(height: 14)
            .accessibilityHidden(true)
        }
        .onAppear(perform: draw)
        .onChange(of: isSure, draw)
        .accessibilityElement(children: .combine)
    }

    private func end(_ end: End, _ side: HorizontalAlignment) -> some View {
        VStack(alignment: side, spacing: 2) {
            Text(end.title).fontWeight(.semibold).foregroundStyle(Color.rpInk).lineLimit(2)
            if !end.detail.isEmpty { Text(end.detail).font(.subheadline).foregroundStyle(Color.rpInk3).lineLimit(3) }
        }
        .multilineTextAlignment(side == .leading ? .leading : .trailing)
        .fixedSize(horizontal: false, vertical: true)
    }

    private func draw() {
        guard let key, state.drawnRoutes[key] != isSure else { return }
        state.drawnRoutes[key] = isSure
        guard !reduceMotion else { return }
        var snap = Transaction(); snap.disablesAnimations = true
        withTransaction(snap) { progress = 0 }
        withAnimation(.timingCurve(0.77, 0, 0.175, 1, duration: 0.95).delay(0.1)) { progress = 1 }
    }

    private struct Line: Shape {
        func path(in rect: CGRect) -> Path {
            Path { $0.move(to: .init(x: rect.minX, y: rect.midY)); $0.addLine(to: .init(x: rect.maxX, y: rect.midY)) }
        }
    }
}

/// My route to an event, and one line that says where it stands.
struct MyRouteView: View {
    let event: RPEvent
    let plan: AppState.Plan
    var showsWholeNote = false
    @EnvironmentObject private var state: AppState

    var body: some View {
        let offer = plan.offer, name = offer.driverName.firstName
        let isLong = showsWholeNote && offer.notes.count > 80
        VStack(alignment: .leading, spacing: 14) {
            RouteView(from: .init(title: plan.isDriving ? "You" : name, detail: isLong ? "" : offer.notes.isEmpty && !plan.isDriving ? "No pickup note yet" : offer.notes),
                      to: .init(title: event.location, detail: event.time), isSure: plan.isSettled, key: offer.id)
            Text(status(name)).fontWeight(.semibold)
            if isLong { Text(offer.notes).foregroundStyle(Color.rpInk2) }
        }
    }

    private func status(_ name: String) -> String {
        switch plan {
        case .riding: return "You're riding with \(name)"
        case .asked:  return "Waiting for \(name) to answer"
        case .driving(let offer):
            let riders = state.riders(of: offer.id), waiting = riders.count { $0.status == .pending }
            let names = riders.filter { $0.status == .accepted }.map(\.fromUserName.firstName)
            return (names.isEmpty ? "You're driving" : "You're driving \(names.formatted())")
                + (waiting > 0 ? ". \(waiting.counted("person is", "people are")) waiting for your answer" : "")
        }
    }
}

// MARK: - Seats

enum Seat: Equatable { case open, taken, asking, you, youWaiting }

struct SeatDots: View {
    let seats: [Seat]

    var body: some View {
        HStack(spacing: 5) {
            ForEach(Array(seats.enumerated()), id: \.offset) { _, seat in
                Circle().fill(fill(seat)).strokeBorder(ring(seat), lineWidth: 1.8).frame(width: 12, height: 12)
            }
        }
        .animation(.snappy, value: seats)
        .accessibilityElement()
        .accessibilityLabel("\(seats.count { $0 == .open }) of \(seats.count.counted("seat")) open")
    }

    private func fill(_ seat: Seat) -> Color {
        switch seat { case .open, .youWaiting: .clear; case .taken: .rpInk; case .asking: .rpInk3; case .you: .rpRed }
    }
    private func ring(_ seat: Seat) -> Color {
        switch seat { case .open, .taken: .rpInk; case .asking: .rpInk3; case .you, .youWaiting: .rpRed }
    }
}

// MARK: - Logo

/// Two stops and the road between them.
struct RouteMark: View {
    var size: CGFloat = 26

    var body: some View {
        ZStack {
            Path { path in
                path.move(to: .init(x: 9.5, y: 18.5))
                path.addLine(to: .init(x: 15, y: 18.5))
                path.addArc(center: .init(x: 15, y: 15.2), radius: 3.3, startAngle: .degrees(90), endAngle: .degrees(-90), clockwise: true)
                path.addLine(to: .init(x: 9, y: 11.9))
                path.addArc(center: .init(x: 9, y: 8.7), radius: 3.2, startAngle: .degrees(90), endAngle: .degrees(270), clockwise: false)
                path.addLine(to: .init(x: 15, y: 5.5))
                path.addEllipse(in: .init(x: 15.5, y: 2.5, width: 6, height: 6))
            }
            .stroke(Color.rpInk, style: .init(lineWidth: 2.6, lineCap: .round))
            Circle().fill(Color.rpRed).frame(width: 8, height: 8).position(x: 5, y: 18.5)
        }
        .frame(width: 24, height: 24)
        .scaleEffect(size / 24)
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}
