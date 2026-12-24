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
    /// Which routes have drawn themselves already, and whether as solid lines.
    var drawnRoutes: [String: Bool] = [:]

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
                showToast("\(request.fromUserName.firstName) is asking you for a seat")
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

    var upcomingEvents: [RPEvent] { events.filter(\.isUpcoming) }

    /// Requests waiting for my answer, soonest event first.
    var asks: [RideRequest] {
        received.filter { $0.status == .pending && event(id: $0.eventId)?.isUpcoming == true }
            .sorted { event(id: $0.eventId)!.date < event(id: $1.eventId)!.date }
    }

    func event(id: String) -> RPEvent? { events.first { $0.id == id } }
    func eventName(_ id: String) -> String { event(id: id)?.name ?? "an event" }
    func offer(id: String) -> RideOffer? { rideOffers.first { $0.id == id } }
    func request(for offerId: String) -> RideRequest? { sent.first { $0.offerId == offerId } }
    func myOffer(for eventId: String) -> RideOffer? {
        rideOffers.first { $0.eventId == eventId && $0.driverUid == currentUser.uid }
    }

    /// Other people's cars, best match first. The car I'm in, or asked to be in,
    /// comes before them, and drivers who said no go last.
    func cars(for eventId: String) -> [RideOffer] {
        let ranked = MatchingService.rank(offers: rideOffers, for: eventId, excludingUid: currentUser.uid)
        let groups = Dictionary(grouping: ranked) { offer in
            switch request(for: offer.id)?.status {
            case nil: 1
            case .declined: 2
            default: 0
            }
        }
        return (0...2).flatMap { groups[$0] ?? [] }
    }
    func openSeats(for eventId: String) -> Int { cars(for: eventId).reduce(0) { $0 + $1.seatsAvailable } }

    /// How I'm getting to an event.
    enum Plan {
        case driving(RideOffer)
        case riding(RideOffer, RideRequest)
        case asked(RideOffer, RideRequest)

        var offer: RideOffer {
            switch self { case .driving(let o), .riding(let o, _), .asked(let o, _): o }
        }
        var isSettled: Bool { if case .asked = self { false } else { true } }
        var isDriving: Bool { if case .driving = self { true } else { false } }
    }

    func plan(for eventId: String) -> Plan? {
        if let mine = myOffer(for: eventId) { return .driving(mine) }
        let rides = sent.filter { $0.eventId == eventId && $0.status != .declined }
            .compactMap { request in offer(id: request.offerId).map { ($0, request) } }
        if let ride = rides.first(where: { $0.1.status == .accepted }) { return .riding(ride.0, ride.1) }
        return rides.first.map { .asked($0.0, $0.1) }
    }

    /// People in or asking for my car, confirmed riders first.
    func riders(of offerId: String) -> [RideRequest] {
        let all = received.filter { $0.offerId == offerId }.sorted { $0.timestamp < $1.timestamp }
        return all.filter { $0.status == .accepted } + all.filter { $0.status == .pending }
    }

    /// Who is in each seat. Other riders are private, so only the driver sees who's asking.
    func seats(in offer: RideOffer) -> [Seat] {
        let filled = offer.totalSeats - offer.seatsAvailable
        var seats: [Seat] = []
        if offer.driverUid == currentUser.uid {
            seats = riders(of: offer.id).map { $0.status == .accepted ? .taken : .asking }
        } else if let mine = request(for: offer.id), mine.status != .declined {
            seats = [mine.status == .accepted ? .you : .youWaiting]
        }
        seats += Array(repeating: .taken, count: max(0, filled - seats.count))
        seats += Array(repeating: .open, count: max(0, offer.totalSeats - seats.count))
        return Array(seats.prefix(offer.totalSeats))
    }

    /// The next event I have a confirmed way to get to.
    var nextTrip: (event: RPEvent, plan: Plan)? {
        for event in upcomingEvents { if let plan = plan(for: event.id), plan.isSettled { return (event, plan) } }
        return nil
    }

    struct Trip: Identifiable {
        let event: RPEvent
        var offer: RideOffer?       // nil when the driver cancelled
        var request: RideRequest?   // nil when I'm driving
        var id: String { request?.id ?? offer?.id ?? event.id }
    }

    /// Everything I'm driving to or asked to ride to, in date order.
    var trips: [Trip] {
        let drives = rideOffers.filter { $0.driverUid == currentUser.uid }
            .compactMap { offer in event(id: offer.eventId).map { Trip(event: $0, offer: offer) } }
        let rides = sent.compactMap { request in
            event(id: request.eventId).map { Trip(event: $0, offer: offer(id: request.offerId), request: request) }
        }
        return (drives + rides).sorted { $0.event.date < $1.event.date }
    }
    var pastTrips: [Trip] {
        trips.filter { !$0.event.isUpcoming && ($0.request == nil || $0.request?.status == .accepted) }.reversed()
    }

    // MARK: - Actions
    // Each returns whether it worked. If not, a message has already been shown.

    func addEvent(_ event: RPEvent) async -> Bool {
        await send(success: "Your event is up", failure: "Couldn't post the event. Please try again.") { try await FirestoreService.shared.addEvent(event) }
    }

    func registerAsDriver(eventId: String, seats: Int, notes: String) async -> Bool {
        let offer = RideOffer(eventId: eventId, driverUid: currentUser.uid, driverName: currentUser.name,
                              seatsAvailable: seats, totalSeats: seats, notes: String(notes.prefix(300)))
        return await send(success: "You're driving. Requests will show up in your inbox.", failure: "Couldn't add your car. Please try again.") {
            try await FirestoreService.shared.addOffer(offer)
        }
    }

    func removeMyOffer(for eventId: String) async -> Bool {
        guard let offer = myOffer(for: eventId) else { return true }
        let requests = received
        return await send(success: "Your car is off the list", failure: "Couldn't cancel your car. Please try again.") {
            try await FirestoreService.shared.removeOffer(id: offer.id, requests: requests)
        }
    }

    func requestRide(offer: RideOffer) async -> Bool {
        guard request(for: offer.id) == nil else { return true }
        let user = currentUser
        return await perform(failure: "Couldn't ask for that seat. Please try again.") {
            try await FirestoreService.shared.requestRide(offerId: offer.id, riderUid: user.uid, riderName: user.name)
        }
    }

    func respond(to request: RideRequest, accept: Bool) async -> Bool {
        let uid = currentUser.uid
        return await perform(success: accept ? "They're in. You earned 10 credits." : "Declined. The seat is open again.",
                             failure: "That didn't go through. Please try again.") {
            if accept {
                try await FirestoreService.shared.accept(requestId: request.id, driverUid: uid)
            } else {
                try await FirestoreService.shared.decline(requestId: request.id, offerId: request.offerId)
            }
        }
    }

    func redeem(item: ShopItem) async -> Bool {
        let uid = currentUser.uid
        return await perform(failure: "Couldn't redeem that. You haven't been charged.") {
            try await FirestoreService.shared.redeem(itemId: item.id, cost: item.creditsRequired, uid: uid)
        }
    }

    func updateProfile(name: String, school: String, year: String) async -> Bool {
        let uid = currentUser.uid
        return await send(success: "Saved", failure: "Couldn't save that. Please try again.") {
            try await FirestoreService.shared.updateDetails(uid: uid, name: name, school: school, year: year)
        }
    }

    /// For plain writes. Offline, Firestore keeps them and sends them later without ever
    /// answering, so wait a few seconds, then say so and let people get on.
    private func send(success: String, failure: String, _ write: @escaping () async throws -> Void) async -> Bool {
        await withCheckedContinuation { reply in
            var isWaiting = true
            Task {
                let worked = await perform(success: success, failure: failure, write)
                if isWaiting { isWaiting = false; reply.resume(returning: worked) }
            }
            Task {
                try? await Task.sleep(for: .seconds(6))
                guard isWaiting else { return }
                isWaiting = false
                showToast("You're offline. This will send once you're back.")
                reply.resume(returning: true)
            }
        }
    }

    private func perform(success: String? = nil, failure: String, _ action: () async throws -> Void) async -> Bool {
        do {
            try await action()
            if let success { showToast(success) }
            return true
        } catch let error as UserFacingError {
            showToast(error.message)
        } catch {
            print("AppState: \(failure): \(error)")
            showToast(failure)
        }
        return false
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
