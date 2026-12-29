import AppKit
import WinTabCore

/// Ключи и значения настроек по умолчанию.
public enum Pref {
    public static let commandTab = "commandTab", optionTab = "optionTab", desktopHotkey = "desktopHotkey"
    public static let appWindows = "appWindows", snapKey = "snapKey"
    public static let showMinimized = "showMinimized", showHidden = "showHidden", showOtherSpaces = "showOtherSpaces"
    public static let snapGroups = "snapGroups", thumbnailSize = "thumbnailSize", theme = "theme", showDelay = "showDelay"
    public static let swipeSwitch = "swipeSwitch", swipeDesktop = "swipeDesktop", speed = "speed", haptics = "haptics"
    public static let dragSnap = "dragSnap", snapAssist = "snapAssist", excludedApps = "excludedApps"
    public static let showHints = "showHints"
    public static let commandB = "commandB", commandUp = "commandUp"

    /// Единственное место, где заданы значения по умолчанию: для UserDefaults и для @AppStorage.
    public enum Default {
        public static let commandTab = true, optionTab = true, appWindows = true, desktopHotkey = true
        public static let commandB = false, commandUp = false
        public static let snapKey = SnapKey.controlCommand
        public static let showMinimized = true, showHidden = true, showOtherSpaces = true, snapGroups = true
        public static let dragSnap = false, snapAssist = true
        public static let thumbnailSize = 160.0, theme = "system", showDelay = 0.12, showHints = true
        public static let swipeSwitch = true, swipeDesktop = true, speed = 2.0, haptics = true
    }

    public static func register() {
        UserDefaults.standard.register(defaults: [
            commandTab: Default.commandTab, optionTab: Default.optionTab, appWindows: Default.appWindows,
            desktopHotkey: Default.desktopHotkey, commandB: Default.commandB, commandUp: Default.commandUp,
            snapKey: Default.snapKey.rawValue,
            showMinimized: Default.showMinimized, showHidden: Default.showHidden,
            showOtherSpaces: Default.showOtherSpaces, snapGroups: Default.snapGroups,
            dragSnap: Default.dragSnap, snapAssist: Default.snapAssist, excludedApps: [String](),
            thumbnailSize: Default.thumbnailSize, theme: Default.theme, showDelay: Default.showDelay,
            showHints: Default.showHints, swipeSwitch: Default.swipeSwitch, swipeDesktop: Default.swipeDesktop,
            speed: Default.speed, haptics: Default.haptics,
        ])
    }

    public static func bool(_ key: String) -> Bool { UserDefaults.standard.bool(forKey: key) }
    public static func number(_ key: String) -> Double { UserDefaults.standard.double(forKey: key) }

    /// Bundle ID приложений, окна которых не показываются в переключателе.
    public static var excluded: Set<String> {
        Set(UserDefaults.standard.stringArray(forKey: excludedApps) ?? [])
    }

    /// Включённые сочетания клавиш — в том виде, в котором их понимает ядро.
    public static var keyBindings: KeyBindings {
        KeyBindings(commandTab: bool(commandTab), optionTab: bool(optionTab), appWindows: bool(appWindows),
                    desktopHotkey: bool(desktopHotkey), snapModifiers: SnapKey(stored: UserDefaults.standard.string(forKey: snapKey)).modifiers,
                    commandB: bool(commandB), commandUp: bool(commandUp))
    }

    public static var appearance: NSAppearance? {
        switch UserDefaults.standard.string(forKey: theme) {
        case "light": NSAppearance(named: .aqua)
        case "dark": NSAppearance(named: .darkAqua)
        default: nil // как в системе
        }
    }
}
