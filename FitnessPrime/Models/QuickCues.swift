import Foundation

// MARK: - Quick Cues for Exercises
// Short, actionable instructions you can glance at and understand

struct QuickCues {
    static func cue(for exerciseId: String) -> String {
        cues[exerciseId] ?? "Focus on form, breathe steady"
    }
    
    private static let cues: [String: String] = [
        // Bodyweight Strength
        "bw1": "Chest to floor, push up. Keep core tight.",
        "bw2": "Sit back like a chair, knees over toes, stand.",
        "bw3": "Flat back, squeeze core, hold steady.",
        "bw4": "Squeeze glutes, lift hips, lower slowly.",
        "bw5": "Lean in, push away. Great for building up.",
        "bw6": "Lower until arms at 90°, push up.",
        "bw7": "Lift arms & legs together, squeeze back.",
        "bw8": "Step forward, drop back knee, push back up.",
        
        // Dumbbells
        "db1": "Lower to chest, press up, don't lock elbows.",
        "db2": "Pull elbow back, squeeze shoulder blade.",
        "db3": "Hold at chest, sit deep, drive up through heels.",
        "db4": "Press overhead, lower to ears, repeat.",
        "db5": "Hinge at hips, flat back, pull through heels.",
        "db6": "Keep elbows still, curl up, lower slowly.",
        "db7": "Extend arm back, squeeze tricep, lower.",
        "db8": "Slight bend in elbow, raise to shoulder height.",
        
        // Barbell
        "bb1": "Bar on upper back, sit deep, drive up.",
        "bb2": "Hinge, grab bar, drive hips forward to stand.",
        "bb3": "Lower to chest, pause, press up.",
        "bb4": "Bent over, pull to belly button, squeeze.",
        "bb5": "Press overhead, lock out, lower behind head.",
        
        // Cables
        "cb1": "Arms wide, bring together, squeeze chest.",
        "cb2": "Sit tall, pull to stomach, squeeze back.",
        "cb3": "Pull to face, squeeze rear delts, hold.",
        "cb4": "Elbows at sides, push down, squeeze triceps.",
        "cb5": "Rotate through core, control the weight.",
        
        // Resistance Bands
        "rb1": "Step on band, curl up, control the descent.",
        "rb2": "Pull band apart, squeeze shoulder blades.",
        "rb3": "Step on band, press overhead, lower slow.",
        "rb4": "Step on band, squat down, stand up.",
        "rb5": "Press out, resist rotation, hold 2 sec.",
        
        // TRX/Suspension
        "trx1": "Lean back, pull chest to handles, lower.",
        "trx2": "Lean forward, push away, control return.",
        "trx3": "Hold straps, squat deep, stand up.",
        "trx4": "One foot in strap, lunge down, push up.",
        "trx5": "Arms in Y shape, squeeze upper back.",
        "trx6": "Curl handles to shoulders, lower slow.",
        "trx7": "Extend arms overhead, bend at elbow.",
        "trx8": "Feet in straps, hold plank, stay tight.",
        "trx9": "Feet in straps, pike hips up, lower.",
        "trx10": "Heels in straps, curl heels to glutes.",
        "trx11": "One leg squat with strap support.",
        "trx12": "Pull chest to handles, elbows wide.",
        
        // Kettlebells
        "kb1": "Hike bell back, snap hips, float bell up.",
        "kb2": "Start on ground, stand up, reverse it.",
        "kb3": "Hold at chest, squat deep, stand tall.",
        "kb4": "Press overhead, lower with control.",
        "kb5": "Hinge, row bell up, lower to ground.",
        
        // Cardio
        "car1": "Lift knees high, pump arms, stay tall.",
        "car2": "Step up fully, drive through heel, step down.",
        "car3": "Jab, cross, keep moving, protect face.",
        "car4": "Step side to side, arms up and down.",
        "tread1": "Walk at brisk pace, 3.0-3.5 mph.",
        "tread2": "Incline up, shorter steps, lean slightly forward.",
        "bike1": "Steady cadence, adjust resistance for effort.",
        "row1": "Push with legs first, then pull with arms.",
        
        // Flexibility
        "flex1": "Tilt ear to shoulder, hold 30 sec each side.",
        "flex2": "Arm across chest, gentle pull, hold.",
        "flex3": "Arch back up (cat), drop belly down (cow).",
        "flex4": "Kneel, push hips forward, feel front hip stretch.",
        "flex5": "Reach for toes, keep back flat, hold.",
        "flex6": "Grab ankle behind you, pull heel to glute.",
        "flex7": "Sit, twist to one side, hold, switch.",
        "flex8": "Knees fall to sides, soles together, relax.",
        
        // Balance
        "bal1": "Lift one foot, hold 30 sec, switch.",
        "bal2": "Heel in front of toe, walk a line.",
        "bal3": "Stand on one leg, reach arms in directions.",
    ]
}

// MARK: - Exercise Form Tips
// Longer tips for when user wants more detail
struct FormTips {
    static func tip(for exerciseId: String) -> String? {
        tips[exerciseId]
    }
    
    private static let tips: [String: String] = [
        "bw1": "Keep your body in a straight line from head to heels. Don't let hips sag or pike up. If too hard, drop to knees.",
        "bw2": "Weight in heels, chest up, knees tracking over toes. Go as deep as comfortable while maintaining good form.",
        "bw3": "Engage your core by pulling belly button toward spine. Don't hold your breath - breathe normally.",
        "db3": "The goblet position helps keep you upright. Push knees out, don't let them cave in.",
        "db5": "This is a hip hinge, not a squat. Push hips back, keep the bar close to your legs.",
        "bb1": "Bar should rest on upper traps, not your neck. Brace core before descending.",
        "bb2": "Start with hips high, push floor away with legs, then lock out hips at top.",
    ]
}
