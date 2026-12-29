/// Состояние одного обращения к переключателю: что означает каждая клавиша
/// сейчас и какие команды из этого следуют.
/// Command или Option играет роль Alt из Windows.
public struct SwitcherSession {
    public struct Result: Equatable {
        public var consumed: Bool // не отдавать нажатие другим приложениям
        public var commands: [Command]
        public init(consumed: Bool, commands: [Command] = []) {
            self.consumed = consumed
            self.commands = commands
        }
    }

    public private(set) var isActive = false
    private var holdKey: Modifiers = .command // какой клавишей открыли панель
    private var isSticky = false // Ctrl+Alt+Tab: панель остаётся после отпускания клавиш
    private var isSearching = false // буквы идут в поиск

    public init() {}

    /// Панель закрылась (по любой причине).
    public mutating func finish() {
        isActive = false
        isSearching = false
    }

    /// Открыть панель без удержания клавиш: остаётся на экране до выбора или Esc.
    public mutating func openSticky() -> [Command] {
        guard !isActive else { return [] }
        isActive = true
        isSticky = true
        // Выбор начинается с предыдущего окна; step(0) показывает панель без задержки.
        return [.open(backward: false, currentAppOnly: false), .step(0)]
    }

    /// Пальцы оторвались от трекпада.
    public mutating func release() -> [Command] {
        guard isActive else { return [] }
        isActive = false
        return [.commit]
    }

    public mutating func modifiersChanged(_ modifiers: Modifiers) -> [Command] {
        guard isActive, !isSticky, !modifiers.contains(holdKey) else { return [] }
        isActive = false
        return [.commit]
    }

    public mutating func keyDown(_ press: KeyPress, bindings: KeyBindings) -> Result {
        isActive ? activeKey(press) : idleKey(press, bindings)
    }

    private mutating func idleKey(_ press: KeyPress, _ bindings: KeyBindings) -> Result {
        let modifiers = press.modifiers

        // «Win+стрелка»: модификаторы должны совпасть с выбранными в настройках точно.
        let arrows: [Int: SnapArrow] = [Key.left: .left, Key.right: .right, Key.up: .up, Key.down: .down]
        if let arrow = arrows[press.key], modifiers == bindings.snapModifiers {
            return Result(consumed: true, commands: press.isRepeat ? [] : [.snap(arrow)])
        }
        // Привычные по Rectangle отдельные клавиши; включаются в настройках.
        if modifiers == .command,
           let zone: SnapZone = press.key == Key.b && bindings.commandB ? .almostMaximized
               : press.key == Key.up && bindings.commandUp ? .maximized : nil {
            return Result(consumed: true, commands: press.isRepeat ? [] : [.snapZone(zone)])
        }
        // «Win+1…5» — трети. Только для составной «Win»: ⌘+цифры заняты вкладками.
        let thirds: [SnapZone] = [.leftThird, .centerThird, .rightThird, .leftTwoThirds, .rightTwoThirds]
        if let digit = Key.digits.firstIndex(of: press.key), thirds.indices.contains(digit),
           modifiers == bindings.snapModifiers, modifiers.rawValue.nonzeroBitCount > 1 {
            return Result(consumed: true, commands: press.isRepeat ? [] : [.snapZone(thirds[digit])])
        }
        // Ctrl+Option+D — «Показать стол».
        if press.key == Key.d, bindings.desktopHotkey, modifiers.contains(.control), modifiers.contains(.option),
           !modifiers.contains(.command) {
            return Result(consumed: true, commands: press.isRepeat ? [] : [.toggleDesktop])
        }

        let command = modifiers.contains(.command), option = modifiers.contains(.option)
        // ⌘+` — окна текущего приложения. На клавиатурах ISO это может быть клавиша §.
        let appOnly = command && !option && isBacktick(press.key) && bindings.appWindows
        let switcher = press.key == Key.tab && command != option // ровно одна из двух
            && (command ? bindings.commandTab : bindings.optionTab)
        guard appOnly || switcher else { return Result(consumed: false) }

        holdKey = command ? .command : .option
        isActive = true
        isSticky = modifiers.contains(.control)
        var commands: [Command] = [.open(backward: modifiers.contains(.shift), currentAppOnly: appOnly)]
        if isSticky { commands.append(.step(0)) }
        return Result(consumed: true, commands: commands)
    }

    /// Пока панель открыта, все нажатия достаются ей.
    private mutating func activeKey(_ press: KeyPress) -> Result {
        let step = press.modifiers.contains(.shift) ? -1 : 1
        var commands: [Command] = []

        switch press.key {
        case Key.tab: commands = [.step(step)]
        case Key.grave where !isSearching, Key.isoSection where !isSearching: commands = [.step(step)]
        case Key.right: commands = [.step(1)]
        case Key.left: commands = [.step(-1)]
        case Key.down: commands = [.stepRow(1)]
        case Key.up: commands = [.stepRow(-1)]
        case Key.returnKey: isActive = false; commands = [.commit]
        case Key.space where !isSearching: isActive = false; commands = [.commit]
        case Key.escape: isActive = false; commands = [.cancel]
        case Key.delete where isSearching: commands = [.deleteBackward]
        case Key.delete, Key.forwardDelete, Key.f4: commands = [.closeSelected]
        case Key.m where !isSearching: commands = [.minimizeSelected]
        case Key.h where !isSearching: commands = press.isRepeat ? [] : [.hideSelected]
        case Key.q where !isSearching: commands = press.isRepeat ? [] : [.quitSelected]
        case Key.s where !isSearching, Key.slash where !isSearching:
            isSearching = true
            isSticky = true // клавишу можно отпустить и печатать
            commands = [.startSearch]
        default:
            // Панель закроется сама, только если плитка с таким номером есть.
            if !isSearching, let digit = Key.digits.firstIndex(of: press.key) {
                commands = press.isRepeat ? [] : [.pick(digit)]
                break
            }
            let printable = press.text.allSatisfy {
                $0.isLetter || $0.isNumber || $0.isPunctuation || $0.isSymbol || $0 == " "
            }
            if isSearching, printable { commands = [.type(press.text)] }
        }
        return Result(consumed: true, commands: commands)
    }

    private func isBacktick(_ key: Int) -> Bool { key == Key.grave || key == Key.isoSection }
}
