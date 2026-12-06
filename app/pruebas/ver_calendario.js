// Capturas de la pantalla Calendario (claro y oscuro) con los calendarios reales y comprobaciones de uso: rejilla del mes, temas de
// cada día, semana en curso, cambiar de mes, elegir un día y abrir un tema en el editor.
// Uso: node main/app/pruebas/ver_calendario.js <carpeta TCEE> <carpeta de salida> [AAAA-MM]   (Chromium si no hay WebKit)
'use strict';
const path = require('path');
const fs = require('fs');
const { crear } = require('./servidor');

(async () => {
  const [raiz, salida = '/tmp/app-calendario', mes = ''] = process.argv.slice(2);
  if (!raiz) { console.error('Uso: node ver_calendario.js <carpeta TCEE> <carpeta de salida> [AAAA-MM]'); process.exit(1); }
  fs.mkdirSync(salida, { recursive: true });
  const pw = require('playwright');
  let navegador;
  let motor = 'webkit';
  try { navegador = await pw.webkit.launch(); } catch { motor = 'chromium'; navegador = await pw.chromium.launch(); }
  const servidor = crear(raiz).listen(0);
  const base = `http://localhost:${servidor.address().port}/app/index.html`;
  const errores = [];
  const fallos = [];
  const comprobar = (cond, texto) => { if (!cond) fallos.push(texto); };

  for (const esquema of ['light', 'dark']) {
    const ctx = await navegador.newContext({ viewport: { width: 1440, height: 900 }, colorScheme: esquema, deviceScaleFactor: 2, reducedMotion: 'reduce' });
    const p = await ctx.newPage();
    p.on('console', (m) => { if (m.type() === 'error') errores.push(`${esquema}: ${m.text()}`); });
    p.on('pageerror', (e) => errores.push(`${esquema}: ${e.message}`));
    const t0 = Date.now();
    await p.goto(`${base}#calendario${mes ? `?mes=${mes}` : ''}`);
    await p.waitForSelector('.cal-rejilla, .calendario .aviso, .calendario .vacio', { timeout: 30000 });
    const ms = Date.now() - t0;
    await p.waitForTimeout(300);
    await p.screenshot({ path: path.join(salida, `calendario${esquema === 'dark' ? '-oscuro' : ''}.png`) });
    if (esquema !== 'light') { await ctx.close(); continue; }
    console.log(`Abrir el calendario: ${ms} ms`);
    const d = await p.evaluate(() => ({
      rejilla: !!document.querySelector('.cal-rejilla'),
      dias: document.querySelectorAll('.cal-dia').length,
      chips: document.querySelectorAll('.cal-chip').length,
      semana: !!document.querySelector('.cal-semana-titulo'),
      temasSemana: document.querySelectorAll('.cal-temas li').length,
    }));
    console.log(JSON.stringify(d));
    comprobar(d.rejilla && d.dias >= 28 && d.semana && d.temasSemana > 0, `el mes debe verse con su semana: ${JSON.stringify(d)}`);
    const titulo = await p.textContent('.cal-mes-titulo');
    await p.click('.cal-flecha[data-mes="1"]');
    await p.waitForTimeout(200);
    comprobar(await p.textContent('.cal-mes-titulo') !== titulo && /mes=\d{4}-\d{2}/.test(await p.evaluate(() => location.hash)), 'la flecha debe pasar al mes siguiente y apuntarlo en la dirección');
    await p.click('[data-hoy]');
    await p.waitForTimeout(200);
    const estudio = p.locator('.cal-dia.t-estudio').first();
    if (await estudio.count()) {
      await estudio.click();
      await p.waitForTimeout(200);
      comprobar(await p.evaluate(() => !!document.querySelector('.cal-dia.elegido') && !!document.querySelector('.cal-dia-detalle')), 'al pulsar un día debe verse qué toca');
      await p.screenshot({ path: path.join(salida, 'calendario-dia.png') });
      await p.click('.cal-dia-detalle .cal-abrir');
      await p.waitForSelector('.ed.activa', { timeout: 30000 });
      comprobar(await p.evaluate(() => location.hash.startsWith('#editor?tema=')), 'el tema del día debe abrirse en el editor');
    }
    await ctx.close();
  }
  await navegador.close();
  servidor.close();
  if (errores.length) console.log(`Errores en la consola:\n  ${errores.join('\n  ')}`);
  if (fallos.length) console.log(`Comprobaciones que fallan:\n  ${fallos.join('\n  ')}`);
  console.log(`Motor: ${motor}. Capturas en ${salida}`);
  process.exit(errores.length || fallos.length ? 1 : 0);
})();
