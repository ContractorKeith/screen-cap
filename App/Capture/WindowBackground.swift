import AppKit
import ScreenCapKit

enum WindowBackground {
    @MainActor
    static func apply(_ options: WallpaperOptions, to image: CapturedImage, around frame: CGRect) async
        -> CapturedImage {
        let wallpaper = wallpaperURL(options, near: frame)
        do {
            return try await Task.detached(priority: .userInitiated) {
                try composite(image, options: options, wallpaper: wallpaper.flatMap(loadImage))
            }.value
        } catch {
            appLog.error("Window background failed: \(error.localizedDescription, privacy: .public)")
            return image
        }
    }

    static func composite(_ image: CapturedImage, options: WallpaperOptions, wallpaper: CGImage?) throws
        -> CapturedImage {
        var background = options.background(hasImage: wallpaper != nil)
        background.padding = (background.padding * Double(image.scale)).rounded()
        background.cornerRadius = 0
        background.shadow = nil
        let layers = wallpaper.map { [WallpaperOptions.imageLayerName: $0] } ?? [:]
        let output = try BackgroundCompositor.render(image.cgImage, background: background, layers: layers)
        let pad = CGFloat(background.padding) / image.scale
        return CapturedImage(cgImage: output, scale: image.scale,
                             pointRect: image.pointRect.insetBy(dx: -pad, dy: -pad), displayID: image.displayID)
    }

    @MainActor
    static func wallpaperURL(_ options: WallpaperOptions, near frame: CGRect) -> URL? {
        switch options.style {
        case .solid, .gradient:
            return nil
        case .image:
            return options.imageURL
        case .desktop:
            let screen = NSScreen.screens.max {
                area($0.frame.intersection(frame)) < area($1.frame.intersection(frame))
            }
            return (screen ?? NSScreen.main).flatMap { NSWorkspace.shared.desktopImageURL(for: $0) }
        }
    }

    private static func area(_ rect: CGRect) -> CGFloat {
        rect.isNull ? 0 : rect.width * rect.height
    }

    private static func loadImage(_ url: URL) -> CGImage? {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        return CGImageSourceCreateImageAtIndex(source, 0, nil)
    }
}
