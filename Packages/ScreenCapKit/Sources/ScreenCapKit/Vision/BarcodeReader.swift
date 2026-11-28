import CoreGraphics
import Foundation
import Vision

public struct Barcode: Sendable, Equatable {
    public var symbology: String
    public var payload: String
    public var boundingBox: CGRect

    public init(symbology: String, payload: String, boundingBox: CGRect) {
        self.symbology = symbology
        self.payload = payload
        self.boundingBox = boundingBox
    }

    public var url: URL? {
        let trimmed = payload.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = URL(string: trimmed),
              let scheme = url.scheme?.lowercased(), scheme == "http" || scheme == "https",
              url.host?.isEmpty == false
        else { return nil }
        return url
    }
}

public struct BarcodeReader: Sendable {
    public init() {}

    public func read(in image: CGImage) async throws -> [Barcode] {
        try await VisionGeometry.perform {
            let request = VNDetectBarcodesRequest()
            try VNImageRequestHandler(cgImage: image).perform([request])

            let size = VisionGeometry.size(of: image)
            return (request.results ?? []).compactMap { observation in
                guard let payload = observation.payloadStringValue else { return nil }
                return Barcode(
                    symbology: observation.symbology.rawValue,
                    payload: payload,
                    boundingBox: VisionGeometry.imageRect(fromNormalized: observation.boundingBox, imageSize: size)
                )
            }
        }
    }
}
