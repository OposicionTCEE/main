// Pantalla Cante (main/APP.md §12): el historial de cantes y, al elegir uno, su transcripción con el audio para escucharla
// palabra a palabra; y, desde la v0.2 de la pantalla, el resto del gadget del panel para ver cómo quedará: nuevo cante (grabación
// de muestra o audios adjuntos), marcar la exposición y los descartes en la línea del tiempo o seleccionando el texto, cambiar la
// voz de unas palabras, corregir palabras, nombres de las voces, Guardar, Editar y Eliminar. Todo eso es DE PRUEBA: la app solo
// lee y no guarda nada (aviso con «Deshacer»); grabar y transcribir de verdad siguen en VS Code.
// Desde el 7/12/2026: la forma de onda en la línea del tiempo (la calcula la envoltura 0.6 con AVFoundation: op «onda» del puente)
// y los trabajos en marcha, transcribir e identificar voces, también de prueba (trabajos.js: avance simulado; no cambian nada).
// Mismas reglas que el panel (main/CANTE.md §5-8): duración real = exposición menos lo descartado; párrafos de un minuto, del
// mismo tipo y de la misma voz; lo guardado (🔒) enseña solo la exposición. Las fichas son progreso/cantes/<id>.json y el audio
// lo sirve la envoltura desde la carpeta de audios del cante (tcee://tcee/audio/<fichero>). Dirección: #cante?id=<id>
// Ajustes › Cante: la velocidad al escuchar y el tiempo objetivo de un cante nuevo (los mismos que se recuerdan al usarlos).
'use strict';
window.PantallaCante = (() => {
  const { esc } = window.LatexHTML;
  const CARPETA = 'progreso/cantes';
  const ESTADOS = { pendiente: 'por transcribir', error: 'error al transcribir' };
  const VELOCIDADES = [1, 1.25, 1.5, 2];
  const guardado = () => (window.App && window.App.guardado) || { leer: (k, d) => d, poner() {} };

  let principal = null;
  let resumenes = new Map();   // nombre del fichero → {modificado, r: resumen}: no se vuelve a leer lo que no ha cambiado
  let lista = [];              // resúmenes (los de la carpeta y los de prueba), del más reciente al más antiguo
  let elegido = null;          // id del cante a la vista
  let ficha = null;            // ficha completa del cante a la vista (con los cambios de prueba, si los hay)
  let W = [];                  // sus palabras: [{s, p, t, w, tipo, h}] (p = null si es una frase entera)
  let audio = null;            // {id, url, estado: 'cargando'|'listo'|'falta'|'icloud'|'error'|'sin-ruta'|'nuevo', intentos}
  let wActual = -1;
  let desplazadoA = 0;         // cuándo desplazó el usuario el texto a mano (para no llevarle a la palabra que suena)
  let pide = 0;                // turno de la última petición de ficha (las antiguas no pintan)
  // ---- de prueba (nada se guarda): fichas cambiadas o nuevas, las originales para comparar y las eliminadas
  const prueba = new Map();    // id → ficha con cambios (o nueva)
  const originales = new Map();// id → JSON de la ficha tal como está en la carpeta
  const eliminados = new Set();
  let selK = null, selAncla = null, seleccionando = false;   // selección propia, palabra a palabra
  let descIni = null;          // inicio de un descarte a medio marcar (s)
  let arrastre = null;         // 'ini' | 'fin' mientras se arrastra un borde de la exposición
  let nuevo = false;           // la tarjeta «Nuevo cante» abierta
  let adj = null;              // audios adjuntos por juntar: {archivos: [{nombre, bytes, fecha, duracion, url}], fecha}
  let G = null;                // grabación de muestra: {codigo, titulo, objetivo, micro, inicio}
  let tic = null;
  let temasForm = null;        // promesa de {temas, semana} para la tarjeta «Nuevo cante»

  // El reproductor vive fuera de la página, para que repintar no corte el audio
  const AUD = new Audio();
  AUD.preload = 'metadata';
  // Forma de onda de cada audio (nombre del fichero → {estado: 'cargando'|'lista'|'vieja'|'error', onda, paso}): la calcula la
  // envoltura (0.6) y se pide una vez por audio mientras la página siga abierta
  const ondas = new Map();
  const T = () => window.Trabajos || null;   // trabajos en marcha (trabajos.js), de prueba

  // ---------------------------------------------------------------- formato
  const dos = (n) => String(n).padStart(2, '0');
  const reloj = (seg) => {
    seg = Math.max(0, Math.floor(seg || 0));
    const h = Math.floor(seg / 3600), m = Math.floor(seg / 60) % 60, s = seg % 60;
    return h ? `${h}:${dos(m)}:${dos(s)}` : `${dos(m)}:${dos(s)}`;
  };
  const minutosTexto = (seg) => (seg >= 3600 ? `${Math.floor(seg / 3600)} h ${Math.round((seg % 3600) / 60)} min` : `${Math.round(seg / 60)} min`);
  const fechaCorta = (iso) => { const d = new Date(iso); return `${d.toLocaleDateString('es-ES', { day: 'numeric', month: 'short' })}, ${d.toLocaleTimeString('es-ES', { hour: '2-digit', minute: '2-digit' })}`; };
  const fechaLarga = (iso) => new Date(iso).toLocaleString('es-ES', { weekday: 'long', day: 'numeric', month: 'long', hour: '2-digit', minute: '2-digit' });
  const local = (d) => `${d.getFullYear()}-${dos(d.getMonth() + 1)}-${dos(d.getDate())}T${dos(d.getHours())}:${dos(d.getMinutes())}`;
  const hoyIso = () => local(new Date()).slice(0, 10);

  // ---------------------------------------------------------------- tramos y voces (las mismas reglas que media/cante.js del panel)
  const r1 = (x) => Math.round(x * 100) / 100;
  function normalizar(t, dur) {
    const lim = (x) => r1(Math.max(0, Math.min(dur || 0, Number(x) || 0)));
    let exposicion = null;
    if (t && Array.isArray(t.exposicion)) { const [a, b] = t.exposicion.map(lim).sort((x, y) => x - y); if (b - a >= 0.05) exposicion = [a, b]; }
    const ds = ((t && t.descartar) || []).map((d) => d.map(lim).sort((x, y) => x - y)).filter(([a, b]) => b - a >= 0.05).sort((x, y) => x[0] - y[0]);
    const descartar = [];
    for (const d of ds) { const u = descartar[descartar.length - 1]; if (u && d[0] <= u[1]) u[1] = Math.max(u[1], d[1]); else descartar.push(d.slice()); }
    return { exposicion, descartar };
  }
  function restar([a, b], ds) {
    const r = [];
    let x = a;
    for (const [c, d] of ds) { if (d <= x || c >= b) continue; if (c > x) r.push([x, c]); x = Math.max(x, d); }
    if (x < b) r.push([x, b]);
    return r;
  }
  const largo = (xs) => xs.reduce((n, [a, b]) => n + (b - a), 0);
  function calcular(f) {
    const dur = Number(f.duracion) || 0, t = normalizar(f.tramos, dur), expo = t.exposicion || [0, dur];
    const exposicion = restar(expo, t.descartar);
    const complementario = t.exposicion ? [...restar([0, expo[0]], t.descartar), ...restar([expo[1], dur], t.descartar)] : [];
    return { t, marcado: !!(t.exposicion || t.descartar.length), exposicion, complementario, descartar: t.descartar, real: Math.round(largo(exposicion)) };
  }
  const palabrasDe = (seg) => (seg.palabras && seg.palabras.length ? seg.palabras : [[seg.t, seg.texto]]);
  const contar = (x) => String(x).split(/\s+/).filter(Boolean).length;
  const tipoEn = (c, x) => { const en = (xs) => xs.some(([a, b]) => x >= a && x < b); return en(c.descartar) ? 'descartado' : en(c.complementario) ? 'complementario' : 'exposicion'; };
  function hablanteEn(tramos, t) {
    if (!tramos || !tramos.length) return null;
    let mejor = null, dist = Infinity;
    for (const [a, b, h] of tramos) { if (t >= a && t < b) return h; const d = t < a ? a - t : t - b; if (d < dist) { dist = d; mejor = h; } if (a > t + dist) break; }
    return mejor;
  }
  /** Pone la voz h en [a, b] y deja el resto como estaba (parte los tramos que se solapan y une los seguidos de la misma voz) */
  function asignarVoz(tramos, a, b, h) {
    const r = [];
    for (const [x, y, k] of tramos) { if (y <= a || x >= b) r.push([x, y, k]); else { if (x < a) r.push([x, a, k]); if (y > b) r.push([b, y, k]); } }
    r.push([a, b, h]);
    r.sort((p, q) => p[0] - q[0]);
    const m = [];
    for (const t of r) { const u = m[m.length - 1]; if (u && u[2] === t[2] && t[0] - u[1] < 0.05) u[1] = Math.max(u[1], t[1]); else m.push(t.slice()); }
    return m.map(([x, y, k]) => [r1(x), r1(y), k]);
  }
  const nombreVoz = (f, h) => ((f.voces && f.voces.nombres) || {})[h] || `Hablante ${h + 1}`;

  /** Lo que enseña el historial de una ficha (sin quedarse con la transcripción) */
  function resumir(f) {
    const c = calcular(f);
    const palabrasExpo = (f.segmentos || []).flatMap(palabrasDe).filter(([t]) => tipoEn(c, t) === 'exposicion').reduce((n, [, w]) => n + contar(w), 0);
    const dur = c.marcado ? c.real : Number(f.duracion) || 0;
    return { id: f.id, codigo: f.codigo, titulo: f.titulo, fecha: f.fecha, duracion: Number(f.duracion) || 0, objetivo: Number(f.objetivo) || 0,
      estado: f.estado, guardado: f.guardado || null, marcado: c.marcado, real: dur,
      ppm: palabrasExpo && dur ? Math.round(palabrasExpo / (dur / 60)) : null };
  }

  // ---------------------------------------------------------------- datos
  async function leerLista() {
    const ficheros = (await window.Datos.lista(CARPETA)).filter((e) => !e.carpeta && e.nombre.endsWith('.json'));
    const nuevos = new Map();
    let i = 0;
    const trabajador = async () => {
      while (i < ficheros.length) {
        const e = ficheros[i++];
        const previo = resumenes.get(e.nombre);
        if (previo && e.modificado != null && previo.modificado === e.modificado) { nuevos.set(e.nombre, previo); continue; }
        const f = await window.Datos.json(`${CARPETA}/${e.nombre}`);
        if (f && f.id && f.fecha) nuevos.set(e.nombre, { modificado: e.modificado, r: resumir(f) });
      }
    };
    await Promise.all([trabajador(), trabajador(), trabajador()]);
    resumenes = nuevos;
    rehacerLista();
  }

  /** La lista que se ve: la de la carpeta sin las eliminadas de prueba, con los cambios de prueba, más los cantes de prueba */
  function rehacerLista() {
    const deCarpeta = [...resumenes.values()].map((x) => x.r).filter((r) => !eliminados.has(r.id));
    const ids = new Set(deCarpeta.map((r) => r.id));
    const res = deCarpeta.map((r) => (prueba.has(r.id) ? { ...resumir(prueba.get(r.id)), cambiado: true } : r));
    for (const [id, f] of prueba) if (!ids.has(id) && !eliminados.has(id) && !originales.has(id)) res.push({ ...resumir(f), nuevo: true });
    lista = res.sort((a, b) => b.fecha.localeCompare(a.fecha));
  }

  async function leerFicha(id) {
    if (prueba.has(id)) return prueba.get(id);
    const e = [...resumenes.entries()].find(([, x]) => x.r.id === id);
    const f = await window.Datos.json(`${CARPETA}/${e ? e[0] : `${id}.json`}`);
    if (f && !originales.has(f.id)) originales.set(f.id, JSON.stringify(f));
    return f;
  }

  /** Tras un cambio de prueba en el cante abierto: si ha vuelto a ser como el de la carpeta, deja de ser de prueba */
  function cambiado({ soloDetalle } = {}) {
    const orig = originales.get(ficha.id);
    if (orig != null && JSON.stringify(ficha) === orig) prueba.delete(ficha.id); else prueba.set(ficha.id, ficha);
    rehacerLista();
    if (!soloDetalle) pintarHistorial();
    pintarDetalle();
  }

  // ---------------------------------------------------------------- pintar
  async function mostrar(destino, params) {
    if (principal !== destino) principal = destino;
    conectar();
    if (G) { pintarGrabando(); return; }
    principal.innerHTML = '<section class="cante"><header class="cabecera"><h1>Cante</h1></header><p class="cargando">Leyendo tus cantes…</p></section>';
    if (!(await window.Datos.lista('progreso')).length) {
      principal.querySelector('.cargando').outerHTML = '<p class="aviso">No encuentro tus cantes: falta la carpeta progreso dentro de TCEE. Se descarga con «Sincronizar» en VS Code.</p>';
      return;
    }
    await leerLista();
    const id = params.get('id');
    elegido = lista.some((x) => x.id === id) ? id : (elegido && lista.some((x) => x.id === elegido) ? elegido : (lista[0] || {}).id || null);
    pintar();
    if (elegido) await abrir(elegido, false);
  }

  function pintar() {
    if (G) { pintarGrabando(); return; }
    // a la izquierda, «Nuevo» y debajo la lista de cantes (con su propio desplazamiento); a la derecha, el cante nuevo o el elegido
    principal.innerHTML = `<section class="cante">
      <header class="cabecera"><h1>Cante</h1><p class="cante-sub"></p></header>
      <div class="cante-cuerpo">
        <div class="cante-izq">
          <button type="button" class="cante-nuevo-boton" data-c="nuevo" aria-expanded="${nuevo}" title="Nuevo cante">${ICONO_REC} Nuevo</button>
          <nav class="cante-historial" aria-label="Historial de cantes"></nav>
        </div>
        <div class="cante-der">
          <div class="cante-nuevo-sitio"></div>
          <article class="cante-detalle" aria-live="polite"></article>
        </div>
      </div>
      <div class="cante-avisos" role="status"></div>
    </section>`;
    pintarHistorial();
    pintarNuevo();
    if (!lista.length) principal.querySelector('.cante-detalle').innerHTML = '<p class="vacio">Aún no hay ningún cante. Se graban y se transcriben en VS Code (Panel Oposición › Cante) y aparecen aquí.</p>';
    else if (ficha && ficha.id === elegido) pintarDetalle();
    escribirDireccion();
  }

  function pintarHistorial() {
    const nav = principal && principal.querySelector('.cante-historial');
    if (!nav) return;
    const total = lista.reduce((n, x) => n + x.real, 0);
    const sub = principal.querySelector('.cante-sub');
    if (sub) sub.textContent = `${lista.length} ${lista.length === 1 ? 'cante' : 'cantes'}, ${minutosTexto(total)} de exposición.`;
    nav.innerHTML = `<ol>${lista.map(filaLista).join('')}</ol>`;
  }

  function filaLista(x) {
    const pasado = x.objetivo && x.real > x.objetivo;
    const tr = T() && T().de(x.id);
    const enMarcha = !tr ? '' : tr.estado === 'en cola' ? '<span class="cante-estado en-marcha">en cola</span>'
      : `<span class="cante-estado en-marcha">${tr.tipo === 'voces' ? 'voces' : 'transcribiendo'} <span data-trabajo-pct="${esc(x.id)}">${tr.pct} %</span></span>`;
    const marca = x.nuevo ? '<span class="cante-de-prueba" title="Cante de prueba: no se guarda">prueba</span>' : x.cambiado ? '<span class="cante-de-prueba" title="Con cambios de prueba: no se guardan">cambios</span>' : '';
    return `<li><a class="cante-fila${x.id === elegido ? ' elegida' : ''}" href="#cante?id=${encodeURIComponent(x.id)}" data-id="${esc(x.id)}"${x.id === elegido ? ' aria-current="true"' : ''}>
      <span class="cante-fila-cab"><b>${esc(x.codigo)}</b>${x.guardado ? '<span class="cante-candado" title="Guardado: solo se ve la exposición">🔒</span>' : ''}${marca}<span class="cante-fila-fecha">${esc(fechaCorta(x.fecha))}</span></span>
      <span class="cante-fila-titulo">${esc(x.titulo || '')}</span>
      <span class="cante-fila-datos"><span class="${pasado ? 'pasado' : ''}" title="${x.marcado ? `Exposición; el audio dura ${esc(reloj(x.duracion))}` : 'Duración del audio'}">${esc(reloj(x.real))}${x.marcado ? ' ✂' : ''}</span>${x.objetivo ? `<span class="tenue">/ ${esc(reloj(x.objetivo))}</span>` : ''}${x.ppm ? `<span class="tenue">· ${x.ppm} pal./min</span>` : ''}${enMarcha || (ESTADOS[x.estado] ? `<span class="cante-estado">${esc(ESTADOS[x.estado])}</span>` : '')}</span>
    </a></li>`;
  }

  async function abrir(id, desdeClic) {
    const turno = ++pide;
    elegido = id;
    selK = null; selAncla = null; descIni = null;
    for (const a of principal.querySelectorAll('.cante-fila')) {
      const si = a.dataset.id === id;
      a.classList.toggle('elegida', si);
      if (si) a.setAttribute('aria-current', 'true'); else a.removeAttribute('aria-current');
    }
    escribirDireccion();
    const caja = principal.querySelector('.cante-detalle');
    if (!caja) return;
    if (!ficha || ficha.id !== id) caja.innerHTML = '<p class="cargando">Abriendo el cante…</p>';
    const f = ficha && ficha.id === id ? ficha : await leerFicha(id);
    if (turno !== pide || !principal.querySelector('.cante-detalle')) return;
    if (!f) { caja.innerHTML = '<p class="aviso">No se ha podido leer este cante.</p>'; return; }
    if (!ficha || ficha.id !== f.id) { ficha = f; prepararAudio(f); }
    pintarDetalle();
    // solo con la lista encima del cante (ventana estrecha) hay que bajar a verlo; con las dos columnas, nada se mueve
    if (desdeClic && matchMedia('(max-width: 980px)').matches) caja.scrollIntoView({ block: 'start' });
  }

  function pintarDetalle() {
    const caja = principal && principal.querySelector('.cante-detalle');
    const f = ficha;
    if (!caja || !f) return;
    const c = calcular(f), dur = c.real;
    const bloq = !!f.guardado;
    W = [];
    (f.segmentos || []).forEach((sg, si) => {
      const conP = !!(sg.palabras && sg.palabras.length);
      palabrasDe(sg).forEach(([t, w], pi) => W.push({ s: si, p: conP ? pi : null, t: Number(t) || 0, w, tipo: tipoEn(c, Number(t) || 0), h: f.voces ? hablanteEn(f.voces.tramos, t) : null }));
    });
    if (selK && selK[1] >= W.length) selK = null;
    // párrafos de un minuto aproximadamente, del mismo tipo y la misma voz (un párrafo puede cortarse a mitad de frase)
    const parrafos = [];
    W.forEach((x, k) => {
      const ult = parrafos[parrafos.length - 1], cambioFrase = !k || W[k - 1].s !== x.s;
      if (!ult || ult.tipo !== x.tipo || ult.h !== x.h || (cambioFrase && x.t - ult.t >= 60)) parrafos.push({ t: x.t, tipo: x.tipo, h: x.h, ks: [k] }); else ult.ks.push(k);
    });
    const visibles = bloq ? parrafos.filter((p) => p.tipo === 'exposicion') : parrafos;
    // ✕ al principio de cada bloque marcado: quita esa marca (la exposición entera o ese descarte)
    const primeraExpo = c.t.exposicion ? parrafos.findIndex((p) => p.tipo === 'exposicion') : -1;
    const quitarDe = (p, i) => {
      if (bloq) return null;
      if (p.tipo === 'exposicion' && i === primeraExpo) return { q: 'e', titulo: 'Quitar la marca de exposición (todo vuelve a contar como exposición)' };
      if (p.tipo === 'descartado') {
        const t0 = W[p.ks[0]].t, d = c.descartar.findIndex(([a, b]) => t0 >= a && t0 < b);
        const prev = p.ks[0] > 0 ? W[p.ks[0] - 1] : null;
        if (d >= 0 && !(prev && prev.tipo === 'descartado' && prev.t >= c.descartar[d][0])) return { q: `d${d}`, titulo: 'Quitar este descarte' };
      }
      return null;
    };
    const palabrasExpo = W.filter((x) => x.tipo === 'exposicion').reduce((n, x) => n + contar(x.w), 0);
    const ppm = palabrasExpo && dur ? Math.round(palabrasExpo / (dur / 60)) : null;
    const dif = f.objetivo ? dur - f.objetivo : null;
    const datos = [
      c.marcado ? `exposición de ${reloj(dur)} <span class="tenue">(audio de ${reloj(f.duracion)})</span>` : reloj(f.duracion),
      dif != null ? `<span class="${dif > 0 ? 'pasado' : ''}">${dif > 0 ? '+' : '−'}${reloj(Math.abs(dif))} ${dif > 0 ? 'sobre' : 'bajo'} el objetivo de ${minutosTexto(f.objetivo)}</span>` : '',
      ppm ? `${ppm} palabras por minuto` : '',
      f.origen === 'adjunto' ? `adjuntado (${(f.archivos || []).length} ${(f.archivos || []).length === 1 ? 'audio' : 'audios'})` : '',
    ].filter(Boolean);
    const esNuevo = prueba.has(f.id) && !originales.has(f.id);
    const porFrase = W.some((x) => x.p == null);
    const scroll = principal.scrollTop;
    caja.innerHTML = `${prueba.has(f.id) ? `<p class="cante-prueba">${esNuevo ? 'Cante de prueba: no se guarda (esta versión de la app solo lee).' : 'Cambios de prueba: no se guardan (esta versión de la app solo lee).'}
        <button type="button" class="cante-enlace" data-c="deshacer">${esNuevo ? 'Quitarlo' : 'Deshacer los cambios'}</button></p>` : ''}
      <header class="cante-det-cab">
        <p class="cante-det-codigo">${esc(f.codigo)}${bloq ? ` <span class="cante-candado" title="Guardado el ${esc(fechaLarga(f.guardado))}">🔒 Guardado: solo la exposición</span>` : ''}</p>
        <h2 class="cante-det-titulo">${esc(f.titulo || '')}</h2>
        <p class="cante-det-fecha">${esc(fechaLarga(f.fecha).replace(/^./, (x) => x.toUpperCase()))}</p>
        <p class="cante-det-datos">${datos.join('<span class="sep">·</span>')}</p>
        <p class="cante-acciones">${accionesHTML(f, bloq)}</p>
        <div class="cante-confirmar"></div>
      </header>
      <div class="cante-fijo"><div class="cante-reproductor">${reproductor(f, c)}</div>${visibles.length && !bloq ? barraSeleccion(f) : ''}</div>
      <div class="cante-edicion">${edicion(f, c)}</div>
      <div class="cante-voces-sitio">${seccionVoces(f, bloq)}</div>
      <div class="cante-trabajo-sitio">${trabajoHTML(f)}</div>
      ${visibles.length ? `${porFrase && !bloq ? `<p class="tenue cante-aviso-frase">${avisoFraseHTML(f)}</p>` : ''}
        <div class="cante-texto${bloq ? '' : ' editable'}">${visibles.map((p, i) => {
    const qx = quitarDe(p, i);
    // el tipo se dice al empezar cada tramo, no en cada párrafo (cuando hablan dos, los párrafos son cortos); donde empieza una
    // marca, con su ✕ para quitarla
    const tipo = p.tipo !== 'exposicion' && (qx || !i || visibles[i - 1].tipo !== p.tipo) ? (p.tipo === 'complementario' ? 'Material complementario' : 'Descartado') : qx ? 'Exposición' : '';
    return `<p class="t-${p.tipo}"><button type="button" class="cante-t" data-ir="${p.t}" title="Escuchar desde aquí">${esc(reloj(p.t))}</button><span class="cante-p">`
      + `${tipo ? `<span class="cante-tipo"><em>${tipo}</em>${qx ? `<button type="button" class="cante-quitar" data-quitar="${qx.q}" title="${esc(qx.titulo)}" aria-label="${esc(qx.titulo)}">✕</button>` : ''}</span>` : ''}`
      + `${p.h != null ? `<span class="cante-voz v${p.h % 6}${bloq ? '' : ' clic'}"${bloq ? '' : ` data-hk="${p.ks[0]}" title="Cambiar la voz de esta intervención"`}>${esc(nombreVoz(f, p.h))}</span> ` : ''}`
      + `${p.ks.map((k) => `<span class="w" data-k="${k}">${esc(W[k].w)}</span>`).join(' ')}</span></p>`;
  }).join('')}</div>`
        : f.estado === 'transcrito' ? '<p class="tenue">La transcripción está vacía: no se reconoció voz en la grabación.</p>' : ''}`;
    principal.scrollTop = scroll;
    wActual = -1;
    pintarSeleccion();
    dibujarOnda();
    actualizar();
  }

  // ---- lo que depende de los trabajos en marcha (trabajos.js, de prueba): se repinta solo esto cuando empiezan o terminan
  /** Los botones de arriba: Guardar (no mientras se transcribe), Transcribir (pendiente o con error) y Eliminar; guardado, Editar */
  function accionesHTML(f, bloq) {
    const tr = T() && T().de(f.id);
    const transcribe = !!(tr && tr.tipo === 'transcribir');
    if (bloq) return '<button type="button" data-c="editar">Editar</button><button type="button" class="peligro" data-c="eliminar">Eliminar</button>';
    const motivo = f.estado !== 'transcrito' ? 'Se puede guardar cuando esté transcrito' : transcribe ? 'Se puede guardar cuando termine la transcripción' : '';
    return `<button type="button" class="primario" data-c="guardar"${motivo ? ` disabled title="${motivo}"` : ''}>💾 Guardar</button>
      ${(f.estado === 'pendiente' || f.estado === 'error') && !transcribe ? '<button type="button" data-c="transcribir">Transcribir</button>' : ''}
      <button type="button" class="peligro" data-c="eliminar">Eliminar</button>`;
  }

  /** La transcripción en marcha o en cola (con su avance y Cancelar) o, si no, si está pendiente o falló */
  function trabajoHTML(f) {
    const tr = T() && T().de(f.id);
    if (tr && tr.tipo === 'transcribir') {
      const id = esc(f.id);
      const despues = T().estado().cola.length - (tr.estado === 'en cola' ? 1 : 0);
      const prueba = '<p class="cante-trabajo-prueba">De prueba: la app todavía no transcribe; así se verá mientras whisper trabaja en el Mac.</p>';
      if (tr.estado === 'en cola') {
        const n = tr.delante;
        const cuando = tr.esperaVoces ? `termine la identificación de voces en marcha${n ? ` y ${n === 1 ? 'la transcripción' : `las ${n} transcripciones`} de delante` : ''}`
          : n <= 1 ? 'termine la transcripción en marcha' : `terminen las ${n} transcripciones de delante`;
        return `<section class="cante-trabajo" aria-label="En cola para transcribir"><p class="cante-trabajo-cab"><b>En cola para transcribir</b></p>
          <p class="tenue">Se transcribe cuando ${cuando}.</p>
          <p class="cante-botones"><button type="button" data-c="quitarCola">Quitar de la cola</button><span class="tenue">Queda pendiente y puedes transcribirlo más tarde.</span></p>${prueba}</section>`;
      }
      return `<section class="cante-trabajo" aria-label="Transcribiendo">
        <p class="cante-trabajo-cab"><b>Transcribiendo…</b><span class="cante-trabajo-pct" data-trabajo-pct="${id}">${tr.pct} %</span></p>
        <span class="cante-trabajo-barra"><span data-trabajo-barra="${id}" style="width:${tr.pct}%"></span></span>
        <p class="tenue">Se hace en segundo plano: puedes seguir trabajando o cambiar de sección; te aviso al terminar.${despues > 0 ? ` Después: ${despues} más.` : ''}</p>
        <p class="cante-botones"><button type="button" data-c="cancelar">Cancelar</button><span class="tenue">${despues > 0 ? 'Para esta y vacía la cola: los cantes quedan pendientes.' : 'El cante queda pendiente y puedes transcribirlo más tarde.'}</span></p>${prueba}</section>`;
    }
    if (f.estado === 'pendiente') return '<p class="tenue cante-pendiente">Pendiente de transcribir. Tarda unos minutos y el Mac trabaja a tope: mejor con el cargador puesto. En la app, <em>Transcribir</em> es de prueba (lo de verdad sigue en VS Code).</p>';
    if (f.estado === 'error') return `<p class="aviso">${esc(f.error || 'Error al transcribir.')} Se vuelve a intentar en VS Code.</p>`;
    return '';
  }

  /** Cantes transcritos sin el instante de cada palabra: se marca la frase entera; se pueden volver a transcribir con precisión */
  function avisoFraseHTML(f) {
    const tr = T() && T().de(f.id);
    return `Este cante se transcribió sin el instante de cada palabra: al seleccionar se marca la frase entera.${tr && tr.tipo === 'transcribir' ? ''
      : ' <button type="button" class="cante-enlace" data-c="retranscribir" title="Conserva los tramos; se pierden las correcciones del texto">Volver a transcribir con precisión por palabra</button>'}`;
  }

  /** Avisos de trabajos.js: al empezar o terminar algo se repinta lo que depende de ello; con el avance, solo porcentajes y barras */
  function alCambiarTrabajos(ev) {
    if (!principal || !principal.querySelector('.cante-cuerpo') || !T()) return;
    if (ev.tipo === 'estado') {
      pintarHistorial();
      if (!ficha || !principal.querySelector('.cante-detalle .cante-det-cab')) return;
      const bloq = !!ficha.guardado;
      const a = principal.querySelector('.cante-acciones');
      if (a) a.innerHTML = accionesHTML(ficha, bloq);
      const s = principal.querySelector('.cante-trabajo-sitio');
      if (s) s.innerHTML = trabajoHTML(ficha);
      const v = principal.querySelector('.cante-voces-sitio');
      // si se está escribiendo el nombre de una voz, no se le quita el cuadro de delante
      if (v && !(document.activeElement && document.activeElement.tagName === 'INPUT' && v.contains(document.activeElement))) v.innerHTML = seccionVoces(ficha, bloq);
      const fr = principal.querySelector('.cante-aviso-frase');
      if (fr) fr.innerHTML = avisoFraseHTML(ficha);
      return;
    }
    for (const el of principal.querySelectorAll('[data-trabajo-pct]')) { const tr = T().de(el.dataset.trabajoPct); if (tr) el.textContent = `${tr.pct} %`; }
    for (const el of principal.querySelectorAll('[data-trabajo-barra]')) { const tr = T().de(el.dataset.trabajoBarra); if (tr) el.style.width = `${tr.pct}%`; }
  }
  if (T()) T().escuchar(alCambiarTrabajos);

  /**
   * Voces: leyenda con el tiempo de cada una; sin guardar, los nombres se cambian ahí (de prueba). Identificar voces (de prueba:
   * trabajos.js) con el número de voces, como el panel; mientras tanto, su avance. No mientras se transcribe ni si hay otra en marcha.
   */
  function seccionVoces(f, bloq) {
    if (f.estado !== 'transcrito') return '';
    const tr = T() && T().de(f.id);
    if (tr && tr.tipo === 'voces') {
      const id = esc(f.id);
      return `<section class="cante-trabajo" aria-label="Identificando voces">
        <p class="cante-trabajo-cab"><b>👥 Identificando voces…</b><span class="cante-trabajo-pct" data-trabajo-pct="${id}">${tr.pct} %</span></p>
        <span class="cante-trabajo-barra"><span data-trabajo-barra="${id}" style="width:${tr.pct}%"></span></span>
        <p class="tenue">Tarda unos minutos y el Mac trabaja a tope; puedes seguir con otra cosa: te aviso al terminar.</p>
        <p class="cante-trabajo-prueba">De prueba: la app todavía no identifica voces; así se verá mientras lo hace el Mac.</p></section>`;
    }
    const e = T() ? T().estado() : null;
    const ocupado = !e ? '' : e.identificando ? 'Hay otra identificación de voces en marcha.' : e.transcribiendo ? 'Espera a que termine la transcripción en marcha.' : '';
    const boton = (texto, cls) => `<button type="button"${cls ? ` class="${cls}"` : ''} data-c="voces"${ocupado ? ` disabled title="${esc(ocupado)}"` : ''}>${texto}</button>`;
    if (!f.voces) {
      return bloq ? '' : `<p class="cante-voces">${boton('👥 Identificar voces')}${selectorVoces()}<span class="tenue">Distingue quién habla en cada momento (tú, la preparadora…). Va mejor con voces claras que no se pisen; si sabes cuántas hay, elígelo.</span></p>`;
    }
    const tiempo = {};
    for (const [a, b, h] of f.voces.tramos || []) tiempo[h] = (tiempo[h] || 0) + (b - a);
    const hs = Object.keys(f.voces.nombres || {}).map(Number).sort((a, b) => a - b);
    return `<p class="cante-voces">${hs.map((h) => (bloq
      ? `<span class="cante-voz-ley"><i class="cante-punto v${h % 6}"></i>${esc(nombreVoz(f, h))} <span class="tenue">${esc(reloj(tiempo[h] || 0))}</span></span>`
      : `<span class="cante-voz-ley"><i class="cante-punto v${h % 6}"></i><input type="text" class="cante-voz-nombre" data-voz="${h}" value="${esc(nombreVoz(f, h))}" size="${Math.max(6, nombreVoz(f, h).length + 1)}" aria-label="Nombre de la voz ${h + 1}" title="Cambiar el nombre de esta voz"> <span class="tenue">${esc(reloj(tiempo[h] || 0))}</span></span>`)).join('')}
      ${bloq ? '' : `<span class="cante-voces-otra">${boton('Volver a identificar', 'cante-enlace')}${selectorVoces()}</span>`}</p>`;
  }
  /** Cuántas voces hay en la grabación (como el panel): automático, 2, 3 o 4; se recuerda */
  const selectorVoces = () => `<select class="cante-nvoces" aria-label="Cuántas voces hay en la grabación" title="Cuántas voces hay en la grabación (si lo sabes, mejor)">${[[0, 'Nº de voces: automático'], [2, '2 voces'], [3, '3 voces'], [4, '4 voces']]
    .map(([v, t]) => `<option value="${v}"${(Number(guardado().leer('canteNVoces', 0)) || 0) === v ? ' selected' : ''}>${t}</option>`).join('')}</select>`;

  /** Barra de la selección del texto: dos renglones de alto fijo (que el texto no se mueva bajo el ratón al seleccionar) */
  function barraSeleccion(f) {
    const hs = f.voces ? Object.keys(f.voces.nombres || {}).map(Number).sort((a, b) => a - b) : [];
    const otra = hs.length ? Math.max(...hs) + 1 : 0;
    return `<div class="cante-seltxt">
      <div class="cante-seltxt-f"><span class="cante-selinfo"></span><button type="button" class="cante-enlace" data-s="no" style="visibility:hidden">Quitar selección</button></div>
      <div class="cante-seltxt-f"><button type="button" data-s="expo" disabled>Exposición = selección</button><button type="button" data-s="desc" disabled>Descartar selección</button>
        ${f.voces ? `<span class="cante-seltxt-voz"><span class="tenue">Voz:</span>${hs.map((h) => `<button type="button" data-sv="${h}" disabled title="Las palabras seleccionadas las dice ${esc(nombreVoz(f, h))}"><i class="cante-punto v${h % 6}"></i> ${esc(nombreVoz(f, h))}</button>`).join('')}<button type="button" data-sv="${otra}" disabled title="Otra voz distinta"><i class="cante-punto v${otra % 6}"></i> Otra</button></span>` : ''}</div>
    </div>`;
  }

  const conAudio = (f) => !!(audio && audio.id === f.id && (audio.estado === 'listo' || audio.estado === 'cargando'));

  /** Reproductor (se queda arriba mientras se lee): botón, tiempo, saltos y velocidad y la línea del tiempo con los tramos (y las voces) */
  function reproductor(f, c) {
    if (!audio || audio.id !== f.id) return '';
    if (audio.estado === 'nuevo') return '<p class="tenue cante-sin-audio">Cante de prueba: no hay audio (la app todavía no graba; se graba en VS Code).</p>';
    if (audio.estado === 'falta') return '<p class="tenue cante-sin-audio">El audio de este cante no está en este Mac (los audios no se sincronizan por GitHub): se puede leer, pero no escuchar.</p>';
    if (audio.estado === 'sin-ruta') return '<p class="tenue cante-sin-audio">Para escuchar los cantes hay que actualizar la app: en VS Code, tarea «Instalar o actualizar la app TCEE».</p>';
    if (audio.estado === 'icloud') return '<p class="tenue cante-sin-audio">El audio está en iCloud y se está descargando a este Mac… <button type="button" class="cante-enlace" data-audio="reintentar">Volver a probar</button></p>';
    if (audio.estado === 'error') return '<p class="aviso cante-sin-audio">No se ha podido abrir el audio de este cante.</p>';
    const dur = Number(f.duracion) || 0;
    const pct = (t) => `${(Math.max(0, Math.min(dur, t)) / (dur || 1)) * 100}%`;
    const tramo = (xs, cls) => xs.map(([a, b]) => `<span class="cante-tramo ${cls}" style="left:${pct(a)};width:${pct(b - a)}"></span>`).join('');
    const vel = AUD.playbackRate || 1;
    const bloq = !!f.guardado;
    const e = c.t.exposicion;
    const enCurso = descIni != null ? [[Math.min(descIni, AUD.currentTime || 0), Math.max(descIni, AUD.currentTime || 0)]] : [];
    // la forma de onda: su sitio se reserva desde el principio (que la página no se mueva cuando llegue)
    const on = ondaDe(f);
    const nota = !on || on.estado === 'lista' ? ''
      : on.estado === 'cargando' ? '<span class="cante-onda-nota espera">Leyendo el audio para dibujar la forma de onda…</span>'
        : on.estado === 'vieja' ? '<span class="cante-onda-nota">Para ver la forma de onda hay que actualizar la app: en VS Code, tarea «Instalar o actualizar la app TCEE».</span>'
          : `<span class="cante-onda-nota" title="${esc(on.error || '')}">No se ha podido dibujar la forma de onda de este audio.</span>`;
    return `<div class="cante-mandos">
        <button type="button" class="cante-play" data-r="play" aria-label="${AUD.paused ? 'Escuchar' : 'Pausa'}" title="Escuchar o pausa (espacio)">${AUD.paused ? ICONO_PLAY : ICONO_PAUSA}</button>
        <span class="cante-pos"><span class="cante-ahora">${esc(reloj(AUD.currentTime || 0))}</span> / ${esc(reloj(dur))}</span>
        <span class="cante-saltos"><button type="button" data-r="-10" title="Atrás 10 s">−10 s</button><button type="button" data-r="-2" title="Atrás 2 s (←)">−2 s</button><button type="button" data-r="2" title="Adelante 2 s (→)">+2 s</button><button type="button" data-r="10" title="Adelante 10 s">+10 s</button></span>
        <span class="cante-vel" role="group" aria-label="Velocidad">${VELOCIDADES.map((v) => `<button type="button" data-vel="${v}" aria-pressed="${v === vel}">${String(v).replace('.', ',')}×</button>`).join('')}</span>
        ${audio.estado === 'cargando' ? '<span class="tenue cante-cargando">preparando el audio…</span>' : ''}
      </div>
      <div class="cante-linea${e && !bloq ? ' con-bordes' : ''}${on ? ' con-onda' : ''}" role="slider" tabindex="0" aria-label="Posición en el audio" aria-valuemin="0" aria-valuemax="${Math.round(dur)}" aria-valuenow="${Math.round(AUD.currentTime || 0)}">
        <span class="cante-pista">${c.marcado ? `${tramo(c.exposicion, 'expo')}${tramo(c.complementario, 'comp')}${tramo(c.descartar, 'desc')}` : tramo([[0, dur]], 'expo')}${on ? '<canvas class="cante-onda" aria-hidden="true"></canvas>' : ''}${tramo(enCurso, 'desc en-curso')}</span>${nota}
        ${f.voces && (f.voces.tramos || []).length ? `<span class="cante-pista-voces">${f.voces.tramos.map(([a, b, h]) => `<span class="cante-tramo v${h % 6}" style="left:${pct(a)};width:${pct(b - a)}"></span>`).join('')}</span>` : ''}
        ${e && !bloq ? `<span class="cante-borde" data-borde="ini" style="left:${pct(e[0])}" title="Arrastra para mover el inicio de la exposición"></span><span class="cante-borde" data-borde="fin" style="left:${pct(e[1])}" title="Arrastra para mover el fin de la exposición"></span>` : ''}
        <span class="cante-cabezal" style="left:${pct(AUD.currentTime || 0)}"></span>
        <span class="cante-globo" hidden></span>
      </div>`;
  }

  /** Debajo del reproductor (se va con el texto): la leyenda y, sin guardar, las marcas y lo marcado, con un «quitar» en cada cosa */
  function edicion(f, c) {
    const bloq = !!f.guardado, e = c.t.exposicion, oye = conAudio(f);
    const leyenda = oye ? `<p class="cante-leyenda"><span class="l-expo">Exposición</span>${c.complementario.length ? '<span class="l-comp">Material complementario</span>' : ''}${c.descartar.length || descIni != null ? '<span class="l-desc">Descartado</span>' : ''}<span class="tenue">${bloq ? 'Pulsa una palabra para escucharla.' : `Pulsa la línea para ir a ese punto${e ? '; arrastra los bordes de la exposición para moverlos' : ''}.`}</span></p>` : '';
    if (bloq) return leyenda;
    return `${leyenda}
      ${oye ? `<p class="cante-marcas">
        <button type="button" data-m="ini" title="La exposición empieza en el punto que suena ahora">⟦ Inicio de la exposición aquí</button>
        <button type="button" data-m="fin" title="La exposición termina en el punto que suena ahora">Fin de la exposición aquí ⟧</button>
        <button type="button" data-m="desc" class="${descIni != null ? 'activo' : ''}" title="${descIni != null ? 'El descarte termina en el punto que suena ahora' : 'Lo que suene desde ahora hasta que pulses otra vez no cuenta'}">${descIni != null ? `✂ Fin del descarte aquí <span class="tenue">(desde ${esc(reloj(descIni))})</span>` : '✂ Descartar desde aquí'}</button>
        ${descIni != null ? '<button type="button" data-m="descNo">Cancelar el descarte</button>' : ''}</p>` : ''}
      <p class="cante-resumen">${e ? `Exposición de <a data-ir="${e[0]}">${esc(reloj(e[0]))}</a> a <a data-ir="${e[1]}">${esc(reloj(e[1]))}</a>: <b>${esc(reloj(c.real))}</b> reales${largo(c.complementario) ? ` · material complementario ${esc(reloj(largo(c.complementario)))}` : ''}`
        : `Sin marcar: todo el audio cuenta como exposición (<b>${esc(reloj(c.real))}</b>).`}${c.descartar.length ? ` · descartado ${esc(reloj(largo(c.descartar)))}` : ''}
        ${e ? ' <button type="button" class="cante-enlace" data-m="quitarExpo">Quitar la exposición</button>' : ''}</p>
      ${c.descartar.length ? `<ul class="cante-descartes">${c.descartar.map(([a, b], i) => `<li>Descartado de <a data-ir="${a}">${esc(reloj(a))}</a> a <a data-ir="${b}">${esc(reloj(b))}</a> <span class="tenue">(${esc(reloj(b - a))})</span> <button type="button" class="cante-enlace" data-m="descQuitar" data-i="${i}">quitar</button></li>`).join('')}</ul>` : ''}`;
  }
  const ICONO_PLAY = '<svg viewBox="0 0 16 16" width="14" height="14" aria-hidden="true"><path d="M4.5 2.8v10.4a.6.6 0 0 0 .9.5l8.1-5.2a.6.6 0 0 0 0-1L5.4 2.3a.6.6 0 0 0-.9.5z" fill="currentColor"/></svg>';
  const ICONO_PAUSA = '<svg viewBox="0 0 16 16" width="14" height="14" aria-hidden="true"><rect x="3.6" y="2.6" width="3" height="10.8" rx=".8" fill="currentColor"/><rect x="9.4" y="2.6" width="3" height="10.8" rx=".8" fill="currentColor"/></svg>';
  const ICONO_REC = '<svg viewBox="0 0 16 16" width="11" height="11" aria-hidden="true"><circle cx="8" cy="8" r="5.5" fill="currentColor"/></svg>';

  // ---------------------------------------------------------------- tramos: cambios (de prueba)
  const tramosActuales = () => normalizar(ficha && ficha.tramos, ficha && ficha.duracion);
  function cambiarTramos(t) {
    ficha.tramos = normalizar(t, ficha.duracion);
    if (!ficha.tramos.exposicion && !ficha.tramos.descartar.length) delete ficha.tramos;
    if (arrastre) { repintarReproductor(); return; }   // mientras se arrastra, solo la línea; al soltar, todo
    cambiado();
  }
  function marca(m, i) {
    const ahora = AUD.currentTime || 0, t = tramosActuales(), dur = Number(ficha.duracion) || 0;
    if (m === 'ini') { const fin = t.exposicion && t.exposicion[1] > ahora + 1 ? t.exposicion[1] : dur; t.exposicion = [ahora, fin]; }
    else if (m === 'fin') { const ini = t.exposicion && t.exposicion[0] < ahora - 1 ? t.exposicion[0] : 0; t.exposicion = [ini, ahora]; }
    else if (m === 'quitarExpo') t.exposicion = null;
    else if (m === 'desc') { if (descIni == null) { descIni = ahora; repintarReproductor(); return; } t.descartar.push([descIni, ahora]); descIni = null; }
    else if (m === 'descNo') { descIni = null; repintarReproductor(); return; }
    else if (m === 'descQuitar') t.descartar.splice(Number(i), 1);
    cambiarTramos(t);
  }

  // ---------------------------------------------------------------- selección del texto (propia, palabra a palabra)
  // Pulsar una palabra la elige (y lleva el audio a ella); arrastrar amplía hasta la palabra sobre la que se suelta; Mayúsculas +
  // clic amplía desde la elegida antes; Esc la quita. Doble clic corrige la palabra.
  function tramoSel() { const [a, b] = selK; return [W[a].t, b + 1 < W.length ? W[b + 1].t : Number(ficha.duracion) || 0]; }
  function pintarSeleccion() {
    if (!principal) return;
    const caja = principal.querySelector('.cante-texto');
    if (caja) {
      caja.querySelectorAll('.w.sel').forEach((x) => x.classList.remove('sel'));
      caja.querySelectorAll('.w.sel-fin').forEach((x) => x.classList.remove('sel-fin'));
      if (selK) for (let k = selK[0]; k <= selK[1]; k++) { const sp = caja.querySelector(`.w[data-k="${k}"]`); if (sp) sp.classList.add('sel'); if (sp && k === selK[1]) sp.classList.add('sel-fin'); }
    }
    principal.querySelectorAll('[data-s="expo"], [data-s="desc"], [data-sv]').forEach((b) => { b.disabled = !selK; });
    const no = principal.querySelector('[data-s="no"]');
    if (no) no.style.visibility = selK ? 'visible' : 'hidden';
    const info = principal.querySelector('.cante-selinfo');
    if (info) {
      if (selK) { const [a, b] = tramoSel(), n = selK[1] - selK[0] + 1; info.textContent = `Selección: ${n === 1 ? '1 palabra' : `${n} palabras`}, ${reloj(a)} – ${reloj(b)}`; }
      else info.textContent = 'Pulsa o arrastra sobre las palabras para seleccionar; doble clic para corregir';
    }
  }
  const palabraEn = (x, y) => { const e = document.elementFromPoint(x, y); const w = e && e.closest && e.closest('.cante-texto .w'); return w ? Number(w.dataset.k) : null; };
  function empezarSeleccion(ev, sp) {
    ev.preventDefault();
    const sel = window.getSelection && window.getSelection();
    if (sel) sel.removeAllRanges();
    const k = Number(sp.dataset.k);
    if (ev.shiftKey && selAncla != null) selK = [Math.min(selAncla, k), Math.max(selAncla, k)];
    else { selAncla = k; selK = [k, k]; if (audio && audio.estado === 'listo') { AUD.currentTime = W[k].t; actualizar(); } }
    pintarSeleccion();
    seleccionando = true;
    const mover = (e2) => {
      // cerca del borde de arriba o de abajo, el texto se desplaza solo
      const r = principal.getBoundingClientRect();
      if (e2.clientY < r.top + 40) principal.scrollTop -= 18; else if (e2.clientY > r.bottom - 40) principal.scrollTop += 18;
      const k2 = palabraEn(e2.clientX, e2.clientY);
      if (k2 != null && selAncla != null) { const n = [Math.min(selAncla, k2), Math.max(selAncla, k2)]; if (!selK || n[0] !== selK[0] || n[1] !== selK[1]) { selK = n; pintarSeleccion(); } }
    };
    const soltar = () => { document.removeEventListener('mousemove', mover); document.removeEventListener('mouseup', soltar); seleccionando = false; };
    document.addEventListener('mousemove', mover);
    document.addEventListener('mouseup', soltar);
  }
  function usarSeleccion(que, h) {
    if (!selK || !ficha) return;
    const [a, z] = tramoSel();
    selK = null; selAncla = null;
    if (que === 'voz') {
      ficha.voces.tramos = asignarVoz(ficha.voces.tramos, a, z, h);
      if (!(h in ficha.voces.nombres)) ficha.voces.nombres = { ...ficha.voces.nombres, [h]: `Hablante ${h + 1}` };
      cambiado();
      return;
    }
    const t = tramosActuales();
    if (que === 'expo') t.exposicion = [a, z]; else t.descartar.push([a, z]);
    cambiarTramos(t);
  }

  /** Lista de voces junto a la etiqueta de una intervención: la elegida pasa a ser la de [a, b] (solo ese trozo) */
  function menuVoz(ancla, a, b, actual) {
    document.querySelectorAll('.cante-menuvoz').forEach((x) => x.remove());
    const f = ficha;
    if (!f || !f.voces) return;
    const hs = Object.keys(f.voces.nombres || {}).map(Number).sort((x, y) => x - y), otra = hs.length ? Math.max(...hs) + 1 : 0;
    const m = document.createElement('div');
    m.className = 'cante-menuvoz';
    m.setAttribute('role', 'menu');
    m.innerHTML = `<p class="tenue">${esc(reloj(a))} – ${esc(reloj(b))}: ¿quién habla?</p>${hs.map((h) => `<button type="button" role="menuitem" data-mv="${h}" ${h === actual ? 'disabled' : ''}><i class="cante-punto v${h % 6}"></i> ${esc(nombreVoz(f, h))}</button>`).join('')}
      <button type="button" role="menuitem" data-mv="${otra}"><i class="cante-punto v${otra % 6}"></i> Otra voz (Hablante ${otra + 1})</button>`;
    document.body.appendChild(m);
    const r = ancla.getBoundingClientRect();
    m.style.left = `${Math.max(8, Math.min(window.innerWidth - m.offsetWidth - 8, r.left))}px`;
    m.style.top = `${r.bottom + m.offsetHeight + 6 > window.innerHeight ? Math.max(8, r.top - m.offsetHeight - 6) : r.bottom + 6}px`;
    const cerrar = () => { m.remove(); document.removeEventListener('mousedown', fuera, true); };
    const fuera = (ev) => { if (!m.contains(ev.target)) cerrar(); };
    setTimeout(() => document.addEventListener('mousedown', fuera, true), 0);
    m.addEventListener('keydown', (ev) => { if (ev.key === 'Escape') { ev.stopPropagation(); cerrar(); ancla.focus && ancla.focus(); } });
    m.querySelectorAll('[data-mv]').forEach((x) => x.addEventListener('click', () => {
      const h = Number(x.dataset.mv);
      cerrar();
      f.voces.tramos = asignarVoz(f.voces.tramos, a, b, h);
      if (!(h in f.voces.nombres)) f.voces.nombres = { ...f.voces.nombres, [h]: `Hablante ${h + 1}` };
      selK = null; selAncla = null;
      cambiado();
    }));
    const primero = m.querySelector('button:not([disabled])');
    if (primero) primero.focus();
  }

  /** Corregir una palabra (o la frase, en los cantes antiguos): vacío la borra; si aparece más veces, se puede cambiar en todas */
  function corregir(span) {
    const k = Number(span.dataset.k), x = W[k];
    if (!x || !ficha) return;
    document.querySelectorAll('.cante-editor').forEach((e) => e.remove());
    const otras = x.p != null ? W.filter((y, i) => i !== k && y.p != null && y.w === x.w).length : 0;
    const ed = document.createElement('div');
    ed.className = 'cante-editor';
    ed.setAttribute('role', 'dialog');
    ed.setAttribute('aria-label', 'Corregir la transcripción');
    ed.innerHTML = `${x.p == null ? `<textarea rows="3">${esc(x.w)}</textarea>` : `<input type="text" value="${esc(x.w)}">`}
      ${otras ? `<label class="cante-editor-todas"><input type="checkbox"> Cambiar también las otras ${otras} apariciones de «${esc(x.w)}»</label>` : ''}
      <p class="cante-botones"><button type="button" class="primario" data-e="ok">Cambiar</button><button type="button" data-e="no">Cancelar</button><span class="tenue">Vacío = borrar · Intro cambia · Esc cancela</span></p>`;
    document.body.appendChild(ed);
    const r = span.getBoundingClientRect();
    ed.style.left = `${Math.max(8, Math.min(window.innerWidth - ed.offsetWidth - 8, r.left))}px`;
    ed.style.top = `${Math.min(window.innerHeight - ed.offsetHeight - 8, r.bottom + 6)}px`;
    const campo = ed.querySelector('input[type="text"], textarea');
    campo.focus();
    campo.select();
    const cerrar = () => ed.remove();
    const aplicar = () => {
      const nuevoTexto = campo.value.replace(/\s+/g, ' ').trim();
      const todas = !!(ed.querySelector('.cante-editor-todas input') || {}).checked;
      cerrar();
      if (nuevoTexto === x.w) return;
      const segs = JSON.parse(JSON.stringify(ficha.segmentos || []));
      const poner = (y) => { if (y.p == null) segs[y.s].texto = nuevoTexto; else segs[y.s].palabras[y.p][1] = nuevoTexto; };
      poner(x);
      if (todas) W.forEach((y) => { if (y.p != null && y.w === x.w) poner(y); });
      segs.forEach((sg) => { if (sg.palabras && sg.palabras.length) { sg.palabras = sg.palabras.filter((p) => p[1]); sg.texto = sg.palabras.map((p) => p[1]).join(' '); } });
      ficha.segmentos = segs.filter((sg) => sg.texto);
      ficha.texto = ficha.segmentos.map((sg) => sg.texto).join(' ');
      ficha.editado = true;
      selK = null; selAncla = null;
      cambiado();
    };
    ed.querySelector('[data-e="ok"]').addEventListener('click', aplicar);
    ed.querySelector('[data-e="no"]').addEventListener('click', cerrar);
    campo.addEventListener('keydown', (ev) => {
      if (ev.key === 'Escape') { ev.stopPropagation(); cerrar(); }
      if (ev.key === 'Enter' && !ev.shiftKey) { ev.preventDefault(); aplicar(); }
    });
  }

  // ---------------------------------------------------------------- acciones del cante (de prueba)
  function avisar(texto, deshacer) {
    const z = principal && principal.querySelector('.cante-avisos');
    if (!z) return;
    z.innerHTML = `<p class="cante-aviso-flotante"><span>${esc(texto)}</span>${deshacer ? '<button type="button" class="cante-enlace" data-c="avisoDeshacer">Deshacer</button>' : ''}</p>`;
    z.deshacer = deshacer || null;
    clearTimeout(z.reloj);
    z.reloj = setTimeout(() => { z.innerHTML = ''; z.deshacer = null; }, 7000);
  }

  function confirmar(texto, boton, alAceptar) {
    const z = principal.querySelector('.cante-confirmar');
    if (!z) return;
    z.innerHTML = `<div class="cante-pregunta" role="alertdialog" aria-label="${esc(texto)}"><p>${esc(texto)}</p>
      <p class="cante-botones"><button type="button" class="peligro" data-si>${esc(boton)}</button><button type="button" data-no>Cancelar</button></p></div>`;
    z.querySelector('[data-si]').addEventListener('click', () => { z.innerHTML = ''; alAceptar(); });
    z.querySelector('[data-no]').addEventListener('click', () => { z.innerHTML = ''; });
    z.querySelector('[data-no]').focus();
  }

  function accion(a) {
    if (a === 'nuevo') { nuevo = !nuevo; if (!nuevo) cerrarAdjuntos(); pintarNuevo(); const b = principal.querySelector('.cante-nuevo-boton'); if (b) b.setAttribute('aria-expanded', String(nuevo)); return; }
    if (a === 'cerrarNuevo') { nuevo = false; cerrarAdjuntos(); pintarNuevo(); return; }
    if (a === 'empezar') { empezarGrabacion(); return; }
    if (a === 'adjuntar' || a === 'adjMas') { const i = principal.querySelector('#c-ficheros'); if (i) { i.value = ''; i.click(); } return; }
    if (a === 'adjCancelar') { cerrarAdjuntos(); pintarNuevo(); return; }
    if (a === 'juntar') { juntar(); return; }
    if (a === 'terminar') { terminarGrabacion(); return; }
    if (a === 'descartar') {
      const z = principal.querySelector('.cante-grab-confirmar');
      if (z) {
        z.innerHTML = '<p>¿Descartar este cante? <button type="button" class="peligro" data-c="descartarSi">Descartar</button> <button type="button" data-c="descartarNo">Seguir</button></p>';
        z.querySelector('[data-c="descartarNo"]').focus();
      }
      return;
    }
    if (a === 'descartarSi') { pararGrabacion(); pintar(); if (elegido) abrir(elegido, false); return; }
    if (a === 'descartarNo') { const z = principal.querySelector('.cante-grab-confirmar'); if (z) z.innerHTML = ''; return; }
    if (a === 'avisoDeshacer') { const z = principal.querySelector('.cante-avisos'); if (z && z.deshacer) { const f = z.deshacer; z.innerHTML = ''; z.deshacer = null; f(); } return; }
    if (!ficha) return;
    if (a === 'guardar') { ficha.guardado = new Date().toISOString(); selK = null; descIni = null; cambiado(); avisar('Cante guardado (de prueba): ahora solo se ve la exposición.'); return; }
    if (a === 'editar') { delete ficha.guardado; cambiado(); return; }
    // transcribir e identificar voces: de prueba (trabajos.js), con las reglas del panel
    const sinAudio = audio && audio.id === ficha.id && /^(falta|icloud|error|sin-ruta)$/.test(audio.estado);
    if (a === 'transcribir' || a === 'retranscribir') {
      if (!T()) { avisar('La transcripción se hace en VS Code (whisper, en el Mac): la app todavía no transcribe.'); return; }
      if (a === 'retranscribir' && sinAudio) { avisar('El audio de este cante no está en este Mac: sin él no se puede volver a transcribir.'); return; }
      T().transcribir({ id: ficha.id, codigo: ficha.codigo, duracion: ficha.duracion });
      return;
    }
    if (a === 'voces') {
      if (!T()) { avisar('Identificar voces se hace en VS Code (en el Mac): la app todavía no lo hace.'); return; }
      if (sinAudio) { avisar('El audio de este cante no está en este Mac: sin él no se pueden identificar las voces.'); return; }
      const sel = principal.querySelector('.cante-nvoces');
      const r = T().identificar({ id: ficha.id, codigo: ficha.codigo, duracion: ficha.duracion, n: sel ? Number(sel.value) || 0 : Number(guardado().leer('canteNVoces', 0)) || 0 });
      if (!r.ok) avisar(r.error);
      return;
    }
    if (a === 'cancelar') { if (T()) T().cancelar(); return; }
    if (a === 'quitarCola') { if (T()) { T().quitar(ficha.id); avisar(`El cante de ${ficha.codigo} sale de la cola: queda pendiente.`); } return; }
    if (a === 'deshacer') {
      const id = ficha.id;
      if (originales.has(id)) {
        prueba.delete(id);
        ficha = JSON.parse(originales.get(id));
        selK = null; descIni = null;
        rehacerLista();
        pintarHistorial();
        pintarDetalle();
      } else quitarDeLaLista(id);
      return;
    }
    if (a === 'eliminar') {
      const id = ficha.id;
      confirmar(originales.has(id) ? '¿Eliminar este cante? Es de prueba: el de tu Mac no se toca.' : '¿Quitar este cante de prueba?', 'Eliminar', () => {
        const eraDeCarpeta = originales.has(id);
        quitarDeLaLista(id);
        if (eraDeCarpeta) avisar('Cante eliminado (de prueba): sigue en tu Mac.', () => { eliminados.delete(id); rehacerLista(); elegido = id; pintar(); abrir(id, false); });
      });
    }
  }

  function quitarDeLaLista(id) {
    if (T()) T().quitar(id);   // si se estaba transcribiendo o identificando sus voces (de prueba), se para
    if (originales.has(id)) eliminados.add(id);
    else {
      const f = prueba.get(id);
      if (f && f._url) URL.revokeObjectURL(f._url);
      prueba.delete(id);
    }
    rehacerLista();
    AUD.pause();
    ficha = null;
    elegido = (lista[0] || {}).id || null;
    pintar();
    if (elegido) abrir(elegido, false);
  }

  // ---------------------------------------------------------------- nuevo cante: tema, objetivo, micrófono; grabación de muestra y adjuntos
  /** Temas para elegir: los de la semana en curso del calendario primero y luego todos, por ejercicio y parte */
  function cargarTemasForm() {
    if (!temasForm) {
      temasForm = (async () => {
        const temario = await window.Datos.temario();
        let semana = [];
        try {
          const C = await window.Modulos.cargar('main/extension/calendario.js');
          const ficheros = (await window.Datos.lista('progreso/calendarios')).filter((e) => !e.carpeta && e.nombre.endsWith('.json'));
          // el calendario de vueltas más reciente (el que abre la pestaña Calendario), como el panel
          const cal = (await Promise.all(ficheros.map((e) => window.Datos.json(`progreso/calendarios/${e.nombre}`))))
            .filter((c) => c && c.id && Array.isArray(c.semanas) && c.semanas.length).sort((a, b) => (b.creado || '').localeCompare(a.creado || ''))[0];
          const h = hoyIso();
          const w = cal ? cal.semanas.findIndex((s, i) => C.inicioSemana(cal, i) <= h && h <= s.cante) : -1;
          if (w >= 0) { const s = cal.semanas[w]; semana = s.orden && s.orden.length === (s.temas || []).length ? s.orden : s.temas || []; }
        } catch { /* sin calendario: solo la lista */ }
        return { temas: (temario && temario.temas) || [], semana };
      })();
    }
    return temasForm;
  }

  async function pintarNuevo() {
    const sitio = principal && principal.querySelector('.cante-nuevo-sitio');
    if (!sitio) return;
    if (sitio.querySelector('#c-tema')) preferenciasForm();   // lo que se haya escrito no se pierde al repintar
    if (!nuevo) { sitio.innerHTML = ''; return; }
    if (!sitio.innerHTML) sitio.innerHTML = '<section class="cante-nuevo"><p class="cargando">Preparando…</p></section>';
    const { temas, semana } = await cargarTemasForm();
    if (!nuevo || !principal.querySelector('.cante-nuevo-sitio')) return;
    const pref = guardado().leer('canteNuevo', {});
    const titulo = Object.fromEntries(temas.map((t) => [t.codigo, t.titulo]));
    // como en el panel: el último elegido, el tema abierto (en el editor de la app), el primero de la semana en curso o el primero
    const ed = window.PantallaEditor && window.PantallaEditor.resumen ? window.PantallaEditor.resumen() : {};
    const abierto = ed.activa && titulo[ed.activa] ? ed.activa : null;
    const sem = semana.filter((c) => titulo[c]);
    const elegidoTema = [pref.tema, abierto, sem[0], temas[0] && temas[0].codigo].find((c) => c && titulo[c]);
    const opt = (c) => `<option value="${esc(c)}" ${c === elegidoTema ? 'selected' : ''}>${esc(c)} · ${esc(titulo[c] || '')}</option>`;
    const grupos = [['3', 'A'], ['3', 'B'], ['4', 'A'], ['4', 'B']].map(([e, p]) => {
      const xs = temas.filter((t) => t.ejercicio === e && t.parte === p);
      return xs.length ? `<optgroup label="${e}.º ejercicio · parte ${p}">${xs.map((t) => opt(t.codigo)).join('')}</optgroup>` : '';
    }).join('');
    sitio.querySelector('.cante-nuevo').outerHTML = `<section class="cante-nuevo" aria-label="Nuevo cante">
      <div class="cante-nuevo-campos">
        <label class="cante-campo cante-campo-tema">Tema<select id="c-tema">${abierto ? `<optgroup label="Tema abierto en el editor">${opt(abierto)}</optgroup>` : ''}${sem.length ? `<optgroup label="Semana en curso del calendario">${sem.map(opt).join('')}</optgroup>` : ''}${grupos}</select></label>
        <label class="cante-campo">Tiempo objetivo<span class="cante-con-unidad"><input id="c-obj" type="number" min="0" max="240" step="1" value="${esc(pref.objetivo != null ? pref.objetivo : 30)}"> min</span></label>
        <label class="cante-campo">Micrófono<select id="c-mic"><option>Automático</option></select></label>
      </div>
      <p class="cante-botones"><button type="button" class="primario" data-c="empezar" ${adj ? 'disabled' : ''}>${ICONO_REC} Empezar cante</button>
        <button type="button" data-c="adjuntar">📎 Adjuntar audio</button><button type="button" data-c="cerrarNuevo">Cancelar</button></p>
      ${adj ? adjuntos() : `<p class="tenue cante-nuevo-ayuda">Vista previa de cómo será en la app: <em>Empezar cante</em> enseña el cronómetro, pero no graba (grabar sigue en VS Code);
        con <em>Adjuntar audio</em> eliges audios ya grabados (notas de voz, WhatsApp…) y se ve cómo se juntan en un cante. Lo que crees aquí es de prueba y no se guarda.</p>`}
      <input type="file" id="c-ficheros" accept="audio/*,video/*,.m4a,.mp3,.wav,.opus,.ogg,.aac" multiple hidden>
    </section>`;
  }

  /** Tarjeta de los audios elegidos: orden, fecha del cante y «Juntar» */
  function adjuntos() {
    const xs = adj.archivos;
    const total = xs.reduce((n, x) => n + (x.duracion || 0), 0);
    const tam = (n) => (n > 1e6 ? `${(n / 1e6).toFixed(1).replace('.', ',')} MB` : `${Math.max(1, Math.round((n || 0) / 1e3))} KB`);
    return `<div class="cante-adj">
      <p><b>${xs.length === 1 ? '1 audio' : `${xs.length} audios`}</b> · ${esc(reloj(total))} en total. Se juntan en este orden:</p>
      <ol class="cante-adj-lista">${xs.map((x, i) => `<li><span class="cante-adj-nombre" title="${esc(x.nombre)}">${esc(x.nombre)}</span>
        <span class="tenue">${x.duracion != null ? esc(reloj(x.duracion)) : '¿?'} · ${esc(tam(x.bytes))}${x.fecha ? ` · ${esc(fechaCorta(x.fecha))}` : ''}</span>
        <span class="cante-adj-bot"><button type="button" data-a="subir" data-i="${i}" ${i ? '' : 'disabled'} aria-label="Subir" title="Subir">↑</button><button type="button" data-a="bajar" data-i="${i}" ${i < xs.length - 1 ? '' : 'disabled'} aria-label="Bajar" title="Bajar">↓</button><button type="button" data-a="quitar" data-i="${i}" aria-label="Quitar" title="Quitar">✕</button></span></li>`).join('')}</ol>
      <label class="cante-campo cante-campo-fecha">Fecha del cante<input id="c-fecha" type="datetime-local" value="${esc(adj.fecha)}"></label>
      <p class="tenue">Por defecto, la del audio más antiguo. Tus ficheros no se tocan.</p>
      <p class="cante-botones"><button type="button" class="primario" data-c="juntar" ${xs.length ? '' : 'disabled'}>${xs.length > 1 ? 'Juntar y crear el cante' : 'Crear el cante'}</button>
        <button type="button" data-c="adjMas">Añadir más</button><button type="button" data-c="adjCancelar">Quitar los audios</button></p></div>`;
  }

  function cerrarAdjuntos() {
    if (adj) for (const x of adj.archivos) if (x.url && !x.usado) URL.revokeObjectURL(x.url);
    adj = null;
  }

  /** Duración de un audio elegido: la lee el reproductor de la página (si no puede, queda sin saber) */
  function duracionDe(url) {
    return new Promise((listo) => {
      const a = new Audio();
      const fin = (v) => { clearTimeout(reloj2); a.removeAttribute('src'); listo(v); };
      const reloj2 = setTimeout(() => fin(null), 5000);
      a.preload = 'metadata';
      a.addEventListener('loadedmetadata', () => fin(Number.isFinite(a.duration) ? a.duration : null));
      a.addEventListener('error', () => fin(null));
      a.src = url;
    });
  }

  async function ficherosElegidos(input) {
    const fs = [...(input.files || [])];
    if (!fs.length) return;
    const nuevos = await Promise.all(fs.map(async (f) => {
      const url = URL.createObjectURL(f);
      return { nombre: f.name, bytes: f.size, fecha: f.lastModified ? new Date(f.lastModified).toISOString() : null, duracion: await duracionDe(url), url };
    }));
    if (!adj) adj = { archivos: [], fecha: '' };
    const ya = new Set(adj.archivos.map((x) => `${x.nombre}|${x.bytes}`));
    adj.archivos.push(...nuevos.filter((x) => !ya.has(`${x.nombre}|${x.bytes}`)).sort((a, b) => String(a.fecha).localeCompare(String(b.fecha))));
    const fechas = adj.archivos.map((x) => x.fecha).filter(Boolean).sort();
    adj.fecha = local(fechas.length ? new Date(fechas[0]) : new Date());
    if (!adj.archivos.length) adj = null;
    pintarNuevo();
  }

  function preferenciasForm() {
    const tema = principal.querySelector('#c-tema'), obj = principal.querySelector('#c-obj'), mic = principal.querySelector('#c-mic');
    const p = { tema: tema ? tema.value : null, objetivo: obj ? Math.max(0, Number(obj.value) || 0) : 30, micro: mic ? mic.value : 'Automático' };
    guardado().poner('canteNuevo', { tema: p.tema, objetivo: p.objetivo });
    return p;
  }
  async function tituloDe(codigo) {
    const { temas } = await cargarTemasForm();
    return (temas.find((t) => t.codigo === codigo) || {}).titulo || '';
  }

  /** Un cante de prueba en la lista (pendiente de transcribir), como el que crea el panel al terminar o al juntar */
  function crearDePrueba({ codigo, titulo, objetivo, duracion, fecha, micro, origen, archivos, url }) {
    const d = new Date(fecha);
    let id = `${d.getFullYear()}-${dos(d.getMonth() + 1)}-${dos(d.getDate())}_${dos(d.getHours())}${dos(d.getMinutes())}_${codigo}`;
    for (let n = 2; lista.some((x) => x.id === id) || prueba.has(id); n++) id = id.replace(/(-\d+)?$/, `-${n}`);
    const f = { id, codigo, titulo, fecha: d.toISOString(), duracion: Math.round(duracion || 0), objetivo: Math.round((objetivo || 0) * 60), micro: micro || '',
      audio: null, estado: 'pendiente', segmentos: [], texto: '', ...(origen ? { origen, archivos } : {}), _url: url || null };
    prueba.set(id, f);
    rehacerLista();
    nuevo = false;
    ficha = null;
    elegido = id;
    pintar();
    abrir(id, false);
  }

  async function juntar() {
    if (!adj || !adj.archivos.length) return;
    const p = preferenciasForm();
    const fe = principal.querySelector('#c-fecha');
    const xs = adj.archivos;
    // con un solo audio, se puede escuchar aquí mismo (desde la memoria); con varios, la unión la haría VS Code
    const url = xs.length === 1 ? xs[0].url : null;
    if (url) xs[0].usado = true;
    const datos = { codigo: p.tema, titulo: await tituloDe(p.tema), objetivo: p.objetivo, micro: '', duracion: xs.reduce((n, x) => n + (x.duracion || 0), 0),
      fecha: fe && fe.value ? new Date(fe.value) : new Date(), origen: 'adjunto', archivos: xs.map((x) => x.nombre), url };
    cerrarAdjuntos();
    crearDePrueba(datos);
  }

  // ---- grabación de muestra: el cronómetro, el objetivo y el nivel del micrófono (simulado), como en el panel
  async function empezarGrabacion() {
    const p = preferenciasForm();
    if (!p.tema) return;
    AUD.pause();
    G = { codigo: p.tema, titulo: await tituloDe(p.tema), objetivo: p.objetivo * 60, micro: p.micro, inicio: Date.now() };
    nuevo = false;
    pintarGrabando();
  }
  function pintarGrabando() {
    principal.innerHTML = `<section class="cante cante-grabando" aria-label="Grabando">
      <p class="cante-grab-tema"><span class="cante-punto-rec" aria-hidden="true"></span>Grabando · <b>${esc(G.codigo)}</b> ${esc(G.titulo)}</p>
      <p class="cante-grab-aviso">Vista previa: no se graba nada. Grabar sigue en VS Code.</p>
      <div class="cante-reloj" role="timer" aria-live="off">00:00</div>
      ${G.objetivo ? '<div class="cante-objetivo"><span class="cante-barra"><span class="cante-prog"></span></span><p class="tenue cante-resto"></p></div>' : ''}
      <div class="cante-nivel"><span class="tenue">${esc(G.micro || 'Micrófono')}</span><span class="cante-medidor" title="Nivel simulado: la app no usa el micrófono"><span class="cante-nivel-barra"></span></span></div>
      <p class="cante-botones"><button type="button" class="primario grande" data-c="terminar">■ Terminar</button><button type="button" class="grande" data-c="descartar">Descartar</button></p>
      <div class="cante-grab-confirmar"></div>
    </section>`;
    clearInterval(tic);
    tic = setInterval(actualizarReloj, 250);
    actualizarReloj();
    const t = principal.querySelector('[data-c="terminar"]');
    if (t) t.focus();
  }
  function actualizarReloj() {
    if (!G || !principal) return;
    const seg = (Date.now() - G.inicio) / 1000;
    const r = principal.querySelector('.cante-reloj');
    if (!r) { clearInterval(tic); return; }
    r.textContent = reloj(seg);
    if (G.objetivo) {
      const pasado = seg > G.objetivo;
      r.classList.toggle('pasado', pasado);
      const p = principal.querySelector('.cante-prog');
      p.style.width = `${Math.min(100, (seg / G.objetivo) * 100)}%`;
      p.classList.toggle('pasado', pasado);
      principal.querySelector('.cante-resto').textContent = pasado ? `+${reloj(seg - G.objetivo)} sobre el objetivo de ${minutosTexto(G.objetivo)}` : `Objetivo ${minutosTexto(G.objetivo)} · quedan ${reloj(G.objetivo - seg)}`;
    }
    // nivel simulado: una voz que sube y baja (la app no usa el micrófono)
    const n = principal.querySelector('.cante-nivel-barra');
    if (n) n.style.width = `${Math.round(35 + 25 * Math.sin(seg * 2.1) + 18 * Math.sin(seg * 5.3 + 1) + 8 * Math.sin(seg * 13))}%`;
  }
  function pararGrabacion() { clearInterval(tic); tic = null; G = null; }
  function terminarGrabacion() {
    const g = G;
    pararGrabacion();
    crearDePrueba({ codigo: g.codigo, titulo: g.titulo, objetivo: g.objetivo / 60, duracion: (Date.now() - g.inicio) / 1000, fecha: new Date(g.inicio), micro: g.micro });
  }

  // ---------------------------------------------------------------- audio
  /** Busca el audio del cante (el de la ficha o su copia .m4a) y lo deja en el reproductor; el panel lo guarda en la carpeta de audios */
  async function prepararAudio(f, reintento) {
    AUD.pause();
    if (audio && audio.url && audio.url.startsWith('blob:') && audio.propio) URL.revokeObjectURL(audio.url);
    if (prueba.has(f.id) && !originales.has(f.id)) {
      // cante de prueba: solo tiene audio si se adjuntó uno solo (se escucha desde la memoria)
      audio = f._url ? { id: f.id, url: f._url, estado: 'listo' } : { id: f.id, url: null, estado: 'nuevo' };
      if (f._url) AUD.src = f._url;
      repintarReproductor();
      return;
    }
    const nombres = [...new Set([f.audio, String(f.audio || '').replace(/\.wav$/i, '.m4a')].filter(Boolean))];
    audio = { id: f.id, url: null, estado: 'cargando', intentos: reintento ? (audio && audio.intentos) || 0 : 0 };
    let encontrado = null, enIcloud = false, sinRuta = false;
    for (const n of nombres) {
      const r = await sondear(n);
      if (r === 'ok') { encontrado = n; break; }
      if (r === 'icloud') enIcloud = true;
      if (r === 'sin-ruta') sinRuta = true;
    }
    if (!audio || audio.id !== f.id) return;
    if (!encontrado) {
      audio.estado = enIcloud ? 'icloud' : sinRuta ? 'sin-ruta' : 'falta';
      if (enIcloud && audio.intentos < 20) { audio.intentos++; setTimeout(() => { if (audio && audio.id === f.id && audio.estado === 'icloud') prepararAudio(f, true); }, 4000); }
      repintarReproductor();
      return;
    }
    audio.url = `/audio/${encodeURIComponent(encontrado)}`;
    audio.nombre = encontrado;
    pedirOnda(encontrado);
    AUD.src = audio.url;
    AUD.playbackRate = guardado().leer('canteVelocidad', 1) || 1;
    audio.estado = 'listo';
    repintarReproductor();
  }

  /**
   * ¿Está el audio? Pide solo sus dos primeros bytes. 'ok' | 'falta' | 'icloud' (la envoltura lo está bajando de iCloud) |
   * 'sin-ruta' (la app instalada es anterior a la 0.2 y aún no sabe servir audios: hay que volver a instalarla)
   */
  async function sondear(nombre) {
    try {
      const r = await fetch(`/audio/${encodeURIComponent(nombre)}`, { headers: { Range: 'bytes=0-1' }, cache: 'no-store' });
      if (r.ok) return 'ok';
      if (r.status === 503) return 'icloud';
      return /No existe: audio/.test(await r.text()) ? 'sin-ruta' : 'falta';
    } catch { return 'falta'; }
  }

  // Si la página no puede reproducir el audio directamente desde la envoltura, se trae entero y se reproduce desde la memoria
  AUD.addEventListener('error', async () => {
    if (!audio || audio.estado !== 'listo' || !audio.url || audio.url.startsWith('blob:')) {
      if (audio && audio.url && audio.url.startsWith('blob:')) { audio.estado = 'error'; repintarReproductor(); }
      return;
    }
    try {
      const id = audio.id;
      const r = await fetch(audio.url, { cache: 'no-store' });
      if (!r.ok) throw new Error(String(r.status));
      const blob = await r.blob();
      if (!audio || audio.id !== id) return;
      const t = AUD.currentTime || 0;
      audio.url = URL.createObjectURL(blob);
      audio.propio = true;
      AUD.src = audio.url;
      AUD.currentTime = t;
    } catch {
      if (audio) { audio.estado = 'error'; repintarReproductor(); }
    }
  });

  function repintarReproductor() {
    const r = principal && principal.querySelector('.cante-reproductor');
    if (!r || !ficha || !audio || audio.id !== ficha.id) return;
    const c = calcular(ficha);
    r.innerHTML = reproductor(ficha, c);
    const ed = principal.querySelector('.cante-edicion');
    if (ed) ed.innerHTML = edicion(ficha, c);
    dibujarOnda();
    actualizar();
  }

  // ---------------------------------------------------------------- forma de onda (main/APP.md §12)
  const hayPuente = () => !!(window.Nativo && window.Nativo.disponible());

  /**
   * La onda del cante a la vista, si se espera: con la envoltura (fuera de la app no hay quien la calcule) y con el audio de la
   * carpeta de los cantes (no los de prueba). Mientras se busca el audio o llega la onda, {estado: 'cargando'}. Si no, null.
   */
  function ondaDe(f) {
    if (!hayPuente() || !audio || audio.id !== f.id || !(audio.estado === 'listo' || audio.estado === 'cargando')) return null;
    if (prueba.has(f.id) && !originales.has(f.id)) return null;
    return (audio.nombre && ondas.get(audio.nombre)) || { estado: 'cargando' };
  }

  /** Pide la onda de un audio a la envoltura (una vez; si falló, otra vez al volver a abrirlo) y la dibuja al llegar */
  function pedirOnda(nombre) {
    if (!nombre || !hayPuente()) return;
    const antes = ondas.get(nombre);
    if (antes && antes.estado !== 'error') return;
    const o = { estado: 'cargando' };
    ondas.set(nombre, o);
    window.Nativo.pedir('onda', { fichero: nombre }, 180000)
      .then((r) => {
        o.onda = Array.isArray(r.onda) ? r.onda : [];
        o.paso = Number(r.paso) || 0.1;
        o.estado = o.onda.length ? 'lista' : 'error';
        if (!o.onda.length) o.error = 'El audio no tiene sonido.';
      })
      .catch((e) => { o.estado = e && e.codigo === 'op' ? 'vieja' : 'error'; o.error = (e && e.message) || ''; })
      .then(() => { if (audio && audio.nombre === nombre) repintarReproductor(); });
  }

  /**
   * Dibuja la onda en su lienzo: barras de 2 px con 1 px de hueco; cada una, el sonido más alto de su trozo de tiempo, del color
   * del tramo en que cae (exposición, material complementario o descartado). Se dibuja de nuevo al repintar el reproductor, al
   * cambiar los tramos, al cambiar el ancho y al pasar a modo claro u oscuro.
   */
  function dibujarOnda() {
    const cv = principal && principal.querySelector('canvas.cante-onda');
    if (!cv || !ficha) return;
    const w = cv.clientWidth, h = cv.clientHeight;
    if (!w || !h) return;
    const dpr = window.devicePixelRatio || 1;
    if (cv.width !== Math.round(w * dpr) || cv.height !== Math.round(h * dpr)) { cv.width = Math.round(w * dpr); cv.height = Math.round(h * dpr); }
    const g = cv.getContext('2d');
    g.setTransform(dpr, 0, 0, dpr, 0, 0);
    g.clearRect(0, 0, w, h);
    const on = ondaDe(ficha);
    if (!on || on.estado !== 'lista') return;
    const css = getComputedStyle(cv);
    const color = { exposicion: css.getPropertyValue('--t-expo').trim(), complementario: css.getPropertyValue('--t-comp').trim(), descartado: css.getPropertyValue('--t-desc').trim() };
    const c = calcular(ficha);
    const dur = Number(ficha.duracion) || 1, o = on.onda, paso = on.paso, fin = o.length * paso;
    const ANCHO = 2, PASO = 3, mitad = h / 2, alto = h / 2 - 3;
    for (let x = 0; x + ANCHO <= w; x += PASO) {
      const t0 = (x / w) * dur, t1 = ((x + PASO) / w) * dur;
      if (t0 >= fin) break;   // el audio acaba antes que la línea
      const i0 = Math.floor(t0 / paso), i1 = Math.max(i0 + 1, Math.ceil(t1 / paso));
      let m = 0;
      for (let i = i0; i < i1 && i < o.length; i++) if (o[i] > m) m = o[i];
      const a = Math.max(1, (m / 100) * alto);
      g.fillStyle = color[tipoEn(c, (t0 + t1) / 2)] || color.exposicion;
      g.fillRect(x, mitad - a, ANCHO, a * 2);
    }
  }

  function irA(t, tocar) {
    if (!audio || audio.estado !== 'listo' || !ficha) return;
    AUD.currentTime = Math.max(0, Math.min(Number(ficha.duracion) || 0, Number(t) || 0));
    if (tocar && AUD.paused) AUD.play().catch(() => {});
    actualizar();
  }

  function alternar() {
    if (!audio || audio.estado !== 'listo') return;
    if (AUD.paused) AUD.play().catch(() => {}); else AUD.pause();
  }

  /** Lo que depende del instante: tiempo, cabezal, botón y la palabra que suena (que se sigue con la vista si no se ha desplazado a mano) */
  function actualizar() {
    if (!principal || !ficha) return;
    const t = AUD.currentTime || 0;
    const dur = Number(ficha.duracion) || 1;
    const ahora = principal.querySelector('.cante-ahora');
    if (ahora) ahora.textContent = reloj(t);
    const cab = principal.querySelector('.cante-cabezal');
    if (cab) cab.style.left = `${(Math.min(dur, t) / dur) * 100}%`;
    const linea = principal.querySelector('.cante-linea');
    if (linea) linea.setAttribute('aria-valuenow', String(Math.round(t)));
    const b = principal.querySelector('.cante-play');
    if (b) {
      const play = AUD.paused;
      if (b.dataset.estado !== String(play)) { b.dataset.estado = String(play); b.innerHTML = play ? ICONO_PLAY : ICONO_PAUSA; b.setAttribute('aria-label', play ? 'Escuchar' : 'Pausa'); }
    }
    if (descIni != null) {
      const en = principal.querySelector('.cante-tramo.en-curso');
      if (en) { const a = Math.min(descIni, t), z = Math.max(descIni, t); en.style.left = `${(a / dur) * 100}%`; en.style.width = `${((z - a) / dur) * 100}%`; }
    }
    if (!W.length) return;
    let lo = 0, hi = W.length - 1, k = -1;
    while (lo <= hi) { const m = (lo + hi) >> 1; if (W[m].t <= t) { k = m; lo = m + 1; } else hi = m - 1; }
    if (k === wActual) return;
    const antes = wActual >= 0 && principal.querySelector(`.w[data-k="${wActual}"]`);
    if (antes) antes.classList.remove('actual');
    wActual = k;
    const sp = k >= 0 && principal.querySelector(`.w[data-k="${k}"]`);
    if (!sp) return;
    sp.classList.add('actual');
    if (!AUD.paused && !seleccionando && Date.now() - desplazadoA > 4000) {
      const r = sp.getBoundingClientRect();
      const m = principal.getBoundingClientRect();
      const arriba = m.top + (principal.querySelector('.cante-fijo') || { offsetHeight: 0 }).offsetHeight + 40;
      if (r.top < arriba || r.bottom > m.bottom - 60) sp.scrollIntoView({ block: 'center', behavior: matchMedia('(prefers-reduced-motion: reduce)').matches ? 'auto' : 'smooth' });
    }
  }

  let animando = false;
  function bucle() {
    if (AUD.paused) { animando = false; actualizar(); return; }
    actualizar();
    requestAnimationFrame(bucle);
  }
  AUD.addEventListener('play', () => { if (!animando) { animando = true; requestAnimationFrame(bucle); } });
  AUD.addEventListener('pause', actualizar);
  AUD.addEventListener('seeked', actualizar);
  AUD.addEventListener('loadedmetadata', () => {
    // cante de prueba con un audio adjuntado cuya duración no se supo al elegirlo: la del reproductor
    if (ficha && audio && audio.id === ficha.id && prueba.has(ficha.id) && !originales.has(ficha.id) && !(ficha.duracion > 0) && Number.isFinite(AUD.duration)) {
      ficha.duracion = Math.round(AUD.duration);
      rehacerLista();
      pintarHistorial();
      pintarDetalle();
      return;
    }
    if (audio && audio.estado === 'cargando') { audio.estado = 'listo'; repintarReproductor(); }
  });

  // ---------------------------------------------------------------- eventos
  let conectado = null;
  function conectar() {
    if (conectado === principal) return;
    conectado = principal;
    // la onda se vuelve a dibujar al cambiar el ancho (la ventana, o el menú al plegarse o desplegarse)
    if (window.ResizeObserver) new ResizeObserver(() => requestAnimationFrame(dibujarOnda)).observe(principal);
    principal.addEventListener('click', (ev) => {
      if (!principal.querySelector('.cante')) return;
      const t = ev.target;
      const c = t.closest('[data-c]');
      if (c && !c.disabled) { accion(c.dataset.c); return; }
      const fila = t.closest('.cante-fila');
      if (fila) {
        ev.preventDefault();
        if (fila.dataset.id !== elegido) { AUD.pause(); abrir(fila.dataset.id, true); }
        return;
      }
      const s = t.closest('[data-s]');
      if (s) { if (s.dataset.s === 'no') { selK = null; selAncla = null; pintarSeleccion(); } else usarSeleccion(s.dataset.s); return; }
      const sv = t.closest('[data-sv]');
      if (sv) { usarSeleccion('voz', Number(sv.dataset.sv)); return; }
      const q = t.closest('[data-quitar]');
      if (q) {
        const tr = tramosActuales();
        if (q.dataset.quitar === 'e') tr.exposicion = null; else tr.descartar.splice(Number(q.dataset.quitar.slice(1)), 1);
        cambiarTramos(tr);
        return;
      }
      const hk = t.closest('[data-hk]');
      if (hk && ficha) {
        // la intervención entera: las palabras seguidas de la misma voz
        let k0 = Number(hk.dataset.hk), k1 = k0;
        const h = W[k0].h;
        while (k0 > 0 && W[k0 - 1].h === h) k0--;
        while (k1 + 1 < W.length && W[k1 + 1].h === h) k1++;
        menuVoz(hk, W[k0].t, k1 + 1 < W.length ? W[k1 + 1].t : Number(ficha.duracion) || 0, h);
        return;
      }
      const m = t.closest('[data-m]');
      if (m) { marca(m.dataset.m, m.dataset.i); return; }
      const w = t.closest('.w');
      if (w) {
        // guardado: pulsar una palabra la hace sonar; sin guardar, la palabra se elige (y el audio va a ella: empezarSeleccion)
        if (ficha && ficha.guardado) { const x = W[Number(w.dataset.k)]; if (x) irA(x.t, true); }
        return;
      }
      const ir = t.closest('[data-ir]');
      if (ir) { irA(Number(ir.dataset.ir), true); return; }
      const r = t.closest('[data-r]');
      if (r) { if (r.dataset.r === 'play') alternar(); else irA((AUD.currentTime || 0) + Number(r.dataset.r), false); return; }
      const v = t.closest('[data-vel]');
      if (v) {
        AUD.playbackRate = Number(v.dataset.vel);
        guardado().poner('canteVelocidad', AUD.playbackRate);
        for (const x of principal.querySelectorAll('[data-vel]')) x.setAttribute('aria-pressed', String(x === v));
        return;
      }
      const a = t.closest('[data-a]');
      if (a && adj) {
        const i = Number(a.dataset.i), xs = adj.archivos;
        if (a.dataset.a === 'subir' && i > 0) [xs[i - 1], xs[i]] = [xs[i], xs[i - 1]];
        if (a.dataset.a === 'bajar' && i < xs.length - 1) [xs[i + 1], xs[i]] = [xs[i], xs[i + 1]];
        if (a.dataset.a === 'quitar') { const [x] = xs.splice(i, 1); if (x && x.url) URL.revokeObjectURL(x.url); }
        if (!xs.length) adj = null;
        pintarNuevo();
        return;
      }
      if (t.closest('[data-audio="reintentar"]') && ficha) prepararAudio(ficha, false);
    });
    principal.addEventListener('dblclick', (ev) => {
      const w = ev.target.closest && ev.target.closest('.cante-texto.editable .w');
      if (!w) return;
      const sel = window.getSelection && window.getSelection();
      if (sel) sel.removeAllRanges();
      corregir(w);
    });
    principal.addEventListener('change', (ev) => {
      if (!principal.querySelector('.cante')) return;
      const t = ev.target;
      if (t.id === 'c-ficheros') { ficherosElegidos(t); return; }
      if (t.classList.contains('cante-nvoces')) { guardado().poner('canteNVoces', Number(t.value) || 0); return; }
      if (t.id === 'c-fecha' && adj) { adj.fecha = t.value; return; }
      if ((t.id === 'c-tema' || t.id === 'c-obj') && principal.querySelector('.cante-nuevo')) { preferenciasForm(); return; }
      if (t.dataset && t.dataset.voz != null && ficha && ficha.voces) {
        ficha.voces.nombres = { ...ficha.voces.nombres, [t.dataset.voz]: t.value.trim() || `Hablante ${Number(t.dataset.voz) + 1}` };
        cambiado();
      }
    });
    // la línea del tiempo: pulsar lleva a ese punto y, sin soltar, se arrastra; los bordes de la exposición (sin guardar) se arrastran
    principal.addEventListener('mousedown', (ev) => {
      if (ev.button !== 0 || !ficha || !principal.querySelector('.cante')) return;
      const sp = ev.target.closest && ev.target.closest('.cante-texto.editable .w');
      if (sp) { empezarSeleccion(ev, sp); return; }
      const linea = ev.target.closest && ev.target.closest('.cante-linea');
      if (!linea) return;
      ev.preventDefault();
      // la línea viva (al arrastrar un borde se repinta, y la de antes ya no está en la página)
      const tEn = (e2) => { const r = (principal.querySelector('.cante-linea') || linea).getBoundingClientRect(); return r.width ? Math.max(0, Math.min(1, (e2.clientX - r.left) / r.width)) * (Number(ficha.duracion) || 0) : 0; };
      const borde = ev.target.closest('[data-borde]');
      if (borde && !ficha.guardado) {
        arrastre = borde.dataset.borde;
        const mover = (e2) => { const t = tramosActuales(), x = t.exposicion.slice(); x[arrastre === 'ini' ? 0 : 1] = tEn(e2); t.exposicion = x; cambiarTramos(t); };
        const soltar = () => { document.removeEventListener('mousemove', mover); document.removeEventListener('mouseup', soltar); arrastre = null; cambiarTramos(tramosActuales()); };
        document.addEventListener('mousemove', mover);
        document.addEventListener('mouseup', soltar);
        return;
      }
      const ir = (e2) => irA(tEn(e2), false);
      ir(ev);
      const soltar = () => { document.removeEventListener('mousemove', ir); document.removeEventListener('mouseup', soltar); };
      document.addEventListener('mousemove', ir);
      document.addEventListener('mouseup', soltar);
    });
    principal.addEventListener('mousemove', (ev) => {
      if (!principal.querySelector('.cante')) return;   // la línea de las clases de Idiomas usa las mismas clases
      const linea = ev.target.closest && ev.target.closest('.cante-linea');
      const globo = principal.querySelector('.cante-globo');
      if (!globo) return;
      if (!linea || !ficha) { globo.hidden = true; return; }
      const r = linea.getBoundingClientRect();
      const x = Math.max(0, Math.min(1, (ev.clientX - r.left) / r.width));
      globo.textContent = reloj(x * (Number(ficha.duracion) || 0));
      globo.style.left = `${x * 100}%`;
      globo.hidden = false;
    });
    principal.addEventListener('mouseleave', () => { const g = principal.querySelector('.cante-globo'); if (g) g.hidden = true; });
    principal.addEventListener('wheel', () => { desplazadoA = Date.now(); }, { passive: true });
  }

  function escribirDireccion() {
    const h = `#cante${elegido ? `?id=${encodeURIComponent(elegido)}` : ''}`;
    if (location.hash !== h) history.replaceState(null, '', h);
  }

  /** Teclas (las llama app.js): espacio, escuchar o pausa; ← →, 2 s atrás o adelante (con ⇧, 10 s); Esc quita la selección */
  function tecla(ev) {
    if (!principal || !principal.querySelector('.cante')) return false;
    if (ev.key === 'Escape') {
      if (document.querySelector('.cante-editor, .cante-menuvoz')) return false;
      if (selK) { selK = null; selAncla = null; pintarSeleccion(); return true; }
      if (descIni != null) { descIni = null; repintarReproductor(); return true; }
      if (nuevo && !G) { nuevo = false; cerrarAdjuntos(); pintarNuevo(); return true; }
      return false;
    }
    if (!principal.querySelector('.cante-detalle')) return false;
    if (/^(INPUT|SELECT|TEXTAREA)$/.test((document.activeElement || {}).tagName || '') || ev.metaKey || ev.ctrlKey || ev.altKey) return false;
    if (ev.key === ' ') { alternar(); return true; }
    if (ev.key === 'ArrowLeft' || ev.key === 'ArrowRight') { irA((AUD.currentTime || 0) + (ev.key === 'ArrowLeft' ? -2 : 2) * (ev.shiftKey ? 5 : 1), false); return true; }
    return false;
  }

  // La onda toma los colores del modo claro u oscuro: al cambiar de modo, se vuelve a dibujar
  const oscuro = matchMedia('(prefers-color-scheme: dark)');
  if (oscuro.addEventListener) oscuro.addEventListener('change', () => dibujarOnda()); else if (oscuro.addListener) oscuro.addListener(() => dibujarOnda());

  // Al salir de la sección el audio se para (no se oye nada sin ver de dónde sale); la grabación de muestra sigue su reloj
  window.addEventListener('hashchange', () => { if (!location.hash.startsWith('#cante')) AUD.pause(); });

  // ---------------------------------------------------------------- Ajustes › Cante
  function pintarAjustes(cont) {
    const { grupo, fila, segmentos, esc: e } = window.Ajustes.piezas;
    const vel = guardado().leer('canteVelocidad', 1) || 1;
    const obj = guardado().leer('canteNuevo', {}).objetivo;
    cont.innerHTML = grupo('Escuchar', [
      fila('Velocidad', 'La de los audios de los cantes. También se cambia al escuchar uno.',
        segmentos('data-aj-vel', VELOCIDADES.map((v) => [v, `${String(v).replace('.', ',')}×`]), vel, 'Velocidad al escuchar')),
    ]) + grupo('Cante nuevo', [
      fila('Tiempo objetivo', 'El que se propone al empezar un cante; se puede cambiar en cada uno.',
        `<input type="number" class="aj-numero" data-aj-objetivo min="0" max="240" step="1" value="${e(obj != null ? obj : 30)}" aria-label="Tiempo objetivo en minutos"><span class="aj-unidad">min</span>`),
    ], 'En la app, el Cante aún es de prueba: lo que se graba o cambia aquí no se guarda. Grabar y transcribir de verdad siguen en VS Code.');
    cont.addEventListener('click', (ev) => {
      const b = ev.target.closest && ev.target.closest('[data-aj-vel]');
      if (!b) return;
      const v = Number(b.dataset.ajVel) || 1;
      guardado().poner('canteVelocidad', v);
      AUD.playbackRate = v;
      if (principal) for (const x of principal.querySelectorAll('[data-vel]')) x.setAttribute('aria-pressed', String(Number(x.dataset.vel) === v));
      window.Ajustes.repintar('cante');
    });
    cont.addEventListener('change', (ev) => {
      if (!ev.target.matches('[data-aj-objetivo]')) return;
      const n = Math.max(0, Math.min(240, Math.round(Number(ev.target.value) || 0)));
      ev.target.value = n;
      guardado().poner('canteNuevo', { ...guardado().leer('canteNuevo', {}), objetivo: n });
      const campo = principal && principal.querySelector('#c-obj');
      if (campo) campo.value = n;
    });
  }
  window.Ajustes.registrar('cante', { titulo: 'Cante', orden: 3, pintar: pintarAjustes });

  return { mostrar, tecla };
})();
