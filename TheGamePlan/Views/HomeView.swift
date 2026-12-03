import GamePlanCore
import SwiftData
import SwiftUI

/// The household: 1 to 4 players, and the games they can play.
struct HomeView: View {
    @Environment(SessionStore.self) private var session
    @Environment(\.modelContext) private var context

    @Query(
        filter: #Predicate<LocalPlayer> { !$0.pendingDelete },
        sort: \LocalPlayer.sortOrder
    )
    private var players: [LocalPlayer]

    @State private var editing: LocalPlayer?
    @State private var isAdding = false
    @State private var showSettings = false
    @State private var syncError: String?

    private var canAddPlayer: Bool {
        players.count < HouseholdRules.maxPlayers && session.householdID != nil
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(players) { player in
                        Button { editing = player } label: { PlayerRow(player: player) }
                            .buttonStyle(.plain)
                    }
                    .onDelete(perform: removePlayers)

                    if canAddPlayer {
                        Button {
                            isAdding = true
                        } label: {
                            Label("Add player", systemImage: "plus.circle.fill")
                        }
                    }
                } header: {
                    Text("Players (\(players.count) of \(HouseholdRules.maxPlayers))")
                } footer: {
                    if players.isEmpty {
                        Text("Add 1 to 4 players. Each player gets a level from their age.")
                    }
                }

                if !players.isEmpty {
                    Section {
                        ForEach(GameID.available(forPlayerCount: players.count), id: \.self) { game in
                            VStack(alignment: .leading, spacing: 2) {
                                Text(game.title).font(.headline)
                                Text(game.summary).font(.subheadline).foregroundStyle(.secondary)
                            }
                        }
                        Button {
                            // Game night flow comes in the next build step.
                        } label: {
                            Label("Start game night (coming next)", systemImage: "play.fill")
                        }
                        .disabled(true)
                    } header: {
                        Text(players.count == 1 ? "Solo puzzles" : "Games for \(players.count) players")
                    }
                }

                if let syncError {
                    Section { Text(syncError).font(.footnote).foregroundStyle(.orange) }
                }
            }
            .navigationTitle("The Game Plan")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showSettings = true } label: { Image(systemName: "gearshape") }
                        .accessibilityLabel("Settings")
                }
            }
            .refreshable { await sync() }
            .task(id: session.householdID) { await sync() }
            .sheet(isPresented: $isAdding) {
                if let householdID = session.householdID {
                    PlayerEditorView(mode: .add(householdID: householdID, sortOrder: nextSortOrder)) {
                        Task { await sync() }
                    }
                }
            }
            .sheet(item: $editing) { player in
                PlayerEditorView(mode: .edit(player)) {
                    Task { await sync() }
                }
            }
            .sheet(isPresented: $showSettings) {
                SettingsView()
            }
        }
    }

    private var nextSortOrder: Int {
        (players.map(\.sortOrder).max() ?? -1) + 1
    }

    private func removePlayers(at offsets: IndexSet) {
        for index in offsets {
            players[index].pendingDelete = true
        }
        try? context.save()
        Task { await sync() }
    }

    private func sync() async {
        guard let householdID = session.householdID else { return }
        do {
            try await PlayerSync(context: context).syncAll(householdID: householdID)
            syncError = nil
        } catch {
            syncError = "Saved on this phone. Will sync when online. (\(error.localizedDescription))"
        }
    }
}

struct PlayerRow: View {
    let player: LocalPlayer

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: player.avatar)
                .font(.title2)
                .frame(width: 44, height: 44)
                .background(Circle().fill(Color.accentColor.opacity(0.15)))
            VStack(alignment: .leading, spacing: 2) {
                Text(player.nickname).font(.headline)
                Text(player.isAdult ? "Adult" : "Born \(String(player.birthYear ?? 0))")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Text(player.skill.position.label)
                .font(.subheadline.monospaced())
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(Capsule().fill(Color.accentColor.opacity(0.15)))
        }
        .contentShape(Rectangle())
    }
}
