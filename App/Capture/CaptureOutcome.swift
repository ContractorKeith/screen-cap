import Foundation

enum CaptureOutcome: Equatable {
    case delivered
    case cancelled
    case failed(String)
    case notStarted(String)

    var exitStatus: Int32 {
        switch self {
        case .delivered: 0
        case .failed: 1
        case .cancelled: 2
        case .notStarted: 3
        }
    }

    var reason: String {
        switch self {
        case .delivered: "delivered"
        case .cancelled: "cancelled or nothing captured"
        case let .failed(reason): "failed: \(reason)"
        case let .notStarted(reason): "not started: \(reason)"
        }
    }

    func merged(with next: CaptureOutcome) -> CaptureOutcome {
        switch (self, next) {
        case (.failed, _), (.notStarted, _): self
        case (_, .failed), (_, .notStarted): next
        case (.delivered, _), (_, .delivered): .delivered
        default: .cancelled
        }
    }
}
