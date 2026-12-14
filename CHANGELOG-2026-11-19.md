# FITNESS PRIME — Update, 19 Nov 2026 (version 2026.1, build 2)

Backup of everything before these changes: `Backups/FitnessPrime-source-before-2026-11-19.zip`

## What changed

**Fixed**
- Training tab no longer auto-creates the NYC Marathon 2026 plan for every new user. New users see the "Get Started" card.
- After race day the Training tab showed "-17 days to race", an empty week and "100% of 0 runs". It now shows a "race is behind you" card with a **Plan Next Race** button.
- A race more than 24 weeks away showed an empty week. It now shows "Plan starts <date>".
- Marathon setup sheet defaults are neutral (My Marathon, 24 weeks from today) and the date picker only allows future dates.
- Onboarding: the "Enter your name" hint was hidden behind the field. It now shows.
- Dashboard: "Updated in 0s" now reads "Updated just now".

**Added**
- **Coach's Quiz** (Badges tab). 24 original scenarios across 8 topics: exercise selection, exercise order, sets/reps/rest, progression, recovery and planning, technique and safety, coaching over 50, strength + endurance. Five per round, answers shuffled, feedback on the option you picked plus the better choice and a one-line "Trainer's Rule". Correct answers earn 10 XP; missed scenarios come back in later rounds.
- App icon (amber shield on navy). Replace `Resources/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png` with your own art any time.

**Project settings** (`FitnessPrime.xcodeproj` was edited — see backup)
- Registered `Models/CoachQuiz.swift` and `Views/Progress/CoachQuizView.swift`.
- Build number 1 → 2.
- Added the "no non-exempt encryption" flag so TestFlight does not ask the export-compliance question on every build.

## Put it on your iPhone from Xcode

1. Open `FitnessPrime.xcodeproj` in Xcode.
2. Plug in the iPhone (or have it on the same Wi-Fi) and unlock it.
3. In the device menu at the top of the Xcode window choose **Mike's iPhone**.
4. Press **⌘R**. Xcode builds, installs over the existing app and launches it. Your data stays.

## Send it to friends with TestFlight

A signed archive is already built: **Xcode → Window → Organizer → Archives → FitnessPrime, version 2026.1 (2)**, dated 19 Nov 2026.

1. Select that archive and click **Distribute App**.
2. Choose **TestFlight & App Store** → **Distribute**.
3. Xcode will say there is no app record and offer to create one. Fill in:
   - **Name**: must be unique on the App Store. If "FITNESS PRIME" is taken, try "Fitness Prime 50+" or similar.
   - **SKU**: anything, e.g. `fitnessprime-2026`.
   - **Primary language**: English (U.S.).
4. Let it upload. Processing takes roughly 10–30 minutes; Apple emails you when it is ready.
5. Go to appstoreconnect.apple.com → **Apps → your app → TestFlight**.
6. **Friends = External Testing**: click **+** next to External Testing, create a group, add the build, then add friends by email or turn on a **public link** to text them.
7. The first external build goes through Beta App Review (usually about a day). It asks for a short description of what to test, a feedback email, and a **privacy policy URL** (required because the app reads Health data).
8. Friends install the free **TestFlight** app, tap your link, and install.

Each later build needs a higher build number (Target → General → Build).

## Recommended before friends get it

1. **Names of real people in the app.** The check-in shows "Tim Ferriss Tip" and the plan is labelled "Galloway-style"; Grialou appears in workouts. Apple's reviewers can reject implied endorsements. Reword (for example "Sleep tip", "run/walk plan") unless you have permission.
2. **Privacy policy page.** A simple one-page site saying Health data stays on the device is enough.
3. **iPad.** The project claims iPad support, but the layout is phone-only. Switching to iPhone-only avoids iPad review and screenshots.
4. **Six tabs is crowded.** Folding Badges into Progress would bring it back to five.
5. **Health permission timing.** The Health prompt appears with no explanation the first time Training is opened. A one-line explainer screen first would raise opt-in.
6. **Exercise images need a connection.** They load from GitHub each time. Bundling them makes the app work offline in a gym basement.
7. **No version control.** A `git init` in this folder would make every future change reversible.
