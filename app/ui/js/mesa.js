// Pantalla Mesa (main/APP.md §21; plan: documento «Plan: Biblioteca, visor y esquemas — app TCEE»): la pestaña donde se leen y se
// marcan los documentos. DE PRUEBA.
//   Fase 1 (0.8): abrir PDF (botón, arrastrar desde el Finder o desde un tema con el botón Mesa del editor), pestañas de documentos,
//   página, índice, miniaturas y buscar con ⌘P.
//   Fase 2 (0.9–0.10): marcas. La paleta, como la de Acrobat y movible por su asa: Seleccionar, Comentario, Resaltador (con sus
//   cuatro colores desde la 0.48 y Resaltar, Subrayar o Tachar), Texto (se escribe en la página), Recortar y Agente (un mensaje a la bandeja de los
//   agentes, bandeja.js: no se ejecuta nada). El menú que sale al seleccionar texto, al arrastrar con ⌥ o al pulsar una marca tiene
//   el mismo aspecto. Las tres rayas abren y cierran el panel lateral de cada documento (0.11), con sus vistas siempre a la vista
//   arriba: Índice (si el PDF lo trae), Miniaturas y Marcas (los mensajes del documento salen en Marcas; la pestaña Mensajes, con
//   la bandeja de los agentes, se quitó en la 0.54: la bandeja sigue en el panel del Agente del editor hasta decidir su sitio);
//   las miniaturas las pone la envoltura justo en él. Desde la 0.54, con el visor propio, si otro programa cambia el PDF de una
//   pestaña, la envoltura lo recarga y la página cambia sus marcas por las del fichero de ahora, salvo las que siguen sin guardar
//   (evento «marcas» con «recarga», «recargado»).
//   Las marcas son anotaciones normales del PDF, como en Acrobat: al abrir un PDF salen también las que ya tenía (de Acrobat o de
//   Vista Previa). Se guardan en el mismo PDF con ⌘S, añadiendo al final del fichero (scripts/mesa_guardar.py); de prueba, ⌘S aún
//   no escribe (GUARDA_EN_PDF).
// Solo recuerda, en este Mac, qué documentos tenías abiertos, el panel lateral (abierto o no y su vista), el color y el modo del resaltador, el tamaño
// de la letra del texto y los últimos temas de los mensajes. Ojo: «id» lo usa el puente para casar pregunta y respuesta (nativo.js);
// cada documento va como «doc», cada marca como «marca».
// El PDF lo dibuja la envoltura (PDFKit, clase MesaMac de main/app/mac/TCEE.swift) en una vista nativa puesta encima del hueco que
// deja esta página, con la paleta y el menú. La página pone la cabecera, el índice, la lista de marcas, las ventanitas y las teclas,
// decide qué marcas hay y le dice a la envoltura dónde está el hueco y si se ve (op «mesaMarco»): con algo de la página encima
// (Ajustes, la hoja de atajos, ⌃Tab, la ventanita de un comentario, el menú de las tres rayas, el texto que se está escribiendo) la
// vista nativa pasa por debajo y se sigue viendo.
// El teclado se queda siempre en la página: las flechas, ⌘C y el zoom se le mandan a la envoltura. Lo que la envoltura cuenta
// (la página a la vista, los ficheros soltados, lo seleccionado, lo pulsado) llega por evento().
// Fuera de la app (pruebas, navegador) no hay envoltura: la pantalla lo dice y no abre nada.
'use strict';
window.PantallaMesa = (() => {
  const esc = (s) => String(s == null ? '' : s).replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
  const corta = (s, n = 110) => { const t = String(s || '').replace(/\s+/g, ' ').trim(); return t.length > n ? `${t.slice(0, n - 1).trimEnd()}…` : t; };
  const guardado = () => (window.App && window.App.guardado) || { leer: (k, d) => d, poner() {} };
  const nativo = () => !!(window.Nativo && window.Nativo.disponible());
  // El visor de la Mesa (0.19, VISOR.md §6): 'apple' (el de siempre) o 'pdfium' (el visor de prueba de F2). Se elige en Ajustes ›
  // Mesa y se aplica al cargar la página (mesaReiniciar {motor}); motorActivo es el que la envoltura dice que está usando
  // (se lee de localStorage directamente, con la clave de App.guardado: al cargar, mesa.js puede ir antes que app.js)
  const motorElegido = () => {
    let v = 'apple';
    try { v = JSON.parse(localStorage.getItem('tcee.mesaMotor') || '"apple"'); } catch { v = 'apple'; }
    return v === 'pdfium' ? 'pdfium' : 'apple';
  };
  let motorActivo = 'apple';
  // 0.37: el lienzo del visor de prueba: 'capas' (por capas) o 'ahora' (el que pinta todas las páginas con el procesador).
  // Igual que el motor: se elige en Ajustes › Mesa y se aplica al cargar la página (mesaReiniciar {motor, lienzo}). Desde la
  // 0.39, por capas es el de siempre; el de antes ('ahora'), de reserva hasta F5
  const lienzoElegido = () => {
    let v = 'capas';
    try { v = JSON.parse(localStorage.getItem('tcee.mesaLienzo') || '"capas"'); } catch { v = 'capas'; }
    return v === 'ahora' ? 'ahora' : 'capas';
  };
  let lienzoActivo = 'capas';
  const LUPA = '<svg viewBox="0 0 16 16" width="13" height="13" aria-hidden="true"><circle cx="7" cy="7" r="4.6" fill="none" stroke="currentColor" stroke-width="1.5"/><path d="M10.4 10.4l3.4 3.4" stroke="currentColor" stroke-width="1.5" stroke-linecap="round"/></svg>';
  const ASPA = '<svg viewBox="0 0 16 16" width="10" height="10" aria-hidden="true"><path d="M4 4l8 8M12 4l-8 8" stroke="currentColor" stroke-width="1.6" stroke-linecap="round"/></svg>';
  const MAS = '<svg viewBox="0 0 16 16" width="12" height="12" aria-hidden="true"><path d="M8 3v10M3 8h10" stroke="currentColor" stroke-width="1.6" stroke-linecap="round"/></svg>';
  const TRES = '<svg viewBox="0 0 16 16" width="16" height="16" aria-hidden="true"><path d="M2.5 4.25h11M2.5 8h11M2.5 11.75h11" stroke="currentColor" stroke-width="1.5" stroke-linecap="round"/></svg>';
  const FLECHA = (d) => `<svg viewBox="0 0 16 16" width="11" height="11" aria-hidden="true"><path d="${d}" fill="none" stroke="currentColor" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round"/></svg>`;

  let raiz = null;          // <main> mientras la Mesa está a la vista
  let docs = [];            // pestañas: documentos {id, ruta, titulo, paginas, pagina, indice, marcas, sucias, borradas, cambios, historial,
                            // fichero, apartados} o vacías {id, vacia}; los tres últimos, de deshacer y rehacer (0.52)
  let activo = null;        // id de la pestaña a la vista
  let vacias = 0;           // las pestañas vacías llevan ids negativos (los documentos, el número que les da la envoltura)
  // el panel lateral es de cada documento (d.lado = {abierto, vista}): vista 'indice' | 'miniaturas' | 'marcas' (0.11; 'mensajes',
  // hasta la 0.53: guardada de antes, empieza en la primera que tenga)
  let leidos = false;       // preferencias y documentos de la última vez, ya leídos
  let abriendo = 0;         // documentos que se están abriendo (los de iCloud pueden tardar en bajar)
  let aviso = '';           // el texto de la línea de estado
  const busca = { texto: '', n: 0, i: -1, reloj: null, buscando: false };
  let ultimoMarco = '';
  let pendiente = 0;        // requestAnimationFrame del marco
  let pulsadaUltima = null; // el último clic en una marca (dónde se ve y el zoom: para escribir en un cuadro de texto desde su menú)
  let debajoPuesto = false; // la página ya está transparente (body.mesa-debajo) para que la vista nativa pase por debajo
  let pintadaDebajo = null; // promesa: la página ya se ha pintado transparente
  let observadores = [];
  let vistaPintada = '';    // documento y vista del panel lateral de la última vez que se pintó (para conservar su desplazamiento)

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
    if (editorTexto) return true;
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
    // las miniaturas, en el panel lateral (si está abierto y las enseña): la envoltura las pone justo ahí (sin su raya derecha)
    const v = vistaActual();
    const l = v === 'miniaturas' && raiz ? raiz.querySelector('.mesa-lado') : null;
    const rl = l ? l.getBoundingClientRect() : null;
    const datos = {
      x: Math.round(r.left), y: Math.round(r.top), ancho: Math.round(r.width), alto: Math.round(r.height),
      visible: activa && !!doc() && r.width > 0 && r.height > 0, activa, debajo,
      lado: rl && rl.width > 2 ? { x: Math.round(rl.left), y: Math.round(rl.top), ancho: Math.round(rl.width) - 1, alto: Math.round(rl.height) } : null,
    };
    const clave = JSON.stringify(datos);
    if (clave === ultimoMarco) return;
    ultimoMarco = clave;
    // Al pasar por debajo, primero la página se pinta transparente y solo después la vista nativa baja; al volver, al revés. Si
    // no, durante un fotograma la página aún opaca tapa el documento: el parpadeo que el usuario veía al abrir cada ventanita
    // («¿por qué se recarga el PDF?», vídeo del 8/12/2026)
    if (debajo && !debajoPuesto) {
      document.body.classList.add('mesa-debajo');
      debajoPuesto = true;
      pintadaDebajo = new Promise((listo) => requestAnimationFrame(() => requestAnimationFrame(listo)));
    }
    if (debajo && pintadaDebajo) {
      const esta = pintadaDebajo;
      esta.then(() => {
        if (pintadaDebajo === esta) pintadaDebajo = null;
        if (ultimoMarco === clave) pedir('mesaMarco', datos);
      });
    } else if (!debajo && debajoPuesto) {
      debajoPuesto = false;
      pintadaDebajo = null;
      pedir('mesaMarco', datos).then(() => { if (!debajoPuesto) document.body.classList.remove('mesa-debajo'); });
    } else {
      pedir('mesaMarco', datos);
    }
    if (dialogo) colocarDialogo();
  }
  const programarMarco = () => { if (!pendiente) pendiente = requestAnimationFrame(marco); };

  function vigilar() {
    dejarDeVigilar();
    const h = raiz.querySelector('.mesa-hueco');
    const l = raiz.querySelector('.mesa-lado');
    if (window.ResizeObserver && h) {
      const ro = new ResizeObserver(programarMarco);
      ro.observe(h);
      if (l) ro.observe(l);   // el panel lateral, mientras se abre o se cierra: las miniaturas lo siguen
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
    guardado().poner('mesaDocs', docs.filter((d) => !d.vacia).map((d) => (d.datos ? { datos: d.datos } : { ruta: d.ruta })));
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
    const d = { id: r.doc, ruta: r.ruta, datos: donde.datos || null, titulo: t ? `Tema ${t}` : r.titulo, nombre: r.titulo, paginas: r.paginas, pagina: 1,
      indice: r.indice || [], marcas: (r.marcas || []).map(deLaEnvoltura), sucias: new Set(), borradas: new Set(), cambios: false,
      historial: { atras: [], adelante: [] }, fichero: new Map(), apartados: new Map() };
    for (const m of d.marcas) d.fichero.set(m.id, canon(foto(m)));   // 0.52: cómo está cada una en el fichero
    d.lado = ladoInicial(d);
    // con una pestaña vacía a la vista, el documento va en ella; si no, en otra nueva
    const k = docs.findIndex((x) => x.id === activo && x.vacia);
    if (k >= 0) docs.splice(k, 1, d); else docs.push(d);
    activo = d.id;   // la envoltura lo pone a la vista al abrirlo
    olvidarSeleccion(false);
    d.conTexto = r.conTexto !== false;
    decir(d.conTexto ? '' : sinTexto());
    recordarAbiertos();
    pintar();
    return d;
  }

  const SIN_TEXTO_APPLE = 'Este PDF es una imagen (escaneado): no tiene texto que seleccionar. Puedes recortar, dejar notas, escribir y resaltar recuadros arrastrando con ⌥.';
  // 0.48: el visor propio no tiene el recuadro con ⌥ (decisión 4 de F3; el usuario, 20/12/2026: «Esto lo recuperaremos, si es
  // necesario, más adelante»)
  const SIN_TEXTO_PROPIO = 'Este PDF es una imagen (escaneado): no tiene texto que seleccionar. Puedes recortar, dejar notas y escribir.';
  const sinTexto = () => (motorActivo === 'pdfium' ? SIN_TEXTO_PROPIO : SIN_TEXTO_APPLE);
  async function mostrarDoc(id) {
    if (id === activo) return;
    if (editorTexto) await terminarTexto();
    const t = docs.find((x) => x.id === id);
    if (!t) return;
    const r = await pedir('mesaMostrar', { doc: t.vacia ? 0 : id });   // 0: nada (pestaña vacía)
    if (!r && !t.vacia) return;
    activo = id;
    const d = doc();
    if (d && r && r.pagina) d.pagina = r.pagina;
    olvidarSeleccion(false);
    limpiarBusqueda(false);
    recordarAbiertos();
    decir(d && d.conTexto === false ? sinTexto() : '');
    pintar();
  }

  async function cerrar(id) {
    const k = docs.findIndex((d) => d.id === id);
    if (k < 0) return;
    const d = docs[k];
    if (editorTexto && editorTexto.d === d) await terminarTexto();
    if (!d.vacia && d.cambios && guarda()) {
      const que = await preguntarAlCerrar(d);
      if (que === 'cancelar') return;
      if (que === 'guardar' && !(await guardar(d))) return;
    }
    if (!d.vacia) await pedir('mesaCerrar', { doc: id });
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

  /** La primera vez: el color y el modo del resaltador y los documentos que tenías abiertos */
  async function leer() {
    if (leidos) return;
    leidos = true;
    const c = guardado().leer('mesaColor', 'amarillo');
    colorPincel = PINCEL.includes(c) ? c : 'amarillo';
    const md = guardado().leer('mesaModo', 'resaltar');
    modo = MODOS.includes(md) ? md : 'resaltar';
    if (!nativo()) return;
    pedir('mesaHerramienta', { herramienta, modo, color: colorPincel });
    const antes = guardado().leer('mesaDocs', []);
    const elActivo = guardado().leer('mesaActivo', null);
    for (const x of antes) if (x && (x.ruta || x.datos)) await abrir(x.datos ? { datos: x.datos } : { ruta: x.ruta }, { mostrarlo: false });
    const a = docs.find((d) => d.ruta === elActivo);
    if (a && a.id !== activo) await mostrarDoc(a.id);
  }

  // ---------------------------------------------------------------- página, índice, búsqueda
  async function irA(pagina, zona) {
    const d = doc();
    if (!d) return;
    const p = Math.max(1, Math.min(d.paginas, Math.round(Number(pagina) || 1)));
    return pedir('mesaIr', zona ? { pagina: p, x: zona.x, y: zona.y, ancho: zona.ancho, alto: zona.alto } : { pagina: p });
  }

  /** La entrada del índice en la que cae la página a la vista (la última que empieza antes o en ella) */
  function entradaActual(d) {
    let k = -1;
    d.indice.forEach((e, j) => { if (e.pagina && e.pagina <= d.pagina) k = j; });
    return k;
  }

  function limpiarBusqueda(conEnvoltura = true) {
    clearTimeout(busca.reloj);
    busca.texto = ''; busca.n = 0; busca.i = -1; busca.buscando = false;
    if (conEnvoltura) pedir('mesaBuscar', { texto: '' });
  }

  /** Busca en todo el documento. El visor de prueba (0.29) contesta al acabar de recorrerlo: si tarda, la cuenta dice
   *  «Buscando…» (un libro largo, uno o dos segundos la primera vez) */
  async function buscar(texto) {
    busca.texto = texto;
    if (!texto.trim()) { limpiarBusqueda(); pintarBusqueda(); return; }
    const aviso = setTimeout(() => { if (busca.texto === texto) { busca.buscando = true; pintarBusqueda(); } }, 300);
    const r = await pedir('mesaBuscar', { texto }, 120000);
    clearTimeout(aviso);
    if (busca.texto !== texto) return;
    busca.buscando = false;
    if (!r) { pintarBusqueda(); return; }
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

  // ---------------------------------------------------------------- el panel lateral (0.11): de cada documento, con sus vistas fijas
  const VISTAS = { indice: 'Índice', miniaturas: 'Miniaturas', marcas: 'Marcas' };   // 0.54: sin Mensajes
  /** Las vistas que tiene el documento: el Índice, solo si el PDF lo trae */
  const vistasDe = (d) => Object.keys(VISTAS).filter((v) => v !== 'indice' || (d.indice && d.indice.length));
  /** Cómo empieza el panel de un documento: como se dejó el último (abierto o no, y en qué vista que tenga) */
  function ladoInicial(d) {
    const g = guardado().leer('mesaLado', { abierto: false, vista: 'indice' }) || {};
    const vs = vistasDe(d);
    return { abierto: !!g.abierto, vista: vs.includes(g.vista) ? g.vista : vs[0] };
  }
  const ladoDe = (d) => { if (!d.lado) d.lado = ladoInicial(d); return d.lado; };
  /** Lo que enseña ahora el panel lateral del documento a la vista (null si está cerrado o no hay documento) */
  const vistaActual = () => { const d = doc(); return d && ladoDe(d).abierto ? ladoDe(d).vista : null; };

  /** Las tres rayas: abre o cierra el panel lateral, deslizándose (sin repintar la Mesa, para que se vea la transición) */
  function alternarLado(abrir) {
    const d = doc();
    if (!d) return;
    const L = ladoDe(d);
    L.abierto = abrir === undefined ? !L.abierto : !!abrir;
    guardado().poner('mesaLado', { abierto: L.abierto, vista: L.vista });
    const sec = raiz && raiz.querySelector('.mesa');
    if (!sec) { pintar(); return; }
    sec.classList.toggle('con-lado', L.abierto);
    const b = raiz.querySelector('[data-mesa="lado"]');
    if (b) b.setAttribute('aria-pressed', String(L.abierto));
    const lado = raiz.querySelector('.mesa-lado');
    if (lado) { lado.inert = !L.abierto; lado.setAttribute('aria-hidden', String(!L.abierto)); }
    for (const t of raiz.querySelectorAll('.mesa-lado-pestana')) t.tabIndex = L.abierto && t.getAttribute('aria-selected') === 'true' ? 0 : -1;
    const tabs = raiz.querySelector('.mesa-lado-pestanas');
    if (tabs) tabs.inert = !L.abierto;
    programarMarco();
  }

  /** Una vista del panel: la enseña (abriéndolo si estaba cerrado); la que ya se ve, con el panel abierto, lo cierra (las órdenes) */
  function elegirVista(v, { cerrarSiYa = false } = {}) {
    const d = doc();
    if (!d || !vistasDe(d).includes(v)) return;
    const L = ladoDe(d);
    if (cerrarSiYa && L.abierto && L.vista === v) { alternarLado(false); return; }
    const abrir = !L.abierto;
    L.vista = v;
    guardado().poner('mesaLado', { abierto: L.abierto || abrir, vista: v });
    pintar();
    if (abrir) requestAnimationFrame(() => alternarLado(true));   // se pinta cerrado y se abre deslizándose
  }

  function decir(t) {
    aviso = t || '';
    if (raiz) for (const e of raiz.querySelectorAll('.mesa-estado, .mesa-aviso')) e.textContent = aviso;
  }

  // ---------------------------------------------------------------- marcas (0.9–0.10)
  const COLORES = { amarillo: '#F2C94C', verde: '#6FCF97', azul: '#56CCF2', magenta: '#D6336C', rojo: '#E03131' };
  /** Las rayas de subrayar y tachar: el mismo color, más oscuro, para que se vean sobre el papel */
  const RAYAS = { amarillo: '#D4A106', verde: '#2B8A3E', azul: '#1971C2', magenta: '#C2255C', rojo: '#E03131' };
  const TINTA = '#1C1C1F';
  const PINCEL = ['amarillo', 'verde', 'azul', 'rojo'];   // 0.48: el rojo (el usuario, 20/12/2026: «La mesa también debe tener color rojo»)
  const MODOS = ['resaltar', 'subrayar', 'tachar'];
  const HERRAMIENTAS = ['seleccionar', 'comentario', 'resaltador', 'texto', 'recortar', 'agente'];
  const TIPO = { resaltar: 'resaltado', subrayar: 'subrayado', tachar: 'tachado' };
  const MODO = { resaltado: 'resaltar', subrayado: 'subrayar', tachado: 'tachar' };
  const DE_LINEAS = ['resaltado', 'subrayado', 'tachado', 'mensaje'];
  const TAMANOS = [8, 9, 10, 11, 12, 14, 16, 18, 20, 24, 28, 32, 36];
  /** De prueba: con el visor de Apple, ⌘S aún no escribe en el PDF (lo haría en el original). Con el visto bueno del usuario,
   *  true (basta con ⌘R: la envoltura ya sabe guardar). Desde la 0.50, con el visor propio sí guarda, de prueba, en una copia
   *  «(copia Mesa)» junto al original, que no se toca (MesaLectura.guardar) */
  const GUARDA_EN_PDF = false;
  const guarda = () => GUARDA_EN_PDF || motorActivo === 'pdfium' || window.TCEE_PRUEBA_GUARDA === true;
  /** Un mensaje para un agente es un resaltado magenta cuyo comentario lo dice (con los temas a los que va, entre corchetes): así se
   *  lee también en Acrobat y en Vista Previa. ENCARGO: como lo escribía la 0.9 */
  const MENSAJE = /^Mensaje para (?:un|el) agente(?:\s*\[([^\]]*)\])?:\s*([\s\S]*)$/i;
  const ENCARGO = /^Encargo para el (?:tema )?([34]\.[AB]\.\d+):\s*([\s\S]*)$/i;
  const OTRAS = { Squiggly: 'Subrayado ondulado', Ink: 'Trazo a mano', Square: 'Recuadro', Circle: 'Círculo', Line: 'Línea',
    Polygon: 'Polígono', PolyLine: 'Línea quebrada', Stamp: 'Sello', Caret: 'Inserción' };
  const VERBO = { resaltar: 'resalta', subrayar: 'subraya', tachar: 'tacha' };
  const AYUDAS = {
    seleccionar: () => '',
    comentario: () => 'Comentario: selecciona texto para comentarlo o haz clic donde quieras dejar una nota (Esc la suelta).',
    resaltador: () => (modo === 'tachar'
      ? 'Resaltador: lo que selecciones se tacha en rojo (Esc lo suelta).'
      : `Resaltador: lo que selecciones se ${VERBO[modo]} en ${colorPincel} (1, 2, 3 y 4 cambian el color; Esc lo suelta).`),
    texto: () => 'Texto: haz clic donde quieras escribir en la página (Esc lo suelta).',
    recortar: () => 'Recortar: arrastra un recuadro y se copia como imagen, para pegarla donde quieras (Esc lo suelta).',
    agente: () => 'Agente: selecciona algo y escribe lo que quieras que sepa o haga un agente; queda en la bandeja de los agentes, en el panel del Agente del editor (Esc lo suelta).',
  };
  let herramienta = 'seleccionar';  // la de la paleta
  let modo = 'resaltar';            // lo que hace el resaltador
  let colorPincel = 'amarillo';     // y su color
  let seleccion = null;     // lo último seleccionado en el documento a la vista (evento «seleccion»): {doc, texto, lineas, zona, ancla, pantalla}
  let elegida = null;       // la marca pulsada, con su menú abierto (su id)
  let pantallaUltima = null;// dónde se seleccionó o se pulsó (en el hueco): ahí sale la ventanita
  let cuenta = 0;
  let dialogo = null;       // la ventanita abierta: {modo, d, m, nueva, vinculos, el}
  let temasTodos = null;    // el temario, para vincular un mensaje a sus temas
  let editorTexto = null;   // el cuadro de texto que se está escribiendo en la página: {d, m, lugar, escala, tamano, ancho, el}

  const nuevoId = () => `tcee-${Date.now().toString(36)}-${(++cuenta).toString(36)}`;
  const esHex = (c) => /^#[0-9A-F]{6}$/i.test(c || '');
  function hexDe(m) {
    if (m.tipo === 'texto') return esHex(m.color) ? m.color : TINTA;
    if (m.tipo === 'mensaje') return COLORES.magenta;
    if (m.tipo === 'tachado') return RAYAS.rojo;   // tachar es siempre rojo; el color elegido, para resaltar y subrayar (0.12, el usuario)
    const tabla = m.tipo === 'subrayado' || m.tipo === 'tachado' ? RAYAS : COLORES;
    return tabla[m.color] || (esHex(m.color) ? m.color : tabla.amarillo);
  }
  const contenido = (m) => (m.tipo === 'mensaje'
    ? `Mensaje para un agente${(m.temas || []).length ? ` [${m.temas.join(', ')}]` : ''}: ${m.comentario || ''}`.trim()
    : (m.comentario || ''));
  /** El texto copiado de un PDF, sin los cortes de línea (ni los guiones de partir palabras) */
  const limpio = (t) => String(t || '').replace(/(\p{L})-\s*\n\s*(\p{Ll})/gu, '$1$2').replace(/\s+/g, ' ').trim();

  const rgbDe = (x) => [1, 3, 5].map((k) => parseInt(x.slice(k, k + 2), 16));
  /** 0.48: el tono (0–360) de un color lo bastante vivo (saturación y brillo de al menos 0,3); null si es gris u oscuro.
   *  La misma regla, en el visor propio: ColorMarca.tonoDe (app/mac/Visor/Marcas.swift) */
  function tonoDe(hex) {
    const [r, g, b] = rgbDe(hex).map((v) => v / 255);
    const max = Math.max(r, g, b), min = Math.min(r, g, b), d = max - min;
    if (max < 0.3 || d / max < 0.3) return null;
    let t = max === r ? ((g - b) / d) % 6 : max === g ? (b - r) / d + 2 : (r - g) / d + 4;
    t *= 60;
    return t < 0 ? t + 360 : t;
  }
  /** El nombre de un color de la Mesa si el de la anotación se le parece; si no, el suyo (#RRGGBB). Primero, el más cercano de
   *  los de la Mesa, si está a menos de 48; desde la 0.48, si no, el del pincel de tono más cercano, si no se aparta más de 25°
   *  (así el amarillo de Acrobat y de Vista Previa, #FFC100, es el de la Mesa). El visor propio dibuja con la misma regla
   *  (ColorMarca.nombre, app/mac/Visor/Marcas.swift: el usuario quiere cada marca igual venga de donde venga) */
  function nombreColor(hex, tipo) {
    const h = String(hex || '').toUpperCase();
    if (!esHex(h)) return tipo === 'tachado' ? 'rojo' : 'amarillo';
    let mejor = null, distancia = Infinity;
    for (const tabla of [COLORES, RAYAS]) {
      for (const [n, c] of Object.entries(tabla)) {
        const a = rgbDe(h), b = rgbDe(c);
        const dd = Math.hypot(a[0] - b[0], a[1] - b[1], a[2] - b[2]);
        if (dd < distancia) { distancia = dd; mejor = n; }
      }
    }
    if (distancia < 48) return mejor;
    const t = tonoDe(h);
    if (t != null) {
      let cerca = null, dt = Infinity;
      for (const n of PINCEL) {
        const u = tonoDe(COLORES[n]);
        const x = Math.min(Math.abs(t - u), 360 - Math.abs(t - u));
        if (x < dt) { dt = x; cerca = n; }
      }
      if (dt <= 25) return cerca;
    }
    return h;
  }

  /** Una marca que ya tenía el PDF (TCEE.swift, MesaMac.marcasLeidas) */
  function deLaEnvoltura(x) {
    const m = { id: x.id, tipo: x.tipo, clase: x.clase || '', color: x.tipo === 'texto' ? (esHex(x.color) ? x.color : TINTA) : nombreColor(x.color, x.tipo),
      lineas: x.lineas || [], texto: x.texto || '', comentario: x.comentario || '', enPDF: true };
    if (m.tipo === 'texto') { m.tamano = Number(x.tamano) || 12; m.ancho = (m.lineas[0] && m.lineas[0].ancho) || 0; }
    if (m.tipo === 'resaltado' || m.tipo === 'subrayado') {
      const a = MENSAJE.exec(m.comentario), e = !a && ENCARGO.exec(m.comentario);
      if (a || e) {
        m.tipo = 'mensaje';
        m.color = 'magenta';
        m.temas = a ? String(a[1] || '').split(/[,;]/).map((c) => c.trim()).filter((c) => /^[34]\.[AB]\.\d+$/.test(c)) : [e[1]];
        m.comentario = (a ? a[2] : e[2]).trim();
      }
    }
    return m;
  }

  /** La envoltura dibuja (o rehace) la marca en el documento abierto; en un cuadro de texto, contesta el sitio que ocupa */
  async function dibujar(d, m) {
    const v = (m.version = (m.version || 0) + 1);   // si entretanto se mueve, manda el sitio nuevo, no esta respuesta
    const r = await pedir('mesaMarcar', { doc: d.id, marca: { id: m.id, tipo: m.tipo, color: hexDe(m), lineas: m.lineas, comentario: contenido(m),
      texto: m.tipo === 'texto' ? m.texto : '', tamano: m.tamano || 0 } });
    if (r && Array.isArray(r.lineas) && r.lineas.length && m.version === v) m.lineas = r.lineas;
    return !!r;
  }
  function cambiada(d, m) { d.sucias.add(m.id); d.cambios = true; }

  /** 0.54: las marcas del fichero recargado (otro programa lo cambió; evento «marcas» con «recarga»). Como un «merge» de git en
   *  el que, si chocan, se queda lo de la Mesa (lo mismo que hace el visor con su diario: Recarga.fusionar): las que siguen sin
   *  guardar se quedan como en la página (si fuera las borraron, vuelven: al guardar se ponen otra vez), salvo que solo cambiara
   *  su comentario (soloComentario, y las de otro programa): el dibujo de ahora con el comentario de la página; borrada fuera,
   *  la de otro programa se pierde (la Mesa no sabe dibujarla). Las borradas en la página siguen borradas. Las demás, como
   *  están ahora en el fichero (las borradas fuera, fuera; las nuevas de fuera, dentro). d.fichero, el de ahora (deshacer) */
  function recargadas(d, e) {
    const solo = new Set(Array.isArray(e.soloComentario) ? e.soloComentario : []);
    const nuevas = new Map();
    for (const x of e.marcas) if (x && x.id && !nuevas.has(x.id)) nuevas.set(x.id, deLaEnvoltura(x));
    const lista = [];
    const vistas = new Set();
    for (const m of d.marcas) {
      const x = nuevas.get(m.id);
      vistas.add(m.id);
      if (d.sucias.has(m.id)) {
        if (!x) {
          if (m.tipo === 'otra') { d.sucias.delete(m.id); continue; }   // de otro programa, borrada fuera: su comentario se pierde
          m.enPDF = false;   // borrada fuera: la de la Mesa vuelve
          lista.push(m);
          continue;
        }
        if (solo.has(m.id) || m.tipo === 'otra') {
          const comentario = m.comentario;
          ponerFoto(m, foto(x));
          m.comentario = comentario;
        }
        m.enPDF = true;
        lista.push(m);
        continue;
      }
      if (!x || d.borradas.has(m.id)) continue;   // del fichero y borrada fuera
      ponerFoto(m, foto(x));   // sin cambios en la Mesa: como está ahora en el fichero
      m.enPDF = true;
      lista.push(m);
    }
    for (const [id, x] of nuevas) if (!vistas.has(id) && !d.borradas.has(id)) lista.push(x);
    for (const id of [...d.borradas]) if (!nuevas.has(id)) d.borradas.delete(id);   // borrada aquí y fuera: nada que quitar
    d.marcas = lista;
    d.fichero = new Map([...nuevas].map(([id, x]) => [id, canon(foto(x))]));
    d.cambios = d.sucias.size > 0 || d.borradas.size > 0;
    if (elegida && !d.marcas.some((m) => m.id === elegida) && d.id === activo) { elegida = null; cerrarMenu(); }
    if (d.id === activo) pintar();
  }

  /** 0.54: lo que dice la línea de estado al recargar ({paginas, antes, sinGuardar, choques, perdidas}, evento «recargado») */
  function avisoRecarga(e) {
    const n = (k, uno, varios) => (k === 1 ? uno : `${k} ${varios}`);
    let t = 'El PDF ha cambiado fuera de la Mesa: recargado.';
    if (e.sinGuardar > 0) t += ' Tus marcas sin guardar siguen.';
    if (e.choques > 0) {
      t += ` ${n(e.choques, '1 marca cambiada también fuera se queda', 'marcas cambiadas también fuera se quedan')} como en la Mesa.`;
    }
    if (e.perdidas > 0) {
      t += ` ${n(e.perdidas, 'El comentario de 1 marca de otro programa, borrada fuera, se ha perdido',
        'comentarios de marcas de otro programa, borradas fuera, se han perdido')}.`;
    }
    if (e.paginas && e.antes && e.paginas !== e.antes) {
      t += ` Ahora tiene ${e.paginas} páginas (antes ${e.antes})${e.sinGuardar > 0 ? ': revisa tus marcas sin guardar' : ''}.`;
    }
    return t;
  }

  /** El recuadro de las líneas de la primera página de una marca o de lo seleccionado */
  function anclaDe(lineas) {
    const ls = (lineas || []).filter((l) => l.pagina === lineas[0].pagina);
    if (!ls.length) return null;
    const x0 = Math.min(...ls.map((l) => l.x)), y0 = Math.min(...ls.map((l) => l.y));
    const x1 = Math.max(...ls.map((l) => l.x + l.ancho)), y1 = Math.max(...ls.map((l) => l.y + l.alto));
    return { pagina: ls[0].pagina, x: x0, y: y0, ancho: x1 - x0, alto: y1 - y0 };
  }

  /** 0.50: dónde va el menú de una marca pulsada: encima del renglón pulsado y centrado donde se pulsó (el usuario,
   *  21/12/2026), para que quede junto al puntero sin tapar lo que se acaba de tocar. Sin el punto (lo manda el visor
   *  propio; el de Apple, no), encima de toda la marca, como antes */
  function anclaPulsada(m, e) {
    const p = e && e.punto;
    const ls = p && Number.isFinite(p.x) && Number.isFinite(p.y) ? (m.lineas || []).filter((l) => l.pagina === p.pagina) : [];
    if (!ls.length) return anclaDe(m.lineas);
    const lejos = (l) => (p.y < l.y ? l.y - p.y : p.y > l.y + l.alto ? p.y - l.y - l.alto : 0);
    const l = ls.reduce((a, b) => (lejos(b) < lejos(a) ? b : a));
    const x = Math.min(Math.max(p.x, l.x), l.x + l.ancho);
    return { pagina: p.pagina, x: x - 0.5, y: l.y, ancho: 1, alto: l.alto };
  }

  // el menú de lo seleccionado y el de una marca: botones como los de la paleta (los dibuja la envoltura)
  const B = (id, extra = {}) => ({ id, ...extra });
  function botonesDeSeleccion(s) {
    const xs = [B('resaltador', { modo: s.zona ? 'resaltar' : modo, color: colorPincel }), B('comentario'), B('agente'), B('|')];
    if (limpio(s.texto)) xs.push(B('copiar'));
    xs.push(B('recortar'), B('cuaderno', { apagado: true }));
    return xs;
  }
  function botonesDeMarca(m) {
    const xs = [];
    // en una marca, el resaltador solo despliega sus colores y modos: cambian los de la marca
    if (MODO[m.tipo]) xs.push(B('resaltador', { modo: MODO[m.tipo], color: PINCEL.includes(m.color) ? m.color : colorPincel, menu: true }), B('comentario'));
    else if (m.tipo === 'mensaje') xs.push(B('agente'));
    else if (m.tipo === 'texto') xs.push(B('editar'));   // su texto es lo que dice: escribir en él (0.11)
    else xs.push(B('comentario'));
    const mas = [];
    if (DE_LINEAS.includes(m.tipo)) { if (limpio(m.texto)) mas.push(B('copiar')); mas.push(B('recortar')); }
    if (mas.length) xs.push(B('|'), ...mas);
    xs.push(B('|'), B('borrar'));
    return xs;
  }
  function abrirMenu(botones, ancla) { if (ancla) pedir('mesaMenu', { mostrar: true, botones, ancla, modo, color: colorPincel }); }
  const cerrarMenu = () => pedir('mesaMenu', { mostrar: false });

  /** Fuera lo seleccionado y la marca elegida (también en el documento, salvo conEnvoltura false) */
  function olvidarSeleccion(conEnvoltura = true) {
    seleccion = null;
    elegida = null;
    if (conEnvoltura) pedir('mesaSeleccion');
  }

  /** Una marca nueva con lo seleccionado. apuntar false: la apunta en el historial su ventanita, al aceptarla (0.52: un
   *  comentario o un mensaje nuevos son un solo paso, con su resaltado) */
  async function crear(tipo, color, { apuntar = true } = {}) {
    const d = doc(), s = seleccion;
    if (!d || !s || s.doc !== d.id || !s.lineas || !s.lineas.length) return null;
    if (s.zona && (tipo === 'subrayado' || tipo === 'tachado')) tipo = 'resaltado';   // un recuadro (una figura) solo se resalta
    const m = { id: nuevoId(), tipo, color: tipo === 'mensaje' ? 'magenta' : color || colorPincel,
      lineas: s.lineas, texto: s.texto || '', comentario: '', zona: !!s.zona, enPDF: false };
    if (tipo === 'mensaje') m.temas = [];
    d.marcas.push(m);
    cambiada(d, m);
    olvidarSeleccion();
    await dibujar(d, m);
    if (apuntar) apuntarPaso(d, NOMBRE_TIPO[m.tipo] || 'Marcar', m.id, null, foto(m));
    pintar();
    return m;
  }

  /** callado: la marca era solo para su ventanita, que se ha cancelado (no se dice ni se apunta en el historial) */
  async function borrar(d, m, { callado = false } = {}) {
    if (editorTexto && editorTexto.m === m) cerrarEditorTexto();
    const antes = callado ? null : foto(m);
    await pedir('mesaQuitarMarca', { doc: d.id, marca: m.id });
    d.marcas = d.marcas.filter((x) => x !== m);
    d.sucias.delete(m.id);
    if (m.enPDF) d.borradas.add(m.id);
    d.cambios = d.sucias.size > 0 || d.borradas.size > 0;
    if (elegida === m.id) elegida = null;
    if (m.tipo === 'mensaje') ponerEnBandeja(d, m.id, null, false);   // también fuera de la bandeja (apartado, por si se deshace)
    if (!callado) apuntarPaso(d, 'Borrar', m.id, antes, null);
    cerrarMenu();
    pintar();
    if (!callado) decir(m.tipo === 'mensaje' ? 'Mensaje borrado (también de la bandeja).' : 'Marca borrada.');
  }

  /** Con algo seleccionado: la herramienta de la paleta, si se aplica a lo seleccionado; si no, el menú */
  function alSeleccionar() {
    const s = seleccion;
    if (herramienta === 'resaltador') { crear(TIPO[modo], colorPincel); return; }
    if (herramienta === 'comentario') { comentarSeleccion(); return; }
    if (herramienta === 'agente') { mensajeConSeleccion(); return; }
    abrirMenu(botonesDeSeleccion(s), s.ancla);
  }
  async function comentarSeleccion() {
    const m = await crear('resaltado', colorPincel, { apuntar: false });
    if (m) abrirDialogo('comentario', doc(), m, { nueva: true });
  }
  async function mensajeConSeleccion() {
    const m = await crear('mensaje', null, { apuntar: false });
    if (m) abrirDialogo('mensaje', doc(), m, { nueva: true });
  }

  /** El color y el modo del resaltador, recordados y en la paleta */
  function recordarResaltador() {
    guardado().poner('mesaColor', colorPincel);
    guardado().poner('mesaModo', modo);
    pedir('mesaHerramienta', { herramienta, modo, color: colorPincel });
  }

  /** Lo que se pulsa en el menú (evento «menu»; el submenú del resaltador trae su modo y su color) o con 1, 2, 3 y 4 */
  async function accion(a, extra = {}) {
    const d = doc();
    if (!d) return;
    const m = elegida ? d.marcas.find((x) => x.id === elegida) : null;
    const s = !m && seleccion && seleccion.doc === d.id ? seleccion : null;
    if (!m && !s) { cerrarMenu(); return; }
    if (a === 'resaltador' || PINCEL.includes(a)) {
      // lo elegido en el submenú (o con 1, 2, 3 y 4) pasa a ser el color o el modo del resaltador, como en Acrobat
      const c = PINCEL.includes(a) ? a : PINCEL.includes(extra.color) ? extra.color : null;
      const md = MODOS.includes(extra.modo) ? extra.modo : null;
      if (c) colorPincel = c;
      if (md) modo = md;
      if (c || md) recordarResaltador();
      if (m) {
        if (MODO[m.tipo]) {
          const tipo = md ? TIPO[md] : m.tipo, color = c || m.color;
          if (tipo !== m.tipo || color !== m.color) {
            const antes = foto(m);
            m.tipo = tipo;
            m.color = color;
            cambiada(d, m);
            await dibujar(d, m);
            apuntarPaso(d, tipo !== antes.tipo ? NOMBRE_TIPO[tipo] : 'Cambiar el color', m.id, antes, foto(m));
            pintar();
          }
        }
        elegida = null;
        cerrarMenu();
        return;
      }
      await crear(TIPO[modo], colorPincel);
      return;
    }
    switch (a) {
      case 'comentario':
        if (m) { cerrarMenu(); abrirDialogo('comentario', d, m); return; }
        await comentarSeleccion();
        return;
      case 'agente':
        if (m && m.tipo === 'mensaje') { cerrarMenu(); abrirDialogo('mensaje', d, m); } else if (s) await mensajeConSeleccion();
        return;
      case 'cuaderno': decir('Al cuaderno llega con los cuadernos (fase 3).'); return;
      case 'copiar': copiarConCita(d, m || s); return;
      case 'recortar': recortar(d, m || s); return;
      case 'borrar': if (m) borrar(d, m); return;
      case 'editar': if (m) abrirMarca(d, m); return;
      default:
    }
  }

  /** Abrir una nota o un cuadro de texto (doble clic, ↩ o Editar en su menú): escribir en el cuadro o la ventanita de la nota */
  function abrirMarca(d, m) {
    cerrarMenu();
    if (m.tipo === 'texto') escribirEncima(d, m, pulsadaUltima && pulsadaUltima.marca === m.id ? pulsadaUltima : {});
    else abrirDialogo(m.tipo === 'mensaje' ? 'mensaje' : 'comentario', d, m);
  }

  /** Una marca pulsada: su menú. Un cuadro de texto o una nota, como en una pizarra (0.11): un clic los elige (su contorno y su
   *  menú; se arrastran) y el doble clic escribe en el cuadro o abre la nota (con la herramienta Comentario, también un clic) */
  function pulsada(e) {
    const d = doc();
    const m = d && e.doc === d.id && d.marcas.find((x) => x.id === e.marca);
    if (!m) return;
    seleccion = null;
    elegida = m.id;
    pulsadaUltima = e;
    if ((m.tipo === 'texto' || m.tipo === 'nota') && (e.doble || (m.tipo === 'nota' && herramienta === 'comentario'))) { abrirMarca(d, m); return; }
    if (m.tipo === 'texto' || m.tipo === 'nota') {
      decir(m.tipo === 'texto'
        ? 'Cuadro de texto: arrástralo para moverlo, tira de su borde derecho para ensancharlo y haz doble clic (o ↩) para escribir.'
        : m.comentario ? `Nota: ${corta(m.comentario, 160)}` : 'Nota vacía: doble clic (o ↩) para escribirla; arrástrala para moverla.');
      abrirMenu(botonesDeMarca(m), anclaPulsada(m, e));
      if (vistaActual() === 'marcas') pintar();
      return;
    }
    if (e.doble) { abrirMarca(d, m); return; }   // doble clic en un resaltado, un subrayado, un tachado o un mensaje: su comentario (0.12)
    if (herramienta === 'comentario' && m.tipo !== 'mensaje') { cerrarMenu(); abrirDialogo('comentario', d, m); return; }
    if (m.tipo === 'mensaje' && herramienta === 'agente') { cerrarMenu(); abrirDialogo('mensaje', d, m); return; }
    if (m.comentario) decir(`${m.tipo === 'mensaje' ? 'Mensaje para un agente' : 'Comentario'}: ${corta(m.comentario, 160)}`);
    abrirMenu(botonesDeMarca(m), anclaPulsada(m, e));
    if (vistaActual() === 'marcas') pintar();
  }

  /** Un clic con la herramienta Comentario fuera del texto: una nota, con su ventanita para escribirla */
  async function nuevaNota(e) {
    const d = doc();
    if (!d || e.doc !== d.id) return;
    const m = { id: nuevoId(), tipo: 'nota', color: colorPincel, lineas: [{ pagina: e.pagina, x: e.x, y: e.y, ancho: 0, alto: 0 }],
      texto: '', comentario: '', enPDF: false };
    d.marcas.push(m);
    cambiada(d, m);
    await dibujar(d, m);
    pantallaUltima = e.pantalla || null;
    abrirDialogo('comentario', d, m, { nueva: true });
    pintar();
  }

  /** Copiar con la cita: «texto» (AUTORES, año, p. N), con lo que dice el nombre del fichero («Título -- AUTORES (año)») */
  function citaDe(d, pagina) {
    const t = temaDe(d.datos);
    if (t) return `(Tema ${t}, p. ${pagina})`;
    const m = /^(.*?)\s+--\s+(.+?)\s*\((\d{4}[a-z]?)\)\s*$/.exec(d.nombre || d.titulo || '');
    return m ? `(${m[2].trim()}, ${m[3]}, p. ${pagina})` : `(${d.titulo}, p. ${pagina})`;
  }
  async function copiarConCita(d, x) {
    const texto = limpio(x.texto);
    cerrarMenu();
    if (!texto) { decir('Ahí no hay texto que copiar: para una figura, Recortar.'); return; }
    const pagina = (x.lineas && x.lineas[0] && x.lineas[0].pagina) || d.pagina;
    const r = await pedir('mesaPortapapeles', { texto: `«${texto}» ${citaDe(d, pagina)}` });
    if (r) decir('Copiado con la cita.');
  }

  /** Recortar: la zona (o lo seleccionado, con un poco de margen) como imagen al portapapeles. La envoltura la deja marcada y
   *  enseña la tarjeta del recorte mientras la imagen siga en el portapapeles */
  async function recortar(d, x) {
    cerrarMenu();
    const z = anclaDe(x.lineas);
    if (!z) return;
    const margen = x.zona ? 0 : 3;
    const r = await pedir('mesaRecortar', { doc: d.id, pagina: z.pagina, x: z.x - margen, y: z.y - margen, ancho: z.ancho + 2 * margen, alto: z.alto + 2 * margen });
    seleccion = null;
    elegida = null;
    if (r) decir('Recorte copiado como imagen: pégalo en GoodNotes o donde quieras.');
  }

  /** Un botón de la paleta (evento «herramienta»; el submenú del resaltador trae su modo y su color): elige la herramienta; la que
   *  ya estaba elegida vuelve a Seleccionar */
  function botonPaleta(b, e = {}) {
    if (!HERRAMIENTAS.includes(b)) return;
    if (b === 'resaltador' && (MODOS.includes(e.modo) || PINCEL.includes(e.color))) {
      if (MODOS.includes(e.modo)) modo = e.modo;
      if (PINCEL.includes(e.color)) colorPincel = e.color;
      herramienta = 'resaltador';
    } else herramienta = herramienta === b && b !== 'seleccionar' ? 'seleccionar' : b;
    ponerHerramienta();
  }
  /** Las herramientas de un solo uso (Comentario, Texto, Recortar y Agente) vuelven a Seleccionar en cuanto se usan, como en
   *  Acrobat; el Resaltador se queda puesto (0.12, el usuario: «Cuando realizo el recorte, debería cambiar de nuevo al cursor…
   *  Al igual que con el resto, salvo con subrayador») */
  function trasUsar(h) {
    if (herramienta !== h || h === 'resaltador' || h === 'seleccionar') return;
    herramienta = 'seleccionar';
    ponerHerramienta();
  }
  function ponerHerramienta() {
    pedir('mesaHerramienta', { herramienta, modo, color: colorPincel });
    guardado().poner('mesaColor', colorPincel);
    guardado().poner('mesaModo', modo);
    decir(AYUDAS[herramienta]());
    // con algo ya seleccionado, la herramienta se le aplica (como en Acrobat)
    if (seleccion && ['resaltador', 'comentario', 'agente'].includes(herramienta)) { cerrarMenu(); alSeleccionar(); }
  }

  /** Guarda en el mismo PDF lo cambiado (⌘S): lo añade al final del fichero, como Acrobat (TCEE.swift → scripts/mesa_guardar.py) */
  /** Una marca como la pide guardar la envoltura (mesa_guardar.py) */
  const paraGuardar = (m) => ({ id: m.id, tipo: m.tipo, color: hexDe(m), lineas: m.lineas, comentario: contenido(m),
    texto: m.tipo === 'texto' ? m.texto : '', tamano: m.tamano || 0 });

  async function guardar(d = doc()) {
    if (!d) return false;
    if (!guarda()) {
      decir('De prueba: con el visor de Apple, las marcas aún no se guardan en el PDF. Con el visor propio (Ajustes › Mesa), ⌘S las guarda en una copia junto al original.');
      return false;
    }
    if (d.guardando) { decir('Ya se están guardando sus marcas: espera un momento.'); return false; }
    if (!d.cambios) { decir('No hay cambios que guardar.'); return true; }
    const poner = d.marcas.filter((m) => d.sucias.has(m.id)).map(paraGuardar);
    const quitar = [...d.borradas];
    // 0.50: lo que se manda, para saber después qué se cambió mientras se guardaba (eso sigue sin guardar, también en el
    // diario del visor propio: DiarioMarcas.trasGuardar)
    const enviadas = new Map(poner.map((x) => [x.id, JSON.stringify(x)]));
    // 0.52: y cómo queda cada una en el fichero si se guarda bien (para deshacer después de guardar)
    const fotos = new Map(d.marcas.filter((m) => d.sucias.has(m.id)).map((m) => [m.id, canon(foto(m))]));
    decir('Guardando las marcas…');
    d.guardando = true;
    let r;
    try {
      r = await pedir('mesaGuardar', { doc: d.id, poner, quitar }, 320000);
    } finally {
      d.guardando = false;
    }
    if (!r) return false;
    for (const [id, f] of fotos) d.fichero.set(id, f);
    for (const id of quitar) d.fichero.delete(id);
    for (const m of d.marcas) {
      const f = enviadas.get(m.id);
      if (f === undefined) continue;
      m.enPDF = true;
      if (JSON.stringify(paraGuardar(m)) === f) d.sucias.delete(m.id);
    }
    for (const id of enviadas.keys()) if (!d.marcas.some((m) => m.id === id)) d.borradas.add(id);   // guardada y borrada mientras tanto
    for (const id of quitar) d.borradas.delete(id);
    d.cambios = d.sucias.size > 0 || d.borradas.size > 0;
    if (r.copia && r.ruta) {
      // 0.50, de prueba: se ha guardado en una copia junto al original (que no se toca) y la pestaña es ahora la copia, como
      // tras «Guardar como»; el título lo dice y los mensajes de la bandeja apuntan a ella
      const tema = d.datos && temaDe(d.datos);
      const sufijo = / \(copia Mesa(?: \d+)?\)$/.exec(r.titulo || '');
      d.ruta = r.ruta;
      d.datos = null;
      d.nombre = r.titulo || d.nombre;
      d.titulo = tema ? `${d.titulo}${sufijo ? sufijo[0] : ' (copia Mesa)'}` : (r.titulo || d.titulo);
      if (window.Bandeja) for (const m of d.marcas) if (m.tipo === 'mensaje' && window.Bandeja.lista().some((x) => x.id === m.id)) aLaBandeja(d, m);
      recordarAbiertos();
    }
    const donde = r.copia ? `en «${r.titulo}.pdf», junto al original, que no se ha tocado` : 'en el PDF';
    decir(r.incremental === false ? `Guardado ${donde} (entero: estaba dañado y se ha reparado).`
      : `Guardado ${donde}.${d.cambios ? ' Lo cambiado mientras se guardaba sigue sin guardar.' : ''}`);
    pintar();
    return true;
  }

  // ---------------------------------------------------------------- deshacer y rehacer (0.52)
  // Cada pestaña lleva su historial (d.historial): cada paso, un cambio de una marca (hacerla, cambiarla, moverla o borrarla),
  // con cómo estaba antes y cómo quedó (fotos de la marca; null: no estaba). ⌘Z y ⇧⌘Z, y Edición › Deshacer y Rehacer con el
  // nombre del paso, lo recorren. Guardar no lo borra (a diferencia de Acrobat; el usuario, 22/12/2026): deshacer lo guardado
  // vuelve a dejar cambios sin guardar, y una marca del PDF que vuelve justo a como está en el fichero (d.fichero) deja de
  // contar como cambiada (la envoltura la pinta otra vez como allí: mesaRestaurarMarca). Escribiendo en un campo (un
  // comentario, un cuadro de texto, el buscador), ⌘Z deshace lo escrito, como siempre. Solo con el visor propio, como ⌘S.
  // Hasta 500 pasos por pestaña; al cerrarla, se pierden
  const LIMITE_PASOS = 500;
  const NOMBRE_TIPO = { resaltado: 'Resaltar', subrayado: 'Subrayar', tachado: 'Tachar', mensaje: 'Nuevo mensaje' };
  const enBandeja = (id) => !!(window.Bandeja && window.Bandeja.lista().some((x) => x.id === id));
  /** Cómo está una marca: todo lo suyo salvo la versión de su dibujo y si ya está en el PDF (eso lo dice d.fichero) y, si es un
   *  mensaje, si está en la bandeja de los agentes */
  function foto(m) {
    if (!m) return null;
    const { version, enPDF, ...resto } = m;
    const f = JSON.parse(JSON.stringify(resto));
    if (m.tipo === 'mensaje' && enBandeja(m.id)) f.bandeja = true;
    return f;
  }
  /** Una foto como texto, con las claves en orden, para compararlas */
  const canon = (x) => JSON.stringify(x === undefined ? null : x, (k, v) => (v && typeof v === 'object' && !Array.isArray(v)
    ? Object.fromEntries(Object.keys(v).sort().map((c) => [c, v[c]])) : v));

  /** Un paso más en el historial de la pestaña, si cambia algo; lo que se podía rehacer se va, como en el Mac */
  function apuntarPaso(d, nombre, id, antes, despues) {
    if (!d || !d.historial || canon(antes) === canon(despues)) return;
    const h = d.historial;
    h.atras.push({ nombre, id, antes, despues });
    if (h.atras.length > LIMITE_PASOS) h.atras.splice(0, h.atras.length - LIMITE_PASOS);
    h.adelante.length = 0;
    publicarHistorial();
  }

  /** Deja una marca como dice una foto (la misma marca: quien la tenga a mano la sigue teniendo) */
  function ponerFoto(m, f) {
    for (const k of Object.keys(m)) if (k !== 'id' && k !== 'version') delete m[k];
    const { bandeja, ...resto } = JSON.parse(JSON.stringify(f));
    Object.assign(m, resto);
  }

  /** El mensaje de una marca, en la bandeja de los agentes o fuera (quiere), como dice la foto. Al quitarlo se aparta tal cual
   *  estaba (también si ya se le dio a un agente), para volver a ponerlo así si se deshace */
  function ponerEnBandeja(d, id, m, quiere) {
    if (!window.Bandeja) return;
    const ahora = window.Bandeja.lista().find((x) => x.id === id);
    if (!m || m.tipo !== 'mensaje' || !quiere) {
      if (ahora) { d.apartados.set(id, ahora); window.Bandeja.quitar(id); }
      return;
    }
    if (!ahora && d.apartados.has(id)) window.Bandeja.poner(d.apartados.get(id));
    aLaBandeja(d, m);
  }

  /** Deja la marca id como dice la foto f (null: fuera), en la página y en la envoltura. true si se ha podido; 'otra' si es
   *  de otro programa y ya no está en el fichero (se quitó al guardar: no se puede volver a hacer); false si la envoltura
   *  no ha podido */
  async function ponerEstado(d, id, f) {
    const m = d.marcas.find((x) => x.id === id) || null;
    if (!f) {
      if (m && !(await pedir('mesaQuitarMarca', { doc: d.id, marca: id }))) return false;
      d.marcas = d.marcas.filter((x) => x.id !== id);
      if (elegida === id) elegida = null;
      d.sucias.delete(id);
      if (d.fichero.has(id)) d.borradas.add(id); else d.borradas.delete(id);
      ponerEnBandeja(d, id, null, false);
    } else {
      if (f.tipo === 'otra' && !d.fichero.has(id)) return 'otra';
      const x = m || { id };
      ponerFoto(x, f);
      x.enPDF = d.fichero.has(id);
      if (!m) d.marcas.push(x);
      d.borradas.delete(id);
      let bien;
      if (d.fichero.get(id) === canon(f)) {
        // justo como en el fichero: ya no cuenta como cambiada, y la envoltura la pinta como allí
        d.sucias.delete(id);
        x.version = (x.version || 0) + 1;   // lo que conteste un dibujo de antes ya no vale
        bien = !!(await pedir('mesaRestaurarMarca', { doc: d.id, marca: id }));
      } else {
        d.sucias.add(id);
        bien = await dibujar(d, x);
      }
      d.cambios = d.sucias.size > 0 || d.borradas.size > 0;
      if (!bien) return false;
      ponerEnBandeja(d, id, x, !!f.bandeja);
    }
    d.cambios = d.sucias.size > 0 || d.borradas.size > 0;
    return true;
  }

  /** ¿Le toca a la Mesa ⌘Z? Con un documento a la vista, el visor propio (como ⌘S) y sin escribir en ningún campo ni nada encima */
  function puedeDeshacer() {
    if (!raiz || !raiz.isConnected || !doc() || !guarda() || dialogo || editorTexto) return false;
    if (window.Comandos && window.Comandos.capaEncima && window.Comandos.capaEncima()) return false;
    const a = document.activeElement;
    return !(a && a.matches && a.matches('input, textarea, select, [contenteditable="true"]'));
  }

  let deshaciendo = false;   // un paso a la vez
  /** Deshace (o rehace) el último paso de la pestaña a la vista y lo enseña */
  async function deshacer(rehacer = false) {
    const d = doc();
    if (!d || deshaciendo) return;
    const verbo = rehacer ? 'rehacer' : 'deshacer';
    if (d.guardando) { decir(`Espera a que acaben de guardarse las marcas para ${verbo}.`); return; }
    const h = d.historial;
    const paso = (rehacer ? h.adelante : h.atras).pop();
    if (!paso) { decir(`No hay nada que ${verbo}.`); publicarHistorial(); return; }
    deshaciendo = true;
    let hecho = false;
    try {
      olvidarSeleccion();
      cerrarMenu();
      hecho = await ponerEstado(d, paso.id, rehacer ? paso.despues : paso.antes);
    } finally {
      deshaciendo = false;
    }
    if (!docs.includes(d)) return;
    if (hecho !== true) {
      // el paso se va (no se puede deshacer ni rehacer): el siguiente ⌘Z sigue con el de antes
      decir(hecho === 'otra'
        ? `No se puede ${verbo} «${paso.nombre}»: esa marca, de otro programa, ya se quitó del PDF al guardar.`
        : `No se ha podido ${verbo} «${paso.nombre}».`);
      pintar();
      return;
    }
    (rehacer ? h.atras : h.adelante).push(paso);
    pintar();
    destacarPaso(d, paso);
    decir(`${rehacer ? 'Rehecho' : 'Deshecho'}: ${paso.nombre}.`);
  }

  /** Lo deshecho o rehecho, a la vista: si no se ve, la Mesa va a ello, y la marca, si sigue, lleva su contorno un momento */
  function destacarPaso(d, paso) {
    const m = d.marcas.find((x) => x.id === paso.id);
    const f = m || paso.antes || paso.despues;   // si ya no está, adonde estaba
    const z = f && f.lineas && f.lineas.length ? anclaDe(f.lineas) : null;
    if (!z || !nativo()) return;
    window.Nativo.pedir('mesaDestacar', { doc: d.id, marca: m ? m.id : '', pagina: z.pagina, x: z.x, y: z.y, ancho: z.ancho, alto: z.alto })
      .catch(() => {});
  }

  let historialPublicado = '';
  /** Lo que se puede deshacer y rehacer, a la envoltura, cuando cambia: Edición › Deshacer y Rehacer llevan su nombre
   *  (TCEE.swift, Delegado.validateMenuItem); si no le toca a la Mesa, deshacen lo escrito, como siempre */
  function publicarHistorial() {
    if (!nativo()) return;
    const d = doc();
    const activa = puedeDeshacer();
    const ultimo = (xs) => (activa && xs.length ? xs[xs.length - 1].nombre : '');
    const e = { activo: activa, deshacer: d ? ultimo(d.historial.atras) : '', rehacer: d ? ultimo(d.historial.adelante) : '' };
    const clave = JSON.stringify(e);
    if (clave === historialPublicado) return;
    historialPublicado = clave;
    window.Nativo.pedir('mesaHistorial', e).catch(() => {});
  }
  // escribir en un campo, o dejar de hacerlo, cambia a quién le toca ⌘Z (y lo que dice el menú)
  document.addEventListener('focusin', () => publicarHistorial());
  document.addEventListener('focusout', () => setTimeout(publicarHistorial, 0));

  /** Edición › Deshacer y Rehacer del menú de la app (TCEE.swift, Delegado.deshacerMenu): true si lo hace la Mesa; false si no
   *  le toca (fuera de la Mesa, escribiendo en un campo…): entonces la envoltura deshace lo escrito, como siempre */
  function desdeMenu(rehacer) {
    if (!puedeDeshacer()) return false;
    deshacer(rehacer);
    return true;
  }

  // ---------------------------------------------------------------- escribir en la página (herramienta Texto, 0.10)
  // Como «Escribir texto» de Acrobat: un cuadro sin fondo encima del documento, con la misma letra y tamaño que tendrá en el PDF, y
  // una barrita para moverlo, cambiar el tamaño de la letra y borrarlo. Mientras se escribe, la vista nativa pasa por debajo (el
  // documento se sigue viendo) y, si el cuadro ya estaba, se esconde en el PDF. Termina con un clic fuera, Esc o ⌘↩.
  const PAPELERA = '<svg viewBox="0 0 16 16" width="13" height="13" aria-hidden="true"><path d="M3 4.5h10M6.5 4.5V3h3v1.5M4.5 4.5l.6 8.5h5.8l.6-8.5" fill="none" stroke="currentColor" stroke-width="1.3" stroke-linecap="round" stroke-linejoin="round"/></svg>';
  const ASA = '<svg viewBox="0 0 16 16" width="12" height="12" aria-hidden="true"><g fill="currentColor"><circle cx="6" cy="4" r="1.1"/><circle cx="10" cy="4" r="1.1"/><circle cx="6" cy="8" r="1.1"/><circle cx="10" cy="8" r="1.1"/><circle cx="6" cy="12" r="1.1"/><circle cx="10" cy="12" r="1.1"/></g></svg>';

  /** Un clic con la herramienta Texto: un cuadro nuevo, con su esquina de arriba a la izquierda donde se hizo clic */
  function escribirEn(e) {
    const d = doc();
    if (!d || e.doc !== d.id) return;
    olvidarSeleccion(false);
    abrirEditorTexto(d, null, { pagina: e.pagina, x: e.x, y: e.y }, Number(e.escala) || 1, e.pantalla || { x: 40, y: 40 });
  }

  /** Un cuadro de texto que ya estaba: se escribe encima, en su sitio */
  function escribirEncima(d, m, e) {
    const c = e.caja || anclaDe(m.lineas);
    if (!c) return;
    const p = e.pantallaMarca && e.pantallaMarca.ancho != null ? e.pantallaMarca : null;
    const escala = Number(e.escala) || 1;
    pedir('mesaOcultarMarca', { doc: d.id, marca: m.id, ocultar: true });
    abrirEditorTexto(d, m, { pagina: c.pagina, x: c.x, y: c.y + c.alto }, escala, p || { x: 40, y: 40 });
  }

  function abrirEditorTexto(d, m, lugar, escala, pantalla) {
    cerrarEditorTexto();
    const el = document.createElement('div');
    el.className = 'mesa-escribir';
    el.innerHTML = `<div class="mesa-escribir-barra" role="toolbar" aria-label="Cuadro de texto">
        <button type="button" class="mesa-escribir-asa" data-esc="mover" title="Arrastra para moverlo" aria-label="Mover el cuadro">${ASA}</button>
        <button type="button" data-esc="menos" title="Letra más pequeña" aria-label="Letra más pequeña">A<span aria-hidden="true">−</span></button>
        <button type="button" data-esc="mas" title="Letra más grande" aria-label="Letra más grande">A<span aria-hidden="true">+</span></button>
        <span class="mesa-escribir-tam" aria-live="polite"></span>
        <button type="button" data-esc="borrar" title="Borrar el texto" aria-label="Borrar el texto">${PAPELERA}</button>
      </div>
      <textarea class="mesa-escribir-texto" rows="1" placeholder="Introduce el texto aquí" aria-label="Texto en la página" spellcheck="false" autocorrect="off"></textarea>`;
    document.body.appendChild(el);
    const g = { d, m, lugar: { ...lugar }, escala, tamano: (m && m.tamano) || guardado().leer('mesaTamTexto', 12), ancho: (m && m.ancho) || 0,
      el, inicio: { ...pantalla }, movido: false };
    editorTexto = g;
    const area = el.querySelector('textarea');
    area.value = m ? m.texto : '';
    g.fuera = (ev) => { if (editorTexto === g && !el.contains(ev.target)) terminarTexto(); };
    document.addEventListener('mousedown', g.fuera, true);
    el.addEventListener('input', () => medirTexto(g));
    el.addEventListener('keydown', (ev) => {
      if (ev.key === 'Escape' || (ev.key === 'Enter' && (ev.metaKey || ev.ctrlKey))) { ev.preventDefault(); ev.stopPropagation(); terminarTexto(); }
    });
    el.addEventListener('click', (ev) => {
      const b = ev.target.closest('[data-esc]');
      if (!b || b.dataset.esc === 'mover') return;
      if (b.dataset.esc === 'borrar') { borrarTexto(); return; }
      const k = TAMANOS.indexOf(g.tamano);
      const i = k < 0 ? TAMANOS.findIndex((t) => t >= g.tamano) : k;
      g.tamano = TAMANOS[Math.max(0, Math.min(TAMANOS.length - 1, (i < 0 ? TAMANOS.length - 1 : i) + (b.dataset.esc === 'mas' ? 1 : -1)))];
      guardado().poner('mesaTamTexto', g.tamano);
      medirTexto(g);
      area.focus();
    });
    el.querySelector('[data-esc="mover"]').addEventListener('mousedown', (ev) => moverTexto(ev, g));
    colocarEditorTexto(g);
    medirTexto(g);
    programarMarco();   // la vista nativa, por debajo
    area.focus();
    area.setSelectionRange(area.value.length, area.value.length);
    publicarHistorial();   // 0.52: escribiendo en el cuadro, ⌘Z deshace lo escrito
  }

  /** Donde está el cuadro en el hueco (de arriba a la izquierda): la barrita, encima */
  function colocarEditorTexto(g) {
    const h = raiz && raiz.querySelector('.mesa-hueco');
    const hueco = h ? h.getBoundingClientRect() : { left: 0, top: 0 };
    g.el.style.left = `${Math.round(hueco.left + g.inicio.x)}px`;
    g.el.style.top = `${Math.round(hueco.top + g.inicio.y)}px`;
  }

  /** La letra del cuadro (Helvetica, como en el PDF) y su tamaño en pantalla, que crece con lo escrito: hasta 300 puntos de ancho
   *  (o el ancho que ya tenía) y, a partir de ahí, en varias líneas */
  function medirTexto(g) {
    const area = g.el.querySelector('textarea');
    const px = g.tamano * g.escala;
    area.style.fontSize = `${px}px`;
    area.style.padding = `${2 * g.escala}px`;
    g.el.querySelector('.mesa-escribir-tam').textContent = `${g.tamano} pt`;
    const maximo = (g.ancho || 300) * g.escala;
    const lienzo = medirTexto.lienzo || (medirTexto.lienzo = document.createElement('canvas'));
    const ctx = lienzo.getContext('2d');
    ctx.font = `${px}px Helvetica, Arial, sans-serif`;
    const lineas = (area.value || area.placeholder).split('\n');
    const ancho = Math.max(...lineas.map((l) => ctx.measureText(l || ' ').width));
    area.style.width = `${Math.ceil(g.ancho ? maximo : Math.min(maximo, ancho + 6 * g.escala) + 2)}px`;
    area.style.height = 'auto';
    area.style.height = `${area.scrollHeight}px`;
  }

  /** Arrastrar por el asa: el cuadro se mueve en la página (lo que se mueve en pantalla, entre el zoom; la página va hacia arriba) */
  function moverTexto(ev, g) {
    ev.preventDefault();
    const x0 = ev.clientX, y0 = ev.clientY, ini = { ...g.inicio };
    const mover = (e) => {
      g.inicio = { x: ini.x + e.clientX - x0, y: ini.y + e.clientY - y0 };
      colocarEditorTexto(g);
    };
    const soltar = (e) => {
      document.removeEventListener('mousemove', mover, true);
      document.removeEventListener('mouseup', soltar, true);
      const dx = e.clientX - x0, dy = e.clientY - y0;
      if (dx || dy) {
        g.lugar.x += dx / g.escala;
        g.lugar.y -= dy / g.escala;
        g.movido = true;
      }
      g.el.querySelector('textarea').focus();
    };
    document.addEventListener('mousemove', mover, true);
    document.addEventListener('mouseup', soltar, true);
  }

  function cerrarEditorTexto() {
    const g = editorTexto;
    if (!g) return null;
    editorTexto = null;
    document.removeEventListener('mousedown', g.fuera, true);
    g.el.remove();
    programarMarco();
    publicarHistorial();
    return g;
  }

  /** Lo escrito, al PDF: un cuadro nuevo, el de antes cambiado o, si se ha quedado vacío, borrado */
  async function terminarTexto() {
    const g = cerrarEditorTexto();
    if (!g) return;
    trasUsar('texto');
    const texto = g.el.querySelector('textarea').value.replace(/\s+$/, '');
    const { d } = g;
    let m = g.m;
    if (m) await pedir('mesaOcultarMarca', { doc: d.id, marca: m.id, ocultar: false });
    elegida = null;
    if (!docs.includes(d)) return;
    if (!texto.trim()) { if (m) await borrar(d, m); return; }
    if (m && texto === m.texto && g.tamano === m.tamano && !g.movido) return;
    const antes = foto(m);   // 0.52: null, un cuadro nuevo
    if (!m) {
      m = { id: nuevoId(), tipo: 'texto', color: TINTA, texto: '', comentario: '', enPDF: false };
      d.marcas.push(m);
    }
    m.texto = texto;
    m.tamano = g.tamano;
    m.lineas = [{ pagina: g.lugar.pagina, x: g.lugar.x, y: g.lugar.y, ancho: g.ancho || 0, alto: 0 }];
    cambiada(d, m);
    await dibujar(d, m);
    apuntarPaso(d, antes ? 'Escribir' : 'Nuevo cuadro de texto', m.id, antes, foto(m));
    pintar();
  }

  async function borrarTexto() {
    const g = cerrarEditorTexto();
    if (!g) return;
    trasUsar('texto');
    if (g.m) await borrar(g.d, g.m);
  }

  // ---------------------------------------------------------------- la ventanita: comentario, mensaje para un agente y cerrar sin guardar
  const PISTAS = {
    comentario: 'Tu comentario',
    mensaje: 'Pensamientos, órdenes o lo que quieras que sepa o haga un agente',
  };

  /** modo: 'comentario' | 'mensaje'. m: la marca. nueva: la marca se acaba de crear para esto, y Cancelar la quita */
  function abrirDialogo(modoDlg, d, m, { nueva = false } = {}) {
    cerrarDialogo();
    const el = document.createElement('div');
    el.className = 'mesa-dlg-fondo';
    const esNota = m.tipo === 'nota';
    const titulo = modoDlg === 'mensaje' ? 'Mensaje para un agente' : esNota ? (m.comentario ? 'Nota' : 'Nueva nota') : m.comentario ? 'Comentario' : 'Nuevo comentario';
    const cita = limpio(m.texto) ? `<blockquote class="mesa-dlg-cita" style="--marca:${hexDe(m)}">${esc(corta(limpio(m.texto), 240))}</blockquote>` : '';
    const quitar = nueva ? '' : modoDlg === 'mensaje' ? 'Borrar el mensaje' : esNota ? 'Borrar la nota' : m.comentario ? 'Quitar el comentario' : '';
    el.innerHTML = `<section class="mesa-dlg" role="dialog" aria-modal="true" aria-labelledby="mesa-dlg-titulo" data-modo="${modoDlg}">
      <h2 id="mesa-dlg-titulo">${titulo}</h2>${cita}
      <textarea rows="4" placeholder="${esc(PISTAS[modoDlg])}" aria-label="${esc(PISTAS[modoDlg])}" spellcheck="false" autocorrect="off">${esc(m.comentario || '')}</textarea>
      ${modoDlg === 'mensaje' ? `<div class="mesa-dlg-tema">
        <p class="mesa-dlg-rotulo" id="mesa-dlg-rotulo">Vincúlalo a temas o a otros documentos (si quieres)</p>
        <div class="mesa-dlg-chips" role="group" aria-labelledby="mesa-dlg-rotulo"></div>
        <input type="search" class="mesa-dlg-buscar" placeholder="Otro tema: número o palabras del título" aria-label="Buscar otro tema" spellcheck="false" autocorrect="off">
        <ul class="mesa-dlg-lista" role="listbox" aria-label="Temas" hidden></ul>
      </div>
      <p class="mesa-dlg-nota">No se ejecuta nada: queda en la bandeja hasta que se lo des a un agente, desde su panel (en el editor, el botón Agente).</p>` : ''}
      <p class="mesa-dlg-aviso" aria-live="polite"></p>
      <footer>${quitar ? `<button type="button" class="mesa-boton mesa-dlg-quitar" data-dlg="quitar">${quitar}</button>` : ''}<span class="mesa-dlg-hueco"></span>
        <button type="button" class="mesa-boton" data-dlg="cancelar">Cancelar</button>
        <button type="button" class="mesa-boton mesa-dlg-principal" data-dlg="guardar" title="⌘↩">${modoDlg === 'mensaje' ? 'A la bandeja' : 'Guardar'}</button></footer>
    </section>`;
    document.body.appendChild(el);
    const vinculos = new Set([...(m.temas || []).map((c) => `tema:${c}`), ...(m.docs || []).map((r) => `doc:${r}`)]);
    if (modoDlg === 'mensaje' && nueva && !vinculos.size) { const t = temasPropuestos(d)[0]; if (t && temaDe(d.datos) === t) vinculos.add(`tema:${t}`); }
    dialogo = { modo: modoDlg, d, m, nueva, vinculos, el };
    if (modoDlg === 'mensaje') pintarVinculos();
    el.addEventListener('click', clicDialogo);
    el.addEventListener('input', (ev) => { if (ev.target.matches('.mesa-dlg-buscar')) buscarTemaDialogo(ev.target.value); });
    el.addEventListener('keydown', teclaDialogo);
    colocarDialogo();
    const area = el.querySelector('textarea');
    area.focus();
    area.setSelectionRange(area.value.length, area.value.length);
    publicarHistorial();   // 0.52: escribiendo en ella, ⌘Z deshace lo escrito
  }

  function cerrarDialogo() {
    if (!dialogo) return;
    dialogo.el.remove();
    dialogo = null;
    trasUsar('comentario');   // la nota o el comentario ya están: la herramienta vuelve a Seleccionar
    trasUsar('agente');
    if (document.activeElement && document.activeElement !== document.body && !document.activeElement.isConnected) document.body.focus();
    publicarHistorial();
  }

  /** Junto a lo seleccionado (debajo o, si no cabe, encima), dentro de la ventana; si no se sabe dónde, en medio del documento */
  function colocarDialogo() {
    if (!dialogo) return;
    const caja = dialogo.el.querySelector('.mesa-dlg');
    const h = raiz && raiz.querySelector('.mesa-hueco');
    const hueco = h ? h.getBoundingClientRect() : { left: 0, top: 0, width: window.innerWidth, height: window.innerHeight };
    const w = caja.offsetWidth, alto = caja.offsetHeight;
    const p = pantallaUltima;
    let left, top;
    if (p) {
      left = hueco.left + p.x;
      top = hueco.top + p.y + (p.alto || 0) + 10;
      if (top + alto > window.innerHeight - 12) top = hueco.top + p.y - alto - 10;
    } else {
      left = hueco.left + (hueco.width - w) / 2;
      top = hueco.top + Math.max(24, (hueco.height - alto) / 3);
    }
    caja.style.left = `${Math.round(Math.min(Math.max(12, left), window.innerWidth - w - 12))}px`;
    caja.style.top = `${Math.round(Math.min(Math.max(12, top), window.innerHeight - alto - 12))}px`;
  }

  function avisoDialogo(t) { const a = dialogo && dialogo.el.querySelector('.mesa-dlg-aviso'); if (a) a.textContent = t; }

  function clicDialogo(ev) {
    const b = ev.target.closest('[data-dlg], [data-vinculo]');
    if (!b || !dialogo) return;
    if (b.dataset.vinculo) { alternarVinculo(b.dataset.vinculo); return; }
    if (b.dataset.dlg === 'guardar') aceptarDialogo();
    else if (b.dataset.dlg === 'cancelar') cancelarDialogo();
    else if (b.dataset.dlg === 'quitar') quitarDesdeDialogo();
    else if (dialogo.cerrar) dialogo.cerrar(b.dataset.dlg);
  }

  function teclaDialogo(ev) {
    if (ev.key === 'Escape') { ev.preventDefault(); ev.stopPropagation(); cancelarDialogo(); return; }
    if (ev.key === 'Enter' && (ev.metaKey || ev.ctrlKey)) { ev.preventDefault(); ev.stopPropagation(); aceptarDialogo(); return; }
    if (ev.key === 'Enter' && ev.target.matches('.mesa-dlg-buscar')) {
      ev.preventDefault();
      const primero = dialogo && dialogo.el.querySelector('.mesa-dlg-lista [data-vinculo]');
      if (primero) alternarVinculo(primero.dataset.vinculo, true);
    }
  }

  async function aceptarDialogo() {
    const g = dialogo;
    if (!g || g.modo === 'cerrar') return;
    const texto = g.el.querySelector('textarea').value.trim();
    const { d, m } = g;
    // 0.52: para deshacerlo. Lo nuevo (una nota, o lo seleccionado con su comentario o su mensaje) es un solo paso
    const antes = g.nueva ? null : foto(m);
    if (g.modo === 'mensaje') {
      if (!texto) { avisoDialogo('Escribe el mensaje: lo que quieras que sepa o haga el agente.'); return; }
      m.comentario = texto;
      m.temas = [...g.vinculos].filter((k) => k.startsWith('tema:')).map((k) => k.slice(5));
      m.docs = [...g.vinculos].filter((k) => k.startsWith('doc:')).map((k) => k.slice(4));
      cerrarDialogo();
      cambiada(d, m);
      await dibujar(d, m);
      if (m.temas.length) guardado().poner('mesaTemasRecientes', [...m.temas, ...guardado().leer('mesaTemasRecientes', []).filter((c) => !m.temas.includes(c))].slice(0, 6));
      const en = aLaBandeja(d, m);
      apuntarPaso(d, g.nueva ? 'Nuevo mensaje' : 'Cambiar el mensaje', m.id, antes, foto(m));
      decir(en ? `Mensaje en la bandeja${m.temas.length ? ` (${m.temas.join(', ')})` : ''}: no se ejecuta nada hasta que se lo des a un agente, desde el panel del Agente del editor.` : 'Mensaje apuntado en el documento.');
      pintar();
      return;
    }
    // comentario (también el de una nota)
    cerrarDialogo();
    if (!texto && g.nueva) { await borrar(d, m, { callado: true }); return; }
    if (texto === (m.comentario || '')) return;
    m.comentario = texto;
    cambiada(d, m);
    await dibujar(d, m);
    const nombre = m.tipo === 'nota' ? (g.nueva ? 'Nueva nota' : 'Cambiar la nota')
      : g.nueva ? 'Nuevo comentario' : !antes.comentario ? 'Comentar' : texto ? 'Cambiar el comentario' : 'Quitar el comentario';
    apuntarPaso(d, nombre, m.id, antes, foto(m));
    decir(texto ? (m.tipo === 'nota' ? 'Nota puesta.' : 'Comentario puesto.') : 'Comentario quitado.');
    pintar();
  }

  /** El mensaje, a la bandeja de los agentes (bandeja.js): su cita, su texto y lo vinculado. Nada se ejecuta */
  function aLaBandeja(d, m) {
    if (!window.Bandeja) return false;
    const pagina = (m.lineas[0] && m.lineas[0].pagina) || d.pagina;
    const temas = (m.temas || []).map((c) => { const t = temasTodos && temasTodos.find((x) => x.codigo === c); return { tipo: 'tema', codigo: c, titulo: t ? t.titulo : '' }; });
    const documentos = (m.docs || []).map((ruta) => { const x = docs.find((y) => y.ruta === ruta); return { tipo: 'documento', ruta, titulo: x ? x.titulo : ruta.split('/').pop() }; });
    window.Bandeja.poner({ id: m.id, texto: m.comentario, origen: 'Mesa',
      cita: { texto: corta(limpio(m.texto), 600), documento: d.titulo, ruta: d.ruta, pagina, referencia: citaDe(d, pagina) },
      vinculos: [...temas, ...documentos] });
    return true;
  }

  async function cancelarDialogo() {
    const g = dialogo;
    if (!g) return;
    if (g.modo === 'cerrar') { g.cerrar('cancelar'); return; }
    cerrarDialogo();
    if (g.nueva && g.m) await borrar(g.d, g.m, { callado: true });   // la marca era solo para esto
  }

  async function quitarDesdeDialogo() {
    const g = dialogo;
    if (!g || !g.m) return;
    cerrarDialogo();
    if (g.modo === 'comentario' && g.m.tipo !== 'nota') {
      const antes = foto(g.m);
      g.m.comentario = '';
      cambiada(g.d, g.m);
      await dibujar(g.d, g.m);
      apuntarPaso(g.d, 'Quitar el comentario', g.m.id, antes, foto(g.m));
      decir('Comentario quitado.');
      pintar();
    } else await borrar(g.d, g.m);
  }

  // lo que se puede vincular a un mensaje: los temas del documento (el suyo, si es el PDF de un tema; el de su carpeta de CECO o del
  // Repositorio), los últimos que has usado y los demás documentos abiertos en la Mesa; los otros temas, buscándolos
  function temasPropuestos(d) {
    const xs = [];
    const t = temaDe(d.datos);
    if (t) xs.push(t);
    const r = /(Tercer|Cuarto)[ _-]+Ejercicio[\\/]+Parte[ _-]+([AB])[\\/]+0*(\d+)\b/i.exec(d.ruta || '');
    if (r) xs.push(`${/tercer/i.test(r[1]) ? 3 : 4}.${r[2].toUpperCase()}.${Number(r[3])}`);
    for (const c of guardado().leer('mesaTemasRecientes', [])) if (/^[34]\.[AB]\.\d+$/.test(c)) xs.push(c);
    return [...new Set(xs)].slice(0, 6);
  }

  async function pintarVinculos() {
    const g = dialogo;
    if (!g || g.modo !== 'mensaje') return;
    const temas = temasPropuestos(g.d);
    for (const k of g.vinculos) if (k.startsWith('tema:') && !temas.includes(k.slice(5))) temas.unshift(k.slice(5));
    const otros = docs.filter((x) => !x.vacia && x !== g.d);
    const chips = g.el.querySelector('.mesa-dlg-chips');
    const titulo = (c) => { const t = temasTodos && temasTodos.find((x) => x.codigo === c); return t ? t.titulo : ''; };
    chips.innerHTML = [
      ...temas.map((c) => `<button type="button" class="mesa-dlg-chip" data-vinculo="tema:${esc(c)}" aria-pressed="${g.vinculos.has(`tema:${c}`)}" title="${esc(titulo(c))}">${esc(c)}</button>`),
      ...otros.map((x) => `<button type="button" class="mesa-dlg-chip mesa-dlg-chip-doc" data-vinculo="doc:${esc(x.ruta)}" aria-pressed="${g.vinculos.has(`doc:${x.ruta}`)}" title="${esc(x.ruta)}">${esc(corta(x.titulo, 34))}</button>`),
    ].join('') || '<span class="mesa-dlg-nada">Busca un tema debajo, o déjalo sin vincular.</span>';
    if (!temasTodos && window.Datos && window.Datos.temario) {
      try { const t = await window.Datos.temario(); temasTodos = (t && t.temas) || []; } catch { temasTodos = []; }
      if (dialogo === g) pintarVinculos();
      return;
    }
    const q = g.el.querySelector('.mesa-dlg-buscar');
    if (q && q.value) buscarTemaDialogo(q.value);   // lo escrito antes de tener el temario
    avisoVinculos();
  }

  function avisoVinculos() {
    const g = dialogo;
    if (!g || g.modo !== 'mensaje') return;
    const temas = [...g.vinculos].filter((k) => k.startsWith('tema:')).map((k) => k.slice(5));
    const n = [...g.vinculos].filter((k) => k.startsWith('doc:')).length;
    avisoDialogo(!g.vinculos.size ? 'Sin vincular: podrás dárselo al agente de cualquier tema.'
      : `Vinculado a ${[temas.length ? temas.join(', ') : '', n ? (n === 1 ? '1 documento' : `${n} documentos`) : ''].filter(Boolean).join(' y ')}.`);
  }

  function alternarVinculo(clave, forzar = false) {
    const g = dialogo;
    if (!g) return;
    if (g.vinculos.has(clave) && !forzar) g.vinculos.delete(clave); else g.vinculos.add(clave);
    const lista = g.el.querySelector('.mesa-dlg-lista');
    lista.hidden = true;
    g.el.querySelector('.mesa-dlg-buscar').value = '';
    pintarVinculos();
  }

  function buscarTemaDialogo(q) {
    const g = dialogo;
    if (!g) return;
    const lista = g.el.querySelector('.mesa-dlg-lista');
    const sin = (s) => String(s || '').normalize('NFD').replace(/[̀-ͯ]/g, '').toLowerCase();
    const t = sin(q).trim();
    if (!t || !temasTodos) { lista.hidden = true; return; }
    const palabras = t.split(/\s+/);
    const xs = temasTodos.filter((x) => sin(x.codigo).startsWith(t) || palabras.every((p) => sin(`${x.codigo} ${x.titulo}`).includes(p))).slice(0, 6);
    lista.innerHTML = xs.length ? xs.map((x) => `<li role="option"><button type="button" data-vinculo="tema:${esc(x.codigo)}"><b>${esc(x.codigo)}</b> ${esc(corta(x.titulo, 64))}</button></li>`).join('')
      : '<li class="mesa-dlg-nada">Ningún tema con eso.</li>';
    lista.hidden = false;
  }

  /** Cerrar un documento con marcas sin guardar (solo cuando ⌘S ya guarda): Guardar, No guardar o Cancelar. Desde la 0.50.1,
   *  también al salir de la app o al recargarla (antesDeSalir): motivo 'salir' | 'recargar' solo cambia lo que dice que se pierde */
  const SE_PIERDEN = { salir: 'al cerrar la app', recargar: 'al recargar la app' };
  function preguntarAlCerrar(d, motivo) {
    return new Promise((listo) => {
      cerrarDialogo();
      const el = document.createElement('div');
      el.className = 'mesa-dlg-fondo';
      el.innerHTML = `<section class="mesa-dlg" role="alertdialog" aria-modal="true" aria-labelledby="mesa-dlg-titulo" aria-describedby="mesa-dlg-texto" data-modo="cerrar">
        <h2 id="mesa-dlg-titulo">¿Guardar las marcas de «${esc(corta(d.titulo, 60))}»?</h2>
        <p id="mesa-dlg-texto" class="mesa-dlg-texto">Si no las guardas, los cambios en sus marcas se pierden ${SE_PIERDEN[motivo] || 'al cerrarlo'}.</p>
        <footer><button type="button" class="mesa-boton" data-dlg="descartar">No guardar</button><span class="mesa-dlg-hueco"></span>
          <button type="button" class="mesa-boton" data-dlg="cancelar">Cancelar</button>
          <button type="button" class="mesa-boton mesa-dlg-principal" data-dlg="guardar">Guardar</button></footer>
      </section>`;
      document.body.appendChild(el);
      // 0.50.1: si la ventanita se quita sin contestar (al dejar la Mesa con ⌃Tab, o porque se abre otra), cuenta como
      // Cancelar: quien espera la respuesta (cerrar la pestaña, salir de la app o recargarla) no se queda esperando siempre
      let contestada = false;
      let vigia = null;
      const fin = (que) => {
        if (contestada) return;
        contestada = true;
        if (vigia) vigia.disconnect();
        if (dialogo && dialogo.el === el) cerrarDialogo(); else el.remove();
        listo(que);
      };
      vigia = new MutationObserver(() => { if (!el.isConnected) fin('cancelar'); });
      vigia.observe(document.body, { childList: true });
      dialogo = { modo: 'cerrar', d, el, cerrar: fin };
      el.addEventListener('click', (ev) => {
        const b = ev.target.closest('[data-dlg]');
        if (b) { ev.stopPropagation(); fin(b.dataset.dlg); }
      }, true);
      el.addEventListener('keydown', (ev) => { if (ev.key === 'Escape') { ev.preventDefault(); fin('cancelar'); } });
      pantallaUltima = null;
      colocarDialogo();
      el.querySelector('.mesa-dlg-principal').focus();
    });
  }

  // ---------------------------------------------------------------- salir de la app o recargarla (0.50.1)
  // Lo pide la envoltura (TCEE.swift, Delegado.preguntarAntesDe) con ⌘Q, al apagar el Mac o cerrar la sesión, con el botón
  // rojo de la ventana y con ⌘R: primero hayCambios() y, si hay, antesDeSalir(motivo). El usuario (21/12/2026): «Debería salir
  // el mismo aviso y volver al Gadget Mesa con el aviso». La misma pregunta que al cerrar una pestaña, en la Mesa y con su
  // documento delante, una por documento con cambios y en el orden de las pestañas, como Acrobat. Como al cerrar una pestaña,
  // solo cuando ⌘S guarda (con el visor propio)
  const conCambios = () => (guarda() ? docs.filter((d) => !d.vacia && d.cambios) : []);
  /** ¿Se perdería algo al salir o al recargar? Marcas sin guardar o un texto a medio escribir en la página */
  const hayCambios = () => guarda() && (conCambios().length > 0 || !!editorTexto);

  /** La Mesa a la vista: si se está en otra sección, se va a ella (App.ir, app.js) y se espera a que esté puesta, 2 s como
   *  mucho (si no llega a tiempo, se pregunta igual: la ventanita va encima de todo) */
  async function traerMesa() {
    const puesta = () => !!(raiz && raiz.isConnected && raiz.querySelector('.mesa'));
    if (!puesta() && window.App && window.App.ir) window.App.ir('mesa');
    const hasta = Date.now() + 2000;
    while (!puesta() && Date.now() < hasta) await new Promise((listo) => setTimeout(listo, 50));
  }

  let saliendo = null;   // la pregunta en curso: una sola a la vez
  /** true: se sigue (todo guardado o descartado); false: Cancelar en alguna pregunta, o no se pudo guardar (como Cancelar) */
  function antesDeSalir(motivo) {
    if (!saliendo) saliendo = preguntarAntesDeSalir(motivo === 'recargar' ? 'recargar' : 'salir').finally(() => { saliendo = null; });
    return saliendo;
  }

  async function preguntarAntesDeSalir(motivo) {
    if (!hayCambios()) return true;
    await traerMesa();
    if (editorTexto) await terminarTexto();   // el texto a medio escribir pasa a su marca (o se va, si está vacío)
    for (const d of conCambios()) {
      if (!docs.includes(d) || !d.cambios) continue;   // cerrado o guardado mientras tanto
      if (d.id !== activo) await mostrarDoc(d.id);
      const que = await preguntarAlCerrar(d, motivo);
      if (que === 'cancelar') return false;
      if (que === 'guardar' && !(await guardar(d))) return false;
    }
    return true;
  }

  // ---------------------------------------------------------------- pintar
  function pintar() {
    if (!raiz) return;
    const d = doc();
    const conDoc = !!d;
    const a = document.activeElement;
    const enBuscador = !!(a && a.matches && a.matches('.mesa-buscar input'));
    const L = conDoc ? ladoDe(d) : null;
    const abierto = !!(L && L.abierto);
    const listaAntes = raiz.querySelector('.mesa-lado-dentro');
    const desplazado = listaAntes ? listaAntes.scrollTop : 0;
    const vistaAntes = vistaPintada;
    const cuenta = { marcas: conDoc ? d.marcas.length : 0 };
    raiz.innerHTML = `<section class="mesa${abierto ? ' con-lado' : ''}${conDoc ? '' : ' sin-barra'}">
      <header class="mesa-pestanas">
        ${conDoc ? `<button type="button" class="mesa-tres" data-mesa="lado" aria-pressed="${abierto}" aria-controls="mesa-lado" aria-label="Panel lateral: índice, miniaturas y marcas" title="Panel lateral: índice, miniaturas y marcas">${TRES}</button>` : ''}
        <div class="mesa-lista" role="tablist" aria-label="Documentos abiertos">${docs.map((x) => `
          <div class="mesa-pestana${x.id === activo ? ' activa' : ''}${x.vacia ? ' vacia' : ''}" role="tab" tabindex="0" aria-selected="${x.id === activo}" data-doc="${x.id}"${x.vacia ? '' : ` title="${esc(x.ruta)}"`}>
            <span class="mesa-p-titulo">${esc(x.titulo)}</span>${!x.vacia && x.cambios ? '<span class="mesa-p-cambios" title="Marcas sin guardar en el PDF" aria-label="marcas sin guardar"></span>' : ''}
            <button type="button" class="mesa-p-cerrar" data-cerrar="${x.id}" aria-label="Cerrar ${esc(x.titulo)}" title="Cerrar (⌘W)">${ASPA}</button>
          </div>`).join('')}
          ${docs.length ? `<button type="button" class="mesa-mas" data-mesa="nueva" aria-label="Nueva pestaña" title="Nueva pestaña (⌘T)">${MAS}</button>` : ''}</div>
        <div class="mesa-herramientas">
          <button type="button" class="mesa-boton" data-mesa="abrir" title="Abrir un PDF (⌘O)">Abrir…</button>
        </div>
      </header>
      ${conDoc ? `<div class="mesa-barra">
        <div class="mesa-lado-pestanas" role="tablist" aria-label="Qué enseña el panel lateral"${abierto ? '' : ' inert'}>${vistasDe(d).map((v) => `
          <button type="button" role="tab" class="mesa-lado-pestana" data-vista="${v}" aria-selected="${L.vista === v}" aria-controls="mesa-lado" tabindex="${abierto && L.vista === v ? 0 : -1}">${VISTAS[v]}${cuenta[v] ? `<span class="mesa-num">${cuenta[v]}</span>` : ''}</button>`).join('')}
        </div>
        <div class="mesa-barra-resto">
        <p class="mesa-estado" aria-live="polite">${esc(aviso)}</p>
        <label class="mesa-pagina">pág. <input type="text" inputmode="numeric" value="${d.pagina}" aria-label="Ir a la página"> de <span>${d.paginas}</span></label>
        <div class="mesa-buscar">
          <span class="mesa-lupa">${LUPA}</span>
          <input type="search" placeholder="Buscar en el documento" aria-label="Buscar en el documento (⌘P)" value="${esc(busca.texto)}">
          <span class="mesa-cuenta"></span>
          <button type="button" class="mesa-flecha" data-buscar="-1" aria-label="Anterior (⇧↩)" title="Anterior (⇧↩)">${FLECHA('M4 10l4-4 4 4')}</button>
          <button type="button" class="mesa-flecha" data-buscar="1" aria-label="Siguiente (↩)" title="Siguiente (↩)">${FLECHA('M4 6l4 4 4-4')}</button>
        </div>
        </div>
      </div>` : ''}
      <div class="mesa-cuerpo">
        ${conDoc ? `<aside class="mesa-lado" id="mesa-lado" role="tabpanel" aria-label="${{ indice: 'Índice del documento', miniaturas: 'Miniaturas', marcas: 'Marcas del documento' }[L.vista]}" aria-hidden="${!abierto}"${abierto ? '' : ' inert'}>
          <div class="mesa-lado-dentro mesa-lado-${L.vista}">${L.vista === 'marcas' ? pintarMarcas(d) : L.vista === 'miniaturas' ? pintarMiniaturas() : pintarIndice(d)}</div>
        </aside>` : ''}
        <div class="mesa-hueco">${conDoc ? '' : pintarVacia()}</div>
      </div>
    </section>`;
    vistaPintada = conDoc ? `${d.id}:${L.vista}` : '';
    pintarBusqueda();
    const listaAhora = raiz.querySelector('.mesa-lado-dentro');
    if (listaAhora && desplazado && vistaAntes === vistaPintada) listaAhora.scrollTop = desplazado;
    if (enBuscador) { const i = raiz.querySelector('.mesa-buscar input'); if (i && !i.disabled) i.focus(); }
    if (observadores.length) vigilar();   // el hueco es otro: vuelve a observarlo
    if (editorTexto) colocarEditorTexto(editorTexto);
    ultimoMarco = '';
    programarMarco();
    publicarHistorial();   // 0.52: otra pestaña, otro paso o el foco en otro sitio
  }

  /** Las miniaturas las dibuja la envoltura en este sitio (marco › lado), con los dos visores (el de prueba, desde la 0.28);
   *  sin ella, lo dice */
  const pintarMiniaturas = () => {
    if (!nativo()) return '<p class="mesa-indice-vacio">Las miniaturas las dibuja la app.</p>';
    return '';
  };

  function pintarIndice(d) {
    if (!d.indice.length) return '<p class="mesa-indice-vacio">Este PDF no trae índice. Las miniaturas sirven para moverse por él.</p>';
    const k = entradaActual(d);
    return `<ol class="mesa-ind-lista">${d.indice.map((e, j) => `<li><button type="button" class="mesa-ind" style="--nivel:${Math.min(e.nivel || 0, 4)}" data-pagina="${e.pagina || ''}"${j === k ? ' aria-current="true"' : ''}>`
      + `<span class="mesa-ind-titulo">${esc(e.titulo)}</span>${e.pagina ? `<span class="mesa-ind-pag">${e.pagina}</span>` : ''}</button></li>`).join('')}</ol>`;
  }

  const nombreTipo = (m) => ({ resaltado: 'Resaltado', subrayado: 'Subrayado', tachado: 'Tachado', texto: 'Texto', nota: 'Nota',
    mensaje: (m.temas || []).length ? `Mensaje · ${m.temas.join(', ')}` : 'Mensaje para un agente' }[m.tipo] || OTRAS[m.clase] || 'Anotación');

  /** La lista de marcas del documento, por páginas y de arriba abajo */
  function pintarMarcas(d) {
    const arriba = (m) => { const l = m.lineas[0] || { y: 0, alto: 0 }; return l.y + l.alto; };
    const xs = [...d.marcas].sort((a, b) => ((a.lineas[0] || {}).pagina || 0) - ((b.lineas[0] || {}).pagina || 0) || arriba(b) - arriba(a)
      || ((a.lineas[0] || {}).x || 0) - ((b.lineas[0] || {}).x || 0));
    const cab = `<div class="mesa-marcas-cab"><p class="mesa-marcas-n"><b>${xs.length}</b> ${xs.length === 1 ? 'marca' : 'marcas'}</p>`
      + `<p class="mesa-marcas-prueba">${guarda() ? (d.cambios ? 'Con cambios sin guardar: ⌘S los guarda en el PDF.' : 'Todo guardado en el PDF.') : 'De prueba: aún no se guardan en el PDF y se pierden al cerrarlo.'}</p></div>`;
    if (!xs.length) {
      return `${cab}<p class="mesa-indice-vacio">Selecciona texto${motorActivo === 'pdfium' ? '' : ' (o arrastra con ⌥ sobre una figura)'} y sale el menú para resaltar, comentar o dejar un mensaje para un agente. La paleta deja una herramienta puesta.</p>`;
    }
    let pagina = 0;
    return `${cab}<ol class="mesa-marcas-lista">${xs.map((m) => {
      const p = (m.lineas[0] || {}).pagina || 0;
      const titulo = p !== pagina ? `<li class="mesa-marcas-pag" aria-hidden="true">pág. ${p}</li>` : '';
      pagina = p;
      const texto = limpio(m.texto);
      return `${titulo}<li><div class="mesa-marca${m.id === elegida ? ' elegida' : ''}${m.tipo === 'mensaje' ? ' mensaje' : ''}" data-marca="${esc(m.id)}" role="button" tabindex="0" style="--marca:${hexDe(m)}" aria-label="${esc(`${nombreTipo(m)}, página ${p}`)}">
          <span class="mesa-marca-tipo">${esc(nombreTipo(m))}${d.sucias.has(m.id) ? ' <span class="mesa-marca-nueva">sin guardar</span>' : ''}</span>
          ${texto ? `<span class="mesa-marca-texto${m.tipo === 'tachado' ? ' tachado' : ''}">${esc(corta(texto, 180))}</span>` : ''}
          ${m.comentario ? `<span class="mesa-marca-comentario">${esc(corta(m.comentario, 200))}</span>` : ''}
          <button type="button" class="mesa-marca-borrar" data-borrar="${esc(m.id)}" aria-label="Borrar la marca" title="Borrar la marca">${ASPA}</button>
        </div></li>`;
    }).join('')}</ol>`;
  }

  function pintarVacia() {
    if (!nativo()) {
      return `<div class="mesa-vacia"><h1>Mesa</h1><p>Esta pantalla necesita la app del Mac: el documento lo dibuja la envoltura, no la página.</p></div>`;
    }
    return `<div class="mesa-vacia"><h1>Mesa</h1>
      <p>${abriendo ? 'Abriendo el documento…' : 'Arrastra aquí un PDF desde el Finder o pulsa <b>Abrir…</b> (⌘O). Desde un tema, el botón <b>Mesa</b> del editor abre su PDF.'}</p>
      <p class="mesa-aviso" aria-live="polite">${esc(aviso)}</p>
      <p class="mesa-prueba">De prueba: los documentos se abren donde están y las marcas aún no se guardan en el PDF.</p></div>`;
  }

  function pintarBusqueda() {
    const c = raiz && raiz.querySelector('.mesa-cuenta');
    if (!c) return;
    c.textContent = !busca.texto ? '' : busca.buscando ? 'Buscando…' : busca.n ? `${busca.i + 1} de ${busca.n}` : 'Nada';
    for (const b of raiz.querySelectorAll('[data-buscar]')) b.disabled = !busca.n;
  }

  function pintarPagina() {
    const d = doc();
    if (!raiz || !d) return;
    const i = raiz.querySelector('.mesa-pagina input');
    if (i && document.activeElement !== i) i.value = d.pagina;
    const ind = raiz.querySelector('.mesa-lado-indice');
    if (ind && vistaActual() === 'indice') {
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
    if (t.closest('[data-mesa="lado"]')) { alternarLado(); return; }
    const vista = t.closest('[data-vista]');
    if (vista) { elegirVista(vista.dataset.vista); return; }
    const b = t.closest('[data-buscar]');
    if (b) { siguiente(Number(b.dataset.buscar)); return; }
    const ind = t.closest('.mesa-ind');
    if (ind && ind.dataset.pagina) { irA(ind.dataset.pagina); return; }
    const borrarB = t.closest('[data-borrar]');
    if (borrarB) { const d = doc(); const m = d && d.marcas.find((x) => x.id === borrarB.dataset.borrar); if (m) borrar(d, m); return; }
    const marca = t.closest('[data-marca]');
    if (marca) irAMarca(marca.dataset.marca);
  }

  /** Desde la lista: el documento va a la marca y sale su menú */
  async function irAMarca(id) {
    const d = doc();
    const m = d && d.marcas.find((x) => x.id === id);
    if (!m) return;
    const z = anclaDe(m.lineas);
    if (!z) return;
    seleccion = null;
    elegida = m.id;
    pantallaUltima = null;
    const r = await irA(z.pagina, z);
    // dónde ha quedado: Editar (o ↩) escribe en el cuadro de texto ahí mismo
    pulsadaUltima = r && r.pantalla && r.pantalla.ancho != null ? { doc: d.id, marca: m.id, caja: z, pantallaMarca: r.pantalla, escala: r.escala } : null;
    if (m.comentario) decir(`${m.tipo === 'mensaje' ? 'Mensaje para un agente' : m.tipo === 'nota' ? 'Nota' : 'Comentario'}: ${corta(m.comentario, 160)}`);
    abrirMenu(botonesDeMarca(m), z);
    pintar();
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
    if (t.matches('.mesa-pestana') && (ev.key === 'Enter' || ev.key === ' ')) { ev.preventDefault(); mostrarDoc(Number(t.dataset.doc)); return; }
    if (t.matches('.mesa-marca') && (ev.key === 'Enter' || ev.key === ' ')) {
      ev.preventDefault();
      irAMarca(t.dataset.marca);
    }
  }

  /** Teclas de la pantalla (app.js) cuando el foco no está en un campo: moverse por el documento, copiar, el zoom y las marcas
   *  (1, 2, 3 y 4: resaltar lo seleccionado en ese color o elegirlo para el resaltador; Esc: soltar lo seleccionado o la herramienta;
   *  ⌫: borrar la marca pulsada) */
  function tecla(ev) {
    if (!raiz || !doc() || dialogo || editorTexto) return false;
    const t = ev.target;
    if (t && (t.matches('input, textarea, select, [contenteditable="true"]'))) return false;
    if (t && t.closest && t.closest('button, [role="tab"], [role="button"]') && (ev.key === ' ' || ev.key === 'Enter')) return false;   // pulsar el botón
    // 0.52: ⌘Z y ⇧⌘Z deshacen y rehacen en la pestaña a la vista. Si no le toca a la Mesa (con el visor de Apple), lo de
    // siempre: el menú de la app
    if (ev.metaKey && !ev.ctrlKey && !ev.altKey && (ev.key === 'z' || ev.key === 'Z')) {
      if (!puedeDeshacer()) return false;
      deshacer(ev.shiftKey);
      return true;
    }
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
    if (/^[1234]$/.test(ev.key)) {
      const c = PINCEL[Number(ev.key) - 1];
      if (seleccion || elegida) accion(c); else { colorPincel = c; herramienta = 'resaltador'; ponerHerramienta(); }
      return true;
    }
    if (ev.key === 'Escape') {
      if (seleccion || elegida) { olvidarSeleccion(); decir(''); return true; }
      if (herramienta !== 'seleccionar') { herramienta = 'seleccionar'; ponerHerramienta(); return true; }
      return false;
    }
    if ((ev.key === 'Backspace' || ev.key === 'Delete') && elegida) {
      const d = doc();
      const x = d.marcas.find((y) => y.id === elegida);
      if (x) borrar(d, x);
      return true;
    }
    if (ev.key === 'Enter' && elegida) {   // ↩: escribir en el cuadro de texto elegido o abrir la nota (0.11)
      const d = doc();
      const x = d.marcas.find((y) => y.id === elegida);
      if (x && (x.tipo === 'texto' || x.tipo === 'nota')) { abrirMarca(d, x); return true; }
    }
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
    } else if (e.tipo === 'seleccion') {
      const d = doc();
      if (!d || e.doc !== d.id || dialogo) return;
      if (e.vacia) {
        const habia = elegida;
        seleccion = null;
        elegida = null;
        if (habia && vistaActual() === 'marcas') pintar();
        return;
      }
      seleccion = e;
      elegida = null;
      pantallaUltima = e.pantalla && e.pantalla.ancho != null ? e.pantalla : null;
      alSeleccionar();
    } else if (e.tipo === 'menu') {
      if (!dialogo) accion(e.accion, e);
    } else if (e.tipo === 'herramienta') {
      botonPaleta(e.boton, e);
    } else if (e.tipo === 'marcaPulsada') {
      if (dialogo || editorTexto) return;
      pantallaUltima = e.pantalla || null;
      pulsada(e);
    } else if (e.tipo === 'clicTexto') {
      if (dialogo || editorTexto) return;
      escribirEn(e);
    } else if (e.tipo === 'clicNota') {
      if (dialogo || editorTexto) return;
      olvidarSeleccion(false);
      nuevaNota(e);
    } else if (e.tipo === 'marcaMovida') {
      // una nota o un cuadro de texto arrastrados (o un cuadro ensanchado) en el documento (0.11): su sitio nuevo, para guardarlo
      const d = doc();
      const m = d && e.doc === d.id && d.marcas.find((x) => x.id === e.marca);
      if (!m || !e.caja) return;
      const antes = foto(m);   // 0.52: para deshacerlo
      m.version = (m.version || 0) + 1;
      m.lineas = [e.caja];
      if (m.tipo === 'texto' && e.ancho) m.ancho = e.caja.ancho;
      cambiada(d, m);
      const nombre = m.tipo === 'nota' ? 'Mover la nota' : e.ancho ? 'Ensanchar el cuadro' : 'Mover el cuadro';
      const listo = () => { apuntarPaso(d, nombre, m.id, antes, foto(m)); pintar(); };
      // uno de otro programa (o ensanchado) se rehace como los de la Mesa, sin fondo y con su ancho; los demás ya están en su sitio
      if (m.tipo === 'texto' && (m.enPDF || e.ancho)) dibujar(d, m).then(listo); else listo();
      decir(m.tipo === 'nota' ? 'Nota movida.' : e.ancho ? 'Cuadro de texto ensanchado.' : 'Cuadro de texto movido.');
    } else if (e.tipo === 'marcas') {
      // 0.48: las marcas que ya traía el PDF, leídas por el visor propio después de abrirlo (VISOR.md §6); las de la página
      // (las nuevas, aún no guardadas) se quedan, y si ya tenía alguna del PDF con ese id, la de la página manda. Desde la
      // 0.50 también llegan al guardar (leídas otra vez del fichero guardado): las borradas en la página no vuelven
      const d = docs.find((x) => !x.vacia && x.id === e.doc);
      if (!d || !Array.isArray(e.marcas)) return;
      if (e.recarga) { recargadas(d, e); return; }   // 0.54: otro programa cambió el PDF
      const ya = new Set(d.marcas.map((m) => m.id));
      for (const x of e.marcas) {
        if (!x || !x.id || ya.has(x.id) || d.borradas.has(x.id)) continue;
        const m = deLaEnvoltura(x);
        d.marcas.push(m);
        if (!d.fichero.has(m.id)) d.fichero.set(m.id, canon(foto(m)));   // 0.52: como está en el fichero
      }
      if (d.id === activo) pintar();
    } else if (e.tipo === 'recargado') {
      // 0.54: el visor propio ha recargado el PDF, cambiado por otro programa: lo dice la línea de estado, sin botones; lo
      // buscado se busca otra vez en el de ahora
      const d = docs.find((x) => !x.vacia && x.id === e.doc);
      if (!d) return;
      if (e.paginas) d.paginas = e.paginas;
      if (d.id !== activo) return;
      decir(avisoRecarga(e));
      if (busca.texto) buscar(busca.texto);
      pintar();
    } else if (e.tipo === 'recortado') {
      trasUsar('recortar');
      seleccion = null;
      decir(e.ok ? 'Recorte copiado como imagen: pégalo en GoodNotes o donde quieras.' : 'No he podido recortar esa zona.');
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
    cerrarDialogo();
    if (editorTexto) terminarTexto();
    if (raiz) { raiz.onclick = null; raiz.oninput = null; raiz.onkeydown = null; }
    raiz = null;
    ultimoMarco = '';
    marco();   // fuera de la Mesa: la vista nativa, oculta (y encima); luego, la página opaca
    publicarHistorial();   // 0.52: fuera de la Mesa, ⌘Z y el menú deshacen lo escrito, como siempre
  }

  // ---------------------------------------------------------------- atajos (comandos.js: se cambian en Ajustes › General)
  const conDoc = () => !!(raiz && doc());
  const elegirHerramienta = (h) => () => { herramienta = herramienta === h ? 'seleccionar' : h; ponerHerramienta(); };
  const ORDENES = [
    ['mesa.buscar', 'Buscar en el documento', 'El buscador de la Mesa: ↩ va al siguiente, ⇧↩ al anterior y Esc lo borra.', '⌘P', conDoc, enfocarBusqueda],
    ['mesa.abrir', 'Abrir un documento en la Mesa', 'El panel de abrir del Mac, para elegir uno o varios PDF.', '⌘O', () => !!raiz, elegir],
    ['mesa.nueva', 'Nueva pestaña en la Mesa', 'Una pestaña vacía, donde abrir o soltar otro documento.', '⌘T', () => !!raiz, nueva],
    ['mesa.cerrar', 'Cerrar la pestaña', 'Cierra la pestaña a la vista de la Mesa.', '⌘W', () => !!(raiz && pestana()), () => cerrar(activo)],
    ['mesa.guardar', 'Guardar las marcas en el PDF', 'Guarda las marcas en el mismo PDF, añadiendo los cambios al final del fichero, como Acrobat.', '⌘S', conDoc, () => guardar()],
    ['mesa.lado', 'Panel lateral', 'Abre o cierra el panel lateral del documento (índice, miniaturas y marcas), como las tres rayas.', null, conDoc, () => alternarLado()],
    ['mesa.indice', 'Índice del documento', 'Enseña el índice en el panel lateral (o lo cierra, si ya lo enseña).', null, conDoc, () => elegirVista('indice', { cerrarSiYa: true })],
    ['mesa.miniaturas', 'Miniaturas del documento', 'Enseña las miniaturas de las páginas en el panel lateral (o lo cierra, si ya las enseña).', null, conDoc, () => elegirVista('miniaturas', { cerrarSiYa: true })],
    ['mesa.marcas', 'Marcas del documento', 'Enseña la lista de marcas en el panel lateral (o lo cierra, si ya la enseña).', null, conDoc, () => elegirVista('marcas', { cerrarSiYa: true })],
    ['mesa.seleccionar', 'Herramienta Seleccionar', 'Seleccionar texto y marcas (con ⌥, un recuadro).', null, conDoc, () => { herramienta = 'seleccionar'; ponerHerramienta(); }],
    ['mesa.comentario', 'Herramienta Comentario', 'Lo que selecciones se comenta; un clic fuera del texto deja una nota. Esc suelta la herramienta.', null, conDoc, elegirHerramienta('comentario')],
    ['mesa.resaltador', 'Herramienta Resaltador', 'Lo que selecciones se resalta, subraya o tacha. Con la Mesa a la vista, 1, 2, 3 y 4 eligen amarillo, verde, azul o rojo y Esc suelta la herramienta.', null, conDoc, elegirHerramienta('resaltador')],
    ['mesa.texto', 'Herramienta Texto', 'Un clic en la página y escribes encima, como en Acrobat. Esc suelta la herramienta.', null, conDoc, elegirHerramienta('texto')],
    ['mesa.recortar', 'Herramienta Recortar', 'Arrastra un recuadro: se copia como imagen. Esc suelta la herramienta.', null, conDoc, elegirHerramienta('recortar')],
    ['mesa.volver', 'Volver', 'Tras seguir un enlace del documento, vuelve adonde estabas, como Atrás en un navegador (también el botón «Volver a la página N»).', '⌃⌘←', conDoc, () => pedir('mesaVolver', { como: 'atras' })],
    ['mesa.adelante', 'Adelante', 'Tras volver, lleva otra vez al sitio del enlace, como Adelante en un navegador.', '⌃⌘→', conDoc, () => pedir('mesaVolver', { como: 'adelante' })],
    ['mesa.agente', 'Herramienta Agente', 'Lo que selecciones va, con un mensaje tuyo, a la bandeja de los agentes (en el panel del Agente del editor). Esc suelta la herramienta.', null, conDoc, elegirHerramienta('agente')],
  ];
  for (const [id, titulo, descripcion, teclas, puede, hacer] of ORDENES) {
    const o = { id, titulo, descripcion, seccion: 'Mesa', donde: 'mesa', puede, hacer };
    if (teclas) o.teclas = teclas;
    window.Comandos.definir(o);
  }

  // la bandeja de los agentes cambia (también desde el panel de un agente): los mensajes de la lista de marcas, al día
  if (window.Bandeja) window.Bandeja.escuchar(() => { if (raiz && doc()) pintar(); });

  // al cargar la página (también con ⌘R), la envoltura olvida los documentos de antes y oculta su vista hasta que la Mesa la pida;
  // desde la 0.19, también elige el visor (el de Apple o el de prueba con PDFium) y contesta cuál usa
  if (nativo()) {
    window.Nativo.pedir('mesaReiniciar', { motor: motorElegido(), lienzo: lienzoElegido() }).then((r) => {
      motorActivo = r && r.motor === 'pdfium' ? 'pdfium' : 'apple';
      lienzoActivo = r && r.lienzo === 'ahora' ? 'ahora' : 'capas';
      if (r && r.aviso) decir(r.aviso);
      if (window.Ajustes && window.Ajustes.visible('mesa')) window.Ajustes.repintar('mesa');
    }).catch(() => {});
  }

  /** Ajustes › Mesa (0.19): qué visor usa la Mesa y, desde la 0.37, con qué lienzo (el del visor de prueba). Se aplica al
   * recargar la app (⌘R) */
  function pintarAjustes(cont) {
    const { grupo, fila, segmentos } = window.Ajustes.piezas;
    const elegido = motorElegido();
    const lienzo = lienzoElegido();
    const pendiente = nativo() && (elegido !== motorActivo || (motorActivo === 'pdfium' && lienzo !== lienzoActivo));
    let ahora = motorActivo === 'pdfium' ? 'el de prueba con PDFium' : 'el de Apple';
    if (motorActivo === 'pdfium') ahora += lienzoActivo === 'capas' ? ', con el lienzo por capas' : ', con el lienzo de antes';
    let nota = `Ahora la Mesa usa ${ahora}.`;
    if (pendiente) nota += ' El elegido se aplica al recargar la app; los documentos que tenías abiertos se vuelven a abrir solos, con él. <button type="button" class="aj-boton" data-aj-recargar>Recargar ahora</button>';
    cont.innerHTML = grupo('Visor', [
      fila('Motor del visor', 'El de Apple es el de siempre. El de prueba (PDFium) es el visor propio: lee (desplazar, zoom, pestañas, índice, miniaturas, buscar e ir a una página), selecciona y copia texto (en las tablas, solo las columnas por las que pasa), sigue los enlaces, enseña las marcas que ya trae el PDF, todas con el dibujo de la Mesa, y, desde la 0.49, hace, cambia, comenta y borra resaltados, subrayados, tachados y mensajes, comenta las notas y borra cualquier marca. Desde la 0.50, ⌘S las guarda, de prueba, en una copia «(copia Mesa)» junto al original, que no se toca, y la pestaña pasa a ser la copia. Desde la 0.51, también hace notas y cuadros de texto: se eligen, se arrastran, se ensanchan y se escribe encima, también en los de otros programas. Desde la 0.52, ⌘Z y ⇧⌘Z deshacen y rehacen los cambios en las marcas, uno a uno, también después de guardar. Desde la 0.53, también recorta: un recuadro, o lo seleccionado o una marca desde su menú, como imagen al portapapeles. Desde la 0.54, si otro programa (Acrobat, Vista Previa) cambia el PDF abierto, se recarga solo, en el mismo sitio y sin perder las marcas sin guardar.',
        segmentos('data-aj-motor', [['apple', 'Apple'], ['pdfium', 'PDFium (de prueba)']], elegido, 'Motor del visor de la Mesa')),
      fila('Lienzo', 'Solo con el motor PDFium. Por capas, el de siempre: cada página es una capa que amplía y encoge la tarjeta gráfica, y su memoria se suelta al salir de la pantalla. El de antes, de reserva hasta acabar las pruebas: pinta todas las páginas con el procesador.',
        segmentos('data-aj-lienzo', [['capas', 'Por capas'], ['ahora', 'El de antes (de reserva)']], lienzo, 'Lienzo del visor de prueba')),
    ], nota);
    cont.addEventListener('click', (ev) => {
      const b = ev.target.closest && ev.target.closest('[data-aj-motor], [data-aj-lienzo], [data-aj-recargar]');
      if (!b) return;
      if (b.hasAttribute('data-aj-recargar')) {
        // 0.51: con marcas sin guardar, la misma pregunta que con ⌘R (antesDeSalir), con los ajustes cerrados para verla;
        // antes recargaba sin preguntar y se perdían
        if (!hayCambios()) { location.reload(); return; }
        window.Ajustes.cerrar();
        antesDeSalir('recargar').then((seguir) => { if (seguir) location.reload(); });
        return;
      }
      if (b.hasAttribute('data-aj-lienzo')) guardado().poner('mesaLienzo', b.dataset.ajLienzo === 'ahora' ? 'ahora' : 'capas');
      else guardado().poner('mesaMotor', b.dataset.ajMotor === 'pdfium' ? 'pdfium' : 'apple');
      window.Ajustes.repintar('mesa');
    });
  }
  if (window.Ajustes) window.Ajustes.registrar('mesa', { titulo: 'Mesa', orden: 2.5, pintar: pintarAjustes });

  return { mostrar, ocultar, tecla, evento, hayCambios, antesDeSalir,
    deshacer: () => desdeMenu(false), rehacer: () => desdeMenu(true),   // 0.52: Edición › Deshacer y Rehacer
    resumen: () => {
      const d = doc();
      return { activa: d ? d.titulo : null, n: docs.length, marcas: d ? d.marcas.length : 0,
        deshacer: d ? d.historial.atras.length : 0, rehacer: d ? d.historial.adelante.length : 0 };
    } };
})();
