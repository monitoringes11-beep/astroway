// Сервер обратной связи AstroWay: принимает отзыв из приложения и пересылает в Telegram.
// Ключ бота хранится только здесь, в переменной окружения, и в приложение не попадает.
//
// Запуск (Node.js 18+, без сторонних пакетов):
//   TG_TOKEN=123:abc TG_CHAT=123456 PORT=8080 node feedback_proxy.js
// Снаружи ставьте за nginx/caddy с HTTPS. Адрес вида https://ваш-домен/feedback
// передаётся в сборку: --dart-define=FEEDBACK_URL=https://ваш-домен/feedback

const http = require('http');

const TOKEN = process.env.TG_TOKEN;
const CHAT = process.env.TG_CHAT;
const PORT = Number(process.env.PORT || 8080);
const MAX_BODY = 8 * 1024; // байт
const MAX_TEXT = 3500; // символов, лимит Telegram 4096
const PER_IP_PER_HOUR = 10;

if (!TOKEN || !CHAT) {
  console.error('Задайте TG_TOKEN и TG_CHAT');
  process.exit(1);
}

const hits = new Map(); // ip -> [время запросов]

function limited(ip) {
  const now = Date.now();
  const list = (hits.get(ip) || []).filter((t) => now - t < 3600_000);
  list.push(now);
  hits.set(ip, list);
  return list.length > PER_IP_PER_HOUR;
}

setInterval(() => {
  const now = Date.now();
  for (const [ip, list] of hits) if (list.every((t) => now - t >= 3600_000)) hits.delete(ip);
}, 600_000).unref();

function reply(res, code) {
  // CORS: веб-версия (айфон по ссылке) может прочитать ответ
  res.writeHead(code, { 'Content-Type': 'application/json', 'Access-Control-Allow-Origin': '*' });
  res.end(JSON.stringify({ ok: code === 200 }));
}

http
  .createServer((req, res) => {
    if (req.method !== 'POST' || req.url !== '/feedback') return reply(res, 404);
    const ip = (req.headers['x-real-ip'] || req.socket.remoteAddress || '').toString();
    if (limited(ip)) return reply(res, 429);

    let size = 0;
    const chunks = [];
    req.on('data', (c) => {
      size += c.length;
      if (size > MAX_BODY) {
        reply(res, 413);
        req.destroy();
      } else {
        chunks.push(c);
      }
    });
    req.on('end', async () => {
      if (res.writableEnded) return;
      let text;
      try {
        text = JSON.parse(Buffer.concat(chunks).toString('utf8')).text;
      } catch {
        return reply(res, 400);
      }
      if (typeof text !== 'string' || !text.trim()) return reply(res, 400);
      try {
        const tg = await fetch(`https://api.telegram.org/bot${TOKEN}/sendMessage`, {
          method: 'POST',
          headers: { 'Content-Type': 'application/json' },
          body: JSON.stringify({ chat_id: CHAT, text: text.slice(0, MAX_TEXT) }),
        });
        reply(res, tg.ok ? 200 : 502);
      } catch {
        reply(res, 502);
      }
    });
  })
  .listen(PORT, () => console.log(`AstroWay feedback proxy на порту ${PORT}`));
