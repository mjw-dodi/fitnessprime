import Foundation

/// Generates a 24-week Galloway-style marathon training plan calibrated
/// to the user's starting state and race date. Conservative for 50+:
/// 8% weekly volume increase, walk-break progression every 4 weeks,
/// deload every 4th week (cuts long run 30%).
struct GallowayPlanGenerator {

    /// Generate a full plan from race date and starting state.
    static func generate(race: MarathonRace, startingState: PlanStartingState) -> MarathonPlan {
        let calendar = Calendar.current

        // Plan starts 24 weeks (168 days) before race
        let planStart = calendar.date(byAdding: .day, value: -168, to: race.date)
            ?? race.date.addingTimeInterval(-168 * 86400)
        // Anchor to the Monday of that week
        let weekStartDate = mondayBefore(planStart, calendar: calendar)

        var allDays: [TrainingDay] = []

        for week in 1...24 {
            guard let weekStart = calendar.date(byAdding: .day, value: (week - 1) * 7, to: weekStartDate) else { continue }
            let weeklyPlan = generateWeek(
                weekNumber: week,
                weekStartDate: weekStart,
                race: race,
                startingState: startingState,
                calendar: calendar
            )
            allDays.append(contentsOf: weeklyPlan)
        }

        return MarathonPlan(
            race: race,
            trainingDays: allDays,
            generatedAt: Date(),
            startingState: startingState
        )
    }

    // MARK: - Per-Week Generation

    private static func generateWeek(
        weekNumber: Int,
        weekStartDate: Date,
        race: MarathonRace,
        startingState: PlanStartingState,
        calendar: Calendar
    ) -> [TrainingDay] {
        var days: [TrainingDay] = []

        let longRunMiles = longRunDistance(for: weekNumber, startingLongest: startingState.startingLongestMiles)
        let shortRunMiles = shortRunDistance(for: weekNumber, longRun: longRunMiles)
        let mediumRunMiles = mediumRunDistance(for: weekNumber, longRun: longRunMiles)
        let intervals = intervalScheme(for: weekNumber, starting: startingState.startingIntervals)

        // Day-by-day, Monday-start week
        for offset in 0..<7 {
            guard let date = calendar.date(byAdding: .day, value: offset, to: weekStartDate) else { continue }
            let weekday = weekdayFromDate(date, calendar: calendar)

            let run = workoutForDay(
                weekday: weekday,
                longRunDay: startingState.longRunDay,
                weekNumber: weekNumber,
                shortRunMiles: shortRunMiles,
                mediumRunMiles: mediumRunMiles,
                longRunMiles: longRunMiles,
                intervals: intervals,
                isRaceWeek: weekNumber == 24
            )

            // Strength allowed on easy/short days, NOT on long runs or race day
            let allowStrength = run.type == .easyShort || run.type == .easyMedium

            days.append(TrainingDay(
                date: date,
                weekNumber: weekNumber,
                dayOfWeek: weekday,
                run: run,
                allowStrength: allowStrength
            ))
        }

        return days
    }

    // MARK: - Distance Algorithms

    /// Long run progression with deload every 4th week.
    /// Starts at user's current longest, builds to 24-26mi, then tapers.
    private static func longRunDistance(for week: Int, startingLongest: Double) -> Double {
        // Build phases: ramp up to peak around week 19, taper to race
        // Deload weeks: 4, 8, 12, 16, 20 (30% reduction)
        let progression: [Double] = [
            startingLongest,        // W1 = user's current longest (e.g., 6)
            startingLongest + 1,    // W2
            startingLongest + 2,    // W3
            startingLongest - 1,    // W4 DELOAD
            startingLongest + 3,    // W5
            startingLongest + 4,    // W6
            startingLongest + 5,    // W7
            startingLongest + 1,    // W8 DELOAD
            startingLongest + 6,    // W9
            startingLongest + 8,    // W10
            startingLongest + 10,   // W11
            startingLongest + 4,    // W12 DELOAD (mid-plan checkpoint)
            startingLongest + 11,   // W13
            startingLongest + 13,   // W14
            startingLongest + 15,   // W15
            startingLongest + 6,    // W16 DELOAD
            startingLongest + 16,   // W17
            startingLongest + 18,   // W18 (peak ~24mi for 6mi start)
            startingLongest + 20,   // W19 (peak ~26mi)
            startingLongest + 8,    // W20 DELOAD
            startingLongest + 14,   // W21
            startingLongest + 6,    // W22 (taper)
            startingLongest + 2,    // W23 (taper)
            26.2                    // W24 RACE DAY
        ]

        let index = max(0, min(progression.count - 1, week - 1))
        let value = progression[index]
        return max(2, value)  // Floor at 2 miles
    }

    /// Tuesday short run: roughly 30-40% of long run
    private static func shortRunDistance(for week: Int, longRun: Double) -> Double {
        if week == 24 { return 2 }  // Race week
        if week == 23 { return 3 }
        if week == 22 { return 3 }
        let pct = 0.30 + min(0.10, Double(week) / 240.0)  // 30%→40% over plan
        return (longRun * pct).rounded(.toNearestOrEven)
    }

    /// Thursday medium run: roughly 40-50% of long run
    private static func mediumRunDistance(for week: Int, longRun: Double) -> Double {
        if week == 24 { return 0 }  // Race week, no Thursday run
        if week >= 22 { return 3 }
        let pct = 0.40 + min(0.10, Double(week) / 240.0)
        return (longRun * pct).rounded(.toNearestOrEven)
    }

    /// Walk-break progression — conservative for 50+
    /// Lengthens run interval every ~4 weeks
    private static func intervalScheme(for week: Int, starting: RunIntervalScheme) -> RunIntervalScheme {
        // Add 30s to run interval every 4 weeks, keep walk at starting value
        let bonusBlocks = max(0, (week - 1) / 4)
        let runSec = starting.runSeconds + (bonusBlocks * 30)
        // Cap progression: target 3:30 / 0:30 by race
        let cappedRun = min(runSec, 210)  // 3:30 max
        return RunIntervalScheme(runSeconds: cappedRun, walkSeconds: starting.walkSeconds)
    }

    // MARK: - Day Assignment

    private static func workoutForDay(
        weekday: Weekday,
        longRunDay: Weekday,
        weekNumber: Int,
        shortRunMiles: Double,
        mediumRunMiles: Double,
        longRunMiles: Double,
        intervals: RunIntervalScheme,
        isRaceWeek: Bool
    ) -> RunWorkout {
        // RACE DAY
        if isRaceWeek && weekday == longRunDay {
            return RunWorkout(
                type: .race,
                targetMiles: 26.2,
                intervals: intervals,
                notes: "🏁 RACE DAY — execute your plan. Trust the training."
            )
        }

        // Long run day
        if weekday == longRunDay {
            return RunWorkout(
                type: weekNumber >= 22 ? .taperRun : .longRun,
                targetMiles: longRunMiles,
                intervals: intervals,
                notes: weekNumber >= 22 ? "Easy taper pace. Stay loose." : "Time on feet matters more than pace."
            )
        }

        // Mid-week runs: Tuesday short, Thursday medium
        if weekday == .tuesday {
            return RunWorkout(
                type: .easyShort,
                targetMiles: shortRunMiles,
                intervals: intervals,
                notes: "Easy effort. Conversational pace."
            )
        }
        if weekday == .thursday && mediumRunMiles > 0 {
            return RunWorkout(
                type: .easyMedium,
                targetMiles: mediumRunMiles,
                intervals: intervals,
                notes: "Easy effort. Build aerobic base."
            )
        }

        // Sunday: cross-train (after Saturday long run, active recovery)
        if weekday == .sunday {
            return RunWorkout(
                type: .crossTrain,
                targetMiles: 0,
                intervals: intervals,
                notes: "Easy walk, bike, yoga, or full rest. Listen to your body."
            )
        }

        // Other days: rest (open for strength workouts)
        return RunWorkout(
            type: .rest,
            targetMiles: 0,
            intervals: intervals,
            notes: "Rest day. Strength training OK."
        )
    }

    // MARK: - Date Helpers

    private static func mondayBefore(_ date: Date, calendar: Calendar) -> Date {
        var cal = calendar
        cal.firstWeekday = 2  // Monday
        let comps = cal.dateComponents([.yearForWeekOfYear, .weekOfYear], from: date)
        return cal.date(from: comps) ?? date
    }

    private static func weekdayFromDate(_ date: Date, calendar: Calendar) -> Weekday {
        let comp = calendar.component(.weekday, from: date)
        // Calendar uses 1=Sunday ... 7=Saturday
        switch comp {
        case 1: return .sunday
        case 2: return .monday
        case 3: return .tuesday
        case 4: return .wednesday
        case 5: return .thursday
        case 6: return .friday
        case 7: return .saturday
        default: return .monday
        }
    }
}
