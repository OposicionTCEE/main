// Pruebas del guardado del Editor (app/ui/js/guardado.js; main/EDICION_SIMULTANEA.md, «En la app»), con el módulo de verdad:
//  1. la fusión por palabras, caso a caso y 3.000 casos al azar;
//  2. historias al azar de tres minutos con un disco de mentira que se porta como el del Mac (inodos, cambio de nombre,
//     intercambio con RENAME_SWAP, escrituras a medias) y una envoltura de mentira que hace lo mismo que la de verdad
//     (TemaDisco.guardar en app/mac/Visor/GuardarTemas.swift). En cada historia escribes a ráfagas, dos agentes cambian el
//     tema con una herramienta como la Edit de Claude Code, un guion de Python escribe en el sitio (a medias unos
//     milisegundos) y, según la variante, un programa guarda una copia vieja entera. Al final se comprueba que no falta nada
//     tuyo, que la app no ha pisado nada de nadie, que nada sale repetido, que el disco y el Editor coinciden y que el
//     Editor nunca tuvo un fichero a medias.
// Uso: node main/app/pruebas/prueba_guardado.js [--corto | --historias N] [--desde a --hasta b] [--variantes regex] [tema.tex]
//   Sin tema, un texto inventado (los temas son privados y no entran en git); con uno, un trozo de 30.000 caracteres suyo.
//   --corto: 100 historias por variante (para el día a día). Sin nada: 1.000. Antes de publicar un cambio del guardado:
//   10.000 del diseño (en los dos núcleos: --desde 1 --hasta 5000 y --desde 5001 --hasta 10000).
'use strict';
const fs = require('fs');
const path = require('path');
const G = require(path.join(__dirname, '..', 'ui', 'js', 'guardado.js'));

const FIN = '\\end{document}\n';
const completo = (t) => t !== null && t !== undefined && G.completo(t);
const RE_MARCA = /⟦[UASXVW]\d+_\d+⟧/g;
const marcasDe = (t) => t.match(RE_MARCA) || [];

let fallos = 0;
const ok = (c, m) => { if (!c) { fallos++; console.log('FALLO:', m); } };

// ------------------------------------------------------------------ 1. la fusión
function pruebasFusion() {
  const base = 'Intro.\nEl modelo IS-LM explica la demanda. La curva LM es creciente. El tipo de interés se ajusta.\nFin.\n';
  const mio = base.replace('la demanda.', 'la demanda agregada.');
  const suyo = base.replace('es creciente.', 'es creciente con la renta.');
  const r1 = G.fusionar(base, mio, suyo);
  ok(r1.texto === base.replace('la demanda.', 'la demanda agregada.').replace('es creciente.', 'es creciente con la renta.') && !r1.choques.length, 'misma línea, frases distintas');
  const r2 = G.fusionar('a b c d\n', 'a X c d\n', 'a Y c d\n');
  ok(r2.texto === 'a X c d\n' && r2.choques.length === 1 && r2.choques[0].suyo === 'Y' && r2.choques[0].tipo === 'mismo-sitio', 'choque: gana la tuya');
  const r3 = G.fusionar('uno. dos.\n', 'uno. tres. dos.\n', 'uno. cuatro. dos.\n');
  ok(r3.texto.indexOf('tres') >= 0 && r3.texto.indexOf('cuatro') >= 0 && r3.juntados === 1, 'juntado: los dos');
  const r4 = G.fusionar('el modelo IS-LM.\n', 'el esquema IS-LM.\n', 'el modelo IS-LM-BP.\n');
  ok(r4.texto === 'el esquema IS-LM-BP.\n' && !r4.choques.length, 'cambios pegados');
  const r5 = G.fusionar('A. B c d. E.\n', 'A. E.\n', 'A. B c X. E.\n');
  ok(r5.texto === 'A. E.\n' && r5.choques.length === 1, 'borrado contra cambio');
  // copia vieja: sus añadidos entran; lo que quita o cambia, aparte
  const r6 = G.fusionar('a b c d e\n', 'a b c d e\n', 'a NUEVO b c e\n', { vieja: true });
  ok(r6.texto === 'a NUEVO b c d e\n' && r6.choques.length === 1 && r6.choques[0].tipo === 'copia-vieja', 'copia vieja: ' + JSON.stringify(r6));
  // contexto del choque, para «Usar la del agente»
  ok(r2.choques[0].antes === 'a ' && r2.choques[0].despues === ' c d\n', 'contexto del choque');
  // mover una posición
  ok(G.mover(5, [{ desde: 0, hasta: 0, texto: 'xx' }]) === 7 && G.mover(5, [{ desde: 5, hasta: 5, texto: 'xx' }]) === 5
    && G.mover(5, [{ desde: 6, hasta: 8, texto: '' }]) === 5 && G.mover(5, [{ desde: 3, hasta: 7, texto: 'z' }]) === 4, 'mover');
  ok(G.completo('x\n\\end{document}\n') && !G.completo('x\n\\begin{document}\n') && !G.completo('\\end{document}' + 'x'.repeat(3000)), 'completo');
  let semilla = 7;
  const azar = () => { semilla = (semilla * 1103515245 + 12345) % 2147483648; return semilla / 2147483648; };
  const palabras = ['el', 'modelo', 'IS-LM', '\\textbf{curva}', 'tipo', 'de', 'interés', '$r$', 'renta', ',', '.', '\n', '\n\n', 'Ñandú', '\\footnote{%', '}'];
  const texto = (n) => { let t = ''; for (let i = 0; i < n; i++) t += palabras[Math.floor(azar() * palabras.length)] + (azar() < 0.8 ? ' ' : ''); return t; };
  const mutar = (t) => {
    let r = t;
    const n = 1 + Math.floor(azar() * 6);
    for (let i = 0; i < n; i++) {
      const a = Math.floor(azar() * (r.length + 1)), b = Math.min(r.length, a + Math.floor(azar() * 12));
      r = r.slice(0, a) + (azar() < 0.6 ? texto(1 + Math.floor(azar() * 3)) : '') + r.slice(b);
    }
    return r;
  };
  for (let i = 0; i < 3000; i++) {
    const b = texto(40 + Math.floor(azar() * 200)), o = mutar(b);
    ok(G.aplicar(b, G.ediciones(b, o)) === o, 'ediciones exactas ' + i);
    ok(G.fusionar(b, o, b).texto === o && G.fusionar(b, b, o).texto === o, 'un lado sin cambios ' + i);
  }
}

// ------------------------------------------------------------------ 1b. la máquina, paso a paso (lo que las historias no tocan)
async function pruebasMaquina() {
  const disco = { t: 'uno dos tres\n' + FIN, h: 'h0', n: 0, falta: false };
  const ed = { t: disco.t, texto() { return this.t; }, poner(n, eds) { ok(G.aplicar(this.t, eds) === n, 'poner: ediciones exactas'); this.t = n; } };
  const relojes = [];
  const avisos = [];
  const g = G.crear({
    editor: ed,
    puente: {
      guardar: async (W, esperado) => {
        if (disco.falta) return { ok: false, codigo: 'falta', error: 'no está' };
        const ap = disco.t, hap = disco.h;
        disco.t = W; disco.h = 'h' + (++disco.n);
        return { ok: true, escrito: true, cambiado: hap !== esperado, huella: disco.h, apartado: hap !== esperado ? ap : undefined, huellaApartado: hap };
      },
    },
    avisar: (t) => avisos.push(t),
    programar: (f) => { relojes.push(f); return relojes.length; },
    cancelar: (id) => { relojes[id - 1] = null; },
  });
  const pasar = async () => {
    for (let k = 0; k < 20; k++) {
      const f = relojes.findIndex((x) => x);
      if (f < 0) return;
      const fn = relojes[f]; relojes[f] = null; fn();
      await new Promise((r) => setImmediate(r));
    }
  };
  g.abrir(disco.t, disco.h);
  ok(g.estado() === 'guardado', 'máquina: recién abierto, guardado');
  // escribir y guardar solo
  ed.t = 'uno DOS tres\n' + FIN; g.alEscribir();
  ok(g.estado() === 'sin-guardar', 'máquina: al escribir, sin guardar');
  await pasar();
  ok(disco.t === ed.t && g.estado() === 'guardado', 'máquina: guardado al dejar de escribir');
  // un choque: los dos cambian el mismo trozo; gana lo tuyo, «Usar la del agente» lo cambia
  ed.t = 'uno dos tres cuatro\n' + FIN; g.alEscribir();
  g.alDisco('uno 2 tres\n' + FIN, 'hx1');
  const ch = g.choques();
  ok(ch.length === 1 && ch[0].suyo === '2' && ch[0].mio === 'dos' && ed.t === 'uno dos tres cuatro\n' + FIN, 'máquina: choque, gana lo tuyo: ' + JSON.stringify(ch) + ' ' + JSON.stringify(ed.t));
  ok(ch.length === 1 && g.usarSuya(ch[0].id) && ed.t === 'uno 2 tres cuatro\n' + FIN && !g.choques().length, 'máquina: «Usar la del agente»: ' + JSON.stringify(ed.t));
  await pasar();
  ok(disco.t === ed.t, 'máquina: y se guarda');
  ed.t = 'uno 2 TRES cuatro\n' + FIN; g.alEscribir();
  g.alDisco('uno 2 3 cuatro\n' + FIN, 'hx2');
  const ch2 = g.choques();
  ok(ch2.length === 1 && ch2[0].suyo === '3' && g.descartar(ch2[0].id) && !g.choques().length && ed.t === 'uno 2 TRES cuatro\n' + FIN, 'máquina: «Descartar» deja lo tuyo');
  await pasar();
  // el freno: vacío no se guarda solo; con ⌘S, sí
  const antes = disco.t;
  ed.t = ''; g.alEscribir(); await pasar();
  ok(disco.t === antes && g.estado() === 'freno' && avisos.includes('freno'), 'máquina: el freno, con el texto vacío: ' + g.estado());
  ed.t = 'sin final'; g.alEscribir(); await pasar();
  ok(disco.t === antes && g.estado() === 'freno', 'máquina: el freno, sin \\end{document} si el del disco lo tenía');
  await g.guardar({ forzar: true });
  ok(disco.t === 'sin final', 'máquina: con ⌘S se guarda aunque frene');
  ed.t = antes; await g.guardar({ forzar: true });
  // el fichero desaparece: deja de guardar y conserva el texto; si vuelve, junta y sigue
  disco.falta = true;
  ed.t = antes.replace('cuatro', 'cinco'); g.alEscribir(); await pasar();
  ok(g.estado() === 'falta' && avisos.includes('falta') && ed.t.indexOf('cinco') >= 0, 'máquina: falta el fichero: ' + g.estado());
  ed.t = ed.t.replace('cinco', 'seis'); g.alEscribir(); await pasar();
  ok(g.estado() === 'falta' && disco.t === antes, 'máquina: mientras falta, no guarda');
  disco.falta = false;
  g.alDisco(disco.t, disco.h); await pasar();
  ok(avisos.includes('vuelve') && disco.t === ed.t && ed.t.indexOf('seis') >= 0 && g.estado() === 'guardado', 'máquina: vuelve y guarda lo escrito: ' + g.estado());
  // guardarTodo: espera y guarda lo pendiente
  ed.t = ed.t.replace('seis', 'siete'); g.alEscribir();
  const todo = await g.guardarTodo();
  ok(todo && disco.t === ed.t, 'máquina: guardarTodo guarda lo pendiente');
}

// ------------------------------------------------------------------ 2. historias
function azarCon(semilla) {
  let a = semilla >>> 0;
  return () => {
    a = (a + 0x6D2B79F5) >>> 0;
    let t = a;
    t = Math.imul(t ^ (t >>> 15), t | 1);
    t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

class Reloj {
  constructor() { this.t = 0; this.cola = []; this.n = 0; }
  en(dt, f) {
    const e = { t: this.t + dt, n: this.n++, f };
    let i = this.cola.length;
    while (i > 0 && (this.cola[i - 1].t > e.t || (this.cola[i - 1].t === e.t && this.cola[i - 1].n > e.n))) i--;
    this.cola.splice(i, 0, e);
    return e;
  }
  quitar(e) { const i = this.cola.indexOf(e); if (i >= 0) this.cola.splice(i, 1); }
  async correr() {
    while (this.cola.length) {
      const e = this.cola.shift();
      this.t = e.t;
      e.f();
      await new Promise((r) => setImmediate(r));   // deja acabar lo que esperaba a la envoltura
    }
  }
}

/** Un disco como el del Mac: nombres que apuntan a inodos; cambiar de nombre, intercambiar y escribir dentro de un inodo */
class Disco {
  constructor(reloj, texto) {
    this.reloj = reloj;
    this.inodos = new Map();
    this.n = 1;
    this.rutas = new Map([['tema', this.nuevo(texto)]]);
    this.oyentes = [];
    this.cambios = [];
    this.entregadosALaApp = [];
  }
  nuevo(texto) { const id = this.n++; this.inodos.set(id, texto); return id; }
  leer(ruta) { const id = this.rutas.get(ruta); return id === undefined ? null : this.inodos.get(id); }
  avisar() { for (const o of this.oyentes) o(); }
  renombrar(quien, texto) {
    const antes = this.leer('tema');
    this.rutas.set('tema', this.nuevo(texto));
    this.cambios.push({ quien, antes, despues: texto });
    this.avisar();
  }
  escribirInodo(quien, id, texto) {
    const antes = this.inodos.get(id);
    this.inodos.set(id, texto);
    if (this.rutas.get('tema') === id) { this.cambios.push({ quien, antes, despues: texto }); this.avisar(); }
    else this.entregadosALaApp.push(texto);
  }
  intercambiar(quien, a, b) {
    const antes = this.leer('tema');
    const ia = this.rutas.get(a), ib = this.rutas.get(b);
    this.rutas.set(a, ib); this.rutas.set(b, ia);
    this.cambios.push({ quien, antes, despues: this.leer('tema') });
    this.avisar();
  }
  crear(ruta, texto) { this.rutas.set(ruta, this.nuevo(texto)); }
  borrar(ruta) { this.rutas.delete(ruta); }
}

async function historia(semilla, texto, op) {
  const azar = azarCon(semilla);
  const reloj = new Reloj();
  const disco = new Disco(reloj, texto);
  const DUR = op.duracion || 180000;
  const insertadas = new Map();
  const borradasSabiendo = new Set();
  const ingeridos = [];
  const escritos = [];
  let editor = texto;
  let errorEditor = null;
  const comprobarEditor = (t, donde) => {
    const n = t.split('\\end{document}').length - 1;
    if (n !== 1 && !errorEditor) errorEditor = `el Editor tiene un fichero a medias o repetido (${donde})`;
  };
  let tmpN = 0;
  // la envoltura de mentira: lo mismo que TemaDisco.guardar (Swift)
  const puente = {
    guardar(W, esperado) {
      return new Promise((res) => {
        if (disco.leer('tema') === null) { res({ ok: false, codigo: 'falta' }); return; }
        const tmp = `tmp${++tmpN}`;
        disco.crear(tmp, W);
        reloj.en(1 + azar() * 3, () => {
          if (op.sinIntercambio) {
            // la vuelta atrás de la envoltura cuando el disco no admite el intercambio: comprobar y cambiar de nombre
            const mirar = (n) => {
              const actual = disco.leer('tema');
              if (!completo(actual) && n < 100) { reloj.en(5, () => mirar(n + 1)); return; }
              if (actual !== esperado) { disco.borrar(tmp); ingeridos.push(actual); res({ ok: true, escrito: false, cambiado: true, apartado: actual, huellaApartado: actual }); return; }
              reloj.en(azar() * 2, () => {   // entre comprobar y cambiar de nombre puede colarse otro: es la carrera que quita el intercambio
                disco.renombrar('app', W);
                disco.borrar(tmp);
                escritos.push(W);
                res({ ok: true, escrito: true, huella: W, cambiado: false });
              });
            };
            mirar(0);
            return;
          }
          disco.intercambiar('app', tmp, 'tema');
          escritos.push(W);
          const verificar = (n) => {
            const P = disco.leer(tmp);
            if (!completo(P) && n < 100) { reloj.en(5, () => verificar(n + 1)); return; }
            disco.borrar(tmp);
            if (P !== esperado) ingeridos.push(P);
            res({ ok: true, escrito: true, huella: W, cambiado: P !== esperado, apartado: P !== esperado ? P : undefined, huellaApartado: P });
          };
          verificar(0);
        });
      });
    },
  };
  // los avisos del disco: lo que hace VigilanteTemas (Swift), con su retraso, sin lo que acaba de escribir la propia app
  let mirando = false;
  let ultimoEntregado = texto;
  const g = G.crear({
    pausa: op.pausa || 1500,
    editor: { texto: () => editor, poner: (n) => { editor = n; comprobarEditor(n, 'al juntar'); } },
    puente,
    programar: (f, ms) => reloj.en(ms, f),
    cancelar: (e) => reloj.quitar(e),
    ahora: () => reloj.t,
    prueba: { soloBase: !!op.soloBase },
  });
  g.abrir(texto, texto);
  const alCambiarDisco = () => {
    if (mirando) return;
    mirando = true;
    reloj.en(10 + azar() * 290, function mirar() {
      const d = disco.leer('tema');
      if (d === null) { mirando = false; return; }
      if (!completo(d)) { reloj.en(50, mirar); return; }
      mirando = false;
      if (d === ultimoEntregado || escritos.length && d === escritos[escritos.length - 1]) { ultimoEntregado = d; return; }
      ultimoEntregado = d;
      ingeridos.push(d);
      g.alDisco(d, d);
    });
  };
  disco.oyentes.push(alCambiarDisco);
  let contador = 0;
  const marca = (letra, k) => `⟦${letra}${k}_${++contador}⟧`;
  const cuerpo = (t) => t.length - FIN.length;
  const puntoPalabra = (t) => {
    const a = Math.floor(azar() * cuerpo(t));
    const e = t.indexOf(' ', a);
    return e < 0 || e >= cuerpo(t) ? -1 : e;
  };
  // tú
  function rafaga() {
    if (reloj.t > DUR) return;
    let n = 5 + Math.floor(azar() * 35);
    const paso = () => {
      if (reloj.t > DUR) return;
      const t = editor;
      const p = puntoPalabra(t);
      if (p >= 0) {
        const x = azar();
        if (x < 0.5) { const m = marca('U', 0); insertadas.set(m, 'tú'); editor = t.slice(0, p) + ' ' + m + t.slice(p); }
        else if (x < 0.8) {
          const q = t.indexOf(' ', p + 1);
          if (q > 0 && q < cuerpo(t)) {
            for (const m of marcasDe(t.slice(p, q))) borradasSabiendo.add(m);
            const m = marca('U', 0); insertadas.set(m, 'tú');
            editor = t.slice(0, p) + ' ' + m + t.slice(q);
          }
        } else {
          let q = p;
          for (let i = 1 + Math.floor(azar() * 15); i > 0; i--) { const s2 = t.indexOf(' ', q + 1); if (s2 < 0 || s2 >= cuerpo(t)) break; q = s2; }
          for (const m of marcasDe(t.slice(p, q))) borradasSabiendo.add(m);
          editor = t.slice(0, p) + t.slice(q);
        }
        comprobarEditor(editor, 'tras escribir');
        g.alEscribir();
      }
      if (--n > 0) reloj.en(150 + azar() * 450, paso); else reloj.en(2000 + azar() * 28000, rafaga);
    };
    paso();
  }
  reloj.en(azar() * 3000, rafaga);
  // agentes con una herramienta como Edit
  function agente(k) {
    const ciclo = () => {
      if (reloj.t > DUR) return;
      const leido = disco.leer('tema');
      if (!completo(leido)) { reloj.en(50, ciclo); return; }
      reloj.en(2000 + azar() * 23000, () => aplicarEdit(leido, ciclo));
    };
    const aplicarEdit = (leido, sigue) => {
      let viejo = null;
      for (let i = 0; i < 10 && !viejo; i++) {
        const p = puntoPalabra(leido);
        if (p < 0) continue;
        let q = p;
        for (let j = 3 + Math.floor(azar() * 8); j > 0; j--) { const s2 = leido.indexOf(' ', q + 1); if (s2 < 0 || s2 >= cuerpo(leido)) break; q = s2; }
        const c = leido.slice(p, q);
        if (c.length > 3 && leido.indexOf(c) === leido.lastIndexOf(c)) viejo = c;
      }
      if (!viejo) { reloj.en(1000, sigue); return; }
      const ps = viejo.split(' ');
      let nuevo, m = null;
      const x = azar();
      if (x < 0.5) { m = marca('A', k); ps.splice(1 + Math.floor(azar() * (ps.length - 1)), 0, m); nuevo = ps.join(' '); }
      else if (x < 0.8) { m = marca('A', k); ps[1 + Math.floor(azar() * (ps.length - 1))] = m; nuevo = ps.join(' '); }
      else { const i = 1 + Math.floor(azar() * (ps.length - 1)); ps.splice(i, 1 + Math.floor(azar() * 2)); nuevo = ps.join(' '); }
      const aplicarlo = () => {
        const actual = disco.leer('tema');
        if (!completo(actual)) { reloj.en(50, aplicarlo); return; }
        const i = actual.indexOf(viejo);
        if (i < 0 || actual.indexOf(viejo, i + 1) >= 0) { reloj.en(500, sigue); return; }
        const quitadas = new Set(marcasDe(viejo)); for (const y of marcasDe(nuevo)) quitadas.delete(y);
        for (const y of quitadas) borradasSabiendo.add(y);
        if (m) insertadas.set(m, 'agente');
        disco.renombrar('agente', actual.slice(0, i) + nuevo + actual.slice(i + viejo.length));
        reloj.en(200, sigue);
      };
      aplicarlo();
    };
    reloj.en(azar() * 5000, ciclo);
  }
  agente(1); agente(2);
  // un guion que escribe en el sitio
  function guion() {
    if (reloj.t > DUR) return;
    const actual = disco.leer('tema');
    if (completo(actual)) {
      const p = puntoPalabra(actual);
      if (p >= 0) {
        const m = marca('S', 0);
        const nuevo = actual.slice(0, p) + ' ' + m + actual.slice(p);
        reloj.en(1 + azar() * 4, () => {
          const id = disco.rutas.get('tema');
          insertadas.set(m, 'guion');
          disco.escribirInodo('guion', id, nuevo.slice(0, Math.floor(nuevo.length / 2)));
          reloj.en(op.lenta ? 50 + azar() * 350 : 1 + azar() * 3, () => disco.escribirInodo('guion', id, nuevo));
        });
      }
    }
    reloj.en(10000 + azar() * 30000, guion);
  }
  reloj.en(azar() * 10000, guion);
  // un programa que guarda a ciegas una copia vieja entera
  if (op.ciego && azar() < 0.3) {
    reloj.en(azar() * DUR, () => {
      const viejo = disco.leer('tema');
      if (!completo(viejo)) return;
      reloj.en(2000 + azar() * 13000, () => {
        const p = puntoPalabra(viejo);
        if (p < 0) return;
        const m = marca('X', 0);
        insertadas.set(m, 'ciego');
        disco.renombrar('ciego', viejo.slice(0, p) + ' ' + m + viejo.slice(p));
      });
    });
  }
  // una copia muy vieja: más antigua que las 12 versiones que recuerda el Editor
  if (op.muyVieja) {
    reloj.en(5000 + azar() * 20000, () => {
      const viejo = disco.leer('tema');
      if (!completo(viejo)) return;
      const desde = disco.cambios.length;
      const esperar = () => {
        if (reloj.t > DUR + 60000) return;
        if (disco.cambios.length - desde < 16) { reloj.en(2000, esperar); return; }
        const p = puntoPalabra(viejo);
        if (p < 0) return;
        const m = marca('V', 0);
        insertadas.set(m, 'muy vieja');
        disco.renombrar('muy vieja', viejo.slice(0, p) + ' ' + m + viejo.slice(p));
      };
      esperar();
    });
  }
  await reloj.correr();
  await g.guardarTodo();
  await reloj.correr();
  if (editor !== disco.leer('tema')) { await g.guardarTodo(); await reloj.correr(); }

  const final = disco.leer('tema');
  const res = { errores: [], fuera: 0, choques: g.choques().length, carreras: g.cuentas().carreras, cambiosDisco: disco.cambios.length, marcas: insertadas.size };
  if (errorEditor) res.errores.push(errorEditor);
  if (!completo(final)) res.errores.push('el disco acaba a medias');
  if (editor !== final) res.errores.push(`el Editor y el disco no coinciden al final (estado ${g.estado()})`);
  const cuenta = new Map();
  for (const m of marcasDe(final)) cuenta.set(m, (cuenta.get(m) || 0) + 1);
  for (const [m, n] of cuenta) if (n > 1) res.errores.push(`repetida ${m}`);
  const aparte = g.choques().map((c) => c.suyo + ' ' + c.mio).join(' ');
  for (const [m, quien] of insertadas) {
    if (cuenta.has(m) || borradasSabiendo.has(m)) continue;
    if (aparte.indexOf(m) >= 0 || new RegExp(m.slice(1, -1) + '(?![\\d])').test(aparte)) continue;
    if (quien === 'tú') { res.errores.push(`perdida una tuya: ${m}`); continue; }
    const laVio = ingeridos.some((t) => t && t.indexOf(m) >= 0) || escritos.some((t) => t.indexOf(m) >= 0) || disco.entregadosALaApp.some((t) => t.indexOf(m) >= 0);
    const laPiso = disco.cambios.some((c) => c.quien === 'app' && c.antes && c.antes.indexOf(m) >= 0 && c.despues.indexOf(m) < 0);
    if (laVio || laPiso) res.errores.push(`perdida por la app: ${m} (de ${quien})`);
    else res.fuera++;
  }
  return res;
}

/** Un texto inventado con la forma de un tema: párrafos de una línea larga, secciones, notas al pie y el final */
function textoInventado() {
  const az = azarCon(2026);
  const voc = ['el', 'modelo', 'de', 'la', 'demanda', 'agregada', 'curva', 'IS-LM', 'tipo', 'interés', 'renta', 'política', 'monetaria',
    'fiscal', 'equilibrio', 'mercado', 'trabajo', 'salario', 'precios', 'expectativas', 'racionales', 'KEYNES', '(1936)', 'según',
    'que', 'y', 'en', 'con', 'por', 'una', 'economía', 'abierta', '$r$', '$Y$', '\\textit{ceteris', 'paribus}', 'oferta', 'shock'];
  let t = '\\documentclass{article}\n\\begin{document}\n';
  for (let s = 1; s <= 6; s++) {
    t += `\n\\section{Epígrafe ${s}}\n\n`;
    for (let p = 0; p < 5; p++) {
      let par = '';
      const n = 60 + Math.floor(az() * 120);
      for (let i = 0; i < n; i++) par += voc[Math.floor(az() * voc.length)] + (az() < 0.06 ? ', ' : az() < 0.05 ? '. ' : ' ');
      if (az() < 0.4) par += `\\footnote{%\n  Nota ${s}.${p}: ${voc[Math.floor(az() * voc.length)]} ${voc[Math.floor(az() * voc.length)]}.\n}`;
      t += par.trim() + '\n\n';
    }
  }
  return t + FIN;
}

async function main() {
  const args = process.argv.slice(2);
  const val = (k, d) => { const i = args.indexOf(k); return i >= 0 ? args[i + 1] : d; };
  const corto = args.includes('--corto');
  const N = Number(val('--historias', corto ? 100 : 1000));
  const desde = Number(val('--desde', 1)), hasta = Number(val('--hasta', N));
  const filtro = val('--variantes', null);
  const fichero = args.filter((a, i) => !a.startsWith('--') && !(i > 0 && ['--historias', '--desde', '--hasta', '--variantes'].includes(args[i - 1])))[0];
  let texto;
  if (fichero) {
    const fuente = fs.readFileSync(fichero, 'utf8');
    const ini = Math.max(0, fuente.indexOf('\\section'));
    texto = fuente.slice(ini, ini + 30000).replace(/\\end\{document\}/g, '') + '\n' + FIN;
  } else texto = textoInventado();
  pruebasFusion();
  await pruebasMaquina();
  console.log(fallos ? `Fusión y máquina: ${fallos} fallos` : 'Fusión y máquina: todo bien');
  const variantes = {
    'diseño (palabras, intercambio, versiones recordadas)': { pausa: 1500 },
    'guardar a los 10 s': { pausa: 10000 },
    'guardar a los 60 s': { pausa: 60000 },
    'con un programa que guarda copias viejas': { pausa: 1500, ciego: true },
    'con una copia muy vieja (más que las 12 recordadas)': { pausa: 1500, muyVieja: true },
    'con el guion a medias hasta 0,4 s': { pausa: 1500, lenta: true },
    'sin intercambio (comprobar y cambiar de nombre)': { pausa: 1500, sinIntercambio: true },
    'recordando solo la última versión (debe fallar)': { pausa: 1500, soloBase: true, ciego: true },
  };
  const solo = desde !== 1 || hasta !== N ? /^diseño/ : null;
  let erroresDiseno = 0;
  for (const [nombre, op] of Object.entries(variantes)) {
    if (filtro && !new RegExp(filtro).test(nombre)) continue;
    if (!filtro && solo && !solo.test(nombre)) continue;
    let err = 0, hist = 0, choques = 0, fuera = 0, carreras = 0;
    const ejemplos = [];
    const t0 = Date.now();
    for (let s = desde; s <= hasta; s++) {
      const r = await historia(s * 7919 + (op.ciego ? 1 : 0), texto, op);
      hist++; choques += r.choques; fuera += r.fuera; carreras += r.carreras;
      if (r.errores.length) { err++; if (ejemplos.length < 3) ejemplos.push(`semilla ${s}: ${r.errores.slice(0, 2).join('; ')}`); }
    }
    if (!/debe fallar/.test(nombre)) erroresDiseno += err;
    console.log(`${nombre}: ${hist} historias, ${err} con pérdidas; choques ${(choques / hist).toFixed(2)} por historia (${(20 * choques / hist).toFixed(1)} por hora), `
      + `carreras al guardar ${carreras}, cambios de agentes perdidos fuera de la app ${fuera}; ${((Date.now() - t0) / 1000).toFixed(0)} s`
      + (ejemplos.length ? `\n    ${ejemplos.join('\n    ')}` : ''));
  }
  const mal = fallos + erroresDiseno;
  console.log(mal ? `Guardado: ${mal} fallos` : 'Guardado: todo bien');
  process.exit(mal ? 1 : 0);
}

if (require.main === module) main();
module.exports = { historia, textoInventado };
