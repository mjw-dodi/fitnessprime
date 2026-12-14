import SwiftUI

struct OnboardingView: View {
    @EnvironmentObject var viewModel: AppViewModel
    
    var body: some View {
        ZStack {
            // Background
            AppTheme.primaryGradient
                .ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Progress Indicator
                if viewModel.onboardingStep != .welcome {
                    OnboardingProgressBar(currentStep: viewModel.onboardingStep.rawValue)
                        .padding(.horizontal, 24)
                        .padding(.top, 16)
                }
                
                // Content
                ScrollView {
                    VStack(spacing: 24) {
                        switch viewModel.onboardingStep {
                        case .welcome:
                            WelcomeStepView()
                        case .profile:
                            ProfileStepView()
                        case .goals:
                            GoalsStepView()
                        case .equipment:
                            EquipmentStepView()
                        case .schedule:
                            ScheduleStepView()
                        case .health:
                            HealthSetupStepView()
                        case .complete:
                            CompleteStepView()
                        }
                    }
                    .padding(.horizontal, 24)
                    .padding(.vertical, 32)
                }
                
                // Navigation Buttons
                if viewModel.onboardingStep != .welcome && viewModel.onboardingStep != .complete {
                    OnboardingNavButtons()
                        .padding(.horizontal, 24)
                        .padding(.bottom, 32)
                }
            }
        }
    }
}

// MARK: - Progress Bar
struct OnboardingProgressBar: View {
    let currentStep: Int
    let totalSteps = 5
    
    var body: some View {
        HStack(spacing: 8) {
            ForEach(1..<totalSteps, id: \.self) { step in
                Capsule()
                    .fill(step <= currentStep ? AppTheme.accentAmber : Color.white.opacity(0.3))
                    .frame(height: 4)
            }
        }
    }
}

// MARK: - Navigation Buttons
struct OnboardingNavButtons: View {
    @EnvironmentObject var viewModel: AppViewModel
    
    var canContinue: Bool {
        switch viewModel.onboardingStep {
        case .profile:
            return !viewModel.profile.name.isEmpty
        case .goals:
            return !viewModel.profile.goals.isEmpty
        case .equipment:
            return true // Equipment is optional
        case .schedule:
            return !viewModel.profile.workoutDays.isEmpty
        default:
            return true
        }
    }
    
    var body: some View {
        HStack(spacing: 16) {
            if viewModel.onboardingStep.rawValue > 1 {
                Button(action: {
                    viewModel.previousOnboardingStep()
                }) {
                    HStack {
                        Image(systemName: "chevron.left")
                        Text("Back")
                    }
                    .font(.headline)
                    .foregroundColor(.white.opacity(0.8))
                    .padding(.vertical, 16)
                    .padding(.horizontal, 24)
                }
            }
            
            Spacer()
            
            Button(action: {
                viewModel.nextOnboardingStep()
            }) {
                HStack {
                    Text("Continue")
                    Image(systemName: "chevron.right")
                }
                .font(.headline)
                .fontWeight(.semibold)
                .foregroundColor(AppTheme.primaryNavy)
                .padding(.vertical, 16)
                .padding(.horizontal, 32)
                .background(canContinue ? AppTheme.accentAmber : Color.gray)
                .cornerRadius(AppTheme.cornerRadiusMedium)
            }
            .disabled(!canContinue)
        }
    }
}

// MARK: - Welcome Step
struct WelcomeStepView: View {
    @EnvironmentObject var viewModel: AppViewModel
    
    var body: some View {
        VStack(spacing: 32) {
            Spacer()
            
            // Logo
            ZStack {
                Circle()
                    .fill(AppTheme.accentAmber.opacity(0.2))
                    .frame(width: 120, height: 120)
                
                Image(systemName: "shield.fill")
                    .font(.system(size: 56))
                    .foregroundColor(AppTheme.accentAmber)
            }
            
            VStack(spacing: 12) {
                Text("FITNESS PRIME")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
                
                Text("Strength for the journey ahead")
                    .font(.title3)
                    .foregroundColor(.white.opacity(0.8))
            }
            
            Text("A premium fitness experience designed specifically for men 50 and over. Build strength, improve mobility, and achieve your health goals.")
                .font(.body)
                .foregroundColor(.white.opacity(0.7))
                .multilineTextAlignment(.center)
                .padding(.horizontal)
            
            Spacer()
            
            Button(action: {
                viewModel.nextOnboardingStep()
            }) {
                Text("Get Started")
                    .font(.headline)
                    .fontWeight(.semibold)
                    .foregroundColor(AppTheme.primaryNavy)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 18)
                    .background(AppTheme.accentAmber)
                    .cornerRadius(AppTheme.cornerRadiusMedium)
            }
            
            Spacer()
                .frame(height: 40)
        }
    }
}

// MARK: - Profile Step
struct ProfileStepView: View {
    @EnvironmentObject var viewModel: AppViewModel
    @FocusState private var isNameFocused: Bool
    
    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            VStack(alignment: .leading, spacing: 8) {
                Text("Let's get to know you")
                    .font(.title)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
                
                Text("This helps us personalize your fitness experience")
                    .font(.subheadline)
                    .foregroundColor(.white.opacity(0.7))
            }
            
            // Name Field
            VStack(alignment: .leading, spacing: 8) {
                Text("Your Name")
                    .font(.headline)
                    .foregroundColor(.white)
                
                TextField("Enter your name", text: $viewModel.profile.name)
                    .font(.body)
                    .padding()
                    .background(Color.white)
                    .cornerRadius(AppTheme.cornerRadiusMedium)
                    .focused($isNameFocused)
            }
            
            // Age Slider
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Age")
                        .font(.headline)
                        .foregroundColor(.white)
                    Spacer()
                    Text("\(viewModel.profile.age) years")
                        .font(.headline)
                        .foregroundColor(AppTheme.accentAmber)
                }
                
                Slider(value: Binding(
                    get: { Double(viewModel.profile.age) },
                    set: { viewModel.profile.age = Int($0) }
                ), in: 50...90, step: 1)
                .tint(AppTheme.accentAmber)
            }
            
            // Weight
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Weight")
                        .font(.headline)
                        .foregroundColor(.white)
                    Spacer()
                    Text("\(Int(viewModel.profile.weight)) lbs")
                        .font(.headline)
                        .foregroundColor(AppTheme.accentAmber)
                }
                
                Slider(value: $viewModel.profile.weight, in: 100...350, step: 5)
                    .tint(AppTheme.accentAmber)
            }
            
            // Height
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Height")
                        .font(.headline)
                        .foregroundColor(.white)
                    Spacer()
                    Text(heightString)
                        .font(.headline)
                        .foregroundColor(AppTheme.accentAmber)
                }
                
                Slider(value: $viewModel.profile.height, in: 54...84, step: 1)
                    .tint(AppTheme.accentAmber)
            }
            
            // Fitness Level
            VStack(alignment: .leading, spacing: 12) {
                Text("Fitness Level")
                    .font(.headline)
                    .foregroundColor(.white)
                
                ForEach(FitnessLevel.allCases, id: \.self) { level in
                    Button(action: {
                        viewModel.profile.fitnessLevel = level
                    }) {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(level.rawValue)
                                    .font(.headline)
                                Text(level.description)
                                    .font(.caption)
                                    .foregroundColor(.gray)
                            }
                            Spacer()
                            if viewModel.profile.fitnessLevel == level {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundColor(AppTheme.accentAmber)
                            }
                        }
                        .padding()
                        .background(viewModel.profile.fitnessLevel == level ? AppTheme.accentAmber.opacity(0.2) : Color.white)
                        .cornerRadius(AppTheme.cornerRadiusMedium)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
    
    var heightString: String {
        let feet = Int(viewModel.profile.height) / 12
        let inches = Int(viewModel.profile.height) % 12
        return "\(feet)'\(inches)\""
    }
}

// MARK: - Goals Step
struct GoalsStepView: View {
    @EnvironmentObject var viewModel: AppViewModel
    
    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            VStack(alignment: .leading, spacing: 8) {
                Text("What are your goals?")
                    .font(.title)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
                
                Text("Select all that apply to you")
                    .font(.subheadline)
                    .foregroundColor(.white.opacity(0.7))
            }
            
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
                ForEach(FitnessGoal.allCases) { goal in
                    GoalCard(
                        goal: goal,
                        isSelected: viewModel.profile.goals.contains(goal),
                        action: {
                            toggleGoal(goal)
                        }
                    )
                }
            }
        }
    }
    
    private func toggleGoal(_ goal: FitnessGoal) {
        if viewModel.profile.goals.contains(goal) {
            viewModel.profile.goals.remove(goal)
        } else {
            viewModel.profile.goals.insert(goal)
        }
    }
}

struct GoalCard: View {
    let goal: FitnessGoal
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 12) {
                Image(systemName: goal.icon)
                    .font(.system(size: 32))
                    .foregroundColor(isSelected ? .white : goal.color)
                
                Text(goal.rawValue)
                    .font(.headline)
                    .foregroundColor(isSelected ? .white : AppTheme.textPrimary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 24)
            .background(isSelected ? AppTheme.accentAmber : Color.white)
            .cornerRadius(AppTheme.cornerRadiusLarge)
            .overlay(
                RoundedRectangle(cornerRadius: AppTheme.cornerRadiusLarge)
                    .stroke(isSelected ? Color.clear : AppTheme.primaryNavy.opacity(0.1), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Equipment Step
struct EquipmentStepView: View {
    @EnvironmentObject var viewModel: AppViewModel
    @State private var selectedHomeLocation: WorkoutLocation = .kring
    
    var currentEquipment: Set<Equipment> {
        if let profile = viewModel.profile.locationProfiles.first(where: { $0.location == selectedHomeLocation }) {
            return profile.equipment
        }
        return selectedHomeLocation.defaultEquipment
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            VStack(alignment: .leading, spacing: 8) {
                Text("Your Locations")
                    .font(.title)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
                
                Text("Select your primary home and customize equipment")
                    .font(.subheadline)
                    .foregroundColor(.white.opacity(0.7))
            }
            
            // Home Location Selection
            VStack(alignment: .leading, spacing: 12) {
                Text("Primary Home")
                    .font(.headline)
                    .foregroundColor(.white)
                
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                    ForEach(WorkoutLocation.allCases.filter { $0.isHome }) { location in
                        HomeLocationButton(
                            location: location,
                            isSelected: selectedHomeLocation == location,
                            action: {
                                selectedHomeLocation = location
                                viewModel.profile.location = location
                            }
                        )
                    }
                }
            }
            
            // Equipment for selected location
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("Equipment at \(selectedHomeLocation.rawValue)")
                        .font(.headline)
                        .foregroundColor(.white)
                    
                    Spacer()
                    
                    Text("\(currentEquipment.count) items")
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.7))
                }
                
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                    ForEach(Equipment.allCases) { equipment in
                        EquipmentChip(
                            equipment: equipment,
                            isSelected: currentEquipment.contains(equipment),
                            action: { toggleEquipment(equipment) }
                        )
                    }
                }
            }
            
            // Tip
            HStack(spacing: 8) {
                Image(systemName: "info.circle.fill")
                    .foregroundColor(AppTheme.accentAmber)
                Text("You can customize equipment for each location in Settings later")
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.7))
            }
            .padding()
            .background(Color.white.opacity(0.1))
            .cornerRadius(AppTheme.cornerRadiusMedium)
        }
        .onAppear {
            selectedHomeLocation = viewModel.profile.location.isHome ? viewModel.profile.location : .kring
        }
    }
    
    private func toggleEquipment(_ equipment: Equipment) {
        var newEquipment = currentEquipment
        if newEquipment.contains(equipment) {
            newEquipment.remove(equipment)
        } else {
            newEquipment.insert(equipment)
        }
        viewModel.updateLocationEquipment(selectedHomeLocation, equipment: newEquipment)
    }
}

struct HomeLocationButton: View {
    let location: WorkoutLocation
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack {
                Image(systemName: location.icon)
                Text(location.rawValue)
                    .fontWeight(.medium)
            }
            .font(.subheadline)
            .foregroundColor(isSelected ? .white : AppTheme.textPrimary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(isSelected ? AppTheme.accentAmber : Color.white)
            .cornerRadius(AppTheme.cornerRadiusMedium)
        }
        .buttonStyle(.plain)
    }
}

struct LocationButton: View {
    let title: String
    let icon: String
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack {
                Image(systemName: icon)
                Text(title)
                    .fontWeight(.medium)
            }
            .font(.subheadline)
            .foregroundColor(isSelected ? .white : AppTheme.textPrimary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(isSelected ? AppTheme.accentAmber : Color.white)
            .cornerRadius(AppTheme.cornerRadiusMedium)
        }
        .buttonStyle(.plain)
    }
}

struct EquipmentChip: View {
    let equipment: Equipment
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: equipment.icon)
                    .font(.system(size: 24))
                
                Text(equipment.rawValue)
                    .font(.caption)
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
            }
            .foregroundColor(isSelected ? .white : AppTheme.textPrimary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(isSelected ? AppTheme.accentAmber : Color.white)
            .cornerRadius(AppTheme.cornerRadiusMedium)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Schedule Step
struct ScheduleStepView: View {
    @EnvironmentObject var viewModel: AppViewModel
    
    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            VStack(alignment: .leading, spacing: 8) {
                Text("Workout Schedule")
                    .font(.title)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
                
                Text("Which days work best for you?")
                    .font(.subheadline)
                    .foregroundColor(.white.opacity(0.7))
            }
            
            // Day Selection
            HStack(spacing: 8) {
                ForEach(Weekday.allCases) { day in
                    DayButton(
                        day: day,
                        isSelected: viewModel.profile.workoutDays.contains(day),
                        action: { toggleDay(day) }
                    )
                }
            }
            
            // Recommendations
            VStack(alignment: .leading, spacing: 16) {
                Text("Recommendations")
                    .font(.headline)
                    .foregroundColor(.white)
                
                RecommendationRow(
                    icon: "checkmark.circle.fill",
                    text: "3-4 workout days per week is optimal",
                    isPositive: viewModel.profile.workoutDays.count >= 3 && viewModel.profile.workoutDays.count <= 4
                )
                
                RecommendationRow(
                    icon: "moon.zzz.fill",
                    text: "Allow rest days between intense sessions",
                    isPositive: true
                )
                
                RecommendationRow(
                    icon: "calendar.badge.clock",
                    text: "Consistency matters more than duration",
                    isPositive: true
                )
            }
            .padding()
            .background(Color.white.opacity(0.1))
            .cornerRadius(AppTheme.cornerRadiusLarge)
        }
    }
    
    private func toggleDay(_ day: Weekday) {
        if viewModel.profile.workoutDays.contains(day) {
            viewModel.profile.workoutDays.remove(day)
        } else {
            viewModel.profile.workoutDays.insert(day)
        }
    }
}

struct DayButton: View {
    let day: Weekday
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text(day.initial)
                .font(.headline)
                .fontWeight(.semibold)
                .foregroundColor(isSelected ? .white : AppTheme.textSecondary)
                .frame(width: 44, height: 44)
                .background(isSelected ? AppTheme.accentAmber : Color.white)
                .clipShape(Circle())
        }
        .buttonStyle(.plain)
    }
}

struct RecommendationRow: View {
    let icon: String
    let text: String
    let isPositive: Bool
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundColor(isPositive ? AppTheme.success : .white.opacity(0.5))
            
            Text(text)
                .font(.subheadline)
                .foregroundColor(.white.opacity(0.9))
        }
    }
}

// MARK: - Health Setup Step
struct HealthSetupStepView: View {
    @EnvironmentObject var viewModel: AppViewModel
    @State private var showAddMedication = false
    
    var body: some View {
        VStack(spacing: 32) {
            // Header
            VStack(spacing: 12) {
                Image(systemName: "heart.text.square.fill")
                    .font(.system(size: 48))
                    .foregroundColor(AppTheme.accentAmber)
                
                Text("Health Information")
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
                
                Text("Optional: Add medications that may affect your training")
                    .font(.subheadline)
                    .foregroundColor(.white.opacity(0.7))
                    .multilineTextAlignment(.center)
            }
            
            // Medications List
            VStack(alignment: .leading, spacing: 16) {
                Text("Current Medications")
                    .font(.headline)
                    .foregroundColor(.white)
                
                if viewModel.medications.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "pills")
                            .font(.system(size: 32))
                            .foregroundColor(.white.opacity(0.3))
                        
                        Text("No medications added")
                            .font(.subheadline)
                            .foregroundColor(.white.opacity(0.5))
                        
                        Text("If you take any medications, adding them helps us provide safer workout recommendations")
                            .font(.caption)
                            .foregroundColor(.white.opacity(0.4))
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(.white.opacity(0.1))
                    .cornerRadius(12)
                } else {
                    ForEach(viewModel.medications) { med in
                        HStack {
                            Image(systemName: med.type.icon)
                                .foregroundColor(AppTheme.accentAmber)
                            
                            VStack(alignment: .leading) {
                                Text(med.name)
                                    .foregroundColor(.white)
                                Text(med.type.rawValue)
                                    .font(.caption)
                                    .foregroundColor(.white.opacity(0.6))
                            }
                            
                            Spacer()
                            
                            Button(action: {
                                viewModel.removeMedication(med)
                            }) {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundColor(.white.opacity(0.5))
                            }
                        }
                        .padding()
                        .background(.white.opacity(0.1))
                        .cornerRadius(12)
                    }
                }
                
                Button(action: { showAddMedication = true }) {
                    HStack {
                        Image(systemName: "plus.circle.fill")
                        Text("Add Medication")
                    }
                    .font(.headline)
                    .foregroundColor(AppTheme.accentAmber)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(AppTheme.accentAmber.opacity(0.15))
                    .cornerRadius(12)
                }
            }
            
            // Info Card
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Image(systemName: "info.circle.fill")
                        .foregroundColor(.blue)
                    Text("Why This Matters")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundColor(.white)
                }
                
                Text("Beta blockers affect heart rate monitoring. Statins can cause muscle issues. We'll adjust your workouts accordingly.")
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.7))
            }
            .padding()
            .background(.blue.opacity(0.2))
            .cornerRadius(12)
            
            Spacer()
        }
        .sheet(isPresented: $showAddMedication) {
            QuickAddMedicationSheet()
        }
    }
}

// MARK: - Quick Add Medication Sheet
struct QuickAddMedicationSheet: View {
    @EnvironmentObject var viewModel: AppViewModel
    @Environment(\.dismiss) var dismiss
    
    @State private var selectedType: MedicationType = .betaBlocker
    @State private var medicationName: String = ""
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Medication Type") {
                    Picker("Type", selection: $selectedType) {
                        ForEach(MedicationType.allCases) { type in
                            HStack {
                                Image(systemName: type.icon)
                                Text(type.rawValue)
                            }
                            .tag(type)
                        }
                    }
                }
                
                Section("Name") {
                    TextField("e.g., Metoprolol, Lipitor", text: $medicationName)
                }
            }
            .navigationTitle("Add Medication")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Add") {
                        let medication = UserMedication(
                            type: selectedType,
                            name: medicationName.isEmpty ? selectedType.rawValue : medicationName
                        )
                        viewModel.addMedication(medication)
                        dismiss()
                    }
                }
            }
        }
    }
}

// MARK: - Complete Step
struct CompleteStepView: View {
    @EnvironmentObject var viewModel: AppViewModel
    
    var body: some View {
        VStack(spacing: 32) {
            Spacer()
            
            // Success Icon
            ZStack {
                Circle()
                    .fill(AppTheme.accentAmber.opacity(0.2))
                    .frame(width: 120, height: 120)
                
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 64))
                    .foregroundColor(AppTheme.accentAmber)
            }
            
            VStack(spacing: 12) {
                Text("You're All Set!")
                    .font(.title)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
                
                Text("Welcome to FITNESS PRIME, \(viewModel.profile.name)")
                    .font(.title3)
                    .foregroundColor(.white.opacity(0.8))
            }
            
            // Summary
            VStack(alignment: .leading, spacing: 16) {
                SummaryRow(label: "Fitness Level", value: viewModel.profile.fitnessLevel.rawValue)
                SummaryRow(label: "Goals", value: viewModel.profile.goals.map { $0.rawValue }.joined(separator: ", "))
                SummaryRow(label: "Workout Days", value: "\(viewModel.profile.workoutDays.count) days/week")
            }
            .padding()
            .background(Color.white.opacity(0.1))
            .cornerRadius(AppTheme.cornerRadiusLarge)
            
            Spacer()
            
            Button(action: {
                viewModel.completeOnboarding()
            }) {
                Text("Start Your Journey")
                    .font(.headline)
                    .fontWeight(.semibold)
                    .foregroundColor(AppTheme.primaryNavy)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 18)
                    .background(AppTheme.accentAmber)
                    .cornerRadius(AppTheme.cornerRadiusMedium)
            }
            
            Spacer()
                .frame(height: 40)
        }
    }
}

struct SummaryRow: View {
    let label: String
    let value: String
    
    var body: some View {
        HStack {
            Text(label)
                .font(.subheadline)
                .foregroundColor(.white.opacity(0.7))
            Spacer()
            Text(value)
                .font(.subheadline)
                .fontWeight(.medium)
                .foregroundColor(.white)
                .multilineTextAlignment(.trailing)
        }
    }
}

#Preview {
    OnboardingView()
        .environmentObject(AppViewModel())
}
