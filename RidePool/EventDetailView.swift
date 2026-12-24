// EventDetailView.swift – RidePool
// The event's photo, your ride if you have one, and the cars going.

import EventKit
import EventKitUI
import SwiftUI

struct EventDetailView: View {
    let event: RPEvent
    @EnvironmentObject private var state: AppState
    @State private var isOffering = false
    @State private var isCancelling = false
    @State private var isAddingToCalendar = false
    @State private var pick: String?            // the car chosen in the list
    @State private var asking: RideOffer?       // keeps the slider up while it finishes

    var body: some View {
        let plan = state.plan(for: event.id)
        let cars = state.cars(for: event.id).filter { $0.id != plan?.offer.id }
        let free = plan == nil && event.isUpcoming ? cars.filter { $0.seatsAvailable > 0 && state.request(for: $0.id) == nil } : []
        let chosen = asking ?? free.first { $0.id == pick } ?? free.first

        ScrollView {
            VStack(alignment: .leading, spacing: 34) {
                PhotoHeader(art: event.art, height: 400) {
                    VStack(alignment: .leading, spacing: 8) {
                        BigTitle(event.name)
                        Text("\(event.when)\n\(event.location)").foregroundStyle(Color.rpInk2)
                    }
                }
                VStack(alignment: .leading, spacing: 40) {
                    if let plan { yourRide(plan) }
                    if cars.isEmpty && plan == nil && event.isUpcoming { needsDriver }
                    if !cars.isEmpty { carList(cars, free: free, chosen: chosen, plan: plan) }
                    if !event.description.isEmpty || plan == nil { about(showsCalendar: plan == nil && event.isUpcoming) }
                }
                .padding(.horizontal, 18)
            }
            .padding(.bottom, 30)
        }
        .ignoresSafeArea(edges: .top)
        .solidStatusBar(after: 200)
        .background(Color.rpGround)
        .foregroundStyle(Color.rpInk)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .safeAreaInset(edge: .bottom, spacing: 0) { if let chosen { slider(chosen) } }
        .sheet(isPresented: $isOffering) { OfferSheet(event: event) }
        .sheet(isPresented: $isAddingToCalendar) { CalendarSheet(event: event).ignoresSafeArea() }
    }

    // MARK: - Asking

    private func slider(_ offer: RideOffer) -> some View {
        let name = offer.driverName.firstName
        return SlideToConfirm(label: "Slide to ask \(name)", done: "\(name) has your request", spoken: "Ask \(name) for a seat") {
            asking = offer
            let worked = await state.requestRide(offer: offer)
            if !worked { asking = nil }
            return worked
        } finished: {
            withAnimation(.snappy) { asking = nil }
        }
        .id(offer.id)
        .padding(.horizontal, 18)
        .padding(.top, 26)
        .padding(.bottom, 6)
        .background { LinearGradient(stops: [.init(color: .clear, location: 0), .init(color: .rpGround, location: 0.45)], startPoint: .top, endPoint: .bottom).ignoresSafeArea() }
        .transition(.move(edge: .bottom).combined(with: .opacity))
    }

    // MARK: - Your ride

    private func yourRide(_ plan: AppState.Plan) -> some View {
        let offer = plan.offer
        let riders = plan.isDriving ? state.riders(of: offer.id) : []
        let sorted = riders.filter { $0.status == .pending } + riders.filter { $0.status == .accepted }
        return VStack(alignment: .leading, spacing: 16) {
            MyRouteView(event: event, plan: plan, showsWholeNote: true)
            HStack(spacing: 10) {
                SeatDots(seats: state.seats(in: offer))
                Text(offer.seatsAvailable > 0 ? "\(offer.seatsAvailable.counted("seat")) open" : "Every seat is taken")
                    .foregroundStyle(Color.rpInk3).accessibilityHidden(true)
            }
            if !sorted.isEmpty {
                VStack(spacing: 0) { ForEach(sorted) { Hairline(); AskRow(request: $0) } }.padding(.top, 6)
            }
            if event.isUpcoming {
                Button("Add to calendar") { isAddingToCalendar = true }
                    .buttonStyle(.rp(plan.isSettled && !plan.isDriving ? .main : .line, wide: true)).padding(.top, 6)
                if plan.isDriving {
                    Button("I can't drive any more") { isCancelling = true }
                        .font(.subheadline).foregroundStyle(Color.rpInk3)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .confirmationDialog(riders.isEmpty ? "Take your car off the list?" : "This cancels on \(riders.count.counted("rider")).",
                                            isPresented: $isCancelling, titleVisibility: .visible) {
                            Button("Cancel my car", role: .destructive) { Task { _ = await state.removeMyOffer(for: event.id) } }
                            Button("Keep driving", role: .cancel) {}
                        }
                }
            }
        }
    }

    private var needsDriver: some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionTitle("Nobody is driving yet. Can you?")
            Button("Offer seats in your car") { isOffering = true }.buttonStyle(.rp(wide: true))
        }
    }

    // MARK: - Cars going

    private func carList(_ cars: [RideOffer], free: [RideOffer], chosen: RideOffer?, plan: AppState.Plan?) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                SectionTitle(plan != nil ? "Other cars" : event.isUpcoming ? "Cars going" : "Cars that went")
                Spacer()
                if plan == nil && event.isUpcoming { Button("Offer a ride") { isOffering = true }.buttonStyle(.rp(.line)) }
            }
            .padding(.bottom, 12)
            ForEach(cars) { offer in
                Hairline()
                if free.contains(where: { $0.id == offer.id }) {
                    Button { pick = offer.id } label: { CarRow(offer: offer, isChosen: offer.id == chosen?.id) }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(offer.id == chosen?.id ? .isSelected : [])
                } else {
                    CarRow(offer: offer, isChosen: free.isEmpty)
                }
            }
            if free.isEmpty && plan == nil && event.isUpcoming && asking == nil {
                Text("No seats left right now. If you have a car, you could offer one.").foregroundStyle(Color.rpInk2).padding(.top, 14)
            }
        }
        .sensoryFeedback(.selection, trigger: pick)
    }

    private func about(showsCalendar: Bool) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionTitle("About")
            Text(event.description.isEmpty ? "No details yet." : event.description).foregroundStyle(Color.rpInk2)
            if showsCalendar {
                Button("Add to calendar") { isAddingToCalendar = true }.buttonStyle(.rp(.line)).padding(.top, 10)
            }
        }
    }
}

private struct CarRow: View {
    let offer: RideOffer
    let isChosen: Bool
    @EnvironmentObject private var state: AppState

    var body: some View {
        HStack(spacing: 18) {
            VStack(alignment: .leading, spacing: 2) {
                Text(offer.driverName).font(.headline).foregroundStyle(isChosen ? Color.rpInk : .rpInk3)
                if !offer.notes.isEmpty { Text(offer.notes).font(.subheadline).foregroundStyle(Color.rpInk3) }
            }
            Spacer(minLength: 0)
            VStack(alignment: .trailing, spacing: 4) {
                SeatDots(seats: state.seats(in: offer)).compositingGroup().opacity(isChosen ? 1 : 0.55)
                Text(state.request(for: offer.id)?.status == .declined ? "Couldn't take you" : offer.seatsAvailable > 0 ? "\(offer.seatsAvailable) open" : "Full")
                    .font(.subheadline).foregroundStyle(Color.rpInk3)
            }
        }
        .multilineTextAlignment(.leading)
        .padding(.vertical, 15)
        .contentShape(.rect)
        .animation(.easeOut(duration: 0.2), value: isChosen)
    }
}

// MARK: - Offering seats

private struct OfferSheet: View {
    let event: RPEvent
    @EnvironmentObject private var state: AppState
    @Environment(\.dismiss) private var dismiss
    @State private var seats = 3
    @State private var note = ""
    @FocusState private var isWriting: Bool

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 26) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("How many people can you take?").font(.subheadline.weight(.semibold))
                        HStack(spacing: 8) {
                            ForEach(1...5, id: \.self) { n in
                                Button { seats = n } label: {
                                    Text("\(n)").font(.headline).frame(maxWidth: .infinity, minHeight: 52)
                                        .foregroundStyle(n == seats ? Color.rpGround : .rpInk)
                                        .background(n == seats ? Color.rpInk : .rpRaised, in: .rect(cornerRadius: 14))
                                }
                                .buttonStyle(.plain)
                                .accessibilityLabel(n.counted("seat"))
                                .accessibilityAddTraits(n == seats ? .isSelected : [])
                            }
                        }
                        .sensoryFeedback(.selection, trigger: seats)
                    }
                    LabeledField(label: "Where and when you're leaving", isFocused: isWriting) {
                        TextField("Leaving", text: $note, prompt: .hint("Student lot, 6:15")).focused($isWriting).submitLabel(.done)
                    }
                    RouteView(from: .init(title: "You", detail: note.isEmpty ? "Your pickup note" : note),
                              to: .init(title: event.location, detail: event.time), isSure: false)
                    WorkButton(title: "Offer \(seats.counted("seat"))", isWide: true) {
                        let worked = await state.registerAsDriver(eventId: event.id, seats: seats, notes: note.trimmingCharacters(in: .whitespacesAndNewlines))
                        if worked { dismiss() }
                        return worked
                    }
                }
                .padding(20)
            }
            .background(Color.rpGround)
            .foregroundStyle(Color.rpInk)
            .navigationTitle("Drive to \(event.name)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel", systemImage: "xmark") { dismiss() } } }
        }
        .toastOverlay(message: state.toastMessage)
    }
}

// MARK: - Calendar

/// Apple's own "New Event" sheet, filled in. It needs no calendar permission.
private struct CalendarSheet: UIViewControllerRepresentable {
    let event: RPEvent
    @Environment(\.dismiss) private var dismiss

    func makeUIViewController(context: Context) -> EKEventEditViewController {
        let store = EKEventStore(), entry = EKEvent(eventStore: store)
        entry.title = event.name
        entry.location = event.location
        entry.notes = event.description
        entry.startDate = event.date
        entry.endDate = event.date.addingTimeInterval(2 * 3600)
        let sheet = EKEventEditViewController()
        sheet.eventStore = store
        sheet.event = entry
        sheet.editViewDelegate = context.coordinator
        return sheet
    }

    func updateUIViewController(_ sheet: EKEventEditViewController, context: Context) {}
    func makeCoordinator() -> Coordinator { Coordinator { dismiss() } }

    final class Coordinator: NSObject, EKEventEditViewDelegate {
        let close: () -> Void
        init(close: @escaping () -> Void) { self.close = close }
        func eventEditViewController(_ controller: EKEventEditViewController, didCompleteWith action: EKEventEditViewAction) { close() }
    }
}

#Preview {
    NavigationStack { EventDetailView(event: RPEvent.sample[0]) }.environmentObject(AppState())
}
