import AppKit
import ScreenCapKit

enum TextRecognitionPreferences {
    static let copyBarcodePayloadKey = "ocrCopyBarcodePayload"

    static var copyBarcodePayload: Bool {
        UserDefaults.standard.object(forKey: copyBarcodePayloadKey) as? Bool ?? true
    }
}

@MainActor
final class TextCaptureController {
    private let settings: AppSettings
    private let service: CaptureService
    private let history: HistoryStore?
    private let recognizer = TextRecognizer()
    private var observer: NSObjectProtocol?

    init(settings: AppSettings, service: CaptureService, history: HistoryStore?) {
        self.settings = settings
        self.service = service
        self.history = history
    }

    func install() {
        observer = NotificationCenter.default.addObserver(
            forName: .captureTextRequested, object: nil, queue: .main
        ) { [weak self] note in
            let request = Self.request(from: note.userInfo)
            MainActor.assumeIsolated {
                guard let self else { return }
                Task { await self.handle(request) }
            }
        }
    }

    nonisolated static func request(from info: [AnyHashable: Any]?) -> Request {
        let rect = (info?["rect"] as? NSValue)?.rectValue
        let image = cgImage(info?["image"])
        let recordID = info?["recordID"] as? UUID ?? (info?["result"] as? CaptureResult)?.historyRecordID
        return Request(
            rect: rect, image: image.map(SendableImage.init), url: info?[AutomationKey.url] as? URL,
            recordID: recordID, lineBreaks: info?[AutomationKey.lineBreaks] as? Bool
        )
    }

    nonisolated static func cgImage(_ value: Any?) -> CGImage? {
        guard let value, CFGetTypeID(value as CFTypeRef) == CGImage.typeID else { return nil }
        return (value as! CGImage) // swiftlint:disable:this force_cast
    }

    struct SendableImage: @unchecked Sendable {
        let cgImage: CGImage
    }

    struct Request: Sendable {
        var rect: CGRect?
        var image: SendableImage?
        var url: URL?
        var recordID: UUID?
        var lineBreaks: Bool?
    }

    private func handle(_ request: Request) async {
        do {
            if let image = request.image?.cgImage {
                try await recognize(image, recordID: request.recordID, keepLineBreaks: request.lineBreaks)
            } else if let url = request.url {
                guard let image = Self.loadImage(at: url) else {
                    appLog.error("Capture Text can't read \(url.path, privacy: .public)")
                    HUDPanel.show("Couldn't read that image")
                    return
                }
                try await recognize(image, keepLineBreaks: request.lineBreaks)
            } else if let rect = request.rect {
                try await Task.sleep(for: CaptureCoordinator.overlayHideDelay)
                let captured = try await service.captureArea(pointRect: rect)
                let recordID = await Self.addTextRecord(captured, to: history)
                try await recognize(captured.cgImage, recordID: request.recordID ?? recordID,
                                    keepLineBreaks: request.lineBreaks)
            }
        } catch {
            appLog.error("Capture Text failed: \(String(describing: error), privacy: .public)")
            HUDPanel.show("Text recognition failed")
        }
    }

    nonisolated static func loadImage(at url: URL) -> CGImage? {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        return CGImageSourceCreateImageAtIndex(source, 0, nil)
    }

    @discardableResult
    func recognize(_ image: CGImage, recordID: UUID? = nil, keepLineBreaks: Bool? = nil) async throws -> String? {
        let languages = settings.ocrLanguages
        async let codes = BarcodeReader().read(in: image)
        let text = try await recognizer.recognize(in: image, languages: languages)
        let barcodes = (try? await codes) ?? []
        let outcome = TextCaptureOutcome.make(
            text: text, barcodes: barcodes, keepLineBreaks: keepLineBreaks ?? settings.ocrKeepLineBreaks,
            copyBarcodePayload: TextRecognitionPreferences.copyBarcodePayload
        )
        if let clipboard = outcome.clipboard {
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(clipboard, forType: .string)
        }
        appLog.notice("Capture Text: \(outcome.message, privacy: .public)")
        if let url = outcome.openURL {
            HUDPanel.show(outcome.message, buttonTitle: "Open") { NSWorkspace.shared.open(url) }
        } else {
            HUDPanel.show(outcome.message)
        }
        guard !text.isEmpty else { return nil }
        let historyText = text.text(keepLineBreaks: true)
        if let recordID, let history {
            await Self.storeText(historyText, recordID: recordID, in: history)
        }
        return historyText
    }

    static func addTextRecord(_ image: CapturedImage, context: FilenameTemplate.Context? = nil,
                              to history: HistoryStore?) async -> UUID? {
        guard let history else { return nil }
        let metadata = CaptureMetadata(scale: Double(image.scale), appName: context?.app,
                                       windowTitle: context?.window)
        do {
            return try await history.add(image: image.cgImage, kind: .text, metadata: metadata).id
        } catch {
            appLog.error("History write failed: \(error.localizedDescription, privacy: .public)")
            return nil
        }
    }

    static func storeText(_ text: String, recordID: UUID, in history: HistoryStore) async {
        do {
            _ = try await history.setOCRText(id: recordID, text: text)
            NotificationCenter.default.post(name: .historyRecordsChanged, object: nil)
        } catch {
            appLog.error("History OCR update failed: \(error.localizedDescription, privacy: .public)")
        }
    }
}
