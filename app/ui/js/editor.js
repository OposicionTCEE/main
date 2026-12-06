// Pantalla del editor (main/APP.md §8): un tema con su texto limpio, las notas al pie en el margen y su LaTeX a mano.
// Fase visual: se puede probar a escribir, pero no se guarda nada (la app solo lee la carpeta TCEE). Lo que se cambia
// vive en memoria mientras la app está abierta, también al pasar de un tema a otro.
'use strict';
window.PantallaEditor = (() => {
  const { esc, NOTAS } = window.LatexHTML;
  const MODOS = [['limpio', 'Limpio'], ['marcas', 'Con marcas'], ['latex', 'LaTeX']];
  const ORDEN_NOTAS = ['magenta', 'red', 'blue', 'orange'];
  const ANCHO_CON_MARGEN = 1000;   // a partir de aquí, las notas al pie van en el margen

  let raiz = null;               // #editor
  let e = null;                  // tema abierto: {codigo, tema, doc, editando, pdf}
  let modo = 'limpio';           // se conserva al cambiar de tema
  const abiertos = new Map();    // codigo → estado (los cambios de prueba no se pierden al ir a otro tema)
  let notasInfo = null;
  let katex = null;
  let aviso = null;              // temporizador del mensaje de la barra
  let titulos = [];              // [{i, top}] para saber en qué apartado se está

  // ------------------------------------------------------------------ carga
  function cargarKatex() {
    if (window.katex) return Promise.resolve(true);
    if (!katex) {
      katex = new Promise((listo) => {
        const css = document.createElement('link');
        css.rel = 'stylesheet';
        css.href = '/datos/main/extension/media/katex/katex.min.css';
        document.head.appendChild(css);
        const js = document.createElement('script');
        js.src = '/datos/main/extension/media/katex/katex.min.js';
        js.onload = () => listo(true);
        js.onerror = () => listo(false);
        document.head.appendChild(js);
      });
    }
    return katex;
  }

  async function cargarNotas() {
    if (notasInfo) return notasInfo;
    const json = await window.Datos.json('main/config/colores.json');
    notasInfo = {};
    for (const c of ORDEN_NOTAS) notasInfo[c] = { ...NOTAS[c] };
    for (const c of (json && json.colores) || []) {
      if (notasInfo[c.color]) notasInfo[c.color].significado = c.significado || notasInfo[c.color].significado;
    }
    return notasInfo;
  }

  async function mostrar(destino, params) {
    const codigo = params.get('tema') || '';
    if (raiz !== destino) { raiz = destino; conectar(); }
    if (e && e.codigo === codigo && raiz.querySelector('.ed-hoja .ed-bloque')) { ajustar(); return; }
    if (e && e.editando != null) terminar();
    if (abiertos.has(codigo)) {
      e = abiertos.get(codigo);
      pintarEsqueleto();
      pintarTodo();
      return;
    }
    e = { codigo, tema: null, doc: null, editando: null, pdf: false };
    pintarEsqueleto();
    const [tema] = await Promise.all([window.Datos.tema(codigo), cargarKatex(), cargarNotas()]);
    if (!e || e.codigo !== codigo) return;   // mientras tanto se abrió otro
    if (!tema) {
      raiz.querySelector('.ed-hoja').innerHTML = `<p class="ed-aviso">No encuentro el tema ${esc(codigo)} en la carpeta TCEE.</p>`;
      return;
    }
    e.tema = tema;
    e.doc = new window.LatexHTML.Documento(tema.texto, { base: `/datos/${window.Datos.ruta(tema.ruta)}`, notas: notasInfo }).render();
    abiertos.set(codigo, e);
    pintarTodo();
  }

  // ------------------------------------------------------------------ pintar
  function pintarEsqueleto() {
    const volver = (window.App && window.App.temas) || '#temas';
    raiz.innerHTML = `<div class="ed">
      <nav class="ed-lado" aria-label="Índice del tema">
        <a class="ed-volver" href="${esc(volver)}"><svg viewBox="0 0 16 16" width="12" height="12" aria-hidden="true"><path d="M10 3.5L5.5 8l4.5 4.5" fill="none" stroke="currentColor" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round"/></svg>Temas</a>
        <div class="ed-cabeza"><p class="ed-codigo">Tema ${esc(e.codigo)}</p></div>
        <ol class="ed-arbol"></ol>
        <section class="ed-leyenda" aria-label="Notas de color"></section>
      </nav>
      <section class="ed-zona">
        <header class="ed-barra">
          <div class="segmentos ed-modos" role="radiogroup" aria-label="Cuánto LaTeX se ve">${MODOS.map(([v, t], k) =>
    `<button type="button" role="radio" data-modo="${v}" aria-checked="${v === modo}" title="⌘${k + 1}">${t}</button>`).join('')}</div>
          <p class="ed-estado" aria-live="polite"></p>
          <div class="ed-acciones">
            <button type="button" class="ed-boton" data-accion="pdf" aria-pressed="${e.pdf}" title="⌥⌘E">PDF</button>
            <button type="button" class="ed-boton" data-accion="compilar" aria-disabled="true">Compilar</button>
            <button type="button" class="ed-boton" data-accion="claude" aria-disabled="true">Claude</button>
          </div>
        </header>
        <div class="ed-cuerpo${e.pdf ? ' con-pdf' : ''}">
          <div class="ed-scroll"><article class="ed-hoja modo-${modo}"><p class="ed-cargando">Abriendo el tema…</p></article></div>
          <aside class="ed-pdf" aria-label="PDF del tema"${e.pdf ? '' : ' hidden'}></aside>
        </div>
      </section>
    </div>`;
    const scroll = raiz.querySelector('.ed-scroll');
    scroll.addEventListener('scroll', alDesplazar, { passive: true });
    if (window.ResizeObserver) new ResizeObserver(ajustar).observe(scroll);
  }

  function pintarTodo() {
    pintarCabeza();
    pintarIndice();
    pintarLeyenda();
    pintarHoja(false);
    pintarEstado();
    if (e.pdf) pintarPdf();
  }

  function pintarCabeza() {
    const t = e.tema;
    const compila = t.estado === 'ok' ? 'Compila sin errores' : t.estado === 'error' ? 'No compila' : 'Sin compilar todavía';
    raiz.querySelector('.ed-cabeza').innerHTML = `<p class="ed-codigo">Tema ${esc(t.codigo)}</p>
      <h1 class="ed-titulo">${esc(t.titulo)}</h1>
      <p class="ed-meta">${t.cuerpo != null ? `${t.cuerpo} páginas de cuerpo` : 'Cuerpo sin medir'}</p>
      <p class="ed-meta${t.estado === 'error' ? ' ed-mal' : ''}">${compila}</p>`;
  }

  function pintarIndice() {
    const item = (n) => `<li><button type="button" class="ed-ir${n.vacio ? ' ed-ir-vacio' : ''}${n.nivel >= 4 ? ' ed-ir-menor' : ''}" data-i="${n.i}" style="--nivel:${n.nivel}" title="${esc(n.titulo)}">`
      + `${n.numero ? `<span class="ed-ir-num">${esc(n.anexo ? `Anexo ${n.numero}` : n.numero)}</span>` : ''}<span class="ed-ir-texto">${esc(n.titulo)}</span>`
      + `${n.vacio ? '<span class="ed-ir-hueco" title="Sin contenido todavía"></span>' : ''}</button>${n.hijos.length ? `<ol>${n.hijos.map(item).join('')}</ol>` : ''}</li>`;
    raiz.querySelector('.ed-arbol').innerHTML = e.doc.indice.map(item).join('');
  }

  function pintarLeyenda() {
    const filas = ORDEN_NOTAS.map((c) => {
      const n = e.doc.notas[c] || 0;
      const info = notasInfo[c];
      return `<button type="button" class="ed-ley" data-nota="${c}"${n ? '' : ' disabled'} title="${esc(info.significado)}">`
        + `<span class="ed-ley-punto" aria-hidden="true"></span><span class="ed-ley-nombre">${esc(info.nombre)}</span><span class="ed-ley-n">${n}</span></button>`;
    }).join('');
    const pie = e.doc.totales.notasPie;
    raiz.querySelector('.ed-leyenda').innerHTML = `<h2 class="ed-ley-titulo">Notas de color</h2>${filas}`
      + `<p class="ed-ley-ayuda">Pulsa una para ir a la siguiente.${pie ? ` El tema tiene ${pie} ${pie === 1 ? 'nota' : 'notas'} al pie.` : ''}</p>`;
  }

  function bloqueHTML(b, i) {
    const cambiado = e.doc.cambiado(i) ? ' ed-cambiado' : '';
    if (modo === 'latex') {
      if (!b.src.trim()) return '';
      return `<div class="ed-bloque ed-b-latex${cambiado}" data-i="${i}" data-tipo="${b.tipo}"><pre class="ed-src">${e.doc.latex(i)}</pre></div>`;
    }
    if (!b.html) return '';
    const soloMarca = /^<div class="ed-(mk-solo|salto)"/.test(b.html) ? ' ed-b-marca' : '';
    const hueco = b.vacio ? '<p class="ed-sin-contenido">Sin contenido todavía</p>' : '';
    return `<div class="ed-bloque${soloMarca}${cambiado}" data-i="${i}" data-tipo="${b.tipo}">${b.html}${hueco}</div>`;
  }

  function pintarHoja(conservar) {
    const scroll = raiz.querySelector('.ed-scroll');
    const hoja = raiz.querySelector('.ed-hoja');
    const ancla = conservar ? anclaActual() : null;
    hoja.className = `ed-hoja modo-${modo}`;
    const t = e.tema;
    let html = `<header class="ed-portada"><p class="ed-portada-codigo">Tema ${esc(t.codigo)}</p><h1 class="ed-portada-titulo">${esc(t.titulo)}</h1>`
      + `${t.subtitulo ? `<p class="ed-portada-sub">${esc(t.subtitulo)}</p>` : ''}</header>`;
    if (modo === 'latex') {
      const lineas = e.doc.preambulo.split('\n').length;
      html += `<div class="ed-preambulo"><button type="button" class="ed-preambulo-boton" aria-expanded="false">Preámbulo, ${lineas} líneas</button><pre class="ed-src ed-preambulo-src" hidden></pre></div>`;
    }
    html += e.doc.bloques.map(bloqueHTML).join('');
    hoja.innerHTML = html;
    ajustar();
    if (ancla) restaurar(ancla); else if (!conservar) scroll.scrollTop = 0;
    alDesplazar();
  }

  function pintarEstado() {
    const p = raiz.querySelector('.ed-estado');
    if (!p || aviso) return;
    const n = e.doc ? e.doc.cambiados() : 0;
    p.innerHTML = n ? `<span class="ed-estado-punto" aria-hidden="true"></span>${n} ${n === 1 ? 'cambio' : 'cambios'} de prueba, sin guardar <button type="button" class="ed-deshacer">Deshacer</button>` : '';
  }

  function avisar(texto) {
    const p = raiz.querySelector('.ed-estado');
    if (!p) return;
    clearTimeout(aviso);
    p.textContent = texto;
    aviso = setTimeout(() => { aviso = null; pintarEstado(); }, 4200);
  }

  function pintarPdf() {
    const panel = raiz.querySelector('.ed-pdf');
    if (panel.firstChild) return;
    panel.innerHTML = e.tema.pdf
      ? `<iframe class="ed-pdf-marco" src="${esc(e.tema.pdf)}" title="PDF compilado del tema ${esc(e.codigo)}"></iframe>`
      : '<p class="ed-pdf-falta">Este tema aún no tiene PDF. Compílalo en VS Code y vuelve a abrirlo aquí.</p>';
  }

  // ------------------------------------------------------------------ posición y medidas
  function ajustar() {
    const scroll = raiz && raiz.querySelector('.ed-scroll');
    const hoja = raiz && raiz.querySelector('.ed-hoja');
    if (!scroll || !hoja) return;
    hoja.classList.toggle('con-margen', scroll.clientWidth >= ANCHO_CON_MARGEN && modo !== 'latex');
    titulos = [];
    if (!e || !e.doc) return;
    const recorrer = (n) => {
      const el = hoja.querySelector(`.ed-bloque[data-i="${n.i}"]`);
      if (el) titulos.push({ i: n.i, top: el.offsetTop });
      n.hijos.forEach(recorrer);
    };
    e.doc.indice.forEach(recorrer);
    titulos.sort((a, b) => a.top - b.top);
  }

  let pendiente = false;
  function alDesplazar() {
    if (pendiente) return;
    pendiente = true;
    requestAnimationFrame(() => {
      pendiente = false;
      const scroll = raiz && raiz.querySelector('.ed-scroll');
      if (!scroll || !titulos.length) return;
      const y = scroll.scrollTop + 90;
      let actual = null;
      for (const t of titulos) { if (t.top <= y) actual = t.i; else break; }
      for (const b of raiz.querySelectorAll('.ed-ir')) {
        if (Number(b.dataset.i) === actual) {
          if (b.getAttribute('aria-current') !== 'true') {
            b.setAttribute('aria-current', 'true');
            const lado = raiz.querySelector('.ed-lado');
            const r = b.getBoundingClientRect();
            const rl = lado.getBoundingClientRect();
            if (r.top < rl.top + 120 || r.bottom > rl.bottom - 140) b.scrollIntoView({ block: 'center' });
          }
        } else b.removeAttribute('aria-current');
      }
    });
  }

  function anclaActual() {
    const scroll = raiz.querySelector('.ed-scroll');
    for (const el of raiz.querySelectorAll('.ed-hoja .ed-bloque')) {
      if (el.offsetTop + el.offsetHeight > scroll.scrollTop) return { i: Number(el.dataset.i), delta: el.offsetTop - scroll.scrollTop };
    }
    return null;
  }

  function restaurar(ancla) {
    const scroll = raiz.querySelector('.ed-scroll');
    let el = null;
    for (let i = ancla.i; i >= 0 && !el; i--) el = raiz.querySelector(`.ed-hoja .ed-bloque[data-i="${i}"]`);
    if (el) scroll.scrollTop = el.offsetTop - ancla.delta;
  }

  function irA(i) {
    if (e.editando != null) terminar();
    const el = raiz.querySelector(`.ed-hoja .ed-bloque[data-i="${i}"]`);
    if (!el) return;
    raiz.querySelector('.ed-scroll').scrollTop = el.offsetTop - 24;
    destellar(el);
  }

  function destellar(el) {
    el.classList.remove('ed-destello');
    void el.offsetWidth;
    el.classList.add('ed-destello');
  }

  function siguienteNota(color) {
    const scroll = raiz.querySelector('.ed-scroll');
    const notas = [...raiz.querySelectorAll(`.ed-hoja .ed-nota[data-nota="${color}"], .ed-hoja .r-nota[data-nota="${color}"]`)];
    if (!notas.length) return;
    const base = scroll.getBoundingClientRect().top;
    const y = scroll.scrollTop;
    const pos = (n) => n.getBoundingClientRect().top - base + y;
    const sig = notas.find((n) => pos(n) > y + scroll.clientHeight * 0.35 + 4) || notas[0];
    scroll.scrollTop = pos(sig) - scroll.clientHeight * 0.35;
    destellar(sig);
  }

  function abrirNota(llamada) {
    const hoja = raiz.querySelector('.ed-hoja');
    const nota = llamada.parentElement.querySelector(`.ed-margen[data-n="${llamada.dataset.n}"]`);
    if (!nota) return;
    if (hoja.classList.contains('con-margen')) destellar(nota);
    else nota.classList.toggle('ed-margen-abierta');
  }

  // ------------------------------------------------------------------ modos y acciones
  function cambiarModo(m) {
    if (m === modo) return;
    if (e && e.editando != null) terminar();
    modo = m;
    for (const b of raiz.querySelectorAll('[data-modo]')) b.setAttribute('aria-checked', String(b.dataset.modo === modo));
    if (e && e.doc) pintarHoja(true);
  }

  function alternarPdf() {
    e.pdf = !e.pdf;
    raiz.querySelector('[data-accion="pdf"]').setAttribute('aria-pressed', String(e.pdf));
    raiz.querySelector('.ed-cuerpo').classList.toggle('con-pdf', e.pdf);
    const panel = raiz.querySelector('.ed-pdf');
    panel.hidden = !e.pdf;
    const ancla = anclaActual();
    if (e.pdf) pintarPdf();
    ajustar();
    if (ancla) restaurar(ancla);
  }

  function accion(nombre) {
    if (!e || !e.doc) return;
    if (nombre === 'pdf') alternarPdf();
    else if (nombre === 'compilar') avisar('Compilar llegará cuando el editor pueda guardar. De momento, compila en VS Code.');
    else if (nombre === 'claude') avisar('Encargarle las notas a Claude desde aquí llegará más adelante. De momento, en VS Code.');
  }

  function alternarPreambulo(boton) {
    const pre = boton.parentElement.querySelector('.ed-preambulo-src');
    const abrir = pre.hidden;
    if (abrir && !pre.firstChild) pre.innerHTML = window.LatexHTML.resaltar(e.doc.preambulo.replace(/\s+$/, ''), false);
    pre.hidden = !abrir;
    boton.setAttribute('aria-expanded', String(abrir));
  }

  // ------------------------------------------------------------------ edición (en memoria)
  const NOMBRE_BLOQUE = { titulo: 'título', parrafo: 'párrafo', entorno: 'bloque', orden: 'bloque', formula: 'bloque', suelta: 'bloque', comentario: 'bloque' };

  function editar(i) {
    if (!e || !e.doc) return;
    if (e.editando === i) return;
    if (e.editando != null) terminar();
    const b = e.doc.bloques[i];
    const nodo = raiz.querySelector(`.ed-hoja .ed-bloque[data-i="${i}"]`);
    if (!b || !nodo) return;
    e.editando = i;
    nodo.classList.add('ed-editando');
    nodo.innerHTML = `<div class="ed-edicion">
      <div class="ed-edicion-barra"><span class="ed-edicion-titulo">LaTeX de este ${NOMBRE_BLOQUE[b.tipo] || 'bloque'}</span>
        <span class="ed-atajo"><kbd>⌘B</kbd> negrita</span><span class="ed-atajo"><kbd>⌘I</kbd> cursiva</span>
        <button type="button" class="ed-listo" title="Esc">Listo</button></div>
      <div class="ed-fuente"><pre class="ed-fuente-color" aria-hidden="true"></pre><textarea class="ed-fuente-texto" spellcheck="false" autocapitalize="off" autocomplete="off" aria-label="LaTeX del bloque"></textarea></div>
      <p class="ed-edicion-nota">Esta versión todavía no guarda: lo que cambies aquí se pierde al cerrar la app.</p>
    </div>`;
    const ta = nodo.querySelector('textarea');
    ta.value = b.src.replace(/\s+$/, '');
    colorear(ta);
    ta.addEventListener('input', () => colorear(ta));
    ta.addEventListener('keydown', teclaFuente);
    ta.focus({ preventScroll: true });
    ta.setSelectionRange(0, 0);
    const scroll = raiz.querySelector('.ed-scroll');
    const r = nodo.getBoundingClientRect();
    const rs = scroll.getBoundingClientRect();
    if (r.top < rs.top + 8 || r.top > rs.bottom - 120) scroll.scrollTop += r.top - rs.top - 80;
  }

  function colorear(ta) {
    ta.previousElementSibling.innerHTML = `${window.LatexHTML.resaltar(ta.value, false)}\n`;
  }

  function terminar() {
    const i = e && e.editando;
    if (i == null) return;
    e.editando = null;
    const nodo = raiz.querySelector(`.ed-hoja .ed-bloque[data-i="${i}"]`);
    const ta = nodo && nodo.querySelector('textarea');
    const b = e.doc.bloques[i];
    if (ta && b) {
      const cola = /\s*$/.exec(b.src)[0];
      const nuevo = ta.value + cola;
      if (nuevo !== b.src) {
        e.doc.cambiar(i, nuevo);
        e.doc.render();
        pintarIndice();
        pintarLeyenda();
        pintarHoja(true);
        pintarEstado();
        const el = raiz.querySelector(`.ed-hoja .ed-bloque[data-i="${i}"]`);
        if (el) destellar(el);
        return;
      }
    }
    if (nodo && b) {
      const div = document.createElement('div');
      div.innerHTML = bloqueHTML(b, i);
      nodo.replaceWith(div.firstElementChild || div);
      ajustar();
    }
  }

  function insertar(ta, texto, iniSel, finSel) {
    ta.focus();
    if (!document.execCommand || !document.execCommand('insertText', false, texto)) {
      ta.setRangeText(texto, ta.selectionStart, ta.selectionEnd, 'end');
    }
    if (iniSel != null) ta.setSelectionRange(iniSel, finSel);
    colorear(ta);
  }

  /** ⌘B y ⌘I: rodean lo seleccionado con \textbf{…} o \textit{…}, o lo quitan si ya estaba */
  function envolver(ta, orden) {
    const a = `\\${orden}{`;
    const v = ta.value;
    const i = ta.selectionStart;
    const f = ta.selectionEnd;
    if (v.slice(i - a.length, i) === a && v[f] === '}') {
      ta.setSelectionRange(i - a.length, f + 1);
      insertar(ta, v.slice(i, f), i - a.length, f - a.length);
      return;
    }
    insertar(ta, a + v.slice(i, f) + '}', i + a.length, f + a.length);
  }

  function teclaFuente(ev) {
    const ta = ev.currentTarget;
    if (ev.key === 'Escape' || (ev.key === 'Enter' && ev.metaKey)) { ev.preventDefault(); ev.stopPropagation(); terminar(); return; }
    if (ev.metaKey && !ev.altKey && !ev.shiftKey && (ev.key === 'b' || ev.key === 'B')) { ev.preventDefault(); ev.stopPropagation(); envolver(ta, 'textbf'); return; }
    if (ev.metaKey && !ev.altKey && !ev.shiftKey && (ev.key === 'i' || ev.key === 'I')) { ev.preventDefault(); ev.stopPropagation(); envolver(ta, 'textit'); }
  }

  function deshacerTodo() {
    if (e.editando != null) { e.editando = null; }
    e.doc.deshacerTodo();
    e.doc.originales = new Set(e.doc.bloques.map((b) => b.src));
    e.doc.render();
    pintarIndice();
    pintarLeyenda();
    pintarHoja(true);
    clearTimeout(aviso);
    aviso = null;
    pintarEstado();
  }

  // ------------------------------------------------------------------ eventos
  function conectar() {
    raiz.addEventListener('click', (ev) => {
      const t = ev.target;
      if (!t.closest || !e) return;
      const m = t.closest('[data-modo]');
      if (m) { cambiarModo(m.dataset.modo); return; }
      const a = t.closest('[data-accion]');
      if (a) { accion(a.dataset.accion); return; }
      const ir = t.closest('.ed-ir');
      if (ir) { irA(Number(ir.dataset.i)); return; }
      const ley = t.closest('.ed-ley');
      if (ley) { siguienteNota(ley.dataset.nota); return; }
      if (t.closest('.ed-deshacer')) { deshacerTodo(); return; }
      const res = t.closest('.r-resumen');
      if (res) { const p = res.closest('.r-pliegue'); p.dataset.abierto = p.dataset.abierto === '1' ? '0' : '1'; return; }
      const llamada = t.closest('.ed-llamada');
      if (llamada) { abrirNota(llamada); return; }
      if (t.closest('.ed-listo')) { terminar(); return; }
      const pre = t.closest('.ed-preambulo-boton');
      if (pre) { alternarPreambulo(pre); return; }
      if (t.closest('a')) return;   // remisiones y enlaces: que naveguen
      if (t.closest('.ed-edicion')) return;
      const bloque = t.closest('.ed-hoja .ed-bloque');
      if (bloque) {
        if (String(window.getSelection ? window.getSelection() : '').length > 0) return;   // al seleccionar texto no se abre el LaTeX
        editar(Number(bloque.dataset.i));
        return;
      }
      if (e.editando != null && t.closest('.ed-scroll')) terminar();
    });
    raiz.addEventListener('keydown', (ev) => {
      const l = ev.target.closest && ev.target.closest('.ed-llamada');
      if (l && (ev.key === 'Enter' || ev.key === ' ')) { ev.preventDefault(); abrirNota(l); }
    });
    // imágenes: si no está con esa extensión se prueba la siguiente; si no hay ninguna, se dice
    raiz.addEventListener('error', (ev) => {
      const img = ev.target;
      if (!img || img.tagName !== 'IMG' || !img.classList.contains('ed-img')) return;
      const intentos = (img.dataset.intentos || '').split('|').filter(Boolean);
      if (intentos.length) { img.dataset.intentos = intentos.slice(1).join('|'); img.src = intentos[0]; return; }
      const falta = document.createElement('div');
      falta.className = 'ed-img-falta';
      const pdf = /\.pdf$/i.test(img.dataset.nombre || '');
      falta.textContent = pdf ? `Figura en PDF (${img.dataset.nombre}): se ve en el PDF del tema.` : `No encuentro la imagen ${img.dataset.nombre} en la carpeta Img del tema.`;
      img.replaceWith(falta);
    }, true);
  }

  /** Teclas de la pantalla (las llama app.js): true si la ha usado */
  function tecla(ev) {
    if (!e || !raiz || !document.body.classList.contains('en-editor')) return false;
    if (ev.metaKey && !ev.altKey && !ev.shiftKey && ['1', '2', '3'].includes(ev.key)) { cambiarModo(MODOS[Number(ev.key) - 1][0]); return true; }
    if (ev.metaKey && ev.altKey && ev.code === 'KeyE') { if (e.doc) alternarPdf(); return true; }
    if (ev.key === 'Escape' && e.editando != null) { terminar(); return true; }
    return false;
  }

  return { mostrar, tecla };
})();
