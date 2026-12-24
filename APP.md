# App TCEE

App propia que sustituirá a VS Code y al panel TCEE. **Fase visual** (desde el 6/12/2026): se construye pantalla a pantalla para
ver qué forma debe tener; **solo lee** la carpeta TCEE y no cambia nada en ella. Lo único que escribe: desde la 0.2 y si el usuario
lo enlaza, su propio calendario «TCEE» de iCloud (§13); desde la 0.4, *Sincronizar* con GitHub, solo cuando el usuario lo pulsa
(el mismo script que VS Code: §15); desde la 0.5, la sesión de GitHub en el llavero del Mac, si el usuario vincula su cuenta (§15). El usuario sigue trabajando en VS Code hasta que la app haga lo necesario.

## 1. Por qué y con qué

Objetivos del usuario (6/12/2026):
- mucha más sencillez visual que VS Code, sin tener que ir apagando cosas;
- operaciones nativas: lo que hoy son reglas de conducta para los agentes, hecho con código;
- menos CPU y memoria;
- más adelante: aprendizaje sobre el historial de cambios, consultas automáticas y entornos agénticos a medida;
- escribir los temas dentro de la app es imprescindible; el iPad, más adelante;
- sin gastar más que la suscripción Pro de Claude: la app no usa la API de pago.

Arquitectura del prototipo 0.1:
- **Envoltura nativa de macOS en Swift** (`app/mac/TCEE.swift`: AppKit + WKWebView): ventana, menús y el esquema `tcee://`.
  Usa el WebKit del sistema (el de Safari): no lleva un navegador dentro.
- **Pantallas web sin compilación** (`app/ui/`: HTML, CSS y JavaScript): la app las lee de la carpeta cada vez que se abre, así que
  un cambio visual no obliga a reinstalar.
- **Base: Swift, por ahora** (decisión provisional del usuario, 6/12/2026). En el planteamiento había marcado **Electron** (la base
  de VS Code) antes de que apareciera la opción Swift; Electron queda como alternativa. Electron reaprovecha tal cual más código del panel (el que usa Node: ficheros,
  procesos), pero lleva dentro un Chromium entero (más memoria y unos 100 MB de descarga). Las pantallas de `app/ui/` sirven igual
  en las dos bases: cambiar de base solo cambia la envoltura. Otras opciones vistas: Tauri (pide Rust y su cadena de compilación en el
  Mac) y SwiftUI puro (cada cambio visual obliga a recompilar).
- Reglas de trabajo convertidas en código: aplazadas por decisión del usuario (6/12/2026: primero lo visual).

## 2. Piezas

| Fichero | Qué hace |
|---|---|
| `app/mac/TCEE.swift` | Envoltura: ventana (recuerda tamaño y posición), menús en castellano (⌘R recarga; *Visualización › Mostrar u ocultar el menú lateral* ⌥S, desde la 0.3; *TCEE › Ajustes…* ⌘,, desde la 0.4; desde la 0.7, la página le cambia el atajo a esas tres: op `menuAtajos`, §19), esquema `tcee://` (también los audios del cante, §3), enlaces http(s) al navegador, el panel de abrir de macOS para los `<input type="file">` de la página (desde la 0.3: *Adjuntar audio* del Cante) y el puente con la página (`Puente`, `CalendarioMac`: el Calendario del Mac, §13; `GitMac`: git, §15; `CuentaGitHub`: la cuenta de GitHub, desde la 0.5, §15; `OndaAudio`: la forma de onda de un audio del cante, desde la 0.6, §12). |
| `app/mac/Info.plist` | Plantilla: el instalador pone la versión (`app/mac/VERSION`) y la carpeta TCEE (clave `TCEERaiz`). Lleva los textos del permiso del Calendario (`NSCalendarsUsageDescription`, `NSCalendarsFullAccessUsageDescription`). |
| `app/mac/icono.svg`, `app/mac/TCEE.iconset/` | Icono (libros en un estante con los colores de los bloques) y sus tamaños. |
| `app/ui/index.html`, `app/ui/css/app.css` | Esqueleto: menú de secciones (plegable) y zona principal; estilo; carrusel de ⌃Tab (§6). |
| `app/ui/js/datos.js` | Lectura a través del esquema: `Datos.texto`, `json`, `lista` y `temario`. |
| `app/ui/js/latex.js` | Título del tema a partir del `\title` (misma lógica que `extension/parser.js`). |
| `app/ui/js/temas.js` | Pantalla Temas. |
| `app/ui/js/latexhtml.js` | Lector del LaTeX de un tema para el editor: bloques, HTML limpio, índice, notas, LaTeX con colores, dónde empieza cada bloque en el fichero y resumen rápido (§8). |
| `app/ui/js/latexcm.js` | Modo *LaTeX* del editor sobre CodeMirror: el fichero entero editable, con las notas al pie en el margen (§8). |
| `app/ui/lib/codemirror/` | CodeMirror 6 en un solo fichero (`codemirror.js`, deja lo que usa la app en `window.CM`), la receta para fabricarlo (`entrada.js`) y sus licencias (§8). |
| `app/ui/js/editor.js`, `app/ui/css/editor.css` | Pantalla del editor: pestañas, *Limpio* y *LaTeX* (§8). |
| `app/ui/js/guardado.js` | Guardado del Editor (0.56, §8, «Guardado»): la fusión a tres bandas por palabras y la máquina que guarda un tema sin pisar nada; también para Node (`prueba_guardado.js`). |
| `app/ui/js/barra.js` | Barra de pestañas del editor, a la derecha: nota nueva por pasos (⌘⇧N) y buscador de temas (⌘P) (§8). |
| `app/ui/js/nativo.js` | El lado de la página del puente con la envoltura: `Nativo.pedir(op, datos)` y `Nativo.respuesta` (§13). |
| `app/ui/js/modulos.js` | Carga tal cual los módulos de lógica pura del panel (`main/extension/calendario.js`, `progreso.js`, `inferencia.js`, `parser.js`…): admiten `require('./otro')` y, si quien los carga se los da, `fs` y `path` (Idiomas da a `idiomasPanel.js` un `fs` de solo lectura en memoria, §14). |
| `app/ui/js/calendario.js`, `app/ui/css/calendario.css` | Pantalla Calendario: verlo y su enlace con iCloud (§11 y §13). |
| `app/ui/js/cante.js`, `app/ui/css/cante.css` | Pantalla Cante: ver y escuchar los cantes, con la forma de onda (0.6), y, de prueba (sin guardar), el resto del gadget del panel (§12). |
| `app/ui/js/trabajos.js`, `app/ui/css/trabajos.css` | Trabajos en marcha (transcribir, identificar voces): reglas del panel, avance en el menú lateral (y en el botón del menú oculto) y aviso al terminar; de prueba, con el avance simulado (§12). |
| `app/ui/js/test.js`, `app/ui/css/test.css` | Pantalla Test: el banco de preguntas, pruebas de los cuatro tipos con su corrección, tu progreso y la revisión; de prueba, sin guardar lo respondido (§18). |
| `app/ui/js/idiomas.js`, `app/ui/css/idiomas.css` | Pantalla Idiomas: la academia de idiomas del panel (inicio, fichas, práctica, clases y biblioteca de textos), de prueba (§14). Sus partes: `idiomasPersonal.js` (subrayados y notas, Mi diccionario y el cajón del diccionario, Libreta, Ajustes), `idiomasVerbos.js` (Practica los verbos) e `idiomasExpresion.js` (Expresión escrita, oral y Examen). |
| `app/ui/js/comandos.js` | Las órdenes y sus atajos (§19): el registro (`Comandos.definir`), el escuchador de teclas único (el primero de la página), los choques, las combinaciones del Mac que no valen, la grabación de una combinación, el menú de la envoltura (op `menuAtajos`) y las acciones de botón, que salen solas del código de las pantallas. |
| `app/ui/js/atajos.js`, `app/ui/css/atajos.css` | Atajos de teclado (§19): la fila de Ajustes › General y la ventana que se abre encima de Ajustes (buscador de acciones y atajos establecidos); de prueba. |
| `app/ui/js/app.js` | Menú de secciones (plegable con ⌥S; recuerda la última dirección de cada sección; abajo, el punto de GitHub y, encima, los trabajos en marcha), carrusel de ⌃Tab, navegación por la dirección (`#temas?ej=3&parte=A`, `#editor?tema=3.B.15&pestanas=3.B.15,3.A.13`, `#cante?id=…`: ⌘R vuelve al mismo sitio), teclas de la pantalla activa (no con los Ajustes abiertos) y `App.guardado` (lo que la app recuerda en este Mac, en `localStorage`). |
| `app/ui/js/ajustes.js`, `app/ui/css/ajustes.css` | La ventana de Ajustes (⚙ arriba a la derecha, ⌘,): pestañas General, Editor, Calendario, Cante e Idiomas; cada parte pinta la suya, y encima puede abrirse otra ventana (`Ajustes.encima`: la de los atajos) (§16). |
| `app/ui/js/github.js` | GitHub: el estado de los cinco repositorios en tres colores (punto del menú lateral y Ajustes › General) y *Sincronizar* (§15). |
| `app/ui/js/historial.js`, `app/ui/css/historial.css` | El historial de un tema en el editor: los guardados por días y sesiones y lo que cambió en cada una, dentro del tema (§17). |
| `app/pruebas/servidor.js`, `app/pruebas/ver.js`, `app/pruebas/ver_editor.js`, `app/pruebas/ver_escritura.js`, `app/pruebas/ver_test.js`, `app/pruebas/ver_calendario.js`, `app/pruebas/ver_calendario_cambios.js`, `app/pruebas/ver_cante.js`, `app/pruebas/ver_cante_onda.js`, `app/pruebas/ver_idiomas.js`, `app/pruebas/ver_idiomas_mas.js`, `app/pruebas/ver_idiomas_prueba.js`, `app/pruebas/ver_atajos.js`, `app/pruebas/ver_github.js`, `app/pruebas/preparar_git.js` | Servidor que imita el esquema (también los audios por trozos; en `POST /onda`, la forma de onda, con ffmpeg; y, en `POST /git`, lo que la envoltura hace con git); capturas en claro y oscuro con comprobaciones (Temas, editor, Calendario con la envoltura simulada, Cante, Idiomas, y GitHub, Ajustes e historial con git de verdad en la carpeta de prueba). |
| `app/pruebas/ver_notapie.js` | Notas al pie en *LaTeX* (0.57.6, §8 y §9): `\fo` e Intro o Tab, el salto al margen, el número a la vista y lo escrito en su nota. |
| `app/pruebas/ver_seleccion.js` | Seleccionar no cambia el largo de los renglones (0.57.3, §8 y §9): arrastrar, ⇧, ⌘A y doble clic sobre fórmulas, y lo de siempre (un clic o las flechas enseñan su LaTeX). |
| `app/pruebas/ver_notasclaude.js` | Notas para el agente, `\agente{…}` (0.58.3, §8 y §9): cómo se ven en *LaTeX* (también la antigua larga) y en *Limpio*, sus avisos, ⌃C con magenta, el `%` de dentro, Intro, la leyenda, el margen y ⌘→ en él, y el agente. |
| `app/pruebas/ver_formulas_renglon.js` | Fórmulas que se dibujan de nuevo cuando cambia su renglón (0.58.2, §8 y §9). |
| `app/pruebas/ver_atras.js` | ⌫ no cambia de sección (0.57.2, §6 y §9): con lo que hace WebKit imitado, ⌫ y ⇧⌫ fuera de un campo de texto, parados; en los campos y en el editor de LaTeX, borran como siempre. |
| `app/pruebas/prueba_guardado.js`, `app/pruebas/ver_guardado.js` | Guardado del Editor (0.56, §9): la fusión, la máquina y 10.000 historias al azar con un disco de mentira; y la página con la envoltura imitada. |
| `scripts/instalar_app.sh` | Fabrica e instala la app (tarea *Instalar o actualizar la app TCEE*). |

## 3. El esquema tcee:// (una sola procedencia, solo lectura)

| Dirección | Devuelve |
|---|---|
| `tcee://tcee/app/<ruta>` | `main/app/ui/<ruta>` |
| `tcee://tcee/datos/<ruta>` | `<TCEE>/<ruta>`. `?hasta=N`: solo los N primeros bytes. `?opcional=1`: si no existe, 204 vacío en lugar de 404 (sin ruido en la consola). Sin `hasta`, atiende la cabecera `Range` como `/audio` (desde la 0.3: audios y vídeos que estén dentro de TCEE, como los de las clases de idiomas). |
| `tcee://tcee/lista/<ruta>` | Lo que hay en una carpeta de TCEE, sin ocultos: `[{"nombre", "carpeta", "modificado", "tamano"}]` (`modificado`: milisegundos desde 1970, como en JavaScript; desde la 0.2). |
| `tcee://tcee/audio/<fichero>` | Un audio de los cantes (desde la 0.2), de la misma carpeta que usa el panel: la que diga `~/.tcee_carpeta_cantes`; si no, `iCloud/OPO - TCEE/Cantes`; si no, `TCEE/.cantes-audio` (`CANTE.md` §4). Solo un nombre de fichero con extensión de audio (`m4a`, `mp3`, `wav`, `opus`…). Atiende la cabecera `Range` (206 con `Content-Range`), que es como pide el audio el reproductor de WebKit. Si iCloud tiene el fichero solo en la nube, pide que lo baje y contesta 503 (la página vuelve a probar). Una app anterior a la 0.2 contesta «No existe: audio»: la página lo distingue y pide reinstalar. |

Las rutas que salen de TCEE (`..` o enlaces) dan 403. Nada se guarda en caché (`no-store`). Como todo viene de la misma procedencia,
las pantallas usan `fetch('/datos/…')` sin más. Lo que no es leer ficheros va por el puente con la envoltura (mensajes de la página a
Swift, §13), nunca por este esquema: el Calendario del Mac (§13), git (§15) y, desde la 0.56, guardar los temas del Editor (§8).

## 4. Instalar y ver cambios

- **La primera vez y cada vez que cambie `app/mac/`**: tarea *Instalar o actualizar la app TCEE*. El script:
  1. comprueba las herramientas de desarrollo de Apple (`xcode-select -p`; si faltan, abre su instalador);
  2. fabrica en una carpeta temporal: `swiftc -O -parse-as-library -target <arm64 o x86_64>-apple-macos12.0 -sdk <SDK actual> TCEE.swift`
     (el SDK, siempre explícito: ver abajo), Info.plist rellenado (`plutil -lint`), icono con
     `iconutil` y firma local (`codesign -s -`; sin ella, un Mac con chip de Apple no abre una app recién fabricada);
  3. si estaba abierta, la cierra (`pkill`: no guarda nada); la pone en `/Applications` (o en `~/Applications` si no se puede
     escribir allí), la registra y la abre.

  Todo lo que escribe queda en `app/.instalacion.log` (fuera de git; empieza con la versión de macOS, del compilador y del SDK):
  si falla, o para ver los avisos del compilador, Claude lo lee por el puente con el Mac.
- **Si las herramientas de Apple fallan** (pasó en el Mac del usuario el 6/12/2026: macOS 26.5.2, Swift 6.3.2), el script prueba dos arreglos:
  1. `redefinition of module 'SwiftBridging'`: alguna actualización dejó la definición antigua (`usr/include/swift/module.modulemap`)
     junto a la actual (`bridging.modulemap`). El script lo explica y, si el usuario responde s, aparta la antigua con `sudo mv`
     (contraseña del Mac; no se borra nada y el propio script dice cómo deshacerlo).
  2. Si con el SDK actual no se puede, prueba con los otros SDK de macOS instalados y avisa.

  Lo que pasó en el Mac del usuario (6/12/2026): el fichero antiguo era del 18/08/2023, resto de unas herramientas instaladas por
  error. El «unable to load standard library» no venía de ahí ni de herramientas mezcladas, sino del script: llamaba al compilador
  sin `-sdk`, y con Swift 6.3 el compilador llamado directamente (no a través de `xcrun`) ya no busca el SDK solo; con los otros
  SDK funcionaba porque ahí sí se le pasaba. Desde entonces se pasan siempre `-sdk` y `SDKROOT`. Antes de verlo, el usuario
  reinstaló las herramientas, limpias (Swift 6.3.3, SDK 26.5; traen también `MacOSX15.4.sdk`).

  Si nada de eso sirve, la salida es reinstalar las herramientas de Apple (quitar `/Library/Developer/CommandLineTools` y
  `xcode-select --install`), siempre con el visto bueno del usuario y explicándole los pasos.
  Prueba del script con herramientas simuladas (cinco casos, en Linux): se hizo el 6/12/2026 al escribir los arreglos.
- **Cambios en `app/ui/`**: no hace falta reinstalar; basta con reabrir la app o pulsar ⌘R (*Visualización › Recargar*).
- **0.6.0 (7/12/2026)** cambió `app/mac/` (la forma de onda del cante, §12): hay que reinstalar una vez. Con una app anterior, la línea
  del tiempo del Cante dice que hay que actualizarla y lo demás funciona igual. Solo lee los audios (AVFoundation).
- **0.5.0 (7/12/2026)** cambió `app/mac/` (la cuenta de GitHub vinculada desde la app, §15): hay que reinstalar una vez. Con una app
  anterior, Ajustes › General pide reinstalar y git sigue con lo que tenga el Mac. [Seguro] Con la firma local, tras cada reinstalación
  macOS pregunta una vez si TCEE puede usar «TCEE GitHub» del llavero: *Permitir siempre* (con la contraseña del Mac, que pone el
  usuario). El *Client ID* de `main/config/github.json` no pide reinstalar: la envoltura lo lee cada vez.
- **0.4.0 (7/12/2026)** cambió `app/mac/` (git: estado, comprobar GitHub, historial y *Sincronizar*; *TCEE › Ajustes…* ⌘,): hay que
  reinstalar una vez. Con una app anterior, el punto de GitHub sale en gris con «Reinstala la app» y el historial lo dice; lo demás
  funciona igual (⌘, también lo recoge la página).
- **0.3.0 (7/12/2026)** cambió `app/mac/` (órdenes del menú lateral, lista de calendarios del Mac, panel de abrir ficheros, `Range`
  en `/datos`): hay que reinstalar una vez. Con una app anterior, la página lo dice donde hace falta (elegir calendarios) y lo demás
  funciona igual (⌥S también lo recoge la página).
- **0.2.0 (6/12/2026)** cambió `app/mac/` (audios del cante, puente y Calendario): hay que reinstalar una vez. Al enlazar con iCloud,
  macOS pide permiso para el Calendario con el texto de `Info.plist`. [Probable] Como la firma es local (`codesign -s -`) y cambia al
  volver a fabricar la app, macOS puede volver a pedir ese permiso tras cada reinstalación; si lo da por denegado sin preguntar, se
  activa en *Ajustes del Sistema › Privacidad y seguridad › Calendarios* (la app tiene el botón *Abrir Ajustes*).
- Inspector web: clic derecho › *Inspeccionar elemento*.
- Dock: con la app abierta, clic derecho en su icono › *Opciones* › *Mantener en el Dock*.

## 5. Compatibilidad (el WebKit del sistema)

WKWebView usa el WebKit del macOS instalado (el de Safari). Mínimo declarado: macOS 12. Para no depender de la versión:
- nada de lookbehind en expresiones regulares (`(?<!…)`, Safari 16.4: si no lo entiende, falla el fichero entero), `color-mix()`
  (16.2), anidación de CSS (16.5 y 17.2) ni `Array.prototype.at` (15.4);
- scripts clásicos (sin `import`/`export`), para no depender de cómo trata WebKit los módulos en un esquema propio: cada fichero
  cuelga lo suyo de `window` (`Datos`, `Latex`, `PantallaTemas`);
- lo que falte en Safari se calcula en JavaScript (ejemplo: la versión aclarada de los colores de bloque muy oscuros, en `temas.js`);
- CodeMirror va fabricado para Safari 15 (`--target=safari15`) y como script clásico que cuelga de `window.CM` (§8).

Swift: el arranque es un `@main` con `@MainActor static func main()` (todo en el hilo principal, como pide
AppKit); el delegado se mantiene vivo con `withExtendedLifetime` (NSApplication no lo retiene) y la
ventana lleva `isReleasedWhenClosed = false` (la guarda la clase; sin eso, cerrarla la liberaría dos veces).
En la nube no hay compilador de Swift (ni para Linux): lo nativo se escribe con las formas más conocidas de cada API y lo comprueba
la instalación en el Mac (`app/.instalacion.log`). Por eso el puente usa `WKScriptMessageHandler` y contesta con `evaluateJavaScript`
(no `WKScriptMessageHandlerWithReply`, cuya firma cambia entre SDK), y el permiso del Calendario se lee por su número
(`EKAuthorizationStatus.rawValue`: 3 es `authorized` hasta macOS 13 y `fullAccess` desde el 14) para no depender de la versión.

## 6. Diseño

- Papel neutro y tinta (claro: papel `#FBFBFA`, tinta `#1D1E20`; oscuro: `#19191B` y `#ECECEA`); el único color con intensidad es
  el de los bloques (`config/bloques.json`); el acento es el del sistema.
- Títulos de los temas en Charter (la serif de texto de macOS); la interfaz, en la letra del sistema, con cifras alineadas.
- Elemento propio: **el estante**. Cada tema es un lomo del color de su bloque y de la altura de las páginas del cuerpo
  (`.build/cuerpo`), hasta 50 (los más largos llegan arriba con una muesca); una banda marca de 18 a 22 (objetivo de
  `GUIA_TEMAS.md` §2.5); lomo bajo y gris = sin medir; remate rojo = no compila.
- Modo oscuro automático (el del sistema). Los colores de bloque muy oscuros (luminancia < 0,05) llevan una versión aclarada para la noche.
- Movimiento solo cuando aporta: el estante crece una vez al abrir; la ficha entra deslizándose; se respeta *Reducir movimiento*.
- **Menú de secciones** (v0.2, a petición del usuario): Temas, Editor, Mesa, Calendario, Cante, Test, Idiomas y Relaciones, cada una
  con su icono de trazo fino. **Desde la 0.10 se ve solo en Temas**, la portada; en las demás secciones, cada una a pantalla completa,
  está plegado y se enseña o se pliega con ⌥S (o *Visualización › Mostrar u ocultar el menú lateral*); al cambiar de sección vuelve
  a lo suyo. El usuario, 8/12/2026: «que el menú de gadgets no se vea cuando se ha abierto una pestaña, y solo se abra cuando se
  ejecute el comando o estamos en la landing page», y, sobre dejar una entrada para él en las tres rayas de la Mesa: «no quiero que
  se vea. No me quedo sin salida». Ya no hay botón de tres rayas para el menú: las salidas son ⌥S, ⌃Tab y la barra de menús del Mac.
  Al plegarse, el menú se estrecha hasta desaparecer y la sección se ensancha. Con el menú plegado, un trabajo en marcha (transcribir,
  identificar voces) deja una barrita arriba a la izquierda (`#trabajo-mini`). Cada sección se abre como se dejó (`App.guardado`,
  clave `ultimo`: pestañas del editor, mes del Calendario, filtros de Temas, cante elegido).
- **Carrusel de ⌃Tab** (v0.2): como ⌘Tab en el Mac. Con ⌃ pulsada, Tab pasa a la siguiente sección (⇧Tab, a la anterior; también
  ← →) en un panel centrado con los iconos; al soltar ⌃ se va a la elegida; Esc lo cierra sin cambiar; también se puede pulsar una.
  Orden de uso (la actual primero), así que una pulsación rápida vuelve a la anterior sin llegar a enseñar el panel (aparece a los
  130 ms). En el Editor dice el tema a la vista y cuántos más hay. Va en fase de captura, antes que el editor de LaTeX o cualquier campo.
- **⌥S** (v0.3, a petición del usuario: «un nuevo comando para comprimir el menú de pestañas», que aclaró el 7/12/2026: «es dejar
  solo el botón de menú. ¿Puede ser solo ⌥S?»; desde la 0.10, sin botón): oculta o muestra el menú de secciones. Es también la orden
  *Visualización › Mostrar u ocultar el menú lateral* de la envoltura. La recoge la página en fase de captura, así que funciona con
  el foco en un campo o en el editor; a cambio, ⌥S ya no escribe su letra (∫ en el teclado español). Sustituye a ⌃⌘S. Una versión
  de solo iconos que se hizo antes de la aclaración se quitó.
- **⌫ no cambia de sección** (0.57.2). WKWebView, en el Mac, trae lo que Safari quitó: si la página no usa ⌫, vuelve a la
  dirección anterior, y ⇧⌫ va a la siguiente [Seguro: lo cuentan otros que usan WKWebView en los foros de desarrolladores de
  Apple; en WebKit se quitó de serie en el iPad, no en el Mac]. Como cada sección es una dirección (#mesa, #editor?tema=…), ⌫
  fuera de un campo de texto saltaba a la sección de antes: el usuario, el 23/12 a las 10:04, en la Mesa, tras mover una nota (en
  `mesa.log`, la Mesa oculta 0,2–0,35 s después de «marca movida», dos veces, y él en el Editor). `app.js` la para en el último
  escuchador de la página (la ventana, en la burbuja), salvo en un campo de texto o en lo que se escribe (`contenteditable`):
  lo que ⌫ hace en cada pantalla (borrar la marca elegida en la Mesa, cerrar la pestaña del Editor que tiene el foco) sigue
  igual. En `editor.log`, «página: ⌫ fuera de un campo de texto, en <sección>: no cambia de sección», como mucho una cada 5 s.

## 7. Pantalla Temas (v0.1)

- Filtros: ejercicio (3.º o 4.º) y parte (A, B o ambas), guardados en la dirección; búsqueda al escribir, sin distinguir acentos (⌘F o /).
- Estante por bloques (en el 4.º ejercicio, por parte y en gris) y lista: código, título, páginas del cuerpo y estado de compilación.
- Ficha al pulsar un tema: bloque, ejercicio, cuerpo y compilación, con el botón *Abrir en el editor*. Pulsar otra vez el mismo
  tema, o Esc, la cierra; ↑↓ recorren la lista. Doble clic en un lomo o una fila: abre el tema en el editor.
- Datos: las carpetas `X.Y.N` de `temario/Ejercicio-*/Parte-*/`, los primeros 48 KB de cada `main.tex`, `.build/estado`,
  `.build/cuerpo` y `main/config/bloques.json`.
- Secciones aún vacías (Cante, Test, Idiomas, Relaciones): dicen que siguen en el Panel Oposición de VS Code.

## 8. Editor (v0.6, fase visual; desde la 0.56, guarda los temas)

Para que el usuario vea cómo sería escribir los temas en la app. v0.2 (6/12/2026): la primera versión, con tres modos. v0.3
(6/12/2026), con lo que pidió al verla: *LaTeX* editable de corrido, como en VS Code, con las notas al pie a la derecha y también
editables; fuera *Con marcas*; varios temas abiertos en pestañas, con la barra de cada tema debajo, en segundo nivel. v0.4
(6/12/2026): en *LaTeX*, fórmulas e imágenes dibujadas como en *Limpio*; el índice con su propia barra de desplazamiento. v0.5
(6/12/2026): estructura resaltada, negrita y cursiva a la vista, pliegues, buscador de temas y nota nueva en la barra de pestañas. v0.6
(6/12/2026): la nota y el buscador a la derecha, la nota por pasos como en VS Code, el editor como sección del menú.
**Desde la 0.56 (E1), guarda los temas**: solo, al dejar de escribir, y sin pisar lo que Claude Code u otro programa cambie a la vez
(abajo, «Guardado»). Hasta la 0.55 no guardaba nada: lo cambiado vivía en memoria y se perdía al cerrar la app. Fuera de la app (las
pruebas en Chromium, un navegador) sigue como entonces: los cambios son de prueba, la barra los cuenta y tiene *Deshacer*.

- **Pestañas** (primer nivel, arriba): una por tema abierto, con su código y su título corto, y un punto en vez del aspa si tiene
  algo sin guardar (fuera de la app, cambios de prueba). Se abren desde la ficha de Temas (*Abrir en el editor*, o doble clic en el lomo o la fila); si el tema ya está
  abierto, se va a su pestaña. ⌘⌥→ y ⌘⌥← pasan de una a otra (⌃Tab es ahora el carrusel de secciones, §6); ⌘W, el aspa o el botón
  central del ratón la cierran; con el foco en las pestañas, ← → Inicio Fin y Supr. Al cerrar la última, el editor se queda vacío
  («Ningún tema abierto», con ⌘P y ⌘⇧N a mano): es una sección del menú, que vuelve a sus temas abiertos.
  La dirección guarda las pestañas (`#editor?tema=3.A.13&pestanas=3.B.15,3.A.13`) para que ⌘R las vuelva a abrir. Cada pestaña tiene
  su página entera (índice, barra y texto); las de detrás se ocultan sin destruirse (`visibility: hidden`) y, al volver, todo sigue
  donde estaba. ⌘W lo recoge la página antes que el menú *Ventana › Cerrar*: en el editor cierra la pestaña, no la ventana.
- **Nota nueva y buscador** (`barra.js`, a la derecha de las pestañas; la nota, a la izquierda del buscador). El buscador (⌘P)
  encuentra un tema por su código (`3B15`, `3.b.15`, `b15`) o por palabras del título, sin distinguir acentos, y lo abre en una
  pestaña sin volver a Temas (↑↓ e Intro; Esc lo vacía); al usarlo se ensancha. La nota nueva (⌘⇧N, icono de nota) va **por pasos,
  como *Nueva nota* del panel** (v0.6, a petición del usuario), con sus mismas funciones (`inferencia.js`):
  1. se escribe la nota (si lleva el código de un tema, irá a ese tema) → Intro o Tab;
  2. **en el buscador**, que lleva la etiqueta *Nota* y enseña la nota encima, se elige el tema: primero los *Sugeridos* (con su
     motivo: código en la nota, modelo, título, epígrafe, texto, tema abierto, usado hace poco) y debajo *Todos los temas*; escribir
     busca; ↑↓ e Intro. Las sugerencias son las del panel (`construirIndice` + `sugerir`, con `desarrollos.json`): el índice de los
     146 temas se hace al empezar la nota, tema a tema y cediendo el paso para que se pueda seguir escribiendo; mientras tanto salen
     unas rápidas (código, título, abierto, recientes). Se rehace a los diez minutos;
  3. solo si hay un tema abierto distinto del elegido: *Desde X* o *Sin relación con el tema abierto* (primero la última elegida) → Intro;
  4. se cierra y avisa, como la notificación de VS Code: «Nota añadida a X (desde Y)», con *Ver* (abre el tema en *Modificaciones a realizar*).
  ⇧Tab vuelve al paso anterior; Esc la deja y lo escrito sigue ahí la próxima vez. Añade `\textbf{NOTA (fecha, desde X):} texto` al
  final de `\modificaciones{…}` del destino; como el editor no guarda, es un cambio de prueba de ese tema (punto en su pestaña,
  *Deshacer*). Los recientes y la última respuesta del paso 3 se recuerdan en este Mac.
- **Barra de cada tema** (segundo nivel): *Limpio* (⌘1) o *LaTeX* (⌘2), los cambios de prueba con *Deshacer*, y *PDF* (⌥⌘E),
  *Compilar* y *Claude* (estos dos avisan de que llegarán cuando el editor guarde). El modo es de cada pestaña y los temas nuevos se
  abren con el último elegido. Al cambiar de modo se sigue viendo el mismo sitio: el mismo bloque arriba y, dentro de él, la misma
  proporción.
- **Bloques** (`latexhtml.js`). El cuerpo del tema (entre `\begin{document}` y `\end{document}`) se parte en bloques que son trozos
  exactos del fichero: párrafo, título, entorno (`la`, `lnum`, `itemize`, `cita`, `specialblock`, `center`, tablas, fórmulas…),
  orden de bloque (`\imagenfit`, `\eqblock`, `\puntosclave`, `\modificaciones`…) o fórmula `$$…$$`. Los comentarios sueltos van con el
  bloque siguiente. Juntando bloques y separadores sale el fichero **idéntico** (comprobado con 3.B.15, 3.A.13 y 3.B.20): es la base
  para cuando guarde. Si al editar un bloque se crean o se unen bloques, el documento se vuelve a partir. `posiciones()`,
  `inicioBloque(i)` y `bloqueEn(p)` traducen entre bloques y posiciones del fichero; `resumen()` rehace índice y recuentos sin pintar
  (9 ms en 3.B.20, frente a 57 ms de `render()`).
- ***Limpio***: el texto como en el PDF. Títulos numerados (anexos en romanos, con los números colgando a la izquierda cuando hay
  sitio), apartados sin contenido con «Sin contenido todavía» (y ○ en el índice), notas al pie en el margen (si la ventana es estrecha o
  el PDF está abierto, se abren debajo al pulsar su número), notas de color con su significado (`config/colores.json`; la leyenda de la
  izquierda las cuenta y salta a la siguiente), fórmulas con KaTeX (`main/extension/media/katex`, se carga al abrir el editor),
  figuras de `Img/` con título y fuente (las PDF dependen de WebKit), tablas, citas, cajas de *Modificaciones a realizar*, bibliografía
  con sangría francesa, remisiones *Ver Tema X* como enlace al otro tema, referencias `\ref` resueltas y órdenes con errata
  (`\imagenit`…) señaladas. Al pulsar un bloque se abre su LaTeX exacto en su sitio (área de texto con colores debajo); ⌘B y ⌘I
  rodean o quitan `\textbf{}` y `\textit{}`; Esc o *Listo* lo cierran y vuelven a pintar todo (numeración incluida). Los bloques
  cambiados llevan una raya del color de acento a la izquierda.
- ***LaTeX*** (`latexcm.js`, sobre CodeMirror 6): el `main.tex` entero en un editor de verdad, como en VS Code: se pulsa y se
  escribe. Números de línea; colores (órdenes, entornos, matemáticas, comentarios; títulos en negrita; notas de color con su color);
  el preámbulo plegado como en el panel (de la línea tras `\documentclass` a «% --- Datos del tema ---»: se despliega pulsándolo o con
  la flecha de la línea 1); ⌘B/⌘I; ⌘F busca y reemplaza; ⌘Z/⌘⇧Z. Cada `\footnote{…}` se queda en su número (pulsarlo lleva a la nota;
  borrarlo borra la nota entera, y ⌘Z la devuelve) y su texto se escribe en el margen derecho, a su altura, con colores; las largas se
  recogen hasta que se escribe en ellas. En una nota: ⌘B/⌘I, ⌘Z/⌘⇧Z (un solo deshacer para todo el tema) y Esc vuelve al texto, tras
  la nota. Se conserva el formato de las notas en varias líneas (`\footnote{%` ⏎ texto ⏎ `}`, `NOTAS.md`): en el margen solo se ve el
  texto. Desde la 0.57.6, como en VS Code, `\fo` (o más letras de `\footnote`) e Intro o Tab escriben una nota nueva en ese
  formato, con la sangría del renglón, y el cursor salta a su texto en el margen (sin margen, queda dentro de la nota, en su
  sitio); el número de la nota que se escribe se sigue viendo (va pegado a la derecha de su columna, fuera del recuadro y de
  su aro), y los espacios escritos al final de una nota ya no se quedan sueltos delante de su salto de renglón (el usuario,
  23/12/2026, 10:47 y 10:51, con un vídeo y una captura). Si no hay sitio para el margen (menos de 940 px para el texto: ventana estrecha o PDF abierto), las notas vuelven a su sitio,
  como en VS Code. Al dejar de escribir un cuarto de segundo se rehacen el índice, la leyenda, los cambios y el punto de la pestaña
  (`Documento.cargar` + `resumen()`); *Limpio* se vuelve a pintar al volver a él. El índice lleva al apartado y marca dónde se está
  también aquí; la leyenda selecciona la siguiente nota de ese color. CodeMirror (330 KB) se carga la primera vez que se pasa a *LaTeX*.
- **Fórmulas e imágenes en *LaTeX*** (v0.4): `$…$`, `\(…\)`, `$$…$$`, `\[…\]`, los entornos de ecuación (`equation`, `align`,
  `gather`…) y el primer argumento de `\eqblock` se ven dibujados con KaTeX (la misma función `mates` que *Limpio*) mientras el cursor no
  los toca; al pulsar uno, o llegar a él con las flechas, sale su LaTeX en el mismo sitio y las de bloque muestran además el dibujo
  debajo mientras se escribe. Desde la 0.57.3, una selección solo enseña el LaTeX de la fórmula que toca su ancla (donde empezó) o
  que tiene dentro su otro extremo: las que cubre enteras siguen dibujadas, así que seleccionar (arrastrando, con ⇧, ⌘A o un doble
  clic) ya no cambia el largo de los renglones ni mueve el texto, y lo copiado lleva igual su LaTeX. Antes las enseñaba todas: el
  párrafo se rehacía bajo el ratón (el usuario, 23/12/2026, con un vídeo: «Al seleccionar el texto, su disposición se reconfigura»;
  en el foro de CodeMirror lo cuentan otros que hacen como Obsidian, que espera a soltar el botón para enseñarlo; aquí ni al soltar).
  Desde la 0.58.2, cuando cambia un renglón (su texto, o una de sus fórmulas pasa a su LaTeX o vuelve a dibujarse), todas sus
  fórmulas se dibujan de nuevo (`Formula.eq` compara también la firma de su renglón; `agrupar` en `latexcm.js`); las de los demás
  renglones se reutilizan como antes. El usuario lo grabó el 23/12/2026 a las 12:42 en 3.A.20: al borrar texto delante de una
  fórmula de un párrafo con varias, el resto del renglón se corría, pero alguna fórmula seguía pintada en su sitio viejo, encima del
  texto, con su hueco nuevo en blanco, hasta pulsar en ella [Probable: WebKit no pone al día la capa de un elemento con
  `position:relative`, como el `.base` de KaTeX, que se mueve dentro de un renglón; un dibujo nuevo sí se pinta en su sitio]. Las
  figuras no cambian: dibujarlas de nuevo volvería a cargar la imagen. Las imágenes de `\imagenfit` y `\imagenfithorizontal` salen debajo de su orden, que sigue a la vista
  (título y fuente se cambian ahí). Las notas del margen con fórmulas se ven dibujadas y, al pulsarlas, muestran su LaTeX. El escáner
  (`buscarMates` en `latexcm.js`) salta comentarios, `\\`, `\$`, `\%` y la dirección de `\href` y `\url`, y no junta dos `$` separados por
  una línea en blanco; tarda ~1 ms en 3.B.20 (730 fórmulas en línea, 66 de bloque, 20 figuras) y se repite a cada cambio, así que
  escribir sigue fluido (30 teclas en 0,14 s en 3.B.20, en Chromium). KaTeX no es LaTeX: lo que solo se ve al compilar (páginas,
  cabecera, tamaño real de las figuras, errores) sigue necesitando el PDF; *Revisar* pasará al panel *PDF*, sincronizado.
- **Índice**: solo se desplazan la cabecera del tema y el índice (`.ed-lado-scroll`); *Notas de color* queda fija debajo, fuera de
  la zona con barra.
- **Estructura en *LaTeX*** (v0.5, a petición del usuario): `\section`, `\subsection`, `\subsubsection`, `\paragraph` y `\anexo`, y las
  órdenes de bloque (`\puntosclave`, `\modificaciones`, `\clearpage`, `\newpage`, `\maketitle`, `\changebox`, `\imagenfit`, `\eqblock`…)
  van en carmesí y negrita (`--r-tit`; carmesí y no rojo, que en los temas es el color de *Tus notas*); el texto del título, en negrita
  (en cursiva en `\paragraph`). Llevan una línea de aire antes y después, solo a la vista (si en el fichero ya hay una línea en blanco,
  no se añade; un `\label` justo debajo va con el título). Lo de dentro de `\textbf`, `\textit`, `\emph` y `\underline` se ve en
  negrita, cursiva o subrayado; esas órdenes siguen en el azul de las demás, para que el carmesí señale solo la estructura.
- **Pliegues en *LaTeX*** (v0.5): además del preámbulo, se pliegan los apartados (hasta el siguiente del mismo nivel o superior), los
  entornos de varias líneas (`specialblock`, `cita`, listas, tablas…; no los de dentro de las fórmulas), `\puntosclave{…}`,
  `\modificaciones{…}` y las notas al pie cuando van en el texto. La flecha sale al pasar por los números de línea (la de lo plegado se
  ve siempre); lo plegado queda como «⋯ N líneas», que se pulsa para desplegar.
- **PDF al lado** (botón *PDF*, ⌥⌘E): el `.build/main.pdf` del tema en un marco con el visor de WebKit, sin sincronizar todavía (eso
  será traer *Revisar*: `REVISAR.md`).
- Rendimiento medido en Chromium: 3.B.15 (427 bloques) se abre en ~0,5 s y 3.B.20 (1.309 bloques, ~800 fórmulas) en ~1 s; pasar
  a *LaTeX* la primera vez, ~0,1 s.
- `alert()` y `confirm()` no funcionan en la app (la envoltura no tiene delegado de interfaz): no usarlos.
- **Ayudas de escritura** (7/12/2026, a petición del usuario; `js/escritura.js`, `css/escritura.css`; reglas en `ESCRITURA.md`): las
  mismas que en VS Code, en el modo *LaTeX* y en el LaTeX de un bloque de *Limpio*. ⌘B, ⌘I y ⌃H envuelven, salen del grupo o quitan la
  orden (también sobre una parte); ⌘⌥U, mayúsculas sin tocar órdenes, fórmulas ni comentarios; `$` automático; al escribir `\col`,
  `\hig` o `\hl`, `\ln`, `\la` y `\ci` sale una lista junto al cursor (↑ ↓, Intro o Tab, Esc) con `\color` → `\textcolor{}{}` y la
  lista de colores de `config/colores.json` con su significado (con un color válido, el cursor salta al texto), `\highlight` →
  `\hl{}`, `\lnum` y `\la` → lista con su primer `\item`, y `\cita` → la cita, donde Tab pasa por el texto, Autor, Año y Obra; ⌃C rodea
  la selección de color; Intro en una lista añade `\item` y, en uno vacío, sale de la lista; Tab tras `\color`, `\highlight` o ⌃C sin
  selección sale detrás de la `}` (el `$0` de esos fragmentos en VS Code). ⌘⌥K abre la hoja de atajos (también el botón *más
  atajos* de un bloque): las de escribir, Intro o un clic las hace en el texto. En el modo *LaTeX* se ve además el resaltado de
  `\hl{…}`, el significado de cada color al pasar el ratón (y un subrayado rojo si no es un color que LaTeX conozca) y, en las citas,
  el dato que va en un corchete vacío y un subrayado en el que sigue sin rellenar. Las reglas sobre el texto son las del panel:
  `main/extension/escritura.js` se carga tal cual (`modulos.js`), así que una regla cambiada allí cambia aquí. Desde el 7/12/2026,
  ⌃H, ⌃C y ⌘⌥U, y los atajos del editor (⌘P, ⇧⌘N, ⌘Y, ⌘1, ⌘2, ⌥⌘E, ⌥⌘K, ⌥⌘← ⌥⌘→, ⌘W), se cambian en Ajustes › General › Atajos
  de teclado (§19), de prueba; ⌘B y ⌘I quedan fijos. Prueba: `ver_escritura.js` (§9).

### Guardado (0.56, E1; diseño en la pestaña «Guardado del Editor» del Plan)

Aprobado por el usuario el 22/12/2026 a las 19:00 («Aprobado, ejecútalo con Agente si hace falta para empezar a trabajar sobre
nuestra App»). Lo que se ve: junto a *Limpio · LaTeX*, un indicador discreto: «Guardado» (punto verde), «Sin guardar» y
«Guardando…» (punto del color de la app) y, en rojo, lo que pide atención (el freno, el fichero que ya no está, un error, que se
vuelve a probar a los 5 s). La pestaña lleva el punto mientras queda algo sin guardar.

- **Cuándo guarda**: a los 1,5 s de dejar de escribir (en *LaTeX* y en el bloque abierto de *Limpio*); con ⌘S, en el acto; al
  cambiar de pestaña o cerrarla; antes de *Compilar* y de *Claude* (que de momento solo avisan de que llegarán); al añadir una
  nota (⇧⌘N; si el tema no está abierto, se guarda y se deja de vigilar); y al salir de la app o recargarla (⌘Q, el Dock, el
  botón rojo, apagar el Mac, ⌘R): la envoltura pide a la página que guarde lo pendiente (`PantallaEditor.guardarTodo`, 8 s como
  mucho) y, si no puede o no contesta, pregunta, con el Editor a la vista (*Volver* o *Salir igualmente*); después viene la
  pregunta de la Mesa (§21, 0.50.1).
- **Lo que llega de fuera** (Claude Code, un guion, otra app): la envoltura vigila cada tema abierto (su carpeta, porque Claude
  Code guarda escribiendo otro fichero y cambiándole el nombre; el propio fichero; y una mirada cada segundo de respaldo) y se lo
  da a la página cuando está completo: con `\end{document}` en sus 2 últimos KB (los 146 temas lo tienen) o, si no, cuando lleva
  2 s sin cambiar. La página lo junta con lo escrito (`app/ui/js/guardado.js`): fusión a tres bandas **por palabras** desde la
  versión del disco de la que parte lo llegado, que busca entre las 12 últimas que ha visto. Entra en el texto sin mover el
  cursor y sin entrar en ⌘Z (`Transaction.addToHistory` a falso, `EditorLatex.aplicarCambios`); en *Limpio*, el bloque que se
  está escribiendo sigue abierto si lo de fuera no lo toca y, si lo toca, se vuelve a abrir con lo junto y el cursor en su sitio.
- **Choques**: si los dos cambiaron el mismo trozo, en el texto queda lo tuyo y lo del otro, en la lista de choques (el botón rojo
  «N choques» junto al estado: *Usar la del agente* o *Descartar*; los de una misma llegada, juntos, con *Descartar todos*). Si los
  dos añadieron algo en el mismo sitio, quedan los dos, primero lo tuyo. Si lo llegado parte de una versión anterior a la última
  conocida (una copia vieja), sus añadidos entran y lo que quita o cambia queda aparte, como choque «copia vieja» (gana lo tuyo);
  si parte de la última, se junta entero.
- **Guardar sin pisar nada** (`TemaDisco.guardar`, `app/mac/Visor/GuardarTemas.swift`): la envoltura escribe el texto entero en un
  fichero temporal (en `temario/.git/autoria/editor`, que git nunca guarda; fuera del temario, junto al fichero) y lo intercambia
  con el del tema de un solo gesto del sistema (`renamex_np` con `RENAME_SWAP`). Lo que había justo antes queda en el temporal: se
  lee (si alguien lo estaba escribiendo a medias, se espera a que acabe, 10 s como mucho), se borra y, si no era lo que la página
  esperaba (se compara su huella de git), vuelve a la página, que lo junta y guarda otra vez. Si el disco no admite el
  intercambio, se comprueba que el tema sigue como se esperaba y se cambia de nombre (`guardarSinIntercambio`), y se apunta.
- **Freno**: nunca guarda solo un texto vacío, ni uno sin `\end{document}` si el del disco lo tenía: lo dice y espera (⌘S lo
  guarda igual).
- **Si el fichero desaparece** (borrado o con otro nombre, y 2 s sin volver): deja de guardar, lo dice y conserva el texto
  (*Copiar el texto*; cerrar la pestaña pide una segunda vez). Si vuelve, junta y sigue guardando.
- **Autoría**, como el panel (`AUTORIA.md` §2): justo antes de escribir, la marca en `guardando.tsv`; en cuanto lo nuevo está en
  el tema (antes de leer lo apartado), la firma en `usuario.tsv` (huella de git, ruta, fecha y origen `app`); solo si
  `temario/.git/autoria/modo` dice `automatico`.
- **Registro**: `~/.tcee/editor.log` (se recorta solo, como `mesa.log`), solo con cuentas (bytes, método, milisegundos, choques),
  nunca con texto de un tema; la página manda lo suyo por la op `editorAnotar`. Claude lo lee por el puente si algo falla.
- **Puente** (ampliado, nunca cambiado; clase `TemasEditor` de TCEE.swift): `temaAbrir {ruta}` → `{texto, huella, completo}` (o
  `codigo: falta | utf8 | ruta`); `temaGuardar {ruta, texto, esperado}` → `{escrito, cambiado, huella, apartado, huellaApartado,
  metodo}` (o `codigo: falta | error | ruta`); `temaCerrar {ruta}`; `editorAnotar {texto}`. Avisos a la página:
  `PantallaEditor.evento({tipo: 'cambio', ruta, texto, huella})` y `{tipo: 'falta', ruta}`. Solo rutas `temario/…/*.tex`.
- **Sin la envoltura** (las pruebas en Chromium, un navegador), como antes de la 0.56: cambios de prueba, en memoria.
- **Pruebas**: `prueba_guardado.js` y `ver_guardado.js` (§9) y, al instalar, `Pruebas/PruebasGuardar.swift` (el intercambio de
  dos ficheros de verdad, en el disco del Mac; `VISOR.md` §8).

### Arrastrar para seleccionar y notas de color (0.56.1)

El 22/12/2026 a las 20:18, con la 0.56 recién instalada, el usuario vio en *LaTeX* selecciones grandes que se hacían solas y lo
grabó. En el vídeo hay dos cosas. Una, de siempre: los botones de *Notas de color* (*Para Claude*, *Por verificar*…) seleccionaban
la nota entera; con el guardado solo, lo primero que se escribiera la sustituía entera y se guardaba. La otra: una selección que,
con el botón suelto, seguía al puntero y, con el puntero arriba, desplazaba el texto hacia arriba ella sola; es lo que hace
CodeMirror mientras dura un arrastre para seleccionar (su `MouseSelection`, que solo acaba con su `mouseup` o con un movimiento sin
botón; con el puntero quieto junto al borde sigue desplazando cada 50 ms con el último sitio conocido), así que se le había perdido
el final. Qué lo perdió no se pudo saber con el vídeo ni los registros [Probable: un soltar que no llegó a la página; no se
descarta el arrastre del trackpad, con el botón pulsado de verdad]. Nada se perdió: los guardados de las 20:19 devolvieron 3.B.9
a como estaba a las 20:09 (las 4 líneas en blanco de menos de las 20:09 y lo de 3.B.7 de las 20:10 a las 20:13 los borró el
usuario a mano: él, a las 23:34). Desde la 0.56.1, sin cambios en la envoltura:

- **Notas de color**: su botón lleva a la siguiente nota de ese color por debajo del cursor y de lo que se ve arriba, con el cursor
  al principio de lo que dice y la nota iluminada 1,7 s (un aro de su color, `cm-destello`; quieto si el Mac pide menos
  movimiento), sin seleccionarla (`EditorLatex.siguienteColor`). En *Limpio* ya era así.
- **Arrastrar para seleccionar** (`latexcm.js`): además de lo de CodeMirror, el arrastre se acaba con cualquier señal de que el
  botón no está pulsado: un movimiento sin botón, soltarlo en cualquier sitio (si CodeMirror no se enteró), el menú contextual, el
  final de arrastrar texto, la ventana sin el foco y la página oculta. Un arrastre de verdad sigue igual. Con el puntero quieto no
  llega ninguna señal y sigue hasta que se mueve. Preguntar al Mac por el botón de verdad cada medio segundo mientras dura
  (`NSEvent.pressedMouseButtons`, con una orden nueva del puente) lo cubriría, y se llegó a hacer, pero el usuario lo dejó para si
  vuelve a pasar (23:34: «Esto creo que es excesivo por ahora, solo lo haremos si volvemos a experimentar esto»).
- **Registro** (`editor.log`, solo cuentas, como el guardado): cada arrastre que se acaba así, con el motivo, lo que duró y cuántas
  líneas quedaron seleccionadas (los de menos de 0,4 s no: son clics); cada arrastre de más de 4 s acabado al soltar (la pista del
  botón pulsado de verdad); y cada texto movido arrastrándolo con el ratón (`move.drop`, que cambia el tema sin escribir: cuántos
  caracteres). Si vuelve a pasar, esas líneas dicen cuál de las dos causas fue.
- **Pruebas**: `ver_arrastre.js` (§9).

### El clic que vuelve al editor (0.56.2)

La 0.56.1 no lo arregló: el usuario lo volvió a ver a las 23:44 y lo grabó (vídeo de 58 s, de las 23:45), y en `editor.log` no
hubo ninguna línea de arrastre acabado solo, así que no era un arrastre que se quedara pegado. Lo que enseñan los dos vídeos,
fotograma a fotograma [Seguro]: el usuario pulsa un botón de la app (el de los agentes, que abre su menú, o una entrada del
índice) y el editor se queda sin el foco; luego hace un solo clic en el texto y, en el mismo fotograma, lo que se ve salta unas
40 líneas hacia la selección de antes y queda seleccionado todo lo que va de allí a donde pulsó (a las 23:45:39, de la 1051 a
la 1096 de 3.B.9). Por qué [Seguro desde el 23/12: con la 0.56.2, `editor.log` dijo «WebKit 605, sin «Version/» en el agente
de usuario» y cinco saltos evitados al poner el foco, de 3174 a 41060 px, y el usuario no lo volvió a ver]: al ponerle el foco con ese clic, CodeMirror llama a `focus({preventScroll: true})`, que
WebKit 26 no respeta y desplaza el editor; CodeMirror mide el clic antes del salto y lo vuelve a medir después (con el más
mínimo movimiento del dedo al pulsar), y lo toma por un arrastre entre los dos sitios. CodeMirror trae un arreglo para eso en
Safari 26 (guarda lo desplazado, pone el foco sin `preventScroll` y lo devuelve en el acto: `va` en su paquete), pero lo decide
por el «Version/26» del agente de usuario, y el de WKWebView no lo lleva: en la app, ese arreglo no se aplicaba. Una prueba que
imita a WebKit 26 (el salto al poner el foco, en el acto o 30 ms después) repite el síntoma con el código de la 0.56.1 (7340
caracteres seleccionados y lo que se ve, de 4212 a 588 px) y lo evita con el de la 0.56.2.

- **El arreglo** (`latexcm.js`, «el clic que vuelve al editor»): antes de que CodeMirror vea un clic en el texto con el editor
  sin el foco, se le pone el foco y se devuelve en el acto lo desplazado (como el arreglo de CodeMirror para Safari 26); y,
  mientras dura esa pulsación y 0,3 s después de soltar, un desplazamiento que no venga de la rueda, del teclado ni del
  arrastre junto al borde se deshace. Con el foco ya puesto no se hace nada (no hay salto); lo acaban la rueda, el teclado y
  cualquier pulsación fuera del texto (el índice o un botón mueven lo que se ve a propósito).
- **Registro** (solo cuentas): cada salto evitado o deshecho, con los píxeles y el número de clics que dio WebKit; y, una vez
  al abrir, si el agente de usuario lleva «Version/» (lo que decide el arreglo de CodeMirror).
- **Otra vía, no tomada**: poner «Version/26.0 Safari/605.1.15» en el agente de usuario de la app (`applicationNameForUserAgent`)
  haría que CodeMirror aplicara su arreglo solo, pero toca la envoltura (instalar) y cambia lo que creen de la app las demás
  páginas; queda para si el arreglo de la página no bastara.

### Notas para el agente, `\agente{…}` (0.58.3)

Las notas para Claude son `\agente{…}`: una marca al principio y su `}` al final, y dentro se escribe como en el resto del tema (reglas
en `ESCRITURA.md`, «Notas para el agente»; el preámbulo de cada tema la define para que no salga en el PDF). La 0.58.2 las hizo
comentarios con una marca en cada renglón (`%>`, `%>>` … `%<<`), que el usuario descartó el 23/12/2026. Qué es nota lo dice
`main/extension/notasClaude.js`, cargado tal cual (`LatexHTML.cargarNotasClaude`), que lee como TeX.

- **LaTeX** (`campoColor` en `latexcm.js`). La nota entera en magenta, de `\agente{` a su `}`, aunque tenga renglones, párrafos o notas
  al pie (en el margen, también en magenta), vaya en un título o dentro de otra nota; `\agente{` y su `}`, atenuados. Una nota sin
  cerrar no pinta el resto: solo su `\agente{`, subrayado en rojo, con el porqué al pasar el ratón; una con párrafos dentro de
  `\textbf`, `\emph` o un título, igual. Las notas y las de color se buscan en el tema entero (hasta la 0.58.1, 3000 caracteres antes
  de lo que se veía, y el color se cortaba en la primera nota al pie: el usuario, 23/12/2026, con 3.B.9), pero solo cuando el cambio
  puede cambiarlas (`cambiaNotas`: llaves, `\`, `%`, corchetes, saltos de línea, el nombre de una orden, unas llaves vacías o una
  línea que se queda en blanco); si no, se mueven con el texto, y a los 0,4 s sin escribir se leen otra vez por si acaso. Leerlas
  cuesta de 6 a 15 ms en un tema de 1 a 1,25 MB; escribir de corrido, dentro o fuera de una nota, no las lee.
- **⌃C y la lista de colores.** Con magenta (el color con «orden» en `config/colores.json`), ⌃C, `\color` e Intro, o magenta escrito a
  mano: con texto seleccionado, `\agente{…}` alrededor (`deTextcolor`, con las reglas de `envolver`); sin él, `\agente{}` con el
  cursor dentro, y Tab sale detrás de su `}`, como con los demás colores. Un ⌘Z deshace la nota (otro, el `\textcolor{}{}` de ⌃C).
  En LaTeX y en el bloque abierto de *Limpio*; los demás colores, como siempre.
- **`%`.** Escrito, pegado o soltado dentro de una nota, pasa a `\%` (`escaparPorcentajes`; un `%` suelto se comería la `}`): en
  LaTeX, en el mismo cambio, así que un ⌘Z lo quita todo; en el margen, también en su recuadro; en *Limpio*, en el bloque abierto.
  Nunca al deshacer o rehacer, ni en lo que escriben las ayudas. **Intro** es un salto de línea, como siempre.
- ***Limpio*** (`latexhtml.js`). Lo de dentro, en magenta en su sitio, como las `\textcolor{magenta}{…}`, sin recuadros: también en un
  título, en una nota al pie y en una fórmula (KaTeX la dibuja con el magenta de `colores.json`). El índice, la pestaña y la cabecera,
  sin la nota (`\section{Título \agente{revisar}}` → «Título»; `sinAgente` y `latex.js`), y un apartado con solo una nota dice «Sin
  contenido todavía». Un párrafo con una lista, una figura o una ecuación dentro va en un `div` (un `<p>` lo cerraba el navegador y
  el color se cortaba: 99 bloques de 37 temas). Una nota sin cerrar enseña su `\agente{` con el aviso, y una llave sin cerrar ya no
  junta en un párrafo todo lo que queda del tema (`llavesSinCerrar`; 6 temas tienen una, y en 5 el índice recupera los títulos de detrás).
- **Leyenda y agente.** Las notas del cuerpo cuentan como magenta, con las antiguas, y su botón salta a ellas, al principio de lo que
  dicen. El agente las cuenta con `contar`; su «No se compila» sale solo por una nota sin cerrar o con párrafos en una orden corta.
- **Se quedan de la 0.58.2**, que no eran de los comentarios: ⌘→ y ⌘← (con ⇧), Fin e Inicio en el margen de las notas al pie y en el
  bloque abierto de *Limpio*, como en el editor (`bordeDeLinea`: la primera vez, al renglón que se ve; la segunda, a la línea; el
  usuario, 23/12/2026, 11:49) [Probable: el renglón lo da `Selection.modify` de WebKit, que en la nube no se puede probar]; la `}` de
  una nota al pie de una línea pasa a la suya si se escribe un comentario al final; un comentario al final de un párrafo ya no lo
  junta con el siguiente, como en TeX; y las fórmulas de un renglón que cambia, dibujadas de nuevo (arriba, «Fórmulas e imágenes»).
- **Prueba.** `node main/app/pruebas/ver_notasclaude.js [carpeta de capturas]`.

### CodeMirror en la app

`app/ui/lib/codemirror/codemirror.js` es un único fichero clásico con lo que usa la app (`window.CM`, §5), fabricado con esbuild
desde `entrada.js` (misma carpeta: la lista de lo que se exporta) para Safari 15; versiones y licencias (MIT) en `LICENSE`. Para
rehacerlo (por ejemplo, al añadir una pieza a `entrada.js`), en una carpeta aparte:
`npm install @codemirror/state @codemirror/view @codemirror/commands @codemirror/language @codemirror/legacy-modes @codemirror/search @lezer/highlight esbuild`
y, desde esa carpeta, `NODE_PATH=$PWD/node_modules npx esbuild <main>/app/ui/lib/codemirror/entrada.js --bundle --minify --format=iife --target=safari15 --legal-comments=none --outfile=<main>/app/ui/lib/codemirror/codemirror.js`.
Lo hace Claude cuando haga falta; no necesita tarea.

## 9. Pruebas

`node main/app/pruebas/ver.js <carpeta TCEE> <carpeta de capturas>`: capturas en claro y oscuro con Playwright y comprobaciones
(sin errores en la consola, Esc cierra la ficha, 4.º ejercicio, una búsqueda, una sección vacía —Relaciones, la única sin hacer—, ningún resto de LaTeX en los títulos
y ⌥S: oculta el menú y deja su botón; con el foco en el buscador, también, sin escribir nada en él; y lo vuelve a mostrar).
`node main/app/pruebas/ver_editor.js <carpeta TCEE> <carpeta de capturas> [tema] [otro tema]`: el editor con temas reales. En *LaTeX*:
preámbulo plegado, notas al pie en su número y su texto en el margen derecho, números de línea, barra del índice que no pasa por
debajo de *Notas de color*, nota del margen con fórmulas dibujada, fórmula dibujada que al pulsarla muestra su LaTeX y al salir vuelve
a dibujarse, dibujo debajo de una fórmula de bloque al pulsarla, imagen cargada bajo su `\imagenfit`, escribir de corrido, escribir en una
nota del margen, ⌘Z y ⌘⇧Z en ella, Esc; de vuelta en *Limpio*, lo escrito (también en la nota), sin LaTeX a la vista y *Deshacer*;
abrir un bloque en *Limpio*; segunda pestaña (dirección, ⌘⌥←, los cambios siguen en la primera); *LaTeX* con el PDF al lado (sin
margen); índice en *LaTeX*; cerrar con el aspa y con ⌘W; ⌘R con dos pestañas y vuelta a Temas. Desde la v0.5, también: órdenes de
estructura en negrita con aire, títulos en negrita, `\textbf`/`\textit` dibujados, plegar un apartado, abrir la segunda pestaña con el
buscador (⌘P), una nota nueva (⌘⇧N) que va al tema cuyo código lleva, y la ficha de Temas que se cierra al pulsar otra vez el mismo
tema. Desde la v0.6 (empieza con el menú plegado, como se trabajará en el editor): la nota y el buscador a la derecha y sin
*‹ Temas*; la nota por pasos (texto → Intro → la primera sugerida es el tema cuyo código lleva, con el índice completo → ↓↑ Intro →
*Desde X* → Intro → aviso, y el buscador vuelve a ser buscador); Esc a medias guarda lo escrito; ⌘⌥← entre pestañas; el carrusel de
⌃Tab (con ⌃ pulsada no cambia; al soltarla va a la elegida; pulsación rápida vuelve a la anterior); ⌥S, dos veces (el editor se
estrecha y se ensancha; desde la 0.10, sin botón de tres rayas); y el editor vacío al cerrar la última pestaña, desde el que ⌘P abre un tema.
Las figuras que no estén en la carpeta de prueba salen en la consola como 404. La carpeta de prueba necesita también
`main/extension/*.js` (el buscador y la nota usan `inferencia.js`) y `main/analisis/desarrollos.json` (las sugerencias de la nota).
`node main/app/pruebas/ver_calendario_cambios.js <carpeta TCEE> <carpeta de capturas>` (7/12/2026): los cambios de prueba del
Calendario: librar un día y volver a estudiarlo, mover el cante, ↓ en la semana, pasar un tema a la siguiente, traer uno (con la
afinidad calculada con los temas de la carpeta de prueba), deshacer, un calendario nuevo correlativo (18 semanas, empieza por A.1) y
temático con vista previa, crearlo y quitarlo, Esc en el formulario, y que los ficheros de `progreso/calendarios` no cambien.
`node main/app/pruebas/ver_calendario.js <carpeta TCEE> <carpeta de capturas> [AAAA-MM]`: el Calendario con los calendarios de la
carpeta `progreso` (rejilla con solo códigos en los días, temas de cada día, semana, cambiar de mes, elegir un día y abrir su tema en
el editor) y, con una envoltura simulada (`window.webkit.messageHandlers.tcee` falso), el enlace con iCloud: enlazar, el plan que se
publica (desde hoy, bien formado, con días de cante), las citas en su día y en el detalle (las de todo el día primero; un viaje de
tres días en sus tres días), que no se vuelva a publicar si el plan no cambia, los ajustes (desde la 0.4, en la ventana de Ajustes:
calendarios por cuenta sin «TCEE»; quitar uno quita sus citas y el foco sigue en su casilla; *Todos*; sin ver las citas; sin publicar,
«en pausa»; volver a publicar) y dejar de enlazar (los Ajustes vuelven a ofrecer *Enlazar*). Fuera de la app no se ofrece enlazar.
`TCEE_AUDIO=<carpeta> node main/app/pruebas/ver_cante.js <carpeta TCEE> <carpeta de capturas>`: el historial (del más reciente al más
antiguo), un cante guardado (solo la exposición), la línea del tiempo con tramos y voces, escuchar, pulsar una palabra (va a su
instante y la resalta), espacio para pausar, la velocidad, un cante sin guardar (con el material complementario) y sin audio.
Desde la v0.2 de Cante, lo de prueba: *Editar*, inicio de la exposición con el botón, un descarte con los botones y las flechas,
arrastrar el borde final, seleccionar siete palabras arrastrando y descartarlas, el ✕ de un descarte, cambiar la voz de una
intervención y el nombre de una voz, corregir una palabra con doble clic, *Guardar*, *Deshacer los cambios*, *Eliminar* y su
*Deshacer*, el formulario (con la semana en curso), un audio adjuntado (por el selector de ficheros) que se escucha y la grabación
de muestra (cronómetro, objetivo, *Terminar*; en oscuro, *Descartar*).
Chromium no lee AAC: en la carpeta de prueba la ficha apunta a un `.wav` de 90 s. Las fichas de prueba son copias de las reales y no
se guardan en ningún repositorio.
`node main/app/pruebas/ver_cante_onda.js <carpeta TCEE> <carpeta de capturas>` (7/12/2026): la forma de onda y los trabajos en
marcha. Fabrica con ffmpeg un audio de prueba tan largo como el cante 3.B.19 (una hora de ruido que sube y baja como una voz, con
pausas; en `<capturas>/audios`) e imita la envoltura en la página: `onda` va a `POST /onda` del servidor (con ffmpeg, como el panel).
Comprueba: el sitio de la onda se reserva antes de que llegue (la página no se mueve) y se pide una vez; la onda cubre todo el audio
y cada barra lleva el color de su tramo, también tras marcar la exposición con los botones; con el menú oculto se dibuja a la nueva
medida; con una app anterior a la 0.6, el aviso de actualizarla; sin envoltura, la línea de siempre. Y los trabajos (más deprisa:
`TCEE_PRUEBA_RAPIDEZ`): identificar voces con 2 voces (se recuerda) y su avance en el detalle, el historial y el menú; un cante de
prueba mandado a transcribir espera en cola (*+1 en cola*) y empieza solo al terminar las voces, con aviso y *Ver*; no se
identifican voces mientras se transcribe; fuera del Cante sigue en el menú y, con el menú oculto, en la barrita; *Ver* lleva al
cante, que sigue pendiente; *Cancelar*.
`node main/app/pruebas/ver_idiomas.js <carpeta TCEE> <carpeta de capturas>`: Idiomas con el paquete (`idiomas`, el repositorio público) y
un perfil (`idiomas-<nombre>`, copia del de prueba del usuario, que no se guarda en ningún repositorio): inicio en la lengua del perfil
(interfaz en inglés), francés (interfaz y dirección), bloque y nivel (botón y ←), una ficha (secciones, botón ES), practicarla (fallo
con Intro, «No lo sé» y acierto con la respuesta del paquete), el resultado de prueba, su sesión y su tarjeta en el inicio, «Deshacer»,
las clases (lista, transcripción con voces, audio que suena, pulsar una palabra, ver un fichero), la biblioteca (propuesta, filtro de
nivel), un texto entero (lectura, resumen con lo copiado y el modelo, una pregunta, resultado de prueba), la escucha (sin ver el
texto) y la interfaz en castellano (⚙ de la ventana de Ajustes › Idiomas). La carpeta de prueba necesita además `main/extension/media/i18n-idiomas.js`,
`main/extension/lib/ts-fsrs.cjs` e `idiomasPanel.js`.
`node main/app/pruebas/ver_idiomas_mas.js <carpeta TCEE> <carpeta de capturas>`: lo de la v0.2 de Idiomas. Inicio sin botones «VS Code»
y sin ⚙ propio (sus ajustes, en la ventana de Ajustes); subrayar en verde un trozo de una ficha (con el aviso de prueba), «＋ nota» al final de una sección y
escribir en ella, y la Libreta con los dos; el cajón del diccionario (primera búsqueda, con su tiempo), «＋» con la definición
fija del diccionario y la entrada nueva en Mi diccionario; seleccionar una palabra en un texto y buscarla en el cajón; Ajustes en
castellano con un compromiso (abiertos con la dirección antigua `#idiomas?vista=ajustes`, que lleva a la ventana) y «Deshacer»; una ronda de verbos («prendre», presente: dos bien, el teclado de acentos, la
corrección, el final de prueba y «prendre» entre los flojos); una tarea escrita (contador, valoración con la rúbrica: 12 de 20 →
6/10, en «Mis escritos»); el tribunal (pregunta escrita, cinco preguntas) y exponer un texto (guion, *Exponer*, *He terminado*);
y un examen corto entero hasta el informe (tiempos de los siete pasos, rúbrica) y su línea en las últimas sesiones. Desde el 7/12/2026,
la tarea escrita se termina con *Corregir* y sus pasos (más deprisa: `TCEE_PRUEBA_RAPIDEZ`).
`node main/app/pruebas/ver_idiomas_prueba.js <carpeta TCEE> <carpeta de capturas>` (7/12/2026): la vista previa de Idiomas (§14, «Lo
que se ve de prueba desde el 7/12/2026»), más deprisa (`TCEE_PRUEBA_RAPIDEZ`). Clases: *Nueva clase* (abierta, en la dirección y con
la banda de prueba), grabar con el Mac (reloj y nivel), el audio de prueba, *Transcribir* con su avance en la clase y en el menú y el
aviso al terminar (sin *Ver*: la clase está a la vista), subir un audio (el WAV de los cantes de prueba, con su duración, que se
escucha), quitar el de prueba, añadir un fichero (se ve) y eliminar la clase nueva; en una clase de la carpeta con su audio, *Editar*,
identificar voces (2) y eliminarla con su pregunta y *Deshacer*. Oral: el grabador del tribunal (grabar, *Terminar*, *Escucharla*
desactivado, *Corregir*, corregida) y la grabación en *Mis grabaciones*. Examen corto: grabar la lectura y pasar de paso grabando, el
informe con la grabación y el resumen fuera de tema con nota 0, y *Corregir*. Escritura: *Corregir* con sus pasos y lo que dice al
terminar; biblioteca: *Corregir mi resumen* (0/10 y el enlace para valorarlo). Perfiles (Ajustes › Idiomas): crear uno (la ventana
sigue abierta), no repetir el nombre, la banda de Idiomas, quitarlo, eliminar el de la carpeta (sin perfiles, el formulario e
Idiomas con *Crear un perfil de prueba*) y *Deshacer*. Las comprobaciones de estado miran `data-estado`/`data-fase`, no el texto (la
interfaz de Idiomas va en la lengua del perfil).
`node main/app/pruebas/ver_escritura.js <carpeta TCEE> <carpeta de capturas> [tema]` (7/12/2026): las reglas de las ayudas de
escritura sobre el texto, con el `escritura.js` del panel y la paleta de verdad (⌘B dentro, fuera, vacío y sobre una parte; una
selección que corta llaves; los cuatro casos del `$`; ⌘⌥U; Intro en una lista, en un `\item` vacío y dentro de una nota; las
sugerencias; el salto del color; ⌃C; la cita y sus Tab; salir con Tab), y luego con el teclado en el modo LaTeX (⌘B, `$`, `\lnum`,
`\cita` con Tab, `\color` y la lista, ⌃C, ⌃H, ⌘⌥U, ⌘B sobre una parte, lo que se ve y la hoja de atajos) y en un bloque de *Limpio*
(`\color`, la lista, Tab, `$` y ⌘B). Para que CodeMirror tome ⌘ como en el Mac, la página dice ser un Mac (`navigator.platform`).
`node main/app/pruebas/ver_github.js <carpeta TCEE> <carpeta de capturas>` (0.4): antes y después, `preparar_git.js --rehacer` deja la
carpeta de prueba con git de verdad: los cinco repositorios con su «GitHub» en carpetas locales (`origenes/`, junto a la carpeta TCEE),
4 guardados por subir en el temario, 1 por bajar en progreso y el 3.A.25 con cinco sesiones (una de antes del 14/10/2026, una de Claude
con un párrafo nuevo y palabras cambiadas, una del usuario que quita un párrafo, una de los dos a la vez con un cambio en el preámbulo y
otra solo con una figura), que acaban en el `main.tex` de siempre (las demás pruebas no notan nada). La configuración de git de las
pruebas va aparte (`gitconfig` junto a la carpeta TCEE: usuario «marceloortegar», sin firmas). La envoltura se imita en la página: lo
de git va a `POST /git` del servidor de prueba, que lo hace con git (*Sincronizar* es una imitación del script con el mismo informe).
Comprueba: el punto en ámbar; Ajustes › General solo con *Cuentas vinculadas* y *Acerca de*, y vincular la cuenta (el código, que
se espera, y queda vinculada; desvincular), también sin la app registrada (0.5: la cuenta se imita en `servidor.js`, sin red);
*Sincronizar* desde el menú (sube temario, baja progreso, el aviso y pasa a verde); Esc, ⌘, (en Temas, General, con *Cuentas
vinculadas*, *Atajos de teclado* y *Acerca de*; en el Calendario, su pestaña), cambiar de sección cierra la ventana (un cambio de
dirección dentro de la misma sección, no: `ver_idiomas_prueba.js`); las pestañas Editor, Calendario, Cante e Idiomas (lo que recuerdan); la app antigua
(gris, «Reinstala la app» y General pide reinstalar); y el historial: la lista (días, sesiones, quién, el aviso de autoría, «Solo
figuras»), la sesión de los dos (palabras cambiadas, también en las notas al pie, de quién es cada trozo, lo plegado y el preámbulo),
*LaTeX* de un trozo, *Entero* (y solo *Cambios* y *Entero*), el modo LaTeX del editor (el historial en LaTeX, sin cerrarse, y de
vuelta pintado), ← a la de ayer (párrafo quitado) y a la de Claude (párrafo nuevo y su mensaje), Esc y ⌘Y; y, por dentro, las
diferencias y las palabras con su formato. También la ventana de Ajustes con 820 px de ancho.
`node main/app/pruebas/ver_atajos.js <carpeta TCEE> <carpeta de capturas> [tema]` (7/12/2026): los atajos de teclado (§19), con una
envoltura imitada en la página que apunta lo que se le manda con `menuAtajos` (o, como la app anterior a la 0.7, dice que no lo
sabe hacer). Comprueba: al abrir, el menú de la app recibe los de fábrica; ⌃⇧Tab abre el carrusel hacia atrás; Ajustes › General con la fila de atajos y ninguno a la
vista; la ventana de encima (lo de debajo, inerte; el buscador con el foco; solo los establecidos, sin ⌘B ni ⌘I); «nueva clase»,
una acción de botón que sale sola, con ⌃⌥N; ⌘P para el resaltado choca con «Abrir un tema» y pregunta; ⌘Q y ⌥2 no valen; el
resaltado con ⌃⌥H; el menú lateral con ⌃⌥M (y el menú de la app lo recibe); el carrusel con ⌃⌥J; buscar pulsando ⌘P; Esc limpia la
búsqueda y luego cierra la ventana, y General cuenta 4 cambiados. Después los usa: ⌥S ya no pliega el menú y ⌃⌥M sí; el carrusel con
⌃⌥J (manteniendo ⌃⌥, J pasa a la siguiente; al soltar, va a la elegida); ⌃⌥N abre *Nueva clase* en Idiomas; en el editor, ⌃⌥H
resalta y ⌃H ya no; la hoja ⌥⌘K enseña ⌃⌥H. Al recargar, vuelven los de fábrica (también en el menú de la app). Con la app anterior:
los del menú, desactivados, y ⌘, no se le puede poner a otra acción.
Usan WebKit si está instalado y, si no, Chromium. En la nube WebKit no se puede descargar: la prueba real de WebKit es la app en el Mac.

Guardado del Editor (0.56, §8, «Guardado»): `node main/app/pruebas/prueba_guardado.js [--corto | --historias N] [--desde a --hasta b]
[--variantes regex] [tema.tex]` prueba la fusión por palabras, la máquina del guardado paso a paso (choques, *Usar la del agente* y
*Descartar*, el freno, el fichero que falta y vuelve, `guardarTodo`) y, con el módulo de verdad, historias al azar con un disco de
mentira que se comporta como el de verdad (números de fichero, cambios de nombre, el intercambio, escrituras a medias): el usuario
escribiendo a ráfagas, dos agentes como Edit, un guion que reescribe el fichero dentro (a veces despacio), un programa que guarda
copias viejas y una copia muy vieja (más que las 12 versiones recordadas), con variantes (guardar a los 10 y 60 s, sin intercambio, y
una que recuerda solo la última versión y debe fallar, para saber que la prueba detecta pérdidas). Con un tema como argumento usa un
trozo de él (solo se lee); si no, uno inventado. Antes de publicar un cambio de `guardado.js`, 10.000 historias de la variante de
diseño con 0 pérdidas, repartidas en los dos núcleos (`--historias 10000 --desde 1 --hasta 5000` y `--desde 5001 --hasta 10000`, a la
vez); para el día a día, `--corto` (100 de cada variante, un minuto). `node main/app/pruebas/ver_guardado.js [carpeta de capturas]`: la
página en Chromium con la envoltura imitada y un tema inventado en una carpeta temporal: guarda solo, junta lo de fuera sin perder lo
escrito ni mover el cursor (en *LaTeX* y en *Limpio* con un bloque abierto), ⌘Z no deshace lo del agente, la lista de choques, ⌘S, el
fichero que falta y vuelve, `guardarTodo` y el registro sin texto del tema.

Arrastrar para seleccionar y notas de color (0.56.1, §8): `node main/app/pruebas/ver_arrastre.js [carpeta de capturas]`, igual (envoltura
imitada; tema inventado): *Para Claude* deja el cursor al principio de la nota, iluminada y sin seleccionar, y lo escrito no la
sustituye; arrastrar selecciona como siempre sin dejar nada en el registro; un arrastre cuyo soltar se pierde sigue con el puntero
quieto y se acaba con el primer movimiento sin botón (y el texto deja de desplazarse), con el menú contextual y con la ventana sin el
foco; al Mac no se le pregunta nada; los arrastres largos y el texto movido arrastrándolo, al registro, y el registro sin texto del
tema. Desde la 0.56.2, también el clic que vuelve al editor (§8): con WebKit 26 imitado (el salto al poner el foco, en el acto o
30 ms después), el clic deja el cursor donde se pulsó y lo que se ve no se mueve, y con el foco ya puesto un clic sigue igual.

⌫ no cambia de sección (0.57.2, §6): `node main/app/pruebas/ver_atras.js [carpeta de capturas]` (envoltura imitada; tema
inventado). Chromium ya no vuelve atrás con ⌫, así que un último escuchador hace lo de WebKit con lo que nadie paró: con el
código de la 0.57.1 repite el síntoma (⌫ en la portada vuelve al Editor). Comprueba que ⌫ y ⇧⌫ llegan parados y la sección no
cambia en la portada, con el foco en un botón, en una casilla o en un campo de solo lectura, y en la Mesa sin marca elegida;
que en un campo de texto, un buscador, un área de texto y el editor de LaTeX borran como siempre; que ⌘⌫ no se toca, y el
registro: una línea como mucho cada 5 s, sin texto del tema. `ver_mesa.js` y `ver_atajos.js` dan lo mismo con y sin el cambio
(en la nube se paran donde siempre, sin el PDF de un tema compilado ni los datos de Idiomas).

Seleccionar no cambia el largo de los renglones (0.57.3, §8): `node main/app/pruebas/ver_seleccion.js [carpeta de capturas]`
(envoltura imitada; tema inventado con fórmulas en línea y una de bloque). Arrastra sobre un párrafo con dos fórmulas, de atrás
adelante y al revés, y mira a mitad del arrastre y al soltar que el párrafo no cambia de alto y las fórmulas siguen dibujadas;
lo mismo con ⇧Fin, ⌘A y un doble clic; lo seleccionado lleva su LaTeX; y lo de siempre: un clic en una fórmula y llegar a ella
con → enseñan su LaTeX, que sigue a la vista con ⇧ desde su borde y con una selección dentro. Con el código de la 0.57.2, las
fórmulas pasan a LaTeX a mitad del arrastre.

Notas al pie en *LaTeX* (0.57.6, §8): `node main/app/pruebas/ver_notapie.js [carpeta de capturas]` (envoltura imitada; tema
inventado con dos notas). `\fo` sugiere `\footnote`; Intro la escribe como las demás y el cursor salta a su texto en el margen;
lo escrito entra en ella (sin espacios sueltos) y las de detrás siguen igual, con su número una más; Esc vuelve detrás de la
nota; `\foot` y Tab, igual, con la sangría del renglón; sin margen, el cursor queda dentro de la nota; y el número de la nota
que se escribe no lo tapa su recuadro, tampoco con tres cifras.

Notas para el agente (0.58.3, §8): `node main/app/pruebas/ver_notasclaude.js [carpeta de capturas]` (envoltura imitada; tema
inventado). En *LaTeX*: la nota entera en magenta (con renglones, párrafos y una nota al pie, en un título, en una nota al pie y una
dentro de otra), `\agente{` y su `}` atenuados, los dos avisos con su texto, que la sin cerrar no pinta el resto y que al cerrarla se
pinta, y la antigua larga entera tras desplazarse; ⌃C con magenta con y sin selección, en LaTeX y en *Limpio* (texto exacto, cursor y
⌘Z), y Tab para salir; el `%` de dentro, escrito, pegado y en el margen; Intro; la leyenda; *Limpio* (el color en su sitio, el
índice, la pestaña y la nota sin cerrar); el margen (⌘→ y ⇧⌘→, y una nota con una fórmula dentro, dibujada entera); el agente; y lo
que tarda una tecla en un tema de 1,25 MB (82 comprobaciones).
Fórmulas de un renglón que cambia (0.58.2, §8): `node main/app/pruebas/ver_formulas_renglon.js [carpeta de capturas]`: tras borrar
delante de una fórmula, al pasar una del renglón a su LaTeX y al volver, las de ese renglón son dibujos nuevos y las de los demás,
los mismos; escribir en otro renglón no las rehace (11 comprobaciones; con el código anterior fallan 3). En la nube no hay WebKit:
que no quede nada pintado en su sitio viejo solo se ve en la app.

## 10. Siguientes pasos

- El usuario prueba la app y dice qué ve y qué quiere cambiar; cada pantalla nueva se construye igual (solo lectura).
- Editor: lo que diga el usuario al probar la v0.6 y después la primera escritura: guardado, autoría (`AUTORIA.md`) y fusión (`EDICION_SIMULTANEA.md`) hechos en código nativo, y *Revisar* sincronizado.
- Calendario: lo que diga al verlo y al probar el enlace con iCloud; crear calendarios y los ajustes del día a día (librar, mover el
  cante, traer temas…) cuando la app guarde (las mismas funciones de `calendario.js`, que ya carga).
- Cante: lo de prueba (v0.2) pasa a guardarse cuando la app guarde; grabar (micrófono: `NSMicrophoneUsageDescription` y
  AVFoundation), juntar audios, transcribir e identificar voces de verdad en la app es lo último (necesita ffmpeg, whisper.cpp y
  sherpa-onnx desde Swift; los trabajos en marcha ya tienen su sitio y sus reglas: `trabajos.js`, §12). La forma de onda ya la
  calcula la envoltura (0.6, AVFoundation).
- Idiomas: lo que diga el usuario al verla. Desde el 7/12/2026 está todo lo del panel, de prueba; grabar, transcribir, identificar
  voces, corregir solo y crear o eliminar perfiles y clases, como vista previa (§14). De verdad faltan lo que necesita la envoltura o
  las herramientas del Mac: el micrófono (como en el Cante), whisper, sherpa-onnx, LanguageTool, el modelo local y la voz neuronal
  (Piper), y corregir la transcripción de una clase. Cuando la app guarde: las sesiones, los textos, las clases, las anotaciones, Mi
  diccionario, los verbos, los escritos, los perfiles y los Ajustes.
- GitHub (cerrado el 7/12/2026): app «TCEE» registrada en GitHub, *Client ID* en `main/config/github.json` y la 0.5 instalada
  (compiló a la primera). Lo único que queda es del usuario: *Vincular cuenta* en Ajustes › General (GitHub pide autorizarlo en su
  navegador). Cuando la app guarde: recuperar una versión (o un trozo) desde el historial, y la sincronización y los conflictos
  hechos en código nativo.
- **Qué se hace del inventario** (decisión del usuario, 7/12/2026): sí, los atajos de escritura, lo que falta de Calendario, Cante e
  Idiomas, y la pantalla Test; por ahora no, *Revisar* y compilar (primero quiere trabajar unos días y ver si hacen falta; compilar
  solo importa al final) ni las acciones del panel (con la libertad de la interfaz nueva hay que repensarlas). Los ajustes de la
  forma de trabajar con agentes irán en Ajustes › General, pero no se tocan hasta repensar de cero ese entorno.
- **Lo que falta del traslado gráfico** (inventario del 7/12/2026, a petición del usuario; sin Relaciones, que va aparte):
  - ~~Pantalla Test entera~~ (hecha el 7/12/2026, de prueba: §18).
  - ~~**Pestaña de atajos en Ajustes**~~ (hecha el 7/12/2026, de prueba: §19; los atajos, reunidos en `comandos.js`). Cuando la
    app guarde: guardarlos (¿en este Mac o comunes a todos?, decisión del usuario pendiente para entonces).
  - Editor: **Revisar** (LaTeX y PDF lado a lado y sincronizados por SyncTeX, PDF fijo hasta *Actualizar*: `REVISAR.md`; hoy solo
    hay el PDF al lado, sin sincronizar), **compilar** (botón, progreso, errores con su línea y páginas del cuerpo; hoy «compílalo en
    VS Code»), ~~los atajos de escritura y la hoja de Atajos~~ (hechos el 7/12/2026: §8, «Ayudas de escritura»); el tiempo restante y
    las páginas del cuerpo del tema abierto (la cabecera de Acciones del panel).
  - Un sitio para las **acciones** del panel (`acciones.js`): Compilar, Revisar, Notas del tema con Claude, Rehacer informes, Atajos
    (Nueva nota ya está en la barra del editor).
  - ~~Calendario: crear un calendario, librar días, estudiar el día libre, mover el cante, traer y mover temas~~ (hechos el
    7/12/2026, de prueba: §11, «Cambios de prueba»).
  - ~~Cante: la forma de onda y los trabajos en marcha (transcribir, identificar voces) con su progreso, en la cabecera~~ (hechos
    el 7/12/2026: la onda, de verdad, con la envoltura 0.6; los trabajos, de prueba, en el menú lateral: §12).
  - ~~Idiomas: grabar (oral, examen, clases), transcribir y corregir solo, como vista previa; crear y eliminar perfiles y clases~~
    (hechos el 7/12/2026, de prueba: §14, «Lo que se ve de prueba desde el 7/12/2026»).
  - Ajustes del panel que aún no tienen sitio: dónde se abre Claude, autoría automática, fusión al guardar, preámbulo plegado al
    abrir y qué acciones se ven (tienen sentido cuando la app guarde).
  - [Suposición] Buscar texto en todos los temas (hoy, la búsqueda de VS Code) y actualizar la propia app sin la tarea de VS Code.
  Lo que ata a VS Code y no es gráfico: guardar (con autoría y fusión: `AUTORIA.md`, `EDICION_SIMULTANEA.md`), compilar de verdad y
  dónde se trabaja con Claude Code (hoy, dentro de VS Code: decisión pendiente del usuario).
- **Mesa, cuadernos y Biblioteca** (plan del 7/12/2026, rehecho el 8/12/2026 con los comentarios del usuario; fases 1 y 2 hechas,
  de prueba, el 8/12/2026: §21):
  documento «Plan: Biblioteca, visor y esquemas — app TCEE» (claude.ai; enlace y resumen en `CONTEXTO.md`, Pendiente). Dos pestañas
  nuevas, iguales en el Mac y en el iPad: la Mesa (documento y cuaderno lado a lado, nativa, compartida con la app del iPad: PDFKit,
  PencilKit y PaperKit) y la Biblioteca (con el Archivero). Siete fases, cada una primero de prueba: la Mesa en el Mac, las marcas,
  los cuadernos y la pantalla partida, la app del iPad, la Biblioteca, el Archivero y el OCR por lotes (OCRmyPDF). Las marcas, en
  el propio PDF, como en Acrobat (8/12/2026); los cuadernos y el catálogo, en iCloud; en git, solo la app. El estilo, la paleta y
  los esbozos de cada pantalla están en el documento.
- Más adelante: consultas automáticas y aprendizaje sobre el historial.

## 11. Calendario (v0.2: verlo y su enlace con iCloud)

La segunda pantalla migrada (6/12/2026; la propuso el usuario: la usa a diario y desde ella se abre el tema del día). Enseña lo mismo
que la pestaña Calendario del Panel Oposición porque usa su misma lógica y sus mismos datos:
- **Lógica**: `main/extension/calendario.js` (reparto de los temas entre los días, `CALENDARIO.md` §6) y `progreso.js` (el tiempo
  que le falta a cada tema, que pesa en el reparto), cargados tal cual con `modulos.js`. Lo que en el panel hace `calendarioPanel.js`
  (que usa `fs`) está copiado en `calendario.js` de la app: la vista (días, tipos y estado de cada semana) y los errores de test por tema.
- **Datos**: `progreso/calendarios/*.json`, `progreso/equipos/*.json` (tu ritmo), `progreso/test/*.json` con `test/preguntas.json`
  (preguntas falladas), `main/config/programa_<n>.json` (etiquetas) y el `main.tex` y `.build/estado` de los temas de las semanas a
  la vista (para su tiempo restante). El calendario que se ve es el elegido en la dirección o el más reciente; si hay varios, un
  desplegable (el activo de VS Code está en su memoria interna y la app no lo ve).
- **Vista**: rejilla del mes de lunes a domingo; cada día de estudio con sus temas (solo el código y, si el tema se reparte entre
  días, el porcentaje de ese día; los títulos, a la derecha: v0.2, a petición del usuario) con el color de su bloque, como en Temas; días de cante con sus temas; días libres y
  librados; semanas alternas con un fondo distinto, la semana elegida resaltada y las trabajadas (cante pasado) atenuadas; hoy en el
  color de acento. Al lado, la semana elegida (bloque, cante, estado y sus temas en orden con el tiempo que les falta, cada uno abre el
  tema en el editor) y el día elegido (sus temas y partes). ‹ › y ← → cambian de mes, *Hoy* vuelve; Esc deja de elegir el día.
  Dirección: `#calendario?mes=2026-12&dia=2026-12-07`.
- **Lo que aún no hace**: crear o borrar calendarios, librar días, estudiar en el día libre, mover el cante, cambiar el orden o
  traer y mover temas. Los botones del día están y avisan de que eso sigue en VS Code hasta que la app guarde.
- **iCloud** (v0.2): el plan se publica en un calendario «TCEE» de iCloud y las citas de los demás calendarios se ven en los días
  (en gris, con el punto del color de su calendario: hasta tres y «N más») y en el día elegido. Cómo funciona: §13.
- **El icono de iCloud** (arriba, bajo el mes; 7/12/2026, a petición del usuario: «solo un icono de ajustes»; el ⚙ es el de la app,
  §16): dice cómo está la publicación («En iCloud, al día», «iCloud: cambios sin publicar» con un punto ámbar, «Actualizando iCloud…»,
  «iCloud: algo ha fallado» en rojo, «iCloud: solo tus citas» o «iCloud en pausa» si no se publica, «Sin permiso…») y **pulsarlo
  actualiza** (publica el plan si se publica y vuelve a leer las citas). Sin enlazar, *Enlazar con iCloud*. Al pasar por encima, el
  detalle (cuándo se actualizó y cada cuánto se hace solo).
- **Actualización automática** (7/12/2026): una o dos veces al día (*Actualizar solo*, en Ajustes; por defecto, dos). Al abrir el
  Calendario y cada 30 minutos con la ventana a la vista se mira si han pasado 24 o 12 horas desde la última; si es así, se publica.
  Sustituye a lo anterior (al abrir, si hacía más de 3 horas o el plan había cambiado). Que el plan cambió se sigue viendo en el
  icono («cambios sin publicar»), sin publicarlo por eso.
- **Ajustes del enlace** (v0.3, a petición del usuario: «seleccionar los calendarios que se muestran»; desde la 0.4, en la ventana de
  Ajustes, pestaña Calendario, §16). Filas: el estado del calendario «TCEE»; *Publicar el plan*; *Actualizar solo* (*Una vez al día*,
  *Dos veces al día*); *Ver calendarios*, un interruptor que, encendido, despliega debajo la lista de los calendarios del Mac
  agrupados por cuenta (iCloud, Exchange, Otros…), con su color, para marcar los que se ven (*Todos*, *Ninguno*) y una línea que dice
  cuántos se ven y confirma cada cambio («Ya no se ven en el Calendario las citas de «Trabajo».»: la rejilla queda detrás de la
  ventana y el cambio no se veía); y *Dejar de enlazar*. «TCEE» no sale en la lista (sus días ya están en la rejilla). Se aplica al
  momento (se filtra en la página por el calendario de cada cita) y se recuerda en este Mac (`App.guardado`, clave `icloud`:
  `publicar`, `verCitas`, `ocultos`, `frecuencia`). Se quitaron el botón *Actualizar ahora* (lo hace el icono) y el segundo
  interruptor de las citas (7/12/2026). Lo ya publicado se queda en iCloud. Con una app anterior a la 0.3, la lista pide reinstalar.
- Medido en Chromium con el calendario real (18 semanas): ~1 s en abrirse.
- **Cambios de prueba** (7/12/2026, a petición del usuario; los de `calendarioPanel.js`, con `calendario.js` y `afinidad.js` del panel
  cargados tal cual, reglas en `CALENDARIO.md` §2 y §7): bajo el resumen, *Nuevo calendario*, *Reorganizar semanas por venir* y
  *Eliminar calendario* (estos dos, con confirmación). Al elegir un día de estudio: librarlo de tres maneras (*Repartir sus temas en la
  semana*, *Pasarlos a la semana siguiente*, *Recolocarlos donde mejor encajen*); en uno libre o librado, *Estudiar este día*; en
  cualquiera que no sea de cante, *Cantar aquí la semana N* y *Retrasar aquí el cante de la semana N−1*. En la semana, al pasar por
  encima de cada tema: ↑ ↓ (orden de estudio) y *Mover* (a la semana siguiente o donde mejor encaje); y *Traer un tema a esta semana*
  (los tres que mejor encajan, o cualquiera de las semanas por venir). Con dos o más semanas por venir sobrecargadas, la
  recomendación de ampliar con sus dos opciones. *Nuevo calendario* abre un formulario encima (nombre, temas por semana, primer
  cante, día libre, temático, correlativo o aleatorio, intercalar A y B, empezar por lo básico, un tema o uno al azar) con *Vista
  previa* y *Otra variante* (otra semilla), y *Crear calendario*.
  - DE PRUEBA: cada cambio se hace sobre una copia en memoria del calendario (si algo falla, no queda a medias); el fichero de
    `progreso/calendarios` no cambia y iCloud solo publica los calendarios de verdad. Lo dice una línea bajo los botones, con
    *Deshacer los cambios* (o *Quitarlo*, en uno creado aquí, que sale en la lista como «(de prueba)»). Se pierde al cerrar la app.
  - La afinidad (traer, recolocar, ampliar, reorganizar y el modo temático) necesita el texto de todos los temas del ejercicio: la
    primera vez se leen los 90 y se calcula (unos segundos; lo dice la pantalla), y queda para toda la sesión. Lo demás solo
    necesita los minutos que faltan de los temas del calendario.
  - Prueba: `ver_calendario_cambios.js` (§9).

## 12. Cante (v0.1: ver y escuchar; v0.2: el resto del gadget, de prueba; 7/12/2026: forma de onda y trabajos en marcha)

La tercera pantalla migrada (6/12/2026; el usuario eligió «ver y escuchar»: grabar, adjuntar, transcribir, marcar tramos, voces y
guardar siguen en el Panel Oposición de VS Code). Mismas reglas que el panel (`CANTE.md` §5-8), copiadas de `media/cante.js`
(`normalizar`, `restar`, `calcular`, `palabrasDe`, `tipoEn`, `hablanteEn`):
- **Historial** (a la izquierda, fijo al desplazar, con *Nuevo* encima y su propia barra de desplazamiento; 7/12/2026, a petición
  del usuario): del más reciente al más antiguo, con código, fecha, título, duración real (✂ si
  hay tramos; en rojo si pasa del objetivo) frente al objetivo, palabras por minuto de la exposición, 🔒 si está guardado y el
  estado si no está transcrito. Lee `progreso/cantes/*.json` de tres en tres y no vuelve a leer las fichas que no han cambiado
  (fecha de `/lista`).
- **El cante elegido**: código, título, fecha y datos (exposición frente al audio entero, diferencia con el objetivo, palabras por
  minuto, si es adjuntado); el reproductor, fijo arriba al leer: escuchar o pausa (espacio), tiempo, −10 s, −2 s, +2 s, +10 s
  (← → y, con ⇧, de 10 en 10 s), velocidad 1×, 1,25×, 1,5× y 2× (se recuerda); la **línea del tiempo** con la exposición, el
  material complementario y lo descartado y, debajo, quién habla (un color por voz): pulsar lleva a ese punto y, sin soltar, se
  arrastra; al pasar por encima dice el instante. Las voces con su nombre y su tiempo.
- **La transcripción**, en Charter: párrafos de un minuto aproximadamente, del mismo tipo y de la misma voz, con su marca de tiempo al
  margen (pulsarla suena desde ahí). Pulsar una palabra la hace sonar; la que suena se resalta y la vista la sigue mientras se escucha,
  salvo si se acaba de desplazar el texto a mano (4 s). Lo guardado (🔒) enseña solo la exposición, como el panel; lo no guardado,
  también el material complementario y lo descartado (raya ámbar o gris; el tipo se dice al empezar cada tramo).
- **El audio** lo sirve la envoltura (`tcee://tcee/audio/<fichero>`, §3): el de la ficha o su `.m4a` (los WAV se comprimen al
  transcribir). La app pide antes sus dos primeros bytes para saber si está: si no está en este Mac, lo dice (los audios no se
  sincronizan por GitHub) y el texto se puede leer igual; si iCloud lo está bajando, vuelve a probar cada 4 s (hasta 20 veces); con
  una app anterior a la 0.2, pide reinstalarla. Si WebKit no pudiera reproducirlo desde la envoltura, se trae entero y se reproduce
  desde la memoria. El reproductor vive fuera de la página (repintar no corta el audio) y se para al salir de la sección.
- La forma de onda, en la línea del tiempo: desde la envoltura 0.6 (ver «Forma de onda», al final de este apartado).
- Dirección: `#cante?id=2026-12-04_1107_3.A.39`. Medido en Chromium con tres cantes reales: ~0,4 s en abrirse.
- **Sin saltos** (7/12/2026, lo señaló el usuario: al pulsar un cante, la pestaña se deslizaba hacia abajo y escondía el título y el
  botón): elegir un cante no mueve la página; solo con la ventana estrecha (≤ 980 px, el cante debajo de la lista) se lleva el cante
  a la vista. `ver_cante.js` lo comprueba.

**v0.2 (7/12/2026; el usuario: «implementar el resto de configuraciones del gadget de VS Code para ver el estilo que tendrían»).**
Todo lo del panel que faltaba, **de prueba**: funciona en la memoria de la página y no se guarda nada (la app solo lee). Un cante
con cambios lleva el aviso «Cambios de prueba: no se guardan» con *Deshacer los cambios* y la etiqueta «cambios» en el historial;
uno creado aquí, «prueba» (y *Quitarlo*). Lo que vuelve a quedar igual que en la carpeta deja de ser de prueba. Se pierde al recargar.
- **Nuevo** (el botón encima de la lista; antes, *Nuevo cante* en el lateral): Tema (el tema abierto en el editor de la app, la semana en curso del calendario de
  vueltas más reciente y todos por ejercicio y parte; se recuerda el último), tiempo objetivo y micrófono. *Empezar cante* enseña la
  pantalla de grabación (cronómetro grande, barra del objetivo con lo que queda o lo que pasa, nivel del micrófono **simulado**,
  ■ Terminar y Descartar con confirmación), pero no graba: la app no usa el micrófono (no tiene el permiso). *Terminar* deja un
  cante de prueba pendiente de transcribir. *Adjuntar audio* abre el panel de macOS (0.3) para elegir uno o varios audios o vídeos:
  lista con su duración (la lee el reproductor de la página), tamaño y fecha, ↑ ↓ ✕ para ordenar y quitar, *Fecha del cante* (la
  del audio más antiguo), *Añadir más* y *Juntar y crear el cante*. Con un solo audio, el cante de prueba se escucha desde la memoria;
  con varios, juntarlos (ffmpeg) sigue en VS Code. Los ficheros elegidos no se tocan.
- **Sin guardar** (o tras *Editar* uno guardado; *Guardar* lo vuelve a bloquear y enseña solo la exposición): debajo del reproductor,
  ⟦ *Inicio de la exposición aquí*, *Fin de la exposición aquí* ⟧ y ✂ *Descartar desde aquí* → *Fin del descarte aquí* (el tramo en
  curso se ve rayado en la línea; *Cancelar el descarte* o Esc), el resumen (exposición, reales, complementario, descartado) con
  *Quitar la exposición* y la lista de descartes con *quitar*. Los bordes de la exposición se arrastran en la línea del tiempo.
- **El texto**, sin guardar: pulsar una palabra la elige y lleva el audio a ella (sin hacerlo sonar); arrastrar o ⇧ + clic amplía la
  selección (propia, palabra a palabra; cerca del borde, el texto se desplaza solo). La barra de la selección (fija arriba, con el
  reproductor, y de alto fijo para que el texto no se mueva bajo el ratón) dice cuántas palabras y de cuándo a cuándo y ofrece
  *Exposición = selección*, *Descartar selección*, la voz de esas palabras y *Quitar selección* (Esc). Doble clic corrige la palabra
  (vacío la borra; si aparece más veces, *Cambiar también las otras N apariciones*; Intro cambia, Esc cancela); en los cantes
  transcritos sin el instante de cada palabra, la frase entera. Donde empieza una marca, su etiqueta lleva un ✕ para quitarla.
- **Voces**: la etiqueta de cada intervención abre la lista de voces (con *Otra voz*) para esa intervención entera; los nombres se
  cambian en la leyenda. *Identificar voces* y *Transcribir*, de prueba desde el 7/12/2026 (ver «Trabajos en marcha», abajo).
- **Eliminar** pide confirmación en la página y deja *Deshacer* en un aviso abajo (el de la carpeta no se toca).
- Las reglas de los tramos y las voces son las del panel (`normalizar`, `asignarVoz`…, `CANTE.md` §5-8); el formulario guarda en
  `App.guardado` el tema y el objetivo (`canteNuevo`).

**Forma de onda (7/12/2026; la calcula la envoltura 0.6).** Como la del panel (`CANTE.md` §6): el sonido más alto de cada 0,1 s,
de 0 a 100 (100 = el más alto del audio). La página la pide por el puente (op `onda`, `{fichero}` → `{onda, paso: 0.1}`) para el audio
que suena, solo si es de la carpeta de los cantes (los de prueba no la tienen), una vez por audio mientras la página siga abierta; la
envoltura (clase `OndaAudio`) lee el audio con AVFoundation a trozos de 10 s (sin cargarlo entero; con dos canales, el más alto) y
guarda lo calculado mientras la app siga abierta, por ruta, tamaño y fecha. El panel lo hace con ffmpeg (mono a 8 kHz): las dos
ondas se parecen pero no son idénticas.
- Se dibuja en un lienzo dentro de la pista: barras de 2 px con 1 px de hueco, cada una del color del tramo en que cae (exposición
  verde, material complementario ámbar, descartado gris), sobre los tramos de siempre, más suaves. Se vuelve a dibujar al cambiar los
  tramos (también mientras se arrastra un borde), el ancho (ventana, menú) o el modo claro u oscuro.
- La pista crece de 18 a 42 px (la línea, de 30 a 54) y **el sitio se reserva desde que se abre el cante**, aunque la onda tarde o no
  llegue: la página no se mueve. Si tarda más de 0,6 s, «Leyendo el audio para dibujar la forma de onda…».
- Con una app anterior a la 0.6, en la pista: hay que actualizarla (tarea *Instalar o actualizar la app TCEE*). Si el audio no se
  puede leer, lo dice. Fuera de la app (pruebas, navegador), la línea de siempre, sin onda.

**Trabajos en marcha (7/12/2026, de prueba: `trabajos.js`).** Transcribir e identificar voces, con las reglas del panel
(`CANTE.md` §8 y §10, `extension/cante.js`): una transcripción cada vez y las demás en cola; una identificación de voces cada vez;
mientras se identifican voces, la transcripción espera; mientras se transcribe, no se identifican voces (el botón, apagado, dice
por qué); *Cancelar* para la transcripción en curso y vacía la cola; eliminar un cante lo quita de la cola o para lo suyo. **La app
todavía no lanza whisper ni la identificación de voces**: el avance se simula (12 a 40 s la transcripción y 8 a 25 s las voces,
según lo que dura el audio) y al terminar no cambia nada (el aviso lo dice).
- **En el Cante**: *Transcribir* (pendiente o con error) y *Volver a transcribir con precisión por palabra* (los transcritos sin el
  instante de cada palabra) abren la tarjeta del avance (*Transcribiendo… N %*, barra, *Después: N más*, *Cancelar*) o la de la cola
  (*En cola para transcribir*, por qué espera, *Quitar de la cola*); *Identificar voces* y *Volver a identificar* llevan al lado el
  número de voces (automático, 2, 3 o 4; se recuerda en `canteNVoces`, como el panel) y, mientras, *Identificando voces… N %*.
  *Guardar* espera a que termine la transcripción. En el historial, la etiqueta *transcribiendo N %*, *en cola* o *voces N %*.
- **En todas las secciones**: en el menú lateral, encima de GitHub, una tarjeta con un anillo de avance, qué se hace, el tema y el
  porcentaje, y *+N en cola* (pulsarla abre ese cante); con el menú oculto, una barrita en el botón del menú. Al terminar o
  cancelar, un aviso abajo a la derecha (los de cada pantalla van abajo en el centro), con *Ver* si ese cante no está a la vista;
  se va solo a los 10 s.
- Solo cambian los trozos que dependen de los trabajos (botones, tarjeta, voces, aviso de las frases y la lista): el texto, la
  selección y lo que se esté escribiendo no se tocan. Las pruebas aceleran el avance con `window.TCEE_PRUEBA_RAPIDEZ`.

## 13. Puente con macOS: el Calendario y iCloud (v0.2)

(Desde la 0.4, el mismo puente lleva también git: §15; desde la 0.6, la forma de onda de un audio del cante, op `onda`: §12; desde la
0.7, el atajo de tres órdenes del menú, op `menuAtajos`: §19.)

Lo que una página no puede hacer sola lo hace la envoltura. La página manda `{op, id, …}` por `window.webkit.messageHandlers.tcee`
(`Nativo.pedir`, `nativo.js`) y la envoltura contesta llamando a `window.Nativo.respuesta({id, ok, …})` (clase `Puente` de
`TCEE.swift`). Fuera de la app (pruebas, navegador) no hay puente y la página no enseña nada de esto. Operaciones (clase
`CalendarioMac`, con EventKit):

| op | Hace |
|---|---|
| `estado` | `{permiso, calendario}`; permiso: `sin-pedir`, `concedido`, `denegado`, `restringido` o `solo-escritura`. |
| `permiso` | Pide acceso completo al Calendario (`requestFullAccessToEvents` desde macOS 14; `requestAccess` antes). El Mac enseña su aviso la primera vez; después, se cambia en Ajustes. |
| `publicar` | `{nombre: 'TCEE', desde, hasta, eventos: [{dia, titulo, notas}]}`: busca el calendario de la app (el guardado en `UserDefaults`; si no, uno llamado «TCEE» que se pueda cambiar) o lo crea en la cuenta de iCloud, en carmesí. Entre `desde` y `hasta`, crea los que faltan, cambia los distintos y borra los de la app que ya no tocan (y los repetidos), con un solo `commit`. Solo toca sus eventos: los que llevan la dirección `tcee://calendario/<día>` o la frase «Lo pone al día la app TCEE» en las notas. |
| `citas` | `{desde, hasta}` → las citas de todos los demás calendarios, sin las canceladas: `{titulo, dia, diaFin, hora, horaFin, todoElDia, calendario, calendarioId, color}` (hasta 3.000; `calendarioId` desde la 0.3). |
| `calendarios` | (0.3) Los calendarios de eventos del Mac: `{id, titulo, fuente, color, propio}` (`fuente`: la cuenta; `propio`: el «TCEE» de la app). Para los ajustes del enlace. |
| `ajustes` | Abre *Ajustes del Sistema › Privacidad y seguridad › Calendarios*. |

Lado de la página (`calendario.js`):
- **Enlazar**: botón *Enlazar con iCloud* a la derecha del resumen; antes de pedir permiso explica qué hará (un calendario «TCEE»
  con un evento de día entero por día de estudio y por cante, desde hoy, que se mantiene al día; tus citas aquí; no cambia tus otros
  calendarios). Enlazado: «En iCloud, al día» (al pasar por encima, cuántos días y cuándo), *Actualizar* y *Dejar de enlazar* (deja
  de actualizarse; el calendario sigue en iCloud y se borra, si se quiere, en la app Calendario). Sin permiso: *Abrir Ajustes*.
  Se recuerda en este Mac (`App.guardado`, clave `icloud`).
- **Qué se publica**: el calendario de vueltas en curso (si hay varios, el más reciente; si ninguno está en curso, el próximo), **desde
  hoy** (los días pasados no se tocan) hasta su último cante, con el mismo reparto que se ve (`vista`, con el tiempo que le falta a
  cada tema de esas semanas). Día de estudio: «Estudio: A.16 · A.17 (67 %)»; día de cante: «Cante, semana 10: A.16 · A.17 · B.36…»;
  en las notas, cada tema con su título y su parte, el calendario, la semana y su bloque. Los días libres y librados no llevan evento.
  La ventana que se limpia llega al menos a un año (por si un plan anterior iba más lejos).
- **Cuándo**: al abrir el Calendario y, si la app lleva más de tres horas sin publicar, a los 8 s de abrirla. Solo se manda si el
  plan ha cambiado (firma de los eventos) o si hace más de 12 horas; *Actualizar* lo fuerza. La envoltura solo cambia lo distinto.
- **Citas**: las del mes a la vista, al abrirlo y cada vez que se cambia de mes (se vuelven a pedir pasados dos minutos). Un día
  sin plan pero con citas también se puede elegir.
- [Probable] Los eventos de iCloud guardan la dirección `tcee://…` (Calendario la enseña como URL del evento); si algún servidor la
  quitara, la frase de las notas sigue identificándolos.

## 14. Idiomas (v0.1 y v0.2, 7/12/2026: la academia del panel, de prueba; después, grabar, transcribir y corregir como vista previa)

A petición del usuario («vamos a implementar también la pestaña de idiomas»). Es la pestaña Idiomas del Panel Oposición
(`IDIOMAS.md`) con el aire de la app, leyendo lo mismo y con la misma lógica:
- **Lógica**: `main/extension/idiomas.js` (corrección, elección de ejercicios, repaso con ts-fsrs, nivel estimado, recomendaciones,
  compromisos), `idiomasTextos.js` (recortar un texto por párrafos, extensión del resumen, fragmentos copiados) y la tabla de textos
  de la interfaz `media/i18n-idiomas.js`, cargados tal cual con `modulos.js` (también `lib/ts-fsrs.cjs`). `idiomasTextos.js` usa
  lookbehind: si el WebKit no lo entiende (§5), la pantalla usa una copia de esas tres reglas. Lo que en el panel hace
  `idiomasPanel.js` con `fs` (paquete, perfil, empezar, responder, terminar) está copiado en `app/ui/js/idiomas.js`.
- **Motor del diccionario y los verbos** (v0.2): `idiomasPanel.js` se carga tal cual con un `fs` de solo lectura en memoria
  (`FSV` en `idiomas.js`): antes de cada llamada se traen por `/datos` los ficheros que lee (`<l>/diccionario.json`; con la interfaz
  en la lengua estudiada, también `<l>/definiciones.json`, de 6 a 11 MB; `fr/verbos.json` y `fr/conjugacion/`); el perfil y lo
  practicado de los verbos se le dan como están en memoria, con los cambios de prueba. Solo se llaman funciones que leen (`buscar`,
  `definirConLema`, `verbosInicio`, `verbosBuscar`, `verbosSesion`); lo que el panel guarda se hace en las partes, en memoria. La
  primera búsqueda de cada lengua prepara los índices y ocupa la página uno o dos segundos (medido en Chromium: 0,8 s en inglés y
  1,9 s en francés con las definiciones); el cajón la adelanta al abrirse, con un aviso.
- **Partes** (v0.2): `idiomasPersonal.js`, `idiomasVerbos.js` e `idiomasExpresion.js`; cada una recibe de `idiomas.js` lo que usa
  (`contexto()`) y le devuelve sus vistas, sus clics y teclas, su «Deshacer» y su Esc. Sus textos propios van con `A.textos`.
- **Datos**: el paquete `TCEE/idiomas/<l>/` (materias, títulos, fichas, textos; con la interfaz en la lengua estudiada, la copia
  traducida de `<l>/lengua/` si existe) y el perfil `TCEE/idiomas-<nombre>/` (perfil, materias, errores, sesiones, anotaciones,
  diccionario, textos, verbos practicados, escritos, grabaciones del oral y clases). Con varios perfiles, se elige en Ajustes (se
  recuerda en este Mac).
- **Lengua de la interfaz**: la del perfil («Idioma del panel»: la estudiada o castellano), con la misma tabla que el panel; lo que
  solo tiene la app lleva sus traducciones en `APP_TR` (inglés y francés; las de cada parte, con `A.textos`). Desde la v0.2 se
  cambia en Ajustes › *Idioma del panel*, de prueba (el ⚙ de la v0.1 con *Interfaz en castellano* ya no está).
- **Inicio**: el idioma (Inglés · Francés, en la dirección: `#idiomas?l=fr`), el perfil con sus niveles, los
  compromisos, los avisos del nivel estimado (*Cambiar mi nivel*, de prueba); a la izquierda, *Empezar sesión* (seis destrezas y
  Repaso, Al azar, Examen), la barra de los verbos (francés), el cuaderno de errores (barra, *Repasar los errores*, detalle por ficha
  con *Practicar* y *quitar*), Mi diccionario y Libreta con sus recuentos y las últimas sesiones; a la derecha, el bloque (Gramática, Léxico, Fonética,
  Destrezas, Todas), los niveles A1–C2 (con la parte dominada; ● el tuyo; ← → los cambian), *Biblioteca*, *Clases* y las tarjetas
  con los roscos de Avance y Dominio. Color de nivel en tarjetas, fichas y textos (de A1, verde, a C2, ciruela).
- **Ficha** (`#idiomas?ficha=fr.g.adjetivos`): De qué trata (con Qué es · Por qué importa · Cuándo se usa), Reglas y claves,
  Ejemplos (🔊 con la voz del sistema; traducción tras «ES» con la interfaz en la lengua estudiada), Errores típicos de
  hispanohablantes y Material complementario (con las fichas relacionadas y los enlaces para conjugar y escuchar).
- **Práctica** (Gramática, Léxico, Repaso, Al azar, Errores, una ficha): la ficha a la izquierda, plegable, y el ejercicio; la
  respuesta siempre escrita; Intro corrige y pasa; la corrección ampliada del panel (tu respuesta frente a la buena con lo que sobra
  en rojo, la frase completa con 🔊 y su traducción, por qué, la regla aplicada, todas las opciones y el vocabulario). Al terminar,
  lo que guardaría el panel (registro de la ficha, repaso con ts-fsrs, cuaderno de errores, línea de sesión) se hace **en memoria**:
  se ve en el inicio (tarjetas, cuaderno, últimas sesiones) con el aviso «Cambios de prueba…» y *Deshacer*.
- **Clases** (`#idiomas?vista=clases`, `#idiomas?clase=<id>`): lista del idioma y cada clase con su audio (la envoltura lo sirve
  por trozos desde `/datos`, §3; mismos mandos y línea del tiempo que el Cante, con las voces), la transcripción palabra a palabra
  (párrafos por voz y minuto, marca de tiempo para oír desde ahí, pulsar una palabra la hace sonar, la que suena se resalta y la vista
  la sigue), las notas (de prueba), los ficheros (texto, imagen o PDF, a la vista) y *Guardar*/*Editar*/*Recuperar audio* (de
  prueba). Grabar, subir audio, transcribir e identificar voces, y crear y eliminar clases: vista previa desde el 7/12/2026 (abajo);
  corregir la transcripción (doble clic en una palabra) sigue en VS Code.
- **Biblioteca** (`#idiomas?vista=biblioteca&modo=lectura|escucha`): *Te propongo* (la misma regla que el panel), filtros de nivel,
  tema, tipo y hechos, y las tarjetas de los textos con lo hecho. Un texto: longitud y actividades; **Comprensión lectora**: lectura
  (con 🔊 *Escucharlo*), notas, resumen con el contador frente a la extensión recomendada y *Comparar con el resumen modelo* (el
  modelo, si es el texto entero, y lo copiado del texto: cinco palabras seguidas o más), preguntas (verdadero/falso y elegir se corrigen
  al pulsar; vocabulario, con las reglas de las fichas; la respuesta breve, autoevaluada frente a la modelo) y el resultado (resumen,
  texto, vocabulario, preguntas del tribunal). **Comprensión auditiva**: la voz del sistema (`speechSynthesis`, la mejor voz en-GB o
  fr-FR del Mac) lee el texto frase a frase sin verlo, con pausa, frase anterior y velocidad. La corrección del resumen (LanguageTool
  y el modelo local) y la voz neuronal de Piper siguen en VS Code (*Corregir mi resumen* enseña sus pasos desde el 7/12/2026:
  abajo). Lo hecho queda en memoria, de prueba.
- **Subrayados y notas** (v0.2): en la ficha y en la de la práctica, como en el panel: seleccionar un texto saca la barra (cuatro
  colores, *Nota*, 📖 añadir a Mi diccionario, 🔎 buscar); pulsar un subrayado, cambiar el color, ver la nota o quitarlo; «＋ nota»
  al final de cada sección y la nota general. Van a `PR.anotaciones` (de prueba) y se ven en las tarjetas (📝) y en la Libreta.
- **Mi diccionario** (`#idiomas?vista=diccionario`, v0.2): vocabulario por campo semántico y estructuras por ficha, filtro, editar,
  borrar y *Añadir a mano*. El diálogo de alta trae la definición del diccionario del paquete (fija; si es una forma conjugada, la de
  su forma base, «Del diccionario, como … (forma base)»), el tipo y el campo (por defecto, la ficha abierta). Seleccionar un texto
  en cualquier parte (un texto de la biblioteca, una corrección…) ofrece añadirlo o buscarlo.
- **Cajón del diccionario** (v0.2): a la derecha, en todas las vistas de Idiomas (plegado, una pestaña «📚 Diccionario»): lengua →
  castellano, castellano → lengua y *Por significado* (describir en castellano), con la categoría, la pronunciación, 🔊, la
  traducción (con la interfaz en la lengua estudiada, primero la definición en esa lengua) y «＋» para Mi diccionario. Abierto, la
  sección deja su sitio (más de 1100 px de ancho). Recuerda si estaba abierto y el modo.
- **Libreta** (`#idiomas?vista=libreta`, v0.2): por ficha, cada subrayado con su contexto (en una tabla, la fila con sus columnas;
  en una lista, el punto; en un texto, la frase) y cada nota; también las de las fichas de conjugación.
- **Ajustes** (v0.2; desde la 0.4, en la ventana de Ajustes, pestaña Idiomas, §16: la dirección antigua `#idiomas?vista=ajustes` lleva
  al inicio con la ventana abierta; sin ⚙ en el inicio): perfil (cambiar de perfil si hay varios; crear y eliminar, de prueba
  desde el 7/12/2026: abajo), nivel orientativo, idioma del panel (la lengua estudiada o castellano: toda la pantalla cambia), ejercicios por
  sesión, compromisos (añadir, quitar, cada día, cada semana o cada varias, días concretos, minutos) y medios. *Guardar ajustes*
  cambia el perfil en memoria (de prueba, con «Deshacer» en la pantalla) y, si Idiomas está a la vista, la repinta; *Descartar
  cambios* vuelve a lo guardado. Las herramientas locales son del panel.
- **Practica los verbos** (`#idiomas?l=fr&vista=verbos`, v0.2): a la izquierda, las fichas de conjugación (grupos, irregulares y
  compuestos, con sus verbos modelo y los modos en color; se pueden subrayar) y, a la derecha, el entrenador: grupos, solo
  frecuentes, tiempos (básicos, todos, ninguno), verbos elegidos con el buscador (o 3 al azar), *Tabla* (seis personas) o *Mezcla*
  (una forma), *Lo que más fallo*; la ronda con el teclado de acentos, Intro de casilla en casilla, ≈ si solo fallan los acentos, la
  ficha que sigue al verbo, y el resultado. Lo practicado cuenta ya (en memoria) para los verbos flojos.
- **Expresión escrita** (`#idiomas?vista=escritura`, v0.2): tareas del paquete (filtros de nivel y tipo), tus escritos (los del
  perfil y los de prueba) y los resúmenes, que se hacen en la biblioteca. Una tarea: enunciado, contador frente a la extensión,
  estructura, expresiones útiles y el banco de expresiones; *Corregir* (desde el 7/12/2026, con sus pasos: abajo) la deja de prueba
  y abre su valoración. Un
  escrito: tu texto (lo copiado del texto, en morado; los errores de LanguageTool si vienen de VS Code), la rúbrica de cinco
  criterios que valoras tú (*Guardar mi valoración*: la nota sobre 10, como `notaRubrica`), las ideas del texto y el texto o el
  resumen modelo. La corrección automática sigue en VS Code.
- **Expresión oral** (`#idiomas?vista=oral`, v0.2): preguntas del tribunal (las de tu nivel o una más, barajadas; te las lee la voz
  del Mac, *Repetir*, *Ver la pregunta escrita*, *Pista*, un reloj por pregunta), exponer un texto (10 minutos de preparación con
  guion y cuenta atrás, después *Exponer* con su reloj) y leer en voz alta (con *Escuchar cómo suena*), cada uno con el grabador de
  prueba desde el 7/12/2026 (abajo); el oral cuenta como una sesión de prueba. *Mis grabaciones* enseña las hechas en VS Code
  (cifras, audio y transcripción) y las de prueba.
- **Examen** (`#idiomas?vista=examen`, v0.2): elegir los dos textos (o los propuestos) y la versión corta; los ocho pasos con el reloj
  de cada uno (avisa al pasarse, nunca corta): la escucha una sola vez con la voz del Mac y notas, el resumen con contador, la
  preparación, lectura, exposición y tu escrito (con el grabador de prueba desde el 7/12/2026), el tribunal (cuatro preguntas, la mitad sobre el texto) y el informe:
  extensión, tiempo de cada paso, tu resumen con lo copiado, la rúbrica y las ideas que valoras tú, el resumen modelo y las
  preguntas. *Terminar* lo deja como sesión de prueba con su nota. *Salir* pregunta antes (en la página: la envoltura no enseña los
  `confirm()`).
- **Siguen en VS Code**: todo lo que de verdad graba, transcribe, corrige o crea: grabar con el micrófono, transcribir (whisper) e
  identificar voces (sherpa-onnx), la corrección automática (LanguageTool y el modelo local), la voz de Piper, corregir la
  transcripción de una clase y crear o eliminar perfiles y clases en la carpeta. En la app, desde el 7/12/2026, todo eso salvo
  Piper y corregir la transcripción se ve como vista previa (lo que sigue).
- **Lo que se ve de prueba desde el 7/12/2026** (a petición del usuario: «la vista previa de grabar, transcribir y corregir solo, y
  crear y eliminar perfiles y clases»). Todo en memoria: nada se graba, nada se transcribe, nada se guarda. **De verdad** solo hay
  tres cosas: los controles objetivos del resumen y del escrito (lo copiado del texto y el resumen fuera de tema → nota 0, con
  `controlResumen` y `ajustarResumen` de `idiomasTextos.js`, cargado tal cual), escuchar un audio subido (desde la memoria) y ver un
  fichero añadido.
  - **Perfiles** (Ajustes › Idiomas, en castellano): *＋ Nuevo perfil* con el formulario del panel (nombre, segundo idioma, niveles,
    compromisos; no repite el nombre de otro) crea uno de prueba, que pasa a ser el elegido («(de prueba)» en el selector; Idiomas lo
    dice en su banda, con *Ajustes*). *Eliminar este perfil* pregunta antes: el de prueba se quita; el de la carpeta sale de la lista
    (la carpeta no se toca) y *Deshacer* lo devuelve. Sin ningún perfil, Ajustes enseña el formulario e Idiomas ofrece *Crear un
    perfil de prueba*, en castellano. El perfil nuevo se lee antes de soltar el anterior (lo que se esté pintando termina con este) y
    la ventana de Ajustes ya no se cierra cuando Idiomas se repinta (§16).
  - **Clases**: *Nueva clase* (tema, profesor y fecha; el nombre de la carpeta, como el del panel: `AAAA-MM-DD_HHMM_<l>-<tema>`) se
    abre para editarla; *Eliminar* pregunta antes (la de la carpeta sale de la lista, con *Deshacer*; la nueva desaparece). En la
    columna derecha, al editar: *Grabar con el Mac* (reloj y nivel simulados; queda un audio de prueba sin sonido), *Subir audio*
    (con su duración; se escucha), quitar un audio, *Transcribir* (con su idioma) e *Identificar voces* (con el n.º de voces), con
    su avance en la clase y en el menú (`trabajos.js`, §12; mismas reglas: una transcripción a la vez, con cola), *Cancelar* y
    *Añadir ficheros* (se ven). La transcripción y las voces no cambian.
  - **Oral**: el grabador al lado del tribunal, la exposición y la lectura: *Empezar a grabar* (reloj y nivel simulados), *Terminar*
    o *Descartar*, *Corregir* (transcribiendo, con su avance, como un trabajo más) → *Corregida (de prueba)*, sin contenido;
    *Escucharla*, desactivado (no hay sonido); *Grabar otra vez*. Pasar de pregunta o salir con la grabación en marcha la termina
    (no se pierde). Las grabaciones de prueba salen en *Mis grabaciones* con su estado y, sin corregir, con *Corregir*.
  - **Examen**: se graba en cada paso oral (lectura, exposición, tu resumen, tribunal; el tiempo de cada paso dice «grabado (de
    prueba)»); en el informe, las grabaciones y *Corregir*, que las transcribe una tras otra, y el resumen con los controles
    objetivos de verdad.
  - **Escritura y biblioteca**: *Corregir* (en un escrito) y *Corregir mi resumen* (en un texto de la biblioteca) enseñan sus pasos
    (LanguageTool, el modelo local; no se llaman) y pasan los controles objetivos de verdad; al terminar, lo dicen (LanguageTool y el
    modelo siguen en VS Code: valóralo tú con la rúbrica) y el resumen deja un escrito de prueba con el enlace para valorarlo.
  - Cada fila y el grabador llevan su estado en la página (`data-estado`, `data-fase`) para las pruebas, que así no dependen de la
    lengua de la interfaz (prueba: `ver_idiomas_prueba.js`, §9).
- Teclas: Esc vuelve atrás (ficha, clases, biblioteca, resultado, Mi diccionario, Libreta, verbos, escritura, oral → inicio;
  clase → clases; un escrito → la escritura) salvo si se perdería algo (una ronda de verbos, un texto a medio escribir, el examen);
  con la barra de subrayar a la vista, Esc la quita. En una clase, espacio y ← → (5 s; con ⇧, 10 s). Al salir de la sección se para
  el audio y la voz, y el cajón se esconde.
- Medido en Chromium con el paquete real y el perfil de prueba: ~0,5–0,9 s en abrir el inicio (lee las fichas de la lengua para sus
  datos y las guarda para abrirlas al momento).

## 15. GitHub (0.4, 7/12/2026)

A petición del usuario: ver desde la app si lo suyo está en GitHub y sincronizar sin VS Code. Decisiones suyas (7/12/2026):
*Ver y sincronizar* (el botón *Sincronizar* ejecuta el mismo script que la tarea de VS Code; es lo primero que la app escribe en la
carpeta TCEE) y **tres colores**: verde, todo subido y bajado; ámbar, hay cambios por subir o por bajar; rojo, GitHub no responde o no
reconoce la sesión. Gris: comprobando, o la app instalada es anterior a la 0.4. Se descartó «conectado / no conectado» porque
«conectado» solo dice que GitHub responde, no que el trabajo esté subido: se vería verde con días de cambios sin subir.

**Envoltura** (clase `GitMac` de `TCEE.swift`): el git del Mac (`/usr/bin/git`) en segundo plano, con `GIT_TERMINAL_PROMPT=0` (sin
sesión guardada, falla en vez de quedarse esperando una contraseña), `GIT_OPTIONAL_LOCKS=0` (`git status` sin tocar el índice: no choca
con VS Code ni con la autoría) y el `PATH` de la Terminal (Homebrew primero). Nunca pide ni guarda contraseñas: usa las del llavero.
Repositorios: `main`, `temario`, `progreso`, `test` e `idiomas` (las carpetas de TCEE que tengan `.git`).

| op | Hace |
|---|---|
| `info` | `{version, raiz}`: la versión de la app (la de `Info.plist`) y la carpeta TCEE. |
| `gitEstado` | Sin red, por repositorio: `git status --porcelain=v2 --branch` → `{nombre, existe, rama, cabeza, arriba, porSubir, porBajar, sinGuardar, url, ultimo}` (`porSubir`/`porBajar`: frente a lo último que se bajó; `ultimo`: fecha del último guardado). Y `usuario` (`git config --global user.name`). |
| `gitRemoto` | Con red, los cinco a la vez: `git ls-remote origin` de la rama, sin bajar nada, frente al `HEAD` de aquí → `{nombre, conectado, error?, remoto, porSubir, porBajar}` (`porBajar`: GitHub tiene algo que aquí no está; `porSubir: -1`, no se sabe). |
| `gitHistorial` | `{carpeta: 'Ejercicio-3/Parte-A/3.A.25', max}` → el texto de `git log --format=%x1e%H%x1f%an%x1f%ct%x1f%s --numstat -- <carpeta>` (el texto y las figuras del tema; §17). Solo la carpeta de un tema. |
| `gitVersion` | `{ruta: '<carpeta>/main.tex', sha, padre}` → `{texto, existe}`: el `main.tex` en ese guardado (o justo antes, con `padre`). |
| `gitAutoria` | `{ruta, primero, ultimo}` → el texto de `git blame --incremental <primero>^..<ultimo>`: qué guardado de la sesión dejó cada línea. |
| `gitSincronizar` | `bash main/scripts/sincronizar_todo.sh` en la carpeta TCEE (hasta 10 minutos; una sola a la vez) → `{codigo, salida, error}`. |

**Página** (`github.js`): abajo del menú lateral, un icono de rama (neutro: no es el logotipo de GitHub) con el punto de color,
«OposicionTCEE» y el estado en palabras («Al día con GitHub», «4 cambios sin subir», «Por subir y bajar», «Hay cambios en GitHub»,
«Sin conexión con GitHub», «GitHub no te reconoce», «Comprobando…», «Sincronizando…», «Reinstala la app»); al lado, el botón de
sincronizar, que al acabar deja un aviso encima («Sincronizado. Subido: temario. Bajado: progreso.»; se va a los 7 s). Si hay
conflictos, errores o no hay conexión, el aviso se queda, en rojo, con lo que hay que hacer y el informe entero del script en un
desplegable. Al pulsar el nombre, Ajustes › General: desde el 7/12/2026 (el usuario: «la pestaña de cambios redunda; tampoco los
repositorios») solo *Cuentas vinculadas* (GitHub) y *Acerca de* (versión, carpeta, qué escribe la app).
- **Cuándo mira**: lo de este Mac al abrir, cada 2 minutos y al volver a la app; GitHub al abrir (1,2 s después), cada 10 minutos, al
  volver a la app si hace más de 5 y tras sincronizar. Con la ventana escondida, no.
- **Por subir** = guardados que GitHub no tiene + ficheros sin guardar (lo que subiría *Sincronizar*); en `idiomas`, nada (solo se
  baja). **Por bajar** = GitHub tiene algo que aquí no está (lo dice `gitRemoto`) o ya se bajó la referencia y falta traerlo.
- **Rojo, de cuál**: «no te reconoce» si git habla de sesión (`Authentication`, `could not read Username`, `terminal prompts
  disabled`, 401/403, `Repository not found`, `Permission denied`); si no, «sin conexión».
- [Probable] Sin cuenta vinculada (0.4, o 0.5 sin vincular): VS Code se identifica en GitHub por su cuenta (GUIA_INSTALACION.md,
  paso 6) y, al sincronizar desde VS Code, git guarda esa sesión en el llavero del Mac (el ayudante `osxkeychain` del git de Apple y
  del de Homebrew); la app la usa después. Si la app dice «GitHub no te reconoce», sincronizar una vez desde VS Code debería bastar.
- Tras *Sincronizar*, si se bajó algo, el aviso dice que se recargue (⌘R) para verlo: lo ya abierto no se vuelve a leer solo.

**Cuenta de GitHub (0.5, 7/12/2026).** A petición del usuario («no entiendo por qué iniciamos sesión a través de VS Code; ¿se puede de
forma nativa, como Overleaf o VS Code?»): la app se vincula a GitHub por su cuenta con el *device flow* de OAuth de GitHub (el de
`gh auth login` y de los gestores de credenciales de git): pide un código, lo copia al portapapeles y abre github.com/login/device; el
usuario lo pega, pulsa *Continue* y *Authorize* (antes, *Grant* junto a OposicionTCEE si la organización restringe las apps). La app
no ve la contraseña ni guarda un secreto (una app de escritorio no puede guardarlo: por eso este flujo y no el de redirección).
- **Registro** (una vez, paso del usuario): una *OAuth App* «TCEE» en github.com/settings/developers con *Enable Device Flow*; su
  *Client ID* (público) va en `main/config/github.json` (`{"clientId": "…"}`), que la envoltura lee cada vez. Registrada el
  7/12/2026: `Ov23li7rywfjBtVItMow`. Desde la nube no se puede probar el código (el proxy no deja hablar con github.com/login): la
  primera comprobación es *Vincular cuenta* en el Mac. Sin él, General dice
  que falta ese paso y la app sigue con lo que tenga el Mac. Permiso que se pide: `repo` (los repositorios privados).
- **Envoltura** (clase `CuentaGitHub`): `githubCuenta` → `{configurado, clientId, vinculada, login, nombre, avatar, caducada, flujo,
  flujoError, codigo?, url?}` (`flujo`: ninguno, esperando, hecho, denegado, caducado o error); `githubVincular` (pide el código a
  `github.com/login/device/code`, lo copia, abre la página y pregunta en segundo plano a `/login/oauth/access_token` cada `interval`
  segundos, 5 más si GitHub dice `slow_down`, hasta que se autoriza, se deniega o el código caduca a los 15 minutos; después lee
  `api.github.com/user` para el nombre y la foto); `githubCancelar`; `githubDesvincular` (quita la sesión del llavero; el permiso
  sigue en GitHub hasta retirarlo en *Settings › Applications*). Mientras espera, la página mira `githubCuenta` cada 2 s. Los errores
  conocidos salen en castellano (sin *Enable Device Flow*, *Client ID* que GitHub no reconoce, sin conexión).
- **La sesión**, en el llavero del Mac (contraseña genérica, servicio «TCEE GitHub», un JSON): el token y, si GitHub lo da con
  caducidad (8 horas, renovable durante 6 meses sin usarlo), el de renovarlo; se renueva cuando le quedan menos de 5 minutos (para
  los tokens del *device flow* no hace falta el secreto). Si GitHub rechaza la renovación, queda *caducada* y General pide volver a
  vincular; si es la red, esa vez git usa lo del Mac.
- **git con la cuenta**: solo lo que habla con GitHub (`gitRemoto` y `gitSincronizar`) y solo en los procesos que lanza la app:
  `GIT_CONFIG_COUNT=2` con `credential.helper` vacío (vacía la lista de ayudantes del Mac en ese proceso) y luego uno propio que
  contesta a `get` con el usuario y el token de dos variables de entorno (`TCEE_GITHUB_USUARIO`, `TCEE_GITHUB_TOKEN`). No toca la
  configuración de git del Mac ni deja el token en un fichero. Probado con `git credential fill/approve/reject` (contesta a `get`,
  sale bien en lo demás y tapa al ayudante configurado).
- Vinculada pero sin entrar en los privados («Repository not found»): lo normal es que la organización no haya dado acceso a la app;
  General lo dice y enlaza a la página de la app en GitHub (*Grant* junto a OposicionTCEE).
- Prueba: `servidor.js` imita la cuenta sin red (código fijo, vinculada a la tercera mirada; con `TCEE_PRUEBA_SIN_APP=1`, sin
  registrar) y `ver_github.js` recorre vincular, desvincular, sin registrar y la app antigua. El Swift no se compila en la nube: lo
  compila el instalador en el Mac (si falla, su registro `app/.instalacion.log`).

## 16. Ajustes (0.4, 7/12/2026)

A petición del usuario: un ⚙ arriba a la derecha que abre una ventanita con pestañas y reúne los ajustes que estaban sueltos.
`ajustes.js`: el botón (fijo, arriba a la derecha; en el editor, en su hueco de la tira de pestañas), ⌘, (en la app,
también *TCEE › Ajustes…*: los dos caminos abren, no alternan), Esc o pulsar fuera cierran, cambiar de sección también (y pulsar un
enlace dentro de la ventana; un cambio de dirección dentro de la misma sección, como el de Idiomas al crear o cambiar de perfil, no
la cierra: 7/12/2026). Se abre en la
pestaña de la sección a la vista (Temas y las que no tienen pestaña: General). Lo de detrás queda inerte (`inert`) y sus teclas no le
llegan (`app.js`). Cada parte registra su pestaña (`Ajustes.registrar(id, {titulo, orden, icono?, pintar(cont)})`) y la pinta en un
recuadro nuevo cada vez, con sus manejadores; `Ajustes.repintar(id)` la vuelve a pintar si está a la vista y devuelve el foco al mismo
control (por su atributo `data-*`). Piezas comunes: apartado con recuadro y filas (lo que es a la izquierda, el control a la derecha),
interruptor y botones de una sola elección (`Ajustes.piezas`). Desde el 7/12/2026, encima de la ventana puede abrirse otra, como las
hojas de Ajustes del Sistema (`Ajustes.encima({titulo, pintar(cuerpo), alEsc?, alCerrar?})`): la de debajo queda inerte; Esc cierra
primero lo de dentro (si `alEsc` dice que ha hecho algo) y después la de encima; el aspa o pulsar fuera, también; ⌘, no cambia nada
debajo; cerrar Ajustes la cierra. La usan los atajos de teclado (§19).

| Pestaña | Qué tiene | Dónde estaba |
|---|---|---|
| General | *Cuentas vinculadas* (GitHub: vincular, el código mientras se espera, con quién, desvincular; §15), *Atajos de teclado* (desde el 7/12/2026: cuántos hay y *Ver y editar…*, que abre la ventana de los atajos; §19) y *Acerca de* (versión, carpeta, qué escribe la app). Desde el 7/12/2026, sin el estado ni los repositorios (están en el punto del menú) | — (nuevo; la nota «solo muestra» del menú pasa a *Acerca de*) |
| Editor | Modo al abrir un tema (Limpio, LaTeX o el último usado: se recuerda entre aperturas, `editorModo`, `editorUltimoModo`) y *PDF al lado* (`editorPdf`) | — (nuevo; antes, el último modo solo mientras la app estaba abierta) |
| Calendario | El enlace con iCloud: enlazar (explicado ahí mismo), el estado, *Publicar el plan*, *Actualizar solo* (una o dos veces al día), *Ver calendarios* (encendido, la lista por cuenta con *Todos* y *Ninguno*), sin permiso (*Abrir Ajustes del Sistema*, *Volver a pedirlo*) y *Dejar de enlazar* (§11) | Panel bajo el botón *Ajustes* del Calendario (quitado el 7/12/2026: queda el icono de iCloud, que actualiza) |
| Cante | Velocidad al escuchar (`canteVelocidad`) y tiempo objetivo de un cante nuevo (`canteNuevo.objetivo`) | Se recordaban al usarlos; siguen recordándose igual |
| Idiomas | El formulario de Ajustes de Idiomas (perfil, nivel, idioma del panel, sesiones, compromisos, medios), siempre en castellano (7/12/2026, a petición del usuario: es la ventana de la app, no el panel de Idiomas) | Vista `#idiomas?vista=ajustes` y su ⚙ |

Desde otra sección, los ajustes del Calendario y de Idiomas no pintan su pantalla (que no está a la vista): solo cuando lo está.

## 17. Historial de un tema (0.4, 7/12/2026)

A petición del usuario: «al lado del icono LaTeX, un icono de branch que despliegue el historial de cambios del tema, porque en VS
Code es un caos» (la Línea de tiempo lista cada guardado suelto: con la autoría automática, cientos). `historial.js`:
- **Botón** de la rama junto a *Limpio · LaTeX* (⌘Y): despliega la lista bajo él, como la nota. Lee `gitHistorial` de la carpeta del
  tema y lo vuelve a leer si hace más de un minuto.
- **Lista**: por días («Hoy», «Ayer», «Viernes, 4 de diciembre») y, en cada uno, por **sesiones**: guardados seguidos con menos de 45
  minutos entre uno y otro, de quien sea. Cada sesión: la hora (de–a), quién y cuántos guardados («Claude 2 · Tú 1»: «Tú» es el
  nombre de git de este Mac), qué cambió («2 cambios en el apartado 2.1», «Solo figuras: b9_prueba.tikz»; mientras no se ha calculado,
  las líneas tocadas) y los mensajes que dicen algo (no los automáticos de la autoría, `AUTORIA.md`). Lo que cambió se calcula solo
  en las seis más recientes (dos versiones del tema por sesión, sin pintarlas) y en la que se abre. Antes del 14/10/2026 un aviso:
  lo de Claude figura a nombre del usuario (`AUTORIA.md` §1). ↑ ↓ Intro y Esc.
- **Una sesión**, encima del tema: el `main.tex` justo antes de su primer guardado y al acabar el último, partidos en trozos como en
  el editor (`latexhtml.js`) y comparados (Myers, por trozos y, dentro de un trozo cambiado, por palabras): **nuevo** en verde,
  **quitado** tachado en rojo y **cambiado** con su raya azul y, dentro, las palabras quitadas (tachadas, con su negrita, cursiva o
  fórmula) y las nuevas (en verde). Si un trozo cambia tanto que así no se lee, se ven el de antes tachado y el de ahora entero. Las
  notas al pie con cambios se abren (también sin sitio en el margen) y su número se marca. Lo que solo cambió en el LaTeX (un comentario,
  una etiqueta) se ve en LaTeX; cada trozo cambiado tiene *LaTeX* (su LaTeX con lo cambiado). Los cambios del preámbulo y del final del
  fichero, en un desplegable con las líneas. En las sesiones de los dos, cada trozo dice de quién es (`gitAutoria`: las líneas de cada
  trozo, por el guardado que las dejó así).
- **Vistas**: *Cambios* (lo demás plegado en «N trozos sin cambios», que se despliega, con los títulos que llevan al cambio
  siguiente) y *Entero* (todo, con lo cambiado marcado). *Cómo quedó* se quitó el 7/12/2026 a petición del usuario. ‹ › o ← → a la
  sesión anterior o siguiente; Esc o *Cerrar*.
- **El modo del editor manda** (7/12/2026; lo señaló el usuario: con el editor en *LaTeX*, el historial se abría pintado): en
  *Limpio*, el tema pintado; en *LaTeX*, el LaTeX de cada trozo con los colores del modo LaTeX (órdenes, títulos, comentarios,
  llaves) y lo cambiado marcado igual (palabras nuevas en verde, quitadas tachadas, trozos nuevos y quitados con su etiqueta). Cambiar
  de modo con el historial abierto lo vuelve a pintar en el otro, en el mismo sitio, sin cerrarlo.
- Solo lee. Recuperar un trozo: copiarlo de ahí. Volver a una versión entera llegará cuando la app guarde (mientras, Claude:
  `HISTORIAL.md`).
- Coste: cada sesión abierta son dos `git show` del `main.tex` (se guardan mientras la app está abierta) y dos lecturas del LaTeX; en
  las de los dos, un `git blame`. La lista de un tema con 3.000 guardados son unos cientos de KB.

## 18. Test (7/12/2026, de prueba)

Pantalla `#test` (`js/test.js`, `css/test.css`), con las reglas de `TEST.md` (las mismas que la pestaña Test del panel):
- **Inicio**: cuántas preguntas, de cuántos temas y exámenes; *Nueva prueba* con los cuatro tipos (*Por tema o bloque*, con los bloques
  de `config/bloques.json` por grupo, que se marcan enteros o se despliegan para elegir temas sueltos con su título; solo las nunca
  respondidas; como mucho N; *Simulacro* de un examen en su orden o mezclado, con tiempo límite de 1,2 minutos por pregunta por
  defecto y corrección al final; *Repaso de falladas*: las de última respuesta errónea o en blanco, de cualquier sesión y Mac;
  *Aleatoria*), la corrección (al momento o al final) y *Empezar: N preguntas*. A la derecha, *Tu progreso* (respondidas alguna vez,
  % acertadas en el último intento y una barra por bloque) y *Últimas pruebas* (las de `progreso/test/*.json` de todos los Mac).
- **Prueba**: arriba, fija, el título, *Pregunta i de n*, el reloj (o lo que queda, en rojo los cinco últimos minutos; al acabarse,
  se corrige sola) y *Terminar* (avisa de lo que no contará o irá en blanco). El enunciado y las opciones en Charter, con las
  fórmulas dibujadas (KaTeX, el del panel) y la imagen si la hay; con corrección al momento, *Comprobar* (o *Dejar en blanco*) enseña
  la correcta, la justificación si el banco la tiene y el informe de cobertura (`main/analisis/cobertura.json`, si existe). A la
  derecha, el mapa de preguntas (respondida, acertada, fallada, en blanco, la actual). Teclado: A–D o 1–4 marcan, Intro comprueba o
  sigue (en la última, pregunta si se termina y, con otro Intro, termina), ← y → cambian de pregunta, Esc deja de preguntar.
- **Resultado**: la nota sobre 10, puntos, aciertos, errores, en blanco y tiempo; *Nueva prueba* y *Repasar las falladas de esta
  prueba*; una barra por bloque; la revisión pregunta a pregunta (todas, falladas y en blanco, acertadas), que se despliega con las
  opciones, tu respuesta, la correcta, el examen de origen y un enlace al tema en el editor.
- **De prueba**: no se escribe nada. Lo respondido no va a `progreso/test` (sigue en VS Code); las pruebas terminadas aquí salen en
  *Últimas pruebas* con la etiqueta *de prueba* hasta cerrar la app, y quitar una de la lista no la borra del fichero. La prueba en
  marcha y lo elegido en *Nueva prueba* sí se recuerdan en este Mac (`App.guardado`, claves `test` y `testRun`), para que ⌘R no la
  corte. Al volver a la pantalla, el historial se vuelve a leer.
- **Diferencias con el panel**: también dibuja las fórmulas escritas como `$…$` cuando dentro hay algo de fórmula (`\`, `^`, `_` o
  `{`), que en el panel salían tal cual (un `$` suelto, como el del dólar, no se toca); el enlace del informe de cobertura abre el
  tema, aún sin ir a la línea; y no hay efecto en el progreso del tema hasta que la app guarde.
- Prueba: `node main/app/pruebas/ver_test.js <carpeta TCEE> <carpeta de capturas>`: el inicio con el historial de prueba, un bloque y
  sus temas, una prueba de 3 con el teclado (A, 2, Intro, en blanco, terminar con Intro), el resultado y la revisión, repasar las
  falladas sin comprobar ninguna (no cuenta), un simulacro del último examen con su tiempo que sigue tras recargar y cuenta las
  vacías en blanco, y las fórmulas de un tema.

## 19. Atajos de teclado (7/12/2026; de prueba; envoltura 0.7 para los del menú)

A petición del usuario («una pestaña en ajustes para configurar los atajos de teclado») y con su diseño:
- **Qué es un atajo** (decisión del usuario): una combinación que hace algo con una finalidad propia en el entorno de trabajo:
  cambiar de pestaña o de sección, comprimir el menú, resaltar, poner notas de color… No lo son Esc, Intro, las flechas, el espacio,
  las letras del Test, ⌘B ni ⌘I: siguen en cada pantalla, fijos, y no salen en la lista.
- **Dónde**: Ajustes › General, debajo de *Cuentas vinculadas*: una fila «Atajos» con cuántos hay (y cuántos cambiados) y *Ver y
  editar…*. En General no se ve ninguno (decisión del usuario). El botón abre una ventana encima de Ajustes (`Ajustes.encima`,
  §16), como *Funciones rápidas de teclado…* en Ajustes del Sistema: arriba, el buscador; debajo, solo los atajos establecidos,
  por grupos (General, Editor, Al escribir y, si se ponen, los de cada sección).
- **Las acciones salen solas** (el usuario: «crear un código tipo… sin necesidad de introducir nosotros manualmente todo lo que se
  puede hacer»): el buscador encuentra (1) las órdenes declaradas con `Comandos.definir` y (2) las de los botones, que se leen del
  código de las pantallas la primera vez que se abre la ventana (`Comandos.descubrir`: los mismos ficheros que ha cargado la página;
  cada `<button>` con un atributo `data-*` fijo pasa a ser una orden con su texto, o su `title`, y su sección). Unas 180 el
  7/12/2026. Dos botones de la misma sección con el mismo texto se distinguen por su nombre interno legible («Corregir · corregir
  examen»). Se busca por el texto del botón, lo que hace, la sección, la parte (verbos, diccionario y libreta…) y la combinación.
  Se dejan fuera los genéricos (Cancelar, Sí, No, Vale, Seguir, Cerrar, Quitar, Ver) y los de Ajustes. Los comentarios de las
  funciones no sirven para buscar: solo 18 de 180 acciones tienen uno que las describa, y varios describen otra cosa (probado).
- **El código tipo, para lo que se haga desde ahora**: una acción con botón no necesita nada más que un atributo `data-*` fijo y un
  texto (o `title`); una sin botón (una tecla que hace algo del entorno) se declara junto a su código con
  `Comandos.definir({id, titulo, descripcion, seccion, donde, teclas?, hacer, puede?})` y ya sale en la ventana. `donde`: `app`
  (en toda la app, también escribiendo en un campo), `editor`, `escritura` (escribiendo en el editor) o una sección. Un botón que
  hace lo mismo que una orden declarada se le indica (`boton: selector`) para que no salga dos veces.
- **Las de fábrica** (las de siempre): General: ⌘, Ajustes; ⌥S menú lateral; ⌘R recargar; ⌃Tab carrusel (con ⇧, hacia atrás);
  *Ir a* cada sección y *Sincronizar con GitHub*, sin atajo. Editor: ⌘P abrir un tema; ⇧⌘N nota nueva; ⌘Y historial; ⌘1 y ⌘2 Limpio
  y LaTeX; ⌥⌘E PDF al lado; ⌥⌘K hoja de atajos; ⌥⌘← y ⌥⌘→ tema anterior y siguiente; ⌘W cerrar el tema. Al escribir: ⌃H resaltado;
  ⌃C rodear de color; ⌥⌘U mayúsculas.
- **Cambiar uno**: pulsar su combinación (o *Añadir atajo*) y la nueva. No valen: sin ⌘, ⌃ ni ⌥; Esc; las del Mac y de edición
  (⌘Q, ⌘H, ⌘M, ⌘C, ⌘V, ⌘X, ⌘A, ⌘Z, ⇧⌘Z, ⌃⌘F, ⌘Tab, ⌘Espacio, capturas, ⌘ y ⌥ con las flechas, ⌥⌫, ⌘⌫); ⌥ sola con una tecla que
  no es letra (en el teclado español, ⌥ escribe @, #, \, |, [, ], {, }…). ⌥ sola con una letra vale, con un aviso (deja de escribir
  ∫, €…). Si choca con otra que puede estar activa a la vez (en toda la app con todas; el editor con «al escribir»; cada sección con
  sus botones), pregunta *Sustituir* o *Cancelar*; con las fijas (⌘B, ⌘I, ⌘S y ⌘F del editor, ⌘F de Temas), no deja. ↺ vuelve a la
  de fábrica (preguntando si otra la tiene ahora), ✕ la quita (sale al pasar por la fila), *Restaurar todos*. *Pulsar teclas*
  busca por la combinación (quién la usa o si está libre). Esc: primero lo de dentro (un aviso, la búsqueda) y después la ventana.
- **Cómo funciona** (`comandos.js`): un solo escuchador de teclas, el primero de la página (fase de captura), busca la orden con esa
  combinación que valga donde se está: las de toda la app, siempre; las del editor y de cada sección, si no hay nada encima (Ajustes,
  la hoja ⌥⌘K, un diálogo de Idiomas); las de «al escribir», si el foco está en el modo LaTeX o en el LaTeX de un bloque (se mira el
  foco de verdad: CodeMirror avisa de que lo ha recibido un poco después y un atajo pulsado enseguida no debe perderse); las de botón,
  si el botón está a la vista y sin desactivar (con algo encima, solo los de encima), y entonces lo pulsa. Si la orden no se puede hacer
  ahora, la tecla sigue su camino. Mientras la ventana espera una combinación, la siguiente pulsación es para ella y no hace nada más
  (pulsar en otro sitio lo cancela). Las combinaciones se guardan por la tecla física (`KeyK`, `Comma`…): valen con cualquier
  distribución; se enseñan con la tecla de tu teclado (Ñ, Ç…).
- **El carrusel** con otro atajo: mientras se mantienen sus modificadores, su tecla pasa a la siguiente sección (con ⇧, a la
  anterior), y al soltarlos se va a la elegida (`app.js`).
- **Lo que enseña los atajos** sale de `comandos.js`: el título del botón ⚙, la barra del editor (⌘P en el
  buscador, la nota), las pestañas, *PDF*, el historial, el editor vacío, Ajustes › Editor y la hoja ⌥⌘K (que dice dónde se cambian).
- **El menú de la envoltura** (0.7, op `menuAtajos` del puente, §13): *TCEE › Ajustes…*, *Visualización › Mostrar u ocultar el menú
  lateral* y *Visualización › Recargar* tienen también su atajo. La página le manda los de ahora al abrirse (los de fábrica: los
  cambios de prueba se pierden al recargar) y cada vez que se cambia uno: `{menu: {ajustes, menuLateral, recargar: {tecla, mods}}}`
  (`tecla`: el carácter de `NSMenuItem.keyEquivalent`, «» sin atajo). Ajustes y el menú lateral los hace la página (la envoltura le
  pasa antes las teclas, como ⌘W); Recargar, el menú (`reloadFromOrigin`): con la envoltura, la página no toca su tecla. Con una app
  anterior a la 0.7 (contesta que no sabe hacer `menuAtajos`), esos tres quedan fijos: desactivados en la ventana, con la nota de
  reinstalar, y sus combinaciones no se pueden poner a otra acción.
- **De prueba** (decisión del usuario, 7/12/2026): los cambios viven en memoria y se pierden al recargar la app o cerrarla. Cuando la
  app guarde, se decidirá si en este Mac (`App.guardado`) o comunes a todos (en la carpeta TCEE).
- [Probable] Que la página reciba antes que el menú de la envoltura una combinación que este también tiene (así pasa con ⌘W y ⌥S)
  solo se puede comprobar en el Mac: la prueba en la nube usa Chromium.
- Prueba: `ver_atajos.js` (§9).

## 20. Agente del tema (7/12/2026, de prueba)

El botón *Agente* de la barra de cada tema (antes *Claude*) abre a la derecha el agente dedicado a ese tema, con la forma de trabajar
acordada con el usuario (`GUIA_TEMAS.md` §8.1). `app/ui/js/agente.js` y `css/agente.css`; modelos y potencias en
`main/config/agente.json`; prueba `app/pruebas/ver_agente.js`.

- **El panel**: arriba, el título *Agente*, que es el botón de su configuración (debajo dice el tema, el modelo y la potencia; al
  pulsarlo se despliegan los dos), y *Volver al inicio*; en medio, la conversación; abajo, siempre, la caja para escribirle (Intro
  envía; ⇧Intro, salto de línea). Lo que se repinta mientras trabaja no toca la caja ni los desplegables.
- **Encargo con un botón**: *Empezar el tema*, *Nueva ronda de notas* y *En una pasada*. Lo que se escribe antes de elegirlo va con él.
- **Alineación, siempre en conversación** (en los tres encargos; el usuario, 7/12: «no lo puedo resolver con un botón, sino con
  interacción»): lee el tema y su primer mensaje es su propuesta: la estructura del cuerpo (páginas de hoy y propuestas, frente al
  objetivo de 18 a 22), los anexos (los que existen y los nuevos: todo el cuerpo se desarrolla en ellos), dónde va cada nota, lo que
  se le ha pedido, sus dudas y el plan en tandas. El usuario le contesta con sus palabras y el agente responde con una propuesta nueva
  que empieza por lo que ha cambiado; las anteriores quedan plegadas. Nada se lanza hasta *Aprobar el plan y lanzar las tandas*.
- **Con el plan aprobado, las tandas las lleva el distribuidor** (el subagente de flujo, `GUIA_TEMAS.md` §8.1), nunca el agente del
  tema: lanza cada una con un agente nuevo y el contexto limpio (el plan, el relevo y el tema), y la comprueba antes de la siguiente.
  La tanda en curso dice en qué fase está (agente nuevo, con su modelo y potencia; trabajo; comprobación); las hechas, «comprobada»;
  el pie, cuándo quedó el relevo al día y en qué tanda. Lo que se le escribe durante las tandas va al relevo, para las que faltan.
  Solo se para ante un cambio de estructura no previsto, un borrado sin destino, una contradicción o algo que decide el usuario: una
  tarjeta que dice en qué tanda está, con opciones, o la respuesta escrita en la caja; con ella, esa tanda se acaba y se comprueba.
- **Al acabar**, se para y deja el resumen de una página: lo que decidió y pidió el usuario, lo decidido por inferencia, lo abierto, las
  notas a otros temas, la comprobación completa y los modelos usados. Desde ahí, *Nueva ronda de notas* y *Compilar* (solo con el
  botón; nunca con notas magenta).
- **Volver al inicio**, siempre a mano: para lo que esté haciendo sin perder nada. El inicio enseña la *Memoria del tema* (último
  encargo y dónde se quedó, decisiones, mensajes, qué guarda el relevo y las conversaciones anteriores) y *Retomar donde lo dejaste*
  (si se empieza otro encargo, el anterior queda en la memoria, pero ya no se retoma).
- **Modelo y potencia**: cada agente, en su panel (un cambio durante las tandas vale desde la siguiente y queda dicho en la
  conversación); los de los agentes nuevos, en *Ajustes › Agente* (se guardan en el Mac). Potencias: baja, media, alta, muy alta y
  máxima. La lista se confirma al conectar el Agent SDK.
- **Un agente por tema, varios a la vez**: siguen aunque se cierre el panel, la pestaña o se cambie de sección. En la barra del
  editor, a la izquierda de la nota (no en el menú lateral: el usuario, 7/12, «no me sirve de nada»), el botón de los agentes, con una
  burbuja que cuenta los que te necesitan (tu respuesta a su propuesta, una decisión o tu revisión, mientras no los hayas visto); al
  pulsarlo, la lista de los que están en marcha: en qué anda cada uno («tu respuesta», «T4 de 12», «decide tú», «tu revisión», «en el
  inicio»), la tanda, su fase y una barra; cada fila lleva a su tema con el panel abierto. Solo los agentes del editor. Si contesta,
  se para o acaba sin estar a la vista, además, un aviso abajo a la derecha con *Ver* (también fuera del editor).
- **La bandeja** (0.10, §21; `app/ui/js/bandeja.js`): los mensajes que el usuario deja desde la Mesa (lo seleccionado, con su cita, y
  lo que quiere que el agente sepa o haga) **no se ejecutan al dejarlos** (el usuario, 8/12/2026: «No me gusta que se encargue
  directamente… la gracia del pool de mensajes aquí sí funciona… no ejecutar nada en el momento, sino almacenar un conjunto de
  órdenes de orígenes diversos que pueden irse solucionando cuando así se requiera»). Cada mensaje va vinculado a temas, a otros
  documentos o a nada. En el panel del agente de un tema, el bloque *En la bandeja* enseña los suyos (marcados) y los que no van a
  ningún tema (sin marcar); *Dárselos al agente* pone los marcados en su conversación («De la bandeja», con la raya magenta), con el
  próximo encargo o propuesta o, si está trabajando o ha terminado, en el relevo y su memoria, y los da por entregados. La lista de
  los agentes enseña también los temas con mensajes en la bandeja («1 en la bandeja»), aunque su agente no haya empezado. De prueba:
  la bandeja vive en la memoria de la página (se vacía con ⌘R o al cerrar la app).
- **De prueba**: la app todavía no lanza el agente (Agent SDK). Se simula con el tema real (bloques, anexos, notas magenta, páginas
  del cuerpo medidas y remisiones a otros temas); sus respuestas a lo que se le escribe, también, con reglas sencillas sobre las
  palabras (por ejemplo, «tandas más pequeñas»). No escribe nada. `window.TCEE_PRUEBA_RAPIDEZ` lo acelera en las pruebas.

## 21. Mesa (0.8–0.55, 8-22/12/2026, fases 1 y 2 de prueba)

La pestaña donde se leen y se marcan los documentos (plan: documento «Plan: Biblioteca, visor y esquemas — app TCEE», enlace en
`CONTEXTO.md`). Fase 1 (0.8): abrir PDF, pestañas de documentos, página, índice, miniaturas y buscar. Fase 2 (0.9, rehecha en la
0.10, la 0.11, la 0.12 y la 0.13 con los comentarios del usuario): las marcas. Los cuadernos y la pantalla partida (fase 3) y la app del iPad (fase 4) vienen
después.

- **Qué hace.** *Abrir…* (⌘O) usa el panel de abrir del Mac (solo PDF, varios a la vez); un PDF soltado desde el Finder sobre el
  hueco del documento se abre en otra pestaña; en el editor, el botón **Mesa** abre el PDF compilado del tema (`#mesa?datos=…`,
  pestaña «Tema X.Y.N»). Cada documento, en su pestaña (⌘W la cierra); el + tras la última (⌘T) abre una vacía: lo que se abre o se
  suelta en ella la llena; con otro documento a la vista, va a una pestaña nueva. Sin ninguna pestaña no hay + (0.10: «si no hay
  ventana abierta, el ícono de + no tiene ningún sentido»). Con la pantalla partida (fase 3), soltarlo en el centro seguirá abriendo
  una pestaña y soltarlo en el borde izquierdo o derecho dividirá la Mesa, en nativo, marcando la zona donde caerá (respuesta al
  usuario del 8/12/2026). Sin documento delante (ninguna pestaña o una vacía) no sale la barra. **Las tres rayas**, a la izquierda
  de las pestañas, abren y cierran el **panel de la izquierda** (0.11): fijo junto al documento, que se estrecha, y deslizándose.
  En lo alto, sus pestañas, siempre las mismas: Índice (los marcadores del PDF; solo si los tiene), Miniaturas (nativas; desde la 0.12, una por fila y sobre el blanco del panel, como las otras vistas: el usuario, «solo una por
  fila, como un continuo scroll»), Marcas y
  Mensajes (para agentes), con su número (desde la 0.54, sin Mensajes: los mensajes del documento salen en Marcas y la bandeja,
  en el panel del Agente del editor). Cada documento recuerda si lo tenía abierto y en qué pestaña. El usuario (8/12/2026):
  «quiero que las vistas disponibles queden fijas» y «tiene poco sentido ofrecer la vista del Índice si no hay índice»; en la 0.10
  era un menú que se desplegaba encima del documento. «pág. N de M» para ir a una página; ⌘P lleva al buscador (↩
  siguiente, ⇧↩ anterior, Esc lo borra); flechas, Av/Re Pág, espacio, Inicio y Fin mueven el documento; ⌘+, ⌘− y ⌘0 lo acercan,
  alejan y ajustan; ⌘C copia lo seleccionado en el PDF. Un PDF escaneado (sin texto) lo dice en la línea de estado.
- **Marcas.** Son anotaciones normales del PDF, como en Acrobat (decisión del usuario del 8/12/2026, que cambia la 2 del plan:
  «TODO se guarda sobre el mismo PDF… como Adobe»; nada de copias ni de *Exportar PDF anotado*):
  - la **paleta** (0.10, como la de Acrobat, con las herramientas que el usuario rodeó en la suya): vertical, blanca con un filo y
    sombra, con su **asa** arriba para moverla (también se arrastra por el fondo; recuerda dónde se dejó). **Seleccionar** (la de
    siempre), **Comentario**, **Resaltador**, **Texto**, **Recortar** y **Agente**. La elegida va con el fondo del color de acento
    del Mac; pulsarla otra vez o Esc vuelven a Seleccionar, salvo el Resaltador, que pulsado otra vez despliega su menú (0.11, como
    en Acrobat). **Las de un solo uso vuelven a Seleccionar en cuanto se usan** (0.12, como en Acrobat; el usuario: «Cuando realizo
    el recorte, debería cambiar de nuevo al cursor… Al igual que con el resto, salvo con subrayador»): Comentario (al cerrar la
    ventanita de la nota o del comentario), Texto (al terminar el cuadro), Recortar (al copiar) y Agente (al cerrar el mensaje); el
    Resaltador se queda puesto. Los botones se iluminan al pasar el ratón y se hunden al pulsarlos; mientras se arrastra, la paleta se levanta (más
    sombra) y no sale del documento (0.11). El Resaltador lleva debajo una rayita de su color y, en la esquina, un
    triángulo (o el botón derecho) que despliega su menú: arriba, los tres colores (amarillo `#F2C94C`, verde `#6FCF97`, azul
    `#56CCF2`); debajo, **Resaltar, Subrayar o Tachar** (el usuario: «Para seleccionar los colores, se hace al desplegar el menú del
    icono subrayador. Más sencillo»). Subrayar dibuja una raya del mismo color, más oscura para que se vea (`#D4A106`, `#2B8A3E`,
    `#1971C2`); **tachar es siempre rojo** (`#E03131`; 0.12, el usuario: «Debería tacharse en rojo (el color afecta únicamente al
    subrayado)»), y la rayita del Resaltador se pone roja con Tachar. 1, 2 y 3 eligen el color. Con una herramienta puesta, lo que se seleccione se marca sin menú; con algo ya
    seleccionado, elegir el Resaltador, Comentario o Agente se le aplica (como en Acrobat);
  - el **menú** que sale junto a lo seleccionado, con el mismo aspecto que la paleta (0.10): el Resaltador (resalta con su modo y su
    color; su triángulo, el mismo submenú), Comentario y Agente; Copiar (con la cita: «texto» (AUTORES, año, p. N), del nombre
    *Título -- AUTORES (año)*; «(Tema X.Y.N, p. N)» en el PDF de un tema), Recortar y Al cuaderno (apagado: llega con los
    cuadernos). Con **⌥ y arrastrar** se elige un recuadro (una figura); el Resaltador y el Agente, fuera del texto, también dibujan
    recuadro. Seleccionar ya no lo hace solo: en la 0.9 decidía si había texto mirando un cuadrito de 12 puntos y, con letra grande,
    dibujaba un recuadro en vez de seleccionar (posible causa de «solo funciona en el primer documento»; ahora mira el carácter que
    hay en el punto, `characterIndex`, y lo anota en el registro);
  - **pulsar una marca** saca su menú: en un resaltado, subrayado o tachado, el Resaltador despliega sus colores y modos (cambian los
    de la marca), Comentario, Copiar, Recortar y Borrar (⌫ también la borra); su comentario sale en la línea de estado. La marca
    pulsada lleva su contorno, en el color de acento. Una nota o un cuadro de texto, como en una pizarra (0.11): un clic los elige
    (contorno y menú: Comentario o Editar, y Borrar; en la línea de estado, lo que dice la nota o cómo se usa el cuadro) y el doble
    clic, ↩ o Editar escriben en el cuadro o abren la nota (con la herramienta Comentario, un clic abre la nota). En la 0.10, un
    clic ya los abría, y el usuario no veía cómo cogerlos;
  - **mover y ensanchar** (0.11; el usuario: «más parecido al modelo whiteboard, más interactivo»): una nota o un cuadro de texto se
    arrastran con cualquier herramienta (encima, la mano abierta; mientras, cerrada), sin salir de su página; un cuadro de texto
    elegido lleva además un asa en su borde derecho que cambia su ancho (el texto se recoloca al momento). Con el ratón encima, un
    contorno fino: se ve que es algo que se coge (el usuario: «Debe ser claro que es un cuadrado»). La envoltura lo cuenta (`marcaMovida`) y la página lo apunta para guardarlo: el cuadro de texto se vuelve a
    escribir con su sitio y su ancho; la nota, también la que ya traía el PDF (`mesa_guardar.py` cambia su /Rect);
  - el **comentario** va dentro de su marca (/Contents, como en Acrobat): Comentario sobre algo seleccionado lo resalta y abre la
    ventanita; con la herramienta Comentario, un clic fuera del texto deja una **nota** (el icono de comentario). En la Mesa, una
    marca con comentario lleva un punto de su color al final (`SenalComentario`: solo se dibuja, no va al PDF);
  - **Texto** (0.10, como «Escribir texto» de Acrobat, vídeo del usuario): un clic con la herramienta y se escribe ahí mismo, encima
    del documento, sin ventanita: un cuadro sin fondo (filo de trazos mientras se escribe), «Introduce el texto aquí», en Helvetica y
    con el tamaño que tendrá en el PDF según el zoom, que crece con lo escrito (hasta 300 puntos de ancho; después, varias líneas).
    Encima, su barrita: el asa para moverlo, A− y A+ (de 8 a 36 pt; recuerda el último) y Borrar. Termina con un clic fuera, Esc o
    ⌘↩; vacío, no queda nada. Pulsar un cuadro de texto lo reabre para escribir encima (el del PDF se esconde mientras:
    `mesaOcultarMarca`). Mientras se escribe, la vista nativa pasa por debajo y el documento se sigue viendo;
  - **Recortar** (herramienta o menú): la zona, sin las marcas, como imagen PNG y TIFF al portapapeles, a 3 píxeles por punto (para
    pegarla en GoodNotes). La zona **queda marcada** y sale abajo a la derecha una tarjeta con la imagen («Copiado al
    portapapeles», con ×) **mientras la imagen siga en el portapapeles** (el usuario: «desaparece, y no debería ser así hasta que
    salga del portapapeles»): la envoltura mira el portapapeles cada 0,8 s y, en cuanto se copia otra cosa, quita ambas;
  - **Agente** (0.10): lo seleccionado se resalta en magenta (`#D6336C`) y se abre *Mensaje para un agente*: lo que quieras que sepa
    o haga («pensamientos, órdenes o cualquier mensaje»), vinculado si quieres a temas (los del documento —el suyo, si es el PDF de
    un tema; el de su carpeta de CECO o del Repositorio— y los últimos usados, o cualquiera buscándolo) y a otros documentos abiertos
    en la Mesa. *A la bandeja*: **no se ejecuta nada** (bandeja.js, §20); se lo das a un agente desde su panel, cuando quieras. En el
    PDF, el comentario del resaltado dice «Mensaje para un agente [3.B.15]: …», así que se entiende también en Acrobat y en Vista
    Previa (los «Encargo para el X.Y.N: …» de la 0.9 se leen como mensajes). La pestaña *Mensajes* del panel de la izquierda enseñaba la
    bandeja entera (de todos los documentos): un clic iba a su marca; la × la borraba (marca incluida). Desde la 0.54 no está (el
    usuario: la bandeja «debería verse en otro lugar, aún por definir»): los mensajes del documento salen en Marcas, como las demás
    marcas, y la bandeja se ve en el panel del Agente del editor;
  - al **abrir** un PDF salen en la lista las anotaciones que ya tenía (de Acrobat, de Vista Previa o de la Mesa): resaltados,
    subrayados, tachados, cuadros de texto y notas se pueden cambiar; las demás (subrayado ondulado, trazos a mano, sellos…) solo se
    comentan o se borran. Cada marca se reconoce por su /NM o, si no lo tiene, por «p<página>-<Tipo>-<x0>,<y0>,<x1>,<y1>» (su
    /Rect, con un decimal), igual en la envoltura y en el script que guarda;
  - la lista **Marcas** (panel de la izquierda): por páginas y de arriba abajo, con su tipo, el texto marcado (en Charter) y el comentario; un
    clic va a la marca y saca su menú. La pestaña lleva un punto si hay marcas sin guardar.
- **Guardar (⌘S), en el mismo PDF, como Acrobat.** Lo guarda `scripts/mesa_guardar.py` con PyMuPDF (`~/.tcee/mesa`, lo instala
  `scripts/instalar_mesa.sh`, que llama la tarea *Instalar o actualizar la app TCEE*; el usuario aprobó PyMuPDF el 8/12/2026: «Lo
  quiero como Acrobat»): añade los cambios **al final del fichero** (guardado incremental), sin reescribir lo que ya había. Resaltado
  y mensaje: Highlight translúcido (0,45); subrayado: Underline; tachado: StrikeOut; texto: FreeText sin fondo ni borde, en «helv» del
  tamaño elegido (si el texto no cabe, el cuadro crece hacia abajo: MuPDF no dibuja lo que no cabe); nota: Text con el icono de
  comentario (movida, también la que ya traía el PDF). PDFKit no escribe nunca: reescribiría el fichero entero, y está documentado que a veces estropea anotaciones,
  formularios o firmas de otros programas. Si el PDF está dañado y no admite añadir al final, lo guarda entero en un temporal,
  comprueba las páginas y entonces sustituye al de antes. No escribe en PDF con contraseña ni en los que su autor no deja anotar.
  Cerrar una pestaña con cambios pregunta (Guardar, No guardar, Cancelar). **De prueba, ⌘S aún no escribe** (`GUARDA_EN_PDF = false`
  en `mesa.js`): con el visto bueno del usuario se pone a `true` y basta con ⌘R (la envoltura ya sabe guardar). Prueba del script:
  `python scripts/prueba_mesa_guardar.py` (al final del fichero y lo de antes intacto, coordenadas con la página girada y con la
  MediaBox desplazada, /NM, comentarios, los tipos de la 0.10, mover una nota de Vista Previa (0.11), borrar, notas de otro programa y un PDF dañado; pasa con PyMuPDF
  1.26.5, la del Mac, y 1.28).
- **Cómo está hecho.** La página (`app/ui/js/mesa.js` y `css/mesa.css`) pone las pestañas, la barra, el panel de la izquierda (sus
  pestañas y listas), las ventanitas y el texto que se escribe, decide qué marcas hay y deja un hueco (`.mesa-hueco`). El PDF lo
  dibuja la envoltura con PDFKit (`MesaMac`, `VistaMesa` y `PDFMesa` en `app/mac/TCEE.swift`) en una vista nativa encima de ese
  hueco, con la paleta (`PaletaMesa`, con su asa `AsaPaleta`), el menú (`MenuMesa`), los recuadros (`RecuadroMesa`) y la tarjeta del
  recorte (`TarjetaRecorte`) encima; los tres primeros, sobre `TarjetaMesa` y `BotonMesa`; el submenú del Resaltador es un menú de
  AppKit (`FilaColores` arriba). Los cuadros de texto escritos en la Mesa los dibuja `CuadroTexto` (sin fondo, Helvetica). La ventana
  no tiene la página como vista, sino un contenedor con la página y, encima, esa vista. La página le manda dónde está el hueco y si
  se ve (op `mesaMarco`, con `ResizeObserver` y un `MutationObserver`): se oculta al salir de la Mesa (`app.js` llama a `ocultar()` de
  la pantalla que se deja). Con algo de la página encima (`Comandos.capaEncima()`: Ajustes, la hoja de atajos, diálogos y las
  ventanitas de las marcas; el carrusel de ⌃Tab; el texto que se está escribiendo), la vista nativa pasa
  por **debajo** de la página (`debajo` en `mesaMarco`) y la página se vuelve transparente (`body.mesa-debajo`): el documento se
  sigue viendo detrás (0.8.1). Sin documento, la vista es transparente pero recibe lo que se suelta. Soltar sobre un documento
  abierto: PDFKit registra sus vistas de dentro para lo que se arrastra y se lo quedaba; `PDFMesa` se lo quita a sus vistas (también
  a las páginas que crea al desplazarse) y lo recibe ella. Un fichero soltado sobre la página (fuera del hueco) no se abre en la
  ventana: `app.js` lo impide y la envoltura no navega a ficheros del Mac. Las miniaturas van en el panel de la izquierda (0.11): la
  página manda también dónde está (`lado` en `mesaMarco`) y la vista nativa cubre el hueco y ese trozo del panel
  (`VistaMesa.zonaMiniaturas`); el PDF, la paleta y la tarjeta se quedan a su derecha (`zonaPDF`). La tarjeta del recorte no tapa
  la paleta: si el usuario la ha dejado abajo a la derecha, va a su izquierda (o encima). **Sin parpadeo al pasar por debajo**
  (0.11): primero la página se pinta transparente (espera dos fotogramas) y solo después baja la vista nativa; al volver, primero
  sube la vista y luego la página se vuelve opaca. En la 0.10 iban a la vez y, durante un fotograma, la página aún opaca tapaba el
  documento cada vez que se abría una ventanita o se escribía en la página (el usuario: «¿por qué se recarga el PDF?»; su vídeo
  del 8/12/2026 lo enseña, seis veces en tres minutos).
- **Aspecto y movimiento** (0.11; el usuario: «demasiado estático», «todo aparece de golpe», «el aspecto en sí»): la paleta, el
  menú y la tarjeta usan los colores de la app (`EstiloMesa`: papel, tinta, gris, línea y realce, en claro y en oscuro), iconos más
  finos, esquinas de 11 pt y una sombra más suave; el menú y la tarjeta del recorte aparecen deslizándose un poco y se desvanecen
  al irse (`TarjetaMesa.aparecer` y `desaparecer`, 0,12–0,16 s); el panel de la izquierda se desliza (180 ms) y las ventanitas de
  la página aparecen con un leve movimiento. Con *Reducir movimiento* del Mac (Accesibilidad), nada se mueve.
- **El ratón sobre el documento** (`MesaMac.raton`, un monitor de eventos de la ventana, antes de que lleguen a PDFKit), según la
  herramienta: Seleccionar, sobre el texto selecciona (al soltar se cuenta lo seleccionado o, si fue un clic, la marca de debajo);
  con ⌥, un recuadro. Resaltador y Agente: igual, y fuera del texto, un recuadro. Comentario: sobre el texto, selecciona; fuera, un
  clic pone una nota. Texto: un clic pide escribir ahí y, sobre un cuadro de texto, escribe en él (0.12, como en Acrobat: el usuario
  lo pulsaba para escribir y se movía, «se ha trasladado porque sí»). Recortar: siempre un recuadro. Un cuadro de texto o una nota
  se pulsan y se arrastran con cualquier otra herramienta. **Doble clic** en un resaltado, un subrayado, un tachado o un mensaje: su
  comentario (0.12, el usuario). La paleta, el menú, la tarjeta, las barras de desplazamiento y los enlaces (con Seleccionar) siguen
  su camino. El menú y los recuadros siguen a su sitio al desplazarse y al cambiar el zoom.
- **La selección de texto es la de PDFKit** (0.13), la misma de Vista Previa: el clic y el arrastre sobre el texto siguen su
  camino hasta PDFKit y, al soltar, se cuenta lo seleccionado (`trasSeleccionar`). **Historia.** Si PDFKit recibe el clic, el Mac
  puede «reconocer» teléfonos, correos, direcciones y números que parecen teléfonos (sus *detectores de datos*): los enmarca (el
  «recuadro invisible» que vio el usuario en una celda de una factura), no deja seleccionar parte de ellos y, al pulsarlos, abre la
  app Teléfono o Mail (el usuario: «No quiero que se reconozca eso, como tampoco mail, ni nada de eso»). Para evitarlo, la 0.12
  cambió dos cosas a la vez: apagó el interruptor de PDFKit (`enableDataDetectors`, en desuso desde macOS 15) y quitó a PDFKit la
  selección para hacerla la Mesa con piezas sueltas de PDFKit, primero de punto a punto (no entraba en las tablas) y en la 0.12.2 de
  carácter a carácter (en una factura de Leroy Merlin marcaba trozos de la línea de encima y en la tabla a veces nada; vídeo del
  8/12/2026, 18:01). El usuario pidió dejar los parches y evaluar límites, salidas y alternativas (decisión 9 del documento del
  Plan): rehacer la selección de PDFKit no tiene final (adivinar el orden de lectura de las letras, que PDFKit resuelve por dentro);
  pdf.js tiene sus propios fallos de selección, obliga a rehacer la Mesa y reabre el plan del lápiz del iPad; MuPDF o PDFium son
  un visor entero; Nutrient o Apryse, de pago. La factura no tenía nada raro: guarda la tabla fila a fila, en el orden en que se
  lee. **La 0.13 prueba una sola cosa: si basta el interruptor.** El registro lo dice: al abrir la app, «detectores de datos:
  interruptor puesto, quedan apagados (macOS …)» (o que ese macOS no lo tiene); un momento después de ponerse a la vista una
  página y la siguiente, una línea por página, «detectores: doc=N pág=K enlaces añadidos=M (tel×…)», con los enlaces de teléfono,
  correo o mensajes que el PDF no traía (`revisarDetectores`, frente a los que se leen al abrirlo, `enlacesNoSeguidos`); y al
  pulsar uno, «enlace no seguido: tel: (no estaba en el PDF: detectores de datos)» o «(lo trae el PDF)». Si los detectores siguen
  y son enlaces, se quitarían al mostrarse cada página, sin tocar la selección; si no, habría que elegir entre pdf.js y la
  selección propia, con pruebas en PDF reales (facturas, temas y libros) antes de rehacer nada. El código de la selección propia
  sigue en el historial de git (2c62fc6). Los enlaces solo se siguen si llevan a otra página, a una web o a un fichero: los de
  teléfono, correo o mensajes, no (`hayEnlace`, `enlaceSeSigue` y el delegado de PDFKit, `pdfViewWillClick`). PDFKit sigue sin
  recibir el movimiento del ratón sobre el documento: el primero que entra se le da solo a la página (`web.mouseMoved`). El clic
  derecho y el clic fuerte del trackpad son de PDFKit.
- **El cursor** (0.11; el usuario: «debería cambiar el estilo cuando se pasa por encima del texto… Como Adobe»): la I sobre el
  texto, la mano sobre los enlaces (con Seleccionar), la mano abierta sobre una nota o un cuadro de texto y la doble flecha en el asa
  de su ancho, la cruz con Recortar y, fuera del texto, con el Resaltador y el Agente, la I con Texto, un bocadillo con Comentario
  fuera del texto y la mano abierta en el asa de la paleta. Antes era siempre la flecha: el teclado se queda en la página, así que
  el movimiento del ratón le llegaba a ella, que ponía la suya. Ahora el monitor atiende también `mouseMoved` y `cursorUpdate`:
  sobre el documento no siguen su camino, salvo el primero que entra (para que la página deje de marcar el botón que tuviera
  debajo; su flecha llega después y el cursor bueno se vuelve a poner); sobre la paleta, el menú, la tarjeta, las miniaturas, las
  barras de desplazamiento y entre páginas, sí. Qué botón tiene el ratón encima lo calcula el monitor (`ponerEncima`): si no, uno
  podría quedarse iluminado al salir hacia el documento. El texto de cada página se lee una vez (`textoDePagina`).
- **Registro** (0.10): cada documento que se abre (con sus páginas, si tiene texto y sus marcas), cada clic sobre el documento (la
  herramienta, la página, el punto, si había texto, la marca de debajo), lo seleccionado, los recuadros, los recortes y los cambios
  del marco quedan en `~/.tcee/mesa.log` (`RegistroMesa`; se recorta solo pasados 400 KB). Solo en el Mac; Claude lo lee por el
  puente cuando el usuario lo pide (para el «solo funciona en el primer documento», que el 8/12 ya no se repitió). **Fallos**
  (0.12): si la app se cae, lo que dice Swift al caerse (stderr, «Fatal error: …») y la pila de llamadas quedan en
  `~/.tcee/fallos.log` (`Fallos.vigilar`, al abrir la app; se recorta pasados 200 KB). **El cierre del 8/12/2026** (0.11, 17:06,
  mientras el usuario escribía una nota con las miniaturas abiertas; informe del Mac leído con su permiso en
  `~/Library/Logs/DiagnosticReports`): AppKit paró la app porque las miniaturas se pusieron al día fuera del hilo principal
  (`_AssertAutoLayoutOnAllowedThreadsOnly`). Cadena: al abrir un PDF, sus anotaciones se leen fuera del hilo principal y PDFKit
  deja apuntado en ese hilo de GCD un aviso de «anotaciones cambiadas» para un momento después; minutos más tarde, el mismo hilo
  ejecutó el estado de git (`GitMac.estado`), cuyo `waitUntilExit` hace girar el bucle del hilo, el aviso saltó allí y
  `PDFThumbnailView` recargó sus celdas fuera del hilo principal. Arreglo (0.12.1): esos avisos se anulan en el mismo hilo nada más
  leer (`MesaMac.anularAvisosPendientes`) y git espera con un semáforo (`terminationHandler`), sin girar el bucle de nadie.
- **Sin el corrector del Mac** al escribir en la Mesa (0.12): las ventanitas y el texto que se escribe en la página llevan
  `spellcheck="false"` y `autocorrect="off"` (cambiaba palabras: «continuo scroll» por «continued scrolled»).
- **El teclado se queda en la página** (los atajos de toda la app siguen valiendo): `PDFMesa` no acepta el foco y, tras un clic en el
  PDF, la envoltura se lo devuelve a la página; la página manda a la envoltura las flechas, ⌘C y el zoom, y atiende 1, 2, 3, Esc y ⌫.
  Las herramientas y los paneles también son órdenes (Ajustes › General › Atajos de teclado), sin tecla de fábrica.
- **Órdenes del puente** (`{op, …}`; «id» es del puente, así que cada documento va como «doc» y cada marca como «marca»; las
  coordenadas, en puntos del espacio de la página de PDFKit, el del propio PDF, con el origen abajo a la izquierda): `mesaAbrir
  {ruta | datos}` → `{doc, ruta, titulo, paginas, conTexto, indice: [{titulo, nivel, pagina}], marcas}` (`datos`, dentro de la
  carpeta TCEE; lo lee fuera del hilo principal: si está solo en iCloud, el Mac lo baja antes; `marcas`, las anotaciones que ya
  tenía: `{id, tipo, clase, color, lineas: [{pagina, x, y, ancho, alto}], texto, comentario, autor[, tamano]}`, tipo resaltado,
  subrayado, tachado, texto, nota u otra); `mesaMostrar {doc}` → `{pagina, paginas}` (`doc: 0`, pestaña vacía); `mesaCerrar {doc}`;
  `mesaMarco {x, y, ancho, alto, visible, activa, debajo, lado}` (`lado`: dónde van las
  miniaturas, `{x, y, ancho, alto}`, o null); `mesaIr {pagina[, x, y, ancho, alto]}` (con recuadro → `{escala, pantalla}`: dónde ha quedado a la vista); `mesaBuscar {texto}`
  → `{n, i}` (sin mayúsculas ni tildes; resalta todo y va al primero desde la página a la vista); `mesaSiguiente {paso}` → `{n, i}`;
  `mesaDesplazar {como}`; `mesaZoom {como}`; `mesaCopiar` → `{n}` (desde la 0.44, también con el visor de prueba); `mesaElegir` → `{rutas}`; `mesaReiniciar` (al cargar la página,
  también con ⌘R: olvida los documentos de antes). Marcas: `mesaMarcar {doc, marca: {id, tipo, color, lineas, comentario, texto,
  tamano}}` → `{lineas}` (tipos: resaltado, mensaje, subrayado, tachado, texto, nota y otra; las de un cuadro de texto o una nota,
  calculadas por la envoltura); `mesaQuitarMarca {doc, marca}`; `mesaOcultarMarca {doc, marca, ocultar}`; `mesaMenu {mostrar,
  botones: [{id, marcado?, apagado?, modo?, color?, menu?}], modo, color, ancla}` («|», una raya entre grupos; `menu`: el botón solo
  despliega su submenú); `mesaHerramienta {herramienta, modo, color}` (seleccionar, comentario, resaltador, texto, recortar o
  agente; resaltar, subrayar o tachar; amarillo, verde o azul); `mesaSeleccion` (la quita, también el recuadro elegido);
  `mesaRecortar {doc, pagina, x, y, ancho, alto}`; `mesaPortapapeles {texto}`; `mesaGuardar {doc, poner: [marca], quitar: [id]}` →
  lo que conteste `mesa_guardar.py`. La envoltura cuenta a la página `PantallaMesa.evento({tipo, …})`: `pagina {doc, pagina,
  paginas}`, `soltar {rutas}`, `seleccion {doc, texto, lineas, zona, ancla, pantalla}` (o `{vacia: true}`), `menu {accion[, modo,
  color]}`, `herramienta {boton[, modo, color]}`, `marcaPulsada {doc, marca, pantalla, escala[, caja, pantallaMarca, doble]}` (`doble`: doble clic en una nota o un cuadro de texto), `clicTexto
  {doc, pagina, x, y, escala, pantalla}`, `clicNota {doc, pagina, x, y, pantalla}`, `marcaMovida {doc, marca, caja, ancho}` (una nota o un
  cuadro de texto arrastrados; `ancho`: se ensanchó) y `recortado {doc, ok}` (`pantalla`: dónde, en el
  hueco; `escala`: el zoom, para escribir con la letra del PDF).
- **De prueba.** Las marcas aún no se guardan (se pierden al cerrar el documento) y la bandeja vive en la memoria de la página. Solo
  recuerda en este Mac (almacenamiento de la página) qué documentos estaban abiertos, el panel de la izquierda (abierto o no y su pestaña), el color y el modo
  del Resaltador, el tamaño de la letra del texto y los últimos temas de los mensajes. Abre únicamente PDF (epub, Word y páginas
  web, más adelante).
- **Instalar.** Cambia `app/mac/` (0.27): hace falta la tarea *Instalar o actualizar la app TCEE*. El Swift se escribió sin
  compilador (aquí solo se comprobó su sintaxis con tree-sitter): si no compila, el registro está en `app/.instalacion.log`.
  Desde la 0.14, antes de tocar la app instalada, compila y corre las pruebas del visor (`app/mac/Pruebas/`); si no compilan o
  fallan, no instala y se queda la versión anterior (`VISOR.md` §8). Desde la 0.16 enlaza PDFium (`VISOR.md` §10): si no lo
  encuentra en `~/.tcee/pdfium`, lo descarga una vez de GitHub (3,6 MB, comprobado con su suma), y si con él algo falla,
  fabrica la app sin él y lo avisa. Desde la 0.16 la app pide macOS 13.
  Info.plist lleva los textos que macOS enseña la primera vez que la app lee Documentos, Escritorio, Descargas o iCloud Drive.
- **Prueba**: `node app/pruebas/ver_mesa.js <carpeta TCEE> <salida> [tema]`, con la envoltura imitada (anota lo que se le pide):
  abrir, el marco igual al hueco, índice y página, el panel de la izquierda (cerrado al empezar; las tres rayas lo abren con sus
  pestañas fijas y lo cierran; sin índice no hay pestaña Índice; las miniaturas, justo en él; cada documento, el suyo), ⌘P,
  teclas, ocultarse con Ajustes encima y al salir, soltar, el + solo con pestañas, ⌘W, el botón Mesa del editor y sin envoltura; las
  marcas: el menú al seleccionar, el Resaltador y su submenú, 1, comentario (también cancelado), el mensaje a la bandeja (con su tema,
  sin ejecutarse) y dárselo al agente del tema desde su panel, pulsar una marca, cambiarle el color, borrarla, escribir en la página
  (sitio, letra según el zoom, A+, terminar con un clic fuera, reabrirlo), la nota de Comentario, copiar con la cita, recortar un
  recuadro, mover una nota y ensanchar un cuadro de texto (`marcaMovida`; ⌘S lleva la nota a su sitio nuevo), que un clic en un
  cuadro de texto o una nota los elige (su menú) y el doble clic o ↩ los abren, que la página ya es transparente cuando el documento
  pasa por debajo (y sigue siéndolo hasta que vuelve encima), el doble clic en un resaltado (su comentario), sin corrector en las
  ventanitas, las herramientas de un solo uso que vuelven a Seleccionar (Texto, Comentario, Recortar y Agente), tachar en rojo, la
  paleta, Esc, ⌘S de prueba y con el guardado activado (`TCEE_PRUEBA_GUARDA`), y cerrar con cambios; claro y oscuro.
- **Comprobado por el usuario**: 0.8, la vista cae justo en el hueco; 0.8.1, «todo parece funcionar correctamente»; 0.9 (8/12/2026):
  compila, el menú sale junto a lo seleccionado, el recuadro sobre una figura funciona, los colores de los subrayados se ven bien,
  Recortar se pega bien en GoodNotes y un PDF con anotaciones de Acrobat se lee bien. Marcar en un segundo documento falló una vez y
  luego funcionó (vídeo del usuario).
  0.10 (8/12/2026): «se mueve la paleta, escribo texto, el recorte funciona y el mensaje se deja»; pidió lo de la 0.11 (el Resaltador
  pulsado otra vez, el panel fijo, mover notas y textos, el cursor y menos estático) y, en su vídeo, preguntó por qué «se recarga»
  el PDF (el fotograma sin documento) y enseñó la tarjeta del recorte tapando la paleta.
  0.11 (8/12/2026, dos vídeos): compila; la I sobre el texto; arrastrar notas y cuadros de texto, ensancharlos y escribir con doble
  clic; el panel que se desliza; ningún botón se queda iluminado; el documento ya no parpadea (en sus vídeos, ningún fotograma sin
  documento en diez minutos; antes, seis en tres). Pidió lo de la 0.12 y la app se cerró sola una vez (ver **Fallos**). El PDF de
  Amazon que «no detecta el texto» es una imagen (lo hizo jsPDF, sin texto): la Mesa ya lo decía; para seleccionar en esos PDF haría
  falta reconocer el texto (OCR con Vision, como Vista Previa), más adelante.
  0.12 (8/12/2026, vídeo): «Todo parece funcionar perfectamente», salvo seleccionar dentro de una tabla, que la 0.12.2 empeoró
  (vídeo de las 18:01: trozos que no eran en una factura de Leroy Merlin y, en su tabla, a veces ni selección ni menú).
  **Por comprobar (0.13)**, con la factura de Leroy Merlin: que compila; pasar el ratón por el teléfono de la cabecera y por un
  código de la tabla (sin recuadros) y pulsarlos (no se abre Teléfono); seleccionar dentro de la tabla y en «Condiciones de venta»
  (como en Vista Previa), con doble y triple clic y ⇧ y clic; que el menú sale al soltar; y las líneas «detectores» de
  `~/.tcee/mesa.log`, que Claude lee por el puente. Lo demás de la 0.12 (miniaturas, tachar en rojo, doble clic en un resaltado,
  herramientas que vuelven a Seleccionar, Texto sobre un cuadro de texto, sin corrector) no cambia; si la app se cae,
  `~/.tcee/fallos.log`.
  0.13 (8/12/2026, 19:21, probada por el usuario): ya no se abre Teléfono, pero el interruptor no basta (el registro dice que
  los detectores quedan apagados y los clics siguen trayendo enlaces `tel:` que no están en el PDF) y, donde PDFKit no reconoce
  texto, sale el recuadro de la regla propia del Resaltador (pulsar sin letra debajo, recuadro).
- **Visor propio (decisión 11 del Plan, 8/12/2026).** El visor de Apple se cambiará por uno propio sobre PDFium, por fases y
  detrás de un interruptor en Ajustes, sin tocar la página web (el contrato del puente está en `VISOR.md` §6). Cómo está hecho,
  sus pruebas y el corpus de PDF: `VISOR.md`; aquí se anota, versión a versión, lo que cambia para el usuario. Fase F0 en
  marcha: la app aún no cambia.
  **0.14 (8/12/2026, de prueba)**: la app no cambia; el instalador compila `TCEE.swift` con `app/mac/Visor/` y pasa antes las
  pruebas del visor. **Por comprobar (0.14)**: que la tarea muestra «Pruebas del visor: 842 de 842 aciertan» antes de
  «✅ TCEE 0.14 está en…», y que la app se abre y la Mesa va como en la 0.13.
  Probada por el usuario (8/12/2026, 22:48): «Pruebas del visor: 842 de 842 aciertan» y la Mesa, como en la 0.13 (vídeo de
  las 22:50: seleccionar y resaltar dentro de la tabla, zoom, varias páginas). Siguen las dos cosas de Apple: el número de la
  factura de Obramat abre un enlace «tel:» que el filtro para, y al seleccionar en una celda sale un marco azul redondeado.
  **0.15 (8/12/2026, de prueba)**: la Mesa no cambia; apunta en `~/.tcee/mesa.log` cuánto tarda en abrir, cómo va al
  desplazarse y al seleccionar y la memoria al cerrar (líneas «medida», `VISOR.md` §9), para saber qué tiene que igualar el
  visor propio. **Por comprobar (0.15)**: que la tarea dice «Pruebas del visor: 860 de 860 aciertan»; después, con el modo de
  medida puesto por Claude, unos cinco minutos con el libro de De Grauwe («Economis of Monetary Union -- DE GRAUWE (2020).pdf»,
  en Bibliografía TCEE › Economía Internacional): abrirlo y esperar a ver la primera página; bajar con el trackpad hasta el
  final y volver arriba; ⌘+ dos veces, bajar unas páginas y ⌘0; seleccionar arrastrando un párrafo y unas filas de una tabla;
  cerrar la pestaña y volver a abrirlo cinco veces. Avisar a Claude al acabar: él lee el registro y aparta el modo de medida.
  Probada por el usuario (8/12/2026, 23:31): «Pruebas del visor: 860 de 860 aciertan»; siguió el protocolo con el libro de
  De Grauwe y con el artículo del KOF (tres vídeos) y no notó diferencias, como se esperaba: siguen los recuadros, las
  tablas y las «selecciones corridas en espacios largos». Lo que dicen el registro y los vídeos (`VISOR.md` §1, §7 y §9): el
  libro es un escaneado y sus páginas 215 a 257 no tienen texto: Apple lo reconoce por dentro, tarde y no siempre, así que
  ahí la Mesa casi nunca selecciona y el Resaltador hace recuadro (26 de 33 veces); en las tablas, el texto va por filas,
  también para PDFium; la memoria se queda en 1,1 GB después de cerrarlo todo. Claude apartó el modo de medida y añadió el artículo del KOF al corpus de pruebas.
  **0.16 (9/12/2026, de prueba)**: la Mesa no cambia a la vista. La app lleva PDFium dentro (la biblioteca con la que Chrome
  dibuja los PDF, versión chromium/8193) y, al abrir un PDF en la Mesa, lo abre también con él, dibuja la página 1 y lo
  apunta en `~/.tcee/mesa.log` (línea «pdfium»), con la imagen en `~/.tcee/pdfium/ultima-pagina-1.png`. Es la puerta 0 del
  visor propio. **Por comprobar (0.16)**: que la tarea dice «PDFium 160.0.8193.0 (chromium/8193)…» y «Pruebas del visor:
  907 de 907 aciertan (…; motor probado con PDFium)», sin «Aviso: la app se fabrica sin PDFium»; después, abrir un PDF
  cualquiera en la Mesa y avisar a Claude, que lee la línea del registro y mira la imagen. Si la tarea avisa de que va sin
  PDFium, la app funciona como la 0.15: decírselo a Claude.
  Probada por el usuario (9/12/2026, 09:17): «PDFium 160.0.8193.0 (chromium/8193)…» y «Pruebas del visor: 907 de 907
  aciertan (…; motor probado con PDFium)», sin aviso. Abrió dos PDF: PDFium dio las mismas páginas y el mismo tamaño que
  PDFKit y dibujó cada página 1 en unos 20 ms; la imagen del libro de De Grauwe sale bien. Puerta 0 superada: F0 hecha.
  **0.17 (9/12/2026, de prueba)**: la Mesa no cambia a la vista. Empieza F1: el motor del visor propio abre documentos que
  duran, lee las letras de cada página (y marca las que añade PDFium por su cuenta: espacios en los huecos y saltos de
  renglón) y sabe qué letra hay bajo un punto. Las pruebas al instalar lo comprueban con un PDF de prueba y, solo para
  informar, con los 15 PDF del corpus que hay en este Mac (los compara con lo que dio PDFium en la nube con esos mismos
  ficheros, `~/.tcee/corpus/motor.json`). **Por comprobar (0.17)**: que la tarea dice «Pruebas del visor: 1117 de 1117
  aciertan (…; motor probado con PDFium)» y, debajo, una línea «Corpus del usuario (solo informa…)»; después, abrir en la
  Mesa el libro de De Grauwe y avisar a Claude, que lee el registro. Si la tarea falla o avisa de que va sin PDFium, decírselo
  a Claude: la app se queda en la 0.16 o funciona como ella.
  Probada por el usuario (9/12/2026, 10:01): «Pruebas del visor: 1117 de 1117 aciertan (…; motor probado con PDFium)» y
  «Corpus del usuario …: 3012 de 3012 coinciden con la nube en 15 documentos; 1.1 s». Con el libro de De Grauwe, PDFium leyó
  las letras de la página 1 en 7 ms (4019, de ellas 78 añadidas por PDFium y 4 guiones, como en la nube).
  **0.18 (9/12/2026, de prueba)**: la Mesa no cambia a la vista. Acaba F1: el motor del visor propio lee también los
  enlaces que trae el PDF, su índice y si tiene texto, y busca sin distinguir mayúsculas ni tildes (como la búsqueda de
  ahora) y encontrando las palabras partidas con guion a final de renglón, que la de PDFium no encuentra. **Por comprobar
  (0.18)**: que la tarea dice «Pruebas del visor: 1199 de 1199 aciertan (…; motor probado con PDFium)» y, debajo, la línea
  «Corpus del usuario (solo informa…)»; después, abrir en la Mesa el artículo del KOF y avisar a Claude, que lee el
  registro (la línea «pdfium» compara el índice con el de PDFKit). Si la tarea falla o avisa de que va sin PDFium,
  decírselo a Claude: la app se queda en la 0.17 o funciona como la 0.15.
  Probada por el usuario (9/12/2026, 10:45): «Pruebas del visor: 1199 de 1199 aciertan (…; motor probado con PDFium)» y
  «Corpus del usuario …: 3190 de 3190 coinciden con la nube en 15 documentos; 0.7 s». PDFium ve el mismo índice que el
  visor de Apple en los PDF que abrió (3, 38 y 0 entradas). Puerta 1 superada: F1 hecha. Su vídeo («Prueba») es aún el
  visor de Apple: en las tablas del KOF, palabras cortadas por la mitad en la página girada, un recuadro al resaltar
  números y bloques enteros en la tabla girada; quedan como casos de F3 (`VISOR.md` §7).
  **0.19 (9/12/2026, de prueba)**: empieza F2. En Ajustes › Mesa, *Motor del visor*: «Apple» (el de siempre) o «PDFium (de
  prueba)», el visor propio, que de momento solo lee: desplazar, zoom (pellizco, ⌘+, ⌘− y ajustar al ancho), pestañas,
  índice e ir a una página. Se aplica al recargar la app (⌘R o el botón *Recargar ahora*); los documentos que estaban
  abiertos se vuelven a abrir solos, con el visor elegido. Para buscar, ver miniaturas, seleccionar o marcar, el de Apple. Gestiona la memoria con las reglas R1, R2,
  R5 y R8 de la pestaña «Memoria del visor» del Plan (`VISOR.md` §9): R3 y R4, en la 0.20. **Por comprobar (0.19)**: que la
  tarea dice «Pruebas del visor: 1271 de 1271 aciertan (…; motor probado con PDFium)»; después, con el visor de prueba,
  leer el libro de De Grauwe de principio a fin, hacer zoom, cambiar de pestaña con otro PDF y volver, y contar a Claude
  (mejor con un vídeo y la hora) lo que no vaya fino: páginas en blanco, borrosas que no se aclaran, saltos o tirones.
  Claude lee las líneas «memoria» y «lectura» del registro.
  Probada por el usuario (9/12/2026, 13:23–13:29): 1271 de 1271 y el corpus igual que la nube (3190 de 3190). Funciona,
  pero «se ve ligeramente más borroso que Apple»; la memoria llegó a 633 MB (la meta es 500) y, al cambiar de visor, tardó
  unos 40 s en bajar (`VISOR.md` §9, resultado de la 0.19).
  **0.19.1 (9/12/2026, de prueba)**: solo nitidez. Las páginas del visor de prueba caen justas en los píxeles de la
  pantalla y la imagen de cada una se pinta tal cual, sin suavizar (mientras llega la de un zoom nuevo, la anterior se
  estira, como antes). El registro de la Mesa añade una línea «nitidez» (de prueba; se quita en F5). Nada más cambia: la
  memoria va en la versión siguiente. **Por comprobar (0.19.1)**: que la tarea dice «Pruebas del visor: 1287 de 1287
  aciertan (…; motor probado con PDFium)»; después, con el visor de prueba, abrir el libro de De Grauwe y el artículo del
  KOF, mirar si se ve tan nítido como con Apple y, para comparar, dos capturas de pantalla (⌘⇧4, no vídeo) de la misma
  página al mismo zoom, una con cada visor, con la hora. Claude lee las líneas «nitidez» del registro.
  Probada por el usuario (9/12/2026, 14:38–14:43): 1287 de 1287 y el corpus igual. No actuó: «A proximidad, la diferencia
  persiste pero es más sutil. En la lejanía, la diferencia persiste y es más notable». El registro dijo «páginas pintadas
  píxel a píxel 0 veces»: la escala se leía de un sitio que no lleva el zoom (`VISOR.md` §11).
  **0.19.2 (9/12/2026, de prueba)**: corrige la 0.19.1, que no llegó a actuar. Mismo cambio: cada página del visor de
  prueba, justa en los píxeles de la pantalla y sin suavizar. Quedará una diferencia menor que no es de la app sino de
  PDFium, que dibuja las letras algo menos negras que el Mac (`VISOR.md` §9, «Nitidez»). **Por comprobar (0.19.2)**: que
  la tarea dice «Pruebas del visor: 1289 de 1289 aciertan (…; motor probado con PDFium)»; después, las mismas capturas
  que con la 0.19.1 (⌘⇧4, la misma página al mismo zoom, una con cada visor, con la hora). Claude las mide con
  `scripts/visor/nitidez_capturas.py` y lee las líneas «nitidez» del registro.
  Probada por el usuario (9/12/2026, 14:56–15:01): 1289 de 1289. «La nitidez con zoom y sin se ha aproximado mucho más,
  tanto entre sí como con el del Visor de Apple»; sus capturas de PDFium salen idénticas a lo que dibuja PDFium. Pero «la
  transición entre estados […] se ha hecho mucho más brusca», sobre todo mientras mantiene el pellizco.
  **0.19.3 (9/12/2026, de prueba)**: el pellizco. Mientras pellizcas, el visor vuelve a dibujar las páginas que se ven al
  zoom de ese momento (como mucho unas siete veces por segundo, y una vez más si dejas los dedos quietos sin soltar), en
  vez de esperar a que levantes los dedos. **Por comprobar (0.19.3)**: que la tarea dice «Pruebas del visor: 1289 de 1289
  aciertan (…; motor probado con PDFium)»; después, pellizcar en el libro de De Grauwe y en el KOF, también parando con
  los dedos en el trackpad, y comparar con el visor de Apple: si la página se aclara sin soltar y si el paso de un zoom
  a otro sigue siendo brusco o va a tirones. Claude lee las líneas «nitidez» (peticiones durante el pellizco) y
  «memoria» del registro.
  Probada por el usuario (9/12/2026, 15:10–15:12): 1289 de 1289. «Genial. Todo perfecto». El registro confirma que
  redibuja durante el pellizco. La memoria, igual: 685 MB con el libro a las 15:12 (la meta es 500).
  **0.20 (9/12/2026, de prueba)**: solo mide la memoria; nada cambia en la Mesa. Tras cada línea «memoria», otra
  («memoria desglose») dice en qué se va la huella: la memoria que la app tiene en uso, la que ha soltado y el Mac aún no
  ha recogido, la que reserva el sistema al pintar (gráficos y cachés) y las imágenes que se han hecho entretanto. Con
  todo quieto, dos líneas más (a los 30 y 60 s). **Por comprobar (0.20)**: que la tarea dice «Pruebas del visor: 1293 de
  1293 aciertan (…; motor probado con PDFium)»; después, con el visor de prueba, bajar deprisa por el libro de De Grauwe
  (unas cien páginas), pellizcar un poco y quedarse un minuto sin tocar nada; luego, cambiar al visor de Apple y volver.
  Decir a Claude la hora. Después se valora con el usuario si merece la pena tanto rigor con la memoria (lo pidió el
  9/12 a las 15:24).
  Probada por el usuario (9/12/2026, 16:05–16:11): 1293 de 1293. Diagnóstico (`VISOR.md` §9): lo que sobra es memoria
  que el visor ya soltó y el Mac guarda un rato; lo que usa de verdad llegó como mucho a 415 MB. Con el usuario (20:16),
  la meta de memoria pasa a medirse por la memoria en uso (≤ 500 MB) y por la total al minuto de parar (≤ 500 MB).
  **0.21 (9/12/2026, de prueba)**: cada página pide su memoria una sola vez (PDFium dibuja directamente en la de la
  imagen, sin copia). Nada cambia en la Mesa. **Por comprobar (0.21)**: que la tarea dice «Pruebas del visor: 1296 de
  1296 aciertan (…; motor probado con PDFium)»; después, la misma prueba que con la 0.20 (bajar deprisa unas cien
  páginas del libro de De Grauwe, un pellizco, un minuto quieto, y el visor de Apple y vuelta), con la hora. Claude
  compara las líneas «memoria desglose» con las de la 0.20.
  Probada por el usuario (9/12/2026, 20:25–20:29): 1296 de 1296. Con la app recién abierta, el visor de prueba llegó a
  487 MB (con la 0.20, 776, aunque con las páginas más grandes en pantalla) y, al cerrarlo, la app volvió a 96 MB (antes,
  343): cumple la meta de memoria en esa prueba, por 15 MB. El visor de Apple dejó ocupados unos 750 MB después de usarlo
  (`VISOR.md` §9, «Memoria: resultado de la 0.21»).
  **0.22 (10/12/2026, de prueba)**: R3 en el visor de prueba. Una pestaña que lleva un rato sin estar a la vista (porque
  hay otra pestaña delante o porque la app está en otra sección) suelta su documento y sus páginas y se queda con una foto
  pequeña de lo que enseñaba; al volver, la foto se ve al instante y la página nítida llega enseguida, en el mismo sitio y
  con el mismo zoom. Si el PDF cambió mientras tanto (un tema recompilado), se ve el nuevo. El rato es de 5 s en las
  versiones de prueba, a petición del usuario (10/12/2026, «luego lo aumentamos»), y de 2 minutos al terminar (F5).
  **Por comprobar (0.22)**: que la tarea dice «Pruebas del visor: 1325 de 1325 aciertan (…; motor probado con PDFium)»;
  después, con el visor de prueba y dos PDF abiertos (el libro de De Grauwe y otro): 1) mirar una página del libro, pasar a
  la otra pestaña, contar diez segundos y volver: la misma página, un instante algo borrosa y enseguida nítida, en el
  mismo sitio y con el mismo zoom; 2) lo mismo volviendo antes de 5 s: nada que notar; 3) ir a otra sección de la app
  (Temas, por ejemplo) diez segundos y volver a la Mesa: como en 1; 4) si se quiere, con un tema abierto en la Mesa,
  pasar a otra pestaña, recompilar ese tema y volver: su versión nueva. Decir a Claude la hora; un fallo sería ver una
  pestaña en blanco, en otra página o con otro zoom al volver, o una espera larga.
  Probada por el usuario (10/12/2026, 10:05–10:10): 1325 de 1325. R3 funciona: cada pestaña se vació a los 5 s de dejar de
  verse y, al volver, estuvo nítida en menos de una décima de segundo. Pero la pestaña que se miraba, vaciada con la app en
  otra sección, dejó unos 125 MB sin soltar (`VISOR.md` §9, «R3: resultado de la 0.22»).
  **0.22.1 (10/12/2026, de prueba)**: solo mide; nada cambia en la Mesa. La línea «memoria desglose» dice además cuántas
  imágenes de página siguen vivas y cuántas de ellas están en el cupo: si hay más vivas que en el cupo, las retiene otro.
  **Por comprobar (0.22.1)**: que la tarea dice «Pruebas del visor: 1326 de 1326 aciertan (…; motor probado con PDFium)»;
  después, con el visor de prueba: 1) abrir el libro de De Grauwe, bajar unas páginas, ir a otra sección de la app diez
  segundos, volver a la Mesa y dejarla un minuto sin tocar; 2) abrir un segundo PDF, pasar a él, esperar diez segundos y
  dejarlo un minuto sin tocar. Decir a Claude la hora.
  Probada por el usuario (10/12/2026, 10:27–10:32): 1326 de 1326. Lo retiene la vista que pinta las páginas: lo que
  dibujó sigue vivo hasta que se redibuja entera (al cambiar de documento), y con la Mesa oculta no se redibuja
  (`VISOR.md` §9, «Las imágenes vivas: resultado de la 0.22.1»).
  **0.22.2 (10/12/2026, de prueba)**: cuando la pestaña que se miraba se vacía con la app en otra sección, la vista que
  pinta las páginas se cambia por una nueva, y la vieja se va con lo que retenía; al volver, la nueva se coloca en la misma
  página, el mismo punto y el mismo zoom. **Por comprobar (0.22.2)**: que la tarea dice «Pruebas del visor: 1326 de 1326
  aciertan (…)»; después, la misma prueba que con la 0.22.1 (el libro solo, bajar unas páginas, otra sección diez segundos,
  volver y un minuto quieto; luego un segundo PDF, diez segundos y otro minuto quieto), con la hora. Un fallo sería volver
  a otra página, con otro zoom o en blanco.
  Probada por el usuario (10/12/2026, 10:40–10:45): 1326 de 1326. Funciona: tras vaciar la pestaña que se miraba con la app
  en otra sección no queda ninguna imagen retenida (antes, 63 MB), y al volver, el mismo zoom y nada de más. El usuario vio
  que vuelve a la misma página y altura, pero no a la misma posición a lo ancho (vuelve centrada): pendiente.
  **0.23 (10/12/2026, de prueba)**: R4. Cuando macOS avisa de que le falta memoria, el visor de prueba tira las páginas
  guardadas salvo las que se ven, recicla sus documentos y devuelve al Mac lo que ya no usa; con el aviso grave, además,
  vacía ya las pestañas que no se ven. Menú nuevo **Pruebas** (de prueba): *Fingir aviso de memoria* (⌃⌥⌘M) y *Fingir aviso
  grave de memoria* (⌃⌥⇧⌘M). **Por comprobar (0.23)**: que la tarea dice «Pruebas del visor: 1326 de 1326 aciertan (…)»;
  después, con el visor de prueba, el libro de De Grauwe y otro PDF: 1) mirando el libro, ⌃⌥⌘M: la página que se ve sigue
  igual; 2) ⌃⌥⇧⌘M: sigue igual; 3) pasar a la otra pestaña: su foto y enseguida la página nítida. Decir a Claude la hora. Un
  fallo sería que la app se cerrara o se atascara, o que la página a la vista se quedara en blanco.
  Probada por el usuario (10/12/2026, 10:55–10:59): 1326 de 1326; no notó nada al fingir los avisos (lo correcto). La
  memoria de la app solo bajó con el primer aviso (536 → 257 MB): la vista retiene lo que dibujó y lo soltado se queda un
  rato en el asignador del Mac (`VISOR.md` §9, «R4: resultado de la 0.23»).
  **0.23.1 (10/12/2026, de prueba)**: cada pestaña del visor de prueba guarda también su posición a lo ancho, y al volver a
  ella (al cambiar de pestaña o tras vaciarse) se ve lo mismo que antes, no la página centrada. **Por comprobar (0.23.1)**:
  que la tarea dice «Pruebas del visor: 1328 de 1328 aciertan (…)»; después, con el visor de prueba y dos PDF: en el libro,
  ampliar hasta que la página no quepa a lo ancho y llevarla a un lado; 1) pasar a la otra pestaña y volver; 2) irse a otra
  sección diez segundos y volver: en los dos casos, la misma página, la misma altura, el mismo lado y el mismo zoom. Decir a
  Claude la hora.
  Instalada a las 11:08 (1328 de 1328) y probada por el usuario de 11:09 a 11:11 (10/12/2026): «Funciona perfectamente».
  **0.24 (10/12/2026, de prueba)**: el visor de prueba pide la memoria de cada página directamente al sistema, sin pasar por
  el almacén común de memoria (malloc), y al soltar la página vuelve al Mac en el acto; antes, el almacén a veces la apartaba
  un rato y la app seguía contándola (hasta 336 MB en la prueba de la 0.23.1). El resto de la app sigue igual. **Por comprobar
  (0.24)**: que la tarea dice «Pruebas del visor: 1333 de 1333 aciertan (…)»; después, la misma prueba que con la 0.23.1:
  con el visor de prueba, el libro de De Grauwe y otro PDF; en el libro, ampliar mucho y bajar unas páginas; pasar al otro
  PDF unos segundos y volver al libro; irse a otra sección diez segundos y volver; y dejarlo un minuto quieto. Decir a Claude
  la hora y si las páginas tardan más en verse nítidas. Un fallo sería que tardaran más, que alguna se quedara en blanco o
  que la app se cerrara.
  Probada por el usuario (10/12/2026, instalada a las 11:39, 1333 de 1333; prueba de 11:40 a 11:45, con los dos avisos
  fingidos): «Funciona como antes, nada blanco»; no nota que tarden más. Las páginas devuelven su memoria en el acto; lo que
  aún queda apartado (~180 MB) es memoria de trabajo de PDFium (`VISOR.md` §9, «Resultado de la 0.24»).
  **0.25 (10/12/2026, de prueba)**: mientras se desplaza, en los dos visores (el de prueba y el de Apple), un reloj
  comprueba 125 veces por segundo si la app responde a tiempo y apunta en el registro cada vez que se queda parada más de un
  fotograma: la medida de fluidez para la prueba final de esta fase. No cambia nada de lo que se ve. **Por comprobar
  (0.25)**: que la tarea dice «Pruebas del visor: 1337 de 1337 aciertan (…)»; después, con el visor de prueba y el libro de
  De Grauwe a su tamaño normal: 1) bajar deprisa con el trackpad unas cien páginas; 2) un minuto leyendo despacio, bajando
  poco a poco; 3) ampliar con el pellizco y moverse un poco; 4) si se quiere, en Ajustes › Mesa, el visor de Apple, y repetir
  el paso 1. Decir a Claude la hora. Un fallo sería que algo se viera distinto, se atascara o se cerrara.
  Probada por el usuario (10/12/2026, instalada a las 12:03, 1337 de 1337; prueba de 12:05 a 12:07, con el paso 4): «Todo
  perfecto». El visor de prueba no se atascó ni una vez bajando 137 páginas en 4,8 s; el de Apple, una (17 ms) bajando 131
  en 11,9 s (`VISOR.md` §9, «Resultado de la 0.25»). El usuario descartó medir el tiempo en blanco (12:08).
  **0.26 (10/12/2026, de prueba)**: en el visor de prueba, mientras llega la página nítida, se ve primero una versión
  pequeña de la página, estirada y borrosa (unos 0,5 MB, como las miniaturas), en vez de la página en blanco. **Por
  comprobar (0.26)**, corto, como pidió el usuario (15:19): que la tarea dice «Pruebas del visor: 1340 de 1340 aciertan
  (…)»; con el visor de prueba, bajar deprisa por el libro de De Grauwe y decir a Claude la hora y si las páginas se ven
  borrosas un momento en vez de en blanco. Un fallo sería que alguna página se quedara borrosa o en blanco al pararse.
  Probada por el usuario (10/12/2026, instalada a las 15:35, 1340 de 1340; prueba de 15:36 a 15:39): más fluido que el de
  Apple; casi todas las páginas se ven primero borrosas, pero bajando muy deprisa queda alguna en blanco; al parar, todo
  nítido (`VISOR.md` §9, «Resultado de la 0.26»).
  **0.27 (10/12/2026, de prueba)**: con mucho zoom (más de unas 2,4 veces en una pantalla Retina), lo que se ve de la página
  se dibuja nítido por trozos, en vez de estirar la página entera; y las versiones pequeñas se piden con tres pantallas de
  antelación hacia donde se baja, para que no queden páginas en blanco. **Por comprobar (0.27)**, corto: que la tarea dice
  «Pruebas del visor: 1346 de 1346 aciertan (…)»; con el visor de prueba y el libro de De Grauwe, bajar muy deprisa y, en
  alguna página, ampliar mucho y moverse por ella. Decir a Claude la hora, si quedan páginas en blanco y si con mucho zoom
  se ve nítido o se nota alguna raya o salto entre partes de la página. Un fallo sería que se viera peor que antes o que
  la app se cerrara.
  Probada por el usuario (10/12/2026, instalada a las 16:00, 1346 de 1346; prueba de 16:01 a 16:06): sin atascos, nítido
  y rápido; con zoom, sin saltos; bajando muy deprisa aún queda alguna página en blanco (`VISOR.md` §9, «Resultado de la
  0.27»).
  **0.28 (10/12/2026, de prueba)**: el visor de prueba tiene miniaturas en el panel lateral, como el de Apple: una columna
  con el número de cada página debajo, la página que se lee marcada y el panel siguiéndola; un clic en una miniatura lleva
  a su página. **Por comprobar (0.28)**, corto: que la tarea dice «Pruebas del visor: 1353 de 1353 aciertan (…)»; con el
  visor de prueba y el libro de De Grauwe, abrir el panel lateral en Miniaturas, recorrerlo, pulsar alguna miniatura y
  bajar por el libro mirando si el panel sigue a la página. Decir a Claude la hora y lo que se note. Un fallo sería una
  miniatura que no llega nunca, un clic que no lleva a su página o que la app se cierre.
  Probada por el usuario (10/12/2026, instalada a las 16:46, 1353 de 1353; prueba de 16:47 a 16:51, con vídeo): «Todo va
  muy bien, el panel sigue a la página»; la miniatura marcada no queda en medio, que sería lo ideal (`VISOR.md` §9,
  «Resultado de la 0.28»).
  **0.28.1 (10/12/2026, de prueba)**: mientras se lee, la miniatura de la página marcada queda en medio del panel (en las
  primeras y últimas páginas, lo más cerca que se pueda); al pulsar una miniatura, el panel no se mueve. **Por comprobar
  (0.28.1)**, corto: que la tarea dice «Pruebas del visor: 1355 de 1355 aciertan (…)»; con el panel en Miniaturas, bajar y
  subir por el libro mirando si la marcada queda en medio, y pulsar alguna para ver que el panel no se mueve. Decir a Claude
  la hora y lo que se note.
  Probada por el usuario (10/12/2026, instalada a las 16:59, 1355 de 1355; prueba de 16:59 a 17:01): «Todo lo implementado
  funciona perfecto y se ve natural»; al pulsar una miniatura que se veía a medias al pie del panel, se quedó medio fuera.
  **0.28.2 (10/12/2026, de prueba)**: al pulsar una miniatura que se ve a medias, el panel se mueve lo justo para enseñarla
  entera; si se ve entera, no se mueve. **Por comprobar (0.28.2)**, corto: que la tarea dice «Pruebas del visor: 1357 de
  1357 aciertan (…)»; con el panel en Miniaturas, pulsar una miniatura que se vea a medias (arriba o abajo) y otra que se
  vea entera. Decir a Claude la hora y lo que se note.
  Probada por el usuario (10/12/2026, instalada a las 17:05, 1357 de 1357; prueba a las 17:06): «Todo perfecto».
  **0.29 (10/12/2026, de prueba)**: el visor de prueba busca en el documento, como el de Apple: la caja «Buscar en el
  documento» encuentra lo escrito en todo el libro sin distinguir mayúsculas ni tildes (y las palabras partidas a final de
  renglón), lo resalta en amarillo (el actual, en naranja), va al primero desde la página a la vista y ↩, ⇧↩ o las flechas
  pasan al siguiente o al anterior; la cuenta dice «3 de 12», «Nada» o, si tarda, «Buscando…». En las páginas que son solo
  una foto no halla nada. **Por comprobar (0.29)**, corto: que la tarea dice «Pruebas del visor: 1362 de 1362 aciertan
  (…)»; con el visor de prueba y el libro de De Grauwe, buscar una palabra que salga mucho (p. ej. *inflation*) y otra
  poco (p. ej. *Mundell*), pasar por varios resultados y volver a buscar la primera. Decir a Claude la hora y lo que se
  note. Un fallo sería que no encontrara algo que se ve en una página con texto, que el resaltado cayera fuera de la
  palabra, que la app se quedara parada o que se cerrara.
  Probada por el usuario (10/12/2026, instalada a las 17:18, 1362 de 1362; prueba de 17:19 a 17:22): «Todo genial».
  *inflation*: 364 resultados en 1,4 s la primera vez y en 0,29 s la segunda; *Mundell*: 17, en 0,07 s.
  **0.30 (10/12/2026, de prueba)**: al bajar muy deprisa con el visor de prueba, menos páginas en blanco: al motor nunca
  se le piden dos páginas nítidas a la vez (el otro hueco queda para las versiones pequeñas, borrosas, que así llegan
  antes) y las pequeñas se piden seis pantallas por delante en vez de tres. Además, al instalar, la tarea mide cuánta
  memoria deja apartada el motor tras dibujar 80 páginas del libro de De Grauwe, con el Mac como viene y con dos ajustes
  que le piden devolverla antes; solo informa (en el registro de la instalación), añade unos 15–20 s y no cambia la app.
  **Por comprobar (0.30)**, corto: que la tarea dice «Pruebas del visor: 1365 de 1365 aciertan (…)» y, después, tres
  líneas «Memoria apartada (…)»; con el visor de prueba y el libro de De Grauwe, bajar muy deprisa de principio a fin una
  vez, mirando si quedan páginas en blanco. Decir a Claude la hora y lo que se note. Un fallo sería ver más páginas en
  blanco que antes, que las nítidas tardaran mucho más en llegar al parar o que la app se quedara parada.
  Probada por el usuario (10/12/2026, instalada a las 17:49, 1365 de 1365; prueba de 17:51 a 17:53): «Se ven páginas en
  blanco, no sé si más o menos. Pero se ven. Por lo demás, todo funciona como antes»; le pareció que el desplazamiento
  hacia abajo con el trackpad reaccionaba menos, sin saber si por el gesto. Según el registro, algo menos de páginas en
  blanco en tres de cuatro bajadas y ningún atasco bajando sin pellizco. La medida de la memoria: con el ajuste
  `MallocSpaceEfficient=1`, el motor deja apartados 5 MB en vez de 37, sin ir más lento.
  **0.31 (10/12/2026, de prueba)**: la app se abre con un ajuste del Mac que le hace devolver en el acto la memoria que
  suelta (`MallocSpaceEfficient=1`, en su Info.plist); en la instalación de la 0.30, con él, el motor dejaba apartados 5 MB
  en vez de 37, sin ir más lento. Al abrirse, la app apunta en su registro si lo tiene.
  **Por comprobar (0.31)**, corto: que la tarea dice «Pruebas del visor: 1366 de 1366 aciertan (…)»; con el visor de
  prueba y el libro de De Grauwe, bajar muy deprisa de principio a fin una vez y, después, dejar la app quieta un minuto
  y pico sin tocarla. Decir a Claude la hora. Un fallo sería que la app fuera más lenta o se quedara parada.
  Probada por el usuario (10/12/2026, instalada a las 22:20, 1366 de 1366; prueba de 22:22 a 22:24): «Todo
  aparentemente igual». Según el registro, la app arrancó con el ajuste y, al minuto de parar, ocupaba 352 MB (en la 0.27,
  768): la meta de 500 se cumple; ningún atasco en la prueba.
  **0.32 (11/12/2026, de prueba)**, tres cambios a la vez, como pidió el usuario: (1) al poner un libro en pantalla, el
  visor de prueba lo prepara en los ratos libres (cuando no hay nada que dibujar y no se desplaza ni se hace zoom): lee su
  texto, para que la primera búsqueda sea rápida, y guarda en disco sus versiones borrosas y su texto, solo de los tres
  últimos libros puestos en pantalla; al volver a abrirlo, las borrosas llegan del disco; (2) letras más negras, como las
  del visor de Apple, con un interruptor en Ajustes › Mesa › Letras («Más negras», por defecto, o «Como las dibuja
  PDFium»; se aplica al recargar); (3) la instalación ya no mide la memoria apartada (tarda lo de antes).
  **Por comprobar (0.32)**, unos 4 minutos: (1) la tarea dice «Pruebas del visor: 1374 de 1374 aciertan (…)»; (2) en
  Ajustes › Mesa, Motor «PDFium (de prueba)» y Letras «Más negras»; (3) abrir De Grauwe y dejarlo quieto 20 segundos;
  (4) buscar «inflation»; (5) bajar muy deprisa hasta el final y volver arriba; (6) cerrar la pestaña del libro, abrirlo
  otra vez y, nada más abrirlo, bajar muy deprisa hasta el final; (7) mirar la página 1, elegir Letras «Como las dibuja
  PDFium» y «Recargar ahora», mirar la página 1 otra vez y dejar elegidas las que se prefieran. Decir a Claude la hora,
  qué letras prefiere y si en (6) vio menos páginas en blanco que en (5). Un fallo sería que la app se quedara parada,
  que la búsqueda no encontrara lo de antes o versiones borrosas que se vieran mal (manchas o colores raros).
  Probada por el usuario (11/12/2026, instalada a las 00:57, 1374 de 1374; prueba de 00:58 a 01:02): «Noto que hay
  enganchadas en los pellizcos hacia afuera»; «Olvidamos las letras más negras. Dejamos como las dibuja Chromium y ya
  está»; «No parece haber páginas en blanco»; «La búsqueda funciona rápido». Según el registro: la primera búsqueda, en
  0,5 s (antes 1,4); casi ninguna página en blanco con las borrosas del disco; bajando muy deprisa, la memoria en uso
  llegó a 583 MB (meta: 500) y macOS avisó dos veces; las enganchadas al alejar ya estaban en la puerta 2 (VISOR.md §9).
  **0.33 (11/12/2026, de prueba)**, aprobada por el usuario a las 09:11: (1) fuera las letras más negras: el visor de
  prueba dibuja las letras como PDFium y Ajustes › Mesa ya no tiene la fila Letras; la app borra sola las versiones
  borrosas «negras» que guardó la 0.32; (2) sin cambiar nada a la vista, el registro mide en qué se va el tiempo cuando
  la pantalla se queda parada más de 50 ms (lo nuestro, lo del Mac al pasarlo a la pantalla y qué páginas se pintaban
  encogidas) y cuánto tiene el Mac preparado fuera de lo que se ve, que es lo que retiene memoria. El arreglo, en la 0.34.
  **Por comprobar (0.33)**, un minuto: (1) la tarea dice «Pruebas del visor: 1380 de 1380 aciertan (…)»; (2) con el
  visor de prueba y De Grauwe, bajar muy deprisa hasta la página 160 y volver arriba; (3) ampliar al máximo con el
  pellizco y alejar hasta ver la página entera, tres veces; (4) alejar hasta ver muchas páginas. Decir a Claude la hora.
  Un fallo sería que la app se quedara parada o que algo se viera distinto que en la 0.32 (salvo las letras).
  Probada por el usuario (11/12/2026, instalada a las 09:28, 1380 de 1380; prueba de 09:30 a 09:33). Según el registro, las
  enganchadas al alejar no son de nuestro código ni de las imágenes que llegan: el Mac encoge imágenes enormes con el
  suavizado más fino mientras se pellizca (de 0,1 a 0,33 s cada vez). La memoria, por debajo de la meta (296 MB en uso),
  aunque con menos zoom que en la 0.32.
  **0.34 (11/12/2026, de prueba)**, aprobada por el usuario a las 09:42: las páginas que hay que encoger (solo mientras se
  hace zoom y hasta que llega la nítida) se pintan con un suavizado más barato; las que se agrandan, como siempre. Se
  quita una medida que no servía.
  **Por comprobar (0.34)**, un minuto: (1) la tarea dice «Pruebas del visor: 1381 de 1381 aciertan (…)»; (2) con el
  visor de prueba y De Grauwe, pulsar ⌘+ una vez, bajar muy deprisa hasta la página 160 y volver arriba; (3) ampliar al
  máximo con el pellizco y alejar hasta ver la página entera, tres veces; (4) alejar hasta ver muchas páginas. Decir a
  Claude la hora y si al alejar se engancha menos. Un fallo sería que la app se quedara parada o que, ya quieta, alguna
  página se quedara con las letras dentadas.
  Probada por el usuario (11/12/2026, instalada a las 09:50, 1381 de 1381; prueba de 09:52 a 09:53): «Todo bien, mejor que
  antes». Según el registro: al alejar desde zooms normales ya no se engancha; desde el zoom máximo, todavía (hasta 0,47 s);
  bajando deprisa a zoom 1,43, la app llegó a 926 MB y macOS avisó de falta de memoria.
  **0.35 (11/12/2026, de prueba)**, los dos cambios a la vez, como pidió el usuario a las 10:08: (1) el límite de 256 MB
  de imágenes cuenta también las que retiene la pantalla del Mac (si retiene mucho, el visor guarda menos y deja de
  preparar páginas nítidas por delante); (2) al encoger una página se usa solo el trozo de su imagen que se está pintando.
  **Por comprobar (0.35)**, un minuto: (1) la tarea dice «Pruebas del visor: 1384 de 1384 aciertan (…)»; (2) con el
  visor de prueba y De Grauwe, pulsar ⌘+ una vez, bajar muy deprisa hasta la página 160 y volver arriba; (3) ampliar al
  máximo con el pellizco y alejar hasta ver la página entera, tres veces; (4) alejar hasta ver muchas páginas. Decir a
  Claude la hora. Un fallo sería que la app se quedara parada, rayas o cortes en las páginas mientras se aleja, o más
  páginas borrosas que antes al bajar deprisa.
  Probada por el usuario (11/12/2026, instalada a las 10:25, 1384 de 1384; prueba de 10:27 a 10:28): «Parece funcionar
  bien». Según el registro: el recorte ayuda (al alejar desde el zoom máximo, de 0,47 s a 0,18 s); el límite que cuenta lo
  retenido, no: vació el límite y salieron 747 páginas en blanco sin bajar la memoria. A las 11:05 el usuario aprobó
  rehacer el lienzo por capas (`VISOR.md` §1, camino B).
  **0.36 (11/12/2026, de prueba)**, punto de partida del lienzo por capas: (1) fuera la regla de la 0.35 en el límite de
  imágenes (vuelve el de la 0.34; el recorte se queda); (2) la prueba fija del visor: tras cada instalación, la app la hace
  sola a los 6 s de abrirse, en una ventana suya arriba a la derecha que no se queda con el teclado (unos 2 minutos: el
  mismo libro, el mismo zoom y los mismos movimientos cada vez), y deja los números en `~/.tcee/mesa.log` y en
  `~/.tcee/visor/pruebas/`; también en Pruebas › Prueba fija del visor (`VISOR.md` §9, «Prueba fija»).
  **Por comprobar (0.36)**: (1) la tarea dice «Pruebas del visor: 1387 de 1387 aciertan (…)» y avisa de la prueba fija;
  (2) a los pocos segundos de abrirse la app sale la ventana de la prueba arriba a la derecha y se cierra sola en unos 2
  minutos. Mientras tanto se puede seguir trabajando en otras apps; solo no hay que moverla ni taparla. Decir a Claude
  cuándo se cerró: Claude lee los números del registro. Un fallo sería que la ventana no saliera, que no se cerrara sola o
  que la app se quedara parada.
  Probada por el usuario (11/12/2026, instalada a las 11:59, 1387 de 1387; la prueba, sola, de 12:00 a 12:01, sin que el
  usuario dejara de trabajar): salió bien, pero en la pantalla que no es Retina, más ligera que la de leer; aun así, bajando
  deprisa, la memoria en uso pasó de la meta (430 MB de 400).
  **0.36.1 (11/12/2026, de prueba)**, arreglo de la prueba: la ventana sale siempre en la pantalla más nítida, la prueba
  apunta en qué pantalla se hizo, calienta unos segundos antes de medir y empieza a los 15 s de abrirse la app.
  **Por comprobar (0.36.1)**: (1) la tarea dice «Pruebas del visor: 1388 de 1388 aciertan (…)»; (2) a los 15 s de abrirse
  la app, la ventana de la prueba sale arriba a la derecha de la pantalla Retina y se cierra sola en unos 2 minutos; se
  puede seguir trabajando en otras apps. Decir a Claude «hecho» al cerrarse.
  Probada (11/12/2026): a las 12:14 salió otra vez en la ZOWIE, con la Retina del MacBook Air conectada; con la ZOWIE
  desconectada (12:38), en la Retina: allí el visor de ahora no cumple ninguna meta (551 MB en uso, un parón de 1,7 s al
  alejar desde el zoom máximo).
  **0.36.2 (11/12/2026, de prueba)**: cada página se pinta con la imagen que mejor le cabe (al alejar mucho, la pequeña,
  no la enorme del zoom máximo: debería quitar el parón de 1,7 s; alguna página puede verse en blanco un momento), y la
  prueba fija apunta las pantallas que hay y se coloca bien con dos.
  **Por comprobar (0.36.2)**: la tarea dice «Pruebas del visor: 1390 de 1390 aciertan (…)»; la prueba sale en la pantalla
  del MacBook aunque esté conectada la ZOWIE y se cierra sola. Decir a Claude «hecho».
  Probada (11/12/2026, 12:49, en la Retina): el parón de 1,7 s al alejar desaparece (el peor, 0,2 s); quedan parones de 0,1–
  0,2 s al pellizcar y la memoria sigue alta (591 MB en uso).
  **0.37 (11/12/2026, de prueba)**: el lienzo por capas del visor de prueba, con páginas enteras: cada página es una capa que
  amplía y encoge la tarjeta gráfica, y su memoria se suelta al salir de la pantalla. Se elige en Ajustes › Mesa › Lienzo
  («El de ahora» / «Por capas (de prueba)»; se aplica al recargar); aún sin los trozos nítidos del zoom alto ni el resaltado
  de lo buscado (0.38). La prueba fija mide los dos lienzos seguidos (unos 4 minutos).
  **Por comprobar (0.37)**: (1) la tarea dice «Pruebas del visor: 1391 de 1391 aciertan (…)»; (2) la prueba fija sale dos
  veces seguidas (primero «lienzo de ahora» y después «lienzo por capas» en el título de la ventana) y se cierra sola; (3)
  si se quiere, en Ajustes › Mesa elegir «Por capas (de prueba)», recargar y mirar un PDF: las páginas deben verse derechas
  y en orden. Decir a Claude «hecho» y, si algo se ve raro, qué.
  Probada (11/12/2026, 13:10–13:13, en la Retina): con el lienzo por capas, 124 MB menos en uso y ningún parón al alejar
  desde el zoom máximo; más fotogramas que llegan un poco tarde al desplazar (57 frente a 8), que a ojo no se notan: el
  usuario lo probó a mano («parece que va muy fino»; páginas en orden, ningún tirón, nada raro).
  **0.38 (11/12/2026, de prueba)**: en el lienzo por capas, los trozos nítidos del zoom alto y el resaltado de lo buscado
  (un amarillo transparente, algo más claro que en el lienzo de ahora: la letra se ve un poco tintada; el de ahora lo
  mezcla con la página y la letra sigue negra, pero hacerlo igual aquí obligaría a dibujar toda la ventana dentro de la
  app). Además, la prueba fija mide dónde se van los fotogramas que llegan tarde, para arreglarlos antes de que el lienzo
  por capas sea el de siempre (0.39).
  **Por comprobar (0.38)**: (1) la tarea dice «Pruebas del visor: 1393 de 1393 aciertan (…)»; (2) la prueba fija sale dos
  veces seguidas y se cierra sola; (3) con «Por capas (de prueba)» en Ajustes › Mesa, en un PDF: ampliar mucho (con el
  pellizco) y, al soltar, la letra debe verse nítida, sin costuras entre trozos; buscar una palabra: los hallazgos se ven
  en amarillo, el actual en naranja, y se lee la letra debajo. Decir a Claude «hecho» y, si algo se ve raro, qué.
  Probada (11/12/2026, 13:53–13:56, en la Retina; 1393 de 1393): el zoom alto con el lienzo por capas, nítido («Bien,
  parece que funciona»). En la prueba fija, el lienzo por capas sigue ganando en memoria (410 MB en uso frente a 556) y sin
  parones al alejar, pero casi cada página nítida que llega al desplazar hace llegar tarde un fotograma (308 frente a 8):
  el Mac tarda unos 19 ms en preparar cada página para la tarjeta gráfica, no nuestro código. El resaltado de la búsqueda,
  bien (14:11: «Respecto a la búsqueda, todo bien»).
  **0.39 (11/12/2026)**: el lienzo por capas pasa a ser el de siempre del visor de prueba (aprobado a las 14:23). En Ajustes
  › Mesa › Lienzo, «Por capas» y «El de antes (de reserva)», que queda hasta acabar las pruebas (F5). La prueba fija sigue
  midiendo los dos.
  **Por comprobar (0.39)**: (1) la tarea dice «Pruebas del visor: 1394 de 1394 aciertan (…)»; (2) la prueba fija sale dos
  veces seguidas y se cierra sola; (3) en Ajustes › Mesa › Lienzo, «Por capas» elegido y la nota «con el lienzo por
  capas». Decir a Claude «hecho» y, si algo se ve raro, qué.
  Probada (11/12/2026, 14:46–14:49; 1394 de 1394): la Mesa abre con el lienzo por capas sin elegirlo; en la prueba fija,
  610 MB de huella como mucho (918 el de antes) y ningún parón al alejar.
  **0.40 (11/12/2026, de prueba; empieza F3)**: en el visor de prueba se selecciona texto arrastrando el ratón, también de
  una página a otra si se ven las dos y hacia atrás; lo seleccionado se ve en el azul de las selecciones del Mac, partido
  donde hay un hueco grande (en una tabla, cada celda aparte; en un párrafo, cada renglón entero). Un clic sin arrastrar lo
  quita. Aún no se copia (llega en la 0.43): ⌘C con algo seleccionado lo dice. Si el arrastre llega al borde, aún no
  desplaza (0.42).
  Probada (11/12/2026, 22:21–22:29; 1528 de 1528 y la selección en el corpus, 28 de 28): «Selecciona perfectamente».
  Pedidos: al llegar al borde arrastrando, que la página se desplace y cada vez más rápido; y en la tabla de la factura,
  arrastrar hacia abajo por la columna «N°» cogió toda la cabecera (la regla de columnas, en la 0.41).
  **0.41 (11/12/2026, de prueba)**: la regla de columnas. Arrastrar hacia abajo por una columna de una tabla coge solo esa
  columna; de una columna a otra, las de en medio; de punta a punta, filas enteras. En la prosa y de una página a otra,
  como antes. Cómo probarla: en la factura, de «N°» al «1» de la primera fila (solo «N°» y «1»); bajando por las
  etiquetas del bloque de datos (solo las etiquetas); de «Número NIF:» a la columna de la derecha (filas enteras); y en
  un párrafo, como siempre. Decir a Claude «hecho» y, si algo se ve raro, qué.
  Probada (12/12/2026, 00:36–00:43; 1553 de 1553 y la selección en el corpus, 35 de 35): en la factura, bajar por la
  columna «Cantidad» coge solo esa columna; hacia la derecha, filas enteras; en la prosa y entre páginas, como antes.
  **0.42 (12/12/2026, de prueba)**: al seleccionar arrastrando, si el ratón llega junto al borde de arriba o de abajo de
  lo que se ve (unos 20 puntos antes del borde) o se sale, la página se desplaza sola y la selección sigue creciendo, cada
  vez más deprisa mientras sigas ahí, y más si sacas el ratón fuera. Al volver el ratón o soltarlo, se para. Seleccionar
  algo pegado al borde sin ir hacia él no lo dispara. La prueba fija tras instalar dura ahora unos 2 minutos (solo el
  lienzo por capas) y apunta si el Mac está en bajo consumo y lo caliente que está. Cómo probarla: en un libro, empezar a
  seleccionar y llevar el ratón al borde de abajo y dejarlo quieto unos segundos; luego, al de arriba; y con zoom, a un
  lado. Decir a Claude «hecho» y, si la velocidad no convence, si es lenta al principio o rápida después.
  Instalada el 14/12/2026 a las 09:22 (1565 de 1565); la prueba fija se hizo con el Mac en bajo consumo (298 atascos). El
  desplazamiento al borde, sin probar a mano todavía.
  **0.43 (14/12/2026, de prueba)**: para quitar los atascos al bajar, subir y cambiar el zoom, las páginas se preparan como
  las quiere la tarjeta gráfica (cada fila con su relleno y los colores en sRGB), y el Mac ya no tendría que copiarlas al
  enseñarlas. A la vista, nada cambia (ni los colores). Cómo probarla: instalar con el Mac como en la prueba anterior (en
  bajo consumo, para comparar), dejar que acabe la prueba fija y leer un rato bajando y alejando el zoom; probar también el
  desplazamiento al borde de la 0.42. Decir a Claude «hecho» y si se notan los atascos.
  Instalada el 14/12/2026 a las 09:38 (1568 de 1568): no quita los atascos (312, los mismos que con la 0.42). El paso
  siguiente, dibujar las páginas en IOSurface, está pendiente del visto bueno del usuario.
  **0.43.1 (14/12/2026, de prueba)**: el desplazamiento al borde empezaba ya a lo más deprisa por un error (el reloj se
  contaba en milésimas como si fueran segundos); ahora empieza despacio, unos dos o tres renglones por segundo, va al
  doble a los 0,6 s y llega a lo más deprisa hacia los 4 s. Cómo probarla: instalar, seleccionar arrastrando hacia abajo
  hasta el borde y quedarse ahí un rato; luego, sacar el ratón de la ventana. Decir a Claude «hecho» y si al principio
  va bien de lento. Instalada el 14/12/2026 a las 09:50 (1572 de 1572); a mano, «ahora sí va bien».
  **0.43.2 (14/12/2026, de prueba)**: contra los atascos, cada página nítida se dibuja directamente en memoria que el Mac
  enseña sin copiar (IOSurface); a la vista, nada debería cambiar. Cómo probarla: instalar con el Mac como en las pruebas
  anteriores (en bajo consumo), dejar que acabe la prueba fija y leer un rato bajando, subiendo y alejando el zoom. Mirar
  que las páginas salen derechas y con sus colores de siempre (una página con color, si hay), y decir a Claude «hecho» y
  si se notan los atascos. Instalada el 14/12/2026 a las 10:17 (1579 de 1579): en la prueba fija, de 285 atascos a 0 y
  un 24 % menos de procesador de la app; los colores, bien (el usuario, 10:21).
  **0.44 (14/12/2026, de prueba)**: copiar. Con algo seleccionado, ⌘C lo copia como texto normal: los renglones de un
  párrafo, juntos; la palabra partida a final de renglón, unida sin guion (si detrás va mayúscula o cifra, con guion); los
  títulos, las listas, las tablas y las fórmulas, cada renglón en el suyo; entre páginas, un salto. El registro solo apunta
  cuántas letras y renglones, nunca el texto. Cómo probarla: instalar, seleccionar un párrafo de un libro o artículo (mejor
  con una palabra partida), ⌘C y pegarlo en Notas o en un correo; probar también un trozo de tabla y una lista. Decir a
  Claude «hecho» y qué no sale como se esperaba. Instalada el 14/12/2026 a las 22:51 (1592 de 1592): «funciona muy bien»
  (el usuario, 22:56).
  **0.45 (14/12/2026, de prueba)**: al seleccionar o copiar de una página a otra, fuera las cabeceras, los pies y los
  números de página (lo que se repite arriba o abajo en las páginas de al lado, con los números aparte, y lo que el PDF
  marca como adorno), salvo donde empieza o acaba lo seleccionado; tampoco se pintan. El párrafo que sigue en la página
  siguiente sale junto. Los rótulos de figuras y tablas (Gráfico 3, Cuadro 2…) se quedan. Las notas al pie siguen saliendo
  en medio hasta la 0.45.1. Cómo probarla: instalar, seleccionar arrastrando desde media página hasta la siguiente en un
  artículo con cabecera o pie (KOF, el documento del Banco de España) y en un tema; mirar que la cabecera, el pie y el
  número no salen pintados, ⌘C y pegarlo. Decir a Claude «hecho» y qué no sale como se esperaba. Instalada el 14/12/2026
  a las 23:30 (1603 de 1603); con el libro de De Grauwe, escaneado, se quitaron los números de página pero no todas las
  cabeceras (el OCR parte las palabras distinto en cada página y el escaneo las mueve).
  **0.45.1 (15/12/2026, de prueba)**: las cabeceras y los pies, también en los libros escaneados: se comparan sin espacios
  ni signos, vale lo parecido (no solo lo idéntico) si la letra es del mismo tamaño, y se admite que la cabecera suba o
  baje un poco de una página a otra; los títulos justo debajo de «Recuadro 1», «Cuadro 2»… se quedan con su rótulo. Cómo
  probarla: instalar y copiar de nuevo de una página a otra en el libro de De Grauwe (y, si se quiere, en el documento
  del Banco de España, de un recuadro que sigue en otra página). Decir a Claude «hecho» y qué sale de más o de menos.
  Instalada el 17/12/2026 a las 14:41 (1606 de 1606); el usuario copió las páginas 1 a 10 de De Grauwe el 17/12 a las
  19:00: «está suficientemente bien».
  **0.45.2 (18/12/2026, de prueba)**: al copiar, las notas al pie van al final de lo copiado, tras un renglón en blanco,
  cada una en su renglón y con un espacio tras su número si va pegado; lo que sigue de una nota en la página siguiente
  va con ella. Si se empieza a seleccionar dentro de una nota, no se mueve nada. Cómo probarla: instalar, copiar de una
  página a otra en el tema 3.A.43 (páginas 18 y 19), en De Grauwe y en el documento del Banco de España, y pegarlo.
  Decir a Claude «hecho» y qué no sale como se esperaba. Instalada el 18/12/2026 a las 15:38 (1613 de 1613): «Todo parece
  bien».
  **0.46 (18/12/2026, de prueba)**: doble clic, la palabra (sin los signos de alrededor; partida a final de renglón,
  entera); triple clic, el párrafo (los renglones que al copiar saldrían juntos; en una tabla, la celda); si se arrastra
  sin soltar tras el doble o el triple clic, se amplía palabra a palabra o párrafo a párrafo; ⇧+clic alarga o acorta lo
  seleccionado hasta ahí (sin nada seleccionado, desde el último clic). Cómo probarla: instalar y, en un tema, hacer doble
  clic en una palabra, triple clic en un párrafo, doble clic y arrastrar, y un clic al principio de un pasaje y ⇧+clic al
  final, varias páginas más abajo; copiar y pegar. Decir a Claude «hecho» y qué no sale como se esperaba. Instalada el
  18/12/2026 a las 17:13 (1618 de 1618): «Todo genial».
  **0.47 (18/12/2026, de prueba)**: enlaces. Un clic en un enlace interno lleva a su sitio exacto, con el zoom que haya;
  las webs y los ficheros se abren con ⌘+clic, como en Word; el cursor es la mano solo con ⌘ encima de un enlace; abajo a
  la izquierda se ve adónde lleva el enlace bajo el ratón; dejando el ratón quieto un momento sobre un enlace interno, una
  ventanita con su destino. Volver y Adelante (órdenes de la Mesa, ⌃⌘← y ⌃⌘→ de fábrica, que se cambian en Ajustes ›
  General › Atajos) y, tras cada salto, el botón «Volver a la página N». Cómo probarla: instalar; en el tema 3.A.43, un
  clic en una entrada del índice y volver con el botón y con ⌃⌘←; en el KOF, el ratón quieto sobre una cita (la
  ventanita) y un clic en ella; en el documento del Banco de España, un clic en un enlace a una web (no pasa nada) y ⌘+clic
  (se abre el navegador); arrastrar desde un enlace para seleccionar su texto. Decir a Claude «hecho» y qué no sale como
  se esperaba. Instalada el 20/12/2026 a las 12:08 (1633 de 1633): «Todo funciona bien». Desde ese día, la prueba fija del
  visor ya no se hace sola tras cada instalación: se lanza en Pruebas › Prueba fija del visor, o la deja pedida Claude
  antes de una versión que la necesite (`VISOR.md` §9, «Prueba fija»).
  **0.48 (20/12/2026, de prueba)**: F4, primera versión: ver y elegir las marcas que ya trae el PDF. Con el visor propio,
  al abrir un PDF se leen sus marcas (las de Acrobat, Vista Previa o la Mesa) y salen en la pestaña Marcas; un clic en la
  lista lleva a ellas. Todas se ven con el dibujo de la Mesa, vengan de donde vengan (el usuario: «el visor no debe mostrar
  diferente un subrayado según su origen»): los amarillos de otros programas, con el amarillo de la Mesa, y así los demás;
  solo en la Mesa: el fichero no cambia. Los trazos a mano, las formas y los cuadros de texto de otros programas se quedan
  con el suyo. La paleta y el menú de siempre, también con el visor propio; un clic en una marca la elige (su contorno, su
  menú y su comentario abajo), el doble clic abre su comentario y el botón derecho (o ⌃+clic) hace lo mismo que el clic,
  también sobre lo seleccionado. Las marcas con comentario llevan su puntito. Copiar con la cita, desde el menú. El
  Resaltador tiene un cuarto color, el rojo (tecla 4), con los dos visores. Hacer, cambiar o borrar marcas, aún no con el
  visor propio: dice que aún no está. Cómo probarla: instalar; abrir CECO (las marcas de Acrobat) y el anotado con Vista
  Previa; mirar la pestaña Marcas, pulsar una marca de la lista y otra en la página, doble clic en un resaltado con
  comentario, botón derecho en otra y en un texto seleccionado; copiar con la cita desde el menú de lo seleccionado en
  una factura y pegarlo; mover la paleta. Decir a Claude «hecho» y qué no sale como se esperaba. Probada el 20/12/2026
  (instalada a las 18:22): todo bien salvo las bandas de los resaltados de varios renglones en los escaneados con OCR.

  **0.48.1 (20/12/2026, de prueba)**: los resaltados los pinta la Mesa ella misma, cada marca de una vez y con sus renglones
  cortados a mitad de lo que se pisan, como Acrobat: en los escaneados con OCR ya no salen bandas más oscuras entre renglón
  y renglón (el usuario, 18:27: «los límites del renglón no están bien delimitados y se solapan con los del siguiente y el
  anterior»). Lo que viene del OCR se queda: el borde de arriba del primer renglón, el de abajo del último y los pequeños
  escalones a la izquierda. Las versiones pequeñas se rehacen la primera vez. Cómo probarla: instalar (al abrirse hace la
  prueba fija: unos 2 minutos, sin mover ni tapar su ventana); abrir el tema 9 de CECO por la página 23 y otros resaltados
  de varios renglones (CECO, el anotado con Vista Previa); pulsar un resaltado en la junta entre dos renglones; mirar las
  miniaturas y un zoom alto. Decir a Claude «hecho» y qué no sale como se esperaba. Instalada a las 19:27 (1656 de 1656):
  «Se ve todo genial».

  **0.49 (20/12/2026, de prueba)**: con el visor propio ya se hacen, cambian y borran marcas: resaltar, subrayar y tachar
  lo seleccionado (con el Resaltador o desde el menú), los mensajes para un agente, cambiar el modo y el color de una marca
  (también con 1, 2, 3 y 4), comentarla, y borrar cualquiera (Borrar o ⌫), también las que ya traía el PDF; de las notas y
  de las marcas de otros programas, su comentario. Los subrayados y los tachados también los pinta la Mesa, como los
  resaltados, con la misma raya que antes. Las miniaturas enseñan las marcas nuevas. Aún no se guardan (la 0.50): duran
  mientras la pestaña está abierta y se pierden al cerrarla o al cerrar la app; hacer notas y cuadros de texto, escribir en
  ellos y recortar, aún no con el visor propio. Cómo probarla: instalar (al abrirse hace la prueba fija: unos 2 minutos,
  sin mover ni tapar su ventana); en un PDF, resaltar, subrayar y tachar unos renglones (también de dos páginas), cambiar
  el color y el modo de una marca nueva y de una que ya traía, comentar una, borrar otra de cada clase, dejar un mensaje
  para un agente; mirar la pestaña Marcas, las miniaturas y un zoom alto; cambiar a otra pestaña unos segundos y volver
  (las marcas tienen que seguir). Decir a Claude «hecho» y qué no sale como se esperaba. Instalada el 21/12 a las 9:46 (1666
  de 1666): «El resaltado funciona perfectamente, igual que el resto de instrumentos»; lo que no, el menú de una marca salía
  encima de toda ella.

  **0.50 (21/12/2026, de prueba)**: el menú de una marca sale encima del renglón que se pulsa, centrado donde se pulsó. Y,
  con el visor propio, ⌘S guarda las marcas, de prueba, en una copia junto al original, «Nombre (copia Mesa).pdf» (o «(copia
  Mesa 2)»… si ya hay una; nunca pisa nada): el original no se toca. Tras guardar, la pestaña es la copia, como con «Guardar
  como»: su título lo dice, lo siguiente se guarda en ella y al volver a abrir la app se abre ella. Lo cambiado mientras se
  guarda sigue sin guardar. Al cerrar una pestaña con cambios, pregunta. Con el visor de Apple, sigue sin guardar. Cómo
  probarla: instalar (esta vez sin prueba fija); pulsar en el tercer renglón de un resaltado largo (el menú, encima de ese
  renglón); hacer y cambiar marcas, también de las que ya traía el PDF, y borrar una nueva y una que ya traía (con Borrar o
  ⌫); ⌘S y mirar que aparece la copia junto al original y que la pestaña lo dice; otro cambio y ⌘S (la misma copia, sin
  otra nueva); abrir la copia en Vista Previa (las marcas, en ella); cerrar una pestaña con cambios (pregunta); cambiar a
  otra pestaña unos segundos y volver; cerrar la app y abrirla (vuelve la copia, con sus marcas). Decir a Claude «hecho» y
  qué no sale como se esperaba.

  **0.50.1 (21/12/2026, de prueba)**: con marcas sin guardar (con el visor propio), al salir de la app (⌘Q, Salir en el
  Dock, apagar o reiniciar el Mac, cerrar la sesión), al cerrarla con el botón rojo o al recargarla (⌘R) sale la misma
  pregunta que al cerrar una pestaña, en la Mesa (si estabas en otra sección, la app vuelve a ella) y con el documento
  delante: una por cada documento con cambios, por el orden de las pestañas. Guardar guarda y pasa al siguiente; No guardar
  pasa al siguiente sin guardar; Cancelar, en cualquiera, deja la app abierta (o sin recargar), igual que si un guardado
  falla. Sin nada que guardar, sale o recarga sin preguntar. Si la página no contestara, pregunta la propia app si salir (o
  recargar) igualmente. Ojo: la tarea de instalar sigue cerrando la app sin preguntar (lo decidiste para más adelante, cuando
  la app se actualice sola): guarda las marcas antes de instalar. Y, sobre el texto, el cursor dice qué herramienta tienes:
  con el Resaltador, la I con un cuadradito del color que vas a poner y el dibujo de Resaltar, Subrayar o Tachar (tachar,
  siempre en rojo, como el tachado); con el Agente, unas chispas en magenta; con Comentario, un bocadillo en gris; con
  Seleccionar, la I de siempre. Cómo probarla: instalar (sin prueba fija); hacer marcas sin guardar en dos documentos; ⌘Q y,
  en la primera pregunta, Cancelar (la app sigue abierta y no se guarda nada); ⌘Q otra vez: No guardar en el primero y
  Guardar en el segundo (la app se cierra; al abrirla, el segundo vuelve con sus marcas y el primero sin las que no
  guardaste); lo mismo con el botón rojo y con ⌘R (dice «al recargar la app»), también estando en otra sección, como Temas;
  con el Resaltador puesto, pasar el ratón por el texto con cada color (1, 2, 3 y 4) y cada modo, y luego con el Agente, con
  Comentario y con Seleccionar. Decir a Claude «hecho» y qué no sale como se esperaba.

  **0.51 (21/12/2026, de prueba; se instala con la 0.50.1)**: con el visor propio, notas y cuadros de texto, como con el de
  Apple. Con Comentario, un clic fuera del texto deja una nota (sobre el texto, se selecciona para comentar, como antes); con
  Texto, un clic escribe un cuadro donde se pulsa. Un clic en una nota o un cuadro lo elige; el doble clic (o ↩) escribe en
  el cuadro o abre la nota. Se arrastran con cualquier herramienta (la mano abierta encima, cerrada al arrastrar) y, por el
  asa del borde derecho de un cuadro elegido, se ensancha y su texto se recoloca. También los de otros programas: un cuadro
  de otro programa, al moverlo o escribir en él, queda como los de la Mesa. Todas las notas se ven con el bocadillo de la
  Mesa, también las de Acrobat o Vista Previa. Con Texto, la I; con Comentario fuera del texto, el bocadillo. Con Comentario
  y con Texto, un clic ya no sigue los enlaces. Al guardar, las notas quedan del tamaño con que se ven (antes, el script las
  encogía un poco). Y «Recargar ahora», en Ajustes › Mesa, también pregunta si hay marcas sin guardar, como ⌘R. Cómo probarla: instalar (esta vez con prueba fija: dejar que acabe sola); con Comentario, un clic en un
  margen y escribir la nota; con Texto, un clic, escribir y hacer clic fuera; elegir, mover y ensanchar el cuadro (el texto
  se recoloca); doble clic para escribir otra vez; mover una nota; abrir un PDF con notas o cuadros de otro programa y
  moverlos; ⌘S y mirar en Vista Previa la copia: las notas y los cuadros, donde se dejaron; con Comentario y con Texto, pasar
  el ratón por un margen y por el texto (los cursores). Decir a Claude «hecho» y qué no sale como se esperaba.
  Instaladas juntas el 21/12 a las 19:36 (1688 de 1688): «Todo parece funcionar perfectamente». Sin probar a mano: ensanchar
  un cuadro, escribir encima de uno que ya estaba y las notas y los cuadros de otros programas.

  **0.52 (22/12/2026, de prueba)**: con el visor propio, ⌘Z deshace el último cambio de las marcas de la pestaña a la vista
  y ⇧⌘Z lo rehace, uno a uno: hacer una marca (resaltar, subrayar, tachar, un comentario, un mensaje, una nota, un cuadro de
  texto), cambiarla (el color o el modo, su comentario, lo escrito), moverla o ensancharla y borrarla, también las que ya
  traía el PDF. Guardar, recortar, seleccionar o moverse por el documento no se deshacen. Edición › Deshacer y Rehacer, en
  el menú de la app, dicen qué deshacen («Deshacer Resaltar»). Cada pestaña lleva lo suyo (hasta 500 cambios) y, al
  cerrarla, se pierde. Funciona también después de guardar: lo deshecho vuelve a dejar la pestaña con cambios y el siguiente
  ⌘S lo guarda; si una marca del PDF vuelve a estar justo como en el fichero, deja de contar como cambiada. Si lo deshecho
  no se ve, el documento va a ello, y la marca se recuadra un momento; la línea de estado dice qué se ha deshecho.
  Escribiendo un comentario, una nota, un cuadro o en el buscador, ⌘Z deshace lo escrito, como siempre. Una marca de otro
  programa (un trazo a mano, un sello) que se borró y ya se quitó del PDF al guardar no se puede recuperar: lo dice. Cómo
  probarla: instalar (sin prueba fija); hacer unas marcas de varias clases y deshacerlas y rehacerlas con ⌘Z y ⇧⌘Z; cambiar
  el color de una que ya traía el PDF y deshacerlo (el punto de la pestaña se va si no hay más cambios); borrar una y
  deshacerlo; mover una nota y deshacerlo; mirar Edición en el menú de la app; deshacer algo que no se ve (el documento va
  a ello); ⌘S y luego ⌘Z (vuelve el punto) y ⌘S otra vez; escribir un comentario y, sin cerrarlo, ⌘Z (deshace lo
  escrito, no las marcas); cambiar de pestaña y ⌘Z (deshace lo de esa). Decir a Claude «hecho» y qué no sale como se
  esperaba.
  Instalada el 22/12 a las 12:49 (1692 de 1692): «Todo funciona perfectamente». Sin probar a mano: deshacer notas, cuadros y
  mensajes, Edición › Deshacer con el ratón y ⌘Z escribiendo un comentario (van a la prueba de la puerta 4).

  **0.53 (22/12/2026, de prueba; la última de F4)**: con el visor propio también se recorta, como con el de Apple. Con la
  herramienta Recortar (las tijeras de la paleta), el cursor es una cruz: se arrastra un recuadro y, al soltar, lo que hay
  dentro pasa al portapapeles como imagen, lista para pegarla en GoodNotes, Notas o un correo. Desde el menú de lo
  seleccionado o de una marca, Recortar hace lo mismo con su zona y un pequeño margen. La imagen sale nítida aunque se mire
  sin zoom (216 píxeles por pulgada), sobre blanco y sin las marcas, derecha aunque la página esté girada; un recorte
  enorme (más de 40 millones de píxeles) no se hace. Lo recortado queda recuadrado y abajo a la derecha sale la tarjeta
  «Copiado al portapapeles», con una miniatura, sin tapar la paleta; se va al copiar otra cosa o con su ×, y vuelve al
  volver al documento mientras la imagen siga en el portapapeles. Un clic sin arrastrar, con Recortar, elige la marca que
  haya debajo y no sigue los enlaces. Cómo probarla: instalar (sin prueba fija) y hacer la prueba de la puerta 4, aquí
  debajo. Decir a Claude «hecho» y qué no sale como se esperaba. Instalada el 22/12 a las 13:52 (1699 de 1699).

  **Prueba de la puerta 4** (22/12/2026: con ella y el visto bueno del usuario, F4 se da por acabada; la lista de lo que
  hay, punto por punto, en `VISOR.md` §7b, «Puerta 4»). Con el visor propio, lo que nadie ha probado aún a mano:
  1. Recortar con la herramienta (un recuadro) y desde el menú de una selección y de una marca; pegar las imágenes en
     GoodNotes: nítidas, sin las marcas; la tarjeta y su ×; copiar otro texto y ver que la tarjeta se va.
  2. Ensanchar un cuadro de texto por su asa (el texto se recoloca) y escribir encima de un cuadro que ya estaba.
  3. En un PDF con notas o cuadros de otro programa (Acrobat, Vista Previa), moverlos; ⌘S y mirarlos en Vista Previa.
  4. Deshacer con ⌘Z una nota movida, un cuadro escrito y un mensaje (y rehacerlos con ⇧⌘Z).
  5. Edición › Deshacer y Rehacer con el ratón, en el menú de la app; y, escribiendo un comentario sin cerrarlo, ⌘Z
     (deshace lo escrito, no las marcas).
  6. En Ajustes › General › Atajos, poner un atajo propio a una herramienta (por ejemplo, Recortar) y usarlo en la Mesa.
  7. En la pestaña Mensajes del panel lateral, ir a un mensaje con un clic y borrarlo con su ×.
  8. Copiar texto de una factura (de la puerta 3): seleccionar una parte, ⌘C, pegar en Notas y ver que sale en orden.
  Hecha el 22/12 de 13:53 a 14:16 y aprobada a las 16:11: «Todo funciona perfectamente». Con cuatro retoques, la 0.54: el
  recorte como ⇧⌘4; el PDF cambiado en Acrobat, que no se veía hasta cerrar y abrir la pestaña; rehacer (es la regla del Mac:
  lo que se hace después de deshacer borra lo que se podía rehacer; sin cambios); y fuera la pestaña Mensajes. F4, hecha.

  **0.54 (22/12/2026, de prueba; los cuatro retoques de la puerta 4)**: tres cambios en la Mesa con el visor propio.
  - **Recortar, como ⇧⌘4 del Mac.** Al soltar el recuadro, se va: lo recortado ya no queda marcado. La tarjeta de abajo a la
    derecha, con su miniatura, se queda 5 segundos y se va sola; mientras el puntero esté encima, no se va, y al quitarlo se va
    al segundo. Otro recorte la cambia y vuelve a contar; la × la quita, y también cambiar de pestaña o salir de la Mesa. La
    imagen sigue en el portapapeles aunque la tarjeta se vaya.
  - **El PDF que cambia otro programa se recarga solo.** Si con un PDF abierto en la Mesa se guarda en Acrobat o en Vista
    Previa (mover una nota, añadir un resaltado, quitar una página), la Mesa lo recarga sola al segundo, sin preguntar, en la
    misma página y con el mismo zoom; si la pestaña no estaba a la vista, al volver a ella. Las marcas sin guardar de la Mesa
    no se pierden: se quedan encima del PDF de ahora, y si una marca se cambió en los dos sitios, se queda como en la Mesa. La
    línea de estado lo dice («El PDF ha cambiado fuera de la Mesa: recargado.» y, si hay, «Tus marcas sin guardar siguen.»).
    Lo que guarda la propia Mesa con ⌘S no hace recargar, y mientras Acrobat aún está escribiendo el fichero, la Mesa espera.
  - **Sin la pestaña Mensajes** en el panel lateral: los mensajes para los agentes salen en Marcas, con las demás marcas; la
    bandeja, en el editor (botón Agente).
  Cómo probarla: instalar (sin prueba fija). Recortar un recuadro: el recuadro se va al soltar y la tarjeta, a los 5 s; otra
  vez, con el puntero sobre la tarjeta: se queda hasta quitarlo. Abrir en la Mesa un PDF (mejor una copia), hacer una marca
  sin guardar y, sin cerrarlo, abrirlo en Vista Previa o Acrobat, cambiar algo (un resaltado, mover una nota) y guardar:
  volver a la Mesa y ver que se ve el cambio, que la marca sin guardar sigue y lo que dice la línea de estado; ⌘S y abrirlo
  otra vez en Vista Previa: están las dos cosas. Mirar que el panel lateral ya no tiene Mensajes y que un mensaje sale en
  Marcas. Decir a Claude «hecho» y qué no sale como se esperaba.

  **0.55 (22/12/2026; F5: la Mesa, solo con el visor propio)**: el visor de Apple y el lienzo de antes se quitaron, y con
  ellos su elección en Ajustes › Mesa, que ahora solo explica qué hace el visor. También todo lo que era de prueba: las
  líneas de medida de `~/.tcee/mesa.log` (`medida`, `memoria`, `memoria desglose`, `nitidez`, `pdfium`), el menú Pruebas
  (los avisos de memoria fingidos y la prueba fija del visor) y la prueba fija al instalar. Una pestaña que lleva un minuto
  sin verse suelta su memoria (antes, a los 5 segundos): al volver a ella se ve al instante, algo borrosa, hasta que llega
  cada página nítida. Si la app se fabricara sin PDFium, la Mesa diría que no puede abrir PDF y qué hacer. Lo demás, igual.
  Cómo probarla: instalar. Abrir PDF como siempre (el botón, soltarlos encima, el botón Mesa de un tema): se ven y se marcan
  como en la 0.54. En Ajustes › Mesa no hay ya «Motor del visor» ni «Lienzo» y, en la barra de menús, no hay menú Pruebas.
  Abrir dos PDF, dejar uno detrás un minuto y volver a él: se ve en el acto y se pone nítido en seguida (en `mesa.log`, una
  línea «lectura vaciar» a los 60 s). En `mesa.log` no salen ya líneas «medida», «memoria» ni «nitidez». Decir a Claude
  «hecho» y qué no sale como se esperaba.
  Instalada a las 18:21 (1673 de 1673) y probada por el usuario a las 18:23 (22/12/2026): «Todo funciona perfectamente».
  F5, hecha.

  **0.56 (22/12/2026; E1: el Editor guarda los temas)**: no es de la Mesa (va aquí porque aquí está el registro de versiones
  de la app); qué hace y cómo, en §8, «Guardado». El Editor guarda solo a los 1,5 s de dejar de escribir, con ⌘S, al cambiar
  o cerrar una pestaña y al salir o recargar la app; lo que Claude Code cambie a la vez en el mismo tema entra en el texto sin
  perder lo tuyo ni mover el cursor, y si los dos cambiáis el mismo trozo, se queda lo tuyo y lo suyo va a la lista de choques.
  Firma lo guardado a nombre del usuario, como el panel de VS Code.
  Cómo probarla: instalar. (1) Abrir un tema en el Editor, escribir una frase y parar: a los 1,5 s pone «Guardado»; en VS Code
  (o en el historial del tema) se ve la frase. (2) Pedir a Claude Code que cambie algo en otro párrafo del mismo tema y, mientras
  lo hace, seguir escribiendo: lo suyo aparece sin que se mueva el cursor ni se pierda lo tuyo, y se guarda lo de los dos.
  (3) ⌘Z: deshace lo tuyo, no lo de Claude. (4) La lista de choques: pedir a Claude Code que cambie una frase concreta y, mientras
  lo hace, cambiar tú las mismas palabras sin parar de escribir; si los dos tocáis las mismas, sale «1 choque» en rojo junto al
  estado: abrirlo y probar *Usar la del agente* y, con otro, *Descartar*. (5) Escribir algo y, sin esperar, salir con ⌘Q:
  al abrir otra vez, está guardado. En `~/.tcee/editor.log`, una línea por guardado y por cambio de fuera, sin texto del tema.
  Decir a Claude «hecho» y qué no sale como se esperaba.
  Instalada a las 20:06 (1715 de 1715). Al probarla, a las 20:18, el usuario vio en *LaTeX* selecciones que se hacían solas
  y lo grabó: 0.56.1.

  **0.56.1 (22/12/2026; arrastrar para seleccionar y notas de color)**: tampoco es de la Mesa; qué pasó y qué cambia, en §8,
  «Arrastrar para seleccionar y notas de color (0.56.1)». Los botones de *Notas de color* llevan a la nota sin seleccionarla
  (cursor al principio y la nota iluminada un momento), y un arrastre para seleccionar se acaba en cuanto hay cualquier señal
  de que el botón está suelto, con lo que se acaba así en `editor.log`, solo con cuentas. Solo cambia la página: no hace falta
  instalar (la app lee las pantallas al abrirse); *Acerca de* seguirá diciendo 0.56 hasta la próxima instalación.
  Cómo probarla: abrir la app. (1) En *LaTeX*, un tema con notas para Claude: pulsar *Para Claude*: el cursor va al principio de
  la nota, que se ilumina un momento con un aro de su color, y no queda nada seleccionado; escribir una letra: entra delante y la
  nota sigue entera (⌘Z la quita). (2) Seleccionar arrastrando, como siempre: funciona igual. (3) Trabajar un rato como cuando
  pasó: si una selección vuelve a seguir al puntero con el botón suelto, basta con mover el ratón o hacer un clic para que pare;
  si pasa, decir a Claude la hora aproximada (en `editor.log` queda una línea «arrastre con el ratón…» que dice qué lo acabó).
  Después, las comprobaciones de la 0.56 que quedan (la 2, lo de Claude Code que se junta, ya salió sola en `editor.log` de las
  20:31 a las 20:34: cuatro cambios de otra sesión en 3.B.7, 0 choques). Decir a Claude «hecho» y qué no sale como se esperaba.
  Trasladada a las 23:41 (solo la página: sin instalar). Probada a las 23:44: el usuario, «Ha vuelto a pasar», con un vídeo.

  **0.56.2 (23/12/2026; el clic que vuelve al editor)**: qué pasaba de verdad y qué cambia, en §8, «El clic que vuelve al editor
  (0.56.2)». Solo la página, como la 0.56.1; se traslada con la 0.57, que sí se instala.
  Cómo probarla: abrir la app. En *LaTeX*, (1) seleccionar unas palabras, desplazarse lejos, pulsar el botón de los agentes (el
  del destello, junto al buscador) y luego un solo clic en el texto: el cursor queda donde se pulsa, nada más seleccionado y
  sin moverse lo que se ve. (2) Lo mismo pulsando antes una entrada del índice o *Para Claude*. (3) Un clic con el editor ya
  en uso, seleccionar arrastrando y arrastrar hasta el borde (el texto se desplaza): igual que siempre. Si vuelve a pasar,
  decir a Claude la hora aproximada (en `editor.log` queda una línea «salto…» por cada salto evitado).

  **0.57 (23/12/2026; la primera de F6, el iPad; hecha el 22/12 y rehecha encima de la 0.56.2)**: por fuera, la Mesa no cambia. Por dentro, ⌘S ya no guarda las marcas con
  Python sino con un programa en C sobre MuPDF, el mismo motor que usaba Python (PyMuPDF), que deja el mismo PDF: es la pieza
  que el iPad necesita, porque allí no hay Python (VISOR.md §10b). El instalador lo fabrica con lo que ya trae PyMuPDF (no
  descarga nada) y solo lo da por bueno si, con unos PDF de prueba, guarda exactamente lo mismo que Python; si no, la Mesa
  sigue guardando con Python, como hasta ahora, y el registro de la instalación lo dice («MuPDF en C: no (…)»). Las marcas
  de otros programas que hay que redibujar las sigue guardando Python. Además, la parte del visor que servirá tal cual en el
  iPad queda sin piezas del Mac (VISOR.md §3, «Núcleo del visor»).
  Cómo probarla: instalar (la primera vez tarda algo más: copia MuPDF a `~/.tcee/mupdf` y prueba los dos caminos, unos
  segundos). En el registro de la instalación debe salir «MuPDF en C: sí». (1) En la Mesa, en un PDF cualquiera, hacer como
  siempre un resaltado, un subrayado, un tachado, una nota, un cuadro de texto y un mensaje para un agente, y ⌘S: se guarda en
  la copia «(copia Mesa)», como siempre. (2) Abrir esa copia en Acrobat o en Vista Previa: tienen que salir las seis marcas,
  en su sitio, con sus colores y sus comentarios. (3) En la Mesa, borrar una y mover la nota, ⌘S, y volver a abrirla en
  Acrobat: lo mismo. Decir a Claude «hecho» y qué no sale como se esperaba (en `mesa.log`, cada guardado dice «guardar: con
  MuPDF en C» o «con Python»).
  Trasladada a las 00:02. Al instalarla, el 23/12 a las 09:44 (la primera vez con el compilador de Xcode 27.3), no se instaló
  nada: falló una prueba de 1723, también sin PDFium. La 0.57.1.

  **0.57.1 (23/12/2026; los renglones de Windows)**: la prueba que paró la instalación de la 0.57 tenía razón. En Swift, el
  salto de renglón de Windows («\r\n») cuenta como una sola letra, y la lectura de la aprobación de la herramienta en C lo
  buscaba como dos. El fichero que escribe el instalador no lo lleva, así que en el Mac no habría fallado; aun así, ahora se
  lee bien. El mismo descuido estaba en la letra de los cuadros de texto de otros programas (su tamaño y su color): también
  arreglado, con su prueba. Nada más cambia (VISOR.md §1). Los cuatro avisos amarillos del compilador nuevo («'weak'
  ownership of capture 'self'…», en MesaLectura.swift) no impiden nada: la app se fabrica igual (VISOR.md §11).
  Cómo probarla: instalar con la tarea de siempre. El registro de la instalación debe decir «Pruebas del visor: 1724 de
  1724», «MuPDF en C: sí» y «✅ TCEE 0.57.1 está en /Applications». Después, las pruebas de la 0.56.2 y de la 0.57, arriba.
  Instalada a las 10:02 (1724 de 1724; «MuPDF en C: sí», 19 de 19 iguales por los dos caminos) y probada a las 10:04 con las
  pruebas de la 0.56.2 y de la 0.57: el usuario, «Todo bien». En `mesa.log`, cuatro guardados con MuPDF en C; en `editor.log`,
  cinco saltos evitados al volver al editor. Al probarla, ⌫ saltaba de sección: la 0.57.2.

  **0.57.2 (23/12/2026; ⌫ no cambia de sección)**: en la Mesa, ⌫ sin una marca elegida (por ejemplo, justo después de mover una
  nota, que no la deja elegida) llevaba a la sección de antes, porque WKWebView usa ⌫ para volver atrás cuando la página no la
  usa (§6). Ahora ⌫ fuera de un campo de texto no hace nada; en los campos, en el Editor y con una marca elegida en la Mesa,
  lo de siempre. Solo la página: no hace falta instalar (la app lee las pantallas al abrirse).
  Cómo probarla: cerrar y abrir la app (o ⌘R). (1) En la Mesa, mover una nota y pulsar ⌫: no pasa nada (la nota no se borra,
  porque mover no la elige; para borrarla, un clic en ella y ⌫). (2) En la portada o en el Calendario, ⌫ y ⇧⌫: la sección no
  cambia. (3) Escribir y borrar en el Editor y en un buscador: como siempre. Si vuelve a saltar, decir a Claude la hora
  aproximada (en `editor.log` queda una línea «⌫ fuera de un campo de texto…» cada vez que se para).

  **0.57.3 (23/12/2026; seleccionar no mueve el texto)**: en *LaTeX*, seleccionar sobre fórmulas las pasaba todas a su LaTeX,
  así que el párrafo se rehacía mientras se seleccionaba (vídeo del usuario de las 10:29, en 3.B.9: $p^{a}$ y $p^{w}$). Ahora
  las que la selección cubre enteras siguen dibujadas (§8, «Fórmulas e imágenes en LaTeX»). Solo la página: no hace falta
  instalar.
  Cómo probarla: cerrar y abrir la app (o ⌘R). En *LaTeX*, (1) seleccionar arrastrando, de atrás adelante y al revés, un párrafo
  con fórmulas (el de «De ahí se siguen las dos propiedades…» de 3.B.9): las fórmulas siguen dibujadas y el texto no se mueve.
  (2) ⌘C y pegarlo en otro sitio: lleva el LaTeX de las fórmulas. (3) Un clic en una fórmula, o llegar a ella con las flechas:
  sale su LaTeX, como siempre. Decir a Claude «hecho» y qué no sale como se esperaba.

  **0.57.4 (23/12/2026; sin los avisos del compilador nuevo)**: los cuatro avisos amarillos que el compilador de Xcode 27.3
  daba en la Mesa («'weak' ownership of capture 'self'…», en MesaLectura.swift) ya no salen (VISOR.md §11). La app hace lo mismo.
  Cómo probarla: instalar con la tarea de siempre. En el registro no debe salir ningún «warning:» y sí «Pruebas del visor: 1724
  de 1724». En la Mesa, todo como antes: abrir un PDF, cambiarlo en otro programa (se recarga solo) y volver a una pestaña que
  lleve un rato sin verse (se reabre).

  **0.57.5 (23/12/2026; lo movido queda elegido)**: en la Mesa, una nota o un cuadro de texto que se acaba de arrastrar se queda
  elegido, como en Acrobat: ⌫ lo borra, ↩ lo abre y Esc lo suelta (antes había que pulsarlo otra vez). Solo la página.
  Cómo probarla: abrir la app (o ⌘R). En la Mesa, arrastrar una nota a otro sitio y pulsar ⌫: se borra (⌘Z la devuelve). Lo
  mismo con un cuadro de texto.

  **0.57.6 (23/12/2026; notas al pie como en VS Code)**: en *LaTeX*, `\fo` e Intro o Tab escriben `\footnote{…}` y el cursor salta a
  su texto en el margen, listo para escribir o pegar; el número de la nota que se escribe ya no queda tapado por su recuadro; y
  los espacios del final de lo escrito en el margen ya no se quedan sueltos en el fichero (§8). Solo la página.
  Cómo probarla: abrir la app (o ⌘R). En *LaTeX*, (1) al final de una frase, escribir `\fo` y pulsar Intro: la nota aparece con
  su número y el cursor ya está en su recuadro del margen; pegar o escribir; Esc vuelve al texto. (2) Lo mismo con Tab. (3) Al
  escribir en cualquier nota del margen, su número se ve entero (también las de tres cifras).

  **0.58 (23/12/2026; la segunda de F6: la app del iPad, en el simulador)**: una app nueva, la del iPad, que de momento abre los
  PDF en el simulador de Xcode del Mac: pestañas, desplazamiento, zoom con el pellizco o el doble toque y páginas nítidas, con
  el mismo motor que la Mesa (VISOR.md §13). La empezó un agente y, cuando el usuario lo paró, la terminó Claude. La app del
  Mac no cambia (no hace falta reinstalarla). Tarea nueva: *Probar la app en el simulador de iPad*.
  Cómo probarla: lanzar la tarea *Probar la app en el simulador de iPad*. La primera vez descarga PDFium para el simulador (unos
  7 MB, de la misma fuente que el del Mac), fabrica la app, arranca un iPad en el simulador, le copia cuatro PDF de temas y la
  abre. En el simulador, el ratón hace de dedo; ⌥ y arrastrar, de dos dedos (el pellizco); el doble clic, del doble toque.
  (1) Abrir un PDF de la lista: se ve entero y nítido. (2) Desplazarse y ampliar: sigue nítido. (3) Abrir otro: sale en otra
  pestaña; volver al primero. Si algo falla, decir a Claude «hecho» y qué: el registro (`app/.ipad.log`) lo lee él.
  Probada el 23/12/2026 a las 11:25: «Todo bien» (con el iPad en Device Hub, abierto a mano).

  **0.58.1 (23/12/2026; el iPad, a la vista en Device Hub)**: Xcode 27 ya no trae la app Simulator, que la tarea buscaba para
  enseñar el iPad: la sustituye Device Hub. Ahora la tarea abre Device Hub con el iPad ya elegido (con un Xcode anterior, la
  app Simulator, como antes). Además, la suma de PDFium del simulador queda fijada y la app del iPad se fabrica sin los dos
  avisos amarillos. La app del Mac no cambia (no hace falta reinstalarla).
  Cómo probarla: lanzar otra vez la tarea *Probar la app en el simulador de iPad* (no descarga nada). (1) Device Hub se abre
  solo, con el iPad y la app TCEE a la vista. (2) En lo que escribe la tarea, ningún aviso amarillo. En Device Hub, el ratón
  hace de dedo, el doble clic de doble toque y el pellizco del trackpad amplía y aleja (⌥ y arrastrar ya no).

  **0.58.2 (23/12/2026; notas para Claude en comentario, y dos arreglos del Editor)**: las notas para Claude dejan de ser
  `\textcolor{magenta}{…}` y pasan a ser comentarios, `%> nota` y, para un tramo del tema, `%>> instrucción` … `%<<` (`ESCRITURA.md`,
  «Notas para Claude»; §8). LaTeX no las ve, así que no cambian el PDF y el tema compila aunque queden. Se escriben con el ⌃C de
  siempre y magenta, en la app y en VS Code (panel 0.58.2), y se ven en magenta con la etiqueta «Para Claude». Además, las notas
  antiguas largas se pintan enteras (el color ya no se corta en una nota al pie); ⇧⌘→ en el recuadro de una nota al pie llega, a la
  segunda, al final del párrafo; y las fórmulas de un renglón que cambia se dibujan de nuevo, así que ya no se quedan pintadas en su
  sitio viejo (el vídeo de las 12:42). Solo la página y el panel: la app del Mac no hace falta reinstalarla.
  Cómo probarla: en la app, ⌘R; en VS Code, la tarea *Instalar o actualizar el panel TCEE* y recargar la ventana. En un tema (y ⌘Z
  después): (1) selecciona unas palabras, ⌃C y magenta: salen `%>>` encima y `%<<` debajo, con el cursor para escribir; sin
  selección, una línea `%>`. (2) Intro al final de esa línea sigue la nota; en una `%>` vacía, la quita. (3) En 3.B.9, línea 1051, la
  nota magenta larga se ve magenta entera. (4) En una nota al pie, ⇧⌘→ dos veces: la primera, hasta el final del renglón; la
  segunda, hasta el final del párrafo. (5) Lo del vídeo de las 12:42 en 3.A.20 (borrar «(E₁)» y pulsar junto a «1+λ»): nada queda
  pintado en su sitio viejo. (1) y (2), también en VS Code.

  **0.58.3 (23/12/2026; notas para el agente, `\agente{…}`)**: el usuario descartó las marcas por renglón de la 0.58.2 («me gustaría
  que la marca estuviese al principio y al final… no por cada línea»). Ahora todas las notas, cortas y largas, son `\agente{…}`: una
  marca al principio y su `}` al final, y dentro se escribe como en el resto del tema, con Intro, párrafos o notas al pie
  (`ESCRITURA.md`, «Notas para el agente»; §8). Cada tema la define en su preámbulo, tras las órdenes de las imágenes, para que no
  salga en el PDF; las 216 notas magenta de 24 temas pasaron a `\agente{` con su visto bueno, y 3.A.34 recuperó la `}` que le
  faltaba desde octubre. Se escriben con el ⌃C de siempre y magenta, en la app y en VS Code (panel 0.58.3), y se ven en magenta
  enteras. Un `%` escrito dentro pasa a `\%`; una nota sin su `}`, o con párrafos dentro de `\textbf` o de un título, sale
  subrayada en rojo. Solo la página y el panel: la app del Mac no hace falta reinstalarla.
  Cómo probarla: en la app, ⌘R; en VS Code, la tarea *Instalar o actualizar el panel TCEE* y recargar la ventana. En un tema (y ⌘Z
  después): (1) selecciona unas palabras, ⌃C y magenta: quedan dentro de `\agente{…}`, en magenta; sin selección, `\agente{}` con el
  cursor dentro. (2) Escribe dentro con Intro, una línea en blanco y una nota al pie: todo sigue en magenta. (3) Un `%` dentro de la
  nota sale `\%`. (4) Borra la `}` del final: `\agente{` se subraya en rojo, con el aviso al pasar el ratón; vuelve a ponerla. (5) En
  3.A.39, las notas que eran magenta se ven enteras en magenta. Todo, también en VS Code. (6) Si quieres, compila 3.A.34: vuelve a
  dar PDF, y las notas no salen en él.

  **0.59 (23/12/2026; la tercera de F6: seleccionar, copiar, enlaces y buscar en el iPad)**: en la app del iPad del simulador se
  selecciona texto como en iPadOS: se mantiene pulsada una palabra y se arrastra, el doble toque elige la palabra, el triple el
  párrafo, y las dos bolitas azules alargan o acortan. Lo seleccionado se copia con «Copiar» (o ⌘C), con las reglas de la Mesa del
  Mac: párrafos juntos, palabras partidas sin guion, sin cabeceras ni números de página y las notas al pie al final. Los enlaces del
  PDF se siguen: un toque salta, «Volver a la página N» vuelve, al mantener pulsado sale la vista previa y las webs preguntan antes
  de abrir Safari. Y se busca con la lupa (o ⌘F), con o sin tildes, con cuántos resultados hay y flechas para pasar de uno a otro.
  El doble toque sobre el texto ya no acerca: elige la palabra (en el margen sigue acercando). La app del Mac no cambia (no hace
  falta reinstalarla). Está escrita sin poder compilarla: la tarea la fabrica por primera vez.
  Cómo probarla: lanzar la tarea *Probar la app en el simulador de iPad* (no descarga nada) y abrir el PDF de un tema; el ratón hace
  de dedo y el clic sostenido es mantener pulsado. (1) Clic sostenido en una palabra: se selecciona; sin soltar, arrastrar coge más;
  al soltar sale «Copiar». (2) Arrastrar las bolitas azules. (3) Doble clic en una palabra, triple en un párrafo; un clic fuera lo
  quita. (4) «Copiar» y pegar (⌘V) en el campo de la lupa. (5) En el índice del principio, un clic lleva al apartado y «Volver a la
  página N» vuelve; clic sostenido en una entrada, la vista previa. (6) La lupa: una palabra, con o sin tildes; las flechas pasan de
  uno a otro. Si ⌘C o ⌘F no hacen nada en el simulador, «Copiar» y la lupa. Si algo falla o la tarea no llega a fabricar la app,
  decir a Claude «hecho» y qué ha pasado: los registros los lee él.
  Probada el 23/12/2026 a las 18:48: «He hecho todas las pruebas, todo perfecto».

  **0.60 (23/12/2026; la cuarta de F6: las marcas en el iPad)**: en la app del iPad del simulador se marca como en Acrobat: con
  un texto seleccionado, el menú dice Resaltar, Subrayar y Tachar (con el color que se eligió la última vez). Un toque en una
  marca la rodea de azul y saca su menú: Color (en los resaltados y subrayados), Comentar… (una ventanita para escribir; la marca
  lleva después un puntito al final, como en el Mac) y Borrar. Las marcas que ya traía el PDF también se cambian o se borran (las
  de otros programas que el iPad aún no sabe guardar, solo se borran). Se guardan solas en el PDF, sin preguntar, al pasar a otra
  pestaña, al volver a la lista, al cerrar la pestaña y al salir de la app (como Acrobat), y con ⌘S; mientras haya algo sin
  guardar, el nombre de la pestaña acaba en « •». Para guardar, la app lleva MuPDF dentro, fabricado desde sus fuentes por la
  tarea la primera vez (descarga 61,5 MB de mupdf.com, con el visto bueno del usuario, y tarda unos minutos), que antes comprueba
  en el Mac que guarda igual que la Mesa. La tarea ya no pisa los PDF del simulador con marcas guardadas. Aún no: la paleta, las
  notas y los cuadros de texto nuevos, ni deshacer (la 0.60.1). La app del Mac no cambia (no hace falta reinstalarla). Escrita
  sin poder compilarla: la tarea la fabrica por primera vez.
  Cómo probarla: lanzar la tarea *Probar la app en el simulador de iPad* (la primera vez, unos minutos más: MuPDF) y abrir el PDF
  de un tema. (1) Seleccionar un párrafo (clic sostenido y arrastrar, o triple clic) y, en el menú, «Resaltar»; luego otro,
  «Subrayar», y otro, «Tachar»: la pestaña acaba en « •». (2) Un clic en el resaltado: borde azul y su menú; «Color» › Verde.
  (3) Otra vez su menú: «Comentar…», escribir algo y «Hecho»: sale un puntito al final de la marca. (4) Pasar a la lista
  (Documentos): la « •» se va (se ha guardado). (5) Cerrar la pestaña y abrir el mismo PDF: las marcas siguen, ya en el PDF.
  (6) Borrar una marca desde su menú y cerrar la pestaña: al abrirlo otra vez, no está. (7) Si se puede, salir a la pantalla de
  inicio del iPad con una marca sin guardar y volver: la « •» se ha ido. Si algo falla (o la tarea dice «Aviso: la app se
  fabrica sin MuPDF»), decir a Claude «hecho» y qué ha pasado: los registros los lee él.
  Probada el 24/12/2026 a las 00:45: «Todo perfecto».

  **0.60.1 (24/12/2026; la otra mitad de la 0.60: la paleta, las notas, los cuadros de texto y deshacer en el iPad)**: a la
  derecha de la lectura sale la paleta de la Mesa del Mac, que se mueve por su rayita de arriba: Seleccionar, Comentario,
  Resaltador y Texto, y debajo, deshacer y rehacer. Con el Resaltador puesto, se pasa el dedo por el texto y se resalta (o se
  subraya o se tacha, en su color) al soltar; la página se mueve entonces con dos dedos. Pulsado otra vez, sus colores y sus
  modos. Con el Comentario, el dedo por el texto lo comenta, y un toque en el margen deja una nota con su ventanita. Con el
  Texto, un toque y se escribe encima de la página, con la letra del cuadro, A−, A+, la papelera y «Listo». Una nota o un cuadro
  se eligen con un toque y se arrastran; el cuadro, además, se ensancha por el asa de su derecha; el doble toque los abre.
  Deshacer y rehacer van paso a paso, en cada pestaña, también después de guardar (las flechas de la paleta, ⌘Z y ⇧⌘Z). La app
  del Mac no cambia (no hace falta reinstalarla). Escrita sin poder compilarla: la tarea la fabrica por primera vez.
  Cómo probarla: lanzar la tarea *Probar la app en el simulador de iPad* (no descarga nada) y abrir el PDF de un tema; el ratón
  hace de dedo. (1) Pulsar el rotulador de la paleta y arrastrar el ratón por una frase: queda resaltada al soltar. Pulsarlo otra
  vez: elegir Verde y Subrayar, y arrastrar por otra. Desplazarse con dos dedos en el trackpad. (2) Pulsar el bocadillo y hacer
  clic en un margen: sale una nota y su ventanita; escribir y «Hecho». Arrastrarla a otro sitio. (3) Pulsar el cuadro con la T y
  hacer clic en la página: escribir algo, A+ un par de veces y «Listo». Un clic en él y tirar del asa de la derecha: se ensancha;
  arrastrarlo; doble clic: se escribe otra vez. (4) Las flechas de abajo de la paleta: deshacen y rehacen cada paso, con su nombre
  en el aviso de abajo (y ⌘Z y ⇧⌘Z). (5) Volver a la lista y abrir otra vez el PDF: todo sigue; deshacer la nota: se va. (6) Esc
  suelta la herramienta. Si algo falla o la tarea no llega a fabricar la app, decir a Claude «hecho» y qué ha pasado: los
  registros los lee él.

  **0.60.2 (24/12/2026; el Mac guarda en el mismo PDF)**: la Mesa del Mac ya no hace copias «(copia Mesa)»: ⌘S (y guardar al
  cerrar una pestaña) guarda las marcas en el PDF que se abrió, como Acrobat, y la pestaña sigue siendo la suya. Para no
  romperlo nunca, escribe antes en una copia de trabajo que solo si sale bien y está entera ocupa el sitio del PDF, de una vez
  (como el iPad); si otro programa cambió el PDF mientras, no lo pisa y lo dice. Las copias de prueba que quedaban van a la
  Papelera al instalar esta versión, una sola vez y diciendo cuáles (se pueden devolver desde la Papelera). Hay que reinstalar
  la app del Mac.
  Cómo probarla: lanzar la tarea *Instalar o actualizar la app TCEE*; al final dice «Copias de prueba de la Mesa…» con las que
  ha llevado a la Papelera (o que no había ninguna). (1) En la Mesa, abrir un PDF que no importe (uno de un tema), resaltar algo
  y ⌘S: dice «Guardado en el PDF» y el nombre de la pestaña no cambia. (2) Cerrar la pestaña y abrir el mismo PDF: el
  resaltado sigue. (3) Abrirlo en Vista Previa: también está. (4) En la Papelera del Dock, las copias «(copia Mesa)» que se
  hayan llevado. Si algo falla, decir a Claude «hecho» y qué ha pasado: los registros los lee él.

  **0.61 (24/12/2026; la sexta de F6: el iPad de verdad y el lápiz)**: la app pasa del simulador al iPad, con la cuenta gratuita
  de Apple, con una tarea nueva, *Instalar la app en el iPad*: la fabrica, la firma con la cuenta (Xcode hace el certificado y
  el permiso para este iPad), la instala por cable o por wifi, le pone unos PDF de temas (sin pisar los que tengan marcas) y la
  abre. Con la cuenta gratuita deja de abrirse a los 7 días: se lanza la tarea otra vez y lo de dentro se queda. Y el lápiz: en
  la paleta, debajo de la T, la herramienta Lápiz; con ella, el Apple Pencil escribe en la página y el dedo desplaza y elige.
  Su menú (pulsarla otra vez): cuatro colores y tres grosores. Cada trazo se deshace uno a uno; lo escrito se guarda en el PDF
  como lo escrito a mano de Acrobat (se ve igual en el Mac). Con el Pencil Pro, apretarlo hace lo que diga Ajustes › Apple
  Pencil (la paleta junto a la punta, o cambiar entre el Lápiz y la herramienta de antes); el doble toque, igual; al acercar la
  punta sin tocar, su sombra. Para borrar lo escrito: deshacer, o tocarlo con el dedo y Borrar. La app del Mac no cambia para
  el usuario (no hace falta reinstalarla). Escrita sin poder compilarla ni probarla en un iPad: la tarea la fabrica por primera
  vez.
  Cómo probarla: conectar el iPad al Mac con el cable, desbloquearlo y lanzar la tarea *Instalar la app en el iPad*. Antes, una
  sola vez: la cuenta de Apple en Xcode (Xcode › Settings › Apple Accounts; la gratuita vale) y, en el iPad, «Confiar» en este
  Mac y el Modo de desarrollador encendido (Ajustes › Privacidad y seguridad; pide reiniciar); si falta algo, la tarea dice qué
  y dónde. La primera vez pregunta si descarga PDFium para el iPad (unos 6,5 MB, de la misma fuente que el del Mac): escribir s
  y pulsar Intro; tarda unos minutos más, por MuPDF para el iPad. Al acabar, el iPad aún no se fía de la cuenta: en el iPad,
  Ajustes › General › VPN y gestión de dispositivos › «Apple Development: …» › Confiar, y lanzar la tarea otra vez. Ya en la
  app: (1) abrir un PDF de la lista: se lee y se desplaza con el dedo; (2) elegir el Lápiz en la paleta (debajo de la T) y
  escribir con el Pencil; con el dedo, la página se sigue desplazando; (3) en el menú del Lápiz, otro color y otro grosor, y
  escribir otra vez; (4) deshacer lo último: se va; (5) volver a la lista y abrir otra vez el PDF: lo escrito sigue ahí; (6) con
  el Pencil Pro, apretarlo: la paleta sale junto a la punta (si en Ajustes › Apple Pencil está «Mostrar la paleta de
  herramientas»); (7) acercar la punta sin tocar: se ve su sombra. Sin cable, la próxima vez: con el cable puesto, en Xcode ›
  Window › Devices and Simulators, marcar «Connect via network». En el simulador (la tarea de siempre), el ratón hace de lápiz.
  Si algo falla, lanzar la tarea otra vez (trae al Mac el registro de la app) y decir a Claude «hecho» y qué ha pasado.

  **0.61.1 (24/12/2026; la séptima de F6: los PDF de iCloud en el iPad)**: en la lista de documentos del iPad, debajo de los
  suyos, una sección de iCloud: «Elegir una carpeta de iCloud…» abre el selector de Archivos y, elegida (por ejemplo, la de los
  PDF de los temas), salen sus PDF; los que aún no están en el iPad llevan la nube y se descargan al abrirlos. De prueba, como
  hizo la Mesa del Mac hasta la 0.60.2: el original no se toca nunca; al guardar, las marcas van a una copia, «… (copia
  iPad)», junto al original en la misma carpeta, y la pestaña pasa a ser esa copia (las veces siguientes se guarda en ella). Así
  iCloud la lleva al Mac y se ve allí. Con la cuenta gratuita, la app no tiene iCloud propio: eso, más adelante. La app del
  Mac no cambia. Escrita sin poder compilarla ni probarla en un iPad.
  Cómo probarla: lanzar otra vez la tarea *Instalar la app en el iPad* (no descarga nada). En el iPad: (1) en la lista, abajo,
  «Elegir una carpeta de iCloud…» y elegir iCloud Drive › OPO - TCEE › PDF temas; (2) abrir uno de sus PDF (si lleva la nube,
  primero la rueda) y escribir o resaltar algo; (3) volver a la lista: la pestaña se llama ahora «… (copia iPad)» y esa copia
  sale en la carpeta, junto al original; (4) en el Mac, en esa carpeta de iCloud Drive, abrir la copia (en la Mesa o en Vista
  Previa): lo marcado está; el original, sin tocar; (5) cerrar la app del iPad del todo y abrirla otra vez: la carpeta sigue
  elegida. Si algo falla, lanzar la tarea otra vez y decir a Claude «hecho» y qué ha pasado: los registros los lee él.
