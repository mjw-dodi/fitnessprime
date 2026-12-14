//
//  GrialouRoutineViews.swift
//  FitnessPrime
//
//  All UI for the Grialou workout module. Self-contained.
//  Presents via GrialouHomeView() as a sheet from anywhere in the app.
//

import SwiftUI

// MARK: - Home: List of 8 Routines

struct GrialouHomeView: View {
    @StateObject private var store = GrialouLogStore()
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text("Classic hypertrophy split. Pick a body part, track your weight and reps, and push progressively heavier over time.")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                }
                
                Section("Routines") {
                    ForEach(GrialouProgram.allRoutines) { routine in
                        NavigationLink(destination: GrialouRoutineDetailView(routine: routine, store: store)) {
                            GrialouRoutineRow(routine: routine, store: store)
                        }
                    }
                }
                
                if !store.sessions.isEmpty {
                    Section("Recent Sessions") {
                        let recentSessions = Array(store.sessions.sorted { $0.date > $1.date }.prefix(5))
                        ForEach(recentSessions) { session in
                            NavigationLink(destination: GrialouSessionReviewView(session: session, store: store)) {
                                GrialouSessionRow(session: session)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Grialou Program")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Close") { dismiss() }
                }
            }
        }
    }
}

// MARK: - Routine Row

private struct GrialouRoutineRow: View {
    let routine: GrialouRoutine
    @ObservedObject var store: GrialouLogStore
    
    private var lastSessionText: String {
        guard let last = store.lastCompletedSession(forRoutine: routine.id) else {
            return "Not yet logged"
        }
        let days = Calendar.current.dateComponents([.day], from: last.date, to: Date()).day ?? 0
        if days == 0 { return "Done today" }
        if days == 1 { return "1 day ago" }
        return "\(days) days ago"
    }
    
    var body: some View {
        HStack(spacing: 12) {
            Text(routine.emoji).font(.title)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(routine.name).font(.headline)
                Text("\(routine.exerciseCount) exercises · ~\(routine.estimatedMinutes) min")
                    .font(.caption)
                    .foregroundColor(.secondary)
                Text(lastSessionText)
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Session Row

private struct GrialouSessionRow: View {
    let session: GrialouSession
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(session.routineName).font(.subheadline).fontWeight(.medium)
                Text(session.date.formatted(date: .abbreviated, time: .shortened))
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            Spacer()
            if session.completed {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundColor(.green)
            } else {
                Text("\(Int(session.progressPercentage * 100))%")
                    .font(.caption)
                    .foregroundColor(.orange)
            }
        }
    }
}

// MARK: - Routine Detail: start session or view history

struct GrialouRoutineDetailView: View {
    let routine: GrialouRoutine
    @ObservedObject var store: GrialouLogStore
    @State private var showingSession = false
    @State private var activeSession: GrialouSession?
    
    var body: some View {
        List {
            Section {
                HStack {
                    Text(routine.emoji).font(.system(size: 44))
                    VStack(alignment: .leading, spacing: 4) {
                        Text(routine.name).font(.title2).fontWeight(.bold)
                        Text("\(routine.exerciseCount) exercises · \(routine.totalSets) total sets")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                Text(routine.summary)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            
            Section("Exercises") {
                ForEach(routine.exercises) { exercise in
                    NavigationLink(destination: GrialouExerciseInfoView(exercise: exercise, store: store)) {
                        GrialouExerciseRow(exercise: exercise, store: store)
                    }
                }
            }
            
            Section {
                Button(action: startSession) {
                    HStack {
                        Image(systemName: "play.fill")
                        Text("Start Workout Session")
                            .fontWeight(.semibold)
                    }
                    .frame(maxWidth: .infinity)
                    .foregroundColor(.white)
                    .padding(.vertical, 6)
                }
                .listRowBackground(Color.blue)
            }
        }
        .navigationTitle(routine.name)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showingSession) {
            if let session = activeSession {
                GrialouActiveSessionView(session: session, store: store)
            }
        }
    }
    
    private func startSession() {
        activeSession = GrialouSession.new(from: routine)
        showingSession = true
    }
}

// MARK: - Exercise Row (in routine detail)

private struct GrialouExerciseRow: View {
    let exercise: GrialouExercise
    @ObservedObject var store: GrialouLogStore
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: exercise.iconName)
                .font(.title3)
                .foregroundColor(.blue)
                .frame(width: 32)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(exercise.name).font(.subheadline).fontWeight(.medium)
                Text("\(exercise.setsDescription) sets · \(exercise.weightProgression.rawValue)")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
            }
            
            Spacer()
            
            if let oneRM = store.best1RM(forExercise: exercise.id), oneRM > 0 {
                VStack(alignment: .trailing, spacing: 0) {
                    Text("1RM").font(.caption2).foregroundColor(.secondary)
                    Text("\(Int(oneRM)) lb").font(.caption).fontWeight(.semibold).foregroundColor(.orange)
                }
            }
        }
    }
}

// MARK: - Exercise Info View (with video link + 1RM history)

struct GrialouExerciseInfoView: View {
    let exercise: GrialouExercise
    @ObservedObject var store: GrialouLogStore
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                // Icon card
                HStack {
                    Spacer()
                    Image(systemName: exercise.iconName)
                        .font(.system(size: 80))
                        .foregroundColor(.blue)
                        .padding()
                    Spacer()
                }
                .background(Color.blue.opacity(0.1))
                .cornerRadius(16)
                
                // Video button
                if let url = URL(string: exercise.videoSearchURL) {
                    Link(destination: url) {
                        HStack {
                            Image(systemName: "play.rectangle.fill")
                                .font(.title2)
                            VStack(alignment: .leading) {
                                Text("Watch Form Videos").fontWeight(.semibold)
                                Text("Opens YouTube search").font(.caption).opacity(0.9)
                            }
                            Spacer()
                            Image(systemName: "arrow.up.right")
                        }
                        .foregroundColor(.white)
                        .padding()
                        .frame(maxWidth: .infinity)
                        .background(Color.red)
                        .cornerRadius(12)
                    }
                }
                
                // Protocol
                VStack(alignment: .leading, spacing: 8) {
                    Text("Protocol").font(.headline)
                    GrialouInfoRow(label: "Sets", value: exercise.setsDescription)
                    GrialouInfoRow(label: "Weight", value: exercise.weightProgression.rawValue)
                    GrialouInfoRow(label: "Equipment", value: exercise.equipment)
                    if let notes = exercise.notes {
                        GrialouInfoRow(label: "Notes", value: notes)
                    }
                }
                .padding()
                .background(Color(.secondarySystemBackground))
                .cornerRadius(12)
                
                // History & 1RM
                historySection
                
                // 1RM Trend chart (simple)
                trendSection
            }
            .padding()
        }
        .navigationTitle(exercise.name)
        .navigationBarTitleDisplayMode(.inline)
    }
    
    @ViewBuilder
    private var historySection: some View {
        let pb = store.personalBest(forExercise: exercise.id)
        let last = store.lastWeight(forExercise: exercise.id)
        let oneRM = store.best1RM(forExercise: exercise.id)
        let suggested = store.suggestedWeight(forExercise: exercise.id)
        
        if pb > 0 || last != nil || oneRM != nil {
            VStack(alignment: .leading, spacing: 8) {
                Text("Your Stats").font(.headline)
                if let oneRM = oneRM, oneRM > 0 {
                    GrialouInfoRow(label: "Est. 1RM", value: "\(Int(oneRM)) lb")
                }
                if pb > 0 {
                    GrialouInfoRow(label: "Heaviest Set", value: "\(Int(pb)) lb")
                }
                if let last = last {
                    GrialouInfoRow(label: "Last Weight", value: "\(Int(last)) lb")
                }
                if let suggested = suggested {
                    HStack(alignment: .top) {
                        Text("Try Next")
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .frame(width: 90, alignment: .leading)
                        Text("\(Int(suggested)) lb")
                            .font(.caption)
                            .fontWeight(.semibold)
                            .foregroundColor(.green)
                        Text("(progressive overload)")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                }
            }
            .padding()
            .background(Color.orange.opacity(0.1))
            .cornerRadius(12)
        }
    }
    
    @ViewBuilder
    private var trendSection: some View {
        let trend = store.oneRMTrend(forExercise: exercise.id)
        if trend.count >= 2 {
            VStack(alignment: .leading, spacing: 12) {
                Text("1RM Progress").font(.headline)
                GrialouMiniChart(dataPoints: trend.map { $0.estimate })
                    .frame(height: 80)
                HStack {
                    Text("\(trend.count) sessions").font(.caption2).foregroundColor(.secondary)
                    Spacer()
                    if let first = trend.first?.estimate, let last = trend.last?.estimate {
                        let change = last - first
                        let sign = change >= 0 ? "+" : ""
                        Text("\(sign)\(Int(change)) lb since start")
                            .font(.caption2)
                            .foregroundColor(change >= 0 ? .green : .red)
                    }
                }
            }
            .padding()
            .background(Color(.secondarySystemBackground))
            .cornerRadius(12)
        }
    }
}

// MARK: - Mini Chart (simple line chart without external deps)

private struct GrialouMiniChart: View {
    let dataPoints: [Double]
    
    var body: some View {
        GeometryReader { geo in
            let points = chartPoints(in: geo.size)
            ZStack {
                // Line
                Path { path in
                    guard let first = points.first else { return }
                    path.move(to: first)
                    for p in points.dropFirst() {
                        path.addLine(to: p)
                    }
                }
                .stroke(Color.blue, lineWidth: 2)
                
                // Dots at each point
                ForEach(0..<points.count, id: \.self) { i in
                    Circle()
                        .fill(Color.blue)
                        .frame(width: 6, height: 6)
                        .position(points[i])
                }
            }
        }
    }
    
    private func chartPoints(in size: CGSize) -> [CGPoint] {
        guard !dataPoints.isEmpty else { return [] }
        let minVal = dataPoints.min() ?? 0
        let maxVal = dataPoints.max() ?? 1
        let range = max(maxVal - minVal, 1)
        let stepX = dataPoints.count > 1 ? size.width / CGFloat(dataPoints.count - 1) : 0
        
        return dataPoints.enumerated().map { (i, v) in
            let x = CGFloat(i) * stepX
            let normalized = (v - minVal) / range
            let y = size.height - (CGFloat(normalized) * size.height)
            return CGPoint(x: x, y: y)
        }
    }
}

private struct GrialouInfoRow: View {
    let label: String
    let value: String
    
    var body: some View {
        HStack(alignment: .top) {
            Text(label)
                .font(.caption)
                .foregroundColor(.secondary)
                .frame(width: 90, alignment: .leading)
            Text(value)
                .font(.caption)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

// MARK: - Active Session View (logging)

struct GrialouActiveSessionView: View {
    @State var session: GrialouSession
    @ObservedObject var store: GrialouLogStore
    @Environment(\.dismiss) private var dismiss
    @State private var showingFinishAlert = false
    @State private var startTime = Date()
    
    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack {
                        VStack(alignment: .leading) {
                            Text(session.routineName).font(.headline)
                            Text("\(session.completedExerciseCount) of \(session.exercises.count) complete")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        Spacer()
                        Text("\(Int(session.progressPercentage * 100))%")
                            .font(.title2)
                            .fontWeight(.bold)
                            .foregroundColor(.blue)
                    }
                    SwiftUI.ProgressView(value: session.progressPercentage)
                }
                
                ForEach($session.exercises) { $exercise in
                    GrialouExerciseLoggingSection(
                        exercise: $exercise,
                        suggestedWeight: store.suggestedWeight(forExercise: exercise.exerciseId),
                        lastWeight: store.lastWeight(forExercise: exercise.exerciseId)
                    )
                }
            }
            .navigationTitle("Session")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Finish") {
                        showingFinishAlert = true
                    }
                    .fontWeight(.semibold)
                }
            }
            .alert("Finish Session?", isPresented: $showingFinishAlert) {
                Button("Not Yet", role: .cancel) { }
                Button("Finish & Save") { finishSession() }
            } message: {
                Text("\(session.completedExerciseCount) of \(session.exercises.count) exercises completed")
            }
        }
    }
    
    private func finishSession() {
        session.completed = true
        session.durationMinutes = Int(Date().timeIntervalSince(startTime) / 60)
        store.saveSession(session)
        dismiss()
    }
}

// MARK: - Exercise Logging Section (per-set weight/reps input)

private struct GrialouExerciseLoggingSection: View {
    @Binding var exercise: GrialouLoggedExercise
    let suggestedWeight: Double?
    let lastWeight: Double?
    
    var body: some View {
        Section {
            // Header
            HStack {
                Text(exercise.exerciseName).font(.subheadline).fontWeight(.semibold)
                Spacer()
                Text("\(exercise.completedSetsCount)/\(exercise.sets.count)")
                    .font(.caption)
                    .foregroundColor(exercise.isFullyCompleted ? .green : .secondary)
            }
            
            // Suggestion row
            if let suggested = suggestedWeight {
                HStack {
                    Image(systemName: "arrow.up.forward.circle.fill").foregroundColor(.green)
                    Text("Try \(Int(suggested)) lb")
                        .font(.caption)
                        .fontWeight(.medium)
                    if let last = lastWeight {
                        Text("(last: \(Int(last)) lb)")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                    Button("Apply") {
                        applyToAllSets(weight: suggested)
                    }
                    .font(.caption)
                    .buttonStyle(.bordered)
                    .controlSize(.mini)
                }
            } else if let last = lastWeight {
                HStack {
                    Text("Last: \(Int(last)) lb")
                        .font(.caption2)
                        .foregroundColor(.orange)
                    Spacer()
                    Button("Use") {
                        applyToAllSets(weight: last)
                    }
                    .font(.caption)
                    .buttonStyle(.bordered)
                    .controlSize(.mini)
                }
            }
            
            // Sets
            ForEach($exercise.sets) { $set in
                GrialouSetInputRow(set: $set)
            }
            
            // Add set button
            Button(action: addSet) {
                Label("Add Set", systemImage: "plus.circle")
                    .font(.caption)
            }
        }
    }
    
    private func applyToAllSets(weight: Double) {
        for i in exercise.sets.indices {
            if exercise.sets[i].weight == 0 {
                exercise.sets[i].weight = weight
            }
        }
    }
    
    private func addSet() {
        let nextSetNumber = (exercise.sets.map { $0.setNumber }.max() ?? 0) + 1
        let lastSetWeight = exercise.sets.last?.weight ?? 0
        exercise.sets.append(GrialouLoggedSet(
            setNumber: nextSetNumber,
            weight: lastSetWeight,
            reps: 0
        ))
    }
}

// MARK: - Single Set Input Row

private struct GrialouSetInputRow: View {
    @Binding var set: GrialouLoggedSet
    
    var body: some View {
        HStack(spacing: 10) {
            // Set number
            Text("Set \(set.setNumber)")
                .font(.caption)
                .foregroundColor(.secondary)
                .frame(width: 44, alignment: .leading)
            
            // Weight
            VStack(alignment: .leading, spacing: 1) {
                Text("Weight").font(.caption2).foregroundColor(.secondary)
                TextField("0", value: $set.weight, format: .number)
                    .keyboardType(.decimalPad)
                    .font(.body)
                    .padding(6)
                    .background(Color(.tertiarySystemBackground))
                    .cornerRadius(6)
            }
            
            // Reps
            VStack(alignment: .leading, spacing: 1) {
                Text("Reps").font(.caption2).foregroundColor(.secondary)
                TextField("0", value: $set.reps, format: .number)
                    .keyboardType(.numberPad)
                    .font(.body)
                    .padding(6)
                    .background(Color(.tertiarySystemBackground))
                    .cornerRadius(6)
            }
            
            // 1RM badge (if applicable)
            if let oneRM = set.estimated1RM, set.reps > 1 {
                VStack(spacing: 0) {
                    Text("1RM").font(.caption2).foregroundColor(.secondary)
                    Text("\(Int(oneRM))").font(.caption).fontWeight(.semibold).foregroundColor(.orange)
                }
            }
            
            // Complete checkbox
            Button(action: { set.completed.toggle() }) {
                Image(systemName: set.completed ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundColor(set.completed ? .green : .secondary)
            }
            .buttonStyle(.plain)
            .disabled(set.reps == 0)
        }
    }
}

// MARK: - Session Review (for viewing past sessions)

struct GrialouSessionReviewView: View {
    let session: GrialouSession
    @ObservedObject var store: GrialouLogStore
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        List {
            Section {
                HStack {
                    VStack(alignment: .leading) {
                        Text(session.routineName).font(.headline)
                        Text(session.date.formatted(date: .complete, time: .shortened))
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                    if session.completed {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.green)
                            .font(.title2)
                    }
                }
                
                if session.durationMinutes > 0 {
                    GrialouInfoRow(label: "Duration", value: "\(session.durationMinutes) min")
                }
                GrialouInfoRow(label: "Total Volume", value: "\(Int(session.totalSessionVolume)) lb")
            }
            
            ForEach(session.exercises) { exercise in
                Section(exercise.exerciseName) {
                    // Per-exercise 1RM summary
                    if let best1RM = exercise.best1RM {
                        HStack {
                            Text("Best 1RM this session")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Spacer()
                            Text("\(Int(best1RM)) lb")
                                .font(.caption)
                                .fontWeight(.semibold)
                                .foregroundColor(.orange)
                        }
                    }
                    
                    ForEach(exercise.sets) { set in
                        HStack {
                            Text("Set \(set.setNumber)")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Spacer()
                            Text(set.displayWeight).font(.subheadline)
                            Text("×").foregroundColor(.secondary)
                            Text("\(set.reps)").font(.subheadline)
                            if let oneRM = set.estimated1RM, set.reps > 1 {
                                Text("(1RM: \(Int(oneRM)))")
                                    .font(.caption2)
                                    .foregroundColor(.orange)
                            }
                            if set.completed {
                                Image(systemName: "checkmark").foregroundColor(.green)
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle("Session Details")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button(role: .destructive) {
                    store.deleteSession(id: session.id)
                    dismiss()
                } label: {
                    Image(systemName: "trash")
                }
            }
        }
    }
}

// MARK: - Preview

#Preview {
    GrialouHomeView()
}
