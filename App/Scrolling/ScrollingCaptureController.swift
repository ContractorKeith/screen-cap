import AppKit
import ApplicationServices
import ScreenCapKit
import SwiftUI

@MainActor
final class ScrollingCaptureController {
    private let coordinator: CaptureCoordinator
    private let frameSource: any ScrollingFrameSource
    private let settings: ScrollingSettings
    private let poster: any ScrollEventPosting
    private let launch: ScrollingLaunchOptions

    private(set) var session = ScrollingSession()
    private let model = ScrollingPanelModel()
    private var panels: [NSPanel] = []
    weak var controlPanel: NSPanel?
    private let previewView = ScrollingPreviewView()
    private var keyMonitors: [Any] = []
    private var wake: CheckedContinuation<Void, Never>?
    private var hintUntil: ContinuousClock.Instant?
    private var heldBecauseRepeating = false
    var startsImmediately = false
    private var autoScrollOverride: Bool?
    private var requestObserver: NSObjectProtocol?
    let notificationCenter: NotificationCenter
    var displayObserver: NSObjectProtocol?

    init(coordinator: CaptureCoordinator, settings: ScrollingSettings = .shared,
         poster: any ScrollEventPosting = SystemScrollEventPoster(),
         launch: ScrollingLaunchOptions = .parse(CommandLine.arguments),
         frameSource: (any ScrollingFrameSource)? = nil, notificationCenter: NotificationCenter = .default) {
        self.coordinator = coordinator
        self.frameSource = frameSource ?? coordinator.service
        self.settings = settings
        self.poster = poster
        self.launch = launch
        self.notificationCenter = notificationCenter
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
        let autoScroll = autoScrollOverride ?? launch.autoScroll ?? settings.autoScroll
        startsImmediately = false
        autoScrollOverride = nil
        session = ScrollingSession(autoScroll: autoScroll,
                                   axis: settings.horizontal ? .horizontal : .vertical)
        session.beginSelection()
        showUI(around: region)
        watchDisplays()
        defer {
            hideUI()
            unwatchDisplays()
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
        hideUI()
        unwatchDisplays()
        await conclude(end, context: context, action: action)
    }

    private func captureFrames(region: CGRect) async -> ScrollingCaptureEnd? {
        let geometry = DisplayGeometry.fromCurrentScreens()
        let quartz = geometry.quartzRect(fromAppKit: region)
        let scrollPoint = CGPoint(x: quartz.midX, y: quartz.midY)
        let axis = session.axis
        let regionLength = axis == .vertical ? region.height : region.width
        let step = max(10, min(settings.scrollStep, Int(regionLength / 2)))
        let interval = settings.frameInterval
        let scroller = AutoScroller(axis: axis, step: step, poster: poster)
        defer { scroller.cancel() }

        let collector = ScrollingFrameCollector(source: frameSource, region: region, axis: axis,
                                                maxLength: settings.maxLength)
        let loop = ScrollingFrameLoop(collector: collector, scroller: scroller,
                                      settle: max(interval, .milliseconds(100)))
        var lastPreview = ContinuousClock.now - .seconds(1)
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
                lastPreview = await present(frame.outcome, from: stitcher, lastPreview: lastPreview)
            }
            syncModel()
            try? await Task.sleep(until: tick + interval, clock: clock)
        }
        scroller.cancel()
        guard session.phase == .finishing else { return nil }
        return await collector.finish()
    }

    private func present(_ outcome: Stitcher.AppendOutcome, from stitcher: Stitcher,
                         lastPreview: ContinuousClock.Instant) async -> ContinuousClock.Instant {
        let now = ContinuousClock.now
        if let until = hintUntil, now >= until {
            model.hint = nil
            hintUntil = nil
        }
        switch outcome {
        case .started, .appended, .maxLengthReached:
            return await refreshPreview(stitcher, last: lastPreview, force: !session.isCapturing)
        case .gapDetected:
            appLog.info("Scrolling capture: content jumped; gap marked")
            showHint(heldBecauseRepeating ? ScrollingPanelModel.repeatHint : ScrollingPanelModel.gapHint, now: now)
            return await refreshPreview(stitcher, last: lastPreview, force: true)
        case .unrelated, .ambiguous:
            heldBecauseRepeating = outcome == .ambiguous
            showHint(heldBecauseRepeating ? ScrollingPanelModel.repeatHint : ScrollingPanelModel.heldHint, now: now)
            return lastPreview
        case .noMovement:
            return lastPreview
        }
    }

    private func showHint(_ hint: String, now: ContinuousClock.Instant) {
        model.hint = hint
        hintUntil = now + .seconds(4)
    }

    private func refreshPreview(_ stitcher: Stitcher, last: ContinuousClock.Instant, force: Bool) async
        -> ContinuousClock.Instant {
        let length = session.axis == .vertical ? model.capturedSize.height : model.capturedSize.width
        let spacing = Duration.milliseconds(200 + Int(length / 40))
        let now = ContinuousClock.now
        guard force || now - last >= spacing, let image = await stitcher.currentImage() else { return last }
        previewView.image = image
        model.capturedSize = CGSize(width: image.width, height: image.height)
        return now
    }

    private func syncScroller(_ scroller: AutoScroller, at point: CGPoint) {
        switch session.mode {
        case .auto where scroller.state != .scrolling:
            if scroller.start(at: point) == .needsAccessibility {
                session.accessibilityDenied()
                syncModel()
                showAccessibilitySheet()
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
        model.phase = session.phase
        model.autoScroll = session.autoScroll
        model.horizontal = session.axis == .horizontal
    }

    private func showUI(around region: CGRect) {
        bindModel()
        let screen = NSScreen.screens.first { $0.frame.intersects(region) }?.visibleFrame
            ?? NSScreen.main?.visibleFrame ?? region
        let layout = ScrollingPanelLayout.frames(region: region, screen: screen)

        let border = ScrollingPanel(frame: region.insetBy(dx: -3, dy: -3), titled: false)
        border.contentView = RegionBorderView()

        let control = ScrollingPanel(frame: layout.control, titled: true)
        control.contentView = NSHostingView(rootView: ScrollingControlView(model: model))

        let preview = ScrollingPanel(frame: layout.preview, titled: true)
        preview.contentView = previewView
        previewView.image = nil
        model.hint = nil
        hintUntil = nil
        heldBecauseRepeating = false
        model.capturedSize = .zero

        panels = [border, preview, control]
        controlPanel = control
        panels.forEach { $0.orderFrontRegardless() }
        installEscapeMonitors()
    }

    private func hideUI() {
        keyMonitors.forEach(NSEvent.removeMonitor)
        keyMonitors = []
        panels.forEach { $0.orderOut(nil) }
        panels = []
    }

    private func installEscapeMonitors() {
        let escape: UInt16 = 53
        if let local = NSEvent.addLocalMonitorForEvents(matching: .keyDown, handler: { [weak self] event in
            guard event.keyCode == escape else { return event }
            MainActor.assumeIsolated {
                self?.session.escape()
                self?.poke()
            }
            return nil
        }) {
            keyMonitors.append(local)
        }
        if let global = NSEvent.addGlobalMonitorForEvents(matching: .keyDown, handler: { [weak self] event in
            guard event.keyCode == escape else { return }
            MainActor.assumeIsolated {
                self?.session.escape()
                self?.poke()
            }
        }) {
            keyMonitors.append(global)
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
            coordinator.record(.failed(Self.displayChangedProblem))
            CaptureHUD.show(Self.displayChangedTitle)
        case nil:
            session.delivered(hasImage: false)
        case let .failed(problem):
            session.delivered(hasImage: false)
            appLog.error("Scrolling capture failed: \(problem, privacy: .public)")
            coordinator.record(.failed(problem))
            CaptureHUD.show("Scrolling capture failed", detail: problem)
        case let .image(image, problem, gapMarked):
            session.delivered(hasImage: true)
            await coordinator.deliver(image, kind: .scrolling, context: context, action: action)
            if session.stopReason == .displayChanged {
                coordinator.record(.failed(Self.displayChangedProblem))
                CaptureHUD.show(Self.displayChangedTitle, detail: "What was stitched before the change was kept.")
            } else if let problem {
                appLog.error("Scrolling capture stopped early: \(problem, privacy: .public)")
                coordinator.record(.failed(problem))
                CaptureHUD.show("Scrolling capture stopped early",
                                detail: "\(problem) What was stitched so far was kept.")
            } else if gapMarked {
                CaptureHUD.show("Gap marked in the capture",
                                detail: "Some screens didn't line up (repeating rows or a fast scroll); "
                                    + "a dashed line marks each gap.")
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

extension ScrollingSettings {
    static let shared = ScrollingSettings()
}
