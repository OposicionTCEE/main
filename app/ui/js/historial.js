// Historial de un tema en el editor (main/APP.md §17): el botón de la rama, junto a «Limpio · LaTeX», despliega los guardados del
// tema (git, por la envoltura: TCEE.swift, gitHistorial) agrupados por día y por sesión de trabajo (guardados seguidos, con menos de
// 45 minutos entre uno y otro), con quién los hizo («Tú» o «Claude») y qué apartados tocaron. Al pulsar una sesión, el tema se ve
// con lo que cambió en ella: lo nuevo en verde, lo quitado tachado en rojo y, en lo cambiado, las palabras (gitVersion: el main.tex
// justo antes de la sesión y al acabarla). En las sesiones con los dos autores, cada trozo cambiado dice de quién es (gitAutoria).
// Se ve en el modo del editor: en «Limpio», el tema pintado; en «LaTeX», el LaTeX con lo cambiado (y cambiar de modo cambia la vista).
// Solo lee: recuperar una versión llegará cuando la app pueda guardar.
'use strict';
window.HistorialTema = (() => {
  const { esc, Documento } = window.LatexHTML;
  const HUECO = 45 * 60 * 1000;                        // más que esto sin guardar: otra sesión
  const FIABLE = new Date(2026, 9, 14, 14, 7).getTime(); // desde aquí la autoría es fiable (main/AUTORIA.md §1)
  const ANCHO_CON_MARGEN = 1000;
  const trazo = (d) => `<svg viewBox="0 0 24 24" width="17" height="17" aria-hidden="true" fill="none" stroke="currentColor" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round">${d}</svg>`;
  const ICONO = trazo('<circle cx="7" cy="5.5" r="2.2"/><circle cx="7" cy="18.5" r="2.2"/><circle cx="17" cy="7.5" r="2.2"/><path d="M7 7.7v8.6"/><path d="M17 9.7c0 4.3-4.4 4.6-8.6 7.1"/>');

  const historias = new Map();   // carpeta del tema → {commits, sesiones, cuando}
  const textos = new Map();      // 'sha' o 'sha^' → promesa de {texto, existe}
  const paginas = new WeakMap(); // página del tema en el editor → {ctx, lista, capa, sesion, vista, ...}

  // ---------------------------------------------------------------- git, por la envoltura
  async function leerHistoria(carpeta, forzar) {
    const h = historias.get(carpeta);
    if (h && !forzar && Date.now() - h.cuando < 60 * 1000) return h;
    const r = await window.Nativo.pedir('gitHistorial', { carpeta, max: 3000 }, 90000);
    const commits = leerLog(r.texto || '');
    const nueva = { commits, sesiones: agrupar(commits), cuando: Date.now() };
    // lo ya calculado de cada sesión (resumen del cambio) se conserva si la sesión no ha cambiado
    if (h) {
      const antes = new Map(h.sesiones.map((s) => [`${s.primero}|${s.ultimo}`, s]));
      for (const s of nueva.sesiones) { const v = antes.get(`${s.primero}|${s.ultimo}`); if (v && v.cambio) s.cambio = v.cambio; }
    }
    historias.set(carpeta, nueva);
    return nueva;
  }

  /** El texto de «git log --format=%x1e%H%x1f%an%x1f%ct%x1f%s --numstat» */
  function leerLog(texto) {
    return texto.split('\x1e').filter((x) => x.trim()).map((reg) => {
      const lineas = reg.split('\n');
      const [sha, autor, ct, ...resto] = lineas[0].split('\x1f');
      const ficheros = [];
      for (const l of lineas.slice(1)) {
        const m = /^(\d+|-)\t(\d+|-)\t(.+)$/.exec(l);
        if (m) ficheros.push({ mas: m[1] === '-' ? 0 : Number(m[1]), menos: m[2] === '-' ? 0 : Number(m[2]), ruta: m[3] });
      }
      return { sha: sha.trim(), autor: (autor || '').trim(), t: Number(ct) * 1000, asunto: resto.join('\x1f').trim(), ficheros };
    }).filter((c) => /^[0-9a-f]{40}$/.test(c.sha));
  }

  /** Sesiones: guardados seguidos con menos de HUECO entre uno y otro; la más reciente primero */
  function agrupar(commits) {
    const orden = commits.slice().sort((a, b) => a.t - b.t);
    const sesiones = [];
    let s = null;
    for (const c of orden) {
      if (!s || c.t - s.fin > HUECO) { s = { commits: [], ini: c.t, fin: c.t }; sesiones.push(s); }
      s.commits.push(c);
      s.fin = c.t;
    }
    for (const x of sesiones) resumir(x);
    return sesiones.reverse();
  }

  /** Los mensajes que dicen algo (los de cada guardado automático, no: main/AUTORIA.md, «Mensajes de los guardados») */
  function asuntoPropio(a) {
    if (/^Claude: (edición de .+|cambios hechos (con una orden|desde la nube)|figuras y código de figuras) \([^)]*\)$/.test(a)) return null;
    if (/^Marcelo: cambios propios/.test(a) || /^Cambios del \d{4}-\d{2}-\d{2}/.test(a)) return null;
    const t = a.replace(/^Claude:\s*/, '').replace(/\s*\((\s*[34]\.[AB]\.\d+)+\s*\)$/, '').replace(/^[34]\.[AB]\.\d+,\s*/, '');
    return t ? t.charAt(0).toUpperCase() + t.slice(1) : null;
  }

  function resumir(s) {
    s.primero = s.commits[0].sha;
    s.ultimo = s.commits[s.commits.length - 1].sha;
    s.autores = new Map();
    s.mas = 0;
    s.menos = 0;
    s.texto = false;
    s.figuras = new Set();
    s.asuntos = [];
    s.shas = new Map();
    for (const c of s.commits) {
      s.autores.set(c.autor, (s.autores.get(c.autor) || 0) + 1);
      s.shas.set(c.sha, c.autor);
      for (const f of c.ficheros) {
        if (/(^|\/)main\.tex$/.test(f.ruta)) { s.mas += f.mas; s.menos += f.menos; s.texto = true; } else s.figuras.add(f.ruta.split('/').pop().replace(/\}$/, ''));
      }
      const a = asuntoPropio(c.asunto);
      if (a && !s.asuntos.includes(a)) s.asuntos.push(a);
    }
  }

  function texto(ctx, sha, padre) {
    const clave = `${sha}${padre ? '^' : ''}`;
    if (!textos.has(clave)) {
      const p = window.Nativo.pedir('gitVersion', { ruta: `${ctx.carpeta}/main.tex`, sha, padre: !!padre }, 60000)
        .then((r) => ({ texto: r.texto || '', existe: r.existe !== false }));
      p.catch(() => textos.delete(clave));
      textos.set(clave, p);
    }
    return textos.get(clave);
  }

  /** Quién (de los autores de la sesión) escribió cada línea del main.tex al acabarla: [línea] → autor o undefined */
  async function autoriaLineas(ctx, s) {
    if (s.lineas) return s.lineas;
    const r = await window.Nativo.pedir('gitAutoria', { ruta: `${ctx.carpeta}/main.tex`, primero: s.primero, ultimo: s.ultimo }, 90000);
    const lineas = [];
    for (const l of String(r.texto || '').split('\n')) {
      const m = /^([0-9a-f]{40}) \d+ (\d+) (\d+)$/.exec(l);
      if (!m) continue;
      const autor = s.shas.get(m[1]);
      if (!autor) continue;
      for (let k = Number(m[2]), fin = k + Number(m[3]); k < fin; k++) lineas[k] = autor;
    }
    s.lineas = lineas;
    return lineas;
  }

  // ---------------------------------------------------------------- diferencias (Myers)
  /**
   * Diferencias entre dos listas: [['=', i, j] | ['-', i, -1] | ['+', -1, j]], en orden. null si pasan de «tope» pasos
   * (cambios enormes: quien llama lo trata como «todo nuevo»). Recorta antes lo común del principio y del final.
   */
  function diferencias(a, b, tope = 1500) {
    const n = a.length;
    const m = b.length;
    let p = 0;
    while (p < n && p < m && a[p] === b[p]) p++;
    let s = 0;
    while (s < n - p && s < m - p && a[n - 1 - s] === b[m - 1 - s]) s++;
    const N = n - p - s;
    const M = m - p - s;
    const ops = [];
    for (let i = 0; i < p; i++) ops.push(['=', i, i]);
    if (!N || !M) {
      for (let i = 0; i < N; i++) ops.push(['-', p + i, -1]);
      for (let j = 0; j < M; j++) ops.push(['+', -1, p + j]);
    } else {
      const MAX = N + M;
      const off = MAX + 1;
      const v = new Int32Array(2 * MAX + 3);
      const traza = [];
      let hecho = false;
      for (let d = 0; d <= MAX && !hecho; d++) {
        if (d > tope) return null;
        traza.push(v.slice(off - d - 1, off + d + 2));
        for (let k = -d; k <= d; k += 2) {
          let x = (k === -d || (k !== d && v[off + k - 1] < v[off + k + 1])) ? v[off + k + 1] : v[off + k - 1] + 1;
          let y = x - k;
          while (x < N && y < M && a[p + x] === b[p + y]) { x++; y++; }
          v[off + k] = x;
          if (x >= N && y >= M) { hecho = true; break; }
        }
      }
      const medio = [];
      let x = N;
      let y = M;
      for (let d = traza.length - 1; d >= 0; d--) {
        const w = traza[d];
        const en = (k) => w[k + d + 1];
        const k = x - y;
        const kp = (k === -d || (k !== d && en(k - 1) < en(k + 1))) ? k + 1 : k - 1;
        const xp = en(kp);
        const yp = xp - kp;
        while (x > xp && y > yp) { medio.push(['=', p + x - 1, p + y - 1]); x--; y--; }
        if (d > 0) medio.push(x === xp ? ['+', -1, p + y - 1] : ['-', p + x - 1, -1]);
        x = xp;
        y = yp;
      }
      medio.reverse();
      for (const o of medio) ops.push(o);
    }
    for (let i = 0; i < s; i++) ops.push(['=', n - s + i, m - s + i]);
    return ops;
  }

  const palabrasDe = (src) => (String(src).toLowerCase().match(/[\p{L}\p{N}]+/gu) || []);
  /** Parecido entre dos trozos de LaTeX (0–1): palabras en común */
  function parecido(x, y) {
    const a = palabrasDe(x);
    const b = palabrasDe(y);
    if (!a.length && !b.length) return 1;
    const cuenta = new Map();
    for (const w of a) cuenta.set(w, (cuenta.get(w) || 0) + 1);
    let comun = 0;
    for (const w of b) { const c = cuenta.get(w); if (c) { comun++; cuenta.set(w, c - 1); } }
    return (2 * comun) / (a.length + b.length);
  }

  /** En un tramo de quitados y nuevos seguidos, qué quitado es la versión anterior de qué nuevo (en orden) */
  function emparejar(quitados, nuevos, A, B) {
    const pares = [];
    let j0 = 0;
    for (let a = 0; a < quitados.length; a++) {
      const ba = A.bloques[quitados[a]];
      let mejor = -1;
      let umbral = quitados.length === 1 && nuevos.length === 1 ? 0.15 : 0.42;
      for (let j = j0; j < Math.min(nuevos.length, j0 + 10); j++) {
        const bb = B.bloques[nuevos[j]];
        if (ba.tipo !== bb.tipo) continue;
        const s = parecido(ba.src, bb.src);
        if (s > umbral) { umbral = s; mejor = j; }
      }
      if (mejor >= 0) { pares.push([a, mejor]); j0 = mejor + 1; }
    }
    return pares;
  }

  /**
   * Lo que cambió entre dos versiones del main.tex: los trozos en orden («=», «-», «+» y «~», cambiado), cuántos y en qué apartados.
   * Sin pintar (rápido: sirve para la lista); asegurarPintado lo pinta cuando se va a enseñar.
   */
  function comparar(antes, despues, ctx) {
    const op = { base: ctx.base, notas: ctx.notas };
    const A = new Documento(antes, op).resumen();
    const B = new Documento(despues, op).resumen();
    let ops = diferencias(A.bloques.map((b) => b.src), B.bloques.map((b) => b.src));
    if (!ops) ops = [...A.bloques.map((x, i) => ['-', i, -1]), ...B.bloques.map((x, j) => ['+', -1, j])];
    const items = [];
    for (let k = 0; k < ops.length;) {
      if (ops[k][0] === '=') { items.push({ t: '=', i: ops[k][1], j: ops[k][2] }); k++; continue; }
      const q = [];
      const nu = [];
      while (k < ops.length && ops[k][0] !== '=') { if (ops[k][0] === '-') q.push(ops[k][1]); else nu.push(ops[k][2]); k++; }
      const pares = emparejar(q, nu, A, B);
      let a0 = 0;
      let b0 = 0;
      for (const [a, b] of [...pares, [q.length, nu.length]]) {
        for (; a0 < a; a0++) items.push({ t: '-', i: q[a0] });
        for (; b0 < b; b0++) items.push({ t: '+', j: nu[b0] });
        if (a < q.length) { items.push({ t: '~', i: q[a], j: nu[b] }); a0 = a + 1; b0 = b + 1; }
      }
    }
    const cuenta = { nuevos: 0, cambiados: 0, quitados: 0 };
    for (const it of items) { if (it.t === '+') cuenta.nuevos++; else if (it.t === '-') cuenta.quitados++; else if (it.t === '~') cuenta.cambiados++; }
    const preambulo = A.antes !== B.antes;
    const final = A.cola + A.despues !== B.cola + B.despues;
    return { A, B, items, cuenta, preambulo, final, apartados: apartados(A, B, items), pintado: false };
  }

  function asegurarPintado(m) {
    if (m.pintado) return;
    m.A.render();
    m.B.render();
    m.pintado = true;
  }

  /** El apartado (número o título) en el que está cada trozo de un documento */
  function mapaApartados(doc) {
    const nodos = [];
    const recorrer = (n, anexo) => { nodos.push({ ...n, anexo: anexo || n.anexo }); for (const h of n.hijos) recorrer(h, anexo || n.anexo); };
    for (const n of doc.indice || []) recorrer(n, false);
    nodos.sort((x, y) => x.i - y.i);
    const corto = (t) => (t.length > 28 ? `${t.slice(0, 27)}…` : t);
    return (i) => {
      const b = doc.bloques[i];
      if (b && b.tipo === 'orden' && b.nombre === 'modificaciones') return 'Modificaciones';
      if (b && b.tipo === 'orden' && b.nombre === 'puntosclave') return 'Puntos clave';
      let n = null;
      for (const x of nodos) { if (x.i <= i) n = x; else break; }
      if (!n) return 'el principio';
      if (n.biblio) return 'Bibliografía';
      if (n.numero) return n.anexo ? `Anexo ${n.numero}` : n.numero;
      return corto(n.titulo);
    };
  }

  function apartados(A, B, items) {
    const enA = mapaApartados(A);
    const enB = mapaApartados(B);
    const vistos = [];
    for (const it of items) {
      if (it.t === '=') continue;
      const x = it.t === '-' ? enA(it.i) : enB(it.j);
      if (!vistos.includes(x)) vistos.push(x);
    }
    return vistos;
  }

  // ---------------------------------------------------------------- las palabras que cambian dentro de un trozo
  /** Las palabras y signos de un trozo ya pintado; las fórmulas, imágenes y números de nota, cada una como una sola */
  function fichas(raiz) {
    const out = [];
    const caminar = (nodo) => {
      for (let c = nodo.firstChild; c; c = c.nextSibling) {
        if (c.nodeType === 3) {
          const re = /[\p{L}\p{N}]+|[^\s\p{L}\p{N}]/gu;
          let m;
          while ((m = re.exec(c.nodeValue))) out.push({ k: m[0], nodo: c, ini: m.index, fin: m.index + m[0].length });
        } else if (c.nodeType === 1) {
          const cl = c.classList;
          if (cl.contains('mk')) continue;   // las marcas de LaTeX, ocultas
          if (cl.contains('katex')) { const an = c.querySelector('annotation'); out.push({ k: `∑${an ? an.textContent : c.textContent}`, el: c }); continue; }
          if (cl.contains('ed-llamada') || cl.contains('ed-margen-num')) { out.push({ k: '¹', el: c }); continue; }   // su número cambia si se añade otra nota
          if (c.tagName === 'IMG') { out.push({ k: `img:${c.getAttribute('src') || ''}`, el: c }); continue; }
          caminar(c);
        }
      }
    };
    caminar(raiz);
    return out;
  }

  const plantilla = (html) => { const t = document.createElement('template'); t.innerHTML = html; return t.content; };

  /**
   * El trozo nuevo con lo que cambió respecto al viejo: <ins> lo nuevo, <del> lo quitado (con su formato).
   * null si son demasiado distintos para leerlo así (entonces se enseña el viejo tachado y el nuevo entero).
   */
  function marcarPalabras(htmlViejo, htmlNuevo) {
    const viejo = plantilla(htmlViejo);
    const nuevo = plantilla(htmlNuevo);
    const fa = fichas(viejo);
    const fb = fichas(nuevo);
    const ops = diferencias(fa.map((f) => f.k), fb.map((f) => f.k), 1200);
    if (!ops) return null;
    const iguales = ops.filter((o) => o[0] === '=').length;
    const total = Math.max(fa.length, fb.length);
    if (total > 6 && iguales / total < 0.35) return null;
    if (iguales === fa.length && iguales === fb.length) return { html: htmlNuevo, soloLatex: true };
    // qué se quita (agrupado, delante de la ficha nueva que le sigue) y qué se añade
    const quitados = new Map();   // índice de la ficha nueva delante de la que va → [índices de fichas viejas]
    const nuevas = new Set();
    let siguiente = 0;
    for (const [t, i, j] of ops) {
      if (t === '=') siguiente = j + 1;
      else if (t === '+') { nuevas.add(j); siguiente = j + 1; } else {
        if (!quitados.has(siguiente)) quitados.set(siguiente, []);
        quitados.get(siguiente).push(i);
      }
    }
    // cambios por nodo de texto: rodear [ini, fin) de <ins> o meter un <del> en una posición
    const porNodo = new Map();
    const anotar = (nodo, x) => { if (!porNodo.has(nodo)) porNodo.set(nodo, []); porNodo.get(nodo).push(x); };
    // lo añadido: fichas seguidas en el mismo nodo, juntas
    for (let j = 0; j < fb.length; j++) {
      if (!nuevas.has(j)) continue;
      const f = fb[j];
      if (f.el) { f.el.classList.add('hd-ins-el'); continue; }
      let fin = j;
      while (fin + 1 < fb.length && nuevas.has(fin + 1) && fb[fin + 1].nodo === f.nodo) fin++;
      anotar(f.nodo, { tipo: 'ins', pos: f.ini, fin: fb[fin].fin });
      j = fin;
    }
    // lo quitado: una copia del trozo viejo (con su negrita, cursiva o fórmula), tachada
    for (const [j, lista] of quitados) {
      const grupos = [];
      for (const i of lista) { const g = grupos[grupos.length - 1]; if (g && g[g.length - 1] === i - 1) g.push(i); else grupos.push([i]); }
      for (const g of grupos) {
        const del = document.createElement('del');
        del.className = 'hd-del';
        const r = document.createRange();
        const x = fa[g[0]];
        const y = fa[g[g.length - 1]];
        if (x.el) r.setStartBefore(x.el); else r.setStart(x.nodo, x.ini);
        if (y.el) r.setEndAfter(y.el); else r.setEnd(y.nodo, y.fin);
        del.appendChild(r.cloneContents());
        for (const m of del.querySelectorAll('.ed-margen')) m.classList.add('hd-margen-quitada');
        const destino = fb[j];
        if (!destino) {
          const ult = fb[fb.length - 1];
          if (!ult) nuevo.appendChild(del);
          else if (ult.el) ult.el.after(document.createTextNode(' '), del);
          else anotar(ult.nodo, { tipo: 'del', pos: ult.fin, el: del, espacio: true });
        } else if (destino.el) destino.el.before(del, document.createTextNode(' '));
        else anotar(destino.nodo, { tipo: 'del', pos: destino.ini, el: del, espacio: false });
      }
    }
    for (const [nodo, cambios] of porNodo) {
      // de atrás adelante: así las posiciones de lo que falta por hacer siguen valiendo; en la misma posición, primero el <ins>
      cambios.sort((a, b) => b.pos - a.pos || (a.tipo === 'ins' ? -1 : 1));
      for (const c of cambios) {
        if (c.tipo === 'ins') {
          const medio = nodo.splitText(c.pos);
          medio.splitText(c.fin - c.pos);
          const ins = document.createElement('ins');
          ins.className = 'hd-ins';
          medio.parentNode.insertBefore(ins, medio);
          ins.appendChild(medio);
        } else {
          const resto = nodo.splitText(c.pos);
          resto.parentNode.insertBefore(c.el, resto);
          resto.parentNode.insertBefore(document.createTextNode(c.espacio ? '' : ' '), resto);
          if (c.espacio) c.el.before(document.createTextNode(' '));
        }
      }
    }
    const caja = document.createElement('div');
    caja.appendChild(nuevo);
    return { html: caja.innerHTML, soloLatex: false };
  }

  /** El LaTeX de un trozo con lo quitado y lo añadido marcados (para «Ver el LaTeX», los cambios que no se ven en el texto y «LaTeX») */
  function latexMarcado(viejo, nuevo, color) {
    const pinta = color ? (t) => resaltar(t) : esc;
    const trozos = (s) => String(s).match(/\\[A-Za-z]+|[\p{L}\p{N}]+|\s+|[^\s\p{L}\p{N}]/gu) || [];
    const a = trozos(viejo);
    const b = trozos(nuevo);
    const ops = diferencias(a, b, 2000);
    if (!ops) return `<del class="hd-del">${pinta(viejo)}</del><ins class="hd-ins">${pinta(nuevo)}</ins>`;
    let html = '';
    let tipo = null;
    let buf = '';
    const vaciar = () => { if (buf) html += tipo === '=' ? pinta(buf) : `<${tipo === '-' ? 'del' : 'ins'} class="hd-${tipo === '-' ? 'del' : 'ins'}">${pinta(buf)}</${tipo === '-' ? 'del' : 'ins'}>`; buf = ''; };
    for (const [t, i, j] of ops) {
      if (t !== tipo) { vaciar(); tipo = t; }
      buf += t === '+' ? b[j] : a[i];
    }
    vaciar();
    return html;
  }

  /** Líneas (preámbulo, final del fichero) con lo quitado y lo añadido, y dos de contexto */
  function lineasMarcadas(viejo, nuevo) {
    const a = viejo.split('\n');
    const b = nuevo.split('\n');
    const ops = diferencias(a, b, 2000) || [...a.map((x, i) => ['-', i, -1]), ...b.map((x, j) => ['+', -1, j])];
    const cerca = new Set();
    ops.forEach((o, k) => { if (o[0] !== '=') for (let d = -2; d <= 2; d++) cerca.add(k + d); });
    let html = '';
    let salto = false;
    ops.forEach((o, k) => {
      if (!cerca.has(k)) { if (!salto) { html += '<span class="hd-l-salto">…</span>\n'; salto = true; } return; }
      salto = false;
      const t = o[0] === '+' ? b[o[2]] : a[o[1]];
      html += o[0] === '=' ? `<span class="hd-l">${esc(t)}</span>\n` : `<span class="hd-l hd-l-${o[0] === '+' ? 'ins' : 'del'}">${esc(t)}</span>\n`;
    });
    return html;
  }

  // ---------------------------------------------------------------- fechas y nombres
  const hora = (t) => new Date(t).toLocaleTimeString('es-ES', { hour: '2-digit', minute: '2-digit' });
  function dia(t) {
    const d = new Date(t);
    const hoy = new Date();
    const cero = (x) => new Date(x.getFullYear(), x.getMonth(), x.getDate()).getTime();
    const dif = Math.round((cero(hoy) - cero(d)) / 86400000);
    if (dif === 0) return 'Hoy';
    if (dif === 1) return 'Ayer';
    const s = d.toLocaleDateString('es-ES', { weekday: 'long', day: 'numeric', month: 'long', ...(d.getFullYear() !== hoy.getFullYear() ? { year: 'numeric' } : {}) });
    return s.charAt(0).toUpperCase() + s.slice(1);
  }
  const tramo = (s) => (hora(s.ini) === hora(s.fin) ? hora(s.ini) : `${hora(s.ini)}–${hora(s.fin)}`);
  function quien(autor) {
    if (autor === 'Claude') return 'Claude';
    const u = window.GitHub && window.GitHub.usuario();
    return !u || u === autor ? 'Tú' : autor;
  }
  function lista(xs) {
    const l = xs.filter(Boolean);
    return l.length <= 1 ? (l[0] || '') : `${l.slice(0, -1).join(', ')} y ${l[l.length - 1]}`;
  }
  const guardados = (n) => `${n} ${n === 1 ? 'guardado' : 'guardados'}`;
  /** «el apartado 2.1», «los apartados 2.1 y 2.3», «2.1, Anexo I y 3 más» */
  function donde(ap, max) {
    if (!ap.length) return '';
    const l = ap.length > max ? [...ap.slice(0, max - 1), `${ap.length - (max - 1)} más`] : ap;
    if (ap.every((x) => /^\d+(\.\d+)*$/.test(x))) return `${ap.length === 1 ? 'el apartado' : 'los apartados'} ${lista(l)}`;
    return lista(l);
  }
  function autoresHtml(s) {
    return [...s.autores].sort((a, b) => b[1] - a[1]).map(([a, n]) => `<span class="hd-quien hd-quien-${quien(a) === 'Claude' ? 'claude' : 'tu'}">${esc(quien(a))}</span>`
      + `<span class="hd-n" title="${guardados(n)}">${n}</span>`).join('');
  }
  /** Lo que cambió, en una línea: «7 cambios en 2.1, 2.3 y Anexo I» (si ya se ha calculado) o las líneas tocadas */
  function queCambio(s) {
    const partes = [];
    if (s.cambio) {
      const c = s.cambio;
      const n = c.cuenta.nuevos + c.cuenta.cambiados + c.cuenta.quitados;
      if (c.nuevoTema) partes.push('Tema nuevo');
      else if (n) {
        const ap = donde(c.apartados, 4);
        partes.push(`${n} ${n === 1 ? 'cambio' : 'cambios'}${ap ? ` en ${ap}` : ''}`);
      } else if (c.preambulo || c.final) partes.push('Cambios fuera del texto (preámbulo)');
      else if (s.texto) partes.push('El texto quedó igual');
    } else if (s.texto) partes.push(`+${s.mas} −${s.menos} líneas`);
    if (s.figuras.size) partes.push(s.texto ? `${s.figuras.size} ${s.figuras.size === 1 ? 'figura' : 'figuras'}` : `Solo figuras: ${[...s.figuras].slice(0, 2).join(', ')}${s.figuras.size > 2 ? '…' : ''}`);
    return partes.join(' · ');
  }

  // ---------------------------------------------------------------- la lista (se despliega bajo el botón)
  function estado(pagina) {
    if (!paginas.has(pagina)) paginas.set(pagina, { lista: null, capa: null, i: -1, vista: 'cambios', modo: 'limpio', pedido: 0 });
    return paginas.get(pagina);
  }

  function boton() {
    const k = window.Comandos ? window.Comandos.tecla('editor.historial') : '';
    return `<button type="button" class="ed-historial" data-accion="historial" aria-haspopup="true" aria-expanded="false" title="Historial del tema${k ? ` (${k})` : ''}" aria-label="Historial del tema">${ICONO}</button>`;
  }

  function alternar(ctx) {
    const h = estado(ctx.pagina);
    h.ctx = ctx;
    if (h.lista) { cerrarLista(ctx.pagina); return; }
    abrirLista(ctx);
  }

  function abrirLista(ctx) {
    const h = estado(ctx.pagina);
    h.ctx = ctx;
    const zona = ctx.pagina.querySelector('.ed-zona');
    const b = ctx.pagina.querySelector('.ed-historial');
    const lista = document.createElement('div');
    lista.className = 'hd-lista';
    lista.setAttribute('role', 'dialog');
    lista.setAttribute('aria-label', `Historial del tema ${ctx.codigo}`);
    lista.style.left = `${Math.max(8, b.offsetLeft - 8)}px`;
    lista.style.top = `${ctx.pagina.querySelector('.ed-barra').offsetHeight + 4}px`;
    lista.innerHTML = `<div class="hd-lista-cab"><p class="hd-lista-titulo">Historial de ${esc(ctx.codigo)}</p><p class="hd-lista-sub" aria-live="polite">Leyendo los guardados…</p></div><div class="hd-lista-cuerpo" role="listbox" aria-label="Sesiones"></div>`;
    zona.appendChild(lista);
    h.lista = lista;
    b.setAttribute('aria-expanded', 'true');
    lista.addEventListener('click', (ev) => {
      ev.stopPropagation();
      const f = ev.target.closest && ev.target.closest('[data-hd-sesion]');
      if (f) abrirSesion(ctx, Number(f.dataset.hdSesion));
      const r = ev.target.closest && ev.target.closest('[data-hd="reintentar"]');
      if (r) { cerrarLista(ctx.pagina); abrirLista(ctx); }
    });
    // ↑ ↓ por las sesiones, Intro abre, Esc cierra; el resto de teclas (⌘W, ⌘Y…) siguen su camino hasta el editor
    lista.addEventListener('keydown', (ev) => {
      const filas = [...lista.querySelectorAll('[data-hd-sesion]')];
      const k = filas.indexOf(document.activeElement);
      let usada = true;
      if (ev.key === 'ArrowDown' || ev.key === 'ArrowUp') {
        const x = filas[Math.max(0, Math.min(filas.length - 1, k + (ev.key === 'ArrowDown' ? 1 : -1)))] || filas[0];
        if (x) x.focus();
      } else if (ev.key === 'Enter' && k >= 0) abrirSesion(ctx, Number(filas[k].dataset.hdSesion));
      else if (ev.key === 'Escape') { cerrarLista(ctx.pagina); b.focus(); } else usada = false;
      if (usada) { ev.preventDefault(); ev.stopPropagation(); }
    });
    setTimeout(() => {
      if (h.lista !== lista) return;
      h.fuera = (ev) => { if (h.lista === lista && !lista.contains(ev.target) && !(ev.target.closest && ev.target.closest('.ed-historial'))) cerrarLista(ctx.pagina); };
      document.addEventListener('mousedown', h.fuera);
    }, 0);
    cargarLista(ctx);
  }

  function cerrarLista(pagina) {
    const h = paginas.get(pagina);
    if (!h || !h.lista) return;
    h.lista.remove();
    h.lista = null;
    if (h.fuera) { document.removeEventListener('mousedown', h.fuera); h.fuera = null; }
    const b = pagina.querySelector('.ed-historial');
    if (b) b.setAttribute('aria-expanded', String(!!h.capa));
  }

  async function cargarLista(ctx) {
    const h = estado(ctx.pagina);
    const lista = h.lista;
    const sub = lista.querySelector('.hd-lista-sub');
    const cuerpo = lista.querySelector('.hd-lista-cuerpo');
    if (!window.Nativo || !window.Nativo.disponible()) { sub.textContent = 'El historial necesita la app: en un navegador no hay git.'; return; }
    let hist;
    try { hist = await leerHistoria(ctx.carpeta); } catch (e) {
      if (h.lista !== lista) return;
      sub.innerHTML = e.codigo === 'op' ? 'La app instalada no sabe leer el historial: reinstálala con la tarea «Instalar o actualizar la app TCEE» de VS Code.'
        : `No he podido leer el historial: ${esc(e.message || e)} <button type="button" class="hd-enlace" data-hd="reintentar">Reintentar</button>`;
      return;
    }
    if (h.lista !== lista) return;
    h.hist = hist;
    const n = hist.sesiones.length;
    if (!n) { sub.textContent = 'Este tema aún no tiene guardados en git.'; return; }
    sub.textContent = `${hist.commits.length} ${hist.commits.length === 1 ? 'guardado' : 'guardados'} en ${n} ${n === 1 ? 'sesión' : 'sesiones'}`;
    pintarLista(ctx);
    const primera = cuerpo.querySelector('[data-hd-sesion]');
    if (primera) primera.focus({ preventScroll: true });
    // lo que cambió en las más recientes, poco a poco (cada una, dos versiones del tema)
    for (const s of hist.sesiones.slice(0, 6)) {
      if (h.lista !== lista) return;
      if (!s.cambio && s.texto) {
        try { await calcular(ctx, s); } catch { /* se queda con las líneas */ }
        const fila = lista.querySelector(`[data-hd-sesion="${hist.sesiones.indexOf(s)}"] .hd-que`);
        if (fila) fila.textContent = queCambio(s);
      }
    }
  }

  function pintarLista(ctx) {
    const h = estado(ctx.pagina);
    const cuerpo = h.lista.querySelector('.hd-lista-cuerpo');
    let html = '';
    let diaPrevio = '';
    let avisado = false;
    h.hist.sesiones.forEach((s, k) => {
      if (!avisado && s.fin < FIABLE) {
        avisado = true;
        html += '<p class="hd-aviso-autoria">Antes del 14 de octubre de 2026, lo que escribió Claude figura a tu nombre.</p>';
      }
      const d = dia(s.ini);
      if (d !== diaPrevio) { html += `<p class="hd-dia">${esc(d)}</p>`; diaPrevio = d; }
      html += `<button type="button" class="hd-fila${k === h.i ? ' actual' : ''}" role="option" aria-selected="${k === h.i}" data-hd-sesion="${k}">`
        + `<span class="hd-fila-linea"><span class="hd-hora">${esc(tramo(s))}</span><span class="hd-autores">${autoresHtml(s)}</span></span>`
        + `<span class="hd-que">${esc(queCambio(s))}</span>`
        + `${s.asuntos.length ? `<span class="hd-asunto">${esc(s.asuntos.slice(0, 2).join(' · '))}</span>` : ''}</button>`;
    });
    cuerpo.innerHTML = html;
  }

  // ---------------------------------------------------------------- una sesión, dentro del tema
  async function calcular(ctx, s) {
    if (s.cambio) return s.cambio;
    const [antes, despues] = await Promise.all([texto(ctx, s.primero, true), texto(ctx, s.ultimo, false)]);
    const m = comparar(antes.texto, despues.texto, ctx);
    m.nuevoTema = !antes.existe && despues.existe;
    m.sinTexto = !despues.existe;
    m.textoA = antes.texto;
    m.textoB = despues.texto;
    s.cambio = m;
    return m;
  }

  async function abrirSesion(ctx, k) {
    const h = estado(ctx.pagina);
    h.ctx = ctx;
    if (!h.capa) h.modo = ctx.modo === 'latex' ? 'latex' : 'limpio';
    const hist = h.hist || historias.get(ctx.carpeta);
    if (!hist || !hist.sesiones[k]) return;
    h.hist = hist;
    h.i = k;
    cerrarLista(ctx.pagina);
    const cuerpo = ctx.pagina.querySelector('.ed-cuerpo');
    if (!h.capa) {
      h.capa = document.createElement('section');
      h.capa.className = 'hd';
      h.capa.setAttribute('aria-label', 'Historial del tema');
      cuerpo.appendChild(h.capa);
      conectarCapa(ctx, h);
    }
    const b = ctx.pagina.querySelector('.ed-historial');
    if (b) { b.setAttribute('aria-expanded', 'true'); b.classList.add('activo'); }
    const s = hist.sesiones[k];
    const pedido = ++h.pedido;
    pintarCabecera(ctx, h, s);
    const hoja = h.capa.querySelector('.hd-hoja');
    if (!s.cambio) hoja.innerHTML = '<p class="ed-cargando">Leyendo las dos versiones del tema…</p>';
    let m;
    try { m = await calcular(ctx, s); } catch (e) {
      if (pedido === h.pedido) hoja.innerHTML = `<p class="ed-aviso">No he podido leer esta versión: ${esc(e.codigo === 'op' ? 'la app instalada no sabe hacerlo (reinstálala)' : e.message || e)}</p>`;
      return;
    }
    if (pedido !== h.pedido) return;
    pintarCabecera(ctx, h, s);
    pintarHoja(ctx, h, s, true);
    if (s.autores.size > 1 && s.texto && !m.sinTexto) {
      autoriaLineas(ctx, s).then(() => { if (pedido === h.pedido && h.capa) etiquetar(h, s); }).catch(() => {});
    }
  }

  function pintarCabecera(ctx, h, s) {
    const hist = h.hist;
    const k = h.i;
    const quienes = [...s.autores].sort((a, b) => b[1] - a[1]).map(([a, n]) => `${quien(a)} (${guardados(n)})`);
    const m = s.cambio;
    let resumen = '';
    if (m) {
      const c = m.cuenta;
      const n = c.nuevos + c.cambiados + c.quitados;
      const det = [c.cambiados && `${c.cambiados} ${c.cambiados === 1 ? 'cambiado' : 'cambiados'}`, c.nuevos && `${c.nuevos} ${c.nuevos === 1 ? 'nuevo' : 'nuevos'}`,
        c.quitados && `${c.quitados} ${c.quitados === 1 ? 'quitado' : 'quitados'}`].filter(Boolean);
      resumen = m.nuevoTema ? 'Aquí empieza el tema.' : m.sinTexto ? 'Al acabar esta sesión, el tema ya no estaba en esta carpeta.'
        : n ? `${n} ${n === 1 ? 'trozo' : 'trozos'} (${lista(det)})${m.apartados.length ? ` en ${donde(m.apartados, 6)}` : ''}.`
          : s.texto ? 'El texto quedó igual.' : 'No cambió el texto.';
    }
    const figuras = s.figuras.size ? ` Figuras: ${[...s.figuras].slice(0, 4).join(', ')}${s.figuras.size > 4 ? ` y ${s.figuras.size - 4} más` : ''}.` : '';
    const vistas = [['cambios', 'Cambios'], ['todo', 'Entero']];
    if (!h.capa.querySelector('.hd-cab')) {
      h.capa.innerHTML = `<header class="hd-cab">
          <div class="hd-cab-nav">
            <button type="button" class="hd-nav" data-hd="anterior" aria-label="Sesión anterior">‹</button>
            <button type="button" class="hd-nav" data-hd="siguiente" aria-label="Sesión siguiente">›</button>
          </div>
          <div class="hd-cab-texto"><p class="hd-cuando"></p><p class="hd-resumen"></p></div>
          <div class="segmentos hd-vistas" role="radiogroup" aria-label="Qué se ve"></div>
          <button type="button" class="ed-boton hd-cerrar" data-hd="cerrar" title="Esc">Cerrar</button>
        </header>
        <div class="hd-scroll"><article class="ed-hoja hd-hoja"></article>
          <p class="hd-pie">Para recuperar un trozo, cópialo desde aquí. Volver a una versión entera llegará cuando la app pueda guardar; mientras, pídeselo a Claude.</p></div>`;
    }
    const cab = h.capa.querySelector('.hd-cab');
    cab.querySelector('.hd-cuando').innerHTML = `${esc(dia(s.ini))}, ${esc(tramo(s))} <span class="hd-quienes">· ${esc(lista(quienes))}</span>`;
    cab.querySelector('.hd-resumen').textContent = `${resumen}${figuras}${s.asuntos.length ? ` «${s.asuntos.join('» · «')}»` : ''}`.trim();
    cab.querySelector('[data-hd="anterior"]').disabled = k >= hist.sesiones.length - 1;
    cab.querySelector('[data-hd="anterior"]').title = 'Sesión anterior (←)';
    cab.querySelector('[data-hd="siguiente"]').disabled = k <= 0;
    cab.querySelector('[data-hd="siguiente"]').title = 'Sesión siguiente (→)';
    cab.querySelector('.hd-vistas').innerHTML = vistas.map(([v, t]) => `<button type="button" role="radio" data-hd-vista="${v}" aria-checked="${h.vista === v}" aria-pressed="${h.vista === v}">${t}</button>`).join('');
    h.capa.setAttribute('aria-label', `Historial: ${dia(s.ini)}, ${tramo(s)}`);
  }

  /**
   * El tema con lo que cambió en la sesión, según la vista (solo los cambios o entero) y el modo del editor: en «Limpio», pintado
   * (con las palabras cambiadas); en «LaTeX», su LaTeX con lo quitado y lo añadido.
   */
  function pintarHoja(ctx, h, s, arriba) {
    const m = s.cambio;
    const hoja = h.capa.querySelector('.hd-hoja');
    const scroll = h.capa.querySelector('.hd-scroll');
    const latex = h.modo === 'latex';
    if (!latex) {
      try { asegurarPintado(m); } catch (e) { hoja.innerHTML = `<p class="ed-aviso">No he podido pintar esta versión: ${esc(e.message || e)}</p>`; return; }
    }
    hoja.className = latex ? 'hd-hoja hd-fuente' : 'ed-hoja hd-hoja';
    hoja.classList.toggle('con-margen', !latex && scroll.clientWidth >= ANCHO_CON_MARGEN);
    const B = m.B;
    const A = m.A;
    const partes = [];
    const n = m.cuenta.nuevos + m.cuenta.cambiados + m.cuenta.quitados;
    if (m.preambulo || m.final) {
      const det = [];
      if (m.preambulo) det.push(`<p class="hd-fuera-titulo">Preámbulo y datos del tema</p><pre class="hd-lineas">${lineasMarcadas(A.antes, B.antes)}</pre>`);
      if (m.final) det.push(`<p class="hd-fuera-titulo">Final del fichero</p><pre class="hd-lineas">${lineasMarcadas(A.cola + A.despues, B.cola + B.despues)}</pre>`);
      partes.push(`<details class="hd-fuera"${n ? '' : ' open'}><summary>Cambios fuera del texto (en el LaTeX del principio${m.final ? ' o del final' : ''})</summary>${det.join('')}</details>`);
    }
    if (!n) {
      partes.push(`<p class="hd-nada">${s.texto ? 'En esta sesión, el texto del tema no cambió.' : 'En esta sesión no cambió el texto del tema'}${s.figuras.size ? `: solo las figuras (${esc([...s.figuras].join(', '))}).` : '.'}</p>`);
      hoja.innerHTML = partes.join('');
      if (arriba) scroll.scrollTop = 0;
      return;
    }
    const items = m.items;
    const cambio = latex ? cambioFuente : cambioHtml;
    if (h.vista === 'todo') {
      items.forEach((it, k) => partes.push(it.t === '=' ? igualHtml(B, it.j, latex) : cambio(m, it, k)));
    } else {
      for (let k = 0; k < items.length;) {
        if (items[k].t !== '=') { partes.push(cambio(m, items[k], k)); k++; continue; }
        let f = k;
        while (f < items.length && items[f].t === '=') f++;
        partes.push(tramoIgual(m, k, f, f < items.length, latex));
        k = f;
      }
    }
    hoja.innerHTML = partes.join('');
    // las notas al pie con cambios, abiertas aunque no haya sitio en el margen (si no, el cambio no se vería), y su número marcado
    for (const n of latex ? [] : hoja.querySelectorAll('.ed-margen')) {
      if (!n.querySelector('ins.hd-ins, del.hd-del, .hd-ins-el') && !n.closest('del.hd-del')) continue;
      n.classList.add('ed-margen-abierta', 'hd-margen-cambiada');
      const ll = n.parentElement && n.parentElement.querySelector(`.ed-llamada[data-n="${n.dataset.n}"]`);
      if (ll) ll.classList.add('hd-llamada-cambiada');
    }
    if (s.lineas) etiquetar(h, s);
    if (arriba) {
      scroll.scrollTop = 0;
      if (h.vista === 'todo') { const x = hoja.querySelector('.hd-cambio'); if (x) scroll.scrollTop = Math.max(0, x.offsetTop - 80); }
    }
  }

  const igualHtml = (B, j, latex) => (latex ? `<div class="hd-lb">${resaltar(B.bloques[j].src.replace(/\s+$/, ''))}</div>`
    : B.bloques[j].html ? `<div class="hd-b">${B.bloques[j].html}</div>` : '');

  /** Un tramo sin cambios: plegado, con los títulos que llevan al cambio siguiente (para saber dónde se está) */
  function tramoIgual(m, desde, hasta, hayDespues, latex) {
    const B = m.B;
    const cadena = [];
    if (hayDespues) {
      let nivel = 99;
      for (let k = hasta - 1; k >= desde && nivel > 1; k--) {
        const b = B.bloques[m.items[k].j];
        if (b.tipo === 'titulo' && (b.nivel || 1) < nivel) { cadena.unshift(m.items[k].j); nivel = b.nivel || 1; }
      }
    }
    const ocultos = (hasta - desde) - cadena.length;
    const plegado = ocultos > 0 ? `<button type="button" class="hd-plegado" data-hd-desplegar="${desde}-${hasta}">${ocultos} ${ocultos === 1 ? 'trozo' : 'trozos'} sin cambios${hayDespues ? '' : ' hasta el final'}</button>` : '';
    const contexto = (j) => (latex ? `<div class="hd-lb hd-contexto">${resaltar(B.bloques[j].src.replace(/\s+$/, ''))}</div>` : `<div class="hd-b hd-contexto">${B.bloques[j].html}</div>`);
    return `<div class="hd-tramo">${plegado}${cadena.map(contexto).join('')}</div>`;
  }

  /** Lo que se enseña de un trozo: su texto pintado o, si en «Limpio» no se ve nada (un comentario, un salto), su LaTeX */
  const visible = (b) => (b.html && !/^<div class="ed-(mk-solo|salto)"/.test(b.html) ? b.html : `<pre class="hd-latex">${esc(b.src.trim())}</pre>`);

  function cambioHtml(m, it, k) {
    const { A, B } = m;
    const latex = (viejo, nuevo) => `<button type="button" class="hd-ver-latex" data-hd-latex="${k}" aria-expanded="false">LaTeX</button>`
      + `<pre class="hd-latex" hidden>${latexMarcado(viejo, nuevo)}</pre>`;
    if (it.t === '+') {
      const b = B.bloques[it.j];
      const v = visible(b);
      return `<div class="hd-b hd-cambio hd-nuevo" data-j="${it.j}"><span class="hd-marca">Nuevo</span>${v}${v === b.html ? latex('', b.src.trim()) : ''}</div>`;
    }
    if (it.t === '-') {
      const b = A.bloques[it.i];
      return `<div class="hd-b hd-cambio hd-quitado"><span class="hd-marca">Quitado</span><div class="hd-quitado-texto">${visible(b)}</div></div>`;
    }
    const a = A.bloques[it.i];
    const b = B.bloques[it.j];
    if (it.marcado === undefined) {
      try { it.marcado = a.html && b.html ? marcarPalabras(a.html, b.html) : null; } catch { it.marcado = null; }
    }
    if (!it.marcado) {
      return `<div class="hd-b hd-cambio hd-quitado"><span class="hd-marca">Antes</span><div class="hd-quitado-texto">${visible(a)}</div></div>`
        + `<div class="hd-b hd-cambio hd-nuevo" data-j="${it.j}"><span class="hd-marca">Ahora</span>${visible(b)}${latex(a.src.trim(), b.src.trim())}</div>`;
    }
    if (it.marcado.soloLatex) {
      const v = visible(b);
      return `<div class="hd-b hd-cambio hd-cambiado" data-j="${it.j}"><span class="hd-marca">Solo el LaTeX</span>${v === b.html ? v : ''}`
        + `<pre class="hd-latex">${latexMarcado(a.src.trim(), b.src.trim())}</pre></div>`;
    }
    return `<div class="hd-b hd-cambio hd-cambiado" data-j="${it.j}">${it.marcado.html}${latex(a.src.trim(), b.src.trim())}</div>`;
  }

  /** En «LaTeX»: el LaTeX del trozo; lo nuevo, en verde; lo quitado, tachado; en lo cambiado, las palabras */
  function cambioFuente(m, it) {
    const { A, B } = m;
    const fuente = (b) => b.src.replace(/\s+$/, '');
    if (it.t === '+') return `<div class="hd-lb hd-cambio hd-nuevo" data-j="${it.j}"><span class="hd-marca">Nuevo</span>${resaltar(fuente(B.bloques[it.j]))}</div>`;
    if (it.t === '-') return `<div class="hd-lb hd-cambio hd-quitado"><span class="hd-marca">Quitado</span><span class="hd-quitado-texto">${resaltar(fuente(A.bloques[it.i]))}</span></div>`;
    return `<div class="hd-lb hd-cambio hd-cambiado" data-j="${it.j}">${latexMarcado(fuente(A.bloques[it.i]), fuente(B.bloques[it.j]), true)}</div>`;
  }

  /** LaTeX con color, como en el modo LaTeX del editor: órdenes, títulos, comentarios y llaves (texto sin escapar → HTML) */
  const TITULOS = /^\\(part|chapter|section|subsection|subsubsection|paragraph|anexo)\*?$/;
  function resaltar(texto) {
    const re = /(\\[A-Za-z@]+\*?)|(\\.)|(%[^\n]*)|([{}])/g;
    let html = '';
    let k = 0;
    let m;
    while ((m = re.exec(texto))) {
      html += esc(texto.slice(k, m.index));
      if (m[1]) html += `<span class="${TITULOS.test(m[1]) ? 'hl-tit' : 'hl-orden'}">${esc(m[1])}</span>`;
      else if (m[2]) html += esc(m[2]);
      else if (m[3]) html += `<span class="hl-com">${esc(m[3])}</span>`;
      else html += `<span class="hl-llave">${m[4]}</span>`;
      k = re.lastIndex;
    }
    return html + esc(texto.slice(k));
  }

  /** En las sesiones con los dos, de quién es cada trozo nuevo o cambiado */
  function etiquetar(h, s) {
    const m = s.cambio;
    if (!m || !s.lineas || !h.capa) return;
    const textoB = m.textoB;
    const inicios = [0];
    for (let k = 0; k < textoB.length; k++) if (textoB.charCodeAt(k) === 10) inicios.push(k + 1);
    const linea = (p) => { let lo = 0; let hi = inicios.length - 1; while (lo < hi) { const md = (lo + hi + 1) >> 1; if (inicios[md] <= p) lo = md; else hi = md - 1; } return lo + 1; };
    for (const el of h.capa.querySelectorAll('.hd-cambio[data-j]')) {
      if (el.querySelector('.hd-autor')) continue;
      const j = Number(el.dataset.j);
      const ini = m.B.inicioBloque(j);
      const src = m.B.bloques[j].src.replace(/\s+$/, '');
      const desde = linea(ini);
      const hasta = linea(ini + Math.max(0, src.length - 1));
      const quienes = new Set();
      for (let l = desde; l <= hasta; l++) if (s.lineas[l]) quienes.add(quien(s.lineas[l]));
      if (!quienes.size) continue;
      el.insertAdjacentHTML('afterbegin', `<span class="hd-autor">${esc(lista([...quienes]))}</span>`);
    }
  }

  function conectarCapa(ctx, h) {
    h.capa.addEventListener('click', (ev) => {
      ev.stopPropagation();   // que el editor no lo tome por un clic en el tema (abrir un trozo para cambiarlo, una nota…)
      const t = ev.target;
      if (!t.closest) return;
      const b = t.closest('[data-hd]');
      if (b && !b.disabled) {
        if (b.dataset.hd === 'cerrar') cerrarCapa(ctx.pagina);
        else if (b.dataset.hd === 'anterior') abrirSesion(h.ctx, h.i + 1);
        else if (b.dataset.hd === 'siguiente') abrirSesion(h.ctx, h.i - 1);
        return;
      }
      const v = t.closest('[data-hd-vista]');
      if (v) {
        if (v.dataset.hdVista !== h.vista) { h.vista = v.dataset.hdVista === 'todo' ? 'todo' : 'cambios'; pintarCabecera(h.ctx, h, h.hist.sesiones[h.i]); if (h.hist.sesiones[h.i].cambio) pintarHoja(h.ctx, h, h.hist.sesiones[h.i], true); }
        return;
      }
      const p = t.closest('[data-hd-desplegar]');
      if (p) {
        const [desde, hasta] = p.dataset.hdDesplegar.split('-').map(Number);
        const m = h.hist.sesiones[h.i].cambio;
        const tramoEl = p.closest('.hd-tramo');
        tramoEl.innerHTML = m.items.slice(desde, hasta).map((it) => igualHtml(m.B, it.j, h.modo === 'latex')).join('');
        tramoEl.classList.add('abierto');
        return;
      }
      const l = t.closest('[data-hd-latex]');
      if (l) {
        const pre = l.nextElementSibling;
        if (pre) { pre.hidden = !pre.hidden; l.setAttribute('aria-expanded', String(!pre.hidden)); }
        return;
      }
      const ll = t.closest('.ed-llamada');
      if (ll && !t.closest('.con-margen')) {
        const nota = ll.parentElement && ll.parentElement.querySelector(`.ed-margen[data-n="${ll.dataset.n}"]`);
        if (nota) nota.classList.toggle('ed-margen-abierta');
      }
    });
    if (window.ResizeObserver) {
      h.obs = new ResizeObserver(() => {
        const hoja = h.capa && h.capa.querySelector('.hd-hoja');
        const scroll = h.capa && h.capa.querySelector('.hd-scroll');
        if (hoja && scroll) hoja.classList.toggle('con-margen', h.modo !== 'latex' && scroll.clientWidth >= ANCHO_CON_MARGEN);
      });
      h.obs.observe(h.capa);
    }
  }

  function cerrarCapa(pagina) {
    const h = paginas.get(pagina);
    if (!h || !h.capa) return;
    if (h.obs) { h.obs.disconnect(); h.obs = null; }
    h.capa.remove();
    h.capa = null;
    h.pedido++;
    const b = pagina.querySelector('.ed-historial');
    if (b) { b.classList.remove('activo'); b.setAttribute('aria-expanded', String(!!h.lista)); b.focus({ preventScroll: true }); }
  }

  /** Teclas (las pasa el editor): Esc cierra, ← → cambian de sesión. true si la ha usado */
  function tecla(ev, pagina) {
    const h = pagina && paginas.get(pagina);
    if (!h) return false;
    if (h.lista && ev.key === 'Escape') { cerrarLista(pagina); const b = pagina.querySelector('.ed-historial'); if (b) b.focus(); return true; }
    if (!h.capa) return false;
    const enCampo = /^(INPUT|SELECT|TEXTAREA)$/.test((document.activeElement || {}).tagName || '');
    if (ev.key === 'Escape') { cerrarCapa(pagina); return true; }
    if (!enCampo && !ev.metaKey && !ev.altKey && !ev.ctrlKey && (ev.key === 'ArrowLeft' || ev.key === 'ArrowRight')) {
      const k = h.i + (ev.key === 'ArrowLeft' ? 1 : -1);
      if (h.hist && h.hist.sesiones[k]) abrirSesion(h.ctx, k);
      return true;
    }
    return false;
  }

  /** Al cambiar de tema: la lista se cierra; el historial abierto, con cerrarTodo */
  function soltar(pagina) { if (pagina) cerrarLista(pagina); }
  /** El editor cambia de modo con el historial abierto: la sesión se ve en el modo nuevo, en el mismo sitio (más o menos) */
  function cambiarModo(pagina, modo) {
    const h = pagina && paginas.get(pagina);
    if (!h || !h.capa || h.modo === modo) { if (h) h.modo = modo === 'latex' ? 'latex' : 'limpio'; return; }
    h.modo = modo === 'latex' ? 'latex' : 'limpio';
    const s = h.hist && h.hist.sesiones[h.i];
    if (!s || !s.cambio) return;
    const scroll = h.capa.querySelector('.hd-scroll');
    const parte = scroll.scrollHeight > scroll.clientHeight ? scroll.scrollTop / (scroll.scrollHeight - scroll.clientHeight) : 0;
    pintarHoja(h.ctx, h, s, false);
    scroll.scrollTop = parte * Math.max(0, scroll.scrollHeight - scroll.clientHeight);
  }
  function cerrarTodo(pagina) { if (pagina) { cerrarLista(pagina); cerrarCapa(pagina); } }
  const abierto = (pagina) => { const h = pagina && paginas.get(pagina); return !!(h && h.capa); };

  return { boton, alternar, tecla, soltar, cerrarTodo, abierto, cambiarModo, ICONO,
    // para las pruebas
    _diferencias: diferencias, _marcarPalabras: marcarPalabras, _agrupar: agrupar, _leerLog: leerLog, _comparar: comparar };
})();
