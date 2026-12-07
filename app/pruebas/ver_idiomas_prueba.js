// Pruebas de lo de Idiomas que se añadió de prueba el 7/12/2026 (main/APP.md §14, «Lo que se ve de prueba desde el 7/12/2026»):
//   - Perfiles (Ajustes › Idiomas): crear uno (y no repetir nombre), quitarlo, eliminar el de la carpeta con su pregunta y deshacerlo;
//     sin ningún perfil, el formulario en Ajustes y «Crear un perfil de prueba» en Idiomas.
//   - Clases: «+ Nueva clase» (tema, profesor, fecha), grabar con el Mac (reloj y nivel simulados), transcribir (trabajos.js: avance en
//     la clase y en el menú, aviso al terminar), subir un audio (que se escucha), quitar un audio, añadir un fichero (que se ve),
//     identificar voces en una clase de la carpeta (tras «Editar») y eliminar la clase con su pregunta.
//   - Oral: el grabador (Empezar a grabar, Terminar, Corregir → transcribiendo → corregida) y «Mis grabaciones».
//   - Examen: grabar la lectura, «Corregir» en el informe y el resumen fuera de tema con nota 0 (controles objetivos de verdad).
//   - Escritura y biblioteca: «Corregir» con sus pasos (LanguageTool, el modelo local) y lo que dice al terminar.
// Uso: node main/app/pruebas/ver_idiomas_prueba.js <carpeta TCEE> <carpeta de salida>
// El audio que se sube es el WAV de los cantes de la carpeta de prueba (<TCEE>/.cantes-audio o TCEE_AUDIO).
'use strict';
const path = require('path');
const fs = require('fs');
const { crear } = require('./servidor');

const errores = [], fallos = [];
(async () => {
  const [raiz, salida = '/tmp/app-idiomas-prueba'] = process.argv.slice(2);
  if (!raiz) { console.error('Uso: node ver_idiomas_prueba.js <carpeta TCEE> <carpeta de salida>'); process.exit(1); }
  fs.mkdirSync(salida, { recursive: true });
  const carpetaAudio = path.resolve(process.env.TCEE_AUDIO || path.join(raiz, '.cantes-audio'));
  const wav = fs.readdirSync(carpetaAudio).filter((x) => x.endsWith('.wav')).map((x) => path.join(carpetaAudio, x))[0];
  const txt = path.join(salida, 'apuntes.txt');
  fs.writeFileSync(txt, 'Le subjonctif après « il faut que » : il faut que tu viennes.\n');
  const pw = require('playwright');
  let navegador, motor = 'webkit';
  try { navegador = await pw.webkit.launch(); } catch { motor = 'chromium'; navegador = await pw.chromium.launch({ args: ['--autoplay-policy=no-user-gesture-required'] }); }
  const servidor = crear(raiz).listen(0);
  const base = `http://localhost:${servidor.address().port}/app/index.html`;
  const comprobar = (cond, texto) => { if (!cond) fallos.push(texto); else console.log(`  ✓ ${texto.split(':')[0]}`); };

  for (const esquema of ['light', 'dark']) {
    const ctx = await navegador.newContext({ viewport: { width: 1440, height: 900 }, colorScheme: esquema, deviceScaleFactor: 2, reducedMotion: 'reduce' });
    await ctx.addInitScript(() => { window.TCEE_PRUEBA_RAPIDEZ = 4; try { localStorage.setItem('tcee.menuOculto', 'false'); } catch { /* */ } });
    const p = await ctx.newPage();
    p.on('console', (m) => { if (m.type() === 'error') errores.push(`${esquema}: ${m.text()}`); });
    p.on('pageerror', (e) => errores.push(`${esquema}: ${e.message} ${String(e.stack || '').split('\n').slice(1, 4).map((x) => x.trim()).join(' ← ')}`));
    p.on('response', (r) => { if (r.status() >= 400) errores.push(`${esquema}: ${r.status()} ${r.url()}`); });
    const foto = (nombre) => p.screenshot({ path: path.join(salida, `${nombre}${esquema === 'dark' ? '-oscuro' : ''}.png`) });
    const ir = async (hash, sel) => { await p.goto(`${base}${hash}`); await p.waitForSelector(sel, { timeout: 60000 }); };
    const texto = (sel) => p.evaluate((s) => [...document.querySelectorAll(s)].map((x) => x.textContent.replace(/\s+/g, ' ').trim()).join(' | '), sel);

    // ---------------------------------------------------------------- clases
    await ir('#idiomas?l=fr&vista=clases', '.idi-k-lista .idi-ctexto, .idi-k-lista .vacio');
    await p.click('[data-a="claseNueva"]');
    await p.waitForSelector('.idi-dlg [data-k="titulo"]');
    await p.fill('.idi-dlg [data-k="titulo"]', 'Le subjonctif');
    await p.fill('.idi-dlg [data-k="profesor"]', 'Claire');
    if (esquema === 'light') await foto('idiomas-clase-nueva');
    await p.click('.idi-dlg [data-dlg="crear"]');
    await p.waitForSelector('.idi-k-gestion [data-a="claseGrabar"]');
    const nueva = await p.evaluate(() => ({ titulo: document.querySelector('.idi-barra h2').textContent, hash: location.hash, prueba: !!document.querySelector('.idi-prueba') }));
    comprobar(/Le subjonctif/.test(nueva.titulo) && /clase=.*fr-le-subjonctif/.test(nueva.hash) && nueva.prueba, `nueva clase de prueba, abierta: ${JSON.stringify(nueva)}`);
    // grabar con el Mac (vista previa)
    await p.click('[data-a="claseGrabar"]');
    await p.waitForSelector('.idi-k-grab-reloj');
    await p.waitForTimeout(1300);
    const grabando = await p.evaluate(() => ({ reloj: document.querySelector('.idi-k-grab-reloj').textContent, nivel: document.querySelector('.idi-k-gestion .idi-grab-nivel i').style.width }));
    comprobar(/^0:0[1-9]$|^00:0[1-9]$/.test(grabando.reloj) && parseFloat(grabando.nivel) > 0, `grabando: reloj y nivel simulado: ${JSON.stringify(grabando)}`);
    await foto('idiomas-clase-grabando');
    await p.click('[data-a="claseParar"]');
    await p.waitForSelector('.idi-k-aud [data-k-transcribir]');
    const grabado = await texto('.idi-k-aud-cab');
    comprobar(/Grabación de prueba|Test recording|Enregistrement d’essai/.test(grabado), `al terminar, el audio de prueba: ${grabado}`);
    // transcribir: avance en la clase y en el menú; aviso al terminar
    await p.click('.idi-k-aud [data-k-transcribir]');
    await p.waitForSelector('.idi-k-gestion [data-trabajo-pct]');
    await p.waitForTimeout(500);
    const tx = await p.evaluate(() => ({ pct: document.querySelector('.idi-k-gestion [data-trabajo-pct]').textContent, chip: document.querySelector('.tr-chip:not([hidden])') ? document.querySelector('.tr-chip').textContent.replace(/\s+/g, ' ').trim() : '' }));
    comprobar(/\d+ %/.test(tx.pct) && /Transcribiendo\s*Le subjonctif · \d+ %/.test(tx.chip), `transcribiendo la clase: avance en la clase y en el menú: ${JSON.stringify(tx)}`);
    await foto('idiomas-clase-transcribiendo');
    await p.waitForFunction(() => [...document.querySelectorAll('.tr-aviso')].some((a) => /Transcripción terminada \(de prueba\): clase «Le subjonctif»/.test(a.textContent)), null, { timeout: 30000 });
    const avisoFin = await texto('.tr-aviso');
    comprobar(!/Ver/.test(avisoFin.split('|').pop()), `al terminar, aviso sin «Ver» (la clase está a la vista): ${avisoFin}`);
    // subir un audio (se escucha) y quitar el de prueba sin sonido
    const [elegir] = await Promise.all([p.waitForEvent('filechooser'), p.click('[data-a="claseSubir"]')]);
    await elegir.setFiles(wav);
    await p.waitForFunction(() => document.querySelectorAll('.idi-k-aud').length === 2, null, { timeout: 15000 });
    const subido = await texto('.idi-k-aud-cab');
    comprobar(/01:30|1:30/.test(subido), `audio subido con su duración: ${subido}`);
    await p.locator('.idi-k-aud [data-k-quitar-aud]').first().click();
    await p.waitForFunction(() => document.querySelectorAll('.idi-k-aud').length === 1);
    await p.waitForSelector('.idi-k-audio .cante-play');
    await p.click('.idi-k-audio .cante-play');
    await p.waitForTimeout(1200);
    const suena = await p.evaluate(() => document.querySelector('.idi-k-audio .cante-ahora').textContent);
    await p.click('.idi-k-audio .cante-play');
    comprobar(suena !== '0:00' && suena !== '00:00', `el audio subido se escucha: ${suena}`);
    // añadir un fichero (se ve)
    const [elegir2] = await Promise.all([p.waitForEvent('filechooser'), p.click('[data-a="claseAdjuntar"]')]);
    await elegir2.setFiles(txt);
    await p.waitForSelector('.idi-k-adj [data-adj]');
    await p.click('.idi-k-adj [data-adj]');
    await p.waitForSelector('.idi-k-pre');
    comprobar(/subjonctif/.test(await texto('.idi-k-pre')), 'el fichero añadido se ve');
    await foto('idiomas-clase-prueba');
    // eliminar la clase (con su pregunta)
    await p.click('[data-a="claseEliminar"]');
    await p.waitForSelector('.idi-dlg [data-dlg="si"]');
    await p.click('.idi-dlg [data-dlg="si"]');
    await p.waitForSelector('.idi-k-lista .idi-ctexto, .idi-k-lista .vacio');
    comprobar(!/Le subjonctif/.test(await texto('.idi-k-lista')), 'la clase de prueba eliminada ya no está en la lista');

    // una clase de la carpeta: «Editar» (de prueba) e identificar voces
    if (esquema === 'light') {
      const perfilDir = fs.readdirSync(raiz).find((d) => /^idiomas-/.test(d) && fs.existsSync(path.join(raiz, d, 'clases')));
      const conAudio = fs.readdirSync(path.join(raiz, perfilDir, 'clases')).find((d) => d.includes('_fr-') && fs.existsSync(path.join(raiz, perfilDir, 'clases', d, 'audio-1.mp3')));
      await p.click(conAudio ? `.idi-k-lista a[href*="${conAudio}"]` : '.idi-k-lista .idi-ctexto');
      await p.waitForSelector('[data-a="claseEditar"]');
      await p.click('[data-a="claseEditar"]');
      await p.waitForSelector('.idi-k-aud [data-k-voces]');
      await p.selectOption('.idi-k-aud [data-k-nvoces]', '2');
      await p.click('.idi-k-aud [data-k-voces]');
      await p.waitForSelector('.idi-k-gestion [data-trabajo-barra]');
      const voces = await p.evaluate(() => document.querySelector('.tr-chip').textContent.replace(/\s+/g, ' ').trim());
      comprobar(/Identificando voces/.test(voces), `identificar voces en una clase de la carpeta: ${voces}`);
      await foto('idiomas-clase-voces');
      await p.waitForFunction(() => document.querySelector('.tr-chip').hidden, null, { timeout: 30000 });
      // eliminar una clase de la carpeta: sale de la lista (la carpeta no se toca) y «Deshacer» la devuelve
      const id = await p.evaluate(() => new URLSearchParams(location.hash.split('?')[1]).get('clase'));
      await p.click('[data-a="claseEliminar"]');
      await p.waitForSelector('.idi-dlg [data-dlg="si"]');
      const pregunta = await texto('.idi-dlg');
      await p.click('.idi-dlg [data-dlg="si"]');
      await p.waitForSelector('.idi-k-lista .idi-ctexto, .idi-k-lista .vacio');
      const fuera = await p.evaluate((x) => !document.querySelector(`.idi-k-lista a[href*="${x}"]`), id);
      await p.click('[data-a="deshacerPrueba"]');
      await p.waitForFunction((x) => !!document.querySelector(`.idi-k-lista a[href*="${x}"]`), id, { timeout: 15000 });
      comprobar(/Papelera|Bin|Corbeille/.test(pregunta) && /tu carpeta no se toca|your folder is not touched|votre dossier n’est pas modifié/.test(pregunta) && fuera,
        `eliminar una clase de la carpeta (de prueba) y deshacerlo: ${pregunta}`);
    }

    // ---------------------------------------------------------------- oral: el grabador
    if (esquema === 'light') {
      await ir('#idiomas?vista=oral', '[data-om="tribunal"]');
      await p.click('[data-om="tribunal"]');
      await p.waitForSelector('.idi-grabador [data-x="grabEmpezar"]');
      await p.click('[data-x="grabEmpezar"]');
      await p.waitForSelector('.idi-gr-reloj');
      await p.waitForTimeout(1200);
      await foto('idiomas-oral-grabando');
      await p.click('[data-x="grabParar"]');
      await p.waitForSelector('[data-x="grabCorregir"]');
      const grab = await p.evaluate(() => ({ escuchar: !!document.querySelector('.idi-grabador button[disabled]:not([data-x])'), otra: !!document.querySelector('[data-x="grabOtra"]') }));
      comprobar(grab.escuchar && grab.otra, `grabado: Corregir, Escucharla (sin sonido) y Grabar otra vez: ${JSON.stringify(grab)}`);
      await p.click('[data-x="grabCorregir"]');
      await p.waitForSelector('.idi-grabador [data-trabajo-pct]');
      await foto('idiomas-oral-transcribiendo');
      await p.waitForSelector('.idi-grabador [data-x="grabOtra"]', { timeout: 30000 });
      comprobar(!!(await p.$('.idi-grabador[data-fase="hecho"]')), `al terminar, corregida (de prueba): ${await texto('.idi-grabador h3')}`);
      await p.keyboard.press('Escape');   // vuelve al inicio del oral
      await p.waitForSelector('.idi-hist li.prueba');
      comprobar(!!(await p.$('.idi-hist li.prueba[data-estado="corregida"]')), `la grabación de prueba sale en «Mis grabaciones»: ${await texto('.idi-hist li.prueba')}`);
    }

    // ---------------------------------------------------------------- examen: grabar la lectura, «Corregir» y el resumen fuera de tema
    if (esquema === 'light') {
      await ir('#idiomas?vista=examen', '[data-x="empezarExamen"]');
      await p.check('[data-cortos]');
      await p.click('[data-x="empezarExamen"]');
      await p.waitForSelector('.idi-ex-notas');
      await p.click('[data-x="siguientePaso"]');
      await p.waitForSelector('.idi-ex-res');
      await p.fill('.idi-ex-res', Array.from({ length: 40 }, (_, i) => `palabra${i}`).join(' '));
      await p.click('[data-x="entregarResumen"]');
      await p.waitForSelector('.idi-ex-n2');
      await p.click('[data-x="siguientePaso"]');
      await p.waitForSelector('.idi-grabador [data-x="grabEmpezar"]');
      await p.click('[data-x="grabEmpezar"]');
      await p.waitForTimeout(800);
      await p.click('[data-x="pasoOral"]');   // pasar de paso grabando: la grabación se termina y queda
      for (let i = 0; i < 2; i++) { await p.waitForSelector('[data-x="pasoOral"]'); await p.click('[data-x="pasoOral"]'); }
      for (let i = 0; i < 6; i++) {
        const s = await p.waitForSelector('[data-x="saltarEx"], .idi-escrito [data-crit]');
        if (await s.getAttribute('data-x')) await s.click(); else break;
      }
      await p.waitForSelector('.idi-ex-grabs-caja [data-x="corregirExamen"]');
      const inf = await p.evaluate(() => ({ grabs: document.querySelector('.idi-ex-grabs-caja').textContent.replace(/\s+/g, ' '), nota: (document.querySelector('.idi-escrito .idi-nota-grande') || {}).textContent || '',
        avisos: [...document.querySelectorAll('.idi-escrito .idi-aviso')].map((x) => x.textContent) }));
      comprobar(/1 (grabación|recording|enregistrement)/.test(inf.grabs) && /^0/.test(inf.nota) && inf.avisos.some((a) => /nota 0|mark 0|note 0/i.test(a)),
        `informe: la grabación de la lectura y el resumen fuera de tema con nota 0: ${JSON.stringify(inf)}`);
      await p.click('[data-x="corregirExamen"]');
      await p.waitForSelector('.idi-ex-grabs [data-trabajo-pct]');
      await foto('idiomas-examen-corregir');
      await p.waitForSelector('.idi-ex-grabs li[data-estado="corregida"]', { timeout: 30000 });
      comprobar(!(await p.$('[data-x="corregirExamen"]')), `la grabación del examen, corregida (de prueba): ${await texto('.idi-ex-grabs')}`);
      await p.click('[data-x="terminarExamen"]');
      await p.waitForSelector('.idi-cartas');
    }

    // ---------------------------------------------------------------- escritura y biblioteca: «Corregir» con sus pasos
    if (esquema === 'light') {
      await ir('#idiomas?vista=escritura', '.idi-esc [data-tarea]');
      await p.click('.idi-esc [data-tarea]');
      await p.waitForSelector('.idi-w');
      await p.fill('.idi-w', Array.from({ length: 30 }, (_, i) => `word${i}`).join(' '));
      await p.click('[data-x="corregirEscrito"]');
      await p.waitForSelector('.idi-w-corr .idi-progreso');
      const paso = await texto('.idi-w-corr');
      await foto('idiomas-escrito-corrigiendo');
      await p.waitForSelector('.idi-escrito [data-crit]', { timeout: 15000 });
      const av = await texto('.idi-escrito .idi-aviso');
      comprobar(/LanguageTool/.test(paso) && /LanguageTool sigue en VS Code|LanguageTool is still in VS Code|LanguageTool reste dans VS Code/.test(av), `escrito: pasos de la corrección y lo que dice al terminar: ${paso} → ${av}`);
      // biblioteca: un resumen
      await ir('#idiomas?vista=biblioteca&modo=lectura', '.idi-ctexto[data-texto], [data-texto]');
      await p.click('[data-texto]');
      await p.waitForSelector('.idi-dlg [data-dlg="empezar"]');
      await p.click('.idi-dlg [data-dlg="empezar"]');
      for (let i = 0; i < 4 && !(await p.$('.idi-resumen')); i++) {
        await p.waitForSelector('[data-a="siguienteEtapa"]', { timeout: 15000 });
        await p.click('[data-a="siguienteEtapa"]');
        await p.waitForTimeout(200);
      }
      await p.waitForSelector('.idi-resumen');
      await p.fill('.idi-resumen', Array.from({ length: 30 }, (_, i) => `blabla${i}`).join(' '));
      await p.click('[data-a="corregirResumen"]');
      await p.waitForSelector('.idi-tx-corr .idi-progreso');
      await p.waitForSelector('.idi-tx-corr .idi-nota-grande', { timeout: 15000 });
      const res = await texto('.idi-tx-corr');
      await foto('idiomas-resumen-corregido');
      comprobar(/0\/10/.test(res.replace(/\s/g, '')) && /Valorarlo|Assess|évaluer/.test(res), `resumen fuera de tema: 0/10 y el enlace para valorarlo: ${res}`);
      await p.click('.idi-tx-corr a.idi-boton');
      await p.waitForSelector('.idi-escrito [data-crit]');
    }

    // ---------------------------------------------------------------- perfiles (Ajustes › Idiomas)
    await ir('#idiomas', '.idi-cartas');
    await p.evaluate(() => window.App.abrirAjustes('idiomas'));
    await p.waitForSelector('[data-aj-perfil="nuevo"]');
    await p.click('[data-aj-perfil="nuevo"]');
    await p.waitForSelector('[data-np="nombre"]');
    await p.fill('[data-np="nombre"]', 'Ana');
    await p.selectOption('[data-np-nivel="fr"]', 'A2');
    await p.click('.idi-aj-np-reglas [data-nueva-regla]');
    if (esquema === 'light') await foto('idiomas-perfil-nuevo');
    await p.click('[data-aj-perfil="crear"]');
    await p.waitForSelector('.idi-aj-hecho [data-aj-perfil="deshacer"]', { timeout: 15000 })
      .catch(async (e) => { await foto('fallo-perfil'); console.log('AJUSTES:', await p.evaluate(() => (document.querySelector('.aj-ventana, .ajustes, body') || document.body).innerText.slice(0, 900))); throw e; });
    const creado = await p.evaluate(() => ({ aviso: document.querySelector('.idi-aj-hecho').textContent, opciones: [...document.querySelectorAll('[data-perfil] option')].map((o) => o.textContent), nombre: document.querySelector('.idi-en-ajustes .idi-caja b').textContent }));
    comprobar(/Ana/.test(creado.aviso) && creado.opciones.some((o) => /Ana \(de prueba\)/.test(o)) && creado.nombre === 'Ana', `perfil de prueba creado y elegido: ${JSON.stringify(creado)}`);
    // el mismo nombre otra vez: no
    await p.click('[data-aj-perfil="nuevo"]');
    await p.fill('[data-np="nombre"]', 'Ana');
    await p.click('[data-aj-perfil="crear"]');
    await p.waitForSelector('.idi-aj-nuevo .aj-aviso');
    comprobar(/Ya existe/.test(await texto('.idi-aj-nuevo .aj-aviso')), 'no se repite el nombre de un perfil');
    await p.click('[data-aj-perfil="cancelar"]');
    // Idiomas, con el perfil de prueba
    await p.keyboard.press('Escape');
    await p.waitForSelector('.idi .idi-prueba [data-a="perfilAjustes"]');   // Idiomas, ya repintada con el perfil nuevo
    const banda = await texto('.idi .idi-prueba');
    comprobar(/(Perfil de prueba|Test profile|Profil d’essai) «\s?Ana\s?»/.test(banda), `Idiomas dice que el perfil es de prueba: ${banda}`);
    if (esquema === 'light') await foto('idiomas-perfil-prueba');
    // quitarlo y eliminar el de la carpeta: sin perfiles, el formulario; «Deshacer» lo devuelve
    await p.evaluate(() => window.App.abrirAjustes('idiomas'));
    await p.waitForSelector('[data-aj-perfil="eliminar"]');
    await p.click('[data-aj-perfil="eliminar"]');
    await p.click('[data-aj-perfil="eliminarSi"]');
    await p.waitForSelector('.idi-aj-hecho');
    comprobar(/quitado/.test(await texto('.idi-aj-hecho')), 'el perfil de prueba, quitado');
    await p.click('[data-aj-perfil="eliminar"]');
    const pregunta = await texto('.idi-aj-borrar');
    await p.click('[data-aj-perfil="eliminarSi"]');
    await p.waitForSelector('.idi-aj-hecho [data-aj-perfil="deshacer"]');
    const sinPerfil = await p.evaluate(() => ({ formulario: !!document.querySelector('[data-np="nombre"]'), titulo: (document.querySelector('.idi-en-ajustes h3') || {}).textContent }));
    comprobar(/Papelera/.test(pregunta) && /tu carpeta no se toca/.test(pregunta) && sinPerfil.formulario && /Aún no tienes perfil/.test(sinPerfil.titulo || ''),
      `eliminar el perfil de la carpeta (de prueba): sin perfiles, el formulario: ${JSON.stringify({ pregunta, ...sinPerfil })}`);
    if (esquema === 'light') await foto('idiomas-sin-perfil');
    await p.keyboard.press('Escape');
    await p.waitForSelector('.idi [data-a="perfilNuevo"]');
    comprobar(true, 'sin perfil, Idiomas ofrece «Crear un perfil de prueba»');
    await p.evaluate(() => window.App.abrirAjustes('idiomas'));
    await p.waitForSelector('[data-aj-perfil="deshacer"]');
    await p.click('[data-aj-perfil="deshacer"]');
    await p.waitForSelector('[data-aj-perfil="eliminar"]');
    comprobar(!/Ana/.test(await texto('.idi-en-ajustes .idi-caja b')), 'deshacer devuelve el perfil de la carpeta');
    await p.keyboard.press('Escape');

    await ctx.close();
  }
  await navegador.close();
  servidor.close();
  if (errores.length) console.log(`Errores en la consola:\n  ${[...new Set(errores)].join('\n  ')}`);
  if (fallos.length) console.log(`Comprobaciones que fallan:\n  ${fallos.join('\n  ')}`);
  console.log(`Motor: ${motor}. Capturas en ${salida}`);
  process.exit(errores.length || fallos.length ? 1 : 0);
})().catch((e) => {
  console.error(e);
  if (fallos.length) console.log(`Comprobaciones que fallan:\n  ${fallos.join('\n  ')}`);
  if (errores.length) console.log(`Errores en la consola:\n  ${[...new Set(errores)].join('\n  ')}`);
  process.exit(1);
});
