// AppState.swift – RidePool
// Live app data for the signed-in user. Every change is written to Firestore,
// and the snapshot listeners update the @Published values on iOS and web alike.

import Foundation
import SwiftUI
import Combine

@MainActor
class AppState: ObservableObject {

    // MARK: - Live data

    @Published private(set) var currentUser: RPUser
    @Published private(set) var events: [RPEvent]       = []
    @Published private(set) var rideOffers: [RideOffer] = []
    @Published private(set) var sent: [RideRequest]     = []   // requests I made
    @Published private(set) var received: [RideRequest] = []   // requests for my offers

    // MARK: - UI state

    @Published var toastMessage: String?
    private var toastTask: Task<Void, Never>?

    // Lists that have had their first snapshot. Alerts and reminders wait for
    // these, so existing data isn't announced as new on every launch.
    private enum Source { case events, offers, sent, received }
    private var loaded: Set<Source> = []

    // MARK: - Init

    /// Sample user with no Firestore connection, for previews.
    init() { currentUser = RPUser.sample[0] }

    init(profile: UserProfile) {
        currentUser = profile.toRPUser()
        FirestoreService.shared.startListeners(uid: profile.uid, handlers: .init(
            profile:  { [weak self] in self?.currentUser = $0.toRPUser() },
            events:   { [weak self] in self?.events = $0; self?.didLoad(.events) },
            offers:   { [weak self] in self?.rideOffers = $0; self?.didLoad(.offers) },
            sent:     { [weak self] in self?.updateSent($0) },
            received: { [weak self] in self?.updateReceived($0) },
            failed:   { [weak self] in self?.showToast("Couldn't load the latest data") }
        ))
        Task { await NotificationService.shared.requestPermission() }
    }

    // MARK: - Alerts and reminders

    private func updateReceived(_ new: [RideRequest]) {
        let known = Set(received.map(\.id))
        received = new
        if loaded.contains(.received) {
            for request in new where request.status == .pending && !known.contains(request.id) {
                showToast("You have a new ride request")
                NotificationService.shared.notifyRideRequestReceived(
                    from: request.fromUserName, eventName: eventName(request.eventId))
            }
        }
        didLoad(.received)
    }

    private func updateSent(_ new: [RideRequest]) {
        let old = Dictionary(uniqueKeysWithValues: sent.map { ($0.id, $0.status) })
        sent = new
        for request in new {
            guard let before = old[request.id], before != request.status else { continue }
            switch request.status {
            case .accepted: NotificationService.shared.notifyRequestAccepted(eventName: eventName(request.eventId))
            case .declined: NotificationService.shared.notifyRequestDeclined(for: eventName(request.eventId))
            case .pending:  break
            }
        }
        didLoad(.sent)
    }

    private func didLoad(_ source: Source) {
        loaded.insert(source)
        guard loaded.isSuperset(of: [.events, .offers, .sent]) else { return }
        NotificationService.shared.syncEventReminders(for: upcomingEvents.filter(hasRide))
    }

    /// I'm driving, or a driver accepted me.
    private func hasRide(to event: RPEvent) -> Bool {
        myOffer(for: event.id) != nil
            || sent.contains { $0.eventId == event.id && $0.status == .accepted }
    }

    // MARK: - Derived data

    private var today: Date { Calendar.current.startOfDay(for: Date()) }
    var upcomingEvents: [RPEvent] { events.filter { $0.date >= today } }

    var pendingCount: Int { received.filter { $0.status == .pending }.count }

    func event(id: String) -> RPEvent? { events.first { $0.id == id } }
    func eventName(_ id: String) -> String { event(id: id)?.name ?? "an event" }
    func driverName(offerId: String) -> String {
        rideOffers.first { $0.id == offerId }?.driverName ?? "No longer available"
    }

    func availableOffers(for eventId: String) -> [RideOffer] {
        MatchingService.rank(offers: rideOffers, for: eventId, excludingUid: currentUser.uid,
                             requested: Set(sent.map(\.offerId))).map(\.offer)
    }

    func myOffer(for eventId: String) -> RideOffer? {
        rideOffers.first { $0.eventId == eventId && $0.driverUid == currentUser.uid }
    }

    func hasRequested(offerId: String) -> Bool { sent.contains { $0.offerId == offerId } }

    private var myDrives: [(offer: RideOffer, event: RPEvent)] {
        rideOffers.filter { $0.driverUid == currentUser.uid }
            .compactMap { offer in event(id: offer.eventId).map { (offer, $0) } }
    }

    private var myRequests: [(request: RideRequest, event: RPEvent)] {
        sent.compactMap { request in event(id: request.eventId).map { (request, $0) } }
    }

    var myUpcomingDrives: [(offer: RideOffer, event: RPEvent)] { myDrives.filter { $0.event.date >= today } }
    var myOutgoingRequests: [(request: RideRequest, event: RPEvent)] { myRequests.filter { $0.event.date >= today } }

    var pastRides: [PastRide] {
        let drives = myDrives.map { drive in
            let riders = received.filter { $0.offerId == drive.offer.id && $0.status == .accepted }.count
            return PastRide(id: drive.offer.id, event: drive.event, role: "Driver", creditsEarned: riders * 10)
        }
        let rides = myRequests.filter { $0.request.status == .accepted }
            .map { PastRide(id: $0.request.id, event: $0.event, role: "Passenger", creditsEarned: 0) }
        return (drives + rides).filter { $0.event.date < today }.sorted { $0.event.date > $1.event.date }
    }

    // MARK: - Actions

    func addEvent(_ event: RPEvent) {
        perform(failure: "Failed to save event") { try await FirestoreService.shared.addEvent(event) }
    }

    func registerAsDriver(eventId: String, seats: Int, notes: String) {
        let offer = RideOffer(eventId: eventId, driverUid: currentUser.uid, driverName: currentUser.name,
                              seatsAvailable: seats, totalSeats: seats, notes: String(notes.prefix(300)))
        perform(success: "You're registered as a driver 🚗", failure: "Failed to register as driver") {
            try await FirestoreService.shared.addOffer(offer)
        }
    }

    func removeMyOffer(for eventId: String) {
        guard let offer = myOffer(for: eventId) else { return }
        let requests = received
        perform(success: "Offer removed", failure: "Failed to remove offer") {
            try await FirestoreService.shared.removeOffer(id: offer.id, requests: requests)
        }
    }

    func requestRide(offer: RideOffer) {
        guard !hasRequested(offerId: offer.id) else { return }
        let user = currentUser
        perform(success: "Ride request sent ✨", failure: "Failed to send request") {
            try await FirestoreService.shared.requestRide(offerId: offer.id, riderUid: user.uid, riderName: user.name)
        }
    }

    func respond(to request: RideRequest, accept: Bool) {
        let uid = currentUser.uid
        perform(success: accept ? "Ride accepted! +10 credits 🎉" : "Request declined",
                failure: "Action failed. Please try again.") {
            if accept {
                try await FirestoreService.shared.accept(requestId: request.id, driverUid: uid)
            } else {
                try await FirestoreService.shared.decline(requestId: request.id, offerId: request.offerId)
            }
        }
    }

    func redeem(item: ShopItem) {
        let uid = currentUser.uid
        perform(success: "🎉 \(item.name) redeemed!", failure: "Failed to redeem") {
            try await FirestoreService.shared.redeem(itemId: item.id, cost: item.creditsRequired, uid: uid)
        }
    }

    private func perform(success: String? = nil, failure: String,
                         _ action: @escaping () async throws -> Void) {
        Task {
            do {
                try await action()
                if let success { showToast(success) }
            } catch let error as UserFacingError {
                showToast(error.message)
            } catch {
                print("AppState: \(failure): \(error)")
                showToast(failure)
            }
        }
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
