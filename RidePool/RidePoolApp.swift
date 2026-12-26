// RidePoolApp.swift – RidePool

import SwiftUI
import FirebaseCore
import GoogleSignIn

@main
struct RidePoolApp: App {

    @StateObject private var auth = AuthService.shared

    init() {
        FirebaseApp.configure()
        #if DEBUG
        if Demo.isOn { Demo.connect() }
        #endif
    }

    var body: some Scene {
        WindowGroup {
            Group {
                if auth.needsOnboarding {
                    OnboardingView()
                        .environmentObject(auth)
                        .transition(.opacity)
                } else if let profile = auth.profile {
                    ContentView(state: AppState(profile: profile))
                        .id(profile.uid)
                        .transition(.opacity)
                } else {
                    LoginView()
                        .environmentObject(auth)
                        .transition(.opacity)
                }
            }
            .animation(.easeInOut(duration: 0.25), value: auth.isSignedIn)
            .animation(.easeInOut(duration: 0.25), value: auth.needsOnboarding)
            .preferredColorScheme(.dark)
            // Required for Google Sign-In callback
            .onOpenURL { url in
                GIDSignIn.sharedInstance.handle(url)
            }
        }
    }
}
