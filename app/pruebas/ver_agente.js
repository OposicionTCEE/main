// El agente de un tema (js/agente.js; main/APP.md §20, 7/12/2026, de prueba). Comprueba, en claro y en oscuro:
//   - El botón «Agente» abre el panel con los tres encargos, el modelo y la potencia, y la caja para escribirle; sin «Volver».
//   - Lo escrito antes de elegir el encargo va con él. Antes de nada, su propuesta para hablarla: estructura del cuerpo, anexos, tus
//     notas, lo que le has pedido, dudas y el plan en tandas, con el botón de aprobar.
//   - Alineación en conversación: le escribes y contesta con una propuesta nueva, que dice qué ha cambiado; la anterior queda plegada.
//   - Cambiar el modelo lo deja dicho en la conversación.
//   - Con el plan aprobado, el distribuidor lanza cada tanda con un agente nuevo (que dice su modelo); escribirle durante las tandas
//     lo anota en el relevo.
//   - «Volver al inicio» conserva la memoria (y el menú lo dice); «Retomar» vuelve donde estaba, con la conversación entera.
//   - Se para con una decisión que dice su tanda, y se contesta escribiendo; al acabar, el resumen con lo pedido durante las tandas,
//     el relevo al día y el menú en «tu revisión».
//   - Cerrar el panel no para el agente; el menú lo vuelve a abrir, también desde otra sección y tras cerrar la pestaña del tema.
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
    console.log(esquema === 'dark' ? 'Oscuro' : 'Claro');

    await p.goto(`${base}#editor?tema=${tema}`);
    await p.waitForSelector(`${pagina} [data-accion="agente"]`, { timeout: 60000 });
    await p.waitForSelector(`${pagina} .ed-hoja .ed-bloque`, { state: 'attached', timeout: 60000 });
    comprobar((await texto(`${pagina} [data-accion="agente"]`)) === 'Agente', 'El botón se llama «Agente»');
    await p.click(`${pagina} [data-accion="agente"]`);
    await p.waitForSelector(`${ag}:not([hidden]) .ag-encargo`);
    comprobar((await p.$$eval(`${ag} .ag-encargo`, (xs) => xs.length)) === 3, 'Tres encargos: empezar, nueva ronda y en una pasada');
    await p.waitForFunction((s) => document.querySelectorAll(`${s} .ag-modelo option`).length >= 3, ag);
    const potencias = await p.$$eval(`${ag} .ag-potencia option`, (xs) => xs.map((x) => x.textContent));
    comprobar(potencias.length === 5 && potencias.includes('Máxima'), `Modelo y potencia en el panel: ${potencias.join(', ')}`);
    comprobar(await p.$eval(`${ag} .ag-volver`, (b) => b.hidden), 'En el inicio no hay «Volver al inicio»');
    await foto('agente-encargo');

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
    const otro = await p.$$eval(`${ag} .ag-modelo option`, (xs) => xs[1].value);
    await p.selectOption(`${ag} .ag-modelo`, otro);
    comprobar((await texto(`${ag} .ag-msg-sistema`)).includes('Ahora:'), 'Cambiar el modelo queda dicho en la conversación');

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
    comprobar((await texto('.ag-menu-fila')).includes('en el inicio'), 'El menú lateral dice que está en el inicio');
    await foto('agente-memoria');
    await p.click(`${ag} [data-ag="retomar"]`);
    await p.waitForSelector(`${ag} [data-ag="seguir"]`);
    comprobar((await texto(`${ag} .ag-contenido`)).includes('Anotado en el relevo'), 'Retomar vuelve donde estaba, con la conversación entera');
    await rapidez(25);
    await p.click(`${ag} [data-ag="seguir"]`);

    const hayDecision = await p.waitForSelector(`${ag} .ag-decision, ${ag} .ag-resumen`, { timeout: 60000 })
      .then(() => p.$(`${ag} .ag-decision`)).then((x) => !!x);
    if (hayDecision) {
      comprobar((await texto('.ag-menu-fila')).includes('decide tú'), 'El menú lateral dice que el agente espera tu decisión');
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
    comprobar((await texto('.ag-menu-fila')).includes('tu revisión'), 'El menú lateral dice que espera tu revisión');
    await foto('agente-resumen');

    // cerrar el panel no para el agente; el menú lo vuelve a abrir
    await p.click(`${ag} [data-ag="cerrar"]`);
    comprobar(await p.$eval(ag, (x) => x.hidden), 'El aspa cierra el panel');
    await p.click(`.ag-menu-fila[data-ag-tema="${tema}"]`);
    await p.waitForSelector(`${ag}:not([hidden]) .ag-resumen`);
    comprobar(true, 'El menú lateral vuelve a abrir el agente con su resumen');
    await p.evaluate(() => { location.hash = '#temas'; });
    await p.waitForFunction(() => location.hash.startsWith('#temas'));
    await p.click(`.ag-menu-fila[data-ag-tema="${tema}"]`);
    await p.waitForSelector(`${ag}:not([hidden]) .ag-resumen`, { timeout: 20000 });
    comprobar(true, 'Desde otra sección, el menú lleva al tema con el agente abierto');
    await p.click(`.ed-pestana[data-codigo="${tema}"] .ed-p-cerrar`);
    await p.waitForFunction((s) => !document.querySelector(s), pagina);
    comprobar((await texto('.ag-menu-fila')).includes(tema), 'Al cerrar la pestaña, el agente sigue en el menú');
    await p.click(`.ag-menu-fila[data-ag-tema="${tema}"]`);
    await p.waitForSelector(`${ag}:not([hidden]) .ag-resumen`, { timeout: 30000 });
    comprobar(true, 'Y el menú vuelve a abrir el tema con su agente');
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
