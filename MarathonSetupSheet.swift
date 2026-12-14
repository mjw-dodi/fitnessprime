import SwiftUI

struct MarathonSetupSheet: View {
    @ObservedObject var viewModel: MarathonViewModel
    @Environment(\.dismiss) var dismiss

    /// 24 weeks out: the full length of the plan.
    private static var defaultRaceDate: Date {
        Calendar.current.date(byAdding: .day, value: 168, to: Date()) ?? Date()
    }

    @State private var raceName: String = "My Marathon"
    @State private var raceDate: Date = MarathonSetupSheet.defaultRaceDate
    @State private var targetHours: Int = 5
    @State private var targetMinutes: Int = 0
    @State private var lastMarathonHours: Int = 5
    @State private var lastMarathonMinutes: Int = 30
    @State private var startingWeeklyMiles: Double = 10
    @State private var startingLongestMiles: Double = 5
    @State private var runSeconds: Int = 60
    @State private var walkSeconds: Int = 30
    @State private var longRunDay: Weekday = .saturday

    var body: some View {
        NavigationStack {
            Form {
                Section("Race") {
                    TextField("Race Name", text: $raceName)
                    DatePicker("Date", selection: $raceDate, in: Date()..., displayedComponents: .date)
                }

                Section("Target Finish Time") {
                    HStack {
                        Picker("Hours", selection: $targetHours) {
                            ForEach(3..<8) { Text("\($0)h").tag($0) }
                        }.pickerStyle(.wheel).frame(maxWidth: 100)
                        Picker("Minutes", selection: $targetMinutes) {
                            ForEach(0..<60) { Text(String(format: "%02dm", $0)).tag($0) }
                        }.pickerStyle(.wheel).frame(maxWidth: 100)
                    }
                }

                Section("Last Marathon (for calibration)") {
                    HStack {
                        Picker("Hours", selection: $lastMarathonHours) {
                            ForEach(3..<10) { Text("\($0)h").tag($0) }
                        }.pickerStyle(.wheel).frame(maxWidth: 100)
                        Picker("Minutes", selection: $lastMarathonMinutes) {
                            ForEach(0..<60) { Text(String(format: "%02dm", $0)).tag($0) }
                        }.pickerStyle(.wheel).frame(maxWidth: 100)
                    }
                }

                Section("Current Fitness") {
                    HStack {
                        Text("Weekly Miles")
                        Spacer()
                        TextField("11", value: $startingWeeklyMiles, format: .number)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .frame(maxWidth: 80)
                    }
                    HStack {
                        Text("Longest Run (miles)")
                        Spacer()
                        TextField("6", value: $startingLongestMiles, format: .number)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .frame(maxWidth: 80)
                    }
                }

                Section("Current Galloway Intervals") {
                    Stepper("Run: \(runSeconds)s", value: $runSeconds, in: 30...300, step: 15)
                    Stepper("Walk: \(walkSeconds)s", value: $walkSeconds, in: 15...120, step: 15)
                }

                Section("Schedule") {
                    Picker("Long Run Day", selection: $longRunDay) {
                        ForEach(Weekday.allCases) { day in
                            Text(day.rawValue.capitalized).tag(day)
                        }
                    }
                }

                Section {
                    Button("Generate Plan") {
                        let race = MarathonRace(
                            name: raceName,
                            date: raceDate,
                            targetFinishTime: TimeInterval(targetHours * 3600 + targetMinutes * 60),
                            lastMarathonTime: TimeInterval(lastMarathonHours * 3600 + lastMarathonMinutes * 60),
                            lastMarathonDate: nil
                        )
                        let startingState = PlanStartingState(
                            startingWeeklyMiles: startingWeeklyMiles,
                            startingLongestMiles: startingLongestMiles,
                            startingIntervals: RunIntervalScheme(runSeconds: runSeconds, walkSeconds: walkSeconds),
                            longRunDay: longRunDay
                        )
                        viewModel.generatePlan(race: race, startingState: startingState)
                        dismiss()
                    }
                    .frame(maxWidth: .infinity)
                    .fontWeight(.semibold)
                }
            }
            .navigationTitle("Marathon Setup")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            .onAppear {
                // Pre-fill from existing plan if present
                if let plan = viewModel.plan {
                    // A finished race keeps the runner's numbers but not its name or date.
                    if !viewModel.isRaceOver {
                        raceName = plan.race.name
                        raceDate = plan.race.date
                    }
                    targetHours = Int(plan.race.targetFinishTime) / 3600
                    targetMinutes = (Int(plan.race.targetFinishTime) % 3600) / 60
                    if let last = plan.race.lastMarathonTime {
                        lastMarathonHours = Int(last) / 3600
                        lastMarathonMinutes = (Int(last) % 3600) / 60
                    }
                    startingWeeklyMiles = plan.startingState.startingWeeklyMiles
                    startingLongestMiles = plan.startingState.startingLongestMiles
                    runSeconds = plan.startingState.startingIntervals.runSeconds
                    walkSeconds = plan.startingState.startingIntervals.walkSeconds
                    longRunDay = plan.startingState.longRunDay
                }
            }
        }
    }
}
