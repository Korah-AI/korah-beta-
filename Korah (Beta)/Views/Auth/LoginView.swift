import SwiftUI

struct LoginView: View {
    @State private var email = ""
    @State private var password = ""
    @Environment(AuthManager.self) private var authManager
    @FocusState private var focusedField: Field?
    @State private var appeared = false
    @State private var rotation: Double = 0

    enum Field { case email, password }

    var body: some View {
        ZStack {
            // Background
            TwinklingStarsBackground(starCount: 100)
                .ignoresSafeArea()
            
            // Main Bento Card
                    VStack(spacing: 12) {
                        // Top Icon (Korah Mascot)
                        AuthLogo(size: 150)

                        // Title
                        Text("Korah AI")
                            .font(.system(size: 38, weight: .semibold, design: .rounded))
                            .foregroundStyle(Color.kCardInk)

                        HStack(spacing: 4) {
                            Text("The Most Goated SAT Prep.")
                                .foregroundStyle(Color.kCardInkSoft)
                                .padding(.bottom, 10)
                        }
                        .font(.system(size: 18))
                        
                        // Form Fields
                        VStack(spacing: 20) {
                            BentoInputField(
                                text: $email,
                                placeholder: "Email",
                                isSecure: false,
                                focused: $focusedField,
                                field: .email
                            )
                            
                            BentoInputField(
                                text: $password,
                                placeholder: "Password",
                                isSecure: true,
                                focused: $focusedField,
                                field: .password,
                                showHelpIcon: true
                            )
                        }
                        
                        // Action Buttons
                        VStack(spacing: 16) {
                            Button(action: handleLogin) {
                                Group {
                                    if authManager.isLoading {
                                        ProgressView().tint(Color.kBackground)
                                    } else {
                                        Text("Sign in")
                                    }
                                }
                                .frame(maxWidth: .infinity)
                                .frame(height: 60)
                                .background(Color.kCardInk)
                                .clipShape(RoundedRectangle(cornerRadius: 30))
                                .foregroundStyle(Color.kBackground)
                                .font(.system(size: 18, weight: .medium))
                            }
                            .buttonStyle(KPressStyle())
                            .disabled(email.isEmpty || password.isEmpty || authManager.isLoading)
                            
                            Button(action: handleGoogleSignIn) {
                                HStack(spacing: 12) {
                                    Image("Google-Logo-PNG-Image")
                                        .resizable()
                                        .scaledToFit()
                                        .frame(width: 24, height: 24)
                                    Text("Sign in with Google")
                                }
                                .frame(maxWidth: .infinity)
                                .frame(height: 60)
                                .background(Color.kCardGreyRaised)
                                .clipShape(RoundedRectangle(cornerRadius: 30))
                                .overlay(RoundedRectangle(cornerRadius: 30).stroke(Color.kCardGreyStroke, lineWidth: 1))
                                .foregroundStyle(Color.kCardInk)
                                .font(.system(size: 18, weight: .medium))
                            }
                            .disabled(authManager.isLoading)

                            Button(action: handleAppleSignIn) {
                                HStack(spacing: 12) {
                                    Image(systemName: "apple.logo")
                                        .resizable()
                                        .scaledToFit()
                                        .frame(width: 24, height: 24)
                                    Text("Sign in with Apple")
                                }
                                .frame(maxWidth: .infinity)
                                .frame(height: 60)
                                .background(Color.kCardGreyRaised)
                                .clipShape(RoundedRectangle(cornerRadius: 30))
                                .overlay(RoundedRectangle(cornerRadius: 30).stroke(Color.kCardGreyStroke, lineWidth: 1))
                                .foregroundStyle(Color.kCardInk)
                                .font(.system(size: 18, weight: .medium))
                            }
                            .disabled(authManager.isLoading)
                        }
                        
                        if let error = authManager.errorMessage {
                            Text(error)
                                .font(.system(size: 13))
                                .foregroundStyle(Color.kError)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal)
                        }
                        
                        // Footer
                        HStack(spacing: 4) {
                            Text("Don't have an account?")
                                .foregroundStyle(Color.kCardInkSoft)
                            
                            NavigationLink(destination: SignupView()) {
                                Text("Sign up, it's free!")
                                    .fontWeight(.semibold)
                                    .foregroundStyle(Color.kCardInk)
                            }
                        }
                        .font(.system(size: 14))
                    }
                    .padding(.horizontal, 40)
                    .padding(.vertical, 48)
                    .background {
                        RoundedRectangle(cornerRadius: 56, style: .continuous)
                            .fill(Color.kCardGrey)
                            .overlay {
                                RoundedRectangle(cornerRadius: 56, style: .continuous)
                                    .stroke(Color.kCardGreyStroke, lineWidth: 1)
                            }
                    }
                    .padding(.horizontal, 24)
                    .opacity(appeared ? 1 : 0)
                    .offset(y: appeared ? 0 : 40)
        }
        .toolbarBackground(.hidden, for: .navigationBar)
        .onAppear {
            withAnimation(.spring(response: 0.8, dampingFraction: 0.8)) {
                appeared = true
            }
        }
    }

    private func handleLogin() {
        Haptics.light()
        Task {
            do {
                try await authManager.login(email: email, password: password)
            } catch {}
        }
    }

    private func handleGoogleSignIn() {
        Haptics.light()
        Task {
            do {
                try await authManager.initiateGoogleSignIn()
            } catch {}
        }
    }

    private func handleAppleSignIn() {
        Haptics.light()
        Task {
            do {
                try await authManager.initiateAppleSignIn()
            } catch {}
        }
    }
}

// MARK: - Bento Components

private struct BentoInputField: View {
    @Binding var text: String
    let placeholder: String
    let isSecure: Bool
    var focused: FocusState<LoginView.Field?>.Binding
    let field: LoginView.Field
    var showHelpIcon: Bool = false
    
    var body: some View {
        ZStack(alignment: .trailing) {
            Group {
                if isSecure {
                    SecureField("", text: $text, prompt: Text(placeholder).foregroundStyle(Color.kTextTertiary))
                } else {
                    TextField("", text: $text, prompt: Text(placeholder).foregroundStyle(Color.kTextTertiary))
                        .textInputAutocapitalization(.never)
                        .keyboardType(placeholder.contains("Email") ? .emailAddress : .default)
                        .autocorrectionDisabled()
                }
            }
            .focused(focused, equals: field)
            .padding(.horizontal, 24)
            .frame(height: 64)
            .background(Color.kCardGreyRaised)
            .clipShape(RoundedRectangle(cornerRadius: 20))
            .foregroundStyle(Color.kCardInk)
            .font(.system(size: 17))
            
            if showHelpIcon {
                Image(systemName: "questionmark.circle.fill")
                    .foregroundStyle(Color.kTextTertiary)
                    .padding(.trailing, 16)
                    .font(.system(size: 18))
            }
        }
    }
}
