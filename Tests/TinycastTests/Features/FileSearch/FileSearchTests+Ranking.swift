import Foundation
import Testing

@testable import FileIndexing
@testable import Tinycast

/// Fork: ignore rules, the fork's default exclusions, and what ranks a hit beyond its name.
extension FileSearchSuite.FileSearchTests {
    private static let repo = "/Users/test/repo"

    private static let ignoreFile = FileSearchIgnoreRules.adding(
        ["# comment\n\nbuild/\n*.log\n!keep.log\n/top.txt\ndocs/**/draft.md\nlib/**\n\\#hash\n"],
        base: repo, to: nil)

    @Test(arguments: [
        "/Users/test/Library/pnpm", "/Users/test/Library/Messages", "/Users/test/go/pkg/mod",
        "/Users/test/Developer/tool/venv", "/Users/test/Developer/tool/lib/site-packages"
    ])
    func theForksDefaultsSkipPackageStoresAndMessages(_ path: String) {
        let ignore = FileSearchIgnoreList(
            patterns: FileSearchIgnoreList.defaults, homeDirectory: URL(filePath: "/Users/test"))
        let name = URL(filePath: path).lastPathComponent
        #expect(name.withCString { ignore.excludes(name: $0, length: name.utf8.count, path: { path }) })
    }

    @Test(arguments: [
        ("/a/b", "build", true, true), ("", "build", false, false), ("/x", "trace.LOG", false, true),
        ("", "keep.log", false, false), ("", "top.txt", false, true), ("/x", "top.txt", false, false),
        ("/docs", "draft.md", false, true), ("/docs/a/b", "draft.md", false, true),
        ("", "lib", true, false), ("/lib", "x.swift", false, true), ("", "#hash", false, true)
    ])
    func ignoreFileRulesFollowGitignoreSyntax(
        _ folder: String, _ name: String, _ directory: Bool, _ ignored: Bool
    ) throws {
        let rules = try #require(Self.ignoreFile)
        #expect(rules.ignores(name: name, isDirectory: directory, in: Self.repo + folder) == ignored)
    }

    @Test func anAnchoredIgnoreRuleStaysInItsOwnFolder() throws {
        let rules = try #require(Self.ignoreFile)
        #expect(!rules.ignores(name: "top.txt", isDirectory: false, in: "/Users/test/other"))
    }

    @Test func aDeeperIgnoreFileOverridesItsParentsRuleBeneathItAlone() throws {
        let nested = try #require(
            FileSearchIgnoreRules.adding(["!debug.log\n"], base: Self.repo + "/sub", to: Self.ignoreFile))
        #expect(!nested.ignores(name: "debug.log", isDirectory: false, in: Self.repo + "/sub"))
        #expect(nested.ignores(name: "debug.log", isDirectory: false, in: Self.repo))
    }

    @Test func anIgnoreFileWithNoRulesAddsNothing() {
        #expect(FileSearchIgnoreRules.adding(["# only a comment\n"], base: Self.repo, to: nil) == nil)
    }

    @Test(
        arguments: [
            (".gitignore", .gitignore), (".rayignore", .rayignore), (".ignore", .ignore),
            (".git", .gitExclude), (".gitkeep", [])
        ] as [(String, FileSearchIgnoreRules.Sources)])
    func ignoreFilesAreRecognisedByName(_ name: String, _ expected: FileSearchIgnoreRules.Sources) {
        #expect(Array(name.utf8).withUnsafeBufferPointer(FileSearchIgnoreRules.Sources.named) == expected)
    }

    @Test func aNameThatIsTheQueryButForItsExtensionRanksNearlyAsExact() throws {
        let withExtension = try Self.readmeScore("README.md")
        #expect(try withExtension > Self.readmeScore("readme-old"))
        #expect(try Self.readmeScore("README") - withExtension < 600)
        #expect(try Self.readmeScore("readme.backup.md") < withExtension)
    }

    @Test func aPersonalFolderLeadsByHalfATier() {
        #expect(
            FileSearchQuery.priorBonus(3) - FileSearchQuery.priorBonus(2) == FileSearchQuery.priorWeight / 2)
    }

    @Test(
        arguments: [
            (1_000, 1_000 + 3_600, 600), (1_000, 1_000 + 3 * 86_400, 400),
            (1_000, 1_000 + 400 * 86_400, 0), (5_000, 1_000, 600)
        ] as [(UInt32, UInt32, Int)])
    func recencyStepsDownByDayWeekAndMonthAndAFutureDateIsNew(
        _ mtime: UInt32, _ now: UInt32, _ bonus: Int
    ) {
        #expect(FileSearchQuery.recencyBonus(mtime: mtime, now: now) == bonus)
    }

    @Test func onlyDepthPastTheFirstFewFoldersCosts() {
        #expect(FileSearchQuery.depthCost(of: "/Users/test/a/b/c/d.txt", home: "/Users/test") == 0)
        #expect(
            FileSearchQuery.depthCost(of: "/Users/test/a/b/c/d/e/f.txt", home: "/Users/test")
                == 2 * FileSearchQuery.depthPenalty)
    }

    @Test func anOpenBoostsAFileARepeatMoreAndAnOldOpenLess() {
        let usage = FileSearchUsage().recording("/a", at: 0).recording("/a", at: 10).recording("/b", at: 20)
        let boosts = usage.boosts(now: 20)
        #expect(boosts["/a"] == FileSearchUsage.recentBoost + FileSearchUsage.repeatBoost)
        #expect(boosts["/b"] == FileSearchUsage.recentBoost)
        #expect(usage.boosts(now: 40 * 86_400)["/b"] == FileSearchUsage.staleBoost)
    }

    @Test func usagePastCapacityDropsTheLeastRecentlyOpenedAndForgetsATrashedFile() {
        var usage = FileSearchUsage().recording("/a", at: 0)
        for index in 0..<FileSearchUsage.capacity {
            usage = usage.recording("/f\(index)", at: 100 + Double(index))
        }
        #expect(usage.uses.count == FileSearchUsage.capacity)
        #expect(usage.uses["/a"] == nil)
        #expect(usage.uses["/f0"] != nil)
        #expect(usage.removing("/f0").uses["/f0"] == nil)
    }

    private static func readmeScore(_ name: String) throws -> Int {
        let query = try #require(FileSearchQuery.prepare("readme"))
        var name = name
        let score = name.withUTF8 {
            FileSearchQuery.score(query, name: $0, mask: FileSearchQuery.nameMask($0), prior: 2)
        }
        return try #require(score)
    }
}
