// La app: el menú de secciones (0.10: solo se ve en Temas, la portada; en las demás secciones, cada una a pantalla completa, se
// enseña y se oculta con ⌥S o con Visualización › Mostrar u ocultar el menú lateral), el carrusel de ⌃Tab para cambiar de sección
// (como ⌘Tab en el Mac: aparece mientras se mantiene ⌃ y cambia al soltarla), la navegación por la dirección (#temas,
// #editor?tema=…, para que ⌘R vuelva al mismo sitio) y las teclas generales. main/APP.md §6.
// Abajo del menú, GitHub (github.js); arriba a la derecha, los Ajustes (ajustes.js).
'use strict';
(() => {
  const principal = document.getElementById('principal');
  const editor = document.getElementById('editor');
  const lateral = document.getElementById('lateral');
  const miniTrabajo = document.getElementById('trabajo-mini');   // la barrita de un trabajo en marcha, con el menú oculto
  const SECCIONES = [
    ['temas', 'Temas'],
    ['editor', 'Editor'],
    ['mesa', 'Mesa'],
    ['calendario', 'Calendario'],
    ['cante', 'Cante'],
    ['test', 'Test'],
    ['idiomas', 'Idiomas'],
    ['relaciones', 'Relaciones'],
  ];
  const NOMBRE = Object.fromEntries(SECCIONES);
  const PENDIENTES = { relaciones: 'las relaciones entre temas siguen' };
  const trazo = (d) => `<svg class="icono" viewBox="0 0 24 24" aria-hidden="true" fill="none" stroke="currentColor" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round">${d}</svg>`;
  const ICONOS = {
    temas: trazo('<path d="M3.5 20.5h17"/><rect x="5" y="6" width="3.4" height="14.5" rx=".7"/><rect x="9.6" y="3.5" width="3.4" height="17" rx=".7"/><path d="M14.6 7.3l3.1-.9 3.6 13.1-3.1.9z"/>'),
    editor: trazo('<path d="M4.5 19.5l1-4.1L15.7 5.2a1.9 1.9 0 0 1 2.7 0l.4.4a1.9 1.9 0 0 1 0 2.7L8.6 18.5z"/><path d="M13.9 7l3.1 3.1"/><path d="M13 19.5h6.5"/>'),
    mesa: trazo('<path d="M12 6.6c-2.6-1.5-5.6-1.8-8.5-.9v12.6c2.9-.9 5.9-.6 8.5.9 2.6-1.5 5.6-1.8 8.5-.9V5.7c-2.9-.9-5.9-.6-8.5.9z"/><path d="M12 6.6v12.6"/>'),
    calendario: trazo('<rect x="3.5" y="5" width="17" height="15.5" rx="2.2"/><path d="M3.5 9.6h17M8 3v4M16 3v4"/><path d="M7.6 13.4h1.6M11.2 13.4h1.6M14.8 13.4h1.6M7.6 16.9h1.6M11.2 16.9h1.6"/>'),
    cante: trazo('<rect x="9" y="3" width="6" height="11" rx="3"/><path d="M5.5 11a6.5 6.5 0 0 0 13 0M12 17.5V21M9 21h6"/>'),
    test: trazo('<path d="M4 6.6l1.6 1.6L8.6 5.2M4 12.6l1.6 1.6 3-3"/><rect x="4.3" y="16.7" width="3.6" height="3.6" rx=".8"/><path d="M11.5 6.8h8.5M11.5 12.8h8.5M11.5 18.5h8.5"/>'),
    idiomas: trazo('<path d="M4 4.5h10a1.5 1.5 0 0 1 1.5 1.5v6.2a1.5 1.5 0 0 1-1.5 1.5H9.2L5.8 16.6v-2.9H4a1.5 1.5 0 0 1-1.5-1.5V6A1.5 1.5 0 0 1 4 4.5z"/><path d="M18 9h2a1.5 1.5 0 0 1 1.5 1.5v6.2a1.5 1.5 0 0 1-1.5 1.5h-1.8v2.9l-3.4-2.9H12"/>'),
    relaciones: trazo('<circle cx="6" cy="7" r="2.4"/><circle cx="18" cy="6" r="2.4"/><circle cx="12.5" cy="18" r="2.4"/><path d="M8.4 6.7l7.2-.4M7.1 9.2l4.1 6.6M17 8.2l-3.4 7.6"/>'),
  };

  /** Lo que la app recuerda entre aperturas (en este Mac): última dirección de cada sección, últimas usadas */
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
    <div class="tr-chip" hidden></div><div class="gh-chip" hidden></div></div>`;
  if (window.GitHub) window.GitHub.montar(lateral.querySelector('.gh-chip'));
  if (window.Trabajos) window.Trabajos.montar(lateral.querySelector('.tr-chip'), miniTrabajo);   // trabajos en marcha (trabajos.js)
  window.App.abrirAjustes = (id) => { if (window.Ajustes) window.Ajustes.abrir(id); };   // TCEE › Ajustes… (⌘,) de la envoltura

  /** El menú de secciones, a la vista o no. Sin botón (0.10): en Temas se ve; en las demás, se enseña con ⌥S y se vuelve a ocultar
   *  al cambiar de sección */
  function plegar(si, animar = true) {
    document.body.classList.toggle('sin-animar', !animar);
    document.body.classList.toggle('menu-oculto', si);
    lateral.inert = si;   // plegado, sus enlaces no reciben el foco con Tab
    if (!animar) requestAnimationFrame(() => document.body.classList.remove('sin-animar'));
  }
  const alternarMenu = () => plegar(!document.body.classList.contains('menu-oculto'));
  window.App.alternarMenu = alternarMenu;   // la orden Visualización › Mostrar u ocultar el menú lateral (⌥S) de la envoltura
  // ⌥S oculta o muestra el menú, también con el foco en un campo o en el editor: la letra que escribiría ⌥S (∫ en el teclado
  // español) no se escribe. La orden del menú Visualización de la envoltura dice lo mismo (comandos.js le manda el atajo).
  window.Comandos.definir({ id: 'app.menuLateral', titulo: 'Mostrar u ocultar el menú lateral', descripcion: 'El menú de las secciones: se ve solo en Temas; en las demás, lo enseña o lo oculta esta orden.',
    seccion: 'General', donde: 'app', teclas: '⌥S', menu: 'menuLateral', hacer: alternarMenu });
  window.Comandos.definir({ id: 'app.recargar', titulo: 'Recargar la app', descripcion: 'Vuelve a leer las pantallas de la carpeta; se pierde lo que sea de prueba.',
    seccion: 'General', donde: 'app', teclas: '⌘R', menu: 'recargar', nativo: true, hacer: () => location.reload() });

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
    // el menú de secciones: a la vista en Temas; en las demás, oculto (cada sección, a pantalla completa)
    if (seccion !== actual) plegar(seccion !== 'temas', actual !== null);
    actual = seccion;
    usar(seccion);
    for (const a of lateral.querySelectorAll('a[data-seccion]')) {
      if (a.dataset.seccion === seccion) a.setAttribute('aria-current', 'page'); else a.removeAttribute('aria-current');
    }
    document.title = `${NOMBRE[seccion]} · TCEE`;
    document.body.classList.toggle('en-editor', seccion === 'editor');
    document.body.classList.toggle('en-mesa', seccion === 'mesa');
    const pantallas = { editor: window.PantallaEditor, mesa: window.PantallaMesa, calendario: window.PantallaCalendario, cante: window.PantallaCante, test: window.PantallaTest, idiomas: window.PantallaIdiomas, temas: window.PantallaTemas };
    // la Mesa pone una vista nativa encima de la página: al dejarla, que se aparte (mesa.js)
    if (pantalla && pantalla !== pantallas[seccion] && pantalla.ocultar) pantalla.ocultar();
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
  window.App.ir = ir;   // 0.50.1: la Mesa se pone a la vista para preguntar antes de salir de la app (mesa.js, antesDeSalir)
  // ir a cada sección: órdenes sin atajo de fábrica (se le puede poner uno en Ajustes › General › Atajos de teclado)
  for (const [s, n] of SECCIONES) {
    window.Comandos.definir({ id: `app.ir.${s}`, titulo: `Ir a ${n}`, descripcion: 'Donde la dejaste (la misma pestaña del editor, el mismo mes…).',
      seccion: 'General', donde: 'app', hacer: () => ir(s) });
  }

  // ---------------------------------------------------------------- carrusel ⌃Tab
  // Con ⌃ pulsada, cada Tab pasa a la siguiente (⇧Tab, a la anterior; también ← →); al soltar ⌃ se va a la elegida;
  // Esc lo cierra sin cambiar. Orden de uso, como ⌘Tab: la sección actual primero, así que una pulsación rápida vuelve a la anterior.
  // Con otro atajo (Ajustes › General › Atajos de teclado), igual: mientras se mantienen sus modificadores, su tecla pasa a la
  // siguiente, y al soltarlos se va a la elegida.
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
  // El atajo del carrusel lo recibe comandos.js (el primer escuchador de la página) y lo abre; con el carrusel abierto, comandos.js
  // no hace nada y sus teclas son estas (en fase de captura: antes que el editor de LaTeX o cualquier campo).
  const atajoCarrusel = () => window.Comandos.atajo('app.carrusel');
  /** ¿Siguen pulsados los modificadores del atajo del carrusel? Al soltarlos, se va a la elegida */
  const sigueModificador = (e, c) => !c || ((!c.ctrl || e.ctrlKey) && (!c.alt || e.altKey) && (!c.meta || e.metaKey) && (c.ctrl || c.alt || c.meta));
  window.Comandos.definir({ id: 'app.carrusel', titulo: 'Cambiar de sección (carrusel)',
    descripcion: 'Como ⌘Tab en el Mac: mientras lo mantienes, cada pulsación pasa a la siguiente sección (con ⇧, a la anterior); al soltar, vas a la elegida.',
    seccion: 'General', donde: 'app', teclas: '⌃Tab', conMayus: true,
    hacer: (e) => { const c = atajoCarrusel(); abrirCarrusel(e.shiftKey && !(c && c.shift) ? -1 : 1); } });
  window.App.carruselAbierto = () => carrusel.abierto;
  window.addEventListener('keydown', (e) => {
    if (!carrusel.abierto) return;
    e.preventDefault();
    e.stopPropagation();
    const c = atajoCarrusel();
    if (e.key === 'Escape') cerrarCarrusel(false);
    else if (c && e.code === c.code) moverCarrusel(e.shiftKey && !c.shift ? -1 : 1);
    else if (e.key === 'ArrowRight' || e.key === 'ArrowLeft') moverCarrusel(e.key === 'ArrowRight' ? 1 : -1);
    else if (e.key === 'Enter' || !sigueModificador(e, c)) cerrarCarrusel(true);   // soltado sin que llegara su aviso
  }, true);
  window.addEventListener('keyup', (e) => {
    if (carrusel.abierto && !sigueModificador(e, atajoCarrusel())) cerrarCarrusel(true);
  }, true);
  window.addEventListener('blur', () => cerrarCarrusel(false));

  document.addEventListener('keydown', (e) => {
    if (window.Ajustes && window.Ajustes.abierta()) return;   // la ventana de Ajustes, encima: sus teclas son suyas
    if (pantalla && pantalla.tecla(e)) e.preventDefault();
  });
  // 0.57.2: ⌫ fuera de un campo de texto ya no vuelve a la sección de antes. WKWebView, en el Mac, trae lo que Safari quitó: si la
  // página no usa ⌫, va a la dirección anterior (⇧⌫, a la siguiente), y cada sección es una dirección (#mesa, #editor…): en la
  // Mesa, ⌫ sin una marca elegida (justo después de mover una nota) saltaba al Editor (el usuario, 23/12/2026, 10:04). Se para
  // aquí, en el último escuchador (la ventana, en la burbuja): lo que ⌫ hace en la página (borrar la marca elegida, borrar al
  // escribir, cerrar la pestaña del Editor que tiene el foco) sigue igual. Una línea en editor.log, como mucho cada 5 s. APP.md §6.
  const SIN_TEXTO = /^(button|checkbox|color|file|hidden|image|radio|range|reset|submit)$/i;
  const escribible = (t) => !!t && (t.isContentEditable === true
    || ((t.tagName === 'TEXTAREA' || (t.tagName === 'INPUT' && !SIN_TEXTO.test(t.type || 'text'))) && !t.readOnly && !t.disabled));
  let atrasAnotado = 0;
  window.addEventListener('keydown', (e) => {
    if (e.key !== 'Backspace' || e.metaKey || e.ctrlKey || e.altKey || e.defaultPrevented || escribible(e.target)) return;
    e.preventDefault();
    const ahora = Date.now();
    if (ahora - atrasAnotado < 5000 || !(window.Nativo && window.Nativo.disponible())) return;
    atrasAnotado = ahora;
    const s = location.hash.slice(1).split('?')[0] || 'temas';
    window.Nativo.pedir('editorAnotar', { texto: `${e.shiftKey ? '⇧⌫' : '⌫'} fuera de un campo de texto, en ${NOMBRE[s] || s}: no cambia de sección` }).catch(() => {});
  });
  window.addEventListener('hashchange', (ev) => {
    try { recordar(new URL(ev.oldURL).hash); } catch { /* sin dirección anterior */ }
    mostrar();
  });
  window.addEventListener('pagehide', () => recordar(location.hash));
  // un fichero soltado fuera de donde se espera no se abre en la ventana (la app dejaría de verse); la Mesa lo recibe por la
  // envoltura (mesa.js), y quien acepte ficheros soltados los trata antes que esto
  window.addEventListener('dragover', (e) => e.preventDefault());
  window.addEventListener('drop', (e) => e.preventDefault());
  mostrar();
  // el plan en iCloud, al día aunque no se abra el Calendario (calendario.js; solo si está enlazado y hace rato que no se publica)
  setTimeout(() => { if (window.PantallaCalendario && window.PantallaCalendario.alArrancar) window.PantallaCalendario.alArrancar(); }, 8000);
})();
