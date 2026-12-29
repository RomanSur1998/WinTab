import XCTest
@testable import WinTabCore

final class LogicTests: XCTestCase {
    let area = CGRect(x: 0, y: 0, width: 1000, height: 800)
    func w(_ id: UInt32, _ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat) -> SnapCandidate {
        SnapCandidate(id: id, frame: CGRect(x: x, y: y, width: width, height: height))
    }

    func testTwoHalvesMakeGroup() {
        XCTAssertEqual(SnapGroups.detect([w(1, 0, 0, 500, 800), w(2, 500, 0, 500, 800)], area: area), [[1, 2]])
    }

    func testMaximizedWindowOnTopHidesGroup() {
        let list = [w(9, 0, 0, 1000, 800), w(1, 0, 0, 500, 800), w(2, 500, 0, 500, 800)]
        XCTAssertEqual(SnapGroups.detect(list, area: area), [])
    }

    func testHalfPlusTwoQuarters() {
        let list = [w(1, 0, 0, 500, 800), w(2, 500, 0, 500, 400), w(3, 500, 400, 500, 400)]
        XCTAssertEqual(SnapGroups.detect(list, area: area), [[1, 2, 3]])
    }

    func testPartialCoverageIsNotGroup() {
        XCTAssertEqual(SnapGroups.detect([w(1, 0, 0, 300, 800), w(2, 700, 0, 300, 800)], area: area), [])
    }

    func testNeighborStopsAtEdges() {
        let rows = [[0, 1, 2], [3, 4]], centers: [CGFloat] = [0, 100, 200, 50, 150]
        func move(_ i: Int, _ dx: Int, _ dy: Int) -> Int {
            Grid.neighbor(of: i, dx: dx, dy: dy, rows: rows, centers: centers)
        }
        XCTAssertEqual(move(2, 1, 0), 2)  // конец строки
        XCTAssertEqual(move(3, -1, 0), 3) // начало строки
        XCTAssertEqual(move(1, 0, -1), 1) // верхний край
        XCTAssertEqual(move(4, 0, 1), 4)  // нижний край
        XCTAssertEqual(move(2, 0, 1), 4)
        XCTAssertEqual(move(0, 1, 0), 1)
    }

    func testGridWrapsRows() {
        XCTAssertEqual(Grid.rows(widths: [400, 400, 400], maxWidth: 900, spacing: 10), [[0, 1], [2]])
        XCTAssertEqual(Grid.rows(widths: [2000], maxWidth: 900, spacing: 10), [[0]])
    }
}
