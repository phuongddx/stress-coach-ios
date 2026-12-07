import Foundation
import Testing
@testable import StressMonitor

@MainActor
@Suite("Analytics events")
struct AnalyticsEventTests {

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
        for (event, name, parameters) in expected {
            #expect(event.name == name)
            #expect(event.parameters == parameters, "\(name)")
        }
    }

    @Test("only the four funnel milestones are once per install")
    func milestones() {
        let once = Set(AnalyticsEvent.auditCases.filter(\.isOncePerInstall).map(\.name))
        #expect(once == ["onboarding_started", "healthkit_prompt_completed",
                         "onboarding_completed", "first_measurement_shown"])
    }

    @Test("audit list covers every event name")
    func auditCasesCoverEveryName() {
        #expect(Set(AnalyticsEvent.auditCases.map(\.name)).count == 16)
    }

    @Test("paywall reasons collapse chart and feature names")
    func paywallReasonMapping() {
        #expect(AnalyticsPaywallReason(.feature(named: "anything")) == .feature)
        #expect(AnalyticsPaywallReason(.trendsLongRange) == .trends)
        #expect(AnalyticsPaywallReason(.bioAgeDetail) == .bioDetail)
        #expect(AnalyticsPaywallReason(.outOfCredits) == .outOfCredits)
        #expect(AnalyticsPlan(.annual) == .annual)
        #expect(AnalyticsPlan(.monthly) == .monthly)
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
