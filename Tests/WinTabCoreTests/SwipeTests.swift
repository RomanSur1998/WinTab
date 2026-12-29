import XCTest
@testable import WinTabCore

final class SwipeTests: XCTestCase {
    func fingers(_ count: Int, x: CGFloat, y: CGFloat = 0.5) -> [Int: CGPoint] {
        Dictionary(uniqueKeysWithValues: (0..<count).map { ($0, CGPoint(x: x + CGFloat($0) * 0.1, y: y)) })
    }

    func testSwipeOpensStepsAndCommits() {
        var r = SwipeRecognizer()
        XCTAssertEqual(r.update(fingers(3, x: 0.2)), [])
        XCTAssertEqual(r.update(fingers(3, x: 0.28)), [.open(backward: false)])
        guard case .drag(let move) = r.update(fingers(3, x: 0.41)).first else { return XCTFail() }
        XCTAssertEqual(move.dx, 0.13, accuracy: 0.0001)
        XCTAssertEqual(move.dy, 0, accuracy: 0.0001)
        XCTAssertEqual(r.update([:]), [.commit])
    }

    func testTwoFingerScrollNeverOpens() {
        var r = SwipeRecognizer()
        _ = r.update(fingers(2, x: 0.2))
        XCTAssertEqual(r.update(fingers(2, x: 0.6)), [])
        XCTAssertEqual(r.update([:]), [])
    }

    func testVerticalSwipeControlsDesktopOnceAndDoesNotOpen() {
        var down = SwipeRecognizer()
        _ = down.update(fingers(3, x: 0.2, y: 0.5))
        XCTAssertEqual(down.update(fingers(3, x: 0.2, y: 0.3)), [.showDesktop])
        XCTAssertEqual(down.update([:]), [])

        var r = SwipeRecognizer()
        _ = r.update(fingers(3, x: 0.2, y: 0.2))
        XCTAssertEqual(r.update(fingers(3, x: 0.21, y: 0.5)), [.restoreDesktop])
        XCTAssertEqual(r.update(fingers(3, x: 0.5, y: 0.5)), [])
    }

    func testLiftingOneFingerDoesNotJumpOrCommit() {
        var r = SwipeRecognizer()
        _ = r.update(fingers(3, x: 0.2))
        _ = r.update(fingers(3, x: 0.3))
        XCTAssertEqual(r.update(fingers(2, x: 0.3)), [])
    }

    func testResetPreventsCommit() {
        var r = SwipeRecognizer()
        _ = r.update(fingers(3, x: 0.2))
        _ = r.update(fingers(3, x: 0.3))
        r.reset()
        XCTAssertEqual(r.update([:]), [])
    }
}
