import AppKit

enum UnsavedOutcome: Equatable {
    case saved
    case discarded
    case cancelled
}

struct UnsavedReview<ID: Hashable> {
    enum Step: Equatable {
        case ask(ID)
        case terminate
        case cancel
    }

    private var pending: [ID]

    init(dirty: [ID]) {
        pending = dirty
    }

    var firstStep: Step {
        pending.first.map(Step.ask) ?? .terminate
    }

    mutating func record(_ outcome: UnsavedOutcome) -> Step {
        guard !pending.isEmpty else { return .terminate }
        switch outcome {
        case .cancelled:
            pending.removeAll()
            return .cancel
        case .saved, .discarded:
            pending.removeFirst()
            return firstStep
        }
    }
}

@MainActor
enum UnsavedChangesFlow {
    static func resolve(_ answer: UnsavedOutcome,
                        save: (@escaping @MainActor (Bool) -> Void) -> Void,
                        done: @escaping @MainActor (UnsavedOutcome) -> Void) {
        guard answer == .saved else { done(answer); return }
        save { saved in done(saved ? .saved : .cancelled) }
    }
}

@MainActor
protocol UnsavedQuitReviewable: AnyObject {
    var hasUnsavedChanges: Bool { get }
    func reviewBeforeQuit(_ done: @escaping @MainActor (UnsavedOutcome) -> Void)
}

@MainActor
final class QuitReviewer {
    private var review: UnsavedReview<ObjectIdentifier>?
    private let windows: @MainActor () -> [any UnsavedQuitReviewable]

    init(windows: @escaping @MainActor () -> [any UnsavedQuitReviewable]) {
        self.windows = windows
    }

    var isReviewing: Bool { review != nil }

    func start(reply: @escaping @MainActor (Bool) -> Void) -> NSApplication.TerminateReply {
        guard review == nil else { return .terminateCancel }
        let fresh = UnsavedReview(dirty: windows().filter(\.hasUnsavedChanges).map(ObjectIdentifier.init))
        guard case .ask = fresh.firstStep else { return .terminateNow }
        review = fresh
        advance(fresh.firstStep, reply: reply)
        return .terminateLater
    }

    private func advance(_ step: UnsavedReview<ObjectIdentifier>.Step, reply: @escaping @MainActor (Bool) -> Void) {
        switch step {
        case let .ask(id):
            guard let window = windows().first(where: { ObjectIdentifier($0) == id }) else {
                advance(record(.discarded), reply: reply)
                return
            }
            window.reviewBeforeQuit { [weak self] outcome in
                guard let self else { return }
                self.advance(self.record(outcome), reply: reply)
            }
        case .terminate, .cancel:
            review = nil
            reply(step == .terminate)
        }
    }

    private func record(_ outcome: UnsavedOutcome) -> UnsavedReview<ObjectIdentifier>.Step {
        review?.record(outcome) ?? .cancel
    }
}

@MainActor
enum UnsavedChangesPrompt {
    static func show(for window: NSWindow, quitting: Bool, answer: @escaping @MainActor (UnsavedOutcome) -> Void) {
        let alert = NSAlert()
        alert.messageText = "Save changes to this screenshot?"
        alert.informativeText = quitting
            ? "ScreenCap is quitting. Your annotations will be lost if you don’t save them."
            : "Your annotations will be lost if you don’t save them."
        let save = alert.addButton(withTitle: "Save")
        alert.addButton(withTitle: "Cancel")
        alert.addButton(withTitle: "Don’t Save")
        let monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            guard event.window === alert.window,
                  event.modifierFlags.intersection(.deviceIndependentFlagsMask) == .command,
                  event.charactersIgnoringModifiers?.lowercased() == "s" else { return event }
            save.performClick(nil)
            return nil
        }
        alert.beginSheetModal(for: window) { response in
            MainActor.assumeIsolated {
                if let monitor { NSEvent.removeMonitor(monitor) }
                switch response {
                case .alertFirstButtonReturn: answer(.saved)
                case .alertThirdButtonReturn: answer(.discarded)
                default: answer(.cancelled)
                }
            }
        }
    }
}

extension EditorWindowController: UnsavedQuitReviewable {
    var hasUnsavedChanges: Bool {
        canvas.commitTextEditing()
        return model.isDirty
    }

    func reviewBeforeQuit(_ done: @escaping @MainActor (UnsavedOutcome) -> Void) {
        guard let window, window.attachedSheet == nil else {
            window?.makeKeyAndOrderFront(nil)
            done(.cancelled)
            return
        }
        if window.isMiniaturized { window.deminiaturize(nil) }
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
        UnsavedChangesPrompt.show(for: window, quitting: true) { [weak self] answer in
            guard let self else { done(.cancelled); return }
            UnsavedChangesFlow.resolve(answer, save: { self.performSave(completion: $0) }, done: done)
        }
    }
}
