import AppKit

@MainActor
final class SettingsWindow: NSWindowController, NSWindowDelegate, NSTextFieldDelegate {
    enum Feedback { case guidance, working, success, warning }

    private static let width: CGFloat = 500
    private static let inset: CGFloat = 26
    private static let bodyWidth = width - inset * 2
    private let stack = NSStackView()
    private let group = ProxyGroup()
    private let mode = NSSegmentedControl(labels: ["自动", "手动"], trackingMode: .selectOne, target: nil, action: nil)
    private let host = NSTextField(string: "")
    private let port = NSTextField(string: "")
    private let manual = NSStackView()
    private let system = NSTextField(wrappingLabelWithString: "")
    private var previousRow: NSStackView?
    private let status = NSTextField(wrappingLabelWithString: "")
    private let stateIcon = NSImageView()
    private let runningNote = NSTextField(wrappingLabelWithString: "Gemini 正在运行。请保存工作并按 ⌘Q 退出，新设置将在下次启动时生效。")
    private let test = NSButton(title: "测试连接", target: nil, action: nil)
    private let save = NSButton(title: "保存并启动", target: nil, action: nil)
    private let reset = NSButton(title: "恢复自动", target: nil, action: nil)
    private let cancel = NSButton(title: "取消", target: nil, action: nil)
    private let spinner = NSProgressIndicator()
    var onSubmit: ((LauncherConfiguration, Bool, Bool) -> Void)?
    var onCancel: (() -> Void)?
    private let readProxy: () -> ProxySnapshot
    private let isRunning: () -> Bool
    private let locked: Bool
    private var saveOnly = false
    private var busy = false

    init(config: LauncherConfiguration, previous: ProxyEndpoint?, locked: Bool, initialSetup: Bool = false,
         readProxy: @escaping () -> ProxySnapshot = { SystemProxyResolver.snapshot() },
         isRunning: @escaping () -> Bool = { Gemini.running != nil },
         release: String? = Bundle.main.object(forInfoDictionaryKey: "LauncherRelease") as? String) {
        self.readProxy = readProxy
        self.isRunning = isRunning
        self.locked = locked
        let panel = NSWindow(contentRect: NSRect(x: 0, y: 0, width: Self.width, height: 460),
                             styleMask: [.titled, .closable, .fullSizeContentView], backing: .buffered, defer: false)
        super.init(window: panel)
        panel.title = "Gemini Launcher"
        panel.titleVisibility = .hidden
        panel.titlebarAppearsTransparent = true
        panel.isMovableByWindowBackground = true
        panel.collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary]
        panel.isReleasedWhenClosed = false
        panel.delegate = self

        let surface = SettingsSurface()
        panel.contentView = surface
        stack.orientation = .vertical
        stack.alignment = .centerX
        stack.spacing = 14
        stack.translatesAutoresizingMaskIntoConstraints = false
        surface.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.centerXAnchor.constraint(equalTo: surface.centerXAnchor),
            stack.topAnchor.constraint(equalTo: surface.topAnchor, constant: 26),
            stack.widthAnchor.constraint(equalToConstant: Self.bodyWidth)
        ])
        makeHeader(initialSetup: initialSetup, release: release)
        makeForm(config: config, previous: previous)
        makeFeedback()
        makeActions()
        NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(accessibilityChanged),
            name: NSWorkspace.accessibilityDisplayOptionsDidChangeNotification, object: nil)
        accessibilityChanged()
        refreshGuidance()
        panel.center()
    }

    required init?(coder: NSCoder) { nil }

    private func add(_ view: NSView, to parent: NSStackView, width: CGFloat = bodyWidth) {
        parent.addArrangedSubview(view)
        view.widthAnchor.constraint(equalToConstant: width).isActive = true
    }

    private func row(_ items: [NSView], spacing: CGFloat = 9) -> NSStackView {
        let row = NSStackView(views: items)
        row.orientation = .horizontal
        row.alignment = .centerY
        row.spacing = spacing
        return row
    }

    private func label(_ text: String, size: CGFloat = 13, weight: NSFont.Weight = .regular,
                       color: NSColor = .labelColor) -> NSTextField {
        let field = NSTextField(labelWithString: text)
        field.font = .systemFont(ofSize: size, weight: weight)
        field.textColor = color
        return field
    }

    private func symbol(_ name: String) -> NSImageView {
        let image = NSImageView()
        image.image = SettingsStyle.symbol(name)
        image.contentTintColor = .secondaryLabelColor
        image.widthAnchor.constraint(equalToConstant: 20).isActive = true
        image.setAccessibilityElement(false)
        return image
    }

    private func makeHeader(initialSetup: Bool, release: String?) {
        let icon = NSImageView()
        icon.image = Bundle.main.image(forResource: "Launcher") ?? NSApp.applicationIconImage
        icon.imageScaling = .scaleProportionallyUpOrDown
        icon.heightAnchor.constraint(equalToConstant: 82).isActive = true
        icon.setAccessibilityElement(false)
        add(icon, to: stack, width: 82)
        stack.setCustomSpacing(4, after: icon)
        let title = label("Gemini Launcher", size: 23, weight: .bold)
        stack.addArrangedSubview(title)
        stack.setCustomSpacing(5, after: title)
        let context = initialSetup ? "首次设置 · 确认代理，今后直接启动 Gemini" : "代理设置"
        let subtitle = label([release, context].compactMap { $0 }.joined(separator: "  ·  "),
                             color: .secondaryLabelColor)
        stack.addArrangedSubview(subtitle)
        stack.setCustomSpacing(22, after: subtitle)
    }

    private func makeForm(config: LauncherConfiguration, previous: ProxyEndpoint?) {
        let inside = Self.bodyWidth - 36
        group.boxType = .custom
        group.titlePosition = .noTitle
        group.cornerRadius = 18
        group.contentViewMargins = .zero
        let fields = NSStackView()
        fields.orientation = .vertical
        fields.alignment = .leading
        fields.spacing = 13
        fields.translatesAutoresizingMaskIntoConstraints = false
        let body = group.contentView!
        body.addSubview(fields)
        NSLayoutConstraint.activate([
            fields.topAnchor.constraint(equalTo: body.topAnchor, constant: 14),
            fields.bottomAnchor.constraint(equalTo: body.bottomAnchor, constant: -16),
            fields.centerXAnchor.constraint(equalTo: body.centerXAnchor)
        ])
        add(group, to: stack)
        func divider() -> NSBox {
            let divider = NSBox()
            divider.boxType = .separator
            return divider
        }
        mode.selectedSegment = config.mode == .automatic ? 0 : 1
        mode.target = self
        mode.action = #selector(changed)
        SettingsStyle.style(mode)
        mode.widthAnchor.constraint(equalToConstant: 164).isActive = true
        add(row([symbol("slider.horizontal.3"), label("代理模式", weight: .medium), NSView(), mode]),
            to: fields, width: inside)
        add(divider(), to: fields, width: inside)
        system.font = .monospacedDigitSystemFont(ofSize: 13, weight: .medium)
        system.alignment = .right
        system.preferredMaxLayoutWidth = inside - 116
        system.isSelectable = true
        let name = label("系统代理")
        name.setContentCompressionResistancePriority(.required, for: .horizontal)
        add(row([symbol("network"), name, NSView(), system]), to: fields, width: inside)
        system.widthAnchor.constraint(lessThanOrEqualToConstant: inside - 116).isActive = true
        if let previous {
            let last = label(previous.address, size: 12, color: .secondaryLabelColor)
            let history = row([symbol("clock"), label("上次启动", size: 12, color: .secondaryLabelColor), NSView(), last])
            previousRow = history
            add(history, to: fields, width: inside)
        }

        manual.orientation = .vertical
        manual.alignment = .leading
        manual.spacing = 12
        add(divider(), to: manual, width: inside)
        host.placeholderString = "127.0.0.1"
        port.placeholderString = "1–65535"
        host.stringValue = config.manualEndpoint?.host ?? ""
        port.stringValue = config.manualEndpoint.map { String($0.port) } ?? ""
        host.setAccessibilityLabel("本机代理地址")
        port.setAccessibilityLabel("代理端口")
        for input in [host, port] {
            input.delegate = self
            input.controlSize = .large
            input.font = .monospacedDigitSystemFont(ofSize: 13, weight: .regular)
            input.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
            #if compiler(>=6.2)
            if #available(macOS 26, *) { input.borderShape = .roundedRectangle }
            #endif
        }
        port.widthAnchor.constraint(equalToConstant: 96).isActive = true
        reset.isBordered = false
        reset.contentTintColor = .controlAccentColor
        reset.font = .systemFont(ofSize: 12, weight: .medium)
        reset.setContentCompressionResistancePriority(.required, for: .horizontal)
        add(row([label("地址"), host, label("端口"), port, reset]), to: manual, width: inside)
        add(manual, to: fields, width: inside)
    }

    private func makeFeedback() {
        spinner.style = .spinning
        spinner.controlSize = .small
        spinner.isDisplayedWhenStopped = false
        stateIcon.setAccessibilityElement(false)
        stateIcon.widthAnchor.constraint(equalToConstant: 20).isActive = true
        status.font = .systemFont(ofSize: 13)
        status.preferredMaxLayoutWidth = Self.bodyWidth - 34
        let line = row([stateIcon, spinner, status], spacing: 8)
        line.alignment = .top
        add(line, to: stack)
        runningNote.font = .systemFont(ofSize: 12)
        runningNote.preferredMaxLayoutWidth = Self.bodyWidth
        add(runningNote, to: stack)
        let hint = label("重新设置时，按住 ⌥ Option 打开启动器，或在 4 秒内打开两次。", size: 12,
                         color: .secondaryLabelColor)
        let shortcuts = row([symbol("keyboard"), hint, NSView()], spacing: 8)
        add(shortcuts, to: stack)
        stack.setCustomSpacing(22, after: shortcuts)
    }

    private func makeActions() {
        test.image = SettingsStyle.symbol("waveform.path.ecg", size: 15)
        test.imagePosition = .imageLeading
        test.imageHugsTitle = true
        let actions = row([SettingsStyle.action(test, width: 118), NSView(),
                           SettingsStyle.action(cancel, width: 82),
                           SettingsStyle.action(save, width: 122, primary: true)], spacing: 10)
        #if compiler(>=6.2)
        if #available(macOS 26, *) {
            let container = NSGlassEffectContainerView()
            container.spacing = 0
            container.contentView = actions
            container.heightAnchor.constraint(equalToConstant: 36).isActive = true
            add(container, to: stack)
        } else {
            add(actions, to: stack)
        }
        #else
        add(actions, to: stack)
        #endif
        for button in [test, save, reset, cancel] { button.target = self }
        test.action = #selector(submit(_:))
        save.action = #selector(submit(_:))
        reset.action = #selector(resetMode)
        cancel.action = #selector(closePanel)
        save.keyEquivalent = "\r"
        cancel.keyEquivalent = "\u{1b}"
        window?.defaultButtonCell = save.cell as? NSButtonCell
        test.toolTip = "仅测试匿名连接，不保存设置或启动 Gemini"
    }

    @objc private func accessibilityChanged() {
        group.refreshColors()
        window?.contentView?.needsDisplay = true
    }

    func present(_ text: String? = nil, feedback: Feedback = .guidance) {
        if let text { update(text, feedback: feedback) } else { refreshGuidance() }
        if window?.isVisible != true { window?.center() }
        showWindow(nil)
        bringForward()
    }

    func bringForward() {
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
        window?.orderFrontRegardless()
    }

    func update(_ text: String, busy: Bool = false, opening: Bool = false, feedback: Feedback = .guidance) {
        self.busy = busy
        saveOnly = isRunning()
        save.title = saveOnly ? "保存设置" : "保存并启动"
        runningNote.isHidden = !saveOnly
        manual.isHidden = mode.selectedSegment != 1
        save.isEnabled = !busy && !locked
        reset.isEnabled = !busy && !locked
        test.isEnabled = !busy
        cancel.isEnabled = !opening
        window?.standardWindowButton(.closeButton)?.isEnabled = !opening
        mode.isEnabled = !busy
        host.isEnabled = !busy && !manual.isHidden
        port.isEnabled = host.isEnabled
        system.stringValue = readProxy().summary
        if let previousRow, let last = previousRow.arrangedSubviews.last as? NSTextField {
            previousRow.isHidden = last.stringValue == system.stringValue
        }
        let state: Feedback = busy ? .working : feedback
        stateIcon.isHidden = busy
        spinner.isHidden = !busy
        if busy { spinner.startAnimation(nil) } else { spinner.stopAnimation(nil) }
        let appearance: (String, NSColor) = switch state {
        case .guidance, .working: ("info.circle", .secondaryLabelColor)
        case .success: ("checkmark.circle.fill", .systemGreen)
        case .warning: ("exclamationmark.triangle.fill", .systemOrange)
        }
        stateIcon.image = SettingsStyle.symbol(appearance.0)
        stateIcon.contentTintColor = appearance.1
        status.textColor = state == .guidance ? .secondaryLabelColor : .labelColor
        status.stringValue = text
        resizeToFit()
    }

    private func resizeToFit() {
        guard let window else { return }
        window.contentView?.layoutSubtreeIfNeeded()
        let size = NSSize(width: Self.width, height: stack.fittingSize.height + 50)
        var frame = window.frameRect(forContentRect: NSRect(origin: .zero, size: size))
        frame.origin = NSPoint(x: window.frame.minX, y: window.frame.maxY - frame.height)
        let animate = window.isVisible && !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        if frame != window.frame { window.setFrame(frame, display: true, animate: animate) }
    }

    @objc private func resetMode() {
        mode.selectedSegment = 0
        host.stringValue = ""
        port.stringValue = ""
        changed()
    }
    @objc private func changed() {
        guard !busy else { return }
        refreshGuidance()
    }
    private func refreshGuidance() {
        if locked { update(LauncherError.newerConfiguration.message, feedback: .warning); return }
        if mode.selectedSegment == 1 {
            update("手动地址和端口需与系统代理一致。")
            return
        }
        do { _ = try readProxy().select(.automatic) }
        catch {
            update((error as? LauncherError ?? .unsupportedProxy).message, feedback: .warning)
            return
        }
        update("每次启动时自动读取系统代理，保存前会先检查连接。")
    }
    func controlTextDidChange(_ obj: Notification) { changed() }
    @objc private func submit(_ sender: NSButton) {
        guard !busy else { return }
        do {
            let draft: LauncherConfiguration = mode.selectedSegment == 0 ? .automatic :
                .manual(try ProxyEndpoint(host.stringValue, port.stringValue))
            onSubmit?(draft, sender === test, saveOnly)
        } catch let error as LauncherError {
            update(error.message, feedback: .warning)
            window?.makeFirstResponder(error == .invalidPort ? port : host)
        } catch { update(LauncherError.invalidConfiguration.message, feedback: .warning) }
    }
    @objc private func closePanel() { window?.performClose(nil) }
    func windowWillClose(_ notification: Notification) { onCancel?() }
}
