import Foundation
import Observation
import Supabase

/// Tracks who is signed in and which household they own.
@MainActor
@Observable
final class SessionStore {
    enum Phase: Equatable {
        case loading
        case signedOut
        case signedIn(userID: UUID)
    }

    var phase: Phase = .loading
    var householdID: UUID?
    var errorMessage: String?
    /// Shown after email sign-up when the project requires email confirmation.
    var infoMessage: String?
    var isWorking = false

    private let client = SupabaseService.client
    private var listenTask: Task<Void, Never>?

    init() {
        guard SupabaseConfig.isConfigured else {
            phase = .signedOut
            errorMessage = "Supabase is not set up yet. Add your URL and key in SupabaseConfig.swift."
            return
        }
        listenTask = Task { [weak self] in await self?.listenForAuthChanges() }
    }

    private func listenForAuthChanges() async {
        for await (event, session) in client.auth.authStateChanges {
            switch event {
            case .initialSession, .signedIn, .tokenRefreshed, .userUpdated:
                if let session {
                    phase = .signedIn(userID: session.user.id)
                    await loadHousehold()
                } else {
                    phase = .signedOut
                }
            case .signedOut, .userDeleted:
                phase = .signedOut
                householdID = nil
            default:
                break
            }
        }
    }

    func loadHousehold() async {
        do {
            // Row level security returns only the household this user owns.
            let rows: [HouseholdDTO] = try await client
                .from("households")
                .select("id, name")
                .limit(1)
                .execute()
                .value
            householdID = rows.first?.id
        } catch {
            errorMessage = "Could not load your household. \(error.localizedDescription)"
        }
    }

    // MARK: - Email

    func signUp(email: String, password: String) async {
        await run {
            let response = try await self.client.auth.signUp(
                email: email,
                password: password,
                data: ["adult_confirmed": .bool(true)]
            )
            if response.session == nil {
                self.infoMessage = "Check your email to confirm your account, then sign in."
            }
        }
    }

    func signIn(email: String, password: String) async {
        await run {
            _ = try await self.client.auth.signIn(email: email, password: password)
        }
    }

    // MARK: - Sign in with Apple

    /// `rawNonce` is the nonce before hashing. Apple got the SHA-256 hash.
    func signInWithApple(idToken: String, rawNonce: String) async {
        await run {
            _ = try await self.client.auth.signInWithIdToken(
                credentials: OpenIDConnectCredentials(provider: .apple, idToken: idToken, nonce: rawNonce)
            )
            // The adult checkbox was confirmed before the Apple button was enabled.
            if let userID = try? await self.client.auth.session.user.id {
                try await self.client
                    .from("profiles")
                    .update(["adult_confirmed": true])
                    .eq("id", value: userID.uuidString)
                    .execute()
            }
        }
    }

    // MARK: - Account

    func signOut() async {
        await run { try await self.client.auth.signOut() }
    }

    /// Deletes the account and all its data on the server (Apple requires this).
    func deleteAccount() async {
        await run {
            try await self.client.rpc("delete_my_account").execute()
            try? await self.client.auth.signOut()
            self.phase = .signedOut
            self.householdID = nil
        }
    }

    private func run(_ work: @MainActor () async throws -> Void) async {
        isWorking = true
        errorMessage = nil
        infoMessage = nil
        defer { isWorking = false }
        do {
            try await work()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
