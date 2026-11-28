import Foundation

public final class TemporaryDefaults: @unchecked Sendable {
    public struct SuiteUnavailable: Error {}

    public let folder: URL
    public let name: String
    public let store: UserDefaults

    public init() throws {
        folder = FileManager.default.temporaryDirectory
            .appendingPathComponent("screencap-tests-defaults-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        name = folder.appendingPathComponent("suite").path
        guard let store = UserDefaults(suiteName: name) else { throw SuiteUnavailable() }
        self.store = store
    }

    public func remove() {
        store.removePersistentDomain(forName: name)
        try? FileManager.default.removeItem(at: folder)
    }
}
