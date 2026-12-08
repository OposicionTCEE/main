// Pantalla Mesa (main/APP.md §21; plan: documento «Plan: Biblioteca, visor y esquemas — app TCEE»): la pestaña donde se leen y se
// marcan los documentos. DE PRUEBA.
//   Fase 1 (0.8): abrir PDF (botón, arrastrar desde el Finder o desde un tema con el botón Mesa del editor), pestañas de documentos,
//   página, índice, miniaturas y buscar con ⌘P.
//   Fase 2 (0.9): marcas. La paleta de la derecha (tachar, pincel amarillo, verde o azul, encargo para el agente de un tema, texto)
//   y el menú que sale al seleccionar texto o un recuadro sobre una figura (además: comentario, al cuaderno, copiar con la cita y
//   recortar como imagen); la lista de marcas del documento. Las marcas son anotaciones normales del PDF, como en Acrobat: al abrir
//   un PDF salen también las que ya tenía (de Acrobat o de Vista Previa). Se guardan en el mismo PDF con ⌘S, añadiendo al final del
//   fichero (scripts/mesa_guardar.py); de prueba, ⌘S aún no escribe (GUARDA_EN_PDF).
// Solo recuerda, en este Mac, qué documentos tenías abiertos, el panel de la izquierda, el color del pincel y los últimos temas de los
// encargos. Ojo: «id» lo usa el puente para casar pregunta y respuesta (nativo.js); cada documento va como «doc», cada marca como «marca».
// El PDF lo dibuja la envoltura (PDFKit, clase MesaMac de main/app/mac/TCEE.swift) en una vista nativa puesta encima del hueco que
// deja esta página, con la paleta y el menú. La página pone la cabecera, el índice, la lista de marcas, las ventanitas y las teclas,
// decide qué marcas hay y le dice a la envoltura dónde está el hueco y si se ve (op «mesaMarco»): con algo de la página encima
// (Ajustes, la hoja de atajos, ⌃Tab, la ventanita de un comentario) la vista nativa pasa por debajo y se sigue viendo.
// El teclado se queda siempre en la página: las flechas, ⌘C y el zoom se le mandan a la envoltura. Lo que la envoltura cuenta
// (la página a la vista, los ficheros soltados, lo seleccionado, lo pulsado) llega por evento().
// Fuera de la app (pruebas, navegador) no hay envoltura: la pantalla lo dice y no abre nada.
'use strict';
window.PantallaMesa = (() => {
  const esc = (s) => String(s == null ? '' : s).replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
  const corta = (s, n = 110) => { const t = String(s || '').replace(/\s+/g, ' ').trim(); return t.length > n ? `${t.slice(0, n - 1).trimEnd()}…` : t; };
  const guardado = () => (window.App && window.App.guardado) || { leer: (k, d) => d, poner() {} };
  const nativo = () => !!(window.Nativo && window.Nativo.disponible());
  const LUPA = '<svg viewBox="0 0 16 16" width="13" height="13" aria-hidden="true"><circle cx="7" cy="7" r="4.6" fill="none" stroke="currentColor" stroke-width="1.5"/><path d="M10.4 10.4l3.4 3.4" stroke="currentColor" stroke-width="1.5" stroke-linecap="round"/></svg>';
  const ASPA = '<svg viewBox="0 0 16 16" width="10" height="10" aria-hidden="true"><path d="M4 4l8 8M12 4l-8 8" stroke="currentColor" stroke-width="1.6" stroke-linecap="round"/></svg>';
  const MAS = '<svg viewBox="0 0 16 16" width="12" height="12" aria-hidden="true"><path d="M8 3v10M3 8h10" stroke="currentColor" stroke-width="1.6" stroke-linecap="round"/></svg>';
  const FLECHA = (d) => `<svg viewBox="0 0 16 16" width="11" height="11" aria-hidden="true"><path d="${d}" fill="none" stroke="currentColor" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round"/></svg>`;

  let raiz = null;          // <main> mientras la Mesa está a la vista
  let docs = [];            // pestañas: documentos {id, ruta, titulo, paginas, pagina, indice, marcas, sucias, borradas, cambios} o vacías {id, vacia}
  let activo = null;        // id de la pestaña a la vista
  let vacias = 0;           // las pestañas vacías llevan ids negativos (los documentos, el número que les da la envoltura)
  let panel = null;         // 'indice' | 'miniaturas' | 'marcas' | null: lo que va a la izquierda del documento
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
    if (dialogo) colocarDialogo();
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
      indice: r.indice || [], marcas: (r.marcas || []).map(deLaEnvoltura), sucias: new Set(), borradas: new Set(), cambios: false };
    // con una pestaña vacía a la vista, el documento va en ella; si no, en otra nueva
    const k = docs.findIndex((x) => x.id === activo && x.vacia);
    if (k >= 0) docs.splice(k, 1, d); else docs.push(d);
    activo = d.id;   // la envoltura lo pone a la vista al abrirlo
    olvidarSeleccion(false);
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
    olvidarSeleccion(false);
    limpiarBusqueda(false);
    recordarAbiertos();
    pintar();
  }

  async function cerrar(id) {
    const k = docs.findIndex((d) => d.id === id);
    if (k < 0) return;
    const d = docs[k];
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

  /** La primera vez: el panel de la izquierda, el color del pincel y los documentos que tenías abiertos */
  async function leer() {
    if (leidos) return;
    leidos = true;
    panel = guardado().leer('mesaPanel', 'indice');
    const c = guardado().leer('mesaColor', 'amarillo');
    colorPincel = PINCEL.includes(c) ? c : 'amarillo';
    if (!nativo()) return;
    pedir('mesaHerramienta', { herramienta, color: colorPincel });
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
    await pedir('mesaIr', zona ? { pagina: p, x: zona.x, y: zona.y, ancho: zona.ancho, alto: zona.alto } : { pagina: p });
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

  // ---------------------------------------------------------------- marcas (0.9)
  const COLORES = { amarillo: '#F2C94C', verde: '#6FCF97', azul: '#56CCF2', magenta: '#D6336C', rojo: '#E03131' };
  const PINCEL = ['amarillo', 'verde', 'azul'];
  const HERRAMIENTAS = ['tachar', 'pincel', 'agente', 'texto'];
  /** De prueba: ⌘S aún no escribe en el PDF. Con el visto bueno del usuario, true (basta con ⌘R: la envoltura ya sabe guardar) */
  const GUARDA_EN_PDF = false;
  const guarda = () => GUARDA_EN_PDF || window.TCEE_PRUEBA_GUARDA === true;
  /** Un encargo es un subrayado magenta cuyo comentario lleva el tema: así se lee también en Acrobat y en Vista Previa */
  const ENCARGO = /^Encargo para el (?:tema )?([34]\.[AB]\.\d+):\s*([\s\S]*)$/i;
  const OTRAS = { Underline: 'Subrayado bajo', Squiggly: 'Subrayado ondulado', Ink: 'Trazo a mano', Square: 'Recuadro', Circle: 'Círculo',
    Line: 'Línea', Polygon: 'Polígono', PolyLine: 'Línea quebrada', Stamp: 'Sello', Caret: 'Inserción' };
  const AYUDAS = {
    pincel: 'Pincel: lo que selecciones se subraya (1, 2 y 3 cambian el color; Esc lo suelta).',
    tachar: 'Tachar: el texto que selecciones se tacha (Esc lo suelta).',
    agente: 'Agente: lo que selecciones va en un encargo para el agente de un tema (Esc lo suelta).',
    texto: 'Texto: haz clic donde quieras escribir en la página (Esc lo suelta).',
  };
  let herramienta = '';     // '' | 'tachar' | 'pincel' | 'agente' | 'texto': la de la paleta
  let colorPincel = 'amarillo';
  let seleccion = null;     // lo último seleccionado en el documento a la vista (evento «seleccion»): {doc, texto, lineas, zona, ancla, pantalla}
  let elegida = null;       // la marca pulsada, con su menú abierto (su id)
  let pantallaUltima = null;// dónde se seleccionó o se pulsó (en el hueco): ahí sale la ventanita
  let cuenta = 0;
  let dialogo = null;       // la ventanita abierta: {modo, d, m, nueva, lugar, tema, el}
  let temasTodos = null;    // el temario, para elegir el tema de un encargo

  const nuevoId = () => `tcee-${Date.now().toString(36)}-${(++cuenta).toString(36)}`;
  const hexDe = (m) => COLORES[m.color] || (/^#[0-9A-F]{6}$/i.test(m.color || '') ? m.color : (m.tipo === 'tachado' ? COLORES.rojo : COLORES.amarillo));
  const contenido = (m) => (m.tipo === 'encargo' ? `Encargo para el ${m.tema}: ${m.comentario || ''}`.trim() : (m.comentario || ''));
  /** El texto copiado de un PDF, sin los cortes de línea (ni los guiones de partir palabras) */
  const limpio = (t) => String(t || '').replace(/(\p{L})-\s*\n\s*(\p{Ll})/gu, '$1$2').replace(/\s+/g, ' ').trim();

  /** El nombre de un color de la Mesa si el de la anotación se le parece; si no, el suyo (#RRGGBB) */
  function nombreColor(hex, tipo) {
    const h = String(hex || '').toUpperCase();
    if (!/^#[0-9A-F]{6}$/.test(h)) return tipo === 'tachado' ? 'rojo' : 'amarillo';
    const rgb = (x) => [1, 3, 5].map((k) => parseInt(x.slice(k, k + 2), 16));
    let mejor = null, distancia = Infinity;
    for (const [n, c] of Object.entries(COLORES)) {
      const a = rgb(h), b = rgb(c);
      const dd = Math.hypot(a[0] - b[0], a[1] - b[1], a[2] - b[2]);
      if (dd < distancia) { distancia = dd; mejor = n; }
    }
    return distancia < 48 ? mejor : h;
  }

  /** Una marca que ya tenía el PDF (TCEE.swift, MesaMac.marcasLeidas) */
  function deLaEnvoltura(x) {
    const m = { id: x.id, tipo: x.tipo, clase: x.clase || '', color: nombreColor(x.color, x.tipo), lineas: x.lineas || [], texto: x.texto || '',
      comentario: x.comentario || '', enPDF: true };
    const e = m.tipo === 'subrayado' && ENCARGO.exec(m.comentario);
    if (e) { m.tipo = 'encargo'; m.tema = e[1]; m.comentario = e[2].trim(); m.color = 'magenta'; }
    return m;
  }

  /** La envoltura dibuja (o rehace) la marca en el documento abierto; en un cuadro de texto, contesta el sitio que ocupa */
  async function dibujar(d, m) {
    const r = await pedir('mesaMarcar', { doc: d.id, marca: { id: m.id, tipo: m.tipo, color: hexDe(m), lineas: m.lineas, comentario: contenido(m), texto: m.tipo === 'texto' ? m.texto : '' } });
    if (r && Array.isArray(r.lineas) && r.lineas.length) m.lineas = r.lineas;
    return !!r;
  }
  function cambiada(d, m) { d.sucias.add(m.id); d.cambios = true; }

  /** El recuadro de las líneas de la primera página de una marca o de lo seleccionado */
  function anclaDe(lineas) {
    const ls = (lineas || []).filter((l) => l.pagina === lineas[0].pagina);
    if (!ls.length) return null;
    const x0 = Math.min(...ls.map((l) => l.x)), y0 = Math.min(...ls.map((l) => l.y));
    const x1 = Math.max(...ls.map((l) => l.x + l.ancho)), y1 = Math.max(...ls.map((l) => l.y + l.alto));
    return { pagina: ls[0].pagina, x: x0, y: y0, ancho: x1 - x0, alto: y1 - y0 };
  }

  const B = (id, extra = {}) => ({ id, ...extra });
  function botonesDeSeleccion(s) {
    const xs = PINCEL.map((c) => B(c));
    if (!s.zona) xs.push(B('tachar'));
    xs.push(B('agente'), B('texto'), B('|'), B('comentario'), B('cuaderno', { apagado: true }));
    if (limpio(s.texto)) xs.push(B('copiar'));
    xs.push(B('recortar'));
    return xs;
  }
  function botonesDeMarca(m) {
    const xs = [];
    if (m.tipo === 'subrayado') xs.push(...PINCEL.map((c) => B(c, { marcado: m.color === c })), B('|'));
    if (m.tipo === 'encargo') xs.push(B('agente'));
    else xs.push(B('comentario'));
    if (limpio(m.texto) && m.tipo !== 'nota' && m.tipo !== 'otra') xs.push(B('copiar'));
    if (m.tipo !== 'nota' && m.tipo !== 'otra') xs.push(B('recortar'));
    xs.push(B('|'), B('borrar'));
    return xs;
  }
  function abrirMenu(botones, ancla) { if (ancla) pedir('mesaMenu', { mostrar: true, botones, ancla }); }
  const cerrarMenu = () => pedir('mesaMenu', { mostrar: false });

  /** Fuera lo seleccionado y la marca elegida (también en el documento, salvo conEnvoltura false) */
  function olvidarSeleccion(conEnvoltura = true) {
    seleccion = null;
    elegida = null;
    if (conEnvoltura) pedir('mesaSeleccion');
  }

  /** Una marca nueva con lo seleccionado */
  async function crear(tipo, color) {
    const d = doc(), s = seleccion;
    if (!d || !s || s.doc !== d.id || !s.lineas || !s.lineas.length) return null;
    const m = { id: nuevoId(), tipo, color: tipo === 'encargo' ? 'magenta' : tipo === 'tachado' ? 'rojo' : color || 'amarillo',
      lineas: s.lineas, texto: s.texto || '', comentario: '', zona: !!s.zona, enPDF: false };
    d.marcas.push(m);
    cambiada(d, m);
    olvidarSeleccion();
    await dibujar(d, m);
    pintar();
    return m;
  }

  async function borrar(d, m, { callado = false } = {}) {
    await pedir('mesaQuitarMarca', { doc: d.id, marca: m.id });
    d.marcas = d.marcas.filter((x) => x !== m);
    d.sucias.delete(m.id);
    if (m.enPDF) d.borradas.add(m.id);
    d.cambios = d.sucias.size > 0 || d.borradas.size > 0;
    if (elegida === m.id) elegida = null;
    cerrarMenu();
    pintar();
    if (!callado) decir('Marca borrada.');
  }

  /** Con algo seleccionado: la herramienta de la paleta, si hay una; si no, el menú */
  function alSeleccionar() {
    const s = seleccion;
    if (herramienta === 'pincel') { crear('subrayado', colorPincel); return; }
    if (herramienta === 'tachar') {
      if (s.zona) { decir('Tachar es para texto: selecciona el texto que quieras tachar.'); olvidarSeleccion(); } else crear('tachado');
      return;
    }
    if (herramienta === 'agente') { encargar(); return; }
    abrirMenu(botonesDeSeleccion(s), s.ancla);
  }

  /** Lo que se pulsa en el menú (evento «menu») o con 1, 2 y 3 */
  async function accion(a) {
    const d = doc();
    if (!d) return;
    const m = elegida ? d.marcas.find((x) => x.id === elegida) : null;
    const s = !m && seleccion && seleccion.doc === d.id ? seleccion : null;
    if (!m && !s) { cerrarMenu(); return; }
    if (PINCEL.includes(a)) {
      if (!m) { await crear('subrayado', a); return; }
      if (m.tipo === 'subrayado' && m.color !== a) { m.color = a; cambiada(d, m); await dibujar(d, m); pintar(); }
      elegida = null;
      cerrarMenu();
      return;
    }
    switch (a) {
      case 'tachar': if (s && !s.zona) await crear('tachado'); return;
      case 'agente':
        if (m && m.tipo === 'encargo') { cerrarMenu(); abrirDialogo('encargo', d, m); } else if (s) await encargar();
        return;
      case 'texto':
        if (s && s.ancla) { cerrarMenu(); const z = s.ancla; olvidarSeleccion(); abrirDialogo('texto', d, null, { lugar: { pagina: z.pagina, x: z.x + z.ancho + 6, y: z.y + z.alto } }); }
        return;
      case 'comentario':
        if (m) { cerrarMenu(); abrirDialogo('comentario', d, m); return; }
        { const n = await crear('subrayado', 'amarillo'); if (n) abrirDialogo('comentario', d, n, { nueva: true }); }
        return;
      case 'cuaderno': decir('Al cuaderno llega con los cuadernos (fase 3).'); return;
      case 'copiar': copiarConCita(d, m || s); return;
      case 'recortar': recortar(d, m || s); return;
      case 'borrar': if (m) borrar(d, m); return;
      default:
    }
  }

  /** Un encargo para el agente de un tema con lo seleccionado: la marca magenta y la ventanita para escribirlo y elegir el tema */
  async function encargar() {
    const m = await crear('encargo');
    if (m) abrirDialogo('encargo', doc(), m, { nueva: true });
  }

  /** Una marca pulsada: su menú (o, si es un cuadro de texto, su ventanita) y su comentario en la línea de estado */
  function pulsada(e) {
    const d = doc();
    const m = d && e.doc === d.id && d.marcas.find((x) => x.id === e.marca);
    if (!m) return;
    seleccion = null;
    elegida = m.id;
    if (m.tipo === 'texto') { abrirDialogo('texto', d, m); return; }
    if (m.comentario) decir(`${m.tipo === 'encargo' ? `Encargo para el ${m.tema}` : 'Comentario'}: ${corta(m.comentario, 160)}`);
    abrirMenu(botonesDeMarca(m), anclaDe(m.lineas));
    if (panel === 'marcas') pintar();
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

  /** Recortar: la zona (o lo seleccionado, con un poco de margen) como imagen al portapapeles */
  async function recortar(d, x) {
    cerrarMenu();
    const z = anclaDe(x.lineas);
    if (!z) return;
    const margen = x.zona ? 0 : 3;
    const r = await pedir('mesaRecortar', { doc: d.id, pagina: z.pagina, x: z.x - margen, y: z.y - margen, ancho: z.ancho + 2 * margen, alto: z.alto + 2 * margen });
    if (r) decir('Recorte copiado como imagen: pégalo en GoodNotes o donde quieras.');
  }

  /** Un botón de la paleta (evento «herramienta»): elige o suelta la herramienta (y el color del pincel) */
  function botonPaleta(b) {
    if (PINCEL.includes(b)) { colorPincel = b; herramienta = 'pincel'; } else if (HERRAMIENTAS.includes(b)) herramienta = herramienta === b ? '' : b;
    else return;
    ponerHerramienta();
  }
  function ponerHerramienta() {
    pedir('mesaHerramienta', { herramienta, color: colorPincel });
    guardado().poner('mesaColor', colorPincel);
    decir(herramienta ? AYUDAS[herramienta] : '');
    // con algo ya seleccionado, la herramienta se le aplica (como en Acrobat)
    if (seleccion && (herramienta === 'pincel' || herramienta === 'tachar' || herramienta === 'agente')) { cerrarMenu(); alSeleccionar(); }
  }

  /** Guarda en el mismo PDF lo cambiado (⌘S): lo añade al final del fichero, como Acrobat (TCEE.swift → scripts/mesa_guardar.py) */
  async function guardar(d = doc()) {
    if (!d) return false;
    if (!guarda()) {
      decir('De prueba: las marcas aún no se guardan en el PDF. Con tu visto bueno, ⌘S las guardará en el mismo fichero, como Acrobat.');
      return false;
    }
    if (!d.cambios) { decir('No hay cambios que guardar.'); return true; }
    const poner = d.marcas.filter((m) => d.sucias.has(m.id)).map((m) => ({ id: m.id, tipo: m.tipo, color: hexDe(m), lineas: m.lineas,
      comentario: contenido(m), texto: m.tipo === 'texto' ? m.texto : '' }));
    decir('Guardando en el PDF…');
    const r = await pedir('mesaGuardar', { doc: d.id, poner, quitar: [...d.borradas] }, 320000);
    if (!r) return false;
    for (const m of d.marcas) if (d.sucias.has(m.id)) m.enPDF = true;
    d.sucias.clear();
    d.borradas.clear();
    d.cambios = false;
    decir(r.incremental === false ? 'Guardado en el PDF (entero: estaba dañado y se ha reparado).' : 'Guardado en el PDF.');
    pintar();
    return true;
  }

  // ---------------------------------------------------------------- la ventanita: comentario, encargo, texto y cerrar sin guardar
  const PISTAS = {
    comentario: 'Tu comentario',
    encargo: 'Qué tiene que hacer el agente: comprobar un dato, añadir esto al tema…',
    texto: 'Lo que quieras escribir en la página',
  };

  /** modo: 'comentario' | 'encargo' | 'texto'. m: la marca (null: un cuadro de texto nuevo, en «lugar»). nueva: la marca se acaba
   *  de crear para esto, y Cancelar la quita */
  function abrirDialogo(modo, d, m, { nueva = false, lugar = null } = {}) {
    cerrarDialogo();
    const el = document.createElement('div');
    el.className = 'mesa-dlg-fondo';
    const titulo = { comentario: m && m.comentario ? 'Comentario' : 'Nuevo comentario', encargo: 'Encargo para el agente', texto: 'Texto en la página' }[modo];
    const valor = modo === 'texto' ? (m ? m.texto : '') : (m ? m.comentario || '' : '');
    const cita = modo !== 'texto' && m && limpio(m.texto) ? `<blockquote class="mesa-dlg-cita" style="--marca:${hexDe(m)}">${esc(corta(limpio(m.texto), 240))}</blockquote>` : '';
    const quitar = !m || nueva ? '' : modo === 'comentario' ? (m.comentario ? 'Quitar el comentario' : '') : modo === 'encargo' ? 'Borrar el encargo' : 'Borrar el texto';
    el.innerHTML = `<section class="mesa-dlg" role="dialog" aria-modal="true" aria-labelledby="mesa-dlg-titulo" data-modo="${modo}">
      <h2 id="mesa-dlg-titulo">${titulo}</h2>${cita}
      <textarea rows="${modo === 'encargo' ? 3 : 4}" placeholder="${esc(PISTAS[modo])}" aria-label="${esc(PISTAS[modo])}">${esc(valor)}</textarea>
      ${modo === 'encargo' ? `<div class="mesa-dlg-tema">
        <p class="mesa-dlg-rotulo" id="mesa-dlg-rotulo">Para el agente del tema</p>
        <div class="mesa-dlg-chips" role="group" aria-labelledby="mesa-dlg-rotulo"></div>
        <input type="search" class="mesa-dlg-buscar" placeholder="Otro tema: número o palabras del título" aria-label="Buscar otro tema">
        <ul class="mesa-dlg-lista" role="listbox" aria-label="Temas" hidden></ul>
      </div>` : ''}
      <p class="mesa-dlg-aviso" aria-live="polite"></p>
      <footer>${quitar ? `<button type="button" class="mesa-boton mesa-dlg-quitar" data-dlg="quitar">${quitar}</button>` : ''}<span class="mesa-dlg-hueco"></span>
        <button type="button" class="mesa-boton" data-dlg="cancelar">Cancelar</button>
        <button type="button" class="mesa-boton mesa-dlg-principal" data-dlg="guardar" title="⌘↩">${modo === 'encargo' ? 'Encargar' : 'Guardar'}</button></footer>
    </section>`;
    document.body.appendChild(el);
    dialogo = { modo, d, m, nueva, lugar, tema: (m && m.tema) || null, el };
    if (modo === 'encargo') pintarTemasDialogo();
    el.addEventListener('click', clicDialogo);
    el.addEventListener('input', (ev) => { if (ev.target.matches('.mesa-dlg-buscar')) buscarTemaDialogo(ev.target.value); });
    el.addEventListener('keydown', teclaDialogo);
    colocarDialogo();
    const area = el.querySelector('textarea');
    area.focus();
    area.setSelectionRange(area.value.length, area.value.length);
  }

  function cerrarDialogo() {
    if (!dialogo) return;
    dialogo.el.remove();
    dialogo = null;
    if (document.activeElement && document.activeElement !== document.body && !document.activeElement.isConnected) document.body.focus();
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
      top = hueco.top + p.y + p.alto + 10;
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
    const b = ev.target.closest('[data-dlg], [data-tema]');
    if (!b || !dialogo) return;
    if (b.dataset.tema) { elegirTemaDialogo(b.dataset.tema); return; }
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
      const primero = dialogo && dialogo.el.querySelector('.mesa-dlg-lista [data-tema]');
      if (primero) elegirTemaDialogo(primero.dataset.tema);
    }
  }

  async function aceptarDialogo() {
    const g = dialogo;
    if (!g || g.modo === 'cerrar') return;
    const texto = g.el.querySelector('textarea').value.trim();
    const { d } = g;
    let m = g.m;
    if (g.modo === 'encargo') {
      if (!g.tema) { avisoDialogo('Elige el tema de su agente.'); return; }
      if (!texto) { avisoDialogo('Escribe qué tiene que hacer el agente.'); return; }
      m.tema = g.tema;
      m.comentario = texto;
      cerrarDialogo();
      cambiada(d, m);
      await dibujar(d, m);
      const recientes = [g.tema, ...guardado().leer('mesaTemasRecientes', []).filter((c) => c !== g.tema)].slice(0, 5);
      guardado().poner('mesaTemasRecientes', recientes);
      const pagina = (m.lineas[0] && m.lineas[0].pagina) || d.pagina;
      const tema = temasTodos && temasTodos.find((t) => t.codigo === g.tema);
      const enviado = window.AgenteTema && window.AgenteTema.encargoDeMesa
        && window.AgenteTema.encargoDeMesa(g.tema, tema ? tema.titulo : '', `${limpio(m.texto) ? `«${corta(limpio(m.texto), 300)}» ` : ''}${citaDe(d, pagina)}: ${texto}`);
      decir(enviado ? `Encargo para el ${g.tema} apuntado: lo verás en su agente.` : `Encargo para el ${g.tema} apuntado en el documento.`);
      pintar();
      return;
    }
    if (g.modo === 'comentario') {
      cerrarDialogo();
      if (!texto && g.nueva) { await borrar(d, m, { callado: true }); return; }
      if (texto === (m.comentario || '')) return;
      m.comentario = texto;
      cambiada(d, m);
      await dibujar(d, m);
      decir(texto ? 'Comentario puesto.' : 'Comentario quitado.');
      pintar();
      return;
    }
    // texto
    cerrarDialogo();
    if (!texto) { if (m) await borrar(d, m); return; }
    if (!m) {
      m = { id: nuevoId(), tipo: 'texto', color: '#1C1C1F', lineas: [{ pagina: g.lugar.pagina, x: g.lugar.x, y: g.lugar.y, ancho: 0, alto: 0 }],
        texto, comentario: '', enPDF: false };
      d.marcas.push(m);
    } else if (texto === m.texto) return;
    m.texto = texto;
    cambiada(d, m);
    await dibujar(d, m);
    pintar();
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
    if (g.modo === 'comentario') {
      g.m.comentario = '';
      cambiada(g.d, g.m);
      await dibujar(g.d, g.m);
      decir('Comentario quitado.');
      pintar();
    } else await borrar(g.d, g.m);
  }

  // los temas para un encargo: los del documento (el suyo, si es el PDF de un tema; el de su carpeta de CECO o del Repositorio) y
  // los últimos que has usado; los demás, buscándolos
  function temasPropuestos(d) {
    const xs = [];
    const t = temaDe(d.datos);
    if (t) xs.push(t);
    const r = /(Tercer|Cuarto)[ _-]+Ejercicio[\\/]+Parte[ _-]+([AB])[\\/]+0*(\d+)\b/i.exec(d.ruta || '');
    if (r) xs.push(`${/tercer/i.test(r[1]) ? 3 : 4}.${r[2].toUpperCase()}.${Number(r[3])}`);
    for (const c of guardado().leer('mesaTemasRecientes', [])) if (/^[34]\.[AB]\.\d+$/.test(c)) xs.push(c);
    return [...new Set(xs)].slice(0, 6);
  }

  async function pintarTemasDialogo() {
    const g = dialogo;
    if (!g) return;
    const xs = temasPropuestos(g.d);
    if (g.tema && !xs.includes(g.tema)) xs.unshift(g.tema);
    if (!g.tema && xs.length) g.tema = xs[0];
    const chips = g.el.querySelector('.mesa-dlg-chips');
    chips.innerHTML = xs.length ? xs.map((c) => `<button type="button" class="mesa-dlg-chip" data-tema="${esc(c)}" aria-pressed="${c === g.tema}">${esc(c)}</button>`).join('')
      : '<span class="mesa-dlg-nada">Busca el tema debajo.</span>';
    if (!temasTodos && window.Datos && window.Datos.temario) {
      try { const t = await window.Datos.temario(); temasTodos = (t && t.temas) || []; } catch { temasTodos = []; }
    }
    if (dialogo !== g) return;
    for (const b of chips.querySelectorAll('[data-tema]')) {
      const t = temasTodos && temasTodos.find((x) => x.codigo === b.dataset.tema);
      if (t) b.title = t.titulo;
    }
    const q = g.el.querySelector('.mesa-dlg-buscar');
    if (q && q.value) buscarTemaDialogo(q.value);   // lo escrito antes de tener el temario
    avisoTema();
  }

  function avisoTema() {
    const g = dialogo;
    if (!g || g.modo !== 'encargo') return;
    const t = g.tema && temasTodos && temasTodos.find((x) => x.codigo === g.tema);
    avisoDialogo(g.tema ? `Irá al agente del ${g.tema}${t ? `: ${corta(t.titulo, 70)}` : ''}.` : '');
  }

  function elegirTemaDialogo(codigo) {
    const g = dialogo;
    if (!g) return;
    g.tema = codigo;
    const chips = g.el.querySelector('.mesa-dlg-chips');
    if (!chips.querySelector(`[data-tema="${codigo}"]`)) {
      const vacio = chips.querySelector('.mesa-dlg-nada');
      if (vacio) vacio.remove();
      chips.insertAdjacentHTML('afterbegin', `<button type="button" class="mesa-dlg-chip" data-tema="${esc(codigo)}">${esc(codigo)}</button>`);
    }
    for (const b of chips.querySelectorAll('[data-tema]')) b.setAttribute('aria-pressed', String(b.dataset.tema === codigo));
    const lista = g.el.querySelector('.mesa-dlg-lista');
    lista.hidden = true;
    g.el.querySelector('.mesa-dlg-buscar').value = '';
    avisoTema();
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
    lista.innerHTML = xs.length ? xs.map((x) => `<li role="option"><button type="button" data-tema="${esc(x.codigo)}"><b>${esc(x.codigo)}</b> ${esc(corta(x.titulo, 64))}</button></li>`).join('')
      : '<li class="mesa-dlg-nada">Ningún tema con eso.</li>';
    lista.hidden = false;
  }

  /** Cerrar un documento con marcas sin guardar (solo cuando ⌘S ya guarda): Guardar, No guardar o Cancelar */
  function preguntarAlCerrar(d) {
    return new Promise((listo) => {
      cerrarDialogo();
      const el = document.createElement('div');
      el.className = 'mesa-dlg-fondo';
      el.innerHTML = `<section class="mesa-dlg" role="alertdialog" aria-modal="true" aria-labelledby="mesa-dlg-titulo" aria-describedby="mesa-dlg-texto" data-modo="cerrar">
        <h2 id="mesa-dlg-titulo">¿Guardar las marcas de «${esc(corta(d.titulo, 60))}»?</h2>
        <p id="mesa-dlg-texto" class="mesa-dlg-texto">Si no las guardas, los cambios en sus marcas se pierden al cerrarlo.</p>
        <footer><button type="button" class="mesa-boton" data-dlg="descartar">No guardar</button><span class="mesa-dlg-hueco"></span>
          <button type="button" class="mesa-boton" data-dlg="cancelar">Cancelar</button>
          <button type="button" class="mesa-boton mesa-dlg-principal" data-dlg="guardar">Guardar</button></footer>
      </section>`;
      document.body.appendChild(el);
      const fin = (que) => { cerrarDialogo(); listo(que); };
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

  // ---------------------------------------------------------------- pintar
  function pintar() {
    if (!raiz) return;
    const d = doc();
    const conDoc = !!d;
    const a = document.activeElement;
    const enBuscador = !!(a && a.matches && a.matches('.mesa-buscar input'));
    const lateral = conDoc && (panel === 'indice' || panel === 'marcas');
    const listaAntes = raiz.querySelector('.mesa-indice');
    const desplazado = listaAntes ? listaAntes.scrollTop : 0;
    raiz.innerHTML = `<section class="mesa${lateral ? ` con-indice con-${panel}` : ''}${conDoc ? '' : ' sin-barra'}">
      <header class="mesa-pestanas">
        <div class="mesa-lista" role="tablist" aria-label="Documentos abiertos">${docs.map((x) => `
          <div class="mesa-pestana${x.id === activo ? ' activa' : ''}${x.vacia ? ' vacia' : ''}" role="tab" tabindex="0" aria-selected="${x.id === activo}" data-doc="${x.id}"${x.vacia ? '' : ` title="${esc(x.ruta)}"`}>
            <span class="mesa-p-titulo">${esc(x.titulo)}</span>${!x.vacia && x.cambios ? '<span class="mesa-p-cambios" title="Marcas sin guardar en el PDF" aria-label="marcas sin guardar"></span>' : ''}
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
          <button type="button" class="mesa-boton" data-panel="marcas" aria-pressed="${panel === 'marcas'}">Marcas${d.marcas.length ? ` <span class="mesa-num">${d.marcas.length}</span>` : ''}</button>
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
        ${lateral ? `<aside class="mesa-indice" aria-label="${panel === 'marcas' ? 'Marcas del documento' : 'Índice del documento'}">${panel === 'marcas' ? pintarMarcas(d) : pintarIndice(d)}</aside>` : ''}
        <div class="mesa-hueco">${conDoc ? '' : pintarVacia()}</div>
      </div>
    </section>`;
    pintarBusqueda();
    const listaAhora = raiz.querySelector('.mesa-indice');
    if (listaAhora && desplazado) listaAhora.scrollTop = desplazado;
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

  const nombreTipo = (m) => ({ subrayado: 'Subrayado', tachado: 'Tachado', encargo: m.tema ? `Encargo · ${m.tema}` : 'Encargo', texto: 'Texto', nota: 'Nota' }[m.tipo] || OTRAS[m.clase] || 'Anotación');

  /** La lista de marcas del documento, por páginas y de arriba abajo */
  function pintarMarcas(d) {
    const arriba = (m) => { const l = m.lineas[0] || { y: 0, alto: 0 }; return l.y + l.alto; };
    const xs = [...d.marcas].sort((a, b) => ((a.lineas[0] || {}).pagina || 0) - ((b.lineas[0] || {}).pagina || 0) || arriba(b) - arriba(a)
      || ((a.lineas[0] || {}).x || 0) - ((b.lineas[0] || {}).x || 0));
    const cab = `<div class="mesa-marcas-cab"><p class="mesa-marcas-n"><b>${xs.length}</b> ${xs.length === 1 ? 'marca' : 'marcas'}</p>`
      + `<p class="mesa-marcas-prueba">${guarda() ? (d.cambios ? 'Con cambios sin guardar: ⌘S los guarda en el PDF.' : 'Todo guardado en el PDF.') : 'De prueba: aún no se guardan en el PDF y se pierden al cerrarlo.'}</p></div>`;
    if (!xs.length) {
      return `${cab}<p class="mesa-indice-vacio">Selecciona texto, o arrastra un recuadro sobre una figura, y sale el menú para subrayar, comentar o hacer un encargo. La paleta de la derecha deja una herramienta puesta.</p>`;
    }
    let pagina = 0;
    return `${cab}<ol class="mesa-marcas-lista">${xs.map((m) => {
      const p = (m.lineas[0] || {}).pagina || 0;
      const titulo = p !== pagina ? `<li class="mesa-marcas-pag" aria-hidden="true">pág. ${p}</li>` : '';
      pagina = p;
      const texto = limpio(m.texto);
      return `${titulo}<li><div class="mesa-marca${m.id === elegida ? ' elegida' : ''}${m.tipo === 'encargo' ? ' encargo' : ''}" data-marca="${esc(m.id)}" role="button" tabindex="0" style="--marca:${hexDe(m)}" aria-label="${esc(`${nombreTipo(m)}, página ${p}`)}">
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
    c.textContent = !busca.texto ? '' : busca.n ? `${busca.i + 1} de ${busca.n}` : 'Nada';
    for (const b of raiz.querySelectorAll('[data-buscar]')) b.disabled = !busca.n;
  }

  function pintarPagina() {
    const d = doc();
    if (!raiz || !d) return;
    const i = raiz.querySelector('.mesa-pagina input');
    if (i && document.activeElement !== i) i.value = d.pagina;
    const ind = raiz.querySelector('.mesa-indice');
    if (ind && panel === 'indice') {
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
    await irA(z.pagina, z);
    if (m.comentario) decir(`${m.tipo === 'encargo' ? `Encargo para el ${m.tema}` : 'Comentario'}: ${corta(m.comentario, 160)}`);
    if (m.tipo !== 'texto') abrirMenu(botonesDeMarca(m), z);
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
    if (t.matches('.mesa-marca') && (ev.key === 'Enter' || ev.key === ' ')) { ev.preventDefault(); irAMarca(t.dataset.marca); }
  }

  /** Teclas de la pantalla (app.js) cuando el foco no está en un campo: moverse por el documento, copiar, el zoom y las marcas
   *  (1, 2 y 3: subrayar lo seleccionado en ese color o elegirlo para el pincel; Esc: soltar lo seleccionado o la herramienta;
   *  ⌫: borrar la marca pulsada) */
  function tecla(ev) {
    if (!raiz || !doc() || dialogo) return false;
    const t = ev.target;
    if (t && (t.matches('input, textarea, select, [contenteditable="true"]'))) return false;
    if (t && t.closest && t.closest('button, [role="tab"], [role="button"]') && (ev.key === ' ' || ev.key === 'Enter')) return false;   // pulsar el botón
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
    if (/^[123]$/.test(ev.key)) {
      const c = PINCEL[Number(ev.key) - 1];
      if (seleccion || elegida) accion(c); else { colorPincel = c; herramienta = 'pincel'; ponerHerramienta(); }
      return true;
    }
    if (ev.key === 'Escape') {
      if (seleccion || elegida) { olvidarSeleccion(); decir(''); return true; }
      if (herramienta) { herramienta = ''; ponerHerramienta(); return true; }
      return false;
    }
    if ((ev.key === 'Backspace' || ev.key === 'Delete') && elegida) {
      const d = doc();
      const x = d.marcas.find((y) => y.id === elegida);
      if (x) borrar(d, x);
      return true;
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
        if (habia && panel === 'marcas') pintar();
        return;
      }
      seleccion = e;
      elegida = null;
      pantallaUltima = e.pantalla && e.pantalla.ancho != null ? e.pantalla : null;
      alSeleccionar();
    } else if (e.tipo === 'menu') {
      if (!dialogo) accion(e.accion);
    } else if (e.tipo === 'herramienta') {
      botonPaleta(e.boton);
    } else if (e.tipo === 'marcaPulsada') {
      if (dialogo) return;
      pantallaUltima = e.pantalla || null;
      pulsada(e);
    } else if (e.tipo === 'clicTexto') {
      const d = doc();
      if (!d || e.doc !== d.id || dialogo) return;
      pantallaUltima = e.pantalla || null;
      olvidarSeleccion(false);
      abrirDialogo('texto', d, null, { lugar: { pagina: e.pagina, x: e.x, y: e.y } });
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
    if (raiz) { raiz.onclick = null; raiz.oninput = null; raiz.onkeydown = null; }
    raiz = null;
    ultimoMarco = '';
    document.body.classList.remove('mesa-debajo');
    marco();
  }

  // ---------------------------------------------------------------- atajos (comandos.js: se cambian en Ajustes › General)
  const conDoc = () => !!(raiz && doc());
  const elegirHerramienta = (h) => () => { herramienta = herramienta === h ? '' : h; ponerHerramienta(); };
  const ORDENES = [
    ['mesa.buscar', 'Buscar en el documento', 'El buscador de la Mesa: ↩ va al siguiente, ⇧↩ al anterior y Esc lo borra.', '⌘P', conDoc, enfocarBusqueda],
    ['mesa.abrir', 'Abrir un documento en la Mesa', 'El panel de abrir del Mac, para elegir uno o varios PDF.', '⌘O', () => !!raiz, elegir],
    ['mesa.nueva', 'Nueva pestaña en la Mesa', 'Una pestaña vacía, donde abrir o soltar otro documento.', '⌘T', () => !!raiz, nueva],
    ['mesa.cerrar', 'Cerrar la pestaña', 'Cierra la pestaña a la vista de la Mesa.', '⌘W', () => !!(raiz && pestana()), () => cerrar(activo)],
    ['mesa.guardar', 'Guardar las marcas en el PDF', 'Guarda las marcas en el mismo PDF, añadiendo los cambios al final del fichero, como Acrobat.', '⌘S', conDoc, () => guardar()],
    ['mesa.indice', 'Índice del documento', 'Enseña u oculta el índice a la izquierda.', null, conDoc, () => cambiarPanel('indice')],
    ['mesa.miniaturas', 'Miniaturas del documento', 'Enseña u oculta las miniaturas de las páginas a la izquierda.', null, conDoc, () => cambiarPanel('miniaturas')],
    ['mesa.marcas', 'Marcas del documento', 'Enseña u oculta la lista de marcas a la izquierda.', null, conDoc, () => cambiarPanel('marcas')],
    ['mesa.pincel', 'Pincel (subrayar)', 'Lo que selecciones se subraya. Con la Mesa a la vista, 1, 2 y 3 eligen amarillo, verde o azul (o subrayan lo seleccionado) y Esc suelta la herramienta.', null, conDoc, elegirHerramienta('pincel')],
    ['mesa.tachar', 'Tachar', 'El texto que selecciones se tacha. Esc suelta la herramienta.', null, conDoc, elegirHerramienta('tachar')],
    ['mesa.agente', 'Encargo para el agente de un tema', 'Lo que selecciones va en un encargo para el agente del tema que elijas. Esc suelta la herramienta.', null, conDoc, elegirHerramienta('agente')],
    ['mesa.texto', 'Texto en la página', 'Un clic en la página pone un cuadro de texto. Esc suelta la herramienta.', null, conDoc, elegirHerramienta('texto')],
  ];
  for (const [id, titulo, descripcion, teclas, puede, hacer] of ORDENES) {
    const o = { id, titulo, descripcion, seccion: 'Mesa', donde: 'mesa', puede, hacer };
    if (teclas) o.teclas = teclas;
    window.Comandos.definir(o);
  }

  // al cargar la página (también con ⌘R), la envoltura olvida los documentos de antes y oculta su vista hasta que la Mesa la pida
  if (nativo()) window.Nativo.pedir('mesaReiniciar', {}).catch(() => {});

  return { mostrar, ocultar, tecla, evento, resumen: () => ({ activa: doc() ? doc().titulo : null, n: docs.length, marcas: doc() ? doc().marcas.length : 0 }) };
})();
