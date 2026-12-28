import Foundation
import Testing
@testable import StressMonitor

/// NEX-116: the one App Store rating request. The summary screen calls
/// `summaryDidAppear()` when it comes on screen and asks StoreKit for the
/// review when that returns true.
///
/// Every test gets its own `UserDefaults` suite, the store the app really
/// keeps, so the app's own keys are never touched. A new controller over the
/// same suite stands in for a relaunch.
@MainActor
@Suite("Review prompt")
struct ReviewPromptControllerTests {

    /// Written as plain strings on purpose: they are what an earlier version
    /// of the app leaves on disk, so the tests must not read them from the
    /// controller.
    private static let countKey = "reviewPrompt.completedSessions"
    private static let requestedKey = "reviewPrompt.didRequestReview"

    /// One install: its own defaults suite, removed when the test ends.
    @MainActor
    private final class Install {
        let suiteName = "ReviewPromptTests.\(UUID().uuidString)"
        let defaults: UserDefaults

        init() throws {
            defaults = try #require(UserDefaults(suiteName: suiteName))
        }

        /// Opens the app over this install's saved state.
        func launch(requestDelay: Duration = .zero) -> ReviewPromptController {
            ReviewPromptController(defaults: defaults, requestDelay: requestDelay)
        }

        deinit {
            defaults.removePersistentDomain(forName: suiteName)
        }
    }

    private func completeThreeSessions(_ controller: ReviewPromptController) {
        for _ in 0..<3 {
            controller.recordCompletedSession()
        }
    }

    @Test("the second completed session's summary does not ask")
    func secondSessionSummary_DoesNotAsk() async throws {
        let controller = try Install().launch()

        controller.recordCompletedSession()
        controller.recordCompletedSession()

        #expect(await controller.summaryDidAppear() == false)
    }

    @Test("the third completed session's summary asks for a review")
    func thirdSessionSummary_Asks() async throws {
        let controller = try Install().launch()

        completeThreeSessions(controller)

        #expect(await controller.summaryDidAppear() == true)
    }

    @Test("no summary after the request asks again")
    func laterSummaries_DoNotAskAgain() async throws {
        let controller = try Install().launch()
        completeThreeSessions(controller)
        #expect(await controller.summaryDidAppear() == true)

        // The same summary once more, then a fourth session.
        #expect(await controller.summaryDidAppear() == false)
        controller.recordCompletedSession()
        #expect(await controller.summaryDidAppear() == false)
    }

    @Test("the count of completed sessions is kept across launches")
    func completedSessions_SurviveRelaunch() async throws {
        let install = try Install()
        let first = install.launch()
        first.recordCompletedSession()
        first.recordCompletedSession()

        let second = install.launch()
        #expect(second.completedSessions == 2)

        second.recordCompletedSession()
        #expect(await second.summaryDidAppear() == true)
    }

    @Test("a request made in an earlier launch is not made again")
    func requested_SurvivesRelaunch() async throws {
        let install = try Install()
        let first = install.launch()
        completeThreeSessions(first)
        #expect(await first.summaryDidAppear() == true)

        let second = install.launch()
        second.recordCompletedSession()

        #expect(await second.summaryDidAppear() == false)
    }

    @Test("a summary that comes back at launch never asks")
    func summaryRestoredAtLaunch_DoesNotAsk() async throws {
        // The third session finished, but the app closed before its summary
        // was seen; at launch the navigation path brings the summary back.
        let install = try Install()
        completeThreeSessions(install.launch())
        let restored = install.launch()

        #expect(await restored.summaryDidAppear() == false)
        #expect(install.defaults.bool(forKey: Self.requestedKey) == false)
    }

    @Test("after a relaunch the next completed session's summary asks")
    func afterRelaunch_NextCompletedSession_Asks() async throws {
        let install = try Install()
        completeThreeSessions(install.launch())

        let second = install.launch()
        second.recordCompletedSession()

        #expect(await second.summaryDidAppear() == true)
    }

    @Test("leaving the summary before the request cancels it without spending it")
    func summaryLeavingBeforeRequest_CancelsWithoutSpending() async throws {
        let install = try Install()
        let controller = install.launch(requestDelay: .seconds(60))
        completeThreeSessions(controller)

        // The screen goes away while the request is still waiting.
        let pending = Task { await controller.summaryDidAppear() }
        pending.cancel()
        #expect(await pending.value == false)
        #expect(install.defaults.bool(forKey: Self.requestedKey) == false)

        // A later summary can still make the one request.
        controller.requestDelay = .zero
        #expect(await controller.summaryDidAppear() == true)
    }

    @Test("the same summary on screen twice asks once")
    func sameSummaryTwice_AsksOnce() async throws {
        let controller = try Install().launch(requestDelay: .milliseconds(30))
        completeThreeSessions(controller)

        async let first = controller.summaryDidAppear()
        async let second = controller.summaryDidAppear()

        #expect(await [first, second].filter { $0 }.count == 1)
    }

    @Test("only a count and one flag are stored")
    func stores_ACountAndOneFlag() async throws {
        let install = try Install()
        let controller = install.launch()
        completeThreeSessions(controller)
        #expect(await controller.summaryDidAppear() == true)

        // The suite's own saved keys, not the system-wide ones a suite also reads.
        let stored = install.defaults.persistentDomain(forName: install.suiteName) ?? [:]
        #expect(Set(stored.keys) == [Self.countKey, Self.requestedKey])
        #expect(stored[Self.countKey] as? Int == 3)
        #expect(stored[Self.requestedKey] as? Bool == true)
    }

    @Test(arguments: [-5 as any Sendable, "many" as any Sendable])
    func storedCountThatIsNotAWholeCount_ReadsAsZero(stored: any Sendable) throws {
        let install = try Install()
        install.defaults.set(stored, forKey: Self.countKey)

        #expect(install.launch().completedSessions == 0)
    }
}
