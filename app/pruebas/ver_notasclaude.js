// Prueba de la 0.58.2 en el Editor (main/APP.md §8; main/ESCRITURA.md, «Notas para Claude»), con la envoltura imitada y un tema
// inventado en una carpeta temporal (nunca el temario):
//  - una nota de color antigua larga (\textcolor{magenta}{…} de más de 6000 caracteres, con notas al pie, un título y una ecuación
//    dentro) se pinta entera en el modo LaTeX, también tras desplazarse: hasta la 0.58.1 se cortaba en la primera nota al pie;
//  - las notas nuevas (%> nota, %>> zona … %<<): sus líneas en magenta con la etiqueta «Para Claude», lo de dentro de una zona
//    con su raya, y una zona sin cerrar y un %<< de más, con aviso;
//  - ⌃C y magenta sin selección (una nota %>) y con ella (una zona), en LaTeX y en el LaTeX de un bloque de «Limpio»: el texto
//    exacto y el cursor; magenta escrito a mano en \textcolor{…}{, igual; los demás colores, como siempre;
//  - Intro en una nota: la sigue en otra línea %>; en una %> vacía, la acaba;
//  - la leyenda cuenta las nuevas con las magenta y su botón salta también a ellas;
//  - «Limpio»: los recuadros «Para Claude» y la raya de la zona;
//  - el margen de las notas al pie: ⌘→ y ⇧⌘→ (y ⌘←, ⇧⌘←) como en el editor (la primera vez, al renglón; la segunda, a la línea:
//    el párrafo entero), las líneas %> en magenta, y escribir un %> en una nota al pie de una línea no se come la } que la cierra;
//  - el agente del tema (de prueba) cuenta las notas de los dos tipos, y su aviso de que no se compila habla solo de las antiguas;
//  - escribir de corrido en un tema de 1,25 MB y 10.000 líneas con notas de los dos tipos no va a tirones (lo que tarda cada tecla).
// Uso: node main/app/pruebas/ver_notasclaude.js [carpeta de salida]   (Chromium si no hay WebKit)
'use strict';
const path = require('path');
const fs = require('fs');
const os = require('os');
const { crear } = require('./servidor');
const NC = require('../../extension/notasClaude.js');

const RELLENO = 'Texto de relleno inventado para la prueba, con palabras de sobra para que cada línea ocupe varios renglones en el editor.';
const LARGA = Array.from({ length: 26 }, (x, k) => `Línea ${k + 1} de la nota antigua. ${RELLENO}`).join('\n');
const TEMA = `\\documentclass{article}
\\title{Tema de prueba de las notas para Claude}
\\begin{document}
\\section{Desarrollo de la prueba}
Párrafo de entrada. INICIO-ANTIGUA \\textcolor{magenta}{Una nota antigua muy larga que empieza aquí
y sigue con una nota al pie.\\footnote{%
    Nota al pie DENTRO-UNO de la antigua.
}
TRAS-LA-PRIMERA-NOTA y más texto de la nota.

Un párrafo dentro de la nota, con su $x^2$ y otra nota al pie.\\footnote{%
    Nota al pie DENTRO-DOS.
}
\\subsubsection{Un título DENTRO de la nota}
\\eqblock{y = a + b}{Pie de la ecuación de dentro}
${LARGA}
FIN-DE-LA-ANTIGUA} y SIGUE-FUERA de la nota.

Párrafo NORMAL tras la antigua.

%> NOTA-NUEVA para Claude
%> con su segunda línea
Párrafo con una nota delante.

%>> ZONA-NUEVA: revisa esto
Dentro de la ZONA.
%<<

Párrafo FUERA de todo.
%<<

Párrafo para el MARGEN.\\footnote{%
    Una nota al pie con una línea muy larga, MARGEN-LARGA, que en el margen ocupa varios renglones porque el margen es estrecho y el texto no cabe en uno solo, ni en dos, FIN-LINEA-UNO.
    %> NOTA-EN-PIE para Claude
    Segunda línea de la nota al pie.
} y sigue.

Párrafo con nota CORTA.\\footnote{Corta.} DESPUES-DE-LA-CORTA.

Párrafo con nota CORTA-DOS.\\footnote{Otra corta.} DESPUES-DE-LA-OTRA.

Párrafo de LIMPIO para escribir.

\\subsection{Apar%
%> NOTA-EN-TITULO que parte una palabra
tado partido}
Párrafo ROJO para colorear.

%>> SIN-CERRAR
Último párrafo.

\\section{Conclusión}
FINAL.
\\end{document}
`;

/** Un tema grande (1,25 MB, unas 10.000 líneas) con fórmulas, notas al pie y notas de los dos tipos, para medir */
function temaGrande() {
  const trozo = (k) => `\\subsection{Apartado ${k}}
Párrafo ${k} con una fórmula $a_${k} = b^2$ y una nota al pie.\\footnote{%
    Nota al pie del párrafo ${k}. ${RELLENO}
}
${RELLENO} ${RELLENO} ${RELLENO}
${k % 7 === 0 ? `%> Nota para Claude número ${k}\n` : ''}${k % 11 === 0 ? `\\textcolor{red}{Nota roja ${k}. ${RELLENO}}\n` : ''}${k % 13 === 0 ? `%>> Zona ${k}\nDentro de la zona ${k}. ${RELLENO}\n%<<\n` : ''}
\\[ x_${k} = \\frac{1}{${k}} \\]
${RELLENO}
`;
  let t = '\\documentclass{article}\n\\title{Tema grande de prueba}\n\\begin{document}\n\\section{Introducción}\n';
  for (let k = 1; t.length < 1250000; k++) t += trozo(k);
  return `${t}\\section{Conclusión}\nFIN.\n\\end{document}\n`;
}

const imitarEnvoltura = () => {
  const D = { t: {}, h: 'h0', n: 0, log: [] };
  window.__disco = D;
  window.webkit = { messageHandlers: { tcee: { postMessage(m) {
    const contestar = (r) => setTimeout(() => window.Nativo.respuesta({ ...r, id: m.id }), 5);
    switch (m.op) {
      case 'temaAbrir':
        fetch(`/datos/${m.ruta}`, { cache: 'no-store' }).then((r) => r.text()).then((t) => {
          if (D.t[m.ruta] == null) D.t[m.ruta] = t;
          contestar({ ok: true, texto: D.t[m.ruta], huella: D.h, completo: true });
        });
        break;
      case 'temaGuardar': D.t[m.ruta] = m.texto; D.h = `h${++D.n}`; contestar({ ok: true, escrito: true, cambiado: false, huella: D.h, metodo: 'intercambio' }); break;
      case 'temaCerrar': contestar({ ok: true }); break;
      case 'editorAnotar': D.log.push(m.texto); contestar({ ok: true }); break;
      default: contestar({ ok: false, codigo: 'op', error: `La app no sabe hacer «${m.op}».` });
    }
  } } } };
};

(async () => {
  const salida = process.argv[2] || '/tmp/app-notasclaude';
  fs.mkdirSync(salida, { recursive: true });
  const raiz = fs.mkdtempSync(path.join(os.tmpdir(), 'tcee-notasclaude-'));
  fs.symlinkSync(path.resolve(__dirname, '..', '..'), path.join(raiz, 'main'));
  for (const [e, p] of [['3', 'A'], ['3', 'B'], ['4', 'A'], ['4', 'B']]) fs.mkdirSync(path.join(raiz, `temario/Ejercicio-${e}/Parte-${p}`), { recursive: true });
  fs.mkdirSync(path.join(raiz, 'temario/Ejercicio-3/Parte-A/3.A.98'));
  fs.writeFileSync(path.join(raiz, 'temario/Ejercicio-3/Parte-A/3.A.98/main.tex'), TEMA);
  fs.mkdirSync(path.join(raiz, 'temario/Ejercicio-3/Parte-A/3.A.97'));
  const GRANDE = temaGrande();
  fs.writeFileSync(path.join(raiz, 'temario/Ejercicio-3/Parte-A/3.A.97/main.tex'), GRANDE);

  const pw = require('playwright');
  let navegador;
  try { navegador = await pw.webkit.launch(); } catch { navegador = await pw.chromium.launch(); }
  const servidor = crear(raiz).listen(0);
  const base = `http://localhost:${servidor.address().port}/app/index.html`;
  const errores = [];
  const fallos = [];
  const bien = [];
  const comprobar = (cond, texto) => { if (!cond) fallos.push(texto); else bien.push(texto.split(':')[0]); };
  const A = '.ed.activa';

  const ctx = await navegador.newContext({ viewport: { width: 1400, height: 900 }, deviceScaleFactor: 1, reducedMotion: 'reduce' });
  await ctx.addInitScript(() => {
    try { localStorage.setItem('tcee.menuOculto', 'true'); } catch { /* sin almacenamiento */ }
    // como en el Mac: para CodeMirror, «Mod» es ⌘
    Object.defineProperty(Navigator.prototype, 'platform', { get: () => 'MacIntel' });
    window.TCEE_PRUEBA_RAPIDEZ = 25;   // el agente del tema, de prueba, más deprisa
  });
  await ctx.addInitScript(imitarEnvoltura);
  const p = await ctx.newPage();
  p.on('console', (m) => { if (m.type() === 'error' && !/404/.test(m.text())) errores.push(m.text()); });
  p.on('pageerror', (e) => errores.push(e.message));

  const vistaJS = (a) => window.CM.EditorView.findFromDOM(document.querySelector(`${a} .cm-editor`));
  const texto = () => p.evaluate((a) => window.CM.EditorView.findFromDOM(document.querySelector(`${a} .cm-editor`)).state.doc.toString(), A);
  const cursor = () => p.evaluate((a) => { const s = window.CM.EditorView.findFromDOM(document.querySelector(`${a} .cm-editor`)).state.selection.main; return [s.anchor, s.head]; }, A);
  /** Pone el cursor (o la selección) detrás de `trozo` (con `largo`, selecciona esos caracteres hacia delante) y lo deja a la vista */
  const ponerCursor = (trozo, largo = 0, delante = false) => p.evaluate(([a, trozo, largo, delante]) => {
    const v = window.CM.EditorView.findFromDOM(document.querySelector(`${a} .cm-editor`));
    const i = v.state.doc.toString().indexOf(trozo);
    const k = delante ? i : i + trozo.length;
    v.focus();
    v.dispatch({ selection: { anchor: k, head: k + largo }, effects: window.CM.EditorView.scrollIntoView(k, { y: 'center' }) });
    return i;
  }, [A, trozo, largo, delante]);
  /** Lleva la vista a `trozo`, sin mover el cursor */
  const verEn = (trozo, y = 'center') => p.evaluate(([a, trozo, y]) => {
    const v = window.CM.EditorView.findFromDOM(document.querySelector(`${a} .cm-editor`));
    v.dispatch({ effects: window.CM.EditorView.scrollIntoView(v.state.doc.toString().indexOf(trozo), { y }) });
  }, [A, trozo, y]);
  /** ¿El texto que lleva `trozo` (a la vista) va pintado como nota de color (dentro de un .cm-nc de ese color)? null si no se ve */
  const pintado = (trozo, color = 'magenta') => p.evaluate(([a, trozo, color]) => {
    const w = document.createTreeWalker(document.querySelector(`${a} .cm-content`), NodeFilter.SHOW_TEXT);
    for (let n = w.nextNode(); n; n = w.nextNode()) {
      if (!n.textContent.includes(trozo)) continue;
      const nc = n.parentElement.closest('.cm-nc');
      return !!nc && nc.dataset.nota === color;
    }
    return null;
  }, [A, trozo, color]);
  /** La línea de CodeMirror (a la vista) que lleva `trozo`: sus clases, su etiqueta y su título */
  const linea = (trozo) => p.evaluate(([a, trozo]) => {
    const l = [...document.querySelectorAll(`${a} .cm-content .cm-line`)].find((x) => x.textContent.includes(trozo));
    if (!l) return null;
    const e = l.querySelector('.cm-claude-etq');
    return { clases: l.className, etiqueta: e ? e.textContent : null, titulo: l.title || (e ? e.title : ''), color: getComputedStyle(l).color };
  }, [A, trozo]);
  const leyenda = () => p.evaluate((a) => Number(document.querySelector(`${a} .ed-ley[data-nota="magenta"] .ed-ley-n`).textContent), A);
  const lista = () => p.evaluate(() => { const l = document.querySelector('.esc-sug'); return l && !l.hidden ? [...l.querySelectorAll('.esc-sug-etiqueta')].map((x) => x.textContent) : null; });
  const pausa = (ms = 80) => p.waitForTimeout(ms);

  try {
    if (process.env.SOLO_MEDIR) throw new Error('SOLO_MEDIR');
    await p.goto(`${base}#editor?tema=3.A.98`);
    await p.waitForSelector(`${A} .ed-hoja .ed-bloque`, { timeout: 30000, state: 'attached' });
    await p.evaluate(() => window.Escritura.listo);
    const nuevas = NC.buscar(TEMA).filter((n) => n.tipo !== 'suelto').length;
    const antiguas = NC.antiguas(TEMA).length;
    comprobar(await leyenda() === nuevas + antiguas, `en Limpio, la leyenda cuenta las nuevas con las magenta: ${await leyenda()} (esperadas ${nuevas} + ${antiguas})`);

    // ------------------------------------------------ «Limpio»: los recuadros y la raya de la zona
    const limpio = await p.evaluate((a) => {
      const h = document.querySelector(`${a} .ed-hoja`);
      const caja = (t) => { const e = [...h.querySelectorAll('.ed-claude')].find((x) => x.textContent.includes(t)); return e ? { claude: e.dataset.claude, etiqueta: e.querySelector('.ed-claude-etq').textContent, nota: e.classList.contains('ed-nota') && e.dataset.nota } : null; };
      const bloque = (t) => { const b = [...h.querySelectorAll('.ed-bloque')].find((x) => x.textContent.includes(t)); return b ? { zona: b.dataset.zona || '', clases: b.className, raya: getComputedStyle(b, '::after').content !== 'none' } : null; };
      return {
        nota: caja('NOTA-NUEVA'), zona: caja('ZONA-NUEVA'), sinCerrar: caja('SIN-CERRAR'), enPie: caja('NOTA-EN-PIE'),
        dentro: bloque('Dentro de la ZONA'), fuera: bloque('Párrafo FUERA de todo'), normal: bloque('Párrafo NORMAL'),
        fin: [...h.querySelectorAll('.ed-claude-fin')].map((x) => [x.textContent, x.classList.contains('ed-claude-mal')]),
        sinComentario: !h.textContent.includes('%>'),
        indice: [...document.querySelectorAll(`${a} .ed-ir-texto`)].map((x) => x.textContent),
        titulo: (() => { const x = [...h.querySelectorAll('.ed-h-texto')].find((e) => e.textContent.includes('tado partido')); return x ? x.textContent : null; })(),
      };
    }, A);
    comprobar(limpio.nota && limpio.nota.claude === 'nota' && limpio.nota.etiqueta === 'Para Claude' && limpio.nota.nota === 'magenta', `Limpio: la nota, con «Para Claude»: ${JSON.stringify(limpio.nota)}`);
    comprobar(limpio.zona && limpio.zona.claude === 'abre' && /Para Claude/.test(limpio.zona.etiqueta), `Limpio: la zona, con su instrucción: ${JSON.stringify(limpio.zona)}`);
    comprobar(limpio.sinCerrar && limpio.sinCerrar.claude === 'sin-cerrar', `Limpio: la zona sin cerrar, con aviso: ${JSON.stringify(limpio.sinCerrar)}`);
    comprobar(limpio.enPie && limpio.enPie.claude === 'nota', `Limpio: la nota dentro de una nota al pie: ${JSON.stringify(limpio.enPie)}`);
    comprobar(limpio.dentro && limpio.dentro.zona === '1' && /ed-en-zona/.test(limpio.dentro.clases) && limpio.dentro.raya, `Limpio: lo de dentro de la zona lleva su raya: ${JSON.stringify(limpio.dentro)}`);
    comprobar(limpio.fuera && !limpio.fuera.zona && limpio.normal && !limpio.normal.zona, `Limpio: lo de fuera, sin raya: ${JSON.stringify([limpio.fuera, limpio.normal])}`);
    comprobar(JSON.stringify(limpio.fin) === JSON.stringify([['fin de la zona', false], ['%<< de más', true]]), `Limpio: el fin de la zona y el %<< de más: ${JSON.stringify(limpio.fin)}`);
    comprobar(limpio.sinComentario, 'Limpio: no se ve ningún %> en crudo');
    // como para TeX, la línea de la nota no deja nada: la palabra que parte sigue entera (en el índice, sin la nota)
    comprobar(limpio.indice.includes('Apartado partido') && /^AparPara Claude NOTA-EN-TITULO que parte una palabratado partido$/.test(limpio.titulo || ''),
      `Limpio: una nota que parte una palabra de un título: ${JSON.stringify([limpio.indice, limpio.titulo])}`);
    await p.locator(`${A} .ed-claude[data-claude="abre"]`).first().scrollIntoViewIfNeeded();
    await p.screenshot({ path: path.join(salida, 'limpio-notas-claude.png') });

    // ------------------------------------------------ LaTeX: la nota antigua larga, entera, también tras desplazarse
    await p.keyboard.press('Meta+2');
    await p.waitForSelector(`${A} .cm-editor .cm-line`, { timeout: 15000 });
    await pausa(400);
    comprobar((await p.$$(`${A} .cm-nota`)).length >= 1, 'en LaTeX, con el margen de las notas al pie');
    const marcas = ['INICIO-ANTIGUA', 'TRAS-LA-PRIMERA-NOTA', 'Un párrafo dentro de la nota', 'DENTRO de la nota', 'Línea 3 de', 'Línea 14 de', 'Línea 25 de', 'FIN-DE-LA-ANTIGUA'];
    for (const [donde, y] of [['INICIO-ANTIGUA', 'start'], ['Línea 12 de', 'center'], ['FIN-DE-LA-ANTIGUA', 'end'], ['Línea 20 de', 'start']]) {
      await verEn(donde, y);
      await pausa(150);
      const vistos = [];
      for (const m of marcas) { const r = await pintado(m === 'INICIO-ANTIGUA' ? 'Una nota antigua muy larga' : m); if (r !== null) vistos.push([m, r]); }
      comprobar(vistos.length > 0 && vistos.every(([, r]) => r), `la nota antigua larga se pinta entera (vista en ${donde}): ${JSON.stringify(vistos)}`);
    }
    await verEn('FIN-DE-LA-ANTIGUA', 'center');
    await pausa(150);
    comprobar(await pintado('SIGUE-FUERA') === false, 'lo de detrás de la nota antigua ya no va pintado');
    await p.screenshot({ path: path.join(salida, 'latex-antigua-larga.png') });

    // ------------------------------------------------ LaTeX: las nuevas
    await verEn('NOTA-NUEVA');
    await pausa(150);
    let l = await linea('NOTA-NUEVA');
    comprobar(l && /cm-claude-nota/.test(l.clases) && l.etiqueta === 'Para Claude', `LaTeX: la línea %>, magenta y con «Para Claude»: ${JSON.stringify(l)}`);
    l = await linea('con su segunda línea');
    comprobar(l && /cm-claude-nota/.test(l.clases) && l.etiqueta === null, `LaTeX: su segunda línea, magenta y sin otra etiqueta: ${JSON.stringify(l)}`);
    l = await linea('ZONA-NUEVA');
    comprobar(l && /cm-claude-abre/.test(l.clases) && /cm-claude-z1/.test(l.clases) && l.etiqueta === 'Para Claude · zona', `LaTeX: la línea %>>: ${JSON.stringify(l)}`);
    l = await linea('Dentro de la ZONA');
    comprobar(l && /cm-claude-dentro/.test(l.clases) && /cm-claude-z1/.test(l.clases) && !/cm-claude-nota/.test(l.clases), `LaTeX: lo de dentro de la zona, con su raya: ${JSON.stringify(l)}`);
    const cierres = await p.evaluate((a) => [...document.querySelectorAll(`${a} .cm-content .cm-line`)].filter((x) => {
      const e = x.querySelector('.cm-claude-etq');
      return x.textContent.replace(e ? e.textContent : '', '').trim() === '%<<';
    }).map((x) => [x.className, x.title]), A);
    comprobar(cierres.length === 2 && /cm-claude-cierra/.test(cierres[0][0]) && !/cm-claude-mal/.test(cierres[0][0]) && /cm-claude-mal/.test(cierres[1][0]) && /no cierra ninguna zona/.test(cierres[1][1]),
      `LaTeX: el %<< de la zona y el de más, con su aviso: ${JSON.stringify(cierres)}`);
    l = await linea('Párrafo FUERA de todo');
    comprobar(l && !/cm-claude/.test(l.clases), `LaTeX: lo de fuera, sin raya: ${JSON.stringify(l)}`);
    await p.screenshot({ path: path.join(salida, 'latex-notas-claude.png') });
    await verEn('SIN-CERRAR');
    await pausa(150);
    l = await linea('SIN-CERRAR');
    comprobar(l && /cm-claude-mal/.test(l.clases) && l.etiqueta === 'Para Claude · zona sin cerrar' && /falta su %<</.test(l.titulo), `LaTeX: la zona sin cerrar, con su aviso: ${JSON.stringify(l)}`);

    // ------------------------------------------------ ⌃C y magenta, sin selección: una nota %> en el sitio del cursor
    let t0 = await texto();
    await ponerCursor('Párrafo NORMAL');
    await p.keyboard.press('Control+c');
    await pausa();
    comprobar((await lista() || [])[0] === 'magenta', `⌃C abre la lista de colores: ${JSON.stringify(await lista())}`);
    await p.keyboard.press('Enter');
    await pausa();
    let t = await texto();
    let esperado = t0.replace('Párrafo NORMAL tras la antigua.', 'Párrafo NORMAL\n%> \ntras la antigua.');
    comprobar(t === esperado, `⌃C y magenta sin selección: una nota %> partiendo la línea por el espacio: ${JSON.stringify(t.slice(t.indexOf('Párrafo NORMAL'), t.indexOf('Párrafo NORMAL') + 45))}`);
    let c = await cursor();
    const trasMarca = esperado.indexOf('Párrafo NORMAL\n%> ') + 'Párrafo NORMAL\n%> '.length;
    comprobar(c[0] === trasMarca && c[1] === trasMarca, `y el cursor, detrás de «%> »: ${JSON.stringify(c)} (esperado ${trasMarca})`);
    comprobar(await lista() === null, 'la lista se cierra');
    await p.keyboard.type('ESCRITA');
    // Intro en la nota: la sigue en otra línea %>; en una %> vacía, la acaba (el cursor, a la línea siguiente)
    await p.keyboard.press('Enter');
    await p.keyboard.type('SEGUNDA');
    await p.keyboard.press('Enter');
    await pausa();
    t = await texto();
    comprobar(t.includes('Párrafo NORMAL\n%> ESCRITA\n%> SEGUNDA\n%> \ntras la antigua.'), `Intro en una nota la sigue en otra línea %>: ${JSON.stringify(t.slice(t.indexOf('Párrafo NORMAL'), t.indexOf('Párrafo NORMAL') + 60))}`);
    await p.keyboard.press('Enter');
    await pausa();
    t = await texto();
    c = await cursor();
    const siguiente = t.indexOf('tras la antigua.');
    comprobar(t.includes('Párrafo NORMAL\n%> ESCRITA\n%> SEGUNDA\ntras la antigua.') && c[1] === siguiente, `Intro en una %> vacía la quita y pasa a la línea siguiente: ${JSON.stringify([t.slice(t.indexOf('Párrafo NORMAL'), t.indexOf('Párrafo NORMAL') + 55), c, siguiente])}`);
    await p.keyboard.press('Meta+z');
    await pausa();
    await p.keyboard.press('Meta+Shift+z');
    await pausa();
    l = await linea('ESCRITA');
    comprobar(l && /cm-claude-nota/.test(l.clases) && l.etiqueta === 'Para Claude', `la nota escrita ya se pinta como nota: ${JSON.stringify(l)}`);

    // ------------------------------------------------ ⌃C y magenta, con selección: una zona alrededor
    t0 = await texto();
    await ponerCursor('Párrafo FUERA de todo.', 'Párrafo FUERA de todo.'.length, true);
    await p.keyboard.press('Control+c');
    await pausa();
    await p.keyboard.press('Enter');
    await pausa();
    t = await texto();
    esperado = t0.replace('\nPárrafo FUERA de todo.\n', '\n%>> \nPárrafo FUERA de todo.\n%<<\n');
    comprobar(t === esperado, `⌃C y magenta con selección: una zona %>> … %<<: ${JSON.stringify(t.slice(t.indexOf('Párrafo FUERA') - 8, t.indexOf('Párrafo FUERA') + 30))}`);
    c = await cursor();
    const trasZona = esperado.indexOf('%>> \nPárrafo FUERA') + 4;
    comprobar(c[0] === trasZona && c[1] === trasZona, `y el cursor, detrás de «%>> »: ${JSON.stringify(c)} (esperado ${trasZona})`);
    await p.keyboard.type('ZONA-ESCRITA');
    await pausa(150);
    l = await linea('ZONA-ESCRITA');
    comprobar(l && /cm-claude-abre/.test(l.clases), `la zona escrita ya se pinta: ${JSON.stringify(l)}`);
    // un solo ⌘Z deshace la zona entera (y lo escrito, antes)
    await p.keyboard.press('Meta+z');
    await p.keyboard.press('Meta+z');
    await pausa();
    t = await texto();
    comprobar(t === t0.replace('Párrafo FUERA de todo.', '\\textcolor{}{Párrafo FUERA de todo.}') || t === t0, `⌘Z deshace la zona de una vez: ${JSON.stringify(t.slice(t.indexOf('FUERA') - 30, t.indexOf('FUERA') + 30))}`);
    await p.keyboard.press('Meta+Shift+z');
    await p.keyboard.press('Meta+Shift+z');
    await pausa();

    // ------------------------------------------------ magenta escrito a mano en \textcolor{…}{, y los demás colores como siempre
    t0 = await texto();
    await ponerCursor('Párrafo ROJO para colorear.', 0);
    await p.keyboard.press('Control+c');
    await pausa();
    await p.keyboard.type('magenta');
    await pausa();
    t = await texto();
    comprobar(t === t0.replace('Párrafo ROJO para colorear.\n', 'Párrafo ROJO para colorear.\n%> \n'), `magenta escrito a mano: también una nota %>: ${JSON.stringify(t.slice(t.indexOf('ROJO'), t.indexOf('ROJO') + 40))}`);
    await p.evaluate(([a, t]) => { const v = window.CM.EditorView.findFromDOM(document.querySelector(`${a} .cm-editor`)); v.dispatch({ changes: { from: 0, to: v.state.doc.length, insert: t } }); }, [A, t0]);
    await pausa();
    await ponerCursor('ROJO', 0, true);
    await p.evaluate((a) => { const v = window.CM.EditorView.findFromDOM(document.querySelector(`${a} .cm-editor`)); const s = v.state.selection.main.head; v.dispatch({ selection: { anchor: s, head: s + 4 } }); }, A);
    await p.keyboard.press('Control+c');
    await pausa();
    await p.keyboard.press('ArrowDown');
    await p.keyboard.press('Enter');
    await pausa();
    t = await texto();
    comprobar(t === t0.replace('Párrafo ROJO para', 'Párrafo \\textcolor{red}{ROJO} para'), `⌃C con rojo, como siempre: ${JSON.stringify(t.slice(t.indexOf('Párrafo \\textcolor{red}') , t.indexOf('Párrafo \\textcolor{red}') + 40))}`);

    // ------------------------------------------------ la leyenda: cuenta las nuevas y su botón salta también a ellas
    await pausa(500);
    t = await texto();
    const cuenta = NC.buscar(t).filter((n) => n.tipo !== 'suelto').length + NC.antiguas(t).length;
    comprobar(await leyenda() === cuenta, `en LaTeX, la leyenda cuenta las nuevas con las magenta: ${await leyenda()} (esperadas ${cuenta})`);
    await p.evaluate((a) => { const v = window.CM.EditorView.findFromDOM(document.querySelector(`${a} .cm-editor`)); v.dispatch({ selection: { anchor: 0 }, effects: window.CM.EditorView.scrollIntoView(0, { y: 'start' }) }); }, A);
    await pausa(150);
    const saltos = [];
    for (let k = 0; k < 3; k++) {
      await p.click(`${A} .ed-ley[data-nota="magenta"]`);
      await pausa(120);
      const s = await p.evaluate((a) => { const v = window.CM.EditorView.findFromDOM(document.querySelector(`${a} .cm-editor`)); const h = v.state.selection.main.head; return v.state.doc.sliceString(h, h + 12); }, A);
      saltos.push(s);
    }
    comprobar(saltos[0].startsWith('Una nota ant') && saltos[1].startsWith('ESCRITA') && saltos[2].startsWith('NOTA-NUEVA'), `la leyenda salta a la antigua y luego a las nuevas, al principio de lo que dicen: ${JSON.stringify(saltos)}`);

    // ------------------------------------------------ el margen: ⌘→ y ⇧⌘→ como en el editor
    await verEn('Párrafo para el MARGEN');
    await pausa(250);
    const nota = p.locator(`${A} .cm-nota textarea`);
    const idx = await p.$$eval(`${A} .cm-nota textarea`, (tas) => tas.findIndex((ta) => ta.value.includes('MARGEN-LARGA')));
    comprobar(idx >= 0, 'la nota al pie larga está en el margen');
    const ta = nota.nth(idx);
    await ta.click();
    await pausa();
    const selTa = () => p.evaluate(() => { const x = document.activeElement; return [x.selectionStart, x.selectionEnd, x.value.indexOf('\n')]; });
    await p.evaluate(() => document.activeElement.setSelectionRange(0, 0));
    await p.keyboard.press('Meta+Shift+ArrowRight');
    const s1 = await selTa();
    await p.keyboard.press('Meta+Shift+ArrowRight');
    const s2 = await selTa();
    comprobar(s1[0] === 0 && s1[1] > 0 && s1[1] < s1[2], `margen, ⇧⌘→ la primera vez: hasta el final del renglón que se ve: ${JSON.stringify(s1)}`);
    comprobar(s2[0] === 0 && s2[1] === s2[2], `margen, ⇧⌘→ la segunda vez: hasta el final de la línea (el párrafo entero): ${JSON.stringify(s2)}`);
    await p.keyboard.press('Meta+Shift+ArrowLeft');
    const s3 = await selTa();
    comprobar(s3[0] === 0 && s3[1] < s2[1] && s3[1] > 0, `margen, ⇧⌘← vuelve al principio del último renglón: ${JSON.stringify(s3)}`);
    await p.keyboard.press('Meta+Shift+ArrowLeft');
    const s4 = await selTa();
    comprobar(s4[0] === 0 && s4[1] === 0, `margen, ⇧⌘← otra vez, al principio de la línea: ${JSON.stringify(s4)}`);
    await p.evaluate(() => document.activeElement.setSelectionRange(5, 5));
    await p.keyboard.press('Meta+ArrowRight');
    const m1 = await selTa();
    await p.keyboard.press('Meta+ArrowRight');
    const m2 = await selTa();
    comprobar(m1[0] === m1[1] && m1[1] > 5 && m1[1] < m1[2] && m2[0] === m2[1] && m2[1] === m2[2], `margen, ⌘→ dos veces: al renglón y a la línea: ${JSON.stringify([m1, m2])}`);
    await p.keyboard.press('Meta+ArrowLeft');
    await p.keyboard.press('Meta+ArrowLeft');
    const m3 = await selTa();
    comprobar(m3[0] === 0 && m3[1] === 0, `margen, ⌘← dos veces: al principio de la línea: ${JSON.stringify(m3)}`);
    // y, como referencia, el editor principal hace lo mismo
    const ed = await p.evaluate((a) => {
      const v = window.CM.EditorView.findFromDOM(document.querySelector(`${a} .cm-editor`));
      const t = v.state.doc.toString();
      const i = t.indexOf('Línea 7 de la nota');
      return { i, fin: t.indexOf('\n', i) };
    }, A);
    await verEn('Línea 7 de la nota');
    await p.evaluate(([a, i]) => { const v = window.CM.EditorView.findFromDOM(document.querySelector(`${a} .cm-editor`)); v.focus(); v.dispatch({ selection: { anchor: i } }); }, [A, ed.i]);
    await p.keyboard.press('Meta+Shift+ArrowRight');
    const e1 = await cursor();
    await p.keyboard.press('Meta+Shift+ArrowRight');
    const e2 = await cursor();
    comprobar(e1[1] > ed.i && e1[1] < ed.fin && e2[1] === ed.fin, `el editor principal, igual: ${JSON.stringify([e1, e2, ed])}`);
    // las líneas %> de una nota al pie, en magenta en el margen
    const enMargen = await p.$$eval(`${A} .cm-nota .r-claude`, (els) => els.map((e) => e.textContent));
    comprobar(enMargen.some((x) => x.includes('NOTA-EN-PIE')), `en el margen, la línea %> de la nota al pie, en magenta: ${JSON.stringify(enMargen)}`);

    // ------------------------------------------------ el margen: un %> en una nota al pie de una línea no se come su }
    await verEn('Párrafo con nota CORTA.');
    await pausa(250);
    const iCorta = await p.$$eval(`${A} .cm-nota textarea`, (tas) => tas.findIndex((ta) => ta.value === 'Corta.'));
    comprobar(iCorta >= 0, 'la nota corta está en el margen');
    await p.locator(`${A} .cm-nota textarea`).nth(iCorta).click();
    await p.evaluate(() => { const x = document.activeElement; x.setSelectionRange(x.value.length, x.value.length); });
    await p.keyboard.press('Enter');
    await p.keyboard.type('%> NOTA-AL-FINAL');
    await pausa(150);
    t = await texto();
    comprobar(t.includes('nota CORTA.\\footnote{Corta.\n%> NOTA-AL-FINAL\n} DESPUES-DE-LA-CORTA.'), `un %> al final de una nota al pie de una línea: la } pasa a su línea: ${JSON.stringify(t.slice(t.indexOf('nota CORTA.'), t.indexOf('nota CORTA.') + 70))}`);
    const notasPie = await p.evaluate((a) => window.EditorLatex.buscarNotas(window.CM.EditorView.findFromDOM(document.querySelector(`${a} .cm-editor`)).state.doc.toString()).length, A);
    comprobar(notasPie === (TEMA.match(/\\footnote/g) || []).length, `y siguen las mismas notas al pie: ${notasPie}`);
    await p.keyboard.press('Escape');
    await verEn('Párrafo con nota CORTA-DOS.');
    await pausa(250);
    const iOtra = await p.$$eval(`${A} .cm-nota textarea`, (tas) => tas.findIndex((ta) => ta.value === 'Otra corta.'));
    await p.locator(`${A} .cm-nota textarea`).nth(iOtra).click();
    await p.evaluate(() => document.activeElement.setSelectionRange(0, 0));
    await p.keyboard.type('%> NOTA-AL-PRINCIPIO');
    await p.keyboard.press('Enter');
    await pausa(150);
    t = await texto();
    const valorOtra = await p.evaluate(() => document.activeElement.value);
    comprobar(t.includes('CORTA-DOS.\\footnote{%\n    %> NOTA-AL-PRINCIPIO\nOtra corta.\n} DESPUES-DE-LA-OTRA.') && valorOtra === '%> NOTA-AL-PRINCIPIO\nOtra corta.',
      `un %> al principio: la nota al pie pasa a su formato en varias líneas: ${JSON.stringify([t.slice(t.indexOf('CORTA-DOS.'), t.indexOf('CORTA-DOS.') + 75), valorOtra])}`);
    const cuerpoNC = NC.buscar(t).map((n) => n.instruccion);
    comprobar(cuerpoNC.includes('NOTA-AL-PRINCIPIO') && cuerpoNC.includes('NOTA-AL-FINAL'), `y las dos son notas para Claude (al principio de su línea): ${JSON.stringify(cuerpoNC)}`);
    await p.keyboard.press('Escape');

    // ------------------------------------------------ «Limpio», un bloque: ⌃C y magenta
    await p.keyboard.press('Meta+1');
    await pausa(500);
    const bloque = p.locator(`${A} .ed-hoja .ed-bloque`).filter({ hasText: 'Párrafo de LIMPIO para escribir.' });
    await bloque.scrollIntoViewIfNeeded();
    await bloque.click();
    await p.waitForSelector(`${A} .ed-editando textarea`);
    await p.evaluate((a) => { const x = document.querySelector(`${a} .ed-editando textarea`); x.setSelectionRange(x.value.indexOf(' para'), x.value.indexOf(' para')); }, A);
    await p.keyboard.press('Control+c');
    await pausa();
    comprobar((await lista() || [])[0] === 'magenta', `en Limpio, ⌃C abre la lista: ${JSON.stringify(await lista())}`);
    await p.keyboard.press('Enter');
    await pausa();
    let v = await p.evaluate((a) => { const x = document.querySelector(`${a} .ed-editando textarea`); return [x.value, x.selectionStart, x.selectionEnd]; }, A);
    comprobar(v[0] === 'Párrafo de LIMPIO\n%> \npara escribir.' && v[1] === 'Párrafo de LIMPIO\n%> '.length && v[2] === v[1], `en Limpio, ⌃C y magenta sin selección: ${JSON.stringify(v)}`);
    await p.keyboard.type('EN-LIMPIO');
    await p.keyboard.press('Enter');
    await pausa();
    v = await p.evaluate((a) => document.querySelector(`${a} .ed-editando textarea`).value, A);
    comprobar(v === 'Párrafo de LIMPIO\n%> EN-LIMPIO\n%> \npara escribir.', `en Limpio, Intro en la nota la sigue: ${JSON.stringify(v)}`);
    await p.keyboard.press('Enter');
    await p.evaluate((a) => document.querySelector(`${a} .ed-editando textarea`).select(), A);
    await p.keyboard.press('Control+c');
    await pausa();
    await p.keyboard.press('Enter');
    await pausa();
    v = await p.evaluate((a) => document.querySelector(`${a} .ed-editando textarea`).value, A);
    comprobar(v === '%>> \nPárrafo de LIMPIO\n%> EN-LIMPIO\npara escribir.\n%<<', `en Limpio, ⌃C y magenta con todo seleccionado: una zona: ${JSON.stringify(v)}`);
    await p.keyboard.type('ZONA-EN-LIMPIO');
    const pre = await p.evaluate((a) => [...document.querySelectorAll(`${a} .ed-editando .r-claude`)].map((x) => x.textContent), A);
    comprobar(pre.length === 3, `en Limpio, las líneas de la nota, en magenta en el bloque abierto: ${JSON.stringify(pre)}`);
    await p.keyboard.press('Escape');
    await pausa(300);
    const tras = await p.evaluate((a) => {
      const b = [...document.querySelectorAll(`${a} .ed-hoja .ed-bloque`)].find((x) => x.textContent.includes('Párrafo de LIMPIO'));
      return b ? { zona: b.dataset.zona, cajas: [...b.querySelectorAll('.ed-claude')].map((x) => x.dataset.claude), fin: b.querySelectorAll('.ed-claude-fin').length } : null;
    }, A);
    comprobar(tras && tras.zona === '1' && JSON.stringify(tras.cajas) === JSON.stringify(['abre', 'nota']) && tras.fin === 1, `en Limpio, el bloque terminado: la zona con su raya, sus recuadros y su fin: ${JSON.stringify(tras)}`);
    await p.screenshot({ path: path.join(salida, 'limpio-bloque-con-zona.png') });

    // ------------------------------------------------ el agente del tema: cuenta las de los dos tipos; no compilar, solo por las antiguas
    const ag = `${A} .ag`;
    await p.click(`${A} [data-accion="agente"]`);
    await p.waitForSelector(`${ag}:not([hidden]) .ag-encargo`);
    await p.click(`${ag} .ag-encargo[data-tipo="pasada"]`);
    await p.waitForSelector(`${ag} .ag-viva [data-ag="aprobar"]`, { timeout: 30000 });
    const deLasDos = await leyenda();   // todas van en el primer apartado (el agente no cuenta Introducción ni Conclusión)
    const tus = await p.evaluate((a) => { const h = [...document.querySelectorAll(`${a} .ag-viva h4`)].find((x) => /Tus notas/.test(x.textContent)); return h ? h.textContent : ''; }, ag);
    const textos = await p.$$eval(`${ag} .ag-viva .ag-nota-texto`, (xs) => xs.map((x) => x.textContent));
    comprobar(tus.includes(`· ${deLasDos}`) && textos.some((x) => x.includes('NOTA-NUEVA')), `el agente cuenta las notas de los dos tipos: ${JSON.stringify([tus, deLasDos, textos.slice(0, 3)])}`);
    await p.click(`${ag} .ag-viva [data-ag="aprobar"]`);
    await p.waitForSelector(`${ag} [data-ag="compilar"]`, { timeout: 60000 });
    await p.click(`${ag} [data-ag="compilar"]`);
    const aviso = await p.$eval(`${ag} .ag-compilar`, (x) => x.textContent);
    comprobar(/^De prueba/.test(aviso) || /1 nota magenta antigua/.test(aviso), `el aviso de compilar habla solo de las antiguas: ${JSON.stringify(aviso)}`);

  } catch (e) {
    if (e.message !== 'SOLO_MEDIR') fallos.push(`la prueba se paró: ${e.message}`);
  }
  try {
    // ------------------------------------------------ escribir de corrido en un tema de 1,25 MB
    await p.goto(`${base}#editor?tema=3.A.97`);
    await p.waitForSelector(`${A} .ed-hoja .ed-bloque`, { timeout: 60000, state: 'attached' });
    await p.keyboard.press('Meta+2');
    await p.waitForSelector(`${A} .cm-editor .cm-line`, { timeout: 30000 });
    await pausa(800);
    const lineas = await p.evaluate((a) => window.CM.EditorView.findFromDOM(document.querySelector(`${a} .cm-editor`)).state.doc.lines, A);
    const medir = async (trozo) => {
      await ponerCursor(trozo);
      await pausa(300);
      const t1 = Date.now();
      for (let k = 0; k < 30; k++) await p.keyboard.type(k % 6 === 5 ? ' ' : 'x');
      await p.evaluate(() => new Promise((r) => requestAnimationFrame(() => r())));
      return (Date.now() - t1) / 30;
    };
    const enParrafo = await medir('Párrafo 300 con una fórmula');
    const enNota = await medir('Nota para Claude número 301');
    const enZona = await medir('Dentro de la zona 312.');
    console.log(`Tema grande: ${GRANDE.length} caracteres, ${lineas} líneas. Por tecla (con lo que tarda Playwright en mandarla): en un párrafo ${enParrafo.toFixed(1)} ms, en una nota %> ${enNota.toFixed(1)} ms, dentro de una zona ${enZona.toFixed(1)} ms`);
    comprobar(lineas > 9000 && Math.max(enParrafo, enNota, enZona) < 60, `escribir en un tema de 1,25 MB no va a tirones: ${[enParrafo, enNota, enZona].map((x) => x.toFixed(1)).join(' / ')} ms por tecla`);
    const enLaZona = await linea('xxxxx xxxxx');
    comprobar(enLaZona && (/cm-claude/.test(enLaZona.clases)), `lo escrito en la zona sigue en ella: ${JSON.stringify(enLaZona)}`);
  } catch (e) {
    fallos.push(`la prueba se paró: ${e.message}`);
  }
  if (errores.length) fallos.push(`errores en la página: ${errores.slice(0, 5).join(' | ')}`);
  await navegador.close();
  servidor.close();
  console.log(`Comprobaciones que pasan: ${bien.length}`);
  if (fallos.length) { console.log(`FALLA (${fallos.length}):\n- ${fallos.join('\n- ')}`); process.exit(1); }
  console.log('Todo bien.');
})();
