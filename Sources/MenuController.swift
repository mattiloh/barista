import AppKit
import ServiceManagement

final class MenuController: NSObject, NSMenuDelegate {
    static let displayKey = "keepsDisplayOn"
    static let hourOptions = [1, 2, 4, 6, 8, 12, 24]
    /// A full mug in the menu bar. Longer sessions show a pill until they get down to a mugful.
    static let mugHours = 8

    let keepAwake: KeepAwake
    let menu = NSMenu()
    private let defaults: UserDefaults
    private(set) var statusItem: NSStatusItem?
    private var selectedHours: Int?
    private var buttonTimer: Timer?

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
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.menu = menu
        item.button?.imagePosition = .imageLeading
        item.button?.font = Self.timeFont
        statusItem = item
        refresh()
    }

    private static let timeFont: NSFont = {
        let font = NSFont.monospacedDigitSystemFont(ofSize: 12, weight: .medium)
        return font.fontDescriptor.withDesign(.rounded).flatMap { NSFont(descriptor: $0, size: 12) } ?? font
    }()

    /// Short time for the menu bar: hours rounded up ("3h"), then minutes in the last hour ("45m").
    static func shortTime(minutes: Int) -> String {
        minutes < 60 ? "\(minutes)m" : "\((minutes + 59) / 60)h"
    }

    private func updateButton() {
        let minutes = keepAwake.minutesLeft
        statusItem?.button?.image = MugIcon.image(level: minutes.map { Double($0) / Double(Self.mugHours * 60) })
        statusItem?.button?.title = minutes.map(Self.shortTime) ?? ""
    }

    /// Updates once a minute, right when the minutes left change. No timer when off.
    private func scheduleButtonUpdates() {
        buttonTimer?.invalidate()
        buttonTimer = nil
        guard let endDate = keepAwake.endDate, let minutes = keepAwake.minutesLeft else { return }
        let nextChange = endDate.addingTimeInterval(-Double(minutes - 1) * 60 + 0.1)
        let timer = Timer(fire: nextChange, interval: 60, repeats: true) { [weak self] _ in self?.updateButton() }
        timer.tolerance = 1
        RunLoop.main.add(timer, forMode: .common)
        buttonTimer = timer
    }

    var statusText: String {
        guard let endDate = keepAwake.endDate, let minutes = keepAwake.minutesLeft else { return "Off: Mac can sleep normally" }
        let left = minutes < 60 ? "\(minutes)m" : "\(minutes / 60)h \(minutes % 60)m"
        return "Awake until \(Self.clock(endDate)) (\(left) left)"
    }

    private static func clock(_ date: Date) -> String {
        let time = date.formatted(date: .omitted, time: .shortened)
        return Calendar.current.isDateInToday(date) ? time : "tomorrow \(time)"
    }

    // MARK: Menu

    func menuNeedsUpdate(_ menu: NSMenu) { rebuildMenu() }

    private func refresh() {
        if !keepAwake.isActive { selectedHours = nil }
        updateButton()
        scheduleButtonUpdates()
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
        for hours in Self.hourOptions {
            let item = add(hours == 1 ? "1 Hour" : "\(hours) Hours", #selector(pickHours), key: hours < 10 ? "\(hours)" : "")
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
