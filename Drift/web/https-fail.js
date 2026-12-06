const target = decodeURIComponent(location.hash.slice(1));
$('#host').textContent = hostOf(target) || target;
$('#back').onclick = () => { if (history.length > 2) history.go(-2); else Drift.send('close-tab'); };
$('#go').onclick = () => { if (/^http:\/\//i.test(target)) Drift.send('allow-http', { url: target }); };
