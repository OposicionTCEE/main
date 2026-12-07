// Trabajos en marcha (main/APP.md §12, «Trabajos en marcha»): transcribir un cante e identificar sus voces, con el avance a la
// vista en todas las secciones (en el menú lateral, encima de GitHub; con el menú oculto, una barrita en su botón) y un aviso al
// terminar con «Ver». Como en el panel (main/CANTE.md §10).
// En esta versión de la app son DE PRUEBA: la app todavía no lanza whisper ni la identificación de voces (siguen en VS Code), así
// que el avance se simula en unos segundos y al terminar no cambia nada; sirve para ver cómo será.
// Reglas del panel (extension/cante.js): una transcripción cada vez y las demás en cola; una identificación de voces cada vez;
// mientras se identifican voces, la transcripción espera; mientras se transcribe, no se identifican voces; Cancelar para la
// transcripción en curso y vacía la cola (los cantes quedan pendientes).
// Sirve para cualquier sección: cada trabajo lleva su rótulo corto (codigo: «3.B.19», el título de una clase…), lo que es (que:
// «cante de 3.B.19», «clase «…»», «grabación «…»») y su dirección (ir: adonde llevan la tarjeta del menú y «Ver»); sin ellos, los
// de un cante. Un whisper y una identificación cada vez para todo (cante, oral y clases), como en el panel.
// Las pruebas aceleran el avance con window.TCEE_PRUEBA_RAPIDEZ (p. ej. 20: veinte veces más deprisa).
'use strict';
window.Trabajos = (() => {
  const AYUDA = 'De prueba: la app todavía no transcribe ni identifica voces (eso sigue en VS Code). Así se verá: sigue aunque cambies de sección y te aviso al terminar.';
  const esc = (s) => String(s).replace(/[&<>"]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]));
  const entre = (x, a, b) => Math.max(a, Math.min(b, x));
  // cuánto dura la simulación (en segundos), según lo que dura el audio
  const DURA = { transcribir: (seg) => entre((Number(seg) || 0) / 90, 12, 40), voces: (seg) => entre((Number(seg) || 0) / 150, 8, 25) };
  const rapidez = () => Math.max(1, Number(window.TCEE_PRUEBA_RAPIDEZ) || 1);

  let transcribiendo = null;   // {tipo, id, codigo, que, ir, pct, inicio, dura}
  let identificando = null;    // {tipo, id, codigo, que, ir, pct, inicio, dura, n}
  const cola = [];             // transcripciones que esperan: [{tipo, id, codigo, que, ir, dura}]
  /** Lo común de un trabajo: rótulo, descripción y dirección (por defecto, los de un cante) */
  const datosDe = ({ id, codigo, que, ir }) => ({ id, codigo: codigo || id, que: que || `cante de ${codigo || id}`, ir: ir || `#cante?id=${encodeURIComponent(id)}` });
  /** ¿Están a la vista? La misma sección y el mismo id o clase en la dirección */
  const mismoSitio = (a, b) => {
    const [sa, qa = ''] = String(a || '').split('?'), [sb, qb = ''] = String(b || '').split('?');
    if (sa !== sb) return false;
    const pa = new URLSearchParams(qa), pb = new URLSearchParams(qb);
    return ['id', 'clase'].every((k) => (pa.get(k) || '') === (pb.get(k) || ''));
  };
  const oyentes = new Set();
  let reloj = null;
  let chip = null;             // en el menú lateral
  let mini = null;             // la barrita del botón del menú (con el menú oculto)
  let avisos = null;           // abajo a la derecha

  // ---------------------------------------------------------------- lo que piden las pantallas
  /** Transcribir un cante: si hay otra en marcha (o se identifican voces), a la cola */
  function transcribir({ id, codigo, que, ir, duracion }) {
    if (!id) return { ok: false, error: 'Sin nada que transcribir.' };
    if ((transcribiendo && transcribiendo.id === id) || cola.some((x) => x.id === id)) return { ok: true, ya: true };
    cola.push({ tipo: 'transcribir', ...datosDe({ id, codigo, que, ir }), dura: (DURA.transcribir(duracion) * 1000) / rapidez() });
    siguiente();
    cambio('estado');
    return { ok: true, enCola: !transcribiendo || transcribiendo.id !== id };
  }

  /** Identificar las voces de un cante: no mientras se transcribe ni si ya hay otra identificación */
  function identificar({ id, codigo, que, ir, duracion, n }) {
    if (transcribiendo) return { ok: false, error: 'Espera a que termine la transcripción en marcha.' };
    if (identificando) return { ok: false, error: 'Hay otra identificación de voces en marcha.' };
    identificando = { tipo: 'voces', ...datosDe({ id, codigo, que, ir }), n: Number(n) || 0, pct: 0, inicio: Date.now(), dura: (DURA.voces(duracion) * 1000) / rapidez() };
    arrancar();
    cambio('estado');
    return { ok: true };
  }

  /** Cancelar: para la transcripción en curso y vacía la cola (los cantes quedan pendientes) */
  function cancelar() {
    const t = transcribiendo;
    cola.length = 0;
    transcribiendo = null;
    if (t) avisar(`Transcripción ${t.que.startsWith('cante') ? 'del' : 'de la'} ${t.que} cancelada. Queda pendiente.`);
    siguiente();
    cambio('estado');
  }

  /** Un cante que ya no está (eliminado): fuera de la cola y, si era el suyo, se para su trabajo, sin aviso */
  function quitar(id) {
    const antes = cola.length;
    for (let i = cola.length - 1; i >= 0; i--) if (cola[i].id === id) cola.splice(i, 1);
    let hubo = cola.length !== antes;
    if (transcribiendo && transcribiendo.id === id) { transcribiendo = null; hubo = true; }
    if (identificando && identificando.id === id) { identificando = null; hubo = true; }
    if (!hubo) return;
    siguiente();
    cambio('estado');
  }

  /**
   * Qué se está haciendo con un cante: {tipo: 'transcribir'|'voces', estado: 'en marcha'|'en cola', pct} o null. En cola, además:
   * delante (transcripciones antes que él, con la que está en marcha) y esperaVoces (espera a que termine «Identificar voces»)
   */
  function de(id) {
    if (transcribiendo && transcribiendo.id === id) return { tipo: 'transcribir', estado: 'en marcha', pct: transcribiendo.pct };
    const i = cola.findIndex((x) => x.id === id);
    if (i >= 0) return { tipo: 'transcribir', estado: 'en cola', pct: 0, delante: i + (transcribiendo ? 1 : 0), esperaVoces: !transcribiendo && !!identificando };
    if (identificando && identificando.id === id) return { tipo: 'voces', estado: 'en marcha', pct: identificando.pct, n: identificando.n };
    return null;
  }

  /** Lo que hay en marcha (copia): {transcribiendo, identificando, cola: [id, …]} */
  function estado() {
    const copia = (x) => (x ? { id: x.id, codigo: x.codigo, que: x.que, ir: x.ir, pct: x.pct } : null);
    return { transcribiendo: copia(transcribiendo), identificando: copia(identificando), cola: cola.map((x) => x.id) };
  }

  /**
   * Avisa de cada cambio: {tipo: 'estado'} (empieza, termina, a la cola…) o {tipo: 'avance'} (solo el porcentaje). Al terminar, además,
   * terminados: los ids acabados (un trabajo que deja de estar en marcha sin terminar se ha cancelado o quitado)
   */
  function escuchar(fn) { oyentes.add(fn); return () => oyentes.delete(fn); }

  // ---------------------------------------------------------------- la simulación
  function siguiente() {
    if (transcribiendo || identificando || !cola.length) return;   // primero termina «Identificar voces» (las dos cargan mucho el Mac)
    transcribiendo = { ...cola.shift(), pct: 0, inicio: Date.now() };
    arrancar();
  }
  function arrancar() { if (!reloj) reloj = setInterval(tic, 250); }
  function tic() {
    const ahora = Date.now();
    const terminados = [];
    for (const t of [transcribiendo, identificando]) {
      if (!t) continue;
      t.pct = Math.min(100, Math.floor(((ahora - t.inicio) / t.dura) * 100));
      if (t.pct >= 100) { terminar(t); terminados.push(t.id); }
    }
    if (!transcribiendo && !identificando) { clearInterval(reloj); reloj = null; }
    cambio(terminados.length ? 'estado' : 'avance', terminados.length ? { terminados } : null);
  }
  function terminar(t) {
    if (t === transcribiendo) {
      transcribiendo = null;
      avisar(`Transcripción terminada (de prueba): ${t.que}. El texto no cambia; transcribir de verdad sigue en VS Code.`, t.ir);
    } else {
      identificando = null;
      avisar(`Voces identificadas (de prueba): ${t.que}. No cambian; identificarlas de verdad sigue en VS Code.`, t.ir);
    }
    siguiente();
  }
  function cambio(tipo, datos) {
    pintar();
    for (const fn of oyentes) { try { fn({ tipo, ...(datos || {}) }); } catch (e) { console.error(e); } }
  }

  // ---------------------------------------------------------------- a la vista: el menú lateral, su botón y los avisos
  const RADIO = 7.25;
  const VUELTA = 2 * Math.PI * RADIO;
  /** Monta el aviso del menú (chip) y la barrita del botón del menú (app.js, al hacer el menú) */
  function montar(elChip, boton) {
    chip = elChip || null;
    if (chip) {
      chip.addEventListener('click', () => {
        const t = transcribiendo || identificando;
        if (t) location.hash = t.ir;
      });
    }
    if (boton) {
      mini = document.createElement('span');
      mini.className = 'tr-mini';
      mini.hidden = true;
      mini.innerHTML = '<span class="tr-mini-barra"></span>';
      boton.appendChild(mini);
    }
    pintar();
  }

  function pintar() {
    const t = transcribiendo || identificando;   // nunca a la vez
    const pct = t ? t.pct : 0;
    if (chip) {
      if (!t) { chip.hidden = true; chip.innerHTML = ''; }
      else {
        if (!chip.querySelector('.tr-chip-abrir')) {
          chip.innerHTML = `<button type="button" class="tr-chip-abrir" title="${esc(AYUDA)}">
            <svg class="tr-anillo" viewBox="0 0 20 20" width="18" height="18" aria-hidden="true"><circle class="tr-anillo-fondo" cx="10" cy="10" r="${RADIO}"/><circle class="tr-anillo-avance" cx="10" cy="10" r="${RADIO}" transform="rotate(-90 10 10)" stroke-dasharray="${VUELTA.toFixed(2)}"/></svg>
            <span class="tr-chip-textos"><span class="tr-chip-nombre"></span><span class="tr-chip-estado"></span><span class="tr-chip-cola"></span></span>
          </button>`;
        }
        chip.hidden = false;
        chip.querySelector('.tr-chip-nombre').textContent = t === identificando ? 'Identificando voces' : 'Transcribiendo';
        chip.querySelector('.tr-chip-estado').textContent = `${t.codigo} · ${pct} %`;
        const enCola = chip.querySelector('.tr-chip-cola');
        enCola.textContent = cola.length ? `+${cola.length} en cola` : '';
        enCola.hidden = !cola.length;
        chip.querySelector('.tr-anillo-avance').setAttribute('stroke-dashoffset', (VUELTA * (1 - pct / 100)).toFixed(2));
        chip.querySelector('.tr-chip-abrir').setAttribute('aria-label', `${t === identificando ? 'Identificando voces' : 'Transcribiendo'}: ${t.que}, ${pct} %${cola.length ? `, ${cola.length} más en cola` : ''}. De prueba.`);
      }
    }
    if (mini) {
      mini.hidden = !t;
      mini.firstChild.style.width = `${pct}%`;
    }
  }

  /** Aviso abajo a la derecha (se va solo a los 10 s); con «Ver» para ir adonde está (ir) si no está a la vista */
  function avisar(texto, ir) {
    if (!avisos) {
      avisos = document.createElement('div');
      avisos.className = 'tr-avisos';
      avisos.setAttribute('role', 'status');
      avisos.setAttribute('aria-live', 'polite');
      document.body.appendChild(avisos);
      avisos.addEventListener('click', (ev) => {
        const b = ev.target.closest('button');
        if (!b) return;
        const p = b.closest('.tr-aviso');
        if (b.dataset.ver) location.hash = b.dataset.ver;
        if (p) p.remove();
      });
    }
    const aLaVista = ir && mismoSitio(location.hash, ir);
    const p = document.createElement('p');
    p.className = 'tr-aviso';
    p.innerHTML = `<span>${esc(texto)}</span>${ir && !aLaVista ? `<button type="button" class="tr-aviso-ver" data-ver="${esc(ir)}">Ver</button>` : ''}<button type="button" class="tr-aviso-cerrar" aria-label="Cerrar el aviso" title="Cerrar">✕</button>`;
    avisos.appendChild(p);
    while (avisos.children.length > 3) avisos.firstChild.remove();
    setTimeout(() => p.remove(), 10000);
  }

  return { transcribir, identificar, cancelar, quitar, de, estado, escuchar, montar, avisar, AYUDA };
})();
