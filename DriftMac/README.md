# Drift for Mac

A native macOS version of Drift: AppKit for the window and Safari's WebKit engine for pages. It reuses the
Windows app's own pages (`../Drift/web`: new tab, settings, docs) unchanged. A small bridge gives them the
same `window.chrome.webview` API they use on Windows.

Needs macOS 13 Ventura or later. Runs natively on Apple silicon and Intel.

## Build

The app can only be built on a Mac with Xcode (Xcode 26 adds Liquid Glass on macOS 26 Tahoe; older Xcode
still builds it, without the glass). From the unzipped Drift-macOS folder:

```bash
bash DriftMac/build-mac.sh              # → Drift-<version>-mac.dmg next to START-HERE.txt
INSTALL=1 bash DriftMac/build-mac.sh    # same, and installs it to /Applications to try
```

## Opening the unsigned build

The build is ad-hoc signed, not signed with an Apple Developer ID. The first time you open it,
macOS says it can't check the app. Do this once:

1. Open the `.dmg` and drag Drift to Applications.
2. Try to open Drift once. Then go to **System Settings → Privacy & Security** and click **Open Anyway**.

To ship it without that step, sign and notarize it with a Developer ID ($99/year): set `SIGN_IDENTITY`
when running `build-mac.sh`, then run `xcrun notarytool submit` on the `.dmg`.

## What's in it

| Feature | Mac |
|---|---|
| Side tabs, new tab page, wallpapers, settings, docs | ✅ |
| Tabs nap after a few idle minutes (not while playing sound or video) | ✅ |
| Session restore, reopen closed tab (⇧⌘T), private windows (⇧⌘N) | ✅ |
| Ad and tracker blocking (built-in list plus EasyList, EasyPrivacy and Peter Lowe's list) | ✅ |
| HTTPS-only with the same warning page | ✅ |
| Bookmarks: import from Chrome, Edge, Brave, Arc, Vivaldi, Opera, Firefox, Safari¹, HTML | ✅ |
| History, search suggestions, search shortcuts ("yt lo-fi") | ✅ |
| Per-site zoom and custom CSS, find on page, downloads, default browser | ✅ |
| Top tabs, spaces, groups, split view, floating video, reading mode, video finder | later |
| Saved passwords (planned with the macOS Keychain), Chrome extensions | later |

¹ macOS keeps Safari's bookmarks private. Either give Drift Full Disk Access, or export them from Safari and
import the HTML file.

## Files

- `Sources/Drift/App.swift`: app start-up and the menu bar
- `BrowserWindow.swift`: the window, tabs, navigation rules and page dialogs
- `Tab.swift`: one tab's web view, sleep and wake
- `Bridge.swift`: the `drift://` pages and the message bridge (only Drift's own pages can use it)
- `Internal.swift`: the commands those pages send (same as `MainWindow.Internal.cs` on Windows)
- `Store.swift`: settings, bookmarks, history and per-site settings, stored in `~/Library/Application Support/Drift`
- `Services.swift`: ad blocking, search suggestions, site icons and downloads
- `Importers.swift`: bookmark import
