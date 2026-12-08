import AppKit
import WebKit

/// Every open window, the saved session, and things that touch all windows at once.
@MainActor
enum Browser {
    static var windows: [BrowserWindow] = []
    static weak var lastMain: BrowserWindow?
    private static var saveWork: DispatchWorkItem?
    private static var lastFrame: NSRect?

    static var current: BrowserWindow? {
        if let w = NSApp.keyWindow?.windowController as? BrowserWindow { return w }
        if let w = NSApp.mainWindow?.windowController as? BrowserWindow { return w }
        return lastMain ?? windows.last
    }

    static func find(_ webView: WKWebView) -> (window: BrowserWindow, tab: Tab)? {
        for w in windows { if let t = w.tab(for: webView) { return (w, t) } }
        return nil
    }

    @discardableResult
    static func openWindow(isPrivate: Bool = false, url: String? = nil, restore: SessionWindow? = nil, app: InstalledWebApp? = nil) -> BrowserWindow {
        var frame: NSRect?
        if !isPrivate, app == nil, let s = restore?.frame ?? Core.settings.windowFrame { frame = NSRectFromString(s) }
        if let f = frame, !NSScreen.screens.contains(where: { $0.visibleFrame.intersects(f) }) { frame = nil }
        if let f = frame, windows.contains(where: { $0.window?.frame.origin == f.origin }) { frame = f.offsetBy(dx: 24, dy: -24) }
        let w = BrowserWindow(isPrivate: isPrivate, frame: frame, app: app)
        windows.append(w)
        if let app { w.newTab(app.url) }
        else if let restore { w.restore(restore) }
        else { w.newTab(url) }
        w.showWindow(nil)
        w.window?.makeKeyAndOrderFront(nil)
        lastMain = w
        return w
    }

    static func windowClosed(_ w: BrowserWindow) {
        windows.removeAll { $0 === w }
        if lastMain === w { lastMain = windows.last }
        saveSessionSoon()
    }

    static func rememberFrame(_ frame: NSRect?) {
        guard let frame else { return }
        Core.settings.windowFrame = NSStringFromRect(frame)
        Core.saveSettings()
    }

    /// Opens a link from another app in a tab.
    static func open(_ url: String) {
        if let w = current, !w.isPopup { w.newTab(url) }
        else if let w = windows.last(where: { !$0.isPopup }) { w.newTab(url); w.window?.makeKeyAndOrderFront(nil) }
        else { openWindow(url: url) }
        NSApp.activate(ignoringOtherApps: true)
    }

    static func toast(_ text: String, action: String? = nil, _ run: (() -> Void)? = nil) {
        current?.toast(text, action: action, run)
    }

    static func refreshChrome() { for w in windows { w.refreshAllRows() } }

    /// After a site's preferences change: zoom and custom style, live on its open tabs.
    static func applySite(_ host: String) {
        let p = Core.sites.get(host)
        for w in windows {
            for t in w.tabs where t.host == host {
                guard let wv = t.webView else { continue }
                wv.pageZoom = p.zoom
                if let data = try? JSONSerialization.data(withJSONObject: [p.css]), let json = String(data: data, encoding: .utf8) {
                    wv.evaluateJavaScript("(() => { let s = document.getElementById('drift-css'); if (!s) { s = document.createElement('style'); s.id = 'drift-css'; document.documentElement.appendChild(s); } s.textContent = \(json)[0]; })()")
                }
            }
        }
    }

    // MARK: - Session

    static func saveSessionSoon() {
        saveWork?.cancel()
        let work = DispatchWorkItem { MainActor.assumeIsolated { saveSession() } }
        saveWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 2, execute: work)
    }

    static func saveSession() {
        let list = windows.filter { !$0.isPrivate && !$0.isPopup && $0.appInfo == nil && !$0.tabs.isEmpty }.map(\.sessionData)
        JSONFile.save(list, Paths.session)
    }

    static func restoreSession() -> Bool {
        guard Core.settings.restoreTabs else { return false }
        guard let list = JSONFile.load([SessionWindow].self, Paths.session), !list.isEmpty else { return false }
        for s in list where !s.tabs.isEmpty { openWindow(restore: s) }
        return !windows.isEmpty
    }

    // MARK: - Clearing data

    static func clearData(_ kinds: Set<String>) async {
        if kinds.contains("history") {
            Core.history.clear()
            Favicons.clear()
        }
        var types = Set<String>()
        if kinds.contains("cookies") {
            types.formUnion([WKWebsiteDataTypeCookies, WKWebsiteDataTypeLocalStorage, WKWebsiteDataTypeSessionStorage,
                             WKWebsiteDataTypeIndexedDBDatabases, WKWebsiteDataTypeWebSQLDatabases, WKWebsiteDataTypeServiceWorkerRegistrations])
        }
        if kinds.contains("cache") {
            types.formUnion([WKWebsiteDataTypeDiskCache, WKWebsiteDataTypeMemoryCache, WKWebsiteDataTypeFetchCache, WKWebsiteDataTypeOfflineWebApplicationCache])
        }
        if kinds.contains("autofill"), #available(macOS 14.0, *) {
            types.formUnion([WKWebsiteDataTypeSearchFieldRecentSearches, WKWebsiteDataTypeHashSalt])
        }
        guard !types.isEmpty else { return }
        await WKWebsiteDataStore.default().removeData(ofTypes: types, modifiedSince: .distantPast)
    }

    // MARK: - Tab naps

    private static var napTimer: Timer?

    static func startNapping() {
        napTimer = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { _ in
            MainActor.assumeIsolated {
                for w in windows {
                    w.napIdleTabs()
                    w.closeUnusedTabs()
                }
                Core.history.save()
            }
        }
    }
}
