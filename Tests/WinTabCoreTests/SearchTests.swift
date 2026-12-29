import XCTest
@testable import WinTabCore

final class SearchTests: XCTestCase {
    func testMatchesTitleAndAppInAnyOrderIgnoringCase() {
        XCTAssertTrue(Search.matches("", title: "Отчёт", app: "Pages"))
        XCTAssertTrue(Search.matches("pages ОТЧ", title: "Отчёт", app: "Pages"))
        XCTAssertFalse(Search.matches("отчёт safari", title: "Отчёт", app: "Pages"))
    }
}
