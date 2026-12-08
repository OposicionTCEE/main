// Pantalla del editor (main/APP.md §8): una pestaña por tema abierto y, en cada una, el tema en «Limpio» (el texto, con las
// notas al pie en el margen) o en «LaTeX» (el main.tex entero, editable de corrido como en VS Code: latexcm.js).
// Fase visual: se puede probar a escribir, pero no se guarda nada (la app solo lee la carpeta TCEE). Lo cambiado vive en memoria
// mientras la app está abierta, también si se cierra la pestaña del tema y se vuelve a abrir.
// Junto a «Limpio · LaTeX», el historial del tema (historial.js, ⌘Y). Sus ajustes (modo y PDF al abrir), en Ajustes › Editor.
'use strict';
window.PantallaEditor = (() => {
  const { esc, NOTAS } = window.LatexHTML;
  const MODOS = [['limpio', 'Limpio'], ['latex', 'LaTeX']];
  const ORDEN_NOTAS = ['magenta', 'red', 'orange'];
  const ANCHO_CON_MARGEN = 1000;   // «Limpio»: a partir de aquí, las notas al pie van en el margen
  const ESPERA = 260;              // «LaTeX»: ms sin escribir antes de rehacer el índice y los recuentos
  const CODIGO = /^[34]\.[AB]\.\d+$/;

  let raiz = null;                 // #editor
  let barra = null;                // buscador y nota nueva (barra.js)
  let pestanas = [];               // códigos de los temas abiertos, en orden
  let activa = null;               // el que está a la vista
  const estados = new Map();       // código → estado del tema; sigue aquí al cerrar su pestaña (los cambios de prueba no se pierden)
  const guardado = () => (window.App && window.App.guardado) || { leer: (k, d) => d, poner() {} };
  /** El atajo de ahora de una orden (comandos.js), para los títulos y textos: «⌘P», o '' si no tiene */
  const teclaDe = (id) => (window.Comandos ? window.Comandos.tecla(id) : '');
  const conTecla = (texto, id) => { const k = teclaDe(id); return k ? `${texto} (${k})` : texto; };
  // con qué modo se abren los temas nuevos (Ajustes › Editor): uno fijo o el último elegido (recordado entre aperturas)
  const ajusteModo = () => { const v = guardado().leer('editorModo', 'ultimo'); return v === 'limpio' || v === 'latex' ? v : 'ultimo'; };
  let modoPreferido = ajusteModo() === 'ultimo' ? (guardado().leer('editorUltimoModo', 'limpio') === 'latex' ? 'latex' : 'limpio') : ajusteModo();
  let notasInfo = null;
  let katex = null;
  let codemirror = null;

  // ------------------------------------------------------------------ carga
  function cargarScript(src) {
    return new Promise((listo) => {
      const s = document.createElement('script');
      s.src = src;
      s.onload = () => listo(true);
      s.onerror = () => listo(false);
      document.head.appendChild(s);
    });
  }

  function cargarKatex() {
    if (window.katex) return Promise.resolve(true);
    if (!katex) {
      const css = document.createElement('link');
      css.rel = 'stylesheet';
      css.href = '/datos/main/extension/media/katex/katex.min.css';
      document.head.appendChild(css);
      katex = cargarScript('/datos/main/extension/media/katex/katex.min.js');
    }
    return katex;
  }

  /** CodeMirror (lib/codemirror, 330 KB) solo se carga la primera vez que se pasa a «LaTeX» */
  function cargarCodeMirror() {
    if (window.CM) return Promise.resolve(true);
    if (!codemirror) codemirror = cargarScript('lib/codemirror/codemirror.js');
    return codemirror;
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

  function estado(codigo) {
    let e = estados.get(codigo);
    if (!e) {
      e = { codigo, tema: null, datos: null, doc: null, original: null, modo: ajusteModo() === 'ultimo' ? modoPreferido : ajusteModo(),
        pdf: !!guardado().leer('editorPdf', false), editando: null, pagina: null,
        cm: null, reloj: null, abriendo: null, sucio: false, hojaVieja: false, hojaPintada: false, titulos: [], titulosI: [],
        firmaIndice: '', firmaLeyenda: '', aviso: null };
      estados.set(codigo, e);
    }
    return e;
  }

  function pedirDatos(e) {
    if (!e.datos) {
      e.datos = window.Datos.tema(e.codigo).then((t) => {
        e.tema = t;
        if (pestanas.includes(e.codigo)) pintarPestanas();
        return t;
      });
    }
    return e.datos;
  }

  // ------------------------------------------------------------------ pestañas
  function mostrar(destino, params) {
    if (raiz !== destino) { raiz = destino; montar(); }
    const codigo = params.get('tema') || '';
    if (!pestanas.length) {
      for (const c of (params.get('pestanas') || '').split(',')) if (CODIGO.test(c) && !pestanas.includes(c)) pestanas.push(c);
    }
    if (codigo && !pestanas.includes(codigo)) pestanas.push(codigo);
    if (!pestanas.length) { vacio(); return; }
    activar(pestanas.includes(codigo) ? codigo : pestanas.includes(activa) ? activa : pestanas[0]);
    for (const c of pestanas) pedirDatos(estado(c));   // los títulos de las pestañas recuperadas
  }

  /** Sin temas abiertos: el editor sigue en su sección (es una del menú), con el buscador y la nota a mano */
  function vacio() {
    activa = null;
    pintarPestanas();
    raiz.querySelector('.ed-vacio').hidden = false;
    if (location.hash !== '#editor') history.replaceState(null, '', '#editor');
  }

  function activar(codigo) {
    const previa = activa && estados.get(activa);
    if (previa && previa.codigo !== codigo) { soltar(previa); window.HistorialTema.soltar(previa.pagina); }
    activa = codigo;
    raiz.querySelector('.ed-vacio').hidden = true;
    const e = estado(codigo);
    if (!e.pagina) {
      construir(e);
      if (e.doc) presentar(e); else abrir(e);
    }
    for (const p of raiz.querySelectorAll('.ed-paginas > .ed')) p.classList.toggle('activa', p === e.pagina);
    pintarPestanas();
    escribirDireccion();
    if (e.cm) e.cm.ajustar();
    ajustar(e);
    return e;
  }

  /** Al dejar un tema a la vista de otro: lo que se estaba escribiendo queda hecho */
  function soltar(e) {
    if (e.editando != null) terminar(e);
    sincronizarYa(e);
  }

  function cerrar(codigo) {
    const k = pestanas.indexOf(codigo);
    if (k < 0) return;
    const e = estados.get(codigo);
    if (e) {
      soltar(e);
      if (window.AgenteTema) window.AgenteTema.soltar(codigo);   // el agente sigue; solo se olvida su panel
      clearTimeout(e.aviso);
      e.aviso = null;
      if (e.cm) { e.cm.destruir(); e.cm = null; }
      if (e.obs) { e.obs.disconnect(); e.obs = null; }
      if (e.pagina) { window.HistorialTema.cerrarTodo(e.pagina); e.pagina.remove(); e.pagina = null; }
      e.hojaPintada = false;
      e.firmaIndice = '';
      e.firmaLeyenda = '';
    }
    pestanas.splice(k, 1);
    if (!pestanas.length) { vacio(); return; }
    if (codigo === activa) activar(pestanas[Math.min(k, pestanas.length - 1)]);
    else { pintarPestanas(); escribirDireccion(); }
  }

  function saltar(d) {
    if (pestanas.length < 2) return;
    const k = pestanas.indexOf(activa);
    const e = activar(pestanas[(k + d + pestanas.length) % pestanas.length]);
    if (e.modo === 'latex' && e.cm) e.cm.enfocar();
  }

  /** La dirección guarda las pestañas, para que ⌘R vuelva a abrirlas */
  function escribirDireccion() {
    if (!activa) return;
    const h = `#editor?tema=${activa}${pestanas.length > 1 ? `&pestanas=${pestanas.join(',')}` : ''}`;
    if (location.hash !== h) history.replaceState(null, '', h);
  }

  function pintarPestanas() {
    if (!raiz) return;
    const tira = raiz.querySelector('.ed-tiras');
    tira.innerHTML = pestanas.map((c) => {
      const e = estados.get(c);
      const t = e && e.tema;
      const si = c === activa;
      const sucia = !!(e && e.sucio);
      return `<div class="ed-pestana${si ? ' activa' : ''}${sucia ? ' sucia' : ''}" role="tab" tabindex="${si ? 0 : -1}" aria-selected="${si}" data-codigo="${esc(c)}" title="${esc(titlePestana(c, t, sucia))}">`
        + `<span class="ed-p-codigo">${esc(c)}</span>${t ? `<span class="ed-p-titulo">${esc(t.titulo)}</span>` : ''}`
        + `<button type="button" class="ed-p-cerrar" tabindex="-1" aria-label="Cerrar el tema ${esc(c)}" title="${esc(conTecla('Cerrar', 'editor.cerrarTema'))}">`
        + '<svg viewBox="0 0 12 12" width="10" height="10" aria-hidden="true"><path d="M3 3l6 6M9 3L3 9" stroke="currentColor" stroke-width="1.4" stroke-linecap="round"/></svg></button></div>';
    }).join('');
    const a = tira.querySelector('.ed-pestana.activa');
    if (a) {
      const ra = a.getBoundingClientRect();
      const rt = tira.getBoundingClientRect();
      if (ra.left < rt.left) tira.scrollLeft += ra.left - rt.left - 16;
      else if (ra.right > rt.right) tira.scrollLeft += ra.right - rt.right + 16;
    }
  }

  function titlePestana(c, t, sucia) {
    return `${t ? `Tema ${c}. ${t.titulo}` : `Tema ${c}`}${sucia ? '\nCon cambios de prueba sin guardar' : ''}`;
  }

  function marcarSucio(e) {
    const s = contarCambios(e) > 0;
    if (s === e.sucio) return;
    e.sucio = s;
    const p = raiz && raiz.querySelector(`.ed-pestana[data-codigo="${e.codigo}"]`);
    if (p) { p.classList.toggle('sucia', s); p.title = titlePestana(e.codigo, e.tema, s); }
  }

  // ------------------------------------------------------------------ un tema
  function construir(e) {
    const p = document.createElement('div');
    p.className = 'ed';
    p.dataset.codigo = e.codigo;
    p.setAttribute('role', 'tabpanel');
    p.setAttribute('aria-label', `Tema ${e.codigo}`);
    p.innerHTML = `<nav class="ed-lado" aria-label="Índice del tema">
        <div class="ed-lado-scroll">
          <div class="ed-cabeza"><p class="ed-codigo">Tema ${esc(e.codigo)}</p></div>
          <ol class="ed-arbol"></ol>
        </div>
        <section class="ed-leyenda" aria-label="Notas de color"></section>
      </nav>
      <section class="ed-zona">
        <header class="ed-barra">
          <div class="segmentos ed-modos" role="radiogroup" aria-label="Cómo se ve el tema">${MODOS.map(([v, t], k) =>
    `<button type="button" role="radio" data-modo="${v}" aria-checked="${v === e.modo}" title="${esc(teclaDe(`editor.${v}`))}">${t}</button>`).join('')}</div>
          ${window.HistorialTema.boton()}
          <p class="ed-estado" aria-live="polite"></p>
          <div class="ed-acciones">
            <button type="button" class="ed-boton" data-accion="pdf" aria-pressed="${e.pdf}" title="${esc(conTecla('PDF al lado', 'editor.pdf'))}">PDF</button>
            <button type="button" class="ed-boton" data-accion="mesa" title="${esc(conTecla('Abrir el PDF en la Mesa', 'editor.mesa'))}">Mesa</button>
            <button type="button" class="ed-boton" data-accion="compilar" aria-disabled="true">Compilar</button>
            <button type="button" class="ed-boton" data-accion="agente" aria-pressed="false" title="El agente de este tema (de prueba)">Agente</button>
          </div>
        </header>
        <div class="ed-cuerpo${e.pdf ? ' con-pdf' : ''}${e.modo === 'latex' ? ' modo-latex' : ''}">
          <div class="ed-scroll"><article class="ed-hoja"><p class="ed-cargando">Abriendo el tema…</p></article></div>
          <div class="ed-cm"><p class="ed-cargando">Abriendo el tema…</p></div>
          <aside class="ed-pdf" aria-label="PDF del tema"${e.pdf ? '' : ' hidden'}></aside>
        </div>
      </section>`;
    raiz.querySelector('.ed-paginas').appendChild(p);
    e.pagina = p;
    const scroll = p.querySelector('.ed-scroll');
    scroll.addEventListener('scroll', () => alDesplazar(e), { passive: true });
    if (window.ResizeObserver) { e.obs = new ResizeObserver(() => ajustar(e)); e.obs.observe(scroll); }
  }

  function abrir(e) {
    if (e.abriendo) return e.abriendo;
    e.abriendo = (async () => {
      const [tema] = await Promise.all([pedirDatos(e), cargarKatex(), cargarNotas()]);
      e.abriendo = null;
      if (!e.pagina) return;   // se cerró mientras tanto
      if (!tema) {
        const aviso = `<p class="ed-aviso">No encuentro el tema ${esc(e.codigo)} en la carpeta TCEE.</p>`;
        e.pagina.querySelector('.ed-hoja').innerHTML = aviso;
        e.pagina.querySelector('.ed-cm').innerHTML = aviso;
        return;
      }
      if (!e.doc) crearDoc(e, tema);
      presentar(e);
    })();
    return e.abriendo;
  }

  function crearDoc(e, tema) {
    e.doc = new window.LatexHTML.Documento(tema.texto, { base: `/datos/${window.Datos.ruta(tema.ruta)}`, notas: notasInfo }).render();
    e.original = { antes: e.doc.antes, final: e.doc.cola + e.doc.despues };
  }

  /** Abre un tema en su pestaña (la crea si no está). opciones.modificaciones: llevar a «Modificaciones a realizar» */
  function abrirTema(codigo, opciones) {
    if (!pestanas.includes(codigo)) pestanas.push(codigo);
    const e = activar(codigo);
    pedirDatos(e);
    if (opciones && opciones.modificaciones && e.doc) requestAnimationFrame(() => irAModificaciones(e));
  }

  function irAModificaciones(e) {
    const k = e.doc.bloques.findIndex((b) => /^\s*\\modificaciones\s*\{/.test(b.src.replace(/^(\s*%[^\n]*\n)*/, '')));
    if (k >= 0) irA(e, k);
  }

  /** Nota nueva (barra.js): al final de \modificaciones{…} del tema, como «Nueva nota» del panel. En memoria: cambio de prueba */
  async function anadirNota(codigo, texto, origen) {
    const I = await window.Modulos.cargar('main/extension/inferencia.js');
    const e = estado(codigo);
    const [tema] = await Promise.all([pedirDatos(e), cargarKatex(), cargarNotas()]);
    if (!tema) return { ok: false, aviso: `No encuentro el tema ${codigo} en la carpeta TCEE.` };
    if (!e.doc) crearDoc(e, tema);
    sincronizarYa(e);   // lo escrito en «LaTeX» pasa al documento, que es el que manda (también tras cambios en «Limpio»)
    const actual = e.doc.texto();
    const ins = I.insercion(actual, I.lineaNota(texto, origen));
    const nuevo = actual.slice(0, ins.desde) + ins.insertar + actual.slice(ins.hasta);
    e.doc.cargar(nuevo);
    if (e.cm) e.cm.ponerTexto(nuevo);
    e.doc.render();
    e.hojaVieja = false;
    if (e.pagina) {
      pintarIndice(e);
      pintarLeyenda(e);
      pintarEstado(e);
      if (e.modo === 'limpio' && e.hojaPintada) pintarHoja(e, true); else e.hojaPintada = false;
    }
    marcarSucio(e);
    return { ok: true, aviso: `Nota añadida a ${codigo}${origen ? ` (desde ${origen})` : ''}, de prueba.` };
  }

  function presentar(e) {
    pintarCabeza(e);
    pintarIndice(e);
    pintarLeyenda(e);
    pintarEstado(e);
    marcarModo(e);
    if (e.modo === 'latex') entrarLatex(e, null); else pintarHoja(e, false);
    if (e.pdf) pintarPdf(e);
    if (window.AgenteTema) window.AgenteTema.alVer(contextoAgente(e));   // si su agente estaba abierto, se vuelve a abrir
  }

  const $ = (e, sel) => e.pagina && e.pagina.querySelector(sel);

  function pintarCabeza(e) {
    const t = e.tema;
    const compila = t.estado === 'ok' ? 'Compila sin errores' : t.estado === 'error' ? 'No compila' : 'Sin compilar todavía';
    $(e, '.ed-cabeza').innerHTML = `<p class="ed-codigo">Tema ${esc(t.codigo)}</p>
      <h1 class="ed-titulo">${esc(t.titulo)}</h1>
      <p class="ed-meta">${t.cuerpo != null ? `${t.cuerpo} páginas de cuerpo` : 'Cuerpo sin medir'}</p>
      <p class="ed-meta${t.estado === 'error' ? ' ed-mal' : ''}">${compila}</p>`;
  }

  function pintarIndice(e) {
    const firma = JSON.stringify(e.doc.indice, ['i', 'nivel', 'numero', 'anexo', 'titulo', 'vacio', 'hijos']);
    if (firma === e.firmaIndice) return;
    e.firmaIndice = firma;
    const item = (n) => `<li><button type="button" class="ed-ir${n.vacio ? ' ed-ir-vacio' : ''}${n.nivel >= 4 ? ' ed-ir-menor' : ''}" data-i="${n.i}" style="--nivel:${n.nivel}" title="${esc(n.titulo)}">`
      + `${n.numero ? `<span class="ed-ir-num">${esc(n.anexo ? `Anexo ${n.numero}` : n.numero)}</span>` : ''}<span class="ed-ir-texto">${esc(n.titulo)}</span>`
      + `${n.vacio ? '<span class="ed-ir-hueco" title="Sin contenido todavía"></span>' : ''}</button>${n.hijos.length ? `<ol>${n.hijos.map(item).join('')}</ol>` : ''}</li>`;
    $(e, '.ed-arbol').innerHTML = e.doc.indice.map(item).join('');
    const ids = [];
    const recorrer = (n) => { ids.push(n.i); n.hijos.forEach(recorrer); };
    e.doc.indice.forEach(recorrer);
    e.titulosI = ids.sort((a, b) => a - b);
  }

  function pintarLeyenda(e) {
    const filas = ORDEN_NOTAS.map((c) => {
      const n = e.doc.notas[c] || 0;
      const info = notasInfo[c];
      return `<button type="button" class="ed-ley" data-nota="${c}"${n ? '' : ' disabled'} title="${esc(info.significado)}">`
        + `<span class="ed-ley-punto" aria-hidden="true"></span><span class="ed-ley-nombre">${esc(info.nombre)}</span><span class="ed-ley-n">${n}</span></button>`;
    }).join('');
    const pie = e.doc.totales.notasPie;
    const html = `<h2 class="ed-ley-titulo">Notas de color</h2>${filas}`
      + `<p class="ed-ley-ayuda">Pulsa una para ir a la siguiente.${pie ? ` El tema tiene ${pie} ${pie === 1 ? 'nota' : 'notas'} al pie.` : ''}</p>`;
    if (html === e.firmaLeyenda) return;
    e.firmaLeyenda = html;
    $(e, '.ed-leyenda').innerHTML = html;
  }

  function bloqueHTML(e, b, i) {
    if (!b.html) return '';
    const cambiado = e.doc.cambiado(i) ? ' ed-cambiado' : '';
    const soloMarca = /^<div class="ed-(mk-solo|salto)"/.test(b.html) ? ' ed-b-marca' : '';
    const hueco = b.vacio ? '<p class="ed-sin-contenido">Sin contenido todavía</p>' : '';
    return `<div class="ed-bloque${soloMarca}${cambiado}" data-i="${i}" data-tipo="${b.tipo}">${b.html}${hueco}</div>`;
  }

  function pintarHoja(e, conservar) {
    const scroll = $(e, '.ed-scroll');
    const hoja = $(e, '.ed-hoja');
    const ancla = conservar ? anclaActual(e) : null;
    const t = e.tema;
    hoja.innerHTML = `<header class="ed-portada"><p class="ed-portada-codigo">Tema ${esc(t.codigo)}</p><h1 class="ed-portada-titulo">${esc(t.titulo)}</h1>`
      + `${t.subtitulo ? `<p class="ed-portada-sub">${esc(t.subtitulo)}</p>` : ''}</header>`
      + e.doc.bloques.map((b, i) => bloqueHTML(e, b, i)).join('');
    e.hojaPintada = true;
    ajustar(e);
    if (ancla) restaurar(e, ancla); else if (!conservar) scroll.scrollTop = 0;
    alDesplazar(e);
  }

  function contarCambios(e) {
    if (!e.doc) return 0;
    let n = e.doc.cambiados();
    if (e.doc.antes !== e.original.antes) n++;
    if (e.doc.cola + e.doc.despues !== e.original.final) n++;
    return n;
  }

  function pintarEstado(e) {
    const p = $(e, '.ed-estado');
    if (!p || e.aviso) return;
    const n = contarCambios(e);
    p.innerHTML = n ? `<span class="ed-estado-punto" aria-hidden="true"></span>${n} ${n === 1 ? 'cambio' : 'cambios'} de prueba, sin guardar <button type="button" class="ed-deshacer">Deshacer</button>` : '';
  }

  function avisar(e, texto) {
    const p = $(e, '.ed-estado');
    if (!p) return;
    clearTimeout(e.aviso);
    p.textContent = texto;
    e.aviso = setTimeout(() => { e.aviso = null; pintarEstado(e); }, 4200);
  }

  function pintarPdf(e) {
    const panel = $(e, '.ed-pdf');
    if (panel.firstChild) return;
    panel.innerHTML = e.tema.pdf
      ? `<iframe class="ed-pdf-marco" src="${esc(e.tema.pdf)}" title="PDF compilado del tema ${esc(e.codigo)}"></iframe>`
      : '<p class="ed-pdf-falta">Este tema aún no tiene PDF. Compílalo en VS Code y vuelve a abrirlo aquí.</p>';
  }

  // ------------------------------------------------------------------ «Limpio» y «LaTeX»
  function marcarModo(e) {
    for (const b of e.pagina.querySelectorAll('[data-modo]')) b.setAttribute('aria-checked', String(b.dataset.modo === e.modo));
    $(e, '.ed-cuerpo').classList.toggle('modo-latex', e.modo === 'latex');
  }

  function cambiarModo(e, m) {
    if (!e || m === e.modo) return;
    window.HistorialTema.cambiarModo(e.pagina, m);   // el historial abierto se ve en el modo elegido
    modoPreferido = m;
    guardado().poner('editorUltimoModo', m);
    if (e.editando != null) terminar(e);
    let ancla = null;
    let pos = null;
    if (e.doc) {
      if (e.modo === 'limpio') ancla = $(e, '.ed-scroll').scrollTop > 60 ? anclaActual(e) : null;
      else if (e.cm) pos = e.cm.posArriba();
    }
    e.modo = m;
    marcarModo(e);
    if (!e.doc) return;   // aún se está abriendo: se verá así al terminar
    if (m === 'latex') entrarLatex(e, ancla ? posDeAncla(e, ancla) : null);
    else entrarLimpio(e, pos);
  }

  /** Lo que se veía arriba en «Limpio», como posición del LaTeX (el mismo bloque y, dentro de él, la misma proporción) */
  function posDeAncla(e, ancla) {
    const b = e.doc.bloques[ancla.i];
    const parte = ancla.alto > 0 ? Math.min(0.98, Math.max(0, -ancla.delta / ancla.alto)) : 0;
    return e.doc.inicioBloque(ancla.i) + Math.round(parte * (b ? b.src.length : 0));
  }

  async function entrarLatex(e, pos) {
    const capa = $(e, '.ed-cm');
    if (!e.cm) {
      const ok = await cargarCodeMirror();
      if (!e.pagina || e.modo !== 'latex' || e.cm) return;   // cambió mientras tanto
      if (!ok || !window.CM || !window.EditorLatex) { capa.innerHTML = '<p class="ed-aviso">No he podido cargar el editor de LaTeX (lib/codemirror).</p>'; return; }
      capa.innerHTML = '';
      e.cm = window.EditorLatex.crear(capa, e.doc.texto(), {
        notas: notasInfo, base: `/datos/${window.Datos.ruta(e.tema.ruta)}`, alCambiar: () => programar(e), alDesplazar: () => espiar(e),
        escritura: window.Escritura ? window.Escritura.codemirror({ avisar: (t) => avisar(e, t) }) : null,
      });
    } else {
      e.cm.ponerTexto(e.doc.texto());   // lo cambiado en «Limpio»
      e.cm.ajustar();
    }
    if (pos != null) e.cm.irA(pos);
    espiar(e);
  }

  function entrarLimpio(e, pos) {
    sincronizarYa(e);
    if (e.hojaVieja) {
      e.doc.render();
      e.hojaVieja = false;
      e.hojaPintada = false;
      pintarIndice(e);
      pintarLeyenda(e);
    }
    if (!e.hojaPintada) pintarHoja(e, false); else ajustar(e);
    const scroll = $(e, '.ed-scroll');
    if (pos == null || pos < e.doc.inicioBloque(0)) scroll.scrollTop = 0;
    else {
      // el mismo bloque arriba y, dentro de él, la misma proporción que se veía en el LaTeX
      const i = e.doc.bloqueEn(pos);
      const b = e.doc.bloques[i];
      const parte = b && b.src.length ? Math.min(1, Math.max(0, (pos - e.doc.inicioBloque(i)) / b.src.length)) : 0;
      let el = null;
      let k = i;
      for (; k >= 0 && !el; k--) el = e.pagina.querySelector(`.ed-hoja .ed-bloque[data-i="${k}"]`);
      if (el) scroll.scrollTop = el.offsetTop + (k + 1 === i ? parte : 1) * el.offsetHeight - 30;
    }
    alDesplazar(e);
  }

  /** Mientras se escribe en «LaTeX»: índice, recuentos y punto de la pestaña al dejar de escribir un momento */
  function programar(e) {
    clearTimeout(e.reloj);
    e.reloj = setTimeout(() => sincronizar(e), ESPERA);
  }

  function sincronizar(e) {
    clearTimeout(e.reloj);
    e.reloj = null;
    if (!e.cm || !e.doc) return;
    e.doc.cargar(e.cm.texto());
    e.doc.resumen();
    e.hojaVieja = true;
    pintarIndice(e);
    pintarLeyenda(e);
    pintarEstado(e);
    marcarSucio(e);
    espiar(e);
  }

  function sincronizarYa(e) { if (e.reloj) sincronizar(e); }

  // ------------------------------------------------------------------ posición y medidas
  function ajustar(e) {
    const scroll = $(e, '.ed-scroll');
    const hoja = $(e, '.ed-hoja');
    if (!scroll || !hoja || e.modo !== 'limpio') return;
    hoja.classList.toggle('con-margen', scroll.clientWidth >= ANCHO_CON_MARGEN);
    e.titulos = [];
    if (!e.doc || !e.hojaPintada) return;
    for (const i of e.titulosI) {
      const el = hoja.querySelector(`.ed-bloque[data-i="${i}"]`);
      if (el) e.titulos.push({ i, top: el.offsetTop });
    }
    e.titulos.sort((a, b) => a.top - b.top);
  }

  function alDesplazar(e) {
    if (e.pendiente) return;
    e.pendiente = true;
    requestAnimationFrame(() => {
      e.pendiente = false;
      const scroll = $(e, '.ed-scroll');
      if (!scroll || e.modo !== 'limpio' || !e.titulos.length) return;
      const y = scroll.scrollTop + 90;
      let actual = null;
      for (const t of e.titulos) { if (t.top <= y) actual = t.i; else break; }
      marcarActual(e, actual);
    });
  }

  function espiar(e) {
    if (e.espiando) return;
    e.espiando = true;
    requestAnimationFrame(() => {
      e.espiando = false;
      if (!e.cm || !e.doc || e.modo !== 'latex') return;
      const pos = e.cm.posArriba();
      let actual = null;
      if (pos >= e.doc.inicioBloque(0)) {
        const i = e.doc.bloqueEn(pos);
        for (const t of e.titulosI) { if (t <= i) actual = t; else break; }
      }
      marcarActual(e, actual);
    });
  }

  function marcarActual(e, actual) {
    for (const b of e.pagina.querySelectorAll('.ed-ir')) {
      if (Number(b.dataset.i) === actual) {
        if (b.getAttribute('aria-current') !== 'true') {
          b.setAttribute('aria-current', 'true');
          const lado = $(e, '.ed-lado-scroll');
          const r = b.getBoundingClientRect();
          const rl = lado.getBoundingClientRect();
          if (r.top < rl.top + 60 || r.bottom > rl.bottom - 60) b.scrollIntoView({ block: 'center' });
        }
      } else b.removeAttribute('aria-current');
    }
  }

  function anclaActual(e) {
    const scroll = $(e, '.ed-scroll');
    for (const el of e.pagina.querySelectorAll('.ed-hoja .ed-bloque')) {
      if (el.offsetTop + el.offsetHeight > scroll.scrollTop) return { i: Number(el.dataset.i), delta: el.offsetTop - scroll.scrollTop, alto: el.offsetHeight };
    }
    return null;
  }

  function restaurar(e, ancla) {
    let el = null;
    for (let i = ancla.i; i >= 0 && !el; i--) el = e.pagina.querySelector(`.ed-hoja .ed-bloque[data-i="${i}"]`);
    if (el) $(e, '.ed-scroll').scrollTop = el.offsetTop - ancla.delta;
  }

  function irA(e, i) {
    if (e.modo === 'latex') { if (e.cm) e.cm.irA(e.doc.inicioBloque(i)); return; }
    if (e.editando != null) terminar(e);
    const el = e.pagina.querySelector(`.ed-hoja .ed-bloque[data-i="${i}"]`);
    if (!el) return;
    $(e, '.ed-scroll').scrollTop = el.offsetTop - 24;
    destellar(el);
  }

  function destellar(el) {
    el.classList.remove('ed-destello');
    void el.offsetWidth;
    el.classList.add('ed-destello');
  }

  function siguienteNota(e, color) {
    if (e.modo === 'latex') { if (e.cm) e.cm.siguienteColor(color); return; }
    const scroll = $(e, '.ed-scroll');
    const notas = [...e.pagina.querySelectorAll(`.ed-hoja .ed-nota[data-nota="${color}"], .ed-hoja .r-nota[data-nota="${color}"]`)];
    if (!notas.length) return;
    const base = scroll.getBoundingClientRect().top;
    const y = scroll.scrollTop;
    const pos = (n) => n.getBoundingClientRect().top - base + y;
    const sig = notas.find((n) => pos(n) > y + scroll.clientHeight * 0.35 + 4) || notas[0];
    scroll.scrollTop = pos(sig) - scroll.clientHeight * 0.35;
    destellar(sig);
  }

  function abrirNota(e, llamada) {
    const hoja = $(e, '.ed-hoja');
    const nota = llamada.parentElement.querySelector(`.ed-margen[data-n="${llamada.dataset.n}"]`);
    if (!nota) return;
    if (hoja.classList.contains('con-margen')) destellar(nota);
    else nota.classList.toggle('ed-margen-abierta');
  }

  // ------------------------------------------------------------------ acciones
  function alternarPdf(e) {
    e.pdf = !e.pdf;
    $(e, '[data-accion="pdf"]').setAttribute('aria-pressed', String(e.pdf));
    const ancla = e.modo === 'limpio' && e.hojaPintada ? anclaActual(e) : null;
    const pos = e.modo === 'latex' && e.cm ? e.cm.posArriba() : null;
    $(e, '.ed-cuerpo').classList.toggle('con-pdf', e.pdf);
    $(e, '.ed-pdf').hidden = !e.pdf;
    if (e.pdf) pintarPdf(e);
    ajustar(e);
    if (ancla) restaurar(e, ancla);
    if (pos != null) { e.cm.ajustar(); requestAnimationFrame(() => e.cm && e.cm.irA(pos)); }
  }

  function accion(e, nombre) {
    if (nombre === 'historial') { if (e.tema) window.HistorialTema.alternar(contextoHistorial(e)); return; }
    if (nombre === 'agente') { if (e.doc && window.AgenteTema) window.AgenteTema.alternar(contextoAgente(e)); return; }
    if (!e.doc) return;
    if (nombre === 'pdf') alternarPdf(e);
    else if (nombre === 'mesa') abrirEnMesa(e);
    else if (nombre === 'compilar') avisar(e, 'Compilar llegará cuando el editor pueda guardar. De momento, compila en VS Code.');
    else if (nombre === 'claude') avisar(e, 'Encargarle las notas a Claude desde aquí llegará más adelante. De momento, en VS Code.');
  }

  /** El PDF compilado del tema, en la Mesa (mesa.js): la dirección /datos/… pasa a la ruta dentro de TCEE */
  function abrirEnMesa(e) {
    const pdf = e.tema && e.tema.pdf;
    if (!pdf) { avisar(e, 'Este tema aún no tiene PDF compilado: compílalo en VS Code y vuelve a probar.'); return; }
    const rel = pdf.replace(/^\/datos\//, '').split('/').map(decodeURIComponent).join('/');
    location.hash = `#mesa?datos=${encodeURIComponent(rel)}`;
  }

  /** Lo que el historial necesita del tema abierto */
  /** Lo que el agente del tema necesita (agente.js): la página, el código, el título y el documento */
  function contextoAgente(e) {
    return { pagina: e.pagina, codigo: e.codigo, titulo: e.tema ? e.tema.titulo : '', cuerpo: e.tema ? e.tema.cuerpo : null, doc: e.doc };
  }

  function contextoHistorial(e) {
    return { pagina: e.pagina, codigo: e.codigo, modo: e.modo, carpeta: e.tema.ruta.replace(/^temario\//, ''),
      base: `/datos/${window.Datos.ruta(e.tema.ruta)}`, notas: notasInfo };
  }

  function deshacerTodo(e) {
    clearTimeout(e.reloj);
    e.reloj = null;
    e.editando = null;
    e.doc.deshacerTodo();
    e.doc.originales = new Set(e.doc.bloques.map((b) => b.src));
    e.doc.render();
    e.hojaVieja = false;
    if (e.cm) e.cm.reiniciar(e.doc.texto());
    pintarIndice(e);
    pintarLeyenda(e);
    if (e.modo === 'limpio') pintarHoja(e, true); else e.hojaPintada = false;
    clearTimeout(e.aviso);
    e.aviso = null;
    pintarEstado(e);
    marcarSucio(e);
  }

  // ------------------------------------------------------------------ «Limpio»: cambiar un bloque (en memoria)
  const NOMBRE_BLOQUE = { titulo: 'título', parrafo: 'párrafo', entorno: 'bloque', orden: 'bloque', formula: 'bloque', suelta: 'bloque', comentario: 'bloque' };

  function editar(e, i) {
    if (!e.doc || e.editando === i) return;
    if (e.editando != null) terminar(e);
    const b = e.doc.bloques[i];
    const nodo = e.pagina.querySelector(`.ed-hoja .ed-bloque[data-i="${i}"]`);
    if (!b || !nodo) return;
    e.editando = i;
    nodo.classList.add('ed-editando');
    nodo.innerHTML = `<div class="ed-edicion">
      <div class="ed-edicion-barra"><span class="ed-edicion-titulo">LaTeX de este ${NOMBRE_BLOQUE[b.tipo] || 'bloque'}</span>
        <span class="ed-atajo"><kbd>⌘B</kbd> negrita</span><span class="ed-atajo"><kbd>⌘I</kbd> cursiva</span>
        <button type="button" class="ed-atajo ed-ver-atajos" title="${esc(conTecla('Todos los atajos', 'editor.hojaAtajos'))}">${teclaDe('editor.hojaAtajos') ? `<kbd>${esc(teclaDe('editor.hojaAtajos'))}</kbd> más atajos` : 'Más atajos'}</button>
        <button type="button" class="ed-listo" title="Esc">Listo</button></div>
      <div class="ed-fuente"><pre class="ed-fuente-color" aria-hidden="true"></pre><textarea class="ed-fuente-texto" spellcheck="false" autocapitalize="off" autocomplete="off" aria-label="LaTeX del bloque"></textarea></div>
      <p class="ed-edicion-nota">Esta versión todavía no guarda: lo que cambies aquí se pierde al cerrar la app.</p>
    </div>`;
    const ta = nodo.querySelector('textarea');
    ta.value = b.src.replace(/\s+$/, '');
    colorear(ta);
    // las ayudas de escritura van antes que las teclas del bloque (si usan una tecla, el bloque no la ve)
    if (window.Escritura) window.Escritura.textarea(ta, { avisar: (t) => avisar(e, t), documento: () => e.doc.texto(), alCambiar: () => colorear(ta) });
    ta.addEventListener('input', () => colorear(ta));
    ta.addEventListener('keydown', (ev) => teclaFuente(e, ev));
    nodo.querySelector('.ed-ver-atajos').addEventListener('mousedown', (ev) => ev.preventDefault());
    nodo.querySelector('.ed-ver-atajos').addEventListener('click', () => { if (window.Escritura) window.Escritura.abrirAtajos(); });
    ta.focus({ preventScroll: true });
    ta.setSelectionRange(0, 0);
    const scroll = $(e, '.ed-scroll');
    const r = nodo.getBoundingClientRect();
    const rs = scroll.getBoundingClientRect();
    if (r.top < rs.top + 8 || r.top > rs.bottom - 120) scroll.scrollTop += r.top - rs.top - 80;
  }

  function colorear(ta) {
    ta.previousElementSibling.innerHTML = `${window.LatexHTML.resaltar(ta.value, false)}\n`;
  }

  function terminar(e) {
    const i = e.editando;
    if (i == null) return;
    e.editando = null;
    const nodo = e.pagina && e.pagina.querySelector(`.ed-hoja .ed-bloque[data-i="${i}"]`);
    const ta = nodo && nodo.querySelector('textarea');
    const b = e.doc.bloques[i];
    if (ta && b) {
      const cola = /\s*$/.exec(b.src)[0];
      const nuevo = ta.value + cola;
      if (nuevo !== b.src) {
        e.doc.cambiar(i, nuevo);
        e.doc.render();
        pintarIndice(e);
        pintarLeyenda(e);
        pintarHoja(e, true);
        pintarEstado(e);
        marcarSucio(e);
        const el = e.pagina.querySelector(`.ed-hoja .ed-bloque[data-i="${i}"]`);
        if (el) destellar(el);
        return;
      }
    }
    if (nodo && b) {
      const div = document.createElement('div');
      div.innerHTML = bloqueHTML(e, b, i);
      nodo.replaceWith(div.firstElementChild || div);
      ajustar(e);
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

  function teclaFuente(e, ev) {
    const ta = ev.currentTarget;
    if (ev.key === 'Escape' || (ev.key === 'Enter' && ev.metaKey)) { ev.preventDefault(); ev.stopPropagation(); terminar(e); return; }
    if (window.Escritura) return;   // ⌘B, ⌘I y lo demás: js/escritura.js
    if (ev.metaKey && !ev.altKey && !ev.shiftKey && (ev.key === 'b' || ev.key === 'B')) { ev.preventDefault(); ev.stopPropagation(); envolver(ta, 'textbf'); return; }
    if (ev.metaKey && !ev.altKey && !ev.shiftKey && (ev.key === 'i' || ev.key === 'I')) { ev.preventDefault(); ev.stopPropagation(); envolver(ta, 'textit'); }
  }

  // ------------------------------------------------------------------ eventos
  function montar() {
    raiz.innerHTML = `<div class="ed-pestanas">
        <div class="ed-tiras" role="tablist" aria-label="Temas abiertos"></div>
        <div class="ed-herramientas"></div>
      </div>
      <div class="ed-paginas"><section class="ed-vacio" hidden>
        <p class="ed-vacio-titulo">Ningún tema abierto</p>
        <p class="ed-vacio-texto"></p>
      </section></div>`;
    textoVacio();
    barra = window.BarraEditor.crear(raiz.querySelector('.ed-herramientas'), {
      abrir: abrirTema, activo: () => activa, abiertos: () => pestanas.slice(), anadirNota,
    });
    // a la izquierda de la nota, los agentes de los temas: en qué anda cada uno y cuántos te necesitan (agente.js)
    if (window.AgenteTema) {
      const herramientas = raiz.querySelector('.ed-herramientas');
      const sitioAgentes = document.createElement('div');
      sitioAgentes.className = 'ag-sitio';
      herramientas.insertBefore(sitioAgentes, herramientas.firstChild);
      window.AgenteTema.montar(sitioAgentes);
    }
    raiz.addEventListener('click', clic);
    raiz.addEventListener('mousedown', (ev) => { if (ev.button === 1 && ev.target.closest && ev.target.closest('.ed-pestana')) ev.preventDefault(); });
    raiz.addEventListener('auxclick', (ev) => {
      const p = ev.button === 1 && ev.target.closest && ev.target.closest('.ed-pestana');
      if (p) { ev.preventDefault(); cerrar(p.dataset.codigo); }
    });
    raiz.addEventListener('keydown', teclaLocal);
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

  /** El editor sin temas: cómo abrir uno o escribir una nota, con los atajos de ahora */
  function textoVacio() {
    const z = raiz && raiz.querySelector('.ed-vacio-texto');
    if (!z) return;
    const kp = teclaDe('editor.abrirTema');
    const kn = teclaDe('editor.notaNueva');
    z.innerHTML = `${kp ? `Busca uno con <kbd>${esc(kp)}</kbd>` : 'Busca uno en la barra'} o elígelo en <a href="#temas">Temas</a>.`
      + ` Una nota nueva, ${kn ? `con <kbd>${esc(kn)}</kbd>` : 'con el botón de la barra'}.`;
  }

  function clic(ev) {
    const t = ev.target;
    if (!t.closest || t.closest('.hd, .hd-lista')) return;   // el historial se ocupa de lo suyo
    const x = t.closest('.ed-p-cerrar');
    if (x) { cerrar(x.closest('.ed-pestana').dataset.codigo); return; }
    const pest = t.closest('.ed-pestana');
    if (pest) { if (pest.dataset.codigo !== activa) activar(pest.dataset.codigo); return; }
    const pag = t.closest('.ed');
    const e = pag && estados.get(pag.dataset.codigo);
    if (!e) return;
    const m = t.closest('[data-modo]');
    if (m) { cambiarModo(e, m.dataset.modo); return; }
    const a = t.closest('[data-accion]');
    if (a) { accion(e, a.dataset.accion); return; }
    const ir = t.closest('.ed-ir');
    if (ir) { irA(e, Number(ir.dataset.i)); return; }
    const ley = t.closest('.ed-ley');
    if (ley) { siguienteNota(e, ley.dataset.nota); return; }
    if (t.closest('.ed-deshacer')) { deshacerTodo(e); return; }
    if (t.closest('.ed-cm')) return;   // el modo LaTeX se ocupa de lo suyo
    const llamada = t.closest('.ed-llamada');
    if (llamada) { abrirNota(e, llamada); return; }
    if (t.closest('.ed-listo')) { terminar(e); return; }
    if (t.closest('a')) return;   // remisiones y enlaces: que naveguen
    if (t.closest('.ed-edicion')) return;
    const bloque = t.closest('.ed-hoja .ed-bloque');
    if (bloque) {
      if (String(window.getSelection ? window.getSelection() : '').length > 0) return;   // al seleccionar texto no se abre el LaTeX
      editar(e, Number(bloque.dataset.i));
      return;
    }
    if (e.editando != null && t.closest('.ed-scroll')) terminar(e);
  }

  function teclaLocal(ev) {
    const t = ev.target;
    if (!t.closest || t.closest('.hd, .hd-lista')) return;
    const pest = t.closest('.ed-pestana');
    if (pest) {
      const k = pestanas.indexOf(pest.dataset.codigo);
      let destino = null;
      if (ev.key === 'ArrowRight') destino = pestanas[(k + 1) % pestanas.length];
      else if (ev.key === 'ArrowLeft') destino = pestanas[(k - 1 + pestanas.length) % pestanas.length];
      else if (ev.key === 'Home') destino = pestanas[0];
      else if (ev.key === 'End') destino = pestanas[pestanas.length - 1];
      else if (ev.key === 'Delete' || ev.key === 'Backspace') { ev.preventDefault(); cerrar(pest.dataset.codigo); enfocarPestana(); return; }
      if (destino) { ev.preventDefault(); activar(destino); enfocarPestana(); }
      return;
    }
    const l = t.closest('.ed-llamada');
    const pag = t.closest('.ed');
    const e = pag && estados.get(pag.dataset.codigo);
    if (l && e && (ev.key === 'Enter' || ev.key === ' ')) { ev.preventDefault(); abrirNota(e, l); }
  }

  function enfocarPestana() {
    const a = raiz && raiz.querySelector('.ed-pestana.activa');
    if (a) a.focus();
  }

  // ------------------------------------------------------------------ atajos (comandos.js: se cambian en Ajustes › General)
  /** El tema a la vista, si el editor está a la vista */
  const temaVista = () => (raiz && document.body.classList.contains('en-editor') ? estados.get(activa) || null : null);
  const ORDENES = [
    ['editor.abrirTema', 'Abrir un tema', 'El buscador de temas de la barra del editor.', '⌘P', () => !!raiz, () => barra.buscar()],
    ['editor.notaNueva', 'Nota nueva', 'Una nota para el tema que elijas, por pasos: el texto, el tema y de dónde viene.', '⇧⌘N', () => !!raiz, () => barra.nota()],
    ['editor.historial', 'Historial del tema', 'Los guardados del tema por días y sesiones, y qué cambió en cada una.', '⌘Y', () => !!temaVista(), () => accion(temaVista(), 'historial'), '[data-accion="historial"]'],
    ['editor.limpio', 'Ver el tema en Limpio', 'El tema como se lee, con las notas de color y al pie.', '⌘1', () => !!temaVista(), () => cambiarModo(temaVista(), 'limpio'), '[data-modo="limpio"]'],
    ['editor.latex', 'Ver el tema en LaTeX', 'El LaTeX del tema, con las ayudas de escritura.', '⌘2', () => !!temaVista(), () => cambiarModo(temaVista(), 'latex'), '[data-modo="latex"]'],
    ['editor.pdf', 'PDF al lado', 'Enseña u oculta el PDF del tema a la derecha.', '⌥⌘E', () => !!(temaVista() && temaVista().doc), () => alternarPdf(temaVista()), '[data-accion="pdf"]'],
    ['editor.mesa', 'Abrir el PDF en la Mesa', 'El PDF compilado del tema, en una pestaña de la Mesa.', null, () => !!(temaVista() && temaVista().doc), () => abrirEnMesa(temaVista()), '[data-accion="mesa"]'],
    ['editor.hojaAtajos', 'Hoja de atajos', 'Los atajos del editor y las ayudas de escritura, a mano.', '⌥⌘K', () => !!(temaVista() && window.Escritura), () => window.Escritura.abrirAtajos()],
    ['editor.temaAnterior', 'Tema anterior', 'La pestaña de la izquierda (de la primera, a la última).', '⌥⌘←', () => !!temaVista(), () => saltar(-1)],
    ['editor.temaSiguiente', 'Tema siguiente', 'La pestaña de la derecha (de la última, a la primera).', '⌥⌘→', () => !!temaVista(), () => saltar(1)],
    ['editor.cerrarTema', 'Cerrar el tema', 'Cierra la pestaña del tema a la vista (sus cambios de prueba siguen ahí si lo vuelves a abrir).', '⌘W', () => !!temaVista(), () => cerrar(activa)],
  ];
  for (const [id, titulo, descripcion, teclas, puede, hacer, boton] of ORDENES) {
    window.Comandos.definir({ id, titulo, descripcion, seccion: 'Editor', donde: 'editor', teclas, puede, hacer, boton });
  }
  window.Comandos.escuchar(() => { pintarPestanas(); textoVacio(); });

  /** Teclas de la pantalla (las llama app.js): true si la ha usado. Los atajos van por comandos.js; aquí, Esc y ⌘S */
  function tecla(ev) {
    if (!raiz || !document.body.classList.contains('en-editor')) return false;
    const cmd = ev.metaKey && !ev.ctrlKey;
    const e = estados.get(activa);
    if (!e) return false;
    if (window.HistorialTema.tecla(ev, e.pagina)) return true;
    if (cmd && !ev.altKey && !ev.shiftKey && (ev.key === 's' || ev.key === 'S')) {
      avisar(e, 'Esta versión todavía no guarda: lo cambiado sigue aquí mientras la app esté abierta.');
      return true;
    }
    if (ev.key === 'Escape' && e.editando != null) { terminar(e); return true; }
    return false;
  }

  /** Para el carrusel de secciones: el tema a la vista y cuántos hay abiertos */
  function resumen() { return { activa, n: pestanas.length }; }

  // ------------------------------------------------------------------ Ajustes › Editor
  function pintarAjustes(cont) {
    const { grupo, fila, segmentos, interruptor } = window.Ajustes.piezas;
    cont.innerHTML = grupo('Al abrir un tema', [
      fila('Modo', `Cómo se ve un tema al abrirlo.${teclaDe('editor.limpio') && teclaDe('editor.latex') ? ` Dentro de él se cambia con ${teclaDe('editor.limpio')} y ${teclaDe('editor.latex')}.` : ''}`,
        segmentos('data-aj-modo', [['limpio', 'Limpio'], ['latex', 'LaTeX'], ['ultimo', 'El último usado']], ajusteModo(), 'Modo al abrir un tema')),
      fila('PDF al lado', `Abrir los temas con su PDF a la derecha${teclaDe('editor.pdf') ? ` (${teclaDe('editor.pdf')} lo enseña u oculta)` : ''}.`, interruptor('data-aj-pdf', !!guardado().leer('editorPdf', false), 'PDF al lado')),
    ], 'Valen para los temas que abras a partir de ahora; los que ya están abiertos siguen como están.')
      + grupo('Historial', [
        fila('Historial del tema', `El botón de la rama, junto a «Limpio · LaTeX»${teclaDe('editor.historial') ? ` (${teclaDe('editor.historial')})` : ''}: los guardados del tema por días y sesiones, y qué cambió en cada una.`, ''),
      ]);
    cont.addEventListener('click', (ev) => {
      const b = ev.target.closest && ev.target.closest('[data-aj-modo]');
      if (!b) return;
      guardado().poner('editorModo', b.dataset.ajModo);
      if (b.dataset.ajModo !== 'ultimo') modoPreferido = b.dataset.ajModo;
      window.Ajustes.repintar('editor');
    });
    cont.addEventListener('change', (ev) => {
      if (ev.target.matches('[data-aj-pdf]')) guardado().poner('editorPdf', ev.target.checked);
    });
  }
  window.Ajustes.registrar('editor', { titulo: 'Editor', orden: 1, pintar: pintarAjustes });

  return { mostrar, tecla, resumen };
})();
