// Change this on every release, together with APP_VERSION in index.html, or phones keep the old files
const CACHE = 'grocery-v22.2';

// With a weak signal, waiting forever for the newest page is worse than showing the saved one
const PAGE_WAIT_MS = 3000;

const FILES = [
  './',
  'index.html',
  'config.js',
  'vendor/supabase.js',
  'manifest.json',
  'fonts/plus-jakarta-sans-latin.woff2',
  'icons/icon-192.png',
  'icons/icon-512.png',
  'icons/google-g.svg',
  // The web pages next to the app. Keep the slash: without it Cloudflare answers with a redirect.
  'pages.css',
  'privacy/',
  'delete-account/',
  'about/'
];

self.addEventListener('install', event => {
  // 'reload' skips the browser's own cache, so a release never saves stale files
  const requests = FILES.map(file => new Request(file, { cache: 'reload' }));
  event.waitUntil(
    caches.open(CACHE)
      .then(cache => cache.addAll(requests))
      .then(() => self.skipWaiting())
  );
});

self.addEventListener('activate', event => {
  // Only remove our own old caches: other projects can share localhost:8000
  event.waitUntil(
    caches.keys()
      .then(names => Promise.all(
        names
          .filter(name => name.startsWith('grocery-') && name !== CACHE)
          .map(name => caches.delete(name))
      ))
      .then(() => self.clients.claim())
  );
});

// The page itself: newest version from the internet, or the saved copy when that isn't possible
async function getPage(request) {
  // Google sign-in comes back with ?code=… in the address. It's the same page.
  const saved = await caches.open(CACHE).then(cache => cache.match(request, { ignoreSearch: true }));
  // 'no-cache' makes the browser check with the server instead of reusing its own older copy.
  // Wait for the whole page: with a weak signal it can also stop halfway.
  const fresh = fetch(request, { cache: 'no-cache' }).then(async response =>
    response.ok ? new Response(await response.blob(), response) : response);
  if (!saved) return fresh;
  const tooSlow = new Promise(resolve => setTimeout(resolve, PAGE_WAIT_MS));
  try {
    const response = await Promise.race([fresh, tooSlow]);
    if (response && response.status < 500) return response;
  } catch { /* offline */ }
  return saved;
}

// Everything else: saved copy first, because it belongs to this version and opens instantly
async function getFile(request) {
  const saved = await caches.open(CACHE).then(cache => cache.match(request));
  return saved || fetch(request);
}

// config.js can change without a new version (the Supabase key). So the saved copy is used,
// and also renewed for the next opening.
async function renewSaved(request) {
  try {
    const response = await fetch(request, { cache: 'no-cache' });
    const isScript = (response.headers.get('Content-Type') || '').includes('javascript');
    if (response.ok && isScript) await caches.open(CACHE).then(cache => cache.put(request, response));
  } catch { /* offline */ }
}

self.addEventListener('fetch', event => {
  const { request } = event;

  // Leave other sites alone. Supabase is one of them: its answers are private and must be fresh,
  // so they are never saved here.
  if (request.method !== 'GET' || new URL(request.url).origin !== self.location.origin) return;

  event.respondWith(request.mode === 'navigate' ? getPage(request) : getFile(request));
  if (request.url.endsWith('/config.js')) event.waitUntil(renewSaved(request));
});
