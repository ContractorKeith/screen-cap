import Foundation
@testable import ScreenCap
import Testing

@MainActor
struct ReadinessWaitTests {
    private let signal = Notification.Name("ReadinessWaitTests.signal")

    @MainActor private final class Flag {
        var isSet = false
    }

    @Test func returnsAtOnceWhenAlreadyReady() async {
        let center = NotificationCenter()
        let ready = await ReadinessWait(center: center).wait(until: { true }, on: signal, timeout: .seconds(30))
        #expect(ready)
    }

    @Test func resumesWhenTheSignalArrivesAndTheConditionHolds() async {
        let center = NotificationCenter()
        let flag = Flag()
        let name = signal
        Task { @MainActor in
            center.post(name: name, object: nil)
            flag.isSet = true
            center.post(name: name, object: nil)
        }
        let ready = await ReadinessWait(center: center).wait(until: { flag.isSet }, on: name, timeout: .seconds(30))
        #expect(ready)
    }

    @Test func givesUpAfterTheTimeoutWhenNothingSignals() async {
        let center = NotificationCenter()
        let ready = await ReadinessWait(center: center).wait(
            until: { false }, on: signal, timeout: .milliseconds(20)
        )
        #expect(!ready)
    }
}
