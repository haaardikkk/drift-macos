import AppKit
import WebKit

// MARK: - Ad and tracker blocking

/// Blocks requests to ad and tracker domains with WebKit's content blocker, so they never leave the Mac.
/// Starts from the built-in list and, when allowed, refreshes from EasyList, EasyPrivacy and Peter Lowe's list.
@MainActor
final class AdBlocker {
    private(set) var domains = Set<String>()
    private(set) var updatedAt: Date?
    private(set) var ruleList: WKContentRuleList?
    var count: Int { domains.count }

    private static let identifier = "drift-blocklist"
    private static let hashKey = "DriftBlocklistHash"
    private static let sources = [
        "https://pgl.yoyo.org/adservers/serverlist.php?hostformat=nohtml&showintro=0&mimetype=plaintext",
        "https://easylist.to/easylist/easylist.txt",
        "https://easylist.to/easylist/easyprivacy.txt",
    ]

    func load() {
        var set = Set<String>()
        Self.addLines(&set, try? String(contentsOf: Paths.web.appendingPathComponent("filters/seed.txt"), encoding: .utf8))
        if let text = try? String(contentsOf: Paths.filters, encoding: .utf8) {
            Self.addLines(&set, text)
            updatedAt = (try? FileManager.default.attributesOfItem(atPath: Paths.filters.path))?[.modificationDate] as? Date
        }
        domains = set
    }

    private static func addLines(_ set: inout Set<String>, _ text: String?) {
        guard let text else { return }
        for line in text.split(whereSeparator: \.isNewline) {
            let d = line.trimmingCharacters(in: .whitespaces).lowercased()
            if !d.isEmpty, !d.hasPrefix("#"), isDomain(d) { set.insert(d) }
        }
    }

    private static func isDomain(_ d: String) -> Bool {
        d.count <= 253 && d.contains(".") && d.allSatisfy { $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "." || $0 == "-") }
            && !d.hasPrefix(".") && !d.hasSuffix(".")
    }

    /// Compiles the list for WebKit (cached between launches) and turns it on in every window.
    func start() async {
        let hash = String(domains.sorted().joined(separator: "\n").hashValueStable)
        let store = WKContentRuleListStore.default()!
        if UserDefaults.standard.string(forKey: Self.hashKey) == hash,
           let cached = await withCheckedContinuation({ (c: CheckedContinuation<WKContentRuleList?, Never>) in
               store.lookUpContentRuleList(forIdentifier: Self.identifier) { list, _ in c.resume(returning: list) }
           }) {
            ruleList = cached
        } else {
            let rules: [[String: Any]] = domains.sorted().map { d in
                ["trigger": ["url-filter": "^[^:]+://+([^:/]+\\.)?" + d.replacingOccurrences(of: ".", with: "\\.") + "[:/]",
                             "load-type": ["third-party"]],
                 "action": ["type": "block"]]
            }
            guard let data = try? JSONSerialization.data(withJSONObject: rules), let json = String(data: data, encoding: .utf8) else { return }
            let compiled = await withCheckedContinuation({ (c: CheckedContinuation<WKContentRuleList?, Never>) in
                store.compileContentRuleList(forIdentifier: Self.identifier, encodedContentRuleList: json) { list, error in
                    if let error { NSLog("Drift: block list didn't compile: \(error)") }
                    c.resume(returning: list)
                }
            })
            if let compiled {
                ruleList = compiled
                UserDefaults.standard.set(hash, forKey: Self.hashKey)
            }
        }
        apply()
    }

    func apply() {
        let c = Bridge.controller
        c.removeAllContentRuleLists()
        if Core.settings.blockAds, let ruleList { c.add(ruleList) }
    }

    /// Downloads fresh lists (at most every 4 days unless forced). True when they changed.
    func update(force: Bool = false) async -> Bool {
        if !force, let at = updatedAt, Date().timeIntervalSince(at) < 4 * 86400 { return false }
        var found = Set<String>()
        let session = URLSession(configuration: .ephemeral)
        for src in Self.sources {
            guard let url = URL(string: src) else { continue }
            var req = URLRequest(url: url, timeoutInterval: 40)
            req.setValue("Mozilla/5.0 (compatible; filter-list-update)", forHTTPHeaderField: "User-Agent")
            if let data = try? await session.data(for: req).0, let text = String(data: data, encoding: .utf8) {
                Self.parse(text, &found)
            }
        }
        guard found.count >= 1000 else { return false }
        try? found.sorted().joined(separator: "\n").write(to: Paths.filters, atomically: true, encoding: .utf8)
        load()
        await start()
        return true
    }

    private static func parse(_ text: String, _ set: inout Set<String>) {
        for raw in text.split(whereSeparator: \.isNewline) {
            let l = raw.trimmingCharacters(in: .whitespaces)
            guard let first = l.first, !"![#@".contains(first) else { continue }
            if l.hasPrefix("||") {
                // ||example.com^  or  ||example.com^$third-party
                var rest = l.dropFirst(2)
                if rest.hasSuffix("^$third-party") { rest = rest.dropLast("$third-party".count) }
                guard rest.hasSuffix("^") else { continue }
                let d = rest.dropLast().lowercased()
                if isDomain(d) { set.insert(d) }
            } else if isDomain(l.lowercased()), !l.contains("/") {
                set.insert(l.lowercased())
            }
        }
    }
}

extension String {
    /// A hash that stays the same between launches (Swift's hashValue changes every run).
    var hashValueStable: UInt64 {
        var h: UInt64 = 0xcbf29ce484222325
        for b in utf8 { h = (h ^ UInt64(b)) &* 0x100000001b3 }
        return h
    }
}

// MARK: - Search suggestions

/// Live suggestions from your search engine while you type, only when switched on. No cookies are sent.
@MainActor
enum Suggest {
    private static let session: URLSession = {
        let c = URLSessionConfiguration.ephemeral
        c.timeoutIntervalForRequest = 3
        c.httpShouldSetCookies = false
        return URLSession(configuration: c)
    }()

    static func get(_ query: String) async -> [String] {
        let q = query.trimmingCharacters(in: .whitespaces)
        guard Core.settings.searchSuggestions, q.count >= 2, q.count <= 200, !UrlUtil.looksLikeAddress(q) else { return [] }
        let e = q.uriEscaped
        let endpoint: String
        switch Core.settings.searchEngine {
        case "duckduckgo": endpoint = "https://duckduckgo.com/ac/?q=\(e)&type=list"
        case "brave": endpoint = "https://search.brave.com/api/suggest?q=\(e)"
        case "startpage": endpoint = "https://www.startpage.com/suggestions?q=\(e)&format=opensearch"
        case "ecosia": endpoint = "https://ac.ecosia.org/autocomplete?q=\(e)&type=list"
        case "google": endpoint = "https://suggestqueries.google.com/complete/search?client=firefox&q=\(e)"
        case "bing": endpoint = "https://api.bing.com/osjson.aspx?query=\(e)"
        default: return []
        }
        guard let url = URL(string: endpoint), let data = try? await session.data(from: url).0,
              let arr = try? JSONSerialization.jsonObject(with: data) as? [Any], arr.count > 1, let list = arr[1] as? [Any] else { return [] }
        var out: [String] = []
        for case let s as String in list where !s.isEmpty && s.caseInsensitiveCompare(q) != .orderedSame {
            out.append(s)
            if out.count >= 6 { break }
        }
        return out
    }
}

// MARK: - Site icons

/// Site icons, kept in memory and in Application Support so tabs, tiles and bookmarks show them.
@MainActor
enum Favicons {
    private static var cache: [String: NSImage] = [:]
    private static var pending = Set<String>()

    private static func file(_ host: String) -> URL { Paths.favicons.appendingPathComponent(host.replacingOccurrences(of: "/", with: "_") + ".png") }

    static func image(_ host: String?) -> NSImage? {
        guard let host else { return nil }
        if let i = cache[host] { return i }
        if let i = NSImage(contentsOf: file(host)) { cache[host] = i; return i }
        return nil
    }

    static func dataURI(_ host: String?) -> Any {
        guard let host, image(host) != nil, let data = try? Data(contentsOf: file(host)) else { return NSNull() }
        return "data:image/png;base64," + data.base64EncodedString()
    }

    /// Reads the page's icon link and saves the icon. Calls back when there is a new one.
    static func fetch(for webView: WKWebView, done: @escaping (NSImage) -> Void) {
        guard let pageURL = webView.url, let host = pageURL.host?.lowercased(), pageURL.scheme?.hasPrefix("http") == true else { return }
        let js = "(() => { const l = [...document.querySelectorAll('link[rel~=\"icon\"], link[rel=\"apple-touch-icon\"]')].map(x => x.href).filter(Boolean); return l.find(h => /\\.(png|ico)(\\?|$)/i.test(h)) || l[0] || (location.origin + '/favicon.ico'); })()"
        webView.evaluateJavaScript(js) { result, _ in
            guard let href = result as? String, let url = URL(string: href), url.scheme?.hasPrefix("http") == true || url.scheme == "data" else { return }
            Task { @MainActor in
                if pending.contains(host) { return }
                pending.insert(host)
                defer { pending.remove(host) }
                guard let data = try? await URLSession.shared.data(from: url).0, let img = NSImage(data: data), img.isValid,
                      let png = resized(img, 64) else { return }
                try? png.write(to: file(host), options: .atomic)
                let icon = NSImage(data: png) ?? img
                cache[host] = icon
                done(icon)
            }
        }
    }

    private static func resized(_ img: NSImage, _ side: Int) -> Data? {
        guard let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: side, pixelsHigh: side, bitsPerSample: 8, samplesPerPixel: 4,
                                         hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0) else { return nil }
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        NSGraphicsContext.current?.imageInterpolation = .high
        img.draw(in: NSRect(x: 0, y: 0, width: side, height: side), from: .zero, operation: .copy, fraction: 1)
        NSGraphicsContext.restoreGraphicsState()
        return rep.representation(using: .png, properties: [:])
    }

    static func clear() {
        cache.removeAll()
        try? FileManager.default.removeItem(at: Paths.favicons)
    }
}

// MARK: - Downloads

/// Saves downloads to ~/Downloads, marked as downloaded from the web so macOS checks them before they open.
@MainActor
final class Downloads: NSObject, WKDownloadDelegate {
    static let shared = Downloads()

    private final class Entry {
        let download: WKDownload
        var file: URL
        var source: URL?
        weak var tab: Tab?

        init(download: WKDownload, file: URL, source: URL?, tab: Tab?) {
            self.download = download
            self.file = file
            self.source = source
            self.tab = tab
        }
    }

    private var targets: [ObjectIdentifier: Entry] = [:]
    private(set) var active = 0

    func track(_ download: WKDownload, tab: Tab?) {
        download.delegate = self
        if let tab {
            tab.downloads += 1
            tab.owner?.tabChanged(tab)
        }
        targets[ObjectIdentifier(download)] = Entry(
            download: download,
            file: URL(fileURLWithPath: ""),
            source: download.originalRequest?.url,
            tab: tab
        )
    }

    nonisolated func download(_ download: WKDownload, decideDestinationUsing response: URLResponse, suggestedFilename: String, completionHandler: @escaping (URL?) -> Void) {
        let run: () -> Void = {
            MainActor.assumeIsolated {
                let fm = FileManager.default
                let dir = fm.urls(for: .downloadsDirectory, in: .userDomainMask).first
                    ?? URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Downloads")
                try? fm.createDirectory(at: dir, withIntermediateDirectories: true)

                let raw = (suggestedFilename as NSString).lastPathComponent
                var name = raw
                    .replacingOccurrences(of: "/", with: "-")
                    .replacingOccurrences(of: ":", with: "-")
                    .replacingOccurrences(of: "\0", with: "")
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                if name.isEmpty || name == "." || name == ".." || name.hasPrefix(".") {
                    name = "download" + (name.hasPrefix(".") && name != "." && name != ".." ? name : "")
                }

                let file = Self.unique(dir.appendingPathComponent(name))
                let id = ObjectIdentifier(download)
                if let entry = self.targets[id] {
                    entry.file = file
                    entry.source = entry.source ?? download.originalRequest?.url
                } else {
                    self.targets[id] = Entry(download: download, file: file, source: download.originalRequest?.url, tab: nil)
                }
                self.active += 1
                Browser.toast("Downloading \(file.lastPathComponent)…")
                completionHandler(file)
            }
        }
        if Thread.isMainThread { run() } else { DispatchQueue.main.async(execute: run) }
    }

    nonisolated func downloadDidFinish(_ download: WKDownload) {
        let run: () -> Void = {
            MainActor.assumeIsolated {
                self.active = max(0, self.active - 1)
                guard let t = self.targets.removeValue(forKey: ObjectIdentifier(download)) else { return }
                if let tab = t.tab {
                    tab.downloads = max(0, tab.downloads - 1)
                    tab.owner?.tabChanged(tab)
                }
                let fileURL = t.file
                guard !fileURL.path.isEmpty, FileManager.default.fileExists(atPath: fileURL.path) else { return }

                var values = URLResourceValues()
                var q: [String: Any] = ["LSQuarantineType": "LSQuarantineTypeWebDownload", "LSQuarantineAgentName": "Drift"]
                if let src = t.source, let scheme = src.scheme?.lowercased(), scheme == "http" || scheme == "https" {
                    q["LSQuarantineDataURL"] = src as NSURL
                }
                values.quarantineProperties = q
                var mutableFile = fileURL
                try? mutableFile.setResourceValues(values)

                DistributedNotificationCenter.default().post(name: .init("com.apple.DownloadFileFinished"), object: fileURL.path)
                Browser.toast("Downloaded \(fileURL.lastPathComponent)", action: "Show") {
                    NSWorkspace.shared.activateFileViewerSelecting([fileURL])
                }
            }
        }
        if Thread.isMainThread { run() } else { DispatchQueue.main.async(execute: run) }
    }

    nonisolated func download(_ download: WKDownload, didFailWithError error: Error, resumeData: Data?) {
        let run: () -> Void = {
            MainActor.assumeIsolated {
                self.active = max(0, self.active - 1)
                let entry = self.targets.removeValue(forKey: ObjectIdentifier(download))
                if let tab = entry?.tab {
                    tab.downloads = max(0, tab.downloads - 1)
                    tab.owner?.tabChanged(tab)
                }
                let name = (entry?.file.path.isEmpty == false ? entry?.file.lastPathComponent : nil) ?? "the file"
                if (error as NSError).code != NSURLErrorCancelled { Browser.toast("Couldn't download \(name)") }
            }
        }
        if Thread.isMainThread { run() } else { DispatchQueue.main.async(execute: run) }
    }

    private static func unique(_ url: URL) -> URL {
        guard FileManager.default.fileExists(atPath: url.path) else { return url }
        let dir = url.deletingLastPathComponent(), stem = url.deletingPathExtension().lastPathComponent, ext = url.pathExtension
        for i in 1... {
            let c = dir.appendingPathComponent(ext.isEmpty ? "\(stem) (\(i))" : "\(stem) (\(i)).\(ext)")
            if !FileManager.default.fileExists(atPath: c.path) { return c }
        }
        return url
    }
}
