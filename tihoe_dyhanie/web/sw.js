/*
 * Service worker «Тихого дыхания»: работа без интернета после первого
 * успешного открытия.
 *
 * Стратегия:
 *  - при установке кешируются оболочка приложения (index.html, загрузчик,
 *    иконки) и все файлы с хешем в имени из precache_manifest.json
 *    (код приложения, шрифты, звуки);
 *  - после запуска страница сообщает, какие файлы она реально загрузила
 *    (в том числе нужный этому браузеру вариант CanvasKit), и они тоже
 *    кешируются;
 *  - файлы с хешем в имени отдаются из кеша (их содержимое не меняется);
 *  - остальные файлы — «сначала сеть» с таймаутом, при отсутствии сети —
 *    из кеша. Так после обновления сайта не смешаются старые и новые файлы.
 */
'use strict';

const CACHE = 'tihoe-dyhanie-v1';
const NETWORK_TIMEOUT_MS = 3500;
const SHELL = [
  './',
  'index.html',
  'flutter_bootstrap.js',
  'flutter.js',
  'manifest.json',
  'favicon.png',
  'icons/Icon-192.png',
  'icons/Icon-512.png',
  'icons/Icon-maskable-192.png',
  'icons/Icon-maskable-512.png',
];

function scoped(path) {
  return new URL(path, self.registration.scope).href;
}

async function readManifest() {
  const response = await fetch(scoped('precache_manifest.json'), { cache: 'no-cache' });
  if (!response.ok) throw new Error('precache_manifest.json: ' + response.status);
  const manifest = await response.clone().json();
  return { manifest, response };
}

async function precache() {
  const cache = await caches.open(CACHE);
  const { manifest, response } = await readManifest();
  const hashed = manifest.entries
    .filter((e) => e.urlHashed)
    .map((e) => e.url);
  const urls = [...SHELL, ...hashed].map(scoped);
  // cache: 'no-cache' — берём актуальные версии, а не устаревшие из HTTP-кеша.
  await cache.addAll(urls.map((u) => new Request(u, { cache: 'no-cache' })));
  await cache.put(scoped('precache_manifest.json'), response);
}

self.addEventListener('install', (event) => {
  event.waitUntil(precache().then(() => self.skipWaiting()));
});

self.addEventListener('activate', (event) => {
  event.waitUntil((async () => {
    const keys = await caches.keys();
    await Promise.all(keys
      .filter((k) => k.startsWith('tihoe-dyhanie-') && k !== CACHE)
      .map((k) => caches.delete(k)));
    await self.clients.claim();
  })());
});

function isHashed(url) {
  // main.dart.68b2b373.js, assets/...Roboto-Regular.79e85140.ttf, NOTICES.84b22225
  return /\.[0-9a-f]{8}(\.[a-z0-9]+)?$/i.test(new URL(url).pathname);
}

async function cacheFirst(request) {
  const cache = await caches.open(CACHE);
  const cached = await cache.match(request, { ignoreSearch: true });
  if (cached) return cached;
  const response = await fetch(request);
  if (response.ok && response.type === 'basic') {
    await cache.put(request, response.clone());
  }
  return response;
}

async function networkFirst(request, fallbackKey) {
  const cache = await caches.open(CACHE);
  const cached = (await cache.match(request, { ignoreSearch: true })) ||
    (fallbackKey ? await cache.match(scoped(fallbackKey)) : undefined);

  const network = fetch(request).then(async (response) => {
    if (response.ok && response.type === 'basic') {
      await cache.put(request, response.clone());
      return response;
    }
    if (cached) return cached;
    return response;
  });

  if (!cached) return network;
  const timeout = new Promise((resolve) =>
    setTimeout(() => resolve(cached), NETWORK_TIMEOUT_MS));
  return Promise.race([network.catch(() => cached), timeout]);
}

self.addEventListener('fetch', (event) => {
  const request = event.request;
  if (request.method !== 'GET') return;
  const url = new URL(request.url);
  if (url.origin !== self.location.origin) return;
  if (url.pathname.endsWith('/sw.js')) return;

  if (request.mode === 'navigate') {
    event.respondWith(networkFirst(request, 'index.html'));
    return;
  }
  event.respondWith(isHashed(request.url) ? cacheFirst(request) : networkFirst(request));
});

// Страница присылает список файлов, которые она загрузила при запуске.
self.addEventListener('message', (event) => {
  const data = event.data || {};
  if (data.type !== 'cache-urls' || !Array.isArray(data.urls)) return;
  event.waitUntil((async () => {
    const cache = await caches.open(CACHE);
    let cached = 0;
    let failed = 0;
    for (const u of data.urls) {
      try {
        const url = new URL(u);
        if (url.origin !== self.location.origin) continue;
        if (url.pathname.endsWith('/sw.js')) continue;
        if (await cache.match(url.href, { ignoreSearch: true })) {
          cached++;
          continue;
        }
        const response = await fetch(url.href);
        if (response.ok && response.type === 'basic') {
          await cache.put(url.href, response);
          cached++;
        } else {
          failed++;
        }
      } catch (e) {
        failed++;
      }
    }
    const removed = await pruneOutdated(cache);
    if (event.source) {
      event.source.postMessage({ type: 'cache-urls-done', cached, failed, removed });
    }
  })());
});

// Удаляет из кеша файлы с хешем в имени, которых нет в актуальном
// precache_manifest.json (остались от предыдущей версии сайта).
async function pruneOutdated(cache) {
  try {
    const { manifest, response } = await readManifest();
    await cache.put(scoped('precache_manifest.json'), response);
    const current = new Set(manifest.entries.map((e) => scoped(e.url)));
    let removed = 0;
    for (const request of await cache.keys()) {
      if (isHashed(request.url) && !current.has(request.url)) {
        await cache.delete(request);
        removed++;
      }
    }
    return removed;
  } catch (e) {
    return 0; // нет сети — чистить нечего и незачем
  }
}
