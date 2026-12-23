// Prueba de la 0.57.6 en el Editor (main/APP.md §8, «Notas al pie»; ESCRITURA.md), con la envoltura imitada y un tema inventado en
// una carpeta temporal (nunca el temario):
//  - en LaTeX, \fo (o \foot…) y luego Intro o Tab escriben la nota al pie como las demás (\footnote{% ⏎ <sangría> ⏎ }), como en
//    VS Code, y el cursor salta a su texto en el margen: lo que se escribe entra en la nota nueva y las de detrás no cambian (sus
//    números sí, porque van una más); Esc vuelve al texto, detrás de la nota;
//  - sin margen (ventana estrecha), el cursor queda dentro de la nota, en su sitio;
//  - el número de la nota que se escribe se sigue viendo: el recuadro, con su aro, no lo tapa (tampoco con tres cifras).
// Uso: node main/app/pruebas/ver_notapie.js [carpeta de salida]   (Chromium si no hay WebKit)
'use strict';
const path = require('path');
const fs = require('fs');
const os = require('os');
const { crear } = require('./servidor');

const TEMA = `\\documentclass{article}
\\title{Tema de prueba de las notas al pie}
\\begin{document}
\\section{Introducción}
Primer párrafo con su nota.\\footnote{%
    NOTA-UNO del tema.
}

Párrafo del MEDIO.

Último párrafo, también con nota.\\footnote{%
    NOTA-DOS del tema.
}

    Párrafo SANGRADO.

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
  const salida = process.argv[2] || '/tmp/app-notapie';
  fs.mkdirSync(salida, { recursive: true });
  const raiz = fs.mkdtempSync(path.join(os.tmpdir(), 'tcee-notapie-'));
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

  const ctx = await navegador.newContext({ viewport: { width: 1360, height: 860 }, deviceScaleFactor: 1 });
  await ctx.addInitScript(() => { try { localStorage.setItem('tcee.menuOculto', 'true'); } catch { /* sin almacenamiento */ } });
  await ctx.addInitScript(imitarEnvoltura);
  const p = await ctx.newPage();
  p.on('console', (m) => { if (m.type() === 'error') errores.push(m.text()); });
  p.on('pageerror', (e) => errores.push(e.message));

  const texto = () => p.evaluate((a) => window.CM.EditorView.findFromDOM(document.querySelector(`${a} .cm-editor`)).state.doc.toString(), A);
  const cursorDetras = (trozo) => p.evaluate(([a, trozo]) => {
    const v = window.CM.EditorView.findFromDOM(document.querySelector(`${a} .cm-editor`));
    const k = v.state.doc.toString().indexOf(trozo) + trozo.length;
    v.focus();
    v.dispatch({ selection: { anchor: k } });
  }, [A, trozo]);
  /** Dónde está el foco: en el editor (con la posición del cursor) o en el texto de una nota del margen (su número) */
  const foco = () => p.evaluate((a) => {
    const ae = document.activeElement;
    const nota = ae && ae.closest && ae.closest('.cm-nota');
    if (nota) return { en: 'margen', num: nota.querySelector('.cm-nota-num').textContent, valor: ae.value };
    const v = window.CM.EditorView.findFromDOM(document.querySelector(`${a} .cm-editor`));
    return { en: v.hasFocus ? 'editor' : (ae ? ae.tagName : 'nada'), head: v.state.selection.main.head };
  }, A);
  /** El número de la nota que tiene el foco y su recuadro: ¿se tapan? (con el aro de 5 px al escribir) */
  const numeroTapado = (cifras) => p.evaluate((c) => {
    const nota = document.activeElement && document.activeElement.closest('.cm-nota');
    if (!nota) return null;
    const num = nota.querySelector('.cm-nota-num');
    const antes = num.textContent;
    if (c) num.textContent = c;
    const n = num.getBoundingClientRect();
    const f = nota.querySelector('.cm-nota-fuente').getBoundingClientRect();
    num.textContent = antes;
    return { derechaNumero: Math.round(n.right * 10) / 10, izquierdaRecuadro: Math.round((f.left - 5) * 10) / 10, tapado: n.right > f.left - 5 };
  }, cifras);
  const lista = () => p.evaluate(() => { const l = document.querySelector('.esc-sug'); return l && !l.hidden ? [...l.querySelectorAll('.esc-sug-etiqueta')].map((x) => x.textContent) : []; });

  try {
    await p.goto(`${base}#editor?tema=3.A.98`);
    await p.waitForSelector(`${A} .ed-hoja .ed-bloque`, { timeout: 30000, state: 'attached' });
    await p.keyboard.press('Meta+2');
    await p.waitForSelector(`${A} .cm-editor .cm-line`, { timeout: 15000 });
    await p.waitForTimeout(400);
    comprobar((await p.$$(`${A} .cm-nota`)).length === 2, `al empezar, dos notas en el margen (${(await p.$$(`${A} .cm-nota`)).length})`);

    // ------------------------------------------------ \fo e Intro: la nota, en varias líneas, y el cursor en su texto, en el margen
    await cursorDetras('Párrafo del MEDIO.');
    await p.keyboard.type('\\fo');
    await p.waitForTimeout(150);
    comprobar(JSON.stringify(await lista()) === JSON.stringify(['\\footnote']), `\\fo sugiere \\footnote: ${JSON.stringify(await lista())}`);
    await p.keyboard.press('Enter');
    await p.waitForTimeout(300);
    let t = await texto();
    comprobar(t.includes('Párrafo del MEDIO.\\footnote{%\n    \n}\n'), `Intro escribe la nota como las demás: ${JSON.stringify(t.slice(t.indexOf('MEDIO.'), t.indexOf('MEDIO.') + 30))}`);
    let f = await foco();
    comprobar(f.en === 'margen' && f.num === '2' && f.valor === '', `el cursor salta a su texto en el margen (la nota 2): ${JSON.stringify(f)}`);
    let tapa = await numeroTapado();
    comprobar(tapa && !tapa.tapado, `al escribir en ella, su número se ve: ${JSON.stringify(tapa)}`);
    tapa = await numeroTapado('110');
    comprobar(tapa && !tapa.tapado, `también con tres cifras: ${JSON.stringify(tapa)}`);
    await p.screenshot({ path: path.join(salida, 'nota-nueva-en-el-margen.png') });
    await p.keyboard.type('TEXTO-NUEVO de la nota');
    await p.waitForTimeout(200);
    t = await texto();
    comprobar(t.includes('MEDIO.\\footnote{%\n    TEXTO-NUEVO de la nota\n}'), 'lo escrito entra en la nota nueva, en su renglón');
    comprobar(t.includes('nota.\\footnote{%\n    NOTA-DOS del tema.\n}') && t.includes('su nota.\\footnote{%\n    NOTA-UNO del tema.\n}'), 'las otras notas no cambian');
    const nums = await p.$$eval(`${A} .cm-nota`, (els) => els.map((e) => [e.querySelector('.cm-nota-num').textContent, e.querySelector('textarea').value]).sort());
    comprobar(JSON.stringify(nums) === JSON.stringify([['1', 'NOTA-UNO del tema.'], ['2', 'TEXTO-NUEVO de la nota'], ['3', 'NOTA-DOS del tema.']]), `en el margen, cada una con su número: ${JSON.stringify(nums)}`);
    await p.keyboard.press('Escape');
    await p.waitForTimeout(150);
    f = await foco();
    t = await texto();
    const detras = t.indexOf('TEXTO-NUEVO de la nota\n}') + 'TEXTO-NUEVO de la nota\n}'.length;
    comprobar(f.en === 'editor' && f.head === detras, `Esc vuelve al texto, detrás de la nota: ${JSON.stringify(f)} (esperado ${detras})`);

    // ------------------------------------------------ \foot y Tab, en un renglón con sangría: igual, con la sangría del renglón
    await cursorDetras('Párrafo SANGRADO.');
    await p.keyboard.type('\\foot');
    await p.waitForTimeout(150);
    await p.keyboard.press('Tab');
    await p.waitForTimeout(300);
    t = await texto();
    comprobar(t.includes('    Párrafo SANGRADO.\\footnote{%\n        \n    }'), `Tab también, con la sangría del renglón: ${JSON.stringify(t.slice(t.indexOf('SANGRADO.'), t.indexOf('SANGRADO.') + 32))}`);
    f = await foco();
    comprobar(f.en === 'margen' && f.num === '4', `y al margen, a la nota 4: ${JSON.stringify(f)}`);
    await p.keyboard.press('Escape');

    // ------------------------------------------------ sin margen: el cursor, dentro de la nota, en su sitio
    await p.setViewportSize({ width: 900, height: 860 });
    await p.waitForTimeout(500);
    comprobar((await p.$$(`${A} .cm-nota`)).length === 0, 'con la ventana estrecha no hay margen');
    await cursorDetras('FINAL.');
    await p.keyboard.type('\\fo');
    await p.waitForTimeout(150);
    await p.keyboard.press('Enter');
    await p.waitForTimeout(200);
    t = await texto();
    f = await foco();
    const dentro = t.indexOf('FINAL.\\footnote{%\n    ') + 'FINAL.\\footnote{%\n    '.length;
    comprobar(f.en === 'editor' && f.head === dentro, `sin margen, el cursor queda dentro de la nota: ${JSON.stringify(f)} (esperado ${dentro})`);
    await p.keyboard.type('EN SU SITIO');
    t = await texto();
    comprobar(t.includes('FINAL.\\footnote{%\n    EN SU SITIO\n}'), 'y lo escrito entra en ella');
  } catch (e) {
    fallos.push(`la prueba se paró: ${e.message}`);
  }
  if (errores.length) fallos.push(`errores en la página: ${errores.slice(0, 5).join(' | ')}`);
  await navegador.close();
  servidor.close();
  if (fallos.length) { console.log(`FALLA (${fallos.length}):\n- ${fallos.join('\n- ')}`); process.exit(1); }
  console.log('Todo bien.');
})();
