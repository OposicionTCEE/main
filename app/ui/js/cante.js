// Pantalla Cante (main/APP.md §12): el historial de cantes y, al elegir uno, su transcripción con el audio para escucharla
// palabra a palabra. Grabar, adjuntar audios, transcribir, marcar tramos y voces y guardar siguen en el Panel Oposición de VS Code.
// Mismas reglas que el panel (main/CANTE.md §5-8): duración real = exposición menos lo descartado; párrafos de un minuto, del
// mismo tipo y de la misma voz; lo guardado (🔒) enseña solo la exposición. Las fichas son progreso/cantes/<id>.json y el audio
// lo sirve la envoltura desde la carpeta de audios del cante (tcee://tcee/audio/<fichero>). Dirección: #cante?id=<id>
'use strict';
window.PantallaCante = (() => {
  const { esc } = window.LatexHTML;
  const CARPETA = 'progreso/cantes';
  const ESTADOS = { pendiente: 'por transcribir', error: 'error al transcribir' };
  const VELOCIDADES = [1, 1.25, 1.5, 2];

  let principal = null;
  let resumenes = new Map();   // nombre del fichero → {modificado, r: resumen}: no se vuelve a leer lo que no ha cambiado
  let lista = [];              // resúmenes, del más reciente al más antiguo
  let elegido = null;          // id del cante a la vista
  let ficha = null;            // ficha completa del cante a la vista
  let W = [];                  // sus palabras: [{t, w, tipo, h}]
  let audio = null;            // {id, url, estado: 'cargando'|'listo'|'falta'|'icloud'|'error', intentos}
  let wActual = -1;
  let desplazadoA = 0;         // cuándo desplazó el usuario el texto a mano (para no llevarle a la palabra que suena)
  let pide = 0;                // turno de la última petición de ficha (las antiguas no pintan)

  // El reproductor vive fuera de la página, para que repintar no corte el audio
  const AUD = new Audio();
  AUD.preload = 'metadata';

  // ---------------------------------------------------------------- formato
  const reloj = (seg) => {
    seg = Math.max(0, Math.floor(seg || 0));
    const h = Math.floor(seg / 3600), m = Math.floor(seg / 60) % 60, s = seg % 60;
    return h ? `${h}:${String(m).padStart(2, '0')}:${String(s).padStart(2, '0')}` : `${String(m).padStart(2, '0')}:${String(s).padStart(2, '0')}`;
  };
  const minutosTexto = (seg) => (seg >= 3600 ? `${Math.floor(seg / 3600)} h ${Math.round((seg % 3600) / 60)} min` : `${Math.round(seg / 60)} min`);
  const fechaCorta = (iso) => { const d = new Date(iso); return `${d.toLocaleDateString('es-ES', { day: 'numeric', month: 'short' })}, ${d.toLocaleTimeString('es-ES', { hour: '2-digit', minute: '2-digit' })}`; };
  const fechaLarga = (iso) => new Date(iso).toLocaleString('es-ES', { weekday: 'long', day: 'numeric', month: 'long', hour: '2-digit', minute: '2-digit' });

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
    lista = [...nuevos.values()].map((x) => x.r).sort((a, b) => b.fecha.localeCompare(a.fecha));
  }

  async function leerFicha(id) {
    const e = [...resumenes.entries()].find(([, x]) => x.r.id === id);
    return window.Datos.json(`${CARPETA}/${e ? e[0] : `${id}.json`}`);
  }

  // ---------------------------------------------------------------- pintar
  async function mostrar(destino, params) {
    if (principal !== destino) principal = destino;
    conectar();
    principal.innerHTML = '<section class="cante"><header class="cabecera"><h1>Cante</h1></header><p class="cargando">Leyendo tus cantes…</p></section>';
    if (!(await window.Datos.lista('progreso')).length) {
      principal.querySelector('.cargando').outerHTML = '<p class="aviso">No encuentro tus cantes: falta la carpeta progreso dentro de TCEE. Se descarga con «Sincronizar» en VS Code.</p>';
      return;
    }
    await leerLista();
    if (!lista.length) {
      principal.querySelector('.cargando').outerHTML = '<p class="vacio">Aún no hay ningún cante. Se graban y se transcriben en VS Code (Panel Oposición › Cante) y aparecen aquí.</p>';
      return;
    }
    const id = params.get('id');
    elegido = lista.some((x) => x.id === id) ? id : (elegido && lista.some((x) => x.id === elegido) ? elegido : lista[0].id);
    pintar();
    await abrir(elegido, false);
  }

  function pintar() {
    const total = lista.reduce((n, x) => n + x.real, 0);
    principal.innerHTML = `<section class="cante">
      <header class="cabecera"><h1>Cante</h1><p class="cante-sub">${lista.length} ${lista.length === 1 ? 'cante' : 'cantes'}, ${esc(minutosTexto(total))} de exposición. Grabar y transcribir, en VS Code.</p></header>
      <div class="cante-cuerpo">
        <nav class="cante-historial" aria-label="Historial de cantes"><ol>${lista.map(filaLista).join('')}</ol></nav>
        <article class="cante-detalle" aria-live="polite"></article>
      </div>
    </section>`;
    escribirDireccion();
  }

  function filaLista(x) {
    const pasado = x.objetivo && x.real > x.objetivo;
    return `<li><a class="cante-fila${x.id === elegido ? ' elegida' : ''}" href="#cante?id=${encodeURIComponent(x.id)}" data-id="${esc(x.id)}"${x.id === elegido ? ' aria-current="true"' : ''}>
      <span class="cante-fila-cab"><b>${esc(x.codigo)}</b>${x.guardado ? '<span class="cante-candado" title="Guardado: solo se ve la exposición">🔒</span>' : ''}<span class="cante-fila-fecha">${esc(fechaCorta(x.fecha))}</span></span>
      <span class="cante-fila-titulo">${esc(x.titulo || '')}</span>
      <span class="cante-fila-datos"><span class="${pasado ? 'pasado' : ''}" title="${x.marcado ? `Exposición; el audio dura ${esc(reloj(x.duracion))}` : 'Duración del audio'}">${esc(reloj(x.real))}${x.marcado ? ' ✂' : ''}</span>${x.objetivo ? `<span class="tenue">/ ${esc(reloj(x.objetivo))}</span>` : ''}${x.ppm ? `<span class="tenue">· ${x.ppm} pal./min</span>` : ''}${ESTADOS[x.estado] ? `<span class="cante-estado">${esc(ESTADOS[x.estado])}</span>` : ''}</span>
    </a></li>`;
  }

  async function abrir(id, desdeClic) {
    const turno = ++pide;
    elegido = id;
    for (const a of principal.querySelectorAll('.cante-fila')) {
      const si = a.dataset.id === id;
      a.classList.toggle('elegida', si);
      if (si) a.setAttribute('aria-current', 'true'); else a.removeAttribute('aria-current');
    }
    escribirDireccion();
    const caja = principal.querySelector('.cante-detalle');
    if (!ficha || ficha.id !== id) caja.innerHTML = '<p class="cargando">Abriendo el cante…</p>';
    const f = ficha && ficha.id === id ? ficha : await leerFicha(id);
    if (turno !== pide || !principal.querySelector('.cante-detalle')) return;
    if (!f) { caja.innerHTML = '<p class="aviso">No se ha podido leer este cante.</p>'; return; }
    if (!ficha || ficha.id !== f.id) { ficha = f; prepararAudio(f); }
    pintarDetalle();
    if (desdeClic) caja.scrollIntoView({ block: 'nearest' });
  }

  function pintarDetalle() {
    const caja = principal && principal.querySelector('.cante-detalle');
    const f = ficha;
    if (!caja || !f) return;
    const c = calcular(f), dur = c.real;
    const bloq = !!f.guardado;
    W = [];
    (f.segmentos || []).forEach((sg, si) => palabrasDe(sg).forEach(([t, w]) => W.push({ s: si, t: Number(t) || 0, w, tipo: tipoEn(c, Number(t) || 0), h: f.voces ? hablanteEn(f.voces.tramos, t) : null })));
    // párrafos de un minuto aproximadamente, del mismo tipo y la misma voz (un párrafo puede cortarse a mitad de frase)
    const parrafos = [];
    W.forEach((x, k) => {
      const ult = parrafos[parrafos.length - 1], cambioFrase = !k || W[k - 1].s !== x.s;
      if (!ult || ult.tipo !== x.tipo || ult.h !== x.h || (cambioFrase && x.t - ult.t >= 60)) parrafos.push({ t: x.t, tipo: x.tipo, h: x.h, ks: [k] }); else ult.ks.push(k);
    });
    const visibles = bloq ? parrafos.filter((p) => p.tipo === 'exposicion') : parrafos;
    const palabrasExpo = W.filter((x) => x.tipo === 'exposicion').reduce((n, x) => n + contar(x.w), 0);
    const ppm = palabrasExpo && dur ? Math.round(palabrasExpo / (dur / 60)) : null;
    const dif = f.objetivo ? dur - f.objetivo : null;
    const voces = f.voces ? Object.keys(f.voces.nombres || {}).map(Number).sort((a, b) => a - b) : [];
    const tiempoVoz = {};
    if (f.voces) for (const [a, b, h] of f.voces.tramos || []) tiempoVoz[h] = (tiempoVoz[h] || 0) + (b - a);
    const datos = [
      c.marcado ? `exposición de ${reloj(dur)} <span class="tenue">(audio de ${reloj(f.duracion)})</span>` : reloj(f.duracion),
      dif != null ? `<span class="${dif > 0 ? 'pasado' : ''}">${dif > 0 ? '+' : '−'}${reloj(Math.abs(dif))} ${dif > 0 ? 'sobre' : 'bajo'} el objetivo de ${minutosTexto(f.objetivo)}</span>` : '',
      ppm ? `${ppm} palabras por minuto` : '',
      f.origen === 'adjunto' ? `adjuntado (${(f.archivos || []).length} ${(f.archivos || []).length === 1 ? 'audio' : 'audios'})` : '',
    ].filter(Boolean);
    caja.innerHTML = `<header class="cante-det-cab">
        <p class="cante-det-codigo">${esc(f.codigo)}${bloq ? ` <span class="cante-candado" title="Guardado el ${esc(fechaLarga(f.guardado))}">🔒 Guardado: solo la exposición</span>` : ''}</p>
        <h2 class="cante-det-titulo">${esc(f.titulo || '')}</h2>
        <p class="cante-det-fecha">${esc(fechaLarga(f.fecha).replace(/^./, (x) => x.toUpperCase()))}</p>
        <p class="cante-det-datos">${datos.join('<span class="sep">·</span>')}</p>
      </header>
      <div class="cante-reproductor">${reproductor(f, c)}</div>
      ${voces.length ? `<p class="cante-voces">${voces.map((h) => `<span class="cante-voz-ley"><i class="cante-punto v${h % 6}"></i>${esc(nombreVoz(f, h))} <span class="tenue">${esc(reloj(tiempoVoz[h] || 0))}</span></span>`).join('')}</p>` : ''}
      ${f.estado === 'pendiente' ? '<p class="tenue">Pendiente de transcribir: se transcribe en VS Code (Panel Oposición › Cante).</p>' : ''}
      ${f.estado === 'error' ? `<p class="aviso">${esc(f.error || 'Error al transcribir.')} Se vuelve a intentar en VS Code.</p>` : ''}
      ${visibles.length ? `<div class="cante-texto">${visibles.map((p, i) => `<p class="t-${p.tipo}"><button type="button" class="cante-t" data-ir="${p.t}" title="Escuchar desde aquí">${esc(reloj(p.t))}</button><span class="cante-p">`
        // el tipo se dice al empezar cada tramo, no en cada párrafo (cuando hablan dos, los párrafos son cortos)
        + `${p.tipo !== 'exposicion' && (!i || visibles[i - 1].tipo !== p.tipo) ? `<em class="cante-tipo">${p.tipo === 'complementario' ? 'Material complementario' : 'Descartado'}</em>` : ''}`
        + `${p.h != null ? `<span class="cante-voz v${p.h % 6}">${esc(nombreVoz(f, p.h))}</span> ` : ''}`
        + `${p.ks.map((k) => `<span class="w" data-k="${k}">${esc(W[k].w)}</span>`).join(' ')}</span></p>`).join('')}</div>`
        : f.estado === 'transcrito' ? '<p class="tenue">La transcripción está vacía: no se reconoció voz en la grabación.</p>' : ''}`;
    wActual = -1;
    actualizar();
  }

  /** Reproductor: botón, tiempo, saltos y velocidad, y la línea del tiempo con los tramos (y las voces, si están) */
  function reproductor(f, c) {
    if (!audio || audio.id !== f.id) return '';
    if (audio.estado === 'falta') return '<p class="tenue cante-sin-audio">El audio de este cante no está en este Mac (los audios no se sincronizan por GitHub): se puede leer, pero no escuchar.</p>';
    if (audio.estado === 'sin-ruta') return '<p class="tenue cante-sin-audio">Para escuchar los cantes hay que actualizar la app: en VS Code, tarea «Instalar o actualizar la app TCEE».</p>';
    if (audio.estado === 'icloud') return `<p class="tenue cante-sin-audio">El audio está en iCloud y se está descargando a este Mac… <button type="button" class="cante-enlace" data-audio="reintentar">Volver a probar</button></p>`;
    if (audio.estado === 'error') return '<p class="aviso cante-sin-audio">No se ha podido abrir el audio de este cante.</p>';
    const dur = Number(f.duracion) || 0;
    const pct = (t) => `${(Math.max(0, Math.min(dur, t)) / (dur || 1)) * 100}%`;
    const tramo = (xs, cls) => xs.map(([a, b]) => `<span class="cante-tramo ${cls}" style="left:${pct(a)};width:${pct(b - a + 0)}"></span>`).join('');
    const vel = AUD.playbackRate || 1;
    return `<div class="cante-mandos">
        <button type="button" class="cante-play" data-r="play" aria-label="${AUD.paused ? 'Escuchar' : 'Pausa'}" title="Escuchar o pausa (espacio)">${AUD.paused ? ICONO_PLAY : ICONO_PAUSA}</button>
        <span class="cante-pos"><span class="cante-ahora">${esc(reloj(AUD.currentTime || 0))}</span> / ${esc(reloj(dur))}</span>
        <span class="cante-saltos"><button type="button" data-r="-10" title="Atrás 10 s">−10 s</button><button type="button" data-r="-2" title="Atrás 2 s (←)">−2 s</button><button type="button" data-r="2" title="Adelante 2 s (→)">+2 s</button><button type="button" data-r="10" title="Adelante 10 s">+10 s</button></span>
        <span class="cante-vel" role="group" aria-label="Velocidad">${VELOCIDADES.map((v) => `<button type="button" data-vel="${v}" aria-pressed="${v === vel}">${String(v).replace('.', ',')}×</button>`).join('')}</span>
        ${audio.estado === 'cargando' ? '<span class="tenue cante-cargando">preparando el audio…</span>' : ''}
      </div>
      <div class="cante-linea" role="slider" tabindex="0" aria-label="Posición en el audio" aria-valuemin="0" aria-valuemax="${Math.round(dur)}" aria-valuenow="${Math.round(AUD.currentTime || 0)}">
        <span class="cante-pista">${c.marcado ? `${tramo(c.exposicion, 'expo')}${tramo(c.complementario, 'comp')}${tramo(c.descartar, 'desc')}` : tramo([[0, dur]], 'expo')}</span>
        ${f.voces && (f.voces.tramos || []).length ? `<span class="cante-pista-voces">${f.voces.tramos.map(([a, b, h]) => `<span class="cante-tramo v${h % 6}" style="left:${pct(a)};width:${pct(b - a)}"></span>`).join('')}</span>` : ''}
        <span class="cante-cabezal" style="left:${pct(AUD.currentTime || 0)}"></span>
        <span class="cante-globo" hidden></span>
      </div>
      <p class="cante-leyenda"><span class="l-expo">Exposición</span>${c.complementario.length ? '<span class="l-comp">Material complementario</span>' : ''}${c.descartar.length ? '<span class="l-desc">Descartado</span>' : ''}<span class="tenue">Pulsa una palabra para escucharla.</span></p>`;
  }
  const ICONO_PLAY = '<svg viewBox="0 0 16 16" width="14" height="14" aria-hidden="true"><path d="M4.5 2.8v10.4a.6.6 0 0 0 .9.5l8.1-5.2a.6.6 0 0 0 0-1L5.4 2.3a.6.6 0 0 0-.9.5z" fill="currentColor"/></svg>';
  const ICONO_PAUSA = '<svg viewBox="0 0 16 16" width="14" height="14" aria-hidden="true"><rect x="3.6" y="2.6" width="3" height="10.8" rx=".8" fill="currentColor"/><rect x="9.4" y="2.6" width="3" height="10.8" rx=".8" fill="currentColor"/></svg>';

  // ---------------------------------------------------------------- audio
  /** Busca el audio del cante (el de la ficha o su copia .m4a) y lo deja en el reproductor; el panel lo guarda en la carpeta de audios */
  async function prepararAudio(f, reintento) {
    AUD.pause();
    if (audio && audio.url && audio.url.startsWith('blob:')) URL.revokeObjectURL(audio.url);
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
    AUD.src = audio.url;
    AUD.playbackRate = (window.App && window.App.guardado.leer('canteVelocidad', 1)) || 1;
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
      AUD.src = audio.url;
      AUD.currentTime = t;
    } catch {
      if (audio) { audio.estado = 'error'; repintarReproductor(); }
    }
  });

  function repintarReproductor() {
    const r = principal && principal.querySelector('.cante-reproductor');
    if (!r || !ficha || !audio || audio.id !== ficha.id) return;
    r.innerHTML = reproductor(ficha, calcular(ficha));
    actualizar();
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
    if (!AUD.paused && Date.now() - desplazadoA > 4000) {
      const r = sp.getBoundingClientRect();
      const m = principal.getBoundingClientRect();
      const arriba = m.top + (principal.querySelector('.cante-reproductor') || { offsetHeight: 0 }).offsetHeight + 40;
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
  AUD.addEventListener('loadedmetadata', () => { if (audio && audio.estado === 'cargando') { audio.estado = 'listo'; repintarReproductor(); } });

  // ---------------------------------------------------------------- eventos
  let conectado = null;
  function conectar() {
    if (conectado === principal) return;
    conectado = principal;
    principal.addEventListener('click', (ev) => {
      if (!principal.querySelector('.cante')) return;
      const t = ev.target;
      const fila = t.closest('.cante-fila');
      if (fila) {
        ev.preventDefault();
        if (fila.dataset.id !== elegido) { AUD.pause(); abrir(fila.dataset.id, true); }
        return;
      }
      const w = t.closest('.w');
      if (w) { const x = W[Number(w.dataset.k)]; if (x) irA(x.t, true); return; }
      const ir = t.closest('[data-ir]');
      if (ir) { irA(Number(ir.dataset.ir), true); return; }
      const r = t.closest('[data-r]');
      if (r) { if (r.dataset.r === 'play') alternar(); else irA((AUD.currentTime || 0) + Number(r.dataset.r), false); return; }
      const v = t.closest('[data-vel]');
      if (v) {
        AUD.playbackRate = Number(v.dataset.vel);
        if (window.App) window.App.guardado.poner('canteVelocidad', AUD.playbackRate);
        for (const x of principal.querySelectorAll('[data-vel]')) x.setAttribute('aria-pressed', String(x === v));
        return;
      }
      if (t.closest('[data-audio="reintentar"]') && ficha) prepararAudio(ficha, false);
    });
    // la línea del tiempo: pulsar lleva a ese punto y, sin soltar, se arrastra; al pasar por encima dice el instante
    principal.addEventListener('mousedown', (ev) => {
      const linea = ev.target.closest && ev.target.closest('.cante-linea');
      if (!linea || ev.button !== 0 || !ficha) return;
      ev.preventDefault();
      const ir = (e2) => { const r = linea.getBoundingClientRect(); irA(Math.max(0, Math.min(1, (e2.clientX - r.left) / r.width)) * (Number(ficha.duracion) || 0), false); };
      ir(ev);
      const soltar = () => { document.removeEventListener('mousemove', ir); document.removeEventListener('mouseup', soltar); };
      document.addEventListener('mousemove', ir);
      document.addEventListener('mouseup', soltar);
    });
    principal.addEventListener('mousemove', (ev) => {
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

  /** Teclas (las llama app.js): espacio, escuchar o pausa; ← →, 2 s atrás o adelante (con ⇧, 10 s). ↑ ↓ desplazan el texto */
  function tecla(ev) {
    if (!principal || !principal.querySelector('.cante-detalle')) return false;
    if (/^(INPUT|SELECT|TEXTAREA)$/.test((document.activeElement || {}).tagName || '') || ev.metaKey || ev.ctrlKey || ev.altKey) return false;
    if (ev.key === ' ') { alternar(); return true; }
    if (ev.key === 'ArrowLeft' || ev.key === 'ArrowRight') { irA((AUD.currentTime || 0) + (ev.key === 'ArrowLeft' ? -2 : 2) * (ev.shiftKey ? 5 : 1), false); return true; }
    return false;
  }

  // Al salir de la sección el audio se para (no se oye nada sin ver de dónde sale)
  window.addEventListener('hashchange', () => { if (!location.hash.startsWith('#cante')) AUD.pause(); });

  return { mostrar, tecla };
})();
