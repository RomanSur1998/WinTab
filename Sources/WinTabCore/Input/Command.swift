import CoreGraphics

/// Что пользователь попросил сделать — клавишами, жестом или мышью.
/// Источники ввода только выдают команды и не знают, кто их выполнит.
public enum Command: Equatable {
    case open(backward: Bool, currentAppOnly: Bool)
    case step(Int)
    case stepRow(Int)
    case slide(dx: Int, dy: Int)
    case drag(dx: CGFloat, dy: CGFloat) // в точках панели, y вниз
    case commit
    case cancel
    case closeSelected
    case minimizeSelected
    case hideSelected
    case quitSelected
    case pick(Int) // выбрать плитку по номеру, с нуля
    case startSearch
    case type(String)
    case deleteBackward
    case snap(SnapArrow)
    case snapZone(SnapZone)
    case toggleDesktop
    case showDesktop
    case restoreDesktop
}
