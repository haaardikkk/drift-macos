// Drift documentation. One source for the Help & docs page in Settings and docs.html on the website.
// Each page: id, title, summary (one line, used in search and cards), body (HTML).
(function () {
  const k = (s) => s.split('+').map((x) => `<kbd>${x.trim()}</kbd>`).join('<span class="plus">+</span>');

  const SHORTCUTS = [
    ['Tabs', [
      ['Ctrl+T', 'New tab'], ['Ctrl+W', 'Close tab'], ['Ctrl+Shift+T', 'Reopen the last closed tab'],
      ['Ctrl+Tab', 'Next tab'], ['Ctrl+Shift+Tab', 'Previous tab'], ['Ctrl+1 … 8', 'Go to tab 1 to 8'], ['Ctrl+9', 'Go to the last tab'],
      ['Ctrl+Shift+A', 'See all tabs'], ['Ctrl+Shift+G', 'Put this tab in a group'], ['Ctrl+Shift+L', 'Tabs on the side or on top'],
      ['Ctrl+\\', 'Fold or unfold the sidebar'], ['Drag edge', 'Resize the vertical sidebar (double-click to reset)'],
    ]],
    ['Windows & spaces', [
      ['Ctrl+Shift+N', 'New private window'], ['Ctrl+Alt+1 … 9', 'Switch to space 1 to 9'], ['Ctrl+Alt+N', 'Split view'], ['F11', 'Enter or exit fullscreen'],
    ]],
    ['Pages', [
      ['Ctrl+L', 'Address and command bar'], ['Ctrl+K', 'Address and command bar'], ['Ctrl+R', 'Reload'], ['F5', 'Reload'],
      ['Alt+←', 'Back'], ['Alt+→', 'Forward'], ['Ctrl+D', 'Bookmark this page'], ['Ctrl+J', 'Downloads pop-up & manager'],
      ['Ctrl++', 'Zoom in'], ['Ctrl+−', 'Zoom out'], ['Ctrl+0', 'Reset zoom'],
      ['Ctrl+P', 'Print'], ['F9', 'Reading mode'], ['F12 / Ctrl+Shift+I', 'Custom inspect drawer'],
    ]],
    ['Tools', [
      ['Ctrl+Shift+P', 'Float the video'], ['Ctrl+Shift+S', 'Capture the whole page'], ['Ctrl+Shift+H', 'Hide something on this page'],
      ['F1', 'Help & docs'], ['Ctrl+,', 'Settings'], ['Ctrl+Shift+Del', 'Clear browsing data'], ['Esc', 'Close the overview, peek or full screen'],
    ]],
  ];

  const shortcutTables = SHORTCUTS.map(([group, rows]) =>
    `<h3>${group}</h3><table class="keys"><tbody>${rows.map(([key, what]) => `<tr><td>${k(key)}</td><td>${what}</td></tr>`).join('')}</tbody></table>`).join('');

  window.DRIFT_DOCS = [
    {
      title: 'Getting started',
      pages: [
        {
          id: 'welcome', title: 'Welcome to Drift', summary: 'What Drift 3.7 is and what it needs on Windows and macOS.',
          body: `
<p>Drift 3.7 is a small, quiet web browser for <b>Windows</b> and <b>macOS</b>. It blocks ads and trackers out of the box, lets idle tabs nap to save memory, handles multi-gigabyte (10 GB+) downloads with 4× resumable boost and link copying, opens third-party Google/Apple/Microsoft logins in a clean separate sign-in window, gives you Brave-inspired bookmark folders and full password detail inspection, and keeps everything encrypted locally with zero telemetry.</p>
<p>On Windows, Drift uses Microsoft's WebView2 engine; on macOS, it pairs Apple's WebKit engine with a native Swift &amp; Liquid Glass interface.</p>
<h3>What you need</h3>
<ul>
  <li><b>Windows:</b> Windows 10 (version 19041 or later) or Windows 11 (64-bit). Available via <b>DriftSetup.exe</b> or the <b>Microsoft Store</b>.</li>
  <li><b>macOS:</b> macOS 13 Ventura or newer (Universal build for Apple Silicon M-series and Intel Macs) via <b>Drift-3.7.0-mac.dmg</b>.</li>
</ul>
<h3>Your first five minutes</h3>
<ol>
  <li>Install Drift from <b>DriftSetup.exe</b>, the <b>Microsoft Store</b>, or <b>Drift-3.7.0-mac.dmg</b>.</li>
  <li>The Obsidian &amp; Ember setup wizard walks you through your name, theme, wallpaper, search engine and privacy choices, and offers to import your bookmarks and passwords.</li>
  <li>Press ${k('Ctrl+L')} (or ${k('⌘+L')} on Mac) to navigate, drag the vertical sidebar edge to resize it, or click any saved bookmark/password in Settings to organize or inspect details.</li>
</ol>
<div class="note">Everything Drift keeps stays locally on your own computer: <code>%LocalAppData%\\Drift</code> on Windows (and encrypted in CryptoKit + Keychain on Mac). Nothing is uploaded.</div>`,
        },
        {
          id: 'install', title: 'Install, update and uninstall', summary: 'Windows installer, Microsoft Store, macOS DMG and updates.',
          body: `
<h3>Installing on Windows</h3>
<ul>
  <li><b>Microsoft Store:</b> Install directly from the <a href="https://apps.microsoft.com/detail/9p3c83rkqr09" target="_blank" rel="noopener">Microsoft Store listing</a> for Microsoft-signed installation, automatic Store updates, and zero SmartScreen prompt.</li>
  <li><b>Standalone Installer:</b> Run <b>DriftSetup.exe</b>. Drift installs to <code>%LocalAppData%\\Programs\\Drift</code> for your Windows account without needing administrator rights.</li>
</ul>
<div class="note"><b>"Windows protected your PC"?</b> Standalone builds from independent developers can show SmartScreen until reputation builds. Prefer zero prompts? Install from the <b>Microsoft Store</b>, or verify <code>Get-FileHash .\\DriftSetup.exe</code> against the SHA-256 on the home page.</div>
<h3>Installing on macOS</h3>
<p>Open <b>Drift-3.7.0-mac.dmg</b> and drag <b>Drift</b> into <b>Applications</b>. Drift ships as a Universal binary for both Apple Silicon and Intel Macs.</p>
<h3>Updating</h3>
<p>The standalone Windows installer checks <code>driftbrowser.github.io/update.json</code> quietly, verifies the SHA-256 hash, and installs on close (or immediately from <b>Settings → About Drift</b>). The Microsoft Store version updates automatically through the Store.</p>
<h3>Uninstalling</h3>
<p>On Windows, uninstall from <b>Settings → Apps → Installed apps → Drift</b>. On macOS, drag Drift from Applications to the Trash.</p>`,
        },
        {
          id: 'import', title: 'Bring your bookmarks and passwords', summary: 'Import from Chrome, Edge, Brave, Vivaldi, Opera, Arc or a file.',
          body: `
<h3>Bookmarks</h3>
<p>Go to <b>Settings → Bookmarks → Import</b>. Drift finds the browsers on this PC and lists each profile:</p>
<ul><li>Google Chrome, Microsoft Edge, Brave, Vivaldi, Opera, Opera GX and Arc</li><li>Any bookmarks <b>HTML file</b> exported from another browser (including Firefox and Safari)</li></ul>
<p>Importing twice never makes duplicates: bookmarks you already have are skipped.</p>
<h3>Passwords</h3>
<ol>
  <li>In your old browser, export your passwords to a <b>CSV file</b> (in Chrome: <i>Settings → Passwords → Export passwords</i>).</li>
  <li>In Drift, go to <b>Settings → Passwords → Import</b> and choose that file.</li>
  <li>When the import is done, Drift offers to <b>delete the CSV</b>. Say yes: that file holds your passwords in plain text.</li>
</ol>`,
        },
      ],
    },
    {
      title: 'Browsing',
      pages: [
        {
          id: 'tabs', title: 'Tabs', summary: 'Side or top tabs, pinning, reopening, muting and moving tabs.',
          body: `
<p>Tabs live down the left side by default. Drag the divider edge between the sidebar and the page to resize your vertical sidebar to any comfortable width (double-click the edge to reset). Prefer tabs across the top? Press ${k('Ctrl+Shift+L')} or choose in <b>Settings → Tabs → Layout</b>. The sidebar can also sit on the right.</p>
<ul>
  <li><b>New tab:</b> ${k('Ctrl+T')}, or the <b>+</b> button after your last tab.</li>
  <li><b>Close:</b> ${k('Ctrl+W')}, middle-click the tab, or its <b>×</b>. Closed one by mistake? ${k('Ctrl+Shift+T')} brings it back.</li>
  <li><b>Pin</b> a tab to keep it at the top of the space as a small icon. Pinned tabs come back every time Drift opens.</li>
  <li><b>Move</b> a tab by dragging it. Drag onto the pinned area to pin it.</li>
  <li><b>Mute</b> a noisy tab with the speaker icon that appears on it.</li>
  <li><b>All tabs</b> at a glance with live previews: ${k('Ctrl+Shift+A')}.</li>
</ul>
<p>Right-click a tab for more: pin, open in split view, duplicate, copy link, put to sleep now, add to a group, move to another space, or close.</p>
<h3>Making tabs behave your way</h3>
<p>In <b>Settings → Tabs</b>:</p>
<ul>
  <li><b>After closing a tab</b>, go to the tab to its left, the next one, or the one you used before.</li>
  <li><b>New tabs go</b> next to the current tab or at the end.</li>
  <li><b>Ctrl+Tab goes through tabs</b> in order, or by recent use: ${k('Ctrl+Tab')} jumps back to the tab you were just on, and pressing it again quickly goes further back.</li>
</ul>
<p>The tab you're on has a border in your accent colour. Its glow can be <b>Off</b>, <b>Subtle</b> or <b>Strong</b> in <b>Settings → Appearance → Toolbar</b>.</p>`,
        },
        {
          id: 'naps', title: 'Tab naps', summary: 'How tabs sleep to save memory, and wake exactly where you left them.',
          body: `
<p>A tab you haven't looked at for a few minutes takes a nap: Drift saves its place (the address, its back and forward history, where you had scrolled, and text you were typing in forms) and then frees the memory it was using.</p>
<p>Click a napping tab and it wakes up where you left it. Napping tabs show a soft "asleep" status in the tab list.</p>
<ul>
  <li>Change how long tabs wait before napping in <b>Settings → Tabs → Tabs nap after</b> (1 to 60 minutes).</li>
  <li><b>Keep these sites awake</b> (Settings → Tabs): add music, chat or dashboard sites, and their tabs never nap or close on their own.</li>
  <li><b>Close tabs you haven't used for</b> 12 hours, a day or a week, or never. Pinned tabs are never closed, and ${k('Ctrl+Shift+T')} brings one back.</li>
  <li>The tab you're looking at, and the one beside it in split view, never nap.</li>
  <li>Want to free memory right now? Right-click a tab → <b>Put to sleep now</b>, or run <i>sleep the other tabs</i> from the command bar.</li>
</ul>
<div class="note">Tabs in a private window never nap, because a napping private tab would lose its sign-in.</div>`,
        },
        {
          id: 'spaces', title: 'Spaces and tab groups', summary: 'Keep work, home and projects apart; fold related tabs into groups.',
          body: `
<h3>Spaces</h3>
<p>A space is a separate set of tabs with its own colour, for example <i>Work</i>, <i>Home</i> and <i>Uni</i>. Switch with the coloured dots at the bottom of the sidebar or ${k('Ctrl+Alt+1')} to ${k('Ctrl+Alt+9')}. Each space remembers its own tabs and pins.</p>
<h3>Tab groups</h3>
<p>Press ${k('Ctrl+Shift+G')} (or right-click a tab → <b>Add to group</b>) to start a group. Give it a name and colour; click the group header to fold it away and unfold it again.</p>
<p>With tabs across the top, groups sit as coloured chips right after the reload button, so the tab strip stays clean. Click a chip to see its tabs and jump to one, fold the group, open a new tab in it, rename or recolour it, ungroup it, or close it.</p>`,
        },
        {
          id: 'command', title: 'Address and command bar', summary: 'One box for addresses, searches, site shortcuts and commands.',
          body: `
<p>Press ${k('Ctrl+L')} or ${k('Ctrl+K')}, or click the address. As you type, Drift suggests open tabs, bookmarks, history, search suggestions and commands.</p>
<ul>
  <li><b>Search:</b> type anything that isn't an address and press Enter.</li>
  <li><b>Site shortcuts:</b> type a keyword, a space, then your search. <i>yt cats</i> searches YouTube, <i>w Rome</i> searches Wikipedia, <i>gh drift</i> searches GitHub. Add your own in <b>Settings → Search shortcuts</b>.</li>
  <li><b>Commands:</b> type what you want to do, like <i>split view</i>, <i>reading mode</i>, <i>new private window</i>, <i>clear browsing data</i> or <i>developer tools</i>.</li>
  <li><b>Switch tab:</b> start typing an open tab's title and pick it.</li>
</ul>
<p>Search suggestions come from your search engine, so what you type is sent to it. Turn them off in <b>Settings → General → Search suggestions while typing</b>.</p>`,
        },
        {
          id: 'bookmarks', title: 'Bookmarks and the bookmarks bar', summary: 'Saving pages, folders, importing, and choosing when the bar shows.',
          body: `
<p>Press ${k('Ctrl+D')} or click the star in the address bar to bookmark a page; click it again to remove it.</p>
<h3>The bookmarks bar</h3>
<p>A slim strip of your bookmarks sits under the toolbar. Choose when it shows in <b>Settings → General → Bookmarks bar</b>:</p>
<ul><li><b>On every page</b></li><li><b>New tab only</b> (the default)</li><li><b>Off</b></li></ul>
<p>Folders show as folder chips: click one to open it, and click a sub-folder inside to go deeper (the arrow at the top goes back). <b>Open all</b> opens every link in that folder in new tabs. Bookmarks that don't fit are under the <b>»</b> button at the end of the bar. Middle-click or ${k('Ctrl')}-click a bookmark to open it in a background tab.</p>
<p>Each bookmark shows its site's own icon. For sites you haven't opened in Drift yet, Drift borrows the icon your other browser already saved, or asks the site itself; your list of bookmarks is never sent to any other service.</p>
<h3>Importing</h3>
<p>In <b>Settings → Bookmarks → Import</b>, pick a browser found on this PC (Chrome, Edge, Brave, Firefox and others) or an exported HTML file. Bookmarks come in as they are there: the same folders, sub-folders and order. Importing again brings the folders back in line with that browser.</p>
<p>Search, open and delete bookmarks in <b>Settings → Bookmarks</b>, where they are grouped by folder.</p>`,
        },
        {
          id: 'zoom', title: 'Page zoom', summary: 'Zoom in and out, see the current level, and have Drift remember it per site.',
          body: `
<p>Press ${k('Ctrl++')} and ${k('Ctrl+−')} to zoom, or hold ${k('Ctrl')} and scroll. ${k('Ctrl+0')} goes back to 100%.</p>
<p>Whenever a page isn't at 100%, a small badge such as <b>125%</b> appears in the address bar. Click it for − and + buttons and <b>Reset</b>. A short pop-up also shows the new level each time it changes.</p>
<p>Drift remembers the zoom for each site, so a site you always read at 125% opens at 125% next time. (Private windows don't remember it.)</p>`,
        },
        {
          id: 'split', title: 'Split view', summary: 'Two pages side by side in one window.',
          body: `
<p>Press ${k('Ctrl+Alt+N')} (or click the split icon at the top) to show two tabs side by side. To choose which, right-click a tab → <b>Open in split view</b>. Drag the divider between them to change the sizes, and press the same keys again to go back to one page.</p>`,
        },
        {
          id: 'reader', title: 'Reading mode', summary: 'A clean, distraction-free view of articles.',
          body: `
<p>On an article, press ${k('F9')} or click the book icon. Drift strips away menus, ads and pop-ups and shows just the text and pictures in a comfortable, easy-to-read layout. Press ${k('F9')} again to go back.</p>`,
        },
        {
          id: 'float', title: 'Floating video', summary: 'Keep a video playing in a small window above everything.',
          body: `
<p>Press ${k('Ctrl+Shift+P')} on a page with a video to float it in a small window that stays above every app, so you can keep watching while you work.</p>
<p>With <b>Settings → General → Float videos when you switch tabs</b> on, a playing video floats by itself when you switch to another tab, and goes back when you return.</p>`,
        },
        {
          id: 'videos', title: 'Video finder', summary: 'Spot the video files on a page and save them to your PC.',
          body: `
<p>While you browse, Drift quietly notices the video files a page loads. The <b>video button</b> in the toolbar, next to Extensions, shows how many it found on the current page.</p>
<ol><li>Open a page with a video and start playing it, so the page loads the file.</li>
<li>Click the video button. You'll see each video with its type, quality, length and size, biggest first.</li>
<li>Click the download arrow next to one. A bar shows the progress; click the × to stop.</li>
<li>When it's done, Drift says so. Click <b>Show</b> (or the folder button in the list) to find the file in your Downloads folder.</li></ol>
<p>Videos behind a sign-in save too: Drift sends the site its own cookies, only to that site, just as the page itself does.</p>
<h3>What it can't save</h3>
<p>Streaming sites like YouTube, Netflix, Prime Video and Hotstar don't send a video as one file. They send small, often protected pieces, so there is nothing whole to save, and the finder leaves those sites alone. Only save videos you have the right to keep.</p>
<h3>Turning it off</h3>
<p>Switch off <b>Settings → General → Video finder</b>. The button disappears and Drift stops looking for videos.</p>`,
        },
        {
          id: 'downloads', title: 'Custom downloads & 4× boost', summary: 'Live ring progress, pop-out controls, pause, resume, retry and 4-stream boost.',
          body: `
<p>Drift replaces generic browser download shelves with a custom pop-up, a live circular progress ring around the toolbar download button, and a full downloads manager (${k('Ctrl+J')} or ${k('⌘+J')}).</p>
<ul>
  <li><b>4-stream Download Boost:</b> Accelerates large files with parallel byte-range streams when supported.</li>
  <li><b>Full playback controls:</b> Pause, resume, cancel, retry, copy URL, or open the file and containing folder directly.</li>
</ul>`,
        },
        {
          id: 'inspect', title: 'Custom inspect drawer', summary: 'Inspect any element in a custom frosted-dark panel with DOM, styles and console.',
          body: `
<p>Press ${k('F12')} or ${k('Ctrl+Shift+I')} (${k('⌥+⌘+I')} on Mac) or left-click inspect mode to open Drift's own inspect drawer alongside or inside a tab. Pick elements visually, examine computed styles, and run console expressions without leaving Drift's UI.</p>`,
        },
        {
          id: 'webapps', title: 'Install any site as an app', summary: 'Run YouTube, Claude, Netflix or Figma in clean standalone windows.',
          body: `
<p>Turn frequently used sites into focused standalone windows from the toolbar or site panel. Installed apps launch cleanly without the full browser sidebar and support full Widevine DRM video playback on Netflix, Spotify and Prime Video.</p>`,
        },
        {
          id: 'capture', title: 'Capture and hide', summary: 'Full-page screenshots, and hiding annoying parts of a page.',
          body: `
<h3>Capture the whole page</h3>
<p>${k('Ctrl+Shift+S')} saves a picture of the entire page, top to bottom, not just what is on screen.</p>
<h3>Hide something on a page</h3>
<p>${k('Ctrl+Shift+H')}, then click the banner, box or sidebar you never want to see. Drift remembers it for that site. To bring things back, click the lock in the address bar and choose <b>Show the hidden items again</b>.</p>
<h3>Your own style for a site</h3>
<p>From the same site panel, choose <b>Your own style for this site…</b> to add CSS that Drift applies every time you visit.</p>`,
        },
      ],
    },
    {
      title: 'Make it yours',
      pages: [
        {
          id: 'look', title: 'Make it yours: theme, colour and frame', summary: 'Theme colours and grain, page frame and corners, accent colour and ambient glass.',
          body: `
<h3>Make it yours</h3>
<p>Click <b>✦ Make it yours</b> on a new tab, or open <b>Settings → Appearance</b>. Everything changes live as you drag.</p>
<ul>
  <li><b>Theme colour:</b> pick a preset or up to three colours on the colour wheel. The whole window is washed in them, at the <b>Intensity</b> you choose.</li>
  <li><b>Direction:</b> turn the dial to set which way the colours flow.</li>
  <li><b>Grain:</b> add a little texture: sand, film or paper.</li>
  <li><b>Layout:</b> tabs down the side or across the top, with the sidebar on the left or the right.</li>
</ul>
<h3>Page frame and corners</h3>
<p>In <b>Settings → Appearance → Page frame</b>, set the gap between the page and the window edge (0 to 16 pt) and how round the page's corners are (0 to 20 pt).</p>
<h3>Theme, accent and ambient mode</h3>
<ul>
  <li><b>Theme:</b> Dark, Light, or follow Windows, in <b>Settings → Appearance</b>.</li>
  <li><b>Accent colour:</b> nine colours. It tints the buttons, switches and highlights, and is the colour of the space you are in.</li>
  <li><b>Ambient mode:</b> the glass around the page softly takes on the colours of the site, video or wallpaper you're looking at. Turn it off to keep the window in your accent colour.</li>
</ul>`,
        },
        {
          id: 'wallpapers', title: 'New tab clock, notepad & wallpapers', summary: 'Custom clock styles, frosted notepad & clipboard, wallpapers, or your own picture.',
          body: `
<p>Click <b>✦ Wallpaper</b> or customize right on the New Tab page:</p>
<ul>
  <li><b>Clock styles:</b> Toggle 12h/24h, seconds, size, and 5 clock styles (minimal, bold, serif, mono, neon).</li>
  <li><b>Frosted Notepad &amp; Clipboard:</b> A corner glass notepad and quick-pin clipboard right on every New Tab so notes stay one shortcut away.</li>
  <li><b>Solids, Gradients &amp; Scenes:</b> Adapt cleanly to Light and Dark modes, or choose any picture on your computer.</li>
</ul>`,
        },
      ],
    },
    {
      title: 'Privacy & security',
      pages: [
        {
          id: 'private', title: 'Private windows', summary: 'Browse without leaving history, cookies or form data behind.',
          body: `
<p>Press ${k('Ctrl+Shift+N')} (or type <i>new private window</i> in the command bar) to open a private window. It has a <b>Private</b> badge at the top and its own tabs.</p>
<h3>What a private window doesn't keep</h3>
<ul>
  <li>Pages you visit are not added to your history and don't appear as suggestions or new-tab tiles.</li>
  <li>Cookies, site storage, the cache and anything typed into forms are thrown away when you close the window.</li>
  <li>Drift doesn't offer to save passwords there, doesn't remember per-site zoom, and doesn't save the window's tabs for next time.</li>
</ul>
<h3>What it does keep</h3>
<ul><li>Files you download, and bookmarks you deliberately add.</li></ul>
<div class="note">A private window stops this PC from remembering what you did. It doesn't hide you from the websites you visit, your employer or school network, or your internet provider.</div>`,
        },
        {
          id: 'blocking', title: 'Ad and tracker blocking', summary: 'How blocking works, and turning it off for one site.',
          body: `
<p>Drift blocks ads, trackers, cryptominers and known malware hosts before they load, using community block lists that update themselves in the background. The shield on the new tab counts how many it has stopped.</p>
<ul>
  <li>Turn blocking on or off in <b>Settings → Privacy & security</b>.</li>
  <li>If a site breaks or asks you to turn off your ad blocker, click the lock in the address bar and switch off <b>Block ads and trackers here</b> for just that site.</li>
  <li>Drift also tells every site you don't want to be sold or shared (Global Privacy Control).</li>
</ul>`,
        },
        {
          id: 'passwords', title: 'Passwords', summary: 'Saving, filling and protecting your passwords.',
          body: `
<p>When you sign in somewhere, Drift offers to save the password. Next time, click the key in the address bar (or the field) to fill it in.</p>
<ul>
  <li>Passwords are encrypted with Windows Data Protection on Windows, and CryptoKit AES-GCM + Keychain on macOS. They never leave your computer.</li>
  <li>Drift also suggests strong random passwords automatically when you create an account.</li>
  <li>Seeing or copying a password asks for Windows Hello (PIN, face or fingerprint) or macOS Touch ID first.</li>
  <li>Copied passwords are kept out of the Windows clipboard history.</li>
  <li>Never want to save on a site? Choose <b>Never here</b> on the save prompt.</li>
</ul>`,
        },
        {
          id: 'privacy', title: 'Privacy settings and clearing data', summary: 'HTTPS-only, tracking prevention, SmartScreen and clearing your tracks.',
          body: `
<p>All of these are in <b>Settings → Privacy & security</b>:</p>
<ul>
  <li><b>Strict tracking prevention</b> blocks trackers built into the engine as well as Drift's own lists.</li>
  <li><b>HTTPS only</b> upgrades every site to a secure connection and warns you before opening one that has none.</li>
  <li><b>Microsoft Defender SmartScreen</b> warns you about known phishing and malware sites.</li>
  <li><b>Clear on exit</b> wipes history, cookies and the cache every time you close Drift.</li>
</ul>
<p>Press ${k('Ctrl+Shift+Del')} to clear browsing data now, and pick what to remove: history, cookies, cache, downloads list or form data.</p>`,
        },
        {
          id: 'sites', title: 'Site settings', summary: 'Per-site zoom, blocking, cookies and permissions.',
          body: `
<p>Click the lock at the start of the address bar to open the panel for the site you're on: how many ads were blocked, blocking on/off, zoom, hidden items, your own style, and <b>Forget this site's cookies</b>.</p>
<p>Every site you've changed something for is listed in <b>Settings → Sites</b>, where you can edit or reset it.</p>`,
        },
        {
          id: 'extensions', title: 'Extensions', summary: 'Adding Chrome extensions to Drift.',
          body: `
<p>Drift runs many Chrome extensions. In <b>Settings → Extensions</b>, choose <b>Open the Chrome Web Store</b>, open an extension and press <b>Add to Chrome</b>: Drift installs it.</p>
<p>Extensions that change pages (styles, readers, helpers) work best; ones that depend on a background worker may only partly work in this engine. You can also <b>Load an unpacked folder…</b> from the same page. Click the puzzle icon at the top to open an extension's panel or turn it off.</p>
<div class="note">Extensions can see the pages you visit. Only add ones you trust.</div>`,
        },
      ],
    },
    {
      title: 'Reference',
      pages: [
        { id: 'shortcuts', title: 'Keyboard shortcuts', summary: 'Every shortcut in one place.', body: `<p>Drift is built to be fast from the keyboard. Here is everything.</p>${shortcutTables}` },
        {
          id: 'default', title: 'Make Drift your default browser', summary: 'Open links from other apps in Drift.',
          body: `
<p>At the end of installation, click <b>Make it my default browser</b>. Or at any time: <b>Windows Settings → Apps → Default apps → Drift → Set default</b>.</p>
<p>Links you click in other apps then open as new tabs in your Drift window (never in a private window).</p>`,
        },
        {
          id: 'data', title: 'Where your data lives', summary: 'Every file Drift keeps, and how it is protected.',
          body: `
<p>Everything is in <code>%LocalAppData%\\Drift</code>:</p>
<table class="keys"><tbody>
<tr><td><code>vault.dat</code></td><td>Saved passwords, encrypted with Windows Data Protection</td></tr>
<tr><td><code>history.dat</code></td><td>Browsing history, encrypted</td></tr>
<tr><td><code>session.dat</code></td><td>Your open spaces and tabs, encrypted</td></tr>
<tr><td><code>bookmarks.json</code></td><td>Bookmarks</td></tr>
<tr><td><code>settings.json</code></td><td>Your settings</td></tr>
<tr><td><code>sites.json</code></td><td>Per-site zoom, styles and blocking choices</td></tr>
<tr><td><code>WebView\\</code></td><td>Cookies, cache and site storage used by the web engine</td></tr>
<tr><td><code>crashes\\</code></td><td>Crash reports, with addresses, names and paths taken out</td></tr>
<tr><td><code>update\\</code></td><td>A downloaded update, waiting to be installed</td></tr>
</tbody></table>
<p>Drift has no account, no sync server and no telemetry. The only connections it makes on its own are to update the ad-block lists, to ask driftbrowser.github.io for the latest version number (you can turn this off in <b>Settings → General → Updates</b>) and, if you turn them on, to your search engine for suggestions.</p>`,
        },
        {
          id: 'trouble', title: 'Troubleshooting', summary: 'Fixes for the most common problems.',
          body: `
<h3>A site doesn't work properly</h3>
<p>Click the lock in the address bar and turn off <b>Block ads and trackers here</b>, then reload. If it still fails, try <b>Forget this site's cookies</b>.</p>
<h3>A site says it isn't secure and won't open</h3>
<p>HTTPS-only mode stopped an insecure page. The warning page lets you continue once if you trust the site.</p>
<h3>Drift won't start, or pages are blank</h3>
<p>Install or repair the <b>Microsoft Edge WebView2 Runtime</b> from Microsoft's website, then open Drift again.</p>
<h3>A woken tab lost what I typed</h3>
<p>Drift restores typed text in ordinary form fields. Some sites build their own editors that can't be restored; for those, raise <b>Tabs nap after</b> in Settings.</p>
<h3>Drift crashed</h3>
<p>Drift saves a report on your PC, in <code>%LocalAppData%\\Drift\\crashes</code>, with the addresses you visited, your name and your file paths taken out. The next time it opens, it offers to <b>Report</b> it: that opens a ready-made GitHub issue you can read before you send it. Nothing is sent unless you send it. You'll find the same in <b>Settings → About Drift → Problem reports</b>.</p>
<h3>Text is too big or too small</h3>
<p>Use ${k('Ctrl++')}, ${k('Ctrl+−')} and ${k('Ctrl+0')}; the badge in the address bar shows the current zoom.</p>`,
        },
      ],
    },
  ];
})();
