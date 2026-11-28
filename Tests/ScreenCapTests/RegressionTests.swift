import AppKit
import Foundation
@testable import ScreenCap
import ScreenCapKit
import ScreenCapTestSupport
import Testing

private let repoRoot = URL(fileURLWithPath: #filePath)
    .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

@Suite("Regression: #57 settings reset")
@MainActor
struct SettingsResetRegressionTests {
    static let notSettings: Set<String> = ["welcome.dontShowAgain", "permission.grantedBuild"]

    static func appDefaultsKeys() throws -> Set<String> {
        let patterns = [
            #"static let \w*[Kk]ey = "([^"]+)""#,
            #"case \w+ = "(editor\.[^"]+)""#
        ].map { try? NSRegularExpression(pattern: $0) }.compactMap { $0 }
        var keys = Set<String>()
        let files = FileManager.default.enumerator(at: repoRoot.appendingPathComponent("App"),
                                                   includingPropertiesForKeys: nil)
        while let url = files?.nextObject() as? URL {
            guard url.pathExtension == "swift" else { continue }
            let source = try String(contentsOf: url, encoding: .utf8)
            let range = NSRange(source.startIndex..., in: source)
            for regex in patterns {
                for match in regex.matches(in: source, range: range) {
                    if let key = Range(match.range(at: 1), in: source) { keys.insert(String(source[key])) }
                }
            }
        }
        keys.remove(UpdaterConfiguration.placeholderKey)
        return keys
    }

    @Test func everyAppDefaultsKeyIsInTheResetRegistry() throws {
        let keys = try Self.appDefaultsKeys()
        #expect(keys.contains("EditorRedactionBakeConfirmed"))
        let missing = keys.subtracting(SettingsKeys.all).subtracting(Self.notSettings)
        #expect(missing.isEmpty, "Reset All Settings misses: \(missing.sorted())")
    }

    @Test func resetRemovesEveryRegistryKey() throws {
        let suite = try TemporaryDefaults()
        defer { suite.remove() }
        let name = suite.name, defaults = suite.store
        for key in SettingsKeys.all { defaults.set(true, forKey: key) }
        defaults.set(true, forKey: "welcome.dontShowAgain")

        SettingsReset.resetAll(settings: AppSettings(store: UserDefaultsSettingsStore(suiteName: name)),
                               editor: EditorPreferences(store: UserDefaultsSettingsStore(suiteName: name)),
                               defaults: defaults)

        let stored = defaults.persistentDomain(forName: name) ?? [:]
        let left = SettingsKeys.all.filter { stored[$0] != nil }
        #expect(left.isEmpty, "Still stored after reset: \(left)")
        #expect(stored["welcome.dontShowAgain"] as? Bool == true)
    }
}

@Suite("Regression: #41 restore to Quick Access", .serialized)
@MainActor
struct RestoreToQuickAccessRegressionTests {
    @Test(.timeLimit(.minutes(1))) func historyRestoreShowsThePanelAndClearsClosed() async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("restore-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = try HistoryStore(directory: directory, retentionDays: nil)
        let image = try #require(HistoryViewModelTests.image())
        let record = try await store.add(image: image, kind: .window, metadata: CaptureMetadata(appName: "Notes"))
        try await store.markClosed(id: record.id)

        let settings = AppSettings(store: InMemorySettingsStore())
        let quickAccess = QuickAccessController(settings: settings, output: CaptureOutput(settings: settings),
                                                history: store, router: nil)
        let model = HistoryViewModel(store: store, retentionDays: { 30 })
        await model.reload()

        let (changes, signalChange) = AsyncStream.makeStream(of: Void.self)
        let observer = NotificationCenter.default.addObserver(forName: .historyRecordsChanged, object: nil,
                                                              queue: nil) { _ in signalChange.yield() }
        defer { NotificationCenter.default.removeObserver(observer) }

        HistoryActions(settings: settings, model: model).restore([record.id])
        for await _ in changes { break }

        #expect(quickAccess.items.contains { $0.result.historyRecordID == record.id },
                "Restore didn't put the record in Quick Access")
        #expect(await store.recentlyClosed().isEmpty, "Restored record is still in Restore Recently Closed")
        for item in quickAccess.items { quickAccess.remove(item, markClosed: false) }
    }
}

@Suite("Regression: #48 same-second saves")
@MainActor
struct SameSecondSaveRegressionTests {
    @Test func backToBackSavesNeverOverwrite() async throws {
        let folder = try CaptureFlowFixTests.temporaryFolder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let output = CaptureFlowFixTests.output(folder: folder, scale: .retina)
        let result = try CaptureFlowFixTests.retinaResult()
        var urls: [URL] = []
        for _ in 0..<3 { urls.append(try await output.save(result)) }
        async let fourth = output.save(result)
        async let fifth = output.save(result)
        urls += try await [fourth, fifth]
        #expect(Set(urls).count == 5)
        #expect(try FileManager.default.contentsOfDirectory(atPath: folder.path).count == 5)
    }
}

@Suite("Regression: #78 pin, history, Quick Access, HUD")
@MainActor
struct ErrorHandlingRegressionTests {
    struct Failure: LocalizedError {
        var errorDescription: String? { "disk full" }
    }

    @Test func pinCopySaysCopiedOnlyOnSuccess() {
        #expect(PinController.copyMessage(error: nil) == "Copied")
        let message = PinController.copyMessage(error: Failure())
        #expect(message != "Copied")
        #expect(message.contains("disk full"))
    }

    private func folder() throws -> URL {
        try CaptureFlowFixTests.temporaryFolder()
    }

    @Test func saveAsReplacesTheTargetOnlyAfterTheCopy() throws {
        let folder = try folder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let source = folder.appendingPathComponent("record.png")
        let target = folder.appendingPathComponent("chosen.png")
        try Data("new".utf8).write(to: source)
        try Data("old".utf8).write(to: target)

        try HistoryActions.export(source, to: target)
        #expect(try Data(contentsOf: target) == Data("new".utf8))
        #expect(FileManager.default.fileExists(atPath: source.path), "Save As must copy, not move")
        let names = try FileManager.default.contentsOfDirectory(atPath: folder.path).sorted()
        #expect(names == ["chosen.png", "record.png"])
    }

    @Test func saveAsOfAPurgedRecordKeepsTheTarget() throws {
        let folder = try folder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let missing = folder.appendingPathComponent("purged.png")
        let target = folder.appendingPathComponent("chosen.png")
        try Data("keep me".utf8).write(to: target)

        #expect(throws: (any Error).self) { try HistoryActions.export(missing, to: target) }
        #expect(try Data(contentsOf: target) == Data("keep me".utf8))
        #expect(try FileManager.default.contentsOfDirectory(atPath: folder.path) == ["chosen.png"])
    }

    @Test func saveAsToANewName() throws {
        let folder = try folder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let source = folder.appendingPathComponent("record.png")
        try Data("img".utf8).write(to: source)
        let target = folder.appendingPathComponent("new.png")
        try HistoryActions.export(source, to: target)
        #expect(try Data(contentsOf: target) == Data("img".utf8))
    }

    @Test(.timeLimit(.minutes(1))) func concurrentQuickAccessSavesWriteOnce() async {
        let gate = QuickAccessSaveGate<QuickAccessSaveKey>()
        let key = QuickAccessSaveKey.record(UUID())
        var runs = 0
        let url = URL(fileURLWithPath: "/tmp/X.png")
        let (release, finish) = AsyncStream.makeStream(of: Void.self)
        let save: @MainActor () async -> URL? = {
            runs += 1
            for await _ in release { break }
            return url
        }
        async let first = gate.save(key, save)
        async let second = gate.save(key, save)
        async let swipe = gate.save(key, save)
        let releaseSave = Task { finish.yield() }
        await releaseSave.value
        let results = await [first, second, swipe]
        #expect(runs == 1)
        #expect(results == [url, url, url])
        #expect(!gate.isSaving(key))
    }

    @Test(.timeLimit(.minutes(1))) func deleteDuringSaveSeesTheSavedFile() async {
        let gate = QuickAccessSaveGate<QuickAccessSaveKey>()
        let key = QuickAccessSaveKey.record(UUID())
        #expect(await gate.pending(key) == nil)
        let url = URL(fileURLWithPath: "/tmp/Y.png")
        let (started, markStarted) = AsyncStream.makeStream(of: Void.self)
        let (release, finish) = AsyncStream.makeStream(of: Void.self)
        async let saved = gate.save(key) {
            markStarted.yield()
            for await _ in release { break }
            return url
        }
        for await _ in started { break }
        #expect(gate.isSaving(key))
        let releaseSave = Task { finish.yield() }
        #expect(await gate.pending(key) == url)
        await releaseSave.value
        _ = await saved
    }

    @Test func differentCapturesSaveIndependently() async {
        let gate = QuickAccessSaveGate<QuickAccessSaveKey>()
        var runs = 0
        let save: @MainActor () async -> URL? = { runs += 1; return nil }
        _ = await gate.save(.record(UUID()), save)
        _ = await gate.save(.record(UUID()), save)
        #expect(runs == 2)
    }

    @Test func failedSaveCanBeRetried() async {
        let gate = QuickAccessSaveGate<QuickAccessSaveKey>()
        let key = QuickAccessSaveKey.record(UUID())
        var runs = 0
        #expect(await gate.save(key) { runs += 1; return nil } == nil)
        #expect(await gate.save(key) { runs += 1; return nil } == nil)
        #expect(runs == 2)
    }

    @Test func hudWithAnActionIsNeverReplaced() {
        #expect(CaptureHUDStack.kept(hasButtons: [false]).isEmpty)
        #expect(CaptureHUDStack.kept(hasButtons: [true]) == [0])
        #expect(CaptureHUDStack.kept(hasButtons: [true, false, true]) == [0, 2])
        let many = Array(repeating: true, count: CaptureHUDStack.maxVisible + 2)
        #expect(CaptureHUDStack.kept(hasButtons: many).count == CaptureHUDStack.maxVisible - 1)
        #expect(CaptureHUDStack.kept(hasButtons: many).last == many.count - 1)
    }
}

@Suite("Regression: #77 build number")
struct BuildNumberRegressionTests {
    private struct Stamped {
        let status: Int32
        let info: [String: Any]
    }

    private func stamp(buildNumber: String?) throws -> Stamped {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("stamp-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let plist = folder.appendingPathComponent("Info.plist")
        try FileManager.default.copyItem(at: repoRoot.appendingPathComponent("App/Resources/Info.plist"), to: plist)

        let process = Process()
        process.executableURL = repoRoot.appendingPathComponent("scripts/stamp-version.sh")
        process.arguments = [plist.path]
        var environment = ProcessInfo.processInfo.environment
        environment["BUILD_NUMBER"] = buildNumber
        process.environment = environment
        process.standardError = FileHandle.nullDevice
        try process.run()
        process.waitUntilExit()
        let info = try #require(NSDictionary(contentsOf: plist) as? [String: Any])
        return Stamped(status: process.terminationStatus, info: info)
    }

    @Test func stampsTheCommitCountAndVersion() throws {
        let source = try #require(NSDictionary(contentsOf: repoRoot.appendingPathComponent("App/Resources/Info.plist")))
        #expect(source["CFBundleVersion"] as? String == "1")

        let stamped = try stamp(buildNumber: nil)
        #expect(stamped.status == 0)
        let build = try #require(Int(stamped.info["CFBundleVersion"] as? String ?? ""))
        #expect(build > 1)
        #expect(stamped.info["CFBundleShortVersionString"] as? String == ScreenCapKit.version)
    }

    @Test func overrideIsUsedAndABuildNumberOfOneIsRefused() throws {
        #expect(try stamp(buildNumber: "4242").info["CFBundleVersion"] as? String == "4242")
        let refused = try stamp(buildNumber: "1")
        #expect(refused.status != 0)
        #expect(refused.info["CFBundleVersion"] as? String == "1")
    }

    @Test func bundleScriptRunsTheStampAndTheCheck() throws {
        let script = try String(contentsOf: repoRoot.appendingPathComponent("scripts/bundle.sh"), encoding: .utf8)
        #expect(script.contains("scripts/stamp-version.sh \"$CONTENTS/Info.plist\""))
        #expect(script.contains("scripts/check-bundle.sh"))
    }
}
