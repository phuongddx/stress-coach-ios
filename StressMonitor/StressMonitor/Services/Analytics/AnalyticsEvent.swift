import Foundation

/// Every product-analytics signal the app may send.
///
/// Privacy rule (DECISIONS.md, 2026-12-07): parameters are enums, bools or
/// counts only. Nothing read from or derived from Apple Health may appear in
/// a signal name, parameter key or value — not as a number, not as a range or
/// bucket, not as a level. `HealthDataLeakGuardTests` walks every case below
/// and fails on a forbidden key, so a new case must be added to
/// `AnalyticsEvent.auditCases` too.
///
/// There is deliberately no "permission granted" signal: iOS never tells an
/// app whether read access was denied, so `healthKitPromptCompleted(ok:)`
/// only reports that the system prompt returned without an error.
enum AnalyticsEvent: Equatable {
    case onboardingStarted
    case healthKitPromptCompleted(ok: Bool)
    case onboardingCompleted
    case firstMeasurementShown
    case paywallViewed(reason: AnalyticsPaywallReason)
    case paywallDismissed(reason: AnalyticsPaywallReason, purchased: Bool)
    case purchaseStarted(plan: AnalyticsPlan)
    case purchaseCompleted(plan: AnalyticsPlan, trial: Bool)
    case purchaseCancelled(plan: AnalyticsPlan)
    case purchasePending(plan: AnalyticsPlan)
    case purchaseFailed(plan: AnalyticsPlan)
    case restoreTapped
    case restoreResult(restored: Bool)
    case subscriptionStateChanged(state: AnalyticsSubscriptionState)
    case calmSessionCompleted
    case shareTapped(where: AnalyticsShareSource)

    var name: String {
        switch self {
        case .onboardingStarted: return "onboarding_started"
        case .healthKitPromptCompleted: return "healthkit_prompt_completed"
        case .onboardingCompleted: return "onboarding_completed"
        case .firstMeasurementShown: return "first_measurement_shown"
        case .paywallViewed: return "paywall_viewed"
        case .paywallDismissed: return "paywall_dismissed"
        case .purchaseStarted: return "purchase_started"
        case .purchaseCompleted: return "purchase_completed"
        case .purchaseCancelled: return "purchase_cancelled"
        case .purchasePending: return "purchase_pending"
        case .purchaseFailed: return "purchase_failed"
        case .restoreTapped: return "restore_tapped"
        case .restoreResult: return "restore_result"
        case .subscriptionStateChanged: return "subscription_state_changed"
        case .calmSessionCompleted: return "calm_session_completed"
        case .shareTapped: return "share_tapped"
        }
    }

    var parameters: [String: String] {
        switch self {
        case .onboardingStarted, .onboardingCompleted, .firstMeasurementShown,
             .restoreTapped, .calmSessionCompleted:
            return [:]
        case .healthKitPromptCompleted(let ok):
            return ["ok": String(ok)]
        case .paywallViewed(let reason):
            return ["reason": reason.rawValue]
        case .paywallDismissed(let reason, let purchased):
            return ["reason": reason.rawValue, "purchased": String(purchased)]
        case .purchaseStarted(let plan), .purchaseCancelled(let plan),
             .purchasePending(let plan), .purchaseFailed(let plan):
            return ["plan": plan.rawValue]
        case .purchaseCompleted(let plan, let trial):
            return ["plan": plan.rawValue, "trial": String(trial)]
        case .restoreResult(let restored):
            return ["restored": String(restored)]
        case .subscriptionStateChanged(let state):
            return ["state": state.rawValue]
        case .shareTapped(let source):
            return ["where": source.rawValue]
        }
    }

    /// Milestones are sent at most once per install (funnel stages).
    var isOncePerInstall: Bool {
        switch self {
        case .onboardingStarted, .healthKitPromptCompleted, .onboardingCompleted,
             .firstMeasurementShown:
            return true
        default:
            return false
        }
    }

    /// Every case with every possible parameter value, for the audit tests.
    static var auditCases: [AnalyticsEvent] {
        var cases: [AnalyticsEvent] = [
            .onboardingStarted, .onboardingCompleted, .firstMeasurementShown,
            .restoreTapped, .calmSessionCompleted
        ]
        for flag in [true, false] {
            cases.append(.healthKitPromptCompleted(ok: flag))
            cases.append(.restoreResult(restored: flag))
        }
        for reason in AnalyticsPaywallReason.allCases {
            cases.append(.paywallViewed(reason: reason))
            cases.append(.paywallDismissed(reason: reason, purchased: true))
            cases.append(.paywallDismissed(reason: reason, purchased: false))
        }
        for plan in AnalyticsPlan.allCases {
            cases.append(.purchaseStarted(plan: plan))
            cases.append(.purchaseCompleted(plan: plan, trial: true))
            cases.append(.purchaseCompleted(plan: plan, trial: false))
            cases.append(.purchaseCancelled(plan: plan))
            cases.append(.purchasePending(plan: plan))
            cases.append(.purchaseFailed(plan: plan))
        }
        for state in AnalyticsSubscriptionState.allCases {
            cases.append(.subscriptionStateChanged(state: state))
        }
        for source in AnalyticsShareSource.allCases {
            cases.append(.shareTapped(where: source))
        }
        return cases
    }
}

/// Coarse paywall entry point. Chart and feature reasons are collapsed so no
/// chart or metric name leaves the device.
enum AnalyticsPaywallReason: String, CaseIterable {
    case onboarding
    case trends
    case bioDetail = "bio_detail"
    case characters
    case breathing
    case chart
    case outOfCredits = "out_of_credits"
    case feature
    case general

    init(_ reason: PaywallReason) {
        switch reason {
        case .onboarding: self = .onboarding
        case .trendsLongRange: self = .trends
        case .bioAgeDetail: self = .bioDetail
        case .characters: self = .characters
        case .breathingAdvanced: self = .breathing
        case .chart: self = .chart
        case .outOfCredits: self = .outOfCredits
        case .feature: self = .feature
        case .general: self = .general
        }
    }
}

enum AnalyticsPlan: String, CaseIterable {
    case monthly
    case annual

    init(_ period: SubscriptionPeriod) {
        switch period {
        case .monthly: self = .monthly
        case .annual: self = .annual
        }
    }
}

enum AnalyticsSubscriptionState: String, CaseIterable {
    case active
    case inactive
}

enum AnalyticsShareSource: String, CaseIterable {
    case breathing
    case historyDetail = "history_detail"
}
