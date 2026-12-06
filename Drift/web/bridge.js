// Talks to the Drift app. Drift's own pages refuse to run inside another site's frame.
if (window.top !== window) { document.documentElement.innerHTML = ''; throw new Error('framed'); }

const Drift = {
  _h: {},
  send(cmd, data = {}) { try { window.chrome.webview.postMessage({ cmd, ...data }); } catch (e) { console.warn('Drift bridge offline', e); } },
  on(type, fn) { (this._h[type] ||= []).push(fn); },
};
try {
  window.chrome.webview.addEventListener('message', (e) => {
    const m = e.data;
    if (m && m.type) (Drift._h[m.type] || []).forEach((f) => f(m));
  });
} catch (e) {}

const $ = (s, r = document) => r.querySelector(s);
const $$ = (s, r = document) => Array.from(r.querySelectorAll(s));

function h(tag, props = {}, ...kids) {
  const el = document.createElement(tag);
  for (const [k, v] of Object.entries(props || {})) {
    if (k === 'class') el.className = v;
    else if (k === 'style' && typeof v === 'object') {
      for (const [sk, sv] of Object.entries(v)) {
        if (sk.startsWith('--')) el.style.setProperty(sk, sv); else el.style[sk] = sv;
      }
    }
    else if (k.startsWith('on') && typeof v === 'function') el.addEventListener(k.slice(2), v);
    else if (v === true) el.setAttribute(k, '');
    else if (v !== false && v != null) el.setAttribute(k, v);
  }
  for (const k of kids.flat()) if (k != null && k !== false) el.append(k.nodeType ? k : document.createTextNode(String(k)));
  return el;
}

function letterColor(s) {
  let x = 0;
  for (const c of s || '') x = (x * 31 + c.charCodeAt(0)) >>> 0;
  return `hsl(${x % 360} 68% 52%)`;
}

function hostOf(u) { try { return new URL(u).hostname.replace(/^www\./, ''); } catch { return u || ''; } }

function applyTheme(theme, accent) {
  if (theme) { document.documentElement.dataset.theme = theme; try { localStorage.setItem('theme', theme); } catch (e) {} }
  if (accent) { document.documentElement.style.setProperty('--accent', accent); try { localStorage.setItem('accent', accent); } catch (e) {} }
}
// Paint with the last theme straight away, before Drift answers.
try { applyTheme(localStorage.getItem('theme'), localStorage.getItem('accent')); } catch (e) {}

let toastTimer = 0;
function toast(text) {
  let t = $('.toast');
  if (!t) { t = h('div', { class: 'toast' }); document.body.append(t); }
  t.textContent = text;
  requestAnimationFrame(() => t.classList.add('show'));
  clearTimeout(toastTimer);
  toastTimer = setTimeout(() => t.classList.remove('show'), 2600);
}
