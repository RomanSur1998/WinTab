import XCTest
@testable import WinTabCore

final class PointerTests: XCTestCase {
    let frames = [CGRect(x: 0, y: 0, width: 100, height: 100), CGRect(x: 120, y: 0, width: 100, height: 100),
                  CGRect(x: 0, y: 120, width: 100, height: 100)]

    func testHysteresisHoldsSelectionAtBoundary() {
        XCTAssertEqual(Pointer.pick(CGPoint(x: 112, y: 50), current: 0, frames: frames), 0)
        XCTAssertEqual(Pointer.pick(CGPoint(x: 125, y: 50), current: 0, frames: frames), 1)
        XCTAssertEqual(Pointer.pick(CGPoint(x: 108, y: 50), current: 1, frames: frames), 1)
    }

    func testClampStopsAtOuterCenters() {
        XCTAssertEqual(Pointer.clamp(CGPoint(x: -500, y: 900), to: frames), CGPoint(x: 50, y: 170))
    }

    func testFastMovementGoesFurther() {
        XCTAssertLessThan(Pointer.acceleration(0.002), 1)
        XCTAssertGreaterThan(Pointer.acceleration(0.03), 1)
    }

    func testSmootherEvensOutJitter() {
        var smoother = Pointer.Smoother()
        let first = smoother.smooth(CGVector(dx: 1, dy: 0))
        let second = smoother.smooth(CGVector(dx: 1, dy: 0))
        XCTAssertLessThan(first.dx, second.dx)
        XCTAssertLessThan(second.dx, 1)
        smoother.reset()
        XCTAssertEqual(smoother.smooth(.zero), .zero)
    }
}
