import SwiftUI

struct WeekCalendarCard: View {
    let days: [TrainingDay]
    @State private var selectedDay: TrainingDay?
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("This Week")
                .font(.headline)
            
            HStack(spacing: 6) {
                ForEach(days) { day in
                    Button(action: {
                        selectedDay = day
                    }) {
                        DayCell(day: day)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.05), radius: 4, x: 0, y: 2)
        .sheet(item: $selectedDay) { day in
            DayDetailSheet(day: day)
        }
    }
}

struct DayCell: View {
    let day: TrainingDay
    
    var isToday: Bool {
        Calendar.current.isDateInToday(day.date)
    }
    
    var body: some View {
        VStack(spacing: 4) {
            Text(day.dayOfWeek.initial)
                .font(.caption2)
                .foregroundColor(.secondary)
            
            ZStack {
                Circle()
                    .fill(backgroundColor)
                    .frame(width: 36, height: 36)
                
                if day.completed {
                    Image(systemName: "checkmark")
                        .font(.caption)
                        .foregroundColor(.white)
                } else if day.run.type == .rest {
                    Image(systemName: "moon.zzz")
                        .font(.caption)
                        .foregroundColor(.secondary)
                } else if day.run.type == .crossTrain {
                    Text("—")
                        .font(.caption)
                        .foregroundColor(.secondary)
                } else {
                    Text(day.run.displayMiles.replacingOccurrences(of: " mi", with: ""))
                        .font(.caption)
                        .fontWeight(isToday ? .bold : .regular)
                        .foregroundColor(textColor)
                }
            }
            .overlay(
                Circle()
                    .stroke(isToday ? Color.blue : Color.clear, lineWidth: 2)
            )
        }
        .frame(maxWidth: .infinity)
    }
    
    private var backgroundColor: Color {
        if day.completed { return .green }
        if day.run.type == .rest { return Color(.secondarySystemBackground) }
        if isToday { return Color.blue.opacity(0.15) }
        return Color(.secondarySystemBackground)
    }
    
    private var textColor: Color {
        if day.completed { return .white }
        return .primary
    }
}

struct DayDetailSheet: View {
    let day: TrainingDay
    @Environment(\.dismiss) var dismiss
    
    var dateString: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .full
        return formatter.string(from: day.date)
    }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    HStack {
                        Image(systemName: day.run.type.icon)
                            .font(.title)
                            .foregroundColor(.blue)
                        VStack(alignment: .leading) {
                            Text(day.run.type.rawValue)
                                .font(.title2)
                                .fontWeight(.bold)
                            Text(dateString)
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                    
                    HStack(spacing: 24) {
                        if day.run.targetMiles > 0 {
                            VStack(alignment: .leading) {
                                Text("Distance").font(.caption).foregroundColor(.secondary)
                                Text(day.run.displayMiles).font(.title3).fontWeight(.semibold)
                            }
                        }
                        if day.run.type != .rest && day.run.type != .crossTrain {
                            VStack(alignment: .leading) {
                                Text("Intervals").font(.caption).foregroundColor(.secondary)
                                Text(day.run.intervals.display).font(.title3).fontWeight(.semibold)
                            }
                        }
                    }
                    
                    if let notes = day.run.notes {
                        Text(notes)
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    
                    if day.allowStrength {
                        Label("Strength training OK on this day", systemImage: "dumbbell.fill")
                            .font(.caption)
                            .foregroundColor(.blue)
                    }
                    
                    if day.completed {
                        Divider()
                        VStack(alignment: .leading, spacing: 8) {
                            Label("Completed", systemImage: "checkmark.circle.fill")
                                .foregroundColor(.green)
                                .font(.headline)
                            if let distance = day.completedDistance {
                                Text("Actual: \(String(format: "%.1f mi", distance))")
                                    .font(.subheadline)
                            }
                            if day.wasAutoMatched {
                                Text("Auto-matched from Apple Health")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                    
                    Spacer()
                }
                .padding()
            }
            .navigationTitle("Week \(day.weekNumber) — \(day.dayOfWeek.rawValue.capitalized)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
