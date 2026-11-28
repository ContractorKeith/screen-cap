import Foundation
import Observation
import ScreenCapKit

struct BackgroundPreset: Codable, Equatable, Identifiable, Sendable {
    var id = UUID()
    var name: String
    var background: Document.Background
    var aspect: Double?
}

@MainActor
@Observable
final class EditorPreferences {
    static let shared = EditorPreferences()

    @ObservationIgnored private let store: any SettingsStore
    @ObservationIgnored let presetImages: BackgroundPresetImages

    var defaultTool: EditorTool { didSet { persist("defaultTool", defaultTool) } }
    var rememberLastTool: Bool { didSet { persist("rememberLastTool", rememberLastTool) } }
    var lastTool: EditorTool { didSet { persist("lastTool", lastTool) } }
    var strokeColor: RGBAColor { didSet { persist("strokeColor", strokeColor) } }
    var fillColor: RGBAColor? { didSet { persist("fillColor", fillColor) } }
    var strokeWidth: Double { didSet { persist("strokeWidth", strokeWidth) } }
    var backgroundPresets: [BackgroundPreset] {
        didSet {
            persist("backgroundPresets", backgroundPresets)
            let retained = Set(backgroundPresets.map(\.id))
            for preset in oldValue where !retained.contains(preset.id) { presetImages.remove(for: preset.id) }
        }
    }

    init(store: any SettingsStore = UserDefaultsSettingsStore(),
         presetImages: BackgroundPresetImages = BackgroundPresetImages()) {
        self.store = store
        self.presetImages = presetImages
        defaultTool = Self.load("defaultTool", store) ?? .arrow
        rememberLastTool = Self.load("rememberLastTool", store) ?? true
        lastTool = Self.load("lastTool", store) ?? .arrow
        strokeColor = Self.load("strokeColor", store) ?? .red
        fillColor = Self.load("fillColor", store) ?? nil
        strokeWidth = Self.load("strokeWidth", store) ?? 4
        backgroundPresets = Self.load("backgroundPresets", store) ?? []
    }

    func saveBackgroundPreset(name: String, snapshot: EditorSnapshot) throws {
        guard let background = snapshot.document.background else { return }
        let preset = BackgroundPreset(name: name, background: background, aspect: snapshot.backgroundAspect)
        if case let .customImage(layerName) = background.fill {
            guard let image = snapshot.layers[layerName] else { throw PresetImageError.unavailable }
            try presetImages.save(image, for: preset.id)
        }
        backgroundPresets.append(preset)
    }

    var initialTool: EditorTool {
        let tool = rememberLastTool ? lastTool : defaultTool
        return tool == .crop ? .select : tool
    }

    var toolOptions: ToolOptions {
        var options = ToolOptions()
        options.style = Annotation.Style(strokeColor: strokeColor, strokeWidth: strokeWidth, fillColor: fillColor)
        return options
    }

    private static func load<Value: Decodable>(_ key: String, _ store: any SettingsStore) -> Value? {
        guard let data = store.data(forKey: "editor.\(key)") else { return nil }
        return try? JSONDecoder().decode(Value.self, from: data)
    }

    private func persist<Value: Encodable>(_ key: String, _ value: Value) {
        store.set(try? JSONEncoder().encode(value), forKey: "editor.\(key)")
    }
}
