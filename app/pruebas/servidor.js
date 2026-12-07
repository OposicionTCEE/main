// Servidor de prueba que hace lo mismo que la envoltura de la app (main/app/mac/TCEE.swift), para ver las pantallas en un
// navegador sin fabricar la app:  node main/app/pruebas/servidor.js <carpeta TCEE> [puerto]  →  http://localhost:<puerto>/app/
//   /app/<ruta>     → main/app/ui/<ruta>
//   /datos/<ruta>   → <TCEE>/<ruta>  (?hasta=N: los N primeros bytes; ?opcional=1: si no existe, 204 vacío; con Range, ese trozo)
//   /lista/<ruta>   → [{nombre, carpeta, modificado, tamano}] de una carpeta de <TCEE>
//   /audio/<fichero> → un audio del cante, de la carpeta TCEE_AUDIO (o <TCEE>/.cantes-audio), con peticiones de un trozo (Range)
//   POST /onda      → la forma de onda de un audio del cante (la envoltura la da por el puente, op «onda», desde la 0.6; clase
//                     OndaAudio de TCEE.swift): {fichero} → {ok, onda: [0-100 cada 0,1 s], paso}. Aquí, con ffmpeg, como el panel.
//   POST /git       → lo que la envoltura hace con git (clase GitMac de TCEE.swift; main/APP.md §15): {op, …} → {ok, …}, con el git de
//                     verdad sobre la carpeta de prueba (preparar_git.js la prepara, con su «GitHub» en carpetas locales). «Sincronizar»
//                     es una imitación del script (guarda, baja y sube, e informa igual), que solo toca esas carpetas. La cuenta de
//                     GitHub (clase CuentaGitHub, órdenes github…) se imita sin red: ver opCuenta.
// Solo lectura, como la app (salvo POST /git, que imita Sincronizar en la carpeta de prueba).
'use strict';
const http = require('http');
const fs = require('fs');
const path = require('path');
const { execFile, spawn } = require('child_process');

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

// ---------------------------------------------------------------- forma de onda, como la envoltura (TCEE.swift, clase OndaAudio)
const carpetaAudio = (raiz) => path.resolve(process.env.TCEE_AUDIO || path.join(raiz, '.cantes-audio'));
/** El sonido más alto de cada 0,1 s, de 0 a 100 (100 = el más alto del audio). Con ffmpeg (mono a 8 kHz), como el panel (extension/cante.js) */
function opOnda(raiz, c) {
  return new Promise((ok) => {
    const nombre = String(c.fichero || '');
    const ext = path.extname(nombre).toLowerCase();
    if (!nombre || nombre.includes('/') || nombre.startsWith('.') || !['.m4a', '.mp4', '.mp3', '.wav', '.aac', '.caf', '.aif', '.aiff'].includes(ext)) {
      return ok({ ok: false, codigo: 'nombre', error: 'No es un audio del cante.' });
    }
    const f = path.join(carpetaAudio(raiz), nombre);
    if (!fs.existsSync(f)) return ok({ ok: false, codigo: 'falta', error: 'El audio no está en este Mac.' });
    const picos = [];
    let max = 0, n = 0, resto = null;
    const p = spawn(process.env.FFMPEG || 'ffmpeg', ['-hide_banner', '-nostdin', '-i', f, '-ac', '1', '-ar', '8000', '-f', 's16le', '-'], { stdio: ['ignore', 'pipe', 'ignore'] });
    p.stdout.on('data', (b) => {
      if (resto) { b = Buffer.concat([resto, b]); resto = null; }
      const fin = b.length - (b.length % 2);
      for (let i = 0; i < fin; i += 2) { const v = Math.abs(b.readInt16LE(i)); if (v > max) max = v; if (++n === 800) { picos.push(max); max = 0; n = 0; } }
      if (fin < b.length) resto = b.subarray(fin);
    });
    p.on('error', () => ok({ ok: false, codigo: 'formato', error: 'Sin ffmpeg para leer el audio.' }));
    p.on('close', (codigo) => {
      if (n) picos.push(max);
      if (codigo !== 0 && !picos.length) return ok({ ok: false, codigo: 'formato', error: 'No se puede leer este audio.' });
      const tope = Math.max(1, picos.reduce((a, b) => (b > a ? b : a), 0));
      return ok({ ok: true, onda: picos.map((v) => Math.min(100, Math.round((v / tope) * 100))), paso: 0.1 });
    });
  });
}

// ---------------------------------------------------------------- git, como la envoltura (TCEE.swift, clase GitMac)
const REPOS = ['main', 'temario', 'progreso', 'test', 'idiomas'];
const CARPETA_TEMA = /^Ejercicio-[34]\/Parte-[AB]\/[34]\.[AB]\.[0-9]+$/;
const MAIN_TEX = /^Ejercicio-[34]\/Parte-[AB]\/[34]\.[AB]\.[0-9]+\/main\.tex$/;
const HUELLA = /^[0-9a-f]{7,40}$/;

function entornoGit(raiz) {
  const conf = path.join(path.dirname(raiz), 'gitconfig');
  return { ...process.env, GIT_TERMINAL_PROMPT: '0', GIT_OPTIONAL_LOCKS: '0', ...(fs.existsSync(conf) ? { GIT_CONFIG_GLOBAL: conf, GIT_CONFIG_NOSYSTEM: '1' } : {}) };
}
const ejecutar = (cwd, args, env) => new Promise((ok) => {
  execFile('git', args, { cwd, env, maxBuffer: 256 << 20, encoding: 'utf8' }, (err, salida, error) => {
    ok({ codigo: err ? (typeof err.code === 'number' ? err.code : 1) : 0, salida: salida || '', error: error || '' });
  });
});

// ---------------------------------------------------------------- la cuenta de GitHub, imitada (clase CuentaGitHub de TCEE.swift)
// Sin red ni llavero: «Vincular» da siempre el mismo código y la cuenta queda vinculada a la tercera vez que Ajustes mira si ya está
// (la página mira cada 2 s). Con TCEE_PRUEBA_SIN_APP=1, como si faltara registrar la app en GitHub (main/config/github.json).
const CUENTA = { vinculada: false, flujo: 'ninguno', miradas: 0 };
function opCuenta(c) {
  const configurado = !process.env.TCEE_PRUEBA_SIN_APP;
  if (c.op === 'githubCuenta') {
    if (CUENTA.flujo === 'esperando' && ++CUENTA.miradas >= 3) { CUENTA.flujo = 'hecho'; CUENTA.vinculada = true; }
    const r = { ok: true, configurado, clientId: configurado ? 'Ov23liPRUEBA00000000' : '', vinculada: CUENTA.vinculada, flujo: CUENTA.flujo, flujoError: '' };
    if (CUENTA.vinculada) Object.assign(r, { login: 'marceloortegar', nombre: 'Cuenta de prueba', avatar: '', caducada: false });
    if (CUENTA.flujo === 'esperando') Object.assign(r, { codigo: 'WDJB-MJHT', url: 'https://github.com/login/device' });
    return r;
  }
  if (c.op === 'githubVincular') {
    if (!configurado) return { ok: false, codigo: 'sinApp', error: 'Falta registrar la app en GitHub (main/config/github.json).' };
    if (CUENTA.flujo !== 'esperando') { CUENTA.flujo = 'esperando'; CUENTA.miradas = 0; }
    return { ok: true, codigo: 'WDJB-MJHT', url: 'https://github.com/login/device' };
  }
  if (c.op === 'githubCancelar') { CUENTA.flujo = 'ninguno'; return { ok: true }; }
  if (c.op === 'githubDesvincular') { CUENTA.flujo = 'ninguno'; CUENTA.vinculada = false; return { ok: true }; }
  return null;
}

async function opGit(raiz, c) {
  const cuenta = /^github/.test(c.op || '') ? opCuenta(c) : null;
  if (cuenta) return cuenta;
  const env = entornoGit(raiz);
  const en = (r) => path.join(raiz, r);
  const esRepo = (r) => fs.existsSync(path.join(raiz, r, '.git'));
  const limpio = (x) => x.salida.trim();
  if (c.op === 'info') return { ok: true, version: 'prueba', raiz };
  if (c.op === 'gitEstado') {
    const repos = [];
    for (const nombre of REPOS) {
      const r = { nombre, existe: esRepo(nombre) };
      if (r.existe) {
        const st = await ejecutar(en(nombre), ['status', '--porcelain=v2', '--branch'], env);
        let pendientes = 0;
        for (const l of st.salida.split('\n')) {
          if (l.startsWith('# branch.head ')) r.rama = l.slice(14);
          else if (l.startsWith('# branch.oid ')) r.cabeza = l.slice(13);
          else if (l.startsWith('# branch.upstream ')) r.arriba = l.slice(18);
          else if (l.startsWith('# branch.ab ')) { const [a, b] = l.slice(12).split(' '); r.porSubir = Number(a.slice(1)) || 0; r.porBajar = Number(b.slice(1)) || 0; } else if (l && !l.startsWith('#')) pendientes++;
        }
        r.sinGuardar = pendientes;
        if (st.codigo) r.error = st.error.trim();
        r.url = limpio(await ejecutar(en(nombre), ['remote', 'get-url', 'origin'], env));
        r.ultimo = Number(limpio(await ejecutar(en(nombre), ['log', '-1', '--format=%ct'], env))) || 0;
      }
      repos.push(r);
    }
    return { ok: true, repos, usuario: limpio(await ejecutar(raiz, ['config', '--global', 'user.name'], env)) };
  }
  if (c.op === 'gitRemoto') {
    const repos = await Promise.all(REPOS.filter(esRepo).map(async (nombre) => {
      const d = en(nombre);
      const r = { nombre };
      const rama = limpio(await ejecutar(d, ['rev-parse', '--abbrev-ref', 'HEAD'], env));
      const lr = await ejecutar(d, ['ls-remote', 'origin', `refs/heads/${!rama || rama === 'HEAD' ? 'main' : rama}`], env);
      if (lr.codigo) return { ...r, conectado: false, error: lr.error.trim() };
      r.conectado = true;
      const sha = lr.salida.split('\t')[0].trim();
      const cabeza = limpio(await ejecutar(d, ['rev-parse', 'HEAD'], env));
      const contar = async (rango) => Number(limpio(await ejecutar(d, ['rev-list', '--count', rango], env))) || 0;
      r.remoto = sha;
      if (!sha) { r.porBajar = false; r.porSubir = await contar('HEAD'); } else if (sha === cabeza) { r.porBajar = false; r.porSubir = 0; } else if (!(await ejecutar(d, ['merge-base', '--is-ancestor', sha, 'HEAD'], env)).codigo) {
        r.porBajar = false;
        r.porSubir = await contar(`${sha}..HEAD`);
      } else {
        r.porBajar = true;
        r.porSubir = (await ejecutar(d, ['cat-file', '-e', `${sha}^{commit}`], env)).codigo ? -1 : await contar(`${sha}..HEAD`);
      }
      return r;
    }));
    return { ok: true, repos };
  }
  if (c.op === 'gitHistorial') {
    if (!CARPETA_TEMA.test(c.carpeta || '')) return { ok: false, codigo: 'ruta', error: 'Carpeta de tema no válida.' };
    const tope = Math.max(1, Math.min(5000, Number(c.max) || 2000));
    const r = await ejecutar(en('temario'), ['-c', 'core.quotepath=false', 'log', '-n', String(tope), '--format=%x1e%H%x1f%an%x1f%ct%x1f%s', '--numstat', '--', c.carpeta], env);
    return r.codigo ? { ok: false, codigo: 'git', error: r.error.trim() } : { ok: true, texto: r.salida };
  }
  if (c.op === 'gitVersion') {
    if (!MAIN_TEX.test(c.ruta || '')) return { ok: false, codigo: 'ruta', error: 'Ruta de tema no válida.' };
    if (!HUELLA.test(c.sha || '')) return { ok: false, codigo: 'sha', error: 'Guardado no válido.' };
    const r = await ejecutar(en('temario'), ['show', `${c.sha}${c.padre ? '^' : ''}:${c.ruta}`], env);
    return r.codigo ? { ok: true, texto: '', existe: false } : { ok: true, texto: r.salida, existe: true };
  }
  if (c.op === 'gitAutoria') {
    if (!MAIN_TEX.test(c.ruta || '')) return { ok: false, codigo: 'ruta', error: 'Ruta de tema no válida.' };
    if (!HUELLA.test(c.primero || '') || !HUELLA.test(c.ultimo || '')) return { ok: false, codigo: 'sha', error: 'Guardado no válido.' };
    let r = await ejecutar(en('temario'), ['blame', '--incremental', `${c.primero}^..${c.ultimo}`, '--', c.ruta], env);
    if (r.codigo) r = await ejecutar(en('temario'), ['blame', '--incremental', c.ultimo, '--', c.ruta], env);
    return r.codigo ? { ok: false, codigo: 'git', error: r.error.trim() } : { ok: true, texto: r.salida };
  }
  if (c.op === 'gitSincronizar') {
    // imitación de main/scripts/sincronizar_todo.sh, con el mismo informe
    const fecha = new Date().toISOString().slice(0, 16).replace('T', ' ');
    const subidos = [];
    const actualizados = [];
    for (const nombre of ['main', 'temario', 'progreso', 'test']) {
      if (!esRepo(nombre)) continue;
      const d = en(nombre);
      if (limpio(await ejecutar(d, ['status', '--porcelain'], env))) {
        await ejecutar(d, ['add', '-A'], env);
        await ejecutar(d, ['commit', '-q', '-m', `Cambios del ${fecha}`], env);
      }
      const antes = limpio(await ejecutar(d, ['rev-parse', 'HEAD'], env));
      await ejecutar(d, ['pull', '-q', '--rebase', 'origin', 'main'], env);
      if (antes !== limpio(await ejecutar(d, ['rev-parse', 'HEAD'], env))) actualizados.push(nombre);
      if (limpio(await ejecutar(d, ['log', '--oneline', '@{u}..HEAD'], env)) && !(await ejecutar(d, ['push', '-q'], env)).codigo) subidos.push(nombre);
    }
    if (esRepo('idiomas')) {
      const antes = limpio(await ejecutar(en('idiomas'), ['rev-parse', 'HEAD'], env));
      await ejecutar(en('idiomas'), ['pull', '-q', '--ff-only', 'origin', 'main'], env);
      if (antes !== limpio(await ejecutar(en('idiomas'), ['rev-parse', 'HEAD'], env))) actualizados.push('idiomas');
    }
    const salida = `\nSincronización terminada (${fecha})\n  Subidos a GitHub:          ${subidos.join(' ') || 'nada'}\n  Actualizados desde GitHub: ${actualizados.join(' ') || 'nada'}\n`;
    return { ok: true, codigo: 0, salida, error: '' };
  }
  return { ok: false, codigo: 'op', error: `La app no sabe hacer «${c.op}».` };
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
      if (tipo === 'git' && req.method === 'POST') {
        let cuerpo = '';
        req.on('data', (x) => { cuerpo += x; });
        req.on('end', () => {
          let c = {};
          try { c = JSON.parse(cuerpo || '{}'); } catch { /* vacío */ }
          opGit(raiz, c).then((r) => enviar(200, JSON.stringify(r), 'application/json; charset=utf-8'))
            .catch((e) => enviar(200, JSON.stringify({ ok: false, codigo: 'error', error: String(e) }), 'application/json; charset=utf-8'));
        });
        return undefined;
      }
      if (tipo === 'onda' && req.method === 'POST') {
        let cuerpo = '';
        req.on('data', (x) => { cuerpo += x; });
        req.on('end', () => {
          let c = {};
          try { c = JSON.parse(cuerpo || '{}'); } catch { /* vacío */ }
          opOnda(raiz, c).then((r) => enviar(200, JSON.stringify(r), 'application/json; charset=utf-8'));
        });
        return undefined;
      }
      if (tipo === 'audio') {
        const carpeta = carpetaAudio(raiz);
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
