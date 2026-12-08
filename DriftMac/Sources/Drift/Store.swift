import AppKit

/// Where Drift keeps its files: ~/Library/Application Support/Drift. Everything stays on this Mac.
enum Paths {
    static let data: URL = {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let u = base.appendingPathComponent("Drift", isDirectory: true)
        try? FileManager.default.createDirectory(at: u, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        return u
    }()

    static var settings: URL { data.appendingPathComponent("settings.json") }
    static var bookmarks: URL { data.appendingPathComponent("bookmarks.json") }
    static var history: URL { data.appendingPathComponent("history.json") }
    static var sites: URL { data.appendingPathComponent("sites.json") }
    static var session: URL { data.appendingPathComponent("session.json") }
    static var filters: URL { data.appendingPathComponent("filters.txt") }
    static var wallpaper: URL { data.appendingPathComponent("wallpaper.jpg") }
    static var downloads: URL { data.appendingPathComponent("downloads.json") }
    static var vault: URL { data.appendingPathComponent("vault.json") }
    static var apps: URL { data.appendingPathComponent("apps.json") }
    static var favicons: URL {
        let u = data.appendingPathComponent("favicons", isDirectory: true)
        try? FileManager.default.createDirectory(at: u, withIntermediateDirectories: true)
        return u
    }

    /// Drift's own pages, inside the app bundle.
    static var web: URL { Bundle.main.resourceURL!.appendingPathComponent("web", isDirectory: true) }
}

enum JSONFile {
    static let encoder: JSONEncoder = {
        let e = JSONEncoder()
        e.dateEncodingStrategy = .iso8601
        e.outputFormatting = [.prettyPrinted, .sortedKeys]
        return e
    }()

    static let decoder: JSONDecoder = {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        return d
    }()

    static func load<T: Decodable>(_ type: T.Type, _ url: URL) -> T? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? decoder.decode(T.self, from: data)
    }

    /// Written atomically and readable only by you.
    static func save<T: Encodable>(_ value: T, _ url: URL) {
        guard let data = try? encoder.encode(value) else { return }
        try? data.write(to: url, options: .atomic)
        try? FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: url.path)
    }

    /// An Encodable as plain JSON objects, for messages to Drift's pages.
    static func object<T: Encodable>(_ value: T) -> Any {
        guard let data = try? encoder.encode(value), let obj = try? JSONSerialization.jsonObject(with: data) else { return NSNull() }
        return obj
    }
}

// MARK: - Settings

struct AppSettings: Codable {
    var setupDone = false
    var userName = ""
    var theme = "system"                 // dark | light | system
    var accent = "#8B5CF6"
    var wallpaper = "gradient:aurora"    // solid:x | gradient:x | image:x | custom
    var searchEngine = "duckduckgo"
    var sleepMinutes = 3
    var keepActiveTransfersAwake = true
    var blockAds = true
    var updateBlockLists = true
    var strictTracking = false
    var httpsOnly = true
    var smartScreen = true
    var clearOnExit = false
    var autoFloatVideo = true
    var videoFinder = true
    var offerToSavePasswords = true
    var sidebarFolded = false
    var sidebarWidth: Double = 248
    var tabsOnTop = false
    var searchSuggestions = true
    var ambientMode = true
    var themeColors: [String] = []
    var themeIntensity = 55
    var themeNoise = 0
    var themeNoiseKind = "sand"
    var themeAngle = 135
    var sidebarRight = false
    var pageFrame = 5
    var pageCorners = 20
    var afterClose = "next"
    var newTabPlace = "next"
    var restoreTabs = true
    var confirmCloseMany = false
    var tabCycleOrder = "order"
    var neverSleep: [String] = []
    var closeUnusedHours = 0
    var showFullUrl = false
    var tabGlow = "subtle"
    var bookmarkBar = "newtab"
    var bookmarkFolders: [String] = []
    var blockedTotal = 0
    var neverSave: [String] = []
    var extensionFolders: [String: String] = [:]
    var downloadBoost = true
    var showClock = true
    var clockFormat = "24h"
    var clockSeconds = false
    var clockStyle = "minimal"
    var clockSize = "medium"
    var showNotepad = true
    var notepadText = ""
    var clipboardPins: [String] = []
    var shortcuts: [String: String] = [
        "yt": "https://www.youtube.com/results?search_query=%s",
        "w": "https://en.wikipedia.org/w/index.php?search=%s",
        "gh": "https://github.com/search?q=%s",
        "r": "https://www.reddit.com/search/?q=%s",
        "maps": "https://www.openstreetmap.org/search?query=%s",
        "amz": "https://www.amazon.com/s?k=%s",
    ]
    var windowFrame: String?

    init() {}

    /// Missing keys keep their defaults, so older settings files keep working.
    init(from decoder: Decoder) throws {
        self.init()
        let c = try decoder.container(keyedBy: CodingKeys.self)
        func get<T: Decodable>(_ key: CodingKeys, _ value: inout T) {
            if let v = try? c.decodeIfPresent(T.self, forKey: key) { value = v }
        }
        get(.setupDone, &setupDone); get(.userName, &userName); get(.theme, &theme); get(.accent, &accent)
        get(.wallpaper, &wallpaper); get(.searchEngine, &searchEngine); get(.sleepMinutes, &sleepMinutes)
        get(.keepActiveTransfersAwake, &keepActiveTransfersAwake)
        get(.blockAds, &blockAds); get(.updateBlockLists, &updateBlockLists); get(.strictTracking, &strictTracking)
        get(.httpsOnly, &httpsOnly); get(.smartScreen, &smartScreen); get(.clearOnExit, &clearOnExit)
        get(.autoFloatVideo, &autoFloatVideo); get(.videoFinder, &videoFinder); get(.offerToSavePasswords, &offerToSavePasswords)
        get(.sidebarFolded, &sidebarFolded); get(.sidebarWidth, &sidebarWidth); get(.tabsOnTop, &tabsOnTop); get(.searchSuggestions, &searchSuggestions)
        get(.ambientMode, &ambientMode); get(.themeColors, &themeColors); get(.themeIntensity, &themeIntensity)
        get(.themeNoise, &themeNoise); get(.themeNoiseKind, &themeNoiseKind); get(.themeAngle, &themeAngle)
        get(.sidebarRight, &sidebarRight); get(.pageFrame, &pageFrame); get(.pageCorners, &pageCorners)
        get(.afterClose, &afterClose); get(.newTabPlace, &newTabPlace); get(.restoreTabs, &restoreTabs)
        get(.confirmCloseMany, &confirmCloseMany); get(.tabCycleOrder, &tabCycleOrder); get(.neverSleep, &neverSleep)
        get(.closeUnusedHours, &closeUnusedHours); get(.showFullUrl, &showFullUrl); get(.tabGlow, &tabGlow)
        get(.bookmarkBar, &bookmarkBar); get(.bookmarkFolders, &bookmarkFolders); get(.blockedTotal, &blockedTotal)
        get(.neverSave, &neverSave); get(.extensionFolders, &extensionFolders); get(.shortcuts, &shortcuts)
        get(.downloadBoost, &downloadBoost); get(.showClock, &showClock); get(.clockFormat, &clockFormat)
        get(.clockSeconds, &clockSeconds); get(.clockStyle, &clockStyle); get(.clockSize, &clockSize)
        get(.showNotepad, &showNotepad); get(.notepadText, &notepadText); get(.clipboardPins, &clipboardPins)
        get(.windowFrame, &windowFrame)
    }
}

struct SearchEngine: Codable {
    let id: String
    let name: String
    let url: String
    let `private`: Bool
}

enum SearchEngines {
    static let all: [SearchEngine] = [
        .init(id: "duckduckgo", name: "DuckDuckGo", url: "https://duckduckgo.com/?q=%s", private: true),
        .init(id: "brave", name: "Brave Search", url: "https://search.brave.com/search?q=%s", private: true),
        .init(id: "startpage", name: "Startpage", url: "https://www.startpage.com/do/search?q=%s", private: true),
        .init(id: "ecosia", name: "Ecosia", url: "https://www.ecosia.org/search?q=%s", private: false),
        .init(id: "google", name: "Google", url: "https://www.google.com/search?q=%s", private: false),
        .init(id: "bing", name: "Bing", url: "https://www.bing.com/search?q=%s", private: false),
    ]

    @MainActor static var current: SearchEngine { all.first { $0.id == Core.settings.searchEngine } ?? all[0] }

    @MainActor static func searchURL(_ q: String) -> String { current.url.replacingOccurrences(of: "%s", with: q.uriEscaped) }
}

// MARK: - Bookmarks

struct Bookmark: Codable {
    var id = UUID().uuidString.replacingOccurrences(of: "-", with: "").lowercased()
    var title = ""
    var url = ""
    var folder = ""
    var added = Date()

    init(title: String, url: String, folder: String = "") {
        self.title = title
        self.url = url
        self.folder = folder
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = (try? c.decodeIfPresent(String.self, forKey: .id)) ?? id
        title = (try? c.decodeIfPresent(String.self, forKey: .title)) ?? ""
        url = (try? c.decodeIfPresent(String.self, forKey: .url)) ?? ""
        folder = (try? c.decodeIfPresent(String.self, forKey: .folder)) ?? ""
        added = (try? c.decodeIfPresent(Date.self, forKey: .added)) ?? Date()
    }
}

@MainActor
final class BookmarkStore {
    private(set) var items: [Bookmark] = []
    private(set) var lastMoved = 0

    func load() { items = JSONFile.load([Bookmark].self, Paths.bookmarks) ?? [] }
    func save() { JSONFile.save(items, Paths.bookmarks) }

    func has(_ url: String?) -> Bool {
        guard let url, !url.isEmpty else { return false }
        return items.contains { $0.url == url }
    }

    /// Adds or removes; true when the page is now bookmarked.
    @discardableResult
    func toggle(title: String, url: String) -> Bool {
        if let i = items.firstIndex(where: { $0.url == url }) {
            items.remove(at: i)
            save()
            return false
        }
        items.append(Bookmark(title: title.trimmingCharacters(in: .whitespaces).isEmpty ? url : title, url: url))
        save()
        return true
    }

    /// Brings in another browser's bookmarks as they are there: same folders, same order. Ones Drift already has
    /// move to the folder and place they have in the source; ones only Drift has stay, after them.
    func addRange(_ list: [Bookmark]) -> Int {
        var mine: [String: Int] = [:]          // url -> index in items
        for (i, b) in items.enumerated() where mine[b.url] == nil { mine[b.url] = i }
        var placed = Set<Int>()
        var ordered: [Bookmark] = []
        var added = 0, moved = 0
        for b in list {
            guard b.url.lowercased().hasPrefix("http") else { continue }
            if let i = mine[b.url] {
                if i >= 0 {
                    guard placed.insert(i).inserted else { continue }
                    var have = items[i]
                    if have.folder != b.folder { have.folder = b.folder; moved += 1 }
                    if have.title.trimmingCharacters(in: .whitespaces).isEmpty { have.title = b.title }
                    ordered.append(have)
                }
                continue
            }
            mine[b.url] = -1                    // new, and already placed
            ordered.append(b)
            added += 1
        }
        for (i, b) in items.enumerated() where !placed.contains(i) { ordered.append(b) }
        let changed = ordered.map(\.id) != items.map(\.id) || moved > 0 || added > 0
        items = ordered
        lastMoved = moved
        if changed { save() }
        return added
    }

    func remove(id: String) {
        items.removeAll { $0.id == id }
        save()
    }

    static func normalizeFolder(_ folder: String?) -> String {
        guard let folder else { return "" }
        let segs = folder.split(separator: "/")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty && $0 != "." && $0 != ".." }
        return segs.joined(separator: "/")
    }

    func allFolders() -> [String] {
        var set = Set<String>()
        func addHier(_ p: String) {
            let parts = p.split(separator: "/")
            for i in 1...max(1, parts.count) where i <= parts.count {
                set.insert(parts.prefix(i).joined(separator: "/"))
            }
        }
        for f in Core.settings.bookmarkFolders {
            let n = Self.normalizeFolder(f)
            if !n.isEmpty { addHier(n) }
        }
        for b in items {
            let n = Self.normalizeFolder(b.folder)
            if !n.isEmpty { addHier(n) }
        }
        return set.sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }
    }

    @discardableResult
    func add(title: String, url: String, folder: String? = nil) -> Bookmark? {
        let raw = url.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let u = URL(string: raw), let scheme = u.scheme?.lowercased(), scheme == "http" || scheme == "https" else { return nil }
        let normFolder = Self.normalizeFolder(folder)
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let b = Bookmark(title: cleanTitle.isEmpty ? (u.host ?? u.absoluteString) : cleanTitle, url: u.absoluteString, folder: normFolder)
        items.append(b)
        if !normFolder.isEmpty { createFolder(normFolder) }
        save()
        return b
    }

    func update(id: String, title: String, url: String, folder: String?) -> Bool {
        guard let idx = items.firstIndex(where: { $0.id == id }) else { return false }
        let raw = url.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let u = URL(string: raw), let scheme = u.scheme?.lowercased(), scheme == "http" || scheme == "https" else { return false }
        let normFolder = Self.normalizeFolder(folder)
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        items[idx].title = cleanTitle.isEmpty ? (u.host ?? u.absoluteString) : cleanTitle
        items[idx].url = u.absoluteString
        items[idx].folder = normFolder
        if !normFolder.isEmpty { createFolder(normFolder) }
        save()
        return true
    }

    func move(id: String, folder: String?) -> Bool {
        guard let idx = items.firstIndex(where: { $0.id == id }) else { return false }
        let normFolder = Self.normalizeFolder(folder)
        items[idx].folder = normFolder
        if !normFolder.isEmpty { createFolder(normFolder) }
        save()
        return true
    }

    func createFolder(_ path: String?) {
        let norm = Self.normalizeFolder(path)
        guard !norm.isEmpty else { return }
        if !Core.settings.bookmarkFolders.contains(where: { $0.caseInsensitiveCompare(norm) == .orderedSame }) {
            Core.settings.bookmarkFolders.append(norm)
            Core.saveSettings()
        }
    }

    @discardableResult
    func renameFolder(oldPath: String?, newPath: String?) -> Bool {
        let oldNorm = Self.normalizeFolder(oldPath)
        let newNorm = Self.normalizeFolder(newPath)
        guard !oldNorm.isEmpty, !newNorm.isEmpty,
              oldNorm.caseInsensitiveCompare(newNorm) != .orderedSame,
              !newNorm.lowercased().hasPrefix(oldNorm.lowercased() + "/") else { return false }

        func remap(_ p: String) -> String {
            if p.caseInsensitiveCompare(oldNorm) == .orderedSame { return newNorm }
            if p.lowercased().hasPrefix(oldNorm.lowercased() + "/") {
                return newNorm + String(p.dropFirst(oldNorm.count))
            }
            return p
        }

        for i in items.indices {
            items[i].folder = remap(Self.normalizeFolder(items[i].folder))
        }
        var seen = Set<String>()
        Core.settings.bookmarkFolders = Core.settings.bookmarkFolders
            .map { remap(Self.normalizeFolder($0)) }
            .filter { !$0.isEmpty && seen.insert($0.lowercased()).inserted }
        createFolder(newNorm)
        save()
        return true
    }

    func deleteFolder(_ path: String?, deleteItems: Bool) {
        let norm = Self.normalizeFolder(path)
        guard !norm.isEmpty else { return }
        let parent: String
        if let slash = norm.lastIndex(of: "/") { parent = String(norm[..<slash]) }
        else { parent = "" }
        func matches(_ f: String) -> Bool {
            f.caseInsensitiveCompare(norm) == .orderedSame || f.lowercased().hasPrefix(norm.lowercased() + "/")
        }
        if deleteItems {
            items.removeAll { matches(Self.normalizeFolder($0.folder)) }
        } else {
            for i in items.indices where matches(Self.normalizeFolder(items[i].folder)) {
                items[i].folder = parent
            }
        }
        Core.settings.bookmarkFolders.removeAll { matches(Self.normalizeFolder($0)) }
        Core.saveSettings()
        save()
    }
}

// MARK: - History

struct HistoryEntry: Codable {
    var url: String
    var title: String
    var visits: Int
    var last: Date
}

@MainActor
final class HistoryStore {
    private var map: [String: HistoryEntry] = [:]
    private var dirty = false

    var count: Int { map.count }

    func load() {
        for e in JSONFile.load([HistoryEntry].self, Paths.history) ?? [] where !e.url.isEmpty { map[e.url] = e }
    }

    func save() {
        guard dirty else { return }
        dirty = false
        JSONFile.save(Array(map.values.sorted { $0.last > $1.last }.prefix(8000)), Paths.history)
    }

    func add(url: String, title: String) {
        guard !url.isEmpty, url.count <= 4096, url.lowercased().hasPrefix("http") else { return }
        var e = map[url] ?? HistoryEntry(url: url, title: "", visits: 0, last: Date())
        e.visits += 1
        e.last = Date()
        if !title.trimmingCharacters(in: .whitespaces).isEmpty { e.title = title }
        map[url] = e
        dirty = true
    }

    func setTitle(url: String, title: String) {
        guard !title.trimmingCharacters(in: .whitespaces).isEmpty, var e = map[url], e.title != title else { return }
        e.title = title
        map[url] = e
        dirty = true
    }

    func search(_ q: String, _ n: Int) -> [HistoryEntry] {
        let hits = map.values.filter { $0.url.localizedCaseInsensitiveContains(q) || $0.title.localizedCaseInsensitiveContains(q) }
        return Array(hits.sorted { $0.visits != $1.visits ? $0.visits > $1.visits : $0.last > $1.last }.prefix(n))
    }

    func recent(_ n: Int) -> [HistoryEntry] { Array(map.values.sorted { $0.last > $1.last }.prefix(n)) }

    /// Most visited sites, one per host, for the new tab page.
    func topSites(_ n: Int) -> [HistoryEntry] {
        var groups: [String: [HistoryEntry]] = [:]
        for e in map.values { if let h = UrlUtil.host(e.url) { groups[h, default: []].append(e) } }
        let sites = groups.map { host, list -> HistoryEntry in
            let scheme = URL(string: list[0].url)?.scheme ?? "https"
            let best = list.max { $0.visits < $1.visits }!
            return HistoryEntry(url: "\(scheme)://\(host)/", title: best.title, visits: list.reduce(0) { $0 + $1.visits },
                                last: list.map(\.last).max() ?? Date())
        }
        return Array(sites.sorted { $0.visits > $1.visits }.prefix(n))
    }

    func remove(_ url: String) { if map.removeValue(forKey: url) != nil { dirty = true } }

    func clear() {
        map.removeAll()
        dirty = true
        save()
    }
}

// MARK: - Per-site preferences

struct SitePrefs: Codable {
    var zoom: Double = 1
    var css = ""
    var hidden: [String] = []
    var allowAds = false
    var allowHttp = false

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        zoom = (try? c.decodeIfPresent(Double.self, forKey: .zoom)) ?? 1
        css = (try? c.decodeIfPresent(String.self, forKey: .css)) ?? ""
        hidden = (try? c.decodeIfPresent([String].self, forKey: .hidden)) ?? []
        allowAds = (try? c.decodeIfPresent(Bool.self, forKey: .allowAds)) ?? false
        allowHttp = (try? c.decodeIfPresent(Bool.self, forKey: .allowHttp)) ?? false
    }
}

@MainActor
final class SiteStore {
    private(set) var sites: [String: SitePrefs] = [:]

    func load() { sites = JSONFile.load([String: SitePrefs].self, Paths.sites) ?? [:] }
    func save() { JSONFile.save(sites, Paths.sites) }

    func get(_ host: String?) -> SitePrefs { host.flatMap { sites[$0.lowercased()] } ?? SitePrefs() }

    func update(_ host: String, _ change: (inout SitePrefs) -> Void) {
        let key = host.lowercased()
        var p = sites[key] ?? SitePrefs()
        change(&p)
        sites[key] = p
        save()
    }

    func remove(_ host: String) {
        sites.removeValue(forKey: host.lowercased())
        save()
    }
}

// MARK: - Session (open tabs, restored at launch)

struct SessionTab: Codable {
    var url: String
    var title: String
    var sleptAt: Date?
}

struct SessionWindow: Codable {
    var tabs: [SessionTab]
    var active: Int
    var frame: String?
}

// MARK: - Shared state

@MainActor
enum Core {
    static var settings: AppSettings = JSONFile.load(AppSettings.self, Paths.settings) ?? AppSettings()
    static let bookmarks = BookmarkStore()
    static let history = HistoryStore()
    static let sites = SiteStore()
    static let blocker = AdBlocker()
    static let vault = VaultStore()
    static let apps = WebAppStore()

    static func saveSettings() { JSONFile.save(settings, Paths.settings) }

    static func load() {
        bookmarks.load()
        history.load()
        sites.load()
        vault.load()
        apps.load()
        Downloads.shared.load()
    }

    static var isDark: Bool {
        switch settings.theme {
        case "dark": return true
        case "light": return false
        default: return NSApp.effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
        }
    }

    static func applyTheme() {
        switch settings.theme {
        case "dark": NSApp.appearance = NSAppearance(named: .darkAqua)
        case "light": NSApp.appearance = NSAppearance(named: .aqua)
        default: NSApp.appearance = nil
        }
    }

    static var accent: NSColor { NSColor(hex: settings.accent) ?? .controlAccentColor }
}

extension NSColor {
    convenience init?(hex: String) {
        var s = hex.trimmingCharacters(in: .whitespaces)
        if s.hasPrefix("#") { s.removeFirst() }
        guard s.count == 6, let v = UInt32(s, radix: 16) else { return nil }
        self.init(srgbRed: CGFloat((v >> 16) & 0xFF) / 255, green: CGFloat((v >> 8) & 0xFF) / 255, blue: CGFloat(v & 0xFF) / 255, alpha: 1)
    }
}

extension String {
    /// Like encodeURIComponent: everything but A–Z a–z 0–9 - . _ ~ is escaped.
    var uriEscaped: String {
        let allowed = CharacterSet(charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~")
        return addingPercentEncoding(withAllowedCharacters: allowed) ?? self
    }

    func prefixString(_ n: Int) -> String { count <= n ? self : String(prefix(n)) }
}
