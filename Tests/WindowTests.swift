import AppKit

@main
struct WindowTests {
    @MainActor static func main() throws {
        _ = NSApplication.shared
        NSApp.setActivationPolicy(.prohibited)
        if let path = ProcessInfo.processInfo.environment["LAUNCHER_TEST_ICON"] {
            NSApp.applicationIconImage = NSImage(contentsOfFile: path)
        }
        let example = try ProxyEndpoint("localhost", "8080")
        let sample = ProxySnapshot(routes: Dictionary(uniqueKeysWithValues:
            Service.allCases.map { ($0, [ProxyRoute.http(example)]) }))
        let info = try Data(contentsOf: URL(fileURLWithPath: "Sources/Info.plist"))
        let plist = try PropertyListSerialization.propertyList(from: info, format: nil) as! [String: Any]
        let release = plist["LauncherRelease"] as! String
        precondition(release == "v1.0 Beta")
        let controller = SettingsWindow(config: .manual(example), previous: example, locked: false,
                                        readProxy: { sample }, isRunning: { false }, release: release)
        let view = controller.window!.contentView!
        func descendants(_ v: NSView) -> [NSView] { [v] + v.subviews.flatMap(descendants) }
        let onboarding = SettingsWindow(config: .automatic, previous: nil, locked: false, initialSetup: true,
                                        readProxy: { sample }, isRunning: { false }, release: release)
        let first = onboarding.window!.contentView!
        first.layoutSubtreeIfNeeded()
        let labels = descendants(first).compactMap { $0 as? NSTextField }
        precondition(labels.contains { $0.stringValue.contains("首次设置") && $0.stringValue.contains(release) })
        precondition(labels.contains { $0.stringValue == example.address })
        precondition(labels.contains { $0.stringValue.contains("4 秒") })
        precondition(labels.filter { $0.isEditable }.allSatisfy { $0.isHiddenOrHasHiddenAncestor })
        let switcher = descendants(first).compactMap { $0 as? NSSegmentedControl }.first!
        switcher.selectedSegment = 1
        _ = switcher.sendAction(switcher.action, to: switcher.target)
        precondition(descendants(first).compactMap { $0 as? NSTextField }.filter { $0.isEditable && $0.isEnabled }.count == 2)
        switcher.selectedSegment = 0
        _ = switcher.sendAction(switcher.action, to: switcher.target)
        first.layoutSubtreeIfNeeded()
        func preview(_ view: NSView, _ name: String, dark: Bool = false) throws {
            guard let path = ProcessInfo.processInfo.environment["LAUNCHER_PREVIEW"] else { return }
            guard let window = view.window else { return }
            window.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
            view.wantsLayer = true
            view.needsDisplay = true
            view.layoutSubtreeIfNeeded()
            view.displayIfNeeded()
            let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds)!
            view.cacheDisplay(in: view.bounds, to: rep)
            let url = URL(fileURLWithPath: path).deletingPathExtension().appendingPathExtension(name + ".png")
            try rep.representation(using: .png, properties: [:])!.write(to: url)
        }
        try preview(first, "auto")
        try preview(first, "auto-dark", dark: true)
        try preview(view, "manual-dark", dark: true)
        try preview(view, "manual")
        #if compiler(>=6.2)
        if #available(macOS 26, *) {
            let surfaces = descendants(first).compactMap { $0 as? NSGlassEffectView }.filter { $0.contentView is NSButton }
            precondition(surfaces.count == 2)
            precondition(onboarding.window?.defaultButtonCell?.keyEquivalent == "\r")
            #if compiler(>=6.4)
            if #available(macOS 27, *) {
                precondition(surfaces.allSatisfy { $0.effectIsInteractive })
                precondition(switcher.role == .valueSelection)
            }
            #endif
        }
        #endif
        print("PASS: onboarding and manual toggle")
        let controls = descendants(view)
        func button(_ name: String) -> NSButton {
            descendants(view).compactMap { $0 as? NSButton }.first { $0.title == name }!
        }
        let fields = controls.compactMap { $0 as? NSTextField }.filter { $0.isEditable }
        precondition(fields.count == 2 && fields.allSatisfy(\.isEnabled))
        var draft: LauncherConfiguration?
        controller.onSubmit = { config, testing, _ in
            precondition(testing)
            draft = config
        }
        button("测试连接").performClick(nil)
        precondition(draft == .manual(example))
        button("恢复自动").performClick(nil)
        precondition(fields.allSatisfy { !$0.isEnabled && $0.stringValue.isEmpty })
        button("测试连接").performClick(nil)
        precondition(draft == .automatic)
        controller.update("Checking", busy: true)
        precondition(!button("测试连接").isEnabled)
        controller.update(ProbeReport(listening: true, results: [.authentication:.reachable, .models:.reachable, .tasks:.timeout]).summary + "\n" + LauncherError.conflict.message, feedback: .warning)
        try preview(view, "warning")
        view.layoutSubtreeIfNeeded()
        for c in descendants(view) where (c is NSButton || c is NSTextField) && !c.isHiddenOrHasHiddenAncestor {
            let rect = c.convert(c.bounds, to: view)
            if let button = c as? NSButton { precondition(rect.width > 20 && rect.height >= 20, "Invalid button frame: \(button.title) \(rect)") }
            precondition(view.bounds.insetBy(dx: -1, dy: -1).contains(rect), "Out of bounds: \(rect) in \(view.bounds)")
        }
        print("PASS: settings controls and layout \(view.bounds.size)")
    }
}
