import Foundation
import HealthKit

// MARK: - Muscle groups

enum MuscleGroup: String, CaseIterable, Identifiable, Codable {
    case chest, back, shoulders, biceps, triceps, forearms, core, quads, hamstrings, glutes, calves

    var id: String { rawValue }
    var title: String { rawValue.capitalized }

    var isLowerBody: Bool {
        switch self {
        case .quads, .hamstrings, .glutes, .calves: return true
        default: return false
        }
    }

    /// Hours for a fully worked muscle to recover, before the age adjustment.
    var recoveryHours: Double {
        switch self {
        case .chest, .back, .quads, .hamstrings, .glutes: return 72
        case .shoulders: return 60
        case .biceps, .triceps, .forearms, .core, .calves: return 48
        }
    }

    /// Muscle groups named by a catalog exercise's muscle label.
    static func groups(forLabel label: String) -> [MuscleGroup] {
        switch label.lowercased() {
        case "chest": return [.chest]
        case "back", "upper back", "lower back", "spine": return [.back]
        case "shoulders", "rear delts", "neck": return [.shoulders]
        case "biceps": return [.biceps]
        case "triceps": return [.triceps]
        case "arms": return [.biceps, .triceps]
        case "core", "obliques": return [.core]
        case "quads": return [.quads]
        case "hamstrings": return [.hamstrings]
        case "glutes", "hips", "hip flexors", "outer thigh", "it band": return [.glutes]
        case "legs": return [.quads, .glutes]
        case "calves", "ankles": return [.calves]
        default: return []
        }
    }
}

extension Exercise {
    /// The first listed muscle is treated as the prime mover.
    var primaryMuscles: [MuscleGroup] {
        muscles.first.map(MuscleGroup.groups(forLabel:)) ?? []
    }

    /// Every muscle group the exercise works, each with its share of a set.
    var muscleShares: [(muscle: MuscleGroup, share: Double)] {
        var shares: [MuscleGroup: Double] = [:]
        for (index, label) in muscles.enumerated() {
            for muscle in MuscleGroup.groups(forLabel: label) {
                shares[muscle] = max(shares[muscle] ?? 0, index == 0 ? 1.0 : 0.5)
            }
        }
        return shares.map { (muscle: $0.key, share: $0.value) }
    }
}

// MARK: - Recovery model

/// Work done by one muscle group on one occasion, in hard-set equivalents.
struct MuscleLoad {
    let date: Date
    let muscle: MuscleGroup
    let sets: Double
}

struct MuscleStatus: Identifiable {
    let muscle: MuscleGroup
    /// 0 = just trained hard, 1 = fully recovered.
    let recovery: Double
    let lastTrained: Date?

    var id: String { muscle.rawValue }
    var percent: Int { Int((recovery * 100).rounded()) }
}

enum MuscleRecovery {
    /// Hard sets in one day that leave a muscle group fully fatigued.
    private static let setsForFullFatigue = 9.0
    /// A mile of running, in set-equivalents for the legs.
    private static let setsPerRunMile = 0.9
    private static let resetsKey = "fitnessprime.muscleResets"

    /// Shares of a set for each Grialou exercise, by exercise id.
    private static func grialouShares(for exerciseId: String) -> [(MuscleGroup, Double)] {
        switch exerciseId {
        case "sh_03": return [(.shoulders, 1)]
        case "tr_01", "tr_02": return [(.back, 0.7), (.shoulders, 0.3)]
        case "tr_03": return [(.shoulders, 1), (.back, 0.5)]
        case "tx_01": return [(.triceps, 1), (.chest, 0.5)]
        case "tx_04", "tx_05": return [(.triceps, 1), (.chest, 0.3), (.shoulders, 0.3)]
        case "lg_05": return [(.quads, 1)]
        case "lg_06": return [(.hamstrings, 1)]
        case "lg_07": return [(.calves, 1)]
        default: break
        }
        switch exerciseId.prefix(3) {
        case "bk_": return [(.back, 1), (.biceps, 0.5)]
        case "bi_": return [(.biceps, 1), (.forearms, 0.3)]
        case "fa_": return [(.forearms, 1)]
        case "sh_": return [(.shoulders, 1), (.triceps, 0.5)]
        case "ch_": return [(.chest, 1), (.triceps, 0.5), (.shoulders, 0.5)]
        case "tx_": return [(.triceps, 1)]
        case "lg_": return [(.quads, 1), (.glutes, 0.7), (.hamstrings, 0.5)]
        default: return []
        }
    }

    /// Everything that has loaded the muscles recently: logged catalog sets,
    /// gym-routine sets and runs from Apple Health.
    static func loads(exerciseLog: [ExerciseLogEntry], grialouSessions: [GrialouSession],
                      externalWorkouts: [ExternalWorkout]) -> [MuscleLoad] {
        var result: [MuscleLoad] = []

        for entry in exerciseLog {
            guard let exercise = ExerciseCatalogIndex.exercise(id: entry.exerciseId) else { continue }
            let sets = Double(entry.sets.count)
            for (muscle, share) in exercise.muscleShares {
                result.append(MuscleLoad(date: entry.date, muscle: muscle, sets: sets * share))
            }
        }

        for session in grialouSessions {
            for exercise in session.exercises {
                let sets = Double(exercise.completedSetsCount)
                guard sets > 0 else { continue }
                for (muscle, share) in grialouShares(for: exercise.exerciseId) {
                    result.append(MuscleLoad(date: session.date, muscle: muscle, sets: sets * share))
                }
            }
        }

        for workout in externalWorkouts where workout.activityType == .running {
            let sets = (workout.totalDistance ?? 0) * setsPerRunMile
            guard sets > 0 else { continue }
            for muscle in [MuscleGroup.quads, .hamstrings, .calves] {
                result.append(MuscleLoad(date: workout.endDate, muscle: muscle, sets: sets))
            }
            result.append(MuscleLoad(date: workout.endDate, muscle: .glutes, sets: sets * 0.5))
        }
        return result
    }

    /// Recovery for every muscle group. Fatigue from each training day fades
    /// in a straight line over the muscle's recovery time, which is longer with age.
    static func statuses(loads: [MuscleLoad], age: Int, now: Date = Date(),
                         calendar: Calendar = .current) -> [MuscleStatus] {
        let ageMultiplier = TrainingMethodology.AgeOptimizedTraining.recoveryMultiplier(age: age)
        let resets = manualResets()

        return MuscleGroup.allCases.map { muscle in
            let window = muscle.recoveryHours * ageMultiplier
            let resetDate = resets[muscle.rawValue] ?? .distantPast
            let relevant = loads.filter { $0.muscle == muscle && $0.date > resetDate && $0.date <= now }

            // One fatigue figure per training day, capped at "fully fatigued".
            let byDay = Dictionary(grouping: relevant) { calendar.startOfDay(for: $0.date) }
            var remaining = 0.0
            for dayLoads in byDay.values {
                let sets = dayLoads.reduce(0) { $0 + $1.sets }
                let latest = dayLoads.map(\.date).max() ?? now
                let hours = now.timeIntervalSince(latest) / 3600
                let fatigue = min(1, sets / setsForFullFatigue)
                remaining += fatigue * max(0, 1 - hours / window)
            }
            return MuscleStatus(muscle: muscle, recovery: 1 - min(1, remaining),
                                lastTrained: relevant.map(\.date).max())
        }
    }

    // MARK: Manual override

    private static func manualResets() -> [String: Date] {
        let stored = UserDefaults.standard.dictionary(forKey: resetsKey) as? [String: Double] ?? [:]
        return stored.mapValues { Date(timeIntervalSince1970: $0) }
    }

    /// Treats the muscle as fully recovered from now on, ignoring earlier training.
    static func markRecovered(_ muscle: MuscleGroup) {
        var stored = UserDefaults.standard.dictionary(forKey: resetsKey) as? [String: Double] ?? [:]
        stored[muscle.rawValue] = Date().timeIntervalSince1970
        UserDefaults.standard.set(stored, forKey: resetsKey)
    }
}

// MARK: - Catalog lookup

enum ExerciseCatalogIndex {
    /// Every strength and cardio exercise in the catalog.
    static let all: [Exercise] =
        ExerciseDatabase.strengthExercises.values.flatMap { $0 } + ExerciseDatabase.cardioExercises.values.flatMap { $0 }

    private static let byId: [String: Exercise] =
        Dictionary(all.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })

    static func exercise(id: String) -> Exercise? { byId[id] }
}

// MARK: - Exercise preferences

enum ExercisePreference: String, Codable {
    case more, less, excluded
}

/// Which exercises to show more often, less often, or never.
final class ExercisePreferenceStore: ObservableObject {
    static let shared = ExercisePreferenceStore()

    @Published private(set) var preferences: [String: ExercisePreference] = [:]
    private let storageKey = "fitnessprime.exercisePreferences"

    private init() {
        let stored = UserDefaults.standard.dictionary(forKey: storageKey) as? [String: String] ?? [:]
        preferences = stored.compactMapValues(ExercisePreference.init(rawValue:))
    }

    func preference(for exercise: Exercise) -> ExercisePreference? {
        preferences[exercise.logId]
    }

    func isExcluded(_ exercise: Exercise) -> Bool {
        preferences[exercise.logId] == .excluded
    }

    /// Pass nil to go back to normal.
    func set(_ preference: ExercisePreference?, for exercise: Exercise) {
        preferences[exercise.logId] = preference
        UserDefaults.standard.set(preferences.mapValues(\.rawValue), forKey: storageKey)
    }

    /// 0 = show first, 2 = show last.
    func rank(_ exercise: Exercise) -> Int {
        switch preferences[exercise.logId] {
        case .more: return 0
        case .less: return 2
        default: return 1
        }
    }
}
