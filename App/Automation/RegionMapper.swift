import CoreGraphics
import ScreenCapKit

enum RegionMapper {
    static func globalRect(for region: Region, displayFrames: [CGRect]) -> CGRect? {
        guard displayFrames.indices.contains(region.display - 1) else { return nil }
        let frame = displayFrames[region.display - 1]
        let rect = CGRect(x: frame.minX + region.x, y: frame.minY + region.y,
                          width: region.width, height: region.height)
        guard frame.contains(rect) else { return nil }
        return rect
    }
}
