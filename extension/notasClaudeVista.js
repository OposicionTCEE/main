// Notas para el agente en VS Code, \agente{…} (desde la 0.58.3; reglas: main/ESCRITURA.md, «Notas para el agente», y
// main/GUIA_TEMAS.md §7): cómo se ven (la nota entera en magenta, de \agente{ a su }, con esas dos marcas atenuadas, aunque ocupe
// varios renglones y párrafos, vaya en una nota al pie o en un título, o dentro de otra nota), sus avisos (sin cerrar; con párrafos
// dentro de \textbf, \emph o un título), qué dice el ratón, el % que se escribe o se pega dentro de una nota (pasa a \%) y el paso
// de un \textcolor{magenta}{…} recién elegido (⌃C, la lista de colores) a \agente{…}. La lógica (qué es una nota, sus avisos, cómo
// se envuelve lo seleccionado y qué % hay que escapar) es la de notasClaude.js, la misma de la app y de
// scripts/notas_claude_migrar.js: aquí solo se traduce a VS Code. Lo activa activarEscritura (extension.js).
// Prueba: pruebas/notas_claude_vscode.js.
'use strict';
const fs = require('fs');
const vscode = require('vscode');
const N = require('./notasClaude');

const MAGENTA = '#d6336c';   // si la paleta (config/colores.json) no dice otro
const NOTA = 'Nota para el agente: no sale en el PDF.';
const AVISOS = {
  'sin-cerrar': 'Esta nota no se cierra: le falta su }. Sin ella, el tema no compila.',
  parrafo: 'Una nota con párrafos no puede ir dentro de \\textbf, \\emph o un título: LaTeX no lo compila. Quita la línea en blanco o saca la nota.',
};

/** #rrggbb mezclado con blanco (f de 0 a 1): el magenta de la paleta, más claro, para que se lea en los temas oscuros */
function aclarar(hex, f) {
  const m = /^#?([0-9a-f]{6})$/i.exec(hex || '');
  if (!m) return hex;
  const n = parseInt(m[1], 16), c = [n >> 16, (n >> 8) & 255, n & 255].map((x) => Math.round(x + (255 - x) * f));
  return `#${c.map((x) => x.toString(16).padStart(2, '0')).join('')}`;
}

/** Une los tramos [a, b) que se pisan o se tocan (y quita los vacíos): ordenados y sin solaparse */
function unir(tramos) {
  const xs = tramos.filter(([a, b]) => b > a).sort((p, q) => p[0] - q[0]), out = [];
  for (const [a, b] of xs) {
    const u = out[out.length - 1];
    if (u && a <= u[1]) u[1] = Math.max(u[1], b);
    else out.push([a, b]);
  }
  return out;
}

/** Los tramos menos los huecos (los dos, ordenados; los huecos no se pisan entre sí) */
function restar(tramos, huecos) {
  const out = [];
  let k = 0;
  for (const [a0, b] of tramos) {
    let a = a0;
    while (k < huecos.length && huecos[k][1] <= a) k++;
    for (let h = k; h < huecos.length && huecos[h][0] < b; h++) {
      if (huecos[h][0] > a) out.push([a, huecos[h][0]]);
      a = Math.max(a, huecos[h][1]);
    }
    if (b > a) out.push([a, b]);
  }
  return out;
}

/**
 * Qué se pinta, en posiciones del texto (sin vscode, para probarlo aparte):
 *  contenido: [[a, b]] lo de dentro de las notas cerradas (en magenta), sin las marcas de las que van dentro (en una vacía, [a, a]);
 *  marcas: [[a, b]] «\agente{» y la «}» de cada nota cerrada (atenuadas), salvo el «\agente{» de las que tienen aviso;
 *  regla: [[a, b]] las notas cerradas que no van dentro de otra cerrada (su raya en la barra de desplazamiento);
 *  avisos: los de notasClaude.avisos ({desde, hasta, tipo, orden}: el «\agente{» de una nota sin cerrar, o de una con párrafos
 *    dentro de una orden corta), con su mensaje;
 *  notas: las de notasClaude.buscar (para el ratón).
 * Una nota sin cerrar solo pinta su aviso: el resto del tema queda como está (no se pinta de magenta hasta el final).
 */
function pintura(texto) {
  const p = { contenido: [], marcas: [], regla: [], avisos: [], notas: [] };
  if (!texto || !texto.includes(N.ORDEN)) return p;   // lo normal hasta ahora: sin leer el tema
  const notas = N.buscar(texto);
  p.notas = notas;
  if (!notas.length) return p;
  // los avisos, solo si hay alguna nota mal: si no, no hace falta leer el tema otra vez
  if (notas.some((x) => !x.cerrada || (x.parrafo && x.corta))) p.avisos = N.avisos(texto).map((a) => ({ ...a, mensaje: AVISOS[a.tipo] }));
  const conAviso = new Set(p.avisos.map((a) => a.desde));
  const cerradas = notas.filter((x) => x.cerrada);
  for (const x of cerradas) {
    if (!conAviso.has(x.abre[0])) p.marcas.push(x.abre.slice());
    p.marcas.push(x.cierra.slice());
  }
  p.marcas.sort((a, b) => a[0] - b[0]);
  const todas = cerradas.flatMap((x) => [x.abre, x.cierra]).sort((a, b) => a[0] - b[0]);
  p.contenido = restar(unir(cerradas.map((x) => [x.contenido.desde, x.contenido.hasta])), todas);
  // una nota vacía (\agente{}, la de ⌃C sin selección), con un tramo vacío: como crece al escribir en él, lo que se escriba dentro
  // sale ya en magenta, sin esperar a que se repinte
  const vacias = cerradas.filter((x) => x.contenido.desde === x.contenido.hasta).map((x) => [x.contenido.desde, x.contenido.desde]);
  if (vacias.length) p.contenido = p.contenido.concat(vacias).sort((a, b) => a[0] - b[0]);
  p.regla = unir(cerradas.map((x) => [x.desde, x.hasta]));
  return p;
}

/**
 * Lo que dice el ratón en la posición off: {md, desde, hasta} (Markdown y el tramo al que se refiere) o null fuera de las notas.
 * Dentro de una nota (la más honda): que es una nota para el agente y no sale en el PDF, y su aviso si lo tiene; en el «\agente{» de
 * una nota sin cerrar, el aviso.
 */
function explicar(p, off) {
  const sin = p.avisos.find((a) => a.tipo === 'sin-cerrar' && off >= a.desde && off < a.hasta);
  if (sin) return { md: `⚠ ${sin.mensaje}`, desde: sin.desde, hasta: sin.hasta };
  let x = null;
  for (const n of p.notas) {   // por orden de apertura: la última que contiene off es la más honda
    if (n.desde > off) break;
    if (n.cerrada && off < n.hasta) x = n;
  }
  if (!x) return null;
  const aviso = p.avisos.find((a) => a.desde === x.abre[0]);
  const md = NOTA + (aviso ? `\n\n⚠ ${aviso.mensaje}${aviso.orden ? ` (aquí, dentro de \`\\${aviso.orden}\`)` : ''}` : '');
  return { md, desde: x.desde, hasta: x.hasta };
}

/**
 * «7 (2 antiguas en magenta); 1 sin cerrar», con lo que devuelve notasClaude.contar() (Notas del tema con Claude): las antiguas,
 * \textcolor{magenta}{…} y {\color{magenta}…}, siguen siendo notas para el agente y cuentan en el total
 */
function resumen(c) {
  const a = c.antiguas || 0, s = c.sinCerrar || 0, q = c.conParrafoEnCorta || 0;
  return `${(c.notas || 0) + a}`
    + (a ? ` (${a} ${a === 1 ? 'antigua' : 'antiguas'} en magenta)` : '')
    + (s ? `; ${s} sin cerrar` : '')
    + (q ? `; ${q} con párrafos dentro de \\textbf, \\emph o un título` : '');
}

/**
 * Dónde hay que poner una \ para pasar de orig a nuevo (nuevo es orig con alguna \ de más, cada una delante de un %): posiciones
 * en el texto, contando desde base (la de orig). Se escriben solo las barras, sin reescribir lo de alrededor: así el cursor, que
 * está detrás, se corre solo.
 */
function dondeBarras(orig, nuevo, base) {
  const out = [];
  for (let i = 0, j = 0; j < nuevo.length; j++) {
    if (i < orig.length && orig[i] === nuevo[j]) { i++; continue; }
    out.push(base + i);   // nuevo[j] es una \ de más, delante de orig[i]
  }
  return out;
}

/**
 * ¿Es el % de q el de una nota al pie en varias líneas, «\footnote{%» al final del renglón (main/NOTAS.md)? Dentro de una nota para
 * el agente no hace daño (solo se come el salto de línea) y el plegado de las notas al pie lo necesita: se deja como está.
 */
function trasFootnote(texto, q) {
  return /\\footnote(?:text)?\s*(?:\[[^\]\n]*\])?\{$/.test(texto.slice(Math.max(0, q - 80), q)) && /^[ \t]*(\r?\n|$)/.test(texto.slice(q + 1, q + 81));
}

/**
 * Aplica la edición {desde, hasta, texto, cursor} de notasClaude.js (desde y hasta en texto, el del documento antes de cambiarlo;
 * cursor, en el texto ya cambiado) en una sola edición, que se deshace de una vez, y pone el cursor. El cursor se cuenta en líneas
 * y columnas desde el principio de la edición: así cae bien aunque VS Code pase a CRLF los saltos de línea de lo escrito.
 */
async function aplicar(ed, texto, r) {
  const doc = ed.document, desde = doc.positionAt(r.desde), hasta = doc.positionAt(r.hasta);
  const ok = await ed.edit((w) => w.replace(new vscode.Range(desde, hasta), r.texto), { undoStopBefore: true, undoStopAfter: true });
  if (!ok) return false;
  const n = r.cursor - r.desde;
  let q;
  if (n < 0) q = doc.positionAt(r.cursor);
  else {
    const tramo = (r.texto + texto.slice(r.hasta, r.hasta + Math.max(0, n - r.texto.length))).slice(0, n);
    const saltos = tramo.split('\n').length - 1;
    q = saltos ? new vscode.Position(desde.line + saltos, n - tramo.lastIndexOf('\n') - 1) : new vscode.Position(desde.line, desde.character + n);
  }
  ed.selection = new vscode.Selection(q, q);
  ed.revealRange(new vscode.Range(q, q));
  return true;
}

let ultimos = null, calculos = 0;   // los tipos de decoración de la última activación y cuántas veces se ha leído un tema (pruebas)

/**
 * Activa las notas para el agente en los .tex. opciones.paleta(): la de config/colores.json (el color con «orden» da el magenta).
 * Devuelve {pintar(ed, texto), desdeTextcolor(ed, i), ocupado(), tipos} para activarEscritura.
 */
function activar(context, opciones = {}) {
  const pal = (opciones.paleta && opciones.paleta()) || [];
  const H = ((pal.find((c) => c.orden === N.ORDEN) || pal.find((c) => c.orden) || {}).hex) || MAGENTA, C = aclarar(H, 0.35);
  const crear = (o) => { const t = vscode.window.createTextEditorDecorationType(o); context.subscriptions.push(t); return t; };
  // los dos avisos son de un tema que no compila: en el color de los errores (rojo)
  const aviso = new vscode.ThemeColor('editorError.foreground');
  const RB = vscode.DecorationRangeBehavior || {};
  const T = {
    // lo de dentro, en magenta (más claro con el tema oscuro); lo que se escribe en sus bordes sigue siendo de la nota
    nota: crear({ light: { color: H }, dark: { color: C }, rangeBehavior: RB.OpenOpen }),
    // «\agente{» y su «}», atenuados; lo que se escribe pegado a ellas no se atenúa
    marca: crear({ light: { color: H }, dark: { color: C }, opacity: '0.5', rangeBehavior: RB.ClosedClosed }),
    // una raya por nota en la barra de desplazamiento, de su principio a su final
    regla: crear({ overviewRulerColor: H, overviewRulerLane: vscode.OverviewRulerLane.Right }),
    // el «\agente{» de una nota con aviso: en rojo y subrayado, con el aviso escrito al final de su renglón
    aviso: crear({ color: aviso, textDecoration: 'underline wavy', rangeBehavior: RB.ClosedClosed,
      overviewRulerColor: new vscode.ThemeColor('editorOverviewRuler.errorForeground'), overviewRulerLane: vscode.OverviewRulerLane.Right }),
    etiquetaAviso: crear({ after: { margin: '0 0 0 1.5em', fontStyle: 'italic', color: aviso } }),
  };

  // lo pintado de cada documento, mientras no cambie (el ratón lo usa sin volver a leer el tema). Por documento y no por su
  // dirección: al cerrar y volver a abrir un tema, VS Code empieza otra vez a contar sus versiones desde 1
  const memo = new WeakMap();
  const datos = (doc, texto) => {
    const m = memo.get(doc);
    if (m && m.version === doc.version) return m.p;
    calculos++;
    const p = pintura(texto !== undefined ? texto : doc.getText());
    memo.set(doc, { version: doc.version, p });
    return p;
  };

  /** Pinta las notas del editor (lo llama el decorador de activarEscritura, con su retraso de 300 ms; texto: el del documento) */
  const pintar = (ed, texto) => {
    if (!ed || ed.document.languageId !== 'latex') return;
    const doc = ed.document, p = datos(doc, texto);
    const R = ([a, b]) => new vscode.Range(doc.positionAt(a), doc.positionAt(b));
    ed.setDecorations(T.nota, p.contenido.map(R));
    ed.setDecorations(T.marca, p.marcas.map(R));
    ed.setDecorations(T.regla, p.regla.map(R));
    ed.setDecorations(T.aviso, p.avisos.map((a) => R([a.desde, a.hasta])));
    ed.setDecorations(T.etiquetaAviso, p.avisos.map((a) => {
      const fin = doc.lineAt(doc.positionAt(a.desde).line).range.end;
      return { range: new vscode.Range(fin, fin), renderOptions: { after: { contentText: `⚠ ${a.mensaje}` } } };
    }));
  };

  // al pasar el ratón por una nota: que es para el agente y no sale en el PDF (y su aviso, si lo tiene)
  context.subscriptions.push(vscode.languages.registerHoverProvider({ language: 'latex' }, {
    provideHover(doc, pos) {
      const p = datos(doc);
      if (!p.notas.length) return null;
      const r = explicar(p, doc.offsetAt(pos));
      return r ? new vscode.Hover(new vscode.MarkdownString(r.md), new vscode.Range(doc.positionAt(r.desde), doc.positionAt(r.hasta))) : null;
    },
  }));

  // Lo que escribe el propio panel (la nota de ⌃C, las \ de los %): ni el manejador de los colores ni el de los % lo miran
  let enCurso = false;

  /**
   * Al escribir o pegar dentro de una nota, un % suelto pasa a \% (notasClaude.escaparPorcentajes): dentro de una nota, un %
   * suelto se comería el resto del renglón y, con él, la } que la cierra. Nunca al deshacer ni al rehacer (e.reason). Solo lo que
   * acaba justo donde queda un cursor (lo que se teclea o se pega): no lo que llega del disco (lo que cambia Claude, que VS Code
   * recarga), lo que junta la fusión al guardar, lo que mueve otra orden ni lo que escribe el panel. Las \ van en el mismo paso de
   * deshacer que lo escrito. El «\footnote{%» del final de un renglón se deja (trasFootnote).
   */
  context.subscriptions.push(vscode.workspace.onDidChangeTextDocument((e) => {
    if (enCurso || e.reason !== undefined || e.document.languageId !== 'latex') return;
    const doc = e.document, cs = e.contentChanges;
    if (!cs.length || !cs.some((c) => c.text.includes('%'))) return;
    // dónde ha quedado, en el texto nuevo, cada trozo escrito con algún % (los cambios vienen de detrás adelante)
    const escritos = [];
    let d = 0;
    for (const c of cs.slice().sort((a, b) => a.rangeOffset - b.rangeOffset)) {
      const a = c.rangeOffset + d;
      if (c.text.includes('%')) escritos.push([a, a + c.text.length]);
      d += c.text.length - c.rangeLength;
    }
    const v = doc.version;
    // los cursores llegan algo después que el cambio: se miran en la vuelta siguiente y, si aún no han llegado, a los 50 ms
    const mirar = (vez) => {
      const ed = vscode.window.activeTextEditor;
      if (enCurso || !ed || ed.document !== doc || doc.version !== v) return;
      const cursores = new Set(ed.selections.filter((s) => s.isEmpty).map((s) => doc.offsetAt(s.active)));
      const tecleados = escritos.filter(([, b]) => cursores.has(b));
      if (!tecleados.length) { if (!vez) setTimeout(() => mirar(1), 50); return; }
      const texto = doc.getText();
      if (!texto.includes(N.ORDEN)) return;
      // recargado del disco (lo ha cambiado Claude u otro programa): no lo has escrito tú
      if (!doc.isDirty && doc.uri.scheme === 'file') {
        try { if (fs.readFileSync(doc.uri.fsPath, 'utf8') === texto) return; } catch (err) { /* sin fichero: se sigue */ }
      }
      const barras = [];
      for (const [a, b] of tecleados) {
        const r = N.escaparPorcentajes(texto, a, b);
        if (r) barras.push(...dondeBarras(texto.slice(a, b), r.texto, a).filter((q) => !trasFootnote(texto, q)));
      }
      if (!barras.length) return;
      enCurso = true;
      const fin = () => { enCurso = false; };
      Promise.resolve(ed.edit((w) => barras.forEach((q) => w.insert(doc.positionAt(q), '\\')), { undoStopBefore: false, undoStopAfter: false }))
        .then(fin, fin);
    };
    setTimeout(() => mirar(0), 0);
  }));

  /**
   * \textcolor{<color con «orden»>}{…} recién elegido o escrito (i: su barra) → \agente{…}, con las reglas de notasClaude.envolver (lo
   * de dentro, sin partir grupos, comentarios ni órdenes; vacío, \agente{} con el cursor dentro), en una sola edición y sin la lista
   * de colores. sel: lo que ⌃C rodeó, si se sabe; si el \textcolor es justo ese, se envuelve lo que estaba seleccionado, como era
   * (la } que puso ⌃C puede haber caído en un comentario o partido un grupo); si no, notasClaude.deTextcolor sobre el \textcolor.
   * Devuelve true si la ha escrito, null si ahí no hay un \textcolor completo (se deja como estaba: quien llama hace lo de los
   * demás colores) y false si VS Code no aceptó la edición.
   */
  const desdeTextcolor = async (ed, i, sel) => {
    const texto = ed.document.getText();
    let r = null;
    const m = typeof sel === 'string' && /^\\textcolor\{[A-Za-z]+\}\{/.exec(texto.slice(i, i + 40));
    if (m && texto.startsWith(`${sel}}`, i + m[0].length)) {
      const antes = texto.slice(0, i) + sel + texto.slice(i + m[0].length + sel.length + 1);   // el texto de antes de ⌃C
      const e = N.envolver(antes, i, i + sel.length);
      r = { ...N.diferencia(texto, N.aplicar(antes, e)), cursor: e.cursor };
    }
    if (!r) r = N.deTextcolor(texto, i);
    if (!r) return null;
    enCurso = true;   // la edición que viene no es del usuario: el manejador de los colores no la mira
    let ok = false;
    try { ok = await aplicar(ed, texto, r); } finally { enCurso = false; }   // sin esperar nada antes: el texto es el leído
    if (!ok) return false;
    await vscode.commands.executeCommand('hideSuggestWidget');
    await vscode.commands.executeCommand('leaveSnippet');   // el fragmento de ⌃C ya no tiene sitio: fuera
    return true;
  };

  ultimos = T;
  return { pintar, desdeTextcolor, ocupado: () => enCurso, tipos: T };
}

module.exports = { activar, pintura, explicar, resumen, aclarar, unir, restar, dondeBarras, trasFootnote, NOTA, AVISOS,
  _pruebas: { tipos: () => ultimos, calculos: () => calculos } };
