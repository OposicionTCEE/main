// Capturas de la pantalla Cante (claro y oscuro) con cantes reales y comprobaciones de uso: historial, detalle (lo guardado solo
// enseña la exposición), reproductor con la línea del tiempo, escuchar, pulsar una palabra para ir a ella y el cante sin audio.
// Y lo que se prueba sin guardar (v0.3): Editar, marcas con los botones y arrastrando el borde, seleccionar el texto, quitar una
// marca, cambiar la voz y su nombre, corregir una palabra, Guardar, Deshacer, Eliminar (y deshacerlo), nuevo cante con la
// grabación de muestra y con un audio adjuntado (que se escucha).
// Uso: TCEE_AUDIO=<carpeta de audios> node main/app/pruebas/ver_cante.js <carpeta TCEE> <carpeta de salida>
// (sin TCEE_AUDIO, los audios se buscan en <TCEE>/.cantes-audio; Chromium no lee AAC: para escuchar, un .wav)
'use strict';
const path = require('path');
const fs = require('fs');
const { crear } = require('./servidor');

(async () => {
  const [raiz, salida = '/tmp/app-cante'] = process.argv.slice(2);
  if (!raiz) { console.error('Uso: node ver_cante.js <carpeta TCEE> <carpeta de salida>'); process.exit(1); }
  fs.mkdirSync(salida, { recursive: true });
  const pw = require('playwright');
  let navegador;
  let motor = 'webkit';
  try { navegador = await pw.webkit.launch(); } catch { motor = 'chromium'; navegador = await pw.chromium.launch({ args: ['--autoplay-policy=no-user-gesture-required'] }); }
  const servidor = crear(raiz).listen(0);
  const base = `http://localhost:${servidor.address().port}/app/index.html`;
  const errores = [];
  const fallos = [];
  const comprobar = (cond, texto) => { if (!cond) fallos.push(texto); };

  for (const esquema of ['light', 'dark']) {
    const ctx = await navegador.newContext({ viewport: { width: 1360, height: 860 }, colorScheme: esquema, deviceScaleFactor: 2, reducedMotion: 'reduce' });
    const p = await ctx.newPage();
    p.on('console', (m) => { if (m.type() === 'error' && !/404/.test(m.text())) errores.push(`${esquema}: ${m.text()}`); });
    p.on('response', (r) => { if (r.status() >= 400 && !r.url().includes('/audio/')) errores.push(`${esquema}: ${r.status()} ${r.url()}`); });
    p.on('pageerror', (e) => errores.push(`${esquema}: ${e.message}`));
    const foto = (nombre) => p.screenshot({ path: path.join(salida, `${nombre}${esquema === 'dark' ? '-oscuro' : ''}.png`) });
    const t0 = Date.now();
    await p.goto(`${base}#cante`);
    await p.waitForSelector('.cante-fila, .cante .aviso, .cante .vacio', { timeout: 30000 });
    await p.waitForSelector('.cante-texto, .cante-detalle .aviso', { timeout: 30000 });
    const ms = Date.now() - t0;
    await p.waitForTimeout(300);
    await foto('cante');
    const d = await p.evaluate(() => ({
      filas: [...document.querySelectorAll('.cante-fila')].map((a) => a.dataset.id),
      elegida: (document.querySelector('.cante-fila.elegida') || {}).dataset?.id,
      parrafos: document.querySelectorAll('.cante-texto p').length,
      noExpo: document.querySelectorAll('.cante-texto p:not(.t-exposicion)').length,
      guardado: !!document.querySelector('.cante-det-codigo .cante-candado'),
      direccion: location.hash,
    }));
    if (esquema === 'light') console.log(`Abrir Cante: ${ms} ms · ${JSON.stringify({ ...d, filas: d.filas.length })}`);
    const ordenadas = d.filas.slice().sort((a, b) => b.localeCompare(a));
    comprobar(d.filas.length >= 2 && JSON.stringify(d.filas) === JSON.stringify(ordenadas) && d.elegida === d.filas[0], `el historial, del más reciente al más antiguo, con el primero elegido: ${JSON.stringify(d)}`);
    comprobar(d.parrafos > 5 && d.guardado && d.noExpo === 0, `un cante guardado enseña solo la exposición: ${JSON.stringify(d)}`);

    // el que tiene audio (en las pruebas, un WAV de 90 s): escuchar y pulsar una palabra
    const conAudio = d.filas.find((id) => id.includes('3.B.19'));
    await p.click(`.cante-fila[data-id="${conAudio}"]`);
    await p.waitForSelector('.cante-play', { timeout: 15000 });
    await p.waitForTimeout(300);
    // «Nuevo», bajo el título y encima de la lista; al elegir un cante, la pantalla no se mueve (el título sigue a la vista)
    const sitio = await p.evaluate(() => {
      const b = document.querySelector('.cante-nuevo-boton').getBoundingClientRect();
      const l = document.querySelector('.cante-historial').getBoundingClientRect();
      const h = document.querySelector('.cante .cabecera h1').getBoundingClientRect();
      return { texto: document.querySelector('.cante-nuevo-boton').textContent.trim(), encima: b.bottom <= l.top + 1 && Math.abs(b.left - l.left) < 2, bajoTitulo: b.top >= h.bottom,
        desplazado: document.getElementById('principal').scrollTop };
    });
    comprobar(sitio.texto === 'Nuevo' && sitio.encima && sitio.bajoTitulo && sitio.desplazado === 0, `«Nuevo» encima de la lista y sin saltos al elegir un cante: ${JSON.stringify(sitio)}`);
    const linea = await p.evaluate(() => ({
      expo: document.querySelectorAll('.cante-pista .cante-tramo.expo').length,
      desc: document.querySelectorAll('.cante-pista .cante-tramo.desc').length,
      voces: document.querySelectorAll('.cante-pista-voces .cante-tramo').length,
      leyendaVoces: document.querySelectorAll('.cante-voz-ley').length,
      direccion: location.hash,
    }));
    comprobar(linea.expo >= 1 && linea.desc >= 1 && linea.voces > 1 && linea.leyendaVoces >= 2 && linea.direccion.includes(encodeURIComponent(conAudio)),
      `línea del tiempo con tramos y voces: ${JSON.stringify(linea)}`);
    if (esquema === 'light') {
      await p.click('.cante-play');
      await p.waitForTimeout(1200);
      const sonando = await p.evaluate(() => document.querySelector('.cante-ahora').textContent);
      comprobar(sonando !== '00:00', `al escuchar avanza el tiempo: ${sonando}`);
      // pulsar una palabra (dentro de los 90 s del audio de prueba) lleva a ella
      const objetivo = await p.evaluate(() => {
        const w = [...document.querySelectorAll('.cante-texto .w')].find((x) => { const p = x.closest('p').querySelector('.cante-t'); return p && Number(p.dataset.ir) > 30 && Number(p.dataset.ir) < 80; });
        if (!w) return null;
        w.scrollIntoView({ block: 'center' });
        return w.dataset.k;
      });
      if (objetivo != null) {
        await p.click(`.cante-texto .w[data-k="${objetivo}"]`);
        await p.waitForTimeout(400);
        await p.waitForTimeout(800);
        const tras = await p.evaluate(() => {
          const [m, s] = document.querySelector('.cante-ahora').textContent.split(':').map(Number);
          return { t: m * 60 + s, actual: !!document.querySelector('.cante-texto .w.actual') };
        });
        comprobar(tras.t >= 29 && tras.t <= 85 && tras.actual, `pulsar una palabra lleva a su instante y se resalta la que suena: ${JSON.stringify(tras)}`);
      } else fallos.push('no encuentro una palabra entre los 30 y los 80 s');
      await p.keyboard.press(' ');
      await p.waitForTimeout(200);
      comprobar(await p.evaluate(() => document.querySelector('.cante-play').getAttribute('aria-label') === 'Escuchar'), 'el espacio pausa');
      // la velocidad se recuerda
      await p.click('[data-vel="1.5"]');
      comprobar(await p.evaluate(() => document.querySelector('[data-vel="1.5"]').getAttribute('aria-pressed') === 'true'), 'la velocidad elegida queda marcada');
    }
    await p.evaluate(() => { document.getElementById('principal').scrollTop = 0; });
    await foto('cante-audio');
    if (esquema === 'light') await probarEdicion(p, foto, comprobar, conAudio);
    await probarNuevo(p, foto, comprobar, esquema, path.join(process.env.TCEE_AUDIO || path.join(raiz, '.cantes-audio'), '2026-11-25_1800_3.B.19.wav'));
    await p.click(`.cante-fila[data-id="${conAudio}"]`);
    await p.waitForSelector('.cante-play', { timeout: 15000 });

    // el que no está guardado: también el material complementario y lo descartado; su audio no está en este Mac
    const sinGuardar = d.filas.find((id) => id.startsWith('2026-11-12'));
    if (sinGuardar) {
      await p.click(`.cante-fila[data-id="${sinGuardar}"]`);
      await p.waitForSelector('.cante-sin-audio', { timeout: 15000 });
      const libre = await p.evaluate(() => ({
        comp: document.querySelectorAll('.cante-texto p.t-complementario').length,
        candado: !!document.querySelector('.cante-det-codigo .cante-candado'),
        aviso: document.querySelector('.cante-sin-audio').textContent,
      }));
      comprobar(libre.comp > 0 && !libre.candado && /no está en este Mac/.test(libre.aviso), `sin guardar se ve todo; sin audio, se dice: ${JSON.stringify(libre)}`);
      await p.evaluate(() => { const c = document.querySelector('.cante-texto p.t-complementario'); if (c) c.scrollIntoView({ block: 'center' }); });
      await p.waitForTimeout(200);
      await foto('cante-complementario');
    }
    // salir de la sección para el audio
    await p.evaluate(() => { if (document.body.classList.contains('menu-oculto')) window.App.alternarMenu(); });   // 0.10: fuera de Temas, el menú se enseña con ⌥S
    await p.click('a[data-seccion="temas"]');
    await p.waitForSelector('.lomo', { timeout: 30000 });
    await ctx.close();
  }
  await navegador.close();
  servidor.close();
  if (errores.length) console.log(`Errores en la consola:\n  ${errores.join('\n  ')}`);
  if (fallos.length) console.log(`Comprobaciones que fallan:\n  ${fallos.join('\n  ')}`);
  console.log(`Motor: ${motor}. Capturas en ${salida}`);
  process.exit(errores.length || fallos.length ? 1 : 0);
})().catch((e) => { console.error(e); process.exit(1); });

const segundos = (txt) => txt.split(':').map(Number).reduce((n, x) => n * 60 + x, 0);

/** Lo que se cambia sin guardar en un cante con audio (el 3.B.19, guardado: primero Editar) */
async function probarEdicion(p, foto, comprobar, id) {
  const ver = () => p.evaluate(() => ({
    banda: !!document.querySelector('.cante-prueba'),
    etiqueta: (document.querySelector('.cante-fila.elegida .cante-de-prueba') || {}).textContent || '',
    candado: !!document.querySelector('.cante-det-codigo .cante-candado'),
    editable: !!document.querySelector('.cante-texto.editable'),
    marcas: !!document.querySelector('.cante-marcas'),
    descartes: document.querySelectorAll('.cante-descartes li').length,
    resumen: (document.querySelector('.cante-resumen') || {}).textContent || '',
    noExpo: document.querySelectorAll('.cante-texto p:not(.t-exposicion)').length,
  }));
  await p.click('[data-c="editar"]');
  await p.waitForSelector('.cante-marcas');
  let v = await ver();
  comprobar(v.banda && v.etiqueta === 'cambios' && !v.candado && v.editable && v.noExpo > 0, `Editar: aviso de prueba, etiqueta en el historial y se ve todo: ${JSON.stringify(v)}`);
  const descartesAntes = v.descartes;

  // una palabra de la primera parte del audio de prueba (dura 90 s): la 30.ª del primer párrafo de la exposición. Pulsarla la
  // elige y lleva el audio a ella; ahí empieza la exposición
  const k = await p.evaluate(() => {
    const par = [...document.querySelectorAll('.cante-texto p')].find((x) => Number(x.querySelector('.cante-t').dataset.ir) >= 10);
    const w = par && par.querySelectorAll('.w')[30];
    if (w) w.scrollIntoView({ block: 'center' });
    return w ? w.dataset.k : null;
  });
  if (k == null) { comprobar(false, 'no encuentro el primer párrafo de la exposición'); return; }
  await p.click(`.cante-texto .w[data-k="${k}"]`);
  await p.waitForTimeout(250);
  const enPalabra = segundos(await p.textContent('.cante-ahora'));
  comprobar(enPalabra > 14 && enPalabra < 75, `pulsar una palabra (sin guardar) lleva el audio a ella sin hacerlo sonar: ${enPalabra} s`);
  await p.click('[data-m="ini"]');
  v = await ver();
  const ini = /Exposición de (\d+:\d+)/.exec(v.resumen);
  comprobar(ini && Math.abs(segundos(ini[1]) - enPalabra) <= 1, `Inicio de la exposición aquí: ${v.resumen} (sonaba ${enPalabra} s)`);

  // descartar con los botones: desde aquí, 6 s más adelante, fin del descarte
  await p.click('[data-m="desc"]');
  const enCurso = await p.evaluate(() => !!document.querySelector('.cante-tramo.en-curso') && /Fin del descarte/.test(document.querySelector('[data-m="desc"]').textContent));
  for (let i = 0; i < 3; i++) await p.keyboard.press('ArrowRight');
  await p.click('[data-m="desc"]');
  v = await ver();
  comprobar(enCurso && v.descartes === descartesAntes + 1, `descartar desde aquí y fin del descarte: ${JSON.stringify({ enCurso, ...v })}`);

  // arrastrar el borde final de la exposición
  const borde = await p.$('[data-borde="fin"]');
  const finAntes = /a (\d+:\d+(?::\d+)?):/.exec(v.resumen);
  if (borde) {
    const b = await borde.boundingBox();
    await p.mouse.move(b.x + b.width / 2, b.y + b.height / 2);
    await p.mouse.down();
    await p.mouse.move(b.x + b.width / 2 - 60, b.y + b.height / 2, { steps: 5 });
    await p.mouse.up();
  }
  v = await ver();
  const finDespues = /a (\d+:\d+(?::\d+)?):/.exec(v.resumen);
  comprobar(borde && finAntes && finDespues && segundos(finDespues[1]) < segundos(finAntes[1]) - 30, `arrastrar el borde final la acorta: ${finAntes && finAntes[1]} → ${finDespues && finDespues[1]}`);

  // seleccionar arrastrando sobre el texto y descartar la selección
  const par = await p.evaluate(() => {
    const ws = [...document.querySelectorAll('.cante-texto .w')].filter((x) => { const t = Number(x.closest('p').querySelector('.cante-t').dataset.ir); return t > 60 && t < 300; });
    if (ws.length < 8) return null;
    ws[0].scrollIntoView({ block: 'center' });
    return [ws[0].dataset.k, ws[6].dataset.k];
  });
  if (par) {
    const a = await (await p.$(`.cante-texto .w[data-k="${par[0]}"]`)).boundingBox();
    const z = await (await p.$(`.cante-texto .w[data-k="${par[1]}"]`)).boundingBox();
    await p.mouse.move(a.x + 3, a.y + a.height / 2);
    await p.mouse.down();
    await p.mouse.move(z.x + z.width - 3, z.y + z.height / 2, { steps: 6 });
    await p.mouse.up();
    const sel = await p.evaluate(() => ({ info: document.querySelector('.cante-selinfo').textContent, n: document.querySelectorAll('.cante-texto .w.sel').length,
      activos: document.querySelectorAll('.cante-seltxt [data-s]:not(:disabled)').length }));
    comprobar(/Selección: 7 palabras/.test(sel.info) && sel.n === 7 && sel.activos >= 2, `seleccionar arrastrando: ${JSON.stringify(sel)}`);
    await foto('cante-edicion');
    const antes = (await ver()).descartes;
    await p.click('[data-s="desc"]');
    v = await ver();
    comprobar(v.descartes === antes + 1 && !(await p.$('.cante-texto .w.sel')), `Descartar selección: ${antes} → ${v.descartes}`);
  } else comprobar(false, 'no encuentro palabras entre los 60 y los 300 s');

  // el ✕ de un descarte en el texto lo quita
  const antesX = (await ver()).descartes;
  await p.evaluate(() => { const x = document.querySelector('.cante-quitar[data-quitar^="d"]'); if (x) x.scrollIntoView({ block: 'center' }); });
  await p.click('.cante-quitar[data-quitar^="d"]');
  v = await ver();
  comprobar(v.descartes === antesX - 1, `el ✕ quita un descarte: ${antesX} → ${v.descartes}`);

  // cambiar la voz de una intervención (menú junto a su etiqueta)
  const voz = await p.evaluate(() => { const x = document.querySelector('.cante-voz.clic'); x.scrollIntoView({ block: 'center' }); return { k: x.dataset.hk, nombre: x.textContent }; });
  await p.click(`.cante-voz.clic[data-hk="${voz.k}"]`);
  await p.waitForSelector('.cante-menuvoz');
  await foto('cante-voces');
  await p.click('.cante-menuvoz [data-mv]:not(:disabled)');
  const vozDespues = await p.evaluate((k) => { const w = document.querySelector(`.cante-texto .w[data-k="${k}"]`); const e = w && w.closest('.cante-p').querySelector('.cante-voz'); return { menu: !!document.querySelector('.cante-menuvoz'), nombre: e ? e.textContent : null }; }, voz.k);
  comprobar(!vozDespues.menu && vozDespues.nombre && vozDespues.nombre !== voz.nombre, `cambiar la voz: ${voz.nombre} → ${JSON.stringify(vozDespues)}`);

  // el nombre de una voz
  await p.fill('.cante-voz-nombre[data-voz="0"]', 'Preparadora');
  await p.press('.cante-voz-nombre[data-voz="0"]', 'Tab');
  const nombres = await p.evaluate(() => [...document.querySelectorAll('.cante-texto .cante-voz')].map((x) => x.textContent));
  comprobar(nombres.includes('Preparadora'), `cambiar el nombre de una voz: ${[...new Set(nombres)].join(', ')}`);

  // corregir una palabra con doble clic
  const kc = await p.evaluate(() => { const w = document.querySelectorAll('.cante-texto .w')[20]; w.scrollIntoView({ block: 'center' }); return w.dataset.k; });
  await p.dblclick(`.cante-texto .w[data-k="${kc}"]`);
  await p.waitForSelector('.cante-editor');
  await foto('cante-corregir');
  await p.fill('.cante-editor input[type="text"]', 'PRUEBA');
  await p.press('.cante-editor input[type="text"]', 'Enter');
  const corregida = await p.evaluate(() => ({ editor: !!document.querySelector('.cante-editor'), hay: [...document.querySelectorAll('.cante-texto .w')].some((x) => x.textContent === 'PRUEBA') }));
  comprobar(!corregida.editor && corregida.hay, `corregir una palabra: ${JSON.stringify(corregida)}`);

  // Guardar (de prueba): solo la exposición; Deshacer: vuelve a ser el de la carpeta
  await p.click('[data-c="guardar"]');
  v = await ver();
  const aviso = await p.evaluate(() => (document.querySelector('.cante-aviso-flotante') || {}).textContent || '');
  comprobar(v.candado && !v.marcas && v.noExpo === 0 && /Cante guardado/.test(aviso), `Guardar: ${JSON.stringify({ ...v, aviso })}`);
  await p.click('[data-c="deshacer"]');
  v = await ver();
  const vuelto = await p.evaluate(() => ![...document.querySelectorAll('.cante-texto .w')].some((x) => x.textContent === 'PRUEBA'));
  comprobar(!v.banda && !v.etiqueta && v.candado && vuelto, `Deshacer los cambios: ${JSON.stringify({ ...v, vuelto })}`);

  // Eliminar (de prueba) y deshacerlo
  await p.click('[data-c="eliminar"]');
  await p.waitForSelector('.cante-pregunta');
  await p.click('.cante-pregunta [data-si]');
  await p.waitForTimeout(300);
  const fuera = !(await p.$(`.cante-fila[data-id="${id}"]`));
  await p.click('[data-c="avisoDeshacer"]');
  await p.waitForSelector(`.cante-fila[data-id="${id}"]`, { timeout: 5000 }).catch(() => {});
  const vuelve = !!(await p.$(`.cante-fila[data-id="${id}"]`));
  comprobar(fuera && vuelve, `Eliminar (de prueba) y deshacerlo: ${JSON.stringify({ fuera, vuelve })}`);
}

/** Nuevo cante: el formulario, la grabación de muestra y un audio adjuntado que se puede escuchar */
async function probarNuevo(p, foto, comprobar, esquema, wav) {
  await p.evaluate(() => { document.getElementById('principal').scrollTop = 0; });
  await p.click('[data-c="nuevo"]');
  await p.waitForSelector('.cante-nuevo #c-tema');
  const form = await p.evaluate(() => ({ grupos: [...document.querySelectorAll('#c-tema optgroup')].map((g) => g.label), opciones: document.querySelectorAll('#c-tema option').length }));
  comprobar(form.opciones > 100 && form.grupos.includes('3.º ejercicio · parte A') && form.grupos.includes('Semana en curso del calendario'), `formulario del nuevo cante: ${JSON.stringify(form)}`);
  await p.fill('#c-obj', '1');
  // adjuntar un audio (el selector de ficheros del sistema; en la app, el de macOS)
  const [elegir] = await Promise.all([p.waitForEvent('filechooser'), p.click('[data-c="adjuntar"]')]);
  await elegir.setFiles(wav);
  await p.waitForSelector('.cante-adj');
  const adj = await p.evaluate(() => document.querySelector('.cante-adj > p').textContent);
  comprobar(/1 audio · 01:30 en total/.test(adj), `audio adjuntado con su duración: ${adj}`);
  await foto('cante-nuevo');
  if (esquema === 'light') {
    await p.click('[data-c="juntar"]');
    await p.waitForSelector('.cante-fila.elegida .cante-de-prueba');
    await p.waitForSelector('.cante-play', { timeout: 10000 });
    const nuevo = await p.evaluate(() => ({ etiqueta: document.querySelector('.cante-fila.elegida .cante-de-prueba').textContent, datos: document.querySelector('.cante-det-datos').textContent, banda: document.querySelector('.cante-prueba').textContent }));
    await p.click('.cante-play');
    await p.waitForTimeout(1200);
    const suena = segundos(await p.textContent('.cante-ahora'));
    await p.click('.cante-play');
    comprobar(nuevo.etiqueta === 'prueba' && /adjuntado \(1 audio\)/.test(nuevo.datos) && /no se guarda/.test(nuevo.banda) && suena >= 1, `cante de prueba con el audio adjuntado, que se escucha: ${JSON.stringify({ ...nuevo, suena })}`);
    await p.evaluate(() => { document.getElementById('principal').scrollTop = 0; });
    await p.click('[data-c="nuevo"]');
    await p.waitForSelector('.cante-nuevo #c-tema');
  } else await p.click('[data-c="adjCancelar"]');
  // la grabación de muestra: cronómetro, objetivo y nivel; Terminar crea un cante de prueba (en oscuro, Descartar)
  await p.click('[data-c="empezar"]');
  await p.waitForSelector('.cante-grabando');
  await p.waitForTimeout(1400);
  const g = await p.evaluate(() => ({ reloj: document.querySelector('.cante-reloj').textContent, resto: document.querySelector('.cante-resto').textContent }));
  comprobar(g.reloj === '00:01' && /Objetivo 1 min · quedan 00:5\d/.test(g.resto), `grabación de muestra: ${JSON.stringify(g)}`);
  await foto('cante-grabando');
  if (esquema === 'light') {
    await p.click('[data-c="terminar"]');
    await p.waitForSelector('.cante-fila.elegida .cante-de-prueba');
    const fin = await p.evaluate(() => ({ sinAudio: (document.querySelector('.cante-sin-audio') || {}).textContent || '', n: document.querySelectorAll('.cante-de-prueba').length,
      cuales: [...document.querySelectorAll('.cante-de-prueba')].map((x) => `${x.closest('.cante-fila').dataset.id}: ${x.textContent}`) }));
    comprobar(/Cante de prueba/.test(fin.sinAudio) && fin.n === 2, `Terminar crea un cante de prueba: ${JSON.stringify(fin)}`);
  } else {
    await p.click('[data-c="descartar"]');
    await p.click('[data-c="descartarSi"]');
    await p.waitForSelector('.cante-fila');
  }
}
