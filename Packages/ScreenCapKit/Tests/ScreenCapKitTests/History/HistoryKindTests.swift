@testable import ScreenCapKit
import Testing

@Suite("History kind from filename kind")
struct HistoryKindTests {
    @Test(arguments: FilenameTemplate.Kind.allCases)
    func everyFilenameKindMapsToAKnownHistoryKind(filenameKind: FilenameTemplate.Kind) {
        let kind = HistoryKind(filenameKind)
        #expect(kind != .unknown)
        #expect(kind != .pinnedImport)
    }

    @Test func mappingKeepsTheStoredNames() {
        #expect(HistoryKind(.area) == .area)
        #expect(HistoryKind(.window) == .window)
        #expect(HistoryKind(.fullscreen) == .fullscreen)
        #expect(HistoryKind(.scrolling) == .scrolling)
    }
}
