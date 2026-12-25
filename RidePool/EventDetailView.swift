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
        // Only cars you could still get into. Once you have a ride, none.
        let free = plan == nil && event.isUpcoming || asking != nil
            ? state.cars(for: event.id).filter { $0.seatsAvailable > 0 && state.request(for: $0.id) == nil || $0.id == asking?.id } : []
        let chosen = asking ?? free.first { $0.id == pick } ?? free.first

        ScrollView {
            VStack(alignment: .leading, spacing: 48) {
                PhotoHeader(art: event.art, height: 460) {
                    VStack(alignment: .leading, spacing: 12) {
                        BigTitle(event.name)
                        Text(plan == nil ? "\(event.when)\n\(event.location)" : event.when).foregroundStyle(Color.rpInk2).lineSpacing(5)
                    }
                }
                VStack(alignment: .leading, spacing: 60) {
                    if let plan, asking == nil { yourRide(plan) }
                    if !free.isEmpty { carList(free, chosen: chosen) } else if plan == nil && event.isUpcoming { noSeats }
                    if !event.description.isEmpty { about }
                    if !free.isEmpty && asking == nil {
                        Button("Offer a ride instead") { isOffering = true }.buttonStyle(.rp(.quiet))
                    }
                }
                .padding(.horizontal, .gutter)
            }
            .padding(.bottom, 48)
        }
        .ignoresSafeArea(edges: .top)
        .solidStatusBar(after: 260)
        .background(Color.rpGround)
        .foregroundStyle(Color.rpInk)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .toolbar {
            if event.isUpcoming {
                ToolbarItem { Button("Add to calendar", systemImage: "calendar.badge.plus") { isAddingToCalendar = true } }
            }
        }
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
        .padding(.horizontal, .gutter)
        .padding(.top, 40)
        .padding(.bottom, 10)
        .background { LinearGradient(stops: [.init(color: .clear, location: 0), .init(color: .rpGround, location: 0.45)], startPoint: .top, endPoint: .bottom).ignoresSafeArea() }
        .transition(.move(edge: .bottom).combined(with: .opacity))
    }

    // MARK: - Your ride

    private func yourRide(_ plan: AppState.Plan) -> some View {
        let offer = plan.offer
        let riders = plan.isDriving ? state.riders(of: offer.id) : []
        let sorted = riders.filter { $0.status == .pending } + riders.filter { $0.status == .accepted }
        return VStack(alignment: .leading, spacing: 40) {
            MyRouteView(event: event, plan: plan, showsNote: true)
            if plan.isDriving {
                HStack(spacing: 14) {
                    SeatDots(seats: state.seats(in: offer))
                    Text(offer.seatsAvailable > 0 ? "\(offer.seatsAvailable.counted("seat")) open" : "Every seat is taken")
                        .foregroundStyle(Color.rpInk3).accessibilityHidden(true)
                }
                ForEach(sorted) { AskRow(request: $0) }
                if event.isUpcoming {
                    Button("I can't drive any more") { isCancelling = true }
                        .buttonStyle(.rp(.quiet))
                        .confirmationDialog(riders.isEmpty ? "Take your car off the list?" : "This cancels on \(riders.count.counted("rider")).",
                                            isPresented: $isCancelling, titleVisibility: .visible) {
                            Button("Cancel my car", role: .destructive) { Task { _ = await state.removeMyOffer(for: event.id) } }
                            Button("Keep driving", role: .cancel) {}
                        }
                }
            }
        }
    }

    // MARK: - Cars going

    private func carList(_ cars: [RideOffer], chosen: RideOffer?) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionTitle("Who's driving")
            VStack(spacing: 0) {
                ForEach(cars) { offer in
                    Button { pick = offer.id } label: { CarRow(offer: offer, isChosen: offer.id == chosen?.id) }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(offer.id == chosen?.id ? .isSelected : [])
                }
            }
        }
        .sensoryFeedback(.selection, trigger: pick)
    }

    /// No car, or none with room.
    private var noSeats: some View {
        let cars = state.cars(for: event.id)
        let declined = cars.first { state.request(for: $0.id)?.status == .declined }
        return VStack(alignment: .leading, spacing: 28) {
            SectionTitle(cars.isEmpty ? "Nobody is driving yet" : declined.map { "\($0.driverName.firstName) couldn't take you" } ?? "Every car is full")
            Button("Offer a ride") { isOffering = true }.buttonStyle(.rp(wide: true))
        }
    }

    private var about: some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionTitle("About")
            Text(event.description).foregroundStyle(Color.rpInk2).lineSpacing(5)
        }
    }
}

private struct CarRow: View {
    let offer: RideOffer
    let isChosen: Bool

    var body: some View {
        HStack(spacing: 24) {
            VStack(alignment: .leading, spacing: 6) {
                Text(offer.driverName).font(.headline).foregroundStyle(isChosen ? Color.rpInk : .rpInk3)
                if !offer.notes.isEmpty { Text(offer.notes).font(.subheadline).foregroundStyle(Color.rpInk3).lineLimit(2) }
            }
            Spacer(minLength: 0)
            Text("\(offer.seatsAvailable) open").foregroundStyle(isChosen ? Color.rpInk : .rpInk3)
        }
        .multilineTextAlignment(.leading)
        .padding(.vertical, 18)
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
                VStack(alignment: .leading, spacing: 40) {
                    VStack(alignment: .leading, spacing: 14) {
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
                    WorkButton(title: "Offer \(seats.counted("seat"))", isWide: true) {
                        let worked = await state.registerAsDriver(eventId: event.id, seats: seats, notes: note.trimmingCharacters(in: .whitespacesAndNewlines))
                        if worked { dismiss() }
                        return worked
                    }
                }
                .padding(.horizontal, .gutter)
                .padding(.vertical, 28)
            }
            .background(Color.rpGround)
            .foregroundStyle(Color.rpInk)
            .navigationTitle("Drive to \(event.name)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel", systemImage: "xmark") { dismiss() } } }
        }
        .presentationDetents([.medium, .large])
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
