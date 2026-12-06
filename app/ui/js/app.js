// La app: navegación por secciones (en la dirección, #temas, para que ⌘R vuelva al mismo sitio) y teclas generales.
'use strict';
(() => {
  const principal = document.getElementById('principal');
  const editor = document.getElementById('editor');
  window.App = { temas: '#temas' };   // última vista de Temas (con sus filtros), para volver desde el editor
  let pantalla = null;                // la pantalla que recibe las teclas
  const SECCIONES = {
    temas: 'Temas',
    calendario: 'Calendario',
    cante: 'Cante',
    test: 'Test',
    idiomas: 'Idiomas',
    relaciones: 'Relaciones',
    editor: 'Editor',
  };
  const PENDIENTES = {
    cante: 'grabar y transcribir el cante',
    test: 'los test',
    idiomas: 'los idiomas',
    relaciones: 'las relaciones entre temas',
  };

  function leer() {
    const [seccion, consulta] = location.hash.slice(1).split('?');
    return { seccion: SECCIONES[seccion] ? seccion : 'temas', params: new URLSearchParams(consulta || '') };
  }

  function mostrar() {
    const { seccion, params } = leer();
    for (const a of document.querySelectorAll('.lateral a')) {
      if (a.dataset.seccion === seccion) a.setAttribute('aria-current', 'page'); else a.removeAttribute('aria-current');
    }
    document.title = `${SECCIONES[seccion]} · TCEE`;
    const enEditor = seccion === 'editor';
    document.body.classList.toggle('en-editor', enEditor);
    if (enEditor) { pantalla = window.PantallaEditor; window.PantallaEditor.mostrar(editor, params); return; }
    if (seccion === 'calendario') { pantalla = window.PantallaCalendario; window.PantallaCalendario.mostrar(principal, params); return; }
    if (seccion === 'temas') {
      window.App.temas = location.hash || '#temas';
      pantalla = window.PantallaTemas;
      window.PantallaTemas.mostrar(principal, params);
      return;
    }
    pantalla = null;
    principal.innerHTML = `<section class="vacia"><h1>${SECCIONES[seccion]}</h1>`
      + `<p>Esta pantalla aún no está hecha. De momento, ${PENDIENTES[seccion]} sigue${seccion === 'test' || seccion === 'idiomas' || seccion === 'relaciones' ? 'n' : ''} en el Panel Oposición de VS Code.</p></section>`;
  }

  document.addEventListener('keydown', (e) => {
    if (pantalla && pantalla.tecla(e)) e.preventDefault();
  });
  window.addEventListener('hashchange', mostrar);
  mostrar();
})();
