import AppKit
import XCTest
import WinTabCore
import WinTabSupport
@testable import WinTabSystem

private final class FakeWindow: ManagedWindow {
    var frame: CGRect?
    var minimized = false
    var minimumWidth: CGFloat = 0

    init(_ frame: CGRect) { self.frame = frame }

    func setFrame(_ new: CGRect) {
        frame = CGRect(origin: new.origin, size: CGSize(width: max(new.width, minimumWidth), height: new.height))
    }
    func setMinimized(_ value: Bool) { minimized = value }
}

@MainActor
final class SnapperTests: XCTestCase {
    private let left = Display(id: 1, area: CGRect(x: 0, y: 0, width: 1000, height: 800),
                               frame: CGRect(x: 0, y: 0, width: 1000, height: 800))
    private let right = Display(id: 2, area: CGRect(x: 1000, y: 0, width: 1000, height: 800),
                                frame: CGRect(x: 1000, y: 0, width: 1000, height: 800))
    private let start = CGRect(x: 100, y: 100, width: 400, height: 300)
    private var saved = SnapState()

    private func makeSnapper(_ window: FakeWindow, id: CGWindowID = 1, state: SnapState = SnapState()) -> Snapper {
        let screens = [left, right]
        return Snapper(state: state, save: { [unowned self] in saved = $0 }, displays: { screens }, focused: {
            let frame = window.frame!
            let screen = screens.first { $0.area.contains(CGPoint(x: frame.midX, y: frame.midY)) }!
            return FocusedWindow(element: window, id: id, frame: frame, screen: screen)
        })
    }

    private func info(_ id: CGWindowID, _ frame: CGRect) -> WindowInfo {
        WindowInfo(id: id, pid: 0, element: AXUIElementCreateSystemWide(), title: "", app: "", hidden: false,
                   space: nil, icon: nil, frame: frame, minimized: false)
    }

    func testOppositeArrowRestoresOriginalFrame() {
        let window = FakeWindow(start)
        let snapper = makeSnapper(window)
        snapper.perform(.left)
        XCTAssertEqual(window.frame, CGRect(x: 0, y: 0, width: 500, height: 800))
        snapper.perform(.right)
        XCTAssertEqual(window.frame, start)
    }

    func testSecondArrowMovesToNextScreen() {
        let window = FakeWindow(start)
        let snapper = makeSnapper(window)
        snapper.perform(.right)
        snapper.perform(.right)
        XCTAssertEqual(window.frame, CGRect(x: 1000, y: 0, width: 500, height: 800))
    }

    func testDownOnFreeWindowMinimizes() {
        let window = FakeWindow(start)
        makeSnapper(window).perform(.down)
        XCTAssertTrue(window.minimized)
    }

    /// Окно шире своей зоны всё равно считается расставленным: запоминается фактический размер.
    func testMinimumSizeIsRemembered() {
        let window = FakeWindow(start)
        window.minimumWidth = 700
        let snapper = makeSnapper(window)
        snapper.perform(.left)
        snapper.perform(.right)
        XCTAssertEqual(window.frame?.origin, start.origin)
    }

    func testGroupBreaksWhenWindowIsMoved() {
        let window = FakeWindow(start)
        let snapper = makeSnapper(window)
        snapper.snap(to: .left)
        let half = CGRect(x: 500, y: 0, width: 500, height: 800)
        snapper.place(info(2, start), in: .right, on: left)
        let first = info(1, window.frame!)
        XCTAssertEqual(snapper.groups(among: [first, info(2, start.offsetBy(dx: 0, dy: 0))]).count, 0,
                       "второе окно не на месте — группы нет")
        snapper.place(info(2, start), in: .right, on: left)
        XCTAssertEqual(snapper.groups(among: [first, info(2, half)]).first?.windows.map(\.id), [1, 2])
        XCTAssertTrue(snapper.groups(among: [first, info(2, start)]).isEmpty)
    }

    func testStateSurvivesRestart() {
        let window = FakeWindow(start)
        makeSnapper(window).perform(.left)
        makeSnapper(window, state: saved).perform(.right)
        XCTAssertEqual(window.frame, start)
    }

    func testSnapKeyStorage() {
        XCTAssertEqual(SnapKey(stored: "controlOption").modifiers, [.control, .option])
        XCTAssertEqual(SnapKey(stored: nil), .off)
        XCTAssertTrue(SnapKey.controlCommand.isCompound)
        XCTAssertFalse(SnapKey.command.isCompound)
    }
}
