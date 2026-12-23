// Modo LaTeX del editor (main/APP.md §8): el main.tex entero en CodeMirror (lib/codemirror), editable de corrido como en VS Code.
// El preámbulo sale plegado, las órdenes con color, y cada \footnote{…} queda recogida en su número: su texto se escribe en el
// margen derecho, a su altura, sin molestar en el texto. Si no hay sitio para el margen (ventana estrecha o PDF abierto), las notas
// vuelven a verse en su sitio, como en VS Code. Las fórmulas se ven dibujadas (KaTeX, como en «Limpio») hasta que se pone el cursor
// en ellas, y las imágenes de \imagenfit salen debajo de su orden.
'use strict';
window.EditorLatex = (() => {
  const ANCHO_MARGEN = 940;      // por debajo de este ancho no hay margen de notas
  const NOTA_MAX = 320;          // ancho de una nota en el margen
  const instancias = new WeakMap();   // vista → su margen (para que el número de una nota lleve a su texto)

  /** Las \footnote{…} del cuerpo: [{desde, abre, cierra, hasta}] (abre = posición de «{», cierra = posición de «}») */
  function buscarNotas(t) {
    const { cierre, cierreCorchete } = window.LatexHTML;
    const res = [];
    const inicio = Math.max(0, t.indexOf('\\begin{document}'));
    let k = t.indexOf('\\footnote', inicio);
    while (k >= 0) {
      const sig = t.charCodeAt(k + 9);
      const letra = (sig >= 65 && sig <= 90) || (sig >= 97 && sig <= 122);
      if (!letra && !enComentario(t, k)) {
        let j = k + 9;
        while (t[j] === ' ') j++;
        if (t[j] === '[') { const c = cierreCorchete(t, j); if (c > 0) j = c + 1; }
        if (t[j] === '{') {
          const c = cierre(t, j);
          if (c > 0) { res.push({ desde: k, abre: j, cierra: c, hasta: c + 1 }); k = t.indexOf('\\footnote', c + 1); continue; }
        }
      }
      k = t.indexOf('\\footnote', k + 9);
    }
    return res;
  }

  function enComentario(t, k) {
    const ini = t.lastIndexOf('\n', k - 1) + 1;
    for (let j = ini; j < k; j++) {
      if (t[j] === '\\') { j++; continue; }
      if (t[j] === '%') return true;
    }
    return false;
  }

  const ENTORNOS_MATES = /^(equation|align|alignat|flalign|gather|multline|eqnarray|displaymath)\*?$/;
  // estructura del tema: títulos (con su nivel) y órdenes de bloque (con cuántos argumentos llevan)
  const NIVEL_TIT = { section: 1, anexo: 1, subsection: 2, subsubsection: 3, paragraph: 4 };
  const ARGS_BLOQUE = { puntosclave: 1, modificaciones: 1, imagenfit: 3, imagenfithorizontal: 3, eqblock: 2, clearpage: 0, newpage: 0,
    pagebreak: 0, maketitle: 0, changebox: 0, tableofcontents: 0, MyBibliography: 0 };
  const LISTA_BLOQUE = Object.keys(ARGS_BLOQUE).join('|');
  // entornos que no se pliegan: los de dentro de las fórmulas
  const ENTORNOS_SIN_PLIEGUE = /^(aligned|alignedat|array|cases|[pbBvV]?matrix|smallmatrix|gathered|split|subarray|document)$/;

  /** Tras una orden (en p, justo después de su nombre): *, [opcional] y n argumentos {…}; devuelve dónde acaba, o -1 */
  function finArgumentos(t, p, n) {
    const { cierre, cierreCorchete } = window.LatexHTML;
    if (t[p] === '*') p++;
    let q = p;
    while (q < t.length && (t[q] === ' ' || t[q] === '\t')) q++;
    if (t[q] === '[') { const c = cierreCorchete(t, q); if (c < 0) return -1; p = c + 1; }
    for (let k = 0; k < n; k++) {
      while (p < t.length && /\s/.test(t[p])) p++;
      if (t[p] !== '{') return -1;
      const c = cierre(t, p);
      if (c < 0) return -1;
      p = c + 1;
    }
    return p;
  }

  /** Dónde está el \end{env} que cierra el \begin{env} de antes de p (contando los anidados), o -1 */
  function finEntornoEn(t, p, env) {
    const rx = new RegExp(`\\\\(begin|end)\\s*\\{${env.replace(/\*/g, '\\*')}\\}`, 'g');
    rx.lastIndex = p;
    let prof = 1;
    let m;
    while ((m = rx.exec(t))) {
      if (m[1] === 'begin') prof++;
      else if (--prof === 0) return m.index;
    }
    return -1;
  }
  const esLetra = (c) => (c >= 65 && c <= 90) || (c >= 97 && c <= 122);

  /** Dónde se cierra una fórmula $…$ que empieza en p (el primer $ sin barra delante), o -1 si antes hay una línea en blanco */
  function cierreDolar(t, p) {
    for (let j = p; j < t.length; j++) {
      const c = t.charCodeAt(j);
      if (c === 92) { j++; continue; }
      if (c === 36) return j > p ? j : -1;
      if (c === 37) { const f = t.indexOf('\n', j); if (f < 0) return -1; j = f - 1; continue; }
      if (c === 10) {
        let k = j + 1;
        while (k < t.length && (t[k] === ' ' || t[k] === '\t' || t[k] === '\r')) k++;
        if (t[k] === '\n') return -1;
      }
    }
    return -1;
  }

  /** Salta espacios y saltos de línea */
  function blanco(t, p) {
    while (p < t.length && /\s/.test(t[p])) p++;
    return p;
  }

  /**
   * Fórmulas y figuras de t a partir de «inicio», en orden: {tipo: 'mates', bloque, desde, hasta, src} (src = lo que se le da a
   * KaTeX: $…$, \(…\), $$…$$, \[…\], entornos de ecuación enteros y el primer argumento de \eqblock) o {tipo: 'figura', desde,
   * hasta, nombre} (\imagenfit y \imagenfithorizontal; hasta = fin de la orden). Se saltan los comentarios, \\, \$, \% y la
   * dirección de \href y \url.
   */
  function buscarMates(t, inicio) {
    const { cierre, cierreCorchete } = window.LatexHTML;
    const res = [];
    const rx = /[\\$%]/g;
    rx.lastIndex = inicio || 0;
    let m;
    while ((m = rx.exec(t))) {
      const i = m.index;
      const c = t[i];
      if (c === '%') {
        const f = t.indexOf('\n', i);
        if (f < 0) break;
        rx.lastIndex = f + 1;
        continue;
      }
      if (c === '$') {
        if (t[i + 1] === '$') {
          const f = t.indexOf('$$', i + 2);
          if (f < 0) break;
          res.push({ tipo: 'mates', bloque: true, desde: i, hasta: f + 2, src: t.slice(i + 2, f) });
          rx.lastIndex = f + 2;
          continue;
        }
        const f = cierreDolar(t, i + 1);
        if (f < 0) { rx.lastIndex = i + 1; continue; }
        res.push({ tipo: 'mates', bloque: false, desde: i, hasta: f + 1, src: t.slice(i + 1, f) });
        rx.lastIndex = f + 1;
        continue;
      }
      const d = t[i + 1];
      if (d === '[' || d === '(') {
        const f = t.indexOf(d === '[' ? '\\]' : '\\)', i + 2);
        if (f < 0) { rx.lastIndex = i + 2; continue; }
        res.push({ tipo: 'mates', bloque: d === '[', desde: i, hasta: f + 2, src: t.slice(i + 2, f) });
        rx.lastIndex = f + 2;
        continue;
      }
      if (!d || !esLetra(t.charCodeAt(i + 1))) { rx.lastIndex = i + 2; continue; }   // \\, \$, \%, \{…
      let j = i + 2;
      while (j < t.length && esLetra(t.charCodeAt(j))) j++;
      const nombre = t.slice(i + 1, j);
      rx.lastIndex = j;
      if (nombre === 'begin') {
        const a = blanco(t, j);
        if (t[a] !== '{') continue;
        const ca = cierre(t, a);
        const env = ca > 0 ? t.slice(a + 1, ca).trim() : '';
        if (!ENTORNOS_MATES.test(env)) continue;
        const fin = `\\end{${env}}`;
        const f = t.indexOf(fin, ca);
        if (f < 0) continue;
        res.push({ tipo: 'mates', bloque: true, desde: i, hasta: f + fin.length, src: t.slice(i, f + fin.length) });
        rx.lastIndex = f + fin.length;
      } else if (nombre === 'eqblock') {
        const a = blanco(t, j);
        const ca = t[a] === '{' ? cierre(t, a) : -1;
        if (ca < 0) continue;
        res.push({ tipo: 'mates', bloque: true, desde: a + 1, hasta: ca, src: t.slice(a + 1, ca), eqblock: true });
        rx.lastIndex = ca + 1;   // el título (segundo argumento) se sigue leyendo: puede llevar fórmulas
      } else if (nombre === 'imagenfit' || nombre === 'imagenfithorizontal') {
        let a = blanco(t, j);
        if (t[a] === '[') { const cc = cierreCorchete(t, a); if (cc < 0) continue; a = blanco(t, cc + 1); }
        const args = [];
        let p = a;
        for (let k = 0; k < 3; k++) {
          p = blanco(t, p);
          if (t[p] !== '{') break;
          const cc = cierre(t, p);
          if (cc < 0) break;
          args.push([p, cc]);
          p = cc + 1;
        }
        if (args.length !== 3) continue;
        res.push({ tipo: 'figura', desde: i, hasta: args[2][1] + 1, nombre: t.slice(args[0][0] + 1, args[0][1]).trim() });
        rx.lastIndex = args[0][1] + 1;   // el título y la fuente se siguen leyendo
      } else if (nombre === 'href' || nombre === 'url') {
        const a = blanco(t, j);
        const ca = t[a] === '{' ? cierre(t, a) : -1;
        if (ca > 0) rx.lastIndex = ca + 1;
      }
    }
    return res;
  }

  /** Quita de la lista lo que cae dentro de las notas al pie (las que están en el margen) */
  function fueraDeNotas(items, notas) {
    if (!notas.length) return items;
    const res = [];
    let k = 0;
    for (const it of items) {
      while (k < notas.length && notas[k].hasta <= it.desde) k++;
      if (k < notas.length && notas[k].desde <= it.desde && it.desde < notas[k].hasta) continue;
      res.push(it);
    }
    return res;
  }

  /** Una nota del margen con sus fórmulas dibujadas (el resto, LaTeX con colores), o null si no tiene fórmulas. 0.58.3: el LaTeX se
   *  pinta entero de una vez, con cada fórmula cambiada por una marca (\uE000n\uE001, caracteres de uso privado) que luego pasa a su
   *  dibujo: una nota para el agente (o de color) con una fórmula dentro se pinta entera. Antes, a trozos entre fórmula y fórmula,
   *  y la nota se quedaba sin cerrar en el primero */
  function vistaNota(texto) {
    const { resaltar, mates } = window.LatexHTML;
    const items = buscarMates(texto, 0).filter((it) => it.tipo === 'mates' && it.src.trim());
    if (!items.length) return null;
    let s = '';
    let p = 0;
    items.forEach((it, k) => { s += `${texto.slice(p, it.desde)}\uE000${k}\uE001`; p = it.hasta; });
    s += texto.slice(p);
    return resaltar(s, false).replace(/\uE000(\d+)\uE001/g, (x, k) => mates(items[Number(k)].src, items[Number(k)].bloque));
  }

  /** El texto de una nota sin el «%» y los saltos de su formato en varias líneas (main/NOTAS.md), que se conservan al escribir */
  function partirNota(crudo) {
    // 0.58.2: el % de delante solo es el del formato si acaba su línea (\footnote{% ⏎); si lleva algo detrás, es un comentario de
    // la nota y se ve en el margen. Antes se escondía siempre, y al seguir escribiendo detrás de un % recién puesto salía otro
    const p = /^(?:%[ \t]*(?=\r?\n|$))?[ \t]*(\r?\n[ \t]*)?/.exec(crudo)[0];
    const resto = crudo.slice(p.length);
    // 0.57.6: detrás, solo los saltos de renglón (con la sangría de la «}»): los espacios del final son del texto. Antes también
    // entraban, y cada espacio escrito al final de una nota en el margen se quedaba para siempre delante de su salto
    const s = /(?:\r?\n[ \t]*)*$/.exec(resto)[0];
    return { prefijo: p, texto: resto.slice(0, resto.length - s.length), sufijo: s };
  }

  /** Lo que se pliega: de la línea tras \documentclass a «% --- Datos del tema ---» (como en VS Code) */
  function rangoPreambulo(t) {
    const k = t.indexOf('\\begin{document}');
    if (k < 0) return null;
    const dc = t.indexOf('\\documentclass');
    const desde = t.indexOf('\n', dc >= 0 && dc < k ? dc : 0);
    if (desde < 0 || desde >= k) return null;
    const datos = t.indexOf('% --- Datos del tema ---', desde);
    const tope = datos > desde && datos < k ? datos : k;
    const hasta = t.lastIndexOf('\n', tope - 1);
    return hasta > desde + 1 ? { from: desde, to: hasta } : null;
  }

  /** El cambio mínimo que lleva de «viejo» a «nuevo» (lo que no cambia al principio y al final se queda) */
  function diferencia(viejo, nuevo) {
    const max = Math.min(viejo.length, nuevo.length);
    let i = 0;
    while (i < max && viejo.charCodeAt(i) === nuevo.charCodeAt(i)) i++;
    let j = 0;
    while (j < max - i && viejo.charCodeAt(viejo.length - 1 - j) === nuevo.charCodeAt(nuevo.length - 1 - j)) j++;
    return { from: i, to: viejo.length - j, insert: nuevo.slice(i, nuevo.length - j) };
  }

  let cacheTexto = { doc: null, t: '' };
  /** El texto entero de esta versión del documento (se calcula una vez y lo comparten notas, fórmulas, aire y pliegues) */
  const textoDe = (doc) => (doc === cacheTexto.doc ? cacheTexto.t : (cacheTexto = { doc, t: doc.toString() }).t);

  function colorear(ta) {
    ta.previousElementSibling.innerHTML = `${window.LatexHTML.resaltar(ta.value, false)}\n`;
  }

  /** ¿Lleva la línea un comentario (un % sin \ delante)? Con notasClaude.js, sin contar los % de una URL de \href ni de \verb */
  function conComentario(linea) {
    const NC = window.LatexHTML.notasClaude();
    if (NC) return NC.comentario(linea) >= 0;
    for (let j = 0; j < linea.length; j++) {
      if (linea[j] === '\\') j++;
      else if (linea[j] === '%') return true;
    }
    return false;
  }

  /**
   * 0.58.2: ⌘→ y ⌘← (con ⇧, seleccionando), y Fin e Inicio, en el área de texto de una nota del margen (y en la del bloque abierto
   * de «Limpio»), como en el editor (CodeMirror, moveByLineBoundary): la primera vez, al final (o al principio) del renglón que se
   * ve; si ya estaba ahí, al de su línea de verdad, el párrafo; hacia atrás, si la línea va sangrada, primero donde empieza su
   * texto. El área de texto del Mac se quedaba en el renglón: ⇧⌘→ dos veces no seleccionaba el párrafo entero (el usuario,
   * 23/12/2026, 11:49). El renglón lo da el propio navegador (Selection.modify con «lineboundary», lo mismo que hace el Mac con
   * ⌘→); que ya estaba en su borde se sabe porque no se mueve o porque es donde dejó el cursor la pulsación de antes (WebKit y
   * Chromium no hacen lo mismo al volver a pedir el principio de un renglón). Devuelve true si ha usado la tecla.
   */
  const ultimoBorde = new WeakMap();   // área de texto → {pos, adelante, valor}: dónde dejó la punta la última de estas teclas
  function bordeDeLinea(ev, ta) {
    const flecha = ev.metaKey && !ev.altKey && !ev.ctrlKey && (ev.key === 'ArrowRight' || ev.key === 'ArrowLeft');
    const tecla = !ev.metaKey && !ev.altKey && !ev.ctrlKey && (ev.key === 'End' || ev.key === 'Home');
    if (!flecha && !tecla) return false;
    const adelante = ev.key === 'ArrowRight' || ev.key === 'End';
    const extender = ev.shiftKey;
    const v = ta.value;
    let a = ta.selectionStart;
    let b = ta.selectionEnd;
    // el ancla (lo que se queda) y la punta (lo que se mueve), como en CodeMirror; sin sentido (una selección hecha con el
    // ratón, en el Mac), se mueve el lado de la flecha
    const dir = a === b ? 'none' : ta.selectionDirection;
    let ancla = adelante ? a : b;
    let punta = adelante ? b : a;
    if (dir === 'backward') { ancla = b; punta = a; } else if (dir === 'forward') { ancla = a; punta = b; }
    const iniLinea = v.lastIndexOf('\n', punta - 1) + 1;
    let finLinea = v.indexOf('\n', punta);
    if (finLinea < 0) finLinea = v.length;
    const antes = ultimoBorde.get(ta);
    const yaEnElBorde = !!antes && antes.pos === punta && antes.adelante === adelante && antes.valor === v;
    let nueva = null;
    let poner = true;
    if (!yaEnElBorde) {
      // el renglón que se ve, como el Mac
      const sel = window.getSelection ? window.getSelection() : null;
      if (sel && typeof sel.modify === 'function') {
        if (a !== b && dir !== 'backward' && dir !== 'forward') ta.setSelectionRange(Math.min(ancla, punta), Math.max(ancla, punta), punta < ancla ? 'backward' : 'forward');
        try {
          sel.modify(extender ? 'extend' : 'move', adelante ? 'forward' : 'backward', 'lineboundary');
          a = ta.selectionStart;
          b = ta.selectionEnd;
          nueva = a === b ? a : (extender ? (a === ancla ? b : a) : (adelante ? b : a));
          poner = false;
        } catch (err) { nueva = null; }
      }
    }
    if (nueva == null || (nueva === punta && punta !== (adelante ? finLinea : iniLinea))) {
      nueva = adelante ? finLinea : iniLinea;   // ya estaba en el borde del renglón: al de la línea
      poner = true;
    }
    if (!adelante && nueva === iniLinea && finLinea > iniLinea) {
      const sangria = /^[ \t]*/.exec(v.slice(iniLinea, finLinea))[0].length;
      if (sangria && punta !== iniLinea + sangria) { nueva = iniLinea + sangria; poner = true; }
    }
    if (poner) {
      if (extender) ta.setSelectionRange(Math.min(ancla, nueva), Math.max(ancla, nueva), nueva < ancla ? 'backward' : 'forward');
      else ta.setSelectionRange(nueva, nueva);
    }
    ultimoBorde.set(ta, { pos: nueva, adelante, valor: v });
    return true;
  }

  const FRASES = {
    Find: 'Buscar', Replace: 'Reemplazar', next: 'siguiente', previous: 'anterior', all: 'todas', 'match case': 'mayúsculas',
    regexp: 'expresión regular', 'by word': 'palabra entera', replace: 'reemplazar', 'replace all': 'reemplazar todas', close: 'cerrar',
    'current match': 'coincidencia actual', 'replaced $ matches': '$ reemplazadas', 'replaced match on line $': 'reemplazada en la línea $',
    'on line': 'en la línea', 'Go to line': 'Ir a la línea', go: 'ir', 'Folded lines': 'Líneas plegadas', 'Unfolded lines': 'Líneas desplegadas',
    'folded code': 'texto plegado', unfold: 'desplegar', 'Fold line': 'Plegar', 'Unfold line': 'Desplegar', 'Control character': 'Carácter de control',
  };

  /**
   * Crea el editor en «sitio» con el texto del tema. opciones: {notas: significado de cada color, base: '/datos/<carpeta del tema>'
   * (para las imágenes), alCambiar(), alDesplazar()}
   * Devuelve un mando: {vista, texto(), ponerTexto(t), aplicarCambios(eds), reiniciar(t), posArriba(), irA(pos), siguienteColor(color), ajustar(), destruir()}
   */
  function crear(sitio, textoInicial, opciones) {
    const CM = window.CM;
    const { EditorView, EditorState, StateField, RangeSetBuilder, Decoration, WidgetType, ViewPlugin, MatchDecorator, keymap,
      Compartment, EditorSelection, Transaction } = CM;
    const notasInfo = opciones.notas || {};

    // ------------------------------------------------ notas al pie: el número en el texto y el texto en el margen
    class Llamada extends WidgetType {
      constructor(n) { super(); this.n = n; }
      eq(otra) { return otra.n === this.n; }
      toDOM(vista) {
        const s = document.createElement('span');
        s.className = 'cm-llamada';
        s.textContent = String(this.n);
        s.title = `Nota al pie ${this.n}: se escribe en el margen`;
        s.addEventListener('mousedown', (ev) => {
          ev.preventDefault();
          const m = instancias.get(vista);
          if (m) m.enfocar(this.n - 1);
        });
        return s;
      }
      ignoreEvent() { return true; }
    }

    const calcular = (st) => {
      const notas = buscarNotas(textoDe(st.doc));
      const b = new RangeSetBuilder();
      notas.forEach((n, k) => b.add(n.desde, n.hasta, Decoration.replace({ widget: new Llamada(k + 1) })));
      return { notas, decos: b.finish() };
    };
    const campoNotas = StateField.define({
      create: (st) => calcular(st),
      update: (v, tr) => (tr.docChanged ? calcular(tr.state) : v),
      provide: (f) => [EditorView.decorations.from(f, (v) => v.decos), EditorView.atomicRanges.of((vista) => vista.state.field(f).decos)],
    });

    const margen = ViewPlugin.fromClass(class {
      constructor(vista) {
        this.vista = vista;
        this.capa = document.createElement('div');
        this.capa.className = 'cm-margen';
        this.capa.setAttribute('role', 'group');
        this.capa.setAttribute('aria-label', 'Notas al pie');
        vista.scrollDOM.appendChild(this.capa);
        this.elems = new Map();
        instancias.set(vista, this);
        this.pedir();
      }

      update(u) { if (u.docChanged || u.viewportChanged || u.geometryChanged || u.heightChanged) this.pedir(); }

      pedir() { this.vista.requestMeasure({ key: this, read: (v) => this.medir(v), write: (m) => this.pintar(m) }); }

      nota(k) { const est = this.vista.state.field(campoNotas, false); return est ? est.notas[k] : null; }

      medir(vista) {
        const est = vista.state.field(campoNotas, false);
        if (!est || !vista.scrollDOM.clientWidth) return null;
        const base = vista.scrollDOM.getBoundingClientRect().top - vista.scrollDOM.scrollTop;
        const vp = vista.viewport;
        const plegados = CM.foldedRanges(vista.state);
        const lista = [];
        est.notas.forEach((n, k) => {
          if (n.hasta < vp.from || n.desde > vp.to) return;
          let oculta = false;
          plegados.between(n.desde, n.hasta, (a, b) => { if (a <= n.desde && b >= n.hasta) { oculta = true; return false; } return undefined; });
          if (oculta) return;
          const c = vista.coordsAtPos(n.desde, 1);
          const y = (c ? c.top : vista.documentTop + vista.lineBlockAt(n.desde).top) - base;
          lista.push({ k, n, y });
        });
        const cd = vista.contentDOM;
        const izq = cd.offsetLeft + cd.offsetWidth + 34;
        return { lista, izq, ancho: Math.max(200, Math.min(NOTA_MAX, vista.scrollDOM.clientWidth - izq - 22)) };
      }

      pintar(m) {
        if (!m) return;
        const doc = this.vista.state.doc;
        const vivos = new Set();
        let suelo = -Infinity;
        this.capa.style.setProperty('--ancho-nota', `${m.ancho}px`);
        // 0.58.3: una nota al pie que va dentro de una nota para el agente es parte de ella: en el margen, también en magenta
        const color = this.vista.state.field(campoColor, false);
        const enAgente = (n) => {
          let si = false;
          if (color) color.agente.between(n.desde, n.hasta, (a, b, deco) => { if (a <= n.desde && b >= n.hasta && deco.spec.class === 'cm-nc cm-agente') { si = true; return false; } return undefined; });
          return si;
        };
        for (const { k, n, y } of m.lista) {
          vivos.add(k);
          let el = this.elems.get(k);
          if (!el) { el = this.nueva(); this.capa.appendChild(el); this.elems.set(k, el); }
          el.dataset.k = String(k);
          el.classList.toggle('cm-nota-agente', enAgente(n));
          el.querySelector('.cm-nota-num').textContent = String(k + 1);
          const ta = el.querySelector('textarea');
          const { texto } = partirNota(doc.sliceString(n.abre + 1, n.cierra));
          const escribiendo = document.activeElement === ta;
          if (!escribiendo && ta.value !== texto) { ta.value = texto; colorear(ta); }
          const vista = el.lastElementChild;
          if (!escribiendo && el.vistaDe !== ta.value) {
            el.vistaDe = ta.value;
            const html = vistaNota(ta.value);
            vista.innerHTML = html || '';
            el.classList.toggle('con-vista', !!html);
          }
          el.style.left = `${m.izq}px`;
          const arriba = Math.max(y + 1, suelo + 10);
          el.style.top = `${arriba}px`;
          const visible = el.classList.contains('con-vista') && !escribiendo ? vista : el.querySelector('pre');
          el.classList.toggle('larga', visible.scrollHeight > 172);
          suelo = arriba + el.offsetHeight;
        }
        for (const [k, el] of this.elems) {
          if (vivos.has(k) || el.contains(document.activeElement)) continue;
          el.remove();
          this.elems.delete(k);
        }
      }

      nueva() {
        const el = document.createElement('div');
        el.className = 'cm-nota';
        el.innerHTML = '<span class="cm-nota-num" aria-hidden="true"></span><div class="cm-nota-fuente"><pre aria-hidden="true"></pre>'
          + '<textarea spellcheck="false" autocapitalize="off" autocomplete="off" aria-label="Texto de la nota al pie"></textarea></div>'
          + '<div class="cm-nota-vista" aria-hidden="true"></div>';
        const ta = el.querySelector('textarea');
        // con fórmulas, la nota se ve dibujada hasta que se pulsa: entonces sale su LaTeX, con el cursor al final
        el.querySelector('.cm-nota-vista').addEventListener('mousedown', (ev) => {
          ev.preventDefault();
          ta.focus({ preventScroll: true });
          ta.setSelectionRange(ta.value.length, ta.value.length);
        });
        ta.addEventListener('input', () => { colorear(ta); this.escribir(Number(el.dataset.k), ta.value); this.recoger(el, ta); this.pedir(); });
        ta.addEventListener('focus', () => { ta.setAttribute('aria-label', `Texto de la nota al pie ${Number(el.dataset.k) + 1}`); this.pedir(); });
        ta.addEventListener('blur', () => this.pedir());
        ta.addEventListener('keydown', (ev) => this.tecla(ev, el, ta));
        return el;
      }

      tecla(ev, el, ta) {
        const k = Number(el.dataset.k);
        const mod = ev.metaKey && !ev.altKey && !ev.ctrlKey;
        if (mod && (ev.key === 'z' || ev.key === 'Z')) {
          // un solo deshacer para todo el tema: el del editor
          ev.preventDefault();
          ev.stopPropagation();
          (ev.shiftKey ? CM.redo : CM.undo)(this.vista);
          this.refrescar(el, ta);
          this.pedir();
        } else if (mod && !ev.shiftKey && (ev.key === 'b' || ev.key === 'B' || ev.key === 'i' || ev.key === 'I')) {
          ev.preventDefault();
          ev.stopPropagation();
          const a = `\\${ev.key.toLowerCase() === 'b' ? 'textbf' : 'textit'}{`;
          const v = ta.value;
          const i = ta.selectionStart;
          const f = ta.selectionEnd;
          if (v.slice(i - a.length, i) === a && v[f] === '}') {
            ta.value = v.slice(0, i - a.length) + v.slice(i, f) + v.slice(f + 1);
            ta.setSelectionRange(i - a.length, f - a.length);
          } else {
            ta.value = v.slice(0, i) + a + v.slice(i, f) + '}' + v.slice(f);
            ta.setSelectionRange(i + a.length, f + a.length);
          }
          colorear(ta);
          this.escribir(k, ta.value);
          this.pedir();
        } else if (bordeDeLinea(ev, ta)) {
          ev.preventDefault();
          ev.stopPropagation();
        } else if (ev.key === 'Escape') {
          ev.preventDefault();
          ev.stopPropagation();
          this.volver(k);
        }
      }

      /** 0.58.3: si al pasar lo escrito al tema este ha cambiado algo más (un % escrito dentro de una nota para el agente pasa a \%,
       *  abajo), el área de texto lo recoge, con el cursor donde iba (detrás de lo escrito) */
      recoger(el, ta) {
        const n = this.nota(Number(el.dataset.k));
        if (!n) return;
        const { texto } = partirNota(this.vista.state.doc.sliceString(n.abre + 1, n.cierra));
        if (texto === ta.value) return;
        const d = diferencia(ta.value, texto);
        const mover = (x) => (x >= d.to ? x + d.insert.length - (d.to - d.from) : Math.min(x, d.from));
        const a = mover(ta.selectionStart);
        const b = mover(ta.selectionEnd);
        ta.value = texto;
        ta.setSelectionRange(a, b);
        colorear(ta);
      }

      refrescar(el, ta) {
        const n = this.nota(Number(el.dataset.k));
        if (!n) return;
        const { texto } = partirNota(this.vista.state.doc.sliceString(n.abre + 1, n.cierra));
        if (ta.value === texto) return;
        const p = Math.min(ta.selectionStart, texto.length);
        ta.value = texto;
        ta.setSelectionRange(p, p);
        colorear(ta);
      }

      escribir(k, valor) {
        const n = this.nota(k);
        if (!n) return;
        const doc = this.vista.state.doc;
        const viejo = doc.sliceString(n.abre + 1, n.cierra);
        const partida = partirNota(viejo);
        const { prefijo } = partida;
        let { sufijo } = partida;
        // 0.58.2: con un comentario en su último renglón, la } de una nota al pie de una sola línea pasa a la suya (el formato en
        // varias líneas, \footnote{% ⏎ texto ⏎ }, NOTAS.md, que no cambia el PDF): si no, el % se comería la } que la cierra, y con
        // ella todo lo de detrás
        const partes = valor.split('\n');
        const sangria = /^[ \t]*/.exec(doc.lineAt(n.desde).text)[0];
        if (!/\n/.test(sufijo) && conComentario(partes[partes.length - 1])) sufijo = `\n${sangria}${sufijo}`;
        const d = diferencia(viejo, prefijo + valor + sufijo);
        if (d.from === d.to && !d.insert) return;
        this.vista.dispatch({ changes: { from: n.abre + 1 + d.from, to: n.abre + 1 + d.to, insert: d.insert }, userEvent: 'input.type' });
      }

      enfocar(k) {
        const n = this.nota(k);
        if (!n) return;
        const el = this.elems.get(k);
        if (el) {
          el.querySelector('textarea').focus({ preventScroll: true });
          el.classList.remove('cm-nota-destello');
          void el.offsetWidth;
          el.classList.add('cm-nota-destello');
          return;
        }
        this.vista.dispatch({ effects: EditorView.scrollIntoView(n.desde, { y: 'center' }) });
        requestAnimationFrame(() => requestAnimationFrame(() => { const e2 = this.elems.get(k); if (e2) e2.querySelector('textarea').focus({ preventScroll: true }); }));
      }

      /** 0.57.6: el texto de la nota que contiene pos (la recién escrita con \\footnote e Intro o Tab: escritura.js), ya con el
       *  margen pintado otra vez: los elementos van por el número de la nota, que acaba de cambiar para las de detrás */
      enfocarEn(pos) {
        const est = this.vista.state.field(campoNotas, false);
        const k = est ? est.notas.findIndex((n) => pos > n.abre && pos <= n.cierra) : -1;
        if (k < 0) return false;
        this.vista.requestMeasure({ key: this, read: (v) => this.medir(v), write: (m) => { this.pintar(m); this.enfocar(k); } });
        return true;
      }

      volver(k) {
        const n = this.nota(k);
        this.vista.focus();
        if (n) this.vista.dispatch({ selection: EditorSelection.cursor(n.hasta) });
      }

      destroy() { this.capa.remove(); instancias.delete(this.vista); }
    });

    const notasEnMargen = [campoNotas, margen];

    // ------------------------------------------------ fórmulas dibujadas e imágenes
    // 0.58.2: cada fórmula lleva la firma de su renglón (cuándo cambió por última vez y qué fórmulas suyas se ven dibujadas), y
    // CodeMirror solo reutiliza su dibujo si la firma es la misma: cuando cambia el renglón, todas las suyas se dibujan de nuevo.
    // Al borrar texto delante de una fórmula de un párrafo con varias, las de detrás se movían a la izquierda pero alguna se
    // seguía pintando en su sitio viejo, con su hueco nuevo en blanco, hasta pulsar en ella (el usuario, 23/12/2026, 12:42, con
    // un vídeo en 3.A.20). [Probable] WebKit no pone al día la capa de un elemento con position:relative que se mueve dentro
    // de un renglón, y el .base de KaTeX lo es; con un dibujo nuevo, la capa también lo es. Las de los demás renglones, igual
    class Formula extends WidgetType {
      constructor(src, bloque, vista, firma) { super(); this.src = src; this.bloque = bloque; this.vista = vista; this.firma = firma; }
      eq(o) { return o.src === this.src && o.bloque === this.bloque && o.vista === this.vista && o.firma === this.firma; }
      toDOM() {
        const s = document.createElement('span');
        s.className = `cm-mates ${this.vista ? 'cm-mates-vista' : this.bloque ? 'cm-mates-bloque' : 'cm-mates-linea'}`;
        s.innerHTML = window.LatexHTML.mates(this.src, this.bloque);
        if (this.vista) s.setAttribute('aria-hidden', 'true');
        else s.title = 'Pulsa para ver y cambiar su LaTeX';
        return s;
      }
      get estimatedHeight() { return this.bloque ? 54 : -1; }
      ignoreEvent() { return false; }
    }

    class Figura extends WidgetType {
      constructor(nombre) { super(); this.nombre = nombre; }
      eq(o) { return o.nombre === this.nombre; }
      toDOM(vista) {
        const s = document.createElement('span');
        s.className = 'cm-figura';
        s.innerHTML = window.LatexHTML.imagen(this.nombre, { base: opciones.base || '' });
        const medir = () => vista.requestMeasure();
        const img = s.querySelector('img');
        if (img) { img.addEventListener('load', medir); img.addEventListener('error', () => setTimeout(medir, 0)); }
        return s;
      }
      get estimatedHeight() { return 320; }
      ignoreEvent() { return false; }
    }

    const escanear = (st) => {
      const t = textoDe(st.doc);
      const k = t.indexOf('\\begin{document}');
      const items = buscarMates(t, k < 0 ? 0 : k + 16);
      const notas = st.field(campoNotas, false);   // con las notas en el margen, sus fórmulas se ven allí
      return notas ? fueraDeNotas(items, notas.notas) : items;
    };

    // dibujada si el cursor no la toca; si la toca, su LaTeX y, las de bloque, el dibujo debajo. 0.57.3: con una selección, solo
    // la que toca su ancla (donde empezó) o tiene dentro su otro extremo; las que la selección cubre enteras siguen dibujadas, así
    // que seleccionar, arrastrando o con ⇧, ya no cambia el largo de los renglones ni mueve el texto (el usuario, 23/12/2026,
    // 10:29: «Al seleccionar el texto, su disposición se reconfigura»). APP.md §8, «Fórmulas e imágenes en LaTeX»
    const tocaLa = (r, it) => (r.empty
      ? r.from >= it.desde && r.from <= it.hasta
      : (r.anchor >= it.desde && r.anchor <= it.hasta) || (r.head > it.desde && r.head < it.hasta));
    // 0.58.2: los renglones con fórmulas (las líneas del fichero que cada una ocupa, juntas si una fórmula de bloque las une) y
    // su generación: la de antes si el cambio no los toca (movidos con él), una nueva si los toca. Se hace a cada cambio del
    // texto, sin leer el texto de los renglones: solo dónde están y dónde ha cambiado
    let generacion = 0;
    const agrupar = (st, items, previo, cambios) => {
      const t = textoDe(st.doc);
      const grupos = [];
      let g = null;
      for (const it of items) {
        if (g && it.desde <= g.to) {   // en el mismo renglón
          if (it.hasta > g.to) { const f = t.indexOf('\n', it.hasta); g.to = f < 0 ? t.length : f; }
        } else {
          const f = t.indexOf('\n', Math.max(it.desde, it.hasta));
          g = { from: t.lastIndexOf('\n', it.desde - 1) + 1, to: f < 0 ? t.length : f, gen: 0, vistas: '' };
          grupos.push(g);
        }
        it.grupo = g;
      }
      // la generación de cada uno: la de antes si el cambio no lo toca (el mismo renglón, movido con el cambio), si no, nueva
      const tocados = [];
      if (cambios) cambios.iterChangedRanges((fA, tA, fB, tB) => tocados.push([fB, tB]));
      const mover = (x, lado) => (cambios ? cambios.mapPos(x, lado) : x);
      let k = 0;
      let j = 0;
      let desdeViejo = previo && previo.length ? mover(previo[0].from, -1) : 0;
      for (const gr of grupos) {
        while (k < tocados.length && tocados[k][1] < gr.from) k++;
        let gen = 0;
        if (!(k < tocados.length && tocados[k][0] <= gr.to) && previo) {
          while (j < previo.length && desdeViejo < gr.from) { j++; if (j < previo.length) desdeViejo = mover(previo[j].from, -1); }
          if (j < previo.length && desdeViejo === gr.from && mover(previo[j].to, 1) === gr.to) gen = previo[j].gen;
        }
        gr.gen = gen || ++generacion;
      }
      return grupos;
    };
    const decorarMates = (st, items) => {
      const sel = st.selection.ranges;
      const lista = [];
      // qué se ve de cada una (dibujada, su LaTeX, o su LaTeX con el dibujo debajo), y, con eso, la firma de su renglón
      for (const it of items) {
        it.ve = it.tipo === 'figura' || !it.src.trim() ? '' : sel.some((r) => tocaLa(r, it)) ? (it.bloque ? 'v' : 'l') : 'd';
        if (it.grupo) it.grupo.vistas = '';
      }
      for (const it of items) if (it.grupo) it.grupo.vistas += it.ve || '-';
      for (const it of items) {
        if (it.tipo === 'figura') {
          // las figuras, como siempre: no llevan nada con position:relative, y dibujarlas de nuevo volvería a cargar la imagen
          it.deco = it.deco || Decoration.widget({ widget: new Figura(it.nombre), side: 1 });
          lista.push([it.hasta, it.hasta, it.deco]);
          continue;
        }
        if (!it.ve || it.ve === 'l') continue;
        const firma = it.grupo ? `${it.grupo.gen}:${it.grupo.vistas}` : '';
        if (it.ve === 'v') {
          if (!it.decoVista || it.firmaVista !== firma) {
            it.decoVista = Decoration.widget({ widget: new Formula(it.src, true, true, firma), side: 1 });
            it.firmaVista = firma;
          }
          lista.push([it.hasta, it.hasta, it.decoVista]);
          continue;
        }
        if (!it.deco || it.firma !== firma) {
          it.deco = Decoration.replace({ widget: new Formula(it.src, it.bloque, false, firma) });
          it.firma = firma;
        }
        lista.push([it.desde, it.hasta, it.deco]);
      }
      lista.sort((x, y) => x[0] - y[0] || x[2].startSide - y[2].startSide || x[1] - y[1]);
      const b = new RangeSetBuilder();
      for (const [d, h, deco] of lista) b.add(d, h, deco);
      return b.finish();
    };

    const campoMates = StateField.define({
      create(st) { const items = escanear(st); const grupos = agrupar(st, items, null, null); return { items, grupos, decos: decorarMates(st, items) }; },
      update(v, tr) {
        if (tr.docChanged || tr.reconfigured) {
          const items = escanear(tr.state);
          const grupos = agrupar(tr.state, items, v.grupos, tr.docChanged ? tr.changes : null);
          return { items, grupos, decos: decorarMates(tr.state, items) };
        }
        if (tr.selection) return { items: v.items, grupos: v.grupos, decos: decorarMates(tr.state, v.items) };
        return v;
      },
      provide: (f) => EditorView.decorations.from(f, (v) => v.decos),
    });
    const compartimento = new Compartment();
    let conMargen = sitio.clientWidth >= ANCHO_MARGEN;
    sitio.classList.toggle('sin-margen', !conMargen);

    // ------------------------------------------------ colores: títulos en negrita, notas de color con su color
    // títulos y órdenes de bloque en carmesí y negrita; el título, en negrita (en cursiva en \paragraph);
    // lo de dentro de \textbf, \textit, \emph y \underline, como se verá
    const RX_ESTILO = new RegExp(`\\\\(section|subsection|subsubsection|paragraph|anexo|${LISTA_BLOQUE}|textbf|textit|emph|underline)(?![A-Za-z])`, 'g');
    const MARCAS = {};
    for (const c of ['cm-estructura', 'cm-tit-negrita', 'cm-tit-cursiva', 'cm-negrita', 'cm-cursiva', 'cm-subrayado']) MARCAS[c] = Decoration.mark({ class: c });
    const estilos = ViewPlugin.fromClass(class {
      constructor(v) { this.decorations = this.calcular(v); }
      update(u) { if (u.docChanged || u.viewportChanged) this.decorations = this.calcular(u.view); }
      calcular(vista) {
        const st = vista.state;
        const { cierre, cierreCorchete } = window.LatexHTML;
        const marcas = new Map();
        for (const { from, to } of vista.visibleRanges) {
          const ini = Math.max(0, from - 2000);
          const texto = st.sliceDoc(ini, Math.min(st.doc.length, to + 500));
          RX_ESTILO.lastIndex = 0;
          let m;
          while ((m = RX_ESTILO.exec(texto))) {
            if (enComentario(texto, m.index)) continue;
            const orden = m[1];
            const a = ini + m.index;
            let p = m.index + m[0].length;
            if (NIVEL_TIT[orden] || orden in ARGS_BLOQUE) {
              marcas.set(`${a}:o`, [a, a + m[0].length, 'cm-estructura']);
              if (!NIVEL_TIT[orden]) continue;
              if (texto[p] === '*') { marcas.set(`${a}:o`, [a, a + m[0].length + 1, 'cm-estructura']); p++; }
              p = blanco(texto, p);
              if (texto[p] === '[') { const c = cierreCorchete(texto, p); if (c < 0) continue; p = blanco(texto, c + 1); }
              if (texto[p] !== '{') continue;
              const c = cierre(texto, p);
              if (c > p + 1) marcas.set(`${ini + p + 1}:t`, [ini + p + 1, ini + c, orden === 'paragraph' ? 'cm-tit-cursiva' : 'cm-tit-negrita']);
              continue;
            }
            p = blanco(texto, p);
            if (texto[p] !== '{') continue;
            const c = cierre(texto, p);
            if (c < 0 || c <= p + 1) continue;
            const cls = orden === 'textbf' ? 'cm-negrita' : orden === 'underline' ? 'cm-subrayado' : 'cm-cursiva';
            marcas.set(`${ini + p + 1}:${cls}`, [ini + p + 1, ini + c, cls]);
          }
        }
        const lista = [...marcas.values()].sort((x, y) => x[0] - y[0] || y[1] - x[1]);
        const b = new RangeSetBuilder();
        for (const [d, h, cls] of lista) b.add(d, h, MARCAS[cls]);
        return b.finish();
      }
    }, { decorations: (v) => v.decorations });

    // una línea de aire antes y después de títulos y órdenes de bloque, solo a la vista (si en el fichero no hay ya una línea en blanco)
    class Aire extends WidgetType {
      eq() { return true; }
      toDOM() { const d = document.createElement('div'); d.className = 'cm-aire'; d.setAttribute('aria-hidden', 'true'); return d; }
      get estimatedHeight() { return 21; }
      ignoreEvent() { return true; }
    }
    const AIRE_ANTES = Decoration.widget({ widget: new Aire(), block: true, side: -1 });
    const AIRE_DESPUES = Decoration.widget({ widget: new Aire(), block: true, side: 1 });
    const RX_LINEA_BLOQUE = new RegExp(`^[ \\t]*\\\\(section|subsection|subsubsection|paragraph|anexo|${LISTA_BLOQUE})(?![A-Za-z])`, 'gm');
    const calcularAire = (st) => {
      const doc = st.doc;
      const t = textoDe(doc);
      const b = new RangeSetBuilder();
      const k = t.indexOf('\\begin{document}');
      if (k < 0) return b.finish();
      const vacia = (n) => n < 1 || n > doc.lines || !doc.line(n).text.trim();
      // donde empieza un pliegue no va aire: el pliegue queda a continuación del título
      const plegados = new Set();
      CM.foldedRanges(st).between(k, doc.length, (a) => { plegados.add(a); });
      let conAireDespues = -1;
      RX_LINEA_BLOQUE.lastIndex = k;
      let m;
      while ((m = RX_LINEA_BLOQUE.exec(t))) {
        const orden = m[1];
        const nombreFin = m.index + m[0].length;
        const n = NIVEL_TIT[orden] ? 1 : ARGS_BLOQUE[orden];
        const fin = n ? finArgumentos(t, nombreFin, n) : nombreFin;
        const l1 = doc.lineAt(m.index);
        let l2 = doc.lineAt(Math.max(nombreFin, fin));
        while (l2.number < doc.lines && /^\s*\\label\{/.test(doc.line(l2.number + 1).text)) l2 = doc.line(l2.number + 1);   // su \label va con él
        if (!vacia(l1.number - 1) && conAireDespues !== l1.number - 1) b.add(l1.from, l1.from, AIRE_ANTES);
        if (!vacia(l2.number + 1) && !plegados.has(l2.to)) { b.add(l2.to, l2.to, AIRE_DESPUES); conAireDespues = l2.number; }
        RX_LINEA_BLOQUE.lastIndex = Math.max(RX_LINEA_BLOQUE.lastIndex, l2.to);
      }
      return b.finish();
    };
    const cambiaPliegue = (tr) => tr.effects.some((e) => e.is(CM.foldEffect) || e.is(CM.unfoldEffect));
    const campoAire = StateField.define({
      create: (st) => calcularAire(st),
      update: (v, tr) => (tr.docChanged || cambiaPliegue(tr) ? calcularAire(tr.state) : v),
      provide: (f) => EditorView.decorations.from(f),
    });

    // 0.56.1: la nota a la que lleva su botón de «Notas de color» (siguienteColor), iluminada un momento en vez de
    // seleccionada: con el guardado solo, una nota entera seleccionada se cambiaba toda por lo primero que se escribiera
    const destello = CM.StateEffect.define();
    const campoDestello = StateField.define({
      create: () => Decoration.none,
      update(v, tr) {
        v = v.map(tr.changes);
        for (const ef of tr.effects) {
          if (!ef.is(destello)) continue;
          const r = ef.value;
          v = r && r.hasta > r.desde ? Decoration.set([Decoration.mark({ class: 'cm-destello', attributes: { 'data-nota': r.color } }).range(r.desde, r.hasta)]) : Decoration.none;
        }
        return v;
      },
      provide: (f) => EditorView.decorations.from(f),
    });

    // ------------------------------------------------ notas de color (\textcolor{color}{…}) y notas para el agente (\agente{…})
    // 0.58.2: se buscan en el documento entero cada vez que cambia algo que puede cambiarlas (si no, solo se mueven con el texto)
    // y CodeMirror pinta lo que se ve. Hasta la 0.58.1 se buscaban en cada trozo a la vista, desde 3000 caracteres antes: las
    // notas al pie (que se escriben en el margen) parten lo que se ve en trozos, y una nota larga con notas al pie dentro perdía
    // su color a partir de la primera (el usuario, 23/12/2026, con un vídeo: una nota de 35 líneas en 3.B.9). 0.58.3: las notas
    // para el agente, como las lee main/extension/notasClaude.js (como TeX): la nota entera en magenta, de «\agente{» a su }, aunque
    // tenga párrafos, notas al pie o títulos, y una dentro de otra igual; «\agente{» y su }, atenuados. Una nota sin cerrar no pinta
    // el resto del tema: solo su «\agente{», subrayado en rojo; y una con párrafos dentro de \textbf, \emph o un título, también
    // subrayada. El porqué, al pasar el ratón (ESCRITURA.md, «Notas para el agente»)
    const marcasColor = new Map();
    const marcaColor = (cls, color, titulo) => {
      const clave = `${cls}:${color}:${titulo || ''}`;
      if (!marcasColor.has(clave)) {
        // lo escrito justo dentro de las llaves es de la nota (para cuando solo se mueven)
        const attributes = titulo ? { 'data-nota': color, title: titulo } : { 'data-nota': color };
        marcasColor.set(clave, Decoration.mark({ class: cls, attributes, inclusive: /(^| )cm-nc( |$)/.test(cls) }));
      }
      return marcasColor.get(clave);
    };
    const escapada = (t, i) => { let n = 0; while (i - 1 - n >= 0 && t.charCodeAt(i - 1 - n) === 92) n++; return n % 2 === 1; };
    const RX_TEXTCOLOR = /\\textcolor\s*\{\s*([A-Za-z]+)\s*\}\s*\{/g;
    const RX_BLANCA = /\n[ \t]*\n/g;
    /** La } que cierra la { de i: con notasClaude.js, saltando también la dirección de un \\href (sus % no son comentarios: con
     *  el cierre de siempre, una nota con un enlace con % no se cerraba) */
    const cierreDe = (t, i) => { const NC = window.LatexHTML.notasClaude(); return NC ? NC.cierreTeX(t, i) : window.LatexHTML.cierre(t, i); };
    const AVISO = () => window.LatexHTML.AVISO_AGENTE || {};
    function calcularColor(st) {
      const t = textoDe(st.doc);
      const antiguas = [];
      RX_TEXTCOLOR.lastIndex = 0;
      let m;
      while ((m = RX_TEXTCOLOR.exec(t))) {
        const color = m[1];
        if (!notasInfo[color] || escapada(t, m.index) || enComentario(t, m.index)) continue;
        const abre = m.index + m[0].length - 1;
        let fin = cierreDe(t, abre);
        if (fin < 0) {   // sin cerrar (se está escribiendo): hasta el final del párrafo
          RX_BLANCA.lastIndex = abre;
          const b = RX_BLANCA.exec(t);
          fin = b ? b.index : t.length;
        }
        antiguas.push(marcaColor('cm-nc-orden', color).range(m.index, abre + 1));
        if (fin > abre + 1) antiguas.push(marcaColor('cm-nc', color).range(abre + 1, fin));
      }
      const NC = window.LatexHTML.notasClaude();
      const agente = [];
      if (NC && t.indexOf('\\agente') >= 0) {
        const notas = NC.buscar(t);
        // los avisos, con los de notasClaude.js (solo si hace falta: leer el tema otra vez cuesta lo mismo que lo de arriba)
        const avisos = new Map();
        if (notas.some((n) => !n.cerrada || (n.parrafo && n.corta))) for (const a of NC.avisos(t)) avisos.set(a.desde, a.tipo);
        for (const n of notas) {
          const aviso = avisos.get(n.abre[0]) || (n.cerrada ? null : 'sin-cerrar');
          agente.push(marcaColor(`cm-agente-orden${aviso ? ' cm-agente-mal' : ''}`, 'magenta', aviso ? AVISO()[aviso] : '').range(n.abre[0], n.abre[1]));
          if (!n.cerrada) continue;
          if (n.contenido.hasta > n.contenido.desde) agente.push(marcaColor('cm-nc cm-agente', 'magenta').range(n.contenido.desde, n.contenido.hasta));
          agente.push(marcaColor('cm-agente-orden', 'magenta').range(n.cierra[0], n.cierra[1]));
        }
      }
      return { antiguas: Decoration.set(antiguas, true), agente: Decoration.set(agente, true), mapeado: false };
    }
    /** ¿Puede este cambio cambiar las notas? Si escribe o borra \\ { } % [ ] o un salto de línea; si escribe o borra justo detrás
     *  del nombre de una orden (\agent|e, \textbf → \footnote), entre \agente y su llave o en el color de un \textcolor{…}; si
     *  escribe dentro de unas llaves vacías (una nota recién hecha, \agente{}: sin nada dentro no hay color que crezca); o si deja
     *  una línea en blanco o la llena (los párrafos de una nota). Si no (escribir de corrido, también dentro de una nota), basta con
     *  mover las que hay: en un tema de 1,25 MB, leerlas otra vez cuesta unos 15 ms. Por si se escapa algo, a los 0,4 s de dejar de
     *  escribir se leen igual (relojColor, abajo) */
    const RX_DELICADO = /[\\{}%\n[\]]/;
    const RX_JUNTO_A_ORDEN = /\\[A-Za-z]*$|\\agente[ \t]*$|\\textcolor\s*\{[A-Za-z ]*$/;
    const cambiaNotas = (tr) => {
      let si = false;
      const a = tr.startState.doc;
      const b = tr.state.doc;
      tr.changes.iterChanges((fA, tA, fB, tB, ins) => {
        if (si) return;
        if (RX_DELICADO.test(a.sliceString(fA, tA)) || RX_DELICADO.test(ins.toString())) { si = true; return; }
        if (RX_JUNTO_A_ORDEN.test(b.sliceString(Math.max(0, fB - 60), fB))) { si = true; return; }
        if (fA === tA && a.sliceString(Math.max(0, fA - 1), fA + 1) === '{}') { si = true; return; }
        const la = a.lineAt(fA).text;
        const lb = b.lineAt(fB).text;
        if (!la.trim() !== !lb.trim()) si = true;
      });
      return si;
    };
    const recalcularColor = CM.StateEffect.define();
    const campoColor = StateField.define({
      create: (st) => calcularColor(st),
      update(v, tr) {
        if (tr.effects.some((e) => e.is(recalcularColor)) || (tr.docChanged && cambiaNotas(tr))) return calcularColor(tr.state);
        if (!tr.docChanged) return v;
        return { antiguas: v.antiguas.map(tr.changes), agente: v.agente.map(tr.changes), mapeado: true };
      },
      provide: (f) => [EditorView.decorations.from(f, (v) => v.antiguas), EditorView.decorations.from(f, (v) => v.agente)],
    });
    // si lo último solo se movió, a los 0,4 s sin escribir se leen otra vez (una vez por pausa, no por tecla)
    const relojColor = ViewPlugin.fromClass(class {
      constructor(v) { this.v = v; this.reloj = null; }
      update(u) {
        if (!u.docChanged) return;
        clearTimeout(this.reloj);
        this.reloj = null;
        if (!u.state.field(campoColor).mapeado) return;
        const leer = () => {
          this.reloj = null;
          if (!this.v.dom.isConnected || !this.v.state.field(campoColor).mapeado) return;
          if (this.v.composing) { this.reloj = setTimeout(leer, 400); return; }
          this.v.dispatch({ effects: recalcularColor.of(null) });
        };
        this.reloj = setTimeout(leer, 400);
      }
      destroy() { clearTimeout(this.reloj); }
    });

    // 0.58.3: al escribir, pegar o soltar texto dentro de una nota para el agente, un % suelto pasa a \% (dentro de una nota, un %
    // es un comentario: se comería el resto del renglón y, con él, la } que la cierra; ESCRITURA.md). En el mismo cambio, así un ⌘Z
    // lo deshace todo; nunca al deshacer o rehacer, ni en lo que escriben las ayudas (⌃C deja los comentarios como estaban). También
    // lo escrito en el margen de las notas al pie, que pasa por aquí (recoger lo devuelve a su área de texto)
    const porcentajes = EditorState.transactionFilter.of((tr) => {
      if (!tr.docChanged || !(tr.isUserEvent('input.type') || tr.isUserEvent('input.paste') || tr.isUserEvent('input.drop') || tr.isUserEvent('move.drop'))) return tr;
      const NC = window.LatexHTML.notasClaude();
      if (!NC) return tr;
      const rangos = [];
      tr.changes.iterChanges((fA, tA, fB, tB, ins) => { if (tB > fB && ins.toString().indexOf('%') >= 0) rangos.push([fB, tB]); });
      if (!rangos.length) return tr;
      const t = tr.newDoc.toString();
      if (t.indexOf('\\agente') < 0) return tr;
      const barras = [];
      for (const [a, b] of rangos) {
        const r = NC.escaparPorcentajes(t, a, b);
        if (!r) continue;
        // r.texto es lo de [desde, hasta) con una \ delante de cada % que la necesita: solo esas barras
        for (let i = r.desde, k = 0; k < r.texto.length; k++) {
          if (i < r.hasta && r.texto[k] === t[i]) { i++; continue; }
          barras.push({ from: i, insert: '\\' });
        }
      }
      return barras.length ? [tr, { changes: barras, sequential: true }] : tr;
    });

    // ------------------------------------------------ preámbulo plegado
    let cacheDoc = null;
    let cacheRango = null;
    const preambulo = (st) => {
      if (st.doc !== cacheDoc) { cacheDoc = st.doc; cacheRango = rangoPreambulo(st.doc.sliceString(0, Math.min(st.doc.length, 250000))); }
      return cacheRango;
    };
    const RX_TIT_LINEA = /^[ \t]*\\(section|subsection|subsubsection|paragraph|anexo)\*?(?![A-Za-z])/;
    const RX_FIN_APARTADO = /^[ \t]*\\(section|subsection|subsubsection|paragraph|anexo|MyBibliography)(?![A-Za-z])|\\end\{document\}/gm;
    const RX_PLIEGUE_EN = /\\begin\s*\{([^}]+)\}|\\(puntosclave|modificaciones|footnote)(?![A-Za-z])/g;
    const plegable = CM.foldService.of((st, desde, hasta) => {
      if (desde < 250000) {
        const r = preambulo(st);
        if (r && r.from >= desde && r.from <= hasta) return r;
      }
      const linea = st.doc.sliceString(desde, hasta);
      const t = textoDe(st.doc);
      // un apartado: hasta el siguiente del mismo nivel o superior
      const mt = RX_TIT_LINEA.exec(linea);
      if (mt) {
        const nivel = NIVEL_TIT[mt[1]];
        RX_FIN_APARTADO.lastIndex = hasta;
        let fin = t.length;
        let m;
        while ((m = RX_FIN_APARTADO.exec(t))) {
          const n = m[1] ? (m[1] === 'MyBibliography' ? 1 : NIVEL_TIT[m[1]]) : 0;
          if (n <= nivel && !enComentario(t, m.index + m[0].indexOf('\\'))) { fin = m.index; break; }
        }
        let p = fin;
        while (p > hasta && /\s/.test(t[p - 1])) p--;
        return p > hasta ? { from: hasta, to: p } : null;
      }
      // un entorno, \puntosclave{…}, \modificaciones{…} o una nota al pie en línea
      RX_PLIEGUE_EN.lastIndex = 0;
      let m;
      while ((m = RX_PLIEGUE_EN.exec(linea))) {
        if (enComentario(linea, m.index)) break;
        const abs = desde + m.index;
        if (m[1]) {
          const env = m[1].trim();
          if (ENTORNOS_SIN_PLIEGUE.test(env)) continue;
          const fin = finEntornoEn(t, abs + m[0].length, env);
          if (fin > hasta) return { from: hasta, to: fin };
          continue;
        }
        if (m[2] === 'footnote' && st.field(campoNotas, false)) continue;   // en el margen ya va recogida
        const a = abs + m[0].length;
        if (t[a] !== '{') continue;
        const c = window.LatexHTML.cierre(t, a);
        if (c > hasta) return { from: a + 1, to: c };
      }
      return null;
    });

    // ------------------------------------------------ teclas
    const envolver = (orden) => (vista) => {
      const a = `\\${orden}{`;
      const st = vista.state;
      vista.dispatch(st.changeByRange((r) => {
        if (st.sliceDoc(r.from - a.length, r.from) === a && st.sliceDoc(r.to, r.to + 1) === '}') {
          return { changes: [{ from: r.from - a.length, to: r.from }, { from: r.to, to: r.to + 1 }], range: EditorSelection.range(r.from - a.length, r.to - a.length) };
        }
        return { changes: [{ from: r.from, insert: a }, { from: r.to, insert: '}' }], range: EditorSelection.range(r.from + a.length, r.to + a.length) };
      }), { userEvent: 'input', scrollIntoView: true });
      return true;
    };

    // ------------------------------------------------ aspecto
    const estilo = CM.HighlightStyle.define([
      { tag: CM.tags.tagName, color: 'var(--r-cmd)' },
      { tag: CM.tags.atom, color: 'var(--r-ent)' },
      { tag: CM.tags.keyword, color: 'var(--r-mat)' },
      { tag: CM.tags.special(CM.tags.variableName), color: 'var(--r-mat)' },
      { tag: CM.tags.number, color: 'var(--r-mat)' },
      { tag: CM.tags.comment, color: 'var(--gris-claro)', fontStyle: 'italic' },
      { tag: CM.tags.bracket, color: 'var(--gris-claro)' },
    ]);
    const tema = EditorView.theme({
      '&': { height: '100%', color: 'var(--tinta)', backgroundColor: 'transparent' },
      '&.cm-focused': { outline: 'none' },
      '.cm-scroller': { fontFamily: 'var(--mono)', fontSize: '13px', lineHeight: '21px', paddingRight: 'var(--cm-hueco)' },
      '.cm-content': { flex: '0 1 var(--cm-medida)', marginRight: 'auto', padding: '26px 0 45vh', caretColor: 'var(--tinta)' },
      '.cm-gutters': { marginLeft: 'auto', paddingLeft: '18px', backgroundColor: 'transparent', border: 'none', color: 'var(--gris-claro)' },
      '.cm-lineNumbers .cm-gutterElement': { minWidth: '4ch', padding: '0 6px 0 0', fontSize: '11px', fontVariantNumeric: 'tabular-nums' },
      '.cm-activeLineGutter': { backgroundColor: 'transparent', color: 'var(--gris)' },
      '.cm-foldGutter .cm-gutterElement': { width: '16px', padding: '0 2px', cursor: 'pointer' },
      '.cm-cursor, .cm-dropCursor': { borderLeft: '1.5px solid var(--tinta)' },
      '&.cm-focused > .cm-scroller > .cm-selectionLayer .cm-selectionBackground': { backgroundColor: 'var(--cm-seleccion)' },
      '.cm-selectionBackground': { backgroundColor: 'var(--cm-seleccion-fuera)' },
      '.cm-selectionMatch': { backgroundColor: 'var(--cm-coincide)' },
      '&.cm-focused .cm-matchingBracket': { backgroundColor: 'var(--cm-coincide)', color: 'inherit' },
      '&.cm-focused .cm-nonmatchingBracket': { backgroundColor: 'transparent', color: 'var(--error)' },
      '.cm-searchMatch': { backgroundColor: 'var(--cm-busca)', borderRadius: '2px' },
      '.cm-searchMatch.cm-searchMatch-selected': { backgroundColor: 'var(--cm-busca-actual)' },
      '.cm-panels': { backgroundColor: 'var(--papel)', color: 'var(--tinta)', fontFamily: 'var(--sans)' },
      '.cm-panels.cm-panels-top': { borderBottom: '1px solid var(--linea)' },
      '.cm-panel.cm-search': { padding: '8px 40px 8px 20px', fontSize: '12.5px' },
      '.cm-panel.cm-search label': { fontSize: '12px', color: 'var(--gris)' },
      '.cm-panel.cm-search [name=close]': { right: '14px', top: '8px', fontSize: '16px', color: 'var(--gris)' },
      '.cm-textfield': { fontSize: '12.5px', padding: '3px 8px', border: '1px solid var(--linea)', borderRadius: '6px', backgroundColor: 'transparent' },
      '.cm-textfield:focus': { outline: 'none', borderColor: 'var(--acento)' },
      '.cm-button': { fontSize: '12px', padding: '3px 10px', border: '1px solid var(--linea)', borderRadius: '6px', backgroundImage: 'none', backgroundColor: 'transparent' },
      '.cm-button:hover': { backgroundColor: 'var(--realce)' },
    });

    let silencio = false;   // cambios hechos desde fuera (ponerTexto, reiniciar): no cuentan como escritos aquí
    const anotar = (t) => { if (opciones.anotar) opciones.anotar(t); };   // 0.56.1: el registro del Editor (solo cuentas)
    const extensiones = () => [
      CM.lineNumbers(),
      CM.foldGutter({
        markerDOM(abierto) {
          const s = document.createElement('span');
          s.className = `cm-marca-pliegue${abierto ? '' : ' cerrado'}`;
          s.innerHTML = abierto
            ? '<svg viewBox="0 0 12 12" width="10" height="10" aria-hidden="true"><path d="M3 4.5l3 3 3-3" fill="none" stroke="currentColor" stroke-width="1.4" stroke-linecap="round" stroke-linejoin="round"/></svg>'
            : '<svg viewBox="0 0 12 12" width="10" height="10" aria-hidden="true"><path d="M4.5 3l3 3-3 3" fill="none" stroke="currentColor" stroke-width="1.4" stroke-linecap="round" stroke-linejoin="round"/></svg>';
          s.title = abierto ? 'Plegar' : 'Desplegar';
          return s;
        },
      }),
      CM.highlightActiveLineGutter(),
      CM.history(),
      CM.drawSelection(),
      CM.dropCursor(),
      CM.highlightSpecialChars(),
      CM.rectangularSelection(),
      EditorView.lineWrapping,
      CM.StreamLanguage.define(CM.stex),
      CM.syntaxHighlighting(estilo),
      CM.bracketMatching(),
      CM.highlightSelectionMatches(),
      CM.search({ top: true }),
      EditorState.phrases.of(FRASES),
      CM.indentUnit.of('    '),
      plegable,
      CM.codeFolding({
        preparePlaceholder: (st, r) => {
          const pre = preambulo(st);
          return { lineas: st.doc.lineAt(r.to).number - st.doc.lineAt(r.from).number, preambulo: !!pre && pre.from === r.from && pre.to === r.to };
        },
        placeholderDOM(vista, alPulsar, info) {
          const b = document.createElement('button');
          b.type = 'button';
          b.className = info.preambulo ? 'cm-pliegue' : 'cm-pliegue cm-pliegue-corto';
          b.textContent = info.preambulo ? `Preámbulo plegado (${info.lineas} líneas)`
            : `⋯${info.lineas > 0 ? ` ${info.lineas} ${info.lineas === 1 ? 'línea' : 'líneas'}` : ''}`;
          b.title = 'Pulsa para desplegar';
          b.onclick = alPulsar;
          return b;
        },
      }),
      compartimento.of(conMargen ? notasEnMargen : []),
      campoMates,
      campoAire,
      campoDestello,
      estilos,
      campoColor,
      relojColor,
      porcentajes,
      tema,
      opciones.escritura || [],   // ayudas de escritura (js/escritura.js), con prioridad sobre las teclas de abajo
      keymap.of([
        { key: 'Mod-b', run: envolver('textbf') },
        { key: 'Mod-i', run: envolver('textit') },
        ...CM.searchKeymap,
        ...CM.historyKeymap,
        ...CM.defaultKeymap,
        CM.indentWithTab,
      ]),
      EditorView.contentAttributes.of({ spellcheck: 'false', autocapitalize: 'off', autocorrect: 'off', 'aria-label': 'LaTeX del tema' }),
      EditorView.updateListener.of((u) => {
        if (u.docChanged && !silencio && opciones.alCambiar) opciones.alCambiar();
        // 0.56.1: texto movido arrastrándolo con el ratón (se nota poco y cambia el tema): al registro, solo cuántos caracteres
        for (const tr of u.transactions) {
          if (!tr.isUserEvent('move.drop')) continue;
          let n = 0;
          tr.changes.iterChanges((a, b, c, d, ins) => { n += ins.length; });
          anotar(`texto movido arrastrándolo con el ratón (${n} caracteres)`);
        }
      }),
    ];

    const vista = new EditorView({ state: EditorState.create({ doc: textoInicial, extensions: extensiones() }), parent: sitio });
    const plegar = () => { const r = preambulo(vista.state); if (r) vista.dispatch({ effects: CM.foldEffect.of(r) }); };
    plegar();
    if (opciones.alDesplazar) vista.scrollDOM.addEventListener('scroll', opciones.alDesplazar, { passive: true });

    // ------------------------------------------------ 0.56.1: arrastrar para seleccionar, solo con el botón pulsado
    // CodeMirror acaba una selección con el ratón (su MouseSelection) al soltar el botón o al moverse el ratón sin él; mientras
    // dura, la punta de la selección sigue al puntero y, cerca del borde, el texto se desplaza solo. En la app se la vio seguir
    // así con el botón suelto (22/12/2026, vídeo del usuario): se le había escapado ese final. Aquí la acaba también cualquier
    // otra señal de que el botón no está pulsado: un movimiento sin él, soltarlo en cualquier sitio, el menú contextual, el
    // final de arrastrar texto, la ventana sin el foco y la página oculta. Con el puntero quieto no llega ninguna, así que
    // sigue hasta que se mueve (preguntar al Mac por el botón, que lo cubriría, quedó para si vuelve a pasar: el usuario,
    // 22/12/2026 a las 23:34, «Esto creo que es excesivo por ahora»). Lo que se acaba así y los arrastres largos van al
    // registro del Editor, solo con cuentas: son la pista si vuelve a pasar (main/APP.md §8, «Arrastrar para seleccionar»)
    const arrastre = { desde: 0 };
    const vivo = () => (vista.inputState && vista.inputState.mouseSelection) || null;
    const lineasSel = () => {
      const s = vista.state.selection.main;
      return s.empty ? 0 : vista.state.doc.lineAt(s.to).number - vista.state.doc.lineAt(s.from).number + 1;
    };
    /** Acaba el arrastre que siga vivo; al registro, si ha durado más que un clic */
    function acabarArrastre(porque) {
      const ms = vivo();
      if (!ms) return;
      ms.destroy();
      const dura = Date.now() - arrastre.desde;
      if (dura >= 400) anotar(`arrastre con el ratón acabado por ${porque}, a los ${dura} ms (selección de ${lineasSel()} líneas)`);
    }
    /** Al soltar el botón: si CodeMirror no se enteró, se acaba; si se enteró y el arrastre fue largo, al registro (la otra
     *  pista: el botón pulsado de verdad tanto rato, como con el arrastre con tres dedos del trackpad) */
    function alSoltar() {
      const ms = vivo();
      if (!ms) return;
      const dura = Date.now() - arrastre.desde;
      setTimeout(() => {
        if (vivo() === ms) acabarArrastre('soltar el botón fuera del alcance del editor');
        else if (dura > 4000) anotar(`arrastre con el ratón de ${dura} ms, acabado al soltar el botón (selección de ${lineasSel()} líneas)`);
      }, 0);
    }
    /** Si sigue vivo después del evento (CodeMirror lo acaba él mismo con el siguiente movimiento), se acaba */
    const despues = (porque) => { const ms = vivo(); if (ms) setTimeout(() => { if (vivo() === ms) acabarArrastre(porque); }, 0); };
    const escuchas = [
      [window, 'mousedown', (ev) => { if (ev.button === 0 && vista.contentDOM.contains(ev.target)) arrastre.desde = Date.now(); }],
      [window, 'mousemove', (ev) => { if (vivo() && ev.buttons === 0) acabarArrastre('un movimiento sin el botón pulsado'); }],
      [window, 'mouseup', alSoltar],
      [window, 'dragend', () => despues('el final de arrastrar texto')],
      [window, 'contextmenu', () => acabarArrastre('el menú contextual')],
      [window, 'blur', (ev) => { if (ev.target === window) acabarArrastre('la ventana sin el foco'); }],
      [document, 'visibilitychange', () => { if (document.hidden) acabarArrastre('la página oculta'); }],
    ];
    for (const [donde, tipo, f] of escuchas) donde.addEventListener(tipo, f, true);

    // ------------------------------------------------ 0.56.2: el clic que vuelve al editor, sin saltos
    // Lo que se vio de verdad (vídeos del 22/12/2026, 20:18 y 23:45): con el editor sin el foco (se acababa de pulsar un botón,
    // el menú de los agentes o el índice), el primer clic en el texto hacía saltar lo que se ve a otro sitio (a la selección
    // de antes) y dejaba seleccionado todo lo que había entre donde se pulsó y lo que quedó bajo el puntero tras el salto
    // (`editor.log`, 23:44–23:46: ningún arrastre que se acabara solo). Es que, al ponerle el foco, WebKit 26 desplaza el
    // editor aunque se le pida que no (preventScroll), y CodeMirror mide el clic antes del salto y lo vuelve a medir después.
    // CodeMirror lo evita en Safari 26 (guarda lo desplazado, pone el foco y lo devuelve en el acto), pero lo decide por el
    // «Version/26» del agente de usuario, que la app (WKWebView) no lleva: aquí no se aplicaba. Lo mismo, hecho aquí: antes
    // de que CodeMirror vea el clic, se le pone el foco y se devuelve lo desplazado; y, mientras dura la pulsación (y 0,3 s
    // después de soltar), un desplazamiento que no venga de la rueda, del teclado o del propio arrastre se deshace. Lo que se
    // corrige así va al registro, solo con cuentas (main/APP.md §8, «El clic que vuelve al editor»)
    const desplazables = () => {
      const r = [];
      for (let n = vista.contentDOM; n; n = n.nodeType === 11 ? n.host : n.parentNode) if (n.nodeType === 1) r.push([n, n.scrollTop, n.scrollLeft]);
      const d = document.scrollingElement;
      if (d && !r.some(([n]) => n === d)) r.push([d, d.scrollTop, d.scrollLeft]);
      return r;
    };
    /** Devuelve cada elemento a como estaba; cuántos píxeles se había movido lo que más */
    const devolver = (guardados) => {
      let mas = 0;
      for (const [n, arriba, izq] of guardados) {
        mas = Math.max(mas, Math.abs(n.scrollTop - arriba), Math.abs(n.scrollLeft - izq));
        if (n.scrollTop !== arriba) n.scrollTop = arriba;
        if (n.scrollLeft !== izq) n.scrollLeft = izq;
      }
      return mas;
    };
    // solo la pulsación que le pone el foco (con el foco ya puesto no hay salto), mientras dura y 0,3 s después de soltar; la
    // acaban la rueda, el teclado y cualquier pulsación fuera del texto (el índice, un botón: mueven lo que se ve a propósito)
    const pulsacion = { activa: false, viva: false, hasta: 0, guardados: null, detalle: 0 };
    const arrastrandoAlBorde = () => { const ms = vivo(); return !!(ms && ms.scrolling > -1); };
    const enGuardia = () => pulsacion.activa && (pulsacion.viva || Date.now() < pulsacion.hasta);
    const escuchasSalto = [
      [window, 'mousedown', (ev) => {
        pulsacion.activa = false;
        if (ev.button !== 0 || !vista.contentDOM.contains(ev.target) || vista.hasFocus) return;
        const g = desplazables();
        vista.contentDOM.focus();   // como CodeMirror en Safari 26: sin preventScroll, y lo desplazado, de vuelta en el acto
        const mas = devolver(g);
        if (mas > 2) anotar(`salto al volver al editor evitado al poner el foco: ${Math.round(mas)} px (clic de ${ev.detail})`);
        Object.assign(pulsacion, { activa: true, viva: true, hasta: 0, guardados: desplazables(), detalle: ev.detail });
      }],
      [window, 'mouseup', () => { if (pulsacion.viva) { pulsacion.viva = false; pulsacion.hasta = Date.now() + 300; } }],
      [window, 'wheel', () => { pulsacion.activa = false; }],
      [window, 'keydown', () => { pulsacion.activa = false; }],
    ];
    for (const [donde, tipo, f] of escuchasSalto) donde.addEventListener(tipo, f, true);
    const alDesplazarseSolo = () => {
      if (!enGuardia()) return;
      if (arrastrandoAlBorde()) { pulsacion.guardados = desplazables(); return; }   // el arrastre junto al borde: de verdad
      const mas = devolver(pulsacion.guardados);
      if (mas > 2) anotar(`salto durante un clic en el editor deshecho: ${Math.round(mas)} px (clic de ${pulsacion.detalle})`);
    };
    vista.scrollDOM.addEventListener('scroll', alDesplazarseSolo, { passive: true });
    // una vez por página: si CodeMirror ve un Safari 26 (con «Version/» en el agente de usuario, que es como decide su arreglo)
    if (!window.__tceeNavegadorAnotado) {
      window.__tceeNavegadorAnotado = true;
      const ua = navigator.userAgent;
      const webkit = (/\bAppleWebKit\/(\d+)/.exec(ua) || [0, '?'])[1];
      anotar(`navegador: WebKit ${webkit}, ${/\bVersion\/\d/.test(ua) ? 'con' : 'sin'} «Version/» en el agente de usuario`);
    }
    let relojDestello = null;
    let destruida = false;
    // 0.58.2: si notasClaude.js llega después de abrir el editor, las notas para el agente se pintan entonces
    if (!window.LatexHTML.notasClaude()) {
      window.LatexHTML.cargarNotasClaude().then((m) => { if (m && !destruida) vista.dispatch({ effects: recalcularColor.of(null) }); });
    }

    const ajustar = () => {
      const ahora = sitio.clientWidth >= ANCHO_MARGEN;
      if (ahora !== conMargen && sitio.clientWidth > 0) {
        conMargen = ahora;
        sitio.classList.toggle('sin-margen', !conMargen);
        vista.dispatch({ effects: compartimento.reconfigure(conMargen ? notasEnMargen : []) });
      }
      vista.requestMeasure();
    };
    const obs = window.ResizeObserver ? new ResizeObserver(ajustar) : null;
    if (obs) obs.observe(sitio);

    /** Posición del texto que está arriba del todo, a la vista: el principio de esa línea de pantalla (o de la siguiente con algo escrito) */
    const posArriba = () => {
      const r = vista.scrollDOM.getBoundingClientRect();
      const c = vista.contentDOM.getBoundingClientRect();
      const pos = vista.posAtCoords({ x: c.left + 4, y: Math.max(r.top + 30, c.top + 1) }, false);
      const doc = vista.state.doc;
      let linea = doc.lineAt(pos);
      if (linea.text.trim()) return pos;
      for (let k = 0; k < 30 && !linea.text.trim() && linea.number < doc.lines; k++) linea = doc.line(linea.number + 1);
      return linea.from;
    };

    const irA = (pos, centrar) => {
      vista.dispatch({ effects: EditorView.scrollIntoView(Math.max(0, Math.min(pos, vista.state.doc.length)), centrar ? { y: 'center' } : { y: 'start', yMargin: 30 }) });
    };

    return {
      vista,
      texto: () => vista.state.doc.toString(),
      /** Pone el texto cambiado desde «Limpio»: solo lo distinto, sin tocar el deshacer de lo escrito aquí */
      ponerTexto(t) {
        const d = diferencia(vista.state.doc.toString(), t);
        if (d.from === d.to && !d.insert) return;
        silencio = true;
        vista.dispatch({ changes: d, annotations: Transaction.addToHistory.of(false) });
        silencio = false;
      },
      /** 0.56 (E1): lo que llega de fuera, ya junto con lo escrito (guardado.js): solo esos trozos (eds: [{desde, hasta,
       *  texto}], sobre el texto de ahora), sin mover el cursor (lo puesto justo en él queda detrás) ni entrar en el
       *  deshacer: ⌘Z sigue deshaciendo lo tuyo */
      aplicarCambios(eds) {
        if (!eds || !eds.length) return;
        silencio = true;
        try {
          vista.dispatch({ changes: eds.map((x) => ({ from: x.desde, to: x.hasta, insert: x.texto })), annotations: Transaction.addToHistory.of(false) });
        } finally {
          silencio = false;
        }
      },
      /** Vuelve a empezar con este texto (y sin nada que deshacer), donde se estaba leyendo */
      reiniciar(t) {
        const pos = posArriba();
        silencio = true;
        vista.setState(EditorState.create({ doc: t, extensions: extensiones() }));
        silencio = false;
        plegar();
        requestAnimationFrame(() => irA(Math.min(pos, t.length)));
      },
      posArriba,
      irA,
      enfocar() { vista.focus(); },
      /** La siguiente nota de ese color por debajo del cursor y de lo que se ve arriba (o vuelve a la primera): el cursor, al
       *  principio de lo que dice, y la nota entera iluminada un momento. Hasta la 0.56 se seleccionaba entera; con el guardado
       *  solo, lo primero que se escribiera la cambiaba toda (0.56.1) */
      siguienteColor(color) {
        const t = textoDe(vista.state.doc);
        const rx = new RegExp(`\\\\textcolor\\s*\\{\\s*${color}\\s*\\}\\s*\\{`, 'g');
        const desde = Math.max(vista.state.selection.main.head, posArriba());
        // cada nota: dónde empieza, dónde va el cursor y lo que se ilumina
        const lista = [];
        let m;
        while ((m = rx.exec(t))) {
          if (escapada(t, m.index) || enComentario(t, m.index)) continue;
          const abre = m.index + m[0].length - 1;
          const c = cierreDe(t, abre);
          lista.push({ ini: m.index, cursor: abre + 1, desde: abre + 1, hasta: c > 0 ? c : abre + 1 });
        }
        // 0.58.3: las notas para el agente son magenta: el cursor, al principio de lo que dicen, y lo de dentro iluminado. Las del
        // cuerpo, como las cuenta la leyenda (una en el \title del preámbulo, plegado, no)
        const NC = window.LatexHTML.notasClaude();
        if (color === 'magenta' && NC && t.indexOf('\\agente') >= 0) {
          const cuerpo = t.indexOf('\\begin{document}');
          for (const n of NC.buscar(t)) {
            if (n.desde < cuerpo) continue;
            lista.push({ ini: n.desde, cursor: n.contenido.desde, desde: n.contenido.desde, hasta: n.cerrada ? n.contenido.hasta : n.contenido.desde });
          }
          lista.sort((x, y) => x.ini - y.ini);
        }
        const elegida = lista.find((x) => x.ini > desde) || lista[0];
        if (!elegida) return false;
        vista.dispatch({
          selection: EditorSelection.cursor(elegida.cursor),
          effects: [EditorView.scrollIntoView(elegida.cursor, { y: 'center' }), destello.of({ desde: elegida.desde, hasta: elegida.hasta, color })],
        });
        vista.focus();
        clearTimeout(relojDestello);
        relojDestello = setTimeout(() => { if (!destruida) vista.dispatch({ effects: destello.of(null) }); }, 1700);
        return true;
      },
      ajustar,
      destruir() {
        destruida = true;
        clearTimeout(relojDestello);
        for (const [donde, tipo, f] of escuchas) donde.removeEventListener(tipo, f, true);
        for (const [donde, tipo, f] of escuchasSalto) donde.removeEventListener(tipo, f, true);
        if (obs) obs.disconnect();
        vista.destroy();
      },
    };
  }

  /** 0.57.6: con el margen a la vista, el cursor pasa al texto (en el margen) de la nota al pie que contiene pos; si no hay
   *  margen (ventana estrecha o PDF abierto), no hace nada: la nota se ve en su sitio, con el cursor dentro */
  function enfocarNota(vista, pos) {
    const m = vista && instancias.get(vista);
    return m ? m.enfocarEn(pos) : false;
  }

  return { crear, buscarNotas, buscarMates, vistaNota, partirNota, rangoPreambulo, diferencia, enfocarNota, bordeDeLinea };
})();
