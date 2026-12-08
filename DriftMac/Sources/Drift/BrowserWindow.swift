import AppKit
import WebKit

/// Hosts the active WKWebView inside the rounded page card using frame/autoresizing layout so
/// WebKit's WKFullScreenWindowController can move the web view into fullscreen and back cleanly.
@MainActor
final class CardView: NSView {
    var onLayout: (() -> Void)?
    override func layout() {
        super.layout()
        if let onLayout { onLayout(); return }
        for sub in subviews where sub is WKWebView {
            if sub.frame != bounds { sub.frame = bounds }
        }
    }
}

/// Draggable vertical splitter between the sidebar and the page card.
@MainActor
final class SidebarSplitterView: NSView {
    private let pill = NSView()
    private var tracking: NSTrackingArea?
    private var dragStartX: CGFloat = 0
    private var dragging = false

    var onDragStart: (() -> Void)?
    var onDrag: ((CGFloat) -> Void)?
    var onDragEnd: (() -> Void)?
    var onDoubleClick: (() -> Void)?

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        pill.wantsLayer = true
        pill.layer?.cornerRadius = 1.25
        pill.layer?.backgroundColor = NSColor.tertiaryLabelColor.cgColor
        pill.alphaValue = 0
        pill.translatesAutoresizingMaskIntoConstraints = false
        addSubview(pill)
        NSLayoutConstraint.activate([
            pill.widthAnchor.constraint(equalToConstant: 2.5),
            pill.heightAnchor.constraint(equalToConstant: 36),
            pill.centerXAnchor.constraint(equalTo: centerXAnchor),
            pill.centerYAnchor.constraint(equalTo: centerYAnchor),
        ])
    }

    required init?(coder: NSCoder) { fatalError() }

    override func resetCursorRects() {
        addCursorRect(bounds, cursor: .resizeLeftRight)
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let tracking { removeTrackingArea(tracking) }
        let area = NSTrackingArea(rect: bounds, options: [.mouseEnteredAndExited, .activeInKeyWindow, .inVisibleRect], owner: self, userInfo: nil)
        addTrackingArea(area)
        tracking = area
    }

    override func mouseEntered(with event: NSEvent) {
        guard !dragging else { return }
        pill.layer?.backgroundColor = NSColor.tertiaryLabelColor.cgColor
        pill.animator().alphaValue = 0.75
    }

    override func mouseExited(with event: NSEvent) {
        guard !dragging else { return }
        pill.animator().alphaValue = 0
    }

    override func mouseDown(with event: NSEvent) {
        if event.clickCount == 2 {
            onDoubleClick?()
            return
        }
        dragging = true
        dragStartX = NSEvent.mouseLocation.x
        pill.layer?.backgroundColor = Core.accent.cgColor
        pill.alphaValue = 1
        onDragStart?()
    }

    override func mouseDragged(with event: NSEvent) {
        guard dragging else { return }
        onDrag?(NSEvent.mouseLocation.x - dragStartX)
    }

    override func mouseUp(with event: NSEvent) {
        guard dragging else { return }
        dragging = false
        pill.layer?.backgroundColor = NSColor.tertiaryLabelColor.cgColor
        pill.animator().alphaValue = 0
        onDragEnd?()
    }
}

/// A Drift window: tabs down the side, the page on a rounded card.
@MainActor
final class BrowserWindow: NSWindowController, NSWindowDelegate, WKNavigationDelegate, WKUIDelegate {
    let isPrivate: Bool
    let isPopup: Bool
    private let dataStore: WKWebsiteDataStore
    private(set) var tabs: [Tab] = []
    private(set) var active: Tab?
    private var closedTabs: [String] = []

    private let sidebar = NSVisualEffectView()
    private let sidebarSplitter = SidebarSplitterView()
    private let address = AddressField()
    private let tabList = NSStackView()
    let appInfo: InstalledWebApp?
    let card = CardView()
    let progressBar = NSView()
    private var progressWidth: NSLayoutConstraint!
    private var sidebarWidth: NSLayoutConstraint!
    private var layoutConstraints: [NSLayoutConstraint] = []
    private let tintLayer = CAGradientLayer()
    private var mruList: [Tab] = []
    private var mruAt = 0
    private var mruTime = Date.distantPast
    private let toast = ToastView()
    private var findBar: FindBar?
    private var backButton: IconButton!
    private var forwardButton: IconButton!
    private var reloadButton: IconButton!
    var starButton: IconButton!

    var keyButton: IconButton!
    var downloadsButton: IconButton!
    var downloadsRing: CAShapeLayer!
    var downloadsBadge: NSTextField!
    var inspectButton: IconButton!
    var inspectWebView: WKWebView?
    var inspectOpen = false
    var inspectWidth: CGFloat = 390
    weak var inspectTab: Tab?
    var pendingInspectPoint: NSPoint?
    var downloadsPopover: NSPopover?
    var keyPopover: NSPopover?
    var savePwPopover: NSPopover?
    var offeredVaultIds = Set<String>()
    var offeredVaultAt = Date.distantPast
    var pendingSavePw: (origin: String, user: String, pass: String, isUpdate: Bool)?
    var pendingUserField: NSTextField?
    var downloadsObserver: NSObjectProtocol?

    static let newTabURL = InternalScheme.url("newtab.html")

    init(isPrivate: Bool = false, frame: NSRect? = nil, app: InstalledWebApp? = nil, isPopup: Bool = false, dataStore: WKWebsiteDataStore? = nil) {
        self.isPrivate = isPrivate
        self.isPopup = isPopup
        self.appInfo = app
        self.dataStore = dataStore ?? (isPrivate ? .nonPersistent() : .default())
        let rect = frame ?? NSRect(x: 0, y: 0, width: isPopup ? 520 : 1280, height: isPopup ? 680 : 820)
        let win = NSWindow(contentRect: rect, styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
                           backing: .buffered, defer: false)
        win.titlebarAppearsTransparent = true
        win.titleVisibility = (app != nil || isPopup) ? .visible : .hidden
        win.title = app?.name ?? (isPopup ? "Sign in — Drift" : (isPrivate ? "Drift: Private" : "Drift"))
        win.minSize = isPopup ? NSSize(width: 360, height: 420) : NSSize(width: 640, height: 420)
        win.collectionBehavior = isPopup ? [.fullScreenAuxiliary] : [.fullScreenPrimary, .fullScreenAllowsTiling]
        win.tabbingMode = .disallowed
        win.isReleasedWhenClosed = false
        win.backgroundColor = isPrivate ? NSColor(name: nil) { $0.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? NSColor(srgbRed: 0.10, green: 0.08, blue: 0.16, alpha: 1) : NSColor(srgbRed: 0.93, green: 0.91, blue: 0.98, alpha: 1) } : .windowBackgroundColor
        if frame == nil { win.center() }
        super.init(window: win)
        win.delegate = self
        buildUI()
    }

    required init?(coder: NSCoder) { fatalError() }

    // MARK: - Layout

    private var preferredSidebarWidth: CGFloat { CGFloat(min(480, max(180, Core.settings.sidebarWidth))) }

    private func buildUI() {
        guard let root = window?.contentView else { return }

        sidebar.material = .sidebar
        sidebar.blendingMode = .behindWindow
        sidebar.state = .followsWindowActiveState
        sidebar.translatesAutoresizingMaskIntoConstraints = false
        if isPrivate { sidebar.material = .hudWindow }
        root.addSubview(sidebar)
        // macOS 26: the sidebar floats on a pane of Liquid Glass, like Apple's own apps.
        Glass.addPane(to: sidebar, inset: 6, cornerRadius: 18,
                      tint: isPrivate ? NSColor.systemPurple.withAlphaComponent(0.18) : nil)

        card.wantsLayer = true
        card.layer?.cornerRadius = CGFloat(min(20, max(0, Core.settings.pageCorners)))
        card.layer?.masksToBounds = true
        card.layer?.backgroundColor = NSColor.textBackgroundColor.cgColor
        card.translatesAutoresizingMaskIntoConstraints = false
        root.wantsLayer = true
        root.layer?.insertSublayer(tintLayer, at: 0)
        root.addSubview(card)

        sidebarSplitter.translatesAutoresizingMaskIntoConstraints = false
        sidebarSplitter.isHidden = Core.settings.sidebarFolded || appInfo != nil
        var dragStartWidth: CGFloat = preferredSidebarWidth
        sidebarSplitter.onDragStart = { [weak self] in
            guard let self else { return }
            dragStartWidth = self.sidebarWidth.constant
        }
        sidebarSplitter.onDrag = { [weak self] dx in
            guard let self, !self.sidebar.isHidden else { return }
            let rootW = self.window?.contentView?.bounds.width ?? 1200
            let maxW = max(260, min(480, rootW * 0.45))
            let delta = Core.settings.sidebarRight ? -dx : dx
            self.sidebarWidth.constant = min(maxW, max(180, dragStartWidth + delta))
            self.card.needsLayout = true
        }
        sidebarSplitter.onDragEnd = { [weak self] in
            guard let self, !self.isPrivate else { return }
            Core.settings.sidebarWidth = Double(self.sidebarWidth.constant)
            Core.saveSettings()
        }
        sidebarSplitter.onDoubleClick = { [weak self] in
            guard let self, !self.sidebar.isHidden else { return }
            self.sidebarWidth.constant = 248
            self.card.needsLayout = true
            if !self.isPrivate {
                Core.settings.sidebarWidth = 248
                Core.saveSettings()
            }
        }
        root.addSubview(sidebarSplitter)

        sidebarWidth = sidebar.widthAnchor.constraint(equalToConstant: Core.settings.sidebarFolded ? 0 : preferredSidebarWidth)
        sidebar.isHidden = Core.settings.sidebarFolded
        applyLook()

        // Address field
        address.translatesAutoresizingMaskIntoConstraints = false
        address.placeholderString = "Search or enter address"
        address.bezelStyle = .roundedBezel
        address.font = .systemFont(ofSize: 13)
        address.focusRingType = .none
        address.lineBreakMode = .byTruncatingTail
        address.cell?.isScrollable = true
        address.cell?.wraps = false
        address.target = self
        address.action = #selector(addressSubmitted)

        backButton = IconButton("chevron.left", "Back (⌘[)", target: self, action: #selector(goBack))
        forwardButton = IconButton("chevron.right", "Forward (⌘])", target: self, action: #selector(goForward))
        reloadButton = IconButton("arrow.clockwise", "Reload (⌘R)", target: self, action: #selector(reloadPage))
        starButton = IconButton("star", "Bookmark this page (⌘D)", target: self, action: #selector(bookmarkPage))
        let spacer = NSView()
        spacer.setContentHuggingPriority(.defaultLow, for: .horizontal)
        keyButton = IconButton("key.fill", "Saved passwords", target: self, action: #selector(keyButtonClicked))
        keyButton.isHidden = true
        downloadsButton = IconButton("arrow.down.circle", "Downloads (⌘J)", target: self, action: #selector(downloadsButtonClicked))
        inspectButton = IconButton("chevron.left.forwardslash.chevron.right", "Custom Inspect (⌥⌘I)", target: self, action: #selector(inspectButtonClicked))
        let nav = NSStackView(views: [backButton, forwardButton, reloadButton, spacer, keyButton, downloadsButton, inspectButton, starButton])
        nav.spacing = 2

        let newTabButton = NSButton(title: "  New tab", image: NSImage(systemSymbolName: "plus", accessibilityDescription: nil)!, target: self, action: #selector(newTabClicked))
        newTabButton.isBordered = false
        newTabButton.imagePosition = .imageLeading
        newTabButton.contentTintColor = .secondaryLabelColor
        newTabButton.font = .systemFont(ofSize: 13)
        newTabButton.alignment = .left
        newTabButton.toolTip = "New tab (⌘T)"

        tabList.orientation = .vertical
        tabList.alignment = .leading
        tabList.spacing = 2
        tabList.translatesAutoresizingMaskIntoConstraints = false
        let doc = FlippedView()
        doc.translatesAutoresizingMaskIntoConstraints = false
        doc.addSubview(tabList)
        let scroll = NSScrollView()
        scroll.drawsBackground = false
        scroll.hasVerticalScroller = true
        scroll.autohidesScrollers = true
        scroll.documentView = doc
        scroll.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            tabList.leadingAnchor.constraint(equalTo: doc.leadingAnchor),
            tabList.trailingAnchor.constraint(equalTo: doc.trailingAnchor),
            tabList.topAnchor.constraint(equalTo: doc.topAnchor),
            tabList.bottomAnchor.constraint(equalTo: doc.bottomAnchor),
            doc.widthAnchor.constraint(equalTo: scroll.contentView.widthAnchor),
        ])

        let settingsButton = IconButton("gearshape", "Settings (⌘,)", target: self, action: #selector(openSettings))
        let helpButton = IconButton("questionmark.circle", "Help and docs", target: self, action: #selector(openDocs))
        let label = NSTextField(labelWithString: isPrivate ? "Private window" : "")
        label.font = .systemFont(ofSize: 11, weight: .semibold)
        label.textColor = .secondaryLabelColor
        let bottomSpacer = NSView()
        bottomSpacer.setContentHuggingPriority(.defaultLow, for: .horizontal)
        let bottom = NSStackView(views: [label, bottomSpacer, helpButton, settingsButton])

        let column = NSStackView(views: [address, nav, newTabButton, scroll, bottom])
        column.orientation = .vertical
        column.alignment = .leading
        column.spacing = 8
        column.translatesAutoresizingMaskIntoConstraints = false
        column.setCustomSpacing(4, after: address)
        sidebar.addSubview(column)
        for v in [address, nav, newTabButton, scroll, bottom] as [NSView] {
            v.translatesAutoresizingMaskIntoConstraints = false
            v.widthAnchor.constraint(equalTo: column.widthAnchor).isActive = true
        }
        NSLayoutConstraint.activate([
            column.leadingAnchor.constraint(equalTo: sidebar.leadingAnchor, constant: 10),
            column.trailingAnchor.constraint(equalTo: sidebar.trailingAnchor, constant: -10),
            column.topAnchor.constraint(equalTo: sidebar.topAnchor, constant: 40),     // room for the window buttons
            column.bottomAnchor.constraint(equalTo: sidebar.bottomAnchor, constant: -8),
            address.heightAnchor.constraint(equalToConstant: 30),
        ])
        scroll.setContentHuggingPriority(.defaultLow, for: .vertical)

        // Loading bar along the top of the page
        progressBar.wantsLayer = true
        progressBar.layer?.backgroundColor = Core.accent.cgColor
        progressBar.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(progressBar, positioned: .above, relativeTo: nil)
        progressWidth = progressBar.widthAnchor.constraint(equalToConstant: 0)
        NSLayoutConstraint.activate([
            progressBar.leadingAnchor.constraint(equalTo: card.leadingAnchor),
            progressBar.topAnchor.constraint(equalTo: card.topAnchor),
            progressBar.heightAnchor.constraint(equalToConstant: 2),
            progressWidth,
        ])

        card.addSubview(toast)
        NSLayoutConstraint.activate([
            toast.centerXAnchor.constraint(equalTo: card.centerXAnchor),
            toast.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -18),
        ])
        setupV32()
    }

    /// Settings shared by this window's web views.
    func makeConfiguration() -> WKWebViewConfiguration {
        let c = WKWebViewConfiguration()
        c.websiteDataStore = dataStore
        c.userContentController = Bridge.controller
        c.setURLSchemeHandler(InternalScheme(), forURLScheme: InternalScheme.scheme)
        c.applicationNameForUserAgent = "Version/26.0 Safari/605.1.15"
        c.preferences.isElementFullscreenEnabled = true
        c.preferences.isFraudulentWebsiteWarningEnabled = Core.settings.smartScreen
        c.defaultWebpagePreferences.preferredContentMode = .desktop
        c.allowsAirPlayForMediaPlayback = true
        c.upgradeKnownHostsToHTTPS = Core.settings.httpsOnly
        // Pages in tabs you aren't looking at run slower, saving battery (macOS 14+). Throttled, not
        // suspended, so music in a background tab keeps playing.
        if #available(macOS 14.0, *) { c.preferences.inactiveSchedulingPolicy = .throttle }
        #if compiler(>=6.0)
        // Apple Intelligence Writing Tools in text fields on pages (macOS 15.1+).
        if #available(macOS 15.1, *) { c.writingToolsBehavior = .complete }
        #endif
        return c
    }

    // MARK: - Tabs

    @discardableResult
    func newTab(_ url: String? = nil, activate: Bool = true, after: Tab? = nil, configuration: WKWebViewConfiguration? = nil) -> Tab {
        let tab = Tab(url: url ?? Self.newTabURL, owner: self)
        if let after, let i = tabs.firstIndex(of: after) {
            tabs.insert(tab, at: i + 1)
        } else if after == nil, Core.settings.newTabPlace == "end" {
            tabs.append(tab)
        } else if let a = active, let i = tabs.firstIndex(of: a) {
            tabs.insert(tab, at: i + 1)
        } else {
            tabs.append(tab)
        }
        if let configuration {
            tab.url = ""
            tab.opener = after
            tab.wake(configuration: configuration)
        } else if !activate {
            tab.load(tab.url)               // background tabs start loading straight away
        }
        rebuildTabList()
        if activate { select(tab) }
        Browser.saveSessionSoon()
        return tab
    }

    func select(_ tab: Tab) {
        guard tabs.contains(tab) else { return }
        active?.lastActive = Date()
        active = tab
        tab.lastActive = Date()
        let view = tab.wake()
        for sub in card.subviews where sub is WKWebView && sub !== view && sub !== inspectWebView { sub.removeFromSuperview() }
        if view.superview !== card && view.fullscreenState == .notInFullscreen {
            view.translatesAutoresizingMaskIntoConstraints = true
            view.autoresizingMask = [.width, .height]
            card.addSubview(view, positioned: .below, relativeTo: progressBar)
        }
        layoutCardContents()
        for case let row as TabRow in tabList.arrangedSubviews { row.isActive = row.tab === tab }
        updateChrome()
        if window?.firstResponder !== address.currentEditor() { window?.makeFirstResponder(view) }
        progressChanged(tab)
        Browser.saveSessionSoon()
        if inspectOpen { syncInspectToActiveTab() }
    }

    func closeTab(_ tab: Tab, selectOpener: Bool = false) {
        guard let i = tabs.firstIndex(of: tab) else { return }
        if !tab.isInternal, !tab.url.isEmpty, !isPrivate { closedTabs.append(tab.url) }
        let preferredOpener = selectOpener ? tab.opener : nil
        tab.close()
        tabs.remove(at: i)
        if tabs.isEmpty {
            if isPopup {
                window?.close()
            } else {
                newTab()
            }
            return
        }
        if active === tab {
            active = nil
            let next: Tab
            if let op = preferredOpener, tabs.contains(op) {
                next = op
            } else {
                switch Core.settings.afterClose {
                case "left":
                    next = tabs[max(0, i - 1)]
                case "previous":
                    next = tabs.max(by: { $0.lastActive < $1.lastActive }) ?? tabs[min(i, tabs.count - 1)]
                default:
                    next = tabs[min(i, tabs.count - 1)]
                }
            }
            select(next)
        }
        rebuildTabList()
        Browser.saveSessionSoon()
    }

    func closeOthers(_ keep: Tab) {
        for t in tabs where t !== keep { t.close() }
        tabs = [keep]
        rebuildTabList()
        select(keep)
    }

    func reopenClosedTab() {
        guard let url = closedTabs.popLast() else { return }
        newTab(url)
    }

    func selectTab(at index: Int) {
        guard !tabs.isEmpty else { return }
        select(index < 0 || index >= tabs.count ? tabs[tabs.count - 1] : tabs[index])
    }

    func cycleTabs(_ step: Int) {
        guard let active, tabs.count > 1 else { return }
        if Core.settings.tabCycleOrder == "recent" {
            if mruList.isEmpty || Date().timeIntervalSince(mruTime) > 1.2 || !mruList.contains(active) {
                mruList = tabs.sorted { ($0 === active ? Date.distantFuture : $0.lastActive) > ($1 === active ? Date.distantFuture : $1.lastActive) }
                mruAt = 0
            }
            mruTime = Date()
            mruAt = (mruAt + step + mruList.count) % mruList.count
            select(mruList[mruAt])
            return
        }
        guard let i = tabs.firstIndex(of: active) else { return }
        select(tabs[(i + step + tabs.count) % tabs.count])
    }

    private func rebuildTabList() {
        let existing = Dictionary(uniqueKeysWithValues: tabList.arrangedSubviews.compactMap { $0 as? TabRow }.map { ($0.tab.id, $0) })
        for v in tabList.arrangedSubviews { tabList.removeArrangedSubview(v); v.removeFromSuperview() }
        for t in tabs {
            let row = existing[t.id] ?? TabRow(tab: t, owner: self)
            tabList.addArrangedSubview(row)
            row.widthAnchor.constraint(equalTo: tabList.widthAnchor).isActive = true
            row.isActive = t === active
        }
    }

    func tabChanged(_ tab: Tab) {
        for case let row as TabRow in tabList.arrangedSubviews where row.tab === tab { row.refresh() }
        if tab === active { updateChrome() }
    }

    func progressChanged(_ tab: Tab) {
        guard tab === active else { return }
        let loading = tab.isLoading && tab.progress < 1
        progressBar.layer?.backgroundColor = Core.accent.cgColor
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.2
            progressWidth.animator().constant = loading ? max(0.08, tab.progress) * card.bounds.width : 0
        }
        progressBar.isHidden = !loading
    }

    func fullscreenChanged(_ tab: Tab, inFullscreen: Bool) {
        card.layer?.masksToBounds = !inFullscreen
        if inFullscreen {
            ensureAutoHideDockInFullscreen()
        } else if tab === active, let view = tab.webView {
            if view.superview !== card {
                view.translatesAutoresizingMaskIntoConstraints = true
                view.autoresizingMask = [.width, .height]
                card.addSubview(view, positioned: .below, relativeTo: progressBar)
            }
            layoutCardContents()
        }
        card.needsLayout = true
    }

    func updateChrome() {
        guard let tab = active else { return }
        address.fullURL = tab.url
        backButton.isEnabled = tab.canGoBack
        forwardButton.isEnabled = tab.canGoForward
        reloadButton.image = NSImage(systemSymbolName: tab.isLoading ? "xmark" : "arrow.clockwise", accessibilityDescription: nil)
        reloadButton.toolTip = tab.isLoading ? "Stop" : "Reload (⌘R)"
        let marked = Core.bookmarks.has(tab.url)
        starButton.image = NSImage(systemSymbolName: marked ? "star.fill" : "star", accessibilityDescription: nil)
        starButton.contentTintColor = marked ? Core.accent : .secondaryLabelColor
        starButton.isHidden = tab.isInternal
        window?.title = isPrivate ? "Private: \(tab.displayTitle)" : tab.displayTitle
        updateV32Chrome()
    }

    func refreshAllRows() {
        for case let row as TabRow in tabList.arrangedSubviews { row.refresh() }
        updateChrome()
    }

    // MARK: - Actions

    @objc func addressSubmitted() {
        guard let target = UrlUtil.resolve(address.stringValue), let tab = active else { return }
        tab.load(target)
        window?.makeFirstResponder(tab.webView)
    }

    @objc func focusAddress() {
        if sidebar.isHidden { toggleSidebar() }
        window?.makeFirstResponder(address)
    }

    @objc func newTabClicked() { newTab() }
    @objc func goBack() { active?.webView?.goBack() }
    @objc func goForward() { active?.webView?.goForward() }

    @objc func reloadPage() {
        guard let w = active?.webView else { return }
        if w.isLoading { w.stopLoading() } else { w.reload() }
    }

    @objc func reloadIgnoringCache() { active?.webView?.reloadFromOrigin() }
    @objc func bookmarkPage() { if let active { toggleBookmark(active) } }

    func toggleBookmark(_ tab: Tab) {
        guard !tab.isInternal, tab.url.hasPrefix("http") else { return }
        let now = Core.bookmarks.toggle(title: tab.title, url: tab.url)
        toast(now ? "Bookmarked" : "Bookmark removed")
        updateChrome()
    }

    @objc func openSettings() { openInternal("settings.html") }
    @objc func openDocs() { openInternal("settings.html#docs") }
    @objc func openHistory() { openInternal("settings.html#history") }
    @objc func openBookmarks() { openInternal("settings.html#bookmarks") }

    /// Opens one of Drift's pages, reusing a tab that already shows it.
    func openInternal(_ page: String) {
        let url = InternalScheme.url(page)
        let base = url.split(separator: "#").first.map(String.init) ?? url
        if let t = tabs.first(where: { $0.url.hasPrefix(base) }) {
            select(t)
            if t.url != url { t.load(url) }
            return
        }
        if let a = active, a.url.hasPrefix(Self.newTabURL) {
            a.load(url)
            return
        }
        newTab(url)
    }

    @objc func toggleSidebar() {
        let fold = !sidebar.isHidden
        sidebar.isHidden = fold
        sidebarWidth.constant = fold ? 0 : preferredSidebarWidth
        sidebarSplitter.isHidden = fold || appInfo != nil
        if !isPrivate {
            Core.settings.sidebarFolded = fold
            Core.saveSettings()
        }
    }

    func zoom(_ step: Int) {
        guard let tab = active, let w = tab.webView else { return }
        let steps: [CGFloat] = [0.5, 0.67, 0.75, 0.8, 0.9, 1, 1.1, 1.25, 1.5, 1.75, 2, 2.5, 3]
        var z = w.pageZoom
        if step == 0 { z = 1 } else if step > 0 { z = steps.first { $0 > z + 0.001 } ?? z } else { z = steps.last { $0 < z - 0.001 } ?? z }
        w.pageZoom = z
        toast("Zoom \(Int((z * 100).rounded()))%")
        if !isPrivate, let host = tab.host { Core.sites.update(host) { $0.zoom = Double(z) } }
    }

    // MARK: - Find

    @objc func showFind() {
        if findBar == nil {
            let bar = FindBar()
            card.addSubview(bar, positioned: .above, relativeTo: nil)
            NSLayoutConstraint.activate([
                bar.topAnchor.constraint(equalTo: card.topAnchor, constant: 10),
                bar.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -14),
            ])
            bar.onFind = { [weak self] text, back in self?.find(text, backwards: back) }
            bar.onClose = { [weak self] in self?.closeFind() }
            findBar = bar
        }
        window?.makeFirstResponder(findBar?.field)
    }

    @objc func findNext() { if let t = findBar?.field.stringValue { find(t, backwards: false) } else { showFind() } }
    @objc func findPrevious() { if let t = findBar?.field.stringValue { find(t, backwards: true) } else { showFind() } }

    private func find(_ text: String, backwards: Bool) {
        guard !text.isEmpty, let w = active?.webView else { findBar?.setFound(true); return }
        let cfg = WKFindConfiguration()
        cfg.backwards = backwards
        cfg.caseSensitive = false
        cfg.wraps = true
        w.find(text, configuration: cfg) { [weak self] result in self?.findBar?.setFound(result.matchFound) }
    }

    private func closeFind() {
        findBar?.removeFromSuperview()
        findBar = nil
        window?.makeFirstResponder(active?.webView)
    }

    func toast(_ text: String, action: String? = nil, _ run: (() -> Void)? = nil) { toast.show(text, action: action, run) }

    // MARK: - Window

    func windowShouldClose(_ sender: NSWindow) -> Bool {
        if Core.settings.confirmCloseMany, !isPrivate, tabs.count > 1 {
            let alert = NSAlert()
            alert.messageText = "Close this window and its \(tabs.count) tabs?"
            alert.addButton(withTitle: "Close Window")
            alert.addButton(withTitle: "Cancel")
            if alert.runModal() != .alertFirstButtonReturn { return false }
        }
        return true
    }

    func windowWillClose(_ notification: Notification) {
        if let obs = downloadsObserver {
            NotificationCenter.default.removeObserver(obs)
            downloadsObserver = nil
        }
        if !isPrivate && appInfo == nil && !isPopup { Browser.rememberFrame(window?.frame) }
        for t in tabs { t.close() }
        tabs.removeAll()
        Browser.windowClosed(self)
    }

    func windowDidBecomeMain(_ notification: Notification) { if !isPopup { Browser.lastMain = self } }

    func windowDidResize(_ notification: Notification) {
        if let root = window?.contentView { tintLayer.frame = root.bounds }
    }

    func window(_ window: NSWindow, willUseFullScreenPresentationOptions proposedOptions: NSApplication.PresentationOptions) -> NSApplication.PresentationOptions {
        var opts = proposedOptions
        opts.remove([.hideDock, .hideMenuBar])
        opts.insert([.fullScreen, .autoHideDock, .autoHideMenuBar])
        return opts
    }

    func windowWillEnterFullScreen(_ notification: Notification) {
        card.layer?.cornerRadius = 0
    }

    func windowDidEnterFullScreen(_ notification: Notification) {
        ensureAutoHideDockInFullscreen()
    }

    func windowDidExitFullScreen(_ notification: Notification) {
        applyLook()
    }

    private func ensureAutoHideDockInFullscreen() {
        // Keep auto-hidden Dock & menu bar accessible via screen-edge hover in fullscreen (never .hideDock).
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
            var opts = NSApp.presentationOptions
            if opts.contains(.hideDock) || opts.contains(.hideMenuBar) {
                opts.remove([.hideDock, .hideMenuBar])
                opts.insert([.autoHideDock, .autoHideMenuBar])
                NSApp.presentationOptions = opts
            }
        }
    }

    func applyLook() {
        guard let root = window?.contentView else { return }
        if appInfo != nil || isPopup {
            sidebar.isHidden = true
            sidebarSplitter.isHidden = true
            card.layer?.cornerRadius = 0
            NSLayoutConstraint.deactivate(layoutConstraints)
            layoutConstraints = [
                card.leadingAnchor.constraint(equalTo: root.leadingAnchor),
                card.trailingAnchor.constraint(equalTo: root.trailingAnchor),
                card.topAnchor.constraint(equalTo: root.topAnchor, constant: 28),
                card.bottomAnchor.constraint(equalTo: root.bottomAnchor),
            ]
            NSLayoutConstraint.activate(layoutConstraints)
            tintLayer.frame = root.bounds
            return
        }
        let f = CGFloat(min(16, max(0, Core.settings.pageFrame)))
        let right = Core.settings.sidebarRight
        let fs = window?.styleMask.contains(.fullScreen) == true
        card.layer?.cornerRadius = fs ? 0 : CGFloat(min(20, max(0, Core.settings.pageCorners)))
        sidebarSplitter.isHidden = sidebar.isHidden
        NSLayoutConstraint.deactivate(layoutConstraints)
        if right {
            layoutConstraints = [
                sidebar.trailingAnchor.constraint(equalTo: root.trailingAnchor),
                sidebar.topAnchor.constraint(equalTo: root.topAnchor),
                sidebar.bottomAnchor.constraint(equalTo: root.bottomAnchor),
                sidebarWidth,
                sidebarSplitter.centerXAnchor.constraint(equalTo: sidebar.leadingAnchor),
                sidebarSplitter.topAnchor.constraint(equalTo: root.topAnchor),
                sidebarSplitter.bottomAnchor.constraint(equalTo: root.bottomAnchor),
                sidebarSplitter.widthAnchor.constraint(equalToConstant: 6),
                card.trailingAnchor.constraint(equalTo: sidebar.leadingAnchor, constant: -f),
                card.leadingAnchor.constraint(equalTo: root.leadingAnchor, constant: f),
                card.topAnchor.constraint(equalTo: root.topAnchor, constant: f),
                card.bottomAnchor.constraint(equalTo: root.bottomAnchor, constant: -f),
            ]
        } else {
            layoutConstraints = [
                sidebar.leadingAnchor.constraint(equalTo: root.leadingAnchor),
                sidebar.topAnchor.constraint(equalTo: root.topAnchor),
                sidebar.bottomAnchor.constraint(equalTo: root.bottomAnchor),
                sidebarWidth,
                sidebarSplitter.centerXAnchor.constraint(equalTo: sidebar.trailingAnchor),
                sidebarSplitter.topAnchor.constraint(equalTo: root.topAnchor),
                sidebarSplitter.bottomAnchor.constraint(equalTo: root.bottomAnchor),
                sidebarSplitter.widthAnchor.constraint(equalToConstant: 6),
                card.leadingAnchor.constraint(equalTo: sidebar.trailingAnchor, constant: f),
                card.trailingAnchor.constraint(equalTo: root.trailingAnchor, constant: -f),
                card.topAnchor.constraint(equalTo: root.topAnchor, constant: f),
                card.bottomAnchor.constraint(equalTo: root.bottomAnchor, constant: -f),
            ]
        }
        NSLayoutConstraint.activate(layoutConstraints)

        tintLayer.frame = root.bounds
        let colors = Core.settings.themeColors.prefix(3).compactMap { NSColor(hex: $0) }
        if colors.isEmpty {
            tintLayer.opacity = 0
        } else {
            let a = Double(Core.settings.themeAngle) * .pi / 180
            let dx = sin(a), dy = -cos(a)
            tintLayer.startPoint = CGPoint(x: 0.5 - dx / 2, y: 0.5 + dy / 2)
            tintLayer.endPoint = CGPoint(x: 0.5 + dx / 2, y: 0.5 - dy / 2)
            tintLayer.colors = colors.count == 1 ? [colors[0].cgColor, colors[0].withAlphaComponent(0.75).cgColor] : colors.map(\.cgColor)
            let strength = Float(min(100, max(0, Core.settings.themeIntensity))) / 100.0 * (Core.isDark ? 0.55 : 0.42)
            tintLayer.opacity = strength
        }
    }

    var sessionData: SessionWindow {
        let keep = tabs.filter { !$0.url.isEmpty && !$0.url.hasPrefix(InternalScheme.origin + "https-fail") }
        return SessionWindow(tabs: keep.map { SessionTab(url: $0.url, title: $0.title, sleptAt: $0.isAsleep ? $0.sleptAt : nil) },
                             active: active.flatMap { keep.firstIndex(of: $0) } ?? 0,
                             frame: window.map { NSStringFromRect($0.frame) })
    }

    /// Restores saved tabs asleep, waking only the one you were on.
    func restore(_ saved: SessionWindow) {
        for s in saved.tabs {
            let t = Tab(url: s.url, title: s.title, owner: self)
            t.sleptAt = s.sleptAt
            tabs.append(t)
        }
        rebuildTabList()
        if tabs.isEmpty { newTab() } else { select(tabs[min(max(saved.active, 0), tabs.count - 1)]) }
    }

    static func keepAwake(_ tab: Tab) -> Bool {
        let list = Core.settings.neverSleep
        guard !list.isEmpty, let host = tab.host else { return false }
        let bare = host.hasPrefix("www.") ? String(host.dropFirst(4)) : host
        return list.contains { s in bare.caseInsensitiveCompare(s) == .orderedSame || bare.lowercased().hasSuffix("." + s.lowercased()) }
    }

    /// Puts tabs you haven't looked at for a while to sleep. Tabs playing sound, video, or transferring files stay awake.
    func napIdleTabs() {
        let limit = TimeInterval(max(1, Core.settings.sleepMinutes) * 60)
        for t in tabs where t !== active && !t.isAsleep && Date().timeIntervalSince(t.lastActive) > limit {
            if t.isScreenSharing || Self.keepAwake(t) { continue }
            if Core.settings.keepActiveTransfersAwake && t.isTransferring { continue }
            t.isPlaying { [weak self, weak t] playing in
                guard let self, let t, !playing, t !== self.active else { return }
                if Core.settings.keepActiveTransfersAwake && t.isTransferring { return }
                t.sleep()
            }
        }
    }

    func closeUnusedTabs() {
        let hours = Core.settings.closeUnusedHours
        guard hours > 0, !isPrivate else { return }
        let limit = TimeInterval(hours * 3600)
        let old = tabs.filter { $0 !== active && Date().timeIntervalSince($0.lastActive) > limit && !$0.isScreenSharing && !Self.keepAwake($0) && !(Core.settings.keepActiveTransfersAwake && $0.isTransferring) }
        for t in old { closeTab(t) }
        if !old.isEmpty {
            toast("Closed \(old.count) tab\(old.count == 1 ? "" : "s") you hadn't used in a while")
        }
    }

    var awakeCount: Int { tabs.filter { !$0.isAsleep }.count }
    var asleepCount: Int { tabs.filter(\.isAsleep).count }

    // MARK: - Navigation (WKNavigationDelegate)

    func tab(for webView: WKWebView) -> Tab? { tabs.first { $0.webView === webView } }

    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard let url = action.request.url, let tab = tab(for: webView) else { return decisionHandler(.allow) }
        let scheme = url.scheme?.lowercased() ?? ""
        let mainFrame = action.targetFrame?.isMainFrame ?? true

        if action.shouldPerformDownload { return decisionHandler(.download) }

        if scheme == InternalScheme.scheme {
            // Drift's pages open only when Drift (or one of its own pages) asks, never from a website.
            let source = (action.sourceFrame as WKFrameInfo?)?.securityOrigin.protocol
            let ok = mainFrame && (source == InternalScheme.scheme || tab.pendingInternal == url.absoluteString
                                   || action.navigationType == .backForward || action.navigationType == .reload)
            tab.pendingInternal = nil
            return decisionHandler(ok ? .allow : .cancel)
        }

        if !["http", "https", "about", "blob", "data", "file", "javascript"].contains(scheme) {
            // mailto:, tel:, zoommtg: … go to the app that handles them, only when you clicked.
            if action.navigationType == .linkActivated || action.navigationType == .other, mainFrame {
                NSWorkspace.shared.open(url)
            }
            return decisionHandler(.cancel)
        }

        if scheme == "http", mainFrame, Core.settings.httpsOnly, let host = url.host, !UrlUtil.isLocal(host), !Core.sites.get(host).allowHttp,
           var parts = URLComponents(url: url, resolvingAgainstBaseURL: false) {
            parts.scheme = "https"
            if parts.port == 80 { parts.port = nil }
            if let secure = parts.url {
                tab.httpsUpgradeFrom = url.absoluteString
                decisionHandler(.cancel)
                webView.load(URLRequest(url: secure))
                return
            }
        }

        if action.navigationType == .linkActivated, mainFrame, action.modifierFlags.contains(.command) || action.buttonNumber == 2 {
            newTab(url.absoluteString, activate: action.modifierFlags.contains(.shift), after: tab)
            return decisionHandler(.cancel)
        }
        decisionHandler(.allow)
    }

    func webView(_ webView: WKWebView, decidePolicyFor response: WKNavigationResponse, decisionHandler: @escaping (WKNavigationResponsePolicy) -> Void) {
        guard response.isForMainFrame else { return decisionHandler(.allow) }
        if let http = response.response as? HTTPURLResponse,
           (http.value(forHTTPHeaderField: "Content-Disposition") ?? "").lowercased().hasPrefix("attachment") {
            return decisionHandler(.download)
        }
        decisionHandler(response.canShowMIMEType ? .allow : .download)
    }

    func webView(_ webView: WKWebView, navigationAction: WKNavigationAction, didBecome download: WKDownload) { Downloads.shared.track(download, tab: tab(for: webView)) }
    func webView(_ webView: WKWebView, navigationResponse: WKNavigationResponse, didBecome download: WKDownload) { Downloads.shared.track(download, tab: tab(for: webView)) }

    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        if let t = tab(for: webView) {
            t.uploads = 0
            t.isScreenSharing = false
        }
    }

    func webView(_ webView: WKWebView, didCommit navigation: WKNavigation!) {
        guard let tab = tab(for: webView) else { return }
        if webView.url?.scheme == "https" { tab.httpsUpgradeFrom = nil }
        if let host = tab.host { webView.pageZoom = Core.sites.get(host).zoom }
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        guard let tab = tab(for: webView), let url = webView.url?.absoluteString else { return }
        tab.httpsUpgradeFrom = nil
        if !isPrivate, url.hasPrefix("http") { Core.history.add(url: url, title: webView.title ?? "") }
        if let host = tab.host {
            let css = Core.sites.get(host).css
            if !css.isEmpty, let data = try? JSONSerialization.data(withJSONObject: [css]), let json = String(data: data, encoding: .utf8) {
                webView.evaluateJavaScript("(() => { let s = document.getElementById('drift-css'); if (!s) { s = document.createElement('style'); s.id = 'drift-css'; document.documentElement.appendChild(s); } s.textContent = \(json)[0]; })()")
            }
            Favicons.fetch(for: webView) { [weak self, weak tab] icon in
                guard let self, let tab else { return }
                tab.icon = icon
                self.tabChanged(tab)
            }
        }
        Browser.saveSessionSoon()
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        guard let tab = tab(for: webView) else { return }
        let e = error as NSError
        if e.code == NSURLErrorCancelled || (e.domain == "WebKitErrorDomain" && e.code == 102) { return }
        if let from = tab.httpsUpgradeFrom {
            tab.httpsUpgradeFrom = nil
            tab.load(InternalScheme.url("https-fail.html#" + from.uriEscaped))
            return
        }
        let failed = (e.userInfo[NSURLErrorFailingURLStringErrorKey] as? String) ?? tab.url
        let host = UrlUtil.host(failed) ?? failed
        let html = """
        <!doctype html><meta charset="utf-8"><title>\(Self.escape(host))</title>
        <style>body{font:15px -apple-system,system-ui;display:grid;place-items:center;height:90vh;margin:0;color:#444;background:#faf9fe}
        @media(prefers-color-scheme:dark){body{color:#ccc;background:#17151f}} h1{font-size:22px;margin:0 0 8px} p{margin:0 0 18px;max-width:440px}
        button{font:inherit;padding:8px 16px;border-radius:9px;border:0;background:#8b5cf6;color:#fff;cursor:pointer}</style>
        <div><h1>Can't open \(Self.escape(host))</h1><p>\(Self.escape(e.localizedDescription))</p><button onclick="location.reload()">Try again</button></div>
        """
        webView.loadHTMLString(html, baseURL: URL(string: failed))
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        guard let tab = tab(for: webView) else { return }
        tab.isScreenSharing = false
        if tab === active {
            toast("This page was reloaded after a media/engine reset")
            webView.reload()
        } else {
            tab.sleep()
        }
    }

    func webView(_ webView: WKWebView, respondTo challenge: URLAuthenticationChallenge, completionHandler: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void) {
        let method = challenge.protectionSpace.authenticationMethod
        guard method == NSURLAuthenticationMethodHTTPBasic || method == NSURLAuthenticationMethodHTTPDigest else {
            return completionHandler(.performDefaultHandling, nil)
        }
        let alert = NSAlert()
        alert.messageText = "Sign in to \(challenge.protectionSpace.host)"
        alert.informativeText = "This site asks for a user name and password. Drift sends them only to this site."
        let user = NSTextField(frame: NSRect(x: 0, y: 30, width: 260, height: 24))
        user.placeholderString = "User name"
        let pass = NSSecureTextField(frame: NSRect(x: 0, y: 0, width: 260, height: 24))
        pass.placeholderString = "Password"
        let box = NSView(frame: NSRect(x: 0, y: 0, width: 260, height: 54))
        box.addSubview(user)
        box.addSubview(pass)
        alert.accessoryView = box
        alert.addButton(withTitle: "Sign In")
        alert.addButton(withTitle: "Cancel")
        alert.window.initialFirstResponder = user
        guard let window else { return completionHandler(.cancelAuthenticationChallenge, nil) }
        alert.beginSheetModal(for: window) { r in
            if r == .alertFirstButtonReturn {
                completionHandler(.useCredential, URLCredential(user: user.stringValue, password: pass.stringValue, persistence: .forSession))
            } else {
                completionHandler(.cancelAuthenticationChallenge, nil)
            }
        }
    }

    // MARK: - Pages asking for things (WKUIDelegate)

    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration, for action: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        let opener = tab(for: webView)
        let targetUrl = action.request.url?.absoluteString
        let hasFeatures = windowFeatures.width != nil || windowFeatures.height != nil || windowFeatures.x != nil || windowFeatures.y != nil
        if (opener?.isInternal != true) && (hasFeatures || UrlUtil.isSignInPopupUrl(targetUrl)) {
            let w = max(380, min(1100, windowFeatures.width?.doubleValue ?? 520))
            let h = max(440, min(900, windowFeatures.height?.doubleValue ?? 680))
            var rect = NSRect(x: 0, y: 0, width: w, height: h)
            if let wf = window?.frame {
                rect.origin = NSPoint(x: wf.midX - w / 2, y: wf.midY - h / 2)
            }
            let pop = BrowserWindow(isPrivate: isPrivate, frame: rect, isPopup: true, dataStore: dataStore)
            Browser.windows.append(pop)
            let popTab = pop.newTab(nil, activate: true, after: nil, configuration: configuration)
            popTab.opener = opener
            pop.showWindow(nil)
            pop.window?.makeKeyAndOrderFront(nil)
            return popTab.webView
        }
        let tab = newTab(nil, activate: true, after: opener, configuration: configuration)
        return tab.webView
    }

    func webViewDidClose(_ webView: WKWebView) {
        guard let tab = tab(for: webView) else { return }
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            if self.isPopup {
                let returnTo = tab.opener?.owner
                self.window?.close()
                returnTo?.window?.makeKeyAndOrderFront(nil)
                return
            }
            self.closeTab(tab, selectOpener: true)
        }
    }

    func webView(_ webView: WKWebView, runJavaScriptAlertPanelWithMessage message: String, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping () -> Void) {
        let alert = pageAlert(message, frame)
        alert.addButton(withTitle: "OK")
        present(alert) { _ in completionHandler() }
    }

    func webView(_ webView: WKWebView, runJavaScriptConfirmPanelWithMessage message: String, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping (Bool) -> Void) {
        let alert = pageAlert(message, frame)
        alert.addButton(withTitle: "OK")
        alert.addButton(withTitle: "Cancel")
        present(alert) { completionHandler($0 == .alertFirstButtonReturn) }
    }

    func webView(_ webView: WKWebView, runJavaScriptTextInputPanelWithPrompt prompt: String, defaultText: String?, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping (String?) -> Void) {
        let alert = pageAlert(prompt, frame)
        let field = NSTextField(frame: NSRect(x: 0, y: 0, width: 280, height: 24))
        field.stringValue = defaultText ?? ""
        alert.accessoryView = field
        alert.addButton(withTitle: "OK")
        alert.addButton(withTitle: "Cancel")
        alert.window.initialFirstResponder = field
        present(alert) { completionHandler($0 == .alertFirstButtonReturn ? field.stringValue : nil) }
    }

    func webView(_ webView: WKWebView, runOpenPanelWith parameters: WKOpenPanelParameters, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping ([URL]?) -> Void) {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = parameters.allowsMultipleSelection
        panel.canChooseDirectories = parameters.allowsDirectories
        panel.canChooseFiles = true
        guard let window else { return completionHandler(nil) }
        panel.beginSheetModal(for: window) { completionHandler($0 == .OK ? panel.urls : nil) }
    }

    func webView(_ webView: WKWebView, requestMediaCapturePermissionFor origin: WKSecurityOrigin, initiatedByFrame frame: WKFrameInfo, type: WKMediaCaptureType, decisionHandler: @escaping (WKPermissionDecision) -> Void) {
        decisionHandler(.prompt)
    }

    private func pageAlert(_ message: String, _ frame: WKFrameInfo) -> NSAlert {
        let alert = NSAlert()
        alert.messageText = "\(frame.securityOrigin.host) says"
        alert.informativeText = message.prefixString(2000)
        return alert
    }

    private func present(_ alert: NSAlert, _ done: @escaping (NSApplication.ModalResponse) -> Void) {
        if let window { alert.beginSheetModal(for: window, completionHandler: done) } else { done(alert.runModal()) }
    }

    static func escape(_ s: String) -> String {
        s.replacingOccurrences(of: "&", with: "&amp;").replacingOccurrences(of: "<", with: "&lt;").replacingOccurrences(of: ">", with: "&gt;").replacingOccurrences(of: "\"", with: "&quot;")
    }
}
