import Foundation
import SwiftData
import Supabase

/// Moves players between the phone (SwiftData) and Supabase.
/// Rule: a change on the phone that is not synced yet wins over the server copy.
@MainActor
struct PlayerSync {
    let context: ModelContext
    private let client = SupabaseService.client

    init(context: ModelContext) {
        self.context = context
    }

    /// Push first, then pull.
    func syncAll(householdID: UUID) async throws {
        try await push()
        try await pull(householdID: householdID)
    }

    func push() async throws {
        let dirty = try context.fetch(
            FetchDescriptor<LocalPlayer>(predicate: #Predicate<LocalPlayer> { $0.needsSync || $0.pendingDelete })
        )
        for player in dirty {
            if player.pendingDelete {
                try await client
                    .from("players")
                    .delete()
                    .eq("id", value: player.id.uuidString)
                    .execute()
                context.delete(player)
            } else {
                try await client
                    .from("players")
                    .upsert(player.dto)
                    .execute()
                player.needsSync = false
            }
        }
        try context.save()
    }

    func pull(householdID: UUID) async throws {
        let remote: [PlayerDTO] = try await client
            .from("players")
            .select()
            .eq("household_id", value: householdID.uuidString)
            .order("sort_order")
            .execute()
            .value

        let local = try context.fetch(FetchDescriptor<LocalPlayer>())
        var localByID = Dictionary(uniqueKeysWithValues: local.map { ($0.id, $0) })

        for dto in remote {
            if let existing = localByID.removeValue(forKey: dto.id) {
                if !existing.needsSync && !existing.pendingDelete {
                    existing.apply(dto)
                }
            } else {
                context.insert(LocalPlayer(dto: dto))
            }
        }

        // Players left here are not on the server. Remove them unless
        // they are new on this phone and not pushed yet.
        for leftover in localByID.values where !leftover.needsSync {
            context.delete(leftover)
        }
        try context.save()
    }
}
