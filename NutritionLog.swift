import Foundation

// MARK: - Totals

struct MacroTotals: Equatable {
    var calories: Double = 0
    var protein: Double = 0
    var carbs: Double = 0
    var fat: Double = 0

    static func + (a: MacroTotals, b: MacroTotals) -> MacroTotals {
        MacroTotals(calories: a.calories + b.calories, protein: a.protein + b.protein,
                    carbs: a.carbs + b.carbs, fat: a.fat + b.fat)
    }
}

// MARK: - Log entry

/// One logged food. Nutrition is copied in per serving, so later edits to a
/// food never change what was eaten on a past day.
struct FoodLogEntry: Identifiable, Codable, Equatable {
    var id = UUID()
    var day: String
    var meal: MealType
    var name: String
    var serving: String
    var servings: Double
    var calories: Double
    var protein: Double
    var carbs: Double
    var fat: Double
    var loggedAt = Date()

    var totals: MacroTotals {
        MacroTotals(calories: calories * servings, protein: protein * servings,
                    carbs: carbs * servings, fat: fat * servings)
    }
}

extension MealType: Identifiable {
    var id: String { rawValue }
}

// MARK: - Settings

enum NutritionGoal: String, Codable, CaseIterable, Identifiable {
    case loseFat = "Lose fat"
    case maintain = "Maintain"
    case build = "Build muscle"

    var id: String { rawValue }

    /// Calories added to maintenance on an ordinary day.
    var calorieAdjustment: Double {
        switch self {
        case .loseFat: return -400
        case .maintain: return 0
        case .build: return 250
        }
    }

    var proteinPerKg: Double { self == .loseFat ? 2.0 : 1.8 }
}

enum DailyActivity: String, Codable, CaseIterable, Identifiable {
    case sitting = "Mostly sitting"
    case someWalking = "Some walking"
    case onFeet = "On my feet"

    var id: String { rawValue }

    /// Multiplier on resting needs, before any planned training is added.
    var factor: Double {
        switch self {
        case .sitting: return 1.25
        case .someWalking: return 1.35
        case .onFeet: return 1.5
        }
    }
}

struct NutritionSettings: Codable, Equatable {
    var goal: NutritionGoal = .maintain
    var activity: DailyActivity = .someWalking
    var useCustomTargets = false
    var customCalories: Double = 2200
    var customProtein: Double = 160
    var customCarbs: Double = 230
    var customFat: Double = 70
    var waterGoal = 8
}

// MARK: - Targets

struct DayTargets: Equatable {
    var calories: Double
    var protein: Double
    var carbs: Double
    var fat: Double
    /// Resting needs plus everyday activity.
    var baseCalories: Double
    /// Added for the day's planned run or strength session.
    var trainingCalories: Double
    /// Added or removed for the goal.
    var goalCalories: Double
    var dayLabel: String
    var isCustom: Bool
}

enum NutritionTargets {
    private static let kgPerLb = 0.45359237
    private static let cmPerInch = 2.54
    /// Net cost of running, kcal per kg per mile.
    private static let runKcalPerKgMile = 1.45
    /// Net cost of a strength session, kcal per kg per hour.
    private static let strengthKcalPerKgHour = 3.0
    private static let fatPerKg = 0.9
    private static let minimumCarbs = 75.0

    /// Daily calorie and macro targets. Resting needs use the Mifflin-St Jeor
    /// equation for men; the day's planned training is added on top.
    static func compute(weightLb: Double, heightInches: Double, age: Int, day: WeekPlanDay?,
                        strengthMinutes: Int, settings: NutritionSettings) -> DayTargets {
        let kg = max(40, weightLb * kgPerLb)
        let bmr = 10 * kg + 6.25 * heightInches * cmPerInch - 5 * Double(age) + 5
        let base = bmr * settings.activity.factor

        var training = 0.0
        var label = "Rest day"
        var isLongRun = false
        if let run = day?.run {
            training = kg * run.miles * runKcalPerKgMile
            isLongRun = run.isLong
            label = run.isLong ? "Long-run day" : "Run day"
        } else if let focus = day?.strength {
            let hours = Double(strengthMinutes) / 60
            training = kg * hours * strengthKcalPerKgHour * (focus == .upperLight ? 0.7 : 1)
            label = "Strength day"
        }

        // Never run a deficit on the long-run day: that run needs the fuel.
        let goalAdjustment = (isLongRun && settings.goal == .loseFat) ? 0 : settings.goal.calorieAdjustment

        if settings.useCustomTargets {
            return DayTargets(calories: settings.customCalories, protein: settings.customProtein,
                              carbs: settings.customCarbs, fat: settings.customFat,
                              baseCalories: base, trainingCalories: training, goalCalories: 0,
                              dayLabel: label, isCustom: true)
        }

        let calories = roundTo(max(bmr * 1.1, base + training + goalAdjustment), 10)
        let protein = roundTo(kg * settings.goal.proteinPerKg, 5)
        let fat = roundTo(kg * fatPerKg, 5)
        let carbs = roundTo(max(minimumCarbs, (calories - protein * 4 - fat * 9) / 4), 5)
        return DayTargets(calories: calories, protein: protein, carbs: carbs, fat: fat,
                          baseCalories: base, trainingCalories: training, goalCalories: goalAdjustment,
                          dayLabel: label, isCustom: false)
    }

    private static func roundTo(_ value: Double, _ step: Double) -> Double {
        (value / step).rounded() * step
    }
}

// MARK: - Store

/// The food log, saved as small JSON files so it survives app restarts.
@MainActor
final class NutritionStore: ObservableObject {
    static let shared = NutritionStore()

    @Published private(set) var entries: [FoodLogEntry] = []
    @Published private(set) var customFoods: [FoodItem] = []
    @Published private(set) var waterByDay: [String: Int] = [:]
    @Published var settings = NutritionSettings() {
        didSet { if settings != oldValue { save(settings, to: "settings.json") } }
    }

    private let folder: URL

    private init() {
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        folder = support.appendingPathComponent("Nutrition", isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)

        entries = load("entries.json") ?? []
        customFoods = load("customFoods.json") ?? []
        waterByDay = load("water.json") ?? [:]
        settings = load("settings.json") ?? NutritionSettings()
    }

    // MARK: Days

    static func dayKey(_ date: Date, calendar: Calendar = .current) -> String {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }

    func entries(on date: Date, meal: MealType? = nil) -> [FoodLogEntry] {
        let key = Self.dayKey(date)
        return entries.filter { $0.day == key && (meal == nil || $0.meal == meal) }
    }

    func totals(on date: Date, meal: MealType? = nil) -> MacroTotals {
        entries(on: date, meal: meal).reduce(MacroTotals()) { $0 + $1.totals }
    }

    func hasEntries(on date: Date) -> Bool {
        let key = Self.dayKey(date)
        return entries.contains { $0.day == key }
    }

    /// Consecutive days with something logged, ending today (or yesterday if today is still empty).
    var streakDays: Int {
        let calendar = Calendar.current
        let days = Set(entries.map(\.day))
        var date = Date()
        if !days.contains(Self.dayKey(date)) {
            guard let yesterday = calendar.date(byAdding: .day, value: -1, to: date) else { return 0 }
            date = yesterday
        }
        var count = 0
        while days.contains(Self.dayKey(date)) {
            count += 1
            guard let previous = calendar.date(byAdding: .day, value: -1, to: date) else { break }
            date = previous
        }
        return count
    }

    // MARK: Logging

    func log(_ food: FoodItem, servings: Double, meal: MealType, on date: Date) {
        entries.append(FoodLogEntry(day: Self.dayKey(date), meal: meal, name: food.name, serving: food.serving,
                                    servings: servings, calories: food.calories, protein: food.protein,
                                    carbs: food.carbs, fat: food.fat))
        saveEntries()
    }

    func update(_ entry: FoodLogEntry) {
        guard let index = entries.firstIndex(where: { $0.id == entry.id }) else { return }
        entries[index] = entry
        saveEntries()
    }

    func delete(_ entry: FoodLogEntry) {
        entries.removeAll { $0.id == entry.id }
        saveEntries()
    }

    /// Copies one meal from another day. Returns how many foods were copied.
    @discardableResult
    func copyMeal(_ meal: MealType, from source: Date, to target: Date) -> Int {
        let key = Self.dayKey(target)
        let copies = entries(on: source, meal: meal).map { original -> FoodLogEntry in
            var copy = original
            copy.id = UUID()
            copy.day = key
            copy.loggedAt = Date()
            return copy
        }
        guard !copies.isEmpty else { return 0 }
        entries.append(contentsOf: copies)
        saveEntries()
        return copies.count
    }

    /// Foods logged most recently, one per distinct food.
    var recentFoods: [FoodItem] {
        var seen = Set<String>()
        var result: [FoodItem] = []
        for entry in entries.sorted(by: { $0.loggedAt > $1.loggedAt }) {
            let key = entry.name + "|" + entry.serving
            guard seen.insert(key).inserted else { continue }
            result.append(FoodItem(id: "recent:" + key, name: entry.name, serving: entry.serving,
                                   calories: entry.calories, protein: entry.protein,
                                   carbs: entry.carbs, fat: entry.fat, group: .custom))
            if result.count == 20 { break }
        }
        return result
    }

    // MARK: Custom foods

    func saveCustomFood(_ food: FoodItem) {
        if let index = customFoods.firstIndex(where: { $0.id == food.id }) {
            customFoods[index] = food
        } else {
            customFoods.insert(food, at: 0)
        }
        save(customFoods, to: "customFoods.json")
    }

    func deleteCustomFood(_ food: FoodItem) {
        customFoods.removeAll { $0.id == food.id }
        save(customFoods, to: "customFoods.json")
    }

    // MARK: Water

    func water(on date: Date) -> Int {
        waterByDay[Self.dayKey(date)] ?? 0
    }

    func setWater(_ glasses: Int, on date: Date) {
        waterByDay[Self.dayKey(date)] = max(0, min(20, glasses))
        save(waterByDay, to: "water.json")
    }

    // MARK: Reset

    func resetAll() {
        entries = []
        customFoods = []
        waterByDay = [:]
        settings = NutritionSettings()
        saveEntries()
        save(customFoods, to: "customFoods.json")
        save(waterByDay, to: "water.json")
    }

    // MARK: Files

    private func saveEntries() {
        save(entries, to: "entries.json")
    }

    private func save<T: Encodable>(_ value: T, to file: String) {
        guard let data = try? JSONEncoder().encode(value) else { return }
        try? data.write(to: folder.appendingPathComponent(file), options: .atomic)
    }

    private func load<T: Decodable>(_ file: String) -> T? {
        guard let data = try? Data(contentsOf: folder.appendingPathComponent(file)) else { return nil }
        return try? JSONDecoder().decode(T.self, from: data)
    }
}
