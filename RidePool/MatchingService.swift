// MatchingService.swift – RidePool
// Scores and ranks ride offers so the best match floats to the top.
//
// Score breakdown (0–90), mirrored by rankOffers() in the web app:
//   +40  Seats available  (more seats = higher score)
//   +30  Free seats       (prefer partially filled cars over empty or nearly full)
//   +20  Has a note       (drivers who wrote something are more reliable)
// Ties are broken by offer ID, so the order never changes between launches.

import Foundation

struct MatchScore {
    let offer: RideOffer
    let score: Int
    let reason: String
}

enum MatchingService {

    // MARK: - Rank Offers

    /// Returns offers sorted best-first. Excludes offers from `excludingUid`, and
    /// full cars unless the user already has a request in them (`requested`).
    static func rank(
        offers: [RideOffer],
        for eventId: String,
        excludingUid: String,
        requested: Set<String> = []
    ) -> [MatchScore] {
        offers
            .filter { $0.eventId == eventId
                   && $0.driverUid != excludingUid
                   && ($0.seatsAvailable > 0 || requested.contains($0.id)) }
            .map { score($0) }
            .sorted { ($1.score, $0.offer.id) < ($0.score, $1.offer.id) }
    }

    // MARK: - Scoring

    private static func score(_ offer: RideOffer) -> MatchScore {
        var points = 0
        var reasons: [String] = []

        // Seats available (0–40 pts)
        let seatScore = min(offer.seatsAvailable, 4) * 10
        points += seatScore
        if offer.seatsAvailable >= 3 { reasons.append("plenty of room") }

        // Share of seats still free (0–30 pts)
        let free = Double(offer.seatsAvailable) / Double(max(offer.totalSeats, 1))
        if free > 0.75 {
            points += 10
        } else if free > 0.25 {
            points += 30
            reasons.append("great fit")
        } else {
            points += 15
        }

        // Has a meaningful note (0–20 pts)
        if offer.notes.count > 10 {
            points += 20
            reasons.append("driver left a note")
        }

        let summary = reasons.isEmpty ? "Available" : reasons.capitalizingFirstLetter().joined(separator: " · ")
        return MatchScore(offer: offer, score: points, reason: summary)
    }
}

// MARK: - Helpers

private extension Array where Element == String {
    func capitalizingFirstLetter() -> [String] {
        map { s in
            guard let first = s.first else { return s }
            return first.uppercased() + s.dropFirst()
        }
    }
}
