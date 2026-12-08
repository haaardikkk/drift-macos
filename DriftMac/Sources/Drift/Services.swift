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
        let authWhitelist = [
            "accounts.google.com", "accounts.youtube.com", "apis.google.com", "clients6.google.com", "gstatic.com", "googleapis.com",
            "login.live.com", "account.live.com", "c.live.com", "login.microsoftonline.com", "msauth.net", "microsoftonline.com",
            "appleid.apple.com", "idmsa.apple.com", "auth0.com", "okta.com"
        ]
        let hash = String((domains.sorted().joined(separator: "\n") + "|v32-auth-whitelist").hashValueStable)
        let store = WKContentRuleListStore.default()!
        if UserDefaults.standard.string(forKey: Self.hashKey) == hash,
           let cached = await withCheckedContinuation({ (c: CheckedContinuation<WKContentRuleList?, Never>) in
               store.lookUpContentRuleList(forIdentifier: Self.identifier) { list, _ in c.resume(returning: list) }
           }) {
            ruleList = cached
        } else {
            var rules: [[String: Any]] = domains.sorted().map { d in
                ["trigger": ["url-filter": "^[^:]+://+([^:/]+\\.)?" + d.replacingOccurrences(of: ".", with: "\\.") + "[:/]",
                             "load-type": ["third-party"]],
                 "action": ["type": "block"]]
            }
            for d in authWhitelist {
                rules.append([
                    "trigger": ["url-filter": "^[^:]+://+([^:/]+\\.)?" + d.replacingOccurrences(of: ".", with: "\\.") + "[:/]"],
                    "action": ["type": "ignore-previous-rules"]
                ])
            }
            rules.append([
                "trigger": ["url-filter": ".*", "if-domain": authWhitelist.map { "*\($0)" }],
                "action": ["type": "ignore-previous-rules"]
            ])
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

// MARK: - Downloads (custom manager + Pause/Continue + Cancel + Retry + ⚡ Boost)

struct DownloadRecord: Codable {
    var id = UUID().uuidString.replacingOccurrences(of: "-", with: "").lowercased()
    var fileName = ""
    var filePath = ""
    var url = ""
    var totalBytes: Int64 = -1
    var receivedBytes: Int64 = 0
    var speedBytes: Int64 = 0
    var state = "downloading" // downloading | paused | completed | interrupted | cancelled
    var canResume = false
    var boosted = false
    var error = ""
    var startedAt = Date()
    var completedAt: Date?
    var chunkDone: [Int64]?
}

/// Streams a single HTTP range via URLSessionDataDelegate without per-byte AsyncBytes overhead.
private final class RangeChunkStream: NSObject, URLSessionDataDelegate, @unchecked Sendable {
    private var cont: AsyncThrowingStream<Data, Error>.Continuation?
    private var session: URLSession?

    func stream(for request: URLRequest, configuration: URLSessionConfiguration) -> AsyncThrowingStream<Data, Error> {
        AsyncThrowingStream { continuation in
            self.cont = continuation
            let s = URLSession(configuration: configuration, delegate: self, delegateQueue: nil)
            self.session = s
            let task = s.dataTask(with: request)
            continuation.onTermination = { _ in
                task.cancel()
                s.invalidateAndCancel()
            }
            task.resume()
        }
    }

    func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didReceive response: URLResponse,
                    completionHandler: @escaping (URLSession.ResponseDisposition) -> Void) {
        if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
            completionHandler(.cancel)
            cont?.finish(throwing: URLError(.badServerResponse))
            session.finishTasksAndInvalidate()
            return
        }
        completionHandler(.allow)
    }

    func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didReceive data: Data) {
        cont?.yield(data)
    }

    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        if let error {
            cont?.finish(throwing: error)
        } else {
            cont?.finish()
        }
        cont = nil
        session.finishTasksAndInvalidate()
    }
}

/// Custom download manager for Drift on macOS with pause/continue, retry, and multi-stream HTTP range Boost.
@MainActor
final class Downloads: NSObject, WKDownloadDelegate {
    static let shared = Downloads()
    static let changedNotification = Notification.Name("com.drift.browser.downloadsChanged")

    private static let boostConfig: URLSessionConfiguration = {
        let c = URLSessionConfiguration.default
        c.timeoutIntervalForRequest = 120
        c.timeoutIntervalForResource = 7 * 86400
        c.httpMaximumConnectionsPerHost = 8
        c.requestCachePolicy = .reloadIgnoringLocalCacheData
        return c
    }()
    private static let boostSession = URLSession(configuration: boostConfig)
    private var lastSaveTime = Date.distantPast

    private final class LiveEntry {
        var id: String
        weak var download: WKDownload?
        weak var webView: WKWebView?
        weak var tab: Tab?
        var file: URL
        var source: URL?
        var lastSampleTime = Date()
        var lastSampleBytes: Int64 = 0
        init(id: String, download: WKDownload?, webView: WKWebView?, tab: Tab?, file: URL, source: URL?) {
            self.id = id; self.download = download; self.webView = webView; self.tab = tab; self.file = file; self.source = source
        }
    }

    private(set) var items: [DownloadRecord] = []
    private var live: [String: LiveEntry] = [:]
    private var resumeStore: [String: Data] = [:]
    private var boostTasks: [String: Task<Void, Never>] = [:]
    private var pollTimer: Timer?
    private(set) var active = 0

    var activeCount: Int { items.filter { $0.state == "downloading" || $0.state == "paused" }.count }

    var overallProgress: Double {
        let act = items.filter { $0.state == "downloading" || $0.state == "paused" }
        guard !act.isEmpty else { return 0 }
        let total = act.reduce(Int64(0)) { $0 + max(0, $1.totalBytes) }
        let got = act.reduce(Int64(0)) { $0 + max(0, $1.receivedBytes) }
        return total > 0 ? min(1, max(0.02, Double(got) / Double(total))) : 0.25
    }

    func load() {
        items = JSONFile.load([DownloadRecord].self, Paths.downloads) ?? []
        for i in items.indices {
            if items[i].state == "downloading" { items[i].state = "interrupted" }
            if (items[i].state == "interrupted" || items[i].state == "paused"),
               items[i].url.lowercased().hasPrefix("http") {
                items[i].canResume = true
            }
            items[i].speedBytes = 0
        }
    }

    func save() {
        lastSaveTime = Date()
        JSONFile.save(Array(items.prefix(300)), Paths.downloads)
    }

    private func notify() {
        active = activeCount
        if Date().timeIntervalSince(lastSaveTime) >= 5 { save() }
        NotificationCenter.default.post(name: Self.changedNotification, object: nil)
    }

    func track(_ download: WKDownload, tab: Tab?, resumeId: String? = nil) {
        download.delegate = self
        if let tab {
            tab.downloads += 1
            tab.owner?.tabChanged(tab)
        }
        let id: String
        if let resumeId, let idx = items.firstIndex(where: { $0.id == resumeId }) {
            id = resumeId
            items[idx].state = "downloading"
            items[idx].speedBytes = 0
        } else {
            let rec = DownloadRecord(url: download.originalRequest?.url?.absoluteString ?? "")
            id = rec.id
            items.insert(rec, at: 0)
        }
        live[id] = LiveEntry(id: id, download: download, webView: tab?.webView, tab: tab,
                             file: URL(fileURLWithPath: ""), source: download.originalRequest?.url)
        ensurePollTimer()
        notify()
        save()
    }

    private func ensurePollTimer() {
        guard pollTimer == nil else { return }
        pollTimer = Timer.scheduledTimer(withTimeInterval: 0.35, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.sampleProgress() }
        }
    }

    private func sampleProgress() {
        var any = false
        let now = Date()
        for idx in items.indices where items[idx].state == "downloading" && !items[idx].boosted {
            let id = items[idx].id
            guard let entry = live[id], let dl = entry.download else { continue }
            any = true
            let p = dl.progress
            let got = p.completedUnitCount
            let tot = p.totalUnitCount
            if tot > 0 { items[idx].totalBytes = tot }
            if got >= 0 { items[idx].receivedBytes = got }
            let dt = now.timeIntervalSince(entry.lastSampleTime)
            if dt >= 0.45 {
                items[idx].speedBytes = max(0, Int64(Double(got - entry.lastSampleBytes) / dt))
                entry.lastSampleTime = now
                entry.lastSampleBytes = got
            }
        }
        if any { notify() }
        if activeCount == 0 {
            pollTimer?.invalidate()
            pollTimer = nil
        }
    }

    func pause(_ id: String) {
        guard let idx = items.firstIndex(where: { $0.id == id }) else { return }
        if items[idx].boosted, let t = boostTasks.removeValue(forKey: id) {
            t.cancel()
            items[idx].state = "paused"
            items[idx].speedBytes = 0
            items[idx].canResume = true
            notify()
            save()
            return
        }
        guard let dl = live[id]?.download else { return }
        dl.cancel { data in
            Task { @MainActor in
                if let data { self.resumeStore[id] = data }
                if let i = self.items.firstIndex(where: { $0.id == id }) {
                    self.items[i].state = "paused"
                    self.items[i].speedBytes = 0
                    self.items[i].canResume = data != nil
                }
                self.notify()
                self.save()
            }
        }
    }

    func resume(_ id: String) {
        guard let idx = items.firstIndex(where: { $0.id == id }) else { return }
        if items[idx].boosted {
            runBoosted(id: id, resume: true)
            return
        }
        if let data = resumeStore.removeValue(forKey: id),
           let wv = live[id]?.webView ?? Browser.windows.first?.active?.webView {
            let tab = live[id]?.tab
            wv.resumeDownload(fromResumeData: data) { dl in
                Task { @MainActor in self.track(dl, tab: tab, resumeId: id) }
            }
            return
        }
        retry(id)
    }

    func cancel(_ id: String) {
        if let t = boostTasks.removeValue(forKey: id) { t.cancel() }
        resumeStore.removeValue(forKey: id)
        if let dl = live[id]?.download { dl.cancel(nil) }
        if let tab = live[id]?.tab {
            tab.downloads = max(0, tab.downloads - 1)
            tab.owner?.tabChanged(tab)
        }
        live.removeValue(forKey: id)
        if let idx = items.firstIndex(where: { $0.id == id }) {
            let part = items[idx].filePath + ".driftpart"
            try? FileManager.default.removeItem(atPath: part)
            items[idx].state = "cancelled"
            items[idx].canResume = false
            items[idx].speedBytes = 0
        }
        notify()
        save()
    }

    func retry(_ id: String) {
        guard let idx = items.firstIndex(where: { $0.id == id }),
              items[idx].url.lowercased().hasPrefix("http") else { return }
        runBoosted(id: id, resume: true)
    }

    func tryBoost(_ id: String) {
        guard let idx = items.firstIndex(where: { $0.id == id }),
              items[idx].url.lowercased().hasPrefix("http"),
              boostTasks[id] == nil else { return }
        let urlStr = items[idx].url
        Task {
            guard let url = URL(string: urlStr) else { return }
            var req = URLRequest(url: url, timeoutInterval: 20)
            req.httpMethod = "HEAD"
            req.setValue("Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15", forHTTPHeaderField: "User-Agent")
            guard let (_, resp) = try? await Self.boostSession.data(for: req),
                  let http = resp as? HTTPURLResponse,
                  (200..<300).contains(http.statusCode),
                  let clStr = http.value(forHTTPHeaderField: "Content-Length"),
                  let len = Int64(clStr), len >= 256 * 1024,
                  (http.value(forHTTPHeaderField: "Accept-Ranges") ?? "").lowercased().contains("bytes") else { return }

            await MainActor.run {
                guard let i = self.items.firstIndex(where: { $0.id == id }) else { return }
                self.items[i].boosted = true
                self.items[i].totalBytes = len
                if let dl = self.live[id]?.download { dl.cancel(nil) }
                self.runBoosted(id: id, resume: false)
            }
        }
    }

    private func runBoosted(id: String, resume: Bool) {
        boostTasks[id]?.cancel()
        guard let idx = items.firstIndex(where: { $0.id == id }),
              let url = URL(string: items[idx].url) else { return }

        items[idx].boosted = true
        items[idx].state = "downloading"
        items[idx].error = ""
        if items[idx].filePath.isEmpty {
            items[idx].filePath = Self.unique(Self.defaultFolder().appendingPathComponent(Self.safeName(items[idx].fileName))).path
        }
        let destPath = items[idx].filePath
        let partPath = destPath + ".driftpart"
        let sourceURL = url
        let fallbackTotal = items[idx].totalBytes

        boostTasks[id] = Task {
            do {
                let headReq: URLRequest = {
                    var r = URLRequest(url: sourceURL, timeoutInterval: 25)
                    r.httpMethod = "HEAD"
                    r.setValue("Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15", forHTTPHeaderField: "User-Agent")
                    return r
                }()
                let (_, headResp) = try await Self.boostSession.data(for: headReq)
                let http = headResp as? HTTPURLResponse
                let total = Int64(http?.value(forHTTPHeaderField: "Content-Length") ?? "") ?? fallbackTotal
                let ranges = (http?.value(forHTTPHeaderField: "Accept-Ranges") ?? "").lowercased().contains("bytes")
                let streams = (ranges && total >= 256 * 1024) ? 4 : 1

                let existingSize = (try? FileManager.default.attributesOfItem(atPath: partPath)[.size] as? Int64) ?? -1
                let savedChunks = await MainActor.run { self.items.first(where: { $0.id == id })?.chunkDone }
                let canResumeChunks = resume && streams > 1 && existingSize == total && savedChunks?.count == streams

                if !canResumeChunks && (streams > 1 || !resume || !ranges || existingSize <= 0) {
                    FileManager.default.createFile(atPath: partPath, contents: nil)
                    if total > 0 && streams > 1 {
                        let fh = try FileHandle(forWritingTo: URL(fileURLWithPath: partPath))
                        try fh.truncate(atOffset: UInt64(total))
                        try fh.close()
                    }
                }

                await MainActor.run {
                    if let i = self.items.firstIndex(where: { $0.id == id }) {
                        if total > 0 { self.items[i].totalBytes = total }
                        self.items[i].canResume = true
                        if !canResumeChunks && (streams > 1 || !resume || !ranges) {
                            self.items[i].receivedBytes = 0
                        }
                        if streams > 1 && !canResumeChunks {
                            self.items[i].chunkDone = Array(repeating: Int64(0), count: streams)
                        }
                    }
                    self.notify()
                    self.save()
                }

                if streams == 1 || total <= 0 {
                    var offset: Int64 = (resume && ranges && existingSize > 0) ? existingSize : 0
                    let fh = try FileHandle(forWritingTo: URL(fileURLWithPath: partPath))
                    defer { try? fh.close() }
                    if offset > 0 { try fh.seek(toOffset: UInt64(offset)) }
                    var lastReport = Date(), lastBytes = offset
                    for attempt in 0...6 {
                        do {
                            var r = URLRequest(url: sourceURL)
                            r.setValue("Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15", forHTTPHeaderField: "User-Agent")
                            if offset > 0 && ranges { r.setValue("bytes=\(offset)-", forHTTPHeaderField: "Range") }
                            let streamer = RangeChunkStream()
                            for try await data in streamer.stream(for: r, configuration: Self.boostConfig) {
                                try Task.checkCancellation()
                                try fh.write(contentsOf: data)
                                offset += Int64(data.count)
                                let dt = Date().timeIntervalSince(lastReport)
                                if dt >= 0.25 {
                                    let spd = Int64(Double(offset - lastBytes) / max(0.1, dt))
                                    lastReport = Date(); lastBytes = offset
                                    let cur = offset
                                    await MainActor.run {
                                        if let i = self.items.firstIndex(where: { $0.id == id }) {
                                            self.items[i].receivedBytes = cur
                                            self.items[i].speedBytes = max(0, spd)
                                        }
                                        self.notify()
                                    }
                                }
                            }
                            break
                        } catch is CancellationError {
                            throw CancellationError()
                        } catch {
                            if !ranges || attempt >= 6 { throw error }
                            try await Task.sleep(nanoseconds: UInt64(min(16, 1 << attempt)) * 1_000_000_000)
                        }
                    }
                    try fh.close()
                    try? FileManager.default.removeItem(atPath: destPath)
                    try FileManager.default.moveItem(atPath: partPath, toPath: destPath)
                } else {
                    final class BoostCounters: @unchecked Sendable {
                        let lock = NSLock()
                        var chunkDone: [Int64]
                        var totalGot: Int64
                        var lastReport = Date()
                        var lastBytes: Int64
                        init(_ initial: [Int64]) {
                            self.chunkDone = initial
                            let sum = initial.reduce(0, +)
                            self.totalGot = sum
                            self.lastBytes = sum
                        }
                        func done(for s: Int) -> Int64 { lock.withLock { chunkDone[s] } }
                        func add(stream s: Int, bytes n: Int64) -> (Bool, Int64, Int64, [Int64]?) {
                            lock.withLock {
                                chunkDone[s] += n
                                totalGot += n
                                let c = totalGot
                                let dt = Date().timeIntervalSince(lastReport)
                                let notifyNow = dt >= 0.25
                                let sp = notifyNow ? Int64(Double(c - lastBytes) / max(0.1, dt)) : -1
                                if notifyNow { lastReport = Date(); lastBytes = c }
                                return (notifyNow, c, sp, notifyNow ? chunkDone : nil)
                            }
                        }
                    }
                    let initialChunks = canResumeChunks ? (savedChunks ?? Array(repeating: Int64(0), count: streams)) : Array(repeating: Int64(0), count: streams)
                    let counters = BoostCounters(initialChunks)
                    let chunk = (total + Int64(streams) - 1) / Int64(streams)

                    try await withThrowingTaskGroup(of: Void.self) { group in
                        for s in 0..<streams {
                            let baseStart = Int64(s) * chunk
                            let end = min(total - 1, baseStart + chunk - 1)
                            if baseStart > end { continue }
                            group.addTask {
                                let fh = try FileHandle(forWritingTo: URL(fileURLWithPath: partPath))
                                defer { try? fh.close() }
                                for attempt in 0...6 {
                                    let doneForChunk = counters.done(for: s)
                                    let start = baseStart + doneForChunk
                                    if start > end { return }
                                    do {
                                        var r = URLRequest(url: sourceURL)
                                        r.setValue("bytes=\(start)-\(end)", forHTTPHeaderField: "Range")
                                        r.setValue("Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15", forHTTPHeaderField: "User-Agent")
                                        try fh.seek(toOffset: UInt64(start))
                                        let streamer = RangeChunkStream()
                                        for try await data in streamer.stream(for: r, configuration: Self.boostConfig) {
                                            try Task.checkCancellation()
                                            let remaining = (end - (baseStart + counters.done(for: s))) + 1
                                            if remaining <= 0 { break }
                                            let slice = Int64(data.count) <= remaining ? data : data.prefix(Int(remaining))
                                            try fh.write(contentsOf: slice)
                                            let written = Int64(slice.count)
                                            let (shouldNotify, cur, spd, snapshot) = counters.add(stream: s, bytes: written)
                                            if shouldNotify {
                                                await MainActor.run {
                                                    if let i = self.items.firstIndex(where: { $0.id == id }) {
                                                        self.items[i].receivedBytes = cur
                                                        self.items[i].speedBytes = max(0, spd)
                                                        if let snapshot { self.items[i].chunkDone = snapshot }
                                                    }
                                                    self.notify()
                                                }
                                            }
                                        }
                                        return
                                    } catch is CancellationError {
                                        throw CancellationError()
                                    } catch {
                                        if attempt >= 6 { throw error }
                                        try await Task.sleep(nanoseconds: UInt64(min(16, 1 << attempt)) * 1_000_000_000)
                                    }
                                }
                            }
                        }
                        try await group.waitForAll()
                    }
                    try? FileManager.default.removeItem(atPath: destPath)
                    try FileManager.default.moveItem(atPath: partPath, toPath: destPath)
                }

                await MainActor.run {
                    let finalURL = URL(fileURLWithPath: destPath)
                    Self.applyQuarantine(finalURL, source: sourceURL)
                    if let i = self.items.firstIndex(where: { $0.id == id }) {
                        self.items[i].state = "completed"
                        self.items[i].chunkDone = nil
                        self.items[i].speedBytes = 0
                        self.items[i].canResume = false
                        self.items[i].completedAt = Date()
                        if self.items[i].totalBytes > 0 { self.items[i].receivedBytes = self.items[i].totalBytes }
                    }
                    if let tab = self.live[id]?.tab {
                        tab.downloads = max(0, tab.downloads - 1)
                        tab.owner?.tabChanged(tab)
                    }
                    self.live.removeValue(forKey: id)
                    self.boostTasks.removeValue(forKey: id)
                    self.notify()
                    self.save()
                    Browser.toast("Downloaded \(finalURL.lastPathComponent)", action: "Show") {
                        NSWorkspace.shared.activateFileViewerSelecting([finalURL])
                    }
                }
            } catch is CancellationError {
                await MainActor.run {
                    _ = self.boostTasks.removeValue(forKey: id)
                    self.save()
                }
            } catch {
                await MainActor.run {
                    if let i = self.items.firstIndex(where: { $0.id == id }) {
                        self.items[i].state = "interrupted"
                        self.items[i].error = error.localizedDescription
                        self.items[i].speedBytes = 0
                        self.items[i].canResume = true
                    }
                    self.boostTasks.removeValue(forKey: id)
                    self.notify()
                    self.save()
                }
            }
        }
    }

    func remove(_ id: String) {
        if items.first(where: { $0.id == id })?.state == "downloading" { cancel(id) }
        items.removeAll { $0.id == id }
        notify()
        save()
    }

    func clearHistory() {
        items.removeAll { $0.state == "completed" || $0.state == "cancelled" || $0.state == "interrupted" }
        notify()
        save()
    }

    static func defaultFolder() -> URL {
        let fm = FileManager.default
        let dir = fm.urls(for: .downloadsDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Downloads")
        try? fm.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    private static func safeName(_ suggested: String) -> String {
        let raw = (suggested as NSString).lastPathComponent
        var name = raw
            .replacingOccurrences(of: "/", with: "-")
            .replacingOccurrences(of: ":", with: "-")
            .replacingOccurrences(of: "\0", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if name.isEmpty || name == "." || name == ".." || name.hasPrefix(".") {
            name = "download" + (name.hasPrefix(".") && name != "." && name != ".." ? name : "")
        }
        return name
    }

    private static func applyQuarantine(_ fileURL: URL, source: URL?) {
        var values = URLResourceValues()
        var q: [String: Any] = ["LSQuarantineType": "LSQuarantineTypeWebDownload", "LSQuarantineAgentName": "Drift"]
        if let src = source, let scheme = src.scheme?.lowercased(), scheme == "http" || scheme == "https" {
            q["LSQuarantineDataURL"] = src as NSURL
        }
        values.quarantineProperties = q
        var mutableFile = fileURL
        try? mutableFile.setResourceValues(values)
    }

    nonisolated func download(_ download: WKDownload, decideDestinationUsing response: URLResponse, suggestedFilename: String, completionHandler: @escaping (URL?) -> Void) {
        let run: () -> Void = {
            MainActor.assumeIsolated {
                let dir = Self.defaultFolder()
                let file = Self.unique(dir.appendingPathComponent(Self.safeName(suggestedFilename)))
                let key = ObjectIdentifier(download)
                var matchedId: String?
                for (id, entry) in self.live where entry.download.map({ ObjectIdentifier($0) }) == key {
                    entry.file = file
                    entry.source = entry.source ?? download.originalRequest?.url
                    matchedId = id
                    break
                }
                if matchedId == nil {
                    let rec = DownloadRecord(fileName: file.lastPathComponent, filePath: file.path, url: download.originalRequest?.url?.absoluteString ?? "")
                    matchedId = rec.id
                    self.items.insert(rec, at: 0)
                    self.live[rec.id] = LiveEntry(id: rec.id, download: download, webView: nil, tab: nil, file: file, source: download.originalRequest?.url)
                } else if let matchedId, let i = self.items.firstIndex(where: { $0.id == matchedId }) {
                    self.items[i].fileName = file.lastPathComponent
                    self.items[i].filePath = file.path
                    if response.expectedContentLength > 0 { self.items[i].totalBytes = response.expectedContentLength }
                    self.items[i].url = self.items[i].url.isEmpty ? (download.originalRequest?.url?.absoluteString ?? "") : self.items[i].url
                }
                self.notify()
                self.save()
                Browser.toast("Downloading \(file.lastPathComponent)…")
                if Core.settings.downloadBoost, let matchedId, response.expectedContentLength >= 512 * 1024 {
                    self.tryBoost(matchedId)
                }
                completionHandler(file)
            }
        }
        if Thread.isMainThread { run() } else { DispatchQueue.main.async(execute: run) }
    }

    nonisolated func downloadDidFinish(_ download: WKDownload) {
        let run: () -> Void = {
            MainActor.assumeIsolated {
                let key = ObjectIdentifier(download)
                guard let id = self.live.first(where: { $0.value.download.map({ ObjectIdentifier($0) }) == key })?.key,
                      let t = self.live.removeValue(forKey: id) else { return }
                if let tab = t.tab {
                    tab.downloads = max(0, tab.downloads - 1)
                    tab.owner?.tabChanged(tab)
                }
                let fileURL = t.file
                if let i = self.items.firstIndex(where: { $0.id == id }) {
                    if self.items[i].boosted && self.boostTasks[id] != nil { return }
                    self.items[i].state = "completed"
                    self.items[i].speedBytes = 0
                    self.items[i].completedAt = Date()
                    if self.items[i].totalBytes > 0 { self.items[i].receivedBytes = self.items[i].totalBytes }
                }
                self.notify()
                self.save()
                guard !fileURL.path.isEmpty, FileManager.default.fileExists(atPath: fileURL.path) else { return }
                Self.applyQuarantine(fileURL, source: t.source)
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
                let key = ObjectIdentifier(download)
                guard let id = self.live.first(where: { $0.value.download.map({ ObjectIdentifier($0) }) == key })?.key else { return }
                if let i = self.items.firstIndex(where: { $0.id == id }), self.items[i].boosted && self.boostTasks[id] != nil { return }
                if let i = self.items.firstIndex(where: { $0.id == id }), self.items[i].state == "paused" { return }
                let entry = self.live.removeValue(forKey: id)
                if let tab = entry?.tab {
                    tab.downloads = max(0, tab.downloads - 1)
                    tab.owner?.tabChanged(tab)
                }
                if let i = self.items.firstIndex(where: { $0.id == id }) {
                    self.items[i].state = (error as NSError).code == NSURLErrorCancelled ? "cancelled" : "interrupted"
                    self.items[i].error = error.localizedDescription
                    self.items[i].speedBytes = 0
                    if let resumeData { self.resumeStore[id] = resumeData; self.items[i].canResume = true }
                }
                self.notify()
                self.save()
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
