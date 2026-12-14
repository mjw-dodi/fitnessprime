import SwiftUI

struct TodayRunCard: View {
    let day: TrainingDay
    @ObservedObject var viewModel: MarathonViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: day.run.type.icon)
                    .font(.title2)
                    .foregroundColor(.blue)
                Text("Today — Week \(day.weekNumber) of 24")
                    .font(.headline)
                Spacer()
                if day.completed {
                    Label("Done", systemImage: "checkmark.circle.fill")
                        .foregroundColor(.green)
                        .font(.caption)
                }
            }

            Text(day.run.type.rawValue)
                .font(.title)
                .fontWeight(.bold)

            HStack(spacing: 24) {
                if day.run.targetMiles > 0 {
                    VStack(alignment: .leading) {
                        Text("Distance").font(.caption).foregroundColor(.secondary)
                        Text(day.run.displayMiles).font(.title2).fontWeight(.semibold)
                    }
                }
                if day.run.type != .rest && day.run.type != .crossTrain {
                    VStack(alignment: .leading) {
                        Text("Intervals").font(.caption).foregroundColor(.secondary)
                        Text(day.run.intervals.display).font(.title2).fontWeight(.semibold)
                    }
                }
            }

            if let notes = day.run.notes {
                Text(notes)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .padding(.top, 4)
            }

            // Auto-matched indicator
            if day.wasAutoMatched {
                Label("Auto-matched from Apple Health", systemImage: "applewatch")
                    .font(.caption2)
                    .foregroundColor(.green)
            }

            // Manual complete button
            if !day.completed && day.run.type != .rest {
                Button(action: {
                    viewModel.markTodayComplete()
                }) {
                    Text("Mark Complete")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(Color.blue)
                        .cornerRadius(10)
                }
                .padding(.top, 4)
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.05), radius: 4, x: 0, y: 2)
    }
}
