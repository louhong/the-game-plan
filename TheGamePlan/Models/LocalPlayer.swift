import Foundation
import SwiftData
import GamePlanCore

/// A player saved on the phone. The server copy is `PlayerDTO`.
/// We save on the phone first, then sync, so game night works offline.
@Model
final class LocalPlayer {
    @Attribute(.unique) var id: UUID
    var householdID: UUID
    var nickname: String
    var avatar: String
    /// `nil` means an adult player. We store only the year, not a birthday.
    var birthYear: Int?
    var anchorLevel: Int
    var level: Int
    var step: Int
    var streakGood: Int
    var streakBad: Int
    var sortOrder: Int
    var updatedAt: Date
    /// True when the phone has changes the server does not have yet.
    var needsSync: Bool
    /// True when the player was removed on the phone but not yet on the server.
    var pendingDelete: Bool

    init(
        id: UUID = UUID(),
        householdID: UUID,
        nickname: String,
        avatar: String,
        birthYear: Int?,
        sortOrder: Int
    ) {
        let age = birthYear.map { Level.age(birthYear: $0, currentYear: Calendar.current.component(.year, from: .now)) }
        let skill = PlayerSkill(anchor: Level.starting(forAge: age))
        self.id = id
        self.householdID = householdID
        self.nickname = nickname
        self.avatar = avatar
        self.birthYear = birthYear
        self.anchorLevel = skill.anchor.rawValue
        self.level = skill.position.level.rawValue
        self.step = skill.position.step.rawValue
        self.streakGood = skill.streakGood
        self.streakBad = skill.streakBad
        self.sortOrder = sortOrder
        self.updatedAt = .now
        self.needsSync = true
        self.pendingDelete = false
    }

    var isAdult: Bool { birthYear == nil }

    /// The skill state in the form the level engine uses.
    var skill: PlayerSkill {
        get {
            PlayerSkill(
                anchor: Level(rawValue: anchorLevel) ?? .l1,
                position: SkillPosition(
                    level: Level(rawValue: level) ?? .l1,
                    step: Step(rawValue: step) ?? .low
                ),
                streakGood: streakGood,
                streakBad: streakBad
            )
        }
        set {
            anchorLevel = newValue.anchor.rawValue
            level = newValue.position.level.rawValue
            step = newValue.position.step.rawValue
            streakGood = newValue.streakGood
            streakBad = newValue.streakBad
            markChanged()
        }
    }

    func markChanged() {
        updatedAt = .now
        needsSync = true
    }
}

extension LocalPlayer {
    convenience init(dto: PlayerDTO) {
        self.init(id: dto.id, householdID: dto.householdID, nickname: dto.nickname,
                  avatar: dto.avatar, birthYear: dto.birthYear, sortOrder: dto.sortOrder)
        apply(dto)
    }

    /// Copies server values onto the phone copy.
    func apply(_ dto: PlayerDTO) {
        householdID = dto.householdID
        nickname = dto.nickname
        avatar = dto.avatar
        birthYear = dto.birthYear
        anchorLevel = dto.anchorLevel
        level = dto.level
        step = dto.step
        streakGood = dto.streakGood
        streakBad = dto.streakBad
        sortOrder = dto.sortOrder
        updatedAt = dto.updatedAt ?? updatedAt
        needsSync = false
        pendingDelete = false
    }

    var dto: PlayerDTO {
        PlayerDTO(id: id, householdID: householdID, nickname: nickname, avatar: avatar,
                  birthYear: birthYear, anchorLevel: anchorLevel, level: level, step: step,
                  streakGood: streakGood, streakBad: streakBad, sortOrder: sortOrder,
                  updatedAt: nil)
    }
}
