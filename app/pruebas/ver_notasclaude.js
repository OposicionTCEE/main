// Prueba de las notas para el agente en el Editor, \agente{…} (0.58.3; main/APP.md §8; main/ESCRITURA.md, «Notas para el agente»),
// con la envoltura imitada y un tema inventado en una carpeta temporal (nunca el temario):
//  - «LaTeX»: la nota entera en magenta, de «\agente{» a su }, aunque tenga varios renglones, párrafos y una nota al pie, también
//    dentro de un título, de una nota al pie (y en el margen) y una dentro de otra; «\agente{» y su }, atenuados; una nota sin
//    cerrar no pinta el resto: solo su «\agente{», subrayado, con el aviso; una con párrafos dentro de \textbf, también; al cerrarla
//    con su }, se pinta; y la nota antigua larga (\textcolor{magenta}{…} de más de 6000 caracteres, con notas al pie, un título y
//    una ecuación dentro), entera, también tras desplazarse (hasta la 0.58.1 se cortaba en la primera nota al pie);
//  - ⌃C y magenta sin selección (\agente{} con el cursor dentro) y con ella (\agente{…} alrededor), en LaTeX y en el LaTeX de un
//    bloque de «Limpio»: el texto exacto, el cursor y un solo ⌘Z; magenta escrito a mano en \textcolor{…}{, igual; rojo, como siempre;
//  - un % escrito o pegado dentro de una nota pasa a \% (también en el margen y en «Limpio»); fuera, no; ⌘Z y ⇧⌘Z no lo tocan;
//  - Intro dentro de una nota es un salto de línea, sin nada más; Tab, tras ⌃C, sale detrás de su };
//  - la leyenda cuenta las notas con las antiguas y su botón salta a ellas, al principio de lo que dicen;
//  - «Limpio»: lo de dentro, en magenta en su sitio, sin recuadros (también en un título, una nota al pie, una fórmula y una
//    dentro de otra); el índice y la pestaña, sin la nota; un apartado con solo una nota, «Sin contenido todavía»; una nota sin
//    cerrar, su aviso, y el resto del tema, en sus bloques;
//  - el margen de las notas al pie: ⌘→ y ⇧⌘→ (y ⌘←, ⇧⌘←) como en el editor (la primera vez, al renglón; la segunda, a la línea:
//    el párrafo entero); una nota con una fórmula dentro, dibujada entera y sin aviso; y escribir un comentario al final de una nota
//    al pie de una línea no se come la } que la cierra;
//  - el agente del tema (de prueba) cuenta las notas, y su aviso de que no se compila sale por una sin cerrar o con párrafos en una
//    orden corta;
//  - escribir de corrido en un tema de 1,25 MB y 10.000 líneas con notas no va a tirones (lo que tarda cada tecla).
// Uso: node main/app/pruebas/ver_notasclaude.js [carpeta de salida]   (Chromium si no hay WebKit)
'use strict';
const path = require('path');
const fs = require('fs');
const os = require('os');
const { crear } = require('./servidor');
const NC = require('../../extension/notasClaude.js');

const AVISO_SIN_CERRAR = 'Esta nota no se cierra: le falta su }. Sin ella, el tema no compila.';
const AVISO_PARRAFO = 'Una nota con párrafos no puede ir dentro de \\textbf, \\emph o un título: LaTeX no lo compila. Quita la línea en blanco o saca la nota.';
const RELLENO = 'Texto de relleno inventado para la prueba, con palabras de sobra para que cada línea ocupe varios renglones en el editor.';
const LARGA = Array.from({ length: 26 }, (x, k) => `Línea ${k + 1} de la nota antigua. ${RELLENO}`).join('\n');
const TEMA = `\\documentclass{article}
${NC.PREAMBULO.join('\n')}

% --- Datos del tema ---
\\title{Tema 3.A.98 -- Prueba de las notas para el agente \\agente{NOTA-EN-TITULO-DEL-TEMA}}
\\begin{document}
\\section{Desarrollo de la prueba \\agente{REVISAR-TITULO}}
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

Párrafo con una NOTA-CORTA \\agente{CORTA-DENTRO para el agente} y DETRAS-CORTA.

\\agente{LARGA-UNO: una nota larga para el agente, de varios párrafos.
Sigue en otra línea.\\footnote{%
    PIE-EN-LARGA: una nota al pie dentro de la nota.
}
TRAS-EL-PIE de la larga.

LARGA-DOS: el segundo párrafo de la nota, con \\textbf{NEGRITA-EN-LARGA} y $z^2$.

\\agente{ANIDADA-DENTRO de la larga}
LARGA-FIN} DETRAS-DE-LA-LARGA y sigue el párrafo.

Fórmula con nota $x \\agente{m} = 1$ y FORMULA-FIN.

Párrafo para el MARGEN.\\footnote{%
    Una nota al pie con una línea muy larga, MARGEN-LARGA, que en el margen ocupa varios renglones porque el margen es estrecho y el texto no cabe en uno solo, ni en dos, FIN-LINEA-UNO.
    \\agente{NOTA-EN-PIE para el agente, con $y^2$ dentro}
    Segunda línea de la nota al pie.
} y sigue.

Párrafo con nota CORTA.\\footnote{Corta.} DESPUES-DE-LA-CORTA.

Párrafo de LIMPIO para escribir.

Párrafo ROJO para colorear.

Párrafo para el PORCIENTO \\agente{DENTRO-PORCIENTO y más} y FUERA-PORCIENTO.

\\textbf{Negrita con PARRAFO-MAL \\agente{p1

p2} y sigue}

\\subsection{Apartado SOLO-NOTA}
\\agente{Desarrollar este apartado SOLO-NOTA-TEXTO}

\\subsection{Último}
Último párrafo con SIN-CERRAR \\agente{nota sin su llave y TRAS-SIN-CERRAR

\\section{Conclusión}
FINAL.
\\end{document}
`;

/** Un tema grande (1,25 MB, unas 10.000 líneas) con fórmulas, notas al pie y notas para el agente, para medir */
function temaGrande() {
  const trozo = (k) => `\\subsection{Apartado ${k}}
Párrafo ${k} con una fórmula $a_${k} = b^2$ y una nota al pie.\\footnote{%
    Nota al pie del párrafo ${k}. ${RELLENO}
}
${RELLENO} ${RELLENO} ${RELLENO}
${k % 7 === 0 ? `\\agente{Nota para el agente número ${k}}\n` : ''}${k % 11 === 0 ? `\\textcolor{red}{Nota roja ${k}. ${RELLENO}}\n` : ''}${k % 13 === 0 ? `\\agente{Nota larga ${k}.\n\nSu segundo párrafo ${k}. ${RELLENO}\nY su final.}\n` : ''}
\\[ x_${k} = \\frac{1}{${k}} \\]
${RELLENO}
`;
  let t = `\\documentclass{article}\n${NC.PREAMBULO.join('\n')}\n\\title{Tema grande de prueba}\n\\begin{document}\n\\section{Introducción}\n`;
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
  const raiz = fs.mkdtempSync(path.join(os.tmpdir(), 'tcee-notasagente-'));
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
  const J = JSON.stringify;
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
  /** ¿El texto que lleva `trozo` (a la vista) va pintado como nota de color de ese color (dentro de un .cm-nc)? null si no se ve */
  const pintado = (trozo, color = 'magenta') => p.evaluate(([a, trozo, color]) => {
    const w = document.createTreeWalker(document.querySelector(`${a} .cm-content`), NodeFilter.SHOW_TEXT);
    for (let n = w.nextNode(); n; n = w.nextNode()) {
      if (!n.textContent.includes(trozo)) continue;
      const nc = n.parentElement.closest('.cm-nc');
      return !!nc && nc.dataset.nota === color;
    }
    return null;
  }, [A, trozo, color]);
  /** Cómo se ve, en «LaTeX», el texto que lleva `trozo`: dentro de una nota para el agente (y de cuántas), su color, si es
   *  «\agente{» o su }, y su aviso; null si no se ve */
  const enNota = (trozo) => p.evaluate(([a, trozo]) => {
    const w = document.createTreeWalker(document.querySelector(`${a} .cm-content`), NodeFilter.SHOW_TEXT);
    for (let n = w.nextNode(); n; n = w.nextNode()) {
      if (!n.textContent.includes(trozo)) continue;
      const e = n.parentElement;
      let veces = 0;
      for (let x = e.closest('.cm-agente'); x; x = x.parentElement.closest('.cm-agente')) veces++;
      const orden = e.closest('.cm-agente-orden');
      const mal = e.closest('.cm-agente-mal');
      return { nota: veces, color: getComputedStyle(e).color, orden: !!orden, opacidad: orden ? getComputedStyle(orden).opacity : null, aviso: mal ? mal.title : null };
    }
    return null;
  }, [A, trozo]);
  /** Los trozos de «\agente{» y } (y sus avisos) de la línea de CodeMirror que lleva `trozo` */
  const ordenes = (trozo) => p.evaluate(([a, trozo]) => {
    const l = [...document.querySelectorAll(`${a} .cm-content .cm-line`)].find((x) => x.textContent.includes(trozo));
    if (!l) return null;
    const os = [...l.querySelectorAll('.cm-agente-orden')].filter((x) => !x.parentElement.closest('.cm-agente-orden'));
    return { textos: os.map((x) => x.textContent), avisos: os.map((x) => x.title || ''), opacidad: os.length ? getComputedStyle(os[0]).opacity : null };
  }, [A, trozo]);
  const leyenda = () => p.evaluate((a) => Number(document.querySelector(`${a} .ed-ley[data-nota="magenta"] .ed-ley-n`).textContent), A);
  const lista = () => p.evaluate(() => { const l = document.querySelector('.esc-sug'); return l && !l.hidden ? [...l.querySelectorAll('.esc-sug-etiqueta')].map((x) => x.textContent) : null; });
  const pausa = (ms = 80) => p.waitForTimeout(ms);
  const cuenta = (t) => { const i = t.indexOf('\\begin{document}'); return NC.buscar(t).filter((n) => n.desde > i).length + NC.antiguas(t).filter((n) => n.tipo === 'textcolor').length; };
  /** Pega `t` donde está el cursor del editor de LaTeX, como ⌘V (un ClipboardEvent con su texto) */
  const pegar = (t) => p.evaluate(([a, t]) => {
    const dt = new DataTransfer();
    dt.setData('text/plain', t);
    document.querySelector(`${a} .cm-content`).dispatchEvent(new ClipboardEvent('paste', { clipboardData: dt, bubbles: true, cancelable: true }));
  }, [A, t]);

  try {
    if (process.env.SOLO_MEDIR) throw new Error('SOLO_MEDIR');
    await p.goto(`${base}#editor?tema=3.A.98`);
    await p.waitForSelector(`${A} .ed-hoja .ed-bloque`, { timeout: 30000, state: 'attached' });
    await p.evaluate(() => window.Escritura.listo);
    comprobar(await leyenda() === cuenta(TEMA), `en Limpio, la leyenda cuenta las notas con las antiguas: ${await leyenda()} (esperadas ${cuenta(TEMA)})`);

    // ------------------------------------------------ «Limpio»: lo de dentro, en magenta en su sitio, sin recuadros
    const limpio = await p.evaluate((a) => {
      const h = document.querySelector(`${a} .ed-hoja`);
      const nota = (t) => {
        const e = [...h.querySelectorAll('.ed-agente')].filter((x) => x.textContent.includes(t)).pop();   // la de más adentro
        if (!e) return null;
        let veces = 0;
        for (let x = e; x; x = x.parentElement.closest('.ed-agente')) veces++;
        return { nota: e.dataset.nota, color: getComputedStyle(e).color, veces, enPie: !!e.closest('.ed-margen'), enTitulo: !!e.closest('.ed-h'), parrafo: e.closest('.ed-p') ? e.closest('.ed-p').tagName : null };
      };
      const fuera = (t) => { const w = document.createTreeWalker(h, NodeFilter.SHOW_TEXT); for (let n = w.nextNode(); n; n = w.nextNode()) if (n.textContent.includes(t)) return !n.parentElement.closest('.ed-agente'); return null; };
      const mal = h.querySelector('.ed-agente-mal');
      const solo = [...h.querySelectorAll('.ed-bloque')].find((b) => b.textContent.includes('Apartado SOLO-NOTA'));
      return {
        corta: nota('CORTA-DENTRO'), larga: nota('LARGA-UNO'), dos: nota('LARGA-DOS'), negrita: nota('NEGRITA-EN-LARGA'), anidada: nota('ANIDADA-DENTRO'),
        titulo: nota('REVISAR-TITULO'), pie: nota('NOTA-EN-PIE'), solo: nota('SOLO-NOTA-TEXTO'),
        fueras: ['DETRAS-CORTA', 'DETRAS-DE-LA-LARGA', 'TRAS-SIN-CERRAR', 'FINAL.'].map(fuera),
        crudo: (h.innerText.match(/\\agente/g) || []).length,
        recuadros: h.querySelectorAll('.ed-claude, .ed-claude-antes, .ed-en-zona').length,
        mal: mal ? [mal.textContent, mal.title] : null,
        formula: (() => { const b = [...h.querySelectorAll('.ed-bloque')].find((x) => x.textContent.includes('FORMULA-FIN')); return b ? [/d6336c/i.test(b.innerHTML), b.querySelectorAll('.katex-error').length] : null; })(),
        indice: [...document.querySelectorAll(`${a} .ed-ir`)].map((x) => [x.querySelector('.ed-ir-texto').textContent, x.classList.contains('ed-ir-vacio')]),
        hueco: !!(solo && solo.querySelector('.ed-sin-contenido')),
        conclusion: [...h.querySelectorAll('.ed-h-texto')].some((x) => x.textContent === 'Conclusión'),
        pestana: (document.querySelector('.ed-pestana.activa .ed-p-titulo') || {}).textContent || '',
        cabeza: (document.querySelector(`${a} .ed-titulo`) || {}).textContent || '',
      };
    }, A);
    const MAGENTA_TEXTO = 'rgb(184, 36, 90)';   // --n-magenta-texto, en claro (editor.css)
    comprobar(limpio.corta && limpio.corta.nota === 'magenta' && limpio.corta.color === MAGENTA_TEXTO, `Limpio: la nota corta, en magenta en su sitio: ${J(limpio.corta)}`);
    comprobar(limpio.larga && limpio.dos && limpio.negrita && limpio.larga.color === MAGENTA_TEXTO && limpio.negrita.color === MAGENTA_TEXTO, `Limpio: la nota larga, con sus párrafos y su negrita, toda en magenta: ${J([limpio.larga, limpio.dos, limpio.negrita])}`);
    comprobar(limpio.anidada && limpio.anidada.veces === 2, `Limpio: una nota dentro de otra: ${J(limpio.anidada)}`);
    comprobar(limpio.titulo && limpio.titulo.enTitulo && limpio.pie && limpio.pie.enPie, `Limpio: en un título y en una nota al pie: ${J([limpio.titulo, limpio.pie])}`);
    comprobar(J(limpio.fueras) === J([true, true, true, true]), `Limpio: lo de detrás de cada nota, y lo de detrás de la que no se cierra, sin pintar: ${J(limpio.fueras)}`);
    comprobar(limpio.crudo === 1 && limpio.recuadros === 0, `Limpio: no se ve \\agente salvo en la nota sin cerrar, y sin recuadros: ${J([limpio.crudo, limpio.recuadros])}`);
    comprobar(limpio.mal && limpio.mal[0] === '\\agente{' && limpio.mal[1] === AVISO_SIN_CERRAR, `Limpio: la nota sin cerrar, con su aviso: ${J(limpio.mal)}`);
    comprobar(limpio.conclusion, 'Limpio: tras la nota sin cerrar, el resto del tema sigue en sus bloques (el título de la Conclusión)');
    comprobar(limpio.formula && limpio.formula[0] && limpio.formula[1] === 0, `Limpio: la nota de dentro de una fórmula, dibujada en magenta: ${J(limpio.formula)}`);
    const iDes = limpio.indice.find((x) => /^Desarrollo/.test(x[0]));
    const iSolo = limpio.indice.find((x) => /SOLO-NOTA/.test(x[0]));
    comprobar(iDes && iDes[0] === 'Desarrollo de la prueba' && iSolo && iSolo[1] && limpio.hueco, `Limpio: el índice, sin la nota del título; el apartado con solo una nota, sin contenido: ${J([iDes, iSolo, limpio.hueco])}`);
    comprobar(!/NOTA-EN-TITULO/.test(limpio.pestana + limpio.cabeza) && /Prueba de las notas para el agente/.test(limpio.cabeza), `el título del tema, sin su nota: ${J([limpio.pestana, limpio.cabeza])}`);
    await p.locator(`${A} .ed-agente`).filter({ hasText: 'LARGA-UNO' }).first().scrollIntoViewIfNeeded();
    await p.screenshot({ path: path.join(salida, 'limpio-notas-agente.png') });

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
      comprobar(vistos.length > 0 && vistos.every(([, r]) => r), `la nota antigua larga se pinta entera (vista en ${donde}): ${J(vistos)}`);
    }
    await verEn('FIN-DE-LA-ANTIGUA', 'center');
    await pausa(150);
    comprobar(await pintado('SIGUE-FUERA') === false, 'lo de detrás de la nota antigua ya no va pintado');

    // ------------------------------------------------ LaTeX: las notas para el agente
    await verEn('NOTA-CORTA');
    await pausa(150);
    let x = await enNota('CORTA-DENTRO');
    let o = await ordenes('CORTA-DENTRO');
    comprobar(x && x.nota === 1 && x.color === MAGENTA_TEXTO && !x.orden, `LaTeX: lo de dentro de la nota corta, en magenta: ${J(x)}`);
    comprobar(o && o.textos.join('') === '\\agente{}' && Number(o.opacidad) < 1 && o.avisos.every((t) => !t), `LaTeX: «\\agente{» y su }, atenuados: ${J(o)}`);
    x = await enNota('DETRAS-CORTA');
    comprobar(x && x.nota === 0, `LaTeX: lo de detrás, sin pintar: ${J(x)}`);
    await verEn('LARGA-UNO', 'start');
    await pausa(150);
    const larga = [];
    for (const m of ['LARGA-UNO', 'Sigue en otra', 'TRAS-EL-PIE', 'LARGA-DOS', 'NEGRITA-EN-LARGA', 'LARGA-FIN']) larga.push([m, await enNota(m)]);
    comprobar(larga.every(([, r]) => r && r.nota >= 1 && r.color === MAGENTA_TEXTO), `LaTeX: la nota larga, con sus renglones, párrafos y su nota al pie, entera en magenta: ${J(larga)}`);
    x = await enNota('ANIDADA-DENTRO');
    comprobar(x && x.nota === 2, `LaTeX: una nota dentro de otra, en las dos: ${J(x)}`);
    x = await enNota('DETRAS-DE-LA-LARGA');
    comprobar(x && x.nota === 0, `LaTeX: detrás de la larga, sin pintar: ${J(x)}`);
    const pieLarga = await p.evaluate((a) => { const n = [...document.querySelectorAll(`${a} .cm-nota`)].find((e) => e.querySelector('textarea').value.includes('PIE-EN-LARGA')); return n ? [n.classList.contains('cm-nota-agente'), getComputedStyle(n.querySelector('pre')).color] : null; }, A);
    comprobar(pieLarga && pieLarga[0] && pieLarga[1] === MAGENTA_TEXTO, `LaTeX: la nota al pie de dentro de la nota, en el margen, también en magenta: ${J(pieLarga)}`);
    await p.screenshot({ path: path.join(salida, 'latex-notas-agente.png') });
    await verEn('REVISAR-TITULO');
    await pausa(150);
    x = await enNota('REVISAR-TITULO');
    comprobar(x && x.nota === 1, `LaTeX: la nota de un título: ${J(x)}`);
    await verEn('PARRAFO-MAL');
    await pausa(150);
    o = await ordenes('PARRAFO-MAL');
    comprobar(o && o.avisos[0] === AVISO_PARRAFO && /cm-agente-mal/.test(await p.evaluate((a) => { const l = [...document.querySelectorAll(`${a} .cm-content .cm-line`)].find((e) => e.textContent.includes('PARRAFO-MAL')); const m = l && l.querySelector('.cm-agente-mal'); return m ? m.className : ''; }, A)),
      `LaTeX: una nota con párrafos dentro de \\textbf, subrayada con su aviso: ${J(o)}`);
    await verEn('SIN-CERRAR');
    await pausa(150);
    o = await ordenes('SIN-CERRAR');
    x = await enNota('TRAS-SIN-CERRAR');
    comprobar(o && o.textos.join('') === '\\agente{' && o.avisos[0] === AVISO_SIN_CERRAR, `LaTeX: la nota sin cerrar, solo su «\\agente{», con su aviso: ${J(o)}`);
    comprobar(x && x.nota === 0 && (await enNota('FINAL.')).nota === 0, `LaTeX: una nota sin cerrar no pinta el resto del tema: ${J(x)}`);
    await p.screenshot({ path: path.join(salida, 'latex-sin-cerrar.png') });
    // al cerrarla con su }, se pinta (y ⌘Z la deja como estaba)
    let t0 = await texto();
    await ponerCursor('TRAS-SIN-CERRAR');
    await p.keyboard.type('}');
    await pausa(60);
    x = await enNota('TRAS-SIN-CERRAR');
    o = await ordenes('SIN-CERRAR');
    comprobar(x && x.nota === 1 && o && o.avisos.every((t) => !t), `LaTeX: cerrada con su }, en el acto se pinta y el aviso se va: ${J([x, o])}`);
    await p.keyboard.press('Meta+z');
    await pausa(60);
    comprobar(await texto() === t0, '⌘Z la deja sin cerrar otra vez');

    // ------------------------------------------------ ⌃C y magenta, sin selección: \agente{} con el cursor dentro
    t0 = await texto();
    await ponerCursor('Párrafo NORMAL');
    await p.keyboard.press('Control+c');
    await pausa();
    comprobar((await lista() || [])[0] === 'magenta', `⌃C abre la lista de colores: ${J(await lista())}`);
    await p.keyboard.press('Enter');
    await pausa();
    let t = await texto();
    let esperado = t0.replace('Párrafo NORMAL tras la antigua.', 'Párrafo NORMAL\\agente{} tras la antigua.');
    comprobar(t === esperado, `⌃C y magenta sin selección: \\agente{} en el cursor: ${J(t.slice(t.indexOf('Párrafo NORMAL'), t.indexOf('Párrafo NORMAL') + 45))}`);
    let c = await cursor();
    const dentro = esperado.indexOf('Párrafo NORMAL\\agente{') + 'Párrafo NORMAL\\agente{'.length;
    comprobar(c[0] === dentro && c[1] === dentro, `y el cursor, dentro: ${J(c)} (esperado ${dentro})`);
    comprobar(await lista() === null, 'la lista se cierra');
    await p.keyboard.type('ESCRITA');
    await pausa(30);
    x = await enNota('ESCRITA');
    comprobar(x && x.nota === 1, `lo escrito en la nota recién hecha se pinta en el acto: ${J(x)}`);
    // Intro dentro de una nota: un salto de línea, sin nada más (la nota sigue siendo la misma)
    await p.keyboard.press('Enter');
    await p.keyboard.type('SEGUNDA');
    await pausa(60);
    t = await texto();
    comprobar(/Párrafo NORMAL\\agente\{ESCRITA\n[ \t]*SEGUNDA\} tras la antigua\./.test(t), `Intro en una nota, un salto de línea: ${J(t.slice(t.indexOf('Párrafo NORMAL'), t.indexOf('Párrafo NORMAL') + 50))}`);
    x = await enNota('SEGUNDA');
    comprobar(x && x.nota === 1, `y lo de la línea nueva sigue en la nota: ${J(x)}`);
    // Tab, como tras ⌃C con los demás colores, sale detrás de la } de la nota
    await p.keyboard.press('Tab');
    await pausa(40);
    t = await texto();
    c = await cursor();
    comprobar(c[1] === t.indexOf('SEGUNDA}') + 'SEGUNDA}'.length && /SEGUNDA\} tras/.test(t), `Tab sale detrás de la } de la nota: ${J([c, t.indexOf('SEGUNDA}')])}`);
    // un solo ⌘Z por cada paso: lo escrito, y luego la nota (con o sin el \textcolor{}{} de ⌃C: es el mismo paso de la lista)
    for (let k = 0; k < 6 && (await texto()) !== t0 && !(await texto()).includes('\\textcolor{}{}'); k++) { await p.keyboard.press('Meta+z'); await pausa(40); }
    t = await texto();
    comprobar(t === t0 || t === t0.replace('Párrafo NORMAL tras', 'Párrafo NORMAL\\textcolor{}{} tras'), `⌘Z deshace la nota de una vez: ${J(t.slice(t.indexOf('Párrafo NORMAL'), t.indexOf('Párrafo NORMAL') + 40))}`);
    if (t !== t0) { await p.keyboard.press('Meta+z'); await pausa(40); }
    comprobar(await texto() === t0, 'y el tema queda como estaba');

    // ------------------------------------------------ ⌃C y magenta, con selección: \agente{…} alrededor
    t0 = await texto();
    await ponerCursor('Párrafo ROJO para colorear.', 'Párrafo ROJO para colorear.'.length, true);
    await p.keyboard.press('Control+c');
    await pausa();
    await p.keyboard.press('Enter');
    await pausa();
    t = await texto();
    esperado = t0.replace('Párrafo ROJO para colorear.', '\\agente{Párrafo ROJO para colorear.}');
    comprobar(t === esperado, `⌃C y magenta con selección: \\agente{…} alrededor: ${J(t.slice(t.indexOf('ROJO') - 20, t.indexOf('ROJO') + 30))}`);
    c = await cursor();
    const trasNota = esperado.indexOf('colorear.}') + 'colorear.}'.length;
    comprobar(c[0] === trasNota && c[1] === trasNota, `y el cursor, detrás de su }: ${J(c)} (esperado ${trasNota})`);
    await pausa(60);
    x = await enNota('ROJO para colorear');
    comprobar(x && x.nota === 1, `la nota hecha con ⌃C ya se pinta: ${J(x)}`);
    await p.keyboard.press('Meta+z');
    await pausa(40);
    t = await texto();
    if (t !== t0) { await p.keyboard.press('Meta+z'); await pausa(40); t = await texto(); }
    comprobar(t === t0, `⌘Z la deshace: ${J(t.slice(t.indexOf('ROJO') - 20, t.indexOf('ROJO') + 30))}`);

    // ------------------------------------------------ magenta escrito a mano en \textcolor{…}{, y rojo como siempre
    t0 = await texto();
    await ponerCursor('Párrafo ROJO para colorear.', 0);
    await p.keyboard.press('Control+c');
    await pausa();
    await p.keyboard.type('magenta');
    await pausa();
    t = await texto();
    comprobar(t === t0.replace('Párrafo ROJO para colorear.', 'Párrafo ROJO para colorear.\\agente{}'), `magenta escrito a mano: también una nota: ${J(t.slice(t.indexOf('ROJO'), t.indexOf('ROJO') + 40))}`);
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
    comprobar(t === t0.replace('Párrafo ROJO para', 'Párrafo \\textcolor{red}{ROJO} para'), `⌃C con rojo, como siempre: ${J(t.slice(t.indexOf('Párrafo \\textcolor{red}'), t.indexOf('Párrafo \\textcolor{red}') + 40))}`);
    await p.evaluate(([a, t]) => { const v = window.CM.EditorView.findFromDOM(document.querySelector(`${a} .cm-editor`)); v.dispatch({ changes: { from: 0, to: v.state.doc.length, insert: t } }); }, [A, t0]);
    await pausa();

    // ------------------------------------------------ un % dentro de una nota pasa a \%; fuera, no; ⌘Z y ⇧⌘Z no lo tocan
    t0 = await texto();
    await ponerCursor('DENTRO-PORCIENTO');
    await p.keyboard.type('%');
    await pausa(40);
    t = await texto();
    c = await cursor();
    comprobar(t === t0.replace('DENTRO-PORCIENTO y', 'DENTRO-PORCIENTO\\% y') && c[1] === t.indexOf('DENTRO-PORCIENTO\\%') + 'DENTRO-PORCIENTO\\%'.length,
      `un % escrito dentro de una nota pasa a \\%, con el cursor detrás: ${J([t.slice(t.indexOf('DENTRO-PORCIENTO'), t.indexOf('DENTRO-PORCIENTO') + 24), c])}`);
    await p.keyboard.press('Meta+z');
    await pausa(40);
    comprobar(await texto() === t0, '⌘Z quita el % y su \\ de una vez');
    await p.keyboard.press('Meta+Shift+z');
    await pausa(40);
    comprobar(await texto() === t0.replace('DENTRO-PORCIENTO y', 'DENTRO-PORCIENTO\\% y'), '⇧⌘Z lo vuelve a poner tal cual, con su \\');
    await p.keyboard.press('Meta+z');
    await pausa(40);
    await ponerCursor('FUERA-PORCIENTO');
    await p.keyboard.type('%');
    await pausa(40);
    t = await texto();
    comprobar(t === t0.replace('FUERA-PORCIENTO.', 'FUERA-PORCIENTO%.'), `fuera de una nota, el % se queda como está: ${J(t.slice(t.indexOf('FUERA-PORCIENTO'), t.indexOf('FUERA-PORCIENTO') + 20))}`);
    await p.keyboard.press('Meta+z');
    await pausa(40);
    await ponerCursor('DENTRO-PORCIENTO y');
    await pegar(' pegado 1% y 2%');
    await pausa(60);
    t = await texto();
    comprobar(t === t0.replace('DENTRO-PORCIENTO y más', 'DENTRO-PORCIENTO y pegado 1\\% y 2\\% más'), `lo pegado dentro de una nota, sus % con \\: ${J(t.slice(t.indexOf('DENTRO-PORCIENTO'), t.indexOf('DENTRO-PORCIENTO') + 45))}`);
    await p.evaluate(([a, t]) => { const v = window.CM.EditorView.findFromDOM(document.querySelector(`${a} .cm-editor`)); v.dispatch({ changes: { from: 0, to: v.state.doc.length, insert: t } }); }, [A, t0]);
    await pausa();

    // ------------------------------------------------ la leyenda: cuenta las notas y su botón salta a ellas
    await pausa(500);
    t = await texto();
    comprobar(await leyenda() === cuenta(t), `en LaTeX, la leyenda cuenta las notas con las antiguas: ${await leyenda()} (esperadas ${cuenta(t)})`);
    await p.evaluate((a) => { const v = window.CM.EditorView.findFromDOM(document.querySelector(`${a} .cm-editor`)); v.dispatch({ selection: { anchor: 0 }, effects: window.CM.EditorView.scrollIntoView(0, { y: 'start' }) }); }, A);
    await pausa(150);
    const saltos = [];
    for (let k = 0; k < 4; k++) {
      await p.click(`${A} .ed-ley[data-nota="magenta"]`);
      await pausa(120);
      saltos.push(await p.evaluate((a) => { const v = window.CM.EditorView.findFromDOM(document.querySelector(`${a} .cm-editor`)); const h = v.state.selection.main.head; return v.state.doc.sliceString(h, h + 12); }, A));
    }
    comprobar(J(saltos) === J(['REVISAR-TITU', 'Una nota ant', 'CORTA-DENTRO', 'LARGA-UNO: u']), `la leyenda salta a las notas del cuerpo en orden, al principio de lo que dicen: ${J(saltos)}`);

    // ------------------------------------------------ el margen: la nota de una nota al pie, ⌘→ y ⇧⌘→, y un % en ella
    await verEn('Párrafo para el MARGEN');
    await pausa(250);
    const enMargen = await p.$$eval(`${A} .cm-nota .cm-nota-fuente .r-agente`, (els) => els.map((e) => [e.textContent, getComputedStyle(e).color]));
    comprobar(enMargen.some(([tx, col]) => tx.includes('NOTA-EN-PIE') && col === 'rgb(184, 36, 90)'), `en el margen, la nota de la nota al pie, en magenta: ${J(enMargen)}`);
    // y, con la nota al pie sin escribir en ella (su fórmula, dibujada), la nota entera, sin aviso
    const dibujada = await p.evaluate((a) => {
      const n = [...document.querySelectorAll(`${a} .cm-nota`)].find((e) => e.querySelector('textarea').value.includes('MARGEN-LARGA'));
      const v = n && n.querySelector('.cm-nota-vista');
      return v ? { nota: [...v.querySelectorAll('.r-agente')].map((e) => e.textContent.includes('NOTA-EN-PIE') && !!e.querySelector('.katex')), mal: v.querySelectorAll('.r-agente-mal').length } : null;
    }, A);
    comprobar(dibujada && dibujada.nota.includes(true) && dibujada.mal === 0, `en el margen, dibujada, la nota con su fórmula dentro, entera y sin aviso: ${J(dibujada)}`);
    const idx = await p.$$eval(`${A} .cm-nota textarea`, (tas) => tas.findIndex((ta) => ta.value.includes('MARGEN-LARGA')));
    comprobar(idx >= 0, 'la nota al pie larga está en el margen');
    // su fórmula se ve dibujada encima del texto hasta que se pulsa: el clic, en el dibujo (deja el cursor en el texto)
    await p.locator(`${A} .cm-nota`).nth(idx).locator('.cm-nota-vista').click();
    await pausa();
    comprobar(await p.evaluate(() => document.activeElement.tagName === 'TEXTAREA' && document.activeElement.value.includes('MARGEN-LARGA')), 'al pulsar la nota dibujada, se escribe en su texto');
    const selTa = () => p.evaluate(() => { const y = document.activeElement; return [y.selectionStart, y.selectionEnd, y.value.indexOf('\n')]; });
    await p.evaluate(() => document.activeElement.setSelectionRange(0, 0));
    await p.keyboard.press('Meta+Shift+ArrowRight');
    const s1 = await selTa();
    await p.keyboard.press('Meta+Shift+ArrowRight');
    const s2 = await selTa();
    comprobar(s1[0] === 0 && s1[1] > 0 && s1[1] < s1[2], `margen, ⇧⌘→ la primera vez: hasta el final del renglón que se ve: ${J(s1)}`);
    comprobar(s2[0] === 0 && s2[1] === s2[2], `margen, ⇧⌘→ la segunda vez: hasta el final de la línea (el párrafo entero): ${J(s2)}`);
    await p.keyboard.press('Meta+Shift+ArrowLeft');
    const s3 = await selTa();
    comprobar(s3[0] === 0 && s3[1] < s2[1] && s3[1] > 0, `margen, ⇧⌘← vuelve al principio del último renglón: ${J(s3)}`);
    await p.keyboard.press('Meta+Shift+ArrowLeft');
    const s4 = await selTa();
    comprobar(s4[0] === 0 && s4[1] === 0, `margen, ⇧⌘← otra vez, al principio de la línea: ${J(s4)}`);
    await p.evaluate(() => document.activeElement.setSelectionRange(5, 5));
    await p.keyboard.press('Meta+ArrowRight');
    const m1 = await selTa();
    await p.keyboard.press('Meta+ArrowRight');
    const m2 = await selTa();
    comprobar(m1[0] === m1[1] && m1[1] > 5 && m1[1] < m1[2] && m2[0] === m2[1] && m2[1] === m2[2], `margen, ⌘→ dos veces: al renglón y a la línea: ${J([m1, m2])}`);
    await p.keyboard.press('Meta+ArrowLeft');
    await p.keyboard.press('Meta+ArrowLeft');
    const m3 = await selTa();
    comprobar(m3[0] === 0 && m3[1] === 0, `margen, ⌘← dos veces: al principio de la línea: ${J(m3)}`);
    // un % en la nota de la nota al pie: \% en el tema y en el margen, con el cursor detrás
    t0 = await texto();
    await p.evaluate(() => { const y = document.activeElement; const i = y.value.indexOf('NOTA-EN-PIE') + 'NOTA-EN-PIE'.length; y.setSelectionRange(i, i); });
    await p.keyboard.type('%');
    await pausa(60);
    const vm = await p.evaluate(() => { const y = document.activeElement; return [y.value.slice(y.value.indexOf('NOTA-EN-PIE'), y.value.indexOf('NOTA-EN-PIE') + 16), y.selectionStart - y.value.indexOf('NOTA-EN-PIE')]; });
    t = await texto();
    comprobar(t === t0.replace('NOTA-EN-PIE para', 'NOTA-EN-PIE\\% para') && vm[0] === 'NOTA-EN-PIE\\% pa' && vm[1] === 'NOTA-EN-PIE\\%'.length,
      `en el margen, un % dentro de una nota pasa a \\%, en el tema y en el margen, con el cursor detrás: ${J(vm)}`);
    await p.keyboard.press('Meta+z');
    await pausa(60);
    comprobar(await texto() === t0, '⌘Z en el margen lo deshace');
    // y, como referencia, el editor principal hace lo mismo con ⌘→
    const ed = await p.evaluate((a) => {
      const v = window.CM.EditorView.findFromDOM(document.querySelector(`${a} .cm-editor`));
      const tt = v.state.doc.toString();
      const i = tt.indexOf('Línea 7 de la nota');
      return { i, fin: tt.indexOf('\n', i) };
    }, A);
    await verEn('Línea 7 de la nota');
    await p.evaluate(([a, i]) => { const v = window.CM.EditorView.findFromDOM(document.querySelector(`${a} .cm-editor`)); v.focus(); v.dispatch({ selection: { anchor: i } }); }, [A, ed.i]);
    await p.keyboard.press('Meta+Shift+ArrowRight');
    const e1 = await cursor();
    await p.keyboard.press('Meta+Shift+ArrowRight');
    const e2 = await cursor();
    comprobar(e1[1] > ed.i && e1[1] < ed.fin && e2[1] === ed.fin, `el editor principal, igual: ${J([e1, e2, ed])}`);

    // ------------------------------------------------ el margen: un comentario en una nota al pie de una línea no se come su }
    await verEn('Párrafo con nota CORTA.');
    await pausa(250);
    const iCorta = await p.$$eval(`${A} .cm-nota textarea`, (tas) => tas.findIndex((y) => y.value === 'Corta.'));
    comprobar(iCorta >= 0, 'la nota corta está en el margen');
    await p.locator(`${A} .cm-nota textarea`).nth(iCorta).click();
    await p.evaluate(() => { const y = document.activeElement; y.setSelectionRange(y.value.length, y.value.length); });
    await p.keyboard.type(' % COMENTARIO-AL-FINAL');
    await pausa(150);
    t = await texto();
    comprobar(t.includes('nota CORTA.\\footnote{Corta. % COMENTARIO-AL-FINAL\n} DESPUES-DE-LA-CORTA.'), `un comentario al final de una nota al pie de una línea: la } pasa a su línea: ${J(t.slice(t.indexOf('nota CORTA.'), t.indexOf('nota CORTA.') + 70))}`);
    const notasPie = await p.evaluate((a) => window.EditorLatex.buscarNotas(window.CM.EditorView.findFromDOM(document.querySelector(`${a} .cm-editor`)).state.doc.toString()).length, A);
    comprobar(notasPie === (TEMA.match(/\\footnote/g) || []).length, `y siguen las mismas notas al pie: ${notasPie}`);
    await p.keyboard.press('Escape');

    // ------------------------------------------------ «Limpio», un bloque: ⌃C y magenta, % y lo que se ve
    await p.keyboard.press('Meta+1');
    await pausa(500);
    const bloque = p.locator(`${A} .ed-hoja .ed-bloque`).filter({ hasText: 'Párrafo de LIMPIO para escribir.' });
    await bloque.scrollIntoViewIfNeeded();
    await bloque.click();
    await p.waitForSelector(`${A} .ed-editando textarea`);
    const valor = () => p.evaluate((a) => { const y = document.querySelector(`${a} .ed-editando textarea`); return [y.value, y.selectionStart, y.selectionEnd]; }, A);
    await p.evaluate((a) => { const y = document.querySelector(`${a} .ed-editando textarea`); y.setSelectionRange(y.value.indexOf(' para'), y.value.indexOf(' para')); }, A);
    await p.keyboard.press('Control+c');
    await pausa();
    comprobar((await lista() || [])[0] === 'magenta', `en Limpio, ⌃C abre la lista: ${J(await lista())}`);
    await p.keyboard.press('Enter');
    await pausa();
    let v = await valor();
    comprobar(v[0] === 'Párrafo de LIMPIO\\agente{} para escribir.' && v[1] === 'Párrafo de LIMPIO\\agente{'.length && v[2] === v[1], `en Limpio, ⌃C y magenta sin selección: ${J(v)}`);
    await p.keyboard.type('EN-LIMPIO 50% más');
    await p.keyboard.press('Enter');
    await p.keyboard.type('SEGUNDA');
    await pausa();
    v = await valor();
    comprobar(v[0] === 'Párrafo de LIMPIO\\agente{EN-LIMPIO 50\\% más\nSEGUNDA} para escribir.', `en Limpio, el % de dentro pasa a \\% e Intro es un salto de línea: ${J(v)}`);
    await p.keyboard.type(' 7%');
    await p.evaluate((a) => { const y = document.querySelector(`${a} .ed-editando textarea`); y.setSelectionRange(y.value.length, y.value.length); }, A);
    await p.keyboard.type(' 8%');
    await pausa();
    v = await valor();
    comprobar(v[0] === 'Párrafo de LIMPIO\\agente{EN-LIMPIO 50\\% más\nSEGUNDA 7\\%} para escribir. 8%', `en Limpio, fuera de la nota el % se queda: ${J(v)}`);
    for (let k = 0; k < 3; k++) await p.keyboard.press('Backspace');
    await p.evaluate((a) => document.querySelector(`${a} .ed-editando textarea`).select(), A);
    await p.keyboard.press('Control+c');
    await pausa();
    await p.keyboard.press('Enter');
    await pausa();
    v = await valor();
    comprobar(v[0] === '\\agente{Párrafo de LIMPIO\\agente{EN-LIMPIO 50\\% más\nSEGUNDA 7\\%} para escribir.}', `en Limpio, ⌃C y magenta con todo seleccionado: \\agente{…} alrededor: ${J(v)}`);
    const pre = await p.evaluate((a) => [...document.querySelectorAll(`${a} .ed-editando .r-agente`)].map((y) => y.textContent.slice(0, 20)), A);
    comprobar(pre.length === 2, `en Limpio, las notas, en magenta en el bloque abierto: ${J(pre)}`);
    await p.keyboard.press('Escape');
    await pausa(300);
    const tras = await p.evaluate((a) => {
      const b = [...document.querySelectorAll(`${a} .ed-hoja .ed-bloque`)].find((y) => y.textContent.includes('Párrafo de LIMPIO'));
      return b ? { notas: [...b.querySelectorAll('.ed-agente')].map((y) => y.textContent.slice(0, 12)), crudo: /\\agente/.test(b.innerText) } : null;
    }, A);
    comprobar(tras && tras.notas.length === 2 && !tras.crudo, `en Limpio, el bloque terminado: sus dos notas en magenta: ${J(tras)}`);
    await p.screenshot({ path: path.join(salida, 'limpio-bloque-con-notas.png') });

    // ------------------------------------------------ el agente del tema: cuenta las notas; no compilar, por la sin cerrar y la de \textbf
    const ag = `${A} .ag`;
    await p.click(`${A} [data-accion="agente"]`);
    await p.waitForSelector(`${ag}:not([hidden]) .ag-encargo`);
    await p.click(`${ag} .ag-encargo[data-tipo="pasada"]`);
    await p.waitForSelector(`${ag} .ag-viva [data-ag="aprobar"]`, { timeout: 30000 });
    const todas = await leyenda();   // todas van en el primer apartado (el agente no cuenta Introducción ni Conclusión)
    const tus = await p.evaluate((a) => { const h = [...document.querySelectorAll(`${a} .ag-viva h4`)].find((y) => /Tus notas/.test(y.textContent)); return h ? h.textContent : ''; }, ag);
    const textos = await p.$$eval(`${ag} .ag-viva .ag-nota-texto`, (xs) => xs.map((y) => y.textContent));
    comprobar(tus.includes(`· ${todas}`) && textos.some((y) => y.includes('REVISAR-TITULO')), `el agente cuenta las notas: ${J([tus, todas, textos.slice(0, 3)])}`);
    await p.click(`${ag} .ag-viva [data-ag="aprobar"]`);
    await p.waitForSelector(`${ag} [data-ag="compilar"]`, { timeout: 60000 });
    await p.click(`${ag} [data-ag="compilar"]`);
    const aviso = await p.$eval(`${ag} .ag-compilar`, (y) => y.textContent);
    comprobar(/^No se compila: una nota para el agente no se cierra/.test(aviso) && /una nota con párrafos va dentro de \\textbf/.test(aviso), `el aviso de compilar, por la sin cerrar y la de \\textbf: ${J(aviso)}`);
  } catch (e) {
    if (e.message !== 'SOLO_MEDIR') fallos.push(`la prueba se paró: ${e.message}`);
  }
  try {
    // ------------------------------------------------ escribir de corrido en un tema de 1,25 MB
    await p.goto(`${base}#editor?tema=3.A.97`);
    await p.waitForSelector(`${A} .ed-hoja .ed-bloque, ${A} .cm-editor .cm-line`, { timeout: 60000, state: 'attached' });
    if (!(await p.$(`${A} .cm-editor .cm-line`))) await p.keyboard.press('Meta+2');
    await p.waitForSelector(`${A} .cm-editor .cm-line`, { timeout: 30000 });
    await pausa(800);
    const lineas = await p.evaluate((a) => window.CM.EditorView.findFromDOM(document.querySelector(`${a} .cm-editor`)).state.doc.lines, A);
    const medir = async (trozo, letra) => {
      await ponerCursor(trozo);
      await pausa(300);
      const t1 = Date.now();
      for (let k = 0; k < 30; k++) await p.keyboard.type(k % 6 === 5 ? ' ' : letra);
      await p.evaluate(() => new Promise((r) => requestAnimationFrame(() => r())));
      return (Date.now() - t1) / 30;
    };
    const enParrafo = await medir('Párrafo 300 con una fórmula', 'p');
    const enCorta = await medir('Nota para el agente número 301', 'c');
    const enLarga = await medir('Su segundo párrafo 312.', 'l');
    console.log(`Tema grande: ${GRANDE.length} caracteres, ${lineas} líneas. Por tecla (con lo que tarda Playwright en mandarla): en un párrafo ${enParrafo.toFixed(1)} ms, en una nota corta ${enCorta.toFixed(1)} ms, en el segundo párrafo de una larga ${enLarga.toFixed(1)} ms`);
    comprobar(lineas > 9000 && Math.max(enParrafo, enCorta, enLarga) < 60, `escribir en un tema de 1,25 MB no va a tirones: ${[enParrafo, enCorta, enLarga].map((y) => y.toFixed(1)).join(' / ')} ms por tecla`);
    const escrito = await enNota('lllll lllll');
    comprobar(escrito && escrito.nota === 1, `lo escrito en la nota larga sigue en ella: ${J(escrito)}`);
    await verEn('Nota para el agente número 301');
    await pausa(150);
    const corta = await enNota('ccccc ccccc');
    comprobar(corta && corta.nota === 1, `y lo escrito en la corta, también: ${J(corta)}`);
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
