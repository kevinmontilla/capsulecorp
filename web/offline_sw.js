// Red primero, copia guardada si no hay red. Así una versión nueva se ve
// enseguida y la app sigue abriendo sin internet.
const CACHE = 'capsule-offline-v3';
const SHELL = [
  './', 'index.html', 'flutter_bootstrap.js', 'main.dart.js', 'manifest.json', 'rest_alarm.js',
  'favicon.png', 'assets/AssetManifest.bin.json', 'assets/FontManifest.json',
  'assets/fonts/MaterialIcons-Regular.otf',
  'assets/assets/fonts/Roboto-Regular.ttf',
  'assets/assets/fonts/Roboto-Medium.ttf',
  'assets/assets/fonts/Roboto-Bold.ttf',
  'assets/assets/fonts/Roboto-Black.ttf',
  'assets/assets/fonts/Roboto-Italic.ttf',
  'assets/assets/fonts/Roboto-BlackItalic.ttf',
  'assets/assets/data/exercises_es.json',
  'canvaskit/canvaskit.js', 'canvaskit/canvaskit.wasm',
  'canvaskit/chromium/canvaskit.js', 'canvaskit/chromium/canvaskit.wasm',
];
// Scripts de Firebase y fuentes, que vienen de otro dominio.
const EXTERNAL = ['www.gstatic.com', 'fonts.gstatic.com'];

self.addEventListener('install', (event) => {
  self.skipWaiting();
  // Uno a uno: si falta un archivo opcional, el resto se guarda igual.
  event.waitUntil(caches.open(CACHE).then((c) =>
    Promise.all(SHELL.map((url) => c.add(new Request(url, { cache: 'reload' })).catch(() => {})))));
});

self.addEventListener('activate', (event) => {
  event.waitUntil(caches.keys()
    .then((keys) => Promise.all(keys
      .filter((k) => k.startsWith('capsule-offline-') && k !== CACHE)
      .map((k) => caches.delete(k))))
    .then(() => self.clients.claim()));
});

// Fin del descanso con la app oculta o la pantalla bloqueada. El sistema puede
// dormir al navegador, así que se avisa lo antes que él deje.
let restTimer = null;
self.addEventListener('message', (event) => {
  const { type, at } = event.data || {};
  if (type !== 'rest' && type !== 'rest-cancel') return;
  clearTimeout(restTimer);
  if (type === 'rest-cancel') return;
  event.waitUntil(new Promise((resolve) => {
    restTimer = setTimeout(async () => {
      const pages = await self.clients.matchAll({ type: 'window', includeUncontrolled: true });
      if (!pages.some((p) => p.visibilityState === 'visible')) {
        await self.registration.showNotification('Descanso terminado', {
          body: 'Toca la siguiente serie.', tag: 'rest', renotify: true,
          icon: 'icons/Icon-192.png', vibrate: [200, 90, 200],
        });
      }
      resolve();
    }, Math.max(0, at - Date.now()));
  }));
});
self.addEventListener('notificationclick', (event) => {
  event.notification.close();
  event.waitUntil(self.clients.matchAll({ type: 'window', includeUncontrolled: true })
    .then((pages) => pages.length ? pages[0].focus() : self.clients.openWindow('./')));
});

// Imágenes de ejercicios: no cambian, así que primero la copia guardada.
const MEDIA = 'capsule-media-v1';
async function media(request) {
  const cache = await caches.open(MEDIA);
  const saved = await cache.match(request.url);
  if (saved) return saved;
  const response = await fetch(request);
  if (response.ok) cache.put(request.url, response.clone());
  return response;
}

self.addEventListener('fetch', (event) => {
  const url = new URL(event.request.url);
  if (event.request.method === 'GET' && url.hostname === 'raw.githubusercontent.com' &&
      url.pathname.includes('/exercises-dataset/')) {
    event.respondWith(media(event.request));
    return;
  }
  const own = url.origin === self.location.origin;
  if (event.request.method !== 'GET' || !(own || EXTERNAL.includes(url.hostname))) return;
  event.respondWith((async () => {
    const cache = await caches.open(CACHE);
    try {
      // Revalida lo propio: si no, el navegador mezcla archivos de dos versiones.
      const response = await fetch(event.request, own ? { cache: 'no-cache' } : {});
      if (response.ok || response.type === 'opaque') {
        cache.put(event.request, response.clone());
      }
      return response;
    } catch (error) {
      const saved = await cache.match(event.request, { ignoreSearch: own });
      if (saved) return saved;
      if (event.request.mode === 'navigate') {
        const page = await cache.match('index.html');
        if (page) return page;
      }
      throw error;
    }
  })());
});
