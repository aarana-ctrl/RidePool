// AppState.swift – RidePool
// Single source of truth; injected as @EnvironmentObject everywhere.

import Foundation
import SwiftUI
import Combine

@MainActor
class AppState: ObservableObject {

    // MARK: - Initializers

    /// Default init uses the first sample user (used in Previews).
    init() {}

    /// Initialise from a real authenticated UserProfile.
    convenience init(profile: UserProfile) {
        self.init()
        self.currentUser = profile.toRPUser()
    }

    // MARK: - Persistent data
    @Published var currentUser: RPUser          = RPUser.sample[0]
    @Published var users: [RPUser]              = RPUser.sample
    @Published var events: [RPEvent]            = RPEvent.sample
    @Published var rideOffers: [RideOffer]      = RideOffer.sample
    @Published var rideRequests: [RideRequest]  = RideRequest.sample

    // MARK: - Transient UI state
    @Published var toastMessage: String?        = nil
    private var toastTask: Task<Void, Never>?

    // MARK: - Derived helpers

    var pendingRequests: [RideRequest] {
        // Requests targeting offers owned by the current user
        let myOfferIds = rideOffers
            .filter { $0.driverId == currentUser.id }
            .map { $0.id }
        return rideRequests.filter { myOfferIds.contains($0.offerId) && $0.status == .pending }
    }

    var pendingCount: Int { pendingRequests.count }

    func user(for id: Int) -> RPUser? {
        users.first { $0.id == id }
    }

    func event(for id: Int) -> RPEvent? {
        events.first { $0.id == id }
    }

    /// Offers for an event that are NOT from the current user
    func availableOffers(for eventId: Int) -> [RideOffer] {
        rideOffers.filter { $0.eventId == eventId && $0.driverId != currentUser.id }
    }

    /// The current user's own offer for an event (if any)
    func myOffer(for eventId: Int) -> RideOffer? {
        rideOffers.first { $0.eventId == eventId && $0.driverId == currentUser.id }
    }

    /// Has the current user already sent a request to a specific offer?
    func hasRequested(offerId: Int) -> Bool {
        rideRequests.contains { $0.offerId == offerId && $0.fromUserId == currentUser.id }
    }

    /// Requests the current user *sent* (as rider)
    var myOutgoingRequests: [(request: RideRequest, offer: RideOffer, event: RPEvent)] {
        rideRequests
            .filter { $0.fromUserId == currentUser.id }
            .compactMap { req in
                guard let offer = rideOffers.first(where: { $0.id == req.offerId }),
                      let event = events.first(where: { $0.id == req.eventId })
                else { return nil }
                return (req, offer, event)
            }
    }

    var myUpcomingDrives: [(offer: RideOffer, event: RPEvent)] {
        rideOffers
            .filter { $0.driverId == currentUser.id }
            .compactMap { offer in
                guard let event = events.first(where: { $0.id == offer.eventId }) else { return nil }
                return (offer, event)
            }
    }

    // MARK: - Actions

    func addEvent(_ event: RPEvent) {
        events.insert(event, at: 0)
    }

    func registerAsDriver(eventId: Int, seats: Int, notes: String) {
        let newId = (rideOffers.map(\.id).max() ?? 0) + 1
        let offer = RideOffer(id: newId, eventId: eventId, driverId: currentUser.id,
                              seatsAvailable: seats, totalSeats: seats, notes: notes)
        rideOffers.append(offer)
        showToast("You're registered as a driver 🚗")
    }

    func removeMyOffer(for eventId: Int) {
        rideOffers.removeAll { $0.eventId == eventId && $0.driverId == currentUser.id }
    }

    func requestRide(offer: RideOffer) {
        guard !hasRequested(offerId: offer.id) else { return }
        let newId = (rideRequests.map(\.id).max() ?? 0) + 1
        let req = RideRequest(id: newId, fromUserId: currentUser.id,
                              offerId: offer.id, eventId: offer.eventId,
                              status: .pending, timeAgo: "Just now")
        rideRequests.append(req)
        // Decrement seats on the offer
        if let idx = rideOffers.firstIndex(where: { $0.id == offer.id }) {
            rideOffers[idx].seatsAvailable = max(0, rideOffers[idx].seatsAvailable - 1)
        }
        showToast("Ride request sent ✨")
    }

    func respond(to requestId: Int, accept: Bool) {
        guard let idx = rideRequests.firstIndex(where: { $0.id == requestId }) else { return }
        rideRequests[idx].status = accept ? .accepted : .declined
        if accept {
            // Award 10 credits to the driver (current user)
            awardCredits(10)
        } else {
            // Return the seat
            let req = rideRequests[idx]
            if let oidx = rideOffers.firstIndex(where: { $0.id == req.offerId }) {
                rideOffers[oidx].seatsAvailable += 1
            }
        }
    }

    func awardCredits(_ amount: Int) {
        currentUser.credits += amount
        if let idx = users.firstIndex(where: { $0.id == currentUser.id }) {
            users[idx].credits += amount
        }
    }

    func redeem(item: ShopItem) -> Bool {
        guard currentUser.credits >= item.creditsRequired else {
            showToast("Not enough credits 😔")
            return false
        }
        currentUser.credits -= item.creditsRequired
        if let idx = users.firstIndex(where: { $0.id == currentUser.id }) {
            users[idx].credits -= item.creditsRequired
        }
        showToast("🎉 \(item.name) redeemed!")
        return true
    }

    // MARK: - Toast

    func showToast(_ message: String) {
        toastTask?.cancel()
        toastMessage = message
        toastTask = Task {
            try? await Task.sleep(nanoseconds: 3_000_000_000)
            guard !Task.isCancelled else { return }
            toastMessage = nil
        }
    }
}
