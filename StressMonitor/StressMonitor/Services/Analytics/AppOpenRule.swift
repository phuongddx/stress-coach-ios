import Foundation

/// Decides when the app counts as opened (docs/analytics/event-tracking-v2.md,
/// section 5): the first time it becomes active after a launch, then again each
/// time it becomes active after `backgroundInterval` or longer in the background.
/// This is the session rule of TelemetryDeck SDK 3, so the numbers stay the same
/// when a later SDK upgrade replaces `app_opened`.
struct AppOpenRule {
    enum Phase {
        case active
        case inactive
        case background
    }

    static let backgroundInterval: TimeInterval = 5 * 60

    private let now: () -> Date
    private var hasOpened = false
    private var backgroundedAt: Date?

    init(now: @escaping () -> Date = Date.init) {
        self.now = now
    }

    /// True when this phase change is a new open.
    ///
    /// Only `.background` starts the clock. `.inactive` (Control Center, the app
    /// switcher, a system alert) neither starts it nor ends it.
    mutating func register(_ phase: Phase) -> Bool {
        switch phase {
        case .active:
            let inBackground = backgroundedAt.map { now().timeIntervalSince($0) }
            backgroundedAt = nil
            guard !hasOpened || (inBackground ?? 0) >= Self.backgroundInterval else { return false }
            hasOpened = true
            return true
        case .inactive:
            return false
        case .background:
            if backgroundedAt == nil { backgroundedAt = now() }
            return false
        }
    }
}
