// Prueba de la 0.57.3 en el Editor (main/APP.md §8, «Fórmulas e imágenes en LaTeX»), con la envoltura imitada y un tema inventado
// en una carpeta temporal (nunca el temario): seleccionar ya no cambia el largo de los renglones.
//  - arrastrar sobre un párrafo con fórmulas (de atrás adelante, como en el vídeo del usuario del 23/12 a las 10:29, y al revés)
//    y seleccionarlo con ⇧, ⌘A o un doble clic: las fórmulas que la selección cubre enteras siguen dibujadas, el párrafo no cambia
//    de alto y lo seleccionado (lo que se copia) lleva su LaTeX;
//  - lo de siempre sigue: un clic en una fórmula o llegar a ella con las flechas enseña su LaTeX, y una selección que empieza en
//    ella (su ancla) o que tiene dentro su otro extremo, también.
// Uso: node main/app/pruebas/ver_seleccion.js [carpeta de salida]   (Chromium si no hay WebKit)
'use strict';
const path = require('path');
const fs = require('fs');
const os = require('os');
const { crear } = require('./servidor');

const RELLENO = 'Texto de relleno para que el párrafo ocupe varias líneas de pantalla en el editor de LaTeX y se note si cambia de alto.';
const TEMA = `\\documentclass{article}
\\title{Tema de prueba de la selección}
\\begin{document}
\\section{Introducción}
PÁRRAFO-A: depende únicamente de la distancia entre $p^{a}$ y $p^{w}$: quien más gana es el país cuya valoración interior se aparta más, y un país cuyo precio de autarquía coincidiera con el mundial no ganaría nada en absoluto, pero no empeoraría. ${RELLENO} ${RELLENO}

OTRO párrafo sin fórmulas. ${RELLENO}

PÁRRAFO-B con una de bloque:
\\[ U = x^{\\alpha} y^{1-\\alpha} \\]
y sigue FINAL-B.

\\section{Conclusión}
FINAL.
\\end{document}
`;

const imitarEnvoltura = () => {
  const D = { t: null, h: 'h0', n: 0, log: [] };
  window.__disco = D;
  window.webkit = { messageHandlers: { tcee: { postMessage(m) {
    const contestar = (r) => setTimeout(() => window.Nativo.respuesta({ ...r, id: m.id }), 5);
    switch (m.op) {
      case 'temaAbrir':
        fetch(`/datos/${m.ruta}`, { cache: 'no-store' }).then((r) => r.text()).then((t) => {
          if (D.t == null) D.t = t;
          contestar({ ok: true, texto: D.t, huella: D.h, completo: true });
        });
        break;
      case 'temaGuardar': D.t = m.texto; D.h = `h${++D.n}`; contestar({ ok: true, escrito: true, cambiado: false, huella: D.h, metodo: 'intercambio' }); break;
      case 'temaCerrar': contestar({ ok: true }); break;
      case 'editorAnotar': D.log.push(m.texto); contestar({ ok: true }); break;
      default: contestar({ ok: false, codigo: 'op', error: `La app no sabe hacer «${m.op}».` });
    }
  } } } };
};

(async () => {
  const salida = process.argv[2] || '/tmp/app-seleccion';
  fs.mkdirSync(salida, { recursive: true });
  const raiz = fs.mkdtempSync(path.join(os.tmpdir(), 'tcee-seleccion-'));
  fs.symlinkSync(path.resolve(__dirname, '..', '..'), path.join(raiz, 'main'));
  for (const [e, p] of [['3', 'A'], ['3', 'B'], ['4', 'A'], ['4', 'B']]) fs.mkdirSync(path.join(raiz, `temario/Ejercicio-${e}/Parte-${p}`), { recursive: true });
  fs.mkdirSync(path.join(raiz, 'temario/Ejercicio-3/Parte-A/3.A.98'));
  fs.writeFileSync(path.join(raiz, 'temario/Ejercicio-3/Parte-A/3.A.98/main.tex'), TEMA);

  const pw = require('playwright');
  let navegador;
  try { navegador = await pw.webkit.launch(); } catch { navegador = await pw.chromium.launch(); }
  const servidor = crear(raiz).listen(0);
  const base = `http://localhost:${servidor.address().port}/app/index.html`;
  const errores = [];
  const fallos = [];
  const comprobar = (cond, texto) => { if (!cond) fallos.push(texto); };
  const A = '.ed.activa';

  const ctx = await navegador.newContext({ viewport: { width: 1100, height: 860 }, deviceScaleFactor: 1 });
  await ctx.addInitScript(() => { try { localStorage.setItem('tcee.menuOculto', 'true'); } catch { /* sin almacenamiento */ } });
  await ctx.addInitScript(imitarEnvoltura);
  const p = await ctx.newPage();
  p.on('console', (m) => { if (m.type() === 'error') errores.push(m.text()); });
  p.on('pageerror', (e) => errores.push(e.message));

  /** El renglón del fichero que contiene `marca`: su alto en pantalla, cuántas fórmulas dibujadas lleva y si se ve su LaTeX */
  const renglon = (marca) => p.evaluate(([a, marca]) => {
    const l = [...document.querySelectorAll(`${a} .cm-line`)].find((x) => x.textContent.includes(marca));
    if (!l) return null;
    return { alto: Math.round(l.getBoundingClientRect().height), dibujadas: l.querySelectorAll('.cm-mates').length, fuente: /\$p\^\{a\}\$|\\alpha/.test(l.textContent) };
  }, [A, marca]);
  /** Lo seleccionado y lo que se copiaría */
  const seleccion = () => p.evaluate((a) => {
    const v = window.CM.EditorView.findFromDOM(document.querySelector(`${a} .cm-editor`));
    const s = v.state.selection.main;
    return { from: s.from, to: s.to, anchor: s.anchor, head: s.head, texto: v.state.sliceDoc(s.from, s.to) };
  }, A);
  /** Posición en el documento de un trozo de texto (con desplazamiento) y sus coordenadas en pantalla */
  const pos = (trozo, mas = 0) => p.evaluate(([a, trozo, mas]) => {
    const v = window.CM.EditorView.findFromDOM(document.querySelector(`${a} .cm-editor`));
    return v.state.doc.toString().indexOf(trozo) + mas;
  }, [A, trozo, mas]);
  const punto = (n) => p.evaluate(([a, n]) => {
    const v = window.CM.EditorView.findFromDOM(document.querySelector(`${a} .cm-editor`));
    const c = v.coordsAtPos(n);
    return c ? { x: c.left, y: (c.top + c.bottom) / 2 } : null;
  }, [A, n]);
  const poner = (anchor, head) => p.evaluate(([a, anchor, head]) => {
    const v = window.CM.EditorView.findFromDOM(document.querySelector(`${a} .cm-editor`));
    v.focus();
    v.dispatch({ selection: { anchor, head: head == null ? anchor : head } });
  }, [A, anchor, head]);
  const pausa = (ms = 120) => p.waitForTimeout(ms);

  try {
    await p.goto(`${base}#editor?tema=3.A.98`);
    await p.waitForSelector(`${A} .ed-hoja .ed-bloque`, { timeout: 30000, state: 'attached' });
    await p.keyboard.press('Meta+2');
    await p.waitForSelector(`${A} .cm-editor .cm-line`, { timeout: 15000 });
    await pausa(400);
    const otro = await pos('OTRO párrafo');
    await poner(otro + 3);   // el cursor lejos de las fórmulas
    await pausa();

    const r0 = await renglon('PÁRRAFO-A');
    comprobar(r0 && r0.dibujadas === 2 && !r0.fuente, `al empezar, las dos fórmulas del párrafo, dibujadas: ${JSON.stringify(r0)}`);

    // ------------------------------------------------ arrastrar de atrás adelante (como en el vídeo) y al revés
    const iniA = await pos('PÁRRAFO-A');
    const finA = await pos('pero no empeoraría.', 'pero no empeoraría.'.length);
    for (const [desde, hasta, nombre] of [[finA, iniA, 'de atrás adelante'], [iniA, finA, 'de delante atrás']]) {
      await poner(otro + 3);
      await pausa();
      const a = await punto(desde);
      const b = await punto(hasta);
      await p.mouse.move(a.x + 1, a.y);
      await p.mouse.down();
      const altos = [];
      for (let k = 1; k <= 8; k++) {
        await p.mouse.move(a.x + (b.x - a.x) * k / 8 + 1, a.y + (b.y - a.y) * k / 8, { steps: 2 });
        await pausa(40);
        altos.push(await renglon('PÁRRAFO-A'));
      }
      await p.mouse.up();
      await pausa();
      const r = await renglon('PÁRRAFO-A');
      const s = await seleccion();
      comprobar(altos.every((x) => x && x.alto === r0.alto && x.dibujadas === 2 && !x.fuente),
        `arrastrando ${nombre}, el párrafo no cambia de alto y las fórmulas siguen dibujadas: ${JSON.stringify(altos.map((x) => x && [x.alto, x.dibujadas, x.fuente]))} (al empezar, ${r0.alto})`);
      comprobar(r && r.alto === r0.alto && r.dibujadas === 2 && !r.fuente, `al soltar (${nombre}), igual: ${JSON.stringify(r)}`);
      comprobar(s.texto.includes('$p^{a}$ y $p^{w}$') && s.to - s.from > 200, `lo seleccionado ${nombre} lleva el LaTeX de las fórmulas (${s.from}–${s.to})`);
      if (nombre === 'de atrás adelante') await p.screenshot({ path: path.join(salida, 'arrastre-atras-adelante.png') });
    }

    // ------------------------------------------------ ⇧ desde fuera, ⌘A y doble clic: igual
    await poner(iniA);
    await p.keyboard.press('Shift+End');
    await pausa();
    let r = await renglon('PÁRRAFO-A');
    comprobar(r.alto === r0.alto && r.dibujadas === 2 && !r.fuente, `⇧Fin sobre el párrafo: las fórmulas, dibujadas (${JSON.stringify(r)})`);
    await p.keyboard.press('Meta+a');
    await pausa();
    r = await renglon('PÁRRAFO-A');
    const rb = await renglon('FINAL-B');
    comprobar(r.dibujadas === 2 && !r.fuente && r.alto === r0.alto, `⌘A: las del párrafo, dibujadas (${JSON.stringify(r)})`);
    const bloque = await p.evaluate((a) => [...document.querySelectorAll(`${a} .cm-line`)].some((l) => /\\\[ U = x\^/.test(l.textContent)), A);
    comprobar(!bloque, `⌘A: la de bloque, dibujada (renglón de después: ${JSON.stringify(rb)})`);
    const palabra = await punto(await pos('distancia', 3));
    await p.mouse.dblclick(palabra.x, palabra.y);
    await pausa();
    r = await renglon('PÁRRAFO-A');
    const sd = await seleccion();
    comprobar(sd.texto === 'distancia' && r.dibujadas === 2 && !r.fuente, `doble clic en una palabra: la palabra y las fórmulas dibujadas (${JSON.stringify(sd.texto)}, ${JSON.stringify(r)})`);

    // ------------------------------------------------ lo de siempre: un clic en la fórmula o las flechas enseñan su LaTeX
    await poner(otro + 3);
    await pausa();
    await p.click(`${A} .cm-line:has-text("PÁRRAFO-A") .cm-mates >> nth=0`);
    await pausa();
    r = await renglon('PÁRRAFO-A');
    comprobar(r.fuente && r.dibujadas === 1, `un clic en la primera fórmula enseña su LaTeX (${JSON.stringify(r)})`);
    const f1 = await pos('$p^{a}$');
    await poner(f1 - 3);
    await p.keyboard.press('ArrowRight');
    await p.keyboard.press('ArrowRight');
    await p.keyboard.press('ArrowRight');
    await pausa();
    r = await renglon('PÁRRAFO-A');
    comprobar(r.fuente && r.dibujadas === 1, `llegar a la fórmula con → enseña su LaTeX (${JSON.stringify(r)})`);
    // con ⇧ desde su borde: el ancla la toca y sigue a la vista mientras se alarga hacia atrás
    await p.keyboard.press('Shift+ArrowLeft');
    await p.keyboard.press('Shift+ArrowLeft');
    await pausa();
    r = await renglon('PÁRRAFO-A');
    comprobar(r.fuente, `con ⇧ desde el borde de la fórmula, sigue a la vista (${JSON.stringify(r)})`);
    // una selección dentro de su LaTeX: a la vista
    await poner(f1 + 1, f1 + 4);
    await pausa();
    r = await renglon('PÁRRAFO-A');
    comprobar(r.fuente, `una selección dentro de su LaTeX la deja a la vista (${JSON.stringify(r)})`);
    // y lejos, otra vez dibujada y el párrafo como al principio
    await poner(otro + 3);
    await pausa();
    r = await renglon('PÁRRAFO-A');
    comprobar(r.dibujadas === 2 && !r.fuente && r.alto === r0.alto, `con el cursor lejos, como al empezar (${JSON.stringify(r)})`);
  } catch (e) {
    fallos.push(`la prueba se paró: ${e.message}`);
  }
  if (errores.length) fallos.push(`errores en la página: ${errores.slice(0, 5).join(' | ')}`);
  await navegador.close();
  servidor.close();
  if (fallos.length) { console.log(`FALLA (${fallos.length}):\n- ${fallos.join('\n- ')}`); process.exit(1); }
  console.log('Todo bien.');
})();
