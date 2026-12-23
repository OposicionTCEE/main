// Pruebas de las notas para el agente, \agente{…} (extension/notasClaude.js; reglas en main/ESCRITURA.md, «Notas para el agente»).
//   node extension/pruebas/notas_claude.js
// 1) Qué es nota y qué no, con sus avisos (párrafos dentro de una orden corta, sin cerrar). 2) ⌃C (envolver), la lista de colores
// (deTextcolor), el % dentro de una nota (escaparPorcentajes), el preámbulo y el paso de las antiguas en magenta (deAntiguas), con
// el texto exacto. 3) Con TeX de verdad, si lo hay (latex de TeX Live): para cada caso, el documento con \agente{…} (definida como
// en los temas, \newcommand{\agente}[1]{}) y el mismo con cada nota, tal como la ve notasClaude.js, cambiada por {} dan el mismo
// DVI, página a página: lo que notasClaude.js cree que es una nota es lo que LaTeX tira. Y los avisos: lo que marca como error,
// LaTeX no lo compila.
'use strict';
const fs = require('fs');
const os = require('os');
const path = require('path');
const { execFileSync } = require('child_process');
const N = require('../notasClaude');

let total = 0, fallos = 0;
const J = (x) => JSON.stringify(x);
function comprobar(nombre, ok, detalle) {
  total++;
  if (!ok) { fallos++; console.log(`✗ ${nombre}${detalle ? ` — ${detalle}` : ''}`); }
}
const igual = (nombre, a, b) => comprobar(nombre, J(a) === J(b), `sale ${J(a)}, se esperaba ${J(b)}`);
const trozos = (t) => N.buscar(t).map((x) => t.slice(x.desde, x.hasta));

// [nombre, texto con notas, lo que debe ser nota (trozos), en TeX: sí/no]
const casosTeX = [];   // [nombre, texto «sin» (cada nota → {}), texto «con»]
function nota(nombre, t, esperado, opciones = {}) {
  igual(`nota: ${nombre}`, trozos(t), esperado);
  if (opciones.tex !== false) {
    // «sin»: las notas de primer nivel, por {}
    let sin = t;
    for (const x of N.buscar(t).filter((y) => y.nivel === 0).sort((a, b) => b.desde - a.desde)) sin = sin.slice(0, x.desde) + '{}' + sin.slice(x.hasta);
    casosTeX.push([nombre, sin, t]);
  }
}

// ---- 1) qué es nota
nota('corta', 'A \\agente{nota} B.\n', ['\\agente{nota}']);
nota('con párrafos', 'A \\agente{p1\n\np2\n\n} B.\n', ['\\agente{p1\n\np2\n\n}']);
nota('con párrafos en una nota al pie', 'A\\footnote{x \\agente{q1\n\nq2} y.} B.\n', ['\\agente{q1\n\nq2}']);
nota('dentro de \\textbf', '\\textbf{a \\agente{n} b} c.\n', ['\\agente{n}']);
nota('una dentro de otra', 'A \\agente{a \\agente{b} c} d.\n', ['\\agente{a \\agente{b} c}', '\\agente{b}']);
nota('con \\%', 'A \\agente{50\\% más} fin.\n', ['\\agente{50\\% más}']);
nota('un % suelto se come su }', 'A \\agente{50% más} fin\nsigue} y.\n', ['\\agente{50% más} fin\nsigue}']);
nota('llaves escapadas', 'A \\agente{a \\{ b \\} c} d.\n', ['\\agente{a \\{ b \\} c}']);
nota('\\\\ delante no es orden', 'A\\\\agente{x} y.\n', []);
nota('en un comentario, no', '% \\agente{x}\nA.\n', []);
nota('\\verb fuera de nota: literal', 'A \\verb|\\agente{| y \\agente{n} z.\n', ['\\agente{n}']);
nota('dirección con % fuera de nota', 'A \\href{http://a.b/%7Bx}{t} \\agente{n} z.\n', ['\\agente{n}']);
nota('espacio y salto antes de la llave', 'A \\agente \n   {n} z.\n', ['\\agente \n   {n}']);
nota('en una fórmula', 'A $x \\agente{m} = 1$ z.\n', ['\\agente{m}']);
nota('en un título', '\\section{T \\agente{r}}\nA.\n', ['\\agente{r}']);
nota('en una tabla, con &', '\\begin{tabular}{ll} a \\agente{x & y} & b \\\\ c & d \\end{tabular}\n', ['\\agente{x & y}']);
nota('con nota al pie dentro', 'A \\agente{x\\footnote{pie} y} z.\n', ['\\agente{x\\footnote{pie} y}']);
nota('dentro de una antigua', 'A \\textcolor{magenta}{v \\agente{n} w} z.\n', ['\\agente{n}']);
nota('otra orden (\\agentex), no', 'A \\agentex{x} z.\n', [], { tex: false });
nota('línea en blanco entre orden y llave, no', 'A \\agente\n\n{x} z.\n', [], { tex: false });

// avisos
{
  const t = '\\textbf{a \\agente{p1\n\np2} b} y \\footnote{\\agente{q1\n\nq2}} y \\agente{sin cerrar\n';
  const ns = N.buscar(t);
  igual('párrafo dentro de \\textbf: corta', ns.map((x) => [x.parrafo, x.corta, x.cerrada]), [[true, 'textbf', true], [true, null, true], [false, null, false]]);
  igual('avisos', N.avisos(t).map((a) => [a.tipo, a.orden || null, t.slice(a.desde, a.hasta)]),
    [['parrafo', 'textbf', '\\agente{'], ['sin-cerrar', null, '\\agente{']]);
  // la antigua de detrás queda dentro de la nota sin cerrar (LaTeX también la leería dentro)
  igual('contar', N.contar('\\begin{document}\n' + t + ' \\textcolor{magenta}{v}'), { notas: 3, sinCerrar: 1, conParrafoEnCorta: 1, antiguas: 1 });
  igual('contar: antiguas', N.contar('\\begin{document}\nA \\textcolor{magenta}{v} y {\\color{magenta} w}.\n'), { notas: 0, sinCerrar: 0, conParrafoEnCorta: 0, antiguas: 2 });
  igual('contar: desde \\begin{document}', N.contar('\\newcommand{\\agente}[1]{}\n% \\agente{…}\n\\begin{document}\n\\agente{x}\n').notas, 1);
  igual('párrafo dentro de \\emph y de \\section', N.buscar('\\emph{\\agente{a\n\nb}} \\section{\\agente{c\n\nd}}').map((x) => x.corta), ['emph', 'section']);
  igual('párrafo en \\modificaciones: no avisa', N.avisos('\\modificaciones{\n\\agente{a\n\nb}\n}'), []);
  igual('grupo suelto tras \\noindent: no es argumento', N.buscar('\\noindent{\\agente{a\n\nb}}').map((x) => x.corta), [null]);
  igual('orden propia con \\newcommand: larga', N.buscar('\\newcommand{\\puntos}[1]{#1}\n\\puntos{\\agente{a\n\nb}}').map((x) => x.corta), [null]);
  igual('orden propia con \\newcommand*: corta', N.buscar('\\newcommand*{\\puntos}[1]{#1}\n\\puntos{\\agente{a\n\nb}}').map((x) => x.corta), ['puntos']);
  igual('\\renewcommand de un título: sigue corto', N.buscar('\\renewcommand{\\section}[1]{#1}\n\\section{\\agente{a\n\nb}}').map((x) => x.corta), ['section']);
}

// antiguas
{
  const t = 'A \\textcolor{magenta}{v} \\textcolor{ magenta }{w} \\textcolor{red}{r} {\\color{magenta}x} { \\color{magenta} y} '
    + '\\noindent{\\color{magenta}z} \\textbf{\\color{magenta}no} % \\textcolor{magenta}{com}\n\\textcolor{magenta}{a \\textcolor{magenta}{b}}';
  igual('antiguas', N.antiguas(t).map((x) => [x.tipo, t.slice(x.desde, x.hasta), x.nivel]), [
    ['textcolor', '\\textcolor{magenta}{v}', 0], ['textcolor', '\\textcolor{ magenta }{w}', 0], ['color', '{\\color{magenta}x}', 0],
    ['color', '{ \\color{magenta} y}', 0], ['color', '{\\color{magenta}z}', 0],
    ['textcolor', '\\textcolor{magenta}{a \\textcolor{magenta}{b}}', 0], ['textcolor', '\\textcolor{magenta}{b}', 1]]);
}

// ---- 2) ⌃C, lista de colores, %, preámbulo y paso de las antiguas
const casosEnvolver = [];
function envolver(nombre, t, a, b, esperado, cursorTras) {
  const e = N.envolver(t, a, b);
  const r = N.aplicar(t, e);
  igual(`⌃C: ${nombre}`, r, esperado);
  if (cursorTras !== undefined) igual(`⌃C: ${nombre} (cursor)`, r.slice(0, e.cursor).slice(-cursorTras.length), cursorTras);
  const cola = e.texto.endsWith('\r\n}') ? 3 : e.texto.endsWith('\n}') ? 2 : 1;
  igual(`⌃C: ${nombre} (lo de dentro)`, r.slice(e.contenido[0], e.contenido[1]), r.slice(e.desde + N.ORDEN.length + 1, e.desde + e.texto.length - cola));
  // con TeX: lo envuelto, tirado, es lo que había entre desde y hasta (cambiado por {})
  casosTeX.push([`⌃C: ${nombre}`, t.slice(0, e.desde) + '{}' + t.slice(e.hasta), r]);
}
{
  const t = 'Texto \\textbf{negrita} y más % comentario\nsigue.\n';
  const p = (s) => t.indexOf(s);
  envolver('palabras', t, p('Texto'), p('Texto') + 5, '\\agente{Texto} \\textbf{negrita} y más % comentario\nsigue.\n', '}');
  envolver('corta el nombre de la orden', t, p('xtbf'), p('negrita') + 3, 'Texto \\agente{\\textbf{negrita}} y más % comentario\nsigue.\n');
  envolver('acaba dentro de un grupo', t, p('Texto'), p('negrita') + 3, '\\agente{Texto \\textbf{negrita}} y más % comentario\nsigue.\n');
  envolver('empieza dentro de un grupo', t, p('grita'), p('más') + 3, 'Texto \\agente{\\textbf{negrita} y más} % comentario\nsigue.\n');
  envolver('acaba en un comentario', t, p('y más'), p('comentario') + 4, 'Texto \\textbf{negrita} \\agente{y más % comentario\n}\nsigue.\n');
  envolver('blancos de los bordes fuera', t, p('Texto') + 5, p('negrita') + 9, 'Texto \\agente{\\textbf{negrita}} y más % comentario\nsigue.\n');
  envolver('sin nada: \\agente{} y el cursor dentro', t, p('sigue'), p('sigue'), 'Texto \\textbf{negrita} y más % comentario\n\\agente{}sigue.\n', '\\agente{');
  envolver('sin nada, en un comentario: delante del %', t, p('comentario') + 3, p('comentario') + 3, 'Texto \\textbf{negrita} y más \\agente{}% comentario\nsigue.\n', '\\agente{');
  const u = 'Ver \\href{http://a.com/x%20y}{aquí} y fin.\n';
  envolver('dirección con %: pasa a \\%', u, 0, u.indexOf(' y fin'), '\\agente{Ver \\href{http://a.com/x\\%20y}{aquí}} y fin.\n');
  const v = 'Uno dos.\n\nTres cuatro\\footnote{Pie con \\textit{algo}.} cinco.\n';
  envolver('varios párrafos', v, 0, v.indexOf(' cinco'), '\\agente{Uno dos.\n\nTres cuatro\\footnote{Pie con \\textit{algo}.}} cinco.\n');
  envolver('dentro de una nota al pie', v, v.indexOf('con'), v.indexOf('algo') + 2, 'Uno dos.\n\nTres cuatro\\footnote{Pie \\agente{con \\textit{algo}}.} cinco.\n');
  const w = 'A \\textcolor{red}{rojo} b.\n';
  envolver('entre los argumentos de \\textcolor', w, w.indexOf('{red}') + 2, w.indexOf('rojo') + 2, 'A \\agente{\\textcolor{red}{rojo}} b.\n');
  const x = 'Línea uno\r\ny dos % com\r\nfin.\r\n';
  envolver('con CRLF, acaba en comentario', x, 0, x.indexOf('com') + 2, '\\agente{Línea uno\r\ny dos % com\r\n}\r\nfin.\r\n');
}
{
  const t = 'Antes \\textcolor{magenta}{X y \\textbf{Z}} después.\n';
  const e = N.deTextcolor(t, t.indexOf('\\textcolor'));
  igual('lista de colores → \\agente{…}', N.aplicar(t, e), 'Antes \\agente{X y \\textbf{Z}} después.\n');
  const u = 'Antes \\textcolor{magenta}{}después.\n';
  const e2 = N.deTextcolor(u, u.indexOf('\\textcolor'));
  const r2 = N.aplicar(u, e2);
  igual('lista de colores → \\agente{}, con el cursor dentro', [r2, r2.slice(0, e2.cursor).slice(-8)], ['Antes \\agente{}después.\n', '\\agente{']);
  igual('lista de colores: otro color, nada', N.deTextcolor('\\textcolor{red}{x}', 0), null);
}
{
  const t = '\\agente{hola 50% más} y 20% fuera.\n';
  const a = t.indexOf('50%'), e = N.escaparPorcentajes(t, a, a + 3);
  igual('% escrito dentro de una nota → \\%', [N.aplicar(t, e), e.cursor], ['\\agente{hola 50\\% más} y 20% fuera.\n', a + 4]);
  const t1 = N.aplicar(t, e), b = t1.indexOf('20%');
  igual('% escrito fuera de una nota: nada', N.escaparPorcentajes(t1, b, b + 3), null);
  const u = '\\agente{ya 50\\% sí}';
  igual('\\% ya escapado: nada', N.escaparPorcentajes(u, u.indexOf('\\%'), u.indexOf('\\%') + 2), null);
  const v = '\\agente{pego 1% y 2% aquí}';
  igual('dos % pegados dentro', N.aplicar(v, N.escaparPorcentajes(v, 8, v.length - 1)), '\\agente{pego 1\\% y 2\\% aquí}');
}
{
  const t = '\\documentclass{article}\n\\usepackage{xcolor}\n\n% --- Datos del tema ---\n\\title{X}\n';
  const e = N.conPreambulo(t);
  igual('preámbulo: encima de «Datos del tema»', N.aplicar(t, e),
    '\\documentclass{article}\n\\usepackage{xcolor}\n\n' + N.PREAMBULO.join('\n') + '\n\n% --- Datos del tema ---\n\\title{X}\n');
  igual('preámbulo: ya está', N.conPreambulo(N.aplicar(t, e)), null);
  igual('preámbulo: sin marcador, nada', N.conPreambulo('\\documentclass{article}\n'), null);
  const im = '\\documentclass{article}\n    \\makeatletter\n    \\newcommand{\\imagenfithorizontal}[3]{%\n      \\begin{x}#1\\end{x}}\n    \\makeatother\n\n'
    + '%------------ Bloque de RECUADRO ESPECIAL -------------%\n\\newcommand{\\r}{}\n\n% --- Datos del tema ---\n';
  igual('preámbulo: tras las órdenes de las imágenes', N.aplicar(im, N.conPreambulo(im)), im.replace('%------------ Bloque de RECUADRO',
    N.PREAMBULO.join('\n') + '\n\n%------------ Bloque de RECUADRO'));
  igual('tieneDefinicion no confunde \\agentex', N.tieneDefinicion('\\newcommand{\\agentex}[1]{}'), false);
}
{
  const t = 'A \\textcolor{magenta}{v} y {\\color{magenta} w \\href{a%20b}{c}} y {\\color{magenta}x} y \\textcolor{magenta}{p1\n\np2}'
    + ' y \\textbf{\\textcolor{magenta}{q1\n\nq2}} y \\textcolor{magenta}{sin cerrar';
  const r = N.deAntiguas(t);
  igual('antiguas → \\agente: texto', r.texto, 'A \\agente{v} y {\\color{magenta} w \\href{a%20b}{c}} y \\agente{x} y \\agente{p1\n\np2}'
    + ' y \\textbf{\\agente{q1\n\nq2}} y \\textcolor{magenta}{sin cerrar');
  igual('antiguas → \\agente: dudas', r.cambios.map((c) => [c.tipo, c.hecho, c.dudas]), [
    ['textcolor', true, []], ['color', false, ['cambia']], ['color', true, []], ['textcolor', true, ['antes-no-compilaba']],
    ['textcolor', true, ['parrafo']], ['textcolor', false, ['sin-cerrar']]]);
  const u = 'A \\textcolor{magenta}{a \\textcolor{magenta}{b} c} y {\\color{magenta}d \\textcolor{magenta}{e}} f.\n';
  const r2 = N.deAntiguas(u);
  igual('antiguas anidadas', [r2.texto, r2.dudas], ['A \\agente{a \\agente{b} c} y \\agente{d \\agente{e}} f.\n', 0]);
  casosTeX.push(['antiguas anidadas, tiradas', 'A {} y {} f.\n', r2.texto]);
  const v = 'Uno \\textcolor{magenta}{dos \\footnote{tres}} cuatro {\\color{magenta}cinco\n\nseis} siete.\n';
  const r3 = N.deAntiguas(v);
  casosTeX.push(['antiguas, tiradas', 'Uno {} cuatro {} siete.\n', r3.texto]);
}

// ---- 3) con TeX: el mismo DVI, página a página; y lo que se avisa como error, no compila
function conTeX() {
  try { execFileSync('latex', ['--version'], { stdio: 'ignore' }); } catch (e) { return null; }
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'notas-agente-'));
  const env = { ...process.env, SOURCE_DATE_EPOCH: '0', FORCE_SOURCE_DATE: '1' };
  const cabeza = '\\documentclass{article}\n\\usepackage[T1]{fontenc}\n\\usepackage[utf8]{inputenc}\n\\usepackage{xcolor}\n\\usepackage{hyperref}\n'
    + N.PREAMBULO.join('\n') + '\n\\begin{document}\n';
  const compilar = (nombre, texto) => {
    fs.writeFileSync(path.join(dir, `${nombre}.tex`), texto);
    for (let v = 0; v < 2; v++) {
      try { execFileSync('latex', ['-interaction=batchmode', '-halt-on-error', `${nombre}.tex`], { cwd: dir, env, stdio: 'ignore' }); } catch (e) {
        const log = path.join(dir, `${nombre}.log`);
        return { error: fs.existsSync(log) ? fs.readFileSync(log, 'utf8').split('\n').filter((l) => l.startsWith('!')).slice(0, 3).join(' | ') || 'error' : String(e) };
      }
    }
    const t = execFileSync('dvitype', [`${nombre}.dvi`], { cwd: dir, encoding: 'utf8', maxBuffer: 64 << 20 });
    return { paginas: t.split(/^\d+: beginning of page /m).slice(1).map((p) => p.replace(/^\d+: /gm, '').replace(/^.*\n/, '')) };
  };
  const doc = (k) => cabeza + casosTeX.map((c) => c[k]).join('\\clearpage\n') + '\\end{document}\n';
  const a = compilar('sin', doc(1)), b = compilar('con', doc(2));
  // lo que se avisa como error: con TeX, error
  const errores = [
    ['párrafo en \\textbf', '\\textbf{a \\agente{p1\n\np2} b}\n'],
    ['párrafo en \\emph', '\\emph{\\agente{p1\n\np2}}\n'],
    ['sin cerrar', 'A \\agente{sin cerrar\n\nB.\n'],
    ['un % suelto que deja la nota sin cerrar', 'A \\agente{50% más}\nB.\n'],
  ].map(([n, t], k) => [n, compilar(`error${k}`, cabeza + t + '\\end{document}\n'), N.avisos(t).length > 0]);
  return { a, b, dir, errores };
}
const tex = conTeX();
if (!tex) console.log('(sin TeX: no se compara el DVI)');
else if (tex.a.error || tex.b.error) comprobar('los dos documentos compilan', false, `${tex.a.error || ''} ${tex.b.error || ''} en ${tex.dir}`);
else {
  comprobar('los dos documentos tienen una página por caso', tex.a.paginas.length === casosTeX.length && tex.b.paginas.length === casosTeX.length,
    `${tex.a.paginas.length} y ${tex.b.paginas.length} de ${casosTeX.length}`);
  casosTeX.forEach(([n], k) => comprobar(`con TeX, igual: ${n}`, tex.a.paginas[k] === tex.b.paginas[k], J(casosTeX[k][2])));
  for (const [n, r, avisa] of tex.errores) comprobar(`con TeX, no compila y se avisa: ${n}`, !!r.error && avisa, `${r.error || 'compila'}; avisa: ${avisa}`);
  console.log(`(con TeX: ${casosTeX.length} casos con el mismo DVI y ${tex.errores.length} errores avisados)`);
}

console.log(fallos ? `\n${fallos} de ${total} comprobaciones fallan` : `\nNotas para el agente: ${total} de ${total}`);
process.exit(fallos ? 1 : 0);
