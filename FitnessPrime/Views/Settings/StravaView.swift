import SwiftUI

/// Connect Strava and choose whether finished strength workouts are posted.
struct StravaView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var viewModel: AppViewModel
    @ObservedObject private var strava = StravaService.shared

    @State private var clientId = ""
    @State private var clientSecret = ""
    @State private var showDisconnect = false

    var body: some View {
        NavigationStack {
            Form {
                if strava.isConnected {
                    connectedSections
                } else {
                    setupSections
                }

                if let message = strava.message {
                    Section {
                        Text(message)
                            .font(.subheadline)
                            .foregroundColor(AppTheme.textSecondary)
                    }
                }
            }
            .navigationTitle("Strava")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .onAppear {
                clientId = strava.clientId
                clientSecret = strava.clientSecret
            }
            .confirmationDialog("Disconnect Strava?", isPresented: $showDisconnect, titleVisibility: .visible) {
                Button("Disconnect", role: .destructive) { strava.disconnect() }
                Button("Cancel", role: .cancel) { }
            } message: {
                Text("Workouts already posted stay on Strava.")
            }
        }
    }

    // MARK: Not connected

    @ViewBuilder
    private var setupSections: some View {
        Section {
            step(1, "On strava.com, sign in and open Settings, then My API Application.")
            step(2, "Create an application. Any name and website will do. Set Authorization Callback Domain to: localhost")
            step(3, "Copy the Client ID and Client Secret it shows you into the boxes below.")
            if let url = URL(string: "https://www.strava.com/settings/api") {
                Link("Open strava.com/settings/api", destination: url)
            }
        } header: {
            Text("One-time setup")
        } footer: {
            Text("Strava makes every app register this way. It takes about two minutes and is free.")
        }

        Section("Your Strava application") {
            TextField("Client ID", text: $clientId)
                .keyboardType(.numberPad)
            SecureField("Client Secret", text: $clientSecret)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
        }

        Section {
            Button {
                strava.clientId = clientId
                strava.clientSecret = clientSecret
                Task { await strava.connect() }
            } label: {
                HStack {
                    Text("Connect to Strava")
                    Spacer()
                    if strava.isBusy { SwiftUI.ProgressView() }
                }
            }
            .disabled(clientId.trimmingCharacters(in: .whitespaces).isEmpty
                      || clientSecret.trimmingCharacters(in: .whitespaces).isEmpty || strava.isBusy)
        } footer: {
            Text("Strava's sign-in page opens next. Leave \"Upload your activities\" ticked.")
        }
    }

    private func step(_ number: Int, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Text("\(number)")
                .font(.caption.weight(.bold))
                .foregroundColor(.white)
                .frame(width: 22, height: 22)
                .background(AppTheme.primaryNavy)
                .clipShape(Circle())
            Text(text)
                .font(.subheadline)
                .foregroundColor(AppTheme.textPrimary)
        }
    }

    // MARK: Connected

    private var lastWorkout: Workout? {
        viewModel.workoutHistory.last { $0.completed }
    }

    @ViewBuilder
    private var connectedSections: some View {
        Section {
            HStack {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundColor(AppTheme.success)
                Text(strava.athleteName.map { "Connected as \($0)" } ?? "Connected")
            }
            if let last = strava.lastUpload {
                Text("Last posted \(last.formatted(date: .abbreviated, time: .shortened))")
                    .font(.subheadline)
                    .foregroundColor(AppTheme.textSecondary)
            }
        }

        Section {
            Toggle("Post strength workouts automatically", isOn: $strava.autoUpload)
                .tint(AppTheme.accentAmber)
        } footer: {
            Text("Each finished strength workout is posted as a Weight Training activity with its exercises, sets and weights. Who can see it follows your default activity privacy in Strava. Runs are not posted from here; your watch or the Strava app already records those.")
        }

        if let workout = lastWorkout {
            Section {
                Button {
                    Task { await viewModel.postToStrava(workout) }
                } label: {
                    HStack {
                        Text("Post my last workout now")
                        Spacer()
                        if strava.isBusy { SwiftUI.ProgressView() }
                    }
                }
                .disabled(strava.isBusy)
            } footer: {
                Text("\(viewModel.stravaTitle(for: workout)), \((workout.completedAt ?? workout.date).formatted(date: .abbreviated, time: .shortened))")
            }
        }

        Section {
            Button("Disconnect", role: .destructive) { showDisconnect = true }
        }
    }
}
