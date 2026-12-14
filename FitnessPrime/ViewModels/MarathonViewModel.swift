import Foundation
import SwiftUI
import Combine
import HealthKit

@MainActor
class MarathonViewModel: ObservableObject {

    @Published var plan: MarathonPlan?
    @Published var isGenerating: Bool = false

    // Persistence key
    private let planKey = "fitnessprime.marathon.plan"

    init() {
        loadPlan()
        seedNYC2027IfNeeded()
    }

    /// One-time: once the previous race is over (or there is none), set up
    /// NYC Marathon 2027 using the runner's existing numbers.
    private func seedNYC2027IfNeeded() {
        let flag = "fitnessprime.marathon.seededNYC2027"
        guard !UserDefaults.standard.bool(forKey: flag) else { return }
        UserDefaults.standard.set(true, forKey: flag)
        guard plan == nil || isRaceOver else { return }

        var components = DateComponents()
        components.year = 2027
        components.month = 11
        components.day = 7
        components.hour = 9
        guard let raceDate = Calendar.current.date(from: components) else { return }

        let previous = plan
        generatePlan(
            race: MarathonRace(
                name: "NYC Marathon 2027",
                date: raceDate,
                targetFinishTime: previous?.race.targetFinishTime ?? 5 * 3600,
                lastMarathonTime: previous?.race.lastMarathonTime,
                lastMarathonDate: previous?.race.date
            ),
            startingState: previous?.startingState ?? PlanStartingState(
                startingWeeklyMiles: 10,
                startingLongestMiles: 5,
                startingIntervals: RunIntervalScheme(runSeconds: 60, walkSeconds: 30),
                longRunDay: .saturday
            )
        )
    }

    // MARK: - Plan Generation

    /// Generate a brand-new plan with given inputs and persist it.
    func generatePlan(race: MarathonRace, startingState: PlanStartingState) {
        isGenerating = true
        defer { isGenerating = false }
        plan = GallowayPlanGenerator.generate(race: race, startingState: startingState)
        savePlan()
    }

    // MARK: - Today / Week Access

    /// True once race day has fully passed.
    var isRaceOver: Bool {
        guard let race = plan?.race else { return false }
        return Calendar.current.startOfDay(for: Date()) > Calendar.current.startOfDay(for: race.date)
    }

    /// First day of the plan, when it hasn't started yet (race more than 24 weeks out).
    var upcomingStartDate: Date? {
        guard let first = plan?.trainingDays.first?.date else { return nil }
        return Calendar.current.startOfDay(for: first) > Calendar.current.startOfDay(for: Date()) ? first : nil
    }

    var todaysDay: TrainingDay? { plan?.todaysDay() }
    var currentWeekDays: [TrainingDay] { plan?.currentWeek() ?? [] }
    var weeklyAdherence: Double { plan?.recentAdherence() ?? 0 }

    // MARK: - Completion

    /// Mark today's run as completed manually
    func markTodayComplete(distance: Double? = nil, duration: TimeInterval? = nil) {
        guard var plan = plan, let today = plan.todaysDay() else { return }
        guard let index = plan.trainingDays.firstIndex(where: { $0.id == today.id }) else { return }
        plan.trainingDays[index].completed = true
        plan.trainingDays[index].completedDistance = distance ?? today.run.targetMiles
        plan.trainingDays[index].completedDuration = duration
        plan.trainingDays[index].completedAt = Date()
        self.plan = plan
        savePlan()
    }

    /// Auto-match today's planned run against an Apple Health workout.
    /// Looks for a running workout today within ±50% of the planned distance.
    /// Sets sourceWorkoutUUID so we know it was auto-matched.
    func autoMatchTodayFromHealthKit(workouts: [ExternalWorkout]) {
        guard var plan = plan, let today = plan.todaysDay() else { return }
        guard today.run.type != .rest, today.run.targetMiles > 0 else { return }
        guard let index = plan.trainingDays.firstIndex(where: { $0.id == today.id }) else { return }
        if plan.trainingDays[index].completed { return }  // Already marked

        let calendar = Calendar.current
        let startOfDay = calendar.startOfDay(for: Date())
        let endOfDay = calendar.date(byAdding: .day, value: 1, to: startOfDay) ?? Date()

        // Find running workout today (activityType is HKWorkoutActivityType from HealthKitManager)
        let todaysRuns = workouts.filter { wo in
            wo.activityType == .running &&
            wo.startDate >= startOfDay &&
            wo.startDate < endOfDay
        }

        guard let match = todaysRuns.first else { return }

        // Distance check: within 50% of plan. totalDistance is already in miles.
        let distanceMiles = match.totalDistance ?? 0
        guard distanceMiles >= today.run.targetMiles * 0.5 else { return }

        plan.trainingDays[index].completed = true
        plan.trainingDays[index].completedDistance = distanceMiles
        plan.trainingDays[index].completedDuration = match.duration
        plan.trainingDays[index].completedAt = match.endDate
        plan.trainingDays[index].sourceWorkoutUUID = match.id  // id: UUID, non-optional

        self.plan = plan
        savePlan()
    }

    // MARK: - Persistence

    private func savePlan() {
        guard let plan = plan else { return }
        if let data = try? JSONEncoder().encode(plan) {
            UserDefaults.standard.set(data, forKey: planKey)
        }
    }

    private func loadPlan() {
        guard let data = UserDefaults.standard.data(forKey: planKey),
              let loaded = try? JSONDecoder().decode(MarathonPlan.self, from: data) else {
            return
        }
        plan = loaded
    }

    /// Reset and regenerate from scratch with new inputs
    func resetPlan() {
        plan = nil
        UserDefaults.standard.removeObject(forKey: planKey)
    }
}
