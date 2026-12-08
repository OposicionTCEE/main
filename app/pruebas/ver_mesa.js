// Prueba de la Mesa (main/APP.md §21) con la envoltura imitada: el PDF no se ve (lo dibuja la envoltura de verdad), pero sí todo lo
// que la página le pide: abrir, el marco del hueco, buscar, moverse, copiar, ocultarse al salir o con algo encima.
// Uso: node main/app/pruebas/ver_mesa.js <carpeta TCEE> <carpeta de salida> [tema con PDF compilado]
'use strict';
const path = require('path');
const fs = require('fs');
const { crear } = require('./servidor');

// la envoltura imitada: anota lo que se le pide y contesta como TCEE.swift (clase MesaMac)
const imitarEnvoltura = () => {
  window.__mesa = [];
  let n = 0;
  let hallado = 0;
  const INDICE = [
    { titulo: 'Introducción', nivel: 0, pagina: 1 },
    { titulo: 'El canal del tipo de interés', nivel: 0, pagina: 3 },
    { titulo: 'Efectos sobre la inversión', nivel: 1, pagina: 4 },
    { titulo: 'El canal del crédito', nivel: 0, pagina: 7 },
    { titulo: 'Conclusión', nivel: 0, pagina: 11 },
  ];
  window.webkit = { messageHandlers: { tcee: { postMessage(m) {
    window.__mesa.push(JSON.parse(JSON.stringify(m)));
    const contestar = (r) => setTimeout(() => window.Nativo.respuesta({ ...r, id: m.id }), 5);
    switch (m.op) {
      case 'mesaAbrir': {
        n += 1;
        const ruta = m.ruta || `/Users/prueba/TCEE/${m.datos}`;
        const titulo = ruta.split('/').pop().replace(/\.pdf$/i, '');
        contestar({ ok: true, doc: n, ruta, titulo, paginas: 12, indice: INDICE });
        return;
      }
      case 'mesaMostrar': contestar({ ok: true, pagina: 1, paginas: 12 }); return;
      case 'mesaBuscar': hallado = 0; contestar({ ok: true, n: /canal/i.test(m.texto || '') ? 3 : 0, i: /canal/i.test(m.texto || '') ? 0 : -1 }); return;
      case 'mesaSiguiente': hallado = (hallado + (m.paso || 1) + 3) % 3; contestar({ ok: true, n: 3, i: hallado }); return;
      case 'mesaElegir': contestar({ ok: true, rutas: ['/Users/prueba/Bibliografía/The Channels of Monetary Transmission (MISHKIN).pdf'] }); return;
      case 'mesaCopiar': contestar({ ok: true, n: 42 }); return;
      case 'mesaMarco': case 'mesaIr': case 'mesaDesplazar': case 'mesaZoom': case 'mesaCerrar': case 'mesaReiniciar':
        contestar({ ok: true }); return;
      default: contestar({ ok: false, codigo: 'op', error: `La app no sabe hacer «${m.op}».` });
    }
  } } } };
};

const errores = [], fallos = [];
(async () => {
  const [raiz, salida = '/tmp/app-mesa', tema = '3.B.15'] = process.argv.slice(2);
  if (!raiz) { console.error('Uso: node ver_mesa.js <carpeta TCEE> <carpeta de salida> [tema]'); process.exit(1); }
  fs.mkdirSync(salida, { recursive: true });
  const pw = require('playwright');
  let navegador, motor = 'webkit';
  try { navegador = await pw.webkit.launch(); } catch { motor = 'chromium'; navegador = await pw.chromium.launch(); }
  const servidor = crear(raiz).listen(0);
  const base = `http://localhost:${servidor.address().port}/app/index.html`;
  const comprobar = (cond, texto) => { if (!cond) fallos.push(texto); else console.log(`  ✓ ${texto.split(':')[0]}`); };
  const ops = (p, op) => p.evaluate((o) => window.__mesa.filter((m) => !o || m.op === o), op);
  const ultimo = async (p, op) => { const xs = await ops(p, op); return xs[xs.length - 1] || null; };
  const espera = (p, ms = 120) => p.waitForTimeout(ms);

  for (const esquema of ['light', 'dark']) {
    console.log(`— ${esquema}`);
    const ctx = await navegador.newContext({ viewport: { width: 1440, height: 900 }, colorScheme: esquema, deviceScaleFactor: 2, reducedMotion: 'reduce' });
    await ctx.addInitScript(imitarEnvoltura);
    await ctx.addInitScript(() => {
      Object.defineProperty(Navigator.prototype, 'platform', { get: () => 'MacIntel' });
      try { localStorage.setItem('tcee.menuOculto', 'false'); } catch { /* */ }
    });
    const p = await ctx.newPage();
    p.on('console', (m) => { if (m.type() === 'error' && !/404|Failed to load resource/.test(m.text())) errores.push(`${esquema}: ${m.text()}`); });
    p.on('pageerror', (e) => errores.push(`${esquema}: ${e.message} ${String(e.stack || '').split('\n').slice(1, 3).map((x) => x.trim()).join(' ← ')}`));

    await p.goto(`${base}#mesa`);
    await p.waitForSelector('.mesa-vacia');
    comprobar(await p.isVisible('.lateral a[data-seccion="mesa"]'), 'la Mesa está en el menú');
    comprobar((await ops(p, 'mesaReiniciar')).length === 1, 'al cargar, la envoltura olvida los documentos de antes');
    comprobar(/Arrastra aquí un PDF/.test(await p.textContent('.mesa-vacia')), 'vacía: dice cómo abrir un documento');
    comprobar(!(await p.$('.mesa-barra')) && !(await p.$('[data-panel]')) && !(await p.$('.mesa-buscar')), 'vacía: sin índice, miniaturas ni buscador');
    comprobar(await p.isVisible('.mesa-mas'), 'vacía: el + para una pestaña nueva');
    await espera(p);
    let m = await ultimo(p, 'mesaMarco');
    comprobar(m && m.activa === true && m.visible === false, `vacía: la vista nativa recibe lo que se suelta pero no enseña PDF: ${JSON.stringify(m)}`);
    if (esquema === 'light') await p.screenshot({ path: path.join(salida, `vacia-${esquema}.png`) });

    // Abrir… → panel del Mac → se abre el elegido
    await p.click('[data-mesa="abrir"]');
    await p.waitForSelector('.mesa-pestana.activa');
    comprobar((await ops(p, 'mesaElegir')).length === 1, 'Abrir… pide el panel de abrir del Mac');
    const abierto = await ultimo(p, 'mesaAbrir');
    comprobar(abierto && /MISHKIN/.test(abierto.ruta || ''), 'abre la ruta elegida');
    comprobar(/MISHKIN/.test(await p.textContent('.mesa-pestana.activa .mesa-p-titulo')), 'la pestaña lleva el nombre del fichero');
    comprobar((await p.inputValue('.mesa-pagina input')) === '1' && /12/.test(await p.textContent('.mesa-pagina')), 'página 1 de 12');
    comprobar((await p.$$('.mesa-ind')).length === 5, 'el índice del PDF, a la izquierda');
    await espera(p);
    m = await ultimo(p, 'mesaMarco');
    const hueco = await p.evaluate(() => { const r = document.querySelector('.mesa-hueco').getBoundingClientRect(); return { x: Math.round(r.left), y: Math.round(r.top), ancho: Math.round(r.width), alto: Math.round(r.height) }; });
    comprobar(m && m.visible && m.activa && m.x === hueco.x && m.y === hueco.y && m.ancho === hueco.ancho && m.alto === hueco.alto,
      `el marco es el del hueco: ${JSON.stringify(m)} / ${JSON.stringify(hueco)}`);
    await p.screenshot({ path: path.join(salida, `abierto-${esquema}.png`) });

    // la página a la vista (evento de la envoltura) y el índice
    await p.evaluate(() => window.PantallaMesa.evento({ tipo: 'pagina', doc: 1, pagina: 5, paginas: 12 }));
    comprobar((await p.inputValue('.mesa-pagina input')) === '5', 'la página a la vista llega de la envoltura');
    comprobar(/Efectos sobre la inversión/.test(await p.textContent('.mesa-ind[aria-current="true"]')), 'el índice marca la entrada de esa página');
    await p.click('.mesa-ind >> text=El canal del crédito');
    await espera(p);
    comprobar((await ultimo(p, 'mesaIr')).pagina === 7, 'un clic en el índice va a su página');
    await p.fill('.mesa-pagina input', '9');
    await p.press('.mesa-pagina input', 'Enter');
    await espera(p);
    comprobar((await ultimo(p, 'mesaIr')).pagina === 9, 'escribir la página y ↩ va a ella');

    // miniaturas: el índice se va y la vista nativa pone sus miniaturas; el hueco crece hacia la izquierda
    await p.click('[data-panel="miniaturas"]');
    await espera(p);
    m = await ultimo(p, 'mesaMarco');
    comprobar(m.miniaturas === true && !(await p.$('.mesa-indice')) && m.x < hueco.x, `Miniaturas: sin índice web y con miniaturas nativas: ${JSON.stringify(m)}`);
    await p.click('[data-panel="miniaturas"]');
    await espera(p);
    comprobar((await ultimo(p, 'mesaMarco')).miniaturas === false, 'otra vez Miniaturas: las quita');
    await p.click('[data-panel="indice"]');

    // ⌘P busca; ↩ siguiente; ⇧↩ anterior; Esc borra
    await p.evaluate(() => { if (document.activeElement) document.activeElement.blur(); });
    await p.keyboard.press('Meta+p');
    comprobar(await p.evaluate(() => document.activeElement && document.activeElement.matches('.mesa-buscar input')), '⌘P lleva al buscador');
    await p.keyboard.type('canal');
    await p.waitForFunction(() => /1 de 3/.test(document.querySelector('.mesa-cuenta').textContent));
    comprobar((await ultimo(p, 'mesaBuscar')).texto === 'canal', 'busca en el documento al escribir');
    await p.keyboard.press('Enter');
    await p.waitForFunction(() => /2 de 3/.test(document.querySelector('.mesa-cuenta').textContent));
    await p.keyboard.press('Shift+Enter');
    await p.waitForFunction(() => /1 de 3/.test(document.querySelector('.mesa-cuenta').textContent));
    comprobar((await ops(p, 'mesaSiguiente')).map((x) => x.paso).join(',') === '1,-1', '↩ y ⇧↩ van al siguiente y al anterior');
    if (esquema === 'light') await p.screenshot({ path: path.join(salida, `buscar-${esquema}.png`) });
    await p.keyboard.press('Escape');
    await espera(p);
    comprobar((await ultimo(p, 'mesaBuscar')).texto === '' && (await p.textContent('.mesa-cuenta')) === '', 'Esc borra la búsqueda');

    // el teclado, con el foco fuera de los campos: flechas, ⌘C, zoom
    await p.evaluate(() => { if (document.activeElement) document.activeElement.blur(); });
    await p.keyboard.press('ArrowDown');
    await p.keyboard.press('PageDown');
    await p.keyboard.press('ArrowRight');
    await p.keyboard.press('Meta+c');
    await p.keyboard.press('Meta+=');
    await espera(p);
    comprobar((await ops(p, 'mesaDesplazar')).map((x) => x.como).join(',') === 'abajo,bajarPantalla,paginaSiguiente', 'flechas y Av Pág mueven el documento');
    comprobar((await ops(p, 'mesaCopiar')).length === 1 && /42 caracteres/.test(await p.textContent('.mesa-estado')), '⌘C copia lo seleccionado en el PDF');
    comprobar((await ultimo(p, 'mesaZoom')).como === 'mas', '⌘+ acerca');

    // algo encima (Ajustes): la vista nativa pasa por debajo de la página y el hueco se vuelve transparente (se sigue viendo)
    await p.keyboard.press('Meta+,');
    await p.waitForSelector('.aj-ventana');
    await espera(p, 200);
    m = await ultimo(p, 'mesaMarco');
    const transparente = await p.evaluate(() => getComputedStyle(document.querySelector('.mesa-hueco')).backgroundColor);
    comprobar(m.visible === true && m.activa === true && m.debajo === true && /rgba\(0, 0, 0, 0\)|transparent/.test(transparente),
      `con Ajustes encima, el documento sigue detrás: ${JSON.stringify(m)} ${transparente}`);
    if (esquema === 'light') await p.screenshot({ path: path.join(salida, `ajustes-encima-${esquema}.png`) });
    await p.keyboard.press('Escape');
    await espera(p, 200);
    m = await ultimo(p, 'mesaMarco');
    comprobar(m.visible === true && m.activa === true && m.debajo === false && !(await p.evaluate(() => document.body.classList.contains('mesa-debajo'))),
      'al cerrar Ajustes, la vista vuelve encima');

    // ficheros soltados encima de un documento abierto (evento de la envoltura): otra pestaña
    await p.evaluate(() => window.PantallaMesa.evento({ tipo: 'soltar', rutas: ['/Users/prueba/Descargas/Informe BCE.pdf', '/Users/prueba/foto.png'] }));
    await p.waitForFunction(() => document.querySelectorAll('.mesa-pestana').length === 2);
    comprobar(/Informe BCE/.test(await p.textContent('.mesa-pestana.activa')), 'un PDF soltado con otro abierto se abre en otra pestaña (lo que no es PDF, no)');

    // + : una pestaña vacía, sin barra; lo que se suelta en ella la llena (no abre otra); ⌘T va a la vacía que ya hay
    await p.click('.mesa-mas');
    await p.waitForSelector('.mesa-pestana.activa.vacia');
    comprobar((await p.$$('.mesa-pestana')).length === 3 && !(await p.$('.mesa-barra')) && await p.isVisible('.mesa-vacia'),
      '+ abre una pestaña vacía, sin índice, miniaturas ni buscador');
    comprobar((await ultimo(p, 'mesaMostrar')).doc === 0, 'en la pestaña vacía la envoltura no enseña nada');
    await espera(p);
    comprobar((await ultimo(p, 'mesaMarco')).visible === false, 'pestaña vacía: el marco no enseña PDF');
    await p.evaluate(() => { if (document.activeElement) document.activeElement.blur(); });
    await p.keyboard.press('Meta+t');
    await espera(p);
    comprobar((await p.$$('.mesa-pestana')).length === 3, '⌘T no abre otra vacía si ya hay una');
    await p.evaluate(() => window.PantallaMesa.evento({ tipo: 'soltar', rutas: ['/Users/prueba/Descargas/Acta BCE.pdf'] }));
    await p.waitForFunction(() => /Acta BCE/.test((document.querySelector('.mesa-pestana.activa') || {}).textContent || ''));
    comprobar((await p.$$('.mesa-pestana')).length === 3 && !(await p.$('.mesa-pestana.vacia')) && await p.isVisible('.mesa-barra'),
      'soltar en la pestaña vacía la llena con el documento (y vuelve la barra)');
    await p.click('.mesa-pestana >> nth=2 >> .mesa-p-cerrar');
    await p.waitForFunction(() => document.querySelectorAll('.mesa-pestana').length === 2);

    // cambiar de pestaña y cerrar con ⌘W
    await p.click('.mesa-pestana:not(.activa)');
    await espera(p);
    comprobar((await ultimo(p, 'mesaMostrar')).doc === 1, 'cambiar de pestaña pone ese documento a la vista');
    await p.evaluate(() => { if (document.activeElement) document.activeElement.blur(); });
    await p.keyboard.press('Meta+w');
    await p.waitForFunction(() => document.querySelectorAll('.mesa-pestana').length === 1);
    comprobar((await ultimo(p, 'mesaCerrar')).doc === 1 && (await ultimo(p, 'mesaMostrar')).doc === 2, '⌘W cierra el documento y pasa al siguiente');

    // desde un tema: el botón Mesa del editor
    await p.goto(`${base}#editor?tema=${tema}`);
    await p.waitForSelector('.ed-boton[data-accion="mesa"]', { timeout: 20000 });
    await espera(p, 300);
    m = await ultimo(p, 'mesaMarco');
    comprobar(m.visible === false && m.activa === false, `fuera de la Mesa, la vista nativa no se ve: ${JSON.stringify(m)}`);
    await p.click('.ed-boton[data-accion="mesa"]');
    await p.waitForFunction(() => location.hash === '#mesa' && document.querySelector('.mesa-pestana.activa'));
    const delTema = await ultimo(p, 'mesaAbrir');
    comprobar(delTema && /\/\.build\/main\.pdf$/.test(delTema.datos || '') && delTema.datos.includes(tema), `el botón Mesa del editor abre su PDF: ${JSON.stringify(delTema)}`);
    comprobar((await p.$$('.mesa-pestana')).length >= 2, 'los documentos abiertos antes siguen ahí (se recuerdan en este Mac)');
    comprobar((await p.textContent('.mesa-pestana.activa .mesa-p-titulo')).trim() === `Tema ${tema}`, 'la pestaña del PDF de un tema se llama «Tema X.Y.N»');
    await p.screenshot({ path: path.join(salida, `tema-${esquema}.png`) });
    await ctx.close();
  }

  // sin la envoltura (navegador): lo dice y no abre nada
  {
    const ctx = await navegador.newContext({ viewport: { width: 1280, height: 820 } });
    const p = await ctx.newPage();
    p.on('pageerror', (e) => errores.push(`sin envoltura: ${e.message}`));
    await p.goto(`${base}#mesa`);
    await p.waitForSelector('.mesa-vacia');
    comprobar(/necesita la app/.test(await p.textContent('.mesa-vacia')), 'sin la envoltura, dice que necesita la app');
    await ctx.close();
  }

  await navegador.close();
  servidor.close();
  console.log(`\nMotor: ${motor}. Capturas en ${salida}`);
  if (errores.length) { console.log('\nErrores de la página:'); for (const e of errores) console.log(`  ✗ ${e}`); }
  if (fallos.length) { console.log('\nFallos:'); for (const f of fallos) console.log(`  ✗ ${f}`); process.exit(1); }
  if (errores.length) process.exit(1);
  console.log('\nTodo bien.');
})().catch((e) => { console.error(e); process.exit(1); });
