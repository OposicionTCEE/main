// Capturas del editor con temas reales (claro y oscuro) y comprobaciones de uso: abrir un bloque, escribir, Esc, modos, PDF.
// Uso: node main/app/pruebas/ver_editor.js <carpeta TCEE> <carpeta de salida> [tema]   (Chromium si no hay WebKit)
'use strict';
const path = require('path');
const fs = require('fs');
const { crear } = require('./servidor');

(async () => {
  const [raiz, salida = '/tmp/app-editor', tema = '3.B.15'] = process.argv.slice(2);
  if (!raiz) { console.error('Uso: node ver_editor.js <carpeta TCEE> <carpeta de salida> [tema]'); process.exit(1); }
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
    const ctx = await navegador.newContext({ viewport: { width: 1360, height: 860 }, colorScheme: esquema, deviceScaleFactor: 2, reducedMotion: 'reduce' });
    const p = await ctx.newPage();
    p.on('console', (m) => { if (m.type() === 'error') errores.push(`${esquema}: ${m.text()}`); });
    p.on('response', (r) => { if (r.status() >= 400) errores.push(`${esquema}: ${r.status()} ${decodeURIComponent(r.url().replace(/^.*\/datos\//, ''))}`); });
    p.on('pageerror', (e) => errores.push(`${esquema}: ${e.message}`));
    const t0 = Date.now();
    await p.goto(`${base}#editor?tema=${tema}`);
    await p.waitForSelector('.ed-hoja .ed-bloque', { timeout: 30000, state: 'attached' });
    const ms = Date.now() - t0;
    await p.waitForTimeout(400);
    await p.screenshot({ path: path.join(salida, `editor-${esquema}.png`) });
    if (esquema === 'light') {
      console.log(`Abrir ${tema}: ${ms} ms`);
      const datos = await p.evaluate(() => ({
        bloques: document.querySelectorAll('.ed-hoja .ed-bloque').length,
        indice: document.querySelectorAll('.ed-ir').length,
        formulas: document.querySelectorAll('.ed-hoja .katex').length,
        notasColor: document.querySelectorAll('.ed-hoja .ed-nota').length,
        notasPie: document.querySelectorAll('.ed-hoja .ed-margen').length,
        margen: document.querySelector('.ed-hoja').classList.contains('con-margen'),
        latexVisible: [...document.querySelectorAll('.ed-hoja p')].some((x) => /\\(textbf|textit|footnote)\{/.test(x.innerText)),
      }));
      console.log(JSON.stringify(datos));
      comprobar(datos.margen, 'en 1360 px las notas al pie deberían ir en el margen');
      comprobar(!datos.latexVisible, 'en «Limpio» no debe verse LaTeX');
      // un párrafo con nota de color o nota al pie, más abajo
      await p.evaluate(() => { const n = document.querySelector('.ed-hoja .ed-nota') || document.querySelector('.ed-hoja .ed-llamada'); n.closest('.ed-bloque').scrollIntoView({ block: 'center' }); });
      await p.waitForTimeout(200);
      await p.screenshot({ path: path.join(salida, 'editor-notas.png') });
      // abrir un párrafo y escribir
      const bloque = p.locator('.ed-hoja .ed-bloque[data-tipo="parrafo"]').nth(6);
      await bloque.scrollIntoViewIfNeeded();
      await bloque.click({ position: { x: 40, y: 10 } });
      await p.waitForSelector('.ed-editando textarea');
      await p.keyboard.press('Control+End');
      await p.keyboard.type(' Frase de prueba en \\textbf{negrita}.');
      await p.screenshot({ path: path.join(salida, 'editor-editando.png') });
      await p.keyboard.press('Escape');
      await p.waitForTimeout(150);
      const tras = await p.evaluate(() => ({
        editando: !!document.querySelector('.ed-editando'),
        cambiados: document.querySelectorAll('.ed-cambiado').length,
        estado: document.querySelector('.ed-estado').innerText,
        negrita: [...document.querySelectorAll('.ed-hoja strong')].some((s) => s.textContent === 'negrita'),
      }));
      comprobar(!tras.editando && tras.cambiados === 1 && /1 cambio de prueba/.test(tras.estado) && tras.negrita, `después de escribir y Esc: ${JSON.stringify(tras)}`);
      await p.screenshot({ path: path.join(salida, 'editor-cambiado.png') });
      // modos
      await p.keyboard.press('Meta+2');
      await p.waitForTimeout(150);
      await p.screenshot({ path: path.join(salida, 'editor-marcas.png') });
      comprobar(await p.evaluate(() => getComputedStyle(document.querySelector('.ed-hoja .mk')).display !== 'none'), 'en «Con marcas» deben verse las marcas');
      await p.click('[data-modo="latex"]');
      await p.waitForTimeout(200);
      await p.screenshot({ path: path.join(salida, 'editor-latex.png') });
      comprobar(await p.evaluate(() => document.querySelectorAll('.ed-src').length > 10), 'en «LaTeX» debe verse el fuente');
      await p.click('[data-modo="limpio"]');
      // deshacer
      await p.click('.ed-deshacer');
      await p.waitForTimeout(150);
      comprobar(await p.evaluate(() => !document.querySelector('.ed-cambiado') && !document.querySelector('.ed-estado').innerText), 'Deshacer debe dejarlo como estaba');
      // PDF al lado (en Chromium sin visor de PDF el panel puede salir en blanco: se mira la disposición)
      await p.click('[data-accion="pdf"]');
      await p.waitForTimeout(300);
      comprobar(await p.evaluate(() => !document.querySelector('.ed-hoja').classList.contains('con-margen')), 'con el PDF abierto, las notas al pie no van en el margen');
      await p.screenshot({ path: path.join(salida, 'editor-pdf.png') });
      // índice: ir a un apartado
      await p.click('[data-accion="pdf"]');
      await p.locator('.ed-ir').nth(8).click();
      await p.waitForTimeout(250);
      comprobar(await p.evaluate(() => !!document.querySelector('.ed-ir[aria-current="true"]')), 'el índice debe marcar el apartado en curso');
      // volver a Temas y la ficha
      await p.click('.ed-volver');
      await p.waitForSelector('.lomo');
      comprobar(await p.evaluate(() => !document.body.classList.contains('en-editor')), 'al volver, sale del editor');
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
