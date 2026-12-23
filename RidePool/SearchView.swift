// SearchView.swift – RidePool
// Browse and filter all events on seamless background.

import SwiftUI

struct SearchView: View {
    @EnvironmentObject var state: AppState
    var initialQuery: String = ""

    @State private var searchText = ""
    @State private var selectedTag = "All"

    private let allTags = ["All", "Dance", "Social", "Cultural", "Food", "Tech", "Club", "Sports", "Arts", "Exhibition", "Academic"]

    private var filteredEvents: [RPEvent] {
        state.upcomingEvents.filter { event in
            let matchesQuery = searchText.isEmpty
                || event.name.localizedCaseInsensitiveContains(searchText)
                || event.description.localizedCaseInsensitiveContains(searchText)
                || event.location.localizedCaseInsensitiveContains(searchText)
                || event.tags.contains { $0.localizedCaseInsensitiveContains(searchText) }
            let matchesTag = selectedTag == "All" || event.tags.contains(selectedTag)
            return matchesQuery && matchesTag
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            searchBar
                .padding(.horizontal, 16)
                .padding(.top, 10)
                .padding(.bottom, 6)
                .background(Color.rpBackground)

            tagRow
                .background(Color.rpBackground)

            Divider().opacity(0.5)

            resultsList
        }
        .background(Color.rpBackground.ignoresSafeArea())
        .navigationTitle("Browse Events")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { searchText = initialQuery }
    }

    private var searchBar: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundColor(Color.rpPrimary.opacity(0.6))
                .font(.system(size: 14))
            TextField("Search events, tags, locations…", text: $searchText)
                .font(.system(size: 15))
                .foregroundColor(Color(.label))
            if !searchText.isEmpty {
                Button { searchText = "" } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(Color(.tertiaryLabel))
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(Color.rpSurface)
        .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
        .subtleShadow()
    }

    private var tagRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(allTags, id: \.self) { tag in
                    Button {
                        withAnimation(.spring(response: 0.25)) { selectedTag = tag }
                    } label: {
                        Text(tag)
                            .font(.system(size: 13, weight: selectedTag == tag ? .semibold : .regular))
                            .foregroundColor(selectedTag == tag ? .white : Color(.secondaryLabel))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 7)
                            .background(selectedTag == tag ? Color.rpPrimary : Color.rpSurface)
                            .clipShape(Capsule())
                            .shadow(color: selectedTag == tag
                                ? Color.rpPrimary.opacity(0.20) : Color.black.opacity(0.04),
                                    radius: 6, x: 0, y: 2)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
        }
    }

    private var resultsList: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 10) {
                Text("\(filteredEvents.count) event\(filteredEvents.count == 1 ? "" : "s")")
                    .font(.system(size: 12))
                    .foregroundColor(Color(.tertiaryLabel))
                    .padding(.horizontal, 20)
                    .padding(.top, 14)

                if filteredEvents.isEmpty {
                    EmptyStateView(
                        emoji: "🔍",
                        title: "No events found",
                        subtitle: "Try a different search or remove the filter"
                    )
                    .frame(maxWidth: .infinity)
                    .padding(.top, 30)
                } else {
                    VStack(spacing: 10) {
                        ForEach(filteredEvents) { event in
                            NavigationLink { EventDetailView(event: event) } label: {
                                EventListRow(event: event)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 20)
                }
                Spacer(minLength: 80)
            }
        }
        .background(Color.rpBackground)
    }
}

#Preview {
    NavigationStack { SearchView().environmentObject(AppState()) }
}
