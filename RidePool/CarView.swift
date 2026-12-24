// CarView.swift – RidePool
// A car with its roof off, so you can see who is in each seat. One 3D render of
// the body plus a cut-out for each seat; the same pictures as web/art/cars.

import SwiftUI

struct Seat: Equatable {
    enum State { case open, taken, asking, you, youWaiting }
    var state: State
    var label = ""

    /// `filled` first, then open seats up to `total`.
    static func row(_ filled: [Seat], total: Int) -> [Seat] {
        Array((filled + Array(repeating: Seat(state: .open), count: max(0, total - filled.count))).prefix(total))
    }
}

struct CarView: View {
    let seats: [Seat]
    var driver = ""
    var driverIsYou = false
    var paint = 0
    /// Keeps the same passengers in the same car.
    var key = ""
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Up to four riders fit the short car; a fifth needs the one with three rows.
    private var type: Int { seats.count > 4 ? 1 : 0 }
    private var plan: CarLayout.Plan { CarLayout.plans[type] }

    var body: some View {
        GeometryReader { geo in
            let size = geo.size
            ZStack(alignment: .topLeading) {
                Ellipse().fill(.black.opacity(0.6))
                    .frame(width: size.width * 0.8, height: size.height * 0.3)
                    .rotationEffect(.degrees(9)).blur(radius: 14)
                    .offset(x: size.width * 0.12, y: size.height * 0.62)
                Image("Car\(type)Paint\(paint)").resizable()
                cutout(0, driverIsYou ? "You" : "Taken\(paint % 3)", size)
                // Seats further away are drawn first.
                ForEach(Array(seats.indices).sorted { plan.seats[$0 + 1].depth < plan.seats[$1 + 1].depth }, id: \.self) { i in
                    cutout(i + 1, picture(seats[i], i), size)
                        .id("\(i) \(seats[i].state)")
                        .transition(.offset(y: -size.height * 0.06).combined(with: .opacity))
                }
                ForEach(seats.indices, id: \.self) { i in tag(for: seats[i], at: plan.seats[i + 1], size) }
                nameTag(driverIsYou ? "You" : driver, isYou: driverIsYou, plan.seats[0].head, size)
            }
        }
        .aspectRatio(plan.ratio, contentMode: .fit)
        .animation(reduceMotion ? nil : .spring(duration: 0.5, bounce: 0.2), value: seats)
        .accessibilityElement()
        .accessibilityLabel(summary)
    }

    private var summary: String {
        let open = seats.count { $0.state == .open }
        return "\(driverIsYou ? "Your car" : "Car"), \(open) of \(seats.count) seats open"
    }

    private func picture(_ seat: Seat, _ i: Int) -> String {
        switch seat.state {
        case .open, .asking: "Open"
        case .taken: "Taken\((key + String(i)).stableHash % 2)"
        case .you: "You"
        case .youWaiting: "Wait"
        }
    }

    private func cutout(_ slot: Int, _ name: String, _ size: CGSize) -> some View {
        let box = plan.seats[slot].box
        return Image("Car\(type)Seat\(slot)\(name)").resizable()
            .frame(width: box.width * size.width, height: box.height * size.height)
            .offset(x: box.minX * size.width, y: box.minY * size.height)
    }

    @ViewBuilder private func tag(for seat: Seat, at spot: CarLayout.Spot, _ size: CGSize) -> some View {
        switch seat.state {
        case .open: EmptyView()
        case .taken: nameTag(seat.label, isYou: false, spot.head, size)
        case .you: nameTag("You", isYou: true, spot.head, size)
        case .youWaiting: nameTag("Asked", isYou: true, spot.mid, size)
        case .asking: nameTag(seat.label, isYou: false, isAsking: true, spot.mid, size)
        }
    }

    @ViewBuilder private func nameTag(_ text: String, isYou: Bool, isAsking: Bool = false, _ point: CGPoint, _ size: CGSize) -> some View {
        if !text.isEmpty {
            Text(verbatim: text)
                .font(.caption.weight(.semibold))
                .foregroundStyle(isYou ? Color.rpYouInk : isAsking ? .rpGround : .white)
                .padding(.horizontal, 7).padding(.vertical, 2.5)
                .background(isYou ? Color.rpYou : isAsking ? .white : .rpGround.opacity(0.86), in: .capsule)
                .fixedSize()
                .position(x: point.x * size.width, y: point.y * size.height - 17)
        }
    }
}

extension CarView {
    /// A real car from Firestore, as the signed-in user is allowed to see it.
    @MainActor init(offer: RideOffer, state: AppState) {
        self.init(seats: state.seats(in: offer), driver: offer.driverName.firstName,
                  driverIsYou: offer.driverUid == state.currentUser.uid,
                  paint: CarPaint.index(for: offer.driverUid), key: offer.id)
    }
}

enum CarPaint {
    private static let count: UInt32 = 7
    /// The same driver has the same car every time, here and on the web.
    static func index(for uid: String) -> Int { Int(uid.stableHash % count) }
}

/// The patch of tarmac a car stands on.
struct BayFloor: View {
    var body: some View {
        EllipticalGradient(colors: [Color(hex: 0x30333B), Color(hex: 0x1B1D22)], center: .init(x: 0.5, y: 0.6), endRadiusFraction: 0.62)
    }
}

// Written by the renderer, same numbers as web/art/cars/layout.js.
enum CarLayout {
    struct Spot { let box: CGRect; let head, mid: CGPoint; let depth: Double }
    struct Plan { let ratio: CGFloat; let seats: [Spot] }
    static let plans = [
        Plan(ratio: 1.5153, seats: [
            Spot(box: CGRect(x: 0.4524, y: 0.0983, width: 0.2752, height: 0.5502), head: CGPoint(x: 0.5631, y: 0.2663), mid: CGPoint(x: 0.5748, y: 0.4157), depth: -0.267),
            Spot(box: CGRect(x: 0.3833, y: 0.2773, width: 0.2752, height: 0.5502), head: CGPoint(x: 0.4935, y: 0.4453), mid: CGPoint(x: 0.5052, y: 0.5948), depth: 0.463),
            Spot(box: CGRect(x: 0.2550, y: -0.0306, width: 0.2752, height: 0.5502), head: CGPoint(x: 0.3653, y: 0.1380), mid: CGPoint(x: 0.3769, y: 0.2874), depth: -0.791),
            Spot(box: CGRect(x: 0.1686, y: 0.1943, width: 0.2738, height: 0.5480), head: CGPoint(x: 0.2782, y: 0.3617), mid: CGPoint(x: 0.2899, y: 0.5112), depth: 0.122),
            Spot(box: CGRect(x: 0.2118, y: 0.0808, width: 0.2738, height: 0.5502), head: CGPoint(x: 0.3217, y: 0.2499), mid: CGPoint(x: 0.3334, y: 0.3993), depth: -0.334),
        ]),
        Plan(ratio: 1.5667, seats: [
            Spot(box: CGRect(x: 0.4922, y: 0.1622, width: 0.2440, height: 0.5044), head: CGPoint(x: 0.5905, y: 0.3156), mid: CGPoint(x: 0.6009, y: 0.4529), depth: -0.194),
            Spot(box: CGRect(x: 0.4312, y: 0.3267, width: 0.2440, height: 0.5044), head: CGPoint(x: 0.5286, y: 0.4800), mid: CGPoint(x: 0.5390, y: 0.6173), depth: 0.536),
            Spot(box: CGRect(x: 0.3319, y: 0.0711, width: 0.2440, height: 0.5044), head: CGPoint(x: 0.4293, y: 0.2252), mid: CGPoint(x: 0.4397, y: 0.3625), depth: -0.596),
            Spot(box: CGRect(x: 0.2667, y: 0.2444, width: 0.2440, height: 0.5044), head: CGPoint(x: 0.3644, y: 0.3979), mid: CGPoint(x: 0.3748, y: 0.5352), depth: 0.171),
            Spot(box: CGRect(x: 0.1716, y: -0.0133, width: 0.2440, height: 0.5044), head: CGPoint(x: 0.2701, y: 0.1408), mid: CGPoint(x: 0.2804, y: 0.2781), depth: -0.971),
            Spot(box: CGRect(x: 0.1078, y: 0.1600, width: 0.2440, height: 0.5044), head: CGPoint(x: 0.2051, y: 0.3134), mid: CGPoint(x: 0.2155, y: 0.4507), depth: -0.204),
        ]),
    ]
}

#Preview {
    ScrollView {
        ForEach(1...5, id: \.self) { n in
            CarView(seats: Seat.row([Seat(state: .you)], total: n), driver: "Marcus", paint: n).padding().background { BayFloor() }
        }
    }
}
