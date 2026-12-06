// Prueba de autoria.js (el panel firma lo que guarda el usuario; main/AUTORIA.md) sin abrir VS Code, y de cómo encaja con el
// gancho scripts/autoria.sh: un temario de juguete, guardados simulados del usuario y una orden de Claude a la vez.
// Uso: node pruebas/autoria.js   (sale con código 1 si alguna comprobación falla)
'use strict';
const fs = require('fs');
const os = require('os');
const path = require('path');
const { execFileSync } = require('child_process');
const { instalar } = require('./vscode_simulado');

let fallos = 0;
const comprobar = (nombre, ok, detalle) => { console.log(`${ok ? 'OK   ' : 'FALLO'} ${nombre}${!ok && detalle ? ` (${detalle})` : ''}`); if (!ok) fallos++; };
const git = (cwd, ...a) => execFileSync('git', a, { cwd, encoding: 'utf8' }).trim();

(async () => {
  const sim = instalar();
  // eventos del espacio de trabajo que usa autoria.js (el simulador básico no los tiene)
  const oyentes = {};
  for (const ev of ['onWillSaveTextDocument', 'onDidSaveTextDocument', 'onWillCreateFiles', 'onDidCreateFiles', 'onWillRenameFiles', 'onDidRenameFiles', 'onWillDeleteFiles']) {
    oyentes[ev] = [];
    sim.vscode.workspace[ev] = (f) => { oyentes[ev].push(f); return { dispose() {} }; };
  }
  const lanzar = (ev, x) => oyentes[ev].forEach((f) => f(x));
  const uri = (p) => ({ scheme: 'file', fsPath: p, toString: () => `file://${p}` });

  const base = fs.mkdtempSync(path.join(os.tmpdir(), 'autoria-panel-'));
  const TCEE = path.join(base, 'Mis Documentos', 'TCEE');
  const TEM = path.join(TCEE, 'temario'), AU = path.join(TEM, '.git', 'autoria');
  const tema = path.join(TEM, 'Ejercicio-3', 'Parte-A', '3.A.39');
  fs.mkdirSync(path.join(tema, 'Img'), { recursive: true });
  fs.mkdirSync(path.join(TCEE, 'main', 'scripts'), { recursive: true });
  for (const f of ['autoria.sh', 'autoria_anterior.sh']) fs.copyFileSync(path.join(__dirname, '..', '..', 'scripts', f), path.join(TCEE, 'main', 'scripts', f));
  fs.writeFileSync(path.join(tema, 'main.tex'), 'línea 1\nlínea 2\n');
  git(TEM, 'init', '-q'); git(TEM, 'config', 'user.name', 'marceloortegar'); git(TEM, 'config', 'user.email', 'm@example.com');
  git(TEM, 'add', '-A'); git(TEM, 'commit', '-q', '-m', 'inicio');
  sim.vscode.workspace.workspaceFolders = [{ uri: uri(TCEE) }];

  // ---- la huella es la de git
  const A = require('../autoria');
  const muestras = [Buffer.from(''), Buffer.from('hola\n'), Buffer.from('acentos: ñ á «» — €\n'), Buffer.from('fin de línea\r\nde Windows\r\n'),
    Buffer.from([0, 1, 2, 255, 254, 10, 0]), Buffer.alloc(300000, 'x')];
  muestras.forEach((b, i) => {
    const f = path.join(base, `m${i}`); fs.writeFileSync(f, b);
    comprobar(`huella ${i} igual que «git hash-object»`, A.huella(b) === git(base, 'hash-object', f));
  });

  // ---- el modo, según el ajuste
  A.activar({ subscriptions: [] });
  const modo = () => fs.readFileSync(path.join(AU, 'modo'), 'utf8').trim();
  comprobar('al activarse escribe «automatico» (ajuste por defecto)', modo() === 'automatico');
  await sim.vscode.workspace.getConfiguration('tcee').update('autoriaAutomatica', false, 2);
  comprobar('ajuste apagado: «anterior»', modo() === 'anterior');
  await sim.vscode.workspace.getConfiguration('tcee').update('autoriaAutomatica', undefined, 2);
  comprobar('ajuste encendido otra vez: «automatico»', modo() === 'automatico');

  // ---- guardar
  const lineas = (f) => { try { return fs.readFileSync(path.join(AU, f), 'utf8').split('\n').filter(Boolean).map((l) => l.split('\t')); } catch { return []; } };
  const main = path.join(tema, 'main.tex');
  lanzar('onWillSaveTextDocument', { document: { uri: uri(main) } });
  const rel = 'Ejercicio-3/Parte-A/3.A.39/main.tex';
  comprobar('antes de escribir, marca «guardando»', lineas('guardando.tsv').some((l) => l[0] === rel));
  fs.writeFileSync(main, 'línea 1\nlínea 2 del usuario\n');
  lanzar('onDidSaveTextDocument', { uri: uri(main) });
  let u = lineas('usuario.tsv').pop();
  comprobar('después, firma la versión guardada con su huella de git', u && u[0] === git(TEM, 'hash-object', rel) && u[1] === rel && u[3] === 'vscode', JSON.stringify(u));

  const n0 = lineas('usuario.tsv').length;
  for (const p of [path.join(TCEE, 'main', 'nota.md'), path.join(TEM, '.git', 'prueba-panel.txt'), path.join(tema, '.build', 'main.log')]) {
    fs.mkdirSync(path.dirname(p), { recursive: true }); fs.writeFileSync(p, 'x');
    lanzar('onWillSaveTextDocument', { document: { uri: uri(p) } }); lanzar('onDidSaveTextDocument', { uri: uri(p) });
  }
  comprobar('fuera del temario, en .git o en .build no firma', lineas('usuario.tsv').length === n0);

  // nombre con acentos escrito descompuesto (NFD, como a veces en el Mac): la ruta firmada va compuesta (NFC), como la da git
  const nfd = path.join(tema, 'Img', 'Gráfico 1.png'.normalize('NFD'));
  fs.writeFileSync(nfd, 'PNG');
  lanzar('onDidSaveTextDocument', { uri: uri(nfd) });
  u = lineas('usuario.tsv').pop();
  comprobar('ruta con acentos, en NFC', u && u[1] === 'Ejercicio-3/Parte-A/3.A.39/Img/Gráfico 1.png'.normalize('NFC'), u && u[1]);

  // ---- crear, renombrar y borrar desde el Explorador
  const nueva = path.join(tema, 'Img', 'arrastrada.png');
  lanzar('onWillCreateFiles', { files: [uri(nueva)] }); fs.writeFileSync(nueva, 'PNG2'); lanzar('onDidCreateFiles', { files: [uri(nueva)] });
  u = lineas('usuario.tsv').pop();
  comprobar('imagen creada en el Explorador: firmada', u && u[1].endsWith('Img/arrastrada.png') && u[0] === git(TEM, 'hash-object', 'Ejercicio-3/Parte-A/3.A.39/Img/arrastrada.png'));
  const carpetaVieja = path.join(tema, 'Img'), carpetaNueva = path.join(tema, 'Figuras');
  lanzar('onWillRenameFiles', { files: [{ oldUri: uri(carpetaVieja), newUri: uri(carpetaNueva) }] });
  fs.renameSync(carpetaVieja, carpetaNueva);
  lanzar('onDidRenameFiles', { files: [{ oldUri: uri(carpetaVieja), newUri: uri(carpetaNueva) }] });
  const ul = lineas('usuario.tsv');
  comprobar('carpeta renombrada: borrado firmado de cada fichero viejo', ul.some((l) => l[0] === '-' && l[1].endsWith('Img/arrastrada.png')) && ul.some((l) => l[0] === '-' && l[1].endsWith('Img/Gráfico 1.png'.normalize('NFC'))));
  comprobar('y cada fichero nuevo, con su huella', ul.some((l) => l[1].endsWith('Figuras/arrastrada.png') && l[0] !== '-'));
  lanzar('onWillDeleteFiles', { files: [uri(carpetaNueva)] });
  comprobar('borrar una carpeta: borrado firmado de lo que tenía', lineas('usuario.tsv').filter((l) => l[0] === '-' && l[1].includes('/Figuras/')).length === 2);
  fs.rmSync(carpetaNueva, { recursive: true });

  // ---- con el gancho: el usuario guarda (con el panel) mientras una orden de Claude cambia otro fichero
  const gancho = (fase, ev, id, orden) => execFileSync('bash', [path.join(TCEE, 'main', 'scripts', 'autoria.sh'), fase], {
    cwd: TCEE, env: { ...process.env, CLAUDE_PROJECT_DIR: TCEE },
    input: JSON.stringify({ session_id: 's1', cwd: TCEE, hook_event_name: ev, tool_name: 'Bash', tool_input: { command: orden }, tool_use_id: id }),
  });
  git(TEM, 'add', '-A'); git(TEM, 'commit', '-q', '-m', 'estado de partida');
  gancho('antes', 'PreToolUse', 'b1', 'python3 figuras.py');
  fs.mkdirSync(path.join(tema, 'Code'), { recursive: true });
  fs.writeFileSync(path.join(tema, 'Code', 'fig.py'), 'print(1)\n');                         // lo escribe la orden de Claude
  lanzar('onWillSaveTextDocument', { document: { uri: uri(main) } });
  fs.writeFileSync(main, 'línea 1\nlínea 2 del usuario\nlínea 3 mientras Claude trabaja\n'); // lo guarda el usuario en VS Code
  lanzar('onDidSaveTextDocument', { uri: uri(main) });
  gancho('despues', 'PostToolUse', 'b1', 'python3 figuras.py');
  const autor = (f) => git(TEM, 'log', '-1', '--format=%an', '--', f);
  comprobar('lo de la orden, a nombre de Claude', autor('Ejercicio-3/Parte-A/3.A.39/Code/fig.py') === 'Claude');
  comprobar('lo que guardó el usuario a la vez, a su nombre', autor(rel) === 'marceloortegar');
  comprobar('nada pendiente', git(TEM, 'status', '--porcelain') === '');

  fs.rmSync(base, { recursive: true, force: true });
  console.log(fallos ? `\n${fallos} fallos` : '\nTodo correcto');
  process.exit(fallos ? 1 : 0);
})().catch((e) => { console.error(e); process.exit(1); });
