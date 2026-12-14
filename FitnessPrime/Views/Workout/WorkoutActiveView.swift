import SwiftUI

struct WorkoutActiveView: View {
    @EnvironmentObject var viewModel: AppViewModel
    @State private var showExitConfirmation = false
    
    var currentExercise: Exercise? {
        guard let workout = viewModel.currentWorkout else { return nil }
        let allExercises = workout.allExercises
        guard viewModel.activeExerciseIndex < allExercises.count else { return nil }
        return allExercises[viewModel.activeExerciseIndex]
    }
    
    var exercisePhase: String {
        guard let workout = viewModel.currentWorkout else { return "" }
        let warmupCount = workout.warmup.count
        let mainCount = workout.exercises.count
        
        if viewModel.activeExerciseIndex < warmupCount {
            return "Warm Up"
        } else if viewModel.activeExerciseIndex < warmupCount + mainCount {
            return "Main Workout"
        } else {
            return "Cool Down"
        }
    }
    
    var progress: Double {
        guard let workout = viewModel.currentWorkout else { return 0 }
        return Double(viewModel.activeExerciseIndex + 1) / Double(workout.allExercises.count)
    }
    
    var body: some View {
        ZStack {
            AppTheme.surfaceLight
                .ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Header
                WorkoutHeader(
                    phase: exercisePhase,
                    progress: progress,
                    onExit: { showExitConfirmation = true }
                )
                
                if viewModel.isResting {
                    // Rest Screen
                    RestView()
                } else if let exercise = currentExercise {
                    if let partner = viewModel.supersetPartner(of: exercise) {
                        SupersetView(first: exercise, second: partner)
                    } else {
                        ExerciseDetailView(exercise: exercise)
                    }
                }
                
                // Navigation Controls
                WorkoutNavigationControls()
            }
        }
        .alert("Exit Workout?", isPresented: $showExitConfirmation) {
            Button("Continue Workout", role: .cancel) { }
            Button("Exit", role: .destructive) {
                viewModel.cancelWorkout()
            }
        } message: {
            Text("Your progress will not be saved if you exit now.")
        }
    }
}

// MARK: - Workout Header
struct WorkoutHeader: View {
    let phase: String
    let progress: Double
    let onExit: () -> Void
    
    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Button(action: onExit) {
                    Image(systemName: "xmark")
                        .font(.title3)
                        .foregroundColor(AppTheme.textSecondary)
                        .padding(12)
                        .background(Color.white)
                        .clipShape(Circle())
                }
                
                Spacer()
                
                Text(phase)
                    .font(.headline)
                    .foregroundColor(AppTheme.textPrimary)
                
                Spacer()
                
                // Placeholder for symmetry
                Color.clear
                    .frame(width: 44, height: 44)
            }
            
            ProgressBar(progress: progress)
        }
        .padding()
        .background(Color.white)
    }
}

// MARK: - Exercise Detail View
struct ExerciseDetailView: View {
    @EnvironmentObject var viewModel: AppViewModel
    let exercise: Exercise
    @State private var showFullTip = false
    
    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Animation + Quick Cue Card
                VStack(spacing: 16) {
                    // Animated stick figure
                    ExerciseAnimationView(exerciseId: exercise.id)
                        .frame(height: 120)
                    
                    // Exercise name, with swap and preference options for main exercises
                    HStack(spacing: 6) {
                        Text(exercise.name)
                            .font(.title2)
                            .fontWeight(.bold)
                            .foregroundColor(AppTheme.textPrimary)

                        if exercise.category == .strength,
                           viewModel.currentWorkout?.exercises.contains(where: { $0.id == exercise.id }) == true {
                            ExerciseOptionsMenu(
                                exercise: exercise,
                                alternatives: viewModel.alternatives(
                                    for: exercise, avoiding: viewModel.currentWorkout?.exercises ?? []),
                                onSwap: { viewModel.swapExercise(exercise, with: $0) },
                                onExclude: { alternative in
                                    if let alternative { viewModel.swapExercise(exercise, with: alternative) }
                                }
                            )
                        }
                    }
                    
                    // Quick cue - the main instruction
                    Text(QuickCues.cue(for: exercise.id))
                        .font(.headline)
                        .foregroundColor(AppTheme.primaryNavy)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                        .padding(.vertical, 12)
                        .frame(maxWidth: .infinity)
                        .background(AppTheme.accentAmber.opacity(0.15))
                        .cornerRadius(AppTheme.cornerRadiusMedium)
                    
                    // Muscle badges
                    FlowLayout(spacing: 8) {
                        ForEach(exercise.muscles, id: \.self) { muscle in
                            MuscleBadge(muscle: muscle)
                        }
                    }
                }
                .padding()
                .background(Color.white)
                .cornerRadius(AppTheme.cornerRadiusLarge)
                .shadow(color: AppTheme.cardShadow, radius: 8, x: 0, y: 4)
                .padding(.horizontal)
                
                // Exercise Parameters
                HStack(spacing: 12) {
                    ExerciseParameterCard(
                        title: "Sets",
                        value: "\(exercise.sets)",
                        icon: "square.stack.3d.up.fill"
                    )
                    
                    ExerciseParameterCard(
                        title: "Reps",
                        value: exercise.reps,
                        icon: "repeat"
                    )
                    
                    ExerciseParameterCard(
                        title: "Rest",
                        value: "\(exercise.restSeconds)s",
                        icon: "timer"
                    )
                }
                .padding(.horizontal)
                
                if exercise.isLoggable {
                    SetLogCard(exercise: exercise)
                }

                // Equipment badge
                HStack {
                    Image(systemName: exercise.equipment.icon)
                        .foregroundColor(AppTheme.accentAmber)
                    Text(exercise.equipment.rawValue)
                        .font(.subheadline)
                        .foregroundColor(AppTheme.textSecondary)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(AppTheme.surfaceLight)
                .cornerRadius(20)
                
                // Timer for timed exercises
                if let duration = exercise.durationSeconds {
                    TimerView(totalSeconds: duration)
                }
                
                // Form tip (expandable)
                if let tip = FormTips.tip(for: exercise.id) {
                    VStack(alignment: .leading, spacing: 8) {
                        Button(action: { showFullTip.toggle() }) {
                            HStack {
                                Image(systemName: "lightbulb.fill")
                                    .foregroundColor(AppTheme.accentAmber)
                                Text("Form Tip")
                                    .font(.subheadline)
                                    .fontWeight(.medium)
                                Spacer()
                                Image(systemName: showFullTip ? "chevron.up" : "chevron.down")
                                    .font(.caption)
                            }
                            .foregroundColor(AppTheme.textPrimary)
                        }
                        
                        if showFullTip {
                            Text(tip)
                                .font(.subheadline)
                                .foregroundColor(AppTheme.textSecondary)
                                .padding(.top, 4)
                        }
                    }
                    .padding()
                    .background(Color.white)
                    .cornerRadius(AppTheme.cornerRadiusMedium)
                    .padding(.horizontal)
                }
                
                // Watch video link (smaller, secondary)
                Button(action: {
                    viewModel.showVideo(for: exercise)
                }) {
                    HStack {
                        Image(systemName: "play.circle")
                        Text("Watch Full Tutorial")
                    }
                    .font(.subheadline)
                    .foregroundColor(AppTheme.textSecondary)
                }
                .padding(.top, 8)
                
                Spacer(minLength: 100)
            }
            .padding(.top)
        }
        .scrollDismissesKeyboard(.interactively)
        .sheet(isPresented: $viewModel.showVideoTutorial) {
            if let exercise = viewModel.currentVideoExercise {
                VideoTutorialSheet(exercise: exercise)
            }
        }
    }
}


struct ExerciseParameterCard: View {
    let title: String
    let value: String
    let icon: String
    
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundColor(AppTheme.accentAmber)
            
            Text(value)
                .font(.title2)
                .fontWeight(.bold)
                .foregroundColor(AppTheme.textPrimary)
            
            Text(title)
                .font(.caption)
                .foregroundColor(AppTheme.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(Color.white)
        .cornerRadius(AppTheme.cornerRadiusMedium)
        .shadow(color: AppTheme.cardShadow, radius: 4, x: 0, y: 2)
    }
}

// MARK: - Timer View
struct TimerView: View {
    @EnvironmentObject var viewModel: AppViewModel
    let totalSeconds: Int
    
    var body: some View {
        VStack(spacing: 16) {
            ZStack {
                Circle()
                    .stroke(AppTheme.surfaceMedium, lineWidth: 8)
                    .frame(width: 150, height: 150)
                
                Circle()
                    .trim(from: 0, to: CGFloat(viewModel.exerciseTimer) / CGFloat(totalSeconds))
                    .stroke(AppTheme.accentAmber, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                    .frame(width: 150, height: 150)
                    .rotationEffect(.degrees(-90))
                
                Text(formatTime(viewModel.exerciseTimer))
                    .font(.system(size: 36, weight: .bold, design: .monospaced))
                    .foregroundColor(AppTheme.textPrimary)
            }
            
            HStack(spacing: 16) {
                if !viewModel.isTimerRunning {
                    Button(action: {
                        viewModel.startExerciseTimer(seconds: totalSeconds)
                    }) {
                        HStack {
                            Image(systemName: "play.fill")
                            Text("Start Timer")
                        }
                        .font(.headline)
                        .foregroundColor(.white)
                        .padding(.horizontal, 24)
                        .padding(.vertical, 12)
                        .background(AppTheme.accentAmber)
                        .cornerRadius(AppTheme.cornerRadiusMedium)
                    }
                } else {
                    Button(action: {
                        viewModel.stopTimers()
                    }) {
                        HStack {
                            Image(systemName: "stop.fill")
                            Text("Stop")
                        }
                        .font(.headline)
                        .foregroundColor(.white)
                        .padding(.horizontal, 24)
                        .padding(.vertical, 12)
                        .background(Color.red)
                        .cornerRadius(AppTheme.cornerRadiusMedium)
                    }
                }
            }
        }
        .padding()
        .background(Color.white)
        .cornerRadius(AppTheme.cornerRadiusLarge)
        .shadow(color: AppTheme.cardShadow, radius: 4, x: 0, y: 2)
        .padding(.horizontal)
    }
    
    private func formatTime(_ seconds: Int) -> String {
        let mins = seconds / 60
        let secs = seconds % 60
        return String(format: "%d:%02d", mins, secs)
    }
}

// MARK: - Rest View
struct RestView: View {
    @EnvironmentObject var viewModel: AppViewModel
    @ObservedObject private var log = ExerciseLogStore.shared
    
    var body: some View {
        VStack(spacing: 28) {
            Spacer()
            
            Text("Rest")
                .font(.title)
                .fontWeight(.bold)
                .foregroundColor(AppTheme.textPrimary)
            
            ZStack {
                Circle()
                    .stroke(AppTheme.surfaceMedium, lineWidth: 12)
                    .frame(width: 200, height: 200)
                
                Circle()
                    .trim(from: 0, to: min(1, CGFloat(viewModel.restTimeRemaining) / CGFloat(max(1, viewModel.restTimeTotal))))
                    .stroke(AppTheme.accentAmber, style: StrokeStyle(lineWidth: 12, lineCap: .round))
                    .frame(width: 200, height: 200)
                    .rotationEffect(.degrees(-90))
                    .animation(.linear(duration: 0.5), value: viewModel.restTimeRemaining)
                
                Text("\(viewModel.restTimeRemaining)")
                    .font(.system(size: 64, weight: .bold, design: .monospaced))
                    .foregroundColor(AppTheme.textPrimary)
            }
            
            if let last = log.lastDone {
                VStack(spacing: 10) {
                    Text("How many more reps could you have done?")
                        .font(.subheadline)
                        .foregroundColor(AppTheme.textSecondary)
                    ReserveChips(exerciseId: last.exerciseId, setId: last.setId)
                }
                .padding()
                .background(Color.white)
                .cornerRadius(AppTheme.cornerRadiusMedium)
            }

            HStack(spacing: 12) {
                Button(action: { viewModel.adjustRestTimer(by: -15) }) {
                    Text("-15s")
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(AppTheme.primaryNavy)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)
                        .background(Color.white)
                        .cornerRadius(AppTheme.cornerRadiusMedium)
                        .overlay(
                            RoundedRectangle(cornerRadius: AppTheme.cornerRadiusMedium)
                                .stroke(AppTheme.surfaceMedium, lineWidth: 1)
                        )
                }

                Button(action: {
                    viewModel.skipRest()
                }) {
                    Text("Skip Rest")
                        .font(.headline)
                        .foregroundColor(AppTheme.textSecondary)
                        .padding(.horizontal, 24)
                        .padding(.vertical, 12)
                        .background(Color.white)
                        .cornerRadius(AppTheme.cornerRadiusMedium)
                        .overlay(
                            RoundedRectangle(cornerRadius: AppTheme.cornerRadiusMedium)
                                .stroke(AppTheme.surfaceMedium, lineWidth: 1)
                        )
                }

                Button(action: { viewModel.adjustRestTimer(by: 15) }) {
                    Text("+15s")
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(AppTheme.primaryNavy)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)
                        .background(Color.white)
                        .cornerRadius(AppTheme.cornerRadiusMedium)
                        .overlay(
                            RoundedRectangle(cornerRadius: AppTheme.cornerRadiusMedium)
                                .stroke(AppTheme.surfaceMedium, lineWidth: 1)
                        )
                }
            }
            
            Spacer()
        }
    }
}

// MARK: - Navigation Controls
struct WorkoutNavigationControls: View {
    @EnvironmentObject var viewModel: AppViewModel
    @State private var showEffortRating = false
    
    var isLastExercise: Bool { viewModel.isOnLastStep }
    
    var body: some View {
        HStack(spacing: 16) {
            // Previous Button
            Button(action: {
                viewModel.previousExercise()
            }) {
                Image(systemName: "chevron.left")
                    .font(.title2)
                    .foregroundColor(viewModel.activeExerciseIndex > 0 ? AppTheme.textPrimary : AppTheme.textSecondary.opacity(0.5))
                    .frame(width: 56, height: 56)
                    .background(Color.white)
                    .cornerRadius(AppTheme.cornerRadiusMedium)
            }
            .disabled(viewModel.activeExerciseIndex == 0)
            
            // Complete / Next Button
            Button(action: {
                if isLastExercise {
                    showEffortRating = true
                } else {
                    viewModel.nextExercise()
                }
            }) {
                HStack {
                    Text(isLastExercise ? "Complete Workout" : "Next Exercise")
                    Image(systemName: isLastExercise ? "checkmark" : "chevron.right")
                }
                .font(.headline)
                .fontWeight(.semibold)
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 56)
                .background(isLastExercise ? AppTheme.success : AppTheme.primaryNavy)
                .cornerRadius(AppTheme.cornerRadiusMedium)
            }
        }
        .padding()
        .background(Color.white)
        .shadow(color: AppTheme.cardShadow, radius: 8, x: 0, y: -4)
        .confirmationDialog("How hard was that?", isPresented: $showEffortRating, titleVisibility: .visible) {
            ForEach(Array(EffortRating.labels.enumerated()), id: \.offset) { index, label in
                Button("\(index + 1) · \(label)") { viewModel.completeWorkout(effort: index + 1) }
            }
            Button("Skip rating") { viewModel.completeWorkout() }
            Button("Keep going", role: .cancel) { }
        }
    }
}

enum EffortRating {
    static let labels = ["Easy", "Moderate", "Hard", "Very hard", "All-out"]
}

// MARK: - Set Log

/// Weight and reps for each set of the current exercise. Marking a set done
/// starts the rest timer, so the session runs at the pace the plan assumes.
struct SetLogCard: View {
    @EnvironmentObject var viewModel: AppViewModel
    @ObservedObject private var log = ExerciseLogStore.shared
    let exercise: Exercise
    /// Rest started after each set. Nil uses the exercise's own rest; 0 starts none
    /// (the first half of a superset goes straight into the second).
    var restAfterSet: Int? = nil
    var title = "Log Your Sets"

    private var sets: [LoggedSet] { log.sets(for: exercise) }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(title)
                    .font(.headline)
                    .foregroundColor(AppTheme.textPrimary)
                Spacer()
                Text(historyText)
                    .font(.caption)
                    .foregroundColor(AppTheme.textSecondary)
            }

            if let nextIndex = sets.firstIndex(where: { !$0.done }) {
                TempoPacerView(
                    setNumber: nextIndex + 1,
                    targetReps: sets[nextIndex].reps
                ) { pacedReps, tutSeconds, avgTempo in
                    completeWithPacer(index: nextIndex, reps: pacedReps, tut: tutSeconds, tempo: avgTempo)
                }
                .id("\(exercise.id)-\(nextIndex)")
            }

            ForEach(Array(sets.enumerated()), id: \.element.id) { index, set in
              VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 10) {
                    Text("Set \(index + 1)")
                        .font(.subheadline)
                        .foregroundColor(AppTheme.textSecondary)
                        .frame(width: 48, alignment: .leading)

                    if exercise.usesWeight {
                        numberField(value: Binding(
                            get: { set.weight },
                            set: { change(index, with: $0) { $0.weight = max(0, $1) } }
                        ), unit: "lb")
                    }
                    numberField(value: Binding(
                        get: { Double(set.reps) },
                        set: { change(index, with: $0) { $0.reps = max(0, Int($1)) } }
                    ), unit: "reps")

                    Spacer()

                    Button(action: { toggleDone(index) }) {
                        Image(systemName: set.done ? "checkmark.circle.fill" : "circle")
                            .font(.title2)
                            .foregroundColor(set.done ? AppTheme.success : AppTheme.textSecondary.opacity(0.5))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(set.done ? "Set \(index + 1) done" : "Mark set \(index + 1) done")
                }
                if set.done {
                    if set.timeUnderTension != nil || set.tempoSeconds != nil || set.velocityLossPercent != nil {
                        HStack(spacing: 8) {
                            if let tut = set.timeUnderTension {
                                metricChip("TUT \(tut)s", color: AppTheme.primaryNavy)
                            }
                            if let tempo = set.tempoSeconds {
                                metricChip(String(format: "%.1fs/rep", tempo), color: .secondary)
                            }
                            if let loss = set.velocityLossPercent {
                                metricChip("Vel -\(loss)%", color: loss >= 20 ? .orange : AppTheme.success)
                            }
                        }
                        .padding(.leading, 58)
                    }
                    ReserveChips(exerciseId: exercise.id, setId: set.id, compact: true)
                        .padding(.leading, 58)
                }
              }
            }
        }
        .padding()
        .background(Color.white)
        .cornerRadius(AppTheme.cornerRadiusMedium)
        .padding(.horizontal)
    }

    private var historyText: String {
        guard let top = log.lastEntry(for: exercise)?.topSet else { return "First time logging" }
        if exercise.usesWeight {
            return "Last: \(Self.format(top.weight)) lb × \(top.reps) · Best \(Self.format(log.personalBest(for: exercise))) lb"
        }
        return "Last: \(top.reps) reps"
    }

    private func numberField(value: Binding<Double>, unit: String) -> some View {
        HStack(spacing: 4) {
            TextField("0", value: value, format: .number)
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.center)
                .font(.headline)
                .frame(width: 56)
                .padding(.vertical, 6)
                .background(AppTheme.surfaceLight)
                .cornerRadius(8)
            Text(unit)
                .font(.caption)
                .foregroundColor(AppTheme.textSecondary)
        }
    }

    private func change(_ index: Int, with value: Double, _ apply: (inout LoggedSet, Double) -> Void) {
        var updated = sets
        apply(&updated[index], value)
        // A changed weight carries down to the sets not yet done.
        if exercise.usesWeight {
            for later in updated.indices where later > index && !updated[later].done {
                updated[later].weight = updated[index].weight
            }
        }
        log.update(updated, for: exercise)
    }

    private func metricChip(_ text: String, color: Color) -> some View {
        Text(text)
            .font(.caption2.weight(.semibold))
            .foregroundColor(color)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(AppTheme.surfaceLight)
            .cornerRadius(6)
    }

    private func completeWithPacer(index: Int, reps: Int, tut: Int, tempo: Double?) {
        var updated = sets
        guard updated.indices.contains(index) else { return }
        updated[index].reps = max(1, reps)
        updated[index].timeUnderTension = tut
        updated[index].tempoSeconds = tempo
        updated[index].velocityLossPercent = nil
        updated[index].done = true
        log.update(updated, for: exercise)
        log.noteDone(exerciseId: exercise.id, setId: updated[index].id)
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        let isLastSet = index == updated.count - 1
        let rest = restAfterSet ?? exercise.restSeconds
        if !isLastSet, rest > 0 {
            viewModel.startRestTimer(seconds: rest)
        }
    }

    private func toggleDone(_ index: Int) {
        var updated = sets
        updated[index].done.toggle()
        if !updated[index].done {
            updated[index].rir = nil
            updated[index].tempoSeconds = nil
            updated[index].velocityLossPercent = nil
            updated[index].timeUnderTension = nil
        }
        log.update(updated, for: exercise)
        if updated[index].done { log.noteDone(exerciseId: exercise.id, setId: updated[index].id) }
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        let isLastSet = index == updated.count - 1
        let rest = restAfterSet ?? exercise.restSeconds
        if updated[index].done, !isLastSet, rest > 0 {
            viewModel.startRestTimer(seconds: rest)
        }
    }

    private static func format(_ weight: Double) -> String {
        weight == weight.rounded() ? String(Int(weight)) : String(format: "%.1f", weight)
    }
}

// MARK: - Reps in reserve

/// "How many more could you have done?" for one finished set. The answer
/// steers the weight suggested next time.
struct ReserveChips: View {
    @ObservedObject private var log = ExerciseLogStore.shared
    let exerciseId: String
    let setId: UUID
    var compact = false

    static let labels = ["0", "1", "2", "3", "4+"]

    var body: some View {
        let chosen = log.reserve(exerciseId: exerciseId, setId: setId)
        HStack(spacing: compact ? 6 : 10) {
            if compact {
                Text("Reps left")
                    .font(.caption)
                    .foregroundColor(AppTheme.textSecondary)
            }
            ForEach(Array(Self.labels.enumerated()), id: \.offset) { value, label in
                Button {
                    log.setReserve(chosen == value ? nil : value, exerciseId: exerciseId, setId: setId)
                } label: {
                    Text(label)
                        .font(compact ? .caption.weight(.semibold) : .headline)
                        .frame(width: compact ? 30 : 48, height: compact ? 26 : 44)
                        .foregroundColor(chosen == value ? .white : AppTheme.textPrimary)
                        .background(chosen == value ? AppTheme.primaryNavy : AppTheme.surfaceLight)
                        .cornerRadius(8)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(label) reps left in reserve")
            }
        }
    }
}

// MARK: - Video Tutorial Sheet
struct VideoTutorialSheet: View {
    let exercise: Exercise

    var hasImages: Bool {
        !ExerciseImageMapping.imageURLs(for: exercise.id).isEmpty
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    Text(exercise.name)
                        .font(.title2)
                        .fontWeight(.bold)

                    if hasImages {
                        ExerciseImageViewer(exerciseId: exercise.id)
                            .padding(.horizontal)

                        Text("Form Demonstration")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }

                    if !exercise.description.isEmpty {
                        Text(exercise.description)
                            .font(.body)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                    }

                    if let youtubeURL = URL(string: exercise.youtubeSearchURL) {
                        Link(destination: youtubeURL) {
                            HStack {
                                Image(systemName: "play.fill")
                                Text(hasImages ? "Also Search YouTube" : "Open in YouTube")
                            }
                            .font(.headline)
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(hasImages ? Color.gray : Color.red)
                            .cornerRadius(AppTheme.cornerRadiusMedium)
                        }
                        .padding(.horizontal)
                    }
                }
                .padding(.vertical)
            }
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

#Preview {
    WorkoutActiveView()
        .environmentObject(AppViewModel())
}
