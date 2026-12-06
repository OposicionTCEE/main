// Herramientas de la barra de pestañas del editor (main/APP.md §8): el buscador de temas (⌘P), que abre el tema en una pestaña
// sin volver a Temas, y la nota nueva (⌘⇧N), que añade una NOTA al final de \modificaciones del tema elegido, como la acción
// «Nueva nota» del panel (mismas funciones: main/extension/inferencia.js). Esta versión no guarda: la nota es un cambio de prueba.
'use strict';
window.BarraEditor = (() => {
  const { esc } = window.LatexHTML;
  let temario = null;
  const recientes = [];   // temas a los que se han mandado notas en esta sesión (desempatan, como en el panel)
  let vincular = true;    // «viene del tema abierto»: se recuerda la última elección

  const normal = (s) => (s || '').normalize('NFD').replace(/[̀-ͯ]/g, '').toLowerCase();
  const temas = () => (temario = temario || window.Datos.temario()).then((d) => (d ? d.temas : []));
  const inferencia = () => window.Modulos.cargar('main/extension/inferencia.js');

  /** Temas que casan con lo escrito: el código (3B15, 3.b.15, b15) o todas las palabras en el título */
  function buscar(lista, q) {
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
    return res.sort((a, b) => b.puntos - a.puntos).slice(0, 8).map((r) => r.t);
  }

  const LUPA = '<svg viewBox="0 0 16 16" width="13" height="13" aria-hidden="true"><circle cx="7" cy="7" r="4.6" fill="none" stroke="currentColor" stroke-width="1.5"/><path d="M10.4 10.4L14 14" stroke="currentColor" stroke-width="1.5" stroke-linecap="round"/></svg>';
  const NOTA = '<svg viewBox="0 0 16 16" width="16" height="16" aria-hidden="true"><path d="M3.2 2.5h9.6a.7.7 0 0 1 .7.7v6.6l-3.7 3.7H3.2a.7.7 0 0 1-.7-.7V3.2a.7.7 0 0 1 .7-.7z" fill="none" stroke="currentColor" stroke-width="1.3" stroke-linejoin="round"/><path d="M9.8 13.4v-3a.6.6 0 0 1 .6-.6h3" fill="none" stroke="currentColor" stroke-width="1.3" stroke-linejoin="round"/><path d="M5 5.6h6M5 8.1h3.8" stroke="currentColor" stroke-width="1.3" stroke-linecap="round"/></svg>';

  /**
   * Pone el buscador y el botón de nota en «sitio». op: {abrir(código), activo() → código o null, abiertos() → [códigos],
   * anadirNota(código, texto, origen) → promesa de {ok, aviso}}. Devuelve {buscar(), nota()} para los atajos.
   */
  function crear(sitio, op) {
    sitio.innerHTML = `<div class="ed-buscador">
        <span class="ed-buscador-lupa">${LUPA}</span>
        <input type="search" class="ed-buscar" placeholder="Buscar tema" aria-label="Buscar un tema y abrirlo" autocomplete="off" spellcheck="false" role="combobox" aria-expanded="false" aria-controls="ed-resultados">
        <kbd class="ed-buscador-atajo">⌘P</kbd>
        <div class="ed-resultados" id="ed-resultados" role="listbox" aria-label="Temas" hidden></div>
      </div>
      <div class="ed-nota-sitio">
        <button type="button" class="ed-boton-nota" aria-label="Nota nueva" title="Nota nueva (⌘⇧N)" aria-haspopup="dialog" aria-expanded="false">${NOTA}</button>
        <div class="ed-notap" role="dialog" aria-label="Nota nueva" hidden>
          <div class="ed-notap-cab"><h2 class="ed-notap-titulo">Nota nueva</h2>
            <button type="button" class="ed-notap-cerrar" aria-label="Cerrar" title="Esc"><svg viewBox="0 0 12 12" width="10" height="10" aria-hidden="true"><path d="M3 3l6 6M9 3L3 9" stroke="currentColor" stroke-width="1.4" stroke-linecap="round"/></svg></button></div>
          <textarea class="ed-notap-texto" rows="4" placeholder="Escribe la nota. Si pones el código de un tema (3B29), irá a ese tema."></textarea>
          <p class="ed-notap-etq">Para el tema</p>
          <div class="ed-notap-destinos" role="radiogroup" aria-label="Tema de destino"></div>
          <input type="search" class="ed-notap-otro" placeholder="Otro tema: código o palabras" aria-label="Buscar otro tema de destino" autocomplete="off" spellcheck="false">
          <label class="ed-notap-desde" hidden><input type="checkbox"> <span></span></label>
          <div class="ed-notap-pie"><button type="button" class="ed-notap-anadir" disabled>Añadir nota</button><kbd>⌘↩</kbd></div>
          <p class="ed-notap-aviso">Va al final de <em>Modificaciones a realizar</em>. Esta versión no guarda: es una nota de prueba.</p>
          <p class="ed-notap-hecho" role="status" hidden></p>
        </div>
      </div>`;

    // ------------------------------------------------ buscador
    const entrada = sitio.querySelector('.ed-buscar');
    const caja = sitio.querySelector('.ed-resultados');
    let resultados = [];
    let elegido = 0;

    const pintarResultados = (cargando) => {
      const abiertos = new Set(op.abiertos());
      if (cargando) caja.innerHTML = '<p class="ed-resultados-vacio">Leyendo el temario…</p>';
      else if (!resultados.length) caja.innerHTML = `<p class="ed-resultados-vacio">Ningún tema con «${esc(entrada.value.trim())}»</p>`;
      else {
        caja.innerHTML = resultados.map((t, k) => `<div class="ed-resultado" role="option" id="ed-res-${k}" data-codigo="${esc(t.codigo)}" aria-selected="${k === elegido}">`
          + `<span class="ed-resultado-codigo">${esc(t.codigo)}</span><span class="ed-resultado-titulo">${esc(t.titulo)}</span>`
          + `${abiertos.has(t.codigo) ? '<span class="ed-resultado-abierto">abierto</span>' : ''}</div>`).join('');
      }
      caja.hidden = false;
      entrada.setAttribute('aria-expanded', 'true');
      entrada.setAttribute('aria-activedescendant', resultados.length ? `ed-res-${elegido}` : '');
    };
    const cerrarResultados = () => { caja.hidden = true; entrada.setAttribute('aria-expanded', 'false'); };
    const actualizar = async () => {
      const q = entrada.value;
      if (!q.trim()) { resultados = []; cerrarResultados(); return; }
      if (!temario) pintarResultados(true);
      const lista = await temas();
      if (entrada.value !== q) return;
      resultados = buscar(lista, q);
      elegido = 0;
      pintarResultados(false);
    };
    const abrirElegido = (codigo) => {
      const c = codigo || (resultados[elegido] && resultados[elegido].codigo);
      if (!c) return;
      entrada.value = '';
      resultados = [];
      cerrarResultados();
      entrada.blur();
      op.abrir(c);
    };
    entrada.addEventListener('input', actualizar);
    entrada.addEventListener('focus', () => { temas(); if (entrada.value.trim()) actualizar(); });
    entrada.addEventListener('blur', () => setTimeout(cerrarResultados, 120));
    entrada.addEventListener('keydown', (ev) => {
      if (ev.key === 'ArrowDown' || ev.key === 'ArrowUp') {
        if (!resultados.length) return;
        ev.preventDefault();
        elegido = (elegido + (ev.key === 'ArrowDown' ? 1 : -1) + resultados.length) % resultados.length;
        pintarResultados(false);
        const sel = caja.querySelector('[aria-selected="true"]');
        if (sel) sel.scrollIntoView({ block: 'nearest' });
      } else if (ev.key === 'Enter') {
        ev.preventDefault();
        abrirElegido();
      } else if (ev.key === 'Escape') {
        ev.preventDefault();
        ev.stopPropagation();
        if (entrada.value) { entrada.value = ''; resultados = []; cerrarResultados(); } else entrada.blur();
      }
    });
    caja.addEventListener('mousedown', (ev) => {
      const r = ev.target.closest('.ed-resultado');
      ev.preventDefault();   // que la entrada no pierda el foco antes de abrir
      if (r) abrirElegido(r.dataset.codigo);
    });

    // ------------------------------------------------ nota nueva
    const boton = sitio.querySelector('.ed-boton-nota');
    const panel = sitio.querySelector('.ed-notap');
    const texto = sitio.querySelector('.ed-notap-texto');
    const destinos = sitio.querySelector('.ed-notap-destinos');
    const otro = sitio.querySelector('.ed-notap-otro');
    const desde = sitio.querySelector('.ed-notap-desde');
    const anadir = sitio.querySelector('.ed-notap-anadir');
    const hecho = sitio.querySelector('.ed-notap-hecho');
    let opciones = [];        // [{codigo, titulo, motivo}]
    let destino = null;       // código elegido
    let aMano = false;        // el usuario eligió un destino: no se cambia solo al escribir

    /** Destinos posibles: lo buscado en «Otro tema» o, si no, códigos de la nota, palabras del título, el tema abierto y los recientes */
    async function calcularDestinos() {
      const [lista, I] = await Promise.all([temas(), inferencia()]);
      const porCodigo = new Map(lista.map((t) => [t.codigo, t]));
      const res = [];
      const poner = (t, motivo) => { if (t && !res.some((x) => x.codigo === t.codigo)) res.push({ codigo: t.codigo, titulo: t.titulo, motivo }); };
      if (otro.value.trim()) buscar(lista, otro.value).slice(0, 6).forEach((t) => poner(t, ''));
      else {
        const nota = texto.value;
        I.codigosEn(nota).forEach((c) => poner(porCodigo.get(c), 'código en la nota'));
        const pals = new Set(I.palabras(nota));
        if (pals.size) {
          lista.map((t) => ({ t, n: I.palabras(`${t.titulo} ${t.subtitulo}`).filter((p) => pals.has(p)).length }))
            .filter((x) => x.n > 0).sort((a, b) => b.n - a.n).slice(0, 3).forEach((x) => poner(x.t, 'título'));
        }
        poner(porCodigo.get(op.activo()), 'abierto');
        recientes.forEach((c) => poner(porCodigo.get(c), 'reciente'));
      }
      opciones = res.slice(0, 6);
      if (!aMano || !opciones.some((x) => x.codigo === destino)) { destino = opciones.length ? opciones[0].codigo : null; aMano = false; }
      pintarDestinos();
    }

    function pintarDestinos() {
      destinos.innerHTML = opciones.length ? opciones.map((x) => `<button type="button" class="ed-notap-destino" role="radio" aria-checked="${x.codigo === destino}" data-codigo="${esc(x.codigo)}" title="${esc(`${x.codigo}. ${x.titulo}`)}">`
        + `<span class="ed-notap-cod">${esc(x.codigo)}</span><span class="ed-notap-tit">${esc(x.titulo)}</span>${x.motivo ? `<span class="ed-notap-motivo">${esc(x.motivo)}</span>` : ''}</button>`).join('')
        : '<p class="ed-notap-ninguno">Ningún tema. Escribe un código o unas palabras en «Otro tema».</p>';
      const activo = op.activo();
      const mostrarDesde = !!activo && !!destino && destino !== activo;
      desde.hidden = !mostrarDesde;
      if (mostrarDesde) { desde.querySelector('span').textContent = `Viene de ${activo}, el tema abierto`; desde.querySelector('input').checked = vincular; }
      anadir.disabled = !texto.value.trim() || !destino;
      anadir.textContent = destino ? `Añadir a ${destino}` : 'Añadir nota';
    }

    let reloj = null;
    const programar = () => { clearTimeout(reloj); reloj = setTimeout(calcularDestinos, 180); anadir.disabled = !texto.value.trim() || !destino; };
    texto.addEventListener('input', () => { hecho.hidden = true; programar(); });
    otro.addEventListener('input', () => { aMano = false; programar(); });
    destinos.addEventListener('click', (ev) => {
      const b = ev.target.closest('.ed-notap-destino');
      if (!b) return;
      destino = b.dataset.codigo;
      aMano = true;
      pintarDestinos();
    });
    desde.querySelector('input').addEventListener('change', (ev) => { vincular = ev.target.checked; });

    async function enviar() {
      if (anadir.disabled) return;
      const activo = op.activo();
      const origen = activo && destino !== activo && desde.querySelector('input').checked ? activo : null;
      anadir.disabled = true;
      const r = await op.anadirNota(destino, texto.value, origen);
      if (r.ok) {
        const c = destino;
        recientes.splice(0, recientes.length, c, ...recientes.filter((x) => x !== c).slice(0, 4));
        texto.value = '';
        otro.value = '';
        aMano = false;
        hecho.innerHTML = `${esc(r.aviso)} <button type="button" class="ed-notap-ver" data-codigo="${esc(c)}">Ver</button>`;
        hecho.hidden = false;
        calcularDestinos();
      } else {
        hecho.textContent = r.aviso || 'No se ha podido añadir la nota.';
        hecho.hidden = false;
        anadir.disabled = false;
      }
    }
    anadir.addEventListener('click', enviar);
    hecho.addEventListener('click', (ev) => {
      const b = ev.target.closest('.ed-notap-ver');
      if (b) { cerrarNota(); op.abrir(b.dataset.codigo, { modificaciones: true }); }
    });

    function abrirNota() {
      panel.hidden = false;
      boton.setAttribute('aria-expanded', 'true');
      hecho.hidden = true;
      calcularDestinos();
      texto.focus();
    }
    function cerrarNota() {
      panel.hidden = true;
      boton.setAttribute('aria-expanded', 'false');
    }
    boton.addEventListener('click', () => (panel.hidden ? abrirNota() : cerrarNota()));
    sitio.querySelector('.ed-notap-cerrar').addEventListener('click', () => { cerrarNota(); boton.focus(); });
    panel.addEventListener('keydown', (ev) => {
      if (ev.key === 'Escape') { ev.preventDefault(); ev.stopPropagation(); cerrarNota(); boton.focus(); }
      else if (ev.key === 'Enter' && ev.metaKey) { ev.preventDefault(); ev.stopPropagation(); enviar(); }
    });
    document.addEventListener('mousedown', (ev) => {
      if (!panel.hidden && !panel.contains(ev.target) && !boton.contains(ev.target)) cerrarNota();
    });

    return {
      buscar() { entrada.focus(); entrada.select(); },
      nota() { if (panel.hidden) abrirNota(); else texto.focus(); },
    };
  }

  return { crear, buscar };
})();
