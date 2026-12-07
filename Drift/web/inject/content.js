/* Drift page helper. Runs inside every page Drift opens.
   It never sends anything anywhere except to Drift itself on this PC. */
(() => {
  'use strict';
  const API = '__DRIFT_API__';
  if (window[API] || location.protocol === 'drift:') return;

  // Tell sites you don't want your data sold or shared (Global Privacy Control).
  try { Object.defineProperty(Navigator.prototype, 'globalPrivacyControl', { get: () => true, configurable: true }); } catch (e) {}

  // ───────────── Windows cursor fix for Google Office apps ─────────────
  // On Windows 11 Chromium DirectComposition/MPO layers (like Google Docs/Sheets/Slides canvases),
  // Windows' 1-bit XOR I-beam and crosshair cursors can invert to solid white. Replace them on Windows
  // with crisp high-contrast dark-with-white-outline SVG ARGB cursors while preserving all other cursors.
  // Runs in subframes too so same-origin Google Docs editor/event iframes also receive the fix.
  if (/Windows/i.test(navigator.userAgent)) {
    const ibeamSvg = '<svg xmlns="http://www.w3.org/2000/svg" width="16" height="22" viewBox="0 0 16 22"><path id="dibeam" d="M5 2.5h6M5 19.5h6M8 2.5v17" fill="none" stroke="#fff" stroke-width="3.2" stroke-linecap="round"/><path d="M5 2.5h6M5 19.5h6M8 2.5v17" fill="none" stroke="#111" stroke-width="1.4" stroke-linecap="round"/></svg>';
    const crossSvg = '<svg xmlns="http://www.w3.org/2000/svg" width="17" height="17" viewBox="0 0 17 17"><path id="dcross" d="M8.5 2v13M2 8.5h13" fill="none" stroke="#fff" stroke-width="3.2" stroke-linecap="round"/><path d="M8.5 2v13M2 8.5h13" fill="none" stroke="#111" stroke-width="1.4" stroke-linecap="round"/></svg>';
    const ibeamUrl = `url("data:image/svg+xml,${encodeURIComponent(ibeamSvg)}") 8 11, text`;
    const crossUrl = `url("data:image/svg+xml,${encodeURIComponent(crossSvg)}") 8 8, crosshair`;
    const cellUrl = `url("data:image/svg+xml,${encodeURIComponent(crossSvg)}") 8 8, cell`;
    let host = location.hostname;
    if (!host) { try { host = window.top.location.hostname; } catch { } }
    const isOffice = /^(docs|sheets|slides)\.google\.com$/i.test(host);

    const mapCursor = (val) => {
      if (typeof val !== 'string') return val;
      const t = val.trim().toLowerCase();
      if (t === 'text') return ibeamUrl;
      if (t === 'crosshair') return crossUrl;
      if (t === 'cell') return cellUrl;
      return val;
    };
    const unmapCursor = (raw, orig) => {
      if (typeof raw !== 'string') return raw;
      if (raw.includes('dibeam')) return 'text';
      if (raw.includes('dcross')) return orig || 'crosshair';
      return raw;
    };

    if (isOffice && typeof CSSStyleDeclaration !== 'undefined') {
      try {
        const origMap = new WeakMap();
        const desc = Object.getOwnPropertyDescriptor(CSSStyleDeclaration.prototype, 'cursor');
        if (desc && desc.get && desc.set) {
          Object.defineProperty(CSSStyleDeclaration.prototype, 'cursor', {
            configurable: true,
            enumerable: desc.enumerable,
            get() { return unmapCursor(desc.get.call(this), origMap.get(this)); },
            set(v) {
              if (typeof v === 'string') {
                const t = v.trim().toLowerCase();
                if (t === 'text' || t === 'crosshair' || t === 'cell') origMap.set(this, t);
              }
              return desc.set.call(this, mapCursor(v));
            },
          });
        }
        const origSetProp = CSSStyleDeclaration.prototype.setProperty;
        CSSStyleDeclaration.prototype.setProperty = function (prop, value, priority) {
          if (typeof prop === 'string' && prop.toLowerCase() === 'cursor' && typeof value === 'string') {
            const t = value.trim().toLowerCase();
            if (t === 'text' || t === 'crosshair' || t === 'cell') origMap.set(this, t);
            return origSetProp.call(this, prop, mapCursor(value), priority);
          }
          return origSetProp.call(this, prop, value, priority);
        };
        const origGetProp = CSSStyleDeclaration.prototype.getPropertyValue;
        CSSStyleDeclaration.prototype.getPropertyValue = function (prop) {
          const val = origGetProp.call(this, prop);
          return typeof prop === 'string' && prop.toLowerCase() === 'cursor' ? unmapCursor(val, origMap.get(this)) : val;
        };
      } catch { }
    }

    const applyCursorSheet = () => {
      if (!isOffice) return;
      const css = `
        html body textarea,
        html body input:not([type=button]):not([type=submit]):not([type=reset]):not([type=checkbox]):not([type=radio]):not([type=range]):not([type=file]):not([type=image]):not([type=color]),
        html body [contenteditable="true"],
        html body .kix-canvas-tile-content,
        html body .kix-appview-editor,
        html body .kix-page-paginated,
        html body .kix-lineview,
        html body .kix-wordhtmlgenerator-word-node,
        html body .docs-texteventtarget-iframe,
        html body .punch-viewer-content,
        html body .cell-input,
        html body #t-formula-bar-input { cursor: ${ibeamUrl}; }
        html body .waffle-grid-container canvas,
        html body #waffle-grid-container canvas { cursor: ${crossUrl}; }
      `;
      try {
        if ('adoptedStyleSheets' in document && typeof CSSStyleSheet === 'function') {
          const sheet = new CSSStyleSheet();
          sheet.replaceSync(css);
          document.adoptedStyleSheets = [...document.adoptedStyleSheets, sheet];
          return;
        }
      } catch { }
      try {
        const parent = document.head || document.documentElement;
        if (parent && !document.getElementById(API + '_cur')) {
          const s = document.createElement('style');
          s.id = API + '_cur';
          s.textContent = css;
          parent.appendChild(s);
        }
      } catch { }
    };

    if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', applyCursorSheet, { once: true });
    else applyCursorSheet();
  }

  if (window.top !== window) return;  // everything below only runs in the main page, not in frames

  const post = (m) => {
    try {
      if (window.chrome && window.chrome.webview) window.chrome.webview.postMessage(m);
      else if (window.webkit && window.webkit.messageHandlers && window.webkit.messageHandlers.driftPage)
        window.webkit.messageHandlers.driftPage.postMessage(m);
    } catch (e) {}
  };

  // ───────────── a stable address for an element ─────────────
  const unique = (sel) => { try { return document.querySelectorAll(sel).length === 1; } catch (e) { return false; } };
  function cssPath(el) {
    if (!(el instanceof Element)) return null;
    const parts = [];
    while (el && el.nodeType === 1 && el !== document.documentElement) {
      if (el.id && !/\d{3,}/.test(el.id) && unique('#' + CSS.escape(el.id))) { parts.unshift('#' + CSS.escape(el.id)); break; }
      const name = el.getAttribute('name');
      if (name && /^(input|textarea|select)$/.test(el.localName)) {
        const sel = `${el.localName}[name="${CSS.escape(name)}"]`;
        if (unique(sel)) { parts.unshift(sel); break; }
      }
      let part = el.localName;
      const parent = el.parentElement;
      if (parent) {
        const same = Array.from(parent.children).filter((c) => c.localName === el.localName);
        if (same.length > 1) part += `:nth-of-type(${same.indexOf(el) + 1})`;
      }
      parts.unshift(part);
      el = parent;
    }
    return parts.join(' > ') || null;
  }

  // ───────────── tab sleep: snapshot & restore ─────────────
  const SKIP = new Set(['password', 'hidden', 'file', 'submit', 'button', 'image', 'reset']);
  function isPaymentField(el) {
    if (!el || !el.getAttribute) return false;
    const ac = (el.getAttribute('autocomplete') || '').toLowerCase();
    const nm = `${el.name || ''} ${el.id || ''} ${el.getAttribute('aria-label') || ''} ${el.placeholder || ''}`.toLowerCase();
    return /cc-|one-time-code/.test(ac) || /card.?(num|no|holder|name)|cvv|cvc|csc|expir|pan\b|iban|routing|\bssn\b|\botp\b/.test(nm);
  }
  function sensitive(el) {
    const ac = (el && el.getAttribute && el.getAttribute('autocomplete') || '').toLowerCase();
    return isPaymentField(el) || /password/.test(ac) || /\bpin\b/i.test(`${el.name || ''} ${el.id || ''}`);
  }

  function snapshot() {
    const fields = [];
    document.querySelectorAll('input, textarea, select, [contenteditable="true"], [contenteditable=""]').forEach((el) => {
      if (fields.length >= 400) return;
      const type = (el.type || '').toLowerCase();
      if (SKIP.has(type) || sensitive(el)) return;   // never keep passwords, card numbers or codes
      const s = cssPath(el);
      if (!s) return;
      if (el.isContentEditable && !/^(input|textarea)$/.test(el.localName)) {
        const h = el.innerHTML;
        if (h && h.length < 300000) fields.push({ s, h });
        return;
      }
      if (type === 'checkbox' || type === 'radio') { if (el.checked !== el.defaultChecked) fields.push({ s, c: el.checked }); return; }
      if (el.localName === 'select') { fields.push({ s, v: el.value }); return; }
      const v = el.value;
      if (v && v !== el.defaultValue && v.length < 200000) fields.push({ s, v });
    });
    const active = document.activeElement && document.activeElement !== document.body ? cssPath(document.activeElement) : null;
    return { o: location.origin, x: scrollX, y: scrollY, f: fields, a: active };
  }

  function setVal(el, v) {
    const proto = el.localName === 'textarea' ? HTMLTextAreaElement.prototype
      : el.localName === 'select' ? HTMLSelectElement.prototype : HTMLInputElement.prototype;
    const d = Object.getOwnPropertyDescriptor(proto, 'value');
    if (d && d.set) d.set.call(el, v); else el.value = v;      // works with React & co.
    el.dispatchEvent(new Event('input', { bubbles: true }));
    el.dispatchEvent(new Event('change', { bubbles: true }));
  }

  function restore(st) {
    if (!st || st.o !== location.origin) return;   // only into the same site it came from
    let pending = (st.f || []).slice();
    let tries = 0;
    const step = () => {
      pending = pending.filter((f) => {
        let el;
        try { el = document.querySelector(f.s); } catch (e) { return false; }
        if (!el) return true;
        try {
          if (f.h !== undefined) el.innerHTML = f.h;
          else if (f.c !== undefined) { el.checked = f.c; el.dispatchEvent(new Event('change', { bubbles: true })); }
          else setVal(el, f.v);
          if (f.v || f.h) glow(el);
        } catch (e) {}
        return false;
      });
      const wantY = st.y || 0;
      if (Math.abs(scrollY - wantY) > 4) window.scrollTo({ left: st.x || 0, top: wantY, behavior: 'instant' });
      if ((pending.length || Math.abs(scrollY - wantY) > 4) && ++tries < 24) setTimeout(step, 250);
      else if (st.a) { try { const a = document.querySelector(st.a); a && a.focus({ preventScroll: true }); } catch (e) {} }
    };
    step();
  }

  function glow(el) {
    try {
      el.animate([{ boxShadow: '0 0 0 3px rgba(139,92,246,.65)' }, { boxShadow: '0 0 0 0 rgba(139,92,246,0)' }],
        { duration: 1100, easing: 'ease-out' });
    } catch (e) {}
  }

  // ───────────── passwords ─────────────
  const UKEY = API + '_u';
  let lastUser = '';
  try { lastUser = sessionStorage.getItem(UKEY) || ''; } catch (e) {}
  let lastSent = '';

  document.addEventListener('change', (e) => {
    const t = e.target;
    if (!t || t.localName !== 'input' || !/^(email|text|tel)$/i.test(t.type || 'text')) return;
    if (isPaymentField(t)) return;
    const hint = `${t.name} ${t.id} ${t.getAttribute('autocomplete') || ''} ${t.type}`;
    if (/user|email|login|account|identifier|phone/i.test(hint) && t.value) {
      lastUser = t.value;
      try { sessionStorage.setItem(UKEY, lastUser); } catch (err) {}
    }
  }, true);

  function findLogin(root) {
    root = root || document;
    const pw = Array.from(root.querySelectorAll('input[type=password]')).find((p) => p.value && !isPaymentField(p));
    if (!pw) return null;
    let user = '';
    root.querySelectorAll('input').forEach((i) => {
      if (!/^(text|email|tel|)$/i.test(i.getAttribute('type') || '') || !i.value || isPaymentField(i)) return;
      if (i.compareDocumentPosition(pw) & Node.DOCUMENT_POSITION_FOLLOWING) user = i.value;
    });
    return { u: user || lastUser, p: pw.value };
  }

  function capture(form) {
    const r = findLogin(form && form.querySelector && form.querySelector('input[type=password]') ? form : document);
    if (!r) return;
    const key = r.u + '\u0000' + r.p;
    if (key === lastSent) return;
    lastSent = key;
    post({ type: 'pw-capture', u: r.u, p: r.p });
  }

  let pwDirty = false;
  document.addEventListener('input', (e) => {
    if (e.target && e.target.type === 'password' && e.target.value) pwDirty = true;
  }, true);
  document.addEventListener('submit', (e) => { pwDirty = false; capture(e.target); }, true);
  document.addEventListener('click', (e) => {
    const b = e.target && e.target.closest && e.target.closest('button, input[type=submit], [role=button]');
    if (!b) return;
    const f = b.form || b.closest('form');
    if ((f || document).querySelector('input[type=password]')) setTimeout(() => capture(f), 0);
  }, true);
  document.addEventListener('keydown', (e) => {
    if (e.key === 'Enter' && e.target && e.target.type === 'password') capture(e.target.form);
  }, true);
  window.addEventListener('pagehide', () => { if (pwDirty) { pwDirty = false; capture(document); } });

  let loginSent = false;
  let loginTimer = 0;
  function checkLogin() {
    if (loginSent) return;
    if (document.querySelector('input[type=password]')) { loginSent = true; post({ type: 'login-form' }); }
  }
  const mo = new MutationObserver((recs) => {
    if (loginSent) { mo.disconnect(); return; }
    let hit = false;
    for (let i = 0; i < recs.length; i++) {
      const a = recs[i].addedNodes;
      for (let j = 0; j < a.length; j++) { if (a[j].nodeType === 1) { hit = true; break; } }
      if (hit) break;
    }
    if (!hit) return;
    clearTimeout(loginTimer);
    loginTimer = setTimeout(checkLogin, 700);
  });
  document.addEventListener('DOMContentLoaded', () => {
    checkLogin();
    if (!loginSent) {
      mo.observe(document.documentElement, { childList: true, subtree: true });
      setTimeout(() => mo.disconnect(), 60000);
    }
  });

  function fill(u, p) {
    const vis = (el) => el && el.offsetParent !== null && !el.disabled && !el.readOnly;
    const pw = Array.from(document.querySelectorAll('input[type=password]')).find(vis);
    const cands = Array.from(document.querySelectorAll(
      'input[autocomplete~=username], input[type=email], input[type=text], input[type=tel], input:not([type])')).filter(vis);
    let user = null;
    if (pw) cands.forEach((c) => { if (c.compareDocumentPosition(pw) & Node.DOCUMENT_POSITION_FOLLOWING) user = c; });
    else user = cands.find((c) => /user|email|login|identifier/i.test(`${c.name}${c.id}${c.getAttribute('autocomplete') || ''}`)) || cands[0];
    if (user && u) { setVal(user, u); glow(user); }
    if (pw && p) { setVal(pw, p); glow(pw); }
    const f = pw || user;
    if (f) f.focus();
    return !!f;
  }

  // ───────────── saved-account dropdown under sign-in fields ─────────────
  // Drift's own UI lives in a closed shadow root, created with the browser's original function
  // (grabbed before any page script runs), so the page can't read or restyle it.
  const attachShadow = Element.prototype.attachShadow;
  let menuHost = null;
  let menuRoot = null;
  let menuFor = null;
  let menuItems = [];
  let menuSel = -1;
  let askedFor = null;

  function fieldKind(el) {
    if (!el || el.localName !== 'input' || el.disabled || el.readOnly) return null;
    if (isPaymentField(el)) return null;
    const type = (el.getAttribute('type') || 'text').toLowerCase();
    const ac = (el.getAttribute('autocomplete') || '').toLowerCase();
    const hint = `${el.name} ${el.id} ${ac} ${el.getAttribute('aria-label') || ''} ${el.placeholder || ''}`.toLowerCase();
    if (type === 'password') {
      const scope = el.form || document;
      const pwCount = scope.querySelectorAll('input[type=password]').length;
      const submitText = Array.from(scope.querySelectorAll('button,input[type=submit],[role=button]'))
        .map((b) => (b.textContent || b.value || '').trim()).join(' ').toLowerCase();
      const pageHint = `${location.pathname} ${submitText}`;
      return ac.includes('new-password') || pwCount >= 2
        || /new|confirm|create|signup|register/.test(hint)
        || /sign[- ]?up|register|create[- ]?account/.test(pageHint) ? 'new-password' : 'password';
    }
    if (!/^(text|email|tel)$/.test(type)) return null;
    if (ac.includes('username') || type === 'email' || /user|email|e-mail|login|identifier|account|phone/.test(hint)) return 'username';
    return null;
  }

  document.addEventListener('focusin', (e) => {
    const el = e.target;
    const kind = fieldKind(el);
    if (!kind) return;
    if (menuFor === el && menuHost) return;
    askedFor = el;
    post({ type: 'login-focus', kind });
  }, true);

  document.addEventListener('mousedown', (e) => {
    if (menuHost && e.target !== menuHost && e.target !== menuFor) hideMenu();
  }, true);
  window.addEventListener('scroll', () => placeMenu(), true);
  window.addEventListener('resize', () => placeMenu());

  const MENU_CSS = `
    :host{all:initial}
    .m{position:fixed;z-index:2147483647;min-width:260px;max-width:420px;padding:6px;border-radius:14px;
      font:13px "Segoe UI Variable Text","Segoe UI",system-ui,sans-serif;color:#f4f3fa;
      background:linear-gradient(160deg,rgba(46,42,68,.86),rgba(18,17,28,.92));border:1px solid rgba(255,255,255,.16);
      -webkit-backdrop-filter:blur(24px) saturate(1.6);backdrop-filter:blur(24px) saturate(1.6);
      box-shadow:0 18px 50px -12px rgba(0,0,0,.6),inset 0 1px 0 rgba(255,255,255,.1);
      transform-origin:top left;animation:in .22s cubic-bezier(.2,.9,.3,1.2)}
    @keyframes in{from{opacity:0;transform:translateY(-6px) scale(.97)}}
    .h{font-size:11px;letter-spacing:.06em;text-transform:uppercase;color:#a29cc8;padding:6px 10px 4px;display:flex;gap:6px;align-items:center}
    .i{display:flex;align-items:center;gap:10px;padding:8px 10px;border-radius:10px;cursor:pointer}
    .i:hover,.i.s{background:rgba(139,92,246,.35)}
    .a{width:26px;height:26px;border-radius:50%;display:grid;place-items:center;flex:none;font-weight:700;font-size:12px;
      background:linear-gradient(135deg,#8b5cf6,#4c8dff);color:#fff}
    .t{overflow:hidden;text-overflow:ellipsis;white-space:nowrap}
    .t small{display:block;color:#a29cc8;font-size:11px}
    .k{font-family:"Cascadia Code",Consolas,monospace;font-size:12px;color:#d9d2ff}`;

  function placeMenu() {
    if (!menuHost || !menuFor) return;
    const r = menuFor.getBoundingClientRect();
    if (r.bottom < 0 || r.top > innerHeight) { hideMenu(); return; }
    const m = menuRoot.querySelector('.m');
    m.style.left = `${Math.max(6, Math.min(r.left, innerWidth - 280))}px`;
    m.style.top = `${r.bottom + 6}px`;
    m.style.minWidth = `${Math.max(260, r.width)}px`;
  }

  function hideMenu() {
    if (menuHost) menuHost.remove();
    menuHost = menuRoot = menuFor = null;
    menuItems = [];
    menuSel = -1;
    removeEventListener('keydown', menuKeys, true);
  }

  function menuKeys(e) {
    if (!menuHost) return;
    if (e.key === 'Escape') { hideMenu(); return; }
    if (e.key === 'ArrowDown' || e.key === 'ArrowUp') {
      e.preventDefault();
      menuSel = (menuSel + (e.key === 'ArrowDown' ? 1 : -1) + menuItems.length) % menuItems.length;
      menuItems.forEach((it, i) => it.el.classList.toggle('s', i === menuSel));
    } else if (e.key === 'Enter' && menuSel >= 0) {
      e.preventDefault();
      menuItems[menuSel].pick();
    }
  }

  // Called by Drift with the usernames saved for this site (never the passwords).
  function showAccounts(accounts, offerStrong) {
    const el = askedFor;
    hideMenu();
    if (!el || !document.contains(el) || (!accounts.length && !offerStrong)) return;
    menuFor = el;
    menuHost = document.createElement('div');
    menuRoot = attachShadow.call(menuHost, { mode: 'closed' });
    const m = document.createElement('div');
    m.className = 'm';
    const style = document.createElement('style');
    style.textContent = MENU_CSS;
    menuRoot.append(style, m);
    const head = document.createElement('div');
    head.className = 'h';
    head.textContent = accounts.length ? '🔑  Saved in Drift' : '🔑  Drift';
    m.append(head);
    const add = (avatar, title, sub, pick, mono) => {
      const it = document.createElement('div');
      it.className = 'i';
      const a = document.createElement('div');
      a.className = 'a';
      a.textContent = avatar;
      const t = document.createElement('div');
      t.className = 't';
      const b = document.createElement('div');
      b.textContent = title;
      if (mono) b.className = 'k';
      const s = document.createElement('small');
      s.textContent = sub;
      t.append(b, s);
      it.append(a, t);
      it.addEventListener('mousedown', (e) => { e.preventDefault(); e.stopPropagation(); pick(); });
      m.append(it);
      menuItems.push({ el: it, pick });
    };
    accounts.forEach((acc) => add((acc.user || '?').charAt(0).toUpperCase(), acc.user || '(no username)', acc.site,
      () => { hideMenu(); post({ type: 'fill-request', id: acc.id }); }));
    if (offerStrong) add('✦', 'Use a strong password', 'Drift makes one and offers to save it', () => { hideMenu(); post({ type: 'strong-password' }); });
    document.documentElement.append(menuHost);
    placeMenu();
    addEventListener('keydown', menuKeys, true);
  }

  // Fills every empty new-password box (password + "confirm password").
  function fillNew(p) {
    const vis = (el) => el && el.offsetParent !== null && !el.disabled && !el.readOnly;
    const boxes = Array.from(document.querySelectorAll('input[type=password]')).filter(vis);
    boxes.forEach((b) => { if (!b.value) { setVal(b, p); glow(b); } });
    if (boxes.length) {
      pwDirty = true;
      boxes[boxes.length - 1].focus();
    }
    return boxes.length > 0;
  }

  // ───────────── per-site style, hidden things, ad leftovers ─────────────
  const COSMETIC = `ins.adsbygoogle,[id^="google_ads_iframe"],[id^="div-gpt-ad"],[data-ad-slot],[data-google-query-id],
    iframe[src*="doubleclick.net"],iframe[src*="googlesyndication"],iframe[src*="amazon-adsystem"],[id^="taboola-"],
    .trc_related_container,.OUTBRAIN,[data-widget-id^="outbrain"],amp-ad,amp-embed[type="taboola"],
    [aria-label="Advertisement"],[aria-label="advertisement"],.adsbygoogle,.ad-slot,.adslot,.ad-banner,.ad_banner,
    .advertisement,.sponsored-ad,div[class^="AdSlot"],div[id^="ad_slot"]{display:none!important}`;

  function style(id, css) {
    let s = document.getElementById(id);
    if (!css) { if (s) s.remove(); return; }
    if (!s) { s = document.createElement('style'); s.id = id; (document.head || document.documentElement).appendChild(s); }
    s.textContent = css;
  }

  function applySite(css, hidden, cosmetic) {
    const hide = (hidden || []).map((sel) => `${sel}{display:none!important}`).join('\n');
    style(API + '_site', `${css || ''}\n${hide}`.trim());
    style(API + '_cos', cosmetic ? COSMETIC : '');
  }

  const hiddenEls = new Map();
  let picking = null;

  function pick() {
    if (picking) { picking(); return; }
    const box = document.createElement('div');
    box.style.cssText = 'position:fixed;left:0;top:0;width:0;height:0;pointer-events:none;z-index:2147483646;' +
      'border:2px solid #8b5cf6;background:rgba(139,92,246,.14);border-radius:8px;transition:all .09s ease;' +
      'box-shadow:0 0 0 100vmax rgba(10,10,20,.28)';
    const tip = document.createElement('div');
    tip.textContent = 'Click anything to hide it on this site  ·  Esc to finish';
    tip.style.cssText = 'position:fixed;left:50%;top:18px;transform:translateX(-50%) translateY(-12px);opacity:0;' +
      'transition:all .3s cubic-bezier(.2,.9,.3,1.3);z-index:2147483647;background:rgba(22,22,30,.94);color:#fff;' +
      'font:600 13px "Segoe UI",system-ui,sans-serif;padding:10px 18px;border-radius:999px;' +
      'box-shadow:0 12px 34px rgba(0,0,0,.35);pointer-events:none;backdrop-filter:blur(12px)';
    document.documentElement.append(box, tip);
    requestAnimationFrame(() => { tip.style.opacity = '1'; tip.style.transform = 'translateX(-50%)'; });
    let cur = null;

    const over = (e) => {
      const t = e.target;
      if (!t || t === box || t === tip || t === document.documentElement || t === document.body) return;
      cur = t;
      const r = t.getBoundingClientRect();
      Object.assign(box.style, { left: `${r.left - 3}px`, top: `${r.top - 3}px`, width: `${r.width + 6}px`, height: `${r.height + 6}px` });
    };
    const block = (e) => { e.preventDefault(); e.stopPropagation(); e.stopImmediatePropagation(); };
    const click = (e) => {
      block(e);
      if (!cur) return;
      const el = cur;
      const sel = cssPath(el);
      if (!sel) return;
      el.style.transition = 'opacity .28s ease, transform .28s ease';
      el.style.opacity = '0';
      el.style.transform = 'scale(.94)';
      setTimeout(() => el.style.setProperty('display', 'none', 'important'), 280);
      hiddenEls.set(sel, el);
      Object.assign(box.style, { width: '0px', height: '0px' });
      cur = null;
      post({ type: 'hide-el', s: sel });
    };
    const key = (e) => { if (e.key === 'Escape') { block(e); stop(); } };
    function stop() {
      removeEventListener('mouseover', over, true);
      removeEventListener('click', click, true);
      removeEventListener('mousedown', block, true);
      removeEventListener('mouseup', block, true);
      removeEventListener('keydown', key, true);
      tip.style.opacity = '0';
      box.style.opacity = '0';
      setTimeout(() => { box.remove(); tip.remove(); }, 250);
      picking = null;
    }
    addEventListener('mouseover', over, true);
    addEventListener('click', click, true);
    addEventListener('mousedown', block, true);
    addEventListener('mouseup', block, true);
    addEventListener('keydown', key, true);
    picking = stop;
  }

  function unhide(sel) {
    let el = hiddenEls.get(sel);
    if (!el) { try { el = document.querySelector(sel); } catch (e) {} }
    if (!el) return;
    el.style.removeProperty('display');
    el.style.opacity = '';
    el.style.transform = '';
    hiddenEls.delete(sel);
  }

  // ───────────── reading mode ─────────────
  const READER_CSS = `
    :host{all:initial}
    .wrap{position:fixed;inset:0;overflow:auto;--bg:#fbfaf7;--fg:#1d1c1a;--dim:#77736b;--line:#e8e4dc;--acc:#8b5cf6;
      background:var(--bg);color:var(--fg);font-family:Charter,"Iowan Old Style",Georgia,"Segoe UI",serif;
      animation:in .45s cubic-bezier(.2,.8,.2,1)}
    .wrap[data-t=sepia]{--bg:#f4ecd8;--fg:#3b2f1e;--dim:#8a7656;--line:#e3d6b8}
    .wrap[data-t=dark]{--bg:#16161b;--fg:#e7e5ef;--dim:#9792a6;--line:#2a2a33}
    .wrap.sans{font-family:"Segoe UI Variable Text","Segoe UI",system-ui,sans-serif}
    @keyframes in{from{opacity:0;transform:translateY(18px) scale(.99)}to{opacity:1;transform:none}}
    .bar{position:sticky;top:0;display:flex;gap:6px;justify-content:center;padding:12px;z-index:2;
      background:linear-gradient(var(--bg) 60%,transparent);font-family:"Segoe UI",system-ui,sans-serif}
    .bar button{border:1px solid var(--line);background:transparent;color:var(--fg);border-radius:999px;
      padding:6px 13px;font:600 13px "Segoe UI",system-ui,sans-serif;cursor:pointer;transition:all .15s}
    .bar button:hover{border-color:var(--acc);color:var(--acc)}
    .bar .x{margin-left:14px}
    article{max-width:680px;margin:0 auto;padding:24px 28px 120px;font-size:var(--fs,20px);line-height:1.68}
    .site{font:700 12px "Segoe UI",system-ui,sans-serif;letter-spacing:.12em;text-transform:uppercase;color:var(--acc)}
    h1{font-size:2.1em;line-height:1.15;margin:.3em 0 .25em;letter-spacing:-.01em}
    .meta{color:var(--dim);font:14px "Segoe UI",system-ui,sans-serif;margin-bottom:2.2em;padding-bottom:1.4em;border-bottom:1px solid var(--line)}
    .body img,.body video,.body figure{max-width:100%;height:auto;border-radius:10px}
    .body figure{margin:1.6em 0}
    .body figcaption{font:13px "Segoe UI",system-ui,sans-serif;color:var(--dim);margin-top:.5em}
    .body a{color:var(--acc);text-decoration-thickness:1px;text-underline-offset:3px}
    .body blockquote{margin:1.4em 0;padding:.2em 1.2em;border-left:3px solid var(--acc);color:var(--dim);font-style:italic}
    .body pre,.body code{font-family:"Cascadia Code",Consolas,monospace;font-size:.82em;background:var(--line);border-radius:6px}
    .body pre{padding:14px 16px;overflow:auto}
    .body code{padding:2px 5px}
    .body h2,.body h3{line-height:1.25;margin-top:1.8em}
    .body table{border-collapse:collapse;width:100%;font-size:.85em}
    .body td,.body th{border:1px solid var(--line);padding:6px 10px}`;

  function extract() {
    const scores = new Map();
    document.querySelectorAll('p, pre, blockquote, li').forEach((p) => {
      const len = (p.innerText || '').trim().length;
      if (len < 50) return;
      const a = p.parentElement;
      if (!a) return;
      scores.set(a, (scores.get(a) || 0) + len);
      const b = a.parentElement;
      if (b) scores.set(b, (scores.get(b) || 0) + len / 2);
    });
    let best = null;
    let top = 0;
    scores.forEach((v, k) => { if (v > top) { top = v; best = k; } });
    const art = document.querySelector('article');
    if (art && (art.innerText || '').length > top * 0.6) best = art;
    if (!best || (best.innerText || '').length < 500) return null;

    const node = best.cloneNode(true);
    node.querySelectorAll('img').forEach((img) => {
      const lazy = img.getAttribute('data-src') || img.getAttribute('data-lazy-src') || img.getAttribute('data-original');
      if (lazy && (!img.getAttribute('src') || img.getAttribute('src').startsWith('data:'))) img.setAttribute('src', lazy);
      img.removeAttribute('loading');
    });
    node.querySelectorAll('script,style,noscript,iframe,form,nav,aside,footer,button,input,select,textarea,svg,canvas,' +
      '[role=navigation],[role=complementary],[aria-hidden=true],[class*=share],[class*=social],[class*=related],' +
      '[class*=comment],[class*=promo],[class*=newsletter],[class*=advert],[class*=subscribe]').forEach((n) => n.remove());
    const keep = new Set(['href', 'src', 'srcset', 'alt', 'title', 'colspan', 'rowspan']);
    node.querySelectorAll('*').forEach((n) => {
      Array.from(n.attributes).forEach((a) => { if (!keep.has(a.name)) n.removeAttribute(a.name); });
      if (n.localName === 'a') {
        if (/^\s*javascript:/i.test(n.getAttribute('href') || '')) n.removeAttribute('href');
        n.setAttribute('target', '_blank');
      }
    });
    const meta = (p) => { const m = document.querySelector(`meta[property="${p}"],meta[name="${p}"]`); return m && m.content; };
    const h1 = document.querySelector('h1');
    const title = meta('og:title') || (h1 && h1.innerText) || document.title;
    node.querySelectorAll('h1').forEach((h) => { if (h.innerText.trim() === title.trim()) h.remove(); });
    const words = (node.innerText || node.textContent || '').split(/\s+/).length;
    return {
      node, title,
      site: meta('og:site_name') || location.hostname.replace(/^www\./, ''),
      byline: meta('author') || '',
      minutes: Math.max(1, Math.round(words / 230)),
    };
  }

  function reader() {
    const old = document.getElementById(API + '_reader');
    if (old) {
      old.style.opacity = '0';
      setTimeout(() => old.remove(), 260);
      document.documentElement.style.overflow = '';
      return 'closed';
    }
    const art = extract();
    if (!art) return 'none';
    const host = document.createElement('div');
    host.id = API + '_reader';
    host.style.cssText = 'position:fixed;inset:0;z-index:2147483647;transition:opacity .25s ease';
    const root = host.attachShadow({ mode: 'closed' });
    const dark = matchMedia('(prefers-color-scheme: dark)').matches;
    root.innerHTML = `<style>${READER_CSS}</style>
      <div class="wrap" data-t="${dark ? 'dark' : 'light'}">
        <div class="bar">
          <button data-t="light">Light</button><button data-t="sepia">Sepia</button><button data-t="dark">Dark</button>
          <button data-f="-1">A−</button><button data-f="1">A+</button><button data-s>Serif / Sans</button>
          <button class="x">Close  Esc</button>
        </div>
        <article><div class="site"></div><h1></h1><div class="meta"></div><div class="body"></div></article>
      </div>`;
    const wrap = root.querySelector('.wrap');
    root.querySelector('.site').textContent = art.site;
    root.querySelector('h1').textContent = art.title;
    root.querySelector('.meta').textContent = [art.byline, `${art.minutes} min read`].filter(Boolean).join('  ·  ');
    root.querySelector('.body').append(art.node);
    let fs = 20;
    root.querySelectorAll('[data-t]').forEach((b) => { b.onclick = () => { wrap.dataset.t = b.dataset.t; }; });
    root.querySelectorAll('[data-f]').forEach((b) => {
      b.onclick = () => { fs = Math.min(30, Math.max(15, fs + Number(b.dataset.f))); wrap.style.setProperty('--fs', `${fs}px`); };
    });
    root.querySelector('[data-s]').onclick = () => wrap.classList.toggle('sans');
    const close = () => { removeEventListener('keydown', esc, true); reader(); };
    const esc = (e) => { if (e.key === 'Escape') { e.preventDefault(); close(); } };
    root.querySelector('.x').onclick = close;
    addEventListener('keydown', esc, true);
    document.documentElement.appendChild(host);
    document.documentElement.style.overflow = 'hidden';
    return 'ok';
  }

  // ───────────── floating video ─────────────
  async function floatVideo(mode) {
    if (document.pictureInPictureElement) {
      if (mode === 'auto') return 'already';
      await document.exitPictureInPicture();
      return 'exit';
    }
    const vids = Array.from(document.querySelectorAll('video')).filter((v) => v.readyState > 0);
    if (!vids.length) return 'none';
    vids.sort((a, b) => (Number(!b.paused) - Number(!a.paused)) || (b.clientWidth * b.clientHeight - a.clientWidth * a.clientHeight));
    const v = vids[0];
    if (mode === 'auto' && (v.paused || v.muted)) return 'paused';
    try {
      v.disablePictureInPicture = false;
      await v.requestPictureInPicture();
      return 'ok';
    } catch (e) { return 'error'; }
  }

  function unfloat() {
    if (document.pictureInPictureElement) document.exitPictureInPicture().catch(() => {});
  }

  // ───────────── mouse side buttons, once the page's own history runs out ─────────────
  document.addEventListener('mousedown', (e) => {
    if (e.button !== 3 && e.button !== 4) return;
    const nav = window.navigation;
    if (e.button === 3 && nav && !nav.canGoBack) post({ type: 'xnav', dir: -1 });
    if (e.button === 4 && nav && !nav.canGoForward) post({ type: 'xnav', dir: 1 });
  }, true);

  // ───────────── Chrome Web Store: "Add to Chrome" installs into Drift ─────────────
  if (/^chromewebstore\.google\.com$|^chrome\.google\.com$/.test(location.hostname)) {
    document.addEventListener('click', (e) => {
      const b = e.target && e.target.closest && e.target.closest('button, [role=button]');
      if (!b || !/^\s*(add to (chrome|edge)|get)\s*$/i.test(b.textContent || '')) return;
      const m = location.pathname.match(/\/([a-p]{32})(?:[/?#]|$)/);
      if (!m) return;
      e.preventDefault();
      e.stopPropagation();
      post({ type: 'cws-install', id: m[1] });
    }, true);
  }

  // ───────────── active upload tracking (keeps uploading tabs awake) ─────────────
  let uploads = 0;
  function bumpUpload(d) {
    const prev = uploads > 0;
    uploads = Math.max(0, uploads + d);
    if ((uploads > 0) !== prev) post({ type: 'upload-state', active: uploads > 0 });
  }
  function isUploadBody(body) {
    if (!body) return false;
    if (typeof FormData !== 'undefined' && body instanceof FormData) return true;
    if (typeof Blob !== 'undefined' && body instanceof Blob) return true;
    if (typeof ReadableStream !== 'undefined' && body instanceof ReadableStream) return true;
    if (body instanceof ArrayBuffer || ArrayBuffer.isView(body)) return body.byteLength > 4096;
    if (typeof body === 'string') return body.length > 4096;
    return false;
  }
  const origSend = XMLHttpRequest.prototype.send;
  XMLHttpRequest.prototype.send = function (body) {
    if (isUploadBody(body)) {
      let done = false;
      const fin = () => { if (!done) { done = true; bumpUpload(-1); } };
      bumpUpload(1);
      this.addEventListener('loadend', fin, { once: true });
    }
    return origSend.apply(this, arguments);
  };
  if (typeof window.fetch === 'function') {
    const origFetch = window.fetch;
    window.fetch = function (input, init) {
      const hasBody = (init && isUploadBody(init.body)) || (typeof Request !== 'undefined' && input instanceof Request && input.body != null);
      if (!hasBody) return origFetch.apply(this, arguments);
      bumpUpload(1);
      return origFetch.apply(this, arguments).finally(() => bumpUpload(-1));
    };
  }

  // ───────────── screen share tracking (avoids capture/sleep conflicts during calls) ─────────────
  if (navigator.mediaDevices && typeof navigator.mediaDevices.getDisplayMedia === 'function') {
    const origDisplayMedia = navigator.mediaDevices.getDisplayMedia.bind(navigator.mediaDevices);
    let shares = 0;
    const bumpShare = (d) => {
      const prev = shares > 0;
      shares = Math.max(0, shares + d);
      if ((shares > 0) !== prev) post({ type: 'screen-share', active: shares > 0 });
    };
    navigator.mediaDevices.getDisplayMedia = function () {
      post({ type: 'screen-share-starting' });
      return origDisplayMedia.apply(this, arguments).then((stream) => {
        const tracks = stream && typeof stream.getTracks === 'function' ? stream.getTracks() : [];
        if (tracks.length) {
          bumpShare(1);
          let alive = tracks.length;
          const onDone = () => { if (--alive === 0) bumpShare(-1); };
          tracks.forEach((tr) => tr.addEventListener('ended', onDone, { once: true }));
        } else {
          post({ type: 'screen-share', active: false });
        }
        return stream;
      }, (err) => {
        post({ type: 'screen-share', active: false });
        throw err;
      });
    };
  }

  // ───────────── peek: Shift+click a link ─────────────
  document.addEventListener('click', (e) => {
    if (!e.shiftKey || e.ctrlKey || e.metaKey || e.altKey || e.button !== 0) return;
    const a = e.target && e.target.closest && e.target.closest('a[href]');
    if (!a || !/^https?:/i.test(a.href)) return;
    e.preventDefault();
    e.stopPropagation();
    post({ type: 'peek', url: a.href });
  }, true);

  // ───────────── custom inspect element + console agent (dormant until opened) ─────────────
  let inspOn = false;
  let inspPickCleanup = null;
  let inspBox = null;
  let origConsole = null;
  const inspLogs = [];
  const inspNet = [];
  const origFetchForInsp = typeof window.fetch === 'function' ? window.fetch : null;
  const origXhrOpen = XMLHttpRequest.prototype.open;
  const origXhrSend = XMLHttpRequest.prototype.send;

  function fmtVal(a) {
    if (typeof a === 'string') return a;
    if (a instanceof Error) return a.stack || a.message || String(a);
    try { return JSON.stringify(a); } catch { return String(a); }
  }

  function pushInspLog(level, args) {
    const entry = {
      level,
      time: new Date().toLocaleTimeString(),
      text: Array.from(args).map(fmtVal).join(' ')
    };
    inspLogs.push(entry);
    if (inspLogs.length > 250) inspLogs.shift();
    if (inspOn) post({ type: 'inspect-console', ...entry });
  }

  function pushInspNet(entry) {
    inspNet.push(entry);
    if (inspNet.length > 150) inspNet.shift();
    if (inspOn) post({ type: 'inspect-network', entry });
  }

  function ensureInspHooks() {
    if (origConsole) return;
    origConsole = {
      log: console.log.bind(console),
      info: console.info.bind(console),
      warn: console.warn.bind(console),
      error: console.error.bind(console)
    };
    ['log', 'info', 'warn', 'error'].forEach((lvl) => {
      console[lvl] = function (...args) {
        pushInspLog(lvl, args);
        return origConsole[lvl](...args);
      };
    });
    window.addEventListener('error', (ev) => {
      pushInspLog('error', [ev.message || 'Uncaught error', ev.filename ? `${ev.filename}:${ev.lineno}` : '']);
    });
    window.addEventListener('unhandledrejection', (ev) => {
      pushInspLog('error', ['Unhandled rejection:', ev.reason]);
    });
    if (origFetchForInsp) {
      const prevFetch = window.fetch;
      window.fetch = function (input, init) {
        const url = typeof input === 'string' ? input : (input && input.url) || '';
        const method = ((init && init.method) || (input && input.method) || 'GET').toUpperCase();
        const t0 = performance.now();
        return prevFetch.apply(this, arguments).then((res) => {
          pushInspNet({ method, status: res.status, url, ms: Math.round(performance.now() - t0) });
          return res;
        }, (err) => {
          pushInspNet({ method, status: 'ERR', url, ms: Math.round(performance.now() - t0) });
          throw err;
        });
      };
    }
    XMLHttpRequest.prototype.open = function (method, url) {
      this._driftInsp = { method: String(method || 'GET').toUpperCase(), url: String(url || '') };
      return origXhrOpen.apply(this, arguments);
    };
    XMLHttpRequest.prototype.send = function () {
      if (this._driftInsp) {
        const info = this._driftInsp;
        const t0 = performance.now();
        this.addEventListener('loadend', () => {
          pushInspNet({ method: info.method, status: this.status || 'ERR', url: info.url, ms: Math.round(performance.now() - t0) });
        }, { once: true });
      }
      return origXhrSend.apply(this, arguments);
    };
  }

  function inspPath(el) {
    if (!el || el.nodeType !== 1) return '';
    if (el === document.documentElement) return 'html';
    if (el === document.body) return 'html > body';
    const parts = [];
    let cur = el;
    while (cur && cur.nodeType === 1 && cur !== document.documentElement) {
      let s = cur.localName;
      if (cur.id && /^[A-Za-z_][\w-]*$/.test(cur.id)) {
        parts.unshift(`#${cur.id}`);
        break;
      }
      const sibs = cur.parentElement ? Array.from(cur.parentElement.children).filter((x) => x.localName === cur.localName) : [];
      if (sibs.length > 1) s += `:nth-of-type(${sibs.indexOf(cur) + 1})`;
      parts.unshift(s);
      cur = cur.parentElement;
    }
    return parts.join(' > ');
  }

  function inspResolve(path) {
    try { return path ? document.querySelector(path) : null; } catch { return null; }
  }

  function inspDetail(el) {
    if (!el || el.nodeType !== 1) return null;
    const cs = getComputedStyle(el);
    const r = el.getBoundingClientRect();
    const attrs = {};
    for (let i = 0; i < Math.min(el.attributes.length, 24); i++) {
      const a = el.attributes[i];
      attrs[a.name] = a.value;
    }
    const keys = ['display', 'position', 'color', 'backgroundColor', 'fontSize', 'fontFamily',
      'fontWeight', 'padding', 'margin', 'border', 'borderRadius', 'opacity', 'zIndex', 'flexDirection', 'gap'];
    const styles = {};
    keys.forEach((k) => { styles[k] = el.style[k] || cs[k] || ''; });
    return {
      path: inspPath(el),
      tag: el.localName,
      box: { w: r.width, h: r.height, padding: cs.padding, margin: cs.margin },
      styles,
      attrs
    };
  }

  function inspHighlight(path) {
    if (inspBox) { inspBox.remove(); inspBox = null; }
    const el = typeof path === 'string' ? inspResolve(path) : path;
    if (!el || !el.getBoundingClientRect) return;
    const r = el.getBoundingClientRect();
    inspBox = document.createElement('div');
    inspBox.style.cssText = `position:fixed;left:${r.left}px;top:${r.top}px;width:${r.width}px;height:${r.height}px;` +
      'pointer-events:none;z-index:2147483645;border:2px solid #8b5cf6;background:rgba(139,92,246,.16);border-radius:4px;';
    document.documentElement.appendChild(inspBox);
    setTimeout(() => { if (inspBox) { inspBox.remove(); inspBox = null; } }, 1800);
  }

  function inspectDom(selectedPath) {
    const nodes = [];
    const walk = (el, depth) => {
      if (!el || el.nodeType !== 1 || nodes.length >= 220) return;
      const cls = typeof el.className === 'string' ? el.className.trim().split(/\s+/).slice(0, 3).join(' ') : '';
      let txt = '';
      if (!el.children.length) txt = (el.textContent || '').trim().slice(0, 60);
      nodes.push({ path: inspPath(el), tag: el.localName, id: el.id || '', cls, text: txt, depth });
      if (depth < 7) {
        for (let i = 0; i < el.children.length && nodes.length < 220; i++) walk(el.children[i], depth + 1);
      }
    };
    if (document.documentElement) walk(document.documentElement, 0);
    const target = inspResolve(selectedPath) || document.body || document.documentElement;
    return { nodes, selected: inspDetail(target), logs: inspLogs, net: inspNet, url: location.href, title: document.title };
  }

  function inspectStart(selectedPath) {
    inspOn = true;
    ensureInspHooks();
    return inspectDom(selectedPath);
  }

  function inspectStop() {
    inspOn = false;
    inspectPick(false);
    if (inspBox) { inspBox.remove(); inspBox = null; }
  }

  function inspectPick(active) {
    if (inspPickCleanup) { inspPickCleanup(); inspPickCleanup = null; }
    if (!active) return 'off';
    const box = document.createElement('div');
    box.style.cssText = 'position:fixed;left:0;top:0;width:0;height:0;pointer-events:none;z-index:2147483646;' +
      'border:2px solid #06b6d4;background:rgba(6,182,212,.16);border-radius:5px;transition:all .06s ease;';
    document.documentElement.appendChild(box);
    let cur = null;
    const over = (e) => {
      const el = document.elementFromPoint(e.clientX, e.clientY);
      if (!el || el === box || el === document.documentElement) return;
      cur = el;
      const r = el.getBoundingClientRect();
      box.style.left = `${r.left}px`; box.style.top = `${r.top}px`;
      box.style.width = `${r.width}px`; box.style.height = `${r.height}px`;
    };
    const click = (e) => {
      e.preventDefault(); e.stopPropagation(); e.stopImmediatePropagation();
      const chosen = cur || document.elementFromPoint(e.clientX, e.clientY);
      cleanup();
      if (chosen) post({ type: 'inspect-picked', selected: inspDetail(chosen) });
    };
    const key = (e) => { if (e.key === 'Escape') { e.preventDefault(); cleanup(); post({ type: 'inspect-picked', selected: null }); } };
    const cleanup = () => {
      removeEventListener('mousemove', over, true);
      removeEventListener('click', click, true);
      removeEventListener('keydown', key, true);
      box.remove();
      inspPickCleanup = null;
    };
    addEventListener('mousemove', over, true);
    addEventListener('click', click, true);
    addEventListener('keydown', key, true);
    inspPickCleanup = cleanup;
    return 'on';
  }

  function inspectSelect(path) {
    const el = inspResolve(path);
    if (el) inspHighlight(el);
    return inspDetail(el);
  }

  function inspectSetStyle(path, prop, value) {
    const el = inspResolve(path);
    if (!el) return null;
    el.style[prop] = value;
    return inspDetail(el);
  }

  function inspectSetAttr(path, name, value) {
    const el = inspResolve(path);
    if (!el || !name || /^on/i.test(name)) return null;
    if (value === '') el.removeAttribute(name);
    else el.setAttribute(name, value);
    return inspDetail(el);
  }

  function inspectStorage() {
    const readStore = (s) => {
      const out = {};
      try { for (let i = 0; i < Math.min(s.length, 80); i++) { const k = s.key(i); out[k] = String(s.getItem(k)).slice(0, 500); } } catch {}
      return out;
    };
    const cookies = {};
    try {
      (document.cookie || '').split(';').forEach((part) => {
        const i = part.indexOf('=');
        if (i > 0) cookies[part.slice(0, i).trim()] = part.slice(i + 1).trim();
      });
    } catch {}
    return { local: readStore(localStorage), session: readStore(sessionStorage), cookies };
  }

  function inspectEval(code) {
    try {
      // eslint-disable-next-line no-eval
      const res = (0, eval)(String(code || ''));
      return { result: res === undefined ? 'undefined' : fmtVal(res) };
    } catch (e) {
      return { error: e && (e.stack || e.message) ? (e.stack || e.message) : String(e) };
    }
  }

  const api = Object.freeze({
    snapshot, restore, fill, fillNew, showAccounts, applySite, pick, unhide, reader, floatVideo, unfloat,
    inspectStart, inspectStop, inspectPick, inspectDom, inspectSelect, inspectHighlight: inspHighlight,
    inspectSetStyle, inspectSetAttr, inspectStorage, inspectEval
  });
  Object.defineProperty(window, API, { value: api, writable: false, configurable: false, enumerable: false });
})();
