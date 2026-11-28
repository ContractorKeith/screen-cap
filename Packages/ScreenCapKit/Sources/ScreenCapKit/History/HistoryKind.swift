public typealias HistoryKind = CaptureKind

public extension CaptureKind {
    init(_ filenameKind: FilenameTemplate.Kind) {
        switch filenameKind {
        case .area: self = .area
        case .window: self = .window
        case .fullscreen: self = .fullscreen
        case .scrolling: self = .scrolling
        }
    }
}
