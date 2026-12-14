import Foundation

// MARK: - Set Logging for Generated Workouts

struct LoggedSet: Codable, Identifiable, Equatable {
    var id = UUID()
    var weight: Double   // pounds; 0 when the exercise isn't weighted
    var reps: Int
    var done = false
    /// Reps in reserve: how many more the lifter could have done. 4 means "4 or more".
    var rir: Int? = nil
    /// Average seconds per rep (from Tempo Pacer or Apple Watch IMU).
    var tempoSeconds: Double? = nil
    /// Percentage drop in concentric peak velocity across the set (VBT / Calibrex fatigue metric).
    var velocityLossPercent: Int? = nil
    /// Total set Time Under Tension in seconds.
    var timeUnderTension: Int? = nil
}

struct ExerciseLogEntry: Codable, Identifiable {
    var id = UUID()
    let exerciseId: String
    let date: Date
    let sets: [LoggedSet]

    /// The heaviest completed set, with the most reps at that weight.
    var topSet: LoggedSet? {
        sets.max { ($0.weight, $0.reps) < ($1.weight, $1.reps) }
    }
}

extension Exercise {
    /// Rep-based strength work gets a set-by-set log; timed holds, cardio and mobility don't.
    var isLoggable: Bool { category == .strength && durationSeconds == nil }

    /// Whether the load is a number worth recording (bands, TRX and bodyweight aren't).
    var usesWeight: Bool {
        switch equipment {
        case .dumbbells, .barbell, .kettlebells, .cables, .machines: return true
        default: return false
        }
    }

    /// Top of the prescribed rep range: "10-12 each" → 12, "10 each leg" → 10.
    var targetReps: Int {
        let numbers = reps.split(whereSeparator: { !$0.isNumber }).compactMap { Int($0) }
        return numbers.prefix(2).max() ?? 10
    }

    /// Log key shared by an exercise and its "Round 2" copy.
    var logId: String { id.hasSuffix("_r2") ? String(id.dropLast(3)) : id }
}

final class ExerciseLogStore: ObservableObject {
    static let shared = ExerciseLogStore()

    @Published private(set) var entries: [ExerciseLogEntry] = []
    /// Sets for the workout in progress, keyed by the workout's exercise id.
    @Published private var draft: [String: [LoggedSet]] = [:]

    private let storageKey = "fitnessprime.exerciseLog"

    private init() {
        if let data = UserDefaults.standard.data(forKey: storageKey),
           let saved = try? JSONDecoder().decode([ExerciseLogEntry].self, from: data) {
            entries = saved
        }
    }

    // MARK: History

    func lastEntry(for exercise: Exercise) -> ExerciseLogEntry? {
        entries.last { $0.exerciseId == exercise.logId }
    }

    func personalBest(for exercise: Exercise) -> Double {
        entries.filter { $0.exerciseId == exercise.logId }
            .compactMap { $0.topSet?.weight }.max() ?? 0
    }

    /// Weight to try today, from the last session's top set and how hard it was.
    func suggestedWeight(for exercise: Exercise) -> Double? {
        guard exercise.usesWeight, let top = lastEntry(for: exercise)?.topSet,
              top.weight > 0, top.reps > 0 else { return nil }
        let target = exercise.targetReps

        // Same rep range as last time: step up or down (same rule as the gym routines).
        if abs(top.reps - target) <= 2 {
            var next = OneRepMax.nextSessionWeight(
                lastWeight: top.weight, lastReps: top.reps, targetReps: target) ?? top.weight
            if let reserve = top.rir {
                if reserve >= 4 { next = max(next, top.weight + 10) }
                if reserve == 0, top.reps <= target { next = min(next, top.weight) }
            }
            return next
        }

        // A different rep range: work out what the last set says about strength,
        // then pick the weight that leaves about two reps in reserve today.
        let effectiveReps = Double(top.reps + (top.rir ?? 2))
        let oneRepMax = top.weight * (1 + effectiveReps / 30)
        let weight = oneRepMax / (1 + Double(target + 2) / 30)
        return max(5, (weight / 5).rounded() * 5)
    }

    // MARK: Current workout

    func sets(for exercise: Exercise) -> [LoggedSet] {
        draft[exercise.id] ?? prefilledSets(for: exercise)
    }

    func update(_ sets: [LoggedSet], for exercise: Exercise) {
        draft[exercise.id] = sets
    }

    /// The set ticked off most recently, so the rest screen can ask how hard it was.
    @Published private(set) var lastDone: (exerciseId: String, setId: UUID)?

    func noteDone(exerciseId: String, setId: UUID) {
        lastDone = (exerciseId, setId)
    }

    func reserve(exerciseId: String, setId: UUID) -> Int? {
        draft[exerciseId]?.first { $0.id == setId }?.rir
    }

    func setReserve(_ rir: Int?, exerciseId: String, setId: UUID) {
        guard var sets = draft[exerciseId], let index = sets.firstIndex(where: { $0.id == setId }) else { return }
        sets[index].rir = rir
        draft[exerciseId] = sets
    }

    private func prefilledSets(for exercise: Exercise) -> [LoggedSet] {
        let weight = suggestedWeight(for: exercise) ?? lastEntry(for: exercise)?.topSet?.weight ?? 0
        return (0..<exercise.sets).map { _ in LoggedSet(weight: weight, reps: exercise.targetReps) }
    }

    /// Saves the completed sets of the finished workout and clears the draft.
    func commitDraft(for exercises: [Exercise], date: Date = Date()) {
        for exercise in exercises {
            let done = (draft[exercise.id] ?? []).filter(\.done)
            guard !done.isEmpty else { continue }
            entries.append(ExerciseLogEntry(exerciseId: exercise.logId, date: date, sets: done))
        }
        draft = [:]
        lastDone = nil
        if let data = try? JSONEncoder().encode(entries) {
            UserDefaults.standard.set(data, forKey: storageKey)
        }
    }

    func discardDraft() {
        draft = [:]
        lastDone = nil
    }
}
