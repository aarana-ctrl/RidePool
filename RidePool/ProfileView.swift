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
                    VStack(alignment: .leading, spacing: 4) {
                        BigTitle(user.name)
                        Text(verbatim: user.email).foregroundStyle(Color.rpInk3)
                    }
                    .listRowBackground(Color.clear)
                    .listRowInsets(.init(top: 12, leading: 16, bottom: 12, trailing: 16))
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
                    Button("Edit details") { isEditing = true }.foregroundStyle(Color.rpInk).fontWeight(.semibold)
                }
                Section {
                    LabeledContent("People you've driven") {
                        Text(past.filter { $0.request == nil }.reduce(0) { $0 + state.riders(of: $1.offer?.id ?? "").count }, format: .number)
                    }
                    LabeledContent("Rides you've taken") { Text(past.count { $0.request != nil }, format: .number) }
                }
                if !posted.isEmpty {
                    Section("Events you posted") {
                        ForEach(posted) { event in NavigationLink(value: event) { EventRow(event: event, detail: event.when) } }
                    }
                }
                Section { Button("Sign out") { AuthService.shared.signOut() }.foregroundStyle(Color.rpInk).fontWeight(.semibold) }
            }
            .scrollContentBackground(.hidden)
            .background(Color.rpGround)
            .navigationTitle("You")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(removing: .title)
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
    @State private var isSaving = false

    init(user: RPUser) {
        _name = State(initialValue: user.name)
        _school = State(initialValue: user.school)
        _year = State(initialValue: user.year)
    }

    private func save() async {
        isSaving = true
        defer { isSaving = false }
        if await state.updateProfile(name: String(cleanName.prefix(80)), school: String(cleanSchool.prefix(120)), year: year) { dismiss() }
    }

    private var cleanName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var cleanSchool: String { school.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        NavigationStack {
            Form {
                Section("Name") { TextField("Name", text: $name, prompt: .hint("Name")).textContentType(.name) }
                Section("School") {
                    TextField("School", text: $school, prompt: .hint("School"))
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
                    if isSaving { ProgressView() } else {
                        Button("Save") { Task { await save() } }.disabled(cleanName.isEmpty || cleanSchool.isEmpty)
                    }
                }
            }
        }
        .presentationDetents([.medium, .large])
        .toastOverlay(message: state.toastMessage)
    }
}

#Preview { ProfileView().environmentObject(AppState()) }
