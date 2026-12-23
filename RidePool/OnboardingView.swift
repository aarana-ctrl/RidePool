// OnboardingView.swift – RidePool
// Shown to new users who signed in via Google and still need to set their
// school, year, and role. Submits to AuthService.completeOnboarding().

import SwiftUI

struct OnboardingView: View {
    @EnvironmentObject var auth: AuthService

    @State private var school = ""
    @State private var year   = ""
    @State private var role   = UserRole.student
    @FocusState private var focus: Field?

    enum Field { case school, year }

    private let years = ["Freshman", "Sophomore", "Junior", "Senior",
                         "Graduate Student", "Faculty / Staff"]

    var body: some View {
        ZStack {
            Color.rpBackground.ignoresSafeArea()

            ScrollView {
                VStack(spacing: 0) {
                    header
                    form
                }
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .overlay(alignment: .top) {
            if let msg = auth.errorMessage {
                errorBanner(msg)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.35), value: auth.errorMessage)
    }

    // MARK: - Header

    private var header: some View {
        VStack(spacing: 10) {
            Spacer().frame(height: 64)
            ZStack {
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(Color.rpPrimary)
                    .frame(width: 72, height: 72)
                    .cardShadow()
                CarLogoMark(size: 48)
            }
            Spacer().frame(height: 16)
            Text("Almost there!")
                .font(.system(size: 28, weight: .bold))
                .foregroundColor(Color(.label))
            Text("Tell us a bit about yourself so we can set up your RidePool account.")
                .font(.system(size: 14))
                .foregroundColor(Color(.secondaryLabel))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
            Spacer().frame(height: 36)
        }
    }

    // MARK: - Form

    private var form: some View {
        VStack(spacing: 20) {
            // School
            fieldBlock(label: "School") {
                TextField("Redmond High School", text: $school)
                    .focused($focus, equals: .school)
                    .foregroundColor(Color(.label))
                    .autocorrectionDisabled()
            }

            // Year
            VStack(alignment: .leading, spacing: 6) {
                Text("Year")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(Color(.secondaryLabel))

                Menu {
                    ForEach(years, id: \.self) { y in
                        Button(y) { year = y }
                    }
                } label: {
                    HStack {
                        Text(year.isEmpty ? "Select your year" : year)
                            .foregroundColor(year.isEmpty ? Color(.tertiaryLabel) : Color(.label))
                        Spacer()
                        Image(systemName: "chevron.up.chevron.down")
                            .font(.system(size: 12))
                            .foregroundColor(Color(.tertiaryLabel))
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 14)
                    .background(Color.rpBackground)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
            }

            // Role picker
            VStack(alignment: .leading, spacing: 10) {
                Text("Role")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(Color(.secondaryLabel))

                Text("Everyone starts as a student. Staff and rep access is approved by an admin.")
                    .font(.system(size: 12))
                    .foregroundColor(Color(.secondaryLabel))

                ForEach(UserRole.allCases) { r in
                    roleCard(r)
                }
            }

            Spacer().frame(height: 8)

            Button {
                focus = nil
                Task { await auth.completeOnboarding(school: school, year: year, role: role) }
            } label: {
                ZStack {
                    if auth.isLoading {
                        ProgressView().progressViewStyle(.circular).tint(.white)
                    } else {
                        Text("Get Started")
                            .font(.system(size: 16, weight: .semibold))
                    }
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 15)
                .background(formIsValid ? Color.rpPrimary : Color.rpPrimary.opacity(0.3))
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            .disabled(!formIsValid || auth.isLoading)

            Spacer().frame(height: 40)
        }
        .padding(24)
        .background(Color.rpSurface)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .cardShadow()
        .padding(.horizontal, 20)
        .padding(.bottom, 30)
    }

    private func roleCard(_ r: UserRole) -> some View {
        Button { role = r } label: {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(role == r ? Color.rpPrimary : Color.rpBackground)
                        .frame(width: 44, height: 44)
                    Image(systemName: r.icon)
                        .font(.system(size: 18))
                        .foregroundColor(role == r ? .white : Color(.secondaryLabel))
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(r.displayName)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(Color(.label))
                    Text(r.subtitle)
                        .font(.system(size: 12))
                        .foregroundColor(Color(.secondaryLabel))
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer()
                Image(systemName: role == r ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 20))
                    .foregroundColor(role == r ? Color.rpPrimary : Color(.tertiaryLabel))
            }
            .padding(14)
            .background(Color.rpSurface)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(role == r ? Color.rpPrimary.opacity(0.4) : Color(.separator), lineWidth: 1.5)
            )
        }
        .buttonStyle(.plain)
    }

    private func fieldBlock<F: View>(label: String, @ViewBuilder content: () -> F) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(Color(.secondaryLabel))
            content()
                .padding(.horizontal, 14)
                .padding(.vertical, 13)
                .background(Color.rpBackground)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
    }

    private var formIsValid: Bool {
        !school.trimmingCharacters(in: .whitespaces).isEmpty && !year.isEmpty
    }

    private func errorBanner(_ message: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill").foregroundColor(.white)
            Text(message)
                .font(.system(size: 13, weight: .medium)).foregroundColor(.white)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 16).padding(.vertical, 14)
        .background(Color.rpRose)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .padding(.horizontal, 20).padding(.top, 60)
    }
}
