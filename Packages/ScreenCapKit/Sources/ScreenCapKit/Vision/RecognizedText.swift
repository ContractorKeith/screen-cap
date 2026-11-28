import CoreGraphics
import Foundation

public struct RecognizedText: Sendable, Equatable {
    public struct Line: Sendable, Equatable {
        public var string: String
        public var confidence: Float
        public var boundingBox: CGRect

        public init(string: String, confidence: Float, boundingBox: CGRect) {
            self.string = string
            self.confidence = confidence
            self.boundingBox = boundingBox
        }
    }

    public var lines: [Line]

    public init(lines: [Line]) {
        self.lines = lines
    }

    public var isEmpty: Bool { lines.isEmpty }

    public func text(keepLineBreaks: Bool) -> String {
        let strings = lines.map { $0.string.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        if keepLineBreaks { return strings.joined(separator: "\n") }

        var result = ""
        for line in strings {
            if result.isEmpty {
                result = line
            } else if Self.endsWithSplitWord(result), line.first?.isLowercase == true {
                result.removeLast()
                result += line
            } else {
                result += " " + line
            }
        }
        return result
    }

    private static func endsWithSplitWord(_ text: String) -> Bool {
        guard text.count >= 2, let last = text.last, last == "-" || last == "\u{00AD}" else { return false }
        return text.dropLast().last?.isLetter == true
    }
}
