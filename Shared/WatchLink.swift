import Foundation

// What the iPhone and the Apple Watch say to each other during a workout.
// This file is compiled into both apps.

struct WatchSet: Codable, Equatable {
    var weight: Double
    var reps: Int
    var done: Bool
    /// Reps in reserve, 0 to 4 (4 means "4 or more").
    var rir: Int?
    var tempoSeconds: Double? = nil
    var velocityLossPercent: Int? = nil
    var timeUnderTension: Int? = nil
}

struct WatchExercise: Codable, Equatable, Identifiable {
    var id: String
    var name: String
    /// "3 sets × 6-8" or "60s".
    var detail: String
    var cue: String
    /// False for warm-up and cool-down items, which have nothing to log.
    var loggable: Bool
    var usesWeight: Bool
    var sets: [WatchSet]
    /// Seconds of rest after each set; 0 for the first half of a superset.
    var restAfterSet: Int
}

struct WatchWorkoutState: Codable, Equatable {
    var active = false
    var phase = ""
    var step = 0
    var stepCount = 0
    /// One exercise, or two when they are done as a superset.
    var exercises: [WatchExercise] = []
    var restEndsAt: Date?
    var isLastStep = false
    /// How the last workout ended, so the watch knows whether to keep its recording.
    var endedCompleted = false

    static let key = "state"

    var encoded: [String: Any] {
        guard let data = try? JSONEncoder().encode(self) else { return [:] }
        return [Self.key: data]
    }

    static func decode(_ message: [String: Any]) -> WatchWorkoutState? {
        guard let data = message[key] as? Data else { return nil }
        return try? JSONDecoder().decode(WatchWorkoutState.self, from: data)
    }
}

enum WatchCommand: String {
    case requestState, setDone, reserve, skipRest, next, previous, finish
    case recordingStarted, recordingEnded

    static let key = "cmd"
}
