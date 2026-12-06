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
| `app/ui/js/latexhtml.js` | Lector del LaTeX de un tema para el editor: bloques, HTML limpio, índice, notas y LaTeX con colores (§8). |
| `app/ui/js/editor.js`, `app/ui/css/editor.css` | Pantalla del editor (§8). |
| `app/ui/js/app.js` | Navegación por secciones (en la dirección: `#temas?ej=3&parte=A` o `#editor?tema=3.B.15`, para que ⌘R vuelva al mismo sitio) y teclas de la pantalla activa. |
| `app/pruebas/servidor.js`, `app/pruebas/ver.js`, `app/pruebas/ver_editor.js` | Servidor que imita el esquema; capturas en claro y oscuro con comprobaciones (Temas y editor). |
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
- lo que falte en Safari se calcula en JavaScript (ejemplo: la versión aclarada de los colores de bloque muy oscuros, en `temas.js`).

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
- Ficha al pulsar un tema: bloque, ejercicio, cuerpo y compilación, con el botón *Abrir en el editor*. Esc la cierra; ↑↓ recorren
  la lista. Doble clic en un lomo o una fila: abre el tema en el editor.
- Datos: las carpetas `X.Y.N` de `temario/Ejercicio-*/Parte-*/`, los primeros 48 KB de cada `main.tex`, `.build/estado`,
  `.build/cuerpo` y `main/config/bloques.json`.
- Secciones aún vacías (Calendario, Cante, Test, Idiomas, Relaciones): dicen que siguen en el Panel Oposición de VS Code.

## 8. Editor (v0.2, fase visual: no guarda)

Para que el usuario vea cómo sería escribir los temas en la app (6/12/2026). Se abre desde la ficha de Temas (`#editor?tema=3.B.15`).
**No guarda nada**: se puede escribir para probar, los cambios viven en memoria mientras la app está abierta (también al pasar de un
tema a otro) y se pierden al cerrarla; la barra cuenta los cambios de prueba y tiene *Deshacer*.

- **Bloques** (`latexhtml.js`). El cuerpo del tema (entre `\begin{document}` y `\end{document}`) se parte en bloques que son trozos
  exactos del fichero: párrafo, título, entorno (`la`, `lnum`, `itemize`, `cita`, `specialblock`, `center`, tablas, fórmulas…),
  orden de bloque (`\imagenfit`, `\eqblock`, `\puntosclave`, `\modificaciones`…) o fórmula `$$…$$`. Los comentarios sueltos van con el
  bloque siguiente. Juntando bloques y separadores sale el fichero **idéntico** (comprobado con 3.B.15, 3.A.13 y 3.B.20): es la base
  para cuando guarde. Si al editar un bloque se crean o se unen bloques, el documento se vuelve a partir.
- **Tres modos** (⌘1, ⌘2, ⌘3), para que el usuario decida cuánto LaTeX quiere ver (decisión pendiente del planteamiento):
  *Limpio* (texto como en el PDF), *Con marcas* (el mismo texto con las órdenes en gris) y *LaTeX* (el fuente con colores, las notas al
  pie recogidas en `\footnote{…}` que se abren al pulsarlas y el preámbulo plegado).
- **Editar**: al pulsar un bloque se abre su LaTeX exacto en su sitio (área de texto con colores debajo, misma letra y medidas);
  ⌘B y ⌘I rodean o quitan `\textbf{}` y `\textit{}`; Esc o *Listo* lo cierran y vuelven a pintar todo (numeración incluida). Los
  bloques cambiados llevan una raya del color de acento a la izquierda.
- **Lo que se ve limpio**: títulos numerados como en el PDF (anexos en romanos, con los números colgando a la izquierda cuando hay
  sitio), apartados sin contenido con «Sin contenido todavía» (y ○ en el índice), notas al pie en el margen (si la ventana es estrecha o
  el PDF está abierto, se abren debajo al pulsar su número), notas de color con su significado (`config/colores.json`; la leyenda de la
  izquierda las cuenta y salta a la siguiente), fórmulas con KaTeX (`main/extension/media/katex`, se carga al abrir el editor),
  figuras de `Img/` con título y fuente (las PDF dependen de WebKit), tablas, citas, cajas de *Modificaciones a realizar*, bibliografía
  con sangría francesa, remisiones *Ver Tema X* como enlace al otro tema, referencias `\ref` resueltas y órdenes con errata
  (`\imagenit`…) señaladas.
- **PDF al lado** (botón *PDF*, ⌥⌘E): el `.build/main.pdf` del tema en un marco con el visor de WebKit, sin sincronizar todavía (eso
  será traer *Revisar*: `REVISAR.md`).
- *Compilar* y *Claude* están a la vista pero avisan de que llegarán cuando el editor guarde.
- Rendimiento medido en Chromium: 3.B.15 (427 bloques) se abre en ~0,5 s y 3.B.20 (1.309 bloques, ~800 fórmulas) en ~1 s.
- `alert()` y `confirm()` no funcionan en la app (la envoltura no tiene delegado de interfaz): no usarlos.

## 9. Pruebas

`node main/app/pruebas/ver.js <carpeta TCEE> <carpeta de capturas>`: capturas en claro y oscuro con Playwright y comprobaciones
(sin errores en la consola, Esc cierra la ficha, 4.º ejercicio, una búsqueda, una sección vacía, ningún resto de LaTeX en los títulos).
`node main/app/pruebas/ver_editor.js <carpeta TCEE> <carpeta de capturas> [tema]`: el editor con un tema real (notas en el margen,
nada de LaTeX en *Limpio*, abrir un bloque, escribir, Esc, modos, *Deshacer*, PDF, índice y vuelta a Temas). Las figuras que no estén
en la carpeta de prueba salen en la consola como 404.
Usan WebKit si está instalado y, si no, Chromium. En la nube WebKit no se puede descargar: la prueba real de WebKit es la app en el Mac.

## 10. Siguientes pasos

- El usuario prueba la app y dice qué ve y qué quiere cambiar; cada pantalla nueva se construye igual (solo lectura).
- Editor: según lo que diga al probarlo (modo, edición por bloques o del documento entero, notas, PDF), y después la primera escritura:
  guardado, autoría (`AUTORIA.md`) y fusión (`EDICION_SIMULTANEA.md`) hechos en código nativo, y *Revisar* sincronizado.
- Pantallas que faltan: Calendario, Cante, Test, Idiomas y Relaciones.
- Más adelante: iPad, consultas automáticas y aprendizaje sobre el historial.
