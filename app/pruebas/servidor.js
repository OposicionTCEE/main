// Servidor de prueba que hace lo mismo que la envoltura de la app (main/app/mac/TCEE.swift), para ver las pantallas en un
// navegador sin fabricar la app:  node main/app/pruebas/servidor.js <carpeta TCEE> [puerto]  →  http://localhost:<puerto>/app/
//   /app/<ruta>     → main/app/ui/<ruta>
//   /datos/<ruta>   → <TCEE>/<ruta>  (?hasta=N: los N primeros bytes; ?opcional=1: si no existe, 204 vacío)
//   /lista/<ruta>   → [{nombre, carpeta}] de una carpeta de <TCEE>
// Solo lectura, como la app.
'use strict';
const http = require('http');
const fs = require('fs');
const path = require('path');

const UI = path.join(__dirname, '..', 'ui');
const TIPOS = { '.html': 'text/html; charset=utf-8', '.css': 'text/css; charset=utf-8', '.js': 'text/javascript; charset=utf-8',
  '.json': 'application/json; charset=utf-8', '.svg': 'image/svg+xml', '.png': 'image/png', '.pdf': 'application/pdf',
  '.jpg': 'image/jpeg', '.jpeg': 'image/jpeg', '.woff2': 'font/woff2', '.woff': 'font/woff', '.ttf': 'font/ttf' };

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
        let datos = fs.readFileSync(f);
        const hasta = Number(url.searchParams.get('hasta'));
        if (hasta > 0) datos = datos.subarray(0, hasta);
        return enviar(200, datos, TIPOS[path.extname(f).toLowerCase()] || 'text/plain; charset=utf-8');
      }
      if (tipo === 'lista') {
        const d = dentro(raiz, rel);
        if (!d || !fs.existsSync(d)) return enviar(404, 'No existe', 'text/plain');
        const lista = fs.readdirSync(d).filter((n) => !n.startsWith('.')).sort()
          .map((n) => ({ nombre: n, carpeta: fs.statSync(path.join(d, n)).isDirectory() }));
        return enviar(200, JSON.stringify(lista), 'application/json; charset=utf-8');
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
