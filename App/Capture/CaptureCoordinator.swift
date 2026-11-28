import AppKit
import ScreenCapKit

@MainActor
final class CaptureCoordinator {
    var sink: CaptureSink
    let output: CaptureOutput
    let settings: AppSettings
    let service: CaptureService
    let source: any CaptureSource
    let previousArea: PreviousArea
    let selfTimer = SelfTimer()
    var desktopIcons: DesktopIconsController?
    var scrollingHandler: (@MainActor (CGRect, FilenameTemplate.Context, AfterCaptureAction?) async -> Void)?
    var scrollingRegion: CGRect?
    var textHandler: (@MainActor (CGImage, Bool?) async throws -> String?)?
    var showsQuickAccess: @MainActor () -> Bool = { QuickAccessPreferences.showAfterCapture }
    var alerts = CaptureAlerts()
    private var pending: [Pending] = []
    static let queueLimit = 5
    let frontApps = FrontAppTracker()
    private(set) var lastOutcome: CaptureOutcome?
    private var runningOutcome = CaptureOutcome.cancelled
    let history: HistoryStore?
    var historyOpenError: Error?
    private(set) var hasWarnedAboutHistory = false
    private let hasPermission: () -> Bool
    private let showOnboarding: () -> Void
    private var current: Task<Void, Never>?

    init(
        settings: AppSettings,
        service: CaptureService = CaptureService(),
        source: (any CaptureSource)? = nil,
        history: HistoryStore?,
        hasPermission: @escaping () -> Bool = { ScreenRecordingPermission.isGranted },
        showOnboarding: @escaping () -> Void
    ) {
        self.settings = settings
        self.service = service
        self.source = source ?? service
        self.history = history
        self.hasPermission = hasPermission
        self.showOnboarding = showOnboarding
        self.previousArea = PreviousArea(store: SettingsPreviousAreaStore(settings: settings))
        self.output = CaptureOutput(settings: settings)
        self.sink = SavingCaptureSink(output: output)
    }

    var isCapturing: Bool { current != nil }
    var isIdle: Bool { current == nil && pending.isEmpty }
    var queuedCount: Int { pending.count }

    func settled() async {
        while let running = current { await running.value }
    }

    @discardableResult
    func capture(_ kind: CaptureMode, action: AfterCaptureAction? = nil,
                 queueIfBusy: Bool = false) -> Task<Void, Never>? {
        let app = frontApps.app
        return start(kind.rawValue, queueIfBusy: queueIfBusy) { coordinator in
            try await coordinator.run(kind, action: action, app: app)
        }
    }

    @discardableResult
    func capture(_ kind: CaptureMode, rect: CGRect, action: AfterCaptureAction? = nil,
                 queueIfBusy: Bool = false) -> Task<Void, Never>? {
        let app = frontApps.app
        return start("\(kind.rawValue) at \(rect)", queueIfBusy: queueIfBusy) { coordinator in
            try await coordinator.run(kind, rect: rect, action: action, app: app)
        }
    }

    @discardableResult
    func captureText(rect: CGRect, lineBreaks: Bool?, queueIfBusy: Bool = false) -> Task<Void, Never>? {
        let app = frontApps.app
        return start("text at \(rect)", queueIfBusy: queueIfBusy) { coordinator in
            try await coordinator.runText(rect, lineBreaks: lineBreaks, app: app)
        }
    }

    @discardableResult
    func whenIdle(_ label: String, _ action: @escaping @MainActor () -> Void) -> Bool {
        guard current != nil else {
            action()
            return true
        }
        guard pending.count < Self.queueLimit else {
            appLog.notice("Capture \(label, privacy: .public) ignored: the capture queue is full")
            alerts.busy()
            return false
        }
        pending.append(Pending(label: label, work: .trigger(action)))
        appLog.notice("Capture \(label, privacy: .public) queued behind the running capture")
        return true
    }

    @discardableResult
    func captureWindow(ofApp app: String, action: AfterCaptureAction? = nil) -> Task<Void, Never>? {
        let front = frontApps.app
        return start("window of \(app)") { coordinator in
            try await coordinator.runWindow(ofApp: app, action: action, front: front)
        }
    }

    private struct Pending {
        let label: String
        let work: PendingWork
    }

    private enum PendingWork {
        case capture(@MainActor (CaptureCoordinator) async throws -> Void)
        case trigger(@MainActor () -> Void)
    }

    private func start(_ label: String, queueIfBusy: Bool = false,
                       _ body: @escaping @MainActor (CaptureCoordinator) async throws -> Void)
        -> Task<Void, Never>? {
        guard hasPermission() else {
            appLog.notice("Screen Recording not granted; showing onboarding")
            lastOutcome = .notStarted("Screen Recording permission not granted")
            showOnboarding()
            return nil
        }
        guard current == nil else {
            if queueIfBusy, pending.count < Self.queueLimit {
                pending.append(Pending(label: label, work: .capture(body)))
                appLog.notice("Capture \(label, privacy: .public) queued behind the running capture")
                return nil
            }
            appLog.notice("Capture \(label, privacy: .public) ignored: another capture is in progress")
            alerts.busy()
            return nil
        }
        runningOutcome = .cancelled
        let task = Task { [weak self] in
            guard let self else { return }
            let coverIcons = settings.hideDesktopIcons && desktopIcons?.beginTemporaryHide() == true
            do {
                if coverIcons { await desktopIcons?.waitUntilCoversVisible() }
                try await body(self)
            } catch {
                let detail = String(describing: error)
                appLog.error("Capture \(label, privacy: .public) failed: \(detail, privacy: .public)")
                record(.failed(error.localizedDescription))
                CaptureFailureHUD.showCaptureFailed(error)
            }
            if coverIcons { desktopIcons?.endTemporaryHide() }
            lastOutcome = runningOutcome
            self.current = nil
            startNextPending()
        }
        current = task
        return task
    }

    private func startNextPending() {
        while current == nil, !pending.isEmpty {
            let next = pending.removeFirst()
            switch next.work {
            case let .capture(body): _ = start(next.label, body)
            case let .trigger(action): action()
            }
        }
    }

    func record(_ outcome: CaptureOutcome) {
        runningOutcome = runningOutcome.merged(with: outcome)
    }

    @discardableResult
    func startSelfTimer(seconds: Int, action: AfterCaptureAction? = nil) -> Task<Void, Never>? {
        settings.selfTimerSeconds = seconds
        return capture(.selfTimer, action: action)
    }

    func deliver(_ image: CapturedImage, kind: CaptureMode, context: FilenameTemplate.Context,
                 action: AfterCaptureAction?) async {
        var context = context
        context.kind = kind.filenameKind
        var result = CaptureResult(image: image, kind: kind, context: context)
        await addToHistory(&result)
        var action = action ?? settings.afterCaptureAction(for: kind.shortcut)
        if action == .overlay, !showsQuickAccess() { action = .save }
        let size = "\(image.cgImage.width)x\(image.cgImage.height)"
        let summary = "\(kind.rawValue) \(size) px, \(action.rawValue)"
        appLog.notice("Captured \(summary, privacy: .public)")
        do {
            switch action {
            case .save:
                let url = try await output.save(result)
                appLog.notice("Saved \(url.path, privacy: .public)")
            case .copy:
                try await output.copy(result)
                appLog.notice("Copied to the pasteboard")
            case .overlay, .annotate, .pin:
                await sink.deliver(result, action: action)
            }
            self.record(.delivered)
        } catch {
            let reason = error.localizedDescription
            appLog.error("After-capture \(action.rawValue, privacy: .public) failed: \(reason, privacy: .public)")
            self.record(.failed(reason))
            alerts.outputFailed(action, error, result, output)
        }
    }

    private func addToHistory(_ result: inout CaptureResult) async {
        guard let history else {
            if let historyOpenError { historyWriteFailed(historyOpenError, &result) }
            return
        }
        let metadata = CaptureMetadata(scale: Double(result.image.scale), appName: result.context.app,
                                       windowTitle: result.context.window)
        do {
            let record = try await history.add(image: result.image.cgImage,
                                               kind: result.kind.historyKind,
                                               metadata: metadata)
            result.historyRecordID = record.id
            result.historyFileURL = record.fileURL
        } catch {
            historyWriteFailed(error, &result)
        }
    }

    private func historyWriteFailed(_ error: Error, _ result: inout CaptureResult) {
        result.historyWriteFailed = true
        let reason = error.localizedDescription
        appLog.error("History write failed: \(reason, privacy: .public)")
        guard !hasWarnedAboutHistory else { return }
        hasWarnedAboutHistory = true
        alerts.historyFailed(Self.historyWarning(reason))
    }

    static func historyWarning(_ reason: String) -> String {
        "History isn't being saved: \(reason)\nCaptures close for good unless you save them."
    }

    func frontContext(windows: [ShareableWindow], app: FrontApp?) -> FilenameTemplate.Context {
        let title = windows.first { $0.processID == app?.processID && $0.layer == 0 }?.title
        return FilenameTemplate.Context(app: app?.name, window: title)
    }
}

@MainActor
struct CaptureAlerts {
    var busy: @MainActor () -> Void = { CaptureFailureHUD.showBusy() }
    var outputFailed: @MainActor (AfterCaptureAction, Error, CaptureResult, CaptureOutput) -> Void = {
        CaptureFailureHUD.showOutputFailed($0, error: $1, result: $2, output: $3)
    }
    var historyFailed: @MainActor (String) -> Void = { HUDPanel.show($0, duration: .seconds(6)) }
}

@MainActor
final class SettingsPreviousAreaStore: PreviousAreaStore {
    private let settings: AppSettings

    init(settings: AppSettings) {
        self.settings = settings
    }

    var lastRect: CGRect? {
        get { settings.lastCaptureRect }
        set { settings.lastCaptureRect = newValue }
    }
}
