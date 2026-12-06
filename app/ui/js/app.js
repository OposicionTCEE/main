// La app: el menú de secciones (plegable con el botón de tres rayas o ⌃⌘S; comprimido a solo los iconos con ⌥⌘S o el botón de
// abajo), el carrusel de ⌃Tab para cambiar de sección
// (como ⌘Tab en el Mac: aparece mientras se mantiene ⌃ y cambia al soltarla), la navegación por la dirección (#temas,
// #editor?tema=…, para que ⌘R vuelva al mismo sitio) y las teclas generales. main/APP.md §6.
'use strict';
(() => {
  const principal = document.getElementById('principal');
  const editor = document.getElementById('editor');
  const lateral = document.getElementById('lateral');
  const boton = document.getElementById('hamburguesa');
  const SECCIONES = [
    ['temas', 'Temas'],
    ['editor', 'Editor'],
    ['calendario', 'Calendario'],
    ['cante', 'Cante'],
    ['test', 'Test'],
    ['idiomas', 'Idiomas'],
    ['relaciones', 'Relaciones'],
  ];
  const NOMBRE = Object.fromEntries(SECCIONES);
  const PENDIENTES = { test: 'los test siguen', idiomas: 'los idiomas siguen', relaciones: 'las relaciones entre temas siguen' };
  const trazo = (d) => `<svg class="icono" viewBox="0 0 24 24" aria-hidden="true" fill="none" stroke="currentColor" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round">${d}</svg>`;
  const ICONOS = {
    temas: trazo('<path d="M3.5 20.5h17"/><rect x="5" y="6" width="3.4" height="14.5" rx=".7"/><rect x="9.6" y="3.5" width="3.4" height="17" rx=".7"/><path d="M14.6 7.3l3.1-.9 3.6 13.1-3.1.9z"/>'),
    editor: trazo('<path d="M4.5 19.5l1-4.1L15.7 5.2a1.9 1.9 0 0 1 2.7 0l.4.4a1.9 1.9 0 0 1 0 2.7L8.6 18.5z"/><path d="M13.9 7l3.1 3.1"/><path d="M13 19.5h6.5"/>'),
    calendario: trazo('<rect x="3.5" y="5" width="17" height="15.5" rx="2.2"/><path d="M3.5 9.6h17M8 3v4M16 3v4"/><path d="M7.6 13.4h1.6M11.2 13.4h1.6M14.8 13.4h1.6M7.6 16.9h1.6M11.2 16.9h1.6"/>'),
    cante: trazo('<rect x="9" y="3" width="6" height="11" rx="3"/><path d="M5.5 11a6.5 6.5 0 0 0 13 0M12 17.5V21M9 21h6"/>'),
    test: trazo('<path d="M4 6.6l1.6 1.6L8.6 5.2M4 12.6l1.6 1.6 3-3"/><rect x="4.3" y="16.7" width="3.6" height="3.6" rx=".8"/><path d="M11.5 6.8h8.5M11.5 12.8h8.5M11.5 18.5h8.5"/>'),
    idiomas: trazo('<path d="M4 4.5h10a1.5 1.5 0 0 1 1.5 1.5v6.2a1.5 1.5 0 0 1-1.5 1.5H9.2L5.8 16.6v-2.9H4a1.5 1.5 0 0 1-1.5-1.5V6A1.5 1.5 0 0 1 4 4.5z"/><path d="M18 9h2a1.5 1.5 0 0 1 1.5 1.5v6.2a1.5 1.5 0 0 1-1.5 1.5h-1.8v2.9l-3.4-2.9H12"/>'),
    relaciones: trazo('<circle cx="6" cy="7" r="2.4"/><circle cx="18" cy="6" r="2.4"/><circle cx="12.5" cy="18" r="2.4"/><path d="M8.4 6.7l7.2-.4M7.1 9.2l4.1 6.6M17 8.2l-3.4 7.6"/>'),
  };

  /** Lo que la app recuerda entre aperturas (en este Mac): menú plegado, última dirección de cada sección, últimas usadas */
  const guardado = {
    leer(clave, siNo) {
      try { const v = localStorage.getItem(`tcee.${clave}`); return v == null ? siNo : JSON.parse(v); } catch { return siNo; }
    },
    poner(clave, valor) {
      try { localStorage.setItem(`tcee.${clave}`, JSON.stringify(valor)); } catch { /* sin almacenamiento: vale para esta sesión */ }
    },
  };
  window.App = { guardado, ICONOS, NOMBRE };

  let pantalla = null;                                    // la pantalla que recibe las teclas
  let actual = null;                                      // la sección a la vista
  const ultimo = guardado.leer('ultimo', {});             // sección → su última dirección (#editor?tema=…), para volver tal cual
  let usadas = guardado.leer('usadas', []).filter((s) => NOMBRE[s]);   // las secciones, de la más reciente a la más antigua

  // ---------------------------------------------------------------- menú
  lateral.innerHTML = `<div class="lateral-dentro"><ul>${SECCIONES.map(([s, n]) => `<li><a href="${ultimo[s] || `#${s}`}" data-seccion="${s}">${ICONOS[s]}<span>${n}</span></a></li>`).join('')}</ul>
    <p class="nota-lateral">Esta versión solo muestra: todavía no cambia nada en tus temas.</p>
    <button type="button" class="lateral-comprimir" aria-pressed="false"><svg viewBox="0 0 16 16" width="14" height="14" aria-hidden="true"><path d="M9.5 3.5L5 8l4.5 4.5M13 3.5L8.5 8l4.5 4.5" fill="none" stroke="currentColor" stroke-width="1.4" stroke-linecap="round" stroke-linejoin="round"/></svg><span>Comprimir</span></button></div>`;
  const botonComprimir = lateral.querySelector('.lateral-comprimir');

  function plegar(si, animar = true) {
    document.body.classList.toggle('sin-animar', !animar);
    document.body.classList.toggle('menu-oculto', si);
    boton.setAttribute('aria-expanded', String(!si));
    const t = si ? 'Mostrar el menú (⌃⌘S)' : 'Ocultar el menú (⌃⌘S)';
    boton.setAttribute('aria-label', t.replace(/ \(.*/, ''));
    boton.title = t;
    lateral.inert = si;   // plegado, sus enlaces no reciben el foco con Tab
    guardado.poner('menuOculto', si);
    if (!animar) requestAnimationFrame(() => document.body.classList.remove('sin-animar'));
  }
  plegar(!!guardado.leer('menuOculto', false), false);
  const alternarMenu = () => plegar(!document.body.classList.contains('menu-oculto'));
  window.App.alternarMenu = alternarMenu;   // la orden Visualización › Mostrar u ocultar el menú lateral (⌃⌘S) de la envoltura
  boton.addEventListener('click', alternarMenu);

  /** Menú comprimido (v0.3): solo los iconos, con el nombre al pasar el ratón; la sección a la vista gana el resto del ancho */
  function comprimir(si, animar = true) {
    document.body.classList.toggle('sin-animar', !animar);
    document.body.classList.toggle('menu-comprimido', si);
    for (const a of lateral.querySelectorAll('a[data-seccion]')) {
      if (si) { a.title = NOMBRE[a.dataset.seccion]; a.setAttribute('aria-label', NOMBRE[a.dataset.seccion]); } else { a.removeAttribute('title'); a.removeAttribute('aria-label'); }
    }
    botonComprimir.setAttribute('aria-pressed', String(si));
    botonComprimir.title = si ? 'Ampliar el menú (⌥⌘S)' : 'Comprimir el menú: solo los iconos (⌥⌘S)';
    botonComprimir.setAttribute('aria-label', si ? 'Ampliar el menú' : 'Comprimir el menú');
    guardado.poner('menuComprimido', si);
    if (!animar) requestAnimationFrame(() => document.body.classList.remove('sin-animar'));
  }
  comprimir(!!guardado.leer('menuComprimido', false), false);
  /** ⌥⌘S: comprimido ↔ entero; si estaba oculto, aparece comprimido */
  const alternarComprimido = () => {
    if (document.body.classList.contains('menu-oculto')) { plegar(false); comprimir(true); return; }
    comprimir(!document.body.classList.contains('menu-comprimido'));
  };
  window.App.comprimirMenu = alternarComprimido;   // la orden Visualización › Comprimir o ampliar el menú lateral (⌥⌘S)
  botonComprimir.addEventListener('click', alternarComprimido);

  // ---------------------------------------------------------------- secciones
  function leer() {
    const [seccion, consulta] = location.hash.slice(1).split('?');
    return { seccion: NOMBRE[seccion] ? seccion : 'temas', params: new URLSearchParams(consulta || '') };
  }

  function usar(s) {
    usadas = [s, ...usadas.filter((x) => x !== s)];
    guardado.poner('usadas', usadas);
  }

  /** Guarda la dirección con la que se deja una sección, para volver a ella igual (pestañas del editor, mes del calendario…) */
  function recordar(hash) {
    const s = (hash || '').slice(1).split('?')[0];
    if (!NOMBRE[s]) return;
    ultimo[s] = hash;
    guardado.poner('ultimo', ultimo);
    const a = lateral.querySelector(`a[data-seccion="${s}"]`);
    if (a) a.setAttribute('href', hash);
  }

  function mostrar() {
    const { seccion, params } = leer();
    actual = seccion;
    usar(seccion);
    for (const a of lateral.querySelectorAll('a[data-seccion]')) {
      if (a.dataset.seccion === seccion) a.setAttribute('aria-current', 'page'); else a.removeAttribute('aria-current');
    }
    document.title = `${NOMBRE[seccion]} · TCEE`;
    document.body.classList.toggle('en-editor', seccion === 'editor');
    const pantallas = { editor: window.PantallaEditor, calendario: window.PantallaCalendario, cante: window.PantallaCante, temas: window.PantallaTemas };
    if (pantallas[seccion]) {
      pantalla = pantallas[seccion];
      pantalla.mostrar(seccion === 'editor' ? editor : principal, params);
      return;
    }
    pantalla = null;
    principal.innerHTML = `<section class="vacia"><h1>${NOMBRE[seccion]}</h1>`
      + `<p>Esta pantalla aún no está hecha. De momento, ${PENDIENTES[seccion]} en el Panel Oposición de VS Code.</p></section>`;
  }

  function ir(s) {
    if (s === actual) return;
    location.hash = ultimo[s] || `#${s}`;
  }

  // ---------------------------------------------------------------- carrusel ⌃Tab
  // Con ⌃ pulsada, cada Tab pasa a la siguiente (⇧Tab, a la anterior; también ← →); al soltar ⌃ se va a la elegida;
  // Esc lo cierra sin cambiar. Orden de uso, como ⌘Tab: la sección actual primero, así que una pulsación rápida vuelve a la anterior.
  const carrusel = { abierto: false, visible: false, lista: [], i: 0, reloj: null };
  const capa = document.createElement('div');
  capa.className = 'carrusel';
  capa.hidden = true;
  document.body.appendChild(capa);

  function abrirCarrusel(paso) {
    carrusel.lista = [...usadas, ...SECCIONES.map(([s]) => s).filter((s) => !usadas.includes(s))];
    const n = carrusel.lista.length;
    carrusel.i = ((paso > 0 ? 1 : -1) + n) % n;
    carrusel.abierto = true;
    clearTimeout(carrusel.reloj);
    carrusel.reloj = setTimeout(pintarCarrusel, 130);   // una pulsación rápida cambia sin que llegue a verse
  }

  function moverCarrusel(paso) {
    const n = carrusel.lista.length;
    carrusel.i = (carrusel.i + paso + n) % n;
    clearTimeout(carrusel.reloj);
    pintarCarrusel();
  }

  function detalleDe(s) {
    if (s === 'editor' && window.PantallaEditor && window.PantallaEditor.resumen) {
      const r = window.PantallaEditor.resumen();
      if (r.activa) return `${r.activa}${r.n > 1 ? ` y ${r.n - 1} más` : ''}`;
      return 'Ningún tema abierto';
    }
    return '';
  }

  function pintarCarrusel() {
    capa.innerHTML = `<div class="carrusel-panel" role="listbox" aria-label="Cambiar de sección">${carrusel.lista.map((s, k) => {
      const d = detalleDe(s);
      return `<div class="carrusel-elem${k === carrusel.i ? ' elegido' : ''}" role="option" aria-selected="${k === carrusel.i}" data-seccion="${s}">`
        + `${ICONOS[s]}<span class="carrusel-nombre">${NOMBRE[s]}</span>${d ? `<span class="carrusel-detalle">${d}</span>` : ''}</div>`;
    }).join('')}</div>`;
    capa.hidden = false;
    carrusel.visible = true;
  }

  function cerrarCarrusel(cambiar) {
    if (!carrusel.abierto) return;
    clearTimeout(carrusel.reloj);
    carrusel.abierto = false;
    carrusel.visible = false;
    capa.hidden = true;
    if (cambiar) ir(carrusel.lista[carrusel.i]);
  }

  capa.addEventListener('mousedown', (ev) => {
    const e = ev.target.closest('.carrusel-elem');
    ev.preventDefault();
    if (e) { carrusel.i = carrusel.lista.indexOf(e.dataset.seccion); cerrarCarrusel(true); } else cerrarCarrusel(false);
  });

  // ---------------------------------------------------------------- teclas
  // En fase de captura: el carrusel y ⌃⌘S van antes que el editor de LaTeX o cualquier campo
  window.addEventListener('keydown', (e) => {
    if (e.key === 'Tab' && e.ctrlKey && !e.metaKey && !e.altKey) {
      e.preventDefault();
      e.stopPropagation();
      if (carrusel.abierto) moverCarrusel(e.shiftKey ? -1 : 1); else abrirCarrusel(e.shiftKey ? -1 : 1);
      return;
    }
    if (carrusel.abierto) {
      e.preventDefault();
      e.stopPropagation();
      if (e.key === 'Escape') cerrarCarrusel(false);
      else if (e.key === 'ArrowRight' || e.key === 'ArrowLeft') moverCarrusel(e.key === 'ArrowRight' ? 1 : -1);
      else if (e.key === 'Enter' || !e.ctrlKey) cerrarCarrusel(true);   // sin ⌃: se soltó sin que llegara su aviso
      return;
    }
    // ⌃⌘S: en la app lo recoge antes la orden del menú de la envoltura; aquí, por si no (navegador, app anterior a la 0.3)
    if (e.ctrlKey && e.metaKey && !e.altKey && e.code === 'KeyS') {
      e.preventDefault();
      e.stopPropagation();
      alternarMenu();
    }
    // ⌥⌘S: lo mismo con la orden Comprimir o ampliar el menú lateral
    if (e.altKey && e.metaKey && !e.ctrlKey && e.code === 'KeyS') {
      e.preventDefault();
      e.stopPropagation();
      alternarComprimido();
    }
  }, true);
  window.addEventListener('keyup', (e) => {
    if (carrusel.abierto && (e.key === 'Control' || !e.ctrlKey)) cerrarCarrusel(true);
  }, true);
  window.addEventListener('blur', () => cerrarCarrusel(false));

  document.addEventListener('keydown', (e) => {
    if (pantalla && pantalla.tecla(e)) e.preventDefault();
  });
  window.addEventListener('hashchange', (ev) => {
    try { recordar(new URL(ev.oldURL).hash); } catch { /* sin dirección anterior */ }
    mostrar();
  });
  window.addEventListener('pagehide', () => recordar(location.hash));
  mostrar();
  // el plan en iCloud, al día aunque no se abra el Calendario (calendario.js; solo si está enlazado y hace rato que no se publica)
  setTimeout(() => { if (window.PantallaCalendario && window.PantallaCalendario.alArrancar) window.PantallaCalendario.alArrancar(); }, 8000);
})();
