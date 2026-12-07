// Pantalla Idiomas, Practica los verbos (main/APP.md §14; francés): a la izquierda, las fichas de conjugación de los grupos (con
// subrayados y notas) y, a la derecha, el entrenador (tabla de seis personas o mezcla de formas). Las sesiones salen de
// idiomasPanel.js tal cual (A.Motor: verbosInicio, verbosBuscar, verbosSesion, con la base de Verbiste del paquete); lo practicado
// se anota EN MEMORIA, de prueba (A.PR.verbos y una línea de sesión), y cuenta ya para «Lo que más fallo».
// Dirección: #idiomas?l=fr&vista=verbos
'use strict';
window.IdiomasVerbos = {
  crear(A) {
    const { esc, ui } = A;
    A.textos({
      en: { 'Ronda terminada (de prueba): no se guarda.': 'Round finished (test): it is not saved.', Acentos: 'Accents' },
      fr: { 'Ronda terminada (de prueba): no se guarda.': 'Série terminée (à l’essai) : elle n’est pas enregistrée.', Acentos: 'Accents' },
    });
    const principal = () => A.principal();
    const subEs = (t) => (!t ? '' : A.idiomaUI() === 'es' ? esc(t) : `${A.btnEs()}${A.ocultaEs(t)}`);
    const subTit = (t) => (A.idiomaUI() === 'es' ? subEs(t) : '');
    const VB = { info: null, ses: null, i: 0, res: [], hecho: null, t0: 0, elegidos: [], foco: null, sug: [], fichaAuto: null, cargando: null };
    const ACENTOS = ['é', 'è', 'ê', 'ë', 'à', 'â', 'ç', 'î', 'ï', 'ô', 'û', 'ù', 'ü', 'œ'];
    const mas = () => A.st.mas;
    const conf = () => (mas().verbConf = mas().verbConf || { grupos: [1, 2, 3], tiempos: ['pres', 'pc', 'imp', 'fut'], frecuentes: true, modo: 'tabla', n: 15, ficha: 0 });
    const guardar = () => A.recordar();
    let tic = null;
    // el teclado de acentos escribe en la última casilla con el foco
    document.addEventListener('focusin', (e) => { if (e.target && e.target.matches && e.target.matches('input.idi-vresp')) VB.foco = e.target; });

    /** La información del entrenador (fichas, paradigmas, verbos flojos), de idiomasPanel.js; se vuelve a pedir tras cada ronda */
    function info(nueva) {
      if (nueva || !VB.cargando) VB.cargando = A.Motor.verbosInicio().then((x) => { VB.info = x; return x; }).catch((e) => { VB.cargando = null; throw e; });
      return VB.cargando;
    }

    // ---------------------------------------------------------------- la vista
    async function pintar() {
      const pr = principal();
      if (!VB.info) {
        pr.innerHTML = A.marco('idi-v-verbos', `<div class="idi-barra"><a href="${A.dir()}" class="idi-volver">← ${esc(ui('Volver'))}</a><h2>🔁 ${esc(ui('Practica los verbos'))}</h2></div><p class="cargando">${esc(ui('Cargando los verbos…'))}</p>`);
        try { await info(); } catch (e) { pr.innerHTML = A.marco('idi-v-verbos', `<p class="aviso">${esc(e.message || String(e))}</p>`); return; }
        if (A.vista() !== 'verbos') return;
      }
      const I2 = VB.info;
      if (I2.falta) {
        pr.innerHTML = A.marco('idi-v-verbos', `<div class="idi-barra"><a href="${A.dir()}" class="idi-volver">← ${esc(ui('Volver'))}</a></div><p class="vacio">${esc(ui('Falta la base de verbos en el paquete de idiomas. Ejecuta «Sincronizar».'))}</p>`);
        return;
      }
      const c = conf(), plegada = !!mas().verbPlegada;
      const fichas = I2.fichas || [], fi = fichas[Math.min(c.ficha || 0, fichas.length - 1)];
      pr.innerHTML = A.marco('idi-v-verbos', `<div class="idi-barra"><a href="${A.dir()}" class="idi-volver" data-v="volver">← ${esc(ui('Volver'))}</a><h2>🔁 ${esc(ui('Practica los verbos'))} · ${esc(ui('francés'))}</h2>
          <span class="tenue idi-mini">${esc(ui('{0} verbos (Verbiste)', I2.total.toLocaleString(A.loc())))}</span></div>
        ${A.bandaPrueba()}
        <div class="idi-practica idi-verbos${plegada ? ' plegada' : ''}">
          <aside class="idi-pr-ficha">
            <div class="idi-pr-ficha-cab"><button type="button" class="idi-plegar" data-v="plegar" title="${esc(plegada ? ui('Desplegar las fichas') : ui('Plegar las fichas'))}" aria-label="${esc(plegada ? ui('Desplegar las fichas') : ui('Plegar las fichas'))}">${plegada ? '▶' : '◀'}</button>
              ${plegada ? `<span class="idi-vertical">${esc(ui('Fichas de conjugación'))}</span>` : `<div class="idi-vtabs" role="tablist">${fichas.map((f, j) => `<button type="button" role="tab" aria-selected="${j === (c.ficha || 0)}" data-vficha="${j}">${esc(f.formato === 'particularidades' || A.idiomaUI() !== 'es' ? f.titulo : String(f.titulo_es || f.titulo).replace(/^Verbos del? /, '').replace(/\s*\(.*\)$/, ''))}</button>`).join('')}</div>`}</div>
            ${plegada || !fi ? '' : `<div class="idi-pr-ficha-cuerpo" lang="fr">${fi.formato === 'particularidades' ? cuerpoParticularidades(fi) : `<h3 class="idi-vtit">${esc(fi.titulo)}</h3><p class="idi-ficha-sub">${subTit(fi.titulo_es)}</p>${fi.formato === 'conjugacion' ? cuerpoConjugacion(fi) : A.cuerpoFicha(fi, 'fr', null, { compacta: true, marcable: true })}`}</div>`}
          </aside>
          <section class="idi-pr-ej idi-vzona"></section></div>`);
      if (!plegada && fi) {
        const p = A.parte('personal');
        if (p) p.habilitarMarcas(pr.querySelector('.idi-pr-ficha-cuerpo'), fi.id);
      }
      if (VB.ses) pintarEjercicio(); else pintarConf();
    }

    // Ficha de conjugación (diseño «por modos»): cabecera breve, pestañas de verbos modelo y, por modo, las tablas de todos los tiempos
    const MODOS_V = [['Indicatif', 'Indicativo', 'iB', ['pres', 'imp', 'ps', 'fut', 'pc', 'pqp', 'pant', 'fant', 'fproche']], ['Conditionnel', 'Condicional', 'iok', ['cond', 'condpasse']],
      ['Subjonctif', 'Subjuntivo', 'iC', ['subj', 'subjimp', 'subjpasse', 'subjpqp']], ['Impératif', 'Imperativo', 'iaviso', ['impe', 'impepasse']]];
    const NOMBRE_T = { pres: 'Présent', imp: 'Imparfait', ps: 'Passé simple', fut: 'Futur simple', pc: 'Passé composé', pqp: 'Plus-que-parfait', pant: 'Passé antérieur',
      fant: 'Futur antérieur', fproche: 'Futur proche', cond: 'Présent', condpasse: 'Passé', subj: 'Présent', subjimp: 'Imparfait', subjpasse: 'Passé', subjpqp: 'Plus-que-parfait', impe: 'Présent', impepasse: 'Passé' };
    const negrita = (t) => esc(t).replace(/«([^»]+)»/g, '<b>$1</b>');
    /** «suis parti / partie» → «suis parti(e)»; «sommes partis / parties» → «sommes parti(e)s» */
    function compactar(formas) {
      if (formas.length < 2) return formas[0] || '';
      const pref = formas[0].includes(' ') ? formas[0].slice(0, formas[0].lastIndexOf(' ') + 1) : '';
      if (!formas.every((f) => f.startsWith(pref))) return formas.join(' / ');
      const fin = formas.map((f) => f.slice(pref.length));
      const base = fin.map((f) => f.replace(/e?s?$/, '')).reduce((a, b) => (b.length < a.length ? b : a));
      if (!fin.every((f) => f.replace(/e?s?$/, '') === base || f === base)) return formas.join(' / ');
      const conE = fin.some((f) => /es?$/.test(f.slice(base.length))), todasS = fin.every((f) => /s$/.test(f.slice(base.length))), algunaS = fin.some((f) => /s$/.test(f.slice(base.length)));
      return `${pref}${base}${conE ? '(e)' : ''}${todasS ? 's' : algunaS ? '(s)' : ''}`;
    }
    /** Forma con la raíz en gris y la terminación en color; en compuestos, el auxiliar en otro color */
    function formaColor(f, raiz) {
      const i = f.lastIndexOf(' ');
      const aux = i > 0 ? f.slice(0, i + 1) : '', resto = i > 0 ? f.slice(i + 1) : f;
      const r = raiz && resto.startsWith(raiz) ? raiz : '';
      return `${aux ? `<span class="idi-vaux">${esc(aux)}</span>` : ''}${r ? `<span class="idi-vraiz">${esc(r)}</span>` : ''}<b class="idi-vterm">${esc(resto.slice(r.length))}</b>`;
    }
    /** Pestaña «Compuestos, doble auxiliar y perífrasis»: una subpestaña por tema, solo explicación (texto, tablas y listas) */
    function cuerpoParticularidades(fc, sub) {
      const subs = fc.subpestanas || [];
      const i = Math.min(sub != null ? sub : mas().verbSub || 0, subs.length - 1), sp = subs[i] || { bloques: [] };
      return `${sub == null ? `<div class="idi-vsubs" role="tablist">${subs.map((x, j) => `<button type="button" role="tab" aria-selected="${j === i}" data-vsub="${j}">${esc(x.titulo)}</button>`).join('')}</div>` : ''}
        <div class="idi-vpart">${(sp.bloques || []).map((b, j) => `<div class="idi-vpbloque" data-k="${esc(sp.id)}-${j}">${b.titulo ? `<h4>${esc(b.titulo)}</h4>` : ''}
          ${b.tipo === 'tabla' ? `<div class="idi-tabla-env"><table class="idi-tabla"><thead><tr>${(b.cabecera || []).map((c) => `<th>${esc(c)}</th>`).join('')}</tr></thead><tbody>${(b.filas || []).map((r) => `<tr>${r.map((c) => `<td>${negrita(c)}</td>`).join('')}</tr>`).join('')}</tbody></table></div>`
            : b.tipo === 'lista' ? `<ul class="idi-lista">${(b.items || []).map((x) => `<li>${negrita(x)}</li>`).join('')}</ul>` : `<p>${negrita(b.texto || '')}</p>`}</div>`).join('')}</div>`;
    }
    function cuerpoConjugacion(fc) {
      const P = (VB.info && VB.info.paradigmas) || {};
      const idx = Math.max(0, Math.min(((mas().verbModelo || {})[fc.id]) || 0, (fc.modelos || []).length - 1));
      const mod = (fc.modelos || [])[idx] || {}, par = P[mod.verbo];
      const tabs = (fc.modelos || []).length > 1 ? `<div class="idi-vmodelos" role="tablist">${fc.modelos.map((m, j) => `<button type="button" role="tab" aria-selected="${j === idx}" data-vmodelo="${j}">${esc(m.verbo)}</button>`).join('')}</div>` : '';
      const comp = ((VB.info && VB.info.fichas) || []).find((x) => x.id === 'fr.v.compuestos') || {};
      const notaDe = (k) => (fc.notas || {})[k] || (comp.notas || {})[k] || '';
      const tabla = (k) => {
        const filas = par.tiempos[k] || []; if (!filas.length) return '';
        return `<div class="idi-vt" data-k="t-${k}"><h5>${esc(NOMBRE_T[k])}</h5>${filas.map((x) => `<div class="idi-vt-f"><span class="idi-vt-p">${esc(x.pronombre)}</span><span>${formaColor(compactar(x.formas), par.raiz)}</span></div>`).join('')}
          ${notaDe(k) ? `<div class="idi-vt-nota" data-k="n-${k}">${negrita(notaDe(k))}</div>` : ''}</div>`;
      };
      return `<ul class="idi-vcab" data-k="cab">${(fc.cabecera || []).map((c) => `<li>${negrita(c)}</li>`).join('')}</ul>
        ${tabs}
        ${par ? `<div class="idi-vmodelo-cab"><b>${esc(par.verbo)}</b> <span class="tenue">${subEs(par.trad)}</span>
            <span class="idi-vchipaux" title="${esc(ui('Auxiliar de los tiempos compuestos'))}">aux. ${esc(par.auxiliar)}</span>
            ${mod.nota ? `<div class="idi-mini tenue" data-k="mn">${negrita(mod.nota)}</div>` : ''}</div>
          ${MODOS_V.map(([m, es, color, ks]) => `<section class="idi-vbloque v-${color}"><h4>${m}${A.idiomaUI() === 'es' ? ` <small>${es}</small>` : ''}</h4><div class="idi-vrejilla">${ks.map(tabla).join('')}</div></section>`).join('')}
          <div class="idi-vt-nota" data-k="part"><b>Participes:</b> présent <b>${esc(par.participios.presente)}</b> · passé <b>${esc(par.participios.pasado.join(', '))}</b></div>`
        : `<p class="tenue">${esc(ui('Falta la base de verbos.'))}</p>`}
        ${(fc.notas_finales || []).filter((n) => !/^Participi/i.test(n)).map((n, j) => `<div class="idi-vt-nota" data-k="nf${j}">${negrita(n)}</div>`).join('')}
        ${(fc.extra || []).map((e, j) => `<details class="idi-sec s-material" ${j === 0 ? 'open' : ''}><summary><span class="idi-sec-ico">📌</span>${esc(e.titulo || '')}</summary><div class="idi-sec-cuerpo" data-k="x${j}">
          ${e.tipo === 'tabla' ? `<div class="idi-tabla-env"><table class="idi-tabla"><thead><tr>${(e.cabecera || []).map((c) => `<th>${esc(c)}</th>`).join('')}</tr></thead><tbody>${(e.filas || []).map((r) => `<tr>${r.map((c) => `<td>${negrita(c)}</td>`).join('')}</tr>`).join('')}</tbody></table></div>`
            : `<ul class="idi-lista">${(e.items || []).map((x) => `<li>${negrita(x)}</li>`).join('')}</ul>`}</div></details>`).join('')}`;
    }

    // ---------------------------------------------------------------- configurar una ronda
    function pintarConf() {
      const z = principal().querySelector('.idi-vzona'); if (!z) return;
      const c = conf(), I2 = VB.info;
      const modos = [...new Set(I2.tiempos.map((t) => t[1]))];
      z.innerHTML = `<div class="idi-ej-tarjeta idi-vconf">
        <h3>${esc(ui('Entrenador de conjugación'))}</h3>
        <div class="idi-vfila"><span class="idi-vlab">${esc(ui('Grupos'))}</span><div class="segmentos">${[1, 2, 3].map((g) => `<button type="button" data-vgrupo="${g}" aria-pressed="${c.grupos.includes(g)}">${esc(g === 1 ? ui('1.er grupo') : ui('{0}.º grupo', g))} <small>(${I2.grupos[g - 1]})</small></button>`).join('')}</div>
          <label class="idi-vchk"><input type="checkbox" data-vfrec ${c.frecuentes ? 'checked' : ''}> ${esc(ui('solo verbos frecuentes'))}</label></div>
        <div class="idi-vfila col"><span class="idi-vlab">${esc(ui('Tiempos'))} <button type="button" class="idi-enlace" data-vt="basicos">${esc(ui('básicos'))}</button> · <button type="button" class="idi-enlace" data-vt="todos">${esc(ui('todos'))}</button> · <button type="button" class="idi-enlace" data-vt="ninguno">${esc(ui('ninguno'))}</button></span>
          <div class="idi-vtiempos">${modos.map((md) => `<div class="idi-vmodo"><b>${esc(md)}</b><div class="idi-vtchips">${I2.tiempos.filter((t) => t[1] === md).map((t) => `<button type="button" class="idi-vtchip" data-vtiempo="${t[0]}" aria-pressed="${c.tiempos.includes(t[0])}">${esc(t[2])}</button>`).join('')}</div></div>`).join('')}</div></div>
        <div class="idi-vfila col"><span class="idi-vlab">${esc(ui('Verbos'))}</span>
          <div class="idi-vbusca"><input type="search" class="idi-vq" lang="fr" placeholder="${esc(ui('Busca un verbo (p. ej. prendre) y elígelo…'))}" autocomplete="off" spellcheck="false"><div class="idi-vsug"></div></div>
          <div class="idi-vchips">${VB.elegidos.map((v) => `<span class="idi-vchip" lang="fr">${esc(v)} <button type="button" data-vquitar="${esc(v)}" aria-label="${esc(ui('Quitar'))}">✕</button></span>`).join('') || `<span class="tenue idi-mini">${esc(ui('Sin verbos elegidos: se escogerán 3 al azar.'))}</span>`}</div></div>
        <div class="idi-vfila"><span class="idi-vlab">${esc(ui('Modo'))}</span><div class="segmentos"><button type="button" data-vmodo="tabla" aria-pressed="${c.modo === 'tabla'}" title="${esc(ui('Un verbo y un tiempo: las seis personas'))}">${esc(ui('Tabla (6 personas)'))}</button><button type="button" data-vmodo="mezcla" aria-pressed="${c.modo === 'mezcla'}" title="${esc(ui('Una forma por pregunta, verbos y tiempos mezclados'))}">${esc(ui('Mezcla (una forma)'))}</button></div>
          ${c.modo === 'mezcla' ? `<label>· ${ui('{0} preguntas', `<input type="number" class="idi-vn" min="5" max="60" value="${c.n || 15}">`)}</label>` : ''}</div>
        <p class="idi-acciones"><button type="button" class="primario" data-v="empezar">▶ ${esc(VB.elegidos.length ? ui('Empezar') : ui('Empezar con 3 verbos al azar'))}</button>
          ${VB.elegidos.length ? `<button type="button" class="idi-boton" data-v="azar">🎲 ${esc(ui('3 al azar'))}</button>` : ''}
          ${I2.debiles.length ? `<button type="button" class="idi-boton" data-v="debiles" title="${esc(ui('Las combinaciones verbo + tiempo que más fallas'))}">⚠ ${esc(ui('Lo que más fallo'))}</button>` : ''}</p>
        ${I2.debiles.length ? `<p class="idi-mini tenue">${esc(ui('Más flojos:'))} ${I2.debiles.map((d) => `<span lang="fr">${esc(d.verbo)}</span> (${esc((I2.tiempos.find((t) => t[0] === d.tiempo) || [])[2] || d.tiempo)}) ${d.pct} %`).join(' · ')}</p>` : ''}
      </div>`;
    }
    let claveVerbo = 0, tq = null;
    async function buscarVerbo(q) {
      const clave = ++claveVerbo;
      let lista = [];
      try { lista = await A.Motor.verbosBuscar({ q }); } catch { lista = []; }
      if (clave !== claveVerbo) return;
      const box = principal().querySelector('.idi-vsug'); if (!box) return;
      VB.sug = lista;
      box.innerHTML = lista.map((x) => `<button type="button" data-velegir="${esc(x.verbo)}"><b lang="fr">${esc(x.verbo)}</b> <span class="tenue">${esc(Number(x.grupo) === 1 ? ui('1.er grupo') : ui('{0}.º grupo', x.grupo))}${A.idiomaUI() === 'es' && x.trad ? ` · ${esc(x.trad)}` : ''}</span></button>`).join('');
    }
    async function pedirSesion(extra) {
      const c = conf();
      if (!c.tiempos.length) { A.avisar(ui('Elige al menos un tiempo.')); return; }
      try {
        const s = await A.Motor.verbosSesion({ grupos: c.grupos, tiempos: c.tiempos, frecuentes: c.frecuentes, modo: c.modo, n: c.n, elegidos: VB.elegidos, ...extra });
        VB.ses = s; VB.i = 0; VB.res = []; VB.hecho = null; VB.t0 = Date.now(); VB.fichaAuto = null;
        pintar();
      } catch (e) { A.avisar(e.message || String(e)); }
    }

    // ---------------------------------------------------------------- una ronda
    const tecladoAcentos = () => `<div class="idi-acentos" aria-label="${esc(ui('Acentos'))}">${ACENTOS.map((a) => `<button type="button" data-acento="${a}" tabindex="-1">${a}</button>`).join('')}</div>`;
    const norm = (x) => String(x || '').toLowerCase().replace(/œ/g, 'oe').replace(/æ/g, 'ae').replace(/[’`´]/g, "'").replace(/\s+/g, ' ').trim();
    const quitaAc = (x) => x.normalize('NFD').replace(/[̀-ͯ]/g, '');
    const corregirV = (resp, escrito) => { const r = norm(escrito); if (!r) return { ok: false, casi: false }; if (resp.some((x) => norm(x) === r)) return { ok: true }; return { ok: false, casi: resp.some((x) => quitaAc(norm(x)) === quitaAc(r)) }; };
    const pronTxt = (p) => (/'$/.test(p) ? p : `${p} `);
    const IRREG = new Set('être avoir aller faire dire pouvoir vouloir savoir devoir venir voir prendre'.split(' '));
    const fichaPara = (it) => (IRREG.has(it.verbo) ? 3 : (it.grupo || 1) - 1);
    /** Lo que se pide, bien visible: modo (con su color) y tiempo */
    const COLOR_MODO = { Indicatif: 'iB', Conditionnel: 'iok', Subjonctif: 'iC', 'Impératif': 'iaviso' };
    const cabTiempo = (it) => {
      const [m, t] = String(it.nombreTiempo || '').split(' · ');
      return `<div class="idi-vpide v-${COLOR_MODO[m] || 'iB'}"><span class="idi-vpide-modo">${esc(m || '')}</span><span class="idi-vpide-t">${esc(t || '')}</span></div>`;
    };
    function pintarEjercicio() {
      const S2 = VB.ses, it = S2.items[VB.i], total = S2.items.length;
      const c = conf(), fd = fichaPara(it);
      // la ficha de la izquierda sigue al verbo que se practica (su grupo y, si es uno de los modelos, ese modelo)
      if (!mas().verbPlegada && VB.fichaAuto !== `${VB.i}`) {
        VB.fichaAuto = `${VB.i}`;
        const fc = (VB.info.fichas || [])[fd]; const jm = fc ? (fc.modelos || []).findIndex((m) => m.verbo === it.verbo) : -1;
        const cambia = c.ficha !== fd || (jm >= 0 && ((mas().verbModelo || {})[fc.id] || 0) !== jm);
        if (jm >= 0) mas().verbModelo = { ...(mas().verbModelo || {}), [fc.id]: jm };
        if (cambia) { c.ficha = fd; guardar(); pintar(); return; }
      }
      const z = principal().querySelector('.idi-vzona'); if (!z) return;
      const voz = A.vozDisponible();
      const cab = `<div class="idi-pr-cab"><span class="idi-pr-tipo">${esc(S2.modo === 'tabla' ? ui('Tabla') : ui('Mezcla'))} · ${esc(ui('{0} de {1}', VB.i + 1, total))}</span>
        <span class="tenue">⏱ <span class="idi-vreloj">${A.reloj((Date.now() - VB.t0) / 1000)}</span></span><button type="button" class="idi-boton" data-v="terminar">${esc(ui('Terminar'))}</button></div>
        <div class="idi-pr-puntos">${S2.items.map((x, j) => { const r = VB.res.filter((y) => y.idx === j); const ok = r.length && r.every((y) => y.ok); return `<i class="${r.length ? (ok ? 'ok' : 'mal') : j === VB.i ? 'actual' : ''}"></i>`; }).join('')}</div>`;
      const h = VB.hecho;
      if (S2.modo === 'tabla') {
        z.innerHTML = `${cab}<div class="idi-ej-tarjeta">
          ${cabTiempo(it)}
          <h2 class="idi-vverbo" lang="fr">${voz ? `<button type="button" class="idi-voz" data-decir="${esc(it.verbo)}" aria-label="${esc(ui('Escuchar'))}">🔊</button>` : ''}${esc(it.verbo)} <small class="tenue">${subEs(it.trad)}</small></h2>
          <div class="idi-vtabla">${it.filas.map((f, k) => {
            const r = h && h[k];
            return `<label class="idi-vfilaej ${r ? (r.ok ? 'ok' : 'mal') : ''}"><span class="idi-vpron" lang="fr">${esc(f.pronombre)}</span>
              <input class="idi-vresp" data-k="${k}" lang="fr" autocomplete="off" spellcheck="false" ${r ? 'disabled' : ''} value="${esc(r ? r.escrito : '')}">
              ${r ? `<span class="idi-vsol" lang="fr">${r.ok ? '✓' : `${r.casi ? '≈ ' : '✗ '}<b>${esc(f.respuestas[0])}</b>`}${f.respuestas.length > 1 ? ` <span class="tenue">(${esc(f.respuestas.slice(1).join(' · '))})</span>` : ''}</span>` : ''}</label>`;
          }).join('')}</div>
          ${h ? '' : tecladoAcentos()}
          <div class="idi-ej-botones">${h ? `<button type="button" class="primario" data-v="siguiente">${esc(VB.i + 1 < total ? ui('Siguiente →') : ui('Ver resultado'))}</button>` : `<button type="button" class="primario" data-v="comprobar">${esc(ui('Comprobar'))}</button>`}</div>
          ${h && h.some((r) => !r.ok) ? `<p class="idi-mini tenue">${esc(ui('Consulta la ficha del grupo a la izquierda para repasar la regla. ≈ = solo fallan los acentos.'))}</p>` : ''}</div>`;
      } else {
        const r = h && h[0];
        z.innerHTML = `${cab}<div class="idi-ej-tarjeta">
          ${cabTiempo(it)}
          <h2 class="idi-vverbo" lang="fr">${esc(it.verbo)} <small class="tenue">${subEs(it.trad)}</small></h2>
          <label class="idi-vfilaej grande ${r ? (r.ok ? 'ok' : 'mal') : ''}"><span class="idi-vpron" lang="fr">${esc(it.pronombre)}</span>
            <input class="idi-vresp" data-k="0" lang="fr" autocomplete="off" spellcheck="false" ${r ? 'disabled' : ''} value="${esc(r ? r.escrito : '')}"></label>
          ${r ? `<div class="idi-ver ${r.ok ? 'ok' : 'mal'}"><div class="idi-ver-cab">${esc(r.ok ? `✓ ${ui('Correcto')}` : r.casi ? `≈ ${ui('Casi: revisa los acentos')}` : `✗ ${ui('No es correcto')}`)}</div>
            <div class="idi-ver-frase">${voz ? `<button type="button" class="idi-voz" data-decir="${esc(pronTxt(it.pronombre).replace(/[()]/g, '') + it.respuestas[0])}" aria-label="${esc(ui('Escuchar'))}">🔊</button>` : ''}<span lang="fr"><b>${esc(pronTxt(it.pronombre) + it.respuestas[0])}</b>${it.respuestas.length > 1 ? ` <span class="tenue">· ${esc(ui('también {0}', it.respuestas.slice(1).join(' · ')))}</span>` : ''}</span></div></div>` : tecladoAcentos()}
          <div class="idi-ej-botones">${r ? `<button type="button" class="primario" data-v="siguiente">${esc(VB.i + 1 < total ? ui('Siguiente →') : ui('Ver resultado'))}</button>` : `<button type="button" class="primario" data-v="comprobar">${esc(ui('Comprobar'))}</button><button type="button" class="idi-boton" data-v="nose">${esc(ui('No lo sé'))}</button>`}</div></div>`;
      }
      const ins = [...z.querySelectorAll('input.idi-vresp:not([disabled])')];
      if (ins[0]) ins[0].focus();
      const sg = z.querySelector('[data-v="siguiente"]'); if (sg) sg.focus({ preventScroll: true });
      clearInterval(tic);
      tic = setInterval(() => { const x = principal() && principal().querySelector('.idi-vreloj'); if (!x || !VB.ses) { clearInterval(tic); return; } x.textContent = A.reloj((Date.now() - VB.t0) / 1000); }, 1000);
    }
    function comprobar(enBlanco) {
      if (!VB.ses || VB.hecho) return;
      const z = principal().querySelector('.idi-vzona'), it = VB.ses.items[VB.i];
      const ins = [...z.querySelectorAll('input.idi-vresp')];
      if (!enBlanco && ins.every((i) => !i.value.trim())) return;
      const filas = VB.ses.modo === 'tabla' ? it.filas : [it];
      VB.hecho = filas.map((f, k) => ({ escrito: enBlanco ? '' : (ins[k] ? ins[k].value : ''), ...corregirV(f.respuestas, enBlanco ? '' : (ins[k] ? ins[k].value : '')) }));
      VB.hecho.forEach((r, k) => VB.res.push({ idx: VB.i, verbo: it.verbo, tiempo: it.tiempo, persona: filas[k].persona, ok: !!r.ok }));
      pintarEjercicio();
    }
    function siguiente() {
      VB.hecho = null;
      if (VB.i + 1 < VB.ses.items.length) { VB.i += 1; pintarEjercicio(); } else terminar();
    }
    /** Como verbosTerminar de idiomasPanel.js, en memoria: lo practicado por verbo y tiempo, y la línea de sesión */
    async function terminar() {
      clearInterval(tic);
      const res = VB.res, seg = (Date.now() - VB.t0) / 1000, inicio = VB.ses && VB.ses.inicio;
      VB.ses = null;
      if (res.length) {
        const st = A.statsVerbos(), ahora = new Date().toISOString();
        for (const r of res) {
          const k = `${r.verbo}|${r.tiempo}`;
          const x = A.PR.verbos[k] ? A.PR.verbos[k] : JSON.parse(JSON.stringify(st[k] || { i: 0, a: 0, fallos: {} }));
          x.i += 1; if (r.ok) x.a += 1; else x.fallos[r.persona] = (x.fallos[r.persona] || 0) + 1; x.u = ahora;
          A.PR.verbos[k] = x;
        }
        A.PR.sesiones.push({ id: `v${Date.now()}`, fecha: inicio || ahora, lengua: 'fr', tipo: 'verbos', minutos: Math.round(seg / 6) / 10,
          materias: [], ejercicios: res.length, aciertos: res.filter((x) => x.ok).length, prueba: true });
        try { await info(true); } catch { /* sigue con la información anterior */ }
        A.ponerBandaPrueba();
      }
      const ok = res.filter((x) => x.ok).length, pct = res.length ? Math.round((100 * ok) / res.length) : 0;
      const porComb = {};
      for (const r of res) { const k = `${r.verbo}|${r.tiempo}`; porComb[k] = porComb[k] || { ok: 0, n: 0 }; porComb[k].n += 1; if (r.ok) porComb[k].ok += 1; }
      const z = principal().querySelector('.idi-vzona');
      if (!z || A.vista() !== 'verbos') return;
      if (!res.length) { pintarConf(); return; }
      z.innerHTML = `<div class="idi-ej-tarjeta idi-vfin"><span class="idi-anillo grande" style="--p:${pct}"><b>${pct}%</b></span>
          <h2>${esc(ui('{0} de {1} formas', ok, res.length))}</h2><p class="tenue">${esc(ui('{0} de práctica', A.reloj(seg)))} · ${esc(ui('Ronda terminada (de prueba): no se guarda.'))}</p>
          <div class="idi-fin-fichas">${Object.entries(porComb).map(([k, x]) => { const [v, t] = k.split('|'); return `<div><b lang="fr">${esc(v)}</b><span>${x.ok}/${x.n}</span><span class="tenue">${esc((VB.info.tiempos.find((y) => y[0] === t) || [])[2] || t)}</span></div>`; }).join('')}</div>
          <p class="idi-acciones centro"><button type="button" class="primario" data-v="otra">${esc(ui('Otra ronda'))}</button></p></div>`;
    }

    // ---------------------------------------------------------------- para la Libreta
    async function fichaConjugacion(id) {
      try { await info(); } catch { return null; }
      return (VB.info.fichas || []).find((f) => f.id === id) || null;
    }
    /** Todo el cuerpo de una ficha de verbos (con todas sus subpestañas), para buscar el contexto de los subrayados */
    function cuerpoLibreta(f) {
      if (f.formato === 'conjugacion') return cuerpoConjugacion(f);
      if (f.formato === 'particularidades') return (f.subpestanas || []).map((sp, j) => cuerpoParticularidades(f, j)).join('');
      return A.cuerpoFicha(f, 'fr', null, { marcable: true });
    }

    return {
      nombre: 'verbos',
      fichaConjugacion, cuerpoLibreta,
      vistas: { verbos: () => pintar() },
      refrescar: () => pintar(),
      cambioModo() { VB.info = null; VB.cargando = null; },
      deshacer() { VB.info = null; VB.cargando = null; },
      salir(v) { if (v !== 'verbos') { clearInterval(tic); } },
      // con una ronda a medias, Esc no sale (se termina con «Terminar»)
      atras: () => (VB.ses ? null : {}),
      clic(ev, t) {
        if (A.vista() !== 'verbos') return false;
        const c = conf();
        const b = t.closest('[data-v]');
        if (b) {
          const a = b.dataset.v;
          if (a === 'volver') { VB.ses = null; clearInterval(tic); return false; }   // el enlace sigue su camino
          ev.preventDefault();
          if (a === 'plegar') { mas().verbPlegada = !mas().verbPlegada; guardar(); pintar(); }
          else if (a === 'empezar') pedirSesion({ aleatorios: VB.elegidos.length ? 0 : 3 });
          else if (a === 'azar') { VB.elegidos = []; pedirSesion({ aleatorios: 3 }); }
          else if (a === 'debiles') pedirSesion({ debiles: true });
          else if (a === 'comprobar') comprobar(false);
          else if (a === 'nose') comprobar(true);
          else if (a === 'siguiente') siguiente();
          else if (a === 'terminar') terminar();
          else if (a === 'otra') pintarConf();
          return true;
        }
        const vf = t.closest('[data-vficha]');
        if (vf) { c.ficha = Number(vf.dataset.vficha); guardar(); pintar(); return true; }
        const vs = t.closest('[data-vsub]');
        if (vs) { mas().verbSub = Number(vs.dataset.vsub); guardar(); pintar(); return true; }
        const vm = t.closest('[data-vmodelo]');
        if (vm) { const fi = (VB.info.fichas || [])[c.ficha || 0]; if (fi) { mas().verbModelo = { ...(mas().verbModelo || {}), [fi.id]: Number(vm.dataset.vmodelo) }; guardar(); A.conservarScroll(() => pintar()); } return true; }
        const g = t.closest('[data-vgrupo]');
        if (g) { const n = Number(g.dataset.vgrupo); c.grupos = c.grupos.includes(n) ? c.grupos.filter((x) => x !== n) : [...c.grupos, n].sort(); if (!c.grupos.length) c.grupos = [n]; guardar(); pintarConf(); return true; }
        const ti = t.closest('[data-vtiempo]');
        if (ti) { const k = ti.dataset.vtiempo; c.tiempos = c.tiempos.includes(k) ? c.tiempos.filter((y) => y !== k) : [...c.tiempos, k]; guardar(); ti.setAttribute('aria-pressed', String(c.tiempos.includes(k))); return true; }
        const vt = t.closest('[data-vt]');
        if (vt) { c.tiempos = vt.dataset.vt === 'todos' ? VB.info.tiempos.map((x) => x[0]) : vt.dataset.vt === 'ninguno' ? [] : ['pres', 'pc', 'imp', 'fut']; guardar(); pintarConf(); return true; }
        const md = t.closest('[data-vmodo]');
        if (md) { c.modo = md.dataset.vmodo; guardar(); pintarConf(); return true; }
        const qv = t.closest('[data-vquitar]');
        if (qv) { VB.elegidos = VB.elegidos.filter((v) => v !== qv.dataset.vquitar); pintarConf(); return true; }
        const el = t.closest('[data-velegir]');
        if (el) { if (!VB.elegidos.includes(el.dataset.velegir)) VB.elegidos.push(el.dataset.velegir); pintarConf(); const q = principal().querySelector('.idi-vq'); if (q) q.focus(); return true; }
        const ac = t.closest('[data-acento]');
        if (ac) {
          const i = VB.foco && VB.foco.isConnected ? VB.foco : principal().querySelector('input.idi-vresp:not([disabled])');
          if (!i || i.disabled) return true;
          const a0 = i.selectionStart == null ? i.value.length : i.selectionStart, c0 = i.selectionEnd == null ? a0 : i.selectionEnd;
          i.value = i.value.slice(0, a0) + ac.dataset.acento + i.value.slice(c0); i.setSelectionRange(a0 + 1, a0 + 1); i.focus();
          return true;
        }
        return false;
      },
      cambio(ev, t) {
        if (A.vista() !== 'verbos') return false;
        if (t.matches('[data-vfrec]')) { conf().frecuentes = t.checked; guardar(); return true; }
        if (t.matches('.idi-vn')) { conf().n = Number(t.value) || 15; guardar(); return true; }
        return false;
      },
      entrada(ev, t) {
        if (A.vista() !== 'verbos' || !t.matches('.idi-vq')) return false;
        clearTimeout(tq);
        const q = t.value;
        tq = setTimeout(() => buscarVerbo(q), 150);
        return true;
      },
      teclaCampo(ev, t) {
        if (A.vista() !== 'verbos') return false;
        if (t.matches('input.idi-vresp')) {
          VB.foco = t;
          if (ev.key !== 'Enter') return false;
          ev.preventDefault(); ev.stopPropagation();
          const ins = [...principal().querySelectorAll('input.idi-vresp:not([disabled])')];
          const k = ins.indexOf(t);
          if (ins[k + 1]) ins[k + 1].focus(); else comprobar(false);
          return true;
        }
        if (t.matches('.idi-vq') && ev.key === 'Enter') {
          ev.preventDefault();
          const x = VB.sug[0]; if (x && !VB.elegidos.includes(x.verbo)) { VB.elegidos.push(x.verbo); pintarConf(); const q = principal().querySelector('.idi-vq'); if (q) q.focus(); }
          return true;
        }
        return false;
      },
      /** Intro pasa a la siguiente (con el foco fuera de un botón: el botón ya lo hace) */
      tecla(ev) {
        if (A.vista() !== 'verbos' || ev.key !== 'Enter' || (document.activeElement || {}).tagName === 'BUTTON') return false;
        if (principal().querySelector('.idi-vzona [data-v="siguiente"]')) { siguiente(); return true; }
        return false;
      },
    };
  },
};
