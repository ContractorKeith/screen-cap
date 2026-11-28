import Foundation

public protocol SettingsStore: AnyObject {
    func data(forKey key: String) -> Data?
    func set(_ data: Data?, forKey key: String)
}

public final class UserDefaultsSettingsStore: SettingsStore {
    private let defaults: UserDefaults

    public init(suiteName: String? = nil) {
        defaults = suiteName.flatMap(UserDefaults.init(suiteName:)) ?? .standard
    }

    public func data(forKey key: String) -> Data? {
        if let data = defaults.data(forKey: key) { return data }
        return (defaults.object(forKey: key) as? NSNumber).map(Self.json)
    }

    private static func json(_ number: NSNumber) -> Data {
        let isBool = CFGetTypeID(number) == CFBooleanGetTypeID()
        return Data((isBool ? String(number.boolValue) : number.stringValue).utf8)
    }

    public func set(_ data: Data?, forKey key: String) {
        defaults.set(data, forKey: key)
    }
}

public final class InMemorySettingsStore: SettingsStore {
    public private(set) var values: [String: Data]

    public init(values: [String: Data] = [:]) {
        self.values = values
    }

    public func data(forKey key: String) -> Data? {
        values[key]
    }

    public func set(_ data: Data?, forKey key: String) {
        values[key] = data
    }
}
