// Pantalla Mesa (main/APP.md §21; plan: documento «Plan: Biblioteca, visor y esquemas — app TCEE»): la pestaña donde se leen los
// documentos. Fase 1, DE PRUEBA: abrir PDF (botón, arrastrar desde el Finder o desde un tema con el botón Mesa del editor),
// pestañas de documentos, página, índice, miniaturas y buscar con ⌘P. No guarda nada del usuario: solo recuerda, en este Mac, qué
// documentos tenías abiertos. Ojo: «id» lo usa el puente para casar pregunta y respuesta (nativo.js); cada documento va como «doc».
// El PDF lo dibuja la envoltura (PDFKit, clase MesaMac de main/app/mac/TCEE.swift) en una vista nativa puesta encima del hueco que
// deja esta página. La página pone la cabecera, el índice y las teclas, y le dice a la envoltura dónde está el hueco y si se ve
// (op «mesaMarco»): se oculta al salir de la Mesa y mientras haya algo encima (Ajustes, la hoja de atajos, el carrusel de ⌃Tab).
// El teclado se queda siempre en la página: las flechas, ⌘C y el zoom se le mandan a la envoltura. Lo que la envoltura cuenta
// (la página a la vista, los ficheros soltados) llega por evento().
// Fuera de la app (pruebas, navegador) no hay envoltura: la pantalla lo dice y no abre nada.
'use strict';
window.PantallaMesa = (() => {
  const esc = (s) => String(s == null ? '' : s).replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
  const guardado = () => (window.App && window.App.guardado) || { leer: (k, d) => d, poner() {} };
  const nativo = () => !!(window.Nativo && window.Nativo.disponible());
  const LUPA = '<svg viewBox="0 0 16 16" width="13" height="13" aria-hidden="true"><circle cx="7" cy="7" r="4.6" fill="none" stroke="currentColor" stroke-width="1.5"/><path d="M10.4 10.4l3.4 3.4" stroke="currentColor" stroke-width="1.5" stroke-linecap="round"/></svg>';
  const ASPA = '<svg viewBox="0 0 16 16" width="10" height="10" aria-hidden="true"><path d="M4 4l8 8M12 4l-8 8" stroke="currentColor" stroke-width="1.6" stroke-linecap="round"/></svg>';
  const MAS = '<svg viewBox="0 0 16 16" width="12" height="12" aria-hidden="true"><path d="M8 3v10M3 8h10" stroke="currentColor" stroke-width="1.6" stroke-linecap="round"/></svg>';
  const FLECHA = (d) => `<svg viewBox="0 0 16 16" width="11" height="11" aria-hidden="true"><path d="${d}" fill="none" stroke="currentColor" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round"/></svg>`;

  let raiz = null;          // <main> mientras la Mesa está a la vista
  let docs = [];            // pestañas: documentos {id, ruta, titulo, paginas, pagina, indice: [{titulo, pagina, nivel}]} o vacías {id, vacia}
  let activo = null;        // id de la pestaña a la vista
  let vacias = 0;           // las pestañas vacías llevan ids negativos (los documentos, el número que les da la envoltura)
  let panel = null;         // 'indice' | 'miniaturas' | null: lo que va a la izquierda del documento
  let leidos = false;       // preferencias y documentos de la última vez, ya leídos
  let abriendo = 0;         // documentos que se están abriendo (los de iCloud pueden tardar en bajar)
  let aviso = '';           // el texto de la línea de estado
  const busca = { texto: '', n: 0, i: -1, reloj: null };
  let ultimoMarco = '';
  let pendiente = 0;        // requestAnimationFrame del marco
  let observadores = [];

  const pestana = () => docs.find((d) => d.id === activo) || null;
  /** El documento a la vista (null si la pestaña está vacía o no hay ninguna) */
  const doc = () => { const t = pestana(); return t && !t.vacia ? t : null; };
  /** El código del tema si el documento es su PDF compilado (temario/…/3.B.15/.build/main.pdf): la pestaña dice «Tema 3.B.15» */
  const temaDe = (datos) => { const m = /(?:^|\/)([34]\.[AB]\.\d+)\/\.build\/main\.pdf$/.exec(datos || ''); return m ? m[1] : null; };

  // ---------------------------------------------------------------- envoltura
  async function pedir(op, datos = {}, espera = 30000) {
    if (!nativo()) return null;
    try { return await window.Nativo.pedir(op, datos, espera); } catch (e) { decir(e.message || String(e)); return null; }
  }

  /** ¿Hay algo de la página encima de la Mesa (Ajustes, la hoja de atajos, un diálogo, el carrusel de ⌃Tab)? Entonces la vista
   *  nativa pasa por debajo de la página, que deja el hueco transparente: el documento se sigue viendo detrás (0.8.1) */
  function tapada() {
    if (window.App && window.App.carruselAbierto && window.App.carruselAbierto()) return true;
    return !!(window.Comandos && window.Comandos.capaEncima && window.Comandos.capaEncima());
  }

  /** Le dice a la envoltura dónde está el hueco del documento y si se ve (solo cuando cambia algo) */
  function marco() {
    pendiente = 0;
    const h = raiz && raiz.querySelector('.mesa-hueco');
    const r = h ? h.getBoundingClientRect() : { left: 0, top: 0, width: 0, height: 0 };
    const activa = !!raiz && raiz.isConnected;
    const debajo = activa && tapada();
    document.body.classList.toggle('mesa-debajo', debajo);
    const datos = {
      x: Math.round(r.left), y: Math.round(r.top), ancho: Math.round(r.width), alto: Math.round(r.height),
      visible: activa && !!doc() && r.width > 0 && r.height > 0, activa, debajo, miniaturas: panel === 'miniaturas',
    };
    const clave = JSON.stringify(datos);
    if (clave === ultimoMarco) return;
    ultimoMarco = clave;
    pedir('mesaMarco', datos);
  }
  const programarMarco = () => { if (!pendiente) pendiente = requestAnimationFrame(marco); };

  function vigilar() {
    dejarDeVigilar();
    const h = raiz.querySelector('.mesa-hueco');
    if (window.ResizeObserver && h) {
      const ro = new ResizeObserver(programarMarco);
      ro.observe(h);
      observadores.push(() => ro.disconnect());
    }
    // lo que se abre encima (Ajustes, la hoja de atajos, diálogos): la vista nativa se aparta mientras tanto
    const mo = new MutationObserver(programarMarco);
    mo.observe(document.body, { subtree: true, childList: true, attributes: true, attributeFilter: ['hidden', 'class', 'aria-modal', 'style'] });
    observadores.push(() => mo.disconnect());
    window.addEventListener('resize', programarMarco);
    observadores.push(() => window.removeEventListener('resize', programarMarco));
  }
  function dejarDeVigilar() { for (const f of observadores) f(); observadores = []; }

  // ---------------------------------------------------------------- abrir, cambiar y cerrar documentos
  function recordarAbiertos() {
    guardado().poner('mesaDocs', docs.map((d) => (d.datos ? { datos: d.datos } : { ruta: d.ruta })));
    guardado().poner('mesaActivo', doc() ? doc().ruta : null);
  }

  /** Abre un documento: {ruta} (absoluta: elegido o soltado) o {datos} (dentro de la carpeta TCEE, p. ej. el PDF de un tema) */
  async function abrir(donde, { mostrarlo = true } = {}) {
    const ya = docs.find((d) => (donde.ruta && d.ruta === donde.ruta) || (donde.datos && d.datos === donde.datos));
    if (ya) { if (mostrarlo) await mostrarDoc(ya.id); return ya; }
    if (!nativo()) { decir('La Mesa necesita la app: el documento lo dibuja la envoltura del Mac.'); return null; }
    abriendo++;
    decir('Abriendo… (si está solo en iCloud, el Mac lo baja primero)');
    const r = await pedir('mesaAbrir', donde, 180000);
    abriendo--;
    if (!r) { pintar(); return null; }
    const t = temaDe(donde.datos);
    const d = { id: r.doc, ruta: r.ruta, datos: donde.datos || null, titulo: t ? `Tema ${t}` : r.titulo, paginas: r.paginas, pagina: 1, indice: r.indice || [] };
    // con una pestaña vacía a la vista, el documento va en ella; si no, en otra nueva
    const k = docs.findIndex((x) => x.id === activo && x.vacia);
    if (k >= 0) docs.splice(k, 1, d); else docs.push(d);
    activo = d.id;   // la envoltura lo pone a la vista al abrirlo
    decir('');
    recordarAbiertos();
    pintar();
    return d;
  }

  async function mostrarDoc(id) {
    if (id === activo) return;
    const t = docs.find((x) => x.id === id);
    if (!t) return;
    const r = await pedir('mesaMostrar', { doc: t.vacia ? 0 : id });   // 0: nada (pestaña vacía)
    if (!r && !t.vacia) return;
    activo = id;
    const d = doc();
    if (d && r && r.pagina) d.pagina = r.pagina;
    limpiarBusqueda(false);
    recordarAbiertos();
    pintar();
  }

  async function cerrar(id) {
    const k = docs.findIndex((d) => d.id === id);
    if (k < 0) return;
    if (!docs[k].vacia) await pedir('mesaCerrar', { doc: id });
    docs.splice(k, 1);
    if (activo === id) {
      activo = null;
      const sig = docs[k] || docs[k - 1];
      if (sig) await mostrarDocForzado(sig.id);
    }
    limpiarBusqueda(false);
    recordarAbiertos();
    pintar();
  }
  async function mostrarDocForzado(id) { activo = null; await mostrarDoc(id); }

  /** + (⌘T): una pestaña vacía, donde abrir o soltar otro documento (si ya hay una vacía, va a ella) */
  async function nueva() {
    const hay = docs.find((d) => d.vacia);
    if (hay) { if (hay.id !== activo) await mostrarDoc(hay.id); else pintar(); return; }
    const t = { id: -(++vacias), vacia: true, titulo: 'Nueva pestaña' };
    docs.push(t);
    await mostrarDoc(t.id);
    limpiarBusqueda(false);
    pintar();
  }

  async function elegir() {
    const r = await pedir('mesaElegir', {}, 600000);
    if (!r || !r.rutas) return;
    for (const ruta of r.rutas) await abrir({ ruta });
  }

  /** La primera vez: el panel de la izquierda y los documentos que tenías abiertos */
  async function leer() {
    if (leidos) return;
    leidos = true;
    panel = guardado().leer('mesaPanel', 'indice');
    if (!nativo()) return;
    const antes = guardado().leer('mesaDocs', []);
    const elActivo = guardado().leer('mesaActivo', null);
    for (const x of antes) if (x && (x.ruta || x.datos)) await abrir(x.datos ? { datos: x.datos } : { ruta: x.ruta }, { mostrarlo: false });
    const a = docs.find((d) => d.ruta === elActivo);
    if (a && a.id !== activo) await mostrarDoc(a.id);
  }

  // ---------------------------------------------------------------- página, índice, búsqueda
  async function irA(pagina) {
    const d = doc();
    if (!d) return;
    const p = Math.max(1, Math.min(d.paginas, Math.round(Number(pagina) || 1)));
    await pedir('mesaIr', { pagina: p });
  }

  /** La entrada del índice en la que cae la página a la vista (la última que empieza antes o en ella) */
  function entradaActual(d) {
    let k = -1;
    d.indice.forEach((e, j) => { if (e.pagina && e.pagina <= d.pagina) k = j; });
    return k;
  }

  function limpiarBusqueda(conEnvoltura = true) {
    clearTimeout(busca.reloj);
    busca.texto = ''; busca.n = 0; busca.i = -1;
    if (conEnvoltura) pedir('mesaBuscar', { texto: '' });
  }

  async function buscar(texto) {
    busca.texto = texto;
    if (!texto.trim()) { limpiarBusqueda(); pintarBusqueda(); return; }
    const r = await pedir('mesaBuscar', { texto });
    if (!r || busca.texto !== texto) return;
    busca.n = r.n || 0; busca.i = r.n ? r.i : -1;
    pintarBusqueda();
  }

  async function siguiente(paso) {
    if (!busca.n) return;
    const r = await pedir('mesaSiguiente', { paso });
    if (!r) return;
    busca.n = r.n; busca.i = r.i;
    pintarBusqueda();
  }

  function enfocarBusqueda() {
    const i = raiz && raiz.querySelector('.mesa-buscar input');
    if (i) { i.focus(); i.select(); }
  }

  function cambiarPanel(p) {
    panel = panel === p ? null : p;
    guardado().poner('mesaPanel', panel);
    pintar();
  }

  function decir(t) {
    aviso = t || '';
    if (raiz) for (const e of raiz.querySelectorAll('.mesa-estado, .mesa-aviso')) e.textContent = aviso;
  }

  // ---------------------------------------------------------------- pintar
  function pintar() {
    if (!raiz) return;
    const d = doc();
    const conDoc = !!d;
    const a = document.activeElement;
    const enBuscador = !!(a && a.matches && a.matches('.mesa-buscar input'));
    raiz.innerHTML = `<section class="mesa${panel === 'indice' && conDoc ? ' con-indice' : ''}${conDoc ? '' : ' sin-barra'}">
      <header class="mesa-pestanas">
        <div class="mesa-lista" role="tablist" aria-label="Documentos abiertos">${docs.map((x) => `
          <div class="mesa-pestana${x.id === activo ? ' activa' : ''}${x.vacia ? ' vacia' : ''}" role="tab" tabindex="0" aria-selected="${x.id === activo}" data-doc="${x.id}"${x.vacia ? '' : ` title="${esc(x.ruta)}"`}>
            <span class="mesa-p-titulo">${esc(x.titulo)}</span>
            <button type="button" class="mesa-p-cerrar" data-cerrar="${x.id}" aria-label="Cerrar ${esc(x.titulo)}" title="Cerrar (⌘W)">${ASPA}</button>
          </div>`).join('')}
          <button type="button" class="mesa-mas" data-mesa="nueva" aria-label="Nueva pestaña" title="Nueva pestaña (⌘T)">${MAS}</button></div>
        <div class="mesa-herramientas">
          <button type="button" class="mesa-boton" data-mesa="abrir" title="Abrir un PDF (⌘O)">Abrir…</button>
        </div>
      </header>
      ${conDoc ? `<div class="mesa-barra">
        <div class="mesa-paneles">
          <button type="button" class="mesa-boton" data-panel="indice" aria-pressed="${panel === 'indice'}">Índice</button>
          <button type="button" class="mesa-boton" data-panel="miniaturas" aria-pressed="${panel === 'miniaturas'}">Miniaturas</button>
        </div>
        <p class="mesa-estado" aria-live="polite">${esc(aviso)}</p>
        <label class="mesa-pagina">pág. <input type="text" inputmode="numeric" value="${d.pagina}" aria-label="Ir a la página"> de <span>${d.paginas}</span></label>
        <div class="mesa-buscar">
          <span class="mesa-lupa">${LUPA}</span>
          <input type="search" placeholder="Buscar en el documento" aria-label="Buscar en el documento (⌘P)" value="${esc(busca.texto)}">
          <span class="mesa-cuenta"></span>
          <button type="button" class="mesa-flecha" data-buscar="-1" aria-label="Anterior (⇧↩)" title="Anterior (⇧↩)">${FLECHA('M4 10l4-4 4 4')}</button>
          <button type="button" class="mesa-flecha" data-buscar="1" aria-label="Siguiente (↩)" title="Siguiente (↩)">${FLECHA('M4 6l4 4 4-4')}</button>
        </div>
      </div>` : ''}
      <div class="mesa-cuerpo">
        ${panel === 'indice' && conDoc ? `<aside class="mesa-indice" aria-label="Índice del documento">${pintarIndice(d)}</aside>` : ''}
        <div class="mesa-hueco">${conDoc ? '' : pintarVacia()}</div>
      </div>
    </section>`;
    pintarBusqueda();
    if (enBuscador) { const i = raiz.querySelector('.mesa-buscar input'); if (i && !i.disabled) i.focus(); }
    if (observadores.length) vigilar();   // el hueco es otro: vuelve a observarlo
    ultimoMarco = '';
    programarMarco();
  }

  function pintarIndice(d) {
    if (!d.indice.length) return '<p class="mesa-indice-vacio">Este PDF no trae índice. Las miniaturas sirven para moverse por él.</p>';
    const k = entradaActual(d);
    return `<ol class="mesa-ind-lista">${d.indice.map((e, j) => `<li><button type="button" class="mesa-ind" style="--nivel:${Math.min(e.nivel || 0, 4)}" data-pagina="${e.pagina || ''}"${j === k ? ' aria-current="true"' : ''}>`
      + `<span class="mesa-ind-titulo">${esc(e.titulo)}</span>${e.pagina ? `<span class="mesa-ind-pag">${e.pagina}</span>` : ''}</button></li>`).join('')}</ol>`;
  }

  function pintarVacia() {
    if (!nativo()) {
      return `<div class="mesa-vacia"><h1>Mesa</h1><p>Esta pantalla necesita la app del Mac: el documento lo dibuja la envoltura, no la página.</p></div>`;
    }
    return `<div class="mesa-vacia"><h1>Mesa</h1>
      <p>${abriendo ? 'Abriendo el documento…' : 'Arrastra aquí un PDF desde el Finder o pulsa <b>Abrir…</b> (⌘O). Desde un tema, el botón <b>Mesa</b> del editor abre su PDF.'}</p>
      <p class="mesa-aviso" aria-live="polite">${esc(aviso)}</p>
      <p class="mesa-prueba">De prueba: los documentos se abren donde están y no se guarda nada.</p></div>`;
  }

  function pintarBusqueda() {
    const c = raiz && raiz.querySelector('.mesa-cuenta');
    if (!c) return;
    c.textContent = !busca.texto ? '' : busca.n ? `${busca.i + 1} de ${busca.n}` : 'Nada';
    for (const b of raiz.querySelectorAll('[data-buscar]')) b.disabled = !busca.n;
  }

  function pintarPagina() {
    const d = doc();
    if (!raiz || !d) return;
    const i = raiz.querySelector('.mesa-pagina input');
    if (i && document.activeElement !== i) i.value = d.pagina;
    const ind = raiz.querySelector('.mesa-indice');
    if (ind) {
      const k = entradaActual(d);
      ind.querySelectorAll('.mesa-ind').forEach((b, j) => { if (j === k) b.setAttribute('aria-current', 'true'); else b.removeAttribute('aria-current'); });
      const cur = ind.querySelector('[aria-current="true"]');
      if (cur && cur.scrollIntoView) cur.scrollIntoView({ block: 'nearest' });
    }
  }

  // ---------------------------------------------------------------- lo que hace el usuario
  function clic(ev) {
    const t = ev.target;
    const cerrarB = t.closest('[data-cerrar]');
    if (cerrarB) { ev.stopPropagation(); cerrar(Number(cerrarB.dataset.cerrar)); return; }
    const p = t.closest('[data-doc]');
    if (p) { mostrarDoc(Number(p.dataset.doc)); return; }
    if (t.closest('[data-mesa="abrir"]')) { elegir(); return; }
    if (t.closest('[data-mesa="nueva"]')) { nueva(); return; }
    const pan = t.closest('[data-panel]');
    if (pan && !pan.disabled) { cambiarPanel(pan.dataset.panel); return; }
    const b = t.closest('[data-buscar]');
    if (b) { siguiente(Number(b.dataset.buscar)); return; }
    const ind = t.closest('.mesa-ind');
    if (ind && ind.dataset.pagina) { irA(ind.dataset.pagina); }
  }

  function entrada(ev) {
    if (ev.target.matches('.mesa-buscar input')) {
      const v = ev.target.value;
      clearTimeout(busca.reloj);
      busca.reloj = setTimeout(() => buscar(v), 250);
    }
  }

  function teclaCampo(ev) {
    const t = ev.target;
    if (t.matches('.mesa-buscar input')) {
      if (ev.key === 'Enter') { ev.preventDefault(); clearTimeout(busca.reloj); if (t.value !== busca.texto) buscar(t.value); else siguiente(ev.shiftKey ? -1 : 1); }
      else if (ev.key === 'Escape') { ev.preventDefault(); t.value = ''; limpiarBusqueda(); pintarBusqueda(); t.blur(); }
      return;
    }
    if (t.matches('.mesa-pagina input')) {
      if (ev.key === 'Enter') { ev.preventDefault(); irA(t.value); t.blur(); }
      else if (ev.key === 'Escape') { ev.preventDefault(); const d = doc(); if (d) t.value = d.pagina; t.blur(); }
      return;
    }
    if (t.matches('.mesa-pestana') && (ev.key === 'Enter' || ev.key === ' ')) { ev.preventDefault(); mostrarDoc(Number(t.dataset.doc)); }
  }

  /** Teclas de la pantalla (app.js) cuando el foco no está en un campo: moverse por el documento, copiar y el zoom */
  function tecla(ev) {
    if (!raiz || !doc()) return false;
    const t = ev.target;
    if (t && (t.matches('input, textarea, select, [contenteditable="true"]'))) return false;
    if (t && t.closest && t.closest('button, [role="tab"]') && (ev.key === ' ' || ev.key === 'Enter')) return false;   // pulsar el botón
    const m = ev.metaKey || ev.ctrlKey;
    if (m && !ev.altKey && (ev.key === 'c' || ev.key === 'C')) {
      if (String(window.getSelection ? window.getSelection() : '').length) return false;   // texto de la página: copia normal
      pedir('mesaCopiar').then((r) => { if (r) decir(r.n ? `Copiado: ${r.n} caracteres.` : 'No hay nada seleccionado en el documento.'); });
      return true;
    }
    if (m && (ev.key === '+' || ev.key === '=')) { pedir('mesaZoom', { como: 'mas' }); return true; }
    if (m && ev.key === '-') { pedir('mesaZoom', { como: 'menos' }); return true; }
    if (m && ev.key === '0') { pedir('mesaZoom', { como: 'ajustar' }); return true; }
    if (m || ev.altKey) return false;
    const COMO = { ArrowDown: 'abajo', ArrowUp: 'arriba', PageDown: 'bajarPantalla', PageUp: 'subirPantalla', ' ': ev.shiftKey ? 'subirPantalla' : 'bajarPantalla', Home: 'inicio', End: 'fin', ArrowRight: 'paginaSiguiente', ArrowLeft: 'paginaAnterior' };
    const como = COMO[ev.key];
    if (!como) return false;
    pedir('mesaDesplazar', { como });
    return true;
  }

  // ---------------------------------------------------------------- lo que cuenta la envoltura
  function evento(e) {
    if (!e || !e.tipo) return;
    if (e.tipo === 'pagina') {
      const d = docs.find((x) => x.id === e.doc);
      if (!d) return;
      d.pagina = e.pagina;
      if (e.paginas) d.paginas = e.paginas;
      if (d.id === activo) pintarPagina();
    } else if (e.tipo === 'soltar') {
      const rutas = (e.rutas || []).filter((r) => /\.pdf$/i.test(r));
      if (!rutas.length) { decir('De momento la Mesa abre PDF; lo demás llegará con la Biblioteca.'); return; }
      if (location.hash.slice(1).split('?')[0] !== 'mesa') location.hash = '#mesa';
      (async () => { for (const ruta of rutas) await abrir({ ruta }); })();
    }
  }

  // ---------------------------------------------------------------- pantalla (app.js)
  async function mostrar(main, params) {
    const nueva = raiz !== main || !raiz.querySelector('.mesa');
    raiz = main;
    if (nueva) {
      raiz.onclick = clic;
      raiz.oninput = entrada;
      raiz.onkeydown = teclaCampo;
      raiz.onchange = null;
    }
    pintar();
    vigilar();
    await leer();
    const datos = params && params.get('datos');
    const ruta = params && params.get('ruta');
    if (datos || ruta) {
      await abrir(datos ? { datos } : { ruta });
      try { history.replaceState(null, '', '#mesa'); } catch { /* sin historial: da igual */ }
    }
    pintar();
  }

  /** Al dejar la Mesa (app.js): la vista nativa se aparta */
  function ocultar() {
    dejarDeVigilar();
    if (raiz) { raiz.onclick = null; raiz.oninput = null; raiz.onkeydown = null; }
    raiz = null;
    ultimoMarco = '';
    document.body.classList.remove('mesa-debajo');
    marco();
  }

  // ---------------------------------------------------------------- atajos (comandos.js: se cambian en Ajustes › General)
  const ORDENES = [
    ['mesa.buscar', 'Buscar en el documento', 'El buscador de la Mesa: ↩ va al siguiente, ⇧↩ al anterior y Esc lo borra.', '⌘P', () => !!(raiz && doc()), enfocarBusqueda],
    ['mesa.abrir', 'Abrir un documento en la Mesa', 'El panel de abrir del Mac, para elegir uno o varios PDF.', '⌘O', () => !!raiz, elegir],
    ['mesa.nueva', 'Nueva pestaña en la Mesa', 'Una pestaña vacía, donde abrir o soltar otro documento.', '⌘T', () => !!raiz, nueva],
    ['mesa.cerrar', 'Cerrar la pestaña', 'Cierra la pestaña a la vista de la Mesa.', '⌘W', () => !!(raiz && pestana()), () => cerrar(activo)],
    ['mesa.indice', 'Índice del documento', 'Enseña u oculta el índice a la izquierda.', null, () => !!(raiz && doc()), () => cambiarPanel('indice')],
    ['mesa.miniaturas', 'Miniaturas del documento', 'Enseña u oculta las miniaturas de las páginas a la izquierda.', null, () => !!(raiz && doc()), () => cambiarPanel('miniaturas')],
  ];
  for (const [id, titulo, descripcion, teclas, puede, hacer] of ORDENES) {
    const o = { id, titulo, descripcion, seccion: 'Mesa', donde: 'mesa', puede, hacer };
    if (teclas) o.teclas = teclas;
    window.Comandos.definir(o);
  }

  // al cargar la página (también con ⌘R), la envoltura olvida los documentos de antes y oculta su vista hasta que la Mesa la pida
  if (nativo()) window.Nativo.pedir('mesaReiniciar', {}).catch(() => {});

  return { mostrar, ocultar, tecla, evento, resumen: () => ({ activa: doc() ? doc().titulo : null, n: docs.length }) };
})();
