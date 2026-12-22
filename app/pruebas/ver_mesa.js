// Prueba de la Mesa (main/APP.md §21) con la envoltura imitada: el PDF no se ve (lo dibuja la envoltura de verdad), pero sí todo lo
// que la página le pide: abrir, el marco del hueco, buscar, moverse, copiar, ocultarse al salir o con algo encima, y las marcas
// (0.9–0.10): el menú al seleccionar (con el resaltador y su submenú), la paleta (Seleccionar, Comentario, Resaltador, Texto,
// Recortar y Agente), comentarios y notas, mensajes a la bandeja de los agentes (y dárselos al agente de un tema), escribir en la
// página, copiar con la cita, recortar, las anotaciones que ya tenía el PDF, el menú de las tres rayas, la lista de marcas y la
// de mensajes y ⌘S (de prueba no guarda; con TCEE_PRUEBA_GUARDA, sí). Desde la 0.50, con el visor propio: el menú de una marca
// encima del renglón pulsado y ⌘S, que guarda en una copia «(copia Mesa)», también con cambios mientras se guarda. Desde la 0.54,
// sin la pestaña Mensajes del panel lateral (la bandeja, en el panel del Agente del editor) y, con el visor propio, el PDF
// recargado porque otro programa lo cambió: las marcas de ahora, sin perder las que siguen sin guardar, y el aviso.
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
    // claseDebajo: si la página ya estaba transparente cuando llegó la orden (para el orden de mesaMarco, 0.11)
    window.__mesa.push(Object.assign(JSON.parse(JSON.stringify(m)), { claseDebajo: document.body.classList.contains('mesa-debajo') }));
    const contestar = (r) => setTimeout(() => window.Nativo.respuesta({ ...r, id: m.id }), 5);
    switch (m.op) {
      case 'mesaAbrir': {
        n += 1;
        const ruta = m.ruta || `/Users/prueba/TCEE/${m.datos}`;
        const titulo = ruta.split('/').pop().replace(/\.pdf$/i, '');
        // el de MISHKIN trae anotaciones hechas con Acrobat y Vista Previa (TCEE.swift, MesaMac.marcasLeidas)
        const marcas = /MISHKIN/.test(ruta) ? [
          { id: 'acrobat-1', tipo: 'resaltado', clase: 'Highlight', color: '#F5CC4A', lineas: [{ pagina: 2, x: 72, y: 500, ancho: 240, alto: 13 }], texto: 'La política monetaria actúa con retardos', comentario: 'Muy importante', autor: 'Marcelo' },
          { id: 'acrobat-2', tipo: 'resaltado', clase: 'Highlight', color: '#D6336C', lineas: [{ pagina: 6, x: 72, y: 400, ancho: 180, alto: 13 }], texto: 'tipos reales', comentario: 'Encargo para el 3.B.15: añadir este canal', autor: '' },
          { id: 'acrobat-3', tipo: 'subrayado', clase: 'Underline', color: '#2B8A3E', lineas: [{ pagina: 6, x: 72, y: 380, ancho: 120, alto: 13 }], texto: 'el canal del crédito', comentario: '', autor: '' },
          { id: 'p7-Text-500.0,700.0,520.0,720.0', tipo: 'nota', clase: 'Text', color: '#FFFF00', lineas: [{ pagina: 7, x: 500, y: 700, ancho: 20, alto: 20 }], texto: '', comentario: 'nota de Vista Previa', autor: '' },
          { id: 'tinta-1', tipo: 'otra', clase: 'Ink', color: '#E03131', lineas: [{ pagina: 8, x: 100, y: 100, ancho: 50, alto: 50 }], texto: '', comentario: '', autor: '' },
        ] : [];
        contestar({ ok: true, doc: n, ruta, titulo, paginas: 12, indice: /Informe BCE/.test(ruta) ? [] : INDICE, marcas, conTexto: !/escaneado/i.test(ruta) });
        return;
      }
      case 'mesaMostrar': contestar({ ok: true, pagina: 1, paginas: 12 }); return;
      case 'mesaBuscar': hallado = 0; contestar({ ok: true, n: /canal/i.test(m.texto || '') ? 3 : 0, i: /canal/i.test(m.texto || '') ? 0 : -1 }); return;
      case 'mesaSiguiente': hallado = (hallado + (m.paso || 1) + 3) % 3; contestar({ ok: true, n: 3, i: hallado }); return;
      case 'mesaElegir': contestar({ ok: true, rutas: ['/Users/prueba/Bibliografía/The Channels of Monetary Transmission -- MISHKIN (1996).pdf'] }); return;
      case 'mesaCopiar': contestar({ ok: true, n: 42 }); return;
      case 'mesaIr': contestar(m.ancho != null ? { ok: true, escala: 1.5, pantalla: { x: 410, y: 230, ancho: 195, alto: 33 } } : { ok: true }); return;
      case 'mesaMarco': case 'mesaDesplazar': case 'mesaZoom': case 'mesaCerrar': case 'mesaReiniciar':
      case 'mesaQuitarMarca': case 'mesaMenu': case 'mesaHerramienta': case 'mesaSeleccion': case 'mesaOcultarMarca':
      case 'mesaHistorial': case 'mesaDestacar': case 'mesaRestaurarMarca':   // 0.52: deshacer y rehacer
        contestar({ ok: true }); return;
      case 'mesaMarcar': {   // un cuadro de texto: la envoltura calcula su sitio por el tamaño del texto
        const mk = m.marca || {};
        const l = (mk.lineas || [])[0] || {};
        contestar({ ok: true, lineas: mk.tipo === 'texto' ? [{ pagina: l.pagina, x: l.x, y: l.y - 22, ancho: 130, alto: 22 }]
          : mk.tipo === 'nota' ? (l.ancho > 0 ? mk.lineas : [{ pagina: l.pagina, x: l.x, y: l.y - 20, ancho: 20, alto: 20 }]) : mk.lineas || [] });
        return;
      }
      case 'mesaRecortar': contestar({ ok: true, ancho: 600, alto: 450 }); return;
      case 'mesaPortapapeles': contestar({ ok: true, n: (m.texto || '').length }); return;
      case 'mesaGuardar': {   // 0.50: __guardarComo, lo que añade la envoltura (la copia); __esperaGuardar, lo que tarda
        const r = Object.assign({ ok: true, incremental: true, puestas: (m.poner || []).length, quitadas: (m.quitar || []).length },
          window.__guardarComo || {});
        setTimeout(() => contestar(r), window.__esperaGuardar || 0);
        return;
      }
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
  /** El panel lateral (0.11): lo abre con las tres rayas si estaba cerrado y elige la vista que se pida (índice, miniaturas o
   *  marcas; la de mensajes, hasta la 0.53) en sus pestañas */
  const panel = async (p, cual) => {
    if (!(await p.evaluate(() => !!document.querySelector('.mesa.con-lado')))) {
      await p.click('.mesa-tres');
      await p.waitForSelector('.mesa.con-lado');
    }
    await p.click(`.mesa-lado-pestana[data-vista="${cual}"]`);
    await p.waitForSelector(`.mesa-lado-pestana[data-vista="${cual}"][aria-selected="true"]`);
    await p.waitForTimeout(240);   // lo que tarda en deslizarse
  };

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
    comprobar(!!(await p.$('.lateral a[data-seccion="mesa"]')), 'la Mesa está en el menú de secciones');
    comprobar(await p.evaluate(() => document.body.classList.contains('menu-oculto')) && !(await p.$('#hamburguesa')),
      'en la Mesa, el menú de secciones no se ve (ni su botón): se enseña con ⌥S');
    comprobar((await ops(p, 'mesaReiniciar')).length === 1, 'al cargar, la envoltura olvida los documentos de antes');
    comprobar(/Arrastra aquí un PDF/.test(await p.textContent('.mesa-vacia')), 'vacía: dice cómo abrir un documento');
    comprobar(!(await p.$('.mesa-barra')) && !(await p.$('.mesa-tres')) && !(await p.$('.mesa-buscar')), 'vacía: sin tres rayas ni buscador');
    comprobar(!(await p.$('.mesa-mas')), 'vacía: sin el + (sin pestañas no tiene sentido)');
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
    comprobar(!(await p.$('.mesa.con-lado')) && (await p.getAttribute('.mesa-tres', 'aria-pressed')) === 'false',
      'el panel lateral empieza cerrado (y las tres rayas, sin pulsar)');
    await p.click('.mesa-tres');
    await p.waitForSelector('.mesa.con-lado');
    await espera(p, 260);
    comprobar((await p.$$eval('.mesa-lado-pestana', (xs) => xs.map((x) => x.dataset.vista).join(','))) === 'indice,miniaturas,marcas'
      && (await p.getAttribute('.mesa-lado-pestana[data-vista="indice"]', 'aria-selected')) === 'true' && (await p.getAttribute('.mesa-tres', 'aria-pressed')) === 'true',
      'las tres rayas abren el panel lateral, con sus vistas fijas arriba: Índice, Miniaturas y Marcas (0.54: sin Mensajes)');
    comprobar((await p.$$('.mesa-ind')).length === 5, 'el índice del PDF, en el panel');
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

    // el panel lateral: el + ya sale con pestañas; las miniaturas caen justo en el panel, con el mismo ancho que las demás vistas
    comprobar(await p.isVisible('.mesa-mas') && !(await p.$('.mesa-paneles-menu')), 'con un documento, el + aparece; las vistas no van en un menú desplegable');
    const anchoLado = await p.evaluate(() => Math.round(document.querySelector('.mesa-lado').getBoundingClientRect().width));
    await panel(p, 'miniaturas');
    m = await ultimo(p, 'mesaMarco');
    const huecoMin = await p.evaluate(() => Math.round(document.querySelector('.mesa-hueco').getBoundingClientRect().left));
    comprobar(m.lado && m.lado.ancho === anchoLado - 1 && m.lado.x + m.lado.ancho + 1 === m.x && m.x === huecoMin && m.x === hueco.x
      && (await p.$('.mesa-lado-miniaturas')),
      `Miniaturas: la envoltura las pone en el panel, con el mismo ancho que el índice, y el documento no se mueve: ${JSON.stringify(m)}`);
    if (esquema === 'light') await p.screenshot({ path: path.join(salida, `panel-miniaturas-${esquema}.png`) });
    await p.click('.mesa-tres');
    await p.waitForSelector('.mesa:not(.con-lado)');
    await espera(p, 260);
    m = await ultimo(p, 'mesaMarco');
    comprobar(!m.lado && (await p.getAttribute('.mesa-tres', 'aria-pressed')) === 'false' && m.x < huecoMin,
      `pulsar otra vez las tres rayas cierra el panel (y las miniaturas): ${JSON.stringify(m)}`);
    await panel(p, 'indice');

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

    // ---- las marcas (0.9–0.10). Lo que la envoltura cuenta (seleccionar, pulsar el menú, la paleta, una marca, un clic con Texto o
    // con Comentario), por evento()
    const sel = (texto, extra = {}) => p.evaluate(([t, x]) => window.PantallaMesa.evento(Object.assign({ tipo: 'seleccion', doc: 1, texto: t, zona: false,
      lineas: [{ pagina: 3, x: 72, y: 600, ancho: 300, alto: 14 }, { pagina: 3, x: 72, y: 585, ancho: 200, alto: 14 }],
      ancla: { pagina: 3, x: 72, y: 585, ancho: 300, alto: 29 }, pantalla: { x: 300, y: 160, ancho: 300, alto: 30 } }, x)), [texto, extra]);
    const menu = (a, extra = {}) => p.evaluate(([x, e]) => window.PantallaMesa.evento(Object.assign({ tipo: 'menu', accion: x }, e)), [a, extra]);
    const paleta = (b, extra = {}) => p.evaluate(([x, e]) => window.PantallaMesa.evento(Object.assign({ tipo: 'herramienta', boton: x }, e)), [b, extra]);
    const pulsar = (id, extra = {}) => p.evaluate(([x, e]) => window.PantallaMesa.evento(Object.assign({ tipo: 'marcaPulsada', doc: 1, marca: x, escala: 1.5,
      pantalla: { x: 220, y: 300, ancho: 0, alto: 0 } }, e)), [id, extra]);
    const nMarcas = () => p.evaluate(() => window.PantallaMesa.resumen().marcas);
    const libre = () => p.evaluate(() => { if (document.activeElement) document.activeElement.blur(); });
    const ids = (mm) => mm.botones.map((b) => b.id).join(',');
    comprobar(await nMarcas() === 5, 'las anotaciones que ya tenía el PDF (Acrobat, Vista Previa) son marcas');
    await panel(p, 'marcas');
    comprobar(await p.isVisible('.mesa-marca.mensaje') && /Mensaje · 3\.B\.15/.test(await p.textContent('.mesa-marca.mensaje')),
      'un resaltado con «Encargo para el 3.B.15: …» (0.9) se lee como un mensaje para un agente');
    comprobar(/Trazo a mano/.test(await p.textContent('.mesa-marcas-lista')) && /Subrayado/.test(await p.textContent('.mesa-marcas-lista'))
      && /pág\. 2/.test(await p.textContent('.mesa-marcas-lista')), 'la lista dice qué es cada una (también el subrayado de Acrobat) y va por páginas');

    await sel('El canal del tipo de interés afecta a la inversión');
    await espera(p);
    let mm = await ultimo(p, 'mesaMenu');
    const res = mm && mm.botones.find((b) => b.id === 'resaltador');
    comprobar(mm && mm.mostrar && ids(mm) === 'resaltador,comentario,agente,|,copiar,recortar,cuaderno' && res.modo === 'resaltar' && res.color === 'amarillo'
      && mm.botones.find((b) => b.id === 'cuaderno').apagado && mm.ancla.pagina === 3, `al seleccionar sale el menú, como la paleta, junto a lo seleccionado: ${JSON.stringify(mm)}`);
    await menu('resaltador');
    await espera(p);
    let mk = await ultimo(p, 'mesaMarcar');
    comprobar(mk && mk.doc === 1 && mk.marca.tipo === 'resaltado' && mk.marca.color === '#F2C94C' && mk.marca.lineas.length === 2, 'el resaltador del menú resalta lo seleccionado (amarillo)');
    comprobar((await ops(p, 'mesaSeleccion')).length >= 1 && await nMarcas() === 6, 'quita la selección y la marca entra en la lista');
    comprobar(await p.isVisible('.mesa-pestana.activa .mesa-p-cambios'), 'la pestaña dice que hay marcas sin guardar');

    await sel('Subrayar en verde');
    await menu('resaltador', { modo: 'subrayar', color: 'verde' });
    await espera(p);
    mk = await ultimo(p, 'mesaMarcar');
    let hh = await ultimo(p, 'mesaHerramienta');
    comprobar(mk.marca.tipo === 'subrayado' && mk.marca.color === '#2B8A3E', 'del submenú: Subrayar en verde (la raya, en un verde más oscuro)');
    comprobar(hh.modo === 'subrayar' && hh.color === 'verde', 'y el resaltador se queda en Subrayar, verde (la paleta lo enseña)');

    await sel('Otra frase');
    await libre();
    await p.keyboard.press('1');
    await espera(p);
    mk = await ultimo(p, 'mesaMarcar');
    comprobar(mk.marca.color === '#D4A106' && mk.marca.tipo === 'subrayado' && await nMarcas() === 8, '1 subraya en amarillo lo seleccionado (con el modo del resaltador)');

    await sel('Para comentar');
    await menu('comentario');
    await p.waitForSelector('.mesa-dlg[data-modo="comentario"]');
    await espera(p, 200);
    comprobar((await ultimo(p, 'mesaMarco')).debajo === true, 'con la ventanita abierta, el documento pasa por debajo (y se sigue viendo)');
    comprobar((await ultimo(p, 'mesaMarco')).claseDebajo === true,
      'y solo cuando la página ya es transparente (si no, un fotograma sin documento: el «se recarga el PDF» del vídeo del 8/12/2026)');
    comprobar(await p.evaluate(() => document.activeElement && document.activeElement.matches('.mesa-dlg textarea')), 'se escribe en ella sin más');
    await p.keyboard.type('Revisar con el 3.A.21');
    if (esquema === 'light') await p.screenshot({ path: path.join(salida, `comentario-${esquema}.png`) });
    await p.keyboard.press('Meta+Enter');
    await p.waitForSelector('.mesa-dlg', { state: 'detached' });
    mk = await ultimo(p, 'mesaMarcar');
    comprobar(mk.marca.comentario === 'Revisar con el 3.A.21' && mk.marca.tipo === 'resaltado' && mk.marca.color === '#F2C94C',
      'Comentario: resaltado amarillo con el comentario dentro (⌘↩ guarda)');
    await espera(p, 200);
    comprobar((await ultimo(p, 'mesaMarco')).debajo === false, 'al cerrarla, el documento vuelve encima');
    const marcos = await ops(p, 'mesaMarco');
    const k = marcos.map((x) => x.debajo).lastIndexOf(true);
    comprobar(k >= 0 && marcos[k + 1] && marcos[k + 1].debajo === false && marcos[k + 1].claseDebajo === true
      && !(await p.evaluate(() => document.body.classList.contains('mesa-debajo'))),
      `primero el documento vuelve encima y luego la página deja de ser transparente: ${JSON.stringify(marcos.slice(k, k + 3).map((x) => [x.debajo, x.claseDebajo]))}`);

    await sel('Cancelado');
    await menu('comentario');
    await p.waitForSelector('.mesa-dlg');
    await p.keyboard.press('Escape');
    await p.waitForSelector('.mesa-dlg', { state: 'detached' });
    await espera(p);
    comprobar((await ultimo(p, 'mesaQuitarMarca')) && await nMarcas() === 9, 'Esc en un comentario nuevo quita también su resaltado');

    // un mensaje para un agente: a la bandeja, sin ejecutar nada
    await sel('El dato del 2,5 % de 2019');
    await menu('agente');
    await p.waitForSelector('.mesa-dlg[data-modo="mensaje"]');
    await p.keyboard.type('Comprobar el dato');
    await p.fill('.mesa-dlg-buscar', '3.B.15');
    await p.waitForSelector('.mesa-dlg-lista [data-vinculo="tema:3.B.15"]', { timeout: 20000 });
    await p.click('.mesa-dlg-lista [data-vinculo="tema:3.B.15"]');
    await espera(p);
    comprobar((await p.getAttribute('.mesa-dlg-chip[data-vinculo="tema:3.B.15"]', 'aria-pressed')) === 'true' && /Vinculado a 3\.B\.15/.test(await p.textContent('.mesa-dlg-aviso')),
      'el tema del mensaje se busca y se vincula');
    comprobar(/No se ejecuta nada/.test(await p.textContent('.mesa-dlg-nota')) && /A la bandeja/.test(await p.textContent('[data-dlg="guardar"]')),
      'la ventanita dice que no se ejecuta nada: va a la bandeja');
    if (esquema === 'light') await p.screenshot({ path: path.join(salida, `mensaje-${esquema}.png`) });
    await p.click('[data-dlg="guardar"]');
    await p.waitForSelector('.mesa-dlg', { state: 'detached' });
    await espera(p);
    mk = await ultimo(p, 'mesaMarcar');
    comprobar(mk.marca.tipo === 'mensaje' && mk.marca.color === '#D6336C' && mk.marca.comentario === 'Mensaje para un agente [3.B.15]: Comprobar el dato',
      'el mensaje: resaltado magenta con sus temas en el comentario');
    let bandeja = await p.evaluate(() => window.Bandeja.lista());
    comprobar(bandeja.length === 1 && bandeja[0].estado === 'pendiente' && bandeja[0].texto === 'Comprobar el dato' && bandeja[0].cita.texto === 'El dato del 2,5 % de 2019'
      && bandeja[0].cita.referencia === '(MISHKIN, 1996, p. 3)' && bandeja[0].vinculos.some((v) => v.tipo === 'tema' && v.codigo === '3.B.15'),
      `queda en la bandeja, pendiente, con su cita y su tema: ${JSON.stringify(bandeja)}`);
    comprobar(/en la bandeja/.test(await p.textContent('.mesa-estado')), 'lo dice en la línea de estado');
    await panel(p, 'marcas');
    comprobar(/Comprobar el dato/.test(await p.textContent('.mesa-lado')) && !(await p.$('.mesa-lado-pestana[data-vista="mensajes"]'))
      && /panel del Agente del editor/.test(await p.textContent('.mesa-estado')),
      '0.54: el mensaje sale en las marcas del documento; sin pestaña Mensajes (la bandeja, en el panel del Agente del editor)');
    if (esquema === 'light') await p.screenshot({ path: path.join(salida, `mensaje-en-marcas-${esquema}.png`) });

    await pulsar('acrobat-1');
    await espera(p);
    mm = await ultimo(p, 'mesaMenu');
    const r1 = mm.botones.find((b) => b.id === 'resaltador');
    comprobar(mm.mostrar && r1 && r1.menu === true && r1.modo === 'resaltar' && r1.color === 'amarillo' && mm.botones.some((b) => b.id === 'borrar') && mm.ancla.pagina === 2,
      `pulsar una marca: su menú, con su modo y su color en el resaltador: ${JSON.stringify(mm.botones)}`);
    comprobar(/Comentario: Muy importante/.test(await p.textContent('.mesa-estado')), 'y su comentario en la línea de estado');
    await menu('resaltador', { color: 'azul' });
    await espera(p);
    mk = await ultimo(p, 'mesaMarcar');
    comprobar(mk.marca.id === 'acrobat-1' && mk.marca.tipo === 'resaltado' && mk.marca.color === '#56CCF2' && mk.marca.comentario === 'Muy importante',
      'cambiar el color de una marca de Acrobat conserva su comentario');
    await pulsar('acrobat-1', { doble: true });
    await p.waitForSelector('.mesa-dlg[data-modo="comentario"]');
    comprobar((await p.inputValue('.mesa-dlg textarea')) === 'Muy importante', 'doble clic en un resaltado: su comentario (0.12)');
    comprobar(await p.evaluate(() => { const t = document.querySelector('.mesa-dlg textarea'); return t.spellcheck === false && t.getAttribute('autocorrect') === 'off'; }),
      'sin el corrector del Mac en la ventanita (cambiaba palabras)');
    await p.keyboard.press('Escape');
    await p.waitForSelector('.mesa-dlg', { state: 'detached' });
    await espera(p);
    await pulsar('tinta-1');
    await menu('borrar');
    await espera(p);
    comprobar((await ultimo(p, 'mesaQuitarMarca')).marca === 'tinta-1' && await nMarcas() === 9, 'Borrar quita la marca');

    // 0.48 (F4): el visor propio cuenta las marcas del PDF después de abrirlo (aviso «marcas»): la página las une a las suyas sin
    // repetir las que ya tiene, y los colores de otros programas pasan a los de la Mesa con la misma regla con que los dibuja el
    // visor propio (ColorMarca, app/mac/Visor/Marcas.swift: sus casos, en PruebasMarcas.swift); el rojo, cuarto color del pincel
    await p.evaluate(() => window.PantallaMesa.evento({ tipo: 'marcas', doc: 1, marcas: [
      { id: 'acrobat-1', tipo: 'resaltado', clase: 'Highlight', color: '#F5CC4A', lineas: [{ pagina: 2, x: 72, y: 500, ancho: 240, alto: 13 }], texto: 'repetida', comentario: '', autor: '' },
      { id: 'pdf-amarillo', tipo: 'resaltado', clase: 'Highlight', color: '#FFC100', lineas: [{ pagina: 9, x: 72, y: 500, ancho: 200, alto: 13 }], texto: 'el amarillo de Acrobat', comentario: '', autor: '' },
      { id: 'pdf-rojo', tipo: 'subrayado', clase: 'Underline', color: '#DB3424', lineas: [{ pagina: 9, x: 72, y: 480, ancho: 200, alto: 13 }], texto: 'el rojo de Vista Previa', comentario: '', autor: '' },
      { id: 'pdf-rosa', tipo: 'resaltado', clase: 'Highlight', color: '#E8A0B0', lineas: [{ pagina: 9, x: 72, y: 470, ancho: 200, alto: 13 }], texto: 'un rosa', comentario: '', autor: '' },
      { id: 'pdf-morado', tipo: 'resaltado', clase: 'Highlight', color: '#9B59B6', lineas: [{ pagina: 9, x: 72, y: 460, ancho: 200, alto: 13 }], texto: 'un morado', comentario: '', autor: '' },
      { id: 'pdf-tachado', tipo: 'tachado', clase: 'StrikeOut', color: '#56CCF2', lineas: [{ pagina: 9, x: 72, y: 440, ancho: 200, alto: 13 }], texto: 'tachado en azul', comentario: '', autor: '' },
    ] }));
    await espera(p);
    const colores = await p.$$eval('.mesa-marca', (xs) => Object.fromEntries(xs.map((x) => [x.dataset.marca, x.style.getPropertyValue('--marca').trim()])));
    comprobar(await nMarcas() === 14 && colores['pdf-amarillo'] === '#F2C94C' && colores['pdf-rojo'] === '#E03131' && colores['pdf-rosa'] === '#E03131'
      && colores['pdf-morado'] === '#9B59B6' && colores['pdf-tachado'] === '#E03131' && colores['acrobat-1'] === '#56CCF2',
      `0.48: las marcas que llegan después de abrir se unen sin repetir (la que ya estaba, la de la página: azul desde antes), con los colores de la Mesa: ${JSON.stringify(colores)}`);
    await p.keyboard.press('Escape');
    await paleta('resaltador');
    await p.keyboard.press('4');
    await espera(p);
    hh = await ultimo(p, 'mesaHerramienta');
    comprobar(hh && hh.herramienta === 'resaltador' && hh.color === 'rojo', `0.48: la tecla 4 pone el Resaltador en rojo: ${JSON.stringify(hh)}`);
    await p.keyboard.press('Escape');
    await espera(p);

    // Texto: se escribe en la página, como en Acrobat
    await paleta('texto');
    await espera(p);
    comprobar((await ultimo(p, 'mesaHerramienta')).herramienta === 'texto', 'la paleta elige la herramienta Texto');
    await p.evaluate(() => window.PantallaMesa.evento({ tipo: 'clicTexto', doc: 1, pagina: 4, x: 400, y: 700, escala: 1.5, pantalla: { x: 500, y: 200, ancho: 0, alto: 0 } }));
    await p.waitForSelector('.mesa-escribir textarea');
    await espera(p, 200);
    comprobar((await ultimo(p, 'mesaMarco')).debajo === true && await p.evaluate(() => document.activeElement && document.activeElement.matches('.mesa-escribir textarea')),
      'un clic con Texto: se escribe ahí mismo, encima del documento (que pasa por debajo)');
    const sitio = await p.evaluate(() => {
      const e = document.querySelector('.mesa-escribir textarea').getBoundingClientRect(), h = document.querySelector('.mesa-hueco').getBoundingClientRect();
      return { x: Math.round(e.left - h.left), y: Math.round(e.top - h.top), letra: getComputedStyle(document.querySelector('.mesa-escribir textarea')).fontSize,
        pista: document.querySelector('.mesa-escribir textarea').placeholder };
    });
    comprobar(sitio.x === 500 && sitio.y === 200 && sitio.letra === '18px' && sitio.pista === 'Introduce el texto aquí',
      `donde se hizo clic y con la letra del PDF según el zoom (12 pt × 1,5): ${JSON.stringify(sitio)}`);
    await p.keyboard.type('Ojo: fecha');
    await p.click('.mesa-escribir [data-esc="mas"]');
    comprobar((await p.evaluate(() => getComputedStyle(document.querySelector('.mesa-escribir textarea')).fontSize)) === '21px' && /14 pt/.test(await p.textContent('.mesa-escribir-tam')),
      'A+ agranda la letra (14 pt)');
    if (esquema === 'light') await p.screenshot({ path: path.join(salida, `texto-${esquema}.png`) });
    await p.mouse.click(900, 700);   // un clic fuera: termina
    await p.waitForSelector('.mesa-escribir', { state: 'detached' });
    await espera(p, 200);
    mk = await ultimo(p, 'mesaMarcar');
    const l0 = mk.marca.lineas[0];
    comprobar(mk.marca.tipo === 'texto' && mk.marca.texto === 'Ojo: fecha' && mk.marca.tamano === 14 && l0.pagina === 4 && l0.x === 400 && l0.y === 700,
      `al terminar, el texto va al PDF donde se hizo clic, con su tamaño: ${JSON.stringify(mk.marca)}`);
    comprobar((await ultimo(p, 'mesaMarco')).debajo === false, 'y el documento vuelve encima');
    comprobar((await ultimo(p, 'mesaHerramienta')).herramienta === 'seleccionar', 'y la herramienta Texto vuelve a Seleccionar, como en Acrobat (0.12)');
    const idTexto = mk.marca.id;
    const marcadosAntes = (await ops(p, 'mesaMarcar')).length;
    // como en una pizarra (0.11): un clic lo elige (su menú, con Editar); el doble clic o ↩ escriben en él
    const enTexto = { caja: { pagina: 4, x: 400, y: 678, ancho: 130, alto: 22 }, pantallaMarca: { x: 500, y: 200, ancho: 195, alto: 33 } };
    await pulsar(idTexto, enTexto);
    await espera(p);
    mm = await ultimo(p, 'mesaMenu');
    comprobar(mm.mostrar && ids(mm) === 'editar,|,borrar' && !(await p.$('.mesa-escribir')) && /doble clic/.test(await p.textContent('.mesa-estado')),
      `un clic en un cuadro de texto lo elige, sin abrirlo: su menú con Editar y cómo se usa en la línea de estado: ${ids(mm)}`);
    await libre();
    await p.keyboard.press('Enter');
    await p.waitForSelector('.mesa-escribir textarea');
    comprobar((await p.inputValue('.mesa-escribir textarea')) === 'Ojo: fecha' && (await ultimo(p, 'mesaOcultarMarca')).ocultar === true,
      '↩ escribe en el cuadro elegido (y el del PDF se esconde mientras)');
    await p.keyboard.press('Escape');
    await p.waitForSelector('.mesa-escribir', { state: 'detached' });
    await espera(p);
    comprobar((await ultimo(p, 'mesaOcultarMarca')).ocultar === false && (await ops(p, 'mesaMarcar')).length === marcadosAntes, 'Esc sin cambios: vuelve a verse tal cual');
    await pulsar(idTexto, { ...enTexto, doble: true });
    await p.waitForSelector('.mesa-escribir textarea');
    const sitioDoble = await p.evaluate(() => { const r = document.querySelector('.mesa-escribir textarea').getBoundingClientRect(); return { x: r.left, y: r.top }; });
    comprobar(sitioDoble.x > 100 && sitioDoble.y > 100, `el doble clic también escribe encima, en su sitio: ${JSON.stringify(sitioDoble)}`);
    await p.keyboard.press('Escape');
    await p.waitForSelector('.mesa-escribir', { state: 'detached' });
    await espera(p);
    await paleta('texto');
    await paleta('texto');   // pulsar otra vez la herramienta la suelta
    await espera(p);
    comprobar((await ultimo(p, 'mesaHerramienta')).herramienta === 'seleccionar', 'la herramienta elegida, pulsada otra vez, vuelve a Seleccionar');

    // Comentario: fuera del texto, una nota
    await paleta('comentario');
    await p.evaluate(() => window.PantallaMesa.evento({ tipo: 'clicNota', doc: 1, pagina: 5, x: 480, y: 610, pantalla: { x: 600, y: 260, ancho: 0, alto: 0 } }));
    await p.waitForSelector('.mesa-dlg[data-modo="comentario"]');
    mk = await ultimo(p, 'mesaMarcar');
    comprobar(mk.marca.tipo === 'nota' && mk.marca.lineas[0].x === 480 && /Nueva nota/.test(await p.textContent('.mesa-dlg h2')), 'con Comentario, un clic fuera del texto pone una nota');
    await p.keyboard.type('Ver la tabla 3');
    await p.keyboard.press('Meta+Enter');
    await p.waitForSelector('.mesa-dlg', { state: 'detached' });
    mk = await ultimo(p, 'mesaMarcar');
    comprobar(mk.marca.tipo === 'nota' && mk.marca.comentario === 'Ver la tabla 3', 'la nota, con su texto');
    comprobar((await ultimo(p, 'mesaHerramienta')).herramienta === 'seleccionar', 'y Comentario vuelve a Seleccionar (0.12)');
    // arrastrar la nota y ensanchar el texto en el documento (como en una pizarra): la envoltura cuenta su sitio nuevo
    const idNota = mk.marca.id;
    await espera(p);   // que la nota ya esté dibujada (su respuesta trae su sitio)
    const marcadosNota = (await ops(p, 'mesaMarcar')).length;
    await p.evaluate((id) => window.PantallaMesa.evento({ tipo: 'marcaMovida', doc: 1, marca: id, caja: { pagina: 5, x: 300, y: 400, ancho: 20, alto: 20 }, ancho: false }), idNota);
    await espera(p);
    comprobar((await ops(p, 'mesaMarcar')).length === marcadosNota && /Nota movida/.test(await p.textContent('.mesa-estado')),
      'una nota arrastrada: la página apunta su sitio nuevo, sin rehacerla (la envoltura ya la ha movido; lo comprueba ⌘S, abajo)');
    await p.evaluate((id) => window.PantallaMesa.evento({ tipo: 'marcaMovida', doc: 1, marca: id, caja: { pagina: 4, x: 400, y: 660, ancho: 180, alto: 40 }, ancho: true }), idTexto);
    await espera(p);
    mk = await ultimo(p, 'mesaMarcar');
    comprobar(mk.marca.id === idTexto && mk.marca.lineas[0].ancho === 180 && /ensanchado/.test(await p.textContent('.mesa-estado')),
      'un cuadro de texto ensanchado se rehace con su ancho nuevo');
    await paleta('seleccionar');
    await pulsar(idNota);
    await espera(p);
    mm = await ultimo(p, 'mesaMenu');
    comprobar(mm.mostrar && ids(mm) === 'comentario,|,borrar' && !(await p.$('.mesa-dlg')) && /Nota: Ver la tabla 3/.test(await p.textContent('.mesa-estado')),
      `un clic en una nota la elige: su menú y lo que dice en la línea de estado, sin abrirla: ${ids(mm)}`);
    await pulsar(idNota, { doble: true });
    await p.waitForSelector('.mesa-dlg[data-modo="comentario"]');
    comprobar(/Ver la tabla 3/.test(await p.inputValue('.mesa-dlg textarea')), 'el doble clic abre la nota');
    await p.keyboard.press('Escape');
    await p.waitForSelector('.mesa-dlg', { state: 'detached' });
    await espera(p);

    await sel('La transmisión\nmone-\ntaria es lenta');
    await menu('copiar');
    await espera(p);
    comprobar((await ultimo(p, 'mesaPortapapeles')).texto === '«La transmisión monetaria es lenta» (MISHKIN, 1996, p. 3)', 'Copiar con la cita (AUTORES, año, página), sin los cortes de línea');

    await sel('', { zona: true, lineas: [{ pagina: 5, x: 100, y: 300, ancho: 200, alto: 150 }], ancla: { pagina: 5, x: 100, y: 300, ancho: 200, alto: 150 } });
    await espera(p);
    mm = await ultimo(p, 'mesaMenu');
    comprobar(!mm.botones.some((b) => b.id === 'copiar') && mm.botones.find((b) => b.id === 'resaltador').modo === 'resaltar', 'un recuadro sobre una figura: sin Copiar, y el resaltador solo resalta');
    await menu('recortar');
    await espera(p);
    const rc = await ultimo(p, 'mesaRecortar');
    comprobar(rc && rc.pagina === 5 && rc.x === 100 && rc.ancho === 200 && /Recorte copiado como imagen/.test(await p.textContent('.mesa-estado')), 'Recortar copia la zona como imagen');
    await paleta('recortar');
    await espera(p);
    await p.evaluate(() => window.PantallaMesa.evento({ tipo: 'recortado', doc: 1, ok: true }));
    await espera(p);
    comprobar(/Recorte copiado/.test(await p.textContent('.mesa-estado')) && (await ultimo(p, 'mesaHerramienta')).herramienta === 'seleccionar',
      'con la herramienta Recortar, lo cuenta la envoltura y la herramienta vuelve a Seleccionar (0.12)');

    // la paleta: el resaltador con su submenú (modo y color)
    const menusAntes = (await ops(p, 'mesaMenu')).filter((x) => x.mostrar).length;
    await paleta('resaltador', { modo: 'tachar', color: 'azul' });
    await espera(p);
    hh = await ultimo(p, 'mesaHerramienta');
    comprobar(hh.herramienta === 'resaltador' && hh.modo === 'tachar' && hh.color === 'azul', 'en la paleta, el submenú del resaltador elige Tachar en azul');
    comprobar(/se tacha en rojo/.test(await p.textContent('.mesa-estado')), 'y lo dice: tachar es siempre rojo (0.12)');
    await sel('Con el resaltador');
    await espera(p);
    mk = await ultimo(p, 'mesaMarcar');
    comprobar(mk.marca.tipo === 'tachado' && mk.marca.color === '#E03131' && (await ops(p, 'mesaMenu')).filter((x) => x.mostrar).length === menusAntes,
      `con el resaltador puesto, lo seleccionado se tacha (en rojo) sin menú: ${mk.marca.color}`);
    await libre();
    await p.keyboard.press('Escape');
    await espera(p);
    comprobar((await ultimo(p, 'mesaHerramienta')).herramienta === 'seleccionar', 'Esc vuelve a Seleccionar');

    await paleta('agente');
    await sel('Con la herramienta Agente');
    await p.waitForSelector('.mesa-dlg[data-modo="mensaje"]');
    comprobar(true, 'con la herramienta Agente, lo seleccionado abre el mensaje sin pasar por el menú');
    await p.keyboard.press('Escape');
    await p.waitForSelector('.mesa-dlg', { state: 'detached' });
    await espera(p);
    comprobar((await p.evaluate(() => window.Bandeja.lista().length)) === 1, 'Cancelar un mensaje nuevo no deja nada en la bandeja');
    comprobar((await ultimo(p, 'mesaHerramienta')).herramienta === 'seleccionar', 'y Agente vuelve a Seleccionar (0.12)');
    await paleta('seleccionar');
    if (esquema === 'light') await p.screenshot({ path: path.join(salida, `marcas-${esquema}.png`) });

    await libre();
    await p.keyboard.press('Meta+s');
    await espera(p);
    comprobar(!(await ops(p, 'mesaGuardar')).length && /De prueba/.test(await p.textContent('.mesa-estado')), '⌘S, de prueba: aún no escribe en el PDF y lo dice');
    // 0.52: con el visor de Apple, ⌘Z no es de la Mesa (como ⌘S, solo con el visor propio): lo de siempre, el menú de la app
    const quitadasAntes = (await ops(p, 'mesaQuitarMarca')).length;
    await libre();
    await p.keyboard.press('Meta+z');
    await espera(p);
    const hApple = await ultimo(p, 'mesaHistorial');
    comprobar((await ops(p, 'mesaQuitarMarca')).length === quitadasAntes && !!hApple && hApple.activo === false
      && (await p.evaluate(() => window.PantallaMesa.deshacer())) === false,
      `0.52: con el visor de Apple, ⌘Z no deshace las marcas y el menú de la app hace lo de siempre: ${JSON.stringify(hApple)}`);
    await p.evaluate(() => { window.TCEE_PRUEBA_GUARDA = true; });
    await p.keyboard.press('Meta+s');
    await espera(p, 200);
    const g = await ultimo(p, 'mesaGuardar');
    comprobar(g && g.doc === 1 && g.quitar.join(',') === 'tinta-1' && g.poner.some((x) => x.id === 'acrobat-1' && x.color === '#56CCF2')
      && g.poner.some((x) => x.tipo === 'texto' && x.tamano === 14) && g.poner.some((x) => x.tipo === 'nota' && x.comentario === 'Ver la tabla 3' && x.lineas[0].x === 300)
      && g.poner.some((x) => x.tipo === 'mensaje' && x.color === '#D6336C'),
      `con el guardado activado, ⌘S manda lo cambiado y lo borrado: ${JSON.stringify(g && { quitar: g.quitar, poner: g.poner.map((x) => `${x.id}:${x.tipo}`) })}`);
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
    // 0.50.1: con el visor de Apple, ⌘S no guarda: salir de la app o recargarla no pregunta, aunque haya marcas sin guardar
    // (como cerrar una pestaña)
    const sinPregunta = await p.evaluate(async () => ({ hay: window.PantallaMesa.hayCambios(),
      salir: await window.PantallaMesa.antesDeSalir('salir'), recargar: await window.PantallaMesa.antesDeSalir('recargar') }));
    comprobar(sinPregunta.hay === false && sinPregunta.salir === true && sinPregunta.recargar === true && !(await p.$('.mesa-dlg'))
      && !!(await p.$('.mesa-pestana.activa .mesa-p-cambios')),
      `0.50.1: con el visor de Apple, salir o recargar la app no pregunta (⌘S aún no guarda): ${JSON.stringify(sinPregunta)}`);
    await panel(p, 'indice');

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
    await espera(p);
    comprobar((await p.$$eval('.mesa-lado-pestana', (xs) => xs.map((x) => x.dataset.vista).join(','))) === 'miniaturas,marcas',
      'un PDF sin índice: su panel no ofrece Índice');
    // cada documento, su panel: en el nuevo se cierra; al volver al de antes, sigue abierto en su vista
    const antes = await p.evaluate(() => ({ abierto: !!document.querySelector('.mesa.con-lado') }));
    if (antes.abierto) { await p.click('.mesa-tres'); await p.waitForSelector('.mesa:not(.con-lado)'); }
    await p.click('.mesa-pestana:not(.activa)');
    await p.waitForSelector('.mesa.con-lado');
    comprobar((await p.getAttribute('.mesa-lado-pestana[data-vista="indice"]', 'aria-selected')) === 'true', 'cada documento conserva su panel (abierto y en su vista)');
    await p.click('.mesa-pestana:not(.activa)');
    await p.waitForSelector('.mesa:not(.con-lado)');
    comprobar(true, 'y el otro, el suyo (cerrado)');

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

    // la bandeja, en el panel del agente del tema: lo dejado en la Mesa no se ha ejecutado; se lo das cuando quieres
    await p.evaluate((t) => { location.hash = `#editor?tema=${t}`; }, tema);
    const ed = `.ed[data-codigo="${tema}"]`;
    await p.waitForSelector(`${ed} [data-accion="agente"]`, { timeout: 60000 });
    comprobar(await p.evaluate(() => document.body.classList.contains('menu-oculto')), 'en el editor, el menú de secciones tampoco se ve');
    await p.click('.ag-agentes');
    await p.waitForSelector('.ag-lista:not([hidden])');
    comprobar(new RegExp(`${tema.replace(/\./g, '\\.')}[\\s\\S]*1 en la bandeja`).test(await p.textContent('.ag-lista')),
      `la lista de agentes dice que el ${tema} tiene un mensaje en la bandeja: ${await p.textContent('.ag-lista')}`);
    await p.click('.ag-agentes');
    await p.click(`${ed} [data-accion="agente"]`);
    await p.waitForSelector(`${ed} .ag:not([hidden]) .ag-bandeja`);
    comprobar(/Comprobar el dato/.test(await p.textContent(`${ed} .ag-bandeja`)) && await p.isChecked(`${ed} .ag-bandeja input[type="checkbox"]`)
      && (await p.evaluate(() => window.Bandeja.lista()[0].estado)) === 'pendiente', 'su panel enseña el mensaje de la bandeja, marcado y aún sin dar');
    if (esquema === 'light') await p.screenshot({ path: path.join(salida, `agente-bandeja-${esquema}.png`) });
    await p.click(`${ed} [data-ag="bandeja"]`);
    await espera(p, 200);
    bandeja = await p.evaluate(() => window.Bandeja.lista());
    comprobar(bandeja[0].estado === 'entregado' && bandeja[0].entregadoA === tema && !(await p.$(`${ed} .ag-bandeja`))
      && /De la bandeja[\s\S]*Comprobar el dato/.test(await p.textContent(`${ed} .ag-contenido`)), '«Dárselos al agente»: el mensaje, con su cita, pasa a su conversación');
    await p.click(`${ed} [data-ag="cerrar"]`);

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

  // el visor de prueba (0.19): Ajustes › Mesa elige el motor, que se aplica al recargar (mesaReiniciar {motor}); la envoltura
  // imitada contesta con el que se le pide, como el puente cuando la app trae PDFium
  {
    const ctx = await navegador.newContext({ viewport: { width: 1440, height: 900 }, deviceScaleFactor: 2, reducedMotion: 'reduce' });
    await ctx.addInitScript(imitarEnvoltura);
    await ctx.addInitScript(() => {
      Object.defineProperty(Navigator.prototype, 'platform', { get: () => 'MacIntel' });
      try { localStorage.setItem('tcee.menuOculto', 'false'); } catch { /* */ }
      const tcee = window.webkit.messageHandlers.tcee;
      const antes = tcee.postMessage.bind(tcee);
      tcee.postMessage = (m) => {
        if (!m || m.op !== 'mesaReiniciar') return antes(m);
        window.__mesa.push(JSON.parse(JSON.stringify(m)));
        setTimeout(() => window.Nativo.respuesta({ ok: true, motor: m.motor === 'pdfium' ? 'pdfium' : 'apple',
          lienzo: m.lienzo === 'ahora' ? 'ahora' : 'capas', id: m.id }), 5);
        return undefined;
      };
    });
    const p = await ctx.newPage();
    p.on('pageerror', (e) => errores.push(`motor: ${e.message}`));
    await p.goto(`${base}#mesa`);
    await p.waitForSelector('.mesa-vacia');
    let r = await ultimo(p, 'mesaReiniciar');
    comprobar(r && r.motor === 'apple', `por defecto, la Mesa pide el visor de Apple: ${JSON.stringify(r)}`);
    comprobar(r && !('letras' in r), `0.33: la Mesa ya no pide letras (se quitaron las más negras): ${JSON.stringify(r)}`);
    comprobar(r && r.lienzo === 'capas', `0.39: por defecto, la Mesa pide el lienzo por capas: ${JSON.stringify(r)}`);
    await p.evaluate(() => window.Ajustes.abrir('mesa'));
    await p.waitForSelector('[data-aj-motor="pdfium"]');
    comprobar((await p.getAttribute('[data-aj-motor="apple"]', 'aria-pressed')) === 'true', 'Ajustes › Mesa: el motor elegido es el de Apple');
    comprobar(!(await p.$('[data-aj-letras]')), '0.33: Ajustes › Mesa ya no tiene la fila Letras');
    comprobar(!(await p.$('[data-aj-recargar]')), 'Ajustes › Mesa: sin cambios, no pide recargar');
    await p.click('[data-aj-motor="pdfium"]');
    await p.waitForSelector('[data-aj-recargar]');
    comprobar((await p.evaluate(() => localStorage.getItem('tcee.mesaMotor'))) === '"pdfium"', 'Ajustes › Mesa: elegir PDFium se guarda en este Mac');
    comprobar(/Ahora la Mesa usa el de Apple/.test(await p.textContent('.aj-nota')), 'Ajustes › Mesa: dice que se aplica al recargar');
    await Promise.all([p.waitForNavigation(), p.click('[data-aj-recargar]')]);
    await p.waitForSelector('.mesa-vacia');
    await espera(p);
    r = await ultimo(p, 'mesaReiniciar');
    comprobar(r && r.motor === 'pdfium', `tras recargar, la Mesa pide el visor de prueba: ${JSON.stringify(r)}`);
    await p.click('[data-mesa="abrir"]');
    await p.waitForSelector('.mesa-pestana.activa');
    await panel(p, 'miniaturas');
    await espera(p);
    const mm = await ultimo(p, 'mesaMarco');
    comprobar(!/aún no tiene miniaturas/.test(await p.textContent('.mesa-lado')) && mm && mm.lado && mm.lado.ancho > 0,
      `con el visor de prueba (0.28), las miniaturas también las pone la envoltura en el panel: ${JSON.stringify(mm)}`);
    await p.evaluate(() => window.Ajustes.abrir('mesa'));
    await p.waitForSelector('[data-aj-motor="pdfium"][aria-pressed="true"]');
    comprobar(/Ahora la Mesa usa el de prueba con PDFium, con el lienzo por capas/.test(await p.textContent('.aj-nota')) && !(await p.$('[data-aj-recargar]')),
      'Ajustes › Mesa: dice que la Mesa ya usa el de prueba, con el lienzo por capas (0.39: el de siempre)');
    await p.screenshot({ path: path.join(salida, 'ajustes-motor.png') });
    // 0.37: el lienzo, igual que el motor: se guarda en este Mac y se aplica al recargar (mesaReiniciar {lienzo}). Desde la
    // 0.39, por capas es el de siempre y el de antes queda de reserva
    comprobar((await p.getAttribute('[data-aj-lienzo="capas"]', 'aria-pressed')) === 'true', 'Ajustes › Mesa: el lienzo elegido es por capas (0.39)');
    comprobar(/Por capas/.test(await p.textContent('[data-aj-lienzo="capas"]')) && /de reserva/.test(await p.textContent('[data-aj-lienzo="ahora"]')),
      'Ajustes › Mesa: «Por capas» y «El de antes (de reserva)»');
    await p.click('[data-aj-lienzo="ahora"]');
    await p.waitForSelector('[data-aj-recargar]');
    comprobar((await p.evaluate(() => localStorage.getItem('tcee.mesaLienzo'))) === '"ahora"', 'Ajustes › Mesa: elegir el de antes se guarda en este Mac');
    await Promise.all([p.waitForNavigation(), p.click('[data-aj-recargar]')]);
    await p.waitForSelector('.mesa-pestana, .mesa-vacia');      // el documento abierto antes vuelve solo
    await espera(p);
    r = await ultimo(p, 'mesaReiniciar');
    comprobar(r && r.motor === 'pdfium' && r.lienzo === 'ahora', `tras recargar, la Mesa pide el lienzo de antes: ${JSON.stringify(r)}`);
    await p.evaluate(() => window.Ajustes.abrir('mesa'));
    await p.waitForSelector('[data-aj-lienzo="ahora"][aria-pressed="true"]');
    comprobar(/con el lienzo de antes/.test(await p.textContent('.aj-nota')) && !(await p.$('[data-aj-recargar]')),
      'Ajustes › Mesa: dice que la Mesa usa el lienzo de antes');
    await p.screenshot({ path: path.join(salida, 'ajustes-lienzo.png') });
    // y vuelta a por capas, el de siempre
    await p.click('[data-aj-lienzo="capas"]');
    await p.waitForSelector('[data-aj-recargar]');
    await Promise.all([p.waitForNavigation(), p.click('[data-aj-recargar]')]);
    await p.waitForSelector('.mesa-pestana, .mesa-vacia');
    await espera(p);
    r = await ultimo(p, 'mesaReiniciar');
    comprobar(r && r.lienzo === 'capas' && (await p.evaluate(() => localStorage.getItem('tcee.mesaLienzo'))) === '"capas"',
      `y de vuelta, por capas: ${JSON.stringify(r)}`);

    // 0.50, con el visor propio: el menú de una marca pulsada, encima del renglón pulsado y centrado donde se pulsó (el
    // usuario, 21/12/2026); sin el punto (el visor de Apple), encima de toda la marca
    await p.waitForSelector('.mesa-pestana.activa');
    const ev = (e) => p.evaluate((x) => window.PantallaMesa.evento(x), e);
    const pulsada = (marca, punto) => ev(Object.assign({ tipo: 'marcaPulsada', doc: 1, marca, escala: 1.5, pantalla: { x: 220, y: 300, ancho: 0, alto: 0 } },
      punto ? { punto } : {}));
    await pulsada('acrobat-1', { pagina: 2, x: 150, y: 506 });
    await espera(p);
    let me = await ultimo(p, 'mesaMenu');
    comprobar(me && me.mostrar && JSON.stringify(me.ancla) === JSON.stringify({ pagina: 2, x: 149.5, y: 500, ancho: 1, alto: 13 }),
      `0.50: el menú de una marca, encima del renglón pulsado y centrado donde se pulsó: ${JSON.stringify(me && me.ancla)}`);
    await ev({ tipo: 'seleccion', doc: 1, texto: 'El canal del tipo de interés afecta a la inversión', zona: false,
      lineas: [{ pagina: 3, x: 72, y: 600, ancho: 300, alto: 14 }, { pagina: 3, x: 72, y: 585, ancho: 200, alto: 14 }],
      ancla: { pagina: 3, x: 72, y: 585, ancho: 300, alto: 29 }, pantalla: { x: 300, y: 160, ancho: 300, alto: 30 } });
    await espera(p);
    await ev({ tipo: 'menu', accion: 'resaltador' });
    await espera(p);
    const nueva = (await ultimo(p, 'mesaMarcar')).marca.id;
    await pulsada(nueva, { pagina: 3, x: 100, y: 590 });
    await espera(p);
    const abajo = (await ultimo(p, 'mesaMenu')).ancla;
    await pulsada(nueva, { pagina: 3, x: 500, y: 640 });
    await espera(p);
    const arriba = (await ultimo(p, 'mesaMenu')).ancla;
    await pulsada(nueva, null);
    await espera(p);
    const entera = (await ultimo(p, 'mesaMenu')).ancla;
    comprobar(abajo.y === 585 && abajo.x === 99.5 && arriba.y === 600 && arriba.x === 371.5
      && JSON.stringify(entera) === JSON.stringify({ pagina: 3, x: 72, y: 585, ancho: 300, alto: 29 }),
      `0.50: en una marca de dos renglones, el pulsado (fuera de ellos, el más cercano, sin salirse de él); sin el punto, toda la marca: ${JSON.stringify({ abajo, arriba, entera })}`);

    // ⌘S guarda sin el interruptor de prueba, en una copia junto al original (la envoltura contesta con ella), y la pestaña pasa
    // a ser la copia; lo cambiado mientras se guarda (el color de la nueva y una del PDF borrada) sigue sin guardar
    const ruta = '/Users/prueba/Bibliografía/The Channels of Monetary Transmission -- MISHKIN (1996) (copia Mesa).pdf';
    await p.evaluate((x) => { window.__guardarComo = { copia: true, ruta: x, titulo: x.split('/').pop().replace(/\.pdf$/, '') }; window.__esperaGuardar = 400; }, ruta);
    await p.evaluate(() => { if (document.activeElement) document.activeElement.blur(); });
    await p.keyboard.press('Meta+s');
    await espera(p, 60);
    const g1 = await ultimo(p, 'mesaGuardar');
    comprobar(g1 && g1.poner.some((x) => x.id === nueva) && !(await p.evaluate(() => window.TCEE_PRUEBA_GUARDA)),
      `0.50: con el visor propio, ⌘S guarda (sin el interruptor de prueba): ${JSON.stringify(g1 && g1.poner.map((x) => x.id))}`);
    await pulsada(nueva, { pagina: 3, x: 100, y: 590 });
    await ev({ tipo: 'menu', accion: 'resaltador', color: 'verde' });
    await pulsada('acrobat-3', { pagina: 6, x: 100, y: 385 });
    await ev({ tipo: 'menu', accion: 'borrar' });
    await espera(p, 600);
    comprobar(/\(copia Mesa\)/.test(await p.textContent('.mesa-pestana.activa .mesa-p-titulo'))
      && (await p.evaluate(() => JSON.parse(localStorage.getItem('tcee.mesaDocs') || '[]').some((d) => / \(copia Mesa\)\.pdf$/.test(d.ruta || ''))))
      && /Guardado en «.*\(copia Mesa\)\.pdf», junto al original, que no se ha tocado\. Lo cambiado mientras se guardaba sigue sin guardar/.test(await p.textContent('.mesa-estado')),
      `0.50: tras guardar, la pestaña es la copia (y así se recuerda) y lo dice: ${await p.textContent('.mesa-pestana.activa .mesa-p-titulo')} · ${await p.textContent('.mesa-estado')}`);
    comprobar(!!(await p.$('.mesa-pestana.activa .mesa-p-cambios')), '0.50: lo cambiado mientras se guardaba sigue sin guardar (el punto de la pestaña)');
    // las marcas que vuelve a leer el visor propio del fichero guardado: la borrada no vuelve
    await ev({ tipo: 'marcas', doc: 1, marcas: [{ id: 'acrobat-3', tipo: 'subrayado', clase: 'Underline', color: '#2B8A3E',
      lineas: [{ pagina: 6, x: 72, y: 380, ancho: 120, alto: 13 }], texto: 'el canal del crédito', comentario: '', autor: '' }] });
    await espera(p);
    await p.evaluate(() => { window.__esperaGuardar = 0; window.__guardarComo = { copia: false, ruta: 'x', titulo: 'x' }; });
    await p.keyboard.press('Meta+s');
    await espera(p, 200);
    const g2 = await ultimo(p, 'mesaGuardar');
    comprobar(g2 && g2 !== g1 && g2.poner.length === 1 && g2.poner[0].id === nueva && g2.poner[0].color === '#6FCF97'
      && g2.quitar.join(',') === 'acrobat-3' && !(await p.$('.mesa-pestana.activa .mesa-p-cambios'))
      && /Guardado en el PDF\./.test(await p.textContent('.mesa-estado')),
      `0.50: el siguiente ⌘S manda solo lo cambiado mientras tanto (y la borrada no volvió): ${JSON.stringify(g2 && { poner: g2.poner.map((x) => `${x.id}:${x.color}`), quitar: g2.quitar })}`);

    // 0.50.1: salir de la app o recargarla con marcas sin guardar. Lo pide la envoltura (TCEE.swift, preguntarAntesDe):
    // PantallaMesa.hayCambios() y, si hay, antesDeSalir(motivo), que hace la pregunta de cerrar una pestaña, una por documento
    // con cambios, y contesta true (se sigue) o false (Cancelar, o no se pudo guardar)
    const hay = () => p.evaluate(() => window.PantallaMesa.hayCambios());
    const nGuardar = async () => (await ops(p, 'mesaGuardar')).length;
    const salir = (motivo) => p.evaluate((x) => { window.__salir = undefined; window.PantallaMesa.antesDeSalir(x).then((v) => { window.__salir = v; }); }, motivo);
    const resultado = async () => { await p.waitForFunction(() => window.__salir !== undefined); return p.evaluate(() => window.__salir); };
    // cada pregunta nueva se apunta (data-visto) para no confundirla con la anterior, que se va justo antes
    const pregunta = async () => {
      const h = await p.waitForSelector('.mesa-dlg[data-modo="cerrar"]:not([data-visto])');
      return h.evaluate((x) => { x.dataset.visto = '1'; return { titulo: x.querySelector('h2').textContent, texto: x.querySelector('.mesa-dlg-texto').textContent }; });
    };
    const contestar = (b) => p.click(`.mesa-dlg[data-modo="cerrar"][data-visto] [data-dlg="${b}"]`);
    const marcarEn = async (doc) => {
      await ev({ tipo: 'seleccion', doc, texto: 'Otra frase para salir', zona: false, lineas: [{ pagina: 4, x: 72, y: 500, ancho: 200, alto: 14 }],
        ancla: { pagina: 4, x: 72, y: 500, ancho: 200, alto: 14 }, pantalla: { x: 300, y: 160, ancho: 200, alto: 16 } });
      await espera(p);
      await ev({ tipo: 'menu', accion: 'resaltador' });
      await espera(p);
    };
    const sinNada = await p.evaluate(async () => ({ hay: window.PantallaMesa.hayCambios(), sigue: await window.PantallaMesa.antesDeSalir('salir') }));
    comprobar(sinNada.hay === false && sinNada.sigue === true && !(await p.$('.mesa-dlg')),
      `0.50.1: sin nada que guardar, salir no pregunta: ${JSON.stringify(sinNada)}`);
    await marcarEn(1);
    comprobar(await hay(), '0.50.1: con una marca sin guardar, hayCambios() es true');
    let antesGuardar = await nGuardar();
    await salir('salir');
    let q = await pregunta();
    comprobar(/^¿Guardar las marcas de «.*MISHKIN \(1996\).*»\?$/.test(q.titulo) && q.texto === 'Si no las guardas, los cambios en sus marcas se pierden al cerrar la app.',
      `0.50.1: al salir, la pregunta de cerrar una pestaña, con «al cerrar la app»: ${JSON.stringify(q)}`);
    await p.screenshot({ path: path.join(salida, 'salir-sin-guardar.png') });
    await contestar('cancelar');
    comprobar((await resultado()) === false && (await nGuardar()) === antesGuardar && await hay() && !(await p.$('.mesa-dlg')),
      '0.50.1: Cancelar: no se sale (false) y no se guarda nada');
    await salir('recargar');
    q = await pregunta();
    comprobar(q.texto === 'Si no las guardas, los cambios en sus marcas se pierden al recargar la app.',
      `0.50.1: al recargar, «al recargar la app»: ${JSON.stringify(q)}`);
    await contestar('descartar');
    comprobar((await resultado()) === true && (await nGuardar()) === antesGuardar,
      '0.50.1: No guardar: se sigue (true) sin guardar');
    await p.evaluate(() => { window.__guardarComo = { ok: false, codigo: 'prueba', error: 'No se ha podido guardar (prueba).' }; });
    await salir('salir');
    await pregunta();
    await contestar('guardar');
    comprobar((await resultado()) === false && (await nGuardar()) === antesGuardar + 1 && await hay(),
      '0.50.1: Guardar, si no se puede guardar: no se sale (false), como Cancelar');
    await p.evaluate(() => { window.__guardarComo = { copia: false, ruta: 'x', titulo: 'x' }; });
    antesGuardar = await nGuardar();
    await salir('salir');
    await pregunta();
    await contestar('guardar');
    const r4 = await resultado();
    const gs = await ultimo(p, 'mesaGuardar');
    comprobar(r4 === true && (await nGuardar()) === antesGuardar + 1 && gs.doc === 1 && gs.poner.length === 1 && !(await hay()),
      `0.50.1: Guardar: se guarda (mesaGuardar), se sigue (true) y ya no hay cambios: ${JSON.stringify(gs && gs.poner.map((x) => x.id))}`);
    // dos documentos con cambios, desde otra sección: la Mesa vuelve a la vista y pregunta por cada uno, en el orden de las
    // pestañas, con el suyo delante
    await marcarEn(1);
    await ev({ tipo: 'soltar', rutas: ['/Users/prueba/Descargas/Informe BCE.pdf'] });
    await p.waitForFunction(() => document.querySelectorAll('.mesa-pestana').length === 2);
    const segundo = await p.evaluate(() => window.PantallaMesa.resumen().activa);
    const idSegundo = Number(await p.getAttribute('.mesa-pestana.activa', 'data-doc'));
    await marcarEn(idSegundo);
    // a Relaciones, que se pinta en el acto (Temas carga el temario la primera vez, y dejarla antes de que acabe ya daba un
    // error en la consola, de temas.js)
    await p.evaluate(() => { location.hash = '#relaciones'; });
    await p.waitForFunction(() => !document.querySelector('.mesa') && !!document.querySelector('.vacia h1'));
    antesGuardar = await nGuardar();
    await salir('salir');
    const q1 = await pregunta();
    const mostrado1 = (await ultimo(p, 'mesaMostrar')).doc;
    const enMesa = await p.evaluate(() => location.hash.startsWith('#mesa') && !!document.querySelector('.mesa'));
    await contestar('descartar');
    const q2 = await pregunta();
    const mostrado2 = (await ultimo(p, 'mesaMostrar')).doc;
    await contestar('guardar');
    const r5 = await resultado();
    const g3 = await ultimo(p, 'mesaGuardar');
    comprobar(enMesa && /MISHKIN/.test(q1.titulo) && mostrado1 === 1 && q2.titulo === `¿Guardar las marcas de «${segundo}»?` && mostrado2 === idSegundo
      && idSegundo !== 1 && r5 === true && (await nGuardar()) === antesGuardar + 1 && g3.doc === idSegundo
      && !!(await p.$('.mesa-pestana[data-doc="1"] .mesa-p-cambios')) && !(await p.$(`.mesa-pestana[data-doc="${idSegundo}"] .mesa-p-cambios`)),
      `0.50.1: dos documentos con cambios, desde otra sección: la Mesa vuelve y pregunta por cada uno, en orden y con el suyo delante: ${JSON.stringify({ enMesa, q1: q1.titulo, mostrado1, q2: q2.titulo, mostrado2, guardado: g3 && g3.doc, r5 })}`);
    // 0.51: «Recargar ahora» de Ajustes › Mesa, con marcas sin guardar (las del primero), hace la misma pregunta que ⌘R, con
    // los ajustes cerrados (antes recargaba sin preguntar y se perdían); Cancelar no recarga
    await p.evaluate(() => { window.__sinRecargar = true; window.Ajustes.abrir('mesa'); });
    await p.click('[data-aj-lienzo="ahora"]');
    await p.waitForSelector('[data-aj-recargar]');
    await p.click('[data-aj-recargar]');
    const q6 = await pregunta();
    const ajustesCerrados = await p.evaluate(() => !window.Ajustes.abierta());
    await contestar('cancelar');
    await espera(p);
    comprobar(ajustesCerrados && /se pierden al recargar la app/.test(q6.texto) && (await p.evaluate(() => window.__sinRecargar === true)) && await hay(),
      `0.51: «Recargar ahora» de Ajustes › Mesa, con marcas sin guardar, pregunta como ⌘R (con los ajustes cerrados) y Cancelar no recarga: ${JSON.stringify({ ajustesCerrados, q6: q6.texto })}`);

    // 0.52: deshacer y rehacer, con el visor propio. Cada pestaña lleva su historial: un paso por cambio de una marca; ⌘Z y ⇧⌘Z
    // lo recorren (y Edición › Deshacer y Rehacer, con su nombre: mesaHistorial); escribiendo en un campo, ⌘Z es de lo escrito.
    // Un documento con las marcas de Acrobat y Vista Previa del de MISHKIN (la envoltura imitada se las da por su nombre)
    {
      await p.evaluate(() => { window.__sinRecargar = false; window.__guardarComo = { copia: false, ruta: 'x', titulo: 'x' }; window.__esperaGuardar = 0; });
      const pestanasAntes = (await p.$$('.mesa-pestana')).length;
      await ev({ tipo: 'soltar', rutas: ['/Users/prueba/Bibliografía/Deshacer -- MISHKIN (1996).pdf'] });
      await p.waitForFunction((n) => document.querySelectorAll('.mesa-pestana').length === n + 1, pestanasAntes);
      await espera(p);
      const idD = Number(await p.getAttribute('.mesa-pestana.activa', 'data-doc'));
      const pasos = () => p.evaluate(() => window.PantallaMesa.resumen());
      const zeta = async (con = '') => { await p.evaluate(() => { if (document.activeElement) document.activeElement.blur(); }); await p.keyboard.press(`${con}Meta+z`); await espera(p, 90); };
      const estado = () => p.textContent('.mesa-estado');
      const sucia = async () => !!(await p.$('.mesa-pestana.activa .mesa-p-cambios'));
      const pulsadaD = (marca, punto) => ev({ tipo: 'marcaPulsada', doc: idD, marca, escala: 1.5, pantalla: { x: 220, y: 300, ancho: 0, alto: 0 }, punto });
      const resaltarD = async (texto, pagina, y) => {
        await ev({ tipo: 'seleccion', doc: idD, texto, zona: false, lineas: [{ pagina, x: 72, y, ancho: 220, alto: 14 }],
          ancla: { pagina, x: 72, y, ancho: 220, alto: 14 }, pantalla: { x: 300, y: 160, ancho: 220, alto: 16 } });
        await espera(p);
        await ev({ tipo: 'menu', accion: 'resaltador' });
        await espera(p);
        return (await ultimo(p, 'mesaMarcar')).marca;
      };
      const VERBO_TIPO = { resaltado: 'Resaltar', subrayado: 'Subrayar', tachado: 'Tachar' };
      const h0 = await ultimo(p, 'mesaHistorial');
      comprobar(h0 && h0.activo === true && h0.deshacer === '' && h0.rehacer === '',
        `0.52: con un documento a la vista, la página dice a la envoltura que ⌘Z es de la Mesa, sin nada que deshacer: ${JSON.stringify(h0)}`);
      const hecha = await resaltarD('Una frase para deshacer', 5, 300);
      const h1 = await ultimo(p, 'mesaHistorial');
      comprobar(h1.deshacer === VERBO_TIPO[hecha.tipo] && h1.rehacer === '' && await sucia(),
        `0.52: una marca nueva es un paso, con su nombre para el menú: ${JSON.stringify(h1)}`);
      let n0 = (await ops(p, 'mesaQuitarMarca')).length;
      await zeta();
      const q1 = await ultimo(p, 'mesaQuitarMarca');
      const de1 = await ultimo(p, 'mesaDestacar');
      const h2 = await ultimo(p, 'mesaHistorial');
      comprobar((await ops(p, 'mesaQuitarMarca')).length === n0 + 1 && q1.marca === hecha.id && q1.doc === idD && !(await sucia())
        && (await estado()) === `Deshecho: ${VERBO_TIPO[hecha.tipo]}.` && h2.deshacer === '' && h2.rehacer === VERBO_TIPO[hecha.tipo]
        && de1 && de1.doc === idD && de1.marca === '' && de1.pagina === 5 && de1.y === 300,
        `0.52: ⌘Z deshace la marca recién hecha (el documento, otra vez sin cambios), lo dice y enseña dónde estaba: ${JSON.stringify({ q1, de1, h2, estado: await estado() })}`);
      n0 = (await ops(p, 'mesaMarcar')).length;
      await zeta('Shift+');
      const r1 = await ultimo(p, 'mesaMarcar');
      const de2 = await ultimo(p, 'mesaDestacar');
      comprobar((await ops(p, 'mesaMarcar')).length === n0 + 1 && r1.marca.id === hecha.id && JSON.stringify(r1.marca.lineas) === JSON.stringify(hecha.lineas)
        && r1.marca.color === hecha.color && r1.marca.tipo === hecha.tipo && await sucia() && (await estado()) === `Rehecho: ${VERBO_TIPO[hecha.tipo]}.`
        && de2.marca === hecha.id && (await pasos()).deshacer === 1 && (await pasos()).rehacer === 0,
        `0.52: ⇧⌘Z la rehace igual (el mismo id, sitio y color) y la marca lleva su contorno un momento: ${JSON.stringify({ r1: r1.marca, de2 })}`);

      // una marca del PDF que vuelve justo a como está en el fichero deja de contar como cambiada: la envoltura la pinta otra vez
      // como allí (mesaRestaurarMarca), sin dibujarla de nuevo
      await pulsadaD('acrobat-1', { pagina: 2, x: 150, y: 506 });
      await ev({ tipo: 'menu', accion: 'resaltador', color: 'azul' });
      await espera(p);
      const cambio = await ultimo(p, 'mesaMarcar');
      const h3 = await ultimo(p, 'mesaHistorial');
      n0 = (await ops(p, 'mesaRestaurarMarca')).length;
      const n1 = (await ops(p, 'mesaMarcar')).length;
      await zeta();
      const rest1 = await ultimo(p, 'mesaRestaurarMarca');
      await panel(p, 'marcas');
      comprobar(cambio.marca.id === 'acrobat-1' && cambio.marca.color === '#56CCF2' && h3.deshacer === 'Cambiar el color'
        && (await ops(p, 'mesaRestaurarMarca')).length === n0 + 1 && rest1.marca === 'acrobat-1' && rest1.doc === idD
        && (await ops(p, 'mesaMarcar')).length === n1 && !!(await p.$('.mesa-marca[data-marca="acrobat-1"]'))
        && !(await p.$('.mesa-marca[data-marca="acrobat-1"] .mesa-marca-nueva')),
        `0.52: deshacer el color de una marca del PDF la deja como en el fichero: ya no cuenta como cambiada y la envoltura la pinta como allí: ${JSON.stringify({ h3, rest1 })}`);
      // borrar una del PDF y deshacerlo: vuelve tal cual (también una de otro programa, un trazo a mano)
      const marcasAntes = (await pasos()).marcas;
      await pulsadaD('acrobat-3', { pagina: 6, x: 100, y: 385 });
      await ev({ tipo: 'menu', accion: 'borrar' });
      await espera(p);
      await pulsadaD('tinta-1', { pagina: 8, x: 120, y: 120 });
      await ev({ tipo: 'menu', accion: 'borrar' });
      await espera(p);
      const h4 = await ultimo(p, 'mesaHistorial');
      const borradas = (await pasos()).marcas;
      await zeta();
      const rest2 = await ultimo(p, 'mesaRestaurarMarca');
      await zeta();
      const rest3 = await ultimo(p, 'mesaRestaurarMarca');
      comprobar(h4.deshacer === 'Borrar' && borradas === marcasAntes - 2 && rest2.marca === 'tinta-1' && rest3.marca === 'acrobat-3'
        && (await pasos()).marcas === marcasAntes && !!(await p.$('.mesa-marca[data-marca="acrobat-3"]')) && !!(await p.$('.mesa-marca[data-marca="tinta-1"]'))
        && !(await p.$('.mesa-marca[data-marca="acrobat-3"] .mesa-marca-nueva')) && (await estado()) === 'Deshecho: Borrar.',
        `0.52: deshacer dos borrados de marcas del PDF (una de otro programa) las devuelve, del último al primero, como en el fichero: ${JSON.stringify({ h4, rest2: rest2.marca, rest3: rest3.marca })}`);

      // una nota nueva (un paso, con su ventanita) y su arrastre: deshacer el arrastre la devuelve adonde estaba
      await ev({ tipo: 'herramienta', boton: 'comentario' });
      await ev({ tipo: 'clicNota', doc: idD, pagina: 4, x: 300, y: 600, pantalla: { x: 400, y: 300, ancho: 0, alto: 0 } });
      await p.waitForSelector('.mesa-dlg[data-modo="comentario"] textarea');
      await p.fill('.mesa-dlg textarea', 'Nota para deshacer');
      await p.click('.mesa-dlg [data-dlg="guardar"]');
      await p.waitForSelector('.mesa-dlg', { state: 'detached' });
      await espera(p);
      const notaM = await ultimo(p, 'mesaMarcar');
      const hNota = await ultimo(p, 'mesaHistorial');
      await ev({ tipo: 'marcaMovida', doc: idD, marca: notaM.marca.id, caja: { pagina: 4, x: 340, y: 540, ancho: 20, alto: 20 }, ancho: false });
      await espera(p);
      const hMovida = await ultimo(p, 'mesaHistorial');
      n0 = (await ops(p, 'mesaMarcar')).length;
      await zeta();
      const vuelta = await ultimo(p, 'mesaMarcar');
      comprobar(hNota.deshacer === 'Nueva nota' && hMovida.deshacer === 'Mover la nota' && (await ops(p, 'mesaMarcar')).length === n0 + 1
        && vuelta.marca.id === notaM.marca.id && JSON.stringify(vuelta.marca.lineas) === JSON.stringify(notaM.marca.lineas)
        && vuelta.marca.comentario === 'Nota para deshacer',
        `0.52: deshacer el arrastre de una nota la manda a la envoltura con el sitio de antes: ${JSON.stringify({ hNota, hMovida, antes: notaM.marca.lineas, vuelta: vuelta.marca.lineas })}`);
      n0 = (await ops(p, 'mesaQuitarMarca')).length;
      await zeta();
      comprobar((await ultimo(p, 'mesaQuitarMarca')).marca === notaM.marca.id && (await ops(p, 'mesaQuitarMarca')).length === n0 + 1
        && (await pasos()).rehacer === 2,
        '0.52: y deshacer la nota nueva la quita entera (con su texto: hacerla y escribirla fue un paso)');

      // escribiendo en una ventanita, ⌘Z es de lo escrito (lo deshace el Mac), no de las marcas; la envoltura lo sabe
      await pulsadaD('acrobat-1', { pagina: 2, x: 150, y: 506 });
      await ev({ tipo: 'menu', accion: 'comentario' });
      await p.waitForSelector('.mesa-dlg[data-modo="comentario"] textarea');
      await espera(p);
      const hDialogo = await ultimo(p, 'mesaHistorial');
      const antesDialogo = await pasos();
      n0 = (await ops(p)).length;
      await p.keyboard.press('Meta+z');
      await espera(p, 90);
      const opsDialogo = (await ops(p)).slice(n0).map((x) => x.op);
      const menuDialogo = await p.evaluate(() => window.PantallaMesa.deshacer());
      comprobar(hDialogo.activo === false && JSON.stringify(await pasos()) === JSON.stringify(antesDialogo) && menuDialogo === false
        && !opsDialogo.some((o) => ['mesaQuitarMarca', 'mesaMarcar', 'mesaRestaurarMarca'].includes(o)),
        `0.52: con una ventanita abierta, ⌘Z no toca las marcas (deshace lo escrito en ella) y el menú tampoco: ${JSON.stringify({ hDialogo, opsDialogo })}`);
      await p.click('.mesa-dlg [data-dlg="cancelar"]');
      await p.waitForSelector('.mesa-dlg', { state: 'detached' });
      await espera(p);
      // lo mismo con el foco en el buscador; fuera de él, Edición › Rehacer de la app lo hace la Mesa
      await p.focus('.mesa-buscar input');
      await espera(p);
      const hBuscador = await ultimo(p, 'mesaHistorial');
      const menuBuscador = await p.evaluate(() => window.PantallaMesa.rehacer());
      await p.evaluate(() => document.activeElement.blur());
      await espera(p);
      const hFuera = await ultimo(p, 'mesaHistorial');
      n0 = (await ops(p, 'mesaMarcar')).length;
      const menuFuera = await p.evaluate(() => window.PantallaMesa.rehacer());
      await espera(p, 90);
      comprobar(hBuscador.activo === false && menuBuscador === false && hFuera.activo === true && hFuera.rehacer === 'Nueva nota'
        && menuFuera === true && (await ops(p, 'mesaMarcar')).length === n0 + 1 && (await estado()) === 'Rehecho: Nueva nota.',
        `0.52: escribiendo en el buscador, tampoco; sin el foco en un campo, el menú de la app rehace en la Mesa: ${JSON.stringify({ hBuscador, hFuera })}`);
      // lo que se hace después de deshacer borra lo que se podía rehacer
      const otra = await resaltarD('Otra frase después de deshacer', 5, 200);
      const h5 = await ultimo(p, 'mesaHistorial');
      comprobar(h5.deshacer === VERBO_TIPO[otra.tipo] && h5.rehacer === '' && (await pasos()).rehacer === 0,
        `0.52: un cambio nuevo después de deshacer borra lo que se podía rehacer: ${JSON.stringify(h5)}`);

      // el historial es de cada pestaña: en otra, ⌘Z deshace lo suyo
      const pasosD = await pasos();
      await p.click('.mesa-pestana[data-doc="1"]');
      await espera(p);
      const hOtra = await ultimo(p, 'mesaHistorial');
      n0 = (await ops(p, 'mesaQuitarMarca')).length;
      await zeta();
      const qOtra = await ultimo(p, 'mesaQuitarMarca');
      await p.click(`.mesa-pestana[data-doc="${idD}"]`);
      await espera(p);
      const hVuelta = await ultimo(p, 'mesaHistorial');
      comprobar(hOtra.deshacer === 'Resaltar' && (await ops(p, 'mesaQuitarMarca')).length === n0 + 1 && qOtra.doc === 1
        && hVuelta.deshacer === h5.deshacer && JSON.stringify(await pasos()) === JSON.stringify(pasosD),
        `0.52: el historial es de cada pestaña: en otra, ⌘Z deshace lo suyo y el de esta sigue igual: ${JSON.stringify({ hOtra, qOtra: qOtra.doc, hVuelta })}`);

      // guardar no borra el historial (a diferencia de Acrobat): deshacer lo guardado deja cambios sin guardar, y el siguiente
      // ⌘S los guarda
      await p.evaluate(() => { if (document.activeElement) document.activeElement.blur(); });
      await p.keyboard.press('Meta+s');
      await espera(p, 200);
      const limpia = !(await sucia());
      n0 = (await ops(p, 'mesaQuitarMarca')).length;
      await zeta();
      const q6 = await ultimo(p, 'mesaQuitarMarca');
      const sucia6 = await sucia();
      await p.keyboard.press('Meta+s');
      await espera(p, 200);
      const g6 = await ultimo(p, 'mesaGuardar');
      comprobar(limpia && q6.marca === otra.id && (await ops(p, 'mesaQuitarMarca')).length === n0 + 1 && sucia6
        && g6.doc === idD && g6.quitar.includes(otra.id) && !g6.poner.some((x) => x.id === otra.id) && !(await sucia()),
        `0.52: después de guardar, ⌘Z deshace lo guardado (la pestaña, otra vez con cambios) y el siguiente ⌘S lo quita del PDF: ${JSON.stringify(g6 && { poner: g6.poner.map((x) => x.id), quitar: g6.quitar })}`);
      n0 = (await ops(p, 'mesaMarcar')).length;
      await zeta('Shift+');
      const r6 = await ultimo(p, 'mesaMarcar');
      comprobar(r6.marca.id === otra.id && (await ops(p, 'mesaMarcar')).length === n0 + 1 && await sucia(),
        '0.52: y rehacerlo la vuelve a poner, como nueva (ya no está en el PDF)');
      // una de otro programa quitada del PDF al guardar no se puede volver a hacer: lo dice y el paso se va
      await pulsadaD('tinta-1', { pagina: 8, x: 120, y: 120 });
      await ev({ tipo: 'menu', accion: 'borrar' });
      await espera(p);
      await p.keyboard.press('Meta+s');
      await espera(p, 200);
      const antesTinta = await pasos();
      n0 = (await ops(p)).length;
      await zeta();
      const opsTinta = (await ops(p)).slice(n0).map((x) => x.op);
      comprobar(/^No se puede deshacer «Borrar»: esa marca, de otro programa, ya se quitó del PDF al guardar\.$/.test(await estado())
        && !opsTinta.some((o) => ['mesaMarcar', 'mesaRestaurarMarca'].includes(o)) && (await pasos()).deshacer === antesTinta.deshacer - 1
        && (await pasos()).rehacer === antesTinta.rehacer && !(await sucia()),
        `0.52: deshacer el borrado guardado de una marca de otro programa no se puede: lo dice y el paso se va: ${await estado()} ${JSON.stringify(opsTinta)}`);

      // hasta 500 pasos por pestaña: con 503 cambios de color, los 3 primeros se olvidan
      await p.evaluate(async (doc) => {
        const n = () => window.__mesa.filter((m) => m.op === 'mesaMarcar').length;
        for (let i = 0; i < 503; i += 1) {
          const antes = n();
          window.PantallaMesa.evento({ tipo: 'marcaPulsada', doc, marca: 'acrobat-1', escala: 1.5, pantalla: { x: 220, y: 300, ancho: 0, alto: 0 }, punto: { pagina: 2, x: 150, y: 506 } });
          window.PantallaMesa.evento({ tipo: 'menu', accion: 'resaltador', color: i % 2 ? 'verde' : 'azul' });
          while (n() === antes) await new Promise((listo) => setTimeout(listo, 2));
          await new Promise((listo) => setTimeout(listo, 10));
        }
      }, idD);
      const limite = await pasos();
      comprobar(limite.deshacer === 500 && limite.rehacer === 0 && (await ultimo(p, 'mesaHistorial')).deshacer === 'Cambiar el color',
        `0.52: hasta 500 pasos por pestaña: ${JSON.stringify(limite)}`);

      // 0.53: recortar con el visor propio: desde el menú de lo seleccionado, con 3 puntos de margen (contesta al acabar de
      // dibujarla), y con la herramienta, que lo cuenta el visor («recortado») y vuelve a Seleccionar; Ajustes › Mesa ya no
      // dice que para recortar haga falta el de Apple
      await ev({ tipo: 'seleccion', doc: idD, texto: 'Una frase para recortar', zona: false, lineas: [{ pagina: 3, x: 72, y: 400, ancho: 200, alto: 14 }],
        ancla: { pagina: 3, x: 72, y: 400, ancho: 200, alto: 14 }, pantalla: { x: 300, y: 160, ancho: 200, alto: 16 } });
      await espera(p);
      const menuRecorte = await ultimo(p, 'mesaMenu');
      await ev({ tipo: 'menu', accion: 'recortar' });
      await espera(p);
      const rc = await ultimo(p, 'mesaRecortar');
      comprobar(menuRecorte.mostrar && menuRecorte.botones.some((b) => b.id === 'recortar') && rc && rc.doc === idD && rc.pagina === 3
        && rc.x === 69 && rc.y === 397 && rc.ancho === 206 && rc.alto === 20 && /Recorte copiado como imagen/.test(await estado()),
        `0.53: con el visor propio, Recortar desde el menú de lo seleccionado manda su zona con 3 puntos de margen: ${JSON.stringify(rc)}`);
      await ev({ tipo: 'herramienta', boton: 'recortar' });
      await espera(p);
      const conRecortar = (await ultimo(p, 'mesaHerramienta')).herramienta;
      await ev({ tipo: 'recortado', doc: idD, ok: true });
      await espera(p);
      comprobar(conRecortar === 'recortar' && (await ultimo(p, 'mesaHerramienta')).herramienta === 'seleccionar' && /Recorte copiado/.test(await estado()),
        '0.53: con la herramienta Recortar del visor propio, lo recortado lo cuenta el visor y la herramienta vuelve a Seleccionar');
      await p.evaluate(() => window.Ajustes.abrir('mesa'));
      await p.waitForSelector('[data-aj-motor]');
      const ajustes = await p.evaluate(() => document.body.innerText);
      await p.evaluate(() => window.Ajustes.cerrar());
      comprobar(/Desde la 0\.53, también recorta/.test(ajustes) && !/Para recortar, de momento, el de Apple/.test(ajustes),
        '0.53: Ajustes › Mesa dice que el visor propio también recorta');
      comprobar(/Desde la 0\.54, si otro programa .* cambia el PDF abierto, se recarga solo/.test(ajustes),
        '0.54: Ajustes › Mesa dice que el PDF cambiado por otro programa se recarga solo');

      // 0.54: otro programa cambia el PDF abierto y el visor propio lo recarga: le manda las marcas del fichero de ahora
      // («marcas» con «recarga») y el aviso «recargado». Sin cambios en la Mesa, la página se queda con las de ahora (la
      // cambiada fuera, como está ahora; la borrada fuera, fuera; la nueva de fuera, dentro) y lo dice, sin botones
      await ev({ tipo: 'soltar', rutas: ['/Users/prueba/Bibliografía/Recargar -- MISHKIN (1996).pdf'] });
      await p.waitForFunction(() => /Recargar/.test(document.querySelector('.mesa-pestana.activa .mesa-p-titulo').textContent));
      await espera(p);
      const idR = Number(await p.getAttribute('.mesa-pestana.activa', 'data-doc'));
      const MISHKIN = [
        { id: 'acrobat-1', tipo: 'resaltado', clase: 'Highlight', color: '#F5CC4A', lineas: [{ pagina: 2, x: 72, y: 500, ancho: 240, alto: 13 }], texto: 'La política monetaria actúa con retardos', comentario: 'Muy importante', autor: 'Marcelo' },
        { id: 'acrobat-2', tipo: 'resaltado', clase: 'Highlight', color: '#D6336C', lineas: [{ pagina: 6, x: 72, y: 400, ancho: 180, alto: 13 }], texto: 'tipos reales', comentario: 'Encargo para el 3.B.15: añadir este canal', autor: '' },
        { id: 'acrobat-3', tipo: 'subrayado', clase: 'Underline', color: '#2B8A3E', lineas: [{ pagina: 6, x: 72, y: 380, ancho: 120, alto: 13 }], texto: 'el canal del crédito', comentario: '', autor: '' },
        { id: 'p7-Text-500.0,700.0,520.0,720.0', tipo: 'nota', clase: 'Text', color: '#FFFF00', lineas: [{ pagina: 7, x: 500, y: 700, ancho: 20, alto: 20 }], texto: '', comentario: 'nota de Vista Previa', autor: '' },
        { id: 'tinta-1', tipo: 'otra', clase: 'Ink', color: '#E03131', lineas: [{ pagina: 8, x: 100, y: 100, ancho: 50, alto: 50 }], texto: '', comentario: '', autor: '' },
      ];
      const conCambio = (id, cambio) => MISHKIN.map((x) => (x.id === id ? Object.assign(JSON.parse(JSON.stringify(x)), cambio) : x));
      const lado = async () => { await panel(p, 'marcas'); return p.textContent('.mesa-lado'); };
      let fuera1 = conCambio('acrobat-1', { color: '#6FCF97', comentario: 'Cambiado fuera' }).filter((x) => x.id !== 'acrobat-3');
      fuera1 = fuera1.concat([{ id: 'fuera-1', tipo: 'resaltado', clase: 'Highlight', color: '#56CCF2', lineas: [{ pagina: 9, x: 72, y: 300, ancho: 100, alto: 13 }], texto: 'nuevo de fuera', comentario: 'Hecho en Acrobat', autor: '' }]);
      await ev({ tipo: 'marcas', doc: idR, marcas: fuera1, recarga: true, soloComentario: [] });
      await ev({ tipo: 'recargado', doc: idR, paginas: 12, antes: 12, sinGuardar: 0, choques: 0, perdidas: 0 });
      await espera(p);
      const l1 = await lado();
      comprobar((await estado()) === 'El PDF ha cambiado fuera de la Mesa: recargado.' && /Cambiado fuera/.test(l1) && !/Muy importante/.test(l1)
        && /Hecho en Acrobat/.test(l1) && !(await p.$('.mesa-marca[data-marca="acrobat-3"]')) && !(await sucia()),
        `0.54: recargado sin cambios en la Mesa: las marcas de ahora (cambiada, borrada y nueva fuera) y el aviso, sin botones: ${await estado()}`);
      // deshacer tras recargar parte del fichero de ahora: cambiar el color de la cambiada fuera y deshacerlo la deja como en él
      await ev({ tipo: 'marcaPulsada', doc: idR, marca: 'acrobat-1', escala: 1.5, pantalla: { x: 220, y: 300, ancho: 0, alto: 0 }, punto: { pagina: 2, x: 150, y: 506 } });
      await ev({ tipo: 'menu', accion: 'resaltador', color: 'azul' });
      await espera(p);
      const nR = (await ops(p, 'mesaRestaurarMarca')).length;
      await zeta();
      comprobar((await ops(p, 'mesaRestaurarMarca')).length === nR + 1 && (await ultimo(p, 'mesaRestaurarMarca')).marca === 'acrobat-1' && !(await sucia()),
        '0.54: tras recargar, la foto «como en el fichero» es la del fichero de ahora (deshacer la devuelve a él, sin dibujarla)');

      // con cambios sin guardar: una nueva, una del PDF con otro color, otra borrada y la nota con otro comentario; fuera
      // cambian las tres del PDF, mueven la nota y borran el trazo. Gana la Mesa, marca a marca; la nota, en su sitio de
      // ahora con el comentario de la Mesa (soloComentario); el trazo, sin cambios en la Mesa, fuera
      const nuevaR = await (async () => {
        await ev({ tipo: 'seleccion', doc: idR, texto: 'Una frase nueva', zona: false, lineas: [{ pagina: 4, x: 72, y: 300, ancho: 220, alto: 14 }],
          ancla: { pagina: 4, x: 72, y: 300, ancho: 220, alto: 14 }, pantalla: { x: 300, y: 160, ancho: 220, alto: 16 } });
        await espera(p);
        await ev({ tipo: 'menu', accion: 'resaltador' });
        await espera(p);
        return (await ultimo(p, 'mesaMarcar')).marca;
      })();
      await ev({ tipo: 'marcaPulsada', doc: idR, marca: 'acrobat-1', escala: 1.5, pantalla: { x: 220, y: 300, ancho: 0, alto: 0 }, punto: { pagina: 2, x: 150, y: 506 } });
      await ev({ tipo: 'menu', accion: 'resaltador', color: 'azul' });
      await espera(p);
      await ev({ tipo: 'marcaPulsada', doc: idR, marca: 'acrobat-2', escala: 1.5, pantalla: { x: 220, y: 300, ancho: 0, alto: 0 }, punto: { pagina: 6, x: 100, y: 405 } });
      await ev({ tipo: 'menu', accion: 'borrar' });
      await espera(p);
      const notaId = 'p7-Text-500.0,700.0,520.0,720.0';
      await ev({ tipo: 'marcaPulsada', doc: idR, marca: notaId, escala: 1.5, pantalla: { x: 220, y: 300, ancho: 0, alto: 0 }, punto: { pagina: 7, x: 505, y: 705 }, doble: true });
      await p.waitForSelector('.mesa-dlg textarea');
      await p.fill('.mesa-dlg textarea', 'nota de la Mesa');
      await p.click('[data-dlg="guardar"]');
      await p.waitForSelector('.mesa-dlg', { state: 'detached' });
      await espera(p);
      const antesFuera = await sucia();
      let fuera2 = conCambio('acrobat-1', { color: '#E03131', comentario: 'Otra vez fuera' });
      fuera2 = fuera2.map((x) => (x.id === 'acrobat-2' ? Object.assign({}, x, { comentario: 'Cambiado fuera' }) : x));
      fuera2 = fuera2.map((x) => (x.id === notaId ? Object.assign({}, x, { lineas: [{ pagina: 7, x: 400, y: 650, ancho: 20, alto: 20 }] }) : x));
      fuera2 = fuera2.filter((x) => x.id !== 'tinta-1');
      await ev({ tipo: 'marcas', doc: idR, marcas: fuera2, recarga: true, soloComentario: [notaId] });
      await ev({ tipo: 'recargado', doc: idR, paginas: 12, antes: 12, sinGuardar: 4, choques: 2, perdidas: 0 });
      await espera(p);
      const l2 = await lado();
      comprobar(antesFuera && await sucia() && (await estado()) === 'El PDF ha cambiado fuera de la Mesa: recargado. Tus marcas sin guardar siguen. 2 marcas cambiadas también fuera se quedan como en la Mesa.'
        && !!(await p.$(`.mesa-marca[data-marca="${nuevaR.id}"]`)) && !/Otra vez fuera/.test(l2) && !(await p.$('.mesa-marca[data-marca="acrobat-2"]'))
        && /nota de la Mesa/.test(l2) && !(await p.$('.mesa-marca[data-marca="tinta-1"]')),
        `0.54: recargado con marcas sin guardar: siguen (gana la Mesa) y lo dice: ${await estado()}`);
      await p.evaluate(() => { window.__guardarComo = { copia: false, ruta: 'x', titulo: 'x' }; window.__esperaGuardar = 0; if (document.activeElement) document.activeElement.blur(); });
      await p.keyboard.press('Meta+s');
      await espera(p, 200);
      const gR = await ultimo(p, 'mesaGuardar');
      const nota2 = gR && gR.poner.find((x) => x.id === notaId);
      const a1 = gR && gR.poner.find((x) => x.id === 'acrobat-1');
      comprobar(gR && gR.doc === idR && gR.poner.some((x) => x.id === nuevaR.id) && a1 && a1.color === '#56CCF2'
        && nota2 && nota2.comentario === 'nota de la Mesa' && nota2.lineas[0].x === 400 && nota2.lineas[0].y === 650
        && gR.quitar.join(',') === 'acrobat-2' && !gR.poner.some((x) => x.id === 'tinta-1'),
        `0.54: el ⌘S de después guarda lo de la Mesa sobre el fichero de ahora (la nota, en su sitio nuevo con su comentario): ${JSON.stringify(gR && { poner: gR.poner.map((x) => x.id), quitar: gR.quitar })}`);

      // el aviso con las páginas cambiadas y un comentario perdido; y el de otra pestaña no se dice en esta
      await ev({ tipo: 'recargado', doc: idR, paginas: 14, antes: 12, sinGuardar: 1, choques: 0, perdidas: 1 });
      await espera(p);
      comprobar((await estado()) === 'El PDF ha cambiado fuera de la Mesa: recargado. Tus marcas sin guardar siguen. El comentario de 1 marca de otro programa, borrada fuera, se ha perdido. Ahora tiene 14 páginas (antes 12): revisa tus marcas sin guardar.'
        && /14/.test(await p.textContent('.mesa-pagina')),
        `0.54: el aviso, con las páginas de ahora y el comentario perdido: ${await estado()}`);
      await ev({ tipo: 'recargado', doc: idD, paginas: 12, antes: 12, sinGuardar: 0, choques: 0, perdidas: 0 });
      await espera(p);
      comprobar(/Ahora tiene 14 páginas/.test(await estado()), '0.54: el aviso de otra pestaña no se dice en la que se ve');
    }
    await p.evaluate(() => { window.__guardarComo = null; });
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
