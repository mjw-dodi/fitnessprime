import Foundation
import AuthenticationServices
import Security

// MARK: - Strava

/// Posts finished strength workouts to the user's Strava account.
///
/// Strava only lets an app in through an "API application" the user registers
/// at strava.com/settings/api, which gives a Client ID and Client Secret. Those
/// are typed into the Strava screen once and kept in the Keychain.
@MainActor
final class StravaService: NSObject, ObservableObject {
    static let shared = StravaService()

    /// The address Strava sends the browser back to. In the Strava API
    /// application, "Authorization Callback Domain" must be `localhost`.
    static let redirectURI = "fitnessprime://localhost"
    private static let callbackScheme = "fitnessprime"

    @Published private(set) var athleteName: String?
    @Published private(set) var isConnected = false
    @Published private(set) var isBusy = false
    @Published private(set) var lastUpload: Date?
    @Published var message: String?
    @Published var autoUpload: Bool {
        didSet { UserDefaults.standard.set(autoUpload, forKey: Keys.autoUpload) }
    }

    private enum Keys {
        static let clientId = "fitnessprime.strava.clientId"
        static let autoUpload = "fitnessprime.strava.autoUpload"
        static let athlete = "fitnessprime.strava.athlete"
        static let lastUpload = "fitnessprime.strava.lastUpload"
        static let uploaded = "fitnessprime.strava.uploadedIds"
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

    private override init() {
        let defaults = UserDefaults.standard
        autoUpload = defaults.object(forKey: Keys.autoUpload) as? Bool ?? true
        athleteName = defaults.string(forKey: Keys.athlete)
        lastUpload = defaults.object(forKey: Keys.lastUpload) as? Date
        super.init()
        if let data = Keychain.read(Keys.tokenAccount),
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
        get { Keychain.read(Keys.secretAccount).flatMap { String(data: $0, encoding: .utf8) } ?? "" }
        set {
            let clean = newValue.trimmingCharacters(in: .whitespacesAndNewlines)
            if clean.isEmpty {
                Keychain.delete(Keys.secretAccount)
            } else {
                Keychain.save(Data(clean.utf8), account: Keys.secretAccount)
            }
        }
    }

    var hasCredentials: Bool { !clientId.isEmpty && !clientSecret.isEmpty }

    // MARK: Connect

    func connect() async {
        guard hasCredentials else {
            message = "Enter your Client ID and Client Secret first."
            return
        }
        var components = URLComponents(string: "https://www.strava.com/oauth/mobile/authorize")!
        components.queryItems = [
            URLQueryItem(name: "client_id", value: clientId),
            URLQueryItem(name: "redirect_uri", value: Self.redirectURI),
            URLQueryItem(name: "response_type", value: "code"),
            URLQueryItem(name: "approval_prompt", value: "auto"),
            URLQueryItem(name: "scope", value: "activity:write,read"),
        ]
        guard let url = components.url else { return }

        isBusy = true
        defer { isBusy = false }
        message = nil

        do {
            let callback = try await authorize(url)
            let items = URLComponents(url: callback, resolvingAgainstBaseURL: false)?.queryItems ?? []
            if let problem = items.first(where: { $0.name == "error" })?.value {
                message = problem == "access_denied" ? "Strava access was declined." : "Strava said: \(problem)"
                return
            }
            guard let code = items.first(where: { $0.name == "code" })?.value else {
                message = "Strava didn't send back a sign-in code."
                return
            }
            let scope = items.first(where: { $0.name == "scope" })?.value ?? ""
            guard scope.contains("activity:write") else {
                message = "Strava needs the \"Upload your activities\" box ticked. Tap Connect and try again."
                return
            }
            try await exchange(["code": code, "grant_type": "authorization_code"])
            message = "Connected."
        } catch let error as ASWebAuthenticationSessionError where error.code == .canceledLogin {
            message = "Sign-in cancelled."
        } catch {
            message = Self.describe(error)
        }
    }

    private func authorize(_ url: URL) async throws -> URL {
        try await withCheckedThrowingContinuation { continuation in
            let session = ASWebAuthenticationSession(url: url, callbackURLScheme: Self.callbackScheme) { callback, error in
                if let callback {
                    continuation.resume(returning: callback)
                } else {
                    continuation.resume(throwing: error ?? StravaError.server("No reply from Strava."))
                }
            }
            session.presentationContextProvider = self
            session.prefersEphemeralWebBrowserSession = false
            self.session = session
            if !session.start() {
                continuation.resume(throwing: StravaError.server("Couldn't open the Strava sign-in page."))
            }
        }
    }

    func disconnect() {
        if let token = tokens?.accessToken {
            // Tell Strava to forget this app's access as well.
            Task.detached {
                var request = URLRequest(url: URL(string: "https://www.strava.com/oauth/deauthorize")!)
                request.httpMethod = "POST"
                request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
                _ = try? await URLSession.shared.data(for: request)
            }
        }
        tokens = nil
        Keychain.delete(Keys.tokenAccount)
        athleteName = nil
        UserDefaults.standard.removeObject(forKey: Keys.athlete)
        isConnected = false
        message = "Disconnected."
    }

    /// Removes everything, including the Client ID and Secret.
    func resetAll() {
        if isConnected { disconnect() }
        clientId = ""
        clientSecret = ""
        message = nil
        lastUpload = nil
        for key in [Keys.lastUpload, Keys.uploaded, Keys.autoUpload] {
            UserDefaults.standard.removeObject(forKey: key)
        }
    }

    // MARK: Tokens

    private struct TokenReply: Decodable {
        struct Athlete: Decodable {
            let firstname: String?
            let lastname: String?
        }
        let access_token: String
        let refresh_token: String
        let expires_at: Double
        let athlete: Athlete?
    }

    private func exchange(_ extra: [String: String]) async throws {
        var fields = ["client_id": clientId, "client_secret": clientSecret]
        fields.merge(extra) { $1 }
        let reply: TokenReply = try await post("https://www.strava.com/oauth/token", fields: fields, token: nil)
        let fresh = Tokens(accessToken: reply.access_token, refreshToken: reply.refresh_token,
                           expiresAt: Date(timeIntervalSince1970: reply.expires_at))
        tokens = fresh
        if let data = try? JSONEncoder().encode(fresh) {
            Keychain.save(data, account: Keys.tokenAccount)
        }
        if let athlete = reply.athlete {
            let name = [athlete.firstname, athlete.lastname].compactMap { $0 }.joined(separator: " ")
            if !name.isEmpty {
                athleteName = name
                UserDefaults.standard.set(name, forKey: Keys.athlete)
            }
        }
        isConnected = true
    }

    private func validToken() async throws -> String {
        guard let current = tokens else { throw StravaError.notConnected }
        if current.expiresAt.timeIntervalSinceNow > 120 { return current.accessToken }
        try await exchange(["grant_type": "refresh_token", "refresh_token": current.refreshToken])
        guard let refreshed = tokens else { throw StravaError.notConnected }
        return refreshed.accessToken
    }

    // MARK: Upload

    private struct ActivityReply: Decodable {
        let id: Int
    }

    /// Posts a workout once; a workout already posted is skipped.
    @discardableResult
    func upload(id: UUID, name: String, start: Date, minutes: Int, description: String) async -> Bool {
        guard isConnected else {
            message = "Connect Strava first."
            return false
        }
        var uploaded = UserDefaults.standard.stringArray(forKey: Keys.uploaded) ?? []
        guard !uploaded.contains(id.uuidString) else {
            message = "That workout is already on Strava."
            return false
        }

        isBusy = true
        defer { isBusy = false }
        do {
            let token = try await validToken()
            let formatter = DateFormatter()
            formatter.locale = Locale(identifier: "en_US_POSIX")
            formatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss'Z'"   // local time, as Strava expects
            let _: ActivityReply = try await post("https://www.strava.com/api/v3/activities", fields: [
                "name": name,
                "sport_type": "WeightTraining",
                "start_date_local": formatter.string(from: start),
                "elapsed_time": String(max(60, minutes * 60)),
                "description": description,
            ], token: token)

            uploaded.append(id.uuidString)
            UserDefaults.standard.set(Array(uploaded.suffix(200)), forKey: Keys.uploaded)
            lastUpload = Date()
            UserDefaults.standard.set(lastUpload, forKey: Keys.lastUpload)
            message = "Posted \"\(name)\" to Strava."
            return true
        } catch {
            message = Self.describe(error)
            return false
        }
    }

    // MARK: Networking

    private enum StravaError: Error {
        case notConnected
        case server(String)
    }

    private func post<Reply: Decodable>(_ address: String, fields: [String: String], token: String?) async throws -> Reply {
        var request = URLRequest(url: URL(string: address)!)
        request.httpMethod = "POST"
        request.timeoutInterval = 30
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        if let token { request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization") }
        var allowed = CharacterSet.alphanumerics
        allowed.insert(charactersIn: "-._~")
        request.httpBody = fields
            .map { "\($0.key)=\($0.value.addingPercentEncoding(withAllowedCharacters: allowed) ?? "")" }
            .joined(separator: "&")
            .data(using: .utf8)

        let (data, response) = try await URLSession.shared.data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard (200..<300).contains(status) else {
            if status == 401 {
                throw StravaError.server("Strava rejected the sign-in. Check the Client ID and Secret, then connect again.")
            }
            if status == 429 {
                throw StravaError.server("Strava's hourly limit was reached. Try again later.")
            }
            let detail = (try? JSONSerialization.jsonObject(with: data) as? [String: Any])?["message"] as? String
            throw StravaError.server("Strava returned an error (\(status))\(detail.map { ": \($0)" } ?? "").")
        }
        return try JSONDecoder().decode(Reply.self, from: data)
    }

    private static func describe(_ error: Error) -> String {
        switch error {
        case StravaError.notConnected: return "Connect Strava first."
        case StravaError.server(let text): return text
        case let urlError as URLError where urlError.code == .notConnectedToInternet:
            return "No internet connection."
        default: return "Couldn't reach Strava: \(error.localizedDescription)"
        }
    }
}

extension StravaService: ASWebAuthenticationPresentationContextProviding {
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

private enum Keychain {
    private static let service = "com.fitnessprime.strava"

    private static func query(_ account: String) -> [String: Any] {
        [kSecClass as String: kSecClassGenericPassword,
         kSecAttrService as String: service,
         kSecAttrAccount as String: account]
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
