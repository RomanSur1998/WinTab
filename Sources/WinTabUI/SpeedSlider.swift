import SwiftUI
import WinTabSupport

/// Ползунок скорости трекпада: ходит по ступеням, а в настройки пишет сам множитель.
struct SpeedSlider: View {
    @AppStorage(Pref.speed) private var speed = Pref.Default.speed

    /// Ступени неравномерные: на малых скоростях разница заметнее.
    private static let levels = [0.6, 0.8, 1.0, 1.4, 2.0, 2.5, 3.0, 4.0, 5.0, 6.5, 8.0]

    /// Номер ближайшей ступени — на случай значения, которого нет в списке.
    private var level: Binding<Double> {
        Binding(
            get: {
                let nearest = Self.levels.indices.min { abs(Self.levels[$0] - speed) < abs(Self.levels[$1] - speed) }
                return Double(nearest ?? 0)
            },
            set: { speed = Self.levels[Int($0.rounded())] })
    }

    var body: some View {
        HStack {
            Image(systemName: "tortoise").foregroundStyle(.secondary)
            Slider(value: level, in: 0...Double(Self.levels.count - 1), step: 1) { Text("Скорость трекпада") }
                .labelsHidden()
            Image(systemName: "hare").foregroundStyle(.secondary)
            Text("\(Int(level.wrappedValue) + 1)").font(.caption).monospacedDigit().foregroundStyle(.secondary)
        }
    }
}
