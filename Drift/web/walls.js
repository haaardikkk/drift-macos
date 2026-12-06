// Drift wallpapers: solids, gradients and images, each with a light and a dark version.
// A wallpaper is stored as "solid:<id>", "gradient:<id>", "image:<id>" or "custom".
const DriftWalls = (() => {
  const SOLIDS = [
    { id: 'lavender', name: 'Lavender', light: '#ebe6ff', dark: '#1c1736' },
    { id: 'sky', name: 'Sky', light: '#dfeeff', dark: '#0d1a30' },
    { id: 'sage', name: 'Sage', light: '#e1eee3', dark: '#122019' },
    { id: 'sand', name: 'Sand', light: '#f4ebdc', dark: '#221a10' },
    { id: 'blush', name: 'Blush', light: '#fbe4ea', dark: '#2a1119' },
    { id: 'mint', name: 'Mint', light: '#d9f4ec', dark: '#0b231d' },
    { id: 'graphite', name: 'Graphite', light: '#e8e8ee', dark: '#141419' },
    { id: 'ink', name: 'Ink', light: '#dde1f2', dark: '#080b18' },
  ];

  // Mesh gradients: several soft lights over a base. Light and dark are tuned separately.
  const g = (base, spots) => spots.map(([c, x, y, r]) => `radial-gradient(${r}% ${r}% at ${x}% ${y}%, ${c} 0%, transparent 70%)`).join(',') + `,${base}`;
  const GRADIENTS = [
    { id: 'aurora', name: 'Aurora',
      light: g('#f3f0ff', [['#c4b5fd', 12, 18, 60], ['#99f6e4', 85, 22, 55], ['#fbcfe8', 60, 95, 60]]),
      dark: g('#07061a', [['#6d28d9', 10, 15, 62], ['#0e7490', 88, 25, 55], ['#be185d', 55, 100, 60]]) },
    { id: 'ocean', name: 'Ocean',
      light: g('#eef7ff', [['#93c5fd', 15, 80, 65], ['#a5f3fc', 80, 15, 55], ['#c7d2fe', 70, 85, 50]]),
      dark: g('#020b18', [['#1d4ed8', 12, 85, 60], ['#0891b2', 85, 12, 55], ['#4338ca', 70, 90, 50]]) },
    { id: 'sunset', name: 'Sunset',
      light: g('#fff5ee', [['#fdba74', 10, 90, 60], ['#f9a8d4', 85, 20, 55], ['#fde68a', 50, 40, 45]]),
      dark: g('#170510', [['#ea580c', 12, 92, 58], ['#be123c', 85, 18, 55], ['#7e22ce', 55, 45, 45]]) },
    { id: 'forest', name: 'Forest',
      light: g('#f1f8f1', [['#86efac', 15, 20, 55], ['#bef264', 85, 85, 50], ['#5eead4', 70, 15, 45]]),
      dark: g('#03110a', [['#15803d', 15, 20, 58], ['#4d7c0f', 85, 88, 50], ['#0f766e', 70, 12, 45]]) },
    { id: 'peach', name: 'Peach',
      light: g('#fff7f1', [['#fecaca', 20, 20, 60], ['#fed7aa', 80, 70, 60], ['#e9d5ff', 50, 100, 50]]),
      dark: g('#1a0d0b', [['#9f1239', 20, 18, 58], ['#c2410c', 82, 72, 55], ['#6b21a8', 50, 100, 50]]) },
    { id: 'nebula', name: 'Nebula',
      light: g('#f5f3ff', [['#e9d5ff', 20, 30, 55], ['#bfdbfe', 75, 70, 60], ['#fbcfe8', 85, 15, 40]]),
      dark: g('#04030a', [['#a21caf', 20, 30, 55], ['#3730a3', 75, 72, 60], ['#0e7490', 88, 12, 40]]) },
    { id: 'mono', name: 'Mono',
      light: g('#f4f4f6', [['#d4d4d8', 15, 15, 60], ['#e4e4e7', 85, 85, 60]]),
      dark: g('#09090b', [['#3f3f46', 15, 15, 60], ['#27272a', 85, 85, 60]]) },
    { id: 'candy', name: 'Candy',
      light: g('#fdf4ff', [['#f0abfc', 15, 80, 55], ['#a5b4fc', 85, 20, 55], ['#99f6e4', 60, 50, 35]]),
      dark: g('#0d0518', [['#c026d3', 15, 82, 55], ['#4f46e5', 85, 20, 55], ['#0d9488', 60, 50, 35]]) },
  ];

  // ── illustrated scenes, drawn in code (day for light theme, night for dark) ──
  function rand(seed) { let s = seed; return () => (s = s * 16807 % 2147483647) / 2147483647; }
  function ridge(seed, base, amp, step, smooth) {
    const r = rand(seed);
    let y = base, pts = [];
    for (let x = -50; x <= 1650; x += step) {
      y = smooth ? base + Math.sin(x / 260 + seed) * amp * 0.6 + Math.sin(x / 97 + seed * 2) * amp * 0.25 : base + (r() - 0.5) * amp * 2;
      pts.push([x, Math.round(y)]);
    }
    let d = `M-50 1000 L${pts[0][0]} ${pts[0][1]}`;
    for (let i = 1; i < pts.length; i++) {
      if (smooth) { const [px, py] = pts[i - 1]; const [x, yy] = pts[i]; d += ` Q${px + step / 2} ${py} ${(px + x) / 2 + step / 4} ${(py + yy) / 2}`; }
      else d += ` L${pts[i][0]} ${pts[i][1]}`;
    }
    return d + ' L1650 1000 Z';
  }
  const sky = (id, a, b) => `<defs><linearGradient id="${id}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="${a}"/><stop offset="1" stop-color="${b}"/></linearGradient></defs><rect width="1600" height="1000" fill="url(#${id})"/>`;
  function stars(seed, n) { const r = rand(seed); let s = ''; for (let i = 0; i < n; i++) s += `<circle cx="${(r() * 1600) | 0}" cy="${(r() * 520) | 0}" r="${(r() * 1.6 + 0.4).toFixed(1)}" fill="#fff" opacity="${(r() * 0.7 + 0.2).toFixed(2)}"/>`; return s; }
  const layers = (seed, cols, top, gap, amp, step, smooth) => cols.map((c, i) => `<path d="${ridge(seed + i * 7, top + i * gap, amp * (1 - i * 0.12), step, smooth)}" fill="${c}"/>`).join('');

  const SCENES = {
    dunes: (dark) => sky('s', dark ? '#0b1030' : '#ffd9b0', dark ? '#3b2f6b' : '#ffeedd') + (dark ? stars(3, 140) + '<circle cx="1180" cy="230" r="70" fill="#f5f0ff"/>' : '<circle cx="1180" cy="300" r="110" fill="#fff4dc"/>')
      + layers(11, dark ? ['#4b3a7a', '#3a2c63', '#2b2150', '#1d163b'] : ['#f6c08f', '#eaa46f', '#d9874f', '#c26d3a'], 560, 110, 70, 80, true),
    peaks: (dark) => sky('s', dark ? '#050816' : '#cfe4ff', dark ? '#1e2a4f' : '#f1f7ff') + (dark ? stars(9, 180) : '')
      + layers(21, dark ? ['#2a3866', '#1f2a51', '#151d3b', '#0c1227'] : ['#9fb8dc', '#7f9cc8', '#5e7eb0', '#3f5e90'], 430, 120, 120, 60, false),
    coast: (dark) => sky('s', dark ? '#0a0f28' : '#bfe3ff', dark ? '#30305e' : '#fde7d4') + (dark ? stars(5, 120) + '<circle cx="420" cy="330" r="58" fill="#fff8e6"/>' : '<circle cx="420" cy="420" r="96" fill="#fff1c9"/>')
      + `<rect y="560" width="1600" height="440" fill="${dark ? '#13234a' : '#5fa8d8'}"/>`
      + Array.from({ length: 14 }, (_, i) => `<path d="M${-40 + (i % 3) * 40} ${590 + i * 30} q 120 -14 240 0 t 240 0 t 240 0 t 240 0 t 240 0 t 240 0 t 240 0" stroke="${dark ? '#2c4a86' : '#9ed2f0'}" stroke-width="3" fill="none" opacity="${0.3 + (i % 4) * 0.12}"/>`).join('')
      + `<rect x="${dark ? 395 : 380}" y="560" width="${dark ? 50 : 80}" height="440" fill="${dark ? '#fff8e6' : '#fff1c9'}" opacity=".18"/>`,
    hills: (dark) => sky('s', dark ? '#071226' : '#d7f0ff', dark ? '#183252' : '#f4fbff') + (dark ? stars(13, 150) + '<circle cx="1280" cy="210" r="50" fill="#eef6ff"/>' : '<ellipse cx="380" cy="230" rx="170" ry="40" fill="#fff" opacity=".9"/><ellipse cx="1150" cy="170" rx="130" ry="30" fill="#fff" opacity=".8"/>')
      + layers(31, dark ? ['#1d4a3c', '#163b30', '#0f2c24', '#0a1f19'] : ['#a6dba0', '#7cc47f', '#57a862', '#3b8a4c'], 560, 105, 80, 90, true),
    aurora: (dark) => sky('s', dark ? '#020617' : '#e0e7ff', dark ? '#0b1d33' : '#fdf2f8') + (dark ? stars(17, 220) : '')
      + [0, 1, 2].map((i) => `<path d="M-50 ${330 + i * 60} C 400 ${180 + i * 50}, 900 ${430 - i * 40}, 1650 ${260 + i * 40}" stroke="${['#34d399', '#22d3ee', '#a78bfa'][i]}" stroke-width="${90 - i * 20}" fill="none" opacity="${dark ? 0.35 : 0.28}" stroke-linecap="round"/>`).join('')
      + layers(41, dark ? ['#16213a', '#0f182c', '#090f1e'] : ['#c7d2fe', '#a5b4fc', '#818cf8'], 650, 110, 100, 70, false),
    glass: (dark) => `<rect width="1600" height="1000" fill="${dark ? '#0c0a1c' : '#f6f4ff'}"/>`
      + [[260, 220, 420, '#8b5cf6'], [1120, 320, 360, '#22d3ee'], [760, 760, 480, '#f472b6'], [1380, 860, 260, '#facc15']].map(([x, y, r, c]) => `<circle cx="${x}" cy="${y}" r="${r}" fill="${c}" opacity="${dark ? 0.32 : 0.28}"/>`).join('')
      + [[180, 520, 520, 300, -8], [880, 120, 460, 280, 10], [980, 560, 420, 300, -4]].map(([x, y, w, h, a]) => `<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="44" fill="${dark ? '#ffffff' : '#ffffff'}" opacity="${dark ? 0.06 : 0.45}" stroke="#fff" stroke-opacity="${dark ? 0.18 : 0.8}" stroke-width="2" transform="rotate(${a} ${x + w / 2} ${y + h / 2})"/>`).join(''),
  };
  const IMAGES = [
    { id: 'dunes', name: 'Dunes' }, { id: 'peaks', name: 'Peaks' }, { id: 'coast', name: 'Coast' },
    { id: 'hills', name: 'Hills' }, { id: 'aurora', name: 'Aurora sky' }, { id: 'glass', name: 'Glass' },
  ];

  const LEGACY = { aurora: 'gradient:aurora', ocean: 'gradient:ocean', sunset: 'gradient:sunset', nebula: 'gradient:nebula', forest: 'gradient:forest', mono: 'gradient:mono' };

  function parse(value) {
    value = LEGACY[value] || value || 'gradient:aurora';
    if (value === 'custom') return { kind: 'custom' };
    const [kind, id] = value.split(':');
    return { kind, id };
  }

  /** Is the wallpaper light under this theme (so text on it should be dark)? */
  function isLight(value, theme) {
    const p = parse(value);
    if (p.kind === 'custom') return false;
    if (p.kind === 'image') return theme !== 'dark' && p.id !== 'peaks';
    return theme !== 'dark';
  }

  /** Paints a wallpaper into an element. */
  function apply(el, value, theme, customUrl) {
    const p = parse(value);
    const dark = theme === 'dark';
    el.innerHTML = '';
    el.style.background = '';
    el.dataset.kind = p.kind;
    if (p.kind === 'solid') {
      const s = SOLIDS.find((x) => x.id === p.id) || SOLIDS[0];
      el.style.background = dark ? s.dark : s.light;
    } else if (p.kind === 'gradient') {
      const gr = GRADIENTS.find((x) => x.id === p.id) || GRADIENTS[0];
      const layer = document.createElement('div');
      layer.className = 'mesh';
      layer.style.background = dark ? gr.dark : gr.light;
      el.append(layer);
    } else if (p.kind === 'image') {
      const make = SCENES[p.id] || SCENES.dunes;
      el.innerHTML = `<svg viewBox="0 0 1600 1000" preserveAspectRatio="xMidYMid slice" xmlns="http://www.w3.org/2000/svg" style="position:absolute;inset:0;width:100%;height:100%">${make(dark)}</svg>`;
    } else if (customUrl) {
      el.style.background = `#000 url("${customUrl}") center / cover no-repeat`;
    }
  }

  /** A picker with Solids / Gradients / Images tabs. onPick(value) is called on choice; onUpload for "your own". */
  function picker(box, current, theme, onPick, onUpload) {
    const groups = [['solid', 'Solids', SOLIDS], ['gradient', 'Gradients', GRADIENTS], ['image', 'Images', IMAGES]];
    let tab = parse(current).kind === 'custom' ? 'image' : parse(current).kind;
    const draw = () => {
      box.innerHTML = '';
      const tabs = document.createElement('div');
      tabs.className = 'wtabs';
      groups.forEach(([k, label]) => {
        const b = document.createElement('button');
        b.type = 'button';
        b.textContent = label;
        b.className = k === tab ? 'on' : '';
        b.onclick = () => { tab = k; draw(); };
        tabs.append(b);
      });
      const grid = document.createElement('div');
      grid.className = 'wgrid';
      const [, , items] = groups.find(([k]) => k === tab);
      items.forEach((it) => {
        const val = `${tab}:${it.id}`;
        const cell = document.createElement('button');
        cell.type = 'button';
        cell.className = 'wcell' + (parse(current).kind === tab && parse(current).id === it.id ? ' on' : '');
        cell.title = it.name;
        const sw = document.createElement('div');
        sw.className = 'wsw';
        apply(sw, val, theme);
        const lab = document.createElement('span');
        lab.textContent = it.name;
        cell.append(sw, lab);
        cell.onclick = () => { current = val; onPick(val); draw(); };
        grid.append(cell);
      });
      if (tab === 'image' && onUpload) {
        const up = document.createElement('button');
        up.type = 'button';
        up.className = 'wcell up' + (current === 'custom' ? ' on' : '');
        up.innerHTML = '<div class="wsw"><b>+</b></div><span>Your own</span>';
        up.onclick = () => onUpload();
        grid.append(up);
      }
      box.append(tabs, grid);
    };
    draw();
    return { set(v) { current = v; draw(); } };
  }

  return { SOLIDS, GRADIENTS, IMAGES, apply, picker, parse, isLight, valid: (v) => v === 'custom' || /^(solid|gradient|image):[a-z0-9-]+$/.test(v) };
})();
