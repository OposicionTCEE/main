// Prueba de la Mesa (main/APP.md §21) con la envoltura imitada: el PDF no se ve (lo dibuja la envoltura de verdad), pero sí todo lo
// que la página le pide: abrir, el marco del hueco, buscar, moverse, copiar, ocultarse al salir o con algo encima, y las marcas
// (0.9): el menú al seleccionar, la paleta, comentarios, encargos al agente de un tema, texto, copiar con la cita, recortar,
// las anotaciones que ya tenía el PDF, la lista de marcas y ⌘S (de prueba no guarda; con TCEE_PRUEBA_GUARDA, sí).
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
        // el de MISHKIN trae anotaciones hechas con Acrobat y Vista Previa (TCEE.swift, MesaMac.marcasLeidas)
        const marcas = /MISHKIN/.test(ruta) ? [
          { id: 'acrobat-1', tipo: 'subrayado', clase: 'Highlight', color: '#F5CC4A', lineas: [{ pagina: 2, x: 72, y: 500, ancho: 240, alto: 13 }], texto: 'La política monetaria actúa con retardos', comentario: 'Muy importante', autor: 'Marcelo' },
          { id: 'acrobat-2', tipo: 'subrayado', clase: 'Highlight', color: '#D6336C', lineas: [{ pagina: 6, x: 72, y: 400, ancho: 180, alto: 13 }], texto: 'tipos reales', comentario: 'Encargo para el 3.B.15: añadir este canal', autor: '' },
          { id: 'p7-Text-500.0,700.0,520.0,720.0', tipo: 'nota', clase: 'Text', color: '#FFFF00', lineas: [{ pagina: 7, x: 500, y: 700, ancho: 20, alto: 20 }], texto: '', comentario: 'nota de Vista Previa', autor: '' },
          { id: 'tinta-1', tipo: 'otra', clase: 'Ink', color: '#E03131', lineas: [{ pagina: 8, x: 100, y: 100, ancho: 50, alto: 50 }], texto: '', comentario: '', autor: '' },
        ] : [];
        contestar({ ok: true, doc: n, ruta, titulo, paginas: 12, indice: INDICE, marcas });
        return;
      }
      case 'mesaMostrar': contestar({ ok: true, pagina: 1, paginas: 12 }); return;
      case 'mesaBuscar': hallado = 0; contestar({ ok: true, n: /canal/i.test(m.texto || '') ? 3 : 0, i: /canal/i.test(m.texto || '') ? 0 : -1 }); return;
      case 'mesaSiguiente': hallado = (hallado + (m.paso || 1) + 3) % 3; contestar({ ok: true, n: 3, i: hallado }); return;
      case 'mesaElegir': contestar({ ok: true, rutas: ['/Users/prueba/Bibliografía/The Channels of Monetary Transmission -- MISHKIN (1996).pdf'] }); return;
      case 'mesaCopiar': contestar({ ok: true, n: 42 }); return;
      case 'mesaMarco': case 'mesaIr': case 'mesaDesplazar': case 'mesaZoom': case 'mesaCerrar': case 'mesaReiniciar':
      case 'mesaQuitarMarca': case 'mesaMenu': case 'mesaHerramienta': case 'mesaSeleccion':
        contestar({ ok: true }); return;
      case 'mesaMarcar': {   // un cuadro de texto: la envoltura calcula su sitio por el tamaño del texto
        const mk = m.marca || {};
        const l = (mk.lineas || [])[0] || {};
        contestar({ ok: true, lineas: mk.tipo === 'texto' ? [{ pagina: l.pagina, x: l.x, y: l.y - 22, ancho: 130, alto: 22 }] : mk.lineas || [] });
        return;
      }
      case 'mesaRecortar': contestar({ ok: true, ancho: 600, alto: 450 }); return;
      case 'mesaPortapapeles': contestar({ ok: true, n: (m.texto || '').length }); return;
      case 'mesaGuardar': contestar({ ok: true, incremental: true, puestas: (m.poner || []).length, quitadas: (m.quitar || []).length }); return;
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

    // ---- las marcas (0.9). Lo que la envoltura cuenta (seleccionar, pulsar el menú, la paleta, una marca, un clic con Texto), por evento()
    const sel = (texto, extra = {}) => p.evaluate(([t, x]) => window.PantallaMesa.evento(Object.assign({ tipo: 'seleccion', doc: 1, texto: t, zona: false,
      lineas: [{ pagina: 3, x: 72, y: 600, ancho: 300, alto: 14 }, { pagina: 3, x: 72, y: 585, ancho: 200, alto: 14 }],
      ancla: { pagina: 3, x: 72, y: 585, ancho: 300, alto: 29 }, pantalla: { x: 300, y: 160, ancho: 300, alto: 30 } }, x)), [texto, extra]);
    const menu = (a) => p.evaluate((x) => window.PantallaMesa.evento({ tipo: 'menu', accion: x }), a);
    const pulsar = (id) => p.evaluate((x) => window.PantallaMesa.evento({ tipo: 'marcaPulsada', doc: 1, marca: x, pantalla: { x: 220, y: 300, ancho: 0, alto: 0 } }), id);
    const nMarcas = async () => Number(((await p.textContent('[data-panel="marcas"]')).match(/\d+/) || [0])[0]);
    const libre = () => p.evaluate(() => { if (document.activeElement) document.activeElement.blur(); });
    comprobar(await nMarcas() === 4, 'las anotaciones que ya tenía el PDF (Acrobat, Vista Previa) son marcas');
    await p.click('[data-panel="marcas"]');
    comprobar(await p.isVisible('.mesa-marca.encargo') && /Encargo · 3\.B\.15/.test(await p.textContent('.mesa-marca.encargo')),
      'un subrayado con «Encargo para el 3.B.15: …» es un encargo');
    comprobar(/Trazo a mano/.test(await p.textContent('.mesa-marcas-lista')) && /pág\. 2/.test(await p.textContent('.mesa-marcas-lista')),
      'la lista dice qué es cada una y va por páginas');

    await sel('El canal del tipo de interés afecta a la inversión');
    await espera(p);
    let mm = await ultimo(p, 'mesaMenu');
    comprobar(mm && mm.mostrar && mm.botones.map((b) => b.id).join(',') === 'amarillo,verde,azul,tachar,agente,texto,|,comentario,cuaderno,copiar,recortar'
      && mm.botones.find((b) => b.id === 'cuaderno').apagado && mm.ancla.pagina === 3, `al seleccionar sale el menú, junto a lo seleccionado: ${JSON.stringify(mm)}`);
    await menu('verde');
    await espera(p);
    let mk = await ultimo(p, 'mesaMarcar');
    comprobar(mk && mk.doc === 1 && mk.marca.tipo === 'subrayado' && mk.marca.color === '#6FCF97' && mk.marca.lineas.length === 2, 'Verde subraya lo seleccionado');
    comprobar((await ops(p, 'mesaSeleccion')).length >= 1 && await nMarcas() === 5, 'quita la selección y la marca entra en la lista');
    comprobar(await p.isVisible('.mesa-pestana.activa .mesa-p-cambios'), 'la pestaña dice que hay marcas sin guardar');

    await sel('Otra frase');
    await libre();
    await p.keyboard.press('1');
    await espera(p);
    mk = await ultimo(p, 'mesaMarcar');
    comprobar(mk.marca.color === '#F2C94C' && mk.marca.tipo === 'subrayado' && await nMarcas() === 6, '1 subraya en amarillo lo seleccionado');

    await sel('Para comentar');
    await menu('comentario');
    await p.waitForSelector('.mesa-dlg[data-modo="comentario"]');
    await espera(p, 200);
    comprobar((await ultimo(p, 'mesaMarco')).debajo === true, 'con la ventanita abierta, el documento pasa por debajo (y se sigue viendo)');
    comprobar(await p.evaluate(() => document.activeElement && document.activeElement.matches('.mesa-dlg textarea')), 'se escribe en ella sin más');
    await p.keyboard.type('Revisar con el 3.A.21');
    if (esquema === 'light') await p.screenshot({ path: path.join(salida, `comentario-${esquema}.png`) });
    await p.keyboard.press('Meta+Enter');
    await p.waitForSelector('.mesa-dlg', { state: 'detached' });
    mk = await ultimo(p, 'mesaMarcar');
    comprobar(mk.marca.comentario === 'Revisar con el 3.A.21' && mk.marca.color === '#F2C94C', 'Comentario: subrayado amarillo con el comentario dentro (⌘↩ guarda)');
    await espera(p, 200);
    comprobar((await ultimo(p, 'mesaMarco')).debajo === false, 'al cerrarla, el documento vuelve encima');

    await sel('Cancelado');
    await menu('comentario');
    await p.waitForSelector('.mesa-dlg');
    await p.keyboard.press('Escape');
    await p.waitForSelector('.mesa-dlg', { state: 'detached' });
    await espera(p);
    comprobar((await ultimo(p, 'mesaQuitarMarca')) && await nMarcas() === 7, 'Esc en un comentario nuevo quita también su subrayado');

    await p.evaluate(() => {
      window.__encargos = [];
      const o = window.AgenteTema.encargoDeMesa;
      window.AgenteTema.encargoDeMesa = (...a) => { window.__encargos.push(a); return o(...a); };
    });
    await sel('El dato del 2,5 % de 2019');
    await menu('agente');
    await p.waitForSelector('.mesa-dlg[data-modo="encargo"]');
    await p.keyboard.type('Comprobar el dato');
    await p.fill('.mesa-dlg-buscar', '3.B.15');
    await p.waitForSelector('.mesa-dlg-lista [data-tema="3.B.15"]', { timeout: 20000 });
    await p.click('.mesa-dlg-lista [data-tema="3.B.15"]');
    comprobar((await p.getAttribute('.mesa-dlg-chip[data-tema="3.B.15"]', 'aria-pressed')) === 'true' && /Irá al agente del 3\.B\.15/.test(await p.textContent('.mesa-dlg-aviso')),
      'el tema del encargo se busca y se elige');
    if (esquema === 'light') await p.screenshot({ path: path.join(salida, `encargo-${esquema}.png`) });
    await p.click('[data-dlg="guardar"]');
    await p.waitForSelector('.mesa-dlg', { state: 'detached' });
    await espera(p);
    mk = await ultimo(p, 'mesaMarcar');
    comprobar(mk.marca.color === '#D6336C' && mk.marca.comentario === 'Encargo para el 3.B.15: Comprobar el dato', 'el encargo: subrayado magenta con el tema en el comentario');
    const enc = await p.evaluate(() => window.__encargos);
    comprobar(enc.length === 1 && enc[0][0] === '3.B.15' && /^«El dato del 2,5 % de 2019» \(MISHKIN, 1996, p\. 3\): Comprobar el dato$/.test(enc[0][2]),
      `y llega al agente de ese tema, con la cita: ${JSON.stringify(enc)}`);
    comprobar(/lo verás en su agente/.test(await p.textContent('.mesa-estado')), 'lo dice en la línea de estado');

    await pulsar('acrobat-1');
    await espera(p);
    mm = await ultimo(p, 'mesaMenu');
    comprobar(mm.mostrar && mm.botones.find((b) => b.id === 'amarillo').marcado && mm.botones.some((b) => b.id === 'borrar') && mm.ancla.pagina === 2,
      'pulsar una marca: su menú, con su color marcado');
    comprobar(/Comentario: Muy importante/.test(await p.textContent('.mesa-estado')), 'y su comentario en la línea de estado');
    await menu('azul');
    await espera(p);
    mk = await ultimo(p, 'mesaMarcar');
    comprobar(mk.marca.id === 'acrobat-1' && mk.marca.color === '#56CCF2' && mk.marca.comentario === 'Muy importante', 'cambiar el color de una marca de Acrobat conserva su comentario');
    await pulsar('tinta-1');
    await menu('borrar');
    await espera(p);
    comprobar((await ultimo(p, 'mesaQuitarMarca')).marca === 'tinta-1' && await nMarcas() === 7, 'Borrar quita la marca');

    await p.evaluate(() => window.PantallaMesa.evento({ tipo: 'clicTexto', doc: 1, pagina: 4, x: 400, y: 700, pantalla: { x: 500, y: 200, ancho: 0, alto: 0 } }));
    await p.waitForSelector('.mesa-dlg[data-modo="texto"]');
    await p.keyboard.type('Ojo: fecha');
    await p.keyboard.press('Meta+Enter');
    await p.waitForSelector('.mesa-dlg', { state: 'detached' });
    mk = await ultimo(p, 'mesaMarcar');
    const l0 = mk.marca.lineas[0];
    comprobar(mk.marca.tipo === 'texto' && mk.marca.texto === 'Ojo: fecha' && l0.pagina === 4 && l0.x === 400 && l0.y === 700, 'un clic con Texto: un cuadro de texto donde se hizo clic');

    await sel('La transmisión\nmone-\ntaria es lenta');
    await menu('copiar');
    await espera(p);
    comprobar((await ultimo(p, 'mesaPortapapeles')).texto === '«La transmisión monetaria es lenta» (MISHKIN, 1996, p. 3)', 'Copiar con la cita (AUTORES, año, página), sin los cortes de línea');

    await sel('', { zona: true, lineas: [{ pagina: 5, x: 100, y: 300, ancho: 200, alto: 150 }], ancla: { pagina: 5, x: 100, y: 300, ancho: 200, alto: 150 } });
    await espera(p);
    mm = await ultimo(p, 'mesaMenu');
    comprobar(!mm.botones.some((b) => b.id === 'tachar' || b.id === 'copiar'), 'un recuadro sobre una figura: sin Tachar ni Copiar');
    await menu('recortar');
    await espera(p);
    const rc = await ultimo(p, 'mesaRecortar');
    comprobar(rc && rc.pagina === 5 && rc.x === 100 && rc.ancho === 200 && /Recorte copiado como imagen/.test(await p.textContent('.mesa-estado')), 'Recortar copia la zona como imagen');

    const menusAntes = (await ops(p, 'mesaMenu')).filter((x) => x.mostrar).length;
    await p.evaluate(() => window.PantallaMesa.evento({ tipo: 'herramienta', boton: 'verde' }));
    await espera(p);
    let hh = await ultimo(p, 'mesaHerramienta');
    comprobar(hh.herramienta === 'pincel' && hh.color === 'verde', 'en la paleta, un color elige el pincel');
    await sel('Con el pincel');
    await espera(p);
    mk = await ultimo(p, 'mesaMarcar');
    comprobar(mk.marca.color === '#6FCF97' && (await ops(p, 'mesaMenu')).filter((x) => x.mostrar).length === menusAntes, 'con el pincel puesto, lo seleccionado se subraya sin menú');
    await libre();
    await p.keyboard.press('Escape');
    await espera(p);
    comprobar((await ultimo(p, 'mesaHerramienta')).herramienta === '', 'Esc suelta la herramienta');
    if (esquema === 'light') await p.screenshot({ path: path.join(salida, `marcas-${esquema}.png`) });

    await libre();
    await p.keyboard.press('Meta+s');
    await espera(p);
    comprobar(!(await ops(p, 'mesaGuardar')).length && /De prueba/.test(await p.textContent('.mesa-estado')), '⌘S, de prueba: aún no escribe en el PDF y lo dice');
    await p.evaluate(() => { window.TCEE_PRUEBA_GUARDA = true; });
    await p.keyboard.press('Meta+s');
    await espera(p, 200);
    const g = await ultimo(p, 'mesaGuardar');
    comprobar(g && g.doc === 1 && g.quitar.join(',') === 'tinta-1' && g.poner.length === 8 && g.poner.some((x) => x.id === 'acrobat-1' && x.color === '#56CCF2'),
      `con el guardado activado, ⌘S manda lo cambiado y lo borrado: ${JSON.stringify(g && { quitar: g.quitar, poner: g.poner.map((x) => x.id) })}`);
    comprobar(!(await p.$('.mesa-pestana.activa .mesa-p-cambios')) && /Guardado en el PDF/.test(await p.textContent('.mesa-estado')), 'tras guardar, la pestaña ya no tiene cambios');
    await pulsar('acrobat-2');
    await menu('borrar');
    await espera(p);
    await p.click('.mesa-pestana.activa .mesa-p-cerrar');
    await p.waitForSelector('.mesa-dlg[data-modo="cerrar"]');
    if (esquema === 'light') await p.screenshot({ path: path.join(salida, `cerrar-sin-guardar-${esquema}.png`) });
    await p.click('[data-dlg="cancelar"]');
    await p.waitForSelector('.mesa-dlg', { state: 'detached' });
    comprobar((await p.$$('.mesa-pestana')).length === 1 && !(await ops(p, 'mesaCerrar')).length, 'cerrar con marcas sin guardar pregunta; Cancelar no cierra');
    await p.evaluate(() => { window.TCEE_PRUEBA_GUARDA = false; });
    await p.click('[data-panel="indice"]');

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
