// LoginView.swift – RidePool

import SwiftUI

struct LoginView: View {
    @EnvironmentObject private var auth: AuthService
    @State private var email = ""
    @State private var password = ""
    @State private var showSignUp = false
    @State private var showResetSent = false
    @State private var isPastPicture = false
    @FocusState private var focused: Field?

    enum Field { case email, password }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 0) {
                    LotView()
                    form.padding(.horizontal, 24).padding(.bottom, 30)
                }
            }
            .ignoresSafeArea(edges: .top)
            .onScrollGeometryChange(for: Bool.self) { $0.contentOffset.y > 320 } action: { isPastPicture = $1 }
            .overlay(alignment: .top) {   // keeps the form from running under the clock
                Color.rpGround.frame(height: 0).background(Color.rpGround, ignoresSafeAreaEdges: .top)
                    .opacity(isPastPicture ? 1 : 0).animation(.easeOut(duration: 0.2), value: isPastPicture)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Color.rpGround)
            .foregroundStyle(Color.rpInk)
            .navigationDestination(isPresented: $showSignUp) { SignUpView() }
        }
        .tint(.rpYou)
        .alert("Check your email", isPresented: $showResetSent) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("If an account exists for that address, a reset link is on its way.")
        }
    }

    private var form: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 9) {
                CarLogoMark(size: 27, color: .rpYou)
                Text("RidePool").font(.title3.weight(.bold))
            }
            Text("Get a seat to the next thing at school").font(.largeTitle.weight(.bold)).tracking(-0.8)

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

            #if DEBUG
            TestAccountsView()
            #endif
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

/// The school lot at dusk. The headlights catch, then the scene comes up.
private struct LotView: View {
    @State private var isLit = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        KeyframeAnimator(initialValue: reduceMotion ? 0.0 : -0.85, trigger: isLit) { brightness in
            Color.black
                .overlay { Image("Lot").resizable().scaledToFill() }
                .brightness(brightness)
                .scaleEffect(1 - brightness * 0.06)
        } keyframes: { _ in
            if reduceMotion {
                LinearKeyframe(0, duration: 0.01)
            } else {
                LinearKeyframe(-0.25, duration: 0.14)
                LinearKeyframe(-0.75, duration: 0.10)
                LinearKeyframe(-0.20, duration: 0.14)
                CubicKeyframe(0, duration: 1.3)
            }
        }
        .frame(height: 400)
        .clipped()
        .overlay(alignment: .bottom) {
            LinearGradient(colors: [.clear, .rpGround], startPoint: .top, endPoint: .bottom).frame(height: 150)
        }
        .accessibilityHidden(true)
        .onAppear { isLit = true }
    }
}

#if DEBUG
/// Local testing only: with -useEmulator, sign in as any of the demo people from
/// web/dev/accounts.json with one tap.
private struct TestAccountsView: View {
    private struct Demo: Decodable {
        struct Account: Decodable { let name, email, about: String }
        let password: String
        let accounts: [Account]
    }
    @EnvironmentObject private var auth: AuthService
    @State private var demo: Demo?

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
            }
        }
        .task {
            guard ProcessInfo.processInfo.arguments.contains("-useEmulator"),
                  let (data, _) = try? await URLSession.shared.data(from: URL(string: "http://localhost:5173/dev/accounts.json")!)
            else { return }
            demo = try? JSONDecoder().decode(Demo.self, from: data)
        }
    }
}
#endif

// MARK: - Car Logo Mark
//
// Single Shape with even-odd fill rule — outer body is filled white,
// inner subpaths (windshield, headlights) punch transparent holes.
// No background color-matching needed.

struct CarLogoMark: View {
    let size: CGFloat
    var color: Color = .white

    var body: some View {
        CarSilhouette()
            .fill(color, style: FillStyle(eoFill: true))
            .frame(width: size, height: size * 0.88)
    }
}

// MARK: - Car Silhouette (even-odd)
// Outer path = car body. Inner subpaths = windshield + headlights (cut out).

struct CarSilhouette: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width, h = rect.height
        var p = Path()

        // ─────────────────────────────────────────────────
        // 1. OUTER CAR BODY
        // ─────────────────────────────────────────────────
        p.move(to: CGPoint(x: w * 0.20, y: 0))
        p.addLine(to: CGPoint(x: w * 0.80, y: 0))
        p.addCurve(
            to:       CGPoint(x: w,        y: h * 0.43),
            control1: CGPoint(x: w * 0.94, y: 0),
            control2: CGPoint(x: w,        y: h * 0.20)
        )
        p.addLine(to: CGPoint(x: w, y: h * 0.80))
        p.addCurve(
            to:       CGPoint(x: w * 0.86, y: h),
            control1: CGPoint(x: w,        y: h * 0.93),
            control2: CGPoint(x: w * 0.95, y: h)
        )
        p.addLine(to: CGPoint(x: w * 0.62, y: h))
        p.addCurve(
            to:       CGPoint(x: w * 0.38, y: h),
            control1: CGPoint(x: w * 0.56, y: h * 0.91),
            control2: CGPoint(x: w * 0.44, y: h * 0.91)
        )
        p.addLine(to: CGPoint(x: w * 0.14, y: h))
        p.addCurve(
            to:       CGPoint(x: 0,        y: h * 0.80),
            control1: CGPoint(x: w * 0.05, y: h),
            control2: CGPoint(x: 0,        y: h * 0.93)
        )
        p.addLine(to: CGPoint(x: 0, y: h * 0.43))
        p.addCurve(
            to:       CGPoint(x: w * 0.20, y: 0),
            control1: CGPoint(x: 0,        y: h * 0.20),
            control2: CGPoint(x: w * 0.06, y: 0)
        )
        p.closeSubpath()

        // ─────────────────────────────────────────────────
        // 2. WINDSHIELD CUTOUT
        //    Narrower than before so thick A-pillar bands stay visible.
        //    x: 23 – 77 % of width, y: 3 – 38 % of height.
        // ─────────────────────────────────────────────────
        p.addRoundedRect(
            in: CGRect(x: w * 0.23, y: h * 0.03,
                       width: w * 0.54, height: h * 0.35),
            cornerSize: CGSize(width: 10, height: 10)
        )

        // ─────────────────────────────────────────────────
        // 3. HEADLIGHTS — almond / eye shape
        //    Outer (far) end is rounded; inner (centre) end tapers to a point.
        //    Drawn as two cubic curves meeting at the outer and inner tips.
        //    Both control points stay INSIDE the shape → no crescent artifact.
        // ─────────────────────────────────────────────────
        let hlCY: CGFloat = h * 0.560   // vertical centre
        let hlR:  CGFloat = h * 0.080   // half-height
        let hlOX: CGFloat = w * 0.042   // outer (left) X tip
        let hlIX: CGFloat = w * 0.272   // inner (right) X tip
        let hlW               = hlIX - hlOX

        func leftHeadlight() -> Path {
            var lh = Path()
            // Start at the outer (left/rounded) tip
            lh.move(to: CGPoint(x: hlOX, y: hlCY))
            // Upper half: outer tip → inner pointed tip
            lh.addCurve(
                to:       CGPoint(x: hlIX,              y: hlCY),
                control1: CGPoint(x: hlOX + hlW * 0.22, y: hlCY - hlR * 1.25),
                control2: CGPoint(x: hlIX - hlW * 0.18, y: hlCY - hlR * 0.85)
            )
            // Lower half: inner pointed tip → outer tip  (symmetric)
            lh.addCurve(
                to:       CGPoint(x: hlOX,              y: hlCY),
                control1: CGPoint(x: hlIX - hlW * 0.18, y: hlCY + hlR * 0.85),
                control2: CGPoint(x: hlOX + hlW * 0.22, y: hlCY + hlR * 1.25)
            )
            lh.closeSubpath()
            return lh
        }

        let lhPath = leftHeadlight()
        p.addPath(lhPath)

        // Mirror for right headlight
        let mirror = CGAffineTransform(scaleX: -1, y: 1)
            .concatenating(CGAffineTransform(translationX: w, y: 0))
        p.addPath(lhPath, transform: mirror)

        return p
    }
}

#Preview {
    LoginView()
        .environmentObject(AuthService.shared)
}
