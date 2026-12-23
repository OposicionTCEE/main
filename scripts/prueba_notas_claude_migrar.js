// Prueba de scripts/notas_claude_migrar.js con temas inventados (nunca texto de un tema de verdad).
// 1) Lo que queda de cada clase de nota (corta, sola en su línea, varias en una línea, en un título, metida en otra, larga como zona
//    o como nota, con la instrucción delante, detrás, en medio o dentro). 2) Las comprobaciones: que no se pierde nada y que LaTeX lee
//    lo mismo (y que fallan si se estropea el resultado). 3) De principio a fin, en una carpeta temporal: previa (página y sumas) y
//    aplicar (se niega si el tema cambió o si quedan dudas). 4) Con TeX de verdad, si lo hay: el tema sin las notas y el convertido dan
//    el mismo DVI.
// Uso: node scripts/prueba_notas_claude_migrar.js   (sale con código 1 si alguna comprobación falla)
'use strict';
const fs = require('fs');
const os = require('os');
const path = require('path');
const { execFileSync, spawnSync } = require('child_process');
const M = require('./notas_claude_migrar');

let fallos = 0, total = 0;
const comprobar = (nombre, ok, detalle) => {
  total++;
  console.log(`${ok ? 'OK   ' : 'FALLO'} ${nombre}${!ok && detalle ? ` (${detalle})` : ''}`);
  if (!ok) fallos++;
};
const J = JSON.stringify;
const DOC = (cuerpo) => `\\documentclass{article}\n\\usepackage{xcolor}\n\\begin{document}\n${cuerpo}\\end{document}\n`;

// ---- 1) lo que queda
function convertir(cuerpo, largas) {
  const t = DOC(cuerpo), r = M.calcular({ codigo: 'prueba' }, t, largas || []);
  return { r, cuerpo: r.conv.texto.slice(DOC('').indexOf('\\end{document}'), r.conv.texto.lastIndexOf('\\end{document}')) };
}
function caso(nombre, cuerpo, esperado, largas) {
  const { r, cuerpo: c } = convertir(cuerpo, largas);
  comprobar(nombre, c === esperado, J(c));
  comprobar(`${nombre}: comprobaciones`, r.comprobaciones.ok && !r.comprobaciones.espacios.length, J(r.comprobaciones.errores.concat(r.plan.errores)));
  return r;
}
caso('corta en medio de la línea: la línea se parte por el espacio', 'Uno \\textcolor{magenta}{revisar esto} dos.\n', 'Uno\n%> revisar esto\ndos.\n');
caso('corta al final de la línea: debajo', 'Uno dos. \\textcolor{magenta}{¿por qué?}\nSigue.\n', 'Uno dos.\n%> ¿por qué?\nSigue.\n');
caso('corta sola en su línea: la línea pasa a ser la nota', 'Antes.\n  \\textcolor{magenta}{nota sola}\nDespués.\n', 'Antes.\n  %> nota sola\nDespués.\n');
caso('corta pegada a una palabra: con % al final del trozo', 'Pala\\textcolor{magenta}{x}bra.\n', 'Pala%\n%> x\nbra.\n');
caso('dos en una línea: de la última a la primera', 'A \\textcolor{magenta}{x} B \\textcolor{magenta}{y} C.\n', 'A\n%> x\nB\n%> y\nC.\n');
caso('en un título', '\\paragraph{Título: \\textcolor{magenta}{...}}\n', '\\paragraph{Título:\n%> ...\n}\n');
caso('con \\textbf y $…$ dentro: tal cual', 'Texto \\textcolor{magenta}{\\textbf{NOTA:} mirar $x_t$ y 50\\%} fin.\n', 'Texto\n%> \\textbf{NOTA:} mirar $x_t$ y 50\\%\nfin.\n');
caso('metida en otra que pasa a %>: se queda en ella sin su \\textcolor', 'Uno \\textcolor{magenta}{fuera \\textcolor{magenta}{dentro} fin} dos.\n', 'Uno\n%> fuera dentro fin\ndos.\n');
caso('corta en varias líneas, con sangría: una %> por línea, sin la sangría común', '  \\textcolor{magenta}{\n    una cosa\n      con sangría\n    otra\n  }\nTexto.\n',
  '  %> una cosa\n  %>   con sangría\n  %> otra\nTexto.\n');
caso('larga con figura: zona con la instrucción del final encima',
  'Texto. \\textcolor{magenta}{\\includegraphics{a.pdf} (OJO: la flecha va al revés)}\n',
  'Texto.\n%>> (OJO: la flecha va al revés)\n\\includegraphics{a.pdf}\n%<<\n',
  [{ linea: 4, empieza: '\\includegraphics', decision: 'zona', instruccion: ['(OJO: la flecha va al revés)'] }]);
caso('larga como zona: la instrucción del final va encima y el texto queda entre %>> y %<<',
  'Antes.\n\n\\textcolor{magenta}{Párrafo uno.\n\nPárrafo dos.\n\n(Pasar a anexos)}\n\nDespués.\n',
  'Antes.\n\n%>> (Pasar a anexos)\nPárrafo uno.\n\nPárrafo dos.\n%<<\n\nDespués.\n',
  [{ linea: 6, empieza: 'Párrafo uno', decision: 'zona', instruccion: ['(Pasar a anexos)'], texto_empieza: 'Párrafo uno', texto_acaba: 'Párrafo dos.' }]);
caso('larga como zona con la instrucción delante, pegada al texto',
  'Antes \\textcolor{magenta}{(Revisar.)Texto uno.\n\nTexto dos.} después.\n',
  'Antes\n%>> (Revisar.)\nTexto uno.\n\nTexto dos.\n%<<\ndespués.\n',
  [{ linea: 4, empieza: '(Revisar.)', decision: 'zona', instruccion: ['(Revisar.)'] }]);
caso('larga como zona con la instrucción en medio: pasa a la cabecera',
  '\\textcolor{magenta}{Uno. (desarrollar)\n\nDos.}\n',
  '%>> (desarrollar)\nUno.\n\nDos.\n%<<\n',
  [{ linea: 4, empieza: 'Uno.', decision: 'zona', instruccion: ['(desarrollar)'] }]);
caso('larga como zona con una pieza dentro y una nota metida: notas en su sitio, dentro de la zona',
  '\\textcolor{magenta}{(Nuevo:) Uno.\n\n\\textcolor{magenta}{¿esquema?}\n\nDos... (continuar aquí)}\n',
  '%>> (Nuevo:)\nUno.\n\n%> ¿esquema?\n\nDos...\n%> (continuar aquí)\n%<<\n',
  [{ linea: 4, empieza: '(Nuevo:)', decision: 'zona', instruccion: ['(Nuevo:)'], dentro: ['(continuar aquí)'] }]);
caso('larga como zona con nota al pie y fórmula',
  'Sigue \\textcolor{magenta}{la idea.\\footnote{%\n    Detalle.\n}\n$$a=b$$\n(Anexo)}\n',
  'Sigue\n%>> (Anexo)\nla idea.\\footnote{%\n    Detalle.\n}\n$$a=b$$\n%<<\n',
  [{ linea: 4, empieza: 'la idea', decision: 'zona', instruccion: ['(Anexo)'] }]);
caso('larga como nota: todo a %>, los párrafos con %> vacías',
  '\\modificaciones{\n    \\textcolor{magenta}{Instrucción uno.\n\n    Instrucción dos.\n    }\n}\n',
  '\\modificaciones{\n    %> Instrucción uno.\n    %>\n    %> Instrucción dos.\n}\n',
  [{ linea: 5, empieza: 'Instrucción uno', decision: 'nota' }]);
{
  const { r } = convertir('Texto.\\footnote{%\n    \\textcolor{magenta}{solo la nota}\n}\n');
  comprobar('nota sola en una nota al pie: solo cambia un espacio (\\footnote{ } frente a \\footnote{}), que se apunta aparte',
    r.comprobaciones.ok && r.comprobaciones.espacios.length === 1, J(r.comprobaciones));
  const { r: s } = convertir('\\textcolor{magenta}{Uno.\n\nDos.}\n');
  comprobar('larga sin decisión: error, no se convierte a ciegas', s.plan.errores.length === 1 && /sin decisión/.test(s.plan.errores[0]), J(s.plan.errores));
  const { r: u } = convertir('\\textcolor{magenta}{Uno.\n\nDos.}\n', [{ linea: 4, empieza: 'Uno', decision: 'zona', instruccion: ['no está'] }]);
  comprobar('una pieza que no está en la nota: error', u.plan.errores.some((e) => /no encuentro/.test(e)), J(u.plan.errores));
}

// ---- 2) las comprobaciones no son de adorno: fallan si el resultado se estropea
{
  const t = DOC('Uno \\textcolor{magenta}{revisar} dos tres.\n');
  const r = M.calcular({ codigo: 'prueba' }, t, []);
  const mal = r.conv.texto.replace('dos tres', 'dostres');
  comprobar('LaTeX lee lo esperado: detecta dos palabras pegadas', M.comprobarTeX(t, mal, r.plan).reales.length === 1);
  comprobar('nada se pierde: detecta una letra de menos', !!M.comprobarCaracteres(t, r.conv.texto.replace('revisar', 'revisa'), r.plan));
  const { r: q } = convertir('El \\LaTeX \\textcolor{magenta}{nota}\nmás.\n');
  comprobar('una nota tras una orden, al final de la línea: el espacio que se perdería se detecta y el tema no pasa',
    !q.comprobaciones.ok && q.comprobaciones.lineas.some((x) => !x.ok && /LaTeX lee/.test(x.nombre)), J(q.comprobaciones.lineas));
  const mal2 = r.conv.texto.replace('%> revisar', 'revisar');
  comprobar('LaTeX lee lo esperado: detecta una nota que sale en el PDF', M.comprobarTeX(t, mal2, r.plan).reales.length === 1);
}

// ---- 3) de principio a fin: previa y aplicar en una carpeta temporal
const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'notas-migrar-'));
const tema = (codigo, cuerpo) => {
  const d = path.join(dir, 'temario', 'Ejercicio-3', 'Parte-A', codigo);
  fs.mkdirSync(d, { recursive: true });
  fs.writeFileSync(path.join(d, 'main.tex'), DOC(cuerpo));
  return path.join(d, 'main.tex');
};
const fA = tema('3.A.98', 'Uno \\textcolor{magenta}{corta} dos.\n\n\\textcolor{magenta}{Texto del tema.\n\nMás texto. (Pasar a anexos)}\n');
const fB = tema('3.A.99', '\\textcolor{magenta}{Fuente pegada.\n\nOtra.}\n');
tema('3.A.97', 'Sin notas.\n');
const fDec = path.join(dir, 'decisiones.json'), fHtml = path.join(dir, 'previa.html');
fs.writeFileSync(fDec, J({ temas: {
  '3.A.98': { largas: [{ linea: 6, empieza: 'Texto del tema', decision: 'zona', instruccion: ['(Pasar a anexos)'], porque: 'texto del tema con la instrucción al final' }] },
  '3.A.99': { largas: [{ linea: 4, empieza: 'Fuente pegada', decision: 'duda', propuesta: 'nota', pregunta: '¿nota o zona?', porque: 'parece una fuente' }] },
} }));
const correr = (...a) => spawnSync(process.execPath, [path.join(__dirname, 'notas_claude_migrar.js'), ...a], { encoding: 'utf8' });
const antesA = fs.readFileSync(fA, 'utf8');
let p = correr('previa', path.join(dir, 'temario'), fDec, fHtml);
comprobar('previa: sale bien y cuenta 3 notas en 2 temas', p.status === 0 && /3 notas en 2 temas: 1 automática, 1 zona, 0 largas que pasan enteras a nota, 1 duda/.test(p.stdout), p.stdout + p.stderr);
const dec = JSON.parse(fs.readFileSync(fDec, 'utf8'));
comprobar('previa: guarda la suma de cada tema, la del resultado y lo que queda de cada nota',
  dec.temas['3.A.98'] && /^[0-9a-f]{64}$/.test(dec.temas['3.A.98'].suma) && /^[0-9a-f]{64}$/.test(dec.temas['3.A.98'].suma_resultado)
  && dec.temas['3.A.98'].notas.length === 2 && dec.temas['3.A.98'].notas[1].queda === '%>> (Pasar a anexos)' && !dec.temas['3.A.97'], J(dec.temas['3.A.98']));
const html = fs.readFileSync(fHtml, 'utf8');
comprobar('previa: una sola página, sin recursos de fuera, con la duda a la vista', /^<!DOCTYPE html>/.test(html) && !/\b(src|href)="(https?:)?\/\//.test(html) && /Duda para ti/.test(html) && /id="t-3\.A\.98"/.test(html));
comprobar('previa: no toca los temas', fs.readFileSync(fA, 'utf8') === antesA);
p = correr('aplicar', path.join(dir, 'temario'), fDec, '3.A.99');
comprobar('aplicar: se niega con una duda sin resolver', p.status === 1 && /duda/.test(p.stdout) && /Fuente pegada/.test(fs.readFileSync(fB, 'utf8')), p.stdout);
fs.appendFileSync(fA, '% cambio\n');
p = correr('aplicar', path.join(dir, 'temario'), fDec, '3.A.98');
comprobar('aplicar: se niega si el tema cambió desde la previa', p.status === 1 && /ha cambiado/.test(p.stdout) && /textcolor\{magenta\}/.test(fs.readFileSync(fA, 'utf8')), p.stdout);
fs.writeFileSync(fA, antesA);
p = correr('aplicar', path.join(dir, 'temario'), fDec, '3.A.98');
const despuesA = fs.readFileSync(fA, 'utf8');
comprobar('aplicar: reescribe el tema y dice qué ha hecho', p.status === 0 && /3\.A\.98: 2 notas pasadas \(1 a %>, 1 a zona\)/.test(p.stdout)
  && despuesA === DOC('Uno\n%> corta\ndos.\n\n%>> (Pasar a anexos)\nTexto del tema.\n\nMás texto.\n%<<\n'), p.stdout + J(despuesA));
p = correr('aplicar', path.join(dir, 'temario'), fDec, '3.A.98');
comprobar('aplicar dos veces: la segunda se niega (el tema ya cambió)', p.status === 1 && /ha cambiado/.test(p.stdout), p.stdout);

// ---- 4) con TeX de verdad: el tema sin notas (lo esperado) y el convertido, el mismo DVI
function dvi(nombre, texto) {
  fs.writeFileSync(path.join(dir, `${nombre}.tex`), texto);
  execFileSync('latex', ['-interaction=batchmode', '-halt-on-error', `${nombre}.tex`], { cwd: dir, stdio: 'ignore', env: { ...process.env, SOURCE_DATE_EPOCH: '0', FORCE_SOURCE_DATE: '1' } });
  return execFileSync('dvitype', [`${nombre}.dvi`], { cwd: dir, encoding: 'utf8' }).split('\n').filter((l) => !/^(Options selected|'|\s*Starting page|.*maxstackdepth|.*beginning of page|\d+: beginning)/.test(l)).join('\n')
    .replace(/^\d+: /gm, '').replace(/^.*TeX output.*$/m, '');
}
let hayTeX = true;
try { execFileSync('latex', ['--version'], { stdio: 'ignore' }); } catch (e) { hayTeX = false; }
if (!hayTeX) console.log('(sin TeX: no se compara el DVI)');
else {
  const cuerpo = 'Uno \\textcolor{magenta}{corta} dos.\n\nPala\\textcolor{magenta}{x}bra y \\textbf{negrita}\\textcolor{magenta}{y} sigue.\n\n'
    + '\\paragraph{Título: \\textcolor{magenta}{...}}\nTexto del apartado.\n\n'
    + 'Sigue \\textcolor{magenta}{la idea.\\footnote{Detalle.}\n$$a=b$$\nY más. (Anexo)}\n\nFin.\n';
  const t = DOC(cuerpo).replace('\\begin{document}', '\\setcounter{secnumdepth}{4}\n\\begin{document}');
  const r = M.calcular({ codigo: 'prueba' }, t, [{ linea: 11, empieza: 'la idea', decision: 'zona', instruccion: ['(Anexo)'] }]);
  comprobar('con TeX: las comprobaciones del tema de prueba', r.comprobaciones.ok, J(r.comprobaciones.errores.concat(r.plan.errores)));
  try {
    comprobar('con TeX: el mismo DVI sin las notas y convertido', dvi('esperado', r.conv.esperado) === dvi('convertido', r.conv.texto));
  } catch (e) { comprobar('con TeX: compilan los dos', false, String(e.message).slice(0, 200)); }
}

console.log(fallos ? `\n${fallos} de ${total} comprobaciones fallan (carpeta: ${dir})` : `\nPaso de las notas al formato nuevo: ${total} de ${total}`);
if (!fallos) fs.rmSync(dir, { recursive: true, force: true });
process.exit(fallos ? 1 : 0);
