import Foundation
import Testing
@testable import Tinycast

extension NotesSuite.NotesTests {
    private static let noteA = NoteID(rawValue: "a.md")
    private static let noteB = NoteID(rawValue: "b.md")
    private static let noteC = NoteID(rawValue: "c.md")

    @Test func historyGoesBackANote() {
        var history = NoteHistory()
        for id in [Self.noteA, Self.noteB, Self.noteC] { history.visit(id) }
        #expect(history.step(-1) { _ in true } == Self.noteB)
    }

    @Test func openingANoteDropsWhatWasAheadInHistory() {
        var history = NoteHistory()
        for id in [Self.noteA, Self.noteB, Self.noteC] { history.visit(id) }
        _ = history.step(-1) { _ in true }
        history.visit(Self.noteA)
        #expect(history.step(1) { _ in true } == nil)
    }

    @Test func aRenameCarriesTheHistoryWithIt() {
        var history = NoteHistory()
        for id in [Self.noteA, Self.noteB] { history.visit(id) }
        history.rename(Self.noteA, to: Self.noteC)
        #expect(history.step(-1) { _ in true } == Self.noteC)
    }

    @Test func goingBackSkipsADeletedNote() {
        var history = NoteHistory()
        for id in [Self.noteA, Self.noteB, Self.noteC] { history.visit(id) }
        #expect(history.step(-1) { $0 != Self.noteB } == Self.noteA)
    }

    @Test func revisitingTheCurrentNoteAddsNothing() {
        var history = NoteHistory()
        history.visit(Self.noteA)
        history.visit(Self.noteA)
        #expect(history.entries.count == 1)
    }

    @Test func pinsKeepTheirOrderFollowARenameAndSurviveARelaunch() throws {
        let scratch = try ScratchDefaults("notes-local-state")
        let state = NotesLocalState(defaults: scratch.defaults)
        state.togglePin(Self.noteA)
        state.togglePin(Self.noteB)
        state.noteOpened(Self.noteA, at: Date(timeIntervalSince1970: 100))
        state.noteRenamed(Self.noteA, to: Self.noteC)

        let reloaded = NotesLocalState(defaults: scratch.defaults)
        #expect(reloaded.pinned == [Self.noteC, Self.noteB])
        #expect(reloaded.lastOpened[Self.noteC] == Date(timeIntervalSince1970: 100))
    }

    @Test func removingAndUnpinningClearThePins() throws {
        let scratch = try ScratchDefaults("notes-local-state")
        let state = NotesLocalState(defaults: scratch.defaults)
        state.togglePin(Self.noteB)
        state.togglePin(Self.noteC)
        state.notesRemoved([Self.noteB])
        state.togglePin(Self.noteC)
        #expect(state.pinned.isEmpty)
    }

    @Test func aNotesDeeplinkOpensThatNote() throws {
        let id = NoteID(rawValue: "Week - Plan & Notes.md")
        let url = try #require(NoteDeepLink.url(for: id))
        #expect(NoteDeepLink.route(url) == .open(id))
    }

    @Test(arguments: [
        ("tinycast://notes", NoteDeepLink.Route.show), ("tinycast://extensions/a/b/c", nil),
        ("raycast://notes", nil), ("tinycast://notes/open?id=../x.md", .show)
    ] as [(String, NoteDeepLink.Route?)])
    func theBareNotesLinkShowsTheWindowAndAPathLikeIDNeverReachesTheFileSystem(
        _ link: String, _ route: NoteDeepLink.Route?
    ) throws {
        #expect(NoteDeepLink.route(try #require(URL(string: link))) == route)
    }
}
