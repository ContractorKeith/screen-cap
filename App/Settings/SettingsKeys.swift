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

    static let editor: [String] = [
        "editor.defaultTool", "editor.rememberLastTool", "editor.lastTool", "editor.strokeColor",
        "editor.fillColor", "editor.strokeWidth", "editor.backgroundPresets"
    ]

    static let all = plain + editor
}

@MainActor
enum SettingsReset {
    static func resetAll(
        settings: AppSettings,
        editor: EditorPreferences = .shared,
        defaults: UserDefaults = .standard
    ) {
        settings.resetToDefaults()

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
