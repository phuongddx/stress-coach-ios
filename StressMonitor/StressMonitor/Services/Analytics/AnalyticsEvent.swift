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
    case appOpened
    case chatOpened(source: AnalyticsChatSource, chat: AnalyticsChat)
    case chatInputSent(chat: AnalyticsChat)
    case miniWalkStarted
    case miniWalkCompleted
    case accountDeleteRequested
    case tabViewed(name: AnalyticsTab)
    case breathingStarted
    case moodCheckinSubmitted
    case measurementOpened
    case paywallPlanSelected(plan: AnalyticsPlan)
    case deleteDataRequested
    case screenViewed(AnalyticsScreen)
    case buttonTapped(AnalyticsButton)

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
        case .appOpened: return "app_opened"
        case .chatOpened: return "chat_opened"
        case .chatInputSent: return "chat_input_sent"
        case .miniWalkStarted: return "mini_walk_started"
        case .miniWalkCompleted: return "mini_walk_completed"
        case .accountDeleteRequested: return "account_delete_requested"
        case .tabViewed: return "tab_viewed"
        case .breathingStarted: return "breathing_started"
        case .moodCheckinSubmitted: return "mood_checkin_submitted"
        case .measurementOpened: return "measurement_opened"
        case .paywallPlanSelected: return "paywall_plan_selected"
        case .deleteDataRequested: return "delete_data_requested"
        case .screenViewed: return "screen_viewed"
        case .buttonTapped: return "button_tapped"
        }
    }

    var parameters: [String: String] {
        switch self {
        case .onboardingStarted, .onboardingCompleted, .firstMeasurementShown,
             .restoreTapped, .calmSessionCompleted,
             .appOpened, .miniWalkStarted, .miniWalkCompleted, .accountDeleteRequested,
             .breathingStarted, .moodCheckinSubmitted, .measurementOpened, .deleteDataRequested:
            return [:]
        case .healthKitPromptCompleted(let ok):
            return ["ok": String(ok)]
        case .paywallViewed(let reason):
            return ["reason": reason.rawValue]
        case .paywallDismissed(let reason, let purchased):
            return ["reason": reason.rawValue, "purchased": String(purchased)]
        case .purchaseStarted(let plan), .purchaseCancelled(let plan),
             .purchasePending(let plan), .purchaseFailed(let plan), .paywallPlanSelected(let plan):
            return ["plan": plan.rawValue]
        case .purchaseCompleted(let plan, let trial):
            return ["plan": plan.rawValue, "trial": String(trial)]
        case .restoreResult(let restored):
            return ["restored": String(restored)]
        case .subscriptionStateChanged(let state):
            return ["state": state.rawValue]
        case .shareTapped(let source):
            return ["where": source.rawValue]
        case .chatOpened(let source, let chat):
            return ["source": source.rawValue, "chat": chat.rawValue]
        case .chatInputSent(let chat):
            return ["chat": chat.rawValue]
        case .tabViewed(let name):
            return ["name": name.rawValue]
        case .screenViewed(let screen):
            return ["screen": screen.rawValue]
        case .buttonTapped(let button):
            return ["button": button.rawValue]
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

    var isGeneric: Bool {
        switch self {
        case .screenViewed, .buttonTapped: return true
        default: return false
        }
    }

    /// Every case with every possible parameter value, for the audit tests.
    static var auditCases: [AnalyticsEvent] {
        var cases: [AnalyticsEvent] = [
            .onboardingStarted, .onboardingCompleted, .firstMeasurementShown,
            .restoreTapped, .calmSessionCompleted,
            .appOpened, .miniWalkStarted, .miniWalkCompleted, .accountDeleteRequested,
            .breathingStarted, .moodCheckinSubmitted, .measurementOpened, .deleteDataRequested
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
            cases.append(.paywallPlanSelected(plan: plan))
        }
        for state in AnalyticsSubscriptionState.allCases {
            cases.append(.subscriptionStateChanged(state: state))
        }
        for source in AnalyticsShareSource.allCases {
            cases.append(.shareTapped(where: source))
        }
        for source in AnalyticsChatSource.allCases {
            for chat in AnalyticsChat.allCases {
                cases.append(.chatOpened(source: source, chat: chat))
            }
        }
        for chat in AnalyticsChat.allCases {
            cases.append(.chatInputSent(chat: chat))
        }
        for tab in AnalyticsTab.allCases {
            cases.append(.tabViewed(name: tab))
        }
        for screen in AnalyticsScreen.allCases {
            cases.append(.screenViewed(screen))
        }
        for button in AnalyticsButton.allCases {
            cases.append(.buttonTapped(button))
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
    /// Reserved: no screen sells credit packs in 1.2.0.
    case creditsSmall = "credits_small"
    case creditsLarge = "credits_large"

    init(_ period: SubscriptionPeriod) {
        switch period {
        case .monthly: self = .monthly
        case .annual: self = .annual
        }
    }

    init(_ pack: CreditPackID) {
        switch pack {
        case .small: self = .creditsSmall
        case .large: self = .creditsLarge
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

/// Which of the app's two chats a signal is about. Without it the paid chat
/// funnel would count Ripple and Health Coach as one.
enum AnalyticsChat: String, CaseIterable {
    case ripple
    case coach
}

enum AnalyticsChatSource: String, CaseIterable {
    case action
    case measurementDetail = "measurement_detail"
    case settings
}

enum AnalyticsTab: String, CaseIterable {
    case home
    case action
    case trends
    case settings

    init(_ tab: TabItem) {
        switch tab {
        case .home: self = .home
        case .action: self = .action
        case .trend: self = .trends
        case .settings: self = .settings
        }
    }
}

/// `bio_detail` and `data_options` are not the research report's names: the
/// report's names fail `HealthDataLeakGuardTests`.
enum AnalyticsScreen: String, CaseIterable {
    case onboardingWelcome = "onboarding_welcome"
    case onboardingHealth = "onboarding_health"
    case onboardingSuccess = "onboarding_success"
    case home
    case measurementResult = "measurement_result"
    case action
    case trends
    case history
    case measurementDetail = "measurement_detail"
    case breathingIntro = "breathing_intro"
    case breathingSession = "breathing_session"
    case breathingSummary = "breathing_summary"
    case miniWalk = "mini_walk"
    case chat
    case characters
    case characterDetail = "character_detail"
    case bioDetail = "bio_detail"
    case science
    case settings
    case appearance
    case watchFace = "watch_face"
    case dataExport = "data_export"
    case dataOptions = "data_options"
    case dataDelete = "data_delete"
    case about
    case premium
}

enum AnalyticsButton: String, CaseIterable {
    case scienceInfo = "science_info"
    case habitMore = "habit_more"
    case habitLess = "habit_less"
    case trendsWeek = "trends_week"
    case trendsMonth = "trends_month"
    case trends3M = "trends_3m"
    case loadEarlier = "load_earlier"
    case breathingEndEarly = "breathing_end_early"
    case breathingPause = "breathing_pause"
    case breathingSkipCycle = "breathing_skip_cycle"
    case walkPause = "walk_pause"
    case walkResume = "walk_resume"
    case walkEnd = "walk_end"
    case chatClear = "chat_clear"
    case chatClose = "chat_close"
    case exportData = "export_data"
}
