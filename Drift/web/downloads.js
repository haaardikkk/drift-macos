let allItems = [];
let filter = 'all';

function fmtBytes(n) {
  if (!n || n < 0) return '—';
  if (n < 1024) return `${n} B`;
  if (n < 1048576) return `${(n / 1024).toFixed(1)} KB`;
  if (n < 1073741824) return `${(n / 1048576).toFixed(1)} MB`;
  return `${(n / 1073741824).toFixed(2)} GB`;
}

function extOf(name) {
  const p = (name || '').split('.');
  return p.length > 1 ? p.pop().slice(0, 4) : 'file';
}

function render(m) {
  if (!m) return;
  if (m.theme) applyTheme(m.theme, m.accent);
  if (typeof m.boost === 'boolean') $('#boost-toggle').checked = m.boost;
  if (m.folder) $('#sub').textContent = `Saved to ${m.folder}`;
  allItems = m.items || [];
  draw();
}

function draw() {
  const q = ($('#q').value || '').trim().toLowerCase();
  const rows = allItems.filter((it) => {
    if (filter === 'active' && !(it.state === 'downloading' || it.state === 'paused')) return false;
    if (filter === 'completed' && it.state !== 'completed') return false;
    if (filter === 'stopped' && !(it.state === 'paused' || it.state === 'interrupted' || it.state === 'cancelled')) return false;
    if (q && !(`${it.fileName} ${it.url}`.toLowerCase().includes(q))) return false;
    return true;
  });
  const list = $('#list');
  if (!rows.length) {
    list.replaceChildren(h('div', { class: 'empty' }, allItems.length ? 'No downloads match this filter.' : 'No downloads yet. Files you download will appear here.'));
    return;
  }
  list.replaceChildren(...rows.map((it) => {
    const pct = it.totalBytes > 0 ? Math.min(100, Math.round((it.receivedBytes / it.totalBytes) * 100)) : (it.state === 'completed' ? 100 : 0);
    const speed = it.speedBytes > 0 ? ` · ${fmtBytes(it.speedBytes)}/s` : '';
    const status = it.state === 'downloading'
      ? `${fmtBytes(it.receivedBytes)}${it.totalBytes > 0 ? ` / ${fmtBytes(it.totalBytes)} (${pct}%)` : ''}${speed}`
      : it.state === 'paused' ? `Paused · ${fmtBytes(it.receivedBytes)}${it.totalBytes > 0 ? ` / ${fmtBytes(it.totalBytes)}` : ''}`
      : it.state === 'completed' ? `${fmtBytes(it.totalBytes > 0 ? it.totalBytes : it.receivedBytes)} · Completed`
      : it.state === 'cancelled' ? 'Cancelled'
      : `Interrupted${it.error ? ` (${it.error})` : ''}`;

    const acts = [];
    if (it.state === 'downloading') {
      if (!it.boosted && /^https?:/i.test(it.url || ''))
        acts.push(h('button', { class: 'btn', onclick: () => Drift.send('dl-boost', { id: it.id }) }, '⚡ Boost'));
      acts.push(h('button', { class: 'btn', onclick: () => Drift.send('dl-pause', { id: it.id }) }, 'Pause'));
      acts.push(h('button', { class: 'btn', onclick: () => Drift.send('dl-cancel', { id: it.id }) }, 'Cancel'));
    } else if (it.state === 'paused') {
      acts.push(h('button', { class: 'btn pri', onclick: () => Drift.send('dl-resume', { id: it.id }) }, 'Continue'));
      acts.push(h('button', { class: 'btn', onclick: () => Drift.send('dl-cancel', { id: it.id }) }, 'Cancel'));
    } else if (it.state === 'completed') {
      acts.push(h('button', { class: 'btn pri', onclick: () => Drift.send('dl-open', { id: it.id }) }, 'Open'));
      acts.push(h('button', { class: 'btn', onclick: () => Drift.send('dl-show', { id: it.id }) }, 'Show'));
    } else {
      acts.push(h('button', { class: 'btn pri', onclick: () => Drift.send('dl-retry', { id: it.id }) }, 'Retry'));
    }
    if (it.url) {
      acts.push(h('button', { class: 'btn', title: 'Copy download link', onclick: () => Drift.send('dl-copy', { id: it.id }) }, 'Copy link'));
    }
    acts.push(h('button', { class: 'btn', title: 'Remove from list', onclick: () => Drift.send('dl-remove', { id: it.id }) }, '×'));

    const info = h('div', { style: { minWidth: 0 } },
      h('div', { class: 'dl-title' },
        h('span', {}, it.fileName || 'download'),
        it.boosted ? h('span', { class: 'badge' }, '⚡ Boosted') : null),
      h('div', { class: 'dl-meta' }, `${status} · ${hostOf(it.url) || it.url}`),
      (it.state === 'downloading' || it.state === 'paused')
        ? h('div', { class: 'prog' }, h('i', { style: { width: `${it.totalBytes > 0 ? pct : 35}%` } }))
        : null);

    return h('div', { class: 'dl' },
      h('div', { class: 'dl-ic' }, extOf(it.fileName)),
      info,
      h('div', { class: 'dl-acts' }, ...acts));
  }));
}

$('#q').addEventListener('input', draw);
$$('#filters button').forEach((b) => b.onclick = () => {
  filter = b.dataset.f;
  $$('#filters button').forEach((x) => x.classList.toggle('on', x === b));
  draw();
});
$('#boost-toggle').onchange = (e) => Drift.send('set', { key: 'downloadBoost', value: e.target.checked });
$('#open-folder').onclick = () => Drift.send('dl-folder');
$('#clear-hist').onclick = () => Drift.send('dl-clear');

Drift.on('downloads', render);
Drift.send('dl-list');
