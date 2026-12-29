import XCTest
@testable import WinTabCore

final class SwitcherLayoutTests: XCTestCase {
    let window = CGSize(width: 1600, height: 1000)

    func testTilesFitScreenAndShrinkWhenMany() {
        let screen = CGSize(width: 1400, height: 900)
        let few = SwitcherLayout(sizes: Array(repeating: window, count: 3), screen: screen,
                                 preferredThumbHeight: 160, searching: false)
        let many = SwitcherLayout(sizes: Array(repeating: window, count: 24), screen: screen,
                                  preferredThumbHeight: 160, searching: false)
        XCTAssertEqual(few.rows, [[0, 1, 2]])
        XCTAssertLessThan(many.frames[0].height, few.frames[0].height)
        XCTAssertLessThanOrEqual(many.size.height, screen.height)
        XCTAssertLessThanOrEqual(many.size.width, screen.width)
    }

    func testSearchReservesSpaceEvenWithoutResults() {
        let empty = SwitcherLayout(sizes: [], screen: window, preferredThumbHeight: 160, searching: true)
        XCTAssertEqual(empty.size, CGSize(width: 468, height: 132))
    }

    func testRowStepWrapsButClampedStepStops() {
        let layout = SwitcherLayout(sizes: Array(repeating: window, count: 6), screen: CGSize(width: 1000, height: 900),
                                    preferredThumbHeight: 160, searching: false)
        XCTAssertGreaterThan(layout.rows.count, 1)
        let last = layout.rows.count - 1
        XCTAssertTrue(layout.rows[last].contains(layout.neighbor(of: 0, rowStep: -1)))
        XCTAssertEqual(layout.clampedNeighbor(of: 0, dx: 0, dy: -1), 0)
    }
}
