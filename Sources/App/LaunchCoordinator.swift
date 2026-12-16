import AppKit

@MainActor
final class LaunchCoordinator: NSObject, NSApplicationDelegate {
    private let store = ConfigurationStore()
    private var panel: SettingsWindow?
    private var task: Task<Void, Never>?
    private var progress: StartupProgress?
    private var feedbackTask: Task<Void, Never>?
    private var requestedDuringOpen = false
    private var wantsSettings = LaunchCoordinator.optionHeld || CommandLine.arguments.contains("--settings")
    private static var optionHeld: Bool {
        NSEvent.modifierFlags.contains(.option) ||
            CGEventSource.flagsState(.combinedSessionState).contains(.maskAlternate)
    }
    private var opening = false

    func applicationWillFinishLaunching(_ notification: Notification) {
        wantsSettings = wantsSettings || Self.optionHeld
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        let app = Gemini.running
        let repeated = store.takeQuickReopen()
        switch LaunchPolicy.entry(settings: wantsSettings || Self.optionHeld, running: app != nil,
                                  needsSetup: store.needsSetup, repeated: repeated) {
        case .settings: present(); return
        case .activate: if let app { activate(app); return }
        case .prepare: break
        }
        do {
            let config = try store.load()
            start(config, testing: false, saving: false, saveOnly: false)
        } catch { present(error) }
    }
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        requestSettings()
        return false
    }

    private func requestSettings() {
        if let panel { panel.bringForward(); return }
        if opening {
            requestedDuringOpen = true
            return
        }
        task?.cancel()
        present()
    }

    private func scheduleFeedback() {
        feedbackTask?.cancel()
        feedbackTask = Task { [weak self] in
            do { try await Task.sleep(for: .seconds(1)) } catch { return }
            guard let self, self.panel == nil else { return }
            let indicator = StartupProgress()
            indicator.onSettings = { [weak self] in self?.requestSettings() }
            indicator.onCancel = { [weak self] in
                self?.task?.cancel()
                NSApp.terminate(nil)
            }
            self.progress = indicator
            indicator.show(opening: self.opening)
        }
    }

    private func hideFeedback() {
        feedbackTask?.cancel()
        progress?.dismiss()
        progress = nil
    }

    private func present(_ error: Error? = nil, detail: String = "", successful: Bool = false) {
        hideFeedback()
        let reason = error as? LauncherError
        var message = reason?.message
        if !detail.isEmpty { message = detail + (reason.map { "\n" + $0.message } ?? "") }
        if panel == nil {
            let config: LauncherConfiguration
            var locked = false
            do { config = try store.load() }
            catch {
                config = .automatic
                let issue = error as? LauncherError ?? .invalidConfiguration
                locked = issue == .newerConfiguration
                message = issue.message
            }
            panel = SettingsWindow(config: config, previous: store.previous, locked: locked, initialSetup: store.needsSetup)
            panel?.onCancel = { [weak self] in
                self?.task?.cancel()
                NSApp.terminate(nil)
            }
            panel?.onSubmit = { [weak self] config, testing, saveOnly in
                self?.start(config, testing: testing, saving: !testing, saveOnly: saveOnly)
            }
        }
        panel?.present(message, feedback: successful && reason == nil ? .success : .warning)
    }

    private func activate(_ app: NSRunningApplication) {
        hideFeedback()
        let known = (try? store.load()).flatMap { config -> Bool? in
            guard let endpoint = try? SystemProxyResolver.snapshot().select(config) else { return nil }
            return store.defaults.string(forKey: "lastLaunch") == Gemini.key(app, endpoint, config)
        } ?? false
        if !known {
            let alert = NSAlert()
            alert.messageText = "Gemini 已在运行"
            alert.informativeText = "本次只切回已有窗口。若要应用代理，请先保存工作并按 ⌘Q 完全退出 Gemini，再打开启动器。"
            alert.addButton(withTitle: "切回 Gemini")
            alert.addButton(withTitle: "代理设置…")
            NSApp.activate(ignoringOtherApps: true)
            if alert.runModal() == .alertSecondButtonReturn { present(); return }
        }
        store.armQuickReopen()
        app.activate(options: [.activateAllWindows])
        NSApp.terminate(nil)
    }

    private func start(_ config: LauncherConfiguration, testing: Bool, saving: Bool, saveOnly: Bool) {
        guard !opening else { return }
        task?.cancel()
        if panel == nil { scheduleFeedback() }
        task = Task {
            guard !Task.isCancelled else { return }
            do {
                let target = testing || saveOnly ? nil : try Gemini.locate()
                let snapshot = SystemProxyResolver.snapshot()
                let endpoint: ProxyEndpoint
                var limitation: LauncherError?
                do { endpoint = try snapshot.select(config) }
                catch let reason as LauncherError {
                    guard testing, let manual = config.manualEndpoint else { throw reason }
                    endpoint = manual
                    limitation = reason
                }
                panel?.update("正在检查 \(endpoint.address)…", busy: true)
                let report = await ConnectivityProbe.run(endpoint, full: testing)
                guard !Task.isCancelled else { return }
                if panel == nil && Self.optionHeld { present(); return }
                let action = try LaunchPolicy.finish(testing: testing, report: report, saveOnly: saveOnly,
                                                     running: Gemini.running != nil, configuration: config,
                                                     endpoint: endpoint, current: SystemProxyResolver.snapshot())
                if action == .report {
                    present(limitation, detail: report.summary, successful: report.ready && report.results.values.allSatisfy { $0 == .reachable })
                    return
                }
                if saving { try store.save(config) }
                if action == .saveOnly { NSApp.terminate(nil); return }
                if let running = Gemini.running { activate(running); return }
                if action == .activate { NSApp.terminate(nil); return }
                guard let target else { throw LauncherError.geminiNotFound }
                opening = true
                progress?.show(opening: true)
                panel?.update("正在启动 Gemini…", busy: true, opening: true)
                let started = Date()
                let app = try await Gemini.open(target, endpoint: endpoint)
                if let date = app.launchDate, date >= started {
                    store.record(Gemini.key(app, endpoint, config), endpoint: endpoint)
                }
                opening = false
                if requestedDuringOpen {
                    requestedDuringOpen = false
                    present()
                    return
                }
                store.armQuickReopen()
                NSApp.terminate(nil)
            } catch {
                opening = false
                requestedDuringOpen = false
                if !Task.isCancelled { present(error) }
            }
        }
    }
}
