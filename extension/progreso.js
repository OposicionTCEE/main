// Tiempo restante y progreso de un tema (sin dependencias de VS Code, para poder probarlo aparte)
'use strict';
const { indiceTema, sinComentario, lineasTeX } = require('./parser');
const NC = require('./notasClaude');   // qué línea es una nota para Claude (main/ESCRITURA.md, «Notas para Claude»)
// sin comentarios, como lee TeX las notas para Claude (%>, %>> y %<<): una línea de nota no parte un párrafo ni una palabra (parser.js)
const sinComentarios = (ls) => lineasTeX(ls).map(([t, s]) => t + s).join('');

// Unidades de trabajo que vale cada pendiente
const PESOS = { vacio: 1, nota: 0.5, ojo: 0.3, sinPdf: 1, ocr: 0.02, ocrMax: 2, testError: 1, testBlanco: 0.5 };
// Ritmo inicial supuesto (minutos por unidad) y cuántas unidades "pesa" esa suposición frente a tus datos reales
const RITMO_INICIAL = 30, PESO_INICIAL = 10;
// Introducción y Conclusión no cuentan como trabajo pendiente
const NO_CUENTAN = /^(Introducci|Conclusi|Preguntas\s+Test)/i;
// Temas poco desarrollados: un tema tiene ~24 epígrafes finales en el cuerpo (mediana del temario). Si el cuerpo tiene menos
// de PALABRAS_MINIMAS, lo que falta hasta ese mínimo se expresa en epígrafes (24 × fracción que falta) y se cuenta como pendiente,
// descontando los epígrafes vacíos que ya se cuentan. Así un tema vacío o muy escueto no aparece como casi terminado.
const EPIGRAFES_TIPICOS = 24, PALABRAS_MINIMAS = 5000;

/** Posición [inicio, fin) del contenido de \macro{…} (llaves equilibradas), o null */
function bloque(texto, macro) {
  const m = new RegExp(`\\\\${macro}\\s*\\{`).exec(texto);
  if (!m) return null;
  let prof = 0;
  for (let j = m.index + m[0].length - 1; j < texto.length; j++) {
    const c = texto[j];
    if (c === '\\') { j++; continue; }
    if (c === '{') prof++;
    else if (c === '}' && --prof === 0) return [m.index, m.index + m[0].length, j];
  }
  return null;
}

/** Notas pendientes del bloque \modificaciones: \item o párrafos (sin contar "Última modificación: …") */
function contarNotas(contenido) {
  const items = (contenido.match(/\\item\b/g) || []).length;
  if (items) return items;
  return contenido.split(/\n\s*\n/)
    .map((p) => p.trim())
    .filter((p) => p && !/^(\\[a-z]+\{)*\s*Última modificación/i.test(p)).length;
}

/** Errores de tipo OCR / Markdown pegado: # sueltos, **, �, caracteres de control, [Seguro]/[Probable]/[Suposición] */
function contarOcr(texto) {
  const t = texto
    .replace(/\\(href|url)\s*\{[^{}]*\}/g, ' ')   // los # de las direcciones web son correctos
    .replace(/#\d/g, ' ');                          // parámetros de macros (#1)
  const n = (rx) => (t.match(rx) || []).length;
  return n(/(^|[^\\])#/g) + n(/\*\*/g) + n(/�/g)
    + n(/[\u0000-\u0008\u000B\u000C\u000E-\u001F​-‏-]/g)
    + n(/\[(Seguro|Probable|Suposición)\]/g);
}

/**
 * Las notas para Claude en comentario (%> y zonas %>> … %<<) de \modificaciones que hacen párrafo aparte: LaTeX no las ve, pero
 * cada una es una nota pendiente, como cuando iba en magenta (main/PROGRESO.md, «Nota pendiente»). Una línea %> vacía separa sus
 * párrafos (una nota de varios cuenta tantos como tenía); la que va pegada a un párrafo con texto ya cuenta con él; las líneas %<<,
 * las %>> sin instrucción y las de solo comentario no cuentan. crudas: las líneas del cuerpo; b: el bloque en el cuerpo leído como TeX.
 */
function notasClaudeAparte(crudas, b) {
  const lt = lineasTeX(crudas), inicio = [];
  let acc = 0;
  for (const [t, s] of lt) { inicio.push(acc); acc += t.length + s.length; }
  const linea = (pos) => { let lo = 0, hi = inicio.length - 1; while (lo < hi) { const m = (lo + hi + 1) >> 1; if (inicio[m] <= pos) lo = m; else hi = m - 1; } return lo; };
  const a = linea(b[1]), z = linea(b[2]);
  let n = 0, conTexto = false, conNota = false;
  const cerrar = () => { if (conNota && !conTexto) n++; conNota = false; conTexto = false; };
  for (let i = a; i <= z; i++) {
    const l = crudas[i], tipo = NC.tipoLinea(l), dicho = NC.textoDe(l).trim();
    if (tipo === 'nota' && !dicho) { cerrar(); continue; }
    if (tipo) { if (dicho && tipo !== 'cierra') conNota = true; continue; }
    // lo que LaTeX ve de la línea, solo lo de dentro de las llaves del bloque
    let t = lt[i][0];
    if (i === z) t = t.slice(0, Math.max(0, b[2] - inicio[i]));
    if (i === a) t = t.slice(Math.max(0, b[1] - inicio[i]));
    if (t.trim()) conTexto = true;
    else if (!l.includes('%')) cerrar();   // línea en blanco: acaba el párrafo (una de solo comentario, no: LaTeX no la ve)
  }
  cerrar();
  return n;
}

/**
 * Pendientes del tema. estadoPdf: 'ok' | 'error' | null (null = nunca compilado aquí: no penaliza)
 * Devuelve { vacios, llenos, notas, ojo, sinPdf, ocr, unidades, otros }
 */
function pendientes(texto, estadoPdf) {
  const lineas = texto.split('\n');
  const ini = lineas.findIndex((l) => /\\begin\{document\}/.test(sinComentario(l)));
  const cuerpo = sinComentarios(lineas.slice(ini >= 0 ? ini + 1 : 0));

  const b = bloque(cuerpo, 'modificaciones');
  const notas = b ? contarNotas(cuerpo.slice(b[1], b[2])) + notasClaudeAparte(lineas.slice(ini >= 0 ? ini + 1 : 0), b) : 0;
  const resto = b ? cuerpo.slice(0, b[0]) + cuerpo.slice(b[2] + 1) : cuerpo;

  let vacios = 0, llenos = 0;
  const hojas = (ns) => ns.forEach((n) => { if (n.hijos.length) hojas(n.hijos); else if (n.vacio) vacios++; else llenos++; });
  const indice = indiceTema(texto);
  const cuerpoIdx = indice.filter((n) => !NO_CUENTAN.test(n.titulo));
  hojas(cuerpoIdx);

  // palabras del cuerpo (sin Introducción, Conclusión ni \modificaciones): solo para detectar temas esqueleto
  const todas = texto.split('\n');
  let palabras = 0;
  cuerpoIdx.forEach((n) => {
    const k = indice.indexOf(n);
    const fin = k + 1 < indice.length ? indice[k + 1].linea : todas.length;
    let t = sinComentarios(todas.slice(n.linea, fin));
    const bm = bloque(t, 'modificaciones'); if (bm) t = t.slice(0, bm[0]) + t.slice(bm[2] + 1);
    palabras += (t.replace(/\\[a-zA-Z]+\*?/g, ' ').match(/[A-Za-zÁÉÍÓÚáéíóúñÑüÜ]{3,}/g) || []).length;
  });
  const faltan = Math.round(Math.max(0, EPIGRAFES_TIPICOS * Math.max(0, 1 - palabras / PALABRAS_MINIMAS) - vacios) * 10) / 10;

  const ojo = (resto.match(/\bOJO\b/g) || []).length;
  const ocr = contarOcr(resto);
  const sinPdf = estadoPdf === 'error' ? 1 : 0;
  const otros = notas * PESOS.nota + ojo * PESOS.ojo + sinPdf * PESOS.sinPdf + Math.min(PESOS.ocrMax, ocr * PESOS.ocr);
  return { vacios, faltan, llenos, palabras, notas, ojo, sinPdf, ocr, otros, unidades: (vacios + faltan) * PESOS.vacio + otros };
}

/** Une los ficheros de progreso de todos los equipos (cada Mac escribe solo el suyo: sin conflictos al sincronizar) */
function combinar(equipos) {
  const temas = {};
  let minutos = 0, unidades = 0;
  for (const eq of equipos) {
    for (const [cod, d] of Object.entries((eq && eq.temas) || {})) {
      const t = temas[cod] || (temas[cod] = { minutos: 0, unidades: 0, base: null, hecho: null });
      t.minutos += d.minutos || 0;
      t.unidades += d.unidades || 0;
      if (d.base != null) t.base = Math.max(t.base == null ? 0 : t.base, d.base);
      if (d.hecho && (!t.hecho || d.hecho.fecha > t.hecho.fecha)) t.hecho = d.hecho;
      minutos += d.minutos || 0;
      unidades += d.unidades || 0;
    }
  }
  return { temas, ritmo: { minutos, unidades } };
}

/** Minutos por unidad: tu ritmo real, suavizado con la suposición inicial mientras hay pocos datos */
function ritmo(r) {
  return (r.minutos + RITMO_INICIAL * PESO_INICIAL) / (r.unidades + PESO_INICIAL);
}

/** Unidades por las preguntas de test del tema cuya última respuesta fue un error o quedó en blanco */
const unidadesTest = (t) => (t ? (t.errores || 0) * PESOS.testError + (t.blancos || 0) * PESOS.testBlanco : 0);

/**
 * {minutos, pct, hecho, test} del tema. test = {errores, blancos} de sus preguntas de test (última respuesta).
 * Un error de test es grave: cuenta como pendiente incluso en un tema marcado como hecho.
 */
function estimar(p, datosTema, r, test) {
  const ut = unidadesTest(test);
  if (datosTema && datosTema.hecho && datosTema.hecho.valor) {
    if (!ut) return { minutos: 0, pct: 100, hecho: true, test: 0 };
    const llenos = p.llenos * PESOS.vacio;
    return { minutos: ut * ritmo(r), pct: llenos + ut > 0 ? Math.round((100 * llenos) / (llenos + ut)) : 0, hecho: true, test: ut };
  }
  const base = datosTema && datosTema.base != null ? datosTema.base : p.otros;
  const hechas = p.llenos * PESOS.vacio + Math.max(0, base - p.otros);
  const unidades = p.unidades + ut;
  const total = hechas + unidades;
  return {
    test: ut,
    minutos: unidades * ritmo(r),
    pct: total > 0 ? Math.round((100 * hechas) / total) : 100,
    hecho: false,
  };
}

function formatoTiempo(min) {
  const m = min > 60 ? Math.round(min / 5) * 5 : Math.round(min);
  const h = Math.floor(m / 60), r = m % 60;
  return h ? (r ? `${h} h ${r} min` : `${h} h`) : `${r} min`;
}

module.exports = { PESOS, unidadesTest, pendientes, combinar, ritmo, estimar, formatoTiempo, contarNotas, contarOcr };
