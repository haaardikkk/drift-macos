import WebKit

/// Serves Drift's own pages (new tab, settings, docs) from the app bundle at drift://app/…
/// Only files inside the bundle's web folder can be read.
final class InternalScheme: NSObject, WKURLSchemeHandler {
    static let scheme = "drift"
    static let origin = "drift://app/"

    static func url(_ page: String) -> String { origin + page }

    func webView(_ webView: WKWebView, start task: WKURLSchemeTask) {
        guard let url = task.request.url else { return }
        let root = Paths.web.standardizedFileURL
        let file = root.appendingPathComponent(url.path).standardizedFileURL
        guard url.host == "app", file.path.hasPrefix(root.path + "/"), let data = try? Data(contentsOf: file) else {
            let r = HTTPURLResponse(url: url, statusCode: 404, httpVersion: "HTTP/1.1", headerFields: ["Content-Type": "text/plain"])!
            task.didReceive(r)
            task.didReceive(Data("Not found".utf8))
            task.didFinish()
            return
        }
        let headers = ["Content-Type": Self.contentType(file.pathExtension), "Cache-Control": "no-cache"]
        let r = HTTPURLResponse(url: url, statusCode: 200, httpVersion: "HTTP/1.1", headerFields: headers)!
        task.didReceive(r)
        task.didReceive(data)
        task.didFinish()
    }

    func webView(_ webView: WKWebView, stop task: WKURLSchemeTask) {}

    static func contentType(_ ext: String) -> String {
        switch ext.lowercased() {
        case "html": return "text/html; charset=utf-8"
        case "js": return "text/javascript; charset=utf-8"
        case "css": return "text/css; charset=utf-8"
        case "png": return "image/png"
        case "jpg", "jpeg": return "image/jpeg"
        case "svg": return "image/svg+xml"
        case "woff2": return "font/woff2"
        case "woff": return "font/woff"
        case "json": return "application/json"
        case "txt": return "text/plain; charset=utf-8"
        default: return "application/octet-stream"
        }
    }
}

/// Lets Drift's own pages talk to the app with the same API as on Windows (window.chrome.webview).
/// Only pages served from drift:// get it, and the app ignores messages from anywhere else.
@MainActor
final class Bridge: NSObject, WKScriptMessageHandler {
    static let shared = Bridge()
    static let name = "drift"

    /// The shared settings for every web view: the bridge, the drift:// pages and privacy defaults.
    static let controller: WKUserContentController = {
        let c = WKUserContentController()
        c.add(Bridge.shared, name: name)   // a singleton, so the controller keeping it alive is fine
        c.add(PageBridge.shared, name: "driftPage")
        c.add(TransferMonitor.shared, name: "driftTransfer")
        c.addUserScript(WKUserScript(source: shim, injectionTime: .atDocumentStart, forMainFrameOnly: true))
        c.addUserScript(WKUserScript(source: gpc, injectionTime: .atDocumentStart, forMainFrameOnly: false))
        c.addUserScript(WKUserScript(source: uploadTracker, injectionTime: .atDocumentStart, forMainFrameOnly: true))
        if let raw = try? String(contentsOf: Paths.web.appendingPathComponent("inject/content.js"), encoding: .utf8) {
            let src = raw.replacingOccurrences(of: "__DRIFT_API__", with: PageBridge.apiName)
            c.addUserScript(WKUserScript(source: src, injectionTime: .atDocumentStart, forMainFrameOnly: false))
        }
        return c
    }()

    static let shim = """
    (() => {
      if (location.protocol !== 'drift:') return;
      const t = new EventTarget();
      const webview = {
        postMessage: (m) => window.webkit.messageHandlers.drift.postMessage(JSON.parse(JSON.stringify(m))),
        addEventListener: (n, f) => t.addEventListener(n, f),
        removeEventListener: (n, f) => t.removeEventListener(n, f),
      };
      Object.defineProperty(window, 'chrome', { value: Object.freeze({ webview }), configurable: false });
      Object.defineProperty(window, '__driftDeliver', { value: (d) => t.dispatchEvent(new MessageEvent('message', { data: d })), configurable: false });
      document.documentElement.dataset.platform = 'mac';
    })();
    """

    /// Tracks active file/data uploads so uploading tabs aren't put to sleep.
    static let uploadTracker = """
    (() => {
      if (location.protocol === 'drift:') return;
      let n = 0;
      const post = (v) => { try { window.webkit.messageHandlers.driftTransfer.postMessage(v); } catch (e) {} };
      const bump = (d) => { const p = n > 0; n = Math.max(0, n + d); if ((n > 0) !== p) post(n > 0); };
      const hasUpload = (b) => {
        if (!b) return false;
        if (typeof FormData !== 'undefined' && b instanceof FormData) return true;
        if (typeof Blob !== 'undefined' && b instanceof Blob) return true;
        if (typeof ReadableStream !== 'undefined' && b instanceof ReadableStream) return true;
        if (b instanceof ArrayBuffer || ArrayBuffer.isView(b)) return b.byteLength > 4096;
        if (typeof b === 'string') return b.length > 4096;
        return false;
      };
      const origSend = XMLHttpRequest.prototype.send;
      XMLHttpRequest.prototype.send = function(body) {
        if (hasUpload(body)) {
          let done = false;
          const fin = () => { if (!done) { done = true; bump(-1); } };
          bump(1);
          this.addEventListener('loadend', fin, { once: true });
        }
        return origSend.apply(this, arguments);
      };
      if (typeof window.fetch === 'function') {
        const origFetch = window.fetch;
        window.fetch = function(input, init) {
          const active = (init && hasUpload(init.body)) || (typeof Request !== 'undefined' && input instanceof Request && input.body != null);
          if (!active) return origFetch.apply(this, arguments);
          bump(1);
          return origFetch.apply(this, arguments).finally(() => bump(-1));
        };
      }
    })();
    """

    /// Global Privacy Control: tells sites you don't want your data sold or shared.
    static let gpc = "try { Object.defineProperty(Navigator.prototype, 'globalPrivacyControl', { get: () => true, configurable: true }); } catch (e) {}"

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        // Drift's own pages may ask for privileged things; websites never can.
        guard message.frameInfo.isMainFrame,
              message.frameInfo.securityOrigin.protocol == InternalScheme.scheme,
              let webView = message.webView,
              let body = message.body as? [String: Any] else { return }
        if let ob = OnboardingWindow.current, webView === ob.webView, let cmd = body["cmd"] as? String {
            ob.handleMessage(cmd, body)
            return
        }
        if let found = Browser.find(webView) {
            if let cmd = body["cmd"] as? String {
                found.window.handleInternal(found.tab, cmd, body)
            } else if let kind = body["type"] as? String, kind.hasPrefix("inspect-"),
                      webView.url?.path.contains("inspect.html") == true {
                found.window.handleInspectMessage(kind, body, standaloneTab: found.tab)
            }
            return
        }
        for w in Browser.windows where w.inspectWebView === webView {
            if let kind = body["type"] as? String, kind.hasPrefix("inspect-") {
                w.handleInspectMessage(kind, body, standaloneTab: nil)
            }
            return
        }
    }

    static func send(_ tab: Tab, _ payload: [String: Any]) {
        send(tab.webView, payload)
    }

    static func send(_ webView: WKWebView?, _ payload: [String: Any]) {
        guard let wv = webView, wv.url?.scheme == InternalScheme.scheme,
              let data = try? JSONSerialization.data(withJSONObject: payload),
              let json = String(data: data, encoding: .utf8) else { return }
        wv.evaluateJavaScript("window.__driftDeliver && window.__driftDeliver(\(json))", completionHandler: nil)
    }
}

/// Receives unprivileged page events from injected content.js (password forms, inspect console/network/pick).
@MainActor
final class PageBridge: NSObject, WKScriptMessageHandler {
    static let shared = PageBridge()
    static let apiName = "__d" + UUID().uuidString.replacingOccurrences(of: "-", with: "").prefix(10)

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard message.frameInfo.isMainFrame,
              message.frameInfo.securityOrigin.protocol != InternalScheme.scheme,
              let webView = message.webView,
              let body = message.body as? [String: Any],
              let type = body["type"] as? String,
              let found = Browser.find(webView) else { return }
        found.window.handlePageMessage(found.tab, type, body, source: webView.url?.absoluteString ?? "")
    }
}

/// Receives only a boolean upload-active flag from pages so uploading tabs stay awake.
@MainActor
final class TransferMonitor: NSObject, WKScriptMessageHandler {
    static let shared = TransferMonitor()

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard message.frameInfo.isMainFrame,
              let active = message.body as? Bool,
              let webView = message.webView,
              let found = Browser.find(webView) else { return }
        found.tab.uploads = active ? 1 : 0
        found.window.tabChanged(found.tab)
    }
}
