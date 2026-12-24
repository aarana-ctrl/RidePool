// SignUpView.swift – RidePool

import SwiftUI

struct SignUpView: View {
    @EnvironmentObject private var auth: AuthService
    @State private var name = ""
    @State private var email = ""
    @State private var password = ""
    @State private var confirm = ""
    @State private var school = ""
    @State private var year = ""
    @State private var role = UserRole.student

    var body: some View {
        Form {
            Section("About you") {
                TextField("Full name", text: $name, prompt: .hint("Full name")).textContentType(.name)
                TextField("School", text: $school, prompt: .hint("School")).textContentType(.organizationName)
                YearPicker(year: $year)
            }
            Section {
                TextField("School email", text: $email, prompt: .hint("School email"))
                    .keyboardType(.emailAddress)
                    .textContentType(.username)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                SecureField("Password", text: $password, prompt: .hint("Password")).textContentType(.newPassword)
                SecureField("Password again", text: $confirm, prompt: .hint("Password again")).textContentType(.newPassword)
            } header: { Text("Signing in") } footer: {
                Text(!confirm.isEmpty && password != confirm ? "The passwords don't match yet."
                     : "Use your school email, and at least 6 characters for the password.")
            }
            RolePicker(role: $role)
            Section {
                ErrorNote(message: auth.errorMessage)
                Button { Task { await submit() } } label: {
                    if auth.isLoading { ProgressView().tint(.rpGround) } else { Text("Create account") }
                }
                .buttonStyle(.rp(wide: true))
                .disabled(!isValid || auth.isLoading)
            }
            .listRowBackground(Color.clear)
            .listRowInsets(.init())
            .listRowSeparator(.hidden)
        }
        .scrollDismissesKeyboard(.interactively)
        .scrollContentBackground(.hidden)
        .background(Color.rpGround)
        .foregroundStyle(Color.rpInk)
        .navigationTitle("Create your account")
        .navigationBarTitleDisplayMode(.inline)
        .onDisappear { auth.errorMessage = nil }
    }

    private func trimmed(_ text: String) -> String { text.trimmingCharacters(in: .whitespacesAndNewlines) }

    private var isValid: Bool {
        !trimmed(name).isEmpty && !trimmed(email).isEmpty && !trimmed(school).isEmpty && !year.isEmpty
            && password.count >= 6 && password == confirm
    }

    private func submit() async {
        dismissKeyboard()
        await auth.signUp(name: String(trimmed(name).prefix(80)), email: trimmed(email), password: password,
                          school: String(trimmed(school).prefix(120)), year: year, role: role)
    }
}

#Preview { NavigationStack { SignUpView() }.environmentObject(AuthService.shared) }
