import Foundation

@MainActor
final class QuickAccessSaveGate<Key: Hashable> {
    private var inFlight: [Key: Task<URL?, Never>] = [:]

    func isSaving(_ key: Key) -> Bool { inFlight[key] != nil }

    func save(_ key: Key, _ save: @escaping @MainActor () async -> URL?) async -> URL? {
        if let running = inFlight[key] { return await running.value }
        let task = Task { await save() }
        inFlight[key] = task
        let url = await task.value
        inFlight[key] = nil
        return url
    }

    func pending(_ key: Key) async -> URL? {
        await inFlight[key]?.value
    }
}

enum QuickAccessSaveKey: Hashable {
    case record(UUID)
    case panel(ObjectIdentifier)
}
