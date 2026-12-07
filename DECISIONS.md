# Decisions

One line per decision that changes copy or behaviour the design shows.
Format: date · decision · decided by · screens or frames affected. Keep about 50 lines.

- 2026-12-07 · Stress AI Coach adopts TelemetryDeck (SwiftSDK 2.14.2) for anonymous product analytics. This reverses the "No third-party analytics" line of the 2026-11-16 plan. Signals carry enums and bools only, never Health data (HRV, heart rate, sleep, steps, stress score, bio-age, as values or buckets); no "HealthKit granted" signal. Watch (#14) and widget (#15) events are deferred. · Phuong · Settings › About (Acknowledgements copy), App Store description privacy bullet, privacy policy
- 2026-12-07 · The TelemetryDeck salt in `TelemetryDeckAnalyticsClient.salt` is fixed and must never change: a new salt turns every install into a new user and breaks retention history. · Phuong · none (code only)
- 2026-12-07 · Analytics is on: the committed `Analytics.xcconfig` sets TelemetryDeck App ID `374E17AB-2B33-427A-B186-A0F43810459B` (not a secret), so every Release/TestFlight build sends signals; Debug builds send in TelemetryDeck test mode. · Phuong · none (no UI change)
