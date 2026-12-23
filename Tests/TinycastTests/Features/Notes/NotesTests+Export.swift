import Foundation
import Testing
@testable import Tinycast

extension NotesSuite.NotesTests {
    private static let exportSource = """
        # Plan
        Some **bold** and a [link](https://a.com?x=1&y=2) <tag>
        next line

        - one
            - nested
        - two
        3. third
        - [x] done
        > quoted
        ```swift
        let a = 1 < 2
        ```
        | A | B |
        | :-: | --: |
        | `c` | d \\| e |
        ---
        """

    private static let exportedHTML = NoteExport.html(NoteMarkdownParser.parse(exportSource))

    @Test func plainTextDropsMarkersAndKeepsListsCodeAndTableRowsReadable() {
        #expect(
            NoteExport.plainText(NoteMarkdownParser.parse(Self.exportSource)) == """
                Plan
                Some bold and a link <tag>
                next line

                • one
                  • nested
                • two
                3. third
                ☑ done
                quoted
                let a = 1 < 2
                A\tB
                c\td | e
                ———
                """)
    }

    @Test func htmlEscapesTextAndAttributesAndNestsInlineTags() {
        let html = Self.exportedHTML
        #expect(html.contains("<h1>Plan</h1>"))
        #expect(
            html.contains(
                "<p>Some <strong>bold</strong> and a <a href=\"https://a.com?x=1&amp;y=2\">link</a> &lt;tag&gt;"
                    + "<br>next line</p>"))
    }

    @Test func htmlNestsAListInsideItsParentItemAndSwitchesListTypes() {
        #expect(
            Self.exportedHTML.contains(
                "<ul>\n<li>one\n<ul>\n<li>nested\n</li></ul>\n</li>\n<li>two\n</li></ul>\n"
                    + "<ol start=\"3\">\n<li>third\n</li></ol>"))
    }

    @Test(arguments: [
        "<input type=\"checkbox\" disabled checked> done", "<blockquote><p>quoted</p></blockquote>",
        "<pre><code class=\"language-swift\">let a = 1 &lt; 2</code></pre>",
        "<th style=\"text-align: center\">A</th><th style=\"text-align: right\">B</th>",
        "<td style=\"text-align: center\"><code>c</code></td><td style=\"text-align: right\">d | e</td>"
    ])
    func htmlWritesTasksQuotesCodeAndTables(_ fragment: String) {
        #expect(Self.exportedHTML.contains(fragment))
    }

    @Test func htmlEndsWithTheRule() {
        #expect(Self.exportedHTML.hasSuffix("<hr>"))
    }

    @Test func markdownExportIsTheSourceItself() {
        #expect(NoteExport.string(.markdown, source: Self.exportSource, title: "Plan") == Self.exportSource)
    }
}
