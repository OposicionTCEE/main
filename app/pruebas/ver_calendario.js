// Capturas de la pantalla Calendario (claro y oscuro) con los calendarios reales y comprobaciones de uso: rejilla del mes, temas de
// cada día (solo códigos: los títulos, a la derecha), semana en curso, cambiar de mes, elegir un día y abrir un tema en el editor.
// Y el enlace con iCloud con una envoltura simulada (fuera de la app no la hay): permiso, publicar el plan y ver las citas; y sus
// ajustes (v0.3; desde la 0.4, en la ventana de Ajustes, pestaña Calendario): qué calendarios se ven, no ver las citas y no publicar el plan.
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
    const chips = await p.evaluate(() => [...document.querySelectorAll('.cal-chip')].map((c) => c.textContent.trim()));
    comprobar(chips.every((t) => /^[AB]\.\d+(\d+ %)?$/.test(t)), `en los días, solo el código y la parte del tema: ${JSON.stringify(chips.slice(0, 6))}`);
    comprobar(!(await p.$('.cal-icloud button')), 'fuera de la app (sin envoltura) no se ofrece enlazar con iCloud');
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

  // ---------------------------------------------------------------- iCloud, con la envoltura simulada
  {
    const ctx = await navegador.newContext({ viewport: { width: 1440, height: 900 }, deviceScaleFactor: 2, reducedMotion: 'reduce' });
    await ctx.addInitScript(() => {
      const e = { permiso: 'sin-pedir', publicados: [], pedidas: [] };
      window.__icloud = e;
      const contestar = (r) => setTimeout(() => window.Nativo.respuesta(r), 20);
      const cal = { id: 'cal-1', titulo: 'TCEE', fuente: 'iCloud' };
      const mas = (dia, n) => { const [a, m, d] = dia.split('-').map(Number); const x = new Date(a, m - 1, d + n); return `${x.getFullYear()}-${String(x.getMonth() + 1).padStart(2, '0')}-${String(x.getDate()).padStart(2, '0')}`; };
      window.webkit = { messageHandlers: { tcee: { postMessage(m) {
        e.pedidas.push(m.op);
        if (m.op === 'estado') contestar({ id: m.id, ok: true, permiso: e.permiso, calendario: e.permiso === 'concedido' ? cal : undefined });
        else if (m.op === 'permiso') { e.permiso = 'concedido'; contestar({ id: m.id, ok: true, permiso: 'concedido', calendario: cal }); }
        else if (m.op === 'publicar') { e.publicados.push(m); contestar({ id: m.id, ok: true, creados: m.eventos.length, cambiados: 0, borrados: 0, calendario: cal }); }
        else if (m.op === 'citas') {
          contestar({ id: m.id, ok: true, citas: [
            { titulo: 'Dentista', dia: mas(m.desde, 9), diaFin: mas(m.desde, 9), hora: '09:30', horaFin: '10:15', todoElDia: false, calendario: 'Personal', calendarioId: 'p1', color: '#E5484D' },
            { titulo: 'Cumpleaños de Ana', dia: mas(m.desde, 9), diaFin: mas(m.desde, 9), hora: '', horaFin: '', todoElDia: true, calendario: 'Cumpleaños', calendarioId: 'c1', color: '#8E4EC6' },
            { titulo: 'Viaje a Bruselas', dia: mas(m.desde, 16), diaFin: mas(m.desde, 18), hora: '', horaFin: '', todoElDia: true, calendario: 'Trabajo', calendarioId: 't1', color: '#0090FF' },
          ] });
        } else if (m.op === 'calendarios') {
          contestar({ id: m.id, ok: true, calendarios: [
            { id: 'cal-1', titulo: 'TCEE', fuente: 'iCloud', color: '#2F5DA8', propio: true },
            { id: 'p1', titulo: 'Personal', fuente: 'iCloud', color: '#E5484D', propio: false },
            { id: 'c1', titulo: 'Cumpleaños', fuente: 'Otros', color: '#8E4EC6', propio: false },
            { id: 't1', titulo: 'Trabajo', fuente: 'Exchange', color: '#0090FF', propio: false },
          ] });
        } else contestar({ id: m.id, ok: true });
      } } } };
    });
    const p = await ctx.newPage();
    p.on('console', (m) => { if (m.type() === 'error') errores.push(`icloud: ${m.text()}`); });
    p.on('pageerror', (e) => errores.push(`icloud: ${e.message}`));
    await p.goto(`${base}#calendario${mes ? `?mes=${mes}` : ''}`);
    await p.waitForSelector('.cal-rejilla', { timeout: 30000 });
    await p.click('.cal-icloud-boton');
    await p.waitForSelector('.cal-icloud-panel');
    await p.screenshot({ path: path.join(salida, 'calendario-icloud-enlazar.png') });
    await p.click('.cal-icloud-si');
    await p.waitForFunction(() => window.__icloud.publicados.length > 0, null, { timeout: 60000 });
    await p.waitForSelector('.cal-cita', { timeout: 15000 });
    await p.waitForFunction(() => /al día/.test((document.querySelector('.cal-icloud-estado') || {}).textContent || ''), null, { timeout: 15000 });
    await p.screenshot({ path: path.join(salida, 'calendario-icloud.png') });
    const pub = await p.evaluate(() => {
      const m = window.__icloud.publicados[0];
      const hoy = new Date();
      const h = `${hoy.getFullYear()}-${String(hoy.getMonth() + 1).padStart(2, '0')}-${String(hoy.getDate()).padStart(2, '0')}`;
      return { desdeHoy: m.desde === h, n: m.eventos.length, nombre: m.nombre, titulos: m.eventos.slice(0, 3).map((x) => x.titulo),
        bienFormados: m.eventos.every((x) => /^\d{4}-\d{2}-\d{2}$/.test(x.dia) && x.dia >= h && /^(Estudio: |Cante, semana \d+: )/.test(x.titulo) && /app TCEE/.test(x.notas)),
        cante: m.eventos.some((x) => x.titulo.startsWith('Cante')) };
    });
    console.log(`iCloud: ${JSON.stringify(pub)}`);
    comprobar(pub.desdeHoy && pub.n > 5 && pub.nombre === 'TCEE' && pub.bienFormados && pub.cante, `el plan se publica desde hoy, un evento por día de estudio y por cante: ${JSON.stringify(pub)}`);
    // las citas: en su día y, al elegirlo, en el detalle
    const dia = await p.evaluate(() => document.querySelector('.cal-cita').closest('.cal-dia').dataset.dia);
    await p.click(`.cal-dia[data-dia="${dia}"]`);
    await p.waitForSelector('.cal-dia-citas li');
    const citas = await p.evaluate(() => [...document.querySelectorAll('.cal-dia-citas li')].map((li) => li.textContent.replace(/\s+/g, ' ').trim()));
    await p.screenshot({ path: path.join(salida, 'calendario-icloud-dia.png') });
    comprobar(citas.length === 2 && /Todo el día/.test(citas[0]) && /09:30–10:15/.test(citas[1]), `las citas del día, las de todo el día primero: ${JSON.stringify(citas)}`);
    comprobar(await p.evaluate(() => document.querySelectorAll('.cal-cita').length) >= 5, 'el viaje de tres días sale en sus tres días');
    // otra vez al Calendario: el plan no ha cambiado, no se vuelve a publicar
    await p.evaluate(() => { if (document.body.classList.contains('menu-oculto')) window.App.alternarMenu(); });   // 0.10: fuera de Temas, el menú se enseña con ⌥S
    await p.click('a[data-seccion="temas"]');
    await p.waitForSelector('.lomo', { timeout: 30000 });
    await p.click('a[data-seccion="calendario"]');
    await p.waitForSelector('.cal-cita', { timeout: 15000 });
    await p.waitForTimeout(1500);
    comprobar(await p.evaluate(() => window.__icloud.publicados.length) === 1, 'si el plan no cambia, no se vuelve a publicar');
    // ajustes del enlace: los calendarios del Mac por cuenta (sin «TCEE») y quitar uno quita sus citas
    if (!(await p.$(`.cal-dia.elegido[data-dia="${dia}"]`))) await p.click(`.cal-dia[data-dia="${dia}"]`);
    await p.waitForSelector('.cal-dia-citas li');
    // en la cabecera, solo el icono de iCloud (sin «Actualizar» ni «Ajustes»); pulsarlo actualiza
    const cab = await p.evaluate(() => ({ botones: [...document.querySelectorAll('.cal-icloud button')].map((b) => b.dataset.icloud), texto: document.querySelector('.cal-icloud').textContent.trim() }));
    comprobar(JSON.stringify(cab.botones) === '["actualizar"]' && /al día/.test(cab.texto), `en la cabecera, solo el icono de iCloud: ${JSON.stringify(cab)}`);
    await p.click('.cal-icloud-estado');
    await p.waitForFunction(() => window.__icloud.publicados.length === 2, null, { timeout: 30000 });
    await p.waitForFunction(() => /al día/.test(document.querySelector('.cal-icloud-estado').textContent), null, { timeout: 15000 });
    await p.click('#boton-ajustes');
    await p.waitForSelector('.aj-calendario [data-icloud-cal]');
    // un solo «Ver calendarios», con la lista dentro; «Actualizar solo» una o dos veces al día; sin «Actualizar ahora»
    const forma = await p.evaluate(() => ({ ver: [...document.querySelectorAll('.aj-calendario .aj-fila-titulo')].filter((x) => /Ver/.test(x.textContent)).map((x) => x.textContent),
      frecuencia: [...document.querySelectorAll('[data-icloud-frecuencia]')].map((b) => `${b.textContent}:${b.getAttribute('aria-checked')}`), ahora: !!document.querySelector('.aj-calendario [data-icloud="actualizar"]') }));
    comprobar(JSON.stringify(forma.ver) === '["Ver calendarios"]' && forma.frecuencia.join() === 'Una vez al día:false,Dos veces al día:true' && !forma.ahora, `Ajustes › Calendario: ${JSON.stringify(forma)}`);
    const aj = await p.evaluate(() => ({ cuentas: [...document.querySelectorAll('.cal-icloud-cuenta legend')].map((x) => x.textContent),
      cals: [...document.querySelectorAll('[data-icloud-cal]')].map((x) => x.dataset.icloudCal), marcados: document.querySelectorAll('[data-icloud-cal]:checked').length }));
    await p.screenshot({ path: path.join(salida, 'calendario-icloud-ajustes.png') });
    comprobar(JSON.stringify(aj.cuentas) === '["Exchange","iCloud","Otros"]' && !aj.cals.includes('cal-1') && aj.marcados === 3, `ajustes: calendarios por cuenta, sin «TCEE», todos marcados: ${JSON.stringify(aj)}`);
    const citasDia = () => p.evaluate(() => [...document.querySelectorAll('.cal-dia-citas li')].map((li) => li.textContent.replace(/\s+/g, ' ').trim()));
    await p.click('[data-icloud-cal="p1"]');
    await p.waitForTimeout(300);
    let quedan = await citasDia();
    comprobar(quedan.length === 1 && /Cumpleaños/.test(quedan[0]), `quitar «Personal» quita sus citas: ${JSON.stringify(quedan)}`);
    comprobar(await p.evaluate(() => /Ya no se ven en el Calendario las citas de «Personal»/.test(document.querySelector('.cal-icloud-todos').textContent)), 'los Ajustes dicen que se ha aplicado');
    comprobar(await p.evaluate(() => !!document.querySelector('.aj-calendario') && document.activeElement && document.activeElement.dataset.icloudCal === 'p1'), 'los ajustes siguen abiertos y con el foco en la casilla');
    await p.click('[data-icloud="todos"]');
    await p.waitForTimeout(300);
    comprobar((await citasDia()).length === 2, 'Todos vuelve a enseñar todas las citas');
    // no ver las citas; no publicar el plan
    await p.click('[data-icloud-opcion="verCitas"]');
    await p.waitForTimeout(300);
    const sinCitas = await p.evaluate(() => ({ citas: document.querySelectorAll('.cal-cita').length, lista: document.querySelectorAll('[data-icloud-cal]').length, estado: document.querySelector('.cal-icloud-estado').textContent }));
    comprobar(sinCitas.citas === 0 && sinCitas.lista === 0 && /al día/.test(sinCitas.estado), `sin ver las citas: ${JSON.stringify(sinCitas)}`);
    await p.click('[data-icloud-opcion="publicar"]');
    await p.waitForTimeout(300);
    const pausa = await p.evaluate(() => ({ estado: document.querySelector('.cal-icloud-estado').textContent, frecuencia: !!document.querySelector('[data-icloud-frecuencia]') }));
    comprobar(/en pausa/.test(pausa.estado) && !pausa.frecuencia, `sin publicar ni ver citas, en pausa: ${JSON.stringify(pausa)}`);
    await p.click('[data-icloud-opcion="verCitas"]');
    await p.waitForSelector('.cal-cita', { timeout: 15000 });
    await p.click('[data-icloud-opcion="publicar"]');
    await p.waitForFunction(() => window.__icloud.publicados.length === 3, null, { timeout: 30000 });
    // solo: una vez al día; si la última fue hace más de 24 horas, al mirar se actualiza
    await p.click('[data-icloud-frecuencia="1"]');
    comprobar(await p.evaluate(() => JSON.parse(localStorage.getItem('tcee.icloud')).frecuencia) === 1, '«Una vez al día» se recuerda');
    await p.evaluate(() => { const r = JSON.parse(localStorage.getItem('tcee.icloud')); r.cuando = new Date(Date.now() - 25 * 3600 * 1000).toISOString(); localStorage.setItem('tcee.icloud', JSON.stringify(r)); window.PantallaCalendario.alArrancar(); });
    await p.waitForFunction(() => window.__icloud.publicados.length === 4, null, { timeout: 30000 });
    await p.evaluate(() => window.PantallaCalendario.alArrancar());
    await p.waitForTimeout(800);
    comprobar(await p.evaluate(() => window.__icloud.publicados.length) === 4, 'recién actualizado, no se vuelve a publicar solo');
    // dejar de enlazar (en los ajustes)
    if (!(await p.$('.aj-calendario'))) await p.click('#boton-ajustes');
    await p.click('.aj-calendario [data-icloud="desenlazar"]');
    await p.waitForSelector('.cal-icloud-dejado');
    comprobar(await p.evaluate(() => !!document.querySelector('.aj-calendario [data-icloud="si"]')), 'en los Ajustes, otra vez «Enlazar»');
    await p.keyboard.press('Escape');
    comprobar(await p.evaluate(() => !document.querySelector('.cal-cita')), 'al dejar de enlazar, las citas se van');
    await ctx.close();
  }
  await navegador.close();
  servidor.close();
  if (errores.length) console.log(`Errores en la consola:\n  ${errores.join('\n  ')}`);
  if (fallos.length) console.log(`Comprobaciones que fallan:\n  ${fallos.join('\n  ')}`);
  console.log(`Motor: ${motor}. Capturas en ${salida}`);
  process.exit(errores.length || fallos.length ? 1 : 0);
})();
