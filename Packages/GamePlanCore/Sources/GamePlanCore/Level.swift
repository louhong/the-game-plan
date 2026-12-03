import Foundation

/// The five difficulty levels. Each level starts from an age band.
public enum Level: Int, CaseIterable, Codable, Comparable, Sendable {
    case l1 = 1, l2, l3, l4, l5

    public static func < (lhs: Level, rhs: Level) -> Bool { lhs.rawValue < rhs.rawValue }

    public var label: String { "L\(rawValue)" }

    /// The age band this level is made for.
    public var ageLabel: String {
        switch self {
        case .l1: return "8–9"
        case .l2: return "10–11"
        case .l3: return "12–13"
        case .l4: return "14–17"
        case .l5: return "Adult"
        }
    }

    /// The starting level for a player. `nil` age means an adult player.
    /// Players younger than 8 start at L1.
    public static func starting(forAge age: Int?) -> Level {
        guard let age else { return .l5 }
        switch age {
        case ..<10: return .l1
        case 10...11: return .l2
        case 12...13: return .l3
        case 14...17: return .l4
        default: return .l5
        }
    }

    /// Approximate age from a birth year. We store only the birth year
    /// (not a full birthday), so this can be one year high.
    public static func age(birthYear: Int, currentYear: Int) -> Int {
        max(0, currentYear - birthYear)
    }
}

/// Each level has three steps. Auto-adjust moves one step at a time.
public enum Step: Int, CaseIterable, Codable, Comparable, Sendable {
    case low = 0, mid, high

    public static func < (lhs: Step, rhs: Step) -> Bool { lhs.rawValue < rhs.rawValue }

    public var label: String {
        switch self {
        case .low: return "low"
        case .mid: return "mid"
        case .high: return "high"
        }
    }
}

/// A level plus a step, for example L2-mid.
public struct SkillPosition: Equatable, Codable, Sendable {
    public var level: Level
    public var step: Step

    public static let minOrdinal = 0
    public static let maxOrdinal = Level.allCases.count * Step.allCases.count - 1 // 14

    public init(level: Level, step: Step) {
        self.level = level
        self.step = step
    }

    /// 0 = L1-low, 14 = L5-high.
    public var ordinal: Int { (level.rawValue - 1) * 3 + step.rawValue }

    /// Builds a position from an ordinal. Values out of range are clamped.
    public init(ordinal: Int) {
        let clamped = min(max(ordinal, Self.minOrdinal), Self.maxOrdinal)
        self.level = Level(rawValue: clamped / 3 + 1) ?? .l1
        self.step = Step(rawValue: clamped % 3) ?? .low
    }

    public var label: String { "\(level.label)-\(step.label)" }
}
