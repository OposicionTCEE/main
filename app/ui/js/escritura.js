// Ayudas de escritura del editor (main/ESCRITURA.md; en la app, main/APP.md §8), las mismas que en VS Code: ⌘B, ⌘I y ⌃H envuelven,
// salen del grupo o quitan la orden; ⌘⌥U pasa a mayúsculas sin tocar órdenes ni fórmulas; el $ automático; \color → \textcolor{}{}
// con la paleta de config/colores.json, y ⌃C para rodear de color; \highlight → \hl{}; \lnum y \la + Intro, e Intro dentro de una
// lista; \cita con Tab por Autor, Año y Obra; y la hoja de atajos (⌘⌥K). Las reglas de texto son las del panel
// (main/extension/escritura.js, cargado tal cual); aquí va lo que en VS Code ponían el editor y sus sugerencias, para los dos sitios
// donde se escribe: el modo LaTeX (CodeMirror: Escritura.codemirror) y el LaTeX de un bloque en «Limpio» (Escritura.textarea).
// ⌃H, ⌃C y ⌘⌥U son atajos de la app (comandos.js: se cambian en Ajustes › General › Atajos de teclado) y llegan por ejecutar();
// ⌘B y ⌘I no son atajos (decisión del usuario, 7/12/2026): siguen aquí, fijos.
'use strict';
window.Escritura = (() => {
  let E = null;          // main/extension/escritura.js
  let PALETA = [];       // main/config/colores.json: [{color, hex, significado, orden?}]
  // 0.58.3: las notas para el agente, \agente{…} (main/extension/notasClaude.js, que carga latexhtml.js)
  const notasClaude = () => (window.LatexHTML && window.LatexHTML.notasClaude ? window.LatexHTML.notasClaude() : null);
  const listo = (async () => {
    try { E = await window.Modulos.cargar('main/extension/escritura.js', { fs: {}, path: {} }); } catch (err) { console.error(err); }
    if (window.LatexHTML && window.LatexHTML.cargarNotasClaude) await window.LatexHTML.cargarNotasClaude();
    const c = await window.Datos.json('main/config/colores.json');
    PALETA = (c && c.colores) || [];
  })();

  const esc = (s) => String(s).replace(/[&<>"]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]));
  const esColor = (c) => PALETA.some((p) => p.color === c) || !!(E && E.XCOLOR[c]);
  const SANGRIA = '    ';

  // ------------------------------------------------------------------ lo que hace cada tecla, sobre el texto
  // Devuelven {cambios: [{desde, hasta, texto}] (sobre el texto de antes, en orden y sin solaparse), sel: [a, b]} (sobre el de
  // después), {sel} si solo se mueve el cursor, {aviso} si no se hace nada pero hay que decir por qué, o null: la tecla hace lo de
  // siempre. {paleta: true}: después, la lista de colores; {cita: true}: se ha escrito una cita (Tab pasa por sus datos);
  // {salida: true}: Tab saldrá detrás de la } del \textcolor o \hl recién escrito (o de la nota para el agente en que se convierte).
  const cambio = (desde, hasta, texto, a, b = a) => ({ cambios: [{ desde, hasta, texto }], sel: [a, b] });
  const CORTA = 'La selección corta un grupo { } por la mitad: no se cambia.';

  function lineaDe(t, pos) {
    const a = pos > 0 ? t.lastIndexOf('\n', pos - 1) + 1 : 0;
    const b = t.indexOf('\n', pos);
    return [a, b < 0 ? t.length : b];
  }

  /** ⌘B, ⌘I y ⌃H (ESCRITURA.md, «⌘B, ⌘I y ⌃H»), como envolver() de extension.js con un cursor */
  function envolver(t, ini, fin, macro) {
    if (!E) return null;
    const sel = t.slice(ini, fin);
    const pre = `\\${macro}{`;
    // la selección es la orden entera: se quita
    if (sel.startsWith(pre) && sel.endsWith('}') && E.cierre(sel, pre.length - 1) === sel.length - 1) {
      const dentro = sel.slice(pre.length, -1);
      return cambio(ini, fin, dentro, ini, ini + dentro.length);
    }
    const g = E.grupoQueRodea(t, ini, fin, macro);
    if (g) {
      if (ini === fin) {
        if (!t.slice(g.abre + 1, g.cierra).trim()) return cambio(g.inicio, g.cierra + 1, '', g.inicio);   // \textbf{} vacío: fuera
        return { sel: [g.cierra + 1, g.cierra + 1] };   // sale detrás de la }
      }
      const contenido = t.slice(g.abre + 1, g.cierra);
      if (!t.slice(g.abre + 1, ini).trim() && !t.slice(fin, g.cierra).trim()) {
        return cambio(g.inicio, g.cierra + 1, contenido, g.inicio + (ini - g.abre - 1), g.inicio + (fin - g.abre - 1));
      }
      if (!E.equilibrado(sel)) return { aviso: CORTA };
      const A = t.slice(g.abre + 1, ini);
      const B = t.slice(fin, g.cierra);
      const pa = A.trim() ? `${pre}${A}}` : A;
      const pb = B.trim() ? `${pre}${B}}` : B;
      return cambio(g.inicio, g.cierra + 1, pa + sel + pb, g.inicio + pa.length, g.inicio + pa.length + sel.length);
    }
    if (!E.equilibrado(sel)) return { aviso: CORTA };
    // fuera de la orden: se envuelve, con el cursor detrás de lo envuelto (como el fragmento de VS Code)
    return cambio(ini, fin, `${pre}${sel}}`, ini + pre.length + sel.length);
  }

  const LETRA = /[\p{L}\p{N}_]/u;
  /** ⌘⌥U: mayúsculas de la selección o de la palabra del cursor */
  function mayusculas(t, ini, fin) {
    if (!E) return null;
    let a = ini;
    let b = fin;
    if (a === b) {
      while (a > 0 && LETRA.test(t[a - 1])) a--;
      while (b < t.length && LETRA.test(t[b])) b++;
      if (a === b || t[a - 1] === '\\') return { sel: [ini, fin] };   // nada que cambiar, o es el nombre de una orden
    }
    const s = t.slice(a, b);
    const m = E.mayusculas(s);
    if (m === s) return { sel: [ini, fin] };
    return ini === fin ? cambio(a, b, m, ini) : cambio(a, b, m, a, a + m.length);
  }

  /** $: par con el cursor en medio, uno solo, pasar por encima del de cierre, o envolver la selección */
  function dolar(t, ini, fin) {
    if (!E) return null;
    if (ini !== fin) {
      const s = t.slice(ini, fin);
      return cambio(ini, fin, `$${s}$`, ini + 1, ini + 1 + s.length);
    }
    const que = E.dolar(t[ini - 1] || '', t[ini] || '');
    if (que === 'saltar') return { sel: [ini + 1, ini + 1] };
    if (que === 'uno') return cambio(ini, ini, '$', ini + 1);
    return cambio(ini, ini, '$$', ini + 1);
  }

  /** Intro dentro de una lista: otro \item con la misma sangría; en un \item vacío, se quita y se sale debajo del \end{…} */
  function intro(t, ini, fin) {
    if (!E || ini !== fin) return null;
    const l = E.enLista(t, ini);
    if (!l) return null;
    const [a, b] = lineaDe(t, ini);
    if (t.slice(a, b).trim() === '\\item') {
      const finEnt = E.finDeEntorno(t, l.inicio, l.nombre);
      if (finEnt < 0 || finEnt < b) return null;
      const hasta = Math.min(b + 1, t.length);
      const nuevo = finEnt - (hasta - a) + 1;
      return { cambios: [{ desde: a, hasta, texto: '' }, { desde: finEnt, hasta: finEnt, texto: '\n' }], sel: [nuevo, nuevo] };
    }
    let sangria = null;
    let x = a;
    for (let n = 0; n < 3000; n++) {
      const [x0, y0] = lineaDe(t, x);
      const linea = t.slice(x0, y0);
      if (/^\s*\\item\b/.test(linea)) { sangria = linea.match(/^[ \t]*/)[0]; break; }
      if (x0 === 0 || x0 <= l.inicio) break;
      x = x0 - 1;   // la línea de arriba
    }
    if (sangria == null) sangria = t.slice(a, b).match(/^[ \t]*/)[0];
    const ins = `\n${sangria}\\item `;
    return cambio(ini, ini, ins, ini + ins.length);
  }

  /** ⌃C: \textcolor{|}{selección}, con la lista de colores */
  function colorear(t, ini, fin) {
    const s = t.slice(ini, fin);
    if (s && E && !E.equilibrado(s)) return { aviso: CORTA };
    return { ...cambio(ini, fin, `\\textcolor{}{${s}}`, ini + 11), paleta: true, salida: !s };
  }

  /** Con un color válido escrito en \textcolor{…}: dónde va el cursor (al texto, o detrás si ya está escrito), o null */
  function saltoColor(t, pos) {
    if (!E) return null;
    const m = t.slice(Math.max(0, pos - 40), pos).match(/\\textcolor\{([A-Za-z]+)$/);
    if (!m || !esColor(m[1]) || t.slice(pos, pos + 2) !== '}{') return null;
    const abre = pos + 1;
    const c = E.cierre(t, abre);
    return c > abre + 1 ? c + 1 : pos + 2;
  }

  const PLANTILLAS = [
    { id: 'color', etiqueta: '\\color', detalle: '\\textcolor{color}{texto}', vale: (w) => w.length >= 3 && 'color'.startsWith(w) },
    { id: 'hl', etiqueta: '\\highlight', get detalle() { const k = window.Comandos ? window.Comandos.tecla('escritura.resaltado') : ''; return `\\hl{texto}, resaltado amarillo${k ? ` (${k})` : ''}`; }, vale: (w) => (w.length >= 3 && 'highlight'.startsWith(w)) || w === 'hl' },
    { id: 'lnum', etiqueta: '\\lnum', detalle: 'lista numerada: 1. 2. 3.', vale: (w) => w.length >= 2 && 'lnum'.startsWith(w) },
    { id: 'la', etiqueta: '\\la', detalle: 'lista alfabética: a) b) c)', vale: (w) => w === 'la' },
    { id: 'cita', etiqueta: '\\cita', detalle: 'cita textual (Tab: Autor, Año, Obra)', vale: (w) => w.length >= 2 && 'cita'.startsWith(w) },
    // 0.57.6: como en VS Code; en el modo LaTeX, el cursor salta a su texto en el margen (el usuario, 23/12/2026, 10:47)
    { id: 'footnote', etiqueta: '\\footnote', detalle: 'nota al pie: se escribe en el margen', vale: (w) => w.length >= 2 && 'footnote'.startsWith(w) },
  ];

  /** Lo que se sugiere al escribir: {desde, hasta, tipo: 'color' | 'orden', items: [{id, etiqueta, detalle, hex?}]} o null */
  function sugerencias(t, pos) {
    const antes = t.slice(Math.max(0, pos - 60), pos);
    const mc = antes.match(/\\textcolor\{([A-Za-z]*)$/);
    if (mc) {
      const w = mc[1].toLowerCase();
      const items = PALETA.filter((c) => c.color.startsWith(w)).map((c) => ({ id: c.color, etiqueta: c.color, detalle: c.significado, hex: c.hex }));
      return items.length ? { desde: pos - mc[1].length, hasta: pos, tipo: 'color', items } : null;
    }
    const m = antes.match(/\\([A-Za-z]*)$/);
    if (!m || (m.index > 0 && antes[m.index - 1] === '\\')) return null;   // «\\» es un salto de línea, no una orden
    const w = m[1].toLowerCase();
    const items = PLANTILLAS.filter((p) => p.vale(w)).map(({ id, etiqueta, detalle }) => ({ id, etiqueta, detalle }));
    return items.length ? { desde: pos - m[0].length, hasta: pos, tipo: 'orden', items } : null;
  }

  /** Lo que escribe cada sugerencia de orden (los fragmentos del panel, con la sangría de la línea) */
  function plantilla(t, desde, hasta, id) {
    const [a] = lineaDe(t, desde);
    const base = t.slice(a, desde).match(/^[ \t]*/)[0];
    if (id === 'color') return { ...cambio(desde, hasta, '\\textcolor{}{}', desde + 11), paleta: true, salida: true };
    if (id === 'hl') return { ...cambio(desde, hasta, '\\hl{}', desde + 4), salida: true };
    if (id === 'lnum' || id === 'la') {
      const abre = `\\begin{${id}}\n${base}${SANGRIA}\\item `;
      return cambio(desde, hasta, `${abre}\n${base}\\end{${id}}`, desde + abre.length);
    }
    if (id === 'cita') {
      const abre = `\\begin{cita}[Autor][Año][Obra]\n${base}${SANGRIA}`;
      return { ...cambio(desde, hasta, `${abre}\n${base}\\end{cita}`, desde + abre.length), cita: true };
    }
    if (id === 'footnote') {
      // en varias líneas, como las demás (NOTAS.md: \footnote{% ⏎ contenido ⏎ }), con el cursor en el renglón del contenido
      const abre = `\\footnote{%\n${base}${SANGRIA}`;
      return { ...cambio(desde, hasta, `${abre}\n${base}}`, desde + abre.length), nota: true };
    }
    return null;
  }

  /**
   * 0.58.3: un \textcolor{color}{…} recién completado (en p acaba el nombre del color, con «}{» detrás) cuyo color lleva «orden»
   * en config/colores.json (hoy, magenta: \agente) no se queda así: pasa a ser una nota para el agente, \agente{…} alrededor de
   * lo de dentro (sin nada, \agente{} con el cursor dentro), con deTextcolor de notasClaude.js (ESCRITURA.md, «Notas para el
   * agente»). Devuelve la edición sobre t, {desde, hasta, texto, cursor}, o null (los demás colores, como siempre)
   */
  function aNota(t, p) {
    const N = notasClaude();
    if (!N) return null;
    const m = t.slice(Math.max(0, p - 40), p).match(/\\textcolor\{([A-Za-z]+)$/);
    if (!m || t.slice(p, p + 2) !== '}{') return null;
    const c = PALETA.find((x) => x.color === m[1]);
    if (!c || !c.orden) return null;
    return N.deTextcolor(t, p - m[0].length);
  }

  /** Elegir un color de la lista: se escribe y, si es válido, el cursor salta al texto. Con magenta (0.58.3), la nota para el
   *  agente, en un solo cambio desde el texto de antes (un solo ⌘Z la deshace) */
  function elegirColor(t, desde, hasta, color) {
    const t2 = t.slice(0, desde) + color + t.slice(hasta);
    const p = desde + color.length;
    const r = aNota(t2, p);
    if (r) {
      const N = notasClaude();
      const d = N.diferencia(t, N.aplicar(t2, r));
      return cambio(d.desde, d.hasta, d.texto, r.cursor);
    }
    const s = saltoColor(t2, p);
    return cambio(desde, hasta, color, s == null ? p : s);
  }

  /**
   * 0.58.3: tras escribir, pegar o soltar algo en el LaTeX de un bloque de «Limpio» (de antes a ahora), los % sueltos que han
   * quedado dentro de una nota para el agente pasan a \% (dentro de una nota, un % se comería el resto del renglón y la } que la
   * cierra: escaparPorcentajes de notasClaude.js; en el modo LaTeX, latexcm.js). La edición sobre ahora, {desde, hasta, texto,
   * cursor}, o null
   */
  function porcentajes(antes, ahora) {
    const N = notasClaude();
    if (!N || ahora.indexOf('%') < 0 || ahora.indexOf('\\agente') < 0) return null;
    const d = N.diferencia(antes, ahora);
    if (d.texto.indexOf('%') < 0) return null;
    return N.escaparPorcentajes(ahora, d.desde, d.desde + d.texto.length);
  }

  /** La cita que rodea la posición: {inicio, campos: [[a, b] × 3], cuerpo: [a, b], fin} o null */
  function bloqueCita(t, pos) {
    const k = t.lastIndexOf('\\begin{cita}', pos);
    if (k < 0) return null;
    const fin = t.indexOf('\\end{cita}', k);
    if (fin < 0 || pos > fin + 10) return null;
    let i = k + 12;
    const campos = [];
    for (let n = 0; n < 3 && t[i] === '['; n++) {
      const j = t.indexOf(']', i);
      if (j < 0 || j > fin) break;
      campos.push([i + 1, j]);
      i = j + 1;
    }
    const salto = t.indexOf('\n', i);
    let c0 = salto < 0 || salto > fin ? i : salto + 1;
    while (c0 < fin && (t[c0] === ' ' || t[c0] === '\t')) c0++;
    let c1 = t.lastIndexOf('\n', fin - 1);
    if (c1 < c0) c1 = c0;
    return { inicio: k, campos, cuerpo: [c0, c1], fin: fin + 10 };
  }

  /** Tab tras \color, \highlight o ⌃C (como el $0 de esos fragmentos en VS Code): detrás de la } del \textcolor{…}{…}, \hl{…} o,
   *  desde la 0.58.3, \agente{…} (magenta) más interior que rodea la posición, o null */
  function salidaGrupo(t, pos) {
    if (!E) return null;
    const desde = Math.max(0, pos - 3000);
    const rx = /\\(?:textcolor\{[A-Za-z]*\}|hl|agente)\s*\{/g;
    const trozo = t.slice(desde, pos);
    let m;
    let mejor = null;
    while ((m = rx.exec(trozo))) {
      const c = E.cierre(t, desde + m.index + m[0].length - 1);
      if (c >= pos) mejor = c + 1;
    }
    return mejor;
  }

  /** Tab (o ⇧Tab) en una cita recién escrita: el texto, Autor, Año, Obra y, al final, detrás de \end{cita} */
  function campoCita(t, ini, fin, atras) {
    const b = bloqueCita(t, ini);
    if (!b || b.campos.length < 3) return null;
    const paradas = [b.cuerpo, ...b.campos, [b.fin, b.fin]];
    let k = paradas.findIndex(([x, y]) => ini >= x && fin <= y);
    if (k < 0) k = 0;
    const s = atras ? Math.max(0, k - 1) : k + 1;
    if (s >= paradas.length) return null;
    return { sel: paradas[s].slice(), ultima: s === paradas.length - 1 };
  }

  const sinSoul = (doc) => {
    const pre = doc.slice(0, Math.max(0, doc.indexOf('\\begin{document}')));
    return !/\\usepackage(\[[^\]]*\])?\{[^}]*\bsoul/.test(pre);
  };

  // ------------------------------------------------------------------ la lista de sugerencias (una para toda la app)
  const lista = (() => {
    let el = null;
    let dueno = null;
    let items = [];
    let k = 0;
    let alElegir = null;
    function crear() {
      el = document.createElement('ul');
      el.className = 'esc-sug';
      el.setAttribute('role', 'listbox');
      el.hidden = true;
      el.addEventListener('mousedown', (ev) => ev.preventDefault());   // el foco se queda en el editor
      el.addEventListener('click', (ev) => {
        const li = ev.target.closest('.esc-sug-item');
        if (li && alElegir) { k = Number(li.dataset.i); alElegir(items[k]); }
      });
      document.body.appendChild(el);
    }
    function mostrar(d, sug, coords, elegir) {
      if (!el) crear();
      dueno = d;
      items = sug.items;
      k = 0;
      alElegir = elegir;
      el.innerHTML = items.map((it, i) => `<li class="esc-sug-item${i === 0 ? ' activo' : ''}" role="option" data-i="${i}" aria-selected="${i === 0}">`
        + `${it.hex ? `<span class="esc-sug-color" style="background:${esc(it.hex)}"></span>` : ''}`
        + `<span class="esc-sug-etiqueta">${esc(it.etiqueta)}</span><span class="esc-sug-detalle">${esc(it.detalle)}</span></li>`).join('');
      el.hidden = false;
      const alto = el.offsetHeight;
      const ancho = el.offsetWidth;
      const abajo = coords.bottom + 4 + alto <= window.innerHeight - 8;
      el.style.top = `${Math.round(abajo ? coords.bottom + 4 : Math.max(8, coords.top - alto - 4))}px`;
      el.style.left = `${Math.round(Math.max(8, Math.min(coords.left - 6, window.innerWidth - ancho - 8)))}px`;
    }
    function ocultar(d) {
      if (!el || (d && d !== dueno)) return;
      el.hidden = true;
      dueno = null;
      items = [];
    }
    const de = (d) => !!el && !el.hidden && dueno === d;
    function mover(n) {
      if (!items.length) return;
      k = (k + n + items.length) % items.length;
      el.querySelectorAll('.esc-sug-item').forEach((li, i) => { li.classList.toggle('activo', i === k); li.setAttribute('aria-selected', String(i === k)); });
      const li = el.querySelector('.esc-sug-item.activo');
      if (li) li.scrollIntoView({ block: 'nearest' });
    }
    const actual = () => items[k];
    return { mostrar, ocultar, de, mover, actual };
  })();

  // ------------------------------------------------------------------ cada sitio donde se escribe
  let ultimo = null;   // el último sitio con el foco (para la hoja de atajos)
  const vivos = new Set();   // todos los sitios donde se escribe (para los atajos: el que tiene el foco ahora mismo)

  /**
   * s: {texto(), sel() → [a, b], aplicar(r), coords(pos) → {left, top, bottom}, foco(), vivo(), avisar(texto), documento()}
   * Devuelve {tecla(nombre) → true si la ha usado, alEscribir(), alMoverse(), alSalir(), alEntrar(), accion(nombre)}
   */
  function controlador(s) {
    const c = { cita: false, salida: false };
    let sug = null;

    function cerrar() { sug = null; lista.ocultar(c); }
    function abrirLista() {
      const t = s.texto();
      const [a, b] = s.sel();
      sug = a === b ? sugerencias(t, a) : null;
      if (!sug) { cerrar(); return; }
      const coords = s.coords(a);
      if (!coords) { cerrar(); return; }
      lista.mostrar(c, sug, coords, elegir);
    }
    function hacer(r) {
      if (!r) return false;
      if (r.aviso) { s.avisar(r.aviso); return true; }
      s.aplicar(r);
      if (r.nota && s.nota) s.nota();   // una nota al pie recién escrita: a su texto (en el margen, si lo hay)
      if (r.cita) c.cita = true;
      if (r.salida) c.salida = true;   // (0.58.3: con magenta, Tab sale de la nota, \agente{…}, en que se convierte el \textcolor)
      if (r.paleta) abrirLista(); else cerrar();
      return true;
    }
    function elegir(it) {
      const item = it || lista.actual();
      if (!sug || !item) return false;
      const t = s.texto();
      const r = sug.tipo === 'color' ? elegirColor(t, sug.desde, sug.hasta, item.id) : plantilla(t, sug.desde, sug.hasta, item.id);
      sug = null;
      lista.ocultar(c);
      return hacer(r) || true;
    }
    function accion(nombre) {
      const t = s.texto();
      const [a, b] = s.sel();
      if (nombre === 'negrita') return hacer(envolver(t, a, b, 'textbf'));
      if (nombre === 'cursiva') return hacer(envolver(t, a, b, 'textit'));
      if (nombre === 'resaltado') {
        const r = envolver(t, a, b, 'hl');
        const hecho = hacer(r);
        if (r && !r.aviso && sinSoul(s.documento())) {
          s.avisar('Este tema no carga el paquete «soul»: el resaltado (\\hl) dará error al compilar. Hay que añadir al preámbulo \\usepackage{soul}\\sethlcolor{yellow} (ESCRITURA.md).');
        }
        return hecho;
      }
      if (nombre === 'mayusculas') return hacer(mayusculas(t, a, b));
      if (nombre === 'color') return hacer(colorear(t, a, b));
      return false;
    }
    function tecla(nombre) {
      const abierta = lista.de(c);
      switch (nombre) {
        case 'abajo': case 'arriba':
          if (!abierta) return false;
          lista.mover(nombre === 'abajo' ? 1 : -1);
          return true;
        case 'intro': {
          if (abierta) return elegir();
          const [a, b] = s.sel();
          return hacer(intro(s.texto(), a, b));
        }
        case 'tab': case 'tabAtras': {
          if (abierta && nombre === 'tab') return elegir();
          if (c.salida && nombre === 'tab') {
            c.salida = false;
            const [a] = s.sel();
            const p = salidaGrupo(s.texto(), a);
            if (p != null) { s.aplicar({ sel: [p, p] }); return true; }
          }
          if (!c.cita) return false;
          const [a, b] = s.sel();
          const r = campoCita(s.texto(), a, b, nombre === 'tabAtras');
          if (!r) { c.cita = false; return false; }
          if (r.ultima) c.cita = false;
          s.aplicar({ sel: r.sel });
          return true;
        }
        case 'escape':
          c.salida = false;
          if (abierta) { cerrar(); return true; }
          if (c.cita) { c.cita = false; return true; }
          return false;
        case 'dolar': {
          const [a, b] = s.sel();
          return hacer(dolar(s.texto(), a, b));
        }
        case 'atajos': abrirAtajos(); return true;
        default: return accion(nombre);
      }
    }
    /** Tras escribir o borrar: si se ha completado un color, el cursor salta; si no, la lista de sugerencias se pone al día */
    function alEscribir() {
      const [a, b] = s.sel();
      if (a !== b) { cerrar(); return; }
      // 0.58.3: magenta escrito a mano en \textcolor{…}{: la nota para el agente
      const r = aNota(s.texto(), a);
      if (r) { hacer(cambio(r.desde, r.hasta, r.texto, r.cursor)); return; }
      const salto = saltoColor(s.texto(), a);
      if (salto != null) { s.aplicar({ sel: [salto, salto] }); cerrar(); return; }
      abrirLista();
    }
    c.tecla = tecla;
    c.accion = accion;
    c.alEscribir = alEscribir;
    c.alMoverse = () => { if (lista.de(c)) cerrar(); };
    c.alSalir = () => cerrar();
    c.alEntrar = () => { ultimo = c; };
    c.s = s;
    vivos.add(c);
    return c;
  }

  // ------------------------------------------------------------------ modo LaTeX: extensión de CodeMirror
  /** opciones: {avisar(texto)}. Devuelve las extensiones (van con prioridad sobre las teclas de siempre) */
  function codemirror(opciones) {
    const CM = window.CM;
    let vista = null;
    const s = {
      texto: () => vista.state.doc.toString(),
      sel: () => { const r = vista.state.selection.main; return [r.anchor, r.head].sort((x, y) => x - y); },
      aplicar(r) {
        const spec = { userEvent: 'input.escritura', scrollIntoView: true };
        if (r.cambios) spec.changes = r.cambios.map((x) => ({ from: x.desde, to: x.hasta, insert: x.texto }));
        if (r.sel) spec.selection = CM.EditorSelection.range(r.sel[0], r.sel[1]);
        vista.dispatch(spec);
      },
      coords: (pos) => vista.coordsAtPos(pos),
      foco: () => vista.focus(),
      vivo: () => !!vista && vista.dom.isConnected,
      tieneFoco: () => !!vista && vista.hasFocus,
      avisar: (t) => (opciones && opciones.avisar ? opciones.avisar(t) : console.warn(t)),
      documento: () => vista.state.doc.toString(),
      // 0.57.6: con el margen de notas (latexcm.js), el cursor pasa al texto de la nota recién escrita; sin él, ya está en ella
      nota: () => { const L = window.EditorLatex; if (L && L.enfocarNota) L.enfocarNota(vista, vista.state.selection.main.head); },
    };
    const c = controlador(s);
    const un = (v) => v.state.selection.ranges.length === 1;
    // con varios cursores, ⌘B, ⌘I y ⌃H solo envuelven o desenvuelven cada selección (como antes)
    const varios = (orden) => (v) => {
      const a = `\\${orden}{`;
      const st = v.state;
      v.dispatch(st.changeByRange((r) => {
        if (st.sliceDoc(r.from - a.length, r.from) === a && st.sliceDoc(r.to, r.to + 1) === '}') {
          return { changes: [{ from: r.from - a.length, to: r.from }, { from: r.to, to: r.to + 1 }], range: CM.EditorSelection.range(r.from - a.length, r.to - a.length) };
        }
        return { changes: [{ from: r.from, insert: a }, { from: r.to, insert: '}' }], range: CM.EditorSelection.range(r.from + a.length, r.to + a.length) };
      }), { userEvent: 'input', scrollIntoView: true });
      return true;
    };
    const t = (nombre, multi) => (v) => { vista = v; if (!un(v)) return multi ? multi(v) : false; return c.tecla(nombre); };
    // los atajos (⌃H, ⌃C, ⌘⌥U o los que se hayan puesto) llegan desde comandos.js
    c.ejecutar = (nombre) => (vista ? t(nombre, nombre === 'resaltado' ? varios('hl') : null)(vista) : false);
    return [
      CM.Prec.highest(CM.keymap.of([
        { key: 'Mod-b', run: t('negrita', varios('textbf')) },
        { key: 'Mod-i', run: t('cursiva', varios('textit')) },
        { key: 'Enter', run: t('intro') },
        { key: 'Tab', run: t('tab'), shift: t('tabAtras') },
        { key: 'Escape', run: t('escape') },
        { key: 'ArrowDown', run: t('abajo') },
        { key: 'ArrowUp', run: t('arriba') },
      ])),
      CM.EditorView.inputHandler.of((v, from, to, texto) => {
        if (texto !== '$' || !un(v)) return false;
        vista = v;
        return c.tecla('dolar');
      }),
      CM.EditorView.updateListener.of((u) => {
        vista = u.view;
        if (u.focusChanged) { if (u.view.hasFocus) c.alEntrar(); else c.alSalir(); }
        if (u.docChanged && u.transactions.some((tr) => tr.isUserEvent('input.type') || tr.isUserEvent('delete'))) c.alEscribir();
        else if (u.selectionSet && !u.docChanged) c.alMoverse();
      }),
      CM.ViewPlugin.define((v) => { vista = v; return {}; }),
      decoraciones(),
    ];
  }

  /** En el modo LaTeX: \hl{…} con fondo amarillo; el significado de cada color al pasar el ratón (y el aviso si no es un color);
   *  en las citas, qué dato va en un corchete vacío y un subrayado en el que sigue sin rellenar */
  function decoraciones() {
    const CM = window.CM;
    class Pista extends CM.WidgetType {
      constructor(texto) { super(); this.texto = texto; }
      eq(o) { return o.texto === this.texto; }
      toDOM() { const s = document.createElement('span'); s.className = 'cm-cita-pista'; s.textContent = this.texto; return s; }
    }
    const NOMBRES = ['Autor', 'Año', 'Obra'];
    const calcular = (v) => {
      if (!E) return CM.Decoration.none;
      const st = v.state;
      const vistas = new Map();
      for (const { from, to } of v.visibleRanges) {
        const ini = Math.max(0, from - 3000);
        const texto = st.sliceDoc(ini, Math.min(st.doc.length, to + 500));
        const rx = /\\(?:textcolor\{([A-Za-z]*)\}|hl)\s*\{|\\begin\{cita\}/g;
        let m;
        while ((m = rx.exec(texto))) {
          if (E.escapado(texto, m.index)) continue;
          const a = ini + m.index;
          if (m[0].startsWith('\\begin')) {
            let i = m.index + m[0].length;
            for (const nombre of NOMBRES) {
              if (texto[i] !== '[') break;
              const j = texto.indexOf(']', i);
              if (j < 0) break;
              if (j === i + 1) vistas.set(`p${ini + i + 1}`, CM.Decoration.widget({ widget: new Pista(nombre), side: 1 }).range(ini + i + 1));
              else if (texto.slice(i + 1, j) === nombre) {
                vistas.set(`f${ini + i + 1}`, CM.Decoration.mark({ class: 'cm-cita-falta', attributes: { title: `Falta: ${nombre.toLowerCase()} de la cita` } }).range(ini + i + 1, ini + j));
              }
              i = j + 1;
            }
            continue;
          }
          if (m[1] !== undefined) {
            const n0 = a + 11;
            const n1 = n0 + m[1].length;
            if (n1 > n0) {
              const p = PALETA.find((x) => x.color === m[1]);
              const bueno = esColor(m[1]);
              const titulo = p ? `${m[1]} → ${p.significado}` : bueno ? `${m[1]}: color sin significado asignado (config/colores.json)` : `⚠ «${m[1]}» no es un color que LaTeX conozca: no saldrá en el PDF o dará error. ¿Errata?`;
              vistas.set(`c${n0}`, CM.Decoration.mark({ class: bueno ? 'cm-color-nombre' : 'cm-color-mal', attributes: { title: titulo } }).range(n0, n1));
            }
            continue;
          }
          const abre = m.index + m[0].length - 1;
          const c = E.cierre(texto, abre);
          if (c > abre + 1) vistas.set(`h${ini + abre + 1}`, CM.Decoration.mark({ class: 'cm-hl' }).range(ini + abre + 1, ini + c));
        }
      }
      return CM.Decoration.set([...vistas.values()], true);
    };
    return CM.ViewPlugin.fromClass(class {
      constructor(v) { this.decorations = calcular(v); }
      update(u) { if (u.docChanged || u.viewportChanged) this.decorations = calcular(u.view); }
    }, { decorations: (v) => v.decorations });
  }

  // ------------------------------------------------------------------ «Limpio»: el LaTeX de un bloque (un textarea)
  /** opciones: {avisar(texto), documento(), alCambiar()}. Devuelve el controlador (sus teclas van antes que las del editor) */
  function textarea(ta, opciones) {
    let aplicando = false;
    const s = {
      texto: () => ta.value,
      sel: () => [ta.selectionStart, ta.selectionEnd],
      aplicar(r) {
        if (r.cambios && r.cambios.length) {
          const desde = r.cambios[0].desde;
          const hasta = r.cambios[r.cambios.length - 1].hasta;
          let nuevo = '';
          let p = desde;
          for (const x of r.cambios) { nuevo += ta.value.slice(p, x.desde) + x.texto; p = x.hasta; }
          ta.focus();
          ta.setSelectionRange(desde, hasta);
          aplicando = true;
          // como si se escribiera: así ⌘Z lo deshace
          const hecho = document.execCommand && (nuevo ? document.execCommand('insertText', false, nuevo) : document.execCommand('delete'));
          if (!hecho) ta.setRangeText(nuevo, desde, hasta, 'end');
          aplicando = false;
        }
        if (r.sel) ta.setSelectionRange(Math.min(r.sel[0], r.sel[1]), Math.max(r.sel[0], r.sel[1]));
        if (opciones.alCambiar) opciones.alCambiar();
      },
      // dónde está el cursor: se mide con el texto coloreado de debajo, que tiene las mismas medidas que el textarea
      coords(pos) {
        const pre = ta.previousElementSibling;
        if (!pre) return null;
        const guardado = pre.innerHTML;
        pre.textContent = ta.value.slice(0, pos);
        const marca = document.createElement('span');
        marca.textContent = '​';
        pre.append(marca, document.createTextNode(`${ta.value.slice(pos)}\n`));
        const r = marca.getBoundingClientRect();
        pre.innerHTML = guardado;
        return { left: r.left, top: r.top, bottom: r.bottom };
      },
      foco: () => ta.focus(),
      vivo: () => ta.isConnected,
      tieneFoco: () => document.activeElement === ta,
      avisar: (t) => (opciones.avisar ? opciones.avisar(t) : console.warn(t)),
      documento: () => (opciones.documento ? opciones.documento() : ta.value),
    };
    const c = controlador(s);
    ta.addEventListener('keydown', (ev) => {
      if (ev.isComposing) return;
      // 0.58.2: ⌘→ ⌘← (y ⇧) y Fin e Inicio, como en el modo LaTeX: del renglón que se ve a su línea (latexcm.js, bordeDeLinea)
      if (window.EditorLatex && window.EditorLatex.bordeDeLinea && window.EditorLatex.bordeDeLinea(ev, ta)) {
        ev.preventDefault();
        ev.stopImmediatePropagation();
        c.alMoverse();
        return;
      }
      const n = nombreTecla(ev);
      if (n && c.tecla(n)) { ev.preventDefault(); ev.stopImmediatePropagation(); }
    });
    // 0.58.3: un % escrito, pegado o soltado dentro de una nota para el agente pasa a \% (porcentajes); no al deshacer o rehacer,
    // ni en lo que escriben las ayudas
    let antes = ta.value;
    ta.addEventListener('beforeinput', () => { antes = ta.value; });
    ta.addEventListener('input', (ev) => {
      if (aplicando || !/^insert(Text|FromPaste|FromDrop|ReplacementText)$/.test(ev.inputType || '')) return;
      const r = porcentajes(antes, ta.value);
      if (!r) return;
      aplicando = true;
      ta.setSelectionRange(r.desde, r.hasta);
      const hecho = document.execCommand && document.execCommand('insertText', false, r.texto);
      if (!hecho) ta.setRangeText(r.texto, r.desde, r.hasta, 'end');
      aplicando = false;
      ta.setSelectionRange(r.cursor, r.cursor);
      if (opciones.alCambiar) opciones.alCambiar();
    });
    ta.addEventListener('input', () => { if (!aplicando) c.alEscribir(); });
    ta.addEventListener('click', () => c.alMoverse());
    ta.addEventListener('keyup', (ev) => { if (/^(ArrowLeft|ArrowRight|Home|End|PageUp|PageDown)$/.test(ev.key)) c.alMoverse(); });
    ta.addEventListener('focus', () => c.alEntrar());
    ta.addEventListener('blur', () => c.alSalir());
    c.alEntrar();
    return c;
  }

  /** La tecla del textarea, con el mismo nombre que en CodeMirror */
  function nombreTecla(ev) {
    const cmd = ev.metaKey && !ev.ctrlKey;
    const nada = !ev.metaKey && !ev.ctrlKey && !ev.altKey;
    const letra = (ev.code || '').replace(/^Key/, '').toLowerCase();
    if (cmd && !ev.altKey && !ev.shiftKey && letra === 'b') return 'negrita';
    if (cmd && !ev.altKey && !ev.shiftKey && letra === 'i') return 'cursiva';
    if (ev.key === 'Tab' && nada) return ev.shiftKey ? 'tabAtras' : 'tab';
    if (!nada || ev.shiftKey && ev.key !== '$') return null;
    if (ev.key === 'Enter') return 'intro';
    if (ev.key === 'Escape') return 'escape';
    if (ev.key === 'ArrowDown') return 'abajo';
    if (ev.key === 'ArrowUp') return 'arriba';
    if (ev.key === '$') return 'dolar';
    return null;
  }

  // ------------------------------------------------------------------ hoja de atajos (⌘⌥K)
  /** Las filas de la hoja; las de los atajos, con los de ahora (comandos.js). Sin atajo: «—» */
  const k = (id) => (window.Comandos ? window.Comandos.tecla(id) : '') || '—';
  const k2 = (a, b) => { const x = k(a); const y = k(b); return x === '—' && y === '—' ? '—' : `${x} / ${y}`; };
  const ATAJOS = () => [
    ['Al escribir', [
      ['⌘B', 'Negrita: envuelve, sale del grupo o la quita', 'negrita'],
      ['⌘I', 'Cursiva, igual que la negrita', 'cursiva'],
      [k('escritura.resaltado'), 'Resaltado amarillo, \\hl{…}', 'resaltado'],
      [k('escritura.mayusculas'), 'Mayúsculas, sin tocar órdenes ni fórmulas', 'mayusculas'],
      [k('escritura.color'), 'Rodear de color, \\textcolor{…}{…}; con magenta, nota para el agente, \\agente{…}', 'color'],
      ['$', 'Fórmula, $…$ con el cursor dentro'],
      ['\\color e Intro', '\\textcolor{color}{texto}, con la lista de colores'],
      ['\\highlight e Intro', '\\hl{texto}'],
      ['\\lnum o \\la e Intro', 'Lista numerada o alfabética'],
      ['Intro en una lista', 'Otro \\item; en un \\item vacío, sale de la lista'],
      ['\\cita e Intro', 'Cita textual; Tab pasa por Autor, Año y Obra'],
      ['\\fo e Intro o Tab', 'Nota al pie; en LaTeX, el cursor salta a su texto en el margen'],
    ]],
    ['En el editor', [
      [k2('editor.limpio', 'editor.latex'), 'Limpio o LaTeX'],
      ['Esc o ⌘Intro', 'Terminar de cambiar un bloque, en Limpio'],
      ['⌘F', 'Buscar en el LaTeX'],
      [k('editor.historial'), 'Historial del tema'],
      [k('editor.pdf'), 'PDF al lado'],
      [k('editor.abrirTema'), 'Abrir un tema'],
      [k('editor.notaNueva'), 'Nota nueva'],
      [k2('editor.temaAnterior', 'editor.temaSiguiente'), 'Tema anterior o siguiente'],
      [k('editor.cerrarTema'), 'Cerrar el tema'],
      [k('editor.hojaAtajos'), 'Esta hoja'],
    ]],
  ];

  let hoja = null;
  function abrirAtajos() {
    if (hoja) return;
    const origen = ultimo && ultimo.s.vivo() ? ultimo : null;
    const foco = document.activeElement;
    hoja = document.createElement('div');
    hoja.className = 'esc-atajos-fondo';
    hoja.innerHTML = `<div class="esc-atajos" role="dialog" aria-modal="true" aria-labelledby="esc-atajos-titulo" tabindex="-1">
      <h2 id="esc-atajos-titulo">Atajos</h2>
      <p class="esc-atajos-nota">${origen ? 'Intro o un clic hacen lo de la fila en el texto que estabas escribiendo. Esc cierra.' : 'Esc cierra.'}
        Los atajos se cambian en Ajustes › General › Atajos de teclado.</p>
      ${ATAJOS().map(([titulo, filas]) => `<h3>${esc(titulo)}</h3><ul>${filas.map(([k, que, accion]) => `<li class="esc-atajo"${accion && origen ? ` data-accion="${accion}"` : ''}>`
        + `<kbd>${esc(k)}</kbd><span>${esc(que)}</span></li>`).join('')}</ul>`).join('')}
    </div>`;
    document.body.appendChild(hoja);
    const caja = hoja.querySelector('.esc-atajos');
    const filas = [...hoja.querySelectorAll('.esc-atajo[data-accion]')];
    let k = -1;
    const marcar = (n) => { k = n; filas.forEach((f, i) => f.classList.toggle('activo', i === k)); };
    const cerrar = (hacer) => {
      window.removeEventListener('keydown', teclas, true);
      hoja.remove();
      hoja = null;
      if (origen) {
        origen.s.foco();
        if (hacer) origen.accion(hacer);
      } else if (foco && foco.focus) foco.focus();
    };
    const teclas = (ev) => {
      ev.stopPropagation();
      if (ev.key === 'Escape' || (window.Comandos && window.Comandos.coincide('editor.hojaAtajos', ev))) { ev.preventDefault(); cerrar(); return; }
      if (ev.key === 'ArrowDown' || ev.key === 'ArrowUp') {
        ev.preventDefault();
        if (filas.length) marcar(k < 0 ? (ev.key === 'ArrowDown' ? 0 : filas.length - 1) : (k + (ev.key === 'ArrowDown' ? 1 : -1) + filas.length) % filas.length);
        return;
      }
      if (ev.key === 'Enter') { ev.preventDefault(); if (k >= 0) cerrar(filas[k].dataset.accion); }
    };
    window.addEventListener('keydown', teclas, true);
    hoja.addEventListener('mousedown', (ev) => { if (ev.target === hoja) cerrar(); });
    hoja.addEventListener('mousemove', (ev) => { const f = ev.target.closest('.esc-atajo[data-accion]'); if (f) marcar(filas.indexOf(f)); });
    hoja.addEventListener('click', (ev) => { const f = ev.target.closest('.esc-atajo[data-accion]'); if (f) cerrar(f.dataset.accion); });
    caja.focus();
  }

  // ------------------------------------------------------------------ atajos de la app (comandos.js)
  /** El sitio donde se está escribiendo ahora mismo (el modo LaTeX o el LaTeX de un bloque), mirando el foco de verdad: CodeMirror
   *  avisa de que lo ha recibido un poco después, y un atajo pulsado enseguida no debe perderse */
  function conFoco() {
    for (const c of vivos) {
      if (!c.s.vivo()) { if (c.visto) vivos.delete(c); continue; }   // el que ya no está (un tema cerrado, un bloque terminado), fuera
      c.visto = true;
      if (c.s.tieneFoco()) return c;
    }
    return null;
  }
  const enFoco = () => !!conFoco();
  /** Hace una de las ayudas en lo que se está escribiendo: true si ha hecho algo (si no, la tecla sigue su camino) */
  function ejecutar(nombre) {
    const c = conFoco();
    if (!c) return false;
    ultimo = c;
    return c.ejecutar ? c.ejecutar(nombre) : c.tecla(nombre);
  }
  for (const [id, nombre, titulo, descripcion, teclas] of [
    ['escritura.resaltado', 'resaltado', 'Resaltado amarillo', '\\hl{…}: envuelve lo seleccionado, sale del grupo o lo quita.', '⌃H'],
    ['escritura.color', 'color', 'Rodear de color (nota de color)', '\\textcolor{…}{…} con la lista de colores y su significado; con magenta, una nota para el agente, \\agente{…}, que no sale en el PDF.', '⌃C'],
    ['escritura.mayusculas', 'mayusculas', 'Mayúsculas', 'La selección o la palabra del cursor, sin tocar órdenes ni fórmulas.', '⌥⌘U'],
  ]) window.Comandos.definir({ id, titulo, descripcion, seccion: 'Al escribir', donde: 'escritura', teclas, hacer: () => ejecutar(nombre) });

  return {
    listo,
    codemirror,
    textarea,
    abrirAtajos,
    enFoco,
    ejecutar,
    abierta: () => !!hoja,
    _ops: { envolver, mayusculas, dolar, intro, colorear, saltoColor, aNota, sugerencias, plantilla, elegirColor, campoCita, bloqueCita, salidaGrupo, porcentajes },
    _usar(modulo, paleta) { E = modulo; PALETA = paleta || PALETA; },
  };
})();
