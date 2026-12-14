import Foundation

// MARK: - Training Philosophy & Methodology
// Based on Tim Ferriss's "4-Hour Body", Pavel Tsatsouline, Dr. Peter Attia, and other evidence-based approaches

struct TrainingMethodology {
    
    // MARK: - Tim Ferriss Principles (4-Hour Body)
    struct FerrissPrinciples {
        
        /// Minimum Effective Dose - The smallest dose that will produce a desired outcome
        static let minimumEffectiveDose = """
        Do the least necessary, not the most possible. More is not better.
        For strength: 2-3 sessions per week is optimal for men 50+
        For muscle: 80% of results come from 20% of exercises
        Focus on compound movements that work multiple muscle groups.
        """
        
        /// Key exercises that deliver 80% of results
        static let paretoExercises = [
            "Kettlebell Swing",      // Posterior chain, conditioning
            "Turkish Get-Up",        // Full body mobility & strength
            "Deadlift",              // Posterior chain king
            "Squat",                 // Lower body foundation
            "Bench Press",           // Upper push
            "Row",                   // Upper pull
            "Farmer's Carry",        // Grip, core, conditioning
        ]
        
        /// Slow-carb diet principles for body recomposition
        static let nutritionRules = [
            "Avoid white carbohydrates (bread, rice, pasta, potatoes)",
            "Eat the same few meals repeatedly",
            "Don't drink calories (no juice, soda, milk)",
            "Take one day off per week (cheat day)",
            "Eat protein within 30 minutes of waking",
            "Eat 20-30g protein per meal",
        ]
        
        /// Recovery optimization
        static let recoveryProtocols = [
            "Cold exposure (cold showers, ice baths) post-workout",
            "10-minute walks after meals for blood sugar control",
            "Sleep 7-9 hours - non-negotiable for recovery",
            "Deload week every 4-6 weeks",
        ]
    }
    
    // MARK: - Age-Optimized Training (50+ Considerations)
    struct AgeOptimizedTraining {
        
        /// Recovery multiplier based on age
        static func recoveryMultiplier(age: Int) -> Double {
            switch age {
            case 50...54: return 1.2
            case 55...59: return 1.3
            case 60...64: return 1.5
            case 65...69: return 1.7
            case 70...74: return 2.0
            case 75...: return 2.5
            default: return 1.0
            }
        }
        
        /// Warm-up duration increases with age
        static func warmupDuration(age: Int) -> Int {
            let base = 5 // minutes
            let additional = (age - 50) / 5 * 2
            return base + additional
        }
        
        /// Priority areas for 50+ men
        static let priorityAreas = [
            "Hip mobility - sitting destroys hip flexors",
            "Thoracic spine mobility - prevents rounded shoulders",
            "Grip strength - correlates with longevity",
            "Balance - fall prevention becomes critical",
            "Muscle preservation - lose 3-5% per decade after 30",
        ]
        
        /// Exercises to approach with caution
        static let cautionExercises = [
            "Heavy barbell back squats - consider goblet or front squats",
            "Behind-the-neck presses - shoulder impingement risk",
            "Upright rows - shoulder impingement risk",
            "Deep box jumps - achilles and joint stress",
            "Heavy deadlifts without proper form mastery",
        ]
    }
    
    // MARK: - Sleep-Based Intensity Adjustment
    struct SleepBasedAdjustment {
        
        /// Returns intensity multiplier based on sleep quality and duration
        static func intensityMultiplier(hoursSlept: Double, sleepQuality: SleepQuality) -> Double {
            var multiplier = 1.0
            
            // Hours adjustment
            switch hoursSlept {
            case 0..<5:
                multiplier = 0.5 // Rest day recommended
            case 5..<6:
                multiplier = 0.65
            case 6..<7:
                multiplier = 0.8
            case 7..<8:
                multiplier = 1.0
            case 8..<9:
                multiplier = 1.0
            case 9...:
                multiplier = 0.95 // Oversleep can indicate illness
            default:
                multiplier = 1.0
            }
            
            // Quality adjustment
            switch sleepQuality {
            case .poor:
                multiplier *= 0.7
            case .fair:
                multiplier *= 0.85
            case .good:
                multiplier *= 1.0
            case .excellent:
                multiplier *= 1.05
            }
            
            return min(max(multiplier, 0.4), 1.1) // Cap between 40% and 110%
        }
        
        /// Workout type recommendation based on recovery state
        static func recommendedWorkoutType(intensityMultiplier: Double) -> WorkoutIntensityLevel {
            switch intensityMultiplier {
            case 0..<0.5:
                return .restDay
            case 0.5..<0.7:
                return .recovery // Light mobility, walking
            case 0.7..<0.85:
                return .light // Reduced volume/intensity
            case 0.85..<1.0:
                return .moderate
            case 1.0...:
                return .full
            default:
                return .moderate
            }
        }
    }
    
    // MARK: - HRV-Based Training Readiness
    struct HRVBasedTraining {
        
        /// Interpret HRV relative to personal baseline
        static func readinessScore(currentHRV: Double, baselineHRV: Double) -> TrainingReadiness {
            let percentOfBaseline = currentHRV / baselineHRV
            
            switch percentOfBaseline {
            case 0..<0.85:
                return .compromised // Stress, illness, or overtraining
            case 0.85..<0.95:
                return .belowBaseline
            case 0.95..<1.05:
                return .baseline
            case 1.05..<1.15:
                return .aboveBaseline
            case 1.15...:
                return .optimal
            default:
                return .baseline
            }
        }
    }
    
    // MARK: - Travel Adaptations
    struct TravelAdaptations {
        
        /// Hotel/travel-friendly workout options
        static let noEquipmentExercises = [
            "Push-up variations (regular, diamond, pike)",
            "Bodyweight squats and lunges",
            "Plank variations",
            "Glute bridges",
            "Wall sits",
            "Towel rows (using door)",
            "Chair dips",
            "Single-leg Romanian deadlifts",
        ]
        
        /// Minimal equipment that travels well
        static let travelEquipment = [
            "Resistance bands (multiple strengths)",
            "TRX or suspension trainer",
            "Jump rope",
            "Lacrosse ball for mobility",
        ]
        
        /// Jet lag and timezone considerations
        static func jetLagRecoveryDays(timezoneChange: Int) -> Int {
            // Rule of thumb: 1 day per timezone crossed
            return abs(timezoneChange)
        }
        
        /// Workout timing for travel
        static let travelTips = [
            "Train in morning at destination to help reset circadian rhythm",
            "Reduce intensity by 20-30% first 2 days after long flight",
            "Prioritize mobility and walking over intense training",
            "Stay hydrated - flying is dehydrating",
            "Expose yourself to natural light at destination",
        ]
    }
    
    // MARK: - Blood Marker Considerations
    struct BloodMarkerGuidance {
        
        /// Exercise modifications based on common blood markers
        static func recommendations(for marker: BloodMarker, value: Double) -> [String] {
            switch marker {
            case .testosterone:
                if value < 300 { // ng/dL, low
                    return [
                        "Focus on compound lifts (squats, deadlifts) - naturally boost T",
                        "Keep workouts under 45-60 minutes",
                        "Prioritize sleep - critical for hormone production",
                        "Consider discussing TRT with doctor if lifestyle changes don't help",
                    ]
                }
                return []
                
            case .cortisol:
                if value > 20 { // mcg/dL, high - chronic stress
                    return [
                        "Reduce workout volume and intensity",
                        "Add more recovery days",
                        "Include meditation or breathing exercises",
                        "Avoid training fasted",
                        "Consider adaptogenic supplements (ashwagandha)",
                    ]
                }
                return []
                
            case .vitaminD:
                if value < 30 { // ng/mL, insufficient
                    return [
                        "Supplement with D3 (work with doctor on dosing)",
                        "Low D linked to muscle weakness and injury risk",
                        "Get 10-15 min midday sun when possible",
                    ]
                }
                return []
                
            case .hba1c:
                if value > 5.7 { // Pre-diabetic range
                    return [
                        "Prioritize resistance training - improves insulin sensitivity",
                        "Add post-meal walks (10-15 min)",
                        "Consider glucose monitor to see food responses",
                        "Focus on slow-carb eating principles",
                    ]
                }
                return []
                
            case .crp:
                if value > 3.0 { // High inflammation
                    return [
                        "Reduce training intensity until inflammation decreases",
                        "Focus on anti-inflammatory foods",
                        "Ensure adequate omega-3 intake",
                        "May indicate overtraining or underlying condition",
                    ]
                }
                return []
                
            case .ferritin:
                if value < 30 { // Low iron stores
                    return [
                        "Low energy and poor recovery likely",
                        "Discuss iron supplementation with doctor",
                        "Reduce high-intensity training until resolved",
                    ]
                } else if value > 300 { // High - possible inflammation
                    return [
                        "Elevated ferritin can indicate inflammation",
                        "Consider donating blood if appropriate",
                        "Work with doctor to investigate cause",
                    ]
                }
                return []
                
            case .tsh:
                if value > 4.0 { // Hypothyroid
                    return [
                        "Sluggish thyroid affects energy and recovery",
                        "Work with doctor on thyroid optimization",
                        "May need to reduce training volume",
                    ]
                } else if value < 0.5 { // Hyperthyroid
                    return [
                        "Overactive thyroid can cause muscle wasting",
                        "Reduce intensity until controlled",
                        "Prioritize rest and recovery",
                    ]
                }
                return []
            }
        }
    }
    
    // MARK: - Medication Considerations
    struct MedicationConsiderations {
        
        static func exerciseGuidance(for medication: MedicationType) -> MedicationExerciseGuidance {
            switch medication {
            case .betaBlocker:
                return MedicationExerciseGuidance(
                    medication: "Beta Blockers (e.g., Metoprolol, Atenolol)",
                    warnings: [
                        "Heart rate will NOT accurately reflect exertion",
                        "Cannot use heart rate zones for training",
                        "May experience fatigue and reduced performance",
                    ],
                    recommendations: [
                        "Use Rate of Perceived Exertion (RPE) instead of HR",
                        "Stay at conversational pace for cardio",
                        "Allow extra recovery between sets",
                        "Stay well hydrated",
                    ],
                    hrZonesAffected: true
                )
                
            case .statin:
                return MedicationExerciseGuidance(
                    medication: "Statins (e.g., Lipitor, Crestor)",
                    warnings: [
                        "May cause muscle pain, weakness, or cramps",
                        "Risk of rhabdomyolysis with extreme exertion",
                    ],
                    recommendations: [
                        "Report any unusual muscle pain to doctor",
                        "Consider CoQ10 supplement (discuss with doctor)",
                        "Build up intensity gradually",
                        "Ensure adequate protein intake for muscle repair",
                    ],
                    hrZonesAffected: false
                )
                
            case .bloodThinner:
                return MedicationExerciseGuidance(
                    medication: "Blood Thinners (e.g., Warfarin, Eliquis)",
                    warnings: [
                        "Increased bleeding risk with injury",
                        "Avoid contact sports and high-fall-risk activities",
                    ],
                    recommendations: [
                        "Avoid exercises with high injury risk",
                        "Use machines over free weights for safety",
                        "Keep emergency contact information handy",
                        "Consider wearing medical ID",
                    ],
                    hrZonesAffected: false
                )
                
            case .diabetesMedication:
                return MedicationExerciseGuidance(
                    medication: "Diabetes Medications (e.g., Metformin, Insulin)",
                    warnings: [
                        "Risk of hypoglycemia during/after exercise",
                        "Blood sugar can drop significantly",
                    ],
                    recommendations: [
                        "Check blood sugar before, during, and after exercise",
                        "Keep fast-acting glucose nearby (juice, glucose tabs)",
                        "Don't exercise if blood sugar is below 100 mg/dL",
                        "Adjust medication timing with doctor if needed",
                        "Post-meal training may be beneficial",
                    ],
                    hrZonesAffected: false
                )
                
            case .bloodPressureMedication:
                return MedicationExerciseGuidance(
                    medication: "Blood Pressure Medications (various)",
                    warnings: [
                        "May cause dizziness, especially with position changes",
                        "Risk of orthostatic hypotension",
                    ],
                    recommendations: [
                        "Rise slowly from floor exercises",
                        "Avoid exercises with head below heart initially",
                        "Stay well hydrated",
                        "Avoid breath-holding (Valsalva maneuver)",
                    ],
                    hrZonesAffected: true
                )
                
            case .thyroidMedication:
                return MedicationExerciseGuidance(
                    medication: "Thyroid Medications (e.g., Synthroid)",
                    warnings: [
                        "Exercise performance varies with thyroid levels",
                        "May take weeks to stabilize after dose changes",
                    ],
                    recommendations: [
                        "If recently adjusted, take it easier for 2-4 weeks",
                        "Monitor energy levels and adjust accordingly",
                        "Well-controlled thyroid should allow normal training",
                    ],
                    hrZonesAffected: false
                )
                
            case .antiInflammatory:
                return MedicationExerciseGuidance(
                    medication: "NSAIDs (e.g., Ibuprofen, Naproxen)",
                    warnings: [
                        "May mask pain signals from injury",
                        "Can affect muscle adaptation if used chronically",
                    ],
                    recommendations: [
                        "Avoid taking before workouts (masks warning signs)",
                        "Use sparingly - may blunt training adaptations",
                        "Consider alternatives like ice, compression",
                    ],
                    hrZonesAffected: false
                )
                
            case .antidepressant:
                return MedicationExerciseGuidance(
                    medication: "Antidepressants (SSRIs, SNRIs)",
                    warnings: [
                        "Some cause weight gain or fatigue",
                        "May affect thermoregulation",
                    ],
                    recommendations: [
                        "Exercise is beneficial for mental health",
                        "Start slowly if new to medication",
                        "Stay well hydrated (some cause sweating)",
                        "Morning exercise may help with energy",
                    ],
                    hrZonesAffected: false
                )
            }
        }
    }
}

// MARK: - Supporting Types

enum SleepQuality: String, Codable, CaseIterable {
    case poor = "Poor"
    case fair = "Fair"
    case good = "Good"
    case excellent = "Excellent"
    
    var emoji: String {
        switch self {
        case .poor: return "😴"
        case .fair: return "😐"
        case .good: return "🙂"
        case .excellent: return "😊"
        }
    }
}

enum WorkoutIntensityLevel: String, Codable {
    case restDay = "Rest Day"
    case recovery = "Recovery"
    case light = "Light"
    case moderate = "Moderate"
    case full = "Full Intensity"
    
    var description: String {
        switch self {
        case .restDay: return "Take the day off. Your body needs it."
        case .recovery: return "Light mobility, walking, or gentle yoga only."
        case .light: return "Reduced weight (60-70% normal), fewer sets."
        case .moderate: return "Normal workout with slightly reduced intensity."
        case .full: return "Train at full capacity. You're recovered!"
        }
    }
    
    var color: String {
        switch self {
        case .restDay: return "red"
        case .recovery: return "orange"
        case .light: return "yellow"
        case .moderate: return "blue"
        case .full: return "green"
        }
    }
}

enum TrainingReadiness: String, Codable {
    case compromised = "Compromised"
    case belowBaseline = "Below Baseline"
    case baseline = "Baseline"
    case aboveBaseline = "Above Baseline"
    case optimal = "Optimal"
}

enum BloodMarker: String, Codable, CaseIterable, Identifiable {
    case testosterone = "Testosterone"
    case cortisol = "Cortisol"
    case vitaminD = "Vitamin D"
    case hba1c = "HbA1c"
    case crp = "CRP (Inflammation)"
    case ferritin = "Ferritin"
    case tsh = "TSH (Thyroid)"
    
    var id: String { rawValue }
    
    var unit: String {
        switch self {
        case .testosterone: return "ng/dL"
        case .cortisol: return "mcg/dL"
        case .vitaminD: return "ng/mL"
        case .hba1c: return "%"
        case .crp: return "mg/L"
        case .ferritin: return "ng/mL"
        case .tsh: return "mIU/L"
        }
    }
    
    var normalRange: String {
        switch self {
        case .testosterone: return "300-1000"
        case .cortisol: return "5-25"
        case .vitaminD: return "30-100"
        case .hba1c: return "< 5.7"
        case .crp: return "< 1.0"
        case .ferritin: return "30-300"
        case .tsh: return "0.5-4.0"
        }
    }
}

enum MedicationType: String, Codable, CaseIterable, Identifiable {
    case betaBlocker = "Beta Blocker"
    case statin = "Statin"
    case bloodThinner = "Blood Thinner"
    case diabetesMedication = "Diabetes Medication"
    case bloodPressureMedication = "Blood Pressure Medication"
    case thyroidMedication = "Thyroid Medication"
    case antiInflammatory = "Anti-Inflammatory (NSAID)"
    case antidepressant = "Antidepressant"
    
    var id: String { rawValue }
    
    var icon: String {
        switch self {
        case .betaBlocker: return "heart.fill"
        case .statin: return "drop.fill"
        case .bloodThinner: return "bandage.fill"
        case .diabetesMedication: return "cross.vial.fill"
        case .bloodPressureMedication: return "waveform.path.ecg"
        case .thyroidMedication: return "pills.fill"
        case .antiInflammatory: return "flame.fill"
        case .antidepressant: return "brain.head.profile"
        }
    }
}

struct MedicationExerciseGuidance {
    let medication: String
    let warnings: [String]
    let recommendations: [String]
    let hrZonesAffected: Bool
}

// MARK: - Blood Test Result
struct BloodTestResult: Codable, Identifiable {
    let id: UUID
    let marker: BloodMarker
    let value: Double
    let testDate: Date
    let notes: String?
    
    init(id: UUID = UUID(), marker: BloodMarker, value: Double, testDate: Date = Date(), notes: String? = nil) {
        self.id = id
        self.marker = marker
        self.value = value
        self.testDate = testDate
        self.notes = notes
    }
}

// MARK: - User Medication
struct UserMedication: Codable, Identifiable {
    let id: UUID
    let type: MedicationType
    let name: String // Specific medication name
    let dosage: String?
    let notes: String?
    
    init(id: UUID = UUID(), type: MedicationType, name: String, dosage: String? = nil, notes: String? = nil) {
        self.id = id
        self.type = type
        self.name = name
        self.dosage = dosage
        self.notes = notes
    }
}
