import Foundation

// MARK: - Race
struct MarathonRace: Codable, Equatable {
    var name: String = "NYC Marathon 2026"
    var date: Date  // race day
    var targetFinishTime: TimeInterval  // seconds; e.g. 5*3600 = 18000
    var lastMarathonTime: TimeInterval?  // seconds, for plan calibration
    var lastMarathonDate: Date?
    var courseNotes: String?  // For Phase 4b
}

// MARK: - Run Interval Scheme (Galloway run/walk)
struct RunIntervalScheme: Codable, Equatable {
    var runSeconds: Int    // e.g., 60 for 1:00
    var walkSeconds: Int   // e.g., 30 for 0:30

    var display: String {
        let runMin = runSeconds / 60
        let runSec = runSeconds % 60
        let walkMin = walkSeconds / 60
        let walkSec = walkSeconds % 60
        let runStr = runSec == 0 ? "\(runMin):00" : String(format: "%d:%02d", runMin, runSec)
        let walkStr = walkSec == 0 ? "\(walkMin):00" : String(format: "%d:%02d", walkMin, walkSec)
        return "\(runStr) / \(walkStr)"
    }
}

// MARK: - Run Workout Types
enum RunWorkoutType: String, Codable, CaseIterable {
    case easyShort = "Easy Short"     // 2-4 miles
    case easyMedium = "Easy Medium"   // 3-5 miles, mid-week
    case longRun = "Long Run"         // weekly long run, progressing
    case taperRun = "Taper Run"       // race week
    case rest = "Rest"                // no run
    case crossTrain = "Cross-Train"   // walk/bike/yoga
    case race = "RACE DAY"            // the marathon

    var icon: String {
        switch self {
        case .easyShort, .easyMedium: return "figure.run"
        case .longRun: return "figure.run.circle.fill"
        case .taperRun: return "figure.run.circle"
        case .rest: return "moon.zzz.fill"
        case .crossTrain: return "figure.cooldown"
        case .race: return "flag.checkered"
        }
    }
}

// MARK: - Run Workout Prescription
struct RunWorkout: Codable, Identifiable, Equatable {
    var id: UUID = UUID()
    let type: RunWorkoutType
    let targetMiles: Double      // 0 for rest days
    let intervals: RunIntervalScheme  // Galloway intervals
    let notes: String?

    var displayMiles: String {
        if targetMiles == 0 { return "—" }
        if targetMiles == targetMiles.rounded() {
            return "\(Int(targetMiles)) mi"
        } else {
            return String(format: "%.1f mi", targetMiles)
        }
    }
}

// MARK: - Training Day
struct TrainingDay: Codable, Identifiable, Equatable {
    var id: UUID = UUID()
    let date: Date
    let weekNumber: Int  // 1-24
    let dayOfWeek: Weekday
    let run: RunWorkout
    var allowStrength: Bool = false  // Secondary strength OK on this day

    // Completion tracking
    var completed: Bool = false
    var completedDistance: Double?  // From Apple Health sync
    var completedDuration: TimeInterval?
    var completedAt: Date?
    var sourceWorkoutUUID: UUID?  // Reference to HKWorkout if matched

    /// Whether this day was matched to an external workout (Garmin/Apple Watch)
    var wasAutoMatched: Bool {
        completed && sourceWorkoutUUID != nil
    }
}

// MARK: - Marathon Plan
struct MarathonPlan: Codable, Equatable {
    var race: MarathonRace
    var trainingDays: [TrainingDay]  // 24 weeks × 7 days = 168 entries
    var generatedAt: Date
    var startingState: PlanStartingState

    /// Find today's training day (compares calendar dates, ignores time-of-day)
    func todaysDay(calendar: Calendar = .current) -> TrainingDay? {
        let today = calendar.startOfDay(for: Date())
        return trainingDays.first { calendar.startOfDay(for: $0.date) == today }
    }

    /// Find this week's days (week number matches today's week)
    func currentWeek(calendar: Calendar = .current) -> [TrainingDay] {
        guard let today = todaysDay() else { return [] }
        let week = today.weekNumber
        return trainingDays.filter { $0.weekNumber == week }
    }

    /// Adherence over the past N days (default 7 - this week so far)
    func recentAdherence(days: Int = 7, calendar: Calendar = .current) -> Double {
        let today = calendar.startOfDay(for: Date())
        guard let startDate = calendar.date(byAdding: .day, value: -days, to: today) else { return 0 }
        let recent = trainingDays.filter {
            let d = calendar.startOfDay(for: $0.date)
            return d >= startDate && d <= today && $0.run.type != .rest
        }
        guard !recent.isEmpty else { return 1.0 }
        let completed = recent.filter { $0.completed }.count
        return Double(completed) / Double(recent.count)
    }
}

// MARK: - Starting State (snapshot of inputs when plan was generated)
struct PlanStartingState: Codable, Equatable {
    var startingWeeklyMiles: Double
    var startingLongestMiles: Double
    var startingIntervals: RunIntervalScheme
    var longRunDay: Weekday
}
