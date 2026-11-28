import Foundation
import Testing

private let repoRoot = URL(fileURLWithPath: #filePath)
    .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

@Suite("Release cask fill")
struct CaskFillTests {
    private static let sha = String(repeating: "ab12", count: 16)

    private func fill(version: String, checksumLine: String) throws -> (status: Int32, cask: String?) {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("cask-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let checksum = folder.appendingPathComponent("ScreenCap.dmg.sha256")
        try checksumLine.write(to: checksum, atomically: true, encoding: .utf8)
        let output = folder.appendingPathComponent("screen-cap.rb")

        let process = Process()
        process.executableURL = repoRoot.appendingPathComponent("scripts/fill-cask.sh")
        process.arguments = [version, checksum.path, output.path]
        process.standardError = FileHandle.nullDevice
        try process.run()
        process.waitUntilExit()
        return (process.terminationStatus, try? String(contentsOf: output, encoding: .utf8))
    }

    @Test func writesTheTagVersionAndTheDMGChecksum() throws {
        let result = try fill(version: "1.2.3", checksumLine: "\(Self.sha)  ScreenCap-1.2.3.dmg\n")
        let cask = try #require(result.cask)
        #expect(result.status == 0)
        #expect(cask.contains("  version \"1.2.3\"\n"))
        #expect(cask.contains("  sha256 \"\(Self.sha)\"\n"))
        #expect(!cask.contains(String(repeating: "0", count: 64)))
    }

    @Test func refusesAChecksumThatCannotBeThisReleases() throws {
        #expect(try fill(version: "1.2.3", checksumLine: "\(Self.sha)  ScreenCap-1.2.2.dmg\n").status != 0)
        #expect(try fill(version: "1.2.3", checksumLine: "\(String(repeating: "0", count: 64))  ScreenCap-1.2.3.dmg\n")
            .status != 0)
        #expect(try fill(version: "1.2.3", checksumLine: "not a checksum  ScreenCap-1.2.3.dmg\n").status != 0)
    }

    @Test func releaseWorkflowPublishesTheFilledCask() throws {
        let workflow = try String(contentsOf: repoRoot.appendingPathComponent(".github/workflows/release.yml"),
                                  encoding: .utf8)
        #expect(workflow.contains("scripts/fill-cask.sh"))
        #expect(workflow.contains("dist/screen-cap.rb"))
        #expect(workflow.contains("Verify published cask"))
    }
}
