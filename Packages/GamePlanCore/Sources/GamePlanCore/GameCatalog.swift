import Foundation

public enum HouseholdRules {
    public static let minPlayers = 1
    public static let maxPlayers = 4
}

/// All mini-games. The raw value is the ID we save on the server.
public enum GameID: String, CaseIterable, Codable, Sendable {
    case logicLock = "logic_lock"
    case numberTarget = "number_target"
    case patternMemory = "pattern_memory"
    case secretBid = "secret_bid"
    case trustOrBetray = "trust_or_betray"
    case hiddenSaboteur = "hidden_saboteur"

    public var title: String {
        switch self {
        case .logicLock: return "Logic Lock"
        case .numberTarget: return "Number Target"
        case .patternMemory: return "Pattern Memory"
        case .secretBid: return "Secret Bid"
        case .trustOrBetray: return "Trust or Betray"
        case .hiddenSaboteur: return "Hidden Saboteur"
        }
    }

    public var summary: String {
        switch self {
        case .logicLock: return "Solve a grid puzzle from clues."
        case .numberTarget: return "Use the numbers to hit the target."
        case .patternMemory: return "Repeat a pattern that grows."
        case .secretBid: return "Bid gems in secret for a prize."
        case .trustOrBetray: return "Share or steal. Choose in secret."
        case .hiddenSaboteur: return "One player knows a secret. Find them."
        }
    }

    public var minPlayers: Int {
        switch self {
        case .logicLock, .numberTarget, .patternMemory: return 1
        case .secretBid, .trustOrBetray: return 2
        case .hiddenSaboteur: return 3
        }
    }

    /// Solo puzzles use the player's level directly.
    /// People games (bids, trust) use the same rules for all players.
    public var usesPlayerLevel: Bool {
        switch self {
        case .logicLock, .numberTarget, .patternMemory: return true
        case .secretBid, .trustOrBetray, .hiddenSaboteur: return false
        }
    }

    /// 1 player: solo puzzles. 2 players: add bid and trust games.
    /// 3–4 players: all games.
    public static func available(forPlayerCount count: Int) -> [GameID] {
        guard (HouseholdRules.minPlayers...HouseholdRules.maxPlayers).contains(count) else { return [] }
        return allCases.filter { $0.minPlayers <= count }
    }
}

/// Example difficulty settings for Logic Lock.
public struct LogicLockDifficulty: Equatable, Sendable {
    public let gridSize: Int
    /// Fraction of cells given as clues (0...1). Fewer clues = harder.
    public let clueFraction: Double
    /// `nil` means no timer.
    public let timeLimitSeconds: Int?

    public static func settings(for position: SkillPosition) -> LogicLockDifficulty {
        let base: (size: Int, clues: Double, time: Int?)
        switch position.level {
        case .l1: base = (4, 0.75, nil)
        case .l2: base = (4, 0.60, nil)
        case .l3: base = (5, 0.60, 180)
        case .l4: base = (5, 0.50, 120)
        case .l5: base = (6, 0.45, 90)
        }
        let s = position.step.rawValue
        let clues = base.clues - 0.05 * Double(s)
        let time = base.time.map { $0 - 15 * s }
        return LogicLockDifficulty(gridSize: base.size, clueFraction: clues, timeLimitSeconds: time)
    }
}
