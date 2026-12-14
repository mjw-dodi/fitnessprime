import SwiftUI

// MARK: - Formatting

enum NutritionFormat {
    static func kcal(_ value: Double) -> String {
        Int(value.rounded()).formatted()
    }

    static func grams(_ value: Double) -> String {
        "\(Int(value.rounded()))"
    }

    static func servings(_ value: Double) -> String {
        String(format: "%g", value)
    }

    static func dayTitle(_ date: Date) -> String {
        let calendar = Calendar.current
        if calendar.isDateInToday(date) { return "Today" }
        if calendar.isDateInYesterday(date) { return "Yesterday" }
        return date.formatted(.dateTime.weekday(.wide).month().day())
    }
}

enum MacroColor {
    static let protein = Color(red: 0.80, green: 0.30, blue: 0.28)
    static let carbs = AppTheme.accentAmber
    static let fat = Color(red: 0.36, green: 0.45, blue: 0.62)
}

// MARK: - Nutrition tab

struct NutritionView: View {
    @EnvironmentObject var viewModel: AppViewModel
    @ObservedObject private var store = NutritionStore.shared
    @ObservedObject private var healthKit = HealthKitManager.shared

    @State private var date = Date()
    @State private var marathonPlan: MarathonPlan?
    @State private var addingTo: MealType?
    @State private var editing: FoodLogEntry?
    @State private var showTargets = false

    private var targets: DayTargets {
        viewModel.nutritionTargets(for: date, marathon: marathonPlan)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    NutritionDayHeader(date: $date)

                    NutritionTargetsCard(
                        targets: targets,
                        eaten: store.totals(on: date),
                        goal: store.settings.goal,
                        onAdjust: { showTargets = true }
                    )

                    ForEach(MealType.allCases) { meal in
                        MealLogCard(
                            meal: meal,
                            date: date,
                            onAdd: { addingTo = meal },
                            onEdit: { editing = $0 }
                        )
                    }

                    WaterLogCard(date: date)

                    NutritionWeekCard(marathonPlan: marathonPlan)

                    Spacer(minLength: 100)
                }
                .padding(.top)
            }
            .background(AppTheme.surfaceLight)
            .navigationBarHidden(true)
            .onAppear { marathonPlan = WeeklyPlanner.savedMarathonPlan() }
            .sheet(item: $addingTo) { meal in
                AddFoodSheet(meal: meal, date: date)
            }
            .sheet(item: $editing) { entry in
                EditFoodEntrySheet(entry: entry)
            }
            .sheet(isPresented: $showTargets) {
                NutritionTargetsSheet(
                    targets: targets,
                    weightLb: healthKit.latestWeight ?? viewModel.profile.weight,
                    weightIsFromHealth: healthKit.latestWeight != nil
                )
            }
        }
    }
}

// MARK: - Day header

struct NutritionDayHeader: View {
    @Binding var date: Date

    private var isToday: Bool { Calendar.current.isDateInToday(date) }

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("Nutrition")
                    .font(.title)
                    .fontWeight(.bold)
                    .foregroundColor(AppTheme.textPrimary)

                Text(NutritionFormat.dayTitle(date))
                    .font(.subheadline)
                    .foregroundColor(AppTheme.textSecondary)
            }

            Spacer()

            HStack(spacing: 8) {
                dayButton(icon: "chevron.left", label: "Previous day", enabled: true) { shift(-1) }
                dayButton(icon: "chevron.right", label: "Next day", enabled: !isToday) { shift(1) }
            }
        }
        .padding(.horizontal)
    }

    private func dayButton(icon: String, label: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.headline)
                .foregroundColor(enabled ? AppTheme.textPrimary : AppTheme.textSecondary.opacity(0.4))
                .frame(width: 40, height: 40)
                .background(Color.white)
                .clipShape(Circle())
                .shadow(color: AppTheme.cardShadow, radius: 2, x: 0, y: 1)
        }
        .disabled(!enabled)
        .accessibilityLabel(label)
    }

    private func shift(_ days: Int) {
        if let next = Calendar.current.date(byAdding: .day, value: days, to: date), next <= Date() || days < 0 {
            date = next
        }
    }
}

// MARK: - Targets card

struct NutritionTargetsCard: View {
    let targets: DayTargets
    let eaten: MacroTotals
    let goal: NutritionGoal
    let onAdjust: () -> Void

    private var remaining: Double { targets.calories - eaten.calories }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text(NutritionFormat.kcal(eaten.calories))
                            .font(.system(size: 34, weight: .bold, design: .rounded))
                            .foregroundColor(AppTheme.textPrimary)
                        Text("of \(NutritionFormat.kcal(targets.calories)) kcal")
                            .font(.subheadline)
                            .foregroundColor(AppTheme.textSecondary)
                    }
                    Text(remaining >= 0
                         ? "\(NutritionFormat.kcal(remaining)) left"
                         : "\(NutritionFormat.kcal(-remaining)) over")
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(remaining >= 0 ? AppTheme.success : AppTheme.warning)
                }

                Spacer()

                Button(action: onAdjust) {
                    Label("Targets", systemImage: "slider.horizontal.3")
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(AppTheme.accentAmber)
                }
            }

            ProgressBar(progress: targets.calories > 0 ? eaten.calories / targets.calories : 0,
                        height: 10,
                        foregroundColor: remaining >= 0 ? AppTheme.primaryNavy : AppTheme.warning)

            HStack(spacing: 14) {
                MacroProgress(title: "Protein", eaten: eaten.protein, target: targets.protein, color: MacroColor.protein)
                MacroProgress(title: "Carbs", eaten: eaten.carbs, target: targets.carbs, color: MacroColor.carbs)
                MacroProgress(title: "Fat", eaten: eaten.fat, target: targets.fat, color: MacroColor.fat)
            }

            Text(targets.isCustom ? "\(targets.dayLabel) · your own targets" : "\(targets.dayLabel) · goal: \(goal.rawValue.lowercased())")
                .font(.caption)
                .foregroundColor(AppTheme.textSecondary)
        }
        .cardStyle()
        .padding(.horizontal)
    }
}

struct MacroProgress: View {
    let title: String
    let eaten: Double
    let target: Double
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption)
                .foregroundColor(AppTheme.textSecondary)
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(NutritionFormat.grams(eaten))
                    .font(.headline)
                    .foregroundColor(AppTheme.textPrimary)
                Text("/ \(NutritionFormat.grams(target)) g")
                    .font(.caption)
                    .foregroundColor(AppTheme.textSecondary)
            }
            ProgressBar(progress: target > 0 ? eaten / target : 0, height: 6, foregroundColor: color)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(title): \(NutritionFormat.grams(eaten)) of \(NutritionFormat.grams(target)) grams")
    }
}

// MARK: - Meal card

struct MealLogCard: View {
    @ObservedObject private var store = NutritionStore.shared
    @EnvironmentObject var viewModel: AppViewModel
    let meal: MealType
    let date: Date
    let onAdd: () -> Void
    let onEdit: (FoodLogEntry) -> Void

    private var entries: [FoodLogEntry] { store.entries(on: date, meal: meal) }

    private var previousDay: Date? {
        Calendar.current.date(byAdding: .day, value: -1, to: date)
    }

    private var canCopyPreviousDay: Bool {
        guard let previousDay else { return false }
        return !store.entries(on: previousDay, meal: meal).isEmpty
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: meal.icon)
                    .foregroundColor(AppTheme.accentAmber)
                Text(meal.rawValue)
                    .font(.headline)
                    .foregroundColor(AppTheme.textPrimary)

                Spacer()

                if !entries.isEmpty {
                    Text("\(NutritionFormat.kcal(store.totals(on: date, meal: meal).calories)) kcal")
                        .font(.subheadline)
                        .foregroundColor(AppTheme.textSecondary)
                }

                Button(action: onAdd) {
                    Image(systemName: "plus.circle.fill")
                        .font(.title2)
                        .foregroundColor(AppTheme.accentAmber)
                }
                .accessibilityLabel("Add food to \(meal.rawValue)")
            }

            if entries.isEmpty {
                HStack {
                    Text("Nothing logged")
                        .font(.subheadline)
                        .foregroundColor(AppTheme.textSecondary)
                    Spacer()
                    if canCopyPreviousDay, let previousDay {
                        Button("Copy previous day") {
                            if store.copyMeal(meal, from: previousDay, to: date) > 0 {
                                viewModel.didLogFood()
                            }
                        }
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(AppTheme.accentAmber)
                    }
                }
            } else {
                ForEach(entries) { entry in
                    Button(action: { onEdit(entry) }) {
                        FoodEntryRow(entry: entry)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .cardStyle()
        .padding(.horizontal)
    }
}

struct FoodEntryRow: View {
    let entry: FoodLogEntry

    var body: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 2) {
                Text(entry.name)
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(AppTheme.textPrimary)
                    .multilineTextAlignment(.leading)
                Text(entry.servings == 1 ? entry.serving : "\(NutritionFormat.servings(entry.servings)) × \(entry.serving)")
                    .font(.caption)
                    .foregroundColor(AppTheme.textSecondary)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
                Text("\(NutritionFormat.kcal(entry.totals.calories)) kcal")
                    .font(.subheadline)
                    .foregroundColor(AppTheme.textPrimary)
                Text("\(NutritionFormat.grams(entry.totals.protein)) g protein")
                    .font(.caption)
                    .foregroundColor(AppTheme.textSecondary)
            }
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
    }
}

// MARK: - Water

struct WaterLogCard: View {
    @ObservedObject private var store = NutritionStore.shared
    let date: Date

    private var glasses: Int { store.water(on: date) }
    private var goal: Int { max(1, store.settings.waterGoal) }

    var body: some View {
        VStack(spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Water")
                        .font(.headline)
                        .foregroundColor(AppTheme.textPrimary)
                    Text("\(glasses) of \(goal) glasses")
                        .font(.subheadline)
                        .foregroundColor(AppTheme.textSecondary)
                }

                Spacer()

                HStack(spacing: 12) {
                    Button(action: { store.setWater(glasses - 1, on: date) }) {
                        Image(systemName: "minus")
                            .font(.headline)
                            .foregroundColor(AppTheme.textPrimary)
                            .frame(width: 40, height: 40)
                            .background(AppTheme.surfaceMedium)
                            .clipShape(Circle())
                    }
                    .disabled(glasses == 0)
                    .accessibilityLabel("Remove a glass")

                    Button(action: { store.setWater(glasses + 1, on: date) }) {
                        Image(systemName: "plus")
                            .font(.headline)
                            .foregroundColor(.white)
                            .frame(width: 40, height: 40)
                            .background(Color.blue)
                            .clipShape(Circle())
                    }
                    .accessibilityLabel("Add a glass")
                }
            }

            ProgressBar(progress: Double(glasses) / Double(goal), foregroundColor: .blue)
        }
        .cardStyle()
        .padding(.horizontal)
    }
}

// MARK: - Last 7 days

struct NutritionWeekCard: View {
    @EnvironmentObject var viewModel: AppViewModel
    @ObservedObject private var store = NutritionStore.shared
    let marathonPlan: MarathonPlan?

    private struct DaySummary: Identifiable {
        let date: Date
        let eaten: MacroTotals
        let targets: DayTargets
        var id: Date { date }
        var logged: Bool { eaten.calories > 0 }
        var calorieRatio: Double { targets.calories > 0 ? eaten.calories / targets.calories : 0 }
        var hitProtein: Bool { eaten.protein >= targets.protein * 0.9 }
    }

    private var days: [DaySummary] {
        let calendar = Calendar.current
        return (0..<7).reversed().compactMap { offset in
            guard let date = calendar.date(byAdding: .day, value: -offset, to: Date()) else { return nil }
            return DaySummary(date: date, eaten: store.totals(on: date),
                              targets: viewModel.nutritionTargets(for: date, marathon: marathonPlan))
        }
    }

    var body: some View {
        let days = days
        let logged = days.filter(\.logged)

        VStack(alignment: .leading, spacing: 14) {
            Text("Last 7 days")
                .font(.headline)
                .foregroundColor(AppTheme.textPrimary)

            HStack(alignment: .bottom, spacing: 10) {
                ForEach(days) { day in
                    VStack(spacing: 6) {
                        ZStack(alignment: .bottom) {
                            RoundedRectangle(cornerRadius: 4)
                                .fill(AppTheme.surfaceMedium)
                                .frame(height: 64)
                            RoundedRectangle(cornerRadius: 4)
                                .fill(barColor(day))
                                .frame(height: 64 * min(day.calorieRatio, 1.25) / 1.25)
                        }
                        Text(day.date.formatted(.dateTime.weekday(.narrow)))
                            .font(.caption2)
                            .foregroundColor(AppTheme.textSecondary)
                        Image(systemName: day.hitProtein ? "checkmark.circle.fill" : "circle")
                            .font(.caption2)
                            .foregroundColor(day.hitProtein ? MacroColor.protein : AppTheme.surfaceMedium)
                    }
                    .frame(maxWidth: .infinity)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(accessibilityText(day))
                }
            }

            if logged.isEmpty {
                Text("Log a few days to see how your eating compares with your targets.")
                    .font(.caption)
                    .foregroundColor(AppTheme.textSecondary)
            } else {
                let count = Double(logged.count)
                let averageCalories = logged.reduce(0) { $0 + $1.eaten.calories } / count
                let averageProtein = logged.reduce(0) { $0 + $1.eaten.protein } / count
                Text("Average on logged days: \(NutritionFormat.kcal(averageCalories)) kcal, \(NutritionFormat.grams(averageProtein)) g protein. Bars show calories against that day's target; a tick means the protein target was met.")
                    .font(.caption)
                    .foregroundColor(AppTheme.textSecondary)
            }
        }
        .cardStyle()
        .padding(.horizontal)
    }

    private func barColor(_ day: DaySummary) -> Color {
        guard day.logged else { return .clear }
        return day.calorieRatio > 1.1 ? AppTheme.warning : AppTheme.primaryNavy
    }

    private func accessibilityText(_ day: DaySummary) -> String {
        let name = day.date.formatted(.dateTime.weekday(.wide))
        guard day.logged else { return "\(name): nothing logged" }
        return "\(name): \(NutritionFormat.kcal(day.eaten.calories)) of \(NutritionFormat.kcal(day.targets.calories)) calories, protein target \(day.hitProtein ? "met" : "not met")"
    }
}

// MARK: - Edit a logged food

struct EditFoodEntrySheet: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var store = NutritionStore.shared
    @State var entry: FoodLogEntry

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(entry.name)
                            .font(.headline)
                        Text("Per serving: \(entry.serving)")
                            .font(.subheadline)
                            .foregroundColor(AppTheme.textSecondary)
                    }
                }

                Section("Amount") {
                    ServingsStepper(servings: $entry.servings)
                    Picker("Meal", selection: $entry.meal) {
                        ForEach(MealType.allCases) { Text($0.rawValue).tag($0) }
                    }
                }

                Section("Totals") {
                    MacroSummaryRows(totals: entry.totals)
                }

                Section {
                    Button("Delete from log", role: .destructive) {
                        store.delete(entry)
                        dismiss()
                    }
                }
            }
            .navigationTitle("Edit food")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        store.update(entry)
                        dismiss()
                    }
                }
            }
        }
    }
}

struct ServingsStepper: View {
    @Binding var servings: Double

    var body: some View {
        Stepper(value: $servings, in: 0.25...20, step: 0.25) {
            HStack {
                Text("Servings")
                Spacer()
                Text(NutritionFormat.servings(servings))
                    .fontWeight(.semibold)
                    .foregroundColor(AppTheme.textPrimary)
            }
        }
    }
}

struct MacroSummaryRows: View {
    let totals: MacroTotals

    var body: some View {
        row("Calories", "\(NutritionFormat.kcal(totals.calories)) kcal")
        row("Protein", "\(NutritionFormat.grams(totals.protein)) g")
        row("Carbs", "\(NutritionFormat.grams(totals.carbs)) g")
        row("Fat", "\(NutritionFormat.grams(totals.fat)) g")
    }

    private func row(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title)
            Spacer()
            Text(value)
                .foregroundColor(AppTheme.textSecondary)
        }
    }
}

// MARK: - Targets sheet

struct NutritionTargetsSheet: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var store = NutritionStore.shared
    let targets: DayTargets
    let weightLb: Double
    let weightIsFromHealth: Bool

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Goal", selection: $store.settings.goal) {
                        ForEach(NutritionGoal.allCases) { Text($0.rawValue).tag($0) }
                    }
                    .pickerStyle(.segmented)
                } header: {
                    Text("Goal")
                } footer: {
                    Text("Lose fat eats about 400 kcal under what you burn, except on long-run days. Build muscle eats about 250 kcal over.")
                }

                Section {
                    Picker("Outside training", selection: $store.settings.activity) {
                        ForEach(DailyActivity.allCases) { Text($0.rawValue).tag($0) }
                    }
                } header: {
                    Text("Everyday activity")
                } footer: {
                    Text("Your day apart from planned runs and strength sessions. Those are added automatically from your week plan.")
                }

                Section {
                    row("Body weight", "\(Int(weightLb.rounded())) lb · \(weightIsFromHealth ? "Apple Health" : "your profile")")
                    row("Resting and everyday", "\(NutritionFormat.kcal(targets.baseCalories)) kcal")
                    row(targets.trainingCalories > 0 ? "Planned training (\(targets.dayLabel.lowercased()))" : "Planned training (none today)", "+\(NutritionFormat.kcal(targets.trainingCalories)) kcal")
                    if !targets.isCustom {
                        row("Goal", "\(targets.goalCalories >= 0 ? "+" : "−")\(NutritionFormat.kcal(abs(targets.goalCalories))) kcal")
                    }
                    row("Target", "\(NutritionFormat.kcal(targets.calories)) kcal")
                    row("Protein · carbs · fat", "\(NutritionFormat.grams(targets.protein)) · \(NutritionFormat.grams(targets.carbs)) · \(NutritionFormat.grams(targets.fat)) g")
                } header: {
                    Text("How this day's target is built")
                } footer: {
                    Text("An estimate for men from the Mifflin-St Jeor equation, not medical advice. If your weight trend disagrees after two or three weeks, adjust the goal or set your own numbers.")
                }

                Section {
                    Toggle("Use my own numbers", isOn: $store.settings.useCustomTargets)
                    if store.settings.useCustomTargets {
                        numberRow("Calories", value: $store.settings.customCalories, unit: "kcal")
                        numberRow("Protein", value: $store.settings.customProtein, unit: "g")
                        numberRow("Carbs", value: $store.settings.customCarbs, unit: "g")
                        numberRow("Fat", value: $store.settings.customFat, unit: "g")
                    }
                } header: {
                    Text("Own targets")
                } footer: {
                    Text("Use these if a dietitian or your own tracking has given you numbers. They apply to every day.")
                }

                Section("Water") {
                    Stepper("Daily goal: \(store.settings.waterGoal) glasses", value: $store.settings.waterGoal, in: 4...16)
                }
            }
            .navigationTitle("Targets")
            .navigationBarTitleDisplayMode(.inline)
            .scrollDismissesKeyboard(.interactively)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    private func row(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title)
            Spacer()
            Text(value)
                .foregroundColor(AppTheme.textSecondary)
        }
    }

    private func numberRow(_ title: String, value: Binding<Double>, unit: String) -> some View {
        HStack {
            Text(title)
            Spacer()
            TextField(title, text: Binding(
                get: { String(Int(value.wrappedValue.rounded())) },
                set: { value.wrappedValue = Double($0.filter(\.isNumber)) ?? 0 }
            ))
                .keyboardType(.numberPad)
                .multilineTextAlignment(.trailing)
                .frame(width: 90)
            Text(unit)
                .foregroundColor(AppTheme.textSecondary)
        }
    }
}

#Preview {
    NutritionView()
        .environmentObject(AppViewModel())
}
