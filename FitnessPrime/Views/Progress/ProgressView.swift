import SwiftUI

struct ProgressView: View {
    @EnvironmentObject var viewModel: AppViewModel
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    // Header
                    ProgressHeader()
                    
                    // Level Progress Card
                    LevelProgressCard()
                    
                    // Stats Overview
                    StatsOverviewSection()
                    
                    // Estimated strength and personal records
                    StrengthCard()

                    // Weight, body fat and lean mass from Apple Health
                    BodyCompositionCard()

                    // Lab results over time
                    LabsCard()

                    // Workout Breakdown
                    WorkoutBreakdownCard()
                    
                    // Streak History
                    StreakHistoryCard()
                    
                    // Recent Workouts
                    RecentWorkoutsSection()
                    
                    Spacer(minLength: 100)
                }
                .padding(.top)
            }
            .background(AppTheme.surfaceLight)
            .navigationBarHidden(true)
        }
    }
}

// MARK: - Progress Header
struct ProgressHeader: View {
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("Progress")
                    .font(.title)
                    .fontWeight(.bold)
                    .foregroundColor(AppTheme.textPrimary)
                
                Text("Track your fitness journey")
                    .font(.subheadline)
                    .foregroundColor(AppTheme.textSecondary)
            }
            
            Spacer()
            
            Image(systemName: "chart.line.uptrend.xyaxis")
                .font(.system(size: 32))
                .foregroundColor(AppTheme.accentAmber)
        }
        .padding(.horizontal)
    }
}

// MARK: - Level Progress Card
struct LevelProgressCard: View {
    @EnvironmentObject var viewModel: AppViewModel
    
    var body: some View {
        VStack(spacing: 20) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) {
                        Image(systemName: "star.fill")
                            .font(.title2)
                            .foregroundColor(AppTheme.accentAmber)
                        
                        Text("Level \(viewModel.stats.level)")
                            .font(.title)
                            .fontWeight(.bold)
                            .foregroundColor(AppTheme.textPrimary)
                    }
                    
                    Text("\(viewModel.stats.xp) XP total")
                        .font(.subheadline)
                        .foregroundColor(AppTheme.textSecondary)
                }
                
                Spacer()
                
                VStack(alignment: .trailing, spacing: 4) {
                    Text("\(viewModel.stats.xpToNextLevel)")
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(AppTheme.accentAmber)
                    
                    Text("XP to Level \(viewModel.stats.level + 1)")
                        .font(.caption)
                        .foregroundColor(AppTheme.textSecondary)
                }
            }
            
            VStack(spacing: 8) {
                ProgressBar(
                    progress: max(0, viewModel.stats.xpProgress),
                    height: 12,
                    foregroundColor: AppTheme.accentAmber
                )
                
                HStack {
                    Text("Level \(viewModel.stats.level)")
                        .font(.caption)
                        .foregroundColor(AppTheme.textSecondary)
                    
                    Spacer()
                    
                    Text("Level \(viewModel.stats.level + 1)")
                        .font(.caption)
                        .foregroundColor(AppTheme.textSecondary)
                }
            }
        }
        .cardStyle()
        .padding(.horizontal)
    }
}

// MARK: - Stats Overview Section
struct StatsOverviewSection: View {
    @EnvironmentObject var viewModel: AppViewModel
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Overview")
                .font(.headline)
                .foregroundColor(AppTheme.textPrimary)
                .padding(.horizontal)
            
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                OverviewStatCard(
                    title: "Total Workouts",
                    value: "\(viewModel.stats.totalWorkouts)",
                    icon: "figure.strengthtraining.traditional",
                    color: AppTheme.accentAmber
                )
                
                OverviewStatCard(
                    title: "Total Minutes",
                    value: "\(viewModel.stats.totalMinutes)",
                    icon: "clock.fill",
                    color: .blue
                )
                
                OverviewStatCard(
                    title: "Current Streak",
                    value: "\(viewModel.stats.currentStreak) days",
                    icon: "flame.fill",
                    color: .orange
                )
                
                OverviewStatCard(
                    title: "Longest Streak",
                    value: "\(viewModel.stats.longestStreak) days",
                    icon: "trophy.fill",
                    color: .yellow
                )
                
                OverviewStatCard(
                    title: "Exercises Tried",
                    value: "\(viewModel.stats.uniqueExerciseIds.count)",
                    icon: "list.bullet.clipboard.fill",
                    color: .purple
                )
                
                OverviewStatCard(
                    title: "Morning Workouts",
                    value: "\(viewModel.stats.morningWorkouts)",
                    icon: "sunrise.fill",
                    color: .pink
                )
            }
            .padding(.horizontal)
        }
    }
}

struct OverviewStatCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(color)
                .frame(width: 40)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(value)
                    .font(.headline)
                    .fontWeight(.bold)
                    .foregroundColor(AppTheme.textPrimary)
                
                Text(title)
                    .font(.caption)
                    .foregroundColor(AppTheme.textSecondary)
                    .lineLimit(1)
            }
            
            Spacer()
        }
        .padding()
        .background(Color.white)
        .cornerRadius(AppTheme.cornerRadiusMedium)
        .shadow(color: AppTheme.cardShadow, radius: 4, x: 0, y: 2)
    }
}

// MARK: - Workout Breakdown Card
struct WorkoutBreakdownCard: View {
    @EnvironmentObject var viewModel: AppViewModel
    
    var total: Int {
        viewModel.stats.strengthWorkouts + viewModel.stats.cardioWorkouts + viewModel.stats.flexibilityWorkouts
    }
    
    func percentage(for count: Int) -> Double {
        guard total > 0 else { return 0 }
        return Double(count) / Double(total)
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Workout Breakdown")
                .font(.headline)
                .foregroundColor(AppTheme.textPrimary)
            
            if total == 0 {
                Text("Complete workouts to see your breakdown")
                    .font(.subheadline)
                    .foregroundColor(AppTheme.textSecondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 20)
            } else {
                // Bar Chart
                HStack(spacing: 4) {
                    if viewModel.stats.strengthWorkouts > 0 {
                        Rectangle()
                            .fill(Color.orange)
                            .frame(width: CGFloat(percentage(for: viewModel.stats.strengthWorkouts)) * (UIScreen.main.bounds.width - 80))
                    }
                    if viewModel.stats.cardioWorkouts > 0 {
                        Rectangle()
                            .fill(Color.red)
                            .frame(width: CGFloat(percentage(for: viewModel.stats.cardioWorkouts)) * (UIScreen.main.bounds.width - 80))
                    }
                    if viewModel.stats.flexibilityWorkouts > 0 {
                        Rectangle()
                            .fill(Color.teal)
                            .frame(width: CGFloat(percentage(for: viewModel.stats.flexibilityWorkouts)) * (UIScreen.main.bounds.width - 80))
                    }
                }
                .frame(height: 24)
                .cornerRadius(12)
                
                // Legend
                HStack(spacing: 20) {
                    LegendItem(color: .orange, label: "Strength", value: viewModel.stats.strengthWorkouts)
                    LegendItem(color: .red, label: "Cardio", value: viewModel.stats.cardioWorkouts)
                    LegendItem(color: .teal, label: "Flexibility", value: viewModel.stats.flexibilityWorkouts)
                }
            }
        }
        .cardStyle()
        .padding(.horizontal)
    }
}

struct LegendItem: View {
    let color: Color
    let label: String
    let value: Int
    
    var body: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(color)
                .frame(width: 10, height: 10)
            
            Text("\(label): \(value)")
                .font(.caption)
                .foregroundColor(AppTheme.textSecondary)
        }
    }
}

// MARK: - Streak History Card
struct StreakHistoryCard: View {
    @EnvironmentObject var viewModel: AppViewModel
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Streak Status")
                .font(.headline)
                .foregroundColor(AppTheme.textPrimary)
            
            HStack(spacing: 20) {
                VStack(spacing: 8) {
                    ZStack {
                        Circle()
                            .fill(Color.orange.opacity(0.15))
                            .frame(width: 80, height: 80)
                        
                        VStack(spacing: 2) {
                            Image(systemName: "flame.fill")
                                .font(.title2)
                                .foregroundColor(.orange)
                            
                            Text("\(viewModel.stats.currentStreak)")
                                .font(.title3)
                                .fontWeight(.bold)
                        }
                    }
                    
                    Text("Current")
                        .font(.caption)
                        .foregroundColor(AppTheme.textSecondary)
                }
                
                VStack(spacing: 8) {
                    ZStack {
                        Circle()
                            .fill(Color.yellow.opacity(0.15))
                            .frame(width: 80, height: 80)
                        
                        VStack(spacing: 2) {
                            Image(systemName: "trophy.fill")
                                .font(.title2)
                                .foregroundColor(.yellow)
                            
                            Text("\(viewModel.stats.longestStreak)")
                                .font(.title3)
                                .fontWeight(.bold)
                        }
                    }
                    
                    Text("Best")
                        .font(.caption)
                        .foregroundColor(AppTheme.textSecondary)
                }
                
                Spacer()
                
                VStack(alignment: .leading, spacing: 8) {
                    if viewModel.stats.currentStreak > 0 {
                        HStack(spacing: 4) {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundColor(.green)
                            Text("On track!")
                                .font(.subheadline)
                                .fontWeight(.medium)
                        }
                    }
                    
                    Text(streakMessage)
                        .font(.caption)
                        .foregroundColor(AppTheme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .cardStyle()
        .padding(.horizontal)
    }
    
    var streakMessage: String {
        if viewModel.stats.currentStreak == 0 {
            return "Start a workout today to begin your streak!"
        } else if viewModel.stats.currentStreak < viewModel.stats.longestStreak {
            let toGo = viewModel.stats.longestStreak - viewModel.stats.currentStreak
            return "\(toGo) more days to beat your record!"
        } else {
            return "You're at your best streak! Keep going!"
        }
    }
}

// MARK: - Recent Workouts Section
struct RecentWorkoutsSection: View {
    @EnvironmentObject var viewModel: AppViewModel
    
    var recentWorkouts: [Workout] {
        Array(viewModel.workoutHistory.suffix(5).reversed())
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Recent Workouts")
                    .font(.headline)
                    .foregroundColor(AppTheme.textPrimary)
                
                Spacer()
                
                if viewModel.workoutHistory.count > 5 {
                    NavigationLink(destination: WorkoutHistoryListView()) {
                        Text("View All (\(viewModel.workoutHistory.count))")
                            .font(.caption)
                            .foregroundColor(AppTheme.accentAmber)
                    }
                }
            }
            
            if recentWorkouts.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "figure.walk")
                        .font(.system(size: 40))
                        .foregroundColor(AppTheme.textSecondary.opacity(0.5))
                    
                    Text("No workouts yet")
                        .font(.subheadline)
                        .foregroundColor(AppTheme.textSecondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 30)
            } else {
                ForEach(recentWorkouts) { workout in
                    NavigationLink(destination: WorkoutHistoryDetailView(workout: workout)) {
                        RecentWorkoutRow(workout: workout)
                    }
                    .buttonStyle(.plain)
                    
                    if workout.id != recentWorkouts.last?.id {
                        Divider()
                    }
                }
            }
        }
        .cardStyle()
        .padding(.horizontal)
    }
}

// MARK: - Full History List View
struct WorkoutHistoryListView: View {
    @EnvironmentObject var viewModel: AppViewModel
    
    var allWorkouts: [Workout] {
        viewModel.workoutHistory.reversed()
    }
    
    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                if allWorkouts.isEmpty {
                    Text("No completed workouts yet")
                        .font(.subheadline)
                        .foregroundColor(AppTheme.textSecondary)
                        .padding(.top, 60)
                } else {
                    ForEach(allWorkouts) { workout in
                        NavigationLink(destination: WorkoutHistoryDetailView(workout: workout)) {
                            RecentWorkoutRow(workout: workout)
                                .padding(.horizontal)
                                .padding(.vertical, 8)
                                .background(Color.white)
                                .cornerRadius(AppTheme.cornerRadiusMedium)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding()
        }
        .background(AppTheme.surfaceLight)
        .navigationTitle("Workout History")
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Workout Detail View (shows all exercises from a completed workout)
struct WorkoutHistoryDetailView: View {
    let workout: Workout
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Header card with stats
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Image(systemName: workout.focus.icon)
                            .font(.title)
                            .foregroundColor(workout.focus.color)
                            .frame(width: 56, height: 56)
                            .background(workout.focus.color.opacity(0.15))
                            .cornerRadius(14)
                        
                        VStack(alignment: .leading, spacing: 4) {
                            Text(workout.focus.rawValue)
                                .font(.title3)
                                .fontWeight(.semibold)
                            
                            if let completedAt = workout.completedAt {
                                Text(completedAt, format: .dateTime.weekday(.wide).month().day().hour().minute())
                                    .font(.caption)
                                    .foregroundColor(AppTheme.textSecondary)
                            }
                        }
                    }
                    
                    HStack(spacing: 20) {
                        StatPill(label: "Exercises", value: "\(workout.allExercises.count)")
                        StatPill(label: "Duration", value: "\(workout.loggedMinutes) min")
                        if let effort = workout.effortRating {
                            StatPill(label: "Effort", value: "\(effort)/5")
                        }
                    }
                }
                .padding()
                .background(Color.white)
                .cornerRadius(AppTheme.cornerRadiusMedium)
                
                // Warmup section
                if !workout.warmup.isEmpty {
                    sectionHeader("Warm-Up", count: workout.warmup.count)
                    ForEach(Array(workout.warmup.enumerated()), id: \.element.id) { idx, ex in
                        HistoryExerciseRow(index: idx + 1, exercise: ex)
                    }
                }
                
                // Main exercises section
                if !workout.exercises.isEmpty {
                    sectionHeader("Main Workout", count: workout.exercises.count)
                    ForEach(Array(workout.exercises.enumerated()), id: \.element.id) { idx, ex in
                        HistoryExerciseRow(index: idx + 1, exercise: ex)
                    }
                }
                
                // Cooldown section
                if !workout.cooldown.isEmpty {
                    sectionHeader("Cool-Down", count: workout.cooldown.count)
                    ForEach(Array(workout.cooldown.enumerated()), id: \.element.id) { idx, ex in
                        HistoryExerciseRow(index: idx + 1, exercise: ex)
                    }
                }
            }
            .padding()
        }
        .background(AppTheme.surfaceLight)
        .navigationTitle("Workout Details")
        .navigationBarTitleDisplayMode(.inline)
    }
    
    @ViewBuilder
    private func sectionHeader(_ title: String, count: Int) -> some View {
        HStack {
            Text(title)
                .font(.subheadline)
                .fontWeight(.semibold)
                .foregroundColor(AppTheme.textPrimary)
            Text("(\(count))")
                .font(.caption)
                .foregroundColor(AppTheme.textSecondary)
            Spacer()
        }
        .padding(.top, 8)
    }
}

private struct StatPill: View {
    let label: String
    let value: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value)
                .font(.headline)
                .foregroundColor(AppTheme.textPrimary)
            Text(label)
                .font(.caption2)
                .foregroundColor(AppTheme.textSecondary)
        }
    }
}

private struct HistoryExerciseRow: View {
    let index: Int
    let exercise: Exercise
    
    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Text("\(index).")
                .font(.caption)
                .fontWeight(.medium)
                .foregroundColor(AppTheme.textSecondary)
                .frame(width: 22, alignment: .trailing)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(exercise.name)
                    .font(.subheadline)
                    .foregroundColor(AppTheme.textPrimary)
                
                HStack(spacing: 6) {
                    if exercise.category == .strength {
                        Text("\(exercise.sets) × \(exercise.reps)")
                            .font(.caption)
                            .foregroundColor(AppTheme.textSecondary)
                    } else if let dur = exercise.durationSeconds {
                        Text("\(dur)s")
                            .font(.caption)
                            .foregroundColor(AppTheme.textSecondary)
                    } else {
                        Text(exercise.reps)
                            .font(.caption)
                            .foregroundColor(AppTheme.textSecondary)
                    }
                    
                    Text("·")
                        .foregroundColor(AppTheme.textSecondary)
                    
                    Text(exercise.equipment.rawValue)
                        .font(.caption2)
                        .foregroundColor(AppTheme.textSecondary)
                }
            }
            
            Spacer()
        }
        .padding()
        .background(Color.white)
        .cornerRadius(AppTheme.cornerRadiusMedium)
    }
}

struct RecentWorkoutRow: View {
    let workout: Workout
    
    var body: some View {
        HStack {
            // Focus Icon
            Image(systemName: workout.focus.icon)
                .font(.title3)
                .foregroundColor(workout.focus.color)
                .frame(width: 40, height: 40)
                .background(workout.focus.color.opacity(0.15))
                .cornerRadius(10)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(workout.focus.rawValue)
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(AppTheme.textPrimary)
                
                if let completedAt = workout.completedAt {
                    Text(completedAt, style: .date)
                        .font(.caption)
                        .foregroundColor(AppTheme.textSecondary)
                }
            }
            
            Spacer()
            
            VStack(alignment: .trailing, spacing: 4) {
                Text("\(workout.exercises.count) exercises")
                    .font(.caption)
                    .foregroundColor(AppTheme.textSecondary)
                
                Text("\(workout.loggedMinutes) min")
                    .font(.caption)
                    .foregroundColor(AppTheme.textSecondary)
            }
        }
        .padding(.vertical, 8)
    }
}

#Preview {
    ProgressView()
        .environmentObject(AppViewModel())
}
