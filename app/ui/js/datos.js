// Datos de la app, siempre de solo lectura, a través de la envoltura (main/app/mac/TCEE.swift):
//   /datos/<ruta>[?hasta=N][&opcional=1]  un fichero de la carpeta TCEE (o sus N primeros bytes); con opcional, si no
//                                          existe, 204 sin contenido en lugar de un error
//   /lista/<ruta>            lo que hay en una carpeta: [{nombre, carpeta}]
'use strict';
window.Datos = (() => {
  const ruta = (r) => r.split('/').map(encodeURIComponent).join('/');

  /** Texto de un fichero de TCEE, o null si no existe. opciones: {hasta: N bytes, opcional: true si puede no existir} */
  async function texto(r, opciones = {}) {
    const q = new URLSearchParams();
    if (opciones.hasta) q.set('hasta', opciones.hasta);
    if (opciones.opcional) q.set('opcional', '1');
    try {
      const resp = await fetch(`/datos/${ruta(r)}${q.toString() ? `?${q}` : ''}`, { cache: 'no-store' });
      return resp.ok && resp.status !== 204 ? await resp.text() : null;
    } catch { return null; }
  }

  async function json(r) {
    const t = await texto(r);
    if (t == null) return null;
    try { return JSON.parse(t); } catch { return null; }
  }

  async function lista(r) {
    try {
      const resp = await fetch(`/lista/${ruta(r)}`, { cache: 'no-store' });
      return resp.ok ? await resp.json() : [];
    } catch { return []; }
  }

  /** Ejecuta f sobre cada elemento, como mucho n a la vez */
  async function enParalelo(elementos, n, f) {
    let i = 0;
    const trabajador = async () => { while (i < elementos.length) { const e = elementos[i++]; await f(e); } };
    await Promise.all(Array.from({ length: Math.min(n, elementos.length) }, trabajador));
  }

  const numero = (codigo) => Number(codigo.split('.')[2]);
  const PARTES = [['3', 'A'], ['3', 'B'], ['4', 'A'], ['4', 'B']];

  /**
   * El temario: {temas, bloques}. Cada tema: {codigo, ejercicio, parte, ruta, titulo, subtitulo, estado, cuerpo, bloque}
   * estado: 'ok' | 'error' | null (sin compilar); cuerpo: páginas del cuerpo en la última compilación o null.
   * bloques: los de config/bloques.json por ejercicio (solo existe el 3.º).
   */
  let temarioLeido = null;
  /** El temario (ver leerTemario), leído una sola vez: lo comparten la pantalla Temas y el buscador del editor */
  function temario() {
    if (!temarioLeido) temarioLeido = leerTemario().then((d) => { if (!d) temarioLeido = null; return d; });
    return temarioLeido;
  }

  async function leerTemario() {
    const config = await json('main/config/bloques.json');
    const temas = [];
    for (const [ejercicio, parte] of PARTES) {
      const carpeta = `temario/Ejercicio-${ejercicio}/Parte-${parte}`;
      for (const e of await lista(carpeta)) {
        if (e.carpeta && /^[34]\.[AB]\.\d+$/.test(e.nombre)) temas.push({ codigo: e.nombre, ejercicio, parte, ruta: `${carpeta}/${e.nombre}` });
      }
    }
    if (!temas.length) return null;

    await enParalelo(temas, 12, async (t) => {
      const [tex, estado, cuerpo] = await Promise.all([
        texto(`${t.ruta}/main.tex`, { hasta: 49152 }),   // el \title está siempre en los primeros 26 KB
        texto(`${t.ruta}/.build/estado`, { opcional: true }),
        texto(`${t.ruta}/.build/cuerpo`, { opcional: true }),
      ]);
      const titulo = tex ? window.Latex.tituloTema(tex) : null;
      t.titulo = ((titulo && titulo.corto) || `Tema ${t.codigo}`).replace(/([^.])\.$/, '$1');   // sin el punto final de algunos títulos (los puntos suspensivos se quedan)
      t.subtitulo = (titulo && titulo.completo) || '';
      const e = (estado || '').trim();
      t.estado = e === 'ok' || e === 'error' ? e : null;
      const c = (cuerpo || '').trim();
      t.cuerpo = /^\d+$/.test(c) ? Number(c) : null;
    });

    const bloques = (config && config.ejercicios) || {};
    for (const [ejercicio, def] of Object.entries(bloques)) {
      for (const b of def.bloques || []) {
        for (const codigo of b.temas || []) {
          const t = temas.find((x) => x.codigo === codigo && x.ejercicio === ejercicio);
          if (t) t.bloque = b.id;
        }
      }
    }
    temas.sort((a, b) => a.ejercicio.localeCompare(b.ejercicio) || a.parte.localeCompare(b.parte) || numero(a.codigo) - numero(b.codigo));
    return { temas, bloques };
  }

  /**
   * Un tema entero, para el editor: {codigo, ruta, texto, titulo, subtitulo, estado, cuerpo, pdf} o null si no existe.
   * pdf: dirección del PDF compilado (.build/main.pdf) o null.
   */
  async function tema(codigo) {
    const m = /^([34])\.([AB])\.\d+$/.exec(codigo || '');
    if (!m) return null;
    const carpeta = `temario/Ejercicio-${m[1]}/Parte-${m[2]}/${codigo}`;
    const [tex, estado, cuerpo, pdf] = await Promise.all([
      texto(`${carpeta}/main.tex`),
      texto(`${carpeta}/.build/estado`, { opcional: true }),
      texto(`${carpeta}/.build/cuerpo`, { opcional: true }),
      texto(`${carpeta}/.build/main.pdf`, { opcional: true, hasta: 1 }),
    ]);
    if (tex == null) return null;
    const titulo = window.Latex.tituloTema(tex);
    const e = (estado || '').trim();
    const c = (cuerpo || '').trim();
    return {
      codigo,
      ruta: carpeta,
      texto: tex,
      titulo: ((titulo && titulo.corto) || `Tema ${codigo}`).replace(/([^.])\.$/, '$1'),
      subtitulo: (titulo && titulo.completo) || '',
      estado: e === 'ok' || e === 'error' ? e : null,
      cuerpo: /^\d+$/.test(c) ? Number(c) : null,
      pdf: pdf != null ? `/datos/${ruta(`${carpeta}/.build/main.pdf`)}` : null,
    };
  }

  return { temario, tema, texto, json, lista, ruta };
})();
