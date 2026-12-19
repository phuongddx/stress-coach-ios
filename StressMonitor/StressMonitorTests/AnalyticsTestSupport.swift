import Foundation
@testable import StressMonitor

/// Records every signal instead of sending it.
final class RecordingAnalyticsClient: AnalyticsClient {
    let isLive: Bool
    private(set) var sent: [(name: String, parameters: [String: String])] = []

    init(isLive: Bool = true) { self.isLive = isLive }

    func send(name: String, parameters: [String: String]) {
        sent.append((name, parameters))
    }

    var names: [String] { sent.map(\.name) }
}

@MainActor
func makeRecordingAnalytics(
    isLive: Bool = true,
    genericEventsEnabled: Bool = true
) -> (Analytics, RecordingAnalyticsClient, UserDefaults) {
    let client = RecordingAnalyticsClient(isLive: isLive)
    let defaults = UserDefaults(suiteName: "AnalyticsTests_\(UUID().uuidString)")!
    let analytics = Analytics(client: client, defaults: defaults, genericEventsEnabled: genericEventsEnabled)
    return (analytics, client, defaults)
}
