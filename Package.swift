// swift-tools-version:6.0
import PackageDescription

let package = Package(
    name: "WinTab",
    platforms: [.macOS(.v14)],
    targets: [
        // Чистая логика без AppKit — всё, что можно проверить тестами.
        .target(name: "WinTabCore"),
        // Настройки и лог.
        .target(name: "WinTabSupport", dependencies: ["WinTabCore"]),
        // Окна и рабочие столы: Accessibility, ScreenCaptureKit и приватные вызовы.
        .target(name: "WinTabSystem", dependencies: ["WinTabCore", "WinTabSupport"], linkerSettings: [
            .unsafeFlags(["-F", "/System/Library/PrivateFrameworks", "-framework", "SkyLight"]),
        ]),
        // Клавиатура и трекпад → команды.
        .target(name: "WinTabInput", dependencies: ["WinTabCore", "WinTabSupport"]),
        // Панель переключателя.
        .target(name: "WinTabSwitcher", dependencies: ["WinTabCore", "WinTabSupport", "WinTabSystem"]),
        // Строка меню и настройки.
        .target(name: "WinTabUI", dependencies: ["WinTabCore", "WinTabSupport"]),
        // Сборка модулей в приложение.
        .executableTarget(name: "WinTab", dependencies: [
            "WinTabCore", "WinTabSupport", "WinTabSystem", "WinTabInput", "WinTabSwitcher", "WinTabUI",
        ]),
        .testTarget(name: "WinTabCoreTests", dependencies: ["WinTabCore"]),
        .testTarget(name: "WinTabSystemTests", dependencies: ["WinTabCore", "WinTabSupport", "WinTabSystem"]),
    ]
)
