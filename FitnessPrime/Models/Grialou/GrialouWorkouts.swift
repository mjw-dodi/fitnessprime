//
//  GrialouWorkouts.swift
//  FitnessPrime
//
//  Classic Grialou hypertrophy program - 8 body part split
//  Based on progressively heavier sets with specific machine guidance
//

import Foundation

// MARK: - Grialou Models (namespaced to avoid conflicts)

struct GrialouExercise: Identifiable, Codable, Equatable {
    let id: String
    let name: String
    let setsDescription: String   // "3" or "3 to 4" or "4 to 6"
    let recommendedSets: Int       // parsed minimum for tracking
    let weightProgression: GrialouWeightProgression
    let equipment: String          // machine/equipment description
    let notes: String?             // optional form/setup notes
    
    /// YouTube search URL that always resolves to relevant form videos
    var videoSearchURL: String {
        let query = "\(name) proper form technique"
            .replacingOccurrences(of: " ", with: "+")
            .addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        return "https://www.youtube.com/results?search_query=\(query)"
    }
    
    /// SF Symbol icon based on muscle group (derived from id prefix)
    var iconName: String {
        let prefix = String(id.prefix(3))
        switch prefix {
        case "bk_": return "figure.strengthtraining.traditional"
        case "bi_": return "figure.arms.open"
        case "fa_": return "hand.raised.fill"
        case "sh_": return "figure.boxing"
        case "tr_": return "figure.strengthtraining.functional"
        case "ch_": return "figure.strengthtraining.traditional"
        case "tx_": return "figure.arms.open"
        case "lg_": return "figure.walk"
        default: return "dumbbell.fill"
        }
    }
    
    /// Whether this exercise uses bodyweight (no weight tracking needed)
    var isBodyweight: Bool {
        weightProgression == .isotonic
    }
}

enum GrialouWeightProgression: String, Codable {
    case progressive = "Progressively heavier each set"
    case same = "Same weight each set"
    case isotonic = "Isotonic (bodyweight)"
    case notSpecified = "Not specified"
}

struct GrialouRoutine: Identifiable, Codable, Equatable {
    let id: String                 // "back", "biceps", etc
    let name: String               // "Back", "Biceps"
    let emoji: String
    let summary: String
    let exercises: [GrialouExercise]
    
    var exerciseCount: Int { exercises.count }
    
    var totalSets: Int {
        exercises.reduce(0) { $0 + $1.recommendedSets }
    }
    
    /// Estimated duration in minutes (rough: ~2 min per set)
    var estimatedMinutes: Int {
        totalSets * 2
    }
}

// MARK: - Full Program Data

enum GrialouProgram {
    
    static let allRoutines: [GrialouRoutine] = [
        back, biceps, forearms, shoulders, traps, chest, triceps, legs
    ]
    
    static func routine(id: String) -> GrialouRoutine? {
        allRoutines.first { $0.id == id }
    }
    
    static func exercise(id: String) -> GrialouExercise? {
        for routine in allRoutines {
            if let ex = routine.exercises.first(where: { $0.id == id }) {
                return ex
            }
        }
        return nil
    }
    
    // MARK: - Back
    static let back = GrialouRoutine(
        id: "back",
        name: "Back",
        emoji: "🔙",
        summary: "4 exercises focusing on lats, rhomboids, and upper back",
        exercises: [
            GrialouExercise(id: "bk_01", name: "Front Lat Pulldowns",
                setsDescription: "3", recommendedSets: 3,
                weightProgression: .progressive,
                equipment: "Universal, hanging straight bar",
                notes: "Seated, pull down while keeping torso upright"),
            GrialouExercise(id: "bk_02", name: "Seated Rows",
                setsDescription: "3", recommendedSets: 3,
                weightProgression: .progressive,
                equipment: "Universal, two-handed V-bar",
                notes: "From bench position, squeeze shoulder blades"),
            GrialouExercise(id: "bk_03", name: "Single Arm Rows",
                setsDescription: "3", recommendedSets: 3,
                weightProgression: .progressive,
                equipment: "Dumbbell",
                notes: "One knee on bench, other leg providing balance"),
            GrialouExercise(id: "bk_04", name: "Assisted Pull-ups",
                setsDescription: "3", recommendedSets: 3,
                weightProgression: .progressive,
                equipment: "Assisted pull-up machine",
                notes: "Adjust assistance to allow 8 reps minimum per set")
        ]
    )
    
    // MARK: - Biceps
    static let biceps = GrialouRoutine(
        id: "biceps",
        name: "Biceps",
        emoji: "💪",
        summary: "4 exercises for biceps mass and arm thickness",
        exercises: [
            GrialouExercise(id: "bi_01", name: "Straight Bar Curls",
                setsDescription: "3 to 4", recommendedSets: 3,
                weightProgression: .progressive,
                equipment: "Free weight bar (45 lb) at squat rack",
                notes: "Keep elbows pinned to sides"),
            GrialouExercise(id: "bi_02", name: "Dumbbell Preacher Curls",
                setsDescription: "3 to 4", recommendedSets: 3,
                weightProgression: .same,
                equipment: "Dumbbell on preacher bench",
                notes: "45 degree angle, controlled negative"),
            GrialouExercise(id: "bi_03", name: "Rope Hammer Curls",
                setsDescription: "2", recommendedSets: 2,
                weightProgression: .same,
                equipment: "Rope attachment at Universal machine",
                notes: "From bottom clip, neutral grip"),
            GrialouExercise(id: "bi_04", name: "Machine Curl Burnout",
                setsDescription: "2", recommendedSets: 2,
                weightProgression: .same,
                equipment: "Nautilus bicep curl machine",
                notes: "Go to failure on last set")
        ]
    )
    
    // MARK: - Forearms
    static let forearms = GrialouRoutine(
        id: "forearms",
        name: "Forearms",
        emoji: "✊",
        summary: "2 exercises for grip strength and forearm development",
        exercises: [
            GrialouExercise(id: "fa_01", name: "Reverse Wrist Rolls",
                setsDescription: "3", recommendedSets: 3,
                weightProgression: .same,
                equipment: "Free bar (45 lbs) or preset barbell",
                notes: "Palms down, roll wrists backward"),
            GrialouExercise(id: "fa_02", name: "Front Wrist Rolls",
                setsDescription: "3", recommendedSets: 3,
                weightProgression: .same,
                equipment: "Free bar (45 lbs) or preset barbell",
                notes: "Palms up, roll wrists forward")
        ]
    )
    
    // MARK: - Shoulders
    static let shoulders = GrialouRoutine(
        id: "shoulders",
        name: "Shoulders",
        emoji: "🏋️",
        summary: "3 exercises for deltoid development",
        exercises: [
            GrialouExercise(id: "sh_01", name: "Behind the Head Military Press",
                setsDescription: "3", recommendedSets: 3,
                weightProgression: .progressive,
                equipment: "Free bar at shoulder rack with back support",
                notes: "Use seat with full back support and above-head rack"),
            GrialouExercise(id: "sh_02", name: "Front Military Press",
                setsDescription: "3", recommendedSets: 3,
                weightProgression: .same,
                equipment: "Free bar or Smith machine",
                notes: "Can be done with Smith machine for stability"),
            GrialouExercise(id: "sh_03", name: "Side Laterals",
                setsDescription: "2 to 3", recommendedSets: 2,
                weightProgression: .same,
                equipment: "Dumbbells, seated with back support",
                notes: "Slight bend in elbows, lift to shoulder height")
        ]
    )
    
    // MARK: - Traps
    static let traps = GrialouRoutine(
        id: "traps",
        name: "Traps",
        emoji: "⛰️",
        summary: "3 exercises for trapezius development",
        exercises: [
            GrialouExercise(id: "tr_01", name: "Front Shrugs",
                setsDescription: "3", recommendedSets: 3,
                weightProgression: .progressive,
                equipment: "Smith Machine",
                notes: "Bar in front, shrug straight up"),
            GrialouExercise(id: "tr_02", name: "Reverse Shrugs",
                setsDescription: "3", recommendedSets: 3,
                weightProgression: .same,
                equipment: "Smith Machine, bar behind the back",
                notes: "Targets upper traps from different angle"),
            GrialouExercise(id: "tr_03", name: "Standing Rows",
                setsDescription: "2 to 3", recommendedSets: 2,
                weightProgression: .same,
                equipment: "Preset dumbbell, standing",
                notes: "Pull dumbbell up along body to chin")
        ]
    )
    
    // MARK: - Chest
    static let chest = GrialouRoutine(
        id: "chest",
        name: "Chest",
        emoji: "🦾",
        summary: "2 compound pressing movements for chest mass",
        exercises: [
            GrialouExercise(id: "ch_01", name: "Flat Bench Press",
                setsDescription: "4 to 6", recommendedSets: 4,
                weightProgression: .progressive,
                equipment: "Bench or Smith machine",
                notes: "Lower to chest, press up with control"),
            GrialouExercise(id: "ch_02", name: "Incline Bench Press",
                setsDescription: "4 to 6", recommendedSets: 4,
                weightProgression: .progressive,
                equipment: "Incline bench or Smith machine with adjustable bench",
                notes: "30-45 degree incline for upper chest")
        ]
    )
    
    // MARK: - Triceps
    static let triceps = GrialouRoutine(
        id: "triceps",
        name: "Triceps",
        emoji: "💪",
        summary: "5 exercises for complete tricep development",
        exercises: [
            GrialouExercise(id: "tx_01", name: "Close Grip Press",
                setsDescription: "2", recommendedSets: 2,
                weightProgression: .same,
                equipment: "Free bar on flat bench",
                notes: "Hands shoulder-width, elbows tucked"),
            GrialouExercise(id: "tx_02", name: "Skull Crushers",
                setsDescription: "2", recommendedSets: 2,
                weightProgression: .same,
                equipment: "French curl bar on flat bench",
                notes: "Forehead press extension, keep elbows stationary"),
            GrialouExercise(id: "tx_03", name: "Tricep Pressdowns",
                setsDescription: "2 to 3", recommendedSets: 2,
                weightProgression: .same,
                equipment: "Universal machine, V-bar or rope from top clip",
                notes: "Upright extensions, elbows pinned"),
            GrialouExercise(id: "tx_04", name: "Reverse Push-ups",
                setsDescription: "2", recommendedSets: 2,
                weightProgression: .isotonic,
                equipment: "Side of flat bench",
                notes: "Bodyweight, hands on bench behind you"),
            GrialouExercise(id: "tx_05", name: "Bar Dips (Optional)",
                setsDescription: "2", recommendedSets: 2,
                weightProgression: .isotonic,
                equipment: "Bar dip station (parallel bars)",
                notes: "Optional finisher - lean forward slightly")
        ]
    )
    
    // MARK: - Legs
    static let legs = GrialouRoutine(
        id: "legs",
        name: "Legs",
        emoji: "🦵",
        summary: "7 exercises covering quads, hamstrings, and calves",
        exercises: [
            GrialouExercise(id: "lg_01", name: "Sliding Squat Machine",
                setsDescription: "3", recommendedSets: 3,
                weightProgression: .progressive,
                equipment: "Hack squat machine",
                notes: "Feet shoulder-width, control the descent"),
            GrialouExercise(id: "lg_02", name: "Leg Press",
                setsDescription: "2", recommendedSets: 2,
                weightProgression: .progressive,
                equipment: "45 degree slant machine with back support",
                notes: "Press upward, don't lock knees at top"),
            GrialouExercise(id: "lg_03", name: "Deep Squat Machine",
                setsDescription: "2", recommendedSets: 2,
                weightProgression: .progressive,
                equipment: "Reverse of slanted leg machine with back support",
                notes: "Full range of motion"),
            GrialouExercise(id: "lg_04", name: "Lunges",
                setsDescription: "2", recommendedSets: 2,
                weightProgression: .same,
                equipment: "Smith machine or dumbbells",
                notes: "Step forward, drop back knee toward floor"),
            GrialouExercise(id: "lg_05", name: "Leg Extensions",
                setsDescription: "2", recommendedSets: 2,
                weightProgression: .same,
                equipment: "Leg extension machine with back support",
                notes: "Squeeze quads at top, controlled negative"),
            GrialouExercise(id: "lg_06", name: "Leg Curls",
                setsDescription: "4 to 6", recommendedSets: 4,
                weightProgression: .progressive,
                equipment: "Nautilus hamstring curl machine",
                notes: "Lay flat on stomach, curl heels to glutes"),
            GrialouExercise(id: "lg_07", name: "Calf Raises",
                setsDescription: "4", recommendedSets: 4,
                weightProgression: .same,
                equipment: "Seated calf machine or calf raise machine",
                notes: "Full stretch at bottom, squeeze at top")
        ]
    )
}
