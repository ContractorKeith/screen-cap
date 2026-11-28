import AppKit
import ScreenCapKit

@MainActor
final class ScrollingCaptureController {
    private let coordinator: CaptureCoordinator
    private let frameSource: any ScrollingFrameSource
    private let poster: any ScrollEventPosting
    private let launch: ScrollingLaunchOptions
    private let panels = ScrollingPanelController()
    private let displays: ScrollingDisplayWatcher

    private(set) var session = ScrollingSession()
    private var wake: CheckedContinuation<Void, Never>?
    private var hintUntil: ContinuousClock.Instant?
    private var heldBecauseRepeating = false
    var startsImmediately = false
    private var autoScrollOverride: Bool?
    private var requestObserver: NSObjectProtocol?

    private var settings: AppSettings { coordinator.settings }

    init(coordinator: CaptureCoordinator, poster: any ScrollEventPosting = SystemScrollEventPoster(),
         launch: ScrollingLaunchOptions = .parse(CommandLine.arguments),
         frameSource: (any ScrollingFrameSource)? = nil, notificationCenter: NotificationCenter = .default) {
        self.coordinator = coordinator
        self.frameSource = frameSource ?? coordinator.service
        self.poster = poster
        self.launch = launch
        displays = ScrollingDisplayWatcher(center: notificationCenter)
    }

    @discardableResult
    static func install(on coordinator: CaptureCoordinator) -> ScrollingCaptureController {
        let controller = ScrollingCaptureController(coordinator: coordinator)
        coordinator.scrollingRegion = controller.launch.region
        controller.startsImmediately = controller.launch.region != nil
        coordinator.scrollingHandler = { [controller] rect, context, action in
            await controller.run(region: rect.integral, context: context, action: action)
        }
        controller.observeRegionRequests()
        return controller
    }

    func run(region: CGRect, context: FilenameTemplate.Context, action: AfterCaptureAction?) async {
        let startsNow = startsImmediately
        let autoScroll = autoScrollOverride ?? launch.autoScroll ?? settings.scrollingAutoScroll
        startsImmediately = false
        autoScrollOverride = nil
        session = ScrollingSession(autoScroll: autoScroll,
                                   axis: settings.scrollingHorizontal ? .horizontal : .vertical)
        session.beginSelection()
        showUI(around: region)
        displays.start { [weak self] in self?.displaysChanged() }
        defer {
            panels.hide()
            displays.stop()
        }
        syncModel()

        if startsNow { session.start() }
        while session.phase == .selecting { await waitForUser() }
        guard session.isCapturing else {
            appLog.info("Scrolling capture cancelled")
            return
        }
        let summary = "\(String(describing: session.mode)), \(session.axis.rawValue)"
        appLog.notice("Scrolling capture started: \(summary, privacy: .public)")
        let end = await captureFrames(region: region)
        guard session.phase == .finishing else {
            appLog.info("Scrolling capture cancelled")
            return
        }
        let reason = String(describing: session.stopReason)
        appLog.notice("Scrolling capture stopped: \(reason, privacy: .public)")
        panels.hide()
        displays.stop()
        await conclude(end, context: context, action: action)
    }

    private func captureFrames(region: CGRect) async -> ScrollingCaptureEnd? {
        let geometry = DisplayGeometry.fromCurrentScreens()
        let quartz = geometry.quartzRect(fromAppKit: region)
        let scrollPoint = CGPoint(x: quartz.midX, y: quartz.midY)
        let axis = session.axis
        let regionLength = axis == .vertical ? region.height : region.width
        let step = max(10, min(settings.scrollingStep, Int(regionLength / 2)))
        let interval = settings.scrollingFrameInterval
        let scroller = AutoScroller(axis: axis, step: step, poster: poster)
        defer { scroller.cancel() }

        let collector = ScrollingFrameCollector(source: frameSource, region: region, axis: axis,
                                                maxLength: settings.scrollingMaxLength)
        let loop = ScrollingFrameLoop(collector: collector, scroller: scroller,
                                      settle: max(interval, .milliseconds(100)))
        let clock = ContinuousClock()
        while session.isCapturing {
            let tick = clock.now
            syncScroller(scroller, at: scrollPoint)
            let frame = await loop.next { [self] frame in
                guard session.isCapturing else { return false }
                session.record(frame.outcome, frameChanged: frame.changed)
                return session.isCapturing
            }
            guard let frame else {
                let detail = collector.failure.map { String(describing: $0) } ?? "unknown"
                appLog.error("Scrolling frame failed: \(detail, privacy: .public)")
                session.fail()
                break
            }
            let outcome = String(describing: frame.outcome)
            appLog.debug("Scrolling frame: \(outcome, privacy: .public), changed \(frame.changed)")
            if let stitcher = collector.stitcher {
                await present(frame.outcome, from: stitcher)
            }
            syncModel()
            try? await Task.sleep(until: tick + interval, clock: clock)
        }
        scroller.cancel()
        guard session.phase == .finishing else { return nil }
        return await collector.finish()
    }

    private func present(_ outcome: Stitcher.AppendOutcome, from stitcher: Stitcher) async {
        let now = ContinuousClock.now
        if let until = hintUntil, now >= until {
            panels.model.hint = nil
            hintUntil = nil
        }
        switch outcome {
        case .started, .appended, .maxLengthReached:
            await refreshPreview(stitcher)
        case .gapDetected:
            appLog.info("Scrolling capture: content jumped; gap marked")
            showHint(heldBecauseRepeating ? ScrollingPanelModel.repeatHint : ScrollingPanelModel.gapHint, now: now)
            await refreshPreview(stitcher)
        case .unrelated, .ambiguous:
            heldBecauseRepeating = outcome == .ambiguous
            showHint(heldBecauseRepeating ? ScrollingPanelModel.repeatHint : ScrollingPanelModel.heldHint, now: now)
        case .noMovement:
            break
        }
    }

    private func showHint(_ hint: String, now: ContinuousClock.Instant) {
        panels.model.hint = hint
        hintUntil = now + .seconds(4)
    }

    private func refreshPreview(_ stitcher: Stitcher) async {
        guard let preview = await stitcher.preview(fitting: panels.previewPixelBox) else { return }
        panels.show(preview: preview)
    }

    private func syncScroller(_ scroller: AutoScroller, at point: CGPoint) {
        switch session.mode {
        case .auto where scroller.state != .scrolling:
            if scroller.start(at: point) == .needsAccessibility {
                session.accessibilityDenied()
                syncModel()
                ScrollingPrompts.showAccessibilitySheet(attachedTo: panels.controlPanel)
            }
        case .manual where scroller.state == .scrolling:
            scroller.cancel()
        default:
            break
        }
    }

    func displaysChanged() {
        guard !session.isFinal, session.phase != .finishing else { return }
        appLog.notice("Scrolling capture: display configuration changed")
        session.displayChanged()
        poke()
    }

    private func waitForUser() async {
        await withCheckedContinuation { wake = $0 }
    }

    func poke() {
        syncModel()
        wake?.resume()
        wake = nil
    }

    private func bindModel() {
        let model = panels.model
        model.onStart = { [weak self] in self?.session.start(); self?.poke() }
        model.onStop = { [weak self] in self?.session.stop(); self?.poke() }
        model.onCancel = { [weak self] in self?.session.cancel(); self?.poke() }
        model.onAutoScroll = { [weak self] in self?.session.setAutoScroll($0); self?.poke() }
        model.onHorizontal = { [weak self] in
            self?.session.setAxis($0 ? .horizontal : .vertical)
            self?.poke()
        }
    }

    private func syncModel() {
        panels.model.phase = session.phase
        panels.model.autoScroll = session.autoScroll
        panels.model.horizontal = session.axis == .horizontal
    }

    private func showUI(around region: CGRect) {
        bindModel()
        hintUntil = nil
        heldBecauseRepeating = false
        panels.show(around: region) { [weak self] in
            self?.session.escape()
            self?.poke()
        }
    }
}

extension ScrollingCaptureController {
    fileprivate func conclude(_ end: ScrollingCaptureEnd?, context: FilenameTemplate.Context,
                              action: AfterCaptureAction?) async {
        switch end {
        case nil where session.stopReason == .displayChanged, .failed where session.stopReason == .displayChanged:
            session.delivered(hasImage: false)
            appLog.error("Scrolling capture: display changed before anything was stitched")
            coordinator.record(.failed(ScrollingPrompts.displayChangedProblem))
            ScrollingPrompts.showDisplayChanged(keptStitched: false)
        case nil:
            session.delivered(hasImage: false)
        case let .failed(problem):
            session.delivered(hasImage: false)
            appLog.error("Scrolling capture failed: \(problem, privacy: .public)")
            coordinator.record(.failed(problem))
            ScrollingPrompts.showFailed(problem)
        case let .image(image, problem, gapMarked):
            session.delivered(hasImage: true)
            await coordinator.deliver(image, kind: .scrolling, context: context, action: action)
            if session.stopReason == .displayChanged {
                coordinator.record(.failed(ScrollingPrompts.displayChangedProblem))
                ScrollingPrompts.showDisplayChanged(keptStitched: true)
            } else if let problem {
                appLog.error("Scrolling capture stopped early: \(problem, privacy: .public)")
                coordinator.record(.failed(problem))
                ScrollingPrompts.showStoppedEarly(problem)
            } else if gapMarked {
                ScrollingPrompts.showGapMarked()
            }
        }
    }
}

extension ScrollingCaptureController {
    fileprivate func observeRegionRequests() {
        requestObserver = NotificationCenter.default.addObserver(
            forName: .scrollingCaptureRequested, object: nil, queue: .main
        ) { [weak self] note in
            guard let rect = (note.userInfo?[AutomationKey.rect] as? NSValue)?.rectValue else { return }
            let startNow = note.userInfo?[AutomationKey.start] as? Bool ?? false
            let autoScroll = note.userInfo?[AutomationKey.autoscroll] as? Bool
            MainActor.assumeIsolated {
                self?.start(region: rect, startNow: startNow, autoScroll: autoScroll)
            }
        }
    }

    func start(region: CGRect, startNow: Bool, autoScroll: Bool?) {
        startsImmediately = startNow
        autoScrollOverride = autoScroll
        coordinator.scrollingRegion = region
        guard coordinator.capture(.scrolling) != nil else {
            appLog.notice("Scrolling capture request ignored: a capture is running or permission is missing")
            coordinator.scrollingRegion = nil
            startsImmediately = false
            autoScrollOverride = nil
            return
        }
    }
}
