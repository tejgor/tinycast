import Foundation
import Testing

@testable import FileIndexing
@testable import Tinycast

/// Fork: ignore files and boosts, over a home of their own.
extension FileSearchSuite.FileIndexTests {
    @Test func ignoreFilesAndHiddenFoldersAreLeftOutByDefault() throws {
        let fixture = try IgnoringHome()
        let snapshot = fixture.snapshot
        #expect(snapshot.lookup(fixture.home.path + "/.config") == nil)
        #expect(snapshot.lookup(fixture.repo.path + "/.gitignore") == nil)
        #expect(fixture.kept("src/app.swift"))
        #expect(fixture.kept("docs/final.md"))
    }

    @Test(arguments: [
        ("build-output", false), ("debug.log", false), ("keep.log", true), ("secret.txt", false),
        ("src/secret.txt", true), ("docs/a/b/draft.md", false), ("docs/draft.md", false),
        ("src/generated", false)
    ])
    func theCrawlObeysGitignoreAndRayignoreRules(_ path: String, _ kept: Bool) throws {
        let fixture = try IgnoringHome()
        #expect(fixture.kept(path) == kept)
    }

    @Test func aLiveUpdateInASubfolderStillObeysTheIgnoreFilesAboveIt() throws {
        let fixture = try IgnoringHome()
        let src = fixture.repo.appending(path: "src")
        try IgnoringHome.write(src.appending(path: "trace.log"))
        try IgnoringHome.write(src.appending(path: "util.swift"))
        fixture.index.apply(folder: src.path)
        #expect(try fixture.names(matching: "util") == ["util.swift"])
        #expect(try fixture.names(matching: "trace").isEmpty)
    }

    @Test func turningIgnoreFilesOffIndexesWhatTheyNamedUnderAnotherFingerprint() throws {
        let fixture = try IgnoringHome()
        let off = FileSearchPolicy(
            scopes: [fixture.home.path], ignorePatterns: [], includesHiddenFiles: false,
            homeDirectory: fixture.home, usesIgnoreFiles: false)
        let unfiltered = try IgnoringHome.snapshot(
            for: off, at: fixture.scratch.url.appending(path: "unfiltered.bin"))
        #expect(unfiltered.lookup(fixture.repo.path + "/build-output/bundle.js") != nil)
        #expect(off.fingerprint != fixture.policy.fingerprint)
    }

    @Test func aBoostPutsAnOpenedFileFirst() throws {
        let fixture = try IgnoringHome()
        let app = fixture.repo.path + "/src/app.swift"
        #expect(try fixture.names(matching: "report").first == "report.pdf")
        let query = try #require(FileSearchQuery.prepare("a"))
        #expect(fixture.index.search(query, filter: .all, boosts: [app: 5_000]).first?.url.path == app)
    }
}

private struct IgnoringHome {
    let scratch: ScratchDirectory
    let index = FileIndex()
    let home: URL
    let repo: URL
    let policy: FileSearchPolicy
    let snapshot: FileIndexSnapshot

    init() throws {
        let scratch = try ScratchDirectory("index-ignoring")
        self.scratch = scratch
        let values = try scratch.url.resourceValues(forKeys: [.canonicalPathKey])
        let root = URL(filePath: try #require(values.canonicalPath), directoryHint: .isDirectory)
        home = root.appending(path: "ignoring")
        repo = home.appending(path: "Developer/repo")
        for path in [
            "src/app.swift", "build-output/bundle.js", "debug.log", "keep.log", "secret.txt",
            "src/secret.txt", "docs/a/b/draft.md", "docs/draft.md", "docs/final.md",
            "src/generated/model.swift"
        ] {
            try Self.write(repo.appending(path: path))
        }
        try Self.write(home.appending(path: ".config/tool.json"))
        try Self.write(home.appending(path: "Documents/report.pdf"))
        try "# build\nbuild-output/\n*.log\n!keep.log\n/secret.txt\ndocs/**/draft.md\n".write(
            to: repo.appending(path: ".gitignore"), atomically: true, encoding: .utf8)
        try "src/generated\n".write(
            to: repo.appending(path: ".rayignore"), atomically: true, encoding: .utf8)
        policy = FileSearchPolicy(
            scopes: [home.path], ignorePatterns: [], includesHiddenFiles: false, homeDirectory: home)
        snapshot = try Self.snapshot(for: policy, at: scratch.url.appending(path: "ignoring.bin"))
        index.replace(with: snapshot, policy: policy)
    }

    func kept(_ path: String) -> Bool { snapshot.lookup(repo.path + "/" + path) != nil }

    func names(matching query: String) throws -> [String] {
        index.search(try #require(FileSearchQuery.prepare(query)), filter: .all).map(\.name)
    }

    static func write(_ file: URL) throws {
        try FileManager.default.createDirectory(
            at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data("x".utf8).write(to: file)
        try FileManager.default.setAttributes(
            [.modificationDate: Date(timeIntervalSince1970: 2_000_000_000)], ofItemAtPath: file.path)
    }

    static func snapshot(for policy: FileSearchPolicy, at file: URL) throws -> FileIndexSnapshot {
        let (roots, listings) = try #require(FileIndexCrawler.Crawl(policy: policy).run(workers: 4))
        try FileIndexSnapshot.write(
            listings, roots: roots, eventID: 42, fingerprint: policy.fingerprint, to: file)
        return try #require(FileIndexSnapshot(contentsOf: file))
    }
}
