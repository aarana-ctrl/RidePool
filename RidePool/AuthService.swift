// AuthService.swift – RidePool
// Firebase Auth + Firestore user profile management.
// REQUIRES: Firebase SDK via Swift Package Manager (see setup guide).

import Foundation
import SwiftUI
import Combine
import FirebaseAuth
import FirebaseFirestore

// MARK: - UserProfile  (mirrors a Firestore /users/{uid} document)

struct UserProfile: Codable, Equatable {
    var uid: String
    var name: String
    var email: String
    var school: String
    var role: UserRole
    var credits: Int
    var year: String

    /// Bridge to the legacy RPUser type used throughout existing views.
    func toRPUser() -> RPUser {
        // Use a stable Int id derived from the UID hash so it doesn't
        // collide with mock sample users (ids 1-5).
        let stableId = (abs(uid.hashValue) % 9000) + 1000
        return RPUser(id: stableId, uid: uid, name: name, email: email,
                      credits: credits, school: school, year: year, role: role)
    }
}

// MARK: - AuthService

@MainActor
final class AuthService: ObservableObject {

    // Shared singleton – injected into the environment in RidePoolApp.
    static let shared = AuthService()

    @Published var profile: UserProfile?   // nil = signed out
    @Published var isLoading  = false
    @Published var errorMessage: String?

    var isSignedIn: Bool { profile != nil }

    private var stateHandle: AuthStateDidChangeListenerHandle?
    private let db = Firestore.firestore()

    private init() {
        stateHandle = Auth.auth().addStateDidChangeListener { [weak self] _, user in
            Task { @MainActor [weak self] in
                guard let self else { return }
                if let user { await self.fetchProfile(uid: user.uid) }
                else        { self.profile = nil }
            }
        }
    }

    // MARK: - Email Validation

    /// Returns true for US .edu addresses and common K-12 school domains.
    static func isSchoolEmail(_ email: String) -> Bool {
        guard let domain = email.lowercased()
            .components(separatedBy: "@").last else { return false }
        if domain.hasSuffix(".edu")     { return true }  // universities / colleges
        if domain.contains(".k12.")     { return true }  // public K-12 (state pattern)
        if domain.hasSuffix(".k12.us")  { return true }  // alternate K-12 TLD
        return false
    }

    static let accessDeniedMessage =
        "Sorry, this platform is for students and staff members only."

    // MARK: - Sign In

    func signIn(email: String, password: String) async {
        guard Self.isSchoolEmail(email) else {
            errorMessage = Self.accessDeniedMessage
            return
        }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            try await Auth.auth().signIn(withEmail: email, password: password)
            // profile is set automatically by the state-change listener above
        } catch {
            errorMessage = friendlyError(error)
        }
    }

    // MARK: - Sign Up

    func signUp(name: String, email: String, password: String,
                school: String, year: String, role: UserRole) async {
        guard Self.isSchoolEmail(email) else {
            errorMessage = Self.accessDeniedMessage
            return
        }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            let result = try await Auth.auth().createUser(withEmail: email, password: password)
            let p = UserProfile(uid: result.user.uid, name: name, email: email,
                                school: school, role: role, credits: 0, year: year)
            let data: [String: Any] = [
                "uid": p.uid,
                "name": p.name,
                "email": p.email,
                "school": p.school,
                "role": p.role.rawValue,
                "credits": p.credits,
                "year": p.year
            ]
            try await db.collection("users").document(p.uid).setData(data)
            self.profile = p
        } catch {
            errorMessage = friendlyError(error)
        }
    }

    // MARK: - Sign Out

    func signOut() {
        try? Auth.auth().signOut()
        profile = nil
        errorMessage = nil
    }

    // MARK: - Fetch Profile from Firestore

    private func fetchProfile(uid: String) async {
        do {
            let doc = try await db.collection("users").document(uid).getDocument()
            guard let data = doc.data() else {
                errorMessage = "Could not load your profile. Please try again."
                return
            }
            profile = UserProfile(
                uid:     data["uid"]     as? String ?? uid,
                name:    data["name"]    as? String ?? "",
                email:   data["email"]   as? String ?? "",
                school:  data["school"]  as? String ?? "",
                role:    UserRole(rawValue: data["role"] as? String ?? "") ?? .student,
                credits: data["credits"] as? Int    ?? 0,
                year:    data["year"]    as? String ?? ""
            )
        } catch {
            errorMessage = "Could not load your profile. Please try again."
        }
    }

    // MARK: - Helpers

    private func friendlyError(_ error: Error) -> String {
        let code = (error as NSError).code
        switch AuthErrorCode(rawValue: code) {
        case .wrongPassword, .invalidCredential:
            return "Incorrect email or password."
        case .userNotFound:
            return "No account found with that email."
        case .emailAlreadyInUse:
            return "An account already exists for this email."
        case .weakPassword:
            return "Password must be at least 6 characters."
        default:
            return error.localizedDescription
        }
    }
}
