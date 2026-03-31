// Models.swift – RidePool
// Data types for the entire app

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

    /// Only staff and student reps may post or manage events.
    var canPostEvents: Bool { self == .staff || self == .studentRep }
}

// MARK: - User

struct RPUser: Identifiable, Equatable {
    let id: Int
    var uid: String       // Firebase Auth UID; empty for sample/mock users
    var name: String
    var email: String
    var address: String
    var credits: Int
    var school: String
    var year: String
    var role: UserRole

    var initials: String {
        name.split(separator: " ").prefix(2).compactMap { $0.first }.map(String.init).joined()
    }
    var firstName: String { name.components(separatedBy: " ").first ?? name }

    var avatarColor: Color {
        let palette: [Color] = [
            Color(red: 0.44, green: 0.60, blue: 0.80),
            Color(red: 0.54, green: 0.50, blue: 0.80),
            Color(red: 0.78, green: 0.45, blue: 0.52),
            Color(red: 0.36, green: 0.67, blue: 0.52),
            Color(red: 0.80, green: 0.54, blue: 0.42),
        ]
        return palette[id % palette.count]
    }

    // Convenience for creating from a UserProfile after sign-in
    init(id: Int, uid: String = "", name: String, email: String, address: String = "",
         credits: Int, school: String, year: String, role: UserRole = .student) {
        self.id = id; self.uid = uid; self.name = name; self.email = email
        self.address = address; self.credits = credits; self.school = school
        self.year = year; self.role = role
    }

    static let sample: [RPUser] = [
        RPUser(id:1, name:"Rana Ahmed",     email:"rana@school.edu",    credits:120, school:"Redmond High School", year:"Junior",    role:.studentRep),
        RPUser(id:2, name:"Aditya Kumar",   email:"aditya@school.edu",  credits:85,  school:"Redmond High School", year:"Senior",    role:.student),
        RPUser(id:3, name:"Sarah Chen",     email:"sarah@school.edu",   credits:200, school:"Redmond High School", year:"Senior",    role:.staff),
        RPUser(id:4, name:"Marcus Johnson", email:"marcus@school.edu",  credits:45,  school:"Redmond High School", year:"Junior",    role:.student),
        RPUser(id:5, name:"Priya Patel",    email:"priya@school.edu",   credits:160, school:"Redmond High School", year:"Sophomore", role:.student),
    ]
}

// MARK: - Event Color Theme

enum EventColorTheme: String, CaseIterable, Identifiable {
    case warm, cool, hero, green
    var id: String { rawValue }

    /// Soft matte flat-fill color for event icon squares
    var matteColor: Color {
        switch self {
        case .warm:  return Color(red: 0.80, green: 0.54, blue: 0.42) // terracotta
        case .cool:  return Color(red: 0.44, green: 0.60, blue: 0.80) // slate blue
        case .hero:  return Color(red: 0.54, green: 0.50, blue: 0.80) // dusty violet
        case .green: return Color(red: 0.36, green: 0.67, blue: 0.52) // sage
        }
    }

    /// Gentle two-stop gradient for hero sections (barely perceptible shift)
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

struct RPEvent: Identifiable {
    let id: Int
    var name: String
    var date: Date
    var description: String
    var location: String
    var organizerId: Int
    var tags: [String]
    var colorTheme: EventColorTheme
    var isFeatured: Bool

    var formattedDate: String {
        let f = DateFormatter(); f.dateFormat = "MMM d, yyyy"
        return f.string(from: date)
    }

    private static func d(_ s: String) -> Date {
        let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"
        return f.date(from: s) ?? Date()
    }

    static let sample: [RPEvent] = [
        RPEvent(id:1,  name:"Homecoming 2024",          date:d("2024-04-15"),
                description:"The biggest school event of the year! Join us for a night of fun, dancing, and celebrating our school spirit.",
                location:"School Gymnasium", organizerId:3, tags:["Dance","Social"], colorTheme:.warm, isFeatured:true),
        RPEvent(id:2,  name:"ISA × MSA Eid Celebration", date:d("2024-04-10"),
                description:"The greatest collab ever! Celebrating Eid with food, music, and the whole school community.",
                location:"Student Center", organizerId:2, tags:["Cultural","Food"], colorTheme:.cool, isFeatured:true),
        RPEvent(id:3,  name:"ISA Garba Night",           date:d("2024-04-18"),
                description:"Dance off! Come join the annual Garba night hosted by ISA. Traditional dance, amazing food, and great company.",
                location:"Main Auditorium", organizerId:2, tags:["Dance","Cultural"], colorTheme:.hero, isFeatured:true),
        RPEvent(id:4,  name:"RHS Cybersecurity Club",    date:d("2024-03-29"),
                description:"Friday meeting! Learn about cybersecurity, ethical hacking, and compete in CTF challenges.",
                location:"CS Lab 204", organizerId:4, tags:["Tech","Club"], colorTheme:.green, isFeatured:true),
        RPEvent(id:5,  name:"Spring Sports Banquet",     date:d("2024-05-15"),
                description:"Celebrating our amazing athletes and their achievements this season. Dinner and awards ceremony.",
                location:"Main Cafeteria", organizerId:3, tags:["Sports","Social"], colorTheme:.warm, isFeatured:false),
        RPEvent(id:6,  name:"Art Show 2024",             date:d("2024-05-08"),
                description:"Annual student art showcase featuring paintings, sculptures, photography, and digital art.",
                location:"Art Gallery, Bldg B", organizerId:5, tags:["Arts","Exhibition"], colorTheme:.cool, isFeatured:false),
    ]
}

// MARK: - Ride Offer

struct RideOffer: Identifiable {
    let id: Int
    var eventId: Int
    var driverId: Int
    var seatsAvailable: Int
    var totalSeats: Int
    var notes: String

    /// Fraction of seats taken
    var occupancy: Double { Double(totalSeats - seatsAvailable) / Double(totalSeats) }

    static let sample: [RideOffer] = [
        RideOffer(id:1, eventId:1, driverId:3, seatsAvailable:3, totalSeats:4, notes:"Picking up from north side. Leaving 6:30 PM."),
        RideOffer(id:2, eventId:1, driverId:4, seatsAvailable:2, totalSeats:3, notes:"Leaving at 6 PM from downtown area."),
        RideOffer(id:3, eventId:2, driverId:5, seatsAvailable:4, totalSeats:4, notes:"Happy to make multiple stops!"),
        RideOffer(id:4, eventId:3, driverId:3, seatsAvailable:1, totalSeats:4, notes:"Almost full – hurry!"),
        // Rana's own offer so she sees a notification from Aditya
        RideOffer(id:5, eventId:1, driverId:1, seatsAvailable:3, totalSeats:4, notes:"Happy to give rides to Homecoming!"),
    ]
}

// MARK: - Ride Request (a.k.a. Notification)

enum RequestStatus: String, Equatable {
    case pending, accepted, declined
}

struct RideRequest: Identifiable {
    let id: Int
    var fromUserId: Int   // the rider making the request
    var offerId: Int      // which offer they're requesting
    var eventId: Int
    var status: RequestStatus
    var timeAgo: String

    static let sample: [RideRequest] = [
        // Aditya requesting Rana's offer for Homecoming → shows in Rana's notifications
        RideRequest(id:1, fromUserId:2, offerId:5, eventId:1, status:.pending, timeAgo:"2 hours ago"),
    ]
}

// MARK: - Shop Item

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

// MARK: - Past Ride (for My Rides history)

struct PastRide: Identifiable {
    let id: Int
    var eventName: String
    var date: Date
    var role: String          // "Driver" or "Passenger"
    var creditsEarned: Int

    static let sample: [PastRide] = [
        PastRide(id:1, eventName:"RHS Cybersecurity Club", date:Date().addingTimeInterval(-604800), role:"Driver",    creditsEarned:20),
        PastRide(id:2, eventName:"Winter Formal 2023",     date:Date().addingTimeInterval(-2592000), role:"Passenger", creditsEarned:5),
    ]
}
