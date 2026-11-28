import CoreGraphics

public enum ScrollAxis: String, Sendable, Codable, CaseIterable {
    case vertical
    case horizontal
}

struct LineHash: Equatable {
    let value: UInt64
    let isInformative: Bool
}

final class PixelFrame {
    let context: CGContext
    let width: Int
    let height: Int

    init?(width: Int, height: Int, colorSpace: CGColorSpace) {
        guard width > 0, height > 0, let context = CGContext(
            data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
            space: colorSpace, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ), context.data != nil else { return nil }
        self.context = context
        self.width = width
        self.height = height
    }

    convenience init?(image: CGImage, colorSpace: CGColorSpace? = nil) {
        let space = colorSpace ?? PixelFrame.workingSpace(for: image)
        self.init(width: image.width, height: image.height, colorSpace: space)
        context.interpolationQuality = .none
        context.setBlendMode(.copy)
        context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
    }

    static func workingSpace(for image: CGImage) -> CGColorSpace {
        if let space = image.colorSpace, space.model == .rgb { return space }
        return CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB()
    }

    var bytesPerRow: Int { context.bytesPerRow }

    var pixels: UnsafeMutablePointer<UInt32> {
        context.data!.assumingMemoryBound(to: UInt32.self) // swiftlint:disable:this force_unwrapping
    }

    func length(along axis: ScrollAxis) -> Int { axis == .vertical ? height : width }

    func breadth(along axis: ScrollAxis) -> Int { axis == .vertical ? width : height }

    func lineHashes(along axis: ScrollAxis) -> [LineHash] {
        let count = length(along: axis)
        let breadth = breadth(along: axis)
        let step = max(1, breadth / 512)
        let rowPixels = bytesPerRow / 4
        let base = pixels
        return (0..<count).map { line in
            var hash: UInt64 = 0xcbf2_9ce4_8422_2325
            var first: UInt32?
            var uniform = true
            for index in stride(from: 0, to: breadth, by: step) {
                let pixel = axis == .vertical ? base[line * rowPixels + index] : base[index * rowPixels + line]
                if let first, first != pixel { uniform = false } else if first == nil { first = pixel }
                hash = (hash ^ UInt64(pixel)) &* 0x0000_0100_0000_01b3
            }
            return LineHash(value: hash, isInformative: !uniform)
        }
    }
}

extension PixelFrame {
    func copyLines(_ lines: Range<Int>, along axis: ScrollAxis, to destination: PixelFrame, at start: Int) {
        guard !lines.isEmpty else { return }
        let breadth = breadth(along: axis)
        let sourceRow = bytesPerRow / 4
        let destinationRow = destination.bytesPerRow / 4
        let source = pixels
        let target = destination.pixels
        switch axis {
        case .vertical:
            for offset in 0..<lines.count {
                (target + (start + offset) * destinationRow)
                    .update(from: source + (lines.lowerBound + offset) * sourceRow, count: breadth)
            }
        case .horizontal:
            for row in 0..<breadth {
                (target + row * destinationRow + start)
                    .update(from: source + row * sourceRow + lines.lowerBound, count: lines.count)
            }
        }
    }
}

struct LineProfiles {
    let count: Int
    let bins: Int
    let sums: [Int32]
    let totals: [Int32]
    let informative: [Bool]
    let tolerance: Int32

    static let maxBins = 32
    static let maxRepresentatives = 16
    static let maxSamples = 256
    static let contrast = 24

    func matches(_ line: Int, _ other: LineProfiles, _ otherLine: Int) -> Bool {
        distance(line, other, otherLine) != nil
    }

    func distance(_ line: Int, _ other: LineProfiles, _ otherLine: Int) -> Int32? {
        sums.withUnsafeBufferPointer { mine in
            other.sums.withUnsafeBufferPointer { theirs in
                let one = mine.baseAddress! + line * bins // swiftlint:disable:this force_unwrapping
                let two = theirs.baseAddress! + otherLine * bins // swiftlint:disable:this force_unwrapping
                var total: Int32 = 0
                for bin in 0..<bins {
                    let difference = abs(one[bin] - two[bin])
                    if difference > tolerance { return nil }
                    total += difference
                }
                return total
            }
        }
    }

    static func classify(_ one: LineProfiles, _ other: LineProfiles) -> ([LineHash], [LineHash]) {
        guard one.bins == other.bins else { return ([], []) }
        var representatives: [(profiles: LineProfiles, line: Int)] = []
        var parent: [Int] = []
        var buckets: [Int32: [Int]] = [:]
        let bucketSize = max(1, one.tolerance * Int32(one.bins))
        func root(_ index: Int) -> Int {
            var index = index
            while parent[index] != index {
                parent[index] = parent[parent[index]]
                index = parent[index]
            }
            return index
        }
        var members: [Int: Int] = [:]
        func classOf(_ profiles: LineProfiles, _ line: Int) -> Int {
            let key = profiles.totals[line] / bucketSize
            var joined: Int?
            var exact = false
            for bucket in key - 1...key + 1 {
                for index in buckets[bucket, default: []] {
                    let rep = representatives[index]
                    guard let distance = profiles.distance(line, rep.profiles, rep.line) else { continue }
                    exact = exact || distance == 0
                    let found = root(index)
                    if let current = joined, current != found {
                        parent[found] = current
                        members[current, default: 1] += members[found] ?? 1
                    } else {
                        joined = found
                    }
                }
            }
            if let joined, exact || members[joined, default: 1] >= Self.maxRepresentatives { return joined }
            representatives.append((profiles, line))
            let index = representatives.count - 1
            parent.append(joined ?? index)
            buckets[key, default: []].append(index)
            if let joined { members[joined, default: 1] += 1 }
            return joined ?? index
        }
        let first = (0..<one.count).map { classOf(one, $0) }
        let second = (0..<other.count).map { classOf(other, $0) }
        func hashes(_ classes: [Int], _ profiles: LineProfiles) -> [LineHash] {
            classes.indices.map { LineHash(value: UInt64(root(classes[$0])), isInformative: profiles.informative[$0]) }
        }
        return (hashes(first, one), hashes(second, other))
    }
}

extension PixelFrame {
    func lineProfiles(along axis: ScrollAxis, trailingMargin: Int = 0) -> LineProfiles {
        let count = length(along: axis)
        let full = breadth(along: axis)
        let breadth = trailingMargin > 0 && full > 4 * trailingMargin ? full - trailingMargin : full
        let stride = max(1, breadth / LineProfiles.maxSamples)
        let samples = (breadth + stride - 1) / stride
        let bins = max(1, min(LineProfiles.maxBins, samples))
        let perBin = (samples + bins - 1) / bins
        let rowPixels = bytesPerRow / 4
        let base = pixels
        var sums = [Int32](repeating: 0, count: count * bins)
        var totals = [Int32](repeating: 0, count: count)
        var informative = [Bool](repeating: false, count: count)
        sums.withUnsafeMutableBufferPointer { sums in
            for line in 0..<count {
                var low = Int32.max
                var high = Int32.min
                var total: Int32 = 0
                let bin = sums.baseAddress! + line * bins // swiftlint:disable:this force_unwrapping
                for sample in 0..<samples {
                    let index = sample * stride
                    let pixel = axis == .vertical ? base[line * rowPixels + index] : base[index * rowPixels + line]
                    let value = (Int32(pixel & 0xff) + 2 * Int32((pixel >> 8) & 0xff) + Int32((pixel >> 16) & 0xff)) / 4
                    bin[sample / perBin] += value
                    total += value
                    low = min(low, value)
                    high = max(high, value)
                }
                totals[line] = total
                informative[line] = high - low > Int32(LineProfiles.contrast)
            }
        }
        return LineProfiles(count: count, bins: bins, sums: sums, totals: totals, informative: informative,
                            tolerance: Int32(2 * perBin + 4))
    }
}
