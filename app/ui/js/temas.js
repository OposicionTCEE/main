// Pantalla de Temas: el estante (un lomo por tema: color de su bloque, altura = páginas del cuerpo) y la lista por bloques.
// Fase visual: solo lectura. Filtros en la dirección (#temas?ej=3&parte=A), para que sobrevivan a ⌘R.
'use strict';
window.PantallaTemas = (() => {
  const esc = (s) => String(s).replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
  const sinTildes = (s) => s.normalize('NFD').replace(/[̀-ͯ]/g, '').toLowerCase();
  const NEUTRO = 'var(--gris-claro)';
  /** Estilo del color de un bloque: los muy oscuros (el azul marino de Historia económica) se aclaran en modo oscuro (app.css) */
  function color(c) {
    const m = /^#([0-9a-f]{6})$/i.exec(c || '');
    if (!m) return `--color:${c}`;
    const [r, g, b] = [0, 2, 4].map((i) => parseInt(m[1].slice(i, i + 2), 16) / 255).map((v) => (v <= 0.03928 ? v / 12.92 : ((v + 0.055) / 1.055) ** 2.4));
    const luz = 0.2126 * r + 0.7152 * g + 0.0722 * b;
    if (luz >= 0.05) return `--color:${c}`;
    // muy oscuro (el azul marino de algún bloque): en modo oscuro se usa una versión aclarada, mezclada al 45 % con blanco
    const claro = '#' + [0, 2, 4].map((i) => Math.round(parseInt(m[1].slice(i, i + 2), 16) * 0.55 + 255 * 0.45).toString(16).padStart(2, '0')).join('');
    return `--color-dia:${c};--color-noche:${claro}`;
  }
  const ORIENTACION = [25, 35];   // páginas del cuerpo (GUIA_TEMAS.md §2.5): una guía, no un límite
  const TECHO = 50;               // el estante llega a 50 páginas; los temas más largos llegan arriba con una marca

  let datos = null;          // {temas, bloques}
  let cargando = null;       // la lectura en curso
  let filtro = { ej: '3', parte: '', q: '' };
  let seleccion = null;      // código del tema abierto en la ficha
  let principal = null;
  let yaCrecio = false;      // el estante crece una sola vez, al abrir la app

  // ---------------------------------------------------------------- datos a mostrar
  const temasDe = () => datos.temas.filter((t) => t.ejercicio === filtro.ej && (!filtro.parte || t.parte === filtro.parte));

  function coincide(t) {
    if (!filtro.q) return true;
    const q = sinTildes(filtro.q.trim());
    return sinTildes(`${t.codigo} ${t.titulo} ${t.subtitulo}`).includes(q);
  }

  /** [{titulo, bloques: [{id, nombre, color, temas}]}] para el ejercicio y la parte elegidos */
  function agrupar(temas) {
    const def = datos.bloques[filtro.ej];
    const orden = (a, b) => a.parte.localeCompare(b.parte) || Number(a.codigo.split('.')[2]) - Number(b.codigo.split('.')[2]);
    if (!def) {
      const bloques = ['A', 'B'].map((p) => ({ id: `parte-${p}`, nombre: `Parte ${p}`, color: NEUTRO, temas: temas.filter((t) => t.parte === p) }));
      return [{ titulo: null, bloques: bloques.filter((b) => b.temas.length) }];
    }
    const grupos = (def.grupos || []).map((g) => ({ titulo: g, bloques: [] }));
    for (const b of def.bloques || []) {
      const ts = temas.filter((t) => t.bloque === b.id).sort(orden);
      if (!ts.length) continue;
      let g = grupos.find((x) => x.titulo === b.grupo);
      if (!g) { g = { titulo: b.grupo || null, bloques: [] }; grupos.push(g); }
      g.bloques.push({ id: b.id, nombre: b.nombre, color: b.color, temas: ts });
    }
    const sueltos = temas.filter((t) => !t.bloque).sort(orden);
    if (sueltos.length) grupos.push({ titulo: 'Sin bloque', bloques: [{ id: 'sin-bloque', nombre: 'Temas sin bloque', color: NEUTRO, temas: sueltos }] });
    return grupos.filter((g) => g.bloques.length);
  }

  function bloqueDe(t) {
    const def = datos.bloques[t.ejercicio];
    return def ? (def.bloques || []).find((b) => b.id === t.bloque) || null : null;
  }

  // ---------------------------------------------------------------- piezas
  function boton(clave, valor, texto) {
    return `<button type="button" data-${clave}="${valor}" aria-pressed="${filtro[clave] === valor}">${texto}</button>`;
  }

  function estante(grupos) {
    const todos = grupos.flatMap((g) => g.bloques.flatMap((b) => b.temas));
    if (!todos.length) return '';
    const max = TECHO;
    let i = 0;
    const tramos = grupos.flatMap((g) => g.bloques).map((b) => `<div class="tramo">${b.temas.map((t) => {
      const alto = t.cuerpo != null ? Math.min(Math.max(t.cuerpo / max, 0.04), 1) : 0.05;
      const clases = ['lomo', t.cuerpo == null ? 'sin-medir' : '', t.cuerpo > TECHO ? 'sobra' : '', t.estado === 'error' ? 'error' : ''].filter(Boolean).join(' ');
      return `<button type="button" tabindex="-1" class="${clases}" data-codigo="${t.codigo}" style="--alto:${alto.toFixed(3)};${color(b.color)};--i:${i++}" aria-label="${esc(`${t.codigo}, ${t.titulo}`)}"></button>`;
    }).join('')}</div>`).join('');
    const medidos = todos.filter((t) => t.cuerpo != null).length;
    const errores = todos.filter((t) => t.estado === 'error').length;
    const sinCompilar = todos.filter((t) => !t.estado).length;
    const n = todos.length;
    const largos = todos.filter((t) => t.cuerpo > TECHO).length;
    const cifras = [`${medidos} de ${n} tienen el cuerpo medido`];
    if (errores) cifras.push(`${errores} no ${errores === 1 ? 'compila' : 'compilan'}`);
    if (sinCompilar) cifras.push(`${sinCompilar} ${sinCompilar === 1 ? 'está' : 'están'} sin compilar`);
    const frase = `Cada lomo es un tema y su altura, las páginas del cuerpo; la banda marca de ${ORIENTACION[0]} a ${ORIENTACION[1]}`
      + `${largos ? `, y los que pasan de ${TECHO} llevan una muesca arriba` : ''}. `
      + `${cifras.length > 1 ? `${cifras.slice(0, -1).join(', ')} y ${cifras[cifras.length - 1]}` : cifras[0]}.`;
    const pos = (p) => (p / max * 100).toFixed(2);
    return `<figure class="estante${yaCrecio ? '' : ' crece'}">
      <div class="estante-zona">
        <div class="banda" style="bottom:${pos(ORIENTACION[0])}%;height:${(pos(ORIENTACION[1]) - pos(ORIENTACION[0])).toFixed(2)}%"></div>
        <span class="marca" style="bottom:${pos(ORIENTACION[0])}%">${ORIENTACION[0]}</span>
        <span class="marca" style="bottom:${pos(ORIENTACION[1])}%">${ORIENTACION[1]}</span>
        <div class="lomos">${tramos}</div>
      </div>
      <figcaption>${frase}</figcaption>
    </figure>`;
  }

  function fila(t) {
    const estado = t.estado === 'error' ? '<span class="estado error" title="No compila"></span>'
      : !t.estado ? '<span class="estado sin" title="Sin compilar"></span>' : '<span class="estado"></span>';
    return `<li><button type="button" class="fila" data-codigo="${t.codigo}"${seleccion === t.codigo ? ' aria-current="true"' : ''}>`
      + `<span class="codigo">${t.codigo}</span><span class="titulo">${esc(t.titulo)}</span>`
      + `<span class="paginas">${t.cuerpo != null ? `${t.cuerpo} págs.` : ''}</span>${estado}</button></li>`;
  }

  function lista(grupos) {
    const html = grupos.map((g) => `${g.titulo ? `<h2 class="grupo">${esc(g.titulo)}</h2>` : ''}${g.bloques.map((b) => `
      <section class="bloque" style="${color(b.color)}">
        <h3>${esc(b.nombre)}<span class="cuenta">${b.temas.length === 1 ? '1 tema' : `${b.temas.length} temas`}</span></h3>
        <ol class="filas">${b.temas.map(fila).join('')}</ol>
      </section>`).join('')}`).join('');
    return html || `<p class="vacio">Ningún tema coincide con «${esc(filtro.q)}».</p>`;
  }

  function ficha() {
    const t = seleccion && datos.temas.find((x) => x.codigo === seleccion);
    if (!t) return '';
    const b = bloqueDe(t);
    let cuerpo = 'Sin medir: se mide al compilar';
    if (t.cuerpo != null) {
      cuerpo = `${t.cuerpo} páginas`;
      if (t.cuerpo > ORIENTACION[1]) cuerpo += `, por encima de la orientación (${ORIENTACION[0]} a ${ORIENTACION[1]})`;
      else if (t.cuerpo < ORIENTACION[0]) cuerpo += `, por debajo de la orientación (${ORIENTACION[0]} a ${ORIENTACION[1]})`;
    }
    const compilacion = t.estado === 'ok' ? 'Correcta' : t.estado === 'error' ? 'Con errores' : 'Sin compilar';
    return `<aside class="ficha" aria-label="Ficha del tema ${t.codigo}">
      <button type="button" class="cerrar" aria-label="Cerrar la ficha"><svg viewBox="0 0 16 16" width="14" height="14" aria-hidden="true"><path d="M3.5 3.5l9 9M12.5 3.5l-9 9" stroke="currentColor" stroke-width="1.5" stroke-linecap="round"/></svg></button>
      <p class="ficha-codigo">Tema ${t.codigo}</p>
      <h2 class="ficha-titulo">${esc(t.titulo)}</h2>
      ${t.subtitulo ? `<p class="ficha-subtitulo">${esc(t.subtitulo)}</p>` : ''}
      <dl class="ficha-datos">
        ${b ? `<div><dt>Bloque</dt><dd><span class="muestra" style="${color(b.color)}"></span>${esc(b.nombre)}</dd></div>` : ''}
        <div><dt>Ejercicio</dt><dd>${t.ejercicio}.º, parte ${t.parte}</dd></div>
        <div><dt>Cuerpo</dt><dd>${cuerpo}</dd></div>
        <div><dt>Compilación</dt><dd>${compilacion}</dd></div>
      </dl>
      <a class="ficha-abrir" href="#editor?tema=${t.codigo}">Abrir en el editor</a>
      <p class="ficha-nota">El editor todavía no guarda: sirve para ver cómo será escribir aquí.</p>
    </aside>`;
  }

  // ---------------------------------------------------------------- pintar
  /** Ancho de los lomos para que el estante ocupe toda su anchura (entre 3 y 12 px) */
  function ajustarLomos() {
    const lomos = principal && principal.querySelector('.lomos');
    if (!lomos) return;
    const n = lomos.querySelectorAll('.lomo').length;
    const tramos = lomos.querySelectorAll('.tramo').length;
    if (!n) return;
    const libre = lomos.clientWidth - (tramos - 1) * 7 - (n - tramos) * 2;
    lomos.style.setProperty('--ancho', `${Math.max(3, Math.min(12, Math.floor(libre / n)))}px`);
  }

  function pintarContenido() {
    const grupos = agrupar(temasDe().filter(coincide));
    principal.querySelector('.contenido').innerHTML = estante(grupos) + `<div class="lista">${lista(grupos)}</div>`;
    ajustarLomos();
    yaCrecio = true;
    for (const b of principal.querySelectorAll('.filtros button')) {
      const [clave] = Object.keys(b.dataset);
      b.setAttribute('aria-pressed', String(filtro[clave] === b.dataset[clave]));
    }
  }

  function pintarFicha() {
    principal.querySelector('.ficha-sitio').innerHTML = ficha();
    for (const f of principal.querySelectorAll('.fila')) {
      if (f.dataset.codigo === seleccion) f.setAttribute('aria-current', 'true'); else f.removeAttribute('aria-current');
    }
  }

  function pintarEsqueleto() {
    principal.innerHTML = `<section class="temas">
      <header class="cabecera">
        <h1>Temas</h1>
        <input type="search" class="buscar" placeholder="Buscar por código o título" aria-label="Buscar un tema" autocomplete="off" spellcheck="false">
      </header>
      <div class="filtros">
        <div class="segmentos" role="group" aria-label="Ejercicio">${boton('ej', '3', '3.º ejercicio')}${boton('ej', '4', '4.º ejercicio')}</div>
        <div class="segmentos" role="group" aria-label="Parte">${boton('parte', '', 'Las dos partes')}${boton('parte', 'A', 'Parte A')}${boton('parte', 'B', 'Parte B')}</div>
      </div>
      <div class="contenido"><p class="cargando">Leyendo el temario…</p></div>
    </section>
    <div class="ficha-sitio"></div>`;
    principal.querySelector('.buscar').value = filtro.q;
  }

  // ---------------------------------------------------------------- uso
  function abrir(codigo, desdeEstante) {
    if (seleccion === codigo) { cerrar(); return; }   // pulsar otra vez el mismo tema cierra su ficha
    seleccion = codigo;
    pintarFicha();
    if (desdeEstante) {
      const f = principal.querySelector(`.fila[data-codigo="${codigo}"]`);
      if (f) {
        f.scrollIntoView({ block: 'nearest', behavior: matchMedia('(prefers-reduced-motion: reduce)').matches ? 'auto' : 'smooth' });
        f.focus({ preventScroll: true });
      }
    }
  }

  function cerrar() {
    const antes = seleccion;
    seleccion = null;
    pintarFicha();
    const f = antes && principal.querySelector(`.fila[data-codigo="${antes}"]`);
    if (f) f.focus({ preventScroll: true });
  }

  function cambiarFiltro(clave, valor) {
    const p = new URLSearchParams();
    const nuevo = { ...filtro, [clave]: valor };
    p.set('ej', nuevo.ej);
    if (nuevo.parte) p.set('parte', nuevo.parte);
    location.hash = `temas?${p}`;
  }

  const globo = () => document.getElementById('globo');
  function mostrarGlobo(lomo, x, y) {
    const t = datos.temas.find((d) => d.codigo === lomo.dataset.codigo);
    if (!t) return;
    const g = globo();
    const segunda = t.cuerpo != null ? `${t.cuerpo} páginas de cuerpo` : 'Cuerpo sin medir';
    g.innerHTML = `<strong>${t.codigo}</strong> ${esc(t.titulo)}<br><span>${segunda}${t.estado === 'error' ? '; no compila' : !t.estado ? '; sin compilar' : ''}</span>`;
    g.hidden = false;
    const r = g.getBoundingClientRect();
    g.style.left = `${Math.min(x + 14, innerWidth - r.width - 8)}px`;
    g.style.top = `${Math.max(8, y - r.height - 12)}px`;
  }
  const ocultarGlobo = () => { globo().hidden = true; };

  function conectar() {
    principal.addEventListener('click', (e) => {
      const b = e.target.closest('button');
      if (!b || !principal.contains(b)) return;
      if (b.classList.contains('lomo')) { ocultarGlobo(); abrir(b.dataset.codigo, true); }
      else if (b.classList.contains('fila')) abrir(b.dataset.codigo, false);
      else if (b.classList.contains('cerrar')) cerrar();
      else if ('ej' in b.dataset) cambiarFiltro('ej', b.dataset.ej);
      else if ('parte' in b.dataset) cambiarFiltro('parte', b.dataset.parte);
    });
    // doble clic en un lomo o una fila: abre el tema en el editor
    principal.addEventListener('dblclick', (e) => {
      const b = e.target.closest && e.target.closest('.lomo, .fila');
      if (b && b.dataset.codigo) location.hash = `editor?tema=${b.dataset.codigo}`;
    });
    principal.addEventListener('input', (e) => {
      if (!e.target.classList.contains('buscar')) return;
      filtro.q = e.target.value;
      if (datos) pintarContenido();
    });
    principal.addEventListener('pointermove', (e) => {
      const l = e.target.closest && e.target.closest('.lomo');
      if (l && datos) mostrarGlobo(l, e.clientX, e.clientY); else ocultarGlobo();
    });
    principal.addEventListener('pointerleave', ocultarGlobo);
    window.addEventListener('resize', ajustarLomos);
    principal.addEventListener('scroll', ocultarGlobo, { passive: true });
    principal.addEventListener('keydown', (e) => {
      const f = e.target.closest && e.target.closest('.fila');
      if (f && (e.key === 'ArrowDown' || e.key === 'ArrowUp')) {
        const filas = [...principal.querySelectorAll('.fila')];
        const otra = filas[filas.indexOf(f) + (e.key === 'ArrowDown' ? 1 : -1)];
        if (otra) { otra.focus(); otra.scrollIntoView({ block: 'nearest' }); }
        e.preventDefault();
      }
    });
  }

  /** Teclas de la pantalla (las llama app.js): true si la ha usado */
  function tecla(e) {
    if (!principal || !principal.querySelector('.temas')) return false;
    const buscar = principal.querySelector('.buscar');
    if ((e.metaKey && e.key.toLowerCase() === 'f') || (e.key === '/' && document.activeElement !== buscar)) {
      buscar.focus(); buscar.select(); return true;
    }
    if (e.key === 'Escape') {
      if (seleccion) { cerrar(); return true; }
      if (buscar.value) { buscar.value = ''; filtro.q = ''; if (datos) pintarContenido(); return true; }
    }
    return false;
  }

  async function mostrar(destino, params) {
    const ej = params.get('ej') === '4' ? '4' : '3';
    const parte = ['A', 'B'].includes(params.get('parte')) ? params.get('parte') : '';
    const yaEstaba = principal === destino && destino.querySelector('.temas');
    filtro = { ...filtro, ej, parte };
    if (!yaEstaba) {
      if (principal !== destino) { principal = destino; conectar(); }
      pintarEsqueleto();
    }
    if (!datos) {
      cargando = cargando || window.Datos.temario();
      const d = await cargando;
      if (!d) {
        principal.querySelector('.contenido').innerHTML = '<p class="aviso">No encuentro el temario en la carpeta TCEE. Vuelve a ejecutar en VS Code la tarea «Instalar o actualizar la app TCEE».</p>';
        cargando = null;
        return;
      }
      datos = d;
    }
    pintarContenido();
    pintarFicha();
  }

  return { mostrar, tecla, color };
})();
