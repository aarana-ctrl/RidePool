// HomeView.swift – RidePool
// Upcoming events, with how you're getting to each one.

import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var state: AppState
    @State private var query = ""
    @State private var rides = RideFilter.all
    @State private var tag = ""
    @State private var isPosting = false
    @Namespace private var zoom

    enum RideFilter: String, CaseIterable, Identifiable {
        case all = "All", open = "Seats open", none = "Needs a driver"
        var id: Self { self }
    }

    private var isFiltering: Bool { !query.isEmpty || rides != .all || !tag.isEmpty }

    private var shown: [RPEvent] {
        state.upcomingEvents.filter { event in
            (query.isEmpty || "\(event.name) \(event.location)".localizedCaseInsensitiveContains(query))
                && (tag.isEmpty || event.tags.contains(tag))
                && (rides == .all || (rides == .open ? state.openSeats(for: event.id) > 0
                                      : state.cars(for: event.id).isEmpty && state.myOffer(for: event.id) == nil))
        }
    }

    private var groups: [(title: String, events: [RPEvent])] {
        let today = Calendar.current.startOfDay(for: .now)
        let sorted = Dictionary(grouping: shown.sorted { $0.date < $1.date }) { event -> Int in
            let days = Calendar.current.dateComponents([.day], from: today, to: event.date).day ?? 0
            return days < 7 ? 0 : days < 30 ? 1 : 2
        }
        return ["Next 7 days", "Next 30 days", "Later"].enumerated().compactMap { i, title in sorted[i].map { (title, $0) } }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 30) {
                    if !isFiltering {
                        if let next = state.nextTrip { nextTrip(next.event, next.plan) }
                        if let ask = state.asks.first { waiting(ask) }
                    }
                    Picker("Rides", selection: $rides) {
                        ForEach(RideFilter.allCases) { Text($0.rawValue).tag($0) }
                    }
                    .pickerStyle(.segmented)

                    if groups.isEmpty { nothing }
                    ForEach(groups, id: \.title) { group($0.title, $0.events) }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 30)
            }
            .background(Color.rpGround)
            .navigationTitle("Events")
            .searchable(text: $query, prompt: "Name or place")
            .toolbar {
                ToolbarItem { tagMenu }
                if state.currentUser.role.canPostEvents {
                    ToolbarItem { Button("Post an event", systemImage: "plus") { isPosting = true } }
                }
            }
            .sheet(isPresented: $isPosting) { CreateEventView() }
            .navigationDestination(for: RPEvent.self) { event in
                EventDetailView(event: event).navigationTransition(.zoom(sourceID: event.id, in: zoom))
            }
        }
    }

    // MARK: - Your next ride

    private func nextTrip(_ event: RPEvent, _ plan: AppState.Plan) -> some View {
        NavigationLink(value: event) {
            VStack(spacing: 0) {
                PosterView(name: event.name, when: event.when, place: event.location, art: event.art, height: 260, font: .system(size: 32, weight: .bold))
                VStack(alignment: .leading, spacing: 6) {
                    CarView(offer: plan.offer, state: state).padding(.top, 8)
                    footnote(plan).foregroundStyle(Color.rpInk2)
                }
                .padding(20)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background { BayFloor() }
            }
            .multilineTextAlignment(.leading)
            .clipShape(.rect(cornerRadius: 24))
        }
        .buttonStyle(.plain)
    }

    private func footnote(_ plan: AppState.Plan) -> Text {
        if case .driving(let offer) = plan {
            let names = state.riders(of: offer.id).filter { $0.status == .accepted }.map(\.fromUserName.firstName)
            return Text("You're driving\n").bold().foregroundStyle(Color.rpInk) + Text(names.isEmpty ? "Nobody is confirmed yet" : "With \(names.formatted())")
        }
        return Text("\(plan.offer.driverName.firstName) is driving you\n").bold().foregroundStyle(Color.rpInk) + Text(plan.offer.notes)
    }

    // MARK: - Someone's waiting

    private func waiting(_ ask: RideRequest) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionTitle(state.asks.count > 1 ? "\(state.asks.count) people want a seat" : "Asking you for a seat")
            AskRow(request: ask, showsEvent: true)
        }
    }

    // MARK: - Events

    private func group(_ title: String, _ events: [RPEvent]) -> some View {
        VStack(alignment: .leading, spacing: 26) {
            SectionTitle(title).padding(.bottom, -10)
            ForEach(events) { event in
                NavigationLink(value: event) { EventCard(event: event) }
                    .buttonStyle(.plain)
                    .matchedTransitionSource(id: event.id, in: zoom)
            }
        }
    }

    @ViewBuilder private var nothing: some View {
        if isFiltering {
            VStack(alignment: .leading) {
                EmptyStateView(title: "No events match", message: "Try a shorter search, or look at everything.")
                Button("Show all events") { query = ""; rides = .all; tag = "" }.buttonStyle(.rp(.line))
            }
        } else {
            EmptyStateView(title: "Nothing on the calendar yet",
                           message: state.currentUser.role.canPostEvents ? "Post the first one with the plus button above."
                               : "When a club or the school posts an event, it shows up here.")
        }
    }

    private var tagMenu: some View {
        Menu {
            Picker("Kind of event", selection: $tag) {
                Text("Any kind").tag("")
                ForEach(RPEvent.allTags, id: \.self) { Text($0).tag($0) }
            }
        } label: {
            Label("Kind of event", systemImage: tag.isEmpty ? "line.3.horizontal.decrease" : "line.3.horizontal.decrease.circle.fill")
        }
    }
}

#Preview { HomeView().environmentObject(AppState()) }
