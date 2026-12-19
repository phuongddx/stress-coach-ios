import Foundation
import Testing
@testable import StressMonitor

/// `app_opened` rule (docs/analytics/event-tracking-v2.md, section 5).
@Suite("App-open rule")
struct AppOpenRuleTests {

    private final class Clock {
        var now = Date(timeIntervalSince1970: 0)

        func advance(_ minutes: Int, _ seconds: Int = 0) {
            now.addTimeInterval(TimeInterval(minutes * 60 + seconds))
        }
    }

    private func makeRule() -> (AppOpenRule, Clock) {
        let clock = Clock()
        return (AppOpenRule(now: { clock.now }), clock)
    }

    @Test("the first active phase is a new open")
    func firstActiveSends() {
        var (rule, _) = makeRule()
        let opened = rule.register(.active)
        #expect(opened)
    }

    @Test("active after less than 5 minutes in the background is not a new open")
    func shortBackgroundDoesNotSend() {
        var (rule, clock) = makeRule()
        _ = rule.register(.active)
        _ = rule.register(.background)
        clock.advance(4, 59)
        let opened = rule.register(.active)
        #expect(!opened)
    }

    @Test("active after 5 minutes or more in the background is a new open")
    func longBackgroundSends() {
        var (rule, clock) = makeRule()
        _ = rule.register(.active)
        _ = rule.register(.background)
        clock.advance(5)
        let afterFiveMinutes = rule.register(.active)
        #expect(afterFiveMinutes)

        _ = rule.register(.background)
        clock.advance(40)
        let afterFortyMinutes = rule.register(.active)
        #expect(afterFortyMinutes)
    }

    @Test("inactive alone never sends and does not start the clock")
    func inactiveNeverSendsOrStartsTheClock() {
        var (rule, clock) = makeRule()
        clock.advance(3)
        let firstInactive = rule.register(.inactive)
        let secondInactive = rule.register(.inactive)
        #expect(!firstInactive)
        #expect(!secondInactive)

        _ = rule.register(.active)
        _ = rule.register(.inactive)
        clock.advance(30)
        let openedAfterInactive = rule.register(.active)
        #expect(!openedAfterInactive)
    }

    @Test("the first active phase is sent once when reported twice")
    func firstActiveSentOnce() {
        var (rule, clock) = makeRule()
        let first = rule.register(.active)
        clock.advance(1)
        let second = rule.register(.active)
        #expect(first)
        #expect(!second)
    }

    @Test("the background clock restarts on each stay in the background")
    func backgroundClockRestarts() {
        var (rule, clock) = makeRule()
        _ = rule.register(.active)
        _ = rule.register(.background)
        clock.advance(4)
        _ = rule.register(.active)
        clock.advance(1)
        _ = rule.register(.background)
        clock.advance(4)
        let opened = rule.register(.active)
        #expect(!opened)
    }

    @Test("a background phase reported twice keeps the first time as the start")
    func repeatedBackgroundKeepsFirstStart() {
        var (rule, clock) = makeRule()
        _ = rule.register(.active)
        _ = rule.register(.background)
        clock.advance(4)
        _ = rule.register(.background)
        clock.advance(1, 30)
        let opened = rule.register(.active)
        #expect(opened)
    }
}
