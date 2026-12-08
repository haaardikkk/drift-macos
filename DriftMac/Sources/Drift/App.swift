import AppKit
import WebKit

@main
@MainActor
enum DriftMain {
    static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.setActivationPolicy(.regular)
        withExtendedLifetime(delegate) { app.run() }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private var pendingURLs: [String] = []
    private var launched = false
    private let bookmarksMenu = NSMenu(title: "Bookmarks")

    func applicationWillFinishLaunching(_ notification: Notification) {
        NSApp.mainMenu = buildMenu()
        Core.applyTheme()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        Core.load()
        Core.blocker.load()
        Task {
            await Core.blocker.start()
            if Core.settings.blockAds, Core.settings.updateBlockLists { _ = await Core.blocker.update() }
        }
        if !Core.settings.setupDone {
            OnboardingWindow.show { [weak self] in self?.launchBrowser() }
            NSApp.activate(ignoringOtherApps: true)
            return
        }
        launchBrowser()
    }

    private func launchBrowser() {
        if let arg = CommandLine.arguments.first(where: { $0.hasPrefix("--app=") }) {
            let id = String(arg.dropFirst("--app=".count))
            if WebAppStore.isValidId(id), let app = Core.apps.get(id) {
                Browser.openWindow(app: app)
                launched = true
                Browser.startNapping()
                NSApp.activate(ignoringOtherApps: true)
                return
            }
        }
        if pendingURLs.isEmpty {
            if !Browser.restoreSession() { Browser.openWindow() }
        } else {
            _ = Browser.restoreSession()
            for u in pendingURLs { Browser.open(u) }
        }
        pendingURLs.removeAll()
        launched = true
        Browser.startNapping()
        NSApp.activate(ignoringOtherApps: true)
    }

    /// Links and files from other apps (when Drift is your default browser).
    func application(_ application: NSApplication, open urls: [URL]) {
        for u in urls { openExternal(u.absoluteString) }
    }

    private func openExternal(_ s: String) {
        guard let scheme = URL(string: s)?.scheme?.lowercased(), ["http", "https", "file"].contains(scheme) else { return }
        if launched { Browser.open(s) } else { pendingURLs.append(s) }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if let ob = OnboardingWindow.current {
            ob.window?.makeKeyAndOrderFront(nil)
            return true
        }
        if !Core.settings.setupDone {
            OnboardingWindow.show { [weak self] in self?.launchBrowser() }
            return true
        }
        if Browser.windows.isEmpty { Browser.openWindow() }
        return true
    }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        Browser.saveSession()
        Core.history.save()
        guard Core.settings.clearOnExit else { return .terminateNow }
        Task { @MainActor in
            await Browser.clearData(["history", "cookies", "cache"])
            try? FileManager.default.removeItem(at: Paths.session)
            NSApp.reply(toApplicationShouldTerminate: true)
        }
        return .terminateLater
    }

    // Keep the session when the last window closes; Drift stays in the Dock like other Mac browsers.
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }

    func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool { true }

    // MARK: - Menu

    private func buildMenu() -> NSMenu {
        let main = NSMenu()

        func menu(_ title: String, _ items: [NSMenuItem]) -> NSMenu {
            let m = NSMenu(title: title)
            items.forEach(m.addItem)
            let host = NSMenuItem(title: title, action: nil, keyEquivalent: "")
            host.submenu = m
            main.addItem(host)
            return m
        }
        func item(_ title: String, _ action: Selector?, _ key: String = "", _ mods: NSEvent.ModifierFlags = .command, target: AnyObject? = nil) -> NSMenuItem {
            let i = NSMenuItem(title: title, action: action, keyEquivalent: key)
            i.keyEquivalentModifierMask = mods
            i.target = target
            return i
        }

        _ = menu("Drift", [
            item("About Drift", #selector(NSApplication.orderFrontStandardAboutPanel(_:))),
            .separator(),
            item("Settings…", #selector(settings), ",", target: self),
            item("Set Drift as Default Browser…", #selector(makeDefault), target: self),
            .separator(),
            item("Hide Drift", #selector(NSApplication.hide(_:)), "h"),
            item("Hide Others", #selector(NSApplication.hideOtherApplications(_:)), "h", [.command, .option]),
            item("Show All", #selector(NSApplication.unhideAllApplications(_:))),
            .separator(),
            item("Quit Drift", #selector(NSApplication.terminate(_:)), "q"),
        ])
        _ = menu("File", [
            item("New Tab", #selector(newTab), "t", target: self),
            item("New Window", #selector(newWindow), "n", target: self),
            item("New Private Window", #selector(newPrivateWindow), "n", [.command, .shift], target: self),
            item("Open Location…", #selector(openLocation), "l", target: self),
            .separator(),
            item("Close Tab", #selector(closeTab), "w", target: self),
            item("Close Window", #selector(NSWindow.performClose(_:)), "w", [.command, .shift]),
            item("Reopen Closed Tab", #selector(reopenTab), "t", [.command, .shift], target: self),
        ])
        _ = menu("Edit", [
            item("Undo", Selector(("undo:")), "z"),
            item("Redo", Selector(("redo:")), "z", [.command, .shift]),
            .separator(),
            item("Cut", #selector(NSText.cut(_:)), "x"),
            item("Copy", #selector(NSText.copy(_:)), "c"),
            item("Paste", #selector(NSText.paste(_:)), "v"),
            item("Paste and Match Style", #selector(NSTextView.pasteAsPlainText(_:)), "v", [.command, .option, .shift]),
            item("Select All", #selector(NSText.selectAll(_:)), "a"),
            .separator(),
            item("Find…", #selector(find), "f", target: self),
            item("Find Next", #selector(findNext), "g", target: self),
            item("Find Previous", #selector(findPrevious), "g", [.command, .shift], target: self),
        ])
        _ = menu("View", [
            item("Reload Page", #selector(reload), "r", target: self),
            item("Reload Without Cache", #selector(reloadHard), "r", [.command, .shift], target: self),
            .separator(),
            item("Zoom In", #selector(zoomIn), "=", target: self),
            item("Zoom Out", #selector(zoomOut), "-", target: self),
            item("Actual Size", #selector(zoomReset), "0", target: self),
            .separator(),
            item("Downloads", #selector(downloads), "j", target: self),
            item("Custom Inspect", #selector(toggleInspect), "i", [.command, .option], target: self),
            item("Install Site as App…", #selector(installSiteApp), target: self),
            .separator(),
            item("Show or Hide Sidebar", #selector(toggleSidebar), "s", [.command, .control], target: self),
            item("Enter Full Screen", #selector(NSWindow.toggleFullScreen(_:)), "f", [.command, .control]),
        ])
        _ = menu("History", [
            item("Back", #selector(back), "[", target: self),
            item("Forward", #selector(forward), "]", target: self),
            .separator(),
            item("Show All History", #selector(history), "y", target: self),
        ])
        bookmarksMenu.delegate = self
        let bmHost = NSMenuItem(title: "Bookmarks", action: nil, keyEquivalent: "")
        bmHost.submenu = bookmarksMenu
        main.addItem(bmHost)

        var tabItems: [NSMenuItem] = [
            item("Minimize", #selector(NSWindow.performMiniaturize(_:)), "m"),
            item("Zoom", #selector(NSWindow.performZoom(_:))),
            .separator(),
            item("Next Tab", #selector(nextTab), "\t", .control, target: self),
            item("Previous Tab", #selector(previousTab), "\t", [.control, .shift], target: self),
            item("Next Tab", #selector(nextTab), "}", [.command, .shift], target: self),
            item("Previous Tab", #selector(previousTab), "{", [.command, .shift], target: self),
            .separator(),
        ]
        for n in 1...9 {
            let i = item(n == 9 ? "Last Tab" : "Tab \(n)", #selector(selectNumberedTab(_:)), "\(n)", target: self)
            i.tag = n
            tabItems.append(i)
        }
        let windowMenu = menu("Window", tabItems)
        NSApp.windowsMenu = windowMenu
        let help = menu("Help", [item("Drift Help and Docs", #selector(docs), "?", target: self)])
        NSApp.helpMenu = help
        return main
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        guard menu === bookmarksMenu else { return }
        menu.removeAllItems()
        let add = NSMenuItem(title: "Bookmark This Page", action: #selector(bookmark), keyEquivalent: "d")
        add.target = self
        menu.addItem(add)
        let all = NSMenuItem(title: "Show All Bookmarks", action: #selector(allBookmarks), keyEquivalent: "b")
        all.keyEquivalentModifierMask = [.command, .option]
        all.target = self
        menu.addItem(all)
        menu.addItem(.separator())

        // Folders as submenus, in the saved order.
        var folders: [String: NSMenu] = ["": menu]
        func folderMenu(_ path: String) -> NSMenu {
            if let m = folders[path] { return m }
            let parts = path.split(separator: "/").map(String.init)
            let parent = folderMenu(parts.dropLast().joined(separator: "/"))
            let m = NSMenu(title: parts.last ?? path)
            let host = NSMenuItem(title: parts.last ?? path, action: nil, keyEquivalent: "")
            host.image = NSImage(systemSymbolName: "folder", accessibilityDescription: nil)
            host.submenu = m
            parent.addItem(host)
            folders[path] = m
            return m
        }
        for b in Core.bookmarks.items.prefix(2000) {
            let i = NSMenuItem(title: (b.title.isEmpty ? b.url : b.title).prefixString(80), action: #selector(openBookmark(_:)), keyEquivalent: "")
            i.target = self
            i.representedObject = b.url
            i.toolTip = b.url
            if let icon = Favicons.image(UrlUtil.host(b.url)) {
                icon.size = NSSize(width: 16, height: 16)
                i.image = icon
            }
            folderMenu(b.folder).addItem(i)
        }
        if Core.bookmarks.items.isEmpty {
            let none = NSMenuItem(title: "No bookmarks yet", action: nil, keyEquivalent: "")
            none.isEnabled = false
            menu.addItem(none)
        }
    }

    // MARK: - Commands

    private var w: BrowserWindow? { Browser.current }

    @objc func newTab() { if let w { w.newTab() } else { Browser.openWindow() } }
    @objc func newWindow() { Browser.openWindow() }
    @objc func newPrivateWindow() { Browser.openWindow(isPrivate: true) }
    @objc func openLocation() { if let w { w.focusAddress() } else { Browser.openWindow() } }
    @objc func closeTab() {
        if let w, w.isPopup { w.window?.performClose(nil) }
        else if let w, let t = w.active { w.closeTab(t) }
        else { NSApp.keyWindow?.performClose(nil) }
    }
    @objc func reopenTab() { w?.reopenClosedTab() }
    @objc func find() { w?.showFind() }
    @objc func findNext() { w?.findNext() }
    @objc func findPrevious() { w?.findPrevious() }
    @objc func reload() { w?.reloadPage() }
    @objc func reloadHard() { w?.reloadIgnoringCache() }
    @objc func downloads() { w?.toggleDownloadsPopover() }
    @objc func toggleInspect() { w?.toggleInspectDrawer() }
    @objc func installSiteApp() { w?.installCurrentSiteAsApp() }
    @objc func zoomIn() { w?.zoom(1) }
    @objc func zoomOut() { w?.zoom(-1) }
    @objc func zoomReset() { w?.zoom(0) }
    @objc func toggleSidebar() { w?.toggleSidebar() }
    @objc func back() { w?.goBack() }
    @objc func forward() { w?.goForward() }
    @objc func history() { open("settings.html#history") }
    @objc func bookmark() { w?.bookmarkPage() }
    @objc func allBookmarks() { open("settings.html#bookmarks") }
    @objc func settings() { open("settings.html") }
    @objc func docs() { open("settings.html#docs") }
    @objc func nextTab() { w?.cycleTabs(1) }
    @objc func previousTab() { w?.cycleTabs(-1) }
    @objc func selectNumberedTab(_ sender: NSMenuItem) { w?.selectTab(at: sender.tag == 9 ? -1 : sender.tag - 1) }

    @objc func openBookmark(_ sender: NSMenuItem) {
        guard let url = sender.representedObject as? String else { return }
        if let w, let t = w.active, t.url.hasPrefix(BrowserWindow.newTabURL) { t.load(url) } else { Browser.open(url) }
    }

    @objc func makeDefault() {
        guard let app = Bundle.main.bundleURL as URL? else { return }
        NSWorkspace.shared.setDefaultApplication(at: app, toOpenURLsWithScheme: "http") { error in
            Task { @MainActor in
                if error == nil {
                    NSWorkspace.shared.setDefaultApplication(at: app, toOpenURLsWithScheme: "https") { _ in }
                    Browser.toast("Drift is now your default browser")
                }
            }
        }
    }

    private func open(_ page: String) {
        if let w { w.openInternal(page) } else { Browser.openWindow().openInternal(page) }
    }
}
