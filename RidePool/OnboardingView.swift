// OnboardingView.swift – RidePool
// For people who signed in with Google and still need a school, year and role.

import SwiftUI

struct OnboardingView: View {
    @EnvironmentObject private var auth: AuthService
    @State private var school = ""
    @State private var year = ""
    @State private var role = UserRole.student

    private var cleanSchool: String { school.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        NavigationStack {
            Form {
                Section("Which school are you at?") {
                    TextField("School", text: $school, prompt: .hint("School")).textContentType(.organizationName)
                    YearPicker(year: $year)
                }
                RolePicker(role: $role)
                Section {
                    ErrorNote(message: auth.errorMessage)
                    Button { dismissKeyboard(); Task { await auth.completeOnboarding(school: String(cleanSchool.prefix(120)), year: year, role: role) } } label: {
                        if auth.isLoading { ProgressView().tint(.rpGround) } else { Text("Continue") }
                    }
                    .buttonStyle(.rp(wide: true))
                    .disabled(cleanSchool.isEmpty || year.isEmpty || auth.isLoading)
                    Button("Use a different account") { auth.signOut() }
                        .font(.subheadline.weight(.semibold)).frame(maxWidth: .infinity, minHeight: 44)
                }
                .listRowBackground(Color.clear)
                .listRowInsets(.init())
                .listRowSeparator(.hidden)
            }
            .scrollDismissesKeyboard(.interactively)
            .scrollContentBackground(.hidden)
            .background(Color.rpGround)
            .foregroundStyle(Color.rpInk)
            .navigationTitle("Almost there")
        }
        .tint(.rpInk)
    }
}

#Preview { OnboardingView().environmentObject(AuthService.shared) }
