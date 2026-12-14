import SwiftUI

// MARK: - Add food

struct AddFoodSheet: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var viewModel: AppViewModel
    @ObservedObject private var store = NutritionStore.shared
    let meal: MealType
    let date: Date

    private enum Source: String, CaseIterable, Identifiable {
        case recent = "Recent"
        case all = "All foods"
        case mine = "My foods"
        var id: String { rawValue }
    }

    @State private var source: Source = .all
    @State private var searchText = ""
    @State private var selected: FoodItem?
    @State private var showNewFood = false
    @State private var addedCount = 0

    private var isSearching: Bool {
        !searchText.trimmingCharacters(in: .whitespaces).isEmpty
    }

    /// A search looks through everything, whichever tab is showing.
    private var searchResults: [FoodItem] {
        FoodCatalog.search(searchText, in: store.customFoods + FoodCatalog.all)
    }

    var body: some View {
        NavigationStack {
            List {
                if isSearching {
                    if searchResults.isEmpty {
                        emptyState("No foods match “\(searchText)”.", action: "Add it as a new food")
                    } else {
                        ForEach(searchResults) { foodButton($0) }
                    }
                } else {
                    Section {
                        Picker("Show", selection: $source) {
                            ForEach(Source.allCases) { Text($0.rawValue).tag($0) }
                        }
                        .pickerStyle(.segmented)
                        .listRowBackground(Color.clear)
                        .listRowInsets(EdgeInsets())
                    }

                    switch source {
                    case .recent:
                        if store.recentFoods.isEmpty {
                            emptyState("Foods you log will show up here for quick re-use.", action: nil)
                        } else {
                            ForEach(store.recentFoods) { foodButton($0) }
                        }
                    case .all:
                        ForEach(FoodGroup.allCases.filter { $0 != .custom }) { group in
                            Section("\(group.emoji) \(group.rawValue)") {
                                ForEach(FoodCatalog.foods(in: group)) { foodButton($0) }
                            }
                        }
                    case .mine:
                        if store.customFoods.isEmpty {
                            emptyState("Foods you create are saved here.", action: "Create a food")
                        } else {
                            ForEach(store.customFoods) { foodButton($0) }
                                .onDelete { offsets in
                                    offsets.map { store.customFoods[$0] }.forEach(store.deleteCustomFood)
                                }
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
            .searchable(text: $searchText, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search foods")
            .navigationTitle("Add to \(meal.rawValue)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(addedCount > 0 ? "Done" : "Close") { dismiss() }
                }
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        showNewFood = true
                    } label: {
                        Label("New food", systemImage: "plus")
                    }
                }
            }
            .safeAreaInset(edge: .bottom) {
                if addedCount > 0 {
                    HStack {
                        Label("\(addedCount) added to \(meal.rawValue)", systemImage: "checkmark.circle.fill")
                            .font(.subheadline.weight(.medium))
                            .foregroundColor(.white)
                        Spacer()
                        Button("Done") { dismiss() }
                            .font(.subheadline.weight(.semibold))
                            .foregroundColor(AppTheme.primaryNavy)
                            .padding(.horizontal, 18)
                            .padding(.vertical, 8)
                            .background(AppTheme.accentGold)
                            .clipShape(Capsule())
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .background(AppTheme.primaryNavy)
                    .clipShape(RoundedRectangle(cornerRadius: AppTheme.cornerRadiusLarge))
                    .padding(.horizontal)
                    .padding(.bottom, 8)
                }
            }
            .sheet(item: $selected) { food in
                FoodServingSheet(food: food, meal: meal) { servings in
                    store.log(food, servings: servings, meal: meal, on: date)
                    viewModel.didLogFood()
                    addedCount += 1
                    searchText = ""
                }
                .presentationDetents([.medium, .large])
            }
            .sheet(isPresented: $showNewFood) {
                NewFoodSheet(meal: meal, suggestedName: isSearching ? searchText : "") { food, saveToMyFoods in
                    if saveToMyFoods { store.saveCustomFood(food) }
                    store.log(food, servings: 1, meal: meal, on: date)
                    viewModel.didLogFood()
                    addedCount += 1
                    searchText = ""
                }
            }
            .onAppear {
                if !store.recentFoods.isEmpty { source = .recent }
            }
        }
    }

    private func foodButton(_ food: FoodItem) -> some View {
        Button(action: { selected = food }) {
            FoodItemRow(food: food)
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private func emptyState(_ message: String, action: String?) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(message)
                .font(.subheadline)
                .foregroundColor(AppTheme.textSecondary)
            if let action {
                Button(action) { showNewFood = true }
                    .font(.subheadline.weight(.medium))
                    .foregroundColor(AppTheme.accentAmber)
            }
        }
        .padding(.vertical, 6)
    }
}

struct FoodItemRow: View {
    let food: FoodItem

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(food.name)
                    .font(.body)
                    .foregroundColor(AppTheme.textPrimary)
                Text(food.serving)
                    .font(.caption)
                    .foregroundColor(AppTheme.textSecondary)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
                Text("\(NutritionFormat.kcal(food.calories)) kcal")
                    .font(.subheadline)
                    .foregroundColor(AppTheme.textPrimary)
                Text("P \(NutritionFormat.grams(food.protein)) · C \(NutritionFormat.grams(food.carbs)) · F \(NutritionFormat.grams(food.fat))")
                    .font(.caption)
                    .foregroundColor(AppTheme.textSecondary)
            }
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(food.name), \(food.serving), \(NutritionFormat.kcal(food.calories)) calories, \(NutritionFormat.grams(food.protein)) grams protein")
    }
}

// MARK: - Choose the amount

struct FoodServingSheet: View {
    @Environment(\.dismiss) private var dismiss
    let food: FoodItem
    let meal: MealType
    let onAdd: (Double) -> Void

    @State private var servings = 1.0

    private var totals: MacroTotals {
        MacroTotals(calories: food.calories * servings, protein: food.protein * servings,
                    carbs: food.carbs * servings, fat: food.fat * servings)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(food.name)
                            .font(.headline)
                        Text("One serving: \(food.serving)")
                            .font(.subheadline)
                            .foregroundColor(AppTheme.textSecondary)
                    }
                }

                Section("Amount") {
                    ServingsStepper(servings: $servings)
                    HStack(spacing: 8) {
                        ForEach([0.5, 1, 1.5, 2], id: \.self) { amount in
                            Button(NutritionFormat.servings(amount)) { servings = amount }
                                .buttonStyle(.bordered)
                                .tint(servings == amount ? AppTheme.accentAmber : AppTheme.textSecondary)
                        }
                    }
                }

                Section("Totals") {
                    MacroSummaryRows(totals: totals)
                }
            }
            .navigationTitle("")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add to \(meal.rawValue)") {
                        onAdd(servings)
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
        }
    }
}

// MARK: - New food

struct NewFoodSheet: View {
    @Environment(\.dismiss) private var dismiss
    let meal: MealType
    let suggestedName: String
    let onSave: (FoodItem, Bool) -> Void

    @State private var name = ""
    @State private var serving = "1 serving"
    // Kept as text so the Add button reacts to every keystroke.
    @State private var calories = ""
    @State private var protein = ""
    @State private var carbs = ""
    @State private var fat = ""
    @State private var saveToMyFoods = true

    private var trimmedName: String { name.trimmingCharacters(in: .whitespaces) }
    private var canSave: Bool { !trimmedName.isEmpty && number(calories) != nil }

    /// Accepts "12", "12.5" or "12,5"; nil when empty or not a number.
    private func number(_ text: String) -> Double? {
        let cleaned = text.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: ".")
        guard let value = Double(cleaned), value >= 0 else { return nil }
        return value
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Name", text: $name)
                    TextField("Serving, e.g. 1 bar", text: $serving)
                } header: {
                    Text("Food")
                }

                Section {
                    numberRow("Calories", value: $calories, unit: "kcal")
                    numberRow("Protein", value: $protein, unit: "g")
                    numberRow("Carbs", value: $carbs, unit: "g")
                    numberRow("Fat", value: $fat, unit: "g")
                } header: {
                    Text("Per serving")
                } footer: {
                    Text("Copy these from the label. Only calories are required.")
                }

                Section {
                    Toggle("Save to My foods", isOn: $saveToMyFoods)
                } footer: {
                    Text("Turn this off for a one-time entry, such as a restaurant meal.")
                }
            }
            .navigationTitle("New food")
            .navigationBarTitleDisplayMode(.inline)
            .scrollDismissesKeyboard(.interactively)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add to \(meal.rawValue)") {
                        let food = FoodItem(
                            id: "custom:" + UUID().uuidString,
                            name: trimmedName,
                            serving: serving.trimmingCharacters(in: .whitespaces).isEmpty ? "1 serving" : serving,
                            calories: number(calories) ?? 0,
                            protein: number(protein) ?? 0,
                            carbs: number(carbs) ?? 0,
                            fat: number(fat) ?? 0,
                            group: .custom
                        )
                        onSave(food, saveToMyFoods)
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .disabled(!canSave)
                }
            }
            .onAppear {
                if name.isEmpty { name = suggestedName }
            }
        }
    }

    private func numberRow(_ title: String, value: Binding<String>, unit: String) -> some View {
        HStack {
            Text(title)
            Spacer()
            TextField("0", text: value)
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
                .frame(width: 90)
            Text(unit)
                .foregroundColor(AppTheme.textSecondary)
        }
    }
}
