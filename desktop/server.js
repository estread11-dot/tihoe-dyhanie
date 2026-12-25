'use strict';
// «Тихое дыхание» для Windows: локальный сервер для веб-сборки Flutter.
//
// Почему нужен сервер: Flutter-приложение не запускается со страницы file://
// (двойной щелчок по index.html даёт вечное «загружается…»). Браузер выполняет
// код только с http(s)-адреса, а http://127.0.0.1 к тому же считается защищённым
// адресом, поэтому работают офлайн-кэш и удержание экрана.
//
// Сервер слушает только 127.0.0.1 (из сети недоступен), не требует npm-пакетов
// и при запуске с ярлыка сам завершается после закрытия окна приложения.
//
// Запуск:  node server.js [--port 8790] [--dir <папка сборки>] [--exit-when-idle]

const http = require('node:http');
const fs = require('node:fs');
const path = require('node:path');
const os = require('node:os');
const crypto = require('node:crypto');

function argValue(name, def) {
  const i = process.argv.indexOf(name);
  return i >= 0 && process.argv[i + 1] ? process.argv[i + 1] : def;
}

const PORT = Number(argValue('--port', process.env.TD_PORT || 8790));
const EXIT_WHEN_IDLE = process.argv.includes('--exit-when-idle');
const EXIT_IDLE_MS = 15000;
const DATA_DIR = path.join(process.env.LOCALAPPDATA || os.homedir(), 'TihoeDyhanie');
const LOG_FILE = path.join(DATA_DIR, 'server.log');

/** Папка сборки: --dir, иначе dist/web, иначе свежая tihoe_dyhanie/build/web. */
function findWebDir() {
  const explicit = argValue('--dir', '');
  const candidates = explicit ? [explicit] : [
    path.join(__dirname, '..', 'dist', 'web'),
    path.join(__dirname, '..', 'tihoe_dyhanie', 'build', 'web'),
  ];
  for (const c of candidates) {
    if (fs.existsSync(path.join(c, 'index.html')) && fs.existsSync(path.join(c, 'flutter_bootstrap.js'))) {
      return path.resolve(c);
    }
  }
  return null;
}

fs.mkdirSync(DATA_DIR, { recursive: true });
try { if (fs.statSync(LOG_FILE).size > 512 * 1024) fs.renameSync(LOG_FILE, LOG_FILE + '.old'); } catch { /* нет файла */ }
function log(...args) {
  const line = `${new Date().toISOString()} ${args.join(' ')}`;
  console.log(line);
  try { fs.appendFileSync(LOG_FILE, line + '\n'); } catch { /* ignore */ }
}

const WEB_DIR = findWebDir();
if (!WEB_DIR) {
  log('Не найдена веб-сборка (index.html + flutter_bootstrap.js). Укажите папку: --dir <путь>');
  process.exit(2);
}
const VERSION = (() => {
  try { return JSON.parse(fs.readFileSync(path.join(WEB_DIR, 'version.json'), 'utf8')).version; } catch { return '?'; }
})();

const MIME = {
  '.html': 'text/html; charset=utf-8',
  '.js': 'text/javascript; charset=utf-8',
  '.mjs': 'text/javascript; charset=utf-8',
  '.json': 'application/json; charset=utf-8',
  '.wasm': 'application/wasm',
  '.png': 'image/png',
  '.ico': 'image/x-icon',
  '.svg': 'image/svg+xml',
  '.ttf': 'font/ttf',
  '.otf': 'font/otf',
  '.woff2': 'font/woff2',
  '.wav': 'audio/wav',
  '.mp3': 'audio/mpeg',
  '.bin': 'application/octet-stream',
  '.frag': 'application/octet-stream',
  '.txt': 'text/plain; charset=utf-8',
  '.map': 'application/json; charset=utf-8',
};

// Небольшой скрипт, который сервер добавляет в index.html: по WebSocket он
// сообщает, что окно открыто. Сама сборка Flutter не меняется.
const DESKTOP_SCRIPT = `
(function () {
  function connect() {
    try {
      var ws = new WebSocket((location.protocol === 'https:' ? 'wss://' : 'ws://') + location.host + '/__alive');
      ws.onclose = function () { setTimeout(connect, 3000); };
    } catch (e) { /* без сервера (офлайн-кэш) просто ничего не делаем */ }
  }
  connect();
})();
`;
const INJECT_TAG = '<script src="__desktop.js" defer></script>';

let indexCache = null;
function indexHtml() {
  const file = path.join(WEB_DIR, 'index.html');
  const stat = fs.statSync(file);
  if (!indexCache || indexCache.mtime !== stat.mtimeMs) {
    let html = fs.readFileSync(file, 'utf8');
    html = html.includes('</body>') ? html.replace('</body>', `  ${INJECT_TAG}\n</body>`) : html + INJECT_TAG;
    indexCache = { mtime: stat.mtimeMs, body: Buffer.from(html, 'utf8') };
  }
  return indexCache.body;
}

function send(res, status, headers, body) {
  res.writeHead(status, { 'X-Content-Type-Options': 'nosniff', ...headers });
  res.end(body);
}

const windows = new Set();
let exitTimer = null;

function scheduleExit(ms) {
  if (!EXIT_WHEN_IDLE) return;
  clearTimeout(exitTimer);
  exitTimer = setTimeout(() => {
    if (windows.size) return;
    log('окно закрыто — сервер завершает работу');
    process.exit(0);
  }, ms);
}

const server = http.createServer((req, res) => {
  if (req.method !== 'GET' && req.method !== 'HEAD') { send(res, 405, { Allow: 'GET, HEAD' }, ''); return; }
  let url;
  try { url = new URL(req.url, 'http://localhost'); } catch { send(res, 400, {}, ''); return; }
  let pathname;
  try { pathname = decodeURIComponent(url.pathname); } catch { send(res, 400, {}, ''); return; }

  if (pathname === '/api/ping') {
    send(res, 200, { 'Content-Type': 'application/json', 'Cache-Control': 'no-store' },
      JSON.stringify({ app: 'tihoe-dyhanie', version: VERSION, windows: windows.size }));
    return;
  }
  if (pathname === '/__desktop.js') {
    send(res, 200, { 'Content-Type': MIME['.js'], 'Cache-Control': 'no-cache' }, DESKTOP_SCRIPT);
    return;
  }
  if (pathname === '/' || pathname === '/index.html') {
    send(res, 200, { 'Content-Type': MIME['.html'], 'Cache-Control': 'no-cache' }, req.method === 'HEAD' ? '' : indexHtml());
    return;
  }

  const file = path.normalize(path.join(WEB_DIR, pathname));
  if (!file.startsWith(WEB_DIR + path.sep)) { send(res, 403, {}, ''); return; }
  fs.stat(file, (err, stat) => {
    if (err || !stat.isFile()) {
      // Адрес без расширения — это экран внутри приложения: отдаём index.html.
      if (!path.extname(pathname)) {
        send(res, 200, { 'Content-Type': MIME['.html'], 'Cache-Control': 'no-cache' }, indexHtml());
      } else {
        send(res, 404, { 'Content-Type': 'text/plain; charset=utf-8' }, 'Не найдено');
      }
      return;
    }
    const ext = path.extname(file).toLowerCase();
    // Файлы с хешем в имени (main.dart.039d8e75.js) не меняются — их можно кешировать надолго.
    const hashed = /\.[0-9a-f]{8}\.[a-z0-9]+$/i.test(file);
    res.writeHead(200, {
      'Content-Type': MIME[ext] || 'application/octet-stream',
      'Content-Length': stat.size,
      'Cache-Control': hashed ? 'public, max-age=31536000, immutable' : 'no-cache',
      'X-Content-Type-Options': 'nosniff',
    });
    if (req.method === 'HEAD') { res.end(); return; }
    fs.createReadStream(file).on('error', () => res.destroy()).pipe(res);
  });
});

// WebSocket /__alive: только чтобы знать, открыто ли окно приложения.
const allowedOrigins = new Set([`http://127.0.0.1:${PORT}`, `http://localhost:${PORT}`]);
server.on('upgrade', (req, socket) => {
  const key = req.headers['sec-websocket-key'];
  if (req.url !== '/__alive' || !key || !allowedOrigins.has(req.headers.origin)) {
    socket.end('HTTP/1.1 403 Forbidden\r\n\r\n');
    return;
  }
  const accept = crypto.createHash('sha1').update(key + '258EAFA5-E914-47DA-95CA-C5AB0DC85B11').digest('base64');
  socket.write(`HTTP/1.1 101 Switching Protocols\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Accept: ${accept}\r\n\r\n`);
  windows.add(socket);
  clearTimeout(exitTimer);
  log('окно открыто, всего:', windows.size);
  const gone = () => {
    if (!windows.delete(socket)) return;
    log('окно закрыто, осталось:', windows.size);
    if (!windows.size) scheduleExit(EXIT_IDLE_MS);
  };
  socket.on('data', (d) => {
    // Кадр закрытия (opcode 8) — отвечаем закрытием; остальное не используется.
    if (d.length && (d[0] & 0x0f) === 0x8) { socket.end(Buffer.from([0x88, 0x00])); }
  });
  socket.on('close', gone);
  socket.on('error', gone);
});

server.on('error', (e) => {
  if (e.code === 'EADDRINUSE') {
    log(`порт ${PORT} занят (сервер уже запущен?)`);
    process.exit(EXIT_WHEN_IDLE ? 0 : 1);
  }
  log('ошибка сервера:', e.message);
});

server.listen(PORT, '127.0.0.1', () => {
  log(`Тихое дыхание ${VERSION}: http://127.0.0.1:${PORT}/  (сборка: ${WEB_DIR})`);
  // Если окно так и не открылось — не висим в фоне.
  scheduleExit(60000);
});

for (const sig of ['SIGINT', 'SIGTERM']) process.on(sig, () => process.exit(0));
