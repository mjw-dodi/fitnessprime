import SwiftUI

// MARK: - Health Data View
struct HealthDataView: View {
    @EnvironmentObject var viewModel: AppViewModel
    @State private var showAddBloodTest = false
    @State private var showAddMedication = false
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    // Connected Health Apps
                    HealthAppsSection()
                    
                    // Blood Test Results
                    BloodTestSection(showAddSheet: $showAddBloodTest)

                    // Every lab result over time, with import from Health Records
                    LabsCard()
                    
                    // Medications
                    MedicationsSection(showAddSheet: $showAddMedication)
                    
                    // Health Insights
                    HealthInsightsSection()
                    
                    Spacer(minLength: 100)
                }
                .padding(.top)
            }
            .background(AppTheme.surfaceLight)
            .navigationTitle("Health Data")
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $showAddBloodTest) {
                AddBloodTestSheet()
            }
            .sheet(isPresented: $showAddMedication) {
                AddMedicationSheet()
            }
        }
    }
}

// MARK: - Health Apps Section
struct HealthAppsSection: View {
    @EnvironmentObject var viewModel: AppViewModel
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Connected Health Apps")
                .font(.headline)
                .foregroundColor(AppTheme.textPrimary)
                .padding(.horizontal)
            
            VStack(spacing: 0) {
                HealthAppRow(
                    name: "Apple Health",
                    icon: "heart.fill",
                    color: .red,
                    isConnected: viewModel.appleHealthConnected,
                    dataPoints: ["Sleep", "Heart Rate", "HRV", "Steps", "Weight"],
                    action: {
                        // Auth is requested automatically on first launch.
                        // This button now:
                        // - If never asked: triggers the iOS dialog
                        // - If already determined: opens the Health app so user
                        //   can manage per-data-type permissions (single source
                        //   of truth — iOS, not our UserDefaults)
                        Task {
                            if !viewModel.hasRequestedHealthAuth {
                                await viewModel.requestHealthAuthIfNeeded()
                            } else {
                                viewModel.openHealthApp()
                            }
                        }
                    }
                )
                
                Divider().padding(.leading, 56)
                
                HealthAppRow(
                    name: "Garmin Connect",
                    icon: "applewatch",
                    color: .blue,
                    isConnected: viewModel.garminConnected,
                    dataPoints: ["Body Battery", "Training Status", "Recovery"],
                    action: { viewModel.toggleGarmin() }
                )
            }
            .background(Color.white)
            .cornerRadius(AppTheme.cornerRadiusMedium)
            .shadow(color: AppTheme.cardShadow, radius: 4, x: 0, y: 2)
            .padding(.horizontal)
            
            // Helpful note about managing permissions in iOS
            if viewModel.hasRequestedHealthAuth {
                Text("Manage Apple Health permissions in iOS Settings → Privacy & Security → Health.")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .padding(.horizontal)
            }
        }
        .task {
            // Refresh connection state when this view appears so the UI
            // reflects the actual iOS-level permission state
            await viewModel.requestHealthAuthIfNeeded()
        }
    }
}

struct HealthAppRow: View {
    let name: String
    let icon: String
    let color: Color
    let isConnected: Bool
    let dataPoints: [String]
    let action: () -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.title2)
                    .foregroundColor(color)
                    .frame(width: 40)
                
                VStack(alignment: .leading, spacing: 2) {
                    Text(name)
                        .font(.subheadline)
                        .fontWeight(.medium)
                    
                    if isConnected {
                        Text("Syncing: " + dataPoints.joined(separator: ", "))
                            .font(.caption)
                            .foregroundColor(AppTheme.textSecondary)
                    }
                }
                
                Spacer()
                
                Button(action: action) {
                    Text(isConnected ? "Connected" : "Connect")
                        .font(.caption)
                        .fontWeight(.medium)
                        .foregroundColor(isConnected ? .green : .white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(isConnected ? Color.green.opacity(0.15) : AppTheme.accentAmber)
                        .cornerRadius(12)
                }
            }
        }
        .padding()
    }
}

// MARK: - Blood Test Section
struct BloodTestSection: View {
    @EnvironmentObject var viewModel: AppViewModel
    @Binding var showAddSheet: Bool
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Blood Test Results")
                    .font(.headline)
                    .foregroundColor(AppTheme.textPrimary)
                
                Spacer()
                
                Button(action: { showAddSheet = true }) {
                    HStack(spacing: 4) {
                        Image(systemName: "plus")
                        Text("Add")
                    }
                    .font(.subheadline)
                    .foregroundColor(AppTheme.accentAmber)
                }
            }
            .padding(.horizontal)
            
            if viewModel.bloodTestResults.isEmpty {
                EmptyDataCard(
                    icon: "drop.fill",
                    title: "No Blood Tests",
                    subtitle: "Add your lab results to get personalized training insights",
                    action: { showAddSheet = true }
                )
                .padding(.horizontal)
            } else {
                VStack(spacing: 0) {
                    ForEach(viewModel.bloodTestResults) { result in
                        BloodTestRow(result: result)
                        
                        if result.id != viewModel.bloodTestResults.last?.id {
                            Divider().padding(.leading, 56)
                        }
                    }
                }
                .background(Color.white)
                .cornerRadius(AppTheme.cornerRadiusMedium)
                .shadow(color: AppTheme.cardShadow, radius: 4, x: 0, y: 2)
                .padding(.horizontal)
            }
            
            InfoCard(
                title: "Why Track Blood Markers?",
                content: "Testosterone, Vitamin D, and inflammation markers directly impact your training capacity and recovery. Low Vitamin D alone can reduce muscle strength by 20%."
            )
            .padding(.horizontal)
        }
    }
}

struct BloodTestRow: View {
    let result: BloodTestResult
    
    var statusColor: Color {
        let recs = TrainingMethodology.BloodMarkerGuidance.recommendations(for: result.marker, value: result.value)
        return recs.isEmpty ? .green : .orange
    }
    
    var body: some View {
        HStack(spacing: 12) {
            Circle()
                .fill(statusColor)
                .frame(width: 12, height: 12)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(result.marker.rawValue)
                    .font(.subheadline)
                    .fontWeight(.medium)
                
                Text(result.testDate, style: .date)
                    .font(.caption)
                    .foregroundColor(AppTheme.textSecondary)
            }
            
            Spacer()
            
            VStack(alignment: .trailing, spacing: 2) {
                Text("\(result.value, specifier: "%.1f") \(result.marker.unit)")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                
                Text("Normal: \(result.marker.normalRange)")
                    .font(.caption)
                    .foregroundColor(AppTheme.textSecondary)
            }
        }
        .padding()
    }
}

// MARK: - Medications Section
struct MedicationsSection: View {
    @EnvironmentObject var viewModel: AppViewModel
    @Binding var showAddSheet: Bool
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Medications")
                    .font(.headline)
                    .foregroundColor(AppTheme.textPrimary)
                
                Spacer()
                
                Button(action: { showAddSheet = true }) {
                    HStack(spacing: 4) {
                        Image(systemName: "plus")
                        Text("Add")
                    }
                    .font(.subheadline)
                    .foregroundColor(AppTheme.accentAmber)
                }
            }
            .padding(.horizontal)
            
            if viewModel.medications.isEmpty {
                EmptyDataCard(
                    icon: "pills.fill",
                    title: "No Medications",
                    subtitle: "Add any medications to get safety-aware workout recommendations",
                    action: { showAddSheet = true }
                )
                .padding(.horizontal)
            } else {
                VStack(spacing: 0) {
                    ForEach(viewModel.medications) { med in
                        MedicationRow(medication: med)
                        
                        if med.id != viewModel.medications.last?.id {
                            Divider().padding(.leading, 56)
                        }
                    }
                }
                .background(Color.white)
                .cornerRadius(AppTheme.cornerRadiusMedium)
                .shadow(color: AppTheme.cardShadow, radius: 4, x: 0, y: 2)
                .padding(.horizontal)
            }
        }
    }
}

struct MedicationRow: View {
    let medication: UserMedication
    
    var guidance: MedicationExerciseGuidance {
        TrainingMethodology.MedicationConsiderations.exerciseGuidance(for: medication.type)
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 12) {
                Image(systemName: medication.type.icon)
                    .font(.title2)
                    .foregroundColor(AppTheme.accentAmber)
                    .frame(width: 40)
                
                VStack(alignment: .leading, spacing: 2) {
                    Text(medication.name)
                        .font(.subheadline)
                        .fontWeight(.medium)
                    
                    Text(medication.type.rawValue)
                        .font(.caption)
                        .foregroundColor(AppTheme.textSecondary)
                }
                
                Spacer()
                
                if guidance.hrZonesAffected {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundColor(.orange)
                }
            }
            
            if guidance.hrZonesAffected {
                Text("⚠️ Heart rate zones may be inaccurate")
                    .font(.caption)
                    .foregroundColor(.orange)
                    .padding(.leading, 52)
            }
        }
        .padding()
    }
}

// MARK: - Health Insights Section
struct HealthInsightsSection: View {
    @EnvironmentObject var viewModel: AppViewModel
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Training Considerations")
                .font(.headline)
                .foregroundColor(AppTheme.textPrimary)
                .padding(.horizontal)
            
            VStack(spacing: 12) {
                ForEach(viewModel.medications) { med in
                    let guidance = TrainingMethodology.MedicationConsiderations.exerciseGuidance(for: med.type)
                    
                    ForEach(guidance.warnings, id: \.self) { warning in
                        InsightRow(type: .warning, text: warning)
                    }
                }
                
                ForEach(viewModel.bloodTestResults) { result in
                    let recs = TrainingMethodology.BloodMarkerGuidance.recommendations(for: result.marker, value: result.value)
                    
                    ForEach(recs, id: \.self) { rec in
                        InsightRow(type: .recommendation, text: rec)
                    }
                }
                
                if viewModel.medications.isEmpty && viewModel.bloodTestResults.isEmpty {
                    Text("Add medications and blood tests to see personalized insights.")
                        .font(.subheadline)
                        .foregroundColor(AppTheme.textSecondary)
                        .padding()
                }
            }
            .padding(.horizontal)
        }
    }
}

struct InsightRow: View {
    enum InsightType {
        case warning, recommendation
    }
    
    let type: InsightType
    let text: String
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: type == .warning ? "exclamationmark.triangle.fill" : "lightbulb.fill")
                .foregroundColor(type == .warning ? .orange : .blue)
            
            Text(text)
                .font(.caption)
                .foregroundColor(AppTheme.textPrimary)
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(type == .warning ? Color.orange.opacity(0.1) : Color.blue.opacity(0.1))
        .cornerRadius(AppTheme.cornerRadiusMedium)
    }
}

// MARK: - Empty State Card
struct EmptyDataCard: View {
    let icon: String
    let title: String
    let subtitle: String
    let action: () -> Void
    
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: icon)
                .font(.system(size: 40))
                .foregroundColor(AppTheme.textSecondary.opacity(0.5))
            
            Text(title)
                .font(.headline)
                .foregroundColor(AppTheme.textPrimary)
            
            Text(subtitle)
                .font(.caption)
                .foregroundColor(AppTheme.textSecondary)
                .multilineTextAlignment(.center)
            
            Button(action: action) {
                Text("Add Now")
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(.white)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 10)
                    .background(AppTheme.accentAmber)
                    .cornerRadius(20)
            }
        }
        .padding(24)
        .frame(maxWidth: .infinity)
        .background(Color.white)
        .cornerRadius(AppTheme.cornerRadiusMedium)
        .shadow(color: AppTheme.cardShadow, radius: 4, x: 0, y: 2)
    }
}

struct InfoCard: View {
    let title: String
    let content: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: "info.circle.fill")
                    .foregroundColor(.blue)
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
        .background(Color.blue.opacity(0.1))
        .cornerRadius(AppTheme.cornerRadiusMedium)
    }
}

// MARK: - Add Blood Test Sheet
struct AddBloodTestSheet: View {
    @EnvironmentObject var viewModel: AppViewModel
    @Environment(\.dismiss) var dismiss
    
    @State private var selectedMarker: BloodMarker = .testosterone
    @State private var value: String = ""
    @State private var testDate: Date = Date()
    @State private var notes: String = ""
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Blood Marker") {
                    Picker("Marker", selection: $selectedMarker) {
                        ForEach(BloodMarker.allCases) { marker in
                            Text(marker.rawValue).tag(marker)
                        }
                    }
                    
                    HStack {
                        Text("Normal Range")
                        Spacer()
                        Text("\(selectedMarker.normalRange) \(selectedMarker.unit)")
                            .foregroundColor(AppTheme.textSecondary)
                    }
                }
                
                Section("Your Result") {
                    HStack {
                        TextField("Value", text: $value)
                            .keyboardType(.decimalPad)
                        Text(selectedMarker.unit)
                            .foregroundColor(AppTheme.textSecondary)
                    }
                    
                    DatePicker("Test Date", selection: $testDate, displayedComponents: .date)
                }
                
                Section("Notes (Optional)") {
                    TextField("Any notes about this test", text: $notes)
                }
            }
            .navigationTitle("Add Blood Test")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") {
                        saveBloodTest()
                        dismiss()
                    }
                    .disabled(value.isEmpty)
                }
            }
        }
    }
    
    private func saveBloodTest() {
        guard let numValue = Double(value) else { return }
        let result = BloodTestResult(
            marker: selectedMarker,
            value: numValue,
            testDate: testDate,
            notes: notes.isEmpty ? nil : notes
        )
        viewModel.addBloodTestResult(result)
    }
}

// MARK: - Add Medication Sheet
struct AddMedicationSheet: View {
    @EnvironmentObject var viewModel: AppViewModel
    @Environment(\.dismiss) var dismiss
    
    @State private var selectedType: MedicationType = .betaBlocker
    @State private var medicationName: String = ""
    @State private var dosage: String = ""
    @State private var notes: String = ""
    
    var guidance: MedicationExerciseGuidance {
        TrainingMethodology.MedicationConsiderations.exerciseGuidance(for: selectedType)
    }
    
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
                
                Section("Details") {
                    TextField("Medication Name (e.g., Metoprolol)", text: $medicationName)
                    TextField("Dosage (e.g., 25mg daily)", text: $dosage)
                }
                
                Section("Notes (Optional)") {
                    TextField("Any notes", text: $notes)
                }
                
                Section("Exercise Considerations") {
                    ForEach(guidance.warnings, id: \.self) { warning in
                        HStack(alignment: .top, spacing: 8) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundColor(.orange)
                            Text(warning)
                                .font(.caption)
                        }
                    }
                    
                    ForEach(guidance.recommendations, id: \.self) { rec in
                        HStack(alignment: .top, spacing: 8) {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundColor(.green)
                            Text(rec)
                                .font(.caption)
                        }
                    }
                }
            }
            .navigationTitle("Add Medication")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") {
                        saveMedication()
                        dismiss()
                    }
                    .disabled(medicationName.isEmpty)
                }
            }
        }
    }
    
    private func saveMedication() {
        let medication = UserMedication(
            type: selectedType,
            name: medicationName,
            dosage: dosage.isEmpty ? nil : dosage,
            notes: notes.isEmpty ? nil : notes
        )
        viewModel.addMedication(medication)
    }
}

#Preview {
    HealthDataView()
        .environmentObject(AppViewModel())
}
