import Foundation
import SwiftUI
import Combine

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
    @Published var activeExerciseIndex: Int = 0
    @Published var isResting: Bool = false
    @Published var restTimeRemaining: Int = 0
    @Published var exerciseTimer: Int = 0
    @Published var isTimerRunning: Bool = false
    
    // MARK: - Nutrition Data
    @Published var todaysNutrition: DailyNutrition = DailyNutrition()
    @Published var nutritionHistory: [DailyNutrition] = []
    
    // MARK: - Connected Apps
    @Published var connectedApps: [ConnectedApp] = [
        ConnectedApp(id: "appleHealth", name: "Apple Health", icon: "heart.fill", color: .red, isConnected: false),
        ConnectedApp(id: "strava", name: "Strava", icon: "figure.run", color: .orange, isConnected: false),
        ConnectedApp(id: "garmin", name: "Garmin Connect", icon: "applewatch", color: .blue, isConnected: false),
    ]
    @Published var isSyncing: Bool = false
    @Published var syncingAppId: String?
    
    // MARK: - UI State
    @Published var showAchievementUnlock: Bool = false
    @Published var unlockedAchievement: Achievement?
    @Published var showVideoTutorial: Bool = false
    @Published var currentVideoURL: String?
    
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
        
        saveData()
    }
    
    // MARK: - Health Data Management
    func addBloodTestResult(_ result: BloodTestResult) {
        bloodTestResults.append(result)
        // Sort by date, newest first
        bloodTestResults.sort { $0.testDate > $1.testDate }
        // Keep only most recent per marker type
        var seen = Set<BloodMarker>()
        bloodTestResults = bloodTestResults.filter { result in
            if seen.contains(result.marker) {
                return false
            }
            seen.insert(result.marker)
            return true
        }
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
    
    // MARK: - HealthKit Integration
    private let healthKit = HealthKitManager.shared
    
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
        
        let startDate = completedAt.addingTimeInterval(-Double(workout.estimatedDuration * 60))
        let caloriesBurned = Double(workout.estimatedDuration) * 5.0 // Rough estimate: 5 cal/min
        
        _ = await healthKit.saveWorkout(
            activityType: .traditionalStrengthTraining,
            startDate: startDate,
            endDate: completedAt,
            totalEnergyBurned: caloriesBurned,
            metadata: ["WorkoutName": "FITNESS PRIME - \(workout.focus.rawValue)"]
        )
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
        let intensity = todaysCheckIn?.recommendedIntensity ?? .moderate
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
        let isTraveling = todaysCheckIn?.isTraveling ?? false
        let travelLocation = todaysCheckIn?.travelLocation
        
        var availableEquipment: Set<Equipment>
        var source: String
        
        if isTraveling {
            // Use travel location equipment
            if let travelEquipment = travelLocation?.equipmentAvailable, !travelEquipment.isEmpty {
                availableEquipment = Set(travelEquipment)
                source = "travel (\(travelLocation?.rawValue ?? "unknown"))"
            } else {
                // Default travel: bodyweight only
                availableEquipment = [.bodyweight]
                source = "travel (no location specified, bodyweight only)"
            }
        } else {
            // Use current location's custom equipment from profile.locationProfiles
            availableEquipment = profile.currentEquipment
            source = "location \(profile.location.rawValue)"
        }
        
        // Always include bodyweight as a fallback
        availableEquipment.insert(.bodyweight)
        
        print("DEBUG getAvailableEquipment: source=\(source), equipment=\(availableEquipment.map { $0.rawValue }.sorted())")
        
        return availableEquipment
    }
    
    private func extendedDifficultyFilter(_ exercises: [Exercise], level: FitnessLevel, poolSize: Int) -> [Exercise] {
        // For beginners with a small pool, include intermediate exercises so equipment is well-used
        if level == .beginner && poolSize < 6 {
            return exercises.filter { $0.difficulty != .advanced }
        }
        return ExerciseDatabase.filterByDifficulty(exercises, level: level)
    }

    private func generateExercisesForIntensity(_ intensity: WorkoutIntensityLevel, equipment: Set<Equipment>) -> [Exercise] {
        // =============================================================
        // Duration-driven exercise selection
        // Keeps adding exercises until target minutes reached.
        // Prefers equipment-specific exercises over bodyweight padding.
        // =============================================================
        
        // 1. Determine target duration for the MAIN workout (not including warmup/cooldown)
        let totalTargetMinutes: Int
        switch intensity {
        case .restDay:
            return []
        case .recovery:
            totalTargetMinutes = 20
        case .light:
            totalTargetMinutes = 30
        case .moderate:
            totalTargetMinutes = 40
        case .full:
            totalTargetMinutes = 50
        }
        
        let warmupMinutes = TrainingMethodology.AgeOptimizedTraining.warmupDuration(age: profile.age)
        let cooldownMinutes = 6
        let mainTargetMinutes = max(10, totalTargetMinutes - warmupMinutes - cooldownMinutes)
        let mainTargetSeconds = mainTargetMinutes * 60
        
        let ageMultiplier = TrainingMethodology.AgeOptimizedTraining.recoveryMultiplier(age: profile.age)
        let focus = profile.goals.randomElement() ?? .strength
        
        // 2. Rest multiplier based on intensity
        let restMultiplier: Double
        switch intensity {
        case .recovery: restMultiplier = 1.5
        case .light: restMultiplier = 1.25
        case .moderate: restMultiplier = 1.0
        case .full: restMultiplier = 0.9
        case .restDay: restMultiplier = 1.0
        }
        
        // 3. Build two separate pools: equipment-specific and bodyweight
        //    This lets us prefer equipment exercises over bodyweight padding
        var equipmentPool: [Exercise] = []
        var bodyweightPool: [Exercise] = []
        
        for eq in equipment {
            let strengthExercises = ExerciseDatabase.strengthExercises[eq] ?? []

            if eq == .bodyweight {
                let filtered = ExerciseDatabase.filterByDifficulty(strengthExercises, level: profile.fitnessLevel)
                bodyweightPool.append(contentsOf: filtered)
            } else {
                // Use extended filter: beginners get intermediate exercises when pool would otherwise be tiny
                let beginnerCount = strengthExercises.filter { $0.difficulty == .beginner }.count
                let filtered = extendedDifficultyFilter(strengthExercises, level: profile.fitnessLevel, poolSize: beginnerCount)
                equipmentPool.append(contentsOf: filtered)
            }
            
            // Add cardio if relevant to goals
            if focus == .cardio || focus == .weightLoss || profile.goals.contains(.cardio) {
                let cardio = ExerciseDatabase.cardioExercises[eq] ?? []
                if eq == .bodyweight {
                    bodyweightPool.append(contentsOf: cardio)
                } else {
                    equipmentPool.append(contentsOf: cardio)
                }
            }
        }
        
        equipmentPool.shuffle()
        bodyweightPool.shuffle()
        
        // Safety net: if equipmentPool is empty but user's location includes non-bodyweight gear,
        // something went wrong. Log it.
        let nonBodyweightEquipment = equipment.subtracting([.bodyweight])
        if !nonBodyweightEquipment.isEmpty && equipmentPool.isEmpty {
            print("DEBUG WARNING: Location has \(nonBodyweightEquipment.map { $0.rawValue }) but equipment pool is empty")
        }
        
        // 4. Helper to estimate duration of an exercise (in seconds)
        //    Uses already-adjusted rest time
        func estimatedSeconds(for exercise: Exercise, adjustedRest: Int) -> Int {
            let workPerSet = 45 // seconds of active work per set
            let totalWork = exercise.sets * workPerSet
            // Rest only between sets, not after the last one
            let totalRest = max(0, exercise.sets - 1) * adjustedRest
            // Add 15 seconds setup/transition
            return totalWork + totalRest + 15
        }
        
        // 5. Helper to adjust an exercise's rest for age and intensity
        func adjustRest(for exercise: Exercise) -> Int {
            return Int(Double(exercise.restSeconds) * restMultiplier * ageMultiplier)
        }
        
        // 6. Selection: fill target duration, preferring equipment pool first,
        //    ensuring variety in muscle groups
        var selectedExercises: [Exercise] = []
        var usedIds = Set<String>()
        var accumulatedSeconds = 0
        
        func tryAdd(_ exercise: Exercise) -> Bool {
            guard !usedIds.contains(exercise.id) else { return false }
            let adjustedRest = adjustRest(for: exercise)
            let seconds = estimatedSeconds(for: exercise, adjustedRest: adjustedRest)
            
            // Accept if we're under target, OR close enough that skipping would leave a bigger gap
            let projected = accumulatedSeconds + seconds
            let remaining = mainTargetSeconds - accumulatedSeconds
            // Add exercise if it fits OR if we're more than 2 min short (better over than under)
            if projected <= mainTargetSeconds || remaining > 120 {
                var modified = exercise
                modified.restSeconds = adjustedRest
                selectedExercises.append(modified)
                usedIds.insert(exercise.id)
                accumulatedSeconds += seconds
                return true
            }
            return false
        }
        
        // Pass 1: Equipment-specific exercises, prioritizing muscle variety
        var usedMuscles = Set<String>()
        for exercise in equipmentPool {
            guard accumulatedSeconds < mainTargetSeconds else { break }
            let exerciseMuscles = Set(exercise.muscles)
            let addsVariety = !exerciseMuscles.isSubset(of: usedMuscles)
            // Accept all early, become more selective once pool is partially consumed
            if addsVariety || selectedExercises.count < 3 {
                if tryAdd(exercise) {
                    usedMuscles.formUnion(exerciseMuscles)
                }
            }
        }
        
        // Pass 2: Add remaining equipment exercises to hit target duration
        for exercise in equipmentPool {
            guard accumulatedSeconds < mainTargetSeconds else { break }
            _ = tryAdd(exercise)
        }
        
        // Pass 3: Pad with bodyweight exercises if still under target
        //         When non-bodyweight gear is available, cap bodyweight at 40% of the workout
        for exercise in bodyweightPool {
            guard accumulatedSeconds < mainTargetSeconds else { break }
            if !nonBodyweightEquipment.isEmpty {
                let bwCount = selectedExercises.filter { $0.equipment == .bodyweight }.count
                let total = selectedExercises.count
                if total > 0 && Double(bwCount) / Double(total) >= 0.4 { break }
            }
            _ = tryAdd(exercise)
        }
        
        // Pass 4: If we STILL don't have enough (very limited equipment), add another set of bodyweight
        //         so the user still gets a full-length workout. Duplicates are fine - mark them as "Round 2".
        if accumulatedSeconds < mainTargetSeconds - 60 {
            let allBodyweight = ExerciseDatabase.strengthExercises[.bodyweight] ?? []
            let filtered = ExerciseDatabase.filterByDifficulty(allBodyweight, level: profile.fitnessLevel)
            for original in filtered.shuffled() {
                guard accumulatedSeconds < mainTargetSeconds else { break }
                if !nonBodyweightEquipment.isEmpty {
                    let bwCount = selectedExercises.filter { $0.equipment == .bodyweight }.count
                    let total = selectedExercises.count
                    if total > 0 && Double(bwCount) / Double(total) >= 0.4 { break }
                }
                // Clone with new id to avoid dedup
                let adjustedRest = adjustRest(for: original)
                let seconds = estimatedSeconds(for: original, adjustedRest: adjustedRest)
                let clone = Exercise(
                    id: original.id + "_r2",
                    name: original.name + " (Round 2)",
                    muscles: original.muscles,
                    difficulty: original.difficulty,
                    videoURL: original.videoURL,
                    reps: original.reps,
                    sets: original.sets,
                    restSeconds: adjustedRest,
                    description: original.description,
                    equipment: original.equipment,
                    category: original.category,
                    durationSeconds: original.durationSeconds
                )
                selectedExercises.append(clone)
                accumulatedSeconds += seconds
            }
        }
        
        // Debug output
        print("""
        DEBUG: Workout generation complete
          Intensity: \(intensity.rawValue)
          Target: \(mainTargetMinutes) min main (\(totalTargetMinutes) min total)
          Equipment available: \(equipment.map { $0.rawValue }.sorted())
          Equipment pool size: \(equipmentPool.count) exercises
          Bodyweight pool size: \(bodyweightPool.count) exercises
          Selected: \(selectedExercises.count) exercises totaling ~\(accumulatedSeconds / 60) min
          Exercise breakdown by equipment: \(Dictionary(grouping: selectedExercises, by: { $0.equipment.rawValue }).mapValues { $0.count })
        """)
        
        return selectedExercises
    }
    
    func generateWorkout() {
        let intensity = todaysCheckIn?.recommendedIntensity ?? .moderate
        
        if intensity == .restDay {
            return
        }
        
        let availableEquipment = getAvailableEquipment()
        let mainExercises = generateExercisesForIntensity(intensity, equipment: availableEquipment)
        
        // Warmup: 3-5 flexibility exercises
        let warmupCount = profile.age >= 60 ? 5 : 3
        let warmup = Array(ExerciseDatabase.flexibilityExercises.prefix(warmupCount))
        
        // Cooldown: 3 flexibility exercises
        let cooldown = Array(ExerciseDatabase.flexibilityExercises.suffix(3))
        
        // Calculate actual estimated duration
        let warmupMinutes = TrainingMethodology.AgeOptimizedTraining.warmupDuration(age: profile.age)
        let mainWorkoutMinutes = mainExercises.reduce(0) { total, exercise in
            let exerciseTime = (exercise.sets * 45) + (exercise.sets * exercise.restSeconds)
            return total + (exerciseTime / 60)
        }
        let cooldownMinutes = 6
        
        let estimatedDuration = warmupMinutes + mainWorkoutMinutes + cooldownMinutes
        
        let focus = profile.goals.randomElement() ?? .strength
        
        currentWorkout = Workout(
            id: UUID(),
            date: Date(),
            focus: focus,
            warmup: warmup,
            exercises: mainExercises,
            cooldown: cooldown,
            estimatedDuration: estimatedDuration,
            completed: false,
            completedAt: nil
        )
        
        activeExerciseIndex = 0
        
        print("DEBUG: Created workout with \(mainExercises.count) main exercises, estimated \(estimatedDuration) minutes")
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
        let intensity = todaysCheckIn?.recommendedIntensity ?? .moderate
        guard intensity != .restDay else { return }
        
        // Warmup: 3-5 flexibility exercises based on age
        let warmupCount = profile.age >= 60 ? 5 : 3
        let warmup = Array(ExerciseDatabase.flexibilityExercises.shuffled().prefix(warmupCount))
        
        // Cooldown: 3 flexibility exercises
        let cooldown = Array(ExerciseDatabase.flexibilityExercises.shuffled().prefix(3))
        
        // Estimate duration: sum each exercise time + warmup + cooldown
        let exerciseSeconds = previewExercises.reduce(0) { total, ex in
            total + ex.sets * 45 + max(0, ex.sets - 1) * ex.restSeconds + 15
        }
        let warmupSeconds = TrainingMethodology.AgeOptimizedTraining.warmupDuration(age: profile.age) * 60
        let cooldownSeconds = 360
        let estimatedDuration = (exerciseSeconds + warmupSeconds + cooldownSeconds) / 60
        
        currentWorkout = Workout(
            id: UUID(),
            date: Date(),
            focus: profile.goals.randomElement() ?? .strength,
            warmup: warmup,
            exercises: previewExercises,
            cooldown: cooldown,
            estimatedDuration: estimatedDuration,
            completed: false,
            completedAt: nil
        )
        activeExerciseIndex = 0
        currentView = .workout
        
        print("DEBUG startWorkoutFromPreview: \(previewExercises.count) exercises, \(estimatedDuration) min")
    }
    
    func nextExercise() {
        guard let workout = currentWorkout else { return }
        let totalExercises = workout.allExercises.count
        
        if activeExerciseIndex < totalExercises - 1 {
            activeExerciseIndex += 1
            let restTime = workout.allExercises[activeExerciseIndex].restSeconds
            if restTime > 0 {
                startRestTimer(seconds: restTime)
            }
        } else {
            completeWorkout()
        }
    }
    
    func previousExercise() {
        if activeExerciseIndex > 0 {
            activeExerciseIndex -= 1
        }
    }
    
    func skipRest() {
        isResting = false
        restTimeRemaining = 0
        restTimerCancellable?.cancel()
    }
    
    func completeWorkout() {
        guard var workout = currentWorkout else {
            print("DEBUG completeWorkout: NO currentWorkout, bailing")
            return
        }
        
        let now = Date()
        let isMorning = Calendar.current.component(.hour, from: now) < 12
        
        // Mark workout as completed FIRST (before any other operations that could fail)
        workout.completed = true
        workout.completedAt = now
        
        // Append to history IMMEDIATELY so it persists even if stats logic errors out
        workoutHistory.append(workout)
        
        // Save right away so we don't lose the log if anything below fails
        saveData()
        
        print("DEBUG completeWorkout: Logged workout '\(workout.focus.rawValue)' with \(workout.allExercises.count) exercises. History now has \(workoutHistory.count) total.")
        
        // Now update stats
        stats.totalWorkouts += 1
        stats.currentStreak += 1
        stats.longestStreak = max(stats.longestStreak, stats.currentStreak)
        stats.totalMinutes += workout.estimatedDuration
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
        switch todaysCheckIn?.recommendedIntensity ?? .moderate {
        case .restDay: intensityBonus = 0
        case .recovery: intensityBonus = 10
        case .light: intensityBonus = 20
        case .moderate: intensityBonus = 30
        case .full: intensityBonus = 50
        }
        addXP(baseXP + intensityBonus + workout.exercises.count * 5)
        
        // Save to Apple Health if connected
        if appleHealthConnected {
            Task {
                await saveWorkoutToHealthKit(workout: workout)
            }
        }
        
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
    
    func cancelWorkout() {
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
        restTimeRemaining = seconds
        isResting = true
        
        restTimerCancellable = Timer.publish(every: 1, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in
                guard let self = self else { return }
                if self.restTimeRemaining > 0 {
                    self.restTimeRemaining -= 1
                } else {
                    self.isResting = false
                    self.restTimerCancellable?.cancel()
                }
            }
    }
    
    func stopTimers() {
        timerCancellable?.cancel()
        restTimerCancellable?.cancel()
        isTimerRunning = false
        isResting = false
    }
    
    // MARK: - Nutrition
    func logMeal(food: Food, mealType: MealType) {
        let entry = MealEntry(food: food, mealType: mealType)
        todaysNutrition.meals.append(entry)
        stats.mealLoggingStreak += 1
        addXP(5)
        saveData()
        checkAchievements()
    }
    
    func addWater() {
        if todaysNutrition.waterGlasses < 12 {
            todaysNutrition.waterGlasses += 1
            saveData()
        }
    }
    
    func removeWater() {
        if todaysNutrition.waterGlasses > 0 {
            todaysNutrition.waterGlasses -= 1
            saveData()
        }
    }
    
    func mealsFor(type: MealType) -> [MealEntry] {
        todaysNutrition.meals.filter { $0.mealType == type }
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
        currentVideoURL = exercise.youtubeSearchURL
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
