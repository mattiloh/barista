// Drives the real menu and asks macOS which assertions this process holds.
import AppKit
import IOKit.pwr_mgt

func heldTypes() -> [String] {
    var raw: Unmanaged<CFDictionary>?
    guard IOPMCopyAssertionsByProcess(&raw) == kIOReturnSuccess,
          let all = raw?.takeRetainedValue() as? [NSNumber: [[String: Any]]] else { return ["<unreadable>"] }
    return (all[NSNumber(value: getpid())] ?? []).compactMap { $0[kIOPMAssertionTypeKey] as? String }
}

var failures = 0
func check(_ name: String, _ ok: Bool) {
    print(ok ? "ok   " : "FAIL ", name)
    if !ok { failures += 1 }
}

_ = NSApplication.shared
let suite = "local.barista.tests"
let defaults = UserDefaults(suiteName: suite)!
defaults.removePersistentDomain(forName: suite)
let controller = MenuController(defaults: defaults)
func click(_ title: String) { controller.menu.performActionForItem(at: controller.menu.indexOfItem(withTitle: title)) }
func has(_ title: String) -> Bool { controller.menu.indexOfItem(withTitle: title) >= 0 }

let system = [kIOPMAssertionTypePreventUserIdleSystemSleep as String]
let display = [kIOPMAssertionTypePreventUserIdleDisplaySleep as String]

check("starts off", heldTypes().isEmpty && !has("Turn Off"))
for hours in 1...8 {
    let title = hours == 1 ? "1 Hour" : "\(hours) Hours"
    click(title)
    let left = controller.keepAwake.endDate?.timeIntervalSinceNow ?? 0
    check("\(title): one assertion, right end time, ticked", heldTypes() == system
        && abs(left - Double(hours) * 3600) < 2 && controller.menu.item(withTitle: title)?.state == .on)
}
print("      ", controller.statusText)
let end = controller.keepAwake.endDate
click("Keep Display On Too")
check("display option swaps the assertion, keeps end time", heldTypes() == display && controller.keepAwake.endDate == end)
click("Keep Display On Too")
check("display option off again", heldTypes() == system)
click("Turn Off")
check("turn off releases", heldTypes().isEmpty && !controller.keepAwake.isActive && !has("Turn Off"))

controller.keepAwake.start(for: 1)
check("short session holds", heldTypes() == system)
RunLoop.main.run(until: Date(timeIntervalSinceNow: 1.5))
check("expires by itself", heldTypes().isEmpty && !controller.keepAwake.isActive)
check("both icons exist", MenuController.icon(active: true) != nil && MenuController.icon(active: false) != nil)

// Icon preview at 8x for a visual check: off on the left, on on the right.
if CommandLine.arguments.count > 1 {
    let canvas = NSImage(size: NSSize(width: 400, height: 200), flipped: false) { rect in
        NSColor.white.setFill(); rect.fill()
        for (index, active) in [false, true].enumerated() {
            let icon = MenuController.icon(active: active)!
            let size = NSSize(width: icon.size.width * 8, height: icon.size.height * 8)
            icon.draw(in: NSRect(x: CGFloat(index) * 200 + (200 - size.width) / 2, y: (200 - size.height) / 2,
                                 width: size.width, height: size.height))
        }
        return true
    }
    let png = NSBitmapImageRep(data: canvas.tiffRepresentation!)!.representation(using: .png, properties: [:])!
    try! png.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
}
defaults.removePersistentDomain(forName: suite)
exit(failures == 0 ? 0 : 1)
