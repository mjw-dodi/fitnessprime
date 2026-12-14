import SwiftUI

struct AdherenceCard: View {
    let adherence: Double  // 0.0 - 1.0
    let days: [TrainingDay]
    
    private var completedCount: Int {
        days.filter { $0.completed && $0.run.type != .rest }.count
    }
    
    private var totalScheduled: Int {
        days.filter { $0.run.type != .rest && $0.run.type != .crossTrain }.count
    }
    
    private var pastRunsCount: Int {
        // Runs already due (today or earlier this week, not counting future days)
        let today = Calendar.current.startOfDay(for: Date())
        return days.filter {
            $0.run.type != .rest &&
            $0.run.type != .crossTrain &&
            Calendar.current.startOfDay(for: $0.date) <= today
        }.count
    }
    
    private var pastRunsCompleted: Int {
        let today = Calendar.current.startOfDay(for: Date())
        return days.filter {
            $0.completed &&
            $0.run.type != .rest &&
            Calendar.current.startOfDay(for: $0.date) <= today
        }.count
    }
    
    private var adjustedAdherence: Double {
        // Adherence over runs already due, not all week
        guard pastRunsCount > 0 else { return 1.0 }  // Nothing due yet → 100%
        return Double(pastRunsCompleted) / Double(pastRunsCount)
    }
    
    private var percentText: String {
        "\(Int(adjustedAdherence * 100))%"
    }
    
    private var statusText: String {
        if pastRunsCount == 0 {
            return "First runs scheduled later this week."
        }
        if adjustedAdherence >= 0.9 { return "Excellent — stay the course." }
        if adjustedAdherence >= 0.75 { return "On track." }
        if adjustedAdherence >= 0.5 { return "Behind plan. Don't try to make up runs — adjust forward." }
        return "Significantly off plan. Consider re-anchoring."
    }
    
    private var statusColor: Color {
        if pastRunsCount == 0 { return .secondary }
        if adjustedAdherence >= 0.9 { return .green }
        if adjustedAdherence >= 0.75 { return .blue }
        if adjustedAdherence >= 0.5 { return .orange }
        return .red
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Weekly Adherence")
                    .font(.headline)
                Spacer()
                Text(percentText)
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(statusColor)
            }
            
            SwiftUI.ProgressView(value: adjustedAdherence)
                .tint(statusColor)
            
            Text("\(completedCount) of \(totalScheduled) runs completed this week")
                .font(.caption)
                .foregroundColor(.secondary)
            
            Text(statusText)
                .font(.caption)
                .foregroundColor(statusColor)
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.05), radius: 4, x: 0, y: 2)
    }
}
