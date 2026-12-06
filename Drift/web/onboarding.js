const ACCENTS = ['#8B5CF6', '#3B82F6', '#06B6D4', '#10B981', '#84CC16', '#F59E0B', '#F97316', '#EF4444', '#EC4899'];

const TOGGLES = [
  ['blockAds', 'Block ads and trackers', 'Stopped before they load, so pages are lighter and faster.', true],
  ['updateBlockLists', 'Keep block lists fresh', 'Downloads EasyList & co. every few days. Nothing about you is sent.', true],
  ['strictTracking', 'Strict tracking prevention', 'Cuts off cross-site trackers. A few sites may need a reload.', true],
  ['httpsOnly', 'Secure connections only', 'Upgrades every site to HTTPS and asks before an insecure one.', true],
  ['smartScreen', 'Phishing & malware warnings', 'Microsoft Defender SmartScreen checks risky sites and downloads.', true],
  ['clearOnExit', 'Forget everything when I close Drift', 'Clears history, cookies and cache on exit. You will be signed out.', false],
];

const state = {
  step: 0,
  userName: '',
  theme: 'dark',
  accent: ACCENTS[0],
  wallpaper: 'gradient:aurora',
  searchEngine: 'duckduckgo',
  sleepMinutes: 3,
  autoFloatVideo: true,
  tabsOnTop: false,
  searchSuggestions: true,
  blockAds: true, updateBlockLists: true, strictTracking: true, httpsOnly: true, smartScreen: true, clearOnExit: false,
};
const steps = $$('.step');
const LAST = steps.length - 1;

const isMac = document.documentElement.dataset.platform === 'mac';
if (isMac) {
  const lead = $('.step[data-step="0"] .lead');
  if (lead) lead.textContent = 'A small, fast, quiet browser for Mac.';
  const hint1 = $('.step[data-step="1"] .hint');
  if (hint1) hint1.textContent = "It's only used to greet you on the new tab page. It stays on this Mac.";
  const sysBtn = $('.theme[data-theme="system"] span');
  if (sysBtn) sysBtn.textContent = 'Match macOS';
  const pwCard = $('.step[data-step="6"] .import .card:nth-child(2)');
  if (pwCard) {
    pwCard.querySelector('p').textContent = 'Drift for Mac works with iCloud Keychain and your Mac password manager. Built-in encrypted password storage is coming soon.';
    const ol = pwCard.querySelector('.howto'); if (ol) ol.style.display = 'none';
    const row = pwCard.querySelector('.row'); if (row) row.style.display = 'none';
  }
  const keys = $('.step[data-step="7"] .keys');
  if (keys) {
    keys.innerHTML =
      '<div><kbd>⌘</kbd><kbd>T</kbd><span>New tab</span></div>' +
      '<div><kbd>⌘</kbd><kbd>L</kbd><span>Address</span></div>' +
      '<div><kbd>⌘</kbd><kbd>W</kbd><span>Close tab</span></div>' +
      '<div><kbd>⇧</kbd><kbd>⌘</kbd><kbd>T</kbd><span>Reopen tab</span></div>' +
      '<div><kbd>⌘</kbd><kbd>F</kbd><span>Find on page</span></div>' +
      '<div><kbd>⌃</kbd><kbd>⌘</kbd><kbd>S</kbd><span>Fold sidebar</span></div>';
  }
}

// ───────────── window controls ─────────────
$('#titlebar').addEventListener('mousedown', (e) => { if (!e.target.closest('button') && e.button === 0) Drift.send('drag'); });
$('#wmin').onclick = () => Drift.send('minimize');
$('#wclose').onclick = () => Drift.send('close');

// ───────────── particles: slow dust that gathers on transitions ─────────────
const fx = $('#fx');
const ctx = fx.getContext('2d');
let W = 0, H = 0, dots = [], burst = [];
function resize() { W = fx.width = innerWidth * devicePixelRatio; H = fx.height = innerHeight * devicePixelRatio; }
resize();
addEventListener('resize', resize);
for (let i = 0; i < 90; i++) {
  dots.push({ x: Math.random(), y: Math.random(), r: Math.random() * 1.6 + .3, s: Math.random() * .00025 + .00005, a: Math.random() * Math.PI * 2, o: Math.random() * .5 + .15 });
}
function accentRgb() {
  const c = state.accent.replace('#', '');
  return [parseInt(c.slice(0, 2), 16), parseInt(c.slice(2, 4), 16), parseInt(c.slice(4, 6), 16)];
}
function frame() {
  ctx.clearRect(0, 0, W, H);
  const [r, g, b] = accentRgb();
  for (const d of dots) {
    d.a += 0.003;
    d.y -= d.s;
    d.x += Math.sin(d.a) * 0.00012;
    if (d.y < -0.02) { d.y = 1.02; d.x = Math.random(); }
    ctx.beginPath();
    ctx.fillStyle = `rgba(${r},${g},${b},${d.o})`;
    ctx.arc(d.x * W, d.y * H, d.r * devicePixelRatio, 0, Math.PI * 2);
    ctx.fill();
  }
  burst = burst.filter((p) => p.life > 0);
  for (const p of burst) {
    p.vy += 0.12 * devicePixelRatio;
    p.vx *= 0.99;
    p.x += p.vx; p.y += p.vy; p.rot += p.vr; p.life -= 1;
    ctx.save();
    ctx.translate(p.x, p.y);
    ctx.rotate(p.rot);
    ctx.globalAlpha = Math.min(1, p.life / 40);
    ctx.fillStyle = p.c;
    ctx.fillRect(-p.w / 2, -p.h / 2, p.w, p.h);
    ctx.restore();
  }
  requestAnimationFrame(frame);
}
requestAnimationFrame(frame);

function confetti() {
  const colors = [state.accent, '#22d3ee', '#34d399', '#f472b6', '#fbbf24', '#ffffff'];
  for (let i = 0; i < 180; i++) {
    const ang = -Math.PI / 2 + (Math.random() - .5) * 1.6;
    const sp = (Math.random() * 14 + 7) * devicePixelRatio;
    burst.push({
      x: W / 2, y: H * 0.42, vx: Math.cos(ang) * sp, vy: Math.sin(ang) * sp,
      w: (Math.random() * 6 + 4) * devicePixelRatio, h: (Math.random() * 10 + 4) * devicePixelRatio,
      rot: Math.random() * 6, vr: (Math.random() - .5) * .3, c: colors[i % colors.length], life: 140 + Math.random() * 60,
    });
  }
}

// ───────────── welcome wordmark ─────────────
$('#word').textContent = '';
'Drift'.split('').forEach((ch, i) => $('#word').append(h('span', { style: { animationDelay: `${0.45 + i * 0.09}s` } }, ch)));

// ───────────── steps ─────────────
const progress = $('#progress');
for (let i = 0; i < steps.length; i++) progress.append(h('i'));

function go(n) {
  n = Math.max(0, Math.min(LAST, n));
  const prev = state.step;
  steps.forEach((s, i) => {
    s.classList.toggle('active', i === n);
    s.classList.toggle('left', i < n);
  });
  state.step = n;
  $$('#progress i').forEach((d, i) => { d.classList.toggle('on', i === n); d.classList.toggle('past', i < n); });
  $('#nav').classList.toggle('hidden', n === 0 || n === LAST);
  $('#back').style.visibility = n <= 1 ? 'hidden' : 'visible';
  $('#next').textContent = n === LAST - 1 ? 'Finish' : 'Continue';
  if (n === 1) setTimeout(() => $('#name').focus(), 450);
  syncPreviews();
  clearTimeout(demoTimer);
  if (n === 4) setTimeout(typingDemo, 500);
  if (n === LAST) {
    $('#final').textContent = state.userName ? `You're all set, ${state.userName}` : "You're all set";
    setTimeout(confetti, 700);
  }
  if (n !== prev) dust();
}

function dust() {
  // a little sparkle sweep each time you move on
  const [r, g, b] = accentRgb();
  for (let i = 0; i < 26; i++) {
    burst.push({
      x: W * (0.3 + Math.random() * 0.4), y: H * (0.45 + Math.random() * 0.2),
      vx: (Math.random() - .5) * 6 * devicePixelRatio, vy: -(Math.random() * 5 + 2) * devicePixelRatio,
      w: 3 * devicePixelRatio, h: 3 * devicePixelRatio, rot: 0, vr: 0, c: `rgb(${r},${g},${b})`, life: 50 + Math.random() * 30,
    });
  }
}

$$('[data-next]').forEach((b) => { b.onclick = () => go(state.step + 1); });
$('#next').onclick = () => go(state.step + 1);
$('#back').onclick = () => go(state.step - 1);
addEventListener('keydown', (e) => {
  if (e.key === 'Enter' && state.step < LAST && !e.target.closest('button')) go(state.step + 1);
  if (e.key === 'Enter' && state.step === LAST) launch();
});

// name
$('#name').addEventListener('input', (e) => {
  state.userName = e.target.value.trim();
  $('#wave').innerHTML = '';
  if (state.userName) $('#wave').append('Nice to meet you, ', h('b', {}, state.userName), ' ', h('span', { class: 'hand' }, '👋'));
});

// look
function setAccent(c) {
  state.accent = c;
  document.documentElement.style.setProperty('--accent', c);
  $$('.sw').forEach((s) => s.classList.toggle('on', s.dataset.c === c));
}
ACCENTS.forEach((c) => $('#swatches').append(h('button', { class: 'sw', 'data-c': c, style: { '--c': c }, onclick: () => setAccent(c) })));
setAccent(ACCENTS[0]);
$$('.theme').forEach((b) => {
  b.onclick = () => {
    state.theme = b.dataset.theme;
    $$('.theme').forEach((x) => x.classList.toggle('on', x === b));
    syncPreviews();
  };
});
$$('#tabseg button').forEach((b) => {
  b.onclick = () => {
    state.tabsOnTop = b.dataset.tabs === 'top';
    $$('#tabseg button').forEach((x) => x.classList.toggle('on', x === b));
    syncPreviews();
  };
});

// ───────────── the live preview card (one per step that shows it) ─────────────
const WALL_COPY = { aurora: 'aurora', ocean: 'ocean', sunset: 'sunset', nebula: 'nebula', forest: 'forest', mono: 'mono' };
let customWall = null;

function makePreview(mode) {
  const pv = h('div', { class: 'preview', 'data-mode': mode });
  pv.append(
    h('div', { class: 'pv-top' }, h('i', { class: 'on' }), h('i'), h('i'), h('i')),
    h('div', { class: 'pv-body' },
      h('div', { class: 'pv-side' },
        h('div', { class: 'pv-pill' }),
        h('div', { class: 'pv-tab on' }), h('div', { class: 'pv-tab' }), h('div', { class: 'pv-tab' }), h('div', { class: 'pv-tab short' }),
        h('div', { class: 'pv-dots' }, h('i'), h('i'), h('i'))),
      h('div', { class: 'pv-page' },
        h('div', { class: 'pv-hero' }), h('div', { class: 'pv-line' }), h('div', { class: 'pv-line s' }), h('div', { class: 'pv-btn' }),
        h('div', { class: 'pv-nt' },
          h('div', { class: 'wp wp-aurora' }, h('i'), h('i'), h('i'), h('i'), h('b')),
          h('div', { class: 'pv-ntc' },
            h('div', { class: 'pv-clock' }, '9:41'),
            h('div', { class: 'pv-hello' }, 'Good morning'),
            h('div', { class: 'pv-sbar' }, h('span', { class: 'typed ghost' }, 'Search or type an address'), h('span', { class: 'caret' })),
            h('div', { class: 'pv-sl' }))))));
  return pv;
}
$$('.pv-slot').forEach((slot) => slot.append(makePreview(slot.dataset.mode)));

function syncPreviews() {
  const light = state.theme === 'light' || (state.theme === 'system' && matchMedia('(prefers-color-scheme: light)').matches);
  const hello = state.userName ? `Good morning, ${state.userName}` : 'Good morning';
  $$('.preview').forEach((pv) => {
    pv.classList.toggle('light', light);
    pv.dataset.tabs = state.tabsOnTop ? 'top' : 'side';
    DriftWalls.apply($('.pv-nt .wp', pv), state.wallpaper, light ? 'light' : 'dark', customWall);
    $('.pv-hello', pv).textContent = hello;
  });
  const eng = (engines.find((e) => e.id === state.searchEngine) || {}).name || 'DuckDuckGo';
  $$('.preview:not([data-mode="search"]) .pv-sbar .typed').forEach((t) => { t.textContent = `Search ${eng}`; });
}

// typing demo on the search step
let engines = [];
const DEMOS = [['weather tom', ['weather tomorrow', 'weather tomorrow morning', 'weather tomorrow hourly']],
               ['how to make co', ['how to make cold brew', 'how to make cookies', 'how to make coffee']],
               ['best lap', ['best laptops 2026', 'best laptop for students', 'best laptop deals']]];
let demoTimer = 0;
async function typingDemo() {
  const pv = $('.preview[data-mode="search"]');
  if (!pv) return;
  const typed = $('.pv-sbar .typed', pv);
  const list = $('.pv-sl', pv);
  let d = 0;
  const wait = (ms) => new Promise((r) => { demoTimer = setTimeout(r, ms); });
  while (state.step === 4) {
    const [text, sugg] = DEMOS[d++ % DEMOS.length];
    typed.classList.remove('ghost');
    typed.textContent = '';
    list.textContent = '';
    for (const ch of text) {
      if (state.step !== 4) return;
      typed.textContent += ch;
      await wait(70 + Math.random() * 60);
    }
    if (state.searchSuggestions) sugg.forEach((s, i) => list.append(h('div', { style: { animationDelay: `${i * 70}ms` } }, '⌕ ', s)));
    await wait(2200);
  }
}

// wallpapers: Solids, Gradients, Images (+ your own); the preview shows the pick in the chosen theme
function wallTheme() { return state.theme === 'light' || (state.theme === 'system' && matchMedia('(prefers-color-scheme: light)').matches) ? 'light' : 'dark'; }
function setWall(v) {
  state.wallpaper = v;
  DriftWalls.apply($('#bgwp'), v, 'dark', customWall);
  syncPreviews();
}
const wallPicker = DriftWalls.picker($('#walls'), state.wallpaper, 'dark', (v) => setWall(v), () => Drift.send('ob-wallpaper'));
setWall(state.wallpaper);
$('#ownwall').style.display = 'none';
Drift.on('ob-wallpaper', (m) => {
  customWall = m.data;
  setWall('custom');
  wallPicker.set('custom');
});
// Brand marks for the search engines (drawn inline so setup works offline).
const ENGINE_LOGOS = {
  duckduckgo: '<svg viewBox="0 0 48 48"><circle cx="24" cy="24" r="22" fill="#DE5833"/><circle cx="24" cy="24" r="17" fill="#fff"/><path d="M17 38c-1-6 0-14 3-19 2-3 7-4 10-2 3 2 3 6 1 8-1 2-4 3-5 5-1 3 0 6 2 8z" fill="#DE5833"/><circle cx="27" cy="19" r="2" fill="#2D4F8E"/><path d="M24 27l7-2 3 2-7 3z" fill="#FDD20A"/></svg>',
  brave: '<svg viewBox="0 0 48 48"><defs><linearGradient id="bv" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#FF6A35"/><stop offset="1" stop-color="#F1562B"/></linearGradient></defs><path d="M24 3l10 3 4 5 4 2-3 13c-2 7-8 13-15 19C17 39 11 33 9 26L6 13l4-2 4-5z" fill="url(#bv)"/><path d="M24 14l6 2-2 6 4 5-8 7-8-7 4-5-2-6z" fill="#fff"/></svg>',
  startpage: '<svg viewBox="0 0 48 48"><rect x="2" y="2" width="44" height="44" rx="12" fill="#6573FF"/><circle cx="21" cy="21" r="9" fill="none" stroke="#fff" stroke-width="4"/><path d="M28 28l8 8" stroke="#fff" stroke-width="4.5" stroke-linecap="round"/></svg>',
  ecosia: '<svg viewBox="0 0 48 48"><circle cx="24" cy="24" r="22" fill="#36ACB8"/><path d="M24 10c6 4 9 9 9 14 0 6-4 9-9 9s-9-3-9-9c0-5 3-10 9-14z" fill="#fff"/><path d="M24 20v19" stroke="#36ACB8" stroke-width="3" stroke-linecap="round"/></svg>',
  google: '<svg viewBox="0 0 48 48"><path fill="#EA4335" d="M24 9.5c3.5 0 6.6 1.2 9.1 3.6l6.8-6.8C35.8 2.4 30.3 0 24 0 14.6 0 6.6 5.4 2.6 13.3l7.9 6.2C12.4 13.6 17.7 9.5 24 9.5z"/><path fill="#4285F4" d="M46.1 24.6c0-1.6-.1-3.1-.4-4.6H24v9h12.4c-.5 2.9-2.2 5.3-4.6 6.9l7.4 5.8c4.3-4 6.9-9.9 6.9-17.1z"/><path fill="#FBBC05" d="M10.5 28.5c-.5-1.4-.8-2.9-.8-4.5s.3-3.1.8-4.5l-7.9-6.2C.9 16.6 0 20.2 0 24s.9 7.4 2.6 10.7z"/><path fill="#34A853" d="M24 48c6.5 0 11.9-2.1 15.9-5.8l-7.4-5.8c-2.1 1.4-4.8 2.3-8.5 2.3-6.3 0-11.6-4.1-13.5-9.9l-7.9 6.2C6.6 42.6 14.6 48 24 48z"/></svg>',
  bing: '<svg viewBox="0 0 48 48"><defs><linearGradient id="bg1" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#37BDFF"/><stop offset="1" stop-color="#0E68D6"/></linearGradient></defs><path d="M10 4l9 3v27l12-7-6-3-3-7 17 6v10L19 45l-9-5z" fill="url(#bg1)"/></svg>',
};
function engineLogo(e) {
  const svg = ENGINE_LOGOS[e.id];
  if (!svg) return h('div', { class: 'letter', style: { '--c': letterColor(e.name) } }, e.name.charAt(0));
  const d = h('div', { class: 'elogo' }); d.innerHTML = svg; return d;
}

// search engines
function renderEngines(list) {
  const box = $('#engines');
  box.textContent = '';
  list.forEach((e) => {
    box.append(h('button', { class: `engine${e.id === state.searchEngine ? ' on' : ''}`, 'data-id': e.id,
      onclick: () => { state.searchEngine = e.id; $$('.engine').forEach((x) => x.classList.toggle('on', x.dataset.id === e.id)); syncPreviews(); } },
      engineLogo(e),
      h('div', {}, h('b', {}, e.name), e.private ? h('span', { class: 'badge' }, '● PRIVATE') : h('small', {}, 'Personalised results'))));
  });
}

// privacy toggles
TOGGLES.forEach(([key, title, sub]) => {
  const input = h('input', { type: 'checkbox' });
  input.checked = state[key];
  input.onchange = () => { state[key] = input.checked; };
  $('#toggles').append(h('label', { class: 'tg' },
    h('div', { class: 'txt' }, h('b', {}, title), h('small', {}, sub)),
    h('span', { class: 'switch' }, input, h('span'))));
});
$('#sleep').oninput = (e) => {
  state.sleepMinutes = Number(e.target.value);
  $('#sleepv').textContent = `${state.sleepMinutes} minute${state.sleepMinutes === 1 ? '' : 's'}`;
};

// import
const picked = new Set();
function renderBrowsers(list) {
  const box = $('#browsers');
  box.textContent = '';
  if (!list.length) {
    $('#bmhint').textContent = `No other browsers found on this ${isMac ? 'Mac' : 'PC'}. You can still import an exported bookmarks file.`;
    $('#bmgo').style.display = 'none';
    return;
  }
  list.forEach((b) => {
    picked.add(b.id);
    const chip = h('button', { class: 'chip on', onclick: () => {
      if (picked.has(b.id)) picked.delete(b.id); else picked.add(b.id);
      chip.classList.toggle('on', picked.has(b.id));
    } }, h('span', { class: 'ck' }, '✓'), b.name);
    box.append(chip);
  });
}
$('#bmgo').onclick = () => {
  if (!picked.size) return;
  $('#bmgo').disabled = true;
  $('#bmgo').textContent = 'Importing…';
  Drift.send('ob-import-bookmarks', { ids: Array.from(picked) });
};
$('#bmhtml').onclick = () => Drift.send('ob-import-html');
Drift.on('ob-bm-done', (m) => {
  $('#bmgo').disabled = false;
  $('#bmgo').textContent = 'Import again';
  if (m.count === 0 && m.found > 0) { $('#bmdone').textContent = `✓ All ${m.found} bookmarks are already in Drift`; return; }
  countUp($('#bmdone'), m.count, (n) => `✓ ${n} bookmark${n === 1 ? '' : 's'} brought over` + (m.found > m.count ? `, ${m.found - m.count} were already here` : ''));
});
$('#pwgo').onclick = () => Drift.send('ob-import-passwords');
Drift.on('ob-pw-done', (m) => {
  if (!m.hasFile) return;
  const box = $('#pwdone');
  countUp(box, m.count, (n) => `✓ ${n} password${n === 1 ? '' : 's'} encrypted and saved`, () => {
    box.append(h('div', { style: { marginTop: '10px' } },
      h('button', { class: 'btn', onclick: (e) => { e.target.disabled = true; Drift.send('ob-delete-csv'); } }, '🗑  Delete the CSV file now')));
  });
});
Drift.on('ob-csv-deleted', (m) => toast(m.ok ? 'The CSV file is deleted' : "Couldn't delete it. Please delete it yourself."));

function countUp(el, target, fmt, after) {
  const start = performance.now();
  const dur = Math.min(1400, 300 + target * 8);
  const stepFn = (t) => {
    const k = Math.min(1, (t - start) / dur);
    const n = Math.round(target * (1 - Math.pow(1 - k, 3)));
    el.textContent = fmt(n);
    if (k < 1) requestAnimationFrame(stepFn); else if (after) after();
  };
  requestAnimationFrame(stepFn);
}

// finish
function launch() {
  document.body.classList.add('leaving');
  const { step, ...settings } = state;
  setTimeout(() => Drift.send('ob-finish', { settings }), 850);
}
$('#launch').onclick = launch;

$('#suggon').onchange = (e) => { state.searchSuggestions = e.target.checked; };

// Show the logo when one has been added (Assets\logo.png)
const logoProbe = new Image();
logoProbe.onload = () => { $('.orb-wrap').classList.add('has-logo'); $('.brand').classList.add('has-logo'); };
logoProbe.src = 'logo.png';

Drift.on('ob-init', (m) => {
  engines = m.engines || [];
  renderEngines(engines);
  syncPreviews();
  renderBrowsers(m.browsers || []);
});
Drift.send('ob-init');
go(0);
