// Herramientas de la barra de pestañas del editor, a su derecha (main/APP.md §8): la nota nueva (⌘⇧N) y, a su derecha, el
// buscador de temas (⌘P), que abre el tema en una pestaña sin volver a Temas.
// La nota va por pasos, como «Nueva nota» del panel de VS Code (extension.js, tcee.nota; mismas funciones: inferencia.js):
//   1. se escribe la nota                                         → Intro o Tab
//   2. en el buscador, el tema de destino: sugeridos y todos       → ↑ ↓ e Intro
//   3. solo si hay un tema abierto distinto: ¿viene de él?         → ↑ ↓ e Intro
// y se añade al final de \modificaciones del tema elegido. ⇧Tab vuelve al paso anterior; Esc lo deja (lo escrito se guarda
// para la próxima vez). Esta versión no guarda en el fichero: la nota es un cambio de prueba en el editor.
'use strict';
window.BarraEditor = (() => {
  const { esc } = window.LatexHTML;
  let temario = null;

  const normal = (s) => (s || '').normalize('NFD').replace(/[̀-ͯ]/g, '').toLowerCase();
  const temas = () => (temario = temario || window.Datos.temario()).then((d) => (d ? d.temas : []));
  const inferencia = () => window.Modulos.cargar('main/extension/inferencia.js');
  const guardado = () => (window.App && window.App.guardado) || { leer: (k, d) => d, poner() {} };
  const pausa = () => new Promise((listo) => setTimeout(listo, 0));
  const sinEj = (c) => c.replace(/^[34]\./, '');

  /** Temas que casan con lo escrito: el código (3B15, 3.b.15, b15) o todas las palabras en el título */
  function buscar(lista, q, tope = 8) {
    const nq = normal(q).trim();
    if (!nq) return [];
    const comp = nq.replace(/[^a-z0-9]/g, '');
    const palabras = nq.split(/\s+/).filter(Boolean);
    const res = [];
    for (const t of lista) {
      const cod = t.codigo.toLowerCase().replace(/\./g, '');
      let puntos = 0;
      if (comp && cod === comp) puntos = 100;
      else if (comp.length >= 2 && /\d/.test(comp) && cod.startsWith(comp)) puntos = 70;
      else if (comp.length >= 2 && /^[ab]\d+$/.test(comp) && cod.endsWith(comp)) puntos = 60;
      if (!puntos) {
        const titulo = normal(t.titulo);
        const todo = `${titulo} ${normal(t.subtitulo)}`;
        if (palabras.every((p) => todo.includes(p))) puntos = titulo.includes(nq) ? 30 : 20;
      }
      if (puntos) res.push({ t, puntos });
    }
    return res.sort((a, b) => b.puntos - a.puntos).slice(0, tope).map((r) => r.t);
  }

  // ------------------------------------------------------------------ índice para sugerir el destino de una nota
  // El mismo que el panel (inferencia.js, construirIndice): todos los main.tex y las familias de modelos de desarrollos.json.
  // Se hace tema a tema, cediendo el paso entre uno y otro, para que se pueda seguir escribiendo mientras tanto.
  let indice = null;   // {desde, promesa}
  function prepararIndice() {
    if (indice && Date.now() - indice.desde < 10 * 60 * 1000) return indice.promesa;
    const anterior = indice;
    const promesa = (async () => {
      const [lista, I, des] = await Promise.all([temas(), inferencia(), window.Datos.json('main/analisis/desarrollos.json')]);
      const partes = [];
      let i = 0;
      const trabajador = async () => {
        while (i < lista.length) {
          const t = lista[i++];
          const texto = await window.Datos.texto(`${t.ruta}/main.tex`);
          if (texto != null) { partes.push(I.construirIndice([{ codigo: t.codigo, texto }], {})); await pausa(); }
        }
      };
      await Promise.all([trabajador(), trabajador(), trabajador(), trabajador()]);
      const df = new Map();
      for (const p of partes) for (const [k, v] of p.df) df.set(k, (df.get(k) || 0) + v);
      return { temas: partes.map((p) => p.temas[0]), df, n: partes.length, modelos: I.construirIndice([], (des && des.por_familia) || {}).modelos };
    })().catch(() => (anterior ? anterior.promesa : null));
    indice = { desde: Date.now(), promesa };
    return promesa;
  }

  const LUPA = '<svg viewBox="0 0 16 16" width="13" height="13" aria-hidden="true"><circle cx="7" cy="7" r="4.6" fill="none" stroke="currentColor" stroke-width="1.5"/><path d="M10.4 10.4L14 14" stroke="currentColor" stroke-width="1.5" stroke-linecap="round"/></svg>';
  const NOTA = '<svg viewBox="0 0 16 16" width="16" height="16" aria-hidden="true"><path d="M3.2 2.5h9.6a.7.7 0 0 1 .7.7v6.6l-3.7 3.7H3.2a.7.7 0 0 1-.7-.7V3.2a.7.7 0 0 1 .7-.7z" fill="none" stroke="currentColor" stroke-width="1.3" stroke-linejoin="round"/><path d="M9.8 13.4v-3a.6.6 0 0 1 .6-.6h3" fill="none" stroke="currentColor" stroke-width="1.3" stroke-linejoin="round"/><path d="M5 5.6h6M5 8.1h3.8" stroke="currentColor" stroke-width="1.3" stroke-linecap="round"/></svg>';
  const NOTA_PEQ = NOTA.replace('width="16" height="16"', 'width="12" height="12"');

  /**
   * Pone la nota y el buscador en «sitio». op: {abrir(código, opciones), activo() → código o null, abiertos() → [códigos],
   * anadirNota(código, texto, origen) → promesa de {ok, aviso}}. Devuelve {buscar(), nota()} para los atajos.
   */
  function crear(sitio, op) {
    sitio.innerHTML = `<button type="button" class="ed-boton-nota" aria-label="Nota nueva" title="Nota nueva" aria-haspopup="dialog" aria-expanded="false">${NOTA}</button>
      <div class="ed-buscador">
        <span class="ed-buscador-lupa">${LUPA}</span>
        <span class="ed-buscador-modo" hidden></span>
        <input type="search" class="ed-buscar" placeholder="Buscar tema" aria-label="Buscar un tema y abrirlo" autocomplete="off" spellcheck="false" role="combobox" aria-expanded="false" aria-controls="ed-desplegable" aria-autocomplete="list">
        <kbd class="ed-buscador-atajo"></kbd>
      </div>
      <div class="ed-desplegable" id="ed-desplegable" hidden></div>
      <div class="ed-nota-hecha" role="status" hidden></div>`;
    // los atajos de ahora (comandos.js; se cambian en Ajustes › General › Atajos de teclado)
    const atajos = () => {
      const C = window.Comandos;
      const kn = C ? C.tecla('editor.notaNueva') : '';
      const kp = C ? C.tecla('editor.abrirTema') : '';
      sitio.querySelector('.ed-boton-nota').title = kn ? `Nota nueva (${kn})` : 'Nota nueva';
      const kbd = sitio.querySelector('.ed-buscador-atajo');
      kbd.textContent = kp;
      kbd.hidden = !kp;
    };
    atajos();
    if (window.Comandos) window.Comandos.escuchar(atajos);

    const boton = sitio.querySelector('.ed-boton-nota');
    const caja = sitio.querySelector('.ed-buscador');
    const entrada = sitio.querySelector('.ed-buscar');
    const pildora = sitio.querySelector('.ed-buscador-modo');
    const despl = sitio.querySelector('.ed-desplegable');
    const hecha = sitio.querySelector('.ed-nota-hecha');

    // paso: null (buscador normal) | 'texto' | 'destino' | 'origen'
    let paso = null;
    let borrador = '';           // lo escrito en la nota (sigue ahí si se deja a medias)
    let destino = null;          // {codigo, titulo}
    let antes = null;            // dónde estaba el foco al empezar la nota: vuelve allí al terminar
    let opciones = [];           // lo que se ve en el desplegable: [{codigo, titulo, motivo, grupo}] u opciones del paso 3
    let elegido = 0;
    let sugeridos = null;        // sugerencias del paso 2 (null: aún calculándose)
    let reloj = null;

    // ------------------------------------------------ desplegable
    function abrirDesplegable() { despl.hidden = false; entrada.setAttribute('aria-expanded', 'true'); }
    function cerrarDesplegable() { despl.hidden = true; entrada.setAttribute('aria-expanded', 'false'); entrada.removeAttribute('aria-activedescendant'); }

    const fila = (x, k, extra = '') => `<div class="ed-resultado" role="option" id="ed-op-${k}" data-k="${k}" aria-selected="${k === elegido}">`
      + `<span class="ed-resultado-codigo">${esc(x.codigo)}</span><span class="ed-resultado-titulo">${esc(x.titulo)}</span>${extra}</div>`;

    function marcarElegido() {
      for (const r of despl.querySelectorAll('[data-k]')) r.setAttribute('aria-selected', String(Number(r.dataset.k) === elegido));
      const sel = despl.querySelector(`[data-k="${elegido}"]`);
      if (sel) { sel.scrollIntoView({ block: 'nearest' }); entrada.setAttribute('aria-activedescendant', sel.id); }
    }

    // ------------------------------------------------ buscador normal
    async function actualizarBusqueda() {
      const q = entrada.value;
      if (!q.trim()) { opciones = []; cerrarDesplegable(); return; }
      if (!temario) { despl.innerHTML = '<p class="ed-desplegable-vacio">Leyendo el temario…</p>'; abrirDesplegable(); }
      const lista = await temas();
      if (entrada.value !== q || paso) return;
      opciones = buscar(lista, q);
      elegido = 0;
      const abiertos = new Set(op.abiertos());
      despl.innerHTML = opciones.length
        ? `<div role="listbox" aria-label="Temas">${opciones.map((t, k) => fila(t, k, abiertos.has(t.codigo) ? '<span class="ed-resultado-motivo">abierto</span>' : '')).join('')}</div>`
        : `<p class="ed-desplegable-vacio">Ningún tema con «${esc(q.trim())}»</p>`;
      abrirDesplegable();
      marcarElegido();
    }

    function abrirElegido(k) {
      const t = opciones[k == null ? elegido : k];
      if (!t) return;
      entrada.value = '';
      opciones = [];
      cerrarDesplegable();
      entrada.blur();
      op.abrir(t.codigo);
    }

    // ------------------------------------------------ nota: paso 1, el texto
    function pasoTexto() {
      paso = 'texto';
      boton.setAttribute('aria-expanded', 'true');
      entrada.value = '';
      entrada.placeholder = 'Buscar tema';
      ponerModo();
      despl.innerHTML = `<div class="ed-nota-paso" role="dialog" aria-label="Nota nueva">
          <p class="ed-nota-pregunta">Nota nueva</p>
          <textarea class="ed-nota-texto" rows="2" aria-label="Texto de la nota" placeholder="Escribe la nota. Si pones el código de un tema (p. ej. 3B29), irá a ese tema."></textarea>
          <p class="ed-nota-pie"><kbd>↩</kbd> o <kbd>⇥</kbd> elegir el tema<span>·</span><kbd>esc</kbd> dejarla</p>
        </div>`;
      abrirDesplegable();
      const ta = despl.querySelector('.ed-nota-texto');
      ta.value = borrador;
      crecer(ta);
      ta.focus();
      ta.setSelectionRange(ta.value.length, ta.value.length);
      prepararIndice();   // mientras se escribe
    }

    function crecer(ta) { ta.style.height = 'auto'; ta.style.height = `${Math.min(ta.scrollHeight + 2, 190)}px`; }

    // ------------------------------------------------ paso 2, el tema de destino (en el buscador)
    async function pasoDestino() {
      paso = 'destino';
      destino = null;
      sugeridos = null;
      elegido = 0;
      entrada.value = '';
      entrada.placeholder = '¿A qué tema va? Código o palabras';
      ponerModo();
      entrada.focus();
      pintarDestinos();
      const texto = borrador;
      const [lista, I] = await Promise.all([temas(), inferencia()]);
      if (paso !== 'destino' || borrador !== texto) return;
      sugeridos = rapidas(lista, I, texto);   // al momento; las del índice completo, en cuanto esté
      pintarDestinos();
      const idx = await prepararIndice();
      if (!idx || paso !== 'destino' || borrador !== texto) return;
      const sug = I.sugerir(idx, texto, { abierto: op.activo(), recientes: guardado().leer('notaRecientes', []) });
      const porCodigo = new Map(lista.map((t) => [t.codigo, t]));
      sugeridos = sug.filter((x) => x.puntos > 0).slice(0, 5).map((x) => ({ codigo: x.codigo, titulo: (porCodigo.get(x.codigo) || x).titulo, motivo: x.motivo }));
      if (!entrada.value.trim() && elegido === 0) pintarDestinos();
    }

    /** Sugerencias sin el índice: códigos de la nota, palabras del título, el tema abierto y los recientes */
    function rapidas(lista, I, nota) {
      const porCodigo = new Map(lista.map((t) => [t.codigo, t]));
      const res = [];
      const poner = (t, motivo) => { if (t && !res.some((x) => x.codigo === t.codigo)) res.push({ codigo: t.codigo, titulo: t.titulo, motivo }); };
      I.codigosEn(nota).forEach((c) => poner(porCodigo.get(c), 'código en la nota'));
      const pals = new Set(I.palabras(nota));
      if (pals.size) {
        lista.map((t) => ({ t, n: I.palabras(`${t.titulo} ${t.subtitulo}`).filter((p) => pals.has(p)).length }))
          .filter((x) => x.n > 0).sort((a, b) => b.n - a.n).slice(0, 3).forEach((x) => poner(x.t, 'título del tema'));
      }
      poner(porCodigo.get(op.activo()), 'tema abierto');
      guardado().leer('notaRecientes', []).forEach((c) => poner(porCodigo.get(c), 'usado hace poco'));
      return res.slice(0, 5);
    }

    async function pintarDestinos() {
      const lista = await temas();
      if (paso !== 'destino') return;
      const q = entrada.value;
      const cita = `<p class="ed-nota-cita">${NOTA_PEQ}<span>${esc(borrador)}</span></p>`;
      let html = '';
      if (q.trim()) {
        const sug = new Map((sugeridos || []).map((x) => [x.codigo, x.motivo]));
        opciones = buscar(lista, q, 12).map((t) => ({ codigo: t.codigo, titulo: t.titulo, motivo: sug.get(t.codigo) || '' }));
        html = opciones.length ? opciones.map((x, k) => fila(x, k, x.motivo ? `<span class="ed-resultado-motivo">✦ ${esc(x.motivo)}</span>` : '')).join('')
          : `<p class="ed-desplegable-vacio">Ningún tema con «${esc(q.trim())}»</p>`;
      } else {
        const top = sugeridos || [];
        const resto = lista.filter((t) => !top.some((x) => x.codigo === t.codigo)).map((t) => ({ codigo: t.codigo, titulo: t.titulo, motivo: '' }));
        opciones = [...top, ...resto];
        html = `<p class="ed-grupo">Sugeridos${sugeridos ? '' : ' <span class="ed-grupo-nota">calculando…</span>'}</p>`
          + top.map((x, k) => fila(x, k, `<span class="ed-resultado-motivo">✦ ${esc(x.motivo)}</span>`)).join('')
          + '<p class="ed-grupo">Todos los temas</p>'
          + resto.map((x, k) => fila(x, top.length + k)).join('');
      }
      if (elegido >= opciones.length) elegido = 0;
      despl.innerHTML = `${cita}<div class="ed-lista" role="listbox" aria-label="Tema de destino">${html}</div>
        <p class="ed-nota-pie"><kbd>↑</kbd><kbd>↓</kbd> elegir<span>·</span><kbd>↩</kbd> aceptar<span>·</span><kbd>⇧⇥</kbd> volver a la nota<span>·</span><kbd>esc</kbd> dejarla</p>`;
      abrirDesplegable();
      marcarElegido();
    }

    function elegirDestino(k) {
      const x = opciones[k == null ? elegido : k];
      if (!x) return;
      destino = { codigo: x.codigo, titulo: x.titulo };
      const abierto = op.activo();
      if (abierto && abierto !== destino.codigo) pasoOrigen(); else enviar(null);
    }

    // ------------------------------------------------ paso 3, ¿viene del tema abierto?
    function pasoOrigen() {
      paso = 'origen';
      const abierto = op.activo();
      entrada.value = '';
      entrada.placeholder = `¿La nota viene de ${abierto}?`;
      ponerModo();
      const si = { v: true, titulo: `Desde ${abierto}`, detalle: 'La nota surge del tema que estás trabajando' };
      const no = { v: false, titulo: 'Sin relación con el tema abierto', detalle: 'Solo anotas algo que has leído o pensado' };
      opciones = guardado().leer('notaVincular', true) ? [si, no] : [no, si];
      elegido = 0;
      despl.innerHTML = `<p class="ed-nota-cita">${NOTA_PEQ}<span>${esc(borrador)}</span></p>
        <div class="ed-lista" role="listbox" aria-label="¿Viene del tema abierto?">${opciones.map((x, k) => `<div class="ed-resultado ed-opcion" role="option" id="ed-op-${k}" data-k="${k}" aria-selected="${k === elegido}">`
          + `<span class="ed-opcion-titulo">${esc(x.titulo)}</span><span class="ed-opcion-detalle">${esc(x.detalle)}</span></div>`).join('')}</div>
        <p class="ed-nota-pie"><kbd>↑</kbd><kbd>↓</kbd> elegir<span>·</span><kbd>↩</kbd> añadir la nota<span>·</span><kbd>⇧⇥</kbd> volver<span>·</span><kbd>esc</kbd> dejarla</p>`;
      abrirDesplegable();
      marcarElegido();
      entrada.focus();
    }

    // ------------------------------------------------ enviar, dejar y estado del buscador
    async function enviar(origen) {
      const x = destino;
      const texto = borrador;
      const r = await op.anadirNota(x.codigo, texto, origen);
      if (!r.ok) { mostrarHecha(r.aviso || 'No se ha podido añadir la nota.', null); return; }
      if (paso === 'origen') guardado().poner('notaVincular', !!origen);
      guardado().poner('notaRecientes', [x.codigo, ...guardado().leer('notaRecientes', []).filter((c) => c !== x.codigo)].slice(0, 5));
      borrador = '';
      terminar();
      mostrarHecha(r.aviso, x.codigo);
    }

    /** Sale de la nota (Esc, clic fuera o al enviarla): el buscador vuelve a ser buscador y el foco, adonde estaba */
    function terminar() {
      const volver = antes;
      paso = null;
      destino = null;
      opciones = [];
      antes = null;
      entrada.value = '';
      entrada.placeholder = 'Buscar tema';
      boton.setAttribute('aria-expanded', 'false');
      ponerModo();
      cerrarDesplegable();
      if (volver && volver.isConnected && volver !== entrada) volver.focus({ preventScroll: true }); else entrada.blur();
    }

    function dejar() {
      const ta = despl.querySelector('.ed-nota-texto');
      if (ta) borrador = ta.value;
      terminar();
    }

    function ponerModo() {
      const enNota = paso === 'destino' || paso === 'origen';
      caja.classList.toggle('en-nota', enNota);
      pildora.hidden = !enNota;
      pildora.innerHTML = paso === 'origen' && destino ? `${NOTA_PEQ}Nota → ${esc(sinEj(destino.codigo))}` : `${NOTA_PEQ}Nota`;
      entrada.readOnly = paso === 'origen';
      entrada.setAttribute('aria-label', paso === 'destino' ? 'Tema de destino de la nota' : paso === 'origen' ? '¿La nota viene del tema abierto?' : 'Buscar un tema y abrirlo');
    }

    function mostrarHecha(aviso, codigo) {
      clearTimeout(reloj);
      hecha.innerHTML = `${NOTA_PEQ}<span>${esc(aviso)}</span>${codigo ? `<button type="button" class="ed-nota-ver" data-codigo="${esc(codigo)}">Ver</button>` : ''}`;
      hecha.hidden = false;
      reloj = setTimeout(() => { hecha.hidden = true; }, 7000);
    }
    hecha.addEventListener('click', (ev) => {
      const b = ev.target.closest('.ed-nota-ver');
      if (!b) return;
      hecha.hidden = true;
      op.abrir(b.dataset.codigo, { modificaciones: true });
    });

    function empezarNota() {
      if (!paso) antes = document.activeElement;
      hecha.hidden = true;
      pasoTexto();
    }

    // ------------------------------------------------ teclas y ratón
    entrada.addEventListener('input', () => {
      if (paso === 'destino') { elegido = 0; pintarDestinos(); } else if (!paso) actualizarBusqueda();
    });
    entrada.addEventListener('focus', () => { temas(); if (!paso && entrada.value.trim()) actualizarBusqueda(); });
    entrada.addEventListener('blur', () => setTimeout(() => {
      if (!paso && document.activeElement !== entrada) cerrarDesplegable();
    }, 120));
    entrada.addEventListener('keydown', (ev) => {
      const n = opciones.length;
      if ((ev.key === 'ArrowDown' || ev.key === 'ArrowUp') && n) {
        ev.preventDefault();
        elegido = (elegido + (ev.key === 'ArrowDown' ? 1 : -1) + n) % n;
        marcarElegido();
      } else if (ev.key === 'Enter') {
        ev.preventDefault();
        if (paso === 'destino') elegirDestino();
        else if (paso === 'origen') { if (opciones[elegido]) enviar(opciones[elegido].v ? op.activo() : null); }
        else abrirElegido();
      } else if (ev.key === 'Tab' && ev.shiftKey && !ev.ctrlKey && paso) {
        ev.preventDefault();
        if (paso === 'destino') pasoTexto(); else if (paso === 'origen') pasoDestino();
      } else if (ev.key === 'Escape') {
        ev.preventDefault();
        ev.stopPropagation();
        if (paso) dejar();
        else if (entrada.value) { entrada.value = ''; opciones = []; cerrarDesplegable(); } else entrada.blur();
      }
    });

    despl.addEventListener('keydown', (ev) => {
      const ta = ev.target.closest && ev.target.closest('.ed-nota-texto');
      if (!ta) return;
      if ((ev.key === 'Enter' && !ev.shiftKey && !ev.altKey) || (ev.key === 'Tab' && !ev.shiftKey && !ev.ctrlKey)) {
        ev.preventDefault();
        if (!ta.value.trim()) { ta.classList.remove('vacia'); void ta.offsetWidth; ta.classList.add('vacia'); return; }
        borrador = ta.value.trim();
        pasoDestino();
      } else if (ev.key === 'Escape') {
        ev.preventDefault();
        ev.stopPropagation();
        dejar();
      }
    });
    despl.addEventListener('input', (ev) => { if (ev.target.classList.contains('ed-nota-texto')) { borrador = ev.target.value; crecer(ev.target); } });
    despl.addEventListener('mousedown', (ev) => {
      const r = ev.target.closest('[data-k]');
      if (!r) return;
      ev.preventDefault();   // que el buscador no pierda el foco
      const k = Number(r.dataset.k);
      if (paso === 'destino') elegirDestino(k);
      else if (paso === 'origen') { if (opciones[k]) enviar(opciones[k].v ? op.activo() : null); }
      else abrirElegido(k);
    });
    boton.addEventListener('click', () => (paso ? dejar() : empezarNota()));
    document.addEventListener('mousedown', (ev) => {
      if (paso && !sitio.contains(ev.target)) dejar();
    });

    return {
      buscar() { if (paso) dejar(); entrada.focus(); entrada.select(); },
      nota() { if (paso === 'texto') { const ta = despl.querySelector('.ed-nota-texto'); if (ta) ta.focus(); } else empezarNota(); },
    };
  }

  return { crear, buscar };
})();
