import CoreGraphics

public enum Spotlight {
    public static func apply(
        _ image: CGImage,
        shapes: [Annotation.SpotlightShape],
        dimColor: RGBAColor = .black,
        dimOpacity: Double = 0.5
    ) throws -> CGImage {
        let bitmap = try EffectsBitmap(image: image)
        let full = CGRect(x: 0, y: 0, width: bitmap.width, height: bitmap.height)

        let overlay = try EffectsBitmap(width: bitmap.width, height: bitmap.height)
        var color = dimColor
        color.alpha = min(1, max(0, dimOpacity)) * dimColor.alpha
        overlay.context.setFillColor(color.cgColor)
        overlay.context.fill(full)
        overlay.context.setBlendMode(.clear)
        for shape in shapes {
            overlay.context.addPath(shape.cgPath(in: overlay))
            overlay.context.fillPath()
        }

        bitmap.context.draw(try overlay.makeImage(), in: full)
        return try bitmap.makeImage()
    }
}
