import CoreGraphics
import Foundation
import Observation

@MainActor
@Observable
public final class AppSettings {
    public enum Key: String, CaseIterable, Sendable {
        case saveFolder, filenameTemplate, imageFormat, retinaScale, jpegQuality, copyMode
        case afterCaptureActions, freezeScreen, showCrosshair, showMagnifier, quickAccess
        case hideDesktopIcons, launchAtLogin, lastCaptureRect, colorPalette
        case ocrKeepLineBreaks, ocrLanguages
        case windowShadow, fullscreenAllDisplays, selfTimerSeconds
        case wallpaper, historyRetentionDays, windowBackground
        case scrollingAutoScroll = "scrolling.autoScroll"
        case scrollingStep = "scrolling.scrollStep"
        case scrollingFrameRate = "scrolling.frameRate"
        case scrollingMaxLength = "scrolling.maxLength"
        case scrollingHorizontal = "scrolling.horizontal"
    }

    public enum Defaults {
        public static let saveFolder = URL.desktopDirectory
        public static let filenameTemplate = "ScreenCap {date} at {time}"
        public static let imageFormat = ImageFormat.png
        public static let retinaScale = RetinaScale.retina
        public static let jpegQuality = 0.9
        public static let copyMode = CopyMode.image
        public static let afterCaptureAction = AfterCaptureAction.overlay
        public static let quickAccess = QuickAccessOptions()
        public static let colorPalette: [RGBAColor] = [
            RGBAColor(red: 0.96, green: 0.26, blue: 0.21),
            RGBAColor(red: 1.00, green: 0.76, blue: 0.03),
            RGBAColor(red: 0.30, green: 0.69, blue: 0.31),
            RGBAColor(red: 0.13, green: 0.59, blue: 0.95),
            RGBAColor(red: 0.61, green: 0.15, blue: 0.69),
            RGBAColor(red: 0, green: 0, blue: 0),
            RGBAColor(red: 1, green: 1, blue: 1)
        ]
        public static let ocrLanguages = ["en-US"]
        public static let selfTimerSeconds = 5
        public static let selfTimerChoices = [3, 5, 10]
        public static let wallpaper = WallpaperOptions()
        public static let historyRetentionDays = HistoryStore.defaultRetentionDays
        public static let scrollingAutoScroll = false
        public static let scrollingStep = 120
        public static let scrollingFrameRate = 12
        public static let scrollingMaxLength = 20_000
        public static let scrollingHorizontal = false
        public static let scrollingStepChoices = [60, 120, 200, 300]
        public static let scrollingFrameRateChoices = [6, 12, 20, 30]
        public static let scrollingMaxLengthChoices = [5_000, 10_000, 20_000, 40_000]
    }

    @ObservationIgnored private let store: any SettingsStore

    public var saveFolder: URL { didSet { persist(.saveFolder, saveFolder) } }
    public var filenameTemplate: String { didSet { persist(.filenameTemplate, filenameTemplate) } }
    public var imageFormat: ImageFormat { didSet { persist(.imageFormat, imageFormat) } }
    public var retinaScale: RetinaScale { didSet { persist(.retinaScale, retinaScale) } }
    public var jpegQuality: Double { didSet { persist(.jpegQuality, jpegQuality) } }
    public var copyMode: CopyMode { didSet { persist(.copyMode, copyMode) } }
    public var afterCaptureActions: [CaptureShortcut: AfterCaptureAction] {
        didSet { persist(.afterCaptureActions, afterCaptureActions) }
    }
    public var freezeScreen: Bool { didSet { persist(.freezeScreen, freezeScreen) } }
    public var showCrosshair: Bool { didSet { persist(.showCrosshair, showCrosshair) } }
    public var showMagnifier: Bool { didSet { persist(.showMagnifier, showMagnifier) } }
    public var quickAccess: QuickAccessOptions { didSet { persist(.quickAccess, quickAccess) } }
    public var hideDesktopIcons: Bool { didSet { persist(.hideDesktopIcons, hideDesktopIcons) } }
    public var launchAtLogin: Bool { didSet { persist(.launchAtLogin, launchAtLogin) } }
    public var lastCaptureRect: CGRect? { didSet { persist(.lastCaptureRect, lastCaptureRect) } }
    public var colorPalette: [RGBAColor] { didSet { persist(.colorPalette, colorPalette) } }
    public var ocrKeepLineBreaks: Bool { didSet { persist(.ocrKeepLineBreaks, ocrKeepLineBreaks) } }
    public var ocrLanguages: [String] { didSet { persist(.ocrLanguages, ocrLanguages) } }
    public var windowShadow: Bool { didSet { persist(.windowShadow, windowShadow) } }
    public var fullscreenAllDisplays: Bool { didSet { persist(.fullscreenAllDisplays, fullscreenAllDisplays) } }
    public var selfTimerSeconds: Int { didSet { persist(.selfTimerSeconds, selfTimerSeconds) } }
    public var wallpaper: WallpaperOptions { didSet { persist(.wallpaper, wallpaper) } }
    public var windowBackground: Bool { didSet { persist(.windowBackground, windowBackground) } }
    public var historyRetentionDays: Int { didSet { persist(.historyRetentionDays, historyRetentionDays) } }
    public var scrollingAutoScroll: Bool { didSet { persist(.scrollingAutoScroll, scrollingAutoScroll) } }
    public var scrollingStep: Int { didSet { persist(.scrollingStep, scrollingStep) } }
    public var scrollingFrameRate: Int { didSet { persist(.scrollingFrameRate, scrollingFrameRate) } }
    public var scrollingMaxLength: Int { didSet { persist(.scrollingMaxLength, scrollingMaxLength) } }
    public var scrollingHorizontal: Bool { didSet { persist(.scrollingHorizontal, scrollingHorizontal) } }

    public init(store: any SettingsStore = UserDefaultsSettingsStore()) {
        self.store = store
        saveFolder = Self.load(.saveFolder, from: store) ?? Defaults.saveFolder
        filenameTemplate = Self.load(.filenameTemplate, from: store) ?? Defaults.filenameTemplate
        imageFormat = Self.load(.imageFormat, from: store) ?? Defaults.imageFormat
        retinaScale = Self.load(.retinaScale, from: store) ?? Defaults.retinaScale
        jpegQuality = Self.load(.jpegQuality, from: store) ?? Defaults.jpegQuality
        copyMode = Self.load(.copyMode, from: store) ?? Defaults.copyMode
        afterCaptureActions = Self.load(.afterCaptureActions, from: store) ?? [:]
        freezeScreen = Self.load(.freezeScreen, from: store) ?? true
        showCrosshair = Self.load(.showCrosshair, from: store) ?? true
        showMagnifier = Self.load(.showMagnifier, from: store) ?? true
        quickAccess = Self.load(.quickAccess, from: store) ?? Defaults.quickAccess
        hideDesktopIcons = Self.load(.hideDesktopIcons, from: store) ?? false
        launchAtLogin = Self.load(.launchAtLogin, from: store) ?? false
        lastCaptureRect = Self.load(.lastCaptureRect, from: store) ?? nil
        colorPalette = Self.load(.colorPalette, from: store) ?? Defaults.colorPalette
        ocrKeepLineBreaks = Self.load(.ocrKeepLineBreaks, from: store) ?? true
        ocrLanguages = Self.load(.ocrLanguages, from: store) ?? Defaults.ocrLanguages
        windowShadow = Self.load(.windowShadow, from: store) ?? true
        fullscreenAllDisplays = Self.load(.fullscreenAllDisplays, from: store) ?? false
        selfTimerSeconds = Self.load(.selfTimerSeconds, from: store) ?? Defaults.selfTimerSeconds
        wallpaper = Self.load(.wallpaper, from: store) ?? Defaults.wallpaper
        windowBackground = Self.load(.windowBackground, from: store) ?? false
        historyRetentionDays = Self.load(.historyRetentionDays, from: store) ?? Defaults.historyRetentionDays
        scrollingAutoScroll = Self.load(.scrollingAutoScroll, from: store) ?? Defaults.scrollingAutoScroll
        scrollingStep = Self.loadPositive(.scrollingStep, from: store) ?? Defaults.scrollingStep
        scrollingFrameRate = Self.loadPositive(.scrollingFrameRate, from: store) ?? Defaults.scrollingFrameRate
        scrollingMaxLength = Self.loadPositive(.scrollingMaxLength, from: store) ?? Defaults.scrollingMaxLength
        scrollingHorizontal = Self.load(.scrollingHorizontal, from: store) ?? Defaults.scrollingHorizontal
    }

    public var scrollingFrameInterval: Duration {
        .milliseconds(1000 / max(1, min(scrollingFrameRate, 60)))
    }

    public func afterCaptureAction(for shortcut: CaptureShortcut) -> AfterCaptureAction {
        afterCaptureActions[shortcut] ?? Defaults.afterCaptureAction
    }

    public func setAfterCaptureAction(_ action: AfterCaptureAction, for shortcut: CaptureShortcut) {
        afterCaptureActions[shortcut] = action
    }

    public var saveOptions: SaveOptions {
        SaveOptions(
            format: imageFormat,
            scale: retinaScale,
            jpegQuality: jpegQuality,
            folder: saveFolder,
            filenameTemplate: filenameTemplate
        )
    }

    public func resetToDefaults() {
        let fresh = AppSettings(store: InMemorySettingsStore())
        saveFolder = fresh.saveFolder
        filenameTemplate = fresh.filenameTemplate
        imageFormat = fresh.imageFormat
        retinaScale = fresh.retinaScale
        jpegQuality = fresh.jpegQuality
        copyMode = fresh.copyMode
        afterCaptureActions = fresh.afterCaptureActions
        freezeScreen = fresh.freezeScreen
        showCrosshair = fresh.showCrosshair
        showMagnifier = fresh.showMagnifier
        quickAccess = fresh.quickAccess
        hideDesktopIcons = fresh.hideDesktopIcons
        lastCaptureRect = fresh.lastCaptureRect
        colorPalette = fresh.colorPalette
        ocrKeepLineBreaks = fresh.ocrKeepLineBreaks
        ocrLanguages = fresh.ocrLanguages
        windowShadow = fresh.windowShadow
        fullscreenAllDisplays = fresh.fullscreenAllDisplays
        selfTimerSeconds = fresh.selfTimerSeconds
        wallpaper = fresh.wallpaper
        windowBackground = fresh.windowBackground
        scrollingAutoScroll = fresh.scrollingAutoScroll
        scrollingStep = fresh.scrollingStep
        scrollingFrameRate = fresh.scrollingFrameRate
        scrollingMaxLength = fresh.scrollingMaxLength
        scrollingHorizontal = fresh.scrollingHorizontal
    }

    private static func load<Value: Decodable>(_ key: Key, from store: any SettingsStore) -> Value? {
        guard let data = store.data(forKey: key.rawValue) else { return nil }
        return try? JSONDecoder().decode(Value.self, from: data)
    }

    private static func loadPositive(_ key: Key, from store: any SettingsStore) -> Int? {
        let value: Int? = load(key, from: store)
        return value.flatMap { $0 > 0 ? $0 : nil }
    }

    private func persist<Value: Encodable>(_ key: Key, _ value: Value) {
        store.set(try? JSONEncoder().encode(value), forKey: key.rawValue)
    }
}
