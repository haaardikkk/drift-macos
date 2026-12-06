(() => {
  'use strict';
  const p = new URLSearchParams(location.search);
  const rawUrl = p.get('url') || '';
  const code = p.get('code') || 'ConnectionFailed';

  const titles = {
    Timeout: ['Connection timed out', 'took too long to respond.'],
    HostNameNotResolved: ['Site can’t be found', 'could not be resolved by DNS.'],
    Disconnected: ['You’re offline', 'Check your internet connection and try again.'],
    CannotConnect: ['Can’t connect to this site', 'refused or dropped the connection.'],
    ServerUnreachable: ['Server is unreachable', 'could not be reached right now.'],
    ConnectionReset: ['Connection was reset', 'closed the connection unexpectedly.'],
    ConnectionAborted: ['Connection interrupted', 'dropped before finishing.'],
    CertificateCommonNameIsIncorrect: ['Security warning', 'returned a certificate that doesn’t match its address.'],
    CertificateExpired: ['Certificate expired', 'has an expired security certificate.'],
    CertificateIsInvalid: ['Untrusted certificate', 'has an invalid security certificate.'],
    CertificateRevoked: ['Certificate revoked', 'had its security certificate revoked.'],
  };

  let host = rawUrl;
  try { host = new URL(rawUrl).hostname || rawUrl; } catch {}
  if (host) document.title = host;

  const [h, d] = titles[code] || ['This page can’t be reached', 'couldn’t be loaded right now.'];
  document.getElementById('title').textContent = h;
  document.getElementById('desc').textContent = rawUrl ? `${host} ${d}` : d;

  if (rawUrl) {
    const u = document.getElementById('url');
    u.textContent = rawUrl;
    u.style.display = 'block';
  }
  document.getElementById('code').textContent = `DRIFT_${code.replace(/([a-z])([A-Z])/g, '$1_$2').toUpperCase()}`;

  document.getElementById('retry').onclick = () => {
    if (rawUrl && /^https?:/i.test(rawUrl)) Drift.send('navigate', { url: rawUrl });
    else location.reload();
  };
  document.getElementById('back').onclick = () => history.back();
  document.getElementById('home').onclick = () => Drift.send('navigate', { url: 'about:newtab' });

  Drift.on('settings', (m) => { if (m.theme) applyTheme(m.theme, m.accent); });
  Drift.send('settings-get');
})();
