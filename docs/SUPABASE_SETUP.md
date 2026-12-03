# Supabase setup (about 15 minutes)

You do these steps one time. Menu names in the Supabase dashboard can change a little. Look for the closest match.

## 1. Make the project

1. Go to [supabase.com](https://supabase.com) and sign in (GitHub login works).
2. Click **New project**.
   - Name: `the-game-plan`
   - Database password: make a strong one and save it in your password manager.
   - Region: **West US (North California)**, closest to the Bay Area.
3. Wait 1–2 minutes for the project to start.

## 2. Make the tables

1. Open **SQL Editor** in the left menu.
2. Click **New query**.
3. Copy all of `supabase/migrations/0001_init.sql` into the editor.
4. Click **Run**. You should see "Success. No rows returned."
5. Open **Table Editor**. You should see 5 tables: `profiles`, `households`, `players`, `game_nights`, `round_results`. Each has a lock icon (row level security is on).

## 3. Turn on email sign-in

1. Open **Authentication → Sign In / Providers**.
2. **Email** is on by default. Keep it on.
3. For easy testing, you can turn off **Confirm email** for now. Turn it back on before release.

## 4. Turn on Sign in with Apple

You need a paid Apple Developer account for this step.

1. In the [Apple Developer portal](https://developer.apple.com/account/resources/identifiers/list), open your App ID (bundle ID, for example `com.louhong.thegameplan`). Turn on **Sign in with Apple**. Save.
   - Xcode can also make the App ID for you when you add the capability (step 6).
2. In Supabase, open **Authentication → Sign In / Providers → Apple**.
3. Turn it on.
4. In **Client IDs**, enter your bundle ID: `com.louhong.thegameplan`.
5. Leave the secret key and OAuth fields empty. A native-only app does not need them.
6. Save.

## 5. Copy the keys into the app

1. Open **Project Settings → API Keys** (or **Settings → API**).
2. Copy the **Project URL** (`https://xxxx.supabase.co`).
3. Copy the **publishable** key (`sb_publishable_...`). Older projects call it the **anon** key.
4. In Xcode, open `TheGamePlan/Config/SupabaseConfig.swift` and paste both values.

The publishable key is safe in the app. Row level security protects the data. **Never** put the `secret` or `service_role` key in the app.

## 6. Set up signing in Xcode

1. Open `TheGamePlan.xcodeproj`.
2. Click the **TheGamePlan** target → **Signing & Capabilities**.
3. Pick your **Team**.
4. Change the **Bundle Identifier** if `com.louhong.thegameplan` is taken. If you change it, change the Client ID in step 4 to match.
5. **Sign in with Apple** is already in the capability list (from `TheGamePlan.entitlements`).

## 7. Test it

1. Run the app on a simulator or your phone.
2. Sign up with email and confirm you are an adult.
3. In Supabase **Table Editor → households**, you should see one new row for your account.
4. Add a player in the app. A new row appears in **players**.

## Before release (later)

- Turn **Confirm email** back on.
- Add revoking the Apple token on account delete. Apple asks for this when a user deletes an account that used Sign in with Apple.
- Write a privacy policy. It must say that you store a nickname and birth year for child players, with parent consent.
