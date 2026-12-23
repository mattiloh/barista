import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    private let controller = MenuController()

    func applicationDidFinishLaunching(_ notification: Notification) { controller.install() }
    func applicationWillTerminate(_ notification: Notification) { controller.keepAwake.stop() }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory) // menu bar only, no Dock icon
app.run()
