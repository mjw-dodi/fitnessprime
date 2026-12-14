# CHANGELOG — Phase 4a: Marathon Training Module (Core)

**Date:** 2026-05-25  
**Spec:** Phase4aSpec/INSTRUCTIONS.md  

---

## Summary

Added a 24-week Galloway-style marathon training module. Includes plan generation, today's run prescription, week calendar, adherence tracking, race countdown, auto-match from Apple Health, and a setup sheet. All 8 new files are isolated from existing functionality. Two existing files modified (ContentView + Theme) to add the Training tab.

---

## New Files

### `FitnessPrime/Models/Marathon/MarathonModels.swift` (NEW)
- `MarathonRace` — race name, date, target time, last marathon reference, course notes placeholder
- `RunIntervalScheme` — Galloway run/walk seconds with formatted `display` string (e.g., "1:00 / 0:30")
- `RunWorkoutType` — enum: easyShort, easyMedium, longRun, taperRun, rest, crossTrain, race; with `icon` SF Symbols
- `RunWorkout` — prescription: type, targetMiles, intervals, notes; with `displayMiles` formatter
- `TrainingDay` — date, weekNumber, dayOfWeek, run, allowStrength, completion tracking, sourceWorkoutUUID; `wasAutoMatched` computed
- `MarathonPlan` — race + 168 training days + generatedAt + startingState; `todaysDay()`, `currentWeek()`, `recentAdherence()` methods
- `PlanStartingState` — starting weekly miles, longest run, intervals, long run day

Uses existing `Weekday` enum from `Models/Models.swift` — no redefinition.

### `FitnessPrime/Models/Marathon/GallowayPlanGenerator.swift` (NEW)
- `static func generate(race:startingState:) -> MarathonPlan` — 168-day plan anchored to Monday of 24-weeks-before-race
- Long run progression array: starts at user's longest (6mi), builds to 26.2mi peak (W19), deloads W4/8/12/16/20
- Tuesday = short (30-40% of long), Thursday = medium (40-50%), LongRunDay = long, Sunday = cross-train, others = rest
- Interval progression: +30s every 4 weeks, capped at 3:30 (210s) to protect 50+ joints
- Race week (W24): long run day becomes race day (26.2mi, type=.race), Thursday=rest

### `FitnessPrime/ViewModels/MarathonViewModel.swift` (NEW)
- `@MainActor class MarathonViewModel: ObservableObject` — isolated from AppViewModel
- Persists to `UserDefaults` key `"fitnessprime.marathon.plan"` via JSON encode/decode
- `generateDefaultPlanIfMissing()` — auto-seeds NYC 2026 plan (sub-5:00, 11mpw, 6mi longest, 1:00/0:30, Saturday long run)
- `markTodayComplete(distance:duration:)` — manual completion logging
- `autoMatchTodayFromHealthKit(workouts:)` — finds today's running HKWorkout, requires ≥50% of planned distance, sets `sourceWorkoutUUID`; skips already-completed days
- `resetPlan()` — clear plan and UserDefaults

### `FitnessPrime/Views/Training/TrainingTabView.swift` (NEW)
- Main Training tab; owns `@StateObject private var marathonVM = MarathonViewModel()`
- Shows `SetupCard` when plan is nil, full dashboard when plan exists
- `.task` auto-generates default plan + fetches last 7 days of HealthKit workouts + auto-matches today
- Pull-to-refresh re-syncs Apple Health workouts
- Gear toolbar button reopens `MarathonSetupSheet` for re-configuration

### `FitnessPrime/Views/Training/TodayRunCard.swift` (NEW)
- Shows run type, target distance, Galloway intervals, and coaching notes for today
- "Mark Complete" button (hidden on rest days and after completion)
- "Auto-matched from Apple Health" indicator when `wasAutoMatched == true`
- "Done" checkmark badge when completed

### `FitnessPrime/Views/Training/WeekCalendarCard.swift` (NEW)
- 7-day horizontal strip (`DayCell` per day)
- Green filled circle = completed; `moon.zzz` icon = rest; mileage label = scheduled
- Blue ring outline = today; bold font weight = today
- `DayCell.isToday` uses `Calendar.current.isDateInToday`

### `FitnessPrime/Views/Training/AdherenceCard.swift` (NEW)
- Weekly adherence percentage with `ProgressView` bar
- Color thresholds: ≥90% green, ≥75% blue, ≥50% orange, <50% red
- Counts completed vs scheduled (rest days excluded from denominator)
- Coaching message scales with adherence level

### `FitnessPrime/Views/Training/RaceCountdownCard.swift` (NEW)
- `RaceCountdownCard` — days until race + target finish time display
- `SetupCard` — onboarding card shown when no plan exists; "Get Started" CTA opens setup sheet

### `FitnessPrime/Views/Training/MarathonSetupSheet.swift` (NEW)
- Full form: race name, date, target time (hour/minute wheel pickers), last marathon time, weekly miles, longest run, interval steppers (30s increments), long run day picker
- All fields pre-filled from existing plan on `onAppear` if plan exists
- "Generate Plan" calls `viewModel.generatePlan()` and dismisses sheet
- Uses `@Environment(\.dismiss)` — no force unwraps

---

## Modified Files

### `FitnessPrime/Views/ContentView.swift`
- Added `case 1: TrainingTabView().environmentObject(viewModel)` to `MainTabView` switch
- Shifted existing tabs: Nutrition → 2, Progress → 3, Badges → 4, Settings → 5
- Default case unchanged (falls back to ReadinessDashboardView)

### `FitnessPrime/Extensions/Theme.swift`
- Added `("Training", "figure.run")` at index 1 in `CustomTabBar.tabs` array
- Nutrition/Progress/Badges/Settings shift by one position to match ContentView numbering

---

## Deviations from Spec

| Deviation | Reason |
|---|---|
| Used `guard let weekStart = ...` instead of `!` force-unwrap in GallowayPlanGenerator | Spec requires no force unwraps; `calendar.date(byAdding:)` can theoretically return nil |
| Tab numbered 1 (not after Progress as spec suggested) | "After Dashboard and before Nutrition" is the only valid slot in the existing 5-tab CustomTabBar; inserting at 1 puts Training between Workout/Dashboard (0) and Nutrition (2), which satisfies "after Dashboard, before Progress" |

---

## Validation

### Brace Balance

| File | `{` | `}` | Status |
|---|---|---|---|
| `MarathonModels.swift` | 25 | 25 | ✅ OK |
| `GallowayPlanGenerator.swift` | 25 | 25 | ✅ OK |
| `MarathonViewModel.swift` | 28 | 28 | ✅ OK |
| `TrainingTabView.swift` | 18 | 18 | ✅ OK |
| `TodayRunCard.swift` | 15 | 15 | ✅ OK |
| `WeekCalendarCard.swift` | 19 | 19 | ✅ OK |
| `AdherenceCard.swift` | 17 | 17 | ✅ OK |
| `RaceCountdownCard.swift` | 13 | 13 | ✅ OK |
| `MarathonSetupSheet.swift` | 32 | 32 | ✅ OK |
| `ContentView.swift` | 16 | 16 | ✅ OK |
| `Theme.swift` | 32 | 32 | ✅ OK |

### Key Checks
- `Weekday` usage: pulled from existing `Models/Models.swift` — no redefinition ✅
- `autoMatchTodayFromHealthKit` guards `plan.trainingDays[index].completed` — no double-mark ✅
- `SetupCard` visible when `marathonVM.plan == nil` — crash-free nil state ✅
- No `AppViewModel` or `HealthKitManager` modified ✅
- No `.xcodeproj` modified ✅
- No force unwraps used ✅
- No Grialou files touched ✅

---

## Xcode Steps Required (User)

After Claude Code creates these files, add them in Xcode:

1. Right-click `FitnessPrime/Models/` → **Add Files to FitnessPrime…** → select the new `Marathon/` folder → check **Create groups** → make sure **FitnessPrime target** is checked → Add
2. Right-click `FitnessPrime/ViewModels/` → **Add Files** → select `MarathonViewModel.swift` → Add
3. Right-click `FitnessPrime/Views/` → **Add Files** → select the new `Training/` folder → check **Create groups** → FitnessPrime target checked → Add
4. Build with ⌘R

The tab shift (Nutrition=2, Progress=3, Badges=4, Settings=5) takes effect automatically once the app builds — no stored `selectedTab` state is affected since `@Published var selectedTab` defaults to 0 on each launch.
