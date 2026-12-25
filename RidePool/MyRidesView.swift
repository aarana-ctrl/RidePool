// MyRidesView.swift – RidePool
// Your next ride, then the ones after it. Past rides wait behind a button.

import SwiftUI

struct MyRidesView: View {
    @EnvironmentObject private var state: AppState
    @State private var showsPast = false

    var body: some View {
        let upcoming = state.trips.filter(\.event.isUpcoming)
        // The big photo goes to a ride you still have, never to one that fell through.
        let next = upcoming.first { state.plan(of: $0) != nil }
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 48) {
                    BigTitle("My rides")
                    if upcoming.isEmpty {
                        EmptyStateView(title: "No rides coming up", message: "Ask for a seat, or offer the empty ones in your car.")
                    }
                    if let next, let plan = state.plan(of: next) {
                        NavigationLink(value: next.event) { NextRide(event: next.event, plan: plan) }.buttonStyle(.plain)
                    }
                    if upcoming.count > (next == nil ? 0 : 1) {
                        VStack(spacing: 0) {
                            ForEach(upcoming.filter { $0.id != next?.id }) { trip in
                                NavigationLink(value: trip.event) { EventRow(event: trip.event, status: status(trip)) }.buttonStyle(.plain)
                            }
                        }
                    }
                    if !state.pastTrips.isEmpty { past }
                }
                .padding(.horizontal, .gutter)
                .padding(.top, 48)
                .padding(.bottom, 48)
            }
            .tabPage()
            .navigationTitle("My rides")
            .navigationDestination(for: RPEvent.self) { EventDetailView(event: $0) }
        }
    }

    private func status(_ trip: AppState.Trip) -> EventRow.Status? {
        if state.plan(of: trip) != nil { return state.myStatus(for: trip.event) }
        return .init(text: trip.offer.map { "\($0.driverName.firstName) couldn't take you" } ?? "That ride was cancelled")
    }

    private var past: some View {
        VStack(alignment: .leading, spacing: 12) {
            Button { withAnimation(.snappy) { showsPast.toggle() } } label: {
                HStack {
                    Text("Past rides")
                    Spacer()
                    Image(systemName: "chevron.down").font(.subheadline.weight(.semibold)).rotationEffect(.degrees(showsPast ? 180 : 0))
                }
                .foregroundStyle(Color.rpInk3)
                .frame(minHeight: 48)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityValue(showsPast ? "Shown" : "Hidden")
            if showsPast {
                ForEach(state.pastTrips) { trip in
                    LineRow(title: trip.event.name, detail: trip.request != nil ? "Rode with \(trip.offer?.driverName.firstName ?? "someone")"
                            : "Drove \(state.driven(in: trip.offer).counted("person", "people"))")
                }
            }
        }
    }
}

private struct NextRide: View {
    let event: RPEvent
    let plan: AppState.Plan

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ArtView(event.art).aspectRatio(1.35, contentMode: .fit).clipShape(.rect(cornerRadius: 28))
            Text(event.name).font(.title.weight(.bold)).tracking(-0.7).padding(.top, 28)
            Text(event.when).foregroundStyle(Color.rpInk2).padding(.top, 8)
            MyRouteView(event: event, plan: plan).padding(.top, 32)
        }
        .foregroundStyle(Color.rpInk)
        .multilineTextAlignment(.leading)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(.rect)
    }
}

#Preview { MyRidesView().environmentObject(AppState()) }
