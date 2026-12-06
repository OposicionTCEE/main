// Servidor de prueba que hace lo mismo que la envoltura de la app (main/app/mac/TCEE.swift), para ver las pantallas en un
// navegador sin fabricar la app:  node main/app/pruebas/servidor.js <carpeta TCEE> [puerto]  →  http://localhost:<puerto>/app/
//   /app/<ruta>     → main/app/ui/<ruta>
//   /datos/<ruta>   → <TCEE>/<ruta>  (?hasta=N: los N primeros bytes; ?opcional=1: si no existe, 204 vacío; con Range, ese trozo)
//   /lista/<ruta>   → [{nombre, carpeta, modificado, tamano}] de una carpeta de <TCEE>
//   /audio/<fichero> → un audio del cante, de la carpeta TCEE_AUDIO (o <TCEE>/.cantes-audio), con peticiones de un trozo (Range)
// Solo lectura, como la app.
'use strict';
const http = require('http');
const fs = require('fs');
const path = require('path');

const UI = path.join(__dirname, '..', 'ui');
const AUDIO = { '.m4a': 'audio/mp4', '.mp3': 'audio/mpeg', '.wav': 'audio/wav', '.opus': 'audio/ogg', '.ogg': 'audio/ogg', '.aac': 'audio/aac' };
const TIPOS = { '.mp3': 'audio/mpeg', '.html': 'text/html; charset=utf-8', '.css': 'text/css; charset=utf-8', '.js': 'text/javascript; charset=utf-8',
  '.json': 'application/json; charset=utf-8', '.svg': 'image/svg+xml', '.png': 'image/png', '.pdf': 'application/pdf',
  '.jpg': 'image/jpeg', '.jpeg': 'image/jpeg', '.woff2': 'font/woff2', '.woff': 'font/woff', '.ttf': 'font/ttf' };

/** Un fichero entero o el trozo que pide la cabecera Range, como la envoltura (servirTrozo en TCEE.swift) */
function trozo(req, res, f, mime) {
  const total = fs.statSync(f).size;
  const m = /^bytes=(\d*)-(\d*)$/.exec(req.headers.range || '');
  if (!m || (!m[1] && !m[2])) {
    res.writeHead(200, { 'Content-Type': mime, 'Content-Length': total, 'Accept-Ranges': 'bytes', 'Cache-Control': 'no-store' });
    return res.end(fs.readFileSync(f));
  }
  const ini = m[1] ? Number(m[1]) : Math.max(0, total - Number(m[2]));
  const fin = m[1] && m[2] ? Math.min(Number(m[2]), total - 1) : total - 1;
  if (ini >= total || ini > fin) { res.writeHead(416, { 'Content-Range': `bytes */${total}` }); return res.end(); }
  const datos = Buffer.alloc(fin - ini + 1);
  const fd = fs.openSync(f, 'r');
  fs.readSync(fd, datos, 0, datos.length, ini);
  fs.closeSync(fd);
  res.writeHead(206, { 'Content-Type': mime, 'Content-Length': datos.length, 'Content-Range': `bytes ${ini}-${fin}/${total}`, 'Accept-Ranges': 'bytes', 'Cache-Control': 'no-store' });
  return res.end(datos);
}

function dentro(base, rel) {
  const destino = path.resolve(base, rel);
  return destino === base || destino.startsWith(base + path.sep) ? destino : null;
}

function crear(raizTCEE) {
  const raiz = path.resolve(raizTCEE);
  return http.createServer((req, res) => {
    const url = new URL(req.url, 'http://localhost');
    const trozos = decodeURIComponent(url.pathname).split('/').filter(Boolean);
    const tipo = trozos.shift();
    const rel = trozos.join('/');
    const enviar = (codigo, datos, mime) => { res.writeHead(codigo, { 'Content-Type': mime, 'Cache-Control': 'no-store' }); res.end(datos); };
    try {
      if (tipo === 'app' || tipo === 'datos') {
        const f = dentro(tipo === 'app' ? UI : raiz, tipo === 'app' && !rel ? 'index.html' : rel);
        if (!f) return enviar(403, 'Fuera de la carpeta TCEE', 'text/plain');
        if (!fs.existsSync(f) || fs.statSync(f).isDirectory()) {
          return url.searchParams.has('opcional') ? enviar(204, '', 'text/plain') : enviar(404, 'No existe', 'text/plain');
        }
        const hasta = Number(url.searchParams.get('hasta'));
        if (!hasta && req.headers.range) return trozo(req, res, f, TIPOS[path.extname(f).toLowerCase()] || AUDIO[path.extname(f).toLowerCase()] || 'application/octet-stream');
        let datos = fs.readFileSync(f);
        if (hasta > 0) datos = datos.subarray(0, hasta);
        return enviar(200, datos, TIPOS[path.extname(f).toLowerCase()] || 'text/plain; charset=utf-8');
      }
      if (tipo === 'lista') {
        const d = dentro(raiz, rel);
        if (!d || !fs.existsSync(d)) return enviar(404, 'No existe', 'text/plain');
        const lista = fs.readdirSync(d).filter((n) => !n.startsWith('.')).sort()
          .map((n) => { const st = fs.statSync(path.join(d, n)); return { nombre: n, carpeta: st.isDirectory(), modificado: Math.round(st.mtimeMs), tamano: st.size }; });
        return enviar(200, JSON.stringify(lista), 'application/json; charset=utf-8');
      }
      if (tipo === 'audio') {
        const carpeta = path.resolve(process.env.TCEE_AUDIO || path.join(raiz, '.cantes-audio'));
        const ext = path.extname(rel).toLowerCase();
        if (rel.includes('/') || rel.startsWith('.') || !AUDIO[ext]) return enviar(403, 'No es un audio', 'text/plain');
        const f = path.join(carpeta, rel);
        if (!fs.existsSync(f)) return enviar(404, 'No existe', 'text/plain');
        return trozo(req, res, f, AUDIO[ext]);
      }
      return enviar(404, 'No existe', 'text/plain');
    } catch (e) { return enviar(500, String(e), 'text/plain'); }
  });
}

if (require.main === module) {
  const [raiz, puerto = '8765'] = process.argv.slice(2);
  if (!raiz) { console.error('Uso: node servidor.js <carpeta TCEE> [puerto]'); process.exit(1); }
  crear(raiz).listen(Number(puerto), () => console.log(`http://localhost:${puerto}/app/`));
}
module.exports = { crear };
