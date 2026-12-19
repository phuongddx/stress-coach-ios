import Foundation
import Testing
@testable import StressMonitor

@MainActor
@Suite("Analytics events")
struct AnalyticsEventTests {

    private static let eventTrackingV2: [(AnalyticsEvent, String, [String: String])] = [
        (.appOpened, "app_opened", [:]),
        (.chatOpened(source: .action, chat: .ripple), "chat_opened", ["source": "action", "chat": "ripple"]),
        (.chatOpened(source: .action, chat: .coach), "chat_opened", ["source": "action", "chat": "coach"]),
        (.chatOpened(source: .measurementDetail, chat: .ripple), "chat_opened",
         ["source": "measurement_detail", "chat": "ripple"]),
        (.chatOpened(source: .measurementDetail, chat: .coach), "chat_opened",
         ["source": "measurement_detail", "chat": "coach"]),
        (.chatOpened(source: .settings, chat: .ripple), "chat_opened", ["source": "settings", "chat": "ripple"]),
        (.chatOpened(source: .settings, chat: .coach), "chat_opened", ["source": "settings", "chat": "coach"]),
        (.chatInputSent(chat: .ripple), "chat_input_sent", ["chat": "ripple"]),
        (.chatInputSent(chat: .coach), "chat_input_sent", ["chat": "coach"]),
        (.miniWalkStarted, "mini_walk_started", [:]),
        (.miniWalkCompleted, "mini_walk_completed", [:]),
        (.accountDeleteRequested, "account_delete_requested", [:]),
        (.tabViewed(name: .home), "tab_viewed", ["name": "home"]),
        (.tabViewed(name: .action), "tab_viewed", ["name": "action"]),
        (.tabViewed(name: .trends), "tab_viewed", ["name": "trends"]),
        (.tabViewed(name: .settings), "tab_viewed", ["name": "settings"]),
        (.breathingStarted, "breathing_started", [:]),
        (.moodCheckinSubmitted, "mood_checkin_submitted", [:]),
        (.measurementOpened, "measurement_opened", [:]),
        (.paywallPlanSelected(plan: .monthly), "paywall_plan_selected", ["plan": "monthly"]),
        (.paywallPlanSelected(plan: .annual), "paywall_plan_selected", ["plan": "annual"]),
        (.paywallPlanSelected(plan: .creditsSmall), "paywall_plan_selected", ["plan": "credits_small"]),
        (.paywallPlanSelected(plan: .creditsLarge), "paywall_plan_selected", ["plan": "credits_large"]),
        (.deleteDataRequested, "delete_data_requested", [:]),
        (.purchaseStarted(plan: .creditsSmall), "purchase_started", ["plan": "credits_small"]),
        (.purchaseStarted(plan: .creditsLarge), "purchase_started", ["plan": "credits_large"]),
        (.purchaseCompleted(plan: .creditsSmall, trial: false), "purchase_completed",
         ["plan": "credits_small", "trial": "false"]),
        (.purchaseCancelled(plan: .creditsLarge), "purchase_cancelled", ["plan": "credits_large"]),
        (.purchasePending(plan: .creditsSmall), "purchase_pending", ["plan": "credits_small"]),
        (.purchaseFailed(plan: .creditsLarge), "purchase_failed", ["plan": "credits_large"]),
        (.screenViewed(.onboardingWelcome), "screen_viewed", ["screen": "onboarding_welcome"]),
        (.screenViewed(.onboardingHealth), "screen_viewed", ["screen": "onboarding_health"]),
        (.screenViewed(.onboardingSuccess), "screen_viewed", ["screen": "onboarding_success"]),
        (.screenViewed(.home), "screen_viewed", ["screen": "home"]),
        (.screenViewed(.measurementResult), "screen_viewed", ["screen": "measurement_result"]),
        (.screenViewed(.action), "screen_viewed", ["screen": "action"]),
        (.screenViewed(.trends), "screen_viewed", ["screen": "trends"]),
        (.screenViewed(.history), "screen_viewed", ["screen": "history"]),
        (.screenViewed(.measurementDetail), "screen_viewed", ["screen": "measurement_detail"]),
        (.screenViewed(.breathingIntro), "screen_viewed", ["screen": "breathing_intro"]),
        (.screenViewed(.breathingSession), "screen_viewed", ["screen": "breathing_session"]),
        (.screenViewed(.breathingSummary), "screen_viewed", ["screen": "breathing_summary"]),
        (.screenViewed(.miniWalk), "screen_viewed", ["screen": "mini_walk"]),
        (.screenViewed(.chat), "screen_viewed", ["screen": "chat"]),
        (.screenViewed(.characters), "screen_viewed", ["screen": "characters"]),
        (.screenViewed(.characterDetail), "screen_viewed", ["screen": "character_detail"]),
        (.screenViewed(.bioDetail), "screen_viewed", ["screen": "bio_detail"]),
        (.screenViewed(.science), "screen_viewed", ["screen": "science"]),
        (.screenViewed(.settings), "screen_viewed", ["screen": "settings"]),
        (.screenViewed(.appearance), "screen_viewed", ["screen": "appearance"]),
        (.screenViewed(.watchFace), "screen_viewed", ["screen": "watch_face"]),
        (.screenViewed(.dataExport), "screen_viewed", ["screen": "data_export"]),
        (.screenViewed(.dataOptions), "screen_viewed", ["screen": "data_options"]),
        (.screenViewed(.dataDelete), "screen_viewed", ["screen": "data_delete"]),
        (.screenViewed(.about), "screen_viewed", ["screen": "about"]),
        (.screenViewed(.premium), "screen_viewed", ["screen": "premium"]),
        (.buttonTapped(.scienceInfo), "button_tapped", ["button": "science_info"]),
        (.buttonTapped(.habitMore), "button_tapped", ["button": "habit_more"]),
        (.buttonTapped(.habitLess), "button_tapped", ["button": "habit_less"]),
        (.buttonTapped(.trendsWeek), "button_tapped", ["button": "trends_week"]),
        (.buttonTapped(.trendsMonth), "button_tapped", ["button": "trends_month"]),
        (.buttonTapped(.trends3M), "button_tapped", ["button": "trends_3m"]),
        (.buttonTapped(.loadEarlier), "button_tapped", ["button": "load_earlier"]),
        (.buttonTapped(.breathingEndEarly), "button_tapped", ["button": "breathing_end_early"]),
        (.buttonTapped(.breathingPause), "button_tapped", ["button": "breathing_pause"]),
        (.buttonTapped(.breathingSkipCycle), "button_tapped", ["button": "breathing_skip_cycle"]),
        (.buttonTapped(.walkPause), "button_tapped", ["button": "walk_pause"]),
        (.buttonTapped(.walkResume), "button_tapped", ["button": "walk_resume"]),
        (.buttonTapped(.walkEnd), "button_tapped", ["button": "walk_end"]),
        (.buttonTapped(.chatClear), "button_tapped", ["button": "chat_clear"]),
        (.buttonTapped(.chatClose), "button_tapped", ["button": "chat_close"]),
        (.buttonTapped(.exportData), "button_tapped", ["button": "export_data"])
    ]

    @Test("every event has its documented name and parameters")
    func namesAndParameters() {
        let expected: [(AnalyticsEvent, String, [String: String])] = [
            (.onboardingStarted, "onboarding_started", [:]),
            (.healthKitPromptCompleted(ok: true), "healthkit_prompt_completed", ["ok": "true"]),
            (.healthKitPromptCompleted(ok: false), "healthkit_prompt_completed", ["ok": "false"]),
            (.onboardingCompleted, "onboarding_completed", [:]),
            (.firstMeasurementShown, "first_measurement_shown", [:]),
            (.paywallViewed(reason: .trends), "paywall_viewed", ["reason": "trends"]),
            (.paywallDismissed(reason: .onboarding, purchased: false), "paywall_dismissed",
             ["reason": "onboarding", "purchased": "false"]),
            (.purchaseStarted(plan: .annual), "purchase_started", ["plan": "annual"]),
            (.purchaseCompleted(plan: .monthly, trial: true), "purchase_completed",
             ["plan": "monthly", "trial": "true"]),
            (.purchaseCancelled(plan: .annual), "purchase_cancelled", ["plan": "annual"]),
            (.purchasePending(plan: .annual), "purchase_pending", ["plan": "annual"]),
            (.purchaseFailed(plan: .monthly), "purchase_failed", ["plan": "monthly"]),
            (.restoreTapped, "restore_tapped", [:]),
            (.restoreResult(restored: true), "restore_result", ["restored": "true"]),
            (.subscriptionStateChanged(state: .active), "subscription_state_changed", ["state": "active"]),
            (.calmSessionCompleted, "calm_session_completed", [:]),
            (.shareTapped(where: .historyDetail), "share_tapped", ["where": "history_detail"]),
        ]
        for (event, name, parameters) in expected + Self.eventTrackingV2 {
            #expect(event.name == name)
            #expect(event.parameters == parameters, "\(name)")
        }
    }

    @Test("track sends every event tracking v2 signal with its wire name and parameters")
    func trackSendsEventTrackingV2Signals() {
        let (analytics, client, _) = makeRecordingAnalytics()
        analytics.track(.appOpened)
        analytics.track(.chatOpened(source: .settings, chat: .coach))
        analytics.track(.chatInputSent(chat: .ripple))
        analytics.track(.miniWalkStarted)
        analytics.track(.miniWalkCompleted)
        analytics.track(.accountDeleteRequested)
        analytics.track(.tabViewed(name: .trends))
        analytics.track(.breathingStarted)
        analytics.track(.moodCheckinSubmitted)
        analytics.track(.measurementOpened)
        analytics.track(.paywallPlanSelected(plan: .creditsSmall))
        analytics.track(.deleteDataRequested)
        analytics.track(.screenViewed(.premium))
        analytics.track(.buttonTapped(.walkEnd))
        #expect(client.names == [
            "app_opened", "chat_opened", "chat_input_sent", "mini_walk_started", "mini_walk_completed",
            "account_delete_requested", "tab_viewed", "breathing_started", "mood_checkin_submitted",
            "measurement_opened", "paywall_plan_selected", "delete_data_requested", "screen_viewed",
            "button_tapped"
        ])
        #expect(client.sent.map(\.parameters) == [
            [:], ["source": "settings", "chat": "coach"], ["chat": "ripple"], [:], [:], [:],
            ["name": "trends"], [:], [:], [:], ["plan": "credits_small"], [:], ["screen": "premium"],
            ["button": "walk_end"]
        ])
    }

    @Test("only the four funnel milestones are once per install")
    func milestones() {
        let once = Set(AnalyticsEvent.auditCases.filter(\.isOncePerInstall).map(\.name))
        #expect(once == ["onboarding_started", "healthkit_prompt_completed",
                         "onboarding_completed", "first_measurement_shown"])
    }

    @Test("audit list covers every event name")
    func auditCasesCoverEveryName() {
        #expect(Set(AnalyticsEvent.auditCases.map(\.name)) == [
            "onboarding_started", "healthkit_prompt_completed", "onboarding_completed",
            "first_measurement_shown", "paywall_viewed", "paywall_dismissed",
            "purchase_started", "purchase_completed", "purchase_cancelled", "purchase_pending",
            "purchase_failed", "restore_tapped", "restore_result", "subscription_state_changed",
            "calm_session_completed", "share_tapped",
            "app_opened", "chat_opened", "chat_input_sent", "mini_walk_started",
            "mini_walk_completed", "account_delete_requested", "tab_viewed", "breathing_started",
            "mood_checkin_submitted", "measurement_opened", "paywall_plan_selected",
            "delete_data_requested", "screen_viewed", "button_tapped"
        ])
    }

    @Test("audit list carries every value of each new kind, as many as the spec lists")
    func auditCasesPerNewKind() {
        var screens: [AnalyticsScreen] = []
        var buttons: [AnalyticsButton] = []
        var tabs: [AnalyticsTab] = []
        var chatOpens: [String] = []
        var chatInputs: [AnalyticsChat] = []
        for event in AnalyticsEvent.auditCases {
            switch event {
            case .screenViewed(let screen): screens.append(screen)
            case .buttonTapped(let button): buttons.append(button)
            case .tabViewed(let name): tabs.append(name)
            case .chatOpened(let source, let chat): chatOpens.append("\(source.rawValue)/\(chat.rawValue)")
            case .chatInputSent(let chat): chatInputs.append(chat)
            default: break
            }
        }
        #expect(screens.count == 26)
        #expect(buttons.count == 16)
        #expect(tabs.count == 4)
        #expect(chatOpens.count == 6)
        #expect(chatInputs.count == 2)
        #expect(Set(screens) == Set(AnalyticsScreen.allCases))
        #expect(Set(buttons) == Set(AnalyticsButton.allCases))
        #expect(Set(tabs) == Set(AnalyticsTab.allCases))
        #expect(chatOpens.sorted() == [
            "action/coach", "action/ripple",
            "measurement_detail/coach", "measurement_detail/ripple",
            "settings/coach", "settings/ripple"
        ])
        #expect(Set(chatInputs) == Set(AnalyticsChat.allCases))
    }

    @Test("paywall reasons collapse chart and feature names")
    func paywallReasonMapping() {
        #expect(AnalyticsPaywallReason(.feature(named: "anything")) == .feature)
        #expect(AnalyticsPaywallReason(.trendsLongRange) == .trends)
        #expect(AnalyticsPaywallReason(.bioAgeDetail) == .bioDetail)
        #expect(AnalyticsPaywallReason(.outOfCredits) == .outOfCredits)
        #expect(AnalyticsPlan(.annual) == .annual)
        #expect(AnalyticsPlan(.monthly) == .monthly)
        #expect(AnalyticsPlan(CreditPackID.small) == .creditsSmall)
        #expect(AnalyticsPlan(CreditPackID.large) == .creditsLarge)
        #expect(AnalyticsTab(.home) == .home)
        #expect(AnalyticsTab(.trend) == .trends)
        #expect(AnalyticsTab(.settings) == .settings)
    }
}

@MainActor
@Suite("Analytics delivery")
struct AnalyticsDeliveryTests {

    @Test("a milestone is sent once per install")
    func milestoneSentOnce() {
        let (analytics, client, _) = makeRecordingAnalytics()
        analytics.track(.onboardingStarted)
        analytics.track(.onboardingStarted)
        analytics.track(.firstMeasurementShown)
        analytics.track(.firstMeasurementShown)
        #expect(client.names == ["onboarding_started", "first_measurement_shown"])
    }

    @Test("the sent flag survives a new Analytics instance on the same defaults")
    func milestoneFlagPersists() {
        let (analytics, _, defaults) = makeRecordingAnalytics()
        analytics.track(.onboardingCompleted)
        let client = RecordingAnalyticsClient()
        Analytics(client: client, defaults: defaults).track(.onboardingCompleted)
        #expect(client.sent.isEmpty)
    }

    @Test("the no-op client does not mark milestones as sent")
    func noopDoesNotConsumeMilestone() {
        let (analytics, _, defaults) = makeRecordingAnalytics(isLive: false)
        analytics.track(.healthKitPromptCompleted(ok: true))
        let live = RecordingAnalyticsClient()
        Analytics(client: live, defaults: defaults).track(.healthKitPromptCompleted(ok: true))
        #expect(live.names == ["healthkit_prompt_completed"])
    }

    @Test("repeatable events are sent every time")
    func repeatableEvents() {
        let (analytics, client, _) = makeRecordingAnalytics()
        analytics.track(.calmSessionCompleted)
        analytics.track(.calmSessionCompleted)
        analytics.track(.shareTapped(where: .breathing))
        #expect(client.names == ["calm_session_completed", "calm_session_completed", "share_tapped"])
    }

    @Test("with the generic flag off, only screen_viewed and button_tapped are dropped")
    func genericFlagOffDropsOnlyGenericEvents() {
        let (analytics, client, _) = makeRecordingAnalytics(genericEventsEnabled: false)
        for event in AnalyticsEvent.auditCases {
            analytics.track(event)
        }
        let expected = Set(AnalyticsEvent.auditCases.map(\.name)).subtracting(["screen_viewed", "button_tapped"])
        #expect(Set(client.names) == expected)
    }

    @Test("with the generic flag on, screen_viewed and button_tapped are sent")
    func genericFlagOnSendsGenericEvents() {
        let (analytics, client, _) = makeRecordingAnalytics(genericEventsEnabled: true)
        analytics.track(.screenViewed(.home))
        analytics.track(.buttonTapped(.walkEnd))
        #expect(client.names == ["screen_viewed", "button_tapped"])
    }

    @Test("the shipped default sends the generic signals")
    func shippedDefaultSendsGenericSignals() throws {
        #expect(AnalyticsConfiguration.genericEventsEnabled)
        let client = RecordingAnalyticsClient()
        let defaults = try #require(UserDefaults(suiteName: "AnalyticsTests_\(UUID().uuidString)"))
        Analytics(client: client, defaults: defaults).track(.screenViewed(.home))
        #expect(client.names == ["screen_viewed"])
    }
}

@Suite("Analytics configuration")
struct AnalyticsConfigurationTests {

    @Test("empty, missing or unexpanded App IDs mean analytics is off")
    func appIDParsing() {
        let key = AnalyticsConfiguration.appIDInfoKey
        #expect(AnalyticsConfiguration.appID(from: nil) == nil)
        #expect(AnalyticsConfiguration.appID(from: [:]) == nil)
        #expect(AnalyticsConfiguration.appID(from: [key: ""]) == nil)
        #expect(AnalyticsConfiguration.appID(from: [key: "  "]) == nil)
        #expect(AnalyticsConfiguration.appID(from: [key: "$(TELEMETRYDECK_APP_ID)"]) == nil)
        #expect(AnalyticsConfiguration.appID(from: [key: " ABC-123 "]) == "ABC-123")
    }

    @Test("no App ID or a test run gives the no-op client")
    func makeClientFallsBackToNoop() {
        let key = AnalyticsConfiguration.appIDInfoKey
        #expect(AnalyticsConfiguration.makeClient(info: [key: ""], isRunningTests: false).isLive == false)
        #expect(AnalyticsConfiguration.makeClient(info: [key: "ABC"], isRunningTests: true).isLive == false)
    }

    @Test("the host app ships the committed TelemetryDeck App ID")
    func committedAppIDReachesInfoPlist() {
        #expect(AnalyticsConfiguration.appID(from: Bundle.main.infoDictionary)
            == "374E17AB-2B33-427A-B186-A0F43810459B")
    }

    @Test("Debug builds send in TelemetryDeck test mode")
    func debugUsesTestMode() {
        #if DEBUG
        #expect(TelemetryDeckAnalyticsClient.isTestMode)
        #else
        #expect(!TelemetryDeckAnalyticsClient.isTestMode)
        #endif
    }

    @Test("salt is a fixed 64-character hex string")
    func saltShape() {
        let salt = TelemetryDeckAnalyticsClient.salt
        #expect(salt.count == 64)
        #expect(salt.allSatisfy { $0.isHexDigit && !$0.isUppercase })
    }
}
