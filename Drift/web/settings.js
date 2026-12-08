const I = {
  general: '<path d="M12 15a3 3 0 1 0 0-6 3 3 0 0 0 0 6Z"/><path d="M19.4 15a1.7 1.7 0 0 0 .3 1.8l.1.1a2 2 0 1 1-2.8 2.8l-.1-.1a1.7 1.7 0 0 0-1.8-.3 1.7 1.7 0 0 0-1 1.5V21a2 2 0 1 1-4 0v-.1a1.7 1.7 0 0 0-1.1-1.5 1.7 1.7 0 0 0-1.8.3l-.1.1a2 2 0 1 1-2.8-2.8l.1-.1a1.7 1.7 0 0 0 .3-1.8 1.7 1.7 0 0 0-1.5-1H3a2 2 0 1 1 0-4h.1a1.7 1.7 0 0 0 1.5-1.1 1.7 1.7 0 0 0-.3-1.8l-.1-.1a2 2 0 1 1 2.8-2.8l.1.1a1.7 1.7 0 0 0 1.8.3H9a1.7 1.7 0 0 0 1-1.5V3a2 2 0 1 1 4 0v.1a1.7 1.7 0 0 0 1 1.5 1.7 1.7 0 0 0 1.8-.3l.1-.1a2 2 0 1 1 2.8 2.8l-.1.1a1.7 1.7 0 0 0-.3 1.8V9a1.7 1.7 0 0 0 1.5 1H21a2 2 0 1 1 0 4h-.1a1.7 1.7 0 0 0-1.5 1Z"/>',
  privacy: '<path d="M12 22s8-4 8-10V5l-8-3-8 3v7c0 6 8 10 8 10Z"/>',
  passwords: '<circle cx="7.5" cy="15.5" r="4.5"/><path d="m10.7 12.3 9.8-9.8M17 6l3 3M14 9l2 2"/>',
  bookmarks: '<path d="m19 21-7-4-7 4V5a2 2 0 0 1 2-2h10a2 2 0 0 1 2 2Z"/>',
  history: '<path d="M3 12a9 9 0 1 0 3-6.7L3 8"/><path d="M3 3v5h5M12 7v5l4 2"/>',
  sites: '<circle cx="12" cy="12" r="10"/><path d="M2 12h20M12 2a15 15 0 0 1 0 20 15 15 0 0 1 0-20"/>',
  shortcuts: '<rect x="2" y="6" width="20" height="12" rx="2"/><path d="M6 10h.01M10 10h.01M14 10h.01M18 10h.01M8 14h8"/>',
  apps: '<rect x="3" y="3" width="8" height="8" rx="2"/><rect x="13" y="3" width="8" height="8" rx="2"/><rect x="3" y="13" width="8" height="8" rx="2"/><rect x="13" y="13" width="8" height="8" rx="2"/>',
  extensions: '<path d="M19.4 13a1.6 1.6 0 1 1 0 3.2H18v3a2 2 0 0 1-2 2h-3v-1.4a1.6 1.6 0 1 0-3.2 0V21H7a2 2 0 0 1-2-2v-3H3.6a1.6 1.6 0 1 1 0-3.2H5V10a2 2 0 0 1 2-2h3V6.6a1.6 1.6 0 1 1 3.2 0V8h3a2 2 0 0 1 2 2v3Z"/>',
  about: '<circle cx="12" cy="12" r="10"/><path d="M12 16v-4M12 8h.01"/>',
  docs: '<path d="M4 19.5V5a2 2 0 0 1 2-2h13v16H6.5A2.5 2.5 0 0 0 4 21.5v-2Z"/><path d="M8 7h7M8 11h5"/>',
  eye: '<path d="M2 12s3.5-7 10-7 10 7 10 7-3.5 7-10 7S2 12 2 12Z"/><circle cx="12" cy="12" r="3"/>',
  copy: '<rect x="9" y="9" width="13" height="13" rx="2"/><path d="M5 15H4a2 2 0 0 1-2-2V4a2 2 0 0 1 2-2h9a2 2 0 0 1 2 2v1"/>',
  trash: '<path d="M3 6h18M8 6V4a2 2 0 0 1 2-2h4a2 2 0 0 1 2 2v2m3 0v14a2 2 0 0 1-2 2H7a2 2 0 0 1-2-2V6"/>',
  open: '<path d="M15 3h6v6M10 14 21 3M18 13v6a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V8a2 2 0 0 1 2-2h6"/>',
  edit: '<path d="M12 20h9M16.5 3.5a2.1 2.1 0 1 1 3 3L7 19l-4 1 1-4Z"/>',
  folder: '<path d="M22 19a2 2 0 0 1-2 2H4a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h5l2 3h9a2 2 0 0 1 2 2z"/>',
  plus: '<path d="M12 5v14M5 12h14"/>',
  back: '<path d="M19 12H5M12 19l-7-7 7-7"/>',
  appearance: '<circle cx="12" cy="12" r="9"/><path d="M12 3a9 9 0 0 0 0 18Z" fill="currentColor"/>',
  tabs: '<rect x="3" y="7" width="18" height="13" rx="2"/><path d="M3 11h18M7 7V4h6v3"/>',
  find: '<circle cx="11" cy="11" r="7"/><path d="m20 20-3.5-3.5"/>',
};
const svg = (name) => { const s = document.createElementNS('http://www.w3.org/2000/svg', 'svg'); s.setAttribute('viewBox', '0 0 24 24'); s.setAttribute('fill', 'none'); s.setAttribute('stroke', 'currentColor'); s.setAttribute('stroke-width', '2'); s.setAttribute('stroke-linecap', 'round'); s.setAttribute('stroke-linejoin', 'round'); s.innerHTML = I[name]; return s; };

const SECTIONS = [
  ['general', 'General', '#64748B'], ['appearance', 'Appearance', '#6366F1'], ['tabs', 'Tabs', '#F59E0B'],
  ['privacy', 'Privacy & security', '#10B981'], ['passwords', 'Passwords', '#EF4444'], ['bookmarks', 'Bookmarks', '#3B82F6'],
  ['history', 'History', '#8B5CF6'], ['sites', 'Sites', '#06B6D4'], ['shortcuts', 'Search shortcuts', '#EC4899'],
  ['apps', 'Installed apps', '#0EA5E9'], ['extensions', 'Extensions', '#14B8A6'], ['docs', 'Help & docs', '#84CC16'], ['about', 'About Drift', '#6B7280'],
];
const ACCENTS = ['#8B5CF6', '#3B82F6', '#06B6D4', '#10B981', '#84CC16', '#F59E0B', '#F97316', '#EF4444', '#EC4899'];
let S = null;       // settings payload
let focusHost = ''; // sites#host
let look = null;    // "Make it yours" in Appearance

const findBox = h('input', { type: 'search', placeholder: 'Search settings', spellcheck: 'false' });
$('#nav').replaceChildren(h('div', { class: 'find' }, svg('find'), findBox));
SECTIONS.forEach(([id, label, c], i) => {
  if (i === 3 || i === 10) $('#nav').append(h('div', { class: 'sep' }));
  $('#nav').append(h('a', { href: `#${id}`, 'data-s': id }, h('span', { class: 'ic', style: { '--ic': c } }, svg(id)), label));
});
const isMac = document.documentElement.dataset.platform === 'mac';
$('#nav').append(h('div', { class: 'foot' }, `Everything here is stored on this ${isMac ? 'Mac' : 'PC'} only. Drift has no account and sends no telemetry.`));

// Search: shows every matching setting from General, Appearance, Tabs and Privacy at once.
findBox.addEventListener('input', () => {
  const q = findBox.value.trim().toLowerCase();
  document.body.classList.toggle('searching', !!q);
  $$('section.cfg .row, section.cfg .pickrow').forEach((r) => r.classList.toggle('hide', !!q && !r.textContent.toLowerCase().includes(q)));
  $$('section.cfg .block').forEach((b) => {
    const title = (b.querySelector('.bt') || {}).textContent || '';
    const hit = !q || title.toLowerCase().includes(q);
    if (hit && q) $$('.row, .pickrow', b).forEach((r) => r.classList.remove('hide'));
    b.classList.toggle('hide', !!q && !hit && !$$('.row, .pickrow', b).some((r) => !r.classList.contains('hide')));
  });
  $$('section.cfg').forEach((sec) => sec.classList.toggle('hide', !!q && !$$('.block', sec).some((b) => !b.classList.contains('hide'))));
  $('#content').scrollTop = 0;
});

function show(id) {
  const [sec, arg] = (id || 'general').split('?');
  if (!SECTIONS.some(([s]) => s === sec)) return show('general');
  focusHost = arg ? decodeURIComponent(arg) : '';
  $$('section').forEach((s) => s.classList.toggle('on', s.id === sec));
  $$('#nav a').forEach((a) => a.classList.toggle('on', a.dataset.s === sec));
  $('#content').scrollTop = 0;
  ({ passwords: () => Drift.send('pw-list'), bookmarks: () => { Drift.send('bm-list'); Drift.send('bm-sources'); },
     history: () => Drift.send('hist-list', { q: '' }), sites: () => Drift.send('sites-list'),
     apps: () => Drift.send('apps-list'), extensions: () => Drift.send('ext-list'),
     about: () => Drift.send('memory'), docs: () => renderDocs(focusHost) }[sec] || (() => {}))();
}
addEventListener('hashchange', () => show(location.hash.slice(1)));

const set = (key, value) => Drift.send('set', { key, value });
function toggleRow(key, title, sub, onChange) {
  const input = h('input', { type: 'checkbox' });
  input.checked = !!S.settings[key];
  input.onchange = () => { set(key, input.checked); onChange && onChange(input.checked); };
  return h('label', { class: 'row' }, h('div', { class: 'txt' }, h('b', {}, title), h('small', {}, sub)), h('span', { class: 'switch' }, input, h('span')));
}
function row(title, sub, control) {
  return h('div', { class: 'row' }, h('div', { class: 'txt' }, h('b', {}, title), sub ? h('small', {}, sub) : null), control);
}
function group(title, ...rows) { return h('div', { class: 'group' }, title ? h('h3', {}, title) : null, ...rows); }
/** A heading above a card of rows, like Windows 11 and Ardia lay settings out. */
function block(title, sub, ...rows) {
  return h('div', { class: 'block' }, h('h3', { class: 'bt' }, title), sub ? h('div', { class: 'bsub' }, sub) : null, h('div', { class: 'group' }, ...rows));
}
/** Big picture choices: [value, name, description, preview]. */
function picks(cols, items, current, onPick) {
  const grid = h('div', { class: 'cards pickrow', style: { gridTemplateColumns: `repeat(${cols}, 1fr)` } });
  const draw = (cur) => grid.replaceChildren(...items.map(([v, name, desc, pv]) =>
    h('button', { class: `pick${v === cur ? ' on' : ''}`, onclick: () => { draw(v); onPick(v); } }, pv(), h('span', { class: 'nm' }, name), desc ? h('span', { class: 'ds' }, desc) : null)));
  draw(current);
  return grid;
}
const pv = (cls, ...parts) => () => h('div', { class: `pv ${cls || ''}` }, ...parts.map(([tag, st, c]) => h(tag, { class: c || '', style: st })));
function rangeRow(title, sub, key, min, max, unit) {
  const out = h('output', {}, `${S.settings[key]} ${unit}`);
  const r = h('input', { type: 'range', min, max, value: S.settings[key] });
  r.oninput = () => { out.textContent = `${r.value} ${unit}`; set(key, Number(r.value)); };
  return row(title, sub, h('div', { class: 'rng' }, r, out));
}
function selectRow(title, sub, key, options) {
  const sel = h('select', {}, ...options.map(([v, l]) => { const o = h('option', { value: v }, l); if (S.settings[key] === v) o.selected = true; return o; }));
  sel.onchange = () => set(key, sel.value === 'true' ? true : sel.value === 'false' ? false : sel.value);
  return row(title, sub, sel);
}
function iconBtn(name, title, onclick, red) { return h('button', { class: `icon-btn${red ? ' red' : ''}`, title, onclick }, svg(name)); }
function when(d) { if (!d) return ''; const t = new Date(d); return isNaN(t) ? '' : t.toLocaleString([], { dateStyle: 'medium', timeStyle: 'short' }); }

// ───────────── General ─────────────
function renderGeneral() {
  const st = S.settings;
  const name = h('input', { type: 'text', value: st.userName, placeholder: 'Your name', maxlength: 40 });
  name.onchange = () => set('userName', name.value);
  const engine = h('select', {}, ...S.engines.map((e) => { const o = h('option', { value: e.id }, e.name + (e.private ? '  ·  private' : '')); if (e.id === st.searchEngine) o.selected = true; return o; }));
  engine.onchange = () => set('searchEngine', engine.value);
  const restore = h('select', {}, h('option', { value: 'true' }, 'Reopen my tabs'), h('option', { value: 'false' }, 'Start fresh'));
  restore.value = String(st.restoreTabs !== false);
  restore.onchange = () => set('restoreTabs', restore.value === 'true');

  $('#general').replaceChildren(
    h('h2', {}, 'General'), h('p', { class: 'lead' }, 'Startup, downloads and search.'),
    block('Default browser', null,
      row('Default browser', 'Open links from other apps in Drift. Windows asks you to confirm in Settings → Apps → Default apps.',
        h('button', { class: 'btn primary', onclick: () => Drift.send('default-browser') }, 'Make Drift the default'))),
    block('Starting and closing', null,
      row('When Drift opens', 'Pinned tabs and spaces always come back.', restore),
      toggleRow('confirmCloseMany', 'Ask before closing a window with several tabs', 'So one stray click doesn’t close everything.'),
      S.packaged ? null : (() => {
        const c = h('input', { type: 'checkbox' }); c.checked = !!S.openAtLogin;
        c.onchange = () => set('openAtLogin', c.checked);
        return h('label', { class: 'row' }, h('div', { class: 'txt' }, h('b', {}, 'Open Drift when you sign in to Windows'), h('small', {}, 'Starts minimised, so your tabs are ready when you need them.')), h('span', { class: 'switch' }, c, h('span')));
      })(),
      row('Your name', 'Used for the greeting on new tabs.', name)),
    block('Updates', S.packaged ? 'This copy of Drift comes from the Microsoft Store, which keeps it up to date.' : null,
      ...(S.packaged ? [] : [
        updateRow(),
        toggleRow('autoCheckUpdates', 'Check for updates automatically', 'Asks driftbrowser.github.io for the latest version number every few hours. Nothing about you is sent.'),
        toggleRow('autoInstallUpdates', 'Download and install updates automatically', 'Gets new versions in the background and installs them when you close Drift. Your tabs and data stay as they are.'),
      ])),
    block('Downloads', null,
      row('Downloads folder', st.downloadFolder || S.defaultDownloads || 'Downloads',
        h('button', { class: 'btn', onclick: () => Drift.send('download-folder') }, 'Change…')),
      toggleRow('askWhereToSave', 'Ask where to save each file', 'Shows a Save dialog for every download.'),
      toggleRow('downloadBoost', 'Download boost', 'Splits compatible downloads across 4 parallel connections for faster speeds.'),
      row('Downloads manager', 'View active transfers, boosted downloads and history.',
        h('button', { class: 'btn', onclick: () => Drift.send('open-downloads') }, 'Open Downloads'))),
    block('Search', null,
      row('Search engine', 'Used in the address bar and on new tabs.', engine),
      toggleRow('searchSuggestions', 'Suggest while typing', 'Shows your engine’s suggestions as you type. What you type is sent to that engine.'),
      row('Search shortcuts', 'Type “yt lo-fi” to search YouTube straight away.', h('a', { class: 'btn', href: '#shortcuts' }, 'Edit…'))),
  );
}

// ───────────── Appearance ─────────────
function renderAppearance() {
  const st = S.settings;
  const sw = h('div', { class: 'swatches' }, ...ACCENTS.map((c) =>
    h('button', { class: `sw${S.accent.toUpperCase() === c ? ' on' : ''}`, style: { '--c': c }, title: c,
      onclick: (e) => { $$('.sw', sw).forEach((x) => x.classList.toggle('on', x === e.currentTarget)); applyTheme(null, c); set('accent', c); } })));
  const wall = h('div', { style: { padding: '4px 20px 18px' } });
  DriftWalls.picker(wall, st.wallpaper, S.theme, (v) => set('wallpaper', v), () => Drift.send('wallpaper-pick'));
  const side = [['i', { left: '10px', top: '14px', width: '22%', height: '6px' }], ['i', { left: '10px', top: '26px', width: '22%', height: '6px' }],
    ['i', { left: '10px', top: '38px', width: '22%', height: '6px' }], ['b', { left: '32%', top: '10px', right: '10px', bottom: '10px' }]];
  const lookBox = h('div', { class: 'lk-host' });
  look = DriftLook.mount(lookBox, { tint: S.tint, tabsOnTop: st.tabsOnTop, sidebarRight: st.sidebarRight });

  $('#appearance').replaceChildren(
    h('h2', {}, 'Appearance'), h('p', { class: 'lead' }, 'Colours, theme and the frame around your pages.'),
    h('div', { class: 'block' }, h('h3', { class: 'bt' }, 'Theme'),
      picks(3, [['system', 'Automatic', 'Follows Windows', pv('auto', ...side)], ['light', 'Light', null, pv('light', ...side)], ['dark', 'Dark', null, pv('dark', ...side)]],
        st.theme, (v) => set('theme', v))),
    h('div', { class: 'block' }, h('h3', { class: 'bt' }, 'Make it yours'), h('div', { class: 'group' }, lookBox)),
    block('Colour', null,
      row('Accent colour', 'Buttons, highlights and the colour of the space you are in.', sw),
      toggleRow('ambientMode', 'Ambient mode', 'The glass around the page softly takes on the colours of the site, video or wallpaper you are looking at.')),
    block('Page frame', null,
      rangeRow('Frame around the page', 'The gap between the page and the window edge.', 'pageFrame', 0, 16, 'pt'),
      rangeRow('Page corners', 'How round the page’s corners are.', 'pageCorners', 0, 20, 'pt')),
    block('Toolbar', null,
      row('Bookmarks bar', 'A strip of your bookmarks under the toolbar.', h('div', { class: 'seg' },
        ...[['always', 'Always'], ['newtab', 'New tab only'], ['never', 'Never']].map(([v, l]) =>
          h('button', { class: (st.bookmarkBar || 'newtab') === v ? 'on' : '', onclick: () => set('bookmarkBar', v) }, l)))),
      row('Glow on the selected tab', 'A soft halo in your accent colour.', h('div', { class: 'seg' },
        ...[['off', 'Off'], ['subtle', 'Subtle'], ['strong', 'Strong']].map(([v, l]) =>
          h('button', { class: (st.tabGlow || 'subtle') === v ? 'on' : '', onclick: () => set('tabGlow', v) }, l)))),
      toggleRow('showFullUrl', 'Show full addresses', 'Shows https:// and everything after the site name in the address bar.')),
    block('New tab wallpaper', 'Solids and gradients change with light and dark. Images are drawn for day and night.', wall),
  );
}

// ───────────── Tabs ─────────────
function renderTabs() {
  const st = S.settings;
  const sleepVal = h('output', {}, `${st.sleepMinutes} min`);
  const sleep = h('input', { type: 'range', min: 1, max: 60, value: st.sleepMinutes });
  sleep.oninput = () => { sleepVal.textContent = `${sleep.value} min`; };
  sleep.onchange = () => set('sleepMinutes', Number(sleep.value));
  const unused = h('select', {}, ...[[0, 'Never'], [12, '12 hours'], [24, '1 day'], [168, '1 week']].map(([v, l]) => {
    const o = h('option', { value: v }, l); if ((st.closeUnusedHours || 0) === v) o.selected = true; return o; }));
  unused.onchange = () => set('closeUnusedHours', Number(unused.value));
  const awake = h('div', { class: 'chips-edit' });
  const drawAwake = () => {
    const list = st.neverSleep || [];
    const inp = h('input', { type: 'text', placeholder: 'Add a site, like music.youtube.com', maxlength: 200 });
    const add = () => { const v = inp.value.trim(); if (!v) return; set('neverSleep', [...list, v]); };
    inp.onkeydown = (e) => { if (e.key === 'Enter') add(); };
    awake.replaceChildren(
      ...list.map((s) => h('span', { class: 'chip' }, s, h('button', { title: `Remove ${s}`, onclick: () => set('neverSleep', list.filter((x) => x !== s)) }, '×'))),
      h('span', { class: 'chip-add' }, inp, h('button', { class: 'btn', onclick: add }, 'Add')));
  };
  drawAwake();
  const bar = (x, hl, gone) => ['i', { left: `${x}%`, top: '12px', width: '18%', height: '8px' }, hl ? 'hl' : gone ? 'gone' : ''];
  const page = ['b', { left: '10px', top: '28px', right: '10px', bottom: '10px' }];
  const vside = [['i', { left: '10px', top: '14px', width: '24%', height: '6px' }], ['i', { left: '10px', top: '26px', width: '24%', height: '6px' }, 'hl'],
    ['i', { left: '10px', top: '38px', width: '24%', height: '6px' }], ['b', { left: '34%', top: '10px', right: '10px', bottom: '10px' }]];
  const htop = [['i', { left: '10px', top: '10px', width: '24%', height: '7px' }], ['i', { left: '37%', top: '10px', width: '24%', height: '7px' }, 'hl'],
    ['i', { left: '64%', top: '10px', width: '24%', height: '7px' }], ['b', { left: '10px', top: '24px', right: '10px', bottom: '10px' }]];

  $('#tabs').replaceChildren(
    h('h2', {}, 'Tabs'), h('p', { class: 'lead' }, 'Where your tabs live and how they behave.'),
    h('div', { class: 'block' }, h('h3', { class: 'bt' }, 'Layout'),
      picks(2, [[false, 'Vertical sidebar', 'Tabs down the side, like Arc', pv('', ...vside)], [true, 'Horizontal row', 'Tabs along the top, like Chrome', pv('', ...htop)]],
        !!st.tabsOnTop, (v) => set('tabsOnTop', v)),
      h('div', { class: 'group' },
        row('Sidebar on the', 'Ctrl+Shift+L switches between side and top tabs.', h('div', { class: 'seg' },
          h('button', { class: st.sidebarRight ? '' : 'on', onclick: () => set('sidebarRight', false) }, 'Left'),
          h('button', { class: st.sidebarRight ? 'on' : '', onclick: () => set('sidebarRight', true) }, 'Right'))))),
    h('div', { class: 'block' }, h('h3', { class: 'bt' }, 'After closing a tab'),
      picks(3, [
        ['left', 'Tab to the left', 'Goes to the tab before it.', pv('', bar(8, true), bar(30, false, true), bar(52), bar(74), page)],
        ['next', 'Next tab', 'Goes to the tab after it.', pv('', bar(8), bar(30, false, true), bar(52, true), bar(74), page)],
        ['previous', 'Previously used tab', 'Goes back to the tab you used before, like Arc.', pv('', bar(8), bar(30, false, true), bar(52), bar(74, true), page)],
      ], st.afterClose || 'next', (v) => set('afterClose', v))),
    block('New tabs', null,
      selectRow('New tabs go', 'Links you open from a page always go right after it.', 'newTabPlace', [['next', 'Next to the current tab'], ['end', 'At the end']]),
      selectRow('Ctrl+Tab goes through tabs', 'Recently used jumps back to the tab you were just on; press again to go further back.', 'tabCycleOrder', [['order', 'In order'], ['recent', 'Recently used first']])),
    block('Saving memory', null,
      row('Tabs nap after', 'A tab you leave alone saves its place and typed text, then frees its memory. It wakes where you left it.', h('div', { class: 'rng' }, sleep, sleepVal)),
      toggleRow('keepActiveTransfersAwake', 'Keep uploading or downloading tabs awake', 'Tabs transferring files stay awake instead of going to sleep.'),
      row('Close tabs you haven’t used for', 'Pinned tabs are never closed. Ctrl+Shift+T brings one back.', unused),
      h('div', { class: 'row col' }, h('div', { class: 'txt' }, h('b', {}, 'Keep these sites awake'), h('small', {}, 'Their tabs never nap or close on their own: music, chat, dashboards.')), awake)),
    block('Video', null,
      toggleRow('autoFloatVideo', 'Float videos when you switch tabs', 'A playing video follows you in a small window above every app.'),
      toggleRow('videoFinder', 'Video finder', 'Spots video files on the pages you visit and lets you save them from the video button in the toolbar. Streaming sites like YouTube and Netflix can’t be saved.')),
  );
}

// ───────────── Privacy ─────────────
function renderPrivacy() {
  const bl = S.blockList;
  const kinds = { history: true, cookies: false, cache: true, downloads: false, autofill: false };
  const boxes = Object.entries({ history: 'History', cookies: 'Cookies & site data (signs you out)', cache: 'Cached files', downloads: 'Download list', autofill: 'Form autofill' }).map(([k, l]) => {
    const c = h('input', { type: 'checkbox' }); c.checked = kinds[k]; c.onchange = () => { kinds[k] = c.checked; };
    return h('label', { class: 'row' }, h('div', { class: 'txt' }, h('b', {}, l)), h('span', { class: 'switch' }, c, h('span')));
  });
  $('#privacy').replaceChildren(
    h('h2', {}, 'Privacy & security'), h('p', { class: 'lead' }, 'Drift blocks first and asks later.'),
    group('Blocking',
      toggleRow('blockAds', 'Block ads and trackers', `${(bl.count || 0).toLocaleString()} domains on the list${bl.updated ? ` · updated ${when(bl.updated)}` : ''}. Turn it off for one site from the lock in the address bar.`),
      toggleRow('updateBlockLists', 'Keep block lists fresh', 'Downloads EasyList, EasyPrivacy and Peter Lowe’s list every few days. Nothing about you is sent.'),
      row('Update the lists now', null, h('button', { class: 'btn', onclick: (e) => { e.target.disabled = true; e.target.textContent = 'Updating…'; Drift.send('lists-update'); } }, 'Update')),
      toggleRow('strictTracking', 'Strict tracking prevention', 'The engine’s own protection, on its strictest level.')),
    group('Connections',
      toggleRow('httpsOnly', 'Secure connections only', 'Upgrades sites to HTTPS. If a site has no secure version, Drift asks first.'),
      toggleRow('smartScreen', 'Phishing and malware warnings', 'Microsoft Defender SmartScreen checks addresses of risky pages and downloads with Microsoft.'),
      toggleRow('offerToSavePasswords', 'Offer to save passwords', 'Passwords are encrypted with your Windows account and never leave this PC.')),
    group('When Drift closes', toggleRow('clearOnExit', 'Clear history, cookies and cache', 'Your tabs stay; you will be signed out of sites.')),
    group('Clear browsing data now', ...boxes,
      h('div', { class: 'row' }, h('div', { class: 'txt' }), h('button', { class: 'btn primary', onclick: () => {
        const k = Object.keys(kinds).filter((x) => kinds[x]);
        if (k.length) Drift.send('clear-data', { kinds: k });
      } }, 'Clear'))),
  );
}
Drift.on('cleared', () => toast('Cleared'));

// ───────────── Passwords ─────────────
let pwItems = [];
let pwNever = [];
const revealed = {};
let pwSelectedId = null;
let pwEditing = false;
let pwAdding = false;

function fmtPwDate(v) {
  if (!v) return '—';
  const d = new Date(v);
  return isNaN(d.getTime()) ? String(v) : d.toLocaleDateString(undefined, { year: 'numeric', month: 'short', day: 'numeric' });
}

function renderPasswords() {
  const isMac = S && S.platform === 'mac';
  const authLabel = isMac ? 'Touch ID' : 'Windows Hello';
  const sec = $('#passwords');

  // Detail view for an existing saved credential (Brave Password Manager style)
  if (pwSelectedId) {
    const entry = pwItems.find((x) => x.id === pwSelectedId);
    if (!entry) { pwSelectedId = null; pwEditing = false; }
    else {
      const host = hostOf(entry.origin);
      const isRevealed = Object.prototype.hasOwnProperty.call(revealed, entry.id);

      const backRow = h('div', { class: 'tools' },
        h('button', { class: 'btn', onclick: () => { delete revealed[entry.id]; pwSelectedId = null; pwEditing = false; renderPasswords(); } }, '← Back to Passwords'),
        h('button', { class: 'btn', onclick: () => Drift.send('open-tab', { url: entry.origin }) }, 'Open website ↗'));

      if (pwEditing) {
        const originIn = h('input', { type: 'text', value: entry.origin, placeholder: 'https://example.com' });
        const userIn = h('input', { type: 'text', value: entry.username || '', placeholder: 'Username or email' });
        const passIn = h('input', { type: 'password', value: isRevealed ? revealed[entry.id] : '', placeholder: 'Leave blank to keep existing password' });
        const card = h('div', { class: 'group' },
          h('div', { class: 'pw-detail-head' },
            h('div', { class: 'letter', style: { '--c': letterColor(host) } }, host.charAt(0).toUpperCase()),
            h('div', { class: 'txt' }, h('h3', {}, `Edit ${host}`), h('small', { class: 'muted' }, `${authLabel} verifies changes`))),
          h('div', { class: 'pw-field' }, h('span', { class: 'lbl' }, 'Website'), originIn),
          h('div', { class: 'pw-field' }, h('span', { class: 'lbl' }, 'Username'), userIn),
          h('div', { class: 'pw-field' }, h('span', { class: 'lbl' }, 'Password'), passIn),
          h('div', { class: 'pw-field', style: { justifyContent: 'flex-end', gap: '8px' } },
            h('button', { class: 'btn', onclick: () => { pwEditing = false; renderPasswords(); } }, 'Cancel'),
            h('button', { class: 'btn primary', onclick: () => {
              Drift.send('pw-update', { id: entry.id, origin: originIn.value.trim(), username: userIn.value, password: passIn.value });
              pwEditing = false;
              renderPasswords();
            } }, 'Save changes')));
        sec.replaceChildren(h('h2', {}, 'Passwords'), h('p', { class: 'lead' }, `Editing saved credential for ${host}`), backRow, card);
        return;
      }

      const detailCard = h('div', { class: 'group' },
        h('div', { class: 'pw-detail-head' },
          h('div', { class: 'letter', style: { '--c': letterColor(host) } }, host.charAt(0).toUpperCase()),
          h('div', { class: 'txt' }, h('h3', {}, host), h('small', { class: 'muted' }, entry.origin)),
          h('div', { class: 'acts', style: { opacity: '1' } },
            h('button', { class: 'btn', onclick: () => { pwEditing = true; renderPasswords(); } }, 'Edit'),
            h('button', { class: 'btn', style: { color: 'var(--danger)' }, onclick: () => {
              if (confirm(`Delete the saved password for ${host}?`)) {
                Drift.send('pw-delete', { id: entry.id });
                delete revealed[entry.id];
                pwSelectedId = null;
                renderPasswords();
              }
            } }, 'Delete'))),
        h('div', { class: 'pw-field' },
          h('span', { class: 'lbl' }, 'Website'),
          h('span', { class: 'val' }, entry.origin),
          iconBtn('copy', 'Copy website URL', () => Drift.send('pw-copy-origin', { id: entry.id })),
          iconBtn('open', 'Open website', () => Drift.send('open-tab', { url: entry.origin }))),
        h('div', { class: 'pw-field' },
          h('span', { class: 'lbl' }, 'Username'),
          h('span', { class: 'val' }, entry.username || '(none)'),
          entry.username ? iconBtn('copy', 'Copy username', () => Drift.send('pw-copy-user', { id: entry.id })) : null),
        h('div', { class: 'pw-field' },
          h('span', { class: 'lbl' }, 'Password'),
          h('span', { class: 'val pw' }, isRevealed ? revealed[entry.id] : '••••••••••••'),
          iconBtn('eye', isRevealed ? 'Hide password' : `Show password (${authLabel})`, () => {
            if (isRevealed) { delete revealed[entry.id]; renderPasswords(); }
            else Drift.send('pw-reveal', { id: entry.id });
          }),
          iconBtn('copy', `Copy password (${authLabel})`, () => Drift.send('pw-copy', { id: entry.id }))),
        h('div', { class: 'pw-meta-row' },
          h('span', {}, `Saved: ${fmtPwDate(entry.created)}`),
          h('span', {}, `Last used: ${fmtPwDate(entry.lastUsed)}`)));

      sec.replaceChildren(
        h('h2', {}, 'Passwords'),
        h('p', { class: 'lead' }, `Encrypted with ${isMac ? 'macOS Keychain & CryptoKit' : 'Windows DPAPI'} · ${authLabel} protects reveal & copy`),
        backRow,
        detailCard);
      return;
    }
  }

  const addPanel = pwAdding ? (() => {
    const oIn = h('input', { type: 'text', placeholder: 'Website URL (e.g. https://github.com)' });
    const uIn = h('input', { type: 'text', placeholder: 'Username or email' });
    const pIn = h('input', { type: 'password', placeholder: 'Password' });
    return h('div', { class: 'bm-form' },
      h('b', { style: { fontSize: '14px' } }, 'Add a new password'),
      h('div', { class: 'bm-form-grid' },
        h('label', {}, 'Website', oIn),
        h('label', {}, 'Username', uIn)),
      h('label', {}, 'Password', pIn),
      h('div', { style: { display: 'flex', gap: '8px', justifyContent: 'flex-end' } },
        h('button', { class: 'btn', onclick: () => { pwAdding = false; renderPasswords(); } }, 'Cancel'),
        h('button', { class: 'btn primary', onclick: () => {
          if (!oIn.value.trim() || !pIn.value) { toast('Enter both website and password'); return; }
          Drift.send('pw-add', { origin: oIn.value.trim(), username: uIn.value, password: pIn.value });
          pwAdding = false;
        } }, 'Save password')));
  })() : null;

  const q = h('input', { type: 'search', class: 'search', placeholder: 'Search passwords by website or username' });
  const list = h('div', { class: 'list' });
  const draw = () => {
    const f = q.value.toLowerCase();
    const items = pwItems.filter((p) => !f || p.origin.toLowerCase().includes(f) || (p.username || '').toLowerCase().includes(f));
    list.replaceChildren(...(items.length ? items.map((p, i) => {
      const host = hostOf(p.origin);
      const pw = h('span', { class: 'pw' }, revealed[p.id] ?? '••••••••••');
      return h('div', {
        class: 'item pw-row',
        style: { animationDelay: `${Math.min(i, 20) * 20}ms` },
        onclick: () => { pwSelectedId = p.id; pwEditing = false; renderPasswords(); },
      },
        h('div', { class: 'letter', style: { '--c': letterColor(host) } }, host.charAt(0).toUpperCase()),
        h('div', { class: 'txt' }, h('b', {}, host), h('small', {}, p.username || '(no username)')),
        pw,
        h('div', { class: 'acts', onclick: (e) => e.stopPropagation() },
          iconBtn('eye', `Show (${authLabel})`, () => { if (revealed[p.id]) { delete revealed[p.id]; draw(); } else Drift.send('pw-reveal', { id: p.id }); }),
          iconBtn('copy', `Copy (${authLabel})`, () => Drift.send('pw-copy', { id: p.id })),
          iconBtn('trash', 'Delete', () => { if (confirm(`Delete the saved password for ${host}?`)) Drift.send('pw-delete', { id: p.id }); }, true)),
        h('span', { class: 'pw-chev', title: 'View details' }, '›'));
    }) : [h('div', { class: 'empty' }, pwItems.length ? 'No match.' : 'No saved passwords yet. Sign in somewhere or click Add password.')]));
  };
  q.oninput = draw;
  const never = pwNever.length ? group('Never offered on', ...pwNever.map((o) => h('div', { class: 'item' },
    h('div', { class: 'txt' }, h('b', {}, hostOf(o))), h('button', { class: 'btn ghost', onclick: () => Drift.send('never-remove', { origin: o }) }, 'Remove')))) : null;

  sec.replaceChildren(
    h('h2', {}, 'Passwords'),
    h('p', { class: 'lead' }, `${pwItems.length} saved · click any row to inspect website, username & password · protected by ${authLabel}`),
    h('div', { class: 'tools' },
      h('button', { class: 'btn primary', onclick: () => { pwAdding = !pwAdding; renderPasswords(); } }, '+ Add password'),
      h('button', { class: 'btn', onclick: () => Drift.send('pw-import') }, 'Import from CSV…')),
    addPanel,
    q, h('div', { class: 'group' }, list), never,
  );
  draw();
  renderPasswords.redraw = draw;
}
Drift.on('pw-list', (m) => { pwItems = m.items || []; pwNever = m.never || []; renderPasswords(); });
Drift.on('pw-revealed', (m) => {
  revealed[m.id] = m.password;
  if (pwSelectedId === m.id) renderPasswords();
  else renderPasswords.redraw && renderPasswords.redraw();
  setTimeout(() => {
    delete revealed[m.id];
    if (pwSelectedId === m.id) renderPasswords();
    else renderPasswords.redraw && renderPasswords.redraw();
  }, 20000);
});
Drift.on('pw-imported', (m) => {
  if (!m.hasFile) return;
  toast(`${m.added} added, ${m.updated} updated`);
  if (confirm('Imported. That CSV file holds every password in plain text.\n\nDelete it now?')) Drift.send('pw-delete-csv');
});
Drift.on('csv-deleted', (m) => toast(m.ok ? 'CSV file deleted' : "Couldn't delete the CSV. Please delete it yourself."));

// ───────────── Bookmarks (Brave-style manager) ─────────────
let bmItems = [];
let bmFolders = [];
let bmSources = [];
let bmSelectedFolder = '*'; // '*' = All bookmarks | '' = Bookmarks bar root | 'Folder/Sub'
let bmEditingId = null;
let bmAdding = false;
let bmFolderAdding = false;
let bmRenamingFolder = null;
let bmShowImport = false;
let bmDragId = null;

function bmIcon(b, host) {
  return b.icon ? h('img', { class: 'bm-fav', src: b.icon, alt: '' })
    : h('div', { class: 'letter', style: { '--c': letterColor(host), width: '26px', height: '26px', borderRadius: '8px', fontSize: '12px' } }, host.charAt(0).toUpperCase());
}

function bmAllFolderPaths() {
  const set = new Set(bmFolders || []);
  for (const b of bmItems) {
    const f = (b.folder || '').trim();
    if (!f) continue;
    const parts = f.split('/').filter(Boolean);
    for (let i = 1; i <= parts.length; i++) set.add(parts.slice(0, i).join('/'));
  }
  return [...set].sort((a, b) => a.localeCompare(b, undefined, { sensitivity: 'base' }));
}

function bmFolderOptions(selected) {
  const opts = [h('option', { value: '', selected: !selected }, 'Bookmarks Bar (top level)')];
  for (const f of bmAllFolderPaths()) {
    opts.push(h('option', { value: f, selected: selected === f }, f.split('/').join(' › ')));
  }
  return opts;
}

function bmRow(b, i, showFolder) {
  const host = hostOf(b.url);
  const moveSel = h('select', {
    class: 'bm-move-sel',
    title: 'Move to folder',
    onchange: (e) => Drift.send('bm-move', { id: b.id, folder: e.target.value }),
  }, ...bmFolderOptions(b.folder || ''));

  return h('div', {
    class: 'item',
    draggable: 'true',
    style: { animationDelay: `${Math.min(i, 20) * 12}ms` },
    ondragstart: (e) => { bmDragId = b.id; e.dataTransfer?.setData('text/plain', b.id); },
    ondragend: () => { bmDragId = null; },
  },
    bmIcon(b, host),
    h('div', { class: 'txt' },
      h('b', {}, b.title || host),
      h('small', {},
        showFolder && b.folder ? h('span', { class: 'bm-chip' }, b.folder.split('/').join(' › ')) : null,
        b.url || host)),
    moveSel,
    h('div', { class: 'acts' },
      iconBtn('edit', 'Edit bookmark name, URL or folder', () => { bmAdding = false; bmEditingId = bmEditingId === b.id ? null : b.id; renderBookmarks(); }),
      iconBtn('copy', 'Copy link', () => Drift.send('bm-copy', { id: b.id })),
      iconBtn('open', 'Open in a new tab', () => Drift.send('open-tab', { url: b.url })),
      iconBtn('trash', 'Delete bookmark', () => Drift.send('bm-delete', { id: b.id }), true)));
}

function renderBookmarks() {
  const folders = bmAllFolderPaths();
  if (bmSelectedFolder !== '*' && bmSelectedFolder !== '' && !folders.includes(bmSelectedFolder)) {
    bmSelectedFolder = '*';
  }
  const q = h('input', { type: 'search', class: 'search', placeholder: 'Search bookmarks by name, URL, or folder' });
  const mainPane = h('div', {});

  const makeDropHandlers = (targetFolder) => ({
    ondragover: (e) => { e.preventDefault(); e.currentTarget.classList.add('drop-on'); },
    ondragleave: (e) => { e.currentTarget.classList.remove('drop-on'); },
    ondrop: (e) => {
      e.preventDefault();
      e.currentTarget.classList.remove('drop-on');
      const id = bmDragId || e.dataTransfer?.getData('text/plain');
      if (id) Drift.send('bm-move', { id, folder: targetFolder });
    },
  });

  const treeRows = [
    h('div', {
      class: `bm-trow${bmSelectedFolder === '*' ? ' on' : ''}`,
      onclick: () => { bmSelectedFolder = '*'; renderBookmarks(); },
    }, svg('bookmarks'), h('span', { class: 't-lbl' }, 'All Bookmarks'), h('span', { class: 't-cnt' }, String(bmItems.length))),
    h('div', {
      class: `bm-trow${bmSelectedFolder === '' ? ' on' : ''}`,
      onclick: () => { bmSelectedFolder = ''; renderBookmarks(); },
      ...makeDropHandlers(''),
    }, svg('folder'), h('span', { class: 't-lbl' }, 'Bookmarks Bar'),
      h('span', { class: 't-cnt' }, String(bmItems.filter((b) => !(b.folder || '')).length))),
  ];

  for (const f of folders) {
    const parts = f.split('/');
    const depth = parts.length - 1;
    const count = bmItems.filter((b) => (b.folder || '') === f || (b.folder || '').startsWith(`${f}/`)).length;

    if (bmRenamingFolder === f) {
      const rnIn = h('input', { type: 'text', value: parts[parts.length - 1], style: { flex: '1', minWidth: '0', padding: '4px 8px', fontSize: '12.5px' } });
      const commit = () => {
        const clean = rnIn.value.trim().replace(/[\\/]+/g, '');
        if (clean) {
          const newPath = parts.slice(0, -1).concat(clean).join('/');
          Drift.send('bm-folder-rename', { oldPath: f, newPath });
          if (bmSelectedFolder === f) bmSelectedFolder = newPath;
        }
        bmRenamingFolder = null;
        renderBookmarks();
      };
      rnIn.onkeydown = (e) => { if (e.key === 'Enter') commit(); if (e.key === 'Escape') { bmRenamingFolder = null; renderBookmarks(); } };
      treeRows.push(h('div', { class: 'bm-trow', style: { paddingLeft: `${10 + depth * 14}px` } },
        rnIn, h('button', { class: 'btn', style: { padding: '4px 8px', fontSize: '11.5px' }, onclick: commit }, 'Save')));
      continue;
    }

    const editBtn = h('button', { class: 'bm-mini', title: 'Rename folder', onclick: (e) => { e.stopPropagation(); bmRenamingFolder = f; renderBookmarks(); } }, svg('edit'));
    const delBtn = h('button', { class: 'bm-mini red', title: 'Delete folder', onclick: (e) => {
      e.stopPropagation();
      const hasInside = count > 0;
      const msg = hasInside ? `Delete folder “${parts[parts.length - 1]}”? Its ${count} bookmark(s) will move out to the parent folder.` : `Delete empty folder “${parts[parts.length - 1]}”?`;
      if (confirm(msg)) {
        if (bmSelectedFolder === f || bmSelectedFolder.startsWith(`${f}/`)) bmSelectedFolder = '*';
        Drift.send('bm-folder-delete', { path: f, deleteItems: false });
      }
    } }, svg('trash'));

    treeRows.push(h('div', {
      class: `bm-trow${bmSelectedFolder === f ? ' on' : ''}`,
      style: { paddingLeft: `${10 + depth * 14}px` },
      onclick: () => { bmSelectedFolder = f; renderBookmarks(); },
      ...makeDropHandlers(f),
    },
      svg('folder'),
      h('span', { class: 't-lbl', title: f }, parts[parts.length - 1]),
      h('span', { class: 't-cnt' }, String(count)),
      h('div', { class: 't-acts' }, editBtn, delBtn)));
  }

  const newFolderForm = bmFolderAdding ? (() => {
    const parent = bmSelectedFolder === '*' ? '' : bmSelectedFolder;
    const fIn = h('input', { type: 'text', placeholder: parent ? `New subfolder in ${parent}` : 'Folder name (e.g. Work or Work/Docs)' });
    const create = () => {
      const raw = fIn.value.trim();
      if (!raw) return;
      const full = parent ? `${parent}/${raw}` : raw;
      Drift.send('bm-folder-add', { path: full });
      bmFolderAdding = false;
      bmSelectedFolder = full.split('/').map((s) => s.trim()).filter(Boolean).join('/');
    };
    fIn.onkeydown = (e) => { if (e.key === 'Enter') create(); if (e.key === 'Escape') { bmFolderAdding = false; renderBookmarks(); } };
    return h('div', { class: 'bm-form' },
      h('b', { style: { fontSize: '13.5px' } }, parent ? `New folder inside “${parent.split('/').join(' › ')}”` : 'Create new bookmark folder'),
      h('div', { style: { display: 'flex', gap: '8px' } }, fIn,
        h('button', { class: 'btn primary', onclick: create }, 'Create'),
        h('button', { class: 'btn', onclick: () => { bmFolderAdding = false; renderBookmarks(); } }, 'Cancel')));
  })() : null;

  const bmEditor = (bmAdding || bmEditingId) ? (() => {
    const existing = bmEditingId ? bmItems.find((x) => x.id === bmEditingId) : null;
    if (bmEditingId && !existing) { bmEditingId = null; return null; }
    const titleIn = h('input', { type: 'text', value: existing ? existing.title : '', placeholder: 'Bookmark name' });
    const urlIn = h('input', { type: 'text', value: existing ? existing.url : '', placeholder: 'https://example.com' });
    const defaultFolder = existing ? (existing.folder || '') : (bmSelectedFolder === '*' ? '' : bmSelectedFolder);
    const folderSel = h('select', {}, ...bmFolderOptions(defaultFolder));
    const save = () => {
      if (!urlIn.value.trim()) { toast('Enter a valid URL'); return; }
      if (existing) {
        Drift.send('bm-edit', { id: existing.id, title: titleIn.value.trim(), url: urlIn.value.trim(), folder: folderSel.value });
        bmEditingId = null;
      } else {
        Drift.send('bm-add', { title: titleIn.value.trim(), url: urlIn.value.trim(), folder: folderSel.value });
        bmAdding = false;
      }
      renderBookmarks();
    };
    return h('div', { class: 'bm-form' },
      h('b', { style: { fontSize: '14px' } }, existing ? 'Edit bookmark' : 'Add bookmark'),
      h('div', { class: 'bm-form-grid' },
        h('label', {}, 'Name', titleIn),
        h('label', {}, 'Folder', folderSel)),
      h('label', {}, 'URL', urlIn),
      h('div', { style: { display: 'flex', gap: '8px', justifyContent: 'flex-end' } },
        h('button', { class: 'btn', onclick: () => { bmAdding = false; bmEditingId = null; renderBookmarks(); } }, 'Cancel'),
        h('button', { class: 'btn primary', onclick: save }, existing ? 'Save changes' : 'Add bookmark')));
  })() : null;

  const drawList = () => {
    const f = q.value.toLowerCase();
    let list;
    let crumbText = 'All Bookmarks';
    if (f) {
      list = bmItems.filter((b) => (b.title || '').toLowerCase().includes(f) || b.url.toLowerCase().includes(f) || (b.folder || '').toLowerCase().includes(f)).slice(0, 600);
      crumbText = `Search results (${list.length})`;
    } else if (bmSelectedFolder === '*') {
      list = bmItems;
      crumbText = `All Bookmarks (${list.length})`;
    } else if (bmSelectedFolder === '') {
      list = bmItems.filter((b) => !(b.folder || ''));
      crumbText = `Bookmarks Bar (${list.length})`;
    } else {
      list = bmItems.filter((b) => (b.folder || '') === bmSelectedFolder);
      crumbText = `${bmSelectedFolder.split('/').join(' › ')} (${list.length})`;
    }

    mainPane.replaceChildren(
      h('div', { class: 'bm-bar' },
        h('span', { class: 'bm-crumb' }, crumbText),
        h('span', { class: 'muted', style: { fontSize: '12px' } }, 'Tip: Drag a bookmark onto any folder on the left to move it')),
      h('div', { class: 'group' },
        h('div', { class: 'list' }, ...(list.length ? list.map((b, i) => bmRow(b, i, bmSelectedFolder === '*' || !!f))
          : [h('div', { class: 'empty' }, f ? 'No bookmarks match that search.' : 'This folder has no bookmarks yet. Add one above or drag a bookmark here.')]))));
  };
  q.oninput = drawList;

  const importBox = bmShowImport ? group('Import bookmarks', h('div', { class: 'chips' },
    ...bmSources.map((s) => h('button', { class: 'btn', onclick: (e) => { e.target.disabled = true; Drift.send('bm-import', { id: s.id }); } }, `From ${s.name}`)),
    h('button', { class: 'btn ghost', onclick: () => Drift.send('bm-import', { id: 'html' }) }, 'From an HTML file…'))) : null;

  $('#bookmarks').replaceChildren(
    h('h2', {}, 'Bookmarks'),
    h('p', { class: 'lead' }, `${bmItems.length} saved · ${folders.length} folder${folders.length === 1 ? '' : 's'} · organize, edit & drag into folders`),
    h('div', { class: 'tools' },
      h('button', { class: 'btn primary', onclick: () => { bmEditingId = null; bmAdding = !bmAdding; renderBookmarks(); } }, '+ Add bookmark'),
      h('button', { class: 'btn', onclick: () => { bmFolderAdding = !bmFolderAdding; renderBookmarks(); } }, '+ New folder'),
      h('button', { class: 'btn', onclick: () => { bmShowImport = !bmShowImport; renderBookmarks(); } }, bmShowImport ? 'Hide import' : 'Import…')),
    importBox,
    newFolderForm,
    bmEditor,
    q,
    h('div', { class: 'bm-shell' },
      h('div', { class: 'bm-tree' }, ...treeRows),
      mainPane),
  );
  drawList();
}
Drift.on('bm-list', (m) => { bmItems = m.items || []; bmFolders = m.folders || []; renderBookmarks(); });
Drift.on('bm-sources', (m) => { bmSources = m.items || []; renderBookmarks(); });
Drift.on('bm-imported', (m) => { toast(m.text); $$('#bookmarks .btn').forEach((b) => { b.disabled = false; }); });

// ───────────── History ─────────────
let histTimer = 0;
function renderHistory(m) {
  const q = $('#hq') || h('input', { id: 'hq', type: 'search', class: 'search', placeholder: 'Search history' });
  q.oninput = () => { clearTimeout(histTimer); histTimer = setTimeout(() => Drift.send('hist-list', { q: q.value }), 180); };
  const items = (m && m.items) || [];
  let lastDay = '';
  const rows = [];
  items.forEach((x, i) => {
    const d = new Date(x.last);
    const day = d.toLocaleDateString([], { weekday: 'long', month: 'long', day: 'numeric' });
    if (day !== lastDay) { rows.push(h('h3', { style: { padding: '16px 20px 4px' } }, day)); lastDay = day; }
    const host = hostOf(x.url);
    const it = h('div', { class: 'item', style: { animationDelay: `${Math.min(i, 20) * 12}ms` } },
      h('small', { class: 'muted', style: { width: '48px' } }, d.toLocaleTimeString([], { hour: '2-digit', minute: '2-digit' })),
      h('div', { class: 'letter', style: { '--c': letterColor(host), width: '26px', height: '26px', borderRadius: '8px', fontSize: '12px' } }, host.charAt(0).toUpperCase()),
      h('div', { class: 'txt' }, h('b', {}, x.title || host), h('small', {}, host)),
      h('div', { class: 'acts' },
        iconBtn('open', 'Open in a new tab', () => Drift.send('open-tab', { url: x.url })),
        iconBtn('trash', 'Remove from history', () => { Drift.send('hist-delete', { url: x.url }); it.remove(); }, true)));
    rows.push(it);
  });
  const focused = document.activeElement === q;
  $('#history').replaceChildren(
    h('h2', {}, 'History'), h('p', { class: 'lead' }, `${(m && m.total) || 0} pages remembered, on this PC only`),
    h('div', { class: 'tools' }, h('button', { class: 'btn', onclick: () => { if (confirm('Clear all history?')) { Drift.send('clear-data', { kinds: ['history'] }); setTimeout(() => Drift.send('hist-list', { q: '' }), 300); } } }, 'Clear all history')),
    q, h('div', { class: 'group' }, ...(rows.length ? rows : [h('div', { class: 'empty' }, 'Nothing here.')])),
  );
  if (focused) q.focus();
}
Drift.on('hist-list', renderHistory);

// ───────────── Sites ─────────────
function renderSites(m) {
  const items = (m && m.items) || [];
  if (focusHost && !items.some((x) => x.host === focusHost)) items.unshift({ host: focusHost, zoom: 1, css: '', hidden: 0, allowAds: false, allowHttp: false });
  const rows = items.map((s) => {
    const css = h('textarea', { spellcheck: 'false', placeholder: '/* Your own CSS for this site, e.g. */\nbody { font-size: 18px; }\n.cookie-banner { display: none !important; }' });
    css.value = s.css || '';
    const editor = h('div', { class: `site-css${s.host === focusHost ? ' open' : ''}` }, css,
      h('div', { style: { display: 'flex', gap: '8px', marginTop: '8px' } },
        h('button', { class: 'btn primary', onclick: () => { Drift.send('site-set', { host: s.host, css: css.value }); toast('Style saved, live on open tabs'); } }, 'Save style')));
    const ads = h('input', { type: 'checkbox' }); ads.checked = !s.allowAds;
    ads.onchange = () => Drift.send('site-set', { host: s.host, allowAds: !ads.checked });
    const bits = [s.zoom !== 1 ? `zoom ${Math.round(s.zoom * 100)}%` : null, s.hidden ? `${s.hidden} hidden` : null, s.css ? 'own style' : null, s.allowHttp ? 'insecure allowed' : null].filter(Boolean);
    return h('div', {},
      h('div', { class: 'item' },
        h('div', { class: 'letter', style: { '--c': letterColor(s.host) } }, s.host.replace(/^www\./, '').charAt(0).toUpperCase()),
        h('div', { class: 'txt' }, h('b', {}, s.host), h('small', {}, bits.join(' · ') || 'default')),
        h('label', { title: 'Block ads here', style: { display: 'flex', alignItems: 'center', gap: '8px', fontSize: '12px', color: 'var(--dim)' } }, 'Block ads', h('span', { class: 'switch' }, ads, h('span'))),
        h('div', { class: 'acts' },
          iconBtn('edit', 'Your own style', () => editor.classList.toggle('open')),
          s.hidden ? iconBtn('eye', 'Show hidden items again', () => Drift.send('site-set', { host: s.host, clearHidden: true })) : null,
          iconBtn('trash', 'Reset this site', () => Drift.send('site-delete', { host: s.host }), true))),
      editor);
  });
  $('#sites').replaceChildren(
    h('h2', {}, 'Sites'), h('p', { class: 'lead' }, 'Zoom, hidden items, ad blocking and your own style, remembered per site.'),
    h('div', { class: 'group' }, ...(rows.length ? rows : [h('div', { class: 'empty' }, 'Sites you customise appear here.')])),
  );
}
Drift.on('sites-list', renderSites);

// ───────────── Shortcuts ─────────────
function renderShortcuts() {
  const map = { ...S.settings.shortcuts };
  const box = h('div', { class: 'group' }, h('h3', {}, 'Type the keyword, a space, then what to search, e.g. “yt lo-fi”'));
  const draw = () => {
    box.querySelectorAll('.kv').forEach((x) => x.remove());
    Object.entries(map).forEach(([k, v]) => {
      const key = h('input', { type: 'text', value: k });
      const url = h('input', { type: 'text', value: v });
      key.onchange = () => { const nk = key.value.trim().toLowerCase(); delete map[k]; if (nk) map[nk] = url.value; draw(); };
      url.onchange = () => { map[k] = url.value; };
      box.append(h('div', { class: 'kv' }, key, url, iconBtn('trash', 'Remove', () => { delete map[k]; draw(); }, true)));
    });
  };
  draw();
  $('#shortcuts').replaceChildren(
    h('h2', {}, 'Search shortcuts'), h('p', { class: 'lead' }, 'Search a site straight from the address bar. %s is where your words go.'),
    box,
    h('div', { class: 'tools' },
      h('button', { class: 'btn', onclick: () => { let n = 'new'; let i = 1; while (map[n]) n = `new${i++}`; map[n] = 'https://example.com/search?q=%s'; draw(); } }, 'Add shortcut'),
      h('button', { class: 'btn primary', onclick: () => { Drift.send('shortcuts-set', { map }); toast('Shortcuts saved'); } }, 'Save')),
  );
}

// ───────────── Extensions ─────────────
function renderExtensions(m) {
  const items = (m && m.items) || [];
  $('#extensions').replaceChildren(
    h('h2', {}, 'Extensions'),
    h('p', { class: 'lead' }, 'Add extensions straight from the Chrome Web Store: open one and press “Add to Chrome”. Extensions that change pages (styles, readers, helpers) work best; ones that rely on a background worker may only partly work in this engine. Only add extensions you trust, because they can see the pages you visit.'),
    h('div', { class: 'tools' },
      h('button', { class: 'btn primary', onclick: () => Drift.send('ext-store') }, 'Open the Chrome Web Store'),
      h('button', { class: 'btn', disabled: m && !m.ready, onclick: () => Drift.send('ext-add') }, 'Load an unpacked folder…')),
    h('div', { class: 'group' }, ...(items.length ? items.map((e) => {
      const t = h('input', { type: 'checkbox' }); t.checked = e.enabled;
      t.onchange = () => Drift.send('ext-toggle', { id: e.id });
      return h('div', { class: 'item' },
        h('div', { class: 'letter', style: { '--c': letterColor(e.name) } }, (e.name || '?').charAt(0).toUpperCase()),
        h('div', { class: 'txt' }, h('b', {}, e.name), h('small', {}, e.id)),
        h('span', { class: 'switch' }, t, h('span')),
        h('div', { class: 'acts' }, iconBtn('trash', 'Remove', () => Drift.send('ext-remove', { id: e.id }), true)));
    }) : [h('div', { class: 'empty' }, 'No extensions. Unpack one (a folder with manifest.json) and load it here.')])),
  );
}
Drift.on('ext-list', renderExtensions);

// ───────────── Installed Apps ─────────────
function renderApps(m) {
  const items = (m && m.items) || [];
  const nameIn = h('input', { type: 'text', placeholder: 'App name (e.g. YouTube)' });
  const urlIn = h('input', { type: 'url', placeholder: 'https://www.youtube.com', style: { flex: '1', minWidth: '180px' } });
  const install = () => {
    const u = urlIn.value.trim();
    if (!u) return;
    Drift.send('apps-install', { name: nameIn.value.trim(), url: u });
    nameIn.value = '';
    urlIn.value = '';
  };
  $('#apps').replaceChildren(
    h('h2', {}, 'Installed apps'),
    h('p', { class: 'lead' }, 'Turn any website (YouTube, Claude, Netflix, Figma…) into a standalone desktop app window with its own shortcut, using your signed-in Drift session.'),
    block('Install a website as an app', null,
      h('div', { class: 'row', style: { gap: '10px', flexWrap: 'wrap' } },
        nameIn, urlIn, h('button', { class: 'btn primary', onclick: install }, 'Install App'))),
    h('div', { class: 'group' }, ...(items.length ? items.map((a, i) => {
      const host = hostOf(a.url);
      return h('div', { class: 'item', style: { animationDelay: `${Math.min(i, 20) * 15}ms` } },
        h('div', { class: 'letter', style: { '--c': letterColor(host) } }, (a.name || host).charAt(0).toUpperCase()),
        h('div', { class: 'txt' }, h('b', {}, a.name || host), h('small', {}, a.url)),
        h('div', { class: 'acts' },
          iconBtn('open', 'Open app window', () => Drift.send('apps-launch', { id: a.id })),
          iconBtn('trash', 'Uninstall app', () => { if (confirm(`Uninstall ${a.name || host}?`)) Drift.send('apps-remove', { id: a.id }); }, true)));
    }) : [h('div', { class: 'empty' }, 'No installed web apps yet. Visit any site and click "Install as App", or add a URL above.')])),
  );
}
Drift.on('apps-list', renderApps);

// ───────────── About ─────────────
let memTimer = 0;
function renderAbout(m) {
  const total = (m.awake || 0) + (m.asleep || 0) || 1;
  $('#about').replaceChildren(
    h('div', { style: { display: 'flex', alignItems: 'center', gap: '20px', marginBottom: '24px' } },
      h('img', { class: 'about-logo', src: 'logo.png', alt: 'Drift' }),
      h('div', {}, h('h2', { style: { margin: 0 } }, 'Drift'), h('div', { class: 'muted' }, `Version ${S ? S.version : ''} · engine ${m.engine || ''}`))),
    h('div', { class: 'stat-grid' },
      h('div', { class: 'stat' }, h('div', { class: 'n' }, `${m.mb} MB`), h('div', { class: 'l' }, 'memory in use, all of Drift')),
      h('div', { class: 'stat' }, h('div', { class: 'n' }, String(m.awake)), h('div', { class: 'l' }, 'tabs awake')),
      h('div', { class: 'stat' }, h('div', { class: 'n' }, String(m.asleep)), h('div', { class: 'l' }, 'tabs asleep, using no memory'))),
    group('Tabs', h('div', { class: 'bar' },
      h('i', { style: { width: `${(m.awake / total) * 100}%`, background: 'var(--accent)' } }),
      h('i', { style: { width: `${(m.asleep / total) * 100}%`, background: 'color-mix(in srgb, var(--accent) 25%, transparent)' } }))),
    S && !S.packaged ? group('Updates', updateRow()) : null,
    group('Problem reports',
      toggleRow('offerCrashReports', 'Offer to report crashes', 'If Drift crashes, it saves a report on this PC with addresses, names and paths taken out. Next time it opens, one click shows the report as a GitHub issue that you can read before sending. Nothing is sent on its own.'),
      row('Saved reports', S && S.crashes ? `${S.crashes} on this PC` : 'None so far',
        h('div', { style: { display: 'flex', gap: '8px' } },
          h('button', { class: 'btn', onclick: () => Drift.send('crash-folder') }, 'Open folder'),
          S && S.crashes ? h('button', { class: 'btn', onclick: () => Drift.send('crash-report') }, 'Report the latest') : null))),
    group('Your data',
      row('Where Drift keeps its files', S ? S.dataPath : '', h('button', { class: 'btn', onclick: () => Drift.send('data-folder') }, 'Open folder')),
      row('Telemetry', 'None. Drift has no servers and no account.', h('span', { class: 'muted' }, 'Off'))),
    group('Support Drift',
      row('Buy me a coffee', 'Drift is free, with no ads and nothing sold. If it saves you time, a coffee helps keep it going.',
        h('button', { class: 'btn coffee', onclick: () => Drift.send('open-tab', { url: 'https://buymeacoffee.com/haaardikkk' }) }, '☕  Buy me a coffee'))),
  );
  clearTimeout(memTimer);
  if ($('#about').classList.contains('on')) memTimer = setTimeout(() => Drift.send('memory'), 3000);
}
Drift.on('memory', renderAbout);

// ───────────── Updates ─────────────
let upd = { state: 'idle' };
const UPD_TEXT = {
  idle: () => ['', 'Not checked yet'],
  checking: () => ['', 'Checking for updates…'],
  uptodate: () => ['ok', 'Drift is up to date'],
  available: () => ['new', `Drift ${upd.latest} is available`],
  downloading: () => ['new', `Downloading Drift ${upd.latest}…`],
  ready: () => ['new', `Drift ${upd.latest} is ready to install`],
  failed: () => ['bad', upd.error || 'Couldn’t check for updates'],
};
function updateRow() {
  const [dot, text] = (UPD_TEXT[upd.state] || UPD_TEXT.idle)();
  const sub = [`You have version ${upd.current || (S && S.version) || ''}.`, upd.notes && upd.state !== 'uptodate' ? upd.notes : '',
    upd.lastCheck ? `Last checked ${when(upd.lastCheck)}.` : ''].filter(Boolean).join(' ');
  let btn;
  if (upd.state === 'ready') btn = h('button', { class: 'btn primary', onclick: () => Drift.send('update-install') }, 'Restart to update');
  else if (upd.state === 'available' && upd.supported) btn = h('button', { class: 'btn primary', onclick: () => Drift.send('update-download') }, 'Download');
  else if (upd.state === 'available') btn = h('button', { class: 'btn', onclick: () => Drift.send('open-tab', { url: 'https://driftbrowser.github.io/' }) }, 'Get it');
  else btn = h('button', { class: 'btn', disabled: upd.state === 'checking' || upd.state === 'downloading', onclick: () => Drift.send('update-check') }, 'Check now');
  return h('div', { class: 'row upd-row' },
    h('div', { class: 'txt' }, h('b', { class: 'upd-status' }, h('i', { class: `upd-dot ${dot}` }), text), h('small', {}, sub)), btn);
}
Drift.on('update', (m) => {
  upd = m;
  document.querySelectorAll('.upd-row').forEach((r) => r.replaceWith(updateRow()));
});

// ───────────── boot ─────────────
Drift.on('settings', (m) => {
  S = m;
  applyTheme(m.theme, m.accent);
  // Keep the Appearance page (and its open colour wheel) as it is while you drag; only redraw the rest.
  const lookOpen = look && $('#appearance').classList.contains('on');
  renderGeneral();
  if (lookOpen) look.update({ tint: m.tint, tabsOnTop: m.settings.tabsOnTop, sidebarRight: m.settings.sidebarRight });
  else renderAppearance();
  renderTabs();
  renderPrivacy();
  if (findBox.value) findBox.dispatchEvent(new Event('input'));
  renderShortcuts();
  const btn = $$('#privacy .btn').find((b) => b.textContent === 'Updating…');
  if (btn) { btn.disabled = false; btn.textContent = 'Update'; }
});
Drift.send('settings-get');
Drift.send('update-get');
show(location.hash.slice(1));

// ───────────── Help & docs ─────────────
function docPages() { return (window.DRIFT_DOCS || []).flatMap((g) => g.pages.map((p) => ({ ...p, group: g.title }))); }

function renderDocs(pageId) {
  const box = $('#docs');
  const page = docPages().find((p) => p.id === pageId);
  if (page) {
    const all = docPages(); const i = all.indexOf(page);
    const body = h('div', { class: 'doc' }); body.innerHTML = page.body;
    const nav = h('div', { class: 'docnav' },
      i > 0 ? h('a', { href: `#docs?${all[i - 1].id}` }, '← ' + all[i - 1].title) : h('span'),
      i < all.length - 1 ? h('a', { href: `#docs?${all[i + 1].id}` }, all[i + 1].title + ' →') : h('span'));
    box.replaceChildren(
      h('a', { class: 'crumb', href: '#docs' }, '← Help & docs'),
      h('div', { class: 'eyebrow' }, page.group),
      h('h2', {}, page.title), h('p', { class: 'lead' }, page.summary),
      body, nav);
    return;
  }
  const q = h('input', { type: 'text', class: 'search', placeholder: 'Search the docs — try “private”, “zoom” or “import”', spellcheck: 'false' });
  const list = h('div');
  const draw = () => {
    const term = q.value.trim().toLowerCase();
    list.replaceChildren(...(window.DRIFT_DOCS || []).map((g) => {
      const pages = g.pages.filter((p) => !term || (p.title + ' ' + p.summary + ' ' + p.body.replace(/<[^>]+>/g, ' ')).toLowerCase().includes(term));
      if (!pages.length) return null;
      return group(g.title, ...pages.map((p) => h('a', { class: 'row docrow', href: `#docs?${p.id}` },
        h('div', { class: 'txt' }, h('b', {}, p.title), h('small', {}, p.summary)), h('span', { class: 'chev' }, '›'))));
    }).filter(Boolean));
    if (!list.children.length) list.append(h('div', { class: 'empty' }, 'Nothing matches that. Try another word.'));
  };
  q.oninput = draw;
  box.replaceChildren(h('h2', {}, 'Help & docs'),
    h('p', { class: 'lead' }, 'Everything Drift can do, and how to use it. Also online at driftbrowser.github.io/docs.'), q, list);
  draw();
  q.focus();
}

// Segmented buttons light up straight away. The Appearance page isn't redrawn while it's open
// (so the colour wheel keeps its place), so without this they'd show the old choice.
document.addEventListener('click', (e) => {
  const b = e.target.closest('.seg > button');
  if (!b) return;
  b.parentElement.querySelectorAll(':scope > button').forEach((x) => x.classList.toggle('on', x === b));
});
