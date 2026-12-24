# Contexto del proyecto (para seguir trabajando en Claude Code)

Resumen de lo construido hasta el 4 de octubre de 2026 y de lo que queda pendiente.
Claude Code lee `CLAUDE.md` en cada sesión. Este documento completa ese fichero con la historia y las decisiones tomadas.

## Cómo trabajar desde Claude Code (en el Mac)

- Abre VS Code con el espacio de trabajo `TCEE` y abre Claude Code en esa ventana.
  El fichero `TCEE/CLAUDE.md` remite a `main/CLAUDE.md`, que contiene las convenciones, el estilo de respuesta y las piezas del panel.
- En local, Claude Code edita directamente los ficheros del Mac. No hace falta abrir PR: basta con **Sincronizar** al terminar.
  Antes de tocar varios temas a la vez, debe enseñar qué va a cambiar y esperar el visto bueno (regla de `CLAUDE.md`).
- **Panel TCEE**: después de cambiar algo en `main/extension/`:
  1. Volver a empaquetar con `npx @vscode/vsce package --skip-license --allow-missing-repository -o tcee-panel.vsix`, dentro de `main/extension/`.
     Hace falta Node.js en el Mac: si `node -v` no responde, instalarlo desde nodejs.org (paquete para macOS).
  2. Ejecutar la tarea **Instalar o actualizar el panel TCEE**.
  3. **Desarrollador: Recargar ventana**.

  Las pruebas se hacen con scripts de Node que cargan los módulos puros: `parser.js`, `progreso.js`, `inferencia.js`, `afinidad.js`, `calendario.js`, `desarrollos.js`.

## Repositorios (organización OposicionTCEE)

| Repositorio | Visibilidad | Contenido |
|---|---|---|
| `main` | público | Entorno: scripts, panel, análisis, documentación |
| `temario` | **privado** (desde el 11/10/2026) | Los temas (`Ejercicio-X/Parte-Y/X.Y.N/main.tex` + `Img/`) |
| `test` | público | Banco de preguntas del test (`preguntas.json`, `img/`) |
| `progreso` | **privado** | Tiempos y temas hechos (`equipos/`), calendarios (`calendarios/`), cantes (`cantes/`) y respuestas del test (`test/`) |

Nada de `progreso` se copia nunca a `main` ni a `temario`.

## Qué hay construido

- **Entorno** (`GUIA_INSTALACION.md`):
  - VS Code, MacTeX, compilación sin conexión (`scripts/compilar.sh`), con el PDF en la carpeta del tema y en iCloud;
  - sincronización de los tres repositorios (`scripts/sincronizar_todo.sh`);
  - historial y cómo deshacer cambios (`HISTORIAL.md`).
- **Panel TCEE** (extensión propia, barra lateral derecha):
  - **Acciones**: Compilar, Sincronizar, Nueva nota, Panel Oposición (se abre en una ventana aparte) y Rehacer informes (estado de `armonizacion.json` y encargo copiado para Claude Code). En la cabecera, *Tiempo restante (%)* y el botón ✓ *Hecho*.
  - **Revisar** (v0.54, `REVISAR.md`): el tema y su PDF lado a lado en una ventana aparte, sincronizados; PDF fijo hasta *Actualizar*.
  - **Ajustes** (v0.53, `AJUSTES.md`): qué acciones se ven, Índice, botón Atajos, dónde se abre Claude Code y los ajustes de notas, preámbulo y fusión; la versión del panel en el título.
  - **Índice** del tema con todos los niveles, *paragraph* incluidos, y ○ en los epígrafes vacíos.
  - **Nueva nota**: deduce el tema de destino y escribe la nota en `\modificaciones`.
  - **Tiempo restante y progreso**: reglas en `PROGRESO.md`.
- **Panel Oposición** (pestaña):
  - **Calendario de vueltas** (reglas y razonamiento en `CALENDARIO.md`):
    - generación temática, correlativa o aleatoria, eligiendo por qué tema empezar;
    - reparto de los temas entre los días de estudio;
    - librar días y mover el cante;
    - recolocar un tema, traer un tema, ampliar o reorganizar el calendario;
    - eliminar calendarios.
  - **Temas**: una carta por tema dentro de su bloque temático; se elige ejercicio (3º/4º) y partes (A, B o ambas). En el 4º, sin bloques aún, se agrupa por parte.
  - **Relaciones** (reglas en `RELACIONES.md`): mapa de temas unidos por modelos (resalta el tema abierto y sus asociados) y panel con
    los modelos que comparte el tema abierto, fichas resumidas de los otros temas para comparar (ecuaciones con KaTeX) y,
    sin tema abierto, la lista de modelos que conviene armonizar.
  - **Cante** (reglas en `CANTE.md`): cronómetro y grabación con un botón; al terminar se transcribe en el Mac (whisper.cpp)
    y, al pulsar *Transcribir* (no se hace sola, por la batería), la transcripción queda en `progreso/cantes/`. Historial con duración, palabras por minuto y texto por minutos.
  - **Test** (reglas en `TEST.md`): practicar el primer ejercicio por tema o bloque, simulacro, repaso de falladas o aleatorio;
    banco en el repositorio `test`, respuestas en `progreso/test/`. Pendiente: 3.A.33 y 3.B.40, 14 imágenes y 7 preguntas mal convertidas.
  - El **plan semanal** se eliminó en la v0.11 a petición del usuario (el calendario lo sustituye).
- **Análisis**: `analisis/Modelos_temario_TCEE.xlsx`, `analisis/Desarrollos_modelos_TCEE.xlsx`, `analisis/desarrollos.json`
  y `analisis/armonizacion.json` (34 informes de armonización escritos por Claude; se actualizan con `scripts/armonizacion.js`).
- **Bloques del temario** (`config/bloques.json`): 14 bloques del 3er ejercicio en tres grupos (Microeconomía, Macroeconomía, Mixto), tomados de la app
  «Oposición TCEE» con tres ajustes aprobados por el usuario (3.B.32, 3.A.32 y 3.B.29; ver `ajustes` en el fichero). Ya los usa la pestaña Temas; pendiente: un widget nuevo.
  Aviso al usuario sin resolver: el título de 3.B.34 dice «La OMC (I)» y debería ser «(II)».
- **Programa del 3er ejercicio**: `config/programa_3.json`. Cada tema tiene título, resumen, etiqueta breve y ámbitos.
- **App TCEE** (en construcción desde el 6/12/2026; `APP.md`): envoltura nativa de macOS en Swift y pantallas web en `app/ui/`.
  Versión 0.1: esqueleto con las secciones y la pantalla Temas con datos reales (estante de lomos por bloque, lista, filtros, búsqueda
  y ficha), solo de lectura. Se instala con la tarea *Instalar o actualizar la app TCEE*. Versión 0.2 (6/12/2026): el **editor**, para
  ver cómo sería escribir (no guarda): tema en bloques exactos del fichero, edición del LaTeX de un bloque en su sitio, notas al pie en
  el margen, notas de color con su significado, fórmulas con KaTeX y PDF al lado. Versión 0.3 (6/12/2026), tras probarla el usuario:
  dos modos, *Limpio* y *LaTeX* (el fichero entero editable de corrido, como en VS Code, sobre CodeMirror, con las notas al pie en su
  número y su texto editable en el margen); fuera *Con marcas*; varios temas en pestañas, con la barra de cada tema en segundo nivel.
  Versión 0.4 (6/12/2026): en *LaTeX*, fórmulas (KaTeX) e imágenes dibujadas como en *Limpio*, con su LaTeX a la vista al poner el
  cursor; el índice con su propia barra (`APP.md` §8). El usuario creía que así *Revisar* sobraría: no, porque KaTeX no es LaTeX ni
  enseña páginas, cabecera, tamaño real de las figuras o errores; *Revisar* pasará al panel *PDF* del editor.
  Versión 0.5 (6/12/2026): en *LaTeX*, órdenes de estructura en carmesí y negrita con una línea de aire (el usuario pidió rojo; se usó
  carmesí porque el rojo es *Tus notas*, y él eligió carmesí y negrita), títulos en negrita (cursiva en `\paragraph`), `\textbf` y
  `\textit` dibujados, pliegues (apartados, entornos, `\puntosclave`, `\modificaciones`); en la barra de pestañas, buscador de temas
  (⌘P) y nota nueva (⌘⇧N); en Temas, pulsar otra vez el tema de la ficha la cierra.
  **Calendario** (6/12/2026, segunda pantalla, elegida por el usuario): solo para verlo, con la lógica y los datos del panel
  (`APP.md` §11); crear y ajustar calendarios sigue en VS Code hasta que la app guarde.
  **Versión 0.2.0 de la envoltura** (6/12/2026, a petición del usuario; hay que reinstalar): menú de secciones plegable (tres rayas,
  ⌃⌘S) con *Editor* como sección y carrusel de ⌃Tab que cambia al soltar ⌃ (`APP.md` §6); en el editor (v0.6), la nota y el buscador
  a la derecha y la nota por pasos como en VS Code (texto → tema en el buscador → ¿viene del abierto?); en el Calendario, solo
  códigos en los días y el **enlace con iCloud** en los dos sentidos (el usuario eligió «las dos cosas»: el plan, desde hoy, en un
  calendario «TCEE» de iCloud y sus citas en la app; EventKit en la envoltura, `APP.md` §13); y la pantalla **Cante** (el usuario
  eligió «ver y escuchar»: historial, transcripción y audio con la palabra que suena; grabar y transcribir siguen en VS Code; §12).
  **Versión 0.3.0 de la envoltura** (7/12/2026; el usuario dio la 0.2 por buena y pidió cuatro cosas; hay que reinstalar): en el
  enlace con iCloud, *Ajustes* para elegir los calendarios del Mac cuyas citas se ven, ver o no las citas y publicar o no el plan
  (`APP.md` §11); orden nueva para el menú lateral: ⌥S lo oculta y deja solo su botón (también en el menú *Visualización*; el
  usuario aclaró el 7/12 que «comprimir el menú de pestañas» era eso y pidió ⌥S; sustituye a ⌃⌘S y se quitó una versión de solo
  iconos hecha antes de la aclaración); en Cante, el resto del
  gadget del panel **de prueba**, sin guardar (nuevo cante con grabación de muestra y audios adjuntos por el panel de abrir de
  macOS, marcas, selección del texto, voces, corrección de palabras, Guardar, Editar, Eliminar; §12). La cuarta, la pantalla
  **Idiomas** (v0.1, `APP.md` §14): la academia del panel con su misma lógica y datos (inicio, fichas, práctica con la corrección
  del panel, clases con audio y transcripción, biblioteca con comprensión lectora y auditiva), todo de prueba y en la lengua del
  perfil; escrito, oral, examen, verbos, diccionario, libreta y ajustes siguen en VS Code.
  **Idiomas v0.2** (7/12/2026; el usuario dio la v0.1 por buena: «implementemos más de Idiomas, vamos con la siguiente parte»; no
  hay que reinstalar, basta ⌘R): subrayados y notas en las fichas, Mi diccionario con el cajón del diccionario bilingüe y la barra
  al seleccionar, Libreta, Ajustes, Practica los verbos, Expresión escrita (tareas y valoración con la rúbrica), Expresión oral
  (tribunal con la voz del Mac, exponer y leer, con sus tiempos) y el Examen por pasos con su informe; todo de prueba. Sin grabar
  ni corregir solo (la app no tiene micrófono ni LanguageTool ni el modelo local). El diccionario y los verbos usan
  `idiomasPanel.js` tal cual, con un `fs` de solo lectura en memoria (`APP.md` §14).
  **App 0.4: GitHub, Ajustes e historial** (7/12/2026; el usuario lo pidió así: «una pestaña global de ajustes» con ⚙ arriba a la
  derecha que reúna los ajustes sueltos y se abra en la sección a la vista; «el icono GitHub con nuestro usuario y un icono verde si
  estamos conectados, y rojo si no»; y, junto a «LaTeX», un botón que despliegue el historial del tema, «porque ahora mismo en VS Code
  es un caos»). Envoltura 0.4.0 (hay que reinstalar): git del Mac en la clase `GitMac`. Ventana de Ajustes (General con GitHub, Editor,
  Calendario con el enlace de iCloud, Cante e Idiomas con su formulario); punto de GitHub abajo del menú, en tres colores, con
  *Sincronizar*; historial por días y sesiones con lo que cambió dentro del tema (palabras, trozos nuevos y quitados, de quién en las
  sesiones de los dos). `APP.md` §15-17.
  **App 0.5** (7/12/2026, tras probar la 0.4: «todo parece funcionar bien», con correcciones): el historial sigue el modo del editor
  (en LaTeX, el LaTeX con lo cambiado; antes se abría pintado aunque el editor estuviera en LaTeX) y solo tiene *Cambios* y *Entero*;
  Cante con *Nuevo* encima de la lista y sin desplazarse al elegir un cante; Calendario con un solo icono de iCloud que dice el estado
  y actualiza al pulsarlo, actualización automática una o dos veces al día y *Ver calendarios* con su lista desplegable (sin el
  segundo interruptor ni *Actualizar ahora*); Ajustes de Idiomas en castellano; General solo con *Cuentas vinculadas* y *Acerca de*,
  y el informe de *Sincronizar* en un aviso junto al punto. Envoltura 0.5.0: la cuenta de GitHub se vincula desde la app (clase
  `CuentaGitHub`, *device flow* de GitHub, sesión en el llavero, git la usa solo en lo que lanza la app). `APP.md` §11, 12, 15-17.
  **Ayudas de escritura en el editor de la app** (7/12/2026): las de VS Code (`ESCRITURA.md`) en el modo LaTeX y en los bloques de
  «Limpio», con el `escritura.js` del panel cargado tal cual y la hoja de atajos (⌘⌥K). `APP.md` §8.
  **Pantalla Test en la app** (7/12/2026, de prueba): las reglas de `TEST.md` (cuatro tipos de prueba, corrección, progreso por
  bloque, últimas pruebas, prueba con teclado y reloj, resultado y revisión); no guarda lo respondido. `APP.md` §18. Pendiente, a
  petición del usuario y para más adelante: una pestaña de atajos en Ajustes para cambiarlos (`APP.md` §10).
  **Calendario de la app: los cambios del panel, de prueba** (7/12/2026): crear un calendario con vista previa, librar, estudiar el
  día libre, mover el cante, ordenar, mover y traer temas, ampliar y reorganizar, con `calendario.js` y `afinidad.js` tal cual,
  sobre una copia en memoria (el fichero no cambia; iCloud no publica lo de prueba). `APP.md` §11.
  **Cante de la app: forma de onda y trabajos en marcha** (7/12/2026): la onda, de verdad, la calcula la envoltura 0.6 con
  AVFoundation (op `onda` del puente; la página reserva su sitio para no moverse); transcribir e identificar voces, de prueba
  (`app/ui/js/trabajos.js`: reglas del panel, avance simulado en el menú lateral y aviso al terminar; no cambian nada). `APP.md` §12.
  **Idiomas de la app: grabar, transcribir y corregir, como vista previa** (7/12/2026; el usuario: «todo funciona perfectamente hasta
  ahora», y pidió lo que faltaba de Idiomas): crear y eliminar perfiles (Ajustes › Idiomas) y clases; grabar en las clases, el oral y
  el examen (reloj y nivel simulados: no se graba nada); subir audios (se escuchan) y ficheros; transcribir e identificar voces como
  trabajos de `trabajos.js` (no cambian nada); *Corregir* en el escrito, el resumen de la biblioteca y el informe del examen, con sus
  pasos (LanguageTool y el modelo local no se llaman) y los controles objetivos de verdad (fuera de tema → nota 0). Todo en memoria;
  basta ⌘R. De paso, la ventana de Ajustes ya no se cierra cuando la sección de detrás cambia su dirección sin cambiar de sección.
  `APP.md` §14 y §16.
  **Atajos de teclado en la app** (7/12/2026; diseño del usuario; `APP.md` §19): en Ajustes › General, debajo de Cuentas vinculadas,
  una fila con cuántos hay y *Ver y editar…*, que abre una ventana encima de Ajustes con un buscador de acciones y, debajo, solo los
  atajos establecidos. Atajo, para el usuario: lo que hace algo con finalidad propia en el entorno (cambiar de pestaña, comprimir
  el menú, resaltar, notas de color); Esc, A–D del Test, ⌘B o ⌘I no lo son. Las acciones no se apuntan a mano: las de los botones
  salen solas del código de las pantallas, y las que no tienen botón se declaran junto a su código (`Comandos.definir`, el «código
  tipo», como en VS Code). Los cambios, de prueba (se pierden al recargar). Los del menú de la envoltura (⌘, ⌥S ⌘R), editables con la
  0.7 (hay que reinstalar). Se descartó listar los atajos en General (el usuario: «no se ve ninguno») y buscar en los comentarios del
  código (solo 18 de 180 acciones tienen uno que sirva).

## Decisiones tomadas con el usuario (no reabrir sin motivo nuevo)

- **Forma de trabajar con los agentes** (7/12/2026, tras analizar 25 conversaciones y la memoria de los agentes; documentos
  «Tu forma de trabajar con los agentes» en claude.ai): un agente por tema; tras el visto bueno al plan, las tandas las lanza una a una
  el subagente de flujo (el distribuidor), cada una con el contexto limpio, nunca encadenadas por el propio agente («derivaría en
  alucinaciones o compresiones»); el relevo se guarda al final de cada una y se para al acabar con un resumen de una página (sin fichas
  de desarrollos o relaciones, sin Introducción ni Conclusión, que el usuario retira). Cuerpo de 18 a 22 páginas, sin enumeraciones y
  didáctico; los anexos desarrollan a fondo todo el cuerpo (son el manual) y las notas al pie solo aclaran. `\eqblock` en el cuerpo, con
  la forma y el pie de §4. Errores seguros, corregidos sin consultar; dudosos, `[Probable]`, única etiqueta en los temas. Nunca compilar
  con notas magenta; solo cuando lo pida. Comprobación completa contra git al cerrar el ciclo, no en cada tanda. Reglas de forma y
  proceso, generales y en el repositorio (no solo en la memoria). Ningún comentario humano es autoridad. El azul desaparece: las 23 notas
  azules pasaron a rojo. Sin pasada de síntesis ni esquemas de resumen (ya no los hace; sus reglas siguen en el historial de
  `GUIA_TEMAS.md`, en la versión anterior a «Guía: revisión del usuario del 7/12»).
  Prioridad del usuario: «seguridad y confianza al trabajar con agentes, no echarme trabajo encima porque sí»; informes escuetos. Reglas
  en `GUIA_TEMAS.md` §2.5, §4, §6, §7 y §8 (revisada por el usuario el mismo día en el documento «Guía para el desarrollo de temas»).
  Y, el mismo día, al ver la interfaz: la alineación del principio es conversación, nunca un botón («eso no me ahorra tiempo, traslada
  el problema a futuro; lo que me ahorra tiempo es que, aprobado el plan, el organizador lo lance de forma autónoma»), en todos los
  encargos; hablar con el agente en cualquier momento; *Volver* siempre a mano, conservando toda la memoria; modelo y potencia
  configurables («imprescindible para trabajar»). El relevo pasa a ser la memoria entre tandas (§8.4: lo que no está en él, la tanda
  siguiente no lo sabe).

- **«Hecho»** significa listo para pasar a estudiar sobre esquema, no memorizado.
- El **tiempo restante** se muestra como un único número y un porcentaje, sin desglosar los indicadores.
  Introducción, Conclusión y Preguntas Test no cuentan.
- El **calendario** se genera con código y reglas fijas (ámbitos y pesos aprendidos del calendario de la preparadora), no con un agente.
  - El 3er y el 4º ejercicio no se mezclan nunca.
  - La semana termina el día de cante. Hay un día libre semanal, el sábado.
  - Los temas de una semana pasada se dan por **trabajados**: no se marca nada.
- El **cante con la preparadora** (un tema por semana) será una **acción aparte**, aún por definir.
- **Extensión de los temas** (13/10/2026; **sustituida el 7/12/2026** por el objetivo de 18 a 22 páginas, sin pasada de síntesis:
  `GUIA_TEMAS.md` §2.5), tras medir las 681 versiones del historial: el **cuerpo** (del primer bloque tras la Introducción
  hasta la Conclusión) ronda como orientación **25–35 páginas**; no es un límite y manda la profundidad (`GUIA_TEMAS.md` §2.5). Los temas
  del 3er ejercicio sin trabajar con Claude tienen una mediana de 22; los trabajados crecieron sobre todo por contenido nuevo, pedido en
  notas abiertas y sin presupuesto. Respuesta acordada: tamaño en el plan, páginas del cuerpo al compilar y en el panel, fusionar lo
  repetido («nunca se pierde información», §8.4) y pasada de síntesis cuando el usuario da el tema por acabado (§8.6).
  Descartado por el usuario: topes a Implicaciones/Limitaciones, que las figuras sustituyan prosa, reglas de «ir al grano y remitir» y
  de «preguntar solo por contenido / antes de añadir algo nuevo».
- **Autoría de los cambios** (14/10/2026): registrada en git, sin recuadro en el PDF (sería repetir lo que ya está en git). Hook de Claude
  Code (`scripts/autoria.sh`, `AUTORIA.md`): antes de cada acción de Claude se guarda lo pendiente a nombre del usuario y después lo de
  Claude a nombre de Claude. Punto de partida (tras el commit 87ead33 de `temario`, 14/10/2026 14:07, cuando llegó el programa al Mac): empiezan como Claude 3.A.30, 3.A.31, 3.B.15, 3.B.17, 3.B.33, 3.B.34, 3.B.35 y
  4.B.12, 4.B.15–4.B.25; el resto, como el usuario.
- **Autoría automática** (6/12/2026, panel v0.58; `AUTORIA.md`): con varias sesiones de Claude a la vez sobre el mismo temario, el sistema
  anterior ponía a nombre del usuario cambios de Claude (el 27/11, `471cc4f53`: 100 líneas quitadas del 3.A.39 con una orden; `0d0439f1f`: la
  subsección de KEYNES del 3.A.38; un agente lo contaba como «decimoctava reincidencia») y podía llevarse cambios del usuario a nombre de
  Claude. Causa: el gancho «antes» guardaba como del usuario todo lo pendiente, y los guardados compartían el índice de git sin turnos
  (`index.lock`), con fallos silenciosos. No era cosa de reglas para los agentes. Ahora: firmas (gancho y panel), fotos de cada herramienta de
  Claude, presunción para lo no firmado, turnos y guardados con la versión exacta; bloqueo de `git commit` a mano en el temario. Decisión del
  usuario: todo automático, sin órdenes que el agente tenga que recordar; se enciende al instalar el panel 0.58 y se apaga en Ajustes. Lo ya
  guardado mal no se corrige (no se reescribe la historia).
- **Anexos con estructura** (18/10/2026): un `\anexo` hace de `\section` (título del mismo tamaño; dentro, los tres niveles inferiores),
  páginas I-1, I-2…, índice propio justo debajo de la introducción del anexo y solo si hay apartados; en el índice inicial, solo el
  nombre. Solo a futuro: los anexos ya escritos con títulos en negrita no se convierten ahora. El código va en el bloque «Anexos» del
  preámbulo, antes de «Lista de figuras (personal)», para saber dónde está cada parte (`GUIA_TEMAS.md` §6).
- **Fusión al guardar** (#80, corregida en la v0.49 el 18/10/2026): el autoguardado sigue a 1,5 s (el usuario propuso 10 s y se mantuvo en
  1,5 s: con más tiempo sin guardar hay más texto pendiente cuando Claude escribe). Dos cambios en líneas distintas pegadas se combinan sin
  conflicto (`EDICION_SIMULTANEA.md`).
- **App propia** (6/12/2026, `APP.md`): el entorno se migrará a una app propia para tener más sencillez visual que VS Code, operaciones
  nativas hechas con código (no reglas de conducta para los agentes), menos CPU y memoria y, más adelante, aprendizaje sobre el historial,
  consultas automáticas y entornos agénticos a medida. Escribir los temas en la app es imprescindible; el iPad puede esperar. Sin gastar más
  que la suscripción Pro de Claude. El usuario sigue en VS Code hasta que la app funcione. Pantallas web en `app/ui/`, válidas para
  cualquier base. Orden: primero lo visual, sin prestaciones reales, para ir viendo qué hace falta; el usuario descartó, por ahora,
  convertir antes las reglas en código en VS Code. Base: Swift, por ahora (el usuario lo decidió el 6/12/2026 tras ver la comparación
  con Electron, que había marcado antes de conocer la opción Swift; Electron queda como alternativa).
- **GitHub en la app** (7/12/2026, `APP.md` §15): *Ver y sincronizar*: el botón ejecuta el mismo script que la tarea de VS Code
  (es lo primero que la app escribe en la carpeta TCEE, y solo cuando se pulsa). **Tres colores**, no dos: verde (todo subido y bajado),
  ámbar (cambios por subir o por bajar), rojo (GitHub no responde o no reconoce la sesión); se descartó «conectado / no conectado»
  porque se vería verde con días de cambios sin subir. Icono neutro de rama, no el logotipo de GitHub. Historial agrupado por sesiones
  (menos de 45 minutos entre guardados), no guardado a guardado como la Línea de tiempo de VS Code.
- **Traslado gráfico: qué sí y qué no** (7/12/2026, `APP.md` §10): sí, los atajos de escritura, lo que falta de Calendario, Cante
  e Idiomas, y Test. No por ahora: *Revisar* y compilar (el usuario: «el agente de Claude se centra mucho en si compila o no, y eso
  solo es importante al final»), ni las acciones del panel, que hay que repensar con la interfaz nueva. Los ajustes de la forma de
  trabajar con agentes irán en Ajustes › General, pero se diseñarán al repensar de cero ese entorno: no tocarlos antes.
- **Inicio de sesión de GitHub nativo** (7/12/2026, `APP.md` §15): el usuario no quiere depender de la sesión de VS Code («no debería
  ser así en producción»). Se eligió el *device flow* de OAuth (código que se pega en github.com, como `gh auth login`) con una *OAuth
  App* propia de la organización, sin secreto en la app; la sesión, en el llavero; git la usa por variables de entorno solo en los
  procesos de la app (no se toca la configuración de git del Mac). Mientras no se vincule, la app usa lo que tenga el Mac.
- **Cabecera y preámbulo plegado** (19/10/2026): en las páginas numeradas (de la Introducción a la Conclusión), el título completo del
  `\title` sin «Tema X.Y.N --», en letra pequeña y una talla menos si no cabe en dos líneas (el usuario prefirió el título entero a la
  propuesta de código + título corto + bloque actual). El preámbulo se pliega al abrir el tema (panel 0.50).
- **Mesa, cuadernos y Biblioteca** (8/12/2026, comentarios del usuario en el documento del plan; detalle en Pendiente): la Biblioteca
  es versátil, no de la oposición («si lo queremos vincular, lo haremos de forma paralela, no nativa»), salvo los temas de CECO y del
  Repositorio, que se enlazan por su ruta; «solo lo más nativo, la interfaz, vive en git»: los datos del usuario (cuadernos,
  catálogo), en iCloud; las marcas, en el propio PDF (8/12/2026, cambia la decisión 2 del plan, que las ponía aparte: «TODO se guarda
  sobre el mismo PDF… No quiero mantener originales/trabajados, no tendría sentido. Se hace siempre sobre lo mismo, como Adobe»;
  nada de *Exportar PDF anotado*), guardadas como Acrobat, añadiendo al final del fichero, con PyMuPDF («Sí, exacto. Lo quiero como
  Acrobat»), nunca con PDFKit, que reescribe el fichero entero; OCR «el mejor y más versátil, para poder trabajar en otras plataformas» (fuera Apple Vision) y en el mismo
  fichero, «como hace Acrobat»; Libreta y cuaderno «deberían ser lo mismo», en páginas A4 que se reorganizan «como si fuese un Canva o
  whiteboard»; nada de barras fijas: paletas pequeñas, móviles y plegables; la pantalla partida, con el lápiz en los dos paneles, sirve
  también para idiomas; ⌘P busca en el contenido de la pestaña abierta, en toda la interfaz; «reducir es ganar en sencillez y orden».
- **Visor de la Mesa** (8/12/2026, decisiones 9 a 11 del Plan): la selección de texto ha de ser como en Acrobat o Vista Previa y
  sin los detectores de datos de Apple, que su interruptor no apaga (probado en la 0.13); el motor que elige las letras es PDFium
  (decisión 10: en sus PDF selecciona como MuPDF y mejor en los márgenes, sin «�» y con licencia libre); el visor lo montamos
  nosotros sobre PDFium (decisión 11, «Vamos con ello»), por fases con puertas, un cambio por versión, el mismo contrato del puente
  y un interruptor Apple/PDFium en Ajustes hasta el final; si en la puerta 2 no iguala la fluidez de Apple, lo hecho se monta sobre
  el visor de Apple (vía intermedia). pdf.js, descartado («lo descartamos ya»); bibliotecas de pago, fuera. Cómo está hecho:
  `VISOR.md`; lo reutilizado de otros: `TERCEROS.md`.
  `VISOR.md` es memoria técnica para agentes, no una guía para el usuario («Debe servir de documento para ti, no una guía
  para mí», 8/12/2026): lo que él prueba o aprueba va al Plan y a `APP.md` §21.

## Pendiente

- **TinyTeX roto en el Mac** (detectado el 8/12/2026 al diagnosticar el cuelgue de compilación del 3.B.39; el usuario pide dejarlo
  para el final y que se le explique entero cuando se aborde). Diagnóstico ya hecho, no hace falta repetirlo:
  - Hay **dos distribuciones de LaTeX** instaladas: **MacTeX** en `/Library/TeX/texbin` (pdfTeX 3.141592653-2.6-1.40.29, TeX Live 2026,
    instalada el 2/10/2026; sana) y **TinyTeX** en `~/Library/TinyTeX` (pdfTeX 1.40.28, TeX Live 2025).
  - `/usr/local/bin` contiene **78 enlaces simbólicos a TinyTeX** creados el 29/4/2025 (`pdflatex`, `latexmk`, `pdftex`…) y
    `/Library/TeX/texbin` **no está en el PATH**: por eso un `pdflatex` escrito a secas en la terminal es el de TinyTeX, no el de MacTeX.
  - TinyTeX está en estado inconsistente: sus **binarios** se actualizaron el 19/11/2025, pero su **formato** `pdflatex.fmt` sigue siendo
    del 29/4/2025 (solo se regeneró `pdftex.fmt`). De ahí el error `---! …/pdflatex.fmt made by different executable version, strings are
    different` y `(Fatal format file error; I'm stymied)`: aborta antes de leer el `.tex`.
  - **No afecta a nada del proyecto**: `scripts/compilar.sh` antepone `/Library/TeX/texbin` al PATH a propósito (TinyTeX no trae todos los
    paquetes) y `herramientas/medir_paginas_texto.py` llama a MacTeX por ruta absoluta; `extension/synctex.js` solo lo nombra en un
    comentario. Solo falla un `pdflatex` o `latexmk` escrito a mano, o un script nuevo que no fije el PATH.
  - Opciones: (a) regenerar los formatos de TinyTeX (`~/Library/TinyTeX/bin/universal-darwin/fmtutil-sys --all`); (b) quitar los enlaces de
    TinyTeX de `/usr/local/bin` y añadir `/Library/TeX/texbin` al PATH, dejando solo MacTeX; (c) desinstalar TinyTeX. Recomendadas, (b) o (c):
    el proyecto ya usa MacTeX siempre y TinyTeX no aporta nada.

- **Entorno agéntico de la app** (7/12/2026): hecha la interfaz del agente del tema, de prueba (`APP.md` §20: alineación en
  conversación, distribuidor, *Volver* con memoria, modelo y potencia); falta conectarlo al
  Agent SDK. Además: el subagente de flujo (distribuidor) que lanza cada tanda con el contexto limpio y para al usuario solo ante
  cambios de estructura, borrados sin destino o contradicciones (`GUIA_TEMAS.md` §8.1); ficha de cada tema (relevo, reglas, permisos,
  notas de otros temas); reglas en un solo sitio del repositorio; mapa de relaciones entre temas para coordinar cuerpo (memorización) y
  anexos (profundidad de cada desarrollo compartido); PDF anotado protegido al compilar. Por decidir: qué hacer con las notas rojas.
- **Antes de retirar Introducción y Conclusión de los temas** (el usuario las quita; varios temas: enseñar antes): adaptar
  `scripts/compilar.sh`, que mide el cuerpo hasta la Conclusión y sin ella no mide (la bibliografía no lleva número de página); por
  ejemplo, con el SyncTeX, hasta el `\pagenumbering{gobble}`. El panel y la app enseñan esa medida.
- **Mesa, cuadernos y Biblioteca de la app** (plan del 7/12/2026, rehecho el 8/12/2026 con los comentarios del usuario; fases 1 y
  2 hechas, de prueba): documento «Plan: Biblioteca, visor y esquemas — app TCEE» (https://claude.ai/artifact/JnjxXWGhSf5CB74XGDs8uJ).
  El usuario aceptó las ocho decisiones; la 2 la cambió el 8/12/2026: las marcas van en el mismo PDF, como en Acrobat (Decisiones).
  **Con cada versión, actualizar ese documento** (petición del usuario, 8/12/2026: «debes ir actualizando lo que llevamos hecho,
  para no perder el track»): la columna *Estado* de la tabla de fases y el *Registro de versiones* (fecha, versión, qué cambió; lo
  último arriba) con lo pendiente de su visto bueno.
  Dos pestañas nuevas, iguales en el Mac y en el iPad:
  - **Mesa**: un documento (PDF, epub, imágenes; páginas web pegadas, guardadas como PDF; Word convertidos) y un cuaderno, solos o
    lado a lado; cada panel se pliega; lápiz en los dos en el iPad. Paleta móvil del documento a la derecha (tachar, pincel amarillo,
    verde o azul, encargo al agente en magenta, texto) y el mismo menú al seleccionar, más Comentario, Al cuaderno, Copiar con la cita
    y Recortar; comentario y subrayado van unidos. Sin notas rojas ni naranjas (comprobar un dato = encargo; confirmado). Nativa y compartida Mac/iPad (PDFKit con PencilKit; PaperKit para los cuadernos): cada cambio obliga a reinstalar.
  - **Cuadernos** (un solo tipo; ya no hay Libreta aparte): páginas A4 en blanco o con líneas, a mano o tecleado, recortes y citas
    con enlace a su página, todo movible; el usuario reparte cada marca al cuaderno que quiera. Un esquema es un cuaderno junto al PDF
    de su tema; una clase de idiomas, junto al PDF del profesor. Los 35 esquemas de GoodNotes, más adelante, como fondo de página.
  - **Biblioteca**: lee en iCloud Bibliografía TCEE, la carpeta Temas (CECO, Repositorio) y Primer Ejercicio, y las ordena en el
    propio disco. El **Archivero**, un agente de la app, rellena fichas, renombra a *Título -- AUTORES (año)* (por confirmar), junta
    repetidos y coloca lo que se suelta, con visto bueno para lo que ya hay. Desde un tema, las obras de su bibliografía (solo
    literatura e investigación) son una consulta del tema, no un dato de la Biblioteca. Índice de texto local en cada Mac.
  - **OCR**: OCRmyPDF con PaddleOCR (complemento `ocrmypdf-paddleocr`) o Tesseract, según una prueba con 10 PDF; en el mismo
    fichero, con el original a la Papelera; por lotes desde la Biblioteca.
    Aclarado por el usuario el 11/12/2026: no solo por lotes; una herramienta más de la Mesa, que se aplica a una selección
    de los PDF abiertos, al que está en pantalla o solo a unas páginas suyas. Nada de OCR dentro del visor. Guardar el
    texto aparte, sin tocar el PDF, se estudia cuando la Mesa esté completa (VISOR.md §2).
  - **iPad**: el del usuario es un iPad Pro de 2024, con el Apple Pencil Pro (apretarlo abre la paleta junto a la punta).
  ⌘P: hoy abre el buscador de temas del editor y ⌘F busca en Temas y en el LaTeX; el usuario quiere ⌘P para buscar en la pestaña
  abierta en toda la interfaz: igualarlo. Medido el 7/12/2026, solo en lo descargado: sin texto, 5 de 229 PDF de la Bibliografía
  (3.765 páginas) y 168 de 741 de CECO y el Repositorio (15.861 páginas). Orden: Mesa en el Mac, marcas, cuadernos y pantalla
  partida, app del iPad, Biblioteca, Archivero (necesita el Agent SDK) y OCR por lotes (puede adelantarse), cada fase de prueba.
  **Fase 1 hecha el 8/12/2026, de prueba (app 0.8.0, `APP.md` §21)**: la Mesa en el Mac con PDFKit; el usuario aprobó el plan en el
  chat («Vamos con ello. Me gusta la idea»: decisiones 6 y 8 marcadas). El Swift se escribió sin compilador: pendiente de que el
  usuario instale la 0.8 y compruebe lo de «Por comprobar en el Mac» de §21. La 0.8 compiló y el usuario la probó (8/12/2026): el
  PDF cae en su hueco; pidió soltar con un documento abierto (otra pestaña o dividir la Mesa), un + para pestañas vacías, ninguna
  barra sin documento delante y que Ajustes no tape el documento («es una pequeña ventana emergente, no debería interferir con el
  contenido que hubiera detrás»): hecho en la 0.8.1, por comprobar. Respuestas del usuario: basta con comentarios (subrayado
  amarillo) y encargos (subrayado y comentario en magenta), sin notas rojas ni naranjas; vale el formato *Título -- AUTORES (año)*;
  tiene el Apple Pencil Pro. La 0.8.1 compiló y funciona («todo parece funcionar correctamente», 8/12/2026). Preguntó si soltar con
  un documento abierto en otra pestaña era provisional: no del todo; con la pantalla partida (fase 3), soltar en el centro seguirá
  abriendo una pestaña y soltar en un borde dividirá la Mesa, en nativo, marcando la zona.
  **Fase 2 hecha el 8/12/2026, de prueba (app 0.9.0, `APP.md` §21)**: las marcas como anotaciones normales del PDF (paleta, menú al
  seleccionar texto o un recuadro, comentario, encargo al agente de un tema con `AgenteTema.encargoDeMesa`, texto, copiar con la
  cita, recortar al portapapeles, la lista de marcas y las anotaciones que ya tenía el PDF). Guardar en el mismo PDF, al final del
  fichero (`scripts/mesa_guardar.py`, PyMuPDF en `~/.tcee/mesa`, instalado por `instalar_app.sh`), hecho y probado aquí pero apagado
  (`GUARDA_EN_PDF = false` en `mesa.js`) hasta que el usuario dé el visto bueno; entonces basta con ponerlo a `true` (sin
  reinstalar). El usuario comprobó la 0.9 (compila; menú junto a lo seleccionado; recuadro sobre una figura; colores; Recortar en
  GoodNotes; anotaciones de Acrobat) y pidió cambios (8/12/2026).
  **0.10 (8/12/2026, de prueba, `APP.md` §21 y §6)**: la paleta como la de Acrobat (asa para moverla; Seleccionar, Comentario,
  Resaltador con los tres colores y Resaltar, Subrayar o Tachar en su menú, Texto, Recortar y Agente), el menú de lo seleccionado con
  el mismo aspecto, el recorte que se queda marcado (con su tarjeta) mientras siga en el portapapeles, Texto escrito en la página
  como en Acrobat, notas, el + solo con pestañas, Índice, Miniaturas, Marcas y Mensajes en las tres rayas, y el menú de secciones
  solo en Temas (sin botón: ⌥S, ⌃Tab y la barra de menús del Mac). Los mensajes para un agente ya no se encargan al momento: van a
  la **bandeja** (`app/ui/js/bandeja.js`, en memoria) y se dan desde el panel del agente del tema (§20). Lo de «solo se puede marcar
  en el primer documento» no se repitió (vídeo del usuario); [Probable] era Seleccionar dibujando un recuadro donde no veía texto: ya
  no lo hace, y queda el registro `~/.tcee/mesa.log` por si vuelve. El usuario probó la 0.10 (8/12/2026): la paleta se mueve, el
  texto se escribe, el recorte funciona y el mensaje se deja; pidió lo de la 0.11.
  **0.11 (8/12/2026, de prueba, `APP.md` §21)**: lo que pidió el usuario al probar la 0.10 (mensaje y vídeo del 8/12/2026): el
  Resaltador, pulsado otra vez, despliega su menú; las tres rayas abren y cierran un **panel lateral fijo** con pestañas que no
  cambian (Índice solo si el PDF lo trae, Miniaturas, Marcas y Mensajes), que se desliza y estrecha el documento; **notas y cuadros
  de texto como en una pizarra** (un clic los elige, se arrastran, el cuadro se ensancha por su borde y el doble clic los abre;
  `mesa_guardar.py` mueve también las notas que ya traía el PDF); **el cursor como en Acrobat** (la I sobre el texto…); menos
  estático (botones que se iluminan, el menú y la tarjeta que aparecen y se van, el panel que se desliza, los colores de la app);
  sin el parpadeo del documento al abrir una ventanita («¿por qué se recarga el PDF?»: durante un fotograma la página, aún opaca,
  lo tapaba) y con la tarjeta del recorte que ya no tapa la paleta. El usuario la probó (8/12/2026, dos vídeos): compila y funciona
  lo pedido; ya no parpadea. Pidió lo de la 0.12.
  **0.12 (8/12/2026, de prueba, `APP.md` §21)**: la selección de texto la hace la Mesa (PDFKit ya no ve los clics: el Mac
  reconocía teléfonos y correos en las facturas, los enmarcaba, no dejaba subrayarlos y abría Teléfono o Mail; el usuario: «No
  quiero que se reconozca eso»); solo se siguen los enlaces a páginas, webs y ficheros; las herramientas de un solo uso vuelven a
  Seleccionar (salvo el Resaltador); tachar, siempre en rojo; doble clic en una marca, su comentario; con Texto, pulsar un cuadro
  de texto es escribir en él; miniaturas de una en una sobre blanco; sin el corrector del Mac al escribir; fallos de la app en
  `~/.tcee/fallos.log`. **0.12.1**: arreglado el cierre de la 0.11 (8/12/2026, 17:06; el usuario dio permiso para leer el informe
  del Mac): un aviso de PDFKit que quedaba esperando en un hilo de GCD saltaba cuando git hacía girar ese hilo y las miniaturas
  se ponían al día fuera del hilo principal (`APP.md` §21, Fallos). El usuario probó la 0.12: «Todo parece funcionar
  perfectamente», salvo seleccionar dentro de las tablas, que la **0.12.2** intentó arreglar (de carácter a carácter) y empeoró:
  en una factura de Leroy Merlin marcaba trozos que no eran y en la tabla a veces nada (vídeo del 8/12/2026, 18:01). El usuario
  pidió dejar los parches y evaluar límites, salidas y alternativas: la selección propia rehace lo que PDFKit hace por dentro y no
  tiene final; pdf.js tiene sus propios fallos de selección, obliga a rehacer la Mesa y reabre el plan del lápiz del iPad; MuPDF o
  PDFium, un visor entero; Nutrient o Apryse, de pago. En la 0.12 se cambiaron dos cosas a la vez (el interruptor de los detectores
  y la selección propia) y nunca se probó el interruptor solo. **0.13 (8/12/2026, de prueba; decisión 9 del Plan; el usuario: «Sí,
  vamos a intentarlo»)**: la selección vuelve a ser la de PDFKit, con el interruptor (`enableDataDetectors`) y el filtro de enlaces;
  el registro de la Mesa dice si los detectores siguen (`APP.md` §21). Si siguen y son enlaces, quitarlos al mostrarse cada página;
  si no, elegir entre pdf.js y la selección propia con pruebas en PDF reales. Propuesto al usuario, sin hacer: un clic abre una
  nota o un cuadro de texto y arrastrar los mueve (en vez de clic = elegir). Que el usuario instale la 0.13 y compruebe lo de «Por
  comprobar (0.13)» de §21. Después: guardar las marcas en el PDF (con su visto bueno) y la fase 3, cuadernos y pantalla partida.
  El usuario probó la 0.13 (8/12/2026, 19:21): ya no se abre Teléfono, pero el interruptor no basta (los clics siguen trayendo
  enlaces `tel:` que no están en el PDF) y, donde PDFKit no reconoce texto, sale el recuadro de la regla propia del Resaltador.
  Tras comparar MuPDF y PDFium con sus PDF y dos informes, **decisión 11 (21:40, «Vamos con ello»): visor propio sobre PDFium**,
  con su plan en la pestaña «Visor propio» del Plan y en `VISOR.md`. **F0 en marcha**: hechos `VISOR.md`, `TERCEROS.md`, el corpus
  (14 PDF del usuario copiados en `~/.tcee/corpus`, fuera de git, con `corpus.json` y los casos privados `seleccion.json`) y
  `scripts/visor/seleccion.py` (23 de 23 con PDFium 159.0.8149.0). Siguen, una por versión: la 0.14 (el instalador compila varios
  ficheros de Swift y corre pruebas antes de instalar; si fallan, se queda la versión anterior), una que mida el visor de Apple
  (`VISOR.md` §9) y PDFium enlazado y dibujando una página (puerta 0), con el visto bueno del usuario para descargarlo
  (`pdfium-mac-arm64.tgz`, `chromium/8193`, 3,6 MB, de `bblanchon/pdfium-binaries`). Sin decidir: el nivel de accesibilidad (antes
  de F2) y cómo se alinea la versión de PDFium de las pruebas de la nube con la de la app (`VISOR.md` §10).
  **0.14 (8/12/2026, de prueba)**: la app no cambia; `app/mac/Visor/Coordenadas.swift` (espacio PDF ↔ página vista ↔
  dispositivo, comprobado contra PDFium con `scripts/visor/casos_coordenadas.py`) se compila con `TCEE.swift`, y el
  instalador compila y corre antes `app/mac/Pruebas/` (842 comprobaciones): si fallan, no instala (simulado en la nube con
  `app/pruebas/instalador.sh`). `VISOR.md`, rehecho como memoria técnica para agentes. Que el usuario instale la 0.14 y
  compruebe «Por comprobar (0.14)» de `APP.md` §21. Siguen la 0.15 (medir PDFKit) y la 0.16 (PDFium, puerta 0).
  Probada por el usuario (8/12/2026, 22:48): 842 de 842 pruebas al instalar y la Mesa, como en la 0.13 (vídeo de las
  22:50). Siguen las dos cosas de Apple (enlace «tel:» en el número de la factura de Obramat, que el filtro para; marco
  azul redondeado al seleccionar en una celda), que se van con el visor propio.
  **0.15 (8/12/2026, de prueba)**: la Mesa no cambia; apunta medidas del visor de Apple en `~/.tcee/mesa.log` (líneas
  «medida»: abrir, desplazar, seleccionar, cerrar; con `~/.tcee/medir-visor`, el tiempo de cada dibujo de PDFKit), que
  resume `scripts/visor/medidas_registro.py` (`VISOR.md` §9). Que el usuario instale la 0.15 (860 pruebas) y siga el
  protocolo de «Por comprobar (0.15)» de `APP.md` §21; con eso se fijan los presupuestos. Después, la 0.16 (PDFium).
  Probada por el usuario (8/12/2026, 23:31): 860 de 860 y la sesión de medida (línea base de Apple y presupuestos en
  `VISOR.md` §9). Hallazgos que cambian el plan: el libro de referencia (De Grauwe) es un escaneado y sus páginas
  215–257 no tienen texto; ahí la Mesa casi nunca selecciona (PDFKit las reconoce con Vision, tarde y no siempre), así
  que el visor propio tendrá que reconocer ese texto (cómo, sin decidir: Vision u OCR de Acrobat; antes de F3). En las
  tablas, el texto va por filas también para PDFium: hace falta una regla geométrica en F3. Los «tirones» de la 0.15
  no miden atascos: faltan dos medidas, en F2. Sigue la 0.16 (PDFium, puerta 0), con el visto bueno de la descarga.
  El 9/12 el usuario pidió no depender de ⌥ («No me acordaré al utilizarlo»): propuestas en `VISOR.md` §7 (recuadro
  automático solo lejos de las letras; en tablas, columna sola al arrastrar en vertical dentro de ella), por confirmar
  con los casos de F3. Sus «selecciones corridas en espacios largos» son los espacios que PDFium genera en los huecos
  (el resaltado tapa el hueco entre celdas), lo que pdfrx (MIT) arregló en su 2.4.5: se estudia en F3.
  **0.16 (9/12/2026, de prueba)**: con el visto bueno del usuario («Sí», 00:11) se descargó PDFium chromium/8193
  (160.0.8193.0) de bblanchon, para el Mac y para la nube; versión y sumas en `app/mac/pdfium.conf`. La app lo enlaza
  (`app/mac/Visor/Motor.swift`, módulo `CPDFium`) y, al abrir un PDF en la Mesa, dibuja su página 1 con él y lo apunta
  en `mesa.log` (puerta 0); lo que se ve no cambia. El instalador lo comprueba, lo mete en la app con sus licencias y, si
  algo falla, fabrica la app sin él; la app pide macOS 13. Pruebas al instalar: 907. La nube usa la misma versión
  (`scripts/visor/pdfium_nube.sh`): selección 23/23 y coordenadas iguales. Encargos del usuario anotados en `VISOR.md`
  §1 (pintar la selección en F3, la decisión de las tablas, la memoria antes de las cachés). Que el usuario instale la
  0.16 y compruebe «Por comprobar (0.16)» de `APP.md` §21; si pasa la puerta 0, F1.
  Probada por el usuario (9/12/2026, 09:17): compiló con PDFium a la primera, 907 de 907 al instalar, y la Mesa
  dibujó con PDFium la página 1 de dos PDF (mismas páginas y tamaño que PDFKit, unos 20 ms cada una; la imagen, bien).
  Puerta 0 superada: F0 hecha. Sigue F1 (motor y modelo, sin cambios a la vista). La decisión de accesibilidad pasa a
  antes de F2.
  **0.17 (9/12/2026, de prueba)**: empieza F1. El motor abre documentos que duran (`DocumentoPDFium`, siempre en su
  cola), lee las letras de cada página con sus cajas y tres marcas (las que añade PDFium por su cuenta, el guion de fin
  de renglón y el error de Unicode) y dice qué letra hay bajo un punto; no guarda páginas hasta decidir la memoria
  (antes de F2). Lo que se ve no cambia. Pruebas al instalar: 1117, con un PDF que lleva su propia fuente; además, solo
  para informar, el motor se compara con la nube en los 15 PDF del corpus del Mac (`~/.tcee/corpus/motor.json`, fuera
  de git). El usuario descartó la accesibilidad con VoiceOver («si es para nosotros, no lo necesitamos») y pidió que
  las letras generadas no estorben al copiar ni al seleccionar (F3; `VISOR.md` §1). Que el usuario instale la 0.17 y
  compruebe «Por comprobar (0.17)» de `APP.md` §21; después, la 0.18 (enlaces, índice y búsqueda).
  Probada por el usuario (9/12/2026, 10:01): compiló a la primera, 1117 de 1117 al instalar y el corpus del Mac igual
  que la nube (3012 de 3012, 1,1 s); con el libro de De Grauwe, las letras de la página 1 como en la nube (4019, 78
  generadas, 4 guiones), leídas en 7 ms. Sigue la 0.18.
  **0.18 (9/12/2026, de prueba)**: acaba F1. El motor lee los enlaces del fichero (y si la Mesa los sigue: internos,
  http, https y file), el índice (a prueba de ciclos) y si el PDF tiene texto, y busca con una búsqueda propia sobre las
  letras (`app/mac/Visor/Busqueda.swift`): sin mayúsculas ni tildes, como la de hoy, y con las palabras partidas a final
  de renglón unidas, que la de PDFium no encuentra; sus recuadros no tapan los huecos entre celdas. Lo que se ve no
  cambia. Pruebas al instalar: 1199; el corpus compara además índice, enlaces y búsquedas. Que el usuario instale la
  0.18 y compruebe «Por comprobar (0.18)» de `APP.md` §21: si sale en verde, puerta 1 superada y F1 hecha. Antes de
  F2, llevarle lo de la memoria (encargo de `VISOR.md` §1).
  Probada por el usuario (9/12/2026, 10:45): 1199 de 1199 al instalar y el corpus igual que la nube (3190 de 3190);
  PDFium ve el mismo índice que PDFKit en los PDF que abrió. Puerta 1 superada: F1 hecha. Su vídeo es aún el visor de
  Apple (palabras cortadas en la tabla de la página girada del KOF, un recuadro al resaltar números): casos de F3 en
  `VISOR.md` §7. Sigue la memoria, antes de F2.
  Memoria (9/12/2026): medida con PDFium en la nube y comparada con otros visores (pestaña «Memoria del visor» del
  Plan); decidida con el usuario a las 12:32: reglas R1–R8 (`VISOR.md` §9). Lo que más gasta es el propio PDFium, que
  guarda por documento lo leído de cada página hasta cerrarlo (249 MB con el libro de De Grauwe): se recicla el
  documento a las 100 páginas leídas (1–2 ms). En F5 se quita todo lo que es de prueba (encargo del usuario).
  **0.19 (9/12/2026, de prueba)**: empieza F2. En Ajustes › Mesa, el motor del visor: Apple o PDFium (de prueba), que
  se aplica al recargar. El de prueba lee (desplazar, zoom, pestañas, índice, ir a una página) con las reglas R1 (sin
  trozos), R2, R5 y R8; buscar, miniaturas, seleccionar y marcar siguen con el de Apple. Pruebas al instalar: 1271.
  Que el usuario instale la 0.19 y compruebe «Por comprobar (0.19)» de `APP.md` §21; después, la 0.20 (R3 y R4).
  0.19 probada en el Mac (9/12, 13:23–13:29): 1271/1271 y corpus 3190/3190; funciona, pero algo más borrosa que
  Apple (pantalla sin Retina) y memoria hasta 633 MB (meta 500), que tarda ~40 s en volver (`VISOR.md` §9).
  **0.19.1 (9/12/2026, de prueba)**: solo nitidez (invariante I12): páginas en píxeles enteros de la pantalla, su
  imagen sin suavizar y una línea «nitidez» en `mesa.log` (de prueba, se quita en F5). Pruebas al instalar: 1287.
  Que el usuario la instale y compruebe «Por comprobar (0.19.1)» de `APP.md` §21; después, el pico de memoria (una
  cosa por versión) y luego R3 y R4.
  0.19.1 probada (9/12, 14:38): 1287/1287, pero no actuó: leía la escala de `ctm`, que en AppKit no lleva el zoom
  (línea «nitidez»: «páginas pintadas píxel a píxel 0»; `VISOR.md` §11). **0.19.2 (9/12/2026, de prueba)**: la
  corrige (encaje en los píxeles del contexto); 1289 pruebas. Las capturas del usuario, medidas con
  `scripts/visor/nitidez_capturas.py`: más o menos la mitad de la diferencia con Apple era la app y la otra mitad es
  PDFium (letras menos negras; `VISOR.md` §9, «Nitidez»). Que el usuario la instale y mande capturas como las de la
  0.19.1; después, el pico de memoria y luego R3 y R4.
  0.19.2 probada (9/12, 14:56): las páginas salen como las dibuja PDFium (capturas idénticas); queda la diferencia del
  motor, que se decide en la puerta 2 (opciones en `VISOR.md` §1, «Abierto»). El usuario notó brusco el paso de un zoom
  a otro mientras mantiene el pellizco. **0.19.3 (9/12/2026, de prueba)**: durante el pellizco, las páginas que se ven
  se vuelven a pedir al zoom del momento (como mucho cada 0,15 s), sin esperar a levantar los dedos. Que el usuario la
  pruebe («Por comprobar (0.19.3)» de `APP.md` §21); después, el pico de memoria y luego R3 y R4.
  0.19.3 probada (9/12, 15:10): «Genial. Todo perfecto»; el registro confirma que redibuja durante el pellizco. La
  memoria, igual (685 MB con el libro; meta 500): al bajar deprisa sobra casi tanto como el cupo y se suelta sola ~30 s
  después. **0.20 (9/12/2026, de prueba)**: solo mide en qué se va (línea «memoria desglose», `VISOR.md` §9). Aprobada
  por el usuario «con la finalidad de obtener un diagnóstico preciso»; después se valora con él si la meta de 500 MB
  merece tanto rigor (en el Mac; en el iPad, el límite lo pone el sistema). Luego, el arreglo, y R3 y R4.
  0.20 probada (9/12, 16:08): lo que sobra es memoria que el visor ya soltó y malloc guarda un rato (no son copias ni
  memoria de pantalla); en uso, como mucho 415 MB (`VISOR.md` §9). Con el usuario (20:16): la meta de memoria se mide
  por la memoria en uso (≤ 500 MB) y por la huella al minuto de parar (≤ 500 MB). **0.21 (9/12/2026, de prueba)**: cada
  página pide su memoria una sola vez (PDFium dibuja en la de la imagen, sin copia). Que el usuario repita la prueba de
  la 0.20; después, R3 y R4.
  0.21 probada (9/12, 20:26): con la app recién abierta, el visor de prueba llegó a 487 MB (776 con la 0.20, con las
  páginas más grandes) y al cerrarlo la app volvió a 96 MB (343); cumple la meta en esa prueba, por 15 MB. El visor de
  Apple dejó unos 750 MB sin soltar. **0.22 (10/12/2026, de prueba)**: R3, las pestañas que no están a la vista se vacían
  y al volver se ve su foto hasta que llega la página; 5 s de espera en las versiones de prueba, a petición del usuario
  («luego lo aumentamos»), y 120 s en F5. Después, R4. Pendiente para la Biblioteca (usuario, 10/12): un PDF movido o
  borrado mientras su pestaña está vaciada no se puede reabrir; ver si se arregla guardando el fichero abierto o con
  los marcadores de macOS (`VISOR.md` §1, 0.22).
  0.22 probada (10/12, 10:05): R3 funciona; la pestaña que se miraba, vaciada con la app en otra sección, deja unos
  125 MB sin soltar. **0.22.1 (10/12/2026, de prueba)**: solo mide cuántas imágenes de página siguen vivas, para saber
  quién las retiene; después, el arreglo y R4.
  0.22.1 probada (10/12, 10:28): las retiene la vista que pinta las páginas, hasta que se redibuja entera.
  **0.22.2 (10/12/2026, de prueba)**: al vaciar la pestaña que se miraba con la Mesa oculta, la vista se cambia por una
  nueva. Pendiente: explicar al usuario el diagnóstico y el arreglo (lo pidió a las 10:36). Después, R4.
  0.22.2 probada (10/12, 10:41): funciona (ninguna imagen retenida); explicado al usuario. Al volver, la posición a
  lo ancho no se conserva (vuelve centrada): pendiente. **0.23 (10/12/2026, de prueba)**: R4, los avisos de memoria de
  macOS, con un menú Pruebas que los finge (⌃⌥⌘M y ⌃⌥⇧⌘M; fuera en F5).
  0.23 probada (10/12, 10:56): hace lo que debe, pero la huella solo bajó con el primer aviso fingido (la vista retiene
  lo dibujado; malloc_zone_pressure_relief devuelve 0 MB en este Mac). **0.23.1 (10/12/2026, de prueba)**: cada pestaña
  guarda también su posición a lo ancho.
  0.23.1 probada (10/12, 11:09): funciona. En esa prueba, vaciar una pestaña devolvió la memoria al Mac en el acto una
  vez (660 → 212 MB) y la dejó apartada en malloc otra (336 MB). **0.24 (10/12/2026, de prueba)**: la memoria de cada
  página se pide directamente al sistema (mmap) y vuelve a él al soltarla; «memoria desglose» cuenta en uso = malloc +
  páginas.
  0.24 probada (10/12, 11:40): nuestras páginas vuelven en el acto; lo que aún queda apartado (~180 MB) es memoria de
  trabajo de PDFium. Memoria cerrada (usuario, 11:54). **0.25 (10/12/2026, de prueba)**: los atascos del hilo principal
  al desplazarse, en los dos visores (medida de fluidez para la puerta 2; los tirones de la 0.15 no la miden).
  0.25 probada (10/12, 12:05): ni un atasco bajando deprisa; el usuario no quiere medir el tiempo en blanco y deja
  los retoques y la prueba final para cuando esté todo hecho (15:19). **0.26 (10/12/2026, de prueba)**: una versión
  pequeña de cada página mientras llega la nítida. Lo que falta de F2: miniaturas y búsqueda (trozos, no por ahora).
  0.26 probada (10/12, 15:36): bajando muy deprisa aún quedaba alguna página en blanco. **0.27 (10/12/2026, de prueba)**:
  trozos nítidos con mucho zoom (Visor/Trozos.swift) y las pequeñas con tres pantallas de antelación (pedidos por el
  usuario a la vez, 15:47). Lo que falta de F2: miniaturas y búsqueda.
  0.27 probada (10/12, 16:01): trozos bien; bajando muy deprisa aún queda alguna página en blanco; los trozos no ahorran
  memoria (la foto de fondo sigue grande): su tamaño, a los retoques del final (acordado a las 16:37). **0.28 (10/12/2026,
  de prueba)**: miniaturas en el panel lateral del visor de prueba (Visor/Miniaturas.swift). Lo que falta de F2: la búsqueda.
  0.28 probada (10/12, 16:47): el panel sigue a la página. **0.28.1**: la miniatura que se lee, en medio del panel (al
  pulsar una, el panel no se mueve), pedido por el usuario.
  0.28.1 probada (10/12, 16:59): funciona y se ve natural. **0.28.2**: al pulsar una miniatura que se ve a medias, el
  panel la enseña entera (si se ve entera, no se mueve).
  0.28.2 probada (10/12, 17:06): «Todo perfecto». **0.29 (10/12/2026, de prueba)**: la búsqueda en el visor de prueba
  (como la de Apple, sin parar la app; guarda el texto de cada página para la siguiente, R7). Con ella, F2 está
  construida: faltan los retoques apuntados y la prueba final (puerta 2).
  0.29 probada (10/12, 17:19): «Todo genial». Retoques del final, en este orden (acordado a las 17:26): medidas de la
  nube, páginas en blanco, atascos y la prueba final; R3 a 2 minutos, al final de todo. **0.30 (10/12/2026, de prueba)**:
  una sola página nítida a la vez en el motor (el otro hueco, para las pequeñas) y las pequeñas seis pantallas por
  delante; el instalador mide la memoria que deja apartada el motor, con el Mac como viene y con dos ajustes (solo
  informa). El tamaño del fondo de los trozos se decide con esas cifras.
  0.30 probada (10/12, 17:51): siguen viéndose páginas en blanco (algo menos, según el registro); en la instalación,
  con el ajuste MallocSpaceEfficient=1 el motor dejaba apartados 5 MB en vez de 37, sin ir más lento. **0.31 (10/12/2026,
  de prueba)**: la app arranca con ese ajuste (Info.plist), aprobado por el usuario a las 22:16.
  0.31 probada (10/12, 22:22): al minuto de parar, 352 MB (la meta de 500 se cumple; en la 0.27, 768). Puerta 2 pasada
  (sesión del 10/12, 22:42–22:48; el usuario, 11/12, 00:33: «creo que estamos alineados»): el visor propio gana en memoria
  y al abrir y empata al desplazarse; pierde al alejar mucho el zoom, en páginas en blanco a mucha velocidad, en la primera
  búsqueda y en el zoom máximo. **0.32 (11/12/2026, de prueba)**: libros en disco (versiones pequeñas y texto de los tres
  últimos libros puestos en pantalla, preparados en los ratos libres del motor), la primera búsqueda rápida y las letras
  más negras, con interruptor en Ajustes › Mesa; los tres a la vez, como pidió el usuario.
  0.32 probada (11/12, 00:58–01:02): la primera búsqueda, en 0,5 s (antes 1,4), y casi ninguna página en blanco con las
  versiones pequeñas del disco; las letras más negras, descartadas por el usuario (01:02: «Dejamos como las dibuja
  Chromium y ya está»); quedan las enganchadas al alejar con pellizco (ya estaban en la puerta 2) y la memoria en uso
  bajando muy deprisa (583 MB; meta, 500). **0.33 (11/12/2026, de prueba)**, aprobada a las 09:11: fuera las letras
  más negras y, sin cambios a la vista, la medida de las vueltas largas del hilo principal y de lo que la vista retiene
  fuera del cupo (VISOR.md §9); el arreglo, en la 0.34.
  0.33 probada (11/12, 09:30–09:33): las enganchadas al alejar son el Mac encogiendo imágenes enormes con el suavizado
  más fino mientras se pellizca (de 0,1 a 0,33 s cada vez), no nuestro código ni las imágenes que llegan; la memoria, por
  debajo de la meta (296 MB en uso), con menos zoom que en la 0.32. **0.34 (11/12/2026, de prueba)**, aprobada a las
  09:42: las páginas que hay que encoger durante un zoom se pintan con el suavizado bajo; fuera la medida del lienzo
  preparado, que salía vacía.
  0.34 probada (11/12, 09:52): «Todo bien, mejor que antes»; desde zooms normales ya no se engancha al alejar; desde el
  zoom máximo, aún (hasta 0,47 s), y bajando deprisa a zoom 1,43 la app llegó a 926 MB, con aviso de macOS.
  **0.35 (11/12/2026, de prueba)**, los dos cambios a la vez, como pidió el usuario (10:08): el cupo cuenta las imágenes
  que retiene la vista (R1) y las páginas encogidas se dibujan solo por el trozo que se pinta.
  0.35 probada (11/12, 10:27): «Parece funcionar bien»; el recorte ayuda (al alejar desde el zoom máximo, de 0,47 a
  0,18 s); el cupo que cuenta lo retenido, no (747 páginas en blanco sin bajar la memoria). A las 11:05 el usuario aprobó
  rehacer el lienzo por capas antes de F3 (camino B: 0.36, punto de partida y prueba fija; 0.37, `LienzoCapas` tras un
  interruptor en Ajustes › Mesa; 0.38, trozos, lo hallado y la pequeña en capas; 0.39, por defecto si gana; VISOR.md §1).
  **0.36 (11/12/2026, de prueba)**: fuera la regla de la 0.35 en el cupo (el recorte se queda) y la prueba fija del
  visor, que la app hace sola tras cada instalación, en una ventana suya, sin quedarse con el teclado (VISOR.md §9).
  0.36 probada (11/12, 12:00, sola, mientras el usuario trabajaba): válida, pero en la pantalla de 1 píxel por punto,
  más ligera que la de leer; aun así, bajando deprisa, 430 MB en uso (meta: 400) y 135 MB retenidos por la vista.
  **0.36.1 (11/12/2026, de prueba)**: la prueba fija, en la pantalla más nítida, tras calentar y a los 15 s de abrirse.
  0.36.1 probada: con la ZOWIE conectada salió otra vez en ella (×1); allí el visor cumple las metas. Desconectada, en la
  Retina del MacBook Air (12:38): no cumple ninguna (551 MB en uso, 195 retenidos, un parón de 1,7 s al alejar desde 8).
  **0.36.2 (11/12/2026, de prueba)**: cada página, con la imagen que mejor le cabe (nunca encoger más de 4 veces), y la
  prueba fija bien colocada con dos pantallas. Después, la 0.37: el lienzo por capas.
  0.36.2 probada (12:49, en la Retina): sin el parón de 1,7 s (el peor, 0,21 s); quedan parones de 0,1–0,2 s al
  pellizcar y la memoria alta (591 MB en uso, 270 retenidos).
  **0.37 (11/12/2026, de prueba)**: el lienzo por capas (`app/mac/Visor/LienzoCapas.swift`), con páginas enteras, en
  Ajustes › Mesa › Lienzo; la prueba fija mide los dos lienzos seguidos. Aún sin trozos ni lo hallado: 0.38.
  0.37 probada (13:10–13:13, en la Retina): con el lienzo por capas, 396 MB en uso (520 el de ahora), 45 retenidos
  (180) y ningún parón al alejar desde 8; 57 fotogramas tardíos al desplazar (8), que a ojo no se notan.
  **0.38 (11/12/2026, de prueba)**: en el lienzo por capas, los trozos del zoom alto y lo hallado (amarillo
  transparente, sin filtros de Core Image); la prueba fija mide las vueltas de más de un fotograma y sus partes.
  0.38 probada (13:53–13:56, en la Retina): con capas, 410 MB en uso (556 el de antes), 22 retenidos (225) y ningún
  parón al alejar; un fotograma tardío por página nítida (unos 19 ms al entregarla a su capa, no nuestro código), que
  el usuario no nota ni a zoom 4,7. Las superficies (IOSurface) que lo quitarían, apuntadas para más adelante.
  **0.39 (11/12/2026)**: el lienzo por capas es el de siempre; el de antes, de reserva en Ajustes › Mesa hasta F5.
  0.39 probada (14:46–14:49): la Mesa abre con el lienzo por capas; 610 MB de huella como mucho (918 el de antes).
  F3 (selección y copia): decisiones tomadas el 11/12 a las 15:41 (VISOR.md §7) y plan de una cosa por versión:
  0.40 seleccionar, 0.41 columnas, 0.42 copiar, 0.43 cabeceras y notas al pie, 0.44 clics y bordes, 0.45 enlaces.
  **0.40 (11/12/2026)**: en el visor de prueba se selecciona texto arrastrando, pintado partido en los huecos grandes
  (por celdas en las tablas, renglones enteros en la prosa); aún sin copiar.
  0.40 probada (22:21–22:29): «Selecciona perfectamente»; pide desplazar al llegar al borde, cada vez más rápido, y
  las columnas de la tabla de su factura. Plan de F3 cambiado (22:37): 0.42 desplazar al borde, 0.43 copiar,
  0.44 cabeceras y notas al pie, 0.45 clics, 0.46 enlaces.
  **0.41 (11/12/2026)**: la regla de columnas: arrastrar hacia abajo por una columna de una tabla coge solo esa
  columna; de una columna a otra, las de en medio; de punta a punta, en la prosa y entre páginas, como antes.
  0.41 probada (12/12, 00:36–00:43): la columna sola en su factura. Prueba fija repetida (10:57): los atascos del
  lienzo por capas siguen (312; en la 0.39, 79), también al alejar el zoom; se van en preparar cada página nítida
  para la tarjeta gráfica (VISOR.md §9, «Resultado de la 0.41»).
  **0.42 (12/12/2026)**: al seleccionar arrastrando y llegar al borde, la página se desplaza sola, cada vez más
  deprisa; la prueba fija, una sola corrida (lienzo por capas) y con el bajo consumo y el calor del Mac.
  0.42 instalada (14/12, 09:22; 1565 de 1565); su prueba fija, con el Mac en bajo consumo: 298 atascos, que explica
  por qué cada página lenta tarda más que en la 0.39. Plan de F3 corrido: 0.43 los atascos, 0.44 copiar, 0.45
  cabeceras y notas, 0.46 clics, 0.47 enlaces.
  **0.43 (14/12/2026)**: las páginas, con las filas alineadas como pide la memoria de la tarjeta gráfica y en sRGB,
  para que el Mac no tenga que copiarlas al enseñarlas (los atascos del lienzo por capas).
  0.43 instalada (14/12, 09:38; 1568 de 1568): no quita los atascos (312, los mismos que la 0.42); el paso siguiente,
  dibujar las páginas en IOSurface, pendiente del visto bueno.
  **0.43.1 (14/12/2026)**: el desplazamiento al borde empieza despacio de verdad (en la 0.42 contaba milisegundos
  como segundos y empezaba ya a lo más deprisa).
  0.43.1 instalada (14/12, 09:50; 1572 de 1572); a mano, «ahora sí va bien».
  **0.43.2 (14/12/2026)**: con el lienzo por capas, las páginas nítidas y los trozos se dibujan en IOSurface y la
  capa enseña la superficie tal cual (contra los atascos; sin la reserva de superficies propuesta).
  0.43.2 instalada (14/12, 10:17; 1579 de 1579): de 285 atascos a 0 en la prueba fija y un 24 % menos de
  procesador de la app; la huella del Mac no cuenta entera esa memoria, así que la del visor se compara con «en uso».
  **0.44 (14/12/2026)**: copiar con ⌘C: renglones de un párrafo juntos, palabra partida sin guion, tablas y
  fórmulas tal cual (normas aprobadas a las 22:35; Copiar.swift y su copia en Python).
  0.44 instalada (14/12, 22:51; 1592 de 1592): «funciona muy bien».
  **0.45 (14/12/2026)**: al seleccionar o copiar de una página a otra, fuera cabeceras, pies y números de página
  (Repetidos.swift; aprobado a las 23:06, sin el ajuste para copiarlo todo); el párrafo que sigue, junto.
  0.45 instalada (14/12, 23:30; 1603 de 1603); con el libro escaneado de De Grauwe, fuera los números de página pero
  no todas las cabeceras. **0.45.1 (15/12/2026)**: cabeceras y pies también en los escaneados (sin espacios ni signos
  al comparar, lo parecido con el mismo tamaño, margen de altura; aprobado a las 00:01); las notas al pie, en la 0.45.2.
  0.45.1 instalada (17/12, 14:41; 1606 de 1606): «está suficientemente bien» (18/12). **0.45.2 (18/12/2026)**: las
  notas al pie al final de lo copiado (Notas.swift; aprobado a las 14:16).
  0.45.2 instalada (18/12, 15:38; 1613 de 1613): «Todo parece bien». **0.46 (18/12/2026)**: doble clic, la palabra;
  triple clic, el párrafo (en una tabla, la celda); arrastrando después, por palabras o párrafos; ⇧+clic alarga o
  acorta lo seleccionado (Clics.swift; aprobado a las 16:46).
  0.46 instalada (18/12, 17:13; 1618 de 1618): «Todo genial». **0.47 (18/12/2026)**: enlaces (un clic en los internos,
  ⌘+clic en las webs, la mano solo con ⌘), volver y adelante con órdenes de atajo modificable y el botón «Volver a la
  página N», y la vista previa del destino (Enlaces.swift y EnlacesVista.swift; aprobado a las 18:08).
  0.47 instalada (20/12, 12:08; 1633 de 1633): «Todo funciona bien». Desde el 20/12, la prueba fija del visor ya no se
  hace sola tras cada instalación (lo pidió el usuario): Pruebas › Prueba fija del visor, o pedida por Claude antes de
  instalar (~/.tcee/visor/prueba-fija-tras-instalar) en las versiones que toquen el dibujo o la memoria.
- 20/12/2026, F4 (marcas): lista de paridad con la Mesa de Apple (VISOR.md §7b, 100 puntos) y plan de seis versiones
  aprobado a las 16:50 con cambios del usuario: 0.48, ver y elegir las marcas que ya hay; 0.49, resaltar, subrayar,
  tachar y mensajes; 0.50, guardar, primero en copias (luego, sobre el original); 0.51, notas y cuadros de texto; 0.52,
  deshacer y rehacer; 0.53, recortar y la puerta 4. Todas las marcas se ven con el dibujo de la Mesa, vengan de donde
  vengan (solo en la memoria; «el visor no debe mostrar diferente un subrayado según su origen»), y el rojo es el cuarto
  color (tecla 4). No se arregla el visor de Apple (se quitará en F5). Desde las 17:47, sin agente que revise el código
  en cada versión (el usuario: si no compila, se ve al instalar). 0.48 instalada el 20/12 a las 18:22 (1652 de 1652,
  tras arreglar unas pruebas que no compilaban: commit f3e0ad4) y probada: «Por lo demás, todo perfecto»; lo que no,
  bandas más oscuras en los resaltados de varios renglones de los escaneados con OCR (tema 9 de CECO, p. 23).
- 20/12/2026, 0.48.1 (aprobada a las 18:43, «Sí»): los resaltados los pinta la Mesa, no PDFium, cada marca de una vez
  y con los renglones cortados a mitad de lo que se pisan. En los escaneados, Acrobat guarda renglones de 22,4 puntos
  para 13 de un renglón al siguiente y los pinta en un grupo transparente; PDFium los repintaba uno a uno y el color iba
  dos veces donde se pisaban. Descartado el arreglo rápido (cortar y que pinte PDFium): deja una raya en cada junta.
  Instalada el 20/12 a las 19:27 (1656 de 1656) y probada: «Se ve todo genial» (23:14); la prueba fija, válida: 0
  atascos y en uso máx 417 MB (la 0.47, 401; se vuelve a mirar en la 0.49).
- 20/12/2026, 0.49: con el visor propio se hacen, cambian, comentan y borran resaltados, subrayados, tachados y
  mensajes, nuevos o del PDF; de las notas y las marcas de otros programas, su comentario; y se borra cualquiera. Sin
  guardar (la 0.50): en un diario de la pestaña que sigue al vaciarla (R3) y al reciclar su documento (R2), I14. Los
  subrayados y tachados también los pinta la Mesa, con la raya de PDFium. Arreglado antes de instalar, con la copia en
  Python: el id de un trazo a mano cambiaba al dibujarlo (PDFium le agranda el /Rect) y no se podía borrar.
  Instalada el 21/12 a las 9:46 (1666 de 1666) y probada: «El resaltado funciona perfectamente, igual que el resto de
  instrumentos»; la prueba fija, válida: 0 atascos y en uso máx 398 MB. Lo que no: el menú de una marca salía encima de
  toda ella, no donde se toca.
- 21/12/2026, 0.50 («Vamos con ambas implementaciones», 10:27): el menú de una marca, encima del renglón pulsado y
  centrado donde se pulsó (lo pedía en el punto tocado; encima del renglón para no tapar lo tocado: «Hazlo con la 0.5»),
  y ⌘S con el visor propio guarda, de prueba, en una copia «Nombre (copia Mesa).pdf» junto al original, que no se toca
  (I15); después la pestaña es la copia. Guardar sobre el original, después de probar con copias («Exacto»). Lo cambiado
  mientras se guarda sigue sin guardar. Comprobado en la nube con el script de guardar de verdad y volviendo a leer.
  Instalada el 21/12 a las 13:28 (1669 de 1669) y probada: «Los guardados funcionan perfectamente, y el aviso sale cuando
  se cierra la pestaña sin guardado y con cambios». Lo que no: al cerrar la app no avisaba («esto no puede suceder»), y
  pidió un cursor que diga la herramienta.
- 21/12/2026, 0.50.1 (17:27: «Exacto. Eso si hay que implementarlo»; la hizo un agente, a la vez que la 0.51): al salir
  de la app (⌘Q, el Dock, apagar el Mac, el botón rojo) o recargarla (⌘R) con marcas sin guardar, la misma pregunta que
  al cerrar una pestaña, en la Mesa y una por documento; Cancelar lo para todo. Sobre el texto, el cursor con la insignia
  de la herramienta (el Resaltador con su color y su modo, el Comentario y el Agente).
  PENDIENTE para la fase de producción, cuando la app se actualice desde su propia interfaz (el usuario, 17:27:
  «GUÁRDALO para más adelante y asegurate que lo solucionemos»): la tarea de instalar cierra la app sin preguntar
  (pkill) y se pierden las marcas sin guardar; y no hay guardado automático ni recuperación tras una caída o un cierre
  forzado (VISOR.md §2).
- 21/12/2026, 0.51 («encárgate tú de 0.51»): notas y cuadros de texto con el visor propio, como con el de Apple:
  hacerlos (Comentario fuera del texto, Texto), elegirlos, moverlos, ensancharlos y escribir encima, también en los de
  otros programas; todas las notas con el icono de la Mesa; los cursores de la mano, el asa, la I y el bocadillo. Al
  guardar, las notas quedan de 20 × 20 (PyMuPDF las hacía de 16 × 16: hallado al comprobar la ida y vuelta).
  Y «Recargar ahora», en Ajustes › Mesa, también pregunta si hay marcas sin guardar, como ⌘R (se le escapó a la 0.50.1;
  lo apuntó su agente).
  Instaladas juntas el 21/12 a las 19:36 (1688 de 1688) y probadas: «Todo parece funcionar perfectamente»; la prueba
  fija, válida: 0 atascos y en uso máx 418 MB. Sin probar a mano: ensanchar un cuadro, escribir encima de uno que ya
  estaba y las notas y los cuadros de otros programas.
- 22/12/2026, 0.52 («Genial. Impleméntalo», 12:05): ⌘Z y ⇧⌘Z deshacen y rehacen, uno a uno y por pestaña, los
  cambios de las marcas (hacerlas, cambiarlas, moverlas o ensancharlas y borrarlas, también las del PDF), también
  después de guardar (Acrobat no); Edición › Deshacer y Rehacer dicen qué deshacen. Una marca del PDF que vuelve a
  estar como en el fichero deja de contar como cambiada. Escribiendo en un campo, ⌘Z es de lo escrito. Hasta 500
  pasos por pestaña; al cerrarla, se pierden. Sin botones nuevos. Solo con el visor propio.
  Instalada el 22/12 a las 12:49 (1692 de 1692) y probada: «Todo funciona perfectamente». Sin probar a mano:
  deshacer notas, cuadros y mensajes, Edición › Deshacer con el ratón y ⌘Z escribiendo un comentario (a la
  prueba de la puerta 4).
- 22/12/2026, 0.53, la última de F4 («Sí, procede», 13:10): recortar con el visor propio, como el de Apple: con la
  herramienta Recortar, un recuadro, o lo seleccionado o una marca desde su menú, como imagen al portapapeles
  (3 píxeles por punto, sobre blanco, sin las marcas, derecha aunque la página vaya girada, hasta 40 Mpx, PNG y
  TIFF); lo recortado queda marcado y sale la tarjeta mientras la imagen siga en el portapapeles, con una
  miniatura. Y la lista de la puerta 4, punto por punto (VISOR.md §7b), con su prueba a mano (APP.md §21). Con
  el visto bueno del usuario tras esa prueba, F4 se da por acabada; luego, F5.
  Hecha en la nube (commit 8693afd) e instalada el 22/12 a las 13:52 (1699 de 1699, a la primera). Queda la prueba
  a mano de la puerta 4.
- 22/12/2026, VS Code (commit 8ac2eaa): el «host de extensiones» se cayó solo tres veces (12:57, 13:00 y 13:37) y con
  él las tandas de Claude Code y Revisar. Causa: LaTeX Workshop releía entero el 3.A.20 (1,2 MB) tras cada cambio de
  un agente, y su lector necesita más de 1,6 GB para ese tema (medido). Arreglo en TCEE.code-workspace: LaTeX
  Workshop no lee los temas (latex.watch.files.ignore) y sin git blame de VS Code. Pendiente, por decidir con el
  usuario: el temario tiene 61 712 objetos sueltos (1,6 GB) porque objects/maintenance.lock lleva atascado desde el
  8/11; desatascarlo dejaría a git recogerlos, pero su poda borraría los blobs que la autoría guarda sin commit si
  tienen más de dos semanas (habría que poner antes gc.pruneExpire=never). Y el Mac: 8 GB, 14 GB de intercambio y
  Spotlight (mds) con 10 GB tras 21 días sin reiniciar.
- 22/12/2026, puerta 4 superada: F4 hecha. Prueba a mano de APP.md §21 de 13:53 a 14:16 y visto bueno a las 16:11:
  «Todo funciona perfectamente», con cuatro retoques. Rehacer «parece tener más límites que deshacer»: es la regla
  del Mac (lo que se hace después de deshacer borra lo que se podía rehacer); explicado, el usuario: «no incorpores
  nada». Lo siguiente, F5, con las pestañas vaciadas a los 60 s (no 120: el usuario, 16:41).
- 22/12/2026, 0.54, los otros tres retoques («Que implementes YA, mediante Agente, los cuatro retoques propuestos»,
  16:41; la hizo un agente): el recorte como ⇧⌘4 (al soltar, el recuadro se va; la tarjeta, 5 s y sin irse con el
  puntero encima; ya no se mira el portapapeles); el PDF que cambia otro programa (Acrobat, Vista Previa) se recarga
  solo, sin preguntar, en el mismo sitio y sin perder las marcas sin guardar, que ganan marca a marca, como un merge
  de git en el que se queda lo de la Mesa (el usuario: «No salte cada dos por tres» y «No se pierdan las cosas No
  guardadas»: solo cuando el fichero lleva 1 s sin cambiar, está completo y PDFium lo abre; lo que guarda la Mesa no
  cuenta; VISOR.md §7b, «Recargar (0.54)»); y fuera la pestaña Mensajes del panel lateral (la bandeja, en el panel del
  Agente del editor hasta decidir su sitio). Hecha en la nube (commit 902b77b), por instalar, sin prueba fija.
- 22/12/2026, la 0.54 instalada a las 17:47, a la primera (1715 de 1715).
- 22/12/2026, 0.55, F5 («Que ejecutes F5 … Pestañas vacías a los 60 segundos, no 120 s. Hazlo todo automático»,
  16:41; la hizo un agente): la Mesa, solo con el visor propio. Fuera el visor de Apple (PDFKit; MesaMac se queda con
  el aviso a la página, el panel de abrir, el portapapeles y el guardado) y el lienzo de antes, con su elección en
  Ajustes › Mesa, que ahora solo explica; fuera todo lo de prueba (las líneas de medida de mesa.log, el modo de
  medida, el menú Pruebas, la prueba fija y su paso del instalador); las pestañas que no se ven se vacían a los 60 s.
  Sin PDFium, la Mesa dice que no puede abrir PDF. PruebaFija.swift y MedidaApartada.swift quedan vacíos (en el Mac
  no se puede borrar; VISOR.md §3). T = 1673 (sin PDFium, 1314). Las pruebas al instalar se quedan, a falta de
  preguntárselo al usuario. Hecha en la nube (commit e9b94ba), por instalar.
- 22/12/2026, dos pestañas nuevas en el documento del Plan, las dos pendientes del visto bueno del usuario:
  «Guardado del Editor» (guardar el Editor sin pérdidas: fusión a tres bandas por palabras, guardar con intercambio
  atómico RENAME_SWAP y comprobación, versiones recordadas; prototipo y simulación de 10.000 historias con 0
  pérdidas, copia en /mnt/user-data/outputs/prototipo-guardado, que entra en el repositorio con E1) y «F6: iPad»
  (subpestaña de «Visor propio»: orden, lo que hace el usuario, cuatro decisiones F6-1 a F6-4, versiones 0.56–0.61 y
  puerta 6; probado que PDFium no debe guardar marcas, porque las escribe dentro de /Annots y MuPDF no las ve).
- 22/12/2026, la 0.55 instalada a las 18:21 (1673 de 1673) y probada por el usuario a las 18:23: «Todo funciona
  perfectamente». F5, hecha.
- 22/12/2026, 19:00, el usuario aprueba el guardado del Editor («Aprobado, ejecútalo con Agente si hace falta para
  empezar a trabajar sobre nuestra App»).
- 22/12/2026, 0.56 = E1, el guardado del Editor (la hizo un agente; APP.md §8, «Guardado»): guarda solo a los 1,5 s de
  dejar de escribir, con ⌘S, al cambiar o cerrar pestaña y al salir o recargar la app (si no puede, la app pregunta);
  lo que cambie fuera (Claude Code) se junta por palabras sin mover el cursor ni entrar en ⌘Z; choques en una lista
  («Usar la del agente», «Descartar»); intercambio atómico (renamex_np con RENAME_SWAP) y lo apartado, comprobado;
  firma de autoría como el panel (origen app). guardado.js, Visor/GuardarTemas.swift y TemasEditor (TCEE.swift);
  ~/.tcee/editor.log, solo con cuentas. Pruebas: 10.000 historias al azar, 0 con pérdidas; ver_guardado.js; y
  PruebasGuardar.swift: T = 1715 (sin PDFium, 1356), contado a mano. Hecha en la nube (commit bd1e194), por instalar.
- 22/12/2026, la 0.56 instalada a las 20:06 (1715 de 1715). A las 20:18, al probarla, el usuario: «Hay un problema grave
  con la APP, la pestaña de Editor, no sé porque se están ejecutando comandos de selección entera de forma automática»,
  con un vídeo de 74 s. Nada se perdió (los guardados de las 20:19 devolvieron 3.B.9 a como estaba a las 20:09).
- 22/12/2026, 0.56.1: arrastrar para seleccionar y notas de color (APP.md §8). Los botones de «Notas de color» ya no
  seleccionan la nota (cursor al principio y la nota iluminada un momento): seleccionada, lo primero que se escribiera la
  sustituía y se guardaba. El arrastre para seleccionar del editor de LaTeX (CodeMirror), que en el vídeo seguía al
  puntero y desplazaba el texto con el botón suelto, se acaba con cualquier señal de botón suelto; lo que se acaba así va a
  editor.log, solo con cuentas, como pista si vuelve a pasar. Preguntar al Mac por el botón cada medio segundo, que se llegó
  a hacer, lo dejó el usuario para si vuelve a pasar (23:34: «Esto creo que es excesivo por ahora»). Solo la página: sin
  instalar. Commit f4d894c, encima de la sincronización de las 20:08.
- 22/12/2026, 23:44, el usuario prueba la 0.56.1: «Ha vuelto a pasar», con otro vídeo; en editor.log, ningún arrastre
  acabado solo. «Creo que es un fallo de coordinación entre los clicks del cursor dentro del entorno de la misma APP.»
- 23/12/2026, 0.56.2: el clic que vuelve al editor (APP.md §8). Con el editor sin el foco (tras pulsar el botón de los
  agentes o el índice), un solo clic en el texto hacía saltar lo que se ve a la selección de antes y dejaba seleccionado
  todo lo que iba de allí a donde se pulsó: al poner el foco, WebKit 26 desplaza el editor aunque se le pida que no, y
  CodeMirror mide el clic antes y después del salto; su arreglo para Safari 26 depende del «Version/» del agente de
  usuario, que WKWebView no lleva. Ahora el foco se pone antes, devolviendo lo desplazado. Solo la página (commit 57c3e39).
- 22–23/12/2026, 0.57 = la primera de F6, el iPad (la hizo un agente; VISOR.md §1, §2 y §10b): MuPDF en C guarda las
  marcas de la Mesa en vez de Python, con la biblioteca que trae PyMuPDF (MuPDF 1.26.10, de PyMuPDF 1.26.5) y no fabricado
  desde sus fuentes (el mismo motor que mesa_guardar.py, nada que descargar; lo estático, en la 0.58, para el iPad). La
  herramienta tcee-guardar (app/mac/MuPDF) la fabrica el instalador y solo la aprueba si guarda igual que Python (paso 5,
  scripts/instalar_mupdf.sh); si no, o si ella lo pide («usar-python»: las marcas de otros programas), Python. El núcleo
  del visor, 20 ficheros sin AppKit (sintaxis_swift.py --nucleo). En la nube, los dos caminos iguales (24 de 24; con el
  corpus, 89 de 89). Hallazgo: con PyMuPDF 1.26.5 las notas quedan de 18 × 18 y no de 20 × 20, por los dos caminos; se
  decide en la 0.58. T = 1723 (sin PDFium, 1364), contado a mano. Rehecha encima de la 0.56.2 (commit 2d352a6), por
  instalar; el usuario, 23:49: «Implementa ya los cambios para poder verificar que funciona».
- 23/12/2026, 09:44, el usuario instala la 0.57, la primera vez con el compilador de Xcode 27.3 (Swift 6.4.4): no se
  instala nada, por una prueba (1722 de 1723; sin PDFium, 1363 de 1364): la lectura de la aprobación de la herramienta en
  C no cortaba los renglones «\r\n», que en Swift son una sola letra. El usuario: «Error». Cuatro avisos nuevos de
  Swift 6.4 en MesaLectura.swift (#ImplicitStrongCapture), que no impiden nada (VISOR.md §11).
- 23/12/2026, 0.57.1: los renglones, con isNewline, en GuardarMarcas.leerAprobacion y en Marcas.letra(deDA:), el otro sitio
  con el mismo descuido, con una prueba más (T = 1724; sin PDFium, 1365). Commit f4f2434, por instalar.
- 23/12/2026, 10:02, la 0.57.1 instalada (1724 de 1724; MuPDF en C: sí, 19 de 19 iguales por los dos caminos) y probada
  a las 10:04 con las pruebas de la 0.56.2 y de la 0.57: «Todo bien» (en mesa.log, cuatro guardados con MuPDF en C; en
  editor.log, cinco saltos evitados al volver al editor y «WebKit 605, sin «Version/»»: la causa de la 0.56.2, confirmada).
  El usuario: «Hay algunos problemas con la interacción entre pestañas al pulsar delete (teclado). Saltaba de una pestaña a
  otra inesperadamente.» El agente de la 0.58 lo paró el usuario hacia las 10:10, sin informe; lo que dejó, sin integrar,
  en su copia de la nube.
- 23/12/2026, 0.57.2: ⌫ fuera de un campo de texto ya no cambia de sección. WKWebView, en el Mac, vuelve atrás con ⌫ si la
  página no la usa, y la Mesa solo la usa con una marca elegida (mover una nota no la elige): ⌫ llevaba al Editor. app.js
  la para fuera de los campos de texto (APP.md §6). Solo la página. Commit 3533dcb.
- 23/12/2026, 10:30, el usuario, con un vídeo: «Otro problema que veo con el Editor actual y habría que arreglar: Al
  seleccionar el texto, su disposición se reconfigura, no sé por qué, y modifica su posición.» En LaTeX, una selección
  enseñaba el LaTeX de todas las fórmulas que tocaba ($p^{a}$ y $p^{w}$ en 3.B.9) y el párrafo se rehacía bajo el ratón.
  Sobre la 0.57.2: «Exacto, tiene que ser esto.»
- 23/12/2026, 0.57.3: seleccionar ya no mueve el texto. Solo enseña el LaTeX de la fórmula que toca el ancla de la selección
  o tiene dentro su otro extremo; las que cubre enteras siguen dibujadas (APP.md §8). Solo la página. Commit 9f4c91c.
- 23/12/2026, 10:44, el usuario: «Bien. Aplícalas» (quitar los avisos del compilador nuevo y que una nota movida quede
  elegida) y, sobre la 0.58: «Sí, retoma la labor». 10:47, con un vídeo: «Que footnote se autocomplete, al presionar enter o
  tab, como en VS Code. Que al autocompletarse, salte directamente a la parte de edición del footnote correspondiente.
  ¿Puedes hacerlo rápido?» 10:51, con una captura: «que al abrirse el editor de footnote el número se siga viendo».
- 23/12/2026, 0.57.4: sin los cuatro avisos de Swift 6.4 en MesaLectura.swift ([weak self] también en los cierres de
  fuera). Por instalar. Commit 1988d19.
- 23/12/2026, 0.57.5: en la Mesa, la nota o el cuadro movidos quedan elegidos (⌫ los borra). Solo la página. Commit 6eeeb3f.
- 23/12/2026, 0.57.6: en el Editor, \fo e Intro o Tab escriben la nota al pie y el cursor salta a su texto en el margen; su
  número se sigue viendo; y lo escrito en el margen ya no deja espacios sueltos al final. Solo la página. Commit fcc5aaf.
- 23/12/2026, 0.58 = la segunda de F6: la app del iPad, en el simulador (VISOR.md §13). La empezó un agente a las 00:03, el
  usuario lo paró hacia las 10:10 sin informe, y la terminó Claude encima de la 0.57.6: app/ipad (UIKit, con el núcleo del
  visor tal cual), scripts/instalar_ipad.sh (tarea nueva «Probar la app en el simulador de iPad»: swiftc para el simulador,
  PDFium del simulador de la versión del Mac, que se descarga la primera vez con el visto bueno del usuario, y un iPad del
  simulador con cuatro PDF de temas) y app/pruebas/ipad.sh (26 de 26). Nunca compilada. Commit 036ab55.
- 23/12/2026, la 0.58, probada: compiló a la primera en el Mac (11:15; dos avisos de Swift) y a las 11:25, con el iPad en
  Device Hub abierto a mano: «Todo bien» (dos PDF, zoom de 1,65 a 5,33, cerrar y otra pestaña, sin fallos).
- 23/12/2026, 0.58.1: Xcode 27 ya no trae la app Simulator (la sustituye Device Hub): la tarea del iPad abre Device Hub con el
  iPad a la vista; la suma de la biblioteca de PDFium del simulador, fijada; sin los dos avisos. Commit 3c91b27.
- 23/12/2026, 0.58.2: las notas para Claude pasan a comentario, `%> nota` y `%>> instrucción` … `%<<` (ESCRITURA.md, «Notas
  para Claude»; GUIA_TEMAS.md §7, §8.3 y §8.4): LaTeX no las ve, así que no cambian el PDF ni impiden compilar. El usuario
  (11:07, con un vídeo: la nota magenta larga de 3.B.9 se cortaba en una nota al pie) pidió una solución de fondo; aprobó la
  propuesta a las 11:33 («Ejecuta este orden de trabajo mediante agentes…», con el mismo ⌃C de siempre). Núcleo común en
  extension/notasClaude.js (82 comprobaciones, 37 con TeX de verdad: mismo DVI con la nota y sin ella); en la app y en el panel
  (0.58.2), el pintado, ⌃C, Intro y el recuento; el pintado de las notas antiguas, entero; ⇧⌘→ en el margen de las notas al pie,
  como en el editor. Las rojas siguen en \textcolor (salen en el PDF). La conversión de las 205 notas magenta de 21 temas,
  preparada (scripts/notas_claude_migrar.js) y pendiente del visto bueno del usuario a su vista previa. Commit c5d1f35.
- 23/12/2026, la 0.58.2, probada a medias: ⇧⌘→ en las notas al pie y las fórmulas, «Esto funciona perfecto» (14:41); el
  formato de las notas, no (14:40): «me gustaría que la marca estuviese al principio y al final de la marca, no por cada
  línea… no quiero cambiar mi tipo de escritura ni la forma de visualización». La conversión de la 0.58.2 no se aplicó.
- 23/12/2026, 0.58.3: las notas para el agente pasan a `\agente{…}` (ESCRITURA.md, «Notas para el agente»; GUIA_TEMAS.md
  §7, §8.3 y §8.4), una marca al principio y su } al final, con lo que haga falta dentro. El usuario eligió el nombre y que no
  salga en el PDF; cada tema la define en su preámbulo, `\newcommand{\agente}[1]{}`, tras las órdenes de las imágenes (también
  a petición suya). Núcleo común reescrito en extension/notasClaude.js (lee como TeX; 114 comprobaciones, 33 con TeX de
  verdad); en la app y en el panel (0.58.3), el pintado entero, ⌃C, el % que pasa a \% y los avisos (sin cerrar; con párrafos
  dentro de \textbf o un título). Con su visto bueno a la vista previa: la definición en los 146 temas, las 216 notas
  antiguas de 24 temas a `\agente{` (14 daban error al compilar por tener párrafos) y la } que faltaba en la línea 959 de
  3.A.34 (no compilaba desde el 6/10). Lo de dentro de las notas ya no sale en el PDF (unos 470 renglones; dos
  subsecciones de 3.A.39 y un apartado de 3.B.19). Commit 6695592.
- 23/12/2026, 0.59 (F6): en la app del iPad del simulador, seleccionar (mantener pulsado, doble y triple toque, asas, la
  regla de columnas), copiar (el menú del sistema y ⌘C, con la regla de la Mesa), los enlaces (internos con «Volver a la
  página N» y vista previa; las webs preguntan) y buscar (la lupa y ⌘F, sin tildes). La hizo un agente sin compilador: la
  primera fabricación es la de la tarea. El doble toque sobre el texto ya no acerca: elige la palabra. Commit a40a9e2.
- 23/12/2026, la 0.59, probada (18:48: «He hecho todas las pruebas, todo perfecto»). A la vez, un agente acabó lo de las
  notas para el agente en 3.A.19 (el bloque del preámbulo; sus notas antiguas ya las había quitado otra sesión) y cerró 7
  llaves sueltas, un carácter cada una: 3.A.28, 3.B.18, 3.B.44, 4.B.7, 4.B.11, 4.B.15 y 4.B.25 (este no compilaba desde
  el 6/10). Vistos y sin tocar: un enlace con % en una nota al pie de 3.B.18 y \textcolor con párrafos en 3.B.44 y 4.B.15.
- 23/12/2026, 0.60 (F6): las marcas en la app del iPad del simulador: con lo seleccionado, Resaltar, Subrayar y Tachar en el
  menú; un toque en una marca, su color, su comentario y Borrar; se guardan solas en el mismo PDF al dejar la pestaña, al
  cerrarla y al pasar la app al fondo, y con ⌘S, como Acrobat (decisión del usuario). Guarda MuPDF 1.26.10 dentro de la
  app, fabricado desde sus fuentes por la tarea (scripts/instalar_mupdf_ios.sh; la descarga de mupdf.com, con su visto
  bueno del 23/12) y probado antes en el Mac contra Python. La partió en dos: la paleta, las notas, los cuadros de texto y
  deshacer, en la 0.60.1. Escrita sin compilador: la primera fabricación es la de la tarea. Commit add594d.
- 24/12/2026, la 0.60, probada (00:45: «Todo perfecto»). A la 01:06, el usuario: seguir con la cuenta gratuita de Apple
  («Después implementaremos iCloud en la propia App»); hacer de noche, sin preguntas, la 0.60.1 y, partida en dos, la 0.61
  (el iPad de verdad y el Pencil) y la 0.61.1 (iCloud, con copias de prueba como en el Mac), para instalarlas una a una
  tras probar cada una; que el Mac guarde ya en el PDF original, sin copias, y quitar las copias de prueba; y proponer una
  estética del iPad lo más parecida posible a la del Mac.
- 24/12/2026, 0.60.1 (F6): en la app del iPad, la paleta de la Mesa (Seleccionar, Comentario, Resaltador con su menú y
  Texto, y deshacer y rehacer); la herramienta primero (con el Resaltador o el Comentario, un dedo marca y dos desplazan);
  notas, cuadros de texto escritos encima de la página, moverlos y ensanchar un cuadro; deshacer y rehacer por pestaña,
  también tras guardar (⌘Z, ⇧⌘Z, el menú Edición, tres dedos y la paleta). Escrita sin compilador: la primera fabricación
  es la de la tarea. Commit 6d75c56.
- 24/12/2026, 0.60.2: la Mesa del Mac guarda en el mismo PDF, como Acrobat (decisión del usuario: «que se guarde
  directamente sobre el original ahora»), por una copia de trabajo que lo sustituye de una vez si sale bien y está entera
  (como el iPad); ya no hace copias «(copia Mesa)». Las que quedaban, a la Papelera al instalar, una vez y diciendo cuáles
  (scripts/papelera_copias_mesa.sh). Hay que reinstalar la app del Mac. Commits be997b5, 2ef5dab y c0b58c2.
- 24/12/2026, 0.61: el iPad de verdad, con la cuenta gratuita (el usuario: «Continuamos gratuita por ahora. Después
  implementaremos iCloud en la propia App»): la tarea «Instalar la app en el iPad» (scripts/instalar_ipad_dispositivo.sh)
  la fabrica, la firma con el equipo personal de Xcode (app/ipad/firma), la instala y la abre; PDFium del iPad, solo con
  «s» en la terminal. Y el lápiz (app/ipad/LapizTactil.swift): el Apple Pencil escribe en la página y lo escrito se guarda
  como anotaciones Ink (el tipo «trazo» de guardar.c y mesa_guardar.py); apretar el Pencil Pro y su doble toque, según
  Ajustes › Apple Pencil. La 0.61 de antes, partida en dos: los PDF de iCloud, en la 0.61.1. Hallazgo: en páginas giradas
  con la caja fuera de (0, 0), todas las marcas se guardan corridas (lo hace PyMuPDF); sin cambiar, lo decide el usuario.

- **App TCEE** (6/12/2026): pendiente de que el usuario la instale y la pruebe en el Mac (WebKit real y compilación de Swift no se
  pueden comprobar en la nube; si falla, leer `app/.instalacion.log`). Después, lo que diga al probarlo y las pantallas que vaya pidiendo (`APP.md` §10).
  La 0.2.0 (audios del cante, puente y EventKit) se escribió sin compilador: comprobar en el registro que compila y, en el Mac, que el
  permiso del Calendario se pide, que se crea el calendario «TCEE» en iCloud, que se ven las citas y que el audio del cante suena.
  Comprobado por el usuario: la 0.2.0 compiló y todo funcionó («Todo perfecto»). La 0.3.0 se escribió también sin compilador:
  comprobar en el registro que compila y, en el Mac, la lista de calendarios, ⌥S y el panel de abrir de *Adjuntar audio*.
  La 0.4.0 (git: estado, GitHub, historial, *Sincronizar*; *TCEE › Ajustes…*) también sin compilador: comprobar en el registro que
  compila y, en el Mac, que el punto de GitHub sale con color (si sale en rojo «GitHub no te reconoce», la sesión de GitHub no está en el
  llavero fuera de VS Code: `APP.md` §15), que *Sincronizar* da el mismo informe que la tarea y que el historial de un tema se abre.
  Comprobado por el usuario el 7/12/2026: la 0.4 compiló y funciona («Todo parece funcionar bien»).
  La 0.5.0 (cuenta de GitHub nativa) compiló a la primera (registro del 7/12/2026, 14:31). El usuario registró la *OAuth App*
  «TCEE» y su *Client ID* está en `main/config/github.json`. El usuario vinculó la cuenta con éxito el 7/12/2026 (Ajustes ›
  General › *Vincular cuenta*); macOS preguntará por el llavero tras cada reinstalación (*Permitir siempre*).
  La 0.6.0 (forma de onda del cante, clase `OndaAudio` con AVFoundation) se escribió sin compilador y compiló a la primera
  (registro del 7/12/2026, 16:51); el usuario la probó: «todo funciona perfectamente hasta ahora».
  La 0.7.0 (op `menuAtajos`: el atajo de *Ajustes…*, el menú lateral y *Recargar* lo pone la página) se escribió sin compilador:
  comprobar en el registro que compila y, en el Mac, que al cambiar en la ventana de atajos el del menú lateral o el de Ajustes, el
  menú de la app enseña el nuevo y el viejo deja de hacer nada; y que ⌃Tab, ⌥S, ⌘, y los del editor siguen como antes.
  Lo que falta del traslado gráfico y qué se hace de ello (decisión del 7/12/2026): `APP.md` §10.
  Primera instalación (6/12/2026): un fichero de unas herramientas de Apple de 2023 chocaba con las actuales (apartado) y el script
  no pasaba el SDK al compilador (corregido; `APP.md` §4). El usuario reinstaló además las herramientas, limpias (Swift 6.3.3,
  SDK 26.5). Pendiente: comprobar en el registro que la app sale a la primera con el SDK 26.5. En el planteamiento (documento «Aplicación propia para la oposición
  TCEE: planteamiento») el usuario pidió además que Claude averigüe qué usa de verdad de VS Code y de LaTeX Workshop.
0. **Panel TCEE, Revisar** (v0.54, 13/11/2026; ajustes de la v0.55 tras la primera prueba: suavidad, arriba con arriba, modos y atenuado):
   pendiente de que el usuario pruebe la v0.55 en el Mac (`REVISAR.md`).
   Lo que no se ha podido simular: la ventana aparte real y el desplazamiento del editor de VS Code (registro en *Salida › Panel TCEE: Revisar*).
1. **Cante**: la pestaña de práctica está hecha (v0.13, sin probar aún en el Mac del usuario). Ideas siguientes en `CANTE.md`, apartado 6;
   registrar el cante con la preparadora sigue por definir.
2. **4º ejercicio**:
   - falta su programa (crear `config/programa_4.json` siguiendo `CALENDARIO.md`, apartado 12);
   - el 4 de octubre de 2026 el usuario añadió 4.A.1 a 4.A.30 y 4.B.1, 4.B.2 y 4.B.4 a 4.B.6 como esqueletos (145 carpetas en total);
     **4.A.11 es una copia exacta de 4.A.1** (mismo título «Fuentes Estadísticas españolas»): preguntar al usuario;
   - cuando tengan desarrollos, rehacer `analisis/desarrollos.json` para que entren en Relaciones.
3. **Posibles errores en los desarrollos de modelos** (`analisis/armonizacion.json`): 76 confirmados por verificación independiente
   y 1 dudoso, en 38 temas. Se ven en la pestaña Relaciones con enlace a la línea. No corregir ningún tema sin enseñar antes el cambio
   al usuario y esperar su visto bueno; tras corregir, actualizar los informes (`RELACIONES.md`, apartado 4).
4. **Limpieza de Markdown y OCR pegados**: hay unas 986 etiquetas `[Seguro]/[Probable]/[Suposición]` en 14 temas, `**` en 9, `�` en 35 y `#` sueltos en 20. Hay que enseñar los cambios al usuario antes de aplicarlos.
5. **Temas que no generan PDF**: 3.A.9, 3.B.13, 3.B.18, 3.B.43, 4.B.15 y 4.B.25 (ver `ESTADO_COMPILACION.md`).
6. **Imágenes referenciadas que faltan** (probablemente solo estaban en Overleaf). La ventanita de imágenes (v0.25) lo explica al pasar el ratón; lista completa en `FORMULAS.md`, apartado «Imágenes»:
   - están en otro tema: FlowANDstock.png de 3.A.24 y MGS_CI.png de 3.A.35 (en 3.A.29); IndicePrecios_DIXIT_STIGLITZ.png de 3.B.6 (en 3.A.18);
   - otra extensión: 3.B.26 Fig6.png (existe Fig6.jpeg);
   - no están en ningún sitio: 3.A.11 Esquema_TiempoProduccion.png; 3.A.29 ACFyPACF, Equilibrio_MF, JuegosRepetidos_Dilema y ProcesoEstacionario; 3.A.30 CuentaFinanciera.png;
   - órdenes con errata (la imagen no sale): 3.B.15 `\imeganfit` y `\imagenit`, 3.B.18 `\imagefit`, 4.B.10 `\imagenfi`;
   - fórmulas con errata (v0.24): 3.A.13:789 `\rigt.`, 3.A.20:794 `\\[0.5m]`.
7. Erratas de color que no compilan: `\textcolor{yellos}` (3), `\textcolor{redç}` (1) y 3 `\textcolor{\textbf{…}` sin color.
8. Revisar con el usuario las semanas más débiles de la propuesta de la 2ª vuelta (`progreso/calendarios/propuesta-2a-vuelta-3.json`), por ejemplo las semanas 5 y 18.
9. La carpeta `~/TCEE/_antiguos` del Mac se puede borrar cuando el usuario quiera.
10. ~~**Idiomas · diccionario de inglés incompleto**~~ HECHO el 8/10/2026 (v0.41; ver IDIOMAS.md, «Panel en la lengua estudiada»). Texto anterior: Cobertura medida el 7/10/2026 con las listas de frecuencia de
    EFLLex/FLELex (palabras más frecuentes que tienen entrada):
    - inglés (30.937 entradas, solo Wikcionario en español): 98,4 % de las 1.000 más frecuentes, 97,0 % de 3.000, 88,7 % de 6.000, 73,4 % de 12.000;
      faltan, por ejemplo, surprised, pleased, local, stare, angrily;
    - francés (64.310 entradas): 99,8 % / 99,7 % / 99,7 % / 99,4 %.
    Solución acordada: descargar `kaikki.org/dictionary/Spanish/kaikki.org-dictionary-Spanish.jsonl` (1,0 GB, palabras españolas con
    traducción al inglés del Wiktionary en inglés), invertirlo y regenerar `en/diccionario.json` con `scripts/idiomas/diccionario.py`
    (hay que ampliarlo para leer ese fichero). `es-extract.jsonl.gz` ya está guardado en `TCEE/.fuentes-idiomas/wiktionary/`.
    Descargar con el navegador integrado (permiso del usuario) y procesar en la máquina virtual del Mac en pasos de menos de 3 minutos.
11. **Idiomas · búsqueda «por significado» deficiente** («subida general de precios» no da inflation). Opciones planteadas al usuario
    (de más a menos intensivas) en la conversación del 7/10/2026; resumen en `IDIOMAS.md`, apartado «Búsqueda por significado: opciones».
12. **Idiomas · fases 2–3 (v0.37)**: hechas el 7/10/2026 sin probar en el Mac. Al probar: instalar herramientas (botón en Ajustes de
    Idiomas), comprobar voces, micrófono, tiempos y calidad del modelo `qwen2.5:3b`. Detalle y pendientes en `IDIOMAS.md`, «Fases 2–3».
    La fase 4 (medios de suscripción) sigue pendiente.
