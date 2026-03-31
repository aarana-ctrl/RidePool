// CreateEventView.swift – RidePool
// Clean event creation form — white card islands.

import SwiftUI

struct CreateEventView: View {
    @EnvironmentObject var state: AppState

    @State private var name        = ""
    @State private var date        = Date().addingTimeInterval(86400 * 7)
    @State private var time        = Calendar.current.date(bySettingHour: 18, minute: 0, second: 0, of: Date()) ?? Date()
    @State private var location    = ""
    @State private var description = ""
    @State private var selectedTags: Set<String> = []
    @State private var selectedTheme: EventColorTheme = .hero
    @State private var submitted   = false

    private let allTags = ["Dance", "Social", "Cultural", "Food", "Tech", "Club", "Sports", "Arts", "Exhibition", "Academic"]

    private var isValid: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty &&
        !location.trimmingCharacters(in: .whitespaces).isEmpty
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color.rpBackground.ignoresSafeArea()
                if !state.currentUser.role.canPostEvents {
                    restrictedView
                } else if submitted {
                    successOverlay
                } else {
                    form
                }
            }
            .navigationTitle("New Event")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    // MARK: - Restricted view (students)

    private var restrictedView: some View {
        VStack(spacing: 24) {
            Spacer()

            ZStack {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(Color.rpPrimaryTint)
                    .frame(width: 80, height: 80)
                Image(systemName: "lock.fill")
                    .font(.system(size: 32))
                    .foregroundColor(.rpPrimary)
            }

            VStack(spacing: 10) {
                Text("Posting Not Available")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundColor(Color(.label))
                Text("Only staff members and student reps\ncan post events on RidePool.")
                    .font(.system(size: 15))
                    .foregroundColor(Color(.secondaryLabel))
                    .multilineTextAlignment(.center)
            }

            VStack(spacing: 8) {
                Text("You are signed in as")
                    .font(.system(size: 13))
                    .foregroundColor(Color(.tertiaryLabel))
                HStack(spacing: 8) {
                    Image(systemName: state.currentUser.role.icon)
                        .font(.system(size: 14))
                    Text(state.currentUser.role.displayName)
                        .font(.system(size: 14, weight: .semibold))
                }
                .foregroundColor(.rpPrimary)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(Color.rpPrimaryTint)
                .clipShape(Capsule())
            }

            Spacer()
        }
        .padding(.horizontal, 32)
    }

    // MARK: - Form

    private var form: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 14) {
                // Basic info
                VStack(spacing: 0) {
                    fieldRow(icon: "sparkles", placeholder: "Event name", text: $name)
                    Divider().padding(.leading, 50)
                    fieldRow(icon: "mappin.and.ellipse", placeholder: "Location", text: $location)
                }
                .background(Color.rpSurface)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .cardShadow()

                // Date & time
                VStack(spacing: 0) {
                    dateRow(icon: "calendar", label: "Date") {
                        DatePicker("", selection: $date, displayedComponents: .date)
                            .labelsHidden()
                    }
                    Divider().padding(.leading, 50)
                    dateRow(icon: "clock", label: "Time") {
                        DatePicker("", selection: $time, displayedComponents: .hourAndMinute)
                            .labelsHidden()
                    }
                }
                .background(Color.rpSurface)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .cardShadow()

                // Description
                VStack(alignment: .leading, spacing: 0) {
                    HStack(alignment: .top, spacing: 14) {
                        iconBadge("text.alignleft")
                        TextField("Description (optional)", text: $description, axis: .vertical)
                            .font(.system(size: 15))
                            .foregroundColor(Color(.label))
                            .lineLimit(4, reservesSpace: true)
                    }
                    .padding(16)
                }
                .background(Color.rpSurface)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .cardShadow()

                // Tags
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 10) {
                        iconBadge("tag")
                        Text("Tags")
                            .font(.system(size: 15))
                            .foregroundColor(Color(.label))
                    }
                    Divider().padding(.leading, 44)
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 80))], spacing: 8) {
                        ForEach(allTags, id: \.self) { tag in
                            Button {
                                withAnimation(.spring(response: 0.2)) {
                                    if selectedTags.contains(tag) { selectedTags.remove(tag) }
                                    else { selectedTags.insert(tag) }
                                }
                            } label: {
                                Text(tag)
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundColor(selectedTags.contains(tag) ? .white : Color(.secondaryLabel))
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .frame(maxWidth: .infinity)
                                    .background(selectedTags.contains(tag) ? Color.rpPrimary : Color.rpBackground)
                                    .clipShape(Capsule())
                            }
                        }
                    }
                }
                .padding(16)
                .background(Color.rpSurface)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .cardShadow()

                // Color theme
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 10) {
                        iconBadge("circle.lefthalf.filled")
                        Text("Card color")
                            .font(.system(size: 15))
                            .foregroundColor(Color(.label))
                    }
                    Divider().padding(.leading, 44)
                    HStack(spacing: 10) {
                        ForEach(EventColorTheme.allCases) { theme in
                            Button {
                                withAnimation(.spring(response: 0.2)) { selectedTheme = theme }
                            } label: {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 10)
                                        .fill(theme.matteColor)
                                        .frame(height: 36)
                                    if selectedTheme == theme {
                                        Image(systemName: "checkmark")
                                            .font(.system(size: 12, weight: .bold))
                                            .foregroundColor(.white)
                                    }
                                }
                                .overlay(
                                    RoundedRectangle(cornerRadius: 10)
                                        .stroke(selectedTheme == theme
                                            ? Color.rpPrimary : Color.clear, lineWidth: 2)
                                )
                            }
                        }
                    }
                }
                .padding(16)
                .background(Color.rpSurface)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .cardShadow()

                // Submit
                Button { submitEvent() } label: {
                    Text("Post Event")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 15)
                        .background(isValid ? Color.rpPrimary : Color.rpPrimary.opacity(0.35))
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                }
                .disabled(!isValid)

                Spacer(minLength: 80)
            }
            .padding(.horizontal, 20)
            .padding(.top, 16)
        }
    }

    // MARK: - Helpers

    private func fieldRow(icon: String, placeholder: String, text: Binding<String>) -> some View {
        HStack(spacing: 14) {
            iconBadge(icon)
            TextField(placeholder, text: text)
                .font(.system(size: 15))
                .foregroundColor(Color(.label))
        }
        .padding(16)
    }

    private func dateRow<C: View>(icon: String, label: String, @ViewBuilder picker: () -> C) -> some View {
        HStack(spacing: 14) {
            iconBadge(icon)
            Text(label)
                .font(.system(size: 15))
                .foregroundColor(Color(.label))
            Spacer()
            picker()
        }
        .padding(16)
    }

    private func iconBadge(_ icon: String) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(Color.rpPrimaryTint)
                .frame(width: 30, height: 30)
            Image(systemName: icon)
                .font(.system(size: 13))
                .foregroundColor(.rpPrimary)
        }
    }

    // MARK: - Success

    private var successOverlay: some View {
        VStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(Color.rpEmerald.opacity(0.10))
                    .frame(width: 88, height: 88)
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 48))
                    .foregroundColor(.rpEmerald)
            }
            Text("Event Posted!")
                .font(.system(size: 22, weight: .bold))
                .foregroundColor(Color(.label))
            Text("Your event is now live on RidePool")
                .font(.system(size: 14))
                .foregroundColor(Color(.secondaryLabel))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .transition(.opacity.combined(with: .scale))
    }

    // MARK: - Submit logic

    private func submitEvent() {
        let combined = Calendar.current.dateComponents([.hour, .minute], from: time)
        var eventDate = Calendar.current.startOfDay(for: date)
        if let h = combined.hour, let m = combined.minute {
            eventDate = Calendar.current.date(bySettingHour: h, minute: m, second: 0, of: eventDate) ?? eventDate
        }

        let newEvent = RPEvent(
            id: (state.events.map(\.id).max() ?? 0) + 1,
            name: name.trimmingCharacters(in: .whitespaces),
            date: eventDate,
            description: description.trimmingCharacters(in: .whitespaces),
            location: location.trimmingCharacters(in: .whitespaces),
            organizerId: state.currentUser.id,
            tags: Array(selectedTags),
            colorTheme: selectedTheme,
            isFeatured: false
        )
        state.addEvent(newEvent)

        withAnimation(.spring(response: 0.4)) { submitted = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            withAnimation { submitted = false }
            name = ""; location = ""; description = ""; selectedTags = []
            selectedTheme = .hero
        }
    }
}

#Preview {
    CreateEventView().environmentObject(AppState())
}
