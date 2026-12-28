import Foundation
import Observation

/// NEX-116: the one App Store rating request.
///
/// Counts completed box-breathing sessions and asks for a rating on the
/// summary of the third one, once for the life of the install. The count and
/// the "asked" flag are two values in the standard `UserDefaults`: read once
/// when the app opens, written only when they change. Nothing else is kept —
/// no HRV, no dates, no analytics event.
///
/// What never asks: a summary that comes back at launch, a session ended
/// early (it is never recorded), a summary that leaves the screen before the
/// request goes out, and every summary after the request was made. When the
/// system quiets the prompt (it allows three a year), nothing else is shown.
@MainActor
@Observable
final class ReviewPromptController {

    /// Completed sessions that lead to the request.
    static let sessionThreshold = 3

    /// How long the summary is on screen before the request goes out, so the
    /// push transition ends and the result is read first.
    nonisolated static let defaultRequestDelay = Duration.seconds(1)

    /// Completed sessions since install.
    private(set) var completedSessions: Int
    /// Set right before the request goes out, so it goes out at most once.
    private(set) var didRequestReview: Bool
    /// A session completed since the app opened. A summary brought back by
    /// state restoration at launch never asks.
    private var hasCompletedSessionThisLaunch = false

    /// Tests shorten it.
    var requestDelay: Duration

    @ObservationIgnored private let defaults: UserDefaults

    static let completedSessionsKey = "reviewPrompt.completedSessions"
    static let didRequestReviewKey = "reviewPrompt.didRequestReview"

    init(
        defaults: UserDefaults = .standard,
        requestDelay: Duration = ReviewPromptController.defaultRequestDelay
    ) {
        self.defaults = defaults
        self.requestDelay = requestDelay
        // A count that is missing, negative or not a number is no count.
        completedSessions = max(0, defaults.integer(forKey: Self.completedSessionsKey))
        didRequestReview = defaults.bool(forKey: Self.didRequestReviewKey)
    }

    /// Records one completed breathing session (`.breathingSessionComplete`).
    func recordCompletedSession() {
        completedSessions += 1
        hasCompletedSessionThisLaunch = true
        defaults.set(completedSessions, forKey: Self.completedSessionsKey)
    }

    /// The summary came on screen. True only for the one request: a session
    /// completed since the app opened, the threshold met, and no request
    /// made before.
    ///
    /// Waits `requestDelay` first. A cancelled wait (the summary left the
    /// screen) asks nothing and leaves the request for a later summary.
    func summaryDidAppear() async -> Bool {
        guard isDue else { return false }
        do {
            try await Task.sleep(for: requestDelay)
        } catch {
            return false
        }
        // A second appearance of the same summary can be waiting alongside
        // this one; whichever returns first makes the request.
        guard isDue else { return false }
        didRequestReview = true
        defaults.set(true, forKey: Self.didRequestReviewKey)
        return true
    }

    private var isDue: Bool {
        hasCompletedSessionThisLaunch
            && completedSessions >= Self.sessionThreshold
            && !didRequestReview
    }
}
