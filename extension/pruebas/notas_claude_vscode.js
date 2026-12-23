// Prueba de las notas para Claude en VS Code (notasClaudeVista.js y su parte de extension.js; main/ESCRITURA.md, «Notas para Claude»),
// sin abrir VS Code: un editor simulado (documento, cursores, ediciones, fragmentos, decoraciones, lista de sugerencias y ratón)
// encima de pruebas/vscode_simulado.js. Comprueba ⌃C + magenta con y sin selección (texto y cursor), el color escrito a mano o
// elegido tras \color, que los demás colores no cambian, que deshacer no vuelve a escribir la nota, Intro, las decoraciones por
// clase, el ratón y el recuento de «Notas del tema con Claude». La lógica pura tiene su prueba: pruebas/notas_claude.js.
// Uso: node pruebas/notas_claude_vscode.js   (sale con código 1 si alguna comprobación falla). TEMARIO=<carpeta> mide un tema real.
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

class Doc {
  constructor(texto, ruta = path.join(os.tmpdir(), 'prueba-notas', 'main.tex')) {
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

const registro = { ediciones: [], sugerencias: 0 };   // cada edición: {ops, razon}
/** Aplica ediciones como VS Code: los saltos de línea de lo escrito pasan a los del documento y los cursores se mueven con el texto */
function aplicarEdiciones(ed, ops, razon) {
  const doc = ed.document, crlf = doc.eol === 2;
  const xs = ops.map((o) => ({ a: doc.offsetAt(o.r.start), b: doc.offsetAt(o.r.end), r: o.r,
    t: crlf ? o.t.replace(/\r?\n/g, '\r\n') : o.t.replace(/\r\n/g, '\n') })).sort((x, y) => x.a - y.a);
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
  doc._t = t; doc._L = null; doc.version++; doc.isDirty = true;
  registro.ediciones.push({ ops: xs.length, razon });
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
  async edit(cb) {
    const ops = [];
    cb({ replace: (r, t) => ops.push({ r: r instanceof Position ? new Range(r, r) : r, t }), insert: (p, t) => ops.push({ r: new Range(p, p), t }),
      delete: (r) => ops.push({ r, t: '' }) });
    aplicarEdiciones(this, ops);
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
/** Intro como lo decide el atajo de package.json: tcee.intro si tcee.enLista o tcee.enNotaClaude; si no, el de siempre */
async function intro() {
  const c = estado.contextos, ed = estado.activo;
  const orden = (c['tcee.enLista'] || c['tcee.enNotaClaude']) && ed.selections.length === 1 ? 'tcee.intro' : 'type';
  await vs.commands.executeCommand(orden, ...(orden === 'type' ? [{ text: '\n' }] : []));
  await tras();
  return orden;
}

(async () => {
  // ---------------------------------------------------------------- ⌃C y la lista de colores
  {
    const ed = abrir('Uno ⟦dos tres⟧ cuatro.\n');
    await vs.commands.executeCommand('tcee.colorear');
    comprobar('⌃C con selección: \\textcolor{|}{selección} y la lista abierta',
      ed.document.getText() === 'Uno \\textcolor{}{dos tres} cuatro.\n' && J(cursor(ed)) === J([0, 15]) && registro.sugerencias === 1,
      J([ed.document.getText(), cursor(ed)]));
    await tras();
    const it = await elegir(ed, 'magenta');
    comprobar('la lista dice que magenta va en comentario', /va en comentario, %>/.test(it.label.detail), it.label.detail);
    comprobar('⌃C + magenta con selección: una zona, %>> encima y %<< debajo',
      ed.document.getText() === 'Uno\n%>> \ndos tres\n%<<\ncuatro.\n', J(ed.document.getText()));
    comprobar('…con el cursor detrás de «%>> », para escribir la instrucción', J(cursor(ed)) === J([1, 4]), J(cursor(ed)));
    const ult = registro.ediciones[registro.ediciones.length - 1];
    comprobar('…en una sola edición (un solo ⌘Z la deshace)', ult.ops === 1 && registro.ediciones.length === 3, J(registro.ediciones));
    const n = sim.ejecutadas.length;
    comprobar('…y sin la lista ni el fragmento de ⌃C', sim.ejecutadas.includes('hideSuggestWidget') && sim.ejecutadas.lastIndexOf('leaveSnippet') >= n - 2);
    comprobar('Intro ya sigue la instrucción (clave tcee.enNotaClaude)', estado.contextos['tcee.enNotaClaude'] === true);
    await esperar(350);
    const marcas = (ed.decos.get(T.marca) || []).map((r) => r.start.line);
    comprobar('a los 300 ms, las líneas %>> y %<< en magenta', J(marcas) === J([1, 3]), J(marcas));
    const z = (ed.decos.get(T.zona[0]) || []).map((r) => [r.start.line, r.end.line]);
    comprobar('…y lo de dentro con la raya', J(z) === J([[2, 2]]), J(z));
  }
  {
    const ed = abrir('Uno dos| tres.\n');
    await vs.commands.executeCommand('tcee.colorear');
    await tras();
    await elegir(ed, 'magenta');
    comprobar('⌃C + magenta sin selección: una nota %> en el sitio del cursor', ed.document.getText() === 'Uno dos\n%> \ntres.\n', J(ed.document.getText()));
    comprobar('…con el cursor detrás de «%> »', J(cursor(ed)) === J([1, 3]), J(cursor(ed)));
  }
  {
    const ed = abrir('Antes\nPrimera\nSegunda\nDespués\n', [6, 22]);
    await vs.commands.executeCommand('tcee.colorear');
    await tras();
    await elegir(ed, 'magenta');
    comprobar('⌃C + magenta con líneas enteras seleccionadas: la zona las rodea', ed.document.getText() === 'Antes\n%>> \nPrimera\nSegunda\n%<<\nDespués\n',
      J(ed.document.getText()));
    comprobar('…cursor en la línea %>>', J(cursor(ed)) === J([1, 4]), J(cursor(ed)));
  }
  {
    const ed = abrir('Uno dos| tres\r\nfin\r\n');
    await vs.commands.executeCommand('tcee.colorear');
    await tras();
    await elegir(ed, 'magenta');
    comprobar('con CRLF: la nota con CRLF y el cursor en su sitio', ed.document.getText() === 'Uno dos\r\n%> \r\ntres\r\nfin\r\n' && J(cursor(ed)) === J([1, 3]),
      J([ed.document.getText(), cursor(ed)]));
  }
  {
    const ed = abrir('Texto\\footnote{⟦Toda la nota.⟧} sigue.\n');
    await vs.commands.executeCommand('tcee.colorear');
    await tras();
    await elegir(ed, 'magenta');
    await esperar(50);
    const t = 'Texto\\footnote{Toda la nota.} sigue.\n', r = N.zona(t, 15, 28);
    comprobar('zona dentro de una nota al pie: la de notasClaude.js, y el % de \\footnote{ no la toca', ed.document.getText() === N.aplicar(t, r)
      && ed.document.getText() === 'Texto\\footnote{%\n%>> \nToda la nota.%\n%<<\n} sigue.\n', J(ed.document.getText()));
  }
  {
    const ed = abrir('Texto \\textcolor{magent|}{algo} fin.\n');
    await vs.commands.executeCommand('type', { text: 'a' });
    await tras();
    comprobar('magenta escrito a mano delante de «}{»: también pasa a zona', ed.document.getText() === 'Texto\n%>> \nalgo\n%<<\nfin.\n', J(ed.document.getText()));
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
    comprobar('…y magenta en la lista: una nota debajo', ed.document.getText() === 'Hola \n%> \n' && J(cursor(ed)) === J([1, 3]), J([ed.document.getText(), cursor(ed)]));
  }
  {
    const ed = abrir('Uno ⟦dos tres⟧ cuatro.\n');
    await vs.commands.executeCommand('tcee.colorear');
    await tras();
    const it = await elegir(ed, 'red');
    comprobar('rojo: como siempre, \\textcolor{red}{…} y el cursor detrás de la }', ed.document.getText() === 'Uno \\textcolor{red}{dos tres} cuatro.\n'
      && J(cursor(ed)) === J([0, 29]), J([ed.document.getText(), cursor(ed)]));
    comprobar('…y en la lista, sin «va en comentario»', !/comentario/.test(it.label.detail), it.label.detail);
    const ed2 = abrir('Uno dos| tres.\n');
    await vs.commands.executeCommand('tcee.colorear');
    await tras();
    await elegir(ed2, 'orange');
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

  // ---------------------------------------------------------------- Intro
  {
    const ed = abrir('%> una nota|\nsigue\n');
    comprobar('cursor al final de una línea %>: tcee.enNotaClaude', estado.contextos['tcee.enNotaClaude'] === true);
    await intro();
    comprobar('Intro al final de una nota: otra línea %>', ed.document.getText() === '%> una nota\n%> \nsigue\n' && J(cursor(ed)) === J([1, 3]),
      J([ed.document.getText(), cursor(ed)]));
    await intro();
    comprobar('Intro en una %> vacía: se quita y el cursor pasa a la línea siguiente', ed.document.getText() === '%> una nota\nsigue\n' && J(cursor(ed)) === J([1, 0]),
      J([ed.document.getText(), cursor(ed)]));
    comprobar('…y ahí ya no es una nota', estado.contextos['tcee.enNotaClaude'] === false);
  }
  {
    const ed = abrir('  %>> zona|\nx\n');
    await intro();
    comprobar('Intro tras %>>: la instrucción sigue en una %> con su sangría', ed.document.getText() === '  %>> zona\n  %> \nx\n' && J(cursor(ed)) === J([1, 5]),
      J([ed.document.getText(), cursor(ed)]));
  }
  {
    const ed = abrir('\\begin{itemize}\n  \\item Uno\n  %> nota|\n\\end{itemize}\n');
    await intro();
    comprobar('en una lista, Intro en una nota sigue la nota (sin \\item)', ed.document.getText() === '\\begin{itemize}\n  \\item Uno\n  %> nota\n  %> \n\\end{itemize}\n',
      J(ed.document.getText()));
    const ed2 = abrir('\\begin{itemize}\n  \\item Uno\n  |%> nota\n\\end{itemize}\n');
    comprobar('delante de la marca no es «en la nota»…', estado.contextos['tcee.enNotaClaude'] === false && estado.contextos['tcee.enLista'] === true);
    const orden = await intro();
    comprobar('…e Intro, el de siempre: ni \\item ni nota', orden === 'tcee.intro' && ed2.document.getText() === '\\begin{itemize}\n  \\item Uno\n  \n%> nota\n\\end{itemize}\n',
      J(ed2.document.getText()));
    const ed3 = abrir('\\begin{itemize}\n  \\item Uno|\n\\end{itemize}\n');
    await intro();
    comprobar('y en un \\item normal, la lista como siempre', ed3.document.getText() === '\\begin{itemize}\n  \\item Uno\n  \\item \n\\end{itemize}\n', J(ed3.document.getText()));
  }
  {
    const ed = abrir('%> uno|\r\nsigue\r\n');
    await intro();
    comprobar('Intro con CRLF: CRLF y el cursor en su sitio', ed.document.getText() === '%> uno\r\n%> \r\nsigue\r\n' && J(cursor(ed)) === J([1, 3]),
      J([ed.document.getText(), cursor(ed)]));
    await intro();
    comprobar('…y la %> vacía se quita igual', ed.document.getText() === '%> uno\r\nsigue\r\n' && J(cursor(ed)) === J([1, 0]), J([ed.document.getText(), cursor(ed)]));
  }
  {
    const ed = abrir('Texto %> no es nota|\n');
    const orden = await intro();
    comprobar('un %> a mitad de línea es un comentario corriente: Intro de siempre', orden === 'type' && ed.document.getText() === 'Texto %> no es nota\n\n');
  }

  // ---------------------------------------------------------------- cómo se ven
  const MUESTRA = 'Texto normal.\n%> una nota\n%> que sigue\n%>> zona de fuera\n%> con su instrucción\ndentro\n%>> zona de dentro\nhondo\n%<<\n'
    + 'otra vez dentro\n%<<\n%<< de más\n%>> sin cerrar\nfin\n\\textcolor{magenta}{antigua} y \\textcolor{red}{roja}.\n';
  {
    const ed = abrir(MUESTRA);
    const lineas = (t) => (ed.decos.get(t) || []).map((r) => (r.range || r).start.line);
    comprobar('magenta: las líneas de la nota, %>> y su instrucción, y los %<<', J(lineas(T.marca)) === J([1, 2, 3, 4, 6, 8, 10]), J(lineas(T.marca)));
    comprobar('aviso: el %<< de más y la zona sin cerrar', J(lineas(T.aviso)) === J([11, 12]), J(lineas(T.aviso)));
    const et = (t) => (ed.decos.get(t) || []).map((d) => [d.range.start.line, d.renderOptions.after.contentText]);
    comprobar('etiquetas «Para Claude» al final de la primera línea de cada nota y zona, y el fin de cada zona', J(et(T.etiqueta)) === J([[1, 'Para Claude'],
      [3, 'Para Claude · zona'], [10, 'fin de la zona'], [6, 'Para Claude · zona'], [8, 'fin de la zona']]), J(et(T.etiqueta)));
    comprobar('etiquetas de aviso: «%<< de más» y «falta su %<<»', J(et(T.etiquetaAviso)) === J([[11, NV.ETIQUETA.suelto], [12, NV.ETIQUETA.sinCerrar]])
      && /falta su %<</.test(NV.ETIQUETA.sinCerrar), J(et(T.etiquetaAviso)));
    const z = T.zona.map((t) => (ed.decos.get(t) || []).map((r) => [r.start.line, r.end.line]));
    comprobar('raya de las zonas por nivel: la de dentro, doble', J(z) === J([[[5, 6], [8, 9]], [[7, 7]], []]), J(z));
    comprobar('tipos: raya de línea entera, a la izquierda; magenta claro en tema oscuro; aviso ondulado',
      T.zona.every((t) => t.opciones.isWholeLine && /^0 0 0 \d+px$/.test(t.opciones.borderWidth)) && T.zona[1].opciones.borderStyle === 'double'
      && T.marca.opciones.light.color === '#d6336c' && T.marca.opciones.dark.color !== '#d6336c' && T.aviso.opciones.textDecoration === 'underline wavy');
    const antigua = tipos.find((t) => t.opciones.color === '#d6336c' && !t.opciones.light);
    const r = antigua && (ed.decos.get(antigua) || [])[0];
    comprobar('la antigua, \\textcolor{magenta}{…}, se sigue pintando como antes', r && ed.document.getText(r) === 'antigua', r && ed.document.getText(r));

    // el ratón
    const raton = (l, c = 1) => {
      for (const p of proveedores.raton) {
        const h = p.provideHover(ed.document, new Position(l, c));
        if (h && !(h instanceof Promise)) return h.contents[0].value || h.contents[0];
      }
      return null;
    };
    comprobar('ratón en %>>: zona y hasta qué línea', /Zona para Claude/.test(raton(3)) && /línea 11/.test(raton(3)), raton(3));
    comprobar('ratón en el %<< de dentro: de qué zona es', /Fin de una zona/.test(raton(8)) && /línea 7/.test(raton(8)), raton(8));
    comprobar('ratón en la zona sin cerrar: falta su %<<', /sin cerrar/.test(raton(12)) && /falta su `%<<`/.test(raton(12)), raton(12));
    comprobar('ratón en el %<< de más', /de más/.test(raton(11)), raton(11));
    comprobar('ratón en una nota', /Nota para Claude/.test(raton(1)), raton(1));
    comprobar('fuera de las marcas, nada', raton(0) === null && raton(5) === null, `${raton(0)} | ${raton(5)}`);
    const rm = raton(14, 14), rr = raton(14, 40);
    comprobar('ratón en \\textcolor{magenta}: va en comentario', /va en comentario, `%>`/.test(rm), rm);
    comprobar('ratón en \\textcolor{red}: su significado, sin «no es un color»', /Pendiente/.test(rr) && !/no es un color/.test(rr), rr);

    // al escribir, se repinta a los 300 ms
    ed.selection = new Selection(new Position(13, 3), new Position(13, 3));
    aplicarEdiciones(ed, [{ r: new Range(new Position(13, 3), new Position(13, 3)), t: '\n%<<' }]);
    comprobar('justo al escribir, todavía no se repinta', J(lineas(T.aviso)) === J([11, 12]));
    await esperar(350);
    comprobar('a los 300 ms: cerrada con su %<<, ya sin aviso de sin cerrar', J(lineas(T.aviso)) === J([11]) && lineas(T.marca).includes(14), J([lineas(T.aviso), lineas(T.marca)]));
  }
  {
    const p = NV.pintura('');
    comprobar('un texto sin notas: nada que pintar', !p.marcas.length && !p.avisos.length && !p.etiquetas.length && !p.zonas.length);
    const q = NV.pintura('%>> a\n%>> b\nx\n%<<\ny\n');
    comprobar('dos zonas, la de fuera sin cerrar: aviso solo en la suya, y la de dentro, normal', J(q.avisos) === J([0])
      && J(q.etiquetasAviso.map((e) => e.linea)) === J([0]) && J(q.marcas) === J([1, 3]) && J(q.zonas) === J([[2, 2, 1]]),
      J([q.avisos, q.marcas, q.zonas]));
  }

  // ---------------------------------------------------------------- Notas del tema con Claude: el recuento
  {
    const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'notas-claude-'));
    const tema = path.join(dir, 'temario', 'Ejercicio-3', 'Parte-A', '3.A.1', 'main.tex');
    fs.mkdirSync(path.dirname(tema), { recursive: true });
    const texto = '\\documentclass{article}\n%> en el preámbulo no cuenta\n\\begin{document}\n%> una\n%>> dos\nx\n%<<\n%> tres\n%>> cuatro\ny\n%<<\n'
      + '%> cinco\n\\textcolor{magenta}{vieja 1} y \\textcolor{magenta}{vieja 2} y % \\textcolor{magenta}{comentada}\n'
      + '\\textcolor{orange}{\\textsuperscript{[Probable]}}\n\\end{document}\n';
    fs.writeFileSync(tema, texto);
    const c = ext._pruebas.contarNotas(texto);
    comprobar('recuento: 5 nuevas, 2 antiguas (la comentada no cuenta), 0 mal cerradas y 1 etiqueta', c.nuevas === 5 && c.antiguas === 2 && c.malas === 0 && c.etiquetas === 1, J(c));
    estado.activo = null;
    await ext._pruebas.notasConClaude({ fsPath: tema, toString: () => `file://${tema}` });
    const titulo = estado.quickPicks[estado.quickPicks.length - 1].titulo;
    comprobar('el título dice cuántas hay de cada formato', titulo === 'Notas del tema con Claude (2/2): 3.A.1 · Notas para Claude en el tema: 5 (%> y %>>…%<<) y 2 antiguas en magenta', titulo);
    comprobar('y el encargo, también', sim.portapapeles.texto.includes('Notas para Claude en el tema: 5 (%> y %>>…%<<) y 2 antiguas en magenta. Empieza con el plan'),
      sim.portapapeles.texto);
    comprobar('el encargo prellenado llega a Claude Code', sim.barraLateral[sim.barraLateral.length - 1] === sim.portapapeles.texto);
    fs.writeFileSync(tema, '\\begin{document}\n%> una\n%>> zona\nx\n%<<\n%<< de más\n\\end{document}\n');
    await ext._pruebas.notasConClaude({ fsPath: tema, toString: () => `file://${tema}` });
    comprobar('con marcas mal cerradas, se dice (y sin «antiguas» si no las hay)', sim.portapapeles.texto.includes('Notas para Claude en el tema: 2 (%> y %>>…%<<); 1 mal cerrada'),
      sim.portapapeles.texto);
    fs.writeFileSync(tema, '\\begin{document}\nNada.\n\\end{document}\n');
    await ext._pruebas.notasConClaude({ fsPath: tema, toString: () => `file://${tema}` });
    comprobar('sin notas: 0', estado.quickPicks[estado.quickPicks.length - 1].titulo.endsWith('Notas para Claude en el tema: 0 (%> y %>>…%<<)'));
    fs.rmSync(dir, { recursive: true, force: true });
  }

  // ---------------------------------------------------------------- el índice y el tiempo restante no cambian con las notas
  {
    const P = require('../parser'), G = require('../progreso');
    const plano = (ns, out = []) => { ns.forEach((n) => { out.push(`${n.numero}|${n.titulo}|${n.vacio ? 'vacío' : ''}`); plano(n.hijos, out); }); return out; };
    const base = '\\begin{document}\n\\section{Introducción}\n\\subsection{Contexto}\n\\section{Un título largo}\nTexto del cuerpo.\n'
      + '\\section{Conclusión}\n\\modificaciones{\n    \\textbf{NOTA (1/1/2026):} una nota\n    en dos líneas.\n\n    \\textbf{NOTA (2/1/2026):} otra.\n}\n\\end{document}\n';
    const con = (t, pos, z) => N.aplicar(t, z ? N.zona(t, pos, z, 'zona') : N.nota(t, pos, 'nota'));
    let t = con(base, base.indexOf('ducción'));                   // en medio de una palabra del título
    t = con(t, t.indexOf('título'), t.indexOf('título') + 3);       // una zona que acaba en medio de una palabra
    t = con(t, t.indexOf('en dos líneas'));                         // en un párrafo de \modificaciones
    const i0 = plano(P.indiceTema(base)), i1 = plano(P.indiceTema(t));
    comprobar('índice: una nota o una zona en medio de una palabra de un título no lo parte («Introducción», no «Introdu cción»)',
      J(i1) === J(i0) && i1[0] === '1|Introducción|vacío', J(i1));
    const L = t.split('\n');
    comprobar('…y cada epígrafe sigue en su línea', (function ok(ns) { return ns.every((n) => /\\(sub)*section/.test(L[n.linea]) && ok(n.hijos)); })(P.indiceTema(t)));
    const p0 = G.pendientes(base, null), p1 = G.pendientes(t, null);
    comprobar('tiempo restante: igual con las notas (la Introducción sigue sin contar; la nota no parte el párrafo de \\modificaciones)',
      p1.vacios === p0.vacios && p1.notas === p0.notas && p0.notas === 2 && p1.palabras === p0.palabras, J([p0.vacios, p0.notas, p0.palabras, p1.vacios, p1.notas, p1.palabras]));
    // una nota para Claude que hace párrafo aparte en \modificaciones es una nota pendiente más, como cuando iba en magenta
    // (progreso.js, notasClaudeAparte); las %> vacías separan sus párrafos
    const mod = (dentro) => base.replace('\\modificaciones{\n', `\\modificaciones{\n${dentro}`);
    const pn = (x) => G.pendientes(x, null).notas;
    comprobar('tiempo restante: en \\modificaciones, una nota %> aparte cuenta como nota pendiente; una de dos párrafos, como dos (0.58.2)',
      pn(mod('    %> \\textbf{NOTA:} integrar lo de 3.A.7\n\n')) === 3 && pn(mod('    %> uno\n    %>\n    %> dos\n\n')) === 4
      && pn(mod('    %> \n\n')) === 2 && pn(mod('    %>> zona\n    \\textbf{NOTA:} visible\n    %<<\n\n')) === 3,
      J([pn(mod('    %> \\textbf{NOTA:} integrar lo de 3.A.7\n\n')), pn(mod('    %> uno\n    %>\n    %> dos\n\n')), pn(mod('    %> \n\n')), pn(mod('    %>> zona\n    \\textbf{NOTA:} visible\n    %<<\n\n'))]));
    comprobar('sin notas, lineasTeX es sinComentario línea a línea', J(P.lineasTeX(['a % c', 'b', '\\%x'])) === J([['a ', '\n'], ['b', '\n'], ['\\%x', '']])
      && J(P.lineasTeX(['Pal%', '%> nota', '  abra', '', 'x'])) === J([['Pal', ''], ['', ''], ['abra', '\n'], ['', '\n'], ['x', '']]));
    const raiz = process.env.TEMARIO || path.join(__dirname, '..', '..', '..', 'temario');
    const temasReales = [];
    for (const e of (fs.existsSync(raiz) ? fs.readdirSync(raiz) : []).filter((x) => /^Ejercicio-/.test(x)))
      for (const p of fs.readdirSync(path.join(raiz, e)).filter((x) => /^Parte-/.test(x)))
        for (const c of fs.readdirSync(path.join(raiz, e, p))) { const f = path.join(raiz, e, p, c, 'main.tex'); if (fs.existsSync(f)) temasReales.push(f); }
    if (temasReales.length) {
      let distintos = 0, semilla = 3;
      const azar = (n) => { semilla = (semilla * 1103515245 + 12345) % 2147483648; return semilla % n; };
      for (const f of temasReales) {
        const tx = fs.readFileSync(f, 'utf8'), ini = tx.indexOf('\\begin{document}'), fin = tx.lastIndexOf('\\end{document}');
        let u = tx;
        // dentro de \\modificaciones no: allí una nota que hace párrafo aparte cuenta como nota pendiente, a propósito (arriba)
        for (let k = 0; k < 12; k++) {
          const a = ini + 20 + azar(Math.max(1, fin - ini - 40)), largo = azar(3000);
          const mi = u.indexOf('\\modificaciones{'), mf = mi < 0 ? -1 : u.indexOf('\n}', mi);
          if (mi >= 0 && a >= mi - 1 && a <= mf + 2) continue;
          const z = Math.min(u.lastIndexOf('\\end{document}') - 1, a + largo, mi > a ? mi - 1 : Infinity);
          u = k % 4 === 3 ? con(u, a, z) : con(u, a);
        }
        const rx = /\\(?:sub)*section\*?\{([^{}\n]*)\}/g, pos = []; let m;
        while ((m = rx.exec(tx))) { const w = m.index > ini && /[A-Za-zÁÉÍÓÚáéíóúñÑ]{6,}/.exec(m[1]); if (w) pos.push(m.index + m[0].indexOf('{') + 1 + w.index + 3); }
        let w2 = tx;
        for (const p of pos.reverse()) w2 = con(w2, p);
        const a0 = G.pendientes(tx, null), q = (x) => J([x.vacios, x.llenos, x.notas, x.palabras]);
        if (J(plano(P.indiceTema(u))) !== J(plano(P.indiceTema(tx))) || J(plano(P.indiceTema(w2))) !== J(plano(P.indiceTema(tx)))
          || q(G.pendientes(u, null)) !== q(a0) || q(G.pendientes(w2, null)) !== q(a0)) distintos++;
      }
      comprobar(`${temasReales.length} temas reales con notas y zonas al azar y en los títulos: el mismo índice y el mismo tiempo restante`, !distintos, `${distintos} distintos`);
    } else console.log('(sin copia del temario: se salta la prueba con los temas reales; TEMARIO=<carpeta>)');
  }

  // ---------------------------------------------------------------- rendimiento (temas de hasta 1,25 MB)
  {
    const parrafo = 'Lorem ipsum dolor sit amet, consectetur adipiscing elit, sed do eiusmod tempor incididunt ut labore et dolore magna aliqua. '.repeat(4);
    const partes = [];
    for (let k = 0; partes.join('\n').length < 1300000; k++) {
      partes.push(parrafo);
      if (k % 7 === 0) partes.push('%> nota número ' + k);
      if (k % 50 === 0) partes.push('%>> zona ' + k, parrafo, parrafo, '%<<');
    }
    const grande = partes.join('\n');
    let t0 = Date.now();
    const p = NV.pintura(grande);
    const ms = Date.now() - t0;
    comprobar(`un tema sintético de ${(grande.length / 1e6).toFixed(2)} MB con ${p.etiquetas.length} etiquetas: se calcula en menos de 150 ms`, ms < 150, `${ms} ms`);
    const ed = abrir(grande);
    t0 = Date.now();
    ev.editorActivo.fire(ed);
    const ms2 = Date.now() - t0;
    comprobar('y se pinta (todo el decorador) en menos de 300 ms', ms2 < 300, `${ms2} ms`);
    const raiz = process.env.TEMARIO || path.join(__dirname, '..', '..', '..', 'temario');
    const real = path.join(raiz, 'Ejercicio-3', 'Parte-A', '3.A.20', 'main.tex');
    if (fs.existsSync(real)) {
      const t = fs.readFileSync(real, 'utf8');
      t0 = Date.now();
      for (let k = 0; k < 5; k++) NV.pintura(t);
      comprobar(`tema real de ${(t.length / 1e6).toFixed(2)} MB: menos de 50 ms por pasada`, (Date.now() - t0) / 5 < 50, `${(Date.now() - t0) / 5} ms`);
    } else console.log('(sin copia del temario: se salta el tema real; TEMARIO=<carpeta> para medirlo)');
  }

  console.log(fallos ? `\n${fallos} de ${total} comprobaciones fallan` : `\nNotas para Claude en VS Code: ${total} de ${total}`);
  process.exit(fallos ? 1 : 0);
})().catch((e) => { console.error(e); process.exit(2); });
