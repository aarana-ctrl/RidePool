// RouteView.swift – RidePool
// How you get there: a line from the driver to the event. Solid when the ride
// is certain, dashed while someone still has to answer. And seats, as dots.

import SwiftUI

struct RouteView: View {
    struct End { let title: String }
    let from: End
    let to: End
    let isSure: Bool
    /// Same key as last time: already drawn, so it just appears.
    var key: String?
    @EnvironmentObject private var state: AppState
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var progress = 1.0

    var body: some View {
        VStack(spacing: 18) {
            HStack(alignment: .bottom, spacing: 32) {
                end(from, .leading).layoutPriority(1)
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
        Text(end.title).fontWeight(.semibold).foregroundStyle(Color.rpInk).lineLimit(2)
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

/// My route to an event: how I'm going at one end, where at the other.
struct MyRouteView: View {
    let event: RPEvent
    let plan: AppState.Plan
    /// The driver's pickup note, on the event's own page.
    var showsNote = false

    var body: some View {
        let note = plan.offer.notes
        VStack(alignment: .leading, spacing: 24) {
            RouteView(from: .init(title: plan.status), to: .init(title: event.location), isSure: plan.isSettled, key: plan.offer.id)
            if showsNote && !note.isEmpty { Text(note).foregroundStyle(Color.rpInk2) }
        }
    }
}

// MARK: - Seats

enum Seat: Equatable { case open, taken, asking }

struct SeatDots: View {
    let seats: [Seat]

    var body: some View {
        HStack(spacing: 7) {
            ForEach(Array(seats.enumerated()), id: \.offset) { _, seat in
                Circle().fill(fill(seat)).strokeBorder(ring(seat), lineWidth: 1.8).frame(width: 12, height: 12)
            }
        }
        .animation(.snappy, value: seats)
        .accessibilityElement()
        .accessibilityLabel("\(seats.count { $0 == .open }) of \(seats.count.counted("seat")) open")
    }

    private func fill(_ seat: Seat) -> Color {
        switch seat { case .open: .clear; case .taken: .rpInk; case .asking: .rpInk3 }
    }
    private func ring(_ seat: Seat) -> Color {
        switch seat { case .open, .taken: .rpInk; case .asking: .rpInk3 }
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
