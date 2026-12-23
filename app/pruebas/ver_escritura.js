// Ayudas de escritura del editor (js/escritura.js; main/ESCRITURA.md): primero las reglas sobre el texto (con el
// main/extension/escritura.js de verdad y la paleta de config/colores.json) y luego con el teclado, en el modo LaTeX (CodeMirror)
// y en el LaTeX de un bloque de «Limpio»: ⌘B dentro y fuera de la orden, $, \lnum e Intro, \cita con Tab, \color y la lista de
// colores, ⌃C, ⌃H, ⌘⌥U, lo que se ve en el modo LaTeX (resaltado, color que no existe, datos de la cita) y la hoja de atajos (⌘⌥K).
// Desde la 0.58.3, magenta en la lista da una nota para el agente, \agente{…}: lo demás de esas notas, en ver_notasclaude.js.
// Uso: node main/app/pruebas/ver_escritura.js <carpeta TCEE> <carpeta de salida> [tema]   (Chromium si no hay WebKit)
'use strict';
const path = require('path');
const fs = require('fs');
const { crear } = require('./servidor');

(async () => {
  const [raiz, salida = '/tmp/app-escritura', tema = '3.B.15'] = process.argv.slice(2);
  if (!raiz) { console.error('Uso: node ver_escritura.js <carpeta TCEE> <carpeta de salida> [tema]'); process.exit(1); }
  fs.mkdirSync(salida, { recursive: true });
  const pw = require('playwright');
  let navegador;
  try { navegador = await pw.webkit.launch(); } catch { navegador = await pw.chromium.launch(); }
  const servidor = crear(raiz).listen(0);
  const base = `http://localhost:${servidor.address().port}/app/index.html`;
  const errores = [];
  const fallos = [];
  const comprobar = (cond, texto) => { if (!cond) fallos.push(texto); };
  const A = '.ed.activa';
  // la paleta de verdad (main/config/colores.json), en su orden: la lista de colores la enseña así
  const PALETA = JSON.parse(fs.readFileSync(path.join(raiz, 'main', 'config', 'colores.json'), 'utf8')).colores.map((c) => c.color);

  for (const esquema of ['light', 'dark']) {
    const ctx = await navegador.newContext({ viewport: { width: 1360, height: 860 }, colorScheme: esquema, deviceScaleFactor: 2, reducedMotion: 'reduce' });
    await ctx.addInitScript(() => {
      try { localStorage.setItem('tcee.menuOculto', 'true'); } catch { /* sin almacenamiento */ }
      // como en el Mac: para CodeMirror, «Mod» es ⌘
      Object.defineProperty(Navigator.prototype, 'platform', { get: () => 'MacIntel' });
    });
    const p = await ctx.newPage();
    p.on('console', (m) => { if (m.type() === 'error') errores.push(`${esquema}: ${m.text()}`); });
    p.on('pageerror', (e) => errores.push(`${esquema}: ${e.message}`));
    const foto = (nombre, opciones) => p.screenshot({ path: path.join(salida, `${nombre}${esquema === 'dark' ? '-oscuro' : ''}.png`), ...opciones });
    await p.goto(`${base}#editor?tema=${tema}`);
    await p.waitForSelector(`${A} .ed-hoja .ed-bloque`, { timeout: 30000, state: 'attached' });
    await p.evaluate(() => window.Escritura.listo);

    // ------------------------------------------------ las reglas, sobre el texto
    if (esquema === 'light') {
      const r = await p.evaluate(() => {
        const O = window.Escritura._ops;
        const ap = (t, x) => {
          if (!x || !x.cambios) return { t, sel: x && x.sel, aviso: x && x.aviso };
          let s = '';
          let k = 0;
          for (const c of x.cambios) { s += t.slice(k, c.desde) + c.texto; k = c.hasta; }
          return { t: s + t.slice(k), sel: x.sel };
        };
        const cita = O.plantilla('\\cita', 0, 5, 'cita');
        const tc = ap('\\cita', cita).t;
        const pasos = [];
        let sel = cita.sel;
        for (let n = 0; n < 4; n++) { const z = O.campoCita(tc, sel[0], sel[1], false); pasos.push(z && tc.slice(z.sel[0], z.sel[1])); if (z) sel = z.sel; }
        return {
          fuera: ap('a b c', O.envolver('a b c', 2, 3, 'textbf')),
          quitar: ap('\\textbf{abc}', O.envolver('\\textbf{abc}', 0, 12, 'textbf')),
          salir: O.envolver('\\textbf{abc}', 9, 9, 'textbf'),
          vacio: ap('x \\textbf{} y', O.envolver('x \\textbf{} y', 10, 10, 'textbf')),
          parte: ap('\\textbf{abc}', O.envolver('\\textbf{abc}', 9, 10, 'textbf')),
          todo: ap('\\textit{abc}', O.envolver('\\textit{abc}', 8, 11, 'textit')),
          corta: O.envolver('a {b c} d', 2, 5, 'textbf'),
          par: ap('a  b', O.dolar('a  b', 2, 2)),
          uno: ap('x', O.dolar('x', 1, 1)),
          saltar: O.dolar('$x$', 2, 2),
          dolarSel: ap('a b', O.dolar('a b', 2, 3)),
          mayPalabra: ap('la acción es', O.mayusculas('la acción es', 5, 5)),
          maySel: ap('\\textbf{hola} $x$ % nota', O.mayusculas('\\textbf{hola} $x$ % nota', 0, 24)),
          item: ap('\\begin{lnum}\n    \\item uno\n\\end{lnum}', O.intro('\\begin{lnum}\n    \\item uno\n\\end{lnum}', 26, 26)),
          salirLista: ap('\\begin{la}\n    \\item uno\n    \\item \n\\end{la}\nsigue', O.intro('\\begin{la}\n    \\item uno\n    \\item \n\\end{la}\nsigue', 35, 35)),
          enNota: O.intro('\\begin{lnum}\n    \\item uno\\footnote{a', 36, 36),
          sugColor: O.sugerencias('ver \\col', 8),
          sugPaleta: O.sugerencias('\\textcolor{', 11),
          sugLa: O.sugerencias('\\la', 3),
          sugSalto: O.sugerencias('\\\\la', 4),
          salto1: O.saltoColor('\\textcolor{red}{}', 14),
          salto2: O.saltoColor('\\textcolor{red}{abc}', 14),
          salto3: O.saltoColor('\\textcolor{re}{}', 13),
          color: ap('a b', O.colorear('a b', 2, 3)),
          cita: tc,
          citaPasos: pasos,
          salida1: O.salidaGrupo('a \\textcolor{red}{x \\hl{y} z} b', 25),
          salida2: O.salidaGrupo('a \\textcolor{red}{x \\hl{y} z} b', 26),
          salida3: O.salidaGrupo('a \\textcolor{red}{x} b', 21),
        };
      });
      const igual = (a, b) => JSON.stringify(a) === JSON.stringify(b);
      comprobar(r.fuera.t === 'a \\textbf{b} c' && igual(r.fuera.sel, [11, 11]), `⌘B fuera de la orden envuelve: ${JSON.stringify(r.fuera)}`);
      comprobar(r.quitar.t === 'abc', `⌘B con la orden entera seleccionada la quita: ${JSON.stringify(r.quitar)}`);
      comprobar(igual(r.salir.sel, [12, 12]) && !r.salir.cambios, `⌘B dentro, sin selección, sale detrás de la }: ${JSON.stringify(r.salir)}`);
      comprobar(r.vacio.t === 'x  y', `⌘B en un \\textbf{} vacío lo borra: ${JSON.stringify(r.vacio)}`);
      comprobar(r.parte.t === '\\textbf{a}b\\textbf{c}', `⌘B sobre una parte la saca: ${JSON.stringify(r.parte)}`);
      comprobar(r.todo.t === 'abc', `⌘I con todo el contenido seleccionado quita la orden: ${JSON.stringify(r.todo)}`);
      comprobar(r.corta && /corta un grupo/.test(r.corta.aviso || ''), `una selección que corta { } no se cambia: ${JSON.stringify(r.corta)}`);
      comprobar(r.par.t === 'a $$ b' && igual(r.par.sel, [3, 3]), `$ entre espacios: par: ${JSON.stringify(r.par)}`);
      comprobar(r.uno.t === 'x$', `$ pegado a texto: uno: ${JSON.stringify(r.uno)}`);
      comprobar(igual(r.saltar.sel, [3, 3]), `$ delante del de cierre: lo salta: ${JSON.stringify(r.saltar)}`);
      comprobar(r.dolarSel.t === 'a $b$', `$ con selección: la envuelve: ${JSON.stringify(r.dolarSel)}`);
      comprobar(r.mayPalabra.t === 'la ACCIÓN es', `⌘⌥U sin selección: la palabra: ${JSON.stringify(r.mayPalabra)}`);
      comprobar(r.maySel.t === '\\textbf{HOLA} $x$ % nota', `⌘⌥U no toca órdenes, fórmulas ni comentarios: ${JSON.stringify(r.maySel)}`);
      comprobar(r.item.t === '\\begin{lnum}\n    \\item uno\n    \\item \n\\end{lnum}', `Intro en una lista: otro \\item: ${JSON.stringify(r.item)}`);
      comprobar(r.salirLista.t === '\\begin{la}\n    \\item uno\n\\end{la}\n\nsigue' && igual(r.salirLista.sel, [34, 34]), `Intro en un \\item vacío sale de la lista: ${JSON.stringify(r.salirLista)}`);
      comprobar(r.enNota === null, 'Intro dentro de una \\footnote{ de un \\item hace lo de siempre');
      comprobar(r.sugColor && r.sugColor.items[0].etiqueta === '\\color' && r.sugColor.desde === 4, `\\col sugiere \\color: ${JSON.stringify(r.sugColor)}`);
      comprobar(r.sugPaleta && r.sugPaleta.items.map((x) => x.id).join(',') === PALETA.join(','), `\\textcolor{ enseña la paleta: ${JSON.stringify(r.sugPaleta && r.sugPaleta.items)}`);
      comprobar(r.sugLa && r.sugLa.items.length === 1 && r.sugLa.items[0].id === 'la' && r.sugSalto === null, `\\la sugiere la lista; tras \\\\ no: ${JSON.stringify([r.sugLa, r.sugSalto])}`);
      comprobar(r.salto1 === 16 && r.salto2 === 20 && r.salto3 === null, `con un color válido, el cursor salta: ${JSON.stringify([r.salto1, r.salto2, r.salto3])}`);
      comprobar(r.color.t === 'a \\textcolor{}{b}' && igual(r.color.sel, [13, 13]), `⌃C rodea de color con el cursor en el color: ${JSON.stringify(r.color)}`);
      comprobar(r.salida1 === 26 && r.salida2 === 29 && r.salida3 === null, `Tab sale del \\hl o \\textcolor más interior: ${JSON.stringify([r.salida1, r.salida2, r.salida3])}`);
      comprobar(r.cita === '\\begin{cita}[Autor][Año][Obra]\n    \n\\end{cita}' && igual(r.citaPasos, ['Autor', 'Año', 'Obra', '']), `\\cita y Tab: ${JSON.stringify([r.cita, r.citaPasos])}`);
    }

    // ------------------------------------------------ con el teclado, en el modo LaTeX
    await p.keyboard.press('Meta+2');
    await p.waitForSelector(`${A} .cm-editor .cm-line`, { timeout: 15000 });
    await p.waitForTimeout(300);
    const MARCA = '%% PRUEBA DE ESCRITURA';
    await p.evaluate(([a, marca]) => {
      const v = window.CM.EditorView.findFromDOM(document.querySelector(`${a} .cm-editor`));
      const n = v.state.doc.length;
      const ins = `\n${marca}\n`;
      v.dispatch({ changes: { from: n, insert: ins }, selection: { anchor: n + ins.length }, effects: window.CM.EditorView.scrollIntoView(n + ins.length) });
      v.focus();
    }, [A, MARCA]);
    const cola = () => p.evaluate(([a, marca]) => {
      const t = window.CM.EditorView.findFromDOM(document.querySelector(`${a} .cm-editor`)).state.doc.toString();
      return t.slice(t.lastIndexOf(marca) + marca.length + 1);
    }, [A, MARCA]);
    const lista = () => p.evaluate(() => { const l = document.querySelector('.esc-sug'); return l && !l.hidden ? [...l.querySelectorAll('.esc-sug-etiqueta')].map((x) => x.textContent) : null; });
    const pausa = () => p.waitForTimeout(60);

    await p.keyboard.type('Uno ');
    await p.keyboard.press('Meta+b');
    await p.keyboard.type('fuerte');
    await p.keyboard.press('Meta+b');
    await p.keyboard.type(' y $x^2$ fin.');
    await p.keyboard.press('Enter');
    let t = await cola();
    comprobar(t.startsWith('Uno \\textbf{fuerte} y $x^2$ fin.\n'), `⌘B entra y sale, $ hace el par y salta el de cierre: ${JSON.stringify(t)}`);

    await p.keyboard.type('\\lnum');
    await pausa();
    comprobar((await lista() || []).join() === '\\lnum', `al escribir \\lnum sale su sugerencia: ${JSON.stringify(await lista())}`);
    await foto('escritura-latex-lnum');
    await p.keyboard.press('Enter');
    await p.keyboard.type('uno');
    await p.keyboard.press('Enter');
    await p.keyboard.type('dos');
    await p.keyboard.press('Enter');
    await p.keyboard.press('Enter');
    await p.keyboard.type('\\cita');
    await pausa();
    await p.keyboard.press('Enter');
    await p.keyboard.type('Texto citado.');
    for (const dato of ['KEYNES', '1936', 'Teoría general']) { await p.keyboard.press('Tab'); await p.keyboard.type(dato); }
    await p.keyboard.press('Tab');
    await p.keyboard.type(' Tras la cita.');
    await p.keyboard.press('Enter');
    t = await cola();
    comprobar(t.includes('\\begin{lnum}\n    \\item uno\n    \\item dos\n\\end{lnum}\n\\begin{cita}[KEYNES][1936][Teoría general]\n    Texto citado.\n\\end{cita} Tras la cita.\n'),
      `\\lnum, Intro, salir de la lista, \\cita y Tab: ${JSON.stringify(t)}`);

    await p.keyboard.type('Ver \\color');
    await pausa();
    comprobar((await lista() || [])[0] === '\\color', `\\color sale el primero: ${JSON.stringify(await lista())}`);
    await p.keyboard.press('Enter');
    await pausa();
    comprobar((await lista() || []).join() === PALETA.join(), `tras \\color, la lista de colores: ${JSON.stringify(await lista())}`);
    await foto('escritura-latex-colores');
    await p.keyboard.type('mag');
    await pausa();
    // desde la 0.58.3, magenta no se queda en \textcolor: una nota para el agente, \agente{…}, con el cursor dentro
    // (ESCRITURA.md, «Notas para el agente»; lo demás de esas notas, en ver_notasclaude.js)
    await p.keyboard.press('Enter');
    await p.keyboard.type('una nota');
    t = await cola();
    comprobar(t.endsWith('Ver \\agente{una nota}'), `\\color, la lista y magenta: una nota para el agente, con el cursor dentro: ${JSON.stringify(t.slice(-40))}`);
    await p.evaluate((a) => {
      const v = window.CM.EditorView.findFromDOM(document.querySelector(`${a} .cm-editor`));
      const n = v.state.doc.length;
      v.dispatch({ changes: { from: n, insert: '\n' }, selection: { anchor: n + 1 } });
      v.focus();
    }, A);
    await p.keyboard.type('Y palabra');
    for (let k = 0; k < 7; k++) await p.keyboard.press('Shift+ArrowLeft');
    await p.keyboard.press('Control+c');
    await pausa();
    await p.keyboard.press('ArrowDown');
    await p.keyboard.press('Enter');
    await p.keyboard.type('!');
    await p.keyboard.press('Enter');
    t = await cola();
    comprobar(t.includes('Ver \\agente{una nota}\nY \\textcolor{red}{palabra}!\n'), `⌃C con rojo y el salto del cursor: ${JSON.stringify(t)}`);

    // ⌃H, ⌘⌥U, ⌘B sobre una parte y lo que se ve
    await p.evaluate((a) => {
      const v = window.CM.EditorView.findFromDOM(document.querySelector(`${a} .cm-editor`));
      const n = v.state.doc.length;
      const ins = 'resaltar acción \\textbf{abc} \\textcolor{yellos}{x} \\textcolor{magenta}{y}\n\\begin{cita}[][Año][]\n    t\n\\end{cita}\n';
      v.dispatch({ changes: { from: n, insert: ins }, selection: { anchor: n, head: n + 8 }, effects: window.CM.EditorView.scrollIntoView(n) });
      v.focus();
    }, A);
    await p.keyboard.press('Control+h');
    await p.keyboard.press('ArrowRight');
    await p.keyboard.press('ArrowRight');
    await p.keyboard.press('ArrowRight');
    await p.keyboard.press('Meta+Alt+u');
    await p.evaluate((a) => {
      const v = window.CM.EditorView.findFromDOM(document.querySelector(`${a} .cm-editor`));
      const k = v.state.doc.toString().lastIndexOf('{abc}');
      v.dispatch({ selection: { anchor: k + 2, head: k + 3 } });
    }, A);
    await p.keyboard.press('Meta+b');
    await p.waitForTimeout(250);
    t = await cola();
    const visto = await p.evaluate((a) => ({
      hl: [...document.querySelectorAll(`${a} .cm-hl`)].map((x) => x.textContent),
      mal: [...document.querySelectorAll(`${a} .cm-color-mal`)].map((x) => x.title),
      bien: [...document.querySelectorAll(`${a} .cm-color-nombre`)].map((x) => x.title),
      pistas: [...document.querySelectorAll(`${a} .cm-cita-pista`)].map((x) => x.textContent),
      falta: [...document.querySelectorAll(`${a} .cm-cita-falta`)].map((x) => x.textContent),
    }), A);
    comprobar(t.includes('\\hl{resaltar} ACCIÓN \\textbf{a}b\\textbf{c}'), `⌃H, ⌘⌥U (palabra del cursor) y ⌘B sobre una parte: ${JSON.stringify(t.slice(-160))}`);
    comprobar(visto.hl.includes('resaltar') && visto.mal.some((x) => /yellos/.test(x)) && visto.bien.some((x) => /magenta → Indicación para el agente/.test(x))
      && visto.pistas.join() === 'Autor,Obra' && visto.falta.join() === 'Año', `lo que se ve en el modo LaTeX: ${JSON.stringify(visto)}`);
    await foto('escritura-latex');

    // ⌘⌥K: la hoja de atajos; Intro hace la fila elegida en el texto
    await p.evaluate((a) => {
      const v = window.CM.EditorView.findFromDOM(document.querySelector(`${a} .cm-editor`));
      const n = v.state.doc.length;
      v.dispatch({ changes: { from: n, insert: 'hoja' }, selection: { anchor: n, head: n + 4 } });
      v.focus();
    }, A);
    await p.keyboard.press('Meta+Alt+k');
    await p.waitForSelector('.esc-atajos');
    await foto('escritura-atajos');
    await p.keyboard.press('ArrowDown');
    await p.keyboard.press('Enter');
    await p.waitForTimeout(150);
    t = await cola();
    comprobar(!(await p.$('.esc-atajos')) && t.endsWith('\\textbf{hoja}'), `⌘⌥K, ↓ e Intro: negrita en lo seleccionado: ${JSON.stringify(t.slice(-40))}`);
    await p.keyboard.press('Meta+Alt+k');
    await p.waitForSelector('.esc-atajos');
    await p.keyboard.press('Escape');
    comprobar(!(await p.$('.esc-atajos')) && await p.evaluate(() => !!document.activeElement.closest('.cm-content')), 'Esc cierra la hoja y vuelve al texto');

    // ------------------------------------------------ en «Limpio»: el LaTeX de un bloque
    await p.keyboard.press('Meta+1');
    await p.waitForTimeout(400);
    const bloque = p.locator(`${A} .ed-hoja .ed-bloque[data-tipo="parrafo"]`).nth(6);
    await bloque.scrollIntoViewIfNeeded();
    await bloque.click();
    await p.waitForSelector(`${A} .ed-editando textarea`);
    await p.evaluate((a) => { const ta = document.querySelector(`${a} .ed-editando textarea`); ta.setSelectionRange(ta.value.length, ta.value.length); }, A);
    await p.keyboard.type(' Con \\color');
    await pausa();
    comprobar((await lista() || [])[0] === '\\color', `en Limpio, \\color también se sugiere: ${JSON.stringify(await lista())}`);
    await foto('escritura-limpio-sugerencia');
    await p.keyboard.press('Enter');
    await pausa();
    comprobar((await lista() || []).length === PALETA.length, 'en Limpio, tras \\color sale la lista de colores');
    await p.keyboard.press('ArrowDown');   // rojo (magenta pasa a ser una nota para el agente: ver_notasclaude.js)
    await p.keyboard.press('Enter');
    await p.keyboard.type('ojo');
    await p.keyboard.press('Tab');
    await p.keyboard.type(' y $');
    await p.keyboard.type('z');
    await p.keyboard.type('$ ');
    await p.keyboard.press('Meta+b');
    await p.keyboard.type('fin');
    const valor = await p.evaluate((a) => document.querySelector(`${a} .ed-editando textarea`).value, A);
    comprobar(valor.endsWith(' Con \\textcolor{red}{ojo} y $z$ \\textbf{fin}'), `en Limpio: \\color, la lista, $ y ⌘B: ${JSON.stringify(valor.slice(-70))}`);
    const pintado = await p.evaluate((a) => document.querySelector(`${a} .ed-editando .ed-fuente-color`).textContent, A);
    comprobar(pintado.startsWith(valor), 'el texto coloreado de debajo sigue al día tras las ayudas');
    await foto('escritura-limpio');
    await p.keyboard.press('Escape');
    await p.waitForTimeout(200);
    comprobar(!(await p.$(`${A} .ed-editando`)), 'Esc sin lista abierta termina el bloque, como antes');
    await ctx.close();
  }

  await navegador.close();
  servidor.close();
  if (errores.length) { console.log(`\nErrores en la consola (${errores.length}):`); errores.forEach((e) => console.log(`  ${e}`)); }
  if (fallos.length) { console.log(`\nComprobaciones que fallan (${fallos.length}):`); fallos.forEach((f) => console.log(`  ✗ ${f}`)); }
  console.log(`\nCapturas en ${salida}`);
  process.exit(errores.length || fallos.length ? 1 : 0);
})();
