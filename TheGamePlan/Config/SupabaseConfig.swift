import Foundation

/// Paste your Supabase values here (see docs/SUPABASE_SETUP.md).
///
/// The publishable (anon) key is made to be inside apps. It is safe to
/// commit, because row level security in the database protects the data.
/// Never put the secret / service_role key in the app.
enum SupabaseConfig {
    static let url = URL(string: "https://YOUR-PROJECT-ID.supabase.co")!
    static let publishableKey = "YOUR-PUBLISHABLE-KEY"

    static var isConfigured: Bool {
        !url.absoluteString.contains("YOUR-PROJECT-ID") && publishableKey != "YOUR-PUBLISHABLE-KEY"
    }
}
