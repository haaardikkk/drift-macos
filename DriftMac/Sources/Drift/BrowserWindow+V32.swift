import AppKit
import UniformTypeIdentifiers
import WebKit

extension BrowserWindow {

    func setupV32() {
        card.onLayout = { [weak self] in self?.layoutCardContents() }

        // Circular download progress ring & count badge around toolbar download icon
        downloadsButton.wantsLayer = true
        let ring = CAShapeLayer()
        ring.strokeColor = Core.accent.cgColor
        ring.fillColor = NSColor.clear.cgColor
        ring.lineWidth = 2.2
        ring.lineCap = .round
        ring.isHidden = true
        downloadsButton.layer?.addSublayer(ring)
        downloadsRing = ring

        let badge = NSTextField(labelWithString: "")
        badge.font = .systemFont(ofSize: 9, weight: .bold)
        badge.textColor = .white
        badge.backgroundColor = Core.accent
        badge.drawsBackground = true
        badge.wantsLayer = true
        badge.layer?.cornerRadius = 6
        badge.layer?.masksToBounds = true
        badge.alignment = .center
        badge.isHidden = true
        badge.translatesAutoresizingMaskIntoConstraints = false
        downloadsButton.addSubview(badge)
        NSLayoutConstraint.activate([
            badge.trailingAnchor.constraint(equalTo: downloadsButton.trailingAnchor, constant: -1),
            badge.topAnchor.constraint(equalTo: downloadsButton.topAnchor, constant: 1),
            badge.widthAnchor.constraint(greaterThanOrEqualToConstant: 12),
            badge.heightAnchor.constraint(equalToConstant: 12),
        ])
        downloadsBadge = badge

        downloadsObserver = NotificationCenter.default.addObserver(forName: Downloads.changedNotification, object: nil, queue: .main) { [weak self] _ in
            Task { @MainActor in self?.onDownloadsChangedV32() }
        }
        updateDownloadsButtonV32()
    }

    func updateV32Chrome() {
        guard let tab = active else {
            keyButton.isHidden = true
            return
        }
        keyButton.isHidden = tab.isInternal || Core.vault.forOrigin(tab.url).isEmpty
        if let app = appInfo {
            window?.title = tab.title.isEmpty ? app.name : "\(app.name) — \(tab.title)"
        } else if isPopup {
            let host = UrlUtil.host(tab.url) ?? "Sign in"
            let prefix = tab.url.lowercased().hasPrefix("https://") ? "🔒 " : ""
            window?.title = tab.title.isEmpty ? "\(prefix)\(host)" : "\(prefix)\(host) — \(tab.title)"
        }
    }

    func layoutCardContents() {
        let b = card.bounds
        let inspW: CGFloat = (inspectOpen && inspectWebView != nil) ? min(inspectWidth, max(280, b.width * 0.52)) : 0
        let pageRect = NSRect(x: 0, y: 0, width: max(0, b.width - inspW), height: b.height)
        for sub in card.subviews where sub is WKWebView && sub !== inspectWebView {
            if sub.frame != pageRect { sub.frame = pageRect }
        }
        if let iv = inspectWebView {
            iv.isHidden = !inspectOpen
            if inspectOpen {
                let inspRect = NSRect(x: max(0, b.width - inspW), y: 0, width: inspW, height: b.height)
                if iv.frame != inspRect { iv.frame = inspRect }
            }
        }
    }

    // MARK: - Downloads Toolbar & Popover

    @objc func downloadsButtonClicked() { toggleDownloadsPopover() }
    @objc func inspectButtonClicked() { toggleInspectDrawer() }
    @objc func keyButtonClicked() { showKeyPopover() }

    func onDownloadsChangedV32() {
        updateDownloadsButtonV32()
        if let pop = downloadsPopover, pop.isShown {
            refreshDownloadsPopoverContent(pop)
        }
        let payload = Self.downloadsPayload()
        for t in tabs where t.url.lowercased().hasPrefix("\(InternalScheme.scheme)://app/downloads.html") {
            Bridge.send(t, payload)
        }
    }

    func updateDownloadsButtonV32() {
        let activeCount = Downloads.shared.activeCount
        let prog = Downloads.shared.overallProgress
        downloadsRing?.isHidden = activeCount == 0
        downloadsRing?.strokeColor = Core.accent.cgColor
        downloadsBadge?.isHidden = activeCount == 0
        downloadsBadge?.backgroundColor = Core.accent
        if activeCount > 0 {
            downloadsBadge?.stringValue = "\(activeCount)"
            let b = downloadsButton.bounds
            let cx = b.midX, cy = b.midY, r: CGFloat = min(b.width, b.height) / 2 - 2
            let path = CGMutablePath()
            let start = CGFloat.pi / 2
            let end = start - CGFloat(prog) * 2 * .pi
            path.addArc(center: CGPoint(x: cx, y: cy), radius: max(6, r), startAngle: start, endAngle: end, clockwise: true)
            downloadsRing?.path = path
        }
    }

    func toggleDownloadsPopover() {
        if let pop = downloadsPopover, pop.isShown {
            pop.performClose(nil)
            return
        }
        let pop = NSPopover()
        pop.behavior = .transient
        downloadsPopover = pop
        refreshDownloadsPopoverContent(pop)
        pop.show(relativeTo: downloadsButton.bounds, of: downloadsButton, preferredEdge: .maxY)
    }

    private func refreshDownloadsPopoverContent(_ pop: NSPopover) {
        let vc = NSViewController()
        let root = NSVisualEffectView(frame: NSRect(x: 0, y: 0, width: 380, height: 340))
        root.material = .popover
        root.state = .active

        let stack = NSStackView()
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 8
        stack.edgeInsets = NSEdgeInsets(top: 12, left: 12, bottom: 12, right: 12)
        stack.translatesAutoresizingMaskIntoConstraints = false

        let header = NSStackView()
        header.orientation = .horizontal
        let title = NSTextField(labelWithString: "Downloads")
        title.font = .systemFont(ofSize: 13.5, weight: .semibold)
        let sp = NSView()
        sp.setContentHuggingPriority(.defaultLow, for: .horizontal)
        let allBtn = NSButton(title: "All downloads…", target: self, action: #selector(openAllDownloadsAction))
        allBtn.bezelStyle = .inline
        let clearBtn = NSButton(title: "Clear", target: self, action: #selector(clearDownloadsAction))
        clearBtn.bezelStyle = .inline
        header.addArrangedSubview(title)
        header.addArrangedSubview(sp)
        header.addArrangedSubview(allBtn)
        header.addArrangedSubview(clearBtn)
        stack.addArrangedSubview(header)
        header.widthAnchor.constraint(equalTo: stack.widthAnchor, constant: -24).isActive = true

        let boostToggle = NSButton(checkboxWithTitle: "⚡ Download Boost (4× streams)", target: self, action: #selector(toggleBoostAction(_:)))
        boostToggle.state = Core.settings.downloadBoost ? .on : .off
        stack.addArrangedSubview(boostToggle)

        let items = Downloads.shared.items.prefix(6)
        if items.isEmpty {
            let empty = NSTextField(wrappingLabelWithString: "No downloads yet. Downloads show live progress, Pause/Continue, Retry, and ⚡ Boost.")
            empty.textColor = .secondaryLabelColor
            empty.font = .systemFont(ofSize: 12)
            stack.addArrangedSubview(empty)
        } else {
            for d in items {
                let row = NSBox()
                row.boxType = .custom
                row.cornerRadius = 8
                row.borderWidth = 0
                row.fillColor = NSColor.labelColor.withAlphaComponent(0.06)
                row.contentViewMargins = NSSize(width: 8, height: 6)

                let inner = NSStackView()
                inner.orientation = .vertical
                inner.alignment = .leading
                inner.spacing = 4

                let name = NSTextField(labelWithString: (d.boosted ? "⚡ " : "") + d.fileName)
                name.font = .systemFont(ofSize: 12, weight: .medium)
                name.lineBreakMode = .byTruncatingMiddle
                inner.addArrangedSubview(name)

                let pct = d.totalBytes > 0 ? Int((Double(d.receivedBytes) / Double(d.totalBytes)) * 100) : 0
                let statusStr: String
                switch d.state {
                case "downloading":
                    statusStr = d.totalBytes > 0
                        ? "\(fmtBytes(d.receivedBytes)) / \(fmtBytes(d.totalBytes)) · \(pct)% · \(fmtBytes(d.speedBytes))/s"
                        : "\(fmtBytes(d.receivedBytes)) · \(fmtBytes(d.speedBytes))/s"
                case "paused": statusStr = "Paused · \(fmtBytes(d.receivedBytes))"
                case "completed": statusStr = "Completed · \(fmtBytes(max(d.totalBytes, d.receivedBytes)))"
                case "cancelled": statusStr = "Cancelled"
                default: statusStr = d.error.isEmpty ? "Interrupted" : d.error
                }
                let sub = NSTextField(labelWithString: statusStr)
                sub.font = .systemFont(ofSize: 11)
                sub.textColor = .secondaryLabelColor
                inner.addArrangedSubview(sub)

                if d.state == "downloading" || d.state == "paused" {
                    let bar = NSProgressIndicator()
                    bar.isIndeterminate = d.totalBytes <= 0
                    bar.minValue = 0; bar.maxValue = 1
                    bar.doubleValue = d.totalBytes > 0 ? Double(d.receivedBytes) / Double(d.totalBytes) : 0.2
                    bar.controlSize = .small
                    inner.addArrangedSubview(bar)
                }

                let acts = NSStackView()
                acts.orientation = .horizontal
                acts.spacing = 6
                func mkBtn(_ label: String, _ sel: Selector) {
                    let b = NSButton(title: label, target: self, action: sel)
                    b.bezelStyle = .inline
                    b.identifier = NSUserInterfaceItemIdentifier(d.id)
                    acts.addArrangedSubview(b)
                }
                if d.state == "downloading" {
                    if !d.boosted && d.url.lowercased().hasPrefix("http") { mkBtn("⚡ Boost", #selector(dlBoostAction(_:))) }
                    mkBtn("Pause", #selector(dlPauseAction(_:)))
                    mkBtn("Cancel", #selector(dlCancelAction(_:)))
                } else if d.state == "paused" {
                    mkBtn("Continue", #selector(dlResumeAction(_:)))
                    mkBtn("Cancel", #selector(dlCancelAction(_:)))
                } else if d.state == "completed" {
                    mkBtn("Open", #selector(dlOpenAction(_:)))
                    mkBtn("Show", #selector(dlShowAction(_:)))
                } else {
                    mkBtn("Retry", #selector(dlRetryAction(_:)))
                    mkBtn("Remove", #selector(dlRemoveAction(_:)))
                }
                if !d.url.isEmpty {
                    mkBtn("Copy link", #selector(dlCopyAction(_:)))
                }
                inner.addArrangedSubview(acts)
                row.contentView = inner
                stack.addArrangedSubview(row)
                row.widthAnchor.constraint(equalTo: stack.widthAnchor, constant: -24).isActive = true
            }
        }

        root.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: root.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: root.trailingAnchor),
            stack.topAnchor.constraint(equalTo: root.topAnchor),
            stack.bottomAnchor.constraint(lessThanOrEqualTo: root.bottomAnchor),
            stack.widthAnchor.constraint(equalToConstant: 380),
        ])
        let fitting = stack.fittingSize
        root.setFrameSize(NSSize(width: 380, height: max(120, min(460, fitting.height + 6))))
        vc.view = root
        pop.contentViewController = vc
        pop.contentSize = root.frame.size
    }

    @objc private func openAllDownloadsAction() { downloadsPopover?.performClose(nil); openInternal("downloads.html") }
    @objc private func clearDownloadsAction() { Downloads.shared.clearHistory() }
    @objc private func toggleBoostAction(_ sender: NSButton) {
        Core.settings.downloadBoost = sender.state == .on
        Core.saveSettings()
    }
    @objc private func dlBoostAction(_ sender: NSButton) { if let id = sender.identifier?.rawValue { Downloads.shared.tryBoost(id) } }
    @objc private func dlPauseAction(_ sender: NSButton) { if let id = sender.identifier?.rawValue { Downloads.shared.pause(id) } }
    @objc private func dlResumeAction(_ sender: NSButton) { if let id = sender.identifier?.rawValue { Downloads.shared.resume(id) } }
    @objc private func dlCancelAction(_ sender: NSButton) { if let id = sender.identifier?.rawValue { Downloads.shared.cancel(id) } }
    @objc private func dlRetryAction(_ sender: NSButton) { if let id = sender.identifier?.rawValue { Downloads.shared.retry(id) } }
    @objc private func dlRemoveAction(_ sender: NSButton) { if let id = sender.identifier?.rawValue { Downloads.shared.remove(id) } }
    @objc private func dlCopyAction(_ sender: NSButton) {
        if let id = sender.identifier?.rawValue, let u = Downloads.shared.items.first(where: { $0.id == id })?.url, !u.isEmpty {
            let pb = NSPasteboard.general
            pb.clearContents()
            pb.setString(u, forType: .string)
            toast("Download link copied")
        }
    }
    @objc private func dlOpenAction(_ sender: NSButton) {
        if let id = sender.identifier?.rawValue, let p = Downloads.shared.items.first(where: { $0.id == id })?.filePath, !p.isEmpty {
            NSWorkspace.shared.open(URL(fileURLWithPath: p))
        }
    }
    @objc private func dlShowAction(_ sender: NSButton) {
        if let id = sender.identifier?.rawValue, let p = Downloads.shared.items.first(where: { $0.id == id })?.filePath, !p.isEmpty {
            NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: p)])
        }
    }

    private func fmtBytes(_ n: Int64) -> String {
        if n < 1024 { return "\(max(0, n)) B" }
        if n < 1048576 { return String(format: "%.1f KB", Double(n) / 1024) }
        if n < 1073741824 { return String(format: "%.1f MB", Double(n) / 1048576) }
        return String(format: "%.2f GB", Double(n) / 1073741824)
    }

    // MARK: - Custom Split Inspect Drawer & Inspect Tab

    func openInspectAt(tab: Tab, point: NSPoint) {
        inspectTab = tab
        pendingInspectPoint = point
        toggleInspectDrawer(forceOpen: true)
    }

    func toggleInspectDrawer(forceOpen: Bool = false) {
        if inspectOpen && !forceOpen {
            closeInspectDrawer()
            return
        }
        inspectTab = active
        if inspectWebView == nil {
            let cfg = makeConfiguration()
            let w = WKWebView(frame: .zero, configuration: cfg)
            w.translatesAutoresizingMaskIntoConstraints = true
            w.autoresizingMask = []
            card.addSubview(w, positioned: .below, relativeTo: progressBar)
            w.load(URLRequest(url: URL(string: InternalScheme.url("inspect.html"))!))
            inspectWebView = w
        }
        inspectOpen = true
        layoutCardContents()
        syncInspectToActiveTab()
    }

    func closeInspectDrawer() {
        inspectOpen = false
        if let t = inspectTab, !t.isInternal {
            t.webView?.evaluateJavaScript("window.\(PageBridge.apiName)&&\(PageBridge.apiName).inspectStop()", completionHandler: nil)
        }
        layoutCardContents()
    }

    func syncInspectToActiveTab() {
        if inspectOpen { inspectTab = active }
        if let t = inspectTargetTab() { sendInspectSnapshot(t, standaloneTab: nil) }
    }

    private func inspectTargetTab() -> Tab? {
        if let t = inspectTab, t.webView != nil, !t.url.contains("inspect.html") { return t }
        if let a = active, !a.url.contains("inspect.html") { return a }
        return tabs.first { $0.webView != nil && !$0.url.contains("inspect.html") }
    }

    private func sendInspectSnapshot(_ target: Tab, standaloneTab: Tab?) {
        postInspect(["type": "target", "title": target.displayTitle, "url": target.url, "theme": Core.isDark ? "dark" : "light", "accent": Core.settings.accent], only: standaloneTab)
        if target.isInternal {
            postInspect(["type": "dom", "nodes": [Any]()], only: standaloneTab)
            return
        }
        let js: String
        if let pt = pendingInspectPoint {
            pendingInspectPoint = nil
            js = "(() => { const a = window.\(PageBridge.apiName); if (!a) return null; const el = document.elementFromPoint(\(Int(pt.x)), \(Int(pt.y))); const sel = el && el.id && /^[A-Za-z_][\\w-]*$/.test(el.id) ? '#' + el.id : (el ? el.localName : ''); return a.inspectStart(sel); })()"
        } else {
            js = "window.\(PageBridge.apiName) ? \(PageBridge.apiName).inspectStart('') : null"
        }
        target.webView?.evaluateJavaScript(js) { [weak self] res, _ in
            guard let self, let dict = res as? [String: Any] else { return }
            self.postInspect(["type": "dom", "nodes": dict["nodes"] ?? [Any](), "selected": dict["selected"] ?? NSNull()], only: standaloneTab)
            if let logs = dict["logs"] as? [[String: Any]] {
                for l in logs {
                    self.postInspect(["type": "console", "level": l["level"] ?? "log", "time": l["time"] ?? "", "text": l["text"] ?? ""], only: standaloneTab)
                }
            }
            if let net = dict["net"] as? [[String: Any]] {
                for r in net {
                    self.postInspect(["type": "network", "entry": r], only: standaloneTab)
                }
            }
        }
    }

    func handleInspectMessage(_ cmd: String, _ m: [String: Any], standaloneTab: Tab?) {
        let target = inspectTargetTab()
        let str = { (k: String) in (m[k] as? String) ?? "" }
        func jsArg(_ v: String) -> String {
            guard let d = try? JSONSerialization.data(withJSONObject: [v]), let s = String(data: d, encoding: .utf8) else { return "''" }
            return String(s.dropFirst().dropLast())
        }

        switch cmd {
        case "inspect-ready", "inspect-refresh":
            if let target { sendInspectSnapshot(target, standaloneTab: standaloneTab) }
        case "inspect-pick":
            guard let target, !target.isInternal else { return }
            let on = (m["active"] as? Bool) == true
            target.webView?.evaluateJavaScript("window.\(PageBridge.apiName)&&\(PageBridge.apiName).inspectPick(\(on ? "true" : "false"))", completionHandler: nil)
        case "inspect-select":
            guard let target, !target.isInternal else { return }
            target.webView?.evaluateJavaScript("window.\(PageBridge.apiName)?\(PageBridge.apiName).inspectSelect(\(jsArg(str("path")))):null") { [weak self] res, _ in
                if let sel = res { self?.postInspect(["type": "selected", "selected": sel], only: standaloneTab) }
            }
        case "inspect-highlight":
            guard let target, !target.isInternal else { return }
            target.webView?.evaluateJavaScript("window.\(PageBridge.apiName)&&\(PageBridge.apiName).inspectHighlight(\(jsArg(str("path"))))", completionHandler: nil)
        case "inspect-set-style":
            guard let target, !target.isInternal else { return }
            target.webView?.evaluateJavaScript("window.\(PageBridge.apiName)?\(PageBridge.apiName).inspectSetStyle(\(jsArg(str("path"))),\(jsArg(str("prop"))),\(jsArg(str("value")))):null") { [weak self] res, _ in
                if let sel = res { self?.postInspect(["type": "selected", "selected": sel], only: standaloneTab) }
            }
        case "inspect-set-attr":
            guard let target, !target.isInternal else { return }
            target.webView?.evaluateJavaScript("window.\(PageBridge.apiName)?\(PageBridge.apiName).inspectSetAttr(\(jsArg(str("path"))),\(jsArg(str("name"))),\(jsArg(str("value")))):null") { [weak self] res, _ in
                if let sel = res { self?.postInspect(["type": "selected", "selected": sel], only: standaloneTab) }
            }
        case "inspect-storage":
            guard let target, !target.isInternal else { return }
            target.webView?.evaluateJavaScript("window.\(PageBridge.apiName)?\(PageBridge.apiName).inspectStorage():null") { [weak self] res, _ in
                if let st = res { self?.postInspect(["type": "storage", "data": st], only: standaloneTab) }
            }
        case "inspect-eval":
            guard let target else { return }
            if target.isInternal {
                postInspect(["type": "eval-result", "error": "Console eval is disabled on internal drift:// pages."], only: standaloneTab)
                return
            }
            target.webView?.evaluateJavaScript("window.\(PageBridge.apiName)?\(PageBridge.apiName).inspectEval(\(jsArg(str("code")))):null") { [weak self] res, _ in
                if let d = res as? [String: Any] {
                    self?.postInspect(["type": "eval-result", "result": d["result"] ?? NSNull(), "error": d["error"] ?? NSNull()], only: standaloneTab)
                }
            }
        case "inspect-popout":
            closeInspectDrawer()
            newTab(InternalScheme.url("inspect.html?mode=tab"))
        case "inspect-native":
            if let target {
                toast("Right-click the page and choose “Inspect Element” for WebKit Inspector")
                target.webView?.window?.makeFirstResponder(target.webView)
            }
        case "inspect-close":
            closeInspectDrawer()
        default: break
        }
    }

    private func postInspect(_ payload: [String: Any], only: Tab? = nil) {
        guard let data = try? JSONSerialization.data(withJSONObject: payload),
              let json = String(data: data, encoding: .utf8) else { return }
        let script = "window.driftInspectReceive&&window.driftInspectReceive(\(json))"
        if let only {
            only.webView?.evaluateJavaScript(script, completionHandler: nil)
            return
        }
        if inspectOpen { inspectWebView?.evaluateJavaScript(script, completionHandler: nil) }
        for t in tabs where t.url.contains("inspect.html") {
            t.webView?.evaluateJavaScript(script, completionHandler: nil)
        }
    }

    // MARK: - Page Bridge (Password Autofill, Strong Password + Save Popup, Inspect Events)

    func handlePageMessage(_ tab: Tab, _ type: String, _ m: [String: Any], source: String) {
        func jsArg(_ v: String) -> String {
            guard let d = try? JSONSerialization.data(withJSONObject: [v]), let s = String(data: d, encoding: .utf8) else { return "''" }
            return String(s.dropFirst().dropLast())
        }

        switch type {
        case "inspect-picked":
            guard tab === inspectTargetTab() else { return }
            postInspect(["type": "picked", "selected": m["selected"] ?? NSNull()])
        case "inspect-console":
            guard tab === inspectTargetTab() else { return }
            postInspect(["type": "console", "level": m["level"] ?? "log", "time": m["time"] ?? "", "text": m["text"] ?? ""])
        case "inspect-network":
            guard tab === inspectTargetTab() else { return }
            postInspect(["type": "network", "entry": m["entry"] ?? [String: Any]()])
        case "login-form":
            updateV32Chrome()
        case "screen-share-starting":
            tab.isScreenSharing = true
        case "screen-share":
            tab.isScreenSharing = (m["active"] as? Bool) ?? false
        case "pw-capture":
            offerSavePassword(source: source, user: (m["u"] as? String) ?? "", pass: (m["p"] as? String) ?? "")
        case "login-focus":
            guard !tab.isInternal else { return }
            let kind = (m["kind"] as? String) ?? ""
            let accounts = Core.vault.forOrigin(source).prefix(8).map { acc -> [String: Any] in
                ["id": acc.id, "user": acc.username, "site": UrlUtil.host(acc.origin) ?? acc.origin]
            }
            let offerStrong = kind == "new-password" && source.lowercased().hasPrefix("https://")
            if accounts.isEmpty && !offerStrong { return }
            offeredVaultIds = Set(accounts.compactMap { $0["id"] as? String })
            offeredVaultAt = Date()
            if let data = try? JSONSerialization.data(withJSONObject: accounts),
               let json = String(data: data, encoding: .utf8) {
                tab.webView?.evaluateJavaScript("window.\(PageBridge.apiName)&&\(PageBridge.apiName).showAccounts(\(json),\(offerStrong ? "true" : "false"))", completionHandler: nil)
            }
        case "fill-request":
            let id = (m["id"] as? String) ?? ""
            guard offeredVaultIds.contains(id), Date().timeIntervalSince(offeredVaultAt) < 120 else { return }
            offeredVaultIds.removeAll()
            fillCredential(tab: tab, id: id)
        case "strong-password":
            guard Date().timeIntervalSince(offeredVaultAt) < 120 else { return }
            let pw = VaultStore.strongPassword()
            tab.webView?.evaluateJavaScript("window.\(PageBridge.apiName)&&\(PageBridge.apiName).fillNew(\(jsArg(pw)))", completionHandler: nil)
            toast("Strong password filled — Drift will offer to save it when submitted")
        default: break
        }
    }

    private func fillCredential(tab: Tab, id: String) {
        guard let wv = tab.webView, let entry = Core.vault.get(id), let curUrl = wv.url?.absoluteString else { return }
        guard UrlUtil.canUseCredential(entryOrigin: entry.origin, pageUrl: curUrl) else {
            toast("This password belongs to a different site")
            return
        }
        guard let pass = Core.vault.reveal(id) else { return }
        func jsArg(_ v: String) -> String {
            guard let d = try? JSONSerialization.data(withJSONObject: [v]), let s = String(data: d, encoding: .utf8) else { return "''" }
            return String(s.dropFirst().dropLast())
        }
        wv.evaluateJavaScript("window.\(PageBridge.apiName)&&\(PageBridge.apiName).fill(\(jsArg(entry.username)),\(jsArg(pass)))", completionHandler: nil)
        Core.vault.touch(id)
    }

    private func showKeyPopover() {
        guard let tab = active else { return }
        let items = Core.vault.forOrigin(tab.url)
        let pop = NSPopover()
        pop.behavior = .transient
        let vc = NSViewController()
        let stack = NSStackView()
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 6
        stack.edgeInsets = NSEdgeInsets(top: 10, left: 10, bottom: 10, right: 10)
        for acc in items {
            let b = NSButton(title: acc.username.isEmpty ? "(no username)" : acc.username, target: self, action: #selector(pickKeyItem(_:)))
            b.bezelStyle = .inline
            b.identifier = NSUserInterfaceItemIdentifier(acc.id)
            stack.addArrangedSubview(b)
        }
        let m = NSButton(title: "Manage passwords…", target: self, action: #selector(openPasswordsSettings))
        m.bezelStyle = .inline
        stack.addArrangedSubview(m)
        vc.view = stack
        pop.contentViewController = vc
        keyPopover = pop
        pop.show(relativeTo: keyButton.bounds, of: keyButton, preferredEdge: .maxY)
    }

    @objc private func pickKeyItem(_ sender: NSButton) {
        keyPopover?.performClose(nil)
        if let id = sender.identifier?.rawValue, let tab = active { fillCredential(tab: tab, id: id) }
    }

    @objc private func openPasswordsSettings() {
        keyPopover?.performClose(nil)
        openInternal("settings.html#passwords")
    }

    private func offerSavePassword(source: String, user: String, pass: String) {
        guard !isPrivate, Core.settings.offerToSavePasswords, !pass.isEmpty, pass.count <= 512, user.count <= 256,
              let origin = UrlUtil.origin(source), let host = UrlUtil.host(source),
              origin.hasPrefix("https://") || host == "localhost" || host == "127.0.0.1",
              !Core.settings.neverSave.contains(origin) else { return }
        let existing = Core.vault.find(origin: origin, username: user)
        if let existing, Core.vault.reveal(existing.id) == pass { return }

        pendingSavePw = (origin, user, pass, existing != nil)
        let pop = NSPopover()
        pop.behavior = .applicationDefined
        let vc = NSViewController()
        let root = NSVisualEffectView(frame: NSRect(x: 0, y: 0, width: 320, height: 170))
        root.material = .popover
        root.state = .active
        let stack = NSStackView()
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 8
        stack.edgeInsets = NSEdgeInsets(top: 12, left: 12, bottom: 12, right: 12)
        let title = NSTextField(labelWithString: existing != nil ? "Update saved password for \(host)?" : "Save password for \(host)?")
        title.font = .systemFont(ofSize: 13, weight: .semibold)
        let userField = NSTextField(string: user)
        userField.placeholderString = "Username or email"
        let passField = NSSecureTextField(string: pass)
        passField.isEditable = false
        let acts = NSStackView()
        acts.orientation = .horizontal
        let saveB = NSButton(title: existing != nil ? "Update" : "Save", target: self, action: #selector(savePendingPwAction(_:)))
        saveB.bezelStyle = .rounded
        saveB.keyEquivalent = "\r"
        let laterB = NSButton(title: "Not now", target: self, action: #selector(dismissPendingPwAction))
        laterB.bezelStyle = .rounded
        let neverB = NSButton(title: "Never", target: self, action: #selector(neverPendingPwAction))
        neverB.bezelStyle = .inline
        acts.addArrangedSubview(neverB); acts.addArrangedSubview(laterB); acts.addArrangedSubview(saveB)
        stack.addArrangedSubview(title); stack.addArrangedSubview(userField); stack.addArrangedSubview(passField); stack.addArrangedSubview(acts)
        stack.translatesAutoresizingMaskIntoConstraints = false
        root.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: root.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: root.trailingAnchor),
            stack.topAnchor.constraint(equalTo: root.topAnchor),
            stack.bottomAnchor.constraint(equalTo: root.bottomAnchor),
            userField.widthAnchor.constraint(equalToConstant: 280),
            passField.widthAnchor.constraint(equalToConstant: 280),
        ])
        pendingUserField = userField
        vc.view = root
        pop.contentViewController = vc
        savePwPopover = pop
        let anchor = keyButton.isHidden ? starButton! : keyButton!
        pop.show(relativeTo: anchor.bounds, of: anchor, preferredEdge: .maxY)
    }

    @objc private func savePendingPwAction(_ sender: NSButton) {
        if let p = pendingSavePw {
            let u = pendingUserField?.stringValue.trimmingCharacters(in: .whitespaces) ?? p.user
            Core.vault.upsert(origin: p.origin, username: u, password: p.pass)
            updateV32Chrome()
            toast(p.isUpdate ? "Password updated" : "Password saved securely in Drift Vault")
        }
        pendingUserField = nil
        pendingSavePw = nil
        savePwPopover?.performClose(nil)
    }

    @objc private func dismissPendingPwAction() {
        pendingUserField = nil
        pendingSavePw = nil
        savePwPopover?.performClose(nil)
    }

    @objc private func neverPendingPwAction() {
        if let p = pendingSavePw, !Core.settings.neverSave.contains(p.origin) {
            Core.settings.neverSave.append(p.origin)
            Core.saveSettings()
            toast("Drift won't offer to save passwords here")
        }
        pendingUserField = nil
        pendingSavePw = nil
        savePwPopover?.performClose(nil)
    }

    // MARK: - Website as App & Password CSV Import

    func installCurrentSiteAsApp() {
        guard let t = active, !t.isInternal, t.url.lowercased().hasPrefix("http") else {
            openInternal("settings.html#apps")
            return
        }
        if let app = Core.apps.install(name: t.displayTitle, url: t.url, icon: t.icon) {
            toast("Installed “\(app.name)” in ~/Applications/Drift Apps", action: "Open") {
                Core.apps.launch(app.id)
            }
        }
    }

    func importPasswordsDialog(_ done: @escaping (Int, Int) -> Void) {
        let panel = NSOpenPanel()
        panel.title = "Import passwords from Chrome/Safari CSV"
        panel.allowedContentTypes = [.commaSeparatedText]
        guard let window else { done(0, 0); return }
        panel.beginSheetModal(for: window) { r in
            guard r == .OK, let url = panel.url, let text = try? String(contentsOf: url, encoding: .utf8) else {
                done(0, 0); return
            }
            var added = 0, updated = 0
            let lines = text.split(whereSeparator: \.isNewline)
            for (idx, raw) in lines.enumerated() {
                if idx == 0 && raw.lowercased().contains("password") { continue }
                let cols = raw.split(separator: ",", omittingEmptySubsequences: false).map { String($0).trimmingCharacters(in: CharacterSet(charactersIn: "\" ")) }
                guard cols.count >= 4 else { continue }
                let site = cols[1], user = cols[2], pass = cols[3]
                guard let origin = UrlUtil.origin(site), !pass.isEmpty else { continue }
                let existed = Core.vault.find(origin: origin, username: user) != nil
                Core.vault.upsert(origin: origin, username: user, password: pass)
                if existed { updated += 1 } else { added += 1 }
            }
            done(added, updated)
        }
    }
}
