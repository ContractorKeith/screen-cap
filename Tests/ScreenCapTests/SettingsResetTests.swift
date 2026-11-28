import AppKit
import CoreGraphics
import Foundation
@testable import ScreenCap
import ScreenCapKit
import ScreenCapTestSupport
import Testing

@Suite("Settings navigation and reset")
@MainActor
struct SettingsResetTests {
    @Test func everySettingsTabHasAURLSpelling() {
        #expect(AutomationCommand.SettingsTab.allCases.map(\.rawValue) == [
            "general", "shortcuts", "quickaccess", "screenshots", "scrolling", "text",
            "annotate", "wallpaper", "advanced", "about"
        ])
    }

    @Test func invalidPersistedTabFallsBackToGeneral() throws {
        let defaults = try TemporaryDefaults()
        defer { defaults.remove() }
        defaults.store.set("history", forKey: SettingsNavigation.defaultsKey)
        #expect(SettingsNavigation(defaults: defaults.store).tab == .general)
        defaults.store.removeObject(forKey: SettingsNavigation.defaultsKey)
        #expect(SettingsNavigation(defaults: defaults.store).tab == .general)
    }

    @Test func selectedTabPersists() throws {
        let defaults = try TemporaryDefaults()
        defer { defaults.remove() }
        SettingsNavigation(defaults: defaults.store).tab = .scrolling
        #expect(defaults.store.string(forKey: SettingsNavigation.defaultsKey) == "scrolling")
        #expect(SettingsNavigation(defaults: defaults.store).tab == .scrolling)
    }

    @Test func resetClearsTheRedactionBakeConfirmation() throws {
        let defaults = try TemporaryDefaults()
        defer { defaults.remove() }
        defaults.store.set(true, forKey: EditorDocumentModel.redactionBakeConfirmedKey)
        let settings = AppSettings(store: InMemorySettingsStore())
        SettingsReset.resetAll(settings: settings, editor: EditorPreferences(store: InMemorySettingsStore()),
                               defaults: defaults.store)
        #expect(!defaults.store.bool(forKey: EditorDocumentModel.redactionBakeConfirmedKey))
        #expect(SettingsKeys.plain.contains(EditorDocumentModel.redactionBakeConfirmedKey))
    }

    @Test func settingsWindowOpensTheAdvancedPaneWithItsHistoryStore() throws {
        _ = NSApplication.shared
        let defaults = try TemporaryDefaults()
        let folder = FileManager.default.temporaryDirectory
            .appendingPathComponent("screencap-tests-settings-\(UUID().uuidString)", isDirectory: true)
        defer {
            defaults.remove()
            try? FileManager.default.removeItem(at: folder)
        }
        let history = try HistoryStore(directory: folder, retentionDays: nil)
        let controller = SettingsWindowController(
            settings: AppSettings(store: InMemorySettingsStore()), history: history,
            updater: UpdaterController(info: [:]), navigation: SettingsNavigation(defaults: defaults.store)
        )
        controller.show(tab: .advanced)
        defer { controller.window?.close() }
        #expect(controller.history?.directory == folder)
        #expect(controller.navigation.tab == .advanced)
        #expect(controller.window?.isVisible == true)
    }

    @Test func resetReturnsEveryPaneToDefaults() throws {
        let defaults = try TemporaryDefaults()
        defer { defaults.remove() }
        let settings = AppSettings(store: UserDefaultsSettingsStore(suiteName: defaults.name))
        let scrolling = ScrollingSettings(defaults: defaults.store)
        let editor = EditorPreferences(store: UserDefaultsSettingsStore(suiteName: defaults.name))
        let navigation = SettingsNavigation(defaults: defaults.store)

        settings.filenameTemplate = "custom"
        settings.ocrKeepLineBreaks = false
        settings.historyRetentionDays = 7
        scrolling.autoScroll = true
        scrolling.scrollStep = 300
        scrolling.frameRate = 30
        scrolling.maxLength = 5_000
        scrolling.horizontal = true
        editor.defaultTool = .text
        editor.rememberLastTool = false
        editor.lastTool = .rectangle
        editor.strokeColor = .black
        editor.fillColor = .white
        editor.strokeWidth = 12
        let background = Document.Background(fill: .solid(color: .white))
        editor.backgroundPresets = [BackgroundPreset(name: "P", background: background, aspect: 1)]
        navigation.tab = .advanced
        defaults.store.set(false, forKey: QuickAccessPreferences.showAfterCaptureKey)
        defaults.store.set(false, forKey: TextRecognitionPreferences.copyBarcodePayloadKey)

        let written = Set(defaults.store.persistentDomain(forName: defaults.name)?.keys.map { $0 } ?? [])
        let appKeys = written.subtracting(AppSettings.Key.allCases.map(\.rawValue))
        #expect(appKeys.subtracting(SettingsKeys.all).isEmpty, "Missing from SettingsKeys: \(appKeys)")

        SettingsReset.resetAll(settings: settings, scrolling: scrolling, editor: editor, defaults: defaults.store)

        #expect(settings.filenameTemplate == AppSettings.Defaults.filenameTemplate)
        #expect(settings.ocrKeepLineBreaks)
        #expect(settings.historyRetentionDays == 7)
        expectDefaults(scrolling)
        expectDefaults(editor)
        let stored = defaults.store.persistentDomain(forName: defaults.name) ?? [:]
        #expect(SettingsKeys.all.allSatisfy { stored[$0] == nil })
        expectDefaults(ScrollingSettings(defaults: defaults.store))
        expectDefaults(EditorPreferences(store: UserDefaultsSettingsStore(suiteName: defaults.name)))
        #expect(SettingsNavigation(defaults: defaults.store).tab == .general)
    }

    @Test func resetKeepsCapturesOlderThanTheDefaultRetention() async throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("ScreenCapResetTests-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let sixtyDaysAgo = Date().addingTimeInterval(-60 * 86_400)
        let old = try await HistoryStore(directory: directory, retentionDays: nil, now: { sixtyDaysAgo })
            .add(image: Self.image(), kind: .area)
        let store = try HistoryStore(directory: directory, retentionDays: 90)
        let settings = AppSettings(store: InMemorySettingsStore())
        settings.historyRetentionDays = 90
        let retention = HistoryRetention(store: store, settings: settings)
        retention.start()
        defer { retention.stop() }

        let defaults = try TemporaryDefaults()
        defer { defaults.remove() }
        SettingsReset.resetAll(settings: settings, scrolling: ScrollingSettings(defaults: defaults.store),
                               editor: EditorPreferences(store: InMemorySettingsStore()), defaults: defaults.store)
        await Task.yield()
        await retention.settled()
        retention.purge()
        await retention.settled()

        #expect(settings.historyRetentionDays == 90)
        #expect(await store.record(id: old.id) != nil)
        #expect(FileManager.default.fileExists(atPath: old.fileURL.path))
    }

    private static func image() -> CGImage {
        let context = CGContext(
            data: nil, width: 8, height: 8, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        )!
        context.setFillColor(red: 1, green: 0, blue: 0, alpha: 1)
        context.fill(CGRect(x: 0, y: 0, width: 8, height: 8))
        return context.makeImage()!
    }

    private func expectDefaults(_ scrolling: ScrollingSettings) {
        #expect(scrolling.autoScroll == ScrollingSettings.Defaults.autoScroll)
        #expect(scrolling.scrollStep == ScrollingSettings.Defaults.scrollStep)
        #expect(scrolling.frameRate == ScrollingSettings.Defaults.frameRate)
        #expect(scrolling.maxLength == ScrollingSettings.Defaults.maxLength)
        #expect(scrolling.horizontal == ScrollingSettings.Defaults.horizontal)
    }

    private func expectDefaults(_ editor: EditorPreferences) {
        let fresh = EditorPreferences(store: InMemorySettingsStore())
        #expect(editor.defaultTool == fresh.defaultTool)
        #expect(editor.rememberLastTool == fresh.rememberLastTool)
        #expect(editor.lastTool == fresh.lastTool)
        #expect(editor.strokeColor == fresh.strokeColor)
        #expect(editor.fillColor == fresh.fillColor)
        #expect(editor.strokeWidth == fresh.strokeWidth)
        #expect(editor.backgroundPresets == fresh.backgroundPresets)
    }
}
