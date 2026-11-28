import CoreGraphics
import ScreenCapKit

struct WindowPicker {
    let windows: [ShareableWindow]

    init(windows: [ShareableWindow], minimumSide: CGFloat = 40) {
        self.windows = windows.filter {
            $0.layer == 0 && $0.frame.width >= minimumSide && $0.frame.height >= minimumSide
        }
    }

    func window(at point: CGPoint) -> ShareableWindow? {
        ShareableWindow.topmost(at: point, in: windows)
    }
}
