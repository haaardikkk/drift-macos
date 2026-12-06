import AppKit

/// The address field: shows example.com/path while you aren't in it, the whole address while you edit.
final class AddressField: NSTextField {
    var fullURL = "" { didSet { if currentEditor() == nil { showPretty() } } }
    var onSubmit: ((String) -> Void)?
    var onCancel: (() -> Void)?

    override func becomeFirstResponder() -> Bool {
        let ok = super.becomeFirstResponder()
        if ok {
            stringValue = fullURL.hasPrefix(InternalScheme.origin) ? "" : fullURL
            DispatchQueue.main.async { [weak self] in self?.currentEditor()?.selectAll(nil) }
        }
        return ok
    }

    override func textDidEndEditing(_ notification: Notification) {
        super.textDidEndEditing(notification)
        showPretty()
    }

    func showPretty() {
        if fullURL.hasPrefix(InternalScheme.origin) { stringValue = "" }
        else { stringValue = Core.settings.showFullUrl ? fullURL : UrlUtil.pretty(fullURL) }
    }
}

/// A plain icon button in Drift's style.
final class IconButton: NSButton {
    convenience init(_ symbol: String, _ tip: String, target: AnyObject?, action: Selector) {
        self.init(frame: .zero)
        image = NSImage(systemSymbolName: symbol, accessibilityDescription: tip)
        imageScaling = .scaleProportionallyDown
        bezelStyle = .regularSquare
        isBordered = false
        toolTip = tip
        self.target = target
        self.action = action
        contentTintColor = .secondaryLabelColor
        translatesAutoresizingMaskIntoConstraints = false
        widthAnchor.constraint(equalToConstant: 28).isActive = true
        heightAnchor.constraint(equalToConstant: 28).isActive = true
        symbolConfiguration = .init(pointSize: 13, weight: .medium)
    }
}

/// One tab in the sidebar: icon, title, close button. Click to switch, middle-click or ⌘W to close.
@MainActor
final class TabRow: NSView {
    let tab: Tab
    weak var owner: BrowserWindow?
    private let iconView = NSImageView()
    private let label = NSTextField(labelWithString: "")
    private let closeButton = NSButton()
    private var hovering = false
    var isActive = false { didSet { refresh() } }

    init(tab: Tab, owner: BrowserWindow) {
        self.tab = tab
        self.owner = owner
        super.init(frame: .zero)
        wantsLayer = true
        layer?.cornerRadius = 8
        translatesAutoresizingMaskIntoConstraints = false
        heightAnchor.constraint(equalToConstant: 32).isActive = true

        iconView.translatesAutoresizingMaskIntoConstraints = false
        iconView.imageScaling = .scaleProportionallyUpOrDown
        label.translatesAutoresizingMaskIntoConstraints = false
        label.lineBreakMode = .byTruncatingTail
        label.font = .systemFont(ofSize: 13)
        label.cell?.truncatesLastVisibleLine = true
        label.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        closeButton.translatesAutoresizingMaskIntoConstraints = false
        closeButton.image = NSImage(systemSymbolName: "xmark", accessibilityDescription: "Close tab")
        closeButton.symbolConfiguration = .init(pointSize: 10, weight: .semibold)
        closeButton.isBordered = false
        closeButton.bezelStyle = .regularSquare
        closeButton.contentTintColor = .secondaryLabelColor
        closeButton.toolTip = "Close tab (⌘W)"
        closeButton.target = self
        closeButton.action = #selector(closeClicked)
        addSubview(iconView)
        addSubview(label)
        addSubview(closeButton)
        NSLayoutConstraint.activate([
            iconView.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 10),
            iconView.centerYAnchor.constraint(equalTo: centerYAnchor),
            iconView.widthAnchor.constraint(equalToConstant: 16),
            iconView.heightAnchor.constraint(equalToConstant: 16),
            label.leadingAnchor.constraint(equalTo: iconView.trailingAnchor, constant: 9),
            label.centerYAnchor.constraint(equalTo: centerYAnchor),
            label.trailingAnchor.constraint(lessThanOrEqualTo: closeButton.leadingAnchor, constant: -4),
            closeButton.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -6),
            closeButton.centerYAnchor.constraint(equalTo: centerYAnchor),
            closeButton.widthAnchor.constraint(equalToConstant: 20),
            closeButton.heightAnchor.constraint(equalToConstant: 20),
        ])
        refresh()
    }

    required init?(coder: NSCoder) { fatalError() }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        trackingAreas.forEach(removeTrackingArea)
        addTrackingArea(NSTrackingArea(rect: bounds, options: [.mouseEnteredAndExited, .activeInActiveApp, .inVisibleRect], owner: self))
    }

    override func mouseEntered(with event: NSEvent) { hovering = true; refresh() }
    override func mouseExited(with event: NSEvent) { hovering = false; refresh() }
    override func mouseDown(with event: NSEvent) { owner?.select(tab) }
    override func otherMouseUp(with event: NSEvent) { if event.buttonNumber == 2 { owner?.closeTab(tab) } }

    override func menu(for event: NSEvent) -> NSMenu? {
        let m = NSMenu()
        func item(_ title: String, _ action: @escaping () -> Void) {
            let i = NSMenuItem(title: title, action: #selector(MenuAction.run), keyEquivalent: "")
            let box = MenuAction(action)
            i.target = box
            i.representedObject = box
            m.addItem(i)
        }
        item("Reload") { [weak self] in self?.tab.webView?.reload() }
        item("Duplicate") { [weak self] in guard let self else { return }; self.owner?.newTab(self.tab.url, activate: true, after: self.tab) }
        item(Core.bookmarks.has(tab.url) ? "Remove Bookmark" : "Bookmark") { [weak self] in guard let self else { return }; self.owner?.toggleBookmark(self.tab) }
        item("Copy Address") { [weak self] in
            guard let self else { return }
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(self.tab.url, forType: .string)
        }
        m.addItem(.separator())
        item("Close Tab") { [weak self] in guard let self else { return }; self.owner?.closeTab(self.tab) }
        item("Close Other Tabs") { [weak self] in guard let self else { return }; self.owner?.closeOthers(self.tab) }
        return m
    }

    @objc private func closeClicked() { owner?.closeTab(tab) }

    func refresh() {
        label.stringValue = tab.displayTitle
        label.textColor = tab.isAsleep && !isActive ? .tertiaryLabelColor : .labelColor
        label.font = .systemFont(ofSize: 13, weight: isActive ? .medium : .regular)
        if tab.isLoading && tab.icon == nil {
            iconView.image = NSImage(systemSymbolName: "circle.dotted", accessibilityDescription: nil)
            iconView.contentTintColor = .secondaryLabelColor
        } else if tab.isInternal || tab.url.isEmpty {
            iconView.image = NSImage(systemSymbolName: tab.url.contains("settings.html") ? "gearshape" : "moon.stars", accessibilityDescription: nil)
            iconView.contentTintColor = Core.accent
        } else if let icon = tab.icon {
            iconView.image = icon
            iconView.contentTintColor = nil
        } else {
            iconView.image = NSImage(systemSymbolName: "globe", accessibilityDescription: nil)
            iconView.contentTintColor = .secondaryLabelColor
        }
        iconView.alphaValue = tab.isAsleep && !isActive ? 0.55 : 1
        closeButton.isHidden = !(isActive || hovering)
        toolTip = hoverTip()
        layer?.backgroundColor = isActive ? Core.accent.withAlphaComponent(0.18).cgColor
            : hovering ? NSColor.labelColor.withAlphaComponent(0.06).cgColor : NSColor.clear.cgColor
    }

    private func hoverTip() -> String {
        if tab.isAsleep {
            if let at = tab.sleptAt {
                return "\(tab.displayTitle)\nSleeping for \(Self.formatDuration(Date().timeIntervalSince(at))) · 0 MB"
            }
            return "\(tab.displayTitle)\nSleeping · 0 MB"
        }
        let mb = BrowserWindow.memoryMB()
        let xfer = tab.isTransferring ? " · transferring" : ""
        return "\(tab.displayTitle)\nAwake · \(mb) MB (app total)\(xfer)"
    }

    private static func formatDuration(_ sec: TimeInterval) -> String {
        let s = max(1, Int(sec))
        if s < 60 { return "\(s)s" }
        let m = s / 60
        if m < 60 { return "\(m)m" }
        let h = m / 60
        let rm = m % 60
        if h < 24 { return rm > 0 ? "\(h)h \(rm)m" : "\(h)h" }
        let d = h / 24
        let rh = h % 24
        return rh > 0 ? "\(d)d \(rh)h" : "\(d)d"
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        refresh()
    }
}

/// Lets a closure be a menu item's action.
final class MenuAction: NSObject {
    let action: () -> Void
    init(_ action: @escaping () -> Void) { self.action = action }
    @objc func run() { action() }
}

/// A stack view whose content starts at the top inside a scroll view.
final class FlippedView: NSView {
    override var isFlipped: Bool { true }
}

/// A short message at the bottom of the page, with an optional button.
@MainActor
final class ToastView: NSVisualEffectView {
    private let label = NSTextField(labelWithString: "")
    private let button = NSButton()
    private var action: (() -> Void)?
    private var hideWork: DispatchWorkItem?

    init() {
        super.init(frame: .zero)
        material = .hudWindow
        blendingMode = .withinWindow
        state = .active
        wantsLayer = true
        layer?.cornerRadius = Glass.isAvailable ? 14 : 10
        Glass.addPane(to: self, inset: 0, cornerRadius: 14)
        translatesAutoresizingMaskIntoConstraints = false
        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = .systemFont(ofSize: 13, weight: .medium)
        label.lineBreakMode = .byTruncatingMiddle
        button.translatesAutoresizingMaskIntoConstraints = false
        button.bezelStyle = .rounded
        button.controlSize = .small
        button.target = self
        button.action = #selector(clicked)
        let stack = NSStackView(views: [label, button])
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.spacing = 12
        addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 16),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -12),
            stack.topAnchor.constraint(equalTo: topAnchor, constant: 9),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -9),
            widthAnchor.constraint(lessThanOrEqualToConstant: 520),
        ])
        alphaValue = 0
    }

    required init?(coder: NSCoder) { fatalError() }

    func show(_ text: String, action title: String? = nil, _ run: (() -> Void)? = nil, seconds: Double = 3.5) {
        label.stringValue = text
        button.title = title ?? ""
        button.isHidden = title == nil
        action = run
        NSAnimationContext.runAnimationGroup { $0.duration = 0.18; animator().alphaValue = 1 }
        hideWork?.cancel()
        let work = DispatchWorkItem { [weak self] in
            MainActor.assumeIsolated {
                NSAnimationContext.runAnimationGroup { $0.duration = 0.3; self?.animator().alphaValue = 0 }
            }
        }
        hideWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds, execute: work)
    }

    @objc private func clicked() {
        action?()
        alphaValue = 0
    }

    override func hitTest(_ point: NSPoint) -> NSView? { alphaValue < 0.1 ? nil : super.hitTest(point) }
}

/// Find on page: ⌘F. Enter for the next match, ⇧Enter for the one before, Esc to close.
@MainActor
final class FindBar: NSVisualEffectView, NSSearchFieldDelegate {
    let field = NSSearchField()
    private let status = NSTextField(labelWithString: "")
    var onFind: ((String, Bool) -> Void)?
    var onClose: (() -> Void)?

    init() {
        super.init(frame: .zero)
        material = .popover
        blendingMode = .withinWindow
        state = .active
        wantsLayer = true
        layer?.cornerRadius = Glass.isAvailable ? 14 : 10
        Glass.addPane(to: self, inset: 0, cornerRadius: 14)
        translatesAutoresizingMaskIntoConstraints = false
        field.translatesAutoresizingMaskIntoConstraints = false
        field.placeholderString = "Find on page"
        field.delegate = self
        field.sendsSearchStringImmediately = true
        field.target = self
        field.action = #selector(changed)
        status.translatesAutoresizingMaskIntoConstraints = false
        status.font = .systemFont(ofSize: 11)
        status.textColor = .secondaryLabelColor
        let prev = IconButton("chevron.up", "Previous match (⇧Enter)", target: self, action: #selector(previous))
        let next = IconButton("chevron.down", "Next match (Enter)", target: self, action: #selector(nextMatch))
        let close = IconButton("xmark", "Close (Esc)", target: self, action: #selector(closeBar))
        let stack = NSStackView(views: [field, status, prev, next, close])
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.spacing = 4
        addSubview(stack)
        NSLayoutConstraint.activate([
            field.widthAnchor.constraint(equalToConstant: 200),
            stack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 8),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -6),
            stack.topAnchor.constraint(equalTo: topAnchor, constant: 6),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -6),
        ])
    }

    required init?(coder: NSCoder) { fatalError() }

    func setFound(_ found: Bool) {
        status.stringValue = field.stringValue.isEmpty || found ? "" : "Not found"
    }

    @objc private func changed() { onFind?(field.stringValue, false) }
    @objc private func nextMatch() { onFind?(field.stringValue, false) }
    @objc private func previous() { onFind?(field.stringValue, true) }
    @objc private func closeBar() { onClose?() }

    func control(_ control: NSControl, textView: NSTextView, doCommandBy selector: Selector) -> Bool {
        if selector == #selector(NSResponder.insertNewline(_:)) {
            onFind?(field.stringValue, NSEvent.modifierFlags.contains(.shift))
            return true
        }
        if selector == #selector(NSResponder.cancelOperation(_:)) {
            onClose?()
            return true
        }
        return false
    }
}
