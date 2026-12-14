import SwiftUI

private enum Palette {
    static let amber = Color(red: 0.831, green: 0.635, blue: 0.329)
    static let green = Color(red: 0.298, green: 0.686, blue: 0.314)
}

struct RootView: View {
    @EnvironmentObject var model: WatchModel

    var body: some View {
        // Re-checked every second so the rest screen appears and leaves on time.
        TimelineView(.periodic(from: .now, by: 1)) { context in
            if !model.state.active {
                IdleView()
            } else if let end = model.state.restEndsAt, end > context.date {
                RestView(end: end, now: context.date)
            } else {
                StepView()
            }
        }
    }
}

// MARK: - No workout

struct IdleView: View {
    @EnvironmentObject var model: WatchModel

    var body: some View {
        ScrollView {
            VStack(spacing: 8) {
                Image(systemName: "figure.strengthtraining.traditional")
                    .font(.title2)
                    .foregroundColor(Palette.amber)
                Text("Start a workout on your iPhone")
                    .font(.headline)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                Text("It shows up here, so you can tick off sets from your wrist.")
                    .font(.footnote)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                Button("Check again") { model.refresh() }
                    .font(.footnote)
            }
            .padding(.horizontal, 4)
        }
    }
}

// MARK: - Rest

struct RestView: View {
    @EnvironmentObject var model: WatchModel
    let end: Date
    let now: Date

    var body: some View {
        ScrollView {
            VStack(spacing: 6) {
                Text("Rest")
                    .font(.footnote)
                    .foregroundColor(.secondary)
                Text("\(max(0, Int(end.timeIntervalSince(now).rounded(.up))))")
                    .font(.system(size: 52, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundColor(Palette.amber)

                if model.lastDone != nil {
                    Text("Reps left in the tank?")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                    HStack(spacing: 3) {
                        ForEach(0..<5) { value in
                            Button {
                                model.setReserve(value)
                            } label: {
                                Text(value == 4 ? "4+" : "\(value)")
                                    .font(.footnote.weight(.semibold))
                                    .frame(maxWidth: .infinity, minHeight: 30)
                                    .background(model.lastDoneReserve == value ? Palette.amber : Color.white.opacity(0.15))
                                    .foregroundColor(model.lastDoneReserve == value ? .black : .white)
                                    .cornerRadius(7)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                Button("Skip rest") { model.skipRest() }
                    .padding(.top, 4)
            }
        }
    }
}

// MARK: - Exercise

struct StepView: View {
    @EnvironmentObject var model: WatchModel
    @EnvironmentObject var recorder: WorkoutRecorder
    @State private var showFinish = false

    /// The exercise to do next: in a superset, the half with fewer sets done.
    private var current: (exercise: WatchExercise, set: Int)? {
        model.state.exercises
            .compactMap { exercise -> (WatchExercise, Int, Int)? in
                guard exercise.loggable, let next = exercise.sets.firstIndex(where: { !$0.done }) else { return nil }
                return (exercise, next, exercise.sets.filter(\.done).count)
            }
            .min { $0.2 < $1.2 }
            .map { ($0.0, $0.1) }
    }

    var body: some View {
        let state = model.state
        ScrollView {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("\(state.phase) \(state.step)/\(state.stepCount)")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                    Spacer()
                    if let beats = recorder.heartRate {
                        Label("\(Int(beats))", systemImage: "heart.fill")
                            .font(.caption2.weight(.semibold))
                            .foregroundColor(.red)
                    }
                }

                if let current {
                    SetEntry(exercise: current.exercise, index: current.set,
                             letter: letter(for: current.exercise))
                        .id("\(current.exercise.id)-\(current.set)")
                    Button("Skip to next exercise") { advance() }
                        .font(.footnote)
                        .padding(.top, 6)
                } else {
                    ForEach(state.exercises) { exercise in
                        Text(exercise.name)
                            .font(.headline)
                        Text(exercise.loggable ? "All sets done" : exercise.detail)
                            .font(.footnote)
                            .foregroundColor(exercise.loggable ? Palette.green : .secondary)
                    }
                    Button(state.isLastStep ? "Finish workout" : "Next exercise") { advance() }
                        .tint(state.isLastStep ? Palette.green : Palette.amber)
                        .buttonStyle(.borderedProminent)
                        .padding(.top, 4)
                }

                if state.step > 1 {
                    Button("Back") { model.previous() }
                        .font(.footnote)
                }
            }
        }
        .confirmationDialog("How hard was that?", isPresented: $showFinish, titleVisibility: .visible) {
            ForEach(Array(["Easy", "Moderate", "Hard", "Very hard", "All-out"].enumerated()), id: \.offset) { index, label in
                Button("\(index + 1) · \(label)") { model.finish(effort: index + 1) }
            }
            Button("Skip rating") { model.finish(effort: nil) }
            Button("Keep going", role: .cancel) { }
        }
    }

    private func advance() {
        if model.state.isLastStep {
            showFinish = true
        } else {
            model.next()
        }
    }

    private func letter(for exercise: WatchExercise) -> String? {
        guard model.state.exercises.count == 2 else { return nil }
        return model.state.exercises.first?.id == exercise.id ? "A" : "B"
    }
}

/// One set: adjust the weight and reps if they differed, optionally auto-track reps via wrist IMU, then tap Done.
struct SetEntry: View {
    @EnvironmentObject var model: WatchModel
    @StateObject private var tracker = RepMotionTracker()
    let exercise: WatchExercise
    let index: Int
    let letter: String?

    @State private var weight: Double
    @State private var reps: Int

    init(exercise: WatchExercise, index: Int, letter: String?) {
        self.exercise = exercise
        self.index = index
        self.letter = letter
        _weight = State(initialValue: exercise.sets[index].weight)
        _reps = State(initialValue: exercise.sets[index].reps)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text((letter.map { "\($0) · " } ?? "") + exercise.name)
                .font(.headline)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
            Text("Set \(index + 1) of \(exercise.sets.count) · \(exercise.detail)")
                .font(.caption2)
                .foregroundColor(.secondary)

            if tracker.isAvailable {
                Button {
                    if tracker.isTracking {
                        tracker.stop()
                    } else {
                        tracker.start()
                    }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: tracker.isTracking ? "waveform.circle.fill" : "waveform")
                        Text(tracker.isTracking ? "Tracking · \(tracker.timeUnderTension)s" : "Auto-Track Reps")
                            .font(.caption2.weight(.semibold))
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .tint(tracker.isTracking ? Palette.amber : .blue)
            }

            if let loss = tracker.velocityLossPercent {
                HStack(spacing: 4) {
                    Text("Vel -\(loss)%")
                        .font(.caption2.weight(.semibold))
                        .foregroundColor(loss >= 20 ? .orange : Palette.green)
                    if let tempo = tracker.averageTempoSeconds {
                        Text("· \(String(format: "%.1f", tempo))s/rep")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                }
            }

            if exercise.usesWeight {
                stepper(text: "\(format(weight)) lb",
                        minus: { weight = max(0, weight - 5) }, plus: { weight += 5 })
            }
            stepper(text: "\(reps) reps",
                    minus: { reps = max(1, reps - 1) }, plus: { reps += 1 })

            Button {
                let wasTracking = tracker.isTracking || tracker.repCount > 0
                tracker.stop()
                model.markDone(
                    exercise: exercise,
                    set: index,
                    weight: weight,
                    reps: reps,
                    tempoSeconds: wasTracking ? tracker.averageTempoSeconds : nil,
                    velocityLossPercent: wasTracking ? tracker.velocityLossPercent : nil,
                    timeUnderTension: wasTracking && tracker.timeUnderTension > 0 ? tracker.timeUnderTension : nil,
                    estimatedRIR: wasTracking ? tracker.estimatedRIR : nil
                )
            } label: {
                Label("Done", systemImage: "checkmark")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(Palette.green)
        }
        .onChange(of: tracker.repCount) { _, newCount in
            if newCount > 0 { reps = newCount }
        }
        .onDisappear {
            tracker.stop()
        }
    }

    private func stepper(text: String, minus: @escaping () -> Void, plus: @escaping () -> Void) -> some View {
        HStack(spacing: 4) {
            Button(action: minus) {
                Image(systemName: "minus")
                    .frame(width: 34, height: 32)
                    .background(Color.white.opacity(0.15))
                    .cornerRadius(8)
            }
            .buttonStyle(.plain)
            Text(text)
                .font(.body.weight(.semibold))
                .monospacedDigit()
                .frame(maxWidth: .infinity)
            Button(action: plus) {
                Image(systemName: "plus")
                    .frame(width: 34, height: 32)
                    .background(Color.white.opacity(0.15))
                    .cornerRadius(8)
            }
            .buttonStyle(.plain)
        }
    }

    private func format(_ value: Double) -> String {
        value == value.rounded() ? String(Int(value)) : String(format: "%.1f", value)
    }
}
