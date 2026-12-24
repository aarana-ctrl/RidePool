// Models.swift – RidePool
// IDs are Firestore document IDs; for users, the Firebase UID.

import Foundation
import SwiftUI

// MARK: - User Role

enum UserRole: String, Codable, CaseIterable, Identifiable {
    case student    = "student"
    case staff      = "staff"
    case studentRep = "studentRep"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .student:    return "Student"
        case .staff:      return "Staff or faculty"
        case .studentRep: return "Student rep or club organizer"
        }
    }

    var subtitle: String {
        switch self {
        case .student:    return "Go to events, ask for rides, offer rides"
        case .staff:      return "Post events for the school"
        case .studentRep: return "Post events for your club"
        }
    }

    var canPostEvents: Bool { self == .staff || self == .studentRep }
}

// MARK: - User

struct RPUser: Identifiable, Equatable {
    var uid: String
    var name: String
    var email: String
    var credits: Int
    var school: String
    var year: String
    var role: UserRole = .student
    var requestedRole: UserRole = .student

    var id: String { uid }
    var firstName: String { name.components(separatedBy: " ").first ?? name }

    /// Asked to post events, but nobody has approved it yet.
    var isAwaitingApproval: Bool { role == .student && requestedRole != .student }

    static let sample: [RPUser] = [
        RPUser(uid: "sample-1", name: "Rana Ahmed", email: "rana@school.edu", credits: 120,
               school: "Redmond High School", year: "Junior", role: .studentRep),
    ]
}

// MARK: - Event Color Theme

/// Still stored with each event because firestore.rules requires it. The picture
/// now comes from EventArt.
enum EventColorTheme: String { case warm, cool, hero, green }

// MARK: - Event photos

/// Chosen from the event's name first, then its kind. Keep in sync with
/// ART_BY_NAME and ART_BY_KIND in web/art.js. The photos come from Unsplash (free licence).
enum EventArt {
    private static let byName: [(words: String, art: [String])] = [
        ("swim|pool|water polo|diving", ["Swim"]),
        ("\\bski|snow|sled", ["Snow"]),
        ("basketball|volleyball|hoops|gym", ["Court"]),
        ("bonfire|beach|camp(fire|ing|out)", ["Bonfire"]),
        ("food bank|toy drive|clothing drive|donat|volunteer", ["Produce"]),
        ("robot|engineer|maker|build night", ["Robotics"]),
        ("science|chemistry|biology|\\blab\\b", ["Lab"]),
        ("audition|musical|theat|drama|\\bplay\\b|improv", ["Curtain"]),
        ("choir|concert|band|orchestra|open mic", ["Stage"]),
    ]
    private static let byKind: [String: [String]] = [
        "Sports": ["Floodlights"], "Exhibition": ["Gallery"], "Dance": ["Disco"], "Cultural": ["Lanterns"], "Arts": ["Stage", "Curtain"],
        "Food": ["Food"], "Tech": ["Code"], "Academic": ["Books"], "Social": ["Lights"], "Club": ["Lights"],
    ]

    static func asset(name: String, tags: [String]) -> String {
        let named = byName.first { name.range(of: $0.words, options: [.regularExpression, .caseInsensitive]) != nil }?.art
        let kinds = tags.filter { byKind[$0] != nil }
        let kind = kinds.first { $0 != "Club" && $0 != "Social" } ?? kinds.first
        let choices = named ?? kind.flatMap { byKind[$0] } ?? ["Road"]
        return "Art" + choices[Int(name.stableHash % UInt32(choices.count))]
    }
}

extension String {
    /// The same number for the same text on every device, and on the web (hash() in art.js).
    var stableHash: UInt32 { utf16.reduce(UInt32(7)) { $0 &* 31 &+ UInt32($1) } }
}

// MARK: - Event

struct RPEvent: Identifiable, Hashable {
    var id: String = UUID().uuidString
    var name: String
    var date: Date
    var description: String
    var location: String
    var organizerUid: String
    var tags: [String]
    var colorTheme: EventColorTheme
    var isFeatured: Bool

    /// Stays listed for a few hours after it starts, for the ride home.
    var isUpcoming: Bool { date > Date().addingTimeInterval(-3 * 3600) }

    var art: String { EventArt.asset(name: name, tags: tags) }

    var time: String { date.formatted(date: .omitted, time: .shortened) }
    var when: String { Self.when(date) }
    /// "Today", "Tomorrow", "Saturday", then "Sat, January 9"
    var day: String {
        let calendar = Calendar.current
        if calendar.isDateInToday(date) { return "Today" }
        if calendar.isDateInTomorrow(date) { return "Tomorrow" }
        let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: .now), to: date).day ?? 0
        return date.formatted((0..<7).contains(days) ? .dateTime.weekday(.wide) : .dateTime.weekday(.abbreviated).month(.wide).day())
    }

    /// "Tonight at 7:00 PM", "Tomorrow at 5:30 PM", "Saturday, December 26 at 8:00 PM"
    static func when(_ date: Date) -> String {
        let calendar = Calendar.current
        let day = calendar.isDateInToday(date) ? (calendar.component(.hour, from: date) >= 17 ? "Tonight" : "Today")
            : calendar.isDateInTomorrow(date) ? "Tomorrow"
            : date.formatted(.dateTime.weekday(.wide).month(.wide).day())
        return "\(day) at \(date.formatted(date: .omitted, time: .shortened))"
    }

    static let allTags = ["Dance", "Social", "Cultural", "Food", "Tech", "Club", "Sports", "Arts", "Exhibition", "Academic"]

    func hash(into hasher: inout Hasher) { hasher.combine(id) }
    static func == (l: RPEvent, r: RPEvent) -> Bool { l.id == r.id }

    static let sample: [RPEvent] = [
        RPEvent(id: "evt-1", name: "Homecoming", date: Date().addingTimeInterval(86400 * 7),
                description: "The biggest school event of the year! Join us for a night of fun and dancing.",
                location: "School Gymnasium", organizerUid: "sample-3",
                tags: ["Dance", "Social"], colorTheme: .warm, isFeatured: true),
    ]
}

// MARK: - Ride Offer

struct RideOffer: Identifiable {
    var id: String = UUID().uuidString
    var eventId: String
    var driverUid: String
    var driverName: String
    var seatsAvailable: Int
    var totalSeats: Int
    var notes: String
}

// MARK: - Ride Request

enum RequestStatus: String, Equatable {
    case pending, accepted, declined
}

struct RideRequest: Identifiable {
    var id: String
    var fromUserUid: String
    var fromUserName: String
    var offerId: String
    var eventId: String
    var status: RequestStatus
    var timestamp: Date

    var timeAgo: String {
        let secs = Date().timeIntervalSince(timestamp)
        if secs < 60 { return "just now" }
        if secs < 3600 { return "\(Int(secs / 60)) min ago" }
        if secs < 86400 { return "\(Int(secs / 3600).counted("hour")) ago" }
        if secs < 7 * 86400 { return "\(Int(secs / 86400).counted("day")) ago" }
        return timestamp.formatted(date: .abbreviated, time: .omitted)
    }
}

// MARK: - Shop Item

// Prices are also enforced in web/firestore.rules (redemptions). Keep both in sync.
// The picture for each item is the "Reward<id>" asset.
struct ShopItem: Identifiable {
    let id: Int
    let name: String
    let creditsRequired: Int

    static let catalog: [ShopItem] = [
        ShopItem(id: 3, name: "Sticker pack",  creditsRequired: 30),
        ShopItem(id: 6, name: "Phone stand",   creditsRequired: 50),
        ShopItem(id: 2, name: "Water bottle",  creditsRequired: 75),
        ShopItem(id: 1, name: "School hoodie", creditsRequired: 150),
        ShopItem(id: 4, name: "$10 gift card", creditsRequired: 200),
        ShopItem(id: 5, name: "Backpack",      creditsRequired: 300),
    ]
}
