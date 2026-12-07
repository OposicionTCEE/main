// Pantalla Calendario (main/APP.md §11): el calendario de vueltas del Panel Oposición, de momento solo para verlo.
// Usa tal cual la lógica del panel (main/extension/calendario.js para el reparto de los días y progreso.js para el tiempo que le
// falta a cada tema, que pesa en el reparto: main/CALENDARIO.md §6) y los mismos datos (progreso/calendarios, progreso/equipos,
// progreso/test y test/preguntas.json), así que cada día enseña los mismos temas que en VS Code. Estado en la dirección:
// #calendario?mes=2026-12&dia=2026-12-07
// Cambios DE PRUEBA (main/APP.md §11, main/CALENDARIO.md §2 y §7; los mismos que calendarioPanel.js): crear un calendario (con
// vista previa y otra variante), eliminarlo, reorganizar o ampliar las semanas por venir, librar un día (repartir, pasar a la
// siguiente, recolocar), estudiar el día libre, mover el cante, cambiar el orden de estudio, mover un tema a otra semana y traer
// uno. Con la lógica del panel tal cual (calendario.js y afinidad.js), sobre una copia en memoria: el fichero de
// progreso/calendarios no cambia, se puede deshacer, y iCloud solo publica los calendarios de verdad.
// Enlace con iCloud (main/APP.md §13; lo hace la envoltura con EventKit): el plan, desde hoy, se publica en un calendario «TCEE»
// de iCloud (un evento de día entero por día de estudio y por cante) y las citas de los demás calendarios se ven aquí.
// Los ajustes del enlace (qué se publica, cada cuánto, qué calendarios se ven, dejar de enlazar) están en Ajustes › Calendario
// (ajustes.js). En la cabecera queda solo el icono de iCloud: dice si está al día y, al pulsarlo, actualiza; además, se actualiza
// solo una o dos veces al día (al abrir la app, al ver el Calendario y cada media hora se mira si toca).
'use strict';
window.PantallaCalendario = (() => {
  const { esc } = window.LatexHTML;
  const PARTE = { entero: '', empieza: 'empieza', sigue: 'continúa', termina: 'termina' };
  const ESTADO = { trabajada: 'Semana trabajada', 'en curso': 'Semana en curso', 'por venir': 'Por venir' };

  let principal = null;
  let base = null;          // {C, G, cals, comb, test, temario, colores} o {error}
  let cargando = null;
  // iCloud: lo que dice la envoltura y lo recordado en este Mac ({enlazado, huella, cuando, eventos})
  // calendarios: los del Mac (para elegir cuáles se ven), o {error} si la app instalada no sabe listarlos
  const ICLOUD = { permiso: null, calendario: null, ocupado: false, error: null, aviso: null, citas: new Map(), pidiendo: new Set(), calendarios: null };
  const recuerdo = () => (window.App ? window.App.guardado.leer('icloud', {}) : {});
  const recordar = (x) => { if (window.App) window.App.guardado.poner('icloud', { ...recuerdo(), ...x }); };
  const minutos = new Map();   // código → minutos que faltan (null: sin carpeta en el temario)
  const programas = new Map();
  let st = { cal: null, mes: null, semana: null, dia: null };
  // ---- cambios de prueba (nada se guarda): copias en memoria de los calendarios cambiados o creados aquí
  const copias = new Map();      // id → calendario cambiado o nuevo
  const nuevos = [];             // ids de los creados aquí, el más reciente primero
  const quitados = new Set();    // ids de los de la carpeta «eliminados» aquí
  const textos = new Map();      // código → texto del tema (para la afinidad) o null
  const afinidades = new Map();  // ejercicio → promesa de {af, prog}
  let aviso = '';                // lo que ha hecho el último cambio
  let ocupado = '';              // mientras se calcula algo largo
  let confirmar = null;          // 'borrar' | 'reorganizar'
  let traer = null;              // {semana, cargando, mejores, todos}
  let pasar = null;              // {semana, codigo}: adónde va un tema
  let form = null;               // calendario nuevo: {o: opciones, previa, calculando, error}

  // ---------------------------------------------------------------- fechas (como las guarda el panel: AAAA-MM-DD, hora local)
  const aFecha = (s) => { const [a, m, d] = s.split('-').map(Number); return new Date(a, m - 1, d); };
  const aIso = (d) => `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')}`;
  const corto = (s) => aFecha(s).toLocaleDateString('es-ES', { day: 'numeric', month: 'short' });
  const hoy = () => aIso(new Date());
  const largo = (s) => aFecha(s).toLocaleDateString('es-ES', { weekday: 'long', day: 'numeric', month: 'long' });
  const mesTitulo = (ym) => { const [a, m] = ym.split('-').map(Number); const t = new Date(a, m - 1, 1).toLocaleDateString('es-ES', { month: 'long', year: 'numeric' }); return t.charAt(0).toUpperCase() + t.slice(1); };
  const sumarMes = (ym, n) => { const [a, m] = ym.split('-').map(Number); const d = new Date(a, m - 1 + n, 1); return aIso(d).slice(0, 7); };
  const sinEj = (c) => c.replace(/^[34]\./, '');

  /** Días que enseña la rejilla del mes: de lunes a domingo, semanas enteras */
  function rejilla(ym) {
    const [a, m] = ym.split('-').map(Number);
    const ini = new Date(a, m - 1, 1);
    ini.setDate(1 - ((ini.getDay() + 6) % 7));
    const fin = new Date(a, m, 0);
    fin.setDate(fin.getDate() + (6 - ((fin.getDay() + 6) % 7)));
    const dias = [];
    for (const d = new Date(ini); d <= fin; d.setDate(d.getDate() + 1)) dias.push(aIso(d));
    return dias;
  }

  // ---------------------------------------------------------------- datos
  async function leerJsons(carpeta) {
    const lista = await window.Datos.lista(carpeta);
    if (!lista) return null;
    const ficheros = lista.filter((e) => !e.carpeta && e.nombre.endsWith('.json'));
    return (await Promise.all(ficheros.map((f) => window.Datos.json(`${carpeta}/${f.nombre}`)))).filter(Boolean);
  }

  /** Preguntas de test por tema cuya última respuesta fue error o blanco (como Progreso.test() en extension.js) */
  async function erroresTest() {
    const [banco, respuestas] = await Promise.all([window.Datos.json('test/preguntas.json'), leerJsons('progreso/test')]);
    const tema = Object.fromEntries(((banco && banco.preguntas) || []).map((q) => [q.id, q.tema]));
    const sesiones = (respuestas || []).flatMap((x) => x.sesiones || []).sort((a, b) => (a.fecha || '').localeCompare(b.fecha || ''));
    const ultima = {};
    for (const s of sesiones) for (const r of s.respuestas || []) ultima[r.id] = r.ok;
    const v = {};
    for (const [id, ok] of Object.entries(ultima)) {
      const c = tema[id];
      if (!c || ok === true) continue;
      const x = v[c] || (v[c] = { errores: 0, blancos: 0 });
      if (ok === false) x.errores++; else x.blancos++;
    }
    return v;
  }

  async function cargarBase() {
    if (!(await window.Datos.lista('progreso')).length) {
      return { error: 'No encuentro tus calendarios: falta la carpeta progreso dentro de TCEE. Se descarga con «Sincronizar» en VS Code.' };
    }
    const [C, G, cals, equipos, test, temario] = await Promise.all([
      window.Modulos.cargar('main/extension/calendario.js'),
      window.Modulos.cargar('main/extension/progreso.js'),
      leerJsons('progreso/calendarios'),
      leerJsons('progreso/equipos'),
      erroresTest(),
      window.Datos.temario(),
    ]);
    const validos = (cals || []).filter((c) => c && c.id && Array.isArray(c.semanas) && c.semanas.length)
      .sort((a, b) => (b.creado || '').localeCompare(a.creado || ''));
    // color del bloque de cada tema (config/bloques.json), como en Temas
    const colores = {};
    if (temario) {
      for (const def of Object.values(temario.bloques || {})) for (const b of def.bloques || []) for (const c of b.temas || []) colores[c] = window.PantallaTemas.color(b.color);
    }
    return { C, G, cals: validos, comb: G.combinar(equipos || []), test, colores };
  }

  async function asegurarBase() {
    cargando = cargando || cargarBase().catch((e) => ({ error: `No he podido leer los calendarios: ${e.message || e}` }));
    base = await cargando;
    if (base.error) cargando = null;
    return base;
  }

  async function programa(ejercicio) {
    if (!programas.has(ejercicio)) programas.set(ejercicio, window.Datos.json(`main/config/programa_${ejercicio}.json`));
    return programas.get(ejercicio);
  }

  /** Minutos que le faltan a cada tema (pendientes del texto + tu ritmo + errores de test), como en el panel */
  async function asegurarMinutos(codigos) {
    const faltan = codigos.filter((c) => !minutos.has(c));
    await Promise.all(faltan.map(async (c) => {
      const t = await window.Datos.tema(c);
      textos.set(c, t ? t.texto : null);
      if (!t) { minutos.set(c, null); return; }
      const p = base.G.pendientes(t.texto, t.estado);
      minutos.set(c, base.G.estimar(p, base.comb.temas[c], base.comb.ritmo, base.test[c]).minutos);
    }));
  }

  const pesosDe = () => { const p = {}; for (const [c, m] of minutos) if (m != null) p[c] = m || 0; return p; };

  /** Días con su tipo y sus temas, y el estado de cada semana (como calendarioPanel.js, vista) */
  function vista(cal) {
    const { C } = base;
    const pesos = pesosDe();
    const h = hoy();
    const dias = {};
    const semanas = cal.semanas.map((s, w) => {
      const inicio = C.inicioSemana(cal, w);
      const rep = C.repartir(cal, w, pesos);
      for (let d = inicio; d <= s.cante; d = C.masDias(d, 1)) {
        let tipo = 'estudio';
        if (d === s.cante) tipo = 'cante';
        else if ((cal.librados || {})[d]) tipo = 'librado';
        else if (!(d in rep.dias)) tipo = 'libre';
        dias[d] = { tipo, semana: w, temas: rep.dias[d] || [] };
      }
      const estado = s.cante < h ? 'trabajada' : inicio <= h ? 'en curso' : 'por venir';
      return { n: w + 1, cante: s.cante, inicio, temas: s.temas, orden: s.orden && s.orden.length === s.temas.length ? s.orden : s.temas,
        bloque: s.bloque, estado, sinDias: rep.sinDias, sobrecarga: s.temas.length > cal.opciones.temasSemana };
    });
    return { dias, semanas };
  }

  // ---------------------------------------------------------------- pintar
  async function mostrar(destino, params) {
    if (principal !== destino) { principal = destino; conectar(); }
    principal.innerHTML = '<section class="calendario"><header class="cabecera"><h1>Calendario</h1></header><p class="cargando">Leyendo tus calendarios…</p></section>';
    await asegurarBase();
    if (base.error) { principal.querySelector('.cargando').outerHTML = `<p class="aviso">${esc(base.error)}</p>`; return; }
    if (!lista().length) { pintarVacio(); return; }
    const cal = lista().find((c) => c.id === params.get('cal')) || lista()[0];
    st = {
      cal: cal.id,
      mes: /^\d{4}-\d{2}$/.test(params.get('mes') || '') ? params.get('mes') : mesInicial(cal),
      dia: /^\d{4}-\d{2}-\d{2}$/.test(params.get('dia') || '') ? params.get('dia') : null,
      semana: null,
    };
    await pintar();
    iniciarIcloud();
  }

  /** Los calendarios que se ven: los creados aquí (de prueba) y los de la carpeta, con sus cambios de prueba si los hay */
  const lista = () => [...nuevos.map((id) => copias.get(id)), ...base.cals.filter((c) => !quitados.has(c.id)).map((c) => copias.get(c.id) || c)];
  const calActivo = () => lista().find((c) => c.id === st.cal) || lista()[0];
  const dePrueba = (cal) => (nuevos.includes(cal.id) ? 'nuevo' : copias.has(cal.id) ? 'cambiado' : null);
  /** El mes que se enseña al abrir un calendario: el de hoy si cae dentro, si no el de su primera semana */
  function mesInicial(cal) {
    const primero = base.C.inicioSemana(cal, 0);
    const ultimo = cal.semanas[cal.semanas.length - 1].cante;
    const h = hoy();
    return (h >= primero && h <= ultimo ? h : primero).slice(0, 7);
  }
  function irA(id) {
    const cal = lista().find((c) => c.id === id) || lista()[0];
    st = { cal: cal.id, mes: mesInicial(cal), semana: null, dia: null };
    traer = null;
    pasar = null;
    confirmar = null;
    pintar();
  }
  function pintarVacio() {
    principal.innerHTML = `<section class="calendario"><header class="cabecera"><h1>Calendario</h1></header>
      ${aviso ? `<p class="cal-hecho" role="status">${esc(aviso)}</p>` : ''}
      <p class="vacio">Aún no tienes ningún calendario. Se crean en VS Code (Panel Oposición › Calendario › Nuevo calendario); aquí puedes probar cómo será crearlo.</p>
      <p><button type="button" class="cal-boton" data-cal="nuevo">Nuevo calendario</button></p></section>`;
    aviso = '';
  }

  async function pintar() {
    const cal = calActivo();
    const dias = rejilla(st.mes);
    const { C } = base;
    // semana elegida: la del día elegido, la de hoy, o la primera
    const h = hoy();
    const semanaDe = (d) => cal.semanas.findIndex((s, w) => d >= C.inicioSemana(cal, w) && d <= s.cante);
    if (st.semana == null) {
      const w = st.dia ? semanaDe(st.dia) : cal.semanas.findIndex((s) => h <= s.cante);
      st.semana = w >= 0 ? w : 0;
    }
    // el reparto de las semanas a la vista necesita los minutos de sus temas
    const visibles = cal.semanas.map((s, w) => w).filter((w) => w === st.semana || (C.inicioSemana(cal, w) <= dias[dias.length - 1] && cal.semanas[w].cante >= dias[0]));
    await asegurarMinutos([...new Set(visibles.flatMap((w) => cal.semanas[w].temas))]);
    const prog = (await programa(cal.ejercicio)) || { temas: [] };
    const et = Object.fromEntries(prog.temas.map((t) => [t.codigo, { breve: t.breve || t.corto || t.titulo, corto: t.corto || t.titulo, titulo: t.titulo || t.corto }]));
    const V = { ...vista(cal), et, cal };
    const s = V.semanas[st.semana];
    const todos = lista();
    const sel = todos.length > 1
      ? `<select class="cal-elegir" aria-label="Calendario">${todos.map((c) => `<option value="${esc(c.id)}"${c.id === cal.id ? ' selected' : ''}>${esc(c.nombre)}${nuevos.includes(c.id) ? ' (de prueba)' : ''}</option>`).join('')}</select>`
      : `<span class="cal-nombre">${esc(cal.nombre)}</span>`;
    const enCurso = V.semanas.find((x) => x.estado === 'en curso');
    principal.innerHTML = `<section class="calendario">
      <header class="cabecera">
        <h1>Calendario</h1>
        <nav class="cal-nav" aria-label="Mes">
          <button type="button" class="cal-flecha" data-mes="-1" aria-label="Mes anterior">‹</button>
          <h2 class="cal-mes-titulo">${esc(mesTitulo(st.mes))}</h2>
          <button type="button" class="cal-flecha" data-mes="1" aria-label="Mes siguiente">›</button>
          <button type="button" class="cal-hoy" data-hoy>Hoy</button>
        </nav>
      </header>
      <div class="cal-fila-resumen"><p class="cal-resumen">${sel}${enCurso ? ` Semana ${enCurso.n} de ${V.semanas.length}: cante el ${esc(largo(enCurso.cante))}.` : ` ${V.semanas.length} semanas, del ${esc(largo(V.semanas[0].inicio))} al ${esc(largo(V.semanas[V.semanas.length - 1].cante))}.`}</p>
        <div class="cal-icloud">${pintarIcloud()}</div></div>
      ${herramientas(V)}
      <div class="cal-cuerpo">
        <div class="cal-mes">
          <div class="cal-rejilla" role="grid" aria-label="${esc(mesTitulo(st.mes))}">
            ${['Lunes', 'Martes', 'Miércoles', 'Jueves', 'Viernes', 'Sábado', 'Domingo'].map((d) => `<div class="cal-cab" role="columnheader"><abbr title="${d}">${d.slice(0, 3)}</abbr></div>`).join('')}
            ${dias.map((d) => celda(V, d)).join('')}
          </div>
          <p class="cal-leyenda">Cada día, los temas que tocan; el porcentaje es la parte del tema que toca ese día. Las semanas trabajadas (su cante ya pasó) salen atenuadas.${hayCitas() ? ' En gris, tus citas del Calendario del Mac.' : ''}</p>
        </div>
        <aside class="cal-lado">${s ? detalleSemana(V, st.semana) : ''}${detalleDia(V)}</aside>
      </div>
    </section>`;
    escribirDireccion();
    cargarCitas(dias[0], dias[dias.length - 1]);
    aviso = '';
  }

  /** Bajo el resumen: Nuevo, Reorganizar y Eliminar; el aviso de prueba con su «Deshacer», lo que ha hecho el último cambio y,
   *  si dos o más semanas por venir están sobrecargadas, la recomendación de ampliar (CALENDARIO.md §7) */
  function herramientas(V) {
    const cal = V.cal;
    const tipo = dePrueba(cal);
    const sc = base.C.sobrecargadas(cal, hoy()).map((x) => x.w);
    const k = cal.opciones.temasSemana;
    const quieto = ocupado ? ' disabled' : '';
    const botones = confirmar === 'borrar'
      ? `<span class="cal-confirma">¿Eliminar «${esc(cal.nombre)}»?</span><button type="button" class="cal-boton peligro" data-cal="borrar-si">Eliminar</button><button type="button" class="cal-boton" data-cal="no">Cancelar</button>`
      : confirmar === 'reorganizar'
        ? `<span class="cal-confirma">¿Rehacer por temática todas las semanas por venir?</span><button type="button" class="cal-boton primario" data-cal="reorganizar-si">Reorganizar</button><button type="button" class="cal-boton" data-cal="no">Cancelar</button>`
        : `<button type="button" class="cal-boton" data-cal="nuevo"${quieto}>Nuevo calendario</button>
          <button type="button" class="cal-boton" data-cal="reorganizar" title="Rehace las semanas que aún no han empezado con el contenido actual de los temas"${quieto}>Reorganizar semanas por venir</button>
          <button type="button" class="cal-boton" data-cal="borrar"${quieto}>Eliminar calendario</button>`;
    return `<div class="cal-herramientas">${botones}</div>
      ${tipo ? `<p class="cal-prueba">${tipo === 'nuevo' ? 'Calendario de prueba, creado aquí: no se guarda.' : 'Cambios de prueba: tu calendario sigue como estaba en tu carpeta.'}
        <button type="button" class="cal-enlace" data-cal="deshacer"${quieto}>${tipo === 'nuevo' ? 'Quitarlo' : 'Deshacer los cambios'}</button></p>` : ''}
      ${ocupado ? `<p class="cal-ocupado" role="status">${esc(ocupado)}</p>` : aviso ? `<p class="cal-hecho" role="status">${esc(aviso)}</p>` : ''}
      ${sc.length >= 2 ? `<div class="cal-sobrecarga"><p><strong>${sc.length} semanas por venir tienen más de ${k} temas</strong> (${sc.map((w) => `semana ${w + 1}`).join(', ')}). Conviene ampliar el calendario.</p>
        <div class="cal-acciones"><button type="button" class="cal-boton" data-cal-ampliar="parcial" title="Los temas que peor encajan en cada semana sobrecargada forman semanas nuevas al final"${quieto}>Añadir semanas con los temas que sobran</button>
          <button type="button" class="cal-boton" data-cal-ampliar="completo" title="Rehace todas las semanas por venir por temática, con las semanas que hagan falta; la semana en curso no se toca"${quieto}>Reorganizar todas las semanas por venir</button></div></div>` : ''}`;
  }

  function celda(V, d) {
    const info = V.dias[d];
    const fuera = d.slice(0, 7) !== st.mes;
    const s = info ? V.semanas[info.semana] : null;
    const cls = ['cal-dia', fuera ? 'fuera' : '', info ? `t-${info.tipo}` : 'sin', d === hoy() ? 'hoy' : '', d === st.dia ? 'elegido' : '',
      info ? `banda${info.semana % 2}` : '', info && info.semana === st.semana ? 'de-la-semana' : '', s && s.estado === 'trabajada' ? 'trabajada' : ''].filter(Boolean).join(' ');
    let dentro = '';
    if (info && info.tipo === 'cante') {
      dentro = `<span class="cal-cante">Cante de la semana ${s.n}</span><span class="cal-cantados">${s.temas.map((c) => `<span class="cal-mini" style="${base.colores[c] || ''}">${esc(sinEj(c))}</span>`).join('')}</span>`;
    } else if (info && info.tipo === 'estudio') {
      dentro = info.temas.map((t) => {
        const e = V.et[t.codigo] || { breve: t.codigo, corto: t.codigo };
        const pct = t.parte !== 'entero' ? `${Math.round(t.fraccion * 100)} %` : '';
        // en el día, solo el código y la parte del tema (los títulos están a la derecha, en la semana y en el día elegido)
        return `<span class="cal-chip" style="${base.colores[t.codigo] || ''}" title="${esc(`${t.codigo}. ${e.corto}${pct ? ` (${PARTE[t.parte]}: ${pct} del tema)` : ''}`)}">`
          + `<b>${esc(sinEj(t.codigo))}</b>${pct ? `<small>${pct}</small>` : ''}</span>`;
      }).join('');
    } else if (info && info.tipo === 'libre') dentro = '<span class="cal-etq">Libre</span>';
    else if (info && info.tipo === 'librado') dentro = '<span class="cal-etq">Librado</span>';
    dentro += citasCelda(d);
    const primeraSem = info && s.inicio === d;
    const etiqueta = aFecha(d).toLocaleDateString('es-ES', { weekday: 'long', day: 'numeric', month: 'long' });
    return `<div class="${cls}${!info && tieneCitas(d) ? ' con-citas' : ''}" role="gridcell" data-dia="${d}"${info || tieneCitas(d) ? ' tabindex="0"' : ''} aria-label="${esc(etiqueta)}"${d === st.dia ? ' aria-selected="true"' : ''}>
      <span class="cal-num">${Number(d.slice(8))}${primeraSem ? `<em>Semana ${s.n}</em>` : ''}</span>${dentro}</div>`;
  }

  function detalleSemana(V, w) {
    const s = V.semanas[w];
    const tiempo = (c) => { const m = minutos.get(c); return m == null ? 'sin carpeta' : m > 0 ? `${base.G.formatoTiempo(m)} por redactar` : 'redactado'; };
    return `<section class="cal-semana">
      <header class="cal-semana-cab">
        <button type="button" class="cal-flecha" data-semana="${w - 1}"${w === 0 ? ' disabled' : ''} aria-label="Semana anterior">‹</button>
        <div><h2 class="cal-semana-titulo">Semana ${s.n}</h2><p class="cal-bloque">${esc(s.bloque || 'Sin bloque temático')}</p></div>
        <button type="button" class="cal-flecha" data-semana="${w + 1}"${w === V.semanas.length - 1 ? ' disabled' : ''} aria-label="Semana siguiente">›</button>
      </header>
      <p class="cal-cuando">Cante el ${esc(largo(s.cante))}. <span class="cal-estado e-${s.estado.replace(' ', '-')}">${ESTADO[s.estado]}</span></p>
      ${s.sobrecarga ? `<p class="cal-aviso">Esta semana tiene ${s.temas.length} temas (lo previsto son ${V.cal.opciones.temasSemana}).</p>` : ''}
      ${s.sinDias.length ? '<p class="cal-aviso">No le queda ningún día de estudio.</p>' : ''}
      <ol class="cal-temas">${s.orden.map((c, i) => {
    const e = V.et[c] || { corto: c, titulo: c };
    const quieto = ocupado ? ' disabled' : '';
    return `<li style="${base.colores[c] || ''}"><span class="cal-cod">${esc(sinEj(c))}</span>
          <span class="cal-tema"><a href="#editor?tema=${esc(c)}" class="cal-abrir" title="${esc(e.titulo)}: abrir en el editor">${esc(e.corto)}</a><small>${esc(tiempo(c))}</small></span>
          <span class="cal-tema-acc">
            <button type="button" class="cal-mini" data-cal-orden="${esc(c)}" data-dir="-1"${i === 0 ? ' disabled' : quieto} title="Estudiarlo antes" aria-label="Estudiar ${esc(c)} antes">↑</button>
            <button type="button" class="cal-mini" data-cal-orden="${esc(c)}" data-dir="1"${i === s.orden.length - 1 ? ' disabled' : quieto} title="Estudiarlo después" aria-label="Estudiar ${esc(c)} después">↓</button>
            <button type="button" class="cal-mini" data-cal-pasar="${esc(c)}"${quieto} title="Pasarlo a la semana siguiente o a la que mejor encaje">Mover</button>
          </span></li>`;
  }).join('')}</ol>
      ${pasar && pasar.semana === w ? `<div class="cal-caja"><p>¿Adónde va ${esc(sinEj(pasar.codigo))}?</p><div class="cal-acciones">
        <button type="button" class="cal-boton" data-cal-pasar-modo="absorber">A la semana siguiente</button>
        <button type="button" class="cal-boton" data-cal-pasar-modo="recolocar" title="A la semana por venir donde mejor encaja por contenido y carga de trabajo">Donde mejor encaje</button>
        <button type="button" class="cal-boton" data-cal-pasar-modo="">Cancelar</button></div></div>` : ''}
      ${s.estado !== 'trabajada' && !(traer && traer.semana === w) ? `<div class="cal-acciones"><button type="button" class="cal-boton" data-cal-traer${ocupado ? ' disabled' : ''}>Traer un tema a esta semana</button></div>` : ''}
      ${cajaTraer(V, w)}
    </section>`;
  }

  /** Traer un tema a la semana: los tres que mejor encajan y, si no, cualquiera de las semanas por venir */
  function cajaTraer(V, w) {
    if (!traer || traer.semana !== w) return '';
    if (traer.cargando) return '<div class="cal-caja"><p class="cal-ocupado">Buscando los temas que mejor encajan…</p></div>';
    if (!traer.mejores.length) return '<div class="cal-caja"><p>No hay temas en semanas por venir que se puedan traer.</p><div class="cal-acciones"><button type="button" class="cal-boton" data-cal-traer-no>Cerrar</button></div></div>';
    return `<div class="cal-caja"><p>Los que mejor encajan en esta semana:</p>
      <div class="cal-sugeridos">${traer.mejores.map((x) => `<button type="button" class="cal-sugerido" data-cal-traer-tema="${esc(x.codigo)}" title="${esc(x.corto)}" style="${base.colores[x.codigo] || ''}">
        <b>${esc(sinEj(x.codigo))}</b><span>${esc(x.breve)}</span><small>ahora en la semana ${x.semanaDesde}</small></button>`).join('')}</div>
      <label class="cal-otro">O elige otro <select data-cal-traer-otro><option value="">—</option>${traer.todos.map((x) => `<option value="${esc(x.codigo)}">${esc(sinEj(x.codigo))} ${esc(x.breve)} (semana ${x.semanaDesde})</option>`).join('')}</select></label>
      <div class="cal-acciones"><button type="button" class="cal-boton" data-cal-traer-no>Cancelar</button></div></div>`;
  }

  function detalleDia(V) {
    const d = st.dia;
    const info = d && V.dias[d];
    if (!info) {
      const solo = d ? citasDia(d) : '';
      if (solo) return `<section class="cal-dia-detalle"><h3 class="cal-dia-titulo">${esc(largo(d).replace(/^./, (x) => x.toUpperCase()))}</h3>${solo}</section>`;
      return '<p class="cal-pista">Pulsa un día para ver qué toca, librarlo, estudiar en tu día libre o mover el cante.</p>';
    }
    const s = V.semanas[info.semana];
    let cuerpo = '';
    if (info.tipo === 'estudio') {
      cuerpo = `<ul class="cal-dia-temas">${info.temas.map((t) => {
        const e = V.et[t.codigo] || { corto: t.codigo };
        return `<li><a href="#editor?tema=${esc(t.codigo)}" class="cal-abrir">${esc(t.codigo)}. ${esc(e.corto)}</a>${t.parte !== 'entero' ? ` <small>${PARTE[t.parte]}: ${Math.round(t.fraccion * 100)} % del tema</small>` : ''}</li>`;
      }).join('')}</ul>`;
    } else if (info.tipo === 'cante') cuerpo = `<p>Día de cante de la semana ${s.n}: ${s.temas.map(esc).join(', ')}.</p>`;
    else if (info.tipo === 'libre') cuerpo = '<p>Día libre.</p>';
    else cuerpo = '<p>Día librado: sus temas se repartieron en la semana.</p>';
    const quieto = ocupado ? ' disabled' : '';
    let acciones = '';
    if (info.tipo === 'estudio') {
      acciones = `<p class="cal-pregunta">¿Libras este día?</p><div class="cal-acciones">
        <button type="button" class="cal-boton" data-cal-librar="repartir"${quieto}>Repartir sus temas en la semana</button>
        <button type="button" class="cal-boton" data-cal-librar="absorber" title="La semana siguiente tendrá más temas; el resto del calendario no se mueve"${quieto}>Pasarlos a la semana siguiente</button>
        <button type="button" class="cal-boton" data-cal-librar="recolocar" title="Cada tema va a la semana por venir donde mejor encaja por contenido y carga de trabajo"${quieto}>Recolocarlos donde mejor encajen</button></div>`;
    } else if (info.tipo === 'libre') acciones = `<div class="cal-acciones"><button type="button" class="cal-boton" data-cal-estudiar${quieto}>Estudiar este día</button></div>`;
    else if (info.tipo === 'librado') acciones = `<div class="cal-acciones"><button type="button" class="cal-boton" data-cal-estudiar${quieto}>Volver a estudiar este día</button></div>`;
    if (info.tipo !== 'cante') {
      const ant = V.semanas[info.semana - 1];
      acciones += `<div class="cal-acciones"><button type="button" class="cal-boton" data-cal-cante="${info.semana}"${quieto}>Cantar aquí la semana ${s.n} (en vez del ${esc(corto(s.cante))})</button>${ant
        ? `<button type="button" class="cal-boton" data-cal-cante="${info.semana - 1}"${quieto}>Retrasar aquí el cante de la semana ${ant.n} (era el ${esc(corto(ant.cante))})</button>` : ''}</div>`;
    }
    return `<section class="cal-dia-detalle">
      <h3 class="cal-dia-titulo">${esc(largo(d).replace(/^./, (x) => x.toUpperCase()))}</h3>
      ${cuerpo}
      ${citasDia(d)}
      ${acciones}
    </section>`;
  }

  // ---------------------------------------------------------------- cambios de prueba (como calendarioPanel.js, mensaje)
  const clonar = (x) => JSON.parse(JSON.stringify(x));
  const taxonomia = (prog) => ({ ambitos: Object.fromEntries(prog.temas.map((t) => [t.codigo, t.ambitos || []])), nombres: prog.ambitos || {} });
  const etiquetas = (prog) => Object.fromEntries(prog.temas.map((t) => [t.codigo, { breve: t.breve || t.corto || t.titulo, corto: t.corto || t.titulo, titulo: t.titulo || t.corto }]));
  const titulosProg = (prog) => Object.fromEntries(prog.temas.map((t) => [t.codigo, t.titulo || t.corto]));

  /** La afinidad entre los temas del ejercicio con su contenido de ahora (afinidad.js tal cual): lee los temas una vez */
  function afinidad(ejercicio) {
    if (!afinidades.has(ejercicio)) {
      afinidades.set(ejercicio, (async () => {
        const [AF, des, prog] = await Promise.all([window.Modulos.cargar('main/extension/afinidad.js'), window.Datos.json('main/analisis/desarrollos.json'), programa(ejercicio)]);
        if (!prog) throw new Error(`falta el programa del ${ejercicio}.º ejercicio`);
        await asegurarMinutos(prog.temas.map((t) => t.codigo));
        const temas = prog.temas.map((t) => ({ ...t, texto: textos.get(t.codigo) || null }));
        return { af: AF.calcular(temas, des || { por_tema: {}, por_familia: {} }), prog };
      })().catch((e) => { afinidades.delete(ejercicio); throw e; }));
    }
    return afinidades.get(ejercicio);
  }

  function accionCal(a) {
    if (a === 'nuevo') { abrirFormulario(); return; }
    if (a === 'borrar' || a === 'reorganizar') { confirmar = a; pintar(); return; }
    if (a === 'no') { confirmar = null; pintar(); return; }
    if (a === 'reorganizar-si') { confirmar = null; cambiar({ tipo: 'ampliar', modo: 'completo' }); return; }
    const cal = calActivo();
    if (a === 'borrar-si' || (a === 'deshacer' && nuevos.includes(cal.id))) {
      confirmar = null;
      if (nuevos.includes(cal.id)) {
        nuevos.splice(nuevos.indexOf(cal.id), 1);
        copias.delete(cal.id);
        aviso = `Calendario de prueba «${cal.nombre}» quitado.`;
      } else {
        quitados.add(cal.id);
        copias.delete(cal.id);
        aviso = `«${cal.nombre}» ya no sale en la lista. De prueba: el fichero sigue en tu carpeta y vuelve al abrir la app.`;
      }
      if (!lista().length) { pintarVacio(); return; }
      irA(lista()[0].id);
      return;
    }
    if (a === 'deshacer') {
      copias.delete(cal.id);
      traer = null;
      pasar = null;
      aviso = 'Cambios deshechos: el calendario vuelve a estar como en tu carpeta.';
      pintar();
    }
  }

  /** Un cambio del calendario a la vista, sobre una copia (si algo sale mal, no queda a medias) */
  async function cambiar(m) {
    if (ocupado) return;
    const cal = clonar(calActivo());
    cal.librados = cal.librados || {};
    cal.estudio = cal.estudio || {};
    cal.cantados = cal.cantados || {};
    const { C } = base;
    const conAfinidad = m.tipo === 'traer' || m.tipo === 'ampliar' || m.modo === 'recolocar' || m.accion === 'recolocar';
    const temas = [...new Set(cal.semanas.flatMap((s) => s.temas))];
    // todos los temas pesan (carga de cada semana): sus minutos; la afinidad, la primera vez, tarda unos segundos
    ocupado = conAfinidad && !afinidades.has(cal.ejercicio) ? 'Calculando la afinidad entre los temas con su contenido de ahora; la primera vez tarda unos segundos…'
      : temas.some((c) => !minutos.has(c)) ? 'Leyendo los temas…' : '';
    if (ocupado) pintar();
    let r = { ok: true };
    let prog = { temas: [] };
    try {
      prog = (await programa(cal.ejercicio)) || prog;
      await asegurarMinutos(temas);
      const af = conAfinidad ? (await afinidad(cal.ejercicio)).af : null;
      const pesos = pesosDe();
      const h = hoy();
      const nombreSemana = (w) => `semana ${w + 1}${cal.semanas[w] && cal.semanas[w].bloque ? ` (${cal.semanas[w].bloque})` : ''}`;
      switch (m.tipo) {
        case 'librar':
          r = C.librar(cal, m.dia, m.accion, pesos, af, h);
          if (r.ok !== false) {
            r.aviso = r.movidos && r.movidos.length
              ? (m.accion === 'recolocar' ? `Día librado. Recolocados: ${r.movidos.map((c) => `${c} → ${nombreSemana(r.destinos[c])}`).join('; ')}.` : `Día librado. Pasan a la semana siguiente: ${r.movidos.join(', ')}.`)
              : 'Día librado: sus temas se reparten entre los demás días de la semana.';
          }
          break;
        case 'estudiar': C.estudiar(cal, m.dia); r.aviso = `El ${largo(m.dia)} pasa a ser de estudio.`; break;
        case 'cante': r = C.moverCante(cal, m.semana, m.dia); if (r.ok !== false) r.aviso = `El cante de la semana ${m.semana + 1} pasa al ${largo(m.dia)}.`; break;
        case 'orden': C.reordenar(cal, m.semana, m.codigo, m.dir); break;
        case 'pasar':
          if (m.modo === 'recolocar') { r = C.recolocar(cal, m.semana, m.codigo, af, pesos, h); if (r.destino != null) r.aviso = `${m.codigo} pasa a la ${nombreSemana(r.destino)}.`; }
          else { C.pasarSiguiente(cal, m.semana, m.codigo); r.aviso = `${m.codigo} pasa a la semana siguiente.`; }
          break;
        case 'traer': r = C.traer(cal, m.semana, m.codigo, af); if (r.ok) r.aviso = `${m.codigo} se trae a la semana ${m.semana + 1} desde la ${r.desde + 1}.`; break;
        case 'ampliar':
          r = C.ampliar(cal, m.modo, af, titulosProg(prog), taxonomia(prog), h, Date.now() % 100000);
          if (r.ok !== false) r.aviso = m.modo === 'completo' ? `Semanas por venir reorganizadas${r.nuevas > 0 ? ` (${r.nuevas} más)` : ''}.`
            : `Añadida${r.nuevas > 1 ? 's' : ''} ${r.nuevas} semana${r.nuevas > 1 ? 's' : ''} al final con los temas que sobraban.`;
          break;
        default: r = { ok: false, motivo: 'No sé hacer eso.' };
      }
    } catch (e) {
      r = { ok: false, motivo: `No se ha podido: ${e.message || e}.` };
    }
    ocupado = '';
    if (r.ok === false) { aviso = r.motivo || 'No se ha podido hacer.'; pintar(); return; }
    // los nombres de bloque siguen a los temas de cada semana (salvo en los calendarios importados, que conservan los suyos)
    if (['librar', 'pasar', 'ampliar', 'traer'].includes(m.tipo) && cal.opciones.modo !== 'manual') {
      const tax = taxonomia(prog);
      cal.semanas.forEach((s) => { s.bloque = C.bloque(s.temas, tax); });
    }
    copias.set(cal.id, cal);
    aviso = r.aviso || '';
    if (st.semana != null && st.semana >= cal.semanas.length) st.semana = cal.semanas.length - 1;
    pintar();
  }

  async function sugerirTraer(w) {
    if (ocupado) return;
    traer = { semana: w, cargando: true };
    pasar = null;
    const cal = calActivo();
    if (!afinidades.has(cal.ejercicio)) ocupado = 'Calculando la afinidad entre los temas con su contenido de ahora; la primera vez tarda unos segundos…';
    pintar();
    try {
      await asegurarMinutos([...new Set(cal.semanas.flatMap((s) => s.temas))]);
      const { af, prog } = await afinidad(cal.ejercicio);
      const sg = base.C.sugerirTraer(cal, w, af, pesosDe(), hoy(), 3);
      const et = etiquetas(prog);
      const pon = (x) => ({ ...x, semanaDesde: x.desde + 1, breve: (et[x.codigo] || {}).breve || x.codigo, corto: (et[x.codigo] || {}).corto || x.codigo });
      if (traer && traer.semana === w) traer = { semana: w, mejores: sg.mejores.map(pon), todos: sg.todos.map(pon) };
    } catch (e) {
      traer = null;
      aviso = `No se ha podido: ${e.message || e}.`;
    }
    ocupado = '';
    pintar();
  }

  // ---------------------------------------------------------------- calendario nuevo (de prueba): formulario y vista previa
  const semillaNueva = () => 1 + Math.floor(Math.random() * 2147483646);
  const DIAS = ['lunes', 'martes', 'miércoles', 'jueves', 'viernes', 'sábado', 'domingo'];

  async function abrirFormulario() {
    const prox = new Date();
    prox.setDate(prox.getDate() + ((2 - ((prox.getDay() + 6) % 7) + 7) % 7 || 7));   // el próximo miércoles, como el panel
    form = { o: { nombre: 'Nueva vuelta, 3er ejercicio', ejercicio: '3', temasSemana: 5, modo: 'tematico', intercalar: true, inicioTipo: 'basico', inicioTema: '3.A.1',
      primerCante: aIso(prox), diaLibre: 5, semilla: semillaNueva() }, previa: null, calculando: false, error: '' };
    await programa('3');
    pintarFormulario(true);
  }

  async function pintarFormulario(enfocar) {
    let fondo = document.querySelector('.cal-form-fondo');
    if (!form) { if (fondo) fondo.remove(); return; }
    const prog = (await programa(form.o.ejercicio)) || { temas: [] };
    const o = form.o;
    const et = etiquetas(prog);
    if (!fondo) {
      fondo = document.createElement('div');
      fondo.className = 'cal-form-fondo';
      document.body.appendChild(fondo);
      conectarFormulario(fondo);
    }
    const previa = form.previa;
    fondo.innerHTML = `<form class="cal-form" role="dialog" aria-modal="true" aria-labelledby="cal-form-t" novalidate>
      <h2 id="cal-form-t">Nuevo calendario</h2>
      <p class="cal-form-nota">De prueba: lo puedes crear y usar aquí, pero no se guarda. Con las mismas reglas que en VS Code.</p>
      <label class="cal-campo cal-campo-ancho">Nombre <input name="nombre" value="${esc(o.nombre)}" required></label>
      <div class="cal-form-fila">
        <label class="cal-campo">Temas por semana <input name="temasSemana" type="number" min="1" max="20" value="${esc(o.temasSemana)}"></label>
        <label class="cal-campo">Primer cante <input name="primerCante" type="date" value="${esc(o.primerCante)}" required></label>
        <label class="cal-campo">Día libre <select name="diaLibre">${DIAS.map((d, i) => `<option value="${i}"${Number(o.diaLibre) === i ? ' selected' : ''}>${d}</option>`).join('')}</select></label>
      </div>
      <fieldset class="cal-modo"><legend>Cómo se ordenan los temas</legend>
        <label><input type="radio" name="modo" value="tematico"${o.modo === 'tematico' ? ' checked' : ''}> Temático: juntos los temas relacionados</label>
        <label><input type="radio" name="modo" value="correlativo"${o.modo === 'correlativo' ? ' checked' : ''}> Correlativo: toda la Parte A y después toda la B</label>
        <label><input type="radio" name="modo" value="aleatorio"${o.modo === 'aleatorio' ? ' checked' : ''}> Aleatorio</label>
        <label class="cal-intercalar"><input type="checkbox" name="intercalar"${o.intercalar && o.modo !== 'correlativo' ? ' checked' : ''}${o.modo === 'correlativo' ? ' disabled' : ''}> Intercalar la Parte A y la B en cada semana</label>
      </fieldset>
      <div class="cal-form-fila">
        <label class="cal-campo">Empezar por <select name="inicioTipo">
          <option value="basico"${o.inicioTipo === 'basico' ? ' selected' : ''}>Lo más básico</option>
          <option value="tema"${o.inicioTipo === 'tema' ? ' selected' : ''}>Un tema concreto</option>
          <option value="azar"${o.inicioTipo === 'azar' ? ' selected' : ''}>Un tema al azar</option></select></label>
        <label class="cal-campo cal-campo-ancho">Tema de inicio <select name="inicioTema"${o.inicioTipo === 'tema' ? '' : ' disabled'}>${prog.temas.map((t) => `<option value="${esc(t.codigo)}"${o.inicioTema === t.codigo ? ' selected' : ''}>${esc(sinEj(t.codigo))} ${esc(t.breve || t.corto || '')}</option>`).join('')}</select></label>
      </div>
      ${form.error ? `<p class="cal-aviso">${esc(form.error)}</p>` : ''}
      ${previa ? `<div class="cal-previa"><h3>Vista previa: ${previa.semanas.length} semanas</h3><ol>${previa.semanas.map((s, w) => `<li><span class="cal-previa-cab"><b>Semana ${w + 1}</b> <span>cante el ${esc(corto(s.cante))}</span>${s.bloque ? ` <em>${esc(s.bloque)}</em>` : ''}</span>
          <span class="cal-previa-temas">${s.temas.map((c) => `<span class="cal-chip" style="${base.colores[c] || ''}" title="${esc(c)}. ${esc((et[c] || {}).corto || '')}"><b>${esc(sinEj(c))}</b> ${esc((et[c] || {}).breve || '')}</span>`).join('')}</span></li>`).join('')}</ol></div>`
        : form.calculando ? `<p class="cal-ocupado" role="status">${form.o.modo === 'tematico' && !afinidades.has(form.o.ejercicio) ? 'Calculando la afinidad entre los temas con su contenido de ahora; la primera vez tarda unos segundos…' : 'Calculando…'}</p>` : ''}
      <div class="cal-form-botones">
        <button type="button" class="cal-boton" data-form="cancelar">Cancelar</button>
        <span class="cal-hueco"></span>
        <button type="button" class="cal-boton" data-form="previa"${form.calculando ? ' disabled' : ''}>${previa ? 'Otra variante' : 'Vista previa'}</button>
        <button type="submit" class="cal-boton primario"${form.calculando ? ' disabled' : ''}>Crear calendario</button>
      </div>
    </form>`;
    if (enfocar) { const n = fondo.querySelector('input[name=nombre]'); if (n) n.focus(); }
  }

  /** Lo escrito en el formulario, a form.o */
  function leerFormulario(f) {
    const d = new FormData(f);
    const o = form.o;
    o.nombre = (d.get('nombre') || '').trim() || 'Calendario';
    o.temasSemana = Math.max(1, Math.min(20, Number(d.get('temasSemana')) || 5));
    o.primerCante = d.get('primerCante') || '';
    o.diaLibre = Number(d.get('diaLibre'));
    o.modo = d.get('modo') || 'tematico';
    const ic = f.querySelector('input[name=intercalar]');
    if (ic && !ic.disabled) o.intercalar = ic.checked;
    o.inicioTipo = d.get('inicioTipo') || 'basico';
    if (d.get('inicioTema')) o.inicioTema = d.get('inicioTema');
  }

  /** Las opciones como las espera calendario.js (como leerFormEstado del panel) */
  function opcionesCrear() {
    const o = { ...form.o };
    if (o.modo === 'correlativo') o.intercalar = false;
    o.inicio = { tipo: o.inicioTipo || 'basico', tema: o.inicioTipo === 'tema' ? o.inicioTema : null };
    delete o.inicioTipo;
    delete o.inicioTema;
    return o;
  }

  async function generar() {
    const op = opcionesCrear();
    const prog = await programa(op.ejercicio);
    if (!prog) throw new Error(`falta el programa del ${op.ejercicio}.º ejercicio`);
    const af = op.modo === 'tematico' ? (await afinidad(op.ejercicio)).af : null;
    return base.C.crear(prog.temas.map((t) => t.codigo), op, af, titulosProg(prog), taxonomia(prog));
  }

  async function calcularFormulario(crear) {
    const f = document.querySelector('.cal-form');
    leerFormulario(f);
    if (!/^\d{4}-\d{2}-\d{2}$/.test(form.o.primerCante)) { form.error = 'Falta la fecha del primer cante.'; pintarFormulario(); return; }
    if (!crear && form.previa) form.o.semilla = semillaNueva();   // «Otra variante»: otro sorteo
    form.error = '';
    form.calculando = true;
    if (!crear) form.previa = null;
    pintarFormulario();
    try {
      const cal = await generar();
      if (!form) return;
      if (crear) {
        copias.set(cal.id, cal);
        nuevos.unshift(cal.id);
        form = null;
        pintarFormulario();
        aviso = `Calendario «${cal.nombre}» creado, de prueba.`;
        irA(cal.id);
        return;
      }
      form.previa = { semanas: cal.semanas.map((s) => ({ cante: s.cante, bloque: s.bloque, temas: s.temas })) };
    } catch (e) {
      if (!form) return;
      form.error = `No se ha podido: ${e.message || e}.`;
    }
    form.calculando = false;
    pintarFormulario();
  }

  function conectarFormulario(fondo) {
    fondo.addEventListener('click', (ev) => {
      const b = ev.target.closest('button[data-form]');
      if (ev.target === fondo || (b && b.dataset.form === 'cancelar')) { form = null; pintarFormulario(); return; }
      if (b && b.dataset.form === 'previa') calcularFormulario(false);
    });
    fondo.addEventListener('change', (ev) => {
      if (!form) return;
      leerFormulario(ev.currentTarget.querySelector('.cal-form'));
      if (ev.target.name === 'nombre') return;
      form.previa = null;   // otra configuración: la vista previa ya no vale
      form.o.semilla = semillaNueva();
      pintarFormulario();
    });
    fondo.addEventListener('submit', (ev) => { ev.preventDefault(); calcularFormulario(true); });
    fondo.addEventListener('keydown', (ev) => {
      if (ev.key === 'Escape') { ev.preventDefault(); ev.stopPropagation(); form = null; pintarFormulario(); }
    });
  }

  // ---------------------------------------------------------------- iCloud (main/APP.md §13)
  const NUBE = '<svg viewBox="0 0 20 16" width="17" height="14" aria-hidden="true"><path d="M5.6 13.5h9.2a3.6 3.6 0 0 0 .5-7.2 5 5 0 0 0-9.6-.7 3.9 3.9 0 0 0-.1 7.9z" fill="none" stroke="currentColor" stroke-width="1.4" stroke-linejoin="round"/></svg>';
  const conPuente = () => !!(window.Nativo && window.Nativo.disponible());
  const enlazadoYConPermiso = () => conPuente() && !!recuerdo().enlazado && ICLOUD.permiso === 'concedido';
  const citasPorDia = new Map();   // día → [cita]; cita: {titulo, dia, diaFin, hora, horaFin, todoElDia, calendario, calendarioId, color}
  const rangos = new Map();        // 'desde_hasta' → cuándo se leyó (se vuelve a pedir pasados dos minutos)
  // Ajustes del enlace (recordados en este Mac): publicar el plan (sí por defecto), ver las citas (sí) y calendarios ocultos (ids)
  const publicaPlan = () => recuerdo().publicar !== false;
  const verCitas = () => recuerdo().verCitas !== false;
  const ocultos = () => new Set(recuerdo().ocultos || []);
  /** Las citas de un día que se enseñan: sin las de los calendarios ocultos (las de una app anterior a la 0.3 no dicen su calendario) */
  const citasDe = (d) => {
    if (!enlazadoYConPermiso() || !verCitas()) return [];
    const fuera = ocultos();
    return (citasPorDia.get(d) || []).filter((c) => !c.calendarioId || !fuera.has(c.calendarioId));
  };
  const hayCitas = () => [...citasPorDia.keys()].some((d) => citasDe(d).length);
  const tieneCitas = (d) => citasDe(d).length > 0;

  /** Firma corta de un texto (FNV-1a): para saber si el plan ha cambiado desde la última vez que se publicó */
  function firma(texto) {
    let h = 0x811c9dc5;
    for (let i = 0; i < texto.length; i++) { h ^= texto.charCodeAt(i); h = Math.imul(h, 0x01000193) >>> 0; }
    return h.toString(16);
  }

  function horario(c, d) {
    const fin = c.diaFin || c.dia;
    if (c.todoElDia || (c.dia < d && fin > d)) return 'Todo el día';
    if (c.dia < d) return `hasta las ${c.horaFin}`;
    if (fin > d) return `desde las ${c.hora}`;
    return c.horaFin && c.horaFin !== c.hora ? `${c.hora}–${c.horaFin}` : c.hora;
  }
  const colorCita = (c) => (/^#[0-9a-f]{6}$/i.test(c.color || '') ? ` style="--c:${c.color}"` : '');

  function citasCelda(d) {
    const l = citasDe(d);
    if (!l.length) return '';
    const max = 3;
    return `<span class="cal-citas">${l.slice(0, max).map((c) => {
      const hora = c.todoElDia || c.dia < d ? '' : `<time>${esc(c.hora || '')}</time> `;
      return `<span class="cal-cita"${colorCita(c)} title="${esc(`${horario(c, d)} · ${c.titulo || 'Sin título'}${c.calendario ? ` (${c.calendario})` : ''}`)}"><i></i>${hora}${esc(c.titulo || 'Sin título')}</span>`;
    }).join('')}${l.length > max ? `<span class="cal-cita-mas">${l.length - max} más</span>` : ''}</span>`;
  }

  function citasDia(d) {
    const l = citasDe(d);
    if (!l.length) return '';
    return `<div class="cal-dia-citas"><p class="cal-dia-sub">Tus citas</p><ul>${l.map((c) => `<li${colorCita(c)}><i></i><span class="cal-cita-hora">${esc(horario(c, d))}</span>`
      + `<span class="cal-cita-texto">${esc(c.titulo || 'Sin título')}${c.calendario ? `<small>${esc(c.calendario)}</small>` : ''}</span></li>`).join('')}</ul></div>`;
  }

  /** Citas de los demás calendarios del Mac entre dos días (la rejilla del mes); al llegar, se repinta */
  async function cargarCitas(desde, hasta) {
    if (!enlazadoYConPermiso() || !verCitas() || !base || !base.C) return;
    const clave = `${desde}_${hasta}`;
    const t = rangos.get(clave);
    if ((t && Date.now() - t < 2 * 60 * 1000) || ICLOUD.pidiendo.has(clave)) return;
    ICLOUD.pidiendo.add(clave);
    try {
      const r = await window.Nativo.pedir('citas', { desde, hasta });
      const { C } = base;
      for (let d = desde; d <= hasta; d = C.masDias(d, 1)) citasPorDia.set(d, []);
      for (const c of r.citas || []) {
        if (!c || !/^\d{4}-\d{2}-\d{2}$/.test(c.dia || '')) continue;
        const fin = c.diaFin && c.diaFin >= c.dia ? c.diaFin : c.dia;
        for (let d = c.dia < desde ? desde : c.dia; d <= fin && d <= hasta; d = C.masDias(d, 1)) citasPorDia.get(d).push(c);
      }
      const orden = (c) => (c.todoElDia ? '' : c.hora || '');
      for (const l of citasPorDia.values()) l.sort((a, b) => orden(a).localeCompare(orden(b)) || String(a.titulo).localeCompare(String(b.titulo)));
      rangos.set(clave, Date.now());
      ICLOUD.error = null;
      const dias = st.mes ? rejilla(st.mes) : [];
      if (principal && principal.querySelector('.cal-rejilla') && dias[0] === desde && dias[dias.length - 1] === hasta) pintar();
    } catch (e) {
      ICLOUD.error = `No se han podido leer tus citas: ${e.message || e}`;
      repintarIcloud();
    } finally {
      ICLOUD.pidiendo.delete(clave);
    }
  }

  function hace(iso) {
    const m = Math.round((Date.now() - Date.parse(iso)) / 60000);
    if (!(m >= 0)) return '';
    if (m < 1) return 'hace un momento';
    if (m < 60) return `hace ${m} min`;
    const h = Math.round(m / 60);
    return h < 24 ? `hace ${h} h` : `el ${new Date(iso).toLocaleDateString('es-ES', { day: 'numeric', month: 'long' })}`;
  }

  /** El estado del enlace, a la derecha del resumen (no sale nada fuera de la app, donde no hay envoltura) */
  function pintarIcloud() {
    if (!conPuente()) return '';
    const r = recuerdo();
    if (ICLOUD.aviso === 'confirmar') {
      return `<div class="cal-icloud-panel" role="dialog" aria-label="Enlazar con iCloud">
        <p class="cal-icloud-titulo">${NUBE} Enlazar con iCloud</p>
        <p>Se crea en iCloud un calendario llamado «TCEE» con un evento de día entero por cada día de estudio y por cada cante, desde hoy hasta el final del calendario, y se mantiene al día. Lo verás también en el iPhone.</p>
        <p>Además, aquí verás tus citas de los demás calendarios.</p>
        <p class="cal-icloud-nota">El Mac te pedirá permiso para usar el Calendario. Esta app no cambia ni borra nada de tus otros calendarios.</p>
        <div class="cal-icloud-botones"><button type="button" class="cal-icloud-si" data-icloud="si">Enlazar</button><button type="button" class="cal-icloud-no" data-icloud="no">Ahora no</button></div>
      </div>`;
    }
    if (ICLOUD.aviso === 'desenlazado') {
      return `<p class="cal-icloud-dejado">Ya no se actualiza. El calendario «TCEE» sigue en iCloud: si no lo quieres, bórralo en la app Calendario. <button type="button" class="cal-icloud-enlace" data-icloud="vale">Vale</button></p>`;
    }
    if (!r.enlazado) return `<button type="button" class="cal-icloud-boton" data-icloud="enlazar" ${ICLOUD.ocupado ? 'disabled' : ''}>${NUBE}${ICLOUD.ocupado ? 'Esperando el permiso…' : 'Enlazar con iCloud'}</button>`;
    if (ICLOUD.permiso && ICLOUD.permiso !== 'concedido') {
      return `<button type="button" class="cal-icloud-estado mal" data-icloud="ajustesEnlace" aria-haspopup="dialog" title="Sin permiso para el Calendario del Mac: en Ajustes › Calendario se arregla.">${NUBE}Sin permiso para el Calendario del Mac</button>`;
    }
    const cal = ICLOUD.calendario;
    const det = [`Calendario «TCEE»${cal && cal.fuente ? ` en ${cal.fuente}` : ''}`, !publicaPlan() ? 'el plan no se publica' : r.cuando ? `${r.eventos || 0} días desde hoy, actualizado ${hace(r.cuando)}` : '', ICLOUD.error || ''].filter(Boolean).join('. ');
    let estado = 'En iCloud, al día';
    let clase = '';
    if (ICLOUD.ocupado) estado = 'Actualizando iCloud…';
    else if (ICLOUD.error) { estado = 'iCloud: algo ha fallado'; clase = ' mal'; } else if (!publicaPlan()) estado = verCitas() ? 'iCloud: solo tus citas' : 'iCloud en pausa';
    else if (ICLOUD.pendiente || !r.cuando) { estado = 'iCloud: cambios sin publicar'; clase = ' pendiente'; }
    const ayuda = publicaPlan() ? `Pulsa para actualizar ahora. Si no, se actualiza solo ${frecuencia() === 1 ? 'una vez' : 'dos veces'} al día.` : 'Pulsa para volver a leer tus citas.';
    return `<button type="button" class="cal-icloud-estado${clase}" data-icloud="actualizar" ${ICLOUD.ocupado ? 'disabled' : ''} title="${esc(`${det}. ${ayuda}`)}">${NUBE}${esc(estado)}</button>`;
  }

  /** ¿Está el Calendario a la vista? (sus ajustes se pueden cambiar desde otra sección: entonces no se pinta) */
  const calVisible = () => !!(principal && principal.querySelector('.cal-rejilla') && base && !base.error);

  /** Ajustes › Calendario: el enlace con iCloud. Qué se publica, si se ven las citas y de qué calendarios (al momento; se recuerdan) */
  function pintarAjustes(cont) {
    const { grupo, fila, interruptor, segmentos } = window.Ajustes.piezas;
    const r = recuerdo();
    if (!conPuente()) {
      cont.innerHTML = grupo('Enlace con iCloud', [fila('Solo en la app', 'Fuera de la app no hay acceso al Calendario del Mac.', '')]);
      return;
    }
    if (r.enlazado && ICLOUD.permiso == null && !ICLOUD.pidiendoEstado) asegurarEstado();
    const error = ICLOUD.error ? `<p class="aj-aviso">${esc(ICLOUD.error)}</p>` : '';
    let html;
    if (!r.enlazado) {
      html = grupo('Enlace con iCloud', [fila('Enlazar con iCloud',
        'Se crea en iCloud un calendario «TCEE» con un evento de día entero por cada día de estudio y por cada cante, desde hoy, y se mantiene al día (también en el iPhone). Además, en el Calendario verás tus citas de los demás calendarios.',
        `<button type="button" class="aj-boton primario" data-icloud="si" ${ICLOUD.ocupado ? 'disabled' : ''}>${ICLOUD.ocupado ? 'Esperando el permiso…' : 'Enlazar'}</button>`)],
      'El Mac te pedirá permiso para usar el Calendario. Esta app no cambia ni borra nada de tus otros calendarios.') + error;
    } else if (ICLOUD.permiso && ICLOUD.permiso !== 'concedido') {
      html = grupo('Enlace con iCloud', [
        fila('Sin permiso para el Calendario del Mac', 'Ajustes del Sistema › Privacidad y seguridad › Calendarios › TCEE: acceso total.',
          '<button type="button" class="aj-boton" data-icloud="ajustes">Abrir Ajustes del Sistema</button><button type="button" class="aj-boton" data-icloud="enlazar">Volver a pedirlo</button>'),
        fila('Dejar de enlazar', 'El calendario «TCEE» seguirá en iCloud: si no lo quieres, bórralo en la app Calendario.', '<button type="button" class="aj-boton peligro" data-icloud="desenlazar">Dejar de enlazar</button>'),
      ]) + error;
    } else {
      const cal = ICLOUD.calendario;
      const estado = ICLOUD.ocupado ? 'Actualizando iCloud…' : !publicaPlan() ? 'El plan no se publica.'
        : ICLOUD.pendiente || !r.cuando ? 'Hay cambios sin publicar: saldrán en la próxima actualización (o al pulsar el icono de iCloud del Calendario).'
          : `Al día: ${r.eventos || 0} días desde hoy, actualizado ${hace(r.cuando)}.`;
      const filas = [
        fila(`Calendario «TCEE»${cal && cal.fuente ? ` en ${esc(cal.fuente)}` : ''}`, esc(estado), ''),
        fila('Publicar el plan', `Un evento por día de estudio y por cante, desde hoy.${publicaPlan() ? '' : ' Lo ya publicado sigue en iCloud.'}`,
          interruptor('data-icloud-opcion="publicar"', publicaPlan(), 'Publicar el plan')),
        publicaPlan() ? fila('Actualizar solo', 'Y siempre que pulses el icono de iCloud del Calendario.',
          segmentos('data-icloud-frecuencia', [[1, 'Una vez al día'], [2, 'Dos veces al día']], frecuencia(), 'Actualizar solo')) : '',
        fila('Ver calendarios', 'Tus citas de los calendarios que marques salen en el Calendario.', interruptor('data-icloud-opcion="verCitas"', verCitas(), 'Ver calendarios')),
        verCitas() ? listaCalendarios() : '',
      ];
      html = grupo('Enlace con iCloud', filas) + error;
      html += grupo('', [fila('Dejar de enlazar', 'El calendario «TCEE» seguirá en iCloud: si no lo quieres, bórralo en la app Calendario.',
        '<button type="button" class="aj-boton peligro" data-icloud="desenlazar">Dejar de enlazar</button>')]);
    }
    cont.innerHTML = html;
    cont.addEventListener('click', (ev) => {
      const b = ev.target.closest && ev.target.closest('button[data-icloud]');
      if (b && !b.disabled) { accionIcloud(b.dataset.icloud); return; }
      const f = ev.target.closest && ev.target.closest('[data-icloud-frecuencia]');
      if (f) { recordar({ frecuencia: Number(f.dataset.icloudFrecuencia) === 1 ? 1 : 2 }); repintarIcloud(); automatico(); }
    });
    cont.addEventListener('change', (ev) => {
      if (ev.target.dataset && (ev.target.dataset.icloudCal || ev.target.dataset.icloudOpcion)) cambioIcloud(ev.target);
    });
  }

  /** Bajo «Ver calendarios»: los calendarios del Mac por cuenta, para marcar los que se ven (se aplica al momento) */
  function listaCalendarios() {
    if (ICLOUD.calendarios == null && !ICLOUD.leyendoCals) cargarCalendarios();
    if (!Array.isArray(ICLOUD.calendarios)) {
      const texto = ICLOUD.calendarios && ICLOUD.calendarios.error ? esc(ICLOUD.calendarios.error) : 'Leyendo tus calendarios…';
      return `<div class="aj-fila aj-fila-ancha cal-icloud-lista"><p class="aj-nota">${texto}</p></div>`;
    }
    const fuera = ocultos();
    const porCuenta = new Map();
    for (const c of ICLOUD.calendarios.filter((x) => !x.propio)) { const k = c.fuente || 'En este Mac'; if (!porCuenta.has(k)) porCuenta.set(k, []); porCuenta.get(k).push(c); }
    const vistos = ICLOUD.calendarios.filter((c) => !c.propio && !fuera.has(c.id)).length;
    return `<div class="aj-fila aj-fila-ancha cal-icloud-lista"><div class="cal-icloud-cuentas">${[...porCuenta].map(([cuenta, cs]) => `<fieldset class="cal-icloud-cuenta"><legend>${esc(cuenta)}</legend>
        ${cs.map((c) => `<label class="cal-icloud-cal"><input type="checkbox" data-icloud-cal="${esc(c.id)}" ${fuera.has(c.id) ? '' : 'checked'}>`
          + `<i${/^#[0-9a-f]{6}$/i.test(c.color || '') ? ` style="--c:${c.color}"` : ''}></i>${esc(c.titulo || 'Sin nombre')}</label>`).join('')}</fieldset>`).join('')}</div>
      <p class="cal-icloud-todos"><button type="button" class="aj-boton" data-icloud="todos">Todos</button><button type="button" class="aj-boton" data-icloud="ninguno">Ninguno</button>
        <span class="aj-nota" role="status">${ICLOUD.hechoAjustes ? esc(ICLOUD.hechoAjustes) : `${vistos} de ${ICLOUD.calendarios.filter((c) => !c.propio).length} a la vista. «TCEE» no sale: sus días ya están en la rejilla.`}</span></p></div>`;
  }

  /** El permiso del Calendario, si aún no se sabe (los ajustes se pueden abrir sin haber pasado por el Calendario) */
  async function asegurarEstado() {
    ICLOUD.pidiendoEstado = true;
    try {
      const e = await window.Nativo.pedir('estado');
      ICLOUD.permiso = e.permiso;
      ICLOUD.calendario = e.calendario || ICLOUD.calendario;
    } catch (e) { ICLOUD.error = e.message || String(e); ICLOUD.permiso = ICLOUD.permiso || 'desconocido'; }
    ICLOUD.pidiendoEstado = false;
    window.Ajustes.repintar('calendario');
  }

  /** La lista de calendarios del Mac (la pide una sola vez por sesión, al abrir los ajustes) */
  async function cargarCalendarios() {
    if ((ICLOUD.calendarios && !ICLOUD.calendarios.error) || ICLOUD.leyendoCals) return;
    ICLOUD.leyendoCals = true;
    try {
      const r = await window.Nativo.pedir('calendarios');
      const cs = (r.calendarios || []).slice();
      cs.sort((a, b) => String(a.fuente).localeCompare(String(b.fuente), 'es') || String(a.titulo).localeCompare(String(b.titulo), 'es'));
      ICLOUD.calendarios = cs;
    } catch (e) {
      ICLOUD.calendarios = { error: e.codigo === 'op'
        ? 'Para elegir los calendarios hay que actualizar la app: en VS Code, tarea «Instalar o actualizar la app TCEE».'
        : `No he podido leer tus calendarios: ${e.message || e}` };
    }
    ICLOUD.leyendoCals = false;
    window.Ajustes.repintar('calendario');
  }

  /** El estado del enlace al día: en la cabecera del Calendario (si está a la vista) y en Ajustes › Calendario (si está abierta) */
  function repintarIcloud() {
    const z = principal && principal.querySelector('.cal-icloud');
    if (z) z.innerHTML = pintarIcloud();
    window.Ajustes.repintar('calendario');
  }

  /** Al abrir el Calendario: qué permiso hay, las citas del mes y, si el plan ha cambiado, publicarlo */
  async function iniciarIcloud() {
    if (!conPuente()) return;
    if (!recuerdo().enlazado) { repintarIcloud(); return; }
    try {
      const r = await window.Nativo.pedir('estado');
      ICLOUD.permiso = r.permiso;
      ICLOUD.calendario = r.calendario || null;
    } catch (e) { ICLOUD.error = e.message || String(e); }
    repintarIcloud();
    if (ICLOUD.permiso !== 'concedido') return;
    if (st.mes) { const dias = rejilla(st.mes); cargarCitas(dias[0], dias[dias.length - 1]); }
    if (publicaPlan()) { await automatico(); calcularPendiente(); }
  }

  /** ¿Ha cambiado el plan desde la última vez que se publicó? (para que el icono de iCloud diga si está al día) */
  async function calcularPendiente() {
    if (!conPuente() || !recuerdo().enlazado || !publicaPlan() || ICLOUD.ocupado) return;
    try {
      await asegurarBase();
      if (base.error || !base.cals.length) return;
      const { cal, eventos } = await eventosIcloud();
      const p = firma(JSON.stringify([cal && cal.id, eventos])) !== recuerdo().huella;
      if (p !== !!ICLOUD.pendiente) { ICLOUD.pendiente = p; repintarIcloud(); }
    } catch { /* se queda como estaba */ }
  }

  /** Cada cuánto se actualiza solo: una o dos veces al día (Ajustes › Calendario; dos, si no se ha elegido) */
  const frecuencia = () => (recuerdo().frecuencia === 1 ? 1 : 2);

  /** Actualizar solo, si toca: lo mira al abrir la app, al ver el Calendario y cada media hora */
  async function automatico() {
    if (!conPuente() || !recuerdo().enlazado || !publicaPlan() || ICLOUD.ocupado) return;
    const r = recuerdo();
    if (r.cuando && Date.now() - Date.parse(r.cuando) < (24 / frecuencia()) * 3600 * 1000) return;
    if (ICLOUD.permiso == null) {
      try { const e = await window.Nativo.pedir('estado'); ICLOUD.permiso = e.permiso; ICLOUD.calendario = e.calendario || null; } catch { return; }
    }
    if (ICLOUD.permiso === 'concedido') await sincronizarIcloud(true);
  }

  /** El calendario de vueltas que se publica: el que está en curso (el más reciente si hay varios) o el próximo */
  function calendarioVigente() {
    const h = hoy();
    const { C } = base;
    const fin = (c) => c.semanas[c.semanas.length - 1].cante;
    return base.cals.find((c) => C.inicioSemana(c, 0) <= h && h <= fin(c)) || base.cals.find((c) => h <= fin(c)) || null;
  }

  /** Los eventos del plan desde hoy: uno de día entero por día de estudio y por cante (los días pasados no se tocan) */
  async function eventosIcloud() {
    const { C } = base;
    const h = hoy();
    const cal = calendarioVigente();
    const masTarde = (a, b) => (a > b ? a : b);
    if (!cal) return { cal: null, eventos: [], desde: h, hasta: C.masDias(h, 400) };
    const w0 = cal.semanas.findIndex((s) => h <= s.cante);
    const ultimo = cal.semanas[cal.semanas.length - 1].cante;
    const semanas = w0 < 0 ? [] : cal.semanas.slice(w0);
    await asegurarMinutos([...new Set(semanas.flatMap((s) => s.temas))]);
    const prog = (await programa(cal.ejercicio)) || { temas: [] };
    const nombre = Object.fromEntries(prog.temas.map((t) => [t.codigo, t.corto || t.titulo || '']));
    const V = vista(cal);
    const eventos = [];
    for (let d = h; d <= ultimo; d = C.masDias(d, 1)) {
      const info = V.dias[d];
      if (!info) continue;
      const s = V.semanas[info.semana];
      const pie = `\n\nCalendario «${cal.nombre}», semana ${s.n} de ${V.semanas.length}${s.bloque ? ` (${s.bloque})` : ''}.\nLo pone al día la app TCEE: lo que se cambie aquí se pierde al actualizarse.`;
      if (info.tipo === 'estudio' && info.temas.length) {
        const pct = (t) => Math.round(t.fraccion * 100);
        eventos.push({
          dia: d,
          titulo: `Estudio: ${info.temas.map((t) => `${sinEj(t.codigo)}${t.parte !== 'entero' ? ` (${pct(t)} %)` : ''}`).join(' · ')}`,
          notas: info.temas.map((t) => `${t.codigo}. ${nombre[t.codigo] || ''}${t.parte !== 'entero' ? ` (${PARTE[t.parte]}: ${pct(t)} % del tema)` : ''}`).join('\n') + pie,
        });
      } else if (info.tipo === 'cante') {
        eventos.push({
          dia: d,
          titulo: `Cante, semana ${s.n}: ${s.temas.map(sinEj).join(' · ')}`,
          notas: s.temas.map((c) => `${c}. ${nombre[c] || ''}`).join('\n') + pie,
        });
      }
    }
    return { cal, eventos, desde: h, hasta: masTarde(ultimo, C.masDias(h, 400)) };
  }

  /** Publica el plan en el calendario «TCEE» de iCloud si ha cambiado (o siempre, con forzar). La envoltura solo cambia lo distinto */
  async function sincronizarIcloud(forzar) {
    if (!conPuente() || !recuerdo().enlazado || !publicaPlan() || ICLOUD.ocupado) return;
    ICLOUD.ocupado = true;
    ICLOUD.error = null;
    repintarIcloud();
    try {
      await asegurarBase();
      if (base.error) throw new Error(base.error);
      if (!base.cals.length) throw new Error('No hay ningún calendario de vueltas');
      const { cal, eventos, desde, hasta } = await eventosIcloud();
      const huella = firma(JSON.stringify([cal && cal.id, eventos]));
      const antes = recuerdo();
      const reciente = antes.cuando && Date.now() - Date.parse(antes.cuando) < 12 * 3600 * 1000;
      if (forzar || antes.huella !== huella || !reciente) {
        const r = await window.Nativo.pedir('publicar', { nombre: 'TCEE', desde, hasta, eventos }, 120000);
        ICLOUD.calendario = r.calendario || ICLOUD.calendario;
        recordar({ huella, cuando: new Date().toISOString(), eventos: eventos.length });
      }
      ICLOUD.pendiente = false;
    } catch (e) {
      ICLOUD.error = e.message || String(e);
      if (e.codigo === 'permiso') ICLOUD.permiso = 'denegado';
    } finally {
      ICLOUD.ocupado = false;
      repintarIcloud();
    }
  }

  async function enlazar() {
    ICLOUD.aviso = null;
    ICLOUD.error = null;
    ICLOUD.ocupado = true;
    repintarIcloud();
    try {
      const r = await window.Nativo.pedir('permiso', {}, 10 * 60 * 1000);
      ICLOUD.permiso = r.permiso;
      ICLOUD.calendario = r.calendario || ICLOUD.calendario;
      recordar({ enlazado: true, huella: null });
    } catch (e) { ICLOUD.error = e.message || String(e); }
    ICLOUD.ocupado = false;
    repintarIcloud();
    if (ICLOUD.permiso === 'concedido') {
      await sincronizarIcloud(true);
      if (st.mes) { const dias = rejilla(st.mes); rangos.clear(); cargarCitas(dias[0], dias[dias.length - 1]); }
    }
  }

  function desenlazar() {
    recordar({ enlazado: false, huella: null, cuando: null, publicar: true, verCitas: true });
    citasPorDia.clear();
    rangos.clear();
    ICLOUD.error = null;
    ICLOUD.aviso = 'desenlazado';
    if (calVisible()) pintar();
    window.Ajustes.repintar('calendario');
  }

  function accionIcloud(a) {
    if (a === 'enlazar') { ICLOUD.aviso = 'confirmar'; repintarIcloud(); const b = principal.querySelector('.cal-icloud-si'); if (b) b.focus(); }
    else if (a === 'si') enlazar();
    else if (a === 'no' || a === 'vale') { ICLOUD.aviso = null; repintarIcloud(); }
    else if (a === 'actualizar') { rangos.clear(); if (publicaPlan()) sincronizarIcloud(true); if (st.mes && verCitas()) { const dias = rejilla(st.mes); cargarCitas(dias[0], dias[dias.length - 1]); } }
    else if (a === 'desenlazar') desenlazar();
    else if (a === 'ajustes') window.Nativo.pedir('ajustes').catch(() => {});
    else if (a === 'ajustesEnlace') window.Ajustes.abrir('calendario');
    else if (a === 'todos' || a === 'ninguno') {
      const ids = (Array.isArray(ICLOUD.calendarios) ? ICLOUD.calendarios : []).filter((c) => !c.propio).map((c) => c.id);
      recordar({ ocultos: a === 'todos' ? [] : ids });
      ICLOUD.hechoAjustes = a === 'todos' ? 'Se ven las citas de todos tus calendarios.' : 'No se ve ninguna cita: marca los calendarios que quieras ver.';
      if (calVisible()) pintar();
      window.Ajustes.repintar('calendario');
    }
  }

  /** Casillas de los ajustes del enlace: se aplican al momento (Ajustes, al repintar, devuelve el foco a la misma casilla) */
  function cambioIcloud(input) {
    const repintar = () => { if (calVisible()) pintar(); window.Ajustes.repintar('calendario'); };
    if (input.dataset.icloudCal) {
      const fuera = ocultos();
      if (input.checked) fuera.delete(input.dataset.icloudCal); else fuera.add(input.dataset.icloudCal);
      recordar({ ocultos: [...fuera] });
      // la ventana de Ajustes tapa el Calendario: que se vea aquí que se ha aplicado
      const c = (Array.isArray(ICLOUD.calendarios) ? ICLOUD.calendarios : []).find((x) => x.id === input.dataset.icloudCal);
      ICLOUD.hechoAjustes = `${input.checked ? 'Ya se ven' : 'Ya no se ven'} en el Calendario las citas de «${c ? c.titulo : 'ese calendario'}».`;
      repintar();
      return;
    }
    const o = input.dataset.icloudOpcion;
    if (o === 'publicar') {
      recordar({ publicar: input.checked, huella: null });
      if (input.checked) sincronizarIcloud(true);
      repintar();
    } else if (o === 'verCitas') {
      recordar({ verCitas: input.checked });
      ICLOUD.hechoAjustes = '';
      if (input.checked) { rangos.clear(); cargarCalendarios(); if (st.mes) { const dias = rejilla(st.mes); cargarCitas(dias[0], dias[dias.length - 1]); } }
      repintar();
    }
  }

  /** Al abrir la app (app.js): si toca, se actualiza en segundo plano; después se mira cada media hora (con la app a la vista) */
  let vigilando = false;
  function alArrancar() {
    if (!conPuente()) return;
    automatico();
    if (vigilando) return;
    vigilando = true;
    setInterval(() => { if (!document.hidden) automatico(); }, 30 * 60 * 1000);
  }

  function escribirDireccion() {
    const h = `#calendario?mes=${st.mes}${st.dia ? `&dia=${st.dia}` : ''}${lista().length > 1 ? `&cal=${encodeURIComponent(st.cal)}` : ''}`;
    if (location.hash !== h) history.replaceState(null, '', h);
  }

  // ---------------------------------------------------------------- eventos
  function conectar() {
    principal.addEventListener('click', (ev) => {
      if (!base || base.error || !principal.querySelector('.calendario')) return;
      const t = ev.target;
      const b = t.closest('button');
      if (b && b.disabled) return;
      if (b && b.dataset.cal) { accionCal(b.dataset.cal); return; }
      if (!principal.querySelector('.cal-rejilla')) return;
      if (b && b.dataset.icloud) { accionIcloud(b.dataset.icloud); return; }
      if (b && b.dataset.calLibrar) { cambiar({ tipo: 'librar', dia: st.dia, accion: b.dataset.calLibrar }); return; }
      if (b && 'calEstudiar' in b.dataset) { cambiar({ tipo: 'estudiar', dia: st.dia }); return; }
      if (b && b.dataset.calCante != null) { cambiar({ tipo: 'cante', semana: Number(b.dataset.calCante), dia: st.dia }); return; }
      if (b && b.dataset.calOrden) { cambiar({ tipo: 'orden', semana: st.semana, codigo: b.dataset.calOrden, dir: Number(b.dataset.dir) }); return; }
      if (b && b.dataset.calPasar) { pasar = { semana: st.semana, codigo: b.dataset.calPasar }; traer = null; pintar(); return; }
      if (b && b.dataset.calPasarModo != null) {
        const p = pasar;
        pasar = null;
        if (p && b.dataset.calPasarModo) cambiar({ tipo: 'pasar', semana: p.semana, codigo: p.codigo, modo: b.dataset.calPasarModo }); else pintar();
        return;
      }
      if (b && 'calTraer' in b.dataset) { sugerirTraer(st.semana); return; }
      if (b && b.dataset.calTraerTema) { const w = traer.semana; traer = null; cambiar({ tipo: 'traer', semana: w, codigo: b.dataset.calTraerTema }); return; }
      if (b && 'calTraerNo' in b.dataset) { traer = null; pintar(); return; }
      if (b && b.dataset.calAmpliar) { cambiar({ tipo: 'ampliar', modo: b.dataset.calAmpliar }); return; }
      if (b && b.dataset.mes) { st.mes = sumarMes(st.mes, Number(b.dataset.mes)); pintar(); return; }
      if (b && 'hoy' in b.dataset) { const h = hoy(); st.mes = h.slice(0, 7); st.dia = h; st.semana = null; pintar(); return; }
      if (b && b.dataset.semana != null && !b.disabled) {
        st.semana = Number(b.dataset.semana);
        const cal = calActivo();
        st.mes = base.C.inicioSemana(cal, st.semana).slice(0, 7);
        st.dia = null;
        pintar();
        return;
      }
      const dia = t.closest('.cal-dia');
      if (dia && dia.hasAttribute('tabindex')) { elegirDia(dia.dataset.dia); }
    });
    principal.addEventListener('keydown', (ev) => {
      const dia = ev.target.closest && ev.target.closest('.cal-dia');
      if (dia && (ev.key === 'Enter' || ev.key === ' ')) { ev.preventDefault(); elegirDia(dia.dataset.dia); }
    });
    principal.addEventListener('change', (ev) => {
      if (ev.target.dataset && (ev.target.dataset.icloudCal || ev.target.dataset.icloudOpcion)) { cambioIcloud(ev.target); return; }
      if ('calTraerOtro' in ev.target.dataset) {
        if (ev.target.value && traer) { const w = traer.semana; traer = null; cambiar({ tipo: 'traer', semana: w, codigo: ev.target.value }); }
        return;
      }
      if (!ev.target.classList.contains('cal-elegir')) return;
      irA(ev.target.value);
    });
  }

  function elegirDia(d) {
    st.dia = st.dia === d ? null : d;   // pulsar otra vez el mismo día lo deja de elegir
    st.semana = null;
    if (st.dia) {
      const cal = calActivo();
      st.semana = cal.semanas.findIndex((s, w) => d >= base.C.inicioSemana(cal, w) && d <= s.cante);
      if (st.semana < 0) st.semana = null;
    }
    pintar().then(() => {
      const el = principal.querySelector(`.cal-dia[data-dia="${d}"]`);
      if (el) el.focus({ preventScroll: true });
    });
  }

  /** Teclas de la pantalla (las llama app.js): ← → cambian de mes, Esc deja de elegir el día */
  function tecla(ev) {
    if (!principal || !principal.querySelector('.cal-rejilla') || form) return false;
    const enCampo = /^(INPUT|SELECT|TEXTAREA)$/.test((document.activeElement || {}).tagName || '');
    if (!enCampo && !ev.metaKey && !ev.altKey && (ev.key === 'ArrowLeft' || ev.key === 'ArrowRight') && !(ev.target.closest && ev.target.closest('.cal-dia'))) {
      st.mes = sumarMes(st.mes, ev.key === 'ArrowLeft' ? -1 : 1);
      pintar();
      return true;
    }
    if (ev.key === 'Escape' && ICLOUD.aviso) { ICLOUD.aviso = null; repintarIcloud(); return true; }
    if (ev.key === 'Escape' && st.dia) { st.dia = null; pintar(); return true; }
    return false;
  }

  // el formulario de un calendario nuevo va encima de todo: se cierra si se cambia de sección
  window.addEventListener('hashchange', () => { if (form && !location.hash.startsWith('#calendario')) { form = null; pintarFormulario(); } });

  window.Ajustes.registrar('calendario', { titulo: 'Calendario', orden: 2, pintar: pintarAjustes });

  return { mostrar, tecla, alArrancar };
})();
