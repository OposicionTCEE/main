// Lectura del título de un tema a partir de su main.tex. Copia de extension/parser.js (sinComentario, entreLlaves, limpiar,
// tituloTema): si cambia allí, se cambia aquí igual.
'use strict';
window.Latex = (() => {
  /** Quita comentarios LaTeX de una línea (respetando \%) */
  function sinComentario(linea) {
    for (let i = 0; i < linea.length; i++) {
      if (linea[i] === '%' && (i === 0 || linea[i - 1] !== '\\')) return linea.slice(0, i);
    }
    return linea;
  }

  // Las líneas sin comentarios como las lee TeX en lo que toca a las notas para Claude (%>, %>> y %<< al principio de la línea;
  // main/ESCRITURA.md, «Notas para Claude»): copia de lineasTeX de extension/parser.js (desde la 0.58.2), con la regla de
  // extension/notasClaude.js (tipoLinea) escrita aquí. Una línea de nota no deja nada, ni su salto, y si la de antes acaba en
  // comentario tampoco deja el suyo, ni la sangría de la siguiente: «Introduc%⏎%> nota⏎ción» es «Introducción»
  const esNota = (l) => /^[ \t]*%(?:>>|>|<<)/.test(l.endsWith('\r') ? l.slice(0, -1) : l);
  function sinNotas(lineas) {
    const n = lineas.length;
    let out = '', comido = false;
    for (let i = 0; i < n; i++) {
      const nota = esNota(lineas[i]);
      const s = nota ? '' : sinComentario(lineas[i]);
      const t = comido ? s.replace(/^[ \t]+/, '') : s;
      const come = nota || (s.length < lineas[i].length && i + 1 < n && esNota(lineas[i + 1]));
      out += t + (come || i === n - 1 ? '' : comido && !t.trim() ? '\n\n' : '\n');
      comido = come;
    }
    return out;
  }

  /** Contenido entre llaves equilibradas desde la posición de '{'. Devuelve [contenido, fin] */
  function entreLlaves(texto, i) {
    let prof = 0;
    for (let j = i; j < texto.length; j++) {
      const c = texto[j];
      if (c === '\\') { j++; continue; }
      if (c === '{') prof++;
      else if (c === '}') { prof--; if (prof === 0) return [texto.slice(i + 1, j), j + 1]; }
    }
    return [texto.slice(i + 1), texto.length];
  }

  /** Fragmento LaTeX → texto legible */
  function limpiar(t) {
    let s = t;
    for (let k = 0; k < 4; k++) s = s.replace(/\\[a-zA-Z]+\*?\s*(\[[^\]]*\])?\{([^{}]*)\}/g, '$2');
    s = s.replace(/\\(large|Large|LARGE|small|normalsize|bfseries|itshape|centering|hfill|newline|quad|qquad)\b/g, ' ')
      .replace(/\\\\/g, ' ')
      .replace(/\\[a-zA-Z]+\*?/g, ' ')
      .replace(/[{}$]/g, '')
      .replace(/~/g, ' ')
      .replace(/---/g, '—').replace(/--/g, '–')
      .replace(/\s+/g, ' ')
      .trim();
    return s;
  }

  /** Título del tema: {corto, completo} (corto, sin «Tema X.Y.N --»; completo, el subtítulo) o null */
  function tituloTema(texto) {
    const doc = texto.indexOf('\\begin{document}');
    const zona = doc >= 0 ? texto.slice(0, doc + 4000) : texto;
    const lineas = sinNotas(zona.split('\n'));
    const m = /\\title\s*\{/.exec(lineas);
    if (!m) return null;
    const [crudo] = entreLlaves(lineas, m.index + m[0].length - 1);
    const partes = crudo.split(/\\\\(\[[^\]]*\])?/).filter((p) => p !== undefined && !/^\[/.test(p));
    const quitarPrefijo = (s) => s.replace(/^\s*Tema\s+[0-9A-Za-z.]+\s*[-–—:]+\s*/, '');
    const corto = quitarPrefijo(limpiar(partes[0] || ''));
    const resto = partes.slice(1).map(limpiar).filter(Boolean).join(' ');
    return { corto: corto || null, completo: resto || null };
  }

  return { tituloTema };
})();
