(() => {
  'use strict';

  const send = (msg) => {
    try {
      if (window.chrome && window.chrome.webview) {
        window.chrome.webview.postMessage(msg);
      } else if (window.webkit && window.webkit.messageHandlers && window.webkit.messageHandlers.drift) {
        window.webkit.messageHandlers.drift.postMessage(msg);
      }
    } catch {}
  };

  const state = {
    picking: false,
    selectedPath: '',
    dom: [],
    logs: [],
    net: [],
    storage: null,
    url: ''
  };

  const $ = (id) => document.getElementById(id);

  // Tab switching
  document.querySelectorAll('.tab').forEach((btn) => {
    btn.addEventListener('click', () => {
      document.querySelectorAll('.tab').forEach((b) => b.classList.remove('active'));
      document.querySelectorAll('.pane').forEach((p) => p.classList.remove('active'));
      btn.classList.add('active');
      $('pane-' + btn.dataset.tab).classList.add('active');
      if (btn.dataset.tab === 'storage') send({ type: 'inspect-storage' });
    });
  });

  $('pick-btn').addEventListener('click', () => {
    state.picking = !state.picking;
    $('pick-btn').classList.toggle('on', state.picking);
    send({ type: 'inspect-pick', active: state.picking });
  });

  $('refresh-btn').addEventListener('click', () => {
    send({ type: 'inspect-refresh' });
    send({ type: 'inspect-storage' });
  });

  $('popout-btn').addEventListener('click', () => send({ type: 'inspect-popout' }));
  $('native-btn').addEventListener('click', () => send({ type: 'inspect-native' }));
  $('close-btn').addEventListener('click', () => send({ type: 'inspect-close' }));

  // If opened in a standalone tab, hide "Pop out to Tab" and Close Drawer
  if (new URLSearchParams(location.search).get('mode') === 'tab') {
    $('popout-btn').style.display = 'none';
    $('close-btn').style.display = 'none';
  }

  function esc(s) {
    return String(s ?? '').replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
  }

  function renderDom() {
    const host = $('dom-tree');
    if (!state.dom.length) {
      host.innerHTML = '<div class="empty">No inspectable page loaded, or page is an internal Drift screen.</div>';
      return;
    }
    const frag = document.createDocumentFragment();
    state.dom.forEach((n) => {
      const row = document.createElement('div');
      row.className = 'node-row' + (n.path === state.selectedPath ? ' sel' : '');
      row.style.paddingLeft = (8 + (n.depth || 0) * 14) + 'px';
      let html = `&lt;<span class="t-tag">${esc(n.tag)}</span>`;
      if (n.id) html += ` <span class="t-attr">id=</span><span class="t-id">"${esc(n.id)}"</span>`;
      if (n.cls) html += ` <span class="t-attr">class=</span><span class="t-cls">"${esc(n.cls)}"</span>`;
      html += '&gt;';
      if (n.text) html += ` <span class="t-attr">${esc(n.text)}</span>`;
      row.innerHTML = html;
      row.addEventListener('mouseenter', () => send({ type: 'inspect-highlight', path: n.path }));
      row.addEventListener('click', () => send({ type: 'inspect-select', path: n.path }));
      frag.appendChild(row);
    });
    host.innerHTML = '';
    host.appendChild(frag);
  }

  function renderSelected(sel) {
    if (!sel) return;
    state.selectedPath = sel.path || '';
    $('sel-path').textContent = sel.path || sel.tag || 'Element';
    const box = sel.box || {};
    $('box-stats').innerHTML = `
      <div class="box-stat"><span>Width</span><b>${Math.round(box.w || 0)}px</b></div>
      <div class="box-stat"><span>Height</span><b>${Math.round(box.h || 0)}px</b></div>
      <div class="box-stat"><span>Padding</span><b>${esc(box.padding || '0')}</b></div>
      <div class="box-stat"><span>Margin</span><b>${esc(box.margin || '0')}</b></div>`;

    const sl = $('style-list');
    sl.innerHTML = '';
    const styles = sel.styles || {};
    Object.keys(styles).forEach((k) => {
      const row = document.createElement('div');
      row.className = 'kv';
      const key = document.createElement('div');
      key.className = 'kv-k';
      key.textContent = k;
      const inp = document.createElement('input');
      inp.className = 'kv-v';
      inp.value = styles[k] ?? '';
      inp.addEventListener('change', () => {
        send({ type: 'inspect-set-style', path: state.selectedPath, prop: k, value: inp.value });
      });
      row.append(key, inp);
      sl.appendChild(row);
    });

    const al = $('attr-list');
    al.innerHTML = '';
    const attrs = sel.attrs || {};
    const keys = Object.keys(attrs);
    if (!keys.length) {
      al.innerHTML = '<div style="color:var(--dim);font-size:11.5px">No attributes</div>';
    } else {
      keys.forEach((k) => {
        const row = document.createElement('div');
        row.className = 'kv';
        const key = document.createElement('div');
        key.className = 'kv-k';
        key.textContent = k;
        const inp = document.createElement('input');
        inp.className = 'kv-v';
        inp.value = attrs[k] ?? '';
        inp.addEventListener('change', () => {
          send({ type: 'inspect-set-attr', path: state.selectedPath, name: k, value: inp.value });
        });
        row.append(key, inp);
        al.appendChild(row);
      });
    }
    renderDom();
  }

  $('apply-style-btn').addEventListener('click', () => {
    const p = $('new-prop').value.trim();
    const v = $('new-val').value.trim();
    if (!p || !state.selectedPath) return;
    send({ type: 'inspect-set-style', path: state.selectedPath, prop: p, value: v });
    $('new-prop').value = '';
    $('new-val').value = '';
  });

  function renderLogs() {
    const list = $('log-list');
    const errs = state.logs.filter((l) => l.level === 'error').length;
    const badge = $('con-badge');
    badge.textContent = String(state.logs.length);
    badge.classList.toggle('err', errs > 0);
    list.innerHTML = '';
    const frag = document.createDocumentFragment();
    state.logs.forEach((l) => {
      const row = document.createElement('div');
      row.className = 'log-row ' + (l.level || 'log');
      const t = document.createElement('span');
      t.className = 'log-time';
      t.textContent = l.time || '';
      const msg = document.createElement('span');
      msg.textContent = l.text || '';
      row.append(t, msg);
      frag.appendChild(row);
    });
    list.appendChild(frag);
    list.scrollTop = list.scrollHeight;
  }

  function renderNet() {
    $('net-badge').textContent = String(state.net.length);
    const tb = $('net-body');
    tb.innerHTML = '';
    const frag = document.createDocumentFragment();
    state.net.slice(-150).forEach((r) => {
      const tr = document.createElement('tr');
      tr.innerHTML = `<td>${esc(r.method || 'GET')}</td><td>${esc(r.status ?? '…')}</td><td title="${esc(r.url)}">${esc(r.url)}</td><td>${r.ms != null ? r.ms + ' ms' : '—'}</td>`;
      frag.appendChild(tr);
    });
    tb.appendChild(frag);
  }

  function renderStorage(st) {
    const body = $('storage-body');
    if (!st) {
      body.innerHTML = '<div class="empty">Storage unavailable for this page.</div>';
      return;
    }
    const section = (title, obj) => {
      const entries = Object.entries(obj || {});
      let html = `<div class="sec-title" style="margin-top:10px">${esc(title)} (${entries.length})</div>`;
      if (!entries.length) return html + '<div style="color:var(--dim);font-size:11.5px;margin-bottom:8px">Empty</div>';
      html += '<table><thead><tr><th>Key</th><th>Value</th></tr></thead><tbody>';
      entries.forEach(([k, v]) => {
        html += `<tr><td>${esc(k)}</td><td title="${esc(v)}">${esc(v)}</td></tr>`;
      });
      return html + '</tbody></table>';
    };
    body.innerHTML =
      section('localStorage', st.local) +
      section('sessionStorage', st.session) +
      section('Cookies (document.cookie)', st.cookies);
  }

  const history = [];
  let histIdx = -1;
  $('repl-form').addEventListener('submit', (e) => {
    e.preventDefault();
    const code = $('repl-input').value.trim();
    if (!code) return;
    history.unshift(code);
    histIdx = -1;
    state.logs.push({ level: 'cmd', time: new Date().toLocaleTimeString(), text: '> ' + code });
    renderLogs();
    send({ type: 'inspect-eval', code });
    $('repl-input').value = '';
  });

  $('repl-input').addEventListener('keydown', (e) => {
    if (e.key === 'ArrowUp' && history.length) {
      histIdx = Math.min(history.length - 1, histIdx + 1);
      $('repl-input').value = history[histIdx];
      e.preventDefault();
    } else if (e.key === 'ArrowDown') {
      histIdx = Math.max(-1, histIdx - 1);
      $('repl-input').value = histIdx >= 0 ? history[histIdx] : '';
      e.preventDefault();
    }
  });

  $('clear-console-btn').addEventListener('click', () => { state.logs = []; renderLogs(); });
  $('clear-net-btn').addEventListener('click', () => { state.net = []; renderNet(); });
  $('reload-storage-btn').addEventListener('click', () => send({ type: 'inspect-storage' }));

  window.driftInspectReceive = (msg) => {
    if (!msg || typeof msg !== 'object') return;
    switch (msg.type) {
      case 'target':
        if (msg.theme && typeof applyTheme === 'function') applyTheme(msg.theme, msg.accent);
        state.url = msg.url || '';
        $('target-url').textContent = msg.title ? `${msg.title} — ${state.url}` : (state.url || 'Active Tab');
        break;
      case 'dom':
        state.dom = Array.isArray(msg.nodes) ? msg.nodes : [];
        if (msg.selected) renderSelected(msg.selected);
        else renderDom();
        break;
      case 'picked':
        state.picking = false;
        $('pick-btn').classList.remove('on');
        if (msg.selected) renderSelected(msg.selected);
        break;
      case 'selected':
        if (msg.selected) renderSelected(msg.selected);
        break;
      case 'console':
        state.logs.push({
          level: msg.level || 'log',
          time: msg.time || new Date().toLocaleTimeString(),
          text: msg.text || ''
        });
        if (state.logs.length > 400) state.logs.shift();
        renderLogs();
        break;
      case 'eval-result':
        state.logs.push({
          level: msg.error ? 'error' : 'res',
          time: new Date().toLocaleTimeString(),
          text: msg.error ? msg.error : '< ' + (msg.result ?? 'undefined')
        });
        renderLogs();
        break;
      case 'network':
        state.net.push(msg.entry || msg);
        if (state.net.length > 250) state.net.shift();
        renderNet();
        break;
      case 'storage':
        state.storage = msg.data || null;
        renderStorage(state.storage);
        break;
    }
  };

  send({ type: 'inspect-ready' });
})();
