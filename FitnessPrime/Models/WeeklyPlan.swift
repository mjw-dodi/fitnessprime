import Foundation

// MARK: - Weekly Plan (runs + strength in one week)

/// What a strength day should emphasise, placed around the long run.
enum StrengthFocus: String {
    case legs = "Legs & hips"
    case upper = "Upper body"
    case upperLight = "Upper body & core, light"

    private static let lowerKeywords = ["quad", "glute", "hamstring", "calf", "calves", "leg", "hip"]
    private static let upperKeywords = ["chest", "back", "shoulder", "bicep", "tricep", "delt", "arm", "core", "oblique"]

    /// Whether a catalog exercise fits this focus, judged by its muscle labels.
    func matches(_ exercise: Exercise) -> Bool {
        let keywords = self == .legs ? Self.lowerKeywords : Self.upperKeywords
        let isLower = exercise.muscles.contains { muscle in Self.lowerKeywords.contains { muscle.contains($0) } }
        if self != .legs && isLower { return false }
        return exercise.muscles.contains { muscle in keywords.contains { muscle.contains($0) } }
    }

    /// Grialou routines that belong on this kind of day.
    func allows(routineId: String) -> Bool {
        self == .legs ? routineId == "legs" : routineId != "legs"
    }
}

struct PlannedRun: Equatable {
    let title: String
    let miles: Double
    let isLong: Bool

    var text: String {
        let distance = miles == miles.rounded() ? "\(Int(miles)) mi" : String(format: "%.1f mi", miles)
        return "\(title) · \(distance)"
    }
}

struct WeekPlanDay: Identifiable {
    let date: Date
    let run: PlannedRun?
    let strength: StrengthFocus?
    /// Shown on days with neither a run nor strength.
    let restNote: String

    var id: Date { date }
}

struct WeekPlan {
    enum Phase: Equatable {
        case base
        case build(week: Int)
    }

    let days: [WeekPlanDay]
    let phase: Phase
    let isLighterWeek: Bool

    var title: String {
        switch phase {
        case .base: return "Base phase"
        case let .build(week): return "Marathon build · Week \(week) of 24"
        }
    }

    func day(on date: Date, calendar: Calendar = .current) -> WeekPlanDay? {
        days.first { calendar.isDate($0.date, inSameDayAs: date) }
    }
}

enum WeeklyPlanner {
    private static let marathonPlanKey = "fitnessprime.marathon.plan"

    /// The marathon plan as last saved by the Training tab.
    static func savedMarathonPlan() -> MarathonPlan? {
        guard let data = UserDefaults.standard.data(forKey: marathonPlanKey) else { return nil }
        return try? JSONDecoder().decode(MarathonPlan.self, from: data)
    }

    /// The Monday-to-Sunday week containing `date`. Inside the 24-week marathon
    /// build the runs come from that plan; otherwise it is a base-phase week of
    /// two easy runs and a long run sized from the runner's own starting numbers.
    static func plan(for date: Date = Date(), marathon: MarathonPlan?, calendar: Calendar = .current) -> WeekPlan {
        var mondayCalendar = calendar
        mondayCalendar.firstWeekday = 2
        let weekStart = mondayCalendar.dateInterval(of: .weekOfYear, for: date)?.start ?? calendar.startOfDay(for: date)
        let dates = (0..<7).compactMap { calendar.date(byAdding: .day, value: $0, to: weekStart) }
        let longRunDay = marathon?.startingState.longRunDay ?? .saturday

        let buildDays = dates.compactMap { day in
            marathon?.trainingDays.first { calendar.isDate($0.date, inSameDayAs: day) }
        }
        if buildDays.count == dates.count, let week = buildDays.first?.weekNumber {
            return buildWeek(buildDays, week: week, longRunDay: longRunDay, calendar: calendar)
        }
        return baseWeek(dates, marathon: marathon, longRunDay: longRunDay, calendar: calendar)
    }

    // MARK: Base phase

    private static func baseWeek(_ dates: [Date], marathon: MarathonPlan?, longRunDay: Weekday, calendar: Calendar) -> WeekPlan {
        let longMiles = marathon?.startingState.startingLongestMiles ?? 5
        let weeklyMiles = marathon?.startingState.startingWeeklyMiles ?? 10
        let easyMiles = max(2, ((weeklyMiles - longMiles) / 2).rounded())

        let days = dates.map { date -> WeekPlanDay in
            switch daysAfterLongRun(date, longRunDay: longRunDay, calendar: calendar) {
            case 0: return WeekPlanDay(date: date, run: PlannedRun(title: "Long easy run", miles: longMiles, isLong: true), strength: nil, restNote: "")
            case 2: return WeekPlanDay(date: date, run: nil, strength: .legs, restNote: "")
            case 3, 5: return WeekPlanDay(date: date, run: PlannedRun(title: "Easy run", miles: easyMiles, isLong: false), strength: nil, restNote: "")
            case 4: return WeekPlanDay(date: date, run: nil, strength: .upper, restNote: "")
            case 6: return WeekPlanDay(date: date, run: nil, strength: .upperLight, restNote: "")
            default: return WeekPlanDay(date: date, run: nil, strength: nil, restNote: "Rest or an easy walk")
            }
        }
        return WeekPlan(days: days, phase: .base, isLighterWeek: false)
    }

    // MARK: Marathon build

    private static func buildWeek(_ trainingDays: [TrainingDay], week: Int, longRunDay: Weekday, calendar: Calendar) -> WeekPlan {
        let isRaceWeek = week >= 24
        let isLighterWeek = week % 4 == 0 && !isRaceWeek
        var legsPlaced = false
        var strengthCount = 0

        let days = trainingDays.map { day -> WeekPlanDay in
            switch day.run.type {
            case .rest:
                // Strength goes on run-free days: legs well clear of the long run,
                // light upper work the day before it, and less in lighter weeks.
                let gap = daysAfterLongRun(day.date, longRunDay: longRunDay, calendar: calendar)
                var focus: StrengthFocus?
                if isRaceWeek {
                    focus = strengthCount == 0 ? .upperLight : nil
                } else if gap == 6 {
                    focus = isLighterWeek ? nil : .upperLight
                } else if !legsPlaced, (2...4).contains(gap) {
                    focus = .legs
                    legsPlaced = true
                } else {
                    focus = .upper
                }
                if focus != nil { strengthCount += 1 }
                return WeekPlanDay(date: day.date, run: nil, strength: focus, restNote: "Rest")
            case .crossTrain:
                return WeekPlanDay(date: day.date, run: nil, strength: nil, restNote: "Easy walk, bike or rest")
            default:
                let run = PlannedRun(title: day.run.type.rawValue, miles: day.run.targetMiles,
                                     isLong: day.run.type == .longRun || day.run.type == .race)
                return WeekPlanDay(date: day.date, run: run, strength: nil, restNote: "")
            }
        }
        return WeekPlan(days: days, phase: .build(week: week), isLighterWeek: isLighterWeek)
    }

    /// 0 on the long-run day, 1 the day after, … 6 the day before.
    private static func daysAfterLongRun(_ date: Date, longRunDay: Weekday, calendar: Calendar) -> Int {
        let weekdayIndex = calendar.component(.weekday, from: date) - 1          // 0 = Sunday
        let longIndex = Weekday.allCases.firstIndex(of: longRunDay) ?? 6          // allCases starts at Sunday
        return (weekdayIndex - longIndex + 7) % 7
    }
}
