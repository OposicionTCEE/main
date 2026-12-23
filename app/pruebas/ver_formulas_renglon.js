// Prueba de la 0.58.2 en el Editor (main/APP.md §8, «Fórmulas e imágenes en LaTeX»), con la envoltura imitada y un tema inventado
// en una carpeta temporal (nunca el temario). El usuario, 23/12/2026 a las 12:42, con un vídeo (la app en el Mac, modo LaTeX): al
// borrar texto delante de una fórmula de un párrafo con varias, el resto del renglón se corría a la izquierda pero alguna fórmula
// se seguía pintando en su sitio viejo, con su hueco nuevo en blanco, hasta pulsar en ella [Probable: WebKit no pone al día la
// capa de los elementos con position:relative que se mueven dentro de un renglón, y el .base de KaTeX lo es; el dibujo de la
// fórmula se reutilizaba]. Desde la 0.58.2, cuando cambia un renglón (su texto, o una de sus fórmulas pasa a su LaTeX o vuelve),
// sus fórmulas se dibujan de nuevo; las de los demás renglones se reutilizan, como antes. En la nube no hay WebKit: se comprueba
// que los nodos de las fórmulas de ese renglón son nuevos y los de los demás, los mismos, y lo que tarda una tecla.
// Uso: node main/app/pruebas/ver_formulas_renglon.js [carpeta de salida]   (Chromium si no hay WebKit)
'use strict';
const path = require('path');
const fs = require('fs');
const os = require('os');
const { crear } = require('./servidor');

const RELLENO = 'Texto de relleno inventado para que el párrafo ocupe varios renglones de pantalla en el editor de LaTeX.';
const TEMA = `\\documentclass{article}
\\title{Tema de prueba de las fórmulas de un renglón}
\\begin{document}
\\section{Introducción}
RENGLON-A: la solución eficiente $E_1$ (E1) es la que maximiza el bienestar, y cada unidad de fondos públicos cuesta $1+\\lambda$, donde $\\lambda$ es el coste sombra de los fondos, con $x^2$ y $y_t$ al final. ${RELLENO}

RENGLON-B con otras fórmulas $a+b$ y $c_d$ que no se tocan. ${RELLENO}

\\[ U = x^{\\alpha} y^{1-\\alpha} \\]
RENGLON-C tras la de bloque, con $z$.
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
  const salida = process.argv[2] || '/tmp/app-formulas-renglon';
  fs.mkdirSync(salida, { recursive: true });
  const raiz = fs.mkdtempSync(path.join(os.tmpdir(), 'tcee-formulas-'));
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
  let bien = 0;
  const comprobar = (cond, texto) => { if (!cond) fallos.push(texto); else bien++; };
  const A = '.ed.activa';

  const ctx = await navegador.newContext({ viewport: { width: 1400, height: 900 }, deviceScaleFactor: 1, reducedMotion: 'reduce' });
  await ctx.addInitScript(() => {
    try { localStorage.setItem('tcee.menuOculto', 'true'); } catch { /* sin almacenamiento */ }
    Object.defineProperty(Navigator.prototype, 'platform', { get: () => 'MacIntel' });
  });
  await ctx.addInitScript(imitarEnvoltura);
  const p = await ctx.newPage();
  p.on('console', (m) => { if (m.type() === 'error' && !/404/.test(m.text())) errores.push(m.text()); });
  p.on('pageerror', (e) => errores.push(e.message));

  /** Marca cada fórmula dibujada (su nodo) con un número, para saber después si es el mismo nodo o uno nuevo */
  const marcar = () => p.evaluate((a) => {
    let n = 0;
    for (const el of document.querySelectorAll(`${a} .cm-content .cm-mates`)) el.__marca = ++n;
    return n;
  }, A);
  /** Las fórmulas dibujadas de cada renglón: cuántas, cuántas son nodos de antes y cuántas nuevas */
  const estado = () => p.evaluate((a) => {
    const r = {};
    for (const el of document.querySelectorAll(`${a} .cm-content .cm-mates`)) {
      const l = el.closest('.cm-line');
      const m = /RENGLON-([ABC])/.exec(l ? l.textContent : '');
      const k = m ? m[1] : el.closest('.cm-line') && el.classList.contains('cm-mates-bloque') ? 'bloque' : '?';
      r[k] = r[k] || { total: 0, viejas: 0, nuevas: 0 };
      r[k].total++;
      if (el.__marca) r[k].viejas++; else r[k].nuevas++;
    }
    return r;
  }, A);
  const despacho = (cambio) => p.evaluate(([a, c]) => {
    const v = window.CM.EditorView.findFromDOM(document.querySelector(`${a} .cm-editor`));
    const t = v.state.doc.toString();
    const i = t.indexOf(c.trozo) + (c.mas || 0);
    const spec = c.borrar ? { changes: { from: i, to: i + c.borrar }, userEvent: 'delete.selection' } : { selection: { anchor: i } };
    v.dispatch(spec);
    return new Promise((ok) => requestAnimationFrame(() => requestAnimationFrame(() => ok())));
  }, [A, cambio]);

  try {
    await p.goto(`${base}#editor?tema=3.A.98`);
    await p.waitForSelector(`${A} .ed-hoja .ed-bloque`, { timeout: 30000, state: 'attached' });
    await p.keyboard.press('Meta+2');
    await p.waitForSelector(`${A} .cm-editor .cm-line`, { timeout: 15000 });
    await p.waitForTimeout(400);
    let e = await estado();
    comprobar(e.A && e.A.total === 5 && e.B && e.B.total === 2 && e.C && e.C.total === 1, `al abrir, las fórmulas dibujadas de cada renglón: ${JSON.stringify(e)}`);

    // 1. borrar texto delante de una fórmula (lo del vídeo: « (E1)» con la selección): las del renglón, nuevas; las demás, las mismas
    await marcar();
    await despacho({ trozo: ' (E1)', borrar: 5 });
    e = await estado();
    comprobar(e.A && e.A.total === 5 && e.A.viejas === 0, `al borrar delante de una fórmula, las de su renglón se dibujan de nuevo: ${JSON.stringify(e.A)}`);
    comprobar(e.B && e.B.nuevas === 0 && e.C && e.C.nuevas === 0 && e.bloque && e.bloque.nuevas === 0, `y las de los demás renglones siguen siendo las mismas: ${JSON.stringify(e)}`);

    // 2. una fórmula del renglón pasa a su LaTeX (el cursor dentro): las demás del renglón, nuevas
    await marcar();
    await despacho({ trozo: '$1+\\lambda$', mas: 2 });
    e = await estado();
    comprobar(e.A && e.A.total === 4 && e.A.viejas === 0, `al pasar una fórmula a su LaTeX, las demás de su renglón se dibujan de nuevo: ${JSON.stringify(e.A)}`);
    comprobar(e.B && e.B.nuevas === 0 && e.C && e.C.nuevas === 0, `y las de los demás renglones siguen siendo las mismas: ${JSON.stringify(e)}`);

    // 3. y vuelve a dibujarse (el cursor, a otro renglón): las del renglón, nuevas; las del renglón del cursor, que no cambian, las mismas
    await marcar();
    await despacho({ trozo: 'que no se tocan.' });
    e = await estado();
    comprobar(e.A && e.A.total === 5 && e.A.viejas === 0, `al volver a dibujarse, las de su renglón, de nuevo: ${JSON.stringify(e.A)}`);
    comprobar(e.B && e.B.nuevas === 0 && e.C && e.C.nuevas === 0, `y las de los demás, las mismas (también las del renglón donde está ahora el cursor): ${JSON.stringify(e)}`);

    // 4. escribir en otro renglón no rehace las del renglón con fórmulas
    await marcar();
    await despacho({ trozo: 'FINAL.' });
    await p.keyboard.type('xyz');
    await p.waitForTimeout(100);
    e = await estado();
    comprobar(e.A && e.A.nuevas === 0 && e.B && e.B.nuevas === 0, `escribir en un renglón sin fórmulas no rehace las de los demás: ${JSON.stringify(e)}`);

    // 5. la de bloque: al pasar a su LaTeX, con el dibujo debajo, y al volver
    await marcar();
    await despacho({ trozo: 'U = x^', mas: 2 });
    e = await estado();
    const vista = await p.$$eval(`${A} .cm-content .cm-mates-vista`, (els) => els.length);
    comprobar(vista === 1 && e.A && e.A.nuevas === 0, `la de bloque, con su LaTeX y el dibujo debajo, sin tocar las de otros renglones: ${JSON.stringify([vista, e])}`);

    // 6. lo que tarda una tecla en el renglón con fórmulas (dentro de la página: el cambio y el dibujo)
    await despacho({ trozo: 'al final.', mas: 'al final.'.length });
    const tiempos = await p.evaluate(async (a) => {
      const v = window.CM.EditorView.findFromDOM(document.querySelector(`${a} .cm-editor`));
      const r = [];
      for (let k = 0; k < 40; k++) {
        const t0 = performance.now();
        const h = v.state.selection.main.head;
        v.dispatch({ changes: { from: h, insert: 'x' }, selection: { anchor: h + 1 }, userEvent: 'input.type' });
        void v.contentDOM.offsetHeight;
        r.push(performance.now() - t0);
        await new Promise((ok) => requestAnimationFrame(() => ok()));
      }
      r.sort((x, y) => x - y);
      return { mediana: +r[20].toFixed(2), p90: +r[36].toFixed(2) };
    }, A);
    console.log(`Una tecla en el renglón con cinco fórmulas: mediana ${tiempos.mediana} ms, p90 ${tiempos.p90} ms`);
    comprobar(tiempos.mediana < 16, `escribir en el renglón con fórmulas no va a tirones: ${JSON.stringify(tiempos)}`);
    const t = await p.evaluate((a) => window.CM.EditorView.findFromDOM(document.querySelector(`${a} .cm-editor`)).state.doc.toString(), A);
    comprobar(t.includes('eficiente $E_1$ es la que') && t.includes('al final.xxxxxxxxxx'), 'el texto queda como se ha escrito');
    await p.screenshot({ path: path.join(salida, 'formulas-renglon.png') });
  } catch (err) {
    fallos.push(`la prueba se paró: ${err.message}`);
  }
  if (errores.length) fallos.push(`errores en la página: ${errores.slice(0, 5).join(' | ')}`);
  await navegador.close();
  servidor.close();
  console.log(`Comprobaciones que pasan: ${bien}`);
  if (fallos.length) { console.log(`FALLA (${fallos.length}):\n- ${fallos.join('\n- ')}`); process.exit(1); }
  console.log('Todo bien.');
})();
