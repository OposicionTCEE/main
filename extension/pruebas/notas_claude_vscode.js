// Prueba de las notas para el agente, \agente{…}, en VS Code (notasClaudeVista.js y su parte de extension.js; main/ESCRITURA.md,
// «Notas para el agente»), sin abrir VS Code: un editor simulado (documento, cursores, ediciones, fragmentos, decoraciones, lista de
// sugerencias y ratón) encima de pruebas/vscode_simulado.js. Comprueba ⌃C + magenta con y sin selección (texto, cursor y un solo
// paso de deshacer), el color escrito a mano o elegido tras \color, que los demás colores no cambian, que deshacer no vuelve a
// escribir la nota, el % que se escribe o se pega dentro de una nota (y lo que no se toca), cómo se pinta (la nota entera, sus
// marcas, sus avisos), el ratón, que Intro ya no tiene nada de notas, el recuento de «Notas del tema con Claude», el índice y el
// tiempo restante (también con los temas de verdad y con ellos ya pasados a \agente{…}) y el tiempo que tarda en un tema grande.
// La lógica pura tiene su prueba: pruebas/notas_claude.js.
// Uso: node pruebas/notas_claude_vscode.js   (sale con código 1 si alguna comprobación falla). TEMARIO=<carpeta> usa una copia de los
// temas (sin ella, ../../../temario si existe); de los temas solo se escriben sus códigos, nunca su texto.
'use strict';
const fs = require('fs');
const os = require('os');
const path = require('path');
const { instalar } = require('./vscode_simulado');

let fallos = 0, total = 0;
const comprobar = (nombre, ok, detalle) => {
  total++;
  console.log(`${ok ? 'OK   ' : 'FALLO'} ${nombre}${!ok && detalle !== undefined ? ` (${detalle})` : ''}`);
  if (!ok) fallos++;
};
const J = JSON.stringify;
const esperar = (ms) => new Promise((r) => setTimeout(r, ms));

// ---------------------------------------------------------------- el VS Code simulado, ampliado con el editor
const sim = instalar();
const vs = sim.vscode;

class Position {
  constructor(line, character) { this.line = line; this.character = character; }
  translate(dl = 0, dc = 0) { return new Position(this.line + dl, this.character + dc); }
  isEqual(o) { return this.line === o.line && this.character === o.character; }
  isBefore(o) { return this.line < o.line || (this.line === o.line && this.character < o.character); }
}
class Range {
  constructor(a, b, c, d) {
    if (typeof a === 'number') { a = new Position(a, b); b = new Position(c, d); }
    [this.start, this.end] = b.isBefore(a) ? [b, a] : [a, b];
  }
  get isEmpty() { return this.start.isEqual(this.end); }
}
class Selection extends Range {
  constructor(anchor, active) { super(anchor, active); this.anchor = anchor; this.active = active; }
}
class SnippetString {
  constructor(v = '') { this.value = v; }
  appendText(s) { this.value += s.replace(/\$|}|\\/g, '\\$&'); return this; }
  appendTabstop(n = 0) { this.value += `$${n}`; return this; }
  appendVariable(nombre, def) { this.value += `\${${nombre}${typeof def === 'string' ? `:${def}` : ''}}`; return this; }
}
/** Expande un fragmento: {texto, paradas: Map(n → posición en texto)} (lo justo para los fragmentos del panel) */
function expandir(v, seleccionado) {
  let out = '';
  const paradas = new Map();
  for (let i = 0; i < v.length; i++) {
    const c = v[i], resto = v.slice(i);
    if (c === '\\' && '$}\\'.includes(v[i + 1] || 'x')) { out += v[++i]; continue; }
    let m;
    if (c === '$' && (m = /^\$(\d+)/.exec(resto))) { if (!paradas.has(+m[1])) paradas.set(+m[1], out.length); i += m[0].length - 1; continue; }
    if (c === '$' && (m = /^\$\{(\d+)(?::([^}]*))?\}/.exec(resto))) {
      if (!paradas.has(+m[1])) paradas.set(+m[1], out.length);
      out += m[2] || ''; i += m[0].length - 1; continue;
    }
    if (c === '$' && (m = /^\$\{([A-Z_]+)(?::([^}]*))?\}/.exec(resto))) {
      out += m[1] === 'TM_SELECTED_TEXT' && seleccionado ? seleccionado : (m[2] || ''); i += m[0].length - 1; continue;
    }
    out += c;
  }
  return { texto: out, paradas };
}
class Emisor {
  constructor() { this.l = []; this.event = (f) => { this.l.push(f); return { dispose: () => {} }; }; }
  fire(x) { this.l.slice().forEach((f) => f(x)); }
}
const ev = { cambioDoc: new Emisor(), cierreDoc: new Emisor(), editorActivo: new Emisor(), seleccion: new Emisor() };
const RUTA = path.join(os.tmpdir(), `prueba-notas-agente-${process.pid}`, 'main.tex');

class Doc {
  constructor(texto, ruta = RUTA) {
    this._t = texto; this.version = 1; this.languageId = 'latex'; this._L = null; this.isDirty = false;
    this.uri = { scheme: 'file', fsPath: ruta, toString: () => `file://${ruta}` };
  }
  _lineas() {
    if (this._L) return this._L;
    const L = [];
    for (let i = 0; ;) {
      const j = this._t.indexOf('\n', i), fin = j < 0 ? this._t.length : j;
      let t = this._t.slice(i, fin);
      if (t.endsWith('\r')) t = t.slice(0, -1);
      L.push({ ini: i, texto: t });
      if (j < 0) break;
      i = j + 1;
    }
    return (this._L = L);
  }
  get lineCount() { return this._lineas().length; }
  get eol() { return this._t.includes('\r\n') ? 2 : 1; }
  lineAt(n) {
    if (typeof n !== 'number') n = n.line;
    const L = this._lineas();
    if (n < 0 || n >= L.length) throw new Error(`lineAt(${n}): no existe`);
    const t = L[n].texto;
    return { lineNumber: n, text: t, range: new Range(n, 0, n, t.length),
      rangeIncludingLineBreak: n + 1 < L.length ? new Range(n, 0, n + 1, 0) : new Range(n, 0, n, t.length),
      firstNonWhitespaceCharacterIndex: /^\s*/.exec(t)[0].length, isEmptyOrWhitespace: !t.trim() };
  }
  getText(r) { return r ? this._t.slice(this.offsetAt(r.start), this.offsetAt(r.end)) : this._t; }
  offsetAt(p) {
    const L = this._lineas(), n = Math.max(0, Math.min(p.line, L.length - 1));
    return L[n].ini + Math.max(0, Math.min(p.character, L[n].texto.length));
  }
  positionAt(off) {   // como VS Code: dentro de un \r\n, al final de la línea
    off = Math.max(0, Math.min(off, this._t.length));
    const L = this._lineas();
    let lo = 0, hi = L.length - 1;
    while (lo < hi) { const m = (lo + hi + 1) >> 1; if (L[m].ini <= off) lo = m; else hi = m - 1; }
    return new Position(lo, Math.min(off - L[lo].ini, L[lo].texto.length));
  }
  getWordRangeAtPosition(pos, rx) {
    const t = this.lineAt(pos.line).text, g = new RegExp(rx.source, 'g');
    let m;
    while ((m = g.exec(t))) {
      if (m.index <= pos.character && pos.character <= m.index + m[0].length) return new Range(pos.line, m.index, pos.line, m.index + m[0].length);
      if (!m[0].length) g.lastIndex++;
    }
    return undefined;
  }
}

const registro = { ediciones: [], sugerencias: 0 };   // cada edición: {ops, razon, opciones}
/**
 * Aplica ediciones como VS Code: los saltos de línea de lo escrito pasan a los del documento y los cursores se mueven con el texto
 * (el cambio se avisa antes que los cursores, como en VS Code). o.limpio: el documento queda sin cambios por guardar (recargado del disco)
 */
function aplicarEdiciones(ed, ops, razon, o = {}) {
  const doc = ed.document, crlf = doc.eol === 2;
  const xs = ops.map((op) => ({ a: doc.offsetAt(op.r.start), b: doc.offsetAt(op.r.end), r: op.r,
    t: crlf ? op.t.replace(/\r?\n/g, '\r\n') : op.t.replace(/\r\n/g, '\n') })).sort((x, y) => x.a - y.a);
  let t = doc.getText();
  for (const x of xs.slice().reverse()) t = t.slice(0, x.a) + x.t + t.slice(x.b);
  const mover = (off) => {
    let d = 0;
    for (const x of xs) {
      if (off < x.a) break;
      if (off >= x.b) { d += x.t.length - (x.b - x.a); continue; }
      return x.a + d + x.t.length;
    }
    return off + d;
  };
  const antes = ed.selections.map((s) => [mover(doc.offsetAt(s.anchor)), mover(doc.offsetAt(s.active))]);
  doc._t = t; doc._L = null; doc.version++; doc.isDirty = !o.limpio;
  registro.ediciones.push({ ops: xs.length, razon, opciones: o.opciones });
  ev.cambioDoc.fire({ document: doc, reason: razon,
    contentChanges: xs.slice().reverse().map((x) => ({ range: x.r, rangeOffset: x.a, rangeLength: x.b - x.a, text: x.t })) });
  ed._ponerSel(antes.map(([a, b]) => new Selection(doc.positionAt(a), doc.positionAt(b))));
}
class Editor {
  constructor(doc) { this.document = doc; this.selections = [new Selection(new Position(0, 0), new Position(0, 0))]; this.decos = new Map(); this.viewColumn = 1; }
  get selection() { return this.selections[0]; }
  set selection(s) { this._ponerSel([s]); }
  _ponerSel(sels) { this.selections = sels; ev.seleccion.fire({ textEditor: this, selections: sels }); }
  setDecorations(tipo, rs) { this.decos.set(tipo, rs); }
  revealRange() {}
  async edit(cb, opciones) {
    const ops = [];
    cb({ replace: (r, t) => ops.push({ r: r instanceof Position ? new Range(r, r) : r, t }), insert: (p, t) => ops.push({ r: new Range(p, p), t }),
      delete: (r) => ops.push({ r, t: '' }) });
    aplicarEdiciones(this, ops, undefined, { opciones });
    return true;
  }
  async insertSnippet(s) {
    if (this.selections.length !== 1) throw new Error('la prueba solo simula fragmentos con un cursor');
    const sel = this.selection, doc = this.document, a = doc.offsetAt(sel.start);
    const { texto, paradas } = expandir(s.value, doc.getText(sel));
    aplicarEdiciones(this, [{ r: new Range(sel.start, sel.end), t: texto }]);
    const k = [...paradas.keys()].filter((n) => n > 0).sort((x, y) => x - y)[0];
    const off = a + (k !== undefined ? paradas.get(k) : paradas.has(0) ? paradas.get(0) : texto.length);
    this.selection = new Selection(doc.positionAt(off), doc.positionAt(off));
    return true;
  }
}

const estado = { activo: null, contextos: {}, eligeQuickPick: (items) => items[0], quickPicks: [] };
const proveedores = { completar: [], raton: [], plegar: [] };
const tipos = [];
Object.assign(vs, {
  Position, Range, Selection, SnippetString,
  CompletionItem: class { constructor(label, kind) { this.label = label; this.kind = kind; } },
  CompletionList: class { constructor(items, incomplete) { this.items = items; this.isIncomplete = incomplete; } },
  CompletionItemKind: { Color: 15, Snippet: 14 },
  MarkdownString: class {
    constructor(v = '') { this.value = v; }
    appendMarkdown(s) { this.value += s; return this; }
    appendText(s) { this.value += s; return this; }
  },
  Hover: class { constructor(c, r) { this.contents = [c]; this.range = r; } },
  ThemeColor: class { constructor(id) { this.id = id; } },
  OverviewRulerLane: { Left: 1, Center: 2, Right: 4, Full: 7 },
  DecorationRangeBehavior: { OpenOpen: 0, ClosedClosed: 1, OpenClosed: 2, ClosedOpen: 3 },
  StatusBarAlignment: { Left: 1, Right: 2 },
  ColorThemeKind: { Light: 1, Dark: 2, HighContrast: 3, HighContrastLight: 4 },
  TextDocumentChangeReason: { Undo: 1, Redo: 2 },
  TextEditorRevealType: { Default: 0, InCenter: 1, InCenterIfOutsideViewport: 2, AtTop: 3 },
  FoldingRange: class { constructor(a, b, k) { this.start = a; this.end = b; this.kind = k; } },
  FoldingRangeKind: { Comment: 1, Imports: 2, Region: 3 },
});
// (los get, con defineProperty: Object.assign copiaría el valor del momento)
Object.defineProperty(vs.window, 'activeTextEditor', { get: () => estado.activo, configurable: true });
Object.defineProperty(vs.window, 'visibleTextEditors', { get: () => (estado.activo ? [estado.activo] : []), configurable: true });
Object.defineProperty(vs.workspace, 'textDocuments', { get: () => (estado.activo ? [estado.activo.document] : []), configurable: true });
Object.assign(vs.window, {
  activeColorTheme: { kind: 2 },
  onDidChangeActiveTextEditor: ev.editorActivo.event,
  onDidChangeTextEditorSelection: ev.seleccion.event,
  createTextEditorDecorationType: (o) => { const t = { opciones: o, dispose() {} }; tipos.push(t); return t; },
  createStatusBarItem: () => ({ show() {}, hide() {}, dispose() {} }),
  setStatusBarMessage: () => ({ dispose() {} }),
  showWarningMessage: (t) => { sim.mensajes.push(`AVISO: ${t}`); return Promise.resolve(); },
  showQuickPick: async (items, o) => { estado.quickPicks.push({ items, titulo: o && o.title }); return estado.eligeQuickPick(items); },
});
Object.assign(vs.workspace, {
  onDidChangeTextDocument: ev.cambioDoc.event,
  onDidCloseTextDocument: ev.cierreDoc.event,
});
vs.languages = {
  registerCompletionItemProvider: (sel, p) => { proveedores.completar.push(p); return { dispose() {} }; },
  registerHoverProvider: (sel, p) => { proveedores.raton.push(p); return { dispose() {} }; },
  registerFoldingRangeProvider: (sel, p) => { proveedores.plegar.push(p); return { dispose() {} }; },
};
vs.commands.registerCommand = (id, f) => { sim.ordenes[id] = f; return { dispose() {} }; };
Object.assign(sim.ordenes, {
  setContext: async (k, v) => { estado.contextos[k] = v; },
  type: async ({ text }) => { const ed = estado.activo; await ed.edit((w) => ed.selections.forEach((s) => w.replace(s, text))); },
  'editor.action.triggerSuggest': async () => { registro.sugerencias++; },
  hideSuggestWidget: async () => {},
  leaveSnippet: async () => {},
  'editor.fold': async () => {},
  'editor.unfold': async () => {},
});

// ---------------------------------------------------------------- la extensión, con lo que se prueba
const contexto = { subscriptions: [], extensionUri: { fsPath: path.join(__dirname, '..') }, extension: { packageJSON: require('../package.json') } };
const ext = require('../extension.js');
ext._pruebas.activarNotas(contexto);       // el % automático de \footnote{ (no debe estorbar)
ext._pruebas.activarEscritura(contexto);
const NV = require('../notasClaudeVista');
const N = require('../notasClaude');
const T = NV._pruebas.tipos();
const HEX = require('../../config/colores.json').colores.find((c) => c.orden).hex;

/** Abre un texto en un editor nuevo (activo). cursor: posición, o [desde, hasta] para una selección; «|» o «⟦…⟧» en el texto también */
function abrir(texto, cursor) {
  if (cursor === undefined) {
    const i = texto.indexOf('⟦'), j = texto.indexOf('⟧');
    if (i >= 0) { texto = texto.slice(0, i) + texto.slice(i + 1, j) + texto.slice(j + 1); cursor = [i, j - 1]; }
    else { const k = texto.indexOf('|'); if (k >= 0) { texto = texto.slice(0, k) + texto.slice(k + 1); cursor = k; } else cursor = 0; }
  }
  const doc = new Doc(texto), ed = new Editor(doc);
  estado.activo = ed;
  ev.editorActivo.fire(ed);
  const [a, b] = Array.isArray(cursor) ? cursor : [cursor, cursor];
  ed.selection = new Selection(doc.positionAt(a), doc.positionAt(b));
  return ed;
}
const cursor = (ed) => [ed.selection.active.line, ed.selection.active.character];
const tras = async () => { await esperar(25); };
const trasTodo = async () => { await esperar(90); };   // también la segunda mirada (a los 50 ms) del manejador de los %
const ultima = () => registro.ediciones[registro.ediciones.length - 1];
/** Escribe en los cursores, como una tecla o un pegado */
const escribir = async (texto) => { await vs.commands.executeCommand('type', { text: texto }); await trasTodo(); };

/** Elige un color en la lista de sugerencias, como Intro en la lista: escribe la etiqueta en su rango */
async function elegir(ed, color) {
  const pos = ed.selection.active;
  const lista = proveedores.completar[0].provideCompletionItems(ed.document, pos);
  const items = lista.items || lista;
  const it = items.find((x) => (x.label.label || x.label) === color);
  if (!it) throw new Error(`no está ${color} en la lista`);
  const r = it.range || new Range(pos, pos);
  if (it.insertText instanceof SnippetString) {
    // un fragmento: como VS Code, el cursor en su primera parada
    const a = ed.document.offsetAt(r.start), { texto, paradas } = expandir(it.insertText.value);
    aplicarEdiciones(ed, [{ r, t: texto }]);
    const k = [...paradas.keys()].filter((n) => n > 0).sort((x, y) => x - y)[0];
    const q = ed.document.positionAt(a + (k !== undefined ? paradas.get(k) : texto.length));
    ed.selection = new Selection(q, q);
  } else aplicarEdiciones(ed, [{ r, t: it.insertText || it.label.label || it.label }]);
  if (it.command) await vs.commands.executeCommand(it.command.command, ...(it.command.arguments || []));
  await tras();
  return it;
}
/** ⌃C y el color, con la selección o el cursor de texto (⟦…⟧ o |): devuelve el editor */
async function colorear(texto, color = 'magenta') {
  const ed = abrir(texto);
  await vs.commands.executeCommand('tcee.colorear');
  await tras();
  await elegir(ed, color);
  return ed;
}
/** Intro como lo decide el atajo de package.json: tcee.intro si tcee.enLista; si no, el de siempre */
async function intro() {
  const c = estado.contextos, ed = estado.activo;
  const orden = c['tcee.enLista'] && ed.selections.length === 1 ? 'tcee.intro' : 'type';
  await vs.commands.executeCommand(orden, ...(orden === 'type' ? [{ text: '\n' }] : []));
  await tras();
  return orden;
}

(async () => {
  // ---------------------------------------------------------------- ⌃C y la lista de colores
  {
    const ed = abrir('Uno ⟦dos tres⟧ cuatro.\n');
    const n0 = registro.ediciones.length;
    await vs.commands.executeCommand('tcee.colorear');
    comprobar('⌃C con selección: \\textcolor{|}{selección} y la lista abierta',
      ed.document.getText() === 'Uno \\textcolor{}{dos tres} cuatro.\n' && J(cursor(ed)) === J([0, 15]) && registro.sugerencias === 1,
      J([ed.document.getText(), cursor(ed)]));
    await tras();
    const it = await elegir(ed, 'magenta');
    comprobar('la lista dice que magenta se escribe \\agente{…} y no sale en el PDF', /se escribe \\agente\{…\}, no sale en el PDF/.test(it.label.detail), it.label.detail);
    comprobar('⌃C + magenta con selección: \\agente{selección}', ed.document.getText() === 'Uno \\agente{dos tres} cuatro.\n', J(ed.document.getText()));
    comprobar('…con el cursor detrás de la }', J(cursor(ed)) === J([0, 21]), J(cursor(ed)));
    const u = ultima();
    comprobar('…en una sola edición, que es un solo paso de deshacer', u.ops === 1 && registro.ediciones.length - n0 === 3
      && u.opciones && u.opciones.undoStopBefore === true && u.opciones.undoStopAfter === true, J(registro.ediciones.slice(n0)));
    const n = sim.ejecutadas.length;
    comprobar('…y sin la lista ni el fragmento de ⌃C', sim.ejecutadas.includes('hideSuggestWidget') && sim.ejecutadas.lastIndexOf('leaveSnippet') >= n - 2);
    comprobar('Intro ya no tiene nada de notas: ninguna clave tcee.enNotaClaude', !('tcee.enNotaClaude' in estado.contextos));
  }
  {
    const ed = await colorear('Uno dos| tres.\n');
    comprobar('⌃C + magenta sin selección: \\agente{} con el cursor dentro', ed.document.getText() === 'Uno dos\\agente{} tres.\n' && J(cursor(ed)) === J([0, 15]),
      J([ed.document.getText(), cursor(ed)]));
    await esperar(350);
    const vacio = (ed.decos.get(T.nota) || []).map((r) => [r.start.character, r.end.character]);
    comprobar('…y, ya pintada, un tramo magenta vacío donde está el cursor (lo que se escribe dentro sale en magenta)', J(vacio) === J([[15, 15]]), J(vacio));
  }
  {
    const ed = await colorear('Antes\n\n⟦Primera\n\nSegunda⟧\n\nDespués\n');
    comprobar('⌃C + magenta con párrafos: la nota los lleva dentro, tal cual', ed.document.getText() === 'Antes\n\n\\agente{Primera\n\nSegunda}\n\nDespués\n'
      && J(cursor(ed)) === J([4, 8]), J([ed.document.getText(), cursor(ed)]));
  }
  {
    const ed = await colorear('Uno dos| tres\r\nfin\r\n');
    comprobar('con CRLF: \\agente{} y el cursor dentro', ed.document.getText() === 'Uno dos\\agente{} tres\r\nfin\r\n' && J(cursor(ed)) === J([0, 15]),
      J([ed.document.getText(), cursor(ed)]));
  }
  {
    const t = 'Texto \\textbf{negrita} y más.\n';
    const ed = abrir(t, [0, t.indexOf('grita')]);
    await vs.commands.executeCommand('tcee.colorear');
    await tras();
    await elegir(ed, 'magenta');
    const r = N.aplicar(t, N.envolver(t, 0, t.indexOf('grita')));
    comprobar('⌃C + magenta con una selección que parte un grupo: el grupo entero dentro (las reglas de notasClaude.envolver)',
      ed.document.getText() === r && r === '\\agente{Texto \\textbf{negrita}} y más.\n', J(ed.document.getText()));
  }
  {
    const t = 'Texto y más % comentario\nsigue.\n';
    const ed = abrir(t, [t.indexOf('y más'), t.indexOf('mentario')]);
    await vs.commands.executeCommand('tcee.colorear');
    await tras();
    await elegir(ed, 'magenta');
    await trasTodo();
    comprobar('⌃C + magenta con una selección que acaba en un comentario: la } en el renglón siguiente y el % sin tocar',
      ed.document.getText() === 'Texto \\agente{y más % comentario\n}\nsigue.\n', J(ed.document.getText()));
  }
  {
    const ed = await colorear('Texto\\footnote{⟦Toda la nota.⟧} sigue.\n');
    await esperar(50);
    comprobar('dentro de una nota al pie: \\agente{…} dentro, y el % de \\footnote{ no la toca',
      ed.document.getText() === 'Texto\\footnote{\\agente{Toda la nota.}} sigue.\n', J(ed.document.getText()));
  }
  {
    const ed = abrir('Texto \\textcolor{magent|}{algo} fin.\n');
    await vs.commands.executeCommand('type', { text: 'a' });
    await tras();
    comprobar('magenta escrito a mano delante de «}{»: también pasa a \\agente{…}', ed.document.getText() === 'Texto \\agente{algo} fin.\n', J(ed.document.getText()));
    const ed2 = abrir('Texto \\textcolor{magent|}{sin cerrar\n');
    await vs.commands.executeCommand('type', { text: 'a' });
    await tras();
    comprobar('si falta la } del texto, se deja como estaba y el cursor entra en el texto, como antes',
      ed2.document.getText() === 'Texto \\textcolor{magenta}{sin cerrar\n' && J(cursor(ed2)) === J([0, 26]), J([ed2.document.getText(), cursor(ed2)]));
  }
  {
    const ed = abrir('Hola \\col|\n');
    await elegir(ed, '\\color');
    comprobar('\\color + Intro: \\textcolor{|}{}', ed.document.getText() === 'Hola \\textcolor{}{}\n' && J(cursor(ed)) === J([0, 16]), J([ed.document.getText(), cursor(ed)]));
    await elegir(ed, 'magenta');
    comprobar('…y magenta en la lista: \\agente{} con el cursor dentro', ed.document.getText() === 'Hola \\agente{}\n' && J(cursor(ed)) === J([0, 13]),
      J([ed.document.getText(), cursor(ed)]));
  }
  {
    const ed = abrir('Uno ⟦dos tres⟧ cuatro.\n');
    await vs.commands.executeCommand('tcee.colorear');
    await tras();
    const it = await elegir(ed, 'red');
    comprobar('rojo: como siempre, \\textcolor{red}{…} y el cursor detrás de la }', ed.document.getText() === 'Uno \\textcolor{red}{dos tres} cuatro.\n'
      && J(cursor(ed)) === J([0, 29]), J([ed.document.getText(), cursor(ed)]));
    comprobar('…y en la lista, sin «se escribe»', !/se escribe/.test(it.label.detail), it.label.detail);
    const ed2 = await colorear('Uno dos| tres.\n', 'orange');
    comprobar('naranja sin selección: el cursor entra en el texto, como siempre', ed2.document.getText() === 'Uno dos\\textcolor{orange}{} tres.\n'
      && J(cursor(ed2)) === J([0, 26]), J([ed2.document.getText(), cursor(ed2)]));
  }
  {
    // ⌘Z tras la nota devuelve el \textcolor{magenta}{…} con el cursor detrás del color: no se vuelve a convertir
    const ed = abrir('Uno \\textcolor{magent}{dos tres} cuatro.\n', 21);
    aplicarEdiciones(ed, [{ r: new Range(new Position(0, 21), new Position(0, 21)), t: 'a' }], vs.TextDocumentChangeReason.Undo);
    await tras();
    comprobar('al deshacer, el \\textcolor{magenta} que vuelve se queda como está', ed.document.getText() === 'Uno \\textcolor{magenta}{dos tres} cuatro.\n',
      J(ed.document.getText()));
  }

  // ---------------------------------------------------------------- el % dentro de una nota
  {
    const ed = abrir('A \\agente{hola 50| más} y fin.\n');
    await escribir('%');
    comprobar('% escrito dentro de una nota: \\%, con el cursor detrás', ed.document.getText() === 'A \\agente{hola 50\\% más} y fin.\n' && J(cursor(ed)) === J([0, 19]),
      J([ed.document.getText(), cursor(ed)]));
    const u = ultima();
    comprobar('…en el mismo paso de deshacer que el %', u.opciones && u.opciones.undoStopBefore === false && u.opciones.undoStopAfter === false, J(u));
    const ed2 = abrir('A \\agente{x} y 20|.\n');
    await escribir('%');
    comprobar('% escrito fuera de una nota: se queda', ed2.document.getText() === 'A \\agente{x} y 20%.\n', J(ed2.document.getText()));
    const ed3 = abrir('\\agente{pego aquí: |}\n');
    await escribir('1% y 2%');
    comprobar('pegar dentro de una nota con dos %: los dos a \\%, y el cursor al final', ed3.document.getText() === '\\agente{pego aquí: 1\\% y 2\\%}\n'
      && J(cursor(ed3)) === J([0, 28]), J([ed3.document.getText(), cursor(ed3)]));
    const ed4 = abrir('\\agente{varias\nlíneas|}\n');
    await escribir('\n50% más');
    comprobar('pegar varios renglones dentro de una nota', ed4.document.getText() === '\\agente{varias\nlíneas\n50\\% más}\n', J(ed4.document.getText()));
    const ed5 = abrir('\\agente{ya 50\\| bien}\n');
    await escribir('%');
    comprobar('\\% ya escapado: nada', ed5.document.getText() === '\\agente{ya 50\\% bien}\n', J(ed5.document.getText()));
  }
  {
    // dos cursores dentro de notas
    const ed = abrir('\\agente{a} y \\agente{b}\n');
    ed._ponerSel([new Selection(new Position(0, 9), new Position(0, 9)), new Selection(new Position(0, 22), new Position(0, 22))]);
    await escribir('%');
    comprobar('con dos cursores, los dos', ed.document.getText() === '\\agente{a\\%} y \\agente{b\\%}\n', J(ed.document.getText()));
  }
  {
    const ed = abrir('\\agente{cuenta 50| más}\n');
    aplicarEdiciones(ed, [{ r: new Range(new Position(0, 17), new Position(0, 17)), t: '%' }], vs.TextDocumentChangeReason.Undo);
    await trasTodo();
    comprobar('al deshacer o rehacer, el % se queda', ed.document.getText() === '\\agente{cuenta 50% más}\n', J(ed.document.getText()));
    const ed2 = abrir('\\agente{uno 50 más} y aquí el cursor|\n');
    aplicarEdiciones(ed2, [{ r: new Range(new Position(0, 14), new Position(0, 14)), t: '%' }]);
    await trasTodo();
    comprobar('un % que no se escribe donde está el cursor (otra orden, la fusión al guardar…): se queda', ed2.document.getText() === '\\agente{uno 50% más} y aquí el cursor\n',
      J(ed2.document.getText()));
    // recargado del disco: lo cambió Claude (VS Code lo recarga y el documento queda sin cambios por guardar)
    const ed3 = abrir('\\agente{tres 50| más}\n');
    const nuevo = '\\agente{tres 50% más}\n';
    fs.mkdirSync(path.dirname(RUTA), { recursive: true });
    fs.writeFileSync(RUTA, nuevo);
    aplicarEdiciones(ed3, [{ r: new Range(new Position(0, 15), new Position(0, 15)), t: '%' }], undefined, { limpio: true });
    await trasTodo();
    comprobar('un % que llega del disco (lo ha escrito Claude): se queda', ed3.document.getText() === nuevo, J(ed3.document.getText()));
    fs.rmSync(path.dirname(RUTA), { recursive: true, force: true });
  }
  {
    // la nota al pie en varias líneas dentro de una nota: el % de «\footnote{%» se queda (lo pone el panel o lo escribes tú)
    // (activarNotas lo pone cuando el cursor ya no está en ese renglón: aquí, con la tecla que sigue a Intro)
    const ed = abrir('\\agente{Texto\\footnote{|} y más}\n');
    await escribir('\n');
    await escribir('x');
    comprobar('Intro dentro de \\footnote{} en una nota: el % automático de la nota al pie, sin \\', ed.document.getText() === '\\agente{Texto\\footnote{%\nx} y más}\n',
      J(ed.document.getText()));
    const ed2 = abrir('\\agente{Texto\\footnote{|\n  pie\n} y más}\n');
    await escribir('%');
    comprobar('«\\footnote{%» escrito a mano al final del renglón: se queda', ed2.document.getText() === '\\agente{Texto\\footnote{%\n  pie\n} y más}\n', J(ed2.document.getText()));
  }

  // ---------------------------------------------------------------- cómo se ven
  const MUESTRA = 'Texto normal \\agente{corta} y más.\n'                              // 0
    + '\\agente{Larga, con\n\ndos párrafos y \\textbf{negrita}.}\n'                      // 1-3
    + 'Con pie\\footnote{%\n  Pie \\agente{en el pie} fin.\n}.\n'                         // 4-6
    + '\\section{Título \\agente{revisar}}\n'                                              // 7
    + 'Fuera \\agente{de fuera \\agente{dentro} sigue} fin.\n'                             // 8
    + '\\textbf{Negrita \\agente{p1\n\np2} y}\n'                                           // 9-11
    + '\\textcolor{magenta}{antigua} y \\textcolor{red}{roja}.\n'                          // 12
    + 'Al final \\agente{sin cerrar y\nsigue el tema.\n';                                  // 13-14
  {
    const ed = abrir(MUESTRA);
    const t = MUESTRA;
    const trozos = (tipo) => (ed.decos.get(tipo) || []).map((d) => ed.document.getText(d.range || d));
    comprobar('magenta: lo de dentro de cada nota, aunque tenga párrafos o vaya en una nota al pie, un título u otra nota',
      J(trozos(T.nota)) === J(['corta', 'Larga, con\n\ndos párrafos y \\textbf{negrita}.', 'en el pie', 'revisar', 'de fuera ', 'dentro', ' sigue', 'p1\n\np2']),
      J(trozos(T.nota)));
    comprobar('atenuadas: «\\agente{» y su «}» (salvo el «\\agente{» de las que tienen aviso)',
      J(trozos(T.marca)) === J(['\\agente{', '}', '\\agente{', '}', '\\agente{', '}', '\\agente{', '}', '\\agente{', '\\agente{', '}', '}', '}']), J(trozos(T.marca)));
    const avisos = (ed.decos.get(T.aviso) || []).map((r) => [r.start.line, ed.document.getText(r)]);
    comprobar('aviso (subrayado): el «\\agente{» de la nota con párrafos dentro de \\textbf y el de la que no se cierra',
      J(avisos) === J([[9, '\\agente{'], [13, '\\agente{']]), J(avisos));
    const et = (ed.decos.get(T.etiquetaAviso) || []).map((d) => [d.range.start.line, d.range.start.character, d.renderOptions.after.contentText]);
    comprobar('y su texto, al final de su renglón', J(et) === J([[9, ed.document.lineAt(9).text.length, `⚠ ${NV.AVISOS.parrafo}`],
      [13, ed.document.lineAt(13).text.length, `⚠ ${NV.AVISOS['sin-cerrar']}`]])
      && NV.AVISOS['sin-cerrar'] === 'Esta nota no se cierra: le falta su }. Sin ella, el tema no compila.'
      && NV.AVISOS.parrafo === 'Una nota con párrafos no puede ir dentro de \\textbf, \\emph o un título: LaTeX no lo compila. Quita la línea en blanco o saca la nota.',
    J(et));
    const fin = t.indexOf('\\agente{sin cerrar');
    comprobar('la nota sin cerrar no pinta de magenta el resto del tema', (ed.decos.get(T.nota) || []).every((r) => ed.document.offsetAt(r.end) <= fin));
    comprobar('una raya por nota en la barra de desplazamiento (la de dentro va en la de fuera)', J(trozos(T.regla)) === J(['\\agente{corta}',
      '\\agente{Larga, con\n\ndos párrafos y \\textbf{negrita}.}', '\\agente{en el pie}', '\\agente{revisar}', '\\agente{de fuera \\agente{dentro} sigue}',
      '\\agente{p1\n\np2}']), J(trozos(T.regla)));
    comprobar('tipos: el magenta de config/colores.json (más claro con el tema oscuro), las marcas atenuadas, el aviso en rojo y ondulado',
      T.nota.opciones.light.color === HEX && T.nota.opciones.dark.color !== HEX && T.marca.opciones.opacity === '0.5'
      && T.marca.opciones.light.color === HEX && T.aviso.opciones.textDecoration === 'underline wavy' && T.regla.opciones.overviewRulerColor === HEX
      && T.aviso.opciones.color.id === 'editorError.foreground' && T.etiquetaAviso.opciones.after.color.id === 'editorError.foreground'
      && T.marca.opciones.rangeBehavior === vs.DecorationRangeBehavior.ClosedClosed && T.nota.opciones.rangeBehavior === vs.DecorationRangeBehavior.OpenOpen);
    const antigua = tipos.find((x) => x.opciones.color === HEX && !x.opciones.light);
    const r = antigua && (ed.decos.get(antigua) || [])[0];
    comprobar('la antigua, \\textcolor{magenta}{…}, se sigue pintando como antes', r && ed.document.getText(r) === 'antigua', r && ed.document.getText(r));

    // el ratón
    const raton = (off) => {
      const out = [];
      for (const p of proveedores.raton) {
        const h = p.provideHover(ed.document, ed.document.positionAt(off));
        if (h && !(h instanceof Promise)) out.push({ md: h.contents[0].value || h.contents[0], tramo: h.range && ed.document.getText(h.range) });
      }
      return out;
    };
    const nota = (off) => raton(off).find((h) => /^(Nota para el agente|⚠ Esta nota)/.test(h.md)) || null;
    const h1 = nota(t.indexOf('corta'));
    comprobar('ratón en una nota: «Nota para el agente: no sale en el PDF»', h1 && h1.md === 'Nota para el agente: no sale en el PDF.' && h1.tramo === '\\agente{corta}', J(h1));
    const h2 = nota(t.indexOf('dentro}'));
    comprobar('…en una de dentro de otra, la de dentro', h2 && h2.tramo === '\\agente{dentro}', J(h2));
    const h3 = nota(t.indexOf('p1'));
    comprobar('…en la de párrafos dentro de \\textbf, también su aviso', h3 && h3.md.startsWith('Nota para el agente: no sale en el PDF.') && h3.md.includes(NV.AVISOS.parrafo), J(h3));
    const h4 = nota(fin + 2);
    comprobar('…en el «\\agente{» de la que no se cierra, su aviso', h4 && h4.md === `⚠ ${NV.AVISOS['sin-cerrar']}`, J(h4));
    comprobar('…y fuera de las notas, o en lo que sigue a una sin cerrar, nada', !nota(0) && !nota(t.indexOf('sigue el tema')) && !nota(t.indexOf('Título')));
    const rm = raton(t.indexOf('\\textcolor{magenta}') + 3).map((h) => h.md).join(' | ');
    const rr = raton(t.indexOf('\\textcolor{red}') + 3).map((h) => h.md).join(' | ');
    comprobar('ratón en \\textcolor{magenta}: que ahora se escribe \\agente{…}', /se escribe `\\agente\{…\}`/.test(rm) && /no sale/.test(rm), rm);
    comprobar('ratón en \\textcolor{red}: su significado, sin «no es un color»', /Pendiente/.test(rr) && !/no es un color/.test(rr), rr);

    // al escribir, se repinta a los 300 ms (y solo entonces se vuelve a leer el tema)
    const c0 = NV._pruebas.calculos();
    const finTexto = ed.document.positionAt(t.length);
    ed.selection = new Selection(finTexto, finTexto);
    aplicarEdiciones(ed, [{ r: new Range(finTexto, finTexto), t: '}' }]);
    comprobar('justo al escribir, todavía no se repinta ni se lee el tema', (ed.decos.get(T.aviso) || []).length === 2 && NV._pruebas.calculos() === c0);
    await esperar(350);
    comprobar('a los 300 ms: cerrada con su }, ya sin su aviso y pintada', (ed.decos.get(T.aviso) || []).length === 1
      && trozos(T.nota).includes('sin cerrar y\nsigue el tema.\n') && NV._pruebas.calculos() === c0 + 1, J([trozos(T.aviso), NV._pruebas.calculos() - c0]));
    // volver al mismo editor sin cambios o pasar el ratón: no se vuelve a leer
    ev.editorActivo.fire(ed);
    nota(t.indexOf('corta'));
    comprobar('sin cambios, ni al volver al editor ni con el ratón se vuelve a leer el tema', NV._pruebas.calculos() === c0 + 1, NV._pruebas.calculos() - c0);
  }
  {
    const p = NV.pintura('');
    comprobar('un texto sin notas: nada que pintar', !p.contenido.length && !p.marcas.length && !p.avisos.length && !p.regla.length);
    const tq = '% \\agente{en un comentario}\n\\newcommand{\\agente}[1]{}\nA \\agente{}.\n', q = NV.pintura(tq), k = tq.indexOf('{}.') + 1;
    comprobar('la definición del preámbulo y un comentario no son notas; una vacía, sus marcas y un tramo vacío dentro (lo que se escriba ya sale en magenta)',
      J(q.contenido) === J([[k, k]]) && q.marcas.length === 2 && q.notas.length === 1, J(q));
    comprobar('unir y restar tramos', J(NV.unir([[5, 8], [0, 2], [2, 3], [7, 9], [4, 4]])) === J([[0, 3], [5, 9]])
      && J(NV.restar([[0, 10], [20, 30]], [[0, 2], [5, 7], [25, 40]])) === J([[2, 5], [7, 10], [20, 25]]));
  }

  // ---------------------------------------------------------------- Intro: como siempre
  {
    const pj = require('../package.json');
    const intros = pj.contributes.keybindings.filter((k) => k.command === 'tcee.intro');
    comprobar('package.json: un solo Intro, el de las listas, y nada de tcee.enNotaClaude', intros.length === 1 && /tcee\.enLista/.test(intros[0].when)
      && !JSON.stringify(pj).includes('enNotaClaude') && pj.version === '0.58.3', J(intros));
    const ed = abrir('\\begin{itemize}\n  \\item Uno \\agente{nota}|\n\\end{itemize}\n');
    await intro();
    comprobar('Intro en un \\item con una nota: un \\item nuevo, como siempre', ed.document.getText() === '\\begin{itemize}\n  \\item Uno \\agente{nota}\n  \\item \n\\end{itemize}\n',
      J(ed.document.getText()));
    const ed2 = abrir('\\agente{una nota|}\n');
    const orden = await intro();
    comprobar('Intro dentro de una nota: un salto de línea normal', orden === 'type' && ed2.document.getText() === '\\agente{una nota\n}\n', J(ed2.document.getText()));
  }

  // ---------------------------------------------------------------- Notas del tema con Claude: el recuento
  {
    const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'notas-agente-'));
    const tema = path.join(dir, 'temario', 'Ejercicio-3', 'Parte-A', '3.A.1', 'main.tex');
    fs.mkdirSync(path.dirname(tema), { recursive: true });
    const texto = '\\documentclass{article}\n\\newcommand{\\agente}[1]{}\n% \\agente{en un comentario}\n\\begin{document}\n\\agente{una}\n\\agente{dos\n\ncon párrafos}\n'
      + 'Y \\agente{tres \\agente{cuatro}} y \\footnote{\\agente{cinco}}\n\\textcolor{magenta}{vieja 1} y {\\color{magenta} vieja 2} y % \\textcolor{magenta}{comentada}\n'
      + '\\textcolor{orange}{\\textsuperscript{[Probable]}}\n\\end{document}\n';
    fs.writeFileSync(tema, texto);
    const c = ext._pruebas.contarNotas(texto);
    comprobar('recuento: 5 notas, 2 antiguas (la comentada no cuenta), ninguna mal y 1 etiqueta', J(c) === J({ notas: 5, sinCerrar: 0, conParrafoEnCorta: 0, antiguas: 2, etiquetas: 1 }), J(c));
    estado.activo = null;
    await ext._pruebas.notasConClaude({ fsPath: tema, toString: () => `file://${tema}` });
    const titulo = estado.quickPicks[estado.quickPicks.length - 1].titulo;
    comprobar('el título dice cuántas hay (las antiguas también son notas para el agente)', titulo === 'Notas del tema con Claude (2/2): 3.A.1 · Notas para el agente en el tema: 7 (2 antiguas en magenta)', titulo);
    comprobar('y el encargo habla de notas para el agente, \\agente{…}, sin magenta ni %>',
      sim.portapapeles.texto.includes('. Notas para el agente, \\agente{…}, en el tema: 7 (2 antiguas en magenta). Empieza con el plan')
      && !/notas magenta|%>/.test(sim.portapapeles.texto), sim.portapapeles.texto);
    comprobar('el encargo prellenado llega a Claude Code', sim.barraLateral[sim.barraLateral.length - 1] === sim.portapapeles.texto);
    fs.writeFileSync(tema, '\\begin{document}\n\\textbf{a \\agente{p1\n\np2}} y \\agente{sin cerrar\n\\end{document}\n');
    await ext._pruebas.notasConClaude({ fsPath: tema, toString: () => `file://${tema}` });
    comprobar('con notas mal, se dice (y sin «antiguas» si no las hay)',
      sim.portapapeles.texto.includes('en el tema: 2; 1 sin cerrar; 1 con párrafos dentro de \\textbf, \\emph o un título.'), sim.portapapeles.texto);
    fs.writeFileSync(tema, '\\begin{document}\nNada.\n\\end{document}\n');
    await ext._pruebas.notasConClaude({ fsPath: tema, toString: () => `file://${tema}` });
    comprobar('sin notas: 0', estado.quickPicks[estado.quickPicks.length - 1].titulo.endsWith('Notas para el agente en el tema: 0'));
    fs.rmSync(dir, { recursive: true, force: true });
  }

  // ---------------------------------------------------------------- el índice y el tiempo restante
  const P = require('../parser'), G = require('../progreso');
  const plano = (ns, out = []) => { ns.forEach((n) => { out.push(`${n.numero}|${n.titulo}|${n.vacio ? 'vacío' : ''}`); plano(n.hijos, out); }); return out; };
  {
    const t = '\\title{Tema 3.A.1 -- La política \\agente{revisar}\\\\ comercial}\n\\begin{document}\n\\section{Introducción}\n'
      + '\\section{Título \\agente{revisar}}\nTexto.\n\\subsection{Intro\\agente{x}ducción}\nTexto.\n\\paragraph{\\agente{solo una nota}}\nTexto.\n'
      + '\\subsection{Con \\agente{una nota\nen dos renglones} y más}\nTexto.\n\\section{Conclusión}\n\\end{document}\n';
    const i = plano(P.indiceTema(t));
    comprobar('índice: los títulos no enseñan sus notas (como en el PDF)', J(i) === J(['1|Introducción|vacío', '2|Título|', '2.1|Introducción|',
      '2.1.0.1|(sin título)|', '2.2|Con y más|', '3|Conclusión|vacío']), J(i));
    comprobar('…ni el título del tema', J(P.tituloTema(t)) === J({ corto: 'La política', completo: 'comercial' }), J(P.tituloTema(t)));
    comprobar('parser.js y progreso.js leen como antes de la 0.58.2: sin lineasTeX ni notasClaudeAparte', !('lineasTeX' in P) && !/notasClaudeAparte|lineasTeX/.test(fs.readFileSync(path.join(__dirname, '..', 'progreso.js'), 'utf8')));
  }
  {
    const base = '\\begin{document}\n\\section{Introducción}\n\\section{Un título}\nTexto del cuerpo.\n'
      + '\\section{Conclusión}\n\\modificaciones{\n    \\textbf{NOTA (1/1/2026):} una nota\n    en dos líneas.\n\n    \\textbf{NOTA (2/1/2026):} otra.\n}\n\\end{document}\n';
    const mod = (dentro) => base.replace('\\modificaciones{\n', `\\modificaciones{\n${dentro}`);
    const pn = (x) => G.pendientes(x, null).notas;
    comprobar('tiempo restante: en \\modificaciones, una nota para el agente aparte es una nota pendiente, como las de magenta',
      pn(base) === 2 && pn(mod('    \\agente{integrar lo de 3.A.7}\n\n')) === 3 && pn(mod('    \\textcolor{magenta}{integrar lo de 3.A.7}\n\n')) === 3,
      J([pn(base), pn(mod('    \\agente{integrar lo de 3.A.7}\n\n')), pn(mod('    \\textcolor{magenta}{integrar lo de 3.A.7}\n\n'))]));
  }
  {
    // con los temas de verdad: pasar las antiguas a \agente{…} (scripts/notas_claude_migrar.js, lo mismo que hará) no cambia el
    // tiempo restante (solo «palabras», que pierde la palabra «magenta» de cada nota) ni el índice (salvo los títulos con una nota);
    // y una nota en medio de una palabra de cada título no cambia el índice
    const raiz = process.env.TEMARIO || path.join(__dirname, '..', '..', '..', 'temario');
    const M = require('../../scripts/notas_claude_migrar');
    const temas = M.temas(raiz);
    if (temas.length) {
      const distintos = [], indices = [], conNota = [];
      let migrados = 0;
      for (const tm of temas) {
        const tx = fs.readFileSync(tm.abs, 'utf8'), mig = M.cambio(tx).resultado;
        if (mig !== tx) migrados++;
        const a = G.pendientes(tx, null), b = G.pendientes(mig, null);
        const antiguas = N.antiguas(tx).length;
        if (Object.keys(a).some((k) => k !== 'palabras' && J(a[k]) !== J(b[k])) || b.palabras > a.palabras || a.palabras - b.palabras > antiguas) distintos.push(tm.codigo);
        const ia = plano(P.indiceTema(tx)), ib = plano(P.indiceTema(mig));
        const todos = (ns, out = []) => { ns.forEach((n) => { out.push(n); todos(n.hijos, out); }); return out; };
        const na = todos(P.indiceTema(tx)), L = tx.split('\n');
        if (ia.length !== ib.length || ia.some((x, k) => x !== ib[k] && !/\\(?:textcolor|color)\s*\{\s*magenta/.test(L[na[k].linea]))) indices.push(tm.codigo);
        // una nota en medio de una palabra de cada título: el mismo índice
        const rx = /\\(?:sub)*section\*?\{([^{}\n]*)\}/g, pos = [];
        let m;
        const ini = tx.indexOf('\\begin{document}');
        while ((m = rx.exec(tx))) { const w = m.index > ini && /[A-Za-zÁÉÍÓÚáéíóúñÑ]{6,}/.exec(m[1]); if (w) pos.push(m.index + m[0].indexOf('{') + 1 + w.index + 3); }
        let w2 = tx;
        for (const q of pos.reverse()) w2 = w2.slice(0, q) + '\\agente{nota}' + w2.slice(q);
        const c = G.pendientes(w2, null);
        if (J(plano(P.indiceTema(w2))) !== J(ia) || c.vacios !== a.vacios || c.llenos !== a.llenos || c.notas !== a.notas) conNota.push(tm.codigo);
      }
      comprobar(`${temas.length} temas de verdad, ${migrados} cambiados al pasar las antiguas a \\agente{…}: el mismo tiempo restante (salvo la palabra «magenta» de cada nota)`,
        !distintos.length, distintos.join(', '));
      comprobar('…y el mismo índice, salvo los títulos que llevaban una nota', !indices.length, indices.join(', '));
      comprobar('una nota en medio de una palabra de cada título: el mismo índice y los mismos epígrafes vacíos y notas pendientes', !conNota.length, conNota.join(', '));
    } else console.log('(sin copia del temario: se salta la prueba con los temas de verdad; TEMARIO=<carpeta>)');
  }

  // ---------------------------------------------------------------- rendimiento (temas de hasta 2 MB)
  {
    const parrafo = 'Lorem ipsum dolor sit amet, consectetur adipiscing elit, sed do eiusmod tempor \\textbf{incididunt} ut labore et dolore magna aliqua. '.repeat(4);
    const partes = ['\\newcommand{\\agente}[1]{}', '\\begin{document}'];
    for (let k = 0; partes.join('\n').length < 2000000; k++) {
      partes.push(parrafo + (k % 3 === 0 ? `\\footnote{%\n  Pie \\agente{en el pie ${k}}.\n}` : ''));
      if (k % 5 === 0) partes.push(`\\agente{nota número ${k} con \\textit{algo}}`);
      if (k % 40 === 0) partes.push(`\\agente{larga ${k}`, parrafo, '', parrafo, '}');
    }
    const grande = partes.join('\n');
    let t0 = Date.now();
    const p = NV.pintura(grande);
    const ms = Date.now() - t0;
    comprobar(`un tema sintético de ${(grande.length / 1e6).toFixed(2)} MB con ${p.notas.length} notas: se calcula en menos de 200 ms`, ms < 200, `${ms} ms`);
    const ed = abrir(grande);
    t0 = Date.now();
    ev.editorActivo.fire(ed);
    const ms2 = Date.now() - t0;
    comprobar('y se pinta (todo el decorador, al volver al editor) en menos de 300 ms', ms2 < 300, `${ms2} ms`);
    const q = ed.document.positionAt(grande.indexOf('nota número 5 ') + 'nota número 5 '.length);
    ed.selection = new Selection(q, q);
    t0 = Date.now();
    await vs.commands.executeCommand('type', { text: '%' });
    await esperar(5);
    const ms3 = Date.now() - t0;
    comprobar('un % dentro de una nota de ese tema: \\% en menos de 200 ms', ed.document.getText().includes('nota número 5 \\%') && ms3 < 200, `${ms3} ms`);
    const raiz = process.env.TEMARIO || path.join(__dirname, '..', '..', '..', 'temario');
    const M = require('../../scripts/notas_claude_migrar');
    const mayor = M.temas(raiz).map((x) => ({ ...x, n: fs.statSync(x.abs).size })).sort((a, b) => b.n - a.n)[0];
    if (mayor) {
      const t = M.cambio(fs.readFileSync(mayor.abs, 'utf8')).resultado;   // ya con \agente: hay que leerlo entero
      t0 = Date.now();
      for (let k = 0; k < 5; k++) NV.pintura(t);
      const media = (Date.now() - t0) / 5;
      comprobar(`el tema de verdad más grande (${(t.length / 1e6).toFixed(2)} MB), ya pasado a \\agente{…}: menos de 60 ms por pasada`, media < 60, `${media} ms`);
    } else console.log('(sin copia del temario: se salta el tema de verdad; TEMARIO=<carpeta> para medirlo)');
  }

  console.log(fallos ? `\n${fallos} de ${total} comprobaciones fallan` : `\nNotas para el agente en VS Code: ${total} de ${total}`);
  process.exit(fallos ? 1 : 0);
})().catch((e) => { console.error(e); process.exit(2); });
