# Event tracking v2: full map (Option C)

Status: proposed in an open pull request. Not merged, not released.
Proposed on 2026-12-19.
Base: `main` at `771c71ebf024b170e55c80a3d0ec454bdda1ceab` (version 1.2.0). Line numbers below are from that commit. Paths are relative to `StressMonitor/StressMonitor/` unless they start with `docs/`.

Source of truth: the Next-labs research report "Event tracking in TelemetryDeck: 3 options for Nudge, Nightreel and Stress Coach" (2026-12-19), sections 2 to 5. Phương chose Option C "Full map" on 2026-12-19.

## 1. Why

Stress Coach sends 16 safe signals today. Three things are missing:

1. No "app opened" signal. After day one, a user who only looks at the score sends nothing, so retention is under-counted.
2. The paid feature and part of the revenue are invisible: Ripple chat sends nothing, mini walk sends nothing, breathing has no start, mood check-in sends nothing.
3. There is no map of screens and buttons, and no signal for plan choice, delete data or delete account.

This spec adds those signals. The App Privacy label does not change: every parameter is a fixed enum, boolean or count value, and `HealthDataLeakGuardTests` must pass without any change to its forbidden fragments.

## 2. Scope

In scope:

- Baseline fix F1: `app_opened`.
- Option A and B signals (12 new).
- Option C signals (2 new): `screen_viewed`, `button_tapped`, with the name lists of report section 4.4.
- Two new plan values for credit packs on the existing purchase events.
- One code-level on/off flag for the two generic signals, on by default.

Out of scope:

- Renaming or removing any existing signal.
- Watch and widget events (deferred on 2026-12-07).
- Any "share usage data" switch.
- A SwiftSDK upgrade to 3.x.
- Selling credit packs. This spec only prepares their signals.

## 3. Rules for every signal in this spec

1. Names stay snake_case. New signals are cases of the closed enum `AnalyticsEvent` in `Services/Analytics/AnalyticsEvent.swift`. Every new case, with every parameter value, also goes into `AnalyticsEvent.auditCases`.
2. Call sites send with the app's one entry point, `Analytics.shared.track(.case)` or `analytics.track(.case)`, as the 16 existing signals do. No second sending API. The research inventory script finds call sites by that call.
2. Parameters are fixed enum, boolean or count values only. Never a Health value, a stress score, a mood level, a chat text, a measurement id or anything else from the user or from HealthKit.
3. `HealthDataLeakGuardTests` (`StressMonitor/StressMonitorTests/HealthDataLeakGuardTests.swift`) is the law for names and values. It rejects these fragments in any name, key or value (lowercased, `_` and `-` removed): `hrv`, `sdnn`, `rmssd`, `heartrate`, `bpm`, `pulse`, `restinghr`, `sleep`, `steps`, `stepcount`, `stress`, `score`, `level`, `category`, `bioage`, `biologicalage`, `age`, `respiratory`, `vo2`, `workout`, `energy`, `calorie`, `mindful`, `baseline`, `value`, `bucket`, `range`.
4. `screen_viewed` fires each time a listed screen appears, also when a dedicated signal fires at the same moment.
5. `button_tapped` fires each time a listed button is tapped.
6. Section 8 lists the known overlaps and the three names that differ from the report.

## 4. Names that differ from the report

The report's names cannot pass the app's own guard (rule 3), so three of them have a different wire name. They keep their meaning.

| Report name | Name in this app | Why |
|---|---|---|
| `chat_message_sent` | `chat_input_sent` | "message" contains the fragment `age` |
| screen `bio_age` | screen `bio_detail` | contains `bioage` and `age`. `bio_detail` is already the paywall reason for this screen (`AnalyticsPaywallReason.bioDetail`). |
| screen `data_manage` | screen `data_options` | "manage" contains the fragment `age` |

One addition: `chat_opened` and `chat_input_sent` carry a `chat` parameter with the values `ripple` and `coach`. The app has two chats, Ripple and Health Coach. Without it, the paid chat funnel would count both as one.

## 5. Baseline fix F1: `app_opened`

| Signal | Fires when | Parameters | Where |
|---|---|---|---|
| `app_opened` | The first time the app becomes active after a launch. Then again each time it becomes active after 5 minutes or more in the background. | none | `StressMonitorApp.swift:249-253` (`.onChange(of: scenePhase)`) and once when the root view appears, with the current phase |

Details:

- The 5 minute rule is the rule of TelemetryDeck SwiftSDK 3 (`TelemetryDeck.Session.started`). When the SDK is upgraded later and `app_opened` is removed, the numbers stay the same.
- "In the background" starts when the scene phase becomes `.background` and ends when it becomes `.active`. A short `.inactive` phase does not start the clock and does not send the signal.
- SwiftUI may not report a phase change for the first activation. So the app also calls the rule once when the root view appears. The rule sends `app_opened` for the first `.active` it sees and never twice for it.
- The signal is sent during onboarding too, so the first-launch funnel starts with it.
- The rule lives in a small pure struct in `Services/Analytics/` (for example `AppOpenRule`, with its own `active`, `inactive`, `background` cases and an injectable clock). The app maps SwiftUI's `ScenePhase` to it.

## 6. New signals

### 6.1 Funnel signals (Options A and B)

| Signal | Fires when | Parameters and allowed values | Where |
|---|---|---|---|
| `chat_opened` | The user opens a chat | `source`: `action`, `measurement_detail`, `settings`. `chat`: `ripple`, `coach` | action, ripple: `Views/Action/ActionView.swift:166-169` (`presentChat`, used by the "Talk to Ripple" card at `:136` and the Reflect row at `:260-263`). measurement_detail, ripple: `Views/History/MeasurementDetailView.swift:244-250`. settings, ripple: `Views/Settings/SettingsView.swift:307-310` (Ripple Coach row). settings, coach: `Views/Settings/SettingsView.swift:312-323` (Health Coach row, behind `FeatureFlags.agentChatEnabled`) |
| `chat_input_sent` | The user sends what they typed to a chat | `chat`: `ripple`, `coach`. Never the text | ripple: `ViewModels/ChatViewModel.swift:112` (`send(_:)`). coach: `ViewModels/AgentChatViewModel.swift:49` (`send(_:stream:)`) |
| `mini_walk_started` | "Start walk" starts a new walk | none | `Views/MiniWalk/MiniWalkViewModel.swift:98-120` (`start()`, fresh start only) |
| `mini_walk_completed` | The walk timer reaches zero | none | `Views/MiniWalk/MiniWalkViewModel.swift:154-157` (`complete()`) |
| `account_delete_requested` | "Delete Account" is confirmed in the alert | none | `Views/Settings/SettingsView.swift:63-71` |
| `tab_viewed` | A tab becomes the selected tab: at start, and on each tab switch | `name`: `home`, `action`, `trends`, `settings` | `Views/MainTabView.swift:100-103` (`.onChange(of: router.selectedTab)`) and the `.onAppear` at `:104` for the tab that is selected at start |
| `breathing_started` | A breathing session starts. The first time the session screen appears for that session. On a wide layout the screen is rebuilt on a fold or unfold and the running session is kept. That is not a new start. | none | `Views/Breathing/BreathingSessionView.swift:18` (`.onAppear`, when no session is running) |
| `mood_checkin_submitted` | A mood chip is chosen | none. Never the level | `ViewModels/StressViewModel.swift:364-366` (`setMood(_:)`) |
| `measurement_opened` | A past measurement is opened from History | none | `Views/History/MeasurementDetailView.swift:11` (`.onAppear`) |
| `paywall_plan_selected` | A plan card is tapped | `plan`: `monthly`, `annual`, `credits_small`, `credits_large` | `Views/Premium/IAPPremiumView.swift:272-275` (`PlanCard` `onSelect`) |
| `delete_data_requested` | A deletion of the user's data is confirmed | none | `Views/Settings/DataManagement/DataDeleteView.swift:76-81` (confirmation sheet). `Views/Settings/DataManagement/DataManageView.swift`: the "Delete all snapshots" and "Reset everything" confirmation sheets |

Notes:

- The tab case is `TabItem.trend`. Its wire value is `trends`.
- `mini_walk_completed` fires only when the timer finishes. "End session" sends `button_tapped(walk_end)`.
- Resuming a walk (`start()` on the resume branch) sends `button_tapped(walk_resume)`, not `mini_walk_started`.
- `credits_small` and `credits_large` are reserved. `PackCard` (`Views/Premium/Components/PackCard.swift`) has no production call site in 1.2.0.
- `chat_opened` fires at the user action that opens the chat, not when a chat view appears. On a wide layout the Ripple chat pane is always on screen in the Action tab, and that must not count as an open. A tap on "Talk to Ripple" there opens nothing, so it sends no signal: the signal is sent only when the sheet is presented (one-column layout).

### 6.2 Credit pack purchases (existing signals, new plan values)

`AnalyticsPlan` gets `creditsSmall = "credits_small"` and `creditsLarge = "credits_large"`. `purchaseStarted`, `purchaseCompleted`, `purchaseCancelled`, `purchasePending` and `purchaseFailed` are sent from `ViewModels/CreditsViewModel.swift:106-134` (`purchaseSelectedPack()`), the same way `PremiumViewModel.purchaseSelectedPlan()` sends them for Plus:

- `purchaseStarted` before `storeKit.purchase(pack:)`.
- `purchaseCompleted(plan, trial: false)` when the balance changed after the purchase.
- `purchaseCancelled` on `StoreKitError.purchaseCancelled`.
- `purchasePending` on `StoreKitError.purchasePending`.
- `purchaseFailed` on any other error.

`CreditsViewModel` takes `analytics: Analytics? = nil`, as the other view models do. No screen sells packs in 1.2.0, so these signals cannot fire yet. `auditCases` already loops over `AnalyticsPlan.allCases`, so the guard covers the new values.

### 6.3 Generic signals (Option C)

Both are behind the flag in section 7.

#### `screen_viewed`

Parameter `screen`, one of these 26 fixed values. Fires when the screen appears.

| `screen` | Screen | View | Where |
|---|---|---|---|
| `onboarding_welcome` | Onboarding, Welcome | `OnboardingWelcomeView` | `Views/Onboarding/OnboardingWelcomeView.swift:67` |
| `onboarding_health` | Onboarding, Health sync | `OnboardingHealthSyncView` | `Views/Onboarding/OnboardingHealthSyncView.swift` |
| `onboarding_success` | Onboarding, Success | `OnboardingSuccessView` | `Views/Onboarding/OnboardingSuccessView.swift` |
| `home` | Home tab | `DashboardView` | `Views/DashboardView.swift` |
| `measurement_result` | Measurement result | `MeasurementResultView` | `Views/History/MeasurementResultView.swift:12` |
| `action` | Action tab | `ActionView` | `Views/Action/ActionView.swift:20` |
| `trends` | Trends tab | `TrendsView` | `Views/Trends/TrendsView.swift:17` |
| `history` | History | `HistoryTimelineView` | `Views/History/HistoryTimelineView.swift:4` |
| `measurement_detail` | One measurement | `MeasurementDetailView` | `Views/History/MeasurementDetailView.swift:11` |
| `breathing_intro` | Breathing intro | `BreathingExerciseView` | `Views/Breathing/BreathingExerciseView.swift:14` |
| `breathing_session` | Breathing session | `BreathingSessionView` | `Views/Breathing/BreathingSessionView.swift:18` |
| `breathing_summary` | Breathing summary | `BreathingSummaryView` | `Views/Breathing/BreathingSummaryView.swift:15` |
| `mini_walk` | Mini walk | `MiniWalkView` | `Views/MiniWalk/MiniWalkView.swift:15` |
| `chat` | Ripple chat sheet and Health Coach page | `ChatBottomSheetView`, `AgentChatView` | `Views/Chat/ChatBottomSheetView.swift:11`, `Views/Chat/AgentChatView.swift:9` |
| `characters` | Characters | `CharacterCollectionView` | `Views/Characters/CharacterCollectionView.swift:11` |
| `character_detail` | One character | `CharacterDetailView` | `Views/Characters/CharacterDetailView.swift:10` |
| `bio_detail` | Biological Age (named `bio_age` in the report) | `BiologicalAgeView` | `Views/BiologicalAge/BiologicalAgeView.swift:9` |
| `science` | Science sources | `ScienceSourcesView` | `Views/Science/ScienceSourcesView.swift:13` |
| `settings` | Settings tab | `SettingsView` | `Views/Settings/SettingsView.swift:6` |
| `appearance` | Appearance | `AppearanceSettingsView` | `Views/Settings/AppearanceSettingsView.swift:6` |
| `watch_face` | Watch face | `WatchFacePreferencesView` | `Views/Settings/WatchFacePreferencesView.swift:7` |
| `data_export` | Export Data | `DataExportView` | `Views/Settings/DataManagement/DataExportView.swift:5` |
| `data_options` | Manage Data (named `data_manage` in the report) | `DataManageView` | `Views/Settings/DataManagement/DataManageView.swift:8` |
| `data_delete` | Delete Data | `DataDeleteView` | `Views/Settings/DataManagement/DataDeleteView.swift:6` |
| `about` | About | `AboutView` | `Views/Settings/AboutView.swift:6` |
| `premium` | Paywall | `PaywallView` | `Views/Premium/PaywallView.swift:18` |

Notes:

- Use `.onAppear` in each view.
- Home at launch: `AppRouter` has a flag, `hasRestoredNavigation`, that `MainTabView` sets right after it restores the saved tab. `DashboardView` sends `screen_viewed(home)` only when that flag is set and Home is the selected tab (`router.isHomeVisit()`). So an appearance of Home before the restore is done, or while another tab is restored, sends nothing. Every later real appearance (a tab switch, a return from a pushed screen) sends once. No delays or timing tricks.
- `chat` sends when the Ripple chat is shown as a sheet, and when the Health Coach page appears. The Ripple pane that is always on screen on a wide layout sends nothing: it is part of the Action screen.
- The Characters feature is hidden in 1.2.0 (`CharactersAvailability`). `characters` and `character_detail` cannot fire until it is shown.
- The paywall is a `fullScreenCover` on `MainTabView` (`Views/MainTabView.swift:148-150`). Its `.onAppear` fires each time it is presented.

#### `button_tapped`

Parameter `button`, one of these 16 fixed values. Fires when the button is tapped.

| `button` | Fires when | Where |
|---|---|---|
| `science_info` | The Science info button on Home | `Views/DashboardView.swift:253-259` (`ScienceInfoButton`) |
| `habit_more` | "+" on a habit row | `Views/Action/Components/HabitLogRow.swift:100` (`increment()`) |
| `habit_less` | "−" on a habit row | `Views/Action/Components/HabitLogRow.swift:93` (`decrementIfAllowed()`) |
| `trends_week` | The Week chip on Trends | `Views/Trends/TrendsView.swift:150-166` (`chipView`) |
| `trends_month` | The Month chip on Trends | same |
| `trends_3m` | The 3 Months chip on Trends | same |
| `load_earlier` | "Load earlier" in History | `Views/History/HistoryTimelineView.swift:184-188` |
| `breathing_end_early` | "End early" | `Views/Breathing/BreathingSessionView.swift:106-109` (`endEarly()`) |
| `breathing_pause` | "Pause" or "Resume" during a session | `Views/Breathing/BreathingSessionView.swift:322-328` |
| `breathing_skip_cycle` | "Skip cycle" | `Views/Breathing/BreathingSessionView.swift:330-335` |
| `walk_pause` | "Pause" during a walk | `Views/MiniWalk/MiniWalkView.swift:210-212` |
| `walk_resume` | "Resume" during a walk | `Views/MiniWalk/MiniWalkView.swift:213-215` |
| `walk_end` | "End session" | `Views/MiniWalk/MiniWalkView.swift:221-224` |
| `chat_clear` | "Clear conversation" | `Views/Chat/ChatBottomSheetView.swift:160-168`, `:280-284` |
| `chat_close` | "Close" on the Ripple chat | `Views/Chat/ChatBottomSheetView.swift:85-88` (`close()`), from the buttons at `:156-158` and `:287-289` |
| `export_data` | The export button on Export Data | `Views/Settings/DataManagement/DataExportView.swift:222-243` (`exportButtonSection`) |

Notes:

- The three Trends chips also open the paywall when the range is locked (`paywall_viewed` with reason `trends`). Both signals are sent.
- `habit_more` and `habit_less` also fire from the habit rows in Settings (`Views/Settings/SettingsView.swift:432-434`), because both use `HabitLogRow`.

## 7. Flag

One code-level flag for the two generic signals, on by default:

- `AnalyticsConfiguration.genericEventsEnabled = true` in `Services/Analytics/Analytics.swift`.
- `Analytics.init(client:defaults:genericEventsEnabled:)` takes it as a parameter with that default, so tests can switch it.
- When it is `false`, `Analytics.track` drops `screen_viewed` and `button_tapped` and sends everything else as before.
- Turn it off in a release if the TelemetryDeck month goes over 40,000 signals (section 9).

## 8. Known overlaps and reserved values

### Known overlaps

These signals can fire together for one user action. They answer different questions, so both are kept. Never add two rows of this table into one total.

| User action | Signals sent |
|---|---|
| Open a tab | `tab_viewed`, `screen_viewed` (`home`, `action`, `trends`, `settings`) |
| Open the Ripple chat from a measurement | `chat_opened`, `screen_viewed(chat)` |
| Open a breathing session | `breathing_started`, `screen_viewed(breathing_session)` |
| Open a past measurement | `measurement_opened`, `screen_viewed(measurement_detail)` |
| Open a mini walk | `screen_viewed(mini_walk)`, then `mini_walk_started` on "Start walk" |
| Open the paywall | `paywall_viewed`, `screen_viewed(premium)` |
| See an onboarding page | `onboarding_started` (once per install), `screen_viewed(onboarding_welcome)`, and so on for the other pages |

### Reserved values

These are in the catalog, with tests, and cannot fire in 1.2.0:

- `paywall_plan_selected` with `credits_small` or `credits_large` (no pack cards on screen).
- The purchase events with a credit pack plan (no pack is sold).
- `screen_viewed` with `characters` or `character_detail` (the feature is hidden).

## 9. Signal volume

Estimates, read from the call sites, not measured. The dashboard was not read. Assumption: 1.5 sessions per active user per day.

| Session type | What happens | Signals per session |
|---|---|---|
| Light | Open, look at the score, leave | about 3 (`app_opened`, `tab_viewed`, `screen_viewed`) |
| Typical | Open, Action tab, three Ripple messages, one breathing session, back to Home | about 17 |
| First launch | Onboarding, paywall, Home | about 15, plus 4 more with a purchase (once per install) |

- Per user per day: about 4 (light) to 25 (typical), plus about 15 on the first day.
- Free plan: 50,000 signals a month for all three Next-labs apps, about 1,670 a day. At typical use, that is about 65 daily Stress Coach users, and fewer in practice because Nudge and Nightreel share the same quota.
- When the quota is used, TelemetryDeck stops accepting data until the next month. Check the dashboard two weeks after release. If the month is going over 40,000, turn the flag (section 7) off in the next release.

## 10. Tests

All new signals have a unit test. Tests use Swift Testing, as the existing ones do, and live in `StressMonitor/StressMonitorTests/`.

1. `AnalyticsTests.swift` (`namesAndParameters`): every new case with its wire name and parameters, with every value of `screen` (26), `button` (16), `name`, `source`, `chat` and the two new plans.
2. `HealthDataLeakGuardTests.swift`: `allowedValues` gets the new keys `screen`, `button`, `name`, `source` and `chat`, each with its exact value set from this spec. `forbiddenFragments` is not changed and `noForbiddenFragments` passes.
3. New tests for the app-open rule: first `.active` sends; `.active` after less than 5 minutes in the background does not; `.active` after 5 minutes or more sends; `.inactive` alone never sends and does not start the clock; the first `.active` is sent once when reported twice.
4. With the flag off, `screen_viewed` and `button_tapped` are dropped and every other signal is still sent. Another test pins the shipped default: `AnalyticsConfiguration.genericEventsEnabled` is `true`.
5. Call-site tests with the recording client (`AnalyticsTestSupport.swift`): `ChatViewModel.send` and `AgentChatViewModel.send` send `chat_input_sent` and no parameter holds the text; `MiniWalkViewModel` sends started on a fresh start and not on resume, and completed when the timer ends; `StressViewModel.setMood` sends `mood_checkin_submitted` with no parameters; `CreditsViewModel.purchaseSelectedPack` sends each purchase outcome with the pack's plan (extend `CreditsViewModelTests.swift`).
6. `AnalyticsEvent.auditCases` contains every new case, and a test fails if a case is missing from it. The test counts the entries of each new kind against its enum: 26 screens, 16 buttons, 4 tabs, 6 `chat_opened` pairs (3 sources times 2 chats) and 2 `chat_input_sent`.

Call sites in views (`.onAppear`, button actions) are checked by review against this spec: every row of section 6 has one call site in the diff.

New source and test files must be added to `StressMonitor/StressMonitor.xcodeproj` (the project lists its files, for example `HealthDataLeakGuardTests.swift`).

Commands (from `AGENTS.md`; the same ones run in the "Lint & Build" check on the pull request):

```sh
xcodebuild build-for-testing -project StressMonitor/StressMonitor.xcodeproj -scheme StressMonitor \
  -destination "platform=iOS Simulator,name=iPhone 16,OS=latest" -derivedDataPath build \
  -skipPackagePluginValidation CODE_SIGN_IDENTITY="" CODE_SIGNING_REQUIRED=NO
xcodebuild test-without-building -project StressMonitor/StressMonitor.xcodeproj -scheme StressMonitor \
  -destination "platform=iOS Simulator,name=iPhone 16,OS=latest" -derivedDataPath build \
  -resultBundlePath TestResults.xcresult -parallel-testing-enabled NO \
  -maximum-concurrent-test-simulator-destinations 1
swiftlint lint
```

## 11. Decision record

One line in `DECISIONS.md`:

> - 2026-12-19 · Event tracking v2 (Option C, `docs/analytics/event-tracking-v2.md`): add `app_opened` (once per launch and again after 5 or more minutes in the background, the rule of TelemetryDeck SDK 3), funnel signals for chat, mini walk, mood check-in, tabs, breathing start, plan choice, delete data and delete account, and the generic `screen_viewed` / `button_tapped` map behind one code flag that is on by default (`AnalyticsConfiguration.genericEventsEnabled`). Parameters stay enums, bools or counts, so `HealthDataLeakGuardTests` passes unchanged and the App Privacy label does not change. Three names differ from the research report because the guard rejects them: `chat_input_sent`, screen `bio_detail`, screen `data_options`. · Phuong · none (analytics only)

## 12. Funnels this gives

- Setup: `app_opened` > `onboarding_started` > `healthkit_prompt_completed` > `onboarding_completed` > `first_measurement_shown` > `paywall_viewed` (onboarding).
- Core loop: `app_opened` > `tab_viewed` > `chat_opened` > `chat_input_sent`, then `paywall_viewed` (out_of_credits) when credits run out. Resets: `breathing_started` > `calm_session_completed`, and `mini_walk_started` > `mini_walk_completed`.
- Money: `paywall_viewed` (reason) > `paywall_plan_selected` > `purchase_started` > `purchase_completed` or `purchase_failed`.
- Leaving: `delete_data_requested`, `account_delete_requested`.
- Screens: `screen_viewed` grouped by `screen`. Buttons: `button_tapped` grouped by `button`.

## 13. Not verified

- No app build was run for this spec. Each "fires when" is read from the code.
- The volume numbers are estimates. Real numbers come from the TelemetryDeck dashboard after release.
