import SwiftData
import SwiftUI

@main
struct TheGamePlanApp: App {
    @State private var session = SessionStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(session)
        }
        .modelContainer(for: LocalPlayer.self)
    }
}

/// Shows sign-in or the home screen, based on the session.
struct RootView: View {
    @Environment(SessionStore.self) private var session

    var body: some View {
        switch session.phase {
        case .loading:
            ProgressView("Loading…")
        case .signedOut:
            SignInView()
        case .signedIn:
            HomeView()
        }
    }
}
