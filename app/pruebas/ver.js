// Capturas de las pantallas de la app con datos de una carpeta TCEE (claro y oscuro), y errores de la consola.
// Uso: node main/app/pruebas/ver.js <carpeta TCEE> <carpeta de salida>   (usa WebKit si está instalado; si no, Chromium)
'use strict';
const path = require('path');
const fs = require('fs');
const { crear } = require('./servidor');

(async () => {
  const [raiz, salida = '/tmp/app-capturas'] = process.argv.slice(2);
  if (!raiz) { console.error('Uso: node ver.js <carpeta TCEE> <carpeta de salida>'); process.exit(1); }
  fs.mkdirSync(salida, { recursive: true });
  const pw = require('playwright');
  let navegador, motor = 'webkit';
  try { navegador = await pw.webkit.launch(); } catch { motor = 'chromium'; navegador = await pw.chromium.launch(); }
  const servidor = crear(raiz).listen(0);
  const base = `http://localhost:${servidor.address().port}/app/index.html`;
  const errores = [];
  const fallos = [];

  for (const tema of ['light', 'dark']) {
    const ctx = await navegador.newContext({ viewport: { width: 1280, height: 820 }, colorScheme: tema, deviceScaleFactor: 2, reducedMotion: 'reduce' });
    const p = await ctx.newPage();
    p.on('console', (m) => { if (m.type() === 'error') errores.push(`${tema}: ${m.text()}`); });
    p.on('pageerror', (e) => errores.push(`${tema}: ${e.message}`));
    await p.goto(`${base}#temas?ej=3`);
    await p.waitForSelector('.lomo', { timeout: 20000 });
    await p.screenshot({ path: path.join(salida, `temas-${tema}.png`) });
    // ficha de un tema desde el estante
    await p.locator('.lomo').nth(20).click();
    await p.waitForSelector('.ficha');
    await p.screenshot({ path: path.join(salida, `ficha-${tema}.png`) });
    await p.keyboard.press('Escape');
    if (await p.locator('.ficha').count()) fallos.push(`${tema}: Esc no cierra la ficha`);
    if (tema === 'light') {
      // 4.º ejercicio, parte B, y una búsqueda
      await p.click('button[data-ej="4"]');
      await p.waitForFunction(() => location.hash.includes('ej=4'));
      await p.waitForSelector('.lomo');
      await p.screenshot({ path: path.join(salida, 'temas-4.png') });
      await p.click('button[data-ej="3"]');
      await p.waitForSelector('.lomo');
      await p.fill('.buscar', 'deficit');
      await p.waitForTimeout(150);
      const filas = await p.locator('.fila').count();
      if (filas < 1) fallos.push('la búsqueda «deficit» no encuentra nada');
      await p.screenshot({ path: path.join(salida, 'buscar.png') });
      await p.click('a[data-seccion="test"]');
      await p.waitForSelector('.vacia');
      await p.screenshot({ path: path.join(salida, 'vacia.png') });
      // datos leídos: títulos sin LaTeX y cuántos temas hay
      await p.click('a[data-seccion="temas"]');
      await p.waitForSelector('.lomo');
      const resumen = await p.evaluate(() => ({
        filas: document.querySelectorAll('.fila').length,
        conBarra: [...document.querySelectorAll('.titulo')].filter((t) => /\\|\{|\}/.test(t.textContent)).map((t) => t.textContent).slice(0, 5),
        frase: document.querySelector('.estante figcaption')?.textContent,
      }));
      console.log('3.º ejercicio:', resumen.filas, 'filas ·', resumen.frase);
      if (resumen.conBarra.length) fallos.push(`títulos con restos de LaTeX: ${resumen.conBarra.join(' | ')}`);
      // menú comprimido (⌥⌘S o el botón de abajo): solo los iconos, con su nombre al pasar el ratón; se recuerda al volver a abrir
      const menu = () => p.evaluate(() => ({ comprimido: document.body.classList.contains('menu-comprimido'), ancho: Math.round(document.getElementById('lateral').getBoundingClientRect().width),
        titulo: document.querySelector('a[data-seccion="cante"]').title, textos: [...document.querySelectorAll('#lateral a span')].filter((x) => x.offsetWidth).length }));
      await p.keyboard.press('Alt+Meta+KeyS');
      await p.waitForTimeout(350);
      let m = await menu();
      if (!(m.comprimido && m.ancho === 52 && m.titulo === 'Cante' && m.textos === 0)) fallos.push(`⌥⌘S no comprime el menú: ${JSON.stringify(m)}`);
      await p.screenshot({ path: path.join(salida, 'menu-comprimido.png') });
      await p.reload();
      await p.waitForSelector('.lomo');
      m = await menu();
      if (!m.comprimido || m.ancho !== 52) fallos.push(`el menú comprimido no se recuerda: ${JSON.stringify(m)}`);
      await p.click('.lateral-comprimir');
      await p.waitForTimeout(350);
      m = await menu();
      if (m.comprimido || m.ancho !== 196 || m.titulo || m.textos !== 7) fallos.push(`el botón de abajo no amplía el menú: ${JSON.stringify(m)}`);
    }
    await ctx.close();
  }
  await navegador.close();
  servidor.close();
  console.log(`Motor: ${motor}. Capturas en ${salida}`);
  for (const e of errores) console.log(`ERROR de consola: ${e}`);
  for (const f of fallos) console.log(`FALLO: ${f}`);
  process.exit(errores.length || fallos.length ? 1 : 0);
})().catch((e) => { console.error(e); process.exit(1); });
