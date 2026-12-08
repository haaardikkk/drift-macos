import Foundation

enum UrlUtil {
    static func host(_ url: String?) -> String? {
        guard let url, let h = URL(string: url)?.host, !h.isEmpty else { return nil }
        return h.lowercased()
    }

    static func isIP(_ s: String) -> Bool {
        let h = s.trimmingCharacters(in: CharacterSet(charactersIn: "[]"))
        var v4 = in_addr(), v6 = in6_addr()
        return inet_pton(AF_INET, h, &v4) == 1 || inet_pton(AF_INET6, h, &v6) == 1
    }

    static func isLocal(_ hostIn: String) -> Bool {
        let host = hostIn.lowercased()
        if host == "localhost" || [".localhost", ".local", ".lan", ".internal", ".home.arpa", ".test"].contains(where: { host.hasSuffix($0) }) || !host.contains(".") {
            return true
        }
        let h = host.trimmingCharacters(in: CharacterSet(charactersIn: "[]"))
        var v4 = in_addr()
        if inet_pton(AF_INET, h, &v4) == 1 {
            let b = withUnsafeBytes(of: v4.s_addr) { Array($0) }
            return b[0] == 127 || b[0] == 10 || (b[0] == 172 && (16...31).contains(b[1])) || (b[0] == 192 && b[1] == 168) || (b[0] == 169 && b[1] == 254)
        }
        if h.contains(":") { return h == "::1" || h.hasPrefix("fe80:") || h.hasPrefix("fc") || h.hasPrefix("fd") }
        return false
    }

    /// example.com/path, for the address field when you aren't typing in it.
    static func pretty(_ url: String) -> String {
        guard let u = URL(string: url), let scheme = u.scheme?.lowercased(), scheme == "http" || scheme == "https", let rawHost = u.host else { return url }
        let host = rawHost.hasPrefix("www.") ? String(rawHost.dropFirst(4)) : rawHost
        var path = u.path.removingPercentEncoding ?? u.path
        if path == "/" { path = "" }
        return (host + path).prefixString(120)
    }

    static func looksLikeAddress(_ text: String) -> Bool {
        if text.contains(" ") { return false }
        if let s = URL(string: text)?.scheme?.lowercased(), ["http", "https", "file", "about"].contains(s), text.contains(":") { return true }
        if text.lowercased().hasPrefix("localhost") { return true }
        let hostPart = String(text.split(whereSeparator: { "/?#".contains($0) }).first ?? "")
        let bare = hostPart.hasPrefix("[") ? hostPart : String(hostPart.split(separator: ":").first ?? "")
        if isIP(bare) { return true }
        guard let dot = bare.lastIndex(of: "."), dot != bare.startIndex else { return false }
        let tld = bare[bare.index(after: dot)...]
        return !tld.isEmpty && tld.allSatisfy { $0.isLetter }
    }

    /// What you typed into a URL to open: a shortcut ("yt lo-fi"), an address, or a search.
    @MainActor
    static func resolve(_ input: String?) -> String? {
        let text = (input ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if text.isEmpty || text.lowercased().hasPrefix("javascript:") { return nil }
        if let sp = text.firstIndex(of: " ") {
            let key = text[..<sp].lowercased()
            if let tpl = Core.settings.shortcuts[key] {
                let q = String(text[text.index(after: sp)...]).trimmingCharacters(in: .whitespaces)
                return tpl.replacingOccurrences(of: "%s", with: q.uriEscaped)
            }
        }
        if let s = URL(string: text)?.scheme?.lowercased(), ["http", "https", "file", "about"].contains(s), text.contains(":") {
            return text
        }
        if looksLikeAddress(text) {
            let host = String(text.split(whereSeparator: { "/?#".contains($0) }).first ?? "").split(separator: ":").first.map(String.init) ?? ""
            let candidate = (isLocal(host) ? "http://" : "https://") + text
            if URL(string: candidate) != nil { return candidate }
            if let fixed = candidate.addingPercentEncoding(withAllowedCharacters: .urlFragmentAllowed), URL(string: fixed) != nil { return fixed }
        }
        return SearchEngines.searchURL(text)
    }

    /// Plain words for an HTML file's text: &amp; &lt; &#39; and friends.
    static func htmlDecode(_ s: String) -> String {
        guard s.contains("&") else { return s }
        var out = ""
        var i = s.startIndex
        while i < s.endIndex {
            if s[i] == "&", let semi = s[i...].prefix(10).firstIndex(of: ";") {
                let name = String(s[s.index(after: i)..<semi])
                var rep: String?
                switch name {
                case "amp": rep = "&"
                case "lt": rep = "<"
                case "gt": rep = ">"
                case "quot": rep = "\""
                case "apos": rep = "'"
                case "nbsp": rep = "\u{00A0}"
                default:
                    if name.hasPrefix("#x") || name.hasPrefix("#X"), let v = UInt32(name.dropFirst(2), radix: 16), let u = Unicode.Scalar(v) { rep = String(Character(u)) }
                    else if name.hasPrefix("#"), let v = UInt32(name.dropFirst()), let u = Unicode.Scalar(v) { rep = String(Character(u)) }
                }
                if let rep {
                    out += rep
                    i = s.index(after: semi)
                    continue
                }
            }
            out.append(s[i])
            i = s.index(after: i)
        }
        return out
    }

    static func origin(_ url: String?) -> String? {
        guard let url, let u = URL(string: url),
              let scheme = u.scheme?.lowercased(), scheme == "http" || scheme == "https",
              let host = u.host?.lowercased(), !host.isEmpty else { return nil }
        if let port = u.port {
            let defPort = (scheme == "https" && port == 443) || (scheme == "http" && port == 80)
            return defPort ? "\(scheme)://\(host)" : "\(scheme)://\(host):\(port)"
        }
        return "\(scheme)://\(host)"
    }

    private static let sharedHosts: Set<String> = [
        "github.io", "gitlab.io", "netlify.app", "vercel.app", "pages.dev", "workers.dev", "web.app", "firebaseapp.com",
        "herokuapp.com", "azurewebsites.net", "cloudfront.net", "appspot.com", "blogspot.com", "wordpress.com",
        "s3.amazonaws.com", "onrender.com", "glitch.me", "repl.co", "fly.dev", "ngrok.io", "ngrok-free.app",
        "surge.sh", "neocities.org", "tumblr.com", "substack.com", "carrd.co", "wixsite.com", "weebly.com", "myshopify.com",
    ]

    static func canUseCredential(entryOrigin: String, pageUrl: String) -> Bool {
        guard let e = URL(string: entryOrigin), let p = URL(string: pageUrl),
              let eHost = e.host?.lowercased(), let pHost = p.host?.lowercased(),
              let eScheme = e.scheme?.lowercased(), let pScheme = p.scheme?.lowercased() else { return false }
        if pScheme != "https" && !(pScheme == "http" && isLocal(pHost)) { return false }
        if eScheme == "https" && pScheme != "https" { return false }
        if eHost == pHost { return true }
        let related = pHost.hasSuffix("." + eHost) || eHost.hasSuffix("." + pHost)
        guard related else { return false }
        let shorter = eHost.count < pHost.count ? eHost : pHost
        let parts = shorter.split(separator: ".")
        let site = parts.count <= 2 ? shorter : parts.suffix(parts.last?.count == 2 && parts[parts.count - 2].count <= 3 ? 3 : 2).joined(separator: ".")
        return shorter.contains(".") && !sharedHosts.contains(shorter) && !sharedHosts.contains(site)
    }

    private static let signInHosts = [
        "accounts.google.com", "accounts.youtube.com",
        "login.microsoftonline.com", "login.live.com", "account.live.com", "login.windows.net",
        "appleid.apple.com", "idmsa.apple.com",
        "auth0.com", "okta.com", "login.yahoo.com", "signin.aws.amazon.com",
    ]

    static func isSignInPopupUrl(_ url: String?) -> Bool {
        guard let url, let u = URL(string: url), let host = u.host?.lowercased(), !host.isEmpty else { return false }
        if signInHosts.contains(where: { host == $0 || host.hasSuffix("." + $0) }) { return true }
        if host == "github.com" && u.path.lowercased().hasPrefix("/login/oauth") { return true }
        let pq = (u.path + "?" + (u.query ?? "")).lowercased()
        return pq.contains("/oauth/") || pq.contains("/oauth2/") || pq.contains("/authorize?") ||
               pq.contains("/auth/login") || pq.contains("/saml/") || pq.contains("/oidc/")
    }
}
