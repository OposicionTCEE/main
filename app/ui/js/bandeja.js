// La bandeja de los agentes (main/APP.md §20–§21; 0.10, DE PRUEBA): los mensajes que dejas para un agente desde la Mesa (lo
// seleccionado en un documento, con su cita, y lo que quieras que sepa o haga), vinculados a temas y a otros documentos. No se
// ejecuta nada al dejarlos: esperan aquí hasta que, desde el panel del agente de un tema, se los das («Dárselos al agente»).
// De prueba, como el agente: la bandeja vive en la memoria de la página y se vacía con ⌘R o al cerrar la app.
//
// Un mensaje: {id (el de su marca magenta en el PDF), texto, origen, creado, estado: pendiente | entregado, entregadoA, entregado,
//   cita: {texto, documento, ruta, pagina, referencia}, vinculos: [{tipo: 'tema', codigo, titulo} | {tipo: 'documento', ruta, titulo}]}
'use strict';
window.Bandeja = (() => {
  const mensajes = [];
  const oyentes = new Set();
  const corta = (s, n) => { const t = String(s || '').replace(/\s+/g, ' ').trim(); return t.length > n ? `${t.slice(0, n - 1).trimEnd()}…` : t; };

  function avisar() {
    for (const f of [...oyentes]) {
      try { f(); } catch (e) { console.error(e); }   // un oyente roto no deja sin aviso a los demás
    }
  }

  /** Pone un mensaje nuevo o cambia uno que ya estaba (mismo id) */
  function poner(m) {
    if (!m || !m.id) return null;
    const k = mensajes.findIndex((x) => x.id === m.id);
    if (k >= 0) mensajes[k] = Object.assign({}, mensajes[k], m, { cambiado: Date.now() });
    else mensajes.push(Object.assign({ estado: 'pendiente', creado: Date.now(), vinculos: [] }, m));
    avisar();
    return m.id;
  }

  function quitar(id) {
    const k = mensajes.findIndex((x) => x.id === id);
    if (k < 0) return false;
    mensajes.splice(k, 1);
    avisar();
    return true;
  }

  const copia = (m) => JSON.parse(JSON.stringify(m));
  /** Todos, los pendientes primero y, dentro, del más nuevo al más viejo */
  function lista() {
    return mensajes.map(copia).sort((a, b) => (a.estado === 'pendiente' ? 0 : 1) - (b.estado === 'pendiente' ? 0 : 1) || b.creado - a.creado);
  }
  const temas = (m) => (m.vinculos || []).filter((v) => v.tipo === 'tema').map((v) => v.codigo);
  /** Los pendientes vinculados a un tema */
  const deTema = (codigo) => lista().filter((m) => m.estado === 'pendiente' && temas(m).includes(codigo));
  /** Para el panel del agente de un tema: los pendientes vinculados a él (vinculado: true) y los que no van a ningún tema */
  const paraTema = (codigo) => lista().filter((m) => m.estado === 'pendiente' && (temas(m).includes(codigo) || !temas(m).length))
    .map((m) => Object.assign(m, { vinculado: temas(m).includes(codigo) }));
  /** Los temas con mensajes pendientes: {codigo: cuántos} */
  function porTema() {
    const n = {};
    for (const m of mensajes) if (m.estado === 'pendiente') for (const c of temas(m)) n[c] = (n[c] || 0) + 1;
    return n;
  }

  /** Dados a un agente: dejan de estar pendientes (siguen en la lista, para saber a quién se dieron) */
  function entregar(ids, codigo) {
    const ahora = Date.now();
    for (const m of mensajes) if (ids.includes(m.id) && m.estado === 'pendiente') Object.assign(m, { estado: 'entregado', entregadoA: codigo, entregado: ahora });
    avisar();
  }

  /** Lo que lee el agente: la cita (con su referencia), el mensaje y los documentos vinculados */
  function textoParaAgente(m) {
    const c = m.cita && m.cita.texto ? `«${corta(m.cita.texto, 400)}»${m.cita.referencia ? ` ${m.cita.referencia}` : ''}: ` : '';
    const ds = (m.vinculos || []).filter((v) => v.tipo === 'documento').map((v) => v.titulo || v.ruta);
    return `${c}${m.texto}${ds.length ? ` (Documentos vinculados: ${ds.join('; ')})` : ''}`;
  }

  return {
    poner, quitar, lista, deTema, paraTema, porTema, entregar, textoParaAgente,
    pendientes: () => mensajes.filter((m) => m.estado === 'pendiente').length,
    escuchar: (f) => { oyentes.add(f); return () => oyentes.delete(f); },
  };
})();
