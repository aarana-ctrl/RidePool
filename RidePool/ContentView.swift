// ContentView.swift – RidePool
// The five tabs, in the same order as the website.

import SwiftUI

struct ContentView: View {
    @StateObject private var state: AppState

    init(state: @autoclosure @escaping () -> AppState) {
        _state = StateObject(wrappedValue: state())
    }

    var body: some View {
        TabView {
            Tab("Events", systemImage: "calendar") { HomeView() }
            Tab("My rides", systemImage: "point.topleft.down.to.point.bottomright.curvepath") { MyRidesView() }
            Tab("Inbox", systemImage: "tray") { InboxView() }.badge(state.asks.count)
            Tab("Rewards", systemImage: "gift") { ShopView() }
            Tab("You", systemImage: "person") { ProfileView() }
        }
        .toastOverlay(message: state.toastMessage)
        .foregroundStyle(Color.rpInk)
        .tint(.rpInk)
        .environmentObject(state)
    }
}

#Preview { ContentView(state: AppState()) }
