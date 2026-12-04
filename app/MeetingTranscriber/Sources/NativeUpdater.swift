#if !APPSTORE
import AppKit
import Sparkle

/// Pure policy shared by the real install path and regression tests.
enum UpdateInstallPolicy {
    static func canInstall(recording: Bool, processing: Bool, pending: Bool, naming: Bool) -> Bool {
        !recording && !processing && !pending && !naming
    }
}

@MainActor
final class NativeUpdater: NSObject, SPUUpdaterDelegate {
    private weak var appState: AppState?
    private var controller: SPUStandardUpdaterController?
    private var pendingInstall: Task<Void, Never>?
    private var resumeWatching = false
    private var installLocked = false

    func start(appState: AppState) {
        guard controller == nil else { return }
        self.appState = appState
        let controller = SPUStandardUpdaterController(
            startingUpdater: false, updaterDelegate: self, userDriverDelegate: nil
        )
        self.controller = controller
        appState.updateChecker.nativeCheck = { [weak self] in self?.check() }
        controller.startUpdater()
        syncPreferences()
    }

    func syncPreferences() {
        guard let appState, let controller else { return }
        let development = Bundle.main.bundleIdentifier?.hasSuffix(".dev") == true
        controller.updater.automaticallyChecksForUpdates = appState.settings.checkForUpdates && !development
        controller.updater.automaticallyDownloadsUpdates = false
        controller.updater.resetUpdateCycleAfterShortDelay()
    }

    private func check() {
        guard let controller, !installLocked, pendingInstall == nil else { return }
        guard controller.updater.canCheckForUpdates else { return }
        controller.checkForUpdates(nil)
    }

    func allowedChannels(for updater: SPUUpdater) -> Set<String> {
        appState?.settings.includePreReleases == true ? ["beta"] : []
    }

    func updater(_ updater: SPUUpdater, didFindValidUpdate item: SUAppcastItem) {
        guard let checker = appState?.updateChecker,
              let url = URL(string: "https://github.com/TheCuriousProcrastinator/meeting-transcriber/releases") else { return }
        checker.lastError = nil
        checker.lastCheckDate = Date()
        checker.availableUpdate = ReleaseInfo(
            tagName: "v\(item.displayVersionString)",
            name: item.displayVersionString,
            prerelease: item.channel != nil,
            htmlURL: url,
            dmgURL: nil
        )
    }

    func updaterDidNotFindUpdate(_ updater: SPUUpdater, error: any Error) {
        appState?.updateChecker.availableUpdate = nil
        appState?.updateChecker.lastError = nil
        appState?.updateChecker.lastCheckDate = Date()
    }

    private func acquireInstallLock() -> Bool {
        guard let appState else { return false }
        let queue = appState.pipeline.queue
        guard UpdateInstallPolicy.canInstall(
            recording: appState.watching.hasRecordingWorkForUpdate,
            processing: queue.isProcessing || !queue.activeJobs.isEmpty,
            pending: !queue.pendingJobs.isEmpty,
            naming: !queue.pendingSpeakerNamingJobs.isEmpty
        ) else { return false }
        let wasWatching = appState.isWatching
        guard appState.watching.lockForUpdate() else { return false }
        appState.pipeline.updateLocked = true
        installLocked = true
        resumeWatching = wasWatching
        if wasWatching {
            UserDefaults.standard.set(true, forKey: "resumeWatchingAfterUpdate")
        }
        return true
    }

    func updater(
        _ updater: SPUUpdater,
        shouldPostponeRelaunchForUpdate item: SUAppcastItem,
        untilInvokingBlock installHandler: @escaping () -> Void
    ) -> Bool {
        // Development never installs a production update (separate local feed).
        if installLocked { return false }
        if acquireInstallLock() { return false }
        pendingInstall?.cancel()
        appState?.updateChecker.nativeInstallWaiting = true
        pendingInstall = Task { @MainActor [weak self] in
            while !Task.isCancelled {
                guard let self else { return }
                if self.acquireInstallLock() {
                    self.pendingInstall = nil
                    self.appState?.updateChecker.nativeInstallWaiting = false
                    installHandler()
                    return
                }
                do { try await Task.sleep(for: .seconds(1)) } catch { return }
            }
        }
        return true
    }

    func updater(_ updater: SPUUpdater, didAbortWithError error: any Error) {
        pendingInstall?.cancel()
        pendingInstall = nil
        appState?.updateChecker.nativeInstallWaiting = false
        guard installLocked, let appState else { return }
        installLocked = false
        appState.watching.unlockAfterUpdateFailure()
        appState.pipeline.updateLocked = false
        UserDefaults.standard.removeObject(forKey: "resumeWatchingAfterUpdate")
        if resumeWatching { appState.watching.toggleWatching(userInitiated: false) }
        resumeWatching = false
    }
}
#endif
