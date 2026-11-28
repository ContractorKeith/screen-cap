import AppKit
@testable import ScreenCap
import Testing

@Suite("Unsaved-changes Save completes")
@MainActor
struct UnsavedSaveFlowTests {
    @MainActor
    final class FakeSaver {
        var pending: [@MainActor (Bool) -> Void] = []
        var saves = 0
        var succeeds = true

        func save(_ done: @escaping @MainActor (Bool) -> Void) {
            saves += 1
            pending.append(done)
        }

        func finish() {
            let finishing = pending
            pending.removeAll()
            finishing.forEach { $0(succeeds) }
        }
    }

    @MainActor
    final class FakeWindow: UnsavedQuitReviewable {
        var hasUnsavedChanges = true
        var answer: UnsavedOutcome
        let saver: FakeSaver
        var asked = 0

        init(answer: UnsavedOutcome, saver: FakeSaver) {
            self.answer = answer
            self.saver = saver
        }

        func reviewBeforeQuit(_ done: @escaping @MainActor (UnsavedOutcome) -> Void) {
            asked += 1
            UnsavedChangesFlow.resolve(answer, save: saver.save) { outcome in
                if outcome == .saved { self.hasUnsavedChanges = false }
                done(outcome)
            }
        }
    }

    @Test func saveRunsTheCompletionOnceTheWriteFinishes() {
        let saver = FakeSaver()
        var outcomes: [UnsavedOutcome] = []
        UnsavedChangesFlow.resolve(.saved, save: saver.save) { outcomes.append($0) }
        #expect(saver.saves == 1)
        #expect(outcomes.isEmpty)
        saver.finish()
        #expect(outcomes == [.saved])

        saver.succeeds = false
        UnsavedChangesFlow.resolve(.saved, save: saver.save) { outcomes.append($0) }
        saver.finish()
        #expect(outcomes == [.saved, .cancelled])

        UnsavedChangesFlow.resolve(.discarded, save: saver.save) { outcomes.append($0) }
        #expect(saver.saves == 2)
        #expect(outcomes == [.saved, .cancelled, .discarded])
    }

    @Test func quitAfterSavingEveryWindowRepliesTerminateOnce() {
        let saver = FakeSaver()
        let windows = [FakeWindow(answer: .saved, saver: saver), FakeWindow(answer: .discarded, saver: saver),
                       FakeWindow(answer: .saved, saver: saver)]
        let reviewer = QuitReviewer { windows }
        var replies: [Bool] = []

        #expect(reviewer.start { replies.append($0) } == .terminateLater)
        #expect(replies.isEmpty)
        saver.finish()
        #expect(windows.map(\.asked) == [1, 1, 1])
        saver.finish()
        #expect(replies == [true])
        #expect(saver.saves == 2)
        #expect(!reviewer.isReviewing)
    }

    @Test func cancelRepliesFalseAndALaterQuitStillWorks() {
        let saver = FakeSaver()
        let window = FakeWindow(answer: .cancelled, saver: saver)
        let reviewer = QuitReviewer { [window] }
        var replies: [Bool] = []

        #expect(reviewer.start { replies.append($0) } == .terminateLater)
        #expect(replies == [false])
        #expect(!reviewer.isReviewing)

        window.answer = .saved
        saver.succeeds = false
        #expect(reviewer.start { replies.append($0) } == .terminateLater)
        saver.finish()
        #expect(replies == [false, false])

        saver.succeeds = true
        #expect(reviewer.start { replies.append($0) } == .terminateLater)
        saver.finish()
        #expect(replies == [false, false, true])
        #expect(reviewer.start { replies.append($0) } == .terminateNow)
        #expect(replies == [false, false, true])
    }

    @Test func secondQuitDuringAReviewIsRefusedWithoutAnotherReply() {
        let saver = FakeSaver()
        let window = FakeWindow(answer: .saved, saver: saver)
        let reviewer = QuitReviewer { [window] }
        var replies: [Bool] = []
        #expect(reviewer.start { replies.append($0) } == .terminateLater)
        #expect(reviewer.start { replies.append($0) } == .terminateCancel)
        saver.finish()
        #expect(replies == [true])
    }
}
