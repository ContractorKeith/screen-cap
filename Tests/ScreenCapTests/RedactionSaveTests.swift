import CoreGraphics
import Foundation
@testable import ScreenCap
import ScreenCapKit
import ScreenCapTestSupport
import Testing

@Suite("Editor redaction save")
@MainActor
struct RedactionSaveTests {
    @Test func confirmationOnlyWhenRedactionsAndNotYetConfirmed() throws {
        let model = EditorDocumentModel(snapshot: EditorSnapshot(image: EditorModelTests.image(), scale: 1))
        let suite = try TemporaryDefaults()
        defer { suite.remove() }
        let defaults = suite.store
        model.add(.counter(number: 1, center: CGPoint(x: 10, y: 10), radius: 6))
        #expect(!model.needsRedactionBakeConfirmation(defaults: defaults))
        model.add(.blur(rect: CGRect(x: 0, y: 0, width: 30, height: 20), mode: .secure, radius: 12))
        #expect(model.needsRedactionBakeConfirmation(defaults: defaults))
        defaults.set(true, forKey: EditorDocumentModel.redactionBakeConfirmedKey)
        #expect(!model.needsRedactionBakeConfirmation(defaults: defaults))
    }
}

extension EditorPrivacyTests {
    @Test func savedProjectReopensWithRedactionBaked() async throws {
        let base = try Self.textImage("Secret 4829 1173 payroll")
        #expect(try await Self.recognized(base).contains("payroll"))
        let model = EditorDocumentModel(snapshot: EditorSnapshot(image: base, scale: 1))
        let rect = CGRect(x: 10, y: 10, width: base.width - 20, height: base.height - 20)
        model.add(.pixelate(rect: rect, blockSize: 24, randomize: true))
        let counter = model.add(.counter(number: 1, center: CGPoint(x: 5, y: 5), radius: 4))
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("editor-\(UUID().uuidString).\(ProjectFile.fileExtension)")
        defer { try? FileManager.default.removeItem(at: url) }
        try model.saveProject(to: url)

        let saved = try ProjectFile.read(from: url)
        let savedPixels = try Self.pixels(saved.baseImage, in: rect)
        let basePixels = try Self.pixels(base, in: rect)
        #expect(savedPixels != basePixels)
        let text = try await Self.recognized(saved.baseImage)
        #expect(!text.contains("secret") && !text.contains("payroll") && !text.contains("4829"))

        let reopened = try EditorDocumentModel.open(url)
        #expect(reopened.document.annotations.map(\.id) == [counter])
        #expect(!ProjectFile.containsRedactions(reopened.document))
        #expect(ProjectFile.containsRedactions(model.document))
    }

    static func pixels(_ image: CGImage, in rect: CGRect) throws -> [UInt8] {
        let width = Int(rect.width), height = Int(rect.height)
        let space = try FixtureImages.colorSpace()
        var bytes = [UInt8](repeating: 0, count: width * height * 4)
        bytes.withUnsafeMutableBytes { buffer in
            guard let context = CGContext(
                data: buffer.baseAddress, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
                space: space,
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
            ) else { return }
            let flippedY = CGFloat(image.height) - rect.maxY
            context.draw(image, in: CGRect(x: -rect.minX, y: -flippedY,
                                           width: CGFloat(image.width), height: CGFloat(image.height)))
        }
        return bytes
    }
}
