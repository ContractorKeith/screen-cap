import Foundation
import ScreenCapKit

protocol ClosedRecordStore: Sendable {
    func recordClosed(id: UUID) async throws
}

extension HistoryStore: ClosedRecordStore {
    func recordClosed(id: UUID) async throws {
        _ = try markClosed(id: id)
    }
}

enum QuickAccessQuit {
    static func recordClosed(_ ids: [UUID], in store: any ClosedRecordStore) async {
        var seen = Set<UUID>()
        for id in ids.reversed() where seen.insert(id).inserted {
            do { try await store.recordClosed(id: id) } catch {
                appLog.error("Couldn't mark \(id.uuidString, privacy: .public) closed at quit")
            }
        }
    }

    @discardableResult
    static func recordClosedBeforeExit(_ ids: [UUID], in store: any ClosedRecordStore,
                                       timeout: TimeInterval = 2) -> Bool {
        guard !ids.isEmpty else { return true }
        let done = DispatchSemaphore(value: 0)
        Task.detached {
            await recordClosed(ids, in: store)
            done.signal()
        }
        return done.wait(timeout: .now() + timeout) == .success
    }
}
