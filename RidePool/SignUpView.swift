// SignUpView.swift – RidePool
// Two-step sign-up: account details → role selection.

import SwiftUI

struct SignUpView: View {
    @EnvironmentObject var auth: AuthService
    @Environment(\.dismiss) private var dismiss

    // Step tracking
    @State private var step: Step = .details
    enum Step { case details, role }

    // Account fields
    @State private var name      = ""
    @State private var email     = ""
    @State private var password  = ""
    @State private var confirm   = ""
    @State private var school    = ""
    @State private var year      = ""

    // Role selection
    @State private var selectedRole: UserRole = .student

    @FocusState private var focus: Field?
    enum Field: Hashable { case name, email, password, confirm, school, year }

    var body: some View {
        ZStack {
            Color.rpBackground.ignoresSafeArea()

            VStack(spacing: 0) {
                // ── Nav bar ──────────────────────────────────────────────
                HStack {
                    Button {
                        if step == .role { withAnimation { step = .details } }
                        else { dismiss() }
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "chevron.left")
                                .font(.system(size: 14, weight: .semibold))
                            Text(step == .role ? "Back" : "Sign In")
                                .font(.system(size: 15))
                        }
                        .foregroundColor(Color(.label))
                    }
                    Spacer()
                    // Step indicator
                    HStack(spacing: 6) {
                        stepDot(active: step == .details)
                        stepDot(active: step == .role)
                    }
                    Spacer()
                    // Phantom to balance HStack
                    Text("      ").opacity(0)
                }
                .padding(.horizontal, 22)
                .padding(.top, 16)
                .padding(.bottom, 8)

                ScrollView(showsIndicators: false) {
                    if step == .details { detailsStep }
                    else                { roleStep }
                }
                .scrollDismissesKeyboard(.interactively)
            }
        }
        .navigationBarHidden(true)
        // Show error banner from AuthService
        .overlay(alignment: .top) {
            if let msg = auth.errorMessage {
                errorBanner(msg)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.35), value: auth.errorMessage)
    }

    // MARK: - Step dots

    private func stepDot(active: Bool) -> some View {
        Capsule()
            .fill(active ? Color.rpPrimary : Color(.systemFill))
            .frame(width: active ? 20 : 8, height: 8)
            .animation(.spring(response: 0.3), value: active)
    }

    // MARK: - Step 1: Account Details

    private var detailsStep: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header
            VStack(alignment: .leading, spacing: 6) {
                Text("Create Account")
                    .font(.system(size: 30, weight: .bold))
                    .foregroundColor(Color(.label))
                Text("Enter your school email to get started.")
                    .font(.system(size: 15))
                    .foregroundColor(Color(.secondaryLabel))
            }
            .padding(.horizontal, 22)
            .padding(.top, 20)
            .padding(.bottom, 32)

            // Form card
            VStack(spacing: 0) {
                inputRow(label: "Full Name", icon: "person",
                         placeholder: "Rana Ahmed", field: .name,
                         text: $name, kb: .default)
                divider()
                inputRow(label: "School Email", icon: "envelope",
                         placeholder: "you@school.edu", field: .email,
                         text: $email, kb: .emailAddress, autocap: .never)
                divider()
                inputRow(label: "School / University", icon: "building.columns",
                         placeholder: "Redmond High School", field: .school,
                         text: $school, kb: .default)
                divider()
                inputRow(label: "Year / Grade", icon: "calendar",
                         placeholder: "Junior", field: .year,
                         text: $year, kb: .default)
                divider()
                secureRow(label: "Password", icon: "lock",
                          placeholder: "Min 6 characters",
                          field: .password, text: $password)
                divider()
                secureRow(label: "Confirm Password", icon: "lock.shield",
                          placeholder: "Re-enter password",
                          field: .confirm, text: $confirm)
            }
            .background(Color.rpSurface)
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .cardShadow()
            .padding(.horizontal, 22)

            // Note about school emails
            HStack(spacing: 6) {
                Image(systemName: "info.circle")
                    .font(.system(size: 12))
                Text("Only .edu and K-12 school emails are accepted.")
                    .font(.system(size: 12))
            }
            .foregroundColor(Color(.secondaryLabel))
            .padding(.horizontal, 26)
            .padding(.top, 14)

            // Continue button
            Button {
                withAnimation(.spring(response: 0.35)) { step = .role }
            } label: {
                Text("Continue")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(detailsValid ? Color.rpPrimary : Color.rpPrimary.opacity(0.3))
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            .disabled(!detailsValid)
            .padding(.horizontal, 22)
            .padding(.top, 24)
            .padding(.bottom, 40)
        }
    }

    // MARK: - Step 2: Role Selection

    private var roleStep: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Your Role")
                    .font(.system(size: 30, weight: .bold))
                    .foregroundColor(Color(.label))
                Text("Everyone starts as a student. Staff and rep access is approved by an admin.")
                    .font(.system(size: 15))
                    .foregroundColor(Color(.secondaryLabel))
            }
            .padding(.horizontal, 22)
            .padding(.top, 20)
            .padding(.bottom, 32)

            VStack(spacing: 12) {
                ForEach(UserRole.allCases) { role in
                    roleCard(role)
                }
            }
            .padding(.horizontal, 22)

            // Create Account button
            Button {
                Task { await submit() }
            } label: {
                ZStack {
                    if auth.isLoading {
                        ProgressView().progressViewStyle(.circular).tint(.white)
                    } else {
                        Text("Create Account")
                            .font(.system(size: 16, weight: .semibold))
                    }
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(Color.rpPrimary)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            .disabled(auth.isLoading)
            .padding(.horizontal, 22)
            .padding(.top, 32)
            .padding(.bottom, 40)
        }
    }

    // MARK: - Role Card

    private func roleCard(_ role: UserRole) -> some View {
        let isSelected = selectedRole == role
        return Button { withAnimation(.spring(response: 0.25)) { selectedRole = role } } label: {
            HStack(spacing: 16) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(isSelected ? Color.rpPrimary : Color.rpPrimaryTint)
                        .frame(width: 48, height: 48)
                    Image(systemName: role.icon)
                        .font(.system(size: 20, weight: .medium))
                        .foregroundColor(isSelected ? .white : .rpPrimary)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(role.displayName)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(Color(.label))
                    Text(role.subtitle)
                        .font(.system(size: 12))
                        .foregroundColor(Color(.secondaryLabel))
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer()

                ZStack {
                    Circle()
                        .stroke(isSelected ? Color.rpPrimary : Color(.systemFill), lineWidth: 2)
                        .frame(width: 22, height: 22)
                    if isSelected {
                        Circle()
                            .fill(Color.rpPrimary)
                            .frame(width: 12, height: 12)
                    }
                }
            }
            .padding(16)
            .background(Color.rpSurface)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(isSelected ? Color.rpPrimary.opacity(0.4) : Color.clear, lineWidth: 1.5)
            )
            .cardShadow()
        }
        .buttonStyle(.plain)
    }

    // MARK: - Input helpers

    private func inputRow(label: String, icon: String, placeholder: String,
                          field: Field, text: Binding<String>,
                          kb: UIKeyboardType, autocap: TextInputAutocapitalization = .words) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(label)
                .font(.system(size: 11, weight: .medium))
                .foregroundColor(Color(.tertiaryLabel))
                .padding(.leading, 16)
                .padding(.top, 12)
            HStack(spacing: 10) {
                Image(systemName: icon)
                    .font(.system(size: 14))
                    .foregroundColor(focus == field ? Color.rpPrimary : Color(.tertiaryLabel))
                    .frame(width: 18)
                TextField("", text: text, prompt: Text(verbatim: placeholder))
                    .keyboardType(kb)
                    .textInputAutocapitalization(autocap)
                    .autocorrectionDisabled()
                    .focused($focus, equals: field)
                    .font(.system(size: 15))
                    .foregroundColor(Color(.label))
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 12)
        }
    }

    private func secureRow(label: String, icon: String, placeholder: String,
                           field: Field, text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(label)
                .font(.system(size: 11, weight: .medium))
                .foregroundColor(Color(.tertiaryLabel))
                .padding(.leading, 16)
                .padding(.top, 12)
            HStack(spacing: 10) {
                Image(systemName: icon)
                    .font(.system(size: 14))
                    .foregroundColor(focus == field ? Color.rpPrimary : Color(.tertiaryLabel))
                    .frame(width: 18)
                SecureField(placeholder, text: text)
                    .focused($focus, equals: field)
                    .font(.system(size: 15))
                    .foregroundColor(Color(.label))
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 12)
        }
    }

    private func divider() -> some View {
        Divider().padding(.leading, 44)
    }

    // MARK: - Error Banner

    private func errorBanner(_ message: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundColor(.white)
            Text(message)
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(.white)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .background(
            message == AuthService.accessDeniedMessage
                ? Color.rpRose
                : Color(red: 0.15, green: 0.15, blue: 0.18)
        )
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .padding(.horizontal, 20)
        .padding(.top, 60)
    }

    // MARK: - Validation & Submission

    private var detailsValid: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty &&
        !email.trimmingCharacters(in: .whitespaces).isEmpty &&
        !school.trimmingCharacters(in: .whitespaces).isEmpty &&
        password.count >= 6 &&
        password == confirm
    }

    private func submit() async {
        focus = nil
        await auth.signUp(name: name.trimmingCharacters(in: .whitespaces),
                          email: email.trimmingCharacters(in: .whitespaces),
                          password: password,
                          school: school.trimmingCharacters(in: .whitespaces),
                          year: year.trimmingCharacters(in: .whitespaces),
                          role: selectedRole)
    }
}

#Preview {
    SignUpView().environmentObject(AuthService.shared)
}
