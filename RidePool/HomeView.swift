// HomeView.swift – RidePool
// Where you're going next and how you get there, then everything coming up.

import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var state: AppState
    @State private var query = ""
    @State private var rides = RideFilter.all
    @State private var tag = ""
    @State private var isPosting = false
    @State private var position = ScrollPosition(edge: .top)
    @FocusState private var isSearching: Bool
    @Namespace private var zoom

    enum RideFilter: String, CaseIterable, Identifiable {
        case all = "Any ride", open = "Seats open", none = "Needs a driver"
        var id: Self { self }
    }

    /// The same event can be opened from the top photo or the list, and grows from there.
    private struct Stop: Hashable {
        let event: RPEvent
        let source: String
    }

    private var isLooking: Bool { isSearching || isFiltering }
    private var isFiltering: Bool { !query.isEmpty || rides != .all || !tag.isEmpty }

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
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 36) {
                    // While you look for something, the results get the whole page.
                    if isLooking { Color.clear.frame(height: 74) } else { nextUp.transition(.asymmetric(insertion: .opacity, removal: .identity)) }
                    VStack(alignment: .leading, spacing: 36) {
                        if !isLooking, let ask = state.asks.first { waiting(ask) }
                        search
                        if groups.isEmpty { nothing }
                        ForEach(groups, id: \.title) { group($0.title, $0.events) }
                    }
                    .padding(.horizontal, 18)
                }
                .padding(.bottom, 30)
            }
            .scrollPosition($position)
            .ignoresSafeArea(edges: .top)
            .solidStatusBar(after: isLooking ? 30 : 230)
            .scrollDismissesKeyboard(.interactively)
            .onChange(of: isLooking) { position.scrollTo(edge: .top) }
            .animation(.snappy(duration: 0.3), value: isLooking)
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
            .navigationDestination(for: Stop.self) { stop in
                EventDetailView(event: stop.event).navigationTransition(.zoom(sourceID: stop.source, in: zoom))
            }
        }
    }

    // MARK: - Next up

    @ViewBuilder private var nextUp: some View {
        let trip = state.nextTrip
        let upcoming = state.upcomingEvents.sorted { $0.date < $1.date }
        if let event = trip?.event ?? upcoming.first(where: { state.openSeats(for: $0.id) > 0 }) ?? upcoming.first {
            let open = state.openSeats(for: event.id)
            NavigationLink(value: Stop(event: event, source: "next")) {
                PhotoHeader(art: event.art, height: 520) {
                    VStack(alignment: .leading, spacing: 8) {
                        BigTitle(event.name)
                        Text(event.when).foregroundStyle(Color.rpInk2)
                        if let trip {
                            MyRouteView(event: event, plan: trip.plan).padding(.top, 10)
                        } else {
                            Text(open > 0 ? "\(open.counted("seat")) open" : "Nobody is driving yet").fontWeight(.semibold)
                            Text(open > 0 ? "See who's driving" : "Offer the first ride")
                                .font(.body.weight(.semibold)).foregroundStyle(Color.rpGround)
                                .padding(.horizontal, 22).frame(minHeight: 48)
                                .background(Color.rpInk, in: .capsule)
                                .padding(.top, 10)
                        }
                    }
                }
                .foregroundStyle(Color.rpInk)
                .multilineTextAlignment(.leading)
                .contentShape(.rect)
                .matchedTransitionSource(id: "next", in: zoom)
            }
            .buttonStyle(.plain)
        } else {
            Color.clear.frame(height: 80)
        }
    }

    // MARK: - Someone's waiting

    private func waiting(_ ask: RideRequest) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionTitle(state.asks.count > 1 ? "\(state.asks.count) people want a seat" : "Asking you for a seat")
            AskRow(request: ask, showsEvent: true)
        }
    }

    // MARK: - Events

    private var search: some View {
        HStack(spacing: 10) {
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass").foregroundStyle(Color.rpInk3).accessibilityHidden(true)
                TextField("Search events", text: $query, prompt: .hint("Search events or places"))
                    .focused($isSearching)
                    .submitLabel(.search)
                    .autocorrectionDisabled()
                if !query.isEmpty {
                    Button("Clear", systemImage: "xmark.circle.fill") { query = "" }
                        .labelStyle(.iconOnly).foregroundStyle(Color.rpInk3).frame(width: 30, height: 44)
                }
            }
            .padding(.horizontal, 16)
            .frame(minHeight: 50)
            .background(Color.rpSurface, in: .capsule)
            .overlay { Capsule().strokeBorder(isSearching ? Color.rpInk : .rpBorder, lineWidth: isSearching ? 2 : 1) }
            Menu {
                Picker("Rides", selection: $rides) { ForEach(RideFilter.allCases) { Text($0.rawValue).tag($0) } }
                Picker("Kind of event", selection: $tag) {
                    Text("Any kind").tag("")
                    ForEach(RPEvent.allTags, id: \.self) { Text($0).tag($0) }
                }
                .pickerStyle(.menu)
            } label: {
                let isOn = rides != .all || !tag.isEmpty
                Image(systemName: "line.3.horizontal.decrease")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(isOn ? Color.rpGround : .rpInk)
                    .frame(width: 50, height: 50)
                    .background(isOn ? Color.rpInk : .rpSurface, in: .circle)
                    .overlay { Circle().strokeBorder(isOn ? .clear : Color.rpBorder) }
            }
            .accessibilityLabel("Filters")
        }
    }

    private func group(_ title: String, _ events: [RPEvent]) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionTitle(title).padding(.bottom, 4)
            ForEach(events) { event in
                NavigationLink(value: Stop(event: event, source: event.id)) {
                    EventRow(event: event, detail: "\(event.day) at \(event.time)", status: state.rideStatus(for: event))
                        .matchedTransitionSource(id: event.id, in: zoom)
                }
                .buttonStyle(.plain)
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
}

#Preview { HomeView().environmentObject(AppState()) }
