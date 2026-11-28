@preconcurrency import KeyboardShortcuts

@MainActor
final class ShortcutController {
    private let perform: @MainActor (ShortcutCatalog.Command) -> Void

    init(perform: @escaping @MainActor (ShortcutCatalog.Command) -> Void) {
        self.perform = perform
    }

    func register() {
        for entry in ShortcutCatalog.all {
            let command = entry.command
            KeyboardShortcuts.onKeyUp(for: entry.name) { [weak self] in
                MainActor.assumeIsolated { self?.perform(command) }
            }
        }
    }
}
