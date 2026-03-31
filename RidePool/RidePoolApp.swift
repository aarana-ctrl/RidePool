// RidePoolApp.swift – RidePool

import SwiftUI
import FirebaseCore
@main
struct RidePoolApp: App {

    // AuthService drives whether we show Login or the main app.
    @StateObject private var auth = AuthService.shared

    init() { FirebaseApp.configure() }

    var body: some Scene {
        WindowGroup {
            Group {
                if auth.isSignedIn, let profile = auth.profile {
                    ContentView()
                        .environmentObject(AppState(profile: profile))
                        .transition(.opacity)
                } else {
                    LoginView()
                        .environmentObject(auth)
                        .transition(.opacity)
                }
            }
            .animation(.easeInOut(duration: 0.25), value: auth.isSignedIn)
            .preferredColorScheme(.light)
        }
    }
}
