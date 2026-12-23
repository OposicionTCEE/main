// LaTeX de un tema → bloques editables y HTML para el editor de la app (main/APP.md §8).
// Un bloque es un trozo exacto del main.tex (párrafo, título, entorno, figura, fórmula…): se enseña limpio y, al editarlo,
// se ve y se cambia su LaTeX tal cual. Juntando los bloques con sus separadores sale el fichero idéntico (para cuando guarde).
// Solo usa lo que tiene Safari 15.4 (main/APP.md §5): nada de lookbehind en las expresiones regulares.
'use strict';
window.LatexHTML = (() => {
  const esc = (s) => String(s).replace(/[&<>"]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]));

  // Significado de cada color (main/config/colores.json; se sustituye por el del fichero al abrir el editor)
  const NOTAS = {
    magenta: { nombre: 'Para Claude', significado: 'Indicación para Claude' },
    red: { nombre: 'Tus notas', significado: 'Pendiente / OJO (nota tuya)' },
    orange: { nombre: 'Por verificar', significado: 'Duda: dato por verificar' },
  };

  // ------------------------------------------------------------------ notas para Claude: %> nota y %>> zona … %<< (0.58.2)
  // La lógica es la del panel, main/extension/notasClaude.js, cargada tal cual (modulos.js; reglas en ESCRITURA.md, «Notas para
  // Claude»). editor.js la espera antes de pintar el primer tema; mientras no ha llegado, las notas nuevas se ven como comentarios.
  // La usan también latexcm.js (el modo LaTeX), escritura.js (⌃C, la lista de colores e Intro) y agente.js
  let NC = null;
  let pidiendoNC = null;
  function cargarNotasClaude() {
    if (NC) return Promise.resolve(NC);
    if (!pidiendoNC && window.Modulos) {
      pidiendoNC = window.Modulos.cargar('main/extension/notasClaude.js').then((m) => { NC = m; return m; },
        (err) => { console.error(err); pidiendoNC = null; return null; });
    }
    return pidiendoNC || Promise.resolve(null);
  }
  const notasClaude = () => NC;
  // en «Limpio», cada nota que va dentro de un bloque deja una marca (\uE000n\uE001, caracteres de uso privado) donde acaba lo que
  // se lee de la línea de encima, y, ya pintado el bloque, la marca se cambia por su recuadro (CLAUDE_HTML[n]); dentro de una
  // fórmula, la marca sale de ella y va detrás (claudeDe)
  const RX_MARCA_CLAUDE = /\uE000(\d+)\uE001/g;
  let CLAUDE_HTML = [];

  // ------------------------------------------------------------------ lectura básica
  /** Índice del } que cierra el { que está en i (respeta \{ \} y comentarios), o -1 */
  function cierre(s, i) {
    let prof = 0;
    for (let j = i; j < s.length; j++) {
      const c = s[j];
      if (c === '\\') { j++; continue; }
      if (c === '%') { const k = s.indexOf('\n', j); if (k < 0) return -1; j = k; continue; }
      if (c === '{') prof++;
      else if (c === '}') { prof--; if (prof === 0) return j; }
    }
    return -1;
  }

  /** Índice del ] que cierra el [ que está en i (las llaves de dentro se respetan), o -1 */
  function cierreCorchete(s, i) {
    for (let j = i + 1; j < s.length; j++) {
      const c = s[j];
      if (c === '\\') { j++; continue; }
      if (c === '{') { const k = cierre(s, j); if (k < 0) return -1; j = k; continue; }
      if (c === ']') return j;
    }
    return -1;
  }

  /** Quita los comentarios (% sin escapar) con su salto de línea y los espacios de la línea siguiente, como hace TeX */
  function sinComentarios(s) {
    if (s.indexOf('%') < 0) return s;
    let out = '';
    let i = 0;
    while (i < s.length) {
      const c = s[i];
      if (c === '\\') { out += s.slice(i, i + 2); i += 2; continue; }
      if (c === '%') {
        let k = s.indexOf('\n', i);
        if (k < 0) break;
        k++;
        while (k < s.length && (s[k] === ' ' || s[k] === '\t')) k++;
        i = k;
        continue;
      }
      out += c;
      i++;
    }
    return out;
  }

  const inicioDeLinea = (s, j) => {
    let k = j - 1;
    while (k >= 0 && (s[k] === ' ' || s[k] === '\t')) k--;
    return k < 0 || s[k] === '\n';
  };

  /** Fin (posición tras \end{nombre}) del entorno que empieza en p, con anidamiento del mismo nombre */
  function finEntorno(s, p, nombre) {
    const abre = `\\begin{${nombre}}`;
    const cierra = `\\end{${nombre}}`;
    let prof = 0;
    let j = p;
    while (j < s.length) {
      const a = s.indexOf(abre, j);
      const c = s.indexOf(cierra, j);
      if (c < 0) return s.length;
      if (a >= 0 && a < c) { prof++; j = a + abre.length; } else { prof--; j = c + cierra.length; if (prof <= 0) return j; }
    }
    return s.length;
  }

  // ------------------------------------------------------------------ bloques
  const TITULO = /^\\(section|subsection|subsubsection|paragraph|anexo)(\*?)\s*(\[[^\]]*\])?\s*\{/;
  const ORDEN_BLOQUE = /^\\(imagenfit|imagenfithorizontal|imagenit|imeganfit|imagefit|imagenfi|eqblock|puntosclave|modificaciones|MyBibItem)(?![A-Za-z])/;
  const ARGS_BLOQUE = { imagenfit: 3, imagenfithorizontal: 3, imagenit: 3, imeganfit: 3, imagefit: 3, imagenfi: 3, eqblock: 2, puntosclave: 1, modificaciones: 1, MyBibItem: 4 };
  const ORDEN_SUELTA = /^\\(MyBibliography|MyTOC|mylistofequations|MyListOfFigures|maketitle|changebox|clearpage|newpage|pagebreak|bigskip|medskip|smallskip|FloatBarrier|RequestRestore|pagenumbering|setcounter|vspace\*?|addcontentsline|phantomsection|appendix|tableofcontents)(?![A-Za-z])/;
  const ARGS_SUELTA = { pagenumbering: 1, setcounter: 2, vspace: 1, 'vspace*': 1, addcontentsline: 3 };
  const ENTORNO_EN_LINEA = /^\\begin\{(aligned|alignedat|cases|array|matrix|pmatrix|bmatrix|vmatrix|split|gathered|smallmatrix)\}/;

  /** Lee desde p una orden con su [opcional] y hasta n argumentos {…}; devuelve la posición final */
  function finOrden(s, p, n) {
    let j = p;
    const salto = () => { let k = j; let lineas = 0; while (k < s.length && /\s/.test(s[k])) { if (s[k] === '\n') lineas++; k++; } return lineas <= 1 ? k : j; };
    let k = salto();
    if (s[k] === '[') { const c = cierreCorchete(s, k); if (c > 0) j = c + 1; }
    for (let a = 0; a < n; a++) {
      k = salto();
      if (s[k] !== '{') break;
      const c = cierre(s, k);
      if (c < 0) return s.length;
      j = c + 1;
    }
    return j;
  }

  /** Fin de un párrafo que empieza en p: línea en blanco, o una línea que empieza por un bloque distinto */
  function finParrafo(s, p) {
    let prof = 0;
    let j = p;
    while (j < s.length) {
      const c = s[j];
      if (c === '\\') {
        if (prof === 0 && j > p && inicioDeLinea(s, j)) {
          const r = s.slice(j, j + 80);
          if ((/^\\begin\{/.test(r) && !ENTORNO_EN_LINEA.test(r)) || TITULO.test(r) || ORDEN_BLOQUE.test(r) || /^\\(MyBibliography|clearpage|newpage)(?![A-Za-z])/.test(r)) return j;
        }
        j += 2;
        continue;
      }
      if (c === '%') {
        const k = s.indexOf('\n', j);
        if (k < 0) return s.length;
        // 0.58.2: un comentario al final del párrafo (una nota para Claude, %> o %<<) con una línea en blanco detrás: el párrafo
        // acaba ahí, como para TeX. Antes se saltaba la línea en blanco y el párrafo seguía con el siguiente
        let q = k + 1;
        while (q < s.length && (s[q] === ' ' || s[q] === '\t')) q++;
        if (prof === 0 && j > p && q < s.length && s[q] === '\n') return k;
        j = k + 1;
        continue;
      }
      if (c === '{') prof++;
      else if (c === '}') prof = Math.max(0, prof - 1);
      else if (c === '\n' && prof === 0) {
        let k = j + 1;
        while (k < s.length && (s[k] === ' ' || s[k] === '\t')) k++;
        if (s[k] === '\n') return j;
        if (s.startsWith('$$', k) && j > p) return j + 1;
      }
      j++;
    }
    return s.length;
  }

  /** Parte el cuerpo (lo que va entre \begin{document} y \end{document}) en bloques {tipo, nombre, ini, fin} */
  function partir(s) {
    const lista = [];
    let p = 0;
    while (p < s.length) {
      while (p < s.length && /\s/.test(s[p])) p++;
      if (p >= s.length) break;
      const ini = p;
      // los comentarios sueltos van con el bloque siguiente (así no se pierden al editar)
      while (p < s.length && s[p] === '%') {
        const k = s.indexOf('\n', p);
        p = k < 0 ? s.length : k + 1;
        while (p < s.length && /\s/.test(s[p])) p++;
      }
      if (p >= s.length) { lista.push({ tipo: 'comentario', ini, fin: s.length }); break; }
      const r = s.slice(p, p + 120);
      let m;
      let tipo = 'parrafo';
      let nombre = '';
      let fin;
      if ((m = /^\\begin\{([^}]+)\}/.exec(r)) && !ENTORNO_EN_LINEA.test(r)) {
        tipo = 'entorno'; nombre = m[1]; fin = finEntorno(s, p, nombre);
      } else if ((m = TITULO.exec(r))) {
        tipo = 'titulo'; nombre = m[1];
        const c = cierre(s, p + m[0].length - 1);
        fin = c < 0 ? s.length : c + 1;
        const lab = /^[ \t]*\\label\{[^}]*\}/.exec(s.slice(fin, fin + 200));
        if (lab) fin += lab[0].length;
      } else if ((m = ORDEN_BLOQUE.exec(r))) {
        tipo = 'orden'; nombre = m[1]; fin = finOrden(s, p + m[0].length, ARGS_BLOQUE[nombre]);
      } else if ((m = ORDEN_SUELTA.exec(r))) {
        tipo = 'suelta'; nombre = m[1]; fin = finOrden(s, p + m[0].length, ARGS_SUELTA[nombre] || 0);
      } else if (r.startsWith('$$')) {
        tipo = 'formula';
        const k = s.indexOf('$$', p + 2);
        fin = k < 0 ? s.length : k + 2;
      } else if (r.startsWith('\\[')) {
        tipo = 'formula';
        const k = s.indexOf('\\]', p + 2);
        fin = k < 0 ? s.length : k + 2;
      } else {
        fin = finParrafo(s, p);
      }
      if (fin <= p) fin = finParrafo(s, p + 1);
      lista.push({ tipo, nombre, ini, fin });
      p = fin;
    }
    return lista;
  }

  // ------------------------------------------------------------------ fórmulas
  const cacheMates = new Map();
  function mates(src, bloque) {
    if (src.indexOf('\uE000') >= 0) {
      // 0.58.2: una nota para Claude dentro de la fórmula (para TeX, un comentario): fuera del dibujo, detrás de él
      let marcas = '';
      const limpio = src.replace(RX_MARCA_CLAUDE, (x) => { marcas += x; return ''; });
      return mates(limpio, bloque) + marcas;
    }
    const clave = (bloque ? 'B' : 'I') + src;
    if (cacheMates.has(clave)) return cacheMates.get(clave);
    let html;
    if (window.katex) {
      try {
        html = window.katex.renderToString(src, { displayMode: bloque, throwOnError: false, strict: 'ignore', errorColor: '#8a8d93', trust: false, output: 'html' });
      } catch (e) {
        html = `<code class="ed-tex">${esc(src)}</code>`;
      }
    } else {
      html = `<code class="ed-tex">${esc(bloque ? `$$${src}$$` : `$${src}$`)}</code>`;
    }
    html = bloque ? `<span class="ed-formula">${html}</span>` : `<span class="ed-formula-linea">${html}</span>`;
    if (cacheMates.size > 5000) cacheMates.clear();
    cacheMates.set(clave, html);
    return html;
  }

  // ------------------------------------------------------------------ de LaTeX a HTML
  const ENVOLVER = { textbf: 'strong', textit: 'em', emph: 'em', textsl: 'em', underline: 'u', texttt: 'code', textsuperscript: 'sup', textsubscript: 'sub', hl: 'mark' };
  const SPAN = { textsc: 'ed-versalitas', nolinkurl: 'ed-url', mbox: '', text: '', textup: '', textnormal: '', textrm: '', textsf: '', makebox: '', fbox: 'ed-recuadrito', framebox: 'ed-recuadrito', boxed: 'ed-recuadrito' };
  const CAMBIOS = {
    bfseries: ['<strong>', '</strong>'], itshape: ['<em>', '</em>'], slshape: ['<em>', '</em>'], em: ['<em>', '</em>'], ttfamily: ['<code>', '</code>'],
    small: ['<span class="ed-peq">', '</span>'], footnotesize: ['<span class="ed-peq">', '</span>'], scriptsize: ['<span class="ed-mpeq">', '</span>'],
    tiny: ['<span class="ed-mpeq">', '</span>'], large: ['<span class="ed-gra">', '</span>'], Large: ['<span class="ed-gra">', '</span>'], LARGE: ['<span class="ed-gra">', '</span>'],
  };
  const NADA = new Set(['noindent', 'sloppy', 'fussy', 'centering', 'raggedright', 'raggedleft', 'hfill', 'vfill', 'clearpage', 'newpage', 'pagebreak', 'medskip', 'bigskip', 'smallskip',
    'FloatBarrier', 'RequestRestore', 'phantomsection', 'selectfont', 'normalfont', 'normalsize', 'maketitle', 'MyTOC', 'mylistofequations', 'MyListOfFigures', 'changebox', 'protect', 'relax',
    'indent', 'nopagebreak', 'allowbreak', 'displaystyle', 'tableofcontents', 'appendix', 'null', 'strut', 'hline', 'toprule', 'midrule', 'bottomrule', 'item', 'MyBibliography', 'linewidth', 'textwidth']);
  const CON_ARGS = { vspace: 1, 'vspace*': 1, hspace: 1, 'hspace*': 1, label: 1, pagenumbering: 1, setcounter: 2, addtocounter: 2, setlength: 2, addcontentsline: 3, fontfamily: 1, fontsize: 2,
    renewcommand: 2, color: 1, needspace: 1, Needspace: 1, captionsetup: 1, graphicspath: 1, thispagestyle: 1, pagestyle: 1, enlargethispage: 1, eqnote: 1, cline: 1, rule: 2, raisebox: 1, newline: 0, hangindent: 0, hangafter: 0 };
  const SIMBOLOS = {
    ldots: '…', dots: '…', textellipsis: '…', S: '§', P: '¶', o: 'ø', O: 'Ø', ae: 'æ', AE: 'Æ', ss: 'ß', euro: '€', texteuro: '€', textdegree: '°', textbackslash: '\\',
    textasciitilde: '~', textbar: '|', textless: '&lt;', textgreater: '&gt;', LaTeX: 'LaTeX', TeX: 'TeX', quad: ' ', qquad: '  ', enspace: ' ', thinspace: ' ',
    textemdash: '—', textendash: '–', textquoteleft: '‘', textquoteright: '’', guillemotleft: '«', guillemotright: '»', copyright: '©', textregistered: '®', pounds: '£',
    textperthousand: '‰', checkmark: '✓', newline: '<br>', linebreak: '<br>', par: '<span class="ed-pp"></span>', i: 'ı', textasteriskcentered: '*', textperiodcentered: '·',
  };
  const ACENTOS = { "'": '́', '`': '̀', '^': '̂', '"': '̈', '~': '̃', '=': '̄', '.': '̇', c: '̧', v: '̌', u: '̆', H: '̋', r: '̊', k: '̨' };
  const marca = (t) => `<span class="mk">${esc(t)}</span>`;

  class Lector {
    constructor(s, ctx) { this.s = s; this.p = 0; this.ctx = ctx; }

    todo() { return this.secuencia(false); }

    /** HTML hasta el final o hasta el } que cierra el grupo en curso */
    secuencia(enGrupo) {
      const s = this.s;
      let out = '';
      const abiertos = [];
      let texto = '';
      const vaciar = () => { if (texto) { out += esc(texto); texto = ''; } };
      while (this.p < s.length) {
        const c = s[this.p];
        if (c === '}') { this.p++; if (enGrupo) break; continue; }
        if (c === '{') { vaciar(); this.p++; out += this.secuencia(true); continue; }
        if (c === '\\') { vaciar(); out += this.orden(abiertos); continue; }
        if (c === '$') { vaciar(); out += this.formula(); continue; }
        if (c === '~') { vaciar(); out += '&nbsp;'; this.p++; continue; }
        if (c === '-' && s[this.p + 1] === '-') {
          vaciar();
          if (s[this.p + 2] === '-') { out += '—'; this.p += 3; } else { out += '–'; this.p += 2; }
          continue;
        }
        if (c === '`' && s[this.p + 1] === '`') { vaciar(); out += '“'; this.p += 2; continue; }
        if (c === "'" && s[this.p + 1] === "'") { vaciar(); out += '”'; this.p += 2; continue; }
        if (c === '&' && this.ctx.enTabla) { vaciar(); out += '\u0001'; this.p++; continue; }
        if (c === '\n') {
          let k = this.p + 1;
          while (k < s.length && (s[k] === ' ' || s[k] === '\t')) k++;
          if (s[k] === '\n') {
            vaciar();
            while (k < s.length && /\s/.test(s[k])) k++;
            out += '<span class="ed-pp"></span>';
            this.p = k;
            continue;
          }
          texto += ' ';
          this.p++;
          continue;
        }
        texto += c;
        this.p++;
      }
      vaciar();
      while (abiertos.length) out += abiertos.pop();
      return out;
    }

    blancos() { while (this.p < this.s.length && /\s/.test(this.s[this.p])) this.p++; }

    /** Argumento {…} en crudo (sin llaves); si no hay llave, el siguiente carácter, como hace TeX */
    arg() {
      const guarda = this.p;
      this.blancos();
      const s = this.s;
      if (s[this.p] !== '{') {
        if (this.p >= s.length) { this.p = guarda; return ''; }
        if (s[this.p] === '\\') { const m = /^\\([A-Za-z]+|.)/.exec(s.slice(this.p, this.p + 40)); const t = m ? m[0] : '\\'; this.p += t.length; return t; }
        return s[this.p++];
      }
      const c = cierre(s, this.p);
      if (c < 0) { const r = s.slice(this.p + 1); this.p = s.length; return r; }
      const r = s.slice(this.p + 1, c);
      this.p = c + 1;
      return r;
    }

    /** Argumento opcional [..] en crudo, o null */
    opt() {
      const guarda = this.p;
      while (this.p < this.s.length && (this.s[this.p] === ' ' || this.s[this.p] === '\t')) this.p++;
      if (this.s[this.p] !== '[') { this.p = guarda; return null; }
      const c = cierreCorchete(this.s, this.p);
      if (c < 0) { this.p = guarda; return null; }
      const r = this.s.slice(this.p + 1, c);
      this.p = c + 1;
      return r;
    }

    sub(src) { return new Lector(src, this.ctx).todo(); }

    formula() {
      const s = this.s;
      if (s[this.p + 1] === '$') {
        const k = s.indexOf('$$', this.p + 2);
        const src = s.slice(this.p + 2, k < 0 ? s.length : k);
        this.p = k < 0 ? s.length : k + 2;
        return marca('$$') + mates(src, true) + marca('$$');
      }
      let k = this.p + 1;
      while (k < s.length && s[k] !== '$') { if (s[k] === '\\') k++; k++; }
      const src = s.slice(this.p + 1, k);
      this.p = Math.min(s.length, k + 1);
      return marca('$') + mates(src, false) + marca('$');
    }

    simbolo(ch) {
      const s = this.s;
      if (ch === '\\') { this.opt(); return '<br>'; }
      if ('%&$#_{}'.includes(ch)) return esc(ch);
      if (ch === ',' || ch === ';' || ch === ':' || ch === '>') return ' ';
      if (ch === '!' || ch === '-' || ch === '@' || ch === '/') return '';
      if (ch === ' ' || ch === '\n') return ' ';
      if (ch === '[') {
        const k = s.indexOf('\\]', this.p);
        const src = s.slice(this.p, k < 0 ? s.length : k);
        this.p = k < 0 ? s.length : k + 2;
        return marca('\\[') + mates(src, true) + marca('\\]');
      }
      if (ch === '(') {
        const k = s.indexOf('\\)', this.p);
        const src = s.slice(this.p, k < 0 ? s.length : k);
        this.p = k < 0 ? s.length : k + 2;
        return mates(src, false);
      }
      if (ACENTOS[ch]) return this.acento(ch);
      return esc(ch);
    }

    acento(clave) {
      let base = this.arg();
      if (base === '\\i') base = 'i';
      if (base === '\\j') base = 'j';
      return esc((base + ACENTOS[clave]).normalize('NFC'));
    }

    /** Una orden: \nombre con sus argumentos */
    orden(abiertos) {
      const s = this.s;
      const ctx = this.ctx;
      const m = /^\\([A-Za-z]+)(\*?)|^\\([\s\S])/.exec(s.slice(this.p, this.p + 48));
      if (!m) { this.p++; return '\\'; }
      const inicioOrden = this.p;
      this.p += m[0].length;
      if (m[3] !== undefined) return this.simbolo(m[3]);
      const n = m[1];
      const nombre = n + (m[2] || '');
      const tras = () => { while (this.s[this.p] === ' ' || this.s[this.p] === '\t') this.p++; };   // TeX se come los espacios tras una orden sin argumentos

      if (ENVOLVER[n]) { const t = ENVOLVER[n]; return `${marca(`\\${n}{`)}<${t}>${this.sub(this.arg())}</${t}>${marca('}')}`; }
      if (Object.prototype.hasOwnProperty.call(SPAN, n)) {
        if (n === 'makebox' || n === 'framebox') this.opt();
        const cls = SPAN[n];
        const dentro = this.sub(this.arg());
        return cls ? `${marca(`\\${n}{`)}<span class="${cls}">${dentro}</span>${marca('}')}` : dentro;
      }
      if (CAMBIOS[n]) { const [a, b] = CAMBIOS[n]; abiertos.push(b); tras(); return marca(`\\${n}`) + a; }
      if (ACENTOS[n] && n.length === 1) return this.acento(n);
      if (SIMBOLOS[n] !== undefined) { tras(); return SIMBOLOS[n]; }
      if (n === 'hangindent' || n === 'hangafter') { const k = /^\s*=?\s*-?[0-9.]+\s*[a-z]*/.exec(s.slice(this.p, this.p + 20)); if (k) this.p += k[0].length; return ''; }
      if (CON_ARGS[nombre] !== undefined || CON_ARGS[n] !== undefined) {
        const veces = CON_ARGS[nombre] !== undefined ? CON_ARGS[nombre] : CON_ARGS[n];
        this.opt();
        for (let a = 0; a < veces; a++) this.arg();
        if (!veces) tras();
        return marca(`\\${nombre}`);
      }
      if (NADA.has(n)) { this.opt(); tras(); return marca(`\\${nombre}`); }

      switch (n) {
        case 'footnote': {
          this.opt();
          ctx.notaPie++;
          const num = ctx.notaPie;
          const dentro = this.sub(this.arg());
          return `${marca('\\footnote{')}<sup class="ed-llamada" data-n="${num}" role="button" tabindex="0" aria-label="Nota ${num}">${num}</sup>`
            + `<span class="ed-margen" data-n="${num}"><span class="ed-margen-num">${num}</span> ${dentro}</span>${marca('}')}`;
        }
        case 'textcolor': {
          this.opt();
          const color = this.arg().trim();
          const dentro = this.sub(this.arg());
          const nota = ctx.notasInfo[color];
          if (nota) {
            ctx.notas[color] = (ctx.notas[color] || 0) + 1;
            return `${marca(`\\textcolor{${color}}{`)}<span class="ed-nota" data-nota="${color}" title="${esc(nota.significado)}">${dentro}</span>${marca('}')}`;
          }
          const seguro = /^[A-Za-z]+$/.test(color) ? color : 'inherit';
          return `${marca(`\\textcolor{${color}}{`)}<span style="color:${seguro}">${dentro}</span>${marca('}')}`;
        }
        case 'href': {
          const url = this.arg().trim();
          const dentro = this.sub(this.arg());
          return /^(https?:|mailto:)/i.test(url) ? `<a class="ed-enlace" href="${esc(url)}">${dentro}</a>` : dentro;
        }
        case 'url': {
          const url = this.arg().trim();
          return /^https?:/i.test(url) ? `<a class="ed-enlace ed-url" href="${esc(url)}">${esc(url)}</a>` : `<span class="ed-url">${esc(url)}</span>`;
        }
        case 'authorfont': {
          const crudo = this.arg();
          const r = /Ver\s+Tema\s+([34]\.[AB]\.\d+)/.exec(crudo);
          if (r) return `${marca('\\authorfont{')}<a class="ed-remision" href="#editor?tema=${r[1]}" title="Abrir el tema ${r[1]}">${this.sub(crudo)}</a>${marca('}')}`;
          return `${marca('\\authorfont{')}<span class="ed-autor">${this.sub(crudo)}</span>${marca('}')}`;
        }
        case 'ref': case 'eqref': case 'pageref': case 'autoref': {
          const et = this.arg().trim();
          return `<span class="ed-ref" data-ref="${esc(et)}">${esc(et)}</span>`;
        }
        case 'cite': { this.opt(); return `[${esc(this.arg())}]`; }
        case 'includegraphics': { this.opt(); return imagen(this.arg().trim(), ctx); }
        case 'begin': {
          const env = this.arg().trim();
          const fin = finEntorno(s, inicioOrden, env);
          const total = `\\begin{${env}}${s.slice(this.p, fin)}`;
          this.p = fin;
          return entorno(env, total, ctx);
        }
        case 'captionof': case 'caption': {
          if (n === 'captionof') this.arg();
          this.opt();
          return `<span class="ed-leyenda-fig">${this.sub(this.arg())}</span>`;
        }
        case 'end': { this.arg(); return ''; }
        case 'imagenfit': case 'imagenfithorizontal': case 'eqblock': case 'puntosclave': case 'modificaciones':
        case 'imagenit': case 'imeganfit': case 'imagefit': case 'imagenfi': case 'MyBibItem': {
          const fin = finOrden(s, this.p, ARGS_BLOQUE[n]);
          const src = s.slice(inicioOrden, fin);
          this.p = fin;
          return ordenBloque(n, src, ctx);
        }
        case 'section': case 'subsection': case 'subsubsection': case 'paragraph': {
          this.opt();
          return `<strong>${this.sub(this.arg())}</strong>`;
        }
        default: {
          // orden desconocida: con argumento se enseña su contenido; sin él, nada (en «Con marcas» se ve su nombre)
          const guarda = this.p;
          this.blancos();
          if (this.s[this.p] === '{') return `${marca(`\\${nombre}{`)}${this.sub(this.arg())}${marca('}')}`;
          this.p = guarda;
          tras();
          return marca(`\\${nombre}`);
        }
      }
    }
  }

  const enLinea = (src, ctx) => new Lector(sinComentarios(src), ctx).todo();

  // ------------------------------------------------------------------ piezas de bloque
  function rutaImagen(nombre, ctx) {
    const limpio = nombre.replace(/^\.?\//, '').replace(/^Img\//, '');
    return `${ctx.base}/Img/${limpio.split('/').map(encodeURIComponent).join('/')}`;
  }

  function imagen(nombre, ctx) {
    const tieneExt = /\.[A-Za-z0-9]{2,4}$/.test(nombre);
    const src = rutaImagen(tieneExt ? nombre : `${nombre}.png`, ctx);
    const intentos = tieneExt ? '' : ` data-intentos="${esc(['pdf', 'jpg', 'jpeg'].map((e) => rutaImagen(`${nombre}.${e}`, ctx)).join('|'))}"`;
    return `<img class="ed-img" src="${esc(src)}" alt="${esc(nombre)}" loading="lazy" decoding="async" data-nombre="${esc(nombre)}"${intentos}>`;
  }

  /** Argumentos de una orden de bloque ya recortada: [opcional, a1, a2, …] */
  function argumentos(src, n) {
    const l = new Lector(src, {});
    const m = /^\\[A-Za-z]+\*?/.exec(src);
    l.p = m ? m[0].length : 0;
    const opt = l.opt();
    const args = [];
    for (let a = 0; a < n; a++) args.push(l.arg());
    return [opt, ...args];
  }

  const textoPlano = (html) => html.replace(RX_MARCA_CLAUDE, '').replace(/<span class="mk">[\s\S]*?<\/span>/g, '').replace(/<span class="ed-margen"[\s\S]*?<\/span><\/span>/g, '').replace(/<[^>]+>/g, '')
    .replace(/&nbsp;/g, ' ').replace(/&amp;/g, '&').replace(/&lt;/g, '<').replace(/&gt;/g, '>').replace(/&quot;/g, '"').replace(/\s+/g, ' ').trim();

  function ordenBloque(n, src, ctx) {
    if (n === 'imagenfit' || n === 'imagenfithorizontal') {
      const [, a, b, c] = argumentos(src, 3);
      ctx.figura++;
      const num = ctx.figura;
      etiquetas(src, num, ctx);
      return `<figure class="ed-figura">${marca(`\\${n}`)}<figcaption><strong>Figura ${num}</strong> ${enLinea(b || '', ctx)}</figcaption>`
        + `${imagen((a || '').trim(), ctx)}${c && c.trim() ? `<div class="ed-fig-fuente">Fuente: ${enLinea(c, ctx)}</div>` : ''}</figure>`;
    }
    if (n === 'eqblock') {
      const [, f, t] = argumentos(src, 2);
      ctx.ecuacion++;
      etiquetas(src, `E.${ctx.ecuacion}`, ctx);
      return `<div class="ed-ecuacion">${marca('\\eqblock{')}${mates(f || '', true)}<div class="ed-eq-pie"><span class="ed-eq-num">(E.${ctx.ecuacion})</span> ${enLinea(t || '', ctx)}</div>${marca('}')}</div>`;
    }
    if (n === 'puntosclave' || n === 'modificaciones') {
      const [, cont] = argumentos(src, 1);
      const titulo = n === 'puntosclave' ? 'Puntos clave' : 'Modificaciones a realizar';
      if (!(cont || '').replace(/%[^\n]*/g, '').trim()) return `<div class="ed-caja-vacia">${marca(`\\${n}{}`)}<span>${titulo}, sin escribir</span></div>`;
      return `<section class="ed-caja ed-caja-${n}"><h3 class="ed-caja-titulo">${titulo}</h3><div class="ed-caja-texto">${enLinea(cont, ctx)}</div></section>`;
    }
    if (n === 'MyBibItem') {
      const [, a, b, c, d] = argumentos(src, 4);
      ctx.biblio = (ctx.biblio || 0) + 1;
      return `<p class="ed-biblio">[${ctx.biblio}] ${enLinea(a, ctx)}. <em>${enLinea(b, ctx)}</em>. ${enLinea(c, ctx)}. ${enLinea(d, ctx)}</p>`;
    }
    // órdenes con errata (CONTEXTO.md, pendientes): en el PDF no sale nada
    return `<div class="ed-errata" title="Esta orden no existe y en el PDF no sale nada"><strong>Orden con errata:</strong> <code>\\${esc(n)}</code>. Debería ser <code>\\imagenfit</code>; en el PDF no aparece la figura.</div>`;
  }

  function etiquetas(src, valor, ctx) {
    const rx = /\\label\{([^}]*)\}/g;
    let m;
    while ((m = rx.exec(src))) ctx.etiquetas[m[1].trim()] = valor;
  }

  /** Divide por un separador fuera de llaves (& de celdas o \\ de filas) */
  function dividir(s, sep) {
    const partes = [];
    let prof = 0;
    let ini = 0;
    for (let j = 0; j < s.length; j++) {
      const c = s[j];
      if (c === '\\') {
        if (sep === '\\\\' && s[j + 1] === '\\' && prof === 0) {
          partes.push(s.slice(ini, j));
          j += 2;
          while (s[j] === ' ') j++;
          if (s[j] === '[') { const k = cierreCorchete(s, j); if (k > 0) j = k + 1; }
          ini = j;
          j--;
          continue;
        }
        j++;
        continue;
      }
      if (c === '{') prof++;
      else if (c === '}') prof--;
      else if (c === '&' && sep === '&' && prof === 0) { partes.push(s.slice(ini, j)); ini = j + 1; }
    }
    partes.push(s.slice(ini));
    return partes;
  }

  function tabla(spec, cont, ctx) {
    const anchos = [];
    spec.replace(/[pmb]\{\s*([0-9.]+)\s*\\(?:linewidth|textwidth|columnwidth)\s*\}/g, (x, f) => { anchos.push(parseFloat(f)); return x; });
    const limpio = sinComentarios(cont).replace(/\\(hline|toprule|midrule|bottomrule)(?![A-Za-z])/g, '').replace(/\\cline\{[^}]*\}/g, '');
    const filas = dividir(limpio, '\\\\').map((f) => f.trim()).filter((f) => f);
    const total = anchos.reduce((a, b) => a + b, 0);
    const cols = total ? `<colgroup>${anchos.map((a) => `<col style="width:${(a / total * 100).toFixed(1)}%">`).join('')}</colgroup>` : '';
    const html = filas.map((f) => `<tr>${dividir(f, '&').map((celda) => {
      const mc = /^\s*\\multicolumn\{(\d+)\}\{[^}]*\}\{/.exec(celda);
      if (mc) {
        const k = cierre(celda, mc[0].length - 1);
        return `<td colspan="${mc[1]}">${enLinea(celda.slice(mc[0].length, k < 0 ? celda.length : k), ctx)}</td>`;
      }
      return `<td>${enLinea(celda, ctx)}</td>`;
    }).join('')}</tr>`).join('');
    return `<div class="ed-tabla-marco"><table class="ed-tabla">${cols}<tbody>${html}</tbody></table></div>`;
  }

  /** Divide el contenido de una lista por sus \item de primer nivel */
  function items(cont) {
    const res = [];
    let prof = 0;
    let env = 0;
    let actual = null;
    for (let j = 0; j < cont.length; j++) {
      const c = cont[j];
      if (c === '%') { const k = cont.indexOf('\n', j); j = k < 0 ? cont.length : k; continue; }
      if (c === '\\') {
        const r = cont.slice(j, j + 12);
        if (r.startsWith('\\begin{')) env++;
        else if (r.startsWith('\\end{')) env--;
        else if (prof === 0 && env === 0 && /^\\item(?![A-Za-z])/.test(r)) {
          if (actual) actual.fin = j;
          actual = { ini: j + 5, fin: cont.length };
          res.push(actual);
          j += 4;
          continue;
        }
        j++;
        continue;
      }
      if (c === '{') prof++;
      else if (c === '}') prof--;
    }
    return res.map((it) => {
      let t = cont.slice(it.ini, it.fin);
      let etiqueta = null;
      const m = /^\s*\[/.exec(t);
      if (m) { const k = cierreCorchete(t, m[0].length - 1); if (k > 0) { etiqueta = t.slice(m[0].length, k); t = t.slice(k + 1); } }
      return { etiqueta, texto: t };
    });
  }

  /** Recorta \begin{nombre}[opts]{args} … \end{nombre}: devuelve {opts, args, cuerpo} */
  function trocear(total, nombre, nArgs) {
    const l = new Lector(total, {});
    l.p = (`\\begin{${nombre}}`).length;
    const opts = [];
    let o;
    while ((o = l.opt()) !== null) opts.push(o);
    const args = [];
    for (let a = 0; a < nArgs; a++) { const g = l.p; l.blancos(); if (l.s[l.p] !== '{') { l.p = g; break; } args.push(l.arg()); }
    const fin = total.lastIndexOf(`\\end{${nombre}}`);
    return { opts, args, cuerpo: total.slice(l.p, fin < l.p ? total.length : fin) };
  }

  const MATES_ENTORNO = /^(equation|align|gather|multline|eqnarray|displaymath|math|flalign)\*?$/;

  function entorno(nombre, total, ctx) {
    const abre = marca(`\\begin{${nombre}}`);
    const cierra = marca(`\\end{${nombre}}`);
    if (/^(itemize|enumerate|description|la|lnum)$/.test(nombre)) {
      const { cuerpo } = trocear(total, nombre, 0);
      const etiqueta = nombre === 'la' ? 'ol class="ed-lista ed-la"' : nombre === 'itemize' ? 'ul class="ed-lista"' : nombre === 'description' ? 'ul class="ed-lista ed-desc"' : 'ol class="ed-lista ed-num"';
      const cierreEtq = etiqueta.slice(0, 2);
      const lis = items(cuerpo).map((it) => `<li>${it.etiqueta !== null ? `<strong class="ed-item-etq">${enLinea(it.etiqueta, ctx)}</strong> ` : ''}${enLinea(it.texto, ctx)}</li>`).join('');
      return `${abre}<${etiqueta}>${lis}</${cierreEtq}>${cierra}`;
    }
    if (nombre === 'cita') {
      const { opts, cuerpo } = trocear(total, nombre, 0);
      const [autor = '', anio = '', obra = ''] = opts;
      let firma = enLinea(autor, ctx);
      if (anio.trim()) firma += `${firma ? ' ' : ''}(${enLinea(anio, ctx)})`;
      if (obra.trim()) firma += `${firma ? ', ' : ''}<em>${enLinea(obra, ctx)}</em>`;
      return `${abre}<blockquote class="ed-cita"><div>${enLinea(cuerpo, ctx)}</div>${firma ? `<footer>${firma}</footer>` : ''}</blockquote>${cierra}`;
    }
    if (nombre === 'specialblock') {
      const { args, cuerpo } = trocear(total, nombre, 1);
      return `${abre}<aside class="ed-recuadro"><div class="ed-recuadro-titulo">${enLinea(args[0] || '', ctx)}</div>${enLinea(cuerpo, ctx)}</aside>${cierra}`;
    }
    if (nombre === 'tabular' || nombre === 'tabularx' || nombre === 'longtable' || nombre === 'array') {
      const { args, cuerpo } = trocear(total, nombre, nombre === 'tabularx' ? 2 : 1);
      const spec = args[args.length - 1] || '';
      const antes = ctx.enTabla;
      ctx.enTabla = false;
      const html = tabla(spec, cuerpo, ctx);
      ctx.enTabla = antes;
      return abre + html + cierra;
    }
    if (nombre === 'minipage') {
      const { args, cuerpo } = trocear(total, nombre, 1);
      const f = /([0-9.]+)\s*\\(?:linewidth|textwidth)/.exec(args[0] || '');
      const ancho = f ? Math.min(100, parseFloat(f[1]) * 100) : 100;
      return `${abre}<div class="ed-minipage" style="width:${ancho.toFixed(1)}%">${enLinea(cuerpo, ctx)}</div>${cierra}`;
    }
    if (MATES_ENTORNO.test(nombre)) {
      const { cuerpo } = trocear(total, nombre, 0);
      const base = nombre.replace('*', '');
      const src = base === 'align' || base === 'eqnarray' || base === 'flalign' ? `\\begin{aligned}${cuerpo}\\end{aligned}` : base === 'gather' ? `\\begin{gathered}${cuerpo}\\end{gathered}` : cuerpo;
      return abre + mates(src.replace(/\\label\{[^}]*\}/g, '').replace(/\\nonumber|\\notag/g, ''), true) + cierra;
    }
    if (ENTORNO_EN_LINEA.test(`\\begin{${nombre}}`)) return mates(total, true);
    if (nombre === 'tikzpicture') return `${abre}<div class="ed-hueco">Dibujo hecho con TikZ: se ve en el PDF del tema.</div>${cierra}`;
    if (nombre === 'verbatim') { const { cuerpo } = trocear(total, nombre, 0); return `${abre}<pre class="ed-verbatim">${esc(cuerpo)}</pre>${cierra}`; }
    const { args, cuerpo } = trocear(total, nombre, nombre === 'adjustwidth' ? 2 : 0);
    const cls = nombre === 'center' ? 'ed-centro' : /^(quote|quotation|adjustwidth)$/.test(nombre) ? 'ed-sangrado' : nombre === 'tcolorbox' ? 'ed-caja' : 'ed-entorno';
    void args;
    return `${abre}<div class="${cls}">${enLinea(cuerpo, ctx)}</div>${cierra}`;
  }

  // ------------------------------------------------------------------ resaltado del LaTeX
  /** El LaTeX con colores; con plegar, cada \footnote{…} queda recogido y se abre al pulsarlo */
  function resaltar(s, plegar) {
    let out = '';
    let texto = '';
    const vaciar = () => { if (texto) { out += esc(texto); texto = ''; } };
    let i = 0;
    while (i < s.length) {
      const c = s[i];
      if (c === '%') {
        vaciar();
        const k = s.indexOf('\n', i);
        const fin = k < 0 ? s.length : k;
        // 0.58.2: una nota para Claude (%> o %>> al principio de la línea, o su cierre %<<), en magenta (ESCRITURA.md)
        const claude = (s[i + 1] === '>' || (s[i + 1] === '<' && s[i + 2] === '<')) && inicioDeLinea(s, i);
        out += `<span class="${claude ? 'r-claude' : 'r-com'}">${esc(s.slice(i, fin))}</span>`;
        i = fin;
        continue;
      }
      if (c === '\\') {
        vaciar();
        const m = /^\\([A-Za-z]+\*?|[\s\S])/.exec(s.slice(i, i + 48));
        const tok = m ? m[0] : '\\';
        const nombre = m ? m[1] : '';
        const sig = i + tok.length;
        if (plegar && nombre === 'footnote' && s[sig] === '{') {
          const k = cierre(s, sig);
          if (k > 0) {
            out += `<span class="r-pliegue" data-abierto="0"><span class="r-cmd">\\footnote</span><span class="r-llave">{</span><button type="button" class="r-resumen" title="Ver la nota">…</button>`
              + `<span class="r-dentro">${resaltar(s.slice(sig + 1, k), false)}</span><span class="r-llave">}</span></span>`;
            i = k + 1;
            continue;
          }
        }
        if (nombre === 'textcolor' && s[sig] === '{') {
          const k1 = cierre(s, sig);
          const k2 = k1 > 0 && s[k1 + 1] === '{' ? cierre(s, k1 + 1) : -1;
          if (k2 > 0) {
            const color = s.slice(sig + 1, k1).trim();
            const att = /^[A-Za-z]+$/.test(color) ? ` data-nota="${color}"` : '';
            out += `<span class="r-cmd"${att}>\\textcolor</span><span class="r-llave">{</span><span class="r-cmd"${att}>${esc(color)}</span><span class="r-llave">}{</span>`
              + `<span class="r-nota"${att}>${resaltar(s.slice(k1 + 2, k2), plegar)}</span><span class="r-llave">}</span>`;
            i = k2 + 1;
            continue;
          }
        }
        const cls = /^(section|subsection|subsubsection|paragraph|anexo)\*?$/.test(nombre) ? 'r-tit' : nombre === 'begin' || nombre === 'end' ? 'r-ent' : 'r-cmd';
        out += `<span class="${cls}">${esc(tok)}</span>`;
        i = sig;
        continue;
      }
      if (c === '$') {
        vaciar();
        const doble = s[i + 1] === '$';
        let k = i + (doble ? 2 : 1);
        if (doble) { const f = s.indexOf('$$', k); k = f < 0 ? s.length : f + 2; } else {
          while (k < s.length && s[k] !== '$') { if (s[k] === '\\') k++; k++; }
          k = Math.min(s.length, k + 1);
        }
        out += `<span class="r-mat">${esc(s.slice(i, k))}</span>`;
        i = k;
        continue;
      }
      if (c === '{' || c === '}') { vaciar(); out += `<span class="r-llave">${c}</span>`; i++; continue; }
      if (c === '&') { vaciar(); out += '<span class="r-sep">&amp;</span>'; i++; continue; }
      texto += c;
      i++;
    }
    vaciar();
    return out;
  }

  // ------------------------------------------------------------------ notas para Claude en «Limpio» (0.58.2)
  const TITULO_CLAUDE = {
    nota: 'Nota para Claude (%>): es un comentario, no sale en el PDF',
    abre: 'Zona para Claude (%>> … %<<): la instrucción vale para lo que hay hasta su %<<, que sí sale en el PDF',
    cierra: 'Fin de la zona para Claude (%<<)',
    'sin-cerrar': 'Esta zona para Claude no se cierra: falta su %<<, una línea que empiece por %<< donde acaba lo que abarca',
    suelto: 'Este %<< no cierra ninguna zona: sobra, o falta el %>> de su principio',
  };
  /** El recuadro de una nota (de su instrucción, en texto: no es LaTeX) o la marca del final de su zona */
  function htmlClaude(tipo, texto) {
    const mal = tipo === 'sin-cerrar' || tipo === 'suelto';
    if (tipo === 'cierra' || tipo === 'suelto') {
      return `<span class="ed-claude-fin${mal ? ' ed-claude-mal' : ''}" data-nota="magenta" title="${esc(TITULO_CLAUDE[tipo])}">${mal ? '%&lt;&lt; de más' : 'fin de la zona'}</span>`;
    }
    const zona = tipo !== 'nota';
    const etq = `Para Claude${zona ? ' · zona' : ''}${tipo === 'sin-cerrar' ? ' sin cerrar' : ''}`;
    const lineas = String(texto || '').split('\n').map((l) => esc(l)).join('<br>');
    return `<span class="ed-nota ed-claude${zona ? ' ed-claude-zona' : ''}${mal ? ' ed-claude-mal' : ''}" data-nota="magenta" data-claude="${tipo}" title="${esc(TITULO_CLAUDE[tipo])}">`
      + `<span class="ed-claude-etq">${etq}</span>${lineas.trim() ? ` <span class="ed-claude-texto">${lineas}</span>` : ''}</span>`;
  }

  /** Dónde empieza lo que se ve de un bloque, tras los comentarios de delante (como en partir) */
  function inicioContenido(src) {
    let p = 0;
    while (p < src.length && /\s/.test(src[p])) p++;
    while (p < src.length && src[p] === '%') {
      const k = src.indexOf('\n', p);
      p = k < 0 ? src.length : k + 1;
      while (p < src.length && /\s/.test(src[p])) p++;
    }
    return p;
  }

  /**
   * Las notas para Claude de cada bloque (main/extension/notasClaude.js), o null si no hay: por bloque, el LaTeX con las marcas
   * de las que van dentro (src), los recuadros de las que van delante de lo que se ve (antes), la zona que lo rodea (zona: cuántas)
   * y, para la leyenda, cuántas notas y zonas hay (total). Deja los recuadros en CLAUDE_HTML.
   */
  function claudeDe(doc) {
    CLAUDE_HTML = [];
    if (!NC) return null;
    const { bloques } = doc;
    let cuerpo = '';
    const ini = [];
    for (const b of bloques) { cuerpo += b.sep; ini.push(cuerpo.length); cuerpo += b.src; }
    cuerpo += doc.cola;
    if (cuerpo.indexOf('%>') < 0 && cuerpo.indexOf('%<<') < 0) return null;
    const notas = NC.buscar(cuerpo);
    if (!notas.length) return null;
    const L = NC.lineas(cuerpo);
    const iniL = [0];
    for (let i = cuerpo.indexOf('\n'); i >= 0; i = cuerpo.indexOf('\n', i + 1)) iniL.push(i + 1);
    const finL = (k) => (k + 1 < iniL.length ? iniL[k + 1] - 1 : cuerpo.length);
    // cada trozo que se ve: [primera línea, última línea, tipo, texto]
    const trozos = [];
    for (const n of notas) {
      if (n.tipo === 'nota') trozos.push([n.lineas[0], n.lineas[1], 'nota', n.instruccion]);
      else if (n.tipo === 'suelto') trozos.push([n.lineas[0], n.lineas[0], 'suelto', '']);
      else {
        trozos.push([n.cabecera[0], n.cabecera[1], n.cerrada ? 'abre' : 'sin-cerrar', n.instruccion]);
        if (n.cerrada) trozos.push([n.lineas[1], n.lineas[1], 'cierra', '']);
      }
    }
    trozos.sort((x, y) => x[0] - y[0]);
    // el bloque de cada línea (búsqueda binaria por su principio)
    const bloqueDe = (pos) => {
      let lo = 0;
      let hi = ini.length - 1;
      while (lo < hi) { const m = (lo + hi + 1) >> 1; if (ini[m] <= pos) lo = m; else hi = m - 1; }
      return lo;
    };
    const res = { src: bloques.map((b) => b.src), antes: bloques.map(() => ''), zona: bloques.map(() => 0),
      total: notas.filter((n) => n.tipo !== 'suelto').length };
    const dentro = bloques.map(() => []);   // por bloque: [desde, hasta, n] (en su LaTeX), en orden
    for (const [a, z, tipo, texto] of trozos) {
      const i = bloqueDe(iniL[a]);
      const desde = iniL[a] - ini[i];
      if (desde < 0 || desde > bloques[i].src.length) continue;
      const k = CLAUDE_HTML.push(htmlClaude(tipo, texto)) - 1;
      if (desde < inicioContenido(bloques[i].src)) res.antes[i] += CLAUDE_HTML[k];
      else dentro[i].push([desde, Math.min(finL(z) - ini[i], bloques[i].src.length), k]);
    }
    dentro.forEach((lista, i) => {
      if (!lista.length) return;
      // como para TeX, las líneas de la nota no dejan nada, ni un espacio (cada una se come su salto de línea): se quitan con su
      // salto y la marca va al final de lo que se lee de la línea de encima, delante de su comentario si lo lleva. Así, una nota
      // que parte una palabra (Intro% ⏎ %> nota ⏎ ducción) deja «Introducción», y una línea en blanco detrás sigue partiendo el
      // párrafo. Varias seguidas (una zona y su nota) comparten sitio
      const src = bloques[i].src;
      const grupos = [];
      for (const [d, h, k] of lista) {
        const fin = Math.min(src.length, h + 1);
        const g = grupos[grupos.length - 1];
        if (g && g.hasta >= d) { g.marcas += `\uE000${k}\uE001`; g.hasta = fin; continue; }
        const iniL0 = src.lastIndexOf('\n', d - 2) + 1;
        const c = NC.comentario(src.slice(iniL0, Math.max(iniL0, d - 1)));
        grupos.push({ sitio: c >= 0 ? iniL0 + c : Math.max(iniL0, d - 1), marcas: `\uE000${k}\uE001`, desde: d, hasta: fin });
      }
      let s = '';
      let p = 0;
      for (const g of grupos) { s += src.slice(p, g.sitio) + g.marcas + src.slice(g.sitio, g.desde); p = g.hasta; }
      res.src[i] = s + src.slice(p);
    });
    // la raya de la zona: la más honda de las líneas del bloque
    bloques.forEach((b, i) => {
      let k = bloqueLinea(iniL, ini[i]);
      const fin = ini[i] + b.src.length;
      let max = 0;
      for (; k < L.length && iniL[k] < fin; k++) if (L[k] && L[k].nivel > max) max = L[k].nivel;
      res.zona[i] = max;
    });
    return res;
  }
  /** La línea que contiene la posición p (iniL: el principio de cada línea) */
  function bloqueLinea(iniL, p) {
    let lo = 0;
    let hi = iniL.length - 1;
    while (lo < hi) { const m = (lo + hi + 1) >> 1; if (iniL[m] <= p) lo = m; else hi = m - 1; }
    return lo;
  }
  /** Pone los recuadros de las notas de dentro del bloque en el sitio de sus marcas */
  const conClaude = (html) => (html.indexOf('\uE000') < 0 ? html : html.replace(RX_MARCA_CLAUDE, (x, k) => CLAUDE_HTML[Number(k)] || ''));

  // ------------------------------------------------------------------ el documento
  const NIVEL = { section: 1, subsection: 2, subsubsection: 3, paragraph: 4, anexo: 1 };
  function romano(n) {
    let r = '';
    for (const [v, l] of [[1000, 'M'], [900, 'CM'], [500, 'D'], [400, 'CD'], [100, 'C'], [90, 'XC'], [50, 'L'], [40, 'XL'], [10, 'X'], [9, 'IX'], [5, 'V'], [4, 'IV'], [1, 'I']]) {
      while (n >= v) { r += l; n -= v; }
    }
    return r;
  }

  class Documento {
    /** texto: el main.tex entero; opciones: {base: '/datos/<carpeta del tema>', notas: significado de cada color} */
    constructor(texto, opciones) {
      this.opciones = opciones || {};
      this.textoOriginal = texto;
      this.cargar(texto);
      this.originales = new Set(this.bloques.map((b) => b.src));
    }

    cargar(texto) {
      const marcaInicio = '\\begin{document}';
      const k = texto.indexOf(marcaInicio);
      const ini = k >= 0 ? k + marcaInicio.length : 0;
      const kf = texto.lastIndexOf('\\end{document}');
      const fin = kf > ini ? kf : texto.length;
      this.antes = texto.slice(0, ini);
      this.despues = texto.slice(fin);
      this.preambulo = k >= 0 ? texto.slice(0, k) : '';
      const cuerpo = texto.slice(ini, fin);
      let previo = 0;
      this.bloques = partir(cuerpo).map((b) => {
        const sep = cuerpo.slice(previo, b.ini);
        previo = b.fin;
        return { tipo: b.tipo, nombre: b.nombre, src: cuerpo.slice(b.ini, b.fin), sep };
      });
      this.cola = cuerpo.slice(previo);
      this.pos = null;
    }

    /** Dónde empieza cada bloque en el texto completo */
    posiciones() {
      if (this.pos) return this.pos;
      const pos = [];
      let p = this.antes.length;
      for (const b of this.bloques) { p += b.sep.length; pos.push(p); p += b.src.length; }
      this.pos = pos;
      return pos;
    }

    inicioBloque(i) { const pos = this.posiciones(); return pos[Math.max(0, Math.min(i, pos.length - 1))] || 0; }

    /** El bloque que contiene (o va justo antes de) una posición del texto completo */
    bloqueEn(p) {
      const pos = this.posiciones();
      let lo = 0;
      let hi = pos.length - 1;
      if (hi < 0) return 0;
      while (lo < hi) { const m = (lo + hi + 1) >> 1; if (pos[m] <= p) lo = m; else hi = m - 1; }
      return lo;
    }

    /** El main.tex tal y como quedaría con los cambios (idéntico al original si no hay ninguno) */
    texto() {
      return this.antes + this.bloques.map((b) => b.sep + b.src).join('') + this.cola + this.despues;
    }

    /** Cambia el LaTeX de un bloque; si el cambio crea o une bloques, vuelve a partir el documento */
    cambiar(i, src) {
      const b = this.bloques[i];
      if (!b || b.src === src) return false;
      b.src = src;
      this.pos = null;
      const trozos = partir(src);
      if (trozos.length !== 1 || trozos[0].tipo !== b.tipo || trozos[0].ini !== src.search(/\S/)) this.cargar(this.texto());   // el cambio crea, une o cambia bloques
      else b.nombre = trozos[0].nombre;
      return true;
    }

    deshacerTodo() { this.cargar(this.textoOriginal); }

    /** ¿Ha cambiado este bloque respecto al fichero? (su LaTeX no es el de ningún bloque leído) */
    cambiado(i) { return !this.originales.has(this.bloques[i].src); }

    cambiados() { return this.bloques.reduce((n, b, i) => n + (this.cambiado(i) ? 1 : 0), 0); }

    /** Pinta todos los bloques: b.html (texto limpio), el índice y las notas de color */
    render() {
      const notasInfo = this.opciones.notas || NOTAS;
      const ctx = { base: this.opciones.base || '', notaPie: 0, figura: 0, ecuacion: 0, etiquetas: {}, notas: {}, notasInfo, enTabla: false };
      const cont = [0, 0, 0, 0, 0];
      let anexos = 0;
      let enAnexos = false;
      const indice = [];
      const pila = [{ nivel: 0, hijos: indice }];
      let actual = null;   // nodo del índice bajo el que va el texto
      // 0.58.2: las notas para Claude (%> y %>> … %<<): sus recuadros, delante del bloque o en su sitio, y la raya de las zonas
      const claude = claudeDe(this);
      this.bloques.forEach((b, i) => {
        b.latex = null;
        b.html = '';
        b.contenido = false;
        // el LaTeX que se pinta: el del bloque, con las notas de dentro cambiadas por sus marcas; lo de delante (comentarios y
        // notas) no se pinta: el bloque se lee desde donde empieza lo suyo (antes, desde la primera orden, que podía estar en un
        // comentario de delante)
        const src = claude ? claude.src[i] : b.src;
        const k0 = inicioContenido(src);
        try {
          if (b.tipo === 'titulo') {
            const r = /^\\(section|subsection|subsubsection|paragraph|anexo)(\*?)\s*(\[[^\]]*\])?\s*\{/.exec(src.slice(k0));
            const tipo = r ? r[1] : 'section';
            const estrella = r && r[2] === '*';
            const nivel = NIVEL[tipo];
            const inicioArg = src.indexOf('{', k0);
            const finArg = cierre(src, inicioArg);
            const titulo = enLinea(src.slice(inicioArg + 1, finArg < 0 ? src.length : finArg), ctx);
            let numero = '';
            if (tipo === 'anexo') { enAnexos = true; anexos++; numero = romano(anexos); cont[2] = cont[3] = cont[4] = 0; } else if (!estrella) {
              if (tipo === 'section') { enAnexos = false; cont[1]++; cont[2] = cont[3] = cont[4] = 0; } else if (tipo === 'subsection') { cont[2]++; cont[3] = cont[4] = 0; } else if (tipo === 'subsubsection') { cont[3]++; cont[4] = 0; } else cont[4]++;
              numero = [enAnexos ? romano(anexos) : String(cont[1]), cont[2], cont[3], cont[4]].slice(0, nivel).join('.');
            }
            etiquetas(b.src, numero, ctx);
            const nodo = { i, nivel, numero, anexo: tipo === 'anexo', titulo: textoPlano(titulo) || '(sin título)', hijos: [], propio: false };
            while (pila.length > 1 && pila[pila.length - 1].nivel >= nivel) pila.pop();
            pila[pila.length - 1].hijos.push(nodo);
            pila.push(nodo);
            actual = nodo;
            const etq = tipo === 'anexo' ? `Anexo ${numero}` : numero;
            b.nivel = nivel;
            b.html = `<h${Math.min(6, nivel + 1)} class="ed-h ed-h${nivel}${tipo === 'anexo' ? ' ed-anexo' : ''}">${marca(`\\${tipo}${estrella ? '*' : ''}`)}`
              + `${etq ? `<span class="ed-num">${etq}</span>` : ''}<span class="ed-h-texto">${titulo}</span></h${Math.min(6, nivel + 1)}>`;
            return;
          }
          if (b.tipo === 'parrafo') {
            const html = enLinea(src, ctx);
            b.contenido = textoPlano(html).length > 0 || /<img|ed-formula/.test(html);
            const biblio = /\\hangindent/.test(b.src);
            b.html = b.contenido ? `<p class="ed-p${biblio ? ' ed-biblio' : ''}">${html}</p>` : (html ? `<div class="ed-mk-solo">${html}</div>` : '');
          } else if (b.tipo === 'entorno') {
            b.html = entorno(b.nombre, sinComentarios(src.slice(k0)), ctx);
            b.contenido = true;
          } else if (b.tipo === 'orden') {
            b.html = ordenBloque(b.nombre, src.slice(k0), ctx);
            b.contenido = !/ed-caja-vacia/.test(b.html);
          } else if (b.tipo === 'formula') {
            const s = sinComentarios(src).trim();
            const f = s.startsWith('$$') ? s.slice(2, s.endsWith('$$') ? -2 : undefined) : s.slice(2, s.endsWith('\\]') ? -2 : undefined);
            b.html = `<div class="ed-formula-bloque">${mates(f, true)}</div>`;
            b.contenido = true;
          } else if (b.tipo === 'suelta') {
            if (b.nombre === 'MyBibliography') {
              b.html = `<h2 class="ed-h ed-h1 ed-biblio-titulo">${marca('\\MyBibliography')}<span class="ed-h-texto">Bibliografía y referencias</span></h2>`;
              const nodo = { i, nivel: 1, numero: '', titulo: 'Bibliografía y referencias', hijos: [], propio: true, biblio: true };
              while (pila.length > 1) pila.pop();
              pila[0].hijos.push(nodo);
              pila.push(nodo);
              actual = nodo;
              return;
            }
            b.html = /clearpage|newpage|pagebreak/.test(b.nombre) ? `<div class="ed-salto">${marca(`\\${b.nombre}`)}</div>` : `<div class="ed-mk-solo">${marca(b.src.trim().split('\n')[0])}</div>`;
          } else if (b.tipo === 'comentario') {
            b.html = `<div class="ed-mk-solo"><span class="mk">${esc(b.src.trim().split('\n')[0].slice(0, 120))}</span></div>`;
          }
        } catch (e) {
          b.html = `<div class="ed-errata">No sé enseñar este trozo: se ve tal cual en «LaTeX».</div>`;
          b.contenido = true;
        }
        if (b.contenido && actual) actual.propio = true;
      });
      // las notas para Claude: sus recuadros, en su sitio; la raya de su zona; y, en la leyenda, con las magenta
      this.bloques.forEach((b, i) => {
        b.zona = claude ? claude.zona[i] : 0;
        if (!claude) return;
        b.html = (claude.antes[i] ? `<div class="ed-claude-antes">${claude.antes[i]}</div>` : '') + conClaude(b.html);
      });
      if (claude && claude.total && notasInfo.magenta) ctx.notas.magenta = (ctx.notas.magenta || 0) + claude.total;
      CLAUDE_HTML = [];
      const marcar = (n) => { n.hijos.forEach(marcar); n.vacio = !n.propio && n.hijos.every((h) => h.vacio); };
      indice.forEach(marcar);
      this.indice = indice;
      this.notas = ctx.notas;
      this.totales = { notasPie: ctx.notaPie, figuras: ctx.figura, ecuaciones: ctx.ecuacion };
      // referencias (\ref) y títulos vacíos
      const vacios = new Set();
      const recorrer = (n) => { if (n.vacio && !n.hijos.length) vacios.add(n.i); n.hijos.forEach(recorrer); };
      indice.forEach(recorrer);
      this.bloques.forEach((b, i) => {
        if (b.html.indexOf('ed-ref') >= 0) {
          b.html = b.html.replace(/<span class="ed-ref" data-ref="([^"]*)">[^<]*<\/span>/g, (x, et) => {
            const v = ctx.etiquetas[et.replace(/&quot;/g, '"').replace(/&amp;/g, '&')];
            return v !== undefined ? `<span class="ed-ref">${esc(v)}</span>` : `<span class="ed-ref ed-ref-falta" title="Referencia sin destino: ${et}">??</span>`;
          });
        }
        b.vacio = vacios.has(i);
      });
      return this;
    }

    /** Índice y recuento de notas sin pintar el texto (rápido: sirve mientras se escribe en el modo LaTeX) */
    resumen() {
      const infoNotas = this.opciones.notas || NOTAS;
      const ctx = { base: '', notaPie: 0, figura: 0, ecuacion: 0, etiquetas: {}, notas: {}, notasInfo: infoNotas, enTabla: false };
      const notas = {};
      let notasPie = 0;
      const cont = [0, 0, 0, 0, 0];
      let anexos = 0;
      let enAnexos = false;
      const indice = [];
      const pila = [{ nivel: 0, hijos: indice }];
      let actual = null;
      this.bloques.forEach((b, i) => {
        const limpio = sinComentarios(b.src);
        limpio.replace(/\\textcolor\s*\{\s*([A-Za-z]+)\s*\}/g, (x, c) => { if (infoNotas[c]) notas[c] = (notas[c] || 0) + 1; return x; });
        notasPie += (limpio.match(/\\footnote(?![A-Za-z])/g) || []).length;
        if (b.tipo === 'titulo') {
          const k = inicioContenido(b.src);   // 0.58.2: no una orden de un comentario de delante (una nota para Claude)
          const r = /^\\(section|subsection|subsubsection|paragraph|anexo)(\*?)/.exec(b.src.slice(k));
          const tipo = r ? r[1] : 'section';
          const nivel = NIVEL[tipo];
          const a = b.src.indexOf('{', k);
          const c = cierre(b.src, a);
          let numero = '';
          if (tipo === 'anexo') { enAnexos = true; anexos++; numero = romano(anexos); cont[2] = cont[3] = cont[4] = 0; } else if (!(r && r[2] === '*')) {
            if (tipo === 'section') { enAnexos = false; cont[1]++; cont[2] = cont[3] = cont[4] = 0; } else if (tipo === 'subsection') { cont[2]++; cont[3] = cont[4] = 0; } else if (tipo === 'subsubsection') { cont[3]++; cont[4] = 0; } else cont[4]++;
            numero = [enAnexos ? romano(anexos) : String(cont[1]), cont[2], cont[3], cont[4]].slice(0, nivel).join('.');
          }
          const nodo = { i, nivel, numero, anexo: tipo === 'anexo', titulo: textoPlano(enLinea(b.src.slice(a + 1, c < 0 ? b.src.length : c), ctx)) || '(sin título)', hijos: [], propio: false };
          while (pila.length > 1 && pila[pila.length - 1].nivel >= nivel) pila.pop();
          pila[pila.length - 1].hijos.push(nodo);
          pila.push(nodo);
          actual = nodo;
          return;
        }
        if (b.tipo === 'suelta' && b.nombre === 'MyBibliography') {
          const nodo = { i, nivel: 1, numero: '', titulo: 'Bibliografía y referencias', hijos: [], propio: true, biblio: true };
          while (pila.length > 1) pila.pop();
          pila[0].hijos.push(nodo);
          pila.push(nodo);
          actual = nodo;
          return;
        }
        const conTexto = b.tipo === 'parrafo'
          ? limpio.replace(/\\(label|vspace|hspace|noindent|medskip|bigskip|smallskip|par|clearpage|newpage)\b\*?(\[[^\]]*\])?(\{[^{}]*\})*/g, '').trim().length > 0
          : b.tipo === 'entorno' || b.tipo === 'formula' || (b.tipo === 'orden' && !/^\\(puntosclave|modificaciones)\s*\{\s*\}$/.test(limpio.trim()));
        if (conTexto && actual) actual.propio = true;
      });
      // 0.58.2: las notas para Claude (%> y %>> … %<<) cuentan con las magenta
      if (NC && infoNotas.magenta) {
        const cuerpo = this.bloques.map((b) => b.sep + b.src).join('');
        const n = cuerpo.indexOf('%>') < 0 ? 0 : NC.buscar(cuerpo).filter((x) => x.tipo !== 'suelto').length;
        if (n) notas.magenta = (notas.magenta || 0) + n;
      }
      const marcar = (n) => { n.hijos.forEach(marcar); n.vacio = !n.propio && n.hijos.every((h) => h.vacio); };
      indice.forEach(marcar);
      this.indice = indice;
      this.notas = notas;
      this.totales = { ...(this.totales || {}), notasPie };
      return this;
    }

    /** El LaTeX de un bloque, con colores y las notas al pie recogidas */
    latex(i) {
      const b = this.bloques[i];
      if (b.latex == null) b.latex = resaltar(b.src.replace(/\s+$/, ''), true);
      return b.latex;
    }
  }

  return { Documento, resaltar, partir, sinComentarios, cierre, cierreCorchete, mates, imagen, NOTAS, esc, cargarNotasClaude, notasClaude, TITULO_CLAUDE };
})();
