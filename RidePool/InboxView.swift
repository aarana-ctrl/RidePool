// InboxView.swift – RidePool
// Who's waiting on you, then what's been decided.

import SwiftUI

struct InboxView: View {
    @EnvironmentObject private var state: AppState

    private struct News: Identifiable {
        let request: RideRequest
        let text: String
        var id: String { request.id }
    }

    private var news: [News] {
        let answers = state.sent.filter { $0.status != .pending }.map { request in
            let driver = state.offer(id: request.offerId)?.driverName.firstName ?? "The driver"
            return News(request: request, text: request.status == .accepted ? "\(driver) saved you a seat" : "\(driver) couldn't take you")
        }
        let mine = state.received.filter { $0.status != .pending }.map {
            News(request: $0, text: "You \($0.status == .accepted ? "said yes to" : "declined") \($0.fromUserName)")
        }
        return (answers + mine).filter { state.event(id: $0.request.eventId) != nil }
            .sorted { $0.request.timestamp > $1.request.timestamp }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 32) {
                    if state.asks.isEmpty && news.isEmpty {
                        EmptyStateView(title: "Nothing yet",
                                       message: "When someone asks for a seat in your car, or a driver answers you, it lands here.")
                    }
                    if !state.asks.isEmpty {
                        VStack(alignment: .leading, spacing: 0) {
                            SectionTitle("Waiting for your answer")
                            ForEach(state.asks) { AskRow(request: $0, showsEvent: true); Hairline() }
                        }
                    }
                    if !news.isEmpty {
                        VStack(alignment: .leading, spacing: 0) {
                            SectionTitle("Earlier")
                            ForEach(news.prefix(20)) { item in
                                if let event = state.event(id: item.request.eventId) {
                                    NavigationLink(value: event) { row(item, event) }.buttonStyle(.plain)
                                    Hairline()
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .animation(.snappy, value: state.asks.map(\.id))
            }
            .background(Color.rpGround)
            .navigationTitle("Inbox")
            .navigationDestination(for: RPEvent.self) { EventDetailView(event: $0) }
        }
    }

    private func row(_ item: News, _ event: RPEvent) -> some View {
        EventLine(event: event, title: item.text, detail: "\(event.name), \(item.request.timeAgo)")
    }
}

#Preview { InboxView().environmentObject(AppState()) }
