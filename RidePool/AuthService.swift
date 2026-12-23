// AuthService.swift – RidePool
// Firebase Auth + Firestore user profile management.
//
// After any sign-in, the auth state listener loads the profile and decides
// between the app, onboarding and the login screen.

import Foundation
import SwiftUI
import Combine
import FirebaseAuth
import GoogleSignIn
import FirebaseCore

// MARK: - UserProfile

struct UserProfile: Equatable {
    var uid: String
    var name: String
    var email: String
    var school: String
    var role: UserRole = .student            // set by an admin
    var requestedRole: UserRole = .student   // what the user asked for
    var credits: Int = 0
    var year: String

    func toRPUser() -> RPUser {
        RPUser(uid: uid, name: name, email: email, credits: credits, school: school,
               year: year, role: role, requestedRole: requestedRole)
    }
}

// MARK: - AuthService

@MainActor
final class AuthService: ObservableObject {

    static let shared = AuthService()

    @Published var profile: UserProfile?
    @Published var isLoading     = false
    @Published var errorMessage: String?
    @Published var needsOnboarding = false   // signed in, but no complete profile yet

    var isSignedIn: Bool { profile != nil }

    private var stateHandle: AuthStateDidChangeListenerHandle?
    private var isCreatingAccount = false   // signUp loads the profile itself

    private init() {
        stateHandle = Auth.auth().addStateDidChangeListener { [weak self] _, user in
            Task { @MainActor [weak self] in
                guard let self, !self.isCreatingAccount else { return }
                if let user { await self.loadProfile(for: user) }
                else        { self.profile = nil; self.needsOnboarding = false }
            }
        }
    }

    static let accessDeniedMessage =
        "Sorry, this platform is for students and staff members only."

    // MARK: - Sign In (Email)

    func signIn(email: String, password: String) async {
        guard await verifyDomain(email: email) else { return }
        isLoading = true; errorMessage = nil
        defer { isLoading = false }
        do {
            try await Auth.auth().signIn(withEmail: email, password: password)
        } catch {
            errorMessage = friendlyError(error)
        }
    }

    // MARK: - Sign Up (Email)

    func signUp(name: String, email: String, password: String,
                school: String, year: String, role: UserRole) async {
        guard await verifyDomain(email: email) else { return }
        isLoading = true; errorMessage = nil
        defer { isLoading = false }
        isCreatingAccount = true
        var user: User?
        do {
            let created = try await Auth.auth().createUser(withEmail: email, password: password).user
            user = created
            try await FirestoreService.shared.createProfile(
                UserProfile(uid: created.uid, name: name, email: created.email ?? email,
                            school: school, requestedRole: role, year: year))
        } catch {
            errorMessage = friendlyError(error)
        }
        isCreatingAccount = false
        // If only the profile write failed, this lands on onboarding to finish it.
        if let user { await loadProfile(for: user) }
    }

    // MARK: - Sign In with Google

    func signInWithGoogle() async {
        guard let clientID = FirebaseApp.app()?.options.clientID else { return }
        GIDSignIn.sharedInstance.configuration = GIDConfiguration(clientID: clientID)

        guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let rootVC = windowScene.windows.first?.rootViewController else { return }

        isLoading = true; errorMessage = nil
        defer { isLoading = false }

        do {
            let result = try await GIDSignIn.sharedInstance.signIn(withPresenting: rootVC)
            let email = result.user.profile?.email ?? ""

            // Verify school domain
            guard await verifyDomain(email: email) else { return }

            // Exchange Google tokens for Firebase credential
            guard let idToken = result.user.idToken?.tokenString else {
                errorMessage = "Google sign-in failed. Please try again."
                return
            }
            let credential = GoogleAuthProvider.credential(
                withIDToken: idToken,
                accessToken: result.user.accessToken.tokenString
            )
            try await Auth.auth().signIn(with: credential)
        } catch let error as GIDSignInError where error.code == .canceled {
            return
        } catch {
            errorMessage = friendlyError(error)
        }
    }

    // MARK: - Complete Onboarding

    func completeOnboarding(school: String, year: String, role: UserRole) async {
        guard let user = Auth.auth().currentUser else { return }
        isLoading = true; errorMessage = nil
        defer { isLoading = false }

        let email = user.email ?? ""
        let name = user.displayName ?? email.components(separatedBy: "@").first ?? "Student"
        let updated = UserProfile(uid: user.uid, name: name, email: email,
                                  school: school.trimmingCharacters(in: .whitespaces),
                                  requestedRole: role, year: year)
        do {
            if try await FirestoreService.shared.fetchProfile(uid: user.uid) == nil {
                try await FirestoreService.shared.createProfile(updated)
            } else {
                try await FirestoreService.shared.updateProfile(updated)
            }
            await loadProfile(for: user)
        } catch {
            errorMessage = friendlyError(error)
        }
    }

    // MARK: - Password Reset

    /// Returns true if the request went through. A missing account counts as success,
    /// so the screen never reveals which emails are registered.
    func resetPassword(email: String) async -> Bool {
        guard await verifyDomain(email: email) else { return false }
        errorMessage = nil
        do {
            try await Auth.auth().sendPasswordReset(withEmail: email)
            return true
        } catch {
            if AuthErrorCode(rawValue: (error as NSError).code) == .userNotFound { return true }
            errorMessage = friendlyError(error)
            return false
        }
    }

    // MARK: - Sign Out

    func signOut() {
        FirestoreService.shared.stopListeners()
        NotificationService.shared.syncEventReminders(for: [])
        try? Auth.auth().signOut()
        GIDSignIn.sharedInstance.signOut()
        profile = nil
        errorMessage = nil
        needsOnboarding = false
    }

    // MARK: - Private Helpers

    private func verifyDomain(email: String) async -> Bool {
        if await SchoolVerifier.shared.verify(email: email) != .denied { return true }
        errorMessage = Self.accessDeniedMessage
        return false
    }

    private func loadProfile(for user: User) async {
        guard await verifyDomain(email: user.email ?? "") else {
            signOut()
            errorMessage = Self.accessDeniedMessage
            return
        }
        do {
            let loaded = try await FirestoreService.shared.fetchProfile(uid: user.uid)
            // Set needsOnboarding first so the app never shows an incomplete profile.
            needsOnboarding = loaded?.school.isEmpty ?? true
            profile = loaded
        } catch {
            // Not the same as "no profile": never send an existing user to onboarding.
            errorMessage = "Could not load your profile. Please check your connection and try again."
        }
    }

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
