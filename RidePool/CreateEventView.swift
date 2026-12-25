// CreateEventView.swift – RidePool
// Posting an event, with its photo and title taking shape above the form.

import SwiftUI

struct CreateEventView: View {
    @EnvironmentObject private var state: AppState
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var place = ""
    @State private var about = ""
    @State private var date = Calendar.current.date(bySettingHour: 18, minute: 0, second: 0, of: Date().addingTimeInterval(7 * 86400)) ?? Date()
    @State private var tags: Set<String> = []
    @State private var isPosting = false
    @FocusState private var field: Field?
    private enum Field { case name, place }

    private var cleanName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var cleanPlace: String { place.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var isReady: Bool { !cleanName.isEmpty && !cleanPlace.isEmpty }
    private var art: String { EventArt.asset(name: cleanName, tags: orderedTags) }
    private var orderedTags: [String] { RPEvent.allTags.filter(tags.contains) }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    PhotoHeader(art: art, height: 270, topRoom: 20) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(cleanName.isEmpty ? "Your event" : cleanName).font(.title.weight(.bold)).tracking(-0.8)
                            Text("\(RPEvent.when(date))\n\(cleanPlace.isEmpty ? "Place" : cleanPlace)").foregroundStyle(Color.rpInk2)
                        }
                        .padding(.bottom, 10)
                    }
                    .clipShape(.rect(cornerRadius: 22))
                    .animation(.easeOut(duration: 0.3), value: art)
                    .listRowInsets(.init())
                    .listRowBackground(Color.clear)
                }
                Section {
                    TextField("Name", text: $name, prompt: .hint("Name")).autocorrectionDisabled().focused($field, equals: .name).submitLabel(.next).onSubmit { field = .place }
                    TextField("Place", text: $place, prompt: .hint("Place")).autocorrectionDisabled().focused($field, equals: .place).submitLabel(.done)
                    DatePicker("Starts", selection: $date, in: Date()...)
                }
                Section("What should people know?") {
                    TextField("Details", text: $about, prompt: .hint("Details"), axis: .vertical).lineLimit(3...8)
                }
                Section {
                    Menu {
                        ForEach(RPEvent.allTags, id: \.self) { tag in
                            Toggle(tag, isOn: Binding { tags.contains(tag) } set: { if $0 { tags.insert(tag) } else { tags.remove(tag) } })
                        }
                    } label: {
                        LabeledContent("Kind of event") { Text(tags.isEmpty ? "Choose" : orderedTags.formatted()).foregroundStyle(Color.rpInk3) }
                            .foregroundStyle(Color.rpInk).multilineTextAlignment(.leading)
                    }
                    .menuActionDismissBehavior(.disabled)
                }
            }
            .environment(\.defaultMinListRowHeight, 56)
            .listSectionSpacing(28)
            .scrollContentBackground(.hidden)
            .foregroundStyle(Color.rpInk)
            .background(Color.rpGround)
            .navigationTitle("Post an event")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel", systemImage: "xmark") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    if isPosting { ProgressView() } else { Button("Post") { Task { await post() } }.disabled(!isReady).foregroundStyle(isReady ? Color.rpInk : .rpBorder) }
                }
            }
        }
        .interactiveDismissDisabled(!cleanName.isEmpty)
        .toastOverlay(message: state.toastMessage)
    }

    private func post() async {
        isPosting = true
        defer { isPosting = false }
        let worked = await state.addEvent(RPEvent(
            name: String(cleanName.prefix(120)), date: date,
            description: String(about.trimmingCharacters(in: .whitespacesAndNewlines).prefix(2000)),
            location: String(cleanPlace.prefix(160)), organizerUid: state.currentUser.uid,
            tags: orderedTags, colorTheme: .cool, isFeatured: false))
        if worked { dismiss() }
    }
}

#Preview { CreateEventView().environmentObject(AppState()) }
