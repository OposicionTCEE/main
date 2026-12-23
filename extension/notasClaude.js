// Notas para Claude en comentarios de LaTeX (desde la 0.58.2; reglas: main/ESCRITURA.md, «Notas para Claude», y
// main/GUIA_TEMAS.md §7). Una nota es un comentario con una marca al principio de la línea: LaTeX la salta en cualquier sitio
// (también dentro de \footnote, de un título o de una fórmula) y el PDF sale igual.
//   %> texto           nota para Claude; varias líneas %> seguidas son una sola nota
//   %>> instrucción    abre una zona: la instrucción vale para lo que hay hasta su %<< (las %> que siguen a la línea %>>
//                      siguen la instrucción)
//   %<<                cierra la zona abierta más cercana (las zonas pueden ir una dentro de otra)
// Lo de antes, \textcolor{magenta}{…}, se sigue reconociendo (antiguas) hasta pasarlo todo al formato nuevo.
// Lógica pura, sin vscode, fs ni require: la usan el panel (extension.js), la app (app/ui/js/modulos.js) y
// scripts/notas_claude_migrar.js. Pruebas: extension/pruebas/notas_claude.js (con TeX de verdad, si lo hay).
'use strict';

const MARCA = { nota: '%>', abre: '%>>', cierra: '%<<' };
const RX = {
  abre: /^([ \t]*)%>>[ \t]?(.*)$/,
  nota: /^([ \t]*)%>(?!>)[ \t]?(.*)$/,
  cierra: /^([ \t]*)%<<[ \t]?(.*)$/,
};
const URL_ORDENES = /^\\(?:href|url|nolinkurl|path)\s*\{/;

/** 'abre' | 'nota' | 'cierra' | null, para una línea (sin su \n; un \r final no cuenta) */
function tipoLinea(l) {
  if (l.endsWith('\r')) l = l.slice(0, -1);
  if (RX.abre.test(l)) return 'abre';
  if (RX.nota.test(l)) return 'nota';
  if (RX.cierra.test(l)) return 'cierra';
  return null;
}

/** El texto de una línea de nota o de apertura, sin la marca ni el espacio que la sigue */
function textoDe(l) {
  if (l.endsWith('\r')) l = l.slice(0, -1);
  const m = RX.abre.exec(l) || RX.nota.exec(l) || RX.cierra.exec(l);
  return m ? m[2] : l;
}

/** Las líneas del texto: [{ini, fin (sin \n), tipo}] */
function lineasDe(texto) {
  const L = [];
  let i = 0;
  for (;;) {
    let j = texto.indexOf('\n', i);
    if (j < 0) j = texto.length;
    L.push({ ini: i, fin: j, tipo: tipoLinea(texto.slice(i, j)) });
    if (j >= texto.length) break;
    i = j + 1;
  }
  return L;
}

/**
 * Las notas del texto, en orden:
 *  {tipo: 'nota', desde, hasta, instruccion, lineas: [a, b], nivel}
 *  {tipo: 'zona', desde, hasta, instruccion, cabecera: [a, m], lineas: [a, c], contenido: {desde, hasta} | null, cerrada, nivel}
 *  {tipo: 'suelto', desde, hasta, lineas: [a, a], nivel: 0}   (un %<< sin zona abierta)
 * desde/hasta: del principio de su primera línea al final de la última (sin el \n). nivel: zonas que la rodean. En una zona
 * cerrada, contenido va del principio de la línea que sigue a la instrucción al principio de la línea %<<.
 */
function buscar(texto, L) {
  L = L || lineasDe(texto);
  const res = [], pila = [];
  for (let k = 0; k < L.length; k++) {
    const l = L[k];
    if (l.tipo === 'abre' || l.tipo === 'nota') {
      let m = k;
      const partes = [textoDe(texto.slice(l.ini, l.fin))];
      while (m + 1 < L.length && L[m + 1].tipo === 'nota') { m++; partes.push(textoDe(texto.slice(L[m].ini, L[m].fin))); }
      if (l.tipo === 'abre') {
        const z = { tipo: 'zona', desde: l.ini, hasta: L[m].fin, instruccion: partes.join('\n'), cabecera: [k, m], lineas: [k, m],
          contenido: null, cerrada: false, nivel: pila.length };
        res.push(z); pila.push(z);
      } else {
        res.push({ tipo: 'nota', desde: l.ini, hasta: L[m].fin, instruccion: partes.join('\n'), lineas: [k, m], nivel: pila.length });
      }
      k = m;
    } else if (l.tipo === 'cierra') {
      const z = pila.pop();
      if (!z) { res.push({ tipo: 'suelto', desde: l.ini, hasta: l.fin, lineas: [k, k], nivel: 0 }); continue; }
      const sig = z.cabecera[1] + 1;
      z.contenido = { desde: sig < L.length ? L[sig].ini : texto.length, hasta: l.ini };
      z.hasta = l.fin; z.lineas = [z.lineas[0], k]; z.cerrada = true;
    }
  }
  return res;
}

/**
 * Para pintar, línea a línea: un array (una entrada por línea) con null o {clase, nivel}. clase: 'nota', 'abre' (la línea %>>),
 * 'instruccion' (las %> que la siguen), 'cierra', 'zona' (dentro de una zona: nivel ≥ 1), 'sin-cerrar' (la cabecera de una zona
 * sin %<<) o 'suelto' (un %<< de más). En una línea que es nota y está dentro de una zona, clase 'nota' y nivel ≥ 1.
 */
function lineas(texto) {
  const L = lineasDe(texto), notas = buscar(texto, L);
  const out = new Array(L.length).fill(null);
  const nivelEn = new Array(L.length + 1).fill(0);
  for (const z of notas) {
    if (z.tipo !== 'zona' || !z.cerrada) continue;
    for (let k = z.cabecera[1] + 1; k < z.lineas[1]; k++) nivelEn[k]++;
  }
  for (let k = 0; k < L.length; k++) if (nivelEn[k]) out[k] = { clase: 'zona', nivel: nivelEn[k] };
  for (const n of notas) {
    if (n.tipo === 'nota') for (let k = n.lineas[0]; k <= n.lineas[1]; k++) out[k] = { clase: 'nota', nivel: nivelEn[k] };
    else if (n.tipo === 'suelto') out[n.lineas[0]] = { clase: 'suelto', nivel: nivelEn[n.lineas[0]] };
    else {
      const [a, m] = n.cabecera;
      for (let k = a; k <= m; k++) out[k] = { clase: !n.cerrada ? 'sin-cerrar' : k === a ? 'abre' : 'instruccion', nivel: nivelEn[k] };
      if (n.cerrada) out[n.lineas[1]] = { clase: 'cierra', nivel: nivelEn[n.lineas[1]] };
    }
  }
  return out;
}

/** Notas para Claude del documento (desde \begin{document}): las nuevas (notas y zonas) y, aparte, las antiguas en magenta */
function contar(texto) {
  const i = texto.indexOf('\\begin{document}');
  const t = i < 0 ? texto : texto.slice(i);
  return { nuevas: buscar(t).filter((n) => n.tipo !== 'suelto').length, antiguas: antiguas(t).length,
    malas: buscar(t).filter((n) => n.tipo === 'suelto' || (n.tipo === 'zona' && !n.cerrada)).length };
}

// ——— lo de LaTeX que no se puede partir ———

function escapado(t, i) { let n = 0; while (i - 1 - n >= 0 && t[i - 1 - n] === '\\') n++; return n % 2 === 1; }

/** Tramos de la línea que no se parten ni tienen comentarios: el primer argumento de \href, \url…, y \verb|…| ([a, b), con la orden) */
function tramosLiterales(linea) {
  const out = [];
  for (let j = 0; j < linea.length; j++) {
    if (linea[j] !== '\\') continue;
    const resto = linea.slice(j);
    const u = URL_ORDENES.exec(resto);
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

/** Posición i ('{') → la de su '}', saltando lo escapado, los comentarios y las URL; -1 si no se cierra */
function cierreTeX(t, i) {
  let p = 0;
  for (let j = i; j < t.length; j++) {
    const c = t[j];
    if (c === '\\') {
      const u = URL_ORDENES.exec(t.slice(j, j + 12));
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

/** Las notas antiguas, \textcolor{magenta}{…}: [{desde, hasta, contenido: {desde, hasta}}] (hasta: detrás de su }) */
function antiguas(texto) {
  const out = [], rx = /\\textcolor\s*\{\s*magenta\s*\}\s*\{/g;
  let m;
  while ((m = rx.exec(texto))) {
    if (escapado(texto, m.index)) continue;
    const ini = texto.lastIndexOf('\n', m.index - 1) + 1, c = comentario(texto.slice(ini, m.index + 1));
    if (c >= 0 && ini + c < m.index) continue;     // dentro de un comentario
    const a = m.index + m[0].length - 1, b = cierreTeX(texto, a);
    if (b < 0) continue;
    out.push({ desde: m.index, hasta: b + 1, contenido: { desde: a + 1, hasta: b } });
    rx.lastIndex = a + 1;
  }
  return out;
}

/**
 * Dentro de la línea, dónde se puede partir sin cambiar lo que lee LaTeX. lado: 'inicio' (donde empieza una zona), 'fin' (donde
 * acaba) o 'punto' (una nota). Nunca dentro de un comentario (inicio: delante de su %; fin y punto: al final de la línea), ni
 * de un tramo literal (\href{URL}, \verb), ni del nombre de una orden (\foo|bar, \|x): se lleva delante de la barra.
 */
function ajustar(linea, p, lado) {
  const c = comentario(linea);
  if (c >= 0 && p > c) return lado === 'inicio' ? c : linea.length;
  for (const [a, b] of tramosLiterales(linea)) if (p > a && p < b) return lado === 'inicio' ? a : b;
  // el nombre de una orden no se parte (\foo|bar, o justo detrás de su barra, \|foo): delante de su barra; al final de una zona,
  // detrás de la orden entera
  let k = p;
  while (k > 0 && /[A-Za-z]/.test(linea[k - 1])) k--;
  const barra = k > 0 && linea[k - 1] === '\\' && !escapado(linea, k - 1);
  if (!barra || (k < p && !/[A-Za-z]/.test(linea[p] || ''))) return p;
  if (lado !== 'fin') return k - 1;
  if (k === p && !/[A-Za-z]/.test(linea[p] || '')) return Math.min(p + 1, linea.length);   // \% \{ …: detrás del signo
  let q = p;
  while (q < linea.length && /[A-Za-z]/.test(linea[q])) q++;
  return q;
}

/**
 * Pone las líneas nuevas (sin sangría ni \n) en la posición pos, sin cambiar lo que lee LaTeX: encima de la línea si pos está en su
 * principio, debajo si está al final, y si no, partiendo la línea (por un espacio, que pasa a ser el salto; o con un % al final del
 * trozo de delante, si no lo hay). Devuelve {desde, hasta, texto, cursor}: la edición (de la línea entera) y el cursor detrás de la
 * última línea nueva, en el texto ya cambiado.
 */
function insertarLineas(texto, pos, nuevas, lado) {
  const ini = texto.lastIndexOf('\n', pos - 1) + 1;
  let fin = texto.indexOf('\n', ini);
  if (fin < 0) fin = texto.length;
  let linea = texto.slice(ini, fin);
  const cr = linea.endsWith('\r');
  if (cr) linea = linea.slice(0, -1);
  const eol = cr ? '\r\n' : '\n';
  const sangria = /^[ \t]*/.exec(linea)[0];
  const p = ajustar(linea, Math.min(pos - ini, linea.length), lado);
  const bloque = nuevas.map((s) => sangria + s).join(eol);
  const a = linea.slice(0, p), d = linea.slice(p);
  let nueva, cursor;
  if (!a.trim()) {
    nueva = bloque + eol + linea;
    cursor = ini + bloque.length;
  } else if (!d.trim()) {
    nueva = linea + eol + bloque;
    cursor = ini + linea.length + eol.length + bloque.length;
  } else {
    let a2 = a, d2 = d;
    const finBlanco = /[ \t]+$/.exec(a), iniBlanco = /^[ \t]+/.exec(d);
    if (finBlanco || iniBlanco) {
      // por un espacio: el salto de línea hace de espacio (o de nada, detrás de una orden, como el espacio). Si el espacio de
      // delante va escapado (\ ), se queda uno
      if (finBlanco) {
        a2 = a.slice(0, finBlanco.index);
        if (escapado(a, finBlanco.index)) a2 += a[finBlanco.index];
      }
      if (iniBlanco) d2 = d.slice(iniBlanco[0].length);
    } else {
      a2 = a + '%';      // sin espacio: el % se come el salto
    }
    nueva = a2 + eol + bloque + eol + sangria + d2;
    cursor = ini + a2.length + eol.length + bloque.length;
  }
  return { desde: ini, hasta: ini + linea.length, texto: nueva, cursor };   // el \r del final (CRLF) se queda donde estaba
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

function lineasNota(instruccion, primera) {
  const partes = String(instruccion || '').replace(/\r/g, '').split('\n').map((s) => s.replace(/[ \t]+$/, ''));
  return partes.map((s, k) => (k === 0 ? `${primera} ${s}` : s ? `${MARCA.nota} ${s}` : MARCA.nota));
}

/**
 * Una nota en pos (⌃C sin selección): {desde, hasta, texto, cursor}, con el cursor detrás de «%> » para escribirla.
 * instruccion: el texto de la nota (varias líneas, varias %>), o nada.
 */
function nota(texto, pos, instruccion) {
  return insertarLineas(texto, pos, lineasNota(instruccion, MARCA.nota), 'punto');
}

/**
 * Una zona alrededor de [desde, hasta) (⌃C con selección): %>> delante y %<< detrás, cada uno en su línea, sin cambiar lo que
 * lee LaTeX. Lo blanco de los bordes de la selección queda fuera. Devuelve {desde, hasta, texto, cursor} (una sola edición), con el
 * cursor detrás de «%>> », para escribir la instrucción. Sin nada dentro, una nota.
 */
function zona(texto, desde, hasta, instruccion) {
  if (hasta < desde) [desde, hasta] = [hasta, desde];
  while (desde < hasta && /\s/.test(texto[desde])) desde++;
  while (hasta > desde && /\s/.test(texto[hasta - 1])) hasta--;
  if (desde === hasta) return nota(texto, desde, instruccion);
  const e2 = insertarLineas(texto, hasta, [MARCA.cierra], 'fin');
  const t2 = aplicar(texto, e2);
  const e1 = insertarLineas(t2, desde, lineasNota(instruccion, MARCA.abre), 'inicio');
  const t3 = aplicar(t2, e1);
  return { ...diferencia(texto, t3), cursor: e1.cursor };
}

/**
 * ⌃C y la lista de colores: \textcolor{magenta}{…} recién elegido (i: su barra) → nota (si está vacío) o zona (si no).
 * Devuelve {desde, hasta, texto, cursor} (en el texto con el \textcolor), o null si en i no hay uno completo.
 */
function deTextcolor(texto, i) {
  const m = /^\\textcolor\s*\{\s*magenta\s*\}\s*\{/.exec(texto.slice(i, i + 40));
  if (!m) return null;
  const a = i + m[0].length - 1, b = cierreTeX(texto, a);
  if (b < 0) return null;
  const dentro = texto.slice(a + 1, b);
  const t2 = texto.slice(0, i) + dentro + texto.slice(b + 1);
  const r = dentro.trim() ? zona(t2, i, i + dentro.length) : nota(t2, i);
  const t3 = aplicar(t2, r);
  return { ...diferencia(texto, t3), cursor: r.cursor };
}

/**
 * Intro en una línea %> o %>> (detrás de su marca): sigue la nota en otra línea %>. En una línea %> vacía, la quita y el cursor
 * pasa a la línea siguiente (se acaba la nota). Devuelve {desde, hasta, texto, cursor} o null (Intro normal).
 */
function intro(texto, pos) {
  const ini = texto.lastIndexOf('\n', pos - 1) + 1;
  let fin = texto.indexOf('\n', ini);
  if (fin < 0) fin = texto.length;
  let linea = texto.slice(ini, fin);
  if (linea.endsWith('\r')) linea = linea.slice(0, -1);
  const t = tipoLinea(linea);
  if (t !== 'nota' && t !== 'abre') return null;
  const sangria = /^[ \t]*/.exec(linea)[0];
  const marca = sangria.length + (t === 'abre' ? 3 : 2);
  if (pos - ini < marca) return null;
  if (t === 'nota' && !linea.slice(marca).trim()) {
    // nota vacía: fuera la línea (con su salto de delante, si lo hay) y el cursor, al principio de la siguiente
    if (ini > 0) {
      const sig = fin < texto.length ? fin + 1 : fin;
      return { desde: ini - 1, hasta: fin, texto: '', cursor: Math.min(sig, texto.length) - (fin - ini + 1) };
    }
    return { desde: ini, hasta: Math.min(fin + 1, texto.length), texto: '', cursor: ini };
  }
  const nuevo = `\n${sangria}${MARCA.nota} `;
  return { desde: pos, hasta: pos, texto: nuevo, cursor: pos + nuevo.length };
}

module.exports = { MARCA, tipoLinea, textoDe, buscar, lineas, contar, antiguas, nota, zona, deTextcolor, intro,
  comentario, cierreTeX, ajustar, diferencia, aplicar };
