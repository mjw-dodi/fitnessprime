# FITNESS PRIME 2026 v1

## Smart Personal Training for Men 50+

A comprehensive iOS fitness app that adapts workouts based on your daily readiness, equipment, and location.

---

## 🆕 What's New in 2026 v1

### Visual Exercise Guide
- ✨ **Animated Stick Figures** - See the movement pattern at a glance
- 📝 **Quick Cues** - Short, actionable instructions for each exercise
- 💪 **Muscle Badges** - Color-coded tags showing target muscles
- 💡 **Form Tips** - Expandable detailed guidance for key exercises
- 🎬 **YouTube links** - Still available if you need the full tutorial

### Bug Fixes
- ✅ **Workout generation fixed** - Now generates proper full workouts (8-10 exercises for 40-50 min)
- ✅ **Location equipment working** - Workouts properly use your customized equipment per location
- ✅ **Settings Preferences interactive** - All rows tappable (location, workout days, fitness level)
- ✅ **Terms of Service** - Opens proper TOS document
- ✅ **Privacy Policy** - Opens proper privacy policy
- ✅ **Contact Support** - Opens email to mike@fitnessprime.app

### Location System
- 🏠 **4 Custom Home Locations** - Kring, New York, Bamboo, Convent
- 🏨 **Hotel Gym Options** - "Hotel (has gym)" vs "Hotel (no gym)" when traveling
- 📋 **Workout Preview** - See exercise list and equipment before starting
- 🔄 **Quick Location Switch** - Tap location badge on dashboard to change

---

## 📱 Exercise Display

Each exercise now shows:

```
┌─────────────────────────────────────┐
│     [Animated Stick Figure]         │
│           ↕️ moving                  │
├─────────────────────────────────────┤
│        GOBLET SQUAT                 │
│                                     │
│  "Hold at chest, sit deep,          │
│   drive up through heels"           │
│                                     │
│  [Quads] [Glutes] [Core]            │
├─────────────────────────────────────┤
│  Sets: 3  |  Reps: 12  |  Rest: 90s │
├─────────────────────────────────────┤
│  🏋️ Dumbbells                       │
│                                     │
│  💡 Form Tip (tap to expand)        │
│                                     │
│      ▶️ Watch Full Tutorial          │
└─────────────────────────────────────┘
```

---

## 🏋️ How Workouts Work

### Exercise Count by Intensity

| Readiness | Intensity | Main Exercises | Duration |
|-----------|-----------|----------------|----------|
| 80-100 | Full | 10 exercises | 50 min |
| 65-80 | Moderate | 8 exercises | 40 min |
| 50-65 | Light | 6 exercises | 30 min |
| 30-50 | Recovery | 4 exercises | 20 min |
| 0-30 | Rest Day | - | - |

---

## 📋 Setup Instructions

1. **Unzip** the `FitnessPrime-2026-v1.zip` file
2. **Open** `FitnessPrime.xcodeproj` in Xcode 15+
3. **Select your Team** in Signing & Capabilities
4. **Add HealthKit capability** (+ Capability → HealthKit)
5. **Run** on device (⌘R)

### Xcode Quick Reference

| Action | Shortcut |
|--------|----------|
| Run | ⌘R |
| Stop | ⌘. |
| Clean | ⌘⇧K |

---

## 📂 Project Structure

```
FitnessPrime/
├── Models/
│   ├── Models.swift              
│   ├── QuickCues.swift           # NEW: Quick cues + form tips
│   ├── ExerciseDatabase.swift    
│   └── DailyCheckIn.swift        
├── ViewModels/
│   └── AppViewModel.swift        
├── Views/
│   ├── Workout/
│   │   ├── WorkoutActiveView.swift
│   │   └── ExerciseAnimations.swift  # NEW: Stick figure animations
│   ├── Dashboard/                
│   └── Settings/                 
├── Utilities/
│   └── FlowLayout.swift          
└── Services/
    └── HealthKitManager.swift    
```

---

## Requirements

- iOS 17.0+
- Xcode 15.0+
- iPhone with HealthKit support
- Apple Developer Account (free works, paid for iCloud sync)

---

Built with ❤️ for the 50+ fitness community
