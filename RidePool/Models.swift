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
        case .staff:      return "Staff / Faculty"
        case .studentRep: return "Student Rep / Club Organizer"
        }
    }

    var subtitle: String {
        switch self {
        case .student:    return "Attend events and request rides"
        case .staff:      return "Post events and oversee the platform"
        case .studentRep: return "Post events on behalf of your club"
        }
    }

    var icon: String {
        switch self {
        case .student:    return "graduationcap"
        case .staff:      return "person.badge.key"
        case .studentRep: return "star.circle"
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

    /// "Student", or e.g. "Student (Staff / Faculty pending approval)".
    var roleSummary: String {
        role == .student && requestedRole != .student
            ? "\(role.displayName) (\(requestedRole.displayName) pending approval)"
            : role.displayName
    }

    static let sample: [RPUser] = [
        RPUser(uid: "sample-1", name: "Rana Ahmed", email: "rana@school.edu", credits: 120,
               school: "Redmond High School", year: "Junior", role: .studentRep),
    ]
}

// MARK: - Event Color Theme

enum EventColorTheme: String, CaseIterable, Identifiable {
    case warm, cool, hero, green
    var id: String { rawValue }

    var matteColor: Color {
        switch self {
        case .warm:  return Color(red: 0.80, green: 0.54, blue: 0.42)
        case .cool:  return Color(red: 0.44, green: 0.60, blue: 0.80)
        case .hero:  return Color(red: 0.54, green: 0.50, blue: 0.80)
        case .green: return Color(red: 0.36, green: 0.67, blue: 0.52)
        }
    }

    var gradient: LinearGradient {
        switch self {
        case .warm:
            return LinearGradient(colors: [Color(red:0.82,green:0.56,blue:0.44), Color(red:0.74,green:0.44,blue:0.38)],
                                  startPoint: .topLeading, endPoint: .bottomTrailing)
        case .cool:
            return LinearGradient(colors: [Color(red:0.48,green:0.63,blue:0.82), Color(red:0.38,green:0.52,blue:0.78)],
                                  startPoint: .topLeading, endPoint: .bottomTrailing)
        case .hero:
            return LinearGradient(colors: [Color(red:0.56,green:0.52,blue:0.82), Color(red:0.46,green:0.40,blue:0.78)],
                                  startPoint: .topLeading, endPoint: .bottomTrailing)
        case .green:
            return LinearGradient(colors: [Color(red:0.38,green:0.70,blue:0.54), Color(red:0.28,green:0.58,blue:0.44)],
                                  startPoint: .topLeading, endPoint: .bottomTrailing)
        }
    }

    var label: String {
        switch self {
        case .warm:  return "Warm"
        case .cool:  return "Cool"
        case .hero:  return "Indigo"
        case .green: return "Green"
        }
    }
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

    var formattedDate: String {
        let f = DateFormatter(); f.dateFormat = "MMM d, yyyy"
        return f.string(from: date)
    }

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
        if secs < 60   { return "Just now" }
        if secs < 3600 { return "\(Int(secs/60))m ago" }
        if secs < 86400 { return "\(Int(secs/3600))h ago" }
        return "\(Int(secs/86400))d ago"
    }
}

// MARK: - Shop Item

// Prices are also enforced in web/firestore.rules (redemptions). Keep both in sync.
struct ShopItem: Identifiable {
    let id: Int
    var name: String
    var creditsRequired: Int
    var emoji: String
    var category: String

    static let catalog: [ShopItem] = [
        ShopItem(id:1, name:"School Hoodie",  creditsRequired:150, emoji:"👕", category:"Apparel"),
        ShopItem(id:2, name:"Water Bottle",   creditsRequired:75,  emoji:"🫙", category:"Accessories"),
        ShopItem(id:3, name:"Sticker Pack",   creditsRequired:30,  emoji:"⭐", category:"Fun"),
        ShopItem(id:4, name:"$10 Gift Card",  creditsRequired:200, emoji:"🎁", category:"Gift Cards"),
        ShopItem(id:5, name:"Backpack",       creditsRequired:300, emoji:"🎒", category:"Accessories"),
        ShopItem(id:6, name:"Phone Stand",    creditsRequired:50,  emoji:"📱", category:"Tech"),
    ]
}

// MARK: - Past Ride

struct PastRide: Identifiable {
    let id: String
    var event: RPEvent
    var role: String
    var creditsEarned: Int
}
