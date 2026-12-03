import Foundation

/// The result of one player's turn in a game.
public enum Outcome: String, Codable, Sendable {
    case good, neutral, bad
}

/// A player's skill state. This is what we save for each player.
public struct PlayerSkill: Equatable, Codable, Sendable {
    /// The center level. It is the age level, or the level a parent set.
    public var anchor: Level
    public var position: SkillPosition
    public var streakGood: Int
    public var streakBad: Int

    /// New players start at the low step of their anchor level.
    public init(anchor: Level) {
        self.anchor = anchor
        self.position = SkillPosition(level: anchor, step: .low)
        self.streakGood = 0
        self.streakBad = 0
    }

    public init(anchor: Level, position: SkillPosition, streakGood: Int = 0, streakBad: Int = 0) {
        self.anchor = anchor
        self.position = position
        self.streakGood = streakGood
        self.streakBad = streakBad
    }

    /// Auto-adjust can go one level below or one level above the anchor.
    /// Example: anchor L3 allows L2-low ... L4-high.
    public var allowedRange: ClosedRange<Int> {
        let lower = max(SkillPosition.minOrdinal, (anchor.rawValue - 2) * 3)
        let upper = min(SkillPosition.maxOrdinal, anchor.rawValue * 3 + 2)
        return lower...upper
    }
}

public enum LevelChange: Equatable, Sendable {
    case none
    case movedUp
    case movedDown
    /// The player earned a move, but is at the limit of the allowed range.
    case atLimit
}

/// Rules that move a player up or down.
/// - 3 good results in a row: up one step.
/// - 3 bad results in a row: down one step.
/// - A neutral result does not change the streaks.
public enum LevelEngine {
    public static let streakToMove = 3

    @discardableResult
    public static func record(_ outcome: Outcome, into skill: inout PlayerSkill) -> LevelChange {
        switch outcome {
        case .neutral:
            return .none
        case .good:
            skill.streakBad = 0
            skill.streakGood += 1
            guard skill.streakGood >= streakToMove else { return .none }
            skill.streakGood = 0
            return move(by: 1, &skill)
        case .bad:
            skill.streakGood = 0
            skill.streakBad += 1
            guard skill.streakBad >= streakToMove else { return .none }
            skill.streakBad = 0
            return move(by: -1, &skill)
        }
    }

    /// A parent sets the level manually. This also moves the anchor,
    /// so auto-adjust then works around the new level.
    public static func parentSet(_ level: Level, into skill: inout PlayerSkill) {
        skill.anchor = level
        skill.position = SkillPosition(level: level, step: .low)
        skill.streakGood = 0
        skill.streakBad = 0
    }

    private static func move(by delta: Int, _ skill: inout PlayerSkill) -> LevelChange {
        let target = skill.position.ordinal + delta
        guard skill.allowedRange.contains(target) else { return .atLimit }
        skill.position = SkillPosition(ordinal: target)
        return delta > 0 ? .movedUp : .movedDown
    }
}
