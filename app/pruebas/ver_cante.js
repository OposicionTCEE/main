// Capturas de la pantalla Cante (claro y oscuro) con cantes reales y comprobaciones de uso: historial, detalle (lo guardado solo
// enseña la exposición), reproductor con la línea del tiempo, escuchar, pulsar una palabra para ir a ella y el cante sin audio.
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
