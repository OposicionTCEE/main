// Autoría automática del temario (main/AUTORIA.md): el panel firma lo que el usuario guarda en VS Code y le dice al gancho de
// Claude Code (scripts/autoria.sh) qué sistema manda. Todo va en temario/.git/autoria/, que no viaja con git:
//  · modo           «automatico» o «anterior», según el ajuste tcee.autoriaAutomatica (sin el fichero, manda el anterior)
//  · guardando.tsv  «ruta TAB fecha»: marca justo antes de que VS Code escriba un fichero; si el gancho ve un cambio sin firmar
//                   de un fichero con marca reciente, espera a la firma en vez de suponer de quién es
//  · usuario.tsv    «huella TAB ruta TAB fecha TAB vscode»: firma de cada versión que el usuario guarda, crea o renombra en
//                   VS Code (huella = la de git: sha1 de «blob <tamaño>\0<contenido>»); huella «-» = la borró él
// Firma siempre (también con el ajuste apagado), para que al encenderlo no falte nada. No hace nada fuera del temario.
'use strict';
const vscode = require('vscode');
const fs = require('fs');
const path = require('path');
const crypto = require('crypto');

/** Huella de git (objeto «blob») de un contenido */
function huella(buf) {
  return crypto.createHash('sha1').update(`blob ${buf.length}\0`).update(buf).digest('hex');
}

const segundos = () => Math.floor(Date.now() / 1000);
const real = (p) => { try { return fs.realpathSync(p); } catch { return null; } };

/** Carpeta del temario que contiene la ruta (la primera hacia arriba con .git llamada «temario»), o null */
const cacheRaices = new Map();
function raizTemario(fsPath) {
  let d = path.dirname(fsPath);
  const vistos = [];
  for (;;) {
    if (cacheRaices.has(d)) { const r = cacheRaices.get(d); vistos.forEach((v) => cacheRaices.set(v, r)); return r; }
    vistos.push(d);
    let r;
    try { if (fs.statSync(path.join(d, '.git')).isDirectory()) r = path.basename(d) === 'temario' ? (real(d) || d) : null; } catch { /* sin .git aquí */ }
    if (r !== undefined) { vistos.forEach((v) => cacheRaices.set(v, r)); return r; }
    const arriba = path.dirname(d);
    if (arriba === d) { vistos.forEach((v) => cacheRaices.set(v, null)); return null; }
    d = arriba;
  }
}

/** {raiz, rel} de un fichero del temario (rel con «/» y en NFC, como lo da git en el Mac), o null si no es del temario */
function situar(fsPath) {
  const raiz = raizTemario(fsPath);
  if (!raiz) return null;
  const r = real(fsPath) || path.join(real(path.dirname(fsPath)) || path.dirname(fsPath), path.basename(fsPath));
  const rel = path.relative(raiz, r).split(path.sep).join('/').normalize('NFC');
  if (!rel || rel.startsWith('..') || rel === '.git' || rel.startsWith('.git/') || /(^|\/)\.build(\/|$)/.test(rel)) return null;
  return { raiz, rel };
}

const carpeta = (raiz) => path.join(raiz, '.git', 'autoria');
function anotar(raiz, fichero, linea) {
  try {
    fs.mkdirSync(carpeta(raiz), { recursive: true });
    fs.appendFileSync(path.join(carpeta(raiz), fichero), linea);
  } catch { /* sin permiso o sin disco: el gancho tratará ese cambio como sin firmar */ }
}

/** Marca «lo va a escribir VS Code» (antes de guardar, crear, renombrar o borrar) */
function marcar(fsPath) {
  const s = situar(fsPath);
  if (s) anotar(s.raiz, 'guardando.tsv', `${s.rel}\t${segundos()}\n`);
}

/** Firma la versión que hay ahora en el disco (o el borrado, si ya no está) */
function firmar(fsPath) {
  const s = situar(fsPath);
  if (!s) return;
  let buf = null;
  try { if (fs.statSync(fsPath).isFile()) buf = fs.readFileSync(fsPath); else return; } catch { buf = null; }
  anotar(s.raiz, 'usuario.tsv', `${buf ? huella(buf) : '-'}\t${s.rel}\t${segundos()}\tvscode\n`);
}

/** Ficheros dentro de una ruta (ella misma si es un fichero), como mucho 2000 */
function ficheros(fsPath, max = 2000) {
  const out = [];
  const visitar = (p) => {
    if (out.length >= max) return;
    let st; try { st = fs.lstatSync(p); } catch { return; }
    if (st.isFile()) { out.push(p); return; }
    if (!st.isDirectory() || path.basename(p) === '.git') return;
    let hijos = []; try { hijos = fs.readdirSync(p); } catch { /* ilegible */ }
    for (const h of hijos) visitar(path.join(p, h));
  };
  visitar(fsPath);
  return out;
}

/** Ruta del sistema de una Uri de fichero (o null) */
const ruta = (u) => (u && u.scheme === 'file' ? u.fsPath : null);

/** Escribe el modo en cada temario que se conoce: la carpeta «temario» de cada carpeta del espacio de trabajo (la raíz es
 *  TCEE), la propia carpeta si es el temario, o la «temario» de al lado (si se abrió solo «main») */
function escribirModo() {
  const activa = vscode.workspace.getConfiguration('tcee').get('autoriaAutomatica', true) !== false;
  const vistas = new Set();
  const esTemario = (c) => { try { return path.basename(c) === 'temario' && fs.statSync(path.join(c, '.git')).isDirectory(); } catch { return false; } };
  for (const f of vscode.workspace.workspaceFolders || []) {
    const p = f.uri.fsPath;
    for (const c of [path.join(p, 'temario'), p, path.join(path.dirname(p), 'temario')]) {
      const r = esTemario(c) ? (real(c) || c) : null;
      if (!r || vistas.has(r)) continue;
      vistas.add(r);
      try { fs.mkdirSync(carpeta(r), { recursive: true }); fs.writeFileSync(path.join(carpeta(r), 'modo'), activa ? 'automatico\n' : 'anterior\n'); } catch { /* sin permiso */ }
    }
  }
  return [...vistas];
}

function activar(context) {
  escribirModo();
  const w = vscode.workspace;
  const cada = (lista, f) => { for (const x of lista || []) { try { f(x); } catch { /* nunca molesta al guardar */ } } };
  context.subscriptions.push(
    w.onDidChangeConfiguration((e) => { if (e.affectsConfiguration('tcee.autoriaAutomatica')) escribirModo(); }),
    // guardar un documento (también el autoguardado y lo que guarda el propio panel, como «Nueva nota» o la fusión)
    w.onWillSaveTextDocument((e) => cada([ruta(e.document.uri)], (p) => p && marcar(p))),
    w.onDidSaveTextDocument((d) => cada([ruta(d.uri)], (p) => p && firmar(p))),
    // crear, renombrar o borrar desde el Explorador de VS Code (p. ej. arrastrar una imagen a Img/)
    w.onWillCreateFiles((e) => cada(e.files, (u) => ruta(u) && marcar(ruta(u)))),
    w.onDidCreateFiles((e) => cada(e.files, (u) => ruta(u) && ficheros(ruta(u)).forEach(firmar))),
    w.onWillRenameFiles((e) => cada(e.files, (x) => {
      const viejo = ruta(x.oldUri), nuevo = ruta(x.newUri);
      if (!viejo || !nuevo) return;
      // lo que había en la ruta vieja desaparece por obra del usuario: se firma el borrado de cada fichero
      for (const f of ficheros(viejo)) { marcar(f); const s = situar(f); if (s) anotar(s.raiz, 'usuario.tsv', `-\t${s.rel}\t${segundos()}\tvscode\n`); }
      marcar(nuevo);
    })),
    w.onDidRenameFiles((e) => cada(e.files, (x) => ruta(x.newUri) && ficheros(ruta(x.newUri)).forEach(firmar))),
    w.onWillDeleteFiles((e) => cada(e.files, (u) => {
      for (const f of ficheros(ruta(u) || '')) { marcar(f); const s = situar(f); if (s) anotar(s.raiz, 'usuario.tsv', `-\t${s.rel}\t${segundos()}\tvscode\n`); }
    })),
  );
}

module.exports = { activar, huella, situar, escribirModo, _raices: cacheRaices };
