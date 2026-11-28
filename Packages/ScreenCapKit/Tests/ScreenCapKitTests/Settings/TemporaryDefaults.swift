import Foundation

final class TemporaryDefaults: @unchecked Sendable {
    let folder: URL
    let name: String
    let store: UserDefaults

    init() {
        folder = FileManager.default.temporaryDirectory
            .appendingPathComponent("screencap-tests-defaults-\(UUID().uuidString)", isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        name = folder.appendingPathComponent("suite").path
        store = UserDefaults(suiteName: name)! // swiftlint:disable:this force_unwrapping
    }

    func remove() {
        store.removePersistentDomain(forName: name)
        try? FileManager.default.removeItem(at: folder)
    }
}
