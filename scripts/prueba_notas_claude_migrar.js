#!/usr/bin/env node
// Prueba de scripts/notas_claude_migrar.js con un temario inventado (en una carpeta temporal): la previa, aplicar, la negativa
// con un tema cambiado y que una segunda pasada no cambia nada.   node main/scripts/prueba_notas_claude_migrar.js
'use strict';
const fs = require('fs');
const os = require('os');
const path = require('path');
const { execFileSync } = require('child_process');
const N = require('../extension/notasClaude');

let total = 0, fallos = 0;
const comprobar = (nombre, ok, detalle) => { total++; if (!ok) { fallos++; console.log(`✗ ${nombre}${detalle ? ` — ${detalle}` : ''}`); } };
const igual = (nombre, a, b) => comprobar(nombre, JSON.stringify(a) === JSON.stringify(b), `sale ${JSON.stringify(a)}, se esperaba ${JSON.stringify(b)}`);

const raiz = fs.mkdtempSync(path.join(os.tmpdir(), 'prueba-migrar-'));
const temario = path.join(raiz, 'temario');
const pre = '\\documentclass{article}\n\\usepackage{xcolor}\n\\newcommand{\\modificaciones}[1]{#1}\n\n% --- Datos del tema ---\n\\title{X}\n\\begin{document}\n';
const temasInventados = {
  'Ejercicio-3/Parte-A/3.A.1': pre + 'Uno \\textcolor{magenta}{nota corta} y {\\color{magenta}Otra\n\ncon párrafos} fin.\n'
    + '\\modificaciones{\n{\\color{magenta}\\textbf{NOTA:} revisar}\n}\n\\end{document}\n',
  'Ejercicio-3/Parte-A/3.A.2': pre + 'Nada en magenta. % \\textcolor{magenta}{en un comentario}\n\\end{document}\n',
  'Ejercicio-3/Parte-B/3.B.1': pre + 'Con dirección {\\color{magenta}ver \\href{http://a.b/x%20y}{aquí}} y \\textbf{\\color{magenta}raro}'
    + ' y \\textcolor{magenta}{sin cerrar\n\\end{document}\n',
};
for (const [d, t] of Object.entries(temasInventados)) { fs.mkdirSync(path.join(temario, d), { recursive: true }); fs.writeFileSync(path.join(temario, d, 'main.tex'), t); }
const leer = (d) => fs.readFileSync(path.join(temario, d, 'main.tex'), 'utf8');
const script = path.join(__dirname, 'notas_claude_migrar.js');
const correr = (...a) => { try { return { sale: execFileSync('node', [script, ...a], { encoding: 'utf8', stdio: ['ignore', 'pipe', 'pipe'] }), codigo: 0 }; } catch (e) { return { sale: String(e.stdout), err: String(e.stderr), codigo: e.status }; } };

const estado = path.join(raiz, 'estado.json'), previa = path.join(raiz, 'previa.html');
const r1 = correr('previa', temario, estado, previa);
comprobar('previa: termina bien', r1.codigo === 0, r1.err);
const e = JSON.parse(fs.readFileSync(estado, 'utf8'));
igual('previa: los tres temas, en orden', e.temas.map((t) => t.codigo), ['3.A.1', '3.A.2', '3.B.1']);
igual('previa: todos cambian (el preámbulo)', e.temas.map((t) => [t.preambulo, t.cambia]), [[true, true], [true, true], [true, true]]);
igual('previa: notas de 3.A.1', e.temas[0].notas.map((n) => [n.linea, n.tipo, n.hecho, n.dudas]),
  [[8, 'textcolor', true, []], [8, 'color', true, []], [12, 'color', true, []]]);
igual('previa: dudas de 3.B.1', e.temas[2].notas.map((n) => [n.tipo, n.hecho, n.dudas]), [['color', false, ['cambia']], ['textcolor', false, ['sin-cerrar']]]);
igual('previa: magenta sin nota reconocida', e.temas[2].otras.map((o) => [o.linea, o.texto.slice(0, 15)]), [[8, '\\color{magenta}']]);
const h = fs.readFileSync(previa, 'utf8');
comprobar('previa: la página dice lo que se añade al preámbulo', h.includes('\\newcommand{\\agente}[1]{}') && h.includes('No se tocan'));

// un tema cambiado tras la previa: se niega con ese, y los demás se aplican
fs.appendFileSync(path.join(temario, 'Ejercicio-3/Parte-A/3.A.2', 'main.tex'), '% cambio del usuario\n');
const r2 = correr('aplicar', temario, estado);
comprobar('aplicar: se niega con el tema cambiado', r2.codigo === 1 && /3\.A\.2: ha cambiado/.test(r2.err), r2.err);
igual('aplicar: escribe los otros dos', r2.sale.trim().split('\n').map((l) => path.basename(path.dirname(l))), ['3.A.1', '3.B.1']);
const a1 = leer('Ejercicio-3/Parte-A/3.A.1');
igual('aplicar: 3.A.1 queda así', a1, pre.replace('% --- Datos del tema ---', N.PREAMBULO.join('\n') + '\n\n% --- Datos del tema ---')
  + 'Uno \\agente{nota corta} y \\agente{Otra\n\ncon párrafos} fin.\n\\modificaciones{\n\\agente{\\textbf{NOTA:} revisar}\n}\n\\end{document}\n');
const b1 = leer('Ejercicio-3/Parte-B/3.B.1');
comprobar('aplicar: 3.B.1, solo el preámbulo (sus dudas, como estaban)', b1.includes('{\\color{magenta}ver') && b1.includes('\\textcolor{magenta}{sin cerrar')
  && b1.includes('\\textbf{\\color{magenta}raro}') && N.tieneDefinicion(b1));
comprobar('aplicar: 3.A.2, sin tocar', leer('Ejercicio-3/Parte-A/3.A.2').endsWith('% cambio del usuario\n') && !N.tieneDefinicion(leer('Ejercicio-3/Parte-A/3.A.2')));
// una segunda previa: lo aplicado ya no cambia
const r3 = correr('previa', temario, estado, previa);
const e3 = JSON.parse(fs.readFileSync(estado, 'utf8'));
igual('segunda previa: solo cambia 3.A.2 (el que faltaba)', e3.temas.map((t) => [t.codigo, t.cambia]), [['3.A.1', false], ['3.A.2', true], ['3.B.1', false]]);
comprobar('segunda previa: termina bien', r3.codigo === 0, r3.err);
const r4 = correr('aplicar', temario, estado, '3.A.2');
comprobar('aplicar uno: escribe 3.A.2', r4.codigo === 0 && /3\.A\.2/.test(r4.sale), r4.err);
igual('aplicar uno: 3.A.2, su comentario sin tocar', leer('Ejercicio-3/Parte-A/3.A.2').includes('% \\textcolor{magenta}{en un comentario}'), true);
const r5 = correr('aplicar', temario, estado, '9.Z.9');
comprobar('aplicar: un tema que no está, error', r5.codigo === 2, r5.err);

fs.rmSync(raiz, { recursive: true, force: true });
console.log(fallos ? `\n${fallos} de ${total} comprobaciones fallan` : `\nPaso de las notas a \\agente: ${total} de ${total}`);
process.exit(fallos ? 1 : 0);
