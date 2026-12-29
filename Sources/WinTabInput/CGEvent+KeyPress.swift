import CoreGraphics
import WinTabCore

/// Перевод системных событий в типы ядра.
extension Modifiers {
    init(_ flags: CGEventFlags) {
        self = []
        if flags.contains(.maskCommand) { insert(.command) }
        if flags.contains(.maskAlternate) { insert(.option) }
        if flags.contains(.maskControl) { insert(.control) }
        if flags.contains(.maskShift) { insert(.shift) }
    }
}

extension KeyPress {
    init(_ event: CGEvent) {
        var buffer = [UniChar](repeating: 0, count: 4)
        var length = 0
        event.keyboardGetUnicodeString(maxStringLength: 4, actualStringLength: &length, unicodeString: &buffer)
        self.init(key: Int(event.getIntegerValueField(.keyboardEventKeycode)),
                  modifiers: Modifiers(event.flags),
                  isRepeat: event.getIntegerValueField(.keyboardEventAutorepeat) != 0,
                  text: String(utf16CodeUnits: buffer, count: length))
    }
}
