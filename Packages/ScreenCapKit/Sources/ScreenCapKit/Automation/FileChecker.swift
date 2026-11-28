import Foundation
import UniformTypeIdentifiers

public protocol FileChecker: Sendable {
    func isReadableFile(at url: URL) -> Bool
    func contentType(of url: URL) -> UTType?
}

public struct DiskFileChecker: FileChecker {
    public init() {}

    public func isReadableFile(at url: URL) -> Bool {
        var isDirectory: ObjCBool = false
        let manager = FileManager.default
        guard manager.fileExists(atPath: url.path, isDirectory: &isDirectory), !isDirectory.boolValue else {
            return false
        }
        return manager.isReadableFile(atPath: url.path)
    }

    public func contentType(of url: URL) -> UTType? {
        if let type = try? url.resourceValues(forKeys: [.contentTypeKey]).contentType {
            return type
        }
        return UTType(filenameExtension: url.pathExtension)
    }
}
