import CoreGraphics
import ScreenCapKit

enum ScrollingMode: Equatable, Sendable {
    case manual
    case auto
}

enum ScrollingStopReason: Equatable, Sendable {
    case endReached
    case maxLengthReached
    case stopped
    case escape
    case failed
    case displayChanged
}

struct ScrollingSession: Equatable {
    enum Phase: Equatable {
        case idle
        case selecting
        case capturing(ScrollingMode)
        case finishing
        case done
        case cancelled
    }

    private(set) var phase = Phase.idle
    private(set) var stopReason: ScrollingStopReason?
    private(set) var autoScroll: Bool
    private(set) var axis: ScrollAxis
    static let stillFramesToEnd = 2
    private var stopRule = AutoScrollStopRule(noMovementLimit: stillFramesToEnd)

    init(autoScroll: Bool = false, axis: ScrollAxis = .vertical) {
        self.autoScroll = autoScroll
        self.axis = axis
    }

    var isCapturing: Bool {
        if case .capturing = phase { return true }
        return false
    }

    var mode: ScrollingMode? {
        if case let .capturing(mode) = phase { return mode }
        return nil
    }

    var isFinal: Bool { phase == .done || phase == .cancelled }

    mutating func beginSelection() {
        guard phase == .idle else { return }
        phase = .selecting
    }

    @discardableResult
    mutating func start() -> ScrollingMode? {
        guard phase == .selecting else { return nil }
        let mode: ScrollingMode = autoScroll ? .auto : .manual
        stopRule = AutoScrollStopRule(noMovementLimit: Self.stillFramesToEnd)
        phase = .capturing(mode)
        return mode
    }

    mutating func setAutoScroll(_ isOn: Bool) {
        guard !isFinal, phase != .finishing else { return }
        autoScroll = isOn
        if isCapturing {
            stopRule = AutoScrollStopRule(noMovementLimit: Self.stillFramesToEnd)
            phase = .capturing(isOn ? .auto : .manual)
        }
    }

    mutating func setAxis(_ axis: ScrollAxis) {
        guard phase == .idle || phase == .selecting else { return }
        self.axis = axis
    }

    mutating func accessibilityDenied() {
        autoScroll = false
        if mode == .auto { phase = .capturing(.manual) }
    }

    @discardableResult
    mutating func record(_ outcome: Stitcher.AppendOutcome, frameChanged: Bool? = nil) -> Bool {
        guard let mode else { return false }
        let reason = stopRule.record(outcome, frameChanged: frameChanged)
        switch reason {
        case .maxLengthReached:
            finish(.maxLengthReached)
        case .endReached where mode == .auto:
            finish(.endReached)
        case .endReached, .cancelled, nil:
            return false
        }
        return true
    }

    mutating func stop() {
        if isCapturing { finish(.stopped) } else { cancel() }
    }

    mutating func escape() {
        if isCapturing { finish(.escape) } else { cancel() }
    }

    mutating func fail() {
        if isCapturing { finish(.failed) } else { cancel() }
    }

    mutating func displayChanged() {
        if isCapturing { finish(.displayChanged) } else { cancel() }
    }

    mutating func cancel() {
        guard !isFinal else { return }
        phase = .cancelled
    }

    mutating func delivered(hasImage: Bool) {
        guard phase == .finishing else { return }
        phase = hasImage ? .done : .cancelled
    }

    private mutating func finish(_ reason: ScrollingStopReason) {
        stopReason = reason
        phase = .finishing
    }
}

enum PreviewFit {
    static func rect(for image: CGSize, in box: CGRect, maxScale: CGFloat = 1) -> CGRect {
        guard image.width > 0, image.height > 0, box.width > 0, box.height > 0 else {
            return CGRect(x: box.midX, y: box.midY, width: 0, height: 0)
        }
        let scale = min(box.width / image.width, box.height / image.height, maxScale)
        let size = CGSize(width: image.width * scale, height: image.height * scale)
        return CGRect(x: box.midX - size.width / 2, y: box.midY - size.height / 2,
                      width: size.width, height: size.height)
    }
}

struct ScrollingLaunchOptions: Equatable {
    var region: CGRect?
    var autoScroll: Bool?

    static func parse(_ arguments: [String]) -> ScrollingLaunchOptions {
        var result = ScrollingLaunchOptions()
        for (index, argument) in arguments.enumerated() where index + 1 < arguments.count {
            let value = arguments[index + 1]
            switch argument {
            case "--region": result.region = parseRect(value)
            case "--autoscroll": result.autoScroll = ["on", "true", "1", "yes"].contains(value.lowercased())
            default: break
            }
        }
        return result
    }

    static func parseRect(_ text: String) -> CGRect? {
        let parts = text.split(separator: ",", omittingEmptySubsequences: false)
            .map { StrictNumber.signedDecimal($0.trimmingCharacters(in: .whitespaces)) }
        guard parts.count == 4, let x = parts[0], let y = parts[1], let width = parts[2], let height = parts[3],
              width > 0, height > 0 else { return nil }
        return CGRect(x: x, y: y, width: width, height: height)
    }
}
