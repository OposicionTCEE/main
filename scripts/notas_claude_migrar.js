#!/usr/bin/env node
// Pasa las notas antiguas para Claude, \textcolor{magenta}{…}, al formato nuevo de comentarios: %> nota, y %>> instrucción … %<<
// para una zona que envuelve texto del tema (reglas: main/ESCRITURA.md, «Notas para Claude», y main/GUIA_TEMAS.md §7 y §8.3).
// La lógica de las notas es la de extension/notasClaude.js (nota, zona, antiguas…), la misma del panel y de la app.
//
//   node main/scripts/notas_claude_migrar.js previa <carpeta temario> <decisiones.json> <salida.html> [--compilar]
//       calcula la conversión de cada tema, la comprueba y escribe la vista previa (una página HTML). Guarda en decisiones.json
//       la suma (sha256) de cada main.tex y la del resultado, y lo que queda de cada nota. Con --compilar compila además,
//       con pdflatex, cada tema sin las notas y convertido, y compara el texto de los dos PDF (pdftotext).
//   node main/scripts/notas_claude_migrar.js aplicar <carpeta temario> <decisiones.json> [códigos de tema…]
//       reescribe esos main.tex (todos los de la previa si no se indica ninguno). Se niega con un tema que ha cambiado desde
//       la previa, que da otro resultado o que tiene dudas sin resolver.
//
// Qué se hace con cada nota:
//   - Corta (sin línea en blanco dentro, ni \footnote, ni título, ni fórmula de bloque, ni figura): automática. Su contenido,
//     tal cual, pasa a líneas %> en el sitio de la nota (una por línea); si la nota ocupa sus líneas enteras, esas líneas pasan a
//     ser las %>. Una nota magenta metida dentro de otra que pasa a %> se queda en ella sin su \textcolor.
//   - Larga: según decisiones.json, escrito a mano tras leerla entera: «nota» (todo pasa a %>, deja de salir en el PDF), «zona»
//     (el texto envuelto sigue en el PDF, entre %>> y %<<; las piezas de «instruccion» van a la línea %>> y las de «dentro», a
//     notas %> en su sitio) o «duda» (se aplica la «propuesta» en la previa, pero aplicar se niega hasta cambiarla por nota o zona).
//
// decisiones.json lleva texto de los temas: nunca va al repositorio. Prueba con texto inventado: scripts/prueba_notas_claude_migrar.js
'use strict';
const fs = require('fs');
const path = require('path');
const os = require('os');
const crypto = require('crypto');
const { execFileSync, spawn } = require('child_process');
const N = require('../extension/notasClaude');

const suma = (t) => crypto.createHash('sha256').update(t, 'utf8').digest('hex');
const ls = (d) => { try { return fs.readdirSync(d); } catch (e) { return []; } };
const orden = (c) => c.split('.').map((x) => (/^\d+$/.test(x) ? x.padStart(3, '0') : x)).join('.');

/** Los temas de la carpeta: [{codigo, ruta (relativa a la carpeta), abs}] */
function temas(carpeta) {
  const v = [];
  for (const e of ls(carpeta).filter((x) => /^Ejercicio-/.test(x)))
    for (const p of ls(path.join(carpeta, e)).filter((x) => /^Parte-/.test(x)))
      for (const t of ls(path.join(carpeta, e, p))) {
        const abs = path.join(carpeta, e, p, t, 'main.tex');
        if (fs.existsSync(abs)) v.push({ codigo: t, ruta: [e, p, t, 'main.tex'].join('/'), abs });
      }
  return v.sort((a, b) => orden(a.codigo).localeCompare(orden(b.codigo)));
}

// ——— cómo es cada nota

/** Por qué una nota es larga (vacío: corta) */
function motivosLarga(c) {
  const m = [];
  if (/\n[ \t]*\r?\n/.test(c)) m.push('párrafos');
  if (/\\footnote\b/.test(c)) m.push('nota al pie');
  if (/\\(?:part|chapter|section|subsection|subsubsection|paragraph|subparagraph|anexo)\b\*?/.test(c)) m.push('título');
  if (/\\\[|\$\$|\\eqblock\b|\\begin\{(?:equation|align|gather|multline|eqnarray|displaymath|flalign)\*?\}/.test(c)) m.push('fórmula de bloque');
  if (/\\(?:imagenfit|imagenfithorizontal|includegraphics)\b/.test(c)) m.push('figura');
  return m;
}

/** El contenido sin las envolturas \textcolor{magenta}{…} de las notas que lleva dentro (para una nota que pasa entera a %>) */
function aplanar(c) {
  for (let v = 0; v < 50; v++) {
    const a = N.antiguas(c);
    if (!a.length) return c;
    const x = a[a.length - 1];
    c = c.slice(0, x.desde) + c.slice(x.contenido.desde, x.contenido.hasta) + c.slice(x.hasta);
  }
  return c;
}

/** El texto de una instrucción, tal cual, sin las líneas en blanco de los bordes ni la sangría común de sus líneas */
function normalizarInstr(s) {
  let L = String(s).replace(/\r/g, '').split('\n');
  const primeraEnBlanco = !L[0].trim();
  while (L.length && !L[0].trim()) L.shift();
  while (L.length && !L[L.length - 1].trim()) L.pop();
  if (!L.length) return '';
  L = L.map((l) => l.replace(/[ \t]+$/, ''));
  const desde = primeraEnBlanco ? 0 : 1;
  if (!primeraEnBlanco) L[0] = L[0].replace(/^[ \t]+/, '');
  const sangrias = L.slice(desde).filter((l) => l.trim()).map((l) => /^[ \t]*/.exec(l)[0].length);
  const comun = sangrias.length ? Math.min(...sangrias) : 0;
  for (let k = desde; k < L.length; k++) L[k] = L[k].trim() ? L[k].slice(comun) : '';
  return L.join('\n');
}

/** Las líneas %> de una instrucción, sin sangría (las escribe notasClaude.nota) */
function lineasDeNota(instr) {
  const r = N.nota('', 0, instr);
  return N.aplicar('', r).replace(/\n$/, '').split('\n');
}

const letras = (s) => [...String(s).replace(/\s+/g, '')].sort().join('');   // los caracteres, sin blancos ni orden
const normal = (s) => String(s).replace(/\s+/g, ' ').trim();
const lineaDe = (t, i) => { let n = 1; for (let k = t.indexOf('\n'); k >= 0 && k < i; k = t.indexOf('\n', k + 1)) n++; return n; };

/** Quita la pieza [i, j) de s sin dejar una línea en blanco donde había texto ni dos espacios seguidos */
function quitarPieza(s, i, j) {
  const ini = s.lastIndexOf('\n', i - 1) + 1;
  let fin = s.indexOf('\n', j);
  if (fin < 0) fin = s.length;
  const antes = s.slice(ini, i), despues = s.slice(j, fin);
  if (!antes.trim() && !despues.trim() && (ini > 0 || fin < s.length)) {
    // la pieza ocupaba sus líneas enteras: fuera también las líneas (con un salto)
    return fin < s.length ? s.slice(0, ini) + s.slice(fin + 1) : s.slice(0, Math.max(0, ini - 1));
  }
  if (/[ \t]$/.test(antes) && /^[ \t]/.test(despues)) return s.slice(0, i).replace(/[ \t]+$/, '') + ' ' + s.slice(j).replace(/^[ \t]+/, '');
  if (!despues.trim()) return sinBlancoFinal(s.slice(0, i)) + s.slice(j);   // al final de su línea: sin espacios detrás
  return s.slice(0, i) + s.slice(j);
}

/** Sin los espacios del final (salvo el de un «\ », que se queda) */
function sinBlancoFinal(s) {
  const m = /[ \t]+$/.exec(s);
  if (!m) return s;
  let n = 0;
  while (m.index - 1 - n >= 0 && s[m.index - 1 - n] === '\\') n++;
  return n % 2 ? s.slice(0, m.index + 1) : s.slice(0, m.index);
}

/** Lo blanco que hay que dejar en el borde de un texto desenvuelto para que LaTeX lea lo mismo */
function borde(ws, yaHayParrafo, yaHayEspacio) {
  if (!ws) return '';
  if (/\n[ \t]*\r?\n/.test(ws)) return yaHayParrafo ? '' : '\n\n';
  return yaHayEspacio ? '' : ' ';
}

/** El texto envuelto de una zona: el contenido sin las piezas de la instrucción ni las de dentro. {W, rangos: [[a, b) en el contenido]} */
function envuelto(contenido, piezas) {
  let W = contenido;
  const rangos = [];
  const pos = piezas.map((p) => ({ p, i: contenido.indexOf(p) }));
  for (const x of pos) if (x.i < 0) return { error: `no encuentro en la nota la pieza «${x.p.slice(0, 60)}…»` };
  for (const x of pos) if (contenido.indexOf(x.p, x.i + 1) >= 0) return { error: `la pieza «${x.p.slice(0, 60)}…» sale más de una vez` };
  pos.sort((a, b) => b.i - a.i);
  for (const x of pos) { W = quitarPieza(W, x.i, x.i + x.p.length); rangos.push([x.i, x.i + x.p.length]); }
  return { W, rangos };
}

// ——— el plan: qué se hace con cada nota

function claveDecision(d) { return `${d.linea}:${normal(d.empieza).slice(0, 40)}`; }

/**
 * Las notas antiguas del texto con lo que se hará con cada una. decs: las decisiones del tema (notas largas). Devuelve
 * {notas, errores, sinUsar}. Cada nota: {k, desde, hasta, cDesde, cHasta, linea, lineaFin, contenido, padre, motivos, tipo
 * ('corta' | 'larga'), efectiva ('nota' | 'zona' | 'dentro'), dec, piezas, dentro}
 */
function planear(texto, decs) {
  const errores = [];
  const usadas = new Set();
  const notas = N.antiguas(texto).map((a, k) => ({
    k, desde: a.desde, hasta: a.hasta, cDesde: a.contenido.desde, cHasta: a.contenido.hasta,
    linea: lineaDe(texto, a.desde), lineaFin: lineaDe(texto, a.hasta - 1), contenido: texto.slice(a.contenido.desde, a.contenido.hasta),
  }));
  for (const n of notas) {
    n.padre = -1;
    for (let j = n.k - 1; j >= 0; j--) if (notas[j].desde < n.desde && notas[j].hasta >= n.hasta) { n.padre = j; break; }
    n.motivos = motivosLarga(n.contenido);
    n.tipo = n.motivos.length ? 'larga' : 'corta';
  }
  for (const n of notas) {
    // dentro de una nota que pasa entera a %>: se queda en ella, sin su \textcolor
    for (let j = n.padre; j >= 0; j = notas[j].padre) if (notas[j].efectiva === 'nota' || notas[j].efectiva === 'dentro') { n.efectiva = 'dentro'; n.enNota = j; break; }
    if (n.efectiva === 'dentro') continue;
    if (n.tipo === 'corta') { n.efectiva = 'nota'; continue; }
    // la decisión de una larga: por su principio (y la línea más cercana, si hay varias que empiezan igual)
    const ini = normal(n.contenido);
    const cand = (decs || []).filter((d) => !usadas.has(d) && d.empieza && ini.startsWith(normal(d.empieza)));
    cand.sort((a, b) => Math.abs(a.linea - n.linea) - Math.abs(b.linea - n.linea));
    const d = cand[0];
    if (!d) { errores.push(`línea ${n.linea}: nota larga (${n.motivos.join(', ')}) sin decisión; empieza «${ini.slice(0, 70)}»`); n.efectiva = 'nota'; n.sinDecision = true; continue; }
    usadas.add(d);
    n.dec = d;
    const efectiva = d.decision === 'duda' ? d.propuesta : d.decision;
    if (efectiva !== 'nota' && efectiva !== 'zona') { errores.push(`línea ${n.linea}: decisión «${d.decision}» (propuesta «${d.propuesta}») no válida`); n.efectiva = 'nota'; continue; }
    n.efectiva = efectiva;
    if (efectiva === 'zona') {
      n.piezas = d.instruccion || [];
      n.dentro = d.dentro || [];
      if (!n.piezas.length && !n.dentro.length) errores.push(`línea ${n.linea}: zona sin instrucción`);
      const r = envuelto(n.contenido, [...n.piezas, ...n.dentro]);
      if (r.error) { errores.push(`línea ${n.linea}: ${r.error}`); n.efectiva = 'nota'; continue; }
      const sinInstr = envuelto(n.contenido, n.piezas).W.trim();
      if (d.texto_empieza && !normal(sinInstr).startsWith(normal(d.texto_empieza))) errores.push(`línea ${n.linea}: el texto envuelto no empieza por «${d.texto_empieza}»`);
      if (d.texto_acaba && !normal(sinInstr).endsWith(normal(d.texto_acaba))) errores.push(`línea ${n.linea}: el texto envuelto no acaba en «${d.texto_acaba}»`);
      n.rangos = r.rangos.map(([a, b]) => [n.cDesde + a, n.cDesde + b]);
      // ¿la instrucción estaba al principio o al final, o se ha movido a la cabecera desde el medio?
      n.movidas = n.piezas.filter((p) => { const i = n.contenido.indexOf(p); return n.contenido.slice(0, i).trim() && n.contenido.slice(i + p.length).trim(); });
    }
  }
  const sinUsar = (decs || []).filter((d) => !usadas.has(d));
  return { notas, errores, sinUsar };
}

// ——— la conversión

/** La línea que contiene la posición i: {ini, fin (sin \n ni \r), cr} */
function lineaEn(t, i) {
  const ini = t.lastIndexOf('\n', i - 1) + 1;
  let fin = t.indexOf('\n', i);
  if (fin < 0) fin = t.length;
  const cr = fin > ini && t[fin - 1] === '\r';
  return { ini, fin: cr ? fin - 1 : fin, cr };
}

/** Pone una nota (instrucción ya normalizada) en lugar de t[d, h): si ocupa sus líneas enteras, esas líneas pasan a ser las %>; si no, nota() */
function ponerNota(t, d, h, instr) {
  const a = lineaEn(t, d), b = lineaEn(t, h);
  const antes = t.slice(a.ini, d), despues = t.slice(h, b.fin);
  if (!antes.trim() && !despues.trim()) {
    const sangria = /^[ \t]*/.exec(antes)[0], eol = a.cr ? '\r\n' : '\n';
    const bloque = lineasDeNota(instr).map((s) => sangria + s).join(eol);
    return t.slice(0, a.ini) + bloque + t.slice(b.fin);
  }
  // al final de su línea: el texto de delante, sin los espacios que quedarían sueltos al final
  const delante = despues.trim() ? t.slice(0, d) : sinBlancoFinal(t.slice(0, d));
  const t2 = delante + t.slice(h);
  return N.aplicar(t2, N.nota(t2, delante.length, instr));
}

/** Pone en su sitio, como notas %>, las piezas de dentro de una zona ya puesta (de la última a la primera) */
function ponerDentro(t, desde, piezas) {
  const pos = piezas.map((p) => ({ p, i: t.indexOf(p, desde) })).sort((x, y) => y.i - x.i);
  for (const x of pos) {
    if (x.i < 0) throw new Error(`no encuentro la pieza de dentro «${x.p.slice(0, 50)}…» tras poner la zona`);
    t = ponerNota(t, x.i, x.i + x.p.length, normalizarInstr(x.p));
  }
  return t;
}

/** Desenvuelve la nota actual (en t) en su texto W: {t2, zs, ze} (el texto envuelto, ya sin bordes blancos, en t2[zs, ze)) */
function desenvolver(t, a, W) {
  const izq = /^\s*/.exec(W)[0], der = /\s*$/.exec(W.slice(izq.length))[0];
  const nucleo = W.slice(izq.length, W.length - der.length);
  const antes = t.slice(0, a.desde), despues = t.slice(a.hasta);
  const lead = borde(izq, /(^|\n)[ \t]*\r?\n[ \t]*$/.test(antes) || !antes.trim(), !antes || /\s$/.test(antes));
  const trail = borde(der, /^[ \t]*\r?\n[ \t]*\r?\n/.test(despues) || !despues.trim(), !despues || /^\s/.test(despues));
  const t2 = antes + lead + nucleo + trail + despues;
  return { t2, zs: antes.length + lead.length, ze: antes.length + lead.length + nucleo.length };
}

/**
 * Convierte el texto según el plan, de la última nota a la primera. Devuelve {texto, esperado, errores, pasos}: esperado es el texto
 * con las notas quitadas y las zonas desenvueltas, sin comentarios nuevos (lo que debe dar el mismo PDF que el convertido).
 */
function convertir(texto, plan) {
  let t = texto, e = texto;
  const errores = [], pasos = [];
  const lista = plan.notas.filter((n) => n.efectiva !== 'dentro').sort((x, y) => y.desde - x.desde);
  for (const n of lista) {
    try {
      const a = N.antiguas(t).find((x) => x.desde === n.desde), b = N.antiguas(e).find((x) => x.desde === n.desde);
      if (!a || !b) throw new Error('no la encuentro al convertir');
      const contenido = t.slice(a.contenido.desde, a.contenido.hasta);
      if (n.efectiva === 'nota') {
        const instr = normalizarInstr(aplanar(contenido));
        t = ponerNota(t, a.desde, a.hasta, instr);
        // en el esperado, la nota se quita (con sus líneas, si las ocupa enteras)
        const la = lineaEn(e, b.desde), lb = lineaEn(e, b.hasta);
        if (!e.slice(la.ini, b.desde).trim() && !e.slice(b.hasta, lb.fin).trim()) {
          const finConSalto = lb.fin + (lb.cr ? 1 : 0) < e.length ? lb.fin + (lb.cr ? 2 : 1) : e.length;
          e = e.slice(0, la.ini) + e.slice(finConSalto);
        } else e = e.slice(0, b.desde) + e.slice(b.hasta);
        pasos.push({ k: n.k, tipo: 'nota', instruccion: instr, lineas: lineasDeNota(instr) });
        // (i) en la nota: su texto entero en la instrucción
        if (letras(aplanar(n.contenido)) !== letras(instr)) errores.push(`línea ${n.linea}: la instrucción no tiene el mismo texto que la nota`);
      } else {
        const r1 = envuelto(contenido, n.piezas), header = n.piezas.map(normalizarInstr).join('\n');
        if (r1.error) throw new Error(r1.error);
        const { t2, zs, ze } = desenvolver(t, a, r1.W);
        const z = N.zona(t2, zs, ze, header);
        t = N.aplicar(t2, z);
        if (n.dentro.length) t = ponerDentro(t, z.desde, n.dentro);
        // el esperado: el texto envuelto sin las piezas de dentro
        const contE = e.slice(b.contenido.desde, b.contenido.hasta), r2 = envuelto(contE, [...n.piezas, ...n.dentro]);
        if (r2.error) throw new Error(r2.error);
        e = desenvolver(e, b, r2.W).t2;
        pasos.push({ k: n.k, tipo: 'zona', instruccion: header, lineas: lineasDeNota(header).map((s, i) => (i ? s : s.replace(/^%>/, '%>>'))),
          dentro: n.dentro.map(normalizarInstr), texto: r2.W.trim() });
        // (i) en la nota: instrucción + texto envuelto + piezas de dentro = la nota entera
        const r0 = envuelto(n.contenido, [...n.piezas, ...n.dentro]);
        if (letras(aplanar(n.contenido)) !== letras(header + aplanar(r0.W) + n.dentro.join(''))) errores.push(`línea ${n.linea}: instrucción + texto envuelto no dan la nota entera`);
      }
    } catch (err) { errores.push(`línea ${n.linea}: ${err.message}`); }
  }
  return { texto: t, esperado: e, errores, pasos };
}

// ——— comprobaciones

/** Las fichas que lee TeX (sin comentarios), con su posición: [{v, p}]. ' ' es un espacio y '\par' un párrafo */
function fichasTeX(texto) {
  const out = [];
  let off = 0;
  for (const raw of texto.split('\n')) {
    let linea = raw.endsWith('\r') ? raw.slice(0, -1) : raw;
    const c = N.comentario(linea);
    let conFin = c < 0;
    linea = c >= 0 ? linea.slice(0, c) : linea.replace(/ +$/, '');
    let estado = 'N';
    for (let j = 0; j < linea.length;) {
      const ch = linea[j];
      if (ch === '\\') {
        if (j + 1 >= linea.length) { out.push({ v: '\\ ', p: off + j }); j++; estado = 'S'; conFin = false; continue; }
        if (/[A-Za-z]/.test(linea[j + 1])) {
          let k = j + 1;
          while (k < linea.length && /[A-Za-z]/.test(linea[k])) k++;
          out.push({ v: linea.slice(j, k), p: off + j }); j = k; estado = 'S';
        } else {
          const s = linea[j + 1];
          out.push({ v: '\\' + s, p: off + j }); j += 2; estado = s === ' ' || s === '\t' ? 'S' : 'M';
        }
        continue;
      }
      if (ch === ' ' || ch === '\t') { if (estado === 'M') { out.push({ v: ' ', p: off + j }); estado = 'S'; } j++; continue; }
      out.push({ v: ch, p: off + j }); j++; estado = 'M';
    }
    if (conFin) {
      if (estado === 'N') out.push({ v: '\\par', p: off + linea.length });
      else if (estado === 'M') out.push({ v: ' ', p: off + linea.length });
    }
    off += raw.length + 1;
  }
  return out;
}

/** Espacios seguidos, uno; nada de espacios junto a un párrafo; párrafos seguidos, uno (LaTeX los trata igual) */
function normalizarFichas(f) {
  const out = [];
  const ult = () => (out.length ? out[out.length - 1].v : '\\par');
  for (const x of f) {
    if (x.v === ' ') { if (ult() === ' ' || ult() === '\\par') continue; out.push(x); }
    else if (x.v === '\\par') { while (out.length && ult() === ' ') out.pop(); if (ult() === '\\par') continue; out.push(x); }
    else out.push(x);
  }
  while (out.length && (ult() === ' ' || ult() === '\\par')) out.pop();
  return out;
}

/** Lo que se quita del original, en sus posiciones: las notas enteras y, de las zonas, la envoltura y la instrucción */
function quitados(plan) {
  const r = [];
  for (const n of plan.notas) {
    if (n.efectiva === 'nota') r.push([n.desde, n.hasta]);
    else if (n.efectiva === 'zona') { r.push([n.desde, n.cDesde], [n.hasta - 1, n.hasta], ...(n.rangos || [])); }
  }
  return r;
}

/**
 * (ii) Lo que lee LaTeX: el convertido sin comentarios debe dar las fichas del original quitando las de las notas (enteras, o la
 * envoltura y la instrucción de las zonas). Devuelve {reales, espacios}: los tramos en que difieren, explicados; los de «espacios»
 * solo cambian un espacio o un párrafo (se miran a mano: suelen ser el espacio de un salto de línea junto a una llave o a un \item).
 */
function comprobarTeX(original, convertido, plan) {
  const fuera = quitados(plan).sort((x, y) => x[0] - y[0]);
  const dentro = (p) => fuera.some(([a, b]) => p >= a && p < b);
  const A = normalizarFichas(fichasTeX(original).filter((x) => !dentro(x.p)));
  const B = normalizarFichas(fichasTeX(convertido));
  const reales = [], espacios = [];
  if (A.length === B.length && A.every((x, i) => x.v === B[i].v)) return { reales, espacios };
  const ver = (F, a, b) => F.slice(Math.max(0, a - 6), b + 6).map((x) => x.v).join('');
  for (const t of diffLineas(A.map((x) => x.v), B.map((x) => x.v))) {
    // solo un espacio de más o de menos, y no entre dos cosas que se escriben (dos letras, una orden y una letra, una llave y una
    // letra…): un espacio junto a una llave sola, a un \item o a un \end no se ve
    const [L, i0, i1] = t.a1 - t.a0 >= t.b1 - t.b0 ? [A, t.a0, t.a1] : [B, t.b0, t.b1];
    const corto = t.a1 - t.a0 >= t.b1 - t.b0 ? B.slice(t.b0, t.b1) : A.slice(t.a0, t.a1);
    const P = (L[i0 - 1] || { v: '' }).v, Q = (L[i1] || { v: '' }).v;
    const letra = (x) => x.length === 1 && !'{}$&#^_~ '.includes(x);
    const orden = (x) => /^\\[A-Za-z]+$/.test(x);
    const estructura = (x) => /^\\(?:end|begin|item|par|label|clearpage|newpage|noindent|indent|centering|vspace|bigskip|medskip|smallskip|part|chapter|section|subsection|subsubsection|paragraph|subparagraph|anexo)$/.test(x);
    const seVe = (letra(Q) || (orden(Q) && !estructura(Q))) && (letra(P) || P === '}' || (orden(P) && !estructura(P)));
    const solo = !corto.length && L.slice(i0, i1).every((x) => x.v === ' ') && !seVe;
    const la = lineaDe(original, (A[t.a0] || A[t.a0 - 1] || { p: 0 }).p), lb = lineaDe(convertido, (B[t.b0] || B[t.b0 - 1] || { p: 0 }).p);
    (solo ? espacios : reales).push({ linea: la, lineaConvertido: lb, texto: `línea ${la} del original (${lb} del convertido): «${ver(A, t.a0, t.a1)}» frente a «${ver(B, t.b0, t.b1)}»` });
  }
  return { reales, espacios };
}

/** (i) Nada se pierde ni se añade: los mismos caracteres (sin blancos ni %) en el original sin las envolturas que en el convertido sin las marcas */
function comprobarCaracteres(original, convertido, plan) {
  const quitar = [];
  for (const n of plan.notas) quitar.push([n.desde, n.cDesde], [n.hasta - 1, n.hasta]);
  quitar.sort((x, y) => y[0] - x[0]);
  let o = original;
  for (const [a, b] of quitar) o = o.slice(0, a) + o.slice(b);
  const c = convertido.split('\n').map((l) => (N.tipoLinea(l) ? N.textoDe(l) : l)).join('\n');
  const cuenta = (s) => { const m = new Map(); for (const ch of s.replace(/[\s%]/g, '')) m.set(ch, (m.get(ch) || 0) + 1); return m; };
  const A = cuenta(o), B = cuenta(c);
  const dif = [];
  for (const k of new Set([...A.keys(), ...B.keys()])) if ((A.get(k) || 0) !== (B.get(k) || 0)) dif.push(`«${k}» ${A.get(k) || 0}→${B.get(k) || 0}`);
  return dif.length ? `los caracteres no cuadran: ${dif.slice(0, 8).join(', ')}` : null;
}

// ——— diferencias por líneas (Myers), para la vista previa

function diffLineas(a, b) {
  const ids = new Map(), id = (s) => { if (!ids.has(s)) ids.set(s, ids.size); return ids.get(s); };
  const A = a.map(id), B = b.map(id);
  let p = 0;
  while (p < A.length && p < B.length && A[p] === B[p]) p++;
  let s = 0;
  while (s < A.length - p && s < B.length - p && A[A.length - 1 - s] === B[B.length - 1 - s]) s++;
  const X = A.slice(p, A.length - s), Y = B.slice(p, B.length - s), n = X.length, m = Y.length, max = n + m;
  const tramos = [];
  if (!n && !m) return tramos;
  const v = new Int32Array(2 * max + 2), traza = [];
  let fin = false;
  for (let d = 0; d <= max && !fin; d++) {
    traza.push(v.slice());
    for (let k = -d; k <= d; k += 2) {
      let x = k === -d || (k !== d && v[k - 1 + max] < v[k + 1 + max]) ? v[k + 1 + max] : v[k - 1 + max] + 1;
      let y = x - k;
      while (x < n && y < m && X[x] === Y[y]) { x++; y++; }
      v[k + max] = x;
      if (x >= n && y >= m) { fin = true; break; }
    }
  }
  // camino hacia atrás: los pares iguales
  const iguales = [];
  let x = n, y = m;
  for (let d = traza.length - 1; d >= 0 && (x > 0 || y > 0); d--) {
    const vv = traza[d], k = x - y;
    const prevK = k === -d || (k !== d && vv[k - 1 + max] < vv[k + 1 + max]) ? k + 1 : k - 1;
    const px = vv[prevK + max], py = px - prevK;
    while (x > px && y > py) { iguales.push([x - 1, y - 1]); x--; y--; }
    if (d > 0) { x = px; y = py; }
  }
  iguales.reverse();
  let ia = 0, ib = 0;
  for (const [i, j] of [...iguales, [n, m]]) {
    if (i > ia || j > ib) tramos.push({ a0: p + ia, a1: p + i, b0: p + ib, b1: p + j });
    ia = i + 1; ib = j + 1;
  }
  return tramos;
}

// ——— la vista previa

const esc = (s) => String(s).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;');

/** Las líneas [l0, l1) del original, con la nota resaltada: envoltura, instrucción y texto envuelto */
function lineasAntes(texto, l0, l1, plan) {
  const L = texto.split('\n');
  let off = 0;
  for (let k = 0; k < l0; k++) off += L[k].length + 1;
  const marcas = [];   // [a, b, clase]
  for (const n of plan.notas) {
    if (n.efectiva === 'nota' || n.efectiva === 'dentro') { if (n.efectiva === 'nota') marcas.push([n.desde, n.hasta, 'a-nota']); }
    else {
      marcas.push([n.desde, n.cDesde, 'a-env'], [n.hasta - 1, n.hasta, 'a-env'], [n.cDesde, n.hasta - 1, 'a-texto']);
      for (const [a, b] of n.rangos || []) marcas.push([a, b, 'a-instr']);
    }
  }
  const peso = { 'a-texto': 1, 'a-nota': 2, 'a-env': 3, 'a-instr': 3 };   // una nota metida en una zona se ve como nota
  const clase = (p) => { let c = ''; for (const [a, b, k] of marcas) if (p >= a && p < b && (!c || peso[k] >= peso[c])) c = k; return c; };
  const out = [];
  for (let k = l0; k < l1 && k < L.length; k++) {
    const l = L[k];
    let h = '', cur = null, buf = '';
    for (let j = 0; j <= l.length; j++) {
      const c = j < l.length ? clase(off + j) : null;
      if (c !== cur || j === l.length) {
        if (buf) h += cur ? `<span class="${cur}">${esc(buf)}</span>` : esc(buf);
        buf = ''; cur = c;
      }
      if (j < l.length) buf += l[j];
    }
    out.push(`<div class="l"><span class="n">${k + 1}</span><span class="c">${h || ' '}</span></div>`);
    off += l.length + 1;
  }
  return out.join('');
}

/** Las líneas [l0, l1) del convertido, con las de las notas y las zonas resaltadas */
function lineasDespues(texto, l0, l1, clases, nuevas) {
  const L = texto.split('\n'), out = [];
  for (let k = l0; k < l1 && k < L.length; k++) {
    const c = clases[k];
    const cl = !c ? (nuevas.has(k) ? 'd-partida' : '') : c.clase === 'zona' ? 'd-zona' : `d-${c.clase}`;
    const nivel = c && c.nivel ? ` style="border-left-width:${3 * c.nivel}px"` : '';
    out.push(`<div class="l ${cl}"${nivel}><span class="n">${k + 1}</span><span class="c">${esc(L[k]) || ' '}</span></div>`);
  }
  return out.join('');
}

const CSS = `
body{font:15px/1.45 -apple-system,BlinkMacSystemFont,"Segoe UI",Helvetica,Arial,sans-serif;margin:0;color:#1d1d1f;background:#f5f5f7}
header.barra{position:sticky;top:0;z-index:5;background:#fff;border-bottom:1px solid #d2d2d7;padding:8px 20px;display:flex;gap:12px;align-items:center;flex-wrap:wrap}
header.barra b{font-size:15px}
header.barra select{font-size:14px}
main{max-width:1500px;margin:0 auto;padding:10px 20px 80px}
h1{font-size:24px;margin:18px 0 6px} h2{font-size:20px;margin:36px 0 8px;padding-top:6px;border-top:2px solid #c4c4c9}
.caja{background:#fff;border:1px solid #d2d2d7;border-radius:10px;padding:14px 18px;margin:12px 0}
.resumen td{padding:2px 14px 2px 0} .resumen td.num{text-align:right;font-weight:600}
.ok{color:#1a7f37;font-weight:600} .mal{color:#c0392b;font-weight:600}
.dudas{background:#fff4e5;border:2px solid #e67e22}
.duda{background:#fff4e5;border:2px solid #e67e22;border-radius:8px;padding:8px 12px;margin:6px 0}
.duda b{color:#a04000}
.nota{background:#fff;border:1px solid #d2d2d7;border-radius:10px;margin:14px 0;overflow:hidden}
.nota .cab{padding:8px 14px;background:#fafafa;border-bottom:1px solid #e5e5ea;display:flex;gap:10px;flex-wrap:wrap;align-items:baseline}
.etq{display:inline-block;border-radius:6px;padding:1px 8px;font-size:13px;font-weight:600}
.e-auto{background:#e8e8ed;color:#333} .e-nota{background:#f5d0ef;color:#7d1a6e} .e-zona{background:#d4f0dc;color:#145a2a} .e-duda{background:#ffd8a8;color:#8a3b00}
.porque{padding:6px 14px;color:#333;font-size:14px;border-bottom:1px solid #eee}
.dos{display:grid;grid-template-columns:1fr 1fr;gap:0}
.dos>div{min-width:0;border-right:1px solid #eee} .dos>div:last-child{border-right:0}
.tit{font-size:12px;font-weight:600;color:#666;padding:4px 10px;background:#f7f7f9;border-bottom:1px solid #eee}
.cod{font:12.5px/1.45 Menlo,Consolas,monospace;max-height:460px;overflow:auto;padding:4px 0}
.l{display:flex;white-space:pre-wrap;word-break:break-word;border-left:3px solid transparent}
.l .n{flex:0 0 46px;text-align:right;color:#999;padding-right:8px;user-select:none}
.l .c{flex:1;min-width:0;padding-right:8px}
.a-nota{background:#fbd3f3;color:#6b0f5e}
.a-instr{background:#fbd3f3;color:#6b0f5e;outline:1px dashed #c03aa8}
.a-env{background:#e9b7e0;color:#6b0f5e;font-weight:700}
.a-texto{background:#e3f4e8}
.d-nota,.d-abre,.d-instruccion{background:#fbd3f3;color:#6b0f5e}
.d-abre,.d-cierra{font-weight:700} .d-cierra{background:#f3e0f0;color:#6b0f5e}
.d-zona{border-left-color:#c03aa8;background:#f3faf5}
.d-partida{background:#fff8d6}
.leyenda span{margin-right:12px;padding:1px 6px;border-radius:4px;font-size:13px}
.avisos li{color:#c0392b}
a{color:#0b63c4;text-decoration:none} a:hover{text-decoration:underline}
.salto{font-size:13px;margin-left:auto}
`;

/** Bloques de la vista previa: las líneas de cada nota (las que se tocan, juntas) y su sitio en el convertido */
function bloques(notas, A, B) {
  const tramos = diffLineas(A, B);
  const rangos = notas.filter((n) => n.efectiva !== 'dentro').map((n) => ({ a0: n.linea - 1, a1: n.lineaFin, notas: [n] }))
    .sort((x, y) => x.a0 - y.a0);
  // los tramos cambiados que tocan cada nota entran en su bloque
  for (const r of rangos) for (const t of tramos) if (t.a0 < Math.max(r.a1, r.a0 + 1) && Math.max(t.a1, t.a0 + 1) > r.a0) { r.a0 = Math.min(r.a0, t.a0); r.a1 = Math.max(r.a1, t.a1); }
  const juntos = [];
  for (const r of rangos) {
    const u = juntos[juntos.length - 1];
    if (u && r.a0 <= u.a1) { u.a1 = Math.max(u.a1, r.a1); u.notas.push(...r.notas); } else juntos.push({ ...r, notas: [...r.notas] });
  }
  // de una línea del original a la del convertido
  const mapa = (x, alFinal) => {
    let delta = 0;
    for (const t of tramos) {
      if (x < t.a0 || (x === t.a0 && !alFinal)) return x + delta;
      if (x <= t.a1 && (x < t.a1 || alFinal)) return alFinal ? t.b1 : t.b0;
      delta = t.b1 - t.a1;
    }
    return x + delta;
  };
  for (const b of juntos) { b.b0 = mapa(b.a0, false); b.b1 = mapa(b.a1, true); }
  return { juntos, tramos };
}

function htmlTema(r, idx, total, previo, siguiente) {
  const { tema, texto, conv, plan } = r;
  const A = texto.split('\n'), B = conv.texto.split('\n');
  const { juntos, tramos } = bloques(plan.notas, A, B), clases = N.lineas(conv.texto);
  const nuevas = new Set();
  for (const t of tramos) for (let k = t.b0; k < t.b1; k++) nuevas.add(k);
  const notas = plan.notas;
  const ctx = 2;
  const cuenta = { nota: 0, zona: 0, auto: 0, duda: 0, dentro: 0 };
  for (const n of notas) {
    if (n.efectiva === 'dentro') cuenta.dentro++;
    else if (n.tipo === 'corta') cuenta.auto++;
    else if (n.dec && n.dec.decision === 'duda') cuenta.duda++;
    else cuenta[n.efectiva]++;
  }
  const pl = (n, uno, varios) => (n === 1 ? uno : varios);
  let h = `<section id="t-${esc(tema.codigo)}"><h2>${esc(tema.codigo)} <span style="font-weight:400;font-size:15px;color:#666">${notas.length} ${pl(notas.length, 'nota', 'notas')}: `
    + `${cuenta.auto} ${pl(cuenta.auto, 'automática', 'automáticas')}${cuenta.zona ? `, ${cuenta.zona} ${pl(cuenta.zona, 'zona', 'zonas')}` : ''}`
    + `${cuenta.nota ? `, ${cuenta.nota} ${pl(cuenta.nota, 'larga que pasa entera a nota', 'largas que pasan enteras a nota')}` : ''}`
    + `${cuenta.duda ? `, <b style="color:#a04000">${cuenta.duda} ${pl(cuenta.duda, 'duda', 'dudas')}</b>` : ''}${cuenta.dentro ? `, ${cuenta.dentro} dentro de otra` : ''}</span>`
    + `<span class="salto" style="float:right">${previo ? `<a href="#t-${esc(previo)}">← ${esc(previo)}</a> · ` : ''}<a href="#arriba">índice</a>${siguiente ? ` · <a href="#t-${esc(siguiente)}">${esc(siguiente)} →</a>` : ''}</span></h2>`;
  const err = [...plan.errores, ...(r.comprobaciones.errores || [])];
  const esp = r.comprobaciones.espacios || [];
  h += `<div class="caja" style="font-size:14px">${tema.ruta} · Comprobaciones: ${r.comprobaciones.lineas.map((x) => `${x.ok ? '<span class="ok">✓</span>' : x.aviso ? '<span class="mal">⚠</span>' : '<span class="mal">✗</span>'} ${esc(x.nombre)}`).join(' · ')}`
    + `${r.comprobaciones.compilado && r.comprobaciones.lineas.some((x) => x.ok && /compilado/.test(x.nombre)) ? ` <span style="color:#666">(${esc(r.comprobaciones.compilado)})</span>` : ''}`
    + `${err.length ? `<ul class="avisos">${err.map((x) => `<li>${esc(x)}</li>`).join('')}</ul>` : ''}`
    + `${esp.length ? `<p style="margin:6px 0 0">Solo cambia un espacio en ${esp.map((x) => `la línea ${x.linea}`).join(', ')}: ${esc(r.comprobaciones.notaEspacios || 'sin efecto en el PDF.')}</p>` : ''}</div>`;
  for (const b of juntos) {
    const ns = b.notas.sort((x, y) => x.desde - y.desde);
    const a0 = Math.max(0, b.a0 - ctx), a1 = Math.min(A.length, b.a1 + ctx), b0 = Math.max(0, b.b0 - ctx), b1 = Math.min(B.length, b.b1 + ctx);
    const etiquetas = ns.map((n) => {
      if (n.tipo === 'corta') return '<span class="etq e-auto">automática</span>';
      if (n.dec && n.dec.decision === 'duda') return `<span class="etq e-duda">duda: se propone ${n.efectiva === 'zona' ? 'zona' : 'nota'}</span>`;
      return n.efectiva === 'zona' ? '<span class="etq e-zona">larga → zona</span>' : '<span class="etq e-nota">larga → nota entera</span>';
    });
    const lineasN = ns.map((n) => n.linea).filter((v, i, x) => x.indexOf(v) === i);
    h += `<div class="nota">${lineasN.map((l) => `<span id="n-${esc(tema.codigo)}-${l}"></span>`).join('')}<div class="cab"><b>${pl(lineasN.length, 'Línea', 'Líneas')} ${lineasN.join(', ')}</b> ${etiquetas.join(' ')}`
      + `${ns.length > 1 ? `<span style="color:#666;font-size:13px">${ns.length} notas en estas líneas</span>` : ''}</div>`;
    for (const n of ns.filter((x) => x.tipo === 'larga')) {
      const d = n.dec || {};
      h += `<div class="porque"><b>Línea ${n.linea}: ${n.efectiva === 'zona' ? 'zona' : 'nota entera'}</b> (larga: ${esc(n.motivos.join(', '))}). ${esc(d.porque || '')}`;
      if (n.efectiva === 'zona' && n.movidas && n.movidas.length) h += ' <i>La instrucción estaba en medio del texto y pasa a la cabecera de la zona.</i>';
      h += '</div>';
      if (d.decision === 'duda') h += `<div class="duda"><b>Duda para ti:</b> ${esc(d.pregunta || '')}</div>`;
    }
    h += `<div class="dos"><div><div class="tit">Antes</div><div class="cod">${lineasAntes(texto, a0, a1, plan)}</div></div>`
      + `<div><div class="tit">Después</div><div class="cod">${lineasDespues(conv.texto, b0, b1, clases, nuevas)}</div></div></div></div>`;
  }
  return h + '</section>';
}

function htmlPagina(resultados, resumen) {
  const opciones = resultados.map((r) => `<option value="t-${esc(r.tema.codigo)}">${esc(r.tema.codigo)} (${r.plan.notas.length})</option>`).join('');
  const dudas = [];
  for (const r of resultados) for (const n of r.plan.notas) if (n.dec && n.dec.decision === 'duda')
    dudas.push(`<li><a href="#n-${esc(r.tema.codigo)}-${n.linea}">${esc(r.tema.codigo)}, línea ${n.linea}</a>: ${esc(n.dec.pregunta || '')} <i>(se propone: ${n.efectiva === 'zona' ? 'zona' : 'nota'})</i></li>`);
  const largas = [];
  for (const r of resultados) for (const n of r.plan.notas) if (n.tipo === 'larga' && n.efectiva !== 'dentro')
    largas.push(`<a href="#n-${esc(r.tema.codigo)}-${n.linea}">${esc(r.tema.codigo)} l. ${n.linea}</a> <span class="etq ${n.dec && n.dec.decision === 'duda' ? 'e-duda' : n.efectiva === 'zona' ? 'e-zona' : 'e-nota'}">${n.dec && n.dec.decision === 'duda' ? 'duda' : n.efectiva === 'zona' ? 'zona' : 'nota'}</span>`);
  const s = resumen;
  const fila = (txt, n) => `<tr><td>${txt}</td><td class="num">${n}</td></tr>`;
  return `<!DOCTYPE html><html lang="es"><head><meta charset="utf-8"><title>Notas para Claude: vista previa del paso al formato nuevo</title>
<meta name="viewport" content="width=device-width, initial-scale=1"><style>${CSS}</style></head><body>
<header class="barra" id="arriba"><b>Notas para Claude: vista previa</b>
<label>Ir al tema: <select onchange="if(this.value)location.hash=this.value">${'<option value="">—</option>' + opciones}</select></label>
<a href="#dudas">Dudas (${dudas.length})</a> <a href="#largas">Notas largas (${largas.length})</a></header>
<main>
<h1>Paso de las notas magenta al formato nuevo</h1>
<div class="caja">
<p style="margin-top:0">Las notas para Claude dejan de ser <code>\\textcolor{magenta}{…}</code> y pasan a ser comentarios: una línea que empieza por <code>%&gt;</code>
es una nota, y <code>%&gt;&gt; instrucción</code> … <code>%&lt;&lt;</code> encierra una zona de texto del tema a la que se refiere la instrucción.
<b>Qué cambia en el PDF:</b> las notas ya no salen; el texto de una zona sigue saliendo, pero en negro en vez de en magenta. Nada se borra del <code>.tex</code>:
todo lo que decía cada nota sigue en el fichero, en sus líneas <code>%&gt;</code>.</p>
<table class="resumen">
${fila('Notas magenta que quedan', s.total)}
${fila('Temas con notas', `${s.temas} de ${s.temasTotal}`)}
${fila('Notas cortas: automáticas (pasan enteras a <code>%&gt;</code>)', s.auto)}
${fila('Notas largas, leídas una a una', s.largas)}
${fila('&nbsp;&nbsp;→ zonas (el texto sigue en el PDF)', s.zonas)}
${fila('&nbsp;&nbsp;→ pasan enteras a nota (dejan de salir en el PDF)', s.notasEnteras)}
${fila('&nbsp;&nbsp;→ dudas para ti (con una propuesta)', s.dudas)}
${s.dentro ? fila('Notas metidas dentro de otra que pasa a nota (se quedan en ella)', s.dentro) : ''}
</table>
<p>Comprobaciones, tema a tema: ${s.comprobaciones}</p>
<p class="leyenda"><b>Colores:</b> <span class="a-nota">nota</span> <span class="a-env">\\textcolor{magenta}{ … }</span> <span class="a-instr">instrucción de una zona</span>
<span class="a-texto">texto que envuelve la zona</span> | después: <span class="d-nota">líneas %&gt;, %&gt;&gt; y %&lt;&lt;</span> <span class="d-zona" style="border-left:3px solid #c03aa8">dentro de la zona</span>
<span class="d-partida">línea partida o recolocada (el texto no cambia)</span></p>
<p style="margin-bottom:0;font-size:14px;color:#555">Las notas cortas se pasan tal cual, aunque lleven también texto de la redacción anterior (por ejemplo, «Este era el anterior: …»):
ese texto deja de salir en el PDF pero sigue en el <code>.tex</code>, como material para Claude. Hay ${s.cortasConTexto} notas cortas así; van marcadas como automáticas.</p>
</div>
<div class="caja dudas" id="dudas"><b>Dudas (${dudas.length})</b>${dudas.length ? `<ul>${dudas.join('')}</ul>` : '<p>Ninguna.</p>'}</div>
<div class="caja" id="largas"><b>Notas largas</b><p style="line-height:2">${largas.join(' · ')}</p></div>
<div class="caja"><b>Temas</b><p style="line-height:2">${resultados.map((r) => `<a href="#t-${esc(r.tema.codigo)}">${esc(r.tema.codigo)}</a> (${r.plan.notas.length})`).join(' · ')}</p></div>
${resultados.map((r, i) => htmlTema(r, i, resultados.length, i ? resultados[i - 1].tema.codigo : null, i + 1 < resultados.length ? resultados[i + 1].tema.codigo : null)).join('\n')}
</main></body></html>`;
}

// ——— compilar (opcional): el tema sin las notas y el convertido, con pdflatex; se compara el texto de los dos PDF

function prepararCompilacion(dir) {
  fs.mkdirSync(dir, { recursive: true });
  const falta = (sty) => { try { return !execFileSync('kpsewhich', [sty], { encoding: 'utf8' }).trim(); } catch (e) { return true; } };
  // sustitutos vacíos de lo que no haya en la instalación (en la nube: ebgaramond y soul)
  if (falta('ebgaramond.sty')) fs.writeFileSync(path.join(dir, 'ebgaramond.sty'), '\\ProvidesPackage{ebgaramond}\n');
  if (falta('soul.sty')) fs.writeFileSync(path.join(dir, 'soul.sty'), '\\ProvidesPackage{soul}\n\\newcommand{\\hl}[1]{#1}\\newcommand{\\sethlcolor}[1]{}\\newcommand{\\so}[1]{#1}\\newcommand{\\st}[1]{#1}\\newcommand{\\ul}[1]{#1}\\newcommand{\\caps}[1]{#1}\n');
  return { sinEspanol: falta('spanish.ldf') };
}

function paraCompilar(t, op) {
  if (op.sinEspanol) t = t.replace('\\usepackage[spanish]{babel}', '\\usepackage[english]{babel}');
  // sin las figuras (Img/ no está): un recuadro con el nombre del fichero
  return t.replace('\\begin{document}', '\\begin{document}\\renewcommand{\\includegraphics}[2][]{\\fbox{IMAGEN \\detokenize{#2}}}');
}

function pdflatex(dir, nombre) {
  return new Promise((res) => {
    const p = spawn('pdflatex', ['-interaction=nonstopmode', `${nombre}.tex`], { cwd: dir, stdio: 'ignore', env: { ...process.env, TEXINPUTS: `${dir}:` } });
    const reloj = setTimeout(() => p.kill('SIGKILL'), 240000);
    p.on('exit', () => { clearTimeout(reloj); res(fs.existsSync(path.join(dir, `${nombre}.pdf`))); });
  });
}

async function compilarTodo(resultados, base) {
  const salida = {};
  const trabajos = [];
  for (const r of resultados) {
    const dir = path.join(base, r.tema.codigo);
    const op = prepararCompilacion(dir);
    fs.writeFileSync(path.join(dir, 'esperado.tex'), paraCompilar(r.conv.esperado, op));
    fs.writeFileSync(path.join(dir, 'convertido.tex'), paraCompilar(r.conv.texto, op));
    fs.writeFileSync(path.join(dir, 'original.tex'), paraCompilar(r.texto, op));
    trabajos.push(async () => {
      const ok = [await pdflatex(dir, 'esperado'), await pdflatex(dir, 'convertido'), await pdflatex(dir, 'original')];
      const log = (n) => { try { return fs.readFileSync(path.join(dir, `${n}.log`), 'latin1'); } catch (e) { return ''; } };
      const errores = (n) => (log(n).match(/^! /gm) || []).length;
      const primero = (n) => ((log(n).match(/^! .*$/m) || [''])[0]).replace(/^! /, '');
      const cuenta = `errores de LaTeX: ${errores('original')} con las notas antiguas, ${errores('esperado')} sin ellas y ${errores('convertido')} convertido`;
      if (!ok[0] || !ok[1]) {
        salida[r.tema.codigo] = !ok[2]
          ? { ok: false, previo: true, detalle: `no compila, ni con las notas antiguas ni sin ellas ni convertido: error previo del tema, «${primero('original')}» (no lo causan las notas); sin comparar` }
          : { ok: false, detalle: `no sale el PDF (${ok[0] ? '' : 'sin notas '}${ok[1] ? '' : 'convertido'}), registro en ${dir}` };
        return;
      }
      const txt = (n) => execFileSync('pdftotext', [`${n}.pdf`, '-'], { cwd: dir, encoding: 'utf8', maxBuffer: 256 << 20 }).replace(/\s+/g, ' ').trim();
      const a = txt('esperado'), b = txt('convertido');
      let i = 0;
      while (i < a.length && a[i] === b[i]) i++;
      salida[r.tema.codigo] = a === b ? { ok: true, detalle: `mismo texto en los dos PDF (${a.length} caracteres); ${cuenta}` }
        : { ok: false, detalle: `el texto difiere: «${a.slice(Math.max(0, i - 60), i + 60)}» frente a «${b.slice(Math.max(0, i - 60), i + 60)}» (${dir})` };
    });
  }
  const enParalelo = Math.max(1, Math.min(6, os.cpus().length));
  let k = 0;
  await Promise.all(Array.from({ length: enParalelo }, async () => { while (k < trabajos.length) await trabajos[k++](); }));
  return salida;
}

// ——— órdenes

function leerDecisiones(f) {
  if (!fs.existsSync(f)) return { temas: {} };
  const d = JSON.parse(fs.readFileSync(f, 'utf8'));
  d.temas = d.temas || {};
  return d;
}

/** Calcula la conversión de un tema: {tema, texto, plan, conv, comprobaciones} */
function calcular(tema, texto, decs) {
  const plan = planear(texto, decs);
  const conv = convertir(texto, plan);
  const lineas = [];
  const c1 = comprobarCaracteres(texto, conv.texto, plan);
  lineas.push({ nombre: 'nada se pierde', ok: !c1 && !conv.errores.length, detalle: c1 });
  const c2 = comprobarTeX(texto, conv.texto, plan);
  lineas.push({ nombre: 'LaTeX lee lo esperado', ok: !c2.reales.length, detalle: c2.reales.map((x) => x.texto).join(' | ') || null });
  const c3 = comprobarTeX(texto, conv.esperado, plan);
  lineas.push({ nombre: 'el tema sin notas, igual', ok: !c3.reales.length, detalle: c3.reales.map((x) => x.texto).join(' | ') || null });
  const espacios = c2.espacios;
  const cuenta = N.contar(conv.texto);
  lineas.push({ nombre: 'sin notas antiguas ni zonas mal cerradas', ok: cuenta.antiguas === 0 && cuenta.malas === 0, detalle: `${cuenta.antiguas} antiguas, ${cuenta.malas} mal cerradas` });
  const errores = lineas.filter((x) => !x.ok && x.detalle).map((x) => `${x.nombre}: ${x.detalle}`);
  for (const e of conv.errores) errores.push(e);
  return { tema, texto, plan, conv, comprobaciones: { lineas, errores, espacios, ok: lineas.every((x) => x.ok) && !plan.errores.length } };
}

const esTextoDelTema = (c) => /Este era el anterior|Esto es lo que estaba/i.test(c) || /^\s*\((?:[^()]|\([^()]*\))*\)\s*\S[\s\S]{150,}/.test(c);

async function previa(carpeta, fDec, fHtml, compilar) {
  const dec = leerDecisiones(fDec);
  const largasDe = (codigo) => (dec.temas[codigo] && dec.temas[codigo].largas) || [];
  const resultados = [];
  const todos = temas(carpeta);
  for (const tema of todos) {
    const texto = fs.readFileSync(tema.abs, 'utf8');
    if (!N.antiguas(texto).length) continue;
    resultados.push(calcular(tema, texto, largasDe(tema.codigo)));
  }
  if (compilar) {
    const base = fs.mkdtempSync(path.join(os.tmpdir(), 'notas-claude-compilar-'));
    console.log(`Compilando ${resultados.length} temas en ${base} …`);
    const c = await compilarTodo(resultados, base);
    for (const r of resultados) {
      const x = c[r.tema.codigo];
      r.comprobaciones.lineas.push({ nombre: x.previo ? 'compilado: no compilaba ya antes' : 'mismo PDF (compilado)', ok: x.ok, aviso: !!x.previo, detalle: x.ok ? null : x.detalle });
      r.comprobaciones.compilado = x.detalle;
      if (!x.ok) r.comprobaciones.errores.push(`compilado: ${x.detalle}`);
      if (!x.ok && !x.previo) r.comprobaciones.ok = false;
    }
  }
  // decisiones.json: las sumas y lo que queda de cada nota
  const nuevo = { _aviso: 'Lleva texto de los temas: nunca va al repositorio.', previa: new Date().toISOString(), herramienta: 'main/scripts/notas_claude_migrar.js', temas: {} };
  const resumen = { total: 0, temas: resultados.length, temasTotal: todos.length, auto: 0, largas: 0, zonas: 0, notasEnteras: 0, dudas: 0, dentro: 0, cortasConTexto: 0 };
  for (const r of resultados) {
    const pasos = new Map(r.conv.pasos.map((p) => [p.k, p]));
    const notas = r.plan.notas.map((n) => {
      resumen.total++;
      const p = pasos.get(n.k);
      const base = { linea: n.linea, empieza: normal(n.contenido).slice(0, 60) };
      if (n.efectiva === 'dentro') { resumen.dentro++; return { ...base, tipo: n.tipo, decision: 'dentro', porque: `Está dentro de la nota de la línea ${r.plan.notas[n.enNota].linea}, que pasa a %>: se queda en ella, sin su \\textcolor.` }; }
      if (n.tipo === 'corta') {
        resumen.auto++;
        if (esTextoDelTema(n.contenido)) resumen.cortasConTexto++;
        return { ...base, tipo: 'corta', decision: 'nota', queda: p ? p.lineas.join('\n') : null };
      }
      resumen.largas++;
      if (n.dec && n.dec.decision === 'duda') resumen.dudas++;
      else if (n.efectiva === 'zona') resumen.zonas++;
      else resumen.notasEnteras++;
      return { ...base, tipo: 'larga', motivos: n.motivos, decision: n.dec ? n.dec.decision : 'nota (sin decisión)', ...(n.dec && n.dec.decision === 'duda' ? { propuesta: n.dec.propuesta, pregunta: n.dec.pregunta } : {}),
        porque: n.dec ? n.dec.porque : '', queda: p ? p.lineas.join('\n') : null,
        ...(p && p.tipo === 'zona' ? { texto_empieza: normal(p.texto).slice(0, 60), texto_acaba: normal(p.texto).slice(-60), dentro: p.dentro } : {}) };
    });
    nuevo.temas[r.tema.codigo] = {
      ruta: r.tema.ruta, suma: suma(r.texto), suma_resultado: suma(r.conv.texto), comprobado: r.comprobaciones.ok,
      largas: largasDe(r.tema.codigo), notas,
    };
  }
  const malos = resultados.filter((r) => !r.comprobaciones.ok);
  const previos = resultados.filter((r) => r.comprobaciones.lineas.some((x) => x.aviso));
  resumen.comprobaciones = (malos.length ? `<span class="mal">${malos.length} tema${malos.length === 1 ? '' : 's'} con fallos: ${malos.map((r) => esc(r.tema.codigo)).join(', ')}</span>`
    : `<span class="ok">todas bien en los ${resultados.length} temas</span> (nada se pierde; LaTeX lee lo mismo que en el tema sin las notas${compilar ? '; y, compilados, los dos PDF tienen el mismo texto' : ''}).`)
    + (previos.length ? ` <span class="mal">Sin comparar compilados, porque ya no compilaban antes de pasar las notas: ${previos.map((r) => `${esc(r.tema.codigo)} (${esc(r.comprobaciones.compilado)})`).join('; ')}.</span>` : '');
  fs.mkdirSync(path.dirname(path.resolve(fHtml)), { recursive: true });
  fs.writeFileSync(fHtml, htmlPagina(resultados, resumen));
  fs.writeFileSync(fDec, JSON.stringify(nuevo, null, 1) + '\n');
  const pl = (n, uno, varios) => `${n} ${n === 1 ? uno : varios}`;
  console.log(`${pl(resumen.total, 'nota', 'notas')} en ${pl(resumen.temas, 'tema', 'temas')}: ${pl(resumen.auto, 'automática', 'automáticas')}, ${pl(resumen.zonas, 'zona', 'zonas')}, `
    + `${pl(resumen.notasEnteras, 'larga que pasa entera a nota', 'largas que pasan enteras a nota')}, ${pl(resumen.dudas, 'duda', 'dudas')}${resumen.dentro ? `, ${resumen.dentro} dentro de otra nota` : ''}.`);
  for (const r of resultados) {
    const lin = r.comprobaciones.lineas.map((x) => `${x.ok ? 'bien' : x.aviso ? 'AVISO' : 'MAL'}: ${x.nombre}`).join('; ');
    console.log(`  ${r.tema.codigo.padEnd(7)} ${String(r.plan.notas.length).padStart(3)} notas  ${lin}`);
    for (const e of [...r.plan.errores, ...r.comprobaciones.errores]) console.log(`          ${e}`);
    for (const e of r.comprobaciones.espacios) console.log(`          solo un espacio: ${e.texto}`);
  }
  console.log(`Vista previa: ${fHtml}\nDecisiones y sumas: ${fDec}`);
  return malos.length ? 1 : 0;
}

function aplicarTemas(carpeta, fDec, codigos) {
  const dec = leerDecisiones(fDec);
  const lista = codigos.length ? codigos : Object.keys(dec.temas);
  if (!lista.length) { console.log('No hay temas en las decisiones: haz antes la previa.'); return 1; }
  const porCodigo = new Map(temas(carpeta).map((t) => [t.codigo, t]));
  let mal = 0;
  for (const codigo of lista) {
    const d = dec.temas[codigo], tema = porCodigo.get(codigo);
    if (!d) { console.log(`${codigo}: no está en la previa; no se toca.`); mal++; continue; }
    if (!tema) { console.log(`${codigo}: no encuentro su main.tex en ${carpeta}; no se toca.`); mal++; continue; }
    const texto = fs.readFileSync(tema.abs, 'utf8');
    if (suma(texto) !== d.suma) { console.log(`${codigo}: ha cambiado desde la previa; no se toca (vuelve a hacer la previa).`); mal++; continue; }
    const dudas = (d.largas || []).filter((x) => x.decision === 'duda');
    if (dudas.length) { console.log(`${codigo}: tiene ${dudas.length} duda${dudas.length === 1 ? '' : 's'} sin resolver (línea ${dudas.map((x) => x.linea).join(', ')}): cambia «duda» por «nota» o «zona» en decisiones.json y vuelve a hacer la previa; no se toca.`); mal++; continue; }
    const r = calcular(tema, texto, d.largas || []);
    if (!r.comprobaciones.ok) { console.log(`${codigo}: las comprobaciones fallan; no se toca.\n  ${r.comprobaciones.errores.concat(r.plan.errores).join('\n  ')}`); mal++; continue; }
    if (suma(r.conv.texto) !== d.suma_resultado) { console.log(`${codigo}: el resultado no es el de la previa; no se toca (vuelve a hacer la previa).`); mal++; continue; }
    // primero en una carpeta temporal, fuera del temario, y después se copia encima (como cp): en las carpetas del Mac que se ven por
    // el puente no se puede borrar, y renombrar encima de un fichero es borrarlo. Se comprueba lo escrito
    const tmp = path.join(os.tmpdir(), `notas-claude-${process.pid}-${codigo}.tex`);
    fs.writeFileSync(tmp, r.conv.texto);
    fs.copyFileSync(tmp, tema.abs);
    fs.unlinkSync(tmp);
    if (suma(fs.readFileSync(tema.abs, 'utf8')) !== d.suma_resultado) { console.log(`${codigo}: lo escrito no es el resultado de la previa: revísalo.`); mal++; continue; }
    const c = { nota: 0, zona: 0, dentro: 0 };
    for (const n of r.plan.notas) c[n.efectiva]++;
    const n = r.plan.notas.length;
    console.log(`${codigo}: ${n} ${n === 1 ? 'nota pasada' : 'notas pasadas'} (${c.nota} a %>, ${c.zona} a zona${c.dentro ? `, ${c.dentro} dentro de otra` : ''}) → ${tema.ruta}`);
  }
  return mal ? 1 : 0;
}

module.exports = { planear, convertir, calcular, fichasTeX, normalizarFichas, comprobarTeX, comprobarCaracteres, normalizarInstr, motivosLarga, diffLineas };

if (require.main === module) {
  const [orden0, ...args] = process.argv.slice(2);
  const banderas = args.filter((a) => a.startsWith('--')), resto = args.filter((a) => !a.startsWith('--'));
  if (orden0 === 'previa' && resto.length === 3) previa(resto[0], resto[1], resto[2], banderas.includes('--compilar')).then((c) => process.exit(c));
  else if (orden0 === 'aplicar' && resto.length >= 2) process.exit(aplicarTemas(resto[0], resto[1], resto.slice(2)));
  else {
    console.log('Uso:\n  node main/scripts/notas_claude_migrar.js previa <carpeta temario> <decisiones.json> <salida.html> [--compilar]\n'
      + '  node main/scripts/notas_claude_migrar.js aplicar <carpeta temario> <decisiones.json> [códigos de tema…]');
    process.exit(2);
  }
}
