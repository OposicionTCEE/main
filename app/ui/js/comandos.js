// Órdenes y atajos de teclado de la app (main/APP.md §19, 7/12/2026). Un solo sitio para las teclas con ⌘, ⌃ o ⌥ que hacen algo
// del entorno (cambiar de sección, plegar el menú, resaltar, rodear de color…), como el registro de órdenes de VS Code:
//   - Cada parte declara sus órdenes junto al código que las hace, con Comandos.definir({id, titulo, donde, teclas, hacer…}): el
//     «código tipo», una declaración por orden y sin listas aparte. La ventana de atajos (atajos.js) las encuentra todas.
//   - Las acciones con botón salen solas: al buscar en la ventana de atajos se lee el código de las pantallas y cada botón con un
//     atributo data-* fijo pasa a ser una orden con su texto («Nueva clase», «Corregir mi resumen»…). Su atajo pulsa el botón si
//     está a la vista.
//   - Un solo escuchador de teclas, el primero de la página (fase de captura), decide qué orden toca según dónde se está.
// No son atajos y no pasan por aquí (decisión del usuario, 7/12/2026): Esc, Intro, las flechas, el espacio, las letras del Test,
// ⌘B, ⌘I, ⌘F y los de macOS. Los cambios son de prueba (en memoria): al recargar, vuelven los de fábrica. Los tres atajos que tiene
// también el menú de la envoltura (Ajustes…, el menú lateral y Recargar) se le mandan con la op «menuAtajos» (0.7); con una app
// anterior, quedan fijos.
'use strict';
window.Comandos = (() => {
  // ---------------------------------------------------------------- combinaciones: {ctrl, alt, shift, meta, code, tecla}
  // code: la tecla física (KeyK, Digit1, ArrowLeft, Comma…), para que valga con cualquier distribución; tecla: cómo se escribe.
  const MOD = [['ctrl', '⌃'], ['alt', '⌥'], ['shift', '⇧'], ['meta', '⌘']];   // el orden de macOS
  const ESPECIALES = { ArrowLeft: '←', ArrowRight: '→', ArrowUp: '↑', ArrowDown: '↓', Tab: 'Tab', Enter: '↩', Space: 'Espacio',
    Backspace: '⌫', Delete: '⌦', Home: 'Inicio', End: 'Fin', PageUp: 'RePág', PageDown: 'AvPág', Escape: 'Esc' };
  const PUNTUACION = { Comma: ',', Period: '.', Slash: '/', Minus: '-', Equal: '=', Semicolon: ';', Quote: "'", BracketLeft: '[',
    BracketRight: ']', Backslash: '\\', Backquote: '`', IntlBackslash: '<' };
  const CODIGO_DE = Object.fromEntries([...Object.entries(ESPECIALES), ...Object.entries(PUNTUACION)].map(([c, t]) => [t, c]));
  const simbolos = (c) => MOD.map(([m, s]) => (c[m] ? s : '')).join('');

  /** Una combinación escrita («⌥⌘K», «⌃Tab», «⌘,») → objeto; null si no se entiende */
  function analizar(texto) {
    if (!texto) return null;
    const c = { ctrl: false, alt: false, shift: false, meta: false, code: '', tecla: '' };
    let i = 0;
    for (; i < texto.length; i++) {
      const m = MOD.find(([, s]) => s === texto[i]);
      if (!m) break;
      c[m[0]] = true;
    }
    const k = texto.slice(i);
    c.code = CODIGO_DE[k] || (/^[A-Z]$/.test(k) ? `Key${k}` : /^[0-9]$/.test(k) ? `Digit${k}` : /^F\d{1,2}$/.test(k) ? k : '');
    c.tecla = k;
    return c.code ? c : null;
  }
  /** Lo que identifica una combinación (dos con la misma clave son la misma) */
  const clave = (c) => (c ? `${simbolos(c)}${c.code}` : '');
  /** Cómo se enseña: ⌃⌥⇧⌘ y la tecla */
  const texto = (c) => (c ? `${simbolos(c)}${c.tecla || ESPECIALES[c.code] || PUNTUACION[c.code] || c.code.replace(/^(Key|Digit)/, '')}` : '');
  /** La combinación de una pulsación (null si es solo un modificador) */
  function deEvento(ev) {
    const code = ev.code || '';
    if (!code || /^(Shift|Control|Alt|Meta|OS|CapsLock|Fn)/.test(code)) return null;
    let tecla = ESPECIALES[code] || (/^Key[A-Z]$/.test(code) ? code.slice(3) : /^Digit\d$/.test(code) ? code.slice(5) : /^F\d{1,2}$/.test(code) ? code : '');
    // la de tu teclado (Ñ, Ç, º…): con ⌥ se escribiría otro símbolo, así que entonces se usa la del teclado de EE. UU.
    if (!tecla) tecla = !ev.altKey && ev.key && ev.key.length === 1 ? ev.key.toUpperCase() : (PUNTUACION[code] || code);
    return { ctrl: !!ev.ctrlKey, alt: !!ev.altKey, shift: !!ev.shiftKey, meta: !!ev.metaKey, code, tecla };
  }

  // ---------------------------------------------------------------- las órdenes
  const ordenes = new Map();     // id → orden (las declaradas y, tras descubrirlas, las de los botones)
  const cambios = new Map();     // id → combinación o null (sin atajo): de prueba, en memoria
  const reclamados = new Set();  // selectores de botones que ya hace una orden declarada (no salen dos veces)
  const oyentes = new Set();
  let descubiertas = null;       // promesa: las acciones de botón, leídas una vez

  /**
   * Declara una orden. o: {
   *   id, titulo, descripcion?,
   *   seccion: dónde se agrupa en la lista ('General', 'Editor', 'Al escribir', 'Idiomas'…),
   *   donde: dónde vale: 'app' (en toda la app, también escribiendo en un campo), 'editor', 'escritura' (escribiendo en el editor)
   *          o una sección ('temas', 'calendario', 'cante', 'test', 'idiomas'),
   *   teclas?: la de fábrica («⌥⌘K»), hacer(ev) (si devuelve false, la tecla sigue su camino), puede?() (si ahora no se puede, igual),
   *   menu?: 'ajustes' | 'menuLateral' | 'recargar' (la misma orden en el menú de la envoltura: su atajo se le manda),
   *   nativo?: la hace el menú de la envoltura (la página no toca la tecla si la hay),
   *   conMayus?: con ⇧ hace lo contrario (el carrusel: ⌃⇧Tab), así que la combinación con ⇧ también es suya,
   *   boton?: selector del botón que hace lo mismo (no sale aparte entre las acciones de botón)
   * }
   */
  function definir(o) {
    const d = { ...o, defecto: analizar(o.teclas) };
    ordenes.set(o.id, d);
    if (o.boton) reclamados.add(o.boton);
    avisar();
    return d;
  }
  /** El atajo de una orden ahora (null: sin atajo) */
  const atajo = (id) => {
    const o = ordenes.get(id);
    if (!o) return null;
    return cambios.has(id) ? cambios.get(id) : o.defecto;
  };
  /** ¿Esta pulsación es el atajo de la orden id? (para quien la trata aparte, como la hoja de atajos al cerrarse) */
  const coincide = (id, ev) => { const a = atajo(id); return !!a && clave(a) === clave(deEvento(ev)); };

  // ---------------------------------------------------------------- dónde se está
  const SECCIONES = ['temas', 'editor', 'mesa', 'calendario', 'cante', 'test', 'idiomas', 'relaciones'];
  const seccionVista = () => { const s = location.hash.slice(1).split('?')[0]; return SECCIONES.includes(s) ? s : 'temas'; };
  /** Lo que tapa la pantalla (la ventana de Ajustes, la hoja de atajos, un diálogo de Idiomas…): la de más arriba, o null */
  function capaEncima() {
    const xs = [...document.querySelectorAll('[aria-modal="true"], .idi-dlg-fondo')].filter((x) => x.isConnected && x.getClientRects().length);
    return xs.length ? xs[xs.length - 1] : null;
  }
  /** ¿Pueden estar activas a la vez dos órdenes de estos sitios? Solo entonces choca que tengan la misma tecla */
  function sePisan(a, b) {
    if (a === 'app' || b === 'app') return true;
    const ed = (x) => x === 'editor' || x === 'escritura';
    if (ed(a) && ed(b)) return true;
    return a === b;
  }
  /** El botón de una acción, si se puede pulsar ahora: a la vista, sin desactivar y no tapado (con algo encima, solo los de encima) */
  function botonVisible(sel) {
    const capa = capaEncima();
    for (const el of (capa || document).querySelectorAll(sel)) {
      if (el.disabled || el.closest('[inert]') || !el.getClientRects().length) continue;
      return el;
    }
    return null;
  }
  function activa(o) {
    if (o.donde === 'app') return true;
    if (o.esBoton) return seccionVista() === o.donde;
    if (capaEncima()) return false;
    if (o.donde === 'editor') return seccionVista() === 'editor';
    if (o.donde === 'escritura') return seccionVista() === 'editor' && !!(window.Escritura && window.Escritura.enFoco && window.Escritura.enFoco());
    return seccionVista() === o.donde;
  }
  const conEnvoltura = () => !!(window.Nativo && window.Nativo.disponible());

  // ---------------------------------------------------------------- el escuchador de teclas (el primero de la página)
  let grabacion = null;   // {alGrabar(c), alCancelar(), alModificadores(ev)}: la ventana de atajos espera una combinación
  window.addEventListener('keydown', (ev) => {
    if (grabacion) { grabar(ev); return; }
    if (ev.isComposing || !(ev.metaKey || ev.ctrlKey || ev.altKey)) return;   // los atajos llevan siempre ⌘, ⌃ o ⌥
    if (window.App && window.App.carruselAbierto && window.App.carruselAbierto()) return;   // con el carrusel abierto, sus teclas (app.js)
    const k = clave(deEvento(ev));
    if (!k) return;
    for (const o of ordenes.values()) {
      const a = atajo(o.id);
      if (!a || (clave(a) !== k && !(o.conMayus && !a.shift && clave({ ...a, shift: true }) === k)) || !activa(o)) continue;
      if (o.nativo && conEnvoltura()) return;   // la hace el menú de la app (p. ej., Recargar)
      if (o.puede && !o.puede()) continue;
      let r;
      try { r = o.hacer(ev); } catch (e) { console.error(e); }
      if (r === false) continue;
      ev.preventDefault();
      ev.stopImmediatePropagation();
      return;
    }
  }, true);
  window.addEventListener('keyup', (ev) => { if (grabacion && grabacion.alModificadores) grabacion.alModificadores(ev); }, true);

  function grabar(ev) {
    ev.preventDefault();
    ev.stopImmediatePropagation();
    const g = grabacion;
    if (ev.key === 'Escape' && !ev.metaKey && !ev.ctrlKey && !ev.altKey) { grabacion = null; if (g.alCancelar) g.alCancelar(); return; }
    const c = deEvento(ev);
    if (!c) { if (g.alModificadores) g.alModificadores(ev); return; }
    grabacion = null;
    g.alGrabar(c);
  }
  /** La ventana de atajos espera una combinación: la siguiente pulsación (salvo Esc, que cancela) es para ella y no hace nada más */
  function empezarGrabacion(g) { grabacion = g; }
  function cancelarGrabacion() { const g = grabacion; grabacion = null; if (g && g.alCancelar) g.alCancelar(); }

  // ---------------------------------------------------------------- qué combinaciones valen
  // Las de macOS y las de edición del Mac: nunca (la app no las recibe o dejarían de hacer lo de siempre)
  const RESERVADAS = new Map([
    ['⌘Q', 'salir de la app'], ['⌘H', 'ocultar la app'], ['⌥⌘H', 'ocultar las demás apps'], ['⌘M', 'minimizar la ventana'],
    ['⌘C', 'copiar'], ['⌘V', 'pegar'], ['⌘X', 'cortar'], ['⌘A', 'seleccionar todo'], ['⌘Z', 'deshacer'], ['⇧⌘Z', 'rehacer'],
    ['⌃⌘F', 'pantalla completa'], ['⌘Tab', 'cambiar de app'], ['⇧⌘Tab', 'cambiar de app'], ['⌘Espacio', 'Spotlight'],
    ['⌃Espacio', 'cambiar de teclado'], ['⇧⌘3', 'capturar la pantalla'], ['⇧⌘4', 'capturar una parte'], ['⇧⌘5', 'capturas'],
    ['⌘←', 'ir al principio de la línea'], ['⌘→', 'ir al final de la línea'], ['⌘↑', 'ir al principio'], ['⌘↓', 'ir al final'],
    ['⇧⌘←', 'seleccionar hasta el principio de la línea'], ['⇧⌘→', 'seleccionar hasta el final de la línea'],
    ['⌥←', 'moverse por palabras'], ['⌥→', 'moverse por palabras'], ['⇧⌥←', 'seleccionar por palabras'], ['⇧⌥→', 'seleccionar por palabras'],
    ['⌥⌫', 'borrar la palabra'], ['⌘⌫', 'borrar la línea'],
  ].map(([t, que]) => [clave(analizar(t)), que]));
  // Teclas que ya hacen algo fijo en un sitio (no son atajos: no salen en la lista y no se pueden quitar)
  const FIJAS = [['⌘B', 'escritura', 'Negrita'], ['⌘I', 'escritura', 'Cursiva'], ['⌘S', 'editor', 'Guardar (avisa de que aún no se guarda)'],
    ['⌘F', 'editor', 'Buscar en el LaTeX'], ['⌘↩', 'editor', 'Terminar de cambiar un bloque'], ['⌘F', 'temas', 'Buscar un tema']]
    .map(([t, donde, titulo]) => ({ fija: true, clave: clave(analizar(t)), donde, titulo }));
  let menuFijo = false;   // la app instalada es anterior a la 0.7: los atajos de su menú no se pueden cambiar

  /** Por qué no vale una combinación para la orden id (null si vale) */
  function problema(c, id) {
    const o = ordenes.get(id);
    if (o && o.menu && menuFijo) return 'Este atajo también es del menú de la app: para cambiarlo, reinstala la app (versión 0.7 o posterior).';
    if (!c.meta && !c.ctrl && !c.alt) return 'Un atajo lleva ⌘, ⌃ o ⌥ (con ⇧ si quieres): sin ellos, la tecla se escribiría.';
    if (c.code === 'Escape') return 'Esc no puede ser un atajo: sirve para cancelar.';
    const r = RESERVADAS.get(clave(c));
    if (r) return `${texto(c)} es del Mac (${r}): no se puede usar.`;
    if (c.alt && !c.meta && !c.ctrl && !/^Key[A-Z]$/.test(c.code) && !/^F\d{1,2}$/.test(c.code)) {
      return `⌥ sola con esa tecla escribe un símbolo o mueve el cursor (en el teclado español, ⌥ da @, #, \\, |, [, ], {, }…): añade ⌘ o ⌃.`;
    }
    if (menuFijo) {
      const deMenu = [...ordenes.values()].find((x) => x.menu && x.id !== id && clave(atajo(x.id)) === clave(c));
      if (deMenu) return `${texto(c)} es «${deMenu.titulo}» en el menú de la app: con esta versión no se puede cambiar (reinstálala).`;
    }
    return null;
  }
  /** Aviso (no impide): ⌥ y una letra escriben un símbolo */
  const avisoAlt = (c) => (c && c.alt && !c.meta && !c.ctrl && /^Key[A-Z]$/.test(c.code)
    ? `Con ${texto(c)} el teclado escribe un símbolo (∫, €, ß…): mientras sea un atajo, no podrás escribirlo.` : '');

  /** Las órdenes (y teclas fijas) que ya usan la combinación c donde también valdría la orden id */
  function conflictos(c, id) {
    const o = ordenes.get(id);
    if (!o || !c) return [];
    const k = clave(c);
    const propias = [k];
    if (o.conMayus && !c.shift) propias.push(clave({ ...c, shift: true }));
    const xs = [];
    for (const x of ordenes.values()) {
      if (x.id === id || !sePisan(x.donde, o.donde)) continue;
      const a = atajo(x.id);
      if (!a) continue;
      const suyas = [clave(a)];
      if (x.conMayus && !a.shift) suyas.push(clave({ ...a, shift: true }));
      if (suyas.some((s) => propias.includes(s))) xs.push(x);
    }
    for (const f of FIJAS) if (propias.includes(f.clave) && sePisan(f.donde, o.donde)) xs.push(f);
    return xs;
  }

  // ---------------------------------------------------------------- cambiar
  /** Pone c (o null: sin atajo) a la orden id. Las que tenían esa combinación donde chocan, se quedan sin ella */
  function asignar(id, c) {
    const o = ordenes.get(id);
    if (!o) return;
    for (const x of conflictos(c, id)) if (!x.fija) cambios.set(x.id, null);
    if (clave(c) === clave(o.defecto)) cambios.delete(id); else cambios.set(id, c);
    tras();
  }
  /** Vuelve al de fábrica. Si otra lo usa ahora, se queda sin él (quien llama lo pregunta antes: conflictos(defecto)) */
  function restaurar(id) {
    const o = ordenes.get(id);
    if (!o) return;
    if (o.defecto) for (const x of conflictos(o.defecto, id)) if (!x.fija) cambios.set(x.id, null);
    cambios.delete(id);
    tras();
  }
  function restaurarTodo() { cambios.clear(); tras(); }
  function tras() { sincronizarMenu(); avisar(); }

  function escuchar(fn) { oyentes.add(fn); return () => oyentes.delete(fn); }
  let avisoPendiente = false;
  function avisar() {
    if (avisoPendiente) return;
    avisoPendiente = true;
    Promise.resolve().then(() => {
      avisoPendiente = false;
      for (const fn of oyentes) { try { fn(); } catch (e) { console.error(e); } }
    });
  }

  // ---------------------------------------------------------------- el menú de la envoltura (op «menuAtajos», 0.7)
  // NSMenuItem.keyEquivalent: la letra en minúscula, el signo de la tecla o el carácter de las teclas de función del Mac
  const FUNCION_MAC = { ArrowUp: 0xF700, ArrowDown: 0xF701, ArrowLeft: 0xF702, ArrowRight: 0xF703, Home: 0xF729, End: 0xF72B,
    PageUp: 0xF72C, PageDown: 0xF72D, Delete: 0xF728 };
  function teclaMenu(c) {
    if (/^Key[A-Z]$/.test(c.code)) return c.code.slice(3).toLowerCase();
    if (/^Digit\d$/.test(c.code)) return c.code.slice(5);
    if (/^F\d{1,2}$/.test(c.code)) return String.fromCharCode(0xF704 + Number(c.code.slice(1)) - 1);
    if (FUNCION_MAC[c.code]) return String.fromCharCode(FUNCION_MAC[c.code]);
    const otras = { Tab: '\t', Enter: '\r', Space: ' ', Backspace: '\b' };
    if (otras[c.code]) return otras[c.code];
    return (c.tecla && c.tecla.length === 1 ? c.tecla : PUNTUACION[c.code] || '').toLowerCase();
  }
  async function sincronizarMenu() {
    if (!conEnvoltura() || menuFijo) return;
    const menu = {};
    for (const o of ordenes.values()) {
      if (!o.menu) continue;
      const c = atajo(o.id);
      menu[o.menu] = c ? { tecla: teclaMenu(c), mods: MOD.filter(([m]) => c[m]).map(([m]) => m) } : { tecla: '', mods: [] };
    }
    try { await window.Nativo.pedir('menuAtajos', { menu }, 10000); } catch (e) {
      if (e && e.codigo === 'op') { menuFijo = true; avisar(); }
    }
  }
  // al abrir la app (o recargarla), cuando todas las partes han declarado sus órdenes: el menú vuelve a los atajos de ahora, los de
  // fábrica (los cambios de prueba se han perdido al recargar)
  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', () => sincronizarMenu());
  else setTimeout(sincronizarMenu, 0);

  // ---------------------------------------------------------------- las acciones con botón: salen solas del código de las pantallas
  const SECCION_DE = { 'temas.js': 'temas', 'editor.js': 'editor', 'barra.js': 'editor', 'historial.js': 'editor', 'latexcm.js': 'editor',
    'calendario.js': 'calendario', 'cante.js': 'cante', 'test.js': 'test', 'idiomas.js': 'idiomas', 'idiomasPersonal.js': 'idiomas',
    'idiomasVerbos.js': 'idiomas', 'idiomasExpresion.js': 'idiomas' };
  const NOMBRE_SECCION = { temas: 'Temas', editor: 'Editor', calendario: 'Calendario', cante: 'Cante', test: 'Test', idiomas: 'Idiomas', relaciones: 'Relaciones' };
  // la parte de la sección donde está el botón, para distinguir dos con el mismo texto («Corregir» de un escrito o del examen)
  const PARTE_DE = { 'barra.js': 'barra', 'historial.js': 'historial', 'latexcm.js': 'LaTeX', 'idiomasExpresion.js': 'expresión oral y escrita, examen',
    'idiomasVerbos.js': 'verbos', 'idiomasPersonal.js': 'diccionario y libreta' };
  const PALABRAS = { grab: 'grabación', ex: 'examen', expo: 'exposición', desc: 'descarte', ini: 'inicio', adj: 'audios adjuntos', k: '', dlg: '', aj: 'ajustes' };
  const GENERICAS = /^(cancelar|s[ií]|no|vale|ahora no|seguir|cerrar|ok|aceptar|quitar|ver)$/i;
  const desescapar = (s) => s.replace(/\\(.)/g, '$1');
  /** El texto de un trozo de plantilla: lo de ui('…') o es('…') y el texto suelto; fuera ${…}, etiquetas e iconos */
  function textoDe(trozo) {
    return trozo
      .replace(/\$\{[^{}]*?\b(?:ui|es|tr)\('((?:[^'\\]|\\.)*)'[^{}]*\}/g, (m, t) => ` ${desescapar(t)} `)
      .replace(/\$\{[^{}]*\}/g, ' ')
      .replace(/<[^>]*>/g, ' ')
      .replace(/&[a-z]+;|&#\d+;/g, ' ')
      .replace(/[^\p{L}\p{N}«»()¿?¡!,.:;'"/+-]+/gu, ' ')
      .replace(/^[\s+\-–:·.,]+|[\s:·,]+$/g, '')
      .replace(/\s+/g, ' ')
      .trim();
  }
  /** El nombre interno de una acción, legible: «corregirExamen» → «corregir examen», «grabParar» → «grabación parar» */
  const humano = (v) => v.replace(/([a-z])([A-Z])/g, '$1 $2').replace(/[-_]/g, ' ').toLowerCase().split(' ')
    .map((w) => (w in PALABRAS ? PALABRAS[w] : w)).filter(Boolean).join(' ');
  /** Los botones de una pantalla en su código: [{sel, etiqueta, ayuda}] (solo los que tienen un data-* fijo) */
  function botonesDe(t) {
    const res = [];
    const re = /<button\b([^>]*)>([\s\S]{0,500}?)<\/button>/g;
    let m;
    while ((m = re.exec(t))) {
      const atributos = m[1];
      const datos = [...atributos.matchAll(/\sdata-([a-z][a-z0-9-]*)="([A-Za-z][\w.:-]*)"/g)];
      if (!datos.length || /\$\{/.test(datos.map((d) => d[0]).join(''))) continue;
      const sel = datos.map(([, k, v]) => `[data-${k}="${v}"]`).join('');
      const dentro = m[2];
      const b = dentro.match(/<b>([\s\S]*?)<\/b>/);
      const titulo = (atributos.match(/\stitle="([^"]*)"/) || [])[1] || '';
      const etiquetaAria = (atributos.match(/\saria-label="([^"]*)"/) || [])[1] || '';
      let etiqueta = textoDe(b ? b[1] : dentro);
      let ayuda = b ? textoDe(dentro.replace(b[0], ' ')) : '';
      const tt = textoDe(titulo) || textoDe(etiquetaAria);
      if (!etiqueta) etiqueta = tt || humano(datos[0][2]).replace(/^./, (x) => x.toUpperCase());
      else if (tt && tt.toLowerCase() !== etiqueta.toLowerCase() && !ayuda) ayuda = tt;
      if (GENERICAS.test(etiqueta)) continue;
      res.push({ sel, etiqueta: etiqueta.slice(0, 80), ayuda: ayuda.slice(0, 160), accion: humano(datos[datos.length - 1][2]) });
    }
    return res;
  }
  /** Lee el código de las pantallas (los mismos ficheros que ha cargado la página) y añade una orden por botón. Una vez */
  function descubrir() {
    if (descubiertas) return descubiertas;
    descubiertas = (async () => {
      const fuentes = [...document.scripts].map((s) => s.src).filter((u) => u && SECCION_DE[u.split('/').pop().split('?')[0]]);
      const textos = await Promise.all(fuentes.map((u) => fetch(u).then((r) => (r.ok ? r.text() : '')).catch(() => '')));
      fuentes.forEach((u, i) => {
        const fichero = u.split('/').pop().split('?')[0];
        const seccion = SECCION_DE[fichero];
        for (const b of botonesDe(textos[i])) {
          const id = `boton:${seccion}:${b.sel}`;
          if (reclamados.has(b.sel)) continue;
          const ya = ordenes.get(id);
          if (ya) { if (!ya.descripcion && b.ayuda) ya.descripcion = b.ayuda; continue; }
          ordenes.set(id, { id, titulo: b.etiqueta, descripcion: b.ayuda, seccion: NOMBRE_SECCION[seccion], parte: PARTE_DE[fichero] || '',
            accion: b.accion, donde: seccion, esBoton: true, selector: b.sel, defecto: null,
            puede: () => !!botonVisible(b.sel), hacer: () => { const el = botonVisible(b.sel); if (!el) return false; el.click(); return true; } });
        }
      });
      // dos botones de la misma sección con el mismo texto: se distinguen por su nombre interno («Corregir · corregir examen»)
      const vistos = new Map();
      for (const o of ordenes.values()) if (o.esBoton) { const k = `${o.donde}|${norm(o.titulo)}`; vistos.set(k, (vistos.get(k) || 0) + 1); }
      for (const o of ordenes.values()) if (o.esBoton) o.ambiguo = vistos.get(`${o.donde}|${norm(o.titulo)}`) > 1;
      avisar();
    })();
    return descubiertas;
  }

  // ---------------------------------------------------------------- consultas para la ventana de atajos
  const norm = (s) => String(s || '').normalize('NFD').replace(/[̀-ͯ]/g, '').toLowerCase();
  /** Las órdenes que encajan con lo escrito, las mejores primero (por el título; también por lo que hacen, la sección y la tecla) */
  function buscar(q) {
    const palabras = norm(q).split(/\s+/).filter(Boolean);
    if (!palabras.length) return [];
    const res = [];
    for (const o of ordenes.values()) {
      const t = norm(o.titulo);
      const resto = norm(`${o.descripcion || ''} ${o.seccion || ''} ${o.parte || ''} ${o.esBoton ? `boton ${o.accion}` : ''} ${texto(atajo(o.id))}`);
      if (!palabras.every((p) => t.includes(p) || resto.includes(p))) continue;
      const puntos = (t.startsWith(palabras[0]) ? 6 : 0) + palabras.filter((p) => t.includes(p)).length * 3 + (o.esBoton ? 0 : 1);
      res.push([puntos, o]);
    }
    return res.sort((a, b) => b[0] - a[0] || a[1].titulo.localeCompare(b[1].titulo, 'es')).map(([, o]) => o);
  }
  /** Las órdenes con atajo, en el orden de la lista */
  const ORDEN_SECCION = ['General', 'Editor', 'Al escribir', 'Temas', 'Calendario', 'Cante', 'Test', 'Idiomas', 'Relaciones'];
  function establecidos() {
    return [...ordenes.values()].filter((o) => atajo(o.id))
      .sort((a, b) => (ORDEN_SECCION.indexOf(a.seccion) + 1 || 99) - (ORDEN_SECCION.indexOf(b.seccion) + 1 || 99));
  }

  return {
    definir, analizar, clave, texto, deEvento, atajo, coincide,
    tecla: (id) => texto(atajo(id)),
    orden: (id) => ordenes.get(id),
    cambiado: (id) => cambios.has(id),
    nCambios: () => cambios.size,
    establecidos, buscar, descubrir, conflictos, problema, avisoAlt, asignar, restaurar, restaurarTodo,
    grabar: empezarGrabacion, cancelarGrabacion, grabando: () => !!grabacion,
    escuchar, menuFijo: () => menuFijo, conEnvoltura, seccionVista, capaEncima,
    /** Las teclas fijas (no son atajos) que usan esta combinación: [{titulo, donde}] */
    fijas: (c) => FIJAS.filter((f) => f.clave === clave(c)),
  };
})();
