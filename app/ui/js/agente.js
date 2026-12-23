// El agente de un tema (main/APP.md §20; 7/12/2026, DE PRUEBA). Cómo trabajará el agente dedicado a cada tema, con la forma de
// trabajar acordada con el usuario (GUIA_TEMAS.md §8.1):
//   1. Encargo con un botón (empezar el tema, nueva ronda de notas, en una pasada); lo que escribas antes va con él.
//   2. Alineación, siempre en conversación y en todos los encargos: lee el tema y te propone la estructura del cuerpo, los anexos,
//      dónde va cada nota y sus dudas; tú le dices qué te gusta, qué no y qué cambiarías, y rehace la propuesta. Nada se lanza
//      hasta que apruebas el plan.
//   3. Con el plan aprobado, las tandas las lleva el distribuidor (el subagente de flujo), nunca el agente del tema: cada una con un
//      agente nuevo y el contexto limpio (el plan, el relevo y el tema tal como está), comprobada antes de la siguiente.
//   4. Puedes escribirle en cualquier momento, sin pasar por ningún automatismo; durante las tandas, lo que pidas va al relevo, para
//      las que faltan. Solo se para si hace falta que decidas; al acabar, el resumen de una página y tu revisión.
//   5. «Volver al inicio» está siempre: no se pierde nada de la memoria del tema y se puede retomar donde se dejó.
//   6. Modelo y potencia: en el panel de cada agente y, por defecto, en Ajustes › Agente; la lista, en main/config/agente.json.
// De prueba: la app todavía no lanza el agente (Agent SDK). Se simula con el tema real y no escribe nada; también son simuladas sus
// respuestas a lo que le escribes. Las pruebas lo aceleran con window.TCEE_PRUEBA_RAPIDEZ.
'use strict';
window.AgenteTema = (() => {
  const esc = (s) => String(s == null ? '' : s).replace(/[&<>"]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]));
  const rapidez = () => Math.max(1, Number(window.TCEE_PRUEBA_RAPIDEZ) || 1);
  const MS_PASO = 900, MS_TANDA = 1700, MS_RESPUESTA = 1200;
  const CAR_PAGINA = 3200;                                   // caracteres de LaTeX por página, para estimar
  const MAGENTA = /\\textcolor\{magenta\}|\\color\{magenta\}/g;
  const FUERA = /introducci|conclusi|bibliograf|preguntas test|índice|indice/i;
  const OBJETIVO = [18, 22];                                 // páginas del cuerpo (GUIA_TEMAS.md §2.5)
  const hora = (d) => new Date(d).toLocaleTimeString('es-ES', { hour: '2-digit', minute: '2-digit' });
  const dia = (d) => new Date(d).toLocaleDateString('es-ES', { day: 'numeric', month: 'numeric' });
  const pp = (x) => `${x.toLocaleString('es-ES', { maximumFractionDigits: 1, minimumFractionDigits: 1 })} pp.`;
  const corta = (s, n = 110) => { const t = String(s || '').replace(/\s+/g, ' ').trim(); return t.length > n ? `${t.slice(0, n - 1).trimEnd()}…` : t; };
  const copia = (x) => JSON.parse(JSON.stringify(x));
  const guardado = () => (window.App && window.App.guardado) || { leer: (k, d) => d, poner() {} };

  // ---------------------------------------------------------------- modelos y potencias (main/config/agente.json)
  const BASE = {
    modelos: [{ id: 'claude-opus-5-5', nombre: 'Opus 5.5' }, { id: 'claude-fable-5-1', nombre: 'Fable 5.1' },
      { id: 'claude-sonnet-5-5', nombre: 'Sonnet 5.5' }, { id: 'claude-haiku-4-5-20251001', nombre: 'Haiku 4.5' }],
    potencias: [{ id: 'low', nombre: 'Baja' }, { id: 'medium', nombre: 'Media' }, { id: 'high', nombre: 'Alta' },
      { id: 'xhigh', nombre: 'Muy alta' }, { id: 'max', nombre: 'Máxima' }],
    porDefecto: { modelo: 'claude-opus-5-5', potencia: 'high' },
  };
  let CONFIG = BASE;
  const runs = new Map();          // código del tema → agente
  const vistas = new Map();        // código del tema → {pagina, ctx, el}
  let menu = null;                 // la lista de agentes que se despliega en la barra del editor
  let avisos = null;               // abajo a la derecha
  const de = (codigo) => runs.get(codigo);

  if (window.Datos && window.Datos.json) {
    Promise.resolve(window.Datos.json('main/config/agente.json')).then((c) => {
      if (!c || !Array.isArray(c.modelos) || !c.modelos.length || !Array.isArray(c.potencias) || !c.potencias.length) return;
      CONFIG = { modelos: c.modelos, potencias: c.potencias, porDefecto: Object.assign({}, BASE.porDefecto, c.porDefecto) };
      vistas.forEach((v) => { const r = de(v.ctx.codigo); if (r && v.el) llenarSelects(v.el, r); });
    }).catch(() => { /* se quedan los de BASE */ });
  }
  const porDefecto = () => {
    const m = guardado().leer('agenteModelo', CONFIG.porDefecto.modelo), p = guardado().leer('agentePotencia', CONFIG.porDefecto.potencia);
    return { modelo: CONFIG.modelos.some((x) => x.id === m) ? m : CONFIG.modelos[0].id, potencia: CONFIG.potencias.some((x) => x.id === p) ? p : CONFIG.potencias[0].id };
  };
  const nombreModelo = (id) => (CONFIG.modelos.find((x) => x.id === id) || { nombre: id }).nombre;
  const nombrePotencia = (id) => (CONFIG.potencias.find((x) => x.id === id) || { nombre: id }).nombre;
  const modeloYPotencia = (m, p) => `${nombreModelo(m)}, potencia ${String(nombrePotencia(p)).toLowerCase()}`;

  const ENCARGOS = [
    { id: 'empezar', nombre: 'Empezar el tema', que: 'Lo lee entero y te propone la estructura del cuerpo y los anexos. Lo habláis hasta que apruebes el plan.' },
    { id: 'ronda', nombre: 'Nueva ronda de notas', que: 'Tras tu revisión: te propone cómo resolver las notas nuevas y lo habláis antes de lanzar nada.' },
    { id: 'pasada', nombre: 'En una pasada', que: 'Para notas sencillas: te dice cómo las resolvería y, con tu visto bueno, lo hace en una sola tanda.' },
  ];
  const nombreEncargo = (id) => (ENCARGOS.find((e) => e.id === id) || { nombre: id }).nombre;
  const PASOS = ['Lee el tema entero', 'Infiere los objetivos de tus notas', 'Critica su propia propuesta', 'Prepara su propuesta'];
  // cada tanda: el distribuidor la lanza con un agente nuevo (fase 0), el agente trabaja (1) y el distribuidor comprueba (2)
  const FASES = [0.3, 0.45, 0.25];                             // parte del tiempo de la tanda que ocupa cada fase
  const fase = (t) => (t.cierre
    ? [`Agente nuevo (${modeloYPotencia(t.modelo, t.potencia)}): lee el plan y el relevo`, 'Compara el tema con la versión de antes del encargo', 'Prepara el resumen']
    : [`Agente nuevo (${modeloYPotencia(t.modelo, t.potencia)}): lee el plan, el relevo y el tema`,
      `Resuelve ${t.notas === 1 ? '1 nota' : `${t.notas} notas`}`, 'El distribuidor comprueba lo hecho'])[t.fase || 0];
  const ESTADOS = {
    libre: 'Sin encargo', leyendo: 'Preparando su propuesta', alineando: 'Hablando contigo', trabajando: 'Distribuidor en marcha',
    pausado: 'En pausa', parado: 'Necesita que decidas', terminado: 'Espera tu revisión',
  };
  const ESPERAN = ['alineando', 'parado', 'terminado'];      // los estados en los que el agente espera algo de ti
  const necesita = (r) => !!r.atencion && ESPERAN.includes(r.estado) && !r.pensando;
  const FLECHA = '<svg class="ag-flecha" viewBox="0 0 12 12" width="11" height="11" aria-hidden="true"><path d="M3 4.5l3 3 3-3" fill="none" stroke="currentColor" stroke-width="1.4" stroke-linecap="round" stroke-linejoin="round"/></svg>';
  const DESTELLO = '<svg viewBox="0 0 16 16" width="16" height="16" aria-hidden="true"><path d="M7 1.8l1.35 3.6 3.6 1.35-3.6 1.35L7 11.7 5.65 8.1 2.05 6.75l3.6-1.35z" fill="none" stroke="currentColor" stroke-width="1.3" stroke-linejoin="round"/><path d="M12.3 9.8l.6 1.6 1.6.6-1.6.6-.6 1.6-.6-1.6-1.6-.6 1.6-.6z" fill="currentColor"/></svg>';
  const ESCRIBIR = {
    libre: 'Escríbele, o da indicaciones para el encargo que elijas (opcional)',
    leyendo: 'Escríbele: lo tendrá en cuenta en su propuesta',
    alineando: 'Dile qué te gusta, qué no y qué cambiarías',
    trabajando: 'Escríbele: lo anota en el relevo para las tandas que faltan',
    pausado: 'Escríbele: lo anota en el relevo para las tandas que faltan',
    parado: 'Elige arriba o contéstale con tus palabras',
    terminado: 'Escríbele',
  };

  // ---------------------------------------------------------------- lo que sabe del tema (de prueba: del texto real)
  const limpiar = (s) => s.replace(/\\(textbf|textit|emph|hl|underline)\{([^{}]*)\}/g, '$2').replace(/\\[a-zA-Z]+\*?(\[[^\]]*\])?/g, ' ')
    .replace(/[{}$~]/g, '').replace(/\s+/g, ' ').trim();
  // 0.58.3: las notas para el agente, \agente{…}, y las antiguas en magenta que queden (\textcolor{magenta}{…} y {\color{magenta}…}),
  // con main/extension/notasClaude.js (lo carga latexhtml.js), que las lee como TeX
  const notasClaude = () => (window.LatexHTML && window.LatexHTML.notasClaude ? window.LatexHTML.notasClaude() : null);
  if (window.LatexHTML && window.LatexHTML.cargarNotasClaude) window.LatexHTML.cargarNotasClaude();
  /** El texto (sin LaTeX) de cada nota de un trozo del tema, nuevas y antiguas, en su orden; una vacía, «(sin texto)» */
  function notasDe(src) {
    const N = notasClaude();
    if (!N) return viejasDe(src);
    return N.buscar(src).concat(N.antiguas(src)).sort((a, b) => a.desde - b.desde)
      .map((n) => limpiar(src.slice(n.contenido.desde, n.contenido.hasta).replace(/\n/g, ' ')) || '(sin texto)');
  }
  /** Sin notasClaude.js (no ha llegado aún): el texto de las \textcolor{magenta}{…}, como antes */
  function viejasDe(src) {
    const out = [];
    const re = /\\textcolor\{magenta\}\{/g;
    while (re.exec(src)) {
      const ini = re.lastIndex;
      let i = ini, d = 1;
      while (i < src.length && d > 0) {
        const c = src[i];
        if (c === '\\') { i += 2; continue; }
        if (c === '{') d += 1; else if (c === '}') d -= 1;
        i += 1;
      }
      const t = limpiar(src.slice(ini, Math.max(ini, i - 1)));
      if (t) out.push(t);
      re.lastIndex = i;
    }
    return out;
  }

  function partes(doc) {
    const indice = (doc && doc.indice) || [];
    const bloques = (doc && doc.bloques) || [];
    const arriba = indice.filter((it) => !FUERA.test(it.titulo || ''));
    return arriba.map((it, k) => {
      const desde = it.i, hasta = k + 1 < arriba.length ? arriba[k + 1].i : bloques.length;
      let src = '';
      // con lo que separa los bloques (sus saltos de línea: las líneas en blanco de una nota con párrafos)
      for (let j = desde; j < hasta; j++) src += bloques[j] ? (j > desde ? bloques[j].sep || '' : '') + bloques[j].src : '';
      // 0.58.3: las notas para el agente y las antiguas en magenta, contadas con notasClaude.js
      const N = notasClaude();
      const cuenta = N ? N.contar(src) : { notas: 0, antiguas: (src.match(MAGENTA) || []).length };
      return { titulo: it.titulo || 'Sin título', numero: it.numero || '', anexo: !!it.anexo, notas: cuenta.notas + cuenta.antiguas,
        textos: notasDe(src), paginas: Math.max(0.3, src.length / CAR_PAGINA), hijos: (it.hijos || []).length };
    });
  }

  const nombre = (p) => `${p.anexo ? `Anexo ${p.numero ? `${p.numero}. ` : ''}` : p.numero ? `${p.numero}. ` : ''}${p.titulo}`;
  const rotulo = (t) => String(t).split(/[:¿?]/)[0].trim() || String(t);
  const palabras = (s) => new Set(String(s).normalize('NFD').replace(/[̀-ͯ]/g, '').toLowerCase().split(/[^a-z]+/).filter((w) => w.length >= 6));
  const comparten = (a, b) => { const x = palabras(a); return [...palabras(b)].some((w) => x.has(w)); };
  // dónde iría cada nota (de prueba: una inferencia simulada a partir de sus palabras)
  const destino = (texto) => (/anexo|demostr|deriv|formal/i.test(texto) ? 'al anexo, con todo su desarrollo'
    : /desarroll|ampli|reescrib/i.test(texto) ? 'lo esencial en el cuerpo y todo el desarrollo en su anexo'
    : /verific|confirm|dato|cifra|actualiz|fuente/i.test(texto) ? 'verificar y escribir el dato con su fuente'
      : /explic|aclar|mejor|entender|por qué|porque|intuici/i.test(texto) ? 'en el cuerpo, más claro y no más largo'
        : 'en el cuerpo, donde está');

  /** Lee el tema: la propuesta (estructura, anexos, notas y dudas) y el plan en tandas */
  function analizar(r, doc, medido) {
    const ps = partes(doc);
    // las páginas estimadas por el texto se ajustan a las del cuerpo medido al compilar (.build/cuerpo), si las hay
    const estimado = ps.filter((p) => !p.anexo).reduce((s, p) => s + p.paginas, 0);
    if (medido > 0 && estimado > 0) ps.forEach((p) => { p.paginas *= medido / estimado; });
    const cuerpoHoy = ps.filter((p) => !p.anexo).reduce((s, p) => s + p.paginas, 0);
    const factor = cuerpoHoy > OBJETIVO[1] ? 20 / cuerpoHoy : 1;     // el cuerpo, a lo esencial: de 18 a 22 (§2.5)
    const anexosHoy = ps.filter((p) => p.anexo);
    const anexos = anexosHoy.map((p) => ({ titulo: nombre(p), nuevo: false }));
    // todo el cuerpo se desarrolla a fondo en los anexos (§2.5): un anexo nuevo para cada bloque que aún no tiene el suyo
    for (const p of ps.filter((x) => !x.anexo)) {
      if (!anexosHoy.some((a) => comparten(a.titulo, p.titulo))) anexos.push({ titulo: `Desarrollo completo de «${rotulo(p.titulo)}»`, nuevo: true });
    }
    const notas = [];
    ps.forEach((p) => p.textos.forEach((tx) => notas.push({ texto: tx, donde: destino(tx), en: rotulo(nombre(p)) })));
    const nuevos = anexos.filter((a) => a.nuevo).length;
    const dudas = [];
    if (r.encargo === 'empezar' && cuerpoHoy > OBJETIVO[1]) dudas.push(`El cuerpo mide hoy ${pp(cuerpoHoy)}: ¿recorto todos los bloques por igual o prefieres que alguno quede casi entero en su anexo?`);
    if (r.encargo === 'empezar' && nuevos) dudas.push(`${nuevos === 1 ? '¿Te encaja el anexo nuevo' : `¿Te encajan los ${nuevos} anexos nuevos`} o fusiono alguno con uno que ya existe?`);
    if (!notas.length) dudas.push('No encuentro notas magenta: ¿qué quieres que haga en este tema?');
    else if (r.encargo !== 'pasada') dudas.push(`${notas.length === 1 ? 'Tu nota' : `De tus ${notas.length} notas`}: ¿hay alguna que deba esperar a la próxima ronda?`);
    r.prop = {
      cuerpo: ps.filter((p) => !p.anexo).map((p) => ({ titulo: nombre(p), hoy: p.paginas, propuesto: p.paginas * factor })),
      anexos, notas, dudas, cuerpoHoy, pedidos: [], cambios: [],
    };

    let tandas = [];
    if (r.encargo === 'pasada') {
      const n = ps.reduce((s, p) => s + p.notas, 0);
      tandas = [{ titulo: 'Todas las notas del tema', notas: n, paginas: Math.max(0.5, n * 0.3) }];
    } else {
      const elegidas = r.encargo === 'ronda' ? ps.filter((p) => p.notas > 0) : ps;
      // como en el 3.B.42: primero los anexos (el manual completo) y después el cuerpo
      const orden = elegidas.filter((p) => p.anexo).concat(elegidas.filter((p) => !p.anexo));
      for (const p of orden) {
        const pags = p.anexo ? p.paginas : p.paginas * factor;
        // las partes grandes se parten en dos (tandas pequeñas: que nada se pierda ni se comprima)
        if (pags > 6 && p.hijos > 1) {
          tandas.push({ titulo: `${nombre(p)}, parte 1`, notas: Math.ceil(p.notas / 2), paginas: pags / 2 });
          tandas.push({ titulo: `${nombre(p)}, parte 2`, notas: Math.floor(p.notas / 2), paginas: pags / 2 });
        } else tandas.push({ titulo: nombre(p), notas: p.notas, paginas: pags });
      }
      if (!tandas.length) tandas.push({ titulo: 'El tema entero', notas: 0, paginas: 1 });
    }
    tandas.push({ titulo: 'Comprobación completa y resumen', notas: 0, paginas: 0, cierre: true });
    r.plan = tandas.map((t, k) => Object.assign({ n: `T${k}`, estado: 'pendiente', linea: '', fase: 0 }, t));
    r.cuerpo = medido > 0 ? medido : null;
    r.notasTema = ps.reduce((s, p) => s + p.notas, 0);
    r.remisiones = [...new Set((String(doc && doc.texto ? doc.texto() : '').match(/Ver Tema (\d\.[AB]\.\d+)/g) || [])
      .map((x) => x.replace('Ver Tema ', '')))].filter((c) => c !== r.codigo).slice(0, 2);
    paradaDe(r);
  }
  // dónde se pararía (de prueba): a los dos quintos del plan, si hay bastantes tandas
  function paradaDe(r) { const util = r.plan.filter((t) => !t.cierre); r.paradaEn = util.length >= 3 ? Math.floor(util.length * 0.4) : -1; }

  /** «Tandas más pequeñas»: parte en dos las que llevan más de una nota o más de 2 páginas */
  function partir(r) {
    const nuevo = [];
    for (const t of r.plan) {
      if (!t.cierre && (t.notas > 1 || t.paginas > 2)) {
        nuevo.push(Object.assign({}, t, { titulo: `${t.titulo}, a`, notas: Math.ceil(t.notas / 2), paginas: t.paginas / 2 }));
        nuevo.push(Object.assign({}, t, { titulo: `${t.titulo}, b`, notas: Math.floor(t.notas / 2), paginas: t.paginas / 2 }));
      } else nuevo.push(t);
    }
    r.plan = nuevo.map((t, k) => Object.assign(t, { n: `T${k}` }));
    paradaDe(r);
  }

  // ---------------------------------------------------------------- el agente, simulado
  function nuevo(codigo, titulo) {
    const d = porDefecto();
    const r = { codigo, titulo, estado: 'libre', encargo: null, paso: 0, plan: [], actual: 0, decision: null, decisiones: [], relevo: null,
      reloj: null, relojRespuesta: null, inicio: 0, fin: 0, paradaEn: -1, cuerpo: 0, notasTema: 0, remisiones: [], abierto: false,
      modelo: d.modelo, potencia: d.potencia, mensajes: [], desde: 0, segmento: 0, aprobadoEn: -1, propuesta: 0, prop: null,
      pensando: false, pendientes: [], notasRelevo: [], deMesa: [], retomar: null, historial: [], alFinal: false };
    runs.set(codigo, r);
    return r;
  }
  const decir = (r, m) => { m.cuando = Date.now(); r.mensajes.push(m); r.alFinal = true; };
  const ultimoEncargo = (r) => r.historial[r.historial.length - 1];

  function cambiar(r, estado) {
    const antes = r.estado;
    r.estado = estado;
    if (estado !== antes && estado !== 'alineando') r.alFinal = false;   // al cambiar de estado, arriba (salvo la propuesta)
    const h = ultimoEncargo(r);
    if (h && estado !== 'libre') h.estado = estado;
    if (estado !== antes) r.atencion = ESPERAN.includes(estado);
    pintar(r);
    pintarMenu();
    if (estado !== antes && (estado === 'alineando' || estado === 'parado' || estado === 'terminado') && !aLaVista(r)) avisar(r);
  }

  function encargar(r, tipo, texto, doc, medido) {
    clearTimeout(r.reloj); clearTimeout(r.relojRespuesta);
    r.retomar = null;                    // lo que se dejó a medias queda en la memoria, pero ya no se retoma
    r.desde = r.estado === 'libre' ? r.segmento : r.mensajes.length;   // lo que le escribiste en el inicio va con el encargo
    r.encargo = tipo; r.paso = 0; r.decision = null; r.inicio = Date.now(); r.fin = 0; r.propuesta = 0; r.aprobadoEn = -1;
    r.pensando = false; r.pendientes = [];
    r.historial.push({ encargo: tipo, inicio: r.inicio, estado: 'leyendo', hechas: 0, total: 0, propuesta: 0 });
    decir(r, { quien: 'sistema', texto: `${nombreEncargo(tipo)} · ${modeloYPotencia(r.modelo, r.potencia)}` });
    if (texto) { decir(r, { quien: 'tu', texto }); r.pendientes.push(texto); }
    analizar(r, doc, medido);
    ultimoEncargo(r).total = r.plan.length;
    cambiar(r, 'leyendo');
    const sigue = () => {
      r.paso += 1;
      if (r.paso >= PASOS.length) { proponer(r, null); cambiar(r, 'alineando'); return; }
      pintar(r);
      r.reloj = setTimeout(sigue, MS_PASO / rapidez());
    };
    r.reloj = setTimeout(sigue, MS_PASO / rapidez());
  }

  /** Un mensaje del agente con su propuesta (la primera o una nueva, tras lo que le has dicho) */
  function proponer(r, textoTuyo) {
    r.propuesta += 1;
    const p = r.prop, n = r.propuesta;
    if (r.pendientes.length) { p.pedidos = p.pedidos.concat(r.pendientes); r.pendientes = []; }
    if (r.deMesa.length) { p.pedidos = p.pedidos.concat(r.deMesa); r.deMesa = []; }   // los mensajes que le diste de la bandeja (0.10)
    let intro;
    if (n === 1) {
      const nb = p.cuerpo.length, na = p.anexos.filter((a) => !a.nuevo).length, nn = p.notas.length;
      const antes = r.historial.length > 1 ? ' Tengo en la memoria lo de la última vez.' : '';
      intro = r.encargo === 'empezar'
        ? `He leído el tema entero: ${nb === 1 ? '1 bloque' : `${nb} bloques`} en el cuerpo (${pp(p.cuerpoHoy)}), ${na === 1 ? '1 anexo' : `${na} anexos`} y ${nn === 1 ? '1 nota magenta' : `${nn} notas magenta`}.${antes} Esta es mi propuesta: dime qué te gusta, qué no y qué cambiarías.`
        : r.encargo === 'ronda'
          ? `He leído el tema y ${nn === 1 ? 'tu nota nueva' : `tus ${nn} notas nuevas`}.${antes} Así las resolvería; dime qué cambiarías antes de lanzar nada.`
          : `He leído ${nn === 1 ? 'tu nota' : `tus ${nn} notas`}.${antes} Así las resolvería, en una sola tanda; dime si te encaja.`;
    } else intro = `Lo que entiendo: «${corta(textoTuyo, 160)}». Esta es la propuesta ${n}; dime si vamos bien o qué más cambiarías.`;
    decir(r, { quien: 'agente', tipo: 'propuesta', n, encargo: r.encargo, intro, prop: copia(p), plan: copia(r.plan) });
    p.cambios = [];
    const h = ultimoEncargo(r);
    if (h) { h.propuesta = n; h.total = r.plan.length; }
  }

  /** Lo que el agente cambia en su propuesta por lo que le has dicho (de prueba: reglas sencillas sobre tus palabras) */
  function cambiarPropuesta(r, texto) {
    const p = r.prop, cambios = [];
    if (/pequeñ|partir|divid/i.test(texto)) { const antes = r.plan.length; partir(r); cambios.push(`Tandas más pequeñas: de ${antes} a ${r.plan.length}.`); }
    const nuevos = p.anexos.filter((a) => a.nuevo);
    if (/anexo/i.test(texto) && /junt|fusion|un[ei]r?\b/i.test(texto) && nuevos.length > 1) {
      const juntos = { titulo: `Desarrollo completo de ${nuevos.map((a) => a.titulo.replace(/^Desarrollo completo de /, '')).join(' y ')}`, nuevo: true };
      p.anexos = p.anexos.filter((a) => !a.nuevo).concat(juntos);
      cambios.push(`Anexos: los ${nuevos.length} nuevos, en uno.`);
    } else if (/anexo/i.test(texto)) cambios.push('Anexos: lo que pides queda en la propuesta.');
    if (/estructura|bloque|apartado|orden|t[ií]tulo/i.test(texto)) cambios.push('Estructura: lo que pides queda en la propuesta.');
    if (/nota/i.test(texto)) cambios.push('Notas: reviso dónde va cada una con lo que me dices.');
    if (!cambios.length) cambios.push('Lo incorporo a la propuesta.');
    p.cambios = cambios;
    p.pedidos.push(texto);
  }

  /** Le escribes al agente: en cualquier momento, sin pasar por ningún automatismo */
  function enviar(r, texto, ctx) {
    texto = String(texto || '').trim();
    if (!texto || r.pensando) return false;
    decir(r, { quien: 'tu', texto });
    if (r.estado === 'parado') { decidir(r, texto); return true; }
    if (r.estado === 'leyendo') { r.pendientes.push(texto); pintar(r); return true; }
    r.pensando = true;
    r.atencion = false;
    pintar(r); pintarMenu();
    const cuando = r.estado;
    r.relojRespuesta = setTimeout(() => {
      r.pensando = false;
      if (r.estado === 'alineando' && cuando === 'alineando') {
        cambiarPropuesta(r, texto);
        proponer(r, texto);
      } else if (r.estado === 'trabajando' || r.estado === 'pausado') {
        r.notasRelevo.push({ texto, cuando: Date.now(), encargo: r.inicio });
        const t = r.plan[r.estado === 'trabajando' ? r.actual + 1 : r.actual];
        decir(r, { quien: 'agente', texto: `Anotado en el relevo: lo tendrán en cuenta las tandas que faltan${t ? ` (desde ${t.n})` : ''}.${r.estado === 'trabajando' ? ' Si prefieres que pare antes, pulsa Pausar.' : ''}` });
      } else if (r.estado === 'terminado') {
        r.notasRelevo.push({ texto, cuando: Date.now(), encargo: r.inicio });
        decir(r, { quien: 'agente', texto: 'Anotado en la memoria del tema. Si es para cambiar el texto, empieza una nueva ronda de notas.' });
      } else {
        decir(r, { quien: 'agente', texto: `De prueba: aquí te contestará el agente del tema, con lo que sabe de él y su memoria${ctx && ctx.titulo ? ` («${corta(ctx.titulo, 60)}»)` : ''}. Para trabajarlo, elige un encargo.` });
      }
      if (r.estado === 'alineando') r.atencion = true;
      pintar(r); pintarMenu();
      if (r.estado === 'alineando' && !aLaVista(r)) avisar(r);
    }, MS_RESPUESTA / rapidez());
    return true;
  }

  /** Le das los mensajes de la bandeja (bandeja.js, 0.10) que hayas marcado en su panel: van a su conversación como algo que le has
   *  escrito; si está trabajando o ha terminado, al relevo y a su memoria; si no, con el próximo encargo o la próxima propuesta.
   *  Solo entonces: dejarlos en la bandeja no ejecuta nada. De prueba, como el resto del agente: nada de esto se guarda */
  function darBandeja(r, ids) {
    if (!window.Bandeja || !ids.length) return;
    const xs = window.Bandeja.lista().filter((m) => ids.includes(m.id) && m.estado === 'pendiente');
    if (!xs.length) return;
    for (const m of xs) {
      const texto = window.Bandeja.textoParaAgente(m);
      decir(r, { quien: 'tu', texto, origen: 'bandeja' });
      if (r.estado === 'trabajando' || r.estado === 'pausado' || r.estado === 'terminado') r.notasRelevo.push({ texto, cuando: Date.now(), encargo: r.inicio });
      else r.deMesa.push(texto);
    }
    const n = xs.length === 1 ? 'el mensaje' : `los ${xs.length} mensajes`;
    decir(r, { quien: 'sistema', texto: r.estado === 'trabajando' || r.estado === 'pausado' || r.estado === 'terminado'
      ? `Le has dado ${n} de la bandeja: van al relevo y a su memoria.`
      : r.estado === 'alineando' ? `Le has dado ${n} de la bandeja: los tendrá en cuenta en su próxima propuesta.`
        : `Le has dado ${n} de la bandeja: irán con el próximo encargo.` });
    window.Bandeja.entregar(xs.map((m) => m.id), r.codigo);   // avisa a los oyentes: se repintan este panel y el menú
  }

  /** Los mensajes de la bandeja para este agente: los vinculados a su tema (marcados) y los que no van a ningún tema */
  function deLaBandeja(r) {
    if (!window.Bandeja || r.estado === 'leyendo') return '';
    const xs = window.Bandeja.paraTema(r.codigo);
    if (!xs.length) return '';
    return `<section class="ag-bandeja" aria-label="Mensajes de la bandeja">
        <h3 class="ag-sub">En la bandeja</h3>
        <p class="ag-ayuda">Mensajes que dejaste desde la Mesa. No se ha ejecutado nada: marca los que quieras darle y pulsa el botón.</p>
        <ul class="ag-bandeja-lista">${xs.map((m) => `<li><label class="ag-bandeja-msg">
          <input type="checkbox" data-ag-bandeja="${esc(m.id)}"${m.vinculado ? ' checked' : ''}>
          <span class="ag-bandeja-textos"><span class="ag-bandeja-texto">${esc(corta(m.texto, 180))}</span>
            ${m.cita && m.cita.texto ? `<span class="ag-bandeja-cita">«${esc(corta(m.cita.texto, 120))}» ${esc(m.cita.referencia || '')}</span>` : ''}
            ${m.vinculado ? '' : '<span class="ag-bandeja-sin">Sin tema</span>'}</span></label></li>`).join('')}</ul>
        <div class="ag-botones"><button type="button" class="ag-boton ag-principal" data-ag="bandeja">Dárselos al agente</button></div>
      </section>`;
  }

  function aprobar(r) {
    if (r.estado !== 'alineando' || r.pensando) return;
    r.aprobadoEn = r.mensajes.length;
    decir(r, { quien: 'sistema', texto: `Plan aprobado (propuesta ${r.propuesta}). El distribuidor lanza las tandas.` });
    r.actual = 0;
    r.plan.forEach((t) => { t.estado = 'pendiente'; t.linea = ''; t.fase = 0; });
    cambiar(r, 'trabajando');
    tanda(r);
  }

  // una tanda: el distribuidor la lanza con un agente nuevo (fase 0), el agente trabaja (1) y el distribuidor comprueba (2)
  function tanda(r) {
    clearTimeout(r.reloj);
    const t = r.plan[r.actual];
    if (!t) { terminar(r); return; }
    t.estado = 'curso'; t.fase = 0; t.modelo = r.modelo; t.potencia = r.potencia;
    pintar(r); pintarMenu();
    r.reloj = setTimeout(() => {
      if (r.estado !== 'trabajando') return;
      t.fase = 1; pintar(r);
      r.reloj = setTimeout(() => {
        if (r.estado !== 'trabajando') return;
        if (r.actual === r.paradaEn && !r.decision && !r.decisiones.some((d) => d.encargo === r.inicio)) { pararEn(r, t); return; }
        comprobar(r, t);
      }, (MS_TANDA * FASES[1]) / rapidez());
    }, (MS_TANDA * FASES[0]) / rapidez());
  }

  function comprobar(r, t) {
    t.fase = 2; pintar(r);
    r.reloj = setTimeout(() => {
      if (r.estado !== 'trabajando') return;
      cerrarTanda(r, t);
      r.actual += 1;
      tanda(r);
    }, (MS_TANDA * FASES[2]) / rapidez());
  }

  function cerrarTanda(r, t) {
    t.estado = 'hecha';
    t.linea = t.cierre ? 'Nada perdido respecto a la versión de antes del encargo.'
      : `${t.notas === 1 ? '1 nota resuelta' : `${t.notas} notas resueltas`} · ${pp(t.paginas)} · comprobada`;
    r.relevo = { cuando: Date.now(), tanda: t.n };
    const h = ultimoEncargo(r);
    if (h) h.hechas = r.plan.filter((x) => x.estado === 'hecha').length;
  }

  function pararEn(r, t) {
    const ronda = r.encargo === 'ronda';
    r.decision = ronda
      ? { tanda: t.n, tipo: 'Contradicción entre tus notas', texto: `En «${t.titulo}», una nota lleva al anexo lo que otra pide ampliar en el cuerpo.`,
        opciones: ['Manda la primera', 'Manda la segunda'] }
      : { tanda: t.n, tipo: 'Cambio de estructura', texto: `En «${t.titulo}», una nota pide un apartado que el plan no preveía.`,
        opciones: ['Créalo', 'Intégralo en el apartado anterior', 'Déjalo para la próxima ronda'] };
    cambiar(r, 'parado');
  }

  function decidir(r, respuesta) {
    if (!r.decision || !respuesta) return;
    r.decisiones.push({ tipo: r.decision.tipo, texto: r.decision.texto, tanda: r.decision.tanda, respuesta, encargo: r.inicio });
    r.decision = null;
    cambiar(r, 'trabajando');
    comprobar(r, r.plan[r.actual]);   // con tu respuesta, el agente acaba la tanda y el distribuidor la comprueba
  }

  function terminar(r) {
    clearTimeout(r.reloj);
    r.fin = Date.now();
    cambiar(r, 'terminado');
  }

  function pausar(r) { if (r.estado !== 'trabajando') return; clearTimeout(r.reloj); const t = r.plan[r.actual]; if (t) { t.estado = 'pendiente'; t.fase = 0; } cambiar(r, 'pausado'); }
  function seguir(r) { if (r.estado !== 'pausado') return; cambiar(r, 'trabajando'); tanda(r); }

  /** «Volver al inicio»: siempre está; no se pierde nada de la memoria del tema y se puede retomar donde se dejó */
  function volver(r) {
    if (r.estado === 'libre') return;
    clearTimeout(r.reloj); clearTimeout(r.relojRespuesta);
    r.pensando = false;
    let estado = r.estado;
    if (estado === 'leyendo') estado = r.propuesta ? 'alineando' : null;     // sin propuesta todavía, no hay nada que retomar
    if (estado === 'trabajando') { const t = r.plan[r.actual]; if (t) { t.estado = 'pendiente'; t.fase = 0; } estado = 'pausado'; }
    r.retomar = estado ? { estado, desde: r.desde } : null;
    const h = ultimoEncargo(r);
    if (h) h.estado = estado || 'sin propuesta';
    decir(r, { quien: 'sistema', texto: 'Vuelta al inicio. La memoria del tema se conserva.' });
    r.segmento = r.mensajes.length;
    cambiar(r, 'libre');
  }

  function retomar(r) {
    if (!r.retomar || r.estado !== 'libre') return;
    const { estado, desde } = r.retomar;
    r.retomar = null;
    r.desde = desde;
    decir(r, { quien: 'sistema', texto: 'Retomado donde se dejó.' });
    cambiar(r, estado);
  }

  function cambiarAjuste(r, que, valor) {
    if (que === 'modelo') r.modelo = valor; else r.potencia = valor;
    if (r.estado === 'libre') { pintar(r); return; }
    const desde = r.estado === 'trabajando' ? ' (desde la próxima tanda)' : r.estado === 'pausado' || r.estado === 'parado' ? ' (desde la tanda que siga)' : '';
    decir(r, { quien: 'sistema', texto: `Ahora: ${modeloYPotencia(r.modelo, r.potencia)}${desde}.` });
    pintar(r);
  }

  // ---------------------------------------------------------------- el panel, a la derecha del tema
  function alternar(ctx) {
    const v = vistas.get(ctx.codigo);
    if (v && v.el && v.el.isConnected && !v.el.hidden) { cerrar(ctx.codigo); return; }
    abrir(ctx);
  }

  function esqueleto(el) {
    el.innerHTML = `<header class="ag-cabeza">
        <button type="button" class="ag-titulos" data-ag="config" aria-expanded="false" title="Modelo y potencia de este agente">
          <span class="ag-nombre">Agente${FLECHA}</span><span class="ag-tema"></span>
        </button>
        <div class="ag-acciones">
          <button type="button" class="ag-boton ag-volver" data-ag="volver" title="Vuelve a la pestaña inicial. No se pierde nada de la memoria del tema y puedes retomar donde lo dejaste.">Volver al inicio</button>
          <button type="button" class="ag-cerrar" data-ag="cerrar" aria-label="Cerrar el agente" title="Cerrar el panel (el agente sigue)">✕</button>
        </div>
      </header>
      <div class="ag-config" hidden>
        <label class="ag-campo"><span>Modelo</span><select class="ag-modelo" data-ag-ajuste="modelo"></select></label>
        <label class="ag-campo"><span>Potencia</span><select class="ag-potencia" data-ag-ajuste="potencia"></select></label>
        <p class="ag-config-nota">Para el agente de este tema. Los de los agentes nuevos, en Ajustes › Agente.</p>
      </div>
      <div class="ag-estado-zona"></div>
      <div class="ag-contenido"></div>
      <form class="ag-escribir">
        <textarea class="ag-texto" rows="2" aria-label="Escribe al agente"></textarea>
        <button type="submit" class="ag-boton ag-principal ag-enviar">Enviar</button>
      </form>
      <footer class="ag-pie"></footer>`;
  }

  function llenarSelects(el, r) {
    el.querySelector('.ag-modelo').innerHTML = CONFIG.modelos.map((m) => `<option value="${esc(m.id)}">${esc(m.nombre)}</option>`).join('');
    el.querySelector('.ag-potencia').innerHTML = CONFIG.potencias.map((p) => `<option value="${esc(p.id)}">${esc(p.nombre)}</option>`).join('');
    sincronizarSelects(el, r);
  }
  function sincronizarSelects(el, r) {
    const m = el.querySelector('.ag-modelo'), p = el.querySelector('.ag-potencia');
    if (m && document.activeElement !== m) m.value = r.modelo;
    if (p && document.activeElement !== p) p.value = r.potencia;
  }

  function abrir(ctx) {
    const r = de(ctx.codigo) || nuevo(ctx.codigo, ctx.titulo);
    r.abierto = true;
    const zona = ctx.pagina.querySelector('.ed-zona');
    let el = zona.querySelector(':scope > .ag');
    if (!el) {
      el = document.createElement('aside');
      el.className = 'ag';
      el.setAttribute('aria-label', 'Agente del tema');
      esqueleto(el);
      llenarSelects(el, r);
      el.addEventListener('click', (ev) => clic(ev, ctx.codigo));
      el.addEventListener('change', (ev) => {
        const s = ev.target.closest('[data-ag-ajuste]');
        const a = de(ctx.codigo);
        if (s && a) cambiarAjuste(a, s.dataset.agAjuste, s.value);
      });
      const texto = el.querySelector('.ag-texto');
      el.querySelector('.ag-escribir').addEventListener('submit', (ev) => {
        ev.preventDefault();
        const a = de(ctx.codigo), v = vistas.get(ctx.codigo);
        if (a && enviar(a, texto.value, v && v.ctx)) texto.value = '';
      });
      texto.addEventListener('keydown', (ev) => {   // Intro envía; ⇧Intro, salto de línea
        if (ev.key === 'Enter' && !ev.shiftKey && !ev.isComposing) { ev.preventDefault(); el.querySelector('.ag-enviar').click(); }
      });
      zona.appendChild(el);
    }
    el.hidden = false;
    zona.classList.add('con-agente');
    vistas.set(ctx.codigo, { pagina: ctx.pagina, ctx, el });
    const boton = ctx.pagina.querySelector('[data-accion="agente"]');
    if (boton) boton.setAttribute('aria-pressed', 'true');
    pintar(r);
  }

  function cerrar(codigo) {
    const v = vistas.get(codigo), r = de(codigo);
    if (r) r.abierto = false;
    if (!v) return;
    if (v.el) v.el.hidden = true;
    const zona = v.pagina.querySelector('.ed-zona');
    if (zona) zona.classList.remove('con-agente');
    const boton = v.pagina.querySelector('[data-accion="agente"]');
    if (boton) boton.setAttribute('aria-pressed', 'false');
  }

  /** El editor enseña un tema: si su agente estaba abierto (o se pidió desde el menú), se vuelve a abrir */
  function alVer(ctx) {
    const r = de(ctx.codigo);
    if (r && r.abierto) abrir(ctx);
  }
  /** El editor cierra la pestaña de un tema: el agente sigue; solo se olvida su panel */
  function soltar(codigo) { vistas.delete(codigo); }

  const aLaVista = (r) => {
    const v = vistas.get(r.codigo);
    return !!(v && v.el && v.el.isConnected && !v.el.hidden && getComputedStyle(v.pagina).visibility !== 'hidden' && location.hash.indexOf('#editor') === 0);
  };

  function pintar(r) {
    const v = vistas.get(r.codigo);
    if (!v || !v.el || !v.el.isConnected) return;
    const el = v.el;
    el.querySelector('.ag-tema').textContent = `Tema ${r.codigo} · ${modeloYPotencia(r.modelo, r.potencia).replace('potencia ', '')}`;
    const atendia = r.atencion;
    if (aLaVista(r)) r.atencion = false;   // lo que pedía tu atención, ya lo has visto
    el.querySelector('.ag-volver').hidden = r.estado === 'libre';
    el.querySelector('.ag-estado-zona').innerHTML = estado(r);
    const c = el.querySelector('.ag-contenido');
    const antes = c.scrollTop;
    c.innerHTML = contenido(r);
    if (r.alFinal) {
      // un mensaje nuevo: si es del agente, a la vista desde su principio; si es tuyo, abajo del todo
      const msgs = c.querySelectorAll('[data-quien]');
      const ult = msgs[msgs.length - 1];
      c.scrollTop = ult && ult.dataset.quien === 'agente' ? Math.max(0, ult.offsetTop - 10) : c.scrollHeight;
    } else c.scrollTop = r.pintado === r.estado ? antes : 0;
    r.alFinal = false;
    r.pintado = r.estado;
    el.querySelector('.ag-texto').placeholder = ESCRIBIR[r.estado] || 'Escríbele';
    el.querySelector('.ag-enviar').disabled = !!r.pensando;
    sincronizarSelects(el, r);
    el.querySelector('.ag-pie').innerHTML = pie(r);
    if (atendia !== r.atencion || (menu && !menu.hidden)) pintarMenu();
  }

  function estado(r) {
    const curso = r.estado === 'trabajando' || r.estado === 'pausado' || r.estado === 'parado';
    const hechas = r.plan.filter((t) => t.estado === 'hecha').length;
    const texto = r.pensando ? 'Pensando su respuesta' : ESTADOS[r.estado];
    return `<p class="ag-estado ag-estado-${r.pensando ? 'leyendo' : r.estado}"><span class="ag-punto" aria-hidden="true"></span>${esc(texto)}${curso
        ? ` · <span class="ag-cifra">${hechas} de ${r.plan.length}</span>` : r.estado === 'alineando' ? ` · <span class="ag-cifra">propuesta ${r.propuesta}</span>` : ''}</p>
      ${curso ? `<div class="ag-barra" role="progressbar" aria-valuemin="0" aria-valuemax="${r.plan.length}" aria-valuenow="${hechas}"><span style="width:${r.plan.length ? (hechas / r.plan.length) * 100 : 0}%"></span></div>` : ''}`;
  }

  const pensando = (r) => (r.pensando ? '<p class="ag-pensando" aria-live="polite">El agente está pensando</p>' : '');

  function contenido(r) {
    if (r.estado === 'libre') return memoria(r) + deLaBandeja(r) + encargos() + hilo(r, r.segmento, r.mensajes.length) + pensando(r);
    if (r.estado === 'leyendo') return hilo(r, r.desde, r.mensajes.length) + `<ol class="ag-pasos">${PASOS.map((p, k) => `<li class="${k < r.paso ? 'hecho' : k === r.paso ? 'curso' : ''}">${esc(p)}</li>`).join('')}</ol>`;
    if (r.estado === 'alineando') return deLaBandeja(r) + hilo(r, r.desde, r.mensajes.length, { viva: true }) + pensando(r);
    const alineacion = r.aprobadoEn > r.desde
      ? `<details class="ag-plegable"><summary>La conversación del plan (${r.mensajes.slice(r.desde, r.aprobadoEn).filter((m) => m.quien !== 'sistema').length} mensajes)</summary>${hilo(r, r.desde, r.aprobadoEn)}</details>` : '';
    const durante = hilo(r, Math.max(r.aprobadoEn, r.desde), r.mensajes.length);
    if (r.estado === 'terminado') {
      return resumen(r) + deLaBandeja(r) + `<details class="ag-plegable"><summary>Plan seguido (${r.plan.length} tandas)</summary>${listaPlan(r.plan)}</details>`
        + alineacion + durante + pensando(r);
    }
    const botones = r.estado === 'trabajando' ? '<div class="ag-botones"><button type="button" class="ag-boton" data-ag="pausar">Pausar</button></div>'
      : r.estado === 'pausado' ? '<div class="ag-botones"><button type="button" class="ag-boton ag-principal" data-ag="seguir">Seguir</button></div>' : '';
    return decision(r) + deLaBandeja(r) + `<h3 class="ag-sub">Plan</h3>${listaPlan(r.plan)}${botones}` + alineacion + durante + pensando(r);
  }

  function encargos() {
    return `<p class="ag-ayuda">Elige el encargo. Lo que escribas abajo antes de elegirlo va con él; después, siempre empieza hablándolo contigo.</p>
      <div class="ag-encargos">${ENCARGOS.map((e) => `<button type="button" class="ag-encargo" data-ag="encargo" data-tipo="${e.id}">
          <span class="ag-encargo-nombre">${esc(e.nombre)}</span><span class="ag-encargo-que">${esc(e.que)}</span></button>`).join('')}</div>`;
  }

  function memoria(r) {
    const h = ultimoEncargo(r);
    if (!h && !r.mensajes.length) return '';
    const charla = r.mensajes.filter((m) => m.quien !== 'sistema').length;
    const donde = !h ? '' : { alineando: `en la propuesta ${h.propuesta}, hablándola contigo`, pausado: `en pausa, con ${h.hechas} de ${h.total} tandas hechas`,
      parado: 'esperando tu decisión', terminado: 'terminado, esperando tu revisión', 'sin propuesta': 'sin propuesta todavía' }[h.estado] || h.estado;
    const relevo = [];
    r.decisiones.forEach((d) => relevo.push(`Decidiste (${d.tanda}): ${d.respuesta}`));
    r.notasRelevo.forEach((n) => relevo.push(`Pediste: ${corta(n.texto, 90)}`));
    if (h && h.propuesta) relevo.push(`Plan: propuesta ${h.propuesta}, ${h.total} tandas`);
    if (r.relevo) relevo.push(`Último punto: ${r.relevo.tanda}, a las ${hora(r.relevo.cuando)}`);
    const antes = r.mensajes.slice(0, r.segmento).filter((m) => m.quien !== 'sistema').length;
    return `<section class="ag-memoria" aria-label="Memoria del tema">
        <h3 class="ag-sub">Memoria del tema</h3>
        ${h ? `<p>${esc(nombreEncargo(h.encargo))} · ${esc(dia(h.inicio))} a las ${esc(hora(h.inicio))} · ${esc(donde)}.</p>` : ''}
        <p class="ag-cifra">${r.decisiones.length ? `${r.decisiones.length === 1 ? '1 decisión tuya' : `${r.decisiones.length} decisiones tuyas`} · ` : ''}${charla === 1 ? '1 mensaje' : `${charla} mensajes`} · ${r.relevo ? `relevo al día (${esc(r.relevo.tanda)})` : 'sin relevo todavía'}</p>
        ${r.retomar ? `<div class="ag-botones"><button type="button" class="ag-boton ag-principal" data-ag="retomar">Retomar donde lo dejaste</button></div>
          <p class="ag-nota">Si empiezas otro encargo, este queda en la memoria, pero ya no se retoma.</p>` : ''}
        ${relevo.length ? `<details class="ag-plegable"><summary>Qué guarda el relevo</summary><ul class="ag-relevo">${relevo.map((x) => `<li>${esc(x)}</li>`).join('')}</ul></details>` : ''}
        ${antes ? `<details class="ag-plegable"><summary>Conversaciones anteriores (${antes === 1 ? '1 mensaje' : `${antes} mensajes`})</summary>${hilo(r, 0, r.segmento)}</details>` : ''}
      </section>`;
  }

  /** Los mensajes de un tramo de la conversación; en la alineación, la última propuesta va abierta y con el botón de aprobar */
  function hilo(r, desde, hasta, op = {}) {
    const ms = r.mensajes.slice(desde, hasta);
    if (!ms.length) return '';
    let ultimaProp = -1;
    ms.forEach((m, k) => { if (m.tipo === 'propuesta') ultimaProp = k; });
    return `<div class="ag-hilo">${ms.map((m, k) => {
      if (m.quien === 'sistema') return `<p class="ag-msg-sistema" data-quien="sistema">${esc(m.texto)}</p>`;
      if (m.quien === 'tu') {
        const deMesa = m.origen === 'bandeja' || m.origen === 'mesa';
        return `<div class="ag-msg ag-msg-tu${deMesa ? ' ag-msg-mesa' : ''}" data-quien="tu">${deMesa ? '<p class="ag-msg-quien">De la bandeja</p>' : ''}<p>${esc(m.texto)}</p></div>`;
      }
      if (m.tipo === 'propuesta') return propuesta(r, m, !!op.viva && k === ultimaProp);
      return `<div class="ag-msg ag-msg-agente" data-quien="agente"><p class="ag-msg-quien">Agente</p><p>${esc(m.texto)}</p></div>`;
    }).join('')}</div>`;
  }

  function propuesta(r, m, viva) {
    const p = m.prop;
    const total = p.cuerpo.reduce((s, b) => s + b.propuesto, 0);
    const partes = [];
    if (p.cambios && p.cambios.length) partes.push(`<h4>Cambios respecto a la propuesta ${m.n - 1}</h4><ul>${p.cambios.map((x) => `<li>${esc(x)}</li>`).join('')}</ul>`);
    if (m.encargo === 'empezar') {
      partes.push(`<h4>Estructura del cuerpo <span class="ag-cifra">${pp(p.cuerpoHoy)} → ${pp(total)} · objetivo de ${OBJETIVO[0]} a ${OBJETIVO[1]}</span></h4>
        <ol class="ag-lista">${p.cuerpo.map((b) => `<li><span>${esc(b.titulo)}</span><span class="ag-cifra">${pp(b.hoy)} → ${pp(b.propuesto)}</span></li>`).join('')}</ol>`);
      partes.push(`<h4>Anexos <span class="ag-cifra">· desarrollan a fondo todo el cuerpo</span></h4>
        <ul class="ag-lista">${p.anexos.map((a) => `<li><span>${esc(a.titulo)}</span><span class="ag-etiqueta${a.nuevo ? ' ag-nuevo' : ''}">${a.nuevo ? 'nuevo' : 'ya existe'}</span></li>`).join('')}</ul>`);
    } else partes.push('<p class="ag-msg-nota">Estructura y anexos: los de ahora. No los toco salvo que me lo pidas.</p>');
    partes.push(`<h4>Tus notas <span class="ag-cifra">· ${p.notas.length}</span></h4>${p.notas.length
      ? `<ul class="ag-notas">${p.notas.slice(0, 8).map((n) => `<li><span class="ag-nota-texto">«${esc(corta(n.texto, 100))}»</span><span class="ag-nota-donde">${esc(n.en)}: ${esc(n.donde)}</span></li>`).join('')}</ul>${p.notas.length > 8 ? `<p class="ag-msg-nota">Y ${p.notas.length - 8} más.</p>` : ''}`
      : '<p class="ag-msg-nota">No hay notas magenta.</p>'}`);
    if (p.pedidos.length) partes.push(`<h4>Lo que me has pedido</h4><ul>${p.pedidos.map((x) => `<li>${esc(corta(x, 140))}</li>`).join('')}</ul>`);
    if (p.dudas.length) partes.push(`<h4>Dudas</h4><ul>${p.dudas.map((d) => `<li>${esc(d)}</li>`).join('')}</ul>`);
    const notas = m.plan.reduce((s, t) => s + t.notas, 0);
    partes.push(`<details class="ag-plegable"${viva ? ' open' : ''}><summary>Plan en tandas (${m.plan.length}${notas ? `, ${notas === 1 ? '1 nota' : `${notas} notas`}` : ''})</summary>${listaPlan(m.plan)}</details>`);
    const cuerpo = `<p>${esc(m.intro)}</p>${partes.join('')}`;
    if (!viva) {
      const aprobada = r.aprobadoEn >= 0 && m.n === r.propuesta && r.mensajes.indexOf(m) < r.aprobadoEn;
      return `<details class="ag-msg ag-msg-agente ag-vieja" data-quien="agente"><summary>Propuesta ${m.n}${aprobada ? ' (la aprobada)' : ''}</summary>${cuerpo}</details>`;
    }
    return `<div class="ag-msg ag-msg-agente ag-viva" data-quien="agente"><p class="ag-msg-quien">Agente · propuesta ${m.n}</p>${cuerpo}
        ${r.pensando ? '' : `<div class="ag-botones"><button type="button" class="ag-boton ag-principal" data-ag="aprobar">Aprobar el plan y lanzar las tandas</button></div>
        <p class="ag-nota">O sigue hablándolo abajo. Con tu visto bueno, el distribuidor lanza cada tanda con un agente nuevo (el plan, el relevo y el tema) y la comprueba antes de la siguiente; solo te para si hace falta que decidas.</p>`}
      </div>`;
  }

  function listaPlan(plan) {
    return `<ol class="ag-plan">${plan.map((t) => `<li class="ag-tanda ag-${t.estado}${t.cierre ? ' ag-cierre' : ''}">
        <span class="ag-tanda-n">${esc(t.n)}</span>
        <span class="ag-tanda-textos"><span class="ag-tanda-titulo">${esc(t.titulo)}</span>${t.estado === 'curso'
          ? `<span class="ag-tanda-linea ag-fase">${esc(fase(t))}</span>`
          : t.linea ? `<span class="ag-tanda-linea">${esc(t.linea)}</span>`
            : t.cierre ? '' : `<span class="ag-tanda-linea">${t.notas === 1 ? '1 nota' : `${t.notas} notas`} · ${pp(t.paginas)}</span>`}</span>
      </li>`).join('')}</ol>`;
  }

  function decision(r) {
    const d = r.decision;
    if (!d || r.estado !== 'parado') return '';
    return `<section class="ag-decision" aria-label="Decisión">
        <p class="ag-decision-tipo">${esc(d.tipo)} <span class="ag-cifra">· ${esc(d.tanda)}</span></p>
        <p class="ag-decision-texto">${esc(d.texto)} El distribuidor no lanza la tanda siguiente hasta que respondas.</p>
        <div class="ag-opciones">${d.opciones.map((o) => `<button type="button" class="ag-boton" data-ag="opcion" data-opcion="${esc(o)}">${esc(o)}</button>`).join('')}</div>
        <p class="ag-nota">O contéstale abajo con tus palabras.</p>
      </section>`;
  }

  function resumen(r) {
    const hechas = r.plan.filter((t) => !t.cierre);
    const notas = hechas.reduce((s, t) => s + t.notas, 0);
    const min = Math.max(1, Math.round((r.fin - r.inicio) / 60000));
    const usados = [...new Set(r.plan.filter((t) => t.modelo).map((t) => modeloYPotencia(t.modelo, t.potencia)))];
    const decididas = r.decisiones.filter((d) => d.encargo === r.inicio).map((d) => `${d.tipo} (${d.tanda}): ${d.respuesta}.`)
      .concat(r.notasRelevo.filter((n) => n.encargo === r.inicio).map((n) => `Durante las tandas: ${corta(n.texto, 120)}`));
    const abierto = r.decisiones.filter((d) => d.encargo === r.inicio && /próxima ronda/.test(d.respuesta)).map((d) => `${d.texto.replace(/\.$/, '')}: para la próxima ronda.`);
    const lista = (xs, vacio) => xs.length ? `<ul>${xs.map((x) => `<li>${esc(x)}</li>`).join('')}</ul>` : `<p class="ag-vacio">${esc(vacio)}</p>`;
    return `<section class="ag-resumen" aria-label="Resumen del encargo">
        <h3 class="ag-sub">Resumen</h3>
        <p>${hechas.length === 1 ? '1 tanda' : `${hechas.length} tandas`}, cada una con un agente nuevo y comprobada por el distribuidor;
          ${notas === 1 ? '1 nota resuelta' : `${notas} notas resueltas`}, en ${min} min. Las páginas del cuerpo se miden al compilar.</p>
        ${usados.length ? `<p class="ag-cifra">${esc(usados.join(' · '))}</p>` : ''}
        ${decididas.length ? `<h4>Lo que decidiste</h4>${lista(decididas, '')}` : ''}
        <h4>Decidido por inferencia</h4>${lista(['Las notas que pedían explicar mejor se han resuelto con más claridad, no con más extensión.'], '')}
        <h4>Abierto</h4>${lista(abierto, 'Nada.')}
        <h4>Notas a otros temas</h4>${lista(r.remisiones.map((c) => `En ${c}: lo que este tema da por desarrollado allí.`), 'Ninguna.')}
        <h4>Comprobación completa</h4><p>Nada perdido respecto a la versión de antes del encargo.</p>
      </section>
      <div class="ag-botones"><button type="button" class="ag-boton ag-principal" data-ag="encargo" data-tipo="ronda">Nueva ronda de notas</button>
        <button type="button" class="ag-boton" data-ag="compilar">Compilar</button></div>
      <p class="ag-nota ag-compilar" aria-live="polite"></p>`;
  }

  function pie(r) {
    return `${r.relevo ? `<span>Relevo al día: ${esc(r.relevo.tanda)}, a las ${esc(hora(r.relevo.cuando))}</span>` : '<span>Sin relevo todavía</span>'}
        <span class="ag-prueba" title="La app todavía no lanza el agente: se simula con este tema, sus respuestas también, y no escribe nada.">De prueba</span>`;
  }

  function clic(ev, codigo) {
    const b = ev.target.closest('[data-ag]');
    if (!b) return;
    const r = de(codigo), v = vistas.get(codigo);
    if (!r || !v) return;
    const que = b.dataset.ag;
    if (que === 'cerrar') { cerrar(codigo); return; }
    if (que === 'config') {
      const c = v.el.querySelector('.ag-config'), abrirla = c.hidden;
      c.hidden = !abrirla;
      b.setAttribute('aria-expanded', String(abrirla));
      if (abrirla) v.el.querySelector('.ag-modelo').focus();
      return;
    }
    if (que === 'volver') { volver(r); return; }
    if (que === 'retomar') { retomar(r); return; }
    if (que === 'encargo') {
      const t = v.el.querySelector('.ag-texto');
      const texto = r.estado === 'libre' && t ? t.value.trim() : '';
      if (t && texto) t.value = '';
      encargar(r, b.dataset.tipo, texto, v.ctx.doc, Number(v.ctx.cuerpo) || 0);
      return;
    }
    if (que === 'bandeja') {
      darBandeja(r, [...v.el.querySelectorAll('[data-ag-bandeja]:checked')].map((x) => x.dataset.agBandeja));
      return;
    }
    if (que === 'aprobar') { aprobar(r); return; }
    if (que === 'pausar') { pausar(r); return; }
    if (que === 'seguir') { seguir(r); return; }
    if (que === 'opcion') { if (r.estado === 'parado') { decir(r, { quien: 'tu', texto: b.dataset.opcion }); decidir(r, b.dataset.opcion); } return; }
    if (que === 'compilar') {
      const nota = v.el.querySelector('.ag-compilar');
      // 0.58.3: las notas para el agente no impiden compilar (no salen en el PDF), salvo una sin cerrar o una con párrafos dentro
      // de \textbf, \emph o un título: lo mira notasClaude.js en el tema entero, tal como está ahora
      const N = notasClaude();
      const doc = v.ctx && v.ctx.doc;
      const k = N && doc && doc.texto ? N.contar(doc.texto()) : null;
      const malas = [];
      if (k && k.sinCerrar) malas.push(k.sinCerrar === 1 ? 'una nota para el agente no se cierra (le falta su })' : `${k.sinCerrar} notas para el agente no se cierran (les falta su })`);
      if (k && k.conParrafoEnCorta) malas.push(k.conParrafoEnCorta === 1 ? 'una nota con párrafos va dentro de \\textbf, \\emph o un título' : `${k.conParrafoEnCorta} notas con párrafos van dentro de \\textbf, \\emph o un título`);
      if (nota) nota.textContent = malas.length
        ? `No se compila: ${malas.join(', y ')}. En el editor, su \\agente{ está subrayado en rojo.`
        : 'De prueba: la app todavía no compila. Lo hará con este botón, cuando lo pidas.';
    }
  }

  // ---------------------------------------------------------------- los agentes en la barra del editor y los avisos
  // A la izquierda de la nota, junto al buscador: un botón con una burbuja que cuenta los agentes que esperan algo de ti
  // (tu respuesta a su propuesta, una decisión o tu revisión) y, al pulsarlo, la lista de los que están en marcha y en qué andan.
  let boton = null, burbuja = null;
  function montar(sitio) {
    if (!sitio) return;
    sitio.innerHTML = `<button type="button" class="ag-agentes" aria-haspopup="dialog" aria-expanded="false" aria-label="Agentes de los temas">${DESTELLO}<span class="ag-burbuja" hidden></span></button>
      <div class="ag-lista" role="dialog" aria-label="Agentes de los temas" hidden></div>`;
    boton = sitio.querySelector('.ag-agentes');
    burbuja = sitio.querySelector('.ag-burbuja');
    menu = sitio.querySelector('.ag-lista');
    boton.addEventListener('click', () => desplegar(menu.hidden));
    menu.addEventListener('click', (ev) => {
      const b = ev.target.closest('[data-ag-tema]');
      if (b) { desplegar(false); ir(b.dataset.agTema); }
    });
    document.addEventListener('mousedown', (ev) => { if (menu && !menu.hidden && !sitio.contains(ev.target)) desplegar(false); });
    document.addEventListener('keydown', (ev) => { if (ev.key === 'Escape' && menu && !menu.hidden) { desplegar(false); boton.focus(); } });
    pintarMenu();
  }

  function desplegar(si) {
    if (!menu) return;
    menu.hidden = !si;
    boton.setAttribute('aria-expanded', String(!!si));
    if (si) pintarMenu();
  }

  function ir(codigo) {
    const r = de(codigo) || nuevo(codigo, '');   // también un tema que solo tiene mensajes en la bandeja
    r.abierto = true;
    const destino = `#editor?tema=${encodeURIComponent(codigo)}`;
    if (location.hash === destino) { const v = vistas.get(codigo); if (v) abrir(v.ctx); } else location.hash = destino;
  }

  function corto(r) {
    if (r.estado === 'trabajando' || r.estado === 'pausado') {
      const t = r.plan[r.actual];
      return `${r.estado === 'pausado' ? 'en pausa · ' : ''}${t ? t.n : ''} de ${r.plan.length}`;
    }
    if (r.estado === 'alineando') return r.pensando ? 'pensando' : 'tu respuesta';
    if (r.estado === 'libre') {
      const n = enBandeja(r.codigo);
      return n ? `${n} en la bandeja` : r.deMesa.length ? (r.deMesa.length === 1 ? '1 mensaje para el próximo encargo' : `${r.deMesa.length} mensajes para el próximo encargo`) : 'en el inicio';
    }
    return { leyendo: 'preparando', parado: 'decide tú', terminado: 'tu revisión' }[r.estado] || '';
  }

  const enBandeja = (codigo) => (window.Bandeja ? window.Bandeja.deTema(codigo).length : 0);

  function pintarMenu() {
    if (!boton) return;
    // los temas con mensajes en la bandeja también salen, aunque su agente no haya empezado
    if (window.Bandeja) for (const c of Object.keys(window.Bandeja.porTema())) if (!de(c)) nuevo(c, '');
    const activos = [...runs.values()].filter((r) => r.estado !== 'libre' || r.retomar || r.deMesa.length || enBandeja(r.codigo));
    const n = activos.filter(necesita).length;
    burbuja.hidden = !n;
    burbuja.textContent = n > 9 ? '9+' : String(n);
    boton.title = n ? `Agentes: ${n === 1 ? '1 te necesita' : `${n} te necesitan`}` : activos.length ? `Agentes en marcha: ${activos.length}` : 'Agentes de los temas';
    boton.classList.toggle('ag-hay', activos.length > 0);
    if (menu.hidden) return;
    menu.innerHTML = activos.length ? `<p class="ag-lista-titulo">Agentes de los temas</p>${activos.map((r) => {
      const curso = r.estado === 'trabajando' || r.estado === 'pausado' || r.estado === 'parado';
      const hechas = r.plan.filter((t) => t.estado === 'hecha').length;
      const t = r.plan[r.actual];
      return `<button type="button" class="ag-lista-fila ag-menu-${r.estado}${necesita(r) ? ' ag-te-necesita' : ''}" data-ag-tema="${esc(r.codigo)}">
          <span class="ag-lista-cab"><span class="ag-punto" aria-hidden="true"></span><span class="ag-menu-codigo">${esc(r.codigo)}</span>
            <span class="ag-menu-estado">${esc(corto(r))}</span>${necesita(r) ? '<span class="ag-lista-aviso">te necesita</span>' : ''}</span>
          ${r.titulo ? `<span class="ag-lista-tema">${esc(corta(r.titulo, 70))}</span>` : ''}
          ${curso ? `<span class="ag-barra"><span style="width:${r.plan.length ? (hechas / r.plan.length) * 100 : 0}%"></span></span>` : ''}
          ${curso && t ? `<span class="ag-lista-que">${esc(t.n)} · ${esc(corta(t.titulo, 48))}${t.estado === 'curso' ? ` — ${esc(fase(t))}` : ''}</span>` : ''}
        </button>`;
    }).join('')}` : '<p class="ag-lista-vacia">Ningún agente en marcha. Cada tema tiene el suyo: botón <b>Agente</b> de su barra.</p>';
  }

  function avisar(r) {
    if (!avisos) { avisos = document.createElement('div'); avisos.className = 'ag-avisos'; avisos.setAttribute('aria-live', 'polite'); document.body.appendChild(avisos); }
    const a = document.createElement('div');
    a.className = 'ag-aviso';
    const que = r.estado === 'parado' ? 'el agente necesita que decidas' : r.estado === 'alineando' ? 'el agente te ha contestado' : 'el agente ha terminado';
    a.innerHTML = `<span>${esc(r.codigo)}: ${que}</span>
      <button type="button" class="ag-boton ag-principal">Ver</button><button type="button" class="ag-aviso-cerrar" aria-label="Cerrar el aviso">✕</button>`;
    a.querySelector('.ag-principal').addEventListener('click', () => { a.remove(); ir(r.codigo); });
    a.querySelector('.ag-aviso-cerrar').addEventListener('click', () => a.remove());
    avisos.appendChild(a);
    setTimeout(() => a.remove(), 12000);
  }

  // ---------------------------------------------------------------- Ajustes › Agente: el modelo y la potencia de los agentes nuevos
  function pintarAjustes(cont) {
    const { grupo, fila, segmentos } = window.Ajustes.piezas;
    const d = porDefecto();
    cont.innerHTML = grupo('Agentes nuevos', [
      fila('Modelo', 'Con el que empieza el agente de cada tema. En su panel se cambia para ese tema.',
        segmentos('data-aj-agente-modelo', CONFIG.modelos.map((m) => [m.id, esc(m.nombre)]), d.modelo, 'Modelo por defecto')),
      fila('Potencia', 'Cuánto razona antes de responder: con más potencia, más a fondo y más despacio.',
        segmentos('data-aj-agente-potencia', CONFIG.potencias.map((p) => [p.id, esc(p.nombre)]), d.potencia, 'Potencia por defecto')),
    ], 'De prueba: la lista de modelos y potencias se confirma al conectar el agente (Agent SDK); está en main/config/agente.json.');
    cont.addEventListener('click', (ev) => {
      const b = ev.target.closest && ev.target.closest('[data-aj-agente-modelo], [data-aj-agente-potencia]');
      if (!b) return;
      if (b.dataset.ajAgenteModelo) guardado().poner('agenteModelo', b.dataset.ajAgenteModelo);
      else guardado().poner('agentePotencia', b.dataset.ajAgentePotencia);
      window.Ajustes.repintar('agente');
    });
  }
  if (window.Ajustes) window.Ajustes.registrar('agente', { titulo: 'Agente', orden: 1.5, pintar: pintarAjustes });

  // la bandeja cambia (un mensaje nuevo en la Mesa, uno dado a un agente): los paneles abiertos y el menú, al día
  if (window.Bandeja) window.Bandeja.escuchar(() => { for (const r of runs.values()) pintar(r); pintarMenu(); });

  return { alternar, abrir, cerrar, alVer, soltar, montar, estado: (codigo) => { const r = de(codigo); return r ? r.estado : 'libre'; } };
})();
