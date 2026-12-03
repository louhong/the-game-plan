import GamePlanCore
import SwiftData
import SwiftUI

/// Add or change one player. Only a nickname, an avatar and a birth year.
struct PlayerEditorView: View {
    enum Mode {
        case add(householdID: UUID, sortOrder: Int)
        case edit(LocalPlayer)
    }

    let mode: Mode
    var onSave: () -> Void

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @State private var nickname = ""
    @State private var avatar = "star.fill"
    @State private var isAdult = false
    @State private var birthYear = Calendar.current.component(.year, from: .now) - 8
    @State private var level: Level = .l1

    private static let avatars = [
        "star.fill", "bolt.fill", "flame.fill", "leaf.fill",
        "moon.fill", "crown.fill", "hare.fill", "tortoise.fill",
    ]
    private static let currentYear = Calendar.current.component(.year, from: .now)
    /// Ages 5 to 17. Players under 8 start at L1.
    private static let birthYears: [Int] = Array(((currentYear - 17)...(currentYear - 5)).reversed())

    private var isEditing: Bool {
        if case .edit = mode { return true } else { return false }
    }

    private var ageLevel: Level {
        let age = isAdult ? nil : Level.age(birthYear: birthYear, currentYear: Self.currentYear)
        return Level.starting(forAge: age)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Name") {
                    TextField("Nickname", text: $nickname)
                        .textInputAutocapitalization(.words)
                    Text("Use a first name or nickname only.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Section("Avatar") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 12) {
                        ForEach(Self.avatars, id: \.self) { symbol in
                            Image(systemName: symbol)
                                .font(.title2)
                                .frame(width: 52, height: 52)
                                .background(
                                    Circle().fill(symbol == avatar ? Color.accentColor.opacity(0.3) : Color.secondary.opacity(0.1))
                                )
                                .onTapGesture { avatar = symbol }
                                .accessibilityAddTraits(symbol == avatar ? .isSelected : [])
                        }
                    }
                    .padding(.vertical, 4)
                }

                Section("Age") {
                    Toggle("Adult (18+)", isOn: Binding(
                        get: { isAdult },
                        set: { isAdult = $0; level = ageLevel }
                    ))
                    if !isAdult {
                        Picker("Birth year", selection: Binding(
                            get: { birthYear },
                            set: { birthYear = $0; level = ageLevel }
                        )) {
                            ForEach(Self.birthYears, id: \.self) { year in
                                Text(String(year)).tag(year)
                            }
                        }
                    }
                }

                Section {
                    Picker("Level", selection: $level) {
                        ForEach(Level.allCases, id: \.self) { lvl in
                            Text("\(lvl.label) · ages \(lvl.ageLabel)").tag(lvl)
                        }
                    }
                } header: {
                    Text("Level")
                } footer: {
                    Text("Starts from age (\(ageLevel.label)). The app moves the level up or down one step after 3 good or 3 hard rounds in a row, up to one level from this setting.")
                }
            }
            .navigationTitle(isEditing ? "Edit player" : "New player")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                        .disabled(nickname.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .onAppear(perform: loadValues)
        }
    }

    private func loadValues() {
        switch mode {
        case .add:
            level = ageLevel
        case .edit(let player):
            nickname = player.nickname
            avatar = player.avatar
            isAdult = player.isAdult
            if let year = player.birthYear { birthYear = year }
            level = player.skill.anchor
        }
    }

    private func save() {
        let name = String(nickname.trimmingCharacters(in: .whitespaces).prefix(20))
        let year: Int? = isAdult ? nil : birthYear

        switch mode {
        case .add(let householdID, let sortOrder):
            let player = LocalPlayer(householdID: householdID, nickname: name, avatar: avatar,
                                     birthYear: year, sortOrder: sortOrder)
            if level != ageLevel {
                var skill = player.skill
                LevelEngine.parentSet(level, into: &skill)
                player.skill = skill
            }
            context.insert(player)

        case .edit(let player):
            player.nickname = name
            player.avatar = avatar
            player.birthYear = year
            if level != player.skill.anchor {
                var skill = player.skill
                LevelEngine.parentSet(level, into: &skill)
                player.skill = skill
            }
            player.markChanged()
        }

        try? context.save()
        onSave()
        dismiss()
    }
}
