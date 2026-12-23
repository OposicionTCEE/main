// Prueba de la 0.57.2 (main/APP.md §6, «⌫ no cambia de sección»), con la envoltura imitada y un tema inventado en una carpeta
// temporal (nunca el temario). WKWebView, en el Mac, vuelve a la dirección anterior con ⌫ (⇧⌫, a la siguiente) si la página no
// usa la tecla; Chromium ya no lo hace, así que aquí se imita: un último escuchador hace lo de WebKit con lo que nadie paró.
//  - ⌫ y ⇧⌫ fuera de un campo de texto (la portada, la Mesa sin marca elegida, un botón, una casilla, un campo de solo lectura):
//    parados, y la sección no cambia; una línea en el registro, como mucho cada 5 s, solo con la tecla y la sección;
//  - ⌫ en un campo de texto, en un área de texto y en el editor de LaTeX: borra, como siempre, y no deja nada en el registro;
//  - ⌘⌫ no se toca.
// Uso: node main/app/pruebas/ver_atras.js [carpeta de salida]   (Chromium si no hay WebKit)
'use strict';
const path = require('path');
const fs = require('fs');
const os = require('os');
const { crear } = require('./servidor');

const TEMA = `\\documentclass{article}
\\title{Tema de prueba de la tecla de borrar}
\\begin{document}
\\section{Introducción}
PRIMERA línea del tema, para borrar desde el final.

\\section{Conclusión}
FINAL.
\\end{document}
`;

// la envoltura imitada: el disco de mentira y las órdenes del Editor; lo demás (la Mesa) contesta que no sabe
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
      case 'temaGuardar':
        D.t = m.texto;
        D.h = `h${++D.n}`;
        contestar({ ok: true, escrito: true, cambiado: false, huella: D.h, metodo: 'intercambio' });
        break;
      case 'temaCerrar': contestar({ ok: true }); break;
      case 'editorAnotar': D.log.push(m.texto); contestar({ ok: true }); break;
      default: contestar({ ok: false, codigo: 'op', error: `La app no sabe hacer «${m.op}».` });
    }
  } } } };
};

// lo que haría WebKit con ⌫ que nadie para (EventHandler::defaultBackspaceEventHandler): atrás, o adelante con ⇧; se pone el
// último, después de app.js, y apunta cada ⌫ (si llegó parada y dónde estaba)
const imitarWebKit = () => {
  window.__teclas = [];
  const escribe = (t) => !!t && (t.isContentEditable || ((t.tagName === 'TEXTAREA'
    || (t.tagName === 'INPUT' && !/^(button|checkbox|color|file|hidden|image|radio|range|reset|submit)$/i.test(t.type || 'text'))) && !t.readOnly));
  window.addEventListener('keydown', (e) => {
    if (e.key !== 'Backspace') return;
    window.__teclas.push({ parada: e.defaultPrevented, en: e.target && e.target.tagName, hash: location.hash });
    if (e.defaultPrevented || e.metaKey || e.ctrlKey || e.altKey || escribe(e.target)) return;
    if (e.shiftKey) history.forward(); else history.back();
  });
};

(async () => {
  const salida = process.argv[2] || '/tmp/app-atras';
  fs.mkdirSync(salida, { recursive: true });
  const raiz = fs.mkdtempSync(path.join(os.tmpdir(), 'tcee-atras-'));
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
  p.on('console', (m) => { if (m.type() === 'error' && !/La app no sabe hacer/.test(m.text())) errores.push(m.text()); });
  p.on('pageerror', (e) => errores.push(e.message));

  const registro = () => p.evaluate(() => window.__disco.log.filter((t) => /⌫/.test(t)));
  const teclas = () => p.evaluate(() => window.__teclas.slice());
  const ultima = async () => { const t = await teclas(); return t[t.length - 1] || {}; };
  const hash = () => p.evaluate(() => location.hash);
  const pulsar = async (k) => { await p.keyboard.press(k); await p.waitForTimeout(150); };
  /** Un campo puesto aposta en la página (fuera de las pantallas), con el foco */
  const campo = (html) => p.evaluate((h) => {
    const d = document.createElement('div');
    d.innerHTML = h;
    const el = d.firstElementChild;
    el.id = 'campo-prueba';
    el.style.cssText = 'position:fixed;left:10px;bottom:10px;z-index:99999';
    document.getElementById('campo-prueba')?.remove();
    document.body.appendChild(el);
    el.focus();
    return document.activeElement === el;
  }, html);
  const quitarCampo = () => p.evaluate(() => { document.getElementById('campo-prueba')?.remove(); document.activeElement && document.activeElement.blur && document.activeElement.blur(); });

  try {
    // ------------------------------------------------ el Editor (la dirección de antes) y, encima, la portada
    await p.goto(`${base}#editor?tema=3.A.98`);
    await p.waitForSelector(`${A} .ed-hoja .ed-bloque`, { timeout: 30000, state: 'attached' });
    await p.evaluate(imitarWebKit);
    await p.evaluate(() => { location.hash = '#temas'; });
    await p.waitForTimeout(400);
    await quitarCampo();

    // ⌫ en la portada, sin campo: parado, sigue en la portada, una línea en el registro
    await pulsar('Backspace');
    let u = await ultima();
    comprobar(u.parada === true, `⌫ en la portada llega parado a WebKit (${JSON.stringify(u)})`);
    comprobar((await hash()) === '#temas', `⌫ en la portada no vuelve al Editor (dirección ${await hash()})`);
    let r = await registro();
    comprobar(r.length === 1 && /^⌫ fuera de un campo de texto, en Temas: no cambia de sección$/.test(r[0]), `una línea en el registro: ${JSON.stringify(r)}`);

    // ⇧⌫ enseguida: parado también, y sin otra línea (como mucho una cada 5 s)
    await pulsar('Shift+Backspace');
    u = await ultima();
    comprobar(u.parada === true && (await hash()) === '#temas', `⇧⌫ llega parado y no va adelante (${JSON.stringify(u)}, ${await hash()})`);
    comprobar((await registro()).length === 1, `una sola línea en 5 s: ${JSON.stringify(await registro())}`);

    // un botón y una casilla con el foco: ⌫ parado; un campo de solo lectura, también
    for (const [html, nombre] of [['<button>Botón</button>', 'un botón'], ['<input type="checkbox">', 'una casilla'], ['<input type="text" value="fijo" readonly>', 'un campo de solo lectura']]) {
      comprobar(await campo(html), `${nombre} tiene el foco`);
      await pulsar('Backspace');
      u = await ultima();
      comprobar(u.parada === true && (await hash()) === '#temas', `⌫ con el foco en ${nombre}: parado y en la portada (${JSON.stringify(u)}, ${await hash()})`);
    }

    // un campo de texto y un área de texto: ⌫ borra, como siempre (no se para)
    for (const [html, nombre] of [['<input type="text">', 'un campo de texto'], ['<input type="search">', 'un buscador'], ['<textarea></textarea>', 'un área de texto']]) {
      comprobar(await campo(html), `${nombre} tiene el foco`);
      await p.keyboard.type('abc');
      await pulsar('Backspace');
      const valor = await p.evaluate(() => document.getElementById('campo-prueba').value);
      u = await ultima();
      comprobar(valor === 'ab', `⌫ en ${nombre} borra la última letra («${valor}»)`);
      comprobar(u.parada === false, `⌫ en ${nombre} no se para (${JSON.stringify(u)})`);
    }
    await quitarCampo();

    // ⌘⌫ no es cosa de esto (WebKit tampoco hace nada con él)
    const antes = (await teclas()).length;
    await pulsar('Meta+Backspace');
    const t = await teclas();
    comprobar(t.length === antes + 1 && t[t.length - 1].parada === false, `⌘⌫ no se para (${JSON.stringify(t[t.length - 1])})`);

    // ------------------------------------------------ el editor de LaTeX: ⌫ borra y no deja nada en el registro
    await p.waitForTimeout(5100);   // pasado el plazo de 5 s: si se anotara algo, saldría
    await p.evaluate(() => { location.hash = '#editor?tema=3.A.98'; });
    await p.waitForSelector(`${A} .ed-hoja .ed-bloque`, { timeout: 15000, state: 'attached' });
    await p.keyboard.press('Meta+2');
    await p.waitForSelector(`${A} .cm-editor .cm-line`, { timeout: 15000 });
    await p.waitForTimeout(300);
    const linea = p.locator(`${A} .cm-line`, { hasText: 'PRIMERA línea' });
    await linea.click();
    await p.keyboard.press('End');
    const largo = () => p.evaluate((a) => window.CM.EditorView.findFromDOM(document.querySelector(`${a} .cm-editor`)).state.doc.length, A);
    const l0 = await largo();
    const nlog = (await registro()).length;
    await pulsar('Backspace');
    comprobar((await largo()) === l0 - 1, `⌫ en el editor de LaTeX borra una letra (${l0} → ${await largo()})`);
    comprobar((await hash()).startsWith('#editor'), `⌫ en el editor de LaTeX no cambia de sección (${await hash()})`);
    comprobar((await registro()).length === nlog, `⌫ en el editor de LaTeX no deja nada en el registro: ${JSON.stringify(await registro())}`);
    await p.keyboard.press('Meta+z');
    await p.keyboard.press('Control+z');

    // ------------------------------------------------ la Mesa, sin marca elegida: parado y sin volver al Editor
    await p.evaluate(() => { location.hash = '#mesa'; });
    await p.waitForTimeout(600);
    await quitarCampo();
    await pulsar('Backspace');
    u = await ultima();
    comprobar(u.parada === true, `⌫ en la Mesa sin marca elegida llega parado (${JSON.stringify(u)})`);
    comprobar((await hash()) === '#mesa', `⌫ en la Mesa no vuelve al Editor (dirección ${await hash()})`);
    r = await registro();
    comprobar(r.length === nlog + 1 && r[r.length - 1] === '⌫ fuera de un campo de texto, en Mesa: no cambia de sección', `la línea de la Mesa: ${JSON.stringify(r)}`);
    await p.screenshot({ path: path.join(salida, 'mesa-tras-borrar.png') });

    // el registro: solo la tecla y la sección
    comprobar(!r.some((x) => /PRIMERA|FINAL|Introducción/.test(x)), 'el registro no lleva texto del tema');
  } catch (e) {
    fallos.push(`la prueba se paró: ${e.message}`);
  }
  if (errores.length) fallos.push(`errores en la página: ${errores.slice(0, 5).join(' | ')}`);
  await navegador.close();
  servidor.close();
  if (fallos.length) { console.log(`FALLA (${fallos.length}):\n- ${fallos.join('\n- ')}`); process.exit(1); }
  console.log('Todo bien.');
})();
