import XCTest
@testable import WinTabCore

final class SnapTests: XCTestCase {
    func testArrowsFollowWindows() {
        XCTAssertEqual(SnapMove.next(from: nil, arrow: .left), .snap(.left))
        XCTAssertEqual(SnapMove.next(from: .left, arrow: .up), .snap(.topLeft))
        XCTAssertEqual(SnapMove.next(from: .left, arrow: .right), .restore)
        XCTAssertEqual(SnapMove.next(from: nil, arrow: .up), .snap(.maximized))
        XCTAssertEqual(SnapMove.next(from: .maximized, arrow: .down), .restore)
        XCTAssertEqual(SnapMove.next(from: nil, arrow: .down), .minimize)
    }

    func testMemoryBuildsGroupAndReplacesOccupant() {
        var memory = SnapMemory()
        memory.place(1, zone: .left, screen: 1)
        XCTAssertTrue(memory.groups.isEmpty)
        memory.place(2, zone: .right, screen: 1)
        XCTAssertEqual(memory.groups, [[1: .left, 2: .right]])
        memory.place(3, zone: .topRight, screen: 1)
        XCTAssertEqual(memory.groups, [[1: .left, 3: .topRight]])
    }

    func testMaximizingOrRemovingDissolvesGroup() {
        var memory = SnapMemory()
        memory.place(1, zone: .left, screen: 1)
        memory.place(2, zone: .right, screen: 1)
        memory.remove(1)
        XCTAssertTrue(memory.groups.isEmpty)
        memory.place(1, zone: .maximized, screen: 1)
        XCTAssertTrue(memory.groups.isEmpty)
    }

    func testZoneFrames() {
        let area = CGRect(x: 0, y: 25, width: 1000, height: 800)
        XCTAssertEqual(SnapZone.bottomRight.frame(in: area), CGRect(x: 500, y: 425, width: 500, height: 400))
    }
}
