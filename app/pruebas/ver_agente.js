// El agente de un tema (js/agente.js; main/APP.md §20, 7/12/2026, de prueba). Comprueba, en claro y en oscuro:
//   - El botón de la barra del tema se llama «Agente» y abre el panel a la derecha, con los tres encargos y las indicaciones opcionales.
//   - «Empezar el tema»: los pasos (leer, inferir, criticarse, planificar) y el plan en tandas, con el cierre (comprobación completa y
//     resumen) al final; «Tandas más pequeñas» no deja menos tandas.
//   - «Aprobar y empezar»: el distribuidor lanza cada tanda con un agente nuevo y la comprueba; se para con una decisión, que dice en
//     qué tanda está (y el menú lateral dice «decide tú»); al elegir una opción sigue hasta el final y deja el resumen de una página,
//     con las tandas comprobadas, el relevo al día en el pie y el menú en «espera tu revisión».
//   - Cerrar el panel no para el agente; el menú lo vuelve a abrir, también desde otra sección y después de cerrar la pestaña del tema.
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
    console.log(esquema === 'dark' ? 'Oscuro' : 'Claro');

    await p.goto(`${base}#editor?tema=${tema}`);
    await p.waitForSelector(`${pagina} [data-accion="agente"]`, { timeout: 60000 });
    await p.waitForSelector(`${pagina} .ed-hoja .ed-bloque`, { state: 'attached', timeout: 60000 });
    comprobar((await texto(`${pagina} [data-accion="agente"]`)) === 'Agente', 'El botón se llama «Agente»');
    await p.click(`${pagina} [data-accion="agente"]`);
    await p.waitForSelector(`${pagina} .ag:not([hidden]) .ag-encargo`);
    comprobar((await p.$$eval(`${pagina} .ag-encargo`, (xs) => xs.length)) === 3, 'Tres encargos: empezar, nueva ronda y en una pasada');
    comprobar(await p.$eval(`${pagina} [data-accion="agente"]`, (b) => b.getAttribute('aria-pressed') === 'true'), 'El botón queda pulsado con el panel abierto');
    await foto('agente-encargo');

    await p.fill(`${pagina} .ag-extra-texto`, 'Presta atención a la nota de la preparadora');
    await p.click(`${pagina} .ag-encargo[data-tipo="empezar"]`);
    await p.waitForSelector(`${pagina} .ag-pasos li.curso`);
    comprobar((await texto(`${pagina} .ag-pasos`)).includes('Infiere los objetivos de tus notas'), 'Antes del plan: lee, infiere, se critica y planifica');
    await p.waitForSelector(`${pagina} [data-ag="aprobar"]`, { timeout: 20000 });
    const tandas = await p.$$eval(`${pagina} .ag-tanda`, (xs) => xs.length);
    comprobar(tandas >= 2 && (await texto(`${pagina} .ag-tanda:last-child .ag-tanda-titulo`)) === 'Comprobación completa y resumen',
      `Plan en tandas con el cierre al final: ${tandas} tandas`);
    comprobar((await texto(`${pagina} .ag-ayuda`)).includes('de 18 a 22'), 'El plan da el cuerpo previsto frente al objetivo de 18 a 22 páginas');
    comprobar((await texto(`${pagina} .ag-nota`)).includes('el distribuidor lanza cada tanda con un agente nuevo'),
      'Antes de aprobar: las tandas las lanza el distribuidor, cada una con un agente nuevo');
    await foto('agente-plan');
    await p.click(`${pagina} [data-ag="partir"]`);
    const despues = await p.$$eval(`${pagina} .ag-tanda`, (xs) => xs.length);
    comprobar(despues >= tandas, `«Tandas más pequeñas» no deja menos tandas: ${tandas} → ${despues}`);

    await p.click(`${pagina} [data-ag="aprobar"]`);
    await p.waitForSelector(`${pagina} .ag-estado-trabajando, ${pagina} .ag-decision, ${pagina} .ag-resumen`, { timeout: 20000 });
    const hayDecision = await p.waitForSelector(`${pagina} .ag-decision, ${pagina} .ag-resumen`, { timeout: 60000 })
      .then(() => p.$(`${pagina} .ag-decision`)).then((x) => !!x);
    if (hayDecision) {
      comprobar((await texto('.ag-menu-fila')).includes('decide tú'), 'El menú lateral dice que el agente espera tu decisión');
      comprobar(/· T\d+/.test(await texto(`${pagina} .ag-decision-tipo`)), 'La decisión dice en qué tanda se ha parado');
      comprobar((await texto(`${pagina} .ag-curso .ag-fase`)).startsWith('Resuelve'), 'La tanda parada está a medio trabajo (aún sin comprobar)');
      await foto('agente-decision');
      await p.click(`${pagina} .ag-decision [data-ag="opcion"]`);
    }
    await p.waitForSelector(`${pagina} .ag-resumen`, { timeout: 60000 });
    const resumen = await texto(`${pagina} .ag-resumen`);
    comprobar(['Decidido por inferencia', 'Abierto', 'Notas a otros temas', 'Comprobación completa'].every((x) => resumen.includes(x)),
      'El resumen de una página: decidido, abierto, notas a otros temas y comprobación completa');
    comprobar(resumen.includes('comprobada por el distribuidor'), 'El resumen dice que cada tanda la comprobó el distribuidor');
    comprobar((await texto(`${pagina} .ag-hecha:not(.ag-cierre) .ag-tanda-linea`)).includes('comprobada'), 'Cada tanda hecha figura como comprobada');
    comprobar((await texto(`${pagina} .ag-pie`)).includes('Relevo al día'), 'El pie dice cuándo se dejó el relevo al día');
    comprobar((await texto('.ag-menu-fila')).includes('tu revisión'), 'El menú lateral dice que espera tu revisión');
    await foto('agente-resumen');

    // cerrar el panel no para el agente; el menú lo vuelve a abrir
    await p.click(`${pagina} [data-ag="cerrar"]`);
    comprobar(await p.$eval(`${pagina} .ag`, (x) => x.hidden), 'El aspa cierra el panel');
    await p.click(`.ag-menu-fila[data-ag-tema="${tema}"]`);
    await p.waitForSelector(`${pagina} .ag:not([hidden]) .ag-resumen`);
    comprobar(true, 'El menú lateral vuelve a abrir el agente con su resumen');

    // desde otra sección y después de cerrar la pestaña del tema
    await p.evaluate(() => { location.hash = '#temas'; });
    await p.waitForFunction(() => location.hash.startsWith('#temas'));
    await p.click(`.ag-menu-fila[data-ag-tema="${tema}"]`);
    await p.waitForSelector(`${pagina} .ag:not([hidden]) .ag-resumen`, { timeout: 20000 });
    comprobar(true, 'Desde otra sección, el menú lleva al tema con el agente abierto');
    await p.click(`.ed-pestana[data-codigo="${tema}"] .ed-p-cerrar`);
    await p.waitForFunction((s) => !document.querySelector(s), pagina);
    comprobar((await texto('.ag-menu-fila')).includes(tema), 'Al cerrar la pestaña, el agente sigue en el menú');
    await p.click(`.ag-menu-fila[data-ag-tema="${tema}"]`);
    await p.waitForSelector(`${pagina} .ag:not([hidden]) .ag-resumen`, { timeout: 30000 });
    comprobar(true, 'Y el menú vuelve a abrir el tema con su agente');
    await foto('agente-reabierto');
    await ctx.close();
  }

  await navegador.close();
  servidor.close();
  if (errores.length) fallos.push(...errores.map((e) => `Consola: ${e}`));
  if (fallos.length) { console.log('\nFALLOS:'); fallos.forEach((f) => console.log(`  ✗ ${f}`)); process.exit(1); }
  console.log('\nTodo bien.');
})().catch((e) => { console.error(e); process.exit(1); });
