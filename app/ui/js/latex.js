// Lectura del título de un tema a partir de su main.tex. Copia de extension/parser.js (sinComentario, entreLlaves, limpiar,
// tituloTema y, desde la 0.58.3, sinNotas): si cambia allí, se cambia aquí igual.
'use strict';
window.Latex = (() => {
  /** Quita comentarios LaTeX de una línea (respetando \%) */
  function sinComentario(linea) {
    for (let i = 0; i < linea.length; i++) {
      if (linea[i] === '%' && (i === 0 || linea[i - 1] !== '\\')) return linea.slice(0, i);
    }
    return linea;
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

  /**
   * 0.58.3: un título sin sus notas para el agente, \agente{…} (main/ESCRITURA.md, «Notas para el agente»): no salen en el PDF, así
   * que tampoco en el título (\title{Título \agente{revisar}} → «Título»), como sinNotas de extension/parser.js. Con
   * extension/notasClaude.js, si ya lo ha cargado el Editor (latexhtml.js); si no, la misma lectura de las de primer nivel: la llave,
   * detrás de espacios y, como mucho, un salto de renglón, y lo de dentro hasta su } (sin cerrar, hasta el final)
   */
  const RX_AGENTE = /\\agente(?![A-Za-z])[ \t]*(?:\r?\n[ \t]*)?\{/g;
  function sinNotas(t) {
    if (t.indexOf('\\agente') < 0) return t;
    const NC = window.LatexHTML && window.LatexHTML.notasClaude ? window.LatexHTML.notasClaude() : null;
    const notas = [];
    if (NC) for (const n of NC.buscar(t)) { if (n.nivel === 0) notas.push([n.desde, n.hasta]); }
    else {
      RX_AGENTE.lastIndex = 0;
      let m;
      while ((m = RX_AGENTE.exec(t))) {
        let barras = 0;
        while (m.index - 1 - barras >= 0 && t[m.index - 1 - barras] === '\\') barras++;
        if (barras % 2 === 1) continue;   // «\\agente»: un salto de línea y la palabra, no la orden
        let prof = 0;
        let fin = t.length;
        for (let j = m.index + m[0].length - 1; j < t.length; j++) {
          if (t[j] === '\\') { j++; continue; }
          if (t[j] === '{') prof++;
          else if (t[j] === '}' && --prof === 0) { fin = j + 1; break; }
        }
        notas.push([m.index, fin]);
        RX_AGENTE.lastIndex = fin;
      }
    }
    let s = t;
    for (const [a, b] of notas.reverse()) s = s.slice(0, a) + s.slice(b);
    return s;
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
    const lineas = zona.split('\n').map(sinComentario).join('\n');
    const m = /\\title\s*\{/.exec(lineas);
    if (!m) return null;
    const [conNotas] = entreLlaves(lineas, m.index + m[0].length - 1);
    const crudo = sinNotas(conNotas);   // 0.58.3
    const partes = crudo.split(/\\\\(\[[^\]]*\])?/).filter((p) => p !== undefined && !/^\[/.test(p));
    const quitarPrefijo = (s) => s.replace(/^\s*Tema\s+[0-9A-Za-z.]+\s*[-–—:]+\s*/, '');
    const corto = quitarPrefijo(limpiar(partes[0] || ''));
    const resto = partes.slice(1).map(limpiar).filter(Boolean).join(' ');
    return { corto: corto || null, completo: resto || null };
  }

  return { tituloTema, sinNotas };
})();
