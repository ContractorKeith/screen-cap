import CoreGraphics

enum PinMath {
    static let scaleRange: ClosedRange<CGFloat> = 0.1...8
    static let zoomStep: CGFloat = 1.25
    static let minimumEdge: CGFloat = 40
    static let fitFraction: CGFloat = 0.9

    static func size(for pointSize: CGSize, scale: CGFloat) -> CGSize {
        let scale = clampScale(scale, pointSize: pointSize)
        return CGSize(width: (pointSize.width * scale).rounded(), height: (pointSize.height * scale).rounded())
    }

    static func clampScale(_ scale: CGFloat, pointSize: CGSize) -> CGFloat {
        let shortSide = min(pointSize.width, pointSize.height)
        let floor = shortSide > 0 ? max(scaleRange.lowerBound, minimumEdge / shortSide) : scaleRange.lowerBound
        return min(max(scale, min(floor, scaleRange.upperBound)), scaleRange.upperBound)
    }

    static func aspectResize(current: CGSize, proposed: CGSize, pointSize: CGSize) -> CGSize {
        guard pointSize.width > 0, pointSize.height > 0, current.width > 0, current.height > 0 else { return proposed }
        let widthChange = abs(proposed.width - current.width) / current.width
        let heightChange = abs(proposed.height - current.height) / current.height
        let scale = widthChange >= heightChange
            ? proposed.width / pointSize.width
            : proposed.height / pointSize.height
        return size(for: pointSize, scale: scale)
    }

    static func scale(of size: CGSize, pointSize: CGSize) -> CGFloat {
        pointSize.width > 0 ? size.width / pointSize.width : 1
    }

    static func zoomed(_ scale: CGFloat, steps: Int, pointSize: CGSize) -> CGFloat {
        clampScale(scale * pow(zoomStep, CGFloat(steps)), pointSize: pointSize)
    }

    static func fitScale(pointSize: CGSize, visibleFrame: CGSize) -> CGFloat {
        guard pointSize.width > 0, pointSize.height > 0 else { return 1 }
        let fit = min(visibleFrame.width * fitFraction / pointSize.width,
                      visibleFrame.height * fitFraction / pointSize.height)
        return min(1, fit)
    }

    static func doubleClickScale(current: CGFloat, fitScale: CGFloat) -> CGFloat {
        guard abs(current - 1) < 0.01 else { return 1 }
        return fitScale < 0.99 ? fitScale : 0.5
    }

    static let opacityRange: ClosedRange<Double> = 0.1...1
    static let opacityStep = 0.1

    static func opacity(_ current: Double, steps: Int) -> Double {
        let raw = ((current + Double(steps) * opacityStep) * 10).rounded() / 10
        return min(max(raw, opacityRange.lowerBound), opacityRange.upperBound)
    }

    // swiftlint:disable:next identifier_name
    enum Arrow { case left, right, up, down }

    static func nudge(_ arrow: Arrow, shift: Bool) -> CGVector {
        let step: CGFloat = shift ? 10 : 1
        switch arrow {
        case .left: return CGVector(dx: -step, dy: 0)
        case .right: return CGVector(dx: step, dy: 0)
        case .up: return CGVector(dx: 0, dy: step)
        case .down: return CGVector(dx: 0, dy: -step)
        }
    }
}

enum PinLockState: Equatable {
    case interactive
    case locked
    case closed

    enum Event { case toggleLock, unlockAll, close }

    func handling(_ event: Event) -> PinLockState {
        switch (self, event) {
        case (.closed, _): .closed
        case (_, .close): .closed
        case (.interactive, .toggleLock): .locked
        case (.locked, .toggleLock), (.locked, .unlockAll): .interactive
        case (.interactive, .unlockAll): .interactive
        }
    }

    var ignoresMouseEvents: Bool { self == .locked }
    var showsLockBorder: Bool { self == .locked }
    var acceptsKeyboard: Bool { self == .interactive }
}
