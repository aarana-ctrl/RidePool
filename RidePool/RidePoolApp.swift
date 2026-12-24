// RidePoolApp.swift – RidePool

import SwiftUI
import FirebaseAuth
import FirebaseCore
import FirebaseFirestore
import GoogleSignIn

@main
struct RidePoolApp: App {

    @StateObject private var auth = AuthService.shared

    init() {
        FirebaseApp.configure()
        #if DEBUG
        // Launch with -useEmulator to test against the local Firebase emulators
        // (ports from web/firebase.json) instead of the live project.
        if ProcessInfo.processInfo.arguments.contains("-useEmulator") {
            Auth.auth().useEmulator(withHost: "localhost", port: 9099)
            try? Auth.auth().signOut()   // the test accounts are recreated with each demo
            let settings = Firestore.firestore().settings
            settings.host = "127.0.0.1:8085"
            settings.isSSLEnabled = false
            settings.cacheSettings = MemoryCacheSettings()
            Firestore.firestore().settings = settings
        }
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
