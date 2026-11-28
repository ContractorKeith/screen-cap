import AppKit
import ScreenCapKit
import UniformTypeIdentifiers

extension Notification.Name {
    static let openEditorImageRequested = Notification.Name("ScreenCapOpenEditorImageRequested")
    static let openEditorClipboardRequested = Notification.Name("ScreenCapOpenEditorClipboardRequested")
}

@MainActor
final class EditorCoordinator: CaptureSink {
    private let settings: AppSettings
    private let preferences: EditorPreferences
    private var windows: [EditorWindowController] = []
    private var observers: [NSObjectProtocol] = []

    init(settings: AppSettings, preferences: EditorPreferences = .shared) {
        self.settings = settings
        self.preferences = preferences
        observe()
    }

    static func install(settings: AppSettings) -> EditorCoordinator {
        EditorCoordinator(settings: settings)
    }

    func deliver(_ result: CaptureResult, action: AfterCaptureAction) async {
        open(result)
    }

    func open(_ result: CaptureResult) {
        let model = EditorDocumentModel(snapshot: EditorSnapshot(image: result.image.cgImage,
                                                                 scale: Double(result.image.scale)))
        model.filenameContext = result.context
        show(model)
    }

    func open(_ url: URL) {
        do {
            show(try EditorDocumentModel.open(url))
        } catch {
            appLog.error("Couldn't open \(url.path, privacy: .public): \(error.localizedDescription, privacy: .public)")
            HUDPanel.show(error.localizedDescription, duration: .seconds(4))
        }
    }

    func openImagePanel() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.png, .jpeg, .heic, .tiff, .image, EditorWindowController.projectType]
        panel.canChooseDirectories = true
        panel.treatsFilePackagesAsDirectories = false
        panel.message = "Choose an image or a ScreenCap project to annotate."
        NSApp.activate(ignoringOtherApps: true)
        guard panel.runModal() == .OK, let url = panel.url else { return }
        open(url)
    }

    func openClipboard() {
        guard let image = NSImage(pasteboard: .general),
              let cgImage = image.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
            NSAlert(error: EditorError.noImageOnClipboard).runModal()
            return
        }
        let scale = image.size.width > 0 ? max(1, (Double(cgImage.width) / image.size.width).rounded()) : 1
        show(EditorDocumentModel(snapshot: EditorSnapshot(image: cgImage, scale: scale)))
    }

    private lazy var quitReviewer = QuitReviewer { [unowned self] in self.windows }

    func reviewUnsavedBeforeQuit(reply: @escaping @MainActor (Bool) -> Void) -> NSApplication.TerminateReply {
        quitReviewer.start(reply: reply)
    }

    private func show(_ model: EditorDocumentModel) {
        let controller = EditorWindowController(model: model, settings: settings, preferences: preferences)
        controller.onClose = { [weak self] closed in self?.windows.removeAll { $0 === closed } }
        windows.append(controller)
        controller.show()
    }

    private func observe() {
        let center = NotificationCenter.default
        observers.append(center.addObserver(forName: .openAnnotateRequested, object: nil, queue: .main) { note in
            let result = note.userInfo?["result"] as? CaptureResult
            let url = note.userInfo?["url"] as? URL
            MainActor.assumeIsolated { [weak self] in
                if let result { self?.open(result) } else if let url { self?.open(url) }
            }
        })
        observers.append(center.addObserver(forName: .openEditorImageRequested, object: nil, queue: .main) { _ in
            MainActor.assumeIsolated { [weak self] in self?.openImagePanel() }
        })
        observers.append(center.addObserver(forName: .openEditorClipboardRequested, object: nil, queue: .main) { _ in
            MainActor.assumeIsolated { [weak self] in self?.openClipboard() }
        })
    }
}

@MainActor
enum EditorMenu {
    static var entries: [MenuEntry] {
        [
            .item(MenuAction("Open Image…") {
                NotificationCenter.default.post(name: .openEditorImageRequested, object: nil)
            }),
            .item(MenuAction("Open from Clipboard…") {
                NotificationCenter.default.post(name: .openEditorClipboardRequested, object: nil)
            })
        ]
    }
}
