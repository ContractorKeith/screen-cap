import Foundation
import ScreenCapKit
import ScreenCapTestSupport
import Testing

@Suite("Temporary defaults")
struct TemporaryDefaultsTests {
    @Test func writesOutsidePreferencesAndCleansUp() throws {
        let suite = try TemporaryDefaults()
        let marker = suite.folder.lastPathComponent
        suite.store.set(true, forKey: "flag")
        let settings = UserDefaultsSettingsStore(suiteName: suite.name)
        settings.set(Data([1]), forKey: "data")
        #expect(UserDefaults(suiteName: suite.name)?.bool(forKey: "flag") == true)
        #expect(settings.data(forKey: "data") == Data([1]))
        _ = suite.store.synchronize()
        _ = UserDefaults(suiteName: suite.name)?.synchronize()
        #expect(FileManager.default.fileExists(atPath: suite.name + ".plist"))
        #expect(try Self.preferencesPlists(containing: marker).isEmpty)

        suite.remove()
        #expect(!FileManager.default.fileExists(atPath: suite.folder.path))
        #expect(UserDefaults(suiteName: suite.name)?.object(forKey: "flag") == nil)
        _ = UserDefaults(suiteName: suite.name)?.synchronize()
        Self.roundTripThroughPreferencesDaemon(domain: suite.name)
        #expect(try Self.preferencesPlists(containing: marker).isEmpty)
        try? FileManager.default.removeItem(at: suite.folder)
    }

    private static func roundTripThroughPreferencesDaemon(domain: String) {
        _ = CFPreferencesCopyAppValue("flag" as CFString, domain as CFString)
        _ = CFPreferencesSynchronize(domain as CFString, kCFPreferencesCurrentUser, kCFPreferencesAnyHost)
    }

    private static func preferencesPlists(containing marker: String) throws -> [String] {
        let folder = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Preferences")
        let uuid = String(marker.suffix(36))
        return try FileManager.default.contentsOfDirectory(atPath: folder.path).filter { $0.contains(uuid) }
    }
}
