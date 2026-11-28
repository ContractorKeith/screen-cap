import CoreGraphics
import CoreText
import Foundation
import ScreenCapTestSupport

enum TextScrollFixtures {
    static let width = 600
    static let rowHeight = 30
    static let viewport = 600

    private static let terminalPage = Result {
        try page((0..<200).map { $0 % 25 == 0 ? "== build \($0) ==" : "$ make test" }, font: "Menlo")
    }

    private static let tablePage = Result {
        try page((0..<200).map { $0 % 4 == 3 ? "---" : "same row text" }, font: "Helvetica")
    }

    private static let uniquePage = Result {
        try page((0..<200).map { "Row \($0): the quick brown fox \($0 * 7919 % 1000)" }, font: "Helvetica")
    }

    static var terminal: CGImage { get throws { try terminalPage.get() } }

    static var table: CGImage { get throws { try tablePage.get() } }

    static var unique: CGImage { get throws { try uniquePage.get() } }

    static let handScroll = positions([37, 120, 0, 190, 64, 250, 33, 400, 90, 15, 300, 120])

    static func positions(_ steps: [Int]) -> [Int] {
        steps.reduce(into: [0]) { result, step in result.append((result.last ?? 0) + step) }
    }

    static func frame(_ page: CGImage, at top: Int, length: Int = viewport) throws -> CGImage {
        try FixtureImages.cropped(page, to: CGRect(x: 0, y: top, width: page.width, height: length))
    }

    static func prefix(_ page: CGImage, _ length: Int) throws -> CGImage { try frame(page, at: 0, length: length) }

    private static func page(_ lines: [String], font name: String) throws -> CGImage {
        let height = lines.count * rowHeight
        let context = try FixtureImages.context(width: width, height: height)
        context.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        let font = CTFontCreateWithName(name as CFString, 22, nil)
        for (index, text) in lines.enumerated() {
            let bottom = height - (index + 1) * rowHeight
            if text == "---" {
                context.setFillColor(CGColor(gray: 0.6, alpha: 1))
                context.fill(CGRect(x: 0, y: bottom + rowHeight / 2, width: width, height: 2))
                continue
            }
            let attributes = [NSAttributedString.Key(kCTFontAttributeName as String): font]
            let line = CTLineCreateWithAttributedString(NSAttributedString(string: text, attributes: attributes))
            context.textPosition = CGPoint(x: 10, y: CGFloat(bottom) + CGFloat(rowHeight) * 0.3)
            CTLineDraw(line, context)
        }
        return try FixtureImages.image(from: context)
    }
}
