// LoginView.swift – RidePool
// Clean black-and-white login — matches brand identity.

import SwiftUI

struct LoginView: View {
    @EnvironmentObject var auth: AuthService
    @State private var email     = ""
    @State private var password  = ""
    @State private var showSignUp = false
    @State private var showResetSent = false
    @FocusState private var focused: Field?

    enum Field { case email, password }

    var body: some View {
        NavigationStack {
            ZStack {
                Color.rpBackground.ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 0) {
                        logoSection
                        formSection
                    }
                }
                .scrollDismissesKeyboard(.interactively)
            }
            .navigationDestination(isPresented: $showSignUp) {
                SignUpView()
            }
        }
        // Error banner
        .overlay(alignment: .top) {
            if let msg = auth.errorMessage {
                errorBanner(msg)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.35), value: auth.errorMessage)
        .alert("Check your email", isPresented: $showResetSent) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("If an account exists for that address, a reset link is on its way.")
        }
    }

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

    // MARK: - Logo mark

    private var logoSection: some View {
        VStack(spacing: 14) {
            Spacer().frame(height: 80)

            // Brand icon mark — black rounded square + white car silhouette
            ZStack {
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(Color.rpPrimary)
                    .frame(width: 80, height: 80)
                    .cardShadow()

                // Car silhouette — even-odd fill punches the windshield
                // and headlights through cleanly, no background matching needed.
                CarLogoMark(size: 54)
            }

            Spacer().frame(height: 10)

            // Wordmark
            Text("RidePool")
                .font(.system(size: 34, weight: .bold, design: .default))
                .foregroundColor(Color(.label))
                .kerning(-0.5)

            Text("School carpooling, made simple.")
                .font(.system(size: 14))
                .foregroundColor(Color(.secondaryLabel))
                .multilineTextAlignment(.center)

            Spacer().frame(height: 44)
        }
        .padding(.horizontal, 32)
    }

    // MARK: - Form card

    private var formSection: some View {
        VStack(spacing: 16) {
            // Email
            inputField(label: "School Email", icon: "envelope", field: .email) {
                TextField("", text: $email, prompt: Text(verbatim: "you@school.edu"))
                    .keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .focused($focused, equals: .email)
                    .foregroundColor(Color(.label))
            }

            // Password
            inputField(label: "Password", icon: "lock", field: .password) {
                SecureField("••••••••", text: $password)
                    .focused($focused, equals: .password)
                    .foregroundColor(Color(.label))
            }

            HStack {
                Spacer()
                Button("Forgot password?") { Task { await resetPassword() } }
                    .font(.system(size: 13))
                    .foregroundColor(Color(.secondaryLabel))
            }

            Spacer().frame(height: 4)

            // Sign in button
            Button { Task { await signIn() } } label: {
                ZStack {
                    if auth.isLoading {
                        ProgressView().progressViewStyle(.circular).tint(.white)
                    } else {
                        Text("Sign In")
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

            // Divider
            HStack {
                Rectangle().fill(Color(.separator)).frame(height: 0.5)
                Text("or").font(.system(size: 12)).foregroundColor(Color(.tertiaryLabel)).padding(.horizontal, 10)
                Rectangle().fill(Color(.separator)).frame(height: 0.5)
            }
            .padding(.vertical, 2)

            // Google Sign-In
            Button { Task { await auth.signInWithGoogle() } } label: {
                HStack(spacing: 10) {
                    Image(systemName: "g.circle.fill")
                        .font(.system(size: 18))
                    Text("Sign in with Google")
                        .font(.system(size: 15, weight: .semibold))
                }
                .foregroundColor(Color(.label))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(Color.rpSurface)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(Color(.separator), lineWidth: 1)
                )
            }

            // Create account
            Button { showSignUp = true } label: {
                Text("Create an Account")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundColor(Color(.secondaryLabel))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
            }

            Spacer().frame(height: 20)

            Text("By signing in you agree to the RidePool\nTerms of Service and Privacy Policy.")
                .font(.system(size: 11))
                .foregroundColor(Color(.quaternaryLabel))
                .multilineTextAlignment(.center)

            Spacer().frame(height: 40)
        }
        .padding(24)
        .background(Color.rpSurface)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .cardShadow()
        .padding(.horizontal, 20)
        .padding(.bottom, 30)
    }

    private func inputField<F: View>(label: String, icon: String, field: Field, @ViewBuilder content: () -> F) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(Color(.secondaryLabel))

            HStack(spacing: 10) {
                Image(systemName: icon)
                    .font(.system(size: 15))
                    .foregroundColor(focused == field ? Color.rpPrimary : Color(.tertiaryLabel))
                    .frame(width: 20)
                content()
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 13)
            .background(Color.rpBackground)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(focused == field ? Color.rpPrimary.opacity(0.4) : Color.clear, lineWidth: 1.5)
            )
        }
    }

    private var formIsValid: Bool {
        !email.trimmingCharacters(in: .whitespaces).isEmpty && !password.isEmpty
    }

    private func resetPassword() async {
        let address = email.trimmingCharacters(in: .whitespaces)
        guard !address.isEmpty else {
            auth.errorMessage = "Enter your school email first, then tap Forgot password."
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
