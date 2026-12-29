import CoreGraphics
import Foundation

/// Обёртка над CGEventTap: создаёт перехватчик и включает его снова,
/// если система отключила его по таймауту.
@MainActor
final class EventTap {
    private var port: CFMachPort?
    /// Возвращает true, если событие нужно поглотить.
    private let handler: (CGEventType, CGEvent) -> Bool

    init(handler: @escaping (CGEventType, CGEvent) -> Bool) {
        self.handler = handler
    }

    var isRunning: Bool { port != nil }

    func start(mask: CGEventMask, options: CGEventTapOptions) -> Bool {
        port = CGEvent.tapCreate(
            tap: .cgSessionEventTap, place: .headInsertEventTap, options: options,
            eventsOfInterest: mask,
            callback: { _, type, event, refcon in
                let me = Unmanaged<EventTap>.fromOpaque(refcon!).takeUnretainedValue()
                return me.receive(type, event) ? nil : Unmanaged.passUnretained(event)
            },
            userInfo: Unmanaged.passUnretained(self).toOpaque())
        guard let port else { return false }
        CFRunLoopAddSource(CFRunLoopGetMain(), CFMachPortCreateRunLoopSource(nil, port, 0), .commonModes)
        return true
    }

    private func receive(_ type: CGEventType, _ event: CGEvent) -> Bool {
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            if let port { CGEvent.tapEnable(tap: port, enable: true) }
            return false
        }
        return handler(type, event)
    }
}
