import AppKit
@preconcurrency import KeyboardShortcuts

enum MenuEntry {
    case item(MenuAction)
    case submenu(String, [MenuEntry])
    case separator
}

struct MenuAction {
    var title: String
    var shortcut: KeyboardShortcuts.Name?
    var keyEquivalent = ""
    var isOn: (@MainActor () -> Bool)?
    var perform: @MainActor () -> Void

    init(_ title: String, shortcut: KeyboardShortcuts.Name? = nil, keyEquivalent: String = "",
         isOn: (@MainActor () -> Bool)? = nil, perform: @escaping @MainActor () -> Void) {
        self.title = title
        self.shortcut = shortcut
        self.keyEquivalent = keyEquivalent
        self.isOn = isOn
        self.perform = perform
    }
}

@MainActor
enum MenuBuilder {
    static func menu(from entries: [MenuEntry], title: String = "") -> NSMenu {
        let menu = NSMenu(title: title)
        menu.autoenablesItems = false
        for entry in entries {
            menu.addItem(item(for: entry))
        }
        return menu
    }

    private static func item(for entry: MenuEntry) -> NSMenuItem {
        switch entry {
        case .separator:
            return .separator()
        case let .submenu(title, entries):
            let item = NSMenuItem(title: title, action: nil, keyEquivalent: "")
            item.submenu = menu(from: entries, title: title)
            return item
        case let .item(action):
            let item = MenuActionHandler.makeItem(action)
            if let shortcut = action.shortcut { item.setShortcut(for: shortcut) }
            return item
        }
    }

    static func refreshStates(in menu: NSMenu) {
        for item in menu.items {
            (item.representedObject as? MenuActionHandler)?.refresh(item)
            if let submenu = item.submenu { refreshStates(in: submenu) }
        }
    }
}

@MainActor
final class MenuActionHandler: NSObject {
    let model: MenuAction

    init(_ model: MenuAction) {
        self.model = model
    }

    static func makeItem(_ model: MenuAction) -> NSMenuItem {
        let handler = MenuActionHandler(model)
        let item = NSMenuItem(title: model.title, action: #selector(fire(_:)), keyEquivalent: model.keyEquivalent)
        item.target = handler
        item.representedObject = handler
        handler.refresh(item)
        return item
    }

    func refresh(_ item: NSMenuItem) {
        if let isOn = model.isOn { item.state = isOn() ? .on : .off }
    }

    @objc func fire(_ sender: Any?) { model.perform() }
}
