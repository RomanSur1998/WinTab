/// Виртуальные коды клавиш macOS (значения `kVK_*` из Carbon).
public enum Key {
    public static let s = 1, d = 2, h = 4, b = 11, q = 12, m = 46
    /// Цифровой ряд: коды идут не по порядку, поэтому позиция в списке = цифра минус 1.
    public static let digits = [18, 19, 20, 21, 23, 22, 26, 28, 25]
    public static let returnKey = 36, tab = 48, space = 49, grave = 50, delete = 51, escape = 53
    public static let isoSection = 10, slash = 44, forwardDelete = 117, f4 = 118
    public static let left = 123, right = 124, down = 125, up = 126
}

public struct Modifiers: OptionSet, Equatable, Sendable {
    public let rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue }

    public static let command = Modifiers(rawValue: 1)
    public static let option = Modifiers(rawValue: 2)
    public static let control = Modifiers(rawValue: 4)
    public static let shift = Modifiers(rawValue: 8)
}

public struct KeyPress {
    public var key: Int
    public var modifiers: Modifiers
    public var isRepeat: Bool
    public var text: String // что клавиша напечатала бы — для поиска

    public init(key: Int, modifiers: Modifiers = [], isRepeat: Bool = false, text: String = "") {
        self.key = key
        self.modifiers = modifiers
        self.isRepeat = isRepeat
        self.text = text
    }
}

/// Какие сочетания включены в настройках.
public struct KeyBindings {
    public var commandTab: Bool
    public var optionTab: Bool
    public var appWindows: Bool
    public var desktopHotkey: Bool
    public var snapModifiers: Modifiers? // роль клавиши Win; nil — расстановка выключена

    public var commandB: Bool  // ⌘B — почти на весь экран
    public var commandUp: Bool // ⌘↑ — развернуть

    public init(commandTab: Bool, optionTab: Bool, appWindows: Bool, desktopHotkey: Bool, snapModifiers: Modifiers?,
                commandB: Bool = false, commandUp: Bool = false) {
        self.commandB = commandB
        self.commandUp = commandUp
        self.commandTab = commandTab
        self.optionTab = optionTab
        self.appWindows = appWindows
        self.desktopHotkey = desktopHotkey
        self.snapModifiers = snapModifiers
    }
}
