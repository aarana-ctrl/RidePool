// LoginView.swift – RidePool

import SwiftUI

struct LoginView: View {
    @EnvironmentObject private var auth: AuthService
    @State private var email = ""
    @State private var password = ""
    @State private var showSignUp = false
    @State private var showResetSent = false
    @FocusState private var focused: Field?

    enum Field { case email, password }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 0) {
                    TrailsView()
                    form.padding(.horizontal, .gutter).padding(.bottom, 48)
                }
            }
            .ignoresSafeArea(edges: .top)
            .solidStatusBar(after: 300)
            .scrollDismissesKeyboard(.interactively)
            .background(Color.rpGround)
            .foregroundStyle(Color.rpInk)
            .navigationDestination(isPresented: $showSignUp) { SignUpView() }
        }
        .tint(.rpInk)
        .alert("Check your email", isPresented: $showResetSent) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("If an account exists for that address, a reset link is on its way.")
        }
    }

    private var form: some View {
        VStack(alignment: .leading, spacing: 26) {
            HStack(spacing: 9) {
                RouteMark(size: 28)
                Text("RidePool").font(.title3.weight(.bold))
            }
            Text("Get a ride to the next thing at school").font(.largeTitle.weight(.bold)).tracking(-0.8)

            #if DEBUG
            if Demo.isOn { TestAccountsView() }
            #endif

            LabeledField(label: "School email", isFocused: focused == .email) {
                TextField("", text: $email)
                    .keyboardType(.emailAddress)
                    .textContentType(.username)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .focused($focused, equals: .email)
                    .submitLabel(.next)
                    .onSubmit { focused = .password }
                    .accessibilityLabel("School email")
            }
            LabeledField(label: "Password", isFocused: focused == .password) {
                SecureField("", text: $password)
                    .textContentType(.password)
                    .focused($focused, equals: .password)
                    .submitLabel(.go)
                    .onSubmit { if formIsValid { Task { await signIn() } } }
                    .accessibilityLabel("Password")
            }
            ErrorNote(message: auth.errorMessage)

            Button { Task { await signIn() } } label: {
                if auth.isLoading { ProgressView().tint(.rpGround) } else { Text("Sign in") }
            }
            .buttonStyle(.rp(wide: true))
            .disabled(!formIsValid || auth.isLoading)

            Button { Task { await auth.signInWithGoogle() } } label: {
                HStack(spacing: 10) {
                    Image("GoogleG").resizable().frame(width: 18, height: 18)
                    Text("Continue with Google")
                }
            }
            .buttonStyle(.rp(.line, wide: true))
            .disabled(auth.isLoading)

            HStack {
                Button("Forgot your password?") { Task { await resetPassword() } }
                Spacer()
                Button("Create an account") { auth.errorMessage = nil; showSignUp = true }
            }
            .font(.subheadline.weight(.semibold))
        }
    }

    private var formIsValid: Bool {
        !email.trimmingCharacters(in: .whitespaces).isEmpty && !password.isEmpty
    }

    private func resetPassword() async {
        let address = email.trimmingCharacters(in: .whitespaces)
        guard !address.isEmpty else {
            auth.errorMessage = "Enter your school email first, then tap \"Forgot your password?\" again."
            focused = .email
            return
        }
        focused = nil
        showResetSent = await auth.resetPassword(email: address)
    }

    private func signIn() async {
        focused = nil
        await auth.signIn(email: email.trimmingCharacters(in: .whitespaces),
                          password: password)
    }
}

/// Light trails that run up the road, once.
private struct TrailsView: View {
    @State private var isShown = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ArtView("ArtRoad")
            .mask(alignment: .leading) {
                GeometryReader { box in Rectangle().frame(width: isShown || reduceMotion ? box.size.width : 0) }
            }
            .animation(.timingCurve(0.77, 0, 0.175, 1, duration: 1.5), value: isShown)
            .frame(height: 290)
            .mask { LinearGradient(stops: [.init(color: .black, location: 0.5), .init(color: .clear, location: 1)], startPoint: .top, endPoint: .bottom) }
            .accessibilityHidden(true)
            .onAppear { isShown = true }
    }
}

#if DEBUG
/// Local testing only (see Demo.swift): sign in as any of the demo people from
/// web/dev/accounts.json with one tap.
private struct TestAccountsView: View {
    private struct People: Decodable {
        struct Account: Decodable { let name, email, about: String }
        let password: String
        let accounts: [Account]
    }
    @EnvironmentObject private var auth: AuthService
    @State private var demo: People?
    @State private var isMissing = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let demo {
                Text("Test accounts").font(.subheadline.weight(.semibold)).padding(.bottom, 8)
                ForEach(demo.accounts, id: \.email) { account in
                    Hairline()
                    Button { Task { await auth.signIn(email: account.email, password: demo.password) } } label: {
                        VStack(alignment: .leading, spacing: 1) {
                            Text(account.name).font(.subheadline.weight(.semibold))
                            Text(account.about).font(.subheadline).foregroundStyle(Color.rpInk3)
                        }
                        .multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.vertical, 9)
                        .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                }
            } else if isMissing {
                Text("Looking for the demo on your Mac. Check that it's running and the cable is plugged in.")
                    .font(.subheadline).foregroundStyle(Color.rpInk3)
            }
        }
        .task {
            // Keeps trying, so the list appears once the demo is started or the
            // person allows the app to use the local network.
            guard let url = Demo.accountsURL else { return }
            while demo == nil, !Task.isCancelled {
                let request = URLRequest(url: url, timeoutInterval: 5)
                if let (data, _) = try? await URLSession.shared.data(for: request) {
                    demo = try? JSONDecoder().decode(People.self, from: data)
                }
                isMissing = demo == nil
                if isMissing { try? await Task.sleep(for: .seconds(2)) }
            }
        }
    }
}
#endif

#Preview {
    LoginView()
        .environmentObject(AuthService.shared)
}
