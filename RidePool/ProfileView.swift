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
            ScrollView {
                VStack(alignment: .leading, spacing: 56) {
                    VStack(alignment: .leading, spacing: 12) {
                        BigTitle(user.name)
                        Text(user.year.isEmpty ? user.school : "\(user.year) at \(user.school)").foregroundStyle(Color.rpInk2)
                    }
                    if user.isAwaitingApproval {
                        Text("Your school still needs to approve you to post events.").foregroundStyle(Color.rpInk2)
                    }
                    VStack(spacing: 28) {
                        LabeledContent("People you've driven") {
                            Text(past.filter { $0.request == nil }.reduce(0) { $0 + state.driven(in: $1.offer) }, format: .number)
                        }
                        LabeledContent("Rides you've taken") { Text(past.count { $0.request != nil }, format: .number) }
                    }
                    if !posted.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            SectionTitle("Events you posted")
                            ForEach(posted) { event in
                                NavigationLink(value: event) { LineRow(title: event.name, detail: event.when) }.buttonStyle(.plain)
                            }
                        }
                    }
                    VStack(alignment: .leading, spacing: 12) {
                        Button("Edit details") { isEditing = true }.buttonStyle(.rp(.line, wide: true))
                        Button("Sign out") { AuthService.shared.signOut() }.buttonStyle(.rp(.quiet, wide: true))
                        Text(verbatim: user.email).font(.footnote).foregroundStyle(Color.rpInk3).frame(maxWidth: .infinity)
                    }
                }
                .padding(.horizontal, .gutter)
                .padding(.top, 48)
                .padding(.bottom, 48)
            }
            .tabPage()
            .navigationTitle("You")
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
