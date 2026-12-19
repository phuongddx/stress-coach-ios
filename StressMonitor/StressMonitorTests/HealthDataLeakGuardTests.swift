import Foundation
import Testing
@testable import StressMonitor

/// Product-analytics privacy guard (DECISIONS.md, 2026-12-07).
///
/// Walks every analytics event with every parameter value and fails if a
/// name, key or value could carry Health data: no HRV, heart rate, sleep,
/// steps, stress score or biological age — not as a number, a range, a
/// bucket or a level. Parameters must be enums, bools or counts.
@Suite("Health data never reaches analytics")
struct HealthDataLeakGuardTests {

    /// Fragments that must never appear in a signal name, key or value
    /// (compared lowercased, with "_" and "-" removed).
    static let forbiddenFragments: [String] = [
        "hrv", "sdnn", "rmssd", "heartrate", "bpm", "pulse", "restinghr",
        "sleep", "steps", "stepcount", "stress", "score", "level", "category",
        "bioage", "biologicalage", "age", "respiratory", "vo2", "workout",
        "energy", "calorie", "mindful", "baseline", "value", "bucket", "range",
    ]

    /// Every parameter key the app may send, and the values each may take.
    static let allowedValues: [String: Set<String>] = [
        "ok": ["true", "false"],
        "purchased": ["true", "false"],
        "trial": ["true", "false"],
        "restored": ["true", "false"],
        "plan": Set(AnalyticsPlan.allCases.map(\.rawValue)),
        "state": Set(AnalyticsSubscriptionState.allCases.map(\.rawValue)),
        "where": Set(AnalyticsShareSource.allCases.map(\.rawValue)),
        "reason": Set(AnalyticsPaywallReason.allCases.map(\.rawValue)),
        // Fixed by hand rather than read from the enums, so a new value has
        // to be reviewed before it may leave the device.
        "screen": [
            "onboarding_welcome", "onboarding_health", "onboarding_success", "home",
            "measurement_result", "action", "trends", "history", "measurement_detail",
            "breathing_intro", "breathing_session", "breathing_summary", "mini_walk", "chat",
            "characters", "character_detail", "bio_detail", "science", "settings", "appearance",
            "watch_face", "data_export", "data_options", "data_delete", "about", "premium"
        ],
        "button": [
            "science_info", "habit_more", "habit_less", "trends_week", "trends_month", "trends_3m",
            "load_earlier", "breathing_end_early", "breathing_pause", "breathing_skip_cycle",
            "walk_pause", "walk_resume", "walk_end", "chat_clear", "chat_close", "export_data"
        ],
        "name": ["home", "action", "trends", "settings"],
        "source": ["action", "measurement_detail", "settings"],
        "chat": ["ripple", "coach"]
    ]

    private static func normalized(_ text: String) -> String {
        text.lowercased().replacingOccurrences(of: "_", with: "")
            .replacingOccurrences(of: "-", with: "")
    }

    private static func forbiddenHit(in text: String) -> String? {
        let flat = normalized(text)
        return forbiddenFragments.first { flat.contains($0) }
    }

    @Test("no event name, parameter key or value contains a forbidden fragment")
    func noForbiddenFragments() {
        for event in AnalyticsEvent.auditCases {
            #expect(Self.forbiddenHit(in: event.name) == nil, "name \(event.name)")
            for (key, value) in event.parameters {
                #expect(Self.forbiddenHit(in: key) == nil, "\(event.name).\(key)")
                #expect(Self.forbiddenHit(in: value) == nil, "\(event.name).\(key)=\(value)")
            }
        }
    }

    @Test("every parameter key and value is on the allowlist")
    func parametersAreAllowlisted() {
        for event in AnalyticsEvent.auditCases {
            for (key, value) in event.parameters {
                let allowed = Self.allowedValues[key]
                #expect(allowed != nil, "unexpected key \(event.name).\(key)")
                #expect(allowed?.contains(value) == true, "\(event.name).\(key)=\(value)")
            }
        }
    }

    @Test("no parameter value is numeric")
    func noNumericValues() {
        for event in AnalyticsEvent.auditCases {
            for (key, value) in event.parameters {
                #expect(Double(value) == nil, "\(event.name).\(key)=\(value)")
            }
        }
    }

    @Test("there is no HealthKit 'granted' event")
    func noGrantedEvent() {
        let names = AnalyticsEvent.auditCases.map(\.name)
        #expect(!names.contains { $0.contains("granted") || $0.contains("authorized") })
    }

    @Test("the guard itself catches a leak")
    func guardDetectsLeak() {
        #expect(Self.forbiddenHit(in: "hrv_bucket") != nil)
        #expect(Self.forbiddenHit(in: "stress_level") != nil)
        #expect(Self.forbiddenHit(in: "sleepHours") != nil)
    }
}
