import XCTest
@testable import WinTabCore

final class DesktopStateTests: XCTestCase {
    private let screen = [CGRect(x: 0, y: 0, width: 1920, height: 1243)]

    func testWindowsPushedToEdges() {
        let pushed = [CGRect(x: 0, y: 1231, width: 1920, height: 1204), CGRect(x: -1908, y: 56, width: 1920, height: 1169)]
        XCTAssertTrue(DesktopState.isShown(windows: pushed, screens: screen))
    }

    func testAnyWindowInViewMeansNotShown() {
        let mixed = [CGRect(x: 0, y: 1231, width: 1920, height: 1204), CGRect(x: 210, y: 194, width: 1710, height: 1049)]
        XCTAssertFalse(DesktopState.isShown(windows: mixed, screens: screen))
        XCTAssertFalse(DesktopState.isShown(windows: [], screens: screen))
    }
}
