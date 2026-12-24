// ProfileView.swift – RidePool

import SwiftUI

struct ProfileView: View {
    @EnvironmentObject private var state: AppState
    @State private var isEditing = false

    var body: some View {
        let user = state.currentUser
        let past = state.pastTrips
        let posted = state.events.filter { $0.organizerUid == user.uid && $0.isUpcoming }
        NavigationStack {
            List {
                Section {
                    HStack(spacing: 16) {
                        PersonBadge(name: user.name, isYou: true, size: 74)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(user.name).font(.title2.weight(.bold))
                            Text(verbatim: user.email).font(.subheadline).foregroundStyle(Color.rpInk3)
                        }
                    }
                    .listRowBackground(Color.clear)
                    .listRowInsets(.init())
                }
                if user.isAwaitingApproval {
                    Section {
                        Text("You asked to post events as a \(user.requestedRole.displayName.lowercased()). Someone at your school still needs to approve it.")
                    }
                }
                Section {
                    LabeledContent("School", value: user.school)
                    LabeledContent("Year", value: user.year.isEmpty ? "Not set" : user.year)
                    LabeledContent("Role", value: user.role.displayName)
                    Button("Edit details") { isEditing = true }.foregroundStyle(Color.rpYou).fontWeight(.semibold)
                }
                Section {
                    LabeledContent("People you've driven") {
                        Text(past.filter { $0.request == nil }.reduce(0) { $0 + state.riders(of: $1.offer?.id ?? "").count }, format: .number)
                    }
                    LabeledContent("Rides you've taken") { Text(past.count { $0.request != nil }, format: .number) }
                }
                Section {
                    CarView(seats: Seat.row([], total: 4), driverIsYou: true, paint: CarPaint.index(for: user.uid))
                        .padding(18).background { BayFloor() }
                        .listRowInsets(.init())
                } footer: { Text("This is your car when you drive. Riders see it on the event page.") }
                if !posted.isEmpty {
                    Section("Events you posted") {
                        ForEach(posted) { event in NavigationLink(value: event) { EventLine(event: event, title: event.name, detail: event.when) } }
                    }
                }
                Section { Button("Sign out", role: .destructive) { AuthService.shared.signOut() }.foregroundStyle(Color.rpBad).fontWeight(.semibold) }
            }
            .scrollContentBackground(.hidden)
            .background(Color.rpGround)
            .navigationTitle("You")
            .navigationBarTitleDisplayMode(.inline)
            .navigationDestination(for: RPEvent.self) { EventDetailView(event: $0) }
            .sheet(isPresented: $isEditing) { EditProfileSheet(user: user) }
        }
    }
}

private struct EditProfileSheet: View {
    @EnvironmentObject private var state: AppState
    @Environment(\.dismiss) private var dismiss
    @State private var name: String
    @State private var school: String
    @State private var year: String

    init(user: RPUser) {
        _name = State(initialValue: user.name)
        _school = State(initialValue: user.school)
        _year = State(initialValue: user.year)
    }

    private var cleanName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var cleanSchool: String { school.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        NavigationStack {
            Form {
                Section("Name") { TextField("Name", text: $name).textContentType(.name) }
                Section("School") {
                    TextField("School", text: $school)
                    YearPicker(year: $year)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color.rpGround)
            .navigationTitle("Edit details")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel", systemImage: "xmark") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        state.updateProfile(name: String(cleanName.prefix(80)), school: String(cleanSchool.prefix(120)), year: year)
                        dismiss()
                    }
                    .disabled(cleanName.isEmpty || cleanSchool.isEmpty)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}

#Preview { ProfileView().environmentObject(AppState()) }
