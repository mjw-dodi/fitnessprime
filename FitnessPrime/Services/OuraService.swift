import Foundation
import AuthenticationServices
import Security
import UIKit

// MARK: - Oura Snapshot

struct OuraWorkout: Codable, Equatable, Identifiable {
    let id: String
    let activity: String
    let day: String
    let calories: Double?
    let distance: Double?
    let intensity: String?
    let startDatetime: String?
    let endDatetime: String?

    var displayName: String {
        activity.replacingOccurrences(of: "_", with: " ").capitalized
    }
}

struct OuraSnapshot: Codable, Equatable {
    let fetchedAt: Date
    var day: String?

    // Daily Readiness (/v2/usercollection/daily_readiness)
    var readinessScore: Int?
    var temperatureDeviation: Double?
    var hrvBalanceContributor: Int?
    var recoveryIndexContributor: Int?

    // Daily Sleep + Detailed Sleep (/v2/usercollection/daily_sleep & /sleep)
    var sleepScore: Int?
    var sleepHours: Double?
    var deepSleepMinutes: Double?
    var remSleepMinutes: Double?
    var lightSleepMinutes: Double?
    var awakeMinutes: Double?
    var sleepEfficiency: Int?
    var averageHRV: Double?
    var lowestHeartRate: Double?

    // Daily Activity (/v2/usercollection/daily_activity)
    var activityScore: Int?
    var steps: Int?
    var activeCalories: Int?

    // Recent Workouts (/v2/usercollection/workout)
    var recentWorkouts: [OuraWorkout] = []

    var hasAnyMetric: Bool {
        readinessScore != nil || sleepScore != nil || activityScore != nil
            || averageHRV != nil || lowestHeartRate != nil || sleepHours != nil
    }

    var isFromToday: Bool {
        guard let day else { return false }
        return day == Self.dayString(for: Date())
    }

    static func dayString(for date: Date) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        let comps = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", comps.year ?? 0, comps.month ?? 0, comps.day ?? 0)
    }
}

// MARK: - Oura API v2 Service

/// Connects to Oura API v2 via OAuth2 (personal access tokens are deprecated)
/// and pulls Readiness, Sleep (including HRV/RHR/stages), Activity, and Workouts.
@MainActor
final class OuraService: NSObject, ObservableObject {
    static let shared = OuraService()

    /// Register this exact Redirect URI in your Oura OAuth application at
    /// https://cloud.ouraring.com/oauth/applications.
    static let redirectURI = "fitnessprime://oura-callback"
    private static let callbackScheme = "fitnessprime"

    @Published private(set) var isConnected = false
    @Published private(set) var isBusy = false
    @Published private(set) var lastSyncDate: Date?
    @Published private(set) var latestSnapshot: OuraSnapshot?
    var todaysSnapshot: OuraSnapshot? {
        latestSnapshot?.isFromToday == true ? latestSnapshot : nil
    }
    @Published var message: String?
    @Published var useInReadiness: Bool {
        didSet { UserDefaults.standard.set(useInReadiness, forKey: Keys.useInReadiness) }
    }

    private enum Keys {
        static let clientId = "fitnessprime.oura.clientId"
        static let useInReadiness = "fitnessprime.oura.useInReadiness"
        static let lastSync = "fitnessprime.oura.lastSync"
        static let snapshot = "fitnessprime.oura.snapshot"
        static let secretAccount = "clientSecret"
        static let tokenAccount = "tokens"
    }

    private struct Tokens: Codable {
        var accessToken: String
        var refreshToken: String
        var expiresAt: Date
    }

    private var tokens: Tokens?
    private var session: ASWebAuthenticationSession?
    private var authGeneration = 0

    private override init() {
        let defaults = UserDefaults.standard
        useInReadiness = defaults.object(forKey: Keys.useInReadiness) as? Bool ?? true
        lastSyncDate = defaults.object(forKey: Keys.lastSync) as? Date
        if let snapData = defaults.data(forKey: Keys.snapshot),
           let savedSnap = try? JSONDecoder().decode(OuraSnapshot.self, from: snapData) {
            latestSnapshot = savedSnap
        }
        super.init()
        if let data = OuraKeychain.read(Keys.tokenAccount),
           let saved = try? JSONDecoder().decode(Tokens.self, from: data) {
            tokens = saved
            isConnected = true
        }
    }

    // MARK: Credentials

    var clientId: String {
        get { UserDefaults.standard.string(forKey: Keys.clientId) ?? "" }
        set { UserDefaults.standard.set(newValue.trimmingCharacters(in: .whitespacesAndNewlines), forKey: Keys.clientId) }
    }

    var clientSecret: String {
        get { OuraKeychain.read(Keys.secretAccount).flatMap { String(data: $0, encoding: .utf8) } ?? "" }
        set {
            let clean = newValue.trimmingCharacters(in: .whitespacesAndNewlines)
            if clean.isEmpty {
                OuraKeychain.delete(Keys.secretAccount)
            } else {
                OuraKeychain.save(Data(clean.utf8), account: Keys.secretAccount)
            }
        }
    }

    var hasCredentials: Bool { !clientId.isEmpty && !clientSecret.isEmpty }

    // MARK: OAuth2 Connect

    func connect() async {
        guard hasCredentials else {
            message = "Enter your Oura Client ID and Client Secret first."
            return
        }
        guard var components = URLComponents(string: "https://cloud.ouraring.com/oauth/authorize") else { return }
        let state = UUID().uuidString
        components.queryItems = [
            URLQueryItem(name: "response_type", value: "code"),
            URLQueryItem(name: "client_id", value: clientId),
            URLQueryItem(name: "redirect_uri", value: Self.redirectURI),
            URLQueryItem(name: "scope", value: "daily personal heartrate workout session"),
            URLQueryItem(name: "state", value: state),
        ]
        guard let url = components.url else { return }

        isBusy = true
        defer { isBusy = false }
        message = nil
        authGeneration &+= 1
        let gen = authGeneration

        do {
            let callback = try await authorize(url)
            let items = URLComponents(url: callback, resolvingAgainstBaseURL: false)?.queryItems ?? []
            if let problem = items.first(where: { $0.name == "error" })?.value {
                message = problem == "access_denied" ? "Oura access was declined." : "Oura said: \(problem)"
                return
            }
            guard items.first(where: { $0.name == "state" })?.value == state else {
                message = "Oura sign-in state mismatch. Please try again."
                return
            }
            guard let code = items.first(where: { $0.name == "code" })?.value else {
                message = "Oura didn't send back a sign-in code."
                return
            }
            try await exchange([
                "grant_type": "authorization_code",
                "code": code,
                "redirect_uri": Self.redirectURI,
            ], expectedGeneration: gen)
            message = "Connected to Oura."
            await fetchAllData()
        } catch let error as ASWebAuthenticationSessionError where error.code == .canceledLogin {
            message = "Sign-in cancelled."
        } catch {
            message = Self.describe(error)
        }
    }

    private func authorize(_ url: URL) async throws -> URL {
        try await withCheckedThrowingContinuation { continuation in
            let authSession = ASWebAuthenticationSession(url: url, callbackURLScheme: Self.callbackScheme) { callback, error in
                if let callback {
                    continuation.resume(returning: callback)
                } else {
                    continuation.resume(throwing: error ?? OuraError.server("No reply from Oura."))
                }
            }
            authSession.presentationContextProvider = self
            authSession.prefersEphemeralWebBrowserSession = false
            self.session = authSession
            if !authSession.start() {
                continuation.resume(throwing: OuraError.server("Couldn't open the Oura sign-in page."))
            }
        }
    }

    func disconnect() {
        authGeneration &+= 1
        tokens = nil
        OuraKeychain.delete(Keys.tokenAccount)
        isConnected = false
        latestSnapshot = nil
        lastSyncDate = nil
        UserDefaults.standard.removeObject(forKey: Keys.snapshot)
        UserDefaults.standard.removeObject(forKey: Keys.lastSync)
        message = "Disconnected from Oura."
    }

    func resetAll() {
        disconnect()
        clientId = ""
        clientSecret = ""
        message = nil
        useInReadiness = true
        UserDefaults.standard.removeObject(forKey: Keys.useInReadiness)
    }

    // MARK: Token Exchange & Refresh

    private struct TokenReply: Decodable {
        let access_token: String
        let refresh_token: String
        let expires_in: Double
    }

    private func exchange(_ extra: [String: String], expectedGeneration: Int) async throws {
        var fields = ["client_id": clientId, "client_secret": clientSecret]
        fields.merge(extra) { $1 }
        let reply: TokenReply = try await postForm("https://api.ouraring.com/oauth/token", fields: fields)
        guard expectedGeneration == authGeneration else { throw OuraError.notConnected }
        let fresh = Tokens(
            accessToken: reply.access_token,
            refreshToken: reply.refresh_token,
            expiresAt: Date().addingTimeInterval(reply.expires_in)
        )
        tokens = fresh
        if let data = try? JSONEncoder().encode(fresh) {
            OuraKeychain.save(data, account: Keys.tokenAccount)
        }
        isConnected = true
    }

    private func validToken(expectedGeneration: Int) async throws -> String {
        guard let current = tokens, expectedGeneration == authGeneration else { throw OuraError.notConnected }
        if current.expiresAt.timeIntervalSinceNow > 120 { return current.accessToken }
        try await exchange([
            "grant_type": "refresh_token",
            "refresh_token": current.refreshToken,
        ], expectedGeneration: expectedGeneration)
        guard let refreshed = tokens, expectedGeneration == authGeneration else { throw OuraError.notConnected }
        return refreshed.accessToken
    }

    // MARK: Data Sync (Oura API v2)

    @discardableResult
    func fetchAllData() async -> OuraSnapshot? {
        guard isConnected else { return nil }
        let gen = authGeneration
        isBusy = true
        defer { isBusy = false }

        do {
            let token = try await validToken(expectedGeneration: gen)
            let now = Date()
            let calendar = Calendar.current
            let startDate = calendar.date(byAdding: .day, value: -7, to: now) ?? now
            let endDate = calendar.date(byAdding: .day, value: 1, to: now) ?? now
            let startStr = Self.dayFormatter.string(from: startDate)
            let endStr = Self.dayFormatter.string(from: endDate)

            async let readinessTask: Result<OuraListResponse<DailyReadinessItem>, Error> = getResult(
                "https://api.ouraring.com/v2/usercollection/daily_readiness",
                query: ["start_date": startStr, "end_date": endStr],
                token: token
            )
            async let dailySleepTask: Result<OuraListResponse<DailySleepItem>, Error> = getResult(
                "https://api.ouraring.com/v2/usercollection/daily_sleep",
                query: ["start_date": startStr, "end_date": endStr],
                token: token
            )
            async let sleepPeriodsTask: Result<OuraListResponse<SleepPeriodItem>, Error> = getResult(
                "https://api.ouraring.com/v2/usercollection/sleep",
                query: ["start_date": startStr, "end_date": endStr],
                token: token
            )
            async let activityTask: Result<OuraListResponse<DailyActivityItem>, Error> = getResult(
                "https://api.ouraring.com/v2/usercollection/daily_activity",
                query: ["start_date": startStr, "end_date": endStr],
                token: token
            )
            async let workoutTask: Result<OuraListResponse<WorkoutItem>, Error> = getResult(
                "https://api.ouraring.com/v2/usercollection/workout",
                query: ["start_date": startStr, "end_date": endStr],
                token: token
            )

            let (readinessRes, dailySleepRes, sleepRes, activityRes, workoutRes) =
                await (readinessTask, dailySleepTask, sleepPeriodsTask, activityTask, workoutTask)

            let readinessResp = try? readinessRes.get()
            let dailySleepResp = try? dailySleepRes.get()
            let sleepResp = try? sleepRes.get()
            let activityResp = try? activityRes.get()
            let workoutResp = try? workoutRes.get()

            if readinessResp == nil && dailySleepResp == nil && sleepResp == nil && activityResp == nil && workoutResp == nil {
                let firstError: Error? = [
                    readinessRes.failureError,
                    dailySleepRes.failureError,
                    sleepRes.failureError,
                    activityRes.failureError,
                    workoutRes.failureError,
                ].compactMap { $0 }.first
                throw firstError ?? OuraError.server("Couldn't reach Oura.")
            }

            let todayStr = OuraSnapshot.dayString(for: now)
            let latestReadiness = readinessResp?.data.last(where: { $0.day == todayStr })
            let latestDailySleep = dailySleepResp?.data.last(where: { $0.day == todayStr })
            // Prefer primary long_sleep period for today's HRV, RHR, and sleep stage durations
            let todaysSleepPeriods = sleepResp?.data.filter { $0.day == todayStr } ?? []
            let latestSleepPeriod = todaysSleepPeriods.last(where: { $0.type == "long_sleep" })
                ?? todaysSleepPeriods.last
            let latestActivity = activityResp?.data.last(where: { $0.day == todayStr })
            let workouts = (workoutResp?.data ?? []).map {
                OuraWorkout(
                    id: $0.id,
                    activity: $0.activity,
                    day: $0.day,
                    calories: $0.calories,
                    distance: $0.distance,
                    intensity: $0.intensity,
                    startDatetime: $0.start_datetime,
                    endDatetime: $0.end_datetime
                )
            }

            let snapshot = OuraSnapshot(
                fetchedAt: now,
                day: latestReadiness?.day ?? latestDailySleep?.day ?? latestSleepPeriod?.day ?? latestActivity?.day,
                readinessScore: latestReadiness?.score,
                temperatureDeviation: latestReadiness?.temperature_deviation,
                hrvBalanceContributor: latestReadiness?.contributors?.hrv_balance,
                recoveryIndexContributor: latestReadiness?.contributors?.recovery_index,
                sleepScore: latestDailySleep?.score,
                sleepHours: latestSleepPeriod?.total_sleep_duration.map { Double($0) / 3600.0 },
                deepSleepMinutes: latestSleepPeriod?.deep_sleep_duration.map { Double($0) / 60.0 },
                remSleepMinutes: latestSleepPeriod?.rem_sleep_duration.map { Double($0) / 60.0 },
                lightSleepMinutes: latestSleepPeriod?.light_sleep_duration.map { Double($0) / 60.0 },
                awakeMinutes: latestSleepPeriod?.awake_time.map { Double($0) / 60.0 },
                sleepEfficiency: latestSleepPeriod?.efficiency,
                averageHRV: latestSleepPeriod?.average_hrv,
                lowestHeartRate: latestSleepPeriod?.lowest_heart_rate.map { Double($0) },
                activityScore: latestActivity?.score,
                steps: latestActivity?.steps,
                activeCalories: latestActivity?.active_calories,
                recentWorkouts: workouts
            )

            guard isConnected, gen == authGeneration else { return nil }
            latestSnapshot = snapshot
            lastSyncDate = now
            UserDefaults.standard.set(now, forKey: Keys.lastSync)
            if let data = try? JSONEncoder().encode(snapshot) {
                UserDefaults.standard.set(data, forKey: Keys.snapshot)
            }
            message = snapshot.hasAnyMetric ? "Synced Oura data." : "Connected, waiting for today's Oura summary."
            return snapshot
        } catch {
            if gen == authGeneration {
                message = Self.describe(error)
            }
            return nil
        }
    }

    // MARK: Oura API v2 Response Models

    private struct OuraListResponse<T: Decodable>: Decodable {
        let data: [T]
    }

    private struct DailyReadinessItem: Decodable {
        struct Contributors: Decodable {
            let hrv_balance: Int?
            let recovery_index: Int?
        }
        let day: String
        let score: Int?
        let temperature_deviation: Double?
        let contributors: Contributors?
    }

    private struct DailySleepItem: Decodable {
        let day: String
        let score: Int?
    }

    private struct SleepPeriodItem: Decodable {
        let day: String
        let type: String?
        let total_sleep_duration: Int?
        let deep_sleep_duration: Int?
        let rem_sleep_duration: Int?
        let light_sleep_duration: Int?
        let awake_time: Int?
        let efficiency: Int?
        let average_hrv: Double?
        let lowest_heart_rate: Int?
    }

    private struct DailyActivityItem: Decodable {
        let day: String
        let score: Int?
        let steps: Int?
        let active_calories: Int?
    }

    private struct WorkoutItem: Decodable {
        let id: String
        let activity: String
        let day: String
        let calories: Double?
        let distance: Double?
        let intensity: String?
        let start_datetime: String?
        let end_datetime: String?
    }

    // MARK: Networking

    private enum OuraError: Error {
        case notConnected
        case server(String)
    }

    private static let dayFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()

    private func getResult<Reply: Decodable>(_ address: String, query: [String: String], token: String) async -> Result<Reply, Error> {
        do {
            return .success(try await get(address, query: query, token: token))
        } catch {
            return .failure(error)
        }
    }

    private func get<Reply: Decodable>(_ address: String, query: [String: String], token: String) async throws -> Reply {
        guard var components = URLComponents(string: address) else {
            throw OuraError.server("Invalid Oura endpoint.")
        }
        components.queryItems = query.map { URLQueryItem(name: $0.key, value: $0.value) }
        guard let url = components.url else {
            throw OuraError.server("Invalid Oura request URL.")
        }
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.timeoutInterval = 30
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

        let (data, response) = try await URLSession.shared.data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard (200..<300).contains(status) else {
            throw httpError(status: status, data: data)
        }
        return try JSONDecoder().decode(Reply.self, from: data)
    }

    private func postForm<Reply: Decodable>(_ address: String, fields: [String: String]) async throws -> Reply {
        guard let url = URL(string: address) else {
            throw OuraError.server("Invalid Oura token URL.")
        }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 30
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        var allowed = CharacterSet.alphanumerics
        allowed.insert(charactersIn: "-._~")
        request.httpBody = fields
            .map { "\($0.key)=\($0.value.addingPercentEncoding(withAllowedCharacters: allowed) ?? "")" }
            .joined(separator: "&")
            .data(using: .utf8)

        let (data, response) = try await URLSession.shared.data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard (200..<300).contains(status) else {
            throw httpError(status: status, data: data)
        }
        return try JSONDecoder().decode(Reply.self, from: data)
    }

    private func httpError(status: Int, data: Data) -> OuraError {
        if status == 401 {
            return .server("Oura rejected the sign-in. Check your Client ID and Secret, then reconnect.")
        }
        if status == 429 {
            return .server("Oura's rate limit was reached. Try again in a few minutes.")
        }
        let detail = (try? JSONSerialization.jsonObject(with: data) as? [String: Any])?["detail"] as? String
        return .server("Oura returned an error (\(status))\(detail.map { ": \($0)" } ?? "").")
    }

    private static func describe(_ error: Error) -> String {
        switch error {
        case OuraError.notConnected: return "Connect Oura first."
        case OuraError.server(let text): return text
        case let urlError as URLError where urlError.code == .notConnectedToInternet:
            return "No internet connection."
        default: return "Couldn't reach Oura: \(error.localizedDescription)"
        }
    }
}

private extension Result where Failure == Error {
    var failureError: Error? {
        if case .failure(let error) = self { return error }
        return nil
    }
}

extension OuraService: ASWebAuthenticationPresentationContextProviding {
    nonisolated func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
        MainActor.assumeIsolated {
            UIApplication.shared.connectedScenes
                .compactMap { $0 as? UIWindowScene }
                .flatMap(\.windows)
                .first(where: \.isKeyWindow) ?? ASPresentationAnchor()
        }
    }
}

// MARK: - Keychain

private enum OuraKeychain {
    private static let service = "com.fitnessprime.oura"

    private static func query(_ account: String) -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
        ]
    }

    static func save(_ data: Data, account: String) {
        SecItemDelete(query(account) as CFDictionary)
        var item = query(account)
        item[kSecValueData as String] = data
        item[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
        SecItemAdd(item as CFDictionary, nil)
    }

    static func read(_ account: String) -> Data? {
        var item = query(account)
        item[kSecReturnData as String] = true
        item[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: AnyObject?
        guard SecItemCopyMatching(item as CFDictionary, &result) == errSecSuccess else { return nil }
        return result as? Data
    }

    static func delete(_ account: String) {
        SecItemDelete(query(account) as CFDictionary)
    }
}
