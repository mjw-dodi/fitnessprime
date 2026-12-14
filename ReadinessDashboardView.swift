import SwiftUI

// MARK: - Readiness Dashboard View
struct ReadinessDashboardView: View {
    @EnvironmentObject var viewModel: AppViewModel
    @State private var showCheckIn = false
    
    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Today's Readiness Score
                ReadinessScoreCard()
                
                // Gym Requirement Tracker
                GymRequirementCard()
                
                // Warnings & Recommendations
                if !viewModel.currentWarnings.isEmpty {
                    WarningsSection()
                }
                
                // Recent Activity from Apple Health (runs, etc.)
                if viewModel.appleHealthConnected {
                    RecentActivitySection()
                }
                
                // Recommended Workout
                RecommendedWorkoutCard()
                
                // Quick Actions
                QuickActionsGrid()
                
                // Tim Ferriss Tip of the Day
                DailyTipCard()
                
                Spacer(minLength: 100)
            }
            .padding(.top)
        }
        .background(AppTheme.surfaceLight)
        .sheet(isPresented: $showCheckIn) {
            DailyCheckInView()
        }
        .onAppear {
            checkIfCheckInNeeded()
        }
    }
    
    private func checkIfCheckInNeeded() {
        if viewModel.needsDailyCheckIn {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                showCheckIn = true
            }
        }
    }
}

// MARK: - Readiness Score Card
struct ReadinessScoreCard: View {
    @EnvironmentObject var viewModel: AppViewModel
    
    var readinessScore: Double {
        viewModel.todaysCheckIn?.readinessScore ?? 70
    }
    
    var intensity: WorkoutIntensityLevel {
        viewModel.todaysCheckIn?.recommendedIntensity ?? .moderate
    }
    
    var scoreColor: Color {
        switch readinessScore {
        case 0..<40: return .red
        case 40..<60: return .orange
        case 60..<80: return .blue
        case 80...: return .green
        default: return .gray
        }
    }
    
    var body: some View {
        VStack(spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Today's Readiness")
                        .font(.headline)
                        .foregroundColor(AppTheme.textPrimary)
                    
                    if viewModel.todaysCheckIn != nil {
                        Text("Based on your check-in")
                            .font(.caption)
                            .foregroundColor(AppTheme.textSecondary)
                    } else {
                        Text("Complete check-in for accuracy")
                            .font(.caption)
                            .foregroundColor(.orange)
                    }
                }
                
                Spacer()
                
                // Score Circle
                ZStack {
                    Circle()
                        .stroke(scoreColor.opacity(0.2), lineWidth: 8)
                        .frame(width: 80, height: 80)
                    
                    Circle()
                        .trim(from: 0, to: readinessScore / 100)
                        .stroke(scoreColor, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                        .frame(width: 80, height: 80)
                        .rotationEffect(.degrees(-90))
                    
                    VStack(spacing: 0) {
                        Text("\(Int(readinessScore))")
                            .font(.title2)
                            .fontWeight(.bold)
                            .foregroundColor(scoreColor)
                        Text("%")
                            .font(.caption)
                            .foregroundColor(AppTheme.textSecondary)
                    }
                }
            }
            
            // Intensity Recommendation
            HStack {
                Image(systemName: intensityIcon)
                    .foregroundColor(intensityColor)
                
                Text("Recommended: \(intensity.rawValue)")
                    .font(.subheadline)
                    .fontWeight(.medium)
                
                Spacer()
                
                Text(intensity.description)
                    .font(.caption)
                    .foregroundColor(AppTheme.textSecondary)
                    .multilineTextAlignment(.trailing)
            }
            .padding()
            .background(intensityColor.opacity(0.1))
            .cornerRadius(AppTheme.cornerRadiusMedium)
        }
        .cardStyle()
        .padding(.horizontal)
    }
    
    var intensityIcon: String {
        switch intensity {
        case .restDay: return "bed.double.fill"
        case .recovery: return "figure.walk"
        case .light: return "figure.cooldown"
        case .moderate: return "figure.strengthtraining.traditional"
        case .full: return "flame.fill"
        }
    }
    
    var intensityColor: Color {
        switch intensity {
        case .restDay: return .red
        case .recovery: return .orange
        case .light: return .yellow
        case .moderate: return .blue
        case .full: return .green
        }
    }
}

// MARK: - Gym Requirement Card
struct GymRequirementCard: View {
    @EnvironmentObject var viewModel: AppViewModel
    
    var tracker: WeeklyGymTracker {
        viewModel.gymTracker
    }
    
    var body: some View {
        VStack(spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Gym This Week")
                        .font(.headline)
                        .foregroundColor(AppTheme.textPrimary)
                    
                    Text("Target: \(tracker.targetVisits) sessions")
                        .font(.caption)
                        .foregroundColor(AppTheme.textSecondary)
                }
                
                Spacer()
                
                // Visit Count
                HStack(spacing: 4) {
                    ForEach(0..<tracker.targetVisits, id: \.self) { index in
                        Circle()
                            .fill(index < tracker.visitsThisWeek ? Color.green : Color.gray.opacity(0.3))
                            .frame(width: 24, height: 24)
                            .overlay(
                                index < tracker.visitsThisWeek ?
                                Image(systemName: "checkmark")
                                    .font(.caption2)
                                    .foregroundColor(.white) : nil
                            )
                    }
                }
            }
            
            // Status Message
            HStack {
                Image(systemName: tracker.isOnTrack ? "checkmark.circle.fill" : "exclamationmark.circle.fill")
                    .foregroundColor(tracker.isOnTrack ? .green : .orange)
                
                Text(statusMessage)
                    .font(.subheadline)
                    .foregroundColor(AppTheme.textPrimary)
                
                Spacer()
            }
            .padding()
            .background(tracker.isOnTrack ? Color.green.opacity(0.1) : Color.orange.opacity(0.1))
            .cornerRadius(AppTheme.cornerRadiusMedium)
            
            // Tim Ferriss MED principle
            HStack {
                Image(systemName: "quote.opening")
                    .foregroundColor(AppTheme.accentAmber)
                    .font(.caption)
                
                Text("\"Do the least necessary, not the most possible.\" — Tim Ferriss")
                    .font(.caption)
                    .italic()
                    .foregroundColor(AppTheme.textSecondary)
            }
        }
        .cardStyle()
        .padding(.horizontal)
    }
    
    var statusMessage: String {
        if tracker.visitsThisWeek >= tracker.targetVisits {
            return "Goal achieved! Great work this week."
        } else if tracker.isOnTrack {
            return "\(tracker.remainingVisits) more session\(tracker.remainingVisits == 1 ? "" : "s") to hit your goal."
        } else {
            return "Behind schedule. \(tracker.remainingVisits) sessions needed in \(tracker.daysUntilWeekEnd) days."
        }
    }
}

// MARK: - Warnings Section
struct WarningsSection: View {
    @EnvironmentObject var viewModel: AppViewModel
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Important Notices")
                .font(.headline)
                .foregroundColor(AppTheme.textPrimary)
                .padding(.horizontal)
            
            VStack(spacing: 8) {
                ForEach(viewModel.currentWarnings, id: \.self) { warning in
                    HStack(alignment: .top, spacing: 12) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundColor(.orange)
                        
                        Text(warning)
                            .font(.subheadline)
                            .foregroundColor(AppTheme.textPrimary)
                        
                        Spacer()
                    }
                    .padding()
                    .background(Color.orange.opacity(0.1))
                    .cornerRadius(AppTheme.cornerRadiusMedium)
                }
            }
            .padding(.horizontal)
        }
    }
}

// MARK: - Recent Activity Section (External Workouts from Apple Health)
struct RecentActivitySection: View {
    @StateObject private var healthKit = HealthKitManager.shared
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Recent Activity")
                    .font(.headline)
                    .foregroundColor(AppTheme.textPrimary)
                
                Spacer()
                
                if !healthKit.thisWeekExternalWorkouts.isEmpty {
                    Text("\(healthKit.thisWeekExternalWorkouts.count) this week")
                        .font(.caption)
                        .foregroundColor(AppTheme.textSecondary)
                }
            }
            .padding(.horizontal)
            
            if healthKit.recentExternalWorkouts.isEmpty {
                // No workouts yet
                HStack {
                    Image(systemName: "figure.run")
                        .font(.title2)
                        .foregroundColor(AppTheme.textSecondary.opacity(0.5))
                    
                    VStack(alignment: .leading, spacing: 2) {
                        Text("No recent workouts")
                            .font(.subheadline)
                            .foregroundColor(AppTheme.textPrimary)
                        Text("Runs and other activities will appear here")
                            .font(.caption)
                            .foregroundColor(AppTheme.textSecondary)
                    }
                    
                    Spacer()
                }
                .padding()
                .background(Color.white)
                .cornerRadius(AppTheme.cornerRadiusMedium)
                .shadow(color: AppTheme.cardShadow, radius: 4, x: 0, y: 2)
                .padding(.horizontal)
            } else {
                // Show recent workouts
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(healthKit.recentExternalWorkouts.prefix(5)) { workout in
                            ExternalWorkoutCard(workout: workout)
                        }
                    }
                    .padding(.horizontal)
                }
            }
        }
    }
}

// MARK: - External Workout Card
struct ExternalWorkoutCard: View {
    let workout: ExternalWorkout
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: workout.icon)
                    .font(.title2)
                    .foregroundColor(workoutColor)
                
                Spacer()
                
                Text(workout.durationFormatted)
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundColor(AppTheme.textSecondary)
            }
            
            Text(workout.activityName)
                .font(.subheadline)
                .fontWeight(.semibold)
                .foregroundColor(AppTheme.textPrimary)
            
            if let distance = workout.distanceFormatted {
                Text(distance)
                    .font(.caption)
                    .foregroundColor(workoutColor)
            }
            
            Text(workout.startDate, style: .date)
                .font(.caption2)
                .foregroundColor(AppTheme.textSecondary)
            
            // Source (Garmin, Apple Watch, etc.)
            HStack(spacing: 4) {
                Image(systemName: sourceIcon)
                    .font(.caption2)
                Text(workout.sourceName)
                    .font(.caption2)
            }
            .foregroundColor(AppTheme.textSecondary.opacity(0.7))
        }
        .padding()
        .frame(width: 140)
        .background(Color.white)
        .cornerRadius(AppTheme.cornerRadiusMedium)
        .shadow(color: AppTheme.cardShadow, radius: 4, x: 0, y: 2)
    }
    
    var workoutColor: Color {
        switch workout.activityType {
        case .running: return .orange
        case .walking: return .green
        case .cycling: return .blue
        case .swimming: return .cyan
        case .hiking: return .brown
        case .yoga: return .purple
        default: return AppTheme.accentAmber
        }
    }
    
    var sourceIcon: String {
        let name = workout.sourceName.lowercased()
        if name.contains("garmin") {
            return "applewatch"
        } else if name.contains("apple") || name.contains("watch") {
            return "applewatch"
        } else if name.contains("strava") {
            return "figure.run"
        } else {
            return "heart.fill"
        }
    }
}

// MARK: - Recommended Workout Card
struct RecommendedWorkoutCard: View {
    @EnvironmentObject var viewModel: AppViewModel
    
    var intensity: WorkoutIntensityLevel {
        viewModel.todaysCheckIn?.recommendedIntensity ?? .moderate
    }
    
    var body: some View {
        VStack(spacing: 16) {
            HStack {
                Text("Today's Workout")
                    .font(.headline)
                    .foregroundColor(AppTheme.textPrimary)
                
                Spacer()
                
                if viewModel.todaysCheckIn?.isTraveling == true {
                    Label("Travel Mode", systemImage: "airplane")
                        .font(.caption)
                        .foregroundColor(.blue)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.blue.opacity(0.1))
                        .cornerRadius(8)
                }
            }
            
            if intensity == .restDay {
                RestDayContent()
            } else {
                WorkoutContent(intensity: intensity)
            }
        }
        .cardStyle()
        .padding(.horizontal)
    }
}

struct RestDayContent: View {
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "moon.stars.fill")
                .font(.system(size: 48))
                .foregroundColor(.purple)
            
            Text("Rest Day Recommended")
                .font(.title3)
                .fontWeight(.semibold)
            
            Text("Your body needs recovery. Light walking or stretching is fine, but skip the intense training today.")
                .font(.subheadline)
                .foregroundColor(AppTheme.textSecondary)
                .multilineTextAlignment(.center)
            
            // Optional gentle activities
            VStack(alignment: .leading, spacing: 8) {
                Text("Gentle options:")
                    .font(.caption)
                    .fontWeight(.medium)
                
                HStack(spacing: 16) {
                    ActivityOption(icon: "figure.walk", title: "Walk")
                    ActivityOption(icon: "figure.yoga", title: "Stretch")
                    ActivityOption(icon: "drop.fill", title: "Hydrate")
                    ActivityOption(icon: "bed.double.fill", title: "Sleep")
                }
            }
            .padding()
            .background(AppTheme.surfaceLight)
            .cornerRadius(AppTheme.cornerRadiusMedium)
        }
    }
}

struct ActivityOption: View {
    let icon: String
    let title: String
    
    var body: some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundColor(AppTheme.accentAmber)
            Text(title)
                .font(.caption2)
                .foregroundColor(AppTheme.textSecondary)
        }
    }
}

struct WorkoutContent: View {
    @EnvironmentObject var viewModel: AppViewModel
    let intensity: WorkoutIntensityLevel
    @StateObject private var grialouStore = GrialouLogStore()
    @State private var showFullPreview = false
    @State private var grialouSkip = 0
    @State private var showGrialouSession = false
    @State private var useCustomWorkout = false
    
    // Read from app-level state so it survives view destruction
    // when navigating to workout view and back
    var preview: (exercises: [Exercise], equipment: Set<Equipment>)? {
        viewModel.plannedWorkout
    }

    var isAtGym: Bool { viewModel.profile.location == .gym }

    // Routines sorted oldest-done-first; never-done routines rise to the top via .distantPast
    private var sortedRoutines: [GrialouRoutine] {
        GrialouProgram.allRoutines.sorted { a, b in
            let aLast = grialouStore.sessions
                .filter { $0.routineId == a.id && $0.completed }
                .map { $0.date }.max() ?? .distantPast
            let bLast = grialouStore.sessions
                .filter { $0.routineId == b.id && $0.completed }
                .map { $0.date }.max() ?? .distantPast
            return aLast < bLast
        }
    }

    private var recommendedRoutine: GrialouRoutine {
        sortedRoutines[grialouSkip % GrialouProgram.allRoutines.count]
    }

    private func lastDoneText(for routine: GrialouRoutine) -> String {
        let lastDate = grialouStore.sessions
            .filter { $0.routineId == routine.id && $0.completed }
            .map { $0.date }.max()
        guard let date = lastDate else { return "Never done" }
        let days = Calendar.current.dateComponents([.day], from: date, to: Date()).day ?? 0
        if days == 0 { return "Done today" }
        if days == 1 { return "Last done yesterday" }
        return "Last done \(days) days ago"
    }

    var workoutType: String {
        switch intensity {
        case .recovery: return "Recovery Session"
        case .light: return "Light Training"
        case .moderate: return "Standard Workout"
        case .full: return "Full Intensity"
        case .restDay: return "Rest"
        }
    }

    private func computedDuration(for preview: (exercises: [Exercise], equipment: Set<Equipment>)) -> String {
        let exerciseSeconds = preview.exercises.reduce(0) { total, ex in
            let work = ex.sets * 45
            let rest = max(0, ex.sets - 1) * ex.restSeconds
            return total + work + rest + 15
        }
        let warmup = TrainingMethodology.AgeOptimizedTraining.warmupDuration(age: viewModel.profile.age) * 60
        let cooldown = 360
        let totalMinutes = (exerciseSeconds + warmup + cooldown) / 60
        return "\(totalMinutes) min"
    }

    var body: some View {
        VStack(spacing: 16) {

            // Header — content adapts to gym vs other locations
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    if isAtGym && !useCustomWorkout {
                        Text("\(recommendedRoutine.emoji) \(recommendedRoutine.name)")
                            .font(.title3)
                            .fontWeight(.semibold)

                        Text("\(recommendedRoutine.exerciseCount) exercises · ~\(recommendedRoutine.estimatedMinutes) min total")
                            .font(.caption)
                            .foregroundColor(AppTheme.textSecondary)

                        HStack(spacing: 6) {
                            Label("~\(recommendedRoutine.estimatedMinutes) min", systemImage: "clock")
                            Label(intensityLabel, systemImage: "flame")
                            Text("·")
                            Text(lastDoneText(for: recommendedRoutine))
                        }
                        .font(.caption)
                        .foregroundColor(AppTheme.textSecondary)
                    } else {
                        Text(workoutType)
                            .font(.title3)
                            .fontWeight(.semibold)

                        if let p = preview {
                            Text("\(p.exercises.count) exercises · \(computedDuration(for: p)) total")
                                .font(.caption)
                                .foregroundColor(AppTheme.textSecondary)
                        }

                        HStack(spacing: 16) {
                            Label(preview != nil ? computedDuration(for: preview!) : "—", systemImage: "clock")
                            Label(intensityLabel, systemImage: "flame")
                        }
                        .font(.caption)
                        .foregroundColor(AppTheme.textSecondary)
                    }
                }

                Spacer()

                HStack(spacing: 8) {
                    // At gym: cycles to next Grialou routine. Elsewhere: re-rolls custom workout.
                    Button(action: {
                        if isAtGym && !useCustomWorkout {
                            grialouSkip += 1
                        } else {
                            viewModel.regenerateWorkoutPlan()
                        }
                    }) {
                        Image(systemName: "arrow.clockwise")
                            .font(.caption)
                            .foregroundColor(AppTheme.textSecondary)
                            .padding(6)
                            .background(AppTheme.surfaceLight)
                            .cornerRadius(8)
                    }

                    LocationBadge()
                }
            }

            // Gym mode picker — equal-weight choice between Grialou and custom
            if isAtGym {
                Picker("Workout type", selection: $useCustomWorkout) {
                    Text("Grialou Program").tag(false)
                    Text("Custom Workout").tag(true)
                }
                .pickerStyle(.segmented)
            }

            // ── GYM: Grialou routine recommendation ─────────────────────
            if isAtGym && !useCustomWorkout {

                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        if showFullPreview {
                            Text("Exercises (\(recommendedRoutine.exerciseCount))")
                                .font(.caption)
                                .fontWeight(.medium)
                                .foregroundColor(AppTheme.textSecondary)
                        } else {
                            Text("Showing 3 of \(recommendedRoutine.exerciseCount) — ~\(recommendedRoutine.estimatedMinutes) min total")
                                .font(.caption)
                                .fontWeight(.medium)
                                .foregroundColor(AppTheme.textSecondary)
                        }

                        Spacer()

                        Button(action: { showFullPreview.toggle() }) {
                            Text(showFullPreview ? "Hide" : "Show All")
                                .font(.caption)
                                .foregroundColor(AppTheme.accentAmber)
                        }
                    }

                    VStack(spacing: 6) {
                        ForEach(showFullPreview ? recommendedRoutine.exercises : Array(recommendedRoutine.exercises.prefix(3))) { ex in
                            GrialouExerciseRow(exercise: ex)
                        }
                        if !showFullPreview && recommendedRoutine.exerciseCount > 3 {
                            Text("+ \(recommendedRoutine.exerciseCount - 3) more exercises")
                                .font(.caption)
                                .foregroundColor(AppTheme.textSecondary)
                                .padding(.top, 4)
                        }
                    }
                }
                .padding()
                .background(AppTheme.surfaceLight)
                .cornerRadius(AppTheme.cornerRadiusMedium)

                Button(action: { showGrialouSession = true }) {
                    HStack {
                        Image(systemName: "play.fill")
                        Text("Start Grialou Session")
                    }
                    .font(.headline)
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(AppTheme.primaryNavy)
                    .cornerRadius(AppTheme.cornerRadiusMedium)
                }

            // ── ALL OTHER LOCATIONS: generic preview ─────────────────────
            } else {

                if let preview = preview, !preview.equipment.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Equipment Needed")
                            .font(.caption)
                            .fontWeight(.medium)
                            .foregroundColor(AppTheme.textSecondary)

                        FlowLayout(spacing: 6) {
                            ForEach(Array(preview.equipment).sorted(by: { $0.rawValue < $1.rawValue }), id: \.self) { equipment in
                                HStack(spacing: 4) {
                                    Image(systemName: equipment.icon)
                                        .font(.caption2)
                                    Text(equipment.rawValue)
                                        .font(.caption)
                                }
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(AppTheme.primaryNavy.opacity(0.1))
                                .foregroundColor(AppTheme.primaryNavy)
                                .cornerRadius(8)
                            }
                        }
                    }
                }

                if let preview = preview {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            if showFullPreview {
                                Text("Exercises (\(preview.exercises.count))")
                                    .font(.caption)
                                    .fontWeight(.medium)
                                    .foregroundColor(AppTheme.textSecondary)
                            } else {
                                Text("Showing 3 of \(preview.exercises.count) — \(computedDuration(for: preview)) total")
                                    .font(.caption)
                                    .fontWeight(.medium)
                                    .foregroundColor(AppTheme.textSecondary)
                            }

                            Spacer()

                            Button(action: { showFullPreview.toggle() }) {
                                Text(showFullPreview ? "Hide" : "Show All")
                                    .font(.caption)
                                    .foregroundColor(AppTheme.accentAmber)
                            }
                        }

                        VStack(spacing: 6) {
                            ForEach(showFullPreview ? preview.exercises : Array(preview.exercises.prefix(3))) { exercise in
                                ExercisePreviewRow(exercise: exercise)
                            }
                            if !showFullPreview && preview.exercises.count > 3 {
                                Text("+ \(preview.exercises.count - 3) more exercises")
                                    .font(.caption)
                                    .foregroundColor(AppTheme.textSecondary)
                                    .padding(.top, 4)
                            }
                        }
                    }
                    .padding()
                    .background(AppTheme.surfaceLight)
                    .cornerRadius(AppTheme.cornerRadiusMedium)
                }

                if intensity != .recovery {
                    HStack(spacing: 8) {
                        Image(systemName: "lightbulb.fill")
                            .foregroundColor(AppTheme.accentAmber)
                        Text("Focus: Compound Movements — 80% of results from 20% of exercises")
                            .font(.caption)
                            .foregroundColor(AppTheme.textSecondary)
                    }
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(AppTheme.accentAmber.opacity(0.1))
                    .cornerRadius(AppTheme.cornerRadiusMedium)
                }

                Button(action: {
                    if let preview = preview, !preview.exercises.isEmpty {
                        viewModel.startWorkoutFromPreview(exercises: preview.exercises)
                    } else {
                        viewModel.startWorkout()
                    }
                }) {
                    HStack {
                        Image(systemName: "play.fill")
                        Text("Start Workout")
                    }
                    .font(.headline)
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(AppTheme.primaryNavy)
                    .cornerRadius(AppTheme.cornerRadiusMedium)
                }
            }
        }
        .onAppear {
            viewModel.ensurePlannedWorkout()
        }
        .sheet(isPresented: $showGrialouSession) {
            GrialouRoutineDetailView(routine: recommendedRoutine, store: grialouStore)
        }
    }

    var intensityLabel: String {
        switch intensity {
        case .recovery: return "Very Low"
        case .light: return "Low"
        case .moderate: return "Medium"
        case .full: return "High"
        case .restDay: return "None"
        }
    }
}

// MARK: - Grialou Exercise Preview Row (dashboard recommendation card)
private struct GrialouExerciseRow: View {
    let exercise: GrialouExercise

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: exercise.iconName)
                .font(.caption)
                .foregroundColor(AppTheme.accentAmber)
                .frame(width: 24)

            VStack(alignment: .leading, spacing: 2) {
                Text(exercise.name)
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundColor(AppTheme.textPrimary)

                Text("\(exercise.setsDescription) sets · \(exercise.equipment)")
                    .font(.caption2)
                    .foregroundColor(AppTheme.textSecondary)
                    .lineLimit(1)
            }

            Spacer()
        }
    }
}

// MARK: - Location Badge (tappable to change)
struct LocationBadge: View {
    @EnvironmentObject var viewModel: AppViewModel
    @State private var showLocationPicker = false
    
    var body: some View {
        Button(action: { showLocationPicker = true }) {
            HStack(spacing: 4) {
                Image(systemName: viewModel.profile.location.icon)
                Text(viewModel.profile.location.rawValue)
                Image(systemName: "chevron.down")
                    .font(.caption2)
            }
            .font(.caption)
            .fontWeight(.medium)
            .foregroundColor(AppTheme.primaryNavy)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(AppTheme.primaryNavy.opacity(0.1))
            .cornerRadius(12)
        }
        .sheet(isPresented: $showLocationPicker) {
            LocationPickerSheet()
        }
    }
}

// MARK: - Location Picker Sheet
struct LocationPickerSheet: View {
    @EnvironmentObject var viewModel: AppViewModel
    @Environment(\.dismiss) var dismiss
    @State private var selectedLocation: WorkoutLocation?
    @State private var showEquipmentEditor = false
    
    var body: some View {
        NavigationStack {
            List {
                Section("Your Locations") {
                    ForEach(WorkoutLocation.allCases.filter { $0.isHome }) { location in
                        LocationRow(
                            location: location,
                            isSelected: viewModel.profile.location == location,
                            equipmentCount: viewModel.profile.locationProfiles.first(where: { $0.location == location })?.equipment.count ?? location.defaultEquipment.count,
                            onTap: {
                                viewModel.changeLocation(to: location)
                                dismiss()
                            },
                            onEditEquipment: {
                                selectedLocation = location
                                showEquipmentEditor = true
                            }
                        )
                    }
                }
                
                Section("Traveling") {
                    ForEach(WorkoutLocation.allCases.filter { $0.isHotel }) { location in
                        LocationRow(
                            location: location,
                            isSelected: viewModel.profile.location == location,
                            equipmentCount: location.defaultEquipment.count,
                            onTap: {
                                viewModel.changeLocation(to: location)
                                dismiss()
                            },
                            onEditEquipment: nil
                        )
                    }
                }
                
                Section("Other") {
                    LocationRow(
                        location: .gym,
                        isSelected: viewModel.profile.location == .gym,
                        equipmentCount: Equipment.allCases.count,
                        onTap: {
                            viewModel.changeLocation(to: .gym)
                            dismiss()
                        },
                        onEditEquipment: nil
                    )
                }
            }
            .navigationTitle("Select Location")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            .sheet(isPresented: $showEquipmentEditor) {
                if let location = selectedLocation {
                    EquipmentEditorSheet(location: location)
                }
            }
        }
    }
}

struct LocationRow: View {
    let location: WorkoutLocation
    let isSelected: Bool
    let equipmentCount: Int
    let onTap: () -> Void
    let onEditEquipment: (() -> Void)?
    
    var body: some View {
        HStack {
            Button(action: onTap) {
                HStack {
                    Image(systemName: location.icon)
                        .font(.title2)
                        .foregroundColor(isSelected ? AppTheme.accentAmber : AppTheme.textSecondary)
                        .frame(width: 40)
                    
                    VStack(alignment: .leading, spacing: 2) {
                        Text(location.rawValue)
                            .font(.subheadline)
                            .fontWeight(isSelected ? .semibold : .regular)
                            .foregroundColor(AppTheme.textPrimary)
                        
                        Text("\(equipmentCount) equipment items")
                            .font(.caption)
                            .foregroundColor(AppTheme.textSecondary)
                    }
                    
                    Spacer()
                    
                    if isSelected {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(AppTheme.accentAmber)
                    }
                }
            }
            .buttonStyle(.plain)
            
            if let onEdit = onEditEquipment {
                Button(action: onEdit) {
                    Image(systemName: "pencil.circle")
                        .font(.title2)
                        .foregroundColor(AppTheme.textSecondary)
                }
                .buttonStyle(.plain)
            }
        }
    }
}

// MARK: - Equipment Editor Sheet
struct EquipmentEditorSheet: View {
    @EnvironmentObject var viewModel: AppViewModel
    @Environment(\.dismiss) var dismiss
    let location: WorkoutLocation
    
    @State private var selectedEquipment: Set<Equipment> = []
    
    var body: some View {
        NavigationStack {
            List {
                ForEach(Equipment.allCases) { equipment in
                    Button(action: {
                        if selectedEquipment.contains(equipment) {
                            selectedEquipment.remove(equipment)
                        } else {
                            selectedEquipment.insert(equipment)
                        }
                    }) {
                        HStack {
                            Image(systemName: equipment.icon)
                                .font(.title2)
                                .foregroundColor(selectedEquipment.contains(equipment) ? AppTheme.accentAmber : AppTheme.textSecondary)
                                .frame(width: 40)
                            
                            Text(equipment.rawValue)
                                .foregroundColor(AppTheme.textPrimary)
                            
                            Spacer()
                            
                            if selectedEquipment.contains(equipment) {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundColor(AppTheme.accentAmber)
                            } else {
                                Image(systemName: "circle")
                                    .foregroundColor(AppTheme.textSecondary.opacity(0.5))
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
            .navigationTitle("Equipment at \(location.rawValue)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        viewModel.updateLocationEquipment(location, equipment: selectedEquipment)
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
            .onAppear {
                if let profile = viewModel.profile.locationProfiles.first(where: { $0.location == location }) {
                    selectedEquipment = profile.equipment
                } else {
                    selectedEquipment = location.defaultEquipment
                }
            }
        }
    }
}

// MARK: - Exercise Preview Row
struct ExercisePreviewRow: View {
    let exercise: Exercise
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: exercise.equipment.icon)
                .font(.caption)
                .foregroundColor(AppTheme.accentAmber)
                .frame(width: 24)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(exercise.name)
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundColor(AppTheme.textPrimary)
                
                Text("\(exercise.sets) sets × \(exercise.reps)")
                    .font(.caption2)
                    .foregroundColor(AppTheme.textSecondary)
            }
            
            Spacer()
            
            Text(exercise.muscles.first ?? "")
                .font(.caption2)
                .foregroundColor(AppTheme.textSecondary)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(AppTheme.surfaceLight)
                .cornerRadius(4)
        }
    }
}

// MARK: - Quick Actions Grid
struct QuickActionsGrid: View {
    @EnvironmentObject var viewModel: AppViewModel
    @State private var showCheckIn = false
    @State private var showHealthData = false
    @State private var showGrialou = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Quick Actions")
                .font(.headline)
                .foregroundColor(AppTheme.textPrimary)
                .padding(.horizontal)
            
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                QuickActionCard(
                    icon: "checklist",
                    title: "Daily Check-In",
                    subtitle: viewModel.todaysCheckIn != nil ? "Completed" : "Not done",
                    color: viewModel.todaysCheckIn != nil ? .green : .orange,
                    action: { showCheckIn = true }
                )
                
                QuickActionCard(
                    icon: "heart.text.square",
                    title: "Health Data",
                    subtitle: "\(viewModel.medications.count) meds tracked",
                    color: .red,
                    action: { showHealthData = true }
                )
                
                QuickActionCard(
                    icon: "fork.knife",
                    title: "Log Meal",
                    subtitle: "Track nutrition",
                    color: .green,
                    action: { viewModel.selectedTab = 1 }
                )
                
                QuickActionCard(
                    icon: "chart.line.uptrend.xyaxis",
                    title: "Progress",
                    subtitle: "View stats",
                    color: .blue,
                    action: { viewModel.selectedTab = 2 }
                )
                
                QuickActionCard(
                    icon: "dumbbell.fill",
                    title: "Grialou Program",
                    subtitle: "Body part split",
                    color: .purple,
                    action: { showGrialou = true }
                )
            }
            .padding(.horizontal)
        }
        .sheet(isPresented: $showCheckIn) {
            DailyCheckInView()
        }
        .sheet(isPresented: $showHealthData) {
            HealthDataView()
        }
        .sheet(isPresented: $showGrialou) {
            GrialouHomeView()
        }
    }
}

struct QuickActionCard: View {
    let icon: String
    let title: String
    let subtitle: String
    let color: Color
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.title2)
                    .foregroundColor(color)
                    .frame(width: 40)
                
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(AppTheme.textPrimary)
                    
                    Text(subtitle)
                        .font(.caption)
                        .foregroundColor(AppTheme.textSecondary)
                }
                
                Spacer()
            }
            .padding()
            .background(Color.white)
            .cornerRadius(AppTheme.cornerRadiusMedium)
            .shadow(color: AppTheme.cardShadow, radius: 4, x: 0, y: 2)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Daily Tip Card
struct DailyTipCard: View {
    let tips = [
        ("Minimum Effective Dose", "Do the least necessary to produce the desired outcome. More isn't better."),
        ("The 80/20 Rule", "Focus on compound movements: they deliver 80% of results from 20% of exercises."),
        ("Sleep is Non-Negotiable", "7-9 hours in a cool, dark room. It's the legal performance-enhancing drug."),
        ("Protein Timing", "Eat 20-30g protein within 30 minutes of waking and after training."),
        ("Cold Exposure", "2-3 minutes of cold shower post-workout can accelerate recovery."),
        ("Deload Regularly", "Every 4-6 weeks, reduce volume by 40-50% to allow supercompensation."),
        ("Track Everything", "What gets measured gets managed. Log workouts, sleep, and nutrition."),
        ("Consistency > Intensity", "3 moderate workouts per week beats 1 intense one followed by burnout."),
    ]
    
    var todaysTip: (String, String) {
        let dayOfYear = Calendar.current.ordinality(of: .day, in: .year, for: Date()) ?? 0
        return tips[dayOfYear % tips.count]
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "lightbulb.fill")
                    .foregroundColor(AppTheme.accentAmber)
                
                Text("Tim Ferriss Principle")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundColor(AppTheme.textPrimary)
            }
            
            Text(todaysTip.0)
                .font(.headline)
                .foregroundColor(AppTheme.primaryNavy)
            
            Text(todaysTip.1)
                .font(.subheadline)
                .foregroundColor(AppTheme.textSecondary)
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            LinearGradient(
                colors: [AppTheme.accentAmber.opacity(0.1), AppTheme.accentGold.opacity(0.05)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .cornerRadius(AppTheme.cornerRadiusMedium)
        .padding(.horizontal)
    }
}

#Preview {
    ReadinessDashboardView()
        .environmentObject(AppViewModel())
}
