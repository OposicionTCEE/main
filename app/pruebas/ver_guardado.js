// Prueba del guardado del Editor (0.56, E1; main/APP.md §8) con la envoltura imitada: un disco de mentira con las órdenes del
// puente (temaAbrir, temaGuardar, temaCerrar, editorAnotar) y lo que hace la envoltura cuando otro programa (Claude Code)
// cambia el fichero (PantallaEditor.evento). Con un tema inventado en una carpeta temporal (nunca el temario): guarda solo al
// dejar de escribir, junta lo de fuera sin perder lo escrito ni mover el cursor (en «LaTeX» y en «Limpio» con un bloque
// abierto), ⌘Z no deshace lo del agente, la lista de choques («Usar la del agente» y «Descartar»), ⌘S, el fichero que
// desaparece y vuelve, guardarTodo (lo que pide la app al salir) y el registro sin texto del tema.
// Uso: node main/app/pruebas/ver_guardado.js [carpeta de salida]   (Chromium si no hay WebKit)
'use strict';
const path = require('path');
const fs = require('fs');
const os = require('os');
const { crear } = require('./servidor');

const TEMA = `\\documentclass{article}
\\title{Tema de prueba del guardado}
\\begin{document}
\\section{Introducción}
PÁRRAFO UNO con palabra-objetivo en medio y más texto para leer.

PÁRRAFO DOS con otra palabra-segunda que el agente cambiará.

\\section{Desarrollo}
PÁRRAFO TRES del desarrollo, largo, con su contenido.

PÁRRAFO CUATRO para la prueba de Limpio.

\\section{Conclusión}
PÁRRAFO CINCO final.
\\end{document}
`;

// la envoltura imitada: el disco de mentira y las órdenes del puente, como TemasEditor en TCEE.swift
const imitarEnvoltura = () => {
  const D = { t: null, h: 'h0', n: 0, ruta: null, ops: [], log: [], guardados: 0 };
  window.__disco = D;
  window.webkit = { messageHandlers: { tcee: { postMessage(m) {
    D.ops.push(m.op);
    const contestar = (r) => setTimeout(() => window.Nativo.respuesta({ ...r, id: m.id }), 5);
    switch (m.op) {
      case 'temaAbrir':
        D.ruta = m.ruta;
        fetch(`/datos/${m.ruta}`, { cache: 'no-store' }).then((r) => r.text()).then((t) => {
          if (D.t == null) D.t = t;
          contestar({ ok: true, texto: D.t, huella: D.h, completo: true });
        });
        break;
      case 'temaGuardar': {
        if (D.falta) { contestar({ ok: false, codigo: 'falta', error: 'El fichero del tema ya no está.' }); break; }
        const ap = D.t, hap = D.h;
        D.t = m.texto;
        D.h = `h${++D.n}`;
        D.guardados++;
        contestar({ ok: true, escrito: true, cambiado: hap !== m.esperado, huella: D.h, apartado: hap !== m.esperado ? ap : undefined, huellaApartado: hap, metodo: 'intercambio' });
        break;
      }
      case 'temaCerrar': contestar({ ok: true }); break;
      case 'editorAnotar': D.log.push(m.texto); contestar({ ok: true }); break;
      default: contestar({ ok: false, codigo: 'op', error: `La app no sabe hacer «${m.op}».` });
    }
  } } } };
  // otro programa cambia el fichero: el disco cambia y la envoltura avisa a la página
  window.__deFuera = (cambiar) => {
    D.t = cambiar(D.t);
    D.h = `h${++D.n}`;
    window.PantallaEditor.evento({ tipo: 'cambio', ruta: D.ruta, texto: D.t, huella: D.h });
  };
};

(async () => {
  const salida = process.argv[2] || '/tmp/app-guardado';
  fs.mkdirSync(salida, { recursive: true });
  // una carpeta TCEE de prueba: main (este repositorio) y un temario con un solo tema inventado
  const raiz = fs.mkdtempSync(path.join(os.tmpdir(), 'tcee-guardado-'));
  fs.symlinkSync(path.resolve(__dirname, '..', '..'), path.join(raiz, 'main'));
  for (const [e, p] of [['3', 'A'], ['3', 'B'], ['4', 'A'], ['4', 'B']]) fs.mkdirSync(path.join(raiz, `temario/Ejercicio-${e}/Parte-${p}`), { recursive: true });
  fs.mkdirSync(path.join(raiz, 'temario/Ejercicio-3/Parte-A/3.A.99'));
  fs.writeFileSync(path.join(raiz, 'temario/Ejercicio-3/Parte-A/3.A.99/main.tex'), TEMA);

  const pw = require('playwright');
  let navegador;
  try { navegador = await pw.webkit.launch(); } catch { navegador = await pw.chromium.launch(); }
  const servidor = crear(raiz).listen(0);
  const base = `http://localhost:${servidor.address().port}/app/index.html`;
  const errores = [];
  const fallos = [];
  const comprobar = (cond, texto) => { if (!cond) fallos.push(texto); };
  const A = '.ed.activa';

  const ctx = await navegador.newContext({ viewport: { width: 1360, height: 860 }, deviceScaleFactor: 1, reducedMotion: 'reduce' });
  await ctx.addInitScript(() => { try { localStorage.setItem('tcee.menuOculto', 'true'); } catch { /* sin almacenamiento */ } });
  await ctx.addInitScript(imitarEnvoltura);
  const p = await ctx.newPage();
  p.on('console', (m) => { if (m.type() === 'error') errores.push(m.text()); });
  p.on('pageerror', (e) => errores.push(e.message));
  p.on('response', (r) => { if (r.status() >= 400) errores.push(`${r.status()} ${decodeURIComponent(r.url().replace(/^.*\/(datos|lista)\//, ''))}`); });

  const disco = () => p.evaluate(() => window.__disco.t);
  const estadoTexto = () => p.evaluate((a) => (document.querySelector(`${a} .ed-estado`) || {}).textContent || '', A);
  const textoCM = () => p.evaluate((a) => window.CM.EditorView.findFromDOM(document.querySelector(`${a} .cm-editor`)).state.doc.toString(), A);
  /** El cursor de «LaTeX» justo detrás (o encima, con largo) de un texto */
  const ponerCursor = (buscar, encima) => p.evaluate(([a, b, s]) => {
    const v = window.CM.EditorView.findFromDOM(document.querySelector(`${a} .cm-editor`));
    const i = v.state.doc.toString().indexOf(b);
    v.focus();
    v.dispatch({ selection: s ? { anchor: i, head: i + b.length } : { anchor: i + b.length } });
    return i;
  }, [A, buscar, !!encima]);
  const cursor = () => p.evaluate((a) => window.CM.EditorView.findFromDOM(document.querySelector(`${a} .cm-editor`)).state.selection.main.head, A);
  const esperarGuardado = async () => {
    await p.waitForFunction((a) => /^Guardado/.test(((document.querySelector(`${a} .ed-estado`) || {}).textContent || '').trim()), A, { timeout: 8000 }).catch(() => {});
  };

  try {
    await p.goto(`${base}#editor?tema=3.A.99`);
    await p.waitForSelector(`${A} .ed-hoja .ed-bloque`, { timeout: 30000, state: 'attached' });
    await p.waitForTimeout(300);
    const ops0 = await p.evaluate(() => window.__disco.ops.slice());
    const ruta = await p.evaluate(() => window.__disco.ruta);
    comprobar(ops0.includes('temaAbrir') && ruta === 'temario/Ejercicio-3/Parte-A/3.A.99/main.tex', `al abrir, temaAbrir con la ruta del main.tex: ${ruta}`);
    comprobar(/Guardado/.test(await estadoTexto()), `recién abierto, «Guardado»: «${await estadoTexto()}»`);

    // ------------------------------------------------ «LaTeX»: se guarda solo al dejar de escribir
    await p.keyboard.press('Meta+2');
    await p.waitForSelector(`${A} .cm-editor .cm-line`, { timeout: 15000 });
    await ponerCursor('con su contenido.');
    await p.keyboard.type(' Escrito por mí.');
    comprobar(/Sin guardar/.test(await estadoTexto()), `al escribir, «Sin guardar»: «${await estadoTexto()}»`);
    const antesDePausa = await p.evaluate(() => window.__disco.guardados);
    await p.waitForTimeout(700);
    comprobar((await p.evaluate(() => window.__disco.guardados)) === antesDePausa, 'no se guarda mientras no pasan 1,5 s sin escribir');
    await esperarGuardado();
    comprobar((await disco()).includes('contenido. Escrito por mí.'), 'a los 1,5 s de dejar de escribir, lo escrito está en el disco');
    await p.screenshot({ path: path.join(salida, 'guardado.png') });

    // ------------------------------------------------ lo de fuera mientras escribes: entra sin perder lo tuyo ni mover el cursor
    await p.keyboard.type(' Sigo');
    const c1 = await cursor();
    await p.evaluate(() => window.__deFuera((t) => t.replace('palabra-segunda', 'palabra-del-agente-con-algo-más')));
    const c2 = await cursor();
    await p.keyboard.type(' escribiendo.');
    const t1 = await textoCM();
    comprobar(t1.includes('Escrito por mí. Sigo escribiendo.') && t1.includes('palabra-del-agente-con-algo-más'),
      'lo del agente (otro párrafo, antes del cursor) entra y lo tuyo sigue entero, escrito de seguido');
    comprobar(c2 === c1 + 'palabra-del-agente-con-algo-más'.length - 'palabra-segunda'.length,
      `el cursor sigue detrás de lo que escribías (se corre lo que crece el texto de antes): ${c1} → ${c2}`);
    await esperarGuardado();
    const d1 = await disco();
    comprobar(d1.includes('Sigo escribiendo.') && d1.includes('palabra-del-agente-con-algo-más'), 'y se guarda lo de los dos');

    // ------------------------------------------------ ⌘Z deshace lo tuyo, no lo del agente
    await p.evaluate((a) => { const v = window.CM.EditorView.findFromDOM(document.querySelector(`${a} .cm-editor`)); for (let k = 0; k < 12; k++) window.CM.undo(v); }, A);
    const t2 = await textoCM();
    comprobar(!t2.includes('Escrito por mí') && t2.includes('palabra-del-agente-con-algo-más'), '⌘Z deshace lo escrito por ti y deja lo del agente');
    await esperarGuardado();
    const d2 = await disco();
    comprobar(!d2.includes('Escrito por mí') && d2.includes('palabra-del-agente-con-algo-más'), 'lo deshecho también se guarda');

    // ------------------------------------------------ un choque: gana lo tuyo; «Usar la del agente»
    await ponerCursor('palabra-objetivo', true);
    await p.keyboard.type('palabra-mía');
    await p.evaluate(() => window.__deFuera((t) => t.replace('palabra-objetivo', 'palabra-suya')));
    const t3 = await textoCM();
    comprobar(t3.includes('palabra-mía') && !t3.includes('palabra-suya'), 'en un choque se queda lo tuyo en el texto');
    await p.waitForTimeout(4500);   // el aviso del choque se va y queda el botón
    const boton = await p.$(`${A} .ed-choques-boton`);
    comprobar(!!boton && /1 choque/.test(await boton.textContent()), 'aparece «1 choque» junto al estado');
    if (boton) {
      await boton.click();
      await p.waitForSelector(`${A} .ed-choques .ed-ch`, { timeout: 3000 }).catch(() => {});
      const lista = await p.evaluate((a) => [...document.querySelectorAll(`${a} .ed-choques .ed-ch`)].map((x) => x.textContent), A);
      comprobar(lista.length === 1 && lista[0].includes('palabra-suya') && lista[0].includes('palabra-mía'), `la lista de choques enseña lo tuyo y lo del agente: ${JSON.stringify(lista)}`);
      await p.screenshot({ path: path.join(salida, 'guardado-choques.png') });
      await p.click(`${A} .ed-choques [data-ch-usar]`);
      const t4 = await textoCM();
      comprobar(t4.includes('palabra-suya') && !t4.includes('palabra-mía'), '«Usar la del agente» pone lo suyo');
      comprobar(!(await p.$(`${A} .ed-choques`)) && !(await p.$(`${A} .ed-choques-boton`)), 'sin choques, la lista se cierra y el botón se va');
      await esperarGuardado();
      comprobar((await disco()).includes('palabra-suya'), 'y se guarda');
    }
    // otro choque: «Descartar» deja lo tuyo
    await ponerCursor('CINCO', true);
    await p.keyboard.type('5-mío');
    await p.evaluate(() => window.__deFuera((t) => t.replace('CINCO', '5-suyo')));
    await p.waitForTimeout(4500);
    if (await p.$(`${A} .ed-choques-boton`)) {
      await p.click(`${A} .ed-choques-boton`);
      await p.waitForSelector(`${A} .ed-choques [data-ch-descartar]`, { timeout: 3000 }).catch(() => {});
      await p.click(`${A} .ed-choques [data-ch-descartar]`);
    } else comprobar(false, 'el segundo choque no ha salido');
    const t5 = await textoCM();
    comprobar(t5.includes('5-mío') && !t5.includes('5-suyo') && !(await p.$(`${A} .ed-choques-boton`)), '«Descartar» deja lo tuyo y quita el choque');
    await esperarGuardado();

    // ------------------------------------------------ ⌘S guarda en el acto
    await ponerCursor('para leer.');
    await p.keyboard.type(' Con ⌘S.');
    await p.keyboard.press('Meta+s');
    await p.waitForTimeout(250);
    comprobar((await disco()).includes('leer. Con ⌘S.'), '⌘S guarda sin esperar a los 1,5 s');

    // ------------------------------------------------ «Limpio» con un bloque abierto: lo de fuera no lo cierra
    await p.keyboard.press('Meta+1');
    await p.waitForTimeout(300);
    const bloque = await p.evaluateHandle((a) => [...document.querySelectorAll(`${a} .ed-hoja .ed-bloque`)].find((b) => /PÁRRAFO CUATRO/.test(b.textContent)), A);
    await bloque.asElement().click();
    await p.waitForSelector(`${A} .ed-hoja textarea`, { timeout: 3000 });
    await p.evaluate((a) => { const ta = document.querySelector(`${a} .ed-hoja textarea`); ta.focus(); ta.setSelectionRange(ta.value.length, ta.value.length); }, A);
    await p.keyboard.type(' Escrito en Limpio.');
    await p.evaluate(() => window.__deFuera((t) => t.replace('PÁRRAFO UNO', 'PÁRRAFO 1')));
    const limpio = await p.evaluate((a) => {
      const ta = document.querySelector(`${a} .ed-hoja textarea`);
      return { abierto: !!ta, valor: ta ? ta.value : '', foco: document.activeElement === ta, hoja: document.querySelector(`${a} .ed-hoja`).textContent.includes('PÁRRAFO 1') };
    }, A);
    comprobar(limpio.abierto && limpio.foco && limpio.valor.endsWith('Escrito en Limpio.') && limpio.hoja,
      `en «Limpio», lo de fuera entra en la hoja y el bloque que escribes sigue abierto, con el foco: ${JSON.stringify(limpio)}`);
    await p.keyboard.type(' Más.');
    const valor = await p.evaluate((a) => (document.querySelector(`${a} .ed-hoja textarea`) || {}).value || '', A);
    comprobar(valor.endsWith('Escrito en Limpio. Más.'), 'y se sigue escribiendo en el mismo sitio');
    await esperarGuardado();
    const d3 = await disco();
    comprobar(d3.includes('PÁRRAFO 1') && d3.includes('Escrito en Limpio. Más.'), 'se guarda también lo del bloque abierto, sin cerrarlo');
    // lo de fuera dentro del mismo bloque que escribes: se vuelve a abrir con lo junto y el cursor en su sitio
    await p.evaluate(() => window.__deFuera((t) => t.replace('PÁRRAFO CUATRO', 'PÁRRAFO CUATRO (cambiado fuera)')));
    await p.keyboard.type(' Final.');
    const valor2 = await p.evaluate((a) => (document.querySelector(`${a} .ed-hoja textarea`) || {}).value || '', A);
    comprobar(valor2.includes('(cambiado fuera)') && valor2.endsWith('Más. Final.'), `lo de fuera en el bloque abierto entra y el cursor sigue al final: ${JSON.stringify(valor2.slice(-60))}`);
    await p.keyboard.press('Escape');
    await esperarGuardado();
    comprobar((await disco()).includes('(cambiado fuera) para la prueba de Limpio. Escrito en Limpio. Más. Final.'), 'y se guarda todo junto');

    // ------------------------------------------------ el fichero desaparece: deja de guardar y avisa; si vuelve, sigue
    await p.keyboard.press('Meta+2');
    await p.waitForSelector(`${A} .cm-editor .cm-line`, { timeout: 15000 });
    await p.evaluate(() => { window.__disco.falta = true; window.PantallaEditor.evento({ tipo: 'falta', ruta: window.__disco.ruta }); });
    await p.waitForTimeout(100);
    comprobar(/ya no está/.test(await estadoTexto()) && !!(await p.$(`${A} .ed-copiar`)), `si el fichero ya no está, lo dice y ofrece copiar el texto: «${await estadoTexto()}»`);
    const g0 = await p.evaluate(() => window.__disco.guardados);
    await ponerCursor('PÁRRAFO CINCO'.replace('CINCO', '5-mío'));
    await p.keyboard.type(' Tras faltar.');
    await p.waitForTimeout(2000);
    comprobar((await p.evaluate(() => window.__disco.guardados)) === g0 && (await textoCM()).includes('Tras faltar.'), 'mientras falta, no guarda y lo escrito sigue en el Editor');
    await p.evaluate(() => { window.__disco.falta = false; window.__deFuera((t) => t); });
    await esperarGuardado();
    comprobar((await disco()).includes('5-mío Tras faltar.'), 'cuando vuelve, junta y guarda lo escrito');

    // ------------------------------------------------ guardarTodo (lo que pide la app al salir o recargar)
    await p.keyboard.type(' Al salir.');
    const todo = await p.evaluate(() => window.PantallaEditor.guardarTodo());
    comprobar(todo === true && (await disco()).includes('Al salir.'), 'guardarTodo guarda lo pendiente y dice que está todo guardado');

    // ------------------------------------------------ el registro: solo cuentas
    const log = await p.evaluate(() => window.__disco.log.slice());
    comprobar(log.length > 0 && !log.some((l) => /PÁRRAFO|palabra|Escrito|Limpio\.|faltar/.test(l)), `el registro no lleva texto del tema: ${JSON.stringify(log.slice(0, 4))}`);
    console.log(`Guardados en el disco de mentira: ${await p.evaluate(() => window.__disco.guardados)}; líneas de registro: ${log.length}`);
  } catch (err) {
    fallos.push(`la prueba se ha parado: ${err.message}`);
  }

  await navegador.close();
  servidor.close();
  fs.rmSync(raiz, { recursive: true, force: true });
  const errs = errores.filter((x) => !/favicon/.test(x));
  if (errs.length) console.log(`Errores de la página:\n  ${errs.join('\n  ')}`);
  if (fallos.length) console.log(`FALLOS:\n  ${fallos.join('\n  ')}`);
  console.log(fallos.length || errs.length ? 'Guardado del Editor: hay fallos' : 'Guardado del Editor: todo bien');
  process.exit(fallos.length || errs.length ? 1 : 0);
})();
