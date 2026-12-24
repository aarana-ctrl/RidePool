// MyRidesView.swift – RidePool
// Everything you're driving to or riding to, soonest first.

import SwiftUI

struct MyRidesView: View {
    @EnvironmentObject private var state: AppState

    var body: some View {
        let upcoming = state.trips.filter(\.event.isUpcoming)
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if upcoming.isEmpty {
                        EmptyStateView(title: "No rides coming up",
                                       message: "Ask for a seat, or offer the empty ones in your car. You earn 10 credits for each person you drive.")
                    }
                    ForEach(upcoming) { trip in
                        NavigationLink(value: trip.event) { TripRow(trip: trip) }.buttonStyle(.plain)
                    }
                    if !state.pastTrips.isEmpty {
                        VStack(alignment: .leading, spacing: 0) {
                            SectionTitle("Past rides").padding(.bottom, 6)
                            ForEach(state.pastTrips) { trip in past(trip); Hairline() }
                        }
                        .padding(.top, 24)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 30)
            }
            .background(Color.rpGround)
            .navigationTitle("My rides")
            .navigationDestination(for: RPEvent.self) { EventDetailView(event: $0) }
        }
    }

    private func past(_ trip: AppState.Trip) -> some View {
        EventLine(event: trip.event, title: trip.event.name, detail: trip.event.date.formatted(date: .abbreviated, time: .omitted),
                  trailing: trip.request != nil ? "Rode with \(trip.offer?.driverName.firstName ?? "someone")"
                      : "Drove \(state.riders(of: trip.offer?.id ?? "").count.counted("person", "people"))")
    }
}

private struct TripRow: View {
    let trip: AppState.Trip
    @EnvironmentObject private var state: AppState

    private var hasSeat: Bool { trip.offer != nil && trip.request?.status != .declined }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if hasSeat, let offer = trip.offer {
                CarView(offer: offer, state: state).padding(18).background { BayFloor() }
            } else {
                ArtView(trip.event.art).brightness(-0.12).frame(height: 170)
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(trip.event.name).font(.title3.weight(.bold))
                Text(trip.event.when).foregroundStyle(Color.rpInk2)
                if hasSeat, trip.request != nil, let notes = trip.offer?.notes, !notes.isEmpty {
                    Text(notes).font(.subheadline).foregroundStyle(Color.rpInk3)
                }
                status.padding(.top, 8)
            }
            .padding(20)
        }
        .foregroundStyle(Color.rpInk)
        .multilineTextAlignment(.leading)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.rpSurface)
        .clipShape(.rect(cornerRadius: 24))
        .contentShape(.rect)
    }

    @ViewBuilder private var status: some View {
        let name = trip.offer?.driverName.firstName ?? "The driver"
        if !hasSeat {
            let open = state.openSeats(for: trip.event.id)
            VStack(alignment: .leading, spacing: 3) {
                Text(trip.offer == nil ? "That ride was cancelled" : "\(name) couldn't take you").bold().foregroundStyle(Color.rpBad)
                Text(open > 0 ? "\(open.counted("other seat")) open" : "No other seats yet").foregroundStyle(Color.rpInk2)
            }
        } else if trip.request == nil, let offer = trip.offer {
            let waiting = state.riders(of: offer.id).count { $0.status == .pending }
            HStack(spacing: 10) {
                YouLabel("You're driving")
                Text(waiting > 0 ? "\(waiting) waiting for an answer" : "\(offer.seatsAvailable.counted("seat")) open")
                    .font(.subheadline).foregroundStyle(Color.rpInk3)
            }
        } else if trip.request?.status == .accepted {
            YouLabel("Riding with \(name)")
        } else {
            Text("Waiting for \(name) to answer").bold()
        }
    }
}

#Preview { MyRidesView().environmentObject(AppState()) }
