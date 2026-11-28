import CoreGraphics

public struct FixedEdges: Equatable, Sendable {
    public var leading: Int
    public var trailing: Int

    public init(leading: Int = 0, trailing: Int = 0) {
        self.leading = leading
        self.trailing = trailing
    }

    public static let none = FixedEdges()
}

public enum FixedEdgeDetector {
    public static func detect(frames: [CGImage], axis: ScrollAxis) -> FixedEdges {
        guard let first = frames.first,
              frames.allSatisfy({ $0.width == first.width && $0.height == first.height }) else { return .none }
        let space = PixelFrame.workingSpace(for: first)
        let hashes = frames.compactMap { PixelFrame(image: $0, colorSpace: space)?.lineHashes(along: axis) }
        guard hashes.count == frames.count else { return .none }
        return detect(lineHashes: hashes)
    }

    static func detect(lineHashes frames: [[LineHash]]) -> FixedEdges {
        guard frames.count >= 2, let first = frames.first, !first.isEmpty else { return .none }
        let count = first.count
        guard frames.allSatisfy({ $0.count == count }) else { return .none }
        func isFixed(_ line: Int) -> Bool { frames.allSatisfy { $0[line] == first[line] } }

        var leading = 0
        while leading < count, isFixed(leading) { leading += 1 }
        if leading == count { return .none }
        var trailing = 0
        while trailing < count - leading, isFixed(count - 1 - trailing) { trailing += 1 }
        return FixedEdges(leading: leading, trailing: trailing)
    }
}
