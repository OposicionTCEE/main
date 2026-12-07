// Prepara git en la carpeta TCEE de prueba para ver GitHub y el historial en la app (ver_github.js), sin tocar GitHub:
//   · los cinco repositorios (main, temario, progreso, test, idiomas), con su «GitHub» en una carpeta local (origenes/<nombre>.git)
//   · el temario con un historial del tema 3.A.25 en varias sesiones, de Claude y del usuario, que acaba en el main.tex de ahora
//     (así las demás pruebas ven los mismos ficheros): uno antiguo (antes del 14/10/2026), otro de hace tres días (Claude: un párrafo
//     nuevo y palabras cambiadas), otro de ayer (el usuario: palabras y un párrafo quitado) y dos de hoy (los dos a la vez, y solo una figura)
//   · lo de hoy sin subir (ámbar: cambios por subir) y un cambio en el «GitHub» de progreso que aquí no está (por bajar)
// Uso: node main/app/pruebas/preparar_git.js <carpeta TCEE> [--rehacer]
// La configuración de git de las pruebas va aparte (gitconfig junto a la carpeta TCEE): usuario «marceloortegar», sin firmas.
'use strict';
const fs = require('fs');
const path = require('path');
const { execFileSync } = require('child_process');

const REPOS = ['main', 'temario', 'progreso', 'test', 'idiomas'];
const TEMA = 'temario/Ejercicio-3/Parte-A/3.A.25';
const TEMA_GIT = 'Ejercicio-3/Parte-A/3.A.25';

function entorno(raiz) {
  const conf = path.join(path.dirname(path.resolve(raiz)), 'gitconfig');
  if (!fs.existsSync(conf)) {
    fs.writeFileSync(conf, '[user]\n\tname = marceloortegar\n\temail = marcelo@example.com\n[safe]\n\tdirectory = *\n[init]\n\tdefaultBranch = main\n[commit]\n\tgpgsign = false\n');
  }
  return { ...process.env, GIT_CONFIG_GLOBAL: conf, GIT_CONFIG_NOSYSTEM: '1', GIT_TERMINAL_PROMPT: '0' };
}

function git(cwd, env, args, extra = {}) {
  return execFileSync('git', args, { cwd, env: { ...env, ...extra }, encoding: 'utf8', stdio: ['ignore', 'pipe', 'pipe'] });
}

/** Un guardado con autor y fecha */
function guardar(cwd, env, autor, fecha, mensaje, rutas = ['-A']) {
  const quien = autor === 'Claude' ? { n: 'Claude', e: 'noreply@anthropic.com' } : { n: 'marceloortegar', e: 'marcelo@example.com' };
  const iso = fecha.toISOString();
  git(cwd, env, ['add', ...rutas]);
  git(cwd, env, ['commit', '-q', '-m', mensaje], {
    GIT_AUTHOR_NAME: quien.n, GIT_AUTHOR_EMAIL: quien.e, GIT_COMMITTER_NAME: quien.n, GIT_COMMITTER_EMAIL: quien.e,
    GIT_AUTHOR_DATE: iso, GIT_COMMITTER_DATE: iso,
  });
}

const hace = (dias, horas, minutos) => {
  const d = new Date();
  d.setDate(d.getDate() - dias);
  d.setHours(horas, minutos, 0, 0);
  return d;
};

function main() {
  const [raiz, opcion] = process.argv.slice(2);
  if (!raiz) { console.error('Uso: node preparar_git.js <carpeta TCEE> [--rehacer]'); process.exit(1); }
  const R = path.resolve(raiz);
  const env = entorno(R);
  const origenes = path.join(path.dirname(R), 'origenes');
  if (opcion === '--rehacer') {
    for (const r of REPOS) fs.rmSync(path.join(R, r, '.git'), { recursive: true, force: true });
    fs.rmSync(origenes, { recursive: true, force: true });
    fs.rmSync(path.join(R, TEMA, 'Img', 'b9_prueba.tikz'), { force: true });
    fs.rmSync(path.join(R, 'progreso', 'desde-otro-mac.txt'), { force: true });   // lo bajó «Sincronizar» en ver_github.js
  }
  if (fs.existsSync(path.join(R, 'temario', '.git'))) { console.log('Ya preparado (usa --rehacer para empezar de cero).'); return; }
  fs.mkdirSync(origenes, { recursive: true });

  // el main.tex de ahora y versiones anteriores que acaban en él
  const ruta = path.join(R, TEMA, 'main.tex');
  const final = fs.readFileSync(ruta, 'utf8');
  const ini = final.indexOf('\\begin{document}');
  const parrafos = [];   // [inicio, fin] de párrafos de texto corrido del cuerpo (sin órdenes al principio)
  const re = /\n\n([A-ZÁÉÍÓÚÑa-záéíóúñ][^\n]{120,}(?:\n[^\n]+)*)\n\n/g;
  re.lastIndex = ini;
  let m;
  while ((m = re.exec(final))) { parrafos.push([m.index + 2, m.index + 2 + m[1].length]); re.lastIndex = m.index + m[0].length - 2; }
  if (parrafos.length < 8) throw new Error(`Pocos párrafos en ${TEMA_GIT}: ${parrafos.length}`);
  const P = (k) => final.slice(parrafos[k][0], parrafos[k][1]);
  /** Cambia unas palabras de un párrafo (las que estaban antes) */
  const antesDe = (t) => {
    const x = t.replace(/\b(los|las)\b/, (y) => (y === 'los' ? 'aquellos' : 'aquellas')).replace(/\.\s+([A-ZÁÉÍÓÚ])/, '. Además, $1');
    return x === t ? `En concreto, ${t}` : x;
  };
  const viejo = 'Este párrafo de prueba estaba en una versión anterior del tema y se quitó ayer: hablaba de algo que ya se explica en otro apartado, con un ejemplo que sobraba.';
  const tituloViejo = (t) => t.replace(/\\title\{/, '\\title{(borrador) ');
  /** Una versión: el final con algunos cambios deshechos */
  function version({ sinNuevo, p2, p4, p6, p7, conViejo, titulo }) {
    let t = final;
    const cambios = [];
    if (sinNuevo) cambios.push([parrafos[1], '']);
    if (p2) cambios.push([parrafos[2], antesDe(P(2))]);
    if (p4) cambios.push([parrafos[4], antesDe(P(4))]);
    if (p6) cambios.push([parrafos[6], antesDe(P(6))]);
    if (p7) cambios.push([parrafos[7], antesDe(P(7))]);
    cambios.sort((a, b) => b[0][0] - a[0][0]);
    for (const [[a, b], x] of cambios) t = t.slice(0, a) + x + t.slice(b === a ? b : (x ? b : b + 2));
    if (conViejo) { const k = t.indexOf(P(5)); t = `${t.slice(0, k)}${viejo}\n\n${t.slice(k)}`; }
    if (titulo) t = tituloViejo(t);
    return t;
  }
  const escribir = (t) => fs.writeFileSync(ruta, t);

  for (const r of REPOS) {
    const d = path.join(R, r);
    fs.mkdirSync(d, { recursive: true });
    git(d, env, ['init', '-q', '-b', 'main']);
    git(origenes, env, ['init', '-q', '--bare', '-b', 'main', `${r}.git`]);
    git(d, env, ['remote', 'add', 'origin', path.join(origenes, `${r}.git`)]);
  }
  // los repositorios que no son el temario: un guardado y subido
  for (const r of REPOS.filter((x) => x !== 'temario')) {
    const d = path.join(R, r);
    if (!fs.readdirSync(d).filter((x) => x !== '.git').length) fs.writeFileSync(path.join(d, 'LEEME.txt'), `${r}\n`);
    guardar(d, env, 'marceloortegar', hace(40, 10, 0), `Cambios del ${hace(40, 10, 0).toISOString().slice(0, 10)}`);
    git(d, env, ['push', '-q', '-u', 'origin', 'main']);
  }

  // el temario: todo, con el 3.A.25 de antes (1/10/2026, antes de que la autoría fuera fiable)
  const T = path.join(R, 'temario');
  escribir(version({ sinNuevo: true, p2: true, p4: true, p6: true, p7: true, conViejo: true, titulo: true }));
  guardar(T, env, 'marceloortegar', new Date(2026, 9, 1, 18, 40), 'Cambios del 2026-10-01 18:40 (3.A.25 3.B.19)');
  // hace tres días, Claude: un párrafo nuevo y palabras cambiadas, en tres guardados seguidos
  escribir(version({ p2: true, p4: true, p6: true, p7: true, conViejo: true, titulo: true }));
  guardar(T, env, 'Claude', hace(3, 10, 5), 'Claude: edición de main.tex (3.A.25)');
  escribir(version({ p4: true, p6: true, p7: true, conViejo: true, titulo: true }));
  guardar(T, env, 'Claude', hace(3, 10, 12), 'Claude: 3.A.25, la introducción se ordena por bloques');
  escribir(version({ p6: true, p7: true, conViejo: true, titulo: true }));
  guardar(T, env, 'Claude', hace(3, 10, 31), 'Claude: edición de main.tex (3.A.25)');
  // ayer, el usuario: quita el párrafo que sobraba y cambia palabras
  escribir(version({ p6: true, p7: true, titulo: true }));
  guardar(T, env, 'marceloortegar', hace(1, 17, 2), 'Marcelo: cambios propios (3.A.25)');
  git(T, env, ['push', '-q', '-u', 'origin', 'main']);   // hasta aquí, en «GitHub»
  // hoy, los dos a la vez: el usuario y Claude, guardados mezclados (sin subir)
  escribir(version({ p7: true, titulo: true }));
  guardar(T, env, 'marceloortegar', hace(0, 9, 10), 'Marcelo: cambios propios (3.A.25)');
  escribir(version({ titulo: true }));
  guardar(T, env, 'Claude', hace(0, 9, 14), 'Claude: edición de main.tex (3.A.25)');
  escribir(final);
  guardar(T, env, 'Claude', hace(0, 9, 22), 'Claude: edición de main.tex (3.A.25)');
  // hoy, más tarde: solo una figura
  const img = path.join(R, TEMA, 'Img');
  fs.mkdirSync(img, { recursive: true });
  fs.writeFileSync(path.join(img, 'b9_prueba.tikz'), '\\begin{tikzpicture}\\draw (0,0) -- (1,1);\\end{tikzpicture}\n');
  guardar(T, env, 'Claude', hace(0, 11, 40), 'Claude: figuras y código de figuras (3.A.25)');

  // progreso: un cambio en «GitHub» que aquí aún no está
  const tmp = fs.mkdtempSync(path.join(path.dirname(R), 'clon-'));
  git(path.dirname(R), env, ['clone', '-q', path.join(origenes, 'progreso.git'), tmp]);
  fs.writeFileSync(path.join(tmp, 'desde-otro-mac.txt'), 'hecho en otro Mac\n');
  guardar(tmp, env, 'marceloortegar', hace(0, 8, 0), 'Cambios del día (otro Mac)');
  git(tmp, env, ['push', '-q', 'origin', 'main']);
  fs.rmSync(tmp, { recursive: true, force: true });
  git(path.join(R, 'progreso'), env, ['fetch', '-q', 'origin']);   // como si VS Code lo hubiera mirado: 1 por bajar

  if (fs.readFileSync(ruta, 'utf8') !== final) throw new Error('El main.tex no ha quedado como estaba');
  console.log(`Listo: ${REPOS.join(', ')} con su «GitHub» en ${origenes}`);
  console.log(git(T, env, ['log', '--format=%h %an %ad %s', '--date=format:%d/%m %H:%M', '--', TEMA_GIT]));
}

main();
