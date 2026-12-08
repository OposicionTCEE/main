// Capturas y comprobaciones de la forma de onda del Cante y de los trabajos en marcha (de prueba), con la envoltura imitada en la
// página (window.webkit.messageHandlers.tcee): la op «onda» va al servidor de prueba (POST /onda, con ffmpeg, como el panel).
//   - La onda: su sitio se reserva antes de que llegue (la página no se mueve), cubre todo el audio, cada barra lleva el color de
//     su tramo (exposición, material complementario o descartado) y sigue a los tramos al cambiarlos; con una app anterior a la 0.6,
//     el aviso de actualizarla; sin la envoltura, la línea de siempre.
//   - Los trabajos: identificar voces (con el nº de voces) con su avance en el detalle, el historial y el menú; un cante de prueba
//     que se manda transcribir espera en cola (+1 en cola) a que terminen las voces y luego empieza solo; no se identifican voces
//     mientras se transcribe; sigue al cambiar de sección; con el menú oculto, la barrita de su botón; aviso al terminar con «Ver»;
//     Cancelar deja el cante pendiente.
// Uso: node main/app/pruebas/ver_cante_onda.js <carpeta TCEE> <carpeta de salida>
// Fabrica con ffmpeg un audio de prueba tan largo como el cante 3.B.19 (una hora, con frases y silencios) en <salida>/audios y lo
// usa como carpeta de los audios (TCEE_AUDIO).
'use strict';
const path = require('path');
const fs = require('fs');
const { execFileSync } = require('child_process');

const ID = '2026-11-25_1800_3.B.19';

(async () => {
  const [raiz, salida = '/tmp/app-cante-onda'] = process.argv.slice(2);
  if (!raiz) { console.error('Uso: node ver_cante_onda.js <carpeta TCEE> <carpeta de salida>'); process.exit(1); }
  fs.mkdirSync(salida, { recursive: true });

  // el audio de prueba: ruido rosa que sube y baja como una voz, con pausas, de lo que dura la ficha
  const ficha = JSON.parse(fs.readFileSync(path.join(raiz, 'progreso/cantes', `${ID}.json`), 'utf8'));
  const audios = path.join(salida, 'audios');
  fs.mkdirSync(audios, { recursive: true });
  const wav = path.join(audios, ficha.audio);
  const dur = Math.round(Number(ficha.duracion));
  if (!fs.existsSync(wav) || Math.abs(fs.statSync(wav).size - dur * 16000) > 32000) {
    const voz = "volume='(0.3+0.7*abs(sin(2*PI*t*0.37)))*(0.65+0.35*sin(2*PI*t/700))*if(gt(sin(2*PI*t*0.083+sin(t*0.05)),-0.45),1,0.04)':eval=frame";
    execFileSync('ffmpeg', ['-hide_banner', '-nostdin', '-loglevel', 'error', '-y', '-f', 'lavfi', '-i', `anoisesrc=d=${dur}:c=pink:r=8000:a=0.5:s=7`,
      '-af', voz, '-ac', '1', '-c:a', 'pcm_s16le', wav]);
  }
  process.env.TCEE_AUDIO = audios;
  const { crear } = require('./servidor');

  const pw = require('playwright');
  let navegador;
  let motor = 'webkit';
  try { navegador = await pw.webkit.launch(); } catch { motor = 'chromium'; navegador = await pw.chromium.launch({ args: ['--autoplay-policy=no-user-gesture-required'] }); }
  const servidor = crear(raiz).listen(0);
  const base = `http://localhost:${servidor.address().port}/app/index.html`;
  const errores = [];
  const fallos = [];
  const comprobar = (cond, texto) => { if (!cond) fallos.push(texto); };

  // la envoltura, imitada: «onda» al servidor (con un retraso, para ver que la página no se mueve al llegar); lo demás, «no sé»
  const imitar = (o) => {
    window.TCEE_PRUEBA_RAPIDEZ = 1.5;
    window.__puente = { modo: o.modo, espera: o.espera || 0, pedidas: [] };
    window.webkit = { messageHandlers: { tcee: { postMessage(m) {
      window.__puente.pedidas.push(m.op);
      const contestar = (r) => window.Nativo && window.Nativo.respuesta({ ...r, id: m.id });
      if (m.op === 'onda' && window.__puente.modo === 'nueva') {
        fetch('/onda', { method: 'POST', body: JSON.stringify(m) }).then((r) => r.json())
          .then((r) => setTimeout(() => contestar(r), window.__puente.espera))
          .catch((e) => contestar({ ok: false, codigo: 'error', error: String(e) }));
        return;
      }
      setTimeout(() => contestar({ ok: false, codigo: 'op', error: `La app no sabe hacer «${m.op}».` }), 5);
    } } } };
  };

  /** Cómo está dibujada la onda: columnas de barras pintadas y, en cada una, si su color es el de su tramo */
  const leerOnda = () => {
    const cv = document.querySelector('canvas.cante-onda');
    if (!cv || !cv.width) return null;
    const g = cv.getContext('2d');
    const W = cv.width, H = cv.height, w = cv.clientWidth, dpr = W / w;
    const css = getComputedStyle(cv);
    const hex = (v) => { const s = css.getPropertyValue(v).trim(); return [1, 3, 5].map((i) => parseInt(s.slice(i, i + 2), 16)); };
    const col = { expo: hex('--t-expo'), comp: hex('--t-comp'), desc: hex('--t-desc') };
    const tramos = [...document.querySelectorAll('.cante-pista .cante-tramo')].filter((t) => !t.classList.contains('en-curso'))
      .map((t) => ({ tipo: ['desc', 'comp', 'expo'].find((k) => t.classList.contains(k)), a: parseFloat(t.style.left), b: parseFloat(t.style.left) + parseFloat(t.style.width) }));
    const tipo = (p) => (tramos.find((t) => t.tipo === 'desc' && p >= t.a && p < t.b) || tramos.find((t) => t.tipo === 'comp' && p >= t.a && p < t.b) || { tipo: 'expo' }).tipo;
    const borde = (p) => tramos.some((t) => Math.abs(p - t.a) < 0.4 || Math.abs(p - t.b) < 0.4);
    const d = g.getImageData(0, 0, W, H).data;
    const fila = Math.floor(H / 2);
    let columnas = 0, pintadas = 0, muestras = 0, aciertos = 0, altas = 0;
    const tipos = {};
    for (let x = 0; x + 2 <= w; x += 3) {
      columnas++;
      const px = Math.floor((x + 1) * dpr);
      const i = (fila * W + px) * 4;
      if (d[i + 3] < 200) continue;
      pintadas++;
      // alto de la barra: cuántas filas pintadas tiene esa columna
      let alto = 0;
      for (let y = 0; y < H; y++) if (d[(y * W + px) * 4 + 3] > 200) alto++;
      if (alto > H * 0.5) altas++;
      const p = ((x + 1.5) / w) * 100;
      if (borde(p)) continue;
      const t = tipo(p);
      tipos[t] = (tipos[t] || 0) + 1;
      muestras++;
      const c = col[t];
      if (Math.abs(d[i] - c[0]) + Math.abs(d[i + 1] - c[1]) + Math.abs(d[i + 2] - c[2]) < 40) aciertos++;
    }
    return { columnas, pintadas, muestras, aciertos, altas, tipos };
  };

  for (const esquema of ['light', 'dark']) {
    const ctx = await navegador.newContext({ viewport: { width: 1360, height: 860 }, colorScheme: esquema, deviceScaleFactor: 2, reducedMotion: 'reduce' });
    await ctx.addInitScript(imitar, { modo: 'nueva', espera: 1500 });
    const p = await ctx.newPage();
    p.on('console', (m) => { if (m.type() === 'error' && !/404/.test(m.text())) errores.push(`${esquema}: ${m.text()}`); });
    p.on('pageerror', (e) => errores.push(`${esquema}: ${e.message}`));
    const foto = (nombre) => p.screenshot({ path: path.join(salida, `${nombre}${esquema === 'dark' ? '-oscuro' : ''}.png`) });

    // ---------------------------------------------------------------- la onda
    await p.goto(`${base}#cante?id=${encodeURIComponent(ID)}`);
    await p.waitForSelector('.cante-linea.con-onda', { timeout: 30000 });
    const antes = await p.evaluate(() => ({ linea: document.querySelector('.cante-linea').offsetHeight, fijo: document.querySelector('.cante-fijo').offsetHeight,
      espera: !!document.querySelector('.cante-onda-nota.espera'), dibujada: false }));
    await p.waitForFunction(() => {
      const cv = document.querySelector('canvas.cante-onda');
      if (!cv || !cv.width) return false;
      const d = cv.getContext('2d').getImageData(0, 0, cv.width, cv.height).data;
      for (let i = 3; i < d.length; i += 4 * 97) if (d[i] > 200) return true;
      return false;
    }, null, { timeout: 30000 });
    const despues = await p.evaluate(() => ({ linea: document.querySelector('.cante-linea').offsetHeight, fijo: document.querySelector('.cante-fijo').offsetHeight,
      nota: !!document.querySelector('.cante-onda-nota'), pedidas: window.__puente.pedidas.filter((x) => x === 'onda').length }));
    comprobar(antes.espera && antes.linea === despues.linea && antes.fijo === despues.fijo && !despues.nota && despues.pedidas === 1,
      `el sitio de la onda se reserva antes de que llegue (la página no se mueve) y se pide una vez: ${JSON.stringify({ antes, despues })}`);
    const onda = await p.evaluate(leerOnda);
    comprobar(onda && onda.pintadas / onda.columnas > 0.97 && onda.altas > 5 && onda.aciertos / onda.muestras > 0.97 && Object.keys(onda.tipos).length >= 2,
      `la onda cubre todo el audio y cada barra lleva el color de su tramo: ${JSON.stringify(onda)}`);
    await foto('cante-onda');

    if (esquema === 'light') {
      // Editar y marcar la exposición en otro sitio: la onda cambia de colores con los tramos
      await p.click('[data-c="editar"]');
      await p.waitForSelector('[data-m="ini"]');
      const r = await p.evaluate(() => { const b = document.querySelector('.cante-linea').getBoundingClientRect(); return { x: b.left, y: b.top + 10, w: b.width }; });
      await p.mouse.click(r.x + r.w * 0.30, r.y);
      await p.click('[data-m="ini"]');
      await p.mouse.click(r.x + r.w * 0.70, r.y);
      await p.click('[data-m="fin"]');
      await p.waitForTimeout(300);
      const marcada = await p.evaluate(leerOnda);
      comprobar(marcada && marcada.aciertos / marcada.muestras > 0.97 && marcada.tipos.comp > 50 && marcada.tipos.expo > 50,
        `al marcar la exposición, la onda toma los colores nuevos: ${JSON.stringify(marcada)}`);
      // el ancho cambia (menú oculto): se vuelve a dibujar a la nueva medida
      await p.evaluate(() => window.App.alternarMenu());
      await p.waitForTimeout(600);
      const ancha = await p.evaluate(() => { const cv = document.querySelector('canvas.cante-onda'); return { css: cv.clientWidth, px: cv.width, dpr: window.devicePixelRatio }; });
      comprobar(Math.abs(ancha.px - Math.round(ancha.css * ancha.dpr)) <= 1, `al cambiar el ancho, la onda se dibuja a la nueva medida: ${JSON.stringify(ancha)}`);
      await p.evaluate(() => window.App.alternarMenu());
      await p.waitForTimeout(400);
      await foto('cante-onda-marcas');

      // ---------------------------------------------------------------- trabajos (de prueba)
      // identificar voces (2 voces): avance en el detalle, el historial y el menú
      await p.selectOption('.cante-nvoces', '2');
      await p.click('.cante-voces [data-c="voces"]');
      await p.waitForSelector('.cante-trabajo[aria-label="Identificando voces"]');
      await p.waitForTimeout(700);
      const voces = await p.evaluate((id) => ({
        detalle: document.querySelector('.cante-trabajo[aria-label="Identificando voces"] .cante-trabajo-pct').textContent,
        lista: (document.querySelector(`.cante-fila[data-id="${id}"] .cante-estado.en-marcha`) || {}).textContent || '',
        chip: document.querySelector('.tr-chip:not([hidden])') ? document.querySelector('.tr-chip').textContent.replace(/\s+/g, ' ').trim() : '',
        recordado: JSON.parse(localStorage.getItem('tcee.canteNVoces') || 'null'),
      }), ID);
      comprobar(/^\d+ %$/.test(voces.detalle) && /^voces \d+ %$/.test(voces.lista) && /Identificando voces\s*3\.B\.19 · \d+ %/.test(voces.chip) && voces.recordado === 2,
        `identificar voces: avance en el detalle, el historial y el menú; el nº de voces se recuerda: ${JSON.stringify(voces)}`);
      await foto('trabajo-voces');

      // un cante de prueba (Nuevo › Empezar › Terminar) que se manda transcribir: espera en cola a que terminen las voces
      await p.evaluate(() => { document.getElementById('principal').scrollTop = 0; });
      await p.click('[data-c="nuevo"]');
      await p.waitForSelector('.cante-nuevo #c-tema');
      await p.click('[data-c="empezar"]');
      await p.waitForSelector('.cante-grabando');
      await p.waitForTimeout(600);
      await p.click('[data-c="terminar"]');
      await p.waitForSelector('.cante-fila.elegida .cante-de-prueba');
      const nuevo = await p.evaluate(() => document.querySelector('.cante-fila.elegida').dataset.id);
      await p.click('.cante-acciones [data-c="transcribir"]');
      await p.waitForSelector('.cante-trabajo[aria-label="En cola para transcribir"]');
      const cola = await p.evaluate((id) => ({
        texto: document.querySelector('.cante-trabajo[aria-label="En cola para transcribir"]').textContent.replace(/\s+/g, ' '),
        lista: (document.querySelector(`.cante-fila[data-id="${id}"] .cante-estado.en-marcha`) || {}).textContent || '',
        chip: document.querySelector('.tr-chip').textContent.replace(/\s+/g, ' ').trim(),
        boton: !!document.querySelector('.cante-acciones [data-c="transcribir"]'),
      }), nuevo);
      comprobar(/termine la identificación de voces en marcha/.test(cola.texto) && cola.lista === 'en cola' && /\+1 en cola/.test(cola.chip) && !cola.boton,
        `la transcripción espera en cola a que terminen las voces: ${JSON.stringify(cola)}`);
      await foto('trabajo-cola');

      // al terminar las voces: aviso con «Ver» (el cante no está a la vista) y la transcripción empieza sola
      await p.waitForSelector('.cante-trabajo[aria-label="Transcribiendo"]', { timeout: 30000 });
      const finVoces = await p.evaluate(() => [...document.querySelectorAll('.tr-aviso')].map((a) => a.textContent));
      comprobar(finVoces.some((t) => /Voces identificadas \(de prueba\): cante de 3\.B\.19.*Ver/.test(t)), `aviso al terminar las voces, con «Ver»: ${JSON.stringify(finVoces)}`);
      // mientras se transcribe, no se identifican voces
      await p.click(`.cante-fila[data-id="${ID}"]`);
      await p.waitForSelector('.cante-voces [data-c="voces"]');
      const bloqueo = await p.evaluate(() => { const b = document.querySelector('.cante-voces [data-c="voces"]'); return { disabled: b.disabled, title: b.title }; });
      comprobar(bloqueo.disabled && /Espera a que termine la transcripción/.test(bloqueo.title), `no se identifican voces mientras se transcribe: ${JSON.stringify(bloqueo)}`);
      // en otra sección sigue a la vista; con el menú oculto, la barrita de arriba a la izquierda
      await p.evaluate(() => { if (document.body.classList.contains('menu-oculto')) window.App.alternarMenu(); });   // 0.10: fuera de Temas, el menú se enseña con ⌥S
      await p.click('a[data-seccion="temas"]');
      await p.waitForSelector('.lomo', { timeout: 30000 });
      const fuera = await p.evaluate(() => document.querySelector('.tr-chip:not([hidden])') ? document.querySelector('.tr-chip').textContent.replace(/\s+/g, ' ').trim() : '');
      await p.evaluate(() => window.App.alternarMenu());
      await p.waitForTimeout(500);
      const mini = await p.evaluate(() => { const m = document.querySelector('#trabajo-mini .tr-mini'); const b = m && m.firstChild; return { visible: !!m && getComputedStyle(m).display !== 'none', ancho: b ? parseFloat(b.style.width) : 0 }; });
      comprobar(/Transcribiendo\s*\S+ · \d+ %/.test(fuera) && mini.visible && mini.ancho > 0, `fuera del Cante, en el menú; con el menú oculto, la barrita: ${JSON.stringify({ fuera, mini })}`);
      await foto('trabajo-menu-oculto');
      await p.evaluate(() => window.App.alternarMenu());
      await p.waitForTimeout(400);
      await foto('trabajo-fuera');
      // al terminar: aviso con «Ver», que lleva al cante (sigue pendiente: es de prueba)
      await p.waitForFunction(() => [...document.querySelectorAll('.tr-aviso')].some((a) => /Transcripción terminada/.test(a.textContent)), null, { timeout: 30000 });
      const chipFin = await p.evaluate(() => document.querySelector('.tr-chip').hidden);
      await p.click('.tr-aviso:last-child .tr-aviso-ver');
      await p.waitForSelector('.cante-fila.elegida .cante-de-prueba', { timeout: 15000 });
      const vuelta = await p.evaluate(() => ({ hash: location.hash, pendiente: !!document.querySelector('.cante-pendiente'), boton: !!document.querySelector('.cante-acciones [data-c="transcribir"]') }));
      comprobar(chipFin && vuelta.hash.includes(encodeURIComponent(nuevo)) && vuelta.pendiente && vuelta.boton, `«Ver» lleva al cante, que sigue pendiente: ${JSON.stringify({ chipFin, vuelta })}`);
      // Cancelar: el cante queda pendiente
      await p.click('.cante-acciones [data-c="transcribir"]');
      await p.waitForSelector('.cante-trabajo[aria-label="Transcribiendo"]');
      await foto('trabajo-transcribir');
      await p.click('.cante-trabajo [data-c="cancelar"]');
      await p.waitForSelector('.cante-pendiente');
      const cancelado = await p.evaluate(() => ({ avisos: [...document.querySelectorAll('.tr-aviso')].map((a) => a.textContent), chip: document.querySelector('.tr-chip').hidden }));
      comprobar(cancelado.chip && cancelado.avisos.some((t) => /cancelada\. Queda pendiente/.test(t)), `Cancelar deja el cante pendiente: ${JSON.stringify(cancelado)}`);
    }
    await ctx.close();
  }

  // ---------------------------------------------------------------- con una app anterior a la 0.6, y sin la envoltura
  {
    const ctx = await navegador.newContext({ viewport: { width: 1360, height: 860 }, deviceScaleFactor: 2, reducedMotion: 'reduce' });
    await ctx.addInitScript(imitar, { modo: 'vieja' });
    const p = await ctx.newPage();
    p.on('pageerror', (e) => errores.push(`vieja: ${e.message}`));
    await p.goto(`${base}#cante?id=${encodeURIComponent(ID)}`);
    await p.waitForSelector('.cante-onda-nota:not(.espera)', { timeout: 30000 });
    const vieja = await p.evaluate(() => ({ nota: document.querySelector('.cante-onda-nota').textContent, alto: document.querySelector('.cante-linea').offsetHeight }));
    comprobar(/actualizar la app/.test(vieja.nota) && vieja.alto >= 50, `con una app anterior a la 0.6, el aviso de actualizarla: ${JSON.stringify(vieja)}`);
    await p.screenshot({ path: path.join(salida, 'cante-onda-vieja.png') });
    await ctx.close();
    const ctx2 = await navegador.newContext({ viewport: { width: 1360, height: 860 } });
    const p2 = await ctx2.newPage();
    p2.on('pageerror', (e) => errores.push(`sin envoltura: ${e.message}`));
    await p2.goto(`${base}#cante?id=${encodeURIComponent(ID)}`);
    await p2.waitForSelector('.cante-play', { timeout: 30000 });
    const sin = await p2.evaluate(() => ({ conOnda: !!document.querySelector('.cante-linea.con-onda'), alto: document.querySelector('.cante-linea').offsetHeight }));
    comprobar(!sin.conOnda && sin.alto === 30, `sin la envoltura (en un navegador), la línea de siempre: ${JSON.stringify(sin)}`);
    await ctx2.close();
  }

  await navegador.close();
  servidor.close();
  if (errores.length) console.log(`Errores en la consola:\n  ${errores.join('\n  ')}`);
  if (fallos.length) console.log(`Comprobaciones que fallan:\n  ${fallos.join('\n  ')}`);
  console.log(`Motor: ${motor}. Capturas en ${salida}`);
  process.exit(errores.length || fallos.length ? 1 : 0);
})().catch((e) => { console.error(e); process.exit(1); });
