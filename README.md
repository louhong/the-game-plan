# The Game Plan

A family strategy game for iPhone. One adult account, 1 to 4 players, ages 8 to adult. Players pass one phone. Each player has their own level, so a kid and an adult can play the same game and both have a fair chance.

## What is in this first build

- Parent account: email or Sign in with Apple, with an adult confirmation.
- Household with 1 to 4 players (nickname, avatar, birth year only).
- Levels L1 to L5 by age, with 3 steps each. The app moves a player up or down one step after 3 good or 3 hard rounds in a row, at most one level away from the anchor level. A parent can set the level by hand.
- Game list by player count: 1 player gets solo puzzles; 2 adds bid and trust games; 3–4 gets all games.
- Offline first: players save on the phone (SwiftData), then sync to Supabase.
- Sign out and in-app account deletion.

Not built yet: the game night loop and the mini-games themselves.

## Project layout

```
TheGamePlan.xcodeproj        Xcode project (Xcode 16 or later)
TheGamePlan/                 App code (SwiftUI, iOS 17+)
  App/                       App entry and root view
  Config/SupabaseConfig.swift  Paste your Supabase URL and key here
  Models/                    SwiftData player + server row types
  Services/                  Supabase client, session, player sync
  Views/                     Sign in, home, player editor, settings
Packages/GamePlanCore/       Pure Swift logic: levels, level engine, game catalog (+ tests)
supabase/migrations/         Database tables, privacy rules, account deletion
docs/SUPABASE_SETUP.md       Step-by-step Supabase setup
```

## Get started

1. Follow `docs/SUPABASE_SETUP.md` (about 15 minutes).
2. Open `TheGamePlan.xcodeproj` in Xcode. Xcode downloads the Supabase package the first time.
3. Pick your Team under **Signing & Capabilities**.
4. Run on a simulator or your iPhone.

## Run the logic tests

```
cd Packages/GamePlanCore
swift test
```

Or open `Packages/GamePlanCore/Package.swift` in Xcode and press ⌘U.

## Rules for kid data

- Only an adult can own an account. Kids never sign in.
- For each player we store a nickname, an avatar and a birth year. No full birthday, photo or last name.
- Row level security makes sure each account sees only its own household.
