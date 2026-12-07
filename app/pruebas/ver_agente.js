// El agente de un tema (js/agente.js; main/APP.md §20, 7/12/2026, de prueba). Comprueba, en claro y en oscuro:
//   - El botón «Agente» abre el panel con los tres encargos y la caja para escribirle; sin «Volver». El modelo y la potencia, detrás
//     del título «Agente» (debajo dice cuáles son).
//   - Lo escrito antes de elegir el encargo va con él. Antes de nada, su propuesta para hablarla: estructura del cuerpo, anexos, tus
//     notas, lo que le has pedido, dudas y el plan en tandas, con el botón de aprobar.
//   - Alineación en conversación: le escribes y contesta con una propuesta nueva, que dice qué ha cambiado; la anterior queda plegada.
//   - Cambiar el modelo lo deja dicho en la conversación y debajo del título.
//   - Con el plan aprobado, el distribuidor lanza cada tanda con un agente nuevo (que dice su modelo); escribirle durante las tandas
//     lo anota en el relevo.
//   - «Volver al inicio» conserva la memoria; «Retomar» vuelve donde estaba, con la conversación entera.
//   - Los agentes, a la izquierda de la nota en la barra del editor: con el panel cerrado, la burbuja cuenta los que te necesitan; la
//     lista dice en qué anda cada uno y lleva a su tema; al verlo, la burbuja se va.
//   - Se para con una decisión que dice su tanda, y se contesta escribiendo; al acabar, el resumen con lo pedido durante las tandas.
//   - Cerrar el panel o la pestaña del tema no para el agente; la lista lo vuelve a abrir.
//   - Ajustes › Agente: el modelo y la potencia de los agentes nuevos.
//   - Ningún error en la consola.
// Uso: node main/app/pruebas/ver_agente.js <carpeta TCEE> <carpeta de salida> [tema]
'use strict';
const path = require('path');
const fs = require('fs');
const { crear } = require('./servidor');

const errores = [], fallos = [];
(async () => {
  const [raiz, salida = '/tmp/app-agente', tema = '3.B.15'] = process.argv.slice(2);
  if (!raiz) { console.error('Uso: node ver_agente.js <carpeta TCEE> <carpeta de salida> [tema]'); process.exit(1); }
  fs.mkdirSync(salida, { recursive: true });
  const pw = require('playwright');
  let navegador;
  try { navegador = await pw.webkit.launch(); } catch { navegador = await pw.chromium.launch(); }
  const servidor = crear(raiz).listen(0);
  const base = `http://localhost:${servidor.address().port}/app/index.html`;
  const comprobar = (cond, texto) => { if (!cond) fallos.push(texto); else console.log(`  ✓ ${texto.split(':')[0]}`); };
  const pagina = `.ed[data-codigo="${tema}"]`;
  const ag = `${pagina} .ag`;

  for (const esquema of ['light', 'dark']) {
    const ctx = await navegador.newContext({ viewport: { width: 1440, height: 900 }, colorScheme: esquema, deviceScaleFactor: 2, reducedMotion: 'reduce' });
    await ctx.addInitScript(() => {
      Object.defineProperty(Navigator.prototype, 'platform', { get: () => 'MacIntel' });
      window.TCEE_PRUEBA_RAPIDEZ = 25;
      try { localStorage.setItem('tcee.menuOculto', 'false'); } catch { /* */ }
    });
    const p = await ctx.newPage();
    p.on('console', (m) => { if (m.type() === 'error' && !/404|Failed to load resource/.test(m.text())) errores.push(`${esquema}: ${m.text()}`); });
    p.on('pageerror', (e) => errores.push(`${esquema}: ${e.message}`));
    const foto = (nombre) => p.screenshot({ path: path.join(salida, `${nombre}${esquema === 'dark' ? '-oscuro' : ''}.png`) });
    const texto = (sel) => p.evaluate((s) => [...document.querySelectorAll(s)].map((x) => x.textContent.replace(/\s+/g, ' ').trim()).join(' | '), sel);
    const escribir = async (t) => { await p.fill(`${ag} .ag-texto`, t); await p.press(`${ag} .ag-texto`, 'Enter'); };
    const rapidez = (n) => p.evaluate((x) => { window.TCEE_PRUEBA_RAPIDEZ = x; }, n);
    const lista = async () => {   // abre la lista de agentes de la barra del editor y devuelve lo que dice
      if (await p.$eval('.ag-lista', (x) => x.hidden)) await p.click('.ag-agentes');
      await p.waitForSelector('.ag-lista:not([hidden])');
      return texto('.ag-lista');
    };
    const burbuja = () => p.$eval('.ag-burbuja', (x) => (x.hidden ? 0 : Number(x.textContent) || 0));
    console.log(esquema === 'dark' ? 'Oscuro' : 'Claro');

    await p.goto(`${base}#editor?tema=${tema}`);
    await p.waitForSelector(`${pagina} [data-accion="agente"]`, { timeout: 60000 });
    await p.waitForSelector(`${pagina} .ed-hoja .ed-bloque`, { state: 'attached', timeout: 60000 });
    comprobar((await texto(`${pagina} [data-accion="agente"]`)) === 'Agente', 'El botón se llama «Agente»');
    comprobar(await p.evaluate(() => { const a = document.querySelector('.ed-herramientas .ag-agentes'), n = document.querySelector('.ed-herramientas .ed-boton-nota');
      return !!(a && n && (a.compareDocumentPosition(n) & Node.DOCUMENT_POSITION_FOLLOWING)); }), 'Los agentes, en la barra del editor, a la izquierda de la nota');
    comprobar(!(await p.$('.lateral .ag-menu, .ag-menu')), 'Ya no hay agentes en el menú lateral');
    await p.click(`${pagina} [data-accion="agente"]`);
    await p.waitForSelector(`${ag}:not([hidden]) .ag-encargo`);
    comprobar((await p.$$eval(`${ag} .ag-encargo`, (xs) => xs.length)) === 3, 'Tres encargos: empezar, nueva ronda y en una pasada');
    comprobar(await p.$eval(`${ag} .ag-config`, (x) => x.hidden), 'El modelo y la potencia no están siempre a la vista');
    comprobar(/Opus|Fable|Sonnet|Haiku/.test(await texto(`${ag} .ag-tema`)), 'Debajo de «Agente» dice el modelo y la potencia');
    await p.click(`${ag} .ag-titulos`);
    await p.waitForSelector(`${ag} .ag-config:not([hidden])`);
    await p.waitForFunction((s) => document.querySelectorAll(`${s} .ag-modelo option`).length >= 3, ag);
    const potencias = await p.$$eval(`${ag} .ag-potencia option`, (xs) => xs.map((x) => x.textContent));
    comprobar(potencias.length === 5 && potencias.includes('Máxima'), `Al pulsar «Agente», el modelo y la potencia: ${potencias.join(', ')}`);
    comprobar(await p.$eval(`${ag} .ag-volver`, (b) => b.hidden), 'En el inicio no hay «Volver al inicio»');
    await foto('agente-encargo');
    await p.click(`${ag} .ag-titulos`);

    // lo escrito antes de elegir el encargo va con él; y, antes de nada, la propuesta para hablarla
    await p.fill(`${ag} .ag-texto`, 'Presta atención a la nota de la preparadora');
    await p.click(`${ag} .ag-encargo[data-tipo="empezar"]`);
    await p.waitForSelector(`${ag} .ag-pasos li.curso`);
    comprobar((await texto(`${ag} .ag-msg-tu`)).includes('Presta atención'), 'Lo escrito antes de elegir el encargo va con él');
    await p.waitForSelector(`${ag} .ag-viva [data-ag="aprobar"]`, { timeout: 20000 });
    const secciones = await texto(`${ag} .ag-viva h4`);
    comprobar(['Estructura del cuerpo', 'Anexos', 'Tus notas', 'Lo que me has pedido', 'Dudas'].every((x) => secciones.includes(x)),
      `La propuesta: estructura del cuerpo, anexos, notas, lo pedido y dudas: ${secciones}`);
    comprobar((await texto(`${ag} .ag-viva .ag-tanda:last-child .ag-tanda-titulo`)) === 'Comprobación completa y resumen', 'El plan en tandas, con el cierre al final');
    comprobar(!(await p.$(`${ag} .ag-estado-trabajando`)), 'Nada se lanza sin tu visto bueno');
    comprobar((await burbuja()) === 0, 'Con el panel a la vista, la propuesta no cuenta en la burbuja');
    await foto('agente-propuesta');

    // alineación en conversación
    const antes = await p.$$eval(`${ag} .ag-viva .ag-tanda`, (xs) => xs.length);
    const nuevosAntes = await p.$$eval(`${ag} .ag-viva .ag-nuevo`, (xs) => xs.length);
    await escribir('Haz las tandas más pequeñas y junta los anexos nuevos');
    await p.waitForFunction((s) => /propuesta 2/.test((document.querySelector(`${s} .ag-viva .ag-msg-quien`) || {}).textContent || ''), ag, { timeout: 20000 });
    comprobar((await texto(`${ag} .ag-viva h4`)).includes('Cambios respecto a la propuesta 1'), 'Le escribes y contesta con una propuesta nueva que dice qué cambia');
    comprobar((await p.$$eval(`${ag} details.ag-vieja`, (xs) => xs.length)) >= 1, 'La propuesta anterior queda plegada');
    const despues = await p.$$eval(`${ag} .ag-viva .ag-tanda`, (xs) => xs.length);
    comprobar(despues > antes, `Le pides tandas más pequeñas y las hace: ${antes} → ${despues}`);
    const nuevosDespues = await p.$$eval(`${ag} .ag-viva .ag-nuevo`, (xs) => xs.length);
    comprobar(nuevosAntes < 2 || nuevosDespues === 1, `Le pides juntar los anexos nuevos y los junta: ${nuevosAntes} → ${nuevosDespues}`);
    await foto('agente-conversacion');
    await p.click(`${ag} .ag-titulos`);
    const otro = await p.$$eval(`${ag} .ag-modelo option`, (xs) => xs[1]);
    await p.selectOption(`${ag} .ag-modelo`, { index: 1 });
    comprobar((await texto(`${ag} .ag-msg-sistema`)).includes('Ahora:'), 'Cambiar el modelo queda dicho en la conversación');
    comprobar((await texto(`${ag} .ag-tema`)).includes((await p.$eval(`${ag} .ag-modelo`, (s) => s.options[s.selectedIndex].text))), 'Y debajo de «Agente»');
    void otro;
    await p.click(`${ag} .ag-titulos`);

    // con el plan aprobado, el distribuidor; escribirle durante las tandas; volver y retomar
    await rapidez(1);
    await p.click(`${ag} .ag-viva [data-ag="aprobar"]`);
    await p.waitForSelector(`${ag} .ag-curso .ag-fase`);
    comprobar((await texto(`${ag} .ag-curso .ag-fase`)).startsWith('Agente nuevo ('), 'Cada tanda, con un agente nuevo que dice su modelo');
    await escribir('En los anexos, usa la notación del tema 3.B.14');
    await p.waitForFunction((s) => /Anotado en el relevo/.test(document.querySelector(`${s} .ag-contenido`).textContent), ag, { timeout: 20000 });
    comprobar(true, 'Escribirle durante las tandas lo anota en el relevo');
    await p.click(`${ag} .ag-volver`);
    await p.waitForSelector(`${ag} [data-ag="retomar"]`);
    comprobar((await texto(`${ag} .ag-memoria`)).includes('Memoria del tema'), 'Volver al inicio conserva la memoria del tema');
    comprobar((await lista()).includes('en el inicio'), 'La lista de agentes dice que está en el inicio');
    await foto('agente-memoria');
    await p.keyboard.press('Escape');
    await p.click(`${ag} [data-ag="retomar"]`);
    await p.waitForSelector(`${ag} [data-ag="seguir"]`);
    comprobar((await texto(`${ag} .ag-contenido`)).includes('Anotado en el relevo'), 'Retomar vuelve donde estaba, con la conversación entera');

    // con el panel cerrado, lo que te necesita se cuenta en la burbuja; la lista lleva a su tema
    await rapidez(3);
    await p.click(`${ag} [data-ag="seguir"]`);
    await p.click(`${ag} [data-ag="cerrar"]`);
    await p.waitForFunction(() => { const b = document.querySelector('.ag-burbuja'); return b && !b.hidden; }, null, { timeout: 60000 });
    comprobar((await burbuja()) === 1, 'Con el panel cerrado, la burbuja cuenta el agente que te necesita');
    const enLista = await lista();
    comprobar(/te necesita/.test(enLista) && /decide tú|tu revisión/.test(enLista), `La lista dice en qué anda y que te necesita: ${enLista.slice(0, 120)}`);
    await foto('agente-lista');
    await p.click(`.ag-lista-fila[data-ag-tema="${tema}"]`);
    await p.waitForSelector(`${ag}:not([hidden])`);
    await p.waitForFunction(() => document.querySelector('.ag-burbuja').hidden);
    comprobar(true, 'La lista lleva a su tema con el panel abierto, y la burbuja se va');
    await rapidez(25);
    if (await p.$(`${ag} .ag-decision`)) {
      comprobar(/· T\d+/.test(await texto(`${ag} .ag-decision-tipo`)), 'La decisión dice en qué tanda se ha parado');
      comprobar((await texto(`${ag} .ag-curso .ag-fase`)).startsWith('Resuelve'), 'La tanda parada está a medio trabajo (aún sin comprobar)');
      await foto('agente-decision');
      await escribir('Intégralo donde mejor encaje');
    }
    await p.waitForSelector(`${ag} .ag-resumen`, { timeout: 60000 });
    const resumen = await texto(`${ag} .ag-resumen`);
    comprobar(['Decidido por inferencia', 'Abierto', 'Notas a otros temas', 'Comprobación completa'].every((x) => resumen.includes(x)),
      'El resumen de una página: decidido, abierto, notas a otros temas y comprobación completa');
    comprobar(resumen.includes('comprobada por el distribuidor'), 'El resumen dice que cada tanda la comprobó el distribuidor');
    comprobar(resumen.includes('Durante las tandas'), 'El resumen recoge lo que le pediste durante las tandas');
    comprobar((await texto(`${ag} .ag-pie`)).includes('Relevo al día'), 'El pie dice cuándo se dejó el relevo al día');
    comprobar((await burbuja()) === 0, 'Lo terminado a la vista no cuenta en la burbuja');
    await foto('agente-resumen');

    // cerrar el panel o la pestaña del tema no para el agente; la lista lo vuelve a abrir
    await p.click(`${ag} [data-ag="cerrar"]`);
    comprobar(await p.$eval(ag, (x) => x.hidden), 'El aspa cierra el panel');
    comprobar((await lista()).includes('tu revisión'), 'La lista dice que espera tu revisión');
    await p.click(`.ag-lista-fila[data-ag-tema="${tema}"]`);
    await p.waitForSelector(`${ag}:not([hidden]) .ag-resumen`);
    comprobar(true, 'La lista vuelve a abrir el agente con su resumen');
    await p.click(`.ed-pestana[data-codigo="${tema}"] .ed-p-cerrar`);
    await p.waitForFunction((s) => !document.querySelector(s), pagina);
    comprobar((await lista()).includes(tema), 'Al cerrar la pestaña, el agente sigue en la lista');
    await p.click(`.ag-lista-fila[data-ag-tema="${tema}"]`);
    await p.waitForSelector(`${ag}:not([hidden]) .ag-resumen`, { timeout: 30000 });
    comprobar(true, 'Y la lista vuelve a abrir el tema con su agente');
    await foto('agente-reabierto');

    // Ajustes › Agente
    await p.click('#boton-ajustes');
    await p.click('[data-aj-pestana="agente"]');
    await p.waitForSelector('[data-aj-agente-modelo]');
    comprobar((await p.$$eval('[data-aj-agente-potencia]', (xs) => xs.length)) === 5, 'Ajustes › Agente: el modelo y la potencia de los agentes nuevos');
    await p.click('[data-aj-agente-potencia="max"]');
    await p.waitForSelector('[data-aj-agente-potencia="max"][aria-checked="true"]');
    comprobar(true, 'Elegir la potencia por defecto se queda marcado');
    await foto('agente-ajustes');
    await p.keyboard.press('Escape');
    await ctx.close();
  }

  await navegador.close();
  servidor.close();
  if (errores.length) fallos.push(...errores.map((e) => `Consola: ${e}`));
  if (fallos.length) { console.log('\nFALLOS:'); fallos.forEach((f) => console.log(`  ✗ ${f}`)); process.exit(1); }
  console.log('\nTodo bien.');
})().catch((e) => { console.error(e); process.exit(1); });
