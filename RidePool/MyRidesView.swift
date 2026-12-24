// MyRidesView.swift – RidePool
// Everything you're driving to or riding to, soonest first.

import SwiftUI

struct MyRidesView: View {
    @EnvironmentObject private var state: AppState

    var body: some View {
        let upcoming = state.trips.filter(\.event.isUpcoming)
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 40) {
                    if upcoming.isEmpty {
                        EmptyStateView(title: "No rides coming up",
                                       message: "Ask for a seat, or offer the empty ones in your car. You earn 10 credits for each person you drive.")
                    }
                    ForEach(upcoming) { trip in
                        NavigationLink(value: trip.event) { TripView(trip: trip) }.buttonStyle(.plain)
                    }
                    if !state.pastTrips.isEmpty {
                        VStack(alignment: .leading, spacing: 0) {
                            SectionTitle("Past rides").padding(.bottom, 4)
                            ForEach(state.pastTrips) { past($0) }
                        }
                    }
                }
                .padding(.horizontal, 18)
                .padding(.top, 8)
                .padding(.bottom, 30)
            }
            .background(Color.rpGround)
            .navigationTitle("My rides")
            .navigationDestination(for: RPEvent.self) { EventDetailView(event: $0) }
        }
    }

    private func past(_ trip: AppState.Trip) -> some View {
        EventRow(event: trip.event, detail: trip.event.date.formatted(date: .abbreviated, time: .omitted),
                 status: .init(text: trip.request != nil ? "Rode with \(trip.offer?.driverName.firstName ?? "someone")"
                               : "Drove \(state.riders(of: trip.offer?.id ?? "").count.counted("person", "people"))"))
    }
}

private struct TripView: View {
    let trip: AppState.Trip
    @EnvironmentObject private var state: AppState

    private var plan: AppState.Plan? {
        guard let offer = trip.offer else { return nil }
        guard let request = trip.request else { return .driving(offer) }
        switch request.status {
        case .accepted: return .riding(offer, request)
        case .pending:  return .asked(offer, request)
        case .declined: return nil
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ArtView(trip.event.art)
                .aspectRatio(2, contentMode: .fit)
                .clipShape(.rect(cornerRadius: 22))
            Text(trip.event.name).font(.title2.weight(.bold)).tracking(-0.6).padding(.top, 14)
            Text(trip.event.when).foregroundStyle(Color.rpInk2).padding(.top, 3)
            if let plan {
                MyRouteView(event: trip.event, plan: plan).padding(.top, 16)
            } else {
                let open = state.openSeats(for: trip.event.id)
                Text(trip.offer.map { "\($0.driverName.firstName) couldn't take you" } ?? "That ride was cancelled")
                    .fontWeight(.semibold).padding(.top, 12)
                Text(open > 0 ? "\(open.counted("other seat")) open" : "No other seats yet").foregroundStyle(Color.rpInk3)
            }
        }
        .foregroundStyle(Color.rpInk)
        .multilineTextAlignment(.leading)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(.rect)
    }
}

#Preview { MyRidesView().environmentObject(AppState()) }
