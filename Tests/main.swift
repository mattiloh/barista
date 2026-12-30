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
for hours in MenuController.hourOptions {
    let title = hours == 1 ? "1 Hour" : "\(hours) Hours"
    click(title)
    let left = controller.keepAwake.endDate?.timeIntervalSinceNow ?? 0
    check("\(title): one assertion, right end time, ticked", heldTypes() == system
        && abs(left - Double(hours) * 3600) < 2 && controller.menu.item(withTitle: title)?.state == .on)
}
print("      ", controller.statusText)
check("24 hours ends tomorrow", controller.statusText.contains("tomorrow"))
let end = controller.keepAwake.endDate
click("Keep Display On Too")
check("display option swaps the assertion, keeps end time", heldTypes() == display && controller.keepAwake.endDate == end)
click("Keep Display On Too")
check("display option off again", heldTypes() == system)
click("Turn Off")
check("turn off releases", heldTypes().isEmpty && !controller.keepAwake.isActive && !has("Turn Off"))

check("off has no time", controller.keepAwake.minutesLeft == nil)
controller.keepAwake.start(for: 1)
check("short session holds", heldTypes() == system)
RunLoop.main.run(until: Date(timeIntervalSinceNow: 1.5))
check("expires by itself", heldTypes().isEmpty && !controller.keepAwake.isActive)

/// Total ink in the icon at 2x, as drawn on a Retina menu bar.
func ink(_ level: Double?) -> Int {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 36, pixelsHigh: 36, bitsPerSample: 8, samplesPerPixel: 4,
                               hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    MugIcon.image(level: level).draw(in: NSRect(x: 0, y: 0, width: 36, height: 36))
    NSGraphicsContext.restoreGraphicsState()
    return (0..<36 * 36).reduce(0) { $0 + Int((rep.colorAt(x: $1 % 36, y: $1 / 36)?.alphaComponent ?? 0) * 255) }
}
let amounts = [nil, 0, 0.25, 0.5, 0.75, 1].map(ink)
check("each level shows more coffee than the last", zip(amounts, amounts.dropFirst()).allSatisfy { $0 < $1 })
check("more than a mugful shows the same pill", ink(1.01) == ink(3) && ink(1.01) != ink(1))

// The real menu bar button (visible for a moment while the tests run).
controller.install()
let button = controller.statusItem!.button!
button.appearance = NSAppearance(named: .aqua) // dark on light, so the snapshots are readable
var shots: [NSBitmapImageRep] = []
func snapshot() {
    button.layoutSubtreeIfNeeded()
    let rep = button.bitmapImageRepForCachingDisplay(in: button.bounds)!
    button.cacheDisplay(in: button.bounds, to: rep)
    shots.append(rep)
}
check("button: no text when off", button.title.isEmpty && button.image != nil)
snapshot()
for (minutes, expected) in [(1440, "24h"), (481, "9h"), (480, "8h"), (300, "5h"), (121, "3h"), (120, "2h"), (61, "2h"), (60, "1h"), (59, "59m"), (15, "15m"), (1, "1m")] {
    controller.keepAwake.start(for: Double(minutes) * 60)
    check("button: \(minutes) min left shows \(expected)", button.title == expected)
    snapshot()
}
controller.keepAwake.start(for: 45 * 60 + 0.5)
let before = button.title
RunLoop.main.run(until: Date(timeIntervalSinceNow: 2))
check("button counts down by itself", before == "46m" && button.title == "45m")
controller.keepAwake.stop()
check("button: text gone after turning off", button.title.isEmpty)

// Optional: save the button snapshots side by side at 3x.
if CommandLine.arguments.count > 1 {
    let width = shots.reduce(CGFloat(0)) { $0 + $1.size.width * 3 + 20 }
    let canvas = NSImage(size: NSSize(width: width, height: 90), flipped: false) { rect in
        NSColor(white: 0.8, alpha: 1).setFill()
        rect.fill()
        var x: CGFloat = 10
        for shot in shots {
            shot.draw(in: NSRect(x: x, y: 10, width: shot.size.width * 3, height: shot.size.height * 3))
            x += shot.size.width * 3 + 20
        }
        return true
    }
    let png = NSBitmapImageRep(data: canvas.tiffRepresentation!)!.representation(using: .png, properties: [:])!
    try! png.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
}
defaults.removePersistentDomain(forName: suite)
exit(failures == 0 ? 0 : 1)
