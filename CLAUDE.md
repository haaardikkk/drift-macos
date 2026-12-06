# Drift for macOS: build, install, test, make the DMG

You are Claude, helping someone build Drift (a web browser) on their Mac. The owner of the project
(Hardik, on Windows) sent this folder to a friend with a Mac. The goal is a working `.dmg` installer
that the friend sends back, so it can be offered for download on the Drift website.

Do these steps in order, explain briefly what you're doing, and fix problems yourself where you can.

## What's here

| Path | What it is |
|---|---|
| `DriftMac/` | The Mac app: Swift, AppKit for the window, WebKit (Safari's engine) for pages. `Package.swift` is a Swift Package. |
| `DriftMac/build-mac.sh` | Builds `Drift.app` for Apple silicon + Intel, signs it ad hoc, makes the `.dmg`. |
| `DriftMac/Sources/Drift/` | The source. `Glass.swift` adds Liquid Glass on macOS 26 Tahoe. |
| `Drift/web/` | The app's own pages (new tab, settings, docs), shared with the Windows version. Don't edit these unless a page is broken on Mac. |
| `Drift/Assets/logo.png` | The app icon. |
| `Drift/Drift.csproj` | Only used to read the version number. |

## 1. Check the Mac

- macOS 13 or newer: `sw_vers`
- Xcode installed and set up: `xcode-select -p` and `swift --version`.
  If Xcode is missing, ask the person to install it from the App Store and open it once.
  If only the command line tools are set: `sudo xcode-select -s /Applications/Xcode.app` (they type their password).
- Xcode 26 (Swift 6.2) is best: it turns on Liquid Glass. Older Xcode still builds; the app just uses the older frosted look.

## 2. Build

From this folder (the one with this file in it):

```bash
bash DriftMac/build-mac.sh 2>&1 | tee build.log
```

The first build takes a few minutes. When it works, `Drift-<version>-mac.dmg` appears **in this folder**, next to `START-HERE.txt`.

### If the build fails

Read `build.log`, fix the Swift code in `DriftMac/Sources/Drift/`, and build again until it works.

- Keep fixes small and keep the behaviour the same.
- Errors about `NSGlassEffectView`, `inactiveSchedulingPolicy` or `writingToolsBehavior` mean the Xcode/SDK is older than
  that API. Those lines are already behind `#if compiler(...)` and `#available(...)`. If one still fails, wrap it the same
  way instead of deleting the feature.
- Don't add third-party packages. Don't change the bundle identifier in `DriftMac/Resources/Info.plist`.
- Write down every file you changed and why in a new file `CHANGES-ON-MAC.txt` in this folder.

## 3. Install and test

```bash
INSTALL=1 bash DriftMac/build-mac.sh
open /Applications/Drift.app
```

`INSTALL=1` copies the app to /Applications and removes the download quarantine on this Mac, so it opens without
the "can't be checked" warning. Then ask the person to try these and tell you what they see:

1. A new tab opens with a wallpaper, a search box and the time.
2. Typing `apple.com` in the address field and pressing Return loads the site.
3. ⌘T opens a tab, ⌘W closes it, ⇧⌘T brings it back.
4. Settings (⌘,) opens and its pages switch.
5. A YouTube video plays, and keeps playing in a background tab.
6. On macOS 26: the sidebar sits on a rounded pane of glass.

Take screenshots of the new tab page, a website and Settings (⇧⌘4, then Space, then click the window). Save them in this folder.

If something is broken, fix it, rebuild with `INSTALL=1`, and test again.

## 4. Send it back

Make a zip of what Hardik needs and tell the person to send it to him:

```bash
zip -r Drift-mac-result.zip Drift-*-mac.dmg CHANGES-ON-MAC.txt build.log *.png 2>/dev/null
```

The `.dmg` is the file that goes on the website. If the code was changed, `CHANGES-ON-MAC.txt` lets Hardik copy the
fixes into his copy too, so also include the changed `.swift` files:

```bash
zip -r Drift-mac-result.zip DriftMac/Sources
```

## Good to know

- The app is signed ad hoc, not with an Apple Developer ID. People who download the `.dmg` from the website will see
  "Apple could not verify…" the first time, and open it from System Settings → Privacy & Security → Open Anyway.
  That's expected. Notarizing needs a paid Apple Developer account and isn't part of this job.
- Nothing in the build sends data anywhere. Don't sign in to anything for the build.
