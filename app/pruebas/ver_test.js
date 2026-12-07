// Pantalla Test (js/test.js; main/TEST.md): capturas en claro y oscuro y comprobaciones de uso con el banco y el historial de la
// carpeta de prueba: el inicio (cifras del banco, tu progreso, últimas pruebas), elegir un bloque y temas sueltos, una prueba con
// corrección al momento hecha con el teclado (A, 2, Intro, en blanco, terminar con Intro), el resultado y su revisión, repasar las
// falladas, un simulacro de un examen con reloj y corrección al final que sigue tras recargar, y las fórmulas dibujadas.
// Uso: node main/app/pruebas/ver_test.js <carpeta TCEE> <carpeta de salida>   (Chromium si no hay WebKit)
'use strict';
const path = require('path');
const fs = require('fs');
const { crear } = require('./servidor');

(async () => {
  const [raiz, salida = '/tmp/app-test'] = process.argv.slice(2);
  if (!raiz) { console.error('Uso: node ver_test.js <carpeta TCEE> <carpeta de salida>'); process.exit(1); }
  fs.mkdirSync(salida, { recursive: true });
  const banco = JSON.parse(fs.readFileSync(path.join(raiz, 'test', 'preguntas.json'), 'utf8'));
  const bloques = JSON.parse(fs.readFileSync(path.join(raiz, 'main', 'config', 'bloques.json'), 'utf8')).ejercicios['3'].bloques;
  const pw = require('playwright');
  let navegador;
  try { navegador = await pw.webkit.launch(); } catch { navegador = await pw.chromium.launch(); }
  const servidor = crear(raiz).listen(0);
  const base = `http://localhost:${servidor.address().port}/app/index.html`;
  const errores = [];
  const fallos = [];
  const comprobar = (cond, texto) => { if (!cond) fallos.push(texto); };

  for (const esquema of ['light', 'dark']) {
    const ctx = await navegador.newContext({ viewport: { width: 1360, height: 860 }, colorScheme: esquema, deviceScaleFactor: 2, reducedMotion: 'reduce' });
    const p = await ctx.newPage();
    p.on('console', (m) => { if (m.type() === 'error' && !/Failed to load resource/.test(m.text())) errores.push(`${esquema}: ${m.text()}`); });
    p.on('response', (r) => { if (r.status() >= 400 && !/\/datos\/test\/img\//.test(r.url())) errores.push(`${esquema}: ${r.status()} ${r.url()}`); });
    p.on('pageerror', (e) => errores.push(`${esquema}: ${e.message}`));
    const foto = (nombre, completa) => p.screenshot({ path: path.join(salida, `${nombre}${esquema === 'dark' ? '-oscuro' : ''}.png`), fullPage: !!completa });
    const texto = (sel) => p.evaluate((s) => { const e = document.querySelector(s); return e ? e.textContent.replace(/\s+/g, ' ').trim() : null; }, sel);

    // ------------------------------------------------ inicio
    await p.goto(`${base}#test`);
    await p.waitForSelector('.ts-inicio', { timeout: 30000 });
    await p.waitForTimeout(300);
    const ini = await p.evaluate(() => ({
      sub: document.querySelector('.ts-sub').textContent,
      cifra: document.querySelector('.ts-cifra').textContent.replace(/\s+/g, ' '),
      ultimas: document.querySelectorAll('.ts-ses li').length,
      bloques: document.querySelectorAll('.ts-bloque').length,
      modos: [...document.querySelectorAll('.ts-modos button')].map((b) => b.textContent),
      aviso: document.querySelector('.ts-aviso-prueba').textContent,
    }));
    comprobar(ini.sub.startsWith(`${banco.preguntas.length} preguntas`) && ini.bloques === bloques.length && ini.modos.length === 4 && /no se guarda/.test(ini.aviso),
      `el inicio dice cuántas preguntas hay, con los bloques, los cuatro tipos y el aviso de prueba: ${JSON.stringify(ini)}`);
    comprobar(/^1 de \d+ preguntas respondidas/.test(ini.cifra) && ini.ultimas === 1, `tu progreso y las últimas pruebas, del historial: ${JSON.stringify(ini)}`);

    // un bloque entero, luego uno desplegado con sus temas
    const b0 = bloques.find((b) => banco.preguntas.some((q) => b.temas.includes(q.tema)));
    const nB0 = banco.preguntas.filter((q) => b0.temas.includes(q.tema)).length;
    await p.click(`[data-bloque="${b0.id}"]`);
    comprobar((await texto('[data-t="empezar"]')) === `Empezar: ${nB0} preguntas`, `marcar un bloque: ${await texto('[data-t="empezar"]')} (esperado ${nB0})`);
    await p.click(`[data-abrir="${b0.id}"]`);
    await p.waitForFunction(() => [...document.querySelectorAll('.ts-ttitulo')].some((x) => x.textContent.trim()), null, { timeout: 30000 });
    await foto('test-inicio');
    await p.fill('[data-op="n"]', '3');
    await p.press('[data-op="n"]', 'Tab');
    comprobar((await texto('[data-t="empezar"]')) === 'Empezar: 3 preguntas', `como mucho 3: ${await texto('[data-t="empezar"]')}`);

    // ------------------------------------------------ una prueba con corrección al momento, con el teclado
    await p.click('[data-t="empezar"]');
    await p.waitForSelector('.ts-run');
    const q1 = await p.evaluate(() => document.querySelector('.ts-meta .ts-cod').textContent);
    comprobar(b0.temas.includes(q1), `la prueba es del bloque elegido: ${q1}`);
    await p.keyboard.press('a');
    comprobar(await p.evaluate(() => document.querySelector('.ts-op.marcada').dataset.opId) === 'A', 'A marca la opción A');
    await p.keyboard.press('Enter');
    await p.waitForSelector('.ts-veredicto');
    const v1 = await texto('.ts-veredicto');
    comprobar(/^(Correcta|Incorrecta)/.test(v1) && await p.evaluate(() => !!document.querySelector('.ts-op.correcta')), `Intro comprueba: ${v1}`);
    await foto('test-corregida');
    await p.keyboard.press('Enter');
    comprobar((await texto('.ts-titulo-prueba span')) === 'Pregunta 2 de 3', 'Intro, ya comprobada, pasa a la siguiente');
    await p.keyboard.press('2');
    await p.keyboard.press('Enter');
    await p.keyboard.press('ArrowRight');
    await p.keyboard.press('Enter');   // en blanco
    const mapa = await p.evaluate(() => [...document.querySelectorAll('.ts-mapa button')].map((b) => b.className));
    comprobar(/blanco/.test(mapa[2]) && /(ok|ko)/.test(mapa[0]) && /(ok|ko)/.test(mapa[1]), `el mapa marca cada una: ${JSON.stringify(mapa)}`);
    await p.keyboard.press('Enter');
    await p.waitForSelector('.ts-confirma');
    await p.keyboard.press('Enter');
    await p.waitForSelector('.ts-res');
    const res = await p.evaluate(() => ({ nota: document.querySelector('.ts-grande').textContent, cifras: document.querySelector('.ts-cifras').textContent.replace(/\s+/g, ' '),
      rev: document.querySelectorAll('.ts-rev-item').length, blancos: document.querySelectorAll('.ts-rev-item.blanco').length }));
    comprobar(res.rev === 3 && res.blancos === 1 && /puntos de 3/.test(res.cifras) && /1 en blanco/.test(res.cifras), `el resultado: ${JSON.stringify(res)}`);
    await p.click('.ts-rev-item .ts-rev-cab');
    comprobar(await p.evaluate(() => document.querySelectorAll('.ts-rev-det .ts-op').length >= 2), 'la revisión despliega la pregunta con sus opciones');
    await foto('test-resultado', true);
    await p.click('[data-filtro="falladas"]');
    const fall = await p.evaluate(() => document.querySelectorAll('.ts-rev-item').length);
    comprobar(fall >= 1 && fall <= 3, `filtro de falladas y en blanco: ${fall}`);
    // repasar las falladas de esta prueba y dejarlo sin comprobar ninguna: no cuenta
    await p.click('[data-t="repasar"]');
    await p.waitForSelector('.ts-run');
    comprobar((await texto('.ts-titulo-prueba strong')) === 'Repaso de la prueba anterior' && (await texto('.ts-titulo-prueba span')) === `Pregunta 1 de ${fall}`, 'repasar las falladas de esta prueba');
    await p.click('.ts-terminar');
    await p.click('[data-t="fin-si"]');
    await p.waitForSelector('.ts-inicio');
    const ult = await p.evaluate(() => [...document.querySelectorAll('.ts-ses li')].map((x) => x.textContent.replace(/\s+/g, ' ').trim()));
    comprobar(ult.length === 2 && /de prueba/.test(ult[0]), `la prueba terminada sale arriba en las últimas, marcada de prueba: ${JSON.stringify(ult)}`);

    // ------------------------------------------------ simulacro de un examen, con reloj; sigue tras recargar
    await p.click('[data-modo="simulacro"]');
    const ex = banco.examenes[banco.examenes.length - 1];
    const nEx = banco.preguntas.filter((q) => q.examen === ex.nombre).length;
    await p.selectOption('[data-op="examen"]', ex.nombre);
    const min = await p.inputValue('[data-op="min"]');
    comprobar((await texto('[data-t="empezar"]')) === `Empezar: ${nEx} preguntas` && Number(min) === Math.round(nEx * 1.2), `simulacro de ${ex.nombre}: ${await texto('[data-t="empezar"]')}, ${min} min`);
    await foto('test-simulacro-elegir');
    await p.click('[data-t="empezar"]');
    await p.waitForSelector('.ts-run');
    await p.keyboard.press('c');
    await p.keyboard.press('ArrowRight');
    await p.keyboard.press('b');
    await p.waitForTimeout(1100);
    comprobar(/^Quedan \d+:\d\d$/.test(await texto('.ts-reloj')), `el reloj cuenta hacia atrás: ${await texto('.ts-reloj')}`);
    await foto('test-simulacro');
    await p.reload();
    await p.waitForSelector('.ts-run', { timeout: 30000 });
    const tras = await p.evaluate(() => ({ n: document.querySelector('.ts-titulo-prueba span').textContent, marcada: (document.querySelector('.ts-op.marcada') || {}).textContent || '' }));
    comprobar(tras.n === `Pregunta 2 de ${nEx}` && /^B/.test(tras.marcada.trim()), `tras recargar, la prueba sigue donde estaba: ${JSON.stringify(tras)}`);
    await p.click('.ts-terminar');
    comprobar(new RegExp(`Te quedan ${nEx - 2} sin responder`).test(await texto('.ts-confirma')), `al terminar avisa de las que quedan en blanco: ${await texto('.ts-confirma')}`);
    await p.keyboard.press('Escape');
    comprobar(!(await p.$('.ts-confirma')), 'Esc no termina');
    await p.click('.ts-terminar');
    await p.click('[data-t="fin-si"]');
    await p.waitForSelector('.ts-res');
    comprobar(new RegExp(`puntos de ${nEx}`).test(await texto('.ts-cifras')) && new RegExp(`${nEx - 2} en blanco`).test(await texto('.ts-cifras')), `corrección al final: cuentan todas: ${await texto('.ts-cifras')}`);
    await p.click('[data-t="nueva"]');

    // ------------------------------------------------ fórmulas: un tema con fórmulas en el enunciado
    const conFormula = banco.preguntas.find((q) => /\\\(/.test(q.enunciado));
    await p.click('[data-modo="tema"]');
    await p.evaluate(() => { document.querySelectorAll('[data-bloque]:checked').forEach((c) => c.click()); });
    const bF = bloques.find((b) => b.temas.includes(conFormula.tema));
    if (!(await p.$(`[data-tema="${conFormula.tema}"]`))) await p.click(`[data-abrir="${bF.id}"]`);
    await p.click(`[data-tema="${conFormula.tema}"]`);
    await p.fill('[data-op="n"]', '');
    await p.press('[data-op="n"]', 'Tab');
    await p.click('[data-t="empezar"]');
    await p.waitForSelector('.ts-run');
    let katex = false;
    const total = Number((await texto('.ts-titulo-prueba span')).split(' de ')[1]);
    for (let k = 0; k < total && !katex; k++) {
      katex = await p.evaluate(() => !!document.querySelector('.ts-enun .katex, .ts-op .katex'));
      if (!katex) await p.keyboard.press('ArrowRight');
    }
    comprobar(katex, `las fórmulas de ${conFormula.tema} se dibujan con KaTeX`);
    if (katex) await foto('test-formulas');
    await ctx.close();
  }

  await navegador.close();
  servidor.close();
  if (errores.length) { console.log(`\nErrores (${errores.length}):`); errores.forEach((e) => console.log(`  ${e}`)); }
  if (fallos.length) { console.log(`\nComprobaciones que fallan (${fallos.length}):`); fallos.forEach((f) => console.log(`  ✗ ${f}`)); }
  console.log(`\nCapturas en ${salida}`);
  process.exit(errores.length || fallos.length ? 1 : 0);
})();
