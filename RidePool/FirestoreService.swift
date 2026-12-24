// FirestoreService.swift – RidePool
// All Firestore reads and writes. The web app writes the same documents, and
// web/firestore.rules enforces their shape, so keep all three in sync.
//
// Writes that touch seats or credits run in a transaction, because the rules
// only accept them together with the matching request or redemption.

import Foundation
import FirebaseFirestore

private enum Collection {
    static let users       = "users"
    static let events      = "events"
    static let offers      = "rideOffers"
    static let requests    = "rideRequests"
    static let redemptions = "redemptions"
}

/// An error whose message is safe to show to the user.
nonisolated struct UserFacingError: LocalizedError {
    let message: String
    var errorDescription: String? { message }
}

@MainActor
final class FirestoreService {

    static let shared = FirestoreService()
    private let db = Firestore.firestore()
    private var listeners: [ListenerRegistration] = []

    private init() {}

    // MARK: - Listeners

    struct Handlers {
        var profile:  (UserProfile) -> Void
        var events:   ([RPEvent]) -> Void
        var offers:   ([RideOffer]) -> Void
        var sent:     ([RideRequest]) -> Void   // requests I made
        var received: ([RideRequest]) -> Void   // requests for my offers
        var failed:   () -> Void
    }

    func startListeners(uid: String, handlers: Handlers) {
        stopListeners()
        let requests = db.collection(Collection.requests)

        listeners = [
            db.collection(Collection.users).document(uid).addSnapshotListener { snap, error in
                if error != nil { handlers.failed() }
                if let data = snap?.data() { handlers.profile(UserProfile(from: data, uid: uid)) }
            },
            listen(db.collection(Collection.events).order(by: "date"),
                   decode: RPEvent.init(from:id:), handlers.events, handlers.failed),
            listen(db.collection(Collection.offers),
                   decode: RideOffer.init(from:id:), handlers.offers, handlers.failed),
            listen(requests.whereField("fromUserUid", isEqualTo: uid),
                   decode: RideRequest.init(from:id:), handlers.sent, handlers.failed),
            listen(requests.whereField("driverUid", isEqualTo: uid),
                   decode: RideRequest.init(from:id:), handlers.received, handlers.failed),
        ]
    }

    func stopListeners() {
        listeners.forEach { $0.remove() }
        listeners = []
    }

    private func listen<T>(_ query: Query,
                           decode: @escaping ([String: Any], String) -> T?,
                           _ onChange: @escaping ([T]) -> Void,
                           _ onFailure: @escaping () -> Void) -> ListenerRegistration {
        query.addSnapshotListener { snap, error in
            guard let snap else {
                print("FirestoreService: listener failed: \(error?.localizedDescription ?? "unknown")")
                return onFailure()
            }
            onChange(snap.documents.compactMap { decode($0.data(), $0.documentID) })
        }
    }

    // MARK: - Profile

    func fetchProfile(uid: String) async throws -> UserProfile? {
        let doc = try await db.collection(Collection.users).document(uid).getDocument()
        return doc.data().map { UserProfile(from: $0, uid: uid) }
    }

    /// Everyone starts as a student. An admin approves `requestedRole` by
    /// setting `role` in the Firebase console; the rules block users doing it.
    func createProfile(_ p: UserProfile) async throws {
        try await db.collection(Collection.users).document(p.uid).setData([
            "uid": p.uid, "name": p.name, "email": p.email, "school": p.school, "year": p.year,
            "role": UserRole.student.rawValue, "requestedRole": p.requestedRole.rawValue, "credits": 0,
        ])
    }

    func updateProfile(_ p: UserProfile) async throws {
        try await db.collection(Collection.users).document(p.uid).updateData([
            "school": p.school, "year": p.year, "requestedRole": p.requestedRole.rawValue,
        ])
    }

    func updateDetails(uid: String, name: String, school: String, year: String) async throws {
        try await db.collection(Collection.users).document(uid).updateData(["name": name, "school": school, "year": year])
    }

    // MARK: - Events and offers

    func addEvent(_ event: RPEvent) async throws {
        try await db.collection(Collection.events).document(event.id).setData([
            "name":         event.name,
            "date":         Timestamp(date: event.date),
            "description":  event.description,
            "location":     event.location,
            "organizerUid": event.organizerUid,
            "tags":         event.tags,
            "colorTheme":   event.colorTheme.rawValue,
            "isFeatured":   event.isFeatured,
        ])
    }

    func addOffer(_ offer: RideOffer) async throws {
        try await db.collection(Collection.offers).document(offer.id).setData([
            "eventId":        offer.eventId,
            "driverUid":      offer.driverUid,
            "driverName":     offer.driverName,
            "seatsAvailable": offer.seatsAvailable,
            "totalSeats":     offer.totalSeats,
            "notes":          offer.notes,
            "createdAt":      FieldValue.serverTimestamp(),
        ])
    }

    /// Also declines the offer's riders, so nobody waits on a missing car.
    func removeOffer(id: String, requests: [RideRequest]) async throws {
        let batch = db.batch()
        for request in requests where request.offerId == id && request.status != .declined {
            batch.updateData(["status": RequestStatus.declined.rawValue],
                             forDocument: db.collection(Collection.requests).document(request.id))
        }
        batch.deleteDocument(db.collection(Collection.offers).document(id))
        try await batch.commit()
    }

    // MARK: - Ride requests

    /// The document ID is offerId_riderUid, so a rider can only request a ride once.
    nonisolated func requestRide(offerId: String, riderUid: String, riderName: String) async throws {
        try await Self.transaction { db, tx in
            let offerRef = db.collection(Collection.offers).document(offerId)
            let offer = try tx.getDocument(offerRef).data() ?? [:]
            let seats = offer["seatsAvailable"] as? Int ?? 0
            guard seats > 0 else { throw UserFacingError(message: "That ride just filled up.") }

            tx.setData([
                "fromUserUid":  riderUid,
                "fromUserName": riderName,
                "driverUid":    offer["driverUid"] ?? "",
                "offerId":      offerId,
                "eventId":      offer["eventId"] ?? "",
                "status":       "pending",
                "timestamp":    FieldValue.serverTimestamp(),
            ], forDocument: db.collection(Collection.requests).document("\(offerId)_\(riderUid)"))
            tx.updateData(["seatsAvailable": seats - 1], forDocument: offerRef)
        }
    }

    /// Accepts the request and pays the driver 10 credits.
    nonisolated func accept(requestId: String, driverUid: String) async throws {
        try await Self.transaction { db, tx in
            let userRef = db.collection(Collection.users).document(driverUid)
            let credits = try tx.getDocument(userRef).data()?["credits"] as? Int ?? 0
            tx.updateData(["status": "accepted"],
                          forDocument: db.collection(Collection.requests).document(requestId))
            tx.updateData(["credits": credits + 10, "lastCreditRequest": requestId], forDocument: userRef)
        }
    }

    /// Declines the request and gives the seat back.
    nonisolated func decline(requestId: String, offerId: String) async throws {
        try await Self.transaction { db, tx in
            let offerRef = db.collection(Collection.offers).document(offerId)
            let offer = try tx.getDocument(offerRef).data()
            tx.updateData(["status": "declined"],
                          forDocument: db.collection(Collection.requests).document(requestId))
            if let seats = offer?["seatsAvailable"] as? Int, let total = offer?["totalSeats"] as? Int {
                tx.updateData(["seatsAvailable": min(seats + 1, total)], forDocument: offerRef)
            }
        }
    }

    // MARK: - Shop

    /// Records a `pending` redemption for an admin to fulfil and spends the credits.
    nonisolated func redeem(itemId: Int, cost: Int, uid: String) async throws {
        try await Self.transaction { db, tx in
            let userRef = db.collection(Collection.users).document(uid)
            let credits = try tx.getDocument(userRef).data()?["credits"] as? Int ?? 0
            guard credits >= cost else { throw UserFacingError(message: "You don't have enough credits for that.") }

            let redemption = db.collection(Collection.redemptions).document()
            tx.setData([
                "uid": uid, "itemId": String(itemId), "cost": cost,
                "status": "pending", "createdAt": FieldValue.serverTimestamp(),
            ], forDocument: redemption)
            tx.updateData(["credits": credits - cost, "lastRedemption": redemption.documentID],
                          forDocument: userRef)
        }
    }

    // Firestore runs the body on a background queue, so it must not be
    // main-actor isolated.
    private nonisolated static func transaction(
        _ body: @escaping @Sendable (Firestore, Transaction) throws -> Void
    ) async throws {
        let db = Firestore.firestore()
        _ = try await db.runTransaction { tx, errorPointer in
            do { try body(db, tx) } catch { errorPointer?.pointee = error as NSError }
            return nil
        }
    }
}

// MARK: - Decoding
// These live here so Models.swift stays free of Firebase imports.

extension UserProfile {
    init(from data: [String: Any], uid: String) {
        self.init(
            uid:           uid,
            name:          data["name"]    as? String ?? "",
            email:         data["email"]   as? String ?? "",
            school:        data["school"]  as? String ?? "",
            role:          UserRole(rawValue: data["role"] as? String ?? "") ?? .student,
            requestedRole: UserRole(rawValue: data["requestedRole"] as? String ?? "") ?? .student,
            credits:       data["credits"] as? Int ?? 0,
            year:          data["year"]    as? String ?? ""
        )
    }
}

extension RPEvent {
    init?(from data: [String: Any], id: String) {
        guard let name = data["name"] as? String else { return nil }
        self.init(
            id:           id,
            name:         name,
            date:         (data["date"] as? Timestamp)?.dateValue() ?? Date(),
            description:  data["description"] as? String ?? "",
            location:     data["location"] as? String ?? "",
            organizerUid: data["organizerUid"] as? String ?? "",
            tags:         data["tags"] as? [String] ?? [],
            colorTheme:   EventColorTheme(rawValue: data["colorTheme"] as? String ?? "") ?? .cool,
            isFeatured:   data["isFeatured"] as? Bool ?? false
        )
    }
}

extension RideOffer {
    init?(from data: [String: Any], id: String) {
        guard let eventId = data["eventId"] as? String else { return nil }
        self.init(
            id:             id,
            eventId:        eventId,
            driverUid:      data["driverUid"] as? String ?? "",
            driverName:     data["driverName"] as? String ?? "Driver",
            seatsAvailable: data["seatsAvailable"] as? Int ?? 0,
            totalSeats:     data["totalSeats"] as? Int ?? 1,
            notes:          data["notes"] as? String ?? ""
        )
    }
}

extension RideRequest {
    init?(from data: [String: Any], id: String) {
        guard let eventId = data["eventId"] as? String else { return nil }
        self.init(
            id:           id,
            fromUserUid:  data["fromUserUid"] as? String ?? "",
            fromUserName: data["fromUserName"] as? String ?? "Someone",
            offerId:      data["offerId"] as? String ?? "",
            eventId:      eventId,
            status:       RequestStatus(rawValue: data["status"] as? String ?? "") ?? .pending,
            timestamp:    (data["timestamp"] as? Timestamp)?.dateValue() ?? Date()
        )
    }
}
