import AppKit
import ServiceManagement

final class MenuController: NSObject, NSMenuDelegate {
    static let displayKey = "keepsDisplayOn"

    let keepAwake: KeepAwake
    let menu = NSMenu()
    private let defaults: UserDefaults
    private var statusItem: NSStatusItem?
    private var selectedHours: Int?

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        keepAwake = KeepAwake(keepsDisplayOn: defaults.bool(forKey: Self.displayKey))
        super.init()
        menu.delegate = self
        menu.autoenablesItems = false
        keepAwake.onChange = { [weak self] in self?.refresh() }
        refresh()
    }

    func install() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.menu = menu
        statusItem = item
        refresh()
    }

    static func icon(active: Bool) -> NSImage? {
        let image = NSImage(
            systemSymbolName: active ? "cup.and.saucer.fill" : "cup.and.saucer",
            accessibilityDescription: active ? "Barista: keeping awake" : "Barista: off"
        )?.withSymbolConfiguration(.init(pointSize: 15, weight: .regular))
        image?.isTemplate = true // follows light and dark menu bars
        return image
    }

    var statusText: String {
        guard let endDate = keepAwake.endDate else { return "Off: Mac can sleep normally" }
        let minutes = max(1, Int((endDate.timeIntervalSinceNow / 60).rounded(.up)))
        let left = minutes < 60 ? "\(minutes)m" : "\(minutes / 60)h \(minutes % 60)m"
        return "Awake until \(Self.clock(endDate)) (\(left) left)"
    }

    private static func clock(_ date: Date) -> String {
        date.formatted(date: .omitted, time: .shortened)
    }

    // MARK: Menu

    func menuNeedsUpdate(_ menu: NSMenu) { rebuildMenu() }

    private func refresh() {
        if !keepAwake.isActive { selectedHours = nil }
        statusItem?.button?.image = Self.icon(active: keepAwake.isActive)
        statusItem?.button?.toolTip = keepAwake.endDate.map { "Awake until \(Self.clock($0))" } ?? "Barista: off"
        rebuildMenu()
    }

    private func rebuildMenu() {
        menu.removeAllItems()

        let status = NSMenuItem(title: statusText, action: nil, keyEquivalent: "")
        status.isEnabled = false
        menu.addItem(status)
        if keepAwake.isActive { add("Turn Off", #selector(turnOff), key: "0") }

        menu.addItem(.separator())
        let header = NSMenuItem(title: "Keep Awake For", action: nil, keyEquivalent: "")
        header.isEnabled = false
        menu.addItem(header)
        for hours in 1...8 {
            let item = add(hours == 1 ? "1 Hour" : "\(hours) Hours", #selector(pickHours), key: "\(hours)")
            item.tag = hours
            item.state = hours == selectedHours ? .on : .off
        }

        menu.addItem(.separator())
        add("Keep Display On Too", #selector(toggleDisplay)).state = keepAwake.keepsDisplayOn ? .on : .off
        add("Launch at Login", #selector(toggleLogin)).state = SMAppService.mainApp.status == .enabled ? .on : .off

        menu.addItem(.separator())
        add("Quit Barista", #selector(quit), key: "q")
    }

    @discardableResult
    private func add(_ title: String, _ action: Selector, key: String = "") -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
        item.target = self
        menu.addItem(item)
        return item
    }

    // MARK: Actions

    @objc private func pickHours(_ sender: NSMenuItem) {
        selectedHours = sender.tag
        if !keepAwake.start(for: Double(sender.tag) * 3600) { reportAssertionFailure() }
    }

    @objc private func turnOff() { keepAwake.stop() }

    @objc private func toggleDisplay() {
        let value = !keepAwake.keepsDisplayOn
        defaults.set(value, forKey: Self.displayKey)
        if !keepAwake.setKeepsDisplayOn(value) { reportAssertionFailure() }
        refresh()
    }

    @objc private func toggleLogin() {
        let service = SMAppService.mainApp
        do {
            if service.status == .enabled { try service.unregister() } else { try service.register() }
            if service.status == .requiresApproval { SMAppService.openSystemSettingsLoginItems() }
        } catch {
            alert("Couldn't change Launch at Login", error.localizedDescription)
        }
    }

    @objc private func quit() { NSApp.terminate(nil) }

    private func reportAssertionFailure() {
        alert("Couldn't keep the Mac awake", "macOS refused the request, so normal sleep settings apply.")
    }

    private func alert(_ title: String, _ detail: String) {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = detail
        NSApp.activate(ignoringOtherApps: true)
        alert.runModal()
    }
}
