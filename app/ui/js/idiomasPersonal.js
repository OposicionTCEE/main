// Pantalla Idiomas, lo personal (main/APP.md §14): subrayados y notas en las fichas, la barra al seleccionar un texto, Mi diccionario
// (con su diálogo de alta), el diccionario bilingüe (cajón a la derecha), la Libreta y los Ajustes. Lo mismo que el panel
// (main/extension/media/idiomas.js), con la búsqueda y las definiciones de idiomasPanel.js tal cual (A.Motor). Todo lo que se cambia
// es DE PRUEBA: va a A.PR (anotaciones, miDicc, perfil) y no se guarda.
// Direcciones: #idiomas?vista=diccionario · #idiomas?vista=libreta. Los Ajustes, en la ventana de Ajustes (pestaña Idiomas)
'use strict';
window.IdiomasPersonal = {
  crear(A) {
    const { esc, ui } = A;
    A.textos({
      en: {
        'Cambios de prueba: no se guardan.': 'Test changes: they are not saved.',
        'Ajustes guardados (de prueba).': 'Settings saved (test).',
        'Las herramientas locales (LanguageTool, el modelo local, las voces de Piper, ffmpeg y whisper) son del panel de VS Code: la app aún no las usa.': 'The local tools (LanguageTool, the local model, the Piper voices, ffmpeg and whisper) belong to the VS Code panel: the app does not use them yet.',
        'Crear y eliminar perfiles sigue en VS Code.': 'Creating and deleting profiles is still in VS Code.',
        'Cargando el diccionario… La primera búsqueda tarda unos segundos.': 'Loading the dictionary… The first search takes a few seconds.',
        'Entrada borrada (de prueba).': 'Entry deleted (test).',
        'Anotación de prueba: no se guarda.': 'Test note: it is not saved.',
        'Descartar cambios': 'Discard changes',
      },
      fr: {
        'Cambios de prueba: no se guardan.': 'Modifications d’essai : elles ne sont pas enregistrées.',
        'Ajustes guardados (de prueba).': 'Réglages enregistrés (à l’essai).',
        'Las herramientas locales (LanguageTool, el modelo local, las voces de Piper, ffmpeg y whisper) son del panel de VS Code: la app aún no las usa.': 'Les outils locaux (LanguageTool, le modèle local, les voix Piper, ffmpeg et whisper) appartiennent au panneau de VS Code : l’app ne les utilise pas encore.',
        'Crear y eliminar perfiles sigue en VS Code.': 'Créer et supprimer des profils reste dans VS Code.',
        'Cargando el diccionario… La primera búsqueda tarda unos segundos.': 'Chargement du dictionnaire… La première recherche prend quelques secondes.',
        'Entrada borrada (de prueba).': 'Entrée supprimée (à l’essai).',
        'Anotación de prueba: no se guarda.': 'Annotation d’essai : elle n’est pas enregistrée.',
        'Descartar cambios': 'Annuler les modifications',
      },
    });
    const principal = () => A.principal();
    const subEs = (t) => (!t ? '' : A.idiomaUI() === 'es' ? esc(t) : `${A.btnEs()}${A.ocultaEs(t)}`);
    const subTit = (t) => (A.idiomaUI() === 'es' ? subEs(t) : '');

    // ================================================================ subrayados y recuadros de nota sobre una ficha
    // Cada marca: {id, k (bloque con data-k), inicio, cita, color, caja (recuadro visible), nota}; en anotaciones.json del perfil.
    const COLORES = [['amarillo', 'Subrayar en amarillo'], ['verde', 'Subrayar en verde'], ['azul', 'Subrayar en azul'], ['rosa', 'Subrayar en rosa']];
    const anotDe = (id) => { const a = A.anotaciones()[id] || {}; return { texto: a.texto || '', marcas: (a.marcas || []).map((m) => ({ ...m })) }; };
    function guardarAnot(id, a) {
      const todas = { ...A.anotaciones() };
      if (a.texto || a.marcas.length) todas[id] = { ...a, fecha: new Date().toISOString() }; else delete todas[id];
      A.PR.anotaciones = todas;
      A.ponerBandaPrueba();
    }
    /** Nodos de texto de un bloque, sin los recuadros, botones ni campos de escritura */
    function nodosTexto(el) {
      const w = document.createTreeWalker(el, NodeFilter.SHOW_TEXT, { acceptNode: (n) => (n.parentElement.closest('.idi-recuadro, textarea, button, .idi-barra-marca') ? NodeFilter.FILTER_REJECT : NodeFilter.FILTER_ACCEPT) });
      const xs = []; let n; while ((n = w.nextNode())) xs.push(n); return xs;
    }
    const textoDe = (el) => nodosTexto(el).map((n) => n.data).join('');
    /** Envuelve en <mark> el tramo [a, b) del texto del bloque, aunque cruce varios nodos */
    function envolver(el, a, b, m) {
      let pos = 0;
      for (const n of nodosTexto(el)) {
        const ini = pos, fin = pos + n.data.length; pos = fin;
        if (fin <= a || ini >= b) continue;
        let nodo = n;
        const desde = Math.max(a, ini) - ini, hasta = Math.min(b, fin) - ini;
        if (hasta < nodo.data.length) nodo.splitText(hasta);
        if (desde > 0) nodo = nodo.splitText(desde);
        if (!nodo.data.trim()) continue;
        const mk = document.createElement('mark'); mk.className = `idi-marca c-${m.color || 'amarillo'}${m.nota ? ' con-nota' : ''}`; mk.dataset.m = m.id;
        if (m.nota) mk.title = m.nota;
        nodo.parentNode.insertBefore(mk, nodo); mk.appendChild(nodo);
      }
    }
    function recuadro(m, etiqueta) {
      const d = document.createElement('div');
      d.className = `idi-recuadro c-${m.color || 'amarillo'}`; d.dataset.caja = m.id;
      d.innerHTML = `<div class="idi-recuadro-cab"><span>📝 ${etiqueta ? esc(etiqueta) : m.cita ? `«${esc(m.cita.length > 70 ? `${m.cita.slice(0, 70)}…` : m.cita)}»` : esc(ui('Nota'))}</span>
        <button type="button" data-quitar-caja="${esc(m.id)}" title="${esc(ui('Quitar la nota'))}" aria-label="${esc(ui('Quitar la nota'))}">✕</button></div><textarea rows="2" placeholder="${esc(ui('Escribe tu nota…'))}" data-nota="${esc(m.id)}">${esc(m.nota || '')}</textarea>`;
      return d;
    }
    /** Pinta (de nuevo) subrayados y recuadros de la ficha en el contenedor */
    function aplicarMarcas(cont, fid) {
      cont.querySelectorAll('mark.idi-marca').forEach((mk) => { const p = mk.parentNode; while (mk.firstChild) p.insertBefore(mk.firstChild, mk); p.removeChild(mk); p.normalize(); });
      cont.querySelectorAll('.idi-recuadro').forEach((d) => d.remove());
      const a = anotDe(fid);
      const gen = cont.querySelector('[data-k="general"]');
      if (gen && a.texto) gen.appendChild(recuadro({ id: '__general', nota: a.texto, color: 'amarillo' }, ui('Nota general')));
      for (const m of a.marcas) {
        const el = cont.querySelector(`[data-k="${CSS.escape(m.k)}"]`); if (!el) continue;
        if (m.cita) {
          const t = textoDe(el);
          let i = t.substr(m.inicio || 0, m.cita.length) === m.cita ? (m.inicio || 0) : -1;
          if (i < 0) { let best = -1, j = t.indexOf(m.cita); while (j >= 0) { if (best < 0 || Math.abs(j - (m.inicio || 0)) < Math.abs(best - (m.inicio || 0))) best = j; j = t.indexOf(m.cita, j + 1); } i = best; }
          if (i >= 0) envolver(el, i, i + m.cita.length, m);
        }
        if (m.caja) {
          const d = recuadro(m);
          if (/^sec-/.test(m.k)) el.appendChild(d); else el.insertAdjacentElement('afterend', d);
        }
      }
      // recuadros: escribir guarda solo (de prueba); ✕ quita la nota (el subrayado se queda)
      cont.querySelectorAll('[data-nota]').forEach((ta) => ta.addEventListener('input', () => {
        const b = anotDe(fid);
        if (ta.dataset.nota === '__general') b.texto = ta.value;
        else { const m = b.marcas.find((x) => x.id === ta.dataset.nota); if (m) m.nota = ta.value; }
        guardarAnot(fid, b);
        const mk = cont.querySelector(`mark[data-m="${CSS.escape(ta.dataset.nota)}"]`); if (mk) mk.title = ta.value;
      }));
      cont.querySelectorAll('[data-quitar-caja]').forEach((bt) => bt.addEventListener('click', (e) => {
        e.stopPropagation();
        const b = anotDe(fid), id = bt.dataset.quitarCaja;
        if (id === '__general') b.texto = '';
        else { const m = b.marcas.find((x) => x.id === id); if (m && m.cita) { m.caja = false; m.nota = ''; } else b.marcas = b.marcas.filter((x) => x.id !== id); }
        guardarAnot(fid, b); aplicarMarcas(cont, fid);
      }));
    }
    let barra = null;
    const quitarBarra = () => { if (barra) { barra.remove(); barra = null; } };
    function mostrarBarra(rect, botones) {
      quitarBarra();
      barra = document.createElement('div'); barra.className = 'idi-barra-marca';
      barra.innerHTML = botones;
      document.body.appendChild(barra);
      const w = barra.offsetWidth;
      barra.style.left = `${Math.max(8, Math.min(window.innerWidth - w - 8, rect.left + rect.width / 2 - w / 2))}px`;
      barra.style.top = `${Math.max(8, rect.top - barra.offsetHeight - 8)}px`;
      barra.addEventListener('mousedown', (e) => e.preventDefault());   // no perder la selección
      return barra;
    }
    document.addEventListener('mousedown', (e) => { if (barra && !barra.contains(e.target)) quitarBarra(); });
    window.addEventListener('scroll', quitarBarra, true);
    const botonesColor = (actual) => COLORES.map(([c, t]) => `<button type="button" class="idi-bm-color c-${c} ${c === actual ? 'activo' : ''}" data-color="${c}" title="${esc(ui(t))}" aria-label="${esc(ui(t))}"></button>`).join('');
    /** Selección de texto → barra para subrayar o anotar; clic en un subrayado → cambiar color, anotar o quitar */
    function habilitarMarcas(cont, fid) {
      cont.classList.add('idi-marcable');
      aplicarMarcas(cont, fid);
      cont.addEventListener('mouseup', (ev) => {
        if (ev.target.closest('textarea, button, a, .idi-recuadro')) return;
        setTimeout(() => {
          const sel = window.getSelection();
          if (!sel || sel.isCollapsed || !sel.rangeCount) return;
          const r = sel.getRangeAt(0);
          const kA = (r.startContainer.nodeType === 1 ? r.startContainer : r.startContainer.parentElement).closest('[data-k]');
          const kB = (r.endContainer.nodeType === 1 ? r.endContainer : r.endContainer.parentElement).closest('[data-k]');
          if (!kA || kA !== kB || !cont.contains(kA) || kA.dataset.k === 'general') return;
          const cita = r.toString().replace(/\s+/g, ' ').trim(); if (!cita) return;
          const pre = document.createRange(); pre.setStart(kA, 0); pre.setEnd(r.startContainer, r.startOffset);
          const aprox = pre.toString().length;
          const ctxTexto = contextoDe(r);
          const b = mostrarBarra(r.getBoundingClientRect(), `${botonesColor('')}<button type="button" class="idi-bm-nota" data-accion="nota">✎ ${esc(ui('Nota'))}</button>
            <span class="idi-bm-sep"></span><button type="button" data-accion="dicc" title="${esc(ui('Añadir a mi diccionario'))}">📖</button><button type="button" data-accion="buscar" title="${esc(ui('Buscar en el diccionario'))}">🔎</button>`);
          b.querySelector('[data-accion="dicc"]').onclick = () => { quitarBarra(); sel.removeAllRanges(); abrirAlta({ texto: cita, contexto: ctxTexto }); };
          b.querySelector('[data-accion="buscar"]').onclick = () => { quitarBarra(); buscarEnCajon(cita); };
          const crear = (color, caja) => {
            const t = textoDe(kA); let inicio = t.indexOf(cita), j = inicio;
            while (j >= 0) { if (Math.abs(j - aprox) < Math.abs(inicio - aprox)) inicio = j; j = t.indexOf(cita, j + 1); }
            if (inicio < 0) return;
            const a = anotDe(fid);
            const m = { id: `m${Date.now().toString(36)}`, k: kA.dataset.k, inicio, cita, color, caja, nota: '' };
            a.marcas.push(m); guardarAnot(fid, a); sel.removeAllRanges(); quitarBarra(); aplicarMarcas(cont, fid);
            if (caja) { const ta = cont.querySelector(`[data-nota="${m.id}"]`); if (ta) ta.focus(); }
          };
          b.querySelectorAll('[data-color]').forEach((x) => { x.onclick = () => crear(x.dataset.color, false); });
          b.querySelector('[data-accion="nota"]').onclick = () => crear('amarillo', true);
        }, 0);
      });
      cont.addEventListener('click', (ev) => {
        const mk = ev.target.closest('mark.idi-marca');
        if (!mk || !window.getSelection().isCollapsed) return;
        const a = anotDe(fid), m = a.marcas.find((x) => x.id === mk.dataset.m); if (!m) return;
        const b = mostrarBarra(mk.getBoundingClientRect(), `${botonesColor(m.color)}<button type="button" class="idi-bm-nota" data-accion="nota">✎ ${esc(m.caja ? ui('Ver nota') : ui('Nota'))}</button><button type="button" data-accion="quitar" title="${esc(ui('Quitar el subrayado y su nota'))}">🗑</button>`);
        b.querySelectorAll('[data-color]').forEach((x) => { x.onclick = () => { m.color = x.dataset.color; guardarAnot(fid, a); quitarBarra(); aplicarMarcas(cont, fid); }; });
        b.querySelector('[data-accion="nota"]').onclick = () => { m.caja = true; guardarAnot(fid, a); quitarBarra(); aplicarMarcas(cont, fid); const ta = cont.querySelector(`[data-nota="${m.id}"]`); if (ta) ta.focus(); };
        b.querySelector('[data-accion="quitar"]').onclick = () => { a.marcas = a.marcas.filter((x) => x.id !== m.id); guardarAnot(fid, a); quitarBarra(); aplicarMarcas(cont, fid); };
      });
      cont.querySelectorAll('[data-nota-sec]').forEach((bt) => bt.addEventListener('click', (e) => {
        e.preventDefault(); e.stopPropagation();
        const det = bt.closest('details'); if (det) det.open = true;
        const a = anotDe(fid); const m = { id: `m${Date.now().toString(36)}`, k: bt.dataset.notaSec, cita: '', color: 'amarillo', caja: true, nota: '' };
        a.marcas.push(m); guardarAnot(fid, a); aplicarMarcas(cont, fid);
        const ta = cont.querySelector(`[data-nota="${m.id}"]`); if (ta) ta.focus();
      }));
    }

    // ================================================================ selección en cualquier parte: añadir a mi diccionario o buscar
    /** Contexto de una selección: la frase que la contiene (no todo el párrafo ni varios elementos pegados) */
    function contextoDe(r) {
      const n = r.startContainer.nodeType === 1 ? r.startContainer : r.startContainer.parentElement;
      const el = n.closest('.idi-glos > span, p, li, td, .idi-ejemplo, .idi-error, .idi-frase, .idi-ver-bloque, .idi-cr, h4, div');
      if (!el) return '';
      const pre = document.createRange(); pre.setStart(el, 0); pre.setEnd(r.startContainer, r.startOffset);
      const t = el.textContent, pos = pre.toString().length;
      const ini = Math.max(...['. ', '! ', '? ', '\n'].map((x) => t.lastIndexOf(x, pos - 1) + (t.lastIndexOf(x, pos - 1) >= 0 ? x.length : 0)), 0);
      const finCands = ['. ', '! ', '? ', '\n'].map((x) => t.indexOf(x, pos)).filter((x) => x >= 0);
      const fin = finCands.length ? Math.min(...finCands) + 1 : t.length;
      const num = el.querySelector('.idi-par-n');   // el número de párrafo no forma parte de la frase
      return t.slice(ini === 0 && num ? num.textContent.length : ini, fin).replace(/\s+/g, ' ').trim().slice(0, 300);
    }
    /** Si la selección es una palabra del vocabulario de un texto, su significado viene de ahí: {def, es} */
    function definicionGlosario(r, texto) {
      const n = r.startContainer.nodeType === 1 ? r.startContainer : r.startContainer.parentElement;
      const g = n.closest('.idi-glos > span'); if (!g || !g.querySelector('b')) return null;
      const b = g.querySelector('b').textContent.trim();
      if (b.toLowerCase() !== String(texto).toLowerCase().replace(/^[^\p{L}]+|[^\p{L}]+$/gu, '')) return null;
      const i = g.querySelector('i'), e = g.querySelector('.idi-es');
      const es = e ? e.textContent.replace(/\s+/g, ' ').trim() : '';
      let resto = g.textContent.slice(b.length); for (const x of [i, e]) if (x) resto = resto.replace(x.textContent, '');
      resto = resto.replace(/\s+/g, ' ').trim();
      const def = resto || es; if (!def) return null;
      return { def, es: resto && es ? es : '' };
    }
    document.addEventListener('mouseup', (ev) => {
      if (!location.hash.startsWith('#idiomas') || !principal()) return;
      const dentro = (principal().contains(ev.target) && principal().querySelector('.idi')) || (CJ && CJ.contains(ev.target));
      if (!dentro || !ev.target.closest || ev.target.closest('input, textarea, button, a, select, .idi-marcable, .idi-recuadro, .idi-barra-marca, .idi-dlg-fondo')) return;
      setTimeout(() => {
        const sel = window.getSelection();
        if (!sel || sel.isCollapsed || !sel.rangeCount) return;
        const r = sel.getRangeAt(0);
        if (!principal().contains(r.commonAncestorContainer) && !(CJ && CJ.contains(r.commonAncestorContainer))) return;
        const texto = r.toString().replace(/\s+/g, ' ').trim(); if (!texto || texto.length > 160) return;
        const contexto = contextoDe(r), glos = definicionGlosario(r, texto);
        const b = mostrarBarra(r.getBoundingClientRect(), `<button type="button" data-accion="dicc">📖 ${esc(ui('Añadir a mi diccionario'))}</button><button type="button" data-accion="buscar">🔎 ${esc(ui('Buscar'))}</button>`);
        b.querySelector('[data-accion="dicc"]').onclick = () => { quitarBarra(); sel.removeAllRanges(); abrirAlta({ texto, contexto: glos ? '' : contexto, ...(glos ? { definicion: glos.def, definicion_es: glos.es, fija: 'texto' } : {}) }); };
        b.querySelector('[data-accion="buscar"]').onclick = () => { quitarBarra(); buscarEnCajon(texto); };
      }, 0);
    });

    // ================================================================ Mi diccionario: alta y edición de una entrada (de prueba)
    /** Ficha en pantalla (abierta o la del ejercicio en curso), para clasificar lo que se añade al diccionario */
    function fichaActual() {
      const fa = A.fichaAbierta(), S = A.sesion();
      if (A.vista() === 'ficha' && fa) return { f: fa.f, m: fa.m || {} };
      if (A.vista() === 'sesion' && S) { const it = S.items[S.i]; return { f: S.bloques[it.k].ficha, m: {} }; }
      return null;
    }
    /** Como guardarEntrada de idiomasPanel.js, en memoria */
    function guardarEntrada(e) {
      const xs = A.miDicc().map((x) => ({ ...x }));
      const texto = String(e.texto || '').trim(); if (!texto) return false;
      const limpia = { id: e.id || `d${Date.now().toString(36)}`, lengua: e.lengua, texto, definicion: String(e.definicion || '').trim(),
        tipo: e.tipo === 'estructura' ? 'estructura' : 'palabra', campo: String(e.campo || 'General').trim() || 'General',
        ficha: e.ficha || null, contexto: String(e.contexto || '').slice(0, 300), fecha: e.fecha || new Date().toISOString() };
      if (String(e.definicion_es || '').trim()) limpia.definicion_es = String(e.definicion_es).trim();
      const i = xs.findIndex((x) => x.id === limpia.id);
      if (i >= 0) xs[i] = limpia; else xs.push(limpia);
      A.PR.miDicc = xs;
      return true;
    }
    function borrarEntrada(id) { A.PR.miDicc = A.miDicc().filter((x) => x.id !== id); }
    /** Lo que cambia Mi diccionario se ve ya: la vista, o el recuento del inicio */
    function trasCambiarDicc() {
      if (A.vista() === 'diccionario') pintarDicc();
      else if (A.vista() === 'inicio') A.refrescar();
      else A.ponerBandaPrueba();
    }
    let claveDlg = 0;
    function ponerDefEs(dlg, es) {
      const p = dlg && dlg.querySelector('[data-def-es-p]'); if (!p) return;
      p.querySelector('[data-def-es]').textContent = es; p.hidden = !es;
    }
    /** Diálogo para añadir o editar una entrada de Mi diccionario (como abrirAlta del panel) */
    function abrirAlta(e) {
      const l = e.lengua || A.lengua();
      const fa = e.id ? null : fichaActual();
      const f = fa && fa.f, m = (fa && fa.m) || {};
      const nPal = String(e.texto || '').trim().split(/\s+/).length;
      const ent = { id: e.id, lengua: l, texto: e.texto || '', definicion: e.definicion || '', tipo: e.tipo || (nPal >= 3 || /___/.test(e.texto || '') ? 'estructura' : 'palabra'),
        campo: e.campo || (f ? (A.idiomaUI() === 'es' ? (m.titulo_es || f.titulo_es || f.titulo) : (m.titulo_l || f.titulo || m.titulo_es)) : ui('General')),
        ficha: e.ficha || (f ? f.id : null), contexto: e.contexto || '', fecha: e.fecha };
      const campos = [...new Set(A.miDicc().filter((x) => x.lengua === l).map((x) => x.campo))];
      const clave = ++claveDlg;
      document.querySelectorAll('.idi-dlg-fondo').forEach((x) => x.remove());
      const fondo = document.createElement('div'); fondo.className = 'idi-dlg-fondo';
      const defEs = e.definicion_es && e.definicion_es !== ent.definicion ? e.definicion_es : '';
      fondo.innerHTML = `<div class="idi-dlg idi-dlg-alta" role="dialog" aria-label="${esc(ui('Mi diccionario'))}">
        <h3>📖 ${esc(e.id ? ui('Editar entrada') : ui('Añadir a mi diccionario'))} <span class="tenue">· ${esc(A.nomL(l))}</span></h3>
        <label class="idi-dlg-campo">${esc(ui('Palabra o estructura'))} <input type="text" data-k="texto" lang="${l}" value="${esc(ent.texto)}"></label>
        <label class="idi-dlg-campo">${esc(ui('Definición o traducción'))} <input type="text" data-k="definicion" data-def="${clave}" value="${esc(ent.definicion)}" ${e.fija ? 'readonly class="idi-def-fija"' : ''} placeholder="${esc(ui('Buscando en el diccionario…'))}"></label>
        <p class="idi-mini" data-def-es-p ${defEs ? '' : 'hidden'}><span class="idi-es" data-def-es>${esc(defEs)}</span></p>
        <p class="idi-mini tenue" data-def-origen>${esc(e.fija === 'texto' ? ui('Definición del vocabulario del texto.') : e.fija ? ui('Definición del diccionario.') : '')}</p>
        <div class="idi-dlg-fila"><span>${esc(ui('Tipo'))}</span><div class="segmentos"><button type="button" data-tipo-ent="palabra" aria-pressed="${ent.tipo === 'palabra'}">${esc(ui('Palabra'))}</button><button type="button" data-tipo-ent="estructura" aria-pressed="${ent.tipo === 'estructura'}">${esc(ui('Estructura'))}</button></div></div>
        <label class="idi-dlg-campo"><span data-campo-tit>${esc(ent.tipo === 'palabra' ? ui('Campo semántico') : ui('Ficha o grupo'))}</span> <input type="text" data-k="campo" list="idi-campos" value="${esc(ent.campo)}"><datalist id="idi-campos">${campos.map((c) => `<option value="${esc(c)}">`).join('')}</datalist></label>
        ${ent.contexto ? `<p class="idi-mini tenue">${esc(ui('Contexto: «{0}»', ent.contexto))}</p>` : ''}
        <p class="idi-mini tenue">${esc(ui('Anotación de prueba: no se guarda.'))}</p>
        <p class="idi-acciones"><button type="button" class="primario" data-accion="guardar">${esc(ui('Guardar'))}</button><button type="button" class="idi-boton" data-accion="cancelar">${esc(ui('Cancelar'))}</button></p></div>`;
      document.body.appendChild(fondo);
      const cerrar = () => fondo.remove();
      fondo.addEventListener('mousedown', (ev) => { if (ev.target === fondo) cerrar(); });
      fondo.addEventListener('keydown', (ev) => {
        if (ev.key === 'Escape') { ev.stopPropagation(); cerrar(); }
        if (ev.key === 'Enter' && ev.target.tagName === 'INPUT') { ev.preventDefault(); fondo.querySelector('[data-accion="guardar"]').click(); }
      });
      fondo.querySelectorAll('[data-tipo-ent]').forEach((b) => { b.onclick = () => {
        ent.tipo = b.dataset.tipoEnt;
        fondo.querySelectorAll('[data-tipo-ent]').forEach((x) => x.setAttribute('aria-pressed', String(x === b)));
        fondo.querySelector('[data-campo-tit]').textContent = ent.tipo === 'palabra' ? ui('Campo semántico') : ui('Ficha o grupo');
      }; });
      fondo.querySelector('[data-accion="cancelar"]').onclick = cerrar;
      fondo.querySelector('[data-accion="guardar"]').onclick = () => {
        fondo.querySelectorAll('[data-k]').forEach((i) => { ent[i.dataset.k] = i.value; });
        if (!ent.texto.trim()) return;
        const de = fondo.querySelector('[data-def-es]').textContent.trim();
        if (de && de !== ent.definicion) ent.definicion_es = de; else if (e.definicion_es && e.definicion_es !== ent.definicion) ent.definicion_es = e.definicion_es;
        if (!guardarEntrada(ent)) return;
        cerrar();
        A.avisar(e.id ? ui('Entrada actualizada.') : ui('«{0}» añadido a tu diccionario.', ent.texto.trim()));
        trasCambiarDicc();
      };
      // definición del diccionario del paquete: fija (no se edita). Si no está, el campo queda libre para escribirla.
      const d = fondo.querySelector('[data-def]');
      if (!ent.definicion && !e.id && ent.texto.trim()) {
        A.Motor.definir({ lengua: l, texto: ent.texto }).then((r) => {
          if (!d.isConnected || d.value) return;
          if (r && (r.definicion || r.definicion_l)) {
            const conL = A.idiomaUI() !== 'es' && r.definicion_l;
            d.value = conL ? r.definicion_l : r.definicion; d.readOnly = true; d.classList.add('idi-def-fija'); d.placeholder = '';
            if (conL && r.definicion) ponerDefEs(fondo, r.definicion);
            const o = fondo.querySelector('[data-def-origen]'); if (o) o.textContent = r.lema ? ui('Del diccionario, como «{0}» (forma base).', r.lema) : ui('Del diccionario.');
            const c = fondo.querySelector('[data-k="campo"]'); if (c && document.activeElement === d) c.focus();
          } else d.placeholder = ui('Sin definición en el diccionario: escríbela tú');
        }).catch(() => { if (d.isConnected) d.placeholder = ui('Sin definición en el diccionario: escríbela tú'); });
      } else d.placeholder = ent.definicion ? '' : ui('Escribe la definición');
      const foco = fondo.querySelector(ent.texto ? (ent.definicion ? '[data-k="campo"]' : '[data-k="definicion"]') : '[data-k="texto"]');
      foco.focus();
    }

    // ================================================================ cajón: el diccionario bilingüe, a la derecha (en body)
    let CJ = null, claveBusq = 0, tBusq = null;
    const buscados = new Set();   // lenguas con el diccionario ya leído (la primera búsqueda tarda)
    const enIdiomas = () => location.hash.startsWith('#idiomas') && !!(principal() && principal().querySelector('.idi'));
    function pintarCajon() {
      const vis = enIdiomas();
      document.body.classList.toggle('idi-cajon-abierto', vis && !!A.st.mas.cajon);
      if (!vis) { if (CJ) CJ.hidden = true; return; }
      if (!CJ) { CJ = document.createElement('aside'); CJ.className = 'idi-cajon'; CJ.setAttribute('aria-label', ui('Diccionario')); document.body.appendChild(CJ); conectarCajon(); }
      CJ.hidden = false;
      const l = A.lengua(), abierto = !!A.st.mas.cajon, modo = A.st.mas.cajonModo || 'directo';
      const firma = `${l}|${abierto}|${modo}|${A.idiomaUI()}`;
      if (CJ.dataset.firma === firma) return;
      const q = (CJ.querySelector('.idi-cq') || {}).value || '';
      CJ.dataset.firma = firma;
      if (!abierto) {
        CJ.className = 'idi-cajon cerrado';
        CJ.innerHTML = `<button type="button" class="idi-cajon-asa" data-cj="abrir" title="${esc(ui('Abrir el diccionario'))}">📚 <span>${esc(ui('Diccionario'))}</span></button>`;
        return;
      }
      const nombre = A.nomL(l);
      const enLengua = l === 'en' ? ui('en inglés') : ui('en francés');
      CJ.className = 'idi-cajon';
      CJ.innerHTML = `<div class="idi-cajon-cab"><b>📚 ${esc(ui('Diccionario'))} · ${esc(nombre)}</b><button type="button" class="idi-cajon-cerrar" data-cj="cerrar" title="${esc(ui('Plegar'))}" aria-label="${esc(ui('Plegar'))}">⟩</button></div>
        <div class="segmentos idi-cajon-modos" role="group">${[['directo', `${nombre} → ${ui('Español')}`, ui('Escribe una palabra o expresión {0}', enLengua)], ['espanol', `${ui('Español')} → ${nombre}`, ui('Escribe una palabra en castellano y te da su traducción')],
          ['inverso', ui('Por significado'), ui('Describe en castellano lo que quieres decir y te propone palabras')]].map(([k, n, t]) => `<button type="button" data-cj-modo="${k}" aria-pressed="${modo === k}" title="${esc(t)}">${esc(n)}</button>`).join('')}</div>
        <input class="idi-cq" type="search" lang="${modo === 'directo' ? l : 'es'}" spellcheck="false" autocomplete="off" placeholder="${esc(modo === 'directo' ? ui('Palabra {0}…', enLengua) : modo === 'espanol' ? ui('Palabra en castellano: «paro», «ordenador»…') : ui('Describe en castellano: «subida general de precios»…'))}" value="${esc(q)}">
        <div class="idi-cajon-res"><p class="tenue idi-mini">${esc(ui('Escribe para buscar. Con «＋» lo guardas en Mi diccionario.'))}</p></div>
        <div class="idi-cajon-pie">${l === 'en' ? `<a href="https://wantwords.net/" target="_blank" rel="noopener">WantWords ↗</a> <span class="tenue">${esc(ui('buscar palabras inglesas por su definición (en el navegador)'))}</span><br>` : ''}
          <span class="tenue">${esc(ui('Fuente:'))} Wiktionary (kaikki.org), CC BY-SA.</span></div>`;
      if (q) lanzarBusqueda();
    }
    function conectarCajon() {
      CJ.addEventListener('click', (ev) => {
        const t = ev.target;
        const b = t.closest('[data-cj]');
        if (b) {
          A.st.mas.cajon = b.dataset.cj === 'abrir'; A.recordar(); pintarCajon();
          if (A.st.mas.cajon) { const i = CJ.querySelector('.idi-cq'); if (i) i.focus(); precargar(); }
          return;
        }
        const md = t.closest('[data-cj-modo]');
        if (md) { A.st.mas.cajonModo = md.dataset.cjModo; A.recordar(); pintarCajon(); const i = CJ.querySelector('.idi-cq'); if (i) i.focus(); lanzarBusqueda(); return; }
        const dz = t.closest('[data-decir]');
        if (dz) { A.decir(dz.dataset.decir, A.lengua()); return; }
        const mas = t.closest('[data-mas]');
        if (mas && RES) {
          const x = RES[Number(mas.dataset.mas)]; if (!x) return;
          const def = x.trad.length ? x.trad.slice(0, 4).join(', ') : (x.glosas[0] || '');
          const conL = A.idiomaUI() !== 'es' && x.definicion_l;
          abrirAlta({ texto: x.palabra, definicion: conL ? x.definicion_l : def, ...(conL && x.trad.length ? { definicion_es: def } : {}), contexto: '', ...(def || conL ? { fija: 'diccionario' } : {}) });
          return;
        }
        const es = t.closest('[data-es-ver]');
        if (es) { const x = es.nextElementSibling; if (x && x.classList.contains('idi-es-oculta')) x.classList.toggle('vista'); }
      });
      CJ.addEventListener('input', (ev) => { if (ev.target.matches('.idi-cq')) { clearTimeout(tBusq); tBusq = setTimeout(lanzarBusqueda, 250); } });
      CJ.addEventListener('keydown', (ev) => { if (ev.key === 'Escape' && ev.target.matches('.idi-cq')) { ev.stopPropagation(); ev.target.blur(); } });
    }
    /** Con el cajón abierto, el diccionario se lee ya: la primera vez prepara sus índices y ocupa la página uno o dos segundos */
    function precargar() {
      const l = A.lengua();
      if (buscados.has(l)) return;
      const res = CJ && CJ.querySelector('.idi-cajon-res');
      if (res) res.innerHTML = `<p class="tenue idi-mini">${esc(ui('Cargando el diccionario… La primera búsqueda tarda unos segundos.'))}</p>`;
      const fin = () => {
        buscados.add(l);
        const r = CJ && CJ.querySelector('.idi-cajon-res'), q = CJ && CJ.querySelector('.idi-cq');
        if (r && q && !q.value.trim()) r.innerHTML = `<p class="tenue idi-mini">${esc(ui('Escribe para buscar. Con «＋» lo guardas en Mi diccionario.'))}</p>`;
      };
      setTimeout(() => { A.Motor.buscar({ lengua: l, q: 'a', modo: 'directo' }).then(fin).catch(() => {}); }, 60);
    }
    let RES = null;
    async function lanzarBusqueda() {
      const inp = CJ && CJ.querySelector('.idi-cq'); if (!inp) return;
      const q = inp.value.trim(), l = A.lengua(), modo = A.st.mas.cajonModo || 'directo';
      const cont = CJ.querySelector('.idi-cajon-res');
      if (!q) { RES = null; cont.innerHTML = `<p class="tenue idi-mini">${esc(ui('Escribe para buscar. Con «＋» lo guardas en Mi diccionario.'))}</p>`; return; }
      const clave = ++claveBusq;
      if (!buscados.has(l)) cont.innerHTML = `<p class="tenue idi-mini">${esc(ui('Cargando el diccionario… La primera búsqueda tarda unos segundos.'))}</p>`;
      // un respiro para que se pinte el aviso: la primera búsqueda prepara los índices y ocupa la página un momento
      await new Promise((r) => setTimeout(r, 30));
      let r;
      try { r = await A.Motor.buscar({ lengua: l, q, modo }); } catch (e) { if (clave === claveBusq) cont.innerHTML = `<p class="aviso">${esc(e.message || String(e))}</p>`; return; }
      buscados.add(l);
      if (clave !== claveBusq || !CJ.querySelector('.idi-cajon-res')) return;
      resultados(r, l);
    }
    function buscarEnCajon(texto) {
      A.st.mas.cajon = true; A.st.mas.cajonModo = 'directo'; A.recordar(); pintarCajon();
      const inp = CJ.querySelector('.idi-cq'); if (!inp) return;
      inp.value = texto; lanzarBusqueda();
    }
    // categorías gramaticales del diccionario (vienen en castellano de Wiktionary): palabra a palabra a la lengua del panel
    const CAT = { sustantivo: ['noun', 'nom'], sustantiva: ['noun', 'nominale'], adjetivo: ['adjective', 'adjectif'], adjetiva: ['adjectival', 'adjectivale'],
      verbo: ['verb', 'verbe'], verbal: ['verbal', 'verbale'], masculino: ['masculine', 'masculin'], masculina: ['masculine', 'masculine'], femenino: ['feminine', 'féminin'],
      femenina: ['feminine', 'féminine'], propio: ['proper', 'propre'], propia: ['proper', 'propre'], nombre: ['noun', 'nom'], adverbio: ['adverb', 'adverbe'],
      adverbial: ['adverbial', 'adverbiale'], transitivo: ['transitive', 'transitif'], intransitivo: ['intransitive', 'intransitif'], locución: ['phrase', 'locution'],
      interjección: ['interjection', 'interjection'], interjectiva: ['interjectional', 'interjective'], pronombre: ['pronoun', 'pronom'], pronominal: ['pronominal', 'pronominal'],
      preposición: ['preposition', 'préposition'], preposicional: ['prepositional', 'prépositionnelle'], conjunción: ['conjunction', 'conjonction'],
      conjuntiva: ['conjunctive', 'conjonctive'], contracción: ['contraction', 'contraction'], sigla: ['acronym', 'sigle'], sufijo: ['suffix', 'suffixe'],
      prefijo: ['prefix', 'préfixe'], expresión: ['expression', 'expression'], abreviatura: ['abbreviation', 'abréviation'], auxiliar: ['auxiliary', 'auxiliaire'],
      plural: ['plural', 'pluriel'], neutro: ['neuter', 'neutre'], impersonal: ['impersonal', 'impersonnel'], refrán: ['proverb', 'proverbe'], letra: ['letter', 'lettre'],
      forma: ['form', 'forme'], modo: ['manner', 'manière'], tiempo: ['time', 'temps'], lugar: ['place', 'lieu'], cantidad: ['quantity', 'quantité'],
      cardinal: ['cardinal', 'cardinal'], ordinal: ['ordinal', 'ordinal'], personal: ['personal', 'personnel'], demostrativo: ['demonstrative', 'démonstratif'],
      posesivo: ['possessive', 'possessif'], interrogativo: ['interrogative', 'interrogatif'], indeterminado: ['indefinite', 'indéfini'], comparativo: ['comparative', 'comparatif'],
      onomatopeya: ['onomatopoeia', 'onomatopée'], negación: ['negation', 'négation'], y: ['and', 'et'], e: ['and', 'et'], de: ['of', 'de'] };
    const catUI = (c) => (A.idiomaUI() === 'es' || !c ? c : String(c).replace(/[a-záéíóúñ]+/gi, (w) => { const x = CAT[w.toLowerCase()]; return x ? x[A.idiomaUI() === 'fr' ? 1 : 0] : w; }));
    function resultados(r, l) {
      const cont = CJ.querySelector('.idi-cajon-res');
      if (r.falta) { RES = null; cont.innerHTML = `<p class="tenue idi-mini">${esc(ui('El diccionario bilingüe de esta lengua aún no está en el paquete de idiomas.'))}</p>`; return; }
      RES = r.resultados;
      const voz = A.vozDisponible();
      cont.innerHTML = RES.length ? RES.map((x, i) => `<div class="idi-cr">
          <div class="idi-cr-cab">${voz ? `<button type="button" class="idi-voz" data-decir="${esc(x.palabra)}" aria-label="${esc(ui('Escuchar'))}">🔊</button>` : ''}<b lang="${l}">${esc(x.palabra)}</b>
            ${x.cat ? `<i>${esc(catUI(x.cat))}</i>` : ''}${x.ipa ? `<span class="tenue">${esc(x.ipa)}</span>` : ''}<button type="button" class="idi-cr-mas" data-mas="${i}" title="${esc(ui('Añadir a mi diccionario'))}" aria-label="${esc(ui('Añadir a mi diccionario'))}">＋</button></div>
          ${A.idiomaUI() === 'es' ? (x.trad.length ? `<div class="idi-cr-trad">${x.trad.slice(0, 8).map(esc).join(' · ')}</div>` : '')
            : x.definicion_l || x.trad.length ? `<div class="idi-cr-trad">${A.sigEs(x.definicion_l, x.trad.slice(0, 8).join(' · '))}</div>` : ''}
          ${x.glosas.length ? `<ol class="idi-cr-glosas${A.idiomaUI() === 'es' ? '' : ' idi-gris'}">${x.glosas.slice(0, 3).map((g) => `<li>${esc(g)}</li>`).join('')}</ol>` : ''}</div>`).join('')
        : `<p class="tenue idi-mini">${esc(ui('Sin resultados. Prueba con la forma base (infinitivo, singular) o cambia de modo.'))}</p>`;
    }
    window.addEventListener('hashchange', () => setTimeout(pintarCajon, 0));

    // ================================================================ vista Mi diccionario
    function pintarDicc() {
      const l = A.lengua();
      const xs = A.miDicc().filter((x) => x.lengua === l);
      const filtro = String(A.st.mas.diccFiltro || '').toLowerCase();
      const pr = principal();
      const caja = pr.querySelector('.idi-dicc-lista');
      const html = listaDicc(xs, filtro, l);
      if (caja) { caja.innerHTML = html; A.ponerBandaPrueba(); return; }
      pr.innerHTML = A.marco('idi-v-dicc', `<div class="idi-barra"><a href="${A.dir()}" class="idi-volver">← ${esc(ui('Volver'))}</a><h2>📖 ${esc(ui('Mi diccionario'))} · ${esc(A.nomL(l))}</h2>
          <button type="button" class="primario" data-d="nueva">＋ ${esc(ui('Añadir a mano'))}</button></div>
        ${A.bandaPrueba()}
        <p class="idi-ayuda">${esc(ui('Selecciona cualquier texto del panel (fichas, ejercicios, correcciones, diccionario) y pulsa «{0}».', `📖 ${ui('Añadir a mi diccionario')}`))}
          ${esc(ui('Las palabras se agrupan por campo semántico y las estructuras por ficha. Más adelante habrá sesiones de repaso sobre este diccionario.'))}</p>
        <input type="search" class="idi-dfiltro" placeholder="${esc(ui('Filtrar…'))}" value="${esc(A.st.mas.diccFiltro || '')}">
        <div class="idi-dicc-lista">${html}</div>`);
    }
    function listaDicc(xs, filtro, l) {
      const vis = xs.filter((x) => !filtro || `${x.texto} ${x.definicion} ${x.definicion_es || ''} ${x.campo}`.toLowerCase().includes(filtro));
      const voz = A.vozDisponible();
      const grupo = (tipo, titulo, sub) => {
        const ys = vis.filter((x) => x.tipo === tipo);
        const porCampo = {};
        for (const y of ys) { const c = ['General', 'Général'].includes(y.campo) ? ui('General') : y.campo; (porCampo[c] = porCampo[c] || []).push(y); }   // «General» guardado en otra lengua cuenta como el mismo grupo
        return `<section class="idi-caja"><h3>${esc(titulo)} <span class="idi-num gris">${ys.length}</span></h3><p class="idi-sub">${esc(sub)}</p>
          ${ys.length ? Object.entries(porCampo).sort((a, b) => a[0].localeCompare(b[0], 'es')).map(([c, zs]) => `<div class="idi-dg"><h4>${esc(c)} <span class="tenue">(${zs.length})</span></h4>
            <div class="idi-de-rejilla">${zs.sort((a, b) => a.texto.localeCompare(b.texto, l)).map((z) => `<div class="idi-de" title="${esc(z.contexto ? ui('Contexto: «{0}»', z.contexto) : '')}">
              <div class="idi-de-cab">${voz ? `<button type="button" class="idi-voz" data-decir="${esc(z.texto)}" aria-label="${esc(ui('Escuchar'))}">🔊</button>` : ''}<b lang="${l}">${esc(z.texto)}</b>
                <span class="idi-de-acc"><button type="button" data-editar="${esc(z.id)}" title="${esc(ui('Editar'))}" aria-label="${esc(ui('Editar'))}">✎</button><button type="button" data-borrar="${esc(z.id)}" title="${esc(ui('Borrar'))}" aria-label="${esc(ui('Borrar'))}">🗑</button></span></div>
              <div class="idi-de-def">${A.idiomaUI() === 'es' ? esc(z.definicion_es || z.definicion || '—') : `${esc(z.definicion || '—')}${z.definicion_es && z.definicion_es !== z.definicion ? ` <span class="idi-es">${esc(z.definicion_es)}</span>` : ''}`}</div></div>`).join('')}</div></div>`).join('')
            : `<p class="tenue">${esc(ui('Aún no hay entradas.'))}</p>`}</section>`;
      };
      return `${grupo('palabra', ui('Vocabulario'), ui('Por campo semántico'))}${grupo('estructura', ui('Estructuras y expresiones'), ui('Por ficha o grupo'))}`;
    }

    // ================================================================ vista Libreta: lo subrayado y anotado, por ficha
    const SECCION = (k) => (/^(desc|ctx|resumen|sec-que)/.test(k) ? `🎯 ${ui('De qué trata')}` : /^(r\d|sec-reglas)/.test(k) ? `📐 ${ui('Reglas y claves')}` : /^(ej|sec-ejemplos)/.test(k) ? `💬 ${ui('Ejemplos')}`
      : /^(err|sec-errores)/.test(k) ? `⚠️ ${ui('Errores típicos')}` : k === 'sec-material' ? `📎 ${ui('Material')}` : ui('Ficha'));
    /** Contexto legible de un subrayado: en tablas, la fila con el nombre de cada columna; en listas, el punto; en textos, la frase o frases */
    function contextoMarca(el, mk) {
      const marca = (txt) => {
        const i = txt.indexOf(mk.cita);
        return i < 0 ? esc(txt) : `${esc(txt.slice(0, i))}<mark class="idi-marca c-${mk.color}">${esc(mk.cita)}</mark>${esc(txt.slice(i + mk.cita.length))}`;
      };
      if (!el || !textoDe(el).includes(mk.cita)) return `<mark class="idi-marca c-${mk.color}">${esc(mk.cita)}</mark>`;
      const fila = [...el.querySelectorAll('tbody tr')].find((tr) => tr.textContent.includes(mk.cita));
      if (fila) {
        const cab = [...el.querySelectorAll('thead th')].map((th) => th.textContent.trim());
        return `<table class="idi-lb-fila">${[...fila.children].map((td, j) => `<tr><th>${esc(cab[j] || '')}</th><td>${marca(td.textContent.trim())}</td></tr>`).join('')}</table>`;
      }
      const li = [...el.querySelectorAll('li')].find((x) => x.textContent.includes(mk.cita));
      if (li) return marca(li.textContent.trim());
      const t = textoDe(el).replace(/\s+/g, ' ').trim();
      const frases = t.match(/[^.!?…]+[.!?…]*\s*/g) || [t];
      let pos = 0; const i = t.indexOf(mk.cita); const sel = [];
      for (const f of frases) { const a = pos, b = pos + f.length; pos = b; if (i >= 0 && b > i && a < i + mk.cita.length) sel.push(f.trim()); }
      return marca((sel.join(' ') || t).slice(0, 400));
    }
    async function pintarLibreta() {
      const l = A.lengua(), pr = principal();
      pr.innerHTML = A.marco('idi-v-libreta', `<div class="idi-barra"><a href="${A.dir()}" class="idi-volver">← ${esc(ui('Volver'))}</a><h2>📒 ${esc(ui('Libreta'))} · ${esc(A.nomL(l))}</h2></div>
        ${A.bandaPrueba()}<p class="idi-ayuda">${esc(ui('Todo lo que has subrayado o anotado en las fichas, con el fragmento de la ficha y tu nota.'))}</p>
        <div class="idi-lb-lista"><p class="cargando">${esc(ui('Cargando la libreta…'))}</p></div>`);
      const an = A.anotaciones();
      const ids = Object.keys(an).filter((id) => id.startsWith(`${l}.`));
      const verbos = A.parte('verbos');
      const fichas = [];
      await A.enParalelo(ids, 6, async (id) => {
        const f = id.startsWith('fr.v.') ? (verbos ? await verbos.fichaConjugacion(id) : null) : await A.ficha(l, id);
        if (f) fichas.push(f);
      });
      const ms = (await A.materiasDe(l)) || [];
      if (A.vista() !== 'libreta') return;
      fichas.sort((a, b) => A.NIVELES.indexOf(a.nivel) - A.NIVELES.indexOf(b.nivel) || String(a.titulo).localeCompare(String(b.titulo)));
      const tmp = document.createElement('div');
      const tarjetas = fichas.map((f) => {
        const a = an[f.id], m = ms.find((x) => x.id === f.id) || {};
        tmp.innerHTML = f.formato && verbos ? verbos.cuerpoLibreta(f) : A.cuerpoFicha(f, l, m, { marcable: true });
        const items = [];
        if (a.texto) items.push(`<div class="idi-lb-item"><div class="idi-lb-sec">📝 ${esc(ui('Nota general'))}</div><div class="idi-recuadro c-amarillo"><p>${esc(a.texto)}</p></div></div>`);
        for (const mk of a.marcas || []) {
          const extracto = mk.cita ? contextoMarca(tmp.querySelector(`[data-k="${CSS.escape(mk.k)}"]`), mk) : '';
          items.push(`<div class="idi-lb-item"><div class="idi-lb-sec">${esc(SECCION(mk.k))}</div>
            ${extracto ? `<blockquote class="idi-lb-cita" lang="${l}">${extracto}</blockquote>` : ''}
            ${mk.nota ? `<div class="idi-recuadro c-${mk.color || 'amarillo'}"><p>${esc(mk.nota)}</p></div>` : ''}</div>`);
        }
        const href = f.formato ? A.dir({ vista: 'verbos' }) : A.dir({ ficha: f.id });
        return `<article class="idi-lb-ficha n-${f.nivel || 'B1'}"><div class="idi-lb-cab"><span class="idi-chip-niv">${esc(f.nivel || '')}</span>
          <b>${esc(m.titulo_l && A.enL() ? m.titulo_l : f.titulo)}</b><span class="tenue">${subTit(f.titulo_es)}</span><a class="idi-boton" href="${href}">${esc(ui('Abrir la ficha'))}</a></div>
          ${items.join('')}</article>`;
      });
      const z = pr.querySelector('.idi-lb-lista');
      if (z) z.innerHTML = tarjetas.length ? tarjetas.join('') : `<p class="vacio">${esc(ui('Aún no hay anotaciones. Abre una ficha, selecciona un texto y elige un color o «{0}».', `✎ ${ui('Nota')}`))}</p>`;
    }

    // ================================================================ Ajustes › Idiomas (de prueba: al guardar, el perfil cambia en memoria)
    // Siempre en castellano, como el resto de la ventana de Ajustes (decisión del usuario, 7/12/2026), aunque Idiomas esté en otra lengua.
    const es = (t, ...a) => a.reduce((x, v, i) => x.split(`{${i}}`).join(v == null ? '' : String(v)), t);
    const nomEs = (k) => ({ en: 'Inglés', fr: 'Francés' }[k] || k);
    const DIAS = ['L', 'M', 'X', 'J', 'V', 'S', 'D'];
    const hoyIso = () => { const d = new Date(); return `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')}`; };
    let AJ = null;      // borrador del perfil mientras se edita
    let AJaviso = '';   // «Ajustes guardados», tras guardar
    // Crear y eliminar perfiles (7/12/2026, de prueba: idiomas.js los tiene en memoria; la carpeta no se toca)
    let NP = null;          // nuevo perfil a medio rellenar: {nombre, segundo, niveles, compromisos, error}
    let PB = false;         // a la vista, la pregunta de eliminar el perfil
    let AJdeshacer = null;  // lo último hecho con los perfiles: {texto, boton, f}
    const npVacio = () => ({ nombre: '', segundo: 'fr', niveles: { en: 'B1', fr: 'B1' }, compromisos: [] });
    const avisoHtml = () => `${AJaviso ? `<p class="idi-aj-hecho" role="status">${esc(AJaviso)}</p>` : ''}${AJdeshacer
      ? `<p class="idi-aj-hecho" role="status">${esc(AJdeshacer.texto)} <button type="button" class="idi-enlace" data-aj-perfil="deshacer">${esc(AJdeshacer.boton)}</button></p>` : ''}`;
    /** Bajo el perfil: crear uno o eliminar este (con su pregunta) */
    function perfilAccionesHtml(B) {
      if (NP) return nuevoPerfilHtml(false);
      const nombre = (A.perfil() || {}).nombre || B.dir;
      if (PB) {
        const texto = B.prueba ? es('¿Quitar el perfil de prueba «{0}»? Se creó aquí y no está en tu carpeta.', nombre)
          : es('¿Eliminar el perfil «{0}»? En VS Code se movería a la Papelera la carpeta {1} con todo su progreso, errores y anotaciones. Aquí es de prueba: tu carpeta no se toca.', nombre, B.dir);
        return `<div class="idi-aj-borrar" role="alertdialog" aria-label="${esc(texto)}"><p>${esc(texto)}</p>
          <p class="idi-acciones"><button type="button" class="peligro" data-aj-perfil="eliminarSi">${esc(es('Eliminar'))}</button><button type="button" class="idi-boton" data-aj-perfil="cancelar">${esc(es('Cancelar'))}</button></p></div>`;
      }
      return `<p class="idi-acciones"><button type="button" class="idi-boton" data-aj-perfil="nuevo">${esc(es('＋ Nuevo perfil'))}</button>
          <button type="button" class="idi-boton peligro" data-aj-perfil="eliminar">${esc(es('Eliminar este perfil'))}</button></p>
        <p class="tenue idi-mini">${esc(es('De prueba: crear o eliminar un perfil aquí no toca tu carpeta (en VS Code, sí).'))}</p>`;
    }
    /** El formulario del perfil nuevo, como el del panel (media/idiomas.js, pNuevo): nombre, segundo idioma, niveles y compromisos */
    function nuevoPerfilHtml(sinPerfil) {
      const P = NP;
      const sel = (l) => `<select data-np-nivel="${l}">${A.NIVELES.map((n) => `<option ${n === (P.niveles[l] || 'B1') ? 'selected' : ''}>${n}</option>`).join('')}</select>`;
      return `<div class="idi-aj-nuevo">${sinPerfil ? '' : `<h4>${esc(es('Nuevo perfil'))}</h4>`}
        <p class="idi-ayuda">${esc(es('Tu perfil y todo tu progreso se guardarían solo en este Mac, en la carpeta TCEE/idiomas-<nombre>. El nivel que indiques es orientativo: se irá ajustando con tus resultados.'))}</p>
        <div class="idi-form">
          <label class="idi-fila">${esc(es('Nombre'))} <input type="text" data-np="nombre" value="${esc(P.nombre)}" placeholder="${esc(es('Tu nombre'))}" autocomplete="off"></label>
          <label class="idi-fila">${esc(es('Segundo idioma'))} <select data-np="segundo"><option value="fr">${esc(nomEs('fr'))}</option></select> <span class="tenue idi-mini">${esc(es('El inglés es obligatorio.'))}</span></label>
          <label class="idi-fila">${esc(es('Nivel aproximado de inglés'))} ${sel('en')}</label>
          <label class="idi-fila">${esc(es('Nivel aproximado de francés'))} ${sel('fr')}</label></div>
        <h4>${esc(es('Compromiso (opcional)'))}</h4>
        <p class="idi-ayuda">${esc(es('Puedes no poner ninguno: siempre podrás empezar una sesión cuando quieras. También se cambia luego aquí.'))}</p>
        <div class="idi-aj-np-reglas">${reglasHtml(P.compromisos)}</div>
        ${P.error ? `<p class="aj-aviso" role="alert">${esc(P.error)}</p>` : ''}
        <p class="idi-acciones"><button type="button" class="primario" data-aj-perfil="crear">${esc(es('Crear perfil'))}</button>${sinPerfil ? '' : `<button type="button" class="idi-boton" data-aj-perfil="cancelar">${esc(es('Cancelar'))}</button>`}</p>
        <p class="tenue idi-mini">${esc(es('De prueba: el perfil vive en la memoria de la app y se pierde al cerrarla.'))}</p></div>`;
    }
    function leerNP(cont) {
      if (!NP) return;
      const n = cont.querySelector('[data-np="nombre"]'); if (n) NP.nombre = n.value;
      const sg = cont.querySelector('[data-np="segundo"]'); if (sg) NP.segundo = sg.value;
      cont.querySelectorAll('[data-np-nivel]').forEach((x) => { NP.niveles[x.dataset.npNivel] = x.value; });
    }
    const repintarAjustes = () => window.Ajustes.repintar('idiomas');
    const leyendo = (cont) => { cont.innerHTML = `<p class="aj-nota">${esc(es('Leyendo tus idiomas…'))}</p>`; };
    /** Nuevo, Cancelar, Crear, Eliminar (con su pregunta), Deshacer: todo de prueba */
    async function accionPerfil(a, cont) {
      if (a === 'nuevo') { NP = npVacio(); PB = false; AJdeshacer = null; repintarAjustes(); return; }
      if (a === 'cancelar') { NP = null; PB = false; repintarAjustes(); return; }
      if (a === 'eliminar') { PB = true; NP = null; AJdeshacer = null; repintarAjustes(); return; }
      if (a === 'crear' && NP) {
        leerNP(cont);
        const r = await A.crearPerfilPrueba(NP);
        if (!r.ok) { NP.error = es(r.error); repintarAjustes(); return; }
        NP = null; AJ = null; AJaviso = '';
        AJdeshacer = { texto: es('Perfil «{0}» creado (de prueba): no se guarda.', r.nombre), boton: es('Quitarlo'), f: () => A.eliminarPerfilPrueba(r.dir) };
        repintarAjustes();
        return;
      }
      if (a === 'eliminarSi') {
        const B = A.B(); if (!B) return;
        const nombre = (A.perfil() || {}).nombre || B.dir, eraPrueba = !!B.prueba;
        PB = false; AJ = null; AJaviso = '';
        leyendo(cont);
        const d = await A.eliminarPerfilPrueba(B.dir);
        AJdeshacer = { texto: es(eraPrueba ? 'Perfil de prueba «{0}» quitado.' : 'Perfil «{0}» eliminado (de prueba): tu carpeta no se toca.', nombre), boton: es('Deshacer'), f: () => A.restaurarPerfil(d) };
        repintarAjustes();
        return;
      }
      if (a === 'deshacer' && AJdeshacer) {
        const f = AJdeshacer.f;
        AJdeshacer = null; AJ = null; NP = null; PB = false;
        leyendo(cont);
        await f();
        repintarAjustes();
      }
    }
    /** Sin ningún perfil: el formulario para crear uno de prueba */
    function pintarSinPerfilEn(cont) {
      if (!NP) NP = npVacio();
      cont.innerHTML = `<div class="idi idi-en-ajustes">${avisoHtml()}
        <section class="idi-caja"><h3>${esc(es('Aún no tienes perfil de idiomas'))}</h3>
          <p class="idi-ayuda">${esc(es('Créalo en VS Code (Panel Oposición › Idiomas) para que se guarde en tu carpeta, o crea aquí uno de prueba para ver cómo es.'))}</p>
          ${nuevoPerfilHtml(true)}</section></div>`;
      conectarAjustes(cont);
    }
    /** En la ventana de Ajustes (ajustes.js): el recuadro es suyo, con sus manejadores */
    function pintarAjustesEn(cont) {
      const B = A.B();
      if (!AJ) {
        AJ = JSON.parse(JSON.stringify(A.perfil()));
        AJ.compromisos = AJ.compromisos || []; AJ.medios = AJ.medios || []; AJ.ajustes = AJ.ajustes || {}; AJ.idiomas = AJ.idiomas || {};
      }
      const P = AJ, segundo = P.segundo || 'fr';
      const sel = (id, v) => `<select data-aj-nivel="${id}">${A.NIVELES.map((n) => `<option ${n === v ? 'selected' : ''}>${n}</option>`).join('')}</select>`;
      cont.innerHTML = `<div class="idi idi-en-ajustes">
        ${avisoHtml()}
        <section class="idi-caja"><h3>${esc(es('Perfil'))}</h3>
          <p><b>${esc(P.nombre || '')}</b> <span class="tenue">· ${B.prueba ? esc(es('de prueba (creado aquí)')) : `${esc(es('carpeta'))} <code>${esc(B.dir)}</code>`}</span></p>
          ${B.perfiles.length > 1 ? `<label class="idi-fila">${esc(es('Cambiar a'))} <select data-perfil>${B.perfiles.map((p) => `<option value="${esc(p.dir)}" ${p.dir === B.dir ? 'selected' : ''}>${esc(p.nombre)}${p.prueba ? ` ${esc(es('(de prueba)'))}` : ''}</option>`).join('')}</select></label>` : ''}
          ${perfilAccionesHtml(B)}</section>
        <section class="idi-caja"><h3>${esc(es('Nivel orientativo'))}</h3>
          <div class="idi-form">${['en', segundo].map((l) => `<label class="idi-fila">${esc(nomEs(l))} ${sel(l, (P.idiomas[l] || {}).nivel || 'B1')}</label>`).join('')}</div></section>
        <section class="idi-caja"><h3>${esc(es('Idioma del panel'))}</h3>
          <p class="idi-ayuda">${esc(es('Todo el panel —botones, fichas, explicaciones, correcciones— en la lengua que estudias, o en castellano.'))}</p>
          <div class="segmentos" role="radiogroup" aria-label="${esc(es('Idioma del panel'))}">
            <button type="button" role="radio" data-aj-fichas="lengua" aria-pressed="${P.ajustes.idiomaFichas !== 'es'}" aria-checked="${P.ajustes.idiomaFichas !== 'es'}">${esc(es('Idioma estudiado'))}</button>
            <button type="button" role="radio" data-aj-fichas="es" aria-pressed="${P.ajustes.idiomaFichas === 'es'}" aria-checked="${P.ajustes.idiomaFichas === 'es'}">${esc(es('Castellano'))}</button></div>
          <p class="tenue idi-mini">${esc(es('El cambio se aplica al guardar los ajustes.'))}</p></section>
        <section class="idi-caja"><h3>${esc(es('Sesiones'))}</h3>
          <label class="idi-fila">${esc(es('Ejercicios por sesión'))} <input type="number" data-aj-n min="4" max="40" value="${P.ajustes.ejercicios || 10}"></label></section>
        <section class="idi-caja"><h3>${esc(es('Compromisos'))}</h3><div class="idi-aj-reglas">${reglasHtml(P.compromisos)}</div></section>
        <section class="idi-caja"><h3>${esc(es('Medios de suscripción'))} <span class="tenue">${esc(es('(fase 4)'))}</span></h3>
          <p class="idi-ayuda">${esc(es('Un enlace por línea (por ejemplo, la sección de un periódico). Solo se descargarán estos, una vez por semana, desde tu navegador y con tu sesión iniciada; se borran al renovarse y no salen de este Mac. El riesgo frente a las condiciones de uso de cada medio es tuyo.'))}</p>
          <textarea class="idi-aj-medios" rows="4" placeholder="https://www.economist.com/finance-and-economics">${esc(P.medios.join('\n'))}</textarea></section>
        <section class="idi-caja"><h3>${esc(es('Herramientas locales'))}</h3>
          <p class="tenue">${esc(es('Las herramientas locales (LanguageTool, el modelo local, las voces de Piper, ffmpeg y whisper) son del panel de VS Code: la app aún no las usa.'))}</p></section>
        <p class="idi-acciones"><button type="button" class="primario" data-aj="guardar">${esc(es('Guardar ajustes'))}</button>
          <button type="button" class="idi-boton" data-aj="descartar">${esc(es('Descartar cambios'))}</button></p>
        <p class="tenue idi-mini">${esc(es('Cambios de prueba: no se guardan (esta versión de la app solo lee).'))}</p>
      </div>`;
      AJaviso = '';
      conectarAjustes(cont);
    }
    /** Los manejadores del recuadro (es nuevo cada vez: ajustes.js lo rehace al repintar) */
    function conectarAjustes(cont) {
      // los compromisos del perfil nuevo o los del perfil a la vista
      const reglasDe = (t) => (t.closest('.idi-aj-np-reglas') ? (NP && NP.compromisos) : (AJ && AJ.compromisos));
      const repintarReglas = (t) => {
        const z = t.closest('.idi-aj-np-reglas, .idi-aj-reglas'), xs = reglasDe(t);
        if (z && xs) z.innerHTML = reglasHtml(xs);
      };
      cont.addEventListener('click', (ev) => {
        const t = ev.target;
        if (!t.closest) return;
        const ap = t.closest('[data-aj-perfil]');
        if (ap) { if (NP) leerNP(cont); accionPerfil(ap.dataset.ajPerfil, cont); return; }
        const xs = reglasDe(t);
        if (t.closest('[data-nueva-regla]') && xs) { xs.push({ lengua: (NP && t.closest('.idi-aj-np-reglas') ? NP.segundo : (AJ && AJ.segundo)) || 'fr', cada: 'semana', dias: [], minutos: 30, desde: hoyIso() }); repintarReglas(t); return; }
        const qr0 = t.closest('[data-quitar-regla]');
        if (qr0 && xs) { xs.splice(Number(qr0.dataset.quitarRegla), 1); repintarReglas(t); return; }
        if (!AJ) return;
        const fi = t.closest('[data-aj-fichas]');
        if (fi) { AJ.ajustes.idiomaFichas = fi.dataset.ajFichas; cont.querySelectorAll('[data-aj-fichas]').forEach((x) => { x.setAttribute('aria-pressed', String(x === fi)); x.setAttribute('aria-checked', String(x === fi)); }); return; }
        const aj = t.closest('[data-aj]');
        if (aj && aj.dataset.aj === 'guardar') { AJdeshacer = null; guardarAjustes(cont); return; }
        if (aj && aj.dataset.aj === 'descartar') { AJ = null; window.Ajustes.repintar('idiomas'); return; }
      });
      cont.addEventListener('change', (ev) => {
        const t = ev.target;
        if (t.matches('[data-np], [data-np-nivel]')) { leerNP(cont); return; }
        const enNuevo = !!t.closest('.idi-aj-np-reglas');
        if (!AJ && !enNuevo) return;
        if (t.matches('[data-perfil]')) {
          AJ = null; NP = null; PB = false; AJdeshacer = null;
          cont.innerHTML = `<p class="aj-nota">${esc(es('Leyendo tus idiomas…'))}</p>`;
          A.cambiarPerfil(t.value).then(() => window.Ajustes.repintar('idiomas'));
          return;
        }
        const f = t.closest('.idi-regla-ed');
        if (!f) return;
        const lista = enNuevo ? NP && NP.compromisos : AJ.compromisos;
        const r = lista && lista[Number(f.dataset.i)]; if (!r) return;
        if (t.matches('[data-dia]')) { const d = Number(t.dataset.dia); r.dias = (r.dias || []).filter((x) => x !== d); if (t.checked) r.dias.push(d); r.dias.sort(); return; }
        if (t.matches('[data-r]')) {
          const k = t.dataset.r; r[k] = t.type === 'number' ? (t.value === '' ? null : Number(t.value)) : t.value;
          if (k === 'cada') { r.desde = hoyIso(); if (r.cada === 'dia') r.dias = []; repintarReglas(t); }
        }
      });
    }
    function reglasHtml(reglas) {
      const lenguas = { cualquiera: es('Cualquier idioma'), en: nomEs('en'), fr: nomEs('fr') };
      const dias = es('L,M,X,J,V,S,D').split(',');
      const fila = (r, i) => `<div class="idi-regla-ed" data-i="${i}">
        <select data-r="lengua">${Object.entries(lenguas).map(([k, v]) => `<option value="${k}" ${r.lengua === k ? 'selected' : ''}>${esc(v)}</option>`).join('')}</select>
        <select data-r="cada"><option value="dia" ${r.cada === 'dia' ? 'selected' : ''}>${esc(es('cada día'))}</option><option value="semana" ${r.cada === 'semana' ? 'selected' : ''}>${esc(es('cada semana'))}</option>
          <option value="semanas" ${r.cada === 'semanas' ? 'selected' : ''}>${esc(es('cada varias semanas'))}</option></select>
        ${r.cada === 'semanas' ? `<label>${es('cada {0} semanas', `<input type="number" min="2" max="8" data-r="n" value="${r.n || 2}">`)}</label>` : ''}
        ${r.cada !== 'dia' ? `<span class="idi-dias" title="${esc(es('Días concretos (opcional)'))}">${DIAS.map((d, j) => `<label><input type="checkbox" data-dia="${j + 1}" ${(r.dias || []).includes(j + 1) ? 'checked' : ''}>${esc(dias[j] || d)}</label>`).join('')}</span>` : ''}
        <label><input type="number" min="0" max="600" step="5" data-r="minutos" value="${r.minutos || ''}" placeholder="—"> min</label>
        <button type="button" class="idi-x" data-quitar-regla="${i}" title="${esc(es('Quitar'))}" aria-label="${esc(es('Quitar'))}">✕</button></div>`;
      return `${reglas.map(fila).join('') || `<p class="tenue">${esc(es('Sin compromisos: sesiones cuando quieras.'))}</p>`}
        <p class="tenue idi-mini">${esc(es('Minutos vacíos = basta con hacer una sesión.'))}</p><button type="button" class="idi-boton" data-nueva-regla>${esc(es('+ Añadir compromiso'))}</button>`;
    }
    function guardarAjustes(cont) {
      const P = AJ;
      const idiomas = { ...P.idiomas };
      cont.querySelectorAll('[data-aj-nivel]').forEach((s) => { idiomas[s.dataset.ajNivel] = { ...(idiomas[s.dataset.ajNivel] || {}), nivel: s.value }; });
      const medios = cont.querySelector('.idi-aj-medios').value.split('\n').map((s) => s.trim()).filter((s) => /^https?:\/\//.test(s));
      const n = Number(cont.querySelector('[data-aj-n]').value) || 10;
      const antes = A.perfil();
      const cambiaUI = ((antes.ajustes || {}).idiomaFichas === 'es') !== (P.ajustes.idiomaFichas === 'es');
      A.PR.perfil = { ...antes, idiomas: { ...antes.idiomas, ...idiomas }, compromisos: P.compromisos, medios,
        ajustes: { ...(antes.ajustes || {}), ejercicios: Math.max(4, Math.min(40, n)), idiomaFichas: P.ajustes.idiomaFichas || 'lengua' } };
      AJ = null;
      // Idiomas, si está a la vista, pasa ya a lo guardado (en la lengua elegida, si ha cambiado) con el aviso de prueba
      if (A.aLaVista()) { if (cambiaUI) A.cambiarModoUI().then(() => A.ponerBandaPrueba()); else { A.refrescar(); A.ponerBandaPrueba(); } }
      AJaviso = es('Ajustes guardados (de prueba).');
      window.Ajustes.repintar('idiomas');
    }

    // ================================================================ lo que llama idiomas.js
    return {
      nombre: 'personal',
      habilitarMarcas, abrirAlta, buscarEnCajon, pintarAjustesEn, pintarSinPerfilEn,
      vistas: {
        diccionario: () => { pintarDicc(); pintarCajon(); },
        libreta: () => { pintarCajon(); return pintarLibreta(); },
      },
      refrescar(v) { if (v === 'diccionario') pintarDicc(); else if (v === 'libreta') pintarLibreta(); },
      /** Al cambiar de vista (antes de pintarla): fuera la barra; el cajón, tras pintar */
      salir() { quitarBarra(); setTimeout(pintarCajon, 0); },
      cambioModo() { if (CJ) CJ.dataset.firma = ''; },
      deshacer() { AJ = null; },   // (crear o quitar un perfil no se deshace aquí: tiene su «Deshacer» en Ajustes)
      atras: () => ({}),
      clic(ev, t) {
        const v = A.vista();
        if (v === 'diccionario') {
          if (t.closest('[data-d="nueva"]')) { abrirAlta({ texto: '' }); return true; }
          const ed = t.closest('[data-editar]');
          if (ed) { const x = A.miDicc().find((y) => y.id === ed.dataset.editar); if (x) abrirAlta({ ...x }); return true; }
          const bo = t.closest('[data-borrar]');
          if (bo) { borrarEntrada(bo.dataset.borrar); A.avisar(ui('Entrada borrada (de prueba).')); pintarDicc(); return true; }
        }
        return false;
      },
      entrada(ev, t) {
        if (t.matches('.idi-dfiltro') && A.vista() === 'diccionario') { A.st.mas.diccFiltro = t.value; A.recordar(); pintarDicc(); return true; }
        return false;
      },
      escape() { if (barra) { quitarBarra(); return true; } return false; },
    };
  },
};
