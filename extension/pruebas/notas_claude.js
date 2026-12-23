// Prueba de las notas para Claude en comentarios (extension/notasClaude.js; main/ESCRITURA.md, «Notas para Claude»).
// 1) Lo que encuentra (notas, zonas, anidadas, sin cerrar) y cómo pinta cada línea. 2) Lo que escriben ⌃C (nota y zona), la lista
// de colores (\textcolor{magenta}) e Intro, con el texto exacto. 3) Con TeX de verdad, si lo hay (latex de TeX Live): para cada
// caso, el documento con la nota da el mismo DVI que sin ella, página a página (la promesa: «el PDF sale igual»).
// Uso: node pruebas/notas_claude.js   (sale con código 1 si alguna comprobación falla)
'use strict';
const fs = require('fs');
const os = require('os');
const path = require('path');
const { execFileSync } = require('child_process');
const N = require('../notasClaude');

let fallos = 0, total = 0;
const comprobar = (nombre, ok, detalle) => {
  total++;
  console.log(`${ok ? 'OK   ' : 'FALLO'} ${nombre}${!ok && detalle ? ` (${detalle})` : ''}`);
  if (!ok) fallos++;
};
const J = JSON.stringify;

// ---- 1) buscar y lineas
{
  const t = 'Texto\n%> una nota\n%> que sigue\nmás\n  %>> zona de fuera\n  %> con instrucción larga\ndentro\n%>> zona de dentro\nhondo\n%<<\n'
    + 'dentro otra vez\n%<<\n%<< de más\n%>> sin cerrar\nfin \\%> no es nota\n';
  const ns = N.buscar(t);
  comprobar('cuatro cosas: nota, dos zonas, el %<< de más y la zona sin cerrar', J(ns.map((n) => n.tipo)) === J(['nota', 'zona', 'zona', 'suelto', 'zona']), J(ns.map((n) => n.tipo)));
  comprobar('la nota junta sus dos líneas', ns[0].instruccion === 'una nota\nque sigue' && J(ns[0].lineas) === J([1, 2]), J(ns[0]));
  comprobar('la zona de fuera: su instrucción sigue en la %> de detrás, y cierra en el segundo %<<',
    ns[1].instruccion === 'zona de fuera\ncon instrucción larga' && ns[1].cerrada && J(ns[1].lineas) === J([4, 11]) && ns[1].nivel === 0, J(ns[1]));
  comprobar('la de dentro, anidada (nivel 1), cierra en el primer %<<', ns[2].cerrada && J(ns[2].lineas) === J([7, 9]) && ns[2].nivel === 1, J(ns[2]));
  comprobar('el contenido de la zona de dentro es justo su línea', t.slice(ns[2].contenido.desde, ns[2].contenido.hasta) === 'hondo\n', J(ns[2].contenido));
  comprobar('la sin cerrar, sin contenido', !ns[4].cerrada && ns[4].contenido === null, J(ns[4]));
  const L = N.lineas(t).map((x) => (x ? `${x.clase}${x.nivel}` : '-'));
  comprobar('las clases de cada línea', J(L) === J(['-', 'nota0', 'nota0', '-', 'abre0', 'instruccion0', 'zona1', 'abre1', 'zona2', 'cierra1', 'zona1', 'cierra0',
    'suelto0', 'sin-cerrar0', '-', '-']), J(L));
  comprobar('\\%> no es una nota (está escapado)', N.tipoLinea('fin \\%> no') === null && N.tipoLinea('\\%> no') === null);
  comprobar('con sangría y con \\r final, sí', N.tipoLinea('\t  %> sí\r') === 'nota' && N.tipoLinea('%>>') === 'abre' && N.tipoLinea('%<<\r') === 'cierra');
  const c = N.contar('\\documentclass{article}\n%> en el preámbulo no cuenta\n\\begin{document}\n%> una\n\\textcolor{magenta}{vieja}\n%>> zona\nx\n%<<\n%<<\n\\end{document}');
  comprobar('contar: desde \\begin{document}, nuevas y antiguas aparte, y las mal cerradas', c.nuevas === 2 && c.antiguas === 1 && c.malas === 1, J(c));
  const a = N.antiguas('A \\textcolor{magenta}{con {llaves} y \\href{http://x.com/a%20b}{enlace}} y % \\textcolor{magenta}{comentada}\nB');
  comprobar('antiguas: las llaves y el % de una URL no la cortan; la comentada no cuenta', a.length === 1 && a[0].hasta === 'A \\textcolor{magenta}{con {llaves} y \\href{http://x.com/a%20b}{enlace}}'.length, J(a));
}

// ---- 2) lo que se escribe
const casos = [];   // [nombre, original, con la nota] para la prueba con TeX
const deCursor = (s) => { const i = s.indexOf('|'); return [s.slice(0, i) + s.slice(i + 1), i]; };
const deSeleccion = (s) => { const i = s.indexOf('⟦'), j = s.indexOf('⟧'); return [s.slice(0, i) + s.slice(i + 1, j) + s.slice(j + 1), i, j - 1]; };
const INSTR = 'Revisa {esto} $x & # ^ _ ~ \\textbf{ % } y \\end{document}';
function esperar(nombre, r, esperado, cursorTras) {
  const ok = r && r.texto !== undefined && N.aplicar(r.original, r) === esperado;
  comprobar(nombre, ok, r ? J(N.aplicar(r.original, r)) : 'null');
  if (ok && cursorTras !== undefined) {
    const res = N.aplicar(r.original, r);
    comprobar(`${nombre}: el cursor, detrás de «${cursorTras}»`, res.slice(0, r.cursor).endsWith(cursorTras), J(res.slice(Math.max(0, r.cursor - 12), r.cursor)));
  }
}
const nota = (s, instr) => { const [t, i] = deCursor(s); const r = N.nota(t, i, instr); if (r) r.original = t; return r; };
const zona = (s, instr) => { const [t, i, j] = deSeleccion(s); const r = N.zona(t, i, j, instr); if (r) r.original = t; return r; };

esperar('nota tras una palabra: la línea se parte por el espacio', nota('Uno dos| tres.\n'), 'Uno dos\n%> \ntres.\n', '%> ');
esperar('nota tras el espacio: igual', nota('Uno dos |tres.\n'), 'Uno dos\n%> \ntres.\n', '%> ');
esperar('nota en medio de una palabra: con % al final del trozo', nota('Pala|bra.\n'), 'Pala%\n%> \nbra.\n', '%> ');
esperar('nota al final de la línea: debajo', nota('Uno dos.|\nSigue.\n'), 'Uno dos.\n%> \nSigue.\n', '%> ');
esperar('nota al principio: encima, con la sangría', nota('  |Uno dos.\n'), '  %> \n  Uno dos.\n', '  %> ');
esperar('nota dentro del nombre de una orden: delante de la barra', nota('El \\La|TeX es.\n'), 'El\n%> \n\\LaTeX es.\n');
esperar('nota en un comentario: debajo de la línea', nota('Texto % comen|tario\n'), 'Texto % comentario\n%> \n');
esperar('nota en la URL de \\href: detrás de la URL', nota('Ver \\href{https://a.es/x%20|y}{aquí} ya.\n'), 'Ver \\href{https://a.es/x%20y}%\n%> \n{aquí} ya.\n');
esperar('nota con su texto, en varias líneas', nota('A| B\n', 'una\n\ndos'), 'A\n%> una\n%>\n%> dos\nB\n', '%> dos');
esperar('nota tras \\ (espacio escapado): se queda', nota('Espacio\\ |escapado.\n'), 'Espacio\\ \n%> \nescapado.\n');
esperar('nota en CRLF: con CRLF', nota('Uno| dos\r\nTres\r\n'), 'Uno\r\n%> \r\ndos\r\nTres\r\n');
esperar('zona en medio de una línea', zona('Uno ⟦dos tres⟧ cuatro.\n'), 'Uno\n%>> \ndos tres\n%<<\ncuatro.\n', '%>> ');
esperar('zona de líneas enteras: encima y debajo', zona('Antes\n⟦Primera\nSegunda\n⟧Después\n'), 'Antes\n%>> \nPrimera\nSegunda\n%<<\nDespués\n', '%>> ');
esperar('zona dentro de una palabra', zona('Pal⟦abr⟧a.\n'), 'Pal%\n%>> \nabr%\n%<<\na.\n');
esperar('zona que acaba en medio de una orden: detrás de la orden', zona('Uno ⟦dos \\La⟧TeX y.\n'), 'Uno\n%>> \ndos \\LaTeX\n%<<\ny.\n');
esperar('zona con su instrucción', zona('⟦Uno.⟧\n', 'Pásalo a anexos'), '%>> Pásalo a anexos\nUno.\n%<<\n', 'anexos');
{
  const t = 'Antes \\textcolor{magenta}{} después.\n', r = N.deTextcolor(t, 6);
  comprobar('lista de colores: \\textcolor{magenta}{} vacío → nota en su sitio', r && N.aplicar(t, r) === 'Antes\n%> \ndespués.\n', r && J(N.aplicar(t, r)));
  comprobar('…y el cursor detrás de «%> »', r && N.aplicar(t, r).slice(0, r.cursor).endsWith('\n%> '));
  const u = 'Antes \\textcolor{magenta}{X y \\textbf{Z}} después.\n', s = N.deTextcolor(u, 6);
  comprobar('lista de colores: \\textcolor{magenta}{texto} → zona', s && N.aplicar(u, s) === 'Antes\n%>> \nX y \\textbf{Z}\n%<<\ndespués.\n', s && J(N.aplicar(u, s)));
  comprobar('con otro color, nada', N.deTextcolor('\\textcolor{red}{x}', 0) === null);
}
{
  const t = '%> una nota\nsigue\n', r = N.intro(t, 11);
  comprobar('Intro al final de una nota: otra línea %>', r && N.aplicar(t, r) === '%> una nota\n%> \nsigue\n' && r.cursor === 15, r && J([N.aplicar(t, r), r.cursor]));
  const u = '%> una nota\n%> \nsigue\n', s = N.intro(u, 15);
  comprobar('Intro en una %> vacía: se quita y el cursor va a la línea siguiente', s && N.aplicar(u, s) === '%> una nota\nsigue\n' && s.cursor === 12, s && J([N.aplicar(u, s), s.cursor]));
  const v = '  %>> zona\nx\n', w = N.intro(v, 10);
  comprobar('Intro tras %>>: la instrucción sigue en una %>', w && N.aplicar(v, w) === '  %>> zona\n  %> \nx\n', w && J(N.aplicar(v, w)));
  comprobar('Intro fuera de una nota, o delante de su marca: el de siempre', N.intro('texto\n', 3) === null && N.intro('%> x', 1) === null);
}

// casos para TeX: [nombre, texto original, texto con la nota]
const conNota = (nombre, s) => { const [t, i] = deCursor(s); const r = N.nota(t, i, INSTR); casos.push([nombre, t, N.aplicar(t, r)]); };
const conZona = (nombre, s) => { const [t, i, j] = deSeleccion(s); const r = N.zona(t, i, j, INSTR); casos.push([nombre, t, N.aplicar(t, r)]); };
const P = (s) => `${s}\n`;
[
  ['tras una palabra', 'Uno dos| tres cuatro cinco seis siete ocho.'],
  ['tras el espacio', 'Uno dos |tres cuatro.'],
  ['en medio de una palabra', 'Uno do|s tres.'],
  ['al final', 'Uno dos tres.|'],
  ['al principio', '|Uno dos tres.'],
  ['en un argumento', 'Texto \\textbf{negr|ita} y más.'],
  ['tras una orden', 'El \\LaTeX| es bueno.'],
  ['tras el espacio de una orden', 'El \\LaTeX |es bueno.'],
  ['en el nombre de una orden', 'El \\La|TeX es bueno.'],
  ['tras la barra', 'Un \\|LaTeX de más.'],
  ['en una fórmula', 'Fórmula $a+|b=c$ en línea.'],
  ['en una nota al pie', 'Nota\\footnote{Texto de la| nota al pie.} y sigue.'],
  ['en una nota al pie de varias líneas', 'Nota\\footnote{%\n    Texto de la| nota\n    al pie.\n} y sigue.'],
  ['en la URL de \\href', 'Enlace \\href{https://ejemplo.com/a%20b|c}{texto} fin.'],
  ['en el texto de \\href', 'Enlace \\href{https://ejemplo.com/}{tex|to} fin.'],
  ['tras \\\\', 'Salto\\\\| de línea.'],
  ['tras \\ ', 'Espacio\\ |escapado.'],
  ['tras \\%', 'Un 50\\%| de algo.'],
  ['en un comentario', 'Comentario % aquí| dentro\nsigue.'],
  ['tras una tilde', 'Señor~|Pérez y más.'],
  ['entre llave y llave', '\\textbf{a}|\\textit{b} c.'],
  ['tras un acento', 'Caf\\\'|e y \\\'|a.'],
  ['en una fórmula de bloque', '\\[\n  a = b +| c\n\\]\nY sigue.'],
  ['en un título', '\\section{Un tí|tulo}\nTexto.'],
  ['en una lista', '\\begin{itemize}\n  \\item Uno| dos\n  \\item Tres\n\\end{itemize}'],
  ['en una tabla', '\\begin{tabular}{ll}\n a & b|\\\\\n c & d\n\\end{tabular}'],
  ['entre párrafos', 'Párrafo uno.\n|\nPárrafo dos.'],
].forEach(([n, s]) => conNota(n, P(s.replace(/\|(?=.*\|)/s, ''))));
[
  ['zona en una línea', 'Uno ⟦dos tres⟧ cuatro.'],
  ['zona en una palabra', 'Pal⟦abr⟧a.'],
  ['zona de varios párrafos', 'Párrafo uno ⟦empieza aquí.\n\nPárrafo dos⟧ acaba aquí.'],
  ['zona con título, fórmula y nota al pie', '⟦\\subsection{Título}\nTexto con $x$\\footnote{Una nota.}.\n\\[ a=b \\]\nY más.⟧'],
  ['zona dentro de una nota al pie', 'Texto\\footnote{⟦Toda la nota.⟧} sigue.'],
  ['zona que acaba en una orden', 'Uno ⟦dos \\La⟧TeX y.'],
  ['zona que empieza en un comentario', 'Texto % coment⟦ario\nsigue⟧ aquí.'],
  ['zona en una lista', '\\begin{itemize}\n  \\item ⟦Uno\n  \\item Dos⟧\n\\end{itemize}'],
].forEach(([n, s]) => conZona(n, P(s)));
{
  // la lista de colores, con TeX: lo esperado es el texto sin el \textcolor (la zona deja el texto tal cual)
  const t = 'Antes \\textcolor{magenta}{X y \\textbf{Z}} después.\n';
  casos.push(['lista de colores → zona', 'Antes X y \\textbf{Z} después.\n', N.aplicar(t, N.deTextcolor(t, 6))]);
  const u = 'Antes \\textcolor{magenta}{}después.\n';
  casos.push(['lista de colores → nota, pegada', 'Antes después.\n', N.aplicar(u, N.deTextcolor(u, 6))]);
}

// ---- 3) con TeX: el mismo DVI, página a página
function conTeX() {
  try { execFileSync('latex', ['--version'], { stdio: 'ignore' }); } catch (e) { return null; }
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'notas-claude-'));
  const doc = (k) => '\\documentclass{article}\n\\usepackage[T1]{fontenc}\n\\usepackage[utf8]{inputenc}\n\\usepackage{hyperref}\n\\begin{document}\n'
    + casos.map((c) => c[k]).join('\\clearpage\n') + '\\end{document}\n';
  const paginas = (nombre, texto) => {
    fs.writeFileSync(path.join(dir, `${nombre}.tex`), texto);
    const env = { ...process.env, SOURCE_DATE_EPOCH: '0', FORCE_SOURCE_DATE: '1' };
    for (let v = 0; v < 2; v++) {
      try { execFileSync('latex', ['-interaction=batchmode', '-halt-on-error', `${nombre}.tex`], { cwd: dir, env, stdio: 'ignore' }); } catch (e) {
        return { error: fs.existsSync(path.join(dir, `${nombre}.log`)) ? fs.readFileSync(path.join(dir, `${nombre}.log`), 'utf8').split('\n').filter((l) => l.startsWith('!')).slice(0, 3).join(' | ') : String(e) };
      }
    }
    const t = execFileSync('dvitype', [`${nombre}.dvi`], { cwd: dir, encoding: 'utf8', maxBuffer: 64 << 20 });
    // por páginas, sin las posiciones en bytes (cambian si cambia una página anterior)
    return { paginas: t.split(/^\d+: beginning of page /m).slice(1).map((p) => p.replace(/^\d+: /gm, '').replace(/^.*\n/, '')) };
  };
  const a = paginas('sin', doc(1)), b = paginas('con', doc(2));
  return { a, b, dir };
}
const tex = conTeX();
if (!tex) console.log('(sin TeX: no se compara el DVI)');
else if (tex.a.error || tex.b.error) comprobar('los dos documentos compilan', false, `${tex.a.error || ''} ${tex.b.error || ''} en ${tex.dir}`);
else {
  comprobar('los dos documentos tienen una página por caso', tex.a.paginas.length === casos.length && tex.b.paginas.length === casos.length,
    `${tex.a.paginas.length} y ${tex.b.paginas.length} de ${casos.length}`);
  casos.forEach(([n], k) => comprobar(`con TeX, igual: ${n}`, tex.a.paginas[k] === tex.b.paginas[k], J(casos[k][2])));
}

console.log(fallos ? `\n${fallos} de ${total} comprobaciones fallan` : `\nNotas para Claude: ${total} de ${total}`);
process.exit(fallos ? 1 : 0);
