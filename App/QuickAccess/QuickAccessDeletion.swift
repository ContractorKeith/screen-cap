import Foundation

enum QuickAccessDeletion {
    enum Step: Equatable { case confirm, delete }

    static func step(isSaved: Bool, confirmed: Bool) -> Step {
        isSaved || confirmed ? .delete : .confirm
    }

    @MainActor
    static func run(deleteRecord: (() async throws -> Void)?, fileURL: URL?,
                    trash: (URL) throws -> Void) async -> String? {
        var failures: [String] = []
        if let deleteRecord {
            do { try await deleteRecord() } catch {
                failures.append("Couldn't remove from history: \(error.localizedDescription)")
            }
        }
        if let fileURL {
            do { try trash(fileURL) } catch {
                let name = fileURL.lastPathComponent
                failures.append("Couldn't move \(name) to the Trash: \(error.localizedDescription)")
            }
        }
        return failures.isEmpty ? nil : failures.joined(separator: "\n")
    }
}
