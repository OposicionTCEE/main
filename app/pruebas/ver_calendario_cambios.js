// Cambios de prueba del Calendario (js/calendario.js; main/CALENDARIO.md §2 y §7): librar un día y volver a estudiarlo, mover
// el cante, cambiar el orden de estudio, pasar un tema a la semana siguiente, traer uno (con la afinidad calculada con los temas
// de verdad), deshacer, crear un calendario nuevo (correlativo y temático, con vista previa), quitarlo, y que el fichero no cambie.
// Uso: node main/app/pruebas/ver_calendario_cambios.js <carpeta TCEE> <carpeta de salida>   (Chromium si no hay WebKit)
'use strict';
const path = require('path');
const fs = require('fs');
const { crear } = require('./servidor');

(async () => {
  const [raiz, salida = '/tmp/app-calendario-cambios'] = process.argv.slice(2);
  if (!raiz) { console.error('Uso: node ver_calendario_cambios.js <carpeta TCEE> <carpeta de salida>'); process.exit(1); }
  fs.mkdirSync(salida, { recursive: true });
  const carpetaCals = path.join(raiz, 'progreso', 'calendarios');
  const antes = Object.fromEntries(fs.readdirSync(carpetaCals).map((f) => [f, fs.readFileSync(path.join(carpetaCals, f), 'utf8')]));
  const pw = require('playwright');
  let navegador;
  try { navegador = await pw.webkit.launch(); } catch { navegador = await pw.chromium.launch(); }
  const servidor = crear(raiz).listen(0);
  const base = `http://localhost:${servidor.address().port}/app/index.html`;
  const errores = [];
  const fallos = [];
  const comprobar = (cond, texto) => { if (!cond) fallos.push(texto); };
  const hoy = (() => { const d = new Date(); return `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')}`; })();

  for (const esquema of ['light', 'dark']) {
    const ctx = await navegador.newContext({ viewport: { width: 1360, height: 900 }, colorScheme: esquema, deviceScaleFactor: 2, reducedMotion: 'reduce' });
    await ctx.addInitScript(() => { try { localStorage.setItem('tcee.menuOculto', 'true'); } catch { /* sin almacenamiento */ } });
    const p = await ctx.newPage();
    p.on('console', (m) => { if (m.type() === 'error') errores.push(`${esquema}: ${m.text()}`); });
    p.on('pageerror', (e) => errores.push(`${esquema}: ${e.message}`));
    const foto = (nombre) => p.screenshot({ path: path.join(salida, `${nombre}${esquema === 'dark' ? '-oscuro' : ''}.png`) });
    const texto = (sel) => p.evaluate((s) => { const e = document.querySelector(s); return e ? e.textContent.replace(/\s+/g, ' ').trim() : null; }, sel);
    const tipoDe = (d) => p.evaluate((x) => { const c = document.querySelector(`.cal-dia[data-dia="${x}"]`); return c ? [...c.classList].find((k) => k.startsWith('t-')) : null; }, d);
    const pulsarBoton = async (texto_) => { await p.locator('.calendario button', { hasText: texto_ }).first().click(); };
    const esperarHecho = (re) => p.waitForFunction((r) => new RegExp(r).test((document.querySelector('.cal-hecho') || {}).textContent || ''), re.source, { timeout: 90000 });

    await p.goto(`${base}#calendario`);
    await p.waitForSelector('.cal-rejilla', { timeout: 30000 });
    await p.waitForTimeout(300);
    // un día de estudio de hoy en adelante, en una semana que no sea la última
    const dia = await p.evaluate((h) => [...document.querySelectorAll('.cal-dia.t-estudio:not(.fuera)')].map((c) => c.dataset.dia).find((d) => d >= h), hoy);
    comprobar(!!dia, 'hay un día de estudio de hoy en adelante en el mes a la vista');
    await p.click(`.cal-dia[data-dia="${dia}"]`);
    await p.waitForSelector('.cal-dia-detalle [data-cal-librar]');
    comprobar((await p.$$('.cal-dia-detalle [data-cal-librar]')).length === 3 && !!(await p.$('.cal-dia-detalle [data-cal-cante]')), 'un día de estudio ofrece librarlo de tres maneras y cantar en él');
    await foto('calcambios-dia');

    // librar (repartir) y volver a estudiarlo
    await p.click('[data-cal-librar="repartir"]');
    await esperarHecho(/Día librado/);
    comprobar(await tipoDe(dia) === 't-librado' && /Cambios de prueba/.test(await texto('.cal-prueba')), `librar el día: ${await tipoDe(dia)}, ${await texto('.cal-prueba')}`);
    await p.click('[data-cal-estudiar]');
    await esperarHecho(/pasa a ser de estudio/);
    comprobar(await tipoDe(dia) === 't-estudio', 'volver a estudiar el día librado');

    // cantar aquí la semana
    await p.click(`.cal-dia[data-dia="${dia}"]`).catch(() => {});
    if (!(await p.$('[data-cal-cante]'))) await p.click(`.cal-dia[data-dia="${dia}"]`);
    const semanaN = await p.evaluate(() => document.querySelector('[data-cal-cante]').textContent);
    await p.click('[data-cal-cante]');
    await esperarHecho(/El cante de la semana \d+ pasa al/);
    comprobar(await tipoDe(dia) === 't-cante', `${semanaN}: el día pasa a ser de cante`);

    // orden de estudio y pasar un tema a la semana siguiente
    const orden0 = await p.evaluate(() => [...document.querySelectorAll('.cal-temas li .cal-cod')].map((x) => x.textContent));
    await p.locator('.cal-temas li').first().hover();
    await p.locator('.cal-temas li').first().locator('[data-dir="1"]').click();
    await p.waitForFunction((o) => [...document.querySelectorAll('.cal-temas li .cal-cod')].map((x) => x.textContent).join() !== o.join(), orden0, { timeout: 15000 });
    const orden1 = await p.evaluate(() => [...document.querySelectorAll('.cal-temas li .cal-cod')].map((x) => x.textContent));
    comprobar(orden1[1] === orden0[0] && orden1[0] === orden0[1], `↓ estudia el primero después del segundo: ${orden0} → ${orden1}`);
    const n0 = orden1.length;
    await p.locator('.cal-temas li').last().hover();
    await p.locator('.cal-temas li').last().locator('[data-cal-pasar]').click();
    await p.click('[data-cal-pasar-modo="absorber"]');
    await esperarHecho(/pasa a la semana siguiente/);
    comprobar((await p.$$('.cal-temas li')).length === n0 - 1, 'pasar un tema a la semana siguiente lo saca de esta');

    // traer un tema: la afinidad se calcula con los temas de verdad
    await p.click('[data-cal-traer]');
    await p.waitForSelector('.cal-sugerido', { timeout: 120000 });
    const sug = await p.evaluate(() => [...document.querySelectorAll('.cal-sugerido b')].map((x) => x.textContent));
    comprobar(sug.length === 3, `traer propone tres temas: ${sug}`);
    await foto('calcambios-traer');
    await p.click('.cal-sugerido');
    await esperarHecho(/se trae a la semana/);
    comprobar((await p.$$('.cal-temas li')).length === n0, 'el tema traído entra en la semana');

    // deshacer: como estaba en la carpeta
    await p.click('[data-cal="deshacer"]');
    await esperarHecho(/Cambios deshechos/);
    comprobar(!(await p.$('.cal-prueba')) && await tipoDe(dia) === 't-estudio', 'deshacer los cambios lo deja como en la carpeta');

    // calendario nuevo: correlativo con vista previa, crearlo, temático y quitarlo
    await p.click('[data-cal="nuevo"]');
    await p.waitForSelector('.cal-form');
    await p.check('input[name="modo"][value="correlativo"]');
    comprobar(await p.isDisabled('input[name="intercalar"]'), 'en correlativo no se intercala');
    await p.click('[data-form="previa"]');
    await p.waitForSelector('.cal-previa li', { timeout: 60000 });
    const previa = await p.evaluate(() => ({ n: document.querySelectorAll('.cal-previa li').length, primero: document.querySelector('.cal-previa li .cal-chip b').textContent }));
    comprobar(previa.n === 18 && previa.primero === 'A.1', `vista previa del correlativo: ${JSON.stringify(previa)}`);
    await foto('calcambios-nuevo');
    await p.check('input[name="modo"][value="tematico"]');
    await p.click('[data-form="previa"]');
    await p.waitForSelector('.cal-previa li', { timeout: 120000 });
    const tem = await p.evaluate(() => ({ n: document.querySelectorAll('.cal-previa li').length, bloques: [...document.querySelectorAll('.cal-previa-cab em')].slice(0, 3).map((x) => x.textContent) }));
    comprobar(tem.n === 18 && tem.bloques.length === 3, `vista previa del temático, con los bloques: ${JSON.stringify(tem)}`);
    await foto('calcambios-nuevo-tematico');
    await p.fill('input[name="nombre"]', 'Prueba temática');
    await p.click('.cal-form button[type="submit"]');
    await p.waitForSelector('.cal-form', { state: 'detached', timeout: 60000 });
    await p.waitForSelector('.cal-rejilla');
    const nuevo = await p.evaluate(() => ({ sel: (document.querySelector('.cal-elegir option:checked') || {}).textContent || '', prueba: (document.querySelector('.cal-prueba') || {}).textContent || '' }));
    comprobar(/Prueba temática \(de prueba\)/.test(nuevo.sel) && /creado aquí/.test(nuevo.prueba), `crear el calendario: ${JSON.stringify(nuevo)}`);
    await foto('calcambios-creado');
    await p.click('[data-cal="borrar"]');
    await p.click('[data-cal="borrar-si"]');
    await esperarHecho(/quitado/);
    comprobar(await p.evaluate(() => !document.querySelector('.cal-elegir') || ![...document.querySelectorAll('.cal-elegir option')].some((o) => /de prueba/.test(o.textContent))), 'quitar el calendario de prueba');
    // el formulario se cierra con Esc
    await p.click('[data-cal="nuevo"]');
    await p.waitForSelector('.cal-form');
    await p.keyboard.press('Escape');
    comprobar(!(await p.$('.cal-form')), 'Esc cierra el formulario');
    await ctx.close();
  }

  await navegador.close();
  servidor.close();
  const despues = Object.fromEntries(fs.readdirSync(carpetaCals).map((f) => [f, fs.readFileSync(path.join(carpetaCals, f), 'utf8')]));
  comprobar(JSON.stringify(antes) === JSON.stringify(despues), 'los ficheros de progreso/calendarios no cambian');
  if (errores.length) { console.log(`\nErrores (${errores.length}):`); errores.forEach((e) => console.log(`  ${e}`)); }
  if (fallos.length) { console.log(`\nComprobaciones que fallan (${fallos.length}):`); fallos.forEach((f) => console.log(`  ✗ ${f}`)); }
  console.log(`\nCapturas en ${salida}`);
  process.exit(errores.length || fallos.length ? 1 : 0);
})();
