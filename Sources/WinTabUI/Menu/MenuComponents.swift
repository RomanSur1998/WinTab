import SwiftUI
import WinTabCore

/// Кнопка раскладки: мини-экран с закрашенной зоной.
struct ZoneButton: View {
    let zone: SnapZone
    let title: String
    let action: () -> Void
    @State private var hovered = false

    var body: some View {
        Button(action: action) {
            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: 5).strokeBorder(Color.primary.opacity(hovered ? 0.7 : 0.3), lineWidth: 1)
                RoundedRectangle(cornerRadius: 3)
                    .fill(hovered ? Color.accentColor : Color.primary.opacity(0.35))
                    .frame(width: 46 * zone.unit.width - 2, height: 30 * zone.unit.height - 2)
                    .offset(x: 2 + 46 * zone.unit.minX + 1, y: 2 + 30 * zone.unit.minY + 1)
            }
            .frame(width: 50, height: 34)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovered = $0 }
        .help(title)
        .accessibilityLabel(title)
    }
}

/// Строка действия с подсветкой при наведении, как в системном меню.
struct Row: View {
    let icon: String
    let title: String
    var shortcut = ""
    let action: () -> Void
    @State private var hovered = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: icon).frame(width: 18)
                Text(title)
                Spacer()
                Text(shortcut).foregroundStyle(hovered ? Color.white.opacity(0.8) : .secondary)
            }
            .foregroundStyle(hovered ? Color.white : .primary)
            .padding(.horizontal, 8).padding(.vertical, 5)
            .background(RoundedRectangle(cornerRadius: 6).fill(hovered ? Color.accentColor : .clear))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovered = $0 }
    }
}
