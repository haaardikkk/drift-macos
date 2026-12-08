import AppKit
import WebKit
import UniformTypeIdentifiers

/// Messages from Drift's own pages (new tab, settings, the https warning). Same commands as Drift for Windows.
extension BrowserWindow {
    func handleInternal(_ tab: Tab, _ cmd: String, _ m: [String: Any]) {
        func str(_ key: String, _ max: Int = 4096) -> String { ((m[key] as? String) ?? "").prefixString(max) }
        func reply(_ payload: [String: Any]) { Bridge.send(tab, payload) }

        switch cmd {
        case "nt-init":
            reply(newTabConfig())

        case "navigate":
            if let target = UrlUtil.resolve(str("url")) { tab.load(target) }

        case "open-tab":
            if let target = UrlUtil.resolve(str("url")) { newTab(target, activate: true, after: tab) }

        case "suggest":
            let q = str("q", 200).trimmingCharacters(in: .whitespaces)
            var local: [[String: Any]] = []
            if !q.isEmpty {
                local += Core.bookmarks.items.filter { $0.title.localizedCaseInsensitiveContains(q) || $0.url.localizedCaseInsensitiveContains(q) }
                    .prefix(2).map { b -> [String: Any] in ["title": b.title, "url": b.url, "kind": "bookmark"] }
                if !isPrivate { local += Core.history.search(q, 3).map { h -> [String: Any] in ["title": h.title, "url": h.url, "kind": "history"] } }
            }
            reply(["type": "suggest", "q": q, "local": local, "items": [String]()])
            Task { @MainActor in
                let items = await Suggest.get(q)
                if !items.isEmpty { reply(["type": "suggest", "q": q, "local": local, "items": items]) }
            }

        case "settings-get":
            reply(settingsPayload())

        case "set":
            applySetting(str("key", 64), m["value"])
            reply(settingsPayload())

        case "tint":
            var s = Core.settings
            if let colors = m["colors"] as? [Any] {
                s.themeColors = colors.compactMap { $0 as? String }.prefix(3).filter { $0.hasPrefix("#") && NSColor(hex: $0) != nil }
            }
            if let v = m["intensity"] as? Int { s.themeIntensity = min(100, max(0, v)) } else if let d = m["intensity"] as? Double { s.themeIntensity = min(100, max(0, Int(d))) }
            if let v = m["noise"] as? Int { s.themeNoise = min(100, max(0, v)) } else if let d = m["noise"] as? Double { s.themeNoise = min(100, max(0, Int(d))) }
            if let k = m["noiseKind"] as? String, ["sand", "film", "paper"].contains(k) { s.themeNoiseKind = k }
            if let v = m["angle"] as? Int { s.themeAngle = (v % 360 + 360) % 360 } else if let d = m["angle"] as? Double { s.themeAngle = (Int(d) % 360 + 360) % 360 }
            Core.settings = s
            for w in Browser.windows { w.applyLook() }
            if m["save"] as? Bool == true { Core.saveSettings() }

        case "lists-update":
            Task { @MainActor in
                let ok = await Core.blocker.update(force: true)
                self.toast(ok ? "Block lists updated: \(Core.blocker.count.formatted()) domains" : "Couldn't reach the block lists right now")
                reply(self.settingsPayload())
            }

        // Passwords (CryptoKit AES-GCM + Keychain + Touch ID / Login Password)
        case "pw-list":
            reply(Self.passwordList())

        case "pw-reveal":
            let id = str("id", 64)
            Task { @MainActor in
                let ok = await VaultStore.authenticate(reason: "Reveal a saved password in Drift")
                guard ok, let pw = Core.vault.reveal(id) else { return }
                reply(["type": "pw-revealed", "id": id, "password": pw])
            }

        case "pw-copy":
            let id = str("id", 64)
            Task { @MainActor in
                let ok = await VaultStore.authenticate(reason: "Copy a saved password in Drift")
                guard ok, let pw = Core.vault.reveal(id) else { return }
                let pb = NSPasteboard.general
                pb.clearContents()
                pb.setString(pw, forType: .string)
                // Also tag macOS concealed pasteboard type so clipboard managers skip sensitive secret.
                pb.setData(Data(), forType: NSPasteboard.PasteboardType("org.nspasteboard.ConcealedType"))
                let change = pb.changeCount
                DispatchQueue.main.asyncAfter(deadline: .now() + 30) {
                    if pb.changeCount == change { pb.clearContents() }
                }
                self.toast("Password copied (clears in 30s)")
            }

        case "pw-delete":
            Core.vault.remove(str("id", 64))
            reply(Self.passwordList())

        case "pw-copy-user":
            if let entry = Core.vault.get(str("id", 64)), !entry.username.isEmpty {
                let pb = NSPasteboard.general
                pb.clearContents()
                pb.setString(entry.username, forType: .string)
                self.toast("Username copied")
            }

        case "pw-copy-origin":
            if let entry = Core.vault.get(str("id", 64)), !entry.origin.isEmpty {
                let pb = NSPasteboard.general
                pb.clearContents()
                pb.setString(entry.origin, forType: .string)
                self.toast("Website copied")
            }

        case "pw-add":
            var rawOrigin = str("origin", 512).trimmingCharacters(in: .whitespacesAndNewlines)
            if !rawOrigin.contains("://") { rawOrigin = "https://" + rawOrigin }
            let user = str("username", 256)
            let pass = str("password", 512)
            guard let validOrigin = UrlUtil.origin(rawOrigin), !pass.isEmpty else {
                self.toast("Enter a valid website and password")
                return
            }
            Core.vault.upsert(origin: validOrigin, username: user, password: pass)
            reply(Self.passwordList())
            self.toast("Password saved")

        case "pw-update":
            let id = str("id", 64)
            var origin = str("origin", 512).trimmingCharacters(in: .whitespacesAndNewlines)
            if !origin.isEmpty && !origin.contains("://") { origin = "https://" + origin }
            let user = str("username", 256)
            let pass = str("password", 512)
            Task { @MainActor in
                let ok = await VaultStore.authenticate(reason: "Update a saved password in Drift")
                guard ok else { return }
                if Core.vault.update(id: id, origin: origin.isEmpty ? nil : origin, username: user, password: pass.isEmpty ? nil : pass) {
                    reply(Self.passwordList())
                    if !pass.isEmpty {
                        reply(["type": "pw-revealed", "id": id, "password": pass])
                    }
                    self.toast("Password updated")
                }
            }

        case "pw-import":
            importPasswordsDialog { added, updated in
                reply(["type": "pw-imported", "added": added, "updated": updated, "hasFile": (added + updated) > 0])
                reply(Self.passwordList())
            }

        case "never-remove":
            Core.settings.neverSave.removeAll { $0 == str("origin") }
            Core.saveSettings()
            reply(Self.passwordList())

        // Bookmarks
        case "bm-list":
            reply(Self.bookmarkList())

        case "bm-delete":
            Core.bookmarks.remove(id: str("id", 64))
            reply(Self.bookmarkList())
            Browser.refreshChrome()

        case "bm-add":
            var url = str("url", 2048).trimmingCharacters(in: .whitespacesAndNewlines)
            if !url.contains("://") { url = "https://" + url }
            if Core.bookmarks.add(title: str("title", 256), url: url, folder: str("folder", 256)) == nil {
                self.toast("Enter a valid http/https website URL")
            } else {
                self.toast("Bookmark added")
            }
            reply(Self.bookmarkList())
            Browser.refreshChrome()

        case "bm-edit":
            var url = str("url", 2048).trimmingCharacters(in: .whitespacesAndNewlines)
            if !url.contains("://") { url = "https://" + url }
            if !Core.bookmarks.update(id: str("id", 64), title: str("title", 256), url: url, folder: str("folder", 256)) {
                self.toast("Enter a valid http/https URL")
            } else {
                self.toast("Bookmark updated")
            }
            reply(Self.bookmarkList())
            Browser.refreshChrome()

        case "bm-move":
            if Core.bookmarks.move(id: str("id", 64), folder: str("folder", 256)) {
                self.toast("Moved bookmark")
            }
            reply(Self.bookmarkList())
            Browser.refreshChrome()

        case "bm-copy":
            if let b = Core.bookmarks.items.first(where: { $0.id == str("id", 64) }), !b.url.isEmpty {
                let pb = NSPasteboard.general
                pb.clearContents()
                pb.setString(b.url, forType: .string)
                self.toast("Bookmark URL copied")
            }

        case "bm-folder-add":
            Core.bookmarks.createFolder(str("path", 256))
            reply(Self.bookmarkList())
            Browser.refreshChrome()

        case "bm-folder-rename":
            _ = Core.bookmarks.renameFolder(oldPath: str("oldPath", 256), newPath: str("newPath", 256))
            reply(Self.bookmarkList())
            Browser.refreshChrome()

        case "bm-folder-delete":
            let delItems = (m["deleteItems"] as? Bool) ?? false
            Core.bookmarks.deleteFolder(str("path", 256), deleteItems: delItems)
            reply(Self.bookmarkList())
            Browser.refreshChrome()

        case "bm-sources":
            reply(["type": "bm-sources", "items": Importers.detect().map { s -> [String: Any] in ["id": s.id, "name": s.name] }])

        case "bm-import":
            let id = str("id", 200)
            let text: String
            if id == "html" {
                let n = importHtmlDialog()
                text = n > 0 ? "Added \(n) bookmark\(n == 1 ? "" : "s")." : "No new bookmarks in that file."
            } else {
                let r = Importers.importFrom(id)
                text = Importers.describe(added: r.added, found: r.found, from: Importers.nameOf(id), safari: id == "safari")
            }
            reply(["type": "bm-imported", "text": text])
            reply(Self.bookmarkList())
            Browser.refreshChrome()

        // History
        case "hist-list":
            let q = str("q", 200)
            let list = isPrivate ? [] : (q.isEmpty ? Core.history.recent(400) : Core.history.search(q, 400))
            let iso = ISO8601DateFormatter()
            reply(["type": "hist-list", "total": Core.history.count,
                   "items": list.map { h -> [String: Any] in ["url": h.url, "title": h.title, "visits": h.visits, "last": iso.string(from: h.last)] }])

        case "hist-delete":
            Core.history.remove(str("url"))
            Core.history.save()

        case "clear-data":
            let kinds = Set((m["kinds"] as? [Any])?.compactMap { $0 as? String } ?? [])
            Task { @MainActor in
                await Browser.clearData(kinds)
                reply(["type": "cleared"])
                self.toast("Browsing data cleared")
            }

        // Sites
        case "sites-list":
            reply(Self.sitesList())

        case "site-set":
            let host = str("host", 255).lowercased()
            guard !host.isEmpty else { break }
            Core.sites.update(host) { p in
                if let css = m["css"] as? String { p.css = css.prefixString(50000) }
                if let a = m["allowAds"] as? Bool { p.allowAds = a }
                if let a = m["allowHttp"] as? Bool { p.allowHttp = a }
                if let z = m["zoom"] as? Double { p.zoom = min(5, max(0.25, z)) }
                if m["clearHidden"] as? Bool == true { p.hidden.removeAll() }
            }
            Browser.applySite(host)
            reply(Self.sitesList())

        case "site-delete":
            Core.sites.remove(str("host", 255))
            reply(Self.sitesList())

        case "shortcuts-set":
            if let map = m["map"] as? [String: Any] {
                var d: [String: String] = [:]
                for (k, v) in map {
                    let key = k.trimmingCharacters(in: .whitespaces).lowercased()
                    guard let url = v as? String, (1...20).contains(key.count), !key.contains(" "), url.hasPrefix("http"), url.contains("%s") else { continue }
                    d[key] = url
                }
                Core.settings.shortcuts = d
                Core.saveSettings()
            }
            reply(settingsPayload())

        // Extensions: Chrome extensions don't run in WebKit.
        case "ext-list":
            reply(["type": "ext-list", "items": [Any](), "ready": false])
        case "ext-add", "ext-store", "ext-remove", "ext-toggle":
            toast("Extensions aren't available in Drift for Mac yet.")

        case "memory":
            reply(["type": "memory", "mb": Self.memoryMB(), "awake": Browser.windows.reduce(0) { $0 + $1.awakeCount },
                   "asleep": Browser.windows.reduce(0) { $0 + $1.asleepCount }, "engine": Self.engineVersion()])

        case "wallpaper-pick":
            pickWallpaper { ok in if ok { reply(self.newTabConfig()) } }

        case "allow-http":
            let url = str("url")
            if let host = UrlUtil.host(url), url.lowercased().hasPrefix("http://") {
                Core.sites.update(host) { $0.allowHttp = true }
                tab.load(url)
            }

        case "open-settings":
            openInternal("settings.html#" + str("section", 40))

        case "open-downloads":
            openInternal("downloads.html")

        case "notepad-set":
            Core.settings.notepadText = str("text", 20000)
            Core.saveSettings()

        case "clip-save":
            if let arr = m["pins"] as? [Any] {
                Core.settings.clipboardPins = Array(arr.compactMap { $0 as? String }.filter { !$0.isEmpty }.map { $0.prefixString(2000) }.prefix(20))
                Core.saveSettings()
            }

        // Custom downloads manager
        case "dl-list":
            reply(Self.downloadsPayload())
        case "dl-boost":
            Downloads.shared.tryBoost(str("id", 64))
        case "dl-pause":
            Downloads.shared.pause(str("id", 64))
        case "dl-resume":
            Downloads.shared.resume(str("id", 64))
        case "dl-cancel":
            Downloads.shared.cancel(str("id", 64))
        case "dl-retry":
            Downloads.shared.retry(str("id", 64))
        case "dl-open":
            if let d = Downloads.shared.items.first(where: { $0.id == str("id", 64) }), !d.filePath.isEmpty {
                NSWorkspace.shared.open(URL(fileURLWithPath: d.filePath))
            }
        case "dl-show":
            if let d = Downloads.shared.items.first(where: { $0.id == str("id", 64) }), !d.filePath.isEmpty {
                NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: d.filePath)])
            }
        case "dl-remove":
            Downloads.shared.remove(str("id", 64))
        case "dl-copy":
            if let url = Downloads.shared.items.first(where: { $0.id == str("id", 64) })?.url, !url.isEmpty {
                let pb = NSPasteboard.general
                pb.clearContents()
                pb.setString(url, forType: .string)
                self.toast("Download link copied")
            }
        case "dl-clear":
            Downloads.shared.clearHistory()
        case "dl-folder":
            NSWorkspace.shared.open(Downloads.defaultFolder())

        // Installed desktop web apps (~/Applications/Drift Apps/*.app)
        case "apps-list":
            reply(Self.appsList())
        case "apps-install":
            if let app = Core.apps.install(name: str("name", 80), url: str("url", 1024)) {
                toast("Installed “\(app.name)” in ~/Applications/Drift Apps")
            } else {
                toast("Enter a valid http/https website URL")
            }
            reply(Self.appsList())
        case "apps-launch":
            Core.apps.launch(str("id", 64))
        case "apps-remove":
            Core.apps.uninstall(str("id", 64))
            reply(Self.appsList())

        case "close-tab":
            closeTab(tab)

        case "data-folder":
            NSWorkspace.shared.open(Paths.data)

        default:
            break
        }
    }

    // MARK: - Payloads

    func newTabConfig() -> [String: Any] {
        var custom: Any = NSNull()
        if Core.settings.wallpaper == "custom", let data = try? Data(contentsOf: Paths.wallpaper) {
            custom = "data:image/jpeg;base64," + data.base64EncodedString()
        }
        let tiles: [[String: Any]] = isPrivate ? [] : Core.history.topSites(8).map { h in
            let host = UrlUtil.host(h.url)
            return ["title": h.title.isEmpty ? (host ?? h.url) : h.title, "url": h.url, "icon": Favicons.dataURI(host)]
        }
        return [
            "type": "nt",
            "name": Core.settings.userName,
            "wallpaper": Core.settings.wallpaper,
            "custom": custom,
            "engine": SearchEngines.current.name,
            "theme": Core.isDark ? "dark" : "light",
            "accent": Core.settings.accent,
            "tint": Self.tintPayload(),
            "tabsOnTop": Core.settings.tabsOnTop,
            "sidebarRight": Core.settings.sidebarRight,
            "isPrivate": isPrivate,
            "tiles": tiles,
            "bookmarks": Core.bookmarks.items.prefix(10).map { b -> [String: Any] in ["title": b.title, "url": b.url] },
            "blocked": Core.settings.blockedTotal,
            "asleep": Browser.windows.reduce(0) { $0 + $1.asleepCount },
            "showClock": Core.settings.showClock,
            "clockFormat": Core.settings.clockFormat,
            "clockSeconds": Core.settings.clockSeconds,
            "clockStyle": Core.settings.clockStyle,
            "clockSize": Core.settings.clockSize,
            "showNotepad": Core.settings.showNotepad,
            "notepadText": Core.settings.notepadText,
            "clipboardPins": Core.settings.clipboardPins,
        ]
    }

    static func downloadsPayload() -> [String: Any] {
        [
            "type": "downloads",
            "boost": Core.settings.downloadBoost,
            "folder": Downloads.defaultFolder().path,
            "items": JSONFile.object(Downloads.shared.items),
        ]
    }

    static func appsList() -> [String: Any] {
        ["type": "apps-list", "items": JSONFile.object(Core.apps.items)]
    }

    static func passwordList() -> [String: Any] {
        let iso = ISO8601DateFormatter()
        return [
            "type": "pw-list",
            "items": Core.vault.items.sorted { $0.origin < $1.origin }.map { item -> [String: Any] in
                [
                    "id": item.id,
                    "origin": item.origin,
                    "username": item.username,
                    "created": iso.string(from: item.created),
                    "lastUsed": iso.string(from: item.lastUsed),
                ]
            },
            "never": Core.settings.neverSave,
        ]
    }

    func settingsPayload() -> [String: Any] {
        var updated: Any = NSNull()
        if let at = Core.blocker.updatedAt { updated = ISO8601DateFormatter().string(from: at) }
        return [
            "type": "settings",
            "settings": JSONFile.object(Core.settings),
            "engines": JSONFile.object(SearchEngines.all),
            "blockList": ["count": Core.blocker.count, "updated": updated] as [String: Any],
            "theme": Core.isDark ? "dark" : "light",
            "accent": Core.settings.accent,
            "tint": Self.tintPayload(),
            "hello": true,
            "platform": "mac",
            "version": Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0",
            "dataPath": Paths.data.path,
        ]
    }

    static func bookmarkList() -> [String: Any] {
        ["type": "bm-list", "folders": Core.bookmarks.allFolders(), "items": Core.bookmarks.items.map { b -> [String: Any] in
            ["id": b.id, "title": b.title, "url": b.url, "folder": b.folder, "icon": Favicons.dataURI(UrlUtil.host(b.url))]
        }]
    }

    static func sitesList() -> [String: Any] {
        ["type": "sites-list", "items": Core.sites.sites.keys.sorted().map { host -> [String: Any] in
            let p = Core.sites.sites[host]!
            return ["host": host, "zoom": p.zoom, "css": p.css, "hidden": p.hidden.count, "allowAds": p.allowAds, "allowHttp": p.allowHttp]
        }]
    }

    private func applySetting(_ key: String, _ v: Any?) {
        var s = Core.settings
        let b = (v as? Bool) ?? false
        let text = ((v as? String) ?? "").prefixString(200)
        switch key {
        case "userName": s.userName = text.prefixString(40).trimmingCharacters(in: .whitespaces)
        case "searchEngine": if SearchEngines.all.contains(where: { $0.id == text }) { s.searchEngine = text }
        case "wallpaper": if Self.validWallpaper(text) { s.wallpaper = text }
        case "sleepMinutes": if let n = v as? Int { s.sleepMinutes = min(240, max(1, n)) } else if let d = v as? Double { s.sleepMinutes = min(240, max(1, Int(d))) }
        case "keepActiveTransfersAwake": s.keepActiveTransfersAwake = b
        case "blockAds": s.blockAds = b
        case "updateBlockLists": s.updateBlockLists = b
        case "httpsOnly": s.httpsOnly = b
        case "clearOnExit": s.clearOnExit = b
        case "autoFloatVideo": s.autoFloatVideo = b
        case "videoFinder": s.videoFinder = b
        case "offerToSavePasswords": s.offerToSavePasswords = b
        case "searchSuggestions": s.searchSuggestions = b
        case "ambientMode": s.ambientMode = b
        case "bookmarkBar": if ["always", "newtab", "never"].contains(text) { s.bookmarkBar = text }
        case "tabsOnTop": s.tabsOnTop = b
        case "sidebarRight": s.sidebarRight = b
        case "pageFrame": if let n = v as? Int { s.pageFrame = min(16, max(0, n)) } else if let d = v as? Double { s.pageFrame = min(16, max(0, Int(d))) }
        case "pageCorners": if let n = v as? Int { s.pageCorners = min(20, max(0, n)) } else if let d = v as? Double { s.pageCorners = min(20, max(0, Int(d))) }
        case "afterClose": if ["next", "left", "previous"].contains(text) { s.afterClose = text }
        case "newTabPlace": if ["next", "end"].contains(text) { s.newTabPlace = text }
        case "restoreTabs": s.restoreTabs = b
        case "confirmCloseMany": s.confirmCloseMany = b
        case "downloadBoost": s.downloadBoost = b
        case "showClock": s.showClock = b
        case "clockFormat": if ["12h", "24h"].contains(text) { s.clockFormat = text }
        case "clockSeconds": s.clockSeconds = b
        case "clockStyle": if ["minimal", "bold", "serif", "mono", "neon"].contains(text) { s.clockStyle = text }
        case "clockSize": if ["compact", "medium", "large"].contains(text) { s.clockSize = text }
        case "showNotepad": s.showNotepad = b
        case "tabCycleOrder": if ["order", "recent"].contains(text) { s.tabCycleOrder = text }
        case "closeUnusedHours": if let n = v as? Int, [0, 12, 24, 168].contains(n) { s.closeUnusedHours = n }
        case "showFullUrl": s.showFullUrl = b
        case "tabGlow": if ["off", "subtle", "strong"].contains(text) { s.tabGlow = text }
        case "neverSleep":
            if let arr = v as? [Any] {
                s.neverSleep = Array(Set(arr.compactMap { $0 as? String }.compactMap(Self.cleanHost))).sorted().prefix(100).map { $0 }
            }
        case "strictTracking": s.strictTracking = b
        case "smartScreen": s.smartScreen = b
        case "theme": if ["dark", "light", "system"].contains(text) { s.theme = text }
        case "accent": if text.hasPrefix("#"), NSColor(hex: text) != nil { s.accent = text.prefixString(9) }
        default: return
        }
        Core.settings = s
        Core.saveSettings()
        switch key {
        case "blockAds":
            Core.blocker.apply()
            if b, s.updateBlockLists { Task { _ = await Core.blocker.update() } }
        case "theme":
            Core.applyTheme()
            for w in Browser.windows { w.applyLook() }
            Browser.refreshChrome()
        case "accent":
            Browser.refreshChrome()
        case "sidebarRight", "pageFrame", "pageCorners":
            for w in Browser.windows { w.applyLook() }
        case "showFullUrl":
            Browser.refreshChrome()
        case "tabsOnTop":
            if b { toast("Tabs on top are coming to Drift for Mac soon. Tabs stay in the sidebar for now.") }
        default: break
        }
    }

    static func tintPayload() -> [String: Any] {
        let s = Core.settings
        return [
            "colors": s.themeColors,
            "intensity": s.themeIntensity,
            "noise": s.themeNoise,
            "noiseKind": s.themeNoiseKind,
            "angle": s.themeAngle,
        ]
    }

    static func cleanHost(_ raw: String) -> String? {
        var text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return nil }
        if !text.contains("://") { text = "https://" + text }
        guard let host = URL(string: text)?.host?.lowercased(), host.contains(".") else { return nil }
        return host.hasPrefix("www.") ? String(host.dropFirst(4)) : host
    }

    /// "solid:x", "gradient:x", "image:x" or "custom" (older single names still work).
    static func validWallpaper(_ v: String) -> Bool {
        if v == "custom" || ["aurora", "ocean", "sunset", "nebula", "forest", "mono"].contains(v) { return true }
        return v.range(of: "^(solid|gradient|image):[a-z0-9-]{1,30}$", options: .regularExpression) != nil
    }

    // MARK: - Dialogs

    func importHtmlDialog() -> Int {
        let panel = NSOpenPanel()
        panel.title = "Choose an exported bookmarks file"
        panel.allowedContentTypes = [.html]
        guard panel.runModal() == .OK, let url = panel.url, let list = Importers.readHtml(url) else { return 0 }
        return Core.bookmarks.addRange(list)
    }

    /// Copies a picture for the new tab, shrunk to at most 2560 px wide.
    static func saveWallpaper(from url: URL) -> Bool {
        guard let img = NSImage(contentsOf: url), let rep = img.representations.first else { return false }
        let w = CGFloat(max(rep.pixelsWide, 1)), h = CGFloat(max(rep.pixelsHigh, 1))
        let scale = min(1, 2560 / w)
        let size = NSSize(width: (w * scale).rounded(), height: (h * scale).rounded())
        guard let bmp = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size.width), pixelsHigh: Int(size.height), bitsPerSample: 8,
                                         samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)
        else { return false }
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bmp)
        img.draw(in: NSRect(origin: .zero, size: size))
        NSGraphicsContext.restoreGraphicsState()
        guard let jpg = bmp.representation(using: .jpeg, properties: [.compressionFactor: 0.88]) else { return false }
        do {
            try jpg.write(to: Paths.wallpaper, options: .atomic)
            Core.settings.wallpaper = "custom"
            Core.saveSettings()
            return true
        } catch {
            return false
        }
    }

    /// Copies a picture for the new tab, shrunk to at most 2560 px wide.
    func pickWallpaper(_ done: @escaping (Bool) -> Void) {
        let panel = NSOpenPanel()
        panel.title = "Choose a wallpaper"
        panel.allowedContentTypes = [.image]
        guard let window else { return done(false) }
        panel.beginSheetModal(for: window) { r in
            guard r == .OK, let url = panel.url else { return done(false) }
            if Self.saveWallpaper(from: url) {
                done(true)
            } else {
                self.toast("Drift couldn't open that picture.")
                done(false)
            }
        }
    }

    // MARK: - About

    static func memoryMB() -> Int {
        var info = mach_task_basic_info()
        var count = mach_msg_type_number_t(MemoryLayout<mach_task_basic_info>.size / MemoryLayout<natural_t>.size)
        let r = withUnsafeMutablePointer(to: &info) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { task_info(mach_task_self_, task_flavor_t(MACH_TASK_BASIC_INFO), $0, &count) }
        }
        return r == KERN_SUCCESS ? Int(info.resident_size / 1_048_576) : 0
    }

    static func engineVersion() -> String {
        let v = Bundle(identifier: "com.apple.WebKit")?.infoDictionary?["CFBundleShortVersionString"] as? String ?? "?"
        return "WebKit \(v)"
    }
}
