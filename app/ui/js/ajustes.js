// La ventana de Ajustes (main/APP.md §16): el botón ⚙ de arriba a la derecha, ⌘, o TCEE › Ajustes… de la envoltura.
// Una ventanita con pestañas, una por parte de la app: General (GitHub y la app, github.js), Editor, Calendario, Cante e Idiomas.
// Cada parte registra la suya (Ajustes.registrar) y la pinta ella misma en el recuadro que se le da, con sus propios manejadores;
// al cambiar de pestaña o cerrar, el recuadro se tira. Se abre en la pestaña de la sección a la vista (en Temas, en General).
// Encima de la ventana puede abrirse otra (Ajustes.encima), como las hojas de Ajustes del Sistema: la de los atajos (atajos.js).
'use strict';
window.Ajustes = (() => {
  const trazo = (d) => `<svg class="icono" viewBox="0 0 24 24" aria-hidden="true" fill="none" stroke="currentColor" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round">${d}</svg>`;
  /** Rueda dentada: el botón de la ventana y la pestaña General */
  const RUEDA = trazo('<path d="M10.3 3.2h3.4l.5 2.4 1.6.8 2.1-1.3 2.4 2.4-1.3 2.1.7 1.6 2.4.5v3.4l-2.4.5-.7 1.6 1.3 2.1-2.4 2.4-2.1-1.3-1.6.7-.5 2.4h-3.4l-.5-2.4-1.6-.7-2.1 1.3-2.4-2.4 1.3-2.1-.7-1.6-2.4-.5v-3.4l2.4-.5.7-1.6-1.3-2.1 2.4-2.4 2.1 1.3 1.6-.8z"/><circle cx="12" cy="12" r="3.1"/>');
  const POR_SECCION = { editor: 'editor', calendario: 'calendario', cante: 'cante', idiomas: 'idiomas' };

  const pestanas = [];        // {id, titulo, orden, icono?, pintar(cont)}
  let capa = null;            // el fondo con la ventana dentro (solo mientras está abierta)
  let actual = null;
  let focoPrevio = null;
  let fuera = [];             // lo que queda detrás, inerte mientras la ventana está abierta
  let seccionAlAbrir = '';    // la sección a la vista al abrir: si cambia, la ventana se va
  let encima = null;          // la ventana abierta encima de esta (Ajustes.encima): {fondo, alCerrar, alEsc, foco}

  const boton = document.createElement('button');
  boton.type = 'button';
  boton.id = 'boton-ajustes';
  boton.className = 'boton-ajustes';
  const tituloBoton = () => { const k = window.Comandos ? window.Comandos.tecla('app.ajustes') : ''; boton.title = `Ajustes${k ? ` (${k})` : ''}`; };
  boton.setAttribute('aria-label', 'Ajustes');
  boton.setAttribute('aria-haspopup', 'dialog');
  boton.innerHTML = RUEDA;
  boton.addEventListener('click', () => (capa ? cerrar() : abrir()));
  document.body.appendChild(boton);
  tituloBoton();

  /** Una parte de la app registra su pestaña. orden: dónde va (General es la 0) */
  function registrar(id, def) {
    const k = pestanas.findIndex((p) => p.id === id);
    const p = { id, ...def };
    if (k >= 0) pestanas[k] = p; else pestanas.push(p);
    pestanas.sort((a, b) => (a.orden || 0) - (b.orden || 0));
    if (capa) pintarBarra();
  }

  const seccion = () => location.hash.slice(1).split('?')[0];
  const icono = (p) => p.icono || (window.App && window.App.ICONOS && window.App.ICONOS[p.id]) || RUEDA;

  /** Abre la ventana (si ya está abierta, solo cambia de pestaña). Sin pestaña: la de la sección a la vista */
  function abrir(id) {
    if (encima) return;   // con la ventana de encima abierta (los atajos), ⌘, no cambia nada debajo
    const destino = pestanas.find((p) => p.id === id) ? id
      : pestanas.find((p) => p.id === POR_SECCION[seccion()]) ? POR_SECCION[seccion()] : (pestanas[0] && pestanas[0].id);
    if (!destino) return;
    if (!capa) construir();
    elegir(destino);
  }

  function construir() {
    focoPrevio = document.activeElement;
    seccionAlAbrir = seccion();
    capa = document.createElement('div');
    capa.className = 'aj-fondo';
    capa.innerHTML = `<div class="aj-ventana" role="dialog" aria-modal="true" aria-labelledby="aj-titulo">
        <h2 id="aj-titulo" class="aj-oculto">Ajustes</h2>
        <div class="aj-barra" role="tablist" aria-label="Partes de la app"></div>
        <button type="button" class="aj-cerrar" aria-label="Cerrar los ajustes" title="Cerrar (Esc)">
          <svg viewBox="0 0 12 12" width="11" height="11" aria-hidden="true"><path d="M3 3l6 6M9 3L3 9" stroke="currentColor" stroke-width="1.5" stroke-linecap="round"/></svg></button>
        <div class="aj-cuerpo" role="tabpanel" tabindex="-1"></div>
      </div>`;
    document.body.appendChild(capa);
    // lo de detrás no recibe ni el ratón ni el teclado (el botón ⚙ sí: vuelve a cerrar)
    fuera = [...document.body.children].filter((x) => x !== capa && x !== boton && x.tagName !== 'SCRIPT' && !x.inert);
    for (const x of fuera) x.inert = true;
    boton.setAttribute('aria-expanded', 'true');
    capa.addEventListener('mousedown', (ev) => { if (ev.target === capa) { ev.preventDefault(); cerrar(); } });
    capa.querySelector('.aj-cerrar').addEventListener('click', cerrar);
    capa.addEventListener('click', (ev) => { if (ev.target.closest && ev.target.closest('a[href^="#"]')) setTimeout(cerrar, 0); });
    const barra = capa.querySelector('.aj-barra');
    barra.addEventListener('click', (ev) => {
      const b = ev.target.closest && ev.target.closest('[data-aj-pestana]');
      if (b) elegir(b.dataset.ajPestana);
    });
    barra.addEventListener('keydown', (ev) => {
      if (ev.key !== 'ArrowRight' && ev.key !== 'ArrowLeft' && ev.key !== 'Home' && ev.key !== 'End') return;
      ev.preventDefault();
      const k = pestanas.findIndex((p) => p.id === actual);
      const n = pestanas.length;
      const j = ev.key === 'Home' ? 0 : ev.key === 'End' ? n - 1 : (k + (ev.key === 'ArrowRight' ? 1 : -1) + n) % n;
      elegir(pestanas[j].id);
      const b = barra.querySelector(`[data-aj-pestana="${pestanas[j].id}"]`);
      if (b) b.focus();
    });
  }

  function pintarBarra() {
    const barra = capa.querySelector('.aj-barra');
    barra.innerHTML = pestanas.map((p) => `<button type="button" role="tab" class="aj-pestana" data-aj-pestana="${p.id}" id="aj-p-${p.id}"`
      + ` aria-selected="${p.id === actual}" tabindex="${p.id === actual ? 0 : -1}" aria-controls="aj-cuerpo">${icono(p)}<span>${p.titulo}</span></button>`).join('');
  }

  function elegir(id) {
    const p = pestanas.find((x) => x.id === id);
    if (!p || !capa) return;
    const cambia = actual !== id;
    actual = id;
    pintarBarra();
    const cuerpo = capa.querySelector('.aj-cuerpo');
    cuerpo.id = 'aj-cuerpo';
    cuerpo.setAttribute('aria-labelledby', `aj-p-${id}`);
    if (cambia) cuerpo.scrollTop = 0;
    pintarCuerpo();
    if (cambia || !capa.contains(document.activeElement)) {
      const b = capa.querySelector(`[data-aj-pestana="${id}"]`);
      if (b) b.focus({ preventScroll: true });
    }
  }

  /** Cada vez, un recuadro nuevo: los manejadores que la pestaña le puso se van con él */
  function pintarCuerpo() {
    const p = pestanas.find((x) => x.id === actual);
    const cuerpo = capa && capa.querySelector('.aj-cuerpo');
    if (!p || !cuerpo) return;
    const y = cuerpo.scrollTop;
    const cont = document.createElement('div');
    cont.className = `aj-contenido aj-${p.id}`;
    cuerpo.replaceChildren(cont);
    try { p.pintar(cont); } catch (e) { cont.innerHTML = `<p class="aj-aviso">No he podido enseñar estos ajustes: ${String(e.message || e)}</p>`; }
    cuerpo.scrollTop = y;
  }

  /** Vuelve a pintar una pestaña si es la que está a la vista (p. ej., al llegar el estado de GitHub). Conserva el foco */
  function repintar(id) {
    if (!capa || actual !== id) return;
    const f = document.activeElement;
    const clave = f && capa.contains(f) && f !== capa.querySelector(`[data-aj-pestana="${id}"]`) ? selectorDe(f) : null;
    pintarCuerpo();
    if (clave) { const x = capa.querySelector(clave); if (x) x.focus({ preventScroll: true }); }
  }

  /** Para devolver el foco al mismo control tras repintar: por su atributo data-* (los controles de ajustes los llevan) */
  function selectorDe(el) {
    if (el.id) return `#${CSS.escape(el.id)}`;
    for (const a of el.attributes) {
      if (a.name.startsWith('data-')) return `${el.tagName.toLowerCase()}[${a.name}="${CSS.escape(a.value)}"]`;
    }
    return null;
  }

  function cerrar() {
    if (!capa) return;
    cerrarEncima();
    const p = pestanas.find((x) => x.id === actual);
    capa.remove();
    capa = null;
    for (const x of fuera) x.inert = false;
    fuera = [];
    boton.setAttribute('aria-expanded', 'false');
    if (p && p.alCerrar) { try { p.alCerrar(); } catch { /* nada */ } }
    if (focoPrevio && document.body.contains(focoPrevio) && focoPrevio.focus) focoPrevio.focus({ preventScroll: true });
    focoPrevio = null;
  }

  // ⌘, abre (comandos.js: la orden «app.ajustes»; en la app, también el menú TCEE › Ajustes…: los dos caminos abren, no alternan).
  window.Comandos.definir({ id: 'app.ajustes', titulo: 'Ajustes', descripcion: 'Abre esta ventana, en la pestaña de la sección a la vista.',
    seccion: 'General', donde: 'app', teclas: '⌘,', menu: 'ajustes', hacer: () => abrir() });
  window.Comandos.escuchar(tituloBoton);
  // Esc cierra la de encima, si la hay, y si no esta. Con la ventana abierta, las teclas no llegan a la pantalla de detrás: app.js no
  // se las pasa (Ajustes.abierta()) y comandos.js no hace las órdenes de la pantalla (hay una capa encima).
  window.addEventListener('keydown', (ev) => {
    if (capa && ev.key === 'Escape' && !ev.defaultPrevented) {
      ev.preventDefault();
      ev.stopPropagation();
      if (encima) { if (!(encima.alEsc && encima.alEsc())) cerrarEncima(); } else cerrar();
    }
  }, true);
  // Otra sección (⌃Tab, un enlace): la ventana se va. Un cambio de dirección dentro de la misma sección no la cierra: lo hace la propia
  // pantalla al repintarse (Idiomas al crear o cambiar de perfil desde estos ajustes, 7/12/2026); un enlace pulsado aquí dentro, sí.
  window.addEventListener('hashchange', () => { if (capa && seccion() !== seccionAlAbrir) cerrar(); });

  // ---------------------------------------------------------------- una ventana encima de esta (como una hoja de Ajustes del Sistema)
  /**
   * def: {titulo, clase?, pintar(cuerpo, {cerrar}), alCerrar?(), alEsc?() (true si Esc ya ha hecho algo dentro: entonces no cierra)}.
   * La de debajo queda inerte mientras tanto; Esc, el aspa o pulsar fuera la cierran y el foco vuelve a donde estaba.
   */
  function abrirEncima(def) {
    if (!capa) return null;
    cerrarEncima();
    const fondo = document.createElement('div');
    fondo.className = 'aj-encima-fondo';
    fondo.innerHTML = `<div class="aj-encima${def.clase ? ` ${def.clase}` : ''}" role="dialog" aria-modal="true" aria-labelledby="aj-encima-titulo">
        <div class="aj-encima-cab"><h2 id="aj-encima-titulo">${def.titulo}</h2>
          <button type="button" class="aj-cerrar aj-encima-cerrar" aria-label="Cerrar" title="Cerrar (Esc)">
            <svg viewBox="0 0 12 12" width="11" height="11" aria-hidden="true"><path d="M3 3l6 6M9 3L3 9" stroke="currentColor" stroke-width="1.5" stroke-linecap="round"/></svg></button></div>
        <div class="aj-encima-cuerpo"></div></div>`;
    document.body.appendChild(fondo);
    encima = { fondo, alCerrar: def.alCerrar, alEsc: def.alEsc, foco: document.activeElement };
    capa.inert = true;
    fondo.addEventListener('mousedown', (ev) => { if (ev.target === fondo) { ev.preventDefault(); cerrarEncima(); } });
    fondo.querySelector('.aj-encima-cerrar').addEventListener('click', cerrarEncima);
    try { def.pintar(fondo.querySelector('.aj-encima-cuerpo'), { cerrar: cerrarEncima }); } catch (e) {
      fondo.querySelector('.aj-encima-cuerpo').innerHTML = `<p class="aj-aviso">No he podido abrir esta ventana: ${esc(String(e.message || e))}</p>`;
    }
    return fondo;
  }
  function cerrarEncima() {
    if (!encima) return;
    const e = encima;
    encima = null;
    e.fondo.remove();
    if (capa) capa.inert = false;
    if (e.alCerrar) { try { e.alCerrar(); } catch { /* nada */ } }
    if (e.foco && document.body.contains(e.foco) && e.foco.focus) e.foco.focus({ preventScroll: true });
  }

  // ---------------------------------------------------------------- piezas para las pestañas
  const esc = (s) => String(s == null ? '' : s).replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
  const piezas = {
    esc,
    /** Un apartado con título y, dentro, un recuadro con filas */
    grupo: (titulo, filas, nota) => `<section class="aj-apartado">${titulo ? `<h3 class="aj-titulo">${titulo}</h3>` : ''}`
      + `<div class="aj-grupo">${filas.filter(Boolean).join('')}</div>${nota ? `<p class="aj-nota">${nota}</p>` : ''}</section>`,
    /** Una fila: lo que es (y una explicación) a la izquierda, el control a la derecha */
    fila: (titulo, explicacion, control, clase = '') => `<div class="aj-fila${clase ? ` ${clase}` : ''}"><div class="aj-fila-texto"><span class="aj-fila-titulo">${titulo}</span>`
      + `${explicacion ? `<span class="aj-fila-ayuda">${explicacion}</span>` : ''}</div>${control ? `<div class="aj-fila-control">${control}</div>` : ''}</div>`,
    /** Interruptor (casilla con aspecto de interruptor) */
    interruptor: (atributos, si, etiqueta) => `<input type="checkbox" role="switch" class="aj-interruptor" ${atributos} ${si ? 'checked' : ''} aria-label="${esc(etiqueta)}">`,
    /** Botones de una sola elección */
    segmentos: (atributo, opciones, valor, etiqueta) => `<div class="segmentos aj-segmentos" role="radiogroup" aria-label="${esc(etiqueta)}">${opciones.map(([v, t]) => `<button type="button" role="radio" ${atributo}="${esc(v)}"`
      + ` aria-checked="${String(v) === String(valor)}" aria-pressed="${String(v) === String(valor)}">${t}</button>`).join('')}</div>`,
  };

  return { registrar, abrir, cerrar, repintar, visible: (id) => !!capa && actual === id, abierta: () => !!capa, piezas, RUEDA,
    encima: abrirEncima, cerrarEncima, hayEncima: () => !!encima };
})();
