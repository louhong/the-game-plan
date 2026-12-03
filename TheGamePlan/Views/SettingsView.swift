import SwiftData
import SwiftUI

struct SettingsView: View {
    @Environment(SessionStore.self) private var session
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @State private var confirmDelete = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Button("Sign out") {
                        Task {
                            await session.signOut()
                            clearLocalData()
                            dismiss()
                        }
                    }
                }

                Section {
                    Button("Delete account", role: .destructive) { confirmDelete = true }
                } footer: {
                    Text("This deletes your account, all players and all game history. You cannot undo this.")
                }

                if let message = session.errorMessage {
                    Section { Text(message).foregroundStyle(.red) }
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .alert("Delete your account?", isPresented: $confirmDelete) {
                Button("Delete", role: .destructive) {
                    Task {
                        await session.deleteAccount()
                        if session.errorMessage == nil {
                            clearLocalData()
                            dismiss()
                        }
                    }
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("All players and game history will be deleted permanently.")
            }
        }
    }

    /// Removes the phone copy so the next account starts clean.
    private func clearLocalData() {
        try? context.delete(model: LocalPlayer.self)
        try? context.save()
    }
}
