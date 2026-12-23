// Notas para Claude en VS Code (desde la 0.58.2; reglas: main/ESCRITURA.md, «Notas para Claude»): cómo se ven las líneas %>,
// %>> y %<< (decoraciones), qué dicen al pasar el ratón por sus marcas, Intro dentro de una nota y el paso de un
// \textcolor{magenta}{…} recién elegido (⌃C, la lista de colores) a una nota o a una zona. La lógica (qué es una nota, dónde se
// parte una línea, qué hace Intro) es la de notasClaude.js, la misma que usan la app y la conversión de las notas antiguas: aquí
// solo se traduce a VS Code. Lo activa activarEscritura (extension.js). Prueba: pruebas/notas_claude_vscode.js.
'use strict';
const vscode = require('vscode');
const N = require('./notasClaude');

const MAGENTA = '#d6336c';   // si la paleta (config/colores.json) no dice otro

/** #rrggbb mezclado con blanco (f de 0 a 1): el magenta de la paleta, más claro, para que se lea en los temas oscuros */
function aclarar(hex, f) {
  const m = /^#?([0-9a-f]{6})$/i.exec(hex || '');
  if (!m) return hex;
  const n = parseInt(m[1], 16), c = [n >> 16, (n >> 8) & 255, n & 255].map((x) => Math.round(x + (255 - x) * f));
  return `#${c.map((x) => x.toString(16).padStart(2, '0')).join('')}`;
}
function rgba(hex, a) {
  const n = parseInt(hex.slice(1), 16);
  return `rgba(${n >> 16}, ${(n >> 8) & 255}, ${n & 255}, ${a})`;
}

const ETIQUETA = { nota: 'Para Claude', zona: 'Para Claude · zona', fin: 'fin de la zona',
  sinCerrar: `⚠ Para Claude · zona sin cerrar: falta su ${N.MARCA.cierra}`, suelto: `⚠ ${N.MARCA.cierra} de más: no cierra ninguna zona` };

/**
 * Qué se pinta, por números de línea (sin vscode, para probarlo aparte):
 *  marcas: líneas de nota, %>> y su instrucción, y %<< (en magenta); avisos: la cabecera de una zona sin cerrar y los %<< de más;
 *  etiquetas / etiquetasAviso: [{linea, texto}] al final de la primera línea de cada nota, zona o aviso;
 *  zonas: [[desde, hasta, nivel]], tramos de líneas seguidas dentro de zonas con el mismo nivel (3 = tres o más), con la raya;
 *  notas: lo que devuelve buscar(); porLinea: Map línea → nota, solo en las líneas de marca (para el ratón).
 */
function pintura(texto) {
  const L = N.lineas(texto), notas = N.buscar(texto);
  const p = { marcas: [], avisos: [], etiquetas: [], etiquetasAviso: [], zonas: [], notas, porLinea: new Map(), lineas: L.length };
  let tramo = null;
  for (let k = 0; k < L.length; k++) {
    const x = L[k], nivel = x ? Math.min(x.nivel, 3) : 0;
    if (tramo && tramo[2] === nivel && tramo[1] === k - 1) tramo[1] = k;
    else if (nivel) p.zonas.push(tramo = [k, k, nivel]);
    else tramo = null;
    if (!x || x.clase === 'zona') continue;
    (x.clase === 'sin-cerrar' || x.clase === 'suelto' ? p.avisos : p.marcas).push(k);
  }
  for (const n of notas) {
    const de = (a, b) => { for (let k = a; k <= b; k++) p.porLinea.set(k, n); };
    if (n.tipo === 'nota') { p.etiquetas.push({ linea: n.lineas[0], texto: ETIQUETA.nota }); de(n.lineas[0], n.lineas[1]); }
    else if (n.tipo === 'suelto') { p.etiquetasAviso.push({ linea: n.lineas[0], texto: ETIQUETA.suelto }); de(n.lineas[0], n.lineas[0]); }
    else if (!n.cerrada) { p.etiquetasAviso.push({ linea: n.cabecera[0], texto: ETIQUETA.sinCerrar }); de(n.cabecera[0], n.cabecera[1]); }
    else {
      p.etiquetas.push({ linea: n.cabecera[0], texto: ETIQUETA.zona }, { linea: n.lineas[1], texto: ETIQUETA.fin });
      de(n.cabecera[0], n.cabecera[1]); de(n.lineas[1], n.lineas[1]);
    }
  }
  return p;
}

/** Lo que dice el ratón en la línea k (una línea de marca), en Markdown; null si la línea no es de una nota */
function explicar(p, k) {
  const n = p.porLinea.get(k);
  if (!n) return null;
  const { nota, abre, cierra } = N.MARCA, linea = (i) => `línea ${i + 1}`;
  const dentro = n.nivel ? `\n\nEstá dentro de ${n.nivel === 1 ? 'otra zona' : `${n.nivel} zonas`}.` : '';
  if (n.tipo === 'nota') {
    return `**Nota para Claude** (\`${nota}\`). Es un comentario: no sale en el PDF y el tema compila igual. `
      + `Varias líneas \`${nota}\` seguidas son una sola nota; Intro al final de una la sigue en otra línea, e Intro en una \`${nota}\` vacía la acaba.${dentro}`;
  }
  if (n.tipo === 'suelto') {
    return `**⚠ \`${cierra}\` de más**: no cierra ninguna zona. Bórralo, o pon una línea \`${abre}\` con la instrucción donde empiece la zona.`;
  }
  if (!n.cerrada) {
    return `**⚠ Zona para Claude sin cerrar: falta su \`${cierra}\`**. Pon una línea \`${cierra}\` donde acabe lo que tiene que tratar Claude: `
      + `sin ella, Claude no sabe hasta dónde llega la instrucción.${dentro}`;
  }
  const [a, m] = n.cabecera, z = n.lineas[1], dentroDe = z - m - 1;
  if (k === z) {
    return `**Fin de una zona para Claude** (\`${cierra}\`): cierra la que empieza en la ${linea(a)}. Si lo borras, borra también su \`${abre}\`.${dentro}`;
  }
  return `**Zona para Claude** (\`${abre}\` … \`${cierra}\`): la instrucción vale para lo que hay hasta su \`${cierra}\`, en la ${linea(z)} `
    + `(${dentroDe === 1 ? '1 línea' : `${dentroDe} líneas`}). Lo de dentro sí sale en el PDF; las líneas de marca, no.${dentro}`;
}

/** «5 (%> y %>>…%<<) y 2 antiguas en magenta», con lo que devuelve contar() (Notas del tema con Claude) */
function resumen(c) {
  const a = c.antiguas || 0, m = c.malas || 0;
  return `${c.nuevas || 0} (${N.MARCA.nota} y ${N.MARCA.abre}…${N.MARCA.cierra})`
    + (a ? ` y ${a} ${a === 1 ? 'antigua' : 'antiguas'} en magenta` : '')
    + (m ? `; ${m} mal ${m === 1 ? 'cerrada' : 'cerradas'} (una zona ${N.MARCA.abre} sin su ${N.MARCA.cierra} o un ${N.MARCA.cierra} de más)` : '');
}

/** Cursor (uno, sin selección) en una línea %> o %>>, detrás de su marca: ahí Intro sigue la nota (clave tcee.enNotaClaude) */
function enNota(ed) {
  if (!ed || ed.document.languageId !== 'latex' || ed.selections.length !== 1 || !ed.selection.isEmpty) return false;
  const p = ed.selection.active, l = ed.document.lineAt(p.line).text, t = N.tipoLinea(l);
  if (t !== 'nota' && t !== 'abre') return false;
  return p.character >= /^[ \t]*/.exec(l)[0].length + (t === 'abre' ? N.MARCA.abre.length : N.MARCA.nota.length);
}

/**
 * Aplica la edición {desde, hasta, texto, cursor} de notasClaude.js (posiciones en texto, el del documento antes de cambiarlo) en
 * una sola edición, que se deshace de una vez, y pone el cursor. El cursor se cuenta en líneas y columnas desde el principio de la
 * edición: así cae bien aunque VS Code pase a CRLF los saltos de línea de lo escrito (los ficheros con CRLF).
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

/**
 * Activa las notas para Claude en los .tex. opciones.paleta(): la de config/colores.json (el color con «comentario» da el magenta).
 * Devuelve {pintar(ed), intro(ed), desdeTextcolor(ed, i), ocupado(), tipos} para activarEscritura.
 */
function activar(context, opciones = {}) {
  const pal = (opciones.paleta && opciones.paleta()) || [];
  const H = ((pal.find((c) => c.comentario) || {}).hex) || MAGENTA, C = aclarar(H, 0.35);
  const crear = (o) => { const t = vscode.window.createTextEditorDecorationType(o); context.subscriptions.push(t); return t; };
  const aviso = new vscode.ThemeColor('editorWarning.foreground');
  const T = {
    marca: crear({ light: { color: H }, dark: { color: C }, overviewRulerColor: H, overviewRulerLane: vscode.OverviewRulerLane.Right }),
    etiqueta: crear({ after: { margin: '0 0 0 1.5em', fontStyle: 'italic' }, light: { after: { color: H } }, dark: { after: { color: C } } }),
    aviso: crear({ color: aviso, textDecoration: 'underline wavy', overviewRulerColor: new vscode.ThemeColor('editorOverviewRuler.warningForeground'),
      overviewRulerLane: vscode.OverviewRulerLane.Right }),
    etiquetaAviso: crear({ after: { margin: '0 0 0 1.5em', fontStyle: 'italic', color: aviso } }),
    // lo que hay dentro de una zona: raya a la izquierda; dentro de otra, doble y con algo de fondo (más, cuanto más honda)
    zona: [1, 2, 3].map((n) => crear({
      isWholeLine: true, borderStyle: n === 1 ? 'solid' : 'double', borderWidth: `0 0 0 ${[3, 7, 11][n - 1]}px`,
      light: { borderColor: H, backgroundColor: n > 1 ? rgba(H, 0.05 * (n - 1)) : undefined },
      dark: { borderColor: C, backgroundColor: n > 1 ? rgba(C, 0.07 * (n - 1)) : undefined },
    })),
  };

  // lo pintado de cada documento, mientras no cambie (el ratón lo usa sin volver a leer el tema). Por documento y no por su
  // dirección: al cerrar y volver a abrir un tema, VS Code empieza otra vez a contar sus versiones desde 1
  const memo = new WeakMap();
  const datos = (doc) => {
    const m = memo.get(doc);
    if (m && m.version === doc.version) return m.p;
    const p = pintura(doc.getText());
    memo.set(doc, { version: doc.version, p });
    return p;
  };

  /** Pinta las notas del editor (lo llama el decorador de activarEscritura, con su retraso de 300 ms) */
  const pintar = (ed) => {
    if (!ed || ed.document.languageId !== 'latex') return;
    const doc = ed.document, p = datos(doc), max = doc.lineCount - 1;
    const linea = (k) => doc.lineAt(Math.min(k, max)).range;
    const etiquetas = (xs) => xs.map((e) => ({ range: linea(e.linea), renderOptions: { after: { contentText: e.texto } } }));
    ed.setDecorations(T.marca, p.marcas.map(linea));
    ed.setDecorations(T.aviso, p.avisos.map(linea));
    ed.setDecorations(T.etiqueta, etiquetas(p.etiquetas));
    ed.setDecorations(T.etiquetaAviso, etiquetas(p.etiquetasAviso));
    T.zona.forEach((t, i) => ed.setDecorations(t, p.zonas.filter((z) => z[2] === i + 1)
      .map(([a, b]) => new vscode.Range(Math.min(a, max), 0, Math.min(b, max), 0))));
  };

  // al pasar el ratón por una línea de marca: qué es (y, en una zona sin cerrar, que falta su %<<)
  context.subscriptions.push(vscode.languages.registerHoverProvider({ language: 'latex' }, {
    provideHover(doc, pos) {
      if (!N.tipoLinea(doc.lineAt(pos.line).text)) return null;   // lo normal: sin leer el tema
      const md = explicar(datos(doc), pos.line);
      return md ? new vscode.Hover(new vscode.MarkdownString(md), doc.lineAt(pos.line).range) : null;
    },
  }));

  // Intro en una nota: clave tcee.enNotaClaude (la orden es tcee.intro, la misma que en las listas)
  let antes = false;
  const marcar = (ed) => {
    const v = enNota(ed);
    if (v !== antes) { antes = v; vscode.commands.executeCommand('setContext', 'tcee.enNotaClaude', v); }
  };
  context.subscriptions.push(
    vscode.window.onDidChangeTextEditorSelection((e) => marcar(e.textEditor)),
    vscode.window.onDidChangeActiveTextEditor(marcar),
  );

  /**
   * Intro en una línea %> o %>> (cualquier columna): true si lo ha resuelto aquí (sigue o acaba la nota, o, delante de su marca,
   * el Intro de siempre); false si la línea no es de una nota (entonces, el de las listas o el de siempre).
   */
  const intro = async (ed) => {
    if (!ed || ed.selections.length !== 1 || !ed.selection.isEmpty) return false;
    const doc = ed.document, p = ed.selection.active, t = N.tipoLinea(doc.lineAt(p.line).text);
    if (t !== 'nota' && t !== 'abre') return false;
    const texto = doc.getText(), r = N.intro(texto, doc.offsetAt(p));
    if (!r) await vscode.commands.executeCommand('type', { text: '\n' });
    else await aplicar(ed, texto, r);
    return true;
  };

  /**
   * \textcolor{<color con «comentario»>}{…} recién elegido o escrito (i: su barra) → nota %> o zona %>> … %<<, en una sola edición,
   * con el cursor detrás de la marca y sin la lista de colores. Devuelve true si la ha escrito, null si ahí no hay un \textcolor
   * completo (se deja como estaba: quien llama hace lo de los demás colores) y false si VS Code no aceptó la edición.
   */
  let enCurso = false;
  const desdeTextcolor = async (ed, i) => {
    const texto = ed.document.getText(), r = N.deTextcolor(texto, i);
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
  return { pintar, intro, desdeTextcolor, ocupado: () => enCurso, tipos: T };
}
let ultimos = null;   // los tipos de decoración de la última activación (solo para las pruebas)

module.exports = { activar, pintura, explicar, resumen, enNota, aclarar, ETIQUETA, _pruebas: { tipos: () => ultimos } };
