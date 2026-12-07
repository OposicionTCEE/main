// Pruebas de GitHub, la ventana de Ajustes y el historial de un tema (main/APP.md §15-17), con capturas (claro y oscuro).
// La envoltura se imita en la página: lo que la app le pide a git va al servidor de prueba (POST /git, servidor.js), que lo hace
// con el git de verdad sobre la carpeta de prueba; preparar_git.js la deja siempre igual (ámbar: 4 por subir en temario y 1 por bajar
// en progreso; el 3.A.25 con cinco sesiones). Comprueba: el punto del menú y Ajustes › General, Sincronizar (pasa a verde), ⌘, y Esc,
// la pestaña de cada sección, la app antigua (gris), y el historial: la lista por días y sesiones, lo que cambió (palabras, párrafo
// nuevo y quitado), quién lo hizo en una sesión con los dos, las tres vistas y moverse entre sesiones.
// Uso: node main/app/pruebas/ver_github.js <carpeta TCEE> [carpeta de salida]   (Chromium si no hay WebKit)
'use strict';
const path = require('path');
const fs = require('fs');
const { execFileSync } = require('child_process');
const { crear } = require('./servidor');

const imitarEnvoltura = ({ viejo }) => {
  window.__git = { pedidas: [] };
  window.webkit = { messageHandlers: { tcee: { postMessage(m) {
    window.__git.pedidas.push(m.op);
    const contestar = (r) => window.Nativo.respuesta({ ...r, id: m.id });
    if (viejo && (/^git/.test(m.op) || m.op === 'info')) { setTimeout(() => contestar({ ok: false, codigo: 'op', error: `La app no sabe hacer «${m.op}».` }), 10); return; }
    fetch('/git', { method: 'POST', body: JSON.stringify(m) }).then((r) => r.json()).then(contestar)
      .catch((e) => contestar({ ok: false, codigo: 'error', error: String(e) }));
  } } } };
};

(async () => {
  const [raiz, salida = '/tmp/app-github'] = process.argv.slice(2);
  if (!raiz) { console.error('Uso: node ver_github.js <carpeta TCEE> [carpeta de salida]'); process.exit(1); }
  fs.mkdirSync(salida, { recursive: true });
  try { fs.rmSync(path.join(raiz, 'progreso', 'desde-otro-mac.txt'), { force: true }); } catch { /* nada */ }
  execFileSync('node', [path.join(__dirname, 'preparar_git.js'), raiz, '--rehacer'], { stdio: 'ignore' });
  const pw = require('playwright');
  let navegador;
  let motor = 'webkit';
  try { navegador = await pw.webkit.launch(); } catch { motor = 'chromium'; navegador = await pw.chromium.launch(); }
  const servidor = crear(raiz).listen(0);
  const base = `http://localhost:${servidor.address().port}/app/index.html`;
  const errores = [];
  const fallos = [];
  const comprobar = (cond, texto) => { if (!cond) fallos.push(texto); };
  const foto = (p, nombre, opciones) => p.screenshot({ path: path.join(salida, `${nombre}.png`), ...opciones });

  async function pagina(esquema, viejo = false, ancho = 1440) {
    const ctx = await navegador.newContext({ viewport: { width: ancho, height: 900 }, colorScheme: esquema, deviceScaleFactor: 2, reducedMotion: 'reduce' });
    await ctx.addInitScript(imitarEnvoltura, { viejo });
    const p = await ctx.newPage();
    p.on('console', (m) => { if (m.type() === 'error' && !/404|Failed to load resource/.test(m.text())) errores.push(`${esquema}: ${m.text()}`); });
    p.on('pageerror', (e) => errores.push(`${esquema}: ${e.message}`));
    return { ctx, p };
  }

  // ---------------------------------------------------------------- el punto del menú y Ajustes › General
  {
    const { ctx, p } = await pagina('light');
    await p.goto(`${base}#temas`);
    await p.waitForSelector('.lomo', { timeout: 30000 });
    await p.waitForFunction(() => /gh-ambar|gh-verde|gh-rojo/.test((document.querySelector('.gh-chip') || {}).className || ''), null, { timeout: 30000 });
    const chip = await p.evaluate(() => ({ clase: document.querySelector('.gh-chip').className, nombre: document.querySelector('.gh-chip-nombre').textContent, estado: document.querySelector('.gh-chip-estado').textContent }));
    console.log(`Punto de GitHub: ${JSON.stringify(chip)}`);
    comprobar(/gh-ambar/.test(chip.clase) && chip.nombre === 'OposicionTCEE' && /subir y bajar/i.test(chip.estado), `ámbar con 4 por subir y 1 por bajar: ${JSON.stringify(chip)}`);
    await foto(p, 'github-menu', { clip: { x: 0, y: 560, width: 220, height: 340 } });
    await p.click('.gh-chip-abrir');
    await p.waitForSelector('.aj-ventana .gh-estado');
    await p.waitForFunction(() => /Comprobado/.test((document.querySelector('.gh-estado-cuando') || {}).textContent || ''), null, { timeout: 30000 });
    const gen = await p.evaluate(() => ({
      pestana: document.querySelector('.aj-pestana[aria-selected="true"]').textContent.trim(),
      pestanas: [...document.querySelectorAll('.aj-pestana')].map((x) => x.textContent.trim()),
      filas: [...document.querySelectorAll('.aj-general .aj-fila')].map((f) => f.textContent.replace(/\s+/g, ' ').trim()).slice(0, 5),
      usuario: (document.querySelector('.aj-general').textContent.match(/marceloortegar/) || [''])[0],
      inerte: document.getElementById('principal').inert,
    }));
    console.log(`Ajustes › General: ${JSON.stringify(gen)}`);
    comprobar(gen.pestana === 'General' && gen.pestanas.join(',') === 'General,Editor,Calendario,Cante,Idiomas', `la ventana abre en General con las cinco pestañas: ${JSON.stringify(gen.pestanas)}`);
    comprobar(/temario.*4 cambios por subir/.test(gen.filas[0]) && /progreso.*por bajar/.test(gen.filas[2]) && /main.*Al día/.test(gen.filas[1]), `cada repositorio con su estado: ${JSON.stringify(gen.filas)}`);
    comprobar(gen.usuario === 'marceloortegar' && gen.inerte, 'la cuenta y lo de detrás, inerte');
    await foto(p, 'ajustes-general');
    // Sincronizar: guarda, baja y sube (imitación del script) y pasa a verde
    await p.click('[data-gh="sincronizar"]');
    await p.waitForFunction(() => /gh-verde/.test(document.querySelector('.gh-chip').className), null, { timeout: 60000 });
    const tras = await p.evaluate(() => ({ informe: (document.querySelector('.gh-informe') || {}).textContent || '', estado: document.querySelector('.gh-estado-titulo').textContent }));
    console.log(`Tras sincronizar: ${JSON.stringify({ ...tras, informe: tras.informe.replace(/\s+/g, ' ').slice(0, 120) })}`);
    comprobar(/Subido: temario/.test(tras.informe) && /Bajado: progreso/.test(tras.informe) && /Al día con GitHub/.test(tras.estado), `Sincronizar sube temario, baja progreso y queda al día: ${JSON.stringify(tras)}`);
    await foto(p, 'ajustes-general-sincronizado');
    // Esc cierra y devuelve el foco; ⌘, abre (en Temas, en General)
    await p.keyboard.press('Escape');
    comprobar(await p.evaluate(() => !document.querySelector('.aj-ventana') && !document.getElementById('principal').inert), 'Esc cierra la ventana');
    await p.keyboard.press('Meta+Comma');
    await p.waitForSelector('.aj-ventana');
    comprobar(await p.evaluate(() => document.querySelector('.aj-pestana[aria-selected="true"]').dataset.ajPestana) === 'general', '⌘, abre los Ajustes en General desde Temas');
    // las demás pestañas
    for (const id of ['editor', 'calendario', 'cante', 'idiomas']) {
      await p.click(`[data-aj-pestana="${id}"]`);
      await p.waitForTimeout(id === 'idiomas' ? 1500 : 200);
      if (id === 'idiomas') await p.waitForSelector('.aj-idiomas .idi-caja', { timeout: 30000 });
      const t = await p.evaluate(() => document.querySelector('.aj-contenido').textContent.replace(/\s+/g, ' ').trim().slice(0, 90));
      comprobar(t.length > 20 && !/No he podido/.test(t), `la pestaña ${id} se ve: ${t}`);
      await foto(p, `ajustes-${id}`);
    }
    // Editor: el modo al abrir se recuerda
    await p.click('[data-aj-pestana="editor"]');
    await p.click('[data-aj-modo="latex"]');
    comprobar(await p.evaluate(() => JSON.parse(localStorage.getItem('tcee.editorModo'))) === 'latex', 'Ajustes › Editor recuerda el modo al abrir');
    await p.click('[data-aj-modo="ultimo"]');
    // Cante: velocidad y objetivo
    await p.click('[data-aj-pestana="cante"]');
    await p.click('[data-aj-vel="1.5"]');
    await p.fill('[data-aj-objetivo]', '42');
    await p.press('[data-aj-objetivo]', 'Tab');
    const cante = await p.evaluate(() => ({ v: JSON.parse(localStorage.getItem('tcee.canteVelocidad')), o: (JSON.parse(localStorage.getItem('tcee.canteNuevo')) || {}).objetivo }));
    comprobar(cante.v === 1.5 && cante.o === 42, `Ajustes › Cante recuerda velocidad y objetivo: ${JSON.stringify(cante)}`);
    // en otra sección se cierra; en el Calendario, ⌘, abre su pestaña
    await p.evaluate(() => { location.hash = '#calendario'; });
    await p.waitForSelector('.cal-rejilla, .calendario .aviso, .calendario .vacio', { timeout: 30000 });
    comprobar(await p.evaluate(() => !document.querySelector('.aj-ventana')), 'cambiar de sección cierra los Ajustes');
    await p.keyboard.press('Meta+Comma');
    await p.waitForSelector('.aj-ventana');
    comprobar(await p.evaluate(() => document.querySelector('.aj-pestana[aria-selected="true"]').dataset.ajPestana) === 'calendario', '⌘, en el Calendario abre su pestaña');
    await p.keyboard.press('Escape');
    // Idiomas: ya sin ⚙ propio; la dirección antigua de sus ajustes abre la ventana
    await p.evaluate(() => { location.hash = '#idiomas?vista=ajustes'; });
    await p.waitForSelector('.aj-idiomas .idi-caja', { timeout: 30000 });
    comprobar(await p.evaluate(() => !document.querySelector('a.idi-ajustes') && !/vista=ajustes/.test(location.hash)), 'Idiomas: los ajustes, en la ventana');
    await p.keyboard.press('Escape');
    await ctx.close();
  }

  // ---------------------------------------------------------------- la app antigua (sin git): gris, «Reinstala la app»
  {
    const { ctx, p } = await pagina('light', true);
    await p.goto(`${base}#temas`);
    await p.waitForSelector('.lomo', { timeout: 30000 });
    await p.waitForFunction(() => /Reinstala/.test((document.querySelector('.gh-chip-estado') || {}).textContent || ''), null, { timeout: 15000 });
    comprobar(/gh-gris/.test(await p.evaluate(() => document.querySelector('.gh-chip').className)), 'con la app antigua, el punto en gris');
    await ctx.close();
  }

  // ---------------------------------------------------------------- el historial del 3.A.25
  for (const esquema of ['light', 'dark']) {
    const { ctx, p } = await pagina(esquema);
    await p.goto(`${base}#editor?tema=3.A.25`);
    await p.waitForSelector('.ed.activa .ed-hoja .ed-p', { timeout: 30000 });
    await p.click('.ed.activa .ed-historial');
    await p.waitForSelector('.hd-lista .hd-fila', { timeout: 30000 });
    await p.waitForFunction(() => /cambios? en/.test((document.querySelector('.hd-fila .hd-que') || {}).textContent || '') || /figuras?/.test((document.querySelector('.hd-fila .hd-que') || {}).textContent || ''), null, { timeout: 30000 });
    await p.waitForTimeout(800);
    const lista = await p.evaluate(() => ({
      sub: document.querySelector('.hd-lista-sub').textContent,
      dias: [...document.querySelectorAll('.hd-dia')].map((x) => x.textContent),
      filas: [...document.querySelectorAll('.hd-fila')].map((f) => f.textContent.replace(/\s+/g, ' ').trim()),
      aviso: !!document.querySelector('.hd-aviso-autoria'),
    }));
    if (esquema === 'light') console.log(`Historial: ${JSON.stringify(lista)}`);
    comprobar(/9 guardados en 5 sesiones/.test(lista.sub) && lista.dias[0] === 'Hoy' && lista.filas.length === 5 && lista.aviso, `la lista, por días y sesiones, con el aviso de autoría: ${JSON.stringify(lista)}`);
    comprobar(/Solo figuras: b9_prueba\.tikz/.test(lista.filas[0]) && /Tú.*Claude|Claude.*Tú/.test(lista.filas[1]), `la última, solo una figura; la anterior, de los dos: ${JSON.stringify(lista.filas.slice(0, 2))}`);
    await foto(p, `historial-lista${esquema === 'dark' ? '-oscuro' : ''}`);
    // la sesión de los dos: palabras cambiadas, de quién es cada trozo y el preámbulo
    await p.click('.hd-fila[data-hd-sesion="1"]');
    await p.waitForSelector('.hd .hd-cambio', { timeout: 30000 });
    await p.waitForSelector('.hd .hd-autor', { timeout: 15000 });
    const mixta = await p.evaluate(() => ({
      cuando: document.querySelector('.hd-cuando').textContent,
      resumen: document.querySelector('.hd-resumen').textContent,
      ins: document.querySelectorAll('.hd ins.hd-ins').length,
      del: document.querySelectorAll('.hd del.hd-del').length,
      autores: [...document.querySelectorAll('.hd .hd-autor')].map((x) => x.textContent),
      plegados: document.querySelectorAll('.hd .hd-plegado').length,
      fuera: !!document.querySelector('.hd .hd-fuera'),
    }));
    if (esquema === 'light') console.log(`Sesión de los dos: ${JSON.stringify(mixta)}`);
    comprobar(mixta.ins >= 1 && mixta.del >= 1 && mixta.plegados >= 2 && mixta.fuera, `las palabras cambiadas, lo demás plegado y el preámbulo: ${JSON.stringify(mixta)}`);
    comprobar(mixta.autores.includes('Tú') && mixta.autores.includes('Claude'), `cada trozo con quien lo cambió: ${JSON.stringify(mixta.autores)}`);
    await foto(p, `historial-sesion${esquema === 'dark' ? '-oscuro' : ''}`);
    if (esquema === 'dark') { await ctx.close(); continue; }
    // «Ver el LaTeX» de un trozo
    await p.click('.hd .hd-ver-latex');
    comprobar(await p.evaluate(() => { const x = document.querySelector('.hd .hd-latex:not([hidden])'); return !!x && /hd-(ins|del)/.test(x.innerHTML); }), '«LaTeX» enseña el LaTeX con lo cambiado');
    // tema entero y cómo quedó
    await p.click('[data-hd-vista="todo"]');
    const todo = await p.evaluate(() => ({ b: document.querySelectorAll('.hd .hd-b').length, plegados: document.querySelectorAll('.hd .hd-plegado').length }));
    await p.click('[data-hd-vista="limpio"]');
    const limpio = await p.evaluate(() => ({ b: document.querySelectorAll('.hd .hd-b').length, marcas: document.querySelectorAll('.hd ins, .hd del, .hd-cambio').length }));
    comprobar(todo.b > 30 && !todo.plegados && limpio.b > 30 && !limpio.marcas, `«Tema entero» con todo y «Cómo quedó» sin marcas: ${JSON.stringify({ todo, limpio })}`);
    await p.click('[data-hd-vista="cambios"]');
    // ← a las anteriores: ayer (un párrafo quitado) y hace tres días (uno nuevo y palabras)
    await p.keyboard.press('ArrowLeft');
    await p.waitForFunction(() => /Ayer/.test(document.querySelector('.hd-cuando').textContent) && document.querySelector('.hd .hd-cambio'), null, { timeout: 30000 });
    const ayer = await p.evaluate(() => ({ quitados: document.querySelectorAll('.hd .hd-quitado').length, texto: (document.querySelector('.hd .hd-quitado') || {}).textContent || '' }));
    comprobar(ayer.quitados === 1 && /Este párrafo de prueba/.test(ayer.texto), `ayer, el párrafo quitado, tachado: ${JSON.stringify(ayer)}`);
    await foto(p, 'historial-quitado');
    await p.keyboard.press('ArrowLeft');
    await p.waitForFunction(() => !/Ayer|Hoy/.test(document.querySelector('.hd-cuando').textContent) && document.querySelector('.hd .hd-cambio'), null, { timeout: 30000 });
    const claude = await p.evaluate(() => ({ nuevos: document.querySelectorAll('.hd .hd-nuevo').length, cambiados: document.querySelectorAll('.hd .hd-cambiado').length,
      quien: document.querySelector('.hd-quienes').textContent, asunto: document.querySelector('.hd-resumen').textContent, autor: document.querySelectorAll('.hd .hd-autor').length }));
    comprobar(claude.nuevos === 1 && claude.cambiados === 2 && /Claude/.test(claude.quien) && /introducción se ordena/.test(claude.asunto) && !claude.autor,
      `hace tres días, Claude: un párrafo nuevo y dos cambiados, con su mensaje: ${JSON.stringify(claude)}`);
    await foto(p, 'historial-nuevo');
    // la más antigua: «Anterior», desactivado
    await p.keyboard.press('ArrowLeft');
    await p.waitForFunction(() => document.querySelector('[data-hd="anterior"]').disabled, null, { timeout: 30000 });
    // Esc cierra y deja el tema como estaba
    await p.keyboard.press('Escape');
    comprobar(await p.evaluate(() => !document.querySelector('.hd') && !!document.querySelector('.ed.activa .ed-hoja .ed-p')), 'Esc cierra el historial');
    // ⌘Y abre la lista; Esc la cierra
    await p.keyboard.press('Meta+y');
    await p.waitForSelector('.hd-lista');
    await p.keyboard.press('Escape');
    comprobar(await p.evaluate(() => !document.querySelector('.hd-lista')), '⌘Y abre la lista y Esc la cierra');
    // lo que hace por dentro: diferencias y palabras
    const unidad = await p.evaluate(() => {
      const H = window.HistorialTema;
      const d = H._diferencias(['a', 'b', 'c', 'd'], ['a', 'x', 'c', 'd', 'e']).map((o) => o[0]).join('');
      const m = H._marcarPalabras('<p class="ed-p">El modelo de <strong>Mundell</strong> explica la política fiscal.</p>', '<p class="ed-p">El modelo de <strong>Mundell-Fleming</strong> explica la política monetaria.</p>');
      return { d, html: m && m.html };
    });
    comprobar(unidad.d === '=-+==+' || unidad.d === '=+-==+', `diferencias: ${unidad.d}`);
    comprobar(/<del class="hd-del">fiscal<\/del>/.test(unidad.html || '') && /<ins class="hd-ins">monetaria<\/ins>/.test(unidad.html || '') && /<strong>Mundell<ins class="hd-ins">-Fleming<\/ins><\/strong>/.test(unidad.html || ''),
      `las palabras, con su formato: ${unidad.html}`);
    await ctx.close();
  }

  // ---------------------------------------------------------------- ventana estrecha: la ventana de Ajustes cabe
  {
    const { ctx, p } = await pagina('light', false, 820);
    await p.goto(`${base}#editor?tema=3.A.25`);
    await p.waitForSelector('.ed.activa .ed-hoja .ed-p', { timeout: 30000 });
    await foto(p, 'editor-estrecho');
    await p.keyboard.press('Meta+Comma');
    await p.waitForSelector('.aj-ventana');
    await foto(p, 'ajustes-estrecho');
    await ctx.close();
  }

  await navegador.close();
  servidor.close();
  // la carpeta de prueba, como estaba (Sincronizar ha subido y bajado)
  try { fs.rmSync(path.join(raiz, 'progreso', 'desde-otro-mac.txt'), { force: true }); } catch { /* nada */ }
  execFileSync('node', [path.join(__dirname, 'preparar_git.js'), raiz, '--rehacer'], { stdio: 'ignore' });
  if (errores.length) console.log(`Errores en la consola:\n  ${errores.join('\n  ')}`);
  if (fallos.length) console.log(`Comprobaciones que fallan:\n  ${fallos.join('\n  ')}`);
  console.log(`Motor: ${motor}. Capturas en ${salida}`);
  process.exit(errores.length || fallos.length ? 1 : 0);
})();
