// Capturas de la pantalla Idiomas (claro y oscuro) con el paquete (TCEE/idiomas) y un perfil (TCEE/idiomas-<nombre>) y comprobaciones:
// inicio en la lengua del perfil (interfaz en la lengua estudiada), cambiar de idioma, de bloque y de nivel (también con ← →), abrir una
// ficha, practicarla (fallo, «No lo sé» y acierto, con la corrección ampliada), el resultado y el aviso de prueba con «Deshacer», las
// clases (lista, transcripción, audio que suena, pulsar una palabra, ver un fichero), la biblioteca y un texto de principio a fin
// (lectura, resumen con el modelo, preguntas, resultado), la escucha y la interfaz en castellano (⚙ › Ajustes). Lo de la v0.2, en ver_idiomas_mas.js.
// Uso: node main/app/pruebas/ver_idiomas.js <carpeta TCEE> <carpeta de salida>
'use strict';
const path = require('path');
const fs = require('fs');
const { crear } = require('./servidor');

(async () => {
  const [raiz, salida = '/tmp/app-idiomas'] = process.argv.slice(2);
  if (!raiz) { console.error('Uso: node ver_idiomas.js <carpeta TCEE> <carpeta de salida>'); process.exit(1); }
  fs.mkdirSync(salida, { recursive: true });
  const pw = require('playwright');
  let navegador, motor = 'webkit';
  try { navegador = await pw.webkit.launch(); } catch { motor = 'chromium'; navegador = await pw.chromium.launch({ args: ['--autoplay-policy=no-user-gesture-required'] }); }
  const servidor = crear(raiz).listen(0);
  const base = `http://localhost:${servidor.address().port}/app/index.html`;
  const errores = [], fallos = [];
  const comprobar = (cond, texto) => { if (!cond) fallos.push(texto); };
  const perfilDir = fs.readdirSync(raiz).find((d) => d.startsWith('idiomas-') && fs.existsSync(path.join(raiz, d, 'perfil.json')));
  const ficha = (l, id) => {
    const nombre = `${id.split('.').slice(2).join('.')}.json`;
    const t = path.join(raiz, 'idiomas', l, 'lengua', 'fichas', nombre);
    return JSON.parse(fs.readFileSync(fs.existsSync(t) ? t : path.join(raiz, 'idiomas', l, 'fichas', nombre), 'utf8'));
  };

  for (const esquema of ['light', 'dark']) {
    const ctx = await navegador.newContext({ viewport: { width: 1440, height: 900 }, colorScheme: esquema, deviceScaleFactor: 2, reducedMotion: 'reduce' });
    await ctx.addInitScript(() => { try { localStorage.setItem('tcee.menuOculto', 'false'); } catch { /* */ } });
    const p = await ctx.newPage();
    p.on('console', (m) => { if (m.type() === 'error' && !/404|Failed to load resource/.test(m.text())) errores.push(`${esquema}: ${m.text()}`); });
    p.on('pageerror', (e) => errores.push(`${esquema}: ${e.message}`));
    p.on('response', (r) => { if (r.status() >= 400 && !/\/audio\//.test(r.url())) errores.push(`${esquema}: ${r.status()} ${r.url()}`); });
    const foto = (nombre) => p.screenshot({ path: path.join(salida, `${nombre}${esquema === 'dark' ? '-oscuro' : ''}.png`) });
    const t0 = Date.now();
    await p.goto(`${base}#idiomas`);
    await p.waitForSelector('.idi-cartas, .idi .aviso', { timeout: 60000 });
    const ms = Date.now() - t0;
    const ini = await p.evaluate(() => ({ h1: document.querySelector('.idi-cab h1').textContent, cartas: document.querySelectorAll('.idi-carta').length,
      niveles: document.querySelectorAll('.idi-nivel').length, sesiones: document.querySelectorAll('.idi-sesion-btn').length, lenguas: [...document.querySelectorAll('[data-lengua]')].map((b) => b.textContent),
      vs: document.querySelectorAll('.idi-sesion-btn.en-vs').length }));
    if (esquema === 'light') console.log(`Abrir Idiomas: ${ms} ms · ${JSON.stringify(ini)}`);
    comprobar(ini.h1 === 'English' && ini.cartas > 0 && ini.niveles === 6 && ini.sesiones === 9 && ini.vs === 0, `inicio en inglés (interfaz en la lengua estudiada): ${JSON.stringify(ini)}`);
    await foto('idiomas');

    // francés: interfaz en francés
    await p.click('[data-lengua="fr"]');
    await p.waitForFunction(() => document.querySelector('.idi-cab h1') && document.querySelector('.idi-cab h1').textContent === 'Français', null, { timeout: 30000 });
    await p.waitForSelector('.idi-carta');
    const fr = await p.evaluate(() => ({ boton: document.querySelector('[data-sesion="gramatica"] b').textContent, direccion: location.hash, verbos: !!document.querySelector('.idi-barra-verbos') }));
    comprobar(fr.boton.startsWith('Grammaire') && fr.direccion === '#idiomas?l=fr' && fr.verbos, `francés: interfaz en francés y dirección: ${JSON.stringify(fr)}`);
    await foto('idiomas-fr');

    if (esquema === 'light') {
      // bloque y nivel (botón y flechas)
      await p.click('[data-bloque="lexico"]');
      await p.waitForFunction(() => document.querySelector('[data-bloque="lexico"]').getAttribute('aria-pressed') === 'true');
      const nivelAntes = await p.evaluate(() => document.querySelector('.idi-nivel[aria-selected="true"]').dataset.nivel);
      await p.evaluate(() => document.activeElement && document.activeElement.blur());
      await p.keyboard.press('ArrowLeft');
      await p.waitForTimeout(300);
      const nivelDespues = await p.evaluate(() => document.querySelector('.idi-nivel[aria-selected="true"]').dataset.nivel);
      comprobar(nivelAntes !== nivelDespues, `← cambia de nivel: ${nivelAntes} → ${nivelDespues}`);
      await p.click('[data-bloque="gramatica"]');
      await p.click(`.idi-nivel[data-nivel="${nivelAntes}"]`);
      await p.waitForTimeout(200);
    }

    // una ficha
    const id = await p.evaluate(() => document.querySelector('.idi-carta[data-materia]').dataset.materia);
    await p.click(`.idi-carta[data-materia="${id}"]`);
    await p.waitForSelector('.idi-ficha-cab');
    const fi = await p.evaluate(() => ({ secciones: document.querySelectorAll('.idi-sec').length, titulo: document.querySelector('.idi-ficha-cab h2').textContent, direccion: location.hash,
      es: document.querySelectorAll('.idi-es-btn').length }));
    comprobar(fi.secciones >= 4 && fi.direccion.includes(encodeURIComponent(id).replace(/%2E/g, '.')) || fi.direccion.includes(id), `ficha con sus secciones y su dirección: ${JSON.stringify(fi)}`);
    await foto('idiomas-ficha');
    if (fi.es) {
      await p.click('.idi-es-btn');
      comprobar(await p.evaluate(() => !!document.querySelector('.idi-es-oculta.vista')), 'el botón ES enseña la traducción');
    }

    // practicarla: un fallo, «No lo sé» y un acierto
    await p.click('.idi-barra [data-practicar]');
    await p.waitForSelector('.idi-ej-tarjeta');
    await p.fill('.idi-resp', 'zzz qqq');
    await p.keyboard.press('Enter');
    await p.waitForSelector('.idi-ver.mal');
    if (esquema === 'light') await foto('idiomas-correccion');
    await p.click('[data-a="siguiente"]');
    await p.waitForSelector('.idi-resp:not([disabled])');
    await p.click('[data-a="nose"]');
    await p.waitForSelector('.idi-ver');
    await p.click('[data-a="siguiente"]');
    await p.waitForSelector('.idi-resp:not([disabled])');
    const ej = await p.evaluate(() => { const t = document.querySelector('.idi-ej-tarjeta'); return { id: t.dataset.ej, materia: t.dataset.ejMateria }; });
    const buena = ficha(ej.materia.split('.')[0], ej.materia).ejercicios.find((e) => e.id === ej.id).respuestas[0];
    await p.fill('.idi-resp', buena);
    await p.click('[data-a="comprobar"]');
    await p.waitForSelector('.idi-ver');
    const ok = await p.evaluate(() => document.querySelector('.idi-ver').classList.contains('ok'));
    comprobar(ok, `la respuesta del paquete («${buena}») se da por buena`);
    if (esquema === 'light') await foto('idiomas-practica');
    await p.click('[data-a="terminar"]');
    await p.waitForSelector('.idi-fin');
    const fin = await p.evaluate(() => ({ titulo: document.querySelector('.idi-fin h2').textContent, prueba: !!document.querySelector('.idi-prueba'), fichas: document.querySelectorAll('.idi-fin-fichas div').length }));
    comprobar(/1 sur 3|1 of 3|1 de 3/.test(fin.titulo) && fin.prueba && fin.fichas === 1, `resultado de la sesión, de prueba: ${JSON.stringify(fin)}`);
    await foto('idiomas-fin');

    if (esquema === 'light') {
      // de vuelta en el inicio: la sesión de prueba y su ficha; «Deshacer» lo quita todo
      await p.click('.idi-fin a.primario');
      await p.waitForSelector('.idi-cartas');
      const conPrueba = await p.evaluate((x) => ({ fila: !!document.querySelector('.idi-hist li.prueba'), rosco: !!document.querySelector(`.idi-carta[data-materia="${x}"] .idi-roscos`) }), id);
      comprobar(conPrueba.fila && conPrueba.rosco, `la sesión de prueba sale en Últimas sesiones y en la tarjeta: ${JSON.stringify(conPrueba)}`);
      await p.click('[data-a="deshacerPrueba"]');
      await p.waitForTimeout(300);
      comprobar(await p.evaluate(() => !document.querySelector('.idi-prueba') && !document.querySelector('.idi-hist li.prueba')), '«Deshacer» quita los cambios de prueba');

      // clases: la del audio (en la prueba hay uno), su transcripción y un fichero
      await p.click('[data-ir-vista="clases"]');
      await p.waitForSelector('.idi-k-lista .idi-ctexto');
      const nClases = await p.evaluate(() => document.querySelectorAll('.idi-k-lista .idi-ctexto').length);
      const conAudio = fs.readdirSync(path.join(raiz, perfilDir, 'clases')).find((d) => fs.existsSync(path.join(raiz, perfilDir, 'clases', d, 'audio-1.mp3')) && d.includes('_fr-'));
      await foto('idiomas-clases');
      await p.click(`.idi-k-lista a[href*="${conAudio}"]`);
      await p.waitForSelector('.idi-k-texto .w');
      const cl = await p.evaluate(() => ({ palabras: document.querySelectorAll('.idi-k-texto .w').length, voces: document.querySelectorAll('.idi-k-texto .cante-voz').length, candado: !!document.querySelector('.idi-candado') }));
      comprobar(nClases >= 2 && cl.palabras > 100 && cl.voces > 0, `clases: lista y transcripción con voces: ${JSON.stringify({ nClases, ...cl })}`);
      if (cl.candado) { await p.click('[data-a="claseAudio"]'); }
      await p.waitForSelector('.idi-k-audio .cante-play', { timeout: 15000 });
      await p.click('.idi-k-audio .cante-play');
      await p.waitForTimeout(1500);
      const suena = await p.evaluate(() => document.querySelector('.idi-k-audio .cante-ahora').textContent);
      comprobar(suena !== '0:00', `el audio de la clase suena: ${suena}`);
      const k = await p.evaluate(() => { const ws = document.querySelectorAll('.idi-k-texto .w'); const w = ws[Math.min(60, ws.length - 1)]; w.scrollIntoView({ block: 'center' }); return w.dataset.k; });
      await p.click(`.idi-k-texto .w[data-k="${k}"]`);
      await p.waitForTimeout(600);
      comprobar(await p.evaluate(() => !!document.querySelector('.idi-k-texto .w.actual')), 'pulsar una palabra la hace sonar y se resalta');
      await p.click('.idi-k-audio .cante-play');
      const adj = await p.$('[data-adj]');
      if (adj) {
        await adj.click();
        await p.waitForSelector('.idi-k-pre, .idi-k-ver .aviso', { timeout: 10000 });
        comprobar(await p.evaluate(() => (document.querySelector('.idi-k-pre') || {}).textContent.length > 20), 'se ve el texto de un fichero de la clase');
      }
      await p.evaluate(() => { document.getElementById('principal').scrollTop = 0; });
      await foto('idiomas-clase');

      // biblioteca y un texto de principio a fin
      await p.goto(`${base}#idiomas?l=en`);
      await p.waitForSelector('.idi-cartas');
      await p.click('[data-sesion="lectura"]');
      await p.waitForSelector('.idi-bib .idi-ctexto');
      const bib = await p.evaluate(() => ({ textos: document.querySelectorAll('.idi-textos .idi-ctexto').length, rec: !!document.querySelector('.idi-rec .idi-ctexto') }));
      comprobar(bib.textos > 20 && bib.rec, `biblioteca con textos y uno propuesto: ${JSON.stringify(bib)}`);
      await foto('idiomas-biblioteca');
      await p.selectOption('[data-f="nivel"]', 'B2');
      await p.waitForTimeout(200);
      comprobar(await p.evaluate(() => [...document.querySelectorAll('.idi-textos .idi-chip-niv')].every((x) => x.textContent === 'B2')), 'el filtro de nivel deja solo los de B2');
      await p.selectOption('[data-f="nivel"]', '');
      await p.click('.idi-rec .idi-ctexto');
      await p.waitForSelector('.idi-dlg');
      await p.click('[data-long="corto"]');
      await p.click('[data-dlg="empezar"]');
      await p.waitForSelector('.idi-lectura .idi-par');
      await foto('idiomas-texto');
      // ocho palabras seguidas del texto, para que el resumen tenga algo copiado
      const copia = await p.evaluate(() => { const par = document.querySelector('.idi-par').cloneNode(true); par.querySelector('.idi-par-n').remove(); return par.textContent.trim().split(/\s+/).slice(2, 10).join(' '); });
      await p.fill('.idi-tx-notas', 'ideas, data, connectors');
      await p.click('[data-a="siguienteEtapa"]');
      await p.waitForSelector('.idi-resumen');
      await p.fill('.idi-resumen', `The text explains, in short, that ${copia} and what follows from it for the economy.`);
      await p.click('[data-a="compararResumen"]');
      await p.waitForSelector('.idi-copiado, .idi-ver-bloque');
      const cmp = await p.evaluate(() => ({ copiado: document.querySelectorAll('.idi-copiado').length, cuenta: document.querySelector('.idi-cuenta').textContent }));
      comprobar(cmp.copiado >= 1 && /\d+ words?/.test(cmp.cuenta), `el resumen avisa de lo copiado del texto: ${JSON.stringify(cmp)}`);
      await foto('idiomas-resumen');
      await p.click('[data-a="siguienteEtapa"]');
      const hayPreguntas = await p.waitForSelector('.idi-preg', { timeout: 5000 }).then(() => true).catch(() => false);
      if (hayPreguntas) {
        // la primera pregunta, sea del tipo que sea: botones (verdadero/falso, elegir) o escrita
        const boton = await p.$('.idi-preg:first-of-type [data-resp]');
        if (boton) await boton.click();
        else { await p.fill('.idi-preg:first-of-type [data-escribe]', 'test'); await p.click('.idi-preg:first-of-type [data-comprobar-preg]'); }
        await p.waitForSelector('.idi-preg .idi-ver', { timeout: 10000 });
        const n = await p.evaluate(() => document.querySelectorAll('.idi-preg .idi-ver').length);
        comprobar(n >= 1, 'una pregunta de comprensión se corrige');
        await foto('idiomas-preguntas');
        await p.click('[data-a="siguienteEtapa"]');
      }
      await p.waitForSelector('.idi-res-cifras');
      comprobar(await p.evaluate(() => !!document.querySelector('.idi-prueba')), 'el texto hecho queda de prueba');
      await foto('idiomas-texto-fin');

      // escucha: la etapa con la voz del sistema (o el aviso si no hay)
      await p.goto(`${base}#idiomas?l=fr&vista=biblioteca&modo=escucha`);
      await p.waitForSelector('.idi-bib .idi-ctexto');
      await p.click('.idi-rec .idi-ctexto');
      await p.click('[data-dlg="empezar"]');
      await p.waitForSelector('.idi-escucha');
      const esc = await p.evaluate(() => ({ voz: !!document.querySelector('[data-voz-play]'), aviso: !!document.querySelector('.idi-escucha .aviso'), texto: !!document.querySelector('.idi-escucha .idi-lectura') }));
      comprobar((esc.voz || esc.aviso) && !esc.texto, `escucha sin ver el texto: ${JSON.stringify(esc)}`);
      await foto('idiomas-escucha');

      // ⚙ (la ventana de Ajustes, pestaña Idiomas): interfaz en castellano, de prueba
      await p.goto(`${base}#idiomas?l=fr`);
      await p.waitForSelector('.idi-cartas');
      await p.click('#boton-ajustes');
      await p.waitForSelector('.aj-idiomas [data-aj-fichas="es"]', { timeout: 30000 });
      await p.click('[data-aj-fichas="es"]');
      await p.click('[data-aj="guardar"]');
      await p.waitForFunction(() => document.querySelector('.idi-cab h1') && document.querySelector('.idi-cab h1').textContent === 'Francés', null, { timeout: 30000 });
      comprobar(await p.evaluate(() => /guardados/.test((document.querySelector('.idi-aj-hecho') || {}).textContent || '')), 'Ajustes › Idiomas dice que se ha guardado');
      await p.keyboard.press('Escape');
      comprobar(await p.evaluate(() => document.querySelector('[data-sesion="gramatica"] b').textContent.startsWith('Gramática')), 'con «Interfaz en castellano», todo en castellano');
      await foto('idiomas-es');
    }
    await p.evaluate(() => { if (document.body.classList.contains('menu-oculto')) window.App.alternarMenu(); });   // 0.10: fuera de Temas, el menú se enseña con ⌥S
    await p.click('a[data-seccion="temas"]');
    await p.waitForSelector('.lomo', { timeout: 30000 });
    await ctx.close();
  }
  await navegador.close();
  servidor.close();
  if (errores.length) console.log(`Errores en la consola:\n  ${[...new Set(errores)].join('\n  ')}`);
  if (fallos.length) console.log(`Comprobaciones que fallan:\n  ${fallos.join('\n  ')}`);
  console.log(`Motor: ${motor}. Capturas en ${salida}`);
  process.exit(errores.length || fallos.length ? 1 : 0);
})().catch((e) => { console.error(e); process.exit(1); });
