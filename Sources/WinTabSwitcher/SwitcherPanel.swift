import AppKit

/// Панель не забирает фокус у приложения, с которым вы работаете.
final class SwitcherPanel: NSPanel {
    init(content view: NSView) {
        super.init(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        level = .popUpMenu
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        isOpaque = false
        backgroundColor = .clear
        hidesOnDeactivate = false

        view.autoresizingMask = [.width, .height]
        contentView = SwitcherPanel.background(for: view)
        hasShadow = true
    }

    /// Жидкое стекло на macOS 26+, обычное системное размытие на старых версиях.
    private static func background(for view: NSView) -> NSView {
        if #available(macOS 26.0, *) {
            let glass = NSGlassEffectView()
            glass.cornerRadius = 28
            glass.contentView = view
            return glass
        }
        let blur = NSVisualEffectView()
        blur.material = .popover
        blur.state = .active
        blur.wantsLayer = true
        blur.layer?.cornerRadius = 20
        blur.layer?.cornerCurve = .continuous
        blur.layer?.masksToBounds = true
        blur.addSubview(view)
        return blur
    }

    func appear() {
        guard !isVisible else { return }
        alphaValue = 0
        orderFrontRegardless()
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.12
            animator().alphaValue = 1
        }
    }

    /// По центру заданной области (координаты AppKit).
    func center(in rect: NSRect, size: NSSize) {
        setFrame(NSRect(x: rect.midX - size.width / 2, y: rect.midY - size.height / 2,
                        width: size.width, height: size.height), display: true)
    }

    /// По центру экрана, на котором сейчас указатель мыши.
    func center(on screen: NSScreen, size: NSSize) {
        setFrame(NSRect(x: screen.visibleFrame.midX - size.width / 2,
                        y: screen.visibleFrame.midY - size.height / 2,
                        width: size.width, height: size.height), display: true)
    }
}
