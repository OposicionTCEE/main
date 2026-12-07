// Módulos del panel de VS Code usados tal cual en la app (main/APP.md §2): los de main/extension/ que son lógica pura en CommonJS
// (calendario.js, progreso.js, inferencia.js, parser.js…), sin dependencias de VS Code. Se leen de la carpeta TCEE, así que una
// regla cambiada en el panel cambia también aquí. Admiten require('./otro'); lo demás (fs, path, vscode) no existe en la app, salvo
// que quien lo carga lo dé en «externos» (Idiomas da a idiomasPanel.js un fs de solo lectura en memoria: APP.md §14).
'use strict';
window.Modulos = (() => {
  const cache = new Map();   // ruta → promesa de sus exports

  /** ruta relativa a la carpeta TCEE, p. ej. 'main/extension/calendario.js'; externos: {fs, path…} para sus require (solo el módulo pedido) */
  function cargar(ruta, externos) {
    if (!cache.has(ruta)) {
      cache.set(ruta, (async () => {
        const codigo = await window.Datos.texto(ruta);
        if (codigo == null) throw new Error(`No encuentro ${ruta} en la carpeta TCEE.`);
        const base = ruta.slice(0, ruta.lastIndexOf('/') + 1);
        const deps = {};
        for (const m of codigo.matchAll(/require\(\s*'(\.\/[^']+)'\s*\)/g)) {
          const r = base + m[1].slice(2) + (/\.c?js$/.test(m[1]) ? '' : '.js');   // también ./lib/x.cjs y ./media/x.js
          deps[m[1]] = await cargar(r);
        }
        const module = { exports: {} };
        const requerir = (n) => {
          if (n in deps) return deps[n];
          if (externos && Object.prototype.hasOwnProperty.call(externos, n)) return externos[n];
          throw new Error(`${ruta} pide «${n}», que no existe en la app.`);
        };
        // eslint-disable-next-line no-new-func
        new Function('module', 'exports', 'require', `${codigo}\n//# sourceURL=tcee:///${ruta}`)(module, module.exports, requerir);
        return module.exports;
      })());
    }
    return cache.get(ruta);
  }

  return { cargar };
})();
