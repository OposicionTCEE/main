// Atajos de teclado (js/comandos.js y js/atajos.js; main/APP.md §19, 7/12/2026), con una envoltura imitada en la página que apunta
// lo que se le manda con la op «menuAtajos» (la 0.7) o, para la app anterior, contesta que no la sabe hacer. Comprueba:
//   - Al abrir, el menú de la app recibe los atajos de fábrica (⌘, ⌥S ⌘R); ⌃⇧Tab abre el carrusel hacia atrás.
//   - Ajustes › General: Cuentas vinculadas, Atajos de teclado y Acerca de; en la fila de atajos, cuántos hay y «Ver y editar…»,
//     sin ningún atajo a la vista.
//   - La ventana encima de Ajustes (lo de debajo, inerte): el buscador con el foco y solo los atajos establecidos (General, Editor,
//     Al escribir), sin ⌘B ni ⌘I; una acción de botón que sale sola del código («Nueva clase») y su atajo nuevo; un choque (⌘P para
//     el resaltado) con «Sustituir» y «Cancelar»; una del Mac (⌘Q) y un símbolo (⌥2) que no valen; el resaltado con ⌃⌥H; el menú
//     lateral con ⌃⌥M (y el menú de la app lo recibe); el carrusel con ⌃⌥J; buscar pulsando ⌘P; Esc limpia la búsqueda y después
//     cierra la ventana, y Ajustes cuenta los cambiados.
//   - Usarlos: ⌥S ya no pliega el menú y ⌃⌥M sí (su botón lo dice); el carrusel con ⌃⌥J (manteniendo ⌃⌥, J pasa a la siguiente y al
//     soltar va a la elegida); ⌃⌥N abre «Nueva clase» en Idiomas; en el editor, ⌃⌥H resalta y ⌃H ya no, y la hoja ⌥⌘K enseña ⌃⌥H.
//   - Al recargar, vuelven los de fábrica (son de prueba) y se le mandan otra vez al menú de la app.
//   - Con la app anterior a la 0.7: los del menú quedan fijos (desactivados, con la nota) y no se pueden quitar a otra acción.
// Uso: node main/app/pruebas/ver_atajos.js <carpeta TCEE> <carpeta de salida> [tema]
'use strict';
const path = require('path');
const fs = require('fs');
const { crear } = require('./servidor');

const imitarEnvoltura = ({ viejo }) => {
  window.__menu = [];
  window.webkit = { messageHandlers: { tcee: { postMessage(m) {
    const contestar = (r) => setTimeout(() => window.Nativo.respuesta({ ...r, id: m.id }), 5);
    if (m.op === 'menuAtajos' && !viejo) { window.__menu.push(m.menu); contestar({ ok: true, hechos: 3 }); return; }
    contestar({ ok: false, codigo: 'op', error: `La app no sabe hacer «${m.op}».` });
  } } } };
};

const errores = [], fallos = [];
(async () => {
  const [raiz, salida = '/tmp/app-atajos', tema = '3.B.15'] = process.argv.slice(2);
  if (!raiz) { console.error('Uso: node ver_atajos.js <carpeta TCEE> <carpeta de salida> [tema]'); process.exit(1); }
  fs.mkdirSync(salida, { recursive: true });
  const pw = require('playwright');
  let navegador, motor = 'webkit';
  try { navegador = await pw.webkit.launch(); } catch { motor = 'chromium'; navegador = await pw.chromium.launch(); }
  const servidor = crear(raiz).listen(0);
  const base = `http://localhost:${servidor.address().port}/app/index.html`;
  const comprobar = (cond, texto) => { if (!cond) fallos.push(texto); else console.log(`  ✓ ${texto.split(':')[0]}`); };

  const nuevo = async (esquema, viejo) => {
    const ctx = await navegador.newContext({ viewport: { width: 1440, height: 900 }, colorScheme: esquema, deviceScaleFactor: 2, reducedMotion: 'reduce' });
    await ctx.addInitScript(imitarEnvoltura, { viejo });
    await ctx.addInitScript(() => {
      Object.defineProperty(Navigator.prototype, 'platform', { get: () => 'MacIntel' });   // como en el Mac: para CodeMirror, «Mod» es ⌘
      try { localStorage.setItem('tcee.menuOculto', 'false'); localStorage.setItem('tcee.usadas', JSON.stringify(['temas', 'cante', 'test'])); } catch { /* */ }
    });
    const p = await ctx.newPage();
    p.on('console', (m) => { if (m.type() === 'error' && !/404|Failed to load resource/.test(m.text())) errores.push(`${esquema}: ${m.text()}`); });
    p.on('pageerror', (e) => errores.push(`${esquema}: ${e.message} ${String(e.stack || '').split('\n').slice(1, 3).map((x) => x.trim()).join(' ← ')}`));
    return { ctx, p };
  };
  const texto = (p, sel) => p.evaluate((s) => [...document.querySelectorAll(s)].map((x) => x.textContent.replace(/\s+/g, ' ').trim()).join(' | '), sel);
  const fila = (id) => `.at-fila[data-id="${id}"]`;
  /** Pulsa el atajo de una fila (o «Añadir atajo») y luego la combinación; espera a que la fila deje de esperar */
  const grabar = async (p, id, combinacion) => {
    await p.click(`${fila(id)} .at-combo`);
    await p.waitForSelector(`${fila(id)} .at-combo.grabando`);
    await p.keyboard.press(combinacion);
    await p.waitForFunction((s) => !document.querySelector(`${s} .at-combo.grabando`), fila(id));
  };
  const buscar = async (p, q, id) => { await p.fill('.at-buscar', q); await p.waitForSelector(fila(id)); };

  for (const esquema of ['light', 'dark']) {
    const { ctx, p } = await nuevo(esquema, false);
    const foto = (nombre) => p.screenshot({ path: path.join(salida, `${nombre}${esquema === 'dark' ? '-oscuro' : ''}.png`) });
    await p.goto(`${base}#temas`);
    await p.waitForSelector('#lateral a[data-seccion]', { timeout: 60000 });
    await p.waitForFunction(() => window.__menu.length >= 1, null, { timeout: 15000 });
    if (esquema === 'light') {
      const m0 = await p.evaluate(() => window.__menu[0]);
      comprobar(m0.ajustes.tecla === ',' && m0.ajustes.mods.join() === 'meta' && m0.menuLateral.tecla === 's' && m0.menuLateral.mods.join() === 'alt'
        && m0.recargar.tecla === 'r' && m0.recargar.mods.join() === 'meta', `al abrir, el menú de la app recibe los de fábrica: ${JSON.stringify(m0)}`);
    }

    if (esquema === 'light') {
      // el carrusel de fábrica, también hacia atrás: ⌃⇧Tab elige la última de la lista
      await p.keyboard.down('Control');
      await p.keyboard.press('Shift+Tab');
      await p.waitForTimeout(220);
      const atras = await p.evaluate(() => (document.querySelector('.carrusel-elem.elegido') || {}).textContent || '');
      await p.keyboard.press('Escape');
      await p.keyboard.up('Control');
      comprobar(/Relaciones/.test(atras) && await p.evaluate(() => location.hash === '#temas'), `⌃⇧Tab abre el carrusel hacia atrás y Esc lo cierra sin cambiar: ${atras}`);
    }

    // ---------------------------------------------------------------- Ajustes › General: la fila, sin ningún atajo a la vista
    await p.keyboard.press('Meta+Comma');
    await p.waitForSelector('.aj-general [data-atajos="ver"]');
    const gen = await p.evaluate(() => ({
      apartados: [...document.querySelectorAll('.aj-general .aj-titulo')].map((x) => x.textContent),
      fila: document.querySelector('[data-atajos="ver"]').closest('.aj-fila').textContent.replace(/\s+/g, ' ').trim(),
      teclas: document.querySelectorAll('.aj-general kbd, .aj-general .at-combo').length,
    }));
    comprobar(gen.apartados.join() === 'Cuentas vinculadas,Atajos de teclado,Acerca de' && /\d+ establecidos/.test(gen.fila) && gen.teclas === 0,
      `General: la fila de atajos debajo de Cuentas vinculadas, sin ningún atajo a la vista: ${JSON.stringify(gen)}`);
    await foto('atajos-general');

    // ---------------------------------------------------------------- la ventana encima de Ajustes
    await p.click('[data-atajos="ver"]');
    await p.waitForSelector('.aj-encima .at-buscar');
    await p.waitForTimeout(150);
    const v0 = await p.evaluate(() => ({
      foco: document.activeElement.classList.contains('at-buscar'),
      grupos: [...document.querySelectorAll('.at-grupo')].map((x) => x.textContent),
      combos: [...document.querySelectorAll('.at-fila .at-combo')].map((x) => x.textContent),
      inerte: document.querySelector('.aj-fondo').inert,
    }));
    comprobar(v0.foco && v0.grupos.join() === 'General,Editor,Al escribir,Mesa' && ['⌃Tab', '⌥S', '⌘,', '⌘R', '⌘P', '⌃H', '⌃C', '⌥⌘U'].every((k) => v0.combos.includes(k))
      && !v0.combos.includes('⌘B') && !v0.combos.includes('⌘I') && v0.inerte, `la ventana: el buscador con el foco y solo los atajos establecidos: ${JSON.stringify(v0)}`);
    await foto('atajos-ventana');
    if (esquema === 'dark') { await ctx.close(); continue; }

    // una acción de botón, que sale sola del código de las pantallas, y su atajo
    await buscar(p, 'nueva clase', 'boton:idiomas:[data-a=\\"claseNueva\\"]');
    const r1 = await texto(p, fila('boton:idiomas:[data-a=\\"claseNueva\\"]'));
    comprobar(/Nueva clase/.test(r1) && /Idiomas/.test(r1) && /botón/.test(r1) && /Añadir atajo/.test(r1), `«nueva clase»: la acción del botón, sin atajo: ${r1}`);
    await p.click(`${fila('boton:idiomas:[data-a=\\"claseNueva\\"]')} .at-combo`);
    await p.waitForSelector('.at-combo.grabando');
    await foto('atajos-grabando');
    await p.keyboard.press('Control+Alt+KeyN');
    await p.waitForFunction(() => !document.querySelector('.at-combo.grabando'));
    comprobar(/⌃⌥N/.test(await texto(p, fila('boton:idiomas:[data-a=\\"claseNueva\\"]'))), '«Nueva clase» con ⌃⌥N');

    // un choque: ⌘P para el resaltado (ya es «Abrir un tema», en el editor: se pisan)
    await buscar(p, 'resaltado', 'escritura.resaltado');
    await grabar(p, 'escritura.resaltado', 'Meta+KeyP');
    await p.waitForSelector(`${fila('escritura.resaltado')} [data-at="sustituir"]`);
    const choque = await texto(p, `${fila('escritura.resaltado')} .at-msg`);
    await foto('atajos-choque');
    comprobar(/⌘P ya es «Abrir un tema» \(Editor\)/.test(choque) && /Sustituir/.test(choque), `un choque pregunta antes: ${choque}`);
    await p.click('[data-at="noSustituir"]');
    // del Mac y un símbolo: no valen
    await grabar(p, 'escritura.resaltado', 'Meta+KeyQ');
    const mac = await texto(p, `${fila('escritura.resaltado')} .at-msg`);
    await grabar(p, 'escritura.resaltado', 'Alt+Digit2');
    const simbolo = await texto(p, `${fila('escritura.resaltado')} .at-msg`);
    comprobar(/⌘Q es del Mac/.test(mac) && /símbolo/.test(simbolo), `⌘Q y ⌥2 no valen: ${mac} | ${simbolo}`);
    await grabar(p, 'escritura.resaltado', 'Control+Alt+KeyH');
    comprobar(/⌃⌥H/.test(await texto(p, `${fila('escritura.resaltado')} .at-combo`)) && /cambiado, de prueba/.test(await texto(p, fila('escritura.resaltado'))),
      'el resaltado con ⌃⌥H, cambiado de prueba');
    // el menú lateral (también en el menú de la app) y el carrusel
    await buscar(p, 'menú lateral', 'app.menuLateral');
    await grabar(p, 'app.menuLateral', 'Control+Alt+KeyM');
    await p.waitForFunction(() => window.__menu.some((m) => m.menuLateral && m.menuLateral.tecla === 'm'));
    const mm = await p.evaluate(() => window.__menu[window.__menu.length - 1]);
    comprobar(mm.menuLateral.mods.join() === 'ctrl,alt' && mm.ajustes.tecla === ',', `el menú de la app recibe ⌃⌥M: ${JSON.stringify(mm)}`);
    await buscar(p, 'carrusel', 'app.carrusel');
    await grabar(p, 'app.carrusel', 'Control+Alt+KeyJ');
    // buscar pulsando la combinación
    await p.fill('.at-buscar', '');
    await p.click('[data-at="porTeclas"]');
    await p.keyboard.press('Meta+KeyP');
    await p.waitForSelector(fila('editor.abrirTema'));
    // ⌘P: «Abrir un tema» en el editor y «Buscar en el documento» en la Mesa (sitios distintos: no se pisan)
    comprobar(/⌘P/.test(await texto(p, '.at-grupo')) && (await p.$$('.at-fila')).length === 2 && !!(await p.$(fila('mesa.buscar'))), 'buscar pulsando ⌘P: «Abrir un tema» y «Buscar en el documento»');
    // Esc: primero la búsqueda (vuelve la lista, ahora con Idiomas); después, la ventana; Ajustes sigue y cuenta los cambiados
    await p.keyboard.press('Escape');
    await p.waitForSelector(fila('boton:idiomas:[data-a=\\"claseNueva\\"]'));
    const grupos = await texto(p, '.at-grupo');
    await foto('atajos-cambiados');
    await p.keyboard.press('Escape');
    await p.waitForSelector('.aj-encima', { state: 'detached' });
    const filaGen = await texto(p, '[data-atajos="ver"]');
    const ayuda = await p.evaluate(() => document.querySelector('[data-atajos="ver"]').closest('.aj-fila').textContent.replace(/\s+/g, ' '));
    comprobar(/Idiomas/.test(grupos) && /4 cambiados, de prueba/.test(ayuda) && await p.evaluate(() => !!document.querySelector('.aj-fondo') && !document.querySelector('.aj-fondo').inert),
      `Esc limpia la búsqueda y luego cierra la ventana; Ajustes cuenta los cambiados: ${grupos} · ${ayuda} · ${filaGen}`);
    await p.keyboard.press('Escape');
    await p.waitForSelector('.aj-fondo', { state: 'detached' });

    // ---------------------------------------------------------------- usarlos
    const oculto = () => p.evaluate(() => document.body.classList.contains('menu-oculto'));
    const antes = await oculto();
    await p.keyboard.press('Alt+KeyS');
    const conAltS = await oculto();
    await p.keyboard.press('Control+Alt+KeyM');
    const conNuevo = await oculto();
    const titulo = await p.evaluate(() => document.getElementById('hamburguesa').title);
    await p.keyboard.press('Control+Alt+KeyM');
    comprobar(conAltS === antes && conNuevo !== antes && /⌃⌥M/.test(titulo), `⌥S ya no pliega el menú y ⌃⌥M sí: ${JSON.stringify({ antes, conAltS, conNuevo, titulo })}`);
    // el carrusel con ⌃⌥J: manteniendo ⌃⌥, cada J pasa a la siguiente; al soltar, va a la elegida (la tercera más usada: test)
    await p.keyboard.down('Control');
    await p.keyboard.down('Alt');
    await p.keyboard.press('KeyJ');
    await p.waitForTimeout(220);
    const carr = await p.evaluate(() => ({ visible: !document.querySelector('.carrusel').hidden, elegida: (document.querySelector('.carrusel-elem.elegido') || {}).textContent }));
    await foto('atajos-carrusel');
    await p.keyboard.press('KeyJ');
    await p.keyboard.up('Alt');
    await p.keyboard.up('Control');
    await p.waitForFunction(() => location.hash.startsWith('#test'), null, { timeout: 5000 }).catch(() => {});
    const tras = await p.evaluate(() => location.hash);
    comprobar(carr.visible && /Cante/.test(carr.elegida || '') && tras.startsWith('#test'), `el carrusel con ⌃⌥J: ${JSON.stringify({ ...carr, tras })}`);
    // Idiomas › Clases: ⌃⌥N pulsa «Nueva clase»
    await p.goto(`${base}#idiomas?l=fr&vista=clases`);
    await p.waitForSelector('[data-a="claseNueva"]', { timeout: 60000 });
    await p.keyboard.press('Control+Alt+KeyN');
    await p.waitForSelector('.idi-dlg [data-k="titulo"]', { timeout: 5000 }).catch(() => {});
    comprobar(!!(await p.$('.idi-dlg [data-k="titulo"]')), '⌃⌥N abre «Nueva clase» en Idiomas');
    await p.keyboard.press('Escape');
    // el editor: ⌃⌥H resalta; ⌃H ya no; la hoja ⌥⌘K enseña ⌃⌥H
    await p.goto(`${base}#editor?tema=${tema}`);
    await p.waitForSelector('.ed.activa .ed-hoja .ed-bloque', { timeout: 60000, state: 'attached' });
    await p.evaluate(() => window.Escritura.listo);
    await p.keyboard.press('Meta+2');
    await p.waitForSelector('.ed.activa .cm-editor .cm-line', { timeout: 15000 });
    const elegir = (desde, hasta) => p.evaluate(([a, b]) => {
      const v = window.CM.EditorView.findFromDOM(document.querySelector('.ed.activa .cm-editor'));
      const n = v.state.doc.length;
      if (a === 0) v.dispatch({ changes: { from: n, insert: '\n%% ATAJOS uno dos\n' } });
      const t = v.state.doc.toString();
      const k = t.lastIndexOf('%% ATAJOS ') + 10;
      v.dispatch({ selection: { anchor: k + a, head: k + b } });
      v.focus();
    }, [desde, hasta]);
    const cola = () => p.evaluate(() => { const t = window.CM.EditorView.findFromDOM(document.querySelector('.ed.activa .cm-editor')).state.doc.toString(); return t.slice(t.lastIndexOf('%% ATAJOS')); });
    await elegir(0, 3);
    await p.keyboard.press('Control+Alt+KeyH');
    await p.waitForTimeout(100);
    const t1 = await cola();
    const k = t1.indexOf('dos') - 10;
    await elegir(k, k + 3);
    await p.keyboard.press('Control+KeyH');
    await p.waitForTimeout(100);
    const t2 = await cola();
    comprobar(/\\hl\{uno\}/.test(t1) && !/\\hl\{dos\}/.test(t2), `en el editor, ⌃⌥H resalta y ⌃H ya no: ${JSON.stringify([t1, t2])}`);
    await p.keyboard.press('Meta+Alt+KeyK');
    await p.waitForSelector('.esc-atajos');
    const hoja = await texto(p, '.esc-atajo');
    comprobar(/⌃⌥H\s*Resaltado amarillo/.test(hoja) && /Ajustes › General › Atajos de teclado/.test(await texto(p, '.esc-atajos-nota')), `la hoja ⌥⌘K enseña ⌃⌥H: ${hoja.slice(0, 160)}`);
    await foto('atajos-hoja');
    await p.keyboard.press('Escape');

    // ---------------------------------------------------------------- al recargar, los de fábrica (de prueba)
    await p.goto(`${base}#temas`);
    await p.reload();
    await p.waitForSelector('#lateral a[data-seccion]', { timeout: 60000 });
    await p.waitForFunction(() => window.__menu.length >= 1, null, { timeout: 15000 });
    const m1 = await p.evaluate(() => window.__menu[0]);
    const a0 = await oculto();
    await p.keyboard.press('Alt+KeyS');
    const a1 = await oculto();
    await p.keyboard.press('Alt+KeyS');
    comprobar(m1.menuLateral.tecla === 's' && a1 !== a0, `al recargar vuelven los de fábrica (también en el menú de la app): ${JSON.stringify({ m1, a0, a1 })}`);
    await ctx.close();
  }

  // ---------------------------------------------------------------- la app anterior a la 0.7: los del menú, fijos
  {
    const { ctx, p } = await nuevo('light', true);
    await p.goto(`${base}#temas`);
    await p.waitForSelector('#lateral a[data-seccion]', { timeout: 60000 });
    await p.waitForTimeout(300);
    await p.keyboard.press('Meta+Comma');
    await p.waitForSelector('[data-atajos="ver"]');
    await p.click('[data-atajos="ver"]');
    await p.waitForSelector('.aj-encima .at-buscar');
    const v = await p.evaluate(() => ({
      menu: ['app.ajustes', 'app.menuLateral', 'app.recargar'].map((id) => !!(document.querySelector(`.at-fila[data-id="${id}"] .at-combo`) || {}).disabled),
      nota: document.querySelector('.at-pie-nota').textContent,
    }));
    await buscar(p, 'ir a cante', 'app.ir.cante');
    await grabar(p, 'app.ir.cante', 'Meta+Comma');
    const msg = await texto(p, `${fila('app.ir.cante')} .at-msg`);
    await p.screenshot({ path: path.join(salida, 'atajos-app-anterior.png') });
    comprobar(v.menu.every(Boolean) && /0\.7/.test(v.nota) && /menú de la app/.test(msg),
      `con la app anterior a la 0.7, los del menú quedan fijos: ${JSON.stringify({ ...v, msg })}`);
    await ctx.close();
  }

  await navegador.close();
  servidor.close();
  if (errores.length) console.log(`Errores en la consola:\n  ${[...new Set(errores)].join('\n  ')}`);
  if (fallos.length) console.log(`Comprobaciones que fallan:\n  ${fallos.join('\n  ')}`);
  console.log(`Motor: ${motor}. Capturas en ${salida}`);
  process.exit(errores.length || fallos.length ? 1 : 0);
})().catch((e) => {
  console.error(e);
  if (fallos.length) console.log(`Comprobaciones que fallan:\n  ${fallos.join('\n  ')}`);
  if (errores.length) console.log(`Errores en la consola:\n  ${[...new Set(errores)].join('\n  ')}`);
  process.exit(1);
});
