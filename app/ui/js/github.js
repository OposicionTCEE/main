// GitHub en la app (main/APP.md §15): el estado de los cinco repositorios (main, temario, progreso, test, idiomas) frente a GitHub,
// en un punto de tres colores abajo del menú lateral y en Ajustes › General, y el botón «Sincronizar», que ejecuta el mismo script
// que la tarea de VS Code (main/scripts/sincronizar_todo.sh). Lo hace la envoltura con el git del Mac (TCEE.swift, clase GitMac).
//   verde: todo subido y bajado · ámbar: hay cambios por subir o por bajar · rojo: GitHub no responde o no te reconoce
//   gris: comprobando, o la app instalada es anterior a la 0.4 (no sabe de git)
// Cuándo mira: lo de este Mac (sin red) al abrir, cada 2 minutos y al volver a la app; GitHub (red) al abrir, cada 10 minutos,
// al volver a la app si hace más de 5, y después de sincronizar.
'use strict';
window.GitHub = (() => {
  const { esc } = window.Ajustes.piezas;
  const ORGANIZACION = 'OposicionTCEE';
  const REPOS = [
    ['temario', 'Los temas'],
    ['main', 'Herramientas, guías y la app'],
    ['progreso', 'Tu progreso, calendarios y cantes (privado)'],
    ['test', 'Banco de preguntas del test'],
    ['idiomas', 'Paquete de idiomas (solo se baja)'],
  ];
  const SOLO_BAJA = new Set(['idiomas']);
  const trazo = (d, clase = 'icono') => `<svg class="${clase}" viewBox="0 0 24 24" aria-hidden="true" fill="none" stroke="currentColor" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round">${d}</svg>`;
  /** Una rama (icono neutro: no es el logotipo de GitHub) */
  const RAMA = trazo('<circle cx="7" cy="5.5" r="2.2"/><circle cx="7" cy="18.5" r="2.2"/><circle cx="17" cy="7.5" r="2.2"/><path d="M7 7.7v8.6"/><path d="M17 9.7c0 4.3-4.4 4.6-8.6 7.1"/>');
  const SINC = trazo('<path d="M19.5 8.6A8 8 0 0 0 5.2 7.5"/><path d="M4.5 4v4h4"/><path d="M4.5 15.4a8 8 0 0 0 14.3 1.1"/><path d="M19.5 20v-4h-4"/>', 'icono gh-sinc-icono');

  const st = {
    app: null,            // {version, raiz} (op «info»)
    viejo: false,         // la app instalada no sabe de git (anterior a la 0.4)
    local: null,          // gitEstado: {repos: [{nombre, existe, rama, porSubir, porBajar, sinGuardar, url, ultimo, error?}], usuario}
    cuandoLocal: 0,
    red: null,            // gitRemoto: {repos: [{nombre, conectado, error?, porSubir, porBajar}]}
    cuandoRed: 0,
    comprobando: false,
    sincronizando: false,
    informe: null,        // la última sincronización: {cuando, codigo, salida, error, resumen} o {cuando, fallo}
    errorLocal: null,
  };
  let chip = null;
  let iniciado = false;

  const conPuente = () => !!(window.Nativo && window.Nativo.disponible());

  // ---------------------------------------------------------------- lo que se pide a la envoltura
  function tropiezo(e) {
    if (e && e.codigo === 'op') { st.viejo = true; return true; }
    return false;
  }

  async function info() {
    try { st.app = await window.Nativo.pedir('info', {}, 10000); } catch (e) { tropiezo(e); }
    avisar();
  }

  async function leerLocal() {
    if (!conPuente() || st.viejo) return;
    try {
      st.local = await window.Nativo.pedir('gitEstado', {}, 60000);
      st.cuandoLocal = Date.now();
      st.errorLocal = null;
    } catch (e) { if (!tropiezo(e)) st.errorLocal = e.message || String(e); }
    avisar();
  }

  async function comprobar() {
    if (!conPuente() || st.viejo || st.comprobando) return;
    st.comprobando = true;
    avisar();
    try {
      st.red = await window.Nativo.pedir('gitRemoto', {}, 150000);
      st.cuandoRed = Date.now();
    } catch (e) {
      if (!tropiezo(e)) { st.red = { repos: REPOS.map(([nombre]) => ({ nombre, conectado: false, error: e.message || String(e) })) }; st.cuandoRed = Date.now(); }
    }
    st.comprobando = false;
    avisar();
  }

  async function sincronizar() {
    if (!conPuente() || st.viejo || st.sincronizando) return;
    st.sincronizando = true;
    avisar();
    try {
      const r = await window.Nativo.pedir('gitSincronizar', {}, 11 * 60 * 1000);
      st.informe = { cuando: Date.now(), codigo: r.codigo, salida: r.salida || '', error: r.error || '', resumen: leerInforme(r.salida || '') };
    } catch (e) {
      if (!tropiezo(e)) {
        st.informe = { cuando: Date.now(), fallo: e.codigo === 'ocupado' ? 'Ya se estaba sincronizando: espera a que termine.'
          : e.codigo === 'sin-respuesta' ? 'La sincronización no ha terminado en 11 minutos. Puede que siga en marcha: vuelve a comprobar en un rato.'
            : `No se ha podido sincronizar: ${e.message || e}` };
      }
    }
    st.sincronizando = false;
    avisar();
    await leerLocal();
    await comprobar();
  }

  /** El informe del script (sincronizar_todo.sh), en partes */
  function leerInforme(salida) {
    const lineas = String(salida).split('\n');
    const valor = (re) => { for (const l of lineas) { const m = re.exec(l); if (m) return m[1].trim(); } return null; };
    const lista = (v) => (!v || v === 'nada' ? [] : v.split(/\s+(?=[^(\s])/).filter(Boolean));
    return {
      sinConexion: /^Sin conexión con GitHub/m.test(salida),
      terminado: valor(/Sincronización terminada \(([^)]*)\)/),
      subidos: lista(valor(/Subidos a GitHub:\s*(.*)$/)),
      actualizados: lista(valor(/Actualizados desde GitHub:\s*(.*)$/)),
      conflictos: lista(valor(/conflicto en (.*)$/)),
      errores: lista(valor(/No se pudo sincronizar:\s*(.*)$/)),
      detalles: lineas.filter((l) => /^\s+· /.test(l)).map((l) => l.replace(/^\s+· /, '')),
      faltaProgreso: /falta la carpeta progreso/.test(salida),
    };
  }

  // ---------------------------------------------------------------- el estado, en tres colores
  /** Qué clase de fallo dice git: la sesión (contraseña, permiso) o la red */
  function tipoFallo(texto) {
    const t = String(texto || '');
    if (/authentication|could not read (username|password)|terminal prompts disabled|returned error: 40[13]|repository not found|permission denied|invalid (username|credentials)|access denied/i.test(t)) return 'sesion';
    return 'red';
  }

  /** Cada repositorio con lo de este Mac y lo de GitHub juntos */
  function repos() {
    const loc = new Map(((st.local && st.local.repos) || []).map((r) => [r.nombre, r]));
    const red = new Map(((st.red && st.red.repos) || []).map((r) => [r.nombre, r]));
    return REPOS.map(([nombre, que]) => {
      const l = loc.get(nombre) || null;
      const g = red.get(nombre) || null;
      const existe = l ? l.existe !== false : !!g;
      // por subir: lo guardado que GitHub no tiene (según lo que se bajó por última vez, que se pone al día al subir) y lo sin guardar
      const guardados = l && typeof l.porSubir === 'number' ? l.porSubir : g && g.porSubir > 0 ? g.porSubir : 0;
      const sinGuardar = (l && l.sinGuardar) || 0;
      const porSubir = SOLO_BAJA.has(nombre) ? 0 : guardados + sinGuardar;
      const porBajar = !!((g && g.porBajar) || (l && l.porBajar > 0));
      return { nombre, que, existe, local: l, red: g, porSubir, guardados, sinGuardar, porBajar, caido: !!(g && g.conectado === false) };
    });
  }

  const cambios = (n) => `${n} ${n === 1 ? 'cambio' : 'cambios'}`;

  /** {color, estado (corto), titulo (largo), explicacion} */
  function resumen() {
    if (!conPuente()) return { color: 'gris', estado: 'Solo en la app', titulo: 'GitHub solo se ve en la app', explicacion: 'En un navegador no hay git.' };
    if (st.viejo) {
      return { color: 'gris', estado: 'Reinstala la app', titulo: 'La app instalada no sabe de GitHub',
        explicacion: 'Es anterior a la 0.4. En VS Code, ejecuta la tarea «Instalar o actualizar la app TCEE» y vuelve a abrirla.' };
    }
    const rs = repos().filter((r) => r.existe);
    const subir = rs.reduce((n, r) => n + r.porSubir, 0);
    const bajar = rs.filter((r) => r.porBajar);
    const caidos = rs.filter((r) => r.caido);
    const inf = st.informe && st.informe.resumen;
    const conAvisos = inf && (inf.conflictos.length || inf.errores.length);
    const resto = subir && bajar.length ? `Y hay ${cambios(subir)} por subir y cambios en GitHub por bajar.`
      : subir ? `Y hay ${cambios(subir)} de este Mac sin subir.` : bajar.length ? 'Y GitHub tiene cambios que aún no están aquí.' : '';
    if (st.sincronizando) return { color: 'sinc', estado: 'Sincronizando…', titulo: 'Sincronizando con GitHub…', explicacion: 'Guarda lo pendiente, baja lo de GitHub y sube lo tuyo. Suele tardar menos de un minuto.' };
    if (caidos.length) {
      const sesion = caidos.some((r) => tipoFallo(r.red.error) === 'sesion');
      return sesion
        ? { color: 'rojo', estado: 'GitHub no te reconoce', titulo: 'GitHub no te reconoce desde la app',
          explicacion: `No ha aceptado tu sesión en ${lista(caidos.map((r) => r.nombre))}. Sincroniza una vez desde VS Code (tarea «Sincronizar»): el Mac guarda la sesión y la app la usa después. Si sigue en rojo, pídele a Claude que lo mire. ${resto}` }
        : { color: 'rojo', estado: 'Sin conexión con GitHub', titulo: 'Sin conexión con GitHub',
          explicacion: `Tus cambios siguen guardados en este Mac; se subirán al sincronizar cuando vuelva la conexión. ${resto}` };
    }
    if (subir || bajar.length) {
      const estado = conAvisos ? (inf.conflictos.length ? 'Conflicto al sincronizar' : 'Error al sincronizar')
        : subir && bajar.length ? 'Por subir y bajar' : subir ? `${cambios(subir)} sin subir` : 'Hay cambios en GitHub';
      const titulo = subir && bajar.length ? `${cambios(subir)} por subir y cambios en GitHub por bajar`
        : subir ? `${cambios(subir)} de este Mac sin subir a GitHub` : 'GitHub tiene cambios que aún no están aquí';
      return { color: 'ambar', estado, titulo, explicacion: 'Sincroniza para subir lo tuyo y bajar lo de GitHub.' };
    }
    if (!st.red) return { color: 'gris', estado: 'Comprobando…', titulo: 'Comprobando GitHub…', explicacion: '' };
    return { color: 'verde', estado: 'Al día con GitHub', titulo: 'Al día con GitHub', explicacion: 'Todo lo de este Mac está en GitHub, y lo de GitHub, aquí.' };
  }

  function lista(xs) {
    const l = xs.filter(Boolean);
    return l.length <= 1 ? (l[0] || '') : `${l.slice(0, -1).join(', ')} y ${l[l.length - 1]}`;
  }

  function hace(t) {
    if (!t) return '';
    const m = Math.round((Date.now() - t) / 60000);
    if (m < 1) return 'hace un momento';
    if (m < 60) return `hace ${m} min`;
    const d = new Date(t);
    const hoy = new Date();
    const hora = d.toLocaleTimeString('es-ES', { hour: '2-digit', minute: '2-digit' });
    if (d.toDateString() === hoy.toDateString()) return `hoy a las ${hora}`;
    const ayer = new Date(hoy.getFullYear(), hoy.getMonth(), hoy.getDate() - 1);
    if (d.toDateString() === ayer.toDateString()) return `ayer a las ${hora}`;
    return `el ${d.toLocaleDateString('es-ES', { day: 'numeric', month: 'long' })} a las ${hora}`;
  }

  // ---------------------------------------------------------------- el punto del menú lateral
  function montar(hueco) {
    chip = hueco;
    if (!chip) return;
    chip.addEventListener('click', (ev) => {
      const t = ev.target.closest && ev.target.closest('button');
      if (!t) return;
      if (t.classList.contains('gh-chip-sinc')) sincronizar();
      else window.Ajustes.abrir('general');
    });
    pintarChip();
    iniciar();
  }

  function pintarChip() {
    if (!chip) return;
    if (!conPuente()) { chip.hidden = true; return; }
    chip.hidden = false;
    const r = resumen();
    const puede = !st.viejo && !st.sincronizando;
    chip.className = `gh-chip gh-${r.color}${st.sincronizando ? ' gh-sincronizando' : ''}${st.comprobando ? ' gh-comprobando' : ''}`;
    chip.innerHTML = `<button type="button" class="gh-chip-abrir" title="${esc(`${r.titulo}. ${r.explicacion}`.trim())}" aria-label="GitHub, ${esc(ORGANIZACION)}: ${esc(r.estado)}. Abrir los ajustes de GitHub">`
      + `<span class="gh-chip-icono">${RAMA}<i class="gh-punto" aria-hidden="true"></i></span>`
      + `<span class="gh-chip-textos"><span class="gh-chip-nombre">${esc(ORGANIZACION)}</span><span class="gh-chip-estado">${esc(r.estado)}</span></span></button>`
      + `<button type="button" class="gh-chip-sinc" ${puede ? '' : 'disabled'} title="Sincronizar con GitHub" aria-label="Sincronizar con GitHub">${SINC}</button>`;
  }

  function avisar() {
    pintarChip();
    window.Ajustes.repintar('general');
  }

  // ---------------------------------------------------------------- Ajustes › General
  function pintarGeneral(cont) {
    const { grupo, fila } = window.Ajustes.piezas;
    const r = resumen();
    const puede = conPuente() && !st.viejo;
    const comprobado = st.comprobando ? 'Comprobando ahora…' : st.cuandoRed ? `Comprobado ${hace(st.cuandoRed)}.` : '';
    const estado = `<div class="gh-estado gh-${r.color}${st.sincronizando ? ' gh-sincronizando' : ''}" role="status">
        <span class="gh-estado-punto" aria-hidden="true"></span>
        <div class="gh-estado-texto"><p class="gh-estado-titulo">${esc(r.titulo)}</p>
          ${r.explicacion ? `<p class="gh-estado-ayuda">${esc(r.explicacion)}</p>` : ''}
          ${comprobado ? `<p class="gh-estado-cuando">${esc(comprobado)}</p>` : ''}</div>
        ${puede ? `<div class="gh-estado-botones">
          <button type="button" class="aj-boton" data-gh="comprobar" ${st.comprobando || st.sincronizando ? 'disabled' : ''}>Comprobar ahora</button>
          <button type="button" class="aj-boton primario" data-gh="sincronizar" ${st.sincronizando ? 'disabled' : ''}>${st.sincronizando ? 'Sincronizando…' : 'Sincronizar'}</button></div>` : ''}
      </div>`;
    const filas = puede ? repos().map((x) => fila(`<span class="gh-repo">${esc(x.nombre)}</span>`, esc(x.que), estadoRepo(x))) : [];
    const cuenta = [
      fila('Organización', '', `<a class="aj-enlace" href="https://github.com/${ORGANIZACION}" target="_blank" rel="noopener">${ORGANIZACION}</a>`),
      st.local && st.local.usuario ? fila('Tus cambios se firman como', 'El nombre de git de este Mac: en el historial de un tema eres «Tú».', esc(st.local.usuario)) : '',
    ];
    cont.innerHTML = `${estado}
      ${puede ? grupo('Repositorios', filas, 'Ámbar: hay cambios en este Mac que no están en GitHub (también sin guardar) o al revés. El paquete de idiomas solo se baja.') : ''}
      ${informeHtml()}
      ${puede ? grupo('Cuenta', cuenta) : ''}
      ${grupo('Acerca de', [
        fila('TCEE', st.app && st.app.version ? `Versión ${esc(st.app.version)}` : st.viejo ? 'Versión 0.3 o anterior' : conPuente() ? '' : 'Fuera de la app', ''),
        st.app && st.app.raiz ? fila('Carpeta', '', `<code class="aj-ruta">${esc(st.app.raiz)}</code>`) : '',
        fila('Qué cambia la app', 'Todavía no guarda cambios en tus temas. Solo escribe al sincronizar (cuando lo pides) y en tu calendario «TCEE» de iCloud, si lo enlazas.', ''),
      ])}`;
    cont.addEventListener('click', (ev) => {
      const b = ev.target.closest && ev.target.closest('[data-gh]');
      if (!b || b.disabled) return;
      if (b.dataset.gh === 'comprobar') { leerLocal(); comprobar(); } else if (b.dataset.gh === 'sincronizar') sincronizar();
    });
  }

  function estadoRepo(x) {
    let color = 'verde';
    let texto = 'Al día';
    if (!x.existe) { color = 'gris'; texto = 'No está en este Mac'; } else if (x.caido) {
      color = 'rojo';
      texto = tipoFallo(x.red.error) === 'sesion' ? 'No te reconoce' : 'Sin conexión';
    } else if (x.porSubir || x.porBajar) {
      color = 'ambar';
      const partes = [];
      if (x.porSubir) partes.push(`${cambios(x.porSubir)} por subir`);
      if (x.porBajar) partes.push('cambios por bajar');
      texto = partes.join(' y ');
    } else if (!x.red) { color = 'gris'; texto = 'Comprobando…'; }
    const titulo = x.caido && x.red.error ? ` title="${esc(x.red.error)}"` : x.sinGuardar ? ` title="${esc(`${x.guardados} guardados y ${x.sinGuardar} ficheros sin guardar`)}"` : '';
    return `<span class="gh-repo-estado gh-${color}"${titulo}><i aria-hidden="true"></i>${esc(texto)}</span>`;
  }

  function informeHtml() {
    const i = st.informe;
    if (!i) return '';
    const cuando = `Última sincronización: ${hace(i.cuando)}`;
    if (i.fallo) return `<section class="aj-apartado"><h3 class="aj-titulo">${esc(cuando)}</h3><p class="aj-aviso">${esc(i.fallo)}</p></section>`;
    const r = i.resumen;
    const partes = [];
    if (r.sinConexion) partes.push('<p>Sin conexión con GitHub: no se ha sincronizado nada. Tus cambios siguen guardados en este Mac.</p>');
    else {
      partes.push(`<p>Subido: ${esc(lista(r.subidos) || 'nada')}. Bajado: ${esc(lista(r.actualizados) || 'nada')}.</p>`);
      if (r.actualizados.length) partes.push('<p class="aj-nota">Para ver en la app lo que se ha bajado, recárgala (⌘R).</p>');
    }
    if (r.conflictos.length) {
      partes.push(`<p class="aj-aviso">Conflicto en ${esc(lista(r.conflictos))}: el mismo texto se cambió en GitHub y en tu Mac. No se ha tocado nada en ese repositorio. Pídele a Claude: «resuelve el conflicto de sincronización».</p>`);
    }
    if (r.errores.length) {
      partes.push(`<p class="aj-aviso">No se pudo sincronizar ${esc(lista(r.errores))}.</p>${r.detalles.length ? `<ul class="gh-detalles">${r.detalles.map((d) => `<li>${esc(d)}</li>`).join('')}</ul>` : ''}`);
    }
    if (r.faltaProgreso) partes.push('<p class="aj-nota">Falta la carpeta progreso: ejecuta en VS Code la tarea «Descargar el temario (si falta)».</p>');
    const todo = `${i.salida}${i.error ? `\n${i.error}` : ''}`.trim();
    return `<section class="aj-apartado"><h3 class="aj-titulo">${esc(cuando)}</h3><div class="gh-informe">${partes.join('')}
      ${todo ? `<details class="gh-salida"><summary>Ver el informe completo</summary><pre>${esc(todo)}</pre></details>` : ''}</div></section>`;
  }

  // ---------------------------------------------------------------- cuándo se mira
  function iniciar() {
    if (iniciado || !conPuente()) return;
    iniciado = true;
    info().then(() => leerLocal()).then(() => setTimeout(comprobar, 1200));   // lo de la red, un poco después: que la app arranque antes
    setInterval(() => { if (!document.hidden) leerLocal(); }, 2 * 60 * 1000);
    setInterval(() => { if (!document.hidden) comprobar(); }, 10 * 60 * 1000);
    const alVolver = () => {
      if (document.hidden) return;
      leerLocal();
      if (Date.now() - st.cuandoRed > 5 * 60 * 1000) comprobar();
    };
    window.addEventListener('focus', alVolver);
    document.addEventListener('visibilitychange', alVolver);
    setInterval(() => { if (chip && !document.hidden) pintarChip(); }, 60 * 1000);   // «hace N min» al día
  }

  window.Ajustes.registrar('general', { titulo: 'General', orden: 0, icono: window.Ajustes.RUEDA, pintar: (cont) => { iniciar(); pintarGeneral(cont); } });

  return {
    montar, sincronizar, comprobar, resumen,
    /** El nombre con el que firma este Mac (para «Tú» en el historial de un tema); null si aún no se sabe */
    usuario: () => (st.local && st.local.usuario) || null,
    estado: () => st,
  };
})();
