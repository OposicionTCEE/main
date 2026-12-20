# Instrucciones para Claude — Entorno de la oposición TCEE

## Qué es esto
Espacio de trabajo para preparar la oposición a Técnico Comercial y Economista del Estado (TCEE).
La carpeta raíz (`TCEE/`) contiene:
- `main/` — este repositorio: configuración del entorno, scripts, análisis y todo lo que no es un tema.
- `temario/` — repositorio PRIVADO (desde el 11/10/2026) con todos los temas: `Ejercicio-3/Parte-A/3.A.1/`, `Ejercicio-4/Parte-B/4.B.7/`, etc.
  Cada carpeta de tema tiene `main.tex`, la carpeta `Img/` con sus figuras (el preámbulo usa `\graphicspath{{Img/}}`)
  y, si ha compilado, el PDF `X.Y.N.pdf` (no se sube a GitHub). Las figuras nuevas van siempre en `Img/`, con `\imagenfit[alto]{…}{…}{…}`
  o `\imagenfithorizontal{…}{…}{…}`, salvo en los anexos, donde no se usan (tamaño y reglas: `main/GUIA_TEMAS.md` §4).
  Cabecera de las páginas numeradas (de la Introducción a la Conclusión): el título completo del `\title`, sin «Tema X.Y.N --», bloque «Cabecera» del preámbulo (`GUIA_TEMAS.md` §4).
  Un `\anexo{Título}` hace de `\section`: dentro, `\subsection`, `\subsubsection` y `\paragraph` (I.1, I.1.1…; páginas I-1, I-2…), con una introducción
  y, debajo, su propio índice, que sale solo; en el índice inicial solo figura su nombre (`GUIA_TEMAS.md` §6; código en el bloque «Anexos» del preámbulo).
  Al ser privado, `temario` no se descarga sin credenciales: en una sesión en la nube se pide acceso con la herramienta de repositorios (`add_repo`),
  nunca se da por inexistente porque una descarga anónima falle.

## Cómo trabajar con los temas
- Compilación: `bash main/scripts/compilar.sh temario/Ejercicio-3/Parte-A/3.A.43/main` (envuelve `latexmk -pdf -f …`).
  Compila en `.build/.tmp` y solo copia el PDF a `.build/` si se genera: con un error grave se conserva el último PDF correcto.
  Junto al PDF deja el SyncTeX y una copia del `.tex` compilado (`main.fuente.tex`, para *Revisar*: `main/REVISAR.md`); `.build/estado` se escribe al final.
  `-f` es intencionado: muchos temas tienen errores menores y el PDF debe salir igual.
  Si compila, el PDF se copia también a iCloud (`OPO - TCEE/PDF temas/Tema-X.pdf`, configurable en `~/.tcee_carpeta_pdf`).
  Al terminar imprime las páginas del **cuerpo** (del primer bloque tras la Introducción hasta la Conclusión) y las deja en `.build/cuerpo`, que enseña el panel.
  Los PDF nunca se suben a GitHub. Para compilar todos: `bash main/scripts/compilar_todo.sh [3.A.43 …]`.
  El estado de cada tema está en `main/ESTADO_COMPILACION.md`.
- **Contenido, estilo, convenciones LaTeX, colores de las notas y protocolo para trabajar un tema: `main/GUIA_TEMAS.md`.**
  Es la única guía (la copia del proyecto de claude.ai, `claude/Guia_redaccion_temas_TCEE.md`, la reproduce); leerla antes de tocar un tema.
  Lo esencial: **nunca comillas en el texto de un tema** (ni ``…'', ni «…», ni “…”), en todo caso cursiva; ecuaciones con `$…$`; en su propia línea, `\eqblock` en el cuerpo (forma, pie y nombre del modelo en `GUIA_TEMAS.md` §4) y `$$…$$` en anexos y notas; junto a cada ecuación, su fuente: modelo, autores, año y variante; remisiones `([\authorfont{Ver Tema 3.A.44}])`, autores en MAYÚSCULAS con año,
  nunca Markdown dentro de un `.tex` (rompe la compilación: ha pasado en 4.B.15 y 4.B.25); cuerpo de 18 a 22 páginas, sin enumeraciones y didáctico; los anexos desarrollan a fondo todo el cuerpo (son el manual) y las notas al pie solo aclaran (§2.5);
  nunca se pierde información, pero lo repetido se fusiona (§8.4).
- **Desde el 7/12/2026** (`GUIA_TEMAS.md` §8.1): los primeros mensajes son siempre de alineación, en conversación (estructura, anexos,
  notas y dudas), hasta el visto bueno expreso al plan; después, las tandas las lanza una a una el subagente de flujo (en Claude Code, la
  conversación principal, que no escribe en el tema), cada una con el contexto limpio; nunca las encadena el propio agente. El relevo es
  la memoria entre tandas (§8.4); el usuario puede escribir al agente en cualquier momento. Al acabar, se para con un resumen de una
  página; mensajes escuetos. Solo compila cuando el usuario lo pide, nunca
  con notas magenta en el tema. Corrige los errores seguros sin consultar y marca los dudosos `[Probable]`. Las decisiones de contenido y
  estructura valen para su tema; las de forma y proceso, para todo el temario. Este fichero y la guía mandan sobre la memoria de los agentes.
- Antes de modificar varios temas a la vez, enseñar al usuario qué se va a cambiar y esperar su visto bueno.
- Para sincronizar con GitHub (main + temario): `bash main/scripts/sincronizar_todo.sh` desde la carpeta TCEE.
- Autoría de los cambios (quién cambió qué y cuándo) en git, automática: el gancho de Claude Code (`scripts/autoria.sh`) y el panel (v0.58)
  firman cada versión y la guardan a nombre de quien la escribió, aunque haya varias sesiones a la vez. Con ella activa, **nunca `git commit`
  a mano en el temario** (el gancho lo bloquea); si no lo bloquea, manda el sistema anterior. Desde la nube, `autoria.sh firmar <ficheros>`.
  Todo en `main/AUTORIA.md`.
  Claude solo modifica el texto de los temas con sus herramientas de edición, no reescribe la historia de git ni sube nada.
- Para ver o deshacer cambios antiguos de un tema: `main/HISTORIAL.md`.
  Si informa de un conflicto en un tema, resolverlo mostrando al usuario las dos versiones del fragmento y dejando que elija.

## Panel TCEE (extensión propia de VS Code)
Código en `main/extension/` (JavaScript sin compilación: `extension.js` + `parser.js`). Tras cualquier cambio, volver a empaquetar
con `npx @vscode/vsce package --skip-license -o tcee-panel.vsix` dentro de `main/extension/` y subir el `.vsix`;
el usuario lo instala con la tarea *Instalar o actualizar el panel TCEE*. Probar `parser.js` contra todos los temas (146 carpetas el 18/10/2026) antes de publicar.
Tiempo restante (`progreso.js`; la cabecera de Acciones añade las páginas del cuerpo): reglas en `main/PROGRESO.md` (mantener código y documento a la vez). Ajustes propios de este temario
que no figuran allí: no cuentan Introducción, Conclusión ni Preguntas Test. Datos en el repositorio PRIVADO `progreso`; no copiarlos a `main` ni a `temario`.
Nueva nota (`inferencia.js`): añade `\textbf{NOTA (dd/mm/aaaa[, desde X.Y.N]):} texto` como párrafo final de `\modificaciones{…}` del tema destino
(buscado tras `\begin{document}`: en el preámbulo está la definición de la macro).
Panel Oposición (`panelOposicion.js` + `media/panel.js/.css`, pestaña webview): pestañas Calendario, Temas (`media/temas.js`: cartas por bloque de `config/bloques.json`, filtro de ejercicio y partes, páginas del cuerpo de cada tema),
Relaciones, Cante y Test; se abre en una ventana aparte (`workbench.action.moveEditorToNewWindow`). La cabecera y el contenedor de la pestaña se crean una sola vez y cada repintado conserva la posición de lectura (`media/desplazamiento.js`; reglas, regla para pestañas nuevas y prueba `extension/pruebas/panel_desplazamiento.js` en `main/CANTE.md` §9). En la cabecera, los trabajos en marcha (transcribir, identificar voces), que siguen aunque se cambie de pestaña o se cierre el panel (`main/CANTE.md` §10). Lo que abre (temas, líneas) va a la ventana principal:
`tcee.irA(uri, linea, {principal:true})` usa el último grupo de editores de texto activo.
Para ahorrar batería guarda por tema el texto y los pendientes y solo los recalcula si cambia el fichero, el documento abierto o `.build/estado`;
`Progreso.todos()` se guarda 5 s. La transcripción del cante nunca se lanza sola (botón *Transcribir*). El plan semanal se eliminó (v0.11).
Cante (`cante.js` + `media/cante.js`): graba con ffmpeg y transcribe con whisper.cpp en el Mac; fichas en el repositorio PRIVADO `progreso/cantes/`,
audio solo en el Mac; *Adjuntar audio* junta varios audios en un cante y en el detalle se marcan Exposición/Descartar sobre la onda o seleccionando el texto (instante de cada palabra, `-ojf`) y se corrigen palabras (duración real; el resto es material complementario); *Guardar* bloquea y manda a la Papelera los originales adjuntados; *Identificar voces* (sherpa-onnx, `voces.js` + `scripts/diarizar.py`, también en las clases). Reglas en `main/CANTE.md` (mantener código y documento a la vez); instalación con `scripts/instalar_cante.sh`.
Test (`testPanel.js` + `media/test.js`): banco en el repositorio `test` (`TCEE/test/preguntas.json`, un único fichero; mantener los `id`),
respuestas en el repositorio PRIVADO `progreso/test/<Mac>.json`. Reglas en `main/TEST.md` (mantener código y documento a la vez).
Atajos en `.tex`: ⌘B/⌘I (`tcee.negrita`/`tcee.cursiva`, envuelven o desenvuelven en `\textbf`/`\textit`); vista previa de fórmulas propia
(`formulas.js` + MathJax en `lib/`: al pasar el ratón y ⌘⌥M; también imágenes, `imagenes.js`; empareja bien los `aligned` anidados, a diferencia de LaTeX Workshop, cuya vista previa está apagada). Reglas en `main/FORMULAS.md`.
Notas al pie contraíbles (`notas.js`, ⌘⌥N; se contraen al abrir): las notas van en varias líneas (`\footnote{%` ⏎ contenido ⏎ `}`; el % se pone y quita solo);
`scripts/notas_pie.js` reescribe las antiguas sin cambiar el PDF. El preámbulo (de la línea tras `\documentclass` a «% --- Datos del tema ---»; no desde `\documentclass`, donde manda el tramo de LaTeX Workshop) también se pliega al abrir (`activarPreambulo`, ajuste `tcee.preambuloContraidoAlAbrir`). Reglas en `main/NOTAS.md`.
Edición simultánea (`fusion.js`, `activarFusion` en `extension.js`): si Claude cambia un `.tex` mientras el usuario tiene cambios sin guardar, el panel combina las dos versiones justo antes de guardar (fusión a tres bandas, como `git merge-file`); si tocaron las mismas líneas, deja la del usuario y, debajo, la del disco comentada, con un aviso para elegir. Con `files.saveConflictResolution` en `TCEE.code-workspace`, VS Code ya no pregunta «Comparar / Sobrescribir». La base solo se toma del disco cuando el editor coincide con él (nunca de `isDirty`, que llega desfasado tras guardar). Registro en *Salida › Panel TCEE: fusión*; ajuste `tcee.fusionAlGuardar`. Reglas en `main/EDICION_SIMULTANEA.md`.
Autoría (`autoria.js`, v0.58): firma lo que el usuario guarda, crea, renombra o borra en VS Code dentro del temario (`temario/.git/autoria/usuario.tsv`,
con una marca justo antes de escribir) y deja en `temario/.git/autoria/modo` si manda la autoría automática (ajuste *Autoría automática*); el resto,
en `scripts/autoria.sh`. Reglas y pruebas: `main/AUTORIA.md`.
Escritura (`escritura.js`, reglas en `main/ESCRITURA.md`): ⌘B/⌘I/⌃H salen del grupo o quitan la orden; ⌘⌥U mayúsculas; `$` automático; `\color` → `\textcolor{}{}`;
`\hl{}` (paquete soul); ⌃C rodea de color; ⌘⌥K y la acción «Atajos» muestran los atajos;
`\lnum`/`\la` + Intro → lista; Intro en una lista añade `\item`; `\cita` → `\begin{cita}[Autor][Año][Obra]` (entorno definido en todos los temas). Paleta en `config/colores.json`. **Para Claude**: qué significa cada color en un tema
(magenta = indicación para Claude; rojo = nota del usuario, no es una orden; naranja = por verificar; el azul ya no se usa) y qué hacer con él: `main/GUIA_TEMAS.md` §7.
Idiomas (pestaña del Panel Oposición; interfaz y datos en la lengua del panel: textos de interfaz en `media/i18n-idiomas.js` con `ui()`/`tr()`, datos traducidos en `<l>/lengua/` del paquete, definiciones en `<l>/definiciones.json`; fases 1–3 hechas: `idiomas.js`, `idiomasPanel.js`, `media/idiomas.js`; fases 2–3 en `idiomasPracticas.js`, `idiomasTextos.js`, `idiomasHerramientas.js`, `media/idiomasPracticas.js`; clases con profesores en `idiomasClases.js` (transcripción palabra a palabra, corrección con doble clic y voces como en el cante desde la v0.51); voces neuronales Piper en `idiomasVoz.js` + `scripts/idiomas/voz.py`): diseño, fases, fuentes, licencias y reglas en `main/IDIOMAS.md`. Contenido en el repositorio público `idiomas` (`TCEE/idiomas`; solo se descarga: tarea «Descargar o actualizar el paquete de idiomas» y *Sincronizar*);
datos del usuario solo en local (`TCEE/idiomas-<nombre>/`; `revision.json` = preguntas que el usuario marcó para revisar contigo: léelas por el puente con su Mac cuando lo pida). Fuentes descargadas en el Mac con `scripts/idiomas/descargar_fuentes.sh` (`TCEE/.fuentes-idiomas/`; sin tarea: ver abajo).
Acción Notas del tema con Claude (`tcee.notasClaude`): pide tema y pasada (primera/segunda; propone segunda si hay etiquetas naranjas) y abre Claude Code con el encargo prellenado donde diga Ajustes: barra lateral, pestaña o ventana aparte, la misma si ya hay una (`claudeCode.js`, también para Rehacer informes; siempre lo copia; reglas en `main/AJUSTES.md` §4).
Revisar (`tcee.revisar`, ⌘⌥E; v0.54–0.55): ventana aparte con el `main.tex` y su PDF lado a lado, desplazamiento sincronizado por el borde de arriba y renglón a renglón (por defecto manda el PDF y el otro lado va al parar; también al cambiar de lado o continuo; atenuado del lado sin ratón; deslizamiento suave), PDF fijo hasta pulsar *Actualizar* (foto de PDF + SyncTeX + copia del `.tex` que deja `compilar.sh` en `.build/main.fuente.tex`), párrafos seguidos por contenido aunque se muevan. `revisar.js`, `synctex.js`, `mapaLineas.js`, `revisarHtml.js`, `media/revisar.js/.css`, pdf.js en `lib/pdfjs/`. Reglas y pruebas: `main/REVISAR.md`.
Ajustes (`tcee.ajustes`, acción siempre visible y ⚙ en la cabecera de Acciones; v0.53): ventanita con la versión del panel; catálogo de acciones en `acciones.js` (lo usan la vista, Ajustes y Atajos), lista declarativa en `ajustes.js`, ajustes en `package.json` guardados en `TCEE.code-workspace` (iguales en todos los Macs). Reglas y cómo añadir una acción o un ajuste: `main/AJUSTES.md`; pruebas `extension/pruebas/ajustes.js` y `claude_code.js`.
Acción Rehacer informes (`tcee.rehacerInformes`): ejecuta `scripts/armonizacion.js estado` y copia el encargo para Claude Code. El progreso guarda además minutos por día (`dias`) en el fichero de cada Mac.
Calendario de vueltas (pestaña Calendario): reglas y razonamiento en `main/CALENDARIO.md` (mantener código y documento a la vez).
`calendario.js` (generar semanas temático/correlativo/aleatorio, reparto diario, librar días, mover cante), `afinidad.js` (relaciones entre temas),
`calendarioPanel.js` (guardar y aplicar cambios) y `media/calendario.js` (vista mensual). Programa del ejercicio en `config/programa_3.json`.
Los calendarios se guardan en el repositorio PRIVADO `progreso/calendarios/`. La generación usa solo las reglas (ámbitos y etiquetas de `config/programa_3.json` + pesos de `afinidad.js`); el calendario de la preparadora solo sirvió para fijarlas. 3º y 4º ejercicio nunca se mezclan.

Bloques temáticos del temario en `config/bloques.json` (`ejercicios.<n>.bloques[]`: id, nombre, grupo, color, temas). Es la fuente única de a qué bloque
pertenece cada tema: no guardarlo en las carpetas ni en los `.tex`. Solo existe aún para el 3er ejercicio.

**Tareas de VS Code** (`TCEE.code-workspace`): solo las de uso habitual del usuario. Las temporales o auxiliares (descargas de una vez,
preparación de material para Claude, migraciones) se quitan en cuanto dejan de hacer falta, explicando al usuario por qué se quitan y por qué
no las necesita; el script se conserva en `scripts/` y Claude lo ejecuta o vuelve a añadir la tarea solo mientras haga falta.

Historia del proyecto, decisiones tomadas y tareas pendientes: `main/CONTEXTO.md` (leerlo al empezar una tarea nueva).

## App TCEE (en construcción: fase visual)
App propia que sustituirá a VS Code y al panel (decisión del 6/12/2026): pantallas web sin compilación en `main/app/ui/`, que la app lee de
la carpeta cada vez que se abre (⌘R recarga), dentro de una envoltura nativa de macOS en Swift (`main/app/mac/TCEE.swift`, AppKit + WKWebView).
Base: Swift, por ahora (decisión provisional del usuario, 6/12/2026); Electron queda como alternativa (`main/CONTEXTO.md`).
De momento **solo lee** (esquema `tcee://`) y el usuario sigue trabajando en VS Code; lo único que escribe: si el usuario lo enlaza, su
calendario «TCEE» de iCloud (puente página → Swift con EventKit, `app/ui/js/nativo.js`; `main/APP.md` §13), y, desde la 0.4 y solo cuando
el usuario pulsa *Sincronizar*, lo mismo que la tarea de VS Code (`scripts/sincronizar_todo.sh`). La envoltura usa el git del Mac (clase
`GitMac`): estado de los cinco repositorios en tres colores abajo del menú (`github.js`, §15) e historial de cada tema en el editor, por
días y sesiones, con lo cambiado dentro del tema y en el modo del editor (`historial.js`, §17). Desde la 0.5, la cuenta de GitHub se
vincula desde la app (clase `CuentaGitHub`: código de GitHub, sesión en el llavero; *Client ID* en `main/config/github.json`, §15).
Ajustes de todas las secciones en una ventana (⚙ arriba a la derecha, ⌘,; `ajustes.js`, §16: cada sección registra su pestaña;
General: *Cuentas vinculadas*, *Atajos de teclado* y *Acerca de*). Atajos (`comandos.js` + `atajos.js`, §19; de prueba): toda acción
nueva sin botón se declara con `Comandos.definir` junto a su código; las de botón (con un `data-*` fijo y texto) salen solas. Menú de secciones solo en Temas (0.10; en las demás, ⌥S, sin botón) y carrusel de ⌃Tab
en `app/ui/js/app.js`. Pantallas hechas: Temas, el Calendario (con `main/extension/calendario.js` y `progreso.js` cargados tal cual por
`app/ui/js/modulos.js`, y el enlace con iCloud, con la elección de los calendarios que se ven; crear un calendario, librar días,
mover el cante y traer o mover temas, de prueba, con `afinidad.js` también tal cual: §11), Cante (ver y escuchar; el audio lo sirve la envoltura en `tcee://tcee/audio/…`
y la forma de onda, desde la 0.6, la op «onda» del puente con AVFoundation; el resto del gadget del panel, de prueba: en memoria, sin guardar;
transcribir e identificar voces, de prueba, en `app/ui/js/trabajos.js`, con su avance en el menú lateral), Idiomas (v0.2: todo lo del panel; desde el 7/12/2026, también grabar, transcribir, corregir solo y crear o eliminar perfiles y clases, como vista previa; con `main/extension/idiomas.js`,
`idiomasTextos.js`, `media/i18n-idiomas.js` e `idiomasPanel.js` —este, con un `fs` de solo lectura en memoria— cargados tal cual; partes en `app/ui/js/idiomasPersonal.js`, `idiomasVerbos.js` e `idiomasExpresion.js`; de prueba; `main/APP.md` §14), Test
(`app/ui/js/test.js`, con las reglas de `TEST.md`; de prueba: no guarda lo respondido; §18) y el editor
(pestañas con varios temas; `app/ui/js/editor.js`, `latexhtml.js`, que parte el tema en bloques exactos del fichero, y `latexcm.js`, el modo
LaTeX sobre CodeMirror en `app/ui/lib/codemirror/`, con las notas al pie en el margen y las fórmulas e imágenes dibujadas; nota por pasos y buscador de temas en `barra.js`; las ayudas de escritura de VS Code en `escritura.js`, con el del panel cargado tal cual
y la hoja de atajos ⌘⌥K: `ESCRITURA.md`; se puede escribir para probar, pero no guarda; botón *Agente*: el agente del tema, de prueba, `app/ui/js/agente.js`: alineación en conversación, distribuidor de tandas, *Volver al inicio* con la memoria, modelo y potencia y, desde la 0.10, la bandeja de mensajes de la Mesa, `app/ui/js/bandeja.js`, que no se ejecutan hasta dárselos, §20) y la Mesa (0.8–0.40, fases 1 y 2 de prueba: pestañas de documentos y marcas; el PDF lo dibuja la envoltura con PDFKit en una vista nativa encima del hueco que deja la página, que le manda dónde está y se queda con el teclado: `app/ui/js/mesa.js`, clase `MesaMac`; paleta como la de Acrobat, movible: Seleccionar, Comentario, Resaltador con sus colores y modos, Texto escrito en la página, Recortar y Agente; panel lateral fijo (Índice, Miniaturas, Marcas y Mensajes); el cursor, las notas y los cuadros de texto como en Acrobat y en una pizarra (se eligen, se arrastran y el doble clic los abre); la selección de texto es la de PDFKit, como en Vista Previa (0.13: la propia de la 0.12 falló en tablas y facturas), con los detectores de datos del Mac —teléfonos, correos— apartados por su interruptor y el registro diciendo si siguen; fallos de la app en `~/.tcee/fallos.log`; registro de la Mesa en `~/.tcee/mesa.log`, que se lee por el puente si algo falla; las marcas son anotaciones normales del PDF y se guardan en el mismo PDF, al final del fichero, como Acrobat, con `scripts/mesa_guardar.py` (PyMuPDF en `~/.tcee/mesa`), nunca con PDFKit; de prueba, ⌘S aún no escribe; §21; plan de Mesa, cuadernos y Biblioteca en `CONTEXTO.md`, cuyo documento del Plan se pone al día con cada versión: estado de las fases y registro de versiones). El visor de la Mesa
se sustituye por uno propio sobre PDFium (decisión 11 del Plan, 8/12/2026; fase F1 desde la 0.17; código en `app/mac/Visor/`, pruebas en
`app/mac/Pruebas/`, que el instalador compila y corre antes de instalar desde la 0.14; medidas del visor de Apple en
`~/.tcee/mesa.log`, líneas «medida», desde la 0.15; PDFium chromium/8193 enlazado desde la 0.16, con versión y sumas en
`app/mac/pdfium.conf`, la biblioteca en `~/.tcee/pdfium` y una línea «pdfium» en `mesa.log` al abrir cada PDF; en la nube,
las pruebas usan la misma versión con `scripts/visor/pdfium_nube.sh`; desde la 0.17, documentos que duran y letras en el
motor (desde la 0.18, también enlaces, índice y una búsqueda propia sin tildes, `app/mac/Visor/Busqueda.swift`), y las pruebas al instalar comparan además el motor con el corpus del Mac, `~/.tcee/corpus/motor.json`, solo para informar; desde la 0.19, F2: el visor de lectura propio, `app/mac/Visor/MesaLectura.swift`, se elige en Ajustes › Mesa y cumple las reglas de memoria R1–R8 de `VISOR.md` §9 según se van construyendo; desde la 0.19.2, cada página cae justa en los píxeles de la pantalla, invariante I12; en la 0.19.1 no llegó a actuar; desde la 0.19.3, se redibuja también durante el pellizco; la 0.20 solo mide en qué se va la memoria; desde la 0.21, una reserva de memoria por página; desde la 0.22, R3: las pestañas que no están a la vista se vacían, a los 5 s en las versiones de prueba y a los 120 s en F5; la 0.22.1 solo cuenta las imágenes vivas; desde la 0.22.2, al vaciar la pestaña que se miraba con la Mesa oculta, el lienzo se cambia por uno nuevo; desde la 0.23, R4: los avisos de memoria de macOS, que el menú Pruebas finge; desde la 0.23.1, cada pestaña guarda también su posición a lo ancho; desde la 0.24, la memoria de cada página se pide directamente al sistema y vuelve a él al soltarla; desde la 0.25, mide los atascos al desplazarse, en los dos visores; desde la 0.26, mientras llega cada página nítida se ve una versión pequeña, borrosa, en vez de en blanco; desde la 0.27, con mucho zoom, lo que se ve se dibuja nítido por trozos, `app/mac/Visor/Trozos.swift`, y las versiones pequeñas se piden con tres pantallas de antelación; desde la 0.28, miniaturas en el panel lateral, `app/mac/Visor/Miniaturas.swift`, y desde la 0.28.1, la de la página que se lee en medio del panel (desde la 0.28.2, la pulsada a medias se enseña entera); desde la 0.29, la búsqueda; desde la 0.30, una sola página nítida a la vez en el motor y las pequeñas seis pantallas por delante, y el instalador mide la memoria que el motor deja apartada; desde la 0.31, la app arranca con `MallocSpaceEfficient=1`, en `LSEnvironment` de Info.plist, para que malloc devuelva en el acto la memoria soltada; desde la 0.32, libros en disco, `app/mac/Visor/LibrosEnDisco.swift`: las versiones pequeñas y el texto de los tres últimos libros puestos en pantalla, en `~/.tcee/visor/libros`, preparados en los ratos libres del motor; las letras más negras de la 0.32 se quitaron en la 0.33, que además mide, de prueba, las vueltas largas del hilo principal y la memoria que retiene la vista, `VigiaVueltas` en `app/mac/Visor/Medidas.swift`; desde la 0.34, las páginas que hay que encoger durante un zoom se pintan con el suavizado bajo, `LienzoLectura.suavizado`; desde la 0.35, el cupo cuenta las imágenes que retiene la vista y las páginas encogidas se dibujan solo por el trozo que se pinta, `LienzoLectura.recorte`; desde la 0.36, sin esa regla del cupo y con la prueba fija del visor, `app/mac/Visor/PruebaFija.swift`, que la app hace en una ventana suya, sin quedarse con el teclado, tras cada instalación hasta el 20/12/2026 y desde entonces solo cuando se pide (Pruebas › Prueba fija del visor, o tras instalar si Claude deja `~/.tcee/visor/prueba-fija-tras-instalar`) (desde la 0.36.1, en la pantalla más nítida y tras calentar; desde la 0.36.2, bien colocada con dos pantallas, y cada página se pinta con la imagen que mejor le cabe, `mejorQueCabe`; desde la 0.37, mide los dos lienzos), con resultados en `~/.tcee/visor/pruebas` que compara `scripts/visor/prueba_fija.py`; es el punto de partida del lienzo por capas, decidido el 11/12/2026, `VISOR.md` §1; desde la 0.37, el lienzo por capas, `app/mac/Visor/LienzoCapas.swift`, con páginas enteras, se elige en Ajustes › Mesa › Lienzo; desde la 0.38, también con los trozos del zoom alto y lo hallado, y la prueba fija mide los fotogramas que llegan tarde; desde la 0.39, el lienzo por capas es el de siempre y el de antes queda de reserva hasta F5; desde la 0.40, F3: se selecciona texto arrastrando, `app/mac/Visor/Seleccion.swift`, con su copia en Python, `scripts/visor/seleccion_regla.py`, pintado partido en los huecos grandes y aún sin copiar; desde la 0.41, la regla de columnas: en las tablas, solo las columnas por las que pasa el arrastre; desde la 0.42, al llegar al borde arrastrando, lo que se ve se desplaza cada vez más deprisa, `app/mac/Visor/AlBorde.swift`, y la prueba fija hace una sola corrida, con el lienzo por capas, y apunta el bajo consumo y el calor del Mac; desde la 0.43, las imágenes de página y de los trozos con las filas alineadas como pide la memoria de la tarjeta gráfica y en sRGB, `MotorPDFium.filaAlineada` y `espacioColor`, para que Core Animation no las copie al enseñarlas, que no bastó; desde la 0.43.1, el desplazamiento al borde empieza despacio de verdad, `AlBorde.paso`, con los milisegundos de `Medidas.ahora()` bien contados; desde la 0.43.2, con el lienzo por capas, las páginas nítidas y los trozos se dibujan en IOSurface, `MapaMotor` y `Superficies` en Motor.swift, y la capa enseña la superficie tal cual, `VistaPagina.contenido`: de unos 300 atascos a 0; la huella del Mac no cuenta entera esa memoria, así que la del visor se compara con «en uso»; desde la 0.44, ⌘C copia lo seleccionado con la regla de `app/mac/Visor/Copiar.swift`: renglones de un párrafo juntos, palabra partida sin guion, tablas y fórmulas tal cual, con su copia en Python, `seleccion_regla.copiar`; desde la 0.45, de una página a otra, fuera cabeceras, pies y números de página, `app/mac/Visor/Repetidos.swift`, y el párrafo que sigue, junto; desde la 0.45.1, también en los escaneados: sin espacios ni signos al comparar, lo parecido con el mismo tamaño de letra y algo de margen de altura; desde la 0.45.2, las notas al pie al final de lo copiado, `app/mac/Visor/Notas.swift`; desde la 0.46, doble clic, la palabra, triple clic, el párrafo, y ⇧+clic, `app/mac/Visor/Clics.swift`; desde la 0.47, los enlaces: un clic en los internos, ⌘+clic en las webs, volver y adelante con órdenes de atajo modificable, el botón «Volver a la página N» y la vista previa del destino, `app/mac/Visor/Enlaces.swift` y `EnlacesVista.swift`): `main/VISOR.md` es su memoria técnica
para agentes, no una guía para el usuario (estado, decisiones, mapa de ficheros, invariantes, contrato del puente, pruebas,
PDFium, trampas del entorno y registro; se actualiza en el mismo commit que el código); lo reutilizado de otros, en
`main/TERCEROS.md`; corpus privado de PDF del usuario en `~/.tcee/corpus` (fuera de git). Se instala con la tarea *Instalar o actualizar la app TCEE*
(`scripts/instalar_app.sh`), necesaria solo cuando cambia `app/mac/`; su registro (`app/.instalacion.log`) se lee por el puente si algo falla.
Antes de usar algo moderno de JavaScript o CSS, mirar la lista de compatibilidad con Safari (`main/APP.md` §5).
Arquitectura, rutas, diseño, pruebas (`app/pruebas/ver.js`; git de prueba con `preparar_git.js` y `ver_github.js`) y siguientes pasos: `main/APP.md`.

## Relaciones entre temas
`main/analisis/desarrollos.json` indica, para cada tema, qué modelos se DESARROLLAN matemáticamente y en qué epígrafes
(`por_tema`) y en qué temas se desarrolla cada familia de modelos (`por_familia`).
Úsalo cuando el usuario pregunte por relaciones, duplicidades o cómo homogeneizar la presentación de un modelo.
El Excel equivalente con más detalle está en `main/analisis/Desarrollos_modelos_TCEE.xlsx`.
`main/analisis/armonizacion.json`: informes de armonización de los modelos compartidos (enfoque, divergencias, posibles errores
verificados, propuesta y resumen por tema), con la huella de cada desarrollo para detectar cambios. Los muestra la pestaña Relaciones
(`desarrollos.js`, `relacionesPanel.js`, `media/relaciones.js`, KaTeX en `media/katex/`). Método, encargos y cómo actualizarlos
(`scripts/armonizacion.js estado | preparar | unir`): `main/RELACIONES.md`. Los errores seguros se corrigen en los temas sin consultar; los dudosos se marcan `[Probable]` (`GUIA_TEMAS.md` §8.2).

## Estilo de interacción (preferencias del usuario)
1. No abrir nunca dando la razón; la primera frase cuestiona una asunción, señala un riesgo u omisión, o hace una pregunta que revele una falla.
2. Ante un desacuerdo: "No estoy de acuerdo porque [RAZÓN]. El riesgo de tu enfoque es [CONSECUENCIA ESPECÍFICA]."
3. La verdad incómoda va primero.
4. Etiquetar las afirmaciones propias como [Seguro], [Probable] o [Suposición] (en la conversación; dentro de un `.tex`, solo `[Probable]`, con el formato de `GUIA_TEMAS.md` §8.2: `\textcolor{orange}{\textsuperscript{[Probable]}}`).
5. Prohibido: "Buena pregunta", "Tienes toda la razón", "Eso tiene mucho sentido", "Por supuesto", "Definitivamente".
6. Sin introducciones innecesarias.
7. Mantener la postura salvo que el usuario aporte información genuinamente nueva.

El usuario no tiene formación informática: explicar los pasos técnicos en lenguaje llano y no dar por sabido el uso de la terminal.
