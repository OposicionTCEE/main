// GitHub en la app (main/APP.md §15): el estado de los cinco repositorios (main, temario, progreso, test, idiomas) frente a GitHub,
// en un punto de tres colores abajo del menú lateral y en Ajustes › General, y el botón «Sincronizar», que ejecuta el mismo script
// que la tarea de VS Code (main/scripts/sincronizar_todo.sh). Lo hace la envoltura con el git del Mac (TCEE.swift, clase GitMac).
//   verde: todo subido y bajado · ámbar: hay cambios por subir o por bajar · rojo: GitHub no responde o no te reconoce
//   gris: comprobando, o la app instalada es anterior a la 0.4 (no sabe de git)
// Cuándo mira: lo de este Mac (sin red) al abrir, cada 2 minutos y al volver a la app; GitHub (red) al abrir, cada 10 minutos,
// al volver a la app si hace más de 5, y después de sincronizar. Lo que dice Sincronizar sale en un aviso junto al punto.
// Ajustes › General: las cuentas vinculadas (GitHub: iniciar sesión desde la app con el código de GitHub, desde la 0.5; la envoltura
// guarda la sesión en el llavero y la renueva), los atajos de teclado (atajos.js) y Acerca de.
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
    cuenta: null,         // githubCuenta: {configurado, vinculada, login, nombre, avatar, caducada, clientId, flujo, codigo, url, flujoError}
    sinCuentaNativa: false,   // la app instalada no sabe vincular la cuenta (anterior a la 0.5)
    errorCuenta: '',      // lo que contestó la envoltura si falló el último botón de la cuenta
  };
  let sondeoCuenta = null;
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
      avisoSincronizar();
    } catch (e) {
      if (!tropiezo(e)) {
        st.informe = { cuando: Date.now(), fallo: e.codigo === 'ocupado' ? 'Ya se estaba sincronizando: espera a que termine.'
          : e.codigo === 'sin-respuesta' ? 'La sincronización no ha terminado en 11 minutos. Puede que siga en marcha: vuelve a comprobar en un rato.'
            : `No se ha podido sincronizar: ${e.message || e}` };
        avisoSincronizar();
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
          explicacion: `No ha aceptado la sesión en ${lista(caidos.map((r) => r.nombre))}. ${st.cuenta && st.cuenta.vinculada ? 'Mira en Ajustes › General si hay que volver a vincular la cuenta o darle acceso a OposicionTCEE.' : 'Vincula tu cuenta en Ajustes › General.'} ${resto}` }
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

  // ---------------------------------------------------------------- Ajustes › General: cuentas vinculadas y Acerca de
  async function leerCuenta() {
    if (!conPuente()) return;
    try {
      st.cuenta = await window.Nativo.pedir('githubCuenta', {}, 15000);
      st.sinCuentaNativa = false;
    } catch (e) { if (e.codigo === 'op') st.sinCuentaNativa = true; }
    // mientras se espera a GitHub, se mira cada 2 segundos si ya está (lo hace la envoltura: aquí solo se lee)
    const esperando = st.cuenta && st.cuenta.flujo === 'esperando';
    if (esperando && !sondeoCuenta) sondeoCuenta = setInterval(leerCuenta, 2000);
    if (!esperando && sondeoCuenta) {
      clearInterval(sondeoCuenta);
      sondeoCuenta = null;
      if (st.cuenta && st.cuenta.flujo === 'hecho') { leerLocal(); comprobar(); }
    }
    window.Ajustes.repintar('general');
  }

  async function accionCuenta(a) {
    st.errorCuenta = '';
    try {
      if (a === 'vincular') await window.Nativo.pedir('githubVincular', {}, 30000);
      else if (a === 'cancelar') await window.Nativo.pedir('githubCancelar', {}, 10000);
      else if (a === 'desvincular') { await window.Nativo.pedir('githubDesvincular', {}, 10000); comprobar(); }
    } catch (e) { st.errorCuenta = e.message || String(e); }   // se enseña hasta el siguiente botón (leerCuenta no lo borra)
    leerCuenta();
  }

  function filaGitHub() {
    const { fila } = window.Ajustes.piezas;
    const c = st.cuenta;
    const icono = `<span class="gh-cuenta-icono">${RAMA}</span>`;
    const titulo = `${icono}<span>GitHub</span>`;
    if (!conPuente()) return fila(titulo, 'Solo en la app.', '');
    if (st.viejo || st.sinCuentaNativa) {
      return fila(titulo, 'Para vincular tu cuenta desde la app, reinstálala (en VS Code, tarea «Instalar o actualizar la app TCEE»). Mientras, la app usa la sesión que VS Code dejó en este Mac.', '');
    }
    if (!c) return fila(titulo, 'Leyendo…', '');
    if (c.flujo === 'esperando' && c.codigo) {
      return `<div class="aj-fila aj-fila-ancha gh-vincular"><div class="aj-fila-texto"><span class="aj-fila-titulo">${titulo}</span></div>
        <p class="gh-vincular-texto">En la página de GitHub que se ha abierto, pega este código (ya está copiado: ⌘V), pulsa <b>Continue</b> y después <b>Authorize</b>. Si aparece OposicionTCEE con un botón <b>Grant</b>, púlsalo antes.</p>
        <p class="gh-codigo" aria-label="Código: ${esc(c.codigo)}">${esc(c.codigo)}</p>
        <p class="gh-vincular-botones"><a class="aj-boton" href="${esc(c.url || 'https://github.com/login/device')}" target="_blank" rel="noopener">Abrir GitHub otra vez</a>
          <button type="button" class="aj-boton" data-gh-cuenta="cancelar">Cancelar</button><span class="gh-esperando" role="status">Esperando a GitHub…</span></p></div>`;
    }
    if (c.vinculada) {
      const quien = c.nombre ? `${esc(c.nombre)} (@${esc(c.login)})` : `@${esc(c.login || '')}`;
      const avatar = /^https:\/\/avatars\.githubusercontent\.com\//.test(c.avatar || '') ? `<img class="gh-avatar" src="${esc(c.avatar)}" alt="">` : '';
      const sinAcceso = repos().some((x) => x.caido && tipoFallo(x.red.error) === 'sesion');
      const ayuda = c.caducada ? '<span class="gh-aviso-linea">La sesión ha caducado: vuelve a vincular la cuenta.</span>'
        : sinAcceso ? `GitHub no deja entrar a la app en OposicionTCEE. <a class="aj-enlace" href="https://github.com/settings/connections/applications/${esc(c.clientId || '')}" target="_blank" rel="noopener">Dale acceso en GitHub</a> (botón <i>Grant</i> junto a OposicionTCEE) y vuelve aquí.`
          : `Vinculada como ${quien}. La sesión se guarda en el llavero del Mac; si caduca, la app la renueva sola.`;
      return fila(`${avatar || icono}<span>GitHub</span>`, ayuda,
        `${c.caducada ? '<button type="button" class="aj-boton primario" data-gh-cuenta="vincular">Volver a vincular</button>' : ''}<button type="button" class="aj-boton" data-gh-cuenta="desvincular">Desvincular</button>`);
    }
    if (!c.configurado) {
      return fila(titulo, 'Sin vincular: la app usa, mientras, la sesión que VS Code dejó en este Mac. Para vincular tu cuenta aquí falta registrar la app en GitHub (un paso tuyo: pídele a Claude las instrucciones).', '');
    }
    const motivo = st.errorCuenta ? `${esc(st.errorCuenta)} ` : c.flujo === 'denegado' ? 'No se dio el permiso en GitHub. '
      : c.flujo === 'caducado' ? 'El código caducó antes de usarlo (dura 15 minutos). ' : c.flujo === 'error' && c.flujoError ? `${esc(c.flujoError)} ` : '';
    return fila(titulo, `${motivo}Sin vincular: la app usa, mientras, la sesión que VS Code dejó en este Mac.`,
      '<button type="button" class="aj-boton primario" data-gh-cuenta="vincular">Vincular cuenta</button>');
  }

  function pintarGeneral(cont) {
    const { grupo, fila } = window.Ajustes.piezas;
    if (!st.cuenta && conPuente() && !st.viejo && !st.sinCuentaNativa) leerCuenta();
    cont.innerHTML = grupo('Cuentas vinculadas', [filaGitHub()])
      + (window.Atajos ? window.Atajos.apartado() : '')
      + grupo('Acerca de', [
        fila('TCEE', st.app && st.app.version ? `Versión ${esc(st.app.version)}` : st.viejo ? 'Versión 0.3 o anterior' : conPuente() ? '' : 'Fuera de la app', ''),
        st.app && st.app.raiz ? fila('Carpeta', '', `<code class="aj-ruta">${esc(st.app.raiz)}</code>`) : '',
        fila('Qué cambia la app', 'Todavía no guarda cambios en tus temas. Solo escribe al sincronizar con GitHub (cuando lo pides, con el botón junto a OposicionTCEE), en tu calendario «TCEE» de iCloud, si lo enlazas, y en el llavero del Mac la sesión de GitHub, si vinculas tu cuenta.', ''),
      ]);
    cont.addEventListener('click', (ev) => {
      const b = ev.target.closest && ev.target.closest('[data-gh-cuenta]');
      if (b && !b.disabled) { b.disabled = true; accionCuenta(b.dataset.ghCuenta); }
      const a = ev.target.closest && ev.target.closest('[data-atajos="ver"]');
      if (a && window.Atajos) window.Atajos.abrir();
    });
  }
  // Sincronizar: una orden sin atajo de fábrica (se le puede poner uno en Ajustes › General › Atajos de teclado)
  window.Comandos.definir({ id: 'app.sincronizar', titulo: 'Sincronizar con GitHub', descripcion: 'Lo mismo que el botón junto a OposicionTCEE, abajo del menú: sube y baja los cinco repositorios.',
    seccion: 'General', donde: 'app', boton: '.gh-chip-sinc', puede: () => conPuente() && !st.viejo && !st.sincronizando, hacer: () => { sincronizar(); } });

  // ---------------------------------------------------------------- el aviso de Sincronizar, junto al punto del menú
  let avisoEl = null;
  let avisoReloj = null;
  function avisoSincronizar() {
    const i = st.informe;
    if (!i) return;
    let titulo = 'Sincronizado';
    let texto = '';
    let grave = false;
    if (i.fallo) { titulo = 'No se ha sincronizado'; texto = i.fallo; grave = true; } else {
      const r = i.resumen;
      if (r.sinConexion) { titulo = 'Sin conexión con GitHub'; texto = 'No se ha sincronizado nada. Tus cambios siguen guardados en este Mac.'; grave = true; } else {
        texto = `Subido: ${lista(r.subidos) || 'nada'}. Bajado: ${lista(r.actualizados) || 'nada'}.${r.actualizados.length ? ' Para verlo en la app, recárgala (⌘R).' : ''}`;
      }
      if (r.conflictos.length) {
        titulo = `Conflicto en ${lista(r.conflictos)}`;
        texto = `El mismo texto se cambió en GitHub y en tu Mac. No se ha tocado nada en ${r.conflictos.length === 1 ? 'ese repositorio' : 'esos repositorios'}. Pídele a Claude: «resuelve el conflicto de sincronización».`;
        grave = true;
      } else if (r.errores.length) {
        titulo = `No se pudo sincronizar ${lista(r.errores)}`;
        texto = r.detalles.join(' ') || 'Mira el informe.';
        grave = true;
      }
      if (r.faltaProgreso) texto += ' Falta la carpeta progreso: en VS Code, tarea «Descargar el temario (si falta)».';
    }
    const todo = i.fallo ? '' : `${i.salida}${i.error ? `\n${i.error}` : ''}`.trim();
    if (!avisoEl) { avisoEl = document.createElement('div'); document.body.appendChild(avisoEl); }
    clearTimeout(avisoReloj);
    avisoEl.className = `gh-aviso${grave ? ' grave' : ''}`;
    avisoEl.setAttribute('role', grave ? 'alert' : 'status');
    avisoEl.innerHTML = `<p class="gh-aviso-titulo">${esc(titulo)}</p><p class="gh-aviso-texto">${esc(texto)}</p>
      ${todo && grave ? `<details class="gh-salida"><summary>Ver el informe</summary><pre>${esc(todo)}</pre></details>` : ''}
      <button type="button" class="gh-aviso-cerrar" aria-label="Cerrar el aviso">×</button>`;
    avisoEl.querySelector('.gh-aviso-cerrar').addEventListener('click', () => { avisoEl.remove(); avisoEl = null; });
    if (!grave) avisoReloj = setTimeout(() => { if (avisoEl) { avisoEl.remove(); avisoEl = null; } }, 7000);
  }

  // ---------------------------------------------------------------- cuándo se mira
  function iniciar() {
    if (iniciado || !conPuente()) return;
    iniciado = true;
    info().then(() => leerLocal()).then(() => { leerCuenta(); setTimeout(comprobar, 1200); });   // lo de la red, un poco después: que la app arranque antes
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
