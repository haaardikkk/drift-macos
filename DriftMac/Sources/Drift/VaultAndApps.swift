import AppKit
import CryptoKit
import Foundation
import LocalAuthentication
import Security

// MARK: - Password Vault (CryptoKit AES-GCM + macOS Keychain + LocalAuthentication)

struct PasswordEntry: Codable {
    var id = UUID().uuidString.replacingOccurrences(of: "-", with: "").lowercased()
    var origin = ""
    var username = ""
    var nonce = ""
    var cipher = ""
    var created = Date()
    var lastUsed = Date()
}

@MainActor
final class VaultStore {
    private(set) var items: [PasswordEntry] = []
    private static let keyService = "com.drift.browser.vault"
    private static let keyAccount = "master-key-v1"
    private static let keyBackupURL = Paths.data.appendingPathComponent(".vault.key")

    func load() {
        items = JSONFile.load([PasswordEntry].self, Paths.vault) ?? []
    }

    func save() {
        JSONFile.save(items, Paths.vault)
    }

    func forOrigin(_ urlString: String?) -> [PasswordEntry] {
        guard let urlString, let origin = UrlUtil.origin(urlString) else { return [] }
        return items.filter { UrlUtil.canUseCredential(entryOrigin: $0.origin, pageUrl: urlString) }
            .sorted { $0.lastUsed > $1.lastUsed }
            .ifEmpty(fallback: items.filter { $0.origin == origin })
    }

    func find(origin: String, username: String) -> PasswordEntry? {
        items.first { $0.origin.caseInsensitiveCompare(origin) == .orderedSame && $0.username == username }
    }

    func get(_ id: String) -> PasswordEntry? {
        items.first { $0.id == id }
    }

    func upsert(origin: String, username: String, password: String) {
        guard let sealed = seal(password) else { return }
        if let idx = items.firstIndex(where: { $0.origin.caseInsensitiveCompare(origin) == .orderedSame && $0.username == username }) {
            items[idx].nonce = sealed.nonce
            items[idx].cipher = sealed.cipher
            items[idx].lastUsed = Date()
        } else {
            items.append(PasswordEntry(origin: origin, username: username, nonce: sealed.nonce, cipher: sealed.cipher))
        }
        save()
    }

    func reveal(_ id: String) -> String? {
        guard let item = get(id) else { return nil }
        return open(nonceB64: item.nonce, cipherB64: item.cipher)
    }

    func touch(_ id: String) {
        guard let idx = items.firstIndex(where: { $0.id == id }) else { return }
        items[idx].lastUsed = Date()
        save()
    }

    func remove(_ id: String) {
        items.removeAll { $0.id == id }
        save()
    }

    @discardableResult
    func update(id: String, origin: String?, username: String, password: String?) -> Bool {
        guard let idx = items.firstIndex(where: { $0.id == id }) else { return false }
        if let origin, !origin.isEmpty, let validOrigin = UrlUtil.origin(origin) {
            items[idx].origin = validOrigin
        }
        items[idx].username = username
        if let password, !password.isEmpty {
            guard let sealed = seal(password) else { return false }
            items[idx].nonce = sealed.nonce
            items[idx].cipher = sealed.cipher
        }
        items[idx].lastUsed = Date()
        save()
        return true
    }

    /// Prompts for Touch ID or Mac login password before revealing or copying a password in Settings.
    nonisolated static func authenticate(reason: String) async -> Bool {
        let ctx = LAContext()
        var err: NSError?
        guard ctx.canEvaluatePolicy(.deviceOwnerAuthentication, error: &err) else { return true }
        return await withCheckedContinuation { cont in
            ctx.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: reason) { ok, _ in
                cont.resume(returning: ok)
            }
        }
    }

    static func strongPassword() -> String {
        let lower = Array("abcdefghijkmnopqrstuvwxyz")
        let upper = Array("ABCDEFGHJKLMNPQRSTUVWXYZ")
        let digits = Array("23456789")
        let symbols = Array("-_.!@#$%")
        let all = lower + upper + digits + symbols
        func rand(_ n: Int) -> Int {
            var v: UInt32 = 0
            _ = SecRandomCopyBytes(kSecRandomDefault, MemoryLayout<UInt32>.size, &v)
            return Int(v) % max(1, n)
        }
        var out: [Character] = [
            lower[rand(lower.count)],
            upper[rand(upper.count)],
            digits[rand(digits.count)],
            symbols[rand(symbols.count)],
        ]
        while out.count < 20 { out.append(all[rand(all.count)]) }
        for i in stride(from: out.count - 1, through: 1, by: -1) {
            out.swapAt(i, rand(i + 1))
        }
        return String(out)
    }

    // MARK: CryptoKit + Keychain

    private func masterKey() -> SymmetricKey? {
        if let raw = Self.readKeychainKey() { return SymmetricKey(data: raw) }
        if let raw = try? Data(contentsOf: Self.keyBackupURL), raw.count == 32 {
            return SymmetricKey(data: raw)
        }
        var raw = Data(count: 32)
        let rc = raw.withUnsafeMutableBytes { SecRandomCopyBytes(kSecRandomDefault, 32, $0.baseAddress!) }
        guard rc == errSecSuccess else { return nil }
        if !Self.writeKeychainKey(raw) {
            try? raw.write(to: Self.keyBackupURL, options: .atomic)
            try? FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: Self.keyBackupURL.path)
        }
        return SymmetricKey(data: raw)
    }

    private func seal(_ plain: String) -> (nonce: String, cipher: String)? {
        guard let key = masterKey(), let data = plain.data(using: .utf8),
              let box = try? AES.GCM.seal(data, using: key) else { return nil }
        let nonce = Data(box.nonce).base64EncodedString()
        let combined = (box.ciphertext + box.tag).base64EncodedString()
        return (nonce, combined)
    }

    private func open(nonceB64: String, cipherB64: String) -> String? {
        guard let key = masterKey(),
              let nonceData = Data(base64Encoded: nonceB64),
              let combined = Data(base64Encoded: cipherB64),
              combined.count > 16,
              let nonce = try? AES.GCM.Nonce(data: nonceData) else { return nil }
        let ct = combined.dropLast(16)
        let tag = combined.suffix(16)
        guard let sealed = try? AES.GCM.SealedBox(nonce: nonce, ciphertext: ct, tag: tag),
              let plain = try? AES.GCM.open(sealed, using: key) else { return nil }
        return String(data: plain, encoding: .utf8)
    }

    private static func readKeychainKey() -> Data? {
        let q: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keyService,
            kSecAttrAccount as String: keyAccount,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne,
        ]
        var item: AnyObject?
        let status = SecItemCopyMatching(q as CFDictionary, &item)
        guard status == errSecSuccess, let data = item as? Data, data.count == 32 else { return nil }
        return data
    }

    private static func writeKeychainKey(_ data: Data) -> Bool {
        let q: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keyService,
            kSecAttrAccount as String: keyAccount,
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly,
        ]
        SecItemDelete([kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: keyService, kSecAttrAccount as String: keyAccount] as CFDictionary)
        return SecItemAdd(q as CFDictionary, nil) == errSecSuccess
    }
}

private extension Array {
    func ifEmpty(fallback: @autoclosure () -> [Element]) -> [Element] {
        isEmpty ? fallback() : self
    }
}

// MARK: - Installed Web Apps (~/Applications/Drift Apps/<Name>.app)

struct InstalledWebApp: Codable {
    var id = UUID().uuidString.replacingOccurrences(of: "-", with: "").prefix(12).lowercased()
    var name = ""
    var url = ""
    var bundlePath = ""
    var created = Date()
}

@MainActor
final class WebAppStore {
    private(set) var items: [InstalledWebApp] = []
    static let launchNotification = Notification.Name("com.drift.browser.launchApp")

    private static var appsFolder: URL {
        let userApps = FileManager.default.urls(for: .applicationDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Applications")
        let dir = userApps.appendingPathComponent("Drift Apps", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    func load() {
        items = JSONFile.load([InstalledWebApp].self, Paths.apps) ?? []
    }

    func save() {
        JSONFile.save(items, Paths.apps)
    }

    func get(_ id: String) -> InstalledWebApp? {
        items.first { $0.id == id }
    }

    static func isValidId(_ id: String) -> Bool {
        !id.isEmpty && id.count <= 32 && id.allSatisfy { $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "-" || $0 == "_") }
    }

    @discardableResult
    func install(name rawName: String, url rawUrl: String, icon: NSImage? = nil) -> InstalledWebApp? {
        guard let parsed = URL(string: rawUrl.trimmingCharacters(in: .whitespacesAndNewlines)),
              let scheme = parsed.scheme?.lowercased(), scheme == "http" || scheme == "https",
              let host = parsed.host else { return nil }

        let title = rawName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? host : String(rawName.trimmingCharacters(in: .whitespacesAndNewlines).prefix(60))
        let safeFile = title.map { c -> Character in
            (c == "/" || c == ":" || c == "\\") ? "-" : c
        }
        let cleanTitle = String(safeFile).trimmingCharacters(in: .whitespacesAndNewlines)
        let finalName = cleanTitle.isEmpty ? "Drift App" : cleanTitle

        if let existing = items.first(where: { $0.url.caseInsensitiveCompare(parsed.absoluteString) == .orderedSame }) {
            return existing
        }

        var app = InstalledWebApp()
        app.name = finalName
        app.url = parsed.absoluteString

        let bundleURL = Self.appsFolder.appendingPathComponent("\(finalName).app", isDirectory: true)
        let contents = bundleURL.appendingPathComponent("Contents", isDirectory: true)
        let macOSDir = contents.appendingPathComponent("MacOS", isDirectory: true)
        let resDir = contents.appendingPathComponent("Resources", isDirectory: true)
        try? FileManager.default.createDirectory(at: macOSDir, withIntermediateDirectories: true)
        try? FileManager.default.createDirectory(at: resDir, withIntermediateDirectories: true)

        let exeName = "launch"
        let exeURL = macOSDir.appendingPathComponent(exeName)
        let launcher = """
        #!/bin/sh
        exec open -b io.github.driftbrowser.mac -n --args "--app=\(app.id)"
        """
        try? launcher.write(to: exeURL, atomically: true, encoding: .utf8)
        try? FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: exeURL.path)

        let plist: [String: Any] = [
            "CFBundleExecutable": exeName,
            "CFBundleIdentifier": "com.drift.webapp.\(app.id)",
            "CFBundleName": finalName,
            "CFBundleDisplayName": finalName,
            "CFBundlePackageType": "APPL",
            "CFBundleVersion": "3.2.0",
            "CFBundleShortVersionString": "3.2.0",
            "CFBundleIconFile": "AppIcon",
            "NSHighResolutionCapable": true,
        ]
        if let data = try? PropertyListSerialization.data(fromPropertyList: plist, format: .xml, options: 0) {
            try? data.write(to: contents.appendingPathComponent("Info.plist"), options: .atomic)
        }

        if let icns = Self.buildICNS(from: icon ?? Favicons.image(host.lowercased())) {
            try? icns.write(to: resDir.appendingPathComponent("AppIcon.icns"), options: .atomic)
        }

        app.bundlePath = bundleURL.path
        items.insert(app, at: 0)
        save()
        return app
    }

    func uninstall(_ id: String) {
        if let app = items.first(where: { $0.id == id }), !app.bundlePath.isEmpty {
            try? FileManager.default.removeItem(atPath: app.bundlePath)
        }
        items.removeAll { $0.id == id }
        save()
    }

    func launch(_ id: String) {
        guard let app = get(id) else { return }
        if let existing = Browser.windows.first(where: { $0.appInfo?.id == app.id }) {
            existing.window?.makeKeyAndOrderFront(nil)
            return
        }
        let win = BrowserWindow(app: app)
        Browser.windows.append(win)
        win.showWindow(nil)
    }

    private static func buildICNS(from image: NSImage?) -> Data? {
        guard let image else { return nil }
        guard let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 256, pixelsHigh: 256, bitsPerSample: 8, samplesPerPixel: 4,
                                         hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0) else { return nil }
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        image.draw(in: NSRect(x: 0, y: 0, width: 256, height: 256), from: .zero, operation: .copy, fraction: 1)
        NSGraphicsContext.restoreGraphicsState()
        guard let png = rep.representation(using: .png, properties: [:]) else { return nil }

        // 'ic08' stores 256x256 PNG payload directly inside an Apple .icns container.
        let chunkLen = UInt32(8 + png.count).bigEndian
        let totalLen = UInt32(8 + 8 + png.count).bigEndian
        var out = Data("icns".utf8)
        withUnsafeBytes(of: totalLen) { out.append(contentsOf: $0) }
        out.append(contentsOf: "ic08".utf8)
        withUnsafeBytes(of: chunkLen) { out.append(contentsOf: $0) }
        out.append(png)
        return out
    }
}
