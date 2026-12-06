// Capturas del editor con temas reales (claro y oscuro) y comprobaciones de uso: pestañas, «Limpio» (abrir un bloque,
// escribir, Esc, Deshacer), «LaTeX» (escribir de corrido, notas al pie en el margen, fórmulas dibujadas que muestran su LaTeX al
// pulsarlas, imágenes bajo su \imagenfit, deshacer), índice con su propia barra, PDF, ⌘R y volver a Temas.
// Uso: node main/app/pruebas/ver_editor.js <carpeta TCEE> <carpeta de salida> [tema] [otro tema]   (Chromium si no hay WebKit)
'use strict';
const path = require('path');
const fs = require('fs');
const { crear } = require('./servidor');

(async () => {
  const [raiz, salida = '/tmp/app-editor', tema = '3.B.15', otro = '3.A.13'] = process.argv.slice(2);
  if (!raiz) { console.error('Uso: node ver_editor.js <carpeta TCEE> <carpeta de salida> [tema] [otro tema]'); process.exit(1); }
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
  const A = '.ed.activa';

  for (const esquema of ['light', 'dark']) {
    const ctx = await navegador.newContext({ viewport: { width: 1360, height: 860 }, colorScheme: esquema, deviceScaleFactor: 2, reducedMotion: 'reduce' });
    const p = await ctx.newPage();
    p.on('console', (m) => { if (m.type() === 'error') errores.push(`${esquema}: ${m.text()}`); });
    p.on('response', (r) => { if (r.status() >= 400) errores.push(`${esquema}: ${r.status()} ${decodeURIComponent(r.url().replace(/^.*\/datos\//, ''))}`); });
    p.on('pageerror', (e) => errores.push(`${esquema}: ${e.message}`));
    const foto = (nombre) => p.screenshot({ path: path.join(salida, `${nombre}${esquema === 'dark' ? '-oscuro' : ''}.png`) });
    // CodeMirror solo pinta lo que está cerca de la vista: se baja hasta que aparece lo buscado
    const bajarHasta = async (sel) => {
      for (let k = 0; k < 120 && !(await p.$(sel)); k++) {
        await p.evaluate((a) => { document.querySelector(`${a} .cm-scroller`).scrollTop += 700; }, A);
        await p.waitForTimeout(40);
      }
      await p.evaluate((x) => { const el = document.querySelector(x); if (el) el.scrollIntoView({ block: 'center' }); }, sel);
      await p.waitForTimeout(400);
      return !!(await p.$(sel));
    };
    const t0 = Date.now();
    await p.goto(`${base}#editor?tema=${tema}`);
    await p.waitForSelector(`${A} .ed-hoja .ed-bloque`, { timeout: 30000, state: 'attached' });
    const ms = Date.now() - t0;
    await p.waitForTimeout(400);
    await foto('editor');

    // ------------------------------------------------ «LaTeX»: el fichero entero, editable, con las notas al pie en el margen
    const t1 = Date.now();
    await p.keyboard.press('Meta+2');
    await p.waitForSelector(`${A} .cm-editor .cm-line`, { timeout: 15000 });
    const msLatex = Date.now() - t1;
    await p.waitForTimeout(400);
    await foto('editor-latex');
    await bajarHasta(`${A} .cm-llamada`);
    await foto('editor-latex-notas');

    if (esquema === 'light') {
      console.log(`Abrir ${tema}: ${ms} ms; pasar a «LaTeX» la primera vez: ${msLatex} ms`);
      const latex = await p.evaluate((a) => {
        const lineas = [...document.querySelectorAll(`${a} .cm-line`)];
        const nota = document.querySelector(`${a} .cm-nota`);
        const contenido = document.querySelector(`${a} .cm-content`).getBoundingClientRect();
        return {
          plegado: !!document.querySelector(`${a} .cm-pliegue`),
          llamadas: document.querySelectorAll(`${a} .cm-llamada`).length,
          notasMargen: document.querySelectorAll(`${a} .cm-nota`).length,
          footnoteALaVista: lineas.some((l) => /\\footnote/.test(l.textContent)),
          margenALaDerecha: !!nota && nota.getBoundingClientRect().left >= contenido.right,
          dentroDeLaVentana: !!nota && nota.getBoundingClientRect().right <= window.innerWidth,
          numerosDeLinea: document.querySelectorAll(`${a} .cm-lineNumbers .cm-gutterElement`).length > 5,
        };
      }, A);
      console.log(`LaTeX: ${JSON.stringify(latex)}`);
      comprobar(latex.plegado, 'en «LaTeX» el preámbulo debe salir plegado');
      comprobar(latex.llamadas > 0 && latex.notasMargen > 0, 'en «LaTeX» las notas al pie deben quedar en su número y su texto en el margen');
      comprobar(!latex.footnoteALaVista, 'en «LaTeX», con margen, el \\footnote{…} no debe verse en el texto');
      comprobar(latex.margenALaDerecha && latex.dentroDeLaVentana, 'las notas del margen deben ir a la derecha del texto y caber en la ventana');
      comprobar(latex.numerosDeLinea, 'en «LaTeX» deben verse los números de línea');
      const indice = await p.evaluate((a) => {
        const zona = document.querySelector(`${a} .ed-lado-scroll`).getBoundingClientRect();
        const ley = document.querySelector(`${a} .ed-leyenda`).getBoundingClientRect();
        return { zonaAbajo: Math.round(zona.bottom), leyendaArriba: Math.round(ley.top) };
      }, A);
      comprobar(indice.zonaAbajo <= indice.leyendaArriba + 1, `la barra del índice no debe pasar por debajo de «Notas de color»: ${JSON.stringify(indice)}`);

      // una nota del margen con fórmulas se ve dibujada
      comprobar(await bajarHasta(`${A} .cm-nota.con-vista .katex`), 'una nota del margen con fórmulas debe verse dibujada');

      // fórmulas dibujadas: al pulsar una sale su LaTeX y, al irse de ella, vuelve a verse dibujada
      comprobar(await bajarHasta(`${A} .cm-mates-linea .katex`), 'en «LaTeX» las fórmulas deben verse dibujadas');
      const contar = () => p.evaluate((a) => document.querySelectorAll(`${a} .cm-mates-linea`).length, A);
      const antesF = await contar();
      await p.click(`${A} .cm-mates-linea`);
      await p.waitForTimeout(150);
      const alPulsar = await p.evaluate((a) => {
        const nodo = document.getSelection().focusNode;
        const linea = nodo && (nodo.nodeType === 1 ? nodo : nodo.parentElement).closest('.cm-line');
        return { dolar: !!linea && linea.textContent.includes('$'), n: document.querySelectorAll(`${a} .cm-mates-linea`).length };
      }, A);
      comprobar(alPulsar.dolar && alPulsar.n === antesF - 1, `al pulsar una fórmula debe verse su LaTeX: ${JSON.stringify({ antesF, ...alPulsar })}`);
      await p.locator(`${A} .cm-line:not(:has(.cm-mates)):not(:has(.cm-figura)):not(:has(.cm-llamada))`).first().click({ position: { x: 5, y: 5 } });
      await p.waitForTimeout(150);
      comprobar(await contar() === antesF, 'al salir de la fórmula debe volver a verse dibujada');

      // de bloque: mientras se escribe, el dibujo debajo
      if (await bajarHasta(`${A} .cm-mates-bloque`)) {
        await p.click(`${A} .cm-mates-bloque`);
        await p.waitForTimeout(150);
        comprobar(await p.evaluate((a) => !!document.querySelector(`${a} .cm-mates-vista .katex`), A), 'al pulsar una fórmula de bloque debe verse su dibujo debajo');
        await foto('editor-latex-formula');
      }

      // imágenes debajo de su \imagenfit
      comprobar(await bajarHasta(`${A} .cm-figura img`), 'en «LaTeX» las imágenes deben verse bajo su \\imagenfit');
      await p.waitForTimeout(300);
      await foto('editor-latex-figura');
      comprobar(await p.evaluate((a) => document.querySelector(`${a} .cm-figura img`).naturalWidth > 0, A), 'la imagen de \\imagenfit debe cargarse');
      await bajarHasta(`${A} .cm-llamada`);

      // escribir de corrido: sin abrir nada
      const linea = p.locator(`${A} .cm-line:has(.cm-llamada)`).first();
      await linea.click({ position: { x: 30, y: 8 } });
      comprobar(await p.evaluate(() => !!document.activeElement.closest('.cm-content')), 'al pulsar en el LaTeX se escribe allí mismo');
      await p.keyboard.press('End');
      await p.keyboard.type(' Prueba LaTeX.');
      await p.waitForTimeout(500);
      const trasEscribir = await p.evaluate((a) => ({
        estado: document.querySelector(`${a} .ed-estado`).innerText,
        sucia: document.querySelector('.ed-pestana.activa').classList.contains('sucia'),
        visto: document.querySelector(`${a} .cm-content`).textContent.includes('Prueba LaTeX.'),
      }), A);
      comprobar(/1 cambio de prueba/.test(trasEscribir.estado) && trasEscribir.sucia && trasEscribir.visto, `al escribir en «LaTeX»: ${JSON.stringify(trasEscribir)}`);

      // una nota del margen: se escribe en ella y ⌘Z la deshace
      await p.locator(`${A} .cm-nota`).first().click();   // con fórmulas, pulsar la nota dibujada abre su LaTeX
      await p.keyboard.press('Control+End');
      await p.keyboard.type(' (nota editada)');
      await p.waitForTimeout(150);
      await foto('editor-latex-escribiendo');
      const enNota = () => p.evaluate((a) => [...document.querySelectorAll(`${a} .cm-nota pre`)].some((x) => x.textContent.includes('(nota editada)')), A);
      comprobar(await enNota(), 'lo escrito en una nota del margen debe quedarse en ella');
      await p.keyboard.press('Meta+z');
      await p.waitForTimeout(150);
      comprobar(!(await enNota()), '⌘Z en una nota del margen debe deshacer lo escrito');
      await p.keyboard.press('Meta+Shift+z');
      await p.waitForTimeout(150);
      comprobar(await enNota(), '⌘⇧Z en una nota del margen debe rehacerlo');
      await p.keyboard.press('Escape');
      comprobar(await p.evaluate(() => !!document.activeElement.closest('.cm-content')), 'Esc en una nota vuelve al texto');

      // de vuelta a «Limpio»: lo escrito en «LaTeX» está, también en la nota al pie
      await p.keyboard.press('Meta+1');
      await p.waitForTimeout(400);
      const enLimpio = await p.evaluate((a) => ({
        frase: document.querySelector(`${a} .ed-hoja`).textContent.includes('Prueba LaTeX.'),
        nota: [...document.querySelectorAll(`${a} .ed-margen`)].some((m) => m.textContent.includes('(nota editada)')),
        cambiados: document.querySelectorAll(`${a} .ed-cambiado`).length,
        latexVisible: [...document.querySelectorAll(`${a} .ed-hoja p`)].some((x) => /\\(textbf|textit|footnote)\{/.test(x.innerText)),
        margen: document.querySelector(`${a} .ed-hoja`).classList.contains('con-margen'),
      }), A);
      comprobar(enLimpio.frase && enLimpio.nota && enLimpio.cambiados >= 1, `lo escrito en «LaTeX» debe verse en «Limpio»: ${JSON.stringify(enLimpio)}`);
      comprobar(!enLimpio.latexVisible, 'en «Limpio» no debe verse LaTeX');
      comprobar(enLimpio.margen, 'en 1360 px las notas al pie de «Limpio» deben ir en el margen');
      await p.click(`${A} .ed-deshacer`);
      await p.waitForTimeout(200);
      comprobar(await p.evaluate((a) => !document.querySelector(`${a} .ed-cambiado`) && !document.querySelector(`${a} .ed-estado`).innerText
        && !document.querySelector('.ed-pestana.activa').classList.contains('sucia'), A), 'Deshacer debe dejarlo como estaba');

      // «Limpio»: pulsar un párrafo abre su LaTeX, como antes
      const bloque = p.locator(`${A} .ed-hoja .ed-bloque[data-tipo="parrafo"]`).nth(6);
      await bloque.scrollIntoViewIfNeeded();
      await bloque.click({ position: { x: 40, y: 10 } });
      await p.waitForSelector(`${A} .ed-editando textarea`);
      await p.keyboard.press('Control+End');
      await p.keyboard.type(' Frase de prueba en \\textbf{negrita}.');
      await p.keyboard.press('Escape');
      await p.waitForTimeout(150);
      const tras = await p.evaluate((a) => ({
        editando: !!document.querySelector(`${a} .ed-editando`),
        cambiados: document.querySelectorAll(`${a} .ed-cambiado`).length,
        estado: document.querySelector(`${a} .ed-estado`).innerText,
        negrita: [...document.querySelectorAll(`${a} .ed-hoja strong`)].some((s) => s.textContent === 'negrita'),
      }), A);
      comprobar(!tras.editando && tras.cambiados === 1 && /1 cambio de prueba/.test(tras.estado) && tras.negrita, `en «Limpio», después de escribir y Esc: ${JSON.stringify(tras)}`);

      // otra pestaña
      await p.evaluate((c) => { location.hash = `#editor?tema=${c}`; }, otro);
      await p.waitForSelector(`.ed.activa[data-codigo="${otro}"] .ed-hoja .ed-bloque`, { timeout: 30000, state: 'attached' });
      await p.waitForTimeout(300);
      await foto('editor-pestanas');
      const dos = await p.evaluate(() => ({
        pestanas: [...document.querySelectorAll('.ed-pestana')].map((x) => x.dataset.codigo),
        activa: document.querySelector('.ed-pestana.activa').dataset.codigo,
        direccion: location.hash,
        titulo: !!document.querySelector('.ed-pestana.activa .ed-p-titulo'),
      }));
      comprobar(dos.pestanas.length === 2 && dos.activa === otro && dos.direccion.includes(`pestanas=${tema},${otro}`) && dos.titulo, `al abrir otro tema: ${JSON.stringify(dos)}`);
      await p.keyboard.press('Control+Tab');
      await p.waitForTimeout(200);
      const vuelta = await p.evaluate((a) => ({
        activa: document.querySelector('.ed-pestana.activa').dataset.codigo,
        estado: document.querySelector(`${a} .ed-estado`).innerText,
        sucia: document.querySelector('.ed-pestana.activa').classList.contains('sucia'),
      }), A);
      comprobar(vuelta.activa === tema && /1 cambio/.test(vuelta.estado) && vuelta.sucia, `⌃Tab vuelve al primer tema con sus cambios: ${JSON.stringify(vuelta)}`);

      // «LaTeX» con el PDF al lado: no cabe el margen y las notas al pie vuelven a su sitio
      await p.keyboard.press('Meta+2');
      await p.waitForSelector(`${A} .cm-editor .cm-line`);
      await p.keyboard.press('Meta+Alt+KeyE');
      await p.waitForTimeout(500);
      const conPdf = await p.evaluate((a) => ({
        sinMargen: document.querySelector(`${a} .ed-cm`).classList.contains('sin-margen'),
        llamadas: document.querySelectorAll(`${a} .cm-llamada`).length,
        footnote: [...document.querySelectorAll(`${a} .cm-line`)].some((l) => /\\footnote/.test(l.textContent)),
      }), A);
      await foto('editor-latex-pdf');
      comprobar(conPdf.sinMargen && conPdf.llamadas === 0, `con el PDF abierto, sin margen en «LaTeX»: ${JSON.stringify(conPdf)}`);
      await p.keyboard.press('Meta+Alt+KeyE');
      await p.waitForTimeout(500);
      comprobar(await p.evaluate((a) => document.querySelectorAll(`${a} .cm-llamada`).length > 0, A), 'al cerrar el PDF, las notas al pie vuelven al margen');

      // índice en «LaTeX»: lleva al apartado y lo marca
      await p.locator(`${A} .ed-ir`).nth(8).click();
      await p.waitForTimeout(400);
      comprobar(await p.evaluate((a) => !!document.querySelector(`${a} .ed-ir[aria-current="true"]`), A), 'en «LaTeX» el índice debe marcar el apartado en curso');

      // cerrar la otra pestaña con su aspa
      await p.hover(`.ed-pestana[data-codigo="${otro}"]`);   // el aspa de una pestaña de detrás sale al pasar el ratón
      await p.click(`.ed-pestana[data-codigo="${otro}"] .ed-p-cerrar`);
      await p.waitForTimeout(150);
      comprobar(await p.evaluate(() => document.querySelectorAll('.ed-pestana').length === 1 && !location.hash.includes('pestanas=')), 'el aspa cierra la pestaña');

      // ⌘R con dos pestañas en la dirección
      await p.goto(`${base}#editor?tema=${otro}&pestanas=${tema},${otro}`);
      await p.waitForSelector(`.ed.activa[data-codigo="${otro}"] .ed-hoja .ed-bloque`, { timeout: 30000, state: 'attached' });
      await p.waitForTimeout(300);
      comprobar(await p.evaluate(() => [...document.querySelectorAll('.ed-pestana')].map((x) => x.dataset.codigo).join(',')) === `${tema},${otro}`, '⌘R debe volver a abrir las dos pestañas');

      // ⌘W cierra la pestaña; volver a Temas
      await p.keyboard.press('Meta+w');
      await p.waitForTimeout(150);
      comprobar(await p.evaluate(() => document.querySelectorAll('.ed-pestana').length === 1), '⌘W cierra la pestaña');
      await p.click('.ed-a-temas');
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
