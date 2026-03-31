// MyRidesView.swift – RidePool
// Drives, requests, and history — white card islands.

import SwiftUI

struct MyRidesView: View {
    @EnvironmentObject var state: AppState

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 24) {
                    drivingSection
                    ridingSection
                    pastRidesSection
                    Spacer(minLength: 80)
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)
            }
            .background(Color.rpBackground.ignoresSafeArea())
            .navigationTitle("My Rides")
            .navigationBarTitleDisplayMode(.large)
        }
    }

    // MARK: - Driving

    private var drivingSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Driving To")
                .font(.system(size: 17, weight: .semibold))
                .foregroundColor(Color(.label))

            if state.myUpcomingDrives.isEmpty {
                EmptyStateView(
                    emoji: "🚗",
                    title: "No upcoming drives",
                    subtitle: "Offer a ride on an event page to get started."
                )
                .background(Color.rpSurface)
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .cardShadow()
            } else {
                VStack(spacing: 10) {
                    ForEach(state.myUpcomingDrives, id: \.offer.id) { item in
                        NavigationLink { EventDetailView(event: item.event) } label: {
                            DriveRow(offer: item.offer, event: item.event)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    // MARK: - Requests

    private var ridingSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("My Requests")
                .font(.system(size: 17, weight: .semibold))
                .foregroundColor(Color(.label))

            if state.myOutgoingRequests.isEmpty {
                EmptyStateView(
                    emoji: "🙋",
                    title: "No requests sent",
                    subtitle: "Find an event and request a ride from a driver."
                )
                .background(Color.rpSurface)
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .cardShadow()
            } else {
                VStack(spacing: 10) {
                    ForEach(state.myOutgoingRequests, id: \.request.id) { item in
                        RequestRow(request: item.request, offer: item.offer, event: item.event)
                    }
                }
            }
        }
    }

    // MARK: - Past Rides

    private var pastRidesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Past Rides")
                .font(.system(size: 17, weight: .semibold))
                .foregroundColor(Color(.label))

            VStack(spacing: 0) {
                ForEach(Array(PastRide.sample.enumerated()), id: \.element.id) { index, ride in
                    PastRideRow(ride: ride)
                    if index < PastRide.sample.count - 1 {
                        Divider().padding(.leading, 72)
                    }
                }
            }
            .background(Color.rpSurface)
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .cardShadow()
        }
    }
}

// MARK: - Drive Row

private struct DriveRow: View {
    let offer: RideOffer
    let event: RPEvent
    @EnvironmentObject var state: AppState

    private var pendingCount: Int {
        state.rideRequests.filter { $0.offerId == offer.id && $0.status == .pending }.count
    }

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(event.colorTheme.matteColor)
                    .frame(width: 46, height: 46)
                Image(systemName: "car.fill")
                    .font(.system(size: 18, weight: .medium))
                    .foregroundColor(.white)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(event.name)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(Color(.label))
                    .lineLimit(1)
                HStack(spacing: 4) {
                    Text(event.formattedDate)
                    Text("·")
                    Text("\(offer.totalSeats - offer.seatsAvailable)/\(offer.totalSeats) seats")
                }
                .font(.system(size: 12))
                .foregroundColor(Color(.secondaryLabel))
            }

            Spacer()

            if pendingCount > 0 {
                Text("\(pendingCount)")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(.white)
                    .frame(width: 20, height: 20)
                    .background(Color.rpRose)
                    .clipShape(Circle())
            }

            Image(systemName: "chevron.right")
                .font(.system(size: 11, weight: .medium))
                .foregroundColor(Color(.quaternaryLabel))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .background(Color.rpSurface)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .cardShadow()
    }
}

// MARK: - Request Row

private struct RequestRow: View {
    let request: RideRequest
    let offer: RideOffer
    let event: RPEvent
    @EnvironmentObject var state: AppState

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(event.colorTheme.matteColor)
                    .frame(width: 46, height: 46)
                Image(systemName: "person.fill")
                    .font(.system(size: 18, weight: .medium))
                    .foregroundColor(.white)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(event.name)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(Color(.label))
                    .lineLimit(1)
                Text("Driver: \(state.user(for: offer.driverId)?.name ?? "Unknown")")
                    .font(.system(size: 12))
                    .foregroundColor(Color(.secondaryLabel))
            }

            Spacer()
            StatusBadge(status: request.status)
        }
        .rpCard(padding: 14)
    }
}

// MARK: - Past Ride Row

private struct PastRideRow: View {
    let ride: PastRide

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color.rpEmerald.opacity(0.12))
                    .frame(width: 46, height: 46)
                Image(systemName: ride.role == "Driver" ? "car.fill" : "person.fill")
                    .font(.system(size: 18))
                    .foregroundColor(.rpEmerald)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(ride.eventName)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(Color(.label))
                    .lineLimit(1)
                HStack(spacing: 4) {
                    Text(ride.role)
                    Text("·")
                    Text(formattedDate)
                }
                .font(.system(size: 12))
                .foregroundColor(Color(.secondaryLabel))
            }

            Spacer()

            if ride.creditsEarned > 0 {
                CreditsBadge(amount: ride.creditsEarned)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
    }

    private var formattedDate: String {
        let f = DateFormatter(); f.dateStyle = .medium
        return f.string(from: ride.date)
    }
}

#Preview {
    MyRidesView().environmentObject(AppState())
}
