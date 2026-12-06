// "Make it yours": theme colours (up to three, from presets or a colour wheel), how strongly they
// tint the window, grain, the gradient's direction, and where the tabs go. Used on the new tab page
// and in Settings → Appearance. Every change shows at once in the window; it's saved when you let go.
const DriftLook = (() => {
  const PRESETS = [
    ['Slate', '#64748B'], ['Ocean', '#2F6F9F'], ['Violet', '#6D5BA8'], ['Rose', '#B5627A'], ['Ruby', '#A8434B'],
    ['Ember', '#C0643A'], ['Amber', '#C79A2E'], ['Jade', '#2E8B6A'], ['Graphite', '#6B6B73'],
  ];
  const DEFAULTS = { colors: [], intensity: 55, noise: 0, noiseKind: 'sand', angle: 135 };

  // ── colour maths (HSV, hue in degrees) ──
  function hexToHsv(hex) {
    const n = parseInt(hex.slice(1), 16);
    const r = (n >> 16 & 255) / 255, g = (n >> 8 & 255) / 255, b = (n & 255) / 255;
    const max = Math.max(r, g, b), min = Math.min(r, g, b), d = max - min;
    let hue = 0;
    if (d) hue = max === r ? ((g - b) / d + 6) % 6 : max === g ? (b - r) / d + 2 : (r - g) / d + 4;
    return { h: hue * 60, s: max ? d / max : 0, v: max };
  }
  function hsvToHex({ h, s, v }) {
    const f = (n) => { const k = (n + h / 60) % 6; return v - v * s * Math.max(0, Math.min(k, 4 - k, 1)); };
    return '#' + [f(5), f(3), f(1)].map((x) => Math.round(x * 255).toString(16).padStart(2, '0')).join('').toUpperCase();
  }

  function mount(box, init, opts = {}) {
    const send = opts.send || ((cmd, data) => Drift.send(cmd, data));
    let t = { ...DEFAULTS, ...(init.tint || {}) };
    t.colors = [...(t.colors || [])];
    let active = 0;
    let tabsOnTop = !!init.tabsOnTop;
    let sidebarRight = !!init.sidebarRight;

    // Live while dragging (one message per frame at most), saved when the drag ends.
    let pending = false;
    const push = (save) => {
      if (save) { send('tint', { ...t, save: true }); return; }
      if (pending) return;
      pending = true;
      requestAnimationFrame(() => { pending = false; send('tint', { ...t, save: false }); });
    };

    // ── presets ──
    const presets = h('div', { class: 'lk-presets' },
      h('button', { class: 'lk-sw lk-none', title: 'No theme colour', onclick: () => { t.colors = []; active = 0; draw(); push(true); } }),
      ...PRESETS.map(([name, c]) => h('button', { class: 'lk-sw', title: name, style: { '--c': c },
        onclick: () => { t.colors = [c]; active = 0; draw(); push(true); } })));

    // ── wheel ──
    const wheel = h('div', { class: 'lk-wheel' });
    const knobs = h('div', { class: 'lk-knobs' });
    wheel.append(knobs);
    const bright = h('input', { type: 'range', min: 8, max: 100, class: 'lk-bright', 'aria-label': 'Brightness' });
    const count = h('span', { class: 'lk-count' });
    const minus = h('button', { class: 'lk-mini', title: 'Remove this colour' }, '−');
    const plus = h('button', { class: 'lk-mini', title: 'Add a colour (up to 3)' }, '+');
    const reset = h('button', { class: 'lk-link' }, 'Reset');

    function pick(e, save) {
      const r = wheel.getBoundingClientRect();
      const R = r.width / 2;
      const dx = e.clientX - (r.left + R), dy = e.clientY - (r.top + R);
      let hue = Math.atan2(dy, dx) * 180 / Math.PI;
      if (hue < 0) hue += 360;
      const sat = Math.min(1, Math.hypot(dx, dy) / R);
      const v = t.colors[active] ? hexToHsv(t.colors[active]).v : 0.72;
      if (!t.colors.length) { t.colors = ['#000000']; active = 0; }
      t.colors[active] = hsvToHex({ h: hue, s: sat, v });
      draw();
      push(save);
    }
    wheel.addEventListener('pointerdown', (e) => {
      const k = e.target.closest('.lk-knob');
      if (k) { active = Number(k.dataset.i); draw(); }
      wheel.setPointerCapture(e.pointerId);
      pick(e, false);
      const move = (ev) => pick(ev, false);
      const up = (ev) => { wheel.removeEventListener('pointermove', move); wheel.removeEventListener('pointerup', up); pick(ev, true); };
      wheel.addEventListener('pointermove', move);
      wheel.addEventListener('pointerup', up);
    });
    bright.oninput = () => {
      if (!t.colors.length) return;
      const c = hexToHsv(t.colors[active]);
      c.v = bright.value / 100;
      t.colors[active] = hsvToHex(c);
      draw(); push(false);
    };
    bright.onchange = () => push(true);
    plus.onclick = () => {
      if (t.colors.length >= 3) return;
      const base = t.colors.length ? hexToHsv(t.colors[active]) : { h: 260, s: 0.5, v: 0.7 };
      t.colors.push(hsvToHex({ ...base, h: (base.h + 48) % 360 }));
      active = t.colors.length - 1;
      draw(); push(true);
    };
    minus.onclick = () => {
      if (t.colors.length <= 1) return;
      t.colors.splice(active, 1);
      active = Math.max(0, active - 1);
      draw(); push(true);
    };
    reset.onclick = () => { t = { ...DEFAULTS, colors: [] }; active = 0; draw(); push(true); };

    // ── sliders ──
    function slider(label, key, min, max) {
      const input = h('input', { type: 'range', min, max, value: t[key] });
      input.oninput = () => { t[key] = Number(input.value); push(false); };
      input.onchange = () => push(true);
      return { input, el: h('label', { class: 'lk-field' }, h('span', {}, label), input) };
    }
    const intensity = slider('Intensity', 'intensity', 0, 100);
    const noise = slider('Grain', 'noise', 0, 100);
    const kind = h('select', { class: 'lk-select', 'aria-label': 'Kind of grain' },
      ...[['sand', 'Sand'], ['film', 'Film'], ['paper', 'Paper']].map(([v, l]) => h('option', { value: v }, l)));
    kind.onchange = () => { t.noiseKind = kind.value; if (!t.noise) { t.noise = 35; noise.input.value = 35; } push(true); };
    noise.el.append(kind);

    // direction dial
    const dial = h('div', { class: 'lk-dial', title: 'Drag to turn' }, h('i'));
    const deg = h('span', { class: 'lk-deg' });
    function turn(e, save) {
      const r = dial.getBoundingClientRect();
      let a = Math.atan2(e.clientX - (r.left + r.width / 2), -(e.clientY - (r.top + r.height / 2))) * 180 / Math.PI;
      if (a < 0) a += 360;
      t.angle = Math.round(a / 5) * 5 % 360;
      drawDial(); push(save);
    }
    dial.addEventListener('pointerdown', (e) => {
      dial.setPointerCapture(e.pointerId);
      turn(e, false);
      const move = (ev) => turn(ev, false);
      const up = (ev) => { dial.removeEventListener('pointermove', move); dial.removeEventListener('pointerup', up); turn(ev, true); };
      dial.addEventListener('pointermove', move);
      dial.addEventListener('pointerup', up);
    });
    function drawDial() { dial.style.setProperty('--a', `${t.angle}deg`); deg.textContent = `${t.angle}°`; }

    // ── tab layout ──
    const card = (top, title, sub) => h('button', { class: 'lk-card', 'data-top': top ? '1' : '0',
      onclick: () => { tabsOnTop = top; send('set', { key: 'tabsOnTop', value: top }); drawLayout(); } },
      h('div', { class: `lk-mini-win ${top ? 'top' : 'side'}` }, h('i'), h('i'), h('i'), h('b')),
      h('div', { class: 'lk-card-txt' }, h('span', { class: 'lk-radio' }), h('div', {}, h('strong', {}, title), h('small', {}, sub))));
    const cards = h('div', { class: 'lk-cards' }, card(false, 'Sidebar', 'Tabs down the side'), card(true, 'Classic', 'Tabs along the top'));
    const side = h('div', { class: 'lk-seg' }, ...[[false, 'Left'], [true, 'Right']].map(([r, l]) =>
      h('button', { 'data-r': r ? '1' : '0', onclick: () => { sidebarRight = r; send('set', { key: 'sidebarRight', value: r }); drawLayout(); } }, l)));
    const sideRow = h('div', { class: 'lk-row' }, h('span', {}, 'Sidebar on the'), side);
    function drawLayout() {
      $$('.lk-card', cards).forEach((c) => c.classList.toggle('on', (c.dataset.top === '1') === tabsOnTop));
      $$('button', side).forEach((b) => b.classList.toggle('on', (b.dataset.r === '1') === sidebarRight));
      sideRow.classList.toggle('off', tabsOnTop);
      cards.classList.toggle('right', sidebarRight);
    }

    function draw() {
      const sel = t.colors.length === 1 ? t.colors[0].toUpperCase() : null;
      $$('.lk-sw', presets).forEach((b) => b.classList.toggle('on', b.classList.contains('lk-none') ? !t.colors.length : b.style.getPropertyValue('--c').toUpperCase() === sel));
      knobs.replaceChildren(...t.colors.map((c, i) => {
        const { h: hue, s } = hexToHsv(c);
        const a = hue * Math.PI / 180;
        return h('span', { class: `lk-knob${i === active ? ' on' : ''}`, 'data-i': i, title: c,
          style: { left: `${50 + Math.cos(a) * s * 50}%`, top: `${50 + Math.sin(a) * s * 50}%`, '--c': c } });
      }));
      const cur = t.colors[active];
      const hsv = cur ? hexToHsv(cur) : { h: 0, s: 0, v: 0.72 };
      bright.value = Math.round(hsv.v * 100);
      bright.disabled = !cur;
      bright.style.setProperty('--top', hsvToHex({ ...hsv, v: 1 }));
      wheel.style.setProperty('--dim', String(1 - Math.max(0.15, hsv.v)));
      count.textContent = t.colors.length ? `${active + 1} of ${t.colors.length} colour${t.colors.length > 1 ? 's' : ''}` : 'No colour';
      minus.disabled = t.colors.length <= 1;
      plus.disabled = t.colors.length >= 3;
      intensity.input.value = t.intensity;
      noise.input.value = t.noise;
      kind.value = t.noiseKind;
      drawDial();
      const g = t.colors.length > 1 ? `linear-gradient(${t.angle}deg, ${t.colors.join(', ')})` : (t.colors[0] || 'transparent');
      box.style.setProperty('--lk-tint', g);
    }

    box.classList.add('lk');
    box.replaceChildren(
      h('div', { class: 'lk-head' }, h('strong', {}, 'Make it yours'), h('small', {}, 'Pick the colours and layout that feel right for you.')),
      presets,
      h('div', { class: 'lk-grid' },
        h('div', { class: 'lk-wheelcol' }, wheel, bright,
          h('div', { class: 'lk-under' }, count, h('span', { class: 'lk-gap' }), reset, minus, plus)),
        h('div', { class: 'lk-fields' }, intensity.el, noise.el,
          h('div', { class: 'lk-field' }, h('span', {}, 'Direction'), h('div', { class: 'lk-dialrow' }, dial, deg)))),
      h('div', { class: 'lk-label' }, 'Choose how you’d like to see your tabs:'),
      cards, sideRow);
    draw();
    drawLayout();

    return {
      update(next) {
        if (next.tint) { t = { ...DEFAULTS, ...next.tint, colors: [...(next.tint.colors || [])] }; active = Math.min(active, Math.max(0, t.colors.length - 1)); }
        if ('tabsOnTop' in next) tabsOnTop = !!next.tabsOnTop;
        if ('sidebarRight' in next) sidebarRight = !!next.sidebarRight;
        draw(); drawLayout();
      },
    };
  }

  return { mount };
})();
