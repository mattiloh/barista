import AppKit
import IOKit.pwr_mgt

/// Holds a macOS power assertion (the mechanism behind `caffeinate`) until a given time.
final class KeepAwake {
    private(set) var endDate: Date?
    private(set) var keepsDisplayOn: Bool
    var onChange: () -> Void = {}

    private var assertionID: IOPMAssertionID?
    private var timer: Timer?
    private var wakeObserver: NSObjectProtocol?

    init(keepsDisplayOn: Bool = false) {
        self.keepsDisplayOn = keepsDisplayOn
        // Timers pause while the Mac sleeps (e.g. lid closed), so re-check the clock on wake.
        wakeObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification, object: nil, queue: .main
        ) { [weak self] _ in
            guard let self, let endDate = self.endDate else { return }
            self.hold(until: endDate)
        }
    }

    deinit {
        if let wakeObserver { NSWorkspace.shared.notificationCenter.removeObserver(wakeObserver) }
        release()
    }

    var isActive: Bool { endDate != nil }

    /// Whole minutes left, rounded up so it never shows 0 while running. Nil when off.
    var minutesLeft: Int? {
        endDate.map { max(1, Int(($0.timeIntervalSinceNow / 60).rounded(.up))) }
    }

    @discardableResult
    func start(for duration: TimeInterval) -> Bool {
        hold(until: Date(timeIntervalSinceNow: duration))
    }

    func stop() {
        release()
        endDate = nil
        onChange()
    }

    @discardableResult
    func setKeepsDisplayOn(_ value: Bool) -> Bool {
        keepsDisplayOn = value
        guard let endDate else { return true }
        return hold(until: endDate)
    }

    @discardableResult
    private func hold(until date: Date) -> Bool {
        let remaining = date.timeIntervalSinceNow
        guard remaining > 0 else {
            stop()
            return true
        }

        let type = keepsDisplayOn
            ? kIOPMAssertionTypePreventUserIdleDisplaySleep // also keeps the system awake
            : kIOPMAssertionTypePreventUserIdleSystemSleep
        var newID = IOPMAssertionID(0)
        // The timeout is a safety net: macOS drops the assertion even if our timer never fires.
        let result = IOPMAssertionCreateWithDescription(
            type as CFString, "Barista is keeping this Mac awake" as CFString,
            nil, nil, nil, remaining, kIOPMAssertionTimeoutActionRelease as CFString, &newID
        )
        guard result == kIOReturnSuccess else {
            stop()
            return false
        }

        release() // the new assertion is already held, so there is no gap
        assertionID = newID
        endDate = date

        let timer = Timer(timeInterval: remaining, repeats: false) { [weak self] _ in self?.stop() }
        RunLoop.main.add(timer, forMode: .common) // also fires while the menu is open
        self.timer = timer

        onChange()
        return true
    }

    private func release() {
        timer?.invalidate()
        timer = nil
        if let assertionID { IOPMAssertionRelease(assertionID) }
        assertionID = nil
    }
}
