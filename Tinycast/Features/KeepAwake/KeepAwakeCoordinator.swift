import Foundation

/// Owns the one activity that keeps the Mac awake, and the timer that ends it.
@MainActor
final class KeepAwakeCoordinator {
    private(set) var state: KeepAwakeState?
    private let appIndex: AppIndex
    private let paletteCoordinator: PaletteCoordinator
    /// Message-HUD presentation only.
    private unowned let core: AppCore
    private var activity: (any NSObjectProtocol)?
    private var expiry: Task<Void, Never>?

    init(appIndex: AppIndex, paletteCoordinator: PaletteCoordinator, core: AppCore) {
        self.appIndex = appIndex
        self.paletteCoordinator = paletteCoordinator
        self.core = core
    }

    func caffeinate() {
        begin(.indefinite)
    }

    /// Asks in root search when the fields don't hold a time, as a shortcut's never do.
    func caffeinate(for values: [String: String]) {
        guard let seconds = KeepAwakeDuration.seconds(from: values) else {
            guard let entry = CommandCatalog.entry(for: .caffeinateFor) else { return }
            paletteCoordinator.showArguments(of: entry, values: values)
            return
        }
        begin(.until(Date(timeIntervalSinceNow: seconds)))
        // The continuous clock counts time asleep, so a lid closed midway doesn't extend it.
        let end = ContinuousClock.now + .seconds(seconds)
        expiry = Task { [weak self] in
            try? await Task.sleep(until: end, clock: .continuous)
            guard !Task.isCancelled else { return }
            self?.end()
        }
    }

    func decaffeinate() {
        end()
        report(String(localized: "Decaffeinated"))
    }

    private func begin(_ state: KeepAwakeState) {
        end()
        activity = ProcessInfo.processInfo.beginActivity(
            options: [.idleSystemSleepDisabled, .idleDisplaySleepDisabled], reason: "Caffeinate")
        self.state = state
        let title = state.title(now: .now)
        appIndex.setSubtitle(title, for: .caffeinate)
        report(title)
    }

    /// A shortcut runs these with nothing open, where a hide would still reset palette state.
    private func report(_ message: String) {
        if paletteCoordinator.isVisible { paletteCoordinator.hidePalette() }
        core.showMessage(message)
    }

    private func end() {
        expiry?.cancel()
        expiry = nil
        if let activity { ProcessInfo.processInfo.endActivity(activity) }
        activity = nil
        state = nil
        appIndex.setSubtitle(nil, for: .caffeinate)
    }
}
