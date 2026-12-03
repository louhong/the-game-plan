import AuthenticationServices
import SwiftUI

/// Sign-in for the parent (adult account holder). Kids never sign in.
struct SignInView: View {
    @Environment(SessionStore.self) private var session

    @State private var email = ""
    @State private var password = ""
    @State private var isCreatingAccount = false
    @State private var confirmedAdult = false
    @State private var currentNonce: String?

    private var canSubmit: Bool {
        email.contains("@") && password.count >= 8 && (!isCreatingAccount || confirmedAdult)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("The Game Plan")
                            .font(.largeTitle.bold())
                        Text("Strategy games for the whole family, ages 8 to adult.")
                            .foregroundStyle(.secondary)
                    }
                    .listRowBackground(Color.clear)
                }

                Section {
                    Picker("Mode", selection: $isCreatingAccount) {
                        Text("Sign in").tag(false)
                        Text("Create account").tag(true)
                    }
                    .pickerStyle(.segmented)

                    TextField("Email", text: $email)
                        .textContentType(.emailAddress)
                        .keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    SecureField("Password (8+ characters)", text: $password)
                        .textContentType(isCreatingAccount ? .newPassword : .password)
                }

                Section {
                    Toggle("I am 18 or older and a parent or guardian", isOn: $confirmedAdult)
                } footer: {
                    Text("The account belongs to an adult. Kids play as players under your account and do not sign in.")
                }

                Section {
                    Button {
                        Task {
                            if isCreatingAccount {
                                await session.signUp(email: email, password: password)
                            } else {
                                await session.signIn(email: email, password: password)
                            }
                        }
                    } label: {
                        HStack {
                            Spacer()
                            if session.isWorking { ProgressView() } else {
                                Text(isCreatingAccount ? "Create account" : "Sign in").bold()
                            }
                            Spacer()
                        }
                    }
                    .disabled(!canSubmit || session.isWorking)

                    SignInWithAppleButton(.continue) { request in
                        let nonce = AppleSignInNonce.random()
                        currentNonce = nonce
                        request.requestedScopes = [.email]
                        request.nonce = AppleSignInNonce.sha256(nonce)
                    } onCompletion: { result in
                        handleApple(result)
                    }
                    .frame(height: 48)
                    .disabled(!confirmedAdult || session.isWorking)
                    .opacity(confirmedAdult ? 1 : 0.4)
                } footer: {
                    if !confirmedAdult {
                        Text("Turn on the adult switch to continue with Apple.")
                    }
                }

                if let message = session.errorMessage {
                    Section { Text(message).foregroundStyle(.red) }
                }
                if let message = session.infoMessage {
                    Section { Text(message).foregroundStyle(.secondary) }
                }
            }
        }
    }

    private func handleApple(_ result: Result<ASAuthorization, Error>) {
        switch result {
        case .success(let authorization):
            guard
                let credential = authorization.credential as? ASAuthorizationAppleIDCredential,
                let tokenData = credential.identityToken,
                let idToken = String(data: tokenData, encoding: .utf8),
                let nonce = currentNonce
            else {
                session.errorMessage = "Apple sign-in did not return a token. Please try again."
                return
            }
            Task { await session.signInWithApple(idToken: idToken, rawNonce: nonce) }
        case .failure(let error):
            // The user tapped Cancel: no message needed.
            if (error as? ASAuthorizationError)?.code != .canceled {
                session.errorMessage = error.localizedDescription
            }
        }
    }
}
