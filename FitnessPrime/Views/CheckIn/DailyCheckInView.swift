import SwiftUI

struct DailyCheckInView: View {
    @EnvironmentObject var viewModel: AppViewModel
    @Environment(\.dismiss) var dismiss
    
    @State private var checkIn: DailyCheckIn
    @State private var currentPage = 0
    
    let totalPages = 5
    
    init(existingCheckIn: DailyCheckIn? = nil) {
        _checkIn = State(initialValue: existingCheckIn ?? DailyCheckIn())
    }
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Progress Bar
                ProgressBar(progress: Double(currentPage + 1) / Double(totalPages))
                    .padding()

                // HealthKit context — shows objective data alongside subjective questions
                HealthKitContextBanner()

                // Page Content
                TabView(selection: $currentPage) {
                    SleepPage(checkIn: $checkIn)
                        .tag(0)
                    
                    EnergyPage(checkIn: $checkIn)
                        .tag(1)
                    
                    NutritionPage(checkIn: $checkIn)
                        .tag(2)
                    
                    HealthPage(checkIn: $checkIn)
                        .tag(3)
                    
                    TravelPage(checkIn: $checkIn)
                        .tag(4)
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .animation(.easeInOut, value: currentPage)
                
                // Navigation Buttons
                HStack(spacing: 16) {
                    if currentPage > 0 {
                        Button(action: { currentPage -= 1 }) {
                            HStack {
                                Image(systemName: "chevron.left")
                                Text("Back")
                            }
                            .foregroundColor(AppTheme.textSecondary)
                        }
                    }
                    
                    Spacer()
                    
                    if currentPage < totalPages - 1 {
                        Button(action: { currentPage += 1 }) {
                            HStack {
                                Text("Next")
                                Image(systemName: "chevron.right")
                            }
                            .font(.headline)
                            .foregroundColor(.white)
                            .padding(.horizontal, 24)
                            .padding(.vertical, 12)
                            .background(AppTheme.accentAmber)
                            .cornerRadius(AppTheme.cornerRadiusMedium)
                        }
                    } else {
                        Button(action: submitCheckIn) {
                            HStack {
                                Text("See My Readiness")
                                Image(systemName: "arrow.right.circle.fill")
                            }
                            .font(.headline)
                            .foregroundColor(.white)
                            .padding(.horizontal, 24)
                            .padding(.vertical, 12)
                            .background(AppTheme.primaryNavy)
                            .cornerRadius(AppTheme.cornerRadiusMedium)
                        }
                    }
                }
                .padding()
            }
            .background(AppTheme.surfaceLight)
            .navigationTitle("Daily Check-In")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Skip") {
                        dismiss()
                    }
                    .foregroundColor(AppTheme.textSecondary)
                }
            }
        }
    }
    
    private func submitCheckIn() {
        viewModel.submitDailyCheckIn(checkIn)
        dismiss()
    }
}

// MARK: - Sleep Page
struct SleepPage: View {
    @Binding var checkIn: DailyCheckIn
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                PageHeader(
                    icon: "moon.fill",
                    title: "How did you sleep?",
                    subtitle: "Quality sleep is the foundation of recovery"
                )
                
                // Hours Slept
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("Hours Slept")
                            .font(.headline)
                        Spacer()
                        Text(String(format: "%.1f hrs", checkIn.hoursSlept))
                            .font(.title3)
                            .fontWeight(.bold)
                            .foregroundColor(sleepColor)
                    }
                    
                    Slider(value: $checkIn.hoursSlept, in: 3...12, step: 0.5)
                        .tint(sleepColor)
                    
                    HStack {
                        Text("3 hrs")
                            .font(.caption)
                            .foregroundColor(AppTheme.textSecondary)
                        Spacer()
                        Text("12 hrs")
                            .font(.caption)
                            .foregroundColor(AppTheme.textSecondary)
                    }
                }
                .cardStyle()
                
                // Sleep Quality
                VStack(alignment: .leading, spacing: 12) {
                    Text("Sleep Quality")
                        .font(.headline)
                    
                    HStack(spacing: 12) {
                        ForEach(SleepQuality.allCases, id: \.self) { quality in
                            QualityButton(
                                title: quality.rawValue,
                                emoji: quality.emoji,
                                isSelected: checkIn.sleepQuality == quality,
                                action: { checkIn.sleepQuality = quality }
                            )
                        }
                    }
                }
                .cardStyle()
                
                // Sleep Tip
                TipCard(
                    icon: "lightbulb.fill",
                    title: "Tim Ferriss Tip",
                    content: "Sleep is the legal performance-enhancing drug most people neglect. Aim for 7-9 hours in a cool, dark room."
                )
            }
            .padding()
        }
    }
    
    var sleepColor: Color {
        switch checkIn.hoursSlept {
        case 0..<6: return .red
        case 6..<7: return .orange
        case 7..<9: return .green
        case 9...: return .blue
        default: return .gray
        }
    }
}

// MARK: - Energy Page
struct EnergyPage: View {
    @Binding var checkIn: DailyCheckIn
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                PageHeader(
                    icon: "bolt.fill",
                    title: "How are you feeling?",
                    subtitle: "Your subjective energy matters"
                )
                
                // Energy Level
                SliderCard(
                    title: "Energy Level",
                    value: $checkIn.energyLevel,
                    range: 1...10,
                    lowLabel: "Exhausted",
                    highLabel: "Energized",
                    color: energyColor(checkIn.energyLevel)
                )
                
                // Motivation Level
                SliderCard(
                    title: "Motivation to Train",
                    value: $checkIn.motivationLevel,
                    range: 1...10,
                    lowLabel: "None",
                    highLabel: "Let's Go!",
                    color: energyColor(checkIn.motivationLevel)
                )
                
                // Stress Level
                SliderCard(
                    title: "Stress Level",
                    value: $checkIn.stressLevel,
                    range: 1...10,
                    lowLabel: "Calm",
                    highLabel: "Overwhelmed",
                    color: stressColor(checkIn.stressLevel)
                )
                
                // Muscle Soreness
                VStack(alignment: .leading, spacing: 12) {
                    Text("Muscle Soreness")
                        .font(.headline)
                    
                    HStack(spacing: 8) {
                        ForEach(SorenessLevel.allCases, id: \.self) { level in
                            SorenessButton(
                                level: level,
                                isSelected: checkIn.muscleSoreness == level,
                                action: { checkIn.muscleSoreness = level }
                            )
                        }
                    }
                }
                .cardStyle()
                
                // Overall Feeling
                VStack(alignment: .leading, spacing: 12) {
                    Text("Overall, how do you feel?")
                        .font(.headline)
                    
                    HStack(spacing: 8) {
                        ForEach(OverallFeeling.allCases, id: \.self) { feeling in
                            FeelingButton(
                                feeling: feeling,
                                isSelected: checkIn.overallFeeling == feeling,
                                action: { checkIn.overallFeeling = feeling }
                            )
                        }
                    }
                }
                .cardStyle()
            }
            .padding()
        }
    }
    
    func energyColor(_ value: Int) -> Color {
        switch value {
        case 1...3: return .red
        case 4...6: return .orange
        case 7...10: return .green
        default: return .gray
        }
    }
    
    func stressColor(_ value: Int) -> Color {
        switch value {
        case 1...3: return .green
        case 4...6: return .orange
        case 7...10: return .red
        default: return .gray
        }
    }
}

// MARK: - Nutrition Page
struct NutritionPage: View {
    @Binding var checkIn: DailyCheckIn
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                PageHeader(
                    icon: "fork.knife",
                    title: "Yesterday's Nutrition",
                    subtitle: "What you ate affects today's performance"
                )
                
                // Overall Nutrition Quality
                VStack(alignment: .leading, spacing: 12) {
                    Text("How was your nutrition yesterday?")
                        .font(.headline)
                    
                    ForEach(NutritionQuality.allCases, id: \.self) { quality in
                        NutritionQualityRow(
                            quality: quality,
                            isSelected: checkIn.yesterdayNutrition == quality,
                            action: { checkIn.yesterdayNutrition = quality }
                        )
                    }
                }
                .cardStyle()
                
                // Protein
                VStack(alignment: .leading, spacing: 12) {
                    Toggle(isOn: $checkIn.proteinAdequate) {
                        HStack {
                            Image(systemName: "fish.fill")
                                .foregroundColor(.red)
                            Text("I got enough protein (20-30g per meal)")
                        }
                    }
                    .tint(AppTheme.accentAmber)
                }
                .cardStyle()
                
                // Hydration
                VStack(alignment: .leading, spacing: 12) {
                    Text("Hydration Level")
                        .font(.headline)
                    
                    HStack(spacing: 8) {
                        ForEach(HydrationLevel.allCases, id: \.self) { level in
                            HydrationButton(
                                level: level,
                                isSelected: checkIn.hydrationLevel == level,
                                action: { checkIn.hydrationLevel = level }
                            )
                        }
                    }
                }
                .cardStyle()
                
                // Alcohol
                VStack(alignment: .leading, spacing: 12) {
                    Toggle(isOn: $checkIn.alcoholConsumed) {
                        HStack {
                            Image(systemName: "wineglass.fill")
                                .foregroundColor(.purple)
                            Text("I consumed alcohol yesterday")
                        }
                    }
                    .tint(AppTheme.accentAmber)
                    
                    if checkIn.alcoholConsumed {
                        Stepper(
                            "Drinks: \(checkIn.alcoholDrinks ?? 1)",
                            value: Binding(
                                get: { checkIn.alcoholDrinks ?? 1 },
                                set: { checkIn.alcoholDrinks = $0 }
                            ),
                            in: 1...10
                        )
                    }
                }
                .cardStyle()
                
                // Tip
                TipCard(
                    icon: "lightbulb.fill",
                    title: "Slow-Carb Principle",
                    content: "Avoid white carbs. Eat the same few meals. Don't drink calories. One cheat day per week."
                )
            }
            .padding()
        }
    }
}

// MARK: - Health Page
struct HealthPage: View {
    @Binding var checkIn: DailyCheckIn
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                PageHeader(
                    icon: "heart.text.square.fill",
                    title: "Health Check",
                    subtitle: "Any issues we should know about?"
                )
                
                // Pain/Discomfort
                VStack(alignment: .leading, spacing: 12) {
                    Toggle(isOn: $checkIn.anyPainOrDiscomfort) {
                        HStack {
                            Image(systemName: "bandage.fill")
                                .foregroundColor(.orange)
                            Text("I have pain or discomfort")
                        }
                    }
                    .tint(AppTheme.accentAmber)
                    
                    if checkIn.anyPainOrDiscomfort {
                        Text("Where?")
                            .font(.subheadline)
                            .foregroundColor(AppTheme.textSecondary)
                        
                        FlowLayout(spacing: 8) {
                            ForEach(BodyArea.allCases) { area in
                                BodyAreaChip(
                                    area: area,
                                    isSelected: checkIn.painAreas?.contains(area) ?? false,
                                    action: { togglePainArea(area) }
                                )
                            }
                        }
                    }
                }
                .cardStyle()
                
                // Illness
                VStack(alignment: .leading, spacing: 12) {
                    Toggle(isOn: $checkIn.feelingIll) {
                        HStack {
                            Image(systemName: "facemask.fill")
                                .foregroundColor(.red)
                            Text("I'm feeling ill or under the weather")
                        }
                    }
                    .tint(AppTheme.accentAmber)
                    
                    if checkIn.feelingIll {
                        Text("Symptoms:")
                            .font(.subheadline)
                            .foregroundColor(AppTheme.textSecondary)
                        
                        FlowLayout(spacing: 8) {
                            ForEach(IllnessSymptom.allCases) { symptom in
                                SymptomChip(
                                    symptom: symptom,
                                    isSelected: checkIn.illnessSymptoms?.contains(symptom) ?? false,
                                    action: { toggleSymptom(symptom) }
                                )
                            }
                        }
                        
                        // Warning
                        HStack {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundColor(.orange)
                            Text("Exercise when ill can prolong recovery. Rest is often the best medicine.")
                                .font(.caption)
                                .foregroundColor(AppTheme.textSecondary)
                        }
                        .padding()
                        .background(Color.orange.opacity(0.1))
                        .cornerRadius(AppTheme.cornerRadiusMedium)
                    }
                }
                .cardStyle()
            }
            .padding()
        }
    }
    
    private func togglePainArea(_ area: BodyArea) {
        if checkIn.painAreas == nil {
            checkIn.painAreas = []
        }
        if checkIn.painAreas!.contains(area) {
            checkIn.painAreas!.removeAll { $0 == area }
        } else {
            checkIn.painAreas!.append(area)
        }
    }
    
    private func toggleSymptom(_ symptom: IllnessSymptom) {
        if checkIn.illnessSymptoms == nil {
            checkIn.illnessSymptoms = []
        }
        if checkIn.illnessSymptoms!.contains(symptom) {
            checkIn.illnessSymptoms!.removeAll { $0 == symptom }
        } else {
            checkIn.illnessSymptoms!.append(symptom)
        }
    }
}

// MARK: - Travel Page
struct TravelPage: View {
    @Binding var checkIn: DailyCheckIn
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                PageHeader(
                    icon: "airplane",
                    title: "Travel Status",
                    subtitle: "Adjust workouts for your situation"
                )
                
                // Traveling Toggle
                VStack(alignment: .leading, spacing: 12) {
                    Toggle(isOn: $checkIn.isTraveling) {
                        HStack {
                            Image(systemName: "suitcase.fill")
                                .foregroundColor(.blue)
                            Text("I'm currently traveling")
                        }
                    }
                    .tint(AppTheme.accentAmber)
                }
                .cardStyle()
                
                if checkIn.isTraveling {
                    // Location Type
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Where are you staying?")
                            .font(.headline)
                        
                        ForEach(TravelLocation.allCases, id: \.self) { location in
                            TravelLocationRow(
                                location: location,
                                isSelected: checkIn.travelLocation == location,
                                action: { checkIn.travelLocation = location }
                            )
                        }
                    }
                    .cardStyle()
                    
                    // Timezone Change
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Timezone Change")
                            .font(.headline)
                        
                        Stepper(
                            "\(checkIn.timezoneChange ?? 0) hours from home",
                            value: Binding(
                                get: { checkIn.timezoneChange ?? 0 },
                                set: { checkIn.timezoneChange = $0 }
                            ),
                            in: -12...12
                        )
                        
                        if let tz = checkIn.timezoneChange, abs(tz) > 3 {
                            HStack {
                                Image(systemName: "info.circle.fill")
                                    .foregroundColor(.blue)
                                Text("Jet lag recovery: ~\(abs(tz)) days. Reduce intensity initially.")
                                    .font(.caption)
                            }
                        }
                    }
                    .cardStyle()
                    
                    // Days into Trip
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Days Into Trip")
                            .font(.headline)
                        
                        Stepper(
                            "Day \(checkIn.daysIntoTrip ?? 1)",
                            value: Binding(
                                get: { checkIn.daysIntoTrip ?? 1 },
                                set: { checkIn.daysIntoTrip = $0 }
                            ),
                            in: 1...30
                        )
                    }
                    .cardStyle()
                    
                    // Travel Workout Tips
                    TipCard(
                        icon: "figure.walk",
                        title: "Travel Training Tips",
                        content: TrainingMethodology.TravelAdaptations.travelTips.randomElement() ?? ""
                    )
                }
            }
            .padding()
        }
    }
}

// MARK: - Helper Components

struct PageHeader: View {
    let icon: String
    let title: String
    let subtitle: String
    
    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: icon)
                .font(.system(size: 32))
                .foregroundColor(AppTheme.accentAmber)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.title2)
                    .fontWeight(.bold)
                
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundColor(AppTheme.textSecondary)
            }
        }
        .padding(.bottom, 8)
    }
}

struct QualityButton: View {
    let title: String
    let emoji: String
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Text(emoji)
                    .font(.title2)
                Text(title)
                    .font(.caption)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(isSelected ? AppTheme.accentAmber : Color.white)
            .foregroundColor(isSelected ? .white : AppTheme.textPrimary)
            .cornerRadius(AppTheme.cornerRadiusMedium)
            .overlay(
                RoundedRectangle(cornerRadius: AppTheme.cornerRadiusMedium)
                    .stroke(isSelected ? Color.clear : AppTheme.surfaceMedium, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
}

struct SliderCard: View {
    let title: String
    @Binding var value: Int
    let range: ClosedRange<Int>
    let lowLabel: String
    let highLabel: String
    let color: Color
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(title)
                    .font(.headline)
                Spacer()
                Text("\(value)")
                    .font(.title3)
                    .fontWeight(.bold)
                    .foregroundColor(color)
            }
            
            Slider(
                value: Binding(
                    get: { Double(value) },
                    set: { value = Int($0) }
                ),
                in: Double(range.lowerBound)...Double(range.upperBound),
                step: 1
            )
            .tint(color)
            
            HStack {
                Text(lowLabel)
                    .font(.caption)
                    .foregroundColor(AppTheme.textSecondary)
                Spacer()
                Text(highLabel)
                    .font(.caption)
                    .foregroundColor(AppTheme.textSecondary)
            }
        }
        .cardStyle()
    }
}

struct SorenessButton: View {
    let level: SorenessLevel
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Text(level.emoji)
                    .font(.title3)
                Text(level.rawValue)
                    .font(.caption2)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(isSelected ? AppTheme.accentAmber : Color.white)
            .foregroundColor(isSelected ? .white : AppTheme.textPrimary)
            .cornerRadius(AppTheme.cornerRadiusMedium)
            .overlay(
                RoundedRectangle(cornerRadius: AppTheme.cornerRadiusMedium)
                    .stroke(isSelected ? Color.clear : AppTheme.surfaceMedium, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
}

struct FeelingButton: View {
    let feeling: OverallFeeling
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Text(feeling.emoji)
                    .font(.title3)
                Text(feeling.rawValue)
                    .font(.caption2)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(isSelected ? AppTheme.accentAmber : Color.white)
            .foregroundColor(isSelected ? .white : AppTheme.textPrimary)
            .cornerRadius(AppTheme.cornerRadiusMedium)
            .overlay(
                RoundedRectangle(cornerRadius: AppTheme.cornerRadiusMedium)
                    .stroke(isSelected ? Color.clear : AppTheme.surfaceMedium, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
}

struct HydrationButton: View {
    let level: HydrationLevel
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Text(level.emoji)
                    .font(.title3)
                Text(level.rawValue)
                    .font(.caption2)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(isSelected ? AppTheme.accentAmber : Color.white)
            .foregroundColor(isSelected ? .white : AppTheme.textPrimary)
            .cornerRadius(AppTheme.cornerRadiusMedium)
            .overlay(
                RoundedRectangle(cornerRadius: AppTheme.cornerRadiusMedium)
                    .stroke(isSelected ? Color.clear : AppTheme.surfaceMedium, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
}

struct NutritionQualityRow: View {
    let quality: NutritionQuality
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack {
                Text(quality.rawValue)
                    .foregroundColor(isSelected ? .white : AppTheme.textPrimary)
                Spacer()
                if isSelected {
                    Image(systemName: "checkmark")
                        .foregroundColor(.white)
                }
            }
            .padding()
            .background(isSelected ? AppTheme.accentAmber : Color.white)
            .cornerRadius(AppTheme.cornerRadiusMedium)
            .overlay(
                RoundedRectangle(cornerRadius: AppTheme.cornerRadiusMedium)
                    .stroke(isSelected ? Color.clear : AppTheme.surfaceMedium, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
}

struct TravelLocationRow: View {
    let location: TravelLocation
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(location.rawValue)
                        .font(.subheadline)
                        .fontWeight(isSelected ? .semibold : .regular)
                        .foregroundColor(isSelected ? .white : AppTheme.textPrimary)
                    
                    Text(location.description)
                        .font(.caption)
                        .foregroundColor(isSelected ? .white.opacity(0.8) : AppTheme.textSecondary)
                }
                Spacer()
                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.white)
                }
            }
            .padding()
            .background(isSelected ? AppTheme.accentAmber : Color.white)
            .cornerRadius(AppTheme.cornerRadiusMedium)
            .overlay(
                RoundedRectangle(cornerRadius: AppTheme.cornerRadiusMedium)
                    .stroke(isSelected ? Color.clear : AppTheme.surfaceMedium, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
}

struct BodyAreaChip: View {
    let area: BodyArea
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text(area.rawValue)
                .font(.caption)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(isSelected ? Color.orange : Color.white)
                .foregroundColor(isSelected ? .white : AppTheme.textPrimary)
                .cornerRadius(16)
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(isSelected ? Color.clear : AppTheme.surfaceMedium, lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
    }
}

struct SymptomChip: View {
    let symptom: IllnessSymptom
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text(symptom.rawValue)
                .font(.caption)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(isSelected ? Color.red : Color.white)
                .foregroundColor(isSelected ? .white : AppTheme.textPrimary)
                .cornerRadius(16)
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(isSelected ? Color.clear : AppTheme.surfaceMedium, lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
    }
}

struct TipCard: View {
    let icon: String
    let title: String
    let content: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: icon)
                    .foregroundColor(AppTheme.accentAmber)
                Text(title)
                    .font(.subheadline)
                    .fontWeight(.semibold)
            }
            
            Text(content)
                .font(.caption)
                .foregroundColor(AppTheme.textSecondary)
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(AppTheme.accentAmber.opacity(0.1))
        .cornerRadius(AppTheme.cornerRadiusMedium)
    }
}

// MARK: - HealthKit Context Banner
/// Shows a compact strip of objective health data at the top of the check-in
/// so the user can calibrate their subjective answers against what the Watch recorded.
struct HealthKitContextBanner: View {
    @StateObject private var healthKit = HealthKitManager.shared
    @ObservedObject private var oura = OuraService.shared

    private var hrv: Double? { oura.todaysSnapshot?.averageHRV ?? healthKit.latestHRV }
    private var rhr: Double? { oura.todaysSnapshot?.lowestHeartRate ?? healthKit.latestRestingHeartRate }
    private var sleep: Double? { oura.todaysSnapshot?.sleepHours ?? healthKit.latestSleepHours }
    private var ouraReadiness: Int? { oura.todaysSnapshot?.readinessScore }

    var hasData: Bool {
        hrv != nil || rhr != nil || sleep != nil || ouraReadiness != nil
    }

    var body: some View {
        if hasData {
            VStack(alignment: .leading, spacing: 8) {
                Text(oura.isConnected ? "From your Oura Ring & Apple Health today:" : "From your Watch & scale today:")
                    .font(.caption)
                    .foregroundColor(.secondary)

                HStack(spacing: 14) {
                    if let readiness = ouraReadiness {
                        Label("Oura \(readiness)", systemImage: "circle.circle.fill")
                            .font(.caption.weight(.medium))
                            .foregroundColor(.indigo)
                    }
                    if let hrv {
                        Label("HRV \(Int(hrv))ms", systemImage: "waveform.path.ecg")
                            .font(.caption)
                    }
                    if let rhr {
                        Label("RHR \(Int(rhr))", systemImage: "heart.fill")
                            .font(.caption)
                    }
                    if let sleep {
                        Label(String(format: "%.1fh", sleep), systemImage: "moon.zzz.fill")
                            .font(.caption)
                    }
                }
                .foregroundColor(.primary)
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.blue.opacity(0.08))
            .cornerRadius(10)
            .padding(.horizontal)
        }
    }
}

#Preview {
    DailyCheckInView()
        .environmentObject(AppViewModel())
}
