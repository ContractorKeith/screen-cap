import CoreGraphics
import Foundation
import ImageIO

public enum HistoryError: Error, Equatable {
    case recordNotFound(UUID)
    case filesNotRemoved(paths: [String], removedIDs: [UUID])
    case thumbnailFailed
    case folderNotWritable(String)
    case indexNotWritten(String)
}

extension HistoryError: LocalizedError {
    public var errorDescription: String? {
        switch self {
        case .recordNotFound: "The capture isn't in History any more."
        case let .filesNotRemoved(paths, _):
            "Couldn't remove History files: \(paths.joined(separator: ", ")). "
                + "Unlock them or check their permissions and try again."
        case .thumbnailFailed: "Couldn't make the History thumbnail."
        case let .folderNotWritable(path): "The History folder can't be written to (\(path))."
        case let .indexNotWritten(path): "History isn't being saved: its index can't be written in \(path)."
        }
    }
}

public actor HistoryStore {
    public static let indexFileName = "index.json"
    public static let defaultRetentionDays = 30

    public static var defaultDirectory: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("ScreenCap/History", isDirectory: true)
    }

    public nonisolated let directory: URL
    private let now: @Sendable () -> Date
    private var index: [CaptureRecord]
    private let onRemovalFailure: @Sendable (HistoryError) -> Void
    public private(set) var retentionDays: Int?

    public init(
        directory: URL = HistoryStore.defaultDirectory,
        retentionDays: Int? = HistoryStore.defaultRetentionDays,
        now: @escaping @Sendable () -> Date = { Date() },
        onRemovalFailure: @escaping @Sendable (HistoryError) -> Void = { _ in }
    ) throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        var records = try Self.loadIndex(in: directory, now: now())
        if let retentionDays {
            let result = Self.removeExpired(&records, days: retentionDays, now: now())
            if !result.removed.isEmpty { try Self.writeIndex(records, in: directory) }
            if !result.failures.isEmpty {
                onRemovalFailure(.filesNotRemoved(paths: result.failures, removedIDs: result.removed))
            }
        }
        self.directory = directory
        self.now = now
        self.onRemovalFailure = onRemovalFailure
        self.index = records
        self.retentionDays = retentionDays
    }

    @discardableResult
    public func add(image: CGImage, kind: CaptureKind, metadata: CaptureMetadata = CaptureMetadata()) throws
        -> CaptureRecord {
        guard FileManager.default.isWritableFile(atPath: directory.path) else {
            throw HistoryError.folderNotWritable(displayPath)
        }
        let id = UUID()
        let fileURL = Self.imageURL(id, in: directory)
        let thumbURL = Self.thumbnailURL(id, in: directory)
        guard let thumbnail = Thumbnailer.make(image) else { throw HistoryError.thumbnailFailed }
        do {
            try ProjectFile.writePNG(image, to: fileURL)
            try ProjectFile.writePNG(thumbnail, to: thumbURL)
        } catch {
            try? FileManager.default.removeItem(at: fileURL)
            try? FileManager.default.removeItem(at: thumbURL)
            throw error
        }
        let record = CaptureRecord(
            id: id, kind: kind, createdAt: now(),
            pixelWidth: image.width, pixelHeight: image.height, scale: metadata.scale,
            fileURL: fileURL, thumbnailURL: thumbURL,
            ocrText: metadata.ocrText, appName: metadata.appName, windowTitle: metadata.windowTitle
        )
        index.append(record)
        try save()
        return record
    }

    public func record(id: UUID) -> CaptureRecord? {
        purgeExpiredQuietly()
        return index.first { $0.id == id }
    }

    public func records(filter kind: CaptureKind? = nil, query: String? = nil) -> [CaptureRecord] {
        purgeExpiredQuietly()
        let trimmed = query?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return index
            .filter { !$0.isDeleted }
            .filter { kind == nil || $0.kind == kind }
            .filter { trimmed.isEmpty || $0.matches(query: trimmed) }
            .sorted { $0.createdAt > $1.createdAt }
    }

    public func recentlyClosed(limit: Int = 10) -> [CaptureRecord] {
        purgeExpiredQuietly()
        return Array(
            index
                .filter { $0.closedAt != nil && !$0.isDeleted }
                .sorted { ($0.closedAt ?? .distantPast) > ($1.closedAt ?? .distantPast) }
                .prefix(max(0, limit))
        )
    }

    public func storageSize() -> Int64 {
        index.reduce(0) { $0 + Self.size(of: $1.fileURL) + Self.size(of: $1.thumbnailURL) }
    }

    @discardableResult
    public func setOCRText(id: UUID, text: String?) throws -> CaptureRecord {
        try update(id) { $0.ocrText = text }
    }

    @discardableResult
    public func markClosed(id: UUID) throws -> CaptureRecord {
        let date = now()
        return try update(id) { $0.closedAt = date }
    }

    @discardableResult
    public func restore(id: UUID) throws -> CaptureRecord {
        try update(id) { $0.closedAt = nil }
    }

    @discardableResult
    public func delete(id: UUID) throws -> CaptureRecord {
        guard let position = index.firstIndex(where: { $0.id == id }) else { throw HistoryError.recordNotFound(id) }
        var record = index[position]
        try Self.removeFiles(record)
        index.remove(at: position)
        try save()
        record.isDeleted = true
        return record
    }

    public func count(olderThan days: Int) -> Int {
        let cutoff = Self.cutoff(days: days, now: now())
        return index.count { $0.createdAt < cutoff }
    }

    @discardableResult
    public func purge(olderThan days: Int = HistoryStore.defaultRetentionDays) throws -> [UUID] {
        let result = Self.removeExpired(&index, days: days, now: now())
        if !result.removed.isEmpty { try save() }
        if !result.failures.isEmpty {
            throw HistoryError.filesNotRemoved(paths: result.failures, removedIDs: result.removed)
        }
        return result.removed
    }

    @discardableResult
    public func setRetention(days: Int?) throws -> [UUID] {
        retentionDays = days
        return try purgeExpired()
    }

    @discardableResult
    public func purgeExpired() throws -> [UUID] {
        guard let retentionDays else { return [] }
        return try purge(olderThan: retentionDays)
    }

    private func purgeExpiredQuietly() {
        do { try purgeExpired() } catch let error as HistoryError {
            onRemovalFailure(error)
        } catch {
            onRemovalFailure(.indexNotWritten(displayPath))
        }
    }

    private var displayPath: String {
        (directory.path as NSString).abbreviatingWithTildeInPath
    }

    private func update(_ id: UUID, _ change: (inout CaptureRecord) -> Void) throws -> CaptureRecord {
        guard let position = index.firstIndex(where: { $0.id == id }) else { throw HistoryError.recordNotFound(id) }
        change(&index[position])
        try save()
        return index[position]
    }

    private func save() throws {
        try Self.writeIndex(index, in: directory)
    }
}

extension HistoryStore {
    private struct IndexFile: Codable {
        var version: Int
        var records: [CaptureRecord]
    }

    static func imageURL(_ id: UUID, in directory: URL) -> URL {
        directory.appendingPathComponent("\(id.uuidString).png")
    }

    static func thumbnailURL(_ id: UUID, in directory: URL) -> URL {
        directory.appendingPathComponent("\(id.uuidString)-thumb.png")
    }

    private static func cutoff(days: Int, now: Date) -> Date {
        now.addingTimeInterval(-Double(days) * 86_400)
    }

    private static func writeIndex(_ records: [CaptureRecord], in directory: URL) throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(IndexFile(version: 1, records: records))
        try data.write(to: directory.appendingPathComponent(indexFileName), options: .atomic)
    }

    private static func loadIndex(in directory: URL, now: Date) throws -> [CaptureRecord] {
        let indexURL = directory.appendingPathComponent(indexFileName)
        if let data = try? Data(contentsOf: indexURL) {
            if let file = try? JSONDecoder().decode(IndexFile.self, from: data) { return file.records }
            let stamp = Int(now.timeIntervalSince1970)
            let corruptURL = directory.appendingPathComponent("\(indexFileName).corrupt-\(stamp)")
            try? FileManager.default.removeItem(at: corruptURL)
            try FileManager.default.moveItem(at: indexURL, to: corruptURL)
        }
        let records = rebuildRecords(in: directory, now: now)
        try writeIndex(records, in: directory)
        return records
    }

    private static func rebuildRecords(in directory: URL, now: Date) -> [CaptureRecord] {
        let files = (try? FileManager.default.contentsOfDirectory(
            at: directory, includingPropertiesForKeys: [.creationDateKey]
        )) ?? []
        return files.compactMap { url -> CaptureRecord? in
            guard url.pathExtension == "png",
                  let id = UUID(uuidString: url.deletingPathExtension().lastPathComponent),
                  let source = CGImageSourceCreateWithURL(url as CFURL, nil),
                  let image = CGImageSourceCreateImageAtIndex(source, 0, nil)
            else { return nil }
            let thumbURL = thumbnailURL(id, in: directory)
            if !FileManager.default.fileExists(atPath: thumbURL.path), let thumbnail = Thumbnailer.make(image) {
                try? ProjectFile.writePNG(thumbnail, to: thumbURL)
            }
            let created = (try? url.resourceValues(forKeys: [.creationDateKey]).creationDate) ?? now
            return CaptureRecord(
                id: id, kind: .unknown, createdAt: created,
                pixelWidth: image.width, pixelHeight: image.height,
                fileURL: url, thumbnailURL: thumbURL
            )
        }
    }

    private static func removeFiles(_ record: CaptureRecord) throws {
        for url in [record.fileURL, record.thumbnailURL] {
            do { try FileManager.default.removeItem(at: url) } catch {
                let failure = error as NSError
                guard failure.domain == NSCocoaErrorDomain && failure.code == NSFileNoSuchFileError else {
                    throw HistoryError.filesNotRemoved(paths: [url.path], removedIDs: [])
                }
            }
        }
    }

    private static func removeExpired(_ records: inout [CaptureRecord], days: Int, now: Date)
        -> (removed: [UUID], failures: [String]) {
        let cutoff = cutoff(days: days, now: now)
        var removed: [UUID] = []
        var failures: [String] = []
        for record in records where record.createdAt < cutoff {
            do {
                try removeFiles(record)
                removed.append(record.id)
            } catch let HistoryError.filesNotRemoved(paths, _) {
                failures.append(contentsOf: paths)
            } catch {
                failures.append(record.fileURL.path)
            }
        }
        let removedIDs = Set(removed)
        records.removeAll { removedIDs.contains($0.id) }
        return (removed, failures)
    }

    private static func size(of url: URL) -> Int64 {
        let keys: Set<URLResourceKey> = [.fileSizeKey, .isDirectoryKey]
        guard let values = try? url.resourceValues(forKeys: keys) else { return 0 }
        guard values.isDirectory == true else { return Int64(values.fileSize ?? 0) }
        let enumerator = FileManager.default.enumerator(at: url, includingPropertiesForKeys: Array(keys))
        var total: Int64 = 0
        while let child = enumerator?.nextObject() as? URL {
            total += Int64((try? child.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0)
        }
        return total
    }
}
