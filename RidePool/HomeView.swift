// HomeView.swift – RidePool
// Where you're going next, and the next few things coming up. Everything else
// is one tap away in AllEventsView.

import SwiftUI

/// The same event can be opened from the top photo or a list, and grows from there.
private struct Stop: Hashable {
    let event: RPEvent
    let source: String
}

struct HomeView: View {
    @EnvironmentObject private var state: AppState
    @State private var isPosting = false
    @Namespace private var zoom
    private enum Page { case allEvents }

    var body: some View {
        let trip = state.nextTrip
        let upcoming = state.upcomingEvents.sorted { $0.date < $1.date }
        let top = trip?.event ?? upcoming.first { state.openSeats(for: $0.id) > 0 } ?? upcoming.first
        let rest = upcoming.filter { $0.id != top?.id }

        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 64) {
                    if let top { hero(top, plan: trip?.plan) } else { nothing }
                    if !rest.isEmpty {
                        VStack(alignment: .leading, spacing: 20) {
                            SectionTitle("Coming up")
                            VStack(spacing: 0) { ForEach(rest.prefix(4)) { EventLink(event: $0, zoom: zoom) } }
                            NavigationLink("See all events", value: Page.allEvents).buttonStyle(.rp(.line, wide: true))
                        }
                        .padding(.horizontal, .gutter)
                    }
                }
                .padding(.bottom, 48)
            }
            .ignoresSafeArea(edges: .top)
            .solidStatusBar(after: 260)
            .background(Color.rpGround)
            .navigationTitle("Events")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(removing: .title)
            .toolbar {
                if state.currentUser.role.canPostEvents {
                    ToolbarItem { Button("Post an event", systemImage: "plus") { isPosting = true } }
                }
            }
            .sheet(isPresented: $isPosting) { CreateEventView() }
            .navigationDestination(for: Page.self) { _ in AllEventsView(zoom: zoom) }
            .navigationDestination(for: Stop.self) { stop in
                EventDetailView(event: stop.event).navigationTransition(.zoom(sourceID: stop.source, in: zoom))
            }
        }
    }

    private func hero(_ event: RPEvent, plan: AppState.Plan?) -> some View {
        NavigationLink(value: Stop(event: event, source: "next")) {
            PhotoHeader(art: event.art, height: 560) {
                VStack(alignment: .leading, spacing: 12) {
                    BigTitle(event.name)
                    Text(event.when).foregroundStyle(Color.rpInk2)
                    if let plan {
                        MyRouteView(event: event, plan: plan).padding(.top, 28)
                    } else {
                        Text(state.openSeats(for: event.id) > 0 ? "See who's driving" : "Offer the first ride")
                            .font(.body.weight(.semibold)).foregroundStyle(Color.rpGround)
                            .padding(.horizontal, 26).frame(minHeight: 52)
                            .background(Color.rpInk, in: .capsule)
                            .padding(.top, 20)
                    }
                }
            }
            .foregroundStyle(Color.rpInk)
            .multilineTextAlignment(.leading)
            .contentShape(.rect)
            .matchedTransitionSource(id: "next", in: zoom)
        }
        .buttonStyle(.plain)
    }

    private var nothing: some View {
        EmptyStateView(title: "Nothing on the calendar yet",
                       message: state.currentUser.role.canPostEvents ? "Post the first one with the plus button above."
                           : "When a club or the school posts an event, it shows up here.")
            .padding(.horizontal, .gutter)
            .padding(.top, 130)
    }
}

private struct EventLink: View {
    let event: RPEvent
    let zoom: Namespace.ID
    @EnvironmentObject private var state: AppState

    var body: some View {
        NavigationLink(value: Stop(event: event, source: event.id)) {
            EventRow(event: event, status: state.myStatus(for: event)).matchedTransitionSource(id: event.id, in: zoom)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - All events

private struct AllEventsView: View {
    let zoom: Namespace.ID
    @EnvironmentObject private var state: AppState
    @State private var query = ""
    @State private var rides = RideFilter.all
    @State private var tag = ""

    enum RideFilter: String, CaseIterable, Identifiable {
        case all = "Any ride", open = "Seats open", none = "Needs a driver"
        var id: Self { self }
    }

    private var groups: [(title: String, events: [RPEvent])] {
        let today = Calendar.current.startOfDay(for: .now)
        let shown = state.upcomingEvents.filter { event in
            (query.isEmpty || "\(event.name) \(event.location)".localizedCaseInsensitiveContains(query))
                && (tag.isEmpty || event.tags.contains(tag))
                && (rides == .all || (rides == .open ? state.openSeats(for: event.id) > 0
                                      : state.cars(for: event.id).isEmpty && state.myOffer(for: event.id) == nil))
        }
        let sorted = Dictionary(grouping: shown.sorted { $0.date < $1.date }) { event -> Int in
            let days = Calendar.current.dateComponents([.day], from: today, to: event.date).day ?? 0
            return days < 7 ? 0 : days < 30 ? 1 : 2
        }
        return ["This week", "This month", "Later"].enumerated().compactMap { i, title in sorted[i].map { (title, $0) } }
    }

    var body: some View {
        let isFiltered = rides != .all || !tag.isEmpty
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 56) {
                if groups.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        EmptyStateView(title: "No events match", message: "Try a shorter search, or look at everything.")
                        Button("Show all events") { query = ""; rides = .all; tag = "" }.buttonStyle(.rp(.line))
                    }
                }
                ForEach(groups, id: \.title) { group in
                    VStack(alignment: .leading, spacing: 20) {
                        SectionTitle(group.title)
                        VStack(spacing: 0) { ForEach(group.events) { EventLink(event: $0, zoom: zoom) } }
                    }
                }
            }
            .padding(.horizontal, .gutter)
            .padding(.top, 24)
            .padding(.bottom, 48)
        }
        .scrollDismissesKeyboard(.immediately)
        .background(Color.rpGround)
        .foregroundStyle(Color.rpInk)
        .navigationTitle("All events")
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Event or place")
        .autocorrectionDisabled()
        .toolbar {
            ToolbarItem {
                Menu("Filter", systemImage: isFiltered ? "line.3.horizontal.decrease.circle.fill" : "line.3.horizontal.decrease") {
                    Picker("Rides", selection: $rides) { ForEach(RideFilter.allCases) { Text($0.rawValue).tag($0) } }
                    Picker("Kind of event", selection: $tag) {
                        Text("Any kind").tag("")
                        ForEach(RPEvent.allTags, id: \.self) { Text($0).tag($0) }
                    }
                    .pickerStyle(.menu)
                }
            }
        }
    }
}

#Preview { HomeView().environmentObject(AppState()) }
