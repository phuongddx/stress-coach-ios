import Foundation
import TelemetryDeck

/// Destination for analytics signals. `isLive` is false for the no-op client,
/// so once-per-install milestones are not marked as sent while nothing is
/// actually sending (an App ID added later still gets the first occurrence).
protocol AnalyticsClient: AnyObject {
    var isLive: Bool { get }
    func send(name: String, parameters: [String: String])
}

final class NoopAnalyticsClient: AnalyticsClient {
    var isLive: Bool { false }
    func send(name: String, parameters: [String: String]) {}
}

final class TelemetryDeckAnalyticsClient: AnalyticsClient {
    /// Fixed salt for TelemetryDeck's hashed user identifier. Never change it:
    /// a new salt turns every existing install into a new user and breaks
    /// retention history (DECISIONS.md, 2026-12-07).
    static let salt = "bb00c9436ee5bd9eadc86f2fe29f4cb01cc813d3b384e08c4499a9adae4ea720"

    init(appID: String) {
        let config = TelemetryDeck.Config(appID: appID, salt: Self.salt)
        config.testMode = Self.isTestMode
        TelemetryDeck.initialize(config: config)
    }

    /// Debug builds always send in TelemetryDeck test mode, so development
    /// signals never mix with live data. Set here in the app target rather than
    /// relying on the SDK's own `#if DEBUG`, which depends on how the package
    /// was compiled.
    static var isTestMode: Bool {
        #if DEBUG
        return true
        #else
        return false
        #endif
    }

    var isLive: Bool { true }

    func send(name: String, parameters: [String: String]) {
        TelemetryDeck.signal(name, parameters: parameters)
    }
}

enum AnalyticsConfiguration {
    static let appIDInfoKey = "TelemetryDeckAppID"

    /// Switch for the two generic signals, `screen_viewed` and
    /// `button_tapped`. Turn it off in a release when the TelemetryDeck month
    /// goes over 40,000 signals (docs/analytics/event-tracking-v2.md, section 9).
    nonisolated static let genericEventsEnabled = true

    /// App ID from the `TELEMETRYDECK_APP_ID` build setting (Analytics.xcconfig
    /// → Info.plist). Empty, missing or an unexpanded `$(...)` means off.
    static func appID(from info: [String: Any]?) -> String? {
        guard let raw = info?[appIDInfoKey] as? String else { return nil }
        let value = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty, !value.hasPrefix("$(") else { return nil }
        return value
    }

    static var isRunningTests: Bool {
        ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
    }

    static func makeClient(
        info: [String: Any]? = Bundle.main.infoDictionary,
        isRunningTests: Bool = AnalyticsConfiguration.isRunningTests
    ) -> AnalyticsClient {
        guard !isRunningTests, let appID = appID(from: info) else {
            return NoopAnalyticsClient()
        }
        return TelemetryDeckAnalyticsClient(appID: appID)
    }
}

/// App-wide entry point: `Analytics.shared.track(.calmSessionCompleted)`.
@MainActor
final class Analytics {
    static let shared = Analytics(client: AnalyticsConfiguration.makeClient())

    private let client: AnalyticsClient
    private let defaults: UserDefaults
    private let genericEventsEnabled: Bool
    private static let sentKeyPrefix = "analytics.sent."

    init(
        client: AnalyticsClient,
        defaults: UserDefaults = .standard,
        genericEventsEnabled: Bool = AnalyticsConfiguration.genericEventsEnabled
    ) {
        self.client = client
        self.defaults = defaults
        self.genericEventsEnabled = genericEventsEnabled
    }

    /// Sends `event`. Milestones (`isOncePerInstall`) go out at most once per
    /// install; the sent flag is written only when a live client sent it.
    func track(_ event: AnalyticsEvent) {
        if !genericEventsEnabled, event.isGeneric { return }
        if event.isOncePerInstall {
            let key = Self.sentKeyPrefix + event.name
            guard !defaults.bool(forKey: key) else { return }
            client.send(name: event.name, parameters: event.parameters)
            if client.isLive {
                defaults.set(true, forKey: key)
            }
        } else {
            client.send(name: event.name, parameters: event.parameters)
        }
    }
}
