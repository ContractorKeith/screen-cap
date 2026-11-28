import CoreGraphics

final class GrowingCanvas {
    let axis: ScrollAxis
    let breadth: Int
    let colorSpace: CGColorSpace
    let maxLength: Int
    private(set) var length = 0
    static let previewTaps = 3
    private var storage: PixelFrame?

    init(axis: ScrollAxis, breadth: Int, colorSpace: CGColorSpace?, maxLength: Int) {
        self.axis = axis
        self.breadth = breadth
        self.colorSpace = colorSpace ?? CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB()
        self.maxLength = maxLength
    }

    private var capacity: Int { storage?.length(along: axis) ?? 0 }

    func append(lines: Range<Int>, of frame: PixelFrame) {
        guard !lines.isEmpty else { return }
        reserve(length + lines.count)
        guard let storage else { return }
        frame.copyLines(lines, along: axis, to: storage, at: length)
        length += lines.count
    }

    func appendSeam(lines: Int) {
        guard lines > 0 else { return }
        reserve(length + lines)
        guard let storage else { return }
        let red = UInt32(230) | UInt32(40) << 8 | UInt32(40) << 16 | 0xff00_0000
        let white = UInt32(0xffff_ffff)
        let rowPixels = storage.bytesPerRow / 4
        let base = storage.pixels
        let dash = max(4, lines * 3)
        for line in length..<length + lines {
            for index in 0..<breadth {
                let color = (index / dash).isMultiple(of: 2) ? red : white
                switch axis {
                case .vertical: base[line * rowPixels + index] = color
                case .horizontal: base[index * rowPixels + line] = color
                }
            }
        }
        length += lines
    }

    func makeImage(appending extra: Range<Int>, of frame: PixelFrame) -> CGImage? {
        guard let output = makeBitmap(length: length + extra.count) else { return nil }
        if let storage {
            storage.copyLines(0..<length, along: axis, to: output, at: 0)
        }
        frame.copyLines(extra, along: axis, to: output, at: length)
        return output.context.makeImage()
    }

    func makePreview(appending extra: Range<Int>, of frame: PixelFrame, fitting box: CGSize) -> StitchPreview? {
        let total = length + extra.count
        let full = axis == .vertical ? CGSize(width: breadth, height: total) : CGSize(width: total, height: breadth)
        let scale = min(1, box.width / full.width, box.height / full.height)
        let size = (width: max(1, Int(full.width * scale)), height: max(1, Int(full.height * scale)))
        guard let output = PixelFrame(width: size.width, height: size.height, colorSpace: colorSpace) else {
            return nil
        }
        let outputRow = output.bytesPerRow / 4
        for row in 0..<size.height {
            let rows = Self.cell(row, of: size.height, across: Int(full.height))
            for column in 0..<size.width {
                let columns = Self.cell(column, of: size.width, across: Int(full.width))
                output.pixels[row * outputRow + column] = averagePixel(rows: rows, columns: columns,
                                                                       appending: extra, of: frame)
            }
        }
        guard let image = output.context.makeImage() else { return nil }
        return StitchPreview(image: image, pixelSize: full)
    }

    private static func cell(_ index: Int, of count: Int, across length: Int) -> Range<Int> {
        let start = index * length / count
        return start..<max(start + 1, (index + 1) * length / count)
    }

    private func averagePixel(rows: Range<Int>, columns: Range<Int>, appending extra: Range<Int>,
                              of frame: PixelFrame) -> UInt32 {
        let taps = Self.previewTaps
        let rowTaps = min(taps, rows.count), columnTaps = min(taps, columns.count)
        var evenBytes: UInt32 = 0
        var oddBytes: UInt32 = 0
        for rowTap in 0..<rowTaps {
            let row = rows.lowerBound + (2 * rowTap + 1) * rows.count / (2 * rowTaps)
            for columnTap in 0..<columnTaps {
                let column = columns.lowerBound + (2 * columnTap + 1) * columns.count / (2 * columnTaps)
                let pixel = pixel(row: row, column: column, appending: extra, of: frame)
                evenBytes += pixel & 0x00ff_00ff
                oddBytes += (pixel >> 8) & 0x00ff_00ff
            }
        }
        let count = UInt32(rowTaps * columnTaps)
        func average(_ lanes: UInt32) -> UInt32 { (lanes & 0xffff) / count | ((lanes >> 16) / count) << 16 }
        return average(evenBytes) | average(oddBytes) << 8
    }

    private func pixel(row: Int, column: Int, appending extra: Range<Int>, of frame: PixelFrame) -> UInt32 {
        let line = axis == .vertical ? row : column
        let source = line < length ? storage : frame
        let offset = line < length ? 0 : extra.lowerBound - length
        let x = axis == .vertical ? column : column + offset
        let y = axis == .vertical ? row + offset : row
        guard let source else { return 0 }
        return source.pixels[y * (source.bytesPerRow / 4) + x]
    }

    private func reserve(_ needed: Int) {
        guard needed > capacity else { return }
        let target = min(max(needed, capacity * 2, 1024), max(needed, maxLength))
        guard let grown = makeBitmap(length: target) else { return }
        if let storage {
            storage.copyLines(0..<length, along: axis, to: grown, at: 0)
        }
        storage = grown
    }

    private func makeBitmap(length: Int) -> PixelFrame? {
        axis == .vertical
            ? PixelFrame(width: breadth, height: length, colorSpace: colorSpace)
            : PixelFrame(width: length, height: breadth, colorSpace: colorSpace)
    }
}
