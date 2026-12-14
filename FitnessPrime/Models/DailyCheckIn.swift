import Foundation
import SwiftUI

// MARK: - Daily Check-In Survey
struct DailyCheckIn: Codable, Identifiable {
    let id: UUID
    let date: Date
    
    // Sleep Data
    var hoursSlept: Double
    var sleepQuality: SleepQuality
    var wakeTime: Date?
    var bedTime: Date?
    
    // Energy & Readiness
    var energyLevel: Int // 1-10
    var motivationLevel: Int // 1-10
    var stressLevel: Int // 1-10
    var muscleSoreness: SorenessLevel
    var overallFeeling: OverallFeeling
    
    // Nutrition Yesterday
    var yesterdayNutrition: NutritionQuality
    var proteinAdequate: Bool
    var hydrationLevel: HydrationLevel
    var alcoholConsumed: Bool
    var alcoholDrinks: Int?
    
    // Health Factors
    var anyPainOrDiscomfort: Bool
    var painAreas: [BodyArea]?
    var feelingIll: Bool
    var illnessSymptoms: [IllnessSymptom]?
    
    // Travel Status
    var isTraveling: Bool
    var travelLocation: TravelLocation?
    var timezoneChange: Int? // Hours difference from home
    var daysIntoTrip: Int?
    
    // Calculated Properties
    var readinessScore: Double {
        var score = 50.0
        
        // Sleep (up to 25 points)
        let sleepScore = min(hoursSlept / 8.0, 1.0) * 15
        score += sleepScore
        score += Double(sleepQuality.points)
        
        // Energy & Motivation (up to 15 points)
        score += Double(energyLevel) * 0.75
        score += Double(motivationLevel) * 0.75
        
        // Subtract for negatives
        score -= Double(stressLevel) * 0.5
        score -= Double(muscleSoreness.penalty)
        
        // Nutrition impact
        score += Double(yesterdayNutrition.bonus)
        if !proteinAdequate { score -= 5 }
        score += Double(hydrationLevel.bonus)
        if alcoholConsumed { score -= Double(alcoholDrinks ?? 1) * 3 }
        
        // Health impact
        if anyPainOrDiscomfort { score -= 10 }
        if feelingIll { score -= 25 }
        
        // Travel impact
        if isTraveling {
            if let tzChange = timezoneChange {
                score -= Double(abs(tzChange)) * 2
            }
            if let days = daysIntoTrip, days <= 2 {
                score -= 10
            }
        }
        
        return min(max(score, 0), 100)
    }
    
    var recommendedIntensity: WorkoutIntensityLevel {
        switch readinessScore {
        case 0..<30: return .restDay
        case 30..<50: return .recovery
        case 50..<65: return .light
        case 65..<80: return .moderate
        case 80...: return .full
        default: return .moderate
        }
    }
    
    init(id: UUID = UUID(), date: Date = Date()) {
        self.id = id
        self.date = date
        self.hoursSlept = 7.0
        self.sleepQuality = .good
        self.energyLevel = 5
        self.motivationLevel = 5
        self.stressLevel = 5
        self.muscleSoreness = .none
        self.overallFeeling = .okay
        self.yesterdayNutrition = .moderate
        self.proteinAdequate = true
        self.hydrationLevel = .adequate
        self.alcoholConsumed = false
        self.anyPainOrDiscomfort = false
        self.feelingIll = false
        self.isTraveling = false
    }
}

// MARK: - Supporting Enums

enum SorenessLevel: String, Codable, CaseIterable {
    case none = "None"
    case mild = "Mildly Sore"
    case moderate = "Moderately Sore"
    case severe = "Very Sore"
    
    var penalty: Int {
        switch self {
        case .none: return 0
        case .mild: return 2
        case .moderate: return 5
        case .severe: return 10
        }
    }
    
    var emoji: String {
        switch self {
        case .none: return "💪"
        case .mild: return "😊"
        case .moderate: return "😐"
        case .severe: return "😣"
        }
    }
}

enum OverallFeeling: String, Codable, CaseIterable {
    case terrible = "Terrible"
    case poor = "Poor"
    case okay = "Okay"
    case good = "Good"
    case great = "Great"
    
    var emoji: String {
        switch self {
        case .terrible: return "😫"
        case .poor: return "😕"
        case .okay: return "😐"
        case .good: return "🙂"
        case .great: return "😄"
        }
    }
}

enum NutritionQuality: String, Codable, CaseIterable {
    case poor = "Poor"
    case moderate = "Moderate"
    case good = "Good"
    case excellent = "Excellent"
    
    var bonus: Int {
        switch self {
        case .poor: return -5
        case .moderate: return 0
        case .good: return 5
        case .excellent: return 10
        }
    }
}

enum HydrationLevel: String, Codable, CaseIterable {
    case dehydrated = "Dehydrated"
    case low = "Low"
    case adequate = "Adequate"
    case wellHydrated = "Well Hydrated"
    
    var bonus: Int {
        switch self {
        case .dehydrated: return -10
        case .low: return -5
        case .adequate: return 0
        case .wellHydrated: return 5
        }
    }
    
    var emoji: String {
        switch self {
        case .dehydrated: return "🏜️"
        case .low: return "💧"
        case .adequate: return "💦"
        case .wellHydrated: return "🌊"
        }
    }
}

enum BodyArea: String, Codable, CaseIterable, Identifiable {
    case neck = "Neck"
    case shoulder = "Shoulder"
    case upperBack = "Upper Back"
    case lowerBack = "Lower Back"
    case elbow = "Elbow"
    case wrist = "Wrist"
    case hip = "Hip"
    case knee = "Knee"
    case ankle = "Ankle"
    case other = "Other"
    
    var id: String { rawValue }
}

enum IllnessSymptom: String, Codable, CaseIterable, Identifiable {
    case headache = "Headache"
    case soreThroat = "Sore Throat"
    case congestion = "Congestion"
    case cough = "Cough"
    case fever = "Fever"
    case bodyAches = "Body Aches"
    case fatigue = "Fatigue"
    case stomachIssue = "Stomach Issues"
    
    var id: String { rawValue }
}

enum TravelLocation: String, Codable, CaseIterable {
    case hotelWithGym = "Hotel (has gym)"
    case hotelNoGym = "Hotel (no gym)"
    case airbnb = "Airbnb/Rental"
    case friendFamily = "Friend/Family"
    case conference = "Conference Center"
    case cruise = "Cruise Ship"
    case camping = "Camping"
    case other = "Other"
    
    var equipmentAvailable: [Equipment] {
        switch self {
        case .hotelWithGym:
            // Standard hotel gym: treadmill, elliptical, bike, dumbbells, bench, cable machine
            return [.bodyweight, .treadmill, .bike, .dumbbells, .bench, .cables]
        case .hotelNoGym:
            return [.bodyweight]
        case .airbnb, .friendFamily:
            return [.bodyweight, .resistanceBands] // Assume you packed bands
        case .conference:
            return [.bodyweight, .treadmill, .bike, .dumbbells] // Usually attached hotel
        case .cruise:
            return [.bodyweight, .dumbbells, .treadmill, .bike, .machines] // Cruise ships have full gyms
        case .camping, .other:
            return [.bodyweight, .resistanceBands]
        }
    }
    
    var description: String {
        switch self {
        case .hotelWithGym:
            return "Treadmill, bike, dumbbells, bench, cables"
        case .hotelNoGym:
            return "Bodyweight exercises only"
        case .airbnb, .friendFamily:
            return "Bodyweight + resistance bands"
        case .conference:
            return "Usually has attached hotel gym"
        case .cruise:
            return "Full fitness center available"
        case .camping, .other:
            return "Bodyweight + what you packed"
        }
    }
}

extension SleepQuality {
    var points: Int {
        switch self {
        case .poor: return 0
        case .fair: return 3
        case .good: return 7
        case .excellent: return 10
        }
    }
}

// MARK: - Weekly Gym Requirement Tracker
struct WeeklyGymTracker: Codable {
    var weekStartDate: Date
    var gymVisits: [Date]
    var targetVisits: Int // 2-3 per week
    
    var visitsThisWeek: Int {
        gymVisits.count
    }
    
    var remainingVisits: Int {
        max(0, targetVisits - visitsThisWeek)
    }
    
    var isOnTrack: Bool {
        // Calculate based on day of week
        let calendar = Calendar.current
        let dayOfWeek = calendar.component(.weekday, from: Date())
        
        // Expected visits by day: Sun=0, Mon=0, Tue=1, Wed=1, Thu=2, Fri=2, Sat=2-3
        let expectedByNow: Int
        switch dayOfWeek {
        case 1, 2: expectedByNow = 0 // Sun, Mon
        case 3, 4: expectedByNow = 1 // Tue, Wed
        case 5, 6, 7: expectedByNow = 2 // Thu, Fri, Sat
        default: expectedByNow = 0
        }
        
        return visitsThisWeek >= expectedByNow
    }
    
    var daysUntilWeekEnd: Int {
        let calendar = Calendar.current
        let weekday = calendar.component(.weekday, from: Date())
        return 7 - weekday + 1 // Days until next Sunday
    }
    
    mutating func logGymVisit() {
        gymVisits.append(Date())
    }
    
    init(weekStartDate: Date = Date(), targetVisits: Int = 2) {
        self.weekStartDate = weekStartDate
        self.gymVisits = []
        self.targetVisits = targetVisits
    }
}

// MARK: - Health Data Integration
struct HealthDataSnapshot: Codable {
    let date: Date
    
    // From Apple Health / Garmin
    var restingHeartRate: Double?
    var hrv: Double? // Heart Rate Variability
    var steps: Int?
    var activeCalories: Double?
    var sleepHours: Double?
    var sleepStages: SleepStages?
    var vo2Max: Double?
    var respiratoryRate: Double?
    var bodyTemperature: Double?
    var bloodOxygen: Double?
    var weight: Double?
    var bodyFatPercentage: Double?
    
    struct SleepStages: Codable {
        var awake: Double // minutes
        var rem: Double
        var light: Double
        var deep: Double
        
        var totalSleep: Double {
            rem + light + deep
        }
        
        var sleepEfficiency: Double {
            totalSleep / (totalSleep + awake)
        }
        
        var deepSleepPercentage: Double {
            deep / totalSleep
        }
    }
}

// MARK: - Garmin-specific Data
struct GarminData: Codable {
    var trainingStatus: TrainingStatus?
    var trainingLoad: Double?
    var recoveryTime: Int? // Hours
    var bodyBattery: Int? // 0-100
    var stressLevel: Int? // 0-100
    
    enum TrainingStatus: String, Codable {
        case peaking = "Peaking"
        case productive = "Productive"
        case maintaining = "Maintaining"
        case recovery = "Recovery"
        case unproductive = "Unproductive"
        case detraining = "Detraining"
        case overreaching = "Overreaching"
    }
}

// MARK: - Combined Readiness Assessment
struct ReadinessAssessment {
    let checkIn: DailyCheckIn
    let healthData: HealthDataSnapshot?
    let garminData: GarminData?
    let ouraData: OuraSnapshot?
    let bloodMarkers: [BloodTestResult]
    let medications: [UserMedication]

    init(
        checkIn: DailyCheckIn,
        healthData: HealthDataSnapshot?,
        garminData: GarminData? = nil,
        ouraData: OuraSnapshot? = nil,
        bloodMarkers: [BloodTestResult],
        medications: [UserMedication]
    ) {
        self.checkIn = checkIn
        self.healthData = healthData
        self.garminData = garminData
        self.ouraData = ouraData?.isFromToday == true ? ouraData : nil
        self.bloodMarkers = bloodMarkers
        self.medications = medications
    }

    var effectiveHRV: Double? {
        ouraData?.averageHRV ?? healthData?.hrv
    }

    var effectiveRestingHeartRate: Double? {
        ouraData?.lowestHeartRate ?? healthData?.restingHeartRate
    }

    var effectiveSleepHours: Double? {
        ouraData?.sleepHours ?? healthData?.sleepHours
    }
    
    var overallReadiness: WorkoutIntensityLevel {
        var score = checkIn.readinessScore
        
        // HRV adjustment (prefers Oura nightly average HRV when connected, else Apple Health)
        if let hrv = effectiveHRV {
            // Assuming baseline of 40-60ms for this age group
            if hrv < 30 { score -= 15 }
            else if hrv < 40 { score -= 5 }
            else if hrv > 60 { score += 5 }
        }
        
        // Garmin Body Battery
        if let bodyBattery = garminData?.bodyBattery {
            if bodyBattery < 25 { score -= 20 }
            else if bodyBattery < 50 { score -= 10 }
            else if bodyBattery > 75 { score += 5 }
        }

        // Oura Ring Readiness & Temperature Deviation
        if let oura = ouraData {
            if let readiness = oura.readinessScore {
                if readiness < 55 { score -= 15 }
                else if readiness < 70 { score -= 5 }
                else if readiness >= 85 { score += 5 }
            }
            if let tempDev = oura.temperatureDeviation, tempDev >= 0.5 {
                score -= 10
            }
        }
        
        // Resting HR (elevated = stressed/illness)
        if let rhr = effectiveRestingHeartRate {
            // Assuming normal RHR of 60-70 for this demographic
            if rhr > 80 { score -= 15 }
            else if rhr > 75 { score -= 5 }
        }

        // Objective sleep duration
        if let sleep = effectiveSleepHours {
            if sleep < 6.0 { score -= 10 }
            else if sleep >= 7.5 { score += 5 }
        }
        
        // Medication considerations
        for med in medications {
            let guidance = TrainingMethodology.MedicationConsiderations.exerciseGuidance(for: med.type)
            if guidance.hrZonesAffected {
                // Slightly reduce intensity for safety
                score -= 5
            }
        }
        
        // Blood marker considerations
        for result in bloodMarkers {
            let recommendations = TrainingMethodology.BloodMarkerGuidance.recommendations(for: result.marker, value: result.value)
            if !recommendations.isEmpty {
                score -= 5 // Something needs attention
            }
        }
        
        switch score {
        case ..<30: return .restDay
        case 30..<50: return .recovery
        case 50..<65: return .light
        case 65..<80: return .moderate
        case 80...: return .full
        default: return .moderate
        }
    }
    
    var warnings: [String] {
        var warnings: [String] = []
        
        if checkIn.feelingIll {
            warnings.append("⚠️ You reported feeling ill. Rest is recommended.")
        }
        
        if checkIn.anyPainOrDiscomfort {
            if let areas = checkIn.painAreas {
                let areaNames = areas.map { $0.rawValue }.joined(separator: ", ")
                warnings.append("⚠️ Pain reported in: \(areaNames). Avoid exercises that stress these areas.")
            }
        }
        
        if let rhr = effectiveRestingHeartRate, rhr > 75 {
            warnings.append("⚠️ Elevated resting heart rate (\(Int(rhr)) bpm). You may be stressed, dehydrated, or fighting something off.")
        }
        
        if let bodyBattery = garminData?.bodyBattery, bodyBattery < 25 {
            warnings.append("⚠️ Low Garmin Body Battery (\(bodyBattery)%). Your body needs recovery.")
        }

        if let tempDev = ouraData?.temperatureDeviation, tempDev >= 0.5 {
            warnings.append(String(format: "⚠️ Oura temperature elevated (%+.1f °C). Prioritize recovery today.", tempDev))
        }

        if let ouraScore = ouraData?.readinessScore, ouraScore < 60 {
            warnings.append("⚠️ Low Oura Readiness (\(ouraScore)/100). Keep intensity light today.")
        }
        
        if checkIn.alcoholConsumed, let drinks = checkIn.alcoholDrinks, drinks >= 3 {
            warnings.append("⚠️ Alcohol affects recovery. Hydrate well and reduce intensity.")
        }
        
        for med in medications {
            let guidance = TrainingMethodology.MedicationConsiderations.exerciseGuidance(for: med.type)
            if guidance.hrZonesAffected {
                warnings.append("⚠️ \(med.type.rawValue): Heart rate zones are not reliable for training intensity.")
            }
        }
        
        return warnings
    }
    
    var recommendations: [String] {
        var recs: [String] = []
        
        // Tim Ferriss style recommendations
        if overallReadiness == .full {
            recs.append("💪 Great readiness! Focus on compound movements: Squats, Deadlifts, Presses.")
        }
        
        if checkIn.isTraveling {
            recs.append("✈️ Travel mode: \(TrainingMethodology.TravelAdaptations.travelTips.randomElement() ?? "")")
        }
        
        if checkIn.hoursSlept < 7 {
            recs.append("😴 Sleep debt detected. Consider a shorter, less intense session.")
        }
        
        if !checkIn.proteinAdequate {
            recs.append("🥩 Protein intake low yesterday. Aim for 0.8-1g per lb bodyweight.")
        }
        
        if checkIn.hydrationLevel == .dehydrated || checkIn.hydrationLevel == .low {
            recs.append("💧 Start hydrating now. Drink 16oz water before training.")
        }
        
        return recs
    }
}
