import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var viewModel: AppViewModel
    @State private var showResetConfirmation = false
    @State private var showEditProfile = false
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    // Header
                    SettingsHeader()
                    
                    // Profile Card
                    ProfileCard(onEdit: { showEditProfile = true })
                    
                    // Connected Apps
                    ConnectedAppsSection()
                    
                    // Preferences
                    PreferencesSection()
                    
                    // About
                    AboutSection()
                    
                    // Reset Button
                    ResetSection(onReset: { showResetConfirmation = true })
                    
                    Spacer(minLength: 100)
                }
                .padding(.top)
            }
            .background(AppTheme.surfaceLight)
            .navigationBarHidden(true)
            .alert("Reset All Data?", isPresented: $showResetConfirmation) {
                Button("Cancel", role: .cancel) { }
                Button("Reset", role: .destructive) {
                    viewModel.resetAllData()
                }
            } message: {
                Text("This will delete all your workouts, progress, and achievements. This action cannot be undone.")
            }
            .sheet(isPresented: $showEditProfile) {
                EditProfileSheet()
            }
        }
    }
}

// MARK: - Settings Header
struct SettingsHeader: View {
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("Settings")
                    .font(.title)
                    .fontWeight(.bold)
                    .foregroundColor(AppTheme.textPrimary)
                
                Text("Manage your account")
                    .font(.subheadline)
                    .foregroundColor(AppTheme.textSecondary)
            }
            
            Spacer()
            
            Image(systemName: "gearshape.fill")
                .font(.system(size: 32))
                .foregroundColor(AppTheme.primaryNavy)
        }
        .padding(.horizontal)
    }
}

// MARK: - Profile Card
struct ProfileCard: View {
    @EnvironmentObject var viewModel: AppViewModel
    let onEdit: () -> Void
    
    var body: some View {
        VStack(spacing: 16) {
            HStack(spacing: 16) {
                // Avatar
                ZStack {
                    Circle()
                        .fill(AppTheme.primaryGradient)
                        .frame(width: 70, height: 70)
                    
                    Text(viewModel.profile.name.prefix(1).uppercased())
                        .font(.title)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                }
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(viewModel.profile.name)
                        .font(.title3)
                        .fontWeight(.bold)
                        .foregroundColor(AppTheme.textPrimary)
                    
                    Text("Level \(viewModel.stats.level) · \(viewModel.profile.fitnessLevel.rawValue)")
                        .font(.subheadline)
                        .foregroundColor(AppTheme.textSecondary)
                }
                
                Spacer()
                
                Button(action: onEdit) {
                    Image(systemName: "pencil")
                        .font(.title3)
                        .foregroundColor(AppTheme.accentAmber)
                        .padding(10)
                        .background(AppTheme.accentAmber.opacity(0.15))
                        .clipShape(Circle())
                }
            }
            
            Divider()
            
            // Quick Info
            HStack(spacing: 24) {
                ProfileInfoItem(label: "Age", value: "\(viewModel.profile.age)")
                ProfileInfoItem(label: "Weight", value: "\(Int(viewModel.profile.weight)) lbs")
                ProfileInfoItem(label: "Location", value: viewModel.profile.location.rawValue)
            }
        }
        .cardStyle()
        .padding(.horizontal)
    }
}

struct ProfileInfoItem: View {
    let label: String
    let value: String
    
    var body: some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.headline)
                .foregroundColor(AppTheme.textPrimary)
            
            Text(label)
                .font(.caption)
                .foregroundColor(AppTheme.textSecondary)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Connected Apps Section
struct ConnectedAppsSection: View {
    @EnvironmentObject var viewModel: AppViewModel
    @ObservedObject private var strava = StravaService.shared
    @ObservedObject private var oura = OuraService.shared
    @State private var showStrava = false
    @State private var showOura = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Connected Apps")
                .font(.headline)
                .foregroundColor(AppTheme.textPrimary)
                .padding(.horizontal)
            
            VStack(spacing: 0) {
                ForEach(viewModel.connectedApps) { app in
                    if app.id == "strava" {
                        stravaRow(app)
                    } else if app.id == "oura" {
                        ouraRow(app)
                    } else {
                        ConnectedAppRow(app: app)
                    }
                    
                    if app.id != viewModel.connectedApps.last?.id {
                        Divider()
                            .padding(.leading, 56)
                    }
                }
            }
            .background(Color.white)
            .cornerRadius(AppTheme.cornerRadiusMedium)
            .shadow(color: AppTheme.cardShadow, radius: 4, x: 0, y: 2)
            .padding(.horizontal)
        }
        .sheet(isPresented: $showStrava) {
            StravaView()
        }
        .sheet(isPresented: $showOura) {
            OuraView()
        }
    }

    /// Oura Ring API v2 connection with its own setup & sync screen.
    private func ouraRow(_ app: ConnectedApp) -> some View {
        Button {
            showOura = true
        } label: {
            HStack(spacing: 12) {
                Image(systemName: app.icon)
                    .font(.title2)
                    .foregroundColor(app.color)
                    .frame(width: 40)

                VStack(alignment: .leading, spacing: 2) {
                    Text(app.name)
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(AppTheme.textPrimary)
                    Text(oura.isConnected
                         ? (oura.latestSnapshot?.readinessScore.map { "Readiness \($0) · Syncing via OAuth" } ?? "Connected via OAuth")
                         : "Sync Readiness, Sleep & HRV")
                        .font(.caption)
                        .foregroundColor(AppTheme.textSecondary)
                }

                Spacer()

                if oura.isConnected {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(AppTheme.success)
                } else {
                    Text("Set up")
                        .font(.caption)
                        .fontWeight(.medium)
                        .foregroundColor(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(AppTheme.accentAmber)
                        .cornerRadius(12)
                }
            }
            .padding()
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    /// Strava is a real connection with its own screen.
    private func stravaRow(_ app: ConnectedApp) -> some View {
        Button {
            showStrava = true
        } label: {
            HStack(spacing: 12) {
                Image(systemName: app.icon)
                    .font(.title2)
                    .foregroundColor(app.color)
                    .frame(width: 40)

                VStack(alignment: .leading, spacing: 2) {
                    Text(app.name)
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(AppTheme.textPrimary)
                    Text(strava.isConnected
                         ? (strava.autoUpload ? "Posting strength workouts" : "Connected, posting is off")
                         : "Post your strength workouts")
                        .font(.caption)
                        .foregroundColor(AppTheme.textSecondary)
                }

                Spacer()

                if strava.isConnected {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(AppTheme.success)
                } else {
                    Text("Set up")
                        .font(.caption)
                        .fontWeight(.medium)
                        .foregroundColor(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(AppTheme.accentAmber)
                        .cornerRadius(12)
                }
            }
            .padding()
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

struct ConnectedAppRow: View {
    @EnvironmentObject var viewModel: AppViewModel
    let app: ConnectedApp
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: app.icon)
                .font(.title2)
                .foregroundColor(app.color)
                .frame(width: 40)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(app.name)
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(AppTheme.textPrimary)
                
                if app.isConnected, let lastSync = app.lastSync {
                    Text("Last synced: \(lastSync, style: .relative) ago")
                        .font(.caption)
                        .foregroundColor(AppTheme.textSecondary)
                }
            }
            
            Spacer()
            
            if viewModel.isSyncing && viewModel.syncingAppId == app.id {
                ProgressView()
                    .scaleEffect(0.8)
            } else if app.isConnected {
                Button(action: {
                    viewModel.disconnectApp(app.id)
                }) {
                    Text("Disconnect")
                        .font(.caption)
                        .foregroundColor(.red)
                }
            } else {
                Button(action: {
                    viewModel.syncApp(app.id)
                }) {
                    Text("Connect")
                        .font(.caption)
                        .fontWeight(.medium)
                        .foregroundColor(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(AppTheme.accentAmber)
                        .cornerRadius(12)
                }
            }
        }
        .padding()
    }
}

// MARK: - Preferences Section
struct PreferencesSection: View {
    @EnvironmentObject var viewModel: AppViewModel
    @State private var showLocationPicker = false
    @State private var showDaysPicker = false
    @State private var showLevelPicker = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Preferences")
                .font(.headline)
                .foregroundColor(AppTheme.textPrimary)
                .padding(.horizontal)
            
            VStack(spacing: 0) {
                Button(action: { showLocationPicker = true }) {
                    PreferenceRow(
                        icon: "house.fill",
                        iconColor: .blue,
                        title: "Workout Location",
                        value: viewModel.profile.location.rawValue
                    )
                }
                .buttonStyle(.plain)
                
                Divider().padding(.leading, 56)
                
                Button(action: { showDaysPicker = true }) {
                    PreferenceRow(
                        icon: "calendar",
                        iconColor: .green,
                        title: "Workout Days",
                        value: "\(viewModel.profile.workoutDays.count) days/week"
                    )
                }
                .buttonStyle(.plain)
                
                Divider().padding(.leading, 56)
                
                Button(action: { showLevelPicker = true }) {
                    PreferenceRow(
                        icon: "figure.walk",
                        iconColor: .orange,
                        title: "Fitness Level",
                        value: viewModel.profile.fitnessLevel.rawValue
                    )
                }
                .buttonStyle(.plain)
            }
            .background(Color.white)
            .cornerRadius(AppTheme.cornerRadiusMedium)
            .shadow(color: AppTheme.cardShadow, radius: 4, x: 0, y: 2)
            .padding(.horizontal)
        }
        .sheet(isPresented: $showLocationPicker) {
            LocationPickerSheetSettings(selectedLocation: Binding(
                get: { viewModel.profile.location },
                set: { viewModel.changeLocation(to: $0) }
            ))
        }
        .sheet(isPresented: $showDaysPicker) {
            WorkoutDaysPickerSheet()
        }
        .sheet(isPresented: $showLevelPicker) {
            FitnessLevelPickerSheet()
        }
    }
}

// MARK: - Workout Days Picker
struct WorkoutDaysPickerSheet: View {
    @EnvironmentObject var viewModel: AppViewModel
    @Environment(\.dismiss) var dismiss
    @State private var selectedDays: Set<Weekday> = []
    
    var body: some View {
        NavigationStack {
            List {
                Section("Select Your Workout Days") {
                    ForEach(Weekday.allCases, id: \.self) { day in
                        Button(action: {
                            if selectedDays.contains(day) {
                                selectedDays.remove(day)
                            } else {
                                selectedDays.insert(day)
                            }
                        }) {
                            HStack {
                                Text(day.rawValue.capitalized)
                                    .foregroundColor(AppTheme.textPrimary)
                                Spacer()
                                if selectedDays.contains(day) {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundColor(AppTheme.accentAmber)
                                } else {
                                    Image(systemName: "circle")
                                        .foregroundColor(AppTheme.textSecondary.opacity(0.5))
                                }
                            }
                        }
                    }
                }
                
                Section {
                    Text("Recommended: 2-3 days per week for optimal recovery")
                        .font(.caption)
                        .foregroundColor(AppTheme.textSecondary)
                }
            }
            .navigationTitle("Workout Days")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        viewModel.profile.workoutDays = selectedDays
                        viewModel.saveData()
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
            .onAppear {
                selectedDays = viewModel.profile.workoutDays
            }
        }
    }
}

// MARK: - Fitness Level Picker
struct FitnessLevelPickerSheet: View {
    @EnvironmentObject var viewModel: AppViewModel
    @Environment(\.dismiss) var dismiss
    @State private var selectedLevel: FitnessLevel = .beginner
    
    var body: some View {
        NavigationStack {
            List {
                ForEach(FitnessLevel.allCases, id: \.self) { level in
                    Button(action: {
                        selectedLevel = level
                    }) {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(level.rawValue)
                                    .font(.subheadline)
                                    .fontWeight(.medium)
                                    .foregroundColor(AppTheme.textPrimary)
                                Text(level.description)
                                    .font(.caption)
                                    .foregroundColor(AppTheme.textSecondary)
                            }
                            Spacer()
                            if selectedLevel == level {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundColor(AppTheme.accentAmber)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Fitness Level")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        viewModel.profile.fitnessLevel = selectedLevel
                        viewModel.saveData()
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
            .onAppear {
                selectedLevel = viewModel.profile.fitnessLevel
            }
        }
    }
}

struct PreferenceRow: View {
    let icon: String
    let iconColor: Color
    let title: String
    let value: String
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundColor(iconColor)
                .frame(width: 40)
            
            Text(title)
                .font(.subheadline)
                .foregroundColor(AppTheme.textPrimary)
            
            Spacer()
            
            Text(value)
                .font(.subheadline)
                .foregroundColor(AppTheme.textSecondary)
            
            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundColor(AppTheme.textSecondary)
        }
        .padding()
    }
}

// MARK: - About Section
struct AboutSection: View {
    @State private var showTOS = false
    @State private var showPrivacy = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("About")
                .font(.headline)
                .foregroundColor(AppTheme.textPrimary)
                .padding(.horizontal)
            
            VStack(spacing: 0) {
                AboutRow(icon: "info.circle", title: "Version", value: "2026 v1")
                
                Divider().padding(.leading, 56)
                
                Button(action: { showTOS = true }) {
                    AboutRow(icon: "doc.text", title: "Terms of Service", value: nil)
                }
                .buttonStyle(.plain)
                
                Divider().padding(.leading, 56)
                
                Button(action: { showPrivacy = true }) {
                    AboutRow(icon: "hand.raised", title: "Privacy Policy", value: nil)
                }
                .buttonStyle(.plain)
                
                Divider().padding(.leading, 56)
                
                Button(action: {
                    // Open email to support
                    if let url = URL(string: "mailto:mike@fitnessprime.app?subject=FITNESS%20PRIME%20Support") {
                        UIApplication.shared.open(url)
                    }
                }) {
                    AboutRow(icon: "envelope", title: "Contact Support", value: nil)
                }
                .buttonStyle(.plain)
            }
            .background(Color.white)
            .cornerRadius(AppTheme.cornerRadiusMedium)
            .shadow(color: AppTheme.cardShadow, radius: 4, x: 0, y: 2)
            .padding(.horizontal)
        }
        .sheet(isPresented: $showTOS) {
            TermsOfServiceView()
        }
        .sheet(isPresented: $showPrivacy) {
            PrivacyPolicyView()
        }
    }
}

// MARK: - Terms of Service View
struct TermsOfServiceView: View {
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Terms of Service")
                        .font(.title2)
                        .fontWeight(.bold)
                    
                    Text("Last updated: January 2026")
                        .font(.caption)
                        .foregroundColor(AppTheme.textSecondary)
                    
                    Group {
                        SectionHeader("1. Acceptance of Terms")
                        Text("By using FITNESS PRIME, you agree to these terms. This app is designed for fitness guidance and is not a substitute for professional medical advice.")
                        
                        SectionHeader("2. Health Disclaimer")
                        Text("FITNESS PRIME provides general fitness information for men over 50. Always consult your physician before starting any exercise program. The app's recommendations are based on the information you provide and should be adapted to your individual health conditions.")
                        
                        SectionHeader("3. Medication Awareness")
                        Text("If you take medications that affect heart rate (beta blockers, etc.), blood pressure, or have other medical conditions, adjust workout intensity accordingly. The app provides general guidance but cannot account for all individual medical situations.")
                        
                        SectionHeader("4. User Responsibility")
                        Text("You are responsible for using proper form, appropriate weights, and listening to your body. Stop exercising immediately if you experience pain, dizziness, or shortness of breath.")
                        
                        SectionHeader("5. Data Usage")
                        Text("Your health and workout data is stored locally on your device. When iCloud sync is enabled, data is stored in your personal iCloud account. We do not sell or share your personal information.")
                        
                        SectionHeader("6. Limitation of Liability")
                        Text("FITNESS PRIME is provided 'as is' without warranties. We are not liable for any injuries, health issues, or damages arising from use of this app.")
                    }
                    .font(.subheadline)
                    .foregroundColor(AppTheme.textPrimary)
                }
                .padding()
            }
            .navigationTitle("Terms of Service")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

// MARK: - Privacy Policy View
struct PrivacyPolicyView: View {
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Privacy Policy")
                        .font(.title2)
                        .fontWeight(.bold)
                    
                    Text("Last updated: January 2026")
                        .font(.caption)
                        .foregroundColor(AppTheme.textSecondary)
                    
                    Group {
                        SectionHeader("Data Collection")
                        Text("FITNESS PRIME collects personal information you provide during onboarding including: name, age, weight, height, fitness level, goals, and equipment availability. If you enable Apple Health integration, we read sleep, heart rate, HRV, and workout data.")
                        
                        SectionHeader("Data Storage")
                        Text("All data is stored locally on your device using iOS UserDefaults. When iCloud sync is enabled, your data is stored in your personal iCloud account using CloudKit. Your data is never stored on our servers.")
                        
                        SectionHeader("Data Sharing")
                        Text("We do not sell, rent, or share your personal information with third parties. Your health data stays on your device and in your personal iCloud account.")
                        
                        SectionHeader("Apple Health")
                        Text("When you connect Apple Health, we read data to personalize your workout recommendations. Completed workouts can be written back to Apple Health. You can revoke access at any time in iOS Settings.")
                        
                        SectionHeader("Analytics")
                        Text("FITNESS PRIME does not use third-party analytics or tracking services. We don't collect usage statistics or behavioral data.")
                        
                        SectionHeader("Your Rights")
                        Text("You can delete all your data at any time using the 'Reset All Data' option in Settings. This removes all locally stored data. To remove iCloud data, disable iCloud sync before resetting.")
                        
                        SectionHeader("Contact")
                        Text("For privacy questions, contact: mike@fitnessprime.app")
                    }
                    .font(.subheadline)
                    .foregroundColor(AppTheme.textPrimary)
                }
                .padding()
            }
            .navigationTitle("Privacy Policy")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

struct SectionHeader: View {
    let text: String
    
    init(_ text: String) {
        self.text = text
    }
    
    var body: some View {
        Text(text)
            .font(.subheadline)
            .fontWeight(.semibold)
            .foregroundColor(AppTheme.primaryNavy)
            .padding(.top, 8)
    }
}

struct AboutRow: View {
    let icon: String
    let title: String
    let value: String?
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundColor(AppTheme.textSecondary)
                .frame(width: 40)
            
            Text(title)
                .font(.subheadline)
                .foregroundColor(AppTheme.textPrimary)
            
            Spacer()
            
            if let value = value {
                Text(value)
                    .font(.subheadline)
                    .foregroundColor(AppTheme.textSecondary)
            } else {
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundColor(AppTheme.textSecondary)
            }
        }
        .padding()
    }
}

// MARK: - Reset Section
struct ResetSection: View {
    let onReset: () -> Void
    
    var body: some View {
        Button(action: onReset) {
            HStack {
                Image(systemName: "arrow.counterclockwise")
                Text("Reset All Data")
            }
            .font(.subheadline)
            .foregroundColor(.red)
            .frame(maxWidth: .infinity)
            .padding()
            .background(Color.white)
            .cornerRadius(AppTheme.cornerRadiusMedium)
            .shadow(color: AppTheme.cardShadow, radius: 4, x: 0, y: 2)
        }
        .padding(.horizontal)
    }
}

// MARK: - Edit Profile Sheet
struct EditProfileSheet: View {
    @EnvironmentObject var viewModel: AppViewModel
    @Environment(\.dismiss) var dismiss
    
    @State private var name: String = ""
    @State private var age: Int = 50
    @State private var weight: Double = 180
    @State private var fitnessLevel: FitnessLevel = .beginner
    @State private var location: WorkoutLocation = .kring
    @State private var showLocationPicker = false
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Personal Info") {
                    TextField("Name", text: $name)
                    
                    Stepper("Age: \(age)", value: $age, in: 50...90)
                    
                    HStack {
                        Text("Weight")
                        Spacer()
                        Text("\(Int(weight)) lbs")
                            .foregroundColor(AppTheme.textSecondary)
                    }
                    Slider(value: $weight, in: 100...350, step: 5)
                }
                
                Section("Fitness") {
                    Picker("Fitness Level", selection: $fitnessLevel) {
                        ForEach(FitnessLevel.allCases, id: \.self) { level in
                            Text(level.rawValue).tag(level)
                        }
                    }
                    
                    Button(action: { showLocationPicker = true }) {
                        HStack {
                            Text("Current Location")
                            Spacer()
                            HStack(spacing: 4) {
                                Image(systemName: location.icon)
                                Text(location.rawValue)
                            }
                            .foregroundColor(AppTheme.textSecondary)
                            Image(systemName: "chevron.right")
                                .font(.caption)
                                .foregroundColor(AppTheme.textSecondary)
                        }
                    }
                    .foregroundColor(AppTheme.textPrimary)
                }
                
                Section("Location Equipment") {
                    Text("Tap the location badge on the dashboard to change location and customize equipment for each of your locations.")
                        .font(.caption)
                        .foregroundColor(AppTheme.textSecondary)
                }
            }
            .navigationTitle("Edit Profile")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") {
                        saveChanges()
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
            .onAppear {
                loadCurrentValues()
            }
            .sheet(isPresented: $showLocationPicker) {
                LocationPickerSheetSettings(selectedLocation: $location)
            }
        }
    }
    
    private func loadCurrentValues() {
        name = viewModel.profile.name
        age = viewModel.profile.age
        weight = viewModel.profile.weight
        fitnessLevel = viewModel.profile.fitnessLevel
        location = viewModel.profile.location
    }
    
    private func saveChanges() {
        viewModel.profile.name = name
        viewModel.profile.age = age
        viewModel.profile.weight = weight
        viewModel.profile.fitnessLevel = fitnessLevel
        viewModel.profile.location = location
        viewModel.saveData()
    }
}

// MARK: - Location Picker for Settings
struct LocationPickerSheetSettings: View {
    @Environment(\.dismiss) var dismiss
    @Binding var selectedLocation: WorkoutLocation
    
    var body: some View {
        NavigationStack {
            List {
                Section("Your Homes") {
                    ForEach(WorkoutLocation.allCases.filter { $0.isHome }) { loc in
                        Button(action: {
                            selectedLocation = loc
                            dismiss()
                        }) {
                            HStack {
                                Image(systemName: loc.icon)
                                    .foregroundColor(selectedLocation == loc ? AppTheme.accentAmber : AppTheme.textSecondary)
                                Text(loc.rawValue)
                                    .foregroundColor(AppTheme.textPrimary)
                                Spacer()
                                if selectedLocation == loc {
                                    Image(systemName: "checkmark")
                                        .foregroundColor(AppTheme.accentAmber)
                                }
                            }
                        }
                    }
                }
                
                Section("Traveling") {
                    ForEach(WorkoutLocation.allCases.filter { $0.isHotel }) { loc in
                        Button(action: {
                            selectedLocation = loc
                            dismiss()
                        }) {
                            HStack {
                                Image(systemName: loc.icon)
                                    .foregroundColor(selectedLocation == loc ? AppTheme.accentAmber : AppTheme.textSecondary)
                                VStack(alignment: .leading) {
                                    Text(loc.rawValue)
                                        .foregroundColor(AppTheme.textPrimary)
                                    Text(loc == .hotelWithGym ? "Treadmill, bike, dumbbells, cables" : "Bodyweight only")
                                        .font(.caption)
                                        .foregroundColor(AppTheme.textSecondary)
                                }
                                Spacer()
                                if selectedLocation == loc {
                                    Image(systemName: "checkmark")
                                        .foregroundColor(AppTheme.accentAmber)
                                }
                            }
                        }
                    }
                }
                
                Section("Other") {
                    Button(action: {
                        selectedLocation = .gym
                        dismiss()
                    }) {
                        HStack {
                            Image(systemName: WorkoutLocation.gym.icon)
                                .foregroundColor(selectedLocation == .gym ? AppTheme.accentAmber : AppTheme.textSecondary)
                            VStack(alignment: .leading) {
                                Text("Full Gym")
                                    .foregroundColor(AppTheme.textPrimary)
                                Text("All equipment available")
                                    .font(.caption)
                                    .foregroundColor(AppTheme.textSecondary)
                            }
                            Spacer()
                            if selectedLocation == .gym {
                                Image(systemName: "checkmark")
                                    .foregroundColor(AppTheme.accentAmber)
                            }
                        }
                    }

                    Button(action: {
                        selectedLocation = .outdoors
                        dismiss()
                    }) {
                        HStack {
                            Image(systemName: WorkoutLocation.outdoors.icon)
                                .foregroundColor(selectedLocation == .outdoors ? AppTheme.accentAmber : AppTheme.textSecondary)
                            VStack(alignment: .leading) {
                                Text(WorkoutLocation.outdoors.rawValue)
                                    .foregroundColor(AppTheme.textPrimary)
                                Text("Park, track or trail")
                                    .font(.caption)
                                    .foregroundColor(AppTheme.textSecondary)
                            }
                            Spacer()
                            if selectedLocation == .outdoors {
                                Image(systemName: "checkmark")
                                    .foregroundColor(AppTheme.accentAmber)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Select Location")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }
}

#Preview {
    SettingsView()
        .environmentObject(AppViewModel())
}
