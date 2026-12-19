import Testing
@testable import StressMonitor

/// Home at launch (docs/analytics/event-tracking-v2.md, note under `screen_viewed`).
@MainActor
@Suite("screen_viewed(home) at launch")
struct HomeScreenViewedTests {

    @Test("before the saved tab is restored, no appearance of Home is a visit")
    func beforeRestore() {
        let router = AppRouter()
        #expect(!router.hasRestoredNavigation)
        #expect(!router.isHomeVisit())
    }

    @Test("after the restore, Home is a visit only while it is the selected tab")
    func afterRestore() {
        let router = AppRouter()
        router.markNavigationRestored()
        #expect(router.hasRestoredNavigation)
        #expect(router.isHomeVisit())

        router.selectedTab = .settings
        #expect(!router.isHomeVisit())

        router.selectedTab = .home
        #expect(router.isHomeVisit())
    }
}
