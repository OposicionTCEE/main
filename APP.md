# App TCEE

App propia que sustituirá a VS Code y al panel TCEE. **Fase visual** (desde el 6/12/2026): se construye pantalla a pantalla para
ver qué forma debe tener; **solo lee** la carpeta TCEE y no cambia nada. El usuario sigue trabajando en VS Code hasta que la app
haga lo necesario.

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
| `app/mac/TCEE.swift` | Envoltura: ventana (recuerda tamaño y posición), menús en castellano (⌘R recarga), esquema `tcee://`, enlaces http(s) al navegador. |
| `app/mac/Info.plist` | Plantilla: el instalador pone la versión (`app/mac/VERSION`) y la carpeta TCEE (clave `TCEERaiz`). |
| `app/mac/icono.svg`, `app/mac/TCEE.iconset/` | Icono (libros en un estante con los colores de los bloques) y sus tamaños. |
| `app/ui/index.html`, `app/ui/css/app.css` | Esqueleto: barra lateral con las secciones y zona principal; estilo. |
| `app/ui/js/datos.js` | Lectura a través del esquema: `Datos.texto`, `json`, `lista` y `temario`. |
| `app/ui/js/latex.js` | Título del tema a partir del `\title` (misma lógica que `extension/parser.js`). |
| `app/ui/js/temas.js` | Pantalla Temas. |
| `app/ui/js/latexhtml.js` | Lector del LaTeX de un tema para el editor: bloques, HTML limpio, índice, notas, LaTeX con colores, dónde empieza cada bloque en el fichero y resumen rápido (§8). |
| `app/ui/js/latexcm.js` | Modo *LaTeX* del editor sobre CodeMirror: el fichero entero editable, con las notas al pie en el margen (§8). |
| `app/ui/lib/codemirror/` | CodeMirror 6 en un solo fichero (`codemirror.js`, deja lo que usa la app en `window.CM`), la receta para fabricarlo (`entrada.js`) y sus licencias (§8). |
| `app/ui/js/editor.js`, `app/ui/css/editor.css` | Pantalla del editor: pestañas, *Limpio* y *LaTeX* (§8). |
| `app/ui/js/barra.js` | Barra de pestañas del editor: buscador de temas (⌘P) y nota nueva (⌘⇧N) (§8). |
| `app/ui/js/modulos.js` | Carga tal cual los módulos de lógica pura del panel (`main/extension/calendario.js`, `progreso.js`, `inferencia.js`, `parser.js`…): solo admiten `require('./otro')`. |
| `app/ui/js/calendario.js`, `app/ui/css/calendario.css` | Pantalla Calendario, de momento solo para verlo (§11). |
| `app/ui/js/app.js` | Navegación por secciones (en la dirección: `#temas?ej=3&parte=A` o `#editor?tema=3.B.15&pestanas=3.B.15,3.A.13`, para que ⌘R vuelva al mismo sitio) y teclas de la pantalla activa. |
| `app/pruebas/servidor.js`, `app/pruebas/ver.js`, `app/pruebas/ver_editor.js`, `app/pruebas/ver_calendario.js` | Servidor que imita el esquema; capturas en claro y oscuro con comprobaciones (Temas, editor y Calendario). |
| `scripts/instalar_app.sh` | Fabrica e instala la app (tarea *Instalar o actualizar la app TCEE*). |

## 3. El esquema tcee:// (una sola procedencia, solo lectura)

| Dirección | Devuelve |
|---|---|
| `tcee://tcee/app/<ruta>` | `main/app/ui/<ruta>` |
| `tcee://tcee/datos/<ruta>` | `<TCEE>/<ruta>`. `?hasta=N`: solo los N primeros bytes. `?opcional=1`: si no existe, 204 vacío en lugar de 404 (sin ruido en la consola). |
| `tcee://tcee/lista/<ruta>` | Lo que hay en una carpeta de TCEE, sin ocultos: `[{"nombre", "carpeta"}]`. |

Las rutas que salen de TCEE (`..` o enlaces) dan 403. Nada se guarda en caché (`no-store`). Como todo viene de la misma procedencia,
las pantallas usan `fetch('/datos/…')` sin más. Cuando llegue la escritura (el editor), irá por una vía aparte y explícita
(mensajes de la página a Swift), nunca por este esquema.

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

## 6. Diseño

- Papel neutro y tinta (claro: papel `#FBFBFA`, tinta `#1D1E20`; oscuro: `#19191B` y `#ECECEA`); el único color con intensidad es
  el de los bloques (`config/bloques.json`); el acento es el del sistema.
- Títulos de los temas en Charter (la serif de texto de macOS); la interfaz, en la letra del sistema, con cifras alineadas.
- Elemento propio: **el estante**. Cada tema es un lomo del color de su bloque y de la altura de las páginas del cuerpo
  (`.build/cuerpo`), hasta 50 (los más largos llegan arriba con una muesca); una banda marca de 25 a 35 (orientación de
  `GUIA_TEMAS.md` §2.5); lomo bajo y gris = sin medir; remate rojo = no compila.
- Modo oscuro automático (el del sistema). Los colores de bloque muy oscuros (luminancia < 0,05) llevan una versión aclarada para la noche.
- Movimiento solo cuando aporta: el estante crece una vez al abrir; la ficha entra deslizándose; se respeta *Reducir movimiento*.

## 7. Pantalla Temas (v0.1)

- Filtros: ejercicio (3.º o 4.º) y parte (A, B o ambas), guardados en la dirección; búsqueda al escribir, sin distinguir acentos (⌘F o /).
- Estante por bloques (en el 4.º ejercicio, por parte y en gris) y lista: código, título, páginas del cuerpo y estado de compilación.
- Ficha al pulsar un tema: bloque, ejercicio, cuerpo y compilación, con el botón *Abrir en el editor*. Pulsar otra vez el mismo
  tema, o Esc, la cierra; ↑↓ recorren la lista. Doble clic en un lomo o una fila: abre el tema en el editor.
- Datos: las carpetas `X.Y.N` de `temario/Ejercicio-*/Parte-*/`, los primeros 48 KB de cada `main.tex`, `.build/estado`,
  `.build/cuerpo` y `main/config/bloques.json`.
- Secciones aún vacías (Cante, Test, Idiomas, Relaciones): dicen que siguen en el Panel Oposición de VS Code.

## 8. Editor (v0.5, fase visual: no guarda)

Para que el usuario vea cómo sería escribir los temas en la app. v0.2 (6/12/2026): la primera versión, con tres modos. v0.3
(6/12/2026), con lo que pidió al verla: *LaTeX* editable de corrido, como en VS Code, con las notas al pie a la derecha y también
editables; fuera *Con marcas*; varios temas abiertos en pestañas, con la barra de cada tema debajo, en segundo nivel. v0.4
(6/12/2026): en *LaTeX*, fórmulas e imágenes dibujadas como en *Limpio*; el índice con su propia barra de desplazamiento. v0.5
(6/12/2026): estructura resaltada, negrita y cursiva a la vista, pliegues, buscador de temas y nota nueva en la barra de pestañas.
**No guarda nada**: se puede escribir para probar; lo cambiado vive en memoria mientras la app está abierta (también si se cierra la
pestaña de un tema y se vuelve a abrir) y se pierde al cerrarla. La barra cuenta los cambios de prueba y tiene *Deshacer*; ⌘S lo recuerda.

- **Pestañas** (primer nivel, arriba): una por tema abierto, con su código y su título corto, y un punto en vez del aspa si tiene
  cambios de prueba. Se abren desde la ficha de Temas (*Abrir en el editor*, o doble clic en el lomo o la fila); si el tema ya está
  abierto, se va a su pestaña. ⌃Tab y ⌃⇧Tab pasan de una a otra; ⌘W, el aspa o el botón central del ratón la cierran; con el foco en
  las pestañas, ← → Inicio Fin y Supr. Al cerrar la última se vuelve a Temas; *‹ Temas*, a la izquierda, vuelve sin cerrar nada.
  La dirección guarda las pestañas (`#editor?tema=3.A.13&pestanas=3.B.15,3.A.13`) para que ⌘R las vuelva a abrir. Cada pestaña tiene
  su página entera (índice, barra y texto); las de detrás se ocultan sin destruirse (`visibility: hidden`) y, al volver, todo sigue
  donde estaba. ⌘W lo recoge la página antes que el menú *Ventana › Cerrar*: en el editor cierra la pestaña, no la ventana.
- **Buscador y nota nueva** (`barra.js`, a la izquierda de las pestañas). El buscador (⌘P) encuentra un tema por su código
  (`3B15`, `3.b.15`, `b15`) o por palabras del título, sin distinguir acentos, y lo abre en una pestaña sin volver a Temas (↑↓ e
  Intro; Esc lo vacía). La nota nueva (⌘⇧N, icono de nota) hace lo mismo que *Nueva nota* del panel, con sus funciones
  (`inferencia.js`): propone el tema de destino (el código escrito en la nota, palabras del título, el tema abierto y los recientes;
  *Otro tema* busca cualquiera), pregunta si viene del tema abierto y añade `\textbf{NOTA (fecha, desde X):} texto` al final de
  `\modificaciones{…}` del destino. Como el editor no guarda, es un cambio de prueba de ese tema (punto en su pestaña, *Deshacer*);
  *Ver* abre el tema en *Modificaciones a realizar*.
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
  texto. Si no hay sitio para el margen (menos de 940 px para el texto: ventana estrecha o PDF abierto), las notas vuelven a su sitio,
  como en VS Code. Al dejar de escribir un cuarto de segundo se rehacen el índice, la leyenda, los cambios y el punto de la pestaña
  (`Documento.cargar` + `resumen()`); *Limpio* se vuelve a pintar al volver a él. El índice lleva al apartado y marca dónde se está
  también aquí; la leyenda selecciona la siguiente nota de ese color. CodeMirror (330 KB) se carga la primera vez que se pasa a *LaTeX*.
- **Fórmulas e imágenes en *LaTeX*** (v0.4): `$…$`, `\(…\)`, `$$…$$`, `\[…\]`, los entornos de ecuación (`equation`, `align`,
  `gather`…) y el primer argumento de `\eqblock` se ven dibujados con KaTeX (la misma función `mates` que *Limpio*) mientras el cursor no
  los toca; al pulsar uno, o llegar a él con las flechas, sale su LaTeX en el mismo sitio y las de bloque muestran además el dibujo
  debajo mientras se escribe. Las imágenes de `\imagenfit` y `\imagenfithorizontal` salen debajo de su orden, que sigue a la vista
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

### CodeMirror en la app

`app/ui/lib/codemirror/codemirror.js` es un único fichero clásico con lo que usa la app (`window.CM`, §5), fabricado con esbuild
desde `entrada.js` (misma carpeta: la lista de lo que se exporta) para Safari 15; versiones y licencias (MIT) en `LICENSE`. Para
rehacerlo (por ejemplo, al añadir una pieza a `entrada.js`), en una carpeta aparte:
`npm install @codemirror/state @codemirror/view @codemirror/commands @codemirror/language @codemirror/legacy-modes @codemirror/search @lezer/highlight esbuild`
y, desde esa carpeta, `NODE_PATH=$PWD/node_modules npx esbuild <main>/app/ui/lib/codemirror/entrada.js --bundle --minify --format=iife --target=safari15 --legal-comments=none --outfile=<main>/app/ui/lib/codemirror/codemirror.js`.
Lo hace Claude cuando haga falta; no necesita tarea.

## 9. Pruebas

`node main/app/pruebas/ver.js <carpeta TCEE> <carpeta de capturas>`: capturas en claro y oscuro con Playwright y comprobaciones
(sin errores en la consola, Esc cierra la ficha, 4.º ejercicio, una búsqueda, una sección vacía, ningún resto de LaTeX en los títulos).
`node main/app/pruebas/ver_editor.js <carpeta TCEE> <carpeta de capturas> [tema] [otro tema]`: el editor con temas reales. En *LaTeX*:
preámbulo plegado, notas al pie en su número y su texto en el margen derecho, números de línea, barra del índice que no pasa por
debajo de *Notas de color*, nota del margen con fórmulas dibujada, fórmula dibujada que al pulsarla muestra su LaTeX y al salir vuelve
a dibujarse, dibujo debajo de una fórmula de bloque al pulsarla, imagen cargada bajo su `\imagenfit`, escribir de corrido, escribir en una
nota del margen, ⌘Z y ⌘⇧Z en ella, Esc; de vuelta en *Limpio*, lo escrito (también en la nota), sin LaTeX a la vista y *Deshacer*;
abrir un bloque en *Limpio*; segunda pestaña (dirección, ⌃Tab, los cambios siguen en la primera); *LaTeX* con el PDF al lado (sin
margen); índice en *LaTeX*; cerrar con el aspa y con ⌘W; ⌘R con dos pestañas y vuelta a Temas. Desde la v0.5, también: órdenes de
estructura en negrita con aire, títulos en negrita, `\textbf`/`\textit` dibujados, plegar un apartado, abrir la segunda pestaña con el
buscador (⌘P), una nota nueva (⌘⇧N) que va al tema cuyo código lleva, y la ficha de Temas que se cierra al pulsar otra vez el mismo
tema. Las figuras que no estén en la carpeta de prueba salen en la consola como 404. La carpeta de prueba necesita también
`main/extension/*.js` (el buscador y la nota usan `inferencia.js`).
`node main/app/pruebas/ver_calendario.js <carpeta TCEE> <carpeta de capturas> [AAAA-MM]`: el Calendario con los calendarios de la
carpeta `progreso` (rejilla, temas de cada día, semana, cambiar de mes, elegir un día y abrir su tema en el editor).
Usan WebKit si está instalado y, si no, Chromium. En la nube WebKit no se puede descargar: la prueba real de WebKit es la app en el Mac.

## 10. Siguientes pasos

- El usuario prueba la app y dice qué ve y qué quiere cambiar; cada pantalla nueva se construye igual (solo lectura).
- Editor: lo que diga el usuario al probar la v0.5 (estructura, pliegues, buscador y nota) y después la primera escritura: guardado, autoría (`AUTORIA.md`) y fusión (`EDICION_SIMULTANEA.md`) hechos en código nativo, y *Revisar* sincronizado.
- Calendario: lo que diga al verlo; crear calendarios y los ajustes del día a día (librar, mover el cante, traer temas…) cuando la
  app guarde (las mismas funciones de `calendario.js`, que ya carga).
- Pantallas que faltan: Cante, Test, Idiomas y Relaciones.
- Más adelante: iPad, consultas automáticas y aprendizaje sobre el historial.

## 11. Calendario (v0.1, solo para verlo)

La segunda pantalla migrada (6/12/2026; la propuso el usuario: la usa a diario y desde ella se abre el tema del día). Enseña lo mismo
que la pestaña Calendario del Panel Oposición porque usa su misma lógica y sus mismos datos:
- **Lógica**: `main/extension/calendario.js` (reparto de los temas entre los días, `CALENDARIO.md` §6) y `progreso.js` (el tiempo
  que le falta a cada tema, que pesa en el reparto), cargados tal cual con `modulos.js`. Lo que en el panel hace `calendarioPanel.js`
  (que usa `fs`) está copiado en `calendario.js` de la app: la vista (días, tipos y estado de cada semana) y los errores de test por tema.
- **Datos**: `progreso/calendarios/*.json`, `progreso/equipos/*.json` (tu ritmo), `progreso/test/*.json` con `test/preguntas.json`
  (preguntas falladas), `main/config/programa_<n>.json` (etiquetas) y el `main.tex` y `.build/estado` de los temas de las semanas a
  la vista (para su tiempo restante). El calendario que se ve es el elegido en la dirección o el más reciente; si hay varios, un
  desplegable (el activo de VS Code está en su memoria interna y la app no lo ve).
- **Vista**: rejilla del mes de lunes a domingo; cada día de estudio con sus temas (código, etiqueta breve y, si el tema se reparte
  entre días, el porcentaje de ese día) con el color de su bloque, como en Temas; días de cante con sus temas; días libres y
  librados; semanas alternas con un fondo distinto, la semana elegida resaltada y las trabajadas (cante pasado) atenuadas; hoy en el
  color de acento. Al lado, la semana elegida (bloque, cante, estado y sus temas en orden con el tiempo que les falta, cada uno abre el
  tema en el editor) y el día elegido (sus temas y partes). ‹ › y ← → cambian de mes, *Hoy* vuelve; Esc deja de elegir el día.
  Dirección: `#calendario?mes=2026-12&dia=2026-12-07`.
- **Lo que aún no hace**: crear o borrar calendarios, librar días, estudiar en el día libre, mover el cante, cambiar el orden o
  traer y mover temas. Los botones del día están y avisan de que eso sigue en VS Code hasta que la app guarde.
- Medido en Chromium con el calendario real (18 semanas): ~1 s en abrirse.
