import SwiftUI

/// Connect Oura Ring (API v2 via OAuth2) to pull Readiness, Sleep, HRV, RHR, and Activity.
struct OuraView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var oura = OuraService.shared

    @State private var clientId = ""
    @State private var clientSecret = ""
    @State private var showDisconnect = false

    var body: some View {
        NavigationStack {
            Form {
                if oura.isConnected {
                    connectedSections
                } else {
                    setupSections
                }

                if let message = oura.message {
                    Section {
                        Text(message)
                            .font(.subheadline)
                            .foregroundColor(AppTheme.textSecondary)
                    }
                }
            }
            .navigationTitle("Oura Ring")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .onAppear {
                clientId = oura.clientId
                clientSecret = oura.clientSecret
            }
            .confirmationDialog("Disconnect Oura Ring?", isPresented: $showDisconnect, titleVisibility: .visible) {
                Button("Disconnect", role: .destructive) { oura.disconnect() }
                Button("Cancel", role: .cancel) { }
            } message: {
                Text("Your Oura account stays untouched; Fitness Prime will stop reading your ring data.")
            }
        }
    }

    // MARK: Not connected

    @ViewBuilder
    private var setupSections: some View {
        Section {
            step(1, "Sign in to cloud.ouraring.com and open OAuth Applications.")
            step(2, "Create a new application. Set Redirect URI to: \(OuraService.redirectURI)")
            step(3, "Copy the Client ID and Client Secret into the boxes below.")
            if let url = URL(string: "https://cloud.ouraring.com/oauth/applications") {
                Link("Open Oura Developer Portal", destination: url)
            }
        } header: {
            Text("One-time OAuth setup")
        } footer: {
            Text("Oura API v2 requires OAuth2 (personal access tokens are deprecated). Credentials stay encrypted in your iPhone Keychain.")
        }

        Section("Your Oura application") {
            TextField("Client ID", text: $clientId)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
            SecureField("Client Secret", text: $clientSecret)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
        }

        Section {
            Button {
                oura.clientId = clientId
                oura.clientSecret = clientSecret
                Task { await oura.connect() }
            } label: {
                HStack {
                    Text("Connect to Oura")
                    Spacer()
                    if oura.isBusy { SwiftUI.ProgressView() }
                }
            }
            .disabled(
                clientId.trimmingCharacters(in: .whitespaces).isEmpty
                    || clientSecret.trimmingCharacters(in: .whitespaces).isEmpty
                    || oura.isBusy
            )
        } footer: {
            Text("Reads Readiness, Sleep (with HRV and resting HR), Activity, and Workouts. Oura does not provide rep or load data.")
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

    @ViewBuilder
    private var connectedSections: some View {
        Section {
            HStack {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundColor(AppTheme.success)
                Text("Connected to Oura Ring")
            }
            if let last = oura.lastSyncDate {
                Text("Last synced \(last.formatted(date: .abbreviated, time: .shortened))")
                    .font(.subheadline)
                    .foregroundColor(AppTheme.textSecondary)
            }
        }

        if let snap = oura.latestSnapshot, snap.hasAnyMetric {
            Section("Latest Ring Summary\(snap.day.map { " (\($0))" } ?? "")") {
                if let readiness = snap.readinessScore {
                    metricRow("Readiness Score", "\(readiness) / 100")
                }
                if let sleep = snap.sleepScore {
                    metricRow("Sleep Score", "\(sleep) / 100")
                }
                if let activity = snap.activityScore {
                    metricRow("Activity Score", "\(activity) / 100")
                }
                if let hrv = snap.averageHRV {
                    metricRow("Nightly Avg HRV", "\(Int(hrv.rounded())) ms")
                }
                if let rhr = snap.lowestHeartRate {
                    metricRow("Lowest Resting HR", "\(Int(rhr.rounded())) bpm")
                }
                if let hours = snap.sleepHours {
                    metricRow("Total Sleep", String(format: "%.1f hrs", hours))
                }
                if let temp = snap.temperatureDeviation {
                    metricRow("Temp Deviation", String(format: "%+.1f °C", temp))
                }
            }
        }

        Section {
            Toggle("Use Oura in daily readiness", isOn: $oura.useInReadiness)
                .tint(AppTheme.accentAmber)
        } footer: {
            Text("Blends your Oura Readiness score, sleep, HRV, resting HR, and temperature deviation into today's workout intensity.")
        }

        Section {
            Button {
                Task { await oura.fetchAllData() }
            } label: {
                HStack {
                    Text("Sync Oura now")
                    Spacer()
                    if oura.isBusy { SwiftUI.ProgressView() }
                }
            }
            .disabled(oura.isBusy)
        }

        Section {
            Button("Disconnect", role: .destructive) { showDisconnect = true }
        }
    }

    private func metricRow(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label)
            Spacer()
            Text(value)
                .fontWeight(.semibold)
                .foregroundColor(AppTheme.primaryNavy)
        }
    }
}
