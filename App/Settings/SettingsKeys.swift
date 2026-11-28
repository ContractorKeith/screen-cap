import Foundation
import ScreenCapKit

enum SettingsKeys {
    static let settingsTab = "settingsTab"

    static let plain: [String] = [
        settingsTab,
        QuickAccessPreferences.showAfterCaptureKey,
        TextRecognitionPreferences.copyBarcodePayloadKey,
        EditorDocumentModel.redactionBakeConfirmedKey
    ]

    static let scrolling: [String] = [
        "scrolling.autoScroll", "scrolling.scrollStep", "scrolling.frameRate",
        "scrolling.maxLength", "scrolling.horizontal"
    ]

    static let editor: [String] = [
        "editor.defaultTool", "editor.rememberLastTool", "editor.lastTool", "editor.strokeColor",
        "editor.fillColor", "editor.strokeWidth", "editor.backgroundPresets"
    ]

    static let all = plain + scrolling + editor
}

@MainActor
enum SettingsReset {
    static func resetAll(
        settings: AppSettings,
        scrolling: ScrollingSettings = .shared,
        editor: EditorPreferences = .shared,
        defaults: UserDefaults = .standard
    ) {
        settings.resetToDefaults()
        scrolling.autoScroll = ScrollingSettings.Defaults.autoScroll
        scrolling.scrollStep = ScrollingSettings.Defaults.scrollStep
        scrolling.frameRate = ScrollingSettings.Defaults.frameRate
        scrolling.maxLength = ScrollingSettings.Defaults.maxLength
        scrolling.horizontal = ScrollingSettings.Defaults.horizontal

        let fresh = EditorPreferences(store: InMemorySettingsStore())
        editor.defaultTool = fresh.defaultTool
        editor.rememberLastTool = fresh.rememberLastTool
        editor.lastTool = fresh.lastTool
        editor.strokeColor = fresh.strokeColor
        editor.fillColor = fresh.fillColor
        editor.strokeWidth = fresh.strokeWidth
        editor.backgroundPresets = fresh.backgroundPresets

        SettingsKeys.all.forEach(defaults.removeObject(forKey:))
    }
}
