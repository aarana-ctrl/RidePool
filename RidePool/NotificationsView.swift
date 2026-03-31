// NotificationsView.swift – RidePool

import SwiftUI

struct NotificationsView: View {
    @EnvironmentObject var state: AppState

    private var incoming: [RideRequest] {
        let ids = state.rideOffers.filter { $0.driverId == state.currentUser.id }.map(\.id)
        return state.rideRequests.filter { ids.contains($0.offerId) }
    }

    private var pending: [RideRequest] { incoming.filter { $0.status == .pending } }
    private var earlier: [RideRequest] { incoming.filter { $0.status != .pending } }

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 24) {
                    if incoming.isEmpty && state.myOutgoingRequests.isEmpty {
                        EmptyStateView(
                            emoji: "🔔",
                            title: "You're all caught up",
                            subtitle: "Ride requests will appear here."
                        )
                        .background(Color.rpSurface)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .cardShadow()
                        .padding(.top, 40)
                    } else {
                        if !pending.isEmpty {
                            notifSection(title: "Requests for You") {
                                ForEach(pending) { IncomingRequestRow(request: $0) }
                            }
                        }
                        if !earlier.isEmpty {
                            notifSection(title: "Earlier") {
                                ForEach(earlier) { IncomingRequestRow(request: $0) }
                            }
                        }
                        if !state.myOutgoingRequests.isEmpty {
                            notifSection(title: "My Requests") {
                                ForEach(state.myOutgoingRequests, id: \.request.id) { item in
                                    OutgoingRow(request: item.request, offer: item.offer, event: item.event)
                                }
                            }
                        }
                        Spacer(minLength: 80)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)
            }
            .background(Color.rpBackground.ignoresSafeArea())
            .navigationTitle("Inbox")
            .navigationBarTitleDisplayMode(.large)
        }
    }

    private func notifSection<C: View>(title: String, @ViewBuilder content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.system(size: 17, weight: .semibold))
                .foregroundColor(Color(.label))
            VStack(spacing: 10) { content() }
        }
    }
}

// MARK: - Incoming row

private struct IncomingRequestRow: View {
    let request: RideRequest
    @EnvironmentObject var state: AppState

    private var fromUser: RPUser? { state.user(for: request.fromUserId) }
    private var event: RPEvent?   { state.event(for: request.eventId) }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                if let u = fromUser { RPAvatar(user: u, size: 40) }
                VStack(alignment: .leading, spacing: 3) {
                    Text(fromUser?.name ?? "Someone")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(Color(.label))
                    Text("wants a ride to \(event?.name ?? "an event")")
                        .font(.system(size: 13))
                        .foregroundColor(Color(.secondaryLabel))
                }
                Spacer()
                Text(request.timeAgo)
                    .font(.system(size: 11))
                    .foregroundColor(Color(.tertiaryLabel))
            }

            if let addr = fromUser?.address, !addr.isEmpty {
                Label(addr, systemImage: "mappin")
                    .font(.system(size: 12))
                    .foregroundColor(Color(.secondaryLabel))
            }

            if request.status == .pending {
                HStack(spacing: 10) {
                    Button {
                        withAnimation { state.respond(to: request.id, accept: true) }
                    } label: {
                        Text("Accept")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 11)
                            .background(Color.rpEmerald)
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                    }
                    Button {
                        withAnimation { state.respond(to: request.id, accept: false) }
                    } label: {
                        Text("Decline")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(.rpRose)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 11)
                            .background(Color.rpRose.opacity(0.08))
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                    }
                }
            } else {
                StatusBadge(status: request.status)
            }
        }
        .rpCard(padding: 14)
    }
}

// MARK: - Outgoing row

private struct OutgoingRow: View {
    let request: RideRequest
    let offer: RideOffer
    let event: RPEvent
    @EnvironmentObject var state: AppState

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .fill(event.colorTheme.matteColor)
                    .frame(width: 44, height: 44)
                Image(systemName: "car.fill")
                    .font(.system(size: 17))
                    .foregroundColor(.white)
            }
            VStack(alignment: .leading, spacing: 3) {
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

#Preview { NotificationsView().environmentObject(AppState()) }
