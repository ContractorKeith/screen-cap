import Darwin
import Foundation

@MainActor
final class TempFiles {
    static let shared = TempFiles(root: FileManager.default.temporaryDirectory
        .appendingPathComponent("ScreenCap", isDirectory: true))

    enum Owner: Hashable {
        case token(UUID)
        case clipboard
    }

    let root: URL
    let launchFolder: URL
    private struct Entry {
        let url: URL
        let owner: Owner
        let record: UUID?
    }

    private var entries: [Entry] = []

    init(root: URL, processID: Int32 = ProcessInfo.processInfo.processIdentifier) {
        self.root = root
        launchFolder = root.appendingPathComponent(Self.folderPrefix + String(processID), isDirectory: true)
    }

    private static let folderPrefix = "launch-"

    func makeFolder() throws -> URL {
        let folder = launchFolder.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder
    }

    func track(_ url: URL, owner: Owner, record: UUID? = nil) {
        entries.append(Entry(url: url, owner: owner, record: record))
    }

    func release(_ owner: Owner) {
        remove { $0.owner == owner }
    }

    func release(records: some Sequence<UUID>) {
        let ids = Set(records)
        guard !ids.isEmpty else { return }
        remove { $0.record.map(ids.contains) ?? false }
    }

    func removeAll() {
        entries.removeAll()
        try? FileManager.default.removeItem(at: launchFolder)
    }

    func purgeStale() {
        let children = (try? FileManager.default.contentsOfDirectory(at: root, includingPropertiesForKeys: nil)) ?? []
        for child in children where child.standardizedFileURL != launchFolder.standardizedFileURL {
            let name = child.lastPathComponent
            if name.hasPrefix(Self.folderPrefix), let pid = Int32(name.dropFirst(Self.folderPrefix.count)),
               Self.isRunning(pid) { continue }
            try? FileManager.default.removeItem(at: child)
        }
    }

    var trackedURLs: [URL] { entries.map(\.url) }

    private func remove(where matches: (Entry) -> Bool) {
        for entry in entries where matches(entry) {
            try? FileManager.default.removeItem(at: entry.url)
            let parent = entry.url.deletingLastPathComponent()
            if parent.deletingLastPathComponent().standardizedFileURL == launchFolder.standardizedFileURL,
               (try? FileManager.default.contentsOfDirectory(atPath: parent.path))?.isEmpty == true {
                try? FileManager.default.removeItem(at: parent)
            }
        }
        entries.removeAll(where: matches)
    }

    private static func isRunning(_ pid: Int32) -> Bool {
        pid > 0 && (kill(pid, 0) == 0 || errno == EPERM)
    }
}
