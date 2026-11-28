import Foundation

public struct UndoStack<State: Sendable>: Sendable {
    public private(set) var current: State
    public let maxDepth: Int

    private var undoStates: [State] = []
    private var redoStates: [State] = []
    private var openGroupKey: String?

    public init(_ initial: State, maxDepth: Int = 100) {
        precondition(maxDepth > 0, "maxDepth must be positive")
        current = initial
        self.maxDepth = maxDepth
    }

    public var canUndo: Bool { !undoStates.isEmpty }
    public var canRedo: Bool { !redoStates.isEmpty }
    public var undoCount: Int { undoStates.count }
    public var redoCount: Int { redoStates.count }

    public mutating func record(_ newState: State, groupKey: String? = nil) {
        let continuesGroup = groupKey != nil && groupKey == openGroupKey && canUndo
        if !continuesGroup {
            undoStates.append(current)
            if undoStates.count > maxDepth { undoStates.removeFirst(undoStates.count - maxDepth) }
        }
        current = newState
        redoStates.removeAll()
        openGroupKey = groupKey
    }

    public mutating func perform(groupKey: String? = nil, _ change: (inout State) throws -> Void) rethrows {
        var next = current
        try change(&next)
        record(next, groupKey: groupKey)
    }

    public var allStates: [State] { undoStates + [current] + redoStates.reversed() }

    public mutating func limitDistinct<Key: Hashable>(_ limit: Int, by key: (State) -> Key) {
        var seen = Set([current].map(key) + redoStates.map(key))
        for index in undoStates.indices.reversed() {
            seen.insert(key(undoStates[index]))
            if seen.count > limit {
                undoStates.removeFirst(index + 1)
                return
            }
        }
    }

    public mutating func endGrouping() {
        openGroupKey = nil
    }

    @discardableResult
    public mutating func undo() -> State? {
        guard let previous = undoStates.popLast() else { return nil }
        redoStates.append(current)
        current = previous
        openGroupKey = nil
        return current
    }

    @discardableResult
    public mutating func redo() -> State? {
        guard let next = redoStates.popLast() else { return nil }
        undoStates.append(current)
        current = next
        openGroupKey = nil
        return current
    }
}
