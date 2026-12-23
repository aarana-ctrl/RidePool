// EventDetailView.swift – RidePool
// Event detail on seamless background — white card islands.

import SwiftUI

struct EventDetailView: View {
    let event: RPEvent
    @EnvironmentObject var state: AppState
    @State private var showDriverForm = false
    @State private var confirmRemove = false

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 16) {
                eventHeaderCard
                infoCard
                rideSection
                availableRides
                Spacer(minLength: 90)
            }
            .padding(.horizontal, 20)
            .padding(.top, 16)
        }
        .background(Color.rpBackground.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .navigationTitle(event.name)
    }

    // MARK: - Event header card

    private var eventHeaderCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Matte color strip
            HStack(spacing: 0) {
                event.colorTheme.matteColor
                    .frame(width: 5)
                    .clipShape(RoundedRectangle(cornerRadius: 3))

                VStack(alignment: .leading, spacing: 6) {
                    Text(event.name)
                        .font(.system(size: 22, weight: .bold))
                        .foregroundColor(Color(.label))

                    if !event.tags.isEmpty {
                        HStack(spacing: 6) {
                            ForEach(event.tags.prefix(3), id: \.self) { TagBadge(tag: $0) }
                        }
                    }
                }
                .padding(.leading, 14)
            }
        }
        .rpCard(padding: 18)
    }

    // MARK: - Info card

    private var infoCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            infoRow(icon: "calendar",           text: event.formattedDate,      isFirst: true)
            Divider().padding(.leading, 56)
            infoRow(icon: "mappin.and.ellipse", text: event.location,           isFirst: false)
            if !event.description.isEmpty {
                Divider().padding(.leading, 56)
                HStack(alignment: .top, spacing: 16) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .fill(Color.rpPrimaryTint)
                            .frame(width: 32, height: 32)
                        Image(systemName: "text.alignleft")
                            .font(.system(size: 13))
                            .foregroundColor(.rpPrimary)
                    }
                    Text(event.description)
                        .font(.system(size: 14))
                        .foregroundColor(Color(.secondaryLabel))
                        .lineSpacing(4)
                        .padding(.top, 6)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
            }
        }
        .background(Color.rpSurface)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .cardShadow()
    }

    private func infoRow(icon: String, text: String, isFirst: Bool) -> some View {
        HStack(spacing: 16) {
            ZStack {
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(Color.rpPrimaryTint)
                    .frame(width: 32, height: 32)
                Image(systemName: icon)
                    .font(.system(size: 13))
                    .foregroundColor(.rpPrimary)
            }
            Text(text)
                .font(.system(size: 14))
                .foregroundColor(Color(.secondaryLabel))
            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
    }

    // MARK: - Offer a ride

    private var rideSection: some View {
        Group {
            if let myOffer = state.myOffer(for: event.id) {
                HStack(spacing: 14) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(Color.rpEmerald.opacity(0.10))
                            .frame(width: 38, height: 38)
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 18))
                            .foregroundColor(.rpEmerald)
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text("You're offering a ride")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundColor(.rpEmerald)
                        Text(myOffer.seatsAvailable == 1 ? "1 seat available" : "\(myOffer.seatsAvailable) seats available")
                            .font(.system(size: 13))
                            .foregroundColor(Color(.secondaryLabel))
                    }
                    Spacer()
                    Button("Remove", role: .destructive) { confirmRemove = true }
                        .font(.system(size: 13, weight: .semibold))
                }
                .rpCard(padding: 14)
                .confirmationDialog("Remove your offer? Anyone riding with you will be declined.",
                                    isPresented: $confirmRemove, titleVisibility: .visible) {
                    Button("Remove Offer", role: .destructive) { state.removeMyOffer(for: event.id) }
                }
            } else if showDriverForm {
                DriverRegistrationForm(eventId: event.id) { showDriverForm = false }
            } else {
                Button { showDriverForm = true } label: {
                    HStack(spacing: 14) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill(Color.rpPrimaryTint)
                                .frame(width: 38, height: 38)
                            Image(systemName: "car")
                                .font(.system(size: 16))
                                .foregroundColor(.rpPrimary)
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Offer a Ride")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundColor(Color(.label))
                            Text("Earn 10 credits per rider")
                                .font(.system(size: 12))
                                .foregroundColor(Color(.secondaryLabel))
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.system(size: 11))
                            .foregroundColor(Color(.quaternaryLabel))
                    }
                    .rpCard(padding: 14)
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: - Available rides

    private var availableRides: some View {
        let offers = state.availableOffers(for: event.id)
        let isDriving = state.myOffer(for: event.id) != nil
        return VStack(alignment: .leading, spacing: 12) {
            Text("Available Rides")
                .font(.system(size: 17, weight: .semibold))
                .foregroundColor(Color(.label))

            if offers.isEmpty {
                EmptyStateView(emoji: "🚗", title: isDriving ? "No other rides yet" : "No rides posted yet",
                               subtitle: isDriving ? "You're the only driver so far." : "Be the first to offer a ride!")
                    .background(Color.rpSurface)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .cardShadow()
            } else {
                VStack(spacing: 12) {
                    ForEach(offers) { offer in
                        DriverOfferCard(
                            offer: offer,
                            onRequest: { state.requestRide(offer: offer) },
                            alreadyRequested: state.hasRequested(offerId: offer.id)
                        )
                    }
                }
            }
        }
    }
}

// MARK: - Driver Registration Form

private struct DriverRegistrationForm: View {
    let eventId: String
    let onDismiss: () -> Void
    @EnvironmentObject var state: AppState
    @State private var seats = 3
    @State private var notes = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                Text("Offer a Ride")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundColor(Color(.label))
                Spacer()
                Button { onDismiss() } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 22))
                        .foregroundColor(Color(.tertiaryLabel))
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("Seats available")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(Color(.secondaryLabel))
                HStack(spacing: 8) {
                    ForEach(1...5, id: \.self) { n in
                        Button {
                            withAnimation(.spring(response: 0.2)) { seats = n }
                        } label: {
                            Text("\(n)")
                                .font(.system(size: 15, weight: .semibold))
                                .frame(width: 46, height: 40)
                                .background(seats == n ? Color.rpPrimary : Color.rpBackground)
                                .foregroundColor(seats == n ? .white : Color(.label))
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                        }
                    }
                    Spacer()
                }
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("Notes for riders")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(Color(.secondaryLabel))
                TextField("e.g. Leaving downtown at 6 PM…", text: $notes, axis: .vertical)
                    .font(.system(size: 14))
                    .lineLimit(3, reservesSpace: true)
                    .padding(12)
                    .background(Color.rpBackground)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
            }

            HStack(spacing: 10) {
                Button("Cancel") { onDismiss() }
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(Color(.secondaryLabel))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .background(Color.rpBackground)
                    .clipShape(RoundedRectangle(cornerRadius: 12))

                Button("Confirm") {
                    state.registerAsDriver(eventId: eventId, seats: seats, notes: notes)
                    onDismiss()
                }
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 13)
                .background(Color.rpPrimary)
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
        }
        .rpCard(padding: 18)
    }
}

#Preview {
    NavigationStack { EventDetailView(event: RPEvent.sample[0]) }
        .environmentObject(AppState())
}
