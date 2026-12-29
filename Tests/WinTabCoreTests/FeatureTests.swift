import XCTest
@testable import WinTabCore

final class FeatureTests: XCTestCase {
    private let bindings = KeyBindings(commandTab: true, optionTab: true, appWindows: true,
                                       desktopHotkey: true, snapModifiers: [.control, .command])

    private func openSession() -> SwitcherSession {
        var session = SwitcherSession()
        _ = session.keyDown(KeyPress(key: Key.tab, modifiers: .command), bindings: bindings)
        return session
    }

    func testQuitHideAndPick() {
        var session = openSession()
        XCTAssertEqual(session.keyDown(KeyPress(key: Key.q, modifiers: .command), bindings: bindings).commands, [.quitSelected])
        XCTAssertEqual(session.keyDown(KeyPress(key: Key.h, modifiers: .command), bindings: bindings).commands, [.hideSelected])
        XCTAssertEqual(session.keyDown(KeyPress(key: Key.q, isRepeat: true), bindings: bindings).commands, [])
        XCTAssertEqual(session.keyDown(KeyPress(key: Key.digits[4]), bindings: bindings).commands, [.pick(4)])
        XCTAssertTrue(session.isActive) // номера может не быть: закрывает панель переключатель
    }

    func testLettersGoToSearch() {
        var session = openSession()
        _ = session.keyDown(KeyPress(key: Key.s), bindings: bindings)
        XCTAssertEqual(session.keyDown(KeyPress(key: Key.q, text: "q"), bindings: bindings).commands, [.type("q")])
        XCTAssertEqual(session.keyDown(KeyPress(key: Key.digits[0], text: "1"), bindings: bindings).commands, [.type("1")])
    }

    func testThirdsHotkeys() {
        var session = SwitcherSession()
        let press = KeyPress(key: Key.digits[0], modifiers: [.control, .command])
        XCTAssertEqual(session.keyDown(press, bindings: bindings).commands, [.snapZone(.leftThird)])
    }

    func testCommandDigitsStayWithApps() {
        var session = SwitcherSession()
        var plain = bindings
        plain.snapModifiers = .command
        XCTAssertFalse(session.keyDown(KeyPress(key: Key.digits[0], modifiers: .command), bindings: plain).consumed)
    }

    func testRectangleStyleHotkeysAreOptIn() {
        let b = KeyPress(key: Key.b, modifiers: .command), up = KeyPress(key: Key.up, modifiers: .command)
        var session = SwitcherSession()
        XCTAssertFalse(session.keyDown(b, bindings: bindings).consumed)
        XCTAssertFalse(session.keyDown(up, bindings: bindings).consumed)
        var enabled = bindings
        enabled.commandB = true
        enabled.commandUp = true
        XCTAssertEqual(session.keyDown(b, bindings: enabled).commands, [.snapZone(.almostMaximized)])
        XCTAssertEqual(session.keyDown(up, bindings: enabled).commands, [.snapZone(.maximized)])
    }

    func testThirdsDoNotOverlap() {
        XCTAssertFalse(SnapZone.leftThird.overlaps(.centerThird))
        XCTAssertFalse(SnapZone.centerThird.overlaps(.rightThird))
        XCTAssertFalse(SnapZone.leftTwoThirds.overlaps(.rightThird))
        XCTAssertFalse(SnapZone.leftThird.overlaps(.rightTwoThirds))
        XCTAssertTrue(SnapZone.leftTwoThirds.overlaps(.centerThird))
        for zone in SnapZone.allCases {
            if let other = zone.complement { XCTAssertFalse(zone.overlaps(other)) }
        }
    }

    func testDragEdges() {
        let screen = CGRect(x: 0, y: 0, width: 1000, height: 800)
        XCTAssertEqual(DragEdge.zone(at: CGPoint(x: 0, y: 400), screen: screen), .left)
        XCTAssertEqual(DragEdge.zone(at: CGPoint(x: 999, y: 400), screen: screen), .right)
        XCTAssertEqual(DragEdge.zone(at: CGPoint(x: 2, y: 10), screen: screen), .topLeft)
        XCTAssertEqual(DragEdge.zone(at: CGPoint(x: 999, y: 790), screen: screen), .bottomRight)
        XCTAssertEqual(DragEdge.zone(at: CGPoint(x: 500, y: 0), screen: screen), .maximized)
        XCTAssertNil(DragEdge.zone(at: CGPoint(x: 500, y: 400), screen: screen))
        XCTAssertNil(DragEdge.zone(at: CGPoint(x: 1500, y: 400), screen: screen))
    }

    func testSnapMemorySurvivesEncoding() throws {
        var memory = SnapMemory()
        memory.place(1, zone: .leftThird, screen: 7)
        memory.place(2, zone: .rightTwoThirds, screen: 7)
        let copy = try JSONDecoder().decode(SnapMemory.self, from: JSONEncoder().encode(memory))
        XCTAssertEqual(copy.groups, [[1: .leftThird, 2: .rightTwoThirds]])
    }
}
