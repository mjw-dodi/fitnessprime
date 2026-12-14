import Foundation

enum ExerciseImageMapping {
    /// Maps internal exercise ID → free-exercise-db ID, or nil if no good match.
    /// Dataset: https://github.com/yuhonas/free-exercise-db (public domain, 870+ exercises)
    /// Image URL pattern: https://raw.githubusercontent.com/yuhonas/free-exercise-db/main/exercises/{id}/{0|1}.jpg
    static let mapping: [String: String?] = [
        // Bodyweight
        "bw1":   "Pushups",                                          // Push-ups — exact match
        "bw2":   "Bodyweight_Squat",                                 // Bodyweight Squats — exact match
        "bw3":   "Plank",                                            // Plank Hold — exact match
        "bw4":   "Single_Leg_Glute_Bridge",                         // Glute Bridges — single leg variant, same pattern
        "bw5":   "Incline_Push-Up",                                  // Wall Push-ups — incline push-up has same reduced-load intent
        "bw6":   "Bench_Dips",                                       // Chair Dips — bench dips same movement
        "bw7":   "Superman",                                          // Superman Hold — exact match
        "bw8":   "Bodyweight_Walking_Lunge",                         // Lunges — walking lunge variant

        // Dumbbells
        "db1":   "Dumbbell_Bench_Press",                             // Dumbbell Bench Press — exact match
        "db2":   "One-Arm_Dumbbell_Row",                             // Dumbbell Rows — one-arm dumbbell row
        "db3":   "Goblet_Squat",                                     // Goblet Squats — exact match
        "db4":   "Dumbbell_Shoulder_Press",                          // Dumbbell Shoulder Press — exact match
        "db5":   "Stiff-Legged_Dumbbell_Deadlift",                  // Dumbbell Deadlifts — stiff-leg DB deadlift
        "db6":   "Dumbbell_Bicep_Curl",                              // Bicep Curls — exact match
        "db7":   "Tricep_Dumbbell_Kickback",                         // Tricep Kickbacks — exact match
        "db8":   "Side_Lateral_Raise",                               // Lateral Raises — exact match

        // Barbell
        "bb1":   "Barbell_Squat",                                    // Barbell Squat — exact match
        "bb2":   "Barbell_Deadlift",                                 // Barbell Deadlift — exact match
        "bb3":   "Barbell_Bench_Press_-_Medium_Grip",                // Barbell Bench Press — medium grip
        "bb4":   "Bent_Over_Barbell_Row",                            // Barbell Rows — bent over row
        "bb5":   "Barbell_Shoulder_Press",                           // Overhead Press — barbell shoulder press

        // Cable Machine
        "cb1":   "Cable_Crossover",                                  // Cable Chest Fly — cable crossover
        "cb2":   "Seated_Cable_Rows",                                // Cable Row — seated cable rows
        "cb3":   "Face_Pull",                                        // Face Pulls — exact match
        "cb4":   "Triceps_Pushdown",                                 // Tricep Pushdowns — exact match
        "cb5":   "Standing_Cable_Wood_Chop",                         // Cable Woodchops — standing cable wood chop

        // Gym Machines
        "mc1":   "Leg_Press",                                        // Leg Press — exact match
        "mc2":   "Machine_Bench_Press",                              // Chest Press Machine — machine bench press
        "mc3":   "Wide-Grip_Lat_Pulldown",                          // Lat Pulldown — wide grip
        "mc4":   "Lying_Leg_Curls",                                  // Leg Curl — lying leg curls
        "mc5":   "Leg_Extensions",                                   // Leg Extension — exact match
        "mc6":   "Smith_Machine_Overhead_Shoulder_Press",            // Shoulder Press Machine — smith machine variant

        // Kettlebells
        "kb1":   "One-Arm_Kettlebell_Swings",                       // Kettlebell Swings — one-arm KB swing
        "kb2":   "Goblet_Squat",                                     // Goblet Squat (KB) — same movement as db3
        "kb3":   "Kettlebell_Turkish_Get-Up_Lunge_style",           // Turkish Get-Up — lunge style
        "kb4":   "Kettlebell_One-Legged_Deadlift",                  // KB Single Arm Row — closest KB pulling movement

        // Resistance Bands
        "rb1":   "Band_Pull_Apart",                                  // Band Pull-Aparts — exact match
        "rb2":   "Squats_-_With_Bands",                              // Banded Squats — squats with bands
        "rb3":   "Upright_Row_-_With_Bands",                        // Band Rows — upright band row (closest band row)
        "rb4":   "Bench_Press_-_With_Bands",                        // Band Chest Press — bench press with bands
        "rb5":   "Pallof_Press",                                     // Pallof Press — exact match

        // TRX / Suspension — no TRX exercises in free-exercise-db; all fall back to YouTube
        "trx1":  nil,
        "trx2":  nil,
        "trx3":  nil,
        "trx4":  nil,
        "trx5":  nil,
        "trx6":  nil,
        "trx7":  nil,
        "trx8":  nil,
        "trx9":  nil,
        "trx10": nil,
        "trx11": nil,
        "trx12": nil,

        // Cardio
        "car1":  "Step_Mill",                                        // Marching in Place — step mill is closest stepping motion
        "car2":  "Step-up_with_Knee_Raise",                         // Step-ups — step-up with knee raise, bodyweight
        "car3":  nil,                                                // Shadow Boxing — not in DB
        "car4":  nil,                                                // Modified Jumping Jacks — not in DB

        // Treadmill
        "tread1": "Walking_Treadmill",                               // Treadmill Walk — exact match
        "tread2": nil,                                               // Incline Walking — incline variant not in DB

        // Bike
        "bike1": "Air_Bike",                                         // Stationary Bike — air bike

        // Rower
        "row1":  "Rowing_Stationary",                                // Rowing Machine — exact match

        // Flexibility / Warmup
        "flex1": "Isometric_Neck_Exercise_-_Front_And_Back",        // Neck Rolls — closest neck mobility exercise
        "flex2": "Shoulder_Circles",                                 // Shoulder Circles — exact match
        "flex3": "Dynamic_Chest_Stretch",                            // Chest Stretch — dynamic variant
        "flex4": "Cat_Stretch",                                      // Cat-Cow Stretch — cat stretch
        "flex5": "Kneeling_Hip_Flexor",                              // Hip Flexor Stretch — kneeling hip flexor
        "flex6": "Hamstring_Stretch",                                // Hamstring Stretch — exact match
        "flex7": "Quad_Stretch",                                     // Quad Stretch — exact match
        "flex8": "Calf_Stretch_Hands_Against_Wall",                 // Calf Stretch — wall calf stretch

        // Foam Rolling (mapped to SMR equivalents in the DB)
        "foam1": "Quadriceps-SMR",                                   // Foam Roll Quads — quadriceps SMR
        "foam2": "Latissimus_Dorsi-SMR",                            // Foam Roll Back — lat SMR
        "foam3": "Iliotibial_Tract-SMR",                            // Foam Roll IT Band — IT band SMR

        // Balance
        "bal1":  "Single_Leg_Push-off",                             // Single Leg Stand — closest single-leg exercise
        "bal2":  "Balance_Board",                                    // Heel-to-Toe Walk — balance board
        "bal3":  "Downward_Facing_Balance",                         // Clock Reaches — closest balance reach exercise
    ]

    /// Returns the two GitHub raw image URLs (start + end position) for a mapped exercise.
    /// Returns an empty array if the exercise isn't mapped or images can't be constructed.
    static func imageURLs(for exerciseId: String) -> [URL] {
        let baseId = exerciseId.hasSuffix("_r2")
            ? String(exerciseId.dropLast(3))
            : exerciseId
        guard let fdbId = mapping[baseId] ?? nil else { return [] }
        let base = "https://raw.githubusercontent.com/yuhonas/free-exercise-db/main/exercises"
        return [0, 1].compactMap { URL(string: "\(base)/\(fdbId)/\($0).jpg") }
    }
}
