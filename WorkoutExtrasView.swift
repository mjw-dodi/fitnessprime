import SwiftUI

// MARK: - Superset (two exercises back to back)

struct SupersetView: View {
    @EnvironmentObject var viewModel: AppViewModel
    let first: Exercise
    let second: Exercise

    private var roundRest: Int { max(first.restSeconds, second.restSeconds) }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                HStack(spacing: 10) {
                    Image(systemName: "arrow.triangle.2.circlepath")
                        .foregroundColor(AppTheme.accentAmber)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Superset")
                            .font(.headline)
                            .foregroundColor(AppTheme.textPrimary)
                        Text("Do a set of A, go straight to a set of B, then rest \(roundRest)s. Repeat.")
                            .font(.subheadline)
                            .foregroundColor(AppTheme.textSecondary)
                    }
                    Spacer(minLength: 0)
                }
                .padding()
                .background(AppTheme.accentAmber.opacity(0.15))
                .cornerRadius(AppTheme.cornerRadiusMedium)
                .padding(.horizontal)

                half("A", first, restAfterSet: 0)
                half("B", second, restAfterSet: roundRest)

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

    private func half(_ letter: String, _ exercise: Exercise, restAfterSet: Int) -> some View {
        VStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .top, spacing: 10) {
                    Text(letter)
                        .font(.headline)
                        .foregroundColor(.white)
                        .frame(width: 30, height: 30)
                        .background(AppTheme.primaryNavy)
                        .clipShape(Circle())

                    VStack(alignment: .leading, spacing: 2) {
                        Text(exercise.name)
                            .font(.title3.weight(.bold))
                            .foregroundColor(AppTheme.textPrimary)
                        Text("\(exercise.sets) sets × \(exercise.reps) · \(exercise.equipment.rawValue)")
                            .font(.subheadline)
                            .foregroundColor(AppTheme.textSecondary)
                    }

                    Spacer(minLength: 0)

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

                Text(QuickCues.cue(for: exercise.id))
                    .font(.subheadline)
                    .foregroundColor(AppTheme.primaryNavy)

                Button {
                    viewModel.showVideo(for: exercise)
                } label: {
                    Label("Watch tutorial", systemImage: "play.circle")
                        .font(.subheadline)
                        .foregroundColor(AppTheme.textSecondary)
                }
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.white)
            .cornerRadius(AppTheme.cornerRadiusMedium)
            .padding(.horizontal)

            SetLogCard(exercise: exercise, restAfterSet: restAfterSet, title: "\(letter) · log your sets")
        }
    }
}

// MARK: - Saved workouts

struct SavedWorkoutsSheet: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var viewModel: AppViewModel
    @ObservedObject private var store = SavedWorkoutStore.shared
    /// Puts a saved workout into the preview so it can be looked at or changed first.
    let onLoad: (SavedWorkout) -> Void

    private var available: Set<Equipment> {
        viewModel.profile.currentEquipment.union([.bodyweight])
    }

    var body: some View {
        NavigationStack {
            List {
                if store.workouts.isEmpty {
                    Text("No saved workouts yet. Build one you like on the Workout tab, then tap Save.")
                        .foregroundColor(AppTheme.textSecondary)
                } else {
                    Section {
                        ForEach(store.workouts) { workout in
                            row(workout)
                        }
                        .onDelete { offsets in
                            offsets.map { store.workouts[$0] }.forEach(store.delete)
                        }
                    } footer: {
                        Text("Tap a workout to load it into today's preview, where you can still swap or add exercises. Swipe to delete.")
                    }
                }
            }
            .navigationTitle("Saved workouts")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    private func row(_ workout: SavedWorkout) -> some View {
        let missing = workout.equipment.subtracting(available)
        return HStack {
            Button {
                onLoad(workout)
                dismiss()
            } label: {
                VStack(alignment: .leading, spacing: 3) {
                    Text(workout.name)
                        .font(.body.weight(.medium))
                        .foregroundColor(AppTheme.textPrimary)
                    Text("\(workout.exercises.count) exercises · about \(viewModel.estimatedSessionMinutes(main: workout.exercises)) min")
                        .font(.caption)
                        .foregroundColor(AppTheme.textSecondary)
                    if !missing.isEmpty {
                        Text("Not at this location: \(missing.map(\.rawValue).sorted().joined(separator: ", "))")
                            .font(.caption)
                            .foregroundColor(AppTheme.warning)
                    } else if let lastUsed = workout.lastUsed {
                        Text("Last done \(lastUsed.formatted(.dateTime.month().day()))")
                            .font(.caption)
                            .foregroundColor(AppTheme.textSecondary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            Button("Start") {
                store.markUsed(workout)
                dismiss()
                viewModel.startWorkoutFromPreview(exercises: workout.exercises)
            }
            .buttonStyle(.borderedProminent)
            .tint(AppTheme.primaryNavy)
        }
    }
}

// MARK: - Add an exercise to the preview

struct AddExerciseSheet: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var viewModel: AppViewModel
    /// Exercises already in the workout, which are left out of the list.
    let current: [Exercise]
    let onAdd: (Exercise) -> Void

    @State private var searchText = ""

    private var candidates: [Exercise] {
        let equipment = viewModel.profile.currentEquipment.union([.bodyweight])
        let used = Set(current.map(\.logId))
        let preferences = ExercisePreferenceStore.shared
        return equipment
            .flatMap { ExerciseDatabase.strengthExercises[$0] ?? [] }
            .filter { !used.contains($0.logId) && !preferences.isExcluded($0)
                && ExerciseRequirements.isAvailable($0, with: equipment) }
            .filter { searchText.isEmpty || $0.name.localizedCaseInsensitiveContains(searchText)
                || $0.muscles.contains { $0.localizedCaseInsensitiveContains(searchText) } }
            .sorted { $0.name < $1.name }
    }

    /// Grouped by main muscle, in body order.
    private var groups: [(title: String, exercises: [Exercise])] {
        var byMuscle: [String: [Exercise]] = [:]
        for exercise in candidates {
            byMuscle[exercise.primaryMuscles.first?.title ?? "Other", default: []].append(exercise)
        }
        let order = MuscleGroup.allCases.map(\.title) + ["Other"]
        return order.compactMap { title in byMuscle[title].map { (title: title, exercises: $0) } }
    }

    var body: some View {
        NavigationStack {
            List {
                if candidates.isEmpty {
                    Text("Nothing more to add with the equipment at this location.")
                        .foregroundColor(AppTheme.textSecondary)
                }
                ForEach(groups, id: \.title) { group in
                    Section(group.title) {
                        ForEach(group.exercises) { exercise in
                            Button {
                                onAdd(exercise)
                                dismiss()
                            } label: {
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(exercise.name)
                                            .foregroundColor(AppTheme.textPrimary)
                                        Text("\(exercise.sets) sets × \(exercise.reps) · \(exercise.equipment.rawValue)")
                                            .font(.caption)
                                            .foregroundColor(AppTheme.textSecondary)
                                    }
                                    Spacer()
                                    Image(systemName: "plus.circle")
                                        .foregroundColor(AppTheme.accentAmber)
                                }
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .searchable(text: $searchText, placement: .navigationBarDrawer(displayMode: .always),
                        prompt: "Search by name or muscle")
            .navigationTitle("Add exercise")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }
}
