// HomeView.swift – RidePool
// Seamless light background, clean floating card islands.

import SwiftUI

struct HomeView: View {
    @EnvironmentObject var state: AppState
    @State private var showSearch = false

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 36) {
                    headerSection
                    searchBarCard
                    eventsSection
                    Spacer(minLength: 110)
                }
                .padding(.horizontal, 22)
                .padding(.top, 32)
            }
            .background(Color.rpBackground.ignoresSafeArea())
            .navigationBarHidden(true)
            .navigationDestination(isPresented: $showSearch) {
                SearchView()
            }
            .navigationDestination(for: RPEvent.self) { event in
                EventDetailView(event: event)
            }
        }
    }

    // MARK: - Header

    private var headerSection: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Good \(timeOfDay),")
                    .font(.system(size: 17, weight: .medium))
                    .foregroundColor(Color(.secondaryLabel))
                Text(state.currentUser.firstName)
                    .font(.system(size: 38, weight: .bold, design: .rounded))
                    .foregroundColor(Color(.label))
            }
            Spacer()
            NavigationLink { ProfileView() } label: {
                RPAvatar(user: state.currentUser, size: 52)
                    .subtleShadow()
            }
        }
    }

    private var timeOfDay: String {
        let h = Calendar.current.component(.hour, from: Date())
        if h < 12 { return "morning" }
        if h < 17 { return "afternoon" }
        return "evening"
    }

    // MARK: - Search bar

    private var searchBarCard: some View {
        Button { showSearch = true } label: {
            HStack(spacing: 12) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(Color.rpPrimary.opacity(0.6))
                Text("Search events…")
                    .font(.system(size: 16))
                    .foregroundColor(Color(.tertiaryLabel))
                Spacer()
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 18)
            .background(Color.rpSurface)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .cardShadow()
        }
    }

    // MARK: - Events section

    private var eventsSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("Upcoming Events")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundColor(Color(.label))
                Spacer()
                NavigationLink(destination: SearchView()) {
                    Text("See all")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundColor(Color.rpPrimary)
                }
            }

            // Show the next 4 events
            let preview = Array(state.upcomingEvents.prefix(4))
            VStack(spacing: 0) {
                ForEach(Array(preview.enumerated()), id: \.element.id) { index, event in
                    NavigationLink(value: event) {
                        HomeEventRow(event: event)
                    }
                    .buttonStyle(.plain)

                    if index < preview.count - 1 {
                        Divider()
                            .padding(.leading, 86)
                            .padding(.trailing, 20)
                    }
                }
            }
            .background(Color.rpSurface)
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .cardShadow()
        }
    }
}

// MARK: - Home Event Row

private struct HomeEventRow: View {
    let event: RPEvent

    var body: some View {
        HStack(spacing: 18) {
            // Matte icon tile
            ZStack {
                RoundedRectangle(cornerRadius: 15, style: .continuous)
                    .fill(event.colorTheme.matteColor)
                    .frame(width: 58, height: 58)
                Image(systemName: iconName)
                    .font(.system(size: 22, weight: .medium))
                    .foregroundColor(.white)
            }

            VStack(alignment: .leading, spacing: 6) {
                Text(event.name)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundColor(Color(.label))
                    .lineLimit(1)
                HStack(spacing: 5) {
                    Text(event.formattedDate)
                    Text("·")
                    Text(event.location)
                        .lineLimit(1)
                }
                .font(.system(size: 14))
                .foregroundColor(Color(.secondaryLabel))
            }

            Spacer()

            Image(systemName: "chevron.right")
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(Color(.quaternaryLabel))
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 20)
        .contentShape(Rectangle())
    }

    private var iconName: String {
        if event.tags.contains("Dance")    { return "music.note" }
        if event.tags.contains("Tech")     { return "laptopcomputer" }
        if event.tags.contains("Sports")   { return "trophy" }
        if event.tags.contains("Food")     { return "fork.knife" }
        if event.tags.contains("Arts")     { return "paintpalette" }
        if event.tags.contains("Cultural") { return "globe" }
        return "calendar"
    }
}

#Preview {
    HomeView().environmentObject(AppState())
}
