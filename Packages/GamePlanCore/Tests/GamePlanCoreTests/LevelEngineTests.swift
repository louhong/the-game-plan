import XCTest
@testable import GamePlanCore

final class LevelEngineTests: XCTestCase {

    func testStartingLevelByAge() {
        XCTAssertEqual(Level.starting(forAge: 7), .l1)
        XCTAssertEqual(Level.starting(forAge: 8), .l1)
        XCTAssertEqual(Level.starting(forAge: 9), .l1)
        XCTAssertEqual(Level.starting(forAge: 10), .l2)
        XCTAssertEqual(Level.starting(forAge: 13), .l3)
        XCTAssertEqual(Level.starting(forAge: 14), .l4)
        XCTAssertEqual(Level.starting(forAge: 17), .l4)
        XCTAssertEqual(Level.starting(forAge: 18), .l5)
        XCTAssertEqual(Level.starting(forAge: nil), .l5)
    }

    func testOrdinalRoundTrip() {
        for ordinal in SkillPosition.minOrdinal...SkillPosition.maxOrdinal {
            XCTAssertEqual(SkillPosition(ordinal: ordinal).ordinal, ordinal)
        }
        XCTAssertEqual(SkillPosition(ordinal: -5).label, "L1-low")
        XCTAssertEqual(SkillPosition(ordinal: 99).label, "L5-high")
    }

    func testThreeGoodMovesUpOneStep() {
        var skill = PlayerSkill(anchor: .l2)
        XCTAssertEqual(LevelEngine.record(.good, into: &skill), .none)
        XCTAssertEqual(LevelEngine.record(.good, into: &skill), .none)
        XCTAssertEqual(LevelEngine.record(.good, into: &skill), .movedUp)
        XCTAssertEqual(skill.position.label, "L2-mid")
        XCTAssertEqual(skill.streakGood, 0)
    }

    func testBadResultResetsGoodStreak() {
        var skill = PlayerSkill(anchor: .l2)
        LevelEngine.record(.good, into: &skill)
        LevelEngine.record(.good, into: &skill)
        LevelEngine.record(.bad, into: &skill)
        LevelEngine.record(.good, into: &skill)
        XCTAssertEqual(skill.position.label, "L2-low")
        XCTAssertEqual(skill.streakGood, 1)
    }

    func testNeutralKeepsStreak() {
        var skill = PlayerSkill(anchor: .l3)
        LevelEngine.record(.good, into: &skill)
        LevelEngine.record(.neutral, into: &skill)
        LevelEngine.record(.good, into: &skill)
        XCTAssertEqual(LevelEngine.record(.good, into: &skill), .movedUp)
    }

    func testThreeBadMovesDownAcrossLevel() {
        var skill = PlayerSkill(anchor: .l3) // L3-low
        for _ in 0..<3 { LevelEngine.record(.bad, into: &skill) }
        XCTAssertEqual(skill.position.label, "L2-high")
    }

    func testCannotGoMoreThanOneLevelAboveAnchor() {
        var skill = PlayerSkill(anchor: .l1)
        var moves = 0
        for _ in 0..<60 {
            if LevelEngine.record(.good, into: &skill) == .movedUp { moves += 1 }
        }
        XCTAssertEqual(skill.position.label, "L2-high")
        XCTAssertEqual(moves, 5)
    }

    func testCannotGoMoreThanOneLevelBelowAnchor() {
        var skill = PlayerSkill(anchor: .l4)
        for _ in 0..<60 { LevelEngine.record(.bad, into: &skill) }
        XCTAssertEqual(skill.position.label, "L3-low")
    }

    func testFloorAtL1() {
        var skill = PlayerSkill(anchor: .l1)
        for _ in 0..<3 {
            LevelEngine.record(.bad, into: &skill)
        }
        XCTAssertEqual(skill.position.label, "L1-low")
    }

    func testParentSetMovesAnchor() {
        var skill = PlayerSkill(anchor: .l2)
        LevelEngine.parentSet(.l4, into: &skill)
        XCTAssertEqual(skill.anchor, .l4)
        XCTAssertEqual(skill.position.label, "L4-low")
        XCTAssertEqual(skill.allowedRange, 6...14)
    }

    func testGamesByPlayerCount() {
        XCTAssertEqual(GameID.available(forPlayerCount: 1), [.logicLock, .numberTarget, .patternMemory])
        XCTAssertEqual(GameID.available(forPlayerCount: 2).count, 5)
        XCTAssertEqual(GameID.available(forPlayerCount: 3).count, 6)
        XCTAssertEqual(GameID.available(forPlayerCount: 4).count, 6)
        XCTAssertTrue(GameID.available(forPlayerCount: 0).isEmpty)
        XCTAssertTrue(GameID.available(forPlayerCount: 5).isEmpty)
    }

    func testLogicLockGetsHarder() {
        let easy = LogicLockDifficulty.settings(for: SkillPosition(level: .l1, step: .low))
        let hard = LogicLockDifficulty.settings(for: SkillPosition(level: .l5, step: .high))
        XCTAssertEqual(easy.gridSize, 4)
        XCTAssertNil(easy.timeLimitSeconds)
        XCTAssertEqual(hard.gridSize, 6)
        XCTAssertEqual(hard.timeLimitSeconds, 60)
        XCTAssertLessThan(hard.clueFraction, easy.clueFraction)
    }
}
