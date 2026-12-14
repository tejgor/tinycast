import Foundation
import Testing

@testable import Tinycast

@MainActor
struct FileSearchHiddenFilesMigrationTests {
    @Test func aFileWithTheRetiredKeyIsRewrittenKeepingEveryOtherValue() throws {
        let retired = Self.file(fileSearch: #""includeHidden": true, "enabled": true"#)
        let rewrite = try #require(FileSearchHiddenFilesMigration.migrated(retired))
        let parsed = try SettingsFileFormat.parse(rewrite)
        #expect(parsed.issues.isEmpty)
        #expect(parsed.values == (try SettingsFileFormat.parse(retired)).values)
    }

    @Test func theNotesButtonsRetiredKeyDoesNotBlockTheRewriteAndBothGo() throws {
        let both = Data(
            #"{ "notes": { "showsMenuBarButton": true }, "fileSearch": { "includeHidden": true } }"#.utf8)
        let rewrite = try #require(FileSearchHiddenFilesMigration.migrated(both))
        #expect(try SettingsFileFormat.parse(rewrite).issues.isEmpty)
    }

    @Test(arguments: [
        Self.file(fileSearch: #""includeHidden": true, "enabld": true"#),
        Self.file(fileSearch: #""enabled": true"#), Data("{".utf8)
    ])
    func aFileWithAnotherProblemACleanFileAndInvalidJSONAreLeftAlone(_ data: Data) {
        #expect(FileSearchHiddenFilesMigration.migrated(data) == nil)
    }

    nonisolated private static func file(fileSearch: String) -> Data {
        Data(#"{ "general": { "language": "en" }, "fileSearch": { \#(fileSearch) } }"#.utf8)
    }
}
