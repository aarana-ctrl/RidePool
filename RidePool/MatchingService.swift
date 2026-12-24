// MatchingService.swift – RidePool
// Scores and ranks ride offers so the best match floats to the top.
//
// Score breakdown (0–90), mirrored by rankOffers() in the web app:
//   +40  Seats available  (more seats = higher score)
//   +30  Free seats       (prefer partially filled cars over empty or nearly full)
//   +20  Has a note       (drivers who wrote something are more reliable)
// Ties are broken by offer ID, so the order never changes between launches.

import Foundation

enum MatchingService {
    /// Other people's offers, best first.
    static func rank(offers: [RideOffer], for eventId: String, excludingUid: String) -> [RideOffer] {
        offers
            .filter { $0.eventId == eventId && $0.driverUid != excludingUid }
            .sorted { (score($1), $0.id) < (score($0), $1.id) }
    }

    private static func score(_ offer: RideOffer) -> Int {
        let free = Double(offer.seatsAvailable) / Double(max(offer.totalSeats, 1))
        return min(offer.seatsAvailable, 4) * 10
            + (free > 0.75 ? 10 : free > 0.25 ? 30 : 15)
            + (offer.notes.count > 10 ? 20 : 0)
    }
}
