import Foundation
import SwiftUI
import Combine
import UIKit

// MARK: - App State
enum AppView {
    case onboarding
    case dashboard
    case workout
}

enum OnboardingStep: Int, CaseIterable {
    case welcome = 0
    case profile
    case goals
    case equipment
    case schedule
    case health // NEW: medications and health setup
    case complete
}

// MARK: - Main ViewModel
@MainActor
class AppViewModel: ObservableObject {
    // MARK: - Navigation
    @Published var currentView: AppView = .onboarding
    @Published var selectedTab: Int = 0
    @Published var onboardingStep: OnboardingStep = .welcome
    
    // MARK: - User Data
    @Published var profile: UserProfile = UserProfile()
    @Published var stats: UserStats = UserStats()
    @Published var achievements: [Achievement] = Achievement.allAchievements
    @Published var penalties: [Penalty] = []
    
    // MARK: - Daily Check-In (NEW)
    @Published var todaysCheckIn: DailyCheckIn?
    @Published var checkInHistory: [DailyCheckIn] = []
    
    // MARK: - Health Data (NEW)
    @Published var bloodTestResults: [BloodTestResult] = []
    @Published var medications: [UserMedication] = []
    @Published var healthDataSnapshot: HealthDataSnapshot?
    @Published var garminData: GarminData?
    @Published var appleHealthConnected: Bool = false
    @Published var garminConnected: Bool = false
    
    // MARK: - Gym Tracking (NEW)
    @Published var gymTracker: WeeklyGymTracker = WeeklyGymTracker(targetVisits: 2)
    
    // MARK: - Workout Data
    @Published var currentWorkout: Workout?
    @Published var workoutHistory: [Workout] = []
    
    /// The next workout the user will do. Generated once and persists across
    /// view transitions (Dashboard → Workout → back) so the user always sees
    /// the SAME preview until they explicitly regenerate or complete a workout.
    @Published var plannedWorkout: (exercises: [Exercise], equipment: Set<Equipment>)?
    /// Chosen session length in minutes, remembered per location.
    @Published var sessionMinutesByLocation: [String: Int] =
        (UserDefaults.standard.dictionary(forKey: AppViewModel.sessionMinutesKey) as? [String: Int]) ?? [:] {
        didSet { UserDefaults.standard.set(sessionMinutesByLocation, forKey: Self.sessionMinutesKey) }
    }
    private static let sessionMinutesKey = "fitnessprime.sessionMinutesByLocation"
    private static let preTravelLocationKey = "fitnessprime.preTravelLocation"

    var targetSessionMinutes: Int {
        get { sessionMinutesByLocation[profile.location.rawValue] ?? WorkoutTiming.defaultMinutes }
        set { sessionMinutesByLocation[profile.location.rawValue] = newValue }
    }

    /// Changes whenever anything that shapes the generated workout changes,
    /// so the dashboard knows its preview is stale.
    var workoutInputsKey: String {
        let equipment = profile.currentEquipment.map(\.rawValue).sorted().joined(separator: ",")
        return "\(profile.location.rawValue)|\(equipment)|\(targetSessionMinutes)|\(todaysIntensity.rawValue)|\(profile.fitnessLevel.rawValue)|\(todaysStrengthFocus?.rawValue ?? "")"
    }

    /// This week's runs and strength days, from the marathon plan or the base phase.
    var weekPlan: WeekPlan {
        WeeklyPlanner.plan(marathon: WeeklyPlanner.savedMarathonPlan())
    }

    /// What today's strength session should emphasise; nil on run and rest days.
    var todaysStrengthFocus: StrengthFocus? {
        weekPlan.day(on: Date())?.strength
    }

    private var workoutStartedAt: Date?
    private static let creditedGrialouKey = "fitnessprime.creditedGrialouSessions"

    @Published var activeExerciseIndex: Int = 0
    @Published var isResting: Bool = false
    @Published var restTimeRemaining: Int = 0
    @Published var restTimeTotal: Int = 60
    /// When the rest in progress ends.
    private(set) var restEndsAt: Date?
    @Published var exerciseTimer: Int = 0
    @Published var isTimerRunning: Bool = false
    
    // MARK: - Nutrition Data
    @Published var todaysNutrition: DailyNutrition = DailyNutrition()
    @Published var nutritionHistory: [DailyNutrition] = []
    
    // MARK: - Connected Apps
    @Published var connectedApps: [ConnectedApp] = [
        ConnectedApp(id: "appleHealth", name: "Apple Health", icon: "heart.fill", color: .red, isConnected: false),
        ConnectedApp(id: "oura", name: "Oura Ring", icon: "circle.circle.fill", color: .indigo, isConnected: false),
        ConnectedApp(id: "strava", name: "Strava", icon: "figure.run", color: .orange, isConnected: false),
        ConnectedApp(id: "garmin", name: "Garmin Connect", icon: "applewatch", color: .blue, isConnected: false),
    ]
    @Published var isSyncing: Bool = false
    @Published var syncingAppId: String?
    
    // MARK: - UI State
    @Published var showAchievementUnlock: Bool = false
    @Published var unlockedAchievement: Achievement?
    @Published var showVideoTutorial: Bool = false
    @Published var currentVideoExercise: Exercise?
    
    // MARK: - CloudKit
    @Published var cloudKitAvailable: Bool = false
    @Published var lastCloudSync: Date?
    @Published var cloudSyncError: String?
    
    // MARK: - Timers
    private var timerCancellable: AnyCancellable?
    private var restTimerCancellable: AnyCancellable?
    
    // MARK: - Persistence Keys
    private let profileKey = "userProfile"
    private let statsKey = "userStats"
    private let achievementsKey = "achievements"
    private let workoutHistoryKey = "workoutHistory"
    private let checkInHistoryKey = "checkInHistory"
    private let bloodTestsKey = "bloodTests"
    private let medicationsKey = "medications"
    private let gymTrackerKey = "gymTracker"
    
    // MARK: - Computed Properties
    
    var needsDailyCheckIn: Bool {
        guard let lastCheckIn = todaysCheckIn else { return true }
        return !Calendar.current.isDateInToday(lastCheckIn.date)
    }
    
    var currentWarnings: [String] {
        var warnings: [String] = []
        
        // Check-in based warnings
        if let checkIn = todaysCheckIn {
            if checkIn.feelingIll {
                warnings.append("You reported feeling ill. Consider resting today.")
            }
            if checkIn.anyPainOrDiscomfort, let areas = checkIn.painAreas {
                let areaList = areas.map { $0.rawValue }.joined(separator: ", ")
                warnings.append("Pain reported in: \(areaList). Avoid exercises that stress these areas.")
            }
            if checkIn.hoursSlept < 6 {
                warnings.append("Sleep debt detected (\(String(format: "%.1f", checkIn.hoursSlept)) hrs). Reduce intensity.")
            }
            if checkIn.alcoholConsumed, let drinks = checkIn.alcoholDrinks, drinks >= 3 {
                warnings.append("Alcohol affects recovery. Stay well hydrated today.")
            }
        }
        
        // Medication-based warnings
        for med in medications {
            let guidance = TrainingMethodology.MedicationConsiderations.exerciseGuidance(for: med.type)
            if guidance.hrZonesAffected {
                warnings.append("\(med.type.rawValue): Heart rate zones unreliable. Use perceived exertion.")
            }
        }
        
        // Gym tracker warning
        if !gymTracker.isOnTrack && gymTracker.remainingVisits > 0 {
            warnings.append("You're behind on gym visits this week. \(gymTracker.remainingVisits) more needed.")
        }
        
        // Health data warnings
        if let rhr = healthDataSnapshot?.restingHeartRate, rhr > 75 {
            warnings.append("Elevated resting HR (\(Int(rhr)) bpm). You may be stressed or fighting something off.")
        }
        
        if let bodyBattery = garminData?.bodyBattery, bodyBattery < 25 {
            warnings.append("Low Garmin Body Battery (\(bodyBattery)%). Recovery recommended.")
        }
        
        return warnings
    }
    
    // MARK: - Init
    init() {
        loadData()
        checkIfOnboardingComplete()
        checkWeekReset()
        
        // Auto-trigger HealthKit auth on first launch.
        // If user already granted/denied, this is a no-op (status determined).
        // If never asked, iOS shows the permission dialog.
        Task {
            await requestHealthAuthIfNeeded()
        }
    }
    
    /// Single entry point for HealthKit auth. Runs the iOS permission dialog
    /// only if the user has never been asked. Otherwise just refreshes data.
    /// Always syncs `appleHealthConnected` with the actual iOS-level state.
    @MainActor
    func requestHealthAuthIfNeeded() async {
        guard healthKit.isHealthKitAvailable else {
            appleHealthConnected = false
            return
        }
        
        if !healthKit.hasRequestedAuthorization() {
            // First time — show the iOS dialog
            let granted = await healthKit.requestAuthorization()
            appleHealthConnected = granted
            if granted {
                await refreshHealthData()
            }
        } else {
            // Already determined (either allowed or denied previously).
            // Try a fetch — if data comes back, we have read access.
            await healthKit.fetchAllData()
            healthDataSnapshot = healthKit.getHealthSnapshot()
            // We're "connected" if at least one read returned data
            appleHealthConnected = (healthKit.latestHRV != nil
                || healthKit.latestRestingHeartRate != nil
                || healthKit.latestSleepHours != nil
                || healthKit.latestWeight != nil
                || (healthKit.todaySteps ?? 0) > 0)
        }
    }
    
    // MARK: - Data Persistence (Local)
    func loadData() {
        // Profile
        if let data = UserDefaults.standard.data(forKey: profileKey),
           let saved = try? JSONDecoder().decode(UserProfile.self, from: data) {
            profile = saved
        }
        
        // Stats
        if let data = UserDefaults.standard.data(forKey: statsKey),
           let saved = try? JSONDecoder().decode(UserStats.self, from: data) {
            stats = saved
        }
        
        // Achievements
        if let data = UserDefaults.standard.data(forKey: achievementsKey),
           let saved = try? JSONDecoder().decode([Achievement].self, from: data) {
            achievements = saved
        }
        
        // Workout History
        if let data = UserDefaults.standard.data(forKey: workoutHistoryKey),
           let saved = try? JSONDecoder().decode([Workout].self, from: data) {
            workoutHistory = saved
        }
        
        // Check-in History
        if let data = UserDefaults.standard.data(forKey: checkInHistoryKey),
           let saved = try? JSONDecoder().decode([DailyCheckIn].self, from: data) {
            checkInHistory = saved
            // Find today's check-in
            todaysCheckIn = saved.first { Calendar.current.isDateInToday($0.date) }
        }
        
        // Blood Tests
        if let data = UserDefaults.standard.data(forKey: bloodTestsKey),
           let saved = try? JSONDecoder().decode([BloodTestResult].self, from: data) {
            bloodTestResults = saved
        }
        
        // Medications
        migrateBloodTestsIfNeeded()

        if let data = UserDefaults.standard.data(forKey: medicationsKey),
           let saved = try? JSONDecoder().decode([UserMedication].self, from: data) {
            medications = saved
        }
        
        // Gym Tracker
        if let data = UserDefaults.standard.data(forKey: gymTrackerKey),
           let saved = try? JSONDecoder().decode(WeeklyGymTracker.self, from: data) {
            gymTracker = saved
        }
    }
    
    func saveData() {
        // Save locally
        if let data = try? JSONEncoder().encode(profile) {
            UserDefaults.standard.set(data, forKey: profileKey)
        }
        if let data = try? JSONEncoder().encode(stats) {
            UserDefaults.standard.set(data, forKey: statsKey)
        }
        if let data = try? JSONEncoder().encode(achievements) {
            UserDefaults.standard.set(data, forKey: achievementsKey)
        }
        if let data = try? JSONEncoder().encode(workoutHistory) {
            UserDefaults.standard.set(data, forKey: workoutHistoryKey)
        }
        if let data = try? JSONEncoder().encode(checkInHistory) {
            UserDefaults.standard.set(data, forKey: checkInHistoryKey)
        }
        if let data = try? JSONEncoder().encode(bloodTestResults) {
            UserDefaults.standard.set(data, forKey: bloodTestsKey)
        }
        if let data = try? JSONEncoder().encode(medications) {
            UserDefaults.standard.set(data, forKey: medicationsKey)
        }
        if let data = try? JSONEncoder().encode(gymTracker) {
            UserDefaults.standard.set(data, forKey: gymTrackerKey)
        }
    }
    
    private func checkIfOnboardingComplete() {
        if profile.isComplete {
            currentView = .dashboard
        }
    }
    
    private func checkWeekReset() {
        let calendar = Calendar.current
        let now = Date()
        
        // If it's a new week (Sunday), reset the gym tracker
        if calendar.component(.weekday, from: now) == 1 {
            if !calendar.isDate(gymTracker.weekStartDate, equalTo: now, toGranularity: .weekOfYear) {
                gymTracker = WeeklyGymTracker(weekStartDate: now, targetVisits: gymTracker.targetVisits)
                saveData()
            }
        }
    }
    
    // MARK: - Daily Check-In
    func submitDailyCheckIn(_ checkIn: DailyCheckIn) {
        todaysCheckIn = checkIn
        
        // Remove old check-in for today if exists
        checkInHistory.removeAll { Calendar.current.isDateInToday($0.date) }
        checkInHistory.append(checkIn)
        
        // Keep only last 30 days
        let thirtyDaysAgo = Calendar.current.date(byAdding: .day, value: -30, to: Date())!
        checkInHistory.removeAll { $0.date < thirtyDaysAgo }

        syncLocationWithTravel(checkIn)
        saveData()
    }

    /// Travel is an ordinary location: a "travelling" check-in switches to the
    /// matching hotel location, and the first check-in back home restores the
    /// location that was active before the trip.
    private func syncLocationWithTravel(_ checkIn: DailyCheckIn) {
        let defaults = UserDefaults.standard
        if checkIn.isTraveling {
            if !profile.location.isHotel {
                defaults.set(profile.location.rawValue, forKey: Self.preTravelLocationKey)
                profile.location = checkIn.travelLocation?.workoutLocation ?? .hotelNoGym
            }
        } else if let saved = defaults.string(forKey: Self.preTravelLocationKey) {
            defaults.removeObject(forKey: Self.preTravelLocationKey)
            if profile.location.isHotel, let previous = WorkoutLocation(rawValue: saved) {
                profile.location = previous
            }
        }
    }
    
    // MARK: - Health Data Management
    func addBloodTestResult(_ result: BloodTestResult) {
        LabStore.shared.add([Self.labResult(from: result)])
        syncGuidanceMarkers()
    }

    private static func labResult(from result: BloodTestResult) -> LabResult {
        let test = LabCatalog.all.first { $0.markerName == result.marker.rawValue }
        return LabResult(key: test?.key ?? result.marker.rawValue.lowercased(),
                         name: test?.name ?? result.marker.rawValue,
                         value: result.value, unit: result.marker.unit, date: result.testDate, source: .manual)
    }

    /// One-time: copies results saved before the lab timeline existed into it.
    private func migrateBloodTestsIfNeeded() {
        let flag = "fitnessprime.labsMigrated"
        guard !UserDefaults.standard.bool(forKey: flag) else { return }
        UserDefaults.standard.set(true, forKey: flag)
        LabStore.shared.add(bloodTestResults.map(Self.labResult(from:)))
    }

    /// The training guidance reads the latest value of each marker it understands.
    /// This refreshes those from the full lab timeline.
    func syncGuidanceMarkers() {
        migrateBloodTestsIfNeeded()
        bloodTestResults = BloodMarker.allCases.compactMap { marker -> BloodTestResult? in
            guard let test = LabCatalog.all.first(where: { $0.markerName == marker.rawValue }),
                  let latest = LabStore.shared.results(forKey: test.key)
                    .last(where: { LabCatalog.sameUnit($0.unit, marker.unit) }) else { return nil }
            return BloodTestResult(marker: marker, value: latest.value, testDate: latest.date)
        }
        .sorted { $0.testDate > $1.testDate }
        saveData()
    }
    
    func addMedication(_ medication: UserMedication) {
        medications.append(medication)
        saveData()
    }
    
    func removeMedication(_ medication: UserMedication) {
        medications.removeAll { $0.id == medication.id }
        saveData()
    }
    
    // MARK: - Readiness Assessment (subjective + objective combined)

    /// Combines today's subjective check-in with objective HealthKit data
    /// to produce a comprehensive readiness assessment.
    /// Returns nil if no check-in has been done today.
    var todaysReadinessAssessment: ReadinessAssessment? {
        guard let checkIn = todaysCheckIn else { return nil }
        let oura = OuraService.shared
        return ReadinessAssessment(
            checkIn: checkIn,
            healthData: healthDataSnapshot,
            garminData: nil,
            ouraData: oura.useInReadiness ? oura.latestSnapshot : nil,
            bloodMarkers: bloodTestResults,
            medications: medications
        )
    }

    /// Today's recommended workout intensity, combining subjective + objective signals.
    /// Falls back to .moderate if no check-in exists yet.
    var todaysIntensity: WorkoutIntensityLevel {
        todaysReadinessAssessment?.overallReadiness ?? .moderate
    }

    // MARK: - HealthKit Integration
    private let healthKit = HealthKitManager.shared
    
    /// True if the user has been prompted for HealthKit access at least once
    /// (either allowed or denied). False only if never asked.
    var hasRequestedHealthAuth: Bool {
        healthKit.hasRequestedAuthorization()
    }
    
    /// Opens the iOS Health app. Used when the user needs to manage their
    /// per-data-type permissions (since iOS doesn't expose a deep-link to
    /// our app's specific permission page).
    func openHealthApp() {
        if let url = URL(string: "x-apple-health://"),
           UIApplication.shared.canOpenURL(url) {
            UIApplication.shared.open(url)
        }
    }
    
    func toggleAppleHealth() {
        if !appleHealthConnected {
            // Request authorization
            Task {
                let authorized = await healthKit.requestAuthorization()
                appleHealthConnected = authorized
                
                if authorized {
                    // Fetch real health data
                    await refreshHealthData()
                }
            }
        } else {
            appleHealthConnected = false
            healthDataSnapshot = nil
        }
    }
    
    func refreshHealthData() async {
        guard appleHealthConnected else { return }
        
        await healthKit.fetchAllData()
        healthDataSnapshot = healthKit.getHealthSnapshot()
    }
    
    // Call this to save a completed workout to Apple Health
    func saveWorkoutToHealthKit(workout: Workout) async {
        guard appleHealthConnected, let completedAt = workout.completedAt else { return }
        
        let startDate = completedAt.addingTimeInterval(-Double(workout.loggedMinutes * 60))
        let caloriesBurned = Double(workout.loggedMinutes) * 5.0 // Rough estimate: 5 cal/min
        
        _ = await healthKit.saveWorkout(
            activityType: .traditionalStrengthTraining,
            startDate: startDate,
            endDate: completedAt,
            totalEnergyBurned: caloriesBurned,
            metadata: ["WorkoutName": "FITNESS PRIME - \(workout.focus.rawValue)"]
        )
    }
    
    // MARK: - Strava

    func stravaTitle(for workout: Workout) -> String {
        if workout.exercises.first?.id.hasPrefix("grialou_") == true,
           let routine = workout.exercises.first?.description, !routine.isEmpty {
            return "\(routine) (strength)"
        }
        return "Strength workout"
    }

    /// One line per exercise, with the logged weights and reps where there are any.
    func stravaDescription(for workout: Workout) -> String {
        let finished = workout.completedAt ?? workout.date
        let entries = ExerciseLogStore.shared.entries.filter { abs($0.date.timeIntervalSince(finished)) < 1 }
        func number(_ value: Double) -> String {
            value == value.rounded() ? String(Int(value)) : String(format: "%.1f", value)
        }
        var lines = workout.exercises.map { exercise -> String in
            guard let entry = entries.first(where: { $0.exerciseId == exercise.logId }) else {
                return exercise.reps == "logged"
                    ? "\(exercise.name): \(exercise.sets) sets"
                    : "\(exercise.name): \(exercise.sets) x \(exercise.reps)"
            }
            let sets = entry.sets.map { set in
                set.weight > 0 ? "\(number(set.weight)) lb x \(set.reps)" : "\(set.reps)"
            }
            return "\(exercise.name): \(sets.joined(separator: ", "))"
        }
        if let effort = workout.effortRating, EffortRating.labels.indices.contains(effort - 1) {
            lines.append("Effort: \(EffortRating.labels[effort - 1])")
        }
        lines.append("Logged with FITNESS PRIME")
        return lines.joined(separator: "\n")
    }

    @discardableResult
    func postToStrava(_ workout: Workout) async -> Bool {
        let finished = workout.completedAt ?? workout.date
        return await StravaService.shared.upload(
            id: workout.id,
            name: stravaTitle(for: workout),
            start: finished.addingTimeInterval(-Double(workout.loggedMinutes * 60)),
            minutes: workout.loggedMinutes,
            description: stravaDescription(for: workout))
    }

    private func postToStravaIfOn(_ workout: Workout) {
        let strava = StravaService.shared
        guard strava.isConnected, strava.autoUpload else { return }
        Task { await postToStrava(workout) }
    }

    func toggleGarmin() {
        garminConnected.toggle()
        if garminConnected {
            // Simulate Garmin data
            garminData = GarminData(
                trainingStatus: .productive,
                trainingLoad: Double.random(in: 200...600),
                recoveryTime: Int.random(in: 12...48),
                bodyBattery: Int.random(in: 40...85),
                stressLevel: Int.random(in: 20...50)
            )
        } else {
            garminData = nil
        }
    }
    
    // MARK: - Onboarding
    func nextOnboardingStep() {
        if let nextStep = OnboardingStep(rawValue: onboardingStep.rawValue + 1) {
            withAnimation(.easeInOut(duration: 0.3)) {
                onboardingStep = nextStep
            }
        }
    }
    
    func previousOnboardingStep() {
        if let prevStep = OnboardingStep(rawValue: onboardingStep.rawValue - 1) {
            withAnimation(.easeInOut(duration: 0.3)) {
                onboardingStep = prevStep
            }
        }
    }
    
    func completeOnboarding() {
        saveData()
        withAnimation(.easeInOut(duration: 0.5)) {
            currentView = .dashboard
        }
    }
    
    // MARK: - XP System
    func addXP(_ amount: Int) {
        stats.xp += amount
        while stats.xp >= UserStats.xpForLevel(stats.level + 1) {
            stats.level += 1
        }
        saveData()
        checkAchievements()
    }
    
    func deductXP(_ amount: Int) {
        stats.xp = max(0, stats.xp - amount)
        saveData()
    }
    
    // MARK: - Achievements
    func checkAchievements() {
        for i in 0..<achievements.count {
            guard !achievements[i].unlocked else { continue }
            
            var shouldUnlock = false
            
            switch achievements[i].id {
            case "first_workout":
                shouldUnlock = stats.totalWorkouts >= 1
            case "week_streak_1":
                shouldUnlock = stats.currentStreak >= 7
            case "week_streak_4":
                shouldUnlock = stats.currentStreak >= 28
            case "early_bird":
                shouldUnlock = stats.morningWorkouts >= 5
            case "strength_10":
                shouldUnlock = stats.strengthWorkouts >= 10
            case "strength_50":
                shouldUnlock = stats.strengthWorkouts >= 50
            case "cardio_10":
                shouldUnlock = stats.cardioWorkouts >= 10
            case "flex_master":
                shouldUnlock = stats.flexibilityWorkouts >= 20
            case "variety":
                shouldUnlock = stats.uniqueExerciseIds.count >= 20
            case "nutrition_7":
                shouldUnlock = stats.mealLoggingStreak >= 7
            case "level_5":
                shouldUnlock = stats.level >= 5
            case "level_10":
                shouldUnlock = stats.level >= 10
            default:
                break
            }
            
            if shouldUnlock {
                unlockAchievement(at: i)
            }
        }
    }
    
    private func unlockAchievement(at index: Int) {
        achievements[index].unlocked = true
        achievements[index].unlockedAt = Date()
        
        if achievements[index].xpReward > 0 {
            addXP(achievements[index].xpReward)
        }
        
        unlockedAchievement = achievements[index]
        showAchievementUnlock = true
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) { [weak self] in
            self?.showAchievementUnlock = false
            self?.unlockedAchievement = nil
        }
        
        saveData()
    }
    
    // MARK: - Workout Generation (Enhanced with readiness)
    // Generate a preview of what workout will look like (without starting it)
    func getWorkoutPreview() -> (exercises: [Exercise], equipment: Set<Equipment>)? {
        let intensity = todaysIntensity
        if intensity == .restDay { return nil }
        
        let availableEquipment = getAvailableEquipment()
        let exercises = generateExercisesForIntensity(intensity, equipment: availableEquipment)
        
        // Get unique equipment from selected exercises
        let usedEquipment = Set(exercises.map { $0.equipment })
        
        return (exercises, usedEquipment)
    }
    
    /// Generate (or fetch existing) planned workout. Call this from Dashboard
    /// when it first appears or needs to display the upcoming workout.
    /// Does NOT regenerate if a plan already exists.
    func ensurePlannedWorkout() {
        if plannedWorkout == nil {
            plannedWorkout = getWorkoutPreview()
            print("DEBUG ensurePlannedWorkout: generated NEW plan with \(plannedWorkout?.exercises.count ?? 0) exercises")
        } else {
            print("DEBUG ensurePlannedWorkout: reusing existing plan with \(plannedWorkout?.exercises.count ?? 0) exercises")
        }
    }
    
    /// Explicitly regenerate the planned workout. User-initiated via the
    /// regenerate button on the dashboard.
    func regenerateWorkoutPlan() {
        plannedWorkout = getWorkoutPreview()
        print("DEBUG regenerateWorkoutPlan: rerolled with \(plannedWorkout?.exercises.count ?? 0) exercises")
    }
    
    /// Clear the planned workout so a fresh one is generated next time.
    /// Called automatically when a workout is completed.
    func clearPlannedWorkout() {
        plannedWorkout = nil
    }
    
    private func getAvailableEquipment() -> Set<Equipment> {
        // The current location is the only source of equipment (travel check-ins
        // switch the location itself). Bodyweight is always available.
        profile.currentEquipment.union([.bodyweight])
    }

    private func extendedDifficultyFilter(_ exercises: [Exercise], level: FitnessLevel, poolSize: Int) -> [Exercise] {
        // For beginners with a small pool, include intermediate exercises so equipment is well-used
        if level == .beginner && poolSize < 6 {
            return exercises.filter { $0.difficulty != .advanced }
        }
        return ExerciseDatabase.filterByDifficulty(exercises, level: level)
    }

    /// Picks the main exercises for a session of `targetSessionMinutes`.
    /// Readiness changes rest length (how hard it is), never the session length.
    private func generateExercisesForIntensity(_ intensity: WorkoutIntensityLevel, equipment: Set<Equipment>) -> [Exercise] {
        guard intensity != .restDay else { return [] }

        let totalMinutes = targetSessionMinutes
        let mobilitySeconds = WorkoutTiming.mobilitySeconds(
            itemCount: WorkoutTiming.warmupCount(age: profile.age, sessionMinutes: totalMinutes)
                + WorkoutTiming.cooldownCount(sessionMinutes: totalMinutes)
        )
        let targetSeconds = max(300, totalMinutes * 60 - mobilitySeconds)

        let ageMultiplier = TrainingMethodology.AgeOptimizedTraining.recoveryMultiplier(age: profile.age)
        let restMultiplier: Double
        switch intensity {
        case .recovery: restMultiplier = 1.5
        case .light: restMultiplier = 1.25
        case .moderate, .restDay: restMultiplier = 1.0
        case .full: restMultiplier = 0.9
        }
        let repStyle = currentRepStyle
        func prepared(_ exercise: Exercise) -> Exercise {
            RepScheme.apply(repStyle, to: exercise.with(
                restSeconds: Int(Double(exercise.restSeconds) * restMultiplier * ageMultiplier)))
        }

        // Pools: gear-specific exercises are preferred over bodyweight filler.
        let focus = profile.goals.randomElement() ?? .strength
        let wantsCardio = focus == .cardio || focus == .weightLoss || profile.goals.contains(.cardio)
        var equipmentPool: [Exercise] = []
        var bodyweightPool: [Exercise] = []

        for eq in equipment {
            let strength = ExerciseDatabase.strengthExercises[eq] ?? []
            let cardio = wantsCardio ? (ExerciseDatabase.cardioExercises[eq] ?? []) : []
            if eq == .bodyweight {
                bodyweightPool += ExerciseDatabase.filterByDifficulty(strength, level: profile.fitnessLevel) + cardio
            } else {
                let beginnerCount = strength.filter { $0.difficulty == .beginner }.count
                equipmentPool += extendedDifficultyFilter(strength, level: profile.fitnessLevel, poolSize: beginnerCount) + cardio
            }
        }
        let preferences = ExercisePreferenceStore.shared
        equipmentPool = equipmentPool
            .filter { ExerciseRequirements.isAvailable($0, with: equipment) && !preferences.isExcluded($0) }
            .shuffled()
        bodyweightPool = bodyweightPool.filter { !preferences.isExcluded($0) }.shuffled()

        // Order within each pool: the planned day's focus first, then exercises
        // marked "more often", then the rest; "less often" goes last.
        let dayFocus = todaysStrengthFocus
        func ordered(_ pool: [Exercise]) -> [Exercise] {
            pool.enumerated().sorted { a, b in
                let keyA = ((dayFocus?.matches(a.element) ?? true) ? 0 : 1, preferences.rank(a.element), a.offset)
                let keyB = ((dayFocus?.matches(b.element) ?? true) ? 0 : 1, preferences.rank(b.element), b.offset)
                return keyA < keyB
            }.map(\.element)
        }
        // Exercises whose main muscle is under half recovered are held back and
        // only used if the session can't be filled without them.
        let recovery = Dictionary(uniqueKeysWithValues: muscleStatuses().map { ($0.muscle, $0.recovery) })
        func isTired(_ exercise: Exercise) -> Bool {
            exercise.primaryMuscles.contains { (recovery[$0] ?? 1) < 0.5 }
        }
        let orderedEquipment = ordered(equipmentPool)
        let orderedBodyweight = ordered(bodyweightPool)
        let tiredPool = (orderedEquipment + orderedBodyweight).filter(isTired)
        equipmentPool = orderedEquipment.filter { !isTired($0) }
        bodyweightPool = orderedBodyweight.filter { !isTired($0) }
        let hasGear = !equipment.subtracting([.bodyweight]).isEmpty

        var selected: [Exercise] = []
        var usedIds = Set<String>()
        // With supersets on, paired exercises share their rest, so more work fits.
        let supersetsOn = SupersetPlanner.isEnabled
        func cost(_ exercise: Exercise) -> Int {
            WorkoutTiming.seconds(for: exercise, sharedRest: supersetsOn && SupersetPlanner.canSuperset(exercise))
        }
        var total: Int { selected.reduce(0) { $0 + cost($1) } }
        var isShort: Bool { total < targetSeconds - 90 }

        @discardableResult
        func tryAdd(_ candidate: Exercise) -> Bool {
            guard !usedIds.contains(candidate.id) else { return false }
            let exercise = prepared(candidate)
            let seconds = cost(exercise)
            let remaining = targetSeconds - total
            // Take it if it fits, or if we're clearly short and it won't badly overshoot.
            guard seconds <= remaining || (remaining > 120 && seconds <= remaining + 180) else { return false }
            selected.append(exercise)
            usedIds.insert(candidate.id)
            return true
        }

        // Bodyweight filler stays under 40% of the session while gear is available.
        func bodyweightCapReached() -> Bool {
            guard hasGear, !selected.isEmpty else { return false }
            let bodyweightCount = selected.filter { $0.equipment == .bodyweight }.count
            return Double(bodyweightCount) / Double(selected.count) >= 0.4
        }

        // 1. Gear exercises that add a new muscle group.
        var usedMuscles = Set<String>()
        for exercise in equipmentPool where total < targetSeconds {
            let muscles = Set(exercise.muscles)
            if (!muscles.isSubset(of: usedMuscles) || selected.count < 3), tryAdd(exercise) {
                usedMuscles.formUnion(muscles)
            }
        }
        // 2. Remaining gear exercises.
        for exercise in equipmentPool where total < targetSeconds { tryAdd(exercise) }
        // 3. Bodyweight filler, capped.
        for exercise in bodyweightPool where total < targetSeconds && !bodyweightCapReached() { tryAdd(exercise) }
        // 3b. Still short: allow muscles that are still recovering.
        for exercise in tiredPool where isShort { tryAdd(exercise) }

        // 4. Still short: add sets to what's already chosen (up to 5 per exercise)
        //    before padding with more bodyweight work.
        for _ in 0..<2 where isShort {
            for index in selected.indices where isShort {
                let exercise = selected[index]
                if exercise.category == .strength, exercise.sets < 5 {
                    selected[index] = exercise.with(sets: exercise.sets + 1)
                }
            }
        }
        // 5. Uncapped bodyweight filler.
        for exercise in bodyweightPool where isShort { tryAdd(exercise) }
        // 6. Last resort for very limited equipment: a second round of bodyweight moves.
        if isShort {
            let bodyweight = ExerciseDatabase.filterByDifficulty(
                ExerciseDatabase.strengthExercises[.bodyweight] ?? [], level: profile.fitnessLevel)
            for original in bodyweight.shuffled() where isShort && !preferences.isExcluded(original) {
                selected.append(prepared(original).with(idSuffix: "_r2", nameSuffix: " (Round 2)"))
            }
        }

        // Trim an overshoot by dropping sets from the longest exercises.
        while total > targetSeconds + 120,
              let index = selected.indices.filter({ selected[$0].sets > 2 }).max(by: { selected[$0].sets < selected[$1].sets }) {
            selected[index] = selected[index].with(sets: selected[index].sets - 1)
        }

        return supersetsOn ? SupersetPlanner.arrange(selected).exercises : selected
    }

    /// The rep range for the next catalog session; heavy sets are kept off easy days.
    var currentRepStyle: RepStyle? {
        let intensity = todaysIntensity
        return RepScheme.currentStyle(allowHeavy: intensity == .moderate || intensity == .full)
    }

    /// An exercise added by hand, set to today's rep range.
    func styledForToday(_ exercise: Exercise) -> Exercise {
        RepScheme.apply(currentRepStyle, to: exercise)
    }

    // MARK: - Muscle recovery and swaps

    /// How recovered each muscle group is, from logged sets, gym sessions and runs.
    func muscleStatuses() -> [MuscleStatus] {
        MuscleRecovery.statuses(
            loads: MuscleRecovery.loads(
                exerciseLog: ExerciseLogStore.shared.entries,
                grialouSessions: GrialouLogStore().sessions,
                externalWorkouts: healthKit.recentExternalWorkouts
            ),
            age: profile.age
        )
    }

    /// Exercises that train the same main muscle with the equipment at this
    /// location, sized like the one they would replace.
    func alternatives(for exercise: Exercise, avoiding current: [Exercise]) -> [Exercise] {
        let targets = Set(exercise.primaryMuscles)
        guard !targets.isEmpty, exercise.category == .strength else { return [] }
        let equipment = getAvailableEquipment()
        let used = Set(current.map(\.logId))
        let preferences = ExercisePreferenceStore.shared

        return equipment
            .flatMap { ExerciseDatabase.strengthExercises[$0] ?? [] }
            .filter { candidate in
                candidate.logId != exercise.logId
                    && !used.contains(candidate.logId)
                    && !preferences.isExcluded(candidate)
                    && ExerciseRequirements.isAvailable(candidate, with: equipment)
                    && !targets.isDisjoint(with: candidate.primaryMuscles)
                    && (profile.fitnessLevel != .beginner || candidate.difficulty != .advanced)
            }
            .sorted { a, b in
                (preferences.rank(a), a.equipment == exercise.equipment ? 0 : 1, a.name)
                    < (preferences.rank(b), b.equipment == exercise.equipment ? 0 : 1, b.name)
            }
            .map { candidate in
                // A weighted replacement for a weighted exercise keeps its rep range.
                let keepsReps = RepScheme.applies(to: exercise) && RepScheme.applies(to: candidate)
                return candidate.with(sets: exercise.sets, restSeconds: exercise.restSeconds,
                                      reps: keepsReps ? exercise.reps : nil)
            }
    }

    /// Replaces one main exercise in the workout in progress, keeping any superset it is part of.
    func swapExercise(_ old: Exercise, with replacement: Exercise) {
        guard var workout = currentWorkout,
              let index = workout.exercises.firstIndex(where: { $0.id == old.id }) else { return }
        workout.exercises[index] = replacement
        workout.supersets = workout.supersets?.map { pair in pair.map { $0 == old.id ? replacement.id : $0 } }
        currentWorkout = workout
    }

    /// The exercise done back to back with `exercise`, when `exercise` leads a superset.
    func supersetPartner(of exercise: Exercise) -> Exercise? {
        guard let workout = currentWorkout,
              let pair = workout.supersets?.first(where: { $0.first == exercise.id }), pair.count == 2 else { return nil }
        return workout.exercises.first { $0.id == pair[1] }
    }

    /// Rest after one set of `exercise`: none after the first half of a superset
    /// (it goes straight into the second), the longer of the two after the second.
    func restAfterSet(of exercise: Exercise) -> Int {
        guard let workout = currentWorkout,
              let pair = workout.supersets?.first(where: { $0.contains(exercise.id) }), pair.count == 2 else {
            return exercise.restSeconds
        }
        if pair[0] == exercise.id { return 0 }
        let lead = workout.exercises.first { $0.id == pair[0] }
        return max(lead?.restSeconds ?? 0, exercise.restSeconds)
    }

    /// Ticks off one set of an exercise in the workout in progress (used by the
    /// Apple Watch) and starts the rest that follows it.
    func completeSet(
        exerciseId: String,
        index: Int,
        weight: Double?,
        reps: Int?,
        tempoSeconds: Double? = nil,
        velocityLossPercent: Int? = nil,
        timeUnderTension: Int? = nil,
        estimatedRIR: Int? = nil
    ) {
        guard let exercise = currentWorkout?.exercises.first(where: { $0.id == exerciseId }),
              exercise.isLoggable else { return }
        let log = ExerciseLogStore.shared
        var sets = log.sets(for: exercise)
        guard sets.indices.contains(index), !sets[index].done else { return }
        if let reps { sets[index].reps = max(0, reps) }
        if let weight, exercise.usesWeight {
            sets[index].weight = max(0, weight)
            for later in sets.indices where later > index && !sets[later].done {
                sets[later].weight = sets[index].weight
            }
        }
        if let tempoSeconds { sets[index].tempoSeconds = tempoSeconds }
        if let velocityLossPercent { sets[index].velocityLossPercent = velocityLossPercent }
        if let timeUnderTension { sets[index].timeUnderTension = timeUnderTension }
        if let estimatedRIR, sets[index].rir == nil { sets[index].rir = estimatedRIR }
        sets[index].done = true
        log.update(sets, for: exercise)
        log.noteDone(exerciseId: exercise.id, setId: sets[index].id)

        let rest = restAfterSet(of: exercise)
        if index < sets.count - 1, rest > 0 {
            startRestTimer(seconds: rest)
        }
    }

    /// How many exercises the screen in front of the user covers: 2 for a superset.
    private var activeStepSize: Int {
        guard let all = currentWorkout?.allExercises, all.indices.contains(activeExerciseIndex) else { return 1 }
        return supersetPartner(of: all[activeExerciseIndex]) == nil ? 1 : 2
    }

    /// True when nothing follows what is on screen.
    var isOnLastStep: Bool {
        guard let all = currentWorkout?.allExercises else { return false }
        return activeExerciseIndex + activeStepSize >= all.count
    }

    /// Wraps main exercises with a warm-up and cool-down sized for the session.
    private func buildWorkout(main unarranged: [Exercise]) -> Workout {
        let arranged = SupersetPlanner.isEnabled
            ? SupersetPlanner.arrange(unarranged) : (exercises: unarranged, pairs: [])
        let main = arranged.exercises
        let minutes = targetSessionMinutes
        let equipment = getAvailableEquipment()
        let mobility = ExerciseDatabase.flexibilityExercises
            .filter { equipment.contains($0.equipment) }
            .shuffled()
        let warmupCount = WorkoutTiming.warmupCount(age: profile.age, sessionMinutes: minutes)
        let cooldownCount = WorkoutTiming.cooldownCount(sessionMinutes: minutes)

        var workout = Workout(
            id: UUID(),
            date: Date(),
            focus: profile.goals.randomElement() ?? .strength,
            warmup: Array(mobility.prefix(warmupCount)),
            exercises: main,
            cooldown: Array(mobility.dropFirst(warmupCount).prefix(cooldownCount)),
            estimatedDuration: estimatedSessionMinutes(main: main),
            completed: false,
            completedAt: nil
        )
        workout.supersets = arranged.pairs.isEmpty ? nil : arranged.pairs
        // Recorded only when the exercises really are in today's range (a saved
        // workout keeps the reps it was saved with).
        if let style = currentRepStyle,
           main.contains(where: { RepScheme.applies(to: $0) && $0.reps.hasPrefix(style.rangeText) }) {
            workout.repStyle = style
        }
        return workout
    }

    /// Whole-session estimate for a set of main exercises at the current length setting.
    func estimatedSessionMinutes(main: [Exercise]) -> Int {
        let pairedIds = SupersetPlanner.isEnabled
            ? Set(SupersetPlanner.arrange(main).pairs.flatMap { $0 }) : []
        return WorkoutTiming.sessionMinutes(main: main, age: profile.age,
                                            targetMinutes: targetSessionMinutes, pairedIds: pairedIds)
    }

    func generateWorkout() {
        let intensity = todaysIntensity
        guard intensity != .restDay else { return }
        currentWorkout = buildWorkout(
            main: generateExercisesForIntensity(intensity, equipment: getAvailableEquipment()))
        activeExerciseIndex = 0
        workoutStartedAt = Date()
    }
    
    // MARK: - Location Management
    func changeLocation(to location: WorkoutLocation) {
        profile.location = location
        saveData()
    }
    
    func updateLocationEquipment(_ location: WorkoutLocation, equipment: Set<Equipment>) {
        profile.updateEquipment(for: location, equipment: equipment)
        saveData()
    }
    
    // MARK: - Workout Control
    func startWorkout() {
        if currentWorkout == nil {
            generateWorkout()
        }
        currentView = .workout
    }
    
    /// Start a workout using exercises from the dashboard preview, so what
    /// you saw in the preview is exactly what you do. Avoids regenerating.
    func startWorkoutFromPreview(exercises previewExercises: [Exercise]) {
        guard todaysIntensity != .restDay else { return }
        currentWorkout = buildWorkout(main: previewExercises)
        activeExerciseIndex = 0
        workoutStartedAt = Date()
        currentView = .workout
    }
    
    func nextExercise() {
        guard let workout = currentWorkout else { return }
        let totalExercises = workout.allExercises.count
        
        if activeExerciseIndex + activeStepSize < totalExercises {
            activeExerciseIndex += activeStepSize
            let restTime = workout.allExercises[activeExerciseIndex].restSeconds
            if restTime > 0 {
                startRestTimer(seconds: restTime)
            }
        } else {
            completeWorkout()
        }
    }
    
    func previousExercise() {
        guard activeExerciseIndex > 0 else { return }
        // Step back over both halves of a superset.
        if activeExerciseIndex >= 2, let all = currentWorkout?.allExercises,
           supersetPartner(of: all[activeExerciseIndex - 2])?.id == all[activeExerciseIndex - 1].id {
            activeExerciseIndex -= 2
        } else {
            activeExerciseIndex -= 1
        }
    }
    
    func skipRest() {
        isResting = false
        restTimeRemaining = 0
        restEndsAt = nil
        restTimerCancellable?.cancel()
    }
    
    func completeWorkout(effort: Int? = nil) {
        guard var workout = currentWorkout else { return }
        
        let now = Date()
        let isMorning = Calendar.current.component(.hour, from: now) < 12
        
        // Mark workout as completed FIRST (before any other operations that could fail)
        workout.completed = true
        workout.completedAt = now
        workout.effortRating = effort
        if let started = workoutStartedAt {
            workout.actualMinutes = max(1, Int((now.timeIntervalSince(started) / 60).rounded()))
        }
        workoutStartedAt = nil
        ExerciseLogStore.shared.commitDraft(for: workout.exercises, date: now)
        RepScheme.didComplete(style: workout.repStyle)
        
        // Append to history IMMEDIATELY so it persists even if stats logic errors out
        workoutHistory.append(workout)
        
        // Save right away so we don't lose the log if anything below fails
        saveData()
        
        print("DEBUG completeWorkout: Logged workout '\(workout.focus.rawValue)' with \(workout.allExercises.count) exercises. History now has \(workoutHistory.count) total.")
        
        // Now update stats
        stats.totalWorkouts += 1
        stats.currentStreak += 1
        stats.longestStreak = max(stats.longestStreak, stats.currentStreak)
        stats.totalMinutes += workout.loggedMinutes
        stats.lastWorkoutDate = now
        
        switch workout.focus {
        case .strength, .muscle:
            stats.strengthWorkouts += 1
        case .cardio, .weightLoss:
            stats.cardioWorkouts += 1
        case .flexibility, .balance:
            stats.flexibilityWorkouts += 1
        }
        
        for exercise in workout.allExercises {
            stats.uniqueExerciseIds.insert(exercise.id)
        }
        
        if isMorning {
            stats.morningWorkouts += 1
        }
        
        // Log gym visit if at gym
        if profile.location == .gym {
            gymTracker.logGymVisit()
        }
        
        // XP based on intensity
        let baseXP = 50
        let intensityBonus: Int
        switch todaysIntensity {
        case .restDay: intensityBonus = 0
        case .recovery: intensityBonus = 10
        case .light: intensityBonus = 20
        case .moderate: intensityBonus = 30
        case .full: intensityBonus = 50
        }
        addXP(baseXP + intensityBonus + workout.exercises.count * 5)
        
        // Save to Apple Health if connected, unless the Apple Watch recorded
        // the session itself (its copy has measured heart rate and calories).
        let recordedOnWatch = WatchBridge.shared.workoutEnded(completed: true)
        if appleHealthConnected, !recordedOnWatch {
            Task {
                await saveWorkoutToHealthKit(workout: workout)
            }
        }
        postToStravaIfOn(workout)
        
        currentWorkout = nil
        activeExerciseIndex = 0
        stopTimers()
        clearPlannedWorkout()  // Clear so next dashboard view generates a fresh plan
        
        // Final save (in case stats updates need to persist)
        saveData()
        checkAchievements()
        
        withAnimation {
            currentView = .dashboard
        }
    }
    
    /// Gym routine sessions are logged in their own store. This gives each newly
    /// finished one the same credit as any other workout: history, minutes, XP,
    /// a gym visit and an Apple Health entry.
    func creditCompletedGrialouSessions() {
        let defaults = UserDefaults.standard
        let completed = GrialouLogStore().sessions.filter(\.completed)

        // First run: sessions from before this feature are not credited retroactively.
        guard let creditedIds = defaults.stringArray(forKey: Self.creditedGrialouKey) else {
            defaults.set(completed.map(\.id.uuidString), forKey: Self.creditedGrialouKey)
            return
        }
        let credited = Set(creditedIds)
        let fresh = completed.filter { !credited.contains($0.id.uuidString) }
        guard !fresh.isEmpty else { return }

        for session in fresh {
            let performed = session.exercises.filter { $0.completedSetsCount > 0 }
            let setCount = performed.reduce(0) { $0 + $1.completedSetsCount }
            guard setCount > 0 else { continue }
            let minutes = session.durationMinutes > 0 ? session.durationMinutes : setCount * 2
            let workout = Workout(
                id: session.id,
                date: session.date,
                focus: .strength,
                warmup: [],
                exercises: performed.map { logged in
                    Exercise(
                        id: "grialou_\(logged.exerciseId)", name: logged.exerciseName, muscles: [],
                        difficulty: .intermediate, videoURL: "", reps: "logged",
                        sets: logged.completedSetsCount, restSeconds: 0,
                        description: session.routineName, equipment: .machines,
                        category: .strength, durationSeconds: nil)
                },
                cooldown: [],
                estimatedDuration: minutes,
                completed: true,
                completedAt: session.date,
                actualMinutes: session.durationMinutes > 0 ? session.durationMinutes : nil
            )
            workoutHistory.append(workout)
            stats.totalWorkouts += 1
            stats.totalMinutes += minutes
            stats.strengthWorkouts += 1
            stats.lastWorkoutDate = max(stats.lastWorkoutDate ?? session.date, session.date)
            gymTracker.logGymVisit()
            addXP(80 + performed.count * 5)
            if appleHealthConnected {
                Task { await saveWorkoutToHealthKit(workout: workout) }
            }
            postToStravaIfOn(workout)
        }
        defaults.set(Array(credited.union(fresh.map(\.id.uuidString))), forKey: Self.creditedGrialouKey)
        saveData()
    }

    func cancelWorkout() {
        WatchBridge.shared.workoutEnded(completed: false)
        ExerciseLogStore.shared.discardDraft()
        workoutStartedAt = nil
        currentWorkout = nil
        activeExerciseIndex = 0
        stopTimers()
        currentView = .dashboard
    }
    
    // MARK: - Timers
    func startExerciseTimer(seconds: Int) {
        exerciseTimer = seconds
        isTimerRunning = true
        
        timerCancellable = Timer.publish(every: 1, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in
                guard let self = self else { return }
                if self.exerciseTimer > 0 {
                    self.exerciseTimer -= 1
                } else {
                    self.isTimerRunning = false
                    self.timerCancellable?.cancel()
                }
            }
    }
    
    func startRestTimer(seconds: Int) {
        restTimerCancellable?.cancel()
        restTimeTotal = max(1, seconds)
        restTimeRemaining = seconds
        restEndsAt = Date().addingTimeInterval(Double(seconds))
        isResting = true

        // Counted from the end time, so it stays right while the phone is locked.
        restTimerCancellable = Timer.publish(every: 0.5, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in
                guard let self, let end = self.restEndsAt else { return }
                let remaining = Int(end.timeIntervalSinceNow.rounded(.up))
                if remaining > 0 {
                    if remaining != self.restTimeRemaining { self.restTimeRemaining = remaining }
                } else {
                    self.restTimeRemaining = 0
                    self.isResting = false
                    self.restEndsAt = nil
                    self.restTimerCancellable?.cancel()
                }
            }
    }
    
    func adjustRestTimer(by delta: Int) {
        guard isResting else { return }
        let updated = max(0, restTimeRemaining + delta)
        if updated == 0 {
            skipRest()
            return
        }
        restTimeRemaining = updated
        restTimeTotal = max(restTimeTotal, updated)
        restEndsAt = Date().addingTimeInterval(Double(updated))
    }

    func stopTimers() {
        timerCancellable?.cancel()
        restTimerCancellable?.cancel()
        isTimerRunning = false
        isResting = false
        restEndsAt = nil
    }
    
    // MARK: - Nutrition
    /// Calorie and macro targets for a day, shaped by that day's planned run or strength session.
    func nutritionTargets(for date: Date = Date(), marathon: MarathonPlan? = WeeklyPlanner.savedMarathonPlan()) -> DayTargets {
        let day = WeeklyPlanner.plan(for: date, marathon: marathon).day(on: date)
        return NutritionTargets.compute(
            weightLb: healthKit.latestWeight ?? profile.weight,
            heightInches: profile.height,
            age: profile.age,
            day: day,
            strengthMinutes: targetSessionMinutes,
            settings: NutritionStore.shared.settings
        )
    }

    /// Call after a food is logged: awards XP and keeps the logging streak honest.
    func didLogFood() {
        stats.mealLoggingStreak = NutritionStore.shared.streakDays
        addXP(5)
    }

    // MARK: - App Sync
    func syncApp(_ appId: String) {
        isSyncing = true
        syncingAppId = appId
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in
            guard let self = self else { return }
            
            if let index = self.connectedApps.firstIndex(where: { $0.id == appId }) {
                self.connectedApps[index].isConnected = true
                self.connectedApps[index].lastSync = Date()
            }
            
            self.isSyncing = false
            self.syncingAppId = nil
            self.checkAchievements()
        }
    }
    
    func disconnectApp(_ appId: String) {
        if let index = connectedApps.firstIndex(where: { $0.id == appId }) {
            connectedApps[index].isConnected = false
            connectedApps[index].lastSync = nil
        }
    }
    
    // MARK: - Video
    func showVideo(for exercise: Exercise) {
        // Always use YouTube search URL so we don't rely on hardcoded video IDs
        // (some of which are dead links). Search always returns current videos.
        currentVideoExercise = exercise
        showVideoTutorial = true
    }
    
    // MARK: - Gym Tracker
    func updateGymTarget(_ target: Int) {
        gymTracker.targetVisits = max(2, min(4, target))
        saveData()
    }
    
    // MARK: - Reset
    func resetAllData() {
        profile = UserProfile()
        stats = UserStats()
        achievements = Achievement.allAchievements
        workoutHistory = []
        nutritionHistory = []
        penalties = []
        todaysNutrition = DailyNutrition()
        checkInHistory = []
        todaysCheckIn = nil
        bloodTestResults = []
        medications = []
        gymTracker = WeeklyGymTracker(targetVisits: 2)
        NutritionStore.shared.resetAll()
        LabStore.shared.resetAll()
        SavedWorkoutStore.shared.resetAll()
        RepScheme.reset()
        StravaService.shared.resetAll()
        OuraService.shared.resetAll()
        
        UserDefaults.standard.removeObject(forKey: profileKey)
        UserDefaults.standard.removeObject(forKey: statsKey)
        UserDefaults.standard.removeObject(forKey: achievementsKey)
        UserDefaults.standard.removeObject(forKey: workoutHistoryKey)
        UserDefaults.standard.removeObject(forKey: checkInHistoryKey)
        UserDefaults.standard.removeObject(forKey: bloodTestsKey)
        UserDefaults.standard.removeObject(forKey: medicationsKey)
        UserDefaults.standard.removeObject(forKey: gymTrackerKey)
        
        onboardingStep = .welcome
        currentView = .onboarding
    }
}
