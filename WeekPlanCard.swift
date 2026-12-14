import SwiftUI

/// The whole week at a glance: each day's run or strength session, with a
/// tick once it's done.
struct WeekPlanCard: View {
    @EnvironmentObject var viewModel: AppViewModel
    @ObservedObject private var healthKit = HealthKitManager.shared
    let plan: WeekPlan
    let marathonDays: [TrainingDay]

    private let calendar = Calendar.current

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Week Plan")
                    .font(.headline)
                Spacer()
                Text(plan.isLighterWeek ? "\(plan.title) · lighter week" : plan.title)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            ForEach(plan.days) { day in
                row(day)
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.05), radius: 4, x: 0, y: 2)
    }

    private func row(_ day: WeekPlanDay) -> some View {
        let isToday = calendar.isDateInToday(day.date)
        return HStack(spacing: 12) {
            Text(day.date.formatted(.dateTime.weekday(.abbreviated)))
                .font(.subheadline)
                .fontWeight(isToday ? .bold : .regular)
                .foregroundColor(isToday ? .blue : .secondary)
                .frame(width: 40, alignment: .leading)

            Image(systemName: day.run != nil ? "figure.run" : day.strength != nil ? "dumbbell.fill" : "moon.zzz")
                .font(.caption)
                .foregroundColor(day.run != nil ? .blue : day.strength != nil ? .orange : .secondary)
                .frame(width: 20)

            Text(day.run?.text ?? day.strength.map { "Strength · \($0.rawValue)" } ?? day.restNote)
                .font(.subheadline)
                .fontWeight(isToday ? .semibold : .regular)
                .foregroundColor(day.run == nil && day.strength == nil ? .secondary : .primary)

            Spacer()

            if isDone(day) {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundColor(.green)
                    .accessibilityLabel("Done")
            }
        }
    }

    private func isDone(_ day: WeekPlanDay) -> Bool {
        if day.run != nil {
            let loggedInPlan = marathonDays.contains { calendar.isDate($0.date, inSameDayAs: day.date) && $0.completed }
            let ranInHealth = healthKit.recentExternalWorkouts.contains {
                $0.activityType == .running && calendar.isDate($0.startDate, inSameDayAs: day.date)
            }
            return loggedInPlan || ranInHealth
        }
        if day.strength != nil {
            return viewModel.workoutHistory.contains {
                calendar.isDate($0.completedAt ?? $0.date, inSameDayAs: day.date)
            }
        }
        return false
    }
}
