# App Privacy ("nutrition label") draft — TelemetryDeck

Status: **draft for Phuong's review.** Nothing has been changed in App Store
Connect. Store Ops applies the final answers after approval (ASC writes go
through Store Ops only).

Scope: the change TelemetryDeck product analytics (DECISIONS.md, 2026-12-07)
makes to the App Privacy answers. Answers for data the app already declared
(Health & Fitness, Photos or Videos, Other User Content, and the Firebase
entries) stay as they are; compare with the live label before saving, because
this draft was written from `PrivacyInfo.xcprivacy`, not from App Store Connect.

## What TelemetryDeck collects

- App signals defined in `StressMonitor/StressMonitor/Services/Analytics/AnalyticsEvent.swift`
  (onboarding, Health prompt returned, first reading shown, paywall, purchase,
  restore, subscription state, calm session completed, share). Parameters are
  enums and bools only. No Health data of any kind.
- Default metadata the SDK adds to every signal, such as app version and build,
  OS version, device model, locale, a session ID and a salted, hashed install
  identifier. Full list: https://docs.telemetrydeck.com/ingest/default-parameters/
- No IDFA, no tracking domains, no data shared with data brokers.

## Proposed answers

| App Store Connect data type | Collected | Purposes | Linked to the user | Used for tracking |
|---|---|---|---|---|
| Usage Data › Product Interaction | Yes | Analytics (new), App Functionality (existing) | No | No |
| Identifiers › Device ID | Yes | Analytics (new), App Functionality (existing) | No | No |

Why "not linked": TelemetryDeck receives only a salted hash of an install
identifier and no account, email or Firebase user ID; the app never passes a
`customUserID`.

Why Device ID: Apple counts a per-install identifier used for analytics as a
Device ID even when hashed; the SDK's own privacy manifest declares
`NSPrivacyCollectedDataTypeDeviceID` (Analytics, not linked, not tracking).

## Matching code

- `StressMonitor/StressMonitor/PrivacyInfo.xcprivacy`: ProductInteraction and
  DeviceID list both `NSPrivacyCollectedDataTypePurposeAppFunctionality` and
  `NSPrivacyCollectedDataTypePurposeAnalytics`; Linked false; Tracking false;
  `NSPrivacyTracking` false.
- Watch and widget manifests are unchanged: those targets do not link the SDK
  and send nothing (events #14 and #15 are deferred). Update their manifests
  when they start sending.

## Before submitting

1. Phuong approves the wording here and in the privacy policy
   (stress-coach-ai `legal/privacy.md`).
2. Store Ops updates App Privacy in App Store Connect to match the table.
3. `TELEMETRYDECK_APP_ID` is set in `StressMonitor/Config/Analytics.xcconfig`
   (`374E17AB-2B33-427A-B186-A0F43810459B`, 2026-12-07), so a build from this
   commit sends analytics; Debug builds send in TelemetryDeck test mode. Steps 1
   and 2 must be done before such a build reaches App Review.
