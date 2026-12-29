import Foundation

/// Вызывает `then`, как только выполнится условие, но не позже `timeout`.
/// Приложения реагируют с разной скоростью: фиксированная пауза то мала, то велика.
@MainActor
public func waitUntil(timeout: TimeInterval, _ condition: @escaping @MainActor () -> Bool,
                      then: @escaping @MainActor () -> Void) {
    let deadline = Date().addingTimeInterval(timeout)
    @MainActor func check() {
        if condition() || Date() >= deadline { return then() }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.03) { MainActor.assumeIsolated { check() } }
    }
    // Первая проверка — на следующем обороте цикла: состояние приложений обновляется через него.
    DispatchQueue.main.async { MainActor.assumeIsolated { check() } }
}
