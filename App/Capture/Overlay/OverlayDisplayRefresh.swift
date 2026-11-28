import CoreGraphics
import ScreenCapKit

struct OverlayDisplayRefresh {
    let geometry: DisplayGeometry
    let stills: [CapturedImage]
    let rect: CGRect?
    let previousRect: CGRect?

    static func stillsMatch(_ stills: [CapturedImage], _ geometry: DisplayGeometry) -> Bool {
        geometry.displays.allSatisfy { display in
            stills.contains { still in
                still.displayID == display.id && still.pointRect == display.frame
                    && CGSize(width: still.cgImage.width, height: still.cgImage.height) == display.pixelSize
            }
        }
    }

    static func make(stills: [CapturedImage], rect: CGRect?, previousRect: CGRect?,
                     geometry: DisplayGeometry) -> OverlayDisplayRefresh {
        func onScreen(_ rect: CGRect?) -> CGRect? {
            guard let rect, !rect.isEmpty else { return nil }
            let covered = geometry.slices(forGlobalPoints: rect)
                .reduce(0) { $0 + $1.pointRect.width * $1.pointRect.height }
            return covered >= rect.width * rect.height - 0.5 ? rect : nil
        }
        return OverlayDisplayRefresh(geometry: geometry, stills: stillsMatch(stills, geometry) ? stills : [],
                                     rect: onScreen(rect), previousRect: onScreen(previousRect))
    }
}
