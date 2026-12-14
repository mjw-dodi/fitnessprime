# CHANGELOG — Phase 3: HealthKit Reads Integration

**Date:** 2026-05-25  
**Spec:** Phase3Spec/INSTRUCTIONS.md  

---

## Summary

Wired existing HealthKit data pipes (HRV, RHR, Sleep, Weight) into the intensity calculation, dashboard display, and daily check-in flow. No new HealthKit read types added — this phase connects infrastructure that already existed.

---

## Modified Files

### `FitnessPrime/Services/HealthKitManager.swift`
- Added `@Published var lastRefreshDate: Date?` property
- Set `lastRefreshDate = Date()` at the end of `fetchAllData()` so `BodyMetricsCard` can display "Updated X ago"

### `FitnessPrime/ViewModels/AppViewModel.swift`
- Added `todaysReadinessAssessment: ReadinessAssessment?` computed property — combines today's check-in with `healthDataSnapshot`, `bloodTestResults`, and `medications`
- Added `todaysIntensity: WorkoutIntensityLevel` computed property — returns `overallReadiness` from the combined assessment, falls back to `.moderate` if no check-in
- Replaced all 4 subjective-only intensity calls (`todaysCheckIn?.recommendedIntensity ?? .moderate`) with `todaysIntensity` (lines 482, 736, 803, 918)

### `FitnessPrime/Views/Dashboard/ReadinessDashboardView.swift`
- Added `@StateObject private var healthKit = HealthKitManager.shared` to `ReadinessDashboardView`
- Added `.refreshable` modifier — pull-to-refresh calls `healthKit.fetchAllData()` and updates `viewModel.healthDataSnapshot`
- Added `.task` modifier — auto-refreshes HealthKit data each time dashboard appears
- Updated `ReadinessScoreCard.intensity` to use `viewModel.todaysIntensity` (was `viewModel.todaysCheckIn?.recommendedIntensity ?? .moderate`)
- Updated `RecommendedWorkoutCard.intensity` to use `viewModel.todaysIntensity` (same fix)
- Inserted `BodyMetricsCard()` and `ReadinessReasoningView()` in main layout — after `ReadinessScoreCard`, before `GymRequirementCard`
- Added `struct BodyMetricsCard` — 2×2 grid of HRV / RHR / Sleep / Weight tiles with colour thresholds for age 50+ and "Updated X ago" timestamp
- Added `struct MetricTile` — reusable tile with icon, value, unit, colour
- Added `struct ReadinessReasoningView` — collapsible `DisclosureGroup` ("Why this readiness?") listing bullet-point reasoning from the `ReadinessAssessment`

### `FitnessPrime/Views/CheckIn/DailyCheckInView.swift`
- Added `struct HealthKitContextBanner` — compact strip showing HRV / RHR / Sleep from `HealthKitManager.shared`; only renders when data is available
- Inserted `HealthKitContextBanner()` between the progress bar and the page `TabView` in `DailyCheckInView`, so objective data is visible while filling in subjective questions

---

## New Files

None — all new structs added within existing files to keep the Xcode project file untouched.

---

## Deviations from Spec

| Deviation | Reason |
|---|---|
| Also updated `ReadinessScoreCard` and `RecommendedWorkoutCard` intensity (not just AppViewModel) | Without these fixes, the displayed intensity badge would still reflect subjective-only data even though the workout generator used combined data |
| `garminData: nil` passed to `ReadinessAssessment` (as instructed) | `viewModel.garminData` exists but spec explicitly says "placeholder" — kept as nil |
| `bloodMarkers: bloodTestResults, medications: medications` (AppViewModel properties) | `UserProfile` does not have these fields; they live on `AppViewModel` directly |

---

## Validation

### Brace Balance

| File | `{` | `}` | Status |
|---|---|---|---|
| `HealthKitManager.swift` | 73 | 73 | ✅ OK |
| `AppViewModel.swift` | 193 | 193 | ✅ OK |
| `ReadinessDashboardView.swift` | 304 | 304 | ✅ OK |
| `DailyCheckInView.swift` | 177 | 177 | ✅ OK |

### Key Grep Checks

- `todaysCheckIn?.recommendedIntensity` remaining in project: **0**
- `todaysIntensity` call sites in AppViewModel: **4** (lines 482, 736, 803, 918)
- `todaysReadinessAssessment` definition: **line 103** of AppViewModel.swift
- `lastRefreshDate` in HealthKitManager: **declared line 94, set line 197**
- New structs in ReadinessDashboardView: **BodyMetricsCard (1279), MetricTile (1365), ReadinessReasoningView (1400)**
- HealthKitContextBanner: **used line 24, defined line 911** of DailyCheckInView.swift

---

## No Xcode Project File Changes Required

All new structs are in existing files. No new `.swift` files created, so no "Add Files to Xcode" step needed for Phase 3.
