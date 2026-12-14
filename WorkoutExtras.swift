import Foundation

// MARK: - Supersets

/// Pairs exercises to be done back to back with one rest per round.
enum SupersetPlanner {
    static let settingKey = "fitnessprime.supersets"

    static var isEnabled: Bool {
        UserDefaults.standard.bool(forKey: settingKey)
    }

    /// Rep-based strength work can be paired; timed holds, cardio and mobility can't.
    static func canSuperset(_ exercise: Exercise) -> Bool {
        exercise.isLoggable
    }

    /// Equipment you can't easily hold on to while you use something else.
    private static let stations: Set<Equipment> = [.machines, .cables, .barbell, .treadmill, .bike, .rower]

    private static let antagonists: [MuscleGroup: Set<MuscleGroup>] = [
        .chest: [.back],
        .back: [.chest, .shoulders],
        .shoulders: [.back],
        .biceps: [.triceps],
        .triceps: [.biceps],
        .quads: [.hamstrings],
        .hamstrings: [.quads],
    ]

    /// How well two exercises pair: 0 means don't. Opposing muscles are best,
    /// then upper with lower, then any two that don't share a main muscle.
    private static func score(_ a: Exercise, _ b: Exercise) -> Int {
        let musclesA = Set(a.primaryMuscles)
        let musclesB = Set(b.primaryMuscles)
        guard !musclesA.isEmpty, !musclesB.isEmpty, musclesA.isDisjoint(with: musclesB) else { return 0 }
        // Two different stations would mean holding two pieces of gym equipment at once.
        if stations.contains(a.equipment), stations.contains(b.equipment), a.equipment != b.equipment { return 0 }

        let opposing = musclesA.contains { (antagonists[$0] ?? []).isDisjoint(with: musclesB) == false }
        if opposing { return 3 }
        let lowerA = musclesA.contains(where: \.isLowerBody)
        let lowerB = musclesB.contains(where: \.isLowerBody)
        return lowerA != lowerB ? 2 : 1
    }

    /// The exercises reordered so each pair sits together, and the pairs' ids.
    /// The same list always gives the same pairs.
    static func arrange(_ exercises: [Exercise]) -> (exercises: [Exercise], pairs: [[String]]) {
        var remaining = exercises
        var ordered: [Exercise] = []
        var pairs: [[String]] = []

        while !remaining.isEmpty {
            let first = remaining.removeFirst()
            ordered.append(first)
            guard canSuperset(first) else { continue }

            var best: (index: Int, score: Int)?
            for (index, candidate) in remaining.enumerated() where canSuperset(candidate) {
                let value = score(first, candidate)
                if value > (best?.score ?? 0) { best = (index, value) }
            }
            if let best {
                let partner = remaining.remove(at: best.index)
                ordered.append(partner)
                pairs.append([first.id, partner.id])
            }
        }
        return (ordered, pairs)
    }
}

// MARK: - Saved workouts

struct SavedWorkout: Codable, Identifiable {
    var id = UUID()
    var name: String
    var exercises: [Exercise]
    var savedAt = Date()
    var lastUsed: Date?

    var equipment: Set<Equipment> { Set(exercises.map(\.equipment)) }
}

final class SavedWorkoutStore: ObservableObject {
    static let shared = SavedWorkoutStore()

    @Published private(set) var workouts: [SavedWorkout] = []
    private let storageKey = "fitnessprime.savedWorkouts"

    private init() {
        if let data = UserDefaults.standard.data(forKey: storageKey),
           let saved = try? JSONDecoder().decode([SavedWorkout].self, from: data) {
            workouts = saved
        }
    }

    /// Saves under `name`, replacing a saved workout that already has that name.
    func save(name: String, exercises: [Exercise]) {
        let cleanName = name.trimmingCharacters(in: .whitespaces)
        guard !cleanName.isEmpty, !exercises.isEmpty else { return }
        if let index = workouts.firstIndex(where: { $0.name.caseInsensitiveCompare(cleanName) == .orderedSame }) {
            workouts[index].exercises = exercises
            workouts[index].savedAt = Date()
        } else {
            workouts.insert(SavedWorkout(name: cleanName, exercises: exercises), at: 0)
        }
        persist()
    }

    func markUsed(_ workout: SavedWorkout) {
        guard let index = workouts.firstIndex(where: { $0.id == workout.id }) else { return }
        workouts[index].lastUsed = Date()
        persist()
    }

    func delete(_ workout: SavedWorkout) {
        workouts.removeAll { $0.id == workout.id }
        persist()
    }

    func resetAll() {
        workouts = []
        persist()
    }

    private func persist() {
        if let data = try? JSONEncoder().encode(workouts) {
            UserDefaults.standard.set(data, forKey: storageKey)
        }
    }
}
