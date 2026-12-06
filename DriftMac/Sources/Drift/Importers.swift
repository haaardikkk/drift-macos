import Foundation
import SQLite3

struct BrowserSource {
    enum Kind { case chromium, firefox, safari }
    let id: String
    let name: String
    let path: URL
    let kind: Kind
}

/// Reads bookmarks from the browsers on this Mac. Read-only: nothing there is changed.
@MainActor
enum Importers {
    private static var support: URL { FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0] }

    static func detect() -> [BrowserSource] {
        var list: [BrowserSource] = []
        let fm = FileManager.default

        func chromium(_ id: String, _ name: String, _ dir: String) {
            let userData = support.appendingPathComponent(dir, isDirectory: true)
            guard let kids = try? fm.contentsOfDirectory(atPath: userData.path) else { return }
            let profiles = ["Default"] + kids.filter { $0.hasPrefix("Profile ") }.sorted()
            for p in profiles {
                let f = userData.appendingPathComponent(p).appendingPathComponent("Bookmarks")
                if fm.fileExists(atPath: f.path) { list.append(.init(id: "\(id):\(p)", name: p == "Default" ? name : "\(name) (\(p))", path: f, kind: .chromium)) }
            }
            let single = userData.appendingPathComponent("Bookmarks")
            if profiles.allSatisfy({ !fm.fileExists(atPath: userData.appendingPathComponent($0).appendingPathComponent("Bookmarks").path) }),
               fm.fileExists(atPath: single.path) {
                list.append(.init(id: id, name: name, path: single, kind: .chromium))
            }
        }

        chromium("chrome", "Google Chrome", "Google/Chrome")
        chromium("edge", "Microsoft Edge", "Microsoft Edge")
        chromium("brave", "Brave", "BraveSoftware/Brave-Browser")
        chromium("arc", "Arc", "Arc/User Data")
        chromium("vivaldi", "Vivaldi", "Vivaldi")
        chromium("opera", "Opera", "com.operasoftware.Opera")
        chromium("chromium", "Chromium", "Chromium")

        let safari = fm.homeDirectoryForCurrentUser.appendingPathComponent("Library/Safari/Bookmarks.plist")
        if fm.fileExists(atPath: safari.path) { list.append(.init(id: "safari", name: "Safari", path: safari, kind: .safari)) }

        let ff = support.appendingPathComponent("Firefox/Profiles", isDirectory: true)
        if let dirs = try? fm.contentsOfDirectory(atPath: ff.path) {
            for d in dirs.sorted() {
                let f = ff.appendingPathComponent(d).appendingPathComponent("places.sqlite")
                if let size = (try? fm.attributesOfItem(atPath: f.path))?[.size] as? Int, size > 0 {
                    list.append(.init(id: "firefox:\(d)", name: "Firefox (\(d.split(separator: ".").last ?? Substring(d)))", path: f, kind: .firefox))
                }
            }
        }
        return list
    }

    static func nameOf(_ id: String) -> String { detect().first { $0.id == id }?.name ?? "that browser" }

    /// How many were new, and how many the browser had (-1: couldn't read it).
    static func importFrom(_ id: String) -> (added: Int, found: Int) {
        guard let s = detect().first(where: { $0.id == id }) else { return (0, 0) }
        let list: [Bookmark]?
        switch s.kind {
        case .chromium: list = readChromium(s.path)
        case .firefox: list = readFirefox(s.path)
        case .safari: list = readSafari(s.path)
        }
        guard let list else { return (0, -1) }
        let found = list.filter { $0.url.lowercased().hasPrefix("http") }.count
        return (Core.bookmarks.addRange(list), found)
    }

    static func describe(added: Int, found: Int, from: String, safari: Bool = false) -> String {
        if found < 0 {
            return safari
                ? "macOS keeps Safari's bookmarks private. To bring them over, give Drift Full Disk Access in System Settings → Privacy & Security, or export them from Safari (File → Export → Bookmarks) and import the file."
                : "Couldn't read the bookmarks from \(from)."
        }
        if found == 0 { return "\(from) has no bookmarks to bring over." }
        if added == 0 {
            return Core.bookmarks.lastMoved > 0
                ? "All \(found) bookmarks from \(from) were already here. Their folders now match \(from)."
                : "All \(found) bookmarks from \(from) are already in Drift."
        }
        if added == found { return "Added \(added) bookmark\(added == 1 ? "" : "s") from \(from)." }
        return "Added \(added) new bookmark\(added == 1 ? "" : "s") from \(from); the other \(found - added) were already here."
    }

    private static func clean(_ name: String) -> String { name.replacingOccurrences(of: "/", with: "\u{2215}") }   // a slash in a name isn't a sub-folder

    static func readChromium(_ path: URL) -> [Bookmark]? {
        guard let data = try? Data(contentsOf: path),
              let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let roots = root["roots"] as? [String: Any] else { return nil }
        var result: [Bookmark] = []
        func walk(_ el: [String: Any], _ folder: String) {
            let name = clean(el["name"] as? String ?? "")
            if el["type"] as? String == "url", let url = el["url"] as? String {
                result.append(Bookmark(title: name, url: url, folder: folder))
            } else if let kids = el["children"] as? [[String: Any]] {
                let sub = folder.isEmpty ? name : "\(folder)/\(name)"
                for k in kids { walk(k, sub) }
            }
        }
        for key in ["bookmark_bar", "other", "synced"] { if let r = roots[key] as? [String: Any] { walk(r, "") } }
        for (key, value) in roots where !["bookmark_bar", "other", "synced"].contains(key) { if let r = value as? [String: Any] { walk(r, "") } }
        return result
    }

    static func readSafari(_ path: URL) -> [Bookmark]? {
        guard let data = try? Data(contentsOf: path),
              let root = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any] else { return nil }
        var result: [Bookmark] = []
        func walk(_ el: [String: Any], _ folder: String) {
            switch el["WebBookmarkType"] as? String {
            case "WebBookmarkTypeLeaf":
                guard let url = el["URLString"] as? String else { return }
                let title = (el["URIDictionary"] as? [String: Any])?["title"] as? String ?? url
                result.append(Bookmark(title: title, url: url, folder: folder))
            case "WebBookmarkTypeList":
                let raw = el["Title"] as? String ?? ""
                if raw == "com.apple.ReadingList" { return }
                let name = raw == "BookmarksBar" ? "Bookmarks bar" : raw == "BookmarksMenu" ? "Bookmarks Menu" : clean(raw)
                let sub = name.isEmpty ? folder : folder.isEmpty ? name : "\(folder)/\(name)"
                for k in el["Children"] as? [[String: Any]] ?? [] { walk(k, sub) }
            default: break
            }
        }
        for k in root["Children"] as? [[String: Any]] ?? [] { walk(k, "") }
        return result
    }

    static func readFirefox(_ path: URL) -> [Bookmark]? {
        // Firefox may be open and holding its database; read a copy.
        let fm = FileManager.default
        let tmp = fm.temporaryDirectory.appendingPathComponent("drift-places-\(UUID().uuidString).sqlite")
        defer { for s in ["", "-wal", "-shm"] { try? fm.removeItem(atPath: tmp.path + s) } }
        do {
            try fm.copyItem(at: path, to: tmp)
            if fm.fileExists(atPath: path.path + "-wal") { try fm.copyItem(atPath: path.path + "-wal", toPath: tmp.path + "-wal") }
        } catch { return nil }

        var db: OpaquePointer?
        guard sqlite3_open_v2(tmp.path, &db, SQLITE_OPEN_READWRITE, nil) == SQLITE_OK else { sqlite3_close(db); return nil }
        defer { sqlite3_close(db) }

        func text(_ st: OpaquePointer?, _ i: Int32) -> String { sqlite3_column_text(st, i).map { String(cString: $0) } ?? "" }

        var folders: [Int64: (parent: Int64, name: String, guid: String)] = [:]
        var st: OpaquePointer?
        if sqlite3_prepare_v2(db, "SELECT id, parent, title, guid FROM moz_bookmarks WHERE type = 2", -1, &st, nil) == SQLITE_OK {
            while sqlite3_step(st) == SQLITE_ROW { folders[sqlite3_column_int64(st, 0)] = (sqlite3_column_int64(st, 1), text(st, 2), text(st, 3)) }
        }
        sqlite3_finalize(st)

        var paths: [Int64: String] = [:]
        func pathOf(_ id: Int64) -> String {
            if let p = paths[id] { return p }
            guard let f = folders[id], f.guid != "root________" else { paths[id] = ""; return "" }
            let name: String
            switch f.guid {
            case "toolbar_____": name = "Bookmarks bar"
            case "menu________": name = "Bookmarks Menu"
            case "unfiled_____": name = "Other bookmarks"
            case "mobile______": name = "Mobile bookmarks"
            default: name = clean(f.name)
            }
            paths[id] = ""                       // guards against a loop in a damaged file
            let up = pathOf(f.parent)
            let p = up.isEmpty ? name : "\(up)/\(name)"
            paths[id] = p
            return p
        }

        var rows: [Bookmark] = []
        let sql = """
        SELECT b.title, p.url, b.parent FROM moz_bookmarks b JOIN moz_places p ON b.fk = p.id
        WHERE b.type = 1 AND p.url NOT LIKE 'place:%' ORDER BY b.parent, b.position
        """
        guard sqlite3_prepare_v2(db, sql, -1, &st, nil) == SQLITE_OK else { sqlite3_finalize(st); return nil }
        while sqlite3_step(st) == SQLITE_ROW {
            rows.append(Bookmark(title: text(st, 0), url: text(st, 1), folder: pathOf(sqlite3_column_int64(st, 2))))
        }
        sqlite3_finalize(st)
        // Toolbar first, like Firefox's bar; then the menu, other and mobile bookmarks.
        func rank(_ p: String) -> Int { p.hasPrefix("Bookmarks bar") ? 0 : p.hasPrefix("Bookmarks Menu") ? 1 : p.hasPrefix("Other") ? 2 : 3 }
        return rows.enumerated().sorted { (rank($0.element.folder), $0.offset) < (rank($1.element.folder), $1.offset) }.map(\.element)
    }

    /// The bookmarks.html that every browser can export.
    static func readHtml(_ path: URL) -> [Bookmark]? {
        guard let data = try? Data(contentsOf: path) else { return nil }
        let html = String(decoding: data, as: UTF8.self)
        guard let tokens = try? NSRegularExpression(pattern: "<H3([^>]*)>(.*?)</H3>|<DL\\b[^>]*>|</DL>|<A\\b([^>]*)>(.*?)</A>", options: [.caseInsensitive, .dotMatchesLineSeparators]),
              let hrefRx = try? NSRegularExpression(pattern: "HREF\\s*=\\s*\"([^\"]+)\"", options: .caseInsensitive),
              let tagRx = try? NSRegularExpression(pattern: "<.*?>") else { return nil }
        let ns = html as NSString
        func group(_ m: NSTextCheckingResult, _ i: Int) -> String { m.range(at: i).location == NSNotFound ? "" : ns.substring(with: m.range(at: i)) }
        func strip(_ s: String) -> String {
            UrlUtil.htmlDecode(tagRx.stringByReplacingMatches(in: s, range: NSRange(s.startIndex..., in: s), withTemplate: "")).trimmingCharacters(in: .whitespacesAndNewlines)
        }

        var result: [Bookmark] = []
        var stack: [String] = []
        var pending: String?
        var opened: [Bool] = []                      // whether each open <DL> belongs to a folder
        for m in tokens.matches(in: html, range: NSRange(location: 0, length: ns.length)) {
            let v = ns.substring(with: m.range).uppercased()
            if v.hasPrefix("<H3") {
                var name = clean(strip(group(m, 2)))
                if group(m, 1).range(of: "PERSONAL_TOOLBAR_FOLDER\\s*=\\s*\"true\"", options: [.regularExpression, .caseInsensitive]) != nil { name = "Bookmarks bar" }
                pending = name.isEmpty ? "Folder" : name
            } else if v.hasPrefix("<DL") {
                if let p = pending { stack.append(p); opened.append(true); pending = nil } else { opened.append(false) }
            } else if v.hasPrefix("</DL") {
                guard let was = opened.popLast() else { continue }
                if was, !stack.isEmpty { stack.removeLast() }
            } else {
                let attrs = group(m, 3)
                guard let h = hrefRx.firstMatch(in: attrs, range: NSRange(attrs.startIndex..., in: attrs)), let r = Range(h.range(at: 1), in: attrs) else { continue }
                result.append(Bookmark(title: strip(group(m, 4)), url: UrlUtil.htmlDecode(String(attrs[r])), folder: stack.joined(separator: "/")))
            }
        }
        return result
    }
}
