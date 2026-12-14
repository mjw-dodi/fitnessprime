# Phase 3 Spec — HealthKit Reads Integration

**For: Claude Sonnet via Claude Code**
**Project: FITNESS PRIME 2026 v1 (Swift/SwiftUI iOS app)**
**Estimated effort: 60-90 minutes**

---

## Mission

The app **already fetches HRV, resting heart rate, sleep, weight, and external workouts from HealthKit**. But the data is essentially unused — not displayed prominently on the dashboard, and the daily readiness/intensity calculation completely ignores it.

**Phase 3 wires the existing pipes together.** No new HealthKit reads needed; everything exists in `HealthKitManager.swift`.

What you'll deliver:
1. Auto-refresh HealthKit data when dashboard appears + pull-to-refresh
2. New "Body Metrics" card on dashboard showing HRV / RHR / Sleep / Weight
3. Wire `ReadinessAssessment.overallReadiness` into intensity calculation (replaces subjective-only `todaysCheckIn?.recommendedIntensity`)
4. "Why this readiness?" reasoning so user sees what data influenced today's score
5. Display HealthKit data alongside subjective questions in daily check-in flow

---

## Critical Context

### What already exists (DO NOT REBUILD)

**`Services/HealthKitManager.swift`** has these methods working:
- `requestAuthorization()` — already wired
- `fetchAllData()` — calls all fetches in parallel
- `fetchHRV()` — populates `latestHRV`
- `fetchRestingHeartRate()` — populates `latestRestingHeartRate`
- `fetchSleepData()` — populates `latestSleepHours`
- `fetchWeight()` — populates `latestWeight`
- `fetchSteps()` — populates `todaySteps`
- `fetchExternalWorkouts(days:)` — populates `recentExternalWorkouts`, `thisWeekExternalWorkouts`
- `getHealthSnapshot()` — returns `HealthDataSnapshot`

**`Models/DailyCheckIn.swift`** has these structs already defined:
- `HealthDataSnapshot` (line 332)
- `ReadinessAssessment` (line 389) — has `overallReadiness` computed property that ALREADY combines `checkIn.readinessScore` + HRV + RHR + Garmin Body Battery + medications + blood markers

### The actual problem

Run this grep — it tells the whole story:

```bash
grep -n "recommendedIntensity\|overallReadiness" ViewModels/AppViewModel.swift
```

You'll find `todaysCheckIn?.recommendedIntensity` used at **4 locations** (approximately lines 467, 746, 813, 928). These all use **only subjective check-in data**. The objective HRV/RHR/sleep data is fetched but **never feeds the intensity decision**.

Similarly:
```bash
grep -n "healthData\|healthKit\.lat" Views/Dashboard/ReadinessDashboardView.swift
```

Returns nothing. The Dashboard doesn't display HRV, RHR, sleep, or weight **anywhere**.

---

## Implementation Steps

### Step 1: Add a method to AppViewModel that returns the ReadinessAssessment

In `ViewModels/AppViewModel.swift`, add this computed property near `todaysCheckIn`:

```swift
/// Combines today's subjective check-in with objective HealthKit data
/// to produce a comprehensive readiness assessment.
/// Returns nil if no check-in has been done today.
var todaysReadinessAssessment: ReadinessAssessment? {
    guard let checkIn = todaysCheckIn else { return nil }
    
    return ReadinessAssessment(
        checkIn: checkIn,
        healthData: healthDataSnapshot,
        garminData: nil,  // Garmin Body Battery not yet exposed; placeholder
        bloodMarkers: profile.bloodTestResults,
        medications: profile.medications
    )
}

/// The intensity to use for today's workouts — uses combined readiness
/// (subjective + objective) when check-in exists, falls back to moderate.
var todaysIntensity: WorkoutIntensityLevel {
    todaysReadinessAssessment?.overallReadiness ?? .moderate
}
```

**Note**: Check the exact field names of `UserProfile` for `bloodTestResults` and `medications`. If they're named differently (e.g., `profile.bloodTests`), use the actual field names. If they don't exist on `UserProfile`, pass empty arrays: `bloodMarkers: []`, `medications: []`.

### Step 2: Replace the 4 subjective-only intensity calls

In `ViewModels/AppViewModel.swift`, find and replace each instance:

**FROM**:
```swift
let intensity = todaysCheckIn?.recommendedIntensity ?? .moderate
```

**TO**:
```swift
let intensity = todaysIntensity
```

And:

**FROM**:
```swift
switch todaysCheckIn?.recommendedIntensity ?? .moderate {
```

**TO**:
```swift
switch todaysIntensity {
```

Verify with grep after editing:
```bash
grep -n "todaysCheckIn?.recommendedIntensity" ViewModels/AppViewModel.swift
# Should return 0 results
```

### Step 3: Add HealthKit auto-refresh on dashboard appear

In `Views/Dashboard/ReadinessDashboardView.swift`, find the existing `@StateObject private var healthKit = HealthKitManager.shared` (around line 286).

Add a `.refreshable` modifier and `.task` to the main ScrollView so:
- HealthKit auto-refreshes when dashboard appears
- User can pull-to-refresh

Find the outermost `ScrollView` in `ReadinessDashboardView` (the main one, not nested ones in subviews). Add:

```swift
.refreshable {
    await healthKit.fetchAllData()
    viewModel.healthDataSnapshot = healthKit.getHealthSnapshot()
}
.task {
    // Auto-refresh once per dashboard appear
    await healthKit.fetchAllData()
    viewModel.healthDataSnapshot = healthKit.getHealthSnapshot()
}
```

**Important**: Use `.task`, not `.onAppear` — `.task` is async-aware and won't block the UI.

### Step 4: Create a "Body Metrics" card on the dashboard

In `Views/Dashboard/ReadinessDashboardView.swift`, add a new card view. Insert it after the readiness score display but before the workout content section. Use the existing dashboard styling (look at how `WorkoutContent` and other cards are styled).

Create a new struct in the same file (or a new file `BodyMetricsCard.swift` in `Views/Dashboard/`):

```swift
struct BodyMetricsCard: View {
    @EnvironmentObject var viewModel: AppViewModel
    @StateObject private var healthKit = HealthKitManager.shared
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "heart.text.square.fill")
                    .foregroundColor(AppTheme.primaryNavy)
                Text("Today's Body Metrics")
                    .font(.headline)
                Spacer()
                if let lastRefresh = healthKit.lastRefreshDate {
                    Text("Updated \(timeAgo(lastRefresh))")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }
            
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                MetricTile(
                    label: "HRV",
                    value: healthKit.latestHRV.map { "\(Int($0))" } ?? "—",
                    unit: "ms",
                    icon: "waveform.path.ecg",
                    color: hrvColor(healthKit.latestHRV)
                )
                MetricTile(
                    label: "Resting HR",
                    value: healthKit.latestRestingHeartRate.map { "\(Int($0))" } ?? "—",
                    unit: "bpm",
                    icon: "heart.fill",
                    color: rhrColor(healthKit.latestRestingHeartRate)
                )
                MetricTile(
                    label: "Sleep",
                    value: healthKit.latestSleepHours.map { String(format: "%.1f", $0) } ?? "—",
                    unit: "hrs",
                    icon: "moon.zzz.fill",
                    color: sleepColor(healthKit.latestSleepHours)
                )
                MetricTile(
                    label: "Weight",
                    value: healthKit.latestWeight.map { String(format: "%.1f", $0) } ?? "—",
                    unit: "lbs",
                    icon: "scalemass.fill",
                    color: AppTheme.primaryNavy
                )
            }
        }
        .padding()
        .background(AppTheme.surfaceLight)
        .cornerRadius(AppTheme.cornerRadiusMedium)
        .padding(.horizontal)
    }
    
    // Color thresholds tuned for age 50+ baseline
    private func hrvColor(_ hrv: Double?) -> Color {
        guard let h = hrv else { return .gray }
        if h < 30 { return .red }       // Low — recovery needed
        if h < 45 { return .orange }    // Below baseline
        if h < 60 { return .green }     // Good
        return .green                   // Excellent
    }
    
    private func rhrColor(_ rhr: Double?) -> Color {
        guard let r = rhr else { return .gray }
        if r > 75 { return .red }       // Elevated — stressed/ill
        if r > 65 { return .orange }
        return .green                   // Normal/good
    }
    
    private func sleepColor(_ hours: Double?) -> Color {
        guard let h = hours else { return .gray }
        if h < 6 { return .red }
        if h < 7 { return .orange }
        return .green
    }
    
    private func timeAgo(_ date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: date, relativeTo: Date())
    }
}

struct MetricTile: View {
    let label: String
    let value: String
    let unit: String
    let icon: String
    let color: Color
    
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.caption)
                    .foregroundColor(color)
                Text(label)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(value)
                    .font(.title2)
                    .fontWeight(.semibold)
                    .foregroundColor(color)
                Text(unit)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Color.white)
        .cornerRadius(10)
    }
}
```

**Note about `lastRefreshDate`**: this property doesn't exist yet on `HealthKitManager`. Add it:

```swift
// In HealthKitManager.swift, near other @Published properties:
@Published var lastRefreshDate: Date?

// In fetchAllData() function, after all fetches complete, add:
lastRefreshDate = Date()
```

Place the `BodyMetricsCard` in the main dashboard layout. Find where in `ReadinessDashboardView.swift` the dashboard sections are composed and insert `BodyMetricsCard()` near the top (after readiness score, before workout content).

### Step 5: Add a "Why?" expandable section showing readiness reasoning

Below the BodyMetricsCard (or as part of it), add an expandable section that shows what's influencing today's intensity recommendation. This is the "transparency layer" — Mike should understand WHY the app picked a given intensity.

Create another view:

```swift
struct ReadinessReasoningView: View {
    @EnvironmentObject var viewModel: AppViewModel
    @State private var expanded = false
    
    var reasoningBullets: [String] {
        guard let assessment = viewModel.todaysReadinessAssessment else {
            return ["Complete today's check-in for personalized readiness."]
        }
        
        var bullets: [String] = []
        
        // Subjective signal
        let score = assessment.checkIn.readinessScore
        bullets.append("Subjective check-in score: \(score)/100")
        
        // HRV
        if let hrv = assessment.healthData?.hrv {
            if hrv < 30 {
                bullets.append("⚠️ HRV is low (\(Int(hrv))ms) — recovery is recommended")
            } else if hrv < 45 {
                bullets.append("HRV is below baseline (\(Int(hrv))ms) — moderate intensity")
            } else {
                bullets.append("✅ HRV looks strong (\(Int(hrv))ms)")
            }
        }
        
        // RHR
        if let rhr = assessment.healthData?.restingHeartRate {
            if rhr > 75 {
                bullets.append("⚠️ Resting HR is elevated (\(Int(rhr)) bpm) — possible stress or illness")
            } else {
                bullets.append("✅ Resting HR is in normal range (\(Int(rhr)) bpm)")
            }
        }
        
        // Sleep
        if let sleep = assessment.healthData?.sleepHours {
            if sleep < 6 {
                bullets.append("⚠️ Short sleep last night (\(String(format: "%.1f", sleep)) hrs) — reduce intensity")
            } else if sleep >= 7 {
                bullets.append("✅ Adequate sleep (\(String(format: "%.1f", sleep)) hrs)")
            }
        }
        
        // Warnings from assessment
        bullets.append(contentsOf: assessment.warnings)
        
        return bullets
    }
    
    var body: some View {
        DisclosureGroup(
            isExpanded: $expanded,
            content: {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(reasoningBullets, id: \.self) { bullet in
                        Text(bullet)
                            .font(.subheadline)
                            .foregroundColor(.primary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .padding(.top, 8)
            },
            label: {
                HStack {
                    Image(systemName: "info.circle")
                    Text("Why this readiness?")
                        .font(.subheadline)
                        .fontWeight(.medium)
                }
                .foregroundColor(AppTheme.primaryNavy)
            }
        )
        .padding()
        .background(AppTheme.surfaceLight)
        .cornerRadius(AppTheme.cornerRadiusMedium)
        .padding(.horizontal)
    }
}
```

Place `ReadinessReasoningView()` right after `BodyMetricsCard()` in the dashboard layout.

### Step 6: Show HealthKit data in the daily check-in flow

In `Views/CheckIn/DailyCheckInView.swift`, find the top of the check-in form. Add a compact info banner at the top showing what HealthKit already knows about today, so the user sees the objective data while answering subjective questions:

```swift
struct HealthKitContextBanner: View {
    @StateObject private var healthKit = HealthKitManager.shared
    
    var hasData: Bool {
        healthKit.latestHRV != nil ||
        healthKit.latestRestingHeartRate != nil ||
        healthKit.latestSleepHours != nil
    }
    
    var body: some View {
        if hasData {
            VStack(alignment: .leading, spacing: 8) {
                Text("From your Watch & scale today:")
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                HStack(spacing: 16) {
                    if let hrv = healthKit.latestHRV {
                        Label("HRV \(Int(hrv))ms", systemImage: "waveform.path.ecg")
                            .font(.caption)
                    }
                    if let rhr = healthKit.latestRestingHeartRate {
                        Label("RHR \(Int(rhr))", systemImage: "heart.fill")
                            .font(.caption)
                    }
                    if let sleep = healthKit.latestSleepHours {
                        Label(String(format: "%.1fh", sleep), systemImage: "moon.zzz.fill")
                            .font(.caption)
                    }
                }
                .foregroundColor(.primary)
            }
            .padding()
            .background(Color.blue.opacity(0.08))
            .cornerRadius(10)
            .padding(.horizontal)
        }
    }
}
```

Place `HealthKitContextBanner()` at the top of the check-in form, before the subjective questions begin.

---

## Validation Checklist

Before considering done, verify:

- [ ] Brace balance on every modified file:
  ```bash
  for f in Services/HealthKitManager.swift ViewModels/AppViewModel.swift \
           Views/Dashboard/ReadinessDashboardView.swift \
           Views/CheckIn/DailyCheckInView.swift; do
    o=$(grep -o '{' "$f" | wc -l)
    c=$(grep -o '}' "$f" | wc -l)
    echo "$f: $o open / $c close"
  done
  ```
- [ ] `grep -n "todaysCheckIn?.recommendedIntensity" ViewModels/AppViewModel.swift` returns 0 results
- [ ] `grep -n "todaysIntensity\|todaysReadinessAssessment" ViewModels/AppViewModel.swift` returns multiple results
- [ ] BodyMetricsCard imports compile (uses `AppTheme` constants — verify they exist)
- [ ] No new type ambiguity — search for `struct MetricTile` to make sure that name isn't already taken
- [ ] All 4 metric tiles handle nil (HealthKit may not have data immediately)

---

## Files You'll Modify

1. **`Services/HealthKitManager.swift`** — small addition:
   - Add `@Published var lastRefreshDate: Date?`
   - Set `lastRefreshDate = Date()` at end of `fetchAllData()`

2. **`ViewModels/AppViewModel.swift`** — main wiring:
   - Add `todaysReadinessAssessment` computed property
   - Add `todaysIntensity` computed property
   - Replace 4 instances of `todaysCheckIn?.recommendedIntensity ?? .moderate` with `todaysIntensity`

3. **`Views/Dashboard/ReadinessDashboardView.swift`** — biggest change:
   - Add BodyMetricsCard + MetricTile + ReadinessReasoningView structs (or as separate file)
   - Place them in the main dashboard layout
   - Add `.refreshable` and `.task` to main ScrollView

4. **`Views/CheckIn/DailyCheckInView.swift`** — small addition:
   - Add `HealthKitContextBanner` struct
   - Place at top of check-in form

## Files You'll Create (optional, organizational)

You may extract the new views into a single new file `Views/Dashboard/BodyMetricsCard.swift` for cleanliness. Either approach is fine; keep it consistent with how the project is organized.

---

## Important Constraints

- **DO NOT modify the existing `HealthDataSnapshot` or `ReadinessAssessment` structs** — they're already correct
- **DO NOT edit any `.xcodeproj` file** — user adds new files via Xcode UI
- **DO NOT remove existing functionality** — the prior session had a pattern of stripping features when adding new ones; preserve everything
- **DO NOT add new HealthKit data type requests** — all needed types are already in the authorization set
- **DO NOT use force unwraps** except where genuinely impossible to be nil
- **Preserve all existing `@Published` properties and view modifiers**
- **DO NOT touch any Grialou files** — separate module

---

## Acceptance Test (Mike will run these)

1. **Build succeeds**: ⌘⇧K then ⌘R, app installs on iPhone with no errors
2. **Dashboard shows Body Metrics**: HRV / RHR / Sleep / Weight tiles visible with real data from Apple Health
3. **Pull-to-refresh works**: Dragging dashboard down refreshes the numbers
4. **"Why this readiness?" expands**: Tapping it shows bullet points explaining the score
5. **Check-in shows context banner**: Opening daily check-in shows HRV/RHR/Sleep at the top
6. **Intensity reflects objective data**: If HRV is low one morning, the recommended workout intensity should be lower than if HRV is normal (compare across days)
7. **No regressions**: Existing workout flow, Grialou routines, exercise images (Phase 2), and progress tab all still work

---

## Deliverable

Return a zip containing:
- All modified `.swift` files (and any new ones)
- A `CHANGELOG.md` listing:
  - Each file changed and a 1-line description
  - Brace balance counts
  - Any deviations from the spec and why

User will apply via standard workflow:
1. Drag modified files into matching project folders, click Replace
2. For new files: right-click target folder in Xcode → Add Files
3. ⌘⇧K → ⌘R

---

## Notes for Sonnet

- The plumbing IS the work — almost everything exists. You're connecting wires, not building infrastructure
- If you find that `UserProfile` doesn't have `bloodTestResults` / `medications` fields, just pass empty arrays — don't add new fields to UserProfile
- If a referenced `AppTheme` constant doesn't exist (`primaryNavy`, `surfaceLight`, `cornerRadiusMedium`), use SwiftUI defaults (`Color.blue`, `Color(.systemBackground)`, `12`)
- Past sessions have damaged project files when over-reaching — stay focused on these 4-5 files
- If you encounter a duplicate type name (e.g., `MetricTile` exists elsewhere), rename to `BodyMetricTile`
- Verify the file is syntactically valid by checking brace balance before declaring done
