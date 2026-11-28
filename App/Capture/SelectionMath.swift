import CoreGraphics
import Foundation

enum SelectionMath {
    static let minimumSize: CGFloat = 4

    static let minimumAspectSide: CGFloat = 8

    static func rect(from start: CGPoint, to end: CGPoint, aspect: CGFloat? = nil, within bounds: CGRect? = nil)
        -> CGRect {
        var width = abs(end.x - start.x)
        var height = abs(end.y - start.y)
        if let aspect, aspect > 0 {
            if width / aspect > height { height = width / aspect } else { width = height * aspect }
        }
        if let bounds, !bounds.isNull {
            let roomX = max(end.x >= start.x ? bounds.maxX - start.x : start.x - bounds.minX, 0)
            let roomY = max(end.y >= start.y ? bounds.maxY - start.y : start.y - bounds.minY, 0)
            if let aspect, aspect > 0 {
                let fit = min(1, width > 0 ? roomX / width : 1, height > 0 ? roomY / height : 1)
                width *= fit
                height *= fit
            } else {
                width = min(width, roomX)
                height = min(height, roomY)
            }
        }
        let x = end.x >= start.x ? start.x : start.x - width
        let y = end.y >= start.y ? start.y : start.y - height
        return snapped(CGRect(x: x, y: y, width: width, height: height))
    }

    static func lockedAspect(current: CGRect?, fallback: CGRect?) -> CGFloat {
        for rect in [current, fallback] {
            if let rect, rect.width >= minimumAspectSide, rect.height >= minimumAspectSide {
                return rect.width / rect.height
            }
        }
        return 1
    }

    static let maximumFixedSide: CGFloat = 32768

    static func fixedRect(size: CGSize, centeredAt point: CGPoint, within bounds: CGRect) -> CGRect {
        let width = boundedSide(size.width), height = boundedSide(size.height)
        let center = point.x.isFinite && point.y.isFinite ? point : CGPoint(x: bounds.midX, y: bounds.midY)
        let rect = CGRect(x: center.x - width / 2, y: center.y - height / 2, width: width, height: height)
        return snapped(clamp(rect, to: bounds))
    }

    private static func boundedSide(_ value: CGFloat) -> CGFloat {
        value.isFinite ? min(max(value, 0), maximumFixedSide) : 0
    }

    static func clamp(_ rect: CGRect, to bounds: CGRect) -> CGRect {
        var rect = rect
        rect.origin.x = max(bounds.minX, min(rect.minX, bounds.maxX - rect.width))
        rect.origin.y = max(bounds.minY, min(rect.minY, bounds.maxY - rect.height))
        return rect
    }

    static func snapped(_ rect: CGRect) -> CGRect {
        let minX = rect.minX.rounded(), minY = rect.minY.rounded()
        let maxX = rect.maxX.rounded(), maxY = rect.maxY.rounded()
        return CGRect(x: minX, y: minY, width: maxX - minX, height: maxY - minY)
    }

    static func isSelection(_ rect: CGRect?) -> Bool {
        guard let rect else { return false }
        return rect.width >= minimumSize && rect.height >= minimumSize
    }

    static func parseSize(_ text: String) -> CGSize? {
        let separators = CharacterSet(charactersIn: "xX×*, ")
        let parts = text.components(separatedBy: separators).filter { !$0.isEmpty }
        guard parts.count == 2, let width = Double(parts[0]), let height = Double(parts[1]) else { return nil }
        let sides = [width.rounded(), height.rounded()]
        guard sides.allSatisfy({ $0.isFinite && $0 >= 1 && $0 <= Double(maximumFixedSide) }) else { return nil }
        return CGSize(width: sides[0], height: sides[1])
    }

    static func sizeLabel(_ size: CGSize) -> String {
        "\(wholeNumber(size.width)) × \(wholeNumber(size.height))"
    }

    static func wholeNumber(_ value: CGFloat) -> Int {
        guard value.isFinite else { return 0 }
        return Int(min(max(value.rounded(), -1e12), 1e12))
    }

    static func hex(red: UInt8, green: UInt8, blue: UInt8) -> String {
        String(format: "#%02X%02X%02X", red, green, blue)
    }

    static func localTopLeft(_ point: CGPoint, in display: CGRect) -> CGPoint {
        CGPoint(x: (point.x - display.minX).rounded(.down), y: (display.maxY - point.y).rounded(.down))
    }
}
