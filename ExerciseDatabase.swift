import Foundation

// MARK: - Exercise Database
struct ExerciseDatabase {
    
    // MARK: - Strength Exercises
    static let strengthExercises: [Equipment: [Exercise]] = [
        .bodyweight: [
            Exercise(id: "bw1", name: "Push-ups", muscles: ["chest", "triceps", "shoulders"], difficulty: .beginner, videoURL: "https://www.youtube.com/watch?v=IODxDxX7oi4", reps: "10-15", sets: 3, restSeconds: 60, description: "Classic upper body builder, modify on knees if needed", equipment: .bodyweight, category: .strength, durationSeconds: nil),
            Exercise(id: "bw2", name: "Bodyweight Squats", muscles: ["quads", "glutes"], difficulty: .beginner, videoURL: "https://www.youtube.com/watch?v=aclHkVaku9U", reps: "12-15", sets: 3, restSeconds: 60, description: "Foundation lower body exercise", equipment: .bodyweight, category: .strength, durationSeconds: nil),
            Exercise(id: "bw3", name: "Plank Hold", muscles: ["core", "shoulders"], difficulty: .beginner, videoURL: "https://www.youtube.com/watch?v=pSHjTRCQxIw", reps: "30-60s", sets: 3, restSeconds: 45, description: "Core stability essential", equipment: .bodyweight, category: .strength, durationSeconds: 45),
            Exercise(id: "bw4", name: "Glute Bridges", muscles: ["glutes", "hamstrings"], difficulty: .beginner, videoURL: "https://www.youtube.com/watch?v=wPM8icPu6H8", reps: "15-20", sets: 3, restSeconds: 45, description: "Hip strength and mobility", equipment: .bodyweight, category: .strength, durationSeconds: nil),
            Exercise(id: "bw5", name: "Wall Push-ups", muscles: ["chest", "shoulders"], difficulty: .beginner, videoURL: "https://www.youtube.com/watch?v=a6YHbXD2XlU", reps: "12-15", sets: 3, restSeconds: 45, description: "Great for building up to full push-ups", equipment: .bodyweight, category: .strength, durationSeconds: nil),
            Exercise(id: "bw6", name: "Chair Dips", muscles: ["triceps", "shoulders"], difficulty: .intermediate, videoURL: "https://www.youtube.com/watch?v=0326dy_-CzM", reps: "8-12", sets: 3, restSeconds: 60, description: "Tricep strength builder", equipment: .bodyweight, category: .strength, durationSeconds: nil),
            Exercise(id: "bw7", name: "Superman Hold", muscles: ["lower back", "glutes"], difficulty: .beginner, videoURL: "https://www.youtube.com/watch?v=z6PJMT2y8GQ", reps: "10-15", sets: 3, restSeconds: 45, description: "Back strengthening", equipment: .bodyweight, category: .strength, durationSeconds: nil),
            Exercise(id: "bw8", name: "Lunges", muscles: ["quads", "glutes", "hamstrings"], difficulty: .intermediate, videoURL: "https://www.youtube.com/watch?v=QOVaHwm-Q6U", reps: "10 each leg", sets: 3, restSeconds: 60, description: "Unilateral leg strength", equipment: .bodyweight, category: .strength, durationSeconds: nil),
        ],
        .dumbbells: [
            Exercise(id: "db1", name: "Dumbbell Bench Press", muscles: ["chest", "triceps"], difficulty: .intermediate, videoURL: "https://www.youtube.com/watch?v=VmB1G1K7v94", reps: "10-12", sets: 3, restSeconds: 90, description: "Classic chest builder", equipment: .dumbbells, category: .strength, durationSeconds: nil),
            Exercise(id: "db2", name: "Dumbbell Rows", muscles: ["back", "biceps"], difficulty: .intermediate, videoURL: "https://www.youtube.com/watch?v=pYcpY20QaE8", reps: "10-12 each", sets: 3, restSeconds: 60, description: "Upper back development", equipment: .dumbbells, category: .strength, durationSeconds: nil),
            Exercise(id: "db3", name: "Goblet Squats", muscles: ["quads", "glutes", "core"], difficulty: .intermediate, videoURL: "https://www.youtube.com/watch?v=MeIiIdhvXT4", reps: "12-15", sets: 3, restSeconds: 90, description: "Full body squat variation", equipment: .dumbbells, category: .strength, durationSeconds: nil),
            Exercise(id: "db4", name: "Dumbbell Shoulder Press", muscles: ["shoulders", "triceps"], difficulty: .intermediate, videoURL: "https://www.youtube.com/watch?v=qEwKCR5JCog", reps: "10-12", sets: 3, restSeconds: 60, description: "Overhead pressing power", equipment: .dumbbells, category: .strength, durationSeconds: nil),
            Exercise(id: "db5", name: "Dumbbell Deadlifts", muscles: ["hamstrings", "glutes", "back"], difficulty: .intermediate, videoURL: "https://www.youtube.com/watch?v=r4MzxtBKyNE", reps: "10-12", sets: 3, restSeconds: 90, description: "Hip hinge fundamental", equipment: .dumbbells, category: .strength, durationSeconds: nil),
            Exercise(id: "db6", name: "Bicep Curls", muscles: ["biceps"], difficulty: .beginner, videoURL: "https://www.youtube.com/watch?v=ykJmrZ5v0Oo", reps: "12-15", sets: 3, restSeconds: 45, description: "Arm isolation", equipment: .dumbbells, category: .strength, durationSeconds: nil),
            Exercise(id: "db7", name: "Tricep Kickbacks", muscles: ["triceps"], difficulty: .beginner, videoURL: "https://www.youtube.com/watch?v=6SS6K3lAwZ8", reps: "12-15 each", sets: 3, restSeconds: 45, description: "Tricep isolation", equipment: .dumbbells, category: .strength, durationSeconds: nil),
            Exercise(id: "db8", name: "Lateral Raises", muscles: ["shoulders"], difficulty: .beginner, videoURL: "https://www.youtube.com/watch?v=3VcKaXpzqRo", reps: "12-15", sets: 3, restSeconds: 45, description: "Shoulder width builder", equipment: .dumbbells, category: .strength, durationSeconds: nil),
        ],
        .barbell: [
            Exercise(id: "bb1", name: "Barbell Squat", muscles: ["quads", "glutes", "core"], difficulty: .advanced, videoURL: "https://www.youtube.com/watch?v=bEv6CCg2BC8", reps: "8-10", sets: 4, restSeconds: 120, description: "King of leg exercises", equipment: .barbell, category: .strength, durationSeconds: nil),
            Exercise(id: "bb2", name: "Barbell Deadlift", muscles: ["back", "glutes", "hamstrings"], difficulty: .advanced, videoURL: "https://www.youtube.com/watch?v=op9kVnSso6Q", reps: "6-8", sets: 4, restSeconds: 120, description: "Full posterior chain", equipment: .barbell, category: .strength, durationSeconds: nil),
            Exercise(id: "bb3", name: "Barbell Bench Press", muscles: ["chest", "triceps", "shoulders"], difficulty: .intermediate, videoURL: "https://www.youtube.com/watch?v=rT7DgCr-3pg", reps: "8-10", sets: 4, restSeconds: 90, description: "Upper body staple", equipment: .barbell, category: .strength, durationSeconds: nil),
            Exercise(id: "bb4", name: "Barbell Rows", muscles: ["back", "biceps"], difficulty: .intermediate, videoURL: "https://www.youtube.com/watch?v=FWJR5Ve8bnQ", reps: "8-10", sets: 4, restSeconds: 90, description: "Back thickness builder", equipment: .barbell, category: .strength, durationSeconds: nil),
            Exercise(id: "bb5", name: "Overhead Press", muscles: ["shoulders", "triceps"], difficulty: .intermediate, videoURL: "https://www.youtube.com/watch?v=2yjwXTZQDDI", reps: "8-10", sets: 3, restSeconds: 90, description: "Vertical push strength", equipment: .barbell, category: .strength, durationSeconds: nil),
        ],
        .cables: [
            Exercise(id: "cb1", name: "Cable Chest Fly", muscles: ["chest"], difficulty: .intermediate, videoURL: "https://www.youtube.com/watch?v=Iwe6AmxVf7o", reps: "12-15", sets: 3, restSeconds: 60, description: "Chest isolation", equipment: .cables, category: .strength, durationSeconds: nil),
            Exercise(id: "cb2", name: "Cable Row", muscles: ["back", "biceps"], difficulty: .beginner, videoURL: "https://www.youtube.com/watch?v=GZbfZ033f74", reps: "12-15", sets: 3, restSeconds: 60, description: "Seated back work", equipment: .cables, category: .strength, durationSeconds: nil),
            Exercise(id: "cb3", name: "Face Pulls", muscles: ["rear delts", "upper back"], difficulty: .beginner, videoURL: "https://www.youtube.com/watch?v=rep-qVOkqgk", reps: "15-20", sets: 3, restSeconds: 45, description: "Posture and shoulder health", equipment: .cables, category: .strength, durationSeconds: nil),
            Exercise(id: "cb4", name: "Tricep Pushdowns", muscles: ["triceps"], difficulty: .beginner, videoURL: "https://www.youtube.com/watch?v=2-LAMcpzODU", reps: "12-15", sets: 3, restSeconds: 45, description: "Tricep isolation", equipment: .cables, category: .strength, durationSeconds: nil),
            Exercise(id: "cb5", name: "Cable Woodchops", muscles: ["core", "obliques"], difficulty: .intermediate, videoURL: "https://www.youtube.com/watch?v=pAplQXk3dkU", reps: "12 each side", sets: 3, restSeconds: 60, description: "Rotational core strength", equipment: .cables, category: .strength, durationSeconds: nil),
        ],
        .machines: [
            Exercise(id: "mc1", name: "Leg Press", muscles: ["quads", "glutes"], difficulty: .beginner, videoURL: "https://www.youtube.com/watch?v=IZxyjW7MPJQ", reps: "12-15", sets: 3, restSeconds: 90, description: "Safe leg strength builder", equipment: .machines, category: .strength, durationSeconds: nil),
            Exercise(id: "mc2", name: "Chest Press Machine", muscles: ["chest", "triceps"], difficulty: .beginner, videoURL: "https://www.youtube.com/watch?v=xUm0BiZCWlQ", reps: "12-15", sets: 3, restSeconds: 60, description: "Guided chest work", equipment: .machines, category: .strength, durationSeconds: nil),
            Exercise(id: "mc3", name: "Lat Pulldown", muscles: ["back", "biceps"], difficulty: .beginner, videoURL: "https://www.youtube.com/watch?v=CAwf7n6Luuc", reps: "12-15", sets: 3, restSeconds: 60, description: "Upper back width", equipment: .machines, category: .strength, durationSeconds: nil),
            Exercise(id: "mc4", name: "Leg Curl", muscles: ["hamstrings"], difficulty: .beginner, videoURL: "https://www.youtube.com/watch?v=1Tq3QdYUuHs", reps: "12-15", sets: 3, restSeconds: 45, description: "Hamstring isolation", equipment: .machines, category: .strength, durationSeconds: nil),
            Exercise(id: "mc5", name: "Leg Extension", muscles: ["quads"], difficulty: .beginner, videoURL: "https://www.youtube.com/watch?v=YyvSfVjQeL0", reps: "12-15", sets: 3, restSeconds: 45, description: "Quad isolation", equipment: .machines, category: .strength, durationSeconds: nil),
            Exercise(id: "mc6", name: "Shoulder Press Machine", muscles: ["shoulders"], difficulty: .beginner, videoURL: "https://www.youtube.com/watch?v=Wqq43dKW1TU", reps: "12-15", sets: 3, restSeconds: 60, description: "Safe shoulder pressing", equipment: .machines, category: .strength, durationSeconds: nil),
        ],
        .kettlebells: [
            Exercise(id: "kb1", name: "Kettlebell Swings", muscles: ["glutes", "hamstrings", "core"], difficulty: .intermediate, videoURL: "https://www.youtube.com/watch?v=YSxHifyI6s8", reps: "15-20", sets: 3, restSeconds: 60, description: "Hip power and conditioning", equipment: .kettlebells, category: .strength, durationSeconds: nil),
            Exercise(id: "kb2", name: "Goblet Squat (KB)", muscles: ["quads", "glutes"], difficulty: .intermediate, videoURL: "https://www.youtube.com/watch?v=MxsFDhcyFyE", reps: "12-15", sets: 3, restSeconds: 60, description: "Squat with front load", equipment: .kettlebells, category: .strength, durationSeconds: nil),
            Exercise(id: "kb3", name: "Turkish Get-Up", muscles: ["full body"], difficulty: .advanced, videoURL: "https://www.youtube.com/watch?v=0bWRPC6gdPg", reps: "3-5 each side", sets: 2, restSeconds: 90, description: "Full body mobility and strength", equipment: .kettlebells, category: .strength, durationSeconds: nil),
            Exercise(id: "kb4", name: "KB Single Arm Row", muscles: ["back", "biceps"], difficulty: .intermediate, videoURL: "https://www.youtube.com/watch?v=r5dxTV6F5lA", reps: "10-12 each", sets: 3, restSeconds: 60, description: "Unilateral back work", equipment: .kettlebells, category: .strength, durationSeconds: nil),
        ],
        .resistanceBands: [
            Exercise(id: "rb1", name: "Band Pull-Aparts", muscles: ["rear delts", "upper back"], difficulty: .beginner, videoURL: "https://www.youtube.com/watch?v=JObYtU7Y7ag", reps: "15-20", sets: 3, restSeconds: 30, description: "Posture corrector", equipment: .resistanceBands, category: .strength, durationSeconds: nil),
            Exercise(id: "rb2", name: "Banded Squats", muscles: ["quads", "glutes"], difficulty: .beginner, videoURL: "https://www.youtube.com/watch?v=Mb6V6A7EHhw", reps: "15-20", sets: 3, restSeconds: 45, description: "Added squat resistance", equipment: .resistanceBands, category: .strength, durationSeconds: nil),
            Exercise(id: "rb3", name: "Band Rows", muscles: ["back", "biceps"], difficulty: .beginner, videoURL: "https://www.youtube.com/watch?v=LljSS26ptbg", reps: "15-20", sets: 3, restSeconds: 45, description: "Portable back exercise", equipment: .resistanceBands, category: .strength, durationSeconds: nil),
            Exercise(id: "rb4", name: "Band Chest Press", muscles: ["chest", "triceps"], difficulty: .beginner, videoURL: "https://www.youtube.com/watch?v=5BHGqt5cTfo", reps: "15-20", sets: 3, restSeconds: 45, description: "Resistance chest work", equipment: .resistanceBands, category: .strength, durationSeconds: nil),
            Exercise(id: "rb5", name: "Pallof Press", muscles: ["core", "obliques"], difficulty: .beginner, videoURL: "https://www.youtube.com/watch?v=AH_QZLm_0-s", reps: "10-12 each side", sets: 3, restSeconds: 45, description: "Anti-rotation core", equipment: .resistanceBands, category: .strength, durationSeconds: nil),
        ],
        .trx: [
            Exercise(id: "trx1", name: "TRX Row", muscles: ["back", "biceps", "core"], difficulty: .beginner, videoURL: "https://www.youtube.com/watch?v=VLFkrxPXMHQ", reps: "12-15", sets: 3, restSeconds: 60, description: "Adjustable back exercise - step closer for more challenge", equipment: .trx, category: .strength, durationSeconds: nil),
            Exercise(id: "trx2", name: "TRX Chest Press", muscles: ["chest", "triceps", "core"], difficulty: .beginner, videoURL: "https://www.youtube.com/watch?v=yLfMu6mHBCc", reps: "10-12", sets: 3, restSeconds: 60, description: "Suspended push-up variation with core engagement", equipment: .trx, category: .strength, durationSeconds: nil),
            Exercise(id: "trx3", name: "TRX Squat", muscles: ["quads", "glutes"], difficulty: .beginner, videoURL: "https://www.youtube.com/watch?v=2fLlzFqb8bY", reps: "12-15", sets: 3, restSeconds: 60, description: "Assisted squat with balance support - great for joint health", equipment: .trx, category: .strength, durationSeconds: nil),
            Exercise(id: "trx4", name: "TRX Lunge", muscles: ["quads", "glutes", "balance"], difficulty: .intermediate, videoURL: "https://www.youtube.com/watch?v=9cvsb1nejIw", reps: "10 each leg", sets: 3, restSeconds: 60, description: "Single leg strength with stability challenge", equipment: .trx, category: .strength, durationSeconds: nil),
            Exercise(id: "trx5", name: "TRX Y-Fly", muscles: ["shoulders", "upper back"], difficulty: .intermediate, videoURL: "https://www.youtube.com/watch?v=K5t0I-bHbgU", reps: "10-12", sets: 3, restSeconds: 45, description: "Shoulder mobility and rear delt strengthening", equipment: .trx, category: .strength, durationSeconds: nil),
            Exercise(id: "trx6", name: "TRX Bicep Curl", muscles: ["biceps", "core"], difficulty: .beginner, videoURL: "https://www.youtube.com/watch?v=uhWZeKi7xlk", reps: "12-15", sets: 3, restSeconds: 45, description: "Suspended curl with full body tension", equipment: .trx, category: .strength, durationSeconds: nil),
            Exercise(id: "trx7", name: "TRX Tricep Press", muscles: ["triceps", "core"], difficulty: .intermediate, videoURL: "https://www.youtube.com/watch?v=TUkIVHbnWQ0", reps: "10-12", sets: 3, restSeconds: 45, description: "Overhead tricep extension with core stability", equipment: .trx, category: .strength, durationSeconds: nil),
            Exercise(id: "trx8", name: "TRX Plank", muscles: ["core", "shoulders"], difficulty: .intermediate, videoURL: "https://www.youtube.com/watch?v=8cE8g8Kp-cA", reps: "30-45s", sets: 3, restSeconds: 45, description: "Unstable plank for advanced core activation", equipment: .trx, category: .strength, durationSeconds: 40),
            Exercise(id: "trx9", name: "TRX Pike", muscles: ["core", "shoulders"], difficulty: .advanced, videoURL: "https://www.youtube.com/watch?v=DPvT0iV0ICY", reps: "8-10", sets: 3, restSeconds: 60, description: "Advanced core exercise for total abdominal development", equipment: .trx, category: .strength, durationSeconds: nil),
            Exercise(id: "trx10", name: "TRX Hamstring Curl", muscles: ["hamstrings", "glutes"], difficulty: .intermediate, videoURL: "https://www.youtube.com/watch?v=rYKs8P5eBkE", reps: "10-12", sets: 3, restSeconds: 60, description: "Lying hamstring strengthener with hip bridge", equipment: .trx, category: .strength, durationSeconds: nil),
            Exercise(id: "trx11", name: "TRX Single Leg Squat", muscles: ["quads", "glutes", "balance"], difficulty: .advanced, videoURL: "https://www.youtube.com/watch?v=qAT3v_LKTsw", reps: "6-8 each", sets: 3, restSeconds: 90, description: "Assisted pistol squat progression", equipment: .trx, category: .strength, durationSeconds: nil),
            Exercise(id: "trx12", name: "TRX Low Row", muscles: ["back", "biceps"], difficulty: .beginner, videoURL: "https://www.youtube.com/watch?v=4p-XCn0Klmk", reps: "12-15", sets: 3, restSeconds: 60, description: "Horizontal pulling for upper back development", equipment: .trx, category: .strength, durationSeconds: nil),
        ],
    ]
    
    // MARK: - Cardio Exercises
    static let cardioExercises: [Equipment: [Exercise]] = [
        .bodyweight: [
            Exercise(id: "car1", name: "Marching in Place", muscles: ["cardio", "legs"], difficulty: .beginner, videoURL: "https://www.youtube.com/watch?v=vfNd7swY-cQ", reps: "3-5 min", sets: 1, restSeconds: 60, description: "Low impact warm-up cardio", equipment: .bodyweight, category: .cardio, durationSeconds: 240),
            Exercise(id: "car2", name: "Step-ups", muscles: ["legs", "cardio"], difficulty: .beginner, videoURL: "https://www.youtube.com/watch?v=dQqApCGd5Ss", reps: "30s each leg", sets: 3, restSeconds: 45, description: "Using stairs or sturdy platform", equipment: .bodyweight, category: .cardio, durationSeconds: 30),
            Exercise(id: "car3", name: "Shadow Boxing", muscles: ["arms", "cardio", "core"], difficulty: .beginner, videoURL: "https://www.youtube.com/watch?v=Y14k4HYpHvQ", reps: "3-5 min", sets: 1, restSeconds: 60, description: "Fun cardio with arm engagement", equipment: .bodyweight, category: .cardio, durationSeconds: 240),
            Exercise(id: "car4", name: "Modified Jumping Jacks", muscles: ["full body", "cardio"], difficulty: .beginner, videoURL: "https://www.youtube.com/watch?v=c4DAnQ6DtF8", reps: "30-60s", sets: 3, restSeconds: 45, description: "Low impact version - step side to side", equipment: .bodyweight, category: .cardio, durationSeconds: 45),
        ],
        .treadmill: [
            Exercise(id: "tread1", name: "Treadmill Walk", muscles: ["legs", "cardio"], difficulty: .beginner, videoURL: "https://www.youtube.com/watch?v=hLTJjrXe1MI", reps: "20-30 min", sets: 1, restSeconds: 0, description: "Moderate pace walking, 3.0-3.5 mph", equipment: .treadmill, category: .cardio, durationSeconds: 1500),
            Exercise(id: "tread2", name: "Incline Walking", muscles: ["legs", "glutes", "cardio"], difficulty: .intermediate, videoURL: "https://www.youtube.com/watch?v=JM6hPRXj8PY", reps: "15-20 min", sets: 1, restSeconds: 0, description: "5-10% incline, 2.5-3.0 mph", equipment: .treadmill, category: .cardio, durationSeconds: 1200),
        ],
        .bike: [
            Exercise(id: "bike1", name: "Stationary Bike", muscles: ["legs", "cardio"], difficulty: .beginner, videoURL: "https://www.youtube.com/watch?v=nKiXvxuCJKI", reps: "20-30 min", sets: 1, restSeconds: 0, description: "Steady state cycling", equipment: .bike, category: .cardio, durationSeconds: 1500),
        ],
        .rower: [
            Exercise(id: "row1", name: "Rowing Machine", muscles: ["full body", "cardio"], difficulty: .intermediate, videoURL: "https://www.youtube.com/watch?v=H0r-QdJnMBo", reps: "15-20 min", sets: 1, restSeconds: 0, description: "Full body cardio with proper form", equipment: .rower, category: .cardio, durationSeconds: 1200),
        ],
    ]
    
    // MARK: - Flexibility Exercises
    static let flexibilityExercises: [Exercise] = [
        Exercise(id: "flex1", name: "Neck Rolls", muscles: ["neck"], difficulty: .beginner, videoURL: "https://www.youtube.com/watch?v=Khm3yOczJhk", reps: "10 each direction", sets: 1, restSeconds: 15, description: "Gentle neck mobility", equipment: .bodyweight, category: .flexibility, durationSeconds: 60),
        Exercise(id: "flex2", name: "Shoulder Circles", muscles: ["shoulders"], difficulty: .beginner, videoURL: "https://www.youtube.com/watch?v=ZpQnwPiVpwo", reps: "10 each direction", sets: 1, restSeconds: 15, description: "Shoulder mobility", equipment: .bodyweight, category: .flexibility, durationSeconds: 60),
        Exercise(id: "flex3", name: "Chest Stretch", muscles: ["chest"], difficulty: .beginner, videoURL: "https://www.youtube.com/watch?v=9B5LUyJQjOI", reps: "30s each side", sets: 1, restSeconds: 15, description: "Doorway or wall stretch", equipment: .bodyweight, category: .flexibility, durationSeconds: 60),
        Exercise(id: "flex4", name: "Cat-Cow Stretch", muscles: ["spine", "core"], difficulty: .beginner, videoURL: "https://www.youtube.com/watch?v=kqnua4rHVVA", reps: "10-15 cycles", sets: 1, restSeconds: 15, description: "Spinal mobility", equipment: .bodyweight, category: .flexibility, durationSeconds: 90),
        Exercise(id: "flex5", name: "Hip Flexor Stretch", muscles: ["hip flexors"], difficulty: .beginner, videoURL: "https://www.youtube.com/watch?v=YQmpO9VT2X4", reps: "30s each side", sets: 1, restSeconds: 15, description: "Essential for desk workers", equipment: .bodyweight, category: .flexibility, durationSeconds: 60),
        Exercise(id: "flex6", name: "Hamstring Stretch", muscles: ["hamstrings"], difficulty: .beginner, videoURL: "https://www.youtube.com/watch?v=FDwpEdxZ4H4", reps: "30s each side", sets: 1, restSeconds: 15, description: "Seated or standing version", equipment: .bodyweight, category: .flexibility, durationSeconds: 60),
        Exercise(id: "flex7", name: "Quad Stretch", muscles: ["quads"], difficulty: .beginner, videoURL: "https://www.youtube.com/watch?v=WxOFH8G5Nvw", reps: "30s each side", sets: 1, restSeconds: 15, description: "Standing with support if needed", equipment: .bodyweight, category: .flexibility, durationSeconds: 60),
        Exercise(id: "flex8", name: "Calf Stretch", muscles: ["calves"], difficulty: .beginner, videoURL: "https://www.youtube.com/watch?v=aHYK2WaQEfg", reps: "30s each side", sets: 1, restSeconds: 15, description: "Wall or step stretch", equipment: .bodyweight, category: .flexibility, durationSeconds: 60),
        // Foam Rolling
        Exercise(id: "foam1", name: "Foam Roll Quads", muscles: ["quads"], difficulty: .beginner, videoURL: "https://www.youtube.com/watch?v=QzKmNqZcoBk", reps: "60s", sets: 1, restSeconds: 30, description: "Self-myofascial release", equipment: .foamRoller, category: .flexibility, durationSeconds: 60),
        Exercise(id: "foam2", name: "Foam Roll Back", muscles: ["back"], difficulty: .beginner, videoURL: "https://www.youtube.com/watch?v=j6DL-ZMRG-E", reps: "60s", sets: 1, restSeconds: 30, description: "Upper back mobility", equipment: .foamRoller, category: .flexibility, durationSeconds: 60),
        Exercise(id: "foam3", name: "Foam Roll IT Band", muscles: ["it band", "outer thigh"], difficulty: .intermediate, videoURL: "https://www.youtube.com/watch?v=SzlTHYuPH10", reps: "60s each side", sets: 1, restSeconds: 30, description: "Lateral leg release", equipment: .foamRoller, category: .flexibility, durationSeconds: 120),
    ]
    
    // MARK: - Balance Exercises
    static let balanceExercises: [Exercise] = [
        Exercise(id: "bal1", name: "Single Leg Stand", muscles: ["balance", "ankles"], difficulty: .beginner, videoURL: "https://www.youtube.com/watch?v=fp6O5nG_DUE", reps: "30s each leg", sets: 3, restSeconds: 30, description: "Near wall for safety", equipment: .bodyweight, category: .balance, durationSeconds: 30),
        Exercise(id: "bal2", name: "Heel-to-Toe Walk", muscles: ["balance", "coordination"], difficulty: .beginner, videoURL: "https://www.youtube.com/watch?v=5ER_cAHYyRY", reps: "20 steps", sets: 3, restSeconds: 30, description: "Tandem walking pattern", equipment: .bodyweight, category: .balance, durationSeconds: 60),
        Exercise(id: "bal3", name: "Clock Reaches", muscles: ["balance", "hips"], difficulty: .intermediate, videoURL: "https://www.youtube.com/watch?v=1r6nJTp5DUY", reps: "8 each direction", sets: 2, restSeconds: 45, description: "Single leg with reaches", equipment: .bodyweight, category: .balance, durationSeconds: 90),
    ]
    
    // MARK: - Helper Methods
    static func exercisesFor(equipment: Equipment, category: ExerciseCategory) -> [Exercise] {
        switch category {
        case .strength:
            return strengthExercises[equipment] ?? []
        case .cardio:
            return cardioExercises[equipment] ?? []
        case .flexibility:
            return flexibilityExercises.filter { $0.equipment == equipment }
        case .balance:
            return balanceExercises.filter { $0.equipment == equipment }
        }
    }
    
    static func filterByDifficulty(_ exercises: [Exercise], level: FitnessLevel) -> [Exercise] {
        switch level {
        case .beginner:
            return exercises.filter { $0.difficulty == .beginner }
        case .intermediate:
            return exercises.filter { $0.difficulty != .advanced }
        case .advanced:
            return exercises
        }
    }
}
