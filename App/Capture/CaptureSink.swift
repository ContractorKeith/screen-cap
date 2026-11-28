import Foundation
import ScreenCapKit

struct CaptureResult: Sendable {
    let image: CapturedImage
    let kind: CaptureMode
    let context: FilenameTemplate.Context
    var historyRecordID: UUID?
    var historyFileURL: URL?
    var historyWriteFailed = false
}

@MainActor
protocol CaptureSink: AnyObject {
    func deliver(_ result: CaptureResult, action: AfterCaptureAction) async
}

@MainActor
final class SavingCaptureSink: CaptureSink {
    private let output: CaptureOutput

    init(output: CaptureOutput) {
        self.output = output
    }

    func deliver(_ result: CaptureResult, action: AfterCaptureAction) async {
        do {
            let url = try await output.save(result)
            appLog.notice("No \(action.rawValue, privacy: .public) UI yet; saved \(url.path, privacy: .public)")
        } catch {
            appLog.error("Save failed: \(error.localizedDescription, privacy: .public)")
            CaptureFailureHUD.showOutputFailed(.save, error: error, result: result, output: output)
        }
    }
}
