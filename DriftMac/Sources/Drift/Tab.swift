import AppKit
import WebKit

final class DriftWebView: WKWebView {
    var onInspectPoint: ((NSPoint) -> Void)?

    override func willOpenMenu(_ menu: NSMenu, with event: NSEvent) {
        super.willOpenMenu(menu, with: event)
        guard url?.scheme != InternalScheme.scheme else { return }
        menu.addItem(.separator())
        let item = NSMenuItem(title: "Inspect Element (Drift)", action: #selector(driftInspectMenu(_:)), keyEquivalent: "")
        item.target = self
        let pt = convert(event.locationInWindow, from: nil)
        item.representedObject = NSValue(point: NSPoint(x: pt.x, y: bounds.height - pt.y))
        menu.addItem(item)
    }

    @objc private func driftInspectMenu(_ sender: NSMenuItem) {
        let pt = (sender.representedObject as? NSValue)?.pointValue ?? .zero
        onInspectPoint?(pt)
    }
}

/// One tab. Its web view can be put to sleep (freed) and woken again where it was.
@MainActor
final class Tab: NSObject {
    let id = UUID().uuidString
    var url: String
    var title: String
    var icon: NSImage?
    private(set) var webView: WKWebView?
    weak var owner: BrowserWindow?
    weak var opener: Tab?
    var lastActive = Date()
    var sleptAt: Date?
    var downloads = 0
    var uploads = 0
    var isScreenSharing = false
    var isLoading = false
    var progress = 0.0
    /// The one drift:// page the app itself asked this tab to open (websites can't open Drift's pages).
    var pendingInternal: String?
    /// The http:// address Drift upgraded to https, to explain if the secure version fails.
    var httpsUpgradeFrom: String?
    private var savedState: Any?
    private var observers: [NSKeyValueObservation] = []

    var isAsleep: Bool { webView == nil }
    var isTransferring: Bool { downloads > 0 || uploads > 0 }
    var isInternal: Bool { url.hasPrefix(InternalScheme.origin) }
    var host: String? { isInternal ? nil : UrlUtil.host(url) }
    var canGoBack: Bool { webView?.canGoBack ?? false }
    var canGoForward: Bool { webView?.canGoForward ?? false }

    var displayTitle: String {
        if !title.isEmpty { return title }
        if url.hasPrefix(InternalScheme.url("newtab.html")) || url.isEmpty { return "New tab" }
        if url.hasPrefix(InternalScheme.url("settings.html")) { return "Settings" }
        if url.hasPrefix(InternalScheme.url("downloads.html")) { return "Downloads" }
        if url.hasPrefix(InternalScheme.url("inspect.html")) { return "Inspect" }
        return UrlUtil.pretty(url)
    }

    init(url: String, title: String = "", owner: BrowserWindow) {
        self.url = url
        self.title = title
        self.owner = owner
        self.icon = Favicons.image(UrlUtil.host(url))
        super.init()
    }

    /// The web view, created (woken) when needed. With a configuration from WebKit (a page opening a window)
    /// the view must use it and must not load anything itself.
    @discardableResult
    func wake(configuration: WKWebViewConfiguration? = nil) -> WKWebView {
        if let webView { return webView }
        guard let owner else { fatalError("tab without a window") }
        sleptAt = nil
        let cfg = configuration ?? owner.makeConfiguration()
        cfg.preferences.setValue(true, forKey: "developerExtrasEnabled")
        let w = DriftWebView(frame: .zero, configuration: cfg)
        w.onInspectPoint = { [weak owner, weak self] pt in
            guard let self else { return }
            owner?.openInspectAt(tab: self, point: pt)
        }
        w.navigationDelegate = owner
        w.uiDelegate = owner
        w.allowsBackForwardNavigationGestures = true
        w.allowsMagnification = true
        if #available(macOS 13.3, *) { w.isInspectable = true }
        w.underPageBackgroundColor = .windowBackgroundColor
        webView = w
        observe(w)
        if configuration == nil {
            if let s = savedState {
                if isInternal { pendingInternal = url }
                w.interactionState = s
                savedState = nil
            } else if !url.isEmpty {
                load(url)
            }
        }
        if let host { w.pageZoom = Core.sites.get(host).zoom }
        return w
    }

    private static func onMain(_ work: @escaping @MainActor @Sendable () -> Void) {
        if Thread.isMainThread { MainActor.assumeIsolated(work) }
        else { DispatchQueue.main.async { MainActor.assumeIsolated(work) } }
    }

    private func observe(_ w: WKWebView) {
        observers = [
            w.observe(\.title, options: [.new]) { [weak self] wv, _ in
                Self.onMain {
                    guard let self else { return }
                    self.title = wv.title ?? ""
                    if let u = wv.url?.absoluteString, self.owner?.isPrivate == false { Core.history.setTitle(url: u, title: self.title) }
                    self.owner?.tabChanged(self)
                }
            },
            w.observe(\.url, options: [.new]) { [weak self] wv, _ in
                Self.onMain {
                    guard let self, let u = wv.url?.absoluteString else { return }
                    if UrlUtil.host(u) != UrlUtil.host(self.url) { self.icon = Favicons.image(UrlUtil.host(u)) }
                    self.url = u
                    self.owner?.tabChanged(self)
                }
            },
            w.observe(\.isLoading, options: [.new]) { [weak self] wv, _ in
                Self.onMain {
                    guard let self else { return }
                    self.isLoading = wv.isLoading
                    self.owner?.tabChanged(self)
                }
            },
            w.observe(\.estimatedProgress, options: [.new]) { [weak self] wv, _ in
                Self.onMain {
                    guard let self else { return }
                    self.progress = wv.estimatedProgress
                    self.owner?.progressChanged(self)
                }
            },
            w.observe(\.canGoBack, options: [.new]) { [weak self] _, _ in
                Self.onMain {
                    guard let self else { return }
                    self.owner?.tabChanged(self)
                }
            },
            w.observe(\.canGoForward, options: [.new]) { [weak self] _, _ in
                Self.onMain {
                    guard let self else { return }
                    self.owner?.tabChanged(self)
                }
            },
            w.observe(\.fullscreenState, options: [.new]) { [weak self] wv, _ in
                let fs = wv.fullscreenState != .notInFullscreen
                Self.onMain {
                    guard let self else { return }
                    self.owner?.fullscreenChanged(self, inFullscreen: fs)
                }
            },
        ]
    }

    func load(_ address: String) {
        guard let u = URL(string: address) else { return }
        if u.scheme == InternalScheme.scheme { pendingInternal = u.absoluteString }
        url = address
        if let w = webView {
            if u.isFileURL { w.loadFileURL(u, allowingReadAccessTo: u.deletingLastPathComponent()) } else { w.load(URLRequest(url: u)) }
        } else {
            wake()
        }
    }

    /// Frees the page's memory and keeps where it was (history, scroll) to come back to.
    func sleep() {
        guard let w = webView else { return }
        savedState = w.interactionState
        observers.removeAll()
        w.stopLoading()
        w.navigationDelegate = nil
        w.uiDelegate = nil
        w.removeFromSuperview()
        webView = nil
        sleptAt = Date()
        downloads = 0
        uploads = 0
        isScreenSharing = false
        isLoading = false
        owner?.tabChanged(self)
    }

    /// Closes for good.
    func close() {
        observers.removeAll()
        downloads = 0
        uploads = 0
        isScreenSharing = false
        if let w = webView {
            w.stopLoading()
            w.navigationDelegate = nil
            w.uiDelegate = nil
            w.removeFromSuperview()
            DispatchQueue.main.async { _ = w }
        }
        webView = nil
    }

    /// Whether the page is playing sound or video right now (such tabs never nap).
    func isPlaying(_ done: @escaping (Bool) -> Void) {
        guard let w = webView else { return done(false) }
        w.requestMediaPlaybackState { state in done(state == .playing) }
    }
}
