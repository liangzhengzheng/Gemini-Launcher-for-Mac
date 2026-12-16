import AppKit

/// Nonactivating feedback only for a slow, otherwise silent launch.
@MainActor
final class StartupProgress: NSObject {
    private let panel = NSPanel(contentRect: NSRect(x: 0, y: 0, width: 352, height: 68),
                                styleMask: [.titled, .fullSizeContentView, .nonactivatingPanel],
                                backing: .buffered, defer: false)
    private let message = NSTextField(labelWithString: "正在检查代理连接…")
    private let settings = NSButton(title: "设置…", target: nil, action: nil)
    private let cancel = NSButton(title: "取消", target: nil, action: nil)
    var onSettings: (() -> Void)?
    var onCancel: (() -> Void)?

    override init() {
        super.init()
        panel.titleVisibility = .hidden
        panel.titlebarAppearsTransparent = true
        panel.hidesOnDeactivate = false
        panel.level = .floating
        panel.isReleasedWhenClosed = false
        panel.collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary]
        let spinner = NSProgressIndicator()
        spinner.style = .spinning
        spinner.controlSize = .small
        spinner.startAnimation(nil)
        settings.target = self
        settings.action = #selector(configure)
        cancel.target = self
        cancel.action = #selector(stop)
        let row = NSStackView(views: [spinner, message, NSView(), cancel, settings])
        row.translatesAutoresizingMaskIntoConstraints = false
        let content = panel.contentView!
        content.addSubview(row)
        NSLayoutConstraint.activate([
            row.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 18),
            row.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -18),
            row.centerYAnchor.constraint(equalTo: content.centerYAnchor)
        ])
        panel.center()
    }

    func show(opening: Bool) {
        message.stringValue = opening ? "正在打开 Gemini…" : "正在检查代理连接…"
        cancel.isHidden = opening
        panel.orderFrontRegardless()
    }
    func dismiss() { panel.orderOut(nil) }
    @objc private func configure() { onSettings?() }
    @objc private func stop() { onCancel?() }
}
