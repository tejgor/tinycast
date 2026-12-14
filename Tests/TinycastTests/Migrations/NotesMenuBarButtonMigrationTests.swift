import Foundation
import Testing

@testable import Tinycast

@MainActor
struct NotesMenuBarButtonMigrationTests {
    @Test func aFileWithTheRetiredKeyIsRewrittenKeepingEveryOtherValue() throws {
        let retired = Self.file(notes: #""showsMenuBarButton": true, "enabled": true"#)
        let rewrite = try #require(NotesMenuBarButtonMigration.migrated(retired))
        let parsed = try SettingsFileFormat.parse(rewrite)
        #expect(parsed.issues.isEmpty)
        #expect(parsed.values == (try SettingsFileFormat.parse(retired)).values)
    }

    @Test func upstreamsRetiredKeyDoesNotBlockTheRewriteAndBothGo() throws {
        let both = Data(
            #"{ "appearance": { "showFavoritesInCompactMode": true }, "notes": { "showsMenuBarButton": true } }"#
                .utf8)
        let rewrite = try #require(NotesMenuBarButtonMigration.migrated(both))
        #expect(try SettingsFileFormat.parse(rewrite).issues.isEmpty)
    }

    @Test(arguments: [
        Self.file(notes: #""showsMenuBarButton": true, "enabld": true"#), Self.file(notes: #""enabled": true"#),
        Data("{".utf8)
    ])
    func aFileWithAnotherProblemACleanFileAndInvalidJSONAreLeftAlone(_ data: Data) {
        #expect(NotesMenuBarButtonMigration.migrated(data) == nil)
    }

    nonisolated private static func file(notes: String) -> Data {
        Data(#"{ "general": { "language": "en" }, "notes": { \#(notes) } }"#.utf8)
    }
}
