import Foundation
import Testing

@testable import Tinycast

@Suite("Keep Awake")
struct KeepAwakeTests {
    @Test(arguments: [
        (["hours": "2"], 7200.0), (["minutes": "45"], 2700), (["hours": "1", "minutes": "30"], 5400),
        (["hours": "1.5"], 5400), (["hours": "1,5"], 5400), (["hours": " 2 ", "minutes": ""], 7200)
    ] as [([String: String], TimeInterval)])
    func fieldsAddUpToATime(_ values: [String: String], _ seconds: TimeInterval) {
        #expect(KeepAwakeDuration.seconds(from: values) == seconds)
    }

    @Test(arguments: [
        [:], ["hours": "0"], ["hours": "abc"], ["hours": "1", "minutes": "x"], ["minutes": "-5"],
        ["hours": "nan"], ["hours": "inf"], ["hours": "99999999999999999999"]
    ] as [[String: String]])
    func anythingElseStartsNoTimer(_ values: [String: String]) {
        #expect(KeepAwakeDuration.seconds(from: values) == nil)
    }

    @Test func theEndNamesItsDayOnlyWhenItIsNotToday() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "UTC"))
        let locale = Locale(identifier: "en_GB")
        // 2026-12-23 09:00 UTC, a Wednesday.
        let now = Date(timeIntervalSince1970: 1_798_016_400)
        let title = {
            KeepAwakeState.until(now.addingTimeInterval($0))
                .title(now: now, calendar: calendar, locale: locale)
        }
        #expect(title(2 * 3600) == "Caffeinated until 11:00")
        #expect(title(20 * 3600) == "Caffeinated until Thu 05:00")
        #expect(KeepAwakeState.indefinite.title(now: now) == "Caffeinated")
    }

    @Test @MainActor func theStatusSitsBesideTheCommandUntilItIsTakenAway() throws {
        let scratch = FileManager.default.temporaryDirectory
            .appending(path: "keep-awake-\(UUID().uuidString).json")
        let suite = "keep-awake-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let index = AppIndex(
            ranking: LauncherRankingStore(fileURL: scratch), aliases: AliasStore(defaults: defaults))
        let row = { index.apps.first { $0.id == CommandID.caffeinate.rawValue } }

        index.setSubtitle("Caffeinated", for: .caffeinate)
        #expect(row()?.subtitle == "Caffeinated")
        index.setSubtitle(nil, for: .caffeinate)
        #expect(row() != nil)
        #expect(row()?.subtitle == nil)
    }
}
