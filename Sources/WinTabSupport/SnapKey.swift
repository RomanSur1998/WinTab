import WinTabCore

/// Что играет роль клавиши Win в расстановке окон. `rawValue` хранится в настройках.
public enum SnapKey: String, CaseIterable, Sendable {
    case controlCommand, controlOption, command, off

    public init(stored: String?) {
        self = stored.flatMap(SnapKey.init) ?? .off
    }

    /// nil — расстановка выключена.
    public var modifiers: Modifiers? {
        switch self {
        case .controlCommand: [.control, .command]
        case .controlOption: [.control, .option]
        case .command: .command
        case .off: nil
        }
    }

    public var symbols: String? {
        switch self {
        case .controlCommand: "⌃⌘"
        case .controlOption: "⌃⌥"
        case .command: "⌘"
        case .off: nil
        }
    }

    /// Две клавиши: только тогда цифры и буквы можно занять под расстановку.
    public var isCompound: Bool { modifiers.map { $0.rawValue.nonzeroBitCount > 1 } ?? false }
}
