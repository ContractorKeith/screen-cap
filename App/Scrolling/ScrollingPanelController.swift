import AppKit
import ScreenCapKit
import SwiftUI

@MainActor
final class ScrollingPanelController {
    let model = ScrollingPanelModel()
    private let previewView = ScrollingPreviewView()
    private var panels: [NSPanel] = []
    private var keyMonitors: [Any] = []
    private(set) weak var controlPanel: NSPanel?

    var previewPixelBox: CGSize {
        let scale = previewView.window?.backingScaleFactor ?? 2
        return CGSize(width: previewView.bounds.width * scale, height: previewView.bounds.height * scale)
    }

    func show(around region: CGRect, onEscape: @escaping @MainActor () -> Void) {
        let screen = NSScreen.screens.first { $0.frame.intersects(region) }?.visibleFrame
            ?? NSScreen.main?.visibleFrame ?? region
        let layout = ScrollingPanelLayout.frames(region: region, screen: screen)

        let border = ScrollingPanel(frame: region.insetBy(dx: -3, dy: -3), titled: false)
        border.contentView = RegionBorderView()

        let control = ScrollingPanel(frame: layout.control, titled: true)
        control.contentView = NSHostingView(rootView: ScrollingControlView(model: model))

        let preview = ScrollingPanel(frame: layout.preview, titled: true)
        preview.contentView = previewView
        previewView.image = nil
        model.hint = nil
        model.capturedSize = .zero

        panels = [border, preview, control]
        controlPanel = control
        panels.forEach { $0.orderFrontRegardless() }
        installEscapeMonitors(onEscape)
    }

    func hide() {
        keyMonitors.forEach(NSEvent.removeMonitor)
        keyMonitors = []
        panels.forEach { $0.orderOut(nil) }
        panels = []
    }

    func show(preview: StitchPreview) {
        previewView.image = preview.image
        model.capturedSize = preview.pixelSize
    }

    private func installEscapeMonitors(_ onEscape: @escaping @MainActor () -> Void) {
        let escape: UInt16 = 53
        if let local = NSEvent.addLocalMonitorForEvents(matching: .keyDown, handler: { event in
            guard event.keyCode == escape else { return event }
            MainActor.assumeIsolated { onEscape() }
            return nil
        }) {
            keyMonitors.append(local)
        }
        if let global = NSEvent.addGlobalMonitorForEvents(matching: .keyDown, handler: { event in
            guard event.keyCode == escape else { return }
            MainActor.assumeIsolated { onEscape() }
        }) {
            keyMonitors.append(global)
        }
    }
}
