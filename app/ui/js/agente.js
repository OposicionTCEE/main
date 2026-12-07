// El agente de un tema (main/APP.md §20; 7/12/2026, DE PRUEBA). Cómo trabajará el agente dedicado a cada tema, con la forma de
// trabajar acordada con el usuario (GUIA_TEMAS.md §8.1):
//   1. Encargo con un botón: tu plantilla es ya lo que hace por defecto (no hay que escribirla). Las indicaciones, opcionales.
//   2. Lee el tema entero, infiere tus notas, critica su propia propuesta y te enseña el plan en tandas.
//   3. Con tu visto bueno, las tandas las lleva el distribuidor (el subagente de flujo), nunca el agente del tema: lanza cada una con
//      un agente nuevo y el contexto limpio (el plan, el relevo y el tema tal como está), comprueba lo hecho y lanza la siguiente.
//      Una línea por tanda; cada tanda deja el relevo al día, que es lo que lee la siguiente.
//   4. Solo se para ante un cambio de estructura que el plan no preveía, un borrado sin destino, una contradicción entre tus notas o
//      algo que la nota pide que decidas tú: una tarjeta con opciones y, si quieres, tu respuesta.
//   5. Al acabar se para y deja un resumen de una página (hecho, decidido por inferencia, abierto, notas a otros temas y la
//      comprobación completa contra la versión de antes del encargo). Después, tu revisión y una nueva ronda de notas.
// Compilar, solo con el botón y nunca con notas magenta. Un agente por tema y varios a la vez: siguen aunque cierres la pestaña o
// cambies de sección, y el menú lateral dice en qué anda cada uno.
// De prueba: la app todavía no lanza el agente (Agent SDK). Se simula con el tema real (sus bloques, anexos y notas magenta) y no
// escribe nada. Las pruebas lo aceleran con window.TCEE_PRUEBA_RAPIDEZ.
'use strict';
window.AgenteTema = (() => {
  const esc = (s) => String(s == null ? '' : s).replace(/[&<>"]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]));
  const rapidez = () => Math.max(1, Number(window.TCEE_PRUEBA_RAPIDEZ) || 1);
  const MS_PASO = 900, MS_TANDA = 1700;
  const CAR_PAGINA = 3200;                                   // caracteres de LaTeX por página, para estimar
  const MAGENTA = /\\textcolor\{magenta\}|\\color\{magenta\}/g;
  const FUERA = /introducci|conclusi|bibliograf|preguntas test|índice|indice/i;
  const hora = (d) => new Date(d).toLocaleTimeString('es-ES', { hour: '2-digit', minute: '2-digit' });
  const pp = (x) => `${x.toLocaleString('es-ES', { maximumFractionDigits: 1, minimumFractionDigits: 1 })} pp.`;

  const ENCARGOS = [
    { id: 'empezar', nombre: 'Empezar el tema', que: 'Lo lee entero, infiere tus notas, se critica y te propone un plan en tandas.' },
    { id: 'ronda', nombre: 'Nueva ronda de notas', que: 'Tras tu revisión: infiere las notas nuevas, aclara contigo lo dudoso y planifica.' },
    { id: 'pasada', nombre: 'En una pasada', que: 'Para notas sencillas: las resuelve sin plan y se para al acabar.' },
  ];
  const PASOS = ['Lee el tema entero', 'Infiere los objetivos de tus notas', 'Critica su propia propuesta', 'Prepara el plan en tandas'];
  // cada tanda: el distribuidor la lanza con un agente nuevo, el agente trabaja y el distribuidor comprueba lo hecho
  const FASES = [0.3, 0.45, 0.25];                             // parte del tiempo de la tanda que ocupa cada fase
  const fase = (t) => (t.cierre
    ? ['Agente nuevo: lee el plan y el relevo', 'Compara el tema con la versión de antes del encargo', 'Prepara el resumen']
    : ['Agente nuevo: lee el plan, el relevo y el tema', `Resuelve ${t.notas === 1 ? '1 nota' : `${t.notas} notas`}`,
      'El distribuidor comprueba lo hecho'])[t.fase || 0];
  const ESTADOS = {
    libre: 'Sin encargo', leyendo: 'Preparando el plan', plan: 'Espera tu visto bueno', trabajando: 'Distribuidor en marcha',
    pausado: 'En pausa', parado: 'Necesita que decidas', terminado: 'Espera tu revisión',
  };

  const runs = new Map();          // código del tema → agente
  const vistas = new Map();        // código del tema → {pagina, ctx, el}
  let menu = null;                 // la lista del menú lateral
  let avisos = null;               // abajo a la derecha

  // ---------------------------------------------------------------- lo que sabe del tema (de prueba: del texto real)
  function partes(doc) {
    const indice = (doc && doc.indice) || [];
    const bloques = (doc && doc.bloques) || [];
    const arriba = indice.filter((it) => !FUERA.test(it.titulo || ''));
    return arriba.map((it, k) => {
      const desde = it.i, hasta = k + 1 < arriba.length ? arriba[k + 1].i : bloques.length;
      let src = '';
      for (let j = desde; j < hasta; j++) src += (bloques[j] && bloques[j].src) || '';
      return { titulo: it.titulo || 'Sin título', numero: it.numero || '', anexo: !!it.anexo, notas: (src.match(MAGENTA) || []).length,
        paginas: Math.max(0.3, src.length / CAR_PAGINA), hijos: (it.hijos || []).length };
    });
  }

  function hacerPlan(run, doc, medido) {
    const ps = partes(doc);
    // las páginas estimadas por el texto se ajustan a las del cuerpo medido al compilar (.build/cuerpo), si las hay
    const estimado = ps.filter((p) => !p.anexo).reduce((s, p) => s + p.paginas, 0);
    if (medido > 0 && estimado > 0) ps.forEach((p) => { p.paginas = p.paginas * (medido / estimado); });
    const nombre = (p) => `${p.anexo ? `Anexo ${p.numero ? `${p.numero}. ` : ''}` : p.numero ? `${p.numero}. ` : ''}${p.titulo}`;
    let tandas = [];
    if (run.encargo === 'pasada') {
      const notas = ps.reduce((s, p) => s + p.notas, 0);
      tandas = [{ titulo: 'Todas las notas del tema', notas, paginas: Math.max(0.5, notas * 0.3) }];
    } else {
      const elegidas = run.encargo === 'ronda' ? ps.filter((p) => p.notas > 0) : ps;
      // como en el 3.B.42: primero los anexos (el manual completo) y después el cuerpo
      const orden = elegidas.filter((p) => p.anexo).concat(elegidas.filter((p) => !p.anexo));
      for (const p of orden) {
        // las partes grandes se parten en dos (tandas pequeñas: que nada se pierda ni se comprima)
        if (p.paginas > 6 && p.hijos > 1) {
          tandas.push({ titulo: `${nombre(p)}, parte 1`, notas: Math.ceil(p.notas / 2), paginas: p.paginas / 2 });
          tandas.push({ titulo: `${nombre(p)}, parte 2`, notas: Math.floor(p.notas / 2), paginas: p.paginas / 2 });
        } else tandas.push({ titulo: nombre(p), notas: p.notas, paginas: p.paginas });
      }
      if (!tandas.length) tandas.push({ titulo: 'El tema entero', notas: 0, paginas: 1 });
      tandas.push({ titulo: 'Comprobación completa y resumen', notas: 0, paginas: 0, cierre: true });
    }
    run.plan = tandas.map((t, k) => Object.assign({ n: `T${k}`, estado: 'pendiente', linea: '' }, t));
    run.cuerpo = medido > 0 ? medido : null;
    run.notasTema = ps.reduce((s, p) => s + p.notas, 0);
    run.remisiones = [...new Set((String(doc && doc.texto ? doc.texto() : '').match(/Ver Tema (\d\.[AB]\.\d+)/g) || [])
      .map((x) => x.replace('Ver Tema ', '')))].filter((c) => c !== run.codigo).slice(0, 2);
    // dónde se pararía (de prueba): a los dos quintos del plan, si hay bastantes tandas
    const util = run.plan.filter((t) => !t.cierre);
    run.paradaEn = util.length >= 3 ? Math.floor(util.length * 0.4) : -1;
  }

  // ---------------------------------------------------------------- el agente, simulado
  function nuevo(codigo, titulo) {
    const r = { codigo, titulo, estado: 'libre', encargo: null, extra: '', paso: 0, plan: [], actual: 0, decision: null,
      decisiones: [], relevo: null, reloj: null, inicio: 0, fin: 0, paradaEn: -1, cuerpo: 0, notasTema: 0, remisiones: [], abierto: false };
    runs.set(codigo, r);
    return r;
  }
  const de = (codigo) => runs.get(codigo);

  function cambiar(r, estado) {
    r.estado = estado;
    pintar(r);
    pintarMenu();
    if ((estado === 'parado' || estado === 'terminado') && !aLaVista(r)) avisar(r);
  }

  function encargar(r, tipo, extra, doc, medido) {
    r.encargo = tipo; r.extra = extra || ''; r.paso = 0; r.decision = null; r.decisiones = []; r.inicio = Date.now(); r.fin = 0;
    hacerPlan(r, doc, medido);
    cambiar(r, 'leyendo');
    const sigue = () => {
      r.paso += 1;
      if (r.paso >= PASOS.length) { if (tipo === 'pasada') aprobar(r); else cambiar(r, 'plan'); return; }
      pintar(r);
      r.reloj = setTimeout(sigue, MS_PASO / rapidez());
    };
    r.reloj = setTimeout(sigue, MS_PASO / rapidez());
  }

  function aprobar(r) {
    r.actual = 0;
    r.plan.forEach((t) => { t.estado = 'pendiente'; t.linea = ''; });
    cambiar(r, 'trabajando');
    tanda(r);
  }

  // una tanda: el distribuidor la lanza con un agente nuevo (fase 0), el agente trabaja (1) y el distribuidor comprueba (2)
  function tanda(r) {
    clearTimeout(r.reloj);
    const t = r.plan[r.actual];
    if (!t) { terminar(r); return; }
    t.estado = 'curso'; t.fase = 0;
    pintar(r); pintarMenu();
    r.reloj = setTimeout(() => {
      if (r.estado !== 'trabajando') return;
      t.fase = 1; pintar(r);
      r.reloj = setTimeout(() => {
        if (r.estado !== 'trabajando') return;
        if (r.actual === r.paradaEn && !r.decision && !r.decisiones.length) { pararEn(r, t); return; }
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
    r.decisiones.push({ tipo: r.decision.tipo, texto: r.decision.texto, respuesta });
    r.decision = null;
    cambiar(r, 'trabajando');
    comprobar(r, r.plan[r.actual]);   // con tu respuesta, el agente acaba la tanda y el distribuidor la comprueba
  }

  function terminar(r) {
    clearTimeout(r.reloj);
    r.fin = Date.now();
    cambiar(r, 'terminado');
  }

  function pausar(r) { if (r.estado !== 'trabajando') return; clearTimeout(r.reloj); const t = r.plan[r.actual]; if (t) t.estado = 'pendiente'; cambiar(r, 'pausado'); }
  function seguir(r) { if (r.estado !== 'pausado') return; cambiar(r, 'trabajando'); tanda(r); }
  function detener(r) { clearTimeout(r.reloj); r.estado = 'libre'; r.encargo = null; r.plan = []; r.decision = null; pintar(r); pintarMenu(); }

  // ---------------------------------------------------------------- el panel, a la derecha del tema
  function alternar(ctx) {
    const v = vistas.get(ctx.codigo);
    if (v && v.el && v.el.isConnected && !v.el.hidden) { cerrar(ctx.codigo); return; }
    abrir(ctx);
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
      el.addEventListener('click', (ev) => clic(ev, ctx.codigo));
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
    const scroll = r.pintado === r.estado ? v.el.scrollTop : 0;   // al cambiar de estado, arriba: la decisión o el resumen, a la vista
    v.el.innerHTML = cabeza(r) + cuerpo(r) + pie(r);
    v.el.scrollTop = scroll;
    r.pintado = r.estado;
  }

  function cabeza(r) {
    const curso = r.estado === 'trabajando' || r.estado === 'pausado';
    const hechas = r.plan.filter((t) => t.estado === 'hecha').length;
    return `<header class="ag-cabeza">
        <div class="ag-titulos"><h2 class="ag-nombre">Agente</h2><p class="ag-tema">Tema ${esc(r.codigo)}</p></div>
        <button type="button" class="ag-cerrar" data-ag="cerrar" aria-label="Cerrar el agente" title="Cerrar el panel (el agente sigue)">✕</button>
      </header>
      <p class="ag-estado ag-estado-${r.estado}"><span class="ag-punto" aria-hidden="true"></span>${esc(ESTADOS[r.estado])}${curso
        ? ` · <span class="ag-cifra">${hechas} de ${r.plan.length}</span>` : ''}</p>
      ${curso || r.estado === 'parado' ? `<div class="ag-barra" role="progressbar" aria-valuemin="0" aria-valuemax="${r.plan.length}" aria-valuenow="${hechas}"><span style="width:${r.plan.length ? (hechas / r.plan.length) * 100 : 0}%"></span></div>` : ''}`;
  }

  function cuerpo(r) {
    if (r.estado === 'libre') return encargos(r);
    if (r.estado === 'leyendo') return `<ol class="ag-pasos">${PASOS.map((p, k) => `<li class="${k < r.paso ? 'hecho' : k === r.paso ? 'curso' : ''}">${esc(p)}</li>`).join('')}</ol>`;
    if (r.estado === 'plan') return plan(r, true);
    if (r.estado === 'parado') return decision(r) + plan(r, false);
    if (r.estado === 'terminado') return resumen(r) + plan(r, false, true);
    return plan(r, false) + `<div class="ag-botones">${r.estado === 'trabajando'
      ? '<button type="button" class="ag-boton" data-ag="pausar">Pausar</button>'
      : '<button type="button" class="ag-boton ag-principal" data-ag="seguir">Seguir</button>'}<button type="button" class="ag-boton ag-discreto" data-ag="detener">Detener</button></div>`;
  }

  function encargos(r) {
    return `<p class="ag-ayuda">Elige el encargo. Lo que antes escribías en cada conversación ya lo hace por defecto.</p>
      <div class="ag-encargos">${ENCARGOS.map((e) => `<button type="button" class="ag-encargo" data-ag="encargo" data-tipo="${e.id}">
          <span class="ag-encargo-nombre">${esc(e.nombre)}</span><span class="ag-encargo-que">${esc(e.que)}</span></button>`).join('')}</div>
      <label class="ag-extra"><span>Indicaciones para este encargo (opcional)</span>
        <textarea rows="3" class="ag-extra-texto" placeholder="Por ejemplo: presta atención a la nota de ICEX">${esc(r.extra)}</textarea></label>`;
  }

  function plan(r, editable, plegado) {
    const total = r.plan.reduce((s, t) => s + t.notas, 0);
    const filas = r.plan.map((t) => `<li class="ag-tanda ag-${t.estado}${t.cierre ? ' ag-cierre' : ''}">
        <span class="ag-tanda-n">${esc(t.n)}</span>
        <span class="ag-tanda-textos"><span class="ag-tanda-titulo">${esc(t.titulo)}</span>${t.estado === 'curso'
          ? `<span class="ag-tanda-linea ag-fase">${esc(fase(t))}</span>`
          : t.linea ? `<span class="ag-tanda-linea">${esc(t.linea)}</span>`
          : t.cierre ? '' : `<span class="ag-tanda-linea">${t.notas === 1 ? '1 nota' : `${t.notas} notas`} · ${pp(t.paginas)}</span>`}</span>
      </li>`).join('');
    const lista = `<ol class="ag-plan">${filas}</ol>`;
    if (!editable) {
      return plegado ? `<details class="ag-plegable"><summary>Plan seguido (${r.plan.length} tandas)</summary>${lista}</details>`
        : `<h3 class="ag-sub">Plan</h3>${lista}`;
    }
    return `<p class="ag-ayuda">${r.plan.length} tandas, ${total === 1 ? '1 nota magenta' : `${total} notas magenta`}. ${r.cuerpo ? `Cuerpo hoy: ${r.cuerpo} pp.` : 'Cuerpo sin medir.'}
        Objetivo: de 18 a 22.</p>
      ${lista}
      <div class="ag-botones"><button type="button" class="ag-boton ag-principal" data-ag="aprobar">Aprobar y empezar</button>
        <button type="button" class="ag-boton" data-ag="partir">Tandas más pequeñas</button>
        <button type="button" class="ag-boton ag-discreto" data-ag="detener">Descartar</button></div>
      <p class="ag-nota">Con tu visto bueno, el distribuidor lanza cada tanda con un agente nuevo (el plan, el relevo y el tema) y la
        comprueba antes de la siguiente. Solo te para si hace falta que decidas.</p>`;
  }

  function decision(r) {
    const d = r.decision;
    if (!d) return '';
    return `<section class="ag-decision" aria-label="Decisión">
        <p class="ag-decision-tipo">${esc(d.tipo)} <span class="ag-cifra">· ${esc(d.tanda)}</span></p>
        <p class="ag-decision-texto">${esc(d.texto)} El distribuidor no lanza la tanda siguiente hasta que respondas.</p>
        <div class="ag-opciones">${d.opciones.map((o) => `<button type="button" class="ag-boton" data-ag="opcion" data-opcion="${esc(o)}">${esc(o)}</button>`).join('')}</div>
        <label class="ag-extra"><span>U otra respuesta</span><textarea rows="2" class="ag-respuesta"></textarea></label>
        <div class="ag-botones"><button type="button" class="ag-boton ag-principal" data-ag="responder">Responder y seguir</button></div>
      </section>`;
  }

  function resumen(r) {
    const hechas = r.plan.filter((t) => !t.cierre);
    const notas = hechas.reduce((s, t) => s + t.notas, 0);
    const min = Math.max(1, Math.round((r.fin - r.inicio) / 60000));
    const decididas = r.decisiones.map((d) => `${d.tipo}: ${d.respuesta}.`);
    const abierto = r.decisiones.filter((d) => /próxima ronda/.test(d.respuesta)).map((d) => `${d.texto.replace(/\.$/, '')}: para la próxima ronda.`);
    const lista = (xs, vacio) => xs.length ? `<ul>${xs.map((x) => `<li>${esc(x)}</li>`).join('')}</ul>` : `<p class="ag-vacio">${esc(vacio)}</p>`;
    return `<section class="ag-resumen" aria-label="Resumen del encargo">
        <h3 class="ag-sub">Resumen</h3>
        <p>${hechas.length === 1 ? '1 tanda' : `${hechas.length} tandas`}, cada una con un agente nuevo y comprobada por el distribuidor;
          ${notas === 1 ? '1 nota resuelta' : `${notas} notas resueltas`}, en ${min} min. Las páginas del cuerpo se miden al compilar.</p>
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
    return `<footer class="ag-pie">${r.relevo ? `<span>Relevo al día: ${esc(r.relevo.tanda)}, a las ${esc(hora(r.relevo.cuando))}</span>` : '<span>Sin relevo todavía</span>'}
        <span class="ag-prueba" title="La app todavía no lanza el agente: se simula con este tema y no escribe nada.">De prueba</span></footer>`;
  }

  function clic(ev, codigo) {
    const b = ev.target.closest('[data-ag]');
    if (!b) return;
    const r = de(codigo), v = vistas.get(codigo);
    if (!r || !v) return;
    const que = b.dataset.ag;
    if (que === 'cerrar') { cerrar(codigo); return; }
    if (que === 'encargo') {
      const extra = v.el.querySelector('.ag-extra-texto');
      encargar(r, b.dataset.tipo, extra ? extra.value.trim() : '', v.ctx.doc, Number(v.ctx.cuerpo) || 0);
      return;
    }
    if (que === 'aprobar') { aprobar(r); return; }
    if (que === 'partir') { partir(r); return; }
    if (que === 'detener') { detener(r); return; }
    if (que === 'pausar') { pausar(r); return; }
    if (que === 'seguir') { seguir(r); return; }
    if (que === 'opcion') { decidir(r, b.dataset.opcion); return; }
    if (que === 'responder') { const t = v.el.querySelector('.ag-respuesta'); decidir(r, t ? t.value.trim() : ''); return; }
    if (que === 'compilar') {
      const nota = v.el.querySelector('.ag-compilar');
      if (nota) nota.textContent = r.notasTema && r.estado !== 'terminado'
        ? `No se compila: quedan ${r.notasTema} notas magenta.` : 'De prueba: la app todavía no compila. Lo hará con este botón, cuando lo pidas.';
    }
  }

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
    const util = r.plan.filter((t) => !t.cierre);
    r.paradaEn = util.length >= 3 ? Math.floor(util.length * 0.4) : -1;
    pintar(r);
  }

  // ---------------------------------------------------------------- el menú lateral y los avisos
  function montar(el) {
    menu = el || null;
    if (menu) menu.addEventListener('click', (ev) => {
      const b = ev.target.closest('[data-ag-tema]');
      if (b) ir(b.dataset.agTema);
    });
    pintarMenu();
  }

  function ir(codigo) {
    const r = de(codigo);
    if (r) r.abierto = true;
    const destino = `#editor?tema=${encodeURIComponent(codigo)}`;
    if (location.hash === destino) { const v = vistas.get(codigo); if (v) abrir(v.ctx); } else location.hash = destino;
  }

  function corto(r) {
    if (r.estado === 'trabajando' || r.estado === 'pausado') {
      const t = r.plan[r.actual];
      return `${r.estado === 'pausado' ? 'en pausa · ' : ''}${t ? t.n : ''} de ${r.plan.length}`;
    }
    return { leyendo: 'preparando', plan: 'tu visto bueno', parado: 'decide tú', terminado: 'tu revisión' }[r.estado] || '';
  }

  function pintarMenu() {
    if (!menu) return;
    const activos = [...runs.values()].filter((r) => r.estado !== 'libre');
    menu.hidden = !activos.length;
    menu.innerHTML = activos.length ? `<p class="ag-menu-titulo">Agentes</p>${activos.map((r) => `<button type="button" class="ag-menu-fila ag-menu-${r.estado}" data-ag-tema="${esc(r.codigo)}"
        title="Agente del tema ${esc(r.codigo)}: ${esc(ESTADOS[r.estado])}"><span class="ag-punto" aria-hidden="true"></span><span class="ag-menu-codigo">${esc(r.codigo)}</span>
        <span class="ag-menu-estado">${esc(corto(r))}</span></button>`).join('')}` : '';
  }

  function avisar(r) {
    if (!avisos) { avisos = document.createElement('div'); avisos.className = 'ag-avisos'; avisos.setAttribute('aria-live', 'polite'); document.body.appendChild(avisos); }
    const a = document.createElement('div');
    a.className = 'ag-aviso';
    a.innerHTML = `<span>${esc(r.codigo)}: ${r.estado === 'parado' ? 'el agente necesita que decidas' : 'el agente ha terminado'}</span>
      <button type="button" class="ag-boton ag-principal">Ver</button><button type="button" class="ag-aviso-cerrar" aria-label="Cerrar el aviso">✕</button>`;
    a.querySelector('.ag-principal').addEventListener('click', () => { a.remove(); ir(r.codigo); });
    a.querySelector('.ag-aviso-cerrar').addEventListener('click', () => a.remove());
    avisos.appendChild(a);
    setTimeout(() => a.remove(), 12000);
  }

  return { alternar, abrir, cerrar, alVer, soltar, montar, estado: (codigo) => { const r = de(codigo); return r ? r.estado : 'libre'; } };
})();
