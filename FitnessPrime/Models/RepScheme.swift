import Foundation

// MARK: - Rep ranges that change from session to session

/// The rep range a session's weighted exercises are done in.
enum RepStyle: String, CaseIterable, Identifiable, Codable {
    case muscle, strength, endurance

    var id: String { rawValue }

    var title: String {
        switch self {
        case .strength: return "Heavy"
        case .muscle: return "Medium"
        case .endurance: return "Light"
        }
    }

    var range: ClosedRange<Int> {
        switch self {
        case .strength: return 6...8
        case .muscle: return 8...12
        case .endurance: return 12...15
        }
    }

    var rangeText: String { "\(range.lowerBound)-\(range.upperBound)" }

    /// Heavier sets need longer between them; lighter sets need less.
    var restMultiplier: Double {
        switch self {
        case .strength: return 1.25
        case .muscle: return 1.0
        case .endurance: return 0.8
        }
    }
}

/// What the user picked on the workout card.
enum RepSetting: String, CaseIterable, Identifiable {
    case auto, strength, muscle, endurance, asWritten

    var id: String { rawValue }

    var title: String {
        switch self {
        case .auto: return "Auto (changes each session)"
        case .strength: return "Heavy · 6-8 reps"
        case .muscle: return "Medium · 8-12 reps"
        case .endurance: return "Light · 12-15 reps"
        case .asWritten: return "As written in the catalog"
        }
    }
}

enum RepScheme {
    static let settingKey = "fitnessprime.repStyle"
    private static let lastStyleKey = "fitnessprime.repStyle.last"

    static var setting: RepSetting {
        RepSetting(rawValue: UserDefaults.standard.string(forKey: settingKey) ?? "") ?? .auto
    }

    /// The style for the next session. Auto steps through medium, heavy, light,
    /// one step per finished workout; `allowHeavy` is false on easy days.
    static func currentStyle(allowHeavy: Bool = true) -> RepStyle? {
        switch setting {
        case .asWritten: return nil
        case .strength: return .strength
        case .muscle: return .muscle
        case .endurance: return .endurance
        case .auto:
            let order = RepStyle.allCases
            var next = RepStyle.muscle
            if let raw = UserDefaults.standard.string(forKey: lastStyleKey),
               let last = RepStyle(rawValue: raw), let index = order.firstIndex(of: last) {
                next = order[(index + 1) % order.count]
            }
            return next == .strength && !allowHeavy ? .endurance : next
        }
    }

    /// Moves the Auto rotation on once a session in `style` is finished.
    static func didComplete(style: RepStyle?) {
        guard let style else { return }
        UserDefaults.standard.set(style.rawValue, forKey: lastStyleKey)
    }

    static func reset() {
        UserDefaults.standard.removeObject(forKey: lastStyleKey)
        UserDefaults.standard.removeObject(forKey: settingKey)
    }

    /// Only weighted, rep-counted exercises change: bodyweight, band and timed
    /// work keeps the reps it was written with.
    static func applies(to exercise: Exercise) -> Bool {
        exercise.isLoggable && exercise.usesWeight
    }

    /// "10-12 each" in the heavy style becomes "6-8 each".
    static func reps(_ original: String, in style: RepStyle) -> String {
        guard let match = original.range(of: #"^\s*\d+(\s*[-–]\s*\d+)?"#, options: .regularExpression) else {
            return original
        }
        return style.rangeText + original[match.upperBound...]
    }

    static func apply(_ style: RepStyle?, to exercise: Exercise) -> Exercise {
        guard let style, applies(to: exercise) else { return exercise }
        return exercise.with(
            restSeconds: Int((Double(exercise.restSeconds) * style.restMultiplier).rounded()),
            reps: reps(exercise.reps, in: style))
    }
}
