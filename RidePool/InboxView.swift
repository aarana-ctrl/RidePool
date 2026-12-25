// InboxView.swift – RidePool
// Who's waiting on you, then the answers you got.

import SwiftUI

struct InboxView: View {
    @EnvironmentObject private var state: AppState
    @State private var showsAll = false

    private struct Answer: Identifiable {
        let request: RideRequest
        let event: RPEvent
        let text: String
        var id: String { request.id }
    }

    private var answers: [Answer] {
        state.sent.filter { $0.status != .pending }.sorted { $0.timestamp > $1.timestamp }.compactMap { request in
            guard let event = state.event(id: request.eventId) else { return nil }
            let driver = state.offer(id: request.offerId)?.driverName.firstName ?? "The driver"
            return Answer(request: request, event: event, text: request.status == .accepted ? "\(driver) saved you a seat" : "\(driver) couldn't take you")
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 48) {
                    BigTitle("Inbox")
                    if state.asks.isEmpty && answers.isEmpty {
                        EmptyStateView(title: "Nothing yet", message: "Requests for your car, and answers from drivers, land here.")
                    }
                    if !state.asks.isEmpty {
                        VStack(alignment: .leading, spacing: 40) { ForEach(state.asks) { AskRow(request: $0, showsEvent: true) } }
                    }
                    if !answers.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            if !state.asks.isEmpty { SectionTitle("Earlier") }
                            ForEach(answers.prefix(showsAll ? 30 : 4)) { answer in
                                NavigationLink(value: answer.event) { LineRow(title: answer.text, detail: answer.event.name) }.buttonStyle(.plain)
                            }
                            if answers.count > 4 && !showsAll {
                                Button("Show older") { withAnimation(.snappy) { showsAll = true } }.buttonStyle(.rp(.quiet))
                            }
                        }
                    }
                }
                .padding(.horizontal, .gutter)
                .padding(.top, 48)
                .padding(.bottom, 48)
                .animation(.snappy, value: state.asks.map(\.id))
            }
            .tabPage()
            .navigationTitle("Inbox")
            .navigationDestination(for: RPEvent.self) { EventDetailView(event: $0) }
        }
    }
}

#Preview { InboxView().environmentObject(AppState()) }
