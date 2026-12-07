// Atajos de teclado (main/APP.md §19, 7/12/2026): en Ajustes › General, debajo de Cuentas vinculadas, una fila con cuántos hay y
// «Ver y editar…», que abre una ventana encima de Ajustes (Ajustes.encima, como las hojas de Ajustes del Sistema). En ella: un
// buscador de acciones (las órdenes declaradas y las de los botones, que salen solas del código: comandos.js) y, debajo, solo los
// atajos establecidos. Pulsar un atajo (o «Añadir atajo») espera una combinación: si no vale, lo dice; si choca con otra, pregunta
// si se la quita. Todo de prueba: los cambios viven en comandos.js, en memoria, y se pierden al recargar la app.
'use strict';
window.Atajos = (() => {
  const C = window.Comandos;
  const { esc } = window.Ajustes.piezas;
  const LUPA = '<svg viewBox="0 0 16 16" width="13" height="13" aria-hidden="true" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round"><circle cx="7" cy="7" r="4.6"/><path d="M10.4 10.4L14 14"/></svg>';
  const MENOS_DE = 40;   // resultados que se enseñan de una vez (con más, se pide afinar)

  // ---------------------------------------------------------------- en Ajustes › General
  /** La fila de General: cuántos atajos hay y el botón que abre la ventana (no se enseña ninguno aquí: decisión del usuario) */
  function apartado() {
    const { grupo, fila } = window.Ajustes.piezas;
    const n = C.establecidos().length;
    const m = C.nCambios();
    const ayuda = `${n} establecidos${m ? ` · ${m} ${m === 1 ? 'cambiado' : 'cambiados'}, de prueba` : ''}. Busca cualquier acción de la app y ponle la combinación que quieras.`;
    return grupo('Atajos de teclado', [fila('Atajos', esc(ayuda), '<button type="button" class="aj-boton" data-atajos="ver" aria-haspopup="dialog">Ver y editar…</button>')]);
  }
  C.escuchar(() => { if (window.Ajustes.visible('general')) window.Ajustes.repintar('general'); });

  // ---------------------------------------------------------------- la ventana
  let V = null;   // {cuerpo, q, porTeclas: combinación buscada o null, grabando: id o '#buscar', mensaje: {id, html}, hecho: id}

  function abrir() {
    window.Ajustes.encima({
      titulo: 'Atajos de teclado',
      clase: 'at-hoja',
      pintar(cuerpo) {
        V = { cuerpo, q: '', porTeclas: null, grabando: null, mensaje: null, hecho: null };
        cuerpo.innerHTML = `<div class="at">
            <div class="at-busca">
              <span class="at-lupa">${LUPA}</span>
              <input type="search" class="at-buscar" placeholder="Busca una acción: nueva clase, resaltar, ir a Cante…" aria-label="Buscar una acción" autocomplete="off" spellcheck="false" aria-controls="at-lista">
              <button type="button" class="at-por-teclas" data-at="porTeclas" aria-pressed="false" title="Buscar pulsando la combinación">Pulsar teclas</button>
            </div>
            <div class="at-lista" id="at-lista" aria-live="polite"></div>
            <footer class="at-pie"><p class="at-pie-nota"></p><button type="button" class="aj-boton" data-at="restaurarTodo">Restaurar todos</button></footer>
          </div>`;
        const buscar = cuerpo.querySelector('.at-buscar');
        buscar.addEventListener('input', () => { V.q = buscar.value; V.porTeclas = null; V.mensaje = null; pintar(); });
        buscar.addEventListener('keydown', (ev) => {
          if (ev.key === 'ArrowDown') { const b = cuerpo.querySelector('.at-combo'); if (b) { ev.preventDefault(); b.focus(); } }
        });
        cuerpo.addEventListener('click', clic);
        cuerpo.addEventListener('keydown', flechas);
        // pulsar en otro sitio mientras se espera una combinación la cancela (si no, lo que escribas iría a la combinación)
        cuerpo.addEventListener('mousedown', (ev) => {
          if (C.grabando() && !(ev.target.closest && ev.target.closest('.at-combo.grabando, .at-por-teclas'))) C.cancelarGrabacion();
        }, true);
        pintar();
        buscar.focus();
        C.descubrir().then(() => { if (V && V.cuerpo === cuerpo) pintar(); });
      },
      alEsc() {   // Esc: primero lo de dentro (un aviso, la búsqueda); después, la ventana
        if (!V) return false;
        if (V.mensaje) { V.mensaje = null; pintar(); return true; }
        if (V.q || V.porTeclas) {
          V.q = ''; V.porTeclas = null;
          const b = V.cuerpo.querySelector('.at-buscar');
          b.value = '';
          pintar();
          b.focus();
          return true;
        }
        return false;
      },
      alCerrar() { if (C.grabando()) C.cancelarGrabacion(); V = null; },
    });
  }
  C.escuchar(() => { if (V && !V.grabando) pintar(); });

  /** Dónde vale y qué hace, en una línea */
  function detalle(o) {
    const donde = o.esBoton ? `${o.seccion}${o.parte ? ` › ${o.parte}` : ''} · botón${o.ambiguo && o.accion ? ` «${o.accion}»` : ''}`
      : { app: 'En toda la app', editor: 'En el editor', escritura: 'Escribiendo en el editor' }[o.donde] || o.seccion;
    const fabrica = C.cambiado(o.id) && o.defecto ? ` · de fábrica, ${C.texto(o.defecto)}` : '';
    return `${donde}${fabrica}${o.descripcion ? ` — ${o.descripcion}` : ''}`;
  }

  function fila(o) {
    const a = C.atajo(o.id);
    const grabando = V.grabando === o.id;
    const bloqueada = o.menu && C.menuFijo();
    const cambiada = C.cambiado(o.id);
    const combo = grabando
      ? `<button type="button" class="at-combo grabando" data-at="cancelar" aria-label="Esperando la combinación para ${esc(o.titulo)}. Esc cancela">Pulsa la combinación…</button>`
      : a ? `<button type="button" class="at-combo" data-at="cambiar" ${bloqueada ? 'disabled' : ''} aria-label="Atajo de ${esc(o.titulo)}: ${esc(C.texto(a))}. Pulsa para cambiarlo"`
          + ` title="${bloqueada ? 'Del menú de la app: para cambiarlo, reinstala la app (0.7 o posterior)' : 'Cambiar el atajo'}">${esc(C.texto(a))}</button>`
        : `<button type="button" class="at-combo vacio" data-at="cambiar" aria-label="${esc(o.titulo)}: sin atajo. Pulsa para añadir uno">Añadir atajo</button>`;
    const extra = grabando || bloqueada ? ''
      : `${cambiada ? `<button type="button" class="at-mini" data-at="restaurar" title="Volver al de fábrica${o.defecto ? ` (${esc(C.texto(o.defecto))})` : ': sin atajo'}" aria-label="Volver al de fábrica">↺</button>` : ''}`
        + `${a ? `<button type="button" class="at-mini" data-at="quitar" title="Quitar el atajo" aria-label="Quitar el atajo de ${esc(o.titulo)}">✕</button>` : ''}`;
    const msg = V.mensaje && V.mensaje.id === o.id ? `<div class="at-msg${V.mensaje.tipo ? ` ${V.mensaje.tipo}` : ''}" role="alert">${V.mensaje.html}</div>` : '';
    const hecho = V.hecho === o.id ? ' hecho' : '';
    return `<div class="at-fila${cambiada ? ' cambiada' : ''}${grabando ? ' grabando' : ''}${hecho}" data-id="${esc(o.id)}">
        <div class="at-que"><span class="at-titulo">${esc(o.titulo)}${cambiada ? '<span class="at-prueba">cambiado, de prueba</span>' : ''}</span>
          <span class="at-detalle">${esc(detalle(o))}</span></div>
        <div class="at-tecla">${combo}${extra}</div>${msg}</div>`;
  }

  const caja = (os) => (os.length ? `<div class="at-caja">${os.map(fila).join('')}</div>` : '');

  function pintar() {
    if (!V) return;
    const lista = V.cuerpo.querySelector('.at-lista');
    const foco = document.activeElement && lista.contains(document.activeElement) ? document.activeElement.closest('.at-fila') : null;
    const idFoco = foco && foco.dataset.id;
    const y = lista.scrollTop;
    const porTeclas = V.cuerpo.querySelector('.at-por-teclas');
    porTeclas.setAttribute('aria-pressed', String(V.grabando === '#buscar' || !!V.porTeclas));
    porTeclas.textContent = V.grabando === '#buscar' ? 'Pulsa la combinación…' : V.porTeclas ? C.texto(V.porTeclas) : 'Pulsar teclas';
    let html = '';
    if (V.porTeclas) {
      const k = C.clave(V.porTeclas);
      const quienes = C.establecidos().filter((o) => C.clave(C.atajo(o.id)) === k);
      const fijas = C.fijas(V.porTeclas).map((f) => `${C.texto(V.porTeclas)} es «${f.titulo}» ${f.donde === 'temas' ? 'en Temas' : 'en el editor'} (fija: no es un atajo).`);
      const motivo = C.problema(V.porTeclas, null);
      html = `<h3 class="at-grupo">${esc(C.texto(V.porTeclas))}</h3>${caja(quienes)}`
        + (fijas.length ? `<p class="at-vacio">${esc(fijas.join(' '))}</p>` : '')
        + (!quienes.length && !fijas.length ? `<p class="at-vacio">${esc(motivo || `Nadie usa ${C.texto(V.porTeclas)}: está libre. Busca la acción por su nombre y pónsela.`)}</p>` : '');
    } else if (V.q.trim()) {
      const r = C.buscar(V.q);
      html = `<h3 class="at-grupo">Acciones<span class="at-cuenta">${r.length}</span></h3>`
        + (r.length ? caja(r.slice(0, MENOS_DE)) + (r.length > MENOS_DE ? `<p class="at-vacio">Y ${r.length - MENOS_DE} más: escribe algo más concreto.</p>` : '')
          : `<p class="at-vacio">Ninguna acción con «${esc(V.q.trim())}». Prueba con lo que dice el botón (Nueva clase, Corregir…) o con la sección (Cante, Idiomas…).</p>`);
    } else {
      const xs = C.establecidos();
      const grupos = [];
      for (const o of xs) {
        if (!grupos.length || grupos[grupos.length - 1][0] !== o.seccion) grupos.push([o.seccion, []]);
        grupos[grupos.length - 1][1].push(o);
      }
      html = grupos.map(([g, os]) => `<h3 class="at-grupo">${esc(g)}</h3>${caja(os)}`).join('');
      if (!xs.length) html = '<p class="at-vacio">No hay ningún atajo. Busca una acción y ponle uno.</p>';
      html = `<p class="at-intro">Los atajos establecidos. Para ponérselo a otra acción, búscala arriba: salen todas las de la app, también los botones de cada pantalla.</p>${html}`;
    }
    lista.innerHTML = html;
    lista.scrollTop = y;
    const m = C.nCambios();
    V.cuerpo.querySelector('.at-pie-nota').textContent = `${m ? `${m} ${m === 1 ? 'cambiado' : 'cambiados'}. ` : ''}De prueba: los cambios se pierden al recargar la app o al cerrarla.`
      + (C.menuFijo() ? ' Los del menú de la app (Ajustes, menú lateral, recargar) se cambian con la versión 0.7: reinstálala.' : '');
    V.cuerpo.querySelector('[data-at="restaurarTodo"]').disabled = !m;
    if (idFoco) {
      const b = lista.querySelector(`.at-fila[data-id="${CSS.escape(idFoco)}"] .at-combo`);
      if (b) b.focus({ preventScroll: true });
    }
  }

  // ---------------------------------------------------------------- grabar una combinación
  function grabarPara(id) {
    V.mensaje = null;
    V.hecho = null;
    V.grabando = id;
    pintar();
    const b = V.cuerpo.querySelector(`.at-fila[data-id="${CSS.escape(id)}"] .at-combo`);
    if (b) b.focus({ preventScroll: true });
    C.grabar({
      alModificadores(ev) {
        const z = V && V.cuerpo.querySelector('.at-combo.grabando');
        if (!z) return;
        const s = `${ev.ctrlKey ? '⌃' : ''}${ev.altKey ? '⌥' : ''}${ev.shiftKey ? '⇧' : ''}${ev.metaKey ? '⌘' : ''}`;
        z.textContent = s ? `${s}…` : 'Pulsa la combinación…';
      },
      alCancelar() { if (!V) return; V.grabando = null; pintar(); },
      alGrabar(c) { if (!V) return; V.grabando = null; proponer(id, c); },
    });
  }
  /** Con la combinación pulsada: si no vale, se dice; si choca, se pregunta; si no, se pone */
  function proponer(id, c) {
    const o = C.orden(id);
    const malo = C.problema(c, id);
    if (malo) { V.mensaje = { id, tipo: 'error', html: esc(malo) }; pintar(); return; }
    const choques = C.conflictos(c, id);
    const fija = choques.find((x) => x.fija);
    if (fija) { V.mensaje = { id, tipo: 'error', html: `${esc(C.texto(c))} ya es «${esc(fija.titulo)}» ${fija.donde === 'temas' ? 'en Temas' : 'en el editor'} y eso no se cambia.` }; pintar(); return; }
    if (choques.length) {
      V.mensaje = { id, c, html: `${esc(C.texto(c))} ya es ${choques.map((x) => `«${esc(x.titulo)}» (${esc(x.seccion)})`).join(' y ')}. ¿Se lo quitas para ponérselo a «${esc(o.titulo)}»?`
        + ' <span class="at-msg-botones"><button type="button" class="aj-boton primario" data-at="sustituir">Sustituir</button><button type="button" class="aj-boton" data-at="noSustituir">Cancelar</button></span>' };
      pintar();
      const b = V.cuerpo.querySelector('[data-at="sustituir"]');
      if (b) b.focus({ preventScroll: true });
      return;
    }
    poner(id, c);
  }
  function poner(id, c) {
    C.asignar(id, c);
    const aviso = C.avisoAlt(c);
    V.mensaje = aviso ? { id, tipo: 'aviso', html: esc(aviso) } : null;
    V.hecho = id;
    pintar();
    const b = V.cuerpo.querySelector(`.at-fila[data-id="${CSS.escape(id)}"] .at-combo`);
    if (b) b.focus({ preventScroll: true });
    setTimeout(() => { if (V && V.hecho === id) { V.hecho = null; const f = V.cuerpo.querySelector('.at-fila.hecho'); if (f) f.classList.remove('hecho'); } }, 1200);
  }

  // ---------------------------------------------------------------- clics y teclas de la ventana
  function clic(ev) {
    const b = ev.target.closest && ev.target.closest('[data-at]');
    if (!b || !V) return;
    const filaEl = b.closest('.at-fila');
    const id = filaEl && filaEl.dataset.id;
    const que = b.dataset.at;
    if (que === 'porTeclas') {
      if (V.grabando === '#buscar') { C.cancelarGrabacion(); return; }
      if (V.porTeclas) { V.porTeclas = null; pintar(); return; }
      V.grabando = '#buscar';
      V.mensaje = null;
      pintar();
      C.grabar({
        alCancelar() { if (V) { V.grabando = null; pintar(); } },
        alGrabar(c) { if (!V) return; V.grabando = null; V.porTeclas = c; V.q = ''; V.cuerpo.querySelector('.at-buscar').value = ''; pintar(); },
      });
      return;
    }
    if (que === 'restaurarTodo') { C.restaurarTodo(); V.mensaje = null; pintar(); return; }
    if (!id) return;
    if (que === 'cambiar') { if (C.grabando()) C.cancelarGrabacion(); grabarPara(id); return; }
    if (que === 'cancelar') { C.cancelarGrabacion(); return; }
    if (que === 'quitar') { C.asignar(id, null); V.mensaje = null; pintar(); return; }
    if (que === 'restaurar') {
      const o = C.orden(id);
      const choques = o.defecto ? C.conflictos(o.defecto, id).filter((x) => !x.fija) : [];
      if (choques.length) {
        V.mensaje = { id, c: o.defecto, restaurar: true, html: `${esc(C.texto(o.defecto))} lo tiene ahora ${choques.map((x) => `«${esc(x.titulo)}»`).join(' y ')}. ¿Se lo quitas?`
          + ' <span class="at-msg-botones"><button type="button" class="aj-boton primario" data-at="sustituir">Sustituir</button><button type="button" class="aj-boton" data-at="noSustituir">Cancelar</button></span>' };
        pintar();
        return;
      }
      C.restaurar(id);
      V.mensaje = null;
      pintar();
      return;
    }
    if (que === 'sustituir' && V.mensaje && V.mensaje.id === id) {
      const m = V.mensaje;
      if (m.restaurar) { C.restaurar(id); V.mensaje = null; pintar(); } else poner(id, m.c);
      return;
    }
    if (que === 'noSustituir') { V.mensaje = null; pintar(); }
  }
  /** ↑ ↓ de un atajo a otro (y de la lista al buscador) */
  function flechas(ev) {
    if (ev.key !== 'ArrowDown' && ev.key !== 'ArrowUp') return;
    const actual = ev.target.closest && ev.target.closest('.at-combo');
    if (!actual) return;
    const todos = [...V.cuerpo.querySelectorAll('.at-combo:not(:disabled)')];
    const i = todos.indexOf(actual) + (ev.key === 'ArrowDown' ? 1 : -1);
    ev.preventDefault();
    if (i < 0) V.cuerpo.querySelector('.at-buscar').focus();
    else if (todos[i]) todos[i].focus();
  }

  return { apartado, abrir };
})();
