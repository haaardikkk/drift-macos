import AppKit
import WebKit
import UniformTypeIdentifiers

/// The animated first-run setup on macOS. A locked-down page that only talks to this window.
@MainActor
final class OnboardingWindow: NSWindowController, NSWindowDelegate, WKNavigationDelegate, WKUIDelegate {
    static var current: OnboardingWindow?

    let webView: WKWebView
    private var onFinished: (() -> Void)?
    private var finished = false

    static func show(onFinished: @escaping () -> Void) {
        if let existing = current {
            existing.window?.makeKeyAndOrderFront(nil)
            return
        }
        let w = OnboardingWindow(onFinished: onFinished)
        current = w
        w.showWindow(nil)
        w.window?.makeKeyAndOrderFront(nil)
    }

    private init(onFinished: @escaping () -> Void) {
        self.onFinished = onFinished

        let cfg = WKWebViewConfiguration()
        cfg.websiteDataStore = .default()
        cfg.userContentController = Bridge.controller
        cfg.setURLSchemeHandler(InternalScheme(), forURLScheme: InternalScheme.scheme)
        webView = WKWebView(frame: .zero, configuration: cfg)
        webView.translatesAutoresizingMaskIntoConstraints = false

        let win = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 980, height: 680),
            styleMask: [.titled, .closable, .miniaturizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        win.titlebarAppearsTransparent = true
        win.titleVisibility = .hidden
        win.title = "Welcome to Drift"
        win.isMovableByWindowBackground = true
        win.isReleasedWhenClosed = false
        win.backgroundColor = NSColor(srgbRed: 0.035, green: 0.035, blue: 0.043, alpha: 1)
        win.center()

        super.init(window: win)
        win.delegate = self
        webView.navigationDelegate = self
        webView.uiDelegate = self

        if let root = win.contentView {
            root.addSubview(webView)
            NSLayoutConstraint.activate([
                webView.leadingAnchor.constraint(equalTo: root.leadingAnchor),
                webView.trailingAnchor.constraint(equalTo: root.trailingAnchor),
                webView.topAnchor.constraint(equalTo: root.topAnchor),
                webView.bottomAnchor.constraint(equalTo: root.bottomAnchor),
            ])
        }

        if let url = URL(string: InternalScheme.url("onboarding.html")) {
            webView.load(URLRequest(url: url))
        }
    }

    required init?(coder: NSCoder) { fatalError() }

    func handleMessage(_ cmd: String, _ m: [String: Any]) {
        func str(_ key: String, _ max: Int = 4096) -> String { ((m[key] as? String) ?? "").prefixString(max) }

        switch cmd {
        case "drag":
            if let event = NSApp.currentEvent { window?.performDrag(with: event) }
        case "minimize":
            window?.miniaturize(nil)
        case "close":
            window?.close()
        case "ob-init":
            let name = NSFullUserName().isEmpty ? NSUserName() : NSFullUserName()
            Bridge.send(webView, [
                "type": "ob-init",
                "browsers": Importers.detect().map { ["id": $0.id, "name": $0.name] },
                "engines": JSONFile.object(SearchEngines.all),
                "user": name,
            ])
        case "ob-import-bookmarks":
            var added = 0
            var found = 0
            if let ids = m["ids"] as? [Any] {
                for case let id as String in ids {
                    let r = Importers.importFrom(id)
                    added += r.added
                    found += max(0, r.found)
                }
            }
            Bridge.send(webView, ["type": "ob-bm-done", "count": added, "found": found])
        case "ob-import-html":
            let panel = NSOpenPanel()
            panel.title = "Choose an exported bookmarks file"
            panel.allowedContentTypes = [.html]
            var count = 0
            if panel.runModal() == .OK, let url = panel.url, let list = Importers.readHtml(url) {
                count = Core.bookmarks.addRange(list)
            }
            Bridge.send(webView, ["type": "ob-bm-done", "count": count])
        case "ob-wallpaper":
            guard let window else { break }
            let panel = NSOpenPanel()
            panel.title = "Choose a wallpaper"
            panel.allowedContentTypes = [.image]
            panel.beginSheetModal(for: window) { [weak self] r in
                Task { @MainActor in
                    guard let self, r == .OK, let url = panel.url, BrowserWindow.saveWallpaper(from: url),
                          let data = try? Data(contentsOf: Paths.wallpaper) else { return }
                    Bridge.send(self.webView, [
                        "type": "ob-wallpaper",
                        "data": "data:image/jpeg;base64," + data.base64EncodedString(),
                    ])
                }
            }
        case "ob-finish":
            finish(m["settings"] as? [String: Any])
        default:
            break
        }
    }

    private func finish(_ s: [String: Any]?) {
        if let s {
            var st = Core.settings
            func str(_ k: String, _ d: String) -> String { (s[k] as? String) ?? d }
            func bool(_ k: String, _ d: Bool) -> Bool { (s[k] as? Bool) ?? d }
            func int(_ k: String, _ d: Int) -> Int {
                if let n = s[k] as? Int { return n }
                if let f = s[k] as? Double { return Int(f) }
                return d
            }

            st.userName = str("userName", "").trimmingCharacters(in: .whitespacesAndNewlines).prefixString(40)
            let theme = str("theme", "dark")
            st.theme = ["dark", "light", "system"].contains(theme) ? theme : "dark"
            let accent = str("accent", "#8B5CF6")
            st.accent = accent.hasPrefix("#") && NSColor(hex: accent) != nil ? accent.prefixString(9) : "#8B5CF6"
            let wall = str("wallpaper", "gradient:aurora")
            st.wallpaper = BrowserWindow.validWallpaper(wall) ? wall : "gradient:aurora"
            let engine = str("searchEngine", "duckduckgo")
            st.searchEngine = SearchEngines.all.contains(where: { $0.id == engine }) ? engine : "duckduckgo"
            st.sleepMinutes = min(240, max(1, int("sleepMinutes", 3)))
            st.blockAds = bool("blockAds", true)
            st.updateBlockLists = bool("updateBlockLists", true)
            st.strictTracking = bool("strictTracking", true)
            st.httpsOnly = bool("httpsOnly", true)
            st.smartScreen = bool("smartScreen", true)
            st.clearOnExit = bool("clearOnExit", false)
            st.autoFloatVideo = bool("autoFloatVideo", true)
            st.tabsOnTop = bool("tabsOnTop", false)
            st.searchSuggestions = bool("searchSuggestions", true)
            Core.settings = st
        }
        Core.settings.setupDone = true
        Core.saveSettings()
        Core.applyTheme()
        Core.blocker.apply()
        if Core.settings.blockAds, Core.settings.updateBlockLists {
            Task { _ = await Core.blocker.update() }
        }

        finished = true
        let done = onFinished
        onFinished = nil
        OnboardingWindow.current = nil
        window?.close()
        done?()
    }

    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        let ok = action.request.url?.scheme?.lowercased() == InternalScheme.scheme
        decisionHandler(ok ? .allow : .cancel)
    }

    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration, for action: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        nil
    }

    func windowWillClose(_ notification: Notification) {
        OnboardingWindow.current = nil
        if !finished { NSApp.terminate(nil) }
    }
}
