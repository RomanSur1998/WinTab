import AppKit

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
if CommandLine.arguments.count == 3, CommandLine.arguments[1] == "--demo" {
    renderDemo(to: CommandLine.arguments[2])
    exit(0)
}
let delegate = AppDelegate()
app.delegate = delegate
app.run()
