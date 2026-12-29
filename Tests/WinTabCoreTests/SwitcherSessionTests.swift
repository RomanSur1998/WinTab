import XCTest
@testable import WinTabCore

final class SwitcherSessionTests: XCTestCase {
    let bindings = KeyBindings(commandTab: true, optionTab: true, appWindows: true, desktopHotkey: true,
                               snapModifiers: [.control, .command])

    func press(_ session: inout SwitcherSession, _ key: Int, _ modifiers: Modifiers = [],
               text: String = "", isRepeat: Bool = false) -> SwitcherSession.Result {
        session.keyDown(KeyPress(key: key, modifiers: modifiers, isRepeat: isRepeat, text: text), bindings: bindings)
    }

    func testCommandTabOpensAndReleasingCommandCommits() {
        var s = SwitcherSession()
        XCTAssertEqual(press(&s, Key.tab, .command),
                       .init(consumed: true, commands: [.open(backward: false, currentAppOnly: false)]))
        XCTAssertEqual(press(&s, Key.tab, [.command, .shift]).commands, [.step(-1)])
        XCTAssertEqual(s.modifiersChanged(.command), [])
        XCTAssertEqual(s.modifiersChanged([]), [.commit])
        XCTAssertFalse(s.isActive)
    }

    func testBacktickOpensCurrentAppOnly() {
        for key in [Key.grave, Key.isoSection] {
            var s = SwitcherSession()
            XCTAssertEqual(press(&s, key, .command).commands, [.open(backward: false, currentAppOnly: true)])
        }
    }

    func testForeignKeysPassThrough() {
        var s = SwitcherSession()
        XCTAssertFalse(press(&s, Key.tab).consumed)
        XCTAssertFalse(press(&s, Key.tab, [.command, .option]).consumed)
        XCTAssertFalse(press(&s, Key.left, .command).consumed)
    }

    func testSnapAndDesktopHotkeysIgnoreRepeat() {
        var s = SwitcherSession()
        XCTAssertEqual(press(&s, Key.left, [.control, .command]).commands, [.snap(.left)])
        XCTAssertEqual(press(&s, Key.left, [.control, .command], isRepeat: true), .init(consumed: true))
        XCTAssertEqual(press(&s, Key.d, [.control, .option]).commands, [.toggleDesktop])
        XCTAssertFalse(s.isActive)
    }

    func testControlKeepsPanelOpen() {
        var s = SwitcherSession()
        XCTAssertEqual(press(&s, Key.tab, [.command, .control]).commands,
                       [.open(backward: false, currentAppOnly: false), .step(0)])
        XCTAssertEqual(s.modifiersChanged([]), [])
        XCTAssertEqual(press(&s, Key.escape).commands, [.cancel])
    }

    func testSearchTurnsLettersIntoText() {
        var s = SwitcherSession()
        _ = press(&s, Key.tab, .command)
        XCTAssertEqual(press(&s, Key.s, .command).commands, [.startSearch])
        XCTAssertEqual(s.modifiersChanged([]), [])
        XCTAssertEqual(press(&s, Key.m, text: "m").commands, [.type("m")])
        XCTAssertEqual(press(&s, Key.delete).commands, [.deleteBackward])
        XCTAssertEqual(press(&s, Key.returnKey).commands, [.commit])
        s.finish()
        _ = press(&s, Key.tab, .command)
        XCTAssertEqual(press(&s, Key.m, .command).commands, [.minimizeSelected])
    }

    func testTrackpadReleaseCommitsOnce() {
        var s = SwitcherSession()
        XCTAssertFalse(s.openSticky().isEmpty)
        XCTAssertEqual(s.openSticky(), [])
        XCTAssertEqual(s.release(), [.commit])
        XCTAssertEqual(s.release(), [])
    }
}
