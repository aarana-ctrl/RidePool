// ContentView.swift – RidePool
// Root layout with clean white tab bar.

import SwiftUI

struct ContentView: View {
    @StateObject private var state: AppState
    @State private var selectedTab: Tab = .home

    init(state: @autoclosure @escaping () -> AppState) {
        _state = StateObject(wrappedValue: state())
    }

    enum Tab: Int, CaseIterable { case home, rides, create, inbox, profile }

    var body: some View {
        ZStack(alignment: .bottom) {
            Group {
                switch selectedTab {
                case .home:    HomeView()
                case .rides:   MyRidesView()
                case .create:  CreateEventView()
                case .inbox:   NotificationsView()
                case .profile: ProfileView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            RPTabBar(selected: $selectedTab, pendingCount: state.pendingCount)
        }
        .environmentObject(state)
        .toastOverlay(message: $state.toastMessage)
        .ignoresSafeArea(edges: .bottom)
    }
}

// MARK: - Tab Bar

private struct RPTabBar: View {
    @Binding var selected: ContentView.Tab
    let pendingCount: Int

    private var safeBottom: CGFloat {
        (UIApplication.shared.connectedScenes.first as? UIWindowScene)?
            .windows.first?.safeAreaInsets.bottom ?? 0
    }

    var body: some View {
        HStack(spacing: 0) {
            RPTabItem(tab: .home,    icon: "house",   label: "Home",    selected: $selected)
            RPTabItem(tab: .rides,   icon: "car",     label: "Rides",   selected: $selected)
            RPTabItemCreate(selected: $selected)
            RPTabItemBadge(tab: .inbox, icon: "bell", label: "Inbox",   selected: $selected, badge: pendingCount)
            RPTabItem(tab: .profile, icon: "person",  label: "Profile", selected: $selected)
        }
        .padding(.horizontal, 8)
        .padding(.top, 10)
        .padding(.bottom, max(safeBottom, 12))
        .background(Color.rpSurface)
        .shadow(color: Color.black.opacity(0.07),
                radius: 16, x: 0, y: -3)
    }
}

private struct RPTabItem: View {
    let tab: ContentView.Tab
    let icon: String
    let label: String
    @Binding var selected: ContentView.Tab
    var isOn: Bool { selected == tab }

    var body: some View {
        Button {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { selected = tab }
        } label: {
            VStack(spacing: 4) {
                Image(systemName: isOn ? "\(icon).fill" : icon)
                    .font(.system(size: 20))
                    .foregroundColor(isOn ? .rpPrimary : Color(.tertiaryLabel))
                    .scaleEffect(isOn ? 1.05 : 1)
                    .animation(.spring(response: 0.3), value: isOn)
                Text(label)
                    .font(.system(size: 10, weight: isOn ? .semibold : .regular))
                    .foregroundColor(isOn ? .rpPrimary : Color(.tertiaryLabel))
            }
            .frame(maxWidth: .infinity)
        }
    }
}

private struct RPTabItemBadge: View {
    let tab: ContentView.Tab
    let icon: String
    let label: String
    @Binding var selected: ContentView.Tab
    let badge: Int
    var isOn: Bool { selected == tab }

    var body: some View {
        Button {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { selected = tab }
        } label: {
            VStack(spacing: 4) {
                ZStack(alignment: .topTrailing) {
                    Image(systemName: isOn ? "\(icon).fill" : icon)
                        .font(.system(size: 20))
                        .foregroundColor(isOn ? .rpPrimary : Color(.tertiaryLabel))
                        .scaleEffect(isOn ? 1.05 : 1)
                        .animation(.spring(response: 0.3), value: isOn)
                    if badge > 0 {
                        Text("\(min(badge, 9))")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundColor(.white)
                            .frame(width: 14, height: 14)
                            .background(Color.rpRose)
                            .clipShape(Circle())
                            .offset(x: 8, y: -6)
                    }
                }
                Text(label)
                    .font(.system(size: 10, weight: isOn ? .semibold : .regular))
                    .foregroundColor(isOn ? .rpPrimary : Color(.tertiaryLabel))
            }
            .frame(maxWidth: .infinity)
        }
    }
}

private struct RPTabItemCreate: View {
    @Binding var selected: ContentView.Tab
    var isOn: Bool { selected == .create }

    var body: some View {
        Button {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { selected = .create }
        } label: {
            VStack(spacing: 4) {
                ZStack {
                    RoundedRectangle(cornerRadius: 13, style: .continuous)
                        .fill(Color.rpPrimary)
                        .frame(width: 44, height: 32)
                        .shadow(color: Color.rpPrimary.opacity(0.25), radius: 8, x: 0, y: 3)
                    Image(systemName: "plus")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.white)
                }
                .scaleEffect(isOn ? 1.06 : 1)
                .animation(.spring(response: 0.3), value: isOn)
                Text("Post")
                    .font(.system(size: 10, weight: isOn ? .semibold : .regular))
                    .foregroundColor(isOn ? .rpPrimary : Color(.tertiaryLabel))
            }
            .frame(maxWidth: .infinity)
        }
    }
}

#Preview { ContentView(state: AppState()) }
