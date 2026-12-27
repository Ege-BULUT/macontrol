// Adds copy buttons to code blocks and collapses FAQ questions and changelog releases.
// The release (version, size, SHA-256) is written into the HTML at deploy time, so the pages work without this file.

// Downloads: the HTML offers the Mac app. Offer the visitor's own system instead, and move the Mac to the "Also for" line.
const releases = 'https://github.com/Ege-BULUT/macontrol/releases/download';
const builds = {
  android: {
    label: 'Download for Android',
    href: `${releases}/android-v{{android}}/macontrol-android-{{android}}.apk`,
    version: 'Version {{android}} preview',
    needs: 'Android 11+ · Free and open source',
    firstRun: 'The app comes from GitHub, not from Google Play, so Android asks before it installs it. The <a href="docs/android.html">Android guide</a> shows the steps.',
  },
  windows: {
    label: 'Download for Windows',
    href: `${releases}/v{{version}}/mctl-{{version}}-windows-x86_64.zip`,
    version: 'Version {{version}} preview, runs in the terminal',
    needs: '64-bit Windows 10 (1809) or later · Free and open source',
    firstRun: 'macontrol runs in Windows Terminal and is not signed yet, so SmartScreen may ask on the first run. The <a href="docs/terminal.html#windows">Windows guide</a> shows how to start it.',
  },
};
const ua = navigator.userAgent;
const touch = navigator.maxTouchPoints > 0;
const os = /Android/.test(ua) || (/X11; Linux/.test(ua) && touch && matchMedia('(pointer: coarse)').matches) ? 'android' // the second: Android's "Desktop site"
  : /Windows NT/.test(ua) ? 'windows'
  : /Macintosh/.test(ua) && !touch ? 'mac' // an iPad says Macintosh too
  : null;
const short = document.querySelectorAll('.top .btn, .dl .btn'); // these only say "Download"
if (builds[os]) {
  const build = builds[os];
  const mac = short[0].href;
  short.forEach((a) => { a.href = build.href; });
  document.querySelectorAll('.btn.os').forEach((a) => { a.href = build.href; a.lastChild.textContent = ' ' + build.label; });
  document.querySelectorAll(`.also [data-os="${os}"]`).forEach((a) => { a.href = mac; a.textContent = 'Mac'; a.dataset.os = 'mac'; });
  document.querySelectorAll('.get .ver').forEach((e) => { if (e.textContent.startsWith('Version')) e.textContent = build.version; });
  document.querySelectorAll('.req').forEach((e) => { e.textContent = build.needs; });
  document.querySelectorAll('.first-run').forEach((e) => { e.innerHTML = build.firstRun; });
} else if (!os) {
  // No app for this system (iPhone, iPad, Linux): "Download" leads to the choices, and the browser demo comes first.
  short.forEach((a) => { a.href = '/#get'; });
  document.querySelectorAll('.btn.os').forEach((a) => a.classList.add('quiet'));
  document.querySelectorAll('.hero .btn.quiet:not(.os)').forEach((a) => a.classList.remove('quiet'));
}

document.querySelectorAll('pre > code').forEach((code) => {
  const b = document.createElement('button');
  b.type = 'button';
  b.className = 'copy';
  b.textContent = 'Copy';
  b.addEventListener('click', () => {
    navigator.clipboard.writeText(code.innerText.trim()).then(
      () => { b.textContent = 'Copied'; setTimeout(() => { b.textContent = 'Copy'; }, 1600); },
      () => { b.textContent = 'Select and copy'; }
    );
  });
  const wrap = document.createElement('div');
  wrap.className = 'code';
  code.parentElement.before(wrap);
  wrap.append(code.parentElement, b);
});

// The Cosmos film plays while it is on the screen, unless the visitor paused it or asked for less motion.
const film = document.getElementById('film');
if (film && !matchMedia('(prefers-reduced-motion: reduce)').matches) {
  let away = true;
  new IntersectionObserver(([seen]) => {
    if (seen.isIntersecting && away) { away = false; film.play().catch(() => {}); }
    else if (!seen.isIntersecting && !film.paused) { away = true; film.pause(); }
  }, { threshold: 0.4 }).observe(film);
}

// Accordion: each .acc keeps its <h2>, and a button inside the heading shows or hides the .acc-body after it
// (the WAI-ARIA accordion pattern). Without JavaScript every answer stays open. data-open starts one open,
// a link to a section opens it, and find in page opens the one it matches (hidden="until-found").
document.querySelectorAll('.acc').forEach((acc) => {
  const h = acc.querySelector('h2');
  const body = acc.querySelector('.acc-body');
  const b = document.createElement('button');
  b.type = 'button';
  b.append(...h.childNodes);
  h.append(b);
  body.id = acc.id + '-body';
  b.setAttribute('aria-controls', body.id);
  acc.setOpen = (open) => {
    b.setAttribute('aria-expanded', open);
    body.hidden = open ? false : 'until-found';
  };
  b.addEventListener('click', () => acc.setOpen(body.hidden !== false));
  body.addEventListener('beforematch', () => acc.setOpen(true));
  acc.setOpen(acc.hasAttribute('data-open'));
});

function openTarget() {
  const el = location.hash && document.getElementById(decodeURIComponent(location.hash.slice(1)));
  if (el && el.setOpen) { el.setOpen(true); el.scrollIntoView(); }
}
addEventListener('hashchange', openTarget);
openTarget();
