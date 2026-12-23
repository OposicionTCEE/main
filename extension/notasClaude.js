// Notas para el agente en los temas: \agente{…} (desde la 0.58.3; reglas: main/ESCRITURA.md, «Notas para el agente», y
// main/GUIA_TEMAS.md §7). Todas, cortas y largas, con la misma marca: se abren con \agente{ y se cierran con su }, y dentro se
// escribe como en el resto del tema (Intro, párrafos, media frase, una nota al pie). El preámbulo de cada tema la define para que
// no salga en el PDF (PREAMBULO): LaTeX lee lo de dentro y lo tira, así que lo que lleve dentro no rompe la compilación, con tres
// condiciones: que sus llaves cierren; que un % de dentro vaya como \% (dentro de una nota, un % suelto es un comentario: se come
// el resto del renglón y, con él, la } que cierra); y que una nota con párrafos no vaya dentro de \textbf, \emph, un título…
// (LaTeX no admite párrafos ahí; en una nota al pie y en \modificaciones, sí).
// Las de antes, \textcolor{magenta}{…} y {\color{magenta}…}, se reconocen (antiguas) para contarlas y pasarlas a \agente{…}.
// La 0.58.2 las ponía en comentarios (%> y %>> … %<<); no llegó a quedar ninguna en los temas y ya no se reconocen.
// Lógica pura, sin vscode, fs ni require: la usan el panel (extension.js, notasClaudeVista.js), la app (app/ui/js/modulos.js) y
// scripts/notas_claude_migrar.js. Pruebas: extension/pruebas/notas_claude.js (con TeX de verdad, si lo hay).
'use strict';

const ORDEN = '\\agente';
const DEFINICION = '\\newcommand{\\agente}[1]{}';
// lo que lleva el preámbulo de cada tema: detrás de las órdenes de las imágenes (\imagenfit, \imagenfithorizontal y su
// \makeatother), antes del bloque del recuadro especial; si un tema no las tiene, encima de «% --- Datos del tema ---»
const PREAMBULO = [
  '%------------ Notas para el agente -------------%',
  '    % \\agente{…}: indicación para el agente (Claude); no sale en el PDF (main/GUIA_TEMAS.md §7).',
  '    ' + DEFINICION,
];
const ANCLA_IMAGENES = '\\newcommand{\\imagenfithorizontal}';
const MARCADOR_DATOS = '% --- Datos del tema ---';
// órdenes cuyo argumento admite párrafos; en las demás (\textbf, \emph, \section, \textcolor…), una nota con párrafos no compila.
// Además, las que define el propio tema con \newcommand sin * (\puntosclave, \modificaciones…: largas en LaTeX), salvo títulos
const LARGAS = new Set(['agente', 'footnote', 'footnotetext', 'modificaciones', 'marginpar', 'parbox']);
const TITULOS = new Set(['part', 'chapter', 'section', 'subsection', 'subsubsection', 'paragraph', 'subparagraph', 'title', 'caption',
  'anexo']);
/** LARGAS más las órdenes que el texto define con \newcommand, \renewcommand o \providecommand sin * (salvo títulos) */
function largasDe(texto) {
  const out = new Set(LARGAS), rx = /\\(?:new|renew|provide)command(\*?)\s*\{?\\([A-Za-z]+)\}?/g;
  let m;
  while ((m = rx.exec(texto))) if (!m[1] && !TITULOS.has(m[2])) out.add(m[2]);
  return out;
}
// órdenes cuyo primer argumento es una dirección: fuera de otro argumento, sus % y # no son especiales
const URLS = new Set(['href', 'url', 'nolinkurl', 'path']);
// órdenes sin argumento: la llave que las sigue es un grupo suelto (\noindent{\color{magenta}…})
const SIN_ARGUMENTO = new Set(['noindent', 'indent', 'centering', 'raggedright', 'raggedleft', 'item', 'par', 'newline', 'linebreak',
  'newpage', 'clearpage', 'medskip', 'bigskip', 'smallskip', 'hfill', 'vfill', 'quad', 'qquad', 'bfseries', 'itshape', 'mdseries',
  'normalfont', 'tiny', 'scriptsize', 'footnotesize', 'small', 'normalsize', 'large', 'Large', 'LARGE', 'huge', 'Huge', 'today',
  'displaystyle', 'textstyle', 'relax', 'leavevmode']);
const LETRA = /[A-Za-z]/;

function escapado(t, i) { let n = 0; while (i - 1 - n >= 0 && t[i - 1 - n] === '\\') n++; return n % 2 === 1; }

function finDeLinea(t, j) { const k = t.indexOf('\n', j); return k < 0 ? t.length : k; }

/**
 * Recorre el texto como lo lee TeX y devuelve:
 *  notas: [{desde, hasta, abre: [a, b], contenido: {desde, hasta}, cierra: [c, d] | null, cerrada, nivel, parrafo, corta}]
 *    desde: la barra de \agente; hasta: detrás de su } (o el final del texto, si no se cierra); abre: «\agente{»; nivel: notas que
 *    la rodean; parrafo: lleva una línea en blanco; corta: la orden de argumento corto más cercana que la rodea (p. ej. 'textbf'),
 *    o null. Con parrafo y corta a la vez, LaTeX da error.
 *  antiguas: [{tipo: 'textcolor' | 'color', desde, hasta, abre: [a, b], contenido: {desde, hasta}, cerrada, nivel}]
 *    \textcolor{magenta}{…} (abre: «\textcolor{magenta}{») y {\color{magenta}…} (abre: «{\color{magenta}», solo si es un grupo
 *    suelto, sin orden delante).
 *  grupos: [{nombre, desde, abre, cierra}] todas las llaves (nombre: la orden de delante, '' si es un grupo suelto; desde: la barra
 *    de la orden, o la llave; cierra: la posición de la }, o -1).
 * Fuera de los argumentos, la dirección de \href{…} y \verb|…| se saltan enteros (sus % no son comentarios); dentro de un argumento
 * (también de una nota), un % sin \ es siempre un comentario, como en TeX.
 */
function analizar(texto) {
  const n = texto.length;
  const largas = largasDe(texto);
  const notas = [], antiguas = [], grupos = [];
  const pila = [];   // llaves abiertas: {grupo, nota, antigua, corta}
  let nombrados = 0;            // llaves abiertas de una orden (argumentos)
  let orden = null;             // la última orden: {nombre, desde, fin}
  let cerrado = null;           // el último grupo cerrado: {nombre, desde, fin, contenido}
  const abiertasNotas = [], abiertasAntiguas = [];
  const cortaEnPila = () => { for (let k = pila.length - 1; k >= 0; k--) if (pila[k].corta) return pila[k].corta; return null; };

  /**
   * La orden de la llave de p: la de justo delante (pegada, o con * u [opciones] en medio) o, pegada a la } de un argumento, la
   * de ese argumento (\textcolor{magenta}{…}). Si no, '' (grupo suelto): con un espacio delante, o tras una orden sin argumento.
   */
  function nombreDe(p) {
    if (orden && !SIN_ARGUMENTO.has(orden.nombre)) {
      const hueco = texto.slice(orden.fin, p);
      if (/^\*?(\[[^\]\n]*\])*$/.test(hueco)) return { nombre: orden.nombre, desde: orden.desde };
    }
    if (cerrado && cerrado.nombre && cerrado.fin + 1 === p) return { nombre: cerrado.nombre, desde: cerrado.desde };
    return { nombre: '', desde: p };
  }

  for (let j = 0; j < n; j++) {
    const c = texto[j];
    if (c === '\\') {
      let k = j + 1;
      if (k < n && LETRA.test(texto[k])) { while (k < n && LETRA.test(texto[k])) k++; }
      else { k = Math.min(k + 1, n); orden = null; j = k - 1; continue; }   // \% \{ \} \\ …: el signo va con la barra
      const nombre = texto.slice(j + 1, k);
      if (nombrados === 0 && /^verb$/.test(nombre)) {
        // \verb|…| fuera de un argumento: literal, hasta su delimitador en el mismo renglón
        let q = k;
        if (texto[q] === '*') q++;
        const d = texto[q];
        const fin = finDeLinea(texto, q);
        const e = d && d !== '\n' ? texto.indexOf(d, q + 1) : -1;
        j = (e >= 0 && e < fin ? e : fin - 1);
        orden = null;
        continue;
      }
      if (nombrados === 0 && URLS.has(nombre)) {
        // \href{dirección}: literal (sus % y # no son especiales), con llaves equilibradas
        let q = k;
        while (q < n && (texto[q] === ' ' || texto[q] === '\t')) q++;
        if (texto[q] === '{') {
          let p = 0, e = q;
          for (; e < n; e++) { if (texto[e] === '{') p++; else if (texto[e] === '}' && --p === 0) break; }
          if (e >= n) e = n - 1;
          grupos.push({ nombre, desde: j, abre: q, cierra: e < n && texto[e] === '}' ? e : -1 });
          cerrado = { nombre, desde: j, fin: e, contenido: texto.slice(q + 1, e) };
          orden = null;
          j = e;
          continue;
        }
      }
      if (nombre === 'agente') {
        // \agente{: la llave, detrás de espacios y, como mucho, un salto de renglón que no deje una línea en blanco
        const m = /^[ \t]*(\r?\n[ \t]*)?\{/.exec(texto.slice(k, k + 200));
        if (m) {
          const p = k + m[0].length - 1;
          const nota = { desde: j, hasta: n, abre: [j, p + 1], contenido: { desde: p + 1, hasta: n }, cierra: null, cerrada: false,
            nivel: abiertasNotas.length, parrafo: false, corta: cortaEnPila() };
          notas.push(nota); abiertasNotas.push(nota);
          const g = { nombre: 'agente', desde: j, abre: p, cierra: -1 };
          grupos.push(g);
          pila.push({ grupo: g, nota, antigua: null, corta: null });
          nombrados++;
          orden = null; cerrado = null;
          j = p;
          continue;
        }
      }
      orden = { nombre, desde: j, fin: k };
      j = k - 1;
      continue;
    }
    if (c === '%') { j = finDeLinea(texto, j) - 1; continue; }   // comentario: hasta el final del renglón (el salto no cuenta)
    if (c === '{') {
      const { nombre, desde } = nombreDe(j);
      const g = { nombre, desde, abre: j, cierra: -1 };
      grupos.push(g);
      let antigua = null;
      if (nombre === 'textcolor' && cerrado && cerrado.nombre === 'textcolor' && cerrado.desde === desde
          && cerrado.contenido.trim() === 'magenta') {
        antigua = { tipo: 'textcolor', desde, hasta: n, abre: [desde, j + 1], contenido: { desde: j + 1, hasta: n }, cerrada: false,
          nivel: abiertasAntiguas.length };
      } else if (nombre === '') {
        const m = /^[ \t]*\\color[ \t]*\{[ \t]*magenta[ \t]*\}/.exec(texto.slice(j + 1, j + 60));
        if (m) {
          const b = j + 1 + m[0].length;
          antigua = { tipo: 'color', desde: j, hasta: n, abre: [j, b], contenido: { desde: b, hasta: n }, cerrada: false,
            nivel: abiertasAntiguas.length };
        }
      }
      if (antigua) { antiguas.push(antigua); abiertasAntiguas.push(antigua); }
      pila.push({ grupo: g, nota: null, antigua, corta: nombre && !largas.has(nombre) ? nombre : null });
      if (nombre) nombrados++;
      orden = null; cerrado = null;
      continue;
    }
    if (c === '}') {
      const e = pila.pop();
      if (!e) { orden = null; cerrado = null; continue; }   // una } de más, fuera de todo grupo
      e.grupo.cierra = j;
      if (e.grupo.nombre) nombrados--;
      if (e.nota) {
        Object.assign(e.nota, { hasta: j + 1, cierra: [j, j + 1], cerrada: true });
        e.nota.contenido.hasta = j;
        abiertasNotas.pop();
      }
      if (e.antigua) {
        Object.assign(e.antigua, { hasta: j + 1, cerrada: true });
        e.antigua.contenido.hasta = j;
        abiertasAntiguas.pop();
      }
      cerrado = { nombre: e.grupo.nombre, desde: e.grupo.desde, fin: j, contenido: texto.slice(e.grupo.abre + 1, j) };
      orden = null;
      continue;
    }
    if (c === '\n') {
      // una línea en blanco dentro de una nota: párrafo (para TeX, \par)
      if (abiertasNotas.length) {
        const f = finDeLinea(texto, j + 1);
        if (f < n && /^[ \t\r]*$/.test(texto.slice(j + 1, f))) for (const a of abiertasNotas) a.parrafo = true;
      }
      continue;
    }
    if (c !== ' ' && c !== '\t' && c !== '\r' && c !== '*' && c !== '[' && c !== ']') { orden = null; cerrado = null; }
    else if (c === '[' && orden) {
      // las [opciones] de una orden: se saltan para que la llave de detrás siga siendo suya
      const e = texto.indexOf(']', j);
      const f = finDeLinea(texto, j);
      if (e >= 0 && e < f) j = e;
      else { orden = null; cerrado = null; }
    }
  }
  return { notas, antiguas, grupos };
}

const buscar = (texto) => analizar(texto).notas;
const antiguas = (texto) => analizar(texto).antiguas;

/** El texto del documento (desde \begin{document}) y dónde empieza */
function documento(texto) {
  const i = texto.indexOf('\\begin{document}');
  return i < 0 ? { t: texto, ini: 0 } : { t: texto.slice(i), ini: i };
}

/** Las notas del documento: {notas, sinCerrar, conParrafoEnCorta, antiguas} (antiguas: las de magenta que quedan) */
function contar(texto) {
  const { t } = documento(texto);
  const a = analizar(t);
  return {
    notas: a.notas.length,
    sinCerrar: a.notas.filter((x) => !x.cerrada).length,
    conParrafoEnCorta: a.notas.filter((x) => x.parrafo && x.corta).length,
    antiguas: a.antiguas.length,
  };
}

/** Avisos de las notas, para pintarlos: [{desde, hasta, tipo: 'sin-cerrar' | 'parrafo', orden?}] (posiciones en texto) */
function avisos(texto) {
  const out = [];
  for (const x of buscar(texto)) {
    if (!x.cerrada) out.push({ desde: x.abre[0], hasta: x.abre[1], tipo: 'sin-cerrar' });
    else if (x.parrafo && x.corta) out.push({ desde: x.abre[0], hasta: x.abre[1], tipo: 'parrafo', orden: x.corta });
  }
  return out;
}

// ——— lo de LaTeX que no se puede partir (para los bordes de una nota nueva) ———

/** Tramos de la línea que no se parten ni tienen comentarios: el primer argumento de \href, \url…, y \verb|…| ([a, b), con la orden) */
function tramosLiterales(linea) {
  const out = [];
  for (let j = 0; j < linea.length; j++) {
    if (linea[j] !== '\\') continue;
    const resto = linea.slice(j);
    const u = /^\\(?:href|url|nolinkurl|path)\s*\{/.exec(resto);
    if (u) {
      let p = 0, k = j + u[0].length - 1;
      for (; k < linea.length; k++) { if (linea[k] === '{') p++; else if (linea[k] === '}' && --p === 0) break; }
      out.push([j, Math.min(k + 1, linea.length)]); j = k; continue;
    }
    const v = /^\\verb\*?([^A-Za-z\s*])/.exec(resto);
    if (v) {
      const k = linea.indexOf(v[1], j + v[0].length);
      out.push([j, k < 0 ? linea.length : k + 1]); j = k < 0 ? linea.length : k; continue;
    }
    j++;   // \% \{ \\ …: el carácter siguiente va con la barra
  }
  return out;
}

/** Dónde empieza el comentario de la línea (su %), o -1: sin \%, ni los % de una URL de \href o de \verb */
function comentario(linea) {
  const lit = tramosLiterales(linea);
  for (let j = 0; j < linea.length; j++) {
    const t = lit.find(([a, b]) => j >= a && j < b);
    if (t) { j = t[1] - 1; continue; }
    if (linea[j] === '\\') { j++; continue; }
    if (linea[j] === '%') return j;
  }
  return -1;
}

/** Dónde empieza el comentario de la línea leída dentro de un argumento (como dentro de una nota: todo % sin \ lo es), o -1 */
function comentarioEnArgumento(linea) {
  for (let j = 0; j < linea.length; j++) {
    if (linea[j] === '\\') { j++; continue; }
    if (linea[j] === '%') return j;
  }
  return -1;
}

/** Posición i ('{') → la de su '}', saltando lo escapado, los comentarios y las URL; -1 si no se cierra */
function cierreTeX(t, i) {
  let p = 0;
  for (let j = i; j < t.length; j++) {
    const c = t[j];
    if (c === '\\') {
      const u = /^\\(?:href|url|nolinkurl|path)\s*\{/.exec(t.slice(j, j + 12));
      if (u) {   // el primer argumento de \href{…}: sus % no son comentarios
        let q = 0, k = j + u[0].length - 1;
        for (; k < t.length; k++) { if (t[k] === '{') q++; else if (t[k] === '}' && --q === 0) break; }
        j = k; continue;
      }
      j++; continue;
    }
    if (c === '%') { const k = t.indexOf('\n', j); if (k < 0) return -1; j = k; continue; }
    if (c === '{') p++;
    else if (c === '}' && --p === 0) return j;
  }
  return -1;
}

/**
 * Dentro de la línea, dónde se puede poner un borde de nota sin cambiar lo que lee LaTeX. lado: 'inicio' (donde empieza) o 'fin'
 * (donde acaba). Nunca dentro de un comentario (inicio: delante de su %; fin: al final del renglón), ni de un tramo literal
 * (\href{URL}, \verb), ni del nombre de una orden (\foo|bar, \|x): delante de su barra o, al final, detrás de la orden entera.
 */
function ajustar(linea, p, lado) {
  const c = comentario(linea);
  if (c >= 0 && p > c) return lado === 'inicio' ? c : linea.length;
  for (const [a, b] of tramosLiterales(linea)) if (p > a && p < b) return lado === 'inicio' ? a : b;
  let k = p;
  while (k > 0 && LETRA.test(linea[k - 1])) k--;
  const barra = k > 0 && linea[k - 1] === '\\' && !escapado(linea, k - 1);
  if (!barra || (k < p && !LETRA.test(linea[p] || ''))) return p;
  if (lado !== 'fin') return k - 1;
  if (k === p && !LETRA.test(linea[p] || '')) return Math.min(p + 1, linea.length);   // \% \{ …: detrás del signo
  let q = p;
  while (q < linea.length && LETRA.test(linea[q])) q++;
  return q;
}

/** ajustar() en el texto entero (pos: posición en el texto) */
function ajustarEn(texto, pos, lado) {
  const ini = texto.lastIndexOf('\n', pos - 1) + 1;
  let fin = texto.indexOf('\n', ini);
  if (fin < 0) fin = texto.length;
  let linea = texto.slice(ini, fin);
  if (linea.endsWith('\r')) linea = linea.slice(0, -1);
  return ini + ajustar(linea, Math.min(pos - ini, linea.length), lado);
}

/**
 * Amplía [desde, hasta) hasta que no corte ningún grupo de llaves: si un grupo empieza fuera y acaba dentro, desde va a su orden
 * (\textbf{…} entero); si empieza dentro y acaba fuera, hasta va detrás de su }. Las notas nuevas, así, siempre cierran.
 */
function equilibrar(texto, desde, hasta) {
  const { grupos } = analizar(texto);
  for (let vuelta = 0; vuelta < 50; vuelta++) {
    let cambio = false;
    for (const g of grupos) {
      const fin = g.cierra < 0 ? texto.length : g.cierra + 1;
      if (g.abre < desde && fin > desde && fin <= hasta) { desde = Math.min(desde, g.desde); cambio = true; }
      else if (g.abre >= desde && g.abre < hasta && fin > hasta) { hasta = fin; if (g.desde < desde) desde = g.desde; cambio = true; }
      else if (g.desde < desde && g.abre >= desde && g.abre < hasta) { desde = g.desde; cambio = true; }
    }
    if (!cambio) break;
  }
  return [desde, hasta];
}

/** Los % sin \ de los argumentos de \href, \url… de [desde, hasta): dentro de una nota serían comentarios; con \% no */
function porcentajesDeDirecciones(texto, desde, hasta) {
  const out = [];
  for (const g of analizar(texto).grupos) {
    if (!URLS.has(g.nombre) || g.abre < desde || g.abre >= hasta) continue;
    const fin = g.cierra < 0 ? texto.length : g.cierra;
    for (let j = g.abre + 1; j < fin; j++) if (texto[j] === '%' && !escapado(texto, j)) out.push(j);
  }
  return out;
}

function aplicar(texto, e) { return texto.slice(0, e.desde) + e.texto + texto.slice(e.hasta); }

/** La edición mínima de a a b: {desde, hasta, texto} (en a) */
function diferencia(a, b) {
  const n = Math.min(a.length, b.length);
  let i = 0;
  while (i < n && a.charCodeAt(i) === b.charCodeAt(i)) i++;
  let j = 0;
  while (j < n - i && a.charCodeAt(a.length - 1 - j) === b.charCodeAt(b.length - 1 - j)) j++;
  return { desde: i, hasta: a.length - j, texto: b.slice(i, b.length - j) };
}

/**
 * ⌃C con magenta (y la lista de colores): rodea [desde, hasta) con \agente{…} sin cambiar lo que lee LaTeX alrededor.
 * Lo blanco de los bordes queda fuera; los bordes no parten un comentario, una dirección ni el nombre de una orden; si la selección
 * corta un grupo de llaves (\textbf{…}), se amplía hasta cogerlo entero; los % de las direcciones de dentro pasan a \% (dentro de
 * una nota serían comentarios); y si el último renglón de dentro acaba en un comentario, la } va en el renglón siguiente. Sin nada
 * seleccionado, \agente{} con el cursor dentro. Devuelve {desde, hasta, texto, cursor, contenido: [a, b]}: la edición (en el texto
 * de entrada), el cursor (detrás de la }, o dentro si está vacía) y lo de dentro, en el texto ya cambiado.
 */
function envolver(texto, desde, hasta) {
  if (hasta < desde) [desde, hasta] = [hasta, desde];
  while (desde < hasta && /\s/.test(texto[desde])) desde++;
  while (hasta > desde && /\s/.test(texto[hasta - 1])) hasta--;
  const eol = texto.includes('\r\n') ? '\r\n' : '\n';
  if (desde === hasta) {
    const p = ajustarEn(texto, desde, 'inicio');
    const nuevo = ORDEN + '{}';
    return { desde: p, hasta: p, texto: nuevo, cursor: p + ORDEN.length + 1, contenido: [p + ORDEN.length + 1, p + ORDEN.length + 1] };
  }
  desde = ajustarEn(texto, desde, 'inicio');
  hasta = Math.max(desde, ajustarEn(texto, hasta, 'fin'));
  [desde, hasta] = equilibrar(texto, desde, hasta);
  let dentro = texto.slice(desde, hasta);
  const pcts = porcentajesDeDirecciones(texto, desde, hasta);
  for (let k = pcts.length - 1; k >= 0; k--) { const q = pcts[k] - desde; dentro = dentro.slice(0, q) + '\\' + dentro.slice(q); }
  let ultima = dentro.slice(dentro.lastIndexOf('\n') + 1);
  if (ultima.endsWith('\r')) ultima = ultima.slice(0, -1);
  const cierre = comentarioEnArgumento(ultima) >= 0 ? eol + '}' : '}';
  const nuevo = ORDEN + '{' + dentro + cierre;
  const a = desde + ORDEN.length + 1;
  return { desde, hasta, texto: nuevo, cursor: desde + nuevo.length, contenido: [a, a + dentro.length] };
}

/**
 * La lista de colores (y ⌃C) acaba de escribir \textcolor{magenta}{…} en i (su barra): pasa a \agente{…}, con las reglas de
 * envolver(). Devuelve {desde, hasta, texto, cursor} (en el texto con el \textcolor), o null si en i no hay uno completo.
 */
function deTextcolor(texto, i) {
  const m = /^\\textcolor\s*\{\s*magenta\s*\}\s*\{/.exec(texto.slice(i, i + 40));
  if (!m) return null;
  const a = i + m[0].length - 1, b = cierreTeX(texto, a);
  if (b < 0) return null;
  const dentro = texto.slice(a + 1, b);
  const t2 = texto.slice(0, i) + dentro + texto.slice(b + 1);
  const r = envolver(t2, i, i + dentro.length);
  const t3 = aplicar(t2, r);
  return { ...diferencia(texto, t3), cursor: r.cursor };
}

/**
 * Tras escribir o pegar [desde, hasta): los % sin \ que han quedado dentro de una nota pasan a \% (un % suelto, dentro de una
 * nota, se comería el resto del renglón y su }). Devuelve {desde, hasta, texto, cursor} (cursor: detrás de lo escrito, ya
 * cambiado) o null si no hay nada que cambiar.
 */
function escaparPorcentajes(texto, desde, hasta) {
  const sueltos = [];
  for (let j = desde; j < hasta; j++) if (texto[j] === '%' && !escapado(texto, j)) sueltos.push(j);
  if (!sueltos.length) return null;
  // con todos escapados, ¿cuáles quedan dentro de una nota?
  let t2 = texto;
  for (let k = sueltos.length - 1; k >= 0; k--) t2 = t2.slice(0, sueltos[k]) + '\\' + t2.slice(sueltos[k]);
  const notas = buscar(t2);
  const dentro = (p) => notas.some((x) => p >= x.contenido.desde && p < x.contenido.hasta);
  const cambiar = sueltos.filter((p, k) => dentro(p + k + 1));   // en t2, el % k-ésimo se ha corrido k + 1 puestos
  if (!cambiar.length) return null;
  let trozo = texto.slice(desde, hasta);
  for (let k = cambiar.length - 1; k >= 0; k--) { const q = cambiar[k] - desde; trozo = trozo.slice(0, q) + '\\' + trozo.slice(q); }
  return { desde, hasta, texto: trozo, cursor: desde + trozo.length };
}

/** ¿Tiene el texto la definición de \agente? */
function tieneDefinicion(texto) {
  return /\\(?:newcommand|providecommand|renewcommand|DeclareRobustCommand)\*?\s*\{?\\agente(?![A-Za-z])/.test(texto);
}

/** Dónde va la definición: tras la } de \imagenfithorizontal, su \makeatother y las líneas en blanco; si no, el marcador de datos */
function sitioDelPreambulo(texto) {
  const lineaSiguiente = (p) => { const k = texto.indexOf('\n', p); return k < 0 ? texto.length : k + 1; };
  const i = texto.indexOf(ANCLA_IMAGENES);
  if (i >= 0) {
    const m = /^\\newcommand\{\\imagenfithorizontal\}(\[\d\])?/.exec(texto.slice(i, i + 60));
    const a = m ? texto.indexOf('{', i + m[0].length) : -1;
    const b = a >= 0 ? cierreTeX(texto, a) : -1;
    if (b >= 0) {
      let p = lineaSiguiente(b);
      if (/^[ \t]*\\makeatother[ \t]*\r?$/.test(texto.slice(p, lineaSiguiente(p)).replace(/\n$/, ''))) p = lineaSiguiente(p);
      while (p < texto.length && /^[ \t]*\r?\n$/.test(texto.slice(p, lineaSiguiente(p)))) p = lineaSiguiente(p);
      if (p < texto.length) return p;
    }
  }
  const j = texto.indexOf(MARCADOR_DATOS);
  return j >= 0 && (j === 0 || texto[j - 1] === '\n') ? j : -1;
}

/**
 * La definición en el preámbulo (PREAMBULO, con una línea en blanco detrás): tras las órdenes de las imágenes o, si no las hay,
 * encima de «% --- Datos del tema ---». Devuelve {desde, hasta, texto} o null si ya está o si no hay dónde.
 */
function conPreambulo(texto) {
  if (tieneDefinicion(texto)) return null;
  const i = sitioDelPreambulo(texto);
  if (i < 0) return null;
  const eol = texto.includes('\r\n') ? '\r\n' : '\n';
  return { desde: i, hasta: i, texto: PREAMBULO.join(eol) + eol + eol };
}

/**
 * Las notas antiguas de magenta, pasadas a \agente{…}: \textcolor{magenta}{ → \agente{ y {\color{magenta} → \agente{ (lo de
 * dentro no cambia). Devuelve {texto, cambios: [{tipo, desde, hasta, dudas: [...]}], dudas} (desde/hasta: de la nota en el texto
 * de entrada). Dudas de cada nota: 'sin-cerrar' (no se toca), 'parrafo' (con párrafos dentro de una orden corta: no compilaría),
 * 'antes-no-compilaba' (\textcolor con párrafos: ahora sí compila), 'cambia' (como argumento, LaTeX la leería distinta: una
 * dirección con % o un \verb dentro de {\color{magenta}…}; no se toca).
 */
function deAntiguas(texto) {
  const a = analizar(texto);
  const cambios = [];
  for (const x of a.antiguas) {
    const dudas = [];
    if (!x.cerrada) { cambios.push({ tipo: x.tipo, desde: x.desde, hasta: x.hasta, dudas: ['sin-cerrar'], hecho: false }); continue; }
    const dentro = texto.slice(x.contenido.desde, x.contenido.hasta);
    if (x.tipo === 'color') {
      // dentro de un grupo suelto, \href{…%…} y \verb van tal cual; en un argumento, no
      if (/\\verb/.test(dentro) || porcentajesDeDirecciones(texto, x.contenido.desde, x.contenido.hasta).length) dudas.push('cambia');
    }
    cambios.push({ tipo: x.tipo, desde: x.desde, hasta: x.hasta, dudas, hecho: !dudas.includes('cambia') });
  }
  // de detrás adelante, para no mover las posiciones de las que faltan
  let t = texto;
  const hechos = cambios.map((c, k) => ({ c, x: a.antiguas[k] })).filter(({ c }) => c.hecho)
    .sort((p, q) => q.x.abre[0] - p.x.abre[0]);
  for (const { x } of hechos) t = t.slice(0, x.abre[0]) + ORDEN + '{' + t.slice(x.abre[1]);
  // las notas resultantes: párrafos dentro de una orden corta, o \textcolor con párrafos que antes no compilaba
  const nuevas = buscar(t);
  for (const { c, x } of hechos) {
    const delante = hechos.filter((h) => h.x.abre[0] < x.abre[0]).reduce((s, h) => s + (ORDEN.length + 1) - (h.x.abre[1] - h.x.abre[0]), 0);
    const nota = nuevas.find((nn) => nn.desde === x.abre[0] + delante);
    if (!nota) { c.dudas.push('cambia'); continue; }
    if (nota.parrafo && nota.corta) c.dudas.push('parrafo');
    else if (nota.parrafo && x.tipo === 'textcolor') c.dudas.push('antes-no-compilaba');
  }
  return { texto: t, cambios, dudas: cambios.filter((c) => c.dudas.length).length };
}

module.exports = { ORDEN, DEFINICION, PREAMBULO, MARCADOR_DATOS, LARGAS, largasDe, analizar, buscar, antiguas, contar, avisos, envolver,
  deTextcolor, escaparPorcentajes, tieneDefinicion, conPreambulo, deAntiguas, comentario, comentarioEnArgumento, cierreTeX,
  ajustar, equilibrar, diferencia, aplicar };
