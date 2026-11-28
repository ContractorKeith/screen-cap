import AppKit
import ApplicationServices
import ScreenCapKit

@MainActor
enum ScrollingPrompts {
    static let displayChangedTitle = "Display changed, capture stopped"
    static let displayChangedProblem = "The display configuration changed during the scrolling capture."

    static func showAccessibilitySheet(attachedTo panel: NSPanel?) {
        let alert = NSAlert()
        alert.messageText = "Auto-scroll needs Accessibility access"
        alert.informativeText = """
            ScreenCap scrolls the page for you by sending scroll events, which macOS allows only for apps \
            with Accessibility access. Turn on ScreenCap in System Settings → Privacy & Security → \
            Accessibility, then start a new scrolling capture. This capture continues manually: scroll the \
            region yourself.
            """
        alert.addButton(withTitle: "Open System Settings")
        alert.addButton(withTitle: "Continue Manually")
        let handle: (NSApplication.ModalResponse) -> Void = { response in
            guard response == .alertFirstButtonReturn else { return }
            let prompt = "AXTrustedCheckOptionPrompt" as CFString
            _ = AXIsProcessTrustedWithOptions([prompt: true] as CFDictionary)
            if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
                NSWorkspace.shared.open(url)
            }
        }
        if let panel {
            alert.beginSheetModal(for: panel, completionHandler: handle)
        } else {
            handle(alert.runModal())
        }
    }

    static func showGapMarked() {
        CaptureHUD.show("Gap marked in the capture",
                        detail: "Some screens didn't line up (repeating rows or a fast scroll); "
                            + "a dashed line marks each gap.")
    }

    static func showStoppedEarly(_ problem: String) {
        CaptureHUD.show("Scrolling capture stopped early",
                        detail: "\(problem) What was stitched so far was kept.")
    }

    static func showFailed(_ problem: String) {
        CaptureHUD.show("Scrolling capture failed", detail: problem)
    }

    static func showDisplayChanged(keptStitched: Bool) {
        CaptureHUD.show(displayChangedTitle,
                        detail: keptStitched ? "What was stitched before the change was kept." : nil)
    }
}
