import Foundation

public enum StrictNumber {
    public static func decimal(_ raw: String) -> Double? {
        let parts = raw.split(separator: ".", omittingEmptySubsequences: false)
        guard parts.count <= 2, parts.contains(where: { !$0.isEmpty }),
              parts.allSatisfy({ $0.allSatisfy { $0.isASCII && $0.isNumber } }) else { return nil }
        return Double(raw).flatMap { $0.isFinite ? $0 : nil }
    }

    public static func signedDecimal(_ raw: String) -> Double? {
        guard raw.hasPrefix("-") else { return decimal(raw) }
        return decimal(String(raw.dropFirst())).map { -$0 }
    }
}
