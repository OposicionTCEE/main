#!/usr/bin/env node
// Pasa las notas para el agente de los temas al formato de la 0.58.3, \agente{…} (reglas: main/ESCRITURA.md, «Notas para el
// agente», y main/GUIA_TEMAS.md §7): pone su definición en el preámbulo de cada tema (tras las órdenes de las imágenes), y
// cambia las antiguas, \textcolor{magenta}{ y {\color{magenta}, por \agente{ (lo de dentro no cambia). La lógica es la de
// extension/notasClaude.js (conPreambulo, deAntiguas), la misma del panel y de la app.
//
//   node main/scripts/notas_claude_migrar.js previa <carpeta temario> <estado.json> <salida.html>
//       calcula el cambio de cada tema y escribe la vista previa (una página HTML) y, en estado.json, la suma (sha256) de cada
//       main.tex y la del resultado.
//   node main/scripts/notas_claude_migrar.js aplicar <carpeta temario> <estado.json> [códigos de tema…]
//       reescribe esos main.tex (todos los de la previa si no se indica ninguno) y escribe en la salida sus rutas, una por línea
//       (para autoria.sh firmar). Se niega con un tema que ha cambiado desde la previa o que da otro resultado.
//
// Lo que no se cambia solo (dudas): una nota antigua sin cerrar, y un {\color{magenta}…} con una dirección con % o un \verb dentro
// (como argumento de \agente, LaTeX lo leería distinto). Se quedan como están y la previa las enseña con su línea, igual que un
// \color{magenta} o un \textcolor{magenta} que no abre una nota reconocida (por ejemplo, \textbf{\color{magenta}…}).
// estado.json y la previa llevan texto de los temas: nunca van al repositorio. Prueba con texto inventado:
// scripts/prueba_notas_claude_migrar.js
'use strict';
const fs = require('fs');
const path = require('path');
const os = require('os');
const crypto = require('crypto');
const N = require('../extension/notasClaude');

const suma = (t) => crypto.createHash('sha256').update(t, 'utf8').digest('hex');
const ls = (d) => { try { return fs.readdirSync(d); } catch (e) { return []; } };
const clave = (c) => c.split('.').map((x) => (/^\d+$/.test(x) ? x.padStart(3, '0') : x)).join('.');
const lineaDe = (t, i) => { let n = 1; for (let k = t.indexOf('\n'); k >= 0 && k < i; k = t.indexOf('\n', k + 1)) n++; return n; };
const esc = (s) => String(s).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;');

/** Los temas de la carpeta: [{codigo, ruta (relativa a la carpeta), abs}] */
function temas(carpeta) {
  const v = [];
  for (const e of ls(carpeta).filter((x) => /^Ejercicio-/.test(x)))
    for (const p of ls(path.join(carpeta, e)).filter((x) => /^Parte-/.test(x)))
      for (const t of ls(path.join(carpeta, e, p))) {
        const abs = path.join(carpeta, e, p, t, 'main.tex');
        if (fs.existsSync(abs)) v.push({ codigo: t, ruta: path.join(e, p, t, 'main.tex'), abs });
      }
  return v.sort((a, b) => (clave(a.codigo) < clave(b.codigo) ? -1 : 1));
}

/** Las órdenes de magenta (fuera de comentarios) que no abren una nota antigua reconocida: [posición] */
function noReconocidas(texto, antiguas) {
  const abren = new Set(antiguas.map((a) => (a.tipo === 'textcolor' ? a.abre[0] : texto.indexOf('\\color', a.abre[0]))));
  const out = [], rx = /\\(?:textcolor|color)\s*\{\s*magenta\s*\}/g;
  let m;
  while ((m = rx.exec(texto))) {
    const ini = texto.lastIndexOf('\n', m.index - 1) + 1, c = N.comentario(texto.slice(ini, m.index + 1));
    if (c >= 0 && ini + c < m.index) continue;   // en un comentario
    if (!abren.has(m.index)) out.push(m.index);
  }
  return out;
}

/** El cambio de un tema: {resultado, preambulo, notas: [...], dudas: [...], otras: [...]} (notas y dudas con su línea) */
function cambio(texto) {
  const pre = N.conPreambulo(texto);
  const t1 = pre ? N.aplicar(texto, pre) : texto;
  const corrido = pre ? pre.texto.length : 0;   // lo que se mueve todo lo de detrás del preámbulo
  const r = N.deAntiguas(t1);
  const antiguas = N.antiguas(t1);
  const notas = r.cambios.map((c, k) => {
    const a = antiguas[k];
    const dentro = t1.slice(a.contenido.desde, a.contenido.hasta);
    return { linea: lineaDe(t1, c.desde) - (pre ? lineaDe(pre.texto, pre.texto.length) - 1 : 0), tipo: c.tipo, hecho: c.hecho,
      dudas: c.dudas, nivel: a.nivel, caracteres: dentro.length, lineas: dentro.split('\n').length,
      apartados: (dentro.match(/\\(?:sub)*section\*?\{|\\paragraph\*?\{/g) || []).length, empieza: dentro.slice(0, 160) };
  });
  const otras = noReconocidas(t1, antiguas).map((p) => ({ linea: lineaDe(texto, p - corrido), texto: t1.slice(p, p + 120) }));
  return { resultado: r.texto, preambulo: !!pre, notas, otras };
}

const CSS = `
body { font: 15px/1.5 -apple-system, "Helvetica Neue", sans-serif; color: #222; margin: 2em auto; max-width: 60em; padding: 0 1em; }
h1 { font-size: 1.6em; } h2 { font-size: 1.2em; margin-top: 2em; border-bottom: 1px solid #ddd; }
pre, code { font: 13px/1.45 Menlo, monospace; } pre { background: #f6f6f6; padding: .7em 1em; border-radius: 6px; white-space: pre-wrap; }
table { border-collapse: collapse; width: 100%; } td, th { text-align: left; vertical-align: top; padding: .3em .5em; border-bottom: 1px solid #eee; }
th { font-weight: 600; } .num { text-align: right; white-space: nowrap; } .nota { color: #c2255c; }
.duda { background: #fff4e6; } .info { color: #666; font-size: .92em; }
`;

function html(resultados) {
  const conCambio = resultados.filter((r) => r.preambulo || r.notas.length || r.otras.length);
  const notas = resultados.reduce((s, r) => s + r.notas.filter((n) => n.hecho).length, 0);
  const temasConNotas = resultados.filter((r) => r.notas.some((n) => n.hecho)).length;
  const dudas = resultados.reduce((s, r) => s + r.notas.filter((n) => !n.hecho).length + r.otras.length, 0);
  const largas = [];
  for (const r of resultados) for (const n of r.notas) if (n.hecho && n.nivel === 0 && (n.apartados || n.caracteres > 600)) largas.push({ r, n });
  const motivo = { 'sin-cerrar': 'no se cierra: se queda como está', cambia: 'lleva una dirección con % o un \\verb: se queda como está',
    parrafo: 'tiene párrafos dentro de una orden corta (no compilaba antes y sigue sin compilar)', 'antes-no-compilaba': 'tiene párrafos: antes no compilaba y ahora sí' };
  let h = `<!doctype html><html lang="es"><meta charset="utf-8"><title>Notas para el agente: vista previa</title><style>${CSS}</style><body>`;
  h += `<h1>Notas para el agente: lo que cambia en los temas</h1>`;
  h += `<p>${resultados.filter((r) => r.preambulo).length} temas reciben la definición en el preámbulo. ${notas} notas de ${temasConNotas} temas `
    + `pasan de <code>\\textcolor{magenta}{</code> o <code>{\\color{magenta}</code> a <code>\\agente{</code>: lo de dentro no cambia. `
    + `${dudas ? `${dudas} casos se quedan como están (abajo, «No se tocan»).` : 'No hay ningún caso que se quede sin cambiar.'}</p>`;
  h += `<h2>Lo que se añade a cada preámbulo, tras las órdenes de las imágenes (\\imagenfit…)</h2><pre>${esc(N.PREAMBULO.join('\n'))}\n</pre>`;
  if (largas.length) {
    h += `<h2>Notas largas: dejan de verse en el PDF</h2><p class="info">Lo de dentro de una nota no sale en el PDF. Estas son largas `
      + `o llevan apartados enteros; hasta que el agente las resuelva, no estarán en el PDF.</p><table><tr><th>Tema</th><th class="num">Línea</th>`
      + `<th class="num">Renglones</th><th class="num">Apartados</th><th>Empieza</th></tr>`;
    for (const { r, n } of largas) h += `<tr><td>${esc(r.codigo)}</td><td class="num">${n.linea}</td><td class="num">${n.lineas}</td>`
      + `<td class="num">${n.apartados || ''}</td><td class="nota">${esc(n.empieza.slice(0, 110))}…</td></tr>`;
    h += `</table>`;
  }
  const noTocan = [];
  for (const r of resultados) {
    for (const n of r.notas) if (!n.hecho) noTocan.push({ codigo: r.codigo, linea: n.linea, que: n.dudas.map((d) => motivo[d]).join('; '), texto: n.empieza });
    for (const o of r.otras) noTocan.push({ codigo: r.codigo, linea: o.linea, que: 'magenta que no abre una nota reconocida', texto: o.texto });
  }
  if (noTocan.length) {
    h += `<h2>No se tocan</h2><table><tr><th>Tema</th><th class="num">Línea</th><th>Por qué</th><th>Texto</th></tr>`;
    for (const x of noTocan) h += `<tr class="duda"><td>${esc(x.codigo)}</td><td class="num">${x.linea}</td><td>${esc(x.que)}</td><td class="nota">${esc(x.texto.slice(0, 110))}</td></tr>`;
    h += `</table>`;
  }
  h += `<h2>Tema a tema</h2>`;
  for (const r of conCambio) {
    const hechas = r.notas.filter((n) => n.hecho);
    if (!hechas.length) continue;
    h += `<h3>${esc(r.codigo)} · ${hechas.length} ${hechas.length === 1 ? 'nota' : 'notas'}</h3><table><tr><th class="num">Línea</th><th>Antes</th><th>Empieza</th><th>Aviso</th></tr>`;
    for (const n of hechas) h += `<tr${n.dudas.length ? ' class="duda"' : ''}><td class="num">${n.linea}</td><td><code>${n.tipo === 'textcolor' ? '\\textcolor{magenta}{' : '{\\color{magenta}'}</code></td>`
      + `<td class="nota">${esc(n.empieza.slice(0, 110))}${n.caracteres > 110 ? '…' : ''}</td><td class="info">${esc(n.dudas.map((d) => motivo[d]).join('; '))}</td></tr>`;
    h += `</table>`;
  }
  return h + `</body></html>\n`;
}

function previa(carpeta, estado, salida) {
  const resultados = [];
  for (const t of temas(carpeta)) {
    const texto = fs.readFileSync(t.abs, 'utf8');
    const c = cambio(texto);
    resultados.push({ codigo: t.codigo, ruta: t.ruta, suma: suma(texto), suma_resultado: suma(c.resultado), preambulo: c.preambulo,
      notas: c.notas, otras: c.otras, cambia: c.resultado !== texto });
  }
  fs.writeFileSync(estado, JSON.stringify({ fecha: new Date().toISOString(), temas: resultados }, null, 1));
  fs.writeFileSync(salida, html(resultados));
  const notas = resultados.reduce((s, r) => s + r.notas.filter((n) => n.hecho).length, 0);
  const dudas = resultados.reduce((s, r) => s + r.notas.filter((n) => !n.hecho).length + r.otras.length, 0);
  console.log(`temas: ${resultados.length}; cambian: ${resultados.filter((r) => r.cambia).length}; preámbulo: ${resultados.filter((r) => r.preambulo).length}; `
    + `notas: ${notas} en ${resultados.filter((r) => r.notas.some((n) => n.hecho)).length} temas; no se tocan: ${dudas}`);
}

function aplicar(carpeta, estado, codigos) {
  const e = JSON.parse(fs.readFileSync(estado, 'utf8'));
  const elegidos = e.temas.filter((r) => r.cambia && (!codigos.length || codigos.includes(r.codigo)));
  const faltan = codigos.filter((c) => !e.temas.some((r) => r.codigo === c));
  if (faltan.length) { console.error(`no están en la previa: ${faltan.join(', ')}`); process.exit(2); }
  const hechos = [], negados = [];
  for (const r of elegidos) {
    const abs = path.join(carpeta, r.ruta);
    const texto = fs.readFileSync(abs, 'utf8');
    if (suma(texto) !== r.suma) { negados.push(`${r.codigo}: ha cambiado desde la previa`); continue; }
    const c = cambio(texto);
    if (suma(c.resultado) !== r.suma_resultado) { negados.push(`${r.codigo}: da otro resultado que en la previa`); continue; }
    // por un fichero aparte y copiándolo encima (sin renombrar: por el puente no se puede borrar en el Mac)
    const tmp = path.join(os.tmpdir(), `notas-agente-${process.pid}-${r.codigo}.tex`);
    fs.writeFileSync(tmp, c.resultado);
    fs.copyFileSync(tmp, abs);
    fs.unlinkSync(tmp);
    if (suma(fs.readFileSync(abs, 'utf8')) !== r.suma_resultado) { negados.push(`${r.codigo}: no quedó bien escrito`); continue; }
    hechos.push(abs);
  }
  for (const h of hechos) console.log(h);
  if (negados.length) { console.error(negados.join('\n')); process.exit(1); }
}

if (require.main === module) {
  const [orden, carpeta, estado, ...resto] = process.argv.slice(2);
  if (orden === 'previa' && carpeta && estado && resto[0]) previa(carpeta, estado, resto[0]);
  else if (orden === 'aplicar' && carpeta && estado) aplicar(carpeta, estado, resto);
  else {
    console.error('uso: notas_claude_migrar.js previa <temario> <estado.json> <salida.html>\n'
      + '     notas_claude_migrar.js aplicar <temario> <estado.json> [códigos…]');
    process.exit(2);
  }
}

module.exports = { temas, cambio, previa, aplicar };
