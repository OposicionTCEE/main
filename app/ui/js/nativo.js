// Puente con la envoltura nativa (main/app/mac/TCEE.swift, clase Puente; main/APP.md §13): lo que una página no puede hacer
// sola, como leer y escribir en el Calendario del Mac (iCloud). La página manda {op, id, …} por
// window.webkit.messageHandlers.tcee y la envoltura contesta llamando a Nativo.respuesta({id, ok, …}).
// Fuera de la app (en las pruebas o en un navegador) no hay puente: disponible() es false y quien lo usa no enseña nada de esto.
'use strict';
window.Nativo = (() => {
  const pendientes = new Map();
  let siguiente = 0;
  const puente = () => (window.webkit && window.webkit.messageHandlers && window.webkit.messageHandlers.tcee) || null;

  function disponible() { return !!puente(); }

  /**
   * Pide algo a la envoltura. Devuelve una promesa con su respuesta ({ok: true, …}) o un error (con .codigo si lo trae).
   * espera: milisegundos hasta darlo por perdido (pedir permiso puede tardar lo que tarde el usuario en contestar al Mac).
   */
  function pedir(op, datos = {}, espera = 60000) {
    const p = puente();
    if (!p) return Promise.reject(Object.assign(new Error('Sin la envoltura de la app'), { codigo: 'sin-puente' }));
    const id = ++siguiente;
    return new Promise((ok, mal) => {
      const reloj = setTimeout(() => {
        if (!pendientes.has(id)) return;
        pendientes.delete(id);
        mal(Object.assign(new Error('La app no ha contestado'), { codigo: 'sin-respuesta' }));
      }, espera);
      pendientes.set(id, { ok, mal, reloj });
      try { p.postMessage({ ...datos, op, id }); } catch (e) { clearTimeout(reloj); pendientes.delete(id); mal(e); }
    });
  }

  /** La envoltura contesta aquí */
  function respuesta(r) {
    const p = r && pendientes.get(r.id);
    if (!p) return;
    pendientes.delete(r.id);
    clearTimeout(p.reloj);
    if (r.ok) p.ok(r); else p.mal(Object.assign(new Error(r.error || 'Error de la app'), { codigo: r.codigo || 'error' }));
  }

  return { disponible, pedir, respuesta };
})();
