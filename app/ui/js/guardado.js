// Guardado del Editor (desde la 0.56; main/APP.md §8 y main/EDICION_SIMULTANEA.md, «En la app»). Dos piezas sin pantalla,
// para la página y para Node (las pruebas: app/pruebas/prueba_guardado.js):
//
//  1. La fusión a tres bandas POR PALABRAS. Primero compara por líneas (rápido) y, dentro de cada trozo cambiado, por palabras,
//     órdenes de LaTeX, espacios y signos, así que dos cambios en frases distintas del mismo párrafo (que en un tema suele ser
//     una sola línea larga) no chocan. Lo que solo cambió un lado se toma de ese lado; lo que los dos cambiaron igual, una vez;
//     si los dos añadieron algo distinto en el mismo punto, se quedan los dos (primero lo tuyo); si los dos cambiaron el mismo
//     trozo de forma distinta, en el texto queda lo tuyo y lo del otro se guarda aparte (un «choque»).
//  2. La máquina que guarda un tema sin pisar nada: recuerda la versión del disco de la que parte el Editor (la «base») y las
//     12 últimas que ha visto; lo que llega de fuera se junta con lo escrito (de la versión de la que parte, que busca entre
//     las recordadas); guarda a los 1,5 s de dejar de escribir con el intercambio de la envoltura (renamex_np con RENAME_SWAP:
//     el sistema le devuelve lo que había justo antes, y si no era lo esperado, alguien escribió entre medias y se junta).
//
// Diseño, prueba con 10.000 historias al azar y por qué cada pieza: pestaña «Guardado del Editor» del Plan (22/12/2026).
// Script clásico (APP.md §5): sin módulos, sin lookbehind ni Array.prototype.at; en la página cuelga de window.Guardado.
'use strict';
(function (raiz, fabrica) {
  const G = fabrica();
  if (typeof module === 'object' && module.exports) module.exports = G;
  else raiz.Guardado = G;
})(typeof window !== 'undefined' ? window : this, () => {
  // ------------------------------------------------------------------ fusión por palabras
  const RE_TROZO = /\\[A-Za-z@]+\*?|\\.|[\p{L}\p{N}]+|[^\S\n]+|\n+|[^]/gu;
  const RE_PALABRA = /^(?:[\p{L}\p{N}]|\\[A-Za-z@])/u;
  const FIN = '\\end{document}';

  function lineas(t) {
    const r = [];
    let i = 0;
    while (i < t.length) {
      const j = t.indexOf('\n', i);
      if (j < 0) { r.push(t.slice(i)); break; }
      r.push(t.slice(i, j + 1));
      i = j + 1;
    }
    return r;
  }

  function aEnteros(a, b) {
    const m = new Map();
    const conv = (l) => {
      const r = new Int32Array(l.length);
      for (let i = 0; i < l.length; i++) {
        let v = m.get(l[i]);
        if (v === undefined) { v = m.size; m.set(l[i], v); }
        r[i] = v;
      }
      return r;
    };
    return [conv(a), conv(b)];
  }

  /** Pares [i, j] de elementos iguales (subsecuencia común más larga, Myers O((N+M)·D)) */
  function pares(A, B) {
    const N = A.length, M = B.length;
    if (!N || !M) return [];
    const max = N + M, off = max;
    const V = new Int32Array(2 * max + 2);
    const traza = [];
    let fin = -1;
    for (let d = 0; d <= max; d++) {
      traza.push(V.slice(off - d, off + d + 2));
      for (let k = -d; k <= d; k += 2) {
        let x = (k === -d || (k !== d && V[off + k - 1] < V[off + k + 1])) ? V[off + k + 1] : V[off + k - 1] + 1;
        let y = x - k;
        while (x < N && y < M && A[x] === B[y]) { x++; y++; }
        V[off + k] = x;
        if (x >= N && y >= M) { fin = d; break; }
      }
      if (fin >= 0) break;
    }
    const r = [];
    let x = N, y = M;
    for (let d = fin; d > 0; d--) {
      const Vd = traza[d];
      const val = (k) => Vd[k + d];
      const k = x - y;
      const kPrev = (k === -d || (k !== d && val(k - 1) < val(k + 1))) ? k + 1 : k - 1;
      const xPrev = val(kPrev), yPrev = xPrev - kPrev;
      const xIni = kPrev === k + 1 ? xPrev : xPrev + 1;
      while (x > xIni && y > xIni - k) { x--; y--; r.push([x, y]); }
      x = xPrev; y = yPrev;
    }
    while (x > 0 && y > 0) { x--; y--; r.push([x, y]); }
    return r.reverse();
  }

  /** Tramos [{a0,a1,b0,b1}]: A[a0..a1) se cambia por B[b0..b1) */
  function tramos(A, B) {
    let p = 0;
    while (p < A.length && p < B.length && A[p] === B[p]) p++;
    let s = 0;
    while (s < A.length - p && s < B.length - p && A[A.length - 1 - s] === B[B.length - 1 - s]) s++;
    const a = A.subarray(p, A.length - s), b = B.subarray(p, B.length - s);
    const r = [];
    let i = 0, j = 0;
    for (const [x, y] of pares(a, b).concat([[a.length, b.length]])) {
      if (x > i || y > j) r.push({ a0: p + i, a1: p + x, b0: p + j, b1: p + y });
      i = x + 1; j = y + 1;
    }
    return r;
  }

  function acumulados(l) {
    const o = new Array(l.length + 1);
    o[0] = 0;
    for (let i = 0; i < l.length; i++) o[i + 1] = o[i] + l[i].length;
    return o;
  }

  /** Ediciones mínimas, por palabras, que convierten `base` en `otro`: [{desde, hasta, texto}] en caracteres de `base` */
  function ediciones(base, otro) {
    if (base === otro) return [];
    const LA = lineas(base), LB = lineas(otro);
    const [A, B] = aEnteros(LA, LB);
    const oA = acumulados(LA), oB = acumulados(LB);
    const r = [];
    // trozos por líneas separados por 3 líneas comunes o menos se miran juntos: si no, una línea en blanco que coincide por
    // casualidad parte un cambio pequeño (juntar dos párrafos) en «añadir el párrafo aquí y quitarlo allí»
    const T = [];
    for (const t of tramos(A, B)) {
      const prev = T[T.length - 1];
      if (prev && t.a0 - prev.a1 <= 3) { prev.a1 = t.a1; prev.b1 = t.b1; } else T.push({ a0: t.a0, a1: t.a1, b0: t.b0, b1: t.b1 });
    }
    for (const t of T) {
      const ta = base.slice(oA[t.a0], oA[t.a1]), tb = otro.slice(oB[t.b0], oB[t.b1]);
      const KA = ta.match(RE_TROZO) || [], KB = tb.match(RE_TROZO) || [];
      const [IA, IB] = aEnteros(KA, KB);
      const ka = acumulados(KA), kb = acumulados(KB);
      // trozos de un mismo cambio separados solo por espacios o signos (ninguna palabra en medio) cuentan como un solo
      // cambio: así nadie puede colar algo «dentro» de un cambio ajeno y mezclar las dos versiones
      const U = [];
      for (const u of tramos(IA, IB)) {
        const prev = U[U.length - 1];
        if (prev && !KA.slice(prev.a1, u.a0).some((k) => RE_PALABRA.test(k))) { prev.a1 = u.a1; prev.b1 = u.b1; }
        else U.push({ a0: u.a0, a1: u.a1, b0: u.b0, b1: u.b1 });
      }
      for (const u of U) r.push({ desde: oA[t.a0] + ka[u.a0], hasta: oA[t.a0] + ka[u.a1], texto: tb.slice(kb[u.b0], kb[u.b1]) });
    }
    return r;
  }

  /** Caracteres quitados más puestos, contados por palabras (por líneas, una versión con una palabra menos parecería «más
   *  cerca»): de qué versión parte un cambio llegado de fuera */
  function coste(a, b) {
    if (a === b) return 0;
    let c = 0;
    for (const e of ediciones(a, b)) c += (e.hasta - e.desde) + e.texto.length;
    return c;
  }

  function aplicar(txt, eds) {
    let r = '', pos = 0;
    for (const e of eds) { r += txt.slice(pos, e.desde) + e.texto; pos = e.hasta; }
    return r + txt.slice(pos);
  }

  /** Dónde queda una posición del texto viejo tras unas ediciones (dentro de un trozo cambiado, al final de lo puesto) */
  function mover(pos, eds) {
    let d = 0;
    for (const e of eds) {
      if (e.hasta <= pos && !(e.desde === e.hasta && e.desde === pos)) d += e.texto.length - (e.hasta - e.desde);
      else if (e.desde < pos && pos < e.hasta) return e.desde + d + e.texto.length;
      else if (e.desde >= pos) break;
    }
    return pos + d;
  }

  /**
   * Fusiona base, mío (el Editor) y suyo (lo llegado al disco). Devuelve {texto, choques: [{tipo, base, mio, suyo, antes,
   * despues}], juntados}. opciones.vieja: lo suyo parte de una versión anterior a la última conocida (una copia vieja): de
   * lo que solo cambió él, entran sus añadidos; lo que quita o cambia se queda aparte (choque «copia-vieja»), gana lo tuyo.
   */
  function fusionar(base, mio, suyo, opciones) {
    const vieja = !!(opciones && opciones.vieja);
    if (mio === suyo) return { texto: mio, choques: [], juntados: 0 };
    if (base === suyo) return { texto: mio, choques: [], juntados: 0 };
    if (base === mio && !vieja) return { texto: suyo, choques: [], juntados: 0 };
    const M = ediciones(base, mio).map((e) => ({ desde: e.desde, hasta: e.hasta, texto: e.texto, lado: 0 }));
    const S = ediciones(base, suyo).map((e) => ({ desde: e.desde, hasta: e.hasta, texto: e.texto, lado: 1 }));
    const todos = M.concat(S).sort((x, y) => x.desde - y.desde || x.hasta - y.hasta || x.lado - y.lado);
    const grupos = [];
    for (const t of todos) {
      const g = grupos[grupos.length - 1];
      let choca = false;
      if (g) {
        if (t.hasta > t.desde) choca = t.desde < g.hasta;
        else choca = (t.desde > g.desde && t.desde < g.hasta) || (g.desde === g.hasta && t.desde === g.desde);
      }
      if (choca) { g.eds.push(t); g.hasta = Math.max(g.hasta, t.hasta); } else grupos.push({ desde: t.desde, hasta: t.hasta, eds: [t] });
    }
    const version = (g, lado) => {
      let v = '', p = g.desde;
      for (const e of g.eds) if (e.lado === lado) { v += base.slice(p, e.desde) + e.texto; p = e.hasta; }
      return v + base.slice(p, g.hasta);
    };
    // primera pasada: qué hace cada grupo. Si en un choque lo suyo quitaba un trozo grande (40 caracteres o más) y ese trozo
    // aparece en algo que puso en otro sitio, era un traslado: lo puesto en otro sitio también se queda aparte
    const estado = grupos.map((g) => {
      const hayM = g.eds.some((e) => e.lado === 0), hayS = g.eds.some((e) => e.lado === 1);
      const vm = version(g, 0), vs = version(g, 1);
      let tipo;
      if (!hayS) tipo = 'mio';
      else if (!hayM) tipo = vieja && g.desde !== g.hasta ? 'copia-vieja' : 'suyo';
      else if (vm === vs) tipo = 'mio';
      else if (g.desde === g.hasta) tipo = 'juntar';
      else tipo = 'mismo-sitio';
      return { g, vm, vs, tipo };
    });
    const nucleos = [];
    for (const x of estado) {
      if (x.tipo !== 'mismo-sitio') continue;
      const quitado = base.slice(x.g.desde, x.g.hasta);
      if (quitado.length - x.vs.length >= 40) {
        const c = quitado.trim();
        const m = Math.floor(c.length / 2);
        nucleos.push(c.slice(Math.max(0, m - 20), m + 20));
      }
    }
    if (nucleos.length) {
      for (const x of estado) {
        if (x.tipo === 'suyo' && nucleos.some((k) => k.length >= 20 && x.vs.indexOf(k) >= 0 && base.slice(x.g.desde, x.g.hasta).indexOf(k) < 0)) x.tipo = 'traslado';
      }
    }
    let r = '', pos = 0, juntados = 0;
    const choques = [];
    for (const x of estado) {
      const g = x.g;
      r += base.slice(pos, g.desde);
      if (x.tipo === 'mio') r += x.vm;
      else if (x.tipo === 'suyo') r += x.vs;
      else if (x.tipo === 'juntar') { r += x.vm + x.vs; juntados++; }
      else {
        choques.push({ tipo: x.tipo, base: base.slice(g.desde, g.hasta), mio: x.vm, suyo: x.vs, en: r.length, antes: r.slice(-40) });
        r += x.vm;
      }
      pos = g.hasta;
    }
    r += base.slice(pos);
    for (const c of choques) { c.despues = r.slice(c.en + c.mio.length, c.en + c.mio.length + 40); delete c.en; }
    return { texto: r, choques, juntados };
  }

  /** ¿Parece completo? Un tema acaba en \end{document} (los 146 lo tienen en sus 2 últimos KB) */
  function completo(t) { return typeof t === 'string' && t.slice(-2048).indexOf(FIN) >= 0; }

  // ------------------------------------------------------------------ la máquina del guardado de un tema
  /**
   * op: {
   *   editor: {texto() → el texto del Editor ahora, poner(nuevo, eds) → pone lo juntado (eds: del texto de ahora al nuevo)},
   *   puente: {guardar(texto, huellaEsperada) → Promise<r>}, con r = {ok, escrito, huella, cambiado, apartado, huellaApartado}
   *           o {ok: false, codigo: 'falta' | …, error}. Lo hace la envoltura: fichero temporal, intercambio, lo apartado,
   *   avisar(tipo, datos): 'estado' {estado}, 'juntado' {choques, juntados, vieja, cambios}, 'choques' {lista}, 'falta',
   *           'freno', 'error' {error}, 'guardado' {bytes, carrera}
   *   pausa (ms sin escribir antes de guardar, 1500), recordar (12), programar(f, ms), cancelar(t), ahora()
   * }
   * Estados: 'cerrado', 'guardado', 'sin-guardar', 'guardando', 'freno' (no se guarda solo: ⌘S), 'falta' (el fichero ya no
   * está: no se guarda más), 'error' (se reintenta a los 5 s).
   */
  function crear(op) {
    const pausa = op.pausa != null ? op.pausa : 1500;
    const recordarN = op.recordar || 12;
    const programar = op.programar || ((f, ms) => setTimeout(f, ms));
    const cancelar = op.cancelar || ((t) => clearTimeout(t));
    const ahora = op.ahora || (() => Date.now());
    const prueba = op.prueba || {};
    const s = { base: null, huella: null, conocidas: [], choques: [], estado: 'cerrado', guardando: null, otraVez: false,
      reloj: null, cola: [], falta: false, id: 0, carreras: 0, juntados: 0 };
    const avisar = (tipo, datos) => { if (op.avisar) { try { op.avisar(tipo, datos || {}); } catch (e) { /* el aviso nunca para el guardado */ } } };
    const mio = () => op.editor.texto();

    function ponerEstado(e) {
      if (s.estado === e) return;
      s.estado = e;
      avisar('estado', { estado: e });
    }

    function recordar(t, h) {
      if (t == null) return;
      for (let i = 0; i < s.conocidas.length; i++) if (s.conocidas[i].t === t) { s.conocidas.splice(i, 1); break; }
      s.conocidas.push({ t, h });
      while (s.conocidas.length > recordarN) s.conocidas.shift();
    }

    /** La versión recordada de la que parte lo llegado: la más parecida por palabras; en empate, la preferida (la última
     *  del disco) y, si no, la más reciente. Una cuya longitud ya difiere en c o más no puede costar menos */
    function deDondeParte(d, preferida) {
      if (prueba.soloBase) return preferida;
      let base = preferida, c = coste(preferida, d);
      for (let i = s.conocidas.length - 1; i >= 0 && c > 0; i--) {
        const v = s.conocidas[i].t;
        if (v === preferida || Math.abs(v.length - d.length) >= c) continue;
        const cv = coste(v, d);
        if (cv < c) { c = cv; base = v; }
      }
      return base;
    }

    function programarGuardado(ms) {
      if (s.reloj) cancelar(s.reloj);
      s.reloj = programar(() => { s.reloj = null; guardar(); }, ms);
    }

    /** Lo que había en el disco al abrir el tema (con su huella de git, que da la envoltura) */
    function abrir(texto, huella) {
      s.base = texto;
      s.huella = huella;
      s.conocidas = [];
      recordar(texto, huella);
      s.falta = false;
      ponerEstado(mio() === texto ? 'guardado' : 'sin-guardar');
      if (mio() !== texto) programarGuardado(pausa);
    }

    /** Has escrito: se guarda al dejar de escribir */
    function alEscribir() {
      if (s.base == null || s.falta) return;
      if (s.guardando) { ponerEstado('guardando'); programarGuardado(pausa); return; }
      if (mio() === s.base) { if (s.reloj) { cancelar(s.reloj); s.reloj = null; } ponerEstado('guardado'); return; }
      ponerEstado('sin-guardar');
      programarGuardado(pausa);
    }

    /** Mete en el Editor lo llegado, sin tocar lo tuyo. opciones: {preferida: de dónde se espera que parta; enDisco: false si
     *  no es lo que hay ahora en el disco (lo apartado al guardar)} */
    function incorporar(d, h, opciones) {
      const preferida = opciones && opciones.preferida != null ? opciones.preferida : s.base;
      const enDisco = !(opciones && opciones.enDisco === false);
      if (enDisco && d === s.base) return null;
      const yo = mio();
      if (enDisco && d === yo) {
        s.base = d; s.huella = h; recordar(d, h);
        if (!s.guardando) ponerEstado('guardado');
        return null;
      }
      const elegida = deDondeParte(d, preferida);
      const vieja = elegida !== preferida;
      const r = fusionar(elegida, yo, d, { vieja });
      const hora = ahora();   // los de una misma llegada, con la misma hora: la lista los enseña juntos
      for (const c of r.choques) { c.id = ++s.id; c.hora = hora; s.choques.push(c); }
      const eds = r.texto !== yo ? ediciones(yo, r.texto) : [];
      if (eds.length) op.editor.poner(r.texto, eds);
      recordar(d, h);
      if (enDisco) { s.base = d; s.huella = h; }
      s.juntados += r.juntados;
      avisar('juntado', { choques: r.choques.length, juntados: r.juntados, vieja, cambios: eds.length });
      if (r.choques.length) avisar('choques', { lista: s.choques.slice() });
      if (!s.guardando) {
        if (mio() !== s.base) { ponerEstado('sin-guardar'); programarGuardado(vieja || !enDisco ? Math.min(pausa, 300) : pausa); }
        else ponerEstado('guardado');
      }
      return r;
    }

    /** La envoltura avisa: el fichero ha cambiado fuera (ya completo). Mientras se guarda, espera a que acabe. Si faltaba y
     *  ha vuelto, se junta con lo escrito y se sigue guardando */
    function alDisco(texto, huella) {
      if (s.base == null) return;
      const volvio = s.falta;
      if (volvio) { s.falta = false; avisar('vuelve'); }
      if (s.guardando) { s.cola.push({ texto, huella }); return; }
      incorporar(texto, huella);
      if (volvio) alEscribir();   // guardado o sin guardar (y, entonces, a guardar)
    }

    /** La envoltura avisa: el fichero ya no está (borrado o con otro nombre). Se deja de guardar; el texto sigue en el Editor
     *  (si vuelve, alDisco) */
    function alFaltar() {
      s.falta = true;
      if (s.reloj) { cancelar(s.reloj); s.reloj = null; }
      ponerEstado('falta');
      avisar('falta');
    }

    /** Freno: nunca se guarda solo un texto vacío, o sin \end{document} si el del disco lo tenía (con ⌘S, sí) */
    const frena = (t) => !t || !t.trim() || (!completo(t) && completo(s.base));

    /** Guarda lo escrito. opciones.forzar: ⌘S (también con el freno). Devuelve una promesa: true si el disco queda igual
     *  que el Editor */
    function guardar(opciones) {
      const forzar = !!(opciones && opciones.forzar);
      if (s.base == null || s.falta) return Promise.resolve(false);
      if (s.guardando) { s.otraVez = true; return s.guardando; }
      if (s.reloj) { cancelar(s.reloj); s.reloj = null; }
      const W = mio();
      if (W === s.base) { ponerEstado('guardado'); return Promise.resolve(true); }
      if (!forzar && frena(W)) { ponerEstado('freno'); avisar('freno'); return Promise.resolve(false); }
      ponerEstado('guardando');
      const esperado = s.base;
      const huellaEsperada = s.huella;
      const tarea = (async () => {
        let r;
        try { r = await op.puente.guardar(W, huellaEsperada); } catch (e) { r = { ok: false, codigo: (e && e.codigo) || 'error', error: e && e.message }; }
        let otro = false;
        if (r && r.ok && r.escrito === false) {
          // sin intercambio (un disco que no lo admite): el disco tenía otra cosa y no se escribió. Se junta y se reintenta
          s.guardando = null;
          incorporar(r.apartado, r.huellaApartado);
          s.guardando = tarea;
          otro = true;
        } else if (r && r.ok) {
          recordar(W, r.huella);
          s.base = W;
          s.huella = r.huella;
          if (r.cambiado) { s.carreras++; incorporar(r.apartado, r.huellaApartado, { preferida: esperado, enDisco: false }); otro = true; }
          avisar('guardado', { bytes: W.length, carrera: !!r.cambiado });
        } else if (r && r.codigo === 'falta') {
          alFaltar();
        } else {
          ponerEstado('error');
          avisar('error', { error: (r && r.error) || 'No se ha podido guardar' });
        }
        s.guardando = null;
        while (s.cola.length) { const c = s.cola.shift(); incorporar(c.texto, c.huella); otro = true; }
        if (s.falta) return false;
        if (s.estado === 'error') { programarGuardado(5000); return false; }
        if (mio() !== s.base) {
          const pronto = s.otraVez || otro;
          s.otraVez = false;
          ponerEstado('sin-guardar');
          programarGuardado(pronto ? Math.min(pausa, 300) : pausa);
          return false;
        }
        ponerEstado('guardado');
        return true;
      })();
      s.guardando = tarea;
      return tarea;
    }

    /** Guarda hasta que el disco quede igual que el Editor (al salir, al cerrar la pestaña). true si lo consigue */
    async function guardarTodo() {
      for (let i = 0; i < 6; i++) {
        if (s.base == null) return true;
        if (s.falta) return mio() === s.base;
        if (s.guardando) { await s.guardando; continue; }
        if (mio() === s.base) return true;
        const ok = await guardar({ forzar: false });
        if (!ok && (s.estado === 'freno' || s.estado === 'error')) return false;
      }
      return mio() === s.base;
    }

    /** Usa la versión del agente de un choque: busca tu trozo con lo que lo rodeaba y lo cambia. false si ya no está igual */
    function usarSuya(id) {
      const k = s.choques.findIndex((c) => c.id === id);
      if (k < 0) return false;
      const c = s.choques[k];
      const t = mio();
      let desde = -1;
      const conContexto = c.antes + c.mio + c.despues;
      const i = conContexto ? t.indexOf(conContexto) : -1;
      if (i >= 0 && t.indexOf(conContexto, i + 1) < 0) desde = i + c.antes.length;
      else if (c.mio) {
        const j = t.indexOf(c.mio);
        if (j >= 0 && t.indexOf(c.mio, j + 1) < 0) desde = j;
      } else {
        // tu versión era vacía: se busca el sitio por lo que lo rodeaba
        const j = t.indexOf(c.antes + c.despues);
        if (j >= 0 && c.antes + c.despues && t.indexOf(c.antes + c.despues, j + 1) < 0) desde = j + c.antes.length;
      }
      if (desde < 0) return false;
      const nuevo = t.slice(0, desde) + c.suyo + t.slice(desde + c.mio.length);
      op.editor.poner(nuevo, [{ desde, hasta: desde + c.mio.length, texto: c.suyo }]);
      s.choques.splice(k, 1);
      avisar('choques', { lista: s.choques.slice() });
      alEscribir();
      return true;
    }

    function descartar(id) {
      const k = s.choques.findIndex((c) => c.id === id);
      if (k < 0) return false;
      s.choques.splice(k, 1);
      avisar('choques', { lista: s.choques.slice() });
      return true;
    }

    function cerrar() {
      if (s.reloj) { cancelar(s.reloj); s.reloj = null; }
      s.base = null;
      ponerEstado('cerrado');
    }

    return {
      abrir, alEscribir, alDisco, alFaltar, guardar, guardarTodo, usarSuya, descartar, cerrar,
      pendiente: () => s.base != null && mio() !== s.base,
      estado: () => s.estado,
      choques: () => s.choques.slice(),
      cuentas: () => ({ carreras: s.carreras, juntados: s.juntados, choques: s.choques.length }),
      // para las pruebas
      _s: s,
    };
  }

  return { ediciones, fusionar, coste, aplicar, mover, completo, crear, lineas, PAUSA: 1500, RECORDAR: 12 };
});
