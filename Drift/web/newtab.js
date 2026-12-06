let cfg = { wallpaper: 'gradient:aurora', name: '', theme: 'dark', showClock: true, clockFormat: '12h', clockSeconds: false, clockStyle: 'minimal', clockSize: 'large', showNotepad: true, notepadText: '', clipboardPins: [] };
let walls = null;
let look = null;
let padTimer = 0;

function greeting(name) {
  const hr = new Date().getHours();
  const g = hr < 5 ? 'Good night' : hr < 12 ? 'Good morning' : hr < 17 ? 'Good afternoon' : hr < 22 ? 'Good evening' : 'Good night';
  return name ? `${g}, ${name}` : g;
}

function tick() {
  const clk = $('#clock');
  clk.hidden = cfg.showClock === false;
  clk.dataset.style = cfg.clockStyle || 'minimal';
  clk.dataset.size = cfg.clockSize || 'large';
  const d = new Date();
  const opts = { hour: 'numeric', minute: '2-digit', hour12: (cfg.clockFormat || '12h') !== '24h' };
  if (cfg.clockSeconds) opts.second = '2-digit';
  const parts = d.toLocaleTimeString([], opts).split(' ');
  clk.replaceChildren(parts[0], parts[1] ? h('small', {}, parts[1]) : '');
  $('#date').textContent = d.toLocaleDateString([], { weekday: 'long', month: 'long', day: 'numeric' });
}

function setWallpaper(value, custom) {
  cfg.wallpaper = value;
  if (custom) cfg.custom = custom;
  DriftWalls.apply($('#wp'), value, cfg.theme, cfg.custom);
  // light wallpaper → dark text, and the other way round
  document.body.classList.toggle('lt', DriftWalls.isLight(value, cfg.theme));
}
function renderTiles(tiles) {
  const box = $('#tiles');
  box.textContent = '';
  (tiles || []).slice(0, 8).forEach((t, i) => {
    const host = hostOf(t.url);
    const tile = h('a', { class: 'tile', title: t.title || host, style: { animationDelay: `${0.32 + i * 0.05}s` },
      onclick: (e) => { e.preventDefault(); Drift.send('navigate', { url: t.url }); } },
      t.icon
        ? h('div', { class: 'letter logo', style: { '--c': letterColor(host) } }, h('img', { src: t.icon, alt: '' }))
        : h('div', { class: 'letter', style: { '--c': letterColor(host) } }, host.charAt(0).toUpperCase()),
      h('span', {}, host));
    tile.style.setProperty('--c', letterColor(host));
    box.append(tile);
  });
}

function render(c) {
  cfg = c;
  applyTheme(c.theme, c.accent);
  setWallpaper(c.wallpaper, c.custom);
  document.body.classList.toggle('private', !!c.isPrivate);
  $('#greet').textContent = c.isPrivate ? 'You’re browsing privately' : greeting(c.name);
  if (c.isPrivate && !$('#privnote')) {
    $('#tiles').before(h('p', { class: 'privnote', id: 'privnote' },
      'Pages you open in this window aren’t saved to your history, and their cookies, sign-ins and site data are erased when you close it. Downloads and bookmarks you make are kept. Websites, your employer or your internet provider can still see where you go.'));
  }
  $('#q').placeholder = `Search ${c.engine} or type an address`;
  renderTiles(c.tiles);
  buildPicker();
  buildClockConfig();
  tick();
  renderNotepad();
  if (!c.isPrivate) {
    const state = { tint: c.tint, tabsOnTop: c.tabsOnTop, sidebarRight: c.sidebarRight };
    if (look) look.update(state); else look = DriftLook.mount($('#look'), state);
  } else {
    $('#customize').hidden = true;
    $('#pad').hidden = true;
  }
  const n = Number(c.blocked || 0);
  $('#stat').innerHTML = '';
  $('#stat').append('🛡 ', h('b', {}, n.toLocaleString()), n === 1 ? ' ad or tracker blocked' : ' ads & trackers blocked');
  if (c.asleep > 0) $('#stat').append(`  ·  💤 ${c.asleep} tab${c.asleep === 1 ? '' : 's'} asleep`);
}

// wallpaper picker: Solids, Gradients, Images (+ your own)
function buildPicker() {
  walls = DriftWalls.picker($('#walls'), cfg.wallpaper, cfg.theme,
    (v) => { setWallpaper(v); Drift.send('set', { key: 'wallpaper', value: v }); },
    () => Drift.send('wallpaper-pick'));
}
// gradients lean gently toward the mouse
document.addEventListener('mousemove', (e) => {
  $('#wp').style.setProperty('--mx', (e.clientX / innerWidth - 0.5).toFixed(3));
  $('#wp').style.setProperty('--my', (e.clientY / innerHeight - 0.5).toFixed(3));
});
$('#customize').onclick = (e) => { e.stopPropagation(); $('#panel').classList.toggle('open'); };
$('#clock').onclick = (e) => {
  e.stopPropagation();
  if (cfg.isPrivate) return;
  $$('.ptabs button').forEach((x) => x.classList.toggle('on', x.dataset.p === 'clock'));
  $$('.ppage').forEach((p) => p.classList.toggle('on', p.id === 'p-clock'));
  $('#panel').classList.add('open');
};
$$('.ptabs button').forEach((b) => b.onclick = () => {
  $$('.ptabs button').forEach((x) => x.classList.toggle('on', x === b));
  $$('.ppage').forEach((p) => p.classList.toggle('on', p.id === `p-${b.dataset.p}`));
});

function setClockCfg(key, value) {
  cfg[key] = value;
  tick();
  buildClockConfig();
  if (key === 'showNotepad') renderNotepad();
  Drift.send('set', { key, value });
}

function buildClockConfig() {
  const box = $('#clock-cfg');
  if (!box) return;
  const chips = (key, items) => h('div', { class: 'clk-chips' },
    ...items.map(([v, label]) => h('button', {
      type: 'button',
      class: (cfg[key] ?? items[0][0]) === v ? 'on' : '',
      onclick: () => setClockCfg(key, v),
    }, label)));
  const sw = (key, checked) => h('label', { class: 'switch' },
    h('input', { type: 'checkbox', checked, onchange: (e) => setClockCfg(key, e.target.checked) }), h('i'));
  box.replaceChildren(
    h('div', { class: 'clk-row' }, h('span', {}, 'Show clock'), sw('showClock', cfg.showClock !== false)),
    h('div', { class: 'clk-row' }, h('span', {}, 'Format'), chips('clockFormat', [['12h', '12-hour'], ['24h', '24-hour']])),
    h('div', { class: 'clk-row' }, h('span', {}, 'Show seconds'), sw('clockSeconds', !!cfg.clockSeconds)),
    h('div', { class: 'clk-row' }, h('span', {}, 'Style'), chips('clockStyle', [['minimal', 'Minimal'], ['bold', 'Bold'], ['serif', 'Serif'], ['mono', 'Mono'], ['neon', 'Neon']])),
    h('div', { class: 'clk-row' }, h('span', {}, 'Size'), chips('clockSize', [['compact', 'Small'], ['medium', 'Medium'], ['large', 'Large']])),
    h('div', { class: 'clk-row' }, h('span', {}, 'Notes & Clipboard widget'), sw('showNotepad', cfg.showNotepad !== false)),
  );
}

// ───────────── frosted notepad & clipboard ─────────────
function renderNotepad() {
  const pad = $('#pad');
  if (!pad) return;
  pad.hidden = !!cfg.isPrivate || cfg.showNotepad === false;
  const ta = $('#pad-text');
  if (ta && document.activeElement !== ta && typeof cfg.notepadText === 'string') ta.value = cfg.notepadText;
  renderClips();
}

function renderClips() {
  const list = $('#clip-list');
  if (!list) return;
  const pins = Array.isArray(cfg.clipboardPins) ? cfg.clipboardPins : [];
  if (!pins.length) {
    list.replaceChildren(h('div', { style: { fontSize: '12px', opacity: '.6', padding: '10px 4px', textAlign: 'center' } }, 'Click Paste & Pin to keep handy text snippets here.'));
    return;
  }
  list.replaceChildren(...pins.map((txt, idx) => h('div', { class: 'clip' },
    h('span', { title: txt }, txt),
    h('button', { type: 'button', title: 'Copy', onclick: () => {
      navigator.clipboard?.writeText(txt);
      const b = event.target; b.textContent = '✓'; setTimeout(() => b.textContent = 'Copy', 900);
    } }, 'Copy'),
    h('button', { type: 'button', title: 'Add to notepad', onclick: () => {
      const ta = $('#pad-text');
      ta.value = ta.value ? `${ta.value}\n${txt}` : txt;
      Drift.send('notepad-set', { text: ta.value });
      switchPadTab('notes');
    } }, '+Note'),
    h('button', { type: 'button', title: 'Delete', onclick: () => {
      cfg.clipboardPins = pins.filter((_, i) => i !== idx);
      renderClips();
      Drift.send('clip-save', { items: cfg.clipboardPins });
    } }, '×'),
  )));
}

function switchPadTab(name) {
  $$('#pad-tabs button').forEach((b) => b.classList.toggle('on', b.dataset.pt === name));
  $('#pt-notes').hidden = name !== 'notes';
  $('#pt-clips').hidden = name !== 'clips';
}

$('#pad-head').onclick = (e) => {
  if (e.target.closest('#pad-tabs button')) {
    switchPadTab(e.target.closest('#pad-tabs button').dataset.pt);
    return;
  }
  const pad = $('#pad');
  pad.classList.toggle('min');
  $('#pad-toggle').textContent = pad.classList.contains('min') ? '▴' : '▾';
};
$('#pad-text').addEventListener('input', () => {
  $('#pad-saved').textContent = 'Saving…';
  clearTimeout(padTimer);
  padTimer = setTimeout(() => {
    cfg.notepadText = $('#pad-text').value;
    Drift.send('notepad-set', { text: cfg.notepadText });
    $('#pad-saved').textContent = 'Saved';
  }, 350);
});
$('#pad-copy').onclick = () => {
  navigator.clipboard?.writeText($('#pad-text').value || '');
  $('#pad-copy').textContent = 'Copied!';
  setTimeout(() => { $('#pad-copy').textContent = 'Copy'; }, 900);
};
$('#pad-clear').onclick = () => {
  $('#pad-text').value = '';
  cfg.notepadText = '';
  Drift.send('notepad-set', { text: '' });
};
$('#clip-paste').onclick = async () => {
  try {
    const t = (await navigator.clipboard.readText()).trim();
    if (!t) return;
    const next = [t, ...(cfg.clipboardPins || []).filter((x) => x !== t)].slice(0, 16);
    cfg.clipboardPins = next;
    renderClips();
    Drift.send('clip-save', { items: next });
  } catch { }
};
$('#clip-clear').onclick = () => {
  cfg.clipboardPins = [];
  renderClips();
  Drift.send('clip-save', { items: [] });
};

document.addEventListener('click', (e) => { if (!$('#panel').contains(e.target)) $('#panel').classList.remove('open'); });

// ───────────── suggestions while typing ─────────────
const ICON_SEARCH = '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round"><circle cx="11" cy="11" r="7"/><path d="m20 20-3.5-3.5"/></svg>';
const ICON_CLOCK = '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round"><circle cx="12" cy="12" r="9"/><path d="M12 7v5l3 2"/></svg>';
const ICON_STAR = '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linejoin="round"><path d="m12 3 2.7 5.6 6.1.9-4.4 4.3 1 6.1L12 17l-5.4 2.9 1-6.1-4.4-4.3 6.1-.9Z"/></svg>';
let rows = [];
let sel = -1;
let sugTimer = 0;

function boldMatch(text, q) {
  const span = h('span');
  const i = text.toLowerCase().indexOf(q.toLowerCase());
  if (i === 0) { span.append(text.slice(0, q.length), h('b', {}, text.slice(q.length))); } else span.append(text);
  return span;
}

function renderSugg(m) {
  const q = $('#q').value.trim();
  if (!m || m.q !== q || !q) { $('#sugg').classList.remove('open'); rows = []; return; }
  rows = [
    ...m.items.slice(0, 6).map((s) => ({ icon: ICON_SEARCH, text: s, go: s })),
    ...m.local.slice(0, 4).map((l) => ({ icon: l.kind === 'bookmark' ? ICON_STAR : ICON_CLOCK, text: l.title || hostOf(l.url), sub: hostOf(l.url), go: l.url })),
  ];
  sel = -1;
  const box = $('#sugg');
  box.replaceChildren(...rows.map((r, i) => {
    const b = h('button', { type: 'button', style: { animationDelay: `${i * 18}ms` }, onmousedown: (e) => { e.preventDefault(); Drift.send('navigate', { url: r.go }); } });
    b.innerHTML = r.icon;
    b.append(boldMatch(r.text, q), r.sub ? h('small', {}, r.sub) : '');
    return b;
  }));
  box.classList.toggle('open', rows.length > 0);
}

function moveSel(d) {
  if (!rows.length) return;
  sel += d;
  if (sel < -1) sel = rows.length - 1;
  if (sel >= rows.length) sel = -1;
  $$('#sugg button').forEach((b, i) => b.classList.toggle('sel', i === sel));
  if (sel >= 0) $('#q').value = rows[sel].sub ? rows[sel].go : rows[sel].text;
}

$('#q').addEventListener('input', () => {
  clearTimeout(sugTimer);
  const q = $('#q').value.trim();
  if (!q) { renderSugg(null); return; }
  sugTimer = setTimeout(() => Drift.send('suggest', { q }), 90);
});
$('#q').addEventListener('keydown', (e) => {
  if (e.key === 'ArrowDown') { e.preventDefault(); moveSel(1); }
  else if (e.key === 'ArrowUp') { e.preventDefault(); moveSel(-1); }
  else if (e.key === 'Escape') renderSugg(null);
});
$('#q').addEventListener('blur', () => setTimeout(() => $('#sugg').classList.remove('open'), 120));
$('#q').addEventListener('focus', () => { if (rows.length) $('#sugg').classList.add('open'); });
Drift.on('suggest', renderSugg);

$('#search').onsubmit = (e) => {
  e.preventDefault();
  const q = $('#q').value.trim();
  if (q) Drift.send('navigate', { url: q });
};

document.addEventListener('visibilitychange', () => $('#wp').classList.toggle('paused', document.hidden));

Drift.on('nt', render);
tick();
setInterval(tick, 1000);
$('#greet').textContent = greeting('');
Drift.send('nt-init');
$('#q').focus();
