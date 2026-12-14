import Foundation
import SwiftUI

// MARK: - User Profile
struct UserProfile: Codable, Equatable {
    var name: String = ""
    var age: Int = 50
    var weight: Double = 180
    var height: Double = 70
    var fitnessLevel: FitnessLevel = .beginner
    var goals: Set<FitnessGoal> = []
    var equipment: Set<Equipment> = []  // Legacy - kept for compatibility
    var location: WorkoutLocation = .kring
    var workoutDays: Set<Weekday> = [.monday, .wednesday, .friday]
    var locationProfiles: [LocationProfile] = LocationProfile.defaultProfiles
    
    var isComplete: Bool {
        !name.isEmpty && !goals.isEmpty
    }
    
    // Get equipment for current location
    var currentEquipment: Set<Equipment> {
        if let profile = locationProfiles.first(where: { $0.location == location }) {
            return profile.equipment
        }
        return location.defaultEquipment
    }
    
    // Update equipment for a specific location
    mutating func updateEquipment(for location: WorkoutLocation, equipment: Set<Equipment>) {
        if let index = locationProfiles.firstIndex(where: { $0.location == location }) {
            locationProfiles[index].equipment = equipment
        } else {
            locationProfiles.append(LocationProfile(location: location, equipment: equipment))
        }
    }
}

extension LocationProfile {
    static var defaultProfiles: [LocationProfile] {
        WorkoutLocation.allCases.map { LocationProfile(location: $0) }
    }
}

enum FitnessLevel: String, Codable, CaseIterable {
    case beginner = "Beginner"
    case intermediate = "Intermediate"
    case advanced = "Advanced"
    
    var description: String {
        switch self {
        case .beginner: return "New to exercise or returning after a break"
        case .intermediate: return "Regular exerciser, familiar with movements"
        case .advanced: return "Experienced, ready for challenging workouts"
        }
    }
}

enum FitnessGoal: String, Codable, CaseIterable, Identifiable {
    case strength = "Strength"
    case muscle = "Muscle"
    case cardio = "Cardio"
    case flexibility = "Flexibility"
    case balance = "Balance"
    case weightLoss = "Weight Loss"
    
    var id: String { rawValue }
    
    var icon: String {
        switch self {
        case .strength: return "figure.strengthtraining.traditional"
        case .muscle: return "figure.arms.open"
        case .cardio: return "heart.fill"
        case .flexibility: return "figure.yoga"
        case .balance: return "figure.stand.line.dotted.figure.stand"
        case .weightLoss: return "flame.fill"
        }
    }
    
    var color: Color {
        switch self {
        case .strength: return .orange
        case .muscle: return .purple
        case .cardio: return .red
        case .flexibility: return .teal
        case .balance: return .indigo
        case .weightLoss: return .green
        }
    }
}

enum Equipment: String, Codable, CaseIterable, Identifiable {
    case bodyweight = "Bodyweight"
    case dumbbells = "Dumbbells"
    case barbell = "Barbell"
    case kettlebells = "Kettlebells"
    case resistanceBands = "Resistance Bands"
    case pullUpBar = "Pull-up Bar"
    case bench = "Bench"
    case foamRoller = "Foam Roller"
    case treadmill = "Treadmill"
    case bike = "Exercise Bike"
    case rower = "Rowing Machine"
    case trx = "TRX/Suspension"
    case cables = "Cable Machine"
    case machines = "Gym Machines"
    
    var id: String { rawValue }
    
    var icon: String {
        switch self {
        case .bodyweight: return "figure.walk"
        case .dumbbells: return "dumbbell.fill"
        case .barbell: return "figure.strengthtraining.traditional"
        case .kettlebells: return "figure.highintensity.intervaltraining"
        case .resistanceBands: return "circle.dotted"
        case .pullUpBar: return "figure.climbing"
        case .bench: return "bed.double.fill"
        case .foamRoller: return "cylinder.fill"
        case .treadmill: return "figure.run"
        case .bike: return "bicycle"
        case .rower: return "figure.rower"
        case .trx: return "point.topleft.down.to.point.bottomright.curvepath.fill"
        case .cables: return "cable.connector"
        case .machines: return "gearshape.2.fill"
        }
    }
    
    var isGymOnly: Bool {
        switch self {
        case .cables, .machines: return true
        default: return false
        }
    }
}

enum WorkoutLocation: String, Codable, CaseIterable, Identifiable {
    case kring = "Kring"
    case newYork = "New York"
    case bamboo = "Bamboo"
    case convent = "Convent"
    case hotelWithGym = "Hotel (with Gym)"
    case hotelNoGym = "Hotel (no Gym)"
    case gym = "Full Gym"
    case outdoors = "Outdoors"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .kring, .newYork, .bamboo, .convent: return "house.fill"
        case .hotelWithGym: return "building.2.fill"
        case .hotelNoGym: return "bed.double.fill"
        case .gym: return "dumbbell.fill"
        case .outdoors: return "tree.fill"
        }
    }
    
    var isHome: Bool {
        switch self {
        case .kring, .newYork, .bamboo, .convent: return true
        default: return false
        }
    }
    
    var isHotel: Bool {
        switch self {
        case .hotelWithGym, .hotelNoGym: return true
        default: return false
        }
    }
    
    // Default equipment for each location type
    var defaultEquipment: Set<Equipment> {
        switch self {
        case .kring:
            return [.bodyweight, .dumbbells, .resistanceBands]
        case .newYork:
            return [.bodyweight, .dumbbells, .kettlebells, .pullUpBar, .bench]
        case .bamboo:
            return [.bodyweight, .resistanceBands, .foamRoller]
        case .convent:
            return [.bodyweight, .dumbbells, .resistanceBands, .bench]
        case .hotelWithGym:
            return [.bodyweight, .treadmill, .bike, .dumbbells, .bench, .cables]
        case .hotelNoGym:
            return [.bodyweight, .resistanceBands]
        case .gym:
            return Set(Equipment.allCases)
        case .outdoors:
            return [.bodyweight]
        }
    }
}

// MARK: - Location Profile (stores custom equipment per location)
struct LocationProfile: Codable, Identifiable, Equatable {
    var id: String { location.rawValue }
    let location: WorkoutLocation
    var equipment: Set<Equipment>
    var notes: String?
    
    init(location: WorkoutLocation, equipment: Set<Equipment>? = nil, notes: String? = nil) {
        self.location = location
        self.equipment = equipment ?? location.defaultEquipment
        self.notes = notes
    }
}

enum Weekday: String, Codable, CaseIterable, Identifiable {
    case sunday, monday, tuesday, wednesday, thursday, friday, saturday
    
    var id: String { rawValue }
    
    var shortName: String {
        String(rawValue.prefix(3)).capitalized
    }
    
    var initial: String {
        String(rawValue.prefix(1)).uppercased()
    }
}

// MARK: - Exercise
struct Exercise: Codable, Identifiable, Equatable {
    let id: String
    let name: String
    let muscles: [String]
    let difficulty: FitnessLevel
    let videoURL: String
    let reps: String
    let sets: Int
    var restSeconds: Int  // var so it can be adjusted based on age/readiness
    let description: String
    let equipment: Equipment
    let category: ExerciseCategory
    let durationSeconds: Int?
    
    static func == (lhs: Exercise, rhs: Exercise) -> Bool {
        lhs.id == rhs.id
    }
    
    /// Always-working YouTube search URL for this exercise's form videos.
    /// Includes equipment context so search results match what the user actually has.
    /// For TRX exercises specifically, biases toward the official TRX Training
    /// channel content (no public API exists, so this is the best we can do).
    var youtubeSearchURL: String {
        // Build a query that specifies equipment to filter out variations
        // that require different gear (e.g. bench-required row videos when
        // the user is doing a bench-free version)
        var queryParts: [String] = ["How to", name]
        
        // Equipment-specific query refinement
        switch equipment {
        case .bodyweight:
            // No equipment qualifier needed
            break
        case .trx:
            // TRX exercises: bias toward official TRX Training channel content.
            // "TRX Training" is the channel name; adding it filters results
            // toward their professionally-produced form demonstrations.
            queryParts.append("TRX Training official")
        default:
            // Other equipment: just add the equipment name
            queryParts.append(equipment.rawValue)
        }
        queryParts.append("tutorial")
        
        let query = queryParts.joined(separator: " ")
            .replacingOccurrences(of: " ", with: "+")
            .addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        return "https://www.youtube.com/results?search_query=\(query)"
    }
}

enum ExerciseCategory: String, Codable {
    case strength
    case cardio
    case flexibility
    case balance
}

// MARK: - Workout
struct Workout: Codable, Identifiable {
    let id: UUID
    let date: Date
    let focus: FitnessGoal
    var warmup: [Exercise]
    var exercises: [Exercise]
    var cooldown: [Exercise]
    var estimatedDuration: Int
    var completed: Bool
    var completedAt: Date?
    /// Minutes actually spent, measured from start to finish.
    var actualMinutes: Int? = nil
    /// How hard the session felt, 1 (easy) to 5 (all-out).
    var effortRating: Int? = nil
    /// Pairs of exercise ids done back to back, when the session uses supersets.
    var supersets: [[String]]? = nil
    /// The rep range the weighted exercises were set to, when one was applied.
    var repStyle: RepStyle? = nil
    
    var allExercises: [Exercise] {
        warmup + exercises + cooldown
    }

    /// Real duration when it was measured, otherwise the estimate.
    var loggedMinutes: Int { actualMinutes ?? estimatedDuration }
}

// MARK: - Stats
struct UserStats: Codable {
    var totalWorkouts: Int = 0
    var currentStreak: Int = 0
    var longestStreak: Int = 0
    var totalMinutes: Int = 0
    var xp: Int = 0
    var level: Int = 1
    var strengthWorkouts: Int = 0
    var cardioWorkouts: Int = 0
    var flexibilityWorkouts: Int = 0
    var uniqueExerciseIds: Set<String> = []
    var morningWorkouts: Int = 0
    var mealLoggingStreak: Int = 0
    var lastWorkoutDate: Date?
    
    static func xpForLevel(_ level: Int) -> Int {
        Int(100 * pow(1.5, Double(level - 1)))
    }
    
    var xpProgress: Double {
        let currentLevelXP = Self.xpForLevel(level)
        let nextLevelXP = Self.xpForLevel(level + 1)
        return Double(xp - currentLevelXP) / Double(nextLevelXP - currentLevelXP)
    }
    
    var xpToNextLevel: Int {
        Self.xpForLevel(level + 1) - xp
    }
}

// MARK: - Achievement
struct Achievement: Codable, Identifiable {
    let id: String
    let name: String
    let description: String
    let icon: String
    let xpReward: Int
    var unlocked: Bool = false
    var unlockedAt: Date?
    
    static let allAchievements: [Achievement] = [
        Achievement(id: "first_workout", name: "First Steps", description: "Complete your first workout", icon: "🎯", xpReward: 50),
        Achievement(id: "week_streak_1", name: "Week Warrior", description: "Complete 7 days in a row", icon: "🔥", xpReward: 200),
        Achievement(id: "week_streak_4", name: "Monthly Master", description: "Complete 28 days in a row", icon: "💪", xpReward: 500),
        Achievement(id: "early_bird", name: "Early Bird", description: "Complete 5 morning workouts", icon: "🌅", xpReward: 100),
        Achievement(id: "strength_10", name: "Iron Will", description: "Complete 10 strength workouts", icon: "🏋️", xpReward: 150),
        Achievement(id: "strength_50", name: "Muscle Bound", description: "Complete 50 strength workouts", icon: "💎", xpReward: 400),
        Achievement(id: "cardio_10", name: "Heart of Gold", description: "Complete 10 cardio sessions", icon: "❤️", xpReward: 150),
        Achievement(id: "flex_master", name: "Flex Master", description: "Complete 20 flexibility sessions", icon: "🧘", xpReward: 200),
        Achievement(id: "perfect_week", name: "Perfect Week", description: "Hit all scheduled workouts in a week", icon: "⭐", xpReward: 250),
        Achievement(id: "comeback_kid", name: "Comeback Kid", description: "Return after missing 3+ days", icon: "🔄", xpReward: 75),
        Achievement(id: "variety", name: "Jack of All Trades", description: "Try 20 different exercises", icon: "🎭", xpReward: 175),
        Achievement(id: "nutrition_7", name: "Clean Eater", description: "Log meals for 7 days straight", icon: "🥗", xpReward: 100),
        Achievement(id: "level_5", name: "Rising Star", description: "Reach Level 5", icon: "⬆️", xpReward: 0),
        Achievement(id: "level_10", name: "Fitness Legend", description: "Reach Level 10", icon: "👑", xpReward: 0),
        Achievement(id: "social_sync", name: "Connected", description: "Sync with Apple Health, Strava, or Garmin", icon: "📱", xpReward: 50),
    ]
}

// MARK: - Nutrition
struct Food: Codable, Identifiable, Hashable {
    let id: UUID
    let name: String
    let serving: String
    let category: FoodCategory
    let quality: FoodQuality
    
    init(id: UUID = UUID(), name: String, serving: String, category: FoodCategory, quality: FoodQuality) {
        self.id = id
        self.name = name
        self.serving = serving
        self.category = category
        self.quality = quality
    }
}

enum FoodCategory: String, Codable, CaseIterable {
    case protein = "Protein"
    case carbs = "Carbs"
    case fats = "Fats"
    case vegetables = "Vegetables"
    case snacks = "Snacks"
    
    var color: Color {
        switch self {
        case .protein: return .red
        case .carbs: return .orange
        case .fats: return .yellow
        case .vegetables: return .green
        case .snacks: return .purple
        }
    }
}

enum FoodQuality: String, Codable {
    case excellent
    case good
    case moderate
    
    var color: Color {
        switch self {
        case .excellent: return .green
        case .good: return .blue
        case .moderate: return .orange
        }
    }
}

struct MealEntry: Codable, Identifiable {
    let id: UUID
    let food: Food
    let mealType: MealType
    let timestamp: Date
    
    init(id: UUID = UUID(), food: Food, mealType: MealType, timestamp: Date = Date()) {
        self.id = id
        self.food = food
        self.mealType = mealType
        self.timestamp = timestamp
    }
}

enum MealType: String, Codable, CaseIterable {
    case breakfast = "Breakfast"
    case lunch = "Lunch"
    case dinner = "Dinner"
    case snacks = "Snacks"
    
    var icon: String {
        switch self {
        case .breakfast: return "sunrise.fill"
        case .lunch: return "sun.max.fill"
        case .dinner: return "moon.fill"
        case .snacks: return "leaf.fill"
        }
    }
}

struct DailyNutrition: Codable, Identifiable {
    let id: UUID
    let date: Date
    var meals: [MealEntry]
    var waterGlasses: Int
    
    init(id: UUID = UUID(), date: Date = Date(), meals: [MealEntry] = [], waterGlasses: Int = 0) {
        self.id = id
        self.date = date
        self.meals = meals
        self.waterGlasses = waterGlasses
    }
}

// MARK: - Connected Apps
struct ConnectedApp: Identifiable {
    let id: String
    let name: String
    let icon: String
    let color: Color
    var isConnected: Bool
    var lastSync: Date?
}

// MARK: - Penalty
struct Penalty: Codable, Identifiable {
    let id: UUID
    let date: Date
    let reason: String
    let xpLost: Int
    
    init(id: UUID = UUID(), date: Date = Date(), reason: String, xpLost: Int) {
        self.id = id
        self.date = date
        self.reason = reason
        self.xpLost = xpLost
    }
}
