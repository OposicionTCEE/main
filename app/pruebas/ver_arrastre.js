// Prueba de la 0.56.1 en el Editor (main/APP.md §8, «Arrastrar para seleccionar» y «Notas de color»), con la envoltura
// imitada (como ver_guardado.js) y un tema inventado en una carpeta temporal (nunca el temario):
//  - los botones de «Notas de color» llevan a la nota con el cursor al principio y la iluminan un momento, sin seleccionarla
//    (lo que se escribe entonces no la sustituye);
//  - arrastrar para seleccionar funciona como siempre (y no deja nada en el registro);
//  - un arrastre cuyo soltar se ha perdido se acaba con el primer movimiento sin botón (y el texto deja de desplazarse solo),
//    con el menú contextual y con la ventana sin el foco; con el puntero quieto sigue (al Mac no se le pregunta nada: el
//    usuario, 22/12/2026 a las 23:34, «Esto creo que es excesivo por ahora»);
//  - 0.56.2, el clic que vuelve al editor: con WebKit imitado (al poner el foco salta a la selección de antes, en el acto o
//    un poco después), el clic deja el cursor donde se pulsó, sin selección grande y sin moverse lo que se ve; un clic con el
//    editor ya enfocado y arrastrar junto al borde siguen igual;
//  - el registro: solo cuentas y el código del tema, nunca texto del tema.
// Uso: node main/app/pruebas/ver_arrastre.js [carpeta de salida]   (Chromium si no hay WebKit)
'use strict';
const path = require('path');
const fs = require('fs');
const os = require('os');
const { crear } = require('./servidor');

// un tema largo (para desplazarse) con dos notas para Claude y una por verificar
const parrafos = [];
for (let i = 1; i <= 160; i++) {
  parrafos.push(`PÁRRAFO ${i} de relleno, con bastante texto para que ocupe más de una línea de pantalla en el editor de LaTeX y haya algo que desplazar arriba y abajo mientras se arrastra.`);
  if (i === 40) parrafos.push('\\textcolor{magenta}{NOTA-UNO para Claude: revisar esto entero, que ocupa\nvarias líneas del fichero\ny sigue aquí.}');
  if (i === 90) parrafos.push('\\textcolor{magenta}{NOTA-DOS para Claude.}');
  if (i === 60) parrafos.push('Algo dudoso.\\textcolor{orange}{\\textsuperscript{[Probable]}}');
}
const TEMA = `\\documentclass{article}
\\title{Tema de prueba del arrastre}
\\begin{document}
\\section{Introducción}
${parrafos.slice(0, 60).join('\n\n')}

\\section{Desarrollo}
${parrafos.slice(60).join('\n\n')}

\\section{Conclusión}
FINAL.
\\end{document}
`;

// la envoltura imitada: el disco de mentira y las órdenes del Editor; si la página preguntara al Mac por el botón
// (ratonPulsado), se contaría: no debe (D.preguntas)
const imitarEnvoltura = () => {
  const D = { t: null, h: 'h0', n: 0, ruta: null, log: [], preguntas: 0 };
  window.__disco = D;
  window.webkit = { messageHandlers: { tcee: { postMessage(m) {
    const contestar = (r) => setTimeout(() => window.Nativo.respuesta({ ...r, id: m.id }), 5);
    switch (m.op) {
      case 'temaAbrir':
        D.ruta = m.ruta;
        fetch(`/datos/${m.ruta}`, { cache: 'no-store' }).then((r) => r.text()).then((t) => {
          if (D.t == null) D.t = t;
          contestar({ ok: true, texto: D.t, huella: D.h, completo: true });
        });
        break;
      case 'temaGuardar':
        D.t = m.texto;
        D.h = `h${++D.n}`;
        contestar({ ok: true, escrito: true, cambiado: false, huella: D.h, metodo: 'intercambio' });
        break;
      case 'temaCerrar': contestar({ ok: true }); break;
      case 'editorAnotar': D.log.push(m.texto); contestar({ ok: true }); break;
      case 'ratonPulsado': D.preguntas++; contestar({ ok: false, codigo: 'op', error: 'La app no sabe hacer «ratonPulsado».' }); break;
      default: contestar({ ok: false, codigo: 'op', error: `La app no sabe hacer «${m.op}».` });
    }
  } } } };
};

(async () => {
  const salida = process.argv[2] || '/tmp/app-arrastre';
  fs.mkdirSync(salida, { recursive: true });
  const raiz = fs.mkdtempSync(path.join(os.tmpdir(), 'tcee-arrastre-'));
  fs.symlinkSync(path.resolve(__dirname, '..', '..'), path.join(raiz, 'main'));
  for (const [e, p] of [['3', 'A'], ['3', 'B'], ['4', 'A'], ['4', 'B']]) fs.mkdirSync(path.join(raiz, `temario/Ejercicio-${e}/Parte-${p}`), { recursive: true });
  fs.mkdirSync(path.join(raiz, 'temario/Ejercicio-3/Parte-A/3.A.98'));
  fs.writeFileSync(path.join(raiz, 'temario/Ejercicio-3/Parte-A/3.A.98/main.tex'), TEMA);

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

  const ctx = await navegador.newContext({ viewport: { width: 1360, height: 860 }, deviceScaleFactor: 1 });
  await ctx.addInitScript(() => { try { localStorage.setItem('tcee.menuOculto', 'true'); } catch { /* sin almacenamiento */ } });
  await ctx.addInitScript(imitarEnvoltura);
  const p = await ctx.newPage();
  p.on('console', (m) => { if (m.type() === 'error') errores.push(m.text()); });
  p.on('pageerror', (e) => errores.push(e.message));

  /** Lo que hay que saber de la vista de CodeMirror de la pestaña activa */
  const estado = () => p.evaluate((a) => {
    const v = window.CM.EditorView.findFromDOM(document.querySelector(`${a} .cm-editor`));
    const s = v.state.selection.main;
    return { from: s.from, to: s.to, head: s.head, vivo: !!v.inputState.mouseSelection, arriba: v.scrollDOM.scrollTop, texto: v.state.doc.toString() };
  }, A);
  /** Coordenadas en pantalla del principio de la línea n (1…) de la vista */
  const puntoLinea = (n, dx = 40) => p.evaluate(([a, n, dx]) => {
    const v = window.CM.EditorView.findFromDOM(document.querySelector(`${a} .cm-editor`));
    const c = v.coordsAtPos(v.state.doc.line(n).from);
    return c ? { x: c.left + dx, y: (c.top + c.bottom) / 2 } : null;
  }, [A, n, dx]);
  /** Lleva la línea n arriba de la vista y espera a que se pinte */
  const irALinea = async (n) => {
    await p.evaluate(([a, n]) => {
      const v = window.CM.EditorView.findFromDOM(document.querySelector(`${a} .cm-editor`));
      v.dispatch({ effects: window.CM.EditorView.scrollIntoView(v.state.doc.line(n).from, { y: 'start', yMargin: 80 }) });
    }, [A, n]);
    await p.waitForTimeout(150);
  };
  const registro = () => p.evaluate(() => window.__disco.log.slice());
  const lineaDeLaVista = () => p.evaluate((a) => {
    const v = window.CM.EditorView.findFromDOM(document.querySelector(`${a} .cm-editor`));
    return v.state.doc.lineAt(v.state.selection.main.head).number;
  }, A);

  try {
    await p.goto(`${base}#editor?tema=3.A.98`);
    await p.waitForSelector(`${A} .ed-hoja .ed-bloque`, { timeout: 30000, state: 'attached' });
    await p.keyboard.press('Meta+2');
    await p.waitForSelector(`${A} .cm-editor .cm-line`, { timeout: 15000 });
    await p.waitForTimeout(300);
    const texto0 = (await estado()).texto;

    // ------------------------------------------------ Notas de color: cursor al principio, iluminada, sin seleccionar
    await p.click(`${A} .ed-ley[data-nota="magenta"]`);
    await p.waitForTimeout(120);
    let s = await estado();
    const iniNota1 = texto0.indexOf('NOTA-UNO');
    comprobar(s.from === s.to, `«Para Claude» no selecciona la nota (selección ${s.from}–${s.to})`);
    comprobar(s.head === iniNota1, `«Para Claude» deja el cursor al principio de lo que dice la nota (${s.head}, esperado ${iniNota1})`);
    const destellos = await p.$$eval(`${A} .cm-destello`, (els) => els.map((x) => x.getAttribute('data-nota')));
    comprobar(destellos.length >= 1 && destellos.every((c) => c === 'magenta'), `la nota se ilumina, con su color: ${JSON.stringify(destellos)}`);
    await p.screenshot({ path: path.join(salida, 'nota-iluminada.png') });
    await p.keyboard.type('Z');
    s = await estado();
    comprobar(s.texto.includes('ZNOTA-UNO para Claude: revisar esto entero'), 'lo escrito tras «Para Claude» entra delante y la nota sigue entera');
    await p.keyboard.press('ControlOrMeta+z');   // el deshacer de CodeMirror (⌘Z en el Mac)
    comprobar((await estado()).texto === texto0, 'y se deshace con ⌘Z');
    await p.waitForTimeout(1800);
    comprobar((await p.$$(`${A} .cm-destello`)).length === 0, 'la iluminación se va sola (a los 1,7 s)');
    await p.click(`${A} .ed-ley[data-nota="magenta"]`);
    await p.waitForTimeout(100);
    s = await estado();
    comprobar(s.head === texto0.indexOf('NOTA-DOS'), `el segundo clic lleva a la nota siguiente (${s.head}, esperado ${texto0.indexOf('NOTA-DOS')})`);
    comprobar(s.from === s.to, 'tampoco la selecciona');

    // ------------------------------------------------ arrastrar para seleccionar, como siempre
    await irALinea(100);
    const nArr = (await registro()).length;
    let a = await puntoLinea(104);
    let b = await puntoLinea(108, 200);
    await p.mouse.move(a.x, a.y);
    await p.mouse.down();
    await p.mouse.move(b.x, b.y, { steps: 6 });
    await p.mouse.up();
    await p.waitForTimeout(100);
    s = await estado();
    comprobar(s.to - s.from > 100 && !s.vivo, `arrastrar selecciona y acaba al soltar (${s.to - s.from} caracteres, vivo: ${s.vivo})`);
    comprobar((await registro()).length === nArr, 'un arrastre normal no deja nada en el registro');

    // ------------------------------------------------ el soltar perdido: con el puntero quieto sigue; el primer movimiento sin botón lo acaba
    await irALinea(120);
    a = await puntoLinea(124);
    const borde = await p.evaluate((a2) => document.querySelector(`${a2} .cm-scroller`).getBoundingClientRect().top, A);
    await p.mouse.move(a.x, a.y);
    await p.mouse.down();
    await p.mouse.move(a.x, borde - 30, { steps: 5 });   // por encima del texto, con el botón: se desplaza hacia arriba solo
    const antes = (await estado()).arriba;
    await p.waitForTimeout(1200);
    s = await estado();
    comprobar(s.vivo && s.arriba < antes - 50, `con el botón pulsado y el puntero quieto arriba, el arrastre sigue y desplaza (${antes} → ${s.arriba})`);
    // se suelta y el soltar no llega a la página (es lo que se vio): el primer movimiento, sin botón, lo acaba
    await p.evaluate(([x, y]) => document.dispatchEvent(new MouseEvent('mousemove', { bubbles: true, buttons: 0, clientX: x, clientY: y })), [a.x, borde + 200]);
    await p.waitForTimeout(50);
    s = await estado();
    comprobar(!s.vivo, 'el primer movimiento sin botón acaba el arrastre');
    const parado = s.arriba;
    await p.waitForTimeout(500);
    comprobar((await estado()).arriba === parado, 'y el texto deja de desplazarse');
    const r1 = (await registro()).filter((l) => /acabado por un movimiento sin el botón pulsado/.test(l));
    comprobar(r1.length === 1 && /^3\.A\.98: arrastre con el ratón acabado por un movimiento sin el botón pulsado, a los \d+ ms \(selección de \d+ líneas\)$/.test(r1[0]),
      `al registro, solo cuentas: ${JSON.stringify(r1)}`);
    await p.mouse.up();

    // ------------------------------------------------ el menú contextual, la ventana sin el foco y un movimiento sin botón
    const casos = [
      ['el menú contextual', () => p.evaluate((a2) => document.querySelector(`${a2} .cm-content`).dispatchEvent(new MouseEvent('contextmenu', { bubbles: true, cancelable: true })), A)],
      ['la ventana sin el foco', () => p.evaluate(() => window.dispatchEvent(new Event('blur')))],
      ['un movimiento sin el botón pulsado', () => p.evaluate(() => document.dispatchEvent(new MouseEvent('mousemove', { bubbles: true, buttons: 0, clientX: 600, clientY: 400 })))],
    ];
    for (const [porque, hacer] of casos) {
      await irALinea(60);
      a = await puntoLinea(64);
      await p.mouse.move(a.x, a.y);
      await p.mouse.down();
      await p.mouse.move(a.x + 40, a.y + 30, { steps: 3 });
      await p.waitForTimeout(450);
      comprobar((await estado()).vivo, `(${porque}) antes, el arrastre está vivo`);
      await hacer();
      await p.waitForTimeout(50);
      comprobar(!(await estado()).vivo, `${porque} acaba el arrastre`);
      comprobar((await registro()).some((l) => l.includes(`acabado por ${porque}`)), `${porque}: al registro`);
      await p.mouse.up();
    }
    // un clic rápido no deja nada (aunque se acabe por esas señales)
    const nClic = (await registro()).length;
    await p.mouse.move(a.x, a.y);
    await p.mouse.down();
    await p.evaluate(() => window.dispatchEvent(new Event('blur')));
    await p.mouse.up();
    comprobar((await registro()).length === nClic, 'un clic que se acaba enseguida no va al registro');

    // ------------------------------------------------ un arrastre largo, acabado al soltar: al registro (la otra pista)
    await irALinea(10);
    a = await puntoLinea(12);
    await p.mouse.move(a.x, a.y);
    await p.mouse.down();
    await p.mouse.move(a.x + 30, a.y + 50, { steps: 4 });
    await p.waitForTimeout(4300);
    await p.mouse.up();
    await p.waitForTimeout(700);
    comprobar((await registro()).some((l) => /^3\.A\.98: arrastre con el ratón de \d+ ms, acabado al soltar el botón \(selección de \d+ líneas\)$/.test(l)),
      'un arrastre de más de 4 s acabado al soltar: al registro');

    // ------------------------------------------------ 0.56.2: el clic que vuelve al editor, con el salto de WebKit 26 imitado
    // al poner el foco en el texto sin él, el desplazamiento salta a la selección de antes (la línea 20), en el acto o tras
    // un momento (como WebKit 26 en la app, donde CodeMirror no aplica su arreglo para Safari 26)
    await p.evaluate(() => {
      const original = HTMLElement.prototype.focus;
      window.__saltos = 0;
      HTMLElement.prototype.focus = function (op) {
        const r = original.call(this, op);
        if (window.__salto && this.classList && this.classList.contains('cm-content') && !window.__dentro) {
          const sc = this.closest('.cm-scroller');
          const v = window.CM.EditorView.findFromDOM(this.closest('.cm-editor'));
          const saltar = () => { window.__saltos++; sc.scrollTop = v.lineBlockAt(v.state.doc.line(20).from).top; };
          if (window.__salto === 'ya') saltar(); else setTimeout(saltar, 30);
        }
        return r;
      };
    });
    const vistaDe = (a2) => window.CM.EditorView.findFromDOM(document.querySelector(`${a2} .cm-editor`));
    for (const modo of ['ya', 'luego']) {
      // la selección de antes, en la línea 20; lo que se ve, más abajo; el editor sin el foco (como tras pulsar un botón)
      await p.evaluate(([a2, f]) => {
        const v = (new Function('a2', `return (${f})(a2)`))(a2);
        const l = v.state.doc.line(20);
        v.dispatch({ selection: window.CM.EditorSelection.range(l.from, l.from + 30) });
      }, [A, vistaDe.toString()]);
      await irALinea(110);
      await p.evaluate(() => { document.activeElement && document.activeElement.blur(); });
      await p.evaluate((m) => { window.__salto = m; }, modo);
      const antesClic = (await estado()).arriba;
      const nAntes = (await registro()).length;
      a = await puntoLinea(114, 120);
      await p.mouse.move(a.x, a.y);
      await p.mouse.down();
      await p.waitForTimeout(60);
      await p.mouse.move(a.x + 1, a.y + 1);   // lo que se mueve un dedo al pulsar
      await p.mouse.up();
      await p.waitForTimeout(400);
      await p.evaluate(() => { window.__salto = null; });
      s = await estado();
      const lineaCab = await p.evaluate(([a2, h]) => {
        const v = window.CM.EditorView.findFromDOM(document.querySelector(`${a2} .cm-editor`));
        return v.state.doc.lineAt(h).number;
      }, [A, s.head]);
      const saltos = await p.evaluate(() => window.__saltos);
      comprobar(saltos >= 1, `(${modo}) el salto de WebKit imitado ocurre (${saltos})`);
      comprobar(s.to - s.from <= 2 && lineaCab === 114, `(${modo}) el clic deja el cursor donde se pulsó (línea ${lineaCab}, ${s.to - s.from} caracteres seleccionados)`);
      comprobar(Math.abs(s.arriba - antesClic) <= 2, `(${modo}) lo que se ve no se mueve (${antesClic} → ${s.arriba})`);
      const nuevas = (await registro()).slice(nAntes);
      comprobar(nuevas.length === 1 && /^3\.A\.98: salto (al volver al editor evitado al poner el foco|durante un clic en el editor deshecho): \d+ px \(clic de \d+\)$/.test(nuevas[0]),
        `(${modo}) al registro, solo cuentas: ${JSON.stringify(nuevas)}`);
    }
    // con el editor ya enfocado, un clic no deja nada en el registro y pone el cursor donde se pulsa
    await irALinea(70);
    const nEnf = (await registro()).length;
    a = await puntoLinea(72, 80);
    await p.mouse.click(a.x, a.y);
    await p.waitForTimeout(100);
    s = await estado();
    comprobar(s.from === s.to && (await registro()).length === nEnf, 'con el foco ya en el editor, un clic sigue igual y no va al registro');

    // ------------------------------------------------ texto movido arrastrándolo: al registro, con cuántos caracteres
    await p.evaluate((a2) => {
      const v = window.CM.EditorView.findFromDOM(document.querySelector(`${a2} .cm-editor`));
      const t = v.state.doc.toString();
      const i = t.indexOf('FINAL.');
      v.dispatch({ changes: [{ from: i, to: i + 6 }, { from: 10, insert: 'FINAL.' }], userEvent: 'move.drop' });
    }, A);
    await p.waitForTimeout(50);
    comprobar((await registro()).some((l) => l === '3.A.98: texto movido arrastrándolo con el ratón (6 caracteres)'), 'mover texto arrastrándolo: al registro');

    comprobar((await p.evaluate(() => window.__disco.preguntas)) === 0, 'al Mac no se le pregunta por el botón');

    // ------------------------------------------------ el registro, nunca con texto del tema
    const todo = await registro();
    comprobar(todo.every((l) => !/PÁRRAFO|NOTA-|relleno|FINAL/.test(l)), `el registro no lleva texto del tema: ${JSON.stringify(todo)}`);
    fs.writeFileSync(path.join(salida, 'registro.txt'), `${todo.join('\n')}\n`);
    await p.screenshot({ path: path.join(salida, 'final.png') });
    void lineaDeLaVista;
  } catch (err) {
    fallos.push(`error: ${err && err.stack ? err.stack.split('\n').slice(0, 3).join(' | ') : err}`);
  }
  await navegador.close();
  servidor.close();
  for (const e of errores) fallos.push(`la página: ${e}`);
  console.log(`motor: ${motor}`);
  if (fallos.length) { console.log(`FALLA (${fallos.length}):\n- ${fallos.join('\n- ')}`); process.exit(1); }
  console.log('Todo bien.');
})();
