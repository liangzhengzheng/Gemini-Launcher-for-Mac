import AppKit

/// Standard window surface with a small wash of the launcher icon's colors.
@MainActor
final class SettingsSurface: NSView {
    override var isOpaque: Bool { true }
    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        needsDisplay = true
    }

    override func draw(_ dirtyRect: NSRect) {
        NSColor.windowBackgroundColor.setFill()
        dirtyRect.fill()
        let workspace = NSWorkspace.shared
        guard !workspace.accessibilityDisplayShouldReduceTransparency,
              !workspace.accessibilityDisplayShouldIncreaseContrast else { return }
        let dark = effectiveAppearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
        func glow(_ color: NSColor, x: CGFloat, y: CGFloat, radius: CGFloat, strength: CGFloat) {
            let point = NSPoint(x: x, y: y)
            let gradient = NSGradient(starting: color.withAlphaComponent(strength),
                                      ending: color.withAlphaComponent(0))
            gradient?.draw(fromCenter: point, radius: 0, toCenter: point, radius: radius, options: [])
        }
        glow(.systemPink, x: bounds.midX - 88, y: bounds.maxY + 24, radius: 220, strength: dark ? 0.20 : 0.13)
        glow(.systemIndigo, x: bounds.midX + 100, y: bounds.maxY + 6, radius: 212, strength: dark ? 0.32 : 0.18)
        glow(.systemPink, x: bounds.minX, y: -45, radius: 176, strength: 0.08)
        glow(.systemPurple, x: bounds.maxX, y: -52, radius: 190, strength: 0.11)
    }
}

@MainActor
enum SettingsStyle {
    static func symbol(_ name: String, size: CGFloat = 14) -> NSImage? {
        NSImage(systemSymbolName: name, accessibilityDescription: nil)?
            .withSymbolConfiguration(.init(pointSize: size, weight: .medium))
    }

    static func style(_ mode: NSSegmentedControl) {
        mode.segmentDistribution = .fillEqually
        mode.controlSize = .large
        mode.setAccessibilityLabel("代理模式")
        #if compiler(>=6.2)
        if #available(macOS 26, *) { mode.borderShape = .capsule }
        #endif
        #if compiler(>=6.4)
        if #available(macOS 27, *) { mode.role = .valueSelection }
        #endif
    }

    // Keep the default button system-drawn so its accent and label adapt as a pair.
    static func action(_ button: NSButton, width: CGFloat, primary: Bool = false) -> NSView {
        button.controlSize = .large
        button.font = .systemFont(ofSize: 13, weight: primary ? .semibold : .medium)
        #if compiler(>=6.2)
        if #available(macOS 26, *) {
            if primary {
                button.bezelStyle = .flexiblePush
                button.borderShape = .capsule
                button.tintProminence = .primary
                button.bezelColor = .controlAccentColor
                button.widthAnchor.constraint(equalToConstant: width).isActive = true
                button.heightAnchor.constraint(equalToConstant: 36).isActive = true
                return button
            }
            let glass = NSGlassEffectView()
            glass.style = .regular
            glass.cornerRadius = 18
            #if compiler(>=6.4)
            if #available(macOS 27, *) { glass.effectIsInteractive = true }
            #endif
            button.isBordered = false
            button.focusRingType = .exterior
            button.contentTintColor = .labelColor
            glass.contentView = button
            glass.widthAnchor.constraint(equalToConstant: width).isActive = true
            glass.heightAnchor.constraint(equalToConstant: 36).isActive = true
            return glass
        }
        #endif
        return button
    }
}

/// Resolve the fill again whenever the user switches appearances. NSBox caches its fill.
@MainActor
final class ProxyGroup: NSBox {
    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        refreshColors()
    }

    func refreshColors() {
        let preferences = NSWorkspace.shared
        let dark = effectiveAppearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
        let solid = preferences.accessibilityDisplayShouldReduceTransparency ||
            preferences.accessibilityDisplayShouldIncreaseContrast
        fillColor = NSColor(white: dark ? 0.195 : 1, alpha: solid ? 1 : 0.86)
        borderColor = preferences.accessibilityDisplayShouldIncreaseContrast ? .labelColor : .separatorColor
        borderWidth = preferences.accessibilityDisplayShouldIncreaseContrast ? 1 : 0.5
        needsDisplay = true
    }
}
