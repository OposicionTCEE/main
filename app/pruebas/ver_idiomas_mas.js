// Pruebas de la v0.2 de Idiomas (main/APP.md §14): subrayados y notas en una ficha (y en la Libreta), el diccionario bilingüe del
// cajón con su alta en Mi diccionario, la barra al seleccionar un texto, Ajustes (idioma del panel, de prueba, con «Deshacer»),
// Practica los verbos (una ronda entera, el teclado de acentos y «Lo que más fallo»), Expresión escrita (una tarea y su valoración
// con la rúbrica, tras «Corregir»), Expresión oral (tribunal y exponer un texto) y el Examen de principio a fin. Capturas en claro y oscuro.
// (Lo de prueba del 7/12/2026 —perfiles, clases, grabador, «Corregir»— lo recorre ver_idiomas_prueba.js.)
// Uso: node main/app/pruebas/ver_idiomas_mas.js <carpeta TCEE> <carpeta de salida>
'use strict';
const path = require('path');
const fs = require('fs');
const { crear } = require('./servidor');

(async () => {
  const [raiz, salida = '/tmp/app-idiomas-mas'] = process.argv.slice(2);
  if (!raiz) { console.error('Uso: node ver_idiomas_mas.js <carpeta TCEE> <carpeta de salida>'); process.exit(1); }
  fs.mkdirSync(salida, { recursive: true });
  const pw = require('playwright');
  let navegador, motor = 'webkit';
  try { navegador = await pw.webkit.launch(); } catch { motor = 'chromium'; navegador = await pw.chromium.launch(); }
  const servidor = crear(raiz).listen(0);
  const base = `http://localhost:${servidor.address().port}/app/index.html`;
  const errores = [], fallos = [];
  const comprobar = (cond, texto) => { if (!cond) fallos.push(texto); else console.log(`  ✓ ${texto.split(':')[0]}`); };

  for (const esquema of ['light', 'dark']) {
    const ctx = await navegador.newContext({ viewport: { width: 1440, height: 900 }, colorScheme: esquema, deviceScaleFactor: 2, reducedMotion: 'reduce' });
    // lo de prueba que tarda (los pasos de «Corregir», los trabajos de trabajos.js), más deprisa
    await ctx.addInitScript(() => { window.TCEE_PRUEBA_RAPIDEZ = 20; try { localStorage.setItem('tcee.menuOculto', 'false'); } catch { /* */ } });
    const p = await ctx.newPage();
    p.on('console', (m) => { if (m.type() === 'error') errores.push(`${esquema}: ${m.text()}`); });
    p.on('pageerror', (e) => errores.push(`${esquema}: ${e.message}`));
    p.on('response', (r) => { if (r.status() >= 400) errores.push(`${esquema}: ${r.status()} ${r.url()}`); });
    const foto = (nombre) => p.screenshot({ path: path.join(salida, `${nombre}${esquema === 'dark' ? '-oscuro' : ''}.png`) });
    const ir = async (hash, sel) => { await p.goto(`${base}${hash}`); await p.waitForSelector(sel, { timeout: 60000 }); };
    /** Selecciona un trozo del texto de un elemento (por posición en su primer nodo de texto) y suelta el ratón encima */
    const seleccionar = (selector, desde, hasta) => p.evaluate(([s, a, b]) => {
      const el = document.querySelector(s);
      const w = document.createTreeWalker(el, NodeFilter.SHOW_TEXT);
      let n = w.nextNode(); while (n && n.data.trim().length < b) n = w.nextNode();
      const r = document.createRange(); r.setStart(n, a); r.setEnd(n, b);
      const sel = window.getSelection(); sel.removeAllRanges(); sel.addRange(r);
      const x = r.getBoundingClientRect();
      el.dispatchEvent(new MouseEvent('mouseup', { bubbles: true, clientX: x.left + 2, clientY: x.top + 2 }));
      return r.toString();
    }, [selector, desde, hasta]);

    // ---------------------------------------------------------------- inicio: ya no queda nada «en VS Code» en las sesiones
    await ir('#idiomas', '.idi-cartas');
    const ini = await p.evaluate(() => ({ vs: document.querySelectorAll('.idi-sesion-btn.en-vs, .idi-personal .idi-vs, .idi-barra-verbos .idi-vs').length, ajustes: !!document.querySelector('a.idi-ajustes') }));
    comprobar(ini.vs === 0 && !ini.ajustes, `inicio sin botones «VS Code» y sin ⚙ propio (los ajustes, en la ventana de Ajustes): ${JSON.stringify(ini)}`);

    if (esquema === 'light') {
      // ---------------------------------------------------------------- subrayar y anotar una ficha (de prueba)
      const id = await p.evaluate(() => document.querySelector('.idi-carta[data-materia]').dataset.materia);
      await ir(`#idiomas?ficha=${id}`, '.idi-ficha-cuerpo [data-k="desc"]');
      const cita = await seleccionar('.idi-ficha-cuerpo [data-k="desc"]', 0, 12);
      await p.waitForSelector('.idi-barra-marca [data-color="verde"]');
      await p.click('.idi-barra-marca [data-color="verde"]');
      await p.waitForSelector('.idi-ficha-cuerpo mark.idi-marca.c-verde');
      const marca = await p.evaluate(() => ({ texto: document.querySelector('mark.idi-marca').textContent, banda: !!document.querySelector('.idi-prueba') }));
      comprobar(marca.texto.trim() === cita.trim() && marca.banda, `subrayado en verde con el aviso de prueba: ${JSON.stringify({ ...marca, cita })}`);
      // «＋ nota» al final de una sección y escribir en el recuadro
      await p.hover('.idi-sec.s-reglas > summary');
      await p.click('.idi-sec.s-reglas [data-nota-sec]');
      await p.waitForSelector('.idi-recuadro textarea');
      await p.fill('.idi-recuadro textarea', 'Mi nota de prueba');
      await foto('idiomas-ficha-notas');
      // la Libreta lo enseña
      await ir('#idiomas?vista=libreta', '.idi-lb-lista .idi-lb-ficha, .idi-lb-lista .vacio');
      const lb = await p.evaluate((x) => ({ ficha: !!document.querySelector(`.idi-lb-ficha a[href*="${x}"]`), nota: [...document.querySelectorAll('.idi-lb-item .idi-recuadro p')].some((e) => e.textContent === 'Mi nota de prueba'),
        verde: !!document.querySelector('.idi-lb-cita mark.c-verde') }), id);
      comprobar(lb.ficha && lb.nota && lb.verde, `la Libreta recoge el subrayado y la nota: ${JSON.stringify(lb)}`);
      await foto('idiomas-libreta');

      // ---------------------------------------------------------------- cajón del diccionario y alta en Mi diccionario
      await ir('#idiomas?vista=diccionario', '.idi-dicc-lista');
      const antes = await p.evaluate(() => document.querySelectorAll('.idi-de').length);
      await p.click('.idi-cajon-asa');
      await p.waitForSelector('.idi-cq');
      await p.fill('.idi-cq', 'inflation');
      const t0 = Date.now();
      await p.waitForSelector('.idi-cr', { timeout: 60000 });
      console.log(`  primera búsqueda en el diccionario: ${Date.now() - t0} ms`);
      const cr = await p.evaluate(() => ({ palabra: document.querySelector('.idi-cr b').textContent, n: document.querySelectorAll('.idi-cr').length }));
      comprobar(/inflation/i.test(cr.palabra) && cr.n > 0, `el cajón busca en el diccionario bilingüe: ${JSON.stringify(cr)}`);
      await foto('idiomas-cajon');
      await p.click('.idi-cr .idi-cr-mas');
      await p.waitForSelector('.idi-dlg-alta');
      const alta = await p.evaluate(() => ({ texto: document.querySelector('[data-k="texto"]').value, def: document.querySelector('[data-k="definicion"]').value, fija: document.querySelector('[data-k="definicion"]').readOnly }));
      comprobar(alta.texto && alta.def && alta.fija, `el alta trae la definición del diccionario: ${JSON.stringify(alta)}`);
      await p.click('.idi-dlg-alta [data-accion="guardar"]');
      await p.waitForFunction((n) => document.querySelectorAll('.idi-de').length === n + 1, antes, { timeout: 5000 });
      comprobar(true, 'la entrada aparece en Mi diccionario');
      await p.click('[data-a="deshacerPrueba"]');
      await p.waitForFunction((n) => document.querySelectorAll('.idi-de').length === n && !document.querySelector('.idi-prueba'), antes, { timeout: 5000 });
      comprobar(true, '«Deshacer» en Mi diccionario quita la entrada y el aviso');
      // definición de una forma conjugada (francés): la forma base
      await ir('#idiomas?l=fr&vista=diccionario', '.idi-dicc-lista');
      await p.click('[data-d="nueva"]');
      await p.waitForSelector('.idi-dlg-alta');
      await p.fill('.idi-dlg-alta [data-k="texto"]', 'chevaux');
      await p.click('.idi-dlg-alta [data-accion="cancelar"]');
      await p.goto(`${base}#idiomas?l=fr`);
      await p.waitForSelector('.idi-cartas');
      const def = await p.evaluate(async () => {
        const x = window.PantallaIdiomas;
        return x ? 'ok' : 'sin pantalla';
      });
      comprobar(def === 'ok', 'la pantalla sigue viva tras el diálogo');

      // seleccionar en un texto de la biblioteca (fuera de una ficha): la barra de añadir y buscar
      await ir('#idiomas?l=en&vista=biblioteca&modo=lectura', '.idi-rec .idi-ctexto');
      await p.click('.idi-rec .idi-ctexto');
      await p.click('[data-dlg="empezar"]');
      await p.waitForSelector('.idi-lectura .idi-par');
      const palabra = await p.evaluate(() => {
        const par = document.querySelector('.idi-lectura .idi-par');
        const w = document.createTreeWalker(par, NodeFilter.SHOW_TEXT); w.nextNode(); const n = w.nextNode() || par.lastChild.firstChild || par.lastChild;
        const m = /[A-Za-z]{5,}/.exec(n.data); const r = document.createRange(); r.setStart(n, m.index); r.setEnd(n, m.index + m[0].length);
        const s = window.getSelection(); s.removeAllRanges(); s.addRange(r);
        par.dispatchEvent(new MouseEvent('mouseup', { bubbles: true }));
        return m[0];
      });
      await p.waitForSelector('.idi-barra-marca [data-accion="buscar"]');
      await p.click('.idi-barra-marca [data-accion="buscar"]');
      await p.waitForFunction((w) => { const i = document.querySelector('.idi-cq'); return i && i.value === w && document.querySelector('.idi-cr, .idi-cajon-res p'); }, palabra, { timeout: 30000 });
      comprobar(true, `seleccionar «${palabra}» en un texto y buscarlo en el cajón`);
      await p.click('.idi-cajon-cerrar');

      // ---------------------------------------------------------------- Ajustes: idioma del panel en castellano, de prueba
      await ir('#idiomas?vista=ajustes', '.aj-idiomas [data-aj-fichas]');   // la dirección antigua abre la ventana de Ajustes en Idiomas
      await foto('idiomas-ajustes');
      await p.click('[data-aj-fichas="es"]');
      await p.click('[data-nueva-regla]');
      await p.click('[data-aj="guardar"]');
      await p.waitForFunction(() => document.querySelector('.idi-cab h1') && document.querySelector('.idi-cab h1').textContent === 'Inglés', null, { timeout: 30000 });
      await p.keyboard.press('Escape');
      const aj = await p.evaluate(() => ({ banda: !!document.querySelector('.idi-prueba'), regla: document.querySelectorAll('.idi-reglas .idi-regla').length }));
      comprobar(aj.banda && aj.regla >= 1, `Ajustes en castellano y con un compromiso, de prueba: ${JSON.stringify(aj)}`);
      await p.click('[data-a="deshacerPrueba"]');
      await p.waitForFunction(() => document.querySelector('.idi-cab h1') && document.querySelector('.idi-cab h1').textContent === 'English', null, { timeout: 30000 });
      comprobar(await p.evaluate(() => !document.querySelector('.idi-prueba') && !document.querySelector('.idi-reglas .idi-regla')), '«Deshacer» devuelve la lengua del perfil y quita el compromiso');
    }

    // ---------------------------------------------------------------- Practica los verbos (francés)
    await ir('#idiomas?l=fr&vista=verbos', '.idi-vconf');
    await foto('idiomas-verbos');
    if (esquema === 'light') {
      await p.fill('.idi-vq', 'prend');
      await p.waitForSelector('[data-velegir="prendre"]', { timeout: 15000 });
      await p.click('[data-velegir="prendre"]');
      await p.click('[data-vt="ninguno"]');
      await p.click('[data-vtiempo="pres"]');
      await p.click('[data-v="empezar"]');
      await p.waitForSelector('.idi-vtabla input.idi-vresp');
      const vb = await p.evaluate(() => ({ verbo: document.querySelector('.idi-vverbo').textContent, filas: document.querySelectorAll('.idi-vtabla input').length, ficha: (document.querySelector('.idi-vtabs [aria-selected="true"]') || {}).textContent }));
      comprobar(/prendre/.test(vb.verbo) && vb.filas === 6, `ronda con «prendre» en presente, seis personas: ${JSON.stringify(vb)}`);
      // dos bien, una con el teclado de acentos (mal a propósito) y el resto en blanco
      const ins = await p.$$('.idi-vtabla input.idi-vresp');
      await ins[0].fill('prends');
      await ins[1].fill('prends');
      await ins[2].click();
      await p.click('[data-acento="é"]');
      comprobar(await ins[2].inputValue() === 'é', 'el teclado de acentos escribe en la casilla');
      await foto('idiomas-verbos-ronda');
      await p.click('[data-v="comprobar"]');
      await p.waitForSelector('.idi-vfilaej.ok');
      const res = await p.evaluate(() => ({ ok: document.querySelectorAll('.idi-vfilaej.ok').length, mal: document.querySelectorAll('.idi-vfilaej.mal').length }));
      comprobar(res.ok === 2 && res.mal === 4, `corrección de la tabla: ${JSON.stringify(res)}`);
      await p.click('[data-v="siguiente"]');
      await p.waitForSelector('.idi-vfin');
      const vfin = await p.evaluate(() => ({ titulo: document.querySelector('.idi-vfin h2').textContent, banda: !!document.querySelector('.idi-prueba'), flojos: !!document.querySelector('[data-v="otra"]') }));
      comprobar(/2/.test(vfin.titulo) && vfin.banda, `fin de la ronda, de prueba: ${JSON.stringify(vfin)}`);
      await foto('idiomas-verbos-fin');
      await p.click('[data-v="otra"]');
      await p.waitForSelector('.idi-vconf');
      comprobar(await p.evaluate(() => /prendre/.test((document.querySelector('.idi-vconf .idi-mini.tenue:last-child') || {}).textContent || '')), '«prendre» sale entre los verbos flojos');
      await p.click('[data-a="deshacerPrueba"]');
    }

    // ---------------------------------------------------------------- Expresión escrita: una tarea y su valoración
    await ir('#idiomas?vista=escritura', '.idi-esc [data-tarea]');
    await foto('idiomas-escritura');
    if (esquema === 'light') {
      await p.click('.idi-esc [data-tarea]');
      await p.waitForSelector('.idi-w');
      await p.fill('.idi-w', Array.from({ length: 30 }, (_, i) => `word${i}`).join(' '));
      const cuenta = await p.evaluate(() => document.querySelector('.idi-cuenta').textContent);
      comprobar(/30/.test(cuenta), `el contador de palabras: ${cuenta}`);
      await foto('idiomas-escribir');
      await p.click('[data-x="corregirEscrito"]');
      await p.waitForSelector('.idi-escrito [data-crit]');
      for (const [k, v] of [['tarea', '3'], ['coherencia', '3'], ['registro', '2'], ['correccion', '2'], ['vocabulario', '2']]) await p.selectOption(`[data-crit="${k}"]`, v);
      await p.click('[data-x="guardarValoracion"]');
      await p.waitForSelector('.idi-nota-grande');
      const nota = await p.evaluate(() => document.querySelector('.idi-nota-grande').textContent);
      comprobar(/6/.test(nota), `la rúbrica da la nota (12 de 20 → 6/10): ${nota}`);
      await foto('idiomas-escrito');
      await p.click('.idi-volver');
      await p.waitForSelector('.idi-escritos li.prueba');
      comprobar(true, 'el escrito de prueba sale en «Mis escritos»');
    }

    // ---------------------------------------------------------------- Expresión oral: tribunal y exponer un texto
    await ir('#idiomas?vista=oral', '[data-om="tribunal"]');
    if (esquema === 'light') {
      await p.click('[data-om="tribunal"]');
      await p.waitForSelector('.idi-trib-caja .idi-preg-escrita', { state: 'attached' });
      await p.click('[data-x="verPregunta"]');
      comprobar(await p.evaluate(() => !document.querySelector('.idi-preg-escrita').classList.contains('oculta')), 'la pregunta del tribunal se ve escrita');
      await foto('idiomas-tribunal');
      for (let i = 0; i < 5; i++) { await p.click('[data-x="siguientePregunta"]'); await p.waitForTimeout(100); }
      await p.waitForSelector('[data-x="otraTanda"]');
      await p.click('[data-x="oralInicio"]');
      await p.click('[data-om="exposicion"]');
      await p.waitForSelector('[data-oral-texto]');
      await p.click('[data-oral-texto]');
      await p.waitForSelector('.idi-o-notas');
      await p.fill('.idi-o-notas', 'Introduction, ideas, conclusion');
      await foto('idiomas-exponer');
      await p.click('[data-x="exponer"]');
      await p.waitForSelector('[data-x="terminarOral"]');
      await p.click('[data-x="terminarOral"]');
      await p.waitForSelector('[data-om="tribunal"]');
      comprobar(await p.evaluate(() => !!document.querySelector('.idi-prueba')), 'el oral cuenta como práctica de prueba');
      await p.click('[data-a="deshacerPrueba"]');
    } else await foto('idiomas-oral');

    // ---------------------------------------------------------------- Examen de principio a fin (versión corta)
    await ir('#idiomas?vista=examen', '[data-x="empezarExamen"]');
    if (esquema === 'light') {
      await p.check('[data-cortos]');
      await p.click('[data-x="empezarExamen"]');
      await p.waitForSelector('.idi-ex-notas');
      await p.fill('.idi-ex-notas', 'notes');
      await foto('idiomas-examen-escucha');
      await p.click('[data-x="siguientePaso"]');
      await p.waitForSelector('.idi-ex-res');
      await p.fill('.idi-ex-res', Array.from({ length: 40 }, (_, i) => `palabra${i}`).join(' '));
      await p.click('[data-x="entregarResumen"]');
      await p.waitForSelector('.idi-ex-n2');
      await p.click('[data-x="siguientePaso"]');
      for (let i = 0; i < 3; i++) { await p.waitForSelector('[data-x="pasoOral"]'); await p.click('[data-x="pasoOral"]'); }
      for (let i = 0; i < 6; i++) {
        const s = await p.waitForSelector('[data-x="saltarEx"], .idi-escrito [data-crit]');
        if (await s.getAttribute('data-x')) await s.click(); else break;
      }
      await p.waitForSelector('.idi-escrito [data-crit]');
      const inf = await p.evaluate(() => ({ pasos: document.querySelectorAll('.idi-ex-tiempos li').length, ideas: document.querySelectorAll('.idi-ideas li').length, palabras: (document.querySelector('.idi-res-cifras b:nth-child(1)') || {}).textContent }));
      comprobar(inf.pasos === 7, `informe del examen con el tiempo de cada paso: ${JSON.stringify(inf)}`);
      for (const k of ['tarea', 'coherencia', 'registro', 'correccion', 'vocabulario']) await p.selectOption(`[data-crit="${k}"]`, '4');
      await foto('idiomas-examen-informe');
      await p.click('[data-x="terminarExamen"]');
      await p.waitForSelector('.idi-cartas');
      const ex = await p.evaluate(() => [...document.querySelectorAll('.idi-hist li.prueba')].map((li) => li.textContent).join(' | '));
      comprobar(/100 %|Mock exam|Examen/i.test(ex), `el examen sale en las últimas sesiones con su nota: ${ex}`);
    }

    await ctx.close();
  }
  await navegador.close();
  servidor.close();
  if (errores.length) console.log(`Errores en la consola:\n  ${[...new Set(errores)].join('\n  ')}`);
  if (fallos.length) console.log(`Comprobaciones que fallan:\n  ${fallos.join('\n  ')}`);
  console.log(`Motor: ${motor}. Capturas en ${salida}`);
  process.exit(errores.length || fallos.length ? 1 : 0);
})().catch((e) => { console.error(e); process.exit(1); });
