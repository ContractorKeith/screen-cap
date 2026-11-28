import AppKit
import Observation
import ScreenCapKit
import SwiftUI

@MainActor
@Observable
final class ScrollingPanelModel {
    var phase = ScrollingSession.Phase.idle
    var autoScroll = false
    var horizontal = false
    var capturedSize = CGSize.zero
    var hint: String?

    static let gapHint = "Scrolled too fast: a gap is marked. Scroll slower."
    static let heldHint = "Scrolled too fast to line up. Slow down, or a gap will be marked."
    static let repeatHint = "Repeating rows can't be lined up here; a gap may be marked."

    @ObservationIgnored var onStart: () -> Void = {}
    @ObservationIgnored var onStop: () -> Void = {}
    @ObservationIgnored var onCancel: () -> Void = {}
    @ObservationIgnored var onAutoScroll: (Bool) -> Void = { _ in }
    @ObservationIgnored var onHorizontal: (Bool) -> Void = { _ in }

    var readout: String {
        guard capturedSize.width > 0 else { return phase == .selecting ? "Ready" : "Waiting for frames…" }
        return "\(Int(capturedSize.width).formatted()) × \(Int(capturedSize.height).formatted()) px"
    }
}

struct ScrollingControlView: View {
    @Bindable var model: ScrollingPanelModel

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Scrolling Capture").font(.headline)
            Toggle("Auto-scroll", isOn: Binding(get: { model.autoScroll }, set: { model.onAutoScroll($0) }))
                .disabled(model.phase == .finishing)
            Toggle("Horizontal", isOn: Binding(get: { model.horizontal }, set: { model.onHorizontal($0) }))
                .disabled(model.phase != .selecting)
            if let hint = model.hint {
                Text(hint)
                    .font(.caption)
                    .foregroundStyle(.orange)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                Text(model.readout)
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            HStack {
                Button("Cancel", role: .cancel) { model.onCancel() }
                Spacer()
                if model.phase == .selecting {
                    Button("Start") { model.onStart() }.keyboardShortcut(.defaultAction)
                } else {
                    Button("Stop") { model.onStop() }
                        .keyboardShortcut(.defaultAction)
                        .disabled(model.phase == .finishing)
                }
            }
        }
        .toggleStyle(.switch)
        .controlSize(.small)
        .padding(12)
        .frame(width: ScrollingPanelLayout.columnWidth)
    }
}

final class ScrollingPreviewView: NSView {
    var image: CGImage? { didSet { needsDisplay = true } }

    override func draw(_ dirtyRect: NSRect) {
        NSColor.windowBackgroundColor.setFill()
        bounds.fill()
        guard let image, let context = NSGraphicsContext.current?.cgContext else { return }
        let box = bounds.insetBy(dx: 6, dy: 6)
        let target = PreviewFit.rect(for: CGSize(width: image.width, height: image.height), in: box)
        context.interpolationQuality = .medium
        context.draw(image, in: target)
        NSColor.separatorColor.setStroke()
        NSBezierPath(rect: target.insetBy(dx: -0.5, dy: -0.5)).stroke()
    }
}

final class RegionBorderView: NSView {
    override func draw(_ dirtyRect: NSRect) {
        let path = NSBezierPath(rect: bounds.insetBy(dx: 1.5, dy: 1.5))
        path.lineWidth = 2
        path.setLineDash([6, 4], count: 2, phase: 0)
        NSColor.systemBlue.setStroke()
        path.stroke()
    }
}

final class ScrollingPanel: NSPanel {
    init(frame: CGRect, titled: Bool) {
        let style: NSWindow.StyleMask = titled
            ? [.titled, .utilityWindow, .nonactivatingPanel, .fullSizeContentView]
            : [.borderless, .nonactivatingPanel]
        super.init(contentRect: frame, styleMask: style, backing: .buffered, defer: false)
        level = .statusBar
        isReleasedWhenClosed = false
        hidesOnDeactivate = false
        isFloatingPanel = true
        animationBehavior = .none
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
        if titled {
            titleVisibility = .hidden
            titlebarAppearsTransparent = true
            isMovableByWindowBackground = true
        } else {
            isOpaque = false
            backgroundColor = .clear
            hasShadow = false
            ignoresMouseEvents = true
        }
        setFrame(frame, display: false)
    }

    override var canBecomeKey: Bool { styleMask.contains(.titled) }
    override var canBecomeMain: Bool { false }
}

enum ScrollingPanelLayout {
    static let columnWidth: CGFloat = 220
    static let controlHeight: CGFloat = 170
    static let gap: CGFloat = 10

    static func frames(region: CGRect, screen: CGRect) -> (control: CGRect, preview: CGRect) {
        let width = columnWidth
        let x: CGFloat
        if region.maxX + gap + width <= screen.maxX {
            x = region.maxX + gap
        } else if region.minX - gap - width >= screen.minX {
            x = region.minX - gap - width
        } else {
            x = max(screen.minX, region.maxX - width - gap)
        }
        let top = min(region.maxY, screen.maxY)
        let control = CGRect(x: x, y: top - controlHeight, width: width, height: controlHeight)
        let bottom = max(region.minY, screen.minY)
        let previewHeight = max(120, control.minY - gap - bottom)
        let preview = CGRect(x: x, y: max(screen.minY, control.minY - gap - previewHeight),
                             width: width, height: previewHeight)
        return (control, preview)
    }
}
