// ProfileView.swift – RidePool
// Clean profile on seamless background.

import SwiftUI

struct ProfileView: View {
    @EnvironmentObject var state: AppState
    @State private var selectedTab: ProfileTab = .overview

    enum ProfileTab: String, CaseIterable {
        case overview = "Overview"
        case events   = "Events"
        case settings = "Settings"
    }

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 20) {
                    avatarCard
                    creditsCard
                    tabPicker
                    tabContent
                    Spacer(minLength: 90)
                }
                .padding(.horizontal, 20)
                .padding(.top, 24)
            }
            .background(Color.rpBackground.ignoresSafeArea())
            .navigationTitle("Profile")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    // MARK: - Avatar card (white island)

    private var avatarCard: some View {
        HStack(spacing: 16) {
            RPAvatar(user: state.currentUser, size: 60)
            VStack(alignment: .leading, spacing: 4) {
                Text(state.currentUser.name)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(Color(.label))
                Text("\(state.currentUser.school)")
                    .font(.system(size: 13))
                    .foregroundColor(Color(.secondaryLabel))
                Text(state.currentUser.year)
                    .font(.system(size: 12))
                    .foregroundColor(Color(.tertiaryLabel))
            }
            Spacer()
        }
        .rpCard()
    }

    // MARK: - Credits card

    private var creditsCard: some View {
        HStack(spacing: 16) {
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color.rpPrimaryTint)
                    .frame(width: 46, height: 46)
                Image(systemName: "star.fill")
                    .font(.system(size: 20))
                    .foregroundColor(.rpPrimary)
            }
            VStack(alignment: .leading, spacing: 3) {
                Text("\(state.currentUser.credits) credits")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(Color(.label))
                Text("Earn more by giving rides")
                    .font(.system(size: 12))
                    .foregroundColor(Color(.secondaryLabel))
            }
            Spacer()
            NavigationLink { ShopView() } label: {
                Text("Redeem")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.rpPrimary)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(Color.rpPrimaryTint)
                    .clipShape(Capsule())
            }
        }
        .rpCard()
    }

    // MARK: - Tab picker

    private var tabPicker: some View {
        HStack(spacing: 0) {
            ForEach(ProfileTab.allCases, id: \.rawValue) { tab in
                Button {
                    withAnimation(.spring(response: 0.25)) { selectedTab = tab }
                } label: {
                    Text(tab.rawValue)
                        .font(.system(size: 13, weight: selectedTab == tab ? .semibold : .regular))
                        .foregroundColor(selectedTab == tab ? .rpPrimary : Color(.secondaryLabel))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
                        .background(
                            Group {
                                if selectedTab == tab {
                                    RoundedRectangle(cornerRadius: 9)
                                        .fill(Color.rpSurface)
                                        .subtleShadow()
                                }
                            }
                        )
                }
            }
        }
        .padding(4)
        .background(Color(.systemFill))
        .clipShape(RoundedRectangle(cornerRadius: 13))
    }

    // MARK: - Tab content

    @ViewBuilder
    private var tabContent: some View {
        switch selectedTab {
        case .overview:  overviewTab
        case .events:    eventsTab
        case .settings:  settingsTab
        }
    }

    private var overviewTab: some View {
        VStack(spacing: 0) {
            ForEach(Array(statRows.enumerated()), id: \.element.label) { index, row in
                HStack(spacing: 12) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .fill(Color.rpPrimaryTint)
                            .frame(width: 34, height: 34)
                        Text(row.emoji)
                            .font(.system(size: 16))
                    }
                    Text(row.label)
                        .font(.system(size: 15))
                        .foregroundColor(Color(.label))
                    Spacer()
                    Text(row.value)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(.rpPrimary)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 14)

                if index < statRows.count - 1 {
                    Divider().padding(.leading, 62)
                }
            }
        }
        .background(Color.rpSurface)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .cardShadow()
    }

    private var statRows: [(emoji: String, label: String, value: String)] {
        let past = state.pastRides
        return [
            ("🚗", "Rides Given",    "\(past.filter { $0.role == "Driver" }.count)"),
            ("📍", "Rides Received", "\(past.filter { $0.role == "Passenger" }.count)"),
            ("🎓", "Role",           state.currentUser.roleSummary),
        ]
    }

    private var eventsTab: some View {
        let mine = state.events.filter { $0.organizerUid == state.currentUser.uid }
        return Group {
            if mine.isEmpty {
                EmptyStateView(emoji: "📅", title: "No events yet",
                               subtitle: "Events you post will appear here.")
                    .background(Color.rpSurface)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .cardShadow()
            } else {
                VStack(spacing: 10) {
                    ForEach(mine) { event in
                        NavigationLink { EventDetailView(event: event) } label: {
                            EventListRow(event: event)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private var settingsTab: some View {
        VStack(spacing: 0) {
            ForEach(Array(settingItems.enumerated()), id: \.element.label) { index, item in
                Button(action: item.action) {
                    HStack(spacing: 12) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 9, style: .continuous)
                                .fill(item.danger
                                    ? Color.rpRose.opacity(0.10)
                                    : Color.rpPrimaryTint)
                                .frame(width: 34, height: 34)
                            Image(systemName: item.icon)
                                .font(.system(size: 14))
                                .foregroundColor(item.danger ? .rpRose : .rpPrimary)
                        }
                        Text(item.label)
                            .font(.system(size: 15))
                            .foregroundColor(item.danger ? .rpRose : Color(.label))
                        Spacer()
                        if !item.danger {
                            Image(systemName: "chevron.right")
                                .font(.system(size: 11))
                                .foregroundColor(Color(.quaternaryLabel))
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 14)
                }

                if index < settingItems.count - 1 {
                    Divider().padding(.leading, 62)
                }
            }
        }
        .background(Color.rpSurface)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .cardShadow()
    }

    private struct SettingItem {
        let icon: String; let label: String; var danger = false; var action: () -> Void = {}
    }
    private var settingItems: [SettingItem] { [
        SettingItem(icon: "person.crop.circle",                      label: "Edit Profile"),
        SettingItem(icon: "bell",                                    label: "Notifications"),
        SettingItem(icon: "questionmark.circle",                     label: "Help & Support"),
        SettingItem(icon: "rectangle.portrait.and.arrow.right",      label: "Sign Out", danger: true,
                    action: { AuthService.shared.signOut() }),
    ]}
}

#Preview { ProfileView().environmentObject(AppState()) }
