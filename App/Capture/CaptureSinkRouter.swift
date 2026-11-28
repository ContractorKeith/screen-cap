import ScreenCapKit

@MainActor
final class CaptureSinkRouter: CaptureSink {
    var overlay: CaptureSink?
    var annotate: CaptureSink?
    var pin: CaptureSink?
    private let fallback: CaptureSink

    init(fallback: CaptureSink) {
        self.fallback = fallback
    }

    func deliver(_ result: CaptureResult, action: AfterCaptureAction) async {
        let target: CaptureSink? = switch action {
        case .overlay: overlay
        case .annotate: annotate
        case .pin: pin
        case .copy, .save: nil
        }
        await (target ?? fallback).deliver(result, action: action)
    }
}
