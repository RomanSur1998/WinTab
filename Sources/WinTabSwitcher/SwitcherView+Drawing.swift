import AppKit
import WinTabCore
import WinTabSystem

/// Всё рисование плиток.
extension SwitcherView {
    /// Миниатюра сверху, значок и название по центру снизу. Цвета системные,
    /// поэтому светлая и тёмная темы работают сами.
    func paintTiles() {
        if let query { drawSearchField(query) }
        if showsHints, !tiles.isEmpty { drawHints() }
        for (i, tile) in tiles.enumerated() {
            let frame = frames[i]
            if i == hovered {
                NSColor.labelColor.withAlphaComponent(0.06).setFill()
                NSBezierPath(roundedRect: frame, xRadius: 16, yRadius: 16).fill()
            }

            let body = NSRect(x: frame.minX + SwitcherLayout.inset, y: frame.minY + SwitcherLayout.inset,
                              width: frame.width - SwitcherLayout.inset * 2, height: frame.height - SwitcherLayout.header - SwitcherLayout.inset)
            if let area = tile.area {
                for window in tile.windows {
                    let part = NSRect(
                        x: body.minX + (window.frame.minX - area.minX) / area.width * body.width,
                        y: body.minY + (window.frame.minY - area.minY) / area.height * body.height,
                        width: window.frame.width / area.width * body.width,
                        height: window.frame.height / area.height * body.height)
                    draw(window: window, in: part.intersection(body).insetBy(dx: 2, dy: 2), fill: true)
                }
            } else {
                draw(window: tile.windows[0], in: body, fill: false)
            }
            drawCaption(tile, in: NSRect(x: frame.minX + SwitcherLayout.inset, y: body.maxY + 8,
                                         width: frame.width - SwitcherLayout.inset * 2, height: 18))

            if !tile.isGroup { drawBadge(tile.windows[0], in: body) }
            if showsControls, query == nil, i < Key.digits.count { drawNumber(i + 1, in: frame) }
            if showsControls, i == hovered, !tile.isGroup {
                drawButton("xmark.circle.fill", "Закрыть", closeRect(i))
                drawButton("minus.circle.fill", "Свернуть", minimizeRect(i))
            }
        }
    }

    private func drawHints() {
        let text = query == nil
            ? "Tab, стрелки — выбор · 1–9 — открыть · Delete — закрыть · M — свернуть · H — скрыть · Q — выйти · S — поиск · Esc — отмена"
            : "Стрелки — выбор · Enter — открыть · Delete — стереть · Esc — отмена"
        let style = NSMutableParagraphStyle()
        style.alignment = .center
        style.lineBreakMode = .byTruncatingTail
        let rect = NSRect(x: SwitcherLayout.padding, y: bounds.height - SwitcherLayout.padding - 12,
                          width: bounds.width - SwitcherLayout.padding * 2, height: 16)
        (text as NSString).draw(in: rect, withAttributes: [
            .font: NSFont.systemFont(ofSize: 11), .foregroundColor: NSColor.secondaryLabelColor, .paragraphStyle: style,
        ])
    }

    /// Номер плитки — подсказка для выбора цифрой.
    private func drawNumber(_ number: Int, in frame: NSRect) {
        let pill = NSRect(x: frame.maxX - 22, y: frame.minY + 4, width: 18, height: 18)
        NSColor(white: 0, alpha: 0.55).setFill()
        NSBezierPath(ovalIn: pill).fill()
        let text = "\(number)" as NSString
        let attributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.monospacedDigitSystemFont(ofSize: 10, weight: .semibold), .foregroundColor: NSColor.white,
        ]
        let size = text.size(withAttributes: attributes)
        text.draw(at: NSPoint(x: pill.midX - size.width / 2, y: pill.midY - size.height / 2), withAttributes: attributes)
    }

    private func drawSearchField(_ query: String) {
        let field = NSRect(x: SwitcherLayout.padding, y: SwitcherLayout.padding - 8, width: bounds.width - SwitcherLayout.padding * 2, height: 32)
        NSColor.labelColor.withAlphaComponent(0.08).setFill()
        NSBezierPath(roundedRect: field, xRadius: 16, yRadius: 16).fill()
        let text = query.isEmpty ? "Поиск по названию окна или приложения" : query + "▏"
        (("⌕  " + text) as NSString).draw(at: NSPoint(x: field.minX + 14, y: field.minY + 7), withAttributes: [
            .font: NSFont.systemFont(ofSize: 14),
            .foregroundColor: query.isEmpty ? NSColor.secondaryLabelColor : NSColor.labelColor,
        ])
        if tiles.isEmpty {
            ("Ничего не найдено" as NSString).draw(at: NSPoint(x: field.minX + 14, y: field.maxY + 14), withAttributes: [
                .font: NSFont.systemFont(ofSize: 13), .foregroundColor: NSColor.secondaryLabelColor,
            ])
        }
    }

    /// Пометка, где находится окно, если его не видно на экране.
    private func drawBadge(_ window: WindowInfo, in body: NSRect) {
        let text: String
        if window.hidden { text = "Скрыто" }
        else if window.minimized { text = "Свёрнуто" }
        else if let space = window.space { text = "Стол \(space)" }
        else { return }
        let attributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 10, weight: .semibold), .foregroundColor: NSColor.white,
        ]
        let size = (text as NSString).size(withAttributes: attributes)
        let pill = NSRect(x: body.maxX - size.width - 16, y: body.maxY - 22, width: size.width + 12, height: 17)
        NSColor(white: 0, alpha: 0.65).setFill()
        NSBezierPath(roundedRect: pill, xRadius: 8.5, yRadius: 8.5).fill()
        (text as NSString).draw(at: NSPoint(x: pill.minX + 6, y: pill.minY + 2), withAttributes: attributes)
    }

    private func drawCaption(_ tile: Tile, in rect: NSRect) {
        let style = NSMutableParagraphStyle()
        style.lineBreakMode = .byTruncatingTail
        let attributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 12, weight: .medium),
            .foregroundColor: NSColor.labelColor, .paragraphStyle: style,
        ]
        let title = tile.title as NSString
        let icon = tile.isGroup ? nil : tile.windows[0].icon
        let iconWidth: CGFloat = icon == nil ? 0 : 23
        let textWidth = min(ceil(title.size(withAttributes: attributes).width), rect.width - iconWidth)
        let x = rect.midX - (textWidth + iconWidth) / 2
        if let icon { draw(image: icon, in: NSRect(x: x, y: rect.midY - 9, width: 18, height: 18)) }
        title.draw(in: NSRect(x: x + iconWidth, y: rect.minY + 1, width: textWidth + 1, height: 16),
                   withAttributes: attributes)
    }

    private func drawButton(_ name: String, _ label: String, _ rect: NSRect) {
        let config = NSImage.SymbolConfiguration(paletteColors: [.white, NSColor(white: 0.25, alpha: 0.9)])
            .applying(.init(pointSize: 18, weight: .semibold))
        if let symbol = NSImage(systemSymbolName: name, accessibilityDescription: label)?
            .withSymbolConfiguration(config) {
            draw(image: symbol, in: rect)
        }
    }

    private func draw(window: WindowInfo, in rect: NSRect, fill: Bool) {
        guard rect.width > 0, rect.height > 0 else { return }
        let image = thumbnails[window.id]
        var target = rect
        if let image, !fill {
            let scale = min(rect.width / CGFloat(image.width), rect.height / CGFloat(image.height))
            let size = NSSize(width: CGFloat(image.width) * scale, height: CGFloat(image.height) * scale)
            target = NSRect(x: rect.midX - size.width / 2, y: rect.midY - size.height / 2,
                            width: size.width, height: size.height)
        }
        let shape = NSBezierPath(roundedRect: target, xRadius: 8, yRadius: 8)

        NSGraphicsContext.saveGraphicsState()
        let shadow = NSShadow()
        shadow.shadowColor = NSColor.black.withAlphaComponent(0.3)
        shadow.shadowBlurRadius = 8
        shadow.shadowOffset = NSSize(width: 0, height: -3)
        shadow.set()
        NSColor.windowBackgroundColor.setFill()
        shape.fill()
        NSGraphicsContext.restoreGraphicsState()

        NSGraphicsContext.saveGraphicsState()
        shape.addClip()
        if let image {
            draw(image: NSImage(cgImage: image, size: .zero), in: target)
        } else if let icon = window.icon {
            let side = min(48, target.width * 0.6, target.height * 0.6)
            draw(image: icon, in: NSRect(x: target.midX - side / 2, y: target.midY - side / 2, width: side, height: side))
        }
        NSGraphicsContext.restoreGraphicsState()

        NSColor.separatorColor.setStroke()
        shape.lineWidth = 0.5
        shape.stroke()
    }

    private func draw(image: NSImage, in rect: NSRect) {
        image.draw(in: rect, from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
    }
}
