// Capturas del editor con temas reales (claro y oscuro) y comprobaciones de uso: pestañas, «Limpio» (abrir un bloque,
// escribir, Esc, Deshacer), «LaTeX» (escribir de corrido, notas al pie en el margen, fórmulas dibujadas que muestran su LaTeX al
// pulsarlas, imágenes bajo su \imagenfit, deshacer), índice con su propia barra, PDF, ⌘R, la nota por pasos (texto → tema en el
// buscador → ¿viene del abierto?), el menú plegable y el carrusel de ⌃Tab, y el editor sin temas abiertos.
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
    // con el menú plegado, como se trabajará en el editor (abierto, a este ancho no cabe el margen de las notas)
    await ctx.addInitScript(() => { try { localStorage.setItem('tcee.menuOculto', 'true'); } catch { /* sin almacenamiento */ } });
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

      // estructura: órdenes de título y de bloque en carmesí y negrita, aire alrededor, títulos en negrita
      const arriba = await p.evaluate((a) => {
        const o = document.querySelector(`${a} .cm-estructura`);
        return { orden: !!o && Number(getComputedStyle(o).fontWeight) >= 600, aire: document.querySelectorAll(`${a} .cm-aire`).length };
      }, A);
      comprobar(arriba.orden && arriba.aire > 0, `las órdenes de bloque deben ir en carmesí y negrita, con aire: ${JSON.stringify(arriba)}`);
      comprobar(await bajarHasta(`${A} .cm-tit-negrita`), 'el texto de un título debe ir en negrita');
      comprobar(await bajarHasta(`${A} .cm-negrita, ${A} .cm-cursiva`), 'lo de dentro de \\textbf y \\textit debe verse en negrita o cursiva');
      // plegar un apartado desde su flecha (sale al pasar por los números de línea)
      await bajarHasta(`${A} .cm-tit-negrita`);
      await p.hover(`${A} .cm-gutters`);
      await p.locator(`${A} .cm-marca-pliegue:not(.cerrado)`).first().click();
      await p.waitForTimeout(200);
      comprobar(await p.evaluate((a) => !!document.querySelector(`${a} .cm-pliegue-corto`), A), 'la flecha debe plegar el apartado');
      await foto('editor-latex-plegado');
      await p.click(`${A} .cm-pliegue-corto`);
      await p.waitForTimeout(150);

      // una nota del margen con fórmulas se ve dibujada
      comprobar(await bajarHasta(`${A} .cm-nota.con-vista .katex`), 'una nota del margen con fórmulas debe verse dibujada');

      // fórmulas dibujadas: al pulsar una sale su LaTeX y, al irse de ella, vuelve a verse dibujada
      comprobar(await bajarHasta(`${A} .cm-mates-linea .katex`), 'en «LaTeX» las fórmulas deben verse dibujadas');
      // se cuentan las fórmulas dibujadas de la línea de la fórmula pulsada (con la vista de CodeMirror: no depende del desplazamiento)
      const enSuLinea = () => p.evaluate((a) => {
        const v = window.CM.EditorView.findFromDOM(document.querySelector(`${a} .cm-editor`));
        return [...document.querySelectorAll(`${a} .cm-mates-linea`)].filter((el) => v.state.doc.lineAt(v.posAtDOM(el)).number === window.__lineaFormula).length;
      }, A);
      await p.evaluate((a) => {   // la fórmula más cerca del centro de la vista
        const sc = document.querySelector(`${a} .cm-scroller`).getBoundingClientRect();
        const medio = (sc.top + sc.bottom) / 2;
        const f = [...document.querySelectorAll(`${a} .cm-mates-linea`)]
          .sort((x, y) => Math.abs(x.getBoundingClientRect().top - medio) - Math.abs(y.getBoundingClientRect().top - medio))[0];
        f.setAttribute('data-prueba', '1');
        const v = window.CM.EditorView.findFromDOM(document.querySelector(`${a} .cm-editor`));
        window.__lineaFormula = v.state.doc.lineAt(v.posAtDOM(f)).number;
      }, A);
      const antesF = await enSuLinea();
      await p.click(`${A} .cm-mates-linea[data-prueba]`);
      await p.waitForTimeout(150);
      const alPulsar = await p.evaluate((a) => {
        const v = window.CM.EditorView.findFromDOM(document.querySelector(`${a} .cm-editor`));
        const linea = v.state.doc.lineAt(v.state.selection.main.head);
        return { suLinea: linea.number === window.__lineaFormula, dolar: linea.text.includes('$') };
      }, A);
      const nAlPulsar = await enSuLinea();
      comprobar(alPulsar.suLinea && alPulsar.dolar && nAlPulsar === antesF - 1, `al pulsar una fórmula debe verse su LaTeX: ${JSON.stringify({ antesF, nAlPulsar, ...alPulsar })}`);
      // se sale de ella con el teclado: al principio de la línea y dos líneas más arriba
      await p.keyboard.press('Home');
      await p.keyboard.press('ArrowUp');
      await p.keyboard.press('ArrowUp');
      await p.waitForTimeout(150);
      comprobar(await enSuLinea() === antesF, 'al salir de la fórmula debe volver a verse dibujada');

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

      // otra pestaña, desde el buscador de la barra (⌘P)
      await p.keyboard.press('Meta+p');
      await p.keyboard.type(otro.replace(/\./g, ''));
      await p.waitForSelector('.ed-resultado', { timeout: 30000 });
      await p.keyboard.press('Enter');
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
      // nota nueva (⌘⇧N), por pasos como en VS Code: el texto → Intro → el tema, en el buscador (↓ ↑ e Intro) → ¿viene del abierto? → Intro
      const herr = await p.evaluate(() => {
        const b = document.querySelector('.ed-pestanas').getBoundingClientRect();
        const nota = document.querySelector('.ed-boton-nota').getBoundingClientRect();
        const busc = document.querySelector('.ed-buscador').getBoundingClientRect();
        return { derecha: Math.round(b.right - busc.right), notaIzq: nota.right <= busc.left, sinTemas: !document.querySelector('.ed-a-temas') };
      });
      // a la derecha, dejando sitio al botón ⚙ de los Ajustes (40 px)
      const engrane = await p.evaluate(() => { const g = document.getElementById('boton-ajustes').getBoundingClientRect(); const b = document.querySelector('.ed-buscador').getBoundingClientRect(); return { libre: g.left >= b.right, alto: Math.round(g.top + g.height / 2) }; });
      comprobar(herr.derecha < 60 && herr.notaIzq && herr.sinTemas && engrane.libre, `la nota y el buscador, a la derecha (la nota a la izquierda del buscador, el ⚙ a su derecha) y sin «‹ Temas»: ${JSON.stringify({ ...herr, ...engrane })}`);
      await p.keyboard.press('Meta+Shift+n');
      await p.waitForSelector('.ed-nota-texto');
      await p.keyboard.type(`Revisar esto en el ${tema.replace(/\./g, '')}`);
      await foto('editor-nota');
      await p.keyboard.press('Enter');
      await p.waitForSelector('.ed-buscador.en-nota');
      await p.waitForFunction(() => !document.querySelector('.ed-grupo-nota'), null, { timeout: 90000 });   // las sugerencias del índice completo
      await p.waitForTimeout(150);
      await foto('editor-nota-destino');
      const primero = await p.evaluate(() => (document.querySelector('.ed-resultado[aria-selected="true"] .ed-resultado-codigo') || {}).textContent);
      comprobar(primero === tema, `la primera sugerencia debe ser el tema cuyo código lleva la nota: ${primero}`);
      await p.keyboard.press('ArrowDown');
      await p.keyboard.press('ArrowDown');
      await p.keyboard.press('ArrowUp');
      await p.keyboard.press('ArrowUp');
      await p.keyboard.press('Enter');
      await p.waitForSelector('.ed-opcion');
      await foto('editor-nota-origen');
      const opciones = await p.evaluate(() => [...document.querySelectorAll('.ed-opcion-titulo')].map((x) => x.textContent));
      comprobar(opciones.length === 2 && opciones.includes(`Desde ${otro}`), `el tercer paso pregunta si viene del tema abierto: ${JSON.stringify(opciones)}`);
      if (opciones[0] !== `Desde ${otro}`) await p.keyboard.press('ArrowDown');
      await p.keyboard.press('Enter');
      await p.waitForSelector('.ed-nota-hecha:not([hidden])', { timeout: 15000 });
      const hecha = await p.textContent('.ed-nota-hecha');
      comprobar(hecha.includes(tema) && hecha.includes(`desde ${otro}`), `la nota va al tema cuyo código lleva, desde el abierto: ${hecha}`);
      comprobar(await p.evaluate(() => document.querySelector('.ed-desplegable').hidden && !document.querySelector('.ed-buscador.en-nota')
        && document.querySelector('.ed-buscar').placeholder === 'Buscar tema'), 'al mandarla se cierra y el buscador vuelve a ser buscador');
      await foto('editor-nota-hecha');
      // Esc a medias la deja, y lo escrito sigue ahí la próxima vez
      await p.keyboard.press('Meta+Shift+n');
      await p.waitForSelector('.ed-nota-texto');
      await p.keyboard.type('borrador');
      await p.keyboard.press('Escape');
      await p.keyboard.press('Meta+Shift+n');
      await p.waitForSelector('.ed-nota-texto');
      comprobar(await p.inputValue('.ed-nota-texto') === 'borrador', 'lo escrito en una nota dejada a medias sigue ahí');
      await p.fill('.ed-nota-texto', '');
      await p.keyboard.press('Escape');
      await p.waitForTimeout(100);
      // de un tema abierto al otro: ⌘⌥← (⌃Tab es ahora el carrusel de secciones)
      await p.keyboard.press('Meta+Alt+ArrowLeft');
      await p.waitForTimeout(200);
      const vuelta = await p.evaluate((a) => ({
        activa: document.querySelector('.ed-pestana.activa').dataset.codigo,
        estado: document.querySelector(`${a} .ed-estado`).innerText,
        sucia: document.querySelector('.ed-pestana.activa').classList.contains('sucia'),
      }), A);
      comprobar(vuelta.activa === tema && /2 cambios/.test(vuelta.estado) && vuelta.sucia, `⌘⌥← vuelve al primer tema con sus cambios (el párrafo y la nota): ${JSON.stringify(vuelta)}`);

      // ⌃Tab: el carrusel de secciones aparece mientras se mantiene ⌃ y cambia al soltarla (a la última usada: Temas)
      await p.keyboard.down('Control');
      await p.keyboard.press('Tab');
      await p.waitForSelector('.carrusel:not([hidden])');
      await p.keyboard.press('Tab');
      await p.keyboard.press('Shift+Tab');
      await foto('carrusel');
      const enCarrusel = await p.evaluate(() => ({ elegida: document.querySelector('.carrusel-elem.elegido').dataset.seccion, sigue: location.hash.startsWith('#editor'),
        detalle: (document.querySelector('.carrusel-elem[data-seccion="editor"] .carrusel-detalle') || {}).textContent }));
      await p.keyboard.up('Control');
      await p.waitForTimeout(300);
      const trasCarrusel = await p.evaluate(() => ({ hash: location.hash, oculto: document.querySelector('.carrusel').hidden }));
      comprobar(enCarrusel.sigue && enCarrusel.elegida === 'temas' && /y 1 más/.test(enCarrusel.detalle || ''), `con ⌃ pulsada no cambia y elige la anterior: ${JSON.stringify(enCarrusel)}`);
      comprobar(trasCarrusel.hash.startsWith('#temas') && trasCarrusel.oculto, `al soltar ⌃ va a la elegida: ${JSON.stringify(trasCarrusel)}`);
      // una pulsación rápida de ⌃Tab vuelve a la anterior (el editor), sin llegar a enseñar el carrusel, con las dos pestañas como estaban
      await p.keyboard.down('Control');
      await p.keyboard.press('Tab');
      await p.keyboard.up('Control');
      await p.waitForSelector(`.ed.activa[data-codigo="${tema}"]`, { state: 'attached' });
      comprobar(await p.evaluate(() => document.querySelectorAll('.ed-pestana').length === 2 && document.querySelector('.carrusel').hidden), '⌃Tab rápido vuelve al editor con los temas abiertos');
      // el menú (plegado en el editor; 0.10: sin botón): ⌥S lo despliega (también con el foco en el editor) y el editor se estrecha; otra vez ⌥S lo pliega
      const medir = () => p.evaluate(() => ({ ancho: document.getElementById('editor').getBoundingClientRect().width, lateral: document.getElementById('lateral').getBoundingClientRect().width,
        hueco: parseFloat(getComputedStyle(document.querySelector('.ed-pestanas')).paddingLeft) }));
      const plegadoAntes = await medir();
      await p.keyboard.press('Alt+KeyS');
      await p.waitForTimeout(350);
      const abierto = await medir();
      await foto('menu-abierto');
      comprobar(plegadoAntes.lateral < 2 && plegadoAntes.hueco < 10 && abierto.lateral > 150 && abierto.ancho < plegadoAntes.ancho - 150 && abierto.hueco < 10,
        `⌥S despliega el menú y el editor se estrecha (sin hueco para un botón): ${JSON.stringify({ plegadoAntes, abierto })}`);
      await p.keyboard.press('Alt+KeyS');
      await p.waitForTimeout(350);
      const plegado = await medir();
      comprobar(plegado.lateral < 2 && plegado.ancho > abierto.ancho + 150, `otra vez ⌥S lo pliega y el editor se ensancha: ${JSON.stringify(plegado)}`);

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

      // ⌘W cierra la pestaña; con la última cerrada, el editor se queda vacío (es una sección del menú)
      await p.keyboard.press('Meta+w');
      await p.waitForTimeout(150);
      comprobar(await p.evaluate(() => document.querySelectorAll('.ed-pestana').length === 1), '⌘W cierra la pestaña');
      await p.keyboard.press('Meta+w');
      await p.waitForSelector('.ed-vacio:not([hidden])');
      await foto('editor-vacio');
      comprobar(await p.evaluate(() => location.hash === '#editor' && document.body.classList.contains('en-editor')), 'sin temas, el editor sigue a la vista');
      await p.keyboard.press('Meta+p');
      await p.keyboard.type(tema.replace(/\./g, ''));
      await p.waitForSelector('.ed-resultado');
      await p.keyboard.press('Enter');
      await p.waitForSelector(`.ed.activa[data-codigo="${tema}"]`, { state: 'attached' });
      comprobar(await p.evaluate(() => document.querySelector('.ed-vacio').hidden), 'desde el editor vacío, ⌘P abre un tema');
      await p.evaluate(() => { if (document.body.classList.contains('menu-oculto')) window.App.alternarMenu(); });   // 0.10: fuera de Temas, el menú se enseña con ⌥S
      await p.click('a[data-seccion="temas"]');
      await p.waitForSelector('.lomo');
      comprobar(await p.evaluate(() => !document.body.classList.contains('en-editor')), 'al volver, sale del editor');
      // en Temas, pulsar otra vez el tema de la ficha abierta la cierra
      await p.locator('.lomo').first().click();
      await p.waitForTimeout(150);
      const conFicha = await p.evaluate(() => !!document.querySelector('.ficha'));
      await p.locator('.lomo').first().click();
      await p.waitForTimeout(150);
      comprobar(conFicha && !(await p.evaluate(() => !!document.querySelector('.ficha'))), 'pulsar otra vez el mismo tema debe cerrar su ficha');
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
