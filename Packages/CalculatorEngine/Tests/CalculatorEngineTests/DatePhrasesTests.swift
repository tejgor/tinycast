import Testing

@testable import CalculatorEngine

/// Fork: the Raycast-style date phrases in `CalcDatePhrases`, asked offline at the fixtures' clock.
@Suite("Date phrases")
struct DatePhrasesTests {
    @Test(
        arguments: [
            Phrase("in 45 days", "7 September", source: "Friday, 24 July", target: "Monday"),
            Phrase("in 30 min", "24 July at 12:48 AM"),
            Phrase("tomorrow 3pm", "25 July at 3:00 PM"),
            Phrase("friday 5 pm", "24 July at 5:00 PM"),
            Phrase("this friday", "24 July", target: "Friday"),
            Phrase("this monday", "27 July", target: "Monday"),
            Phrase("now in unix", "1,784,852,280", copy: "1784852280"),
            Phrase("current timestamp", "1,784,852,280"),
            Phrase("1733823083000 to date", "10 December, 2024 at 9:31:23 AM"),
            Phrase("1700000000 to date", "14 November, 2023 at 10:13:20 PM"),
            Phrase("time until 5pm", "16 hr 42 min", source: "Friday, 24 July at 12:18 AM"),
            Phrase("how long since jan 1", "204 days")
        ])
    func phrasingsThatUsedToFallSilentAnswer(_ phrase: Phrase) throws {
        try phrase.check()
    }

    @Test(arguments: [
        Phrase("3:45pm + 2h 30m", "24 July at 6:15 PM"),
        Phrase("3h 5m 10s in seconds", "11,110 s"),
        Phrase("1h 30m to minutes", "90 min"),
        Phrase("5m", "16 feet 4.850393701 inches")
    ])
    func minutesWrittenMBesideHoursOrSecondsAreMinutes(_ phrase: Phrase) throws {
        try phrase.check()
    }

    @Test(arguments: [
        Phrase("business days until dec 25", "110 business days", source: "Friday, 24 July", target: "Friday, 25 December"),
        Phrase("workdays since monday", "4 workdays"),
        Phrase("10 march to 17 march in workdays", "5 workdays"),
        Phrase("workdays between 1 jan and 31 mar", "63 workdays"),
        Phrase("saturday to monday in workdays", "1 workday")
    ])
    func workdaysAreCountedNeverCalendarDays(_ phrase: Phrase) throws {
        try phrase.check()
    }

    @Test(arguments: [
        Phrase("days until christmas", "154 days", target: "Friday, 25 December"),
        Phrase("days since christmas", "211 days", source: "Thursday, 25 December, 2025"),
        Phrase("how many days until christmas", "154 days"),
        Phrase("christmas 2027", "25 December, 2027", target: "Saturday"),
        Phrase("easter 2027", "28 March, 2027"),
        Phrase("good friday 2027", "26 March, 2027"),
        Phrase("thanksgiving 2026", "26 November"),
        Phrase("chinese new year 2027", "6 February, 2027"),
        Phrase("passover 2027", "22 April, 2027"),
        Phrase("days until new year's eve", "160 days"),
        Phrase("christmas", nil), Phrase("chinese new year", nil), Phrase("halloween costume ideas", nil)
    ])
    func holidaysAnswerWithAYearOrASpan(_ phrase: Phrase) throws {
        try phrase.check()
    }

    @Test(arguments: [
        Phrase("3 march to 30 may", "2 months 3 weeks 6 days", source: "Tuesday, 3 March", target: "Saturday, 30 May"),
        Phrase("days between 3 march and 30 may", "88 days"),
        Phrase("how many weeks between jan 1 and mar 1", "8.428571429 weeks"),
        Phrase("april 1 through april 30 in days", "30 days"),
        Phrase("1978 to 2021", "43 years"),
        Phrase("years since 1990", "36 years"),
        Phrase("7:30am to 8:45pm", "13 hr 15 min"),
        Phrase("4pm to 3am", "11 hr"),
        Phrase("dec 1 to jan 15", "1 month 2 weeks", target: "Friday, 15 January, 2027"),
        Phrase("monday to friday", "4 days"),
        Phrase("hours between 9am and 5pm", "8 hours")
    ])
    func rangesMeasureTheSpanBetweenTwoMoments(_ phrase: Phrase) throws {
        try phrase.check()
    }

    @Test(arguments: [
        Phrase("3 weeks after march 14, 2019", "4 April, 2019"),
        Phrase("28 days before march 12", "12 February"),
        Phrase("march 14th 2019 + 3 days", "17 March, 2019")
    ])
    func beforeAndAfterShiftADate(_ phrase: Phrase) throws {
        try phrase.check()
    }

    @Test(arguments: [
        Phrase("what day is 4 july 2027", "Sunday", source: "4 July, 2027"),
        Phrase("what day is christmas", "Friday"),
        Phrase("weekday on march 9, 2024", "Saturday"),
        Phrase("day of the week on january 24, 1984", "Tuesday"),
        Phrase("iso week", "Week 30", copy: "30", target: "ISO 8601"),
        Phrase("week number on march 12, 2021", "Week 10"),
        Phrase("days in february 2028", "29 days", source: "February 2028"),
        Phrase("days in feb", "28 days"),
        Phrase("days in 2028", "366 days"),
        Phrase("days left in the year", "160 days")
    ])
    func calendarFactsAnswer(_ phrase: Phrase) throws {
        try phrase.check()
    }

    @Test(arguments: [
        Phrase("10 km to mi", "6.213711922 mi"), Phrase("255 to hex", "0xFF"), Phrase("5pm ldn in sf", "9:00 AM"),
        Phrase("jan 10 - feb 5", "-26 days"), Phrase("back to the future", nil),
        Phrase("how to train your dragon", nil), Phrase("1 to 5", nil)
    ])
    func everythingElseStaysWhereItWas(_ phrase: Phrase) throws {
        try phrase.check()
    }

    struct Phrase: Sendable, CustomTestStringConvertible {
        let query: String
        let display: String?
        let copy: String?
        let source: String?
        let target: String?

        init(_ query: String, _ display: String?, copy: String? = nil, source: String? = nil, target: String? = nil) {
            self.query = query
            self.display = display
            self.copy = copy
            self.source = source
            self.target = target
        }

        var testDescription: String { "\(query) → \(display ?? "no result")" }

        func check(sourceLocation: SourceLocation = #_sourceLocation) throws {
            let result = try CalcFixtures.evaluate(query)
            guard let display else {
                #expect(result == nil, sourceLocation: sourceLocation)
                return
            }
            let answer = try #require(result, sourceLocation: sourceLocation)
            guard case .value(let shown, let copied) = answer.payload else {
                Issue.record("\(answer.payload) is not a value", sourceLocation: sourceLocation)
                return
            }
            #expect(shown == display, sourceLocation: sourceLocation)
            if let copy { #expect(copied == copy, sourceLocation: sourceLocation) }
            if let source { #expect(answer.sourceBadge == source, sourceLocation: sourceLocation) }
            if let target { #expect(answer.targetBadge == target, sourceLocation: sourceLocation) }
        }
    }
}
