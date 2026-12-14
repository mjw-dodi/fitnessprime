//
//  GrialouWorkoutLog.swift
//  FitnessPrime
//
//  Tracks weight, reps, and notes for each set of each exercise.
//  Includes 1RM estimation (Epley formula) and progression suggestions.
//  Persists to UserDefaults.
//

import Foundation

// MARK: - 1RM Calculation (Epley Formula)

enum OneRepMax {
    /// Epley formula: 1RM = weight × (1 + reps/30)
    /// Standard in strength training research. Accurate for reps 1-10.
    /// Above 10 reps, accuracy degrades — returns nil.
    static func estimate(weight: Double, reps: Int) -> Double? {
        guard weight > 0, reps >= 1 else { return nil }
        guard reps <= 15 else { return nil } // Don't estimate from high-rep sets
        if reps == 1 { return weight }
        return weight * (1.0 + Double(reps) / 30.0)
    }
    
    /// Suggests next session's weight: add small increment if last session had
    /// reps in sweet spot. Returns nil if data insufficient.
    static func nextSessionWeight(lastWeight: Double, lastReps: Int, targetReps: Int = 10) -> Double? {
        guard lastWeight > 0, lastReps > 0 else { return nil }
        
        // If last session hit or exceeded target reps, suggest +5 lb
        if lastReps >= targetReps {
            return lastWeight + 5
        }
        // If significantly under target, suggest slight decrease
        if lastReps < targetReps - 3 {
            return max(lastWeight - 5, 5)
        }
        // Stay at current weight if close to target
        return lastWeight
    }
}

// MARK: - Logged Set (one set of one exercise)

struct GrialouLoggedSet: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var setNumber: Int
    var weight: Double            // in pounds; 0 for bodyweight
    var reps: Int
    var completed: Bool = false
    var notes: String = ""
    
    var displayWeight: String {
        if weight == 0 { return "BW" }
        return String(format: "%.0f lb", weight)
    }
    
    /// Estimated 1RM for this set (Epley). Nil if data insufficient.
    var estimated1RM: Double? {
        OneRepMax.estimate(weight: weight, reps: reps)
    }
}

// MARK: - Logged Exercise (all sets for one exercise in a session)

struct GrialouLoggedExercise: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var exerciseId: String        // matches GrialouExercise.id
    var exerciseName: String      // cached for display
    var sets: [GrialouLoggedSet]
    
    var completedSetsCount: Int {
        sets.filter { $0.completed }.count
    }
    
    var isFullyCompleted: Bool {
        !sets.isEmpty && sets.allSatisfy { $0.completed }
    }
    
    /// Max weight lifted in any set of this exercise
    var maxWeight: Double {
        sets.map { $0.weight }.max() ?? 0
    }
    
    /// Total volume (weight × reps summed across completed sets)
    var totalVolume: Double {
        sets.filter { $0.completed }
            .reduce(0) { $0 + ($1.weight * Double($1.reps)) }
    }
    
    /// Best estimated 1RM from any set in this exercise
    var best1RM: Double? {
        sets.compactMap { $0.estimated1RM }.max()
    }
}

// MARK: - Workout Session (one complete routine session on a date)

struct GrialouSession: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var routineId: String         // matches GrialouRoutine.id
    var routineName: String       // cached for display
    var date: Date
    var exercises: [GrialouLoggedExercise]
    var completed: Bool = false
    var durationMinutes: Int = 0
    var sessionNotes: String = ""
    
    var completedExerciseCount: Int {
        exercises.filter { $0.isFullyCompleted }.count
    }
    
    var totalSessionVolume: Double {
        exercises.reduce(0) { $0 + $1.totalVolume }
    }
    
    var progressPercentage: Double {
        guard !exercises.isEmpty else { return 0 }
        let totalSets = exercises.reduce(0) { $0 + $1.sets.count }
        let completedSets = exercises.reduce(0) { $0 + $1.completedSetsCount }
        guard totalSets > 0 else { return 0 }
        return Double(completedSets) / Double(totalSets)
    }
}

// MARK: - Factory: build an empty session from a routine template

extension GrialouSession {
    static func new(from routine: GrialouRoutine) -> GrialouSession {
        let exercises = routine.exercises.map { ex in
            let sets = (1...ex.recommendedSets).map { setNum in
                GrialouLoggedSet(setNumber: setNum, weight: 0, reps: 0)
            }
            return GrialouLoggedExercise(
                exerciseId: ex.id,
                exerciseName: ex.name,
                sets: sets
            )
        }
        return GrialouSession(
            routineId: routine.id,
            routineName: routine.name,
            date: Date(),
            exercises: exercises
        )
    }
}

// MARK: - Persistence Manager

final class GrialouLogStore: ObservableObject {
    @Published var sessions: [GrialouSession] = []
    
    private let storageKey = "grialou_sessions_v1"
    
    init() {
        loadSessions()
    }
    
    // MARK: - Session Operations
    
    func saveSession(_ session: GrialouSession) {
        if let index = sessions.firstIndex(where: { $0.id == session.id }) {
            sessions[index] = session
        } else {
            sessions.append(session)
        }
        persist()
    }
    
    func deleteSession(id: UUID) {
        sessions.removeAll { $0.id == id }
        persist()
    }
    
    func sessions(forRoutine routineId: String) -> [GrialouSession] {
        sessions
            .filter { $0.routineId == routineId }
            .sorted { $0.date > $1.date }
    }
    
    /// Most recent completed session for a routine
    func lastCompletedSession(forRoutine routineId: String) -> GrialouSession? {
        sessions
            .filter { $0.routineId == routineId && $0.completed }
            .max { $0.date < $1.date }
    }
    
    /// Last logged weight for a specific exercise (across any session)
    func lastWeight(forExercise exerciseId: String) -> Double? {
        let allCompletedSets = sessions
            .sorted { $0.date < $1.date }
            .flatMap { $0.exercises }
            .filter { $0.exerciseId == exerciseId }
            .flatMap { $0.sets }
            .filter { $0.completed && $0.weight > 0 }
        
        return allCompletedSets.last?.weight
    }
    
    /// Last logged reps for a specific exercise (across any session)
    func lastReps(forExercise exerciseId: String) -> Int? {
        let allCompletedSets = sessions
            .sorted { $0.date < $1.date }
            .flatMap { $0.exercises }
            .filter { $0.exerciseId == exerciseId }
            .flatMap { $0.sets }
            .filter { $0.completed && $0.reps > 0 }
        
        return allCompletedSets.last?.reps
    }
    
    /// Personal best raw weight for an exercise
    func personalBest(forExercise exerciseId: String) -> Double {
        let allCompletedSets = sessions
            .flatMap { $0.exercises }
            .filter { $0.exerciseId == exerciseId }
            .flatMap { $0.sets }
            .filter { $0.completed }
        
        return allCompletedSets.map { $0.weight }.max() ?? 0
    }
    
    /// Best estimated 1RM ever recorded for an exercise
    func best1RM(forExercise exerciseId: String) -> Double? {
        let allCompletedSets = sessions
            .flatMap { $0.exercises }
            .filter { $0.exerciseId == exerciseId }
            .flatMap { $0.sets }
            .filter { $0.completed }
        
        return allCompletedSets.compactMap { $0.estimated1RM }.max()
    }
    
    /// Suggested weight for next session of a given exercise
    func suggestedWeight(forExercise exerciseId: String) -> Double? {
        guard let lastW = lastWeight(forExercise: exerciseId),
              let lastR = lastReps(forExercise: exerciseId) else {
            return nil
        }
        return OneRepMax.nextSessionWeight(lastWeight: lastW, lastReps: lastR)
    }
    
    /// Historical 1RM trend for a specific exercise - one data point per completed session
    /// Returns array of (date, best1RM) sorted chronologically. Only includes sessions
    /// where this exercise had at least one completed set with positive weight.
    func oneRMTrend(forExercise exerciseId: String) -> [(date: Date, estimate: Double)] {
        sessions
            .filter { $0.completed }
            .compactMap { session -> (Date, Double)? in
                let matching = session.exercises.first { $0.exerciseId == exerciseId }
                guard let best = matching?.best1RM else { return nil }
                return (session.date, best)
            }
            .sorted { $0.0 < $1.0 }
    }
    
    // MARK: - Persistence
    
    private func persist() {
        do {
            let data = try JSONEncoder().encode(sessions)
            UserDefaults.standard.set(data, forKey: storageKey)
        } catch {
            print("GrialouLogStore: failed to save: \(error)")
        }
    }
    
    private func loadSessions() {
        guard let data = UserDefaults.standard.data(forKey: storageKey) else { return }
        do {
            sessions = try JSONDecoder().decode([GrialouSession].self, from: data)
        } catch {
            print("GrialouLogStore: failed to load: \(error)")
            sessions = []
        }
    }
}
