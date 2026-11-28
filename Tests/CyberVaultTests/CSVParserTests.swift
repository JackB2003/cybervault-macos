import XCTest
@testable import CyberVault

final class CSVParserTests: XCTestCase {
    func testParsesSimpleRows() {
        let text = "name,url,username\nGitHub,https://github.com,jack"
        let rows = CSVParser.parse(text)
        XCTAssertEqual(rows, [["name", "url", "username"], ["GitHub", "https://github.com", "jack"]])
    }

    func testHandlesQuotedFieldsWithCommasAndEscapedQuotes() {
        let text = "name,notes\n\"Acme, Inc\",\"He said \"\"hi\"\"\""
        let rows = CSVParser.parse(text)
        XCTAssertEqual(rows, [["name", "notes"], ["Acme, Inc", "He said \"hi\""]])
    }

    func testHandlesCRLFLineEndings() {
        let text = "a,b\r\n1,2\r\n3,4"
        let rows = CSVParser.parse(text)
        XCTAssertEqual(rows, [["a", "b"], ["1", "2"], ["3", "4"]])
    }

    func testFieldEscapesValuesThatNeedQuoting() {
        XCTAssertEqual(CSVParser.field("plain"), "plain")
        XCTAssertEqual(CSVParser.field("has,comma"), "\"has,comma\"")
        XCTAssertEqual(CSVParser.field("has\"quote"), "\"has\"\"quote\"")
        XCTAssertEqual(CSVParser.field("multi\nline"), "\"multi\nline\"")
    }

    func testRoundTripThroughFieldAndParse() {
        let value = "tricky, \"value\"\nwith lines"
        let csv = "col\n\(CSVParser.field(value))"
        let rows = CSVParser.parse(csv)
        XCTAssertEqual(rows, [["col"], [value]])
    }
}
