// Pantalla Calendario (main/APP.md §11): el calendario de vueltas del Panel Oposición, de momento solo para verlo.
// Usa tal cual la lógica del panel (main/extension/calendario.js para el reparto de los días y progreso.js para el tiempo que le
// falta a cada tema, que pesa en el reparto: main/CALENDARIO.md §6) y los mismos datos (progreso/calendarios, progreso/equipos,
// progreso/test y test/preguntas.json), así que cada día enseña los mismos temas que en VS Code. Crear un calendario, librar días
// o mover el cante sigue en VS Code hasta que la app pueda guardar. Estado en la dirección: #calendario?mes=2026-12&dia=2026-12-07
'use strict';
window.PantallaCalendario = (() => {
  const { esc } = window.LatexHTML;
  const PARTE = { entero: '', empieza: 'empieza', sigue: 'continúa', termina: 'termina' };
  const ESTADO = { trabajada: 'Semana trabajada', 'en curso': 'Semana en curso', 'por venir': 'Por venir' };

  let principal = null;
  let base = null;          // {C, G, cals, comb, test, temario, colores} o {error}
  let cargando = null;
  const minutos = new Map();   // código → minutos que faltan (null: sin carpeta en el temario)
  const programas = new Map();
  let st = { cal: null, mes: null, semana: null, dia: null };

  // ---------------------------------------------------------------- fechas (como las guarda el panel: AAAA-MM-DD, hora local)
  const aFecha = (s) => { const [a, m, d] = s.split('-').map(Number); return new Date(a, m - 1, d); };
  const aIso = (d) => `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')}`;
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

  async function programa(ejercicio) {
    if (!programas.has(ejercicio)) programas.set(ejercicio, window.Datos.json(`main/config/programa_${ejercicio}.json`));
    return programas.get(ejercicio);
  }

  /** Minutos que le faltan a cada tema (pendientes del texto + tu ritmo + errores de test), como en el panel */
  async function asegurarMinutos(codigos) {
    const faltan = codigos.filter((c) => !minutos.has(c));
    await Promise.all(faltan.map(async (c) => {
      const t = await window.Datos.tema(c);
      if (!t) { minutos.set(c, null); return; }
      const p = base.G.pendientes(t.texto, t.estado);
      minutos.set(c, base.G.estimar(p, base.comb.temas[c], base.comb.ritmo, base.test[c]).minutos);
    }));
  }

  /** Días con su tipo y sus temas, y el estado de cada semana (como calendarioPanel.js, vista) */
  function vista(cal) {
    const { C } = base;
    const pesos = {};
    for (const [c, m] of minutos) if (m != null) pesos[c] = m || 0;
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
    cargando = cargando || cargarBase().catch((e) => ({ error: `No he podido leer los calendarios: ${e.message || e}` }));
    base = await cargando;
    if (base.error) { cargando = null; principal.querySelector('.cargando').outerHTML = `<p class="aviso">${esc(base.error)}</p>`; return; }
    if (!base.cals.length) {
      principal.querySelector('.cargando').outerHTML = '<p class="vacio">Aún no tienes ningún calendario. Créalo en VS Code (Panel Oposición › Calendario › Nuevo calendario) y aparecerá aquí.</p>';
      return;
    }
    const cal = base.cals.find((c) => c.id === params.get('cal')) || base.cals[0];
    const primero = base.C.inicioSemana(cal, 0);
    const ultimo = cal.semanas[cal.semanas.length - 1].cante;
    const h = hoy();
    st = {
      cal: cal.id,
      mes: /^\d{4}-\d{2}$/.test(params.get('mes') || '') ? params.get('mes') : (h >= primero && h <= ultimo ? h : primero).slice(0, 7),
      dia: /^\d{4}-\d{2}-\d{2}$/.test(params.get('dia') || '') ? params.get('dia') : null,
      semana: null,
    };
    await pintar();
  }

  const calActivo = () => base.cals.find((c) => c.id === st.cal) || base.cals[0];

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
    const sel = base.cals.length > 1
      ? `<select class="cal-elegir" aria-label="Calendario">${base.cals.map((c) => `<option value="${esc(c.id)}"${c.id === cal.id ? ' selected' : ''}>${esc(c.nombre)}</option>`).join('')}</select>`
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
      <p class="cal-resumen">${sel}${enCurso ? ` Semana ${enCurso.n} de ${V.semanas.length}: cante el ${esc(largo(enCurso.cante))}.` : ` ${V.semanas.length} semanas, del ${esc(largo(V.semanas[0].inicio))} al ${esc(largo(V.semanas[V.semanas.length - 1].cante))}.`}</p>
      <div class="cal-cuerpo">
        <div class="cal-mes">
          <div class="cal-rejilla" role="grid" aria-label="${esc(mesTitulo(st.mes))}">
            ${['Lunes', 'Martes', 'Miércoles', 'Jueves', 'Viernes', 'Sábado', 'Domingo'].map((d) => `<div class="cal-cab" role="columnheader"><abbr title="${d}">${d.slice(0, 3)}</abbr></div>`).join('')}
            ${dias.map((d) => celda(V, d)).join('')}
          </div>
          <p class="cal-leyenda">Cada día, los temas que tocan; el porcentaje es la parte del tema que toca ese día. Las semanas trabajadas (su cante ya pasó) salen atenuadas.</p>
        </div>
        <aside class="cal-lado">${s ? detalleSemana(V, st.semana) : ''}${detalleDia(V)}</aside>
      </div>
    </section>`;
    escribirDireccion();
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
        return `<span class="cal-chip" style="${base.colores[t.codigo] || ''}" title="${esc(`${t.codigo}. ${e.corto}${pct ? ` (${PARTE[t.parte]}: ${pct} del tema)` : ''}`)}">`
          + `<span class="cal-chip-cab"><b>${esc(sinEj(t.codigo))}</b>${pct ? `<small>${pct}</small>` : ''}</span><span class="cal-breve">${esc(e.breve)}</span></span>`;
      }).join('');
    } else if (info && info.tipo === 'libre') dentro = '<span class="cal-etq">Libre</span>';
    else if (info && info.tipo === 'librado') dentro = '<span class="cal-etq">Librado</span>';
    const primeraSem = info && s.inicio === d;
    const etiqueta = aFecha(d).toLocaleDateString('es-ES', { weekday: 'long', day: 'numeric', month: 'long' });
    return `<div class="${cls}" role="gridcell" data-dia="${d}"${info ? ' tabindex="0"' : ''} aria-label="${esc(etiqueta)}"${d === st.dia ? ' aria-selected="true"' : ''}>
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
      <ol class="cal-temas">${s.orden.map((c) => {
    const e = V.et[c] || { corto: c, titulo: c };
    return `<li style="${base.colores[c] || ''}"><span class="cal-cod">${esc(sinEj(c))}</span>
          <span class="cal-tema"><a href="#editor?tema=${esc(c)}" class="cal-abrir" title="${esc(e.titulo)}: abrir en el editor">${esc(e.corto)}</a><small>${esc(tiempo(c))}</small></span></li>`;
  }).join('')}</ol>
    </section>`;
  }

  function detalleDia(V) {
    const d = st.dia;
    const info = d && V.dias[d];
    if (!info) return '<p class="cal-pista">Pulsa un día para ver qué toca. Librarlo, estudiar en el día libre o mover el cante, de momento, en VS Code.</p>';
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
    const acciones = info.tipo === 'estudio' ? ['Librar este día', `Cantar aquí la semana ${s.n}`] : info.tipo === 'cante' ? [] : ['Estudiar este día', `Cantar aquí la semana ${s.n}`];
    return `<section class="cal-dia-detalle">
      <h3 class="cal-dia-titulo">${esc(largo(d).replace(/^./, (x) => x.toUpperCase()))}</h3>
      ${cuerpo}
      ${acciones.length ? `<div class="cal-acciones">${acciones.map((a) => `<button type="button" class="cal-accion" aria-disabled="true">${esc(a)}</button>`).join('')}</div>
      <p class="cal-nota" aria-live="polite"></p>` : ''}
    </section>`;
  }

  function escribirDireccion() {
    const h = `#calendario?mes=${st.mes}${st.dia ? `&dia=${st.dia}` : ''}${base.cals.length > 1 ? `&cal=${encodeURIComponent(st.cal)}` : ''}`;
    if (location.hash !== h) history.replaceState(null, '', h);
  }

  // ---------------------------------------------------------------- eventos
  function conectar() {
    principal.addEventListener('click', (ev) => {
      if (!base || base.error || !principal.querySelector('.cal-rejilla')) return;
      const t = ev.target;
      const b = t.closest('button');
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
      if (b && b.classList.contains('cal-accion')) {
        const nota = b.closest('.cal-dia-detalle').querySelector('.cal-nota');
        nota.textContent = 'Llegará cuando la app pueda guardar. De momento, en el Panel Oposición de VS Code.';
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
      if (!ev.target.classList.contains('cal-elegir')) return;
      st.cal = ev.target.value;
      st.semana = null;
      st.dia = null;
      pintar();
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
    if (!principal || !principal.querySelector('.cal-rejilla')) return false;
    const enCampo = /^(INPUT|SELECT|TEXTAREA)$/.test((document.activeElement || {}).tagName || '');
    if (!enCampo && !ev.metaKey && !ev.altKey && (ev.key === 'ArrowLeft' || ev.key === 'ArrowRight') && !(ev.target.closest && ev.target.closest('.cal-dia'))) {
      st.mes = sumarMes(st.mes, ev.key === 'ArrowLeft' ? -1 : 1);
      pintar();
      return true;
    }
    if (ev.key === 'Escape' && st.dia) { st.dia = null; pintar(); return true; }
    return false;
  }

  return { mostrar, tecla };
})();
