let cfg = { wallpaper: 'gradient:aurora', name: '', theme: 'dark' };
let walls = null;
let look = null;

function greeting(name) {
  const hr = new Date().getHours();
  const g = hr < 5 ? 'Good night' : hr < 12 ? 'Good morning' : hr < 17 ? 'Good afternoon' : hr < 22 ? 'Good evening' : 'Good night';
  return name ? `${g}, ${name}` : g;
}

function tick() {
  const d = new Date();
  const parts = d.toLocaleTimeString([], { hour: 'numeric', minute: '2-digit' }).split(' ');
  $('#clock').replaceChildren(parts[0], parts[1] ? h('small', {}, parts[1]) : '');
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
  if (!c.isPrivate) {
    const state = { tint: c.tint, tabsOnTop: c.tabsOnTop, sidebarRight: c.sidebarRight };
    if (look) look.update(state); else look = DriftLook.mount($('#look'), state);
  } else $('#customize').hidden = true;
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
$$('.ptabs button').forEach((b) => b.onclick = () => {
  $$('.ptabs button').forEach((x) => x.classList.toggle('on', x === b));
  $$('.ppage').forEach((p) => p.classList.toggle('on', p.id === `p-${b.dataset.p}`));
});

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
