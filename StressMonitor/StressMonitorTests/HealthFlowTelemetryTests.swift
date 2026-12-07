import Foundation
import Testing
@testable import StressMonitor

/// Call-site tests for signals fired from Health-backed flows. The signals
/// themselves carry no Health values (see HealthDataLeakGuardTests).
@MainActor
@Suite("Analytics call sites: onboarding and calm session")
struct HealthFlowTelemetryTests {

    private struct PromptError: Error {}

    private final class FakeHealthKitService: HealthKitServiceProtocol {
        var failAuthorization = false
        func requestAuthorization() async throws {
            if failAuthorization { throw PromptError() }
        }
        func fetchLatestHRV() async throws -> HRVMeasurement? { nil }
        func fetchHeartRate(samples: Int) async throws -> [HeartRateSample] { [] }
        func fetchHRVHistory(since date: Date) async throws -> [HRVMeasurement] { [] }
        func observeHeartRateUpdates() -> AsyncStream<HeartRateSample?> {
            AsyncStream { $0.finish() }
        }
    }

    @Test("the Health prompt reports ok=true when it returns, ok=false when it throws")
    func healthPromptCompleted() async {
        let (analytics, client, _) = makeRecordingAnalytics(isLive: false)
        let service = FakeHealthKitService()
        let vm = OnboardingHealthSyncViewModel(healthKitService: service, analytics: analytics)
        await vm.requestSelectedPermissions()
        service.failAuthorization = true
        await vm.requestSelectedPermissions()
        #expect(client.names == ["healthkit_prompt_completed", "healthkit_prompt_completed"])
        #expect(client.sent.map(\.parameters) == [["ok": "true"], ["ok": "false"]])
    }

    @Test("a calm session that runs to the end sends calm_session_completed")
    func calmSessionCompleted() async {
        let (analytics, client, _) = makeRecordingAnalytics()
        let vm = BreathingSessionViewModel(healthKit: FakeHealthKitService(), analytics: analytics)
        vm.sessionDuration = BreathingSessionViewModel.cycleDuration
        vm.startSession()
        vm.skipCycle()
        await vm.finishTask?.value
        #expect(client.names == ["calm_session_completed"])
        #expect(client.sent.first?.parameters == [:])
    }

    @Test("ending a calm session early sends nothing")
    func calmSessionEndedEarly() async {
        let (analytics, client, _) = makeRecordingAnalytics()
        let vm = BreathingSessionViewModel(healthKit: FakeHealthKitService(), analytics: analytics)
        vm.startSession()
        vm.endSession()
        await vm.finishTask?.value
        #expect(client.sent.isEmpty)
    }
}
