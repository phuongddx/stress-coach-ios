import Foundation

/// Event tracking v2 signals (docs/analytics/event-tracking-v2.md). One method
/// per signal. Each only forwards to `track`, so the generic-events flag and
/// the once-per-install rule there apply to all of them.
extension Analytics {
    func appOpened() { track(.appOpened) }

    func chatOpened(source: AnalyticsChatSource, chat: AnalyticsChat) {
        track(.chatOpened(source: source, chat: chat))
    }

    func chatInputSent(chat: AnalyticsChat) { track(.chatInputSent(chat: chat)) }

    func miniWalkStarted() { track(.miniWalkStarted) }

    func miniWalkCompleted() { track(.miniWalkCompleted) }

    func accountDeleteRequested() { track(.accountDeleteRequested) }

    func tabViewed(_ tab: AnalyticsTab) { track(.tabViewed(name: tab)) }

    func breathingStarted() { track(.breathingStarted) }

    func moodCheckinSubmitted() { track(.moodCheckinSubmitted) }

    func measurementOpened() { track(.measurementOpened) }

    func paywallPlanSelected(plan: AnalyticsPlan) { track(.paywallPlanSelected(plan: plan)) }

    func deleteDataRequested() { track(.deleteDataRequested) }

    func screenViewed(_ screen: AnalyticsScreen) { track(.screenViewed(screen)) }

    func buttonTapped(_ button: AnalyticsButton) { track(.buttonTapped(button)) }
}
