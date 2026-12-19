import Foundation
import Testing
@testable import StressMonitor

// Spec docs/analytics/event-tracking-v2.md, section 10, item 5.

@MainActor
@Suite("Event tracking v2 call sites: chats")
struct ChatInputSentCallSiteTests {

    @Test("ChatViewModel.send sends chat_input_sent and never the text")
    func rippleChatSend() {
        let (analytics, client, _) = makeRecordingAnalytics()
        let viewModel = ChatViewModel(
            stressResult: nil,
            baseline: nil,
            llmService: FakeLLMService(tokens: ["ok"]),
            analytics: analytics
        )
        viewModel.send("I felt tense before the meeting")
        viewModel.cancelResponse()
        #expect(client.names == ["chat_input_sent"])
        #expect(client.sent.first?.parameters == ["chat": "ripple"])
    }

    @Test("AgentChatViewModel.send sends chat_input_sent and never the text")
    func coachChatSend() async {
        let (analytics, client, _) = makeRecordingAnalytics()
        let viewModel = AgentChatViewModel(analytics: analytics)
        await viewModel.send("I slept badly", stream: { _, _, _ in nil })
        #expect(client.names == ["chat_input_sent"])
        #expect(client.sent.first?.parameters == ["chat": "coach"])
    }
}

@MainActor
@Suite("Event tracking v2 call sites: mini walk")
struct MiniWalkSignalCallSiteTests {

    @Test("a fresh start sends mini_walk_started and a resume does not")
    func freshStartAndResume() {
        let (analytics, client, _) = makeRecordingAnalytics()
        let viewModel = MiniWalkViewModel(analytics: analytics)
        viewModel.start()
        viewModel.pause()
        viewModel.start()
        viewModel.cleanup()
        #expect(client.names == ["mini_walk_started"])
    }

    @Test("the timer reaching zero sends mini_walk_completed")
    func timerReachingZero() {
        let (analytics, client, _) = makeRecordingAnalytics()
        let viewModel = MiniWalkViewModel(analytics: analytics)
        viewModel.start()
        viewModel.remainingSeconds = 1
        viewModel.tick()
        viewModel.cleanup()
        #expect(client.names == ["mini_walk_started", "mini_walk_completed"])
        #expect(client.sent.last?.parameters == [:])
    }
}

@MainActor
@Suite("Event tracking v2 call sites: mood check-in")
struct MoodCheckinCallSiteTests {

    @Test("StressViewModel.setMood sends mood_checkin_submitted with no parameters")
    func setMood() {
        let (analytics, client, _) = makeRecordingAnalytics()
        let viewModel = StressViewModel(
            healthKit: MockHealthKitService(),
            algorithm: MockStressAlgorithmService(),
            repository: MockStressRepository()
        )
        viewModel.analytics = analytics
        viewModel.setMood(.tense)
        #expect(client.names == ["mood_checkin_submitted"])
        #expect(client.sent.first?.parameters == [:])
    }
}
