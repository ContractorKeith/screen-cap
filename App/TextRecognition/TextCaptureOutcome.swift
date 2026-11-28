import Foundation
import ScreenCapKit

struct TextCaptureOutcome: Equatable {
    var clipboard: String?
    var message: String
    var openURL: URL?

    static func make(text: RecognizedText, barcodes: [Barcode], keepLineBreaks: Bool,
                     copyBarcodePayload: Bool) -> TextCaptureOutcome {
        if copyBarcodePayload, !barcodes.isEmpty {
            let payload = barcodes.map(\.payload).joined(separator: "\n")
            return TextCaptureOutcome(clipboard: payload, message: barcodeMessage(barcodes),
                                      openURL: barcodes.lazy.compactMap(\.url).first)
        }
        let string = text.text(keepLineBreaks: keepLineBreaks)
        guard !string.isEmpty else {
            return TextCaptureOutcome(clipboard: nil, message: "No text found", openURL: nil)
        }
        let count = text.lines.filter { !$0.string.trimmingCharacters(in: .whitespaces).isEmpty }.count
        return TextCaptureOutcome(clipboard: string, message: linesMessage(count), openURL: nil)
    }

    static func linesMessage(_ count: Int) -> String {
        "Copied \(count) \(count == 1 ? "line" : "lines")"
    }

    static func barcodeMessage(_ barcodes: [Barcode]) -> String {
        guard barcodes.count == 1, let code = barcodes.first else { return "Copied \(barcodes.count) codes" }
        return code.symbology.uppercased().hasSuffix("QR") ? "Copied QR code" : "Copied barcode"
    }
}
