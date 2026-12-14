import Foundation
import HealthKit
import SwiftUI

// MARK: - External Workout (from Apple Health)
struct ExternalWorkout: Identifiable {
    let id: UUID
    let activityType: HKWorkoutActivityType
    let startDate: Date
    let endDate: Date
    let duration: TimeInterval
    let totalCalories: Double?
    let totalDistance: Double? // in miles
    let sourceName: String // e.g., "Garmin Connect", "Apple Watch"
    
    var activityName: String {
        switch activityType {
        case .running: return "Run"
        case .walking: return "Walk"
        case .cycling: return "Cycle"
        case .swimming: return "Swim"
        case .hiking: return "Hike"
        case .yoga: return "Yoga"
        case .traditionalStrengthTraining: return "Strength"
        case .functionalStrengthTraining: return "Functional Training"
        case .coreTraining: return "Core"
        case .elliptical: return "Elliptical"
        case .rowing: return "Row"
        case .stairClimbing: return "Stairs"
        case .highIntensityIntervalTraining: return "HIIT"
        case .crossTraining: return "Cross Training"
        case .mixedCardio: return "Cardio"
        default: return "Workout"
        }
    }
    
    var icon: String {
        switch activityType {
        case .running: return "figure.run"
        case .walking: return "figure.walk"
        case .cycling: return "figure.outdoor.cycle"
        case .swimming: return "figure.pool.swim"
        case .hiking: return "figure.hiking"
        case .yoga: return "figure.yoga"
        case .traditionalStrengthTraining, .functionalStrengthTraining: return "dumbbell.fill"
        case .coreTraining: return "figure.core.training"
        case .elliptical: return "figure.elliptical"
        case .rowing: return "figure.rower"
        case .stairClimbing: return "figure.stair.stepper"
        case .highIntensityIntervalTraining: return "flame.fill"
        default: return "figure.mixed.cardio"
        }
    }
    
    var durationFormatted: String {
        let minutes = Int(duration / 60)
        if minutes >= 60 {
            let hours = minutes / 60
            let mins = minutes % 60
            return "\(hours)h \(mins)m"
        }
        return "\(minutes) min"
    }
    
    var distanceFormatted: String? {
        guard let distance = totalDistance, distance > 0 else { return nil }
        return String(format: "%.2f mi", distance)
    }
}

// MARK: - HealthKit Manager
@MainActor
class HealthKitManager: ObservableObject {
    static let shared = HealthKitManager()
    
    let healthStore = HKHealthStore()
    
    @Published var isAuthorized = false
    @Published var authorizationError: String?
    
    // Latest health data
    @Published var latestSleepHours: Double?
    @Published var latestRestingHeartRate: Double?
    @Published var latestHRV: Double?
    @Published var lastRefreshDate: Date?
    @Published var todaySteps: Int?
    @Published var latestWeight: Double?
    @Published var latestBodyFat: Double?
    
    // External workouts from Apple Health (runs, etc.)
    @Published var recentExternalWorkouts: [ExternalWorkout] = []
    @Published var thisWeekExternalWorkouts: [ExternalWorkout] = []
    
    // Check if HealthKit is available on this device
    var isHealthKitAvailable: Bool {
        HKHealthStore.isHealthDataAvailable()
    }
    
    // MARK: - Data Types We Want to Read
    private var readTypes: Set<HKObjectType> {
        var types = Set<HKObjectType>()
        
        // Workouts (runs, etc.)
        types.insert(HKObjectType.workoutType())
        
        // Sleep
        if let sleepType = HKObjectType.categoryType(forIdentifier: .sleepAnalysis) {
            types.insert(sleepType)
        }
        
        // Heart Rate
        if let hrType = HKObjectType.quantityType(forIdentifier: .heartRate) {
            types.insert(hrType)
        }
        
        // Resting Heart Rate
        if let restingHRType = HKObjectType.quantityType(forIdentifier: .restingHeartRate) {
            types.insert(restingHRType)
        }
        
        // Heart Rate Variability (HRV)
        if let hrvType = HKObjectType.quantityType(forIdentifier: .heartRateVariabilitySDNN) {
            types.insert(hrvType)
        }
        
        // Steps
        if let stepsType = HKObjectType.quantityType(forIdentifier: .stepCount) {
            types.insert(stepsType)
        }
        
        // Weight
        if let weightType = HKObjectType.quantityType(forIdentifier: .bodyMass) {
            types.insert(weightType)
        }
        
        // Body Fat Percentage
        if let bodyFatType = HKObjectType.quantityType(forIdentifier: .bodyFatPercentage) {
            types.insert(bodyFatType)
        }
        
        // Active Energy Burned
        if let activeEnergyType = HKObjectType.quantityType(forIdentifier: .activeEnergyBurned) {
            types.insert(activeEnergyType)
        }
        
        return types
    }
    
    // MARK: - Data Types We Want to Write
    private var writeTypes: Set<HKSampleType> {
        var types = Set<HKSampleType>()
        
        // Workouts
        types.insert(HKObjectType.workoutType())
        
        // Active Energy
        if let activeEnergyType = HKObjectType.quantityType(forIdentifier: .activeEnergyBurned) {
            types.insert(activeEnergyType)
        }
        
        return types
    }
    
    // MARK: - Request Authorization
    func requestAuthorization() async -> Bool {
        guard isHealthKitAvailable else {
            authorizationError = "HealthKit is not available on this device"
            return false
        }
        
        do {
            try await healthStore.requestAuthorization(toShare: writeTypes, read: readTypes)
            isAuthorized = true
            authorizationError = nil
            
            // Fetch initial data after authorization
            await fetchAllData()
            
            return true
        } catch {
            authorizationError = error.localizedDescription
            isAuthorized = false
            return false
        }
    }
    
    /// Returns true if the user has been prompted for HealthKit permission at
    /// least once for any of the write types we care about. We can only inspect
    /// SHARE/WRITE status (iOS hides READ status for privacy). If status is
    /// `.notDetermined` for ALL write types, the user has never been prompted.
    func hasRequestedAuthorization() -> Bool {
        guard isHealthKitAvailable else { return false }
        for type in writeTypes {
            if healthStore.authorizationStatus(for: type) != .notDetermined {
                return true
            }
        }
        return false
    }
    
    // MARK: - Fetch All Data
    func fetchAllData() async {
        await fetchSleepData()
        await fetchRestingHeartRate()
        await fetchHRV()
        await fetchSteps()
        await fetchWeight()
        await fetchExternalWorkouts()
        lastRefreshDate = Date()
    }
    
    // MARK: - Fetch External Workouts (runs, etc. from Garmin, Apple Watch, etc.)
    func fetchExternalWorkouts(days: Int = 30) async {
        let calendar = Calendar.current
        let endDate = Date()
        guard let startDate = calendar.date(byAdding: .day, value: -days, to: endDate) else { return }
        
        let predicate = HKQuery.predicateForSamples(withStart: startDate, end: endDate, options: .strictStartDate)
        let sortDescriptor = NSSortDescriptor(key: HKSampleSortIdentifierEndDate, ascending: false)
        
        return await withCheckedContinuation { continuation in
            let query = HKSampleQuery(
                sampleType: HKObjectType.workoutType(),
                predicate: predicate,
                limit: 100,
                sortDescriptors: [sortDescriptor]
            ) { [weak self] _, samples, error in
                guard let workouts = samples as? [HKWorkout], error == nil else {
                    continuation.resume()
                    return
                }
                
                let externalWorkouts = workouts.map { workout -> ExternalWorkout in
                    let calories = workout.totalEnergyBurned?.doubleValue(for: .kilocalorie())
                    let distanceMeters = workout.totalDistance?.doubleValue(for: .meter())
                    let distanceMiles = distanceMeters.map { $0 / 1609.34 }
                    
                    let sourceName = workout.sourceRevision.source.name
                    
                    return ExternalWorkout(
                        id: workout.uuid,
                        activityType: workout.workoutActivityType,
                        startDate: workout.startDate,
                        endDate: workout.endDate,
                        duration: workout.duration,
                        totalCalories: calories,
                        totalDistance: distanceMiles,
                        sourceName: sourceName
                    )
                }
                
                // Filter this week's workouts
                let weekStart = calendar.date(from: calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: Date()))!
                let thisWeek = externalWorkouts.filter { $0.startDate >= weekStart }
                
                Task { @MainActor in
                    self?.recentExternalWorkouts = externalWorkouts
                    self?.thisWeekExternalWorkouts = thisWeek
                    continuation.resume()
                }
            }
            
            healthStore.execute(query)
        }
    }
    
    // MARK: - Fetch Sleep Data (Last Night)
    func fetchSleepData() async {
        guard let sleepType = HKObjectType.categoryType(forIdentifier: .sleepAnalysis) else { return }
        
        // Get sleep from last night (6 PM yesterday to noon today)
        let calendar = Calendar.current
        let now = Date()
        let startOfToday = calendar.startOfDay(for: now)
        let startTime = calendar.date(byAdding: .hour, value: -30, to: startOfToday)! // 6 PM yesterday
        let endTime = calendar.date(byAdding: .hour, value: 12, to: startOfToday)! // Noon today
        
        let predicate = HKQuery.predicateForSamples(withStart: startTime, end: endTime, options: .strictStartDate)
        let sortDescriptor = NSSortDescriptor(key: HKSampleSortIdentifierEndDate, ascending: false)
        
        return await withCheckedContinuation { continuation in
            let query = HKSampleQuery(
                sampleType: sleepType,
                predicate: predicate,
                limit: HKObjectQueryNoLimit,
                sortDescriptors: [sortDescriptor]
            ) { [weak self] _, samples, error in
                guard let samples = samples as? [HKCategorySample], error == nil else {
                    continuation.resume()
                    return
                }
                
                // Calculate total sleep time (only asleep states, not "in bed")
                var totalSleepSeconds: Double = 0
                
                for sample in samples {
                    // Include Core Sleep, Deep Sleep, REM, Unspecified sleep
                    // Exclude "In Bed" (value 0) and "Awake" (value 2)
                    let value = sample.value
                    if value == HKCategoryValueSleepAnalysis.asleepUnspecified.rawValue ||
                       value == HKCategoryValueSleepAnalysis.asleepCore.rawValue ||
                       value == HKCategoryValueSleepAnalysis.asleepDeep.rawValue ||
                       value == HKCategoryValueSleepAnalysis.asleepREM.rawValue {
                        totalSleepSeconds += sample.endDate.timeIntervalSince(sample.startDate)
                    }
                }
                
                let hours = totalSleepSeconds / 3600.0
                
                Task { @MainActor in
                    self?.latestSleepHours = hours > 0 ? hours : nil
                    continuation.resume()
                }
            }
            
            healthStore.execute(query)
        }
    }
    
    // MARK: - Fetch Resting Heart Rate
    func fetchRestingHeartRate() async {
        guard let hrType = HKQuantityType.quantityType(forIdentifier: .restingHeartRate) else { return }
        
        let sortDescriptor = NSSortDescriptor(key: HKSampleSortIdentifierEndDate, ascending: false)
        
        return await withCheckedContinuation { continuation in
            let query = HKSampleQuery(
                sampleType: hrType,
                predicate: nil,
                limit: 1,
                sortDescriptors: [sortDescriptor]
            ) { [weak self] _, samples, error in
                guard let sample = samples?.first as? HKQuantitySample, error == nil else {
                    continuation.resume()
                    return
                }
                
                let heartRate = sample.quantity.doubleValue(for: HKUnit(from: "count/min"))
                
                Task { @MainActor in
                    self?.latestRestingHeartRate = heartRate
                    continuation.resume()
                }
            }
            
            healthStore.execute(query)
        }
    }
    
    // MARK: - Fetch HRV (Heart Rate Variability)
    func fetchHRV() async {
        guard let hrvType = HKQuantityType.quantityType(forIdentifier: .heartRateVariabilitySDNN) else { return }
        
        let sortDescriptor = NSSortDescriptor(key: HKSampleSortIdentifierEndDate, ascending: false)
        
        return await withCheckedContinuation { continuation in
            let query = HKSampleQuery(
                sampleType: hrvType,
                predicate: nil,
                limit: 1,
                sortDescriptors: [sortDescriptor]
            ) { [weak self] _, samples, error in
                guard let sample = samples?.first as? HKQuantitySample, error == nil else {
                    continuation.resume()
                    return
                }
                
                let hrv = sample.quantity.doubleValue(for: HKUnit.secondUnit(with: .milli))
                
                Task { @MainActor in
                    self?.latestHRV = hrv
                    continuation.resume()
                }
            }
            
            healthStore.execute(query)
        }
    }
    
    // MARK: - Fetch Today's Steps
    func fetchSteps() async {
        guard let stepsType = HKQuantityType.quantityType(forIdentifier: .stepCount) else { return }
        
        let calendar = Calendar.current
        let startOfDay = calendar.startOfDay(for: Date())
        let predicate = HKQuery.predicateForSamples(withStart: startOfDay, end: Date(), options: .strictStartDate)
        
        return await withCheckedContinuation { continuation in
            let query = HKStatisticsQuery(
                quantityType: stepsType,
                quantitySamplePredicate: predicate,
                options: .cumulativeSum
            ) { [weak self] _, result, error in
                guard let result = result, let sum = result.sumQuantity(), error == nil else {
                    continuation.resume()
                    return
                }
                
                let steps = Int(sum.doubleValue(for: HKUnit.count()))
                
                Task { @MainActor in
                    self?.todaySteps = steps
                    continuation.resume()
                }
            }
            
            healthStore.execute(query)
        }
    }
    
    // MARK: - Fetch Weight
    func fetchWeight() async {
        guard let weightType = HKQuantityType.quantityType(forIdentifier: .bodyMass) else { return }
        
        let sortDescriptor = NSSortDescriptor(key: HKSampleSortIdentifierEndDate, ascending: false)
        
        return await withCheckedContinuation { continuation in
            let query = HKSampleQuery(
                sampleType: weightType,
                predicate: nil,
                limit: 1,
                sortDescriptors: [sortDescriptor]
            ) { [weak self] _, samples, error in
                guard let sample = samples?.first as? HKQuantitySample, error == nil else {
                    continuation.resume()
                    return
                }
                
                let weight = sample.quantity.doubleValue(for: HKUnit.pound())
                
                Task { @MainActor in
                    self?.latestWeight = weight
                    continuation.resume()
                }
            }
            
            healthStore.execute(query)
        }
    }
    
    // MARK: - Save Workout to HealthKit
    func saveWorkout(
        activityType: HKWorkoutActivityType = .traditionalStrengthTraining,
        startDate: Date,
        endDate: Date,
        totalEnergyBurned: Double?, // in calories
        metadata: [String: Any]? = nil
    ) async -> Bool {
        
        var energyBurned: HKQuantity? = nil
        if let calories = totalEnergyBurned {
            energyBurned = HKQuantity(unit: .kilocalorie(), doubleValue: calories)
        }
        
        let workout = HKWorkout(
            activityType: activityType,
            start: startDate,
            end: endDate,
            duration: endDate.timeIntervalSince(startDate),
            totalEnergyBurned: energyBurned,
            totalDistance: nil,
            device: nil,
            metadata: metadata
        )
        
        do {
            try await healthStore.save(workout)
            return true
        } catch {
            print("Error saving workout: \(error)")
            return false
        }
    }
    
    // MARK: - Get Aggregated Health Snapshot
    func getHealthSnapshot() -> HealthDataSnapshot {
        return HealthDataSnapshot(
            date: Date(),
            restingHeartRate: latestRestingHeartRate,
            hrv: latestHRV,
            steps: todaySteps,
            activeCalories: nil,
            sleepHours: latestSleepHours,
            sleepStages: nil,
            vo2Max: nil,
            respiratoryRate: nil,
            bodyTemperature: nil,
            bloodOxygen: nil,
            weight: latestWeight,
            bodyFatPercentage: latestBodyFat
        )
    }
}
