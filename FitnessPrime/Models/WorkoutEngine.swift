import Foundation

// MARK: - Timing

/// The single source of truth for how long exercises and sessions take.
enum WorkoutTiming {
    static let lengthOptions = [20, 30, 45, 60]
    static let defaultMinutes = 45

    private static let workSecondsPerSet = 45
    private static let transitionSeconds = 15
    /// Average warm-up / cool-down item, including the move to the next one.
    private static let mobilityItemSeconds = 80

    /// `sharedRest` is for an exercise done as half of a superset: the pair
    /// rests once per round, so each half carries half the rest.
    static func seconds(for exercise: Exercise, sharedRest: Bool = false) -> Int {
        let work = exercise.durationSeconds ?? workSecondsPerSet
        let rest = sharedRest ? exercise.restSeconds / 2 : exercise.restSeconds
        return exercise.sets * work
            + max(0, exercise.sets - 1) * rest
            + transitionSeconds
    }

    static func seconds(for exercises: [Exercise], pairedIds: Set<String> = []) -> Int {
        exercises.reduce(0) { $0 + seconds(for: $1, sharedRest: pairedIds.contains($1.id)) }
    }

    static func warmupCount(age: Int, sessionMinutes: Int) -> Int {
        if sessionMinutes <= 20 { return 2 }
        return age >= 60 ? 5 : 3
    }

    static func cooldownCount(sessionMinutes: Int) -> Int {
        sessionMinutes <= 20 ? 2 : 3
    }

    static func mobilitySeconds(itemCount: Int) -> Int {
        itemCount * mobilityItemSeconds
    }

    /// Whole-session estimate: warm-up + main work + cool-down.
    static func sessionMinutes(main: [Exercise], age: Int, targetMinutes: Int, pairedIds: Set<String> = []) -> Int {
        let mobility = mobilitySeconds(
            itemCount: warmupCount(age: age, sessionMinutes: targetMinutes)
                + cooldownCount(sessionMinutes: targetMinutes)
        )
        return Int((Double(seconds(for: main, pairedIds: pairedIds) + mobility) / 60).rounded())
    }
}

// MARK: - Equipment

enum ExerciseRequirements {
    /// Equipment an exercise needs beyond its primary tag.
    private static let extra: [String: Set<Equipment>] = [
        "db1": [.bench],  // Dumbbell Bench Press
        "bb3": [.bench],  // Barbell Bench Press
    ]

    static func isAvailable(_ exercise: Exercise, with equipment: Set<Equipment>) -> Bool {
        let baseId = exercise.id.hasSuffix("_r2") ? String(exercise.id.dropLast(3)) : exercise.id
        return (extra[baseId] ?? []).isSubset(of: equipment)
    }
}

extension Exercise {
    func with(sets newSets: Int? = nil, restSeconds newRest: Int? = nil,
              idSuffix: String = "", nameSuffix: String = "", reps newReps: String? = nil) -> Exercise {
        Exercise(
            id: id + idSuffix,
            name: name + nameSuffix,
            muscles: muscles,
            difficulty: difficulty,
            videoURL: videoURL,
            reps: newReps ?? reps,
            sets: newSets ?? sets,
            restSeconds: newRest ?? restSeconds,
            description: description,
            equipment: equipment,
            category: category,
            durationSeconds: durationSeconds
        )
    }
}

extension TravelLocation {
    /// The workout location a check-in travel answer corresponds to.
    var workoutLocation: WorkoutLocation {
        switch self {
        case .hotelWithGym, .conference, .cruise: return .hotelWithGym
        case .hotelNoGym, .airbnb, .friendFamily, .camping, .other: return .hotelNoGym
        }
    }
}

// MARK: - Grialou Pairing

/// Combines the existing Grialou routines, unchanged, to reach a session length.
enum GrialouPairing {
    /// Preferred partners for each routine, in order.
    private static let partners: [String: [String]] = [
        "back": ["biceps", "forearms"],
        "biceps": ["back", "forearms"],
        "chest": ["triceps", "forearms"],
        "triceps": ["chest", "forearms"],
        "shoulders": ["traps", "forearms"],
        "traps": ["shoulders", "forearms"],
        "forearms": ["chest", "triceps"],
        "legs": [],
    ]
    private static let order = ["legs", "back", "chest", "shoulders", "traps", "triceps", "biceps", "forearms"]
    private static let toleranceMinutes = 4
    private static let separator = "+"

    /// The routine ids a logged session covered (one, or several for a combined session).
    static func routineIds(inSessionRoutineId id: String) -> [String] {
        id.components(separatedBy: separator)
    }

    /// `primary` plus as many partners as fit `targetMinutes`. `rotation` is every
    /// routine, least recently done first, used once the preferred partners run out.
    static func session(primary: GrialouRoutine, rotation: [GrialouRoutine], targetMinutes: Int) -> GrialouRoutine {
        var chosen = [primary]
        var minutes = primary.estimatedMinutes

        let preferred = (partners[primary.id] ?? []).compactMap { GrialouProgram.routine(id: $0) }
        for candidate in preferred + rotation {
            guard !chosen.contains(where: { $0.id == candidate.id }) else { continue }
            if minutes + candidate.estimatedMinutes <= targetMinutes + toleranceMinutes {
                chosen.append(candidate)
                minutes += candidate.estimatedMinutes
            }
        }

        guard chosen.count > 1 else { return primary }
        // Larger muscle groups first, so grip and arms aren't tired before the big lifts.
        chosen.sort { (order.firstIndex(of: $0.id) ?? order.count) < (order.firstIndex(of: $1.id) ?? order.count) }
        return GrialouRoutine(
            id: chosen.map(\.id).joined(separator: separator),
            name: chosen.map(\.name).joined(separator: " + "),
            emoji: chosen[0].emoji,
            summary: chosen.map(\.name).joined(separator: ", "),
            exercises: chosen.flatMap(\.exercises)
        )
    }
}
