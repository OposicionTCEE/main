// Pantalla Test (main/APP.md §18; reglas: main/TEST.md): practicar el test del primer ejercicio con el banco de preguntas de
// exámenes oficiales (repositorio test: test/preguntas.json e img/). Lo mismo que la pestaña Test del panel: una prueba por tema o
// bloque, simulacro (un examen en su orden o uno mezclado, con tiempo), repaso de falladas o aleatoria; corrección al momento o al
// final; tu progreso por bloque y las últimas pruebas (de todos los Mac: progreso/test/*.json); la prueba, con el enunciado y sus
// fórmulas, el mapa de preguntas, el reloj y el teclado (A–D o 1–4, Intro, ← →); y el resultado, con la nota, el desglose por
// bloque y la revisión de cada pregunta (con el informe de cobertura, main/analisis/cobertura.json, si lo hay).
// DE PRUEBA: la app solo lee. Lo respondido aquí no se guarda en tu historial (eso sigue en VS Code); la prueba en marcha sí se
// recuerda en este Mac, para que ⌘R no la corte, y las terminadas se ven en «Últimas pruebas» hasta cerrar la app.
'use strict';
window.PantallaTest = (() => {
  const { esc } = window.LatexHTML;
  const guardado = () => (window.App && window.App.guardado) || { leer: (k, d) => d, poner() {} };
  const MODOS = [['tema', 'Por tema o bloque'], ['simulacro', 'Simulacro'], ['falladas', 'Repaso de falladas'], ['aleatorio', 'Aleatoria']];
  const COB = {
    cubierta: ['Cubierta en el tema', 'ok'],
    desapercibida: ['Está en el tema, pero pasa desapercibida', 'medio'],
    falta: ['Falta en el tema', 'ko'],
    contradice: ['El tema la contradice: posible error', 'ko'],
  };

  let principal = null;
  let B = null;            // el banco: {preguntas, examenes, puntuacion} (o {vacio: true})
  let H = [];              // sesiones de todos los Mac (progreso/test/*.json), de la más antigua a la más reciente
  let C = {};              // informes de cobertura: id → {tema, estado, epigrafe, linea, explicacion, propuesta}
  let bloquesCfg = [];     // config/bloques.json, 3.er ejercicio
  let titulos = {};        // código → título corto (del temario, cuando llega)
  let cargado = null;      // promesa de la carga
  const prueba = [];       // sesiones terminadas aquí (de prueba: no van al fichero)
  const quitadas = new Set();   // sesiones quitadas de la lista (de prueba: el fichero no cambia)
  const abiertas = new Set();   // bloques desplegados en «Por tema» y preguntas desplegadas en la revisión
  let confirmar = false;   // la barra «¿Terminar y corregir?»
  let tic = null;
  let aviso = '';

  // ---------------------------------------------------------------- preferencias y prueba en marcha (este Mac)
  // Se leen al mostrar la pantalla la primera vez: al cargar este fichero, App.guardado (app.js) aún no existe
  const P = { modo: 'tema', sel: [], nuevas: false, n: '', examen: '', nsim: 50, min: '', nf: '', na: 20, corr: 'momento', filtro: 'todas' };
  const recordar = () => guardado().poner('test', P);
  let run = null;
  let leidos = false;
  const guardarRun = () => guardado().poner('testRun', run);

  // ---------------------------------------------------------------- formato
  const num = (x, d = 2) => Number(x).toLocaleString('es-ES', { minimumFractionDigits: d, maximumFractionDigits: d });
  const reloj = (seg) => {
    seg = Math.max(0, Math.round(seg));
    const h = Math.floor(seg / 3600);
    const m = Math.floor(seg / 60) % 60;
    const s = seg % 60;
    return `${h ? `${h}:` : ''}${String(m).padStart(h ? 2 : 1, '0')}:${String(s).padStart(2, '0')}`;
  };
  const porCodigo = (a, b) => a.localeCompare(b, 'es', { numeric: true });
  const barajar = (l) => { const a = [...l]; for (let i = a.length - 1; i > 0; i--) { const j = Math.floor(Math.random() * (i + 1)); [a[i], a[j]] = [a[j], a[i]]; } return a; };
  const fecha = (iso) => new Date(iso).toLocaleDateString('es-ES', { day: 'numeric', month: 'short' });
  const examenCorto = (n) => (n || '').replace('Examen oficial de ', '');

  /** Texto con fórmulas \( … \), \[ … \] o $$ … $$ dibujadas con KaTeX (lo demás, escapado), como el panel; y, a diferencia del
   *  panel, también $ … $ cuando dentro hay algo de fórmula (\, ^, _ o {): así no se confunde con el símbolo del dólar */
  function tx(s) {
    const rx = /\\\(([\s\S]+?)\\\)|\\\[([\s\S]+?)\\\]|\$\$([\s\S]+?)\$\$|\$([^$\n]*?[\\^_{][^$\n]*?)\$/g;
    let out = '';
    let ult = 0;
    let m;
    while ((m = rx.exec(s || ''))) {
      out += esc(s.slice(ult, m.index));
      const f = m[1] || m[2] || m[3] || m[4];
      try { out += window.katex ? window.katex.renderToString(f, { displayMode: !!(m[2] || m[3]), throwOnError: false, strict: 'ignore', output: 'html' }) : esc(m[0]); } catch { out += esc(m[0]); }
      ult = rx.lastIndex;
    }
    return out + esc((s || '').slice(ult));
  }
  /** Sin marcas de fórmula, para los resúmenes de una línea */
  const plano = (s) => (s || '').replace(/\\[()[\]]/g, '').replace(/\\(frac|cdot|text|mathrm)\b/g, ' ').replace(/\\([a-zA-Z]+)/g, '$1').replace(/[{}^_$]/g, '').replace(/\s+/g, ' ');

  // ---------------------------------------------------------------- datos
  function cargarKatex() {
    if (window.katex) return Promise.resolve(true);
    return new Promise((listo) => {
      if (!document.querySelector('link[href$="katex.min.css"]')) {
        const css = document.createElement('link');
        css.rel = 'stylesheet';
        css.href = '/datos/main/extension/media/katex/katex.min.css';
        document.head.appendChild(css);
      }
      const s = document.createElement('script');
      s.src = '/datos/main/extension/media/katex/katex.min.js';
      s.onload = () => listo(true);
      s.onerror = () => listo(false);
      document.head.appendChild(s);
    });
  }

  async function leerHistorial() {
    const ficheros = (await window.Datos.lista('progreso/test')).filter((e) => !e.carpeta && e.nombre.endsWith('.json'));
    const todas = [];
    await Promise.all(ficheros.map(async (f) => {
      const j = await window.Datos.json(`progreso/test/${f.nombre}`);
      for (const s of (j && j.sesiones) || []) todas.push(s);
    }));
    return todas.sort((a, b) => (a.fecha || '').localeCompare(b.fecha || ''));
  }

  function cargar() {
    if (!cargado) {
      cargado = (async () => {
        const [banco, hist, cob, cfg] = await Promise.all([
          window.Datos.json('test/preguntas.json'),
          leerHistorial(),
          window.Datos.texto('main/analisis/cobertura.json', { opcional: true }).then((t) => { try { return t ? JSON.parse(t) : null; } catch { return null; } }),
          window.Datos.json('main/config/bloques.json'),
          cargarKatex(),
        ]);
        B = banco && Array.isArray(banco.preguntas) ? banco : { vacio: true };
        H = hist;
        C = (cob && cob.preguntas) || {};
        bloquesCfg = (((cfg || {}).ejercicios || {})['3'] || {}).bloques || [];
        if (!B.vacio) B.porId = Object.fromEntries(B.preguntas.map((q) => [q.id, q]));
        // los títulos de los temas (para elegir temas sueltos) llegan después: los lee el temario, compartido con Temas
        window.Datos.temario().then((t) => {
          if (!t) return;
          titulos = Object.fromEntries(t.temas.map((x) => [x.codigo, x.titulo]));
          if (principal && principal.querySelector('.ts-inicio')) pintar();
        });
      })().catch((err) => { console.error(err); cargado = null; B = { vacio: true }; });
    }
    return cargado;
  }

  // ---------------------------------------------------------------- reglas (TEST.md)
  const bloqueDe = (tema) => bloquesCfg.find((b) => b.temas.includes(tema));
  const acierta = (q, r) => !!r && r.length > 0 && r.length === q.correctas.length && r.every((x) => q.correctas.includes(x));
  const sesiones = () => [...H, ...prueba].filter((s) => !quitadas.has(s.id)).sort((a, b) => (a.fecha || '').localeCompare(b.fecha || ''));
  /** Última respuesta a cada pregunta, de todas las sesiones de todos los Mac (y las de prueba de aquí): id → {ok, fecha} */
  function ultimas() {
    const u = {};
    for (const s of sesiones()) for (const r of s.respuestas || []) u[r.id] = { ok: r.ok, fecha: s.fecha };
    return u;
  }
  const falladas = (u) => B.preguntas.filter((q) => u[q.id] && u[q.id].ok !== true);
  const puntuar = (aciertos, errores) => { const p = B.puntuacion || { acierto: 1, error: -1 / 3 }; return aciertos * p.acierto + errores * p.error; };
  const multiple = (q) => q.tipo === 'multi' || q.correctas.length > 1;
  const minutosSimulacro = (n) => (P.min !== '' && P.min != null ? Number(P.min) : Math.round(n * 1.2));

  /** Las preguntas que saldrían con lo elegido (sin barajar) y el título de la prueba */
  function eleccion() {
    const u = ultimas();
    if (P.modo === 'tema') {
      const sel = new Set(P.sel);
      let qs = B.preguntas.filter((q) => sel.has(q.tema) && (!P.nuevas || !u[q.id]));
      const n = Number(P.n);
      const enteros = bloquesCfg.filter((b) => b.temas.some((t) => sel.has(t)) && b.temas.filter((t) => B.preguntas.some((q) => q.tema === t)).every((t) => sel.has(t)));
      const titulo = enteros.length && enteros.length <= 2 ? enteros.map((b) => b.nombre).join(' y ')
        : sel.size <= 3 ? [...sel].sort(porCodigo).join(', ') : `${sel.size} temas`;
      return { qs, max: n > 0 ? Math.min(n, qs.length) : qs.length, titulo, barajar: true };
    }
    if (P.modo === 'simulacro') {
      if (P.examen) {
        const qs = B.preguntas.filter((q) => q.examen === P.examen).sort((a, b) => (a.numero || 0) - (b.numero || 0));
        return { qs, max: qs.length, titulo: `Simulacro: ${examenCorto(P.examen)}`, barajar: false };
      }
      return { qs: B.preguntas, max: Math.min(Number(P.nsim) || 50, B.preguntas.length), titulo: 'Simulacro mezclado', barajar: true };
    }
    if (P.modo === 'falladas') {
      const qs = falladas(u);
      return { qs, max: Number(P.nf) > 0 ? Math.min(Number(P.nf), qs.length) : qs.length, titulo: 'Repaso de falladas', barajar: true };
    }
    return { qs: B.preguntas, max: Math.min(Number(P.na) || 20, B.preguntas.length), titulo: 'Aleatoria', barajar: true };
  }

  function empezar() {
    const e = eleccion();
    if (!e.max) return;
    const qs = (e.barajar ? barajar(e.qs) : e.qs).slice(0, e.max);
    const simulacro = P.modo === 'simulacro';
    run = {
      id: `t${Date.now().toString(36)}`, modo: P.modo, titulo: e.titulo, inicio: Date.now(),
      limite: simulacro ? Math.max(0, minutosSimulacro(qs.length)) * 60 : 0, correccion: simulacro ? 'final' : P.corr,
      ids: qs.map((q) => q.id), resp: {}, comprobadas: {}, i: 0, fin: null,
    };
    confirmar = false;
    guardarRun();
    pintar();
    const r = principal.querySelector('.ts-pregunta');
    if (r) r.focus({ preventScroll: true });
  }

  function terminar() {
    if (!run || run.fin) return;
    clearInterval(tic);
    // corrección al momento: solo cuentan las comprobadas (las que no viste no son fallos); al final, todas (las vacías, en blanco)
    run.contadas = run.correccion === 'momento' ? run.ids.filter((id) => run.comprobadas[id]) : [...run.ids];
    if (!run.contadas.length) { run = null; confirmar = false; guardarRun(); pintar(); return; }
    run.fin = Date.now();
    const respuestas = run.contadas.map((id) => { const q = B.porId[id]; const r = run.resp[id] || []; return { id, r, ok: r.length ? acierta(q, r) : null }; });
    const aciertos = respuestas.filter((x) => x.ok === true).length;
    const errores = respuestas.filter((x) => x.ok === false).length;
    const n = respuestas.length;
    const puntos = puntuar(aciertos, errores);
    run.resumen = { n, aciertos, errores, blancos: n - aciertos - errores, puntos: Math.round(puntos * 100) / 100, nota10: Math.round((Math.max(0, puntos) / n) * 1000) / 100 };
    prueba.push({ id: run.id, fecha: new Date(run.inicio).toISOString(), modo: run.modo, titulo: run.titulo, duracion: Math.round((run.fin - run.inicio) / 1000),
      correccion: run.correccion, respuestas, resumen: run.resumen, dePrueba: true });
    confirmar = false;
    guardarRun();
    pintar();
    principal.scrollTop = 0;
  }

  // ---------------------------------------------------------------- pintar
  function mostrar(donde) {
    principal = donde;
    clearInterval(tic);
    if (!leidos) { Object.assign(P, guardado().leer('test', {})); run = guardado().leer('testRun', null); leidos = true; }
    if (!B) principal.innerHTML = '<section class="ts"><header class="cabecera"><h1>Test</h1></header><p class="cargando">Leyendo el banco de preguntas…</p></section>';
    const yaEstaba = !!B;
    cargar().then(async () => {
      if (principal !== donde || !document.body.contains(donde)) return;
      pintar();
      if (yaEstaba && !B.vacio) {
        const h = await leerHistorial();
        if (JSON.stringify(h.map((x) => x.id)) !== JSON.stringify(H.map((x) => x.id))) { H = h; if (principal.querySelector('.ts-inicio')) pintar(); }
      }
    });
  }

  function pintar() {
    clearInterval(tic);
    if (!B) return;
    if (B.vacio) {
      principal.innerHTML = `<section class="ts"><header class="cabecera"><h1>Test</h1></header>
        <p class="aviso">No encuentro el banco de preguntas (<code>TCEE/test/preguntas.json</code>). Se descarga al sincronizar: pulsa el botón junto a OposicionTCEE, abajo del menú, y vuelve aquí.</p></section>`;
      return;
    }
    if (run && run.ids.some((id) => !B.porId[id])) {   // el banco ha cambiado: fuera las que ya no están
      run.ids = run.ids.filter((id) => B.porId[id]);
      run.i = Math.min(run.i, Math.max(0, run.ids.length - 1));
      if (!run.ids.length) run = null;
      guardarRun();
    }
    if (run && !run.fin) pintarPrueba();
    else if (run && run.fin) pintarResultado();
    else pintarInicio();
  }

  // ---------------------------------------------------------------- inicio
  function pintarInicio() {
    const u = ultimas();
    const cuenta = {};
    for (const q of B.preguntas) cuenta[q.tema] = (cuenta[q.tema] || 0) + 1;
    const temas = Object.keys(cuenta).length;
    const ex = B.examenes || [];
    const anios = ex.map((x) => (x.fecha || '').slice(0, 4)).filter(Boolean).sort();
    principal.innerHTML = `<section class="ts ts-inicio">
      <header class="cabecera"><h1>Test</h1>
        <p class="ts-sub">${B.preguntas.length} preguntas de ${temas} temas, de ${ex.length} exámenes oficiales${anios.length ? ` (${anios[0]} a ${anios[anios.length - 1]})` : ''}</p></header>
      <p class="ts-aviso-prueba">Vista previa: puedes hacer pruebas enteras, pero lo que respondas aquí no se guarda en tu historial. Eso sigue en VS Code.</p>
      ${aviso ? `<p class="ts-nota-breve" role="status">${esc(aviso)}</p>` : ''}
      <div class="ts-columnas">
        <section class="ts-nueva" aria-labelledby="ts-nueva-t"><h2 id="ts-nueva-t">Nueva prueba</h2>
          <div class="segmentos ts-modos" role="group" aria-label="Tipo de prueba">${MODOS.map(([k, t]) => `<button type="button" data-modo="${k}" aria-pressed="${P.modo === k}">${t}</button>`).join('')}</div>
          <div class="ts-opciones">${opciones(u, cuenta)}</div>
        </section>
        <aside class="ts-lado">${progreso(u)}${ultimasPruebas()}</aside>
      </div></section>`;
    aviso = '';
  }

  function opciones(u, cuenta) {
    const correccion = P.modo === 'simulacro' ? '<p class="ts-explica">Se corrige al final, como en el examen: cada acierto suma 1, cada error resta 1/3 y en blanco no cuenta.</p>'
      : `<fieldset class="ts-corr"><legend>Corrección</legend>
        <label><input type="radio" name="ts-corr" data-corr="momento" ${P.corr === 'momento' ? 'checked' : ''}> Al momento, pregunta a pregunta</label>
        <label><input type="radio" name="ts-corr" data-corr="final" ${P.corr === 'final' ? 'checked' : ''}> Al final, como en el examen</label></fieldset>`;
    const e = eleccion();
    const boton = `<p class="ts-empezar"><button type="button" class="primario grande" data-t="empezar" ${e.max ? '' : 'disabled'}>${e.max ? `Empezar: ${e.max} ${e.max === 1 ? 'pregunta' : 'preguntas'}` : 'Empezar'}</button></p>`;
    if (P.modo === 'tema') {
      const sel = new Set(P.sel);
      const grupos = [...new Set(bloquesCfg.map((b) => b.grupo))];
      return `<p class="ts-explica">Marca bloques enteros o despliega uno para elegir temas sueltos.</p>
        <div class="ts-bloques">${grupos.map((g) => `<h3 class="ts-grupo">${esc(g)}</h3>${bloquesCfg.filter((b) => b.grupo === g).map((b) => {
          const n = b.temas.reduce((a, t) => a + (cuenta[t] || 0), 0);
          const conPreg = b.temas.filter((t) => cuenta[t]);
          const todos = n > 0 && conPreg.every((t) => sel.has(t));
          const algunos = b.temas.some((t) => sel.has(t));
          const abierto = abiertas.has(`b:${b.id}`);
          return `<div class="ts-bloque" style="--b:${esc(b.color || 'var(--acento)')}">
            <div class="ts-bfila">
              <button type="button" class="ts-desplegar" data-abrir="${esc(b.id)}" aria-expanded="${abierto}" aria-label="${abierto ? 'Plegar' : 'Desplegar'} ${esc(b.nombre)}">${abierto ? '▾' : '▸'}</button>
              <label class="ts-bnombre"><input type="checkbox" data-bloque="${esc(b.id)}" ${todos ? 'checked' : ''} ${n ? '' : 'disabled'}><span class="ts-punto"></span>${esc(b.nombre)}</label>
              <span class="ts-bn">${algunos && !todos ? `${b.temas.filter((t) => sel.has(t)).reduce((a, t) => a + (cuenta[t] || 0), 0)} de ` : ''}${n}</span>
            </div>
            ${abierto ? `<div class="ts-temas">${b.temas.slice().sort(porCodigo).map((t) => `<label class="${cuenta[t] ? '' : 'ts-sin'}"><input type="checkbox" data-tema="${esc(t)}" ${sel.has(t) ? 'checked' : ''} ${cuenta[t] ? '' : 'disabled'}>
              <span class="ts-cod">${esc(t)}</span><span class="ts-ttitulo">${esc(titulos[t] || '')}</span><span class="ts-bn">${cuenta[t] || 0}</span></label>`).join('')}</div>` : ''}
          </div>`;
        }).join('')}`).join('')}</div>
        <div class="ts-fila">
          <label><input type="checkbox" data-op="nuevas" ${P.nuevas ? 'checked' : ''}> Solo las que nunca he respondido</label>
          <label>Como mucho <input type="number" min="1" data-op="n" value="${esc(P.n)}" placeholder="todas"> preguntas</label>
        </div>${correccion}${boton}`;
    }
    if (P.modo === 'simulacro') {
      const ex = B.examenes || [];
      const n = e.max;
      return `<label class="ts-campo">Examen <select data-op="examen">
          <option value="" ${P.examen ? '' : 'selected'}>Mezclado: preguntas al azar de todas las convocatorias</option>
          ${[...ex].reverse().map((x) => `<option value="${esc(x.nombre)}" ${x.nombre === P.examen ? 'selected' : ''}>${esc(examenCorto(x.nombre))}, ${x.preguntas} preguntas</option>`).join('')}</select></label>
        ${P.examen ? '<p class="ts-explica">Solo están las preguntas de ese examen que tienes clasificadas en algún tema: no es el examen completo.</p>'
          : `<label class="ts-campo">Preguntas <input type="number" min="1" max="${B.preguntas.length}" data-op="nsim" value="${esc(P.nsim)}"></label>`}
        <label class="ts-campo">Tiempo límite <input type="number" min="0" data-op="min" value="${esc(minutosSimulacro(n))}"> minutos <span class="ts-explica-en-linea">(0, sin límite; por defecto, 1,2 por pregunta)</span></label>
        ${correccion}${boton}`;
    }
    if (P.modo === 'falladas') {
      const f = falladas(u).length;
      return `<p class="ts-explica">${f ? `Tienes <strong>${f}</strong> ${f === 1 ? 'pregunta cuya última respuesta fue un error o quedó' : 'preguntas cuya última respuesta fue un error o quedó'} en blanco. Al acertarlas dejan de salir aquí.` : 'No tienes preguntas falladas pendientes.'}</p>
        <div class="ts-fila"><label>Como mucho <input type="number" min="1" data-op="nf" value="${esc(P.nf)}" placeholder="todas"> preguntas</label></div>${correccion}${boton}`;
    }
    return `<div class="ts-fila"><label>Preguntas <input type="number" min="1" max="${B.preguntas.length}" data-op="na" value="${esc(P.na)}"></label></div>${correccion}${boton}`;
  }

  /** Una barra con lo acertado, lo fallado y lo que falta */
  const barra = (ok, ko, n, titulo) => `<span class="ts-barra" title="${esc(titulo)}"><span class="ok" style="width:${n ? (ok / n) * 100 : 0}%"></span><span class="ko" style="width:${n ? (ko / n) * 100 : 0}%"></span></span>`;

  function progreso(u) {
    const vistas = B.preguntas.filter((q) => u[q.id]);
    const bien = vistas.filter((q) => u[q.id].ok === true).length;
    const filas = bloquesCfg.map((b) => {
      const qs = B.preguntas.filter((q) => b.temas.includes(q.tema));
      if (!qs.length) return '';
      const ok = qs.filter((q) => u[q.id] && u[q.id].ok === true).length;
      const ko = qs.filter((q) => u[q.id] && u[q.id].ok !== true).length;
      return `<li class="ts-est" style="--b:${esc(b.color || 'var(--acento)')}"><span class="ts-est-n" title="${esc(b.nombre)}"><span class="ts-punto"></span>${esc(b.nombre)}</span>
        ${barra(ok, ko, qs.length, `${ok} acertadas, ${ko} falladas o en blanco y ${qs.length - ok - ko} sin hacer`)}
        <span class="ts-est-p">${ok + ko ? `${Math.round((ok / (ok + ko)) * 100)} %` : '–'}</span></li>`;
    }).join('');
    return `<section class="ts-progreso" aria-labelledby="ts-prog-t"><h2 id="ts-prog-t">Tu progreso</h2>
      <p class="ts-cifra"><strong>${vistas.length}</strong> de ${B.preguntas.length} preguntas respondidas alguna vez${vistas.length ? `; acertadas en el último intento, <strong>${Math.round((bien / vistas.length) * 100)} %</strong>` : ''}.</p>
      <p class="ts-leyenda"><i class="ok"></i>acertada <i class="ko"></i>fallada o en blanco <i></i>sin hacer</p>
      <ul class="ts-ests">${filas}</ul></section>`;
  }

  function ultimasPruebas() {
    const ses = sesiones().reverse().slice(0, 12);
    return `<section class="ts-ultimas" aria-labelledby="ts-ult-t"><h2 id="ts-ult-t">Últimas pruebas</h2>
      ${ses.length ? `<ol class="ts-ses">${ses.map((x) => `<li>
        <span class="ts-ses-fecha">${esc(fecha(x.fecha))}</span>
        <span class="ts-ses-titulo">${esc(x.titulo)}${x.dePrueba ? ' <span class="ts-etiqueta">de prueba</span>' : ''}</span>
        <span class="ts-ses-nota">${num(x.resumen.nota10)}</span>
        <span class="ts-ses-n">${x.resumen.aciertos} de ${x.resumen.n}</span>
        <button type="button" class="ts-quitar" data-quitar="${esc(x.id)}" title="Quitar de la lista" aria-label="Quitar ${esc(x.titulo)} de la lista">✕</button></li>`).join('')}</ol>`
        : '<p class="ts-explica">Aún no has hecho ninguna.</p>'}</section>`;
  }

  // ---------------------------------------------------------------- la prueba
  function estadoNumero(id, k) {
    const q = B.porId[id];
    const r = run.resp[id];
    const cls = [];
    if (k === run.i) cls.push('actual');
    if (run.correccion === 'momento' && run.comprobadas[id]) cls.push(acierta(q, r) ? 'ok' : r && r.length ? 'ko' : 'blanco');
    else if (r && r.length) cls.push('resp');
    return cls.join(' ');
  }

  function pintarPrueba() {
    const q = B.porId[run.ids[run.i]];
    const r = run.resp[q.id] || [];
    const visto = run.correccion === 'momento' && !!run.comprobadas[q.id];
    const b = bloqueDe(q.tema);
    const sinResp = run.ids.filter((id) => !(run.resp[id] || []).length).length;
    const sinComprobar = run.ids.length - Object.keys(run.comprobadas).length;
    const ultima = run.i === run.ids.length - 1;
    const img = q.imagen && !q.imagen_falta ? `<img class="ts-img" src="/datos/${window.Datos.ruta(`test/${q.imagen}`)}" alt="Imagen de la pregunta">`
      : q.imagen ? '<p class="aviso ts-sin-img">Esta pregunta usa una imagen que no está en el banco.</p>' : '';
    const veredicto = visto ? `<p class="ts-veredicto ${acierta(q, r) ? 'ok' : r.length ? 'ko' : 'blanco'}" role="status">${acierta(q, r) ? 'Correcta.'
      : r.length ? `Incorrecta: la respuesta es la ${q.correctas.join(' y la ')}.` : `En blanco: la respuesta es la ${q.correctas.join(' y la ')}.`}</p>
      ${q.justificacion ? `<div class="ts-just">${tx(q.justificacion)}</div>` : ''}${cobertura(q)}` : '';
    const accion = run.correccion === 'momento' && !visto ? `<button type="button" class="primario" data-t="comprobar">${r.length ? 'Comprobar' : 'Dejar en blanco'}</button>`
      : !ultima ? '<button type="button" class="primario" data-t="sig">Siguiente</button>' : '<button type="button" class="primario" data-t="terminar">Terminar</button>';
    principal.innerHTML = `<section class="ts ts-run">
      <header class="ts-barra-prueba">
        <div class="ts-titulo-prueba"><strong>${esc(run.titulo)}</strong><span>Pregunta ${run.i + 1} de ${run.ids.length}</span></div>
        <span class="ts-reloj" aria-live="off"></span>
        ${confirmar ? `<div class="ts-confirma" role="alertdialog" aria-label="Terminar la prueba"><span>${run.correccion === 'momento'
          ? (sinComprobar ? `${sinComprobar === 1 ? 'La que no has comprobado no contará' : `Las ${sinComprobar} que no has comprobado no contarán`}. ` : '')
          : sinResp ? `${sinResp === 1 ? 'Te queda una sin responder: contará' : `Te quedan ${sinResp} sin responder: contarán`} en blanco. ` : ''}¿Terminar y corregir?</span>
          <button type="button" class="primario" data-t="fin-si">Terminar</button><button type="button" data-t="fin-no">Seguir</button></div>`
          : '<button type="button" class="ts-terminar" data-t="terminar">Terminar</button>'}
      </header>
      <div class="ts-cuerpo">
        <article class="ts-pregunta" tabindex="-1" style="--b:${esc((b && b.color) || 'var(--acento)')}" aria-label="Pregunta ${run.i + 1}">
          <p class="ts-meta"><span class="ts-cod">${esc(q.tema)}</span>${b ? `<span class="ts-punto"></span><span>${esc(b.nombre)}</span>` : ''}
            ${visto ? `<span class="ts-origen">${esc(examenCorto(q.examen))}${q.numero ? `, pregunta ${q.numero}` : ''}</span>` : ''}</p>
          <div class="ts-enun">${tx(q.enunciado)}</div>
          ${img}
          ${multiple(q) ? '<p class="ts-explica">Hay más de una respuesta correcta: márcalas todas.</p>' : ''}
          <div class="ts-ops" role="group" aria-label="Opciones">${q.opciones.map((o) => {
            const marcada = r.includes(o.id);
            let cls = marcada ? 'marcada' : '';
            if (visto) cls = q.correctas.includes(o.id) ? 'correcta' : marcada ? 'erronea' : 'apagada';
            return `<button type="button" class="ts-op ${cls}" data-op-id="${esc(o.id)}" aria-pressed="${marcada}" ${visto ? 'disabled' : ''}><span class="ts-letra">${esc(o.id)}</span><span class="ts-op-texto">${tx(o.text)}</span></button>`;
          }).join('')}</div>
          ${veredicto}
          <div class="ts-nav">
            <button type="button" data-t="ant" ${run.i ? '' : 'disabled'}>Anterior</button>
            ${visto ? '' : `<button type="button" data-t="blanco" ${r.length ? '' : 'disabled'}>Borrar respuesta</button>`}
            <span class="ts-hueco"></span>${accion}
          </div>
          <p class="ts-teclas">A–D o 1–4 marcan, Intro sigue, ← y → cambian de pregunta</p>
        </article>
        <nav class="ts-mapa" aria-label="Preguntas">${run.ids.map((id, k) => `<button type="button" class="${estadoNumero(id, k)}" data-ir="${k}" aria-label="Pregunta ${k + 1}"${k === run.i ? ' aria-current="true"' : ''}>${k + 1}</button>`).join('')}</nav>
      </div></section>`;
    ponerReloj();
    tic = setInterval(() => { if (!principal || !principal.querySelector('.ts-run')) { clearInterval(tic); return; } ponerReloj(); }, 1000);
    // al repintar se pierde el botón que tenía el foco: se lleva a la pregunta, sin mover la vista
    if (!document.activeElement || document.activeElement === document.body) principal.querySelector('.ts-pregunta').focus({ preventScroll: true });
  }

  function ponerReloj() {
    const x = principal && principal.querySelector('.ts-reloj');
    if (!x || !run || run.fin) return;
    const t = (Date.now() - run.inicio) / 1000;
    if (run.limite) {
      const resta = run.limite - t;
      x.textContent = `Quedan ${reloj(resta)}`;
      x.classList.toggle('poco', resta < 300);
      if (resta <= 0) terminar();
    } else x.textContent = reloj(t);
  }

  function cobertura(q) {
    const c = C[q.id];
    if (!c) return '';
    const [texto, tipo] = COB[c.estado] || [c.estado, ''];
    return `<div class="ts-cob ${tipo}"><p><strong>${esc(texto)}</strong>${c.epigrafe ? `: ${esc(c.epigrafe)}` : ''}${c.linea ? `, línea ${c.linea}` : ''}.
      <a href="#editor?tema=${encodeURIComponent(q.tema)}">Abrir el tema ${esc(q.tema)}</a></p>
      ${c.explicacion ? `<p>${tx(c.explicacion)}</p>` : ''}${c.propuesta ? `<p class="ts-propuesta">Propuesta: ${tx(c.propuesta)}</p>` : ''}</div>`;
  }

  function marcar(letra) {
    if (!run || run.fin) return;
    const q = B.porId[run.ids[run.i]];
    if ((run.correccion === 'momento' && run.comprobadas[q.id]) || !q.opciones.some((o) => o.id === letra)) return;
    const r = run.resp[q.id] || [];
    run.resp[q.id] = multiple(q) ? (r.includes(letra) ? r.filter((x) => x !== letra) : [...r, letra].sort()) : (r[0] === letra ? [] : [letra]);
    confirmar = false;
    guardarRun();
    pintarPrueba();
  }
  function mover(d) {
    if (!run || run.fin) return;
    const i = Math.max(0, Math.min(run.ids.length - 1, run.i + d));
    if (i === run.i) return;
    run.i = i;
    confirmar = false;
    guardarRun();
    pintarPrueba();
  }
  function comprobar() {
    const q = B.porId[run.ids[run.i]];
    run.comprobadas[q.id] = true;
    guardarRun();
    pintarPrueba();
  }
  /** Intro: comprobar, pasar a la siguiente o, en la última, preguntar si se termina (y, con la pregunta a la vista, terminar) */
  function seguir() {
    const q = B.porId[run.ids[run.i]];
    if (confirmar) { terminar(); return; }
    if (run.correccion === 'momento' && !run.comprobadas[q.id]) comprobar();
    else if (run.i < run.ids.length - 1) mover(1);
    else { confirmar = true; pintarPrueba(); }
  }

  // ---------------------------------------------------------------- resultado
  function pintarResultado() {
    const R = run.resumen;
    const filas = (run.contadas || run.ids).map((id) => ({ k: run.ids.indexOf(id), q: B.porId[id], r: run.resp[id] || [] })).filter((x) => x.q);
    const porBloque = new Map();
    for (const { q, r } of filas) {
      const b = bloqueDe(q.tema);
      const k = b ? b.nombre : 'Sin bloque';
      if (!porBloque.has(k)) porBloque.set(k, { color: b && b.color, n: 0, ok: 0, ko: 0 });
      const o = porBloque.get(k);
      o.n++;
      if (r.length) { if (acierta(q, r)) o.ok++; else o.ko++; }
    }
    const f = P.filtro;
    const ver = filas.filter(({ q, r }) => f === 'todas' || (f === 'falladas' ? !acierta(q, r) : acierta(q, r)));
    const nf = filas.filter(({ q, r }) => !acierta(q, r)).length;
    principal.innerHTML = `<section class="ts ts-res">
      <header class="cabecera"><h1>Test</h1><p class="ts-sub">${esc(run.titulo)}</p></header>
      <div class="ts-nota">
        <p class="ts-nota-cifra"><span class="ts-grande">${num(R.nota10)}</span><span class="ts-sobre">sobre 10</span></p>
        <ul class="ts-cifras">
          <li><strong>${num(R.puntos)}</strong> puntos de ${R.n}</li>
          <li class="ok">${R.aciertos} ${R.aciertos === 1 ? 'acierto' : 'aciertos'}</li>
          <li class="ko">${R.errores} ${R.errores === 1 ? 'error' : 'errores'}</li>
          <li>${R.blancos} en blanco</li>
          <li>${reloj((run.fin - run.inicio) / 1000)}</li>
        </ul>
        <p class="ts-explica">Acierto +1, error −1/3, en blanco 0; la nota es puntos entre preguntas por 10. De prueba: no se ha guardado en tu historial.</p>
        <p class="ts-botones"><button type="button" class="primario" data-t="nueva">Nueva prueba</button>
          ${nf ? `<button type="button" data-t="repasar">Repasar las ${nf === 1 ? 'falladas' : `${nf} falladas`} de esta prueba</button>` : ''}</p>
      </div>
      <section class="ts-porbloque" aria-labelledby="ts-pb-t"><h2 id="ts-pb-t">Por bloque</h2><ul class="ts-ests">${[...porBloque].map(([nombre, o]) => `<li class="ts-est" style="--b:${esc(o.color || 'var(--acento)')}">
        <span class="ts-est-n"><span class="ts-punto"></span>${esc(nombre)}</span>${barra(o.ok, o.ko, o.n, `${o.ok} acertadas de ${o.n}`)}<span class="ts-est-p">${o.ok} de ${o.n}</span></li>`).join('')}</ul></section>
      <section class="ts-revision" aria-labelledby="ts-rev-t"><h2 id="ts-rev-t">Revisión</h2>
        <div class="segmentos" role="group" aria-label="Qué preguntas ver">${[['todas', 'Todas'], ['falladas', 'Falladas y en blanco'], ['bien', 'Acertadas']].map(([k, t]) => `<button type="button" data-filtro="${k}" aria-pressed="${f === k}">${t}</button>`).join('')}</div>
        <ol class="ts-rev">${ver.map(({ k, q, r }) => {
          const ok = acierta(q, r);
          const est = ok ? 'ok' : r.length ? 'ko' : 'blanco';
          const abierta = abiertas.has(`r:${q.id}`);
          return `<li class="ts-rev-item ${est}">
            <button type="button" class="ts-rev-cab" data-rev="${esc(q.id)}" aria-expanded="${abierta}"><span class="ts-rev-marca" aria-label="${ok ? 'Acertada' : r.length ? 'Fallada' : 'En blanco'}"></span>
              <span class="ts-rev-num">${k + 1}</span><span class="ts-cod">${esc(q.tema)}</span><span class="ts-rev-txt">${esc(plano(q.enunciado))}</span></button>
            ${abierta ? `<div class="ts-rev-det"><div class="ts-enun">${tx(q.enunciado)}</div>
              ${q.imagen && !q.imagen_falta ? `<img class="ts-img" src="/datos/${window.Datos.ruta(`test/${q.imagen}`)}" alt="">` : ''}
              <div class="ts-ops">${q.opciones.map((o) => `<div class="ts-op ${q.correctas.includes(o.id) ? 'correcta' : r.includes(o.id) ? 'erronea' : 'apagada'}"><span class="ts-letra">${esc(o.id)}</span><span class="ts-op-texto">${tx(o.text)}${r.includes(o.id) ? ' <em class="ts-tuya">tu respuesta</em>' : ''}</span></div>`).join('')}</div>
              ${q.justificacion ? `<div class="ts-just">${tx(q.justificacion)}</div>` : ''}${cobertura(q)}
              <p class="ts-origen">${esc(examenCorto(q.examen))}${q.numero ? `, pregunta ${q.numero}` : ''}. <a href="#editor?tema=${encodeURIComponent(q.tema)}">Abrir el tema ${esc(q.tema)}</a></p></div>` : ''}</li>`;
        }).join('') || '<li class="ts-explica">Ninguna.</li>'}</ol></section></section>`;
  }

  // ---------------------------------------------------------------- clics y teclas
  function alPulsar(ev) {
    const t = ev.target.closest('button, input, select');
    if (!t || !principal.contains(t)) return;
    const d = t.dataset;
    if (d.modo) { P.modo = d.modo; recordar(); pintar(); return; }
    if (d.abrir) { const k = `b:${d.abrir}`; if (abiertas.has(k)) abiertas.delete(k); else abiertas.add(k); pintar(); return; }
    if (d.quitar) {
      quitadas.add(d.quitar);
      aviso = 'Quitada de la lista. De prueba: tu historial no cambia (se vuelve a ver al abrir la app).';
      pintar();
      return;
    }
    if (d.opId) { marcar(d.opId); return; }
    if (d.ir) { run.i = Number(d.ir); confirmar = false; guardarRun(); pintarPrueba(); return; }
    if (d.filtro) { P.filtro = d.filtro; recordar(); pintar(); return; }
    if (d.rev) { const k = `r:${d.rev}`; if (abiertas.has(k)) abiertas.delete(k); else abiertas.add(k); pintar(); return; }
    switch (d.t) {
      case 'empezar': empezar(); break;
      case 'ant': mover(-1); break;
      case 'sig': mover(1); break;
      case 'blanco': delete run.resp[run.ids[run.i]]; guardarRun(); pintarPrueba(); break;
      case 'comprobar': comprobar(); break;
      case 'terminar': confirmar = true; pintarPrueba(); break;
      case 'fin-no': confirmar = false; pintarPrueba(); break;
      case 'fin-si': terminar(); break;
      case 'nueva': run = null; guardarRun(); pintar(); principal.scrollTop = 0; break;
      case 'repasar': {
        const ids = (run.contadas || run.ids).filter((id) => !acierta(B.porId[id], run.resp[id] || []));
        run = { id: `t${Date.now().toString(36)}`, modo: 'falladas', titulo: 'Repaso de la prueba anterior', inicio: Date.now(), limite: 0, correccion: 'momento',
          ids: barajar(ids), resp: {}, comprobadas: {}, i: 0, fin: null };
        guardarRun();
        pintar();
        principal.scrollTop = 0;
        break;
      }
      default:
    }
  }

  function alCambiar(ev) {
    const t = ev.target;
    if (!principal.contains(t)) return;
    const d = t.dataset;
    if (d.bloque) {
      const b = bloquesCfg.find((x) => x.id === d.bloque);
      const sel = new Set(P.sel);
      for (const tema of b.temas) { if (t.checked) sel.add(tema); else sel.delete(tema); }
      P.sel = [...sel];
    } else if (d.tema) {
      const sel = new Set(P.sel);
      if (t.checked) sel.add(d.tema); else sel.delete(d.tema);
      P.sel = [...sel];
    } else if (d.corr) {
      P.corr = d.corr;
    } else if (d.op) {
      P[d.op] = t.type === 'checkbox' ? t.checked : t.value;
      if (d.op === 'examen' || d.op === 'nsim') P.min = '';   // el tiempo vuelve al de por defecto para el examen elegido
    } else return;
    recordar();
    pintar();
  }

  /** Teclas de la pantalla (las llama app.js): durante una prueba, A–D o 1–4, Intro, ← →, y Esc para no terminar */
  function tecla(ev) {
    if (!run || run.fin || !principal || !principal.querySelector('.ts-run')) return false;
    if (ev.metaKey || ev.ctrlKey || ev.altKey) return false;
    if (/^(INPUT|SELECT|TEXTAREA)$/.test((ev.target && ev.target.tagName) || '')) return false;
    const k = ev.key.length === 1 ? ev.key.toUpperCase() : ev.key;
    if ('ABCDE'.includes(k) && k.length === 1) { marcar(k); return true; }
    if ('12345'.includes(k) && k.length === 1) { marcar('ABCDE'[Number(k) - 1]); return true; }
    if (k === 'ArrowRight') { mover(1); return true; }
    if (k === 'ArrowLeft') { mover(-1); return true; }
    if (k === 'Enter') { if (ev.target && ev.target.tagName === 'BUTTON' && !ev.target.closest('.ts-mapa')) return false; seguir(); return true; }
    if (k === 'Escape' && confirmar) { confirmar = false; pintarPrueba(); return true; }
    return false;
  }

  document.addEventListener('click', (ev) => { if (principal && principal.querySelector('.ts')) alPulsar(ev); });
  document.addEventListener('change', (ev) => { if (principal && principal.querySelector('.ts')) alCambiar(ev); });

  return { mostrar, tecla };
})();
