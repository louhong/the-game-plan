import Foundation

// Shapes of the rows in the Supabase database.
// Column names match supabase/migrations/0001_init.sql.

struct PlayerDTO: Codable, Identifiable, Equatable {
    let id: UUID
    let householdID: UUID
    let nickname: String
    let avatar: String
    let birthYear: Int?
    let anchorLevel: Int
    let level: Int
    let step: Int
    let streakGood: Int
    let streakBad: Int
    let sortOrder: Int
    /// Set by the server. We send `nil`, and the server fills it in.
    let updatedAt: Date?

    enum CodingKeys: String, CodingKey {
        case id
        case householdID = "household_id"
        case nickname
        case avatar
        case birthYear = "birth_year"
        case anchorLevel = "anchor_level"
        case level
        case step
        case streakGood = "streak_good"
        case streakBad = "streak_bad"
        case sortOrder = "sort_order"
        case updatedAt = "updated_at"
    }

    // Leave out updated_at when we send, so the server trigger sets it.
    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id, forKey: .id)
        try c.encode(householdID, forKey: .householdID)
        try c.encode(nickname, forKey: .nickname)
        try c.encode(avatar, forKey: .avatar)
        try c.encode(birthYear, forKey: .birthYear) // encodes null for adults
        try c.encode(anchorLevel, forKey: .anchorLevel)
        try c.encode(level, forKey: .level)
        try c.encode(step, forKey: .step)
        try c.encode(streakGood, forKey: .streakGood)
        try c.encode(streakBad, forKey: .streakBad)
        try c.encode(sortOrder, forKey: .sortOrder)
    }
}

struct HouseholdDTO: Codable, Identifiable {
    let id: UUID
    let name: String
}

struct GameNightDTO: Codable, Identifiable {
    let id: UUID
    let householdID: UUID
    let playerIDs: [UUID]
    let startedAt: Date
    var endedAt: Date?
    var winnerPlayerID: UUID?

    enum CodingKeys: String, CodingKey {
        case id
        case householdID = "household_id"
        case playerIDs = "player_ids"
        case startedAt = "started_at"
        case endedAt = "ended_at"
        case winnerPlayerID = "winner_player_id"
    }
}

struct RoundResultDTO: Codable, Identifiable {
    let id: UUID
    let householdID: UUID
    let gameNightID: UUID
    let playerID: UUID
    /// A `GameID` raw value, for example "logic_lock".
    let gameID: String
    let level: Int
    let step: Int
    /// "good", "neutral" or "bad" (`Outcome` raw value).
    let outcome: String
    let score: Int
    let gemsDelta: Int

    enum CodingKeys: String, CodingKey {
        case id
        case householdID = "household_id"
        case gameNightID = "game_night_id"
        case playerID = "player_id"
        case gameID = "game_id"
        case level
        case step
        case outcome
        case score
        case gemsDelta = "gems_delta"
    }
}
