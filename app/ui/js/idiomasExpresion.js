// Pantalla Idiomas, la expresión (main/APP.md §14): Expresión escrita (tareas con su estructura, expresiones útiles y el banco de
// expresiones; tus escritos con la rúbrica), Expresión oral (preguntas del tribunal con la voz del Mac, exponer un texto y leerlo en
// voz alta, con sus tiempos) y la sesión tipo Examen (BOE-A-2025-26902) paso a paso, con su informe. Lo mismo que el panel
// (main/extension/media/idiomasPracticas.js) SIN grabar ni corregir solo: la app no tiene micrófono ni LanguageTool ni el modelo
// local (siguen en VS Code); la valoración es tuya, con la rúbrica, frente al texto modelo. Todo es DE PRUEBA: en memoria.
// Desde el 7/12/2026, como vista previa: el grabador del panel (Grabar, Terminar, Corregir, Escucharla, Grabar otra vez) en el oral y
// en los pasos orales del examen, sin micrófono (reloj y nivel simulados; «Corregir» transcribe de prueba con trabajos.js), y
// «Corregir» en los escritos, con sus pasos y los controles objetivos de idiomasTextos.js (los de verdad: un resumen fuera de tema es 0).
// Direcciones: #idiomas?vista=escritura · ?vista=escribir · ?vista=escrito&id=<id> · ?vista=oral · ?vista=examen
'use strict';
window.IdiomasExpresion = {
  crear(A) {
    const { esc, ui } = A;
    A.textos({
      en: {
        'Terminar y valorarlo': 'Finish and assess it',
        'La corrección automática (LanguageTool y el modelo local) sigue en VS Code: valóralo tú con la rúbrica y compáralo con el texto modelo.': 'Automatic correction (LanguageTool and the local model) is still in VS Code: assess it yourself with the rubric and compare it with the model text.',
        'Escrito terminado (de prueba): no se guarda.': 'Writing finished (test): it is not saved.',
        'Valoración guardada (de prueba).': 'Assessment saved (test).',
        'Grabar de verdad sigue en VS Code: aquí el grabador es una vista previa y no usa el micrófono.': 'Real recording is still in VS Code: here the recorder is a preview and does not use the microphone.',
        'Responde en voz alta': 'Answer out loud',
        'Escuchar cómo suena': 'Hear how it sounds',
        'Exponer': 'Present',
        'He terminado': 'I have finished',
        'Exposición': 'Presentation',
        'Tiempo de cada paso': 'Time for each step',
        'Valora tu resumen': 'Assess your summary',
        'Examen terminado (de prueba): no se guarda.': 'Exam finished (test): it is not saved.',
        'Las grabaciones, su transcripción y la corrección automática siguen en VS Code.': 'Recordings, their transcription and automatic correction are still in VS Code.',
        'Preguntas que te hizo el tribunal': 'Questions the panel asked you',
        'Paso hecho sin grabar.': 'Step done without recording.',
        'Lee el texto en voz alta: luego puedes oír cómo suena con la voz del Mac.': 'Read the text out loud: then you can hear how it sounds with the Mac voice.',
      },
      fr: {
        'Terminar y valorarlo': 'Terminer et l’évaluer',
        'La corrección automática (LanguageTool y el modelo local) sigue en VS Code: valóralo tú con la rúbrica y compáralo con el texto modelo.': 'La correction automatique (LanguageTool et le modèle local) reste dans VS Code : évaluez-le vous-même avec la grille et comparez-le au texte modèle.',
        'Escrito terminado (de prueba): no se guarda.': 'Écrit terminé (à l’essai) : il n’est pas enregistré.',
        'Valoración guardada (de prueba).': 'Évaluation enregistrée (à l’essai).',
        'Grabar de verdad sigue en VS Code: aquí el grabador es una vista previa y no usa el micrófono.': 'Le vrai enregistrement reste dans VS Code : ici, l’enregistreur est un aperçu et n’utilise pas le micro.',
        'Responde en voz alta': 'Répondez à voix haute',
        'Escuchar cómo suena': 'Écouter comment ça sonne',
        'Exponer': 'Exposer',
        'He terminado': 'J’ai terminé',
        'Exposición': 'Exposé',
        'Tiempo de cada paso': 'Temps de chaque étape',
        'Valora tu resumen': 'Évaluez votre résumé',
        'Examen terminado (de prueba): no se guarda.': 'Examen terminé (à l’essai) : il n’est pas enregistré.',
        'Las grabaciones, su transcripción y la corrección automática siguen en VS Code.': 'Les enregistrements, leur transcription et la correction automatique restent dans VS Code.',
        'Preguntas que te hizo el tribunal': 'Questions posées par le jury',
        'Paso hecho sin grabar.': 'Étape faite sans enregistrement.',
        'Lee el texto en voz alta: luego puedes oír cómo suena con la voz del Mac.': 'Lisez le texte à voix haute : ensuite, vous pouvez écouter comment il sonne avec la voix du Mac.',
      },
    });
    const principal = () => A.principal();
    const l = () => A.lengua();
    const enL = () => A.enL();
    const reloj = (s) => A.reloj(Math.max(0, s));
    const TIPOS_TAREA = { opinion: 'Opinión', carta: 'Carta', correo: 'Correo', replica: 'Réplica', informe: 'Informe', propuesta: 'Propuesta', critica: 'Crítica', nota: 'Nota' };
    const RUBRICA = [['tarea', 'Cumplimiento de la tarea'], ['coherencia', 'Coherencia y cohesión'], ['registro', 'Registro y adecuación'],
      ['correccion', 'Corrección gramatical y ortográfica'], ['vocabulario', 'Riqueza y precisión del vocabulario']];
    const BANDAS = ['Insuficiente', 'Flojo', 'Suficiente', 'Bien', 'Excelente'];
    const NOMBRE_ORAL = { lectura: 'Lectura en voz alta', exposicion: 'Exposición sobre un texto', tribunal: 'Preguntas del tribunal', resumen: 'Lectura de tu resumen' };
    const BLOQUE_TRIB = { texto: 'sobre el texto', economia: 'economía', opinion: 'opinión', motivacion: 'motivación', actualidad: 'actualidad', comercio: 'comercio',
      presentacion: 'presentación', europa: 'Europa', espana: 'España', cultura: 'cultura' };
    /** Nota sobre 10 de los cinco criterios (0–4): la de idiomasTextos.js, o la misma regla si no se pudo cargar */
    const notaRubrica = (c) => {
      const X = A.M().X;
      if (X && X.notaRubrica) return X.notaRubrica(c);
      const xs = RUBRICA.map(([k]) => Number((c[k] || {}).nota));
      if (xs.some((x) => !Number.isFinite(x))) return null;
      return Math.round((xs.reduce((a, b) => a + Math.max(0, Math.min(4, b)), 0) / (4 * xs.length)) * 100) / 10;
    };
    const sello = () => { const d = new Date(), z = (n) => String(n).padStart(2, '0'); return `${d.getFullYear()}-${z(d.getMonth() + 1)}-${z(d.getDate())}_${z(d.getHours())}${z(d.getMinutes())}${z(d.getSeconds())}`; };
    const cab = (titulo, extra = '') => `<div class="idi-barra"><a href="${A.dir()}" class="idi-volver">← ${esc(ui('Inicio'))}</a><h2>${titulo}</h2>${extra}</div>`;
    let tic = null;
    const conReloj = (fn) => { clearInterval(tic); fn(); tic = setInterval(() => { if (!principal() || !principal().querySelector('.idi')) { clearInterval(tic); return; } fn(); }, 1000); };
    const parar = () => { clearInterval(tic); tic = null; A.pararVoz(); };
    /** Pregunta de sí o no en la página (la envoltura de la app no enseña los confirm() del navegador) */
    function confirmar(texto) {
      return new Promise((resolver) => {
        document.querySelectorAll('.idi-dlg-fondo').forEach((x) => x.remove());
        const fondo = document.createElement('div');
        fondo.className = 'idi-dlg-fondo';
        fondo.innerHTML = `<div class="idi-dlg" role="alertdialog" aria-label="${esc(texto)}"><p>${esc(texto)}</p>
          <p class="idi-acciones"><button type="button" class="primario" data-si>${esc(ui('Sí'))}</button><button type="button" class="idi-boton" data-no>${esc(ui('No'))}</button></p></div>`;
        document.body.appendChild(fondo);
        const fin = (si) => { fondo.remove(); resolver(si); };
        fondo.querySelector('[data-si]').onclick = () => fin(true);
        fondo.querySelector('[data-no]').onclick = () => fin(false);
        fondo.addEventListener('mousedown', (e) => { if (e.target === fondo) fin(false); });
        fondo.addEventListener('keydown', (e) => { if (e.key === 'Escape') { e.stopPropagation(); fin(false); } });
        fondo.querySelector('[data-no]').focus();
      });
    }
    const P = { tareas: null, expresiones: null, tribunal: null, lenguaDatos: null, escritos: null, W: null, ver: null };
    const rapidez = () => Math.max(1, Number(window.TCEE_PRUEBA_RAPIDEZ) || 1);

    // ================================================================ grabar (vista previa): como pintarGrabador del panel, sin micrófono
    // Grabar → Grabando (reloj y nivel simulado) → Grabado (Corregir, Escucharla, Grabar otra vez) → Transcribiendo (trabajos.js) → hecho.
    // Cada grabación terminada va a «Mis grabaciones», de prueba: sin audio ni transcripción.
    const GR = { actual: null, tic: null, prueba: [] };   // actual: {fase, clase, inicio, segundos, id}
    function grabadorHtml() {
      const a = GR.actual;
      if (a && a.fase === 'grabando') {
        const sg = (Date.now() - a.inicio) / 1000;
        return `<h3>🔴 ${esc(ui('Grabando'))} <span class="idi-gr-reloj">${reloj(sg)}</span></h3><div class="idi-grab-nivel"><i style="width:${A.nivelSimulado(sg)}%"></i></div>
          <p class="idi-aviso suave">${esc(ui('Vista previa: no se graba nada (la app todavía no usa el micrófono).'))}</p>
          <p class="idi-acciones"><button type="button" class="primario" data-x="grabParar">⏹ ${esc(ui('Terminar'))}</button><button type="button" class="idi-boton" data-x="grabDescartar">${esc(ui('Descartar'))}</button></p>`;
      }
      if (a && a.fase === 'grabado') {
        return `<h3>✓ ${esc(ui('Grabado'))} <span class="tenue idi-mini">${reloj(a.segundos)}</span></h3>
          <p class="idi-ayuda">${esc(ui('Al pulsar «Corregir» se transcribe en el Mac (whisper trabaja a tope un rato) y se valora.'))}</p>
          <p class="idi-acciones"><button type="button" class="primario" data-x="grabCorregir">${esc(ui('Corregir'))}</button><button type="button" class="idi-boton" disabled title="${esc(ui('Grabación de prueba: no hay sonido (la app todavía no graba).'))}">▶ ${esc(ui('Escucharla'))}</button><button type="button" class="idi-boton" data-x="grabOtra">${esc(ui('Grabar otra vez'))}</button></p>`;
      }
      if (a && a.fase === 'transcribiendo') {
        const T = A.trabajos(), tr = T && T.de(a.id);
        if (tr) {
          return `<h3>⏳ ${esc(ui('Transcribiendo…'))} <span data-trabajo-pct="${esc(a.id)}">${tr.pct} %</span></h3><div class="idi-carga"><span data-trabajo-barra="${esc(a.id)}" style="width:${tr.pct}%"></span></div>
            <p class="tenue idi-mini">${esc(ui(tr.estado === 'en cola' ? 'En cola para transcribir…' : 'whisper trabaja en el Mac; suele tardar menos que la grabación.'))}</p>`;
        }
        a.fase = 'hecho';
      }
      if (a && a.fase === 'hecho') {
        return `<h3>✓ ${esc(ui('Corregida (de prueba)'))}</h3><p class="tenue">${esc(ui('La transcripción y la valoración de prueba no tienen contenido: la app todavía no graba. Las de verdad, en VS Code.'))}</p>
          <p class="idi-acciones"><button type="button" class="idi-boton" data-x="grabOtra">${esc(ui('Grabar otra vez'))}</button></p>`;
      }
      return `<h3>🎙 ${esc(ui('Grabar'))}</h3><p class="idi-acciones"><button type="button" class="primario" data-x="grabEmpezar">● ${esc(ui('Empezar a grabar'))}</button></p>
        <p class="tenue idi-mini">${esc(ui('Vista previa: la app todavía no usa el micrófono; practica en voz alta con el reloj.'))}</p>`;
    }
    const faseGrab = () => (GR.actual && GR.actual.fase) || 'inicio';
    const grabadorCaja = () => { const h = grabadorHtml(); return `<section class="idi-caja idi-grabador" data-fase="${faseGrab()}">${h}</section>`; };
    function repintarGrabador() { const z = principal() && principal().querySelector('.idi-grabador'); if (z) { z.innerHTML = grabadorHtml(); z.dataset.fase = faseGrab(); } }
    function grabEmpezar(clase) {
      A.pararVoz();
      GR.actual = { fase: 'grabando', clase, inicio: Date.now(), segundos: 0, id: null };
      clearInterval(GR.tic);
      GR.tic = setInterval(() => {
        const a = GR.actual, pr = principal();
        if (!a || a.fase !== 'grabando') { clearInterval(GR.tic); GR.tic = null; return; }
        const sg = (Date.now() - a.inicio) / 1000;
        const r = pr && pr.querySelector('.idi-gr-reloj'); if (r) r.textContent = reloj(sg);
        const n = pr && pr.querySelector('.idi-grabador .idi-grab-nivel i'); if (n) n.style.width = `${A.nivelSimulado(sg)}%`;
      }, 250);
      repintarGrabador();
    }
    /** Terminar (o pasar a otra cosa mientras se graba): la grabación va a «Mis grabaciones», sin corregir; en el examen, también a su informe */
    function grabParar(descartar) {
      const a = GR.actual; if (!a || a.fase !== 'grabando') return;
      clearInterval(GR.tic); GR.tic = null;
      if (descartar) { GR.actual = null; repintarGrabador(); return; }
      a.segundos = Math.max(1, Math.round((Date.now() - a.inicio) / 1000));
      a.fase = 'grabado';
      a.id = `oral:${sello()}`;
      const g = { id: a.id, fecha: new Date(a.inicio).toISOString(), lengua: l(), clase: a.clase, segundos: a.segundos, estado: 'sin corregir', prueba: true };
      GR.prueba.push(g);
      if (E && A.vista() === 'examen') { (E.grabs = E.grabs || []).push(a.id); E.grabsPasos = { ...(E.grabsPasos || {}), [PASOS_EX[E.paso][0]]: true }; }
      repintarGrabador();
    }
    /** Al pasar a otra pregunta, paso o ejercicio: lo que se grababa se termina y el grabador vuelve a empezar */
    function grabSoltar() { if (GR.actual && GR.actual.fase === 'grabando') grabParar(false); GR.actual = null; }
    /** Corregir una o varias grabaciones de prueba: transcribirlas (trabajos.js, en la cola de whisper con el cante y las clases) */
    function transcribirGrab(g, desdeExamen) {
      const T = A.trabajos(); if (!T || !g) return;
      T.transcribir({ id: g.id, codigo: desdeExamen ? 'Examen' : 'Oral', que: `grabación ${desdeExamen ? 'del examen ' : ''}«${NOMBRE_ORAL[g.clase] || g.clase}»`, ir: A.dir({ vista: desdeExamen ? 'examen' : 'oral' }), duracion: g.segundos });
      g.estado = 'transcribiendo';
    }
    function grabCorregir() {
      const a = GR.actual; if (!a || a.fase !== 'grabado') return;
      transcribirGrab(GR.prueba.find((g) => g.id === a.id), false);
      a.fase = 'transcribiendo';
      repintarGrabador();
    }
    // trabajos.js avisa de su avance; al terminar (o al cancelarse) cambia el estado de las grabaciones de prueba
    if (A.trabajos()) A.trabajos().escuchar((ev) => {
      const T = A.trabajos(), fin = ev.terminados || [];
      let cambio = false;
      for (const g of GR.prueba) {
        if (g.estado !== 'transcribiendo' || T.de(g.id)) continue;
        g.estado = fin.includes(g.id) ? 'corregida' : 'sin corregir';   // si no terminó, se canceló
        cambio = true;
      }
      if (GR.actual && GR.actual.fase === 'transcribiendo' && !T.de(GR.actual.id)) GR.actual.fase = fin.includes(GR.actual.id) ? 'hecho' : 'grabado';
      const pr = principal();
      if (!pr || !pr.querySelector('.idi') || !location.hash.startsWith('#idiomas')) return;
      if (ev.tipo === 'avance') {
        for (const el of pr.querySelectorAll('.idi-grabador [data-trabajo-pct], .idi-ex-grabs [data-trabajo-pct], .idi-grab-ver [data-trabajo-pct]')) { const tr = T.de(el.dataset.trabajoPct); if (tr) el.textContent = `${tr.pct} %`; }
        for (const el of pr.querySelectorAll('.idi-grabador [data-trabajo-barra]')) { const tr = T.de(el.dataset.trabajoBarra); if (tr) el.style.width = `${tr.pct}%`; }
        return;
      }
      if (pr.querySelector('.idi-grabador')) repintarGrabador();
      if (pr.querySelector('.idi-ex-grabs-caja') && E) pr.querySelector('.idi-ex-grabs-caja').innerHTML = grabsExamenHtml();
      if (cambio && A.vista() === 'oral' && !O.modo) pOral();
      if (A.vista() === 'oral' && O.modo === 'grabacion' && O.ver && O.ver.prueba) pintarGrabacion(O.ver);
    });

    /** Tareas, expresiones y preguntas del tribunal del paquete, en la lengua del panel (se leen una vez por lengua y modo) */
    async function datos() {
      const k = `${l()}|${A.idiomaUI()}`;
      if (P.lenguaDatos !== k) {
        const [e, x, t] = await Promise.all([A.leerPaquete(l(), 'escritura.json'), A.leerPaquete(l(), 'expresiones.json'), A.leerPaquete(l(), 'tribunal.json')]);
        P.tareas = (e && e.tareas) || []; P.expresiones = (x && x.funciones) || []; P.tribunal = (t && t.preguntas) || []; P.lenguaDatos = k;
      }
    }
    /** Lo que hay en una carpeta del perfil que puede no existir aún (escritos/, audio/): sin pedirla si no está */
    async function subcarpeta(nombre) {
      const B = A.B();
      if (!(await window.Datos.lista(B.dir)).some((e) => e.carpeta && e.nombre === nombre)) return [];
      return window.Datos.lista(`${B.dir}/${nombre}`);
    }
    /** Tus escritos: los del perfil (escritos/) y los de prueba; sin el texto entero en la lista */
    async function escritos() {
      if (!P.escritos) {
        const B = A.B();
        const fs = (await subcarpeta('escritos')).filter((e) => !e.carpeta && e.nombre.endsWith('.json'));
        const xs = [];
        await A.enParalelo(fs, 6, async (e) => { const x = await window.Datos.json(`${B.dir}/escritos/${e.nombre}`); if (x && x.id) xs.push(x); });
        P.escritos = xs;
      }
      const porId = new Map(P.escritos.map((e) => [e.id, e]));
      for (const [id, e] of A.PR.escritos) porId.set(id, e);
      return [...porId.values()].filter((e) => e.lengua === l()).sort((a, b) => String(b.fecha).localeCompare(String(a.fecha)));
    }
    const tituloTarea = (t) => (enL() ? t.titulo || t.titulo_es : t.titulo_es) || '';
    const tituloEscrito = (e) => { const t = e.tareaId && (P.tareas || []).find((x) => x.id === e.tareaId); return (t && tituloTarea(t)) || e.titulo || ''; };

    // ================================================================ Expresión escrita: tareas y tus escritos
    async function pEscritura() {
      const pr = principal();
      pr.innerHTML = A.marco('idi-v-escritura', `${cab(`✍️ ${esc(ui('Expresión escrita'))}`)}${A.bandaPrueba()}<div class="idi-esc"><p class="cargando">${esc(ui('Cargando…'))}</p></div>`);
      await datos();
      const xs = await escritos();
      if (A.vista() !== 'escritura') return;
      const f = (A.st.mas.escFiltro = A.st.mas.escFiltro || { nivel: '', tipo: '' });
      const ts = P.tareas.filter((t) => (!f.nivel || t.nivel === f.nivel) && (!f.tipo || t.tipo === f.tipo));
      pr.querySelector('.idi-esc').innerHTML = `<div class="idi-cuerpo"><div class="idi-izq">
          <section class="idi-caja"><h3>${esc(ui('Resumir un texto'))}</h3><p class="idi-ayuda">${esc(ui('Los resúmenes se hacen desde la biblioteca: así se corrigen frente a las ideas del texto.'))}</p>
            <p class="idi-acciones"><a class="idi-boton" href="${A.dir({ vista: 'biblioteca', modo: 'lectura' })}">📖 ${esc(ui('Comprensión lectora'))}</a><a class="idi-boton" href="${A.dir({ vista: 'biblioteca', modo: 'escucha' })}">🎧 ${esc(ui('Comprensión auditiva'))}</a></p></section>
          <section class="idi-caja"><h3>${esc(ui('Mis escritos'))}</h3>${xs.length ? `<ul class="idi-hist idi-escritos">${xs.map((e) => `<li${A.PR.escritos.has(e.id) ? ' class="prueba"' : ''}><a href="${A.dir({ vista: 'escrito', id: e.id })}">
            <span>${esc(A.fechaCorta(e.fecha))}</span><span>${esc(e.clase === 'resumen' ? `${ui('Resumen')} · ${e.titulo || ''}` : tituloEscrito(e))}</span><span>${e.nota != null ? `${e.nota}/10` : '—'}</span></a></li>`).join('')}</ul>`
            : `<p class="tenue">${esc(ui('Aún no has corregido ninguno.'))}</p>`}</section>
        </div><section class="idi-der">
          <div class="idi-filtros"><select data-ef="nivel"><option value="">${esc(ui('Todos los niveles'))}</option>${A.NIVELES.map((n) => `<option ${f.nivel === n ? 'selected' : ''}>${n}</option>`).join('')}</select>
            <select data-ef="tipo"><option value="">${esc(ui('Todos los tipos'))}</option>${Object.entries(TIPOS_TAREA).map(([k, v]) => `<option value="${k}" ${f.tipo === k ? 'selected' : ''}>${esc(ui(v))}</option>`).join('')}</select></div>
          <div class="idi-textos">${ts.map((t) => `<button type="button" class="idi-ctexto n-${t.nivel}" data-tarea="${esc(t.id)}">
            <span class="idi-carta-fila"><span class="idi-chip-niv">${t.nivel}</span><span class="idi-chip-bloque">${esc(TIPOS_TAREA[t.tipo] ? ui(TIPOS_TAREA[t.tipo]) : t.tipo)}</span><span class="tenue idi-der-auto">${esc(ui('{0}–{1} palabras', t.palabras[0], t.palabras[1]))} · ${esc(ui(t.registro))}</span></span>
            <h4>${esc(tituloTarea(t))}</h4><span class="idi-carta-desc" lang="${l()}">${esc(t.enunciado.slice(0, 220))}${t.enunciado.length > 220 ? '…' : ''}</span></button>`).join('') || `<p class="vacio">${esc(ui('Sin tareas: ejecuta «Sincronizar».'))}</p>`}</div></section></div>`;
    }
    async function pEscribir() {
      const W = P.W;
      if (!W) { A.ir({ vista: 'escritura' }); return; }
      await datos();
      const t = W.tarea, pr = principal();
      pr.innerHTML = A.marco('idi-v-escribir', `${cab(`✍️ ${esc(tituloTarea(t))}`, `<span class="idi-chip-niv n-${t.nivel}">${t.nivel}</span><span class="tenue idi-der-auto">⏱ <span class="idi-w-reloj"></span></span>`)}
        ${A.bandaPrueba()}
        <div class="idi-p-dos"><section class="idi-caja">
          <div class="idi-enunciado" lang="${l()}">${esc(t.enunciado)}</div>
          <p class="tenue idi-mini">${esc(TIPOS_TAREA[t.tipo] ? ui(TIPOS_TAREA[t.tipo]) : t.tipo)} · ${esc(ui('registro {0}', ui(t.registro)))} · ${esc(ui('{0}–{1} palabras', t.palabras[0], t.palabras[1]))}</p>
          <textarea class="idi-resumen idi-w" rows="18" lang="${l()}" spellcheck="false">${esc(W.texto)}</textarea>
          <div class="idi-contador"><span class="idi-cuenta"></span></div>
          <p class="tenue idi-mini">${esc(ui('Vista previa: «Corregir» enseña sus pasos, pero LanguageTool y el modelo local siguen en VS Code; luego lo valoras tú con la rúbrica y el texto modelo.'))}</p>
          <p class="idi-acciones"><button type="button" class="primario" data-x="corregirEscrito" ${W.corr ? 'disabled' : ''}>${esc(ui('Corregir'))}</button></p><div class="idi-w-corr">${corrHtml(W.corr)}</div></section>
        <div><section class="idi-caja"><h3>${esc(ui('Estructura'))}</h3><ol class="idi-estructura">${(t.estructura || []).map((x) => `<li>${esc(x)}</li>`).join('')}</ol></section>
          <section class="idi-caja"><h3>${esc(ui('Expresiones útiles'))}</h3><div class="idi-glos" lang="${l()}">${(t.expresiones || []).map((x) => `<span>${esc(x)}</span>`).join('')}</div>
            <p class="idi-mini tenue">${esc(ui('Más en el banco de expresiones (abajo).'))}</p></section>
          ${bancoExpresiones()}</div></div>`);
      contarW();
      const ta = pr.querySelector('.idi-w'); ta.focus(); ta.setSelectionRange(ta.value.length, ta.value.length);
      conReloj(() => { const r = principal().querySelector('.idi-w-reloj'); if (r && P.W) r.textContent = reloj((Date.now() - P.W.t0) / 1000); });
    }
    function contarW() {
      const W = P.W, pr = principal(); if (!W) return;
      const ta = pr.querySelector('.idi-w'), c = pr.querySelector('.idi-cuenta'); if (!ta || !c) return;
      const t = W.tarea, n = A.palabras(ta.value);
      W.texto = ta.value;
      c.textContent = A.nPal(n);
      c.className = `idi-cuenta ${n < t.palabras[0] ? 'corto' : n > t.palabras[1] ? 'largo' : 'bien'}`;
    }
    function bancoExpresiones() {
      if (!P.expresiones || !P.expresiones.length) return '';
      return `<section class="idi-caja"><h3>${esc(ui('Banco de expresiones'))}</h3>${P.expresiones.map((f) => `<details class="idi-banco"><summary>${esc((enL() ? f.titulo || f.titulo_es : f.titulo_es) || '')}</summary>
        <ul class="idi-expr" lang="${l()}">${f.expresiones.map((x) => `<li><b>${esc(x.texto)}</b> <span class="tenue idi-mini">${esc(x.registro ? ui(x.registro) : '')}${x.nota_es ? ` · ${esc(x.nota_es)}` : ''}</span></li>`).join('')}</ul></details>`).join('')}</section>`;
    }
    /** Los pasos de la corrección (de prueba), como el panel mientras corrige: LanguageTool y luego el modelo local */
    const corrHtml = (c) => (!c ? '' : `<p class="idi-progreso">⏳ ${esc(ui(c.paso === 'lt' ? 'Revisando la gramática y la ortografía con LanguageTool…' : 'Valorando con el modelo local (puede tardar uno o dos minutos)…'))} <span class="tenue idi-mini">${esc(ui('(de prueba)'))}</span></p>`);
    /** «Corregir» una tarea: los dos pasos (de prueba, unos segundos) y luego el escrito, para valorarlo con la rúbrica */
    function corregirEscrito() {
      const W = P.W; if (!W || W.corr) return;
      if (A.palabras(String(W.texto || '').trim()) < 20) { A.avisar(ui('Escribe al menos unas frases (20 palabras) para poder corregirlo.')); return; }
      W.corr = { paso: 'lt' };
      const pintar = () => {
        const pr = principal(); if (!pr || P.W !== W) return;
        const b = pr.querySelector('[data-x="corregirEscrito"]'); if (b) b.disabled = true;
        const z = pr.querySelector('.idi-w-corr'); if (z) z.innerHTML = corrHtml(W.corr);
      };
      pintar();
      setTimeout(() => {
        if (P.W !== W) return;
        W.corr.paso = 'modelo'; pintar();
        setTimeout(() => { if (P.W === W) terminarEscrito(); }, 1400 / rapidez());
      }, 900 / rapidez());
    }
    /** Fin de una tarea: el escrito queda (de prueba) para valorarlo con la rúbrica, como «Corregir» del panel sin las herramientas */
    function terminarEscrito() {
      const W = P.W; if (!W) return;
      const texto = String(W.texto || '').trim();
      if (A.palabras(texto) < 20) { A.avisar(ui('Escribe al menos unas frases (20 palabras).')); return; }
      const t = W.tarea, seg = (Date.now() - W.t0) / 1000;
      const e = { id: `${sello()}_tarea`, fecha: new Date().toISOString(), lengua: l(), clase: 'tarea', texto, palabras: A.palabras(texto), segundos: Math.round(seg),
        tareaId: t.id, titulo: t.titulo_es, extension: t.palabras, modelo: t.modelo || '', errores: null,
        avisos: [ui('LanguageTool sigue en VS Code: sin corrección gramatical automática en la app.'), ui('El modelo local sigue en VS Code: valora tú las ideas y la rúbrica.')], prueba: true };
      A.PR.escritos.set(e.id, e);
      A.PR.sesiones.push({ id: e.id, fecha: new Date(Date.now() - seg * 1000).toISOString(), lengua: l(), tipo: 'escrito', minutos: Math.round(seg / 6) / 10, materias: [], texto: t.id, ejercicios: 1, aciertos: 0, prueba: true });
      P.W = null;
      parar();
      A.ir({ vista: 'escrito', id: e.id });
      setTimeout(() => A.avisar(ui('Escrito terminado (de prueba): no se guarda.')), 60);
    }
    /** Un escrito: tu texto (con lo copiado del texto, si es un resumen), la rúbrica para valorarlo, las ideas y el texto modelo */
    async function pEscrito(params) {
      await datos();
      const id = params.get('id');
      const xs = await escritos();
      const e0 = xs.find((x) => x.id === id) || P.ver;
      if (!e0) { A.ir({ vista: 'escritura' }); return; }
      const e = JSON.parse(JSON.stringify(e0));
      P.ver = e;
      principal().innerHTML = A.marco('idi-v-escrito', `<div class="idi-barra"><a href="${A.dir({ vista: 'escritura' })}" class="idi-volver">← ${esc(ui('Mis escritos'))}</a>
          <h2>✍️ ${esc(e.clase === 'resumen' ? `${ui('Resumen')} · ${e.titulo || ''}` : tituloEscrito(e) || ui('Escrito'))}</h2><span class="tenue">${esc(A.fechaCorta(e.fecha))}</span></div>
        ${A.bandaPrueba()}<div class="idi-esc-res">${escritoHtml(e)}</div>`);
    }
    /** Texto del usuario con los errores de LanguageTool (si los hay, de VS Code) subrayados y lo copiado del texto en morado */
    function marcarTexto(e) {
      const t = e.texto; const marcas = [];
      for (const x of e.errores || []) marcas.push({ a: x.inicio, b: x.inicio + x.largo, cls: x.tipo === 'misspelling' ? 'lt-orto' : 'lt-gram', tit: `${x.mensaje}${(x.sugerencias || []).length ? ` → ${x.sugerencias.join(' / ')}` : ''}` });
      if (e.copiado) for (const fr of e.copiado.fragmentos || []) { const i = t.indexOf(fr); if (i >= 0) marcas.push({ a: i, b: i + fr.length, cls: 'copiado', tit: ui('Copiado del texto') }); }
      marcas.sort((x, y) => x.a - y.a);
      let out = '', pos = 0;
      for (const m of marcas) { if (m.a < pos) continue; out += `${esc(t.slice(pos, m.a))}<span class="${m.cls}" title="${esc(m.tit)}">${esc(t.slice(m.a, m.b))}</span>`; pos = m.b; }
      return (out + esc(t.slice(pos))).replace(/\n/g, '<br>');
    }
    function escritoHtml(e, { examen } = {}) {
      const v = e.valoracion || {};
      const crit = e.auto || v.criterios || {};
      const ideas = e.ideas || [];
      const est = e.ideasEstado || {};
      return `<section class="idi-caja idi-escrito">
        <h3>✍️ ${esc(ui('Corrección'))} ${e.nota != null ? `<span class="idi-nota-grande">${e.nota}<small>/10</small></span>` : ''}</h3>
        ${(e.avisos || []).map((a) => `<p class="idi-aviso suave">${esc(a)}</p>`).join('')}
        ${v.comentario ? `<p class="idi-comentario">🤖 ${esc(v.comentario)}</p>` : ''}
        <div class="idi-esc-dos">
          <div><h4>${esc(ui('Tu texto'))} <span class="tenue idi-mini">${esc(A.nPal(e.palabras))}${e.extension ? ` · ${esc(ui('recomendado {0}–{1}', e.extension[0], e.extension[1]))}` : ''}</span></h4>
            <div class="idi-esc-texto" lang="${e.lengua}">${marcarTexto(e)}</div>
            <p class="idi-mini tenue">${e.errores ? esc(ui('{0} posibles errores de LanguageTool (subrayados: pasa el ratón).', e.errores.length)) : ''}${e.copiado && (e.copiado.fragmentos || []).length ? ` ${esc(ui('En morado, fragmentos copiados del texto ({0} %): en el examen se pide reformular.', Math.round(e.copiado.proporcion * 100)))}` : ''}</p></div>
          <div><h4>${esc(ui('Rúbrica'))} <span class="tenue idi-mini">${esc(e.auto ? ui('(tu valoración)') : v.criterios ? ui('(modelo local; puedes cambiarla)') : ui('(valórala tú)'))}</span></h4>
            <table class="idi-rubrica">${RUBRICA.map(([k, n]) => `<tr><td>${esc(ui(n))}</td><td><select data-crit="${k}">${['—', 0, 1, 2, 3, 4].map((x) => `<option value="${x}" ${crit[k] && Number(crit[k].nota) === x ? 'selected' : ''}>${x === '—' ? '—' : `${x} · ${esc(ui(BANDAS[x]))}`}</option>`).join('')}</select>
              ${crit[k] && crit[k].comentario ? `<div class="idi-mini tenue">${esc(crit[k].comentario)}</div>` : ''}</td></tr>`).join('')}</table>
            ${examen ? '' : `<p class="idi-acciones"><button type="button" class="idi-boton" data-x="guardarValoracion">${esc(ui('Guardar mi valoración'))}</button></p>`}</div></div>
        ${ideas.length ? `<h4>${esc(ui('Ideas del texto'))} <span class="tenue idi-mini">${esc(v.ideas ? ui('(según el modelo local; corrígelo si no estás de acuerdo)') : ui('(marca las que recogiste)'))}</span></h4>
          <ul class="idi-ideas">${ideas.map((x, i) => { const s = est[i + 1] || ''; return `<li class="${s}"><select data-idea="${i + 1}">${[['', '', '¿?'], ['recogida', '✓', 'recogida'], ['parcial', '≈', 'a medias'], ['falta', '✗', 'falta']].map(([k, sg, n]) => `<option value="${k}" ${s === k ? 'selected' : ''}>${sg ? `${sg} ${esc(ui(n))}` : n}</option>`).join('')}</select>
            ${x.principal ? `<b title="${esc(ui('Imprescindible'))}">★</b>` : ''}<span lang="${e.lengua}">${esc(x.idea)}</span></li>`; }).join('')}</ul>` : ''}
        ${(v.inexactitudes || []).length ? `<h4>⚠️ ${esc(ui('Inexactitudes'))}</h4><ul>${v.inexactitudes.map((x) => `<li>${esc(x)}</li>`).join('')}</ul>` : ''}
        ${(v.mejoras || []).length ? `<h4>💡 ${esc(ui('Propuestas de mejora'))}</h4><ul class="idi-mejoras">${v.mejoras.map((m) => `<li><span class="idi-tuya-mal" lang="${e.lengua}">${esc(m.original)}</span> → <b class="idi-bien" lang="${e.lengua}">${esc(m.propuesta)}</b><div class="tenue idi-mini">${esc(m.motivo)}</div></li>`).join('')}</ul>` : ''}
        ${e.resumenModelo ? `<details ${examen ? 'open' : ''}><summary>📄 ${esc(ui('Resumen modelo'))}</summary><p lang="${e.lengua}" class="idi-modelo">${esc(e.resumenModelo)}</p></details>` : ''}
        ${e.modelo ? `<details open><summary>📄 ${esc(ui('Texto modelo'))}</summary><p lang="${e.lengua}" class="idi-modelo">${esc(e.modelo)}</p></details>` : ''}
      </section>`;
    }
    /** Lee la rúbrica y las ideas de la pantalla: {criterios (o null si falta alguno), ideasEstado} */
    function leerValoracion(z, crit0) {
      const criterios = {}; let completo = true;
      z.querySelectorAll('[data-crit]').forEach((s) => { if (s.value === '—') completo = false; else criterios[s.dataset.crit] = { nota: Number(s.value), comentario: ((crit0 || {})[s.dataset.crit] || {}).comentario || '' }; });
      const ideasEstado = {}; z.querySelectorAll('[data-idea]').forEach((s) => { if (s.value) ideasEstado[s.dataset.idea] = s.value; });
      return { criterios: completo ? criterios : null, ideasEstado };
    }
    /** Como autoevaluar de idiomasPracticas.js, en memoria */
    function guardarValoracion() {
      const e = P.ver, z = principal().querySelector('.idi-escrito'); if (!e || !z) return;
      const { criterios, ideasEstado } = leerValoracion(z, e.auto || (e.valoracion || {}).criterios);
      e.ideasEstado = ideasEstado;
      if (criterios) { e.auto = criterios; e.nota = notaRubrica(criterios); }
      A.PR.escritos.set(e.id, JSON.parse(JSON.stringify(e)));
      principal().querySelector('.idi-esc-res').innerHTML = escritoHtml(e);
      A.ponerBandaPrueba();
      A.avisar(ui('Valoración guardada (de prueba).'));
    }

    // ================================================================ Expresión oral (sin grabar: con la voz del Mac y el reloj)
    const O = { modo: null, pre: null, trib: null, t0: 0, tExpo: 0, grabs: null };
    async function grabaciones() {
      if (!O.grabs) {
        const B = A.B();
        const fs = (await subcarpeta('audio')).filter((e) => !e.carpeta && e.nombre.endsWith('.json') && e.nombre !== 'grabando.json');
        const xs = [];
        await A.enParalelo(fs, 6, async (e) => { const g = await window.Datos.json(`${B.dir}/audio/${e.nombre}`); if (g && g.id) xs.push(g); });
        O.grabs = xs;
      }
      return O.grabs.filter((g) => g.lengua === l()).sort((a, b) => String(b.fecha).localeCompare(String(a.fecha))).slice(0, 40);
    }
    async function pOral() {
      parar();
      const pr = principal();
      pr.innerHTML = A.marco('idi-v-oral', `${cab(`🗣️ ${esc(ui('Expresión oral'))}`)}${A.bandaPrueba()}<div class="idi-oral"><p class="cargando">${esc(ui('Cargando…'))}</p></div>`);
      await datos();
      if (A.vista() !== 'oral') return;
      if (O.modo === 'tribunal' && O.trib) { pintarTribunal(); return; }
      if ((O.modo === 'exposicion' || O.modo === 'lectura') && O.pre) { pintarPreparado(); return; }
      if (O.modo === 'elegir') { await pintarElegir(); return; }
      if (O.modo === 'grabacion' && O.ver) { pintarGrabacion(O.ver); return; }
      O.modo = null;
      const gs0 = await grabaciones();
      if (A.vista() !== 'oral') return;
      const gs = [...GR.prueba.filter((g) => g.lengua === l()), ...gs0].sort((a, b) => String(b.fecha).localeCompare(String(a.fecha)));
      const estadoPrueba = (g) => ui(g.estado === 'transcribiendo' ? 'transcribiendo' : g.estado === 'corregida' ? 'corregida (de prueba)' : 'sin corregir');
      pr.querySelector('.idi-oral').innerHTML = `<div class="idi-cuerpo"><div class="idi-izq">
          <section class="idi-caja"><h3>${esc(ui('Practicar'))}</h3><div class="idi-oral-modos">
            <button type="button" class="idi-sesion-btn" data-om="tribunal"><span class="idi-ico">👩‍⚖️</span><b>${esc(ui('Preguntas del tribunal'))}</b><small>${esc(ui('Te las lee la voz del Mac; respondes en voz alta'))}</small></button>
            <button type="button" class="idi-sesion-btn" data-om="exposicion"><span class="idi-ico">🎤</span><b>${esc(ui('Exponer un texto'))}</b><small>${esc(ui('10 min de preparación y exposición, como en el examen'))}</small></button>
            <button type="button" class="idi-sesion-btn" data-om="lectura"><span class="idi-ico">📢</span><b>${esc(ui('Leer en voz alta'))}</b><small>${esc(ui('Lee el texto en voz alta: luego puedes oír cómo suena con la voz del Mac.'))}</small></button></div>
            <p class="idi-mini tenue">${esc(ui('Grabar de verdad sigue en VS Code: aquí el grabador es una vista previa y no usa el micrófono.'))}</p></section></div>
        <section class="idi-der"><section class="idi-caja"><h3>${esc(ui('Mis grabaciones'))}</h3>${gs.length ? `<ul class="idi-hist">${gs.map((g) => `<li class="idi-li-btn${g.prueba ? ' prueba' : ''}" data-estado="${esc(g.estado || '')}"><button type="button" class="idi-fila-btn" data-grab="${esc(g.id)}"><span>${esc(A.fechaCorta(g.fecha))}</span><span>${esc(NOMBRE_ORAL[g.clase] ? ui(NOMBRE_ORAL[g.clase]) : g.clase)}</span>
          <span>${g.prueba ? esc(estadoPrueba(g)) : g.metricas ? esc(ui('{0} pal/min', g.metricas.ppm)) : g.estado === 'error' ? esc(ui('error')) : esc(ui('sin corregir'))}</span><span class="tenue">${esc(ui('{0} min', Math.round((g.segundos || 0) / 6) / 10))}</span></button></li>`).join('')}</ul>`
          : `<p class="tenue">${esc(ui('Aún no hay grabaciones.'))}</p>`}</section></section></div>`;
    }
    /** Preguntas del tribunal: como preguntasTribunal de idiomasPracticas.js (las de tu nivel o una más, barajadas; con texto, la mitad sobre él) */
    function preguntasTribunal(n, texto) {
      const M = A.M();
      const nv = M.I.nivelNum(A.nivelDecl(l()));
      const deTexto = texto ? (texto.tribunal || []).map((x, i) => ({ ...x, id: `${texto.id}#${i}`, bloque: 'texto' })) : [];
      const generales = M.I.barajar((P.tribunal || []).filter((x) => M.I.nivelNum(x.nivel) <= nv + 1));
      return [...deTexto.slice(0, Math.min(deTexto.length, Math.ceil(n / 2))), ...generales].slice(0, n);
    }
    function empezarTribunal() {
      grabSoltar();
      O.modo = 'tribunal'; O.trib = { preguntas: preguntasTribunal(5), i: 0, t0: Date.now() };
      pintarTribunal(); hablarPregunta();
    }
    function hablarPregunta() { const q = O.trib && O.trib.preguntas[O.trib.i]; if (q) A.decir(q.pregunta, l(), 0.95); }
    function pintarTribunal() {
      const z = principal().querySelector('.idi-oral'), t = O.trib; if (!z || !t) return;
      if (t.i >= t.preguntas.length) {
        z.innerHTML = `<section class="idi-caja idi-trib-caja"><h3>✓ ${esc(ui('Fin de las preguntas'))}</h3><p class="idi-acciones"><button type="button" class="primario" data-x="otraTanda">${esc(ui('Otra tanda'))}</button><button type="button" class="idi-boton" data-x="oralInicio">${esc(ui('Volver'))}</button></p></section>`;
        return;
      }
      const q = t.preguntas[t.i];
      t.tPreg = t.tPreg || Date.now();
      z.innerHTML = `<div class="idi-p-dos"><section class="idi-caja idi-trib-caja">
          <h3>👩‍⚖️ ${esc(ui('Pregunta {0} de {1}', t.i + 1, t.preguntas.length))} ${q.bloque ? `<span class="tenue idi-mini">${esc(BLOQUE_TRIB[q.bloque] ? ui(BLOQUE_TRIB[q.bloque]) : q.bloque)}</span>` : ''}</h3>
          <p class="idi-acciones"><button type="button" class="idi-boton" data-x="repetir">🔊 ${esc(ui('Repetir la pregunta'))}</button><button type="button" class="idi-boton" data-x="verPregunta">${esc(ui('Ver la pregunta escrita'))}</button></p>
          <p class="idi-preg-escrita${t.ver ? '' : ' oculta'}" lang="${l()}">${esc(q.pregunta)}</p>
          ${q.pista_es ? `<details class="idi-pista-trib"><summary>${esc(ui('Pista'))}</summary><p>${esc(q.pista_es)}</p>${(q.ideas || []).length ? `<ul lang="${l()}">${q.ideas.map((x) => `<li>${esc(x)}</li>`).join('')}</ul>` : ''}</details>` : ''}</section>
        <div><section class="idi-caja"><h3>🗣️ ${esc(ui('Responde en voz alta'))}</h3><p class="idi-reloj-grande"><span class="idi-o-reloj">0:00</span></p>
          <p class="idi-acciones"><button type="button" class="primario" data-x="siguientePregunta">${esc(ui('Siguiente pregunta'))} →</button><button type="button" class="idi-boton" data-x="saltarPregunta">${esc(ui('Saltar'))}</button></p></section>
          ${grabadorCaja()}</div></div>`;
      conReloj(() => { const r = principal().querySelector('.idi-o-reloj'); if (r && O.trib) r.textContent = reloj((Date.now() - O.trib.tPreg) / 1000); });
    }
    function siguientePregunta() {
      const t = O.trib; if (!t) return;
      grabSoltar();
      t.hechas = (t.hechas || 0) + 1;
      t.i += 1; t.ver = false; t.tPreg = Date.now(); A.pararVoz();
      pintarTribunal();
      if (t.i < t.preguntas.length) hablarPregunta(); else anotarOral('tribunal', (Date.now() - t.t0) / 1000, t.hechas);
    }
    /** Elegir el texto para exponer o leer (el propuesto primero, como el panel) */
    async function pintarElegir() {
      const z = principal().querySelector('.idi-oral'); if (!z) return;
      const bib = await A.leerBiblioteca(l());
      if (A.vista() !== 'oral') return;
      const rec = bib.textos.find((t) => t.id === bib.recomendado) || bib.textos[0];
      const xs = rec ? [rec, ...bib.textos.filter((t) => t !== rec)].slice(0, 24) : [];
      z.innerHTML = `<section class="idi-caja"><h3>${esc(ui('{0}: elige el texto', O.elegir === 'lectura' ? `📢 ${ui('Leer en voz alta')}` : `🎤 ${ui('Exponer un texto')}`))}</h3>
        <p class="idi-acciones"><button type="button" class="idi-boton" data-x="oralInicio">← ${esc(ui('Volver'))}</button></p>
        <div class="idi-textos">${xs.map((t) => A.cartaTexto(t).replace('data-texto=', 'data-oral-texto=')).join('') || `<p class="vacio">${esc(ui('La biblioteca de este idioma aún no está en el paquete: ejecuta «Sincronizar».'))}</p>`}</div></section>`;
    }
    async function prepararOral(id) {
      grabSoltar();
      const clase = O.elegir;
      const x = await A.textoParaPracticar(l(), id, clase === 'lectura' ? 'corto' : 'estandar');
      if (!x) { A.avisar(ui('Texto no encontrado. Ejecuta «Sincronizar» para actualizar el paquete de idiomas.')); return; }
      O.modo = clase; O.pre = { clase, texto: x, notas: '', t0: Date.now(), fase: clase === 'exposicion' ? 'prep' : 'leer' };
      pintarPreparado();
    }
    function pintarPreparado() {
      const z = principal().querySelector('.idi-oral'), p = O.pre; if (!z || !p) return;
      const x = p.texto, prep = p.clase === 'exposicion';
      const voz = A.vozDisponible();
      const derecha = prep && p.fase === 'prep'
        ? `<section class="idi-caja"><h3>⏳ ${esc(ui('Preparación'))} <span class="idi-o-reloj">10:00</span></h3><textarea class="idi-o-notas" rows="10" placeholder="${esc(ui('Guion de tu exposición: introducción, ideas del texto, tu opinión, conclusión.'))}">${esc(p.notas)}</textarea>
            <p class="idi-mini tenue">${esc(ui('En el examen tienes 10 minutos para preparar el texto y unos 10 para exponerlo. Empieza a grabar cuando quieras.').replace(/\s*Empieza a grabar cuando quieras\.|\s*Start recording whenever you like\.|\s*Commencez à enregistrer quand vous voulez\./, ''))}</p>
            <p class="idi-acciones"><button type="button" class="primario" data-x="exponer">🎤 ${esc(ui('Exponer'))}</button></p></section>`
        : prep ? `<section class="idi-caja"><h3>🎤 ${esc(ui('Exposición'))} <span class="idi-o-reloj">0:00</span></h3><div class="idi-notas-ro">${esc(p.notas).replace(/\n/g, '<br>') || `<span class="tenue">${esc(ui('Sin guion.'))}</span>`}</div>
            <p class="idi-acciones"><button type="button" class="primario" data-x="terminarOral">${esc(ui('He terminado'))}</button></p></section>${grabadorCaja()}`
          : `<section class="idi-caja"><h3>📢 ${esc(ui('Leer en voz alta'))} <span class="idi-o-reloj">0:00</span></h3>
            <p class="idi-ayuda">${esc(ui('Lee el texto en voz alta: luego puedes oír cómo suena con la voz del Mac.'))}</p>
            ${voz ? `<p class="idi-acciones"><button type="button" class="idi-boton" data-voz-play data-x="oirTexto">▶ ${esc(ui('Escuchar cómo suena'))}</button>${A.selectorVelocidad()}</p><div class="idi-escucha-barra"><i style="width:0%"></i></div><p class="tenue idi-mini idi-escucha-pos"></p>` : ''}
            <p class="idi-acciones"><button type="button" class="primario" data-x="terminarOral">${esc(ui('He terminado'))}</button></p></section>${grabadorCaja()}`;
      z.innerHTML = `<div class="idi-p-dos"><section class="idi-caja"><h3 lang="${l()}">${esc(x.titulo)}</h3><div class="idi-lectura compacta" lang="${l()}">${A.parrafosHtml(x)}</div></section><div>${derecha}</div></div>`;
      const t0 = prep && p.fase === 'prep' ? p.t0 : (p.tFase || p.t0);
      conReloj(() => {
        const r = principal().querySelector('.idi-o-reloj'); if (!r || !O.pre) return;
        const s = (Date.now() - t0) / 1000;
        if (prep && p.fase === 'prep') { const q = 600 - s; r.textContent = q >= 0 ? reloj(q) : `+${reloj(-q)}`; r.classList.toggle('pasado', q < 0); }
        else { r.textContent = reloj(s); r.classList.toggle('pasado', prep && s > 600); }
      });
    }
    /** Lo practicado en el oral (de prueba): una línea de sesión, como las grabaciones del panel cuentan sus minutos */
    function anotarOral(clase, seg, n) {
      A.PR.sesiones.push({ id: `o${Date.now()}`, fecha: new Date(Date.now() - seg * 1000).toISOString(), lengua: l(), tipo: 'oral', clase, minutos: Math.round(seg / 6) / 10, materias: [], ejercicios: n || 1, aciertos: 0, prueba: true });
      A.ponerBandaPrueba();
    }
    function terminarOral() {
      const p = O.pre; if (!p) return;
      A.pararVoz();
      grabSoltar();
      anotarOral(p.clase, (Date.now() - p.t0) / 1000, 1);
      O.pre = null; O.modo = null;
      pOral();
      setTimeout(() => A.avisar(ui('Sesión terminada (de prueba): no se guarda.')), 60);
    }
    /** Una grabación hecha en VS Code: sus cifras, su audio y su transcripción (solo verla) */
    function pintarGrabacion(g) {
      const z = principal().querySelector('.idi-oral'); if (!z) return;
      if (g.prueba) {
        const T = A.trabajos(), tr = T && T.de(g.id);
        z.innerHTML = `<section class="idi-caja idi-grab-ver"><h3>📊 ${esc(NOMBRE_ORAL[g.clase] ? ui(NOMBRE_ORAL[g.clase]) : ui('Grabación'))} · ${esc(A.fechaCorta(g.fecha))} <span class="idi-chip-prueba">${esc(ui('prueba'))}</span></h3>
          <p class="idi-acciones"><button type="button" class="idi-boton" data-x="oralInicio">← ${esc(ui('Volver'))}</button></p>
          <p class="tenue">${esc(ui('Grabación de prueba de {0}: no hay audio ni transcripción (la app todavía no graba).', reloj(g.segundos)))}</p>
          ${tr ? `<p class="idi-progreso">⏳ ${esc(ui('Transcribiendo…'))} <span data-trabajo-pct="${esc(g.id)}">${tr.pct} %</span></p>`
    : g.estado === 'corregida' ? `<p class="tenue">${esc(ui('La transcripción y la valoración de prueba no tienen contenido: la app todavía no graba. Las de verdad, en VS Code.'))}</p>`
      : `<p class="idi-acciones"><button type="button" class="primario" data-x="grabCorregirVer">${esc(ui('Corregir'))}</button></p>`}</section>`;
        return;
      }
      const v = g.valoracionOral || {}, m = v.metricas || g.metricas || {}, val = v.valoracion || {};
      const audio = g.audio ? `/datos/${window.Datos.ruta(`${A.B().dir}/audio/${g.audio}`)}` : null;
      z.innerHTML = `<section class="idi-caja"><h3>📊 ${esc(NOMBRE_ORAL[g.clase] ? ui(NOMBRE_ORAL[g.clase]) : ui('Grabación'))} · ${esc(A.fechaCorta(g.fecha))}</h3>
        <p class="idi-acciones"><button type="button" class="idi-boton" data-x="oralInicio">← ${esc(ui('Volver'))}</button></p>
        <div class="idi-res-cifras"><div><b>${m.ppm || 0}</b><small>${esc(ui('palabras/min ({0})', v.velocidad ? ui(v.velocidad) : ''))}</small></div><div><b>${m.pausasLargas || 0}</b><small>${esc(ui('pausas de más de 2 s'))}</small></div>
          <div><b>${m.palabras || 0}</b><small>${esc(ui('palabras en {0}', reloj(m.segundos || 0)))}</small></div><div><b>${m.variedad || 0}</b><small>${esc(ui('variedad léxica'))}</small></div>
          ${v.nota != null ? `<div><b>${v.nota}/10</b><small>${esc(ui('rúbrica'))}</small></div>` : ''}</div>
        ${audio ? `<audio controls preload="metadata" src="${esc(audio)}" class="idi-o-audio"></audio>` : ''}
        ${val.comentario ? `<p class="idi-comentario">🤖 ${esc(val.comentario)}</p>` : ''}
        ${(val.mejoras || []).length ? `<h4>💡 ${esc(ui('Propuestas'))}</h4><ul class="idi-mejoras">${val.mejoras.map((x) => `<li><span class="idi-tuya-mal" lang="${l()}">${esc(x.original)}</span> → <b class="idi-bien" lang="${l()}">${esc(x.propuesta)}</b><div class="tenue idi-mini">${esc(x.motivo)}</div></li>`).join('')}</ul>` : ''}
        ${g.texto ? `<details><summary>📝 ${esc(ui('Transcripción'))}</summary><p lang="${l()}">${esc(g.texto)}</p></details>` : `<p class="tenue">${esc(ui('Las grabaciones, su transcripción y la corrección automática siguen en VS Code.'))}</p>`}</section>`;
    }

    // ================================================================ sesión tipo examen (BOE-A-2025-26902), sin grabar
    const PASOS_EX = [
      ['escucha', '🎧', 'Escucha', 'Te leen un texto (máx. 15 min). Tomas notas.'],
      ['resumen', '✍️', 'Resumen', 'Resumen en la lengua del texto (90 min, con diccionario).'],
      ['prep', '⏳', 'Preparación', 'Otro texto: 10 minutos para prepararlo.'],
      ['lectura', '📢', 'Lectura', 'Lo lees en voz alta (≈5 min).'],
      ['exposicion', '🎤', 'Exposición', 'Exposición sobre el texto (≈10 min).'],
      ['tuResumen', '📄', 'Tu escrito', 'Lees tu resumen al tribunal.'],
      ['tribunal', '👩‍⚖️', 'Tribunal', 'Preguntas del tribunal.'],
      ['informe', '📊', 'Informe', 'Notas y comentarios de todo.'],
    ];
    let E = null;
    async function pExamen() {
      parar();
      await datos();
      if (A.vista() !== 'examen') return;
      if (!E) { await configurarExamen(); return; }
      const [k] = PASOS_EX[E.paso];
      principal().innerHTML = A.marco('idi-v-examen', `<div class="idi-barra"><button type="button" class="idi-enlace idi-volver" data-x="abandonar">← ${esc(ui('Salir'))}</button><h2>🎓 ${esc(ui('Examen'))} · ${esc(A.nomL(l()))}</h2>
          ${k === 'informe' ? '' : `<span class="idi-der-auto tenue">⏱ ${ui('paso: {0}', '<span class="idi-ex-reloj"></span>')}</span>`}</div>
        ${A.bandaPrueba()}
        <ol class="idi-etapas">${PASOS_EX.map(([, ic, n], i) => `<li class="${i < E.paso ? 'hecha' : i === E.paso ? 'actual' : ''}">${ic} ${esc(ui(n))}</li>`).join('')}</ol><div class="idi-ex"></div>`);
      const z = principal().querySelector('.idi-ex');
      E.tPaso = E.tPaso || Date.now();
      const limite = { escucha: 15 * 60, resumen: E.cortos ? 30 * 60 : 90 * 60, prep: E.cortos ? 5 * 60 : 10 * 60, lectura: 5 * 60, exposicion: E.cortos ? 5 * 60 : 10 * 60 }[k];
      if (k !== 'informe') conReloj(() => { const r = principal().querySelector('.idi-ex-reloj'); if (!r || !E) return; const s = (Date.now() - E.tPaso) / 1000; r.textContent = limite ? `${reloj(s)} / ${reloj(limite)}` : reloj(s); r.classList.toggle('pasado', !!limite && s > limite); });
      ({ escucha: exEscucha, resumen: exResumen, prep: exPrep, lectura: exOral, exposicion: exOral, tuResumen: exOral, tribunal: exTribunal, informe: exInforme })[k](z, k);
      principal().scrollTop = 0;
    }
    function exSiguiente() {
      grabSoltar();
      const [k] = PASOS_EX[E.paso];
      E.tiempos[k] = (E.tiempos[k] || 0) + (Date.now() - E.tPaso) / 1000;
      E.paso += 1; E.tPaso = Date.now(); A.pararVoz();
      pExamen();
    }
    async function configurarExamen() {
      principal().innerHTML = A.marco('idi-v-examen', `${cab(`🎓 ${esc(ui('Sesión tipo examen'))}`)}${A.bandaPrueba()}<div class="idi-exc"><p class="cargando">${esc(ui('Cargando…'))}</p></div>`);
      const datosBib = await A.leerBiblioteca(l());
      if (A.vista() !== 'examen' || E) return;
      const N = A.NIVELES, nv = A.nivelDecl(l());
      const orden = (a, b) => (a.hecho ? 1 : 0) - (b.hecho ? 1 : 0) || (a.tipo === 'prensa' ? -1 : 1) - (b.tipo === 'prensa' ? -1 : 1);
      let largos = datosBib.textos.filter((t) => t.palabras >= 700 && N.indexOf(t.nivel) >= N.indexOf(nv)).sort(orden);
      if (largos.length < 3) largos = datosBib.textos.filter((t) => t.palabras >= 700).sort((a, b) => N.indexOf(b.nivel) - N.indexOf(a.nivel) || orden(a, b));   // p. ej. con nivel C2
      if (!largos.length) largos = datosBib.textos.slice().sort((a, b) => b.palabras - a.palabras);
      let medios = datosBib.textos.filter((t) => t.palabras >= 300 && t.palabras <= 900).sort(orden);
      if (medios.length < 2) medios = datosBib.textos.slice();
      const azar = (xs) => xs[Math.floor(Math.random() * Math.min(xs.length, 6))];
      const t1 = azar(largos) || datosBib.textos[0], t2 = azar(medios.filter((t) => t !== t1)) || datosBib.textos[1];
      const z = principal().querySelector('.idi-exc');
      if (!t1 || !t2) { z.innerHTML = `<p class="vacio">${esc(ui('La biblioteca de este idioma aún no está en el paquete: ejecuta «Sincronizar».'))}</p>`; return; }
      z.innerHTML = `<section class="idi-caja idi-ex-conf"><p class="idi-ayuda">${ui('Sigue los pasos del examen de idiomas de la oposición (convocatoria BOE-A-2025-26902): {0} (te leen un texto hasta 15 minutos, tomas notas y escribes un resumen en 90 minutos, con diccionario) y {1} (10 minutos para preparar otro texto, lectura en voz alta, exposición y preguntas del tribunal, que además lee tu escrito).', `<b>${esc(ui('escrito'))}</b>`, `<b>${esc(ui('oral'))}</b>`)}</p>
        <ul class="idi-ex-pasos">${PASOS_EX.map(([, ic, n, d]) => `<li><b>${ic} ${esc(ui(n))}</b> ${esc(ui(d))}</li>`).join('')}</ul>
        <div class="idi-form"><label class="idi-fila">${esc(ui('Texto del escrito'))} <select data-t1>${largos.slice(0, 30).map((t) => `<option value="${esc(t.id)}" ${t === t1 ? 'selected' : ''}>${esc(t.titulo)} · ${t.nivel} · ${esc(ui('{0} pal.', t.palabras))}</option>`).join('')}</select></label>
          <label class="idi-fila">${esc(ui('Texto del oral'))} <select data-t2>${medios.slice(0, 30).map((t) => `<option value="${esc(t.id)}" ${t === t2 ? 'selected' : ''}>${esc(t.titulo)} · ${t.nivel} · ${esc(ui('{0} pal.', t.palabras))}</option>`).join('')}</select></label>
          <label class="idi-chk"><input type="checkbox" data-cortos> ${esc(ui('Versión corta (30 min de resumen, 5 de preparación y 5 de exposición)'))}</label></div>
        <p class="idi-mini tenue">${esc(ui('Los tiempos son orientativos: el reloj avisa al pasarse, pero nunca corta. Al final verás un informe con todo; la corrección y las transcripciones se hacen en el Mac.').replace(/;[^;]*$/, '.'))} ${esc(ui('Grabar de verdad sigue en VS Code: aquí el grabador es una vista previa y no usa el micrófono.'))}</p>
        <p class="idi-acciones"><button type="button" class="primario" data-x="empezarExamen">${esc(ui('Empezar el examen'))}</button></p></section>`;
    }
    async function empezarExamen() {
      const z = principal().querySelector('.idi-exc'); if (!z) return;
      const [a, b] = await Promise.all([A.textoParaPracticar(l(), z.querySelector('[data-t1]').value, 'completo'), A.textoParaPracticar(l(), z.querySelector('[data-t2]').value, 'completo')]);
      if (!a || !b) { A.avisar(ui('Texto no encontrado. Ejecuta «Sincronizar» para actualizar el paquete de idiomas.')); return; }
      E = { t1: a, t2: b, paso: 0, tPaso: Date.now(), inicio: new Date().toISOString(), t0: Date.now(), notas: '', notas2: '', resumen: '', cortos: z.querySelector('[data-cortos]').checked, tiempos: {}, hechos: {} };
      A.LECTOR.cargar(a);
      pExamen();
    }
    function exEscucha(z) {
      const voz = A.vozDisponible();
      z.innerHTML = `<div class="idi-p-dos"><section class="idi-caja idi-escucha"><h3>🎧 ${esc(ui('Escucha (una sola vez, como en el examen)'))}</h3>
          ${voz ? `<p class="idi-acciones"><button type="button" class="primario" data-voz-play data-x="leerExamen">▶ ${esc(ui('Empezar la lectura'))}</button>${A.selectorVelocidad()}</p>
            <div class="idi-escucha-barra"><i style="width:0%"></i></div><p class="tenue idi-mini idi-escucha-pos"></p>` : `<p class="aviso">${esc(ui('Este Mac no tiene voz del sistema para leer el texto.'))}</p>`}
          <p class="idi-acciones"><button type="button" class="idi-boton" data-x="siguientePaso">${esc(ui('He terminado → Resumen'))}</button></p></section>
        <section class="idi-caja idi-notas"><h3>📝 ${esc(ui('Notas'))}</h3><textarea class="idi-ex-notas" rows="18">${esc(E.notas)}</textarea></section></div>`;
      if (A.LECTOR.de !== E.t1) A.LECTOR.cargar(E.t1);
      A.LECTOR.pintar();
    }
    function exResumen(z) {
      const [min, max] = E.t1.extension;
      z.innerHTML = `<div class="idi-p-dos"><section class="idi-caja"><h3>✍️ ${esc(ui('Resumen'))} <span class="tenue idi-mini">${esc(ui('{0}–{1} palabras', min, max))}</span></h3>
          <textarea class="idi-resumen idi-ex-res" rows="20" lang="${l()}" spellcheck="false">${esc(E.resumen)}</textarea><div class="idi-contador"><span class="idi-cuenta"></span></div>
          <p class="idi-acciones"><button type="button" class="primario" data-x="entregarResumen">${esc(ui('Entregar el resumen'))} →</button></p><p class="idi-mini tenue">${esc(ui('Se corrige al final, en el informe. Puedes usar el diccionario (📚).'))}</p></section>
        <section class="idi-caja"><h3>📝 ${esc(ui('Tus notas'))}</h3><div class="idi-notas-ro">${esc(E.notas).replace(/\n/g, '<br>') || `<span class="tenue">${esc(ui('Sin notas.'))}</span>`}</div></section></div>`;
      contarResumen();
      const ta = z.querySelector('.idi-ex-res'); ta.focus();
    }
    function contarResumen() {
      const ta = principal().querySelector('.idi-ex-res'), c = principal().querySelector('.idi-cuenta'); if (!ta || !c || !E) return;
      const [min, max] = E.t1.extension, n = A.palabras(ta.value);
      E.resumen = ta.value; c.textContent = A.nPal(n);
      c.className = `idi-cuenta ${n < min ? 'corto' : n > max ? 'largo' : 'bien'}`;
    }
    function exPrep(z) {
      z.innerHTML = `<div class="idi-p-dos"><section class="idi-caja"><h3 lang="${l()}">${esc(E.t2.titulo)}</h3><div class="idi-lectura compacta" lang="${l()}">${A.parrafosHtml(E.t2)}</div></section>
        <section class="idi-caja"><h3>⏳ ${esc(ui('Preparación'))}</h3><textarea class="idi-ex-n2" rows="16" placeholder="${esc(ui('Guion: introducción, ideas del texto, tu valoración, conclusión.'))}">${esc(E.notas2)}</textarea>
          <p class="idi-acciones"><button type="button" class="primario" data-x="siguientePaso">${esc(ui('Estoy listo → Lectura en voz alta'))}</button></p></section></div>`;
    }
    /** Lectura, exposición y lectura de tu resumen: lo que tienes delante y el reloj (grabar sigue en VS Code) */
    const CLASE_PASO = { lectura: 'lectura', exposicion: 'exposicion', tuResumen: 'resumen', tribunal: 'tribunal' };
    function exOral(z, k) {
      const contenido = k === 'tuResumen' ? `<div class="idi-lectura compacta" lang="${l()}"><p>${esc(E.resumen).replace(/\n/g, '<br>')}</p></div>`
        : k === 'lectura' ? `<div class="idi-lectura compacta" lang="${l()}">${A.parrafosHtml(E.t2)}</div>` : `<div class="idi-notas-ro">${esc(E.notas2).replace(/\n/g, '<br>') || `<span class="tenue">${esc(ui('Sin guion.'))}</span>`}</div>`;
      z.innerHTML = `<div class="idi-p-dos"><section class="idi-caja"><h3>${esc({ lectura: `📢 ${ui('Lee el texto en voz alta')}`, exposicion: `🎤 ${ui('Exposición: tus notas')}`, tuResumen: `📄 ${ui('Lee tu resumen')}` }[k])}</h3>${contenido}</section>
        <div>${grabadorCaja()}
          <p class="idi-acciones"><button type="button" class="primario" data-x="pasoOral">${esc(ui('Siguiente'))} →</button><button type="button" class="idi-boton" data-x="siguientePaso">${esc(ui('Saltar este paso'))}</button></p></div></div>`;
    }
    function exTribunal(z) {
      if (!E.trib) E.trib = { preguntas: preguntasTribunal(4, E.t2), i: 0, hechas: [] };
      const t = E.trib;
      if (t.i >= t.preguntas.length) { exSiguiente(); return; }
      const q = t.preguntas[t.i];
      z.innerHTML = `<div class="idi-p-dos"><section class="idi-caja idi-trib-caja"><h3>👩‍⚖️ ${esc(ui('Pregunta {0} de {1}', t.i + 1, t.preguntas.length))}</h3>
          <p class="idi-acciones"><button type="button" class="idi-boton" data-x="repetirEx">🔊 ${esc(ui('Repetir'))}</button><button type="button" class="idi-boton" data-x="verPreguntaEx">${esc(ui('Ver escrita'))}</button></p>
          <p class="idi-preg-escrita oculta" lang="${l()}">${esc(q.pregunta)}</p></section>
        <div>${grabadorCaja()}
          <p class="idi-acciones"><button type="button" class="primario" data-x="preguntaEx">${esc(ui('Siguiente pregunta'))} →</button><button type="button" class="idi-boton" data-x="saltarEx">${esc(ui('Saltar'))}</button></p></div></div>`;
      A.decir(q.pregunta, l(), 0.95);
    }
    /** Informe: tu resumen (extensión, lo copiado, las ideas y la rúbrica, que valoras tú), el modelo, los tiempos y las preguntas */
    function exInforme(z) {
      clearInterval(tic);
      if (!E.escrito) {
        const x = E.t1, M = A.M();
        E.escrito = { id: `${sello()}_examen`, fecha: new Date().toISOString(), lengua: l(), clase: 'resumen', modo: 'examen', texto: E.resumen.trim(), palabras: A.palabras(E.resumen),
          textoId: x.id, titulo: x.titulo, k: x.k, extension: x.extension, ideas: x.ideas || [], resumenModelo: x.resumenModelo || '',
          copiado: M.X.copiado(x.parrafos.join('\n'), E.resumen), errores: null, avisos: [ui('LanguageTool sigue en VS Code: sin corrección gramatical automática en la app.')] };
        aplicarControles(E.escrito, x);
      }
      const seg = (Date.now() - E.t0) / 1000;
      const tr = E.trib ? E.trib.preguntas.slice(0, E.trib.i) : [];
      z.innerHTML = `<section class="idi-caja"><h3>📊 ${esc(ui('Informe del examen'))}</h3><div class="idi-res-cifras">
          ${E.escrito.nota != null ? `<div><b>${E.escrito.nota}/10</b><small>${esc(ui('Resumen'))}</small></div>` : ''}
          <div><b>${E.escrito.palabras}</b><small>${esc(ui('{0}–{1} palabras', E.t1.extension[0], E.t1.extension[1]))}</small></div>
          <div><b>${reloj(seg)}</b><small>${esc(ui('Duración'))}</small></div></div>
          <div class="idi-ex-grabs-caja">${grabsExamenHtml()}</div>
          <h4>${esc(ui('Tiempo de cada paso'))}</h4><ul class="idi-ex-tiempos">${PASOS_EX.slice(0, -1).map(([k, ic, n]) => `<li><span>${ic} ${esc(ui(n))}</span><span>${E.tiempos[k] != null ? reloj(E.tiempos[k]) : '—'}${E.hechos[k] ? ` · <span class="tenue">${esc(ui((E.grabsPasos || {})[k] ? 'grabado (de prueba)' : 'Paso hecho sin grabar.'))}</span>` : ''}</span></li>`).join('')}</ul></section>
        <h3 class="idi-ex-sub">✍️ ${esc(ui('Valora tu resumen'))}</h3>
        <div class="idi-esc-res">${escritoHtml(E.escrito, { examen: true })}</div>
        ${tr.length ? `<section class="idi-caja"><h3>👩‍⚖️ ${esc(ui('Preguntas que te hizo el tribunal'))}</h3><ul class="idi-trib">${tr.map((q) => `<li lang="${l()}">${esc(q.pregunta)}${q.pista_es ? ` <span class="tenue idi-mini">${esc(q.pista_es)}</span>` : ''}</li>`).join('')}</ul></section>` : ''}
        <p class="idi-acciones centro"><button type="button" class="primario" data-x="terminarExamen">${esc(ui('Terminar'))}</button></p>`;
    }
    /** Las grabaciones del examen (de prueba) y «Corregir», que las transcribe una tras otra, como el informe del panel */
    function grabsExamenHtml() {
      const gs = (E.grabs || []).map((id) => GR.prueba.find((g) => g.id === id)).filter(Boolean);
      if (!gs.length) return `<p class="tenue idi-mini">${esc(ui('Sin grabaciones: en cada paso oral se puede grabar (vista previa: la app todavía no usa el micrófono).'))}</p>`;
      const T = A.trabajos();
      const sinCorregir = gs.filter((g) => g.estado === 'sin corregir');
      return `<p class="idi-ayuda">${esc(gs.length === 1 ? ui('Tienes 1 grabación. Al pulsar «Corregir» se transcribe en el Mac (whisper trabaja a tope unos minutos) y se valora junto con tu resumen.')
        : ui('Tienes {0} grabaciones. Al pulsar «Corregir» se transcriben en el Mac, una tras otra (whisper trabaja a tope unos minutos), y se valoran junto con tu resumen.', gs.length))}</p>
        <ul class="idi-ex-grabs">${gs.map((g) => {
          const tr = T && T.de(g.id);
          return `<li data-estado="${esc(g.estado)}"><span>${esc(ui(NOMBRE_ORAL[g.clase] || g.clase))}</span><span class="tenue">${reloj(g.segundos)}</span><span>${tr ? `${esc(ui(tr.estado === 'en cola' ? 'en cola' : 'transcribiendo'))} <span data-trabajo-pct="${esc(g.id)}">${tr.pct} %</span>`
            : esc(ui(g.estado === 'corregida' ? 'corregida (de prueba)' : 'sin corregir'))}</span></li>`;
        }).join('')}</ul>
        ${sinCorregir.length ? `<p class="idi-acciones"><button type="button" class="primario" data-x="corregirExamen">${esc(ui('Corregir'))}</button></p>` : ''}
        ${gs.every((g) => g.estado === 'corregida') ? `<p class="tenue">${esc(ui('La transcripción y la valoración de prueba no tienen contenido: la app todavía no graba. Las de verdad, en VS Code.'))}</p>` : ''}`;
    }
    function corregirExamen() {
      if (!E) return;
      for (const id of E.grabs || []) { const g = GR.prueba.find((x) => x.id === id); if (g && g.estado === 'sin corregir') transcribirGrab(g, true); }
      const z = principal().querySelector('.idi-ex-grabs-caja'); if (z) z.innerHTML = grabsExamenHtml();
    }
    /**
     * Los controles objetivos de un resumen (idiomasTextos.js, como corregirEscrito del panel, sin LanguageTool ni el modelo, que siguen
     * en VS Code): si no trata del texto, nota 0 con sus avisos; si sí, lo valoras tú con la rúbrica
     */
    function aplicarControles(e, x) {
      const X = A.M().X;
      if (!X || !X.controlResumen) { e.avisos.push(ui('El modelo local sigue en VS Code: valora tú las ideas y la rúbrica.')); return; }
      const control = X.controlResumen({ lengua: e.lengua, texto: x.parrafos.join('\n\n'), ideas: e.ideas || [], resumen: e.texto, extension: e.extension });
      e.control = control;
      if (control.fueraDeTema) {
        const r = X.ajustarResumen(null, control, e.ideas || [], A.idiomaUI());
        e.valoracion = r.valoracion; e.nota = r.nota; e.ideasEstado = r.ideasEstado; e.avisos.push(...r.avisos);
      } else e.avisos.push(ui('El modelo local sigue en VS Code: valora tú las ideas y la rúbrica.'));
    }

    /** Fin del examen (de prueba): la nota del resumen con tu rúbrica y la línea de sesión, como guardarExamen de idiomasPracticas.js */
    function terminarExamen() {
      if (!E) return;
      const z = principal().querySelector('.idi-escrito');
      if (z && E.escrito) {
        const { criterios, ideasEstado } = leerValoracion(z, E.escrito.auto);
        E.escrito.ideasEstado = ideasEstado;
        if (criterios) { E.escrito.auto = criterios; E.escrito.nota = notaRubrica(criterios); }
        A.PR.escritos.set(E.escrito.id, { ...E.escrito, prueba: true });
      }
      const seg = (Date.now() - E.t0) / 1000, nota = E.escrito ? E.escrito.nota : null;
      A.PR.sesiones.push({ id: `${sello()}_examen`, fecha: E.inicio, lengua: l(), tipo: 'examen', minutos: Math.round(seg / 6) / 10, materias: [], ejercicios: 1, aciertos: nota != null ? nota / 10 : 0, prueba: true });
      E = null;
      A.ir({});
      setTimeout(() => A.avisar(ui('Examen terminado (de prueba): no se guarda.')), 60);
    }

    // ================================================================ lo que llama idiomas.js
    return {
      nombre: 'expresion',
      vistas: {
        escritura: () => { parar(); return pEscritura(); },
        escribir: () => pEscribir(),
        escrito: (p) => { parar(); return pEscrito(p); },
        oral: () => pOral(),
        examen: () => pExamen(),
      },
      refrescar(v) {
        if (v === 'escribir') pEscribir();
        else if (v === 'examen') pExamen();
        else if (v === 'oral') pOral();
        else if (v === 'escrito') pEscrito(new URLSearchParams(location.hash.split('?')[1] || ''));
        else pEscritura();
      },
      cambioModo() { P.lenguaDatos = null; },
      // tras «Deshacer» o al cambiar de perfil, tus escritos y grabaciones se leen de nuevo
      deshacer() { P.ver = null; P.escritos = null; O.grabs = null; },
      salir(v) {
        if (!['escritura', 'escribir', 'escrito', 'oral', 'examen'].includes(v)) parar();
        if (v !== 'oral' && v !== 'examen') grabSoltar();
        if (v !== 'oral') { O.modo = null; O.pre = null; O.trib = null; O.ver = null; }   // el oral vuelve a empezar desde su inicio
      },
      // en una tarea, en el oral o en el examen, Esc no pierde lo hecho por accidente
      atras(v) {
        if (v === 'escribir') return P.W && String(P.W.texto || '').trim() ? null : { vista: 'escritura' };
        if (v === 'escrito') return { vista: 'escritura' };
        if (v === 'examen') return E ? null : {};
        if (v === 'oral' && O.modo) { O.modo = null; O.pre = null; O.trib = null; pOral(); return null; }
        return {};
      },
      clic(ev, t) {
        const v = A.vista();
        if (!['escritura', 'escribir', 'escrito', 'oral', 'examen'].includes(v)) return false;
        const ta = t.closest('[data-tarea]');
        if (ta && v === 'escritura') { const tarea = P.tareas.find((x) => x.id === ta.dataset.tarea); if (tarea) { P.W = { tarea, texto: '', t0: Date.now() }; A.ir({ vista: 'escribir' }); } return true; }
        const om = t.closest('[data-om]');
        if (om) { if (om.dataset.om === 'tribunal') empezarTribunal(); else { O.modo = 'elegir'; O.elegir = om.dataset.om; pintarElegir(); } return true; }
        const ot = t.closest('[data-oral-texto]');
        if (ot) { prepararOral(ot.dataset.oralTexto); return true; }
        const gb = t.closest('[data-grab]');
        if (gb) { const g = GR.prueba.find((x) => x.id === gb.dataset.grab) || (O.grabs || []).find((x) => x.id === gb.dataset.grab); if (g) { O.modo = 'grabacion'; O.ver = g; pintarGrabacion(g); } return true; }
        const b = t.closest('[data-x]');
        if (!b) return false;
        const a = b.dataset.x;
        ev.preventDefault();
        if (a === 'terminarEscrito') terminarEscrito();
        else if (a === 'corregirEscrito') corregirEscrito();
        else if (a === 'grabEmpezar') grabEmpezar(v === 'examen' && E ? CLASE_PASO[PASOS_EX[E.paso][0]] || 'exposicion' : O.modo === 'tribunal' ? 'tribunal' : (O.pre && O.pre.clase) || 'exposicion');
        else if (a === 'grabParar') grabParar(false);
        else if (a === 'grabDescartar') grabParar(true);
        else if (a === 'grabCorregir') grabCorregir();
        else if (a === 'grabOtra') { GR.actual = null; repintarGrabador(); }
        else if (a === 'grabCorregirVer' && O.ver && O.ver.prueba) { transcribirGrab(O.ver, false); pintarGrabacion(O.ver); }
        else if (a === 'corregirExamen') corregirExamen();
        else if (a === 'guardarValoracion') guardarValoracion();
        else if (a === 'repetir') hablarPregunta();
        else if (a === 'verPregunta') { if (O.trib) O.trib.ver = true; const p = principal().querySelector('.idi-preg-escrita'); if (p) p.classList.remove('oculta'); }
        else if (a === 'siguientePregunta' || a === 'saltarPregunta') siguientePregunta();
        else if (a === 'otraTanda') empezarTribunal();
        else if (a === 'oralInicio') { A.pararVoz(); grabSoltar(); O.modo = null; O.pre = null; O.trib = null; O.ver = null; pOral(); }
        else if (a === 'exponer') { if (O.pre) { O.pre.fase = 'expo'; O.pre.tFase = Date.now(); pintarPreparado(); } }
        else if (a === 'terminarOral') terminarOral();
        else if (a === 'oirTexto' && O.pre) { if (A.LECTOR.de !== O.pre.texto) A.LECTOR.cargar(O.pre.texto); if (A.LECTOR.activo) A.LECTOR.pausa(); else A.LECTOR.play(); }
        else if (a === 'empezarExamen') empezarExamen();
        else if (a === 'abandonar') confirmar(ui('¿Abandonar el examen? No se guardará.')).then((si) => { if (si) { parar(); grabSoltar(); E = null; A.ir({}); } });
        else if (a === 'leerExamen' && E) {
          const L = A.LECTOR;
          if (L.de !== E.t1) L.cargar(E.t1);
          if (L.activo) L.pausa();
          else if (L.frases && L.i < L.frases.length) L.play();   // una sola vez: al acabar no vuelve a empezar
        }
        else if (a === 'siguientePaso' && E) exSiguiente();
        else if (a === 'entregarResumen' && E) { contarResumen(); if (A.palabras(E.resumen) < 20) { A.avisar(ui('Escribe al menos unas frases antes de entregar.')); return true; } exSiguiente(); }
        else if (a === 'pasoOral' && E) { E.hechos[PASOS_EX[E.paso][0]] = true; exSiguiente(); }
        else if (a === 'repetirEx' && E && E.trib) A.decir(E.trib.preguntas[E.trib.i].pregunta, l(), 0.95);
        else if (a === 'verPreguntaEx') { const p = principal().querySelector('.idi-preg-escrita'); if (p) p.classList.remove('oculta'); }
        else if ((a === 'preguntaEx' || a === 'saltarEx') && E && E.trib) { grabSoltar(); if (a === 'preguntaEx') E.hechos.tribunal = true; E.trib.i += 1; A.pararVoz(); const z = principal().querySelector('.idi-ex'); if (E.trib.i >= E.trib.preguntas.length) exSiguiente(); else exTribunal(z); }
        else if (a === 'terminarExamen') terminarExamen();
        else return false;
        return true;
      },
      cambio(ev, t) {
        if (t.matches('[data-ef]') && A.vista() === 'escritura') { A.st.mas.escFiltro = { ...(A.st.mas.escFiltro || {}), [t.dataset.ef]: t.value }; A.recordar(); pEscritura(); return true; }
        if (t.matches('[data-idea]')) { const li = t.closest('li'); if (li) li.className = t.value; return true; }
        return false;
      },
      entrada(ev, t) {
        if (t.matches('.idi-w')) { contarW(); return true; }
        if (t.matches('.idi-ex-notas') && E) { E.notas = t.value; return true; }
        if (t.matches('.idi-ex-n2') && E) { E.notas2 = t.value; return true; }
        if (t.matches('.idi-ex-res')) { contarResumen(); return true; }
        if (t.matches('.idi-o-notas') && O.pre) { O.pre.notas = t.value; return true; }
        return false;
      },
    };
  },
};
