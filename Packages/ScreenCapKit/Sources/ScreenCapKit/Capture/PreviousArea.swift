import CoreGraphics

@MainActor
public protocol PreviousAreaStore: AnyObject {
    var lastRect: CGRect? { get set }
}

@MainActor
public final class InMemoryPreviousAreaStore: PreviousAreaStore {
    public var lastRect: CGRect?

    public init(lastRect: CGRect? = nil) {
        self.lastRect = lastRect
    }
}

@MainActor
public final class PreviousArea {
    private let store: PreviousAreaStore

    public init(store: PreviousAreaStore = InMemoryPreviousAreaStore()) {
        self.store = store
    }

    public var rect: CGRect? { store.lastRect }

    public func remember(_ rect: CGRect) {
        let rect = rect.standardized
        guard !rect.isNull, !rect.isInfinite, rect.width >= 1, rect.height >= 1 else { return }
        store.lastRect = rect
    }

    public func clear() {
        store.lastRect = nil
    }

    public func rect(validIn geometry: DisplayGeometry) -> CGRect? {
        guard let rect, !geometry.slices(forGlobalPoints: rect).isEmpty else { return nil }
        return rect
    }
}
