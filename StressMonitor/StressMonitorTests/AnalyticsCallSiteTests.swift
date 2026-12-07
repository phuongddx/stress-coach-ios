import Foundation
import Testing
@testable import StressMonitor

private final class AnalyticsFakeStoreKitService: StoreKitServiceProtocol {
    var stubbedPlans: [SubscriptionPlan] = SubscriptionPlan.defaultPlans
    var purchaseStub: (() async throws -> Void)?
    var restoreStub: (() async throws -> Void)?

    var availablePlans: [SubscriptionPlan] { get async { stubbedPlans } }
    var availablePacks: [CreditPack] { get async { CreditPack.defaultPacks } }
    var isPremiumUser: Bool { get async { false } }
    func purchase(_ plan: SubscriptionPlan) async throws { try await purchaseStub?() }
    func purchase(pack: CreditPack) async throws {}
    func restorePurchases() async throws { try await restoreStub?() }
    func fetchPurchaseHistory() async -> [String] { [] }
    func refreshEntitlements() async {}
    func isEligibleForIntroOffer(for period: SubscriptionPeriod) async -> Bool { false }
}

@MainActor
@Suite("Analytics call sites: paywall and purchase")
struct AnalyticsCallSiteTests {

    private func makeState(isPremium: Bool = false) -> PremiumState {
        let defaults = UserDefaults(suiteName: "AnalyticsCallSiteTests_\(UUID().uuidString)")!
        let state = PremiumState(defaults: defaults, key: "isPremiumUser")
        state.isPremiumUser = isPremium
        return state
    }

    // MARK: Paywall

    @Test("presenting the paywall sends paywall_viewed with the coarse reason")
    func paywallViewed() {
        let (analytics, client, _) = makeRecordingAnalytics()
        let paywall = PaywallController(premiumState: makeState(), availability: .enabled, analytics: analytics)
        paywall.present(reason: .chart(PlusChartID.allCases[0]))
        #expect(client.sent.map(\.name) == ["paywall_viewed"])
        #expect(client.sent.first?.parameters == ["reason": "chart"])
    }

    @Test("dismissing sends paywall_dismissed with the reason and purchase outcome")
    func paywallDismissed() {
        let (analytics, client, _) = makeRecordingAnalytics()
        let state = makeState()
        let paywall = PaywallController(premiumState: state, availability: .enabled, analytics: analytics)
        paywall.present(reason: .trendsLongRange)
        paywall.dismiss()
        #expect(client.names == ["paywall_viewed", "paywall_dismissed"])
        #expect(client.sent.last?.parameters == ["reason": "trends", "purchased": "false"])

        paywall.present(reason: .onboarding)
        state.isPremiumUser = true
        paywall.presentation = nil  // the cover binding writes nil on swipe-down
        #expect(client.sent.last?.parameters == ["reason": "onboarding", "purchased": "true"])
    }

    @Test("a suppressed paywall sends nothing")
    func suppressedPaywallIsSilent() {
        let (analytics, client, _) = makeRecordingAnalytics()
        let paywall = PaywallController(premiumState: makeState(isPremium: true), availability: .enabled, analytics: analytics)
        paywall.present(reason: .general)
        paywall.dismiss()
        #expect(client.sent.isEmpty)
    }

    // MARK: Purchase

    private func makeViewModel(
        _ service: AnalyticsFakeStoreKitService,
        state: PremiumState
    ) async -> (PremiumViewModel, RecordingAnalyticsClient) {
        let (analytics, client, _) = makeRecordingAnalytics()
        let vm = PremiumViewModel(storeKit: service, premiumState: state, analytics: analytics)
        await vm.loadInitialData()
        return (vm, client)
    }

    @Test("a successful purchase sends started then completed")
    func purchaseCompleted() async {
        let service = AnalyticsFakeStoreKitService()
        let state = makeState()
        service.purchaseStub = { [weak state] in state?.isPremiumUser = true }
        let (vm, client) = await makeViewModel(service, state: state)
        vm.selectedPlan = .monthly
        await vm.purchaseSelectedPlan()
        #expect(client.names == ["purchase_started", "purchase_completed"])
        #expect(client.sent.last?.parameters == ["plan": "monthly", "trial": "false"])
    }

    @Test("cancel, pending and failure each send their own event")
    func purchaseOutcomes() async {
        let cases: [(Error, String)] = [
            (StoreKitError.purchaseCancelled, "purchase_cancelled"),
            (StoreKitError.purchasePending, "purchase_pending"),
            (StoreKitError.purchaseFailed, "purchase_failed"),
        ]
        for (error, name) in cases {
            let service = AnalyticsFakeStoreKitService()
            service.purchaseStub = { throw error }
            let (vm, client) = await makeViewModel(service, state: makeState())
            await vm.purchaseSelectedPlan()
            #expect(client.names == ["purchase_started", name])
            #expect(client.sent.last?.parameters == ["plan": "annual"])
        }
    }

    @Test("restore sends restore_tapped then restore_result")
    func restore() async {
        let service = AnalyticsFakeStoreKitService()
        let state = makeState()
        service.restoreStub = { [weak state] in state?.isPremiumUser = true }
        let (vm, client) = await makeViewModel(service, state: state)
        await vm.restorePurchases()
        #expect(client.names == ["restore_tapped", "restore_result"])
        #expect(client.sent.last?.parameters == ["restored": "true"])

        let empty = AnalyticsFakeStoreKitService()
        let (vm2, client2) = await makeViewModel(empty, state: makeState())
        await vm2.restorePurchases()
        #expect(client2.sent.last?.parameters == ["restored": "false"])
    }
}
