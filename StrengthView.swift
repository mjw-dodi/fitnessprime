import SwiftUI
import Charts

// MARK: - Exercise options (swap, more/less often, never)

struct ExerciseOptionsMenu: View {
    @ObservedObject private var preferences = ExercisePreferenceStore.shared
    let exercise: Exercise
    let alternatives: [Exercise]
    let onSwap: (Exercise) -> Void
    /// Called after the exercise is excluded, with a replacement when one exists.
    let onExclude: (Exercise?) -> Void
    /// Takes the exercise out of this workout only. Nil hides the option.
    var onRemove: (() -> Void)? = nil

    var body: some View {
        Menu {
            Section("Swap for") {
                if alternatives.isEmpty {
                    Text("Nothing similar with this equipment")
                } else {
                    ForEach(alternatives.prefix(6)) { alternative in
                        Button("\(alternative.name) · \(alternative.equipment.rawValue)") { onSwap(alternative) }
                    }
                }
            }

            if let onRemove {
                Section {
                    Button(action: onRemove) {
                        Label("Remove from this workout", systemImage: "minus.circle")
                    }
                }
            }

            Section("In future workouts") {
                preferenceButton("Show more often", icon: "hand.thumbsup", value: .more)
                preferenceButton("Show less often", icon: "hand.thumbsdown", value: .less)
                Button(role: .destructive) {
                    preferences.set(.excluded, for: exercise)
                    onExclude(alternatives.first)
                } label: {
                    Label("Never show this", systemImage: "nosign")
                }
            }
        } label: {
            Image(systemName: "ellipsis.circle")
                .font(.body)
                .foregroundColor(AppTheme.textSecondary)
                .frame(width: 36, height: 36)
                .contentShape(Rectangle())
        }
        .accessibilityLabel("Options for \(exercise.name)")
    }

    private func preferenceButton(_ title: String, icon: String, value: ExercisePreference) -> some View {
        let isOn = preferences.preference(for: exercise) == value
        return Button {
            preferences.set(isOn ? nil : value, for: exercise)
        } label: {
            Label(isOn ? "\(title) (on)" : title, systemImage: isOn ? "checkmark" : icon)
        }
    }
}

// MARK: - Muscle recovery card (dashboard)

enum RecoveryColor {
    static func color(for recovery: Double) -> Color {
        if recovery >= 0.8 { return AppTheme.success }
        if recovery >= 0.5 { return AppTheme.accentAmber }
        return AppTheme.error
    }
}

struct MuscleRecoveryCard: View {
    @EnvironmentObject var viewModel: AppViewModel
    @ObservedObject private var exerciseLog = ExerciseLogStore.shared
    @State private var statuses: [MuscleStatus] = []
    @State private var showDetail = false

    private let columns = [GridItem(.flexible(), spacing: 16), GridItem(.flexible())]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Muscle Recovery")
                        .font(.headline)
                        .foregroundColor(AppTheme.textPrimary)
                    Text("Fresh muscles are picked first")
                        .font(.caption)
                        .foregroundColor(AppTheme.textSecondary)
                }
                Spacer()
                Button("Details") { showDetail = true }
                    .font(.subheadline.weight(.medium))
                    .foregroundColor(AppTheme.accentAmber)
            }

            LazyVGrid(columns: columns, spacing: 10) {
                ForEach(statuses) { status in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(status.muscle.title)
                                .font(.caption)
                                .foregroundColor(AppTheme.textPrimary)
                            Spacer()
                            Text("\(status.percent)%")
                                .font(.caption.weight(.semibold))
                                .foregroundColor(AppTheme.textPrimary)
                        }
                        ProgressBar(progress: status.recovery, height: 6,
                                    foregroundColor: RecoveryColor.color(for: status.recovery))
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(status.muscle.title) \(status.percent) percent recovered")
                }
            }
        }
        .cardStyle()
        .padding(.horizontal)
        .onAppear(perform: refresh)
        .onChange(of: exerciseLog.entries.count) { refresh() }
        .onChange(of: viewModel.workoutHistory.count) { refresh() }
        .sheet(isPresented: $showDetail, onDismiss: refresh) {
            MuscleRecoverySheet()
        }
    }

    private func refresh() {
        statuses = viewModel.muscleStatuses()
    }
}

struct MuscleRecoverySheet: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var viewModel: AppViewModel
    @State private var statuses: [MuscleStatus] = []

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(statuses.sorted { $0.recovery < $1.recovery }) { status in
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text(status.muscle.title)
                                    .font(.body.weight(.medium))
                                Spacer()
                                Text("\(status.percent)%")
                                    .font(.body.weight(.semibold))
                                    .foregroundColor(RecoveryColor.color(for: status.recovery))
                            }
                            ProgressBar(progress: status.recovery, height: 6,
                                        foregroundColor: RecoveryColor.color(for: status.recovery))
                            HStack {
                                Text(lastTrainedText(status))
                                    .font(.caption)
                                    .foregroundColor(AppTheme.textSecondary)
                                Spacer()
                                if status.recovery < 1 {
                                    Button("Mark recovered") {
                                        MuscleRecovery.markRecovered(status.muscle)
                                        statuses = viewModel.muscleStatuses()
                                    }
                                    .font(.caption.weight(.medium))
                                    .buttonStyle(.borderless)
                                    .foregroundColor(AppTheme.accentAmber)
                                }
                            }
                        }
                        .padding(.vertical, 4)
                    }
                } footer: {
                    Text("Estimated from the sets you tick off, your gym sessions and runs in Apple Health. About nine hard sets fully tires a muscle group; large muscles then take about three days to recover and small ones two, stretched for your age. Exercises for a muscle under 50% are held back unless the session can't be filled without them. If a muscle feels ready sooner, mark it recovered.")
                }
            }
            .navigationTitle("Muscle recovery")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .onAppear { statuses = viewModel.muscleStatuses() }
        }
    }

    private func lastTrainedText(_ status: MuscleStatus) -> String {
        guard let date = status.lastTrained else { return "Not trained recently" }
        let days = Calendar.current.dateComponents(
            [.day], from: Calendar.current.startOfDay(for: date), to: Calendar.current.startOfDay(for: Date())).day ?? 0
        switch days {
        case 0: return "Trained today"
        case 1: return "Trained yesterday"
        default: return "Trained \(days) days ago"
        }
    }
}

// MARK: - Strength records

struct StrengthPoint: Identifiable {
    let date: Date
    let weight: Double
    let reps: Int

    var id: Date { date }
    /// Estimated one-rep max; nil for sets above 15 reps, where the estimate is unreliable.
    var estimate: Double? { OneRepMax.estimate(weight: weight, reps: reps) }
    /// What the chart plots: the estimate when there is one, otherwise the weight lifted.
    var chartValue: Double { estimate ?? weight }
    var setText: String { "\(Int(weight.rounded())) lb × \(reps)" }
}

struct StrengthRecord: Identifiable {
    let id: String
    let name: String
    /// The best set of each session, oldest first.
    let points: [StrengthPoint]

    var latest: StrengthPoint? { points.last }
    var best: StrengthPoint? { points.max { $0.chartValue < $1.chartValue } }
    /// True when the most recent session set a new best.
    var latestIsRecord: Bool {
        guard points.count > 1, let latest, let best else { return false }
        return latest.date == best.date
    }
    /// Change in the plotted value from the first session to the latest.
    var change: Double? {
        guard points.count > 1, let first = points.first, let latest else { return nil }
        return latest.chartValue - first.chartValue
    }
}

enum StrengthRecords {
    static func all(exerciseLog: [ExerciseLogEntry], grialouSessions: [GrialouSession]) -> [StrengthRecord] {
        var names: [String: String] = [:]
        var points: [String: [StrengthPoint]] = [:]

        func best(of sets: [(weight: Double, reps: Int)], on date: Date) -> StrengthPoint? {
            sets.filter { $0.weight > 0 && $0.reps > 0 }
                .map { StrengthPoint(date: date, weight: $0.weight, reps: $0.reps) }
                .max { $0.chartValue < $1.chartValue }
        }

        for entry in exerciseLog {
            guard let exercise = ExerciseCatalogIndex.exercise(id: entry.exerciseId),
                  let point = best(of: entry.sets.map { ($0.weight, $0.reps) }, on: entry.date) else { continue }
            names[entry.exerciseId] = exercise.name
            points[entry.exerciseId, default: []].append(point)
        }

        for session in grialouSessions {
            for exercise in session.exercises {
                let done = exercise.sets.filter(\.completed).map { ($0.weight, $0.reps) }
                guard let point = best(of: done, on: session.date) else { continue }
                let key = "grialou:" + exercise.exerciseId
                names[key] = exercise.exerciseName
                points[key, default: []].append(point)
            }
        }

        return points
            .map { StrengthRecord(id: $0.key, name: names[$0.key] ?? $0.key, points: $0.value.sorted { $0.date < $1.date }) }
            .sorted { ($0.latest?.date ?? .distantPast) > ($1.latest?.date ?? .distantPast) }
    }
}

struct StrengthCard: View {
    @ObservedObject private var exerciseLog = ExerciseLogStore.shared
    @State private var records: [StrengthRecord] = []
    @State private var showAll = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Strength")
                    .font(.headline)
                    .foregroundColor(AppTheme.textPrimary)
                Spacer()
                Button("Records & preferences") { showAll = true }
                    .font(.subheadline.weight(.medium))
                    .foregroundColor(AppTheme.accentAmber)
            }

            if records.isEmpty {
                Text("Tick off sets with a weight during a workout and your estimated one-rep max and personal records will appear here.")
                    .font(.subheadline)
                    .foregroundColor(AppTheme.textSecondary)
            } else {
                ForEach(records.prefix(4)) { record in
                    StrengthRecordRow(record: record)
                }
            }
        }
        .cardStyle()
        .padding(.horizontal)
        .onAppear(perform: refresh)
        .onChange(of: exerciseLog.entries.count) { refresh() }
        .sheet(isPresented: $showAll, onDismiss: refresh) {
            StrengthRecordsView(records: records)
        }
    }

    private func refresh() {
        records = StrengthRecords.all(exerciseLog: exerciseLog.entries, grialouSessions: GrialouLogStore().sessions)
    }
}

struct StrengthRecordRow: View {
    let record: StrengthRecord

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(record.name)
                        .font(.subheadline.weight(.medium))
                        .foregroundColor(AppTheme.textPrimary)
                    if record.latestIsRecord {
                        Text("New best")
                            .font(.caption2.weight(.semibold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(AppTheme.success)
                            .clipShape(Capsule())
                    }
                }
                if let latest = record.latest {
                    Text("Last: \(latest.setText) · \(latest.date.formatted(.dateTime.month().day()))")
                        .font(.caption)
                        .foregroundColor(AppTheme.textSecondary)
                }
            }

            Spacer()

            if let best = record.best {
                VStack(alignment: .trailing, spacing: 2) {
                    Text(best.estimate.map { "\(Int($0.rounded())) lb" } ?? "\(Int(best.weight.rounded())) lb")
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(AppTheme.textPrimary)
                    Text(best.estimate == nil ? "best weight" : "est. 1-rep max")
                        .font(.caption2)
                        .foregroundColor(AppTheme.textSecondary)
                }
            }
        }
        .contentShape(Rectangle())
    }
}

struct StrengthRecordsView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var preferences = ExercisePreferenceStore.shared
    let records: [StrengthRecord]

    private var preferenceRows: [(exercise: Exercise, preference: ExercisePreference)] {
        preferences.preferences
            .compactMap { id, preference in
                ExerciseCatalogIndex.exercise(id: id).map { (exercise: $0, preference: preference) }
            }
            .sorted { $0.exercise.name < $1.exercise.name }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    if records.isEmpty {
                        Text("No weighted sets logged yet.")
                            .foregroundColor(AppTheme.textSecondary)
                    } else {
                        ForEach(records) { record in
                            NavigationLink {
                                StrengthDetailView(record: record)
                            } label: {
                                StrengthRecordRow(record: record)
                            }
                        }
                    }
                } header: {
                    Text("Personal records")
                } footer: {
                    Text("Estimated one-rep max uses the Epley formula on your best set of each session. Sets above 15 reps show the weight instead.")
                }

                Section {
                    if preferenceRows.isEmpty {
                        Text("Use the ••• button next to an exercise to see it more often, less often, or never.")
                            .foregroundColor(AppTheme.textSecondary)
                    } else {
                        ForEach(preferenceRows, id: \.exercise.id) { row in
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(row.exercise.name)
                                    Text(label(for: row.preference))
                                        .font(.caption)
                                        .foregroundColor(AppTheme.textSecondary)
                                }
                                Spacer()
                                Button("Reset") { preferences.set(nil, for: row.exercise) }
                                    .buttonStyle(.borderless)
                                    .foregroundColor(AppTheme.accentAmber)
                            }
                        }
                    }
                } header: {
                    Text("Exercise preferences")
                }
            }
            .navigationTitle("Strength")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    private func label(for preference: ExercisePreference) -> String {
        switch preference {
        case .more: return "Shown more often"
        case .less: return "Shown less often"
        case .excluded: return "Never shown"
        }
    }
}

struct StrengthDetailView: View {
    let record: StrengthRecord

    var body: some View {
        List {
            Section {
                if record.points.count > 1 {
                    Chart(record.points) { point in
                        LineMark(x: .value("Date", point.date), y: .value("Pounds", point.chartValue))
                            .foregroundStyle(AppTheme.primaryNavy)
                        PointMark(x: .value("Date", point.date), y: .value("Pounds", point.chartValue))
                            .foregroundStyle(AppTheme.accentAmber)
                    }
                    .chartYScale(domain: .automatic(includesZero: false))
                    .frame(height: 180)
                    .padding(.vertical, 8)
                } else {
                    Text("One session so far. The trend line appears after the next one.")
                        .font(.subheadline)
                        .foregroundColor(AppTheme.textSecondary)
                }
            } header: {
                Text("Estimated one-rep max (lb)")
            }

            Section("Summary") {
                if let best = record.best {
                    summaryRow("Best", value(best), detail: "\(best.setText) · \(best.date.formatted(.dateTime.month().day().year()))")
                }
                if let change = record.change {
                    summaryRow("Since first session", "\(change >= 0 ? "+" : "−")\(Int(abs(change).rounded())) lb", detail: "\(record.points.count) sessions")
                }
            }

            Section("Sessions") {
                ForEach(record.points.reversed()) { point in
                    HStack {
                        Text(point.date.formatted(.dateTime.month().day().year()))
                        Spacer()
                        VStack(alignment: .trailing, spacing: 2) {
                            Text(point.setText)
                            Text(point.estimate.map { "est. max \(Int($0.rounded())) lb" } ?? "over 15 reps")
                                .font(.caption)
                                .foregroundColor(AppTheme.textSecondary)
                        }
                    }
                }
            }
        }
        .navigationTitle(record.name)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func value(_ point: StrengthPoint) -> String {
        "\(Int(point.chartValue.rounded())) lb"
    }

    private func summaryRow(_ title: String, _ value: String, detail: String) -> some View {
        HStack {
            Text(title)
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Text(value)
                    .fontWeight(.semibold)
                Text(detail)
                    .font(.caption)
                    .foregroundColor(AppTheme.textSecondary)
            }
        }
    }
}
