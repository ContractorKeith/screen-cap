import CoreGraphics
import ScreenCapKit

extension ScreenCorner {
    var isLeft: Bool { self == .bottomLeft || self == .topLeft }
    var isBottom: Bool { self == .bottomLeft || self == .bottomRight }
}

enum QuickAccessLayout {
    static let margin: CGFloat = 16
    static let spacing: CGFloat = 12
    static let padding: CGFloat = 6
    static let infoHeight: CGFloat = 30

    static func thumbnailWidth(_ size: QuickAccessSize) -> CGFloat {
        switch size {
        case .small: 180
        case .medium: 240
        case .large: 320
        }
    }

    static func thumbnailSize(imageSize: CGSize, size: QuickAccessSize) -> CGSize {
        let width = thumbnailWidth(size)
        let aspect = imageSize.width > 0 ? imageSize.height / imageSize.width : 1
        let height = min(max(width * aspect, width * 0.5), width * 1.25)
        return CGSize(width: width, height: height.rounded())
    }

    static func panelSize(imageSize: CGSize, size: QuickAccessSize) -> CGSize {
        let thumb = thumbnailSize(imageSize: imageSize, size: size)
        return CGSize(width: thumb.width + 2 * padding, height: thumb.height + 2 * padding + infoHeight)
    }

    static func frames(for sizes: [CGSize], corner: ScreenCorner, in visible: CGRect) -> [CGRect] {
        var frames: [CGRect] = []
        var columnOffset: CGFloat = 0
        var columnWidth: CGFloat = 0
        var along = margin
        for size in sizes {
            let fits = along + size.height <= visible.height - margin
            if !fits, columnWidth > 0 {
                columnOffset += columnWidth + spacing
                columnWidth = 0
                along = margin
            }
            let x = corner.isLeft
                ? visible.minX + margin + columnOffset
                : visible.maxX - margin - columnOffset - size.width
            let y = corner.isBottom
                ? visible.minY + along
                : visible.maxY - along - size.height
            frames.append(CGRect(origin: CGPoint(x: x, y: y), size: size))
            along += size.height + spacing
            columnWidth = max(columnWidth, size.width)
        }
        return frames
    }

    static let maxVisible = 5
    static let badgeSize = CGSize(width: 56, height: 24)

    struct Stack: Equatable {
        var frames: [CGRect]
        var hiddenCount: Int
        var badgeFrame: CGRect?
    }

    static func stack(for sizes: [CGSize], corner: ScreenCorner, in visible: CGRect,
                      maxVisible: Int = maxVisible) -> Stack {
        let candidates = frames(for: Array(sizes.prefix(max(maxVisible, 1))), corner: corner, in: visible)
        var shown: [CGRect] = []
        for (index, frame) in candidates.enumerated() {
            let fits = visible.insetBy(dx: margin, dy: margin).contains(frame)
            if index > 0, !fits { break }
            shown.append(clamp(frame, to: visible))
        }
        let hidden = sizes.count - shown.count
        let badge = hidden > 0 ? badgeFrame(after: shown, corner: corner, in: visible) : nil
        return Stack(frames: shown, hiddenCount: hidden, badgeFrame: badge)
    }

    static func clamp(_ frame: CGRect, to visible: CGRect) -> CGRect {
        let width = min(frame.width, visible.width)
        let height = min(frame.height, visible.height)
        let x = min(max(frame.minX, visible.minX), visible.maxX - width)
        let y = min(max(frame.minY, visible.minY), visible.maxY - height)
        return CGRect(x: x, y: y, width: width, height: height)
    }

    private static func badgeFrame(after frames: [CGRect], corner: ScreenCorner, in visible: CGRect) -> CGRect {
        guard let last = frames.last else {
            return clamp(CGRect(origin: CGPoint(x: visible.minX + margin, y: visible.minY + margin),
                                size: badgeSize), to: visible)
        }
        let x = corner.isLeft ? last.minX : last.maxX - badgeSize.width
        let y = corner.isBottom ? last.maxY + spacing / 2 : last.minY - spacing / 2 - badgeSize.height
        var badge = CGRect(origin: CGPoint(x: x, y: y), size: badgeSize)
        if !visible.contains(badge) {
            badge.origin.y = corner.isBottom ? last.maxY - badgeSize.height - padding : last.minY + padding
        }
        return clamp(badge, to: visible)
    }

    static func entryFrame(for frame: CGRect, corner: ScreenCorner) -> CGRect {
        let shift = frame.width + margin
        return frame.offsetBy(dx: corner.isLeft ? -shift : shift, dy: 0)
    }
}
