// EventDetailView.swift – RidePool
// The event's picture, then the cars going to it.

import SwiftUI

struct EventDetailView: View {
    let event: RPEvent
    @EnvironmentObject private var state: AppState
    @State private var isOffering = false
    @State private var isCancelling = false

    var body: some View {
        let mine = state.myOffer(for: event.id)
        let cars = state.cars(for: event.id)
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                PosterView(name: event.name, when: event.when, place: event.location,
                           art: event.art, height: 440)
                VStack(alignment: .leading, spacing: 28) {
                    if let mine { myCar(mine) }
                    if mine == nil && cars.isEmpty && event.isUpcoming { needsDriver } else { otherCars(cars, isDriving: mine != nil) }
                    if !event.description.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            SectionTitle("About")
                            Text(event.description).foregroundStyle(Color.rpInk2)
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 20)
                .padding(.bottom, 20)
            }
        }
        .ignoresSafeArea(edges: .top)
        .background(Color.rpGround)
        .foregroundStyle(Color.rpInk)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $isOffering) { OfferSheet(event: event) }
    }

    private var canOffer: Bool { event.isUpcoming && state.plan(for: event.id) == nil }

    // MARK: - My car

    private func myCar(_ offer: RideOffer) -> some View {
        let riders = state.riders(of: offer.id)
        let waiting = riders.filter { $0.status == .pending }
        return VStack(alignment: .leading, spacing: 0) {
            CarView(offer: offer, state: state).padding(20).background { BayFloor() }
            VStack(alignment: .leading, spacing: 0) {
                Text(event.isUpcoming ? "You're driving" : "You drove").font(.title2.weight(.bold))
                if !offer.notes.isEmpty { Text(offer.notes).foregroundStyle(Color.rpInk2).padding(.top, 4) }
                Text(offer.seatsAvailable > 0 ? "\(offer.seatsAvailable.counted("seat")) still open"
                     : waiting.isEmpty ? "Every seat is taken" : "Every seat is asked for")
                    .font(.subheadline).foregroundStyle(Color.rpInk3).padding(.top, 4)
                ForEach(waiting + riders.filter { $0.status == .accepted }) { rider in
                    Hairline().padding(.top, rider.id == (waiting.first ?? riders.first)?.id ? 16 : 0)
                    AskRow(request: rider)
                }
                if event.isUpcoming {
                    Button("I can't drive any more") { isCancelling = true }
                        .buttonStyle(.rp(.line, wide: true))
                        .padding(.top, 14)
                        .confirmationDialog(riders.isEmpty ? "Take your car off the list?"
                                            : "This cancels on \(riders.count.counted("rider")).",
                                            isPresented: $isCancelling, titleVisibility: .visible) {
                            Button("Cancel my car", role: .destructive) { state.removeMyOffer(for: event.id) }
                            Button("Keep driving", role: .cancel) {}
                        }
                }
            }
            .padding(20)
        }
        .background(Color.rpSurface)
        .clipShape(.rect(cornerRadius: 24))
    }

    private var needsDriver: some View {
        VStack(alignment: .leading, spacing: 0) {
            CarView(seats: Seat.row([], total: 3), driverIsYou: true, paint: CarPaint.index(for: state.currentUser.uid))
                .padding(20).background { BayFloor() }
            VStack(alignment: .leading, spacing: 16) {
                Text("Nobody is driving yet. Can you?").font(.title2.weight(.bold))
                Button("Offer seats in your car") { isOffering = true }.buttonStyle(.rp(.seat, wide: true))
            }
            .padding(20)
        }
        .background(Color.rpSurface)
        .clipShape(.rect(cornerRadius: 24))
    }

    // MARK: - Other cars

    private func otherCars(_ cars: [RideOffer], isDriving: Bool) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(isDriving ? "Other cars going" : event.isUpcoming ? "Cars going" : "Cars that went").font(.title2.weight(.bold)).tracking(-0.4)
                Spacer()
                if canOffer { Button("Offer a ride") { isOffering = true }.buttonStyle(.rp(.line)) }
            }
            if cars.isEmpty {
                Text(event.isUpcoming ? "You're the only one driving so far." : isDriving ? "Yours was the only car." : "Nobody offered a ride to this one.")
                    .foregroundStyle(Color.rpInk3)
            }
            ForEach(cars) { offer in
                RideRow(offer: offer, event: event)
            }
        }
    }
}

// MARK: - One car

private struct RideRow: View {
    let offer: RideOffer
    let event: RPEvent
    @EnvironmentObject private var state: AppState

    var body: some View {
        let mine = state.request(for: offer.id)
        let isFull = offer.seatsAvailable == 0 && (mine == nil || mine?.status == .declined)
        VStack(alignment: .leading, spacing: 0) {
            CarView(offer: offer, state: state)
                .saturation(isFull ? 0.35 : 1).brightness(isFull ? -0.12 : 0)
                .padding(18).background { BayFloor() }
            VStack(alignment: .leading, spacing: 4) {
                Text(offer.driverName).font(.title3.weight(.bold))
                if !offer.notes.isEmpty { Text(offer.notes).foregroundStyle(Color.rpInk2) }
                Text(offer.seatsAvailable > 0 ? "\(offer.seatsAvailable) of \(offer.totalSeats.counted("seat")) open" : "Every seat is taken")
                    .font(.subheadline).foregroundStyle(Color.rpInk3)
                if event.isUpcoming { action(mine).padding(.top, 10) }
            }
            .padding(20)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.rpSurface)
        .clipShape(.rect(cornerRadius: 24))
    }

    @ViewBuilder private func action(_ mine: RideRequest?) -> some View {
        let name = offer.driverName.firstName
        switch mine?.status {
        case .accepted: YouLabel("You're riding with \(name)")
        case .pending:  Text("Waiting for \(name) to answer").bold()
        case .declined: Text("\(name) couldn't take you").bold().foregroundStyle(Color.rpBad)
        case nil:
            if offer.seatsAvailable > 0, state.plan(for: event.id) == nil {
                Button("Ask for a seat") { state.requestRide(offer: offer) }.buttonStyle(.rp(.seat, wide: true))
            }
        }
    }
}

// MARK: - Offering seats

private struct OfferSheet: View {
    let event: RPEvent
    @EnvironmentObject private var state: AppState
    @Environment(\.dismiss) private var dismiss
    @State private var seats = 3
    @State private var note = ""

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    CarView(seats: Seat.row([], total: seats), driverIsYou: true, paint: CarPaint.index(for: state.currentUser.uid))
                        .padding(18).background { BayFloor() }
                        .clipShape(.rect(cornerRadius: 24))
                    VStack(alignment: .leading, spacing: 8) {
                        Text("How many people can you take?").font(.subheadline.weight(.semibold))
                        HStack(spacing: 8) {
                            ForEach(1...5, id: \.self) { n in
                                Button { seats = n } label: {
                                    Text("\(n)").font(.headline).frame(maxWidth: .infinity, minHeight: 48)
                                        .foregroundStyle(n == seats ? Color.rpYouInk : .rpInk)
                                        .background(n == seats ? Color.rpYou : .rpRaised, in: .rect(cornerRadius: 14))
                                }
                                .buttonStyle(.plain)
                                .accessibilityLabel(n.counted("seat"))
                                .accessibilityAddTraits(n == seats ? .isSelected : [])
                            }
                        }
                        .sensoryFeedback(.selection, trigger: seats)
                    }
                    LabeledField(label: "Where and when you're leaving") {
                        TextField("Student lot, 6:15", text: $note)
                    }
                    Button("Offer \(seats.counted("seat"))") {
                        state.registerAsDriver(eventId: event.id, seats: seats, notes: note.trimmingCharacters(in: .whitespacesAndNewlines))
                        dismiss()
                    }
                    .buttonStyle(.rp(.seat, wide: true))
                }
                .padding(20)
            }
            .background(Color.rpGround)
            .foregroundStyle(Color.rpInk)
            .navigationTitle("Drive to \(event.name)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel", systemImage: "xmark") { dismiss() } } }
        }
    }
}

#Preview {
    NavigationStack { EventDetailView(event: RPEvent.sample[0]) }.environmentObject(AppState())
}
