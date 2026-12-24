# VISOR.md: memoria técnica del visor propio de la Mesa (PDFium)

Para agentes. Recoge qué hay, dónde está, por qué, qué no se puede romper, cómo se prueba y qué se ha aprendido. No es una
guía para el usuario: lo que él prueba o aprueba va en `APP.md` §21 («Por comprobar») y en el documento del Plan (pestaña
«Visor propio», con fases, puertas y estado). Se actualiza en el mismo commit que el código que describe.

## 1. Estado (11/12/2026)

- **F3, selección y copia: plan de versiones** (aprobado por el usuario el 11/12/2026 a las 15:45, «vamos»; cambiado a las
  22:37, «Genial. Vamos.», para adelantar el desplazamiento al borde; decisiones de F3 en §7). Una cosa por versión, así que
  más de las 1–2 que preveía el Plan: 0.40, seleccionar arrastrando (regla v0), pintado partido en los huecos, sin copiar;
  0.41, columnas (decisión 6); 0.42, desplazar al llegar al borde arrastrando, cada vez más rápido (antes, mirar cómo
  aceleran otros visores: por el tiempo en el borde o por lo que se pasa de él); 0.43, ⌘C con los renglones juntos y las
  palabras partidas unidas sin guion; 0.44, cabeceras, números de página y pies fuera al copiar entre páginas (opción C),
  notas al pie al final y el ajuste para copiarlo todo; 0.45, doble y triple clic y ⇧ + clic; 0.46, enlaces. Puerta 3:
  pruebas de selección al 100 % y su visto bueno con sus facturas. Cambiado otra vez el 14/12/2026 a las 09:13 («Vamos»):
  tras la 0.42, una versión para quitar los atascos del lienzo por capas (§9, «Resultado de la 0.41»), así que copiar pasa
  a la 0.44, cabeceras y notas a la 0.45, los clics a la 0.46 y los enlaces a la 0.47. El 14/12 a las 23:06, sin el ajuste
  para copiarlo todo («No hace falta esto»); las notas al pie, en una 0.45.1. El 15/12 a las 00:01 («Sí»), tras probar
  la 0.45 con el libro escaneado: la 0.45.1 hace la regla de cabeceras más tolerante y las notas al pie pasan a la 0.45.2.
- **20/12/2026, puerta 3 superada: F3 hecha** (12:30, el usuario: «Ya está probado. Todo funciona perfectamente»): las
  pruebas de selección al 100 % (en la instalación de la 0.47, 44 de 44, y copiar, 27 de 27) y su visto bueno seleccionando
  en una factura de una página (`mesa.log`, 12:28–12:30: 9 selecciones, varias con ⇧+clic). Copiar de una factura no lo
  ha probado nadie [Seguro]: los casos del corpus no llevan «copia» en las facturas (sus datos) y en `mesa.log` no hay
  ninguna `lectura copiar` de una factura; queda para la primera prueba de F4. En el Plan, F2 y F3, «Hecha» (F2 seguía
  «En marcha» desde la puerta 2). Lo siguiente, F4 (marcas): su puerta es la lista de paridad con la Mesa de APP.md §21,
  que aún no existe; se hace al empezar F4.
- **20/12/2026, la prueba fija, solo cuando se pide** (el usuario: «si no es imprescindible, desactiva la función
  automática, lo llamaremos cuando lo creamos conveniente»): el instalador ya no la deja pendiente tras cada instalación;
  solo si antes se dejó `~/.tcee/visor/prueba-fija-tras-instalar` (Claude, por el puente, antes de una versión que toque el
  dibujo, la memoria o el lienzo: F4 y F5), y entonces quita la petición. A mano, Pruebas › Prueba fija del visor. La app no
  cambia (sigue mirando `prueba-fija-pendiente` al abrirse). `app/pruebas/instalador.sh`: 12 casos (nuevo: pedida).
  Razón [Probable]: de la 0.40 a la 0.47, F3 no ha tocado el dibujo salvo la 0.43.x, y las últimas pruebas dan 0 atascos y la
  misma memoria (0.47: válida, 0 atascos, 0 vueltas de más de un fotograma, en uso máx 401 MB, como la 0.46).
- **F4, marcas: plan de versiones** (aprobado por el usuario el 20/12/2026 a las 16:50, «Sí, vamos con 0.48, adelante»,
  con sus cambios; §7b, «Plan de F4»): 0.48, ver y elegir las marcas que ya hay; 0.49, resaltar, subrayar, tachar y los
  mensajes; 0.50, guardar, primero en copias; 0.51, notas y cuadros de texto; 0.52, deshacer y rehacer (nuevo: «Me gustaría
  que existiera»); 0.53, recortar, y la lista entera para la puerta 4. Cambios del usuario a la propuesta: todas las marcas
  con el dibujo de la Mesa («el visor no debe mostrar diferente un subrayado según su origen»; «Homogeneizar el dibujo, si
  se puede»), el rojo como cuarto color («La mesa también debe tener color rojo», 17:01), no se arregla el fallo del visor
  de Apple con Miniaturas («Vamos a eliminar la opción del Visor Apple al final»), las copias solo para probar («luego se
  guardará sobre el original, como todo el resto de visores») y el recuadro con ⌥, para más adelante si hace falta. Sí:
  el doble clic sobre una marca abre su comentario; el botón derecho, como el clic; sin la chincheta de Acrobat.
- **22/12/2026, puerta 4 superada: F4 hecha** (16:11, el usuario, tras la prueba a mano de APP.md §21, de 13:53 a 14:16:
  «Todo funciona perfectamente»; en `mesa.log` [Seguro]: el recorte a las 13:56, el PDF reabierto a las 14:00 tras moverle
  notas en Acrobat, deshacer a las 14:02 y la copia de una factura a las 14:06). Con cuatro retoques, que son la
  0.54: recortar como ⇧⌘4 (el recuadro se va al soltar y la tarjeta dura 5 s); el PDF cambiado en Acrobat no se veía hasta
  cerrar la pestaña y volver a abrirla (que se recargue solo); rehacer «parece tener más límites que deshacer», que es la
  regla del Mac (§2; el usuario, 16:41: «no incorpores nada»); y la pestaña Mensajes del panel lateral, fuera. En el Plan,
  F4, «Hecha». Lo siguiente, F5, con R3 a 60 s (no a 120: el usuario, 16:41).
- **22/12/2026, la 0.55 instalada a las 18:21 (1673 de 1673) y probada por el usuario a las 18:23** («Todo funciona
  perfectamente»): F5, hecha.
- **0.56, E1: el guardado del Editor** (22/12/2026; no es del visor: APP.md §8, «Guardado»; aprobado por el usuario a las 19:00).
  `Visor/GuardarTemas.swift` (`TemaDisco`, `FirmaAutoria`, `VigiaTema`, `RegistroEditor`) vive en Visor/ solo para que el
  instalador lo compile con las pruebas (`Pruebas/PruebasGuardar.swift`: el intercambio de dos ficheros de verdad, en el disco del
  Mac); no depende de TCEE.swift (I2) ni llama a PDFium (I1). El puente, ampliado (I4): `temaAbrir`, `temaGuardar`, `temaCerrar` y
  `editorAnotar` (clase `TemasEditor` en TCEE.swift); lo de la Mesa (§6) no cambia. Al salir o recargar, antes de la pregunta de
  la Mesa, el Editor guarda lo pendiente (`Delegado.guardarEditorAntes`). Pruebas: 42 más (§8): T = 1715; sin PDFium, 1356
  [Probable: contado a mano].
- **22/12/2026, la 0.56 instalada a las 20:06 (1715 de 1715)**. Al probarla, a las 20:18, el usuario vio en el Editor selecciones
  que se hacían solas (vídeo de 74 s): la 0.56.1.
- **0.56.1: arrastrar para seleccionar y notas de color** (22/12/2026; tampoco es del visor: APP.md §8, «Arrastrar para seleccionar
  y notas de color»). En la página: los botones de *Notas de color* ya no seleccionan la nota (cursor al principio y la nota
  iluminada 1,7 s) y el arrastre para seleccionar de CodeMirror se acaba con cualquier señal de botón suelto. Solo la página: la
  envoltura, la Mesa y las pruebas del instalador no cambian (T = 1715) y no hace falta instalar. Preguntar al Mac por el botón
  (una orden más del puente con `NSEvent.pressedMouseButtons`) se hizo y se quitó antes de trasladarla: el usuario lo dejó para si
  vuelve a pasar (23:34).
- **0.56.2: el clic que vuelve al editor** (23/12/2026; tampoco es del visor: APP.md §8). La 0.56.1 no lo arregló (el usuario,
  23:44: «Ha vuelto a pasar»). La causa [Seguro desde el 23/12, 10:04: `editor.log` dijo «WebKit 605, sin «Version/»» y evitó
  cinco saltos, de 3174 a 41060 px]: el primer clic con el editor sin el foco salta con WebKit 26, porque el
  arreglo de CodeMirror para Safari 26 se decide por el «Version/» del agente de usuario, que WKWebView no lleva. Solo la página
  (`latexcm.js`): el foco se pone antes que CodeMirror, devolviendo lo desplazado, y los saltos de esa pulsación se deshacen.
- **0.57, la primera de F6 (iPad): MuPDF en C guarda las marcas y el núcleo del visor, sin piezas del Mac** (23/12/2026, hecha el 22/12 y rehecha encima de la 0.56.2; el
  plan de F6, con sus cuatro decisiones F6-1 a F6-4, «De acuerdo» del usuario; F6 empezada; las versiones de F6, en el Plan:
  0.57 en el Mac, 0.58–0.60 con el simulador del iPad, 0.61–0.62 en el iPad). Trasladada a las 00:02. Al instalarla, el
  23/12 a las 09:44, no se instaló, por una prueba (1722 de 1723; sin PDFium, 1363 de 1364): la 0.57.1.
  - **Guardar con MuPDF en C** (§10b): `app/mac/MuPDF/guardar.c` hace lo mismo que `scripts/mesa_guardar.py` llamando a las
    mismas funciones de MuPDF que PyMuPDF 1.26.5, en el mismo orden: el mismo encargo, la misma respuesta y el mismo PDF
    (las seis clases; poner y quitar por /NM o por el id de respaldo; autor y fecha conservados al rehacer; al final del
    fichero y, si no se puede, entero en un temporal comprobado). Lo que no copia (redibujar las marcas de otros programas,
    encargos con datos raros, un fallo de MuPDF antes de guardar) lo contesta con «usar-python», sin haber escrito nada. La
    herramienta `tcee-guardar` (`principal.c`) la fabrica el instalador con la biblioteca que trae PyMuPDF (no se descarga
    nada; §2) y la aprueba solo si sale igual que Python (paso 5, `scripts/instalar_mupdf.sh`: `guardar_dos_caminos.py` con
    PDFium por `pruebas-visor --comparar-pdf`, y `prueba_mesa_guardar.py --c`); si no, la Mesa guarda con Python, como hasta
    ahora. La app la usa si está aprobada (`Visor/GuardarMarcas.swift`, en `MesaMac.ejecutarGuardado`) y, si pide Python,
    `mesa_guardar.py`; en `mesa.log`, una línea «guardar: con …» por guardado. I15 no cambia: de momento, la copia
    «(copia Mesa)». El puente no cambia (I4). Ni PDFium escribe marcas ni MuPDF dibuja (I1).
  - **El núcleo** (§3): 20 ficheros de Visor/ sin AppKit, que el proyecto del iPad (0.58) usará tal cual; lo del Mac que les
    quedaba, en `#if canImport(AppKit)` (las vistas de `Marcas.swift` y `Recorte.swift`, y `Recorte.preparar`) o
    `#if os(macOS)` (la carpeta de `LibrosEnDisco`). Lo comprueba `sintaxis_swift.py --nucleo`. Ningún fichero movido (en el
    Mac no se puede borrar).
  - Pruebas: 8 más, sin PDFium (`PruebasGuardarMarcas.swift`): T = 1723; sin PDFium, 1364 [Seguro: las contó el instalador
    el 23/12]. Al
    instalar, además, el paso 5 (no cuenta en T). En la nube (§8): los dos caminos, iguales en las 24 comprobaciones del PDF
    de prueba y en las 65 del corpus (13 PDF); la prueba de la 0.9–0.11, «Todo bien» por los dos.
  - Hallazgo, sin tocar [Seguro]: con PyMuPDF 1.26.5, el del Mac, las notas nuevas quedan de 18 × 18 y no de 20 × 20 (MuPDF
    1.26 encoge su /Rect un punto por lado; con PyMuPDF 2.2, en la nube, quedan de 20 × 20). Pasa igual por los dos caminos:
    `ida_vuelta_guardar.py` (0.51) falla esas dos comprobaciones con 1.26.5 y acierta con 2.2. En la Mesa apenas se nota
    [Probable: la dibuja con su icono, `IconoNota`, y el usuario no lo ha visto al probar la 0.51]; se decide en la 0.58, con
    MuPDF desde las fuentes.
- **0.57.1: los renglones de Windows** (23/12/2026). La primera instalación de la 0.57 (09:44, ya con el swiftc de Xcode
  27.3, Swift 6.4.4; §11) paró en una sola prueba, la de `GuardarMarcas.leerAprobacion`: en Swift, «\r\n» es una sola letra
  (Character), que no es ni «\n» ni «\r», así que separar renglones comparando cada letra con esas dos no corta ahí (§11,
  trampas). La aprobación que escribe `instalar_mupdf.sh` no lleva «\r\n» [Seguro: la escribe `printf` con «\n»], así que en
  el Mac no habría fallado: lo pedía la prueba. Arreglado con `isNewline` allí y en el otro sitio con el mismo descuido,
  `Marcas.letra(deDA:)` (el tamaño y el color de la letra de los cuadros de texto de otros programas, si su /DA corta
  renglones con «\r\n» o «\r»), con su prueba: T = 1724; sin PDFium, 1365. Nada más cambia. Instalada el 23/12 a las 10:02
  (1724 de 1724; MuPDF en C aprobado al primer intento: 19 de 19 iguales por los dos caminos, la C hizo 4 encargos y pasó 1 a
  Python, y la prueba de guardar, «Todo bien») y probada a las 10:04 (el usuario: «Todo bien»; en `mesa.log`, cuatro guardados
  «con MuPDF en C», con 0 a 4 marcas puestas y 1 a 3 quitadas cada uno).
- **0.57.2: ⌫ no cambia de sección** (23/12/2026; tampoco es del visor: APP.md §6). Al probar la 0.57.1, ⌫ en la Mesa saltaba a
  la sección de antes: WKWebView vuelve atrás con ⌫ si la página no la usa, y la Mesa solo la usa con una marca elegida (mover
  una nota no la elige). `app.js` la para fuera de los campos de texto. Solo la página: T no cambia y no hace falta instalar.
- **0.57.3: seleccionar no mueve el texto del Editor** (23/12/2026; tampoco es del visor: APP.md §8). En *LaTeX*, una selección
  enseñaba el LaTeX de todas las fórmulas que tocaba y el párrafo se rehacía bajo el ratón (vídeo del usuario, 10:29). Ahora solo
  la que toca su ancla o tiene dentro su otro extremo (`decorarMates` en `latexcm.js`). Solo la página: T no cambia.
- **0.57.4: sin los avisos de Swift 6.4** (23/12/2026; el usuario, 10:44: «Bien. Aplícalas»). Los cuatro #ImplicitStrongCapture
  de `MesaLectura.swift` (§11), fuera: `[weak self]` también en el cierre de fuera (`mirarFichero`, `recargar`, con el de en
  medio, y `reabrir`). El de fuera ya no retiene la Mesa mientras espera al disco o al motor; si la Mesa se fuera antes, el de
  dentro lo ve y cierra el documento recién abierto, como ya hacía. Nada más cambia: T = 1724. Por instalar.
- **0.57.5: la nota o el cuadro movidos quedan elegidos** (23/12/2026). La envoltura ya los dejaba con su contorno al soltarlos
  (`soltarMarca` no quita `elegida`), pero la página no lo sabía: solo `marcaPulsada` (un clic sin arrastrar) la ponía, así que
  ⌫ justo después de mover una nota no hacía nada (y hasta la 0.57.2, cambiaba de sección). Ahora `marcaMovida` también la
  elige, sin abrir su menú (como Acrobat): ⌫ la borra, ↩ la abre y Esc la suelta. Solo la página (`mesa.js`); el puente no
  cambia (I4). Prueba: `ver_mesa.js`, una comprobación más (Esc suelta lo movido).
- **0.57.6: notas al pie como en VS Code** (23/12/2026; tampoco es del visor: APP.md §8). En el Editor, `\fo` e Intro o Tab
  escriben la nota y el cursor salta a su texto en el margen; su número ya no lo tapa el recuadro; y lo escrito en el margen no
  deja espacios sueltos al final (`partirNota`). Solo la página: T no cambia.
- **0.58, la segunda de F6: la app del iPad, en el simulador** (23/12/2026; el usuario, con Xcode 27.3 y el simulador de
  iOS 27.3 ya instalados: «¿Podrías empezar a trabajar en el 0.58 de forma autónoma? Ya está todo instalado y habilitado»;
  lo de la 0.58 en el Plan, pestaña «F6: iPad»: abrir un PDF, desplazar y ampliar con el ratón y el trackpad como dedos,
  páginas nítidas y pestañas). La empezó un agente el 23/12 a las 00:03, con la 0.57 de base; el usuario lo paró hacia las
  10:10, sin informe y antes de su traslado, y a las 10:44 pidió retomarla («Sí, retoma la labor»): la terminó Claude, encima
  de la 0.57.6. Probada en el simulador el 23/12 a las 11:25 («Todo bien»; APP.md §21, «0.58»). Todo, en §13:
  - `app/ipad/` (UIKit, iPadOS 17 o posterior, con escenas: iOS 27 no abre una app de su SDK sin ellas): la lista de los PDF
    de sus Documentos, las pestañas, una UIScrollView con zoom y, dentro, el lienzo con una vista por página (como el lienzo
    por capas del Mac), nítidas con `Encaje` (I12), y los trozos del zoom alto; R1–R5 como en el Mac (R6 y R7 llegan con
    seleccionar y buscar, en la 0.59). El núcleo de `app/mac/Visor`, tal cual: su lista pasa a `app/ipad/nucleo.txt`, que
    leen el guion y `sintaxis_swift.py`. El Mac no cambia (solo `VERSION`): no hace falta reinstalarlo.
  - `scripts/instalar_ipad.sh` (tarea nueva, «Probar la app en el simulador de iPad»): la fabrica con `swiftc` para el
    simulador, sin proyecto de Xcode; enlaza PDFium para el simulador (`pdfium-ios-simulator-arm64.tgz`, la chromium/8193 del
    Mac, `app/ipad/pdfium.conf`; se descarga la primera vez, con el visto bueno del usuario); arma y firma TCEE.app; elige un
    iPad del simulador (o crea uno), lo arranca, instala la app, copia cuatro PDF de temas a sus Documentos y la abre; si se
    cae al abrirse, enseña lo que dijo. Registro en `app/.ipad.log`; el de la app, en `~/.tcee/ipad.log`.
  - Compilada en el Mac a la primera, el 23/12 a las 11:15: 0 errores y 2 avisos, quitados en la 0.58.1 (en la nube no hay
    swiftc). En la nube: la sintaxis y lo demás de `sintaxis_swift.py --ipad`
    (nada del Mac, nombres repetidos con el núcleo, las reglas copiadas de MesaLectura iguales, Info.plist) y el guion con un
    Mac simulado (`app/pruebas/ipad.sh`, 26 de 26; 11 fallos metidos a propósito, los 11 vistos).
  - Pasan a la 0.60, con las marcas: MuPDF desde sus fuentes para el iPad (§10b) y el hallazgo de las notas de 18 × 18.
- **0.58.1: el iPad, a la vista en Device Hub** (23/12/2026). En la prueba de la 0.58 (`~/.tcee/ipad.log`), dos PDF de 41 y
  71 páginas, nítidos a los 1,1 s y a los 80 ms de abrirse, con zoom de 1,65 a 5,33, cerrar y otra pestaña, sin fallos.
  Tres retoques, solo del guion y de la app del iPad (el Mac no cambia: no hace falta reinstalarlo):
  - Xcode 27 ya no trae la app Simulator: la sustituye Device Hub (§11). El guion la buscaba para enseñar el iPad y no salió
    ninguna ventana. Ahora abre la app Simulator del Xcode que se usa, si la trae (Xcode 26 o anterior), y si no, Device Hub
    con el iPad a la vista (`open devices://device/open?id=<UDID>`) o, si no entiende el enlace, por su identificador
    (`com.apple.dt.Devices`); al final, otra vez, para traerlo delante con la app ya abierta.
  - La suma de la biblioteca de PDFium del simulador, fijada en `app/ipad/pdfium.conf` (la que apuntó el guion al bajarlo);
    una biblioteca que no la cumpla se saca otra vez del paquete, sin descargar, y lo dice.
  - `[weak self]` también en el cierre de fuera de los dos `MotorPDFium.compartido.abrir` de `MesaTactil` (como en el Mac en
    la 0.57.4): sin los dos avisos de Swift 6.4.
  - Pruebas: `app/pruebas/ipad.sh`, 33 casos, siete nuevos (Device Hub, Xcode 26, ninguno de los dos y la suma fijada); con
    el guion y el `pdfium.conf` de la 0.58 fallan cinco.
- **0.58.2: notas para Claude en comentario** (23/12/2026; no es del visor: `ESCRITURA.md`, «Notas para Claude», y APP.md §8).
  Pasan a `%> nota` y `%>> instrucción` … `%<<`, con el núcleo común `extension/notasClaude.js` (82 comprobaciones, 37 con TeX de
  verdad) en la app y en el panel (0.58.2); además, el pintado de las notas antiguas, ⌘→ en el margen de las notas al pie y las
  fórmulas que se quedaban pintadas en su sitio viejo (`Formula.eq` con la firma del renglón). Solo la página y el panel: T no cambia.
- **0.58.3: notas para el agente, `\agente{…}`** (23/12/2026; no es del visor: `ESCRITURA.md`, «Notas para el agente», y APP.md
  §8). El usuario descartó las marcas por renglón de la 0.58.2 (14:40) y eligió `\agente{…}`, que no sale en el PDF.
  `extension/notasClaude.js`, reescrito: lee como TeX (comentarios, `\%`, `\verb`, la dirección de `\href`, las órdenes largas que
  define el tema), con 114 comprobaciones, 33 con TeX de verdad (el mismo DVI) y 4 errores que se avisan; en la app (`latexcm.js`,
  `latexhtml.js`, `escritura.js`, `latex.js`, `agente.js`) y en el panel 0.58.3 (`notasClaudeVista.js`, `extension.js`, `parser.js`,
  `progreso.js`), el pintado entero, ⌃C con `envolver`, el `%` que pasa a `\%` y los avisos; fuera lo de `%>`.
  `scripts/notas_claude_migrar.js`, rehecho: la definición en los 146 preámbulos y las 216 notas antiguas a `\agente{`;
  `compilar.sh` dice cuándo falla por una nota sin cerrar. Solo la página y el panel: T no cambia.
- **0.59, la tercera de F6: seleccionar, copiar, los enlaces y buscar en el iPad, en el simulador** (23/12/2026; el usuario:
  «ejecuta estos con un agente»; la hizo un agente, sin compilador: la primera fabricación de verdad será la de la tarea). Lo de
  la Mesa del Mac de F3 (0.40–0.47) y la búsqueda (0.29), con las reglas del núcleo tal cual y los gestos de iPadOS (§13,
  «Seleccionar, copiar, enlaces y buscar (0.59)»; decisiones en §2, filas «(0.59)»):
  - Seleccionar: mantener pulsado, la palabra y, sin soltar, por palabras (desplazando al llegar al borde, `AlBorde`); el doble
    toque, la palabra (fuera del texto, el zoom de la 0.58); el triple, el párrafo; dos asas que se arrastran, por letras, con
    la regla de columnas; un toque fuera, nada seleccionado. Pintado como en el Mac (el azul de las selecciones a 0,3; lo
    hallado, amarillo y naranja a 0,4), en dos capas del lienzo encima de las páginas; R6 (10 páginas de letras, en total).
  - Copiar: el menú de edición del sistema (`UIEditMenuInteraction`) con «Copiar», y ⌘C por Edición › Copiar del sistema
    (`copy(_:)`); el texto, el de `MesaLectura.textoDeSeleccion` copiado en `TextoTactil` (Copiar, Repetidos y Notas), al
    `UIPasteboard`.
  - Enlaces: un toque en un interno salta a su sitio, con «Volver a la página N» abajo a la izquierda, ⌘[ y ⌘] y ⌃⌘← y ⌃⌘→
    (`HistorialSaltos`); una web, preguntando antes de abrirla en Safari; mantener pulsado un interno, la vista previa de su
    destino (`DocumentoPDFium.recorte`), que un toque lleva allí.
  - Buscar: la lupa de la barra (o ⌘F) abre una barra de búsqueda con el número de hallazgos, anterior y siguiente (y ⌘G,
    ⇧⌘G); la búsqueda del núcleo, por tandas en la cola del motor, con R7 (el texto plegado de cada página, en su pestaña).
  - Registro (`~/.tcee/ipad.log`): líneas `lectura seleccionar`, `copiar` (las cuentas de `Copiar.linea`), `buscar` (cuántas
    letras tiene lo buscado y los hallazgos), `enlace`, `volver`, `adelante`, `vista previa` y `al borde`; nunca lo copiado ni
    lo buscado.
  - Ficheros: `app/ipad/TextoTactil.swift`, `SeleccionTactil.swift` y `BuscadorTactil.swift`, nuevos; `LecturaTactil.swift`,
    `MesaTactil.swift`, `PantallaPrincipal.swift` y `BarraPestanas.swift`, cambiados (§3). El núcleo no cambia (ni
    `nucleo.txt`) y el Mac tampoco (solo `VERSION`): no hace falta reinstalarlo; T no cambia.
  - Pruebas en la nube: `sintaxis_swift.py --ipad` (con la copia de `TextoTactil` comprobada: cuatro funciones y siete números;
    tres cambios metidos a propósito, los tres vistos), `--nucleo` y `--modulos`, 0 problemas; `app/pruebas/ipad.sh`, 33 de 33
    (el primer caso mira también lo que hay que probar en la 0.59: con el guion de la 0.58, falla); `instalador.sh`, 16 de 16.
  - Sin probar (no hay swiftc ni simulador en la nube): que compile, los gestos con el ratón de Device Hub, si Device Hub pasa
    ⌘C y ⌘F a la app, y el `override` de `find`, `findNext` y `findPrevious` [Probable: como el de `copy`, del mismo protocolo].
  - Trasladada al Mac el 23/12/2026 a las 16:09 y probada por el usuario a las 18:48: «He hecho todas las pruebas, todo
    perfecto».
- **0.60, la cuarta de F6: las marcas en el iPad, en el simulador** (23/12/2026; el usuario: «Vamos tu y yo con 0.60»; y, a
  sus tres preguntas de esa tarde: descargar las fuentes de MuPDF, «Sí, descárgalo»; partirla en dos, «Sí, en dos» (la
  paleta, las notas, los cuadros de texto y deshacer, en la 0.60.1); y guardar «Solo, al salir del documento o de la app»,
  como Acrobat; §2, filas «(0.60)»; §13, «Las marcas (0.60)»):
  - MuPDF para el iPad, desde sus fuentes (§10b): `scripts/instalar_mupdf_ios.sh`, que lanza la tarea del iPad, descarga una
    vez `mupdf-1.26.10-source.tar.gz` de mupdf.com (`app/ipad/mupdf.conf`, con su tamaño y su sha256) y lo comprueba, fabrica
    las bibliotecas estáticas para este Mac y para el simulador, prueba en el Mac la herramienta hecha con las del Mac (las
    dos pruebas de la 0.57: `guardar_dos_caminos.py`, con el `--sin-dibujo` nuevo, y `prueba_mesa_guardar.py`) y solo
    entonces deja para la app `guardar.o` y las dos bibliotecas, que `instalar_ipad.sh` enlaza con el módulo `CMuPDFGuardar`.
    Nunca para la tarea: sin MuPDF, la app se fabrica sin guardar y lo dice.
  - Hacer: con algo seleccionado, el menú de edición lleva Copiar, Resaltar, Subrayar y Tachar; el color, el del pincel (el
    último elegido; al principio, amarillo; tachar, siempre rojo).
  - Cambiar: un toque en una marca (si no hay un enlace debajo) la elige, con su contorno azul, y saca su menú: Color (los
    cuatro del pincel, en resaltados y subrayados), Comentar… (una hoja de iPadOS; con comentario, la marca lleva la señal del
    Mac al final) y Borrar. Notas: su texto y Borrar; mensajes para un agente, cuadros de texto y marcas de otros tipos: solo
    Borrar (lo que `guardar.c` no sabe guardar sin Python, el iPad no lo ofrece).
  - Pintar: el diario de la pestaña va al motor (`ponerDiario`); las páginas cambiadas suben de versión (lo pedido antes no
    vale) y, mientras llega lo nuevo, se ve la imagen de antes. Un documento reabierto (R3) recibe el diario antes de dibujar.
  - Guardar: solo, en el mismo PDF (en el simulador, las copias que pone la tarea), al pasar a otra pestaña, al volver a la
    lista, al cerrarla (si no se puede, pregunta: cerrarla sin guardar o dejarla abierta) y al pasar la app al fondo
    (`beginBackgroundTask`); también con ⌘S. En una copia, que sustituye al fichero de una vez si sale bien y parece entera;
    después, el documento se abre otra vez de él y sus marcas se vuelven a leer. Con algo sin guardar, la pestaña lleva « •».
  - La tarea ya no pisa los PDF de los Documentos del simulador con marcas guardadas por la app (`Library/tcee-copias.tsv`).
  - Ficheros: `app/ipad/MarcasTactil.swift` (lo puro de las marcas y `GuardadoTactil`), `ComentarioTactil.swift`,
    `app/ipad/mupdf.conf`, `scripts/instalar_mupdf_ios.sh` y `app/pruebas/mupdf_ios.sh`, nuevos; `MesaTactil.swift`,
    `LecturaTactil.swift`, `PantallaPrincipal.swift`, `BarraPestanas.swift`, `AppTCEE.swift`, `instalar_ipad.sh`,
    `app/pruebas/ipad.sh` y `scripts/visor/guardar_dos_caminos.py`, cambiados (§3). El núcleo no cambia (ni `nucleo.txt`), ni
    `guardar.c`, ni el Mac (solo `VERSION`): no hace falta reinstalarlo; T no cambia.
  - Pruebas en la nube: `sintaxis_swift.py --ipad`, `--nucleo` y `--modulos`, 0 problemas; `app/pruebas/ipad.sh`, 36 de 36
    (nuevos: sin MuPDF, MuPDF que no compila y los PDF con marcas, que no se pisan); `app/pruebas/mupdf_ios.sh`, 20 de 20
    (nueva); `guardar_dos_caminos.py --sin-dibujo` con la herramienta de la nube, 14 de 14 y salida 0 (sin la opción y sin
    PDFium, salida 1, como antes); `instalador.sh`, 16 de 16.
  - Sin probar (no hay swiftc, Xcode ni Mac en la nube): que compile, que MuPDF 1.26.10 compile para el simulador (lo fabrica
    la tarea la primera vez: unos minutos), el submenú del menú de edición, la hoja del comentario y ⌘S en Device Hub.
  - Trasladada al Mac el 23/12/2026 a las 20:46 y probada por el usuario el 24/12/2026 a las 00:45: «Todo perfecto».
- **0.60.1, la otra mitad de la 0.60: la paleta, las notas, los cuadros de texto y deshacer, en el simulador** (24/12/2026,
  de madrugada; el usuario, a la 01:06: «En primer lugar, desarrolla toda la implementación de 0.60.1»; §2, filas
  «(0.60.1)»; §13, «La paleta, las notas, los cuadros de texto y deshacer (0.60.1)»):
  - La paleta del Mac (`PaletaTactil.swift`): la tarjeta, el asa para moverla (se recuerda dónde, en partes del sitio que
    hay), Seleccionar, Comentario, Resaltador (con su modo, su color y su menú: pulsado otra vez o mantenido) y Texto; debajo,
    solo en el iPad, deshacer y rehacer. Recortar y el Agente, aún no.
  - La herramienta primero (las reglas de mesa.js, en `HerramientasTactil`): con el Resaltador o el Comentario, un dedo marca
    lo que recorre (por letras, como arrastrar el ratón en el Mac) y la página se desplaza con dos; al soltarlo, se resalta,
    se subraya o se tacha, o se comenta. Lo ya seleccionado se marca al elegir la herramienta. Las de un solo uso vuelven a
    Seleccionar; Esc, también.
  - Notas: con el Comentario, un toque fuera de las marcas pone una nota del color del pincel y abre su ventanita (cancelarla,
    o dejarla vacía, la quita). Cuadros de texto: con el Texto, un toque y se escribe encima de la página
    (`EditorTextoTactil.swift`, como el editor de mesa.js: la letra del cuadro por el zoom, el filo discontinuo, A−, A+, la
    papelera y «Listo»; se acaba también tocando fuera, con Esc o con ⌘↩). El doble toque abre una marca (en un cuadro,
    escribir; en una nota o una de renglones, su comentario). Una nota o un cuadro elegidos se arrastran; un cuadro se
    ensancha por su asa. Mientras, se ve su imagen (la de `PintorMarcas`) y en la página no.
  - Deshacer y rehacer, por pestaña (`UndoManager`, con cada cambio y cómo estaba antes y después, como `d.historial` de
    mesa.js): ⌘Z y ⇧⌘Z, el menú Edición, los gestos de tres dedos y las flechas de la paleta; sigue tras guardar (una marca
    que vuelve a estar como en el fichero sale del diario: `comoEnFichero`). Escribiendo en un cuadro o en una ventanita,
    ⌘Z deshace lo escrito.
  - Ficheros: `app/ipad/PaletaTactil.swift` y `EditorTextoTactil.swift`, nuevos; `MarcasTactil.swift`, `MesaTactil.swift`,
    `LecturaTactil.swift`, `PantallaPrincipal.swift`, `instalar_ipad.sh` y `app/pruebas/ipad.sh`, cambiados (§3). El núcleo
    no cambia (ni `nucleo.txt`), ni `guardar.c`, ni el Mac (solo `VERSION`): no hace falta reinstalarlo; T no cambia.
  - Pruebas en la nube: `sintaxis_swift.py --ipad`, `--nucleo` y `--modulos`, 0 problemas; `app/pruebas/ipad.sh`, 36 de 36
    (el primero mira lo que hay que probar en la 0.60.1).
  - Sin probar (no hay swiftc ni simulador en la nube): que compile, el pincel con el ratón de Device Hub (y desplazarse con
    dos dedos en el trackpad con él puesto), el menú del Resaltador, el editor encima de la página y si Device Hub pasa ⌘Z.
  - Trasladada al Mac el 24/12/2026 hacia las 02:00 (sin probar aún).
- **0.60.2, el Mac guarda en el mismo PDF** (24/12/2026, de madrugada; el usuario, a la 01:06: «elimina la configuración de
  copias en el MAC, que se guarde directamente sobre el original ahora. Elimina también todos los PDF de copias que hayamos
  generado de prueba»; I15, §2):
  - La Mesa del Mac ya no hace copias «(copia Mesa)»: guarda en el PDF que se abrió, como Acrobat, por una copia de trabajo
    en la carpeta de sustituir del mismo disco (`GuardarMarcas.copiaDeTrabajo`, en el núcleo) en la que escribe la
    herramienta en C o `mesa_guardar.py`; solo si sale bien, parece un PDF entero y el fichero no ha cambiado fuera mientras
    tanto, la copia lo sustituye de una vez (`GuardarMarcas.sustituir`, `replaceItemAt`). Lo mismo que hace el iPad desde la
    0.60 (`GuardadoTactil`). Fuera `destinoGuardado`; `esCopiaMesa` se queda para reconocer las copias viejas.
  - La página: «Guardado en el PDF»; la pestaña ya no cambia de fichero ni de título. La rama de `r.copia` se queda solo para
    una app de antes sin reinstalar (aún guarda en una copia: la página la sigue y dice que hay que reinstalarla).
  - Las copias de prueba que quedaban, a la Papelera al instalar, una vez (`scripts/papelera_copias_mesa.sh`, paso 6 de
    `instalar_app.sh`): las busca Spotlight y, por si acaso, en la carpeta TCEE y en «OPO - TCEE» de iCloud Drive, solo con el
    nombre justo de una copia; cada una, con `trashItemAtURL` (osascript en JavaScript), como el Finder: se pueden devolver.
    Dice cuáles y deja la lista en `~/.tcee/mesa/copias-papelera.txt`, con la que no lo repite.
  - Pruebas en la nube: `sintaxis_swift.py --modulos`, `--nucleo` y `--ipad`, 0 problemas; las del visor al instalar,
    nuevas en `PruebasGuardarMarcas.swift` (un PDF entero, la copia que sustituye al fichero y la cortada que no lo toca) y
    `probarGuardado` sin las de los nombres de las copias; `app/pruebas/instalador.sh`, 17 de 17 (nuevo: las copias a la
    Papelera, y el original, no); `ver_mesa.js`, «Todo bien» (con «Guardado en el PDF» y la pestaña en su fichero); el guion de
    la Papelera, con un Mac simulado (las copias, no los parecidos ni lo que ya estaba en la Papelera; la segunda vez, nada).
  - Sin probar (no hay Mac en la nube): `replaceItemAt` con un PDF de iCloud Drive y lo que diga macOS al llevar a la
    Papelera desde la tarea (si pide permiso para alguna carpeta).
  - Trasladada al Mac el 24/12/2026 de madrugada (sin probar aún: hay que reinstalar la app del Mac).
- **0.61, la sexta de F6: el iPad de verdad y el lápiz** (24/12/2026, de madrugada; el usuario, a la 01:06: «Parte en dos la
  tanda original 0.61 y desarrolla toda la implementación de ambas tandas»; «Continuamos gratuita por ahora»; §2, filas
  «(0.61)»; §13, «El lápiz (0.61)» y «El iPad de verdad (0.61)»):
  - El iPad de verdad, con la cuenta gratuita: la tarea *Instalar la app en el iPad* (`scripts/instalar_ipad_dispositivo.sh`)
    fabrica la misma app que el simulador para `arm64-apple-ios17.0`, la firma con el equipo personal de Xcode (un proyecto
    mínimo, `app/ipad/firma`, que `xcodebuild` fabrica solo para que Xcode haga el certificado y el perfil de este iPad), la
    instala con `devicectl`, le pone los PDF de temas sin pisar los cambiados y la abre. PDFium del iPad
    (`pdfium-ios-device-arm64.tgz`), solo si el usuario escribe «s» en la terminal; sin él, no instala. MuPDF del iPad:
    `instalar_mupdf_ios.sh 17.0 dispositivo`.
  - El lápiz (`LapizTactil.swift`): la herramienta Lápiz en la paleta, con sus colores y grosores; con ella, el Apple Pencil
    escribe en la página (PencilKit solo recoge cada trazo) y los dedos desplazan y eligen. Cada trazo va a una marca
    «trazo» (los seguidos, a la misma), un paso del historial; la Mesa los pinta encima de la página y `guardar.c` los guarda
    como anotaciones Ink. Apretar el Pencil Pro y su doble toque, según Ajustes › Apple Pencil (la paleta junto a la punta o
    cambiar entre el Lápiz y la herramienta de antes); al acercar la punta, su sombra.
  - Guardar lo escrito a mano (§10b): el séptimo tipo, «trazo», en `guardar.c` y en `mesa_guardar.py` a la vez (sus datos se
    revisan antes de nada; si están mal, «trazo» sin tocar el PDF; nunca van a Python). En el núcleo, solo
    `MotorPDFium.homogeneizar`: un Ink con otra versión en el diario, escondido (en el Mac nunca pasa).
  - Ficheros: `app/ipad/LapizTactil.swift`, `scripts/instalar_ipad_dispositivo.sh`, `app/pruebas/ipad_dispositivo.sh`,
    `app/ipad/firma/` y `scripts/visor/prueba_trazos.py`, nuevos; `MesaTactil.swift`, `LecturaTactil.swift`,
    `PaletaTactil.swift`, `MarcasTactil.swift`, `Info.plist` (el comentario) y `pdfium.conf` del iPad, `Motor.swift`,
    `guardar.c`, `guardar.h`, `mesa_guardar.py`, `guardar_dos_caminos.py`, `instalar_mupdf_ios.sh`, `instalar_ipad.sh`,
    `app/pruebas/ipad.sh`, `app/pruebas/mupdf_ios.sh` y `TCEE.code-workspace` (la tarea), cambiados (§3). El Mac no cambia
    para el usuario: la herramienta en C y el guion de Python saben un tipo más, y el instalador lo prueba (las pruebas de
    `guardar_dos_caminos.py` llevan los trazos); no hace falta reinstalarla para probar el iPad.
  - Pruebas en la nube: `sintaxis_swift.py --ipad`, `--nucleo` y `--modulos`, 0 problemas; `app/pruebas/ipad.sh`, 36 de 36
    (lo que hay que probar en el simulador, el de la 0.61); `app/pruebas/ipad_dispositivo.sh`, 61 de 61 (nueva: 56 casos con
    un Mac y un iPad simulados y 5 comprobaciones fijas); `app/pruebas/mupdf_ios.sh`, 32 de 32 (12 nuevos, del iPad);
    `prueba_trazos.py`, 103 de 103 por la herramienta en C y 102 de 102 por Python, con PDFium (nueva);
    `guardar_dos_caminos.py --pdfium`, 49 de 49, y `--sin-dibujo`, 33 de 33; `prueba_mesa_guardar.py`, «Todo bien» por los dos.
  - Sin probar (no hay swiftc, Xcode, Mac ni iPad en la nube): que compile; todo lo del iPad de verdad (que `xcodebuild` haga
    el perfil con la cuenta gratuita sin abrir Xcode, que el iPad acepte la app así firmada, lo que contesta `devicectl` de
    Xcode 27); PencilKit dentro del lienzo con zoom (si lo que se escribe se ve nítido mientras, con mucho zoom), los gestos
    sin el Pencil, apretar, el doble toque y la sombra.
  - Revisada después por un agente con ojos nuevos, sin compilar: ningún error de compilación seguro. Sus arreglos, en un
    commit aparte de la misma 0.61 (la 0.61.1 se apartó y volvió después, para que cada traslado lleve solo lo suyo): la
    comparación de `mismoDibujo`, en trozos (el comprobador de tipos se atasca con cadenas largas); el lienzo de PencilKit, sin
    márgenes automáticos ni «subir arriba», con los puntos pasados con `convert` y quieto hasta que llega el trazo; sin lápiz
    con menos de 0,3 de zoom; y la sombra propia de la punta, apagada (la pinta PencilKit).
  - Hallazgo al probar los trazos [Seguro: lo dice `prueba_trazos.py`]: en una página girada cuya caja no empieza en (0, 0),
    todas las marcas se guardan corridas por el origen de la caja, por los dos caminos (lo hace así PyMuPDF). No se ha
    cambiado: lo decide el usuario (§10b).
- **0.61.1, la séptima de F6: los PDF de iCloud en el iPad, con copias de prueba** (24/12/2026, de madrugada; el usuario, a
  la 01:06: «Respecto a lo segunda, se hacen copias de prueba, como en el MAC»; §2, filas «(0.61.1)»; §13, «Los PDF de iCloud
  (0.61.1)»):
  - Con la cuenta gratuita no hay iCloud propio de la app: el usuario elige una carpeta de iCloud Drive con el selector de
    Archivos (`UIDocumentPickerViewController`) y la app guarda su marcador (vale también al abrirla otra vez). La lista de
    documentos lleva debajo sus PDF (los que aún no están en el iPad, con la nube); deslizando la fila de la carpeta, se olvida.
  - Abrir: el PDF se copia, coordinado (`NSFileCoordinator`; si no está en el iPad, iCloud lo descarga antes), a la caché de
    la app, y la pestaña lee esa copia.
  - Guardar, de prueba, como el Mac de la 0.50 a la 0.60.2: el original no se toca. Las marcas se guardan en la copia de la
    caché, como siempre, y esa copia va a la carpeta como «<nombre> (copia iPad).pdf» (o «(copia iPad 2)», si ya hay una),
    junto al original; la pestaña pasa a ser la copia (su título) y las veces siguientes se guarda en ella. Si no llega, la
    pestaña sigue con « •» y se intenta otra vez al guardar o al dejarla; al cerrarla, se pregunta. «(copia iPad)», no «(copia
    Mesa)»: `papelera_copias_mesa.sh` no las toca.
  - Ficheros: `app/ipad/ICloudTactil.swift`, nuevo; `ListaPDF.swift`, `MesaTactil.swift`, `PantallaPrincipal.swift`,
    `instalar_ipad_dispositivo.sh` (lo que hay que probar), `app/pruebas/ipad_dispositivo.sh` y `sintaxis_swift.py`
    (`NSFileCoordinator`, de Foundation, también en el iPad), cambiados (§3). El núcleo y el Mac no cambian (solo `VERSION`).
  - Pruebas en la nube: `sintaxis_swift.py --ipad`, `--nucleo` y `--modulos`, 0 problemas; `app/pruebas/ipad_dispositivo.sh`,
    61 de 61; `app/pruebas/ipad.sh`, 36 de 36.
  - Revisada por un agente con ojos nuevos, sin compilar: ningún error de compilación seguro; con sus arreglos (al cambiar de
    carpeta, fuera las filas de la de antes; una subida a iCloud que falla deja la pestaña con « •» aunque otra de antes
    acabara bien; y el aviso de una carpeta que no se puede usar, cuando ya se ha cerrado el selector).
  - Sin probar (no hay iPad en la nube): todo lo de iCloud: el selector de carpetas, el marcador al abrir la app otra vez, la
    lectura coordinada de la carpeta y de un PDF que no está en el iPad, la copia junto al original y que iCloud la lleve al
    Mac.
- **0.55, F5: solo el visor propio y nada de prueba** (22/12/2026; el usuario, a las 16:41: «Que ejecutes F5 …
  Pestañas vacías a los 60 segundos, no 120 s. Hazlo todo automático»; §2):
  - El visor de Apple, fuera: en TCEE.swift, `VistaMesa`, `PDFMesa`, `RecuadroMesa`, `SenalComentario`, `CuadroTexto`,
    `PaginaMedida`, `DelegadoMedidas` y casi todo `MesaMac` (unas 2000 líneas; sin `import PDFKit`). `MesaMac` se queda con lo
    que no es del visor: `avisar` (los avisos a la página, que usa MesaLectura), `elegir` (el panel de abrir PDF),
    `alPortapapeles` (Copiar con la cita) y `ejecutarGuardado` (mesa_guardar.py). El puente manda todas las órdenes de la Mesa
    a `MesaLectura`; el contrato no cambia (I4, §6): `mesaReiniciar` admite aún `{motor, lienzo}` y contesta con lo que se usa
    de verdad (`motor: "pdfium"`, `lienzo: "capas"`; sin PDFium, `motor: "ninguno"` y su `aviso`), y sin PDFium (I8)
    `mesaAbrir` contesta `sin-pdfium`, con el porqué y qué hacer (`Puente.sinPDFium`). Ajustes › Mesa, sin el interruptor del
    motor ni el del lienzo: solo explica qué hace el visor y con cuál dibuja la app.
  - El lienzo de antes, fuera: `LienzoLectura` ya no pinta (su `draw`, `suavizado` y `recorte`) y queda como base de
    `LienzoCapas`, que es siempre el de `VistaLectura` (sin `porCapas`, `ponerLienzo` ni `lienzoPorCapas`).
  - Lo de prueba, fuera (la lista de «Encargos del usuario para su momento», abajo, hecha): las líneas `medida`, `memoria`
    (R8, con su reloj de 30 s), `memoria desglose` (`Medidas.desglose(paginas:)`, `dibujadas`, `quietas`, `Alivio.disponible`,
    `ImagenesVivas`), `nitidez` (`MedidaNitidez`, `alMedir`, `ClipCentrado.desvioAntes`; el encaje se queda) y `pdfium`
    (`probarPDFium` y `~/.tcee/pdfium/ultima-pagina-1.png`); el modo de medida; el menú Pruebas (los avisos de memoria
    fingidos, `avisoMemoria(fingido:)`) y la prueba fija (PruebaFija.swift, su menú, `lanzarPruebaFija`,
    `PruebaFija.tomarPendiente`, el paso 5 del instalador y sus casos); `VigiaVueltas`, `VigiaAtascos` y las rachas
    (`anotarRacha`, `cerrarRacha`, `lineaRacha`, `pintado`, `alPintar`, `alPintarEnBlanco`, `pintadoEnBlanco` y sus cuentas);
    `Pruebas/MedidaApartada.swift` y `--apartada`. Se quedan `MemoriaPagina`, la cola de las pequeñas, los trozos, las pequeñas
    por delante, la cola con una sola buena en camino, los avisos de memoria de macOS de verdad (R4) y las líneas de lo que
    hace el usuario (§9, «Lo que ya no se mide»).
  - Lo que la racha mandaba de verdad, sin la medida: mientras se desplaza o se hace zoom, y 0,6 s después, ni se prepara el
    libro ni se leen las marcas por tandas (`moviendose`, `anotarMovimiento`, `acabarMovimiento`).
  - R3, a los 60 s: `VaciadoPestanas.esperaProduccion` = 60 y `MesaLectura.esperaVaciar` = él (sin `esperaPrueba`); la línea
    `lectura vaciar doc=N (60 s sin verse): …` dice cuándo se vacía una pestaña.
  - Ficheros vacíos, porque en el Mac no se puede borrar: `Visor/PruebaFija.swift` y `Pruebas/MedidaApartada.swift` (§3,
    «Ficheros vacíos que hay que borrar»).
  - Pruebas: 42 menos, todas de lo que era de prueba (§8): T = 1673; sin PDFium, 1314 [Probable: contado a mano]. Las de la
    memoria de `MemoriaPagina` se quedan, con `memoriaMB` y `desglose()` en `Pruebas/MemoriaPrueba.swift` (fuera de la app).
    Página (`ver_mesa.js`): el bloque del motor, rehecho; 283 comprobaciones, «Todo bien». Instalador simulado: 11/11 (contra
    el de la 0.54, 5 fallan). Las pruebas al instalar se quedan (no corren dentro de la app): se lo pregunta al usuario el
    coordinador.
  - En `mesa.js`, la compatibilidad con una app de antes de la 0.55 sin PDFium: si contesta `motor: "apple"` (o nada), ⌘S no
    guarda, como antes (con el visor de Apple escribiría en el original).
- **0.54, los cuatro retoques de la puerta 4** (22/12/2026; el usuario, a las 16:41: «Que implementes YA, mediante Agente,
  los cuatro retoques propuestos, con las aclaraciones incluidas»; §2; §7b, «Recargar (0.54)»):
  - Recortar, como ⇧⌘4 del Mac: al soltar, el recuadro discontinuo se va (fuera `vistaRecortado`: lo recortado ya no queda
    marcado); la tarjeta de abajo a la derecha se queda 5 s y se va sola; con el puntero encima no se va, y al salir se va
    al cabo de 1 s o de lo que quede de los 5, si es más (`PlazoTarjeta`, en Recorte.swift, con su reloj); un recorte nuevo
    cambia la tarjeta y vuelve a contar; la × la quita, y cambiar de pestaña o esconder la Mesa, también. Ya no se mira el
    portapapeles (fuera `vigilarPortapapeles` y que la tarjeta vuelva al volver al documento): la imagen sigue en él. Para
    saber si el puntero está encima, `TarjetaRecorte` tiene un área de seguimiento (`alRaton`) y `ControlesMesa`,
    `alRatonTarjeta` (I2, I4: se amplía); el visor mira además dónde está el puntero al acabar el plazo y, con él encima,
    cada segundo, por si no llega el aviso de salir. Con el visor de Apple, la tarjeta, como antes.
  - El PDF que cambia otro programa (Acrobat, Vista Previa) se recarga solo, sin preguntar, en el mismo sitio y sin perder
    las marcas sin guardar (nuevo: `Recarga.swift`; I16). La pestaña a la vista mira su fichero cada segundo, fuera del
    hilo principal (`FirmaFichero`: tamaño, fecha de cambio y número de fichero, que cambia también cuando su programa
    guarda escribiendo otro fichero y cambiándole el nombre); las de detrás, al volver a ellas; las vaciadas (R3), al
    reabrirlas, que ya abrían el fichero nuevo pero no volvían a leer sus marcas. Recarga cuando el fichero lleva 1 s sin
    cambiar (o su fecha ya lo dice), parece completo (`%%EOF` en sus últimos 2048 bytes) y PDFium lo abre; si no, otra vez
    a los 2 s, hasta 8 veces, y después lo deja hasta que vuelva a cambiar (`VigiaFichero`). No a medio gesto
    (seleccionar, arrastrar una marca, recortar), ni mientras se guarda, se reabre o ya se recarga. Lo que escribe la Mesa
    al guardar no cuenta: su firma pasa a ser la conocida (`pasarA`). Recargar abre el de ahora sin cerrar el de antes y lo
    pone en el mismo sitio (página, zoom, desplazamiento): las imágenes de antes se ven hasta que llegan las de ahora
    (anticuadas, como al cambiar una marca), salvo si cambiaron las páginas, que no caben; fuera lo del documento viejo
    (letras, bordes, enlaces, texto guardado, libro en disco, lo seleccionado y lo hallado: la página busca otra vez). El
    diario va al documento nuevo antes de dibujar y las marcas se leen otra vez: marca a marca, gana la Mesa
    (`Recarga.fusionar` y, en la página, `recargadas`). Sin ventana: la línea de estado dice «El PDF ha cambiado fuera de la
    Mesa: recargado.» y, si hace falta, que las marcas sin guardar siguen, cuántas cambiadas también fuera se quedan como en
    la Mesa, los comentarios que se pierden y las páginas de ahora. Si al guardar el fichero ya había cambiado fuera sin
    recargar, lo leído después es una recarga. En `mesa.log`, «lectura recargada» y «lectura recarga» (solo cuentas y el
    motivo). Contrato (I4): el aviso `recargado` y, en `marcas`, `recarga` y `soloComentario` (§6).
  - Rehacer: nada (§2).
  - La pestaña Mensajes del panel lateral, fuera (mesa.js: `VISTAS`, `pintarMensajes`, `irAMensaje`, `quitarMensaje` y la
    orden `mesa.mensajes`). Los mensajes del documento siguen en Marcas; la bandeja, en el panel del Agente del editor hasta
    decidir su sitio, y lo dicen la herramienta Agente, su ventanita, la línea de estado y su orden. Un panel que se dejó en
    Mensajes se abre en la primera vista que tenga.
  - Pruebas: 15 más sin PDFium (`probarRecorte`, 2: el plazo de la tarjeta; `PruebasRecarga.swift`, 13: la firma, el final
    del fichero, el vigía y la fusión) y 1 con él (el PDF sustituido mientras está abierto: el de antes se sigue leyendo y
    el de ahora se abre). T = 1715 [Probable: contado a mano]; sin PDFium, 1356. Página (`ver_mesa.js`): 3 cambiadas (sin
    Mensajes) y 7 nuevas (Ajustes; recargado sin cambios y con cambios sin guardar; deshacer tras recargar; el ⌘S de
    después; el aviso con las páginas y un comentario perdido; y el de otra pestaña). Comprobado con el PDFium de la nube
    [Seguro]: un documento abierto se sigue leyendo después de sustituir su fichero, y tres trozos del PDF de prueba (30, 60 y
    90 %) no se abren. Sin prueba fija: no toca el dibujo de las páginas ni su memoria.
- **0.53, recortar** (22/12/2026; F4, la última versión; el usuario, a las 13:10, sobre la propuesta: «Sí, procede»; §2; §7b,
  «Recortar (0.53)» y «Puerta 4»). Como el visor de Apple, tal cual (MesaMac.copiarRecorte e imagen):
  - Con la herramienta Recortar, la cruz en toda la página (sobre una nota o un cuadro, la mano: se arrastran) y se arrastra
    un recuadro (el color de acento al 8 % y un filo discontinuo, como RecuadroMesa: `VistaZonaRecorte`, en la capa de los
    controles); al soltar, su zona, en la página en la que cae su centro y dentro de ella, como imagen al portapapeles, y el
    aviso `recortado`. Un recuadro de menos de 6 puntos de la pantalla es un clic en lo que haya debajo (una marca), sin
    seguir enlaces ni seleccionar. Desde el menú de lo seleccionado o de una marca, Recortar, con 3 puntos de margen (lo
    pone la página): `mesaRecortar`, que contesta al acabar de dibujarla.
  - La imagen (`DocumentoPDFium.recorte` con `marcas` false, I1): 3 píxeles por punto (216 por pulgada, sea cual sea el
    zoom), sobre blanco, sin las anotaciones del PDF (sin FPDF_ANNOT) ni las que pinta la Mesa, derecha aunque la página vaya
    girada, de 40 Mpx como mucho (`Recorte.cabe`); en PNG y en TIFF, preparados fuera del hilo principal (`Recorte.preparar`).
  - Lo recortado queda marcado (`vistaRecortado`, que sigue a su sitio al desplazar y al hacer zoom) y sale la tarjeta de la
    app (TarjetaRecorte, por ControlesMesa: `tarjeta`, `ponerTarjeta`, `aparecerTarjeta`, `ocultarTarjeta`,
    `alCerrarTarjeta`) abajo a la derecha, sin pisar la paleta (`Recorte.sitioTarjeta`), mientras la imagen siga en el
    portapapeles (se mira cada 0,8 s: `vigilarPortapapeles`); la × la quita. Vuelve al volver a un documento con el
    recorte aún en el portapapeles; al cerrar su pestaña, la zona se va y la tarjeta sigue. Distinto de MesaMac: la tarjeta
    enseña una miniatura (hasta 368 × 260 píxeles, `Recorte.miniatura`), no la imagen entera, para no gastar memoria con
    los recortes grandes [Probable: no se nota].
  - En `mesa.log`, «lectura recorte doc=N pág=K W×H px; png N KB; N ms» (nunca la imagen).
  - Ajustes › Mesa dice que el visor propio también recorta (antes: «Para recortar, de momento, el de Apple»).
  - Pruebas: 6 más sin PDFium en `PruebasMarcas.swift` (`probarRecorte`: el recuadro y el clic, la zona, el tamaño que cabe,
    el PNG, el TIFF y la miniatura, y el sitio de la tarjeta) y 1 con PDFium (el recorte de la página de prueba con las
    marcas y sin ellas: donde hay una marca, con color o gris, y uno de más de 40 Mpx no se hace). T = 1699 [Probable:
    contado a mano]. Página: 3 más en `ver_mesa.js` (con el visor propio: Recortar desde el menú, la herramienta y Ajustes).
    Comprobado con el PDFium de la nube [Seguro]: la página de prueba sin anotaciones es blanca en todos los puntos de las
    marcas. Sin prueba fija: no toca el dibujo de las páginas ni su memoria (la imagen se suelta al copiarla).
  - Con ella, la lista entera para la puerta 4 (§7b, «Puerta 4») y su prueba a mano (APP.md §21).
  - Instalada el 22/12/2026 a las 13:52, a la primera: 1699 de 1699 (como se contó), el corpus 4822 de 4822, la selección 44
    de 44 y copiar 27 de 27. Queda la prueba a mano de la puerta 4.
- **0.52, deshacer y rehacer** (22/12/2026; F4; el usuario, a las 12:05, sobre la propuesta de seis puntos: «Genial.
  Impleméntalo»; §2; §7b, «Deshacer y rehacer (0.52)»):
  - Qué se deshace: cada cambio de una marca, uno a uno. Hacerla (resaltar, subrayar, tachar; un comentario o un mensaje
    nuevos, con su resaltado, en un solo paso; una nota; un cuadro de texto), cambiarla (el color o el modo, su comentario
    o su mensaje, lo escrito en un cuadro), moverla o ensancharla, y borrarla, también las que ya traía el PDF. No se
    deshacen guardar, recortar, seleccionar ni desplazarse.
  - Por pestaña: el historial es de la página (`d.historial` en mesa.js: cada paso, el nombre, la marca y sus fotos de
    antes y de después; null, no estaba). ⌘Z y ⇧⌘Z en la pestaña a la vista; al cerrarla, se pierde. Hasta 500 pasos por
    pestaña; lo que se hace después de deshacer borra lo que se podía rehacer, como en el Mac. Escribiendo en un campo (un
    comentario, el cuadro que se escribe, el buscador) o con una ventanita abierta, ⌘Z es de lo escrito, como siempre.
  - También después de guardar (Acrobat, en cambio, lo apaga): deshacer lo guardado vuelve a dejar la pestaña con cambios,
    y el siguiente ⌘S lo guarda. Una marca del PDF que vuelve justo a como está en el fichero deja de contar como
    cambiada: la página guarda la foto de cada una en el fichero (`d.fichero`: al leerla o al guardarla) y, si coincide,
    pide `mesaRestaurarMarca`, que la saca del diario y la pinta otra vez como allí, sin dibujarla de nuevo. Una de otro
    programa (un trazo a mano, un sello) borrada y ya quitada del fichero al guardar no se puede volver a hacer: lo dice y
    el paso se va. Mientras se guarda no se deshace («Espera a que acaben de guardarse las marcas…»): `trasGuardar` daría
    por borrada una marca que se ha devuelto a su estado del fichero a medio guardar.
  - El menú: Edición › Deshacer y Rehacer, con el nombre del paso («Deshacer Resaltar», «Rehacer Mover la nota»). La
    página cuenta a la envoltura, cuando cambia, si ⌘Z es de la Mesa y los nombres (`mesaHistorial`: el foco, una
    ventanita, la pestaña, el paso); `Delegado.validateMenuItem` pone el título y lo apaga sin paso. Fuera de la Mesa o
    escribiendo en un campo, lo de siempre: `undo:` y `redo:` por la cadena de respuesta (la de WKWebView), encendidos si
    el gestor de deshacer de la ventana tiene algo. La tecla la coge antes la página (`tecla`): el menú solo actúa con el
    ratón o si la página no la quiere, y entonces le pregunta (`PantallaMesa.deshacer()`, true si es suyo). Sin botones
    nuevos en la paleta.
  - Lo deshecho, a la vista: si no se ve entero, el documento va a ello (`mesaDestacar`, como `ir` con un recuadro), y la
    marca, si sigue, lleva el contorno de la elegida 1,5 s (`destacada`); la línea de estado dice «Deshecho: Resaltar.» o
    «Rehecho: …».
  - En el visor, `mesaMarcar` de una nota que ya estaba la lleva al sitio que manda la página si es otro (`sitioPedido`:
    antes se quedaba donde estaba, y deshacer su arrastre no la movía), y una del fichero borrada en el diario vale de base
    (vuelve a verse con el comentario que mande la página; también las de otro programa).
  - Solo con el visor propio, como ⌘S; con el de Apple, ⌘Z y el menú, lo de siempre (`mesaRestaurarMarca` y `mesaDestacar`
    contestan que no).
  - Pruebas: 4 más sin PDFium en `PruebasMarcas.swift` (`probarDeshacer`: lo que cuenta la página para el menú y su
    título, el sitio de una nota al deshacer su arrastre y si hay que ir a lo deshecho). T = 1692 [Probable: contado a
    mano]. Página: 18 más en `ver_mesa.js` (con el visor de Apple, nada, en los dos esquemas; con el propio: una marca nueva,
    una del PDF que vuelve a como en el fichero, dos borrados, el arrastre de una nota, la ventanita y el buscador, el menú,
    lo que se hace tras deshacer, por pestaña, después de guardar, una de otro programa ya quitada y los 500 pasos). La
    envoltura imitada contesta las notas como la de verdad (una que ya estaba, donde la manda la página). Sin prueba fija:
    no toca el dibujo ni la memoria.
  - Por ver en el Mac [Probable]: que ⌘Z llegue a la página antes que al menú con el visor a la vista (WKWebView da a la
    página las teclas con ⌘ y, si no las quiere, las manda al menú: así ⌘W cierra la pestaña de la Mesa y no la ventana), y
    que fuera de la Mesa ⌘Z siga deshaciendo lo escrito.
  - Instalada el 22/12/2026 a las 12:49 (1692 de 1692, como se contó; el corpus, 4822 de 4822; la selección, 44 de 44; copiar,
    27 de 27) y probada: «Todo funciona perfectamente» (12:56). En `mesa.log` (12:51–12:55) [Seguro]: deshacer y rehacer
    resaltados, uno del PDF de vuelta a como en el fichero («lectura marca otra vez como en el fichero») y deshacer después
    de guardar (lo guardado, borrado sin guardar; el siguiente ⌘S, «quitadas 1»). No se ve en el registro: deshacer notas,
    cuadros y mensajes, el menú Edición y ⌘Z escribiendo en un campo; van a la prueba de la puerta 4.
- **0.51, notas y cuadros de texto** (21/12/2026; F4; el usuario, a las 17:27: «sigamos con la siguiente fase, ¿qué toca en
  0.51? Hazlo de forma simultanea», con la 0.50.1 a la vez; lo que hace el visor de Apple, copiado: «F4 copia la Mesa tal
  cual»; §7b, «Notas y cuadros de texto (0.51)»). Se instala con la 0.50.1, en una sola vez:
  - Hacerlos: con Comentario, un clic fuera del texto deja una nota (`clicNota`; sobre el texto se sigue seleccionando para
    comentar); con Texto, un clic escribe un cuadro nuevo donde se pulsó (`clicTexto`; arrastrar no selecciona). Con las dos,
    un clic ya no sigue enlaces, como en MesaMac. `mesaMarcar` de una nota nueva la pone de 20 × 20 con su esquina de arriba a
    la izquierda donde se hizo clic (`IconoNota.recuadroNuevo`); de un cuadro, nuevo o cambiado (también uno de otro
    programa, que queda como los de la Mesa), lo mide (`CajaTexto.caja`, como `MesaMac.cuadroDeTexto`: Helvetica, hasta 300
    puntos de ancho o el suyo, y luego en renglones); contesta su recuadro.
  - Elegirlos y abrirlos, como en una pizarra: un clic los elige (contorno y menú); el doble clic (o ↩, o Editar) escribe en
    el cuadro o abre la nota (lo decide la página); con Texto, pulsar un cuadro es escribir en él. Al pasar el ratón, un
    contorno fino (`AdornoMarca.sobre`); el cuadro elegido lleva el asa de su ancho en el borde derecho (`VistaAsa`), solo
    en las páginas sin girar.
  - Moverlos y ensancharlos (`ArrastreMarca`, `moverMarca`, `soltarMarca`): desde 3 puntos, con cualquier herramienta y
    dentro de su página; por el asa, el cuadro cambia de ancho (de 24 puntos hasta el borde de la página) y su texto se
    recoloca al momento (`CajaTexto.movida` y `ensanchada`). Mientras, la marca no se pinta en la página
    (`DiarioMarcas.ocultas`) y la enseña encima `VistaMarcaMovida`, con el mismo dibujo y su contorno; al soltar, queda en su
    sitio nuevo en el diario y se le cuenta a la página (`marcaMovida` {caja, ancho}); la copia de encima se va cuando llega
    la página dibujada otra vez (como mucho, a los 1,5 s). Un cuadro de otro programa se mueve ya como uno de la Mesa.
  - Escribir encima de un cuadro: `mesaOcultarMarca` lo deja de pintar mientras se escribe (lo escrito lo enseña la página)
    y lo vuelve a pintar después.
  - El dibujo (I13, ampliada): todas las notas, con el icono de la Mesa (`IconoNota`: un bocadillo de su color, con el filo
    y dos renglones más oscuros, derecho en la pantalla), también las de otros programas, como las dibuja el visor de Apple;
    los cuadros cambiados y los nuevos, con su letra (`CajaTexto.dibujar`, CoreText, sin fondo ni borde, como `CuadroTexto`);
    los del PDF sin tocar, como los dibuja PDFium. Igual en las miniaturas y en las versiones pequeñas.
  - Los cursores: la mano abierta sobre una nota o un cuadro (cerrada al arrastrar), la doble flecha en el asa, la I con
    Texto (también sobre un cuadro) y el bocadillo con Comentario fuera del texto (`CursorHerramienta.nota`, el de MesaMac).
  - Hallado antes de instalar, con `ida_vuelta_guardar.py` [Seguro]: PyMuPDF hace las notas nuevas de 16 × 16 puntos, no
    de 20 × 20, así que al guardar una nota de la Mesa encogía. `mesa_guardar.py` la deja en 20 × 20 (`LADO_NOTA`).
  - Lo que se le escapó a la 0.50.1 (lo apuntó su agente) [Seguro]: «Recargar ahora» de Ajustes › Mesa recargaba sin
    preguntar. Desde la 0.51, con marcas sin guardar, cierra los ajustes y hace la pregunta de ⌘R (`antesDeSalir`); 1 más en
    `ver_mesa.js` (Cancelar no recarga).
  - Pruebas: 14 más sin PDFium en `PruebasMarcas.swift` (`probarNotasYCuadros`: lo que no se pinta, el icono y su sitio, el
    sitio de un cuadro, movido y ensanchado, el asa, la transformación del PDF al mapa y lo que pinta el pintor, también en
    una página girada) y, con PDFium, los casos rehechos (`casos_marcas.py`: la nota, con el icono de la Mesa, su relleno y
    un renglón; en el diario, el cuadro movido, su sitio de antes en blanco, y la nota escondida). T = 1688 [Probable:
    contado a mano]. `ida_vuelta_guardar.py`, también con notas y cuadros (nuevos, de otro programa movidos, en la página
    girada y en la de la MediaBox desplazada). Con prueba fija: toca el dibujo.
  - Instalada con la 0.50.1 el 21/12/2026 a las 19:36 (1688 de 1688, como se contó) y probada: «Todo parece funcionar
    perfectamente» (19:43). En `mesa.log`: notas y cuadros hechos, movidos y guardados («puestas 5, quitadas 1»), leídas
    otra vez 24 (nota 1, resaltado 21, subrayado 1, texto 1), y ⌘Q preguntó y siguió. Sin probar a mano [Seguro]: ensanchar
    un cuadro, escribir encima de uno que ya estaba y las notas y los cuadros de otros programas. Prueba fija: válida, 0
    atascos, en uso máx 418 MB (0.49: 398; 0.48.1: 417): lo que varía entre corridas [Probable].
- **0.50.1, preguntar antes de salir o de recargar, y los cursores de las herramientas** (21/12/2026; F4; el usuario, tras
  probar la 0.50: «El aviso no sale cuando se cierra la APP, por lo que los cambios no quedan guardados y esto no puede
  suceder. Debería salir el mismo aviso y volver al Gadget Mesa con el aviso»; el diseño de los dos cambios, aprobado el
  mismo día; §2):
  - Salir de la app (⌘Q, Salir en el Dock, apagar o reiniciar el Mac, cerrar la sesión: `applicationShouldTerminate`
    contesta `.terminateLater` y luego `NSApp.reply(toApplicationShouldTerminate:)`), cerrar su ventana con el botón rojo o
    con Ventana › Cerrar (`windowShouldClose`: la ventana no se cierra mientras se pregunta, porque cerrarla cierra la app y
    la página tiene que seguir a la vista; si se sigue, `NSApp.terminate`) o recargarla (⌘R, `recargar`) con marcas sin
    guardar: la misma pregunta que al cerrar una pestaña (No guardar, Cancelar, Guardar), en la Mesa (desde otra sección, la
    página va a ella con `App.ir`) y con el documento delante, una por documento con cambios y en el orden de las pestañas,
    como Acrobat. Cancelar en cualquiera, o un guardado que falla, para todo: ni se sale ni se recarga. Solo cuando ⌘S guarda
    (`guarda()`, el visor propio), como al cerrar una pestaña; sin nada que guardar, se sale o se recarga en el acto. Lo que
    dice: «… se pierden al cerrar la app» o «… al recargar la app» (`preguntarAlCerrar(d, motivo)`; la de cerrar una
    pestaña, igual). Un texto a medio escribir en la página (la herramienta Texto) pasa antes a su marca.
  - La envoltura (`Delegado.preguntarAntesDe`): primero `PantallaMesa.hayCambios()` (`evaluateJavaScript`, 3 s como mucho);
    si la página no contesta o falla, pregunta la app («¿Salir de TCEE igualmente?» o «¿Recargar…», Cancelar con ↩:
    `preguntarSinPagina`), para que nunca se quede sin poder salir. Si hay cambios, `PantallaMesa.antesDeSalir(motivo)`
    (`callAsyncJavaScript`, sin límite: decide el usuario; si falla, también pregunta la app). Con una pregunta abierta,
    otro ⌘Q, el botón rojo o ⌘R no hacen nada; confirmado, se sale sin volver a preguntar (`salidaConfirmada`). Antes de
    preguntar, la ventana se trae delante (minimizada, oculta o con la app detrás: `traerVentana`). En `mesa.log`, una línea
    por decisión («app: salir (botón rojo), preguntado en la Mesa: sigue»; solo palabras, ningún nombre de documento), y al
    acabar la app, `RegistroMesa.esperar` (la cola del registro escribe aparte y la app podía acabar antes).
  - En la página, la ventanita de cerrar que se quita sin contestar (al dejar la Mesa con ⌃Tab mientras pregunta, o porque
    se abre otra) cuenta como Cancelar (`preguntarAlCerrar`, con un `MutationObserver`): quien espera la respuesta (cerrar
    la pestaña, salir o recargar) no se queda esperando para siempre, ni la envoltura con su pregunta abierta y sin poder
    salir.
  - Fuera, para la fase de producción (el usuario, 17:27: «lo dejamos para más adelante»; §2): la tarea de instalar cierra la
    app con `pkill -x TCEE` sin preguntar (`scripts/instalar_app.sh` no cambia; sin manejador de SIGTERM), y no hay guardado
    automático ni recuperación tras una caída.
  - Los cursores (`Visor/CursorHerramienta.swift`): sobre el texto, con el Resaltador, la I del sistema con una insignia
    abajo a la derecha, un cuadradito con el color de lo que hará (al resaltar, el del resaltado; al subrayar, el de la raya;
    al tachar, el rojo, como el tachado: mesa.js, `hexDe`), un borde fino oscuro para que se vea en las páginas blancas y el
    símbolo de su botón de la paleta (rotulador, subrayado o tachado); con el Agente, las chispas en magenta; con Comentario,
    el bocadillo en gris claro (`#D1D1D6`). El símbolo, en blanco o en el casi negro de la Mesa: el de más contraste (WCAG)
    con el relleno. Con Seleccionar, Texto y Recortar, la I de siempre; fuera del texto, nada cambia. El punto caliente es el
    de la I del sistema (la I va arriba a la izquierda de la imagen). Cada insignia se dibuja una vez y se guarda (con
    `NSImage(size:flipped:drawingHandler:)`: nítida en Retina). `MesaLectura` guarda el modo y el color de `mesaHerramienta`
    y pone el cursor en el acto (con 1–4 el ratón no se mueve), solo con el ratón dentro de la ventana. El visor de Apple
    (MesaMac) no cambia: se quitará.
  - Pruebas: 5 más sin PDFium en `PruebasMarcas.swift` (`probarCursorHerramienta`: la insignia de cada herramienta, modo y
    color, lo que no conoce y el color del símbolo). T = 1674 [Probable: contado a mano]. Página: 10 más en `ver_mesa.js` (11
    con los dos esquemas): con el visor de Apple, salir y recargar no preguntan; con el propio, sin cambios no pregunta; el
    texto al salir y al recargar; Cancelar, No guardar, Guardar que falla y Guardar; dos documentos, desde otra sección (la
    Mesa vuelve y pregunta por los dos, en orden y con el suyo delante). Sin prueba fija: no toca el dibujo ni la memoria.
  - Por ver en el Mac [Probable]: que la pregunta de la página se conteste bien con la app esperando para salir
    (`.terminateLater`: AppKit espera en el modo de los paneles modales; los avisos de WebKit y la cola principal también
    corren en él [Probable], como las hojas de «¿Guardar…?» de las apps de documentos).
  - Instalada con la 0.51 (21/12, 19:36). Visto en `mesa.log` [Seguro]: ⌘Q con marcas sin guardar preguntó en la Mesa y
    siguió, así que la pregunta de la página se contesta con la app esperando para salir.
- **0.50, guardar en una copia y el menú en el renglón pulsado** (21/12/2026; F4; el usuario, a las 10:27: el menú «Hazlo
  con la 0.5», guardar en copias «Perfecto» y, después, sobre el original «Exacto»; «Vamos con ambas implementaciones»):
  - El menú de una marca pulsada, encima del renglón pulsado y centrado donde se pulsó, no encima de toda la marca. El
    usuario lo quería «en el punto donde se ha tocado»; justo encima del renglón, para no tapar lo que se acaba de tocar
    (la queja más repetida del menú flotante de Acrobat, que sale donde se hace clic). `marcaPulsada` trae `punto`
    {pagina, x, y} en el espacio del PDF; la página (`anclaPulsada`) ancla el menú en el renglón de la marca bajo el punto
    (fuera de ellos, el más cercano), de 1 punto de ancho; sin `punto` (el visor de Apple), como antes.
  - Guardar con el visor propio (⌘S, o Guardar al cerrar una pestaña con cambios), de prueba, en una copia junto al original:
    «Nombre (copia Mesa).pdf», o «(copia Mesa 2)», 3… si ya está, sin pisar nunca nada (`MesaLectura.destinoGuardado`); si
    la pestaña ya es una copia, en ella. Lo escribe `mesa_guardar.py`, al final del fichero (lo lanza TCEE.swift:
    `MesaMac.ejecutarGuardado`, lo de MesaMac.guardar, compartido, I2). Si falla, la copia recién hecha va a la Papelera.
    Después la pestaña es la copia, como tras «Guardar como» (`pasarA`): su documento se abre otra vez de ella (lo que se
    ve no cambia) y sus marcas se vuelven a leer de ella. I15: el original no se toca nunca. Con el visor de Apple sigue
    sin guardar (escribiría en el original: `GUARDA_EN_PDF`, false).
  - Lo cambiado mientras se guarda sigue sin guardar: en el visor, `DiarioMarcas.trasGuardar` (lo igual que al pedir
    guardar, ya está en el fichero; una nueva guardada y borrada mientras tanto, borrada); en la página, `guardar` compara
    cada marca con lo que mandó. Un segundo ⌘S mientras se guarda espera («Ya se están guardando sus marcas»).
  - La página: tras guardar en una copia, el título de la pestaña lo dice (un tema, «Tema X (copia Mesa)»), se recuerda la
    copia entre aperturas y los mensajes de la bandeja apuntan a ella; el aviso «marcas» ya no trae de vuelta las borradas.
  - Comprobado en la nube antes de instalar [Seguro]: `scripts/visor/ida_vuelta_guardar.py`, ida y vuelta con el script de
    verdad (PyMuPDF 2.2 aquí; en el Mac, 1.26.5) y la copia en Python de `LectorMarcas`: renglones, colores, comentarios e
    ids igual (también en una página girada y en otra con la MediaBox desplazada; un subrayado sin /NM pasado a resaltado,
    con su id de respaldo; uno de dos páginas, una sola marca), las borradas fuera y el original intacto.
  - Pruebas: 3 más sin PDFium en `PruebasMarcas.swift` (`probarGuardado`: los nombres de la copia, cuáles son copias y
    `trasGuardar`). T = 1669 [Probable: contado a mano]. Página: 6 más en `ver_mesa.js` (el menú en el renglón; ⌘S con el
    visor propio, la pestaña en la copia y lo cambiado mientras se guarda). Sin prueba fija: no toca el dibujo ni la memoria.
  - Instalada el 21/12/2026 a las 13:28 (1669 de 1669, como se contó) y probada: «Los guardados funcionan perfectamente, y el
    aviso sale cuando se cierra la pestaña sin guardado y con cambios». Faltaba el aviso al cerrar la app, y el usuario pidió
    un cursor que diga la herramienta: los dos, la 0.50.1.
- **0.49, hacer, cambiar y borrar marcas** (20/12/2026; F4; tras la 0.48.1, «Se ve todo genial. Pasamos a lo siguiente»,
  23:14; §7b, «Hecho en la 0.49»):
  - Qué hace, con el visor propio: resaltar, subrayar, tachar y los mensajes para un agente, nuevos o de los que ya traía el
    PDF: hacerlos con lo seleccionado, cambiarles el modo y el color, comentarlos y borrarlos; de las notas y de las marcas
    de otros programas que ya traía el PDF, su comentario; y borrar cualquiera. Lo de la página (menú, ventanitas, teclas,
    pestaña Marcas, bandeja) ya estaba: faltaban `mesaMarcar` y `mesaQuitarMarca`. Avisado al usuario al empezar (comentar y
    borrar notas, cuadros de texto y marcas de otros programas, más de lo previsto: «Si prefieres dejarlo para entonces,
    dímelo»). Sin guardar (la 0.50): duran mientras la pestaña está abierta, también si se vacía (R3) o se recicla su
    documento (R2); al cerrar la pestaña o la app, se pierden.
  - `Marcas.swift`: `FormaMarca`, `MarcaPintada` (la de la 0.48.1, `ResaltadoMesa`, con su forma), `CambioMarca` (dibujo,
    comentario o borrada), `DiarioMarcas` (lo que ha cambiado de cada marca y en qué orden), `Marcas.claseDe`, `aplicar` (la
    lista del PDF con el diario puesto), `franjasPorPagina` y `pintada`; `PintorMarcas.trazos`: también la raya de los
    subrayados y los tachados, opaca, sin multiplicar (1 punto; la del subrayado, de 0,5 a 1,5 sobre el pie del renglón; la
    del tachado, centrada en su mitad: las de PDFium, medidas con la 8193).
  - Motor: `homogeneizar` esconde a PDFium todas las marcas de texto (I13, ampliada) y las borradas del diario, de cualquier
    tipo, pinta encima lo nuevo o cambiado del diario y vuelve al /F de antes de lo que ya no hay que esconder;
    `AnotacionesPDFium.Primera` (el /F y el id de cada anotación la primera vez); `ponerDiario` (I14; las páginas que
    cambian se vuelven a preparar al dibujarlas, también las abiertas de R5); `pintarMarcas` (la de la 0.48.1,
    `pintarResaltados`); `marcasHomogeneizadas` cuenta cada página una vez.
  - Hallado antes de instalar, con la copia en Python de `casos_marcas.py` [Seguro]: al dibujar una página, PDFium agranda
    el /Rect de los trazos a mano (por la mitad de su grosor) y deja las notas en 20 × 20 puntos, y con él cambiaba su id de
    respaldo: borrar un trazo sin /NM ya dibujado no hacía nada. Arreglo: el id de la primera vez (`Primera`), que es el de
    `LectorMarcas`, que no las dibuja.
  - `MesaLectura`: `marcar` (mesaMarcar) y `quitarMarca` (mesaQuitarMarca); en la pestaña, `diario`, `marcasDelFichero` y
    `deFichero`; `cambiar`, `repintarMarcas` y `pedirGeometria`. Al cambiar el dibujo de una página sube su versión (lo
    que el motor dibujó antes ya no vale) y lo que había de ella en el cupo se sigue viendo, `anticuadas`, hasta que llega
    lo nuevo: la página, sus trozos, su pequeña y su miniatura. Las pequeñas de una página con marcas sin guardar no se
    leen ni se guardan en disco (allí están como en el fichero). Al reabrir (R3), el diario va al documento nuevo antes de
    dibujar nada. En `mesa.log`, «lectura marca cambiada», solo con tipos y cuentas.
  - `TCEE.swift`: mesaMarcar y mesaQuitarMarca, también al visor propio. `mesa.js`: el texto de Ajustes › Mesa.
  - Pruebas: 8 más sin PDFium en `PruebasMarcas.swift` (`probarDiario`: el diario, `aplicar`, `claseDe`, `franjasPorPagina`,
    `pintada`, `trazos` y la raya pintada en un mapa); con PDFium, la raya del subrayado, la del tachado y el trazo a mano en
    la página, y 2 más: la página otra vez con un diario (`diarioMarcasPrueba`: una marca del PDF cambiada, otra y el
    trazo a mano borrados, un tachado nuevo y el comentario de una nota) y sin él, como al principio. T = 1666 [Probable:
    contado a mano]. Se pide la prueba fija: toca el dibujo.
  - Instalada el 21/12/2026 a las 9:46 (1666 de 1666, como se contó) y probada: «El resaltado funciona perfectamente, igual
    que el resto de instrumentos». En su prueba no hubo borrados ni un segundo documento (`mesa.log`): borrar y que las marcas
    sigan al vaciar la pestaña quedan para la prueba de la 0.50. Lo que no: el menú de una marca sale encima de toda ella, no
    donde se toca (la 0.50). La prueba fija, válida: 0 atascos y en uso, como máximo, 398 MB (meta, 400 o menos; los 417 de
    la 0.48.1 no se repiten: [Probable] ruido).
- **0.48.1, los resaltados los pinta la Mesa** (20/12/2026; aprobado por el usuario a las 18:43, «Sí», tras su captura de
  las 18:27: «los límites del renglón no están bien delimitados y se solapan con los del siguiente y el anterior»; §7b,
  «Dibujo de los resaltados»):
  - Por qué: en los escaneados con OCR, Acrobat guarda cada renglón con la altura de las letras del OCR (22,4 puntos en el
    tema 9 de CECO, con 13 de un renglón al siguiente: se pisan un 41–43 %), y su apariencia los pinta dentro de un grupo
    transparente, así que allí no se nota. En la 0.48, PDFium los repintaba con el color de la Mesa renglón a renglón y,
    donde dos se pisaban, el color iba dos veces (medido: (242, 206, 117) en vez de (249, 231, 174)).
  - `Marcas.swift`: `Marcas.franjas` (los trozos de un renglón, en una franja; dos renglones que se pisan, partidos por la
    mitad de lo que se pisan), `ResaltadoMesa` y `PintorMarcas` (CoreGraphics: cada marca, un solo trazado y un solo
    relleno, multiplicando con su opacidad).
  - Motor: `homogeneizar` esconde los resaltados a PDFium (el bit Hidden de /F, solo en la memoria; también su color, el
    de la Mesa) y devuelve sus franjas (`Homogeneizado`); la página, el trozo, el recorte y `dibujar` llaman a
    `pintarResaltados` justo después de `FPDF_RenderPageBitmap` (I13); `leer` da como renglones de un resaltado sus franjas
    (el texto de debajo, con los del fichero) y no da por escondidos los que esconde la Mesa.
  - Descartado: cortar los renglones y que los pinte PDFium (el arreglo rápido): PDFium rellena cada rectángulo hasta el
    píxel entero de fuera, y en cada junta queda una fila pintada dos veces (medido a escala 3: una raya de
    (242, 206, 117)).
  - `LibrosEnDisco`: las pequeñas, en `pequenas-400-resaltados` (las de la 0.48 tenían las bandas).
  - Pruebas: 4 más sin PDFium en `PruebasMarcas.swift` (`probarFranjas`: los casos de `franjas` sacados de su copia en
    Python, que las franjas no se pisan y no cambian otra vez, `enMapa` y lo que pinta `PintorMarcas` en un mapa como el
    del motor); con PDFium, un resaltado de tres renglones que se pisan en `CasosMarcas.swift`, pintado una sola vez.
    T = 1656 [Probable: contado a mano]. Se pide la prueba fija: toca el dibujo.
  - Instalada el 20/12/2026 a las 19:27 (1656 de 1656, como se contó) y probada: «Se ve todo genial» (23:14). La prueba
    fija, válida: 0 atascos y en uso, como máximo, 417 MB (la 0.47, 401; la meta, 400 o menos). Los 16 MB de más, sin
    explicar [Suposición: ruido, o las 257 pequeñas que se volvieron a hacer por el nombre nuevo del libro en disco]; se
    vuelve a mirar en la prueba fija de la 0.49 y, si pasa de 410, se busca la causa.
- **0.48, ver y elegir las marcas que ya hay** (20/12/2026; F4, primera versión; el agente que revisaba el código se paró
  sin acabar, a petición del usuario, 17:47: «No hagas esto en cada ronda, no es necesario. Si el programa no compila, lo
  sabemos directamente y podremos corregirlo»; desde entonces, sin agente revisor salvo que lo pida):
  - `Visor/Marcas.swift` (nuevo; sin PDFium): `MarcaPDF` y `LineaMarca` (en el espacio del PDF, I3), `Marcas` (los tipos que
    lee la Mesa, el id de respaldo de MesaMac y de mesa_guardar.py, juntar las de varias páginas por su /NM, la marca bajo un
    punto por sus renglones, por páginas, el ancla del menú, la caja y la zona de la página web, la letra del /DA y el
    diccionario de MesaMac.marcasLeidas), `ColorMarca` (la regla de colores de mesa.js copiada tal cual: `nombre`, `hexDe`,
    `esMensaje`, y desde la 0.48 el tono, con el rojo en el pincel; `paraDibujar`: el color y la opacidad del dibujo de la
    Mesa para Highlight, Underline y StrikeOut, nil para las demás clases), `AdornoMarca`, `VistaContorno`, `VistaSenal`, el
    protocolo `ControlesMesa` (I2: la paleta y el menú son de TCEE.swift) y `CapaControles` (volteada, sin quedarse el ratón
    fuera de sus controles).
  - `Motor.swift`: `AnotacionesPDFium` (`leer`: las anotaciones de una página como marcas, con su color del /C o, si traen
    dibujo propio, del primer relleno o trazo del dibujo; el texto de debajo con `FPDFText_GetBoundedText`; `homogeneizar`:
    `FPDFAnnot_SetAP(…, nil)` y `FPDFAnnot_SetColor` con el color de `paraDibujar`), `DocumentoPDFium.marcas(pagina:)`, el
    dibujo de la Mesa en cada página al cargarla por primera vez en `conPagina` (`homogeneizadas`, otra vez de cero al
    reciclar, R2; `marcasHomogeneizadas` para las pruebas) y `MotorPDFium.leerMarcas(url:desde:hasta:)`: en otro
    FPDF_DOCUMENT que se abre y se cierra en cada tanda (I10: sin guardar punteros; la memoria: +207 MB con De Grauwe leído
    de una vez). El modulemap de CPDFium, con `fpdf_annot.h` (`scripts/instalar_app.sh`).
  - `MesaLectura`: tras abrir, `empezarMarcas` (tandas de 16 páginas, la siguiente al volver al hilo principal y con el motor libre de lo
    que se ve: sin imágenes en camino, sin desplazar ni pellizcar) y el aviso
    «marcas»; la paleta y el menú en `capaControles` (los pone `controles`, que da TCEE.swift; su sitio, el de UserDefaults
    del visor de Apple), `ponerMenu`, `colocarMenu` (sigue al desplazar y al hacer zoom), `ponerHerramienta`; el aviso
    «seleccion» al acabar de seleccionar (`contarSeleccion`, con `textoDeSeleccion`, sacado de `copiar`: el mismo texto que
    ⌘C y los renglones de todas sus páginas en el espacio del PDF) y «vacia» con un clic en nada o fuera de las páginas; un
    clic sin arrastrar que no sigue un enlace elige la marca de debajo (`clicSinEnlace`; el enlace, primero), el doble clic
    sobre una marca manda «marcaPulsada» con doble, el botón derecho y ⌃+clic (`secundario`) hacen lo mismo que el clic, y
    sobre lo seleccionado vuelven a mandar su «seleccion» sin quitarlo; `mesaIr` con recuadro (lo pone a la vista y contesta
    escala y pantalla); `mesaSeleccion` quita también el menú y la marca elegida; los adornos (`adornosMarcas`: la señal de
    comentario y el contorno), en los dos lienzos (`adornosDe`, `adornosCambiados`; en el de capas, `VistaContorno` y
    `VistaSenal`); el ratón sobre la paleta o el menú ilumina su botón (como MesaMac). La prueba fija no lee las marcas
    (`leerMarcasAlAbrir`).
  - `TCEE.swift`: `ControlesDeLaMesa` (PaletaMesa y MenuMesa para el visor propio; lo pulsado, a la página como con MesaMac),
    el Puente lleva mesaMenu y mesaHerramienta al visor propio, y el rojo en `BotonesMesa.colores` y `FilaColores`.
  - `mesa.js`: el aviso «marcas» (las une a las suyas sin repetir ids), `nombreColor` con el tono (desde la 0.48), el rojo en
    `PINCEL` y la tecla 4; con el visor propio, el aviso de los escaneados y la lista vacía sin el recuadro con ⌥; el texto
    de Ajustes › Mesa, al día.
  - `LibrosEnDisco`: las pequeñas, en `pequenas-400-marcas` (las de antes, con el dibujo de cada programa, se borran).
  - Pruebas: `PruebasMarcas.swift` (nuevo; 13 sin PDFium y 6 con él) y `CasosMarcas.swift` (nuevo; de
    `scripts/visor/casos_marcas.py`: un PDF de dos páginas con un resaltado de Acrobat con su dibujo, un subrayado sin /NM,
    un tachado en dos páginas con el mismo /NM, un mensaje, uno escondido, un cuadro de texto, una nota, un trazo, una
    ventanita y un enlace); `ver_mesa.js`, el aviso «marcas», sus colores y la tecla 4. T = 1652 [Probable: contado a mano].
  - Primera instalación (20/12/2026, 18:01): la app compiló, con PDFium y sin él, pero las pruebas no: el `cerca()` de
    `PruebasMarcas.swift` tenía la misma firma que el de `PruebasCoordenadas.swift` («invalid redeclaration»; que fuera
    private no basta, porque el otro se ve desde todos los ficheros). No se instaló nada. Se llama `mismaCaja` y, desde
    entonces, `sintaxis_swift.py --modulos` busca los nombres repetidos entre ficheros (§11).
  - Instalada el 20/12/2026 a las 18:22 (1652 de 1652, como se contó; el corpus, 4822 de 4822) y probada: «Por lo demás,
    todo perfecto». En el registro, las marcas de los cuatro PDF abiertos (De Grauwe 4, el tema 7 de CECO 5, el tema 9 38,
    una factura 1), clics y dobles clics. Lo que no salió bien: en los escaneados con OCR, los resaltados de varios
    renglones, con bandas más oscuras donde se pisan los renglones (arreglado en la 0.48.1).
- **0.47, enlaces, volver y vista previa** (18/12/2026; plan aprobado a las 18:08 con sus cambios: «enlaces externos (web),
  con command y clic se utilizan (como Word); enlaces internos, el mecanismo que propones»; la mano, «solo si se presiona
  command mientras se pasa por encima»; volver, «que fuese un comando/atajo modificable, como el resto»; la vista previa,
  «Bien. me vale»; y las tres partes a la vez, en una sola versión, con un agente que revisa el código; §7, «Enlaces
  (0.47)»; instalada el 20/12/2026 a las 12:08, 1633 de 1633, y probada: «Todo funciona bien»; en el registro, la cita del
  KOF a la página 31 (y 386), la vista previa (560 × 191 puntos), volver con la orden y ⌘+clic a doi.org; la prueba fija,
  válida, 0 atascos y la memoria de la 0.46):
  - Motor: `paginaDe` lee el sitio de los /FitH y /FitBH (y), /FitV y /FitBV (x) y /FitR (la esquina de arriba a la
    izquierda) con `FPDFDest_GetView`; del zoom que pidan, nada. `recorte(pagina:escala:zona:)`: una franja de una página,
    como un trozo. Con /FitH null, PDFium da 0: sin sitio (revisión). En Python, `casos_motor.pagina_de`; el PDF de prueba,
    con cinco enlaces más, y `CasosMotor.swift` vuelto a sacar; `motor.json` del Mac, puesto al día en los enlaces (89 del
    KOF y la JIE ganan su sitio; 48, igual) y, el 20/12, también en el índice (71 entradas de De Grauwe, la JIE y el KOF;
    por eso la 0.47 dio el corpus 4819 de 4822).
  - `Visor/Enlaces.swift` (nuevo; sin AppKit ni PDFium): el enlace bajo un punto (el más pequeño que lo contiene), si un clic
    lo sigue (internos, siempre; web y fichero, con ⌘; correo, teléfono y programas, nunca), el rótulo («Página 31» o
    «⌘+clic: dirección», recortada en medio), el sitio para el registro (nunca la dirección entera), la altura y la x del
    lienzo de un destino, la franja de la vista previa y `HistorialSaltos` (como Atrás y Adelante de un navegador; 50 como
    mucho). `Visor/EnlacesVista.swift` (nuevo): `RotuloEnlace`, `BotonVolver` y `VistaPrevia`, encima de la vista de
    desplazamiento de VistaLectura.
  - `MesaLectura`: los enlaces y la geometría de cada página por la que pasa el ratón (`pedirEnlaces`, 200 páginas); un
    monitor del ratón sin pulsar y de ⌘ (`sobreDocumento`, como `MesaMac.cursor`: sobre una página el movimiento no sigue
    su camino salvo el primero): la mano solo con ⌘ sobre un enlace que se sigue, la barra sobre el texto (letra a menos de
    4 puntos), la flecha en lo demás; el rótulo abajo a la izquierda; la vista previa a los 0,45 s, al zoom de lo que se ve
    (560 puntos de ancho como mucho), debajo del enlace o encima, y fuera al moverse, desplazar, pulsar o cambiar de pestaña.
    Un clic sin arrastrar (sin ⇧, de un solo clic) sigue el enlace al soltar (`soltarRaton`; con los enlaces pedidos al
    pulsar, si aún no estaban): los internos, al sitio, con el zoom que haya y 24 puntos de la pantalla por encima, y antes
    se guarda de dónde se sale; con ⌘, las webs y los ficheros, con el Mac (NSWorkspace). Volver y Adelante: `volver`
    (orden `mesaVolver` del puente) y el botón «← Volver a la página N», mientras haya adónde volver en la pestaña. En el
    registro, `lectura enlace`, `lectura volver`, `lectura adelante` y `lectura vista previa`.
  - Página: `mesa.volver` y `mesa.adelante` (Comandos, sección Mesa), con ⌃⌘← y ⌃⌘→ de fábrica: ⌘[ y ⌘] chocarían en el
    teclado español con ⌘+ (ampliar), ⌘← y ⌘→ son del Mac en los campos de texto y ⌥⌘← y ⌥⌘→ ya cambian de tema en el
    editor; las de Xcode para lo mismo. Con el visor de Apple, `MesaMac.volver` usa el historial de PDFKit.
  - Pruebas: `PruebasEnlaces.swift` (nuevo), 10 sin PDFium, y 5 enlaces más en los casos de PDFium: T = 1633 previsto
    (1284 sin PDFium). La parte web, con `ver_mesa.js` («Todo bien»); `ver_atajos.js` falla igual sin estos cambios (espera
    «Nueva clase» de Idiomas en la nube).
  - Revisión del código por un agente que no lo había visto (sin compilador en la nube): nada que no compile; arreglados
    sus fallos: el rótulo y la vista previa los atraviesa el ratón (`hitTest` nil; antes, con el enlace debajo, el rótulo
    parpadeaba y se quedaba el clic), y el rótulo se aparta a la derecha si queda bajo el ratón; un clic soltado antes de
    que lleguen los enlaces de su página se sigue al llegar, en menos de un segundo (`clicPendiente`); /FitH null, sin
    sitio; la rueda y el pellizco sobre el botón Volver, al documento. Y lo menor: sobre las barras de desplazamiento, la
    flecha y lo de siempre; ⌃+clic (el clic secundario) no sigue enlaces; el registro, sin `Int(…)` que se desborde con un
    PDF mal hecho; el ancho del rótulo descuenta el botón; la vista previa, del tamaño de su imagen y en píxeles enteros
    (I12); una página cuyos enlaces o letras fallan no se vuelve a pedir con cada movimiento. Con el visor de Apple,
    Volver es el historial de PDFKit: se vacía al cambiar de documento y cuenta también los saltos del índice y de la
    búsqueda (no es por pestaña ni solo de los enlaces).
- **0.46, doble y triple clic y ⇧+clic** (18/12/2026; aprobada a las 16:46: «esto habría que hacerlo bien, palabra por
  palabra», «Me gusta mucho la idea» del triple clic por párrafos y «Sí, optamos por esto»; §7, «Doble y triple clic y
  ⇧+clic (0.46)»; instalada el 18/12 a las 17:13, 1618 de 1618; probada a mano a las 17:48: doble y triple clic y
  arrastrar por palabras y por párrafos, también hacia atrás, «Todo genial»; en el registro no hay ningún ⇧+clic ni
  ninguna copia; la prueba fija tras instalar, no válida (el panel estuvo 1,6 s sin verse): 0 atascos, 1 vuelta de más
  de un fotograma y la memoria de la 0.45.2, en uso máx 410 MB):
  - `Visor/Clics.swift` (nuevo; sin AppKit ni PDFium): `palabra` (letras, marcas y cifras seguidas, con el apóstrofo de
    dentro y el punto o la coma entre cifras; el guion parte; partida por el guion de PDFium, con su otra mitad; en un
    signo o un blanco, nada), `parrafo` (con las reglas de copiar, Copiar.salto y las listas; en un renglón de varios
    trozos, el trozo), `unidad` y `extremos` (por unidades: hacia delante, del principio de la del ancla al final de la
    del foco; hacia atrás, al revés).
  - `MesaLectura`: `raton` recibe el NSEvent: `pulsar(_:clics:mayus:)`; con 2 clics, por palabras, y con 3 o más, por
    párrafos, ya al pulsar (sin el umbral del arrastre) y al arrastrar; con ⇧, `alargar`: desde el ancla de lo
    seleccionado con su unidad (`anclaHecha`, que se guarda al acabar y se borra con lo seleccionado) o, sin nada
    seleccionado, desde el último clic sin arrastrar (`ultimoClic`). La línea `lectura seleccionar` añade «por palabras» o
    «por párrafos», «salida: ⇧+clic» y, sin unidad, «nada (ahí no hay palabra)».
  - Python: `palabra`, `parrafo`, `extremos`; `seleccion.py`, `seleccionar(…, clics)` y casos sin «hasta» (un clic). En el
    corpus, 9 casos nuevos (doble clic con signos, con el guion de PDFium en el tema y en De Grauwe, en una coma, en
    cifras; triple clic; doble y triple clic arrastrando, hacia delante y hacia atrás; la celda de una tabla de KOF):
    44 de 44; `seleccion.json` del Mac, nuevo.
  - Pruebas: `PruebasClics.swift` (nuevo), 5 sin PDFium: T = 1618 previsto (1274 sin PDFium). `probarSeleccionCorpus`, con
    los casos de clics.
- **0.45.2, notas al pie al final de lo copiado** (18/12/2026; aprobada a las 14:16, «Sí, me parece perfecto», con lo
  medido en §7, «Notas al pie (0.45.2)»; instalada el 18/12 a las 15:38, 1613 de 1613; corpus 35 de 35 y «copiar: 19 de
  19»; prueba fija: 0 atascos; el usuario copió las págs. 18–20 del tema 3.A.43 a las 16:39 («notas al final 7 renglones»,
  con la nota 3 entera) y a las 16:40: «Todo parece bien»; en lo pegado, las fórmulas salen a trozos y con renglones en
  blanco, que [Probable] son piezas de llaves grandes que el PDF guarda como caracteres sin dibujo):
  - `Visor/Notas.swift` (nuevo; sin AppKit ni PDFium): `dePagina` (las letras de las notas de una página, sin lo que
    Repetidos da por cabecera, pie, número de página o artefacto), `empiezaLlamada`, `separarLlamada`, `altoTexto` y
    `copiar` (lo demás y, tras un renglón en blanco, las notas; sin mover si lo seleccionado empieza en una nota).
  - Cambio sobre lo aprobado, al hacerlo: son notas los bloques de la zona (renglones solapados con huecos de hasta 0,8
    altos) con algún renglón con llamada, no solo desde el primero con llamada; así entra lo que sigue de una nota de la
    página anterior (la nota 3 del tema 3.A.43, en la p. 19, se quedaba en el cuerpo) y las notas cuya llamada leyó mal el
    OCR (la 15 de De Grauwe, «JS»), y salen el rótulo y la fuente de una figura que la regla anterior tomaba por nota
    (De Grauwe, pp. 147–148). Los rótulos y su bloque no cuentan, salvo un renglón con llamada.
  - `Copiar.texto(…, notas:)`: cada renglón con llamada empieza renglón (salto «nota») y la llamada pegada se separa;
    `CuentasCopia.notas`; la línea `lectura copiar` añade «notas al final N renglones». `MesaLectura.copiar(listo:)` lee
    siempre las dos páginas de antes y después (para quitar lo repetido antes de buscar notas, también en una sola página).
  - Python: `empieza_llamada`, `separar_llamada`, `alto_texto`, `notas_pagina`, `copiar_con_notas`, `copiar(…, notas=True)`;
    `seleccion.py`, la copia con las notas al final. En el corpus, «smi-nota-al-pie» lleva ahora un renglón en blanco
    antes de su nota: `seleccion.json` del Mac, nuevo. Notas halladas: BdE SMI 20 de 47 páginas, BdE swaps 15 de 32, KOF
    12 de 32, JIE 9 de 13, el tema 7 de 33, De Grauwe 81 de 257, las diapositivas 1; BCE, el escaneado y girado, ninguna.
  - Pruebas: `PruebasNotas.swift` (nuevo), 7 sin PDFium: T = 1613 previsto (1269 sin PDFium). `probarSeleccionCorpus`
    copia con las notas al final.
- **0.45.1, cabeceras y pies también en los escaneados** (15/12/2026; aprobada a las 00:01, «Sí», tras lo visto en el Mac
  con el libro de De Grauwe y lo medido, §7, «Cabeceras y pies (0.45) en el Mac y propuesta de la 0.45.1»; instalada el
  17/12 a las 14:41, 1606 de 1606; corpus 35 de 35 y «copiar: 19 de 19»; prueba fija como la de la 0.45: 0 atascos,
  procesador de la app 21,2 s, en uso máx 397 MB; el usuario, a las 14:50: «Todo perfecto», pero en el registro de este Mac
  no hay ninguna selección ni copia con la 0.45.1, así que la regla nueva queda por probar a mano):
  - `Repetidos.swift`: se compara la clave (`clave`: solo letras y #, sin blancos ni signos); dos renglones dicen lo mismo
    (`iguales`) si sus claves son iguales o se parecen al menos 0,8 (`parecido`: la subsecuencia común más larga entre las
    letras de la más larga, como Lin) con el alto ± 20 %; la altura puede cambiar ± el mayor de 1 alto y el 2,5 % del alto
    de la página (`RenglonFranja.tolerancia`); y los renglones justo debajo de un rótulo (hueco de −0,5 a 0,8 altos,
    solapados, alto ± 20 %, `delRotulo`) son del rótulo y no cuentan. `franjas` lee ahora el texto de todos los renglones
    (para saber qué es rótulo), no solo de los de las franjas.
  - La copia en Python (`clave`, `parecido`, `del_rotulo`, `iguales`), función a función. En el corpus de la nube:
    De Grauwe de 120 a 303 renglones quitados (la cabecera fuera en 197 de sus 214 páginas con texto), el escaneado de
    1981 de 7 a 55, las diapositivas de 9 a 10, BdE SMI de 45 a 38 (se quedan los títulos de los recuadros); los demás,
    igual. Los casos de `seleccion.json`, igual (35 de 35): el del Mac no cambia.
  - Pruebas: 3 más en `PruebasRepetidos.swift` sin PDFium (clave y parecido; la cabecera de un escaneado, un error del
    OCR y lo parecido solo con el mismo alto; el bloque de un rótulo), y las franjas con su clave y su tolerancia:
    T = 1606 previsto (1262 sin PDFium).
- **0.45, cabeceras, pies y números de página fuera entre páginas** (14/12/2026; aprobada a las 23:06, «Bien, vamos con la
  siguiente», sin el ajuste para copiarlo todo, «No hace falta esto»; las notas al pie, en la 0.45.1; la regla y lo medido
  en §7, «Cabeceras y pies (0.45)»; instalada a las 23:30, 1603 de 1603 a la primera; en el corpus del Mac, 35 de 35 y
  «copiar: 19 de 19», con «tema-entre-paginas» ya sin el número de página; la prueba fija, la primera sin bajo consumo y
  nueva referencia: 0 atascos, procesador de la app 21,1 s (0.44: 24,0), en uso máx 410 MB (igual), 2 páginas en blanco
  al alejar (0.44: 0; [Probable] no viene de la 0.45, que no toca el dibujo); a las 23:34, aún sin probar a mano):
  - `Visor/Repetidos.swift` (nuevo; sin AppKit ni PDFium): `Repetidos.franjas` (los renglones enteros en el 10 % de arriba
    o de abajo de la caja de la página, sin rótulos de figuras y tablas, `esRotulo`, ni girados), `repetidos` (el mismo
    renglón en una página a 1 o 2 de distancia: misma franja, texto igual con las cifras como #, `mascara`, y ± 1 alto de
    altura), `deLaPagina` (eso y los artefactos) y `quitar` (solo si lo seleccionado pasa de una página a otra, y nunca el
    renglón donde empieza o acaba). `BordesPagina`: los renglones de las franjas y los artefactos de una página.
  - Motor: `artefactos(pagina:)` y `textoYArtefactos(pagina:)` (las letras con la marca «Artifact» de su objeto, con
    `FPDFText_GetTextObject` y las marcas, en la misma carga del texto).
  - Lo pintado: `Seleccion.pagina(…, quitar:)` deja fuera los trozos que quedan enteros en lo quitado. `MesaLectura` guarda
    los bordes de las páginas leídas (`bordesPaginas`, 200 páginas en total; fuera los de un documento al cerrarlo o
    vaciarlo y, con el aviso grave, los de las pestañas que no están a la vista); los pide al motor de una vez
    (`pedirBordes`; con lo seleccionado en una sola página ya se piden los de 3 páginas antes y después, para que al pasar
    a la de al lado no se vea la cabecera pintada un momento). `CajasSeleccion` lleva lo quitado; la línea `lectura
    seleccionar` añade `cabeceras y pies fuera N`.
  - Copiar: `MesaLectura.copiar(listo:)` lee una vez cada página de lo seleccionado y las dos de antes y después
    (`textoYArtefactos`) y quita lo de `Repetidos` de cada página; `Copiar.texto` junta el último renglón de una página con
    el primero de la siguiente con la regla de siempre, sin lo que compara sitios (`saltoEntrePaginas`: tabla, girado,
    tamaño, corto y lista), así que el párrafo que sigue en otra página sale junto. La línea `lectura copiar` añade
    `cabeceras y pies quitados N`.
  - Python: `seleccion_regla` (`mascara`, `es_rotulo`, `franjas`, `repetidos`, `tramos`, `de_la_pagina`, `quitar`,
    `salto_entre_paginas`; `seleccion_pagina(…, quitar)`) y `seleccion.py` (`Pagina.caja_giro`, `Pagina.artefactos`, y
    `seleccionar` con lo quitado entre páginas). En el corpus, el caso «tema-entre-paginas» ya no lleva el número de
    página «5» (ni en lo esperado ni en la copia; 3 recuadros): `seleccion.json` del Mac, nuevo.
  - Pruebas: `PruebasRepetidos.swift` (nuevo): 8 sin PDFium (máscara, rótulos, franjas, vecinas, la excepción de los
    extremos, tramos, copiar dos páginas sin cabecera ni pie, la línea del registro) y 2 con PDFium (un PDF etiquetado
    hecho a mano, con la cabecera como artefacto, y el PDF de prueba del motor, sin ninguno); en `PruebasCopiar.swift`,
    el salto entre páginas pasa a ser 2 (el párrafo sigue; salto tras corto, tamaño o lista, y la palabra partida unida):
    T = 1603 previsto (1259 sin PDFium). `probarSeleccionCorpus` quita lo mismo en los casos entre páginas.
- **0.44, copiar** (14/12/2026; normas aprobadas a las 22:35, «empecemos con estas normas, me parecen razonables», tras la
  investigación y las medidas de §7, «Copiar (0.44): lo que hacen otros y lo medido»; instalada a las 22:51, 1592 de 1592;
  el usuario, a las 22:56: «funciona muy bien»):
  - `Visor/Copiar.swift` (nuevo; sin AppKit ni PDFium): `Copiar.texto(paginas:)` junta los renglones de un párrafo con un
    espacio y une sin guion la palabra partida (el guion de PDFium se queda si detrás va una mayúscula o una cifra); no se
    juntan (`salto`) si alguno tiene partes separadas (tablas y fórmulas, tal cual), va girado, cambia el alto más de 0,2,
    hay más de 0,8 altos de hueco, el siguiente está en otro sitio, al renglón le faltan más de 2 altos hasta el borde de
    su columna o el siguiente empieza lista (`empiezaLista`); entre páginas, salto (hasta la 0.45). Limpieza: ligaduras a
    letras, fuera guiones blandos y letras sin texto, blancos juntos. `Copiar.linea`: lo que dice el registro, solo cuentas.
  - `MesaLectura.copiar(listo:)`: con algo seleccionado en la pestaña a la vista, lee en la cola del motor las letras de
    cada página de lo seleccionado (las de en medio pueden no estar en R6), hace el texto con los trozos y la regla de
    columnas, y en el hilo principal lo pone en el portapapeles (`NSPasteboard`, texto llano) y lo dice en el registro
    (`lectura copiar doc=N: C caracteres de P págs., R renglones, J juntados; saltos …; guiones quitados Q, dejados D…;
    T ms`, nunca el texto); después, R2. El puente: `mesaCopiar` contesta cuando acaba (`{n}`; si el motor falla, `{ok:
    false, codigo: "motor", error}`); la página ya decía «Copiado: N caracteres».
  - La copia en Python, `seleccion_regla.copiar` (función a función); `seleccion.py` compara «copia» en los casos que la
    traen y la escribe con `--escribir-copias FICHERO` (no en las facturas). En el Mac, `seleccion.json` del corpus lleva
    «copia» en 19 de sus 35 casos (los 16 de las facturas, sin ella); al instalar, la línea del corpus dice «copiar: X de
    19».
  - Pruebas: `PruebasCopiar.swift` (nuevo): 12 sin PDFium (letras hechas a mano: párrafo, guion, mayúscula, título, lista,
    tabla, limpieza, páginas, un trozo, la columna de fuera, el guion final, listas, mayúsculas, la línea del registro y la
    página 1 del PDF de prueba con las letras de CasosMotor.swift, lo que da la copia en Python) y 1 con PDFium (esa
    página con el motor): T = 1592 previsto (1250 sin PDFium). Nube: lo esperado, con la copia en Python; `seleccion.py`
    35/35 con las copias; sintaxis; instalador simulado.
- **0.43.2, las páginas nítidas en IOSurface** (14/12/2026; aprobada a las 10:01, «Vamos con el siguiente», tras la
  investigación de §9, «IOSurface y la memoria: lo que hacen otros»; instalada a las 10:17, 1579 de 1579; quita los
  atascos: de 285 a 0, §9, «Resultado de la 0.43.2»; sin la reserva, conforme el usuario a las 10:21, «Bien»):
  - Con el lienzo por capas, el motor dibuja las buenas y los trozos directamente en una IOSurface (`MapaMotor`,
    `SuperficiePagina`: BGRA, filas alineadas, marcada sRGB con `IOSurfaceColorSpace`, como WebKit), bloqueada mientras
    PDFium escribe. La imagen (CGImage) se hace sobre esa misma memoria, sin copia (`MotorPDFium.imagen(superficie:)`), y
    queda apuntada en `Superficies` con su proveedor de datos; `DuenoSuperficie` la cuenta en ImagenesVivas y la borra del
    apunte al soltarse la imagen. A la capa se le da la superficie (`VistaPagina.contenido`), no la imagen: Core Animation
    ya no la copia en el hilo principal [Probable: lo dice la prueba fija].
  - Las versiones pequeñas, las fotos de R3, las del disco y el lienzo de antes siguen con imágenes, como antes. R3 lee la
    imagen con la superficie bloqueada para leer (`FotoPestana.reducir`). La línea `memoria desglose` añade `en IOSurface
    N (M MB)`. Si el sistema no da la superficie, se dibuja en memoria nuestra, como en la 0.43.
  - La reserva de superficies que se vuelven a usar, propuesta a las 09:41, se deja fuera: [Probable] ahorra poco (crear
    una superficie cuesta del orden de 1 ms en el hilo del motor, frente a 20–100 ms de dibujar la página) y guardaría
    memoria ya soltada, contra lo acordado el 10/12 (que la memoria vuelva al sistema en el acto, 0.24). Se dice al
    usuario; si la prueba enseña que crear superficies cuesta, se añade, como la de WebKit (`IOSurfaceIsInUse`).
  - Riesgo por mirar a ojo: que la página salga del revés o con otros colores en la capa (con la imagen salía derecha);
    [Probable] no: Wine cambió así sus capas sin voltear nada.
  - Pruebas: 5 nuevas sin PDFium (`probarSuperficies`: la superficie, la imagen con sus píxeles, el apunte y la cuenta, lo
    que va a la capa y que todo se suelta con la imagen) y 2 con él (la página y un trozo en IOSurface, con los mismos
    píxeles): T = 1579 previsto (1238 sin PDFium). Nube: sintaxis; instalador simulado.
- **0.43.1, el desplazamiento al borde empieza despacio de verdad** (14/12/2026; el usuario, a las 09:38: «Va
  inmediatamente demasiado deprisa, que vaya más lento al principio»; instalada a las 09:50, 1572 de 1572; probada a las
  10:01: «ahora sí va bien»):
  - [Seguro] Era un error de la 0.42: `Medidas.ahora()` da milisegundos y `MesaLectura.vueltaBorde` los usaba como
    segundos. Así, la velocidad estaba en lo más alto desde la primera vuelta del reloj (2400 puntos por segundo, por la
    hondura de 0,5 a 4) y cada vuelta contaba 50 ms (el tope) en vez de unos 17: unas tres veces lo que apuntaba. En el
    registro, los «s» eran ms (§9, «Resultado de la 0.43»). Las pruebas de la 0.42 solo miraban `AlBorde.velocidad`, con
    segundos, y no lo vieron.
  - Ahora cada vuelta la cuenta `AlBorde.paso`, que recibe los instantes en milisegundos y los pasa a segundos; la línea
    `lectura al borde`, en segundos. Los números aprobados no cambian: al empezar, de 30 a 60 puntos por segundo (de 1,5 a
    3 renglones a zoom 1,4), el doble a los 0,6 s, unos 117 puntos en el primer segundo junto al borde y lo más deprisa a
    los 3,7 s (2400; fuera, hasta 6000).
  - Pruebas: 4 nuevas en `probarAlBorde` (la primera vuelta, a los 600 ms, tras un parón y el primer segundo entero): T =
    1572 previsto. Nube: la cuenta simulada en Python (116,95 puntos en el primer segundo); sintaxis; instalador simulado.
- **0.43, las páginas sin copia al enseñarlas** (14/12/2026; aprobada a las 09:30, «vamos», tras la investigación de §9,
  «Atascos del lienzo por capas: lo que hacen otros»; instalada a las 09:38, 1568 de 1568; no quita los atascos: §9,
  «Resultado de la 0.43»):
  - Las imágenes de página y de los trozos del zoom alto tienen las filas alineadas como pide la memoria de la tarjeta
    gráfica (`MotorPDFium.filaAlineada`, con `IOSurfaceAlignProperty`; antes, `ancho × 4` justos) y van en sRGB
    (`MotorPDFium.espacioColor`; antes, DeviceRGB, que macOS porta igual); también la foto de R3 (`FotoPestana.reducir`).
    El relleno de cada fila queda en blanco y no se ve; el cupo ya contaba `bytesPerRow × alto`.
  - [Probable] Así Core Animation puede pasar cada página nítida al servidor de ventanas sin copiarla ni convertirla en el
    hilo principal: las vueltas lentas de unos 20–25 ms por página (al bajar, 146 de 146 en la 0.42) deberían bajar a
    casi ninguna. Si no basta, el paso siguiente es dibujar en IOSurface (§9).
  - Se compara con la prueba fija de la 0.42 en el mismo estado del Mac (bajo consumo sí: 298 atascos).
  - Pruebas: `mismosPixeles` compara fila a fila sin el relleno; 3 nuevas (filas alineadas y sRGB de la imagen ligera, y
    filas alineadas de los trozos): T = 1568 previsto (1229 sin PDFium, sin cambio). Nube: sintaxis; instalador simulado.
- **0.42, desplazar al llegar al borde arrastrando** (12/12/2026; aprobada a las 11:02, «me parece bien esa forma de
  implementación», tras la investigación de §7, «Desplazar al llegar al borde»; instalada el 14/12 a las 09:22, 1565 de
  1565; la prueba fija, §9, «Resultado de la 0.42»; el desplazamiento al borde, aún sin probar a mano):
  - Al arrastrar, si el ratón entra en una franja de 20 puntos junto al borde de arriba o de abajo de lo que se ve (y de
    los lados, si con el zoom hay algo que desplazar a lo ancho) yendo hacia él, o sale fuera, lo que se ve se desplaza y
    la selección sigue creciendo, también de una página a otra (§7, «Regla de columnas»: entre páginas, el orden del
    texto). Cada vez más deprisa mientras siga ahí; más aún cuanto más hondo o más fuera. Se para al volver el ratón o al
    soltarlo. La cuenta, en `AlBorde.swift` (sin AppKit); el reloj (60 vueltas por segundo), en `MesaLectura`
    (`mirarBorde`, `vueltaBorde`, `pararBorde`), y `VistaLectura.desplazarPor`. Lo que no se mueve por el encaje al píxel
    pasa a la vuelta siguiente, así que hasta 30 puntos por segundo se mueve parejo.
  - Velocidad (de prueba, se afina con el usuario): 60 puntos de la pantalla por segundo al empezar, el doble a los 0,6 s,
    1560 a los 3 s y como mucho 2400 (tres pantallas por segundo) por el tiempo; a medias en el borde de dentro de la
    franja y, fuera, una vez más por cada 40 puntos, hasta cuatro; nunca más de 6000. En el borde: una pantalla en 2,2 s,
    cinco en 4 s, veinte en 8,5 s.
  - Registro: al pararse, `lectura al borde doc=N: hacia abajo; T s, P puntos de la pantalla, lo más deprisa V por
    segundo; páginas A→B`.
  - A petición del usuario (11:02, «¿tiene algún sentido? Si no lo tiene, haz solo una»), la prueba fija hace una sola
    corrida, con el lienzo por capas: la del lienzo de antes ya no decide nada y doblaba el rato. A cambio, apunta cómo
    estaba el Mac al empezar y al acabar (`PruebaFija.estadoMac`: el modo de bajo consumo y el calor que dice macOS), en
    su línea, en el JSON y en `prueba_fija.py` (fila `Mac: bajo consumo, calor`). El instalador dice «unos 2 minutos».
  - Pruebas: `probarAlBorde` (12): T = 1565 previsto (1229 sin PDFium). Nube: la cuenta, simulada en Python; sintaxis
    (tree-sitter); el instalador simulado y la página de la Mesa.
- **0.41, la regla de columnas** (11/12/2026; aprobada a las 22:37, «Genial. Vamos.»; decisión 6 de F3; probada el 12/12 de
  00:36 a 00:43):
  - Probada: al instalar, 1553 de 1553, el corpus 4822 de 4822 y la selección 35 de 35. A mano (00:42–00:43, «Hecho.», sin
    pegas), en su factura: de «Cantidad» al «1» de su columna, solo esa columna (`columnas de 247 a 281: 21 trozos
    fuera`); de «Número NIF:» hacia la derecha, filas; de «N°» a lo largo de la cabecera, la cabecera entera; el bloque de
    la dirección, entero; en otro documento, prosa y de una página a otra, sin franja. La prueba fija, como la 0.40 (los
    atascos del lienzo por capas siguen cerca de 300): §9, «Resultado de la 0.41».
  - Dentro de una página, la franja va, a lo ancho del renglón, del trozo donde empieza lo seleccionado al trozo donde
    acaba (los trozos de lo pintado, enteros). Si en lo seleccionado de la página hay partes lado a lado (un renglón con
    trozos dentro y fuera de la franja), solo quedan los trozos que la tocan: hacia abajo por una columna, esa columna; de
    una columna a otra, las de en medio (en diagonal, una escalera, de la letra de salida a la de llegada); de punta a
    punta, filas enteras. Sin partes lado a lado (prosa, columnas guardadas una detrás de otra) y entre páginas, el orden
    del texto, como la regla v0. §7, «Regla de columnas».
  - Lo que falló en la 0.40 con su factura (de «N°» al «1» de la fila, toda la cabecera) da ahora «N°» y «1»; de «Número
    NIF:» a la columna de la derecha sigue por filas (cruza el hueco). Las tres imágenes que aprobó (columna (2) de la
    tabla 6 del KOF, la mitad izquierda de la tabla 1 y los huecos) salen igual con la regla de la app (en la nube, con su
    copia en Python).
  - Los trozos se calculan una vez por página, con sus renglones enteros (`Seleccion.trozos`; en la 0.40, con el tramo), y
    se guardan con sus letras (R6, `LetrasRecientes.trozos`; cuentan en la línea `memoria`). Lo pintado ya no cambia de
    forma al arrastrar: con la 0.40 salía distinto en 50 de 1440 tramos al azar del corpus, en fórmulas y en renglones en
    el límite del hueco.
  - Código: `Seleccion.swift` (`TrozoPagina`, `FranjaColumnas`, `SeleccionDePagina`, `SeleccionTexto.franja`; `trozos`,
    `trozoDe`, `franja`, `toca`, `pagina`, `seleccionadas`, `texto(_:indices:)`; `cajas` queda para las pruebas, sin la
    regla), `MesaLectura` (la franja en cada arrastre, `CajasSeleccion` con la franja y lo que queda fuera) y
    `probarSeleccionCorpus`; en Python, `seleccion_regla.py` (`trozos_pagina`, `trozo_de`, `franja`, `franja_de`,
    `seleccion_pagina`, `seleccionadas`) y `seleccion.py`. Ajustes › Mesa: «selecciona texto arrastrando (desde la 0.41, en
    las tablas, solo las columnas por las que pasa)».
  - Registro: la línea `lectura seleccionar` añade `; columnas de X a Y: N trozos fuera` cuando lo seleccionado va en una
    página.
  - Pruebas: `probarColumnasSeleccion` (una tabla de 3 × 3 hecha a mano, 20) y R6 con los trozos (5): T = 1553 previsto
    (1217 sin PDFium). Corpus: 35 casos (7 nuevos: `leroy-columna-n`, `leroy-etiquetas`, `leroy-etiquetas-y-valores`,
    `kof-tabla6-columna`, `kof-tabla6-columna-al-reves`, `kof-tabla6-dos-columnas` y `kof-tabla1-mitad`;
    `obramat-tabla-vertical` cambia: ahora solo la columna de la descripción). Nube: `seleccion.py` 35/35; las pruebas
    nuevas, simuladas con `seleccion_regla.py`; sintaxis.
- **0.40, seleccionar arrastrando** (11/12/2026; aprobada a las 15:45, «vamos»; instalada a las 22:21, 1528 de 1528, el
  corpus 4822 de 4822 y la selección en el corpus 28 de 28; probada a mano de 22:26 a 22:29: «Selecciona perfectamente»;
  la prueba fija, de 22:23:15 a 22:26:22, válida: §9, «Resultado de la 0.40»):
  - La regla v0 (§7) pasa a la app: `Visor/Seleccion.swift` (`LetraDePagina`, `SeleccionTexto`, `Seleccion`,
    `LetrasRecientes`), copia de `scripts/visor/seleccion_regla.py`, que es la que usa ya `seleccion.py`. La letra de cada
    punto se calcula en el hilo principal (`Seleccion.letraEn`, una copia de `CPDF_TextPage::GetIndexAtPos` en `Float`; la
    de Python dio lo mismo que `FPDFText_GetCharIndexAtPos` en 45 900 puntos de 10 PDF del corpus), así que el arrastre no
    espera al motor, que puede estar dibujando.
  - Lo seleccionado se pinta partido en los huecos grandes (decisión 2): un hueco de más de 1 vez el alto holgado mediano
    del renglón con un espacio generado o sin espacio, o de más de 3 con un espacio de verdad del PDF. La regla de 0,65
    que se midió en la tabla 6 del KOF partía la prosa justificada (15 de 118 renglones de prosa del KOF y 117 de 134 del
    escaneado de 1981; con la nueva, 3 y 5, y son cabeceras y columnas de verdad): §7, «Huecos al pintar».
  - Ratón: el lienzo (`LienzoLectura.mouseDown/Dragged/Up` → `alRaton`) avisa a `MesaLectura`. Pulsar sobre una página
    empieza una pulsación; a los 3 puntos de pantalla es un arrastre; un clic sin arrastrar quita lo seleccionado, como en
    Vista Previa. El foco es la página más cercana al ratón, sin salir de lo que se ve (desplazar al llegar al borde: 0.42). Con cualquier herramienta de la paleta (en el visor de prueba no se ve: es del de Apple). Sin aviso `seleccion` a
    la página hasta F4 (su menú y las marcas): Esc no la quita, porque la página no sabe que la hay.
  - Pintado: en el lienzo por capas, una `VistaSeleccion` por recuadro (el color de acento del Mac al 30 %: con el azul, el
    papel queda como una selección de Vista Previa y la letra, azul muy oscuro); en el de antes, multiplicando el color de
    selección del Mac. Los recuadros se calculan solo para las páginas de la zona del lienzo por capas y se guardan con su
    tramo y las letras de la página: al desplazarse, solo los de las páginas que entran.
  - R6 hecho (§9, «Memoria»): las letras de las 10 últimas páginas usadas, en total (`LetrasRecientes`); se piden al motor la
    primera vez que se pulsa o se arrastra sobre una página, o cuando entra en la zona una página de lo seleccionado. Fuera
    las de un documento al cerrarlo o vaciarlo (R3: lo seleccionado se queda, sus recuadros siguen valiendo; si al
    reabrir el fichero cambió, fuera); con el aviso grave, solo se quedan las de la pestaña a la vista. Línea `memoria`:
    `letras L págs. (K KB)`.
  - Puente: `mesaCopiar` con algo seleccionado contesta «Copiar lo seleccionado aún no está en el visor de prueba…» (sin
    nada, `{n: 0}`, como antes); `mesaSeleccion` la quita (§6). Ajustes › Mesa: el motor de prueba «lee y, desde la 0.40,
    selecciona texto arrastrando, aún sin copiar».
  - Registro: `lectura seleccionar doc=N: de la letra i de la página p a la j de la página q; R recuadros en P páginas;
    salida: <cómo>; llegada: <cómo>; T ms desde que se pulsó` (cómo: `debajo`, `a menos de 10|20 pt`, `la más cercana, a D
    pt`), o `… nada (la página P no tiene texto)`; `lectura letras doc=N página P: <fallo>`. Sin el texto seleccionado.
  - Pruebas: `Pruebas/PruebasSeleccion.swift` (orden y tramos; la letra de los 80 puntos de `CasosMotor.swift` y la regla v0
    con 7 puntos de su página 1; lo que se pinta con 3 tramos de esa página, lo mismo que `seleccion_regla.py`, y 13 casos
    hechos a mano; R6; con PDFium, una rejilla de unos 15 000 puntos del PDF de prueba frente a
    `FPDFText_GetCharIndexAtPos`): T = 1528 (1192 sin PDFium), lo que dio el Mac. Corpus, solo informa: los puntos
    de cada muestra también con la copia y los 28 casos de `seleccion.json` con la regla de la app
    (`probarSeleccionCorpus`). Nube: `seleccion.py` 28/28; sintaxis; instalador simulado 11/11; `ver_mesa.js`, «Todo bien».
  - Casos nuevos en `seleccion.json` (11/12/2026): `kof-tabla6-fila` (6 trozos, uno por celda), `kof-tabla6-errores` (5),
    `kof-tabla6-cabecera` (9: «Interpersonal», «Informational» y «Cultural» casi se tocan), `kof-prosa-justificada` (4: tres
    renglones y el final de la palabra partida) y `jie-prosa-estirada` (1); y `trozos` en 6 de los de antes.
  - Probada a mano (22:26–22:29; 18 líneas `lectura seleccionar`, en De Grauwe, también de la página 1 a la 2, y en la
    factura de Leroy, la misma que `factura-leroy` del corpus). Dos cosas del usuario (22:29):
    - Al llegar al borde arrastrando, la página tiene que desplazarse, «y cada vez más rápido» (estaba en la 0.44;
      adelantado a la 0.42, solo, con su visto bueno a las 22:37).
    - Columnas, «en algunas partes funciona bien la columna, en otras no» (tres capturas): el bloque de la dirección
      (letras 341–476, 6 recuadros) salía solo porque el PDF guarda cada bloque entero; de «N°» al «1» de la primera fila
      de la tabla (890–1087) cogió la cabecera entera, 22 recuadros: es la regla de columnas de la 0.41 (decisión 6), y el
      caso, `leroy-columna-n`, para sus pruebas. De «Número NIF:» a la columna de la derecha (552–810, la llegada a 22 pt
      del «5» de «25») cogió los dos lados por renglones: lo que manda la decisión 6 al cruzar el hueco.
- **Lienzo por capas antes de F3 (camino B)** (decidido por el usuario el 11/12/2026 a las 11:05: «recomiendas entonces
  construirlo nosotros. Me parece razonable, lo apruebo»; pide el trabajo bien separado de lo hecho, para arreglar fallos
  deprisa, explicado y probado por Claude en lo posible). Por qué: lo que queda (la memoria máxima bajando deprisa y las
  enganchadas al alejar desde el zoom máximo) viene de pintar todas las páginas en un solo lienzo (`LienzoLectura.draw`):
  AppKit guarda lo pintado sin que podamos soltarlo (§9, «Resultado de la 0.35») y el zoom se recalcula con el procesador.
  Con una capa por página (`CALayer` con la imagen como `contents`), la tarjeta gráfica hace el zoom y la imagen se suelta
  al quitar la capa. Plan propuesto (11:1x), una versión por paso, el lienzo de ahora intacto y un interruptor para volver:
  0.36, punto de partida (fuera la regla de la 0.35; se queda el recorte) y la prueba fija automática (`PruebaFija`, en su
  ventana, tras instalar: mismo libro del corpus, mismo zoom y mismos movimientos; memoria, segundos de procesador, atascos,
  vueltas largas y páginas en blanco); 0.37, `LienzoCapas` con páginas enteras tras Ajustes › Mesa › Lienzo, y la prueba
  fija mide los dos; 0.38, trozos, lo hallado y la versión pequeña en capas; 0.39, por defecto si gana y el usuario lo da
  por bueno (el de ahora, de reserva hasta F5). Metas en la prueba fija: en uso ≤ 400 MB siempre y lo retenido ≈ 0; menos
  segundos de procesador que el lienzo de ahora; ninguna vuelta > 50 ms al alejar desde 8; sin empeorar lo demás.
- **0.39, el lienzo por capas es el de siempre** (11/12/2026; paso 4 del camino B, aprobado por el usuario a las 14:23:
  «Sí. Vamos con ello»; antes, a las 14:16, sobre la 0.38: «Por mi no hay problema»; gana en memoria, en lo retenido, en
  los parones al alejar y en páginas en blanco, y pierde un 6 % de procesador y en fotogramas tardíos, que el usuario no
  nota: §9, «Resultado de la 0.38»; instalada a las 14:46, 1394 de 1394; la Mesa abrió con el lienzo por capas sin
  elegirlo; la prueba fija, de 14:46:26 a 14:49:33, válida: §9, «Resultado de la 0.39». Con ella acaba el camino B).
  - Sin `lienzo` en `mesaReiniciar` (o con cualquier valor que no sea `ahora`), el puente pone el lienzo por capas
    (`MesaLectura.lienzoPorCapas`); el de antes, solo con `lienzo: "ahora"` (§6). En la página, `tcee.mesaLienzo` sin
    guardar vale `capas`.
  - Ajustes › Mesa › Lienzo: «Por capas» y «El de antes (de reserva)», con su explicación; la nota dice «con el lienzo de
    antes» cuando se usa ese. Las líneas `motor de la Mesa` y `lectura lienzo` dicen «por capas» o «el de antes (de
    reserva)». Los valores guardados no cambian (`capas`, `ahora`), ni los nombres en la prueba fija (`de ahora`, `por
    capas`; JSON `…-ahora|capas.json`), para comparar con lo de antes.
  - El de antes, de reserva hasta F5 (entonces se quita, con su interruptor). La prueba fija sigue midiendo los dos.
    `VistaLectura.porCapas` sigue empezando en `false`: lo decide `ponerLienzo` al cargar la página y en cada pasada de la
    prueba fija.
  - Pruebas: 1 más en `probarLienzoCapas` (`lienzoPorCapas`: sin valor, `capas` o vacío, por capas; `ahora`, el de antes):
    T = 1394 (1060 sin PDFium). `ver_mesa.js`: por defecto pide el lienzo por capas; elegir el de antes se guarda y se
    pide al recargar; y vuelta a por capas.
- **0.38, trozos y lo hallado en el lienzo por capas, y la medida de los fotogramas tardíos** (11/12/2026; paso 3 del
  camino B, aprobado por el usuario a las 13:33: «Bien»; con la 0.37 probó el lienzo por capas a mano y no vio nada raro:
  «parece que va muy fino», páginas «Todas en orden», «Ningún tirón aparente»; instalada a las 13:52, 1393 de 1393; la
  prueba fija con los dos lienzos, de 13:53:06 a 13:56:12, válida: §9, «Resultado de la 0.38»; el usuario probó a mano el
  zoom alto con el lienzo por capas, a las 14:01: «Bien, parece que funciona»).
  - Trozos del zoom alto (`LienzoCapas.actualizar`): en cada página con trozos a la escala de ahora (`trozosDe`, como en el
    lienzo de ahora, y solo si caen píxel a píxel: con `Encaje.sitio` exacta; durante un pellizco no, y se ve la página
    entera estirada), una vista por trozo (`VistaPagina` con `esTrozo`: sin papel ni borde) justo encima de la de su página
    (`addSubview(_:positioned: .above, relativeTo:)`), en `LienzoCapas.sitioTrozo` (las mismas cuentas que el lienzo de
    ahora: a ×2, medio punto por píxel). Van por página, ancho de la página en píxeles y esquina del trozo
    (`ClaveVistaTrozo`) y se sueltan (`soltarTrozo`: `vaciar` y a la reserva) cuando dejan de estar.
  - Lo hallado (`hallazgosDe`): una vista por hallazgo (`VistaHallazgo`; `ClaveHallazgo`, página y número), encima de todo,
    en `LienzoCapas.sitioHallazgo` (el recuadro desde la esquina del marco de la página, como en el lienzo de ahora), con
    solo un color de fondo en su capa, sin imagen: el amarillo del rotulador o el naranja del actual, con opacidad 0,4
    (`VistaHallazgo.opacidad`). No multiplica como el lienzo de ahora (allí la letra sigue negra; aquí se ve algo tintada):
    un filtro de Core Image en una capa (`compositingFilter` con `CIMultiplyBlendMode`) obliga a AppKit a dibujar toda la
    ventana dentro de la app y no en el servidor de ventanas [Seguro: documentación de `NSView.layerUsesCoreImageFilters`],
    justo lo que el lienzo por capas quiere evitar. Si el usuario prefiere el aspecto de antes: en cada hallazgo, pintar
    con el procesador lo que hay debajo (la página y sus trozos) multiplicado por el color, en una vista del tamaño del
    recuadro. El usuario lo da por bueno (11/12/2026, 14:11: «Respecto a la búsqueda, todo bien»): se queda así.
  - La medida (de prueba; en F5, fuera): `VigiaVueltas` cuenta también las vueltas de más de un fotograma (> 16,7 ms,
    `fotograma`), no solo las largas, y suma sus partes (`lentas`, `partesLentas`): en la línea de la racha, `vueltas de más
    de un fotograma (> 16.7 ms): N (T ms: atender A ms, nuestro B ms, pintar el lienzo C ms, antes de Core Animation D ms,
    Core Animation E ms, después F ms)` (`resumenLentas`; el `resumen` de las largas no cambia). Lo nuestro va dentro de
    atender; pintar el lienzo, donde caiga (el de ahora pinta durante Core Animation; el por capas se pone al día al
    atender). En la prueba fija, por fase (`MedidaFase.lentas`, `lentasAtender`, `lentasNuestro`, `lentasDibujo`,
    `lentasCA`, `lentasOtras`), en su línea, en el resumen y en `prueba_fija.py`. Para saber dónde se van los 57
    fotogramas tardíos de la 0.37 (§9, «Resultado de la 0.37»): si en Core Animation o justo antes, la copia de las imágenes
    nuevas [Probable]; si en atender con lo nuestro pequeño, AppKit al mover y cambiar las vistas.
  - Con el lienzo por capas, al acabar la prueba fija: `vistas de página N, con imagen M, de trozo K`.
  - Pruebas: 2 más (`probarVueltas`: una vuelta de 20 ms cuenta entre las de más de un fotograma y no entre las largas, con
    sus partes; `probarLienzoCapas`: `sitioTrozo` y `sitioHallazgo`), y la de la prueba fija con lo nuevo: T = 1393 (1059
    sin PDFium).
- **0.37, el lienzo por capas, con páginas enteras, tras un interruptor** (11/12/2026; paso 2 del camino B, como se aprobó a
  las 11:05; la 0.36.2, probada a las 12:49, quitó el parón de 1,7 s pero no los de 0,1–0,2 s al pellizcar ni la memoria: §9,
  «Resultado de la 0.36.2»; instalada a las 13:09, compiló a la primera, 1391 de 1391; la prueba fija con los dos lienzos, de
  13:10:43 a 13:13:50, válida: §9, «Resultado de la 0.37»).
  - `Visor/LienzoCapas.swift` (fichero nuevo; el lienzo de ahora no cambia): `LienzoCapas`, subclase de `LienzoLectura`
    (que deja de ser `final`), y `VistaPagina`. Cada página que toca lo que se ve, y media pantalla más arriba y abajo
    (`LienzoCapas.zona`), es una vista de AppKit con la imagen de la página como contenido de su capa (`wantsUpdateLayer`,
    `contentsGravity` `.resize`, papel blanco y borde gris de 0,75 pt): el zoom lo hace la tarjeta gráfica y, al salir de
    la zona, la vista se vacía (`vaciar`: también `layer.contents`) y se guarda para volver a usarla (hasta 24). Cada
    página cae en píxeles enteros (`Encaje.sitio` con la escala de ahora: zoom × pantalla). Vistas de AppKit y no capas
    sueltas para que AppKit las coloque en las coordenadas volteadas del lienzo y la imagen salga derecha sin depender de
    cómo voltea Core Animation las capas añadidas a mano [Probable: no se ha podido ver sin un Mac].
  - Se pone al día al desplazar o hacer zoom (`VistaLectura.movido` → `actualizar`) y cuando MesaLectura pide repintar
    (`updateLayer`, que lo deja para la vuelta siguiente del bucle: no se añaden vistas mientras AppKit pinta). Las medidas,
    como en el de ahora: `alPintar` (lo que tarda `actualizar`), `alPintarEnBlanco` (cada vez que una página se ve en
    blanco) y `alMedir` (cuando una página recibe otra imagen; `usados` 0: no se procesa con el procesador).
  - Aún sin (0.38): los trozos del zoom alto (se ve la página entera estirada, borrosa a zoom alto) y lo hallado al buscar.
    Los dos, desde la 0.38.
  - Interruptor: Ajustes › Mesa › Lienzo («El de ahora» / «Por capas (de prueba)», `tcee.mesaLienzo`), que se aplica al
    recargar: `mesaReiniciar {motor, lienzo}` (§6) → `MesaLectura.ponerLienzo(porCapas:)` → `VistaLectura.porCapas` y
    `renovarLienzo`. La línea `motor de la Mesa` dice el lienzo.
  - Prueba fija: dos pasadas seguidas, el lienzo de ahora y el por capas (`lanzarPruebaFija` → `empezarPruebaFija`), cada
    una con su panel, su `MesaLectura` y su JSON (`<fecha>-<versión>-ahora|capas.json`); unos 4 minutos. Con el lienzo por
    capas, al acabar, la línea `vistas de página N, con imagen M`.
  - Pruebas: 1 más (`probarLienzoCapas`: la zona y que es un `LienzoLectura`, sin crear vistas): T = 1391 (1057 sin
    PDFium). `ver_mesa.js`: la Mesa pide el lienzo de ahora por defecto y el por capas tras elegirlo y recargar.
- **0.36.2, la imagen que mejor cabe y la prueba bien colocada** (11/12/2026; tras la prueba fija a ×2 de las 12:38, §9,
  «Resultado de la 0.36.1 a ×2», que confirmó el camino B; requisito del lienzo por capas, que no debe subir a la tarjeta
  gráfica imágenes de 4096 px para páginas de 80 puntos; instalada a las 12:48, 1390 de 1390; la prueba, sola, de 12:49:32 a
  12:51:04 en la Retina, válida: §9, «Resultado de la 0.36.2»).
  - De las imágenes que hay de una página, se pinta la que mejor cabe (`MesaLectura.mejorQueCabe`, en `claveMostrada`): la
    más pequeña que llega sin encogerla más de 4 veces (`encogerMaximo`; la versión pequeña vale siempre) y, si no, la más grande de las que no llegan;
    nunca una más de 4 veces más ancha que su sitio: la página se queda en blanco (o con su foto de R3) hasta que llega la
    suya. Hasta la 0.36.1, la más grande: al alejar hasta 0,1 se encogían 59 páginas de 4096 px (1,7 s parado). Las
    demasiado grandes ya no se protegen en el cupo (R1) y una página que solo tiene de esas cuenta como sin nada (se le pide
    antes la pequeña, si vale la pena).
  - Prueba fija: apunta las pantallas que hay (nombre, escala, tamaño y sitio), la elegida y dónde quedó el panel, y lo
    recoloca si no quedó en la elegida (la 0.36.1 cayó en la ZOWIE, ×1, con la Retina del MacBook Air conectada); el panel se
    encoge si no cabe (`encajar`; `ancho` y `alto` en el resultado); si cambia de escala a media prueba, no vale
    (`cambioPantalla`).
  - Pruebas: 2 más (`encajar`, `probarImagenQueCabe`): T = 1390 (1056 sin PDFium).
- **0.36.1, la prueba fija en la pantalla de leer** (11/12/2026; arreglo de la prueba de la 0.36, el visor no cambia;
  instalada a las 12:13, 1388 de 1388 y el corpus 3190 de 3190; la prueba, sola, de 12:14:49 a 12:16:21, válida, pero otra
  vez a ×1, en la «ZOWIE XL LCD», una de 2 pantallas: §9, «Resultado de la 0.36.1»). La
  primera prueba fija (§9, «Resultado de la primera prueba fija») cayó en una pantalla de 1 píxel por punto, más ligera que
  la de leer (×2), y su resumen dijo «×2» por leer la escala antes de que el panel cambiara de pantalla. Ahora:
  - El panel se crea ya en la pantalla más nítida (`PruebaFija.elegirPantalla`: la de más píxeles por punto y, entre ellas,
    la de la ventana de la app), arriba a la derecha, sin cambiar de pantalla después.
  - La escala y el nombre de la pantalla se miden al empezar los pasos (`pantalla ×N (nombre)` en el resumen y en el JSON,
    `nombrePantalla`).
  - Antes de medir, 7 s de calentar (fase `""`, sin medir: bajar un poco y volver, un pellizco de 1,4 a 3 y vuelta, 2 s
    quieto), para que lo que solo cuesta la primera vez no caiga en las fases; la app la lanza a los 15 s de abrirse (antes,
    6), con lo del arranque ya hecho.
  - Pruebas: 1 más en `probarPruebaFija` (la pantalla elegida) y el plan con calentar: T = 1388 (1054 sin PDFium).
- **0.36, punto de partida del lienzo por capas: fuera la regla de la 0.35 y la prueba fija automática** (11/12/2026;
  aprobada por el usuario a las 11:11: «Bien. Vamos con ello», con las pruebas automáticas en lo posible y sin dejar de
  trabajar mientras tanto; instalada a las 11:59, 1387 de 1387 y el corpus 3190 de 3190, y la prueba fija hecha sola de
  12:00:21 a 12:01:46, válida, pero en la pantalla ×1: §9, «Resultado de la primera prueba fija»). Primer paso del camino
  B (arriba); el lienzo no cambia.
  - Fuera R1 con lo retenido (`CupoImagenes.ajustar`, `ajustarCupo`, `repartoAdelanto` y sus cuentas): el cupo vuelve a
    ser el de la 0.34 (256 MB, sin mirar lo que retiene la vista). Se quedan el recorte de la 0.35 y la medida de lo
    retenido en la racha (`anotarRetenido`, `retenido fuera del cupo, como mucho R MB`, ya sin «sacadas» ni «sin adelanto»).
  - La prueba fija (`Visor/PruebaFija.swift`; §9, «Prueba fija»): tras cada instalación con PDFium y el libro del corpus,
    la app la hace sola a los 6 s de abrirse (el instalador deja `~/.tcee/visor/prueba-fija-pendiente`), en un panel suyo
    flotante de 1000 × 720 arriba a la derecha que no se queda con el teclado: el usuario sigue en otras apps. También en
    Pruebas › Prueba fija del visor. Unos 80 s de pasos fijos sobre De Grauwe, con su propio `MesaLectura`; el resultado,
    en `mesa.log` y en `~/.tcee/visor/pruebas/*.json`, que compara `scripts/visor/prueba_fija.py`.
  - `MesaLectura`: `alCerrarRacha` (con `ResumenRacha`), `alAcabarPreparacion`, `retirar` y `memoriaParaPrueba`;
    `VigiaVueltas.desinstalar`. De prueba: se quitan en F5 con la prueba fija.
  - Pruebas: fuera `probarRetenido` (2) y 5 en `probarPruebaFija` (el plan, el procesador del Mac con el contador dando la
    vuelta, las cuentas de cada instante, lo medido por fases y el resumen con su JSON): T = 1387 (1053 sin PDFium).
    Instalador simulado: 11 casos (uno nuevo: sin el libro del corpus no queda pendiente).
- **0.35, el cupo cuenta lo que retiene la vista y las páginas encogidas se dibujan por trozos** (11/12/2026; instalada
  a las 10:25, 1384 de 1384, y probada de 10:27 a 10:28: §9, «Resultado de la 0.35»; el usuario: «Parece funcionar
  bien»; el registro: el recorte ayuda, el cupo ajustado a lo retenido no: vació el cupo y salieron páginas en blanco). Los dos cambios a la vez, como pidió el usuario (10:08: «Implementa los dos cambios»), tras el resultado de la
  0.34 (§9).
  - R1 con lo retenido: al llegar cada imagen (`llego`), si lo retenido fuera del cupo (`fueraDelCupo`: las imágenes del
    motor vivas que no están en él) más el cupo pasa del límite, el cupo se ajusta al límite menos lo retenido
    (`ajustarCupo` → `CupoImagenes.ajustar`, sin sacar lo protegido ni la recién llegada). Con lo retenido por encima de la
    mitad del límite, las páginas de alrededor solo piden su pequeña (`repartoAdelanto`): sus buenas se sacarían al llegar.
  - Recorte: la imagen de una página que no cae píxel a píxel se dibuja solo por el trozo que cae en lo que se pinta en esa
    llamada (`LienzoLectura.recorte` + `CGImage.cropping`, con 4 píxeles de margen y a la misma escala: se ven los mismos
    píxeles); si lo pintado abarca casi toda la página (90 %), entera; si no la toca, nada. Las exactas, como siempre.
  - Registro: en la racha, `retenido fuera del cupo, como mucho R MB; sacadas del cupo por ello S; sin adelanto A veces`; en
    `memoria desglose`, `sacadas del cupo por lo retenido S`; en la vuelta larga, `usados tras recortar U Mpx`.
  - Pruebas: 3 más (`probarRetenido` 2, `probarRecorte` 1): T = 1384 (1050 sin PDFium). La prueba, la de la 0.34.
- **0.34, encoger con el suavizado bajo** (11/12/2026; instalada en el Mac a las 09:50, 1381 de 1381 y el corpus 3190 de
  3190, y probada de 09:52 a 09:53: §9, «Resultado de la 0.34»; el usuario: «Todo bien, mejor que antes»). Aprobada por el usuario a las 09:42 («si»), tras el
  resultado de la 0.33 (§9): las enganchadas al alejar con pellizco eran el Mac encogiendo imágenes enormes con el suavizado
  más fino. Un cambio: `LienzoLectura.suavizado` elige ninguno si la página cae píxel a píxel (I12), el bajo si hay que
  encogerla (más píxeles que su sitio: solo durante un zoom y hasta que llega la exacta) y el alto si hay que agrandarla.
  Además, fuera la medida del lienzo preparado (salía vacía); las vueltas largas siguen y dicen cuántas páginas se
  encogieron con el suavizado bajo (`con suavizado bajo E`). Pruebas: 1 más (`probarSuavizado`): T = 1381 (1047 sin
  PDFium). La prueba, la de la 0.33 y, además, bajar deprisa tras ⌘+ una vez (zoom ≈ 1,36) para comparar la memoria con
  la 0.32 (zoom 1,40).
- **0.33, fuera las letras más negras y la medida de las enganchadas y de la memoria retenida** (11/12/2026; instalada en
  el Mac a las 09:28, 1380 de 1380 y el corpus 3190 de 3190, y probada de 09:31 a 09:33: §9, «Resultado de la 0.33»).
  Aprobada por el usuario a las 09:11 («Bien, apruebo estas dos cosas. Vamos con ello»), tras el resultado de la 0.32 (§9).
  - Letras: como las dibuja PDFium (usuario, 01:02). Fuera `Grises` y `grises:` (Motor.swift), `letrasNegras` (MesaLectura),
    el ajuste Mesa › Letras (`mesa.js`, como en la 0.31) y `letras` en `mesaReiniciar` (§6). Las pequeñas, en una sola
    carpeta (`pequenas-400`); la de las negras de la 0.32 la borra la propia app al preparar el libro
    (`LibrosEnDisco.borrarOtrasVariantes`; se ve en `lectura disco`).
  - Medida, de prueba (F5 la quita), sin cambiar nada a la vista: las vueltas largas del hilo principal (`VigiaVueltas`, en
    Medidas.swift), con su línea `lectura vuelta larga` y su resumen en la racha, y, en la racha y en `memoria desglose`, el
    lienzo que AppKit tiene preparado y las imágenes del motor vivas fuera del cupo (§9, «Vueltas largas y memoria retenida:
    el registro»). El arreglo de las dos cosas, en la 0.34, con lo medido.
  - Pruebas: T = 1380 (1046 sin PDFium): fuera 2, 8 nuevas. Página: las 2 de las letras, cambiadas por 2 que dicen que ya
    no están. Instalador simulado: 10 de 10, sin cambios.
- **0.32, libros en disco, la primera búsqueda rápida y las letras más negras** (11/12/2026; instalada en el Mac a las
  00:57, 1374 de 1374 y el corpus 3190 de 3190, y probada de 00:58 a 01:02: §9, «Resultado de la 0.32»). Las tres a la
  vez, como pidió el usuario (00:38: «Aplica las tres modificaciones a la vez. Diseña la prueba para que sea rápida y
  podamos ver sus resultados fácilmente, manteniendo perfectamente el trackrecord de lo que sucede con los parámetros que
  nos importan»).
  - Resultado [Seguro]: la primera búsqueda, en 0,5 s (antes 1,4); con las pequeñas en disco, casi ninguna página en
    blanco; la preparación, 22,1 s la primera vez (7,5 s de motor) y 0,5–1,7 s al volver. El usuario descarta las letras
    más negras (01:02, §2) y nota las enganchadas al alejar con pellizco desde zoom alto (no son nuevas). Bajando deprisa
    con las pequeñas del disco, en uso hasta 583 MB: falla la meta de la puerta 2 (≤ 500 en todo momento).
  - Libros en disco (`Visor/LibrosEnDisco.swift`): al ponerse en pantalla, cada libro tiene huella (SHA-256 del fichero,
    en `LibrosEnDisco.colaEscribir`) y carpeta en `~/.tcee/visor/libros/<huella>/`, con sus pequeñas en JPEG (calidad
    0,8; una carpeta por forma de dibujar: `pequenas-400` y `pequenas-400-negras`) y su texto plegado (`texto-v1.json`).
    Solo se quedan los tres puestos en pantalla más recientemente (`uso`; `recortar`): reglas del usuario (00:33), §2.
  - Preparación en los ratos libres: la pestaña a la vista, página a página desde la que se lee hacia delante y luego
    hacia atrás (`ordenPreparar`), lee el texto que falte (para la búsqueda: R7) y dibuja la pequeña que no esté en disco.
    Solo con el motor libre: nada que dibujar ni en camino (tampoco del disco), sin racha de desplazamiento o zoom, sin
    pellizco y sin búsqueda; un paso cada vez (una página: 25–45 ms de motor en la nube), así que una petición nueva espera
    como mucho un paso. La retoman `despachar`, `cerrarRacha` y `acabarBusqueda`.
  - Las pequeñas que están en disco se leen de allí (`LibrosEnDisco.colaLeer`, ya descodificadas), fuera de la cola del
    motor y sin ocupar sus dos huecos (`enDisco`); las que dibuja el motor para la vista también se guardan.
  - Letras más negras (`Grises`, Motor.swift): γ = 1,5 en azul, verde y rojo de todo lo que dibuja el motor (páginas,
    trozos y pequeñas); Ajustes › Mesa › Letras («Más negras», por defecto, o «Como las dibuja PDFium»), que se aplica al
    recargar: `mesaReiniciar {motor, letras}` (§6).
  - Fuera del instalador la medida de la memoria apartada (paso 2c): la instalación vuelve a tardar lo de antes.
    `Pruebas/MedidaApartada.swift` y `--apartada` se quedan sin usar hasta F5, para no tener que borrar ficheros en el Mac.
  - Registro: `motor de la Mesa: … letras …`, `lectura disco doc=N: …` (al tener la huella), `lectura preparada doc=N: …`
    (al acabar) y, en las rachas, `pequeñas X (del disco Y)` (§9, «Libros en disco: el registro»).
  - Pruebas: 8 más (`probarLibrosEnDisco`): T = 1374 (1040 sin PDFium). Página: 2 más en `ver_mesa.js`. Instalador
    simulado: 10 casos (sin los dos de la medida; comprueba que ya no mide).
- **Puerta 2 pasada** (11/12/2026, 00:33; sesión del 10/12, 22:42–22:48, §9, «Resultado de la sesión de la puerta 2»).
  Siguen, una por versión: 0.32, la primera búsqueda rápida (el texto se lee en los ratos libres del motor al abrir el
  libro; se quita el paso 2c del instalador); 0.33, γ ≈ 1,5 en los grises de lo que dibuja PDFium, con un interruptor en
  Ajustes › Mesa; 0.34, versiones pequeñas preparadas desde que se abre el libro, en los ratos libres, y guardadas en
  disco con el texto, solo de los dos o tres últimos libros puestos en pantalla. Después, F3. Reglas del usuario en §2.
- **0.31, la app arranca con `MallocSpaceEfficient=1`** (10/12/2026; instalada en el Mac a las 22:20, 1366 de 1366 y el
  corpus 3190 de 3190, y probada de 22:22 a 22:24: «Todo aparentemente igual»). [Seguro] Arrancó con el ajuste (línea
  `memoria malloc` a las 22:22:03) y al minuto de parar la huella fue de 352 MB, por debajo de la meta de 500 por primera
  vez sin un aviso de macOS (0.27: 768; 0.28: 710): 251 del cupo, 83 de malloc en uso y 20 de gráficos; nada apartado.
  Resultados en §9, «Resultado de la 0.31». Propuesto tras la medida de la 0.30
  (§9, «Memoria apartada: medida en el Mac»: con él, el motor deja apartados 5 MB en vez de 37 y sube a 53 en vez de 157
  dibujando, sin tardar más) y aprobado por el usuario a las 22:16: «Genial. Vamos.».
  - `app/mac/Info.plist`: `LSEnvironment` con `MallocSpaceEfficient` = «1». macOS lo pone en el entorno de la app al
    abrirla desde el Dock, el Finder, `open` o la tarea de instalar (que además la registra con `lsregister -f`), y malloc
    lo lee al arrancar el proceso. [Probable] Lanzando el programa directamente (sin LaunchServices), no estaría.
  - MesaMac, al crearse, apunta en `mesa.log` si lo tiene: `memoria malloc: MallocSpaceEfficient=1 puesto al arrancar
    (Info.plist, LSEnvironment)`, o «sin MallocSpaceEfficient, como viene» (`Medidas.lineaMalloc`). [Probable] Que esté en
    el entorno no prueba que malloc lo aplique: lo dirán las líneas `memoria` de la prueba.
  - Qué cambia con él (código de libmalloc, §1, 0.30): con xzone malloc, sin devolución diferida, sin caché de lo grande ni
    de lo enorme y sin lotes por hilo; sin xzone, además, madvise agresivo. Vale para todo el proceso de la app (AppKit,
    Swift, PDFium); no para los procesos de WebKit, que no heredan su entorno [Probable]. [Suposición] Si algo se nota más
    lento, sería en momentos de pedir y soltar mucha memoria seguida: la medida del instalador no lo vio (61,0 frente a
    62,3 ms por página).
  - Pruebas: 1 más (`probarLineaMalloc`): T = 1366 (1032 sin PDFium). Instalador simulado: 12 casos, y en los que dejan la
    app nueva comprueba que Info.plist pone el ajuste (detecta un «0» metido a propósito).
  - El paso 2c del instalador (la medida) se queda en esta versión; se quita cuando la 0.31 confirme el ajuste en la app
    (o en F5).
- **0.30, las páginas en blanco al bajar deprisa y la memoria apartada, medida en el Mac** (10/12/2026; instalada en el Mac
  a las 17:49, 1365 de 1365 y el corpus 3190 de 3190, y probada de 17:51 a 17:53: «Se ven páginas en blanco, no sé si más
  o menos. Pero se ven. Por lo demás, todo funciona como antes»; además, «parece que el scroll hacia abajo con el trackpad
  reacciona menos, pero no sé si es por […] la forma en la que lo desplazo o porque se queda atascada»). Resultados en §9,
  «Resultado de la 0.30» y «Memoria apartada: medida en el Mac»: [Probable] un 30–60 % menos de páginas pintadas en blanco
  por página en tres de cuatro rachas parecidas a las de la 0.27–0.28, no en la cuarta; con `MallocSpaceEfficient=1`, el
  motor deja apartados 5 MB en vez de 37 (y sube a 53 en vez de 157 dibujando), sin tardar más.
  Retoques del final, puntos 1 (las medidas de la nube, hechas a las 17:2x: §9, «El fondo de los trozos») y 2 (las páginas
  en blanco); explicado al usuario a las 17:32 («En la bandeja nunca habría más de una página nítida. El segundo hueco
  quedaría libre para las versiones pequeñas… seis pantallas por delante en vez de tres»), con la medida de la memoria en
  la instalación, y aprobado a las 17:34: «Sí».
  - MesaLectura: de las `enVueloMaximo` = 2 imágenes en camino, como mucho `buenasEnVueloMaximo` = 1 que no sea pequeña
    (buena o trozo); el otro hueco, solo para pequeñas y miniaturas (`siguienteParaPedir`, `esVersionPequena`). Lo que se
    salta se queda en la cola, en su orden (`ColaDibujos.siguiente(sobra:vale:)`). Antes, con dos buenas en camino (20–67 ms
    cada una en la nube, §9), una pequeña nueva esperaba a las dos. Y `pantallasLejos` de 3 a 6.
  - Precio [Probable]: con solo buenas en la cola, entre una y otra el motor espera lo que tarda el hilo principal en
    recibir la que llega y pedir la siguiente (< 1 ms si está libre; hasta un fotograma si está pintando); antes, la
    siguiente ya esperaba en la cola del motor. Las pequeñas de seis pantallas: 0,45 MB cada una (A4 a 400 px), de 4 a
    unas 40 páginas según el zoom: ≤ 18 MB del cupo.
  - [Seguro] Medido en la nube después (pypdfium2, De Grauwe, página recién abierta, `/tmp/medir030b`): la pequeña tarda
    9–13 ms en las páginas con texto (17, 23, 100, 214) y 34–41 ms en las de solo foto (215, 230, 250: el motor descodifica
    la foto entera); la nítida a 2,6, 21–32 ms y 69–84 ms. [Probable] En las de solo foto, bajando a 25–30 páginas/s, el
    motor no da abasto ni con las pequeñas: ahí seguirá viéndose alguna en blanco. Dicho al usuario antes de la prueba.
  - Instalador, paso 2c: con las pruebas acertadas con PDFium y `~/.tcee/corpus/libro-degrauwe.pdf`, el programa de
    pruebas con `--apartada` (`Pruebas/MedidaApartada.swift`) dibuja las 80 primeras páginas a escala 2,6 sin quedarse con
    ellas, cierra el libro y mira la huella a los 3 s; tres veces, cada una en un proceso nuevo: malloc como viene,
    `MallocLargeCache=0` y `MallocSpaceEfficient=1`. Una línea por medida en `app/.instalacion.log`; solo informa. En la
    nube, 80 páginas a 2,6 tardan 2,9 s (36 ms de media; pypdfium2): unos 15–20 s en total.
  - [Seguro] Los dos ajustes existen y se leen en producción (código de libmalloc, `apple-oss-distributions/libmalloc`,
    `src/malloc.c` y `src/xzone_malloc/xzone_malloc.c`), también con xzone malloc, que ese código activa «por defecto» en
    los Mac con chip de Apple [Probable: el del Mac del usuario, macOS 26.5.2]: `MallocSpaceEfficient=1` quita la caché de
    lo grande y la devolución diferida (deferred reclaim) y, sin xzone, activa el madvise agresivo; `MallocLargeCache=0`
    quita la caché de lo enorme y la devolución diferida. [Suposición] Lo «fuera de malloc» de las líneas `memoria
    desglose` (160–230 MB) podría ser memoria soltada a la espera de esa devolución diferida, que malloc ya no cuenta como
    suya: la medida lo dirá.
  - Pruebas: 3 más (`probarDespacho`): T = 1365 (1031 sin PDFium). Instalador simulado: 12 casos (2 nuevos: sin el libro no
    mide; si la medida falla, se instala igual).
- **0.29, la búsqueda en el visor propio** (10/12/2026; instalada en el Mac a las 17:18, 1362 de 1362 y el corpus 3190 de
  3190, y probada de 17:19 a 17:22: «Todo genial»). En el Mac: «inflation», 364 hallazgos en 71 páginas en 1399 ms (257
  páginas cargadas; 43 sin letras), lo mismo que el port de Python en la nube; «Mundell», 17 en 10 páginas en 73 ms (solo
  10 cargadas: el resto, del texto guardado); «inflation» otra vez, 286 ms (71 cargadas). Texto guardado (R7): 2437 KB.
  [Seguro] Un atasco de 272 ms justo al acabar la primera búsqueda (17:19:46, racha de un cambio en la página 1); los
  siguientes, no. [Suposición] Causa sin saber: nada de `acabarBusqueda` debería tardar tanto; para los retoques del
  final, con los demás atascos. Con ella, F2 queda construida. Lo último de F2 (orden acordado a las
  15:25). Propuesto (17:08) como la caja «Buscar en el documento» del de Apple, avisando de que en las páginas sin letras
  (215–257 de De Grauwe) no se halla nada; aprobado (17:09): «Genial. Vamos».
  - MesaLectura: `buscar(_:listo:)` (asíncrona: el puente contesta al acabar) recorre el documento en la cola del motor de
    `paginasPorTanda` = 4 en 4 páginas (`seguirBuscando`, una tanda tras otra desde el hilo principal: las imágenes no
    esperan detrás de toda la búsqueda) con `Busqueda` (sin mayúsculas ni tildes, palabras partidas unidas); tras cada
    tanda, R2 como tras cada imagen. Al acabar (`acabarBusqueda`): lo hallado (`Encontrado`: página y recuadros ya en la
    página vista, `GeometriaPagina.aVista`), el primero desde la página a la vista (`primerHallado`), `irAEncontrado` (si
    su primer recuadro no se ve entero, a un tercio de lo alto; si se sale a lo ancho, en medio) y la línea `lectura buscar
    doc=N: «texto» → H hallazgos en P páginas, en T ms (cargadas en PDFium A, con el texto guardado B; páginas sin letras
    S…)`. Hasta `maximoHallados` = 10 000. `siguienteHallado` ({paso} ±1, con la vuelta: `pasoHallado`). Una búsqueda nueva,
    cambiar de pestaña, cerrarla o reiniciar dejan la anterior (`dejarBusqueda`: contesta `{n: 0}`, que la página ya no
    espera) y borran lo hallado, como en MesaMac.
  - R7 hecha: `Pestana.plegados`, el texto plegado de cada página recorrida; con él, la búsqueda siguiente solo carga las
    páginas en las que está lo buscado (`Busqueda.cuenta`), para sus recuadros. Se suelta al vaciar (R3) y al cerrar; la
    línea `memoria` lleva `texto T KB`. R6 no hace falta (los recuadros se guardan al buscar): sin hacer.
  - Lienzo: `hallazgosDe`; lo hallado se pinta encima de la página, multiplicando (como un rotulador: la letra se sigue
    leyendo), amarillo y el actual en naranja.
  - Busqueda.swift: `buscar(_:en:plegado:)` (con la consulta y el plegado ya hechos; `buscar(_:en:)` la usa) y `cuenta`.
  - TCEE.swift: `mesaBuscar` con el visor de prueba contesta con `listo`; `mesaSiguiente` → `siguienteHallado`. mesa.js:
    si tarda más de 300 ms, la cuenta dice «Buscando…»; espera hasta 120 s; Ajustes › Mesa cuenta la búsqueda entre lo que
    hace el visor de prueba.
  - Medido en la nube con el port de Python (`scripts/visor/busqueda.py`, `/tmp/medir029`): De Grauwe, 43 páginas sin
    letras (215–257); «inflation», 364 hallazgos en 71 páginas; «monetary union», 527 en 128; «Mundell», 17 en 10.
  - Pruebas: 5 más (2 en `probarBusqueda`: con la consulta y el plegado ya hechos da lo mismo, y la cuenta; 3 en
    `probarBuscarLectura`: primer hallazgo, siguiente con la vuelta, páginas sin letras): T = 1362 (1028 sin PDFium).
- **0.28.2, la miniatura pulsada a medias se enseña entera** (10/12/2026; instalada en el Mac a las 17:05, 1357 de 1357
  y el corpus 3190 de 3190, y probada a las 17:06–17:07: «Todo perfecto»; clics a las páginas 4, 74, 97, 96, 99 y 97). El caso que dejó la
  0.28.1 (la 213, pulsada a medias al pie del panel, se quedó medio fuera). Propuesto (17:02): al pulsar, si se ve entera,
  el panel no se mueve; si se ve a medias, lo justo para enseñarla entera, como Vista Previa. Aprobado (17:03): «Genial.
  Implementalo». `VistaMiniaturas.mostrarEntera` con `origenParaVerEntera` (pura: la celda con `margenEntera` = 4 puntos
  alrededor, para que se vea también la marca; si ya se ve, no se mueve; si no cabe, su parte de arriba; sin salirse del
  lienzo), llamada por `elegirMiniatura` después de `irA`. Pruebas: 2 más en `probarMiniaturas`: T = 1357 (1023 sin
  PDFium).
- **0.28.1, la miniatura de la página que se lee, en medio del panel** (10/12/2026; instalada en el Mac a las 16:59, 1355
  de 1355, y probada de 16:59 a 17:01). Usuario: «Todo lo implementado funciona perfecto y se ve natural». Un caso que la
  regla no cubre (captura, 17:01): al pulsar la 213, que se veía a medias al pie del panel (clic de las 17:00:59), el panel
  no se movió y quedó medio fuera; no es un fallo del código, sino de la regla (al pulsar, el panel no se mueve). Tras la
  prueba de la 0.28 el usuario la quería en medio («lo que sería lo ideal»; en la 0.28 se pegaba al borde, como en Vista
  Previa). Se le avisó de la pega (al pulsar una, el panel se movería bajo el ratón) y se le propuso no mover el panel al
  pulsar; aprobado (16:55): «Sí, así me parece perfecto». `VistaMiniaturas.centrar` (sustituye a `asegurarVisible`, que
  usaba `scrollToVisible`) con `origenCentrado` (pura: el medio de la celda en el medio de lo visible, sin salirse del
  lienzo, en puntos enteros); `marcar(_:seguir:)` y `ajustarAncho` centran. En MesaLectura, `irDesdeMiniatura` mientras
  `elegirMiniatura` llama a `irA` (el aviso de lo desplazado llega en el acto): `movido` marca sin centrar. Pruebas: 2 más
  en `probarMiniaturas` (en medio; al principio, al final y con el lienzo más corto que el panel): T = 1355 (1021 sin
  PDFium).
- **0.28, las miniaturas del panel lateral en el visor propio** (10/12/2026; instalada en el Mac a las 16:46, 1353 de 1353,
  y probada de 16:47 a 16:51: §9, «Resultado de la 0.28»). Lo siguiente de F2,
  aprobado por el usuario (16:21: «Perfecto. Vamos con ello») tal como se le propuso: una columna, la página que se lee
  marcada y el panel siguiéndola, un clic lleva a su página; las imágenes, las versiones pequeñas, solo las que se ven en
  el panel. Un solo cambio.
  - `Visor/Miniaturas.swift` (nuevo): `DisposicionMiniaturas` (pura: la caja de 150 × 196 de PDFThumbnailView en el de
    Apple, centradas, con el número debajo; celdas de lado a lado; `paginas(en:)` y `pagina(en:)`), `LienzoMiniaturas`
    (papel, imagen con interpolación alta, número; la que se lee, con un anillo del color de acento; un clic → `alElegir`;
    `acceptsFirstMouse`) y `VistaMiniaturas` (desplazamiento vertical; `poner`, `ajustarAncho`, `marcar(_:seguir:)`, que
    desplaza lo justo con `scrollToVisible`, `repintar`, `zonaVisible`, `renovarLienzo` como el de lectura, y los PDF
    soltados encima → `alSoltar`).
  - MesaLectura: `miniaturas`, al lado de la vista y encima o debajo de la página igual que ella (`debajo`);
    `colocarMiniaturas` con el `lado` de `marco` (la página ya lo mandaba para el de Apple; antes se ignoraba). Registro:
    `lectura miniaturas: se ven (A pt de ancho; doc=N)`, `lectura miniaturas: ocultas` y `lectura miniaturas: ir a la
    página P (doc=N)`. En `pedirDibujos`, las miniaturas que se ven, protegidas (R1) y queridas, y las de media altura del
    panel arriba y abajo; `ordenDibujos(miniaturas:)` las pone tras los trozos y antes de las buenas de alrededor, sin
    repetir las pequeñas que ya pide la vista. `movido` marca la página y el panel la sigue; `mostrar` (después de poner
    la posición), `cerrar`, `reabierto` y `reiniciar` las ponen o las vacían; `vaciar` renueva también su lienzo. Mover el
    panel durante un pellizco no pide nada.
  - R1 cambia (§9, tabla de reglas): al llegar la buena ya no se tira la versión pequeña, que es la miniatura (sale del
    cupo cuando le toca, por LRU), y una pequeña que llega no quita nada ni se descarta (`sobranAlLlegar`, pura). Fuera
    `pequenasPedidas`: que una imagen es la pequeña se sabe por su escala (`escalaPequenaDe`). Efecto [Probable]: al volver
    a páginas ya vistas, la pequeña en vez de la página en blanco.
  - TCEE.swift: solo el color de fondo de las miniaturas (`EstiloMesa.papel`, como el de la vista de lectura). mesa.js: el
    panel ya no dice que el visor de prueba no tiene miniaturas (deja el hueco, como con el de Apple), y Ajustes › Mesa
    las cuenta entre lo que hace. `ver_mesa.js`: con el visor de prueba, la página manda `lado` (en la nube, todo bien).
  - Pruebas: 7 más en `probarMiniaturas` (disposición, zonas, clics, panel estrecho y vacío, orden, R1): T = 1353 (1019
    sin PDFium).
- **0.27, trozos con mucho zoom y pequeñas por delante** (10/12/2026; instalada en el Mac a las 16:00, 1346 de 1346, y
  probada de 16:01 a 16:06: §9, «Resultado de la 0.27»). El usuario (15:47), tras
  la 0.26: «Vamos con ambos arreglos, más sencillo dejarlo hecho ahora. Creo que podríamos implementar a la vez la
  segmentación de la página con mucho zoom (su primera versión si necesitamos luego corregirla) y el arreglo que has
  comentado de pedir por adelantado miniaturas, para impedir que haya páginas en blanco». No quiso nada que detecte que se
  ha parado («podría fallar»): no hace falta (se le explicó a las 15:5x), el orden de la cola lo hace solo. Dos cambios en
  una versión, a petición suya.
  - Trozos: `Visor/Trozos.swift` (nuevo, puro): cuadrícula de `lado` = 1024 px desde la esquina de arriba a la izquierda de
    la página entera a la escala de la pantalla (sin tope; redondeo como medidasMapa), `rect(trozo)` y `trozos(en:)`.
    `DocumentoPDFium.imagen(pagina:escala:trozo:)`: `FPDF_RenderPageBitmap` con origen negativo (−x, −y) y el tamaño de la
    página entera en un mapa del tamaño del trozo (memoria de `MemoriaPagina`). En MesaLectura: si la escala de la pantalla
    (`escalaPantalla`, sin tope) pasa en más de un 5 % la de la página entera (`escalaPara`, con tope), se piden los trozos
    de lo visible con un margen de un cuarto de trozo (`trozosVisibles`; no durante un pellizco), protegidos (R1) y en la
    cola tras las buenas de lo visible; `ClaveImagen.trozo` desde 1. `claveMostrada` ya no elige trozos. El lienzo
    (`trozosDe` → `trozosPara`, solo los de la escala de la pantalla de ahora) los pinta encima de la página entera,
    píxel a píxel, en el sitio encajado (`Encaje.sitio`) de la página a esa escala: sin costuras si es exacto; si no (un
    pellizco), no los pinta.
  - Pequeñas por delante: `pantallasLejos` = 3 pantallas más allá de lo de alrededor, hacia donde se va (`direccion`, del
    borde de arriba de lo visible en `movido`; al cambiar de pestaña, 0: una pantalla a cada lado). De esas páginas, solo
    la pequeña, en la cola antes que las buenas (`ordenDibujos`, `lejos:`). Al bajar deprisa siempre hay pequeñas
    pendientes y las buenas esperan; al parar, se acaban y llegan las buenas. La lista entera se rehace con cada
    movimiento: lo que sale de ella no se dibuja.
  - Línea de la racha: `imágenes llegadas: pequeñas S, buenas B, trozos T`.
  - Pruebas: 6 más (cuadrícula de `Trozos`, 3; `ordenDibujos` con lejos y trozos, 1; con PDFium, dos trozos de la página 1
    del PDF del motor a 3, iguales que la página entera, 2): T = 1346 (1012 sin PDFium).
- **0.26, la versión pequeña primero** (10/12/2026; instalada en el Mac a las 15:35, 1340 de 1340, y probada de 15:36 a
  15:39: §9, «Resultado de la 0.26»). Aprobada por el usuario a las 15:25
  («Intentémoslo, de acuerdo»), tras decir que sí notó páginas en blanco al bajar deprisa (15:19). En la misma respuesta
  aprobó el orden de lo que falta de F2 (miniaturas, «Cierto»; búsqueda, «Perfecto») y descartó por ahora los trozos para
  la nitidez con mucho zoom: «Esto no es necesario, realmente está muy bien la nitidez. Por ahora no he notado nada
  perturbador». Mientras una página no tiene ninguna imagen (ni foto de R3), se pide antes su versión pequeña:
  `ladoPequeno` = 400 px en el lado mayor (`escalaPequena(lado:)`; A4, 475 milésimas: 283 × 400 px, ~0,45 MB), la medida
  que tendrán las miniaturas; `clavePequena` no la pide si la buena no es al menos el doble. El lienzo la estira hasta que
  llega la buena, que la quita (R1). Lo que se pide ya no va todo a la cola del motor: `ordenDibujos` (pura) lo ordena
  (pequeñas de las páginas sin nada, visibles y después alrededor; buenas de las visibles; buenas de alrededor),
  `ColaDibujos` (Cupo.swift) lo guarda y `despachar` da al motor de `enVueloMaximo` = 2 en vez, al pedir y al llegar cada
  imagen (`llego`), saltando lo que ya está, va de camino o es de otra pestaña. `pequenasPedidas` dice, al llegar, si una
  imagen es la pequeña: si la página ya tiene otra, la pequeña sobra. La cola se vacía donde se vaciaba lo deseado. En la
  línea `medida desplazar … (visor propio)`, también `páginas pintadas en blanco E` (`LienzoLectura.alPintarEnBlanco`, cada
  página pintada sin imagen) e `imágenes llegadas: pequeñas S, buenas B`. Pruebas: 3 más (`escalaPequena`, `ordenDibujos`,
  `ColaDibujos`) y las dos de `lineaRacha` con lo nuevo: T = 1340 (1008 sin PDFium).
- **0.25, los atascos del hilo principal al desplazarse, en los dos visores** (10/12/2026; instalada en el Mac a las 12:03,
  1337 de 1337, y probada de 12:05 a 12:07: §9, «Resultado de la 0.25»; el usuario: «Todo perfecto»).
  El usuario aprobó a las 11:54 («Sí. Vamos con ello») «la 0.25, que mide los tirones de nuestro visor al desplazarse, igual
  que ya medimos los del visor de Apple», tras dar la memoria por cerrada (§9, «Resultado de la 0.24»). Antes de empezar se
  le avisó (11:5x) de que esos tirones (0.15) no miden atascos (§9, «Lo que no vale de la 0.15») y de que la 0.25 mide lo
  acordado para la puerta 2, en los dos visores. `VigiaAtascos` (Medidas.swift): mientras dura una racha, un `Timer` de 8 ms
  en los modos comunes del bucle principal (tolerancia 0); cada vuelta que llega más de 16,7 ms tarde es un atasco; cuenta
  los atascos, la suma de sus retrasos («parado») y el peor retraso. En el de Apple (`MesaMac`, TCEE.swift), en su línea
  `medida desplazar doc=N: …; atascos (> 16.7 ms): A, parado P ms, peor retraso R ms`. En el propio, la línea nueva `medida
  desplazar doc=N (visor propio): …` (`anotarRacha` desde `movido`, `cerrarRacha` a los 600 ms sin cambios o al cambiar de
  pestaña, `lineaRacha`), con la misma regla de rachas que el de Apple (`SesionDesplazamiento`), los atascos, lo que tardó
  cada pintado del lienzo (`LienzoLectura.alPintar`, también en `renovarLienzo`), el zoom del último cambio y si hubo
  pellizco. Falta, para la puerta 2, el tiempo en blanco del propio (la siguiente medida, aparte). Pruebas: 4 más
  (`PruebasMedidas`: `VigiaAtascos.vuelta` y su resumen; `probarAyudasMesaLectura`: `lineaRacha`): T = 1337 (1005 sin
  PDFium).
- **0.24, la memoria de las páginas, directamente del sistema** (10/12/2026; instalada en el Mac a las 11:39, 1333 de 1333,
  y probada de 11:40 a 11:45: §9, «Resultado de la 0.24»; el usuario: «Funciona como antes, nada blanco»; aprobada por el
  usuario a las 11:31, «Podemos, entonces, intentar ahorrarnos el intermediario y ver cómo funcionaría con la comunicación
  directa. […] Vamos con ello», tras explicarle con una comparación, el bedel que se queda un rato en su mesa los cuadernos
  devueltos, que malloc aparta lo soltado; el bedel se queda para todo lo demás de la app). `MemoriaPagina` (Motor.swift):
  `reservar` con `mmap` (anónima y privada; alineada a página y a ceros) y `soltar` con `munmap`. La usan
  `MotorPDFium.imagen(pagina:escala:)` y el `releaseData` de `imagen(sinCopia:)`, que ya no admite memoria de
  `UnsafeMutableRawPointer.allocate`. Al soltar la imagen, su memoria deja de contar en la huella en ese momento, sin
  depender de malloc (§9, «Lo soltado en la 0.23.1»). Precio esperado: cada imagen estrena memoria (fallos de página y el
  borrado del sistema) en vez de reutilizar la apartada; [Suposición] ~1 ms por cada 10 MB (medido después en la nube: ~3,5 ms por
  cada 10 MB), que se ve en «hasta la página nítida» (`volver pestaña`). Cambia `memoria desglose`: `anónima A (en uso E = malloc M + páginas P; malloc retenida R;
  fuera de malloc F)`, con P = las imágenes vivas (`ImagenesVivas`, que ya no están en malloc) y F sin ellas
  (`Medidas.desglose(paginas:)`, `Desglose.paginas` y `enUso`); la meta de la puerta 2 se mide con E. Pruebas: 5 más
  (`probarImagenSinCopia`: con una imagen de 64 MB la huella sube y malloc no, y al soltarla baja en el acto; 12 imágenes
  de 16 MB no dejan huella; `PruebasMedidas`: la cuenta del desglose): T = 1333 (1001 sin PDFium).
- **0.23.1, la posición a lo ancho de cada pestaña** (10/12/2026; instalada en el Mac a las 11:08, 1328 de 1328, y probada de 11:09 a 11:11;
  el usuario, 11:11: «Genial. Funciona perfectamente»; aprobada por el usuario a las
  10:59: «Sí, si esto no suma mucha memoria sería ideal»: un número por pestaña). `Pestana.centroX` (el centro a lo ancho de
  lo que se veía, en puntos del lienzo) lo guarda `guardarPosicion` (si la vista tiene tamaño) y lo usan `mostrar`, la
  vuelta con lienzo nuevo (`volverA`) y `reabierto` con `VistaLectura.irA(y:centroX:)`, que deja ese centro en medio sin
  salirse (`ClipCentrado` centra, como siempre, si el lienzo es más estrecho). `irA(y:)` sigue igual (sin centro, la x de
  ahora). Pruebas: 2 más (`probarAncho`, `VistaLectura.origenX`): T = 1328 (996 sin PDFium).
- **0.23, R4: los avisos de memoria de macOS** (10/12/2026; instalada y probada en el Mac a las 10:55–10:59, 1326 de 1326:
  §9, «R4: resultado de la 0.23»; aprobada por el usuario a las 10:49,
  «Bien», a «¿Preparo la 0.23 con R4 y ese atajo de prueba?»). `MesaLectura.escucharAvisos()` (desde `colocar`):
  `DispatchSource.makeMemoryPressureSource([.warning, .critical], queue: .main)`. `avisoMemoria(grave:fingido:)`: normal,
  `cupo.soltarNoProtegidas()`, R2 en todos los documentos abiertos con `reciclarSiToca(umbral: 1)` (mismas comprobaciones,
  sin esperar a las 100) y `Alivio.devolver()`; grave, además, `vaciar` ya todas las pestañas que no están a la vista
  (también la actual con la Mesa oculta, con lienzo nuevo). R6 y R7 aún no existen en el visor de lectura: nada que soltar.
  Línea `memoria aviso[ grave] de macOS[, fingido] (N imágenes fuera del cupo[; V pestañas vaciadas]; R documentos
  reciclados; devueltos al sistema D MB; huella antes A MB)` (la de después, en la propia línea). En `TCEE.swift`, el menú
  **Pruebas** (⌃⌥⌘M, aviso; ⌃⌥⇧⌘M, aviso grave) llama a `avisoMemoria(fingido: true)`: **de prueba, en F5 fuera**. Sin
  pruebas nuevas (AppKit y Dispatch): T = 1326.
  - Pendiente, visto por el usuario a las 10:49–10:51 en la 0.22.2: al volver a la pestaña, la página y la altura son las
    de antes, pero no la posición a lo ancho (vuelve centrada). [Seguro] `Pestana.posicion` solo guarda página y fracción
    a lo alto; `irA(y:)` deja la x que tenga el clip. Pasa también al cambiar de pestaña (desde la 0.19), con zoom que no
    cabe a lo ancho. Arreglado en la 0.23.1.
- **0.22.2, lienzo nuevo al vaciar la pestaña actual** (10/12/2026; instalada y probada en el Mac a las 10:40–10:45, 1326
  de 1326: funciona, §9, «Lienzo nuevo: resultado de la 0.22.2»; aprobada por el usuario a las
  10:36: «Bien. No entiendo muy bien pero vamos con ello y luego me explicas mejor el diagnóstico y la solución
  implementada»; queda pendiente esa explicación). Se le dijo antes de empezar que es una apuesta bien fundada, no segura.
  `VistaLectura.lienzo` pasa a `private(set) var` y `renovarLienzo()` pone uno nuevo (mismas `imagenDe` y `alMedir`, sin
  disposición) como `documentView`; `MesaLectura.vaciar`, si la pestaña es la actual (la Mesa está oculta), lo llama y
  marca `lienzoRenovado`; `volverA`, al volver a ella, le pone la disposición, el zoom y la posición como `mostrar`, antes
  de reabrir (la foto ya cae en su sitio); `mostrar` y `reiniciar` quitan la marca. La línea `vaciar pestaña` dice
  `; lienzo nuevo`. Sin pruebas nuevas (es AppKit): T = 1326. Se comprueba con el contador de la 0.22.1: tras vaciar con la
  Mesa oculta, vivas = en el cupo.
- **0.22.1, solo medida: las imágenes vivas** (10/12/2026; instalada y probada en el Mac a las 10:27–10:32, 1326 de 1326:
  §9, «Las imágenes vivas: resultado de la 0.22.1»; aprobada por el usuario a las 10:22,
  «Genial», a «¿Preparo la 0.22.1, que solo añadiría al registro cuántas imágenes de página siguen vivas, para saber quién
  retiene esos 125 MB antes de arreglarlo?»). Se le dijo antes de empezar que no arregla nada. `ImagenesVivas` (Motor.swift,
  con candado): suma al crear el proveedor de `MotorPDFium.imagen(sinCopia:)` y resta en su `releaseData`; la línea
  `memoria desglose` añade `imágenes vivas N (X MB), en el cupo C`. Si tras vaciar la pestaña actual con la Mesa oculta
  quedan vivas más que en el cupo, las retiene otro (la vista o macOS); si no, los ~125 MB son otra cosa. Prueba: 1 más
  (T = 1326; 994 sin PDFium). En F5 se va con las líneas `memoria desglose`.
- **0.22, R3: vaciar las pestañas que no están a la vista** (10/12/2026; instalada y probada en el Mac a las 10:05–10:10,
  1325 de 1325: §9, «R3: resultado de la 0.22»; aprobada por el
  usuario a la 01:02, «Sí, vamos. Reduzcamos el tiempo para soltar memoria a 5 segundos en las versiones de prueba,
  ¿comprendes? luego lo aumentamos»). Se le dijo antes de empezar que con 5 s la vuelta a una pestaña parecerá peor de lo
  que será (foto borrosa un instante cada vez) y que la prueba de fluidez de la puerta 2 va con los 120 s. Un solo cambio:
  - `Visor/Vaciado.swift` (nuevo, sin AppKit ni PDFium): `VaciadoPestanas` (las cuentas: desde cuándo no se ve cada
    pestaña, cuáles tocan, cuánto falta para la siguiente) y `FotoPestana.reducir` (la imagen de una página, reducida para
    caber en su parte de 1 MiB; ancho múltiplo de 16 píxeles, alto por la forma; si ya cabe, la misma).
  - `MesaLectura`: `aLaVista` (la activa con la Mesa en pantalla y documento), `dejarDeVer` (posición, foto de las páginas
    visibles sacada del cupo, R5, la cuenta), `volverA` (fuera la cuenta; vaciada: reabrir y la foto mientras tanto; si
    no, la foto se tira), `vaciar` (documento cerrado en PDFium, imágenes fuera del cupo, `generacion` + 1), `reabrir` y
    `reabierto` (en la cola: abrir y `tamanos()`; en el hilo principal: si cambió el fichero o la disposición, la nueva,
    la posición con `posicionReabierta`, fuera la foto y el aviso `pagina` con las páginas nuevas), `comprobarVuelta` (con
    todas las visibles nítidas, fuera la foto y la línea `volver pestaña`). Lo que llega del motor trae la generación de
    su pestaña (`enCamino` es ahora clave → generación): lo de un documento ya cerrado no se usa. Las pestañas que nunca
    se han visto (abiertas con la Mesa fuera de la pantalla) cuentan también. Sin documento, `pedirDibujos` no pide ni
    protege nada. La línea `memoria` lleva `vaciadas V`.
  - Espera: `MesaLectura.esperaVaciar` = `VaciadoPestanas.esperaPrueba` (5 s). **En F5, `esperaProduccion` (120 s)**, con
    su prueba en `probarVaciado`.
  - Pruebas: 22 más sin PDFium (`probarVaciado` 15, `probarFoto` 7) y 7 con él (`probarReabrir`: cerrar es vaciar, reabrir
    da el mismo documento y, con el fichero cambiado, el nuevo). T = 1325 (993 sin PDFium), contadas con un script.
  - No se puede probar en la nube (AppKit): el usuario, en el Mac, con la guía de `APP.md` §21, «Por comprobar (0.22)»;
    el registro dice `memoria vaciar pestaña doc=N (…)`, `lectura volver doc=N: reabierta en T ms` y `memoria volver
    pestaña doc=N (T ms hasta la página nítida)`.
  - Límites conocidos: si el PDF se mueve o se borra mientras su pestaña está vaciada, al volver no se puede reabrir (se
    queda la foto y lo dice el registro; el visor de Apple guarda el documento entero y no tiene ese problema). Si el
    fichero cambió, el índice de la pestaña no se pone al día (el contrato no tiene aviso para eso).
    El usuario acepta ese precio y pide apuntarlo para la Biblioteca (10/12/2026, 10:01: «Apunta para más adelante este
    problema, para cuando realicemos la Biblioteca, por si se puede solventar de alguna forma, con referencias dinámicas o
    lo que sea»). Ideas [Probable]: que la pestaña vaciada guarde abierto su fichero, sin el documento de PDFium (un
    descriptor; en macOS, un fichero abierto se sigue leyendo aunque se mueva o se borre, y no ocupa memoria); al volver,
    si en su camino hay fichero, se abre ese (la versión nueva) y, si no, el guardado, con `FPDF_LoadCustomDocument` y
    `pread`. Y en la Biblioteca, los marcadores de macOS (`bookmarkData`), que siguen a un fichero que cambia de carpeta,
    también entre sesiones. Apuntado también en el Plan (sección Biblioteca) y en `CONTEXTO.md`.
- **0.21, una reserva de memoria por página** (9/12/2026; probada en el Mac a las 20:25, prueba a las 20:26–20:29: §9,
  «Memoria: resultado de la 0.21»; aprobada por el usuario a las 20:16,
  «Bien. Probemos el resultado», con la meta de memoria nueva de §9). Un solo cambio, sin nada visible:
  - `DocumentoPDFium.imagen(pagina:escala:)` reserva la memoria de la imagen una vez (`UnsafeMutableRawPointer.allocate`),
    la pone en blanco y PDFium dibuja en ella (`FPDFBitmap_CreateEx` con memoria de fuera: `FPDFBitmap_Destroy` no la
    suelta). `MotorPDFium.imagen(sinCopia:)` hace la imagen sin copiar: un `CGDataProvider` con `releaseData`, que suelta
    la memoria cuando nadie usa ya la imagen. Antes: un `[UInt8]` puesto a ceros y su copia `Data(datos)`, dos reservas
    del tamaño de la página por imagen (§9, «Memoria: diagnóstico de la 0.20»).
  - `dibujar` (pruebas, la línea `pdfium`) sigue con el `[UInt8]`; las pruebas comparan las dos, píxel a píxel.
  - Pruebas: 3 más en `PruebasLectura.swift` (`probarImagenSinCopia`: la imagen enseña la memoria dada, y doce de 16 MB,
    soltadas, dejan malloc como estaba), todas sin PDFium (T = 1296, 971 sin PDFium).
  - Lo que se espera [Probable]: con la prueba de la 0.20, lo que malloc guarda al bajar deprisa, más o menos la mitad, y
    la memoria en uso igual (la reserva de paso desaparece; el cupo y PDFium, igual). El usuario preguntó (19:49) si era un
    problema del Mac (no: es su forma de trabajar; nuestro es darle tanto que guardar) y si habíamos mejorado frente al
    visor de Apple (sin medir aún con la misma prueba; se hará en la puerta 2).
- **0.20, medir la memoria** (9/12/2026; probada en el Mac a las 16:05, prueba a las 16:08: diagnóstico en §9, «Memoria:
  diagnóstico de la 0.20»; aprobada por el usuario a las 15:24: «De acuerdo, lo
  haremos con la finalidad de obtener un diagnóstico preciso. Pero luego valoraremos si merece la pena ser tan estrictos
  con la memoria»). Solo mide; no cambia nada de lo que se ve:
  - `Medidas.desglose()`: la huella partida en anónima (`internal` + `compressed`), y de ella malloc en uso, malloc
    retenida (reservada menos en uso, `malloc_zone_statistics` de todas las zonas) y anónima fuera de malloc; lo demás de
    la huella, «resto» (gráficos y cachés purgables, sobre todo). `Alivio.disponible`: si `dlsym` encontró la función.
  - Línea `memoria desglose` justo después de cada línea `memoria`, con el cupo, las imágenes llegadas del motor desde la
    línea anterior, las que están en camino y si se encontró el alivio. Tras la actividad, dos líneas periódicas más con
    todo quieto (`periodica, quieto`, a los ~30 y ~60 s), para ver cuándo y de dónde se suelta lo que sobra.
  - Pruebas: 4 más en `PruebasMedidas.swift`, todas sin PDFium (T = 1293, 968 sin PDFium).
  - Cómo leerla, con la tabla «Memoria: lo que sobra» de §9: si lo que sobra al bajar deprisa sale en «malloc retenida»,
    es memoria soltada que macOS aún no ha recogido (arreglo: soltar menos o devolverla); si en «fuera de malloc» o en
    «resto», son copias o cachés del sistema al pintar (arreglo: pintar de otra manera, p. ej. imágenes en el espacio de
    color de la pantalla o capas por página).
  - Después, con el diagnóstico, se valora con el usuario si la meta de 500 MB merece tanto rigor (en el Mac; en el iPad
    el sistema cierra la app que pasa de su límite). Se le explicó (15:24): es memoria de trabajo (RAM), no disco; en el
    Mac, gastar de más solo frena el equipo si entre todas las apps falta memoria; en el iPad, el límite es real.
- **0.19.3, el pellizco** (9/12/2026; probada en el Mac a las 15:10: funciona; aprobada por el usuario, «Vamos con
  ello», 15:05). En el Mac: 1289/1289; corpus 3190/3190; usuario: «Genial. Todo perfecto». Líneas `nitidez`:
  «peticiones durante el pellizco 15» (15:11:36) y «8» (15:12:06): AppKit avisa de los cambios de `bounds` durante
  el gesto. La memoria, igual que antes (§9, «Memoria», resultados). Un solo cambio: mientras dura un pellizco (`pellizcando`, de `willStartLiveMagnify` a `didEndLiveMagnify`), cada cambio
  de zoom deja programada, si no la hay, una petición de las páginas que se ven al zoom de ese momento, que sale a los
  0,15 s (`MesaLectura.pausaPellizco`, `pedirDuranteElPellizco`, `pedirDibujos(conAdelanto: false)`). Así se piden como
  mucho unas siete veces por segundo mientras el zoom cambia, y una vez más cuando los dedos se quedan quietos sin soltar.
  Al acabar, como antes: se encaja lo desplazado y se pide todo, con el adelanto. Lo que deja de hacer falta no se dibuja
  (`deseadas`), y al llegar una imagen se sueltan las de otras escalas de esa página (R1). La línea `nitidez` cuenta las
  peticiones durante el pellizco. Sin pruebas nuevas: depende de AppKit y del reloj (T = 1289); se comprueba en el Mac.
  Coste esperado [Probable]: más trabajo del motor y más imágenes de paso mientras se pellizca.
- **0.19.2, nitidez corregida (I12)** (9/12/2026; probada en el Mac a las 14:56: funciona). Termina el cambio aprobado
  para la 0.19.1, que no llegó a actuar:
  - En el Mac (14:56): 1289/1289; corpus 3190/3190. Primera línea `nitidez`: «al pintar, 1.593 píxeles por punto (zoom ×
    pantalla: 1.593; lo que enseña ctm: 1.000); páginas pintadas píxel a píxel 162 veces, estiradas 0; … encajadas:
    página 0.00». Sus capturas de PDFium (14:57–14:58) son idénticas a PDFium solo (§9, «Nitidez»): la app ya no
    emborrona. Queda la diferencia del motor (Apple, letras más negras).
  - Usuario: «La nitidez con zoom y sin se ha aproximado mucho más, tanto entre sí como con el del Visor de Apple». Y:
    «La transición entre estados, eso sí, se ha hecho mucho más brusca […] como si la transición, mientras se sostiene el
    trackpad pellizco, sea muy lenta en comparación tanto al anterior propio, como al de Apple». [Probable] Durante el
    pellizco el visor estira la imagen anterior y no pide la del zoom nuevo hasta levantar los dedos (`pellizcando`, que
    solo se apaga en `didEndLiveMagnify`); en la 0.19.1 no se notaba porque la imagen final también salía suavizada.
    Hecho en la 0.19.3 (aprobado: «Vamos con ello», 15:05).
  - Usuario (15:05), sobre la diferencia del motor: «¿Esto deberíamos solucionarlo más adelante o lo mejor es dejarlo como
    está?». Respuesta: decidirlo en la puerta 2, con el pellizco y la memoria hechos; si molesta, primero oscurecer solo
    los grises intermedios (barato; cambia algo los grises de figuras); el plan B es que dibuje el motor de Apple (D11).
    El usuario: «De acuerdo» (15:08).
  - La 0.19.1 se instaló a las 14:38 (1287/1287; corpus 3190/3190). El usuario: «A proximidad, la diferencia persiste pero
    es más sutil. En la lejanía, la diferencia persiste y es más notable». Sus líneas `nitidez`: «al pintar, 1.000 píxeles
    por punto (zoom × pantalla: 1.734)» y «páginas pintadas píxel a píxel 0 veces»: `ctm` no lleva el zoom ni los píxeles
    de la pantalla (los guarda la base del contexto, §11), así que ninguna imagen se tuvo por buena y todas se estiraron
    suavizadas, con el encaje hecho en puntos enteros.
  - Sus 8 capturas (14:39–14:42), medidas en la nube con `scripts/visor/nitidez_capturas.py`, el PDFium de la app y sus
    PDF (§9, «Nitidez»): las de PDFium son la imagen de PDFium más una pasada de suavizado lineal; agrandar una capa a ×1 no
    cuadra. Además, a la misma escala, Apple da letras más negras que PDFium solo (diferencia del motor, aparte).
  - Hecho: el lienzo encaja cada página en los píxeles del propio contexto (`convertToDeviceSpace`, `Encaje.sitio` con
    escala 1, y `convertToUserSpace` de vuelta) y saca la escala de `userSpaceToDeviceSpaceTransform`; la línea `nitidez`
    dice también lo que enseña `ctm`. 2 pruebas más (T = 1289, 964 sin PDFium).
  - Lo que se espera: «páginas pintadas píxel a píxel» casi todas en reposo, «al pintar» igual a «zoom × pantalla» y
    capturas de PDFium que casen con «PDFium solo». Quedará la diferencia del motor; oscurecer los grises de PDFium
    (γ ≈ 1,5) la acerca a Apple en la nube, pero también oscurecería los grises de figuras y fotos: decidirlo con el usuario
    después de probar la 0.19.2.
- **0.19.1, nitidez (I12)** (9/12/2026; probada en el Mac a las 14:38: no actuó, ver 0.19.2; aprobada por el usuario,
  «Si», 14:07). Un solo cambio:
  - Resultado de la 0.19 en el Mac (instalada a las 13:23; 1271/1271; corpus 3190/3190): funciona, pero el usuario la vio
    «ligeramente más borrosa que Apple»; la memoria llegó a 633 MB (§9, «Memoria», resultado de la 0.19). La ventana estaba
    en una pantalla sin Retina: la página 1 del libro de De Grauwe (595,2 × 842,1 pt) a zoom 2,29 ocupaba 10 MB en el cupo
    (con Retina, 40). En el vídeo del usuario no se distingue: la compresión borra esa diferencia.
  - Causa probable (sin confirmar): las páginas caían entre píxeles (zoom de ajustar al ancho 2,29, margen 16 → 36,64 px) y
    el lienzo pedía suavizado al pintarlas (`NSImage` con interpolación alta), aunque la imagen del motor llevaba
    `shouldInterpolate: false` y no se sabe cuál mandaba; o la pantalla componía el lienzo desplazado medio píxel. Una parte
    puede venir de PDFium (se verá después del arreglo): en un PDF con texto, como el KOF, dibuja las letras algo más finas
    que el Mac; en el libro, que es un escaneado (cada página, una imagen), cuenta cómo estira la imagen del escaneo.
  - Hecho: `Encaje` (en `Disposicion.swift`, puro): la imagen buena de cada página se pinta píxel a píxel, sin suavizar,
    empezando en un píxel entero; la estirada (mientras llega la buena, o la que pasa de ladoMaximo) con sus cuatro bordes en
    píxeles enteros y suavizada. `ClipCentrado` deja lo desplazado en píxeles enteros (sin sacar del documento lo que estaba
    dentro; el rebote sigue); `MesaLectura.marco` pone la vista en píxeles enteros de la ventana (`backingAlignedRect`); tras
    cada zoom y al cambiar de pantalla (`viewDidChangeBackingProperties`) se vuelve a encajar y se piden las imágenes a la
    escala nueva. `LienzoLectura` pinta con CoreGraphics (sin `NSImage`) y las imágenes del motor llevan
    `shouldInterpolate: true`, para que el suavizado lo decida quien pinta.
  - Línea `nitidez` del registro (de prueba, como las de memoria: se quita en F5), §9.
  - Pruebas: 16 más en `PruebasLectura.swift`, todas sin PDFium (T = 1287, 962 sin PDFium).
  - Si aun así se ve más borrosa que Apple: con la línea `nitidez` se sabrá si la pantalla pinta a otra escala (entonces,
    zoom por disposición, §2) o si lo que queda es el dibujo de las letras de PDFium.
- **F2 empezada con la 0.19** (9/12/2026; probada en el Mac a las 13:23, ver arriba): el visor de lectura con PDFium, detrás
  del interruptor de Ajustes › Mesa (`mesaReiniciar {motor}`; se aplica al recargar). Con el de Apple, todo sigue como en la
  0.18.
  - Nuevos: `Visor/Cupo.swift` (R1), `Visor/Disposicion.swift` (columna de páginas, pura), `Visor/Lectura.swift`
    (`ClipCentrado`, `LienzoLectura`, `VistaLectura`: NSScrollView con aumento) y `Visor/MesaLectura.swift` (las órdenes de
    lectura del puente, §6, y R8).
  - Motor: páginas leídas y `reciclarSiToca` (R2, con `HuellaFichero` y `Alivio`), `mantenerAbiertas` (R5), `tamanos()` e
    `imagen(pagina:escala:)` (solo la imagen, sin contar letras ni tinta).
  - Reglas activas: R1 sin trozos (por encima de ladoMaximo, 4096 px por lado, la imagen se estira), R2, R5 y R8. **R3 y R4,
    en la 0.20** (al final, R3 llegó en la 0.22); trozos y miniaturas, y búsqueda (R6, R7), después. (Trozos, 0.27;
    miniaturas, 0.28; falta la búsqueda.)
  - En el visor de prueba no están (contestan `codigo: "motor"` o no hacen nada, §6): buscar, miniaturas, seleccionar,
    copiar, marcas, recortar y guardar. Los enlaces del PDF no se siguen (F3).
  - Pruebas: `PruebasLectura.swift` (48 sin PDFium y 24 con él: T = 1271, 946 sin PDFium) y 8 comprobaciones nuevas en
    `ver_mesa.js` (Ajustes › Mesa y el motor al recargar).
- **Fase F1 hecha; puerta 1 superada el 9/12/2026 a las 10:45** (0.18 en el Mac: 1199/1199 al instalar y el corpus,
  3190/3190 igual que la nube, en 0,7 s). La 0.17 pasó a las 10:01 (1117/1117; corpus 3012/3012). La Mesa sigue dibujando y seleccionando con PDFKit (`MesaMac` y `VistaMesa`
  en `TCEE.swift`). Del visor nuevo existen `Visor/Coordenadas.swift`, `Visor/Medidas.swift` (la Mesa mide con él el
  visor de Apple, §9), `Visor/Motor.swift` (PDFium: documentos, letras, enlaces e índice) y `Visor/Busqueda.swift`.
- **Hecho en la 0.18** (9/12/2026):
  - En `DocumentoPDFium`: `enlaces(pagina:)` (las anotaciones /Link del fichero: `EnlacePDF` con su recuadro, su
    `AccionEnlace` y `seSigue`), `indice(maximo:)` (`EntradaIndice` con nivel y `DestinoPDF`; a prueba de ciclos),
    `tieneTexto(en:)`, `buscar(_:pagina:)` y `buscarEnTodo(_:maximo:)`.
  - Búsqueda propia sobre las letras (`Visor/Busqueda.swift`, §7): sin mayúsculas ni tildes, como la de hoy, y con las
    palabras partidas unidas; la de PDFium distingue tildes y no las une (§11). Sus recuadros se parten en las letras
    generadas, así que no tapan el hueco entre dos celdas.
  - El mapa de módulo `CPDFium` lleva también `fpdf_doc.h` (enlaces, índice y destinos).
  - Pruebas: `PruebasBusqueda.swift` (25, sin PDFium) y 57 más en `PruebasMotor.swift` (el PDF de prueba tiene ahora
    enlaces, un destino con nombre y un índice con un ciclo): T = 1199 con PDFium, 898 sin él. El corpus compara además el
    índice, si tiene texto, los enlaces y unas búsquedas sacadas del texto de cada página de muestra (§8).
  - La línea `pdfium` cuenta las entradas del índice (con las de PDFKit al lado) y los enlaces de la página 1 (§10).
  - En el Mac (10:45): compiló a la primera; 1199 de 1199; corpus 3190 de 3190 (0,7 s). Índice igual que PDFKit en los
    cuatro PDF que abrió el usuario (`libro-degrauwe` 3, `kof-tablas` 38 dos veces, Redding 0); en la página 1 del KOF,
    9 enlaces y 8 se siguen (el otro, `mailto:`).
- **Hecho en la 0.17** (9/12/2026):
  - `DocumentoPDFium`: un PDF abierto que dura, usado siempre en la cola del motor (`MotorPDFium.en`, `esperando`, `abrir`;
    invariante I9). Tamaño visto de cada página sin cargarla, geometría (`GeometriaPagina` de la 0.14 sacada del motor),
    letras (`TextoPagina` y `LetraPDF`: código, caja, caja holgada, origen, ángulo, tamaño y tres marcas: generada, guion de
    fin de renglón y error de Unicode), qué letra toca cada punto (la de PDFium, D10), dibujar y cerrar. Sin cachés.
  - Pruebas: `PruebasMotor.swift` con un PDF que lleva su propia fuente (210 comprobaciones; T = 1117 con PDFium) y
    `PruebasCorpus.swift`, que compara el motor con la nube en los 15 PDF del corpus y solo informa (§8).
  - La línea `pdfium` del registro dice cuántas letras de la página 1 son generadas y cuántas son guiones (§10).
  - En el Mac (10:01): compiló a la primera; 1117 de 1117; corpus 3012 de 3012 en 15 documentos (1,1 s). La línea `pdfium`
    de `libro-degrauwe`: 4019 letras, 78 generadas y 4 guiones (lo mismo que la nube), leídas en 7,1 ms; dibujo, 22,9 ms.
- **Memoria decidida el 9/12/2026 a las 12:32:** reglas R1–R8 (§9, «Memoria»), estudiadas con la 8193 en la nube
  (`scripts/visor/memoria_pdfium.py`) y con otros visores. Hallazgo principal: PDFium retiene por documento lo que lee de
  cada página hasta `FPDF_CloseDocument` (249 MB tras leer entero `libro-degrauwe`), y reabrirlo cuesta 0–2 ms.
  F2 empezó con la 0.19 (arriba).
- **Hecho en la 0.16** (descargas con el visto bueno del usuario, 9/12/2026, 00:11):
  - PDFium chromium/8193 (160.0.8193.0) de bblanchon, paquetes del Mac y de Linux, con sus sumas en `app/mac/pdfium.conf`.
  - Nube alineada: `scripts/visor/pdfium_nube.sh` pone ese PDFium en un entorno con pypdfium2; con él, `seleccion.py` da
    23/23 y los casos de coordenadas salen iguales.
  - `Visor/Motor.swift` y sus pruebas (`PruebasPDFium.swift`, casos de `casos_pdfium.py`): T = 907 con PDFium, 867 sin él.
  - Instalador: PDFium comprobado, enlazado, dentro de la app con sus licencias; si algo falla, la app se fabrica sin él.
    Prueba simulada: 10/10, y detecta cinco fallos metidos a propósito.
- **Hecho antes:**
  - Corpus en el Mac (15 PDF; `kof-tablas` desde la sesión de la 0.15) y `scripts/visor/seleccion.py` (23/23 con la regla v0).
  - Coordenadas, comprobadas contra PDFium.
  - Pruebas al instalar: 842/842 con la 0.14 y 860/860 con la 0.15.
  - Línea base del visor de Apple (§9), con la sesión del usuario del 8/12/2026 (23:10–23:25, tres vídeos). Modo de medida
    apartado: `~/.tcee/medir-visor.apagado`.
- **Hallazgos de esa sesión que cambian el plan** (detalle en §7, §9 y §11):
  - `libro-degrauwe` es un escaneado. Las páginas 1–214 llevan capa de texto reconocido y las 215–257 no tienen texto. En
    estas, PDFKit reconoce el texto por dentro con Vision (53 líneas en `fallos.log`), pero tarde y no siempre: con
    Seleccionar, 22 pulsaciones y ninguna selección; el Resaltador encontró texto en 7 de 33 pulsaciones y en las demás hizo
    recuadro o nada. PDFium no reconoce texto: sin OCR propio, el visor nuevo no seleccionaría nada ahí.
  - Tablas: en las del KOF, el contenido va por filas y la regla v0 hace lo mismo que PDFKit (tabla 1: bajar por la mitad
    izquierda coge también la derecha). Cambiar de motor no arregla las tablas: hace falta una regla geométrica en F3.
  - Las «selecciones corridas en espacios largos» del usuario son los espacios que PDFium genera en los huecos: el
    resaltado tapa el hueco entre dos celdas. Pasa igual con PDFKit y con la regla v0; pdfrx (MIT) lo arregló en su 2.4.5 (§7).
  - Los «tirones» de la 0.15 mezclan las pausas del usuario con los atascos y no sirven para la puerta 2. Faltan dos medidas,
    iguales para los dos motores: atascos del hilo principal y tiempo en blanco (§9).
- **Encargos del usuario para su momento** (9/12/2026; sacarlos sin esperar a que pregunte):
  - Hecho (comprobado el 20/12/2026: el Plan ya no la tiene): borrar la pestaña «F3: decisiones» del Plan (sub-pestaña de
    «Visor propio», fichero `2976848e-3e30`) cuando todas las decisiones de F3 estén tomadas (11/12/2026, 14:58: «Acuérdate
    que luego debemos borrar esta pestaña, por ocupar espacio innecesario, una vez todas las decisiones estén tomadas»).
    **Hecho el 11/12/2026 (15:4x)**, con lo decidido en §7 y en el Plan.
  - Antes de cada decisión, buscar cómo lo han resuelto otros (herramientas de código abierto, Acrobat, Vista Previa)
    y llevárselo (11/12/2026, 15:00: «lo mismo puede aplicar al resto de decisiones, te ayudará saber cómo otros han
    resuelto las dificultades a las que nos podamos enfrentar»).
  - Superficies (`IOSurface`) para el lienzo por capas, apuntadas para más adelante (11/12/2026, 14:16; usuario: «Si
    mejorara de alguna forma el rendimiento de memoria o CPU, me parece bien. Sino, creo que es trabajo que podemos dejar
    (si quieres apuntado para más adelante)»). Para F5, o antes si la memoria aprieta. La que vale es la que ahorra: el
    motor dibuja cada página y cada trozo directamente en una `IOSurface` (en `imagen(pagina:escala:)` y `…trozo:`, en vez
    de `MemoriaPagina`), y la capa la enseña tal cual (`contents` = la superficie), sin la copia ni la conversión de Core
    Animation al entregarla (§9, «Resultado de la 0.38»). Preparar aparte una copia en superficie no ahorra nada: solo
    cambia el trabajo de sitio. Ahorro esperado [Probable]: la copia que Core Animation guarda de cada página a la vista
    (decenas de MB; hasta unos 120 MB bajando muy deprisa) y unos 19 ms por página a zoom 1,4 en el hilo principal (casi
    nada leyendo a ritmo normal). Para que la superficie corresponda a su imagen, guardarla con la clave del cupo
    (`superficies[clave]`, referencia débil), no por la identidad de la `CGImage`.
  - F3: las letras que PDFium añade por su cuenta (espacios y saltos de renglón «generados», `FPDFText_IsGenerated`) no
    deben estorbar al copiar ni al seleccionar. Desde la 0.17 el motor las marca (`LetraPDF.generada`); falta decidir en F3
    qué hace con ellas la selección y qué se copia. PDFKit también añade las suyas, y no las mismas (§10). Usuario:
    «Recuerda esto para que lo abordemos también».
  - F3: pintar la selección nosotros, cortándola en los huecos grandes, como pdfrx 2.4.5 (§7). Usuario: «recuerda esto».
  - F3, tablas: plantearle la decisión explicando lo que está en juego (qué hacen Acrobat y Vista Previa, las dos
    opciones, ejemplos con sus tablas del KOF) para que recuerde por qué se decide (§7).
  - Memoria, antes de construir las cachés (F2; la 0.17 aún no guarda páginas: cada método del documento carga la suya y
    la suelta): avisarle de que toca y llevarle información para decidir: cómo gestionan la memoria visores parecidos de
    código abierto (pdfrx, el visor de PDF de Chrome, pdf.js, Sioyek, MuPDF), propuestas y opciones. Ojo con su idea de
    que se trabaja con un PDF a la vez: en la 0.15 la memoria creció abriendo y cerrando el mismo libro (§9). **Entregado
    el 9/12/2026** (§9, «Memoria», y pestaña «Memoria del visor» del Plan; de Sioyek no encontré cómo lo hace, y su
    motor es MuPDF): falta su decisión.
  - **Hecho en la 0.55 (22/12/2026; arriba, «0.55, F5»)**. F5: quitar de la app todo lo que es de prueba: las líneas `medida` (0.15), `memoria` (F2), `memoria desglose` (0.20,
    con `Medidas.desglose`, `dibujadas`, `quietas` y `Alivio.disponible`) y `nitidez` (0.19.1, con
    `MedidaNitidez`, `alMedir` y `ClipCentrado.desvioAntes`; el encaje se queda) de `mesa.log`, la línea
    `pdfium` y la imagen `~/.tcee/pdfium/ultima-pagina-1.png` que deja `probarPDFium` al abrir cada PDF, y el modo de
    medida. Usuario (9/12/2026, 12:06): «Deberemos quitarlo al acabar, no lo olvides, pues así nos aseguraremos de que sea
    una APP en producción». Apuntado también en la fila de F5 del Plan. Las pruebas al instalar no corren dentro de la
    app: confirmar con él en F5 si se quedan. Desde la 0.22, también la espera de R3: `MesaLectura.esperaVaciar` vuelve a
    `VaciadoPestanas.esperaProduccion` (120 s; usuario, 10/12/2026: «Reduzcamos el tiempo para soltar memoria a 5
    segundos en las versiones de prueba… luego lo aumentamos»), con la prueba de `probarVaciado` que lo comprueba. La
    prueba de fluidez de la puerta 2 se hace ya con los 120 s. Desde la 0.23, también el menú Pruebas de `TCEE.swift` (fingir
    los avisos de memoria) y `avisoMemoria(fingido:)`. `ImagenesVivas` (0.22.1) se va con `memoria desglose`, y con ellas
    `Medidas.desglose(paginas:)`; `MemoriaPagina` (0.24) se queda: no es de prueba. Desde la 0.25, `VigiaAtascos`, las
    rachas del visor propio (`anotarRacha`, `cerrarRacha`, `lineaRacha`, `pintado`, `LienzoLectura.alPintar`) y los atascos
    de la línea `medida desplazar` del de Apple; desde la 0.26, `alPintarEnBlanco`, `pintadoEnBlanco` y las cuentas de
    pequeñas y buenas de la racha. La versión pequeña y la cola (0.26) se quedan; también los trozos y las pequeñas por
    delante (0.27), y se va la cuenta de trozos de la racha. Desde la 0.30, la medida de la memoria apartada: el paso 2c del
    instalador y sus dos casos simulados se quitaron en la 0.32; `Pruebas/MedidaApartada.swift` y `--apartada`, sin usar,
    se borran en F5. La cola con una sola buena en camino se queda.
- **Abierto:**
  - Diferencia del motor frente a Apple (letras de PDFium menos negras, §9, «Nitidez»): se decide en la puerta 2 con el
    usuario (acordado el 9/12, 15:08). Opciones: dejarlo; oscurecer solo los grises intermedios de lo que dibuja PDFium (γ ≈ 1,5 en la nube lo deja
    como Apple, pero toca también figuras y fotos); que dibuje el motor de Apple y PDFium solo dé las letras (D11).
  - Trozos sin el ahorro de memoria de R1 (0.27): R1 pide, con trozos, una imagen de fondo de la página entera de ≤ 2 Mpx
    (~8 MB); la 0.27 la deja a `ladoMaximo` (4096 px de lado: 47,4 MB en A4) y pinta los trozos encima, así que con mucho
    zoom gasta más, no menos. No se apuntó al hacerla. El usuario preguntó por qué no bajó la memoria (16:26: «Precisamente
    me comentaste que segmentando la página conseguiríamos reducir el consumo de memoria, ¿por qué no ha sucedido así?»;
    lo había dicho la pestaña «Memoria del visor» del Plan: «con zoom alto solo se dibuja el trozo que se ve»). Respuesta
    (16:3x): [Probable] unas cuatro páginas de 47 MB a la vez en el pico de las 16:03:39 (vivas 62, 351 MB; cupo 254 con 47
    imágenes); contrapartida [Probable]: durante el pellizco (sin trozos) y mientras llegan los de una zona nueva, el fondo
    se estira ~8 veces en vez de ~3. El ahorro que se le dio (unos 150 MB; en uso, de 413 a ~260) estaba inflado y se le
    corrigió a las 16:3x: el cupo estuvo lleno (251–254 de 256 MB) en todo lo hecho a zoom 8, y lo que no ocupe el fondo lo
    ocupan trozos ya vistos (LRU); [Probable] solo bajaría lo vivo fuera del cupo (lo que la vista retiene un momento: 15
    imágenes, ~97 MB, a las 16:03:39) y [Suposición] parte de lo apartado de PDFium, que es lo que hizo fallar la huella al
    minuto (768 MB). Se le explicó para no informáticos: el fondo es lo que se ve mientras no hay trozos; se elige su
    tamaño, no «trozos o pellizco»; hay términos medios (grande solo en la página que se mira). Antes de decidir: medir en la
    nube el malloc de paso de PDFium con fondo de 47 MB frente a 8 MB y trozos a zoom 8 (como en la 0.24, `/tmp/medir024`).
    Propuesto (16:3x) y aceptado (16:37, «Bien, comprendo que lo mejor es dejarlo para los retoques, ¿no?»): va a los
    retoques del final, medido antes en la nube. Opciones que medir: fondo grande (como ahora), fondo de ≤ 2 Mpx en todas,
    y el término medio, que le pareció «una opción solvente y sencilla»: grande solo en la página que se mira y pequeño en
    las demás (se le dijo [Probable] que con mucho zoom casi siempre se mira una sola página y el ahorro sería de las de
    alrededor, quizá poco). También se le explicó qué es la memoria apartada (borrador que PDFium suelta y el Mac no recoge
    en el acto; 240–370 MB de los 768 al minuto). Preguntó (16:41) si es preocupante, si merece la pena y qué implicaría
    reducirla. Respuesta: en el Mac no frena nada por sí misma ([Probable]: el Mac la recupera si otra app la necesita;
    Apple se quedó con 1,1 GB sin nada abierto en la 0.15); ayuda algo (reutilizarla: 55 frente a 70 ms en la 23, §9,
    «Resultado de la 0.24»); en el iPad [Suposición] podría importar (cierra lo que pasa de su límite). Opciones para los
    retoques, en este orden: (1) pedir al Mac que la recoja antes (`MallocSpaceEfficient=1` [Suposición]; precio [Probable]
    ~3 ms por página a zoom normal y ~15 ms con mucho zoom), medido junto con la comparación con Apple en la misma lectura;
    (2) menos borrador en PDFium (fondo pequeño o por franjas); (3) que él revise la meta del minuto para el Mac (comparar
    con Apple en vez de 500 MB fijos).
    Además, cuando llegue el retoque de las páginas en blanco (abajo), explicarle bien qué hace y qué implica antes de
    tocar nada (usuario, 16:21: «necesitaré, no obstante, que me expliques bien las implicaciones que tiene y qué es lo
    que se estaría haciendo»); lo había entendido como no dibujar las nítidas hasta parar, y se le corrigió.
  - Retoques del final (0.27, §9, «Resultado de la 0.27»): (1) páginas en blanco bajando a 24–30 páginas/s: una sola
    buena en camino a la vez y las pequeñas más lejos (hecho en la 0.30: [Probable] un 30–60 % menos en tres de cuatro
    rachas; quedan, sobre todo en las de solo foto, donde ni la pequeña da abasto, §9; si molestan, prepararlas de
    antemano en los ratos libres y guardarlas en disco: medido en la nube el 11/12 con De Grauwe, las 257 en 4,6 s de motor
    (17,9 ms cada una), 116 MB sin comprimir y 6,8 MB en JPEG de calidad 80, 26 KB por página; [Probable] unos 500 MB para
    las 19.600 páginas de la biblioteca contadas el 7/12, con un tope; el usuario lo preguntó a las 00:18); (2) atascos al alejar el zoom desde 8 (53–76 ms de media cada uno; el usuario
    no los notaba; tras la 0.32, sí: «Noto que hay enganchadas en los pellizcos hacia afuera», 01:02) y el de 272 ms al acabar la primera búsqueda (0.29): primero medir qué parte del hilo principal los da. Ninguno detecta la velocidad (el usuario rechazó un
    detector de parada, 15:47).
  - Páginas sin texto: **no se reconocen en el visor** (usuario, 11/12/2026, 00:17, ante la propuesta de hacerlo con
    Vision antes de F3: «nosotros planteamos incorporar al visor una herramienta avanzada de OCR, como dijimos; por lo que
    no me parece necesario hacerlo ahora»). Lo decidido el 8/12 (CONTEXTO.md, plan de la Mesa): OCR «el mejor y más
    versátil, para poder trabajar en otras plataformas», fuera Apple Vision, en el mismo fichero «como hace Acrobat»
    (OCRmyPDF con PaddleOCR o Tesseract, por lotes desde la Biblioteca; «puede adelantarse»). Con el texto dentro del PDF,
    el visor propio lo lee como el de las páginas 1–214 de De Grauwe, sin código nuevo. Mientras no exista, en el visor
    propio no se busca ni (desde F3) se selecciona en las páginas que son solo foto: el 7/12, 168 de 741 PDF de CECO y el
    Repositorio y 5 de 229 de la Bibliografía. Recomendado al usuario: adelantar el OCR por lotes a antes de retirar el
    visor de Apple, que sigue en Ajustes para esos PDF. F3 no depende de él.
  - Medidas de fluidez de la puerta 2, en F2, con el protocolo común.
  - Forma del protocolo común de los dos motores, en F2.

## 2. Decisiones

| Fecha | Qué | Por qué / evidencia |
| --- | --- | --- |
| 8/12/2026 | D9 (Plan): volver a la selección de PDFKit con `enableDataDetectors = false` (0.13) | La selección propia sobre PDFKit (0.12, 0.12.2) falló en tablas. Resultado: insuficiente (§11) |
| 8/12/2026 | D10: PDFium elige las letras | Frente a MuPDF, con `factura-obramat` y `bde-smi`: misma selección en 7 arrastres normales. Al pulsar en el margen, PDFium toma la letra más cercana y MuPDF salta al pie. Sin «�». BSD frente a AGPL |
| 8/12/2026 | D10 (anexo): el Resaltador solo hace recuadro con ⌥, como Seleccionar | Hoy, pulsar donde PDFKit no ve letra da recuadro (`hayTexto`). Se aplica en F3. El 9/12 el usuario pidió no depender de ⌥ («No me acordaré al utilizarlo»): propuesta en §7, por confirmar con los casos de F3 |
| 8/12/2026 | D11 («Vamos con ello»): visor propio sobre PDFium | Control total de selección, enlaces y dibujo, y la misma base para iPad y lápiz. Si la puerta 2 falla, vía intermedia (PDFKit dibuja, PDFium elige las letras) con lo hecho en F1 y F3 |
| 8/12/2026 | Proceso del visor | Un cambio por versión. Contrato del puente invariable. Interruptor Apple/PDFium en Ajustes hasta F5. Corpus fuera de git. Este documento es memoria para agentes (usuario: «Debe servir de documento para ti, no una guía para mí») |
| 9/12/2026 | PDFium chromium/8193 (160.0.8193.0), paquetes de bblanchon para el Mac y para la nube | La última publicada (30/11/2026). pypdfium2 trae la 8149, que bblanchon no publicó: la nube usa el `.so` de Linux de la misma versión que la app (`pdfium_nube.sh`). Descarga aprobada por el usuario («Sí», 00:11) |
| 9/12/2026 | La app pide macOS 13 (antes, 12) | La biblioteca de PDFium está hecha para macOS 13 (`LC_BUILD_VERSION` minos 13.0); el Mac del usuario tiene 26.5.2 |
| 9/12/2026 | Accesibilidad con VoiceOver: ninguna | Usuario: «Esto, si es para nosotros, no lo necesitamos. Lo puedes descartar si es una prestación para el usuario». El visor propio no expone su texto a la accesibilidad de macOS (PDFKit sí lo hacía): VoiceOver, «Leer en voz alta» y las herramientas que leen la pantalla por accesibilidad no verán el texto; para revisar, capturas |
| 9/12/2026 | Reglas de memoria R1–R8 (§9, «Memoria») | Medido en la nube: PDFium retiene por documento hasta `FPDF_CloseDocument` (249 MB con `libro-degrauwe`) y reabrir cuesta 0–2 ms; otros visores en la pestaña «Memoria del visor» del Plan. Aprobadas por el usuario: B2, B4, C1, E y F (11:34–12:06); A2 y D (12:32, «Vale. Vamos a probarlo»). R2 recicla entre dos trabajos y no «en un momento quieto», como decía la propuesta: en un desplazamiento largo no lo habría (se le explicó) |
| 9/12/2026 | Nitidez (0.19.1): encajar en píxeles enteros sin dejar el aumento de NSScrollView (I12) | La 0.19 se vio algo más borrosa que Apple en una pantalla sin Retina. Encajar es un cambio pequeño y la línea `nitidez` dirá si basta; si la escala al pintar no es la de las imágenes, o sigue borrosa con todo encajado, zoom por disposición (el lienzo en puntos de la pantalla, sin aumento). Aprobado por el usuario («Si», 14:07) |
| 11/12/2026 | Lienzo por capas antes de F3 (camino B), con la prueba fija automática primero | Tras la 0.35 el usuario pidió centrarse («andamos en círculos, haciendo retoques menores»): ¿es la mejor versión en memoria y procesador? Respuesta: no; lo mejor medido es la 0.34 con el recorte, y las pruebas no eran comparables (zoom distinto en cada una). Los dos problemas que quedan vienen del lienzo único; opciones: A (volver a lo mejor medido y pasar a F3) o B (rehacer el lienzo por capas antes de F3). Recomendada la B; usuario (11:05): «lo apruebo», con el trabajo separado de lo hecho y probado por Claude en lo posible |
| 11/12/2026 | 0.35: el cupo cuenta lo que retiene la vista (R1) y las páginas encogidas se dibujan solo por el trozo que se pinta; los dos a la vez | Resultado de la 0.34 (§9): bajando deprisa a zoom 1,43, huella hasta 926 MB y aviso de macOS, con 218 MB retenidos por la vista fuera del cupo; y al alejar desde el zoom máximo, vueltas largas de hasta 473 ms, con cada imagen de 4096 px procesada entera en cada parte del lienzo. Propuesto uno por versión (primero la memoria); el usuario (10:08): «Implementa los dos cambios». La medida (vueltas, retenido) dice cuál de los dos actúa |
| 11/12/2026 | 0.34: las páginas que hay que encoger, con el suavizado bajo; fuera la medida del lienzo preparado | Resultado de la 0.33 (§9): en las seis vueltas largas al alejar, todo el tiempo en atender (AppKit pinta en el acto durante el pellizco), nada en nuestro código ni en Core Animation, y en cada una se encogieron de 6 a 40 megapíxeles con el suavizado alto. El bajo cuesta lo que el sitio y no lo que la imagen; se ve algo menos suave solo mientras se aleja y hasta que llega la exacta (dicho al usuario). Usuario (09:42): «si» |
| 11/12/2026 | 0.33: quitar las letras más negras y medir, sin cambios a la vista, las enganchadas al alejar y la memoria retenida | Propuesto tras el resultado de la 0.32 (§9): las enganchadas al alejar con pellizco no son nuevas y su causa no está medida (lo de `LienzoLectura.draw` es poco: el tiempo estaría en lo que AppKit y Core Animation hacen después) y la memoria en uso pasó de 500 bajando deprisa, con unos 290 MB de imágenes vivas fuera del cupo. Arreglar sin medir sería a ciegas: primero medir, el arreglo en la 0.34. Usuario (09:11): «Bien, apruebo estas dos cosas. Vamos con ello» |
| 11/12/2026 | Fuera las letras más negras: como las dibuja PDFium | Usuario (01:02), tras probar la 0.32 y cambiar tres veces el interruptor: «Olvidamos las letras más negras. Dejamos como las dibuja Chromium y ya está». Se quitan del todo (propuesto como 0.33): `Grises`, el ajuste Mesa › Letras y la carpeta `pequenas-400-negras` de cada libro, que borraría la propia app al abrirlo |
| 11/12/2026 | La 0.32 con los tres cambios a la vez (búsqueda, letras y libros en disco), con una prueba corta | Usuario (00:38): «Aplica las tres modificaciones a la vez. Diseña la prueba para que sea rápida y podamos ver sus resultados fácilmente, manteniendo perfectamente el trackrecord de lo que sucede con los parámetros que nos importan». Las letras más negras, por defecto (lo notó: «las letras las noté más nítidas en Apple»), con el interruptor para comparar; la prueba, en APP.md §21, «Por comprobar (0.32)» |
| 11/12/2026 | Puerta 2 pasada; lo siguiente, 0.32 (búsqueda), 0.33 (letras) y 0.34 (versiones pequeñas y texto en disco), y después F3 | Usuario (22:49, tras la sesión): «tampoco veo un problema en estas cuestiones, teniendo en cuenta lo que hemos ganado»; (00:16) de las páginas en blanco, «No pasa nada entonces»; (00:33) «creo que estamos alineados». Sus reglas para la 0.34 (00:33): empezar a preparar las versiones pequeñas «incluso al abrir el PDF […] siempre y cuando no entorpezca la experiencia y se pueda siempre hacer sin "molestar"»; en disco, «mantener únicamente las últimas dos o tres leídas (puestas en pantalla)»; y el texto, con la misma norma. Las letras: «sería como elevar el contraste» (γ: sube el contraste de los grises intermedios; blanco y negro no cambian) |
| 11/12/2026 | El OCR, herramienta de la Mesa con tres alcances; guardarlo aparte, a estudiar con la Mesa completa | Usuario (00:33): «NO quiero que se puedan hacer únicamente por lotes […] debe aparecer como una herramienta más que ofrece la mesa y debe ofrecer la posibilidad de hacerlo por lotes (entre los PDFs abiertos actualmente en la mesa), en el PDF que está en pantalla cuando se llama el gadget, o incluso sobre un conjunto de páginas, únicamente, del PDF que está en pantalla»; y (00:38) «No dije todos, dije una selección»: por lotes, entre los PDF abiertos que se elijan; y del texto aparte, sin tocar el PDF: «mantén en memoria que existe esta opción […] y cuando tengamos TODA la mesa completa podemos (y debemos) abordarla». Plan (Tab 1), fase 7, al día |
| 11/12/2026 | Sin OCR en el visor: el de las páginas sin texto será el OCR por lotes del plan (OCRmyPDF, en el propio PDF) | Usuario (00:17), ante la propuesta de reconocerlas con Vision antes de F3: «nosotros planteamos incorporar al visor una herramienta avanzada de OCR, como dijimos; por lo que no me parece necesario hacerlo ahora». La propuesta chocaba con lo decidido el 8/12 (OCR fuera de Apple Vision y dentro del fichero). Recomendado adelantar el OCR por lotes a antes de retirar el visor de Apple |
| 11/12/2026 | Tras la puerta 2: la primera búsqueda, con el texto leído en segundo plano al abrir; las letras, más negras si no es exigente | Usuario (00:16): de leer el texto en segundo plano, «Sí, esto sería ideal. Es una muy buena solución»; de las letras, «las noté más nítidas en Apple que en nuestro visor. La diferencia se nota, pero si es muy exigente el cambio, no merece la pena». Propuesto: la 0.32, la búsqueda; la 0.33, γ ≈ 1,5 en los grises de lo que dibuja PDFium, con un interruptor en Ajustes › Mesa para comparar (toca también figuras y fotos) |
| 10/12/2026 | El fondo de los trozos se queda grande; a la puerta 2 sin versión de atascos | Tras la 0.31 (huella al minuto 352 MB, 0 atascos): el fondo pequeño ya no hace falta para la memoria y solo adelantaría los trozos en páginas pesadas, a cambio de verse más borroso; los atascos que quedan (alejar desde zoom 8, final de la primera búsqueda) no los notó el usuario, así que se miran a propósito en la sesión de la puerta 2 y se arreglan solo si se notan. Usuario (22:34): «Sí. Genial.». La medida del instalador (paso 2c) se quita en la próxima versión que toque la app |
| 10/12/2026 | La app arranca con `MallocSpaceEfficient=1` (0.31; Info.plist, `LSEnvironment`) | Medido en el Mac al instalar la 0.30: el motor deja apartados 5 MB en vez de 37 (y 53 en vez de 157 dibujando), sin tardar más por página; `MallocLargeCache=0` se queda a medio camino. Es la memoria que hacía fallar la huella al minuto (0.27: 768 MB; 0.28: 710). Propuesto al usuario con su precio ([Probable] ninguno que se note) y aprobado (22:16): «Genial. Vamos.» |
| 10/12/2026 | Medir la memoria apartada en el Mac al instalar (0.30), con malloc como viene y con dos ajustes | En la nube (Linux, glibc) no se puede medir lo que hace el malloc del Mac, y lo apartado es lo que hizo fallar la huella al minuto (0.27: 768 MB; 0.28: 710). Si un ajuste lo quita, se podría poner a la app (Info.plist, `LSEnvironment`) [Probable]; se decide con el usuario a la vista de las cifras. Aprobado con la 0.30 (17:34, «Sí»): «no te pide nada y no cambia la app» |
| 10/12/2026 | Una sola buena en camino a la vez; las pequeñas, seis pantallas por delante (0.30) | Retoques del final, punto 2. El fondo de los trozos sigue grande por ahora: el término medio, descartado (usuario, 17:32: «De acuerdo, no volveremos a mencionarlo»); el pequeño, que no arregla solo la huella al minuto (§9), se decide tras la medida del Mac. Explicado al usuario antes de tocar nada, como pidió (16:21): no deja de dibujar las nítidas al bajar; solo no pide dos a la vez. Aprobado (17:34): «Sí» |
| 10/12/2026 | R3 vuelve a 120 s al final de todo (F5), no antes de la puerta 2 | Usuario (17:26), sobre el punto 4 de los retoques: «Esto no lo haremos hasta que acabemos todo el trabajo, es un retoque menor y solo me haría gastar más tiempo». La sesión de la puerta 2 se hace, pues, con 5 s (cambia lo dicho en la fila del 10/12 sobre la puerta 2 «con los 120 s»): con un solo libro no cambia nada; con varias pestañas, la memoria sale algo mejor que en producción [Probable] |
| 10/12/2026 | La búsqueda en el visor propio (0.29), por tandas en la cola del motor; R7 sí, R6 no | Lo último de F2. Usuario (17:09): «Genial. Vamos». Como la de MesaMac (contrato igual, `{n, i}`), pero sin parar el hilo principal (la de PDFKit, `findString`, sí lo para) y uniendo las palabras partidas. R6 no hace falta: los recuadros se guardan al buscar |
| 10/12/2026 | Al pulsar una miniatura que se ve a medias, el panel se mueve lo justo para enseñarla entera (0.28.2) | El usuario, tras la 0.28.1 (17:01, con captura), preguntó si una miniatura pulsada que quedó medio fuera era el fallo que se le había descrito; se le explicó que es un hueco de la regla, no un fallo del código. Aprobado (17:03): «Genial. Implementalo» |
| 10/12/2026 | La miniatura que se lee, en medio del panel; al pulsar una, el panel no se mueve (0.28.1) | Usuario tras la 0.28 (16:51, con vídeo): «sigue a la página sin que la miniatura que estamos viendo (la de contorno azul) quede en medio, lo que sería lo ideal». Avisado de que centrar al pulsar movería el panel bajo el ratón; propuesto no moverlo al pulsar. Aprobado (16:55): «Sí, así me parece perfecto» |
| 10/12/2026 | Miniaturas en el visor propio (0.28); R1 deja la versión pequeña | Lo siguiente de F2 tras la 0.27 (orden acordado a las 15:25: pequeña, miniaturas, búsqueda). Usuario (16:21): «Perfecto. Vamos con ello». Como las del de Apple (150 × 196, una columna, la actual marcada y seguida, clic para ir) y con la versión pequeña de la 0.26 como imagen; para que la miniatura no desaparezca al llegar la buena, R1 ya no tira la pequeña (0,45 MB; sale por LRU) |
| 10/12/2026 | Trozos y pequeñas por delante, juntos (0.27) | El usuario (15:47) prefirió hacer ya los trozos (antes «no por ahora») y las pequeñas por adelantado, en una versión: «más sencillo dejarlo hecho ahora». Sin detector de parada (lo rechazó: «podría fallar»): el orden de la cola basta. Cloud: los trozos salen iguales que la página entera en el PDF del motor y en la página 23 de De Grauwe; en la 17, distintos en los trazos que hay sobre el escaneado (§9, «Trozos») |
| 10/12/2026 | Versión pequeña primero (0.26) y orden de F2: pequeña, miniaturas, búsqueda; trozos, no por ahora | El usuario notó páginas en blanco al bajar deprisa (15:19) y preguntó si arreglarlo no gastaría mucha memoria: ~0,45 MB por página pequeña frente a ~15 MB de la buena. Aprobado a las 15:25: «Intentémoslo, de acuerdo»; miniaturas, «Cierto»; búsqueda, «Perfecto»; trozos (nitidez con mucho zoom: por encima de ~2,4 en pantalla ×2 la página se estira), «Esto no es necesario, realmente está muy bien la nitidez» |
| 10/12/2026 | Retoques y prueba final, al final: se sigue construyendo en prueba | Usuario (15:19), ante la 0.26 propuesta (R3 a 120 s antes de la sesión de la puerta 2): «No, déjalo por ahora apuntado. Vamos a seguir construyendo en prueba y dejamos los retoques finales para cuando esté todo hecho. Sino las pruebas me consumirán mucho tiempo innecesariamente». La sesión de la puerta 2, la memoria (huella al minuto de parar, §9, «Resultado de la 0.25») y los 120 s de R3 van al final (F5). Riesgo, dicho al usuario: la puerta 2 servía para decidir a tiempo si seguir con el visor propio; con la 0.25 (ni un atasco), [Probable] pequeño. Las pruebas de cada versión, cortas |
| 10/12/2026 | Tiempo en blanco: no se mide en el registro; a ojo en la puerta 2 | Usuario (12:08), tras la 0.25: «No sé si esto es necesario. Yo lo veo bien tal y como está». Para Apple solo había vídeos; el usuario no notó páginas en blanco bajando a 28 páginas/s. Condición propuesta: en la sesión de la puerta 2, bajar deprisa con los dos visores y mirarlo |
| 10/12/2026 | Fluidez (0.25): medir los atascos del hilo principal en los dos visores, no los tirones de la 0.15 | Lo aprobado (11:54) era medir los tirones del propio «igual que ya medimos los del visor de Apple»; esos tirones cuentan también las pausas entre gestos y no sirven para la puerta 2 (§9). Se le avisó antes de empezar y se hace la medida acordada en §9 («Medidas que faltan»), igual en los dos |
| 10/12/2026 | Memoria cerrada tras la 0.24 | Lo que el visor usa, como mucho 314 MB de 500; lo apartado que queda es memoria de trabajo de PDFium (§9, «Resultado de la 0.24»), y quitarlo pide dibujar por bandas o fabricar PDFium con otro asignador. La meta se mira en la sesión de la puerta 2. Usuario (11:54): «Sí. Vamos con ello» |
| 10/12/2026 | Imágenes de página con `mmap`/`munmap`, fuera de malloc (0.24) | Prueba de la 0.23.1: el mismo gesto (vaciar una pestaña) devolvió la memoria en el acto una vez (660 → 212 MB) y la dejó apartada otra (336 MB «fuera de malloc», huella 516); `malloc_zone_pressure_relief` devuelve 0 siempre. Con `munmap` vuelve siempre en el acto; precio, estrenar memoria en cada imagen. El resto de la app sigue con malloc (muchas reservas pequeñas, donde reutilizar compensa). Aprobado por el usuario (11:31, «Vamos con ello») |
| 10/12/2026 | R3 (0.22) con 5 s de espera en las versiones de prueba; 120 s en F5 | Usuario (01:02): «Reduzcamos el tiempo para soltar memoria a 5 segundos en las versiones de prueba, ¿comprendes? luego lo aumentamos». Avisado: con 5 s la vuelta a una pestaña parecerá peor de lo que será, y la prueba de fluidez de la puerta 2 va con 120 s |
| 9/12/2026 | Una reserva de memoria por página (0.21) y meta de memoria por la memoria en uso y la huella al minuto de parar | Diagnóstico de la 0.20: lo que sobra es memoria soltada que malloc guarda; en uso, como mucho 415 MB. Se le explicaron al usuario las alternativas (dejarlo; reutilizar las hojas; dibujar menos al bajar muy deprisa). Aprobado («Bien. Probemos el resultado», 20:16) |
| 9/12/2026 | Medir antes de arreglar la memoria (0.20) | Lo que sobra al bajar deprisa (§9) tiene tres sospechosos y ninguna medida que los separe. Aprobado por el usuario («De acuerdo», 15:24), que pide valorar después si merece la pena tanto rigor |
| 9/12/2026 | Pellizco (0.19.3): pedir las páginas visibles al zoom del momento durante el gesto, como mucho cada 0,15 s | Con la 0.19.2 la página quieta salía nítida y el usuario notó «mucho más brusca» la transición mientras mantenía el pellizco: hasta levantar los dedos se veía la imagen anterior estirada. Aprobado por el usuario («Vamos con ello», 15:05) |
| 9/12/2026 | Diferencia del motor frente a Apple: decidirla en la puerta 2 | Usuario (15:05): «¿solucionarlo más adelante o dejarlo como está?». Recomendado: decidir en la puerta 2; si molesta, primero oscurecer solo los grises intermedios; plan B, D11. Aceptado por el usuario («De acuerdo», 15:08) |
| 9/12/2026 | Búsqueda propia sobre las letras (0.18) | La de PDFium (`FPDFText_FindStart`) no encuentra «linea» en «línea» ni «selección» partida a final de renglón (probado en la nube). La Mesa de hoy busca sin tildes (PDFKit, `.diacriticInsensitive`), así que la nueva tampoco las distingue |
| 9/12/2026 | Si PDFium falla al instalar, la app se fabrica sin él | `Motor.swift` compila sin el módulo `CPDFium` (`#if canImport`). Sin PDFium la Mesa sigue como en la 0.15: mejor que dejar al usuario sin actualizar. El aviso del instalador, la primera línea de las pruebas y `TCEEPDFium` en Info.plist lo dicen |
| 8/12/2026 | Descartados | pdf.js (usuario: «lo descartamos ya»). Visores GPL (SumatraPDF, Sioyek, Evince). MuPDF como motor (AGPL). Nutrient y Apryse (de pago) |
| 20/12/2026 | F4: todas las marcas con el dibujo de la Mesa, venga de donde venga (solo en la memoria) | El usuario: «el visor no debe mostrar diferente un subrayado según su origen, tiene únicamente que respectar su existencia y mostrarlo de la forma en la que se haría si este se hiciese en nuestro visor»; «Homogeneizar el dibujo, si se puede». PDFium lo hace: sin el /AP de su programa y con el color de la Mesa, les hace uno (probado en la nube, §7b). Solo Highlight, Underline y StrikeOut (y las notas, en la 0.51); los trazos, formas y cuadros de texto de otros programas, con el suyo: la Mesa no tiene uno propio |
| 20/12/2026 | El rojo, cuarto color del pincel (tecla 4) | El usuario (17:01): «La mesa también debe tener color rojo»; así ningún color del corpus se queda fuera (9 resaltados y 3 subrayados rojos) |
| 20/12/2026 | Deshacer y rehacer en F4 (0.52) | No existen con el visor de Apple; el usuario: «Me gustaría que existiera» |
| 20/12/2026 | Sin agente que revise el código en cada versión | El usuario (17:47): «No hagas esto en cada ronda, no es necesario. Si el programa no compila, lo sabemos directamente y podremos corregirlo. Así tampoco gastamos cuota de forma estúpida». Un fallo de compilación lo da el instalador en el Mac (no instala) |
| 20/12/2026 | No se arregla el fallo del visor de Apple con Miniaturas (§7b, 15) | El usuario: «Vamos a eliminar la opción del Visor Apple al final, por lo que es sumar trabajo innecesariamente» |
| 20/12/2026 | Los resaltados los pinta la Mesa, cada marca de una vez y con los renglones cortados a mitad de lo que se pisan (0.48.1; I13) | El usuario (18:43, «Sí») eligió el arreglo limpio frente al rápido (cortar los renglones y que los pinte PDFium), que deja una raya en cada junta (§7b, «Dibujo de los resaltados»). Así lo hacen Acrobat y Vista Previa: la marca entera en un grupo transparente. Dos marcas distintas que se pisan sí se suman, como en ellos |
| 20/12/2026 | Los subrayados y los tachados también los pinta la Mesa, con la raya de PDFium (0.49; I13) | Una sola manera de pintar las marcas de texto, las del PDF y las nuevas: así se ven iguales venga de donde venga (la decisión del usuario de F4) y una marca nueva no necesita una anotación en la memoria de PDFium. La raya, la que PDFium les hacía en la 0.48 (medida con la 8193): lo que ya vio el usuario |
| 20/12/2026 | Las marcas sin guardar, en un diario de la pestaña (0.49; I14), no en anotaciones de PDFium | Las anotaciones hechas en la memoria de un FPDF_DOCUMENT se perderían al reciclarlo (R2) o al vaciar la pestaña (R3); el diario sigue y se vuelve a aplicar al cargar cada página. Y guardar (0.50) lo hace `mesa_guardar.py`, no PDFium: el diario es lo que se le manda (poner y quitar) |
| 21/12/2026 | El menú de una marca, encima del renglón pulsado y centrado donde se pulsó (0.50) | El usuario lo quería en el punto tocado; encima del renglón, para no tapar lo que se acaba de tocar, como pide la queja más repetida del menú flotante de Acrobat (sale donde se hace clic y tapa lo que se ajusta). «Hazlo con la 0.5» |
| 21/12/2026 | Guardar con el visor propio, de prueba, en una copia «(copia Mesa)» junto al original, numerada si ya existe y sin pisar nada; después la pestaña es la copia (0.50; I15) | Lo pidió el usuario para probar sin riesgo (20/12: «únicamente una solución temporal de prueba, luego se guardará sobre el original, como todo el resto de visores»; 21/12: «Exacto»). La pestaña pasa a la copia como tras «Guardar como» en Acrobat: si se quedara en el original, el siguiente guardado partiría otra vez de él y perdería lo guardado antes |
| 21/12/2026 | Lo cambiado mientras se guarda sigue sin guardar, en vez de no dejar cambiar nada mientras tanto (0.50) | Con el bloqueo, un cambio hecho en ese segundo se perdía o había que rechazarlo con un aviso; así el visor (`trasGuardar`) y la página (lo que mandó) saben qué quedó fuera y lo guarda el siguiente ⌘S |
| 21/12/2026 | Antes de salir de la app (⌘Q, el Dock, apagar, reiniciar o cerrar la sesión, el botón rojo) o de recargarla (⌘R) con marcas sin guardar, la pregunta de cerrar una pestaña, en la Mesa y con su documento delante, una por documento y en el orden de las pestañas; Cancelar, o un guardado que falla, lo para todo (0.50.1) | El usuario, tras probar la 0.50: «El aviso no sale cuando se cierra la APP, por lo que los cambios no quedan guardados y esto no puede suceder. Debería salir el mismo aviso y volver al Gadget Mesa con el aviso». Una por documento, como Acrobat. Lo decide la página, que sabe qué está sin guardar (`hayCambios`, `antesDeSalir`); la envoltura espera 3 s a lo primero y sin límite a lo segundo (decide el usuario), y si la página no contesta pregunta ella, para que nunca se quede sin poder salir. Solo con el visor propio, el que guarda, como al cerrar una pestaña |
| 21/12/2026 | Los cursores del visor propio: sobre el texto, la I del sistema con una insignia de la herramienta (el Resaltador, con el color y el símbolo de lo que hará; el Comentario y el Agente) (0.50.1) | Aprobado con la 0.50.1. La I se queda, porque se sigue seleccionando texto, y la insignia dice qué pasará al soltar; el punto caliente, el de la I, para no mover dónde empieza la selección. Al tachar, rojo, porque el tachado es siempre rojo (mesa.js, 0.12). Solo en el visor propio: el de Apple se quitará. Los de las notas, los cuadros y recortar (lista de paridad, 55 y 56), con la 0.51 y la 0.53 |
| 21/12/2026 | Aplazado a la fase de producción: la tarea de instalar cierra la app sin preguntar (`pkill -x TCEE`, que manda SIGTERM: sin manejador) y no hay guardado automático ni recuperación tras una caída | El usuario (17:27): «lo dejamos para más adelante»; «GUÁRDALO para más adelante y asegúrate que lo solucionemos»; «lo resolveremos más adelante, con la Actualización»: cuando la app se actualice desde su propia pantalla, en vez de con la tarea de instalar, preguntará antes como con ⌘Q. Hasta entonces `scripts/instalar_app.sh` no cambia; antes de instalar conviene guardar las marcas (o salir con ⌘Q, que pregunta) |
| 21/12/2026 | Las notas, todas con el icono de la Mesa, también las de otros programas (0.51; I13) | Como el visor de Apple, que las dibuja todas con su icono de comentario, del color de la nota («F4 copia la Mesa tal cual»; «Homogeneizar el dibujo, si se puede»). PDFium les hace un icono suyo, amarillo y negro, o el de su programa |
| 21/12/2026 | Los cuadros de texto del PDF sin tocar, con su dibujo (el de PDFium); al moverlos, ensancharlos o escribir encima, como los de la Mesa (0.51) | Lo que hace el visor de Apple con los de otros programas («se rehace como los de la Mesa», mesa.js). Su dibujo puede llevar fondo, borde, otra letra o texto con formato, que la Mesa no hace: mientras no se tocan, se ven como los hizo su programa |
| 21/12/2026 | Mientras se arrastra una nota o un cuadro, se ve encima (`VistaMarcaMovida`) y no en la página (0.51) | Dibujar la página otra vez con cada movimiento del ratón tardaría (la página entera o sus trozos cada vez); así se dibuja dos veces, al empezar y al soltar. El dibujo de encima es el del motor (`PintorMarcas.dibujar`) |
| 21/12/2026 | El asa del ancho de un cuadro, solo en las páginas sin girar (0.51) | En una girada, el ancho del cuadro no va a lo ancho de la pantalla y la doble flecha engañaría; ahí se mueve, pero no se ensancha. Muy raro: casi no hay cuadros de texto en páginas giradas |
| 21/12/2026 | Con Comentario y con Texto, un clic no sigue los enlaces (0.51) | Como el visor de Apple: con esas herramientas, un clic hace una nota o un cuadro. Con el Resaltador y el Agente, como desde la 0.47 |
| 21/12/2026 | Las notas que guarda `mesa_guardar.py`, de 20 × 20 (0.51) | PyMuPDF las hace de 16 × 16 (hallado con `ida_vuelta_guardar.py`): una nota de la Mesa encogía al guardarla |
| 22/12/2026 | Deshacer y rehacer (0.52): cada cambio de una marca, uno a uno (hacerla, cambiarla, moverla o ensancharla, borrarla, también las del PDF); no guardar, recortar, seleccionar ni desplazarse | Propuesta de seis puntos aprobada por el usuario a las 12:05 («Genial. Impleméntalo»). Se deshace lo que cambia el documento, no mirarlo (seleccionar, desplazarse); recortar solo copia una imagen al portapapeles, y guardar no se deshace en ningún visor de los mirados (Acrobat; el de Syncfusion) |
| 22/12/2026 | El historial, por pestaña y de la página (mesa.js); al cerrarla, se pierde; hasta 500 pasos | Las marcas sin guardar ya son de la página (`sucias`, `borradas`) y del diario de cada pestaña; el visor no necesita pasos. La guía de Apple pide no poner límites innecesarios: 500 cambios de marcas no gastan memoria que se note |
| 22/12/2026 | También después de guardar, y la marca del PDF que vuelve justo a como está en el fichero deja de contar como cambiada (`d.fichero`, `mesaRestaurarMarca`) | Acrobat lo apaga al guardar; la guía de Apple pide deshacer desde que se abre o se guarda el documento, y el usuario lo aprobó así (punto 3). Sin la regla del fichero, deshacer todo dejaría el punto de la pestaña y guardaría lo mismo otra vez |
| 22/12/2026 | ⌘Z y ⇧⌘Z, y Edición › Deshacer y Rehacer con el nombre del paso; ningún botón en la paleta; escribiendo en un campo, ⌘Z es de lo escrito | Punto 4. La guía de Apple: el nombre de la acción en el menú y botones solo si hace falta; en un campo de texto, deshacer es de lo escrito, como en todas las apps |
| 22/12/2026 | Lo deshecho, a la vista: si no se ve, el documento va a ello y la marca lleva su contorno 1,5 s; la línea de estado lo dice | Punto 5. La guía de Apple pide enseñar el resultado de deshacer; si se ve, el documento no se mueve |
| 22/12/2026 | Solo con el visor propio, como ⌘S; mientras se guarda, no se deshace | El visor de Apple se quita en F5. Deshacer a medio guardar haría que `trasGuardar` diera por borrada una marca devuelta a su estado del fichero; guardar tarda un segundo |
| 22/12/2026 | Recortar con el visor propio, como el de Apple tal cual: 3 píxeles por punto fijos, sin las marcas, PNG y TIFF, hasta 40 Mpx, la zona marcada y la tarjeta mientras la imagen siga en el portapapeles (0.53) | Aprobado por el usuario a las 13:10 («Sí, procede»). Lo de otros: la instantánea de Acrobat sale borrosa con su resolución de siempre y hay quien la fija a 300 o 500 ppp; la selección de Vista Previa se pega con una resolución fija y no muy buena. 216 ppp fijos no ha dado quejas con el de Apple; subirla sería un número |
| 22/12/2026 | La tarjeta del recorte enseña una miniatura, no la imagen entera (0.53) | Lo que se ve en ella son 184 × 130 puntos como mucho; la imagen entera de un recorte grande pesaría hasta 160 MB en memoria (R1). Con el de Apple no se notaba la diferencia, así que no cambia nada a la vista |
| 22/12/2026 | Con Recortar, un clic sin arrastrar es un clic en lo que haya debajo y no sigue enlaces (0.53) | Como el de Apple (MesaMac: un recuadro de menos de 6 puntos es `clic(en:)`) y como Comentario y Texto desde la 0.51: con esa herramienta, se arrastra |
| 20/12/2026 | En la 0.49, comentar y borrar también las notas, los cuadros de texto y las marcas de otros programas que ya traía el PDF | Más de lo previsto en el plan (crear notas y cuadros, en la 0.51), avisado al usuario al empezar la 0.49 para que pudiera dejarlo para entonces. Es lo mismo que con el visor de Apple (lista de paridad, 19 y 41) y no cambia su dibujo |
| 22/12/2026 | La tarjeta del recorte, como la miniatura de ⇧⌘4: 5 s, sin irse mientras el puntero está encima; al soltar, el recuadro se va; sin mirar el portapapeles (0.54) | El usuario (16:11): «Quiero que el recuadro de selección de captura se vaya cuando acabamos con el recorte (como presionando command + 4 en Mac), que se conserve solo la miniatura inferior derecha… 5 segundos va bien»; a que con el puntero encima no se vaya, (16:41) «Bien». Así hace la miniatura de las capturas del Mac: flota unos segundos abajo a la derecha y no se va mientras el puntero está encima. Al salir, 1 s más, para que no parpadee; si el puntero solo pasa por encima, siguen los 5 s (decisión de Claude). Sin el portapapeles: la tarjeta ya no depende de lo que se copie después |
| 22/12/2026 | El PDF cambiado por otro programa se recarga solo, sin preguntar, en el mismo sitio y con las marcas sin guardar encima (0.54; I16) | El usuario (16:41): «lo más importante es que: 1. No salte cada dos por tres. 2. No se pierdan las cosas No guardadas en nuestra Mesa al presionar "Reload", es decir, que sea casi como un "Bind" de Git». Skim recarga el PDF que cambia otro programa (pregunta, salvo con su ajuste de recargar solo) y, antes de leerlo, mira que el final del fichero esté entero. Aquí, sin pregunta: haría saltar una ventana con cada guardado de Acrobat, y lo sin guardar no se pierde de ninguna forma |
| 22/12/2026 | Cuándo recargar: el fichero, 1 s sin cambiar (o su fecha ya lo dice), «%%EOF» en sus últimos 2048 bytes y que PDFium lo abra; si no, cada 2 s, hasta 8 veces, y después se deja hasta que cambie; se mira solo la pestaña a la vista, cada segundo y fuera del hilo principal; las de detrás, al volver a ellas (0.54) | Para que no salte a medio guardar de su programa (unos escriben de una vez, otros por partes o escribiendo otro fichero y cambiándole el nombre: por eso el número de fichero en la firma [Probable]) ni por lo que escribe la Mesa. El «%%EOF», en el último kilobyte, es lo que pide Acrobat; con el doble, por si quedan espacios detrás. Medido en la nube [Seguro]: trozos del PDF de prueba (30, 60 y 90 %) no los abre PDFium, pero un PDF largo cortado podría abrirse reconstruido: de ahí mirar el final. Cada segundo, porque el usuario vuelve de Acrobat y espera verlo ya; fuera del hilo principal, para que un disco lento no pare la Mesa. Las de detrás no gastan nada mientras tanto |
| 22/12/2026 | Al recargar gana la Mesa, marca a marca (`Recarga.fusionar`; `recargadas` en mesa.js) (0.54) | Como un «merge» de git que, si chocan, se queda con lo de la Mesa: lo que pidió el usuario. Lo cambiado también fuera se queda como en la Mesa; lo borrado fuera y cambiado en la Mesa vuelve (al guardar se pone otra vez); lo borrado en la Mesa sigue borrado; una nota con solo otro comentario queda en su sitio de ahora con el comentario de la Mesa (no choca). La excepción: el comentario puesto en la Mesa a una marca de otro programa (un trazo, un sello) que se borró fuera se pierde, porque la Mesa no sabe dibujarla; lo dice la línea de estado. Deshacer tras recargar parte del fichero de ahora (`d.fichero`): deshacer un cambio de la Mesa en una marca que también cambió fuera la deja como estaba antes del cambio de la Mesa (gana la Mesa también ahí) |
| 22/12/2026 | Rehacer, sin cambios (0.54) | El usuario vio que rehacer «parece tener más límites que deshacer»: es la regla del Mac (la de NSUndoManager): lo que se hace después de deshacer borra lo que se podía rehacer; en `mesa.log`, deshacer a las 14:02:20–22 y un resaltado nuevo a las 14:02:30. Explicado; el usuario (16:41): «A, vale, comprendo. Me parece bien, no incorpores nada» |
| 22/12/2026 | Fuera la pestaña Mensajes del panel lateral; la bandeja, en el panel del Agente del editor hasta decidir su sitio (0.54) | El usuario (16:11): «Los mensajes *en el documento* deberían salir, como todas las marcas, en la pestaña Marcas» (ya salían) y «los mensajes *en la Mesa*, es decir, la bandeja, debería verse en otro lugar, aún por definir»; (16:41) «Perfecto». La bandeja ya estaba en el panel del Agente del editor (0.10): ahí sigue, y los textos de la Mesa lo dicen |
| 22/12/2026 | F5 (0.55): fuera el visor de Apple, el lienzo de antes y todo lo de prueba; R3 a 60 s, no a 120 | El usuario (16:41): «Que ejecutes F5 … Pestañas vacías a los 60 segundos, no 120 s. Hazlo todo automático». La lista de lo de prueba, la de §1 («Encargos…», 9/12/2026: «así nos aseguraremos de que sea una APP en producción») |
| 22/12/2026 | `MesaMac` se queda, con lo que no es del visor: `avisar`, `elegir`, `alPortapapeles` y `ejecutarGuardado` (0.55) | Es el lado de la app del puente de la Mesa (§6) y lo nombran el contrato y los comentarios; llevar esas cuatro cosas a otro sitio no gana nada |
| 22/12/2026 | `LienzoLectura` se queda como base de `LienzoCapas`, sin pintar (0.55) | El lienzo de antes era su `draw`, y se fue; fundir las dos clases cambiaría más (los `override`) sin compilador en la nube (§11). Lo que MesaLectura le pone sigue en el mismo sitio |
| 22/12/2026 | Sin PDFium, la Mesa no abre PDF y lo dice (`sin-pdfium`, `Puente.sinPDFium`, y el `aviso` de `mesaReiniciar`) (0.55) | I8: la app se fabrica igual si PDFium falla, y ya no hay visor de reserva. Abrir a medias confundiría; el texto dice qué hacer (instalar otra vez) |
| 22/12/2026 | La página pide `{motor: "pdfium", lienzo: "capas"}`; si la app contesta `apple` o nada, ⌘S no guarda (0.55) | Las pantallas se leen del disco: la página de la 0.55 puede ir con la app de la 0.54 sin instalar. Con PDFium, esa usa así el visor propio; sin él, el de Apple escribiría en el original (I6) |
| 22/12/2026 | Lo que mandaba la racha (no preparar ni leer marcas mientras se desplaza) se queda, en `moviendose`, con la misma pausa de 600 ms (0.55) | La racha era una medida, pero `seguirPreparando` y `seguirMarcas` esperaban a que se cerrara: sin ella, la preparación y las marcas competirían con el desplazamiento |
| 22/12/2026 | Se quedan las líneas de lo que hace el usuario, también con lo que tardó; vaciar y el aviso de memoria, como líneas «lectura» sin medidas (0.55) | La lista de F5 nombra las de prueba (`medida`, `memoria`, `memoria desglose`, `nitidez`, `pdfium`); las demás son las que se leen para entender un fallo (RegistroMesa). Sin la de vaciar no se vería R3 |
| 22/12/2026 | Los ficheros que sobran, vacíos, con un comentario (0.55) | En el Mac no se puede borrar sin el permiso del usuario y el traslado no borra; se borran cuando se pueda (§3) |
| 22/12/2026 | `memoriaMB` y `desglose()`, solo en las pruebas (`Pruebas/MemoriaPrueba.swift`) (0.55) | Las pruebas de `MemoriaPagina` (fuera de malloc y de vuelta al sistema en el acto), que se queda, los necesitan; la app, ya no |
| 22/12/2026 | Se quedan Ajustes › Mesa (solo explica) y los scripts de análisis (`prueba_fija.py`, `medidas_registro.py`, `nitidez_capturas.py`, `memoria_pdfium.py`) (0.55) | ⌘, abre los ajustes en la pestaña de la sección a la vista y allí se veía qué hace el visor. Los scripts no son de la app y sirven para lo medido antes |
| 22/12/2026 | MuPDF en C con la biblioteca que trae PyMuPDF (1.26.10, de PyMuPDF 1.26.5 en `~/.tcee/mesa`), no fabricado desde sus fuentes; las bibliotecas estáticas, en la 0.58 (0.57) | Se aparta de lo pedido («la descarga una vez y la compila como bibliotecas estáticas») por tres razones: (1) es el mismo motor que el de `mesa_guardar.py`, y solo así los dos caminos dan el mismo PDF objeto a objeto; (2) no hay que descargar nada nuevo (pediría el visto bueno del usuario) y mupdf.com no se puede bajar desde la nube (403 del proxy), así que no se habría podido probar aquí; (3) la instalación tarda segundos. El iPad no puede cargar bibliotecas de fuera: allí sí, estáticas desde las fuentes de la misma versión (0.58) |
| 22/12/2026 | La C, en una herramienta aparte (`tcee-guardar`) con el contrato de `mesa_guardar.py`, y no dentro de la app (0.57) | La app la lanza como a Python; un fallo de MuPDF (que salta con `longjmp`) no tira la app; si no se fabrica, la app es la misma (como I8 con PDFium); la prueba al instalar compara dos programas con la misma entrada y la misma salida; y MuPDF (AGPL) queda, como PyMuPDF, fuera de la app (TERCEROS.md). El mapa de módulo (`CMuPDFGuardar`, en `app/mac/MuPDF`) queda para el iPad, que la enlazará dentro |
| 22/12/2026 | Lo que la C no copia exactamente lo guarda Python: «usar-python» antes de escribir nada (0.57) | Redibujar con `Annot.update()` las marcas de otros programas (la clase «otra») es lo más largo de PyMuPDF y con más casos; también los datos raros del encargo (números en un texto, booleanos, ids de respaldo con cifras de otras escrituras). Mejor menos C idéntica a Python que más C distinta |
| 22/12/2026 | «Igual» quiere decir: todos los objetos del PDF, con sus flujos comprimidos y sin comprimir, salvo las fechas de ahora (/M y /CreationDate) y el /ID; y, con PDFium, el dibujo de cada página tal cual y las marcas como las lee la Mesa (0.57) | Las fechas y el /ID cambian solos en cada guardado (el /ID, al azar, también en los flujos XRef); todo lo demás tiene que salir igual. La prueba lo nota: probado con un 0,46 en vez de 0,45 de opacidad y con «14» en vez de «14.0» en el /DA |
| 22/12/2026 | Los NS* de Foundation que también tiene iOS (NSLock, NSNumber, NSRange, NSAttributedString…) se quedan en el núcleo (0.57) | No son del Mac, y quitarlos tocaría código delicado (los candados del motor) sin compilador. `--nucleo` prohíbe AppKit, los NS* que no son de Foundation, lo que solo tiene macOS (`homeDirectoryForCurrentUser`, `Process()`) y los tipos que solo se declaran fuera del núcleo |
| 22/12/2026 | `GuardarTemas.swift` fuera del núcleo (0.57) | Es del Editor (E1), no del visor, y usa lo que solo tiene macOS (`homeDirectoryForCurrentUser`, `renamex_np`); se mira cuando el Editor vaya al iPad |
| 23/12/2026 | La app del iPad, con `swiftc` para el simulador y sin proyecto de Xcode, como la del Mac (0.58) | Es lo que ya funciona en el Mac (`instalar_app.sh`) y lo que hacen otros sin Xcode: `swiftc -sdk $(xcrun --sdk iphonesimulator --show-sdk-path) -target …-simulator`, un paquete .app plano con su Info.plist, `simctl install` y `simctl launch`. Un proyecto de Xcode habría que mantenerlo a mano y no se puede abrir en la nube. Para el iPad de verdad (0.61) hay que firmar con la cuenta del usuario: se decide entonces si basta `codesign` o hace falta `xcodebuild` |
| 23/12/2026 | Con escenas (UIScene), declaradas en Info.plist y también en la app (0.58) | TN3187 de Apple: «In the next major release following iOS 26, UIScene lifecycle will be required when building with the latest SDK; otherwise, your app won't launch». El usuario tiene Xcode 27.3. La escena lleva `@objc(EscenaTCEE)`: su nombre no depende del módulo |
| 23/12/2026 | El zoom, el de UIScrollView: la vista que se amplía es el lienzo, a zoom 1, con una vista por página dentro, y se centra moviendo su centro, como el ejemplo PhotoScroller de Apple (0.58) | Así el pellizco, el rebote, el trackpad y el doble toque son los de iPadOS (en el simulador, ⌥ y arrastrar). Nitidez (I12): con la vista quieta, lo desplazado va al píxel (`encajar`), el lienzo centrado también y cada página empieza en un píxel entero (`Encaje.sitio`, con zoom × pantalla): la imagen buena cae píxel a píxel. Mientras se pellizca, se estiran y se piden al zoom del momento cada 0,15 s, como en el Mac |
| 23/12/2026 | En el iPad, la capa enseña la imagen (CGImage), no su IOSurface (0.58) | Que una capa de iOS acepte una IOSurface como contenido no está documentado [Probable: funciona; lo usa WebKit]; con la imagen es seguro. Los atascos que quitó la IOSurface en el Mac (0.43.2) se miran en el iPad de verdad (0.61–0.62) |
| 23/12/2026 | Las reglas puras de MesaLectura que hacen falta (`ordenDibujos`, `siguienteParaPedir`, `mejorQueCabe`, `sobranAlLlegar`, `escalaPequena`, `posicionReabierta` y sus números), copiadas en `app/ipad/PedidosTactil.swift`; `sintaxis_swift.py --ipad` comprueba que siguen iguales (0.58) | Moverlas al núcleo tocaría `MesaLectura.swift` y obligaría a reinstalar la app del Mac sin compilador para probarlo; la 0.58 deja el Mac como está. Al núcleo, cuando se toque el Mac (§13, «Pendiente») |
| 23/12/2026 | PDFium del simulador: `pdfium-ios-simulator-arm64.tgz` de la versión del Mac (chromium/8193), con su tamaño y su sha256 de la API de GitHub; la suma de la biblioteca de dentro se apunta la primera vez (0.58) | La regla de `pdfium.conf`: nada se descarga en la nube ni sin el visto bueno. La API da el «digest» de cada paquete sin bajarlo, y con el del Mac da justo lo que se sacó al descargarlo el 9/12/2026 [Seguro]. Por dentro, un marco (`lib/pdfium.framework`, según el README de bblanchon) [Probable: sin abrirlo]; el guion admite también `lib/libpdfium.dylib` y enlaza la biblioteca por su ruta, con su nombre en `@rpath` |
| 23/12/2026 | El modo de Swift 5 (`-swift-version 5`) en el iPad (0.58) | El de la app del Mac (el de swiftc si no se dice otro). En el 6, el núcleo no compilaría tal cual (estáticas que cambian, como `Superficies`) |
| 23/12/2026 | El registro de la app, en el simulador, en `~/.tcee/ipad.log` del Mac (por `SIMULATOR_HOST_HOME`); si allí no se puede, en la app (0.58) | Así Claude lo lee por el puente, como `mesa.log` [Probable: las apps del simulador son programas del Mac y escriben fuera de su carpeta; sin probar]. Solo cuentas y tiempos, nunca el nombre ni el texto de un PDF |
| 23/12/2026 | Los PDF de prueba: cuatro de los compilados de los temas (el más pequeño, el más grande y dos de en medio, por tamaño), solo al simulador (0.58) | Son del usuario y nunca van a git; el corpus privado (`~/.tcee/corpus`) no se usa. Siempre los mismos, para comparar una prueba con otra; los que ya están iguales no se copian otra vez |
| 23/12/2026 | MuPDF desde sus fuentes para el iPad, a la 0.60 (0.58) | En el Plan, guardar las marcas en el iPad es la 0.60; la 0.58 no lo necesita y bajar sus fuentes pediría otro visto bueno. §10b lo ponía en la 0.58 |
| 23/12/2026 | La lista del núcleo, en `app/ipad/nucleo.txt` (0.58) | La necesitan el guion (qué compila) y `sintaxis_swift.py` (`--nucleo`, `--ipad`): una sola lista para los dos |
| 23/12/2026 | Seleccionar, copiar, enlaces y buscar en el iPad sin tocar el núcleo ni el Mac (0.59) | Las reglas ya están en el núcleo (Seleccion, Clics, Copiar, Repetidos, Notas, Busqueda, Enlaces, AlBorde) y se usan tal cual; lo que falta es lo que hace MesaLectura con ellas (estado y gestos), que es de AppKit. Sus funciones puras que hacen falta (`textoDeSeleccion`, `sinLetras`, `primerHallado`, `pasoHallado` y siete números) se copian en `app/ipad/TextoTactil.swift`, y `sintaxis_swift.py --ipad` comprueba que siguen iguales, como las de la 0.58: moverlas al núcleo obligaría a reinstalar el Mac sin compilador en la nube. El Mac no cambia (solo `VERSION`) |
| 23/12/2026 | Los gestos, los de iPadOS (0.59): mantener pulsado, la palabra (y, sin soltar, por palabras); el doble toque, la palabra; el triple, el párrafo; las asas, por letras; un toque fuera, quita lo seleccionado | El encargo del 23/12 («como en iPadOS»). El doble toque era el zoom de la 0.58: sobre el texto pasa a elegir la palabra y fuera del texto (margen, gris, página sin texto: la letra «más cercana» o ninguna) sigue siendo el zoom, decidido cuando llegan las letras de la página. Con algo seleccionado, un toque solo lo quita (no sigue un enlace), como en iPadOS; en lo seleccionado, saca o quita el menú. Mantener pulsado en un signo o un blanco parte de esa letra (en el Mac, el doble clic ahí no hace nada) [Suposición: más natural con el dedo] |
| 23/12/2026 | Copiar y buscar con las órdenes de edición del sistema: `copy`, `find`, `findNext` y `findPrevious` de `UIResponderStandardEditActions` en PantallaPrincipal, con `canPerformAction` (0.59) | Son las del menú de iPadOS (Edición › Copiar y Buscar, con ⌘C, ⌘F, ⌘G y ⇧⌘G): un `UIKeyCommand` con el mismo atajo choca con ellas («Ensure all keyboard shortcuts are unique», foro de Apple 793039). Se escriben con `override`, como `copy(_:)` en el código de otros [Probable para `find`: el mismo protocolo; sin compilar]. ⌘[ y ⌘] (Safari) y ⌃⌘← y ⌃⌘→ (la Mesa del Mac), con `UIKeyCommand` |
| 23/12/2026 | El menú de edición, propio: solo «Copiar» (`UIEditMenuInteraction`, `editMenuInteraction(_:menuFor:suggestedActions:)`, sin las acciones que propone el sistema) (0.59) | Así sale siempre en español y solo con lo que la app hace; sus métodos, como en el ejemplo de Apple de la WWDC22 (sesión 10071) |
| 23/12/2026 | Enlaces en el iPad: un toque en los internos salta (con «Volver a la página N»); las webs, solo `http` y `https`, tras preguntar (Cancelar o Abrir en Safari); los de fichero, un aviso; mantener pulsado un interno, su vista previa, que un toque lleva al destino (0.59) | El encargo: «preguntar antes de abrirla en Safari (no abrir nada solo)». En el Mac, ⌘+clic; en el iPad no hay ⌘ en el dedo. Un `file:` del PDF lleva al ordenador donde se hizo: en el iPad no existe. La vista previa, como la de los enlaces de iPadOS: se queda al soltar, hasta otro toque |
| 23/12/2026 | La barra de búsqueda debajo de la de pestañas, empujando la lectura (no encima de ella); busca sola a los 0,35 s de dejar de escribir; Intro, el siguiente (0.59) | Encima taparía el principio de la página. En el registro, solo cuántas letras tiene lo buscado (en el Mac, sus 40 primeras): el encargo, «nunca el texto copiado ni lo buscado» |
| 23/12/2026 | MuPDF del iPad, desde sus fuentes (la 1.26.10, la del Mac), en bibliotecas estáticas que fabrica la tarea del iPad y que antes se prueban en el Mac contra Python (0.60) | iOS no carga bibliotecas de fuera de la app y la de PyMuPDF es solo de macOS; la misma versión, para que `guardar.c` haga lo mismo que en el Mac. La descarga, con el visto bueno del usuario («Sí, descárgalo»); el tamaño y la suma, de la ficha de FreeBSD (graphics/mupdf, commit 30be6f7c de freebsd-ports, 28/9/2025), comprobados al bajarlo. Solo la biblioteca (sin X11, GLUT, libcrypto, OCR ni códigos de barras) y con todas sus letras, como PyMuPDF [Probable: más grande; para el iPad de verdad (0.61), quizá sin las CJK] |
| 23/12/2026 | La 0.60, en dos: en ella, ver las marcas del PDF, resaltar, subrayar y tachar desde el menú de lo seleccionado, elegir una marca para su color, su comentario o borrarla, y guardar; en la 0.60.1, la paleta (la herramienta primero), las notas, los cuadros de texto y deshacer (0.60) | El usuario: «Sí, en dos». Una cosa por versión |
| 23/12/2026 | Marcar desde el menú de edición de lo seleccionado, y un toque en una marca para su menú; los enlaces, antes que las marcas, como en el Mac (0.60) | Como Acrobat en el iPad (mantener pulsado el texto y elegir Resaltar en el menú) y PDF Expert (el menú al mantener pulsado; quitar una marca, desde el suyo). La herramienta primero (la paleta), en la 0.60.1. El dedo yerra más que el ratón: 4 puntos de holgura (en el Mac, 2) |
| 23/12/2026 | Guardar solo, al dejar el documento (otra pestaña, la lista, cerrarlo) y al pasar la app al fondo, y con ⌘S (0.60) | El usuario: «Solo, al salir del documento o de la app»; Acrobat Reader guarda solo al cerrar un documento. Al fondo, con `beginBackgroundTask` (iPadOS da unos segundos para acabar). Al cerrar, si no se puede, se pregunta: perder las marcas sin el sí del usuario, nunca |
| 23/12/2026 | En el simulador se guarda en el mismo PDF (I15 es del Mac) (0.60) | Los de los Documentos del simulador son copias que pone la tarea; los originales de iCloud, en la 0.61. Para no perder lo guardado, la tarea ya no pisa una copia que la app ha cambiado: apunta la suma de cada copia que pone (`Library/tcee-copias.tsv`); las puestas antes de la 0.60, sin suma, se pueden poner al día porque entonces la app no guardaba |
| 24/12/2026 | La herramienta primero, como en el Mac: con el Resaltador o el Comentario, un dedo marca lo que recorre y dos desplazan; con Seleccionar y el Texto, un dedo desplaza (0.60.1) | Como PDF Expert, GoodNotes y Acrobat en el iPad con una herramienta de marcar; y como el Mac, donde arrastrar con el Resaltador marca al soltar (alSeleccionar de mesa.js). Por letras, como el arrastre del ratón; mantener pulsado, igual. El Resaltador pulsado otra vez abre su menú (colores en fila y modos), como en el Mac y como las herramientas de Notas en el iPad |
| 24/12/2026 | Deshacer y rehacer con UndoManager, uno por pestaña, que iPadOS encuentra por la cadena de respuesta (PantallaPrincipal.undoManager) (0.60.1) | Así ⌘Z, ⇧⌘Z, el menú Edición (con el nombre del paso) y los gestos de tres dedos salen solos, sin atajos propios que choquen con los del sistema (foro de Apple 699212: «the system internally looks at UndoManager»). Cada paso guarda la marca antes y después, como d.historial de mesa.js; al deshacerlo, UndoManager pone el contrario para rehacer. Escribiendo en un cuadro o en una ventanita, otro historial, aparte: ⌘Z deshace lo escrito, como en el Mac. Guardando, ninguno (como el Mac) |
| 24/12/2026 | El Mac guarda en el mismo PDF, por una copia de trabajo que lo sustituye de una vez (0.60.2; I15) | El usuario: «que se guarde directamente sobre el original ahora». Como Acrobat y como el iPad desde la 0.60 (`GuardadoTactil`): escribir directamente en el fichero dejaría un PDF roto si algo falla a medias; la copia en la carpeta de sustituir del mismo disco, `replaceItemAt` (conserva fechas, permisos y etiquetas) y, antes, que parezca entero y que nadie lo haya cambiado mientras. Las copias de prueba que quedaban, a la Papelera (se pueden devolver), no borradas |
| 24/12/2026 | La 0.61 original, en dos: la 0.61, el iPad de verdad y el lápiz; la 0.61.1, los PDF de iCloud (0.61) | El usuario: «Parte en dos la tanda original 0.61 … primero la 0.60.1, probar -> Después la 0.61, probar -> Después la 0.61.1, probar». Una cosa por versión |
| 24/12/2026 | El iPad, con la cuenta gratuita de Apple: la firma con el equipo personal de Xcode y un proyecto mínimo para el perfil (0.61) | El usuario: «Continuamos gratuita por ahora. Después implementaremos iCloud en la propia App». La app de swiftc no tiene proyecto: `xcodebuild` fabrica uno mínimo con `-allowProvisioningUpdates` y `-allowProvisioningDeviceRegistration` para que Xcode haga el certificado y el perfil, y con ellos se firma la de swiftc (como fastlane). Deja de abrir a los 7 días: se lanza la tarea otra vez |
| 24/12/2026 | Sin PDFium, la tarea del iPad no instala; PDFium del iPad, solo con «s» en la terminal (0.61) | Una app que no abre ningún PDF no sirve para probar nada. La descarga, como todas: con el visto bueno del usuario, en la propia tarea, diciendo qué es, de dónde viene y cuánto ocupa |
| 24/12/2026 | El lápiz: PencilKit solo recoge los trazos; lo escrito son marcas de la Mesa («trazo», anotaciones Ink), pintadas por la Mesa hasta que PDFium las lee del fichero (0.61) | Así hay un solo historial (el de la pestaña), un solo camino para guardar (MuPDF) y lo escrito se ve igual en el Mac, en Acrobat y en Vista Previa (Ink es la anotación de lo escrito a mano de todos ellos). Un `PKCanvasView` dentro del lienzo, que el zoom escala con las páginas, y con tinta `monoline` (grosor fijo, como queda guardada) |
| 24/12/2026 | Con el Lápiz, los gestos de la lectura no ven el Pencil (`allowedTouchTypes`) y los dedos siguen desplazando y eligiendo (0.61) | Como las apps de dibujo de Apple (Notas, y su ejemplo de PencilKit, que distingue el Pencil del dedo con `allowedTouchTypes`) y GoodNotes: escribir no pide cambiar de modo para moverse |
| 24/12/2026 | Apretar el Pencil Pro y su doble toque hacen lo que diga Ajustes › Apple Pencil (0.61) | Lo pide Apple (`preferredSqueezeAction`, `preferredTapAction`): la paleta junto a la punta (`hoverPose`) o cambiar entre el Lápiz y la herramienta de antes; la goma, que la Mesa no tiene, como cambiar. La sombra de la punta, solo si en Ajustes está la previsualización (`prefersHoverToolPreview`) |
| 24/12/2026 | Los PDF de iCloud, de una carpeta que elige el usuario con el selector de Archivos (0.61.1) | Con la cuenta gratuita no hay contenedor de iCloud para la app (el usuario: «Después implementaremos iCloud en la propia App»), pero cualquier app puede abrir lo que el usuario elige en Archivos: el marcador de la carpeta y su permiso (`startAccessingSecurityScopedResource`), y todo lo de dentro coordinado, como pide Apple («Providing access to directories») |
| 24/12/2026 | En el iPad, las marcas de un PDF de iCloud van a una copia «(copia iPad)» junto al original, que no se toca (0.61.1) | El usuario: «se hacen copias de prueba, como en el MAC». La pestaña lee una copia en la caché de la app (iCloud puede cambiar el fichero mientras PDFium lo lee) y lo guardado va a iCloud de una vez (escrito al lado y sustituido). Otro nombre que el de la Mesa: el guion del Mac que lleva a la Papelera «(copia Mesa)» no las toca |
| 24/12/2026 | El cuadro de texto se escribe encima de la página, como en el Mac, y no en una ventanita (0.60.1) | Es lo que hace la Mesa del Mac (el editor de mesa.js) y Acrobat en el iPad; se ve dónde queda y con qué letra. Lo mide `CajaTexto.caja`, lo mismo que al acabar, y lo lleva la página al desplazarse y al hacer zoom; si el teclado de la pantalla lo tapa, la página sube |
| 23/12/2026 | Guardar en una copia en la carpeta de sustituir del mismo disco, que sustituye al fichero con `replaceItemAt` si sale bien y parece entera (0.60) | En el Mac, `guardar.c` escribe al final de la copia «(copia Mesa)»; en el iPad es el fichero que se lee: un fallo a medias (iPadOS que cierra la app al fondo) nunca puede dejarlo roto |
| 23/12/2026 | Sin Python en el iPad: lo que la C pasaría a Python («usar-python») no se guarda, y el iPad no ofrece esos cambios (el comentario de una marca de otro tipo, los cuadros de texto) (0.60) | `guardar.c` solo hace lo que copia de PyMuPDF (§10b); lo demás, en el Mac. Si pasa, se dice y las marcas siguen sin guardar en su pestaña |
| 23/12/2026 | `guardar_dos_caminos.py --sin-dibujo` para aprobar el MuPDF del iPad (0.60) | En la tarea del iPad no está el programa de las pruebas del visor (lo fabrica y lo tira `instalar_app.sh`) y en el Mac no hay pypdfium2: si todos los objetos y sus flujos salen iguales que con Python, el dibujo también. El dibujo de la herramienta del Mac ya se compara con PDFium al instalar la app |

## 3. Mapa de ficheros

| Ruta | Qué | Desde |
| --- | --- | --- |
| `app/mac/Visor/Coordenadas.swift` | `GeometriaPagina`: espacio PDF ↔ página vista ↔ dispositivo (§5) | 0.14 |
| `app/mac/Pruebas/Pruebas.swift` | Ejecutable de pruebas (`@main PruebasVisor`, `ResultadoPruebas`); contrato de salida en §8; de la 0.30 a la 0.54, con `--apartada <pdf> <ajuste>`, solo la medida de la memoria apartada (fuera en la 0.55, F5) | 0.14 |
| `app/mac/Pruebas/MedidaApartada.swift` | **Vacío desde la 0.55 (F5)**: solo un comentario; se borra en cuanto se pueda (abajo, «Ficheros vacíos que hay que borrar»). Hasta la 0.54, `medirApartada`: 80 páginas dibujadas y soltadas, el documento cerrado y la huella a los 3 s, en una línea (§9, «Memoria apartada: medida en el Mac»), de prueba | 0.30 |
| `app/mac/Pruebas/PruebasCoordenadas.swift` | Pruebas de `GeometriaPagina` contra PDFium y de ida y vuelta | 0.14 |
| `app/mac/Pruebas/CasosCoordenadas.swift` | Casos generados: no editar a mano | 0.14 |
| `app/mac/Visor/Medidas.swift` | `Medidas` (reloj, memoria, percentiles; desde la 0.20, `Desglose` y `desglose()`; desde la 0.24, `desglose(paginas:)`, `Desglose.paginas` y `enUso`), desde la 0.25 `VigiaAtascos` (atascos del hilo principal en una racha), `SesionDesplazamiento`, `MedidaSeleccion`, `AcumuladorDibujos` (§9); desde la 0.31, `lineaMalloc` (si la app arrancó con `MallocSpaceEfficient=1`); desde la 0.33, `VigiaVueltas` (vueltas largas del hilo principal con observadores del bucle: atender, antes de Core Animation, Core Animation y después; lo nuestro, lo pintado y lo estirado; su línea y su resumen); desde la 0.34, `Vuelta.suavizadoBajo`; desde la 0.35, `Vuelta.pixelesUsados`; desde la 0.36, `VigiaVueltas.desinstalar`; desde la 0.38, las vueltas de más de un fotograma (`fotograma`, `lentas`, `partesLentas`, `resumenLentas`). **Desde la 0.55 (F5), solo `ahora()` y `ms()`**: lo demás era de prueba y se quitó (`percentil`, `resumen`, `lineaMalloc`, `SesionDesplazamiento`, `VigiaAtascos`, `VigiaVueltas`, `MedidaSeleccion`, `AcumuladorDibujos`); `memoriaMB`, `Desglose` y `desglose()`, sin `paginas`, pasaron a `Pruebas/MemoriaPrueba.swift` | 0.15 |
| `app/mac/Pruebas/MemoriaPrueba.swift` | `extension Medidas` solo para las pruebas: `memoriaMB` (phys_footprint), `Desglose` (huella, anónima, malloc en uso y reservada; `mallocRetenida`, `anonimaFueraDeMalloc`, `resto`) y `desglose()`. Las usan `probarImagenSinCopia` (la memoria de `MemoriaPagina` fuera de malloc y de vuelta al sistema) y `probarMedidas`. No entra en la app | 0.55 |
| `app/mac/Pruebas/PruebasMedidas.swift` | Pruebas de `Medidas.swift` (el reloj) y de la memoria de `MemoriaPrueba.swift`; hasta la 0.54, también percentiles, resúmenes, rachas, atascos, la selección y el acumulador desde 2000 hilos (19 comprobaciones, fuera con ellos en la 0.55) | 0.15 |
| `app/mac/Visor/Motor.swift` | `MotorPDFium` (cola serie, `en`, `esperando`, `abrir`, `dibujar`, `tinta`, `imagen`, desde la 0.21 `imagen(sinCopia:)`, `medidasMapa`), desde la 0.24 `MemoriaPagina` (la memoria de las imágenes de página, con `mmap`/`munmap`), desde la 0.27 `imagen(pagina:escala:trozo:)`, `DocumentoPDFium` (desde la 0.17: `tamano`, `geometria`, `texto`, `letras`/`letra`, `dibujar`, `cerrar`; desde la 0.18: `enlaces`, `indice`, `tieneTexto`, `buscar`, `buscarEnTodo`), `TextoPagina`, `LetraPDF`, `EnlacePDF`, `AccionEnlace`, `DestinoPDF`, `EntradaIndice`, `PaginaDibujada`, `FalloMotor`. Compila con y sin el módulo `CPDFium`; la 0.32 añadió `Grises` (letras más negras) y `grises:` en `imagen`, y la 0.33 los quitó; desde la 0.43, `filaAlineada` (filas alineadas como pide la memoria de la tarjeta gráfica) y `espacioColor` (sRGB) en las imágenes de página y de los trozos; desde la 0.43.2, `SuperficiePagina`, `DuenoSuperficie`, `Superficies`, `MapaMotor` y `MotorPDFium.imagen(superficie:)`: las buenas y los trozos, en IOSurface para el lienzo por capas (`enSuperficie`); desde la 0.45, `artefactos(pagina:)` y `textoYArtefactos(pagina:)` (la marca «Artifact», `artefactosDe`, `esArtefacto`); desde la 0.47, `paginaDe` lee también el sitio de los /FitH, /FitBH, /FitV, /FitBV y /FitR (`FPDFDest_GetView`) y `recorte(pagina:escala:zona:)` para la vista previa; desde la 0.53, `recorte(…, marcas:, maximo:)`: sin FPDF_ANNOT ni las marcas de la Mesa, y con un máximo de píxeles en total (Recortar); desde la 0.55, sin `ImagenesVivas` (la cuenta de imágenes vivas, de prueba) ni `Alivio.disponible`; desde la 0.61, en `homogeneizar`, un Ink del fichero con un «trazo» en el diario, escondido (lo pinta el iPad encima) | 0.16 |
| `app/mac/Visor/Busqueda.swift` | `Busqueda` (plegar, plegado, consulta, buscar, cajas, mismoRenglon) y `Hallazgo`; desde la 0.29, `buscar(_:en:plegado:)` y `cuenta` (para el texto guardado, R7); sin PDFium | 0.18 |
| `app/mac/Visor/Seleccion.swift` | La selección (§7): `LetraDePagina`, `SeleccionTexto` (ancla, foco, `tramo`; desde la 0.41, `franja`), `Seleccion` (`letraEn`, copia de `GetIndexAtPos`; `letraCercana`; `letra`, la regla v0; `renglones`, `cajas`, lo que se pinta; `texto`, como `FPDFText_GetText`; `paginaCercana`, `dentro`; desde la 0.41, la regla de columnas: `TrozoPagina`, `FranjaColumnas`, `SeleccionDePagina`, `trozos`, `trozoDe`, `franja`, `toca`, `pagina`, `seleccionadas`, `texto(_:indices:)`; `cajas`, sin la regla, para las pruebas) y `LetrasRecientes` (R6; desde la 0.41, con los trozos); sin AppKit ni PDFium; desde la 0.45, `pagina(…, quitar:)` | 0.40 |
| `app/mac/Pruebas/PruebasSeleccion.swift` | Pruebas de `Seleccion.swift` (con letras hechas a mano y las de `CasosMotor.swift`; desde la 0.41, `probarColumnasSeleccion`, una tabla de 3 × 3) y, con PDFium, una rejilla de puntos del PDF de prueba frente al motor | 0.40 |
| `scripts/visor/seleccion_regla.py` | La misma regla en Python (`letra_en`, `letra_cercana`, `letra`, `renglones`, `cajas`; desde la 0.41, `trozos_pagina`, `trozo_de`, `franja`, `franja_de`, `seleccion_pagina`, `seleccionadas`), sin PDFium: la usa `seleccion.py`; si cambia una regla en Swift, aquí también; desde la 0.44, la copia de Copiar.swift (`copiar`, `renglones_copia`, `texto_renglon`, `salto`, `empieza_lista`, `mayuscula_o_cifra`); desde la 0.45, la de Repetidos.swift (`mascara`, `es_rotulo`, `franjas`, `repetidos`, `tramos`, `de_la_pagina`, `quitar`) y `salto_entre_paginas`; desde la 0.45.1, `clave`, `parecido`, `del_rotulo` e `iguales`; desde la 0.45.2, la de Notas.swift (`empieza_llamada`, `separar_llamada`, `alto_texto`, `notas_pagina`, `copiar_con_notas`) y `copiar(…, notas=True)`; desde la 0.46, la de Clics.swift (`palabra`, `parrafo`, `extremos`) | 0.40 |
| `app/mac/Pruebas/PruebasBusqueda.swift` | Pruebas de `Busqueda` y de `EnlacePDF.seSigue` con letras hechas a mano | 0.18 |
| `scripts/visor/busqueda.py` | La misma búsqueda en Python, para los casos de las pruebas; si cambia una regla en Swift, aquí también | 0.18 |
| `app/mac/Pruebas/PruebasPDFium.swift` | Pruebas del motor: sin PDFium (tinta, imagen, medidas) y con él (el PDF de prueba, errores, 16 dibujos a la vez) | 0.16 |
| `app/mac/Pruebas/CasosPDFium.swift` | PDF de prueba en base64 y lo que debe dar: generado, no editar a mano | 0.16 |
| `scripts/visor/casos_pdfium.py` | Genera esos casos haciendo con pypdfium2 lo mismo que `Motor.swift`; se para si el PDFium de la nube no es el de `pdfium.conf` | 0.16 |
| `app/mac/Pruebas/PruebasMotor.swift` | Pruebas de `DocumentoPDFium` con el PDF de `CasosMotor.swift`: tamaños, geometría, cada letra, puntos, páginas que no existen, 16 hilos, cerrar y soltar | 0.17 |
| `app/mac/Pruebas/CasosMotor.swift` | PDF de tres páginas con su propia fuente (Tipo 3) y lo que debe dar: generado, no editar a mano | 0.17 |
| `scripts/visor/casos_motor.py` | Genera esos casos (el PDF se escribe ahí); `puntos_de_prueba` y `leer_pagina` los usa también `casos_corpus.py`; desde la 0.47, `pagina_de` como `paginaDe` y cinco enlaces más en el PDF de prueba (/FitR en raya, /FitR de la página entera, /FitH, /FitV y /FitH null) | 0.17 |
| `app/mac/Pruebas/PruebasCorpus.swift` | Compara el motor con `motor.json` en los PDF del corpus del Mac; solo informa, no cambia el código de salida. Desde la 0.40, los puntos también con `Seleccion.letraEn` y `probarSeleccionCorpus` (los casos de `seleccion.json` con la regla de la app; desde la 0.41, con la de columnas); desde la 0.44, en `probarSeleccionCorpus`, lo que se copia en los casos con «copia»; desde la 0.45, sin cabeceras ni pies en los casos entre páginas (`textoYArtefactos`, Repetidos); desde la 0.45.2, la copia con las notas al final; desde la 0.46, los casos con «clics» | 0.17 |
| `scripts/visor/casos_corpus.py` | Genera `motor.json` con una copia del corpus (`PY -I … CARPETA --salida RUTA`); desde la 0.18, con índice, enlaces y búsquedas | 0.17 |
| `scripts/visor/pdfium_nube.sh` | Entorno de la nube con pypdfium2 y el `libpdfium.so` de la versión de la app | 0.16 |
| `app/mac/pdfium.conf` | Versión, URL, tamaños y sumas de los paquetes y bibliotecas de PDFium (Mac y Linux) | 0.16 |
| `scripts/visor/medidas_registro.py` | Resume las líneas «medida …» de `mesa.log` (con `--desde` y `--hasta`). Desde la 0.55 la app no escribe líneas «medida …»: solo sirve para registros de antes | 0.15 |
| `app/mac/Visor/Cupo.swift` | `ClaveImagen` y `CupoImagenes<Valor>` (R1): cupo en bytes, protegidas y LRU; desde la 0.26, `ColaDibujos` (lo que falta pedir al motor, en orden); desde la 0.30, `siguiente(sobra:vale:)` (la primera que vale, guardando lo saltado); sin AppKit ni PDFium; desde la 0.33, `suma` (cuántas y cuánto cuestan las que cumplen algo); `ajustar(a:salvo:)`, de la 0.35, se quitó en la 0.36; `suma`, de la 0.33, solo la usaba la medida de lo retenido y se quitó en la 0.55 | 0.19 |
| `app/mac/Visor/Miniaturas.swift` | `DisposicionMiniaturas` (pura: dónde va cada miniatura en el panel, celdas, zonas y clics), `LienzoMiniaturas` (las pinta, la actual marcada) y `VistaMiniaturas` (desplazamiento, seguir la actual, renovar el lienzo, PDF soltados) | 0.28 |
| `app/mac/Visor/Trozos.swift` | `Trozos`: la cuadrícula de trozos de una página a la escala de la pantalla (1024 px, desde arriba a la izquierda), su rectángulo y los que tocan una zona; sin AppKit ni PDFium | 0.27 |
| `app/mac/Visor/Vaciado.swift` | R3: `VaciadoPestanas` (cuándo toca vaciar cada pestaña; reloj de fuera) y `FotoPestana` (la foto de una página, reducida a su parte de 1 MiB); sin AppKit ni PDFium; desde la 0.43.2, la foto se lee con la IOSurface de la imagen bloqueada para leer; desde la 0.55, `esperaProduccion` = 60 s (el usuario, 22/12/2026) y sin `esperaPrueba` (5 s) | 0.22 |
| `app/mac/Visor/Disposicion.swift` | `DisposicionPaginas`: la columna de páginas en puntos (márgenes, huecos), páginas de una zona, la actual, posición ↔ altura. Desde la 0.19.1, `Encaje` (I12): al píxel entero, sin salirse del documento, desvío y sitio de una página | 0.19 |
| `app/mac/Visor/Lectura.swift` | `ClipCentrado` (centra y, desde la 0.19.1, encaja lo desplazado), `LienzoLectura` (pinta cada página con la imagen que le dan; desde la 0.19.1, píxel a píxel y `MedidaNitidez`) y `VistaLectura` (NSScrollView con aumento, ir a una altura, soltar ficheros, cambio de pantalla); desde la 0.22.2, `VistaLectura.renovarLienzo()` (un lienzo nuevo, sin nada dibujado, para soltar lo que AppKit retiene del viejo); desde la 0.25, `LienzoLectura.alPintar` (lo que tarda cada pintado); desde la 0.26, `alPintarEnBlanco`; desde la 0.27, `trozosDe` (los trozos, encima de la página, píxel a píxel); desde la 0.29, `hallazgosDe` (lo hallado, encima, multiplicando); desde la 0.33, `MedidaNitidez` lleva también el tamaño de la imagen pintada; desde la 0.34, `LienzoLectura.suavizado` (ninguno, bajo al encoger, alto al agrandar) y `MedidaNitidez.encogida`; desde la 0.35, `LienzoLectura.recorte` (el trozo de la imagen que cae en lo que se pinta) y `MedidaNitidez.usados`; desde la 0.37, `LienzoLectura` deja de ser `final` (LienzoCapas es su subclase), `VistaLectura.porCapas` (qué lienzo crea `renovarLienzo`) y `movido` avisa al lienzo por capas; desde la 0.40, el ratón (`GestoRaton`, `alRaton`, `mouseDown/Dragged/Up`), lo seleccionado (`seleccionDe`, pintado multiplicando con `colorSeleccion`) y `seleccionCambiada`; desde la 0.42, `VistaLectura.desplazarPor` (al llegar al borde arrastrando). **Desde la 0.55 (F5)**, `LienzoLectura` no pinta (fuera su `draw`, `suavizado`, `recorte`, `colorSeleccion`, `colorContorno`): es la base de `LienzoCapas`, con lo que MesaLectura le pone y el ratón; fuera `MedidaNitidez`, `alMedir`, `alPintar`, `alPintarEnBlanco`, `ClipCentrado.desvioAntes` y `VistaLectura.porCapas` (el lienzo es siempre un `LienzoCapas`); el encaje se queda | 0.19 |
| `app/mac/Visor/LibrosEnDisco.swift` | Libros en disco (0.32): `LibroEnDisco` (lo que hay de un libro: pequeñas y texto) y `LibrosEnDisco` (huella SHA-256, carpetas, uso y recorte a 3, JPEG de las pequeñas, texto plegado en JSON, colas de leer y escribir); sin AppKit ni PDFium; desde la 0.33, una sola forma de dibujar (`variante(lado:)`) y `borrarOtrasVariantes` (la carpeta vieja de las negras) | 0.32 |
| `app/mac/Visor/MesaLectura.swift` | `MesaLectura` (órdenes de lectura del puente con PDFium, pedir imágenes, R2 tras cada una, R5, R8, desde la 0.19.1 la línea `nitidez`, desde la 0.19.3 las peticiones durante el pellizco y desde la 0.22 R3: `aLaVista`, foto, vaciar, reabrir y la generación de cada pestaña) y `ConjuntoSeguro`; desde la 0.23, R4: `escucharAvisos` y `avisoMemoria`; desde la 0.25, las rachas del propio (`anotarRacha`, `cerrarRacha`, `lineaRacha`); desde la 0.26, la versión pequeña primero (`ladoPequeno`, `escalaPequena`, `clavePequena`, `ordenDibujos`, `despachar`, `pequenasPedidas`); desde la 0.27, los trozos (`escalaPantalla`, `trozosVisibles`, `trozosPara`) y las pequeñas por delante (`pantallasLejos`, `direccion`); desde la 0.28, las miniaturas (`colocarMiniaturas`, `claveMiniatura`, `elegirMiniatura`; fuera `pequenasPedidas`); desde la 0.29, la búsqueda (`buscar(_:listo:)`, `seguirBuscando`, `acabarBusqueda`, `siguienteHallado`, `dejarBusqueda`, R7 en `Pestana.plegados`); desde la 0.30, una sola buena en camino (`buenasEnVueloMaximo`, `siguienteParaPedir`, `esVersionPequena`); desde la 0.32, libros en disco y preparación en los ratos libres (`adjuntarLibro`, `seguirPreparando`, `leerDelDisco`, `enDisco`, `ordenPreparar`) y `letrasNegras`; desde la 0.33, sin `letrasNegras`, y las vueltas largas (`vueltas`, `medirNuestro`, `vueltaLarga`), `lineaPreparado` y `lineaFueraDelCupo` (`delDiscoEnCupo`), de prueba; `lineaPreparado`, de la 0.33, se quitó en la 0.34; desde la 0.35, R1 con lo retenido (`fueraDelCupo`, `ajustarCupo`, `repartoAdelanto`, `lineaRetenido`), que la 0.36 quitó salvo la medida (`fueraDelCupo`, `anotarRetenido`, `lineaRetenido`); desde la 0.36, para la prueba fija, `ResumenRacha`, `alCerrarRacha`, `alAcabarPreparacion`, `retirar` y `memoriaParaPrueba`; desde la 0.36.2, la imagen que mejor cabe (`mejorQueCabe`, `encogerMaximo`, en `claveMostrada`); desde la 0.37, `ponerLienzo(porCapas:)`; desde la 0.38, `ResumenRacha.lentas…` y `resumenLentas` en la línea de la racha; desde la 0.39, `lienzoPorCapas` (por capas, salvo que se pida el de antes); desde la 0.40, seleccionar (`raton`, `pulsar`, `arrastrar`, `soltarRaton`, `Arrastre`, `actualizarSeleccion`, `ponerSeleccion`, `borrarSeleccion`, `refrescarSeleccion`, `cajasSeleccion`, `recuadrosSeleccion`, `pedirLetras`, `anotarSeleccion`), R6 (`letrasRecientes`, `letrasPedidas`) y `copiar`/`quitarSeleccion` para el puente; desde la 0.41, la franja de la regla de columnas en `actualizarSeleccion` y `CajasSeleccion` (con la franja y lo que queda fuera); desde la 0.42, desplazar al llegar al borde arrastrando (`ratonEnVista`, `EnBorde`, `relojBorde`, `mirarBorde`, `vueltaBorde`, `pararBorde`, `moverFoco`); desde la 0.43.2, `encolar` pide en IOSurface las buenas y los trozos con el lienzo por capas, y `memoria desglose` dice cuántas hay; desde la 0.44, `copiar(listo:)` (copiar lo seleccionado: letras en la cola del motor, Copiar.swift, portapapeles y la línea `lectura copiar`); desde la 0.45, sin cabeceras ni pies entre páginas (`bordesPaginas`, `bordesPedidos`, `pedirBordes`, `rangosRepetidos`, `soltarBordes`, `CajasSeleccion.quitar`, también en `copiar(listo:)`); desde la 0.45.2, `copiar(listo:)` con las notas al final (lee siempre las vecinas); desde la 0.46, doble y triple clic y ⇧+clic (`pulsar(_:clics:mayus:)`, `alargar`, `Arrastre.unidad`/`rangoAncla`/`sinUnidad`, `anclaHecha`, `ultimoClic`); desde la 0.47, los enlaces (bloque «Enlaces (0.47)»: `pedirEnlaces`, el monitor del ratón sin pulsar `sobreDocumento`, `seguir`, `irADestino`, `volver`, `irEnHistorial`, la vista previa) y `Pestana.historial`; desde la 0.51, las notas y los cuadros de texto (bloque «Notas y cuadros de texto como en una pizarra»: `ArrastreMarca`, `movibleEn`, `sobreAsa`, `ponerSobre`, `empezarArrastreMarca`, `moverMarca`, `soltarMarca`, `ponerVistaMovida`, `quitarVistaMovida`, `transformacionCapa`; y `contarClic`, `hayLetra`, `conGeometria`, `marcarNotaOCuadro`, `ocultarMarca`, `cajaVista`); desde la 0.52, deshacer y rehacer (bloque «Deshacer y rehacer»: `restaurarMarca`, `destacar`, `destacada`, `irHasta`, `sitioPedido`; y, en `marcar` y `marcarNotaOCuadro`, la nota que se mueve y la del fichero borrada); desde la 0.53, recortar (bloque «Recortar»: `recortar(_:listo:)`, `soltarRecorte`, `copiarRecorte`, `ponerRecorte`, `olvidarRecorte`, `colocarTarjeta`; con Recortar, el recuadro en `pulsar`, `arrastrar` y `soltarRaton`, y la cruz en `sobreDocumento`; desde la 0.54, sin `vigilarPortapapeles` ni `colocarZonaRecortada`, y con el plazo de la tarjeta: `empezarPlazoTarjeta`, `ratonTarjeta`, `programarTarjeta`, `mirarTarjeta`, `ratonSobreTarjeta`); desde la 0.54, recargar (bloque «Recargar»: `vigilarFicheros`, `relojFichero`, `mirarFichero`, `recargar`, `recargaFallida`, `recargado`, `fusionarRecarga`, `acabarRecargaSinMarcas`, `avisarRecargado`; `Pestana.vigia`, `mirandoFichero`, `recargando`, `recarga` y `vezLibro`; y en `abrir`, `reabrir`, `reabierto`, `guardar`, `pasarA`, `marcasLeidas`, `volverA` y `adjuntarLibro`); **desde la 0.55 (F5)**, sin nada de prueba: fuera R8 (`registrar`, `escribir`, `escribirDesglose`, el reloj de 30 s, `cambios`, `quietas`, `dibujadas`, `anotarReciclado`), la línea `nitidez` (`medido`, `escribirNitidez`, `desvioHueco`), las rachas (`anotarRacha`, `cerrarRacha`, `lineaRacha`, `pintado`, `pintadoEnBlanco` y sus cuentas), las vueltas largas (`vueltas`, `medirNuestro`, `vueltaLarga`), lo retenido (`fueraDelCupo`, `anotarRetenido`, `lineaRetenido`, `delDiscoEnCupo`), lo de la prueba fija (`ResumenRacha`, `alCerrarRacha`, `alAcabarPreparacion`, `retirar`, `memoriaParaPrueba`, `leerMarcasAlAbrir`), la elección del lienzo (`ponerLienzo`, `lienzoPorCapas`) y `avisoMemoria(fingido:)`; lo que la racha mandaba de verdad (no preparar ni leer marcas mientras se desplaza), en `moviendose`, `anotarMovimiento`, `acabarMovimiento` y `pausaMovimiento` (0,6 s); `esperaVaciar` = 60 s; las líneas «lectura vaciar» y «lectura aviso de memoria», sin medidas | 0.19 |
| `app/mac/Pruebas/PruebasLectura.swift` | Cupo, disposición, encaje (0.19.1), ayudas de `MesaLectura` y, con PDFium, páginas leídas, reciclado, páginas abiertas e imagen ligera; desde la 0.22, R3: cuentas, fotos, posición al reabrir y, con PDFium, cerrar y reabrir (también con el fichero cambiado); desde la 0.33, `probarVueltas` y, en `probarLibrosEnDisco`, la carpeta vieja de las negras (fuera las dos pruebas de `Grises`); desde la 0.34, `probarSuavizado`; desde la 0.35, `probarRecorte` (`probarRetenido`, de la 0.35, se quitó en la 0.36); desde la 0.36, `probarPruebaFija`; desde la 0.36.2, `probarImagenQueCabe`; desde la 0.37, `probarLienzoCapas`; desde la 0.38, en `probarVueltas`, las de más de un fotograma, y en `probarLienzoCapas`, `sitioTrozo` y `sitioHallazgo`; desde la 0.39, en `probarLienzoCapas`, `lienzoPorCapas`; desde la 0.43.2, `probarSuperficies` y la página y un trozo en IOSurface; desde la 0.55 (F5), fuera `probarLineaMalloc`, `probarVueltas`, `probarSuavizado`, `probarRecorte` y `probarPruebaFija`, la cuenta de imágenes vivas (`probarImagenSinCopia`, `probarSuperficies`), las líneas de la racha (`probarAyudasMesaLectura`, `probarLibrosEnDisco`) y `lienzoPorCapas` (23 comprobaciones), y `probarVaciado` comprueba los 60 s | 0.19 |
| `app/mac/Visor/LienzoCapas.swift` | El lienzo por capas (§1, 0.37): `LienzoCapas` (subclase de `LienzoLectura`: una `VistaPagina` por página de la zona, colocada con `Encaje.sitio`; `actualizar`, `zona`, `cuentaVistas`) y `VistaPagina` (la imagen como contenido de su capa; `vaciar`); desde la 0.38, los trozos (`VistaPagina.esTrozo`, `ClaveVistaTrozo`, `sitioTrozo`) y lo hallado (`VistaHallazgo`, `ClaveHallazgo`, `sitioHallazgo`); desde la 0.40, lo seleccionado (`VistaSeleccion`, `ClaveSeleccion`, `ponerSeleccion(en:)`, `seleccionCambiada`). Se elige en Ajustes › Mesa › Lienzo; desde la 0.39, el de siempre; desde la 0.43.2, `VistaPagina.contenido` (a la capa, la IOSurface de la imagen si la tiene); desde la 0.51, el asa del ancho del cuadro elegido (`vistasAsa`) y el contorno fino (`VistaContorno.fino`); desde la 0.55 (F5), el único lienzo (sin elección en Ajustes), sin `cuentaVistas` (para la prueba fija) ni lo que daba a las medidas (`alMedir`, `alPintar`, `alPintarEnBlanco`, `enBlanco`) | 0.37 |
| `app/mac/Visor/AlBorde.swift` | Desplazar al llegar al borde arrastrando (0.42, §1 y §7): la franja (`hondura`), hacia dónde (`sentido`, con el arrastre yendo hacia el borde) y la velocidad (`velocidad`: crece con el tiempo y con lo hondo); sin AppKit; desde la 0.43.1, `paso` (una vuelta del reloj, con los instantes en milisegundos de `Medidas.ahora()`) | 0.42 |
| `app/mac/Visor/Copiar.swift` | Copiar (0.44, §1 y §7, «Copiar (0.44)»): `RenglonCopia`, `CuentasCopia` y `Copiar` (`renglones`, `textoRenglon`, `salto`, `empiezaLista`, `mayusculaOCifra`, `texto(paginas:)` y `linea`); sin AppKit ni PDFium; su copia en Python, `seleccion_regla.copiar`; desde la 0.45, `saltoEntrePaginas` y `CuentasCopia.quitados`; desde la 0.45.2, `texto(…, notas:)`, `CuentasCopia.notas` y `sumar` | 0.44 |
| `app/mac/Visor/Repetidos.swift` | Cabeceras, pies y números de página entre páginas (0.45, §1 y §7, «Cabeceras y pies (0.45)»): `RenglonFranja`, `BordesPagina` y `Repetidos` (`mascara`, `esRotulo`, `franjas`, `repetidos`, `tramos`, `deLaPagina`, `quitar`); sin AppKit ni PDFium; su copia en Python, en `seleccion_regla`; desde la 0.45.1, `clave`, `parecido`, `delRotulo`, `iguales` y `RenglonFranja.clave` y `.tolerancia` (escaneados) | 0.45 |
| `app/mac/Visor/Enlaces.swift` | Enlaces (0.47, §1 y §7, «Enlaces (0.47)»): `Enlaces` (`enPunto`, `seSigue(comando:)`, `rotulo`, `sitio`, `url`, `altura`, `izquierda`, `franjaPrevia`), `SitioLectura` y `HistorialSaltos`; sin AppKit ni PDFium | 0.47 |
| `app/mac/Visor/EnlacesVista.swift` | Lo que se enseña de los enlaces (0.47): `RotuloEnlace`, `BotonVolver` y `VistaPrevia` (AppKit; las pone MesaLectura) | 0.47 |
| `app/mac/Visor/CursorHerramienta.swift` | El cursor sobre el texto con una herramienta de la paleta (0.50.1, §1): `CursorHerramienta` (`insignia`, la decisión sin ventana: símbolos y color de cada herramienta, modo y color, que prueba `probarCursorHerramienta` en PruebasMarcas.swift; `luminancia` y `simboloBlanco`; `cursor`, la I del sistema con la insignia, dibujada una vez por insignia). Los símbolos, copiados de los de la paleta (TCEE.swift, `BotonesMesa`; I2). AppKit; lo pone MesaLectura (`sobreDocumento`); desde la 0.51, `nota` (el bocadillo con Comentario fuera del texto) | 0.50.1 |
| `app/mac/Pruebas/PruebasEnlaces.swift` | Pruebas de `Enlaces.swift` (0.47), con enlaces y geometrías hechos a mano | 0.47 |
| `app/mac/Visor/Recorte.swift` | Recortar (0.53, §7b): `Recorte` (sin PDFium ni pantalla: el recuadro y si es un clic, la zona en su página, si cabe la imagen, lo que va al portapapeles y la miniatura, el sitio de la tarjeta; lo prueba `probarRecorte` en PruebasMarcas.swift) y `VistaZonaRecorte` (el recuadro, en la capa de los controles; desde la 0.54, solo mientras se arrastra); desde la 0.54, `PlazoTarjeta` (cuánto se queda la tarjeta: 5 s, más con el puntero encima). El dibujo, en el motor (`DocumentoPDFium.recorte` con `marcas` false); lo demás, en MesaLectura | 0.53 |
| `app/mac/Visor/Recarga.swift` | Recargar el PDF que cambia otro programa (0.54, §7b, «Recargar (0.54)»; I16): `FirmaFichero` (tamaño, fecha y número de fichero), `VigiaFichero` (cuándo recargar: 1 s quieto, intentos, lo conocido; reloj de fuera) y `Recarga` (`pareceCompleto`, `ultimos`, `fusionar`, `Fusion`, `paginasCambiadas`); sin AppKit ni PDFium; lo demás, en MesaLectura (bloque «Recargar») | 0.54 |
| `app/mac/Pruebas/PruebasRecarga.swift` | Pruebas de `Recarga.swift` (0.54): la firma con ficheros de verdad (escrito al final, sustituido, sin él), el final, el vigía y la fusión; con PDFium, el PDF sustituido mientras está abierto | 0.54 |
| `app/mac/Visor/GuardarTemas.swift` | No es del visor: el guardado de los temas del Editor (0.56, E1; APP.md §8, «Guardado»): `TemaDisco` (huella de git, completo, leer, guardar con `renamex_np` y `RENAME_SWAP`, lo apartado a medias, sin intercambio), `FirmaAutoria` (AUTORIA.md §2), `VigiaTema` (cuándo avisar a la página de un cambio de fuera) y `RegistroEditor` (`~/.tcee/editor.log`). En Visor/ para que el instalador lo compile con las pruebas; lo demás, en `TemasEditor` (TCEE.swift) | 0.56 |
| `app/mac/Pruebas/PruebasGuardar.swift` | Pruebas de `GuardarTemas.swift` (0.56), en carpetas temporales del Mac: la huella, completo, el intercambio de dos ficheros de verdad (lo cambiado entre medias, lo apartado a medias, lo que falta), sin intercambio, el temporal dentro de temario/.git, la firma (formato, NFC, modo) y el vigía | 0.56 |
| `app/mac/Visor/Marcas.swift` | Marcas (0.48, §7b): `MarcaPDF`, `LineaMarca`, `Marcas`, `ColorMarca` (la regla de colores de mesa.js), `AdornoMarca`, `VistaContorno`, `VistaSenal`, `ControlesMesa` (protocolo: la paleta y el menú de TCEE.swift) y `CapaControles`. Desde la 0.48.1, `Marcas.franjas` y `PintorMarcas` (los resaltados, pintados por la Mesa); desde la 0.49, `FormaMarca`, `MarcaPintada` (antes `ResaltadoMesa`), `CambioMarca`, `DiarioMarcas`, `Marcas.claseDe`, `aplicar`, `franjasPorPagina` y `pintada`, y `PintorMarcas.trazos` (también subrayados y tachados); desde la 0.51, `FormaMarca.nota` y `.texto`, `DiarioMarcas.ocultas` (`ocultar`, `aPintar`), `IconoNota`, `CajaTexto`, `PintorMarcas.transformacion` y `dibujar`, `AdornoMarca.sobre` y `.asa`, `VistaContorno.fino`, `VistaAsa` y `VistaMarcaMovida`; desde la 0.52, `HistorialMesa` (lo que cuenta la página de su deshacer, para el menú Edición); desde la 0.53, en `ControlesMesa`, la tarjeta del recorte; desde la 0.54, `alRatonTarjeta` | 0.48 |
| `app/mac/Pruebas/PruebasMarcas.swift` | Pruebas de `Marcas.swift` y, con PDFium, de leer las marcas y del dibujo de la Mesa (0.48); desde la 0.49, `probarDiario` y la página con un diario; desde la 0.51, `probarNotasYCuadros`; desde la 0.52, `probarDeshacer`; desde la 0.53, `probarRecorte` y el recorte sin marcas con PDFium; desde la 0.54, en `probarRecorte`, el plazo de la tarjeta | 0.48 |
| `app/mac/Pruebas/CasosMarcas.swift` | Casos generados por `scripts/visor/casos_marcas.py`: no editar a mano. Desde la 0.48.1, también los de `Marcas.franjas`, de su copia en Python (`franjas`); desde la 0.49, el diario de prueba y lo que da la página con él (`diarioMarcasPrueba`, `pixelesDiarioPrueba`); desde la 0.51, la nota con el icono de la Mesa y, en el diario, el cuadro movido y la nota escondida (`ocultar`) | 0.48 |
| `app/mac/Visor/Clics.swift` | Doble y triple clic (0.46, §1 y §7, «Doble y triple clic y ⇧+clic (0.46)»): `UnidadSeleccion` y `Clics` (`palabra`, `parrafo`, `unidad`, `extremos`); sin AppKit ni PDFium; su copia en Python, en `seleccion_regla` | 0.46 |
| `app/mac/Pruebas/PruebasClics.swift` | Pruebas de `Clics.swift` (0.46): renglones hechos a mano (lo que da la copia en Python) | 0.46 |
| `app/mac/Visor/Notas.swift` | Notas al pie al final de lo copiado (0.45.2, §1 y §7, «Notas al pie (0.45.2)»): `Notas` (`empiezaLlamada`, `separarLlamada`, `altoTexto`, `dePagina`, `copiar`); sin AppKit ni PDFium; su copia en Python, en `seleccion_regla` | 0.45.2 |
| `app/mac/Pruebas/PruebasNotas.swift` | Pruebas de `Notas.swift` (0.45.2): páginas hechas a mano (lo que da la copia en Python) | 0.45.2 |
| `app/mac/Pruebas/PruebasRepetidos.swift` | Pruebas de `Repetidos.swift` (0.45): renglones hechos a mano (lo que da la copia en Python) y, con PDFium, los artefactos de un PDF etiquetado hecho a mano (`pdfArtefactoBase64`) y del PDF de prueba del motor; desde la 0.45.1, la clave, el parecido, la cabecera de un escaneado, el alto en lo parecido y el bloque de un rótulo | 0.45 |
| `app/mac/Pruebas/PruebasCopiar.swift` | Pruebas de `Copiar.swift` (0.44): letras hechas a mano, la página 1 del PDF de prueba con las letras de `CasosMotor.swift` (lo que da la copia en Python) y, con PDFium, con las del motor; desde la 0.45, de una página a otra (`letraC`, `renglonC` y `entera`, también para PruebasRepetidos) | 0.44 |
| `app/mac/Visor/PruebaFija.swift` | **Vacío desde la 0.55 (F5)**: solo un comentario; se borra en cuanto se pueda (abajo). De la 0.36 a la 0.54, la prueba fija (§9, «Prueba fija»): `PlanPrueba`, `MedidaFase`, `ResultadoPrueba` y `PruebaFija` (el panel, su `MesaLectura`, los relojes, el procesador, la marca del instalador y el resultado en `~/.tcee/visor/pruebas`) | 0.36 |
| `scripts/visor/ida_vuelta_guardar.py` | 0.50: ida y vuelta de guardar con el visor propio: las marcas como las manda la página, guardadas con `mesa_guardar.py` en una copia de un PDF de prueba (página normal, girada y con la MediaBox desplazada) y leídas otra vez con `casos_marcas.leer` y `juntar`. Va con el Python de PyMuPDF y lanza el de pypdfium2 (`--pdfium`); desde la 0.51, también notas y cuadros de texto | 0.50 |
| `scripts/visor/prueba_fija.py` | Compara los resultados de la prueba fija, una columna por prueba (`--ultimas N`, `--fases`); solo lee; desde la 0.42, la fila `Mac: bajo consumo, calor`. Desde la 0.55 ya no hay pruebas fijas nuevas: solo sirve para las de antes | 0.36 |
| `scripts/visor/nitidez_capturas.py` | Capturas del usuario frente a PDFium solo y a PDFium con una pasada de suavizado: escala, sitio y medidas sobre la tinta (§9, «Nitidez»). Desde la 0.55 no hay línea `nitidez`: sirve para capturas | 0.19.2 |
| `scripts/visor/memoria_pdfium.py` | Memoria que retiene PDFium al leer un PDF entero y lo que cuesta soltarla (§9, «Memoria»); repetirlo al cambiar de versión de PDFium | antes de F2 |
| `scripts/visor/casos_coordenadas.py` | Genera esos casos con pypdfium2; antes comprueba las fórmulas (copiadas en Python) contra PDFium | 0.14 |
| `scripts/visor/seleccion.py` | Pruebas de selección sobre el corpus; es la especificación ejecutable de la regla vigente (§7). Desde la 0.40, con `seleccion_regla.py` (la letra de cada punto y lo que se pinta, como la app; `--ver` dibuja eso) y `trozos` en los casos; desde la 0.41, con la regla de columnas (el texto, de las letras que quedan); desde la 0.44, «copia» en los casos y `--escribir-copias`; desde la 0.45, `Pagina.caja_giro` y `Pagina.artefactos`, y sin cabeceras ni pies entre páginas; desde la 0.45.2, las notas al final de la copia; desde la 0.46, `seleccionar(…, clics)` y casos sin «hasta» | F0 |
| `scripts/visor/sintaxis_swift.py` | Sintaxis de Swift con tree-sitter (no hay swiftc en la nube); con `--modulos`, también los nombres repetidos entre ficheros que se compilan juntos (20/12/2026); desde la 0.57, `--nucleo`; desde la 0.58, la lista del núcleo sale de `app/ipad/nucleo.txt` y `--ipad` (la app del iPad: §13); desde la 0.59, `COPIAS_MAC` por fichero de `app/ipad` (también `TextoTactil.swift`) | 0.14 |
| `scripts/instalar_app.sh` | `FUENTES` = `TCEE.swift` + `Visor/*.swift`; paso 2a, PDFium (§10); paso 2b, pruebas antes de tocar `/Applications`, y sin PDFium si con él fallan; desde la 0.30, paso 2c, la memoria apartada (tres medidas; solo informa; fuera desde la 0.32); desde la 0.36, paso 5, la marca de la prueba fija (con PDFium y el libro del corpus); desde la 0.55 (F5), sin el paso 5 (la prueba fija) y, sin PDFium, el aviso dice que la Mesa no podrá abrir PDF | 0.14 |
| `app/pruebas/instalador.sh` | Prueba del instalador con un Mac simulado: 11 casos, 6 de PDFium con un paquete falso; de la 0.36 a la 0.54, la marca de la prueba fija en cada caso y uno sin el libro del corpus; desde la 0.55, en ningún caso deja la marca ni habla de la prueba fija, aunque quede una petición de antes, y sin PDFium el aviso dice que la Mesa no podrá abrir PDF | 0.14 |
| `app/mac/TCEE.swift` | `MesaMac` (puente, §6) y `VistaMesa` (PDFKit): el visor actual. Desde la 0.15, sus medidas (§9) y `PaginaMedida` / `DelegadoMedidas`; desde la 0.16, `probarPDFium` (puerta 0). Desde la 0.23, el menú Pruebas (fingir los avisos de memoria; de prueba, en F5 fuera); desde la 0.25, los atascos en `medida desplazar` (`vigia`); desde la 0.36, Pruebas › Prueba fija del visor y la prueba sola tras instalar (`lanzarPruebaFija`, `PruebaFija.tomarPendiente`); desde la 0.44, `mesaCopiar` con el visor de prueba contesta al acabar `MesaLectura.copiar(listo:)`; desde la 0.47, la orden `mesaVolver` y `MesaMac.volver` (el historial de PDFKit); desde la 0.52, las órdenes `mesaRestaurarMarca`, `mesaDestacar` y `mesaHistorial` (`Puente.historialMesa`) y Edición › Deshacer y Rehacer (`Delegado.deshacerMenu`, `rehacerMenu` y `validateMenuItem`); desde la 0.53, `mesaRecortar` también con el visor propio y la tarjeta del recorte en `ControlesDeLaMesa`; desde la 0.54, el área de seguimiento de la tarjeta (`TarjetaRecorte.alRaton`) y `ControlesDeLaMesa.alRatonTarjeta`. **Desde la 0.55 (F5)**, solo el visor propio: fuera `VistaMesa`, `PDFMesa`, `RecuadroMesa`, `SenalComentario`, `CuadroTexto`, `PaginaMedida`, `DelegadoMedidas`, `probarPDFium`, el modo de medida, el menú Pruebas, la prueba fija y casi todo `MesaMac`, que se queda con `avisar`, `elegir`, `alPortapapeles` y `ejecutarGuardado`; el puente manda todas las órdenes de la Mesa a `MesaLectura` (§6) y, sin PDFium, `mesaAbrir` contesta `sin-pdfium` (`Puente.sinPDFium`); sin `import PDFKit` | 0.8 |
| `~/.tcee/visor/prueba-fija-pendiente` (Mac) | De la 0.36 a la 0.54, la marca del instalador: la app hacía la prueba fija al abrirse y la quitaba al mirarla. Desde la 0.55 nadie la escribe ni la mira (si quedara una, o una `prueba-fija-tras-instalar`, no hacen nada) | 0.36 |
| `~/.tcee/visor/pruebas/` (Mac) | Un JSON por prueba fija: `<fecha>-<versión>.json` (`ResultadoPrueba`), de la 0.36 a la 0.54; desde la 0.55 no hay nuevos (los de antes se quedan) | 0.36 |
| `app/mac/Info.plist` | Desde la 0.16, `LSMinimumSystemVersion` 13.0 y `TCEEPDFium` (`__PDFIUM__`: versión, o «no: motivo»); desde la 0.31, `LSEnvironment` con `MallocSpaceEfficient` = «1» | 0.2 |
| `~/.tcee/medir-visor` (Mac) | De la 0.15 a la 0.54, si existía, modo de medida: las páginas de los documentos que se abrían eran `PaginaMedida` (apartado como `medir-visor.apagado`, que no se puede borrar). Desde la 0.55 la app no lo mira | 0.15 |
| `app/ui/js/mesa.js` | La página de la Mesa: el otro lado del contrato; desde la 0.47, las órdenes `mesa.volver` y `mesa.adelante` (⌃⌘← y ⌃⌘→, modificables); desde la 0.52, el historial de deshacer y rehacer de cada pestaña (bloque «deshacer y rehacer»: `apuntarPaso`, `foto`, `canon`, `ponerEstado`, `deshacer`, `publicarHistorial`; `d.historial`, `d.fichero`, `d.apartados`); desde la 0.54, sin la pestaña Mensajes (fuera `pintarMensajes`, `irAMensaje`, `quitarMensaje` y `mesa.mensajes`) y las marcas de una recarga (`recargadas`, `avisoRecarga`; avisos `marcas` con `recarga` y `recargado`); desde la 0.55 (F5), sin elegir el motor ni el lienzo: pide siempre el propio con el lienzo por capas (`mesaReiniciar {motor: "pdfium", lienzo: "capas"}`), `motorActivo` es el que contesta la app (`pdfium`, `ninguno` o, en una de antes sin PDFium, `apple`: entonces no guarda) y Ajustes › Mesa solo explica | 0.8 |
| `~/.tcee/corpus/` (Mac, fuera de git) | 15 PDF, `corpus.json` (id, origen, sha256, páginas…), `seleccion.json` (casos) y, desde la 0.17, `motor.json` (lo que da PDFium en la nube con esos PDF; lleva letras de ellos) | F0 |
| `~/.tcee/pdfium/chromium-8193/` (Mac, fuera de git) | Paquete, biblioteca, cabeceras y licencias de PDFium | 0.16 |
| `~/.tcee/pdfium/ultima-pagina-1.png` (Mac) | De la 0.16 a la 0.54, la página 1 del último PDF abierto en la Mesa, dibujada por PDFium (`probarPDFium`, con su línea `pdfium`). Desde la 0.55 no se escribe (la última se queda) | 0.16 |
| `TCEE.app/Contents/Frameworks/libpdfium.dylib` y `Contents/Resources/PDFium/` | La biblioteca dentro de la app y sus licencias (`LICENSE`, `VERSION`, `licenses/`) | 0.16 |
| `TERCEROS.md` | Origen y licencia de lo usado o reutilizado | F0 |
| `app/mac/MuPDF/guardar.c`, `guardar.h` | Guardar las marcas con MuPDF en C (§10b): `tcee_guardar(encargo) → respuesta`, lo mismo que `mesa_guardar.py`, llamada a llamada como PyMuPDF 1.26.5; lo que no copia, «usar-python». Núcleo sin Swift: el iPad lo enlazará dentro (0.58); desde la 0.61, el séptimo tipo, «trazo» (Ink: `revisar_trazos`, `crear_trazo`), que nunca va a Python | 0.57 |
| `app/mac/MuPDF/principal.c` | La herramienta `tcee-guardar <encargo.json>` (y `--version`): lee el encargo y escribe la respuesta, siempre con código 0, como el script | 0.57 |
| `app/mac/MuPDF/module.modulemap` | `CMuPDFGuardar`, para el iPad (0.58); en el Mac no se usa | 0.57 |
| `app/mac/mupdf.conf` | Versión de MuPDF y de PyMuPDF, y bytes y sumas de la biblioteca del Mac y de la de Linux (§10b) | 0.57 |
| `app/mac/Visor/GuardarMarcas.swift` | Por qué camino se guardan las marcas: la herramienta si está aprobada (`enC`: su suma, la de `~/.tcee/mupdf/aprobado`) y `pidePython`; desde la 0.60.2, dónde (I15): `copiaDeTrabajo`, `pareceUnPDF` y `sustituir` (en el mismo PDF, sin dejarlo a medias). Núcleo | 0.57 |
| `app/mac/Pruebas/PruebasGuardarMarcas.swift` | Pruebas de `GuardarMarcas` (8, sin PDFium) | 0.57 |
| `app/mac/Pruebas/CompararPDF.swift` | `pruebas-visor --comparar-pdf a b`: las marcas (`leerMarcas` + `juntar`) y el dibujo tal cual (`MotorPDFium.dibujoTalCual`) de dos PDF, iguales o no; lo usa el paso 5 del instalador | 0.57 |
| `scripts/instalar_mupdf.sh` | Paso 5 del instalador: la copia de MuPDF de PyMuPDF, la herramienta, la prueba de los dos caminos y la aprobación; nunca para la instalación | 0.57 |
| `scripts/papelera_copias_mesa.sh` | Las copias de prueba «(copia Mesa)» de la 0.50 a la 0.60.1, a la Papelera, una vez (paso 6 de `instalar_app.sh`): Spotlight y, por si acaso, la carpeta TCEE y «OPO - TCEE» de iCloud Drive; `trashItemAtURL` con osascript en JavaScript; la lista, en `~/.tcee/mesa/copias-papelera.txt` | 0.60.2 |
| `scripts/visor/guardar_dos_caminos.py` | Los mismos encargos por Python y por la C, en copias de unos PDF de prueba (y, con `--corpus`, del corpus): respuesta, original intacto, objetos y flujos, y con PDFium (`--pdfium` en la nube, `--visor` en el Mac) dibujo y marcas; desde la 0.60, `--sin-dibujo`: solo los objetos (lo usa `instalar_mupdf_ios.sh`); desde la 0.61, también los trazos a mano (y que nunca pasan a Python) | 0.57 |
| `scripts/visor/mupdf_nube.sh` | En la nube: PyMuPDF 1.26.5 en un entorno (`/tmp/venv-pymupdf1265`), la suma de su biblioteca y `tcee-guardar` fabricada con ella | 0.57 |
| `~/.tcee/mupdf/` (Mac, fuera de git) | `1.26.10/lib/libmupdf.dylib` y `1.26.10/include/` (la copia de PyMuPDF), `tcee-guardar` y `aprobado` (`herramienta=` su suma, `mupdf=`, `pymupdf=`, `fecha=`) | 0.57 |
| `app/ipad/AppTCEE.swift` | La app del iPad (§13): `AppTCEE` (`@main`; su línea al abrirse y la escena, también en código) y `EscenaTCEE` (`@objc`, la de Info.plist: la ventana con `PantallaPrincipal`); desde la 0.60, la línea al abrirse dice también MuPDF | 0.58 |
| `app/ipad/PantallaPrincipal.swift` | La pantalla: la barra y, debajo, la lista o la lectura, colocadas a mano y apartadas de los botones de la ventana de iPadOS 26 (`layoutGuide(for: .safeArea(cornerAdaptation: .horizontal))`); ⌘+, ⌘−, ⌘0, ⌘W y ⌘O; desde la 0.59, la barra de búsqueda debajo de la de pestañas (`abrirBusqueda`, `cerrarBusqueda`, `programarBusqueda`, `buscarAhora`, `intro`, `pasoHallado`), copiar y buscar con las órdenes de edición del sistema (`copy`, `find`, `findNext`, `findPrevious` y `canPerformAction`), ⌘[, ⌘], ⌃⌘←, ⌃⌘→ y Esc, y la pregunta antes de abrir una web (`preguntarWeb`); desde la 0.60, ⌘S (`guardarMarcas`), guardar antes de cerrar una pestaña (`cerrarPestana`, `preguntarCerrar`, `cerrarYa`), al pasar la app al fondo (`alFondo`, con `beginBackgroundTask`) y la hoja del comentario (`pedirComentario`); desde la 0.61.1, el selector de carpetas (`UIDocumentPickerDelegate`) y abrir un PDF de iCloud | 0.58 |
| `app/ipad/BarraPestanas.swift` | `BarraPestanas` (Documentos y las pestañas, que se desplazan a lo ancho) y `FichaPestana` (el nombre del PDF y su ×); desde la 0.59, la lupa a la derecha (`alBuscar`, `buscando`); desde la 0.60, el nombre se pone al día sin rehacer la ficha (`FichaPestana.texto`: « •» con marcas sin guardar) | 0.58 |
| `app/ipad/ListaPDF.swift` | `ListaPDF` (la tabla de los PDF de Documentos, con los abiertos marcados), `DocumentosTactil` (la lista, sin UIKit, por nombre como el Finder) y `DocumentoListado`; desde la 0.61.1, debajo, la carpeta de iCloud (elegirla, olvidarla y sus PDF, con la rueda mientras se trae uno) | 0.58 |
| `app/ipad/LecturaTactil.swift` | `VistaLecturaTactil` (UIScrollView con zoom, doble toque, `encajar`, `irA`, la página que se lee), `DesplazamientoTactil` (centra el lienzo en píxeles enteros), `LienzoTactil` (una `PaginaTactil` por página de la zona con `Encaje.sitio`, y los trozos encima) y `ClaveTrozoTactil`; desde la 0.59, en el lienzo, los recuadros de lo hallado y de lo seleccionado en dos capas encima de las páginas (`seleccionDe`, `hallazgosDe`, `recuadrosCambiados`, `ponerRecuadros`, los colores del Mac) y, en la vista, los gestos (un toque, el doble, el triple y mantener pulsado, en la de desplazamiento; `alEmpezarToque`, con su delegado), las asas (`colocarAsas`, `arrastrarAsa`), el menú de edición (`UIEditMenuInteraction`: `mostrarMenu`, `ocultarMenu`), el botón «Volver a la página N» (`ponerVolver`), la vista previa (`ponerPrevia`), `zoomPorDobleToque` y `desplazarPor`; desde la 0.60, la tercera capa del lienzo, con los adornos de las marcas (`adornosDe`, `ponerAdornos`: el contorno de la elegida y la señal de un comentario), el menú de edición que arma MesaTactil (`opcionesMenu`, `alElegirOpcion`, `elemento`, con submenús, y `willDismissMenuFor`, con el id de cada menú) y el aviso de abajo (`decir`); desde la 0.61, el lápiz (`conLapiz`: `CapaLapiz` dentro del lienzo y los gestos sin el Pencil), lo escrito sin guardar encima de las páginas (`trazosDe`, `CapaTrazosTactil`), el Pencil (`UIPencilInteraction`: apretar y el doble toque) y la sombra de la punta (`UIHoverGestureRecognizer`) | 0.58 |
| `app/ipad/MesaTactil.swift` | `MesaTactil` (las pestañas, el cupo, lo que se pide al motor, R1–R5, como MesaLectura) y `PestanaTactil`; desde la 0.59, seleccionar (`GestoSeleccion`, `tocar`, `dobleToque`, `tripleToque`, `mantener`, `arrastrarAsa`, `actualizarSeleccion`, `refrescarSeleccion`, `lineasAsas`, `mostrarMenu`, `pedirLetras`, `pedirBordes`, R6), desplazar al llegar al borde (`mirarBorde`, `vueltaBorde`, `pararBorde`), copiar (`copiar`), buscar (`buscar`, `seguirBuscando`, `acabarBusqueda`, `siguienteHallado`, `dejarBusqueda`, R7 en `PestanaTactil.plegados`) y los enlaces (`pedirEnlaces`, `seguir`, `irADestino`, `irEnHistorial`, `volver`, `adelante`, `pedirPrevia`; `PestanaTactil.historial`), como MesaLectura; desde la 0.60, las marcas (`empezarMarcas`, `seguirMarcas`, `marcasLeidas`, `tocarMarca`, `soltarElegida`, `mostrarMenuMarca`, `opcionesMenu`, `elegirOpcion`, `marcarSeleccion`, `colorDeElegida`, `comentarElegida`, `borrarElegida`, `cambiar`, `repintarMarcas` con `PestanaTactil.versionMarcas`, `adornosMarcas`) y guardarlas (`guardarActual`, `guardarSiHace`, `guardarTodas`, `guardarAntesDeCerrar`, `guardar`, `guardado`, `trasGuardar`, `reabrirGuardado`; en `reabierto`, el diario al documento nuevo); desde la 0.61, el lápiz (`trazoNuevo`, `trazosPagina`, `accionDelPencil`, `alternarLapiz`, `sombraLapiz`; en `PestanaTactil`, `versionesTrazo`, `trazosGuardados` y `trazoSeguido`); desde la 0.61.1, `abrirICloud` y `llevarAICloud` (en `PestanaTactil`, `origen` y `pendienteICloud`) | 0.58 |
| `app/ipad/PedidosTactil.swift` | `PedidosTactil`: las reglas puras de MesaLectura, copiadas tal cual (`sintaxis_swift.py --ipad` lo comprueba), y `ConjuntoConCerrojo` (como `ConjuntoSeguro`) | 0.58 |
| `app/ipad/TextoTactil.swift` | `TextoTactil`: las funciones puras de MesaLectura para seleccionar, copiar y buscar, copiadas tal cual (`textoDeSeleccion`, `sinLetras`, `primerHallado`, `pasoHallado` y siete números; `sintaxis_swift.py --ipad` lo comprueba), y las pocas del iPad: `lineaAsa`, `puntoDeAsa`, `enSeleccion` y `cuentaHallazgos` | 0.59 |
| `app/ipad/SeleccionTactil.swift` | `RecuadroTactil` y `ClaveRecuadroTactil` (lo seleccionado y lo hallado), `AsaTactil` (las asas, con su arrastre) y `PreviaTactil` (la vista previa de un enlace) | 0.59 |
| `app/ipad/MarcasTactil.swift` | `MarcasTactil` (una marca nueva de lo seleccionado, el menú de lo seleccionado y el de una marca, otro color y otro comentario, `mismoDibujo` y el encargo de guardar del diario: `encargo` y `paraGuardar`, como mesa.js; desde la 0.60.1, una nota y un cuadro de texto nuevos, el ancho fijo de un cuadro ensanchado, los nombres de los pasos del historial y `comoEnFichero` y `soloComentario`), `HerramientasTactil` (0.60.1: las reglas de la paleta de mesa.js), `OpcionMenuTactil`, `AccionMenuTactil`, `ResultadoGuardarTactil`, `RespuestaGuardar` y `GuardadoTactil` (`tcee_guardar` dentro de la app, en una copia que sustituye al fichero con `replaceItemAt`; sin MuPDF, `disponible` es falso); desde la 0.61, el Lápiz en `HerramientasTactil` y los «trazo» en `encargo` y `paraGuardar` | 0.60 |
| `app/ipad/ComentarioTactil.swift` | La hoja del comentario de una marca (o del texto de una nota): Cancelar, Hecho, ⌘↩ y Esc; bajarla con el dedo, como Cancelar | 0.60 |
| `app/ipad/PaletaTactil.swift` | La paleta de la Mesa (PaletaMesa del Mac): `EstiloTactil` (los colores de EstiloMesa), `BotonPaletaTactil` (como BotonMesa: la elegida en el acento, la rayita del color y el triángulo del menú), `AsaPaletaTactil` y `PaletaTactil` (las cuatro herramientas, el menú del Resaltador, deshacer y rehacer, y moverla por el asa); desde la 0.61, el Lápiz y su menú (colores y grosores) y `llevar` (junto a la punta del Pencil) | 0.60.1 |
| `app/ipad/EditorTextoTactil.swift` | El cuadro de texto que se escribe encima de la página (el editor de mesa.js): `CampoTextoTactil` (Esc y ⌘↩ acaban) y `EditorTextoTactil` (la letra del cuadro por el zoom, el filo discontinuo, «Introduce el texto aquí» y la barrita: A−, A+, el tamaño, la papelera y «Listo») | 0.60.1 |
| `app/ipad/LapizTactil.swift` | El lápiz (§13, «El lápiz (0.61)»): `TrazoTactil` (los trazos de una marca en el espacio del PDF, su grosor y su opacidad), `TrazoPintado`, `LapizTactil` (los colores y los grosores, los puntos de un trazo de PencilKit, juntar trazos, la marca «trazo» con la versión de sus trazos en su texto, el camino para pintarla y lo que va al encargo), `CapaLapiz` (el `PKCanvasView` donde se escribe, sin historial, que da cada trazo y se vacía) y `CapaTrazosTactil` (lo escrito, pintado encima de una página con capas de forma) | 0.61 |
| `app/ipad/ICloudTactil.swift` | Los PDF de una carpeta de iCloud Drive (§13, «Los PDF de iCloud (0.61.1)»): `DocumentoICloud`, `OrigenICloud` (de dónde viene una pestaña y adónde se guarda) e `ICloudTactil` (el marcador de la carpeta, listar coordinado con los de la nube, las copias «(copia iPad)», traer a la caché y llevar a iCloud, todo en su cola) | 0.61.1 |
| `app/ipad/BuscadorTactil.swift` | `BarraBusquedaTactil`: el campo de búsqueda (`UISearchTextField`), cuántos hay y cuál se ve, anterior, siguiente y «Hecho» | 0.59 |
| `app/ipad/RegistroTactil.swift` | `RegistroTactil` (en el simulador, `~/.tcee/ipad.log`) y `FallosTactil` (lo que dice al caerse y la pila, `~/.tcee/ipad-fallos.log`) | 0.58 |
| `app/ipad/Info.plist` | La plantilla de Info.plist (con la escena; el guion pone versión, mínimo, plataforma, SDK y PDFium, y la pasa a binario) | 0.58 |
| `app/ipad/nucleo.txt` | La lista del núcleo del visor: la única (la leen `instalar_ipad.sh` y `sintaxis_swift.py`) | 0.58 |
| `app/ipad/pdfium.conf` | PDFium del simulador y, desde la 0.61, del iPad: versión, dirección, paquete, tamaño y sha256; desde la 0.58.1, también el de la biblioteca del simulador, y desde la 0.61, el del iPad (`PDFIUM_SHA256_BIBLIOTECA_IPAD`, vacía hasta fijarla) | 0.58 |
| `scripts/instalar_ipad.sh` | Fabrica la app del iPad, la instala en un iPad del simulador con unos PDF de temas y la abre (§13), a la vista en Device Hub o en la app Simulator (0.58.1); registro en `app/.ipad.log`; desde la 0.60, con MuPDF (`instalar_mupdf_ios.sh`; si con él no compila, sin él) y sin pisar los PDF con marcas guardadas en la app (`Library/tcee-copias.tsv`) | 0.58 |
| `app/ipad/mupdf.conf` | MuPDF del iPad (§10b): versión, dirección, nombre, tamaño y sha256 de las fuentes (de la ficha de FreeBSD) y las opciones de fabricar | 0.60 |
| `scripts/instalar_mupdf_ios.sh` | MuPDF del iPad desde sus fuentes (§10b): descargar y comprobar, `make generate`, las dos bibliotecas para el Mac y para el simulador, la herramienta de prueba con las del Mac y sus dos pruebas, la aprobación y, para la app, `guardar.o` y las bibliotecas en `~/.tcee/mupdf-ios/<versión>/simulador`; nunca para la tarea; desde la 0.61, segundo argumento `dispositivo`: `build/dev-arm64`, `aprobado-dispositivo` y `dispositivo/` | 0.60 |
| `app/pruebas/mupdf_ios.sh` | `instalar_mupdf_ios.sh` con un Mac simulado: 20 casos (32 desde la 0.61, con los del iPad) (descargar y su suma, fabricar y cuándo otra vez, las dos pruebas y la aprobación, lo que deja, y cada «no») | 0.60 |
| `app/pruebas/ipad.sh` | El guion con un Mac simulado: 36 casos (Xcode, PDFium, compilar, el iPad, los PDF, abrirla, caerse; desde la 0.58.1, Device Hub y la suma de la biblioteca fijada; desde la 0.59, el primer caso mira también lo que dice que hay que probar; desde la 0.60, MuPDF —`instalar_mupdf_ios.sh` de mentira— en cada caso, y los PDF con marcas, que no se pisan) | 0.58 |
| `scripts/instalar_ipad_dispositivo.sh` | La tarea *Instalar la app en el iPad* (§13): Xcode, el iPad (devicectl), PDFium del iPad solo con «s», el equipo, la firma (proyecto de `app/ipad/firma`, perfil, derechos, identidad por su huella), MuPDF del iPad, swiftc como el simulador, `TCEE.app` firmada, instalar, los PDF sin pisar los cambiados, abrirla y traer su registro; registro en `app/.ipad-dispositivo.log` | 0.61 |
| `app/pruebas/ipad_dispositivo.sh` | La tarea con un Mac y un iPad simulados, con estado: 56 casos y 5 comprobaciones fijas (`compilar()` igual que el del simulador, `pdfium.conf`, Info.plist, las plantillas de la firma leídas con un lector propio del formato de Xcode y la tarea de VS Code) | 0.61 |
| `app/ipad/firma/project.pbxproj`, `TCEEFirma.xcscheme`, `Firma.swift` | El proyecto mínimo de Xcode de la firma: una app de un fichero, firma automática, iphoneos, esquema compartido. No se instala: solo da el perfil y los derechos. No es parte de la app (solo se compila `app/ipad/*.swift`) | 0.61 |
| `scripts/visor/prueba_trazos.py` | Lo escrito a mano al guardar (§10b): clase, /NM, color, grosor, opacidad, cada punto en su sitio (páginas giradas, cajas desplazadas o recortadas), al final del fichero, rehacer, borrar y los trazos mal escritos; por Python o, con `--c`, por la herramienta en C; con `--pdfium`, también dibujados | 0.61 |
| `~/.tcee/ipad/dispositivo`, `dispositivo-copias.tsv`, `equipo` (si se pone), `firma/<identificador>.mobileprovision`, `~/.tcee/ipad-dispositivo.log`, `~/.tcee/ipad-dispositivo-fallos.log`, `~/.tcee/pdfium/chromium-8193-ios-device-arm64/` (Mac, fuera de git) | El iPad elegido, las sumas de los PDF puestos, el equipo a la fuerza, el último perfil bueno, el registro de la app traído del iPad, lo que dijo al caerse y PDFium del iPad (con `biblioteca.sha256`) | 0.61 |
| `~/.tcee/ipad/simulador`, `~/.tcee/ipad.log`, `~/.tcee/ipad-salida.log`, `~/.tcee/ipad-fallos.log` y `~/.tcee/pdfium/chromium-8193-ios-simulator-arm64/` (Mac, fuera de git) | El iPad del simulador que se eligió, el registro de la app, lo que dijo al abrirse, lo que dijo al caerse y PDFium del simulador (con `biblioteca.sha256`) | 0.58 |
| `~/.tcee/mupdf-ios/1.26.10/` (Mac, fuera de git) | MuPDF del iPad (§10b, desde la 0.60): las fuentes descargadas y su paquete, `fuente/build/mac-arm64` y `sim-arm64` (solo las dos bibliotecas), `fabricado.txt`, `aprobado` y `simulador/` (`guardar.o`, las dos bibliotecas y `COPYING`, lo que enlaza la app); unos cientos de MB; desde la 0.61, también `build/dev-arm64`, `fabricado-dispositivo.txt`, `fabricado-mac-arm64.txt`, `aprobado-dispositivo` y `dispositivo/` | 0.60 |

**Núcleo del visor** (0.57, F6). Los ficheros de Visor/ que el proyecto del iPad (0.58) usará tal cual, sin AppKit: AlBorde,
Busqueda, Clics, Coordenadas, Copiar, Cupo, Disposicion, Enlaces, GuardarMarcas, LibrosEnDisco, Marcas, Medidas, Motor, Notas,
Recarga, Recorte, Repetidos, Seleccion, Trozos y Vaciado (desde la 0.58, la lista es `app/ipad/nucleo.txt`, que leen
`scripts/visor/sintaxis_swift.py` y `scripts/instalar_ipad.sh`; en la 0.57, `NUCLEO` en `sintaxis_swift.py`), con `app/mac/MuPDF`.
Lo del Mac que les quedaba va en bloques `#if canImport(AppKit)` (las vistas `NSView` del final de `Marcas.swift` —contorno,
asa, marca movida, señal, `ControlesMesa` y `CapaControles`—, `VistaZonaRecorte` y `Recorte.preparar`, con
`NSBitmapImageRep`) o `#if os(macOS)` (la carpeta de `LibrosEnDisco.raizPorDefecto`); en el Mac compilan igual que antes. La
vista del Mac (`VISTA_MAC`): CursorHerramienta, EnlacesVista, GuardarTemas (del Editor), Lectura, LienzoCapas, MesaLectura,
Miniaturas y PruebaFija (vacío). `python3 scripts/visor/sintaxis_swift.py --nucleo` comprueba, fuera de esos bloques y sin
comentarios ni textos: ni AppKit (ni Cocoa, UIKit, SwiftUI, WebKit, PDFKit o QuartzCore), ni NS* que no sean de Foundation, ni
lo que solo tiene macOS, ni tipos declarados solo fuera del núcleo; y que cada fichero de Visor/ esté en una de las dos
listas (un fichero nuevo hay que ponerlo en una). Con los ficheros de la 0.56 da 47 piezas fuera de su sitio; con los de la
0.57, 0. Desde la 0.58 lo compila para el simulador `scripts/instalar_ipad.sh`, con `app/ipad` (§13); aún sin compilar de verdad.

**Ficheros vacíos que hay que borrar** (0.55, F5). En el Mac no se pueden borrar ficheros sin el permiso del usuario (§11,
«En las carpetas conectadas no se puede borrar»; ni `rm` ni lo que borra git), y el traslado no sabe borrar: quedan con un comentario que dice desde cuándo y por qué. El
instalador los compila igual (no tienen código). Cuando se pueda borrar, fuera de git y del Mac:
- `app/mac/Visor/PruebaFija.swift` (la prueba fija; la compilaba la app).
- `app/mac/Pruebas/MedidaApartada.swift` (la medida de la memoria apartada; la compilaban las pruebas).

## 4. Arquitectura e invariantes

Capas, de arriba abajo:
1. `mesa.js`, que habla por el puente con `MesaMac`.
2. Interacción, Marcas y Panel lateral.
3. Vista.
4. Modelo.
5. Motor, que es lo único que habla con PDFium.

Coordenadas sirve a todas las capas. El guardado (`scripts/mesa_guardar.py`, PyMuPDF) va aparte y no cambia. Ficheros
previstos, uno por módulo en `app/mac/Visor/`: `Motor`, `Modelo`, `Vista`, `Interaccion`, `Marcas`, `PanelLateral`.

Invariantes que no se pueden romper:

- **I1.** Solo `Motor` llama a `FPDF_*`, y todas las llamadas van por una `DispatchQueue` serie propia: PDFium no es seguro
  entre hilos. Nunca se hace `sync` a esa cola desde ella misma ni desde el hilo principal en caminos de dibujo. Los
  mosaicos que se quedan fuera de pantalla se cancelan con un contador de generación.
- **I2.** `app/mac/Visor/*` no depende de `TCEE.swift`, porque las pruebas lo compilan sin él. Lo que necesite de la app
  (registro, ajustes) entra por parámetros o protocolos. Los nombres deben ser únicos en el módulo: comprobar con grep en
  `TCEE.swift` antes de crear un tipo.
- **I3.** Selecciones y marcas se guardan en espacio PDF y solo se convierten con `GeometriaPagina`.
- **I4.** El contrato del puente (§6) no cambia: `mesa.js` y `app/pruebas/ver_mesa.js` deben seguir valiendo sin tocarlos.
  Desde la 0.55 (F5), todas las órdenes van al visor propio; `mesaReiniciar` sigue admitiendo `{motor, lienzo}` y contesta lo
  que se usa de verdad.
- **I5.** `MesaMac` hablará con un protocolo común a los dos motores; el interruptor de Ajustes solo elige cuál se crea (F2).
  Desde la 0.55 no hay dos motores: `MesaMac` se queda con lo que no es del visor y el puente habla con `MesaLectura`.
- **I6.** No se escribe en los PDF del usuario salvo con `mesa_guardar.py` y su visto bueno (`GUARDA_EN_PDF` sigue en false).
  Las pruebas de guardado se hacen sobre copias.
- **I7.** Cada versión deja al día §1 y §12 de este fichero, `APP.md` §21, `CONTEXTO.md` y el Plan (registro y estado de las
  fases).
- **I8** (0.16). `app/mac/Visor/*` compila con y sin el módulo `CPDFium`: todo lo que use PDFium va dentro de
  `#if canImport(CPDFium)`, con su otra rama, y lo que se pueda probar sin PDFium va fuera (como `MotorPDFium.tinta`).
  `MotorPDFium.disponible` dice cuál se fabricó. Desde la 0.55, sin PDFium la Mesa no abre PDF (ya no hay visor de Apple
  de reserva) y lo dice (`sin-pdfium`). Cada método público tiene una sola firma, con las dos ramas dentro del cuerpo
  (desde la 0.17), para que las dos fabricaciones compilen la misma interfaz.
- **I10** (0.19, memoria). Solo `DocumentoPDFium` guarda punteros de PDFium: el documento y las páginas abiertas de R5
  (`mantenerAbiertas`), y solo se usan en la cola. Reciclar, vaciar o cerrar cierra las páginas antes que el documento; el
  reciclado abre el nuevo antes de cerrar el viejo, y si no puede, sigue con el viejo y no lo vuelve a intentar.
- **I11** (0.19). `MesaLectura`, su cupo y sus pestañas, solo en el hilo principal; los documentos, solo en la cola (I9). Lo
  único que comparten los dos hilos es `ConjuntoSeguro` (qué imágenes siguen haciendo falta), con cerrojo. Cada trabajo de
  dibujo vuelve al hilo principal con `DispatchQueue.main.async`.
- **I12** (0.19.1, nitidez; corregida en la 0.19.2). La imagen buena de cada página se pinta píxel a píxel: lo desplazado
  (`ClipCentrado`), el sitio de la vista en la ventana (`MesaLectura.marco`) y la esquina de cada página (`Encaje.sitio`,
  calculada en los píxeles del contexto con `convertToDeviceSpace`, nunca con `ctm`, §11) caen en píxeles enteros, y esa
  imagen se pinta con el tamaño de sus píxeles y `interpolationQuality = .none`. Solo se estira, suavizada,
  la de otra escala mientras llega la buena y la que pasa de ladoMaximo. Las imágenes del motor llevan
  `shouldInterpolate: true`: el suavizado lo decide quien pinta. Lo que se añada al lienzo (selección, marcas: F3, F4) se
  encaja igual o se pinta encima sin mover las páginas; lo que cambie el sitio de una página invalida su marco con 3 puntos
  de más (el borde y el píxel que puede pasar el sitio encajado).
- **I13** (0.48.1; desde la 0.49, todas las marcas de texto; desde la 0.51, también las notas y los cuadros de texto
  cambiados). Los resaltados, subrayados y tachados no los dibuja PDFium: al
  cargar cada página, `AnotacionesPDFium.homogeneizar` los esconde (el bit Hidden de /F, solo en la memoria del
  FPDF_DOCUMENT; se rehace tras reciclar) y guarda lo que pinta la Mesa (`MarcaPintada`: los del PDF y los del diario), y
  todo lo que dibuje una página con `FPDF_RenderPageBitmap` llama justo después a `pintarMarcas` con el mismo mapa, origen
  y tamaño. Una manera nueva de dibujar una página que no lo haga la sacaría sin sus marcas de texto. Desde la 0.51, igual
  todas las notas (el icono de la Mesa) y los cuadros de texto del diario o sobre los que se escribe (su letra); los
  cuadros del PDF sin tocar los sigue dibujando PDFium. Lo que se arrastra no se pinta (`DiarioMarcas.ocultas`): lo
  enseña `VistaMarcaMovida`, con el mismo dibujo (`PintorMarcas.dibujar`).
- **I14** (0.49). Las marcas sin guardar están en el diario de la pestaña (`Pestana.diario`, `DiarioMarcas`), que sigue al
  vaciarla (R3), y su `DocumentoPDFium` tiene una copia (`ponerDiario`), que sigue al reciclarlo (R2): se le da al
  reabrirlo, antes de dibujar nada, y con cada cambio, en la cola del motor y antes de lo que se pida después. Una página
  cuyo dibujo cambia sube de versión (`versionMarcas`: lo dibujado antes no se pone) y no usa sus pequeñas del disco, que
  están como en el fichero. Las anotaciones se reconocen por el id que tenían la primera vez (`Primera`): PDFium cambia el
  /Rect de algunas al dibujarlas.
- **I15** (0.50; desde la 0.60.2, en el mismo PDF). El visor propio guarda en el fichero que se abrió, como Acrobat, pero nunca
  lo deja a medias: la herramienta o `mesa_guardar.py` escriben en una copia de trabajo en la carpeta de sustituir de su
  disco (`GuardarMarcas.copiaDeTrabajo`), que solo si sale bien, parece un PDF entero («%PDF-» al principio y «%%EOF» al
  final) y el fichero no ha cambiado fuera mientras tanto, lo sustituye de una vez (`GuardarMarcas.sustituir`, con
  `replaceItemAt`, que conserva sus fechas, permisos y etiquetas); si no, el PDF no se toca y lo sin guardar sigue en el
  diario. Después, `pasarA` en el mismo fichero. De la 0.50 a la 0.60.1, de prueba, se guardaba en una copia «(copia Mesa)»
  junto al original (el usuario, 24/12/2026: «que se guarde directamente sobre el original ahora»); las copias que quedaban
  van a la Papelera al instalar la 0.60.2 (`scripts/papelera_copias_mesa.sh`, una vez).
- **I16** (0.54). Lo que otro programa cambia en el fichero de una pestaña nunca se lleva lo sin guardar: al recargarla (y al
  reabrir una vaciada cuyo fichero cambió, y al leer lo guardado si ya había cambiado fuera) el diario vuelve a ponerse
  encima del fichero de ahora (`Recarga.fusionar`: marca a marca, gana la Mesa) y la página hace lo mismo con sus marcas
  (`recargadas`, con `soloComentario`). Lo que escribe la propia Mesa no cuenta como cambio de fuera: tras guardar, su firma
  es la conocida (`pasarA`). Nunca se recarga a medio gesto, mientras se guarda, se reabre o ya se recarga, ni un fichero
  que no parece completo; el documento de antes se cierra solo cuando el de ahora ya está abierto.
- **I9** (0.17). Un `DocumentoPDFium` solo se usa en la cola del motor: dentro de `MotorPDFium.en` (lo normal en la app),
  de `esperando` (pruebas) o del `listo` de `abrir`; cada método lo vigila con `dispatchPrecondition`. Se cierra con
  `cerrar()` o, si nadie lo hizo, al soltarlo: el `deinit` manda el cierre a la cola. El motor es uno solo
  (`MotorPDFium.compartido`, `init` privado). Hasta F2, ningún método guarda páginas; desde F2, las reglas de memoria
  (§9, «Memoria», R5) y su invariante.

## 5. Coordenadas (implementado en 0.14)

| Sistema | Definición |
| --- | --- |
| Espacio PDF | Puntos; origen abajo a la izquierda; y hacia arriba; sin girar. Es el de las cajas del puente, las anotaciones y `FPDFText_GetCharBox` |
| Página vista | Puntos; origen arriba a la izquierda; caja efectiva recortada y girada por `/Rotate` |
| Dispositivo | Página vista × escala + origen (`FPDF_PageToDevice` con `rotate = 0`) |
| Vista nativa / web | `VistaMesa.isFlipped = true` (origen arriba a la izquierda, en puntos); CSS px del hueco (`mesaMarco`), 1:1 con la vista nativa |

Caja efectiva (x0, y0, x1, y1) = `FPDF_GetPageBoundingBox` = CropBox ∩ MediaBox (la MediaBox si no hay CropBox). Paso al
espacio de la página vista (u, v):

| Giro | u | v | Tamaño visto |
| --- | --- | --- | --- |
| 0 | x − x0 | y1 − y | w × h |
| 90 | y − y0 | x − x0 | h × w |
| 180 | x1 − x | y − y0 | w × h |
| 270 | y1 − y | x1 − x | h × w |

Hechos comprobados con PDFium 159.0.8149.0 (`casos_coordenadas.py`, 8/12/2026):
- Las fórmulas coinciden en 224 casos directos (4 cajas, entre ellas una con origen negativo y una CropBox dentro de una
  MediaBox desplazada; 4 giros; 2 dispositivos; 7 puntos, uno fuera de la caja), 96 inversos y 32 recuadros.
- `FPDF_GetPageWidthF/HeightF` dan el tamaño visto, con ancho y alto cruzados en 90° y 270°.
- `FPDF_PageToDevice` ya aplica el `/Rotate` de la página (su parámetro `rotate` es un giro añadido; aquí siempre 0) y
  redondea a entero hacia arriba en el medio (102,5 → 103).
- `FPDF_DeviceToPage` devuelve dobles calculados en float32 (error del orden de 1e-4).
- `/Rotate` se normaliza como `(v / 90) % 4` con división hacia cero y +4 si sale negativo: −90 → 270, 45 → 0, −45 → 0,
  450 → 90, −270 → 90, 271 → 270. Comprobado con un PDF escrito a mano.

Si cambia una fórmula, se cambia en `Coordenadas.swift` y en `casos_coordenadas.py` (funciones `a_vista`, `a_pdf`,
`normalizar`), y se regeneran los casos.

## 6. Contrato del puente

Sacado del código de la 0.13 y comprobado con un script contra el código el 8/12/2026: 21 órdenes (`case "mesa…"` en
`Puente`) y 10 avisos (`"tipo":` en `MesaMac`), sin sobrantes ni faltantes. La página llama a
`window.Nativo.pedir(orden, datos)` y recibe `{ok: true, …}` o `{ok: false, codigo, error}`. Los avisos llegan por
`MesaMac.avisar` a `evento(e)` de `mesa.js`.

Las posiciones van de dos formas:
- **caja**: `{pagina (desde 1), x, y, ancho, alto}` en espacio PDF, redondeadas a 0,01.
- **pantalla**: `{x, y, ancho, alto}` en puntos de la vista nativa, con origen arriba a la izquierda.

| Orden | Datos | Respuesta |
| --- | --- | --- |
| `mesaAbrir` | `{ruta}` o `{datos}` | `{doc, ruta, titulo, conTexto, paginas, indice, marcas}` |
| `mesaMostrar` | `{doc}` (0: ninguno) | `{pagina, paginas}` |
| `mesaCerrar` | `{doc}` | — |
| `mesaMarco` | `{x, y, ancho, alto, visible, activa, debajo, lado}` | — |
| `mesaIr` | `{pagina[, x, y, ancho, alto]}` | `{escala, pantalla}` si lleva zona |
| `mesaBuscar` | `{texto}` (vacío: limpia) | `{n, i}` |
| `mesaSiguiente` | `{paso}` (±1) | `{n, i}` |
| `mesaDesplazar` | `{como}`: abajo, arriba, bajarPantalla, subirPantalla, inicio, fin, paginaSiguiente, paginaAnterior | — |
| `mesaZoom` | `{como}`: mas, menos, ajustar | — |
| `mesaCopiar` | — | `{n}` (desde la 0.44, también con el visor de prueba, al acabar de copiar) |
| `mesaReiniciar` | — (la página se recargó) | — |
| `mesaElegir` | — (panel de abrir) | `{rutas}` |
| `mesaMarcar` | `{doc, marca: {id, tipo, color, lineas: [caja], comentario, texto, tamano}}` | `{lineas}` |
| `mesaQuitarMarca` | `{doc, marca}` | — |
| `mesaOcultarMarca` | `{doc, marca, ocultar}` | — |
| `mesaMenu` | `{mostrar, botones, ancla, modo, color}` | — |
| `mesaHerramienta` | `{herramienta, modo, color}` | — |
| `mesaSeleccion` | — (quita la selección) | — |
| `mesaRecortar` | `{doc, pagina, x, y, ancho, alto}` (imagen al portapapeles) | — |
| `mesaPortapapeles` | `{texto}` | — |
| `mesaGuardar` | `{doc, poner: [marca], quitar: [id]}` | Lo que devuelve `mesa_guardar.py` |
| `mesaRestaurarMarca` | `{doc, marca}` (0.52: la marca, como en el fichero) | `{lineas}` |
| `mesaDestacar` | `{doc, marca, pagina, x, y, ancho, alto}` (0.52: lo deshecho, a la vista) | `{ido}` |
| `mesaHistorial` | `{activo, deshacer, rehacer}` (0.52: para Edición › Deshacer y Rehacer) | — |

**Desde la 0.19**, `mesaReiniciar` lleva `{motor: "apple" | "pdfium"}` (Ajustes › Mesa, guardado en la página como
`tcee.mesaMotor`) y contesta además `{motor}` (el que usa: `apple` si la app se fabricó sin PDFium, con `aviso`). La
0.32 añadió `{letras: "negras" | "pdfium"}` (Ajustes › Mesa › Letras, `tcee.mesaLetras`); la 0.33 lo quitó con las
letras más negras (§2): vuelve a ser solo `{motor}`, y `tcee.mesaLetras`, si quedó en la página, no se lee. La 0.37
añade `{lienzo: "ahora" | "capas"}` (Ajustes › Mesa › Lienzo, `tcee.mesaLienzo`; por defecto, `ahora` hasta la 0.38 y
`capas` desde la 0.39, en la página y en el puente: sin `lienzo`, por capas) y la respuesta lo repite (`lienzo`); el
puente llama a `MesaLectura.ponerLienzo` antes de `reiniciar`. Con
`pdfium`, el puente manda a `MesaLectura`: `mesaAbrir` (`marcas` vacía), `mesaMostrar`, `mesaCerrar`, `mesaMarco` (desde la
0.28, también con el lado: las miniaturas), `mesaIr` (va a la página; la zona se ignora y no contesta `escala` ni
`pantalla`), `mesaDesplazar`, `mesaZoom`, desde la 0.29 `mesaBuscar` (contesta al acabar de recorrer el documento, que en un
libro largo es uno o dos segundos: la página espera hasta 120 s y dice «Buscando…») y `mesaSiguiente`, y el aviso `pagina` (y
`soltar`). `mesaMarcar`, `mesaQuitarMarca`, `mesaOcultarMarca`, `mesaRecortar` y `mesaGuardar` contestan `{ok: false,
codigo: "motor", error}`; `mesaCopiar` (`n: 0`), `mesaMenu`, `mesaHerramienta` y `mesaSeleccion` contestan `ok` sin hacer
nada. Desde la 0.40 (F3), con algo seleccionado en el visor de prueba, `mesaCopiar` contesta `{ok: false, codigo: "motor",
error}` («Copiar lo seleccionado aún no está…»; sin nada, `{n: 0}` como antes) y `mesaSeleccion` quita lo seleccionado; el
aviso `seleccion` no se manda (llega con F4, con el menú y las marcas). `mesaElegir` y
`mesaPortapapeles` no dependen del visor. Siguen siendo 21 órdenes y 10 avisos (22 órdenes desde la 0.47, con `mesaVolver`: volver y adelante en el historial de saltos). Desde la 0.44, `mesaCopiar` copia lo
seleccionado en el visor de prueba (`MesaLectura.copiar(listo:)`, Copiar.swift) y contesta `{n}` al acabar.

| Aviso | Datos |
| --- | --- |
| `pagina` | `{doc, pagina, paginas}` |
| `soltar` | `{rutas}` |
| `seleccion` | `{doc, texto (≤ 20 000), lineas: [caja], zona, ancla: caja, pantalla}` o `{doc, vacia: true}` |
| `menu` | `{accion, …}` |
| `herramienta` | `{boton, modo, color}` |
| `marcaPulsada` | `{doc, marca, escala, pantalla, caja, pantallaMarca, doble}` |
| `clicTexto` | `{doc, pagina, x, y, escala, pantalla}` (x e y en espacio PDF) |
| `clicNota` | `{doc, pagina, x, y, pantalla}` |
| `marcaMovida` | `{doc, marca, caja, ancho}` |
| `recortado` | `{doc, ok}` |
| `marcas` | `{doc, marcas: [como en mesaAbrir]}` (0.48, solo el visor propio: las marcas que ya trae el PDF, leídas después de abrirlo; la página las une a las suyas sin repetir ids). Desde la 0.54, tras recargar, además `{recarga: true, soloComentario: [id]}`: la página las cambia por las suyas, salvo las que siguen sin guardar |
| `recargado` | `{doc, paginas, antes, sinGuardar, choques, perdidas}` (0.54, solo el visor propio: el PDF cambiado por otro programa, recargado; la página lo dice en la línea de estado) |

Desde la 0.48 (F4), con el visor propio: `mesaAbrir` contesta `marcas: []` y las marcas llegan con el aviso `marcas`;
`mesaMenu` y `mesaHerramienta` ponen el menú y la paleta (`ControlesDeLaMesa`); `mesaIr` con recuadro contesta
`{escala, pantalla}`; `mesaSeleccion` quita también el menú y la marca elegida; y el visor manda `seleccion` (con el texto
de la regla de copiar y los renglones de todas las páginas), `marcaPulsada`, `herramienta` y `menu`. Siguen sin estar
`mesaMarcar`, `mesaQuitarMarca`, `mesaOcultarMarca`, `mesaRecortar` y `mesaGuardar` (contestan «aún no está»). I4: el
contrato se amplía (un aviso más: 11) sin cambiar lo que había.

Desde la 0.49, con el visor propio, `mesaMarcar` pone una marca en el diario de la pestaña y la pinta (resaltado, mensaje,
subrayado o tachado, nuevo o del PDF; de una nota del PDF o de una marca de otro programa, `tipo` «otra», solo su
comentario) y contesta `{lineas}`: las de un resaltado, sus franjas (las que pinta la Mesa); las de los demás, las pedidas.
Una nota o un cuadro de texto nuevos, o escribir en uno, contestan «aún no está» (la 0.51). `mesaQuitarMarca` borra
cualquier marca: una nueva sale del diario; una del PDF queda borrada en él. Siguen sin estar `mesaOcultarMarca`,
`mesaRecortar` y `mesaGuardar`. El contrato no cambia (I4).

Desde la 0.50, con el visor propio, `marcaPulsada` trae además `punto` {pagina, x, y}, el punto pulsado en el espacio del PDF
(la página ancla ahí el menú; el visor de Apple no lo manda). `mesaGuardar` {doc, poner, quitar} guarda en la copia «(copia
Mesa)» (I15) y contesta lo de `mesa_guardar.py` {incremental, puestas, quitadas} y además {ruta, titulo, copia}: el fichero
donde se guardó, su nombre sin «.pdf» y si se hizo la copia ahora; errores nuevos: `guardando` (ya se está guardando esa
pestaña) y `copia` (no se pudo copiar el original). Lo que ya había no cambia (I4). Desde la 0.60.2, en el mismo PDF: `ruta`
y `titulo` son los del fichero de la pestaña y `copia`, siempre false; `copia` (el error) dice que no se pudo preparar la copia
de trabajo, y hay dos más: `cambiado` (otro programa cambió el PDF mientras se guardaba: no se pisa) y `sustituir` (lo
guardado no parecía entero o no se pudo poner en su sitio). En todos, el PDF no se ha tocado.

Desde la 0.50.1, la envoltura llama también ella a la página, sin `Nativo.pedir`, antes de salir de la app, de cerrar su
ventana o de recargarla (`Delegado.preguntarAntesDe`, TCEE.swift): `window.PantallaMesa.hayCambios()`, síncrona, con
`evaluateJavaScript` y 3 s como mucho (true: hay marcas sin guardar que se perderían; solo cuando ⌘S guarda, el visor
propio), y, si es true, `window.PantallaMesa.antesDeSalir(motivo)` (motivo `salir` | `recargar`), con `callAsyncJavaScript`
en el mundo de la página y sin límite de tiempo: una promesa que acaba en true (se sigue: todo guardado o descartado) o false
(Cancelar, o un guardado que falló). Si la página no contesta, falla o no devuelve un booleano, pregunta la app. Para ponerse
a la vista desde otra sección, la Mesa usa `window.App.ir(seccion)` (app.js). Mientras pregunta, la página usa las órdenes de
siempre (`mesaMostrar`, `mesaGuardar`, `mesaMarco`). Las órdenes y los avisos no cambian (I4).

Desde la 0.51, con el visor propio, `mesaMarcar` hace también notas y cuadros de texto: de una nota nueva, `lineas` trae el
punto del clic (ancho y alto 0) y contesta su recuadro de 20 × 20; de un cuadro, la esquina de arriba a la izquierda de su
primer renglón (con su ancho, si es de 20 puntos o más), `texto` y `tamano`, y contesta el recuadro medido; de una nota que
ya estaba, su comentario. `mesaOcultarMarca` {doc, marca, ocultar} deja de pintar una marca, o la vuelve a pintar. Avisos que
ya mandaba el de Apple y ahora también el propio: `clicNota` {doc, pagina, x, y, pantalla}, `clicTexto` {doc, pagina, x, y,
escala, pantalla} y `marcaMovida` {doc, marca, caja, ancho}. El contrato no cambia (I4).

Desde la 0.52 (deshacer y rehacer; §7b, «Deshacer y rehacer (0.52)»), tres órdenes más (25), solo con el visor propio; con
el de Apple contestan `{ok: false, codigo: "motor", error}`, salvo `mesaHistorial`, que cualquiera guarda:
`mesaRestaurarMarca` {doc, marca} saca la marca del diario, de modo que vuelve a estar como en el fichero (cambiada, con
otro comentario o borrada), y contesta sus renglones; error `marca` si no está en el fichero. `mesaDestacar` {doc, marca,
pagina, x, y, ancho, alto} lleva el documento a la zona si no se ve entera (como `mesaIr` con recuadro) y, si la marca
está, le pone el contorno 1,5 s; contesta {ido} (si se ha movido), y nada si la pestaña no es la que se ve. `mesaHistorial`
{activo, deshacer, rehacer}: si ⌘Z es ahora de la Mesa y el nombre de los pasos que se desharían y reharían (vacío,
ninguno); lo manda la página solo cuando cambia, y `mesaReiniciar` lo vacía. `mesaMarcar` de una nota que ya estaba la
mueve al primer renglón que manda la página si es otro (antes, solo su comentario), y de una nota o una marca de otro
programa del fichero borrada en el diario la vuelve a poner. Además, la envoltura llama a la página, como en la 0.50.1:
`window.PantallaMesa.deshacer()` y `rehacer()`, síncronas, con `evaluateJavaScript` (Edición › Deshacer y Rehacer, con
el ratón): true si lo hace la Mesa; si no, la envoltura manda `undo:` o `redo:` por la cadena de respuesta. Lo que había
no cambia (I4).

Desde la 0.53, con el visor propio, `mesaRecortar` {doc, pagina, x, y, ancho, alto} (la zona en el espacio del PDF) recorta
de verdad: contesta `{ok: true}` cuando la imagen ya está en el portapapeles (después de dibujarla en la cola del motor; antes
contestaba «aún no está»), o los errores de MesaMac: `zona` (no sabe qué zona) e `imagen` (no ha podido: fuera de la página,
de menos de 2 puntos o de más de 40 Mpx). Con la herramienta Recortar, el visor manda el aviso `recortado` {doc, ok}, que ya
mandaba el de Apple. Las órdenes y los avisos no cambian (I4).

Desde la 0.54, con el visor propio, un aviso más (`recargado`) y dos datos más en `marcas`, cuando otro programa cambia el
PDF de una pestaña y el visor lo recarga (§7b, «Recargar (0.54)»): primero, si cambiaron las páginas, `pagina` {doc, pagina,
paginas}; si había algo seleccionado en ella, `seleccion` {doc, vacia: true}; después, leídas sus marcas, `marcas` {doc,
marcas, recarga: true, soloComentario}, con las del fichero de ahora y las que siguen sin guardar con solo otro comentario
(su dibujo, el de ahora), y `recargado` {doc, paginas, antes, sinGuardar, choques, perdidas}: las páginas de ahora y de
antes, cuántas marcas siguen sin guardar, cuántas cambiadas también fuera se quedan como en la Mesa y cuántos comentarios se
pierden. También llegan así al reabrir una pestaña vaciada cuyo fichero cambió, y al guardar si ya había cambiado fuera
sin recargar. La tarjeta del recorte ya no depende del portapapeles. Lo que había no cambia (I4).

## 7. Selección

**Regla v0** (la de `seleccion.py`; desde la 0.40, también la de la app: `Visor/Seleccion.swift`, con su copia en Python,
`scripts/visor/seleccion_regla.py`, que usa `seleccion.py`):
- El punto se resuelve con `FPDFText_GetCharIndexAtPos` y tolerancias de 5, 10 y 20 pt; si no hay letra, la más cercana
  que no sea blanco (distancia al recuadro). Desde la 0.40, sin preguntar a PDFium: `Seleccion.letraEn` hace lo mismo que
  `CPDF_TextPage::GetIndexAtPos` (la primera letra cuya caja contiene el punto; si ninguna, de las de caja ampliada media
  tolerancia por cada lado, la de menor suma de distancias a sus bordes, la primera si empatan; todo en `Float`, como
  PDFium). La copia en Python dio lo mismo que PDFium en 45 900 puntos de 10 PDF del corpus (11/12/2026); en el Mac lo
  comprueban las pruebas al instalar (los puntos de `CasosMotor.swift` y una rejilla del PDF de prueba) y el corpus.
- La selección es el intervalo de índices entre los dos puntos, en cualquier sentido y entre páginas (fin de una página +
  páginas enteras + principio de la otra, unidas con `\n`).
- Se dibujaba con `FPDFText_CountRects` y `FPDFText_GetRect`; desde la 0.40, con `Seleccion.cajas` (abajo, «Huecos al
  pintar»), y `seleccion.py --ver` dibuja eso.
- Al comparar se juntan los blancos y se quita la marca de guion. El texto de las letras con el guion como U+FFFE y la
  letra 0 como U+0000 es el mismo que da `FPDFText_GetText` (240 tramos al azar del corpus, 11/12/2026).

**Huecos al pintar** (0.40; decisión 2 de F3). `Seleccion.cajas`: las letras que no son blancos ni generadas, por renglones
(una letra sigue el renglón si su caja holgada se solapa con la del renglón como en la búsqueda, `Busqueda.mismoRenglon`),
y cada renglón partido donde el hueco entre dos letras seguidas, medido con sus cajas de dibujo a lo largo del renglón,
pasa del límite; cada trozo, la unión de las cajas holgadas de sus letras. Límite: 1 vez el alto holgado mediano del renglón
si en el hueco hay un espacio generado o ninguno; 3 veces si hay un espacio de verdad del PDF. Medido en el corpus con la
8193 en la nube (11/12/2026), huecos en veces ese alto:
- Prosa justificada con espacios generados: hasta 0,75 en el KOF y 0,84 en JIE (columnas estrechas); un renglón
  estirado tiene todos sus huecos parecidos (JIE p. 3: 0,83 de mediana). Con espacios de verdad, hasta 1,1 en las notas al
  pie del BdE y hasta 2 en el escaneado de 1981, escrito a máquina.
- Tablas: columnas a 0,82 (tabla 6 del KOF, la más estrecha), 1,0–1,34 (tabla 4) y más; facturas, casi todas por encima de
  1,1. Los objetos de texto de PDFium no ayudan a separarlas: en las tablas del KOF la fila entera es un solo objeto.
- Renglones partidos (prosa: KOF pp. 18, 21 y 23; BdE SMI pp. 5–11; escaneado pp. 1–5): con 0,65 para todo, 15 de 118, 33
  de 185 y 117 de 134; con la regla de la 0.40, 3 (las cabeceras: número de página y título), 7 (números de apartado y el
  pie «BANCO DE ESPAÑA · N · DOCUMENTO OCASIONAL») y 5 (la cabecera de dos autores y una línea mal reconocida). En las
  tablas parte casi lo mismo que 0,65 (tabla 1: 90 frente a 90; tabla 6: 113 frente a 116), salvo las columnas de menos de
  un alto, que quedan juntas.
- pdfrx 2.4.5 (`pdf_text_formatter.dart`, leído el 11/12/2026, sin copiar código): no parte; estira el espacio generado
  como mucho 0,25 veces el alto del renglón (el de verdad, 1,5) y deja el resto del hueco sin pintar. Con espacios
  generados en la prosa, eso deja cortes entre casi todas las palabras (en el KOF, el 90 % de esos huecos pasa de 0,3).
- Desde la 0.41, los trozos salen de los renglones enteros de la página, una vez (`Seleccion.trozos`), y de cada uno se
  pinta lo que cae en el tramo (`Seleccion.pagina`). En la 0.40 se calculaban con el tramo, y en 50 de 1440 tramos al azar
  del corpus salía distinto (en fórmulas, donde los renglones se juntan por sus cajas, y en renglones en el límite: la
  mediana de un trozo de renglón no es la del renglón); con el PDF de prueba, igual en los 1169 tramos.

Aciertos de la regla v0 con el corpus (8/12/2026, 23/23): filas, celdas y cabeceras de varios renglones de las facturas
(también hacia atrás), teléfonos como texto, notas al pie del BdE, una letra griega de un tema, entre páginas, páginas
giradas 90° y 270°, dos columnas, la palabra partida con guion y el texto reconocido de un escaneado.

**Decisiones de F3** (11/12/2026; pestaña «F3: decisiones» del Plan, con imágenes de sus PDF y fuentes; se borra al
acabar, §1):
- Decidido (14:58): (1) tablas sin tecla: arrastrar en vertical dentro de una columna coge solo esa columna; si cruza
  columnas, filas enteras («Me gusta la idea, más natural»); (2) la selección se pinta partida en los huecos grandes,
  como pdfrx 2.4.5; el usuario añade que, como en Acrobat, la distancia marca columnas aunque no haya rayas y debe
  respetarse al copiar: propuesto un tabulador entre partes separadas por un hueco grande (por confirmar); (3) al copiar,
  los renglones de un párrafo se juntan y la palabra partida a final de renglón se une sin guion (`LetraPDF.guion`,
  `FPDFText_IsHyphen`; riesgo: guiones de verdad a final de renglón, «well-known»).
- Decidido después (15:34): (1) aplazado: «por ahora nos da igual copiar tablas tal y como están. Lo podemos dejar
  apuntado para más adelante»; el tabulador al copiar de (2), aplazado con ello; (4) descartado: «olvidamos
  completamente esta funcionalidad, precisamente nosotros tenemos una herramienta de selección alternativa, que ya copia
  al portapapeles el área identificada» (Recortar): en F3 no hay recuadro ni con ⌥, y en las páginas sin texto (De
  Grauwe, pp. 215–257) Seleccionar y Resaltar no harán nada hasta el OCR (fase 7); (5) acordada la C: «Me parece
  razonable, acordado». Nueva (6), por decidir: arrastrar en vertical fuera de las tablas sin coger todo seguido. En su
  artículo a dos columnas PDFium da el texto columna a columna (p. 2: 43 renglones de la izquierda y después 40 de la
  derecha) y la regla v0 ya se queda en la columna; el problema sale cuando el PDF guarda partes lado a lado fila a fila
  (en su corpus, solo tablas, fórmulas y rótulos de gráficos). Propuesta: la regla de columnas de la (1), sin tecla
  (arrastre que baja sin cruzar un hueco grande: solo las columnas por las que pasa; si cruza, el orden del texto),
  probada en la tabla 1 del KOF (p. 3, de «Financial Globalisation, de facto» a «17.2»). Otros: Acrobat, Alt para una
  columna (y le confunden los guiones en patentes a dos columnas); Vista Previa, dentro de la columna y ⌥; Zotero
  (pdf.js), quejas de selecciones que cruzan columnas y columnas guardadas al revés; Evince, fallo 325189 desde 2005.
- Cerrado (15:41): (6) acordada: «Genial. Me parece muy buena implementación, acabo de verlo»; la regla de columnas
  vale para todo, tablas incluidas (el usuario adjuntó las imágenes de columna, huecos y arrastre vertical: «se alinean
  perfectamente con lo que estoy diciendo»); la consecuencia de quitar el recuadro, aceptada («Sin problema»); (5)
  «Bien». Todas las decisiones de F3 tomadas: la pestaña «F3: decisiones» se borra (encargo del §1) y lo decidido queda
  aquí y en «Decisiones abiertas» de la pestaña «Visor propio» del Plan.
- Por decidir (hasta las 15:34): (4) el recuadro (explicado: qué es, por qué sale hoy, para qué sirve, implicaciones; propuesta: solo sin
  letra a menos de un renglón, ⌥ lo fuerza, siempre en páginas sin texto hasta el OCR); (5) cabeceras, números de
  página y notas al pie al copiar entre páginas: opciones A (todo), B (solo artefactos etiquetados), C (B y detección
  propia prudente: solo entre páginas, franjas de arriba y abajo, repetido en páginas vecinas o alternas salvo números,
  lo quitado sin pintar, dentro si la selección empieza o acaba en ello, ajuste para copiarlo todo), D (modelo de IA,
  descartado para el visor); recomendada C, con las notas al pie al final de lo copiado.
- Otros (investigación del 11/12): Vista Previa, columna con ⌥ y Selección rectangular (imagen); Okular, Selección de
  área (copiar, leer, guardar imagen) y de tabla (rectángulo + divisiones); Zotero, Seleccionar área (anotación con
  imagen) y guiones de final de renglón quitados al resaltar; MuPDF, opción `dehyphenate`; pdf_oxide, une si la palabra
  resultante es corriente. Cabeceras: PDF/UA (artefactos de paginación, art. 7.8), Unstructured rápido (5 % de arriba y
  abajo), pdf2md (10 % y repetición en ≥ 3 páginas), asociación de páginas (Lin, HP 2002: comparar con las vecinas;
  falla si sale pocas veces), GROBID (modelo: headnote, footnote, page), Docling (capa `furniture`, fuera al exportar),
  MinerU (`abandon`: cabeceras, pies, números y notas), PyMuPDF4LLM (`header=False`, `footer=False`).
- Medido en su corpus con el PDFium de la app (chromium/8193, en la nube): ninguno de `kof-tablas`, `dos-columnas-jie`,
  `bde-swaps` y `tema-3A43` está etiquetado ni marca artefactos (0 de 81 404, 61 908, 60 840 y 50 207 letras); las
  revistas alternan dos cabeceras con el número dentro (KOF: «# Gygli S. et al.» 16 páginas, «The KOF Globalisation Index
  – revisited #» 15); el BdE lleva el número en el pie («BANCO DE ESPAÑA # DOCUMENTO OCASIONAL N.º #», 23 páginas) y
  «Gráfico #» sale arriba en 3 páginas (falso positivo si se cambian los números por #); el tema, solo el número abajo.
  Tabla 6 del KOF (p. 27): huecos entre palabras ~2,5 pt (espacios generados), entre columnas 7,4–49,2 pt; partir donde
  el hueco pase de 0,65 veces la altura holgada de la letra (`FPDFText_GetLooseCharBox`; `FPDFText_GetFontSize` da 1 en
  ese PDF, escalado por la matriz) separa bien las columnas de esa tabla (en la 0.40, con todo el corpus, partía también
  la prosa justificada: 1 y 3 veces, arriba, «Huecos al pintar»). El orden del texto de PDFium no es de arriba
  abajo (la cabecera sale después del cuerpo): para cabeceras y pies, por posición. Ejemplo de párrafo partido por la
  cabecera: KOF pp. 8–9 («…propose to include variables that» / cabecera «… revisited 551» / «indicate a country’s…»).

**Regla de columnas** (0.41; decisión 6 de F3, acordada el 11/12/2026 a las 15:41 y hecha con su visto bueno de las
22:37). Lo acordado: «arrastre que baja sin cruzar un hueco grande: solo las columnas por las que pasa; si cruza, el orden
del texto», para todo, tablas incluidas, sin tecla. Cómo se hizo:
- La franja (`Seleccion.franja(de:trozos:)`): a lo ancho del renglón (x; y en texto girado), de lo que más a la izquierda
  llega del trozo donde empieza lo seleccionado a lo que más a la derecha llega del trozo donde acaba. Una letra que no es
  de ningún trozo (un espacio o un salto generado) cuenta con el trozo siguiente si es donde empieza y con el anterior si
  es donde acaba (`trozoDe`).
- Lo seleccionado de la página (`Seleccion.pagina`): los trozos que tocan el tramo; si alguno de sus renglones tiene trozos
  que tocan la franja y trozos que no (partes lado a lado), fuera los que no la tocan. Tocar: solaparse a lo ancho, con
  los bordes. Sin ese renglón, nada fuera: así no se pierden un título centrado, una fórmula o el final corto de un
  párrafo cuando la franja es estrecha.
- El texto (para copiar, 0.43, y para las pruebas): las letras del tramo menos las de los trozos que quedan fuera
  (`seleccionadas`); con nada fuera, el de `FPDFText_GetText`.
- Cruzar el hueco grande: al pasar de un lado al otro de un hueco entre columnas, la franja crece hasta cubrir los dos
  lados y salen sus filas; de la primera columna a la última, filas enteras, que en una tabla guardada fila a fila es el
  orden del texto. Pasar a otra página es cruzar el hueco que hay entre las dos: entre páginas no hay franja.
- Por qué los trozos enteros y no las letras ni el centro de cada trozo (las imágenes que aprobó salieron de una
  simulación con la franja de la letra de salida a la de llegada y el centro de cada trozo): con las letras, empezar en un
  párrafo y bajar a una tabla cogería trozos de columnas en vez de filas enteras (la decisión 1: si cruza columnas, filas
  enteras); con el centro, las etiquetas largas de una columna de etiquetas de largo distinto se saldrían de la franja; y
  la franja no cambia mientras el ratón se mueve dentro de una celda. Con las tres imágenes, lo mismo.
- Límite conocido: si dos columnas casi se tocan en un renglón, son un trozo y la franja se ensancha: en la cabecera de la
  tabla 6 del KOF, «Interpersonal Informational Cultural» es un trozo, así que bajar desde «Interpersonal» coge las
  columnas (3), (4) y (5).
- Casos (`seleccion.json`, 11/12/2026): `leroy-columna-n` (de «N°» al «1»: «N° 1»), `leroy-etiquetas` (bajando por las
  etiquetas: 6), `leroy-etiquetas-y-valores` (a la derecha: filas, 12), `kof-tabla6-columna` y su `-al-reves` (columna (2):
  «0.0438** (0.0205) −6.186*** (0.884)»), `kof-tabla6-dos-columnas` (en diagonal: columnas (2) y (3), 8) y
  `kof-tabla1-mitad` (la mitad izquierda de la tabla 1, 26); `obramat-tabla-vertical` pasa a la columna de la descripción.

**Desplazar al llegar al borde (0.42): lo que hacen otros** (investigado el 12/12/2026, antes de proponer nada; pidió «y
cada vez más rápido»):
- AppKit: `NSClipView.autoscroll(with:)` desplaza en proporción a lo que el ratón está fuera; con eventos periódicos sigue
  aunque el ratón no se mueva. Solo la distancia, sin aceleración con el tiempo.
- Chromium: al seleccionar, empieza ya dentro de una franja del borde (unos 20 px, según Mozilla en su error 2013721) y
  la velocidad crece desde ahí; su visor de PDF desplaza según lo que el ratón está fuera, como mucho 100 px por vuelta
  del temporizador (`viewport_scroller.ts`).
- Qt (`QAbstractItemView::doAutoScroll`, leído el 12/12, sin copiar código): dentro de un margen de 16 px del borde, cada
  vuelta del temporizador (50 ms) desplaza un poco más que la anterior (+1 px), hasta una página: acelera con el tiempo,
  sin mirar la distancia.
- Raymond Chen (The Old New Thing, enero de 2021): por la distancia es lo común, pero castiga las pantallas pequeñas y las
  ventanas a pantalla completa, donde no queda sitio fuera para el ratón; propone la velocidad con que sale el ratón.
- Firefox: a pantalla completa, la selección dejaba de desplazarse en el borde de abajo (error 644621); una franja
  demasiado sensible desplaza cuando solo se quería seleccionar cerca del borde (error 672181).
- Malacria y otros (CHI 2015): empujar el borde (push-edge) seleccionó hasta un 13 % más rápido que la velocidad por la
  distancia (el modo de Apple), que se pasa más de largo.
- Para la Mesa: la ventana suele ir a pantalla completa en el MacBook Air, así que hace falta empezar dentro de una
  franja del borde y acelerar con el tiempo (lo que pidió); la distancia, como extra.
- Decidido el 12/12/2026 a las 11:02 («me parece bien esa forma de implementación»): franja de unos 20 puntos dentro del
  borde (y fuera), solo si el arrastre va hacia ese borde, cada vez más deprisa mientras siga ahí y más aún si sale
  fuera; la selección sigue creciendo mientras se desplaza; se para al volver el ratón o al soltarlo. Hecho en la 0.42
  (§1; `AlBorde.swift`).
- Probado a mano el 14/12 a las 09:38 (con la 0.43): «Va inmediatamente demasiado deprisa, que vaya más lento al
  principio». Era un error de unidades de la 0.42 (milisegundos contados como segundos), no el diseño; arreglado en la
  0.43.1 sin cambiar los números.

**Por fijar en F3**, con casos nuevos antes de tocar el código:
- Doble clic, triple clic y ⇧ + clic.
- Desplazar al arrastrar fuera del borde (0.42, hecho: arriba, «Desplazar al llegar al borde»).
- Recuadro (propuesta del 9/12, sin depender de ⌥): automático solo si no hay ninguna letra real (ni reconocida) a menos de
  un renglón del punto, como en una figura; en el texto, en sus huecos y en las tablas, siempre selección de texto. ⌥ lo
  fuerza en cualquier sitio, pero no hace falta acordarse.
- Pulsar en el hueco entre renglones o entre columnas.
- Empezar en una nota al pie: el orden de PDFium pone las notas detrás de las dos columnas (`dos-columnas-jie`).
- Números de página y cabeceras dentro de una selección entre páginas: hasta la 0.44 entraban; desde la 0.45, fuera
  («Cabeceras y pies (0.45)», abajo).
- Saltos de renglón al copiar.
- Copiar: el guion de una palabra partida se quita, como en Chrome (sin confirmar). Propuesta del 14/12 abajo, «Copiar
  (0.44): lo que hacen otros y lo medido».

**Copiar (0.44): lo que hacen otros y lo medido** (investigado el 14/12/2026, 22:15–22:40; lo decidido el 11/12, decisión
3 de F3: los renglones de un párrafo, juntos; la palabra partida, unida sin guion; las tablas, tal cual):
- Otros: Vista Previa, Acrobat y Okular dejan un salto en cada renglón (foros de Zotero). Zotero los junta adrede («That's
  by design»), quita el guion de fin de renglón al copiar y al resaltar, y le reprochan que el código salga en una sola
  línea. Chrome (Lei Zhang, 2014, «to match Adobe Reader», `FormatStringWithHyphens`): quita el guion que PDFium marca
  (U+FFFE) y pasa el salto de renglón detrás de la palabra unida. PDF Expert quita los guiones blandos (U+00AD); pdf.js
  normaliza al copiar ligaduras y símbolos especiales (PR 17099). pdfminer.six: dos renglones son del mismo párrafo si
  están cerca, medido en altos de renglón (`line_margin`, 0,5 por defecto).
- Medido en el corpus con el PDFium de la app (nube; `/tmp/medir_copiar`, fuera del repositorio): hueco entre renglones
  seguidos de prosa, en altos: dentro de un párrafo, de −0,4 a 0,5 (KOF 0,3; BdE 0,5; JIE 0,3; tema 0,5; De Grauwe −0,2
  a 0,0); entre párrafos, de 1,0 a 3,1 en KOF, BdE, JIE y el tema. El libro (De Grauwe) no deja hueco: sangría de 0,6 a
  1,1 altos y el último renglón corto y con punto (22 de los 41 cortes con sangría). Sangría sola no basta: en el tema y
  en JIE sale también en listas y continuaciones (14 y 29 veces).
- Palabras partidas con guion de PDFium: 696 en De Grauwe, 73 en KOF, 195 en JIE y 32 en el tema; ninguna sale en otra
  parte del documento con guion de verdad (todas, menos 3 de JIE, salen unidas); una por documento sigue con mayúscula
  («Herfindahl-|Hirschmann», KOF p. 9).
- Prototipo de la regla (`copiar.py`, en la nube) en KOF pp. 8–9, De Grauwe p. 24, tema pp. 5–6, JIE p. 3 y BdE p. 5:
  162 juntas; saltos dejados por corto 51, hueco 20, tamaño 59, partes separadas 111 (fórmulas y tablas), otro sitio 8,
  arriba 2, lista 1; 19 guiones quitados y 1 dejado. Los párrafos de KOF, BdE y De Grauwe salen enteros y los títulos
  aparte; un título de dos renglones sale partido (KOF p. 8) y algún renglón con fórmula parte su párrafo (JIE p. 3).
- Propuesta para la 0.44 (aprobada el 14/12 a las 22:35: «Muy bien, empecemos con estas normas, me parecen razonables»;
  el usuario: con el código y las fórmulas, cuidado; el hueco entre renglones marca bien también las fórmulas e imágenes
  que van aparte, porque dejan hueco): ⌘C y el botón de copiar copian el texto llano. Se junta cada
  renglón con el siguiente con un espacio, salvo si: hay más de 0,8 altos de hueco; al renglón le faltan más de 2 altos
  hasta el borde de su columna (el 90 % de los bordes de los renglones de una parte que se solapan con él); cambia el alto
  más de un 20 %; el siguiente empieza con viñeta o número de lista; alguno de los dos tiene partes separadas (tablas y
  fórmulas, tal cual); van girados; o cambia la página (hasta la 0.45). El guion de PDFium se quita y se une la palabra,
  salvo si sigue mayúscula o cifra. Ligaduras a letras, fuera los guiones blandos, blancos juntos y fuera las letras sin
  texto. En el registro, solo cuentas, nunca el texto.

**Cabeceras, pies y notas al copiar entre páginas (0.45): lo medido** (14/12/2026, 22:56–23:20, con el PDFium de la app en la
nube y el corpus; `/tmp/medir_copiar`, fuera del repositorio). Lo decidido el 11/12 (decisión 5 de F3, opción C): solo entre
páginas; franjas de arriba y abajo; repetido en páginas vecinas o alternas, con los números aparte; lo quitado, sin pintar;
dentro si la selección empieza o acaba en ello; un ajuste para copiarlo todo; las notas al pie, al final de lo copiado.
- 0.44 probada (14/12, 22:51): 1592 de 1592; en el corpus, «copiar: 19 de 19» (Swift igual que la copia en Python). El
  usuario pegó varias copias del libro de De Grauwe: «funciona muy bien». Lo que queda en lo pegado: la cabecera de la
  página («…S OF MONETARY UNION»), un rótulo de una figura («France») y las notas al pie en medio; y los errores del
  reconocimiento de texto del propio PDF («th,ese», «w_as», «pos1hve»), que se copian tal cual. La prueba fija de esa
  instalación, con «bajo consumo sí → sí» (el usuario había dicho a las 22:15 que lo quitaba): 1 atasco, 0 vueltas lentas.
- Repetidos en la franja de arriba o de abajo (10 % del alto de la página; con el 5 %, casi nada: 0 en KOF, BdE y el
  tema) en una página a 1 o 2 de distancia, con las cifras cambiadas por # y a la misma altura (± un alto): KOF 31 (las
  dos cabeceras que se alternan), BdE SMI 45 (el pie «BANCO DE ESPAÑA # DOCUMENTO OCASIONAL N.º #» en 38 de 47 páginas y
  los títulos de dos recuadros que siguen en otra página), JIE 12 (las dos cabeceras), el tema 30 (los números de página),
  De Grauwe 85 (números y cabeceras, también las mal reconocidas), BCE 54 (cabecera, «Pág. #» y la cabecera de una tabla
  que sigue en otra página), las de Studocu 142 (la marca de agua con el correo del usuario), las diapositivas 9 y el
  escaneado de 1981 6. Sin la regla de los rótulos salían también «Gráfico #», «Recuadro #», «Cuadro #», «Table #» y
  «Figura # — …» (falsos: títulos de figuras y tablas arriba de la página); con ella (los que empiezan por Gráfico,
  Cuadro, Recuadro, Tabla, Table, Figura, Figure, Fig., Chart, Esquema, Mapa, Ilustración, Exhibit o Box), ninguno.
- Artefactos marcados por el PDF (`FPDFText_GetTextObject` y la marca «Artifact» del objeto): 389 de 2944 letras en las
  diapositivas y 28 de 58 705 en BdE SMI; 0 en los demás (BCE, Studocu, el tema, el escaneado, las facturas, girado).
- Notas al pie (el bloque de abajo, por debajo del último renglón del tamaño del texto, con letra más pequeña, < 0,9 del
  alto, desde el primer renglón que empieza con número o llamada: *, †, ‡, §, superíndices): BdE SMI 20 páginas (107
  renglones), BdE swaps 15 (123), KOF 12 (51; también la de los autores, «* Florian Haelg…»), JIE 7 (69), De Grauwe 18
  de 40 (50); el tema y BCE, ninguna. El pie del BdE caía dentro del bloque: hay que quitar antes cabeceras y pies.
- Párrafo que sigue en la página siguiente (sin cabeceras, pies ni notas; el último renglón llega al borde, sin cambio de
  tamaño ni lista): KOF 11 de 31 cambios de página, BdE SMI 14 de 46, BdE swaps 7 de 31, De Grauwe 14 de 256, JIE 2 de
  12; con guion al final de la página, ninguno.
- Propuesta, en dos versiones: 0.45, cabeceras, pies y números de página fuera (también de lo pintado; dentro si la
  selección empieza o acaba en ellos), el párrafo que sigue en otra página junto y el ajuste para copiarlo todo; 0.45.1,
  las notas al pie al final de lo copiado. Aprobada el 14/12 a las 23:06 sin el ajuste («No hace falta esto. Bien, vamos
  con la siguiente»).

**Cabeceras y pies (0.45)** (lo que hace la app; `Visor/Repetidos.swift` y su copia en `seleccion_regla.py`):
- Solo cuando lo seleccionado pasa de una página a otra. De cada página: los renglones enteros dentro del 10 % de arriba o
  de abajo de su caja (`FPDF_GetPageBoundingBox`), sin los girados, sin los que empiezan por el nombre de una figura o una
  tabla (Gráfico, Cuadro, Recuadro, Tabla, Table, Figura, Figure, Fig., Chart, Esquema, Mapa, Ilustración, Exhibit, Box,
  sin más letras pegadas) y con la página sin girar.
- Se quita el que sale en una página a 1 o 2 de distancia, en la misma franja, con el mismo texto (cada grupo de cifras
  como #, en minúsculas, con los blancos juntados; con el guion de PDFium como «-») y a la misma altura desde abajo de la
  caja (± 1 alto del renglón). Y las letras cuyo objeto lleva la marca «Artifact» (PDF etiquetados).
- Se quedan los renglones (o los artefactos seguidos) donde empieza o acaba lo seleccionado. Lo quitado no se pinta (los
  trozos que caen enteros dentro) ni se copia.
- Entre páginas, el último renglón copiado de una y el primero de la siguiente se juntan con un espacio, o sin él si la
  palabra va partida, salvo si alguno tiene partes separadas, va girado, cambia el alto más de un 20 %, al de arriba le
  faltan más de 2 altos hasta el borde de su columna o el de abajo empieza una lista (lo de 0.44, sin el hueco, el «arriba»
  ni el «otro sitio», que no se pueden comparar entre dos páginas).
- Desde la 0.45.1, más tolerante (abajo, «Cabeceras y pies (0.45) en el Mac y propuesta de la 0.45.1»): se compara sin
  blancos ni signos; vale también lo parecido (≥ 0,8 de las letras en orden) con el alto ± 20 %; la altura, ± el mayor de
  1 alto y el 2,5 % de la página; y los renglones justo debajo de un rótulo son del rótulo.
- Desde la 0.45.2, las notas al pie, al final de lo copiado (`Visor/Notas.swift`; abajo, «Notas al pie (0.45.2)»).

**Cabeceras y pies (0.45) en el Mac y propuesta de la 0.45.1** (14/12/2026, 23:39–23:50; medido en la nube con el corpus,
`/tmp/arnes045`, fuera del repositorio):
- El usuario copió del libro de De Grauwe (escaneado con OCR) las págs. 1–2 y 3–9 y pegó las dos copias seguidas (`lectura
  copiar`: 2820 caracteres de 2 págs., sin nada quitado; 18 226 de 7 págs., «cabeceras y pies quitados 6»). Se quitaron
  los números de página y las cabeceras de las págs. 4–7; se quedaron «8 ECO NOM ICS OF MONETA RY UNION» (p. 8) y «1 THE
  COSTS OF A CO MMON CURRENC Y» (p. 9): el OCR parte las palabras distinto en cada página y el escaneo mueve la cabecera
  hasta 14 puntos (p. 7 a 784, p. 9 a 775, p. 11 a 789), más que ± 1 alto (unos 7). «X INTRODUCTION» (p. 2) no sale en
  ninguna otra página a 2 de distancia: ninguna regla de repetición la encuentra. Las notas al pie, en medio (lo
  previsto); los rótulos de las figuras y la basura del OCR en el dibujo de la figura 1.2, que es texto del PDF, también.
  Párrafos pegados donde el renglón llega al margen: el libro separa párrafos solo con sangría (0.44, §7).
- Otros: Lin (HP, 2002; patente US7310773B2) compara cada renglón de arriba y de abajo con los de las páginas de alrededor
  con un parecido: los caracteres que casan (alineados) entre el largo del renglón más largo, con todas las cifras como
  el mismo carácter, por el parecido de tamaño (ancho y alto); umbral de ejemplo 1,8 sumando las páginas de la ventana.
  Xerox (Déjean): esa comparación falla si la cabecera sale pocas veces.
- Propuesta (aprobada el 15/12 a las 00:01, «Sí»; hecha en la 0.45.1): comparar sin blancos ni signos (solo letras y #); dar por repetido también lo
  parecido (≥ 0,8: letras que casan en orden entre las del más largo), y en ese caso con el alto ± 20 %; la altura,
  ± el mayor de 1 alto y el 2,5 % del alto de la página; y los renglones justo debajo de un rótulo (hueco de −0,5 a 0,8
  altos, solapados, alto ± 20 %) son del rótulo y se quedan. Medido: De Grauwe de 120 a 303 renglones (la cabecera fuera
  en 197 de sus 214 páginas con texto), el escaneado de 1981 de 7 a 55, las diapositivas +1 (el pie con el ©), BdE SMI de
  45 a 38 (se quedan los títulos de los recuadros que siguen en otra página, con su «Recuadro 1»); KOF, JIE, el tema, BCE
  y BdE swaps, igual. Sin el alto ± 20 %, el título de la p. 2 de BdE SMI casaba con el de la p. 3 (0,81; altos 9 y
  13,3). Los números romanos como cifras no cambian nada en el corpus (lo parecido ya los cubre).

**Notas al pie (0.45.2): lo que hacen otros, lo medido y la propuesta** (17/12/2026; decisión 5 de F3, opción C: las
notas al final de lo copiado; medido en la nube, `/tmp/arnes045/notas.py`, fuera del repositorio):
- Otros: Xerox (patente US8023740, detección de notas): la nota está en una zona aparte, abajo de la página, precedida de
  su llamada, y la misma llamada está en el cuerpo; combina las dos cosas. Microsoft (US9703759): la zona de notas, abajo
  de la región o bajo la raya separadora, y las llamadas voladas del cuerpo. De Vos y otros (CLIN29): las notas cortan el
  texto al final de cada página. Aquí: la zona y la llamada al empezar; ni la raya (es un dibujo, no texto) ni las
  llamadas del cuerpo, por ahora.
- Regla medida (con cabeceras, pies y números de página ya quitados, Repetidos): en cada página, el alto del texto es el
  de más letras; zona de notas, los renglones de menos de 0,9 de ese alto sin ningún renglón del alto del texto debajo
  que se solape a lo ancho (por columnas); la nota empieza en el primer renglón de la zona (de arriba abajo, en su
  columna) que empieza con llamada: de 1 a 3 cifras, o *, †, ‡, §, ¶, cifras voladas, y detrás, con o sin espacio, una
  letra. Sin el quitar de antes, el número de página del tema (del alto del texto, debajo) tapaba las notas: «el tema,
  ninguna» en la medida del 14/12. Sin la letra detrás, salían falsas: exponentes de fórmulas del esquema del tema
  («1−α»), marcas de un gráfico («0 075») y números sueltos del escaneado.
- Medido: BdE SMI notas en 20 de 47 páginas (87 renglones), BdE swaps 15 de 32 (108), KOF 12 de 32 (51), JIE 9 de 13
  (79), el tema 7 de 33 (21: sus 9 notas), De Grauwe 81 de 257 (243; de la 1 a la 22 del capítulo 1, salvo la 10 y la
  15, en páginas mal reconocidas), las diapositivas 1 (una nota con *); BCE, el escaneado de 1981 y girado, ninguna.
- Propuesta (aprobada el 18/12 a las 14:16, «Sí, me parece perfecto»; hecha en la 0.45.2, con los bloques de §1): al copiar, las notas de cada página salen de su sitio y van al final de lo
  copiado, tras un renglón en blanco, cada una en su renglón (los renglones de una nota, juntos), con un espacio tras su
  número si va pegado («3El capital…» → «3 El capital…»); si lo seleccionado empieza dentro de una nota, nada se mueve;
  lo pintado no cambia. Con las notas fuera, el párrafo que sigue en la página siguiente se junta también cuando en
  medio había notas.

**Doble y triple clic y ⇧+clic (0.46): lo que hacen otros y la propuesta** (18/12/2026):
- Acrobat: doble clic, la palabra; triple, el renglón; cuádruple, todo el texto de la página; ⇧+clic entre dos puntos
  selecciona lo de en medio; no amplía palabra a palabra al arrastrar tras el doble clic (sus usuarios lo piden). PDF-
  XChange: triple clic, el párrafo; cuádruple, la página. Vista Previa (PDFKit): triple clic, el párrafo, que a menudo
  hace de renglón (`selectionForLine(at:)` para el triple clic); en tablas (Tahoe), el clic elige la celda. En el Mac
  (Pages, TextEdit, Safari): doble clic, la palabra; triple, el párrafo; arrastrar después amplía por palabras o por
  párrafos; ⇧+clic alarga o acorta lo seleccionado, y ⇧+arrastrar también. Zotero: ⇧+clic desde lo seleccionado.
- Propuesta (aprobada el 18/12 a las 16:46; hecha en la 0.46): doble clic, la palabra (letras y cifras seguidas, con el apóstrofo de dentro y
  el punto o la coma entre cifras; el guion, no; partida a final de renglón por el guion de PDFium, entera, con su otra
  mitad); triple clic, el párrafo, con las reglas de copiar (los renglones que se juntarían al pegar; en una tabla, la
  celda); arrastrar tras el doble o el triple clic amplía por palabras o por párrafos; ⇧+clic alarga o acorta lo
  seleccionado desde su ancla, o, sin nada seleccionado, desde el último clic; ⇧+arrastrar, igual. Fuera, por ahora: el
  cuádruple clic y ⇧ con las flechas.

**Enlaces (0.47): lo que hacen otros, lo medido y la propuesta** (18/12/2026, tras probar la 0.46):
- Vista Previa: Ir › Atrás y Adelante (⌘[ y ⌘]), una y otra vez, y los botones de historial de páginas en la barra
  (hay que añadirlos). Acrobat: Vista anterior y siguiente (⌘← y ⌘→ en el Mac, según sus usuarios; Alt+← en Windows),
  con los botones ocultos por defecto; antes de abrir una web, un aviso («This document is trying to connect to…»:
  Permitir o Bloquear, y recordarlo para ese sitio). pdf.js (Firefox): el Atrás del navegador; respeta el zoom que pide
  el destino salvo con `ignoreDestinationZoom`, y hay quejas de que salta a «página entera». Zotero 7: al pasar el
  ratón por una cita o un enlace interno, una ventanita con la entrada de la bibliografía o la figura; Atrás con el
  teclado y el menú; en el iPad, un botón «Back» abajo a la izquierda tras un salto; hay quien pide poder apagar la
  ventanita. Skim, TeXShop y Evince: también la vista previa del destino. Chrome: la dirección de un enlace, en una
  burbuja abajo a la izquierda, sin parpadeos al pasar de un enlace a otro. Firefox (pdf.js) y Logseq: quejas de que el
  texto de un enlace no se puede seleccionar, porque al pulsar se sigue.
- Lo medido en su corpus (PDFium de la app, en la nube; `/tmp/arnes047`): el tema 3.A.43, 90 enlaces internos (el índice
  y los índices de ecuaciones y figuras), XYZ sin zoom; KOF, 123 internos (citas a la bibliografía, a una mediana de 23
  páginas, y llamadas a cuadros y gráficos), FitR, 9 web y 1 de correo; JIE, 185 internos, FitR (citas, notas y
  filiaciones; 49 a la misma página), 3 web y 3 de correo; BdE SMI, 87 web; BdE swaps, 48; BCE, 32; `preview-anotado`,
  41 (37 sin texto: imágenes). Facturas, De Grauwe, CECO, diapositivas y el girado, ninguno. `FPDFDest_GetLocationInPage`
  solo da el sitio de los XYZ: en los FitR hay que leer `FPDFDest_GetView` (izquierda, abajo, derecha y arriba). En el
  KOF y la JIE son rayas (abajo = arriba) en el renglón del destino («Dreher, A. (2006)…», p. 31); las llamadas a cuadros
  del KOF piden la página entera (0, 667, 440, 0). Con el `paginaDe` de hoy, esas citas llevarían al principio de la
  página, no a la cita.
- Propuesta (aprobada el 18/12 a las 18:08 con cambios: las webs, con ⌘+clic; la mano, solo con ⌘; volver, con órdenes de
  atajo modificable; las tres partes en la 0.47; hecha en la 0.47, §1), una cosa por versión: 0.47, seguir los enlaces: clic sin arrastrar, sin ⇧ y de
  un solo clic; los internos, a su sitio (XYZ, su punto; FitR y FitH, su borde de arriba; los de página entera, al
  principio), arriba con un pequeño margen y con el zoom que haya; web y fichero, con el Mac, sin preguntar, como hoy el
  visor de Apple y Vista Previa; correo, teléfono, otro PDF o un programa, nada (decidido en la 0.12 y la 0.18);
  arrastrar desde un enlace selecciona; la mano sobre los enlaces, la barra de texto sobre el texto y la flecha en lo
  demás (hoy, la flecha en todo el visor propio); abajo a la izquierda, adónde lleva el enlace bajo el ratón (la
  dirección o «Página 31»); en el registro, de dónde a dónde, y de las webs solo el sitio. 0.47.1, volver: ⌘[ y ⌘], y un
  botón «Volver a la página N» abajo a la izquierda tras cada salto. 0.47.2 (si la quiere), la vista previa de los
  internos al dejar el ratón encima. Fuera: el índice del panel lateral sigue llevando al principio de la página (en los
  dos visores); las direcciones escritas sin enlace (`FPDFLink_LoadWebLinks`, descartado en la 0.18).

**Sesión de la 0.15** (vídeos «Primero», «Segundo» y «Tercero» y `mesa.log` del 8/12/2026, 23:10–23:25). El usuario: «siguen
las complicaciones derivadas de recuadros, tablas y selecciones corridas en espacios largos».
- **Recuadros sin querer.** El Resaltador hace recuadro cuando `hayTexto` (PDFKit) no encuentra letra. Pulsaciones del
  Resaltador con letra / sin letra: `kof-tablas` 44/13 (sin letra: 6 en huecos de tablas, pp. 3, 6 y 27; 7 sobre la
  figura 4, p. 20, recuadros queridos [Probable]); `libro-degrauwe` con capa de texto (pp. 1–214) 50/5; sin texto
  (pp. 215–257) 7/26. En el vídeo «Primero» (tras reabrir la app, 23:21), los resaltados de la conclusión del libro
  (p. 257) salieron todos en recuadro y cortaban palabras. Lo arreglan la regla de recuadro de F3 (arriba) y, en las
  páginas sin texto, el OCR (§1).
- **Tablas** (`kof-tablas`, regla v0, PDFium 159.0.8149.0, imágenes con `--ver`):
  - Tabla 1 (p. 3; dos mitades, de facto y de jure): de «Financial» a «Migration» por la mitad izquierda, v0 coge también la
    derecha, fila a fila, como PDFKit en el vídeo. El contenido está escrito por filas.
  - Tabla 2 (p. 6, página con /Rotate 90): de la descripción de la fila 3 a las características de la 6, v0 coge enteras
    las filas de en medio (medida, países, descripción y características): el contenido va celda a celda dentro de cada
    fila. PDFKit, en recuadro, había dado un rectángulo que cortaba palabras.
  - Tabla 6 (p. 27): de la etiqueta de la primera fila al último número de la quinta, filas enteras; bien con v0.
  - Dibujo: PDFium mete en cada hueco un espacio «generado» (`FPDFText_IsGenerated` = 1, caja de ancho 0) y
    `FPDFText_GetRect` junta en un solo rectángulo las letras del renglón, hueco incluido. Tabla 1: «Foreign direct
    investment … 26.7», un rectángulo de 138 pt que tapa un hueco de 45 pt; tabla 6: los cinco números de una fila, un
    rectángulo de 192 pt, 109 de ellos huecos. PDFKit pinta lo mismo (banda seguida de punta a punta de la fila).
  - Por decidir con el usuario en F3 (propuesta del 9/12, sin ⌥): arrastrar en vertical dentro de una columna coge solo esa
    columna (regla geométrica con las cajas de las letras); si el arrastre cruza columnas, filas enteras. Acrobat tiene un
    modo columna que se pone solo en algunos textos y se fuerza con Alt; Vista Previa lo deja en ⌥ («útil para copiar una
    columna de una tabla»). Hasta decidirlo, estos arrastres no entran en `seleccion.json`. Decidido el 11/12 (decisión 6)
    y hecho en la 0.41 («Regla de columnas», arriba): los de la tabla 1 y la 6 ya están en `seleccion.json`.
- **Páginas sin texto** (§1). Cuando haya OCR, casos con los resaltados de la conclusión de `libro-degrauwe` (p. 257).
- **«Selecciones corridas en espacios largos».** Son el dibujo que tapa los huecos (arriba): en el vídeo «Tercero», las
  bandas seguidas de las tablas de las pp. 24 y 27 del KOF. El usuario lo ligó a otros visores: pdfrx (MIT) lo arregló en
  su 2.4.5 (pdfrx_engine 0.4.4), «Text selection no longer treats generated spaces between distant text runs as huge
  selectable gaps». En F3: rectángulos propios desde las cajas de las letras, partiendo el renglón donde el hueco entre dos
  letras reales sea grande; antes, leer ese cambio de pdfrx y anotarlo en `TERCEROS.md` (hecho en la 0.40: «Huecos al
  pintar», arriba).
- **Vídeo «Prueba» de la 0.18** (9/12/2026, 10:47–10:48, `kof-tablas` con el visor de Apple; `mesa.log` de esa hora):
  - Tabla 2 (p. 6, /Rotate 90): con Seleccionar, arrastrar hacia abajo dentro de la columna «Description» da una
    selección en bloque que corta las palabras por la mitad («Comprehensive indicator c|overing») y el Resaltador la
    deja así; otro arrastre cogió filas enteras de las tres primeras columnas y, más abajo, solo «Measure» y
    «Countries». En la sesión de la 0.15 PDFKit ya había cortado palabras ahí, en recuadro: pasa también sin él.
  - Tabla 6 (p. 27): el Resaltador pulsado entre dos números (`texto=no`) hizo un recuadro de 96 × 50 pt sobre las
    columnas 1 y 2 de dos filas. Con la regla de recuadro de F3 (letra real a menos de un renglón) sería una selección.
  - Tabla 7 (p. 28, girada por su matriz): el resaltado (970 caracteres) cubre bloques enteros de columnas.
  - Marcos azules redondeados alrededor de celdas y filas al seleccionar (macOS, §11).
- **Páginas en blanco al desplazar deprisa.** En 9 de 61 fotogramas (uno cada 3 s) de «Primero» y «Segundo» hay una
  página en blanco o a medio dibujar. Es dibujo, no selección: se mide con el tiempo en blanco (§9).

**Enlaces** (motor desde la 0.18): se siguen los internos y los `http`, `https` y `file` que trae el fichero
(`EnlacePDF.seSigue`, igual que `MesaMac.esquemaPermitido`). No se usa `FPDFLink_LoadWebLinks`, que sería otro detector.
Un enlace sin acción ni destino no sale; los de otro PDF, abrir un programa o un PDF incrustado salen como `.otra` y no se
siguen.

**Búsqueda** (`Visor/Busqueda.swift`, desde la 0.18; en Python, `scripts/visor/busqueda.py`):
- Se compara el texto plegado: NFKC (ligaduras y anchos) y sin mayúsculas ni tildes (`folding` con `.caseInsensitive`,
  `.diacriticInsensitive` y `.widthInsensitive`). Las letras ASCII solo pasan a minúscula.
- Los blancos y las letras generadas valen por un espacio por tramo; el guion de fin de renglón (0x02) no cuenta, así que
  la palabra partida se encuentra entera; una letra sin Unicode (código 0) queda como U+FFFD y no coincide con nada.
- La consulta se pliega igual, sin blancos en los extremos y con los de en medio juntos. Hallazgos de izquierda a
  derecha, sin solaparse, dentro de una página.
- Recuadros: la unión de las cajas holgadas, uno por renglón, partido en cada letra generada (no tapa el hueco entre dos
  celdas: es la idea de pdfrx 2.4.5 para la selección) y donde una letra deja de solaparse la mitad con su renglón
  (la palabra partida sigue abajo sin salto). En texto girado 90° o 270°, el renglón se mira en el ancho.
- Sin decidir: buscar entre páginas (una frase partida por el salto de página no se encuentra) y la diferencia con
  PDFKit en letras raras (ß, ø, ł) [Probable].

## 7b. Marcas (F4)

**Lista de paridad** (20/12/2026, hecha por un agente de solo lectura contra el código de la 0.47 y comprobada a mano en lo
que se cita aquí; es la de la puerta 4: cada «falta» y «a medias», hecho o descartado con el usuario). Siglas: A = APP.md,
T = `app/mac/TCEE.swift`, M = `app/ui/js/mesa.js`, B = `app/ui/js/bandeja.js`, G = `scripts/mesa_guardar.py`,
L = `app/mac/Visor/MesaLectura.swift`, Mo = `app/mac/Visor/Motor.swift`, V = este documento (líneas del 20/12/2026).
Punto de partida: de las 22 órdenes, con el propio 5 contestan «aún no está» (`mesaMarcar`, `mesaQuitarMarca`,
`mesaOcultarMarca`, `mesaRecortar`, `mesaGuardar`; T:4169-4189) y 2 contestan `ok` sin hacer nada (`mesaMenu`,
`mesaHerramienta`); de los 10 avisos solo manda `pagina` y `soltar`. Casi todo lo que el usuario ve de las marcas
(ventanitas, pestaña Marcas, bandeja, cita, teclas) está en la página y vale tal cual; falta la parte nativa.

1. Paleta (`PaletaMesa`, T:1679-1796), falta entera.
   1. Vertical, como Acrobat: Seleccionar, Comentario, Resaltador, Texto, Recortar y Agente; oculta sin documento (T:1680, 2176; A:1078-1080).
   2. Asa arriba y arrastre por el fondo, sin salir del documento ni pisar las miniaturas; al moverla, más sombra (T:1641-1674, 1757-1795, 2153).
   3. Recuerda su sitio (`TCEE.mesa.paleta.derecha/arriba`); la primera vez, arriba a la derecha (T:2216-2231).
   4. Botones: la elegida con el acento; iluminado al pasar (lo calcula el monitor) y hundido al pulsar; cada uno con su ayuda (T:1343-1356, 1546-1558, 3148-3163).
   5. Resaltador: icono según el modo y rayita de su color (roja con Tachar); el triángulo o el botón derecho, menú con los tres colores (`FilaColores`) y Resaltar/Subrayar/Tachar (T:1305-1334, 1402-1415, 1489-1521, 1730-1743).
   6. Pulsar la elegida o Esc vuelve a Seleccionar; el Resaltador pulsado otra vez despliega su menú (T:1747-1754; M:678-686, 1403-1406).
   7. Las de un uso (Comentario, Texto, Recortar, Agente) vuelven a Seleccionar al usarse (M:690-694, 858, 934-935, 1482).
   8. Con algo seleccionado, elegir Resaltador, Comentario o Agente se le aplica (M:700-701): necesita el aviso `seleccion`.
   9. Aspecto (`EstiloMesa`): colores de la app en claro y oscuro, esquinas de 11 pt, sombra; aparece y se desvanece en 0,12-0,16 s, con Reducir movimiento (T:1253-1285, 1564-1638; A:1172-1176).
2. Tipos de marca, falta todo.
   10. Resaltado: Highlight por renglones (QuadPoints), 0,45; #F2C94C, #6FCF97, #56CCF2 (T:1199-1200, 3640-3663; M:363).
   11. Subrayado: Underline en tono oscuro, #D4A106, #2B8A3E, #1971C2 (M:365, 407-413).
   12. Tachado: StrikeOut, siempre #E03131 (M:410; A:1090).
   13. Mensaje: resaltado #D6336C con /Contents «Mensaje para un agente [X.Y.N]: …» (M:409, 414-416; A:1124-1129).
   14. En varias páginas: una anotación por página con el mismo /NM (T:3644-3663; G:195-225).
   15. El comentario, en /Contents (T:3634, 3658; A:1111).
   16. Señal de comentario: un punto de su color al final de la marca, solo en pantalla, también en las leídas del PDF (T:1219-1232, 2465-2468, 3689-3704).
   17. Nota: Text con icono Comment, 20×20 pt, esquina de arriba a la izquierda en el clic, color del pincel, dentro de la página (T:3625-3635; M:634-645).
   18. Cuadro de texto: FreeText sin fondo ni borde, Helvetica, #1C1C1F, 8-36 pt (recuerda el último); hasta 300 pt de ancho y luego varias líneas; sitio y alto, en nativo (T:1236-1249, 3610-3624, 3674-3686; M:366, 373, 764, 804-819).
   19. De otros programas (Squiggly, Ink, Square, Circle, Line, Polygon, PolyLine, Stamp, Caret): solo comentar o borrar (T:3518-3520, 3599-3604; M:381-382).
   20. Fuera: el recuadro sobre una figura (zona), por la decisión 4 de F3 («olvidamos completamente esta funcionalidad», §7).
3. Crear con el ratón (`MesaMac.raton`, T:2886-3046).
   21. A medias: al soltar un arrastre, aviso `seleccion` {texto ≤ 20 000, lineas por renglón en espacio PDF, zona:false, ancla, pantalla} y el menú (T:3363-3370, 3416-3436; M:1440-1453); el propio selecciona, pero no lo manda (L:1178-1201, 1544).
   22. Clic sin arrastrar: `marcaPulsada` de la marca de debajo, o `seleccion` {vacia} (T:3373-3381).
   23. Resaltador: lo seleccionado se marca sin menú, con su modo y su color (M:536).
   24. Comentario: sobre el texto, resalta y abre la ventanita; fuera, una nota (`clicNota`) (T:2965-2978, 3476-3484; M:541-544).
   25. Texto: un clic manda `clicTexto` {pagina, x, y, escala, pantalla}; con Texto, pulsar un cuadro es escribir en él (T:2929-2935, 2956-2959, 3466-3474).
   26. Recortar: recuadro con trazos del acento, imagen al portapapeles y aviso `recortado` (T:2960-2964, 3014-3022, 3460-3464).
   27. Agente: como el Resaltador, en magenta, y abre «Mensaje para un agente» (M:538, 545-548).
   28. Fuera (decisión 4 de F3): ⌥+arrastrar, y el Resaltador o el Agente fuera del texto, que dan recuadro y `seleccion` {zona:true} (T:2966-2971, 2982-2986, 3449-3458). Con el propio, cambiar el aviso de los escaneados, que aún lo ofrece (`SIN_TEXTO`, M:186).
   29. A medias: «hay texto» = un carácter no blanco en el punto o a 4 pt (T:3350-3360); el propio lo tiene para el cursor (`Seleccion.letraEn(tolerancia: 4)`, L:2413), no para las herramientas.
   30. Ya está [Probable]: tras un clic, el teclado vuelve a la página (T:2060, 3012).
4. Qué se hace con una marca, falta todo.
   31. Pulsarla: `marcaPulsada` {marca, escala, pantalla, caja, pantallaMarca[, doble]}, su menú y su comentario en la línea de estado; con Comentario, el comentario; con Agente, el mensaje (T:3398-3412; M:609-631).
   32. La elegida, con un contorno del acento de 1,5 pt; al pasar por una nota o un cuadro, uno fino (T:1886-1898, 3076-3078, 3866-3892).
   33. Nota o cuadro, como en una pizarra: un clic lo elige; doble clic, ↩ o Editar lo abren (T:2945-2954; M:616-621, 1414-1418).
   34. Doble clic en un resaltado, subrayado, tachado o mensaje: su comentario (T:2937-2942; M:625). En el propio el doble clic elige la palabra (L:1093-1096): mirar antes si hay marca.
   35. Mover una nota o un cuadro con cualquier herramienta, dentro de su página (desde 3 pt), y `marcaMovida` {caja} (T:3206-3248).
   36. Ensanchar un cuadro por el asa de su borde derecho (≥ 24 pt; el texto se recoloca al momento): `marcaMovida` {ancho:true} (T:1881-1884, 3217-3223). Es el único cambio de tamaño.
   37. También lo que traía el PDF: la nota de Vista Previa y el FreeText ajeno, que se rehace como de la Mesa (M:1478-1479; G:179-185).
   38. Escribir encima de un cuadro: se esconde mientras (`mesaOcultarMarca`) y se reabre con su texto, letra y sitio (M:742-749, 862; T:3793-3806).
   39. Cambiar modo y color de un resaltado, subrayado o tachado: submenú del Resaltador o 1/2/3; notas y cuadros no cambian de color (M:483, 564-579).
   40. Comentar, cambiar o quitar el comentario en la ventanita; Cancelar quita una marca recién creada (M:893-1043).
   41. Borrar (Borrar, ⌫/Supr, la × de la lista o de la bandeja, «Borrar la nota/el mensaje») con `mesaQuitarMarca`; las del PDF se quitan al guardar (M:519-531, 1408-1413; T:3722-3729).
   42. Copiar con la cita: «texto» (AUTORES, año, p. N) o «(Tema X.Y.N, p. N)» (M:647-661; T:3917-3924): `mesaPortapapeles` ya vale con los dos; faltan el menú y el aviso `seleccion`.
   43. Recortar desde el menú de lo seleccionado o de una marca, con 3 pt de margen (M:663-674).
   44. Fuera: deshacer y rehacer, que no existen con Apple.
5. Menú (`MenuMesa`, T:1800-1864), falta entero.
   45. Pone los botones que pide la página (`mesaMenu`), con rayas «|», apagados y marcados (T:1809-1852).
   46. De lo seleccionado: Resaltador (modo y color, con triángulo), Comentario, Agente | Copiar (si hay texto), Recortar, Al cuaderno apagado (M:474-479).
   47. De una marca, según su tipo, y al final Borrar (M:480-492).
   48. Encima del ancla (debajo si no cabe) y dentro del documento; se esconde si el ancla sale de la vista y vuelve con ella; sigue al desplazar y al hacer zoom (T:2336-2339, 2574-2579, 3753-3772).
   49. Aparece deslizándose y se desvanece; su fondo no deja pasar el clic (T:1600-1629, 1863).
6. Recortar (el resultado), falta.
   50. PNG y TIFF al portapapeles a 3 px por punto, fondo blanco, sin las marcas, bien girada, hasta 40 Mpx (T:3822-3839, 3895-3914; A:1120). El recorte del motor de la 0.47 dibuja con `FPDF_ANNOT` (con las marcas) y hasta 4096 px por lado.
   51. La zona queda marcada y sale la tarjeta (imagen, «Copiado al portapapeles», ×) abajo a la derecha, sin tapar la paleta, mientras la imagen siga en el portapapeles (lo mira cada 0,8 s) (T:1924-1969, 2185-2212, 3842-3856).
   52. Vuelve al volver al documento con el recorte aún en el portapapeles, y sigue aunque se cierre (T:2201-2203, 2702).
7. Cursores (T:3052-3110).
   53. Ya está: la I sobre el texto (L:2412-2413).
   54. Ya está, con la regla del usuario: la mano sobre los enlaces, solo con ⌘ (0.47).
   55. Falta: mano abierta sobre una nota o un cuadro, cerrada al arrastrar; doble flecha en el asa (T:3091-3095, 3212, 3243).
   56. Falta: cruz con Recortar, I con Texto, bocadillo con Comentario fuera del texto (T:3096-3109, 3166-3170); la cruz del Resaltador y el Agente fuera del texto se va con el recuadro.
   57. Falta: mano abierta en el asa de la paleta; flecha sobre la paleta, el menú y la tarjeta (T:3057-3066).
   58. Ya está: flecha entre páginas y sobre las barras; el primer movimiento, a la página web (L:2395-2401, 2432-2449).
   58b. Hecho en la 0.50.1, nuevo (el de Apple no lo tiene): sobre el texto, la I con la insignia de la herramienta: el Resaltador, con el color y el símbolo de lo que hará; el Comentario y el Agente (`CursorHerramienta`, §1). 53, 54 y 58, igual; 55 y 56, con la 0.51 (notas y cuadros) y la 0.53 (recortar).
8. Teclado (lo atiende la página: M:1383-1424; órdenes, M:1524-1548).
   59. Falta: 1, 2 y 3 dan el color a lo seleccionado o a la marca; si no, ponen el Resaltador con ese color (M:1398-1402).
   60. Falta: Esc suelta lo seleccionado o la marca y, si no hay nada, la herramienta; la orden ya está (L:1062-1065), pero la página no sabe que hay selección.
   61. Falta: ⌫/Supr borra la marca elegida; ↩ abre la nota o el cuadro.
   62. Falta: ⌘S (`mesa.guardar`).
   63. Falta su efecto: las órdenes de las seis herramientas, sin tecla de fábrica (M:1535-1542).
   64. En la página, pendiente de poder crear marcas: en las ventanitas, Esc, ⌘↩ y ↩ en el buscador; en el texto de la página, Esc o ⌘↩; sin corrector (M:772-774, 972-980; A:1230-1231).
   65. Ya está: ⌘C, flechas, Av/Re Pág, espacio, Inicio/Fin, ⌘+, ⌘−, ⌘0, ⌘P, ⌘O, ⌘T, ⌘W, ⌃⌘← y ⌃⌘→ (L:882-921, 972).
9. Panel lateral (lo pinta la página: M:310-355, 1140-1276).
   66. Ya está: el panel, sus pestañas y lo que recuerda cada documento (L:635-705).
   67. Ya está: Índice, con la entrada actual (L:731, 753, 2142).
   68. Ya está, con un pero: las miniaturas (0.28) no enseñarán una marca nueva hasta repintar esa página en el motor (Mo:1043).
   69. Falta: Marcas (por páginas, de arriba abajo; tipo, texto en Charter, comentario, «sin guardar» y ×; un clic manda `mesaIr` con recuadro, que contesta {escala, pantalla}) (M:1217-1239, 1336-1351); hoy sale vacía (L:753) y `mesaIr` no mira el recuadro (L:871-878).
   70. Falta: Mensajes (la bandeja de todos los documentos; ir a su marca; la × la borra con su marca) (M:1242-1276).
   71. Falta: el punto en la pestaña del documento con marcas sin guardar (M:1157).
10. Mensajes al agente.
   72. Falta: crear la marca magenta; la ventanita, los temas vinculados y la bandeja ya están (M:893-928, 982-1022, 1045-1110).
   73. Ya está: la bandeja y su entrega con «Dárselos al agente» (B:1-75; A:1041-1049).
   74. Falta: leer como mensajes los de un PDF ya anotado («Mensaje para un agente […]:», «Encargo para el X.Y.N:») (M:379-380, 441-449).
11. Guardar.
   75. Falta: `mesaGuardar` {doc, poner, quitar} → `scripts/mesa_guardar.py` con el Python de `~/.tcee/mesa`, encargo en un JSON temporal, hasta 300 s, aviso si falta (T:3928-3958); se reutiliza casi tal cual.
   76. No depende del visor: al final del fichero; si no se puede, entero en un temporal, comprobando las páginas (G:258-281).
   77. No depende del visor: el formato (G:163-255), conservando autor y fecha al rehacer.
   78. No depende del visor: de una nota que ya estaba, solo comentario y /Rect; de «otra», solo el comentario; nada en PDF con contraseña o que no dejan anotar (G:171-187, 299-302).
   79. No depende del visor: `GUARDA_EN_PDF = false` (M:375-376): ⌘S dice «De prueba…»; en las pruebas, `TCEE_PRUEBA_GUARDA`.
   80. En la página: la pregunta al cerrar con cambios, que solo sale con el guardado activo (M:209-213, 1113-1137).
   80b. Hecho en la 0.50.1, nuevo (con el de Apple no hacía falta: no guarda): la misma pregunta al salir de la app (⌘Q, el Dock, apagar o cerrar la sesión, el botón rojo) y al recargarla (⌘R), en la Mesa y una por documento con cambios (`hayCambios`, `antesDeSalir`; §1 y §6). Para la fase de producción (§2): la tarea de instalar sigue cerrando sin preguntar, sin guardado automático ni recuperación tras una caída.
   81. A medias: leer las marcas al abrir: id = /NM o `p<pág>-<Tipo>-<x0>,<y0>,<x1>,<y1>` (/Rect con un decimal, como el script); tipo, clase, color #RRGGBB, renglones, texto de debajo, comentario y autor; en los cuadros, tamaño y color de la letra; juntar por /NM; fuera Link, Widget y Popup (T:3517-3583; G:101-114). PDFium ya las dibuja, pero abrir contesta `marcas: []` (L:753).
12. Contrato (T:4111-4190; §6), resumen de lo anterior: `mesaMarcar` {doc, marca} → {lineas}; `mesaQuitarMarca`;
    `mesaOcultarMarca`; `mesaRecortar`; `mesaGuardar`; `mesaMenu` y `mesaHerramienta` de verdad; `mesaAbrir` con las
    marcas; `mesaIr` con recuadro → {escala, pantalla}; `mesaSeleccion` quita también el menú y la marca elegida
    (T:3784-3790); `mesaReiniciar`, `mesaMostrar` y `mesaCerrar` olvidan marcas, herramienta, menú y recorte
    (T:2361-2386, 2529-2537, 2694-2702). Avisos que faltan: `seleccion` (y {vacia}), `menu`, `herramienta`,
    `marcaPulsada`, `clicTexto`, `clicNota`, `marcaMovida` y `recortado`.
13. Otras.
   89. A medias: en `mesa.log`, cada clic (herramienta, página, punto, si había texto, marca de debajo), recuadros y recortes (T:2924-2925, 3245, 3410, 3455, 3837).
   90. No hace falta [Seguro]: formularios. En el corpus, los 33 Widget de `tema-3A43` son botones de 3 pt en la esquina de cada página (`pbs@ARFix@N`, de un paquete de LaTeX para Adobe Reader) y `FPDF_GetFormType` da 0.
   91. Falta: el botón derecho y el clic fuerte, de PDFKit con Apple (A:1206-1207).
   92. Ya está: webs y ficheros con ⌘+clic, decisión del usuario (0.47).
   93. Ya está: la lectura de F2 y F3.
   94. Fuera, decidido: el OCR de Apple (OCR por lotes en el PDF; V:1135-1136) y VoiceOver (V:1125).
14. De prueba también con Apple (no amplían la paridad): ⌘S no escribe; la bandeja vive en la memoria de la página y el
    agente aún no se lanza (Agent SDK); Al cuaderno y la pantalla partida (fase 3); la pregunta al cerrar; lo que recuerda
    en el almacenamiento de la página; `ver_mesa.js` solo prueba la página.
15. Riesgos y notas.
   - Fallo del de Apple que no se copia [Probable, por el código]: con Miniaturas abiertas, la vista abarca el panel y el
     hueco (T:2398-2408) y `pantalla` sale medida desde el borde del panel (T:3487-3491), pero la página le suma el borde
     del hueco (M:798, 949): la ventanita del comentario y el cuadro de texto salen a la derecha el ancho del panel.
   - Ajustes › Mesa dice del propio «aún sin copiar» (M:1576): desfasado desde la 0.44.
   - La selección del propio calcula sus recuadros solo en las páginas de la zona y en coordenadas de la vista
     (L:1396-1403); una marca necesita todos sus renglones en espacio PDF (I3).
   - Las marcas sin guardar tienen que seguir tras el vaciado R3 y la reapertura (L:3036-3170).
   - Tras guardar, reabrir el documento: cambia su huella (LibrosEnDisco, R3) y así no se pintan dos veces.
   - Antes de instalar una versión que toque el dibujo o la memoria, pedir la prueba fija (§1).

**Lo que hacen otros y lo medido** (20/12/2026, al empezar F4):
- pdf.js (Firefox): las anotaciones que ya trae el PDF las dibuja su capa de anotaciones y las nuevas (texto, trazo, sello,
  resaltado) su capa de edición; conviven; desde Firefox 116 se pueden editar los cuadros de texto que ya había. Chrome: su
  propio módulo de tinta dibuja los trazos y los resaltados nuevos en su capa, por página. PDFium: con `FPDF_ANNOT` dibuja
  las anotaciones que no son de formulario y respeta la marca de oculta. Vista Previa: barra de marcas; con el modo de
  resaltar puesto, lo que se selecciona queda resaltado con el estilo elegido; se quita con ⌃+clic; las notas se mueven
  arrastrando y cambian de color con ⌃+clic; «Resaltados y notas» en la barra lateral. Acrobat: tras poner un comentario
  vuelve a Seleccionar (el resaltador y el lápiz se quedan), salvo con la chincheta de «mantener la herramienta»; sobre un
  resaltado elegido, añadir nota, cambiar el color o borrar; doble clic en un cuadro de texto para escribir.
- Lo medido en su corpus (PDFium de la app, en la nube; `/tmp/arnes047/anotaciones.py` y `marcas.py`): CECO (Acrobat), 155
  resaltados y 10 trazos a mano, con 165 ventanas (Popup); el anotado con Vista Previa, 97 resaltados, 45 tachados y 3
  subrayados, con 145 ventanas; De Grauwe, 4 resaltados; una factura, 1 resaltado; el tema, 33 campos de formulario. Todos
  los resaltados, subrayados y tachados traen sus cuadriláteros (de varios renglones: 96 en CECO y 78 en el de Vista
  Previa) y su apariencia propia (/AP); `FPDFAnnot_GetColor` no da el color de los que la traen. Comentarios con texto, muy
  pocos (3 y 1).
- Lo probado con ese PDFium (`/tmp/arnes047/rehacer.py`, en el de Vista Previa): con la marca de oculta, el resaltado no se
  dibuja; `FPDFAnnot_SetColor` no cambia uno con su /AP, pero tras `FPDFAnnot_SetAP(…, nil)` sí, y PDFium le rehace la
  apariencia multiplicando (azul sobre gris 197: (0, 98, 197)); uno nuevo hecho en memoria (`FPDFPage_CreateAnnot`, sus
  cuadriláteros, su color) se dibuja con apariencia hecha por PDFium. Es decir: PDFium puede dibujar todas las marcas, las
  que había, las cambiadas y las nuevas, y el visor solo tiene que dibujar encima lo que se está eligiendo o arrastrando.

- Probado después (`/tmp/arnes047/f4_colores.py`, `f4_cuadro.py`, `f4_cuadro2.py`): el color de las marcas con apariencia
  sale de su primer relleno (resaltado) o trazo (subrayado, tachado, tinta), bajando por los formularios de la apariencia:
  314 de 314 (CECO: 154 #FFC100 y 1 #DB3425, y los 10 trazos #FFC100; el de Vista Previa: 89 #FFC100 y 8 #DB3425, 45
  tachados #F86464 y 3 subrayados #DB3425; De Grauwe, 4 #FFC100), con /CA 0,4 en Acrobat y en Vista Previa. Un FreeText
  nuevo lo dibuja PDFium con borde (`FPDFAnnot_SetBorder(…, 0, 0, 0)` no lo quita) y en un solo renglón, cortado; una
  apariencia escrita a mano sale, pero con la Helvetica sin recurso (las tildes, en duda); un sello con un objeto de
  texto de `FPDFText_LoadStandardFont("Helvetica")` sale bien, con tildes y eñes. En `mesa.log` (desde el 14/12) no hay
  ningún uso de las herramientas de marcas.

**Plan de F4** (aprobado el 20/12/2026 a las 16:50, con los cambios del usuario de §1: el dibujo de la Mesa para todas,
el rojo, deshacer en la 0.52 y recortar en la 0.53, las copias solo para probar, sin arreglar el visor de Apple y el
recuadro para más adelante). Lo que sigue es la propuesta tal como se hizo; donde dice que PDFium dibuja las de otros
programas como las dejaron, cambió: con el dibujo de la Mesa (§2).

**Hecho en la 0.48** (de la lista de paridad): 1–9 (la paleta, la de TCEE.swift), 16 (la señal), 21 y 22 (los avisos
«seleccion» y «vacia»), 31 y 32 (pulsar una marca, su contorno; el contorno fino al pasar por una nota o un cuadro, en la
0.51), 34 (doble clic: su comentario), 42 (copiar con la cita, desde el menú), 45–49 (el menú), 57 (el cursor sobre la paleta
y el menú), 60 (Esc), 69 (Marcas y `mesaIr` con recuadro), 74 (los mensajes de un PDF ya anotado: los lee la página), 81
(leer las marcas al abrir, con el aviso «marcas») y 91 (el botón derecho; el clic fuerte, fuera).

**Hecho en la 0.49** (de la lista de paridad; sin guardar, que es la 0.50): 10–13 (resaltado, subrayado, tachado y mensaje,
con el dibujo de la Mesa), 14 y 15 (en varias páginas y su comentario, en la memoria: una marca con renglones en varias
páginas; en el fichero, en la 0.50), 19 (de otros programas: comentar o borrar), 23, 24 (Comentario sobre el texto; la nota,
fuera de él, en la 0.51), 27 (Agente), 39 (modo y color, también con 1, 2, 3 y 4: 59), 40 (el comentario), 41 (borrar, también
con ⌫: 61; ↩ en una nota o un cuadro, en la 0.51), 68 (las miniaturas enseñan las marcas nuevas: la pequeña de la página se
vuelve a pedir), 71 (el punto de la pestaña con marcas sin guardar, de la página) y 72 (el mensaje, en magenta). Las de la
página (menú, ventanitas, teclas, pestaña Marcas, bandeja) ya estaban hechas; estas, por `mesaMarcar` y `mesaQuitarMarca`.

**Hecho en la 0.50** (de la lista de paridad; guardar, de prueba, en una copia: I15): 14 y 15 en el fichero (una
anotación por página con el mismo /NM; el comentario en /Contents: lo hace `mesa_guardar.py`), 48 (el menú, con el ancla en
el renglón pulsado), 62 (⌘S), 75–78 (`mesaGuardar` con el script, tal cual), 79 (con el visor propio guarda sin
`GUARDA_EN_PDF`, que sigue en false para el de Apple) y 80 (la pregunta al cerrar con cambios). La copia en Python de
`LectorMarcas` lee bien lo guardado (`ida_vuelta_guardar.py`).

**Hecho en la 0.50.1** (dos cosas nuevas, que el de Apple no tiene, apuntadas en la lista como 58b y 80b): el cursor con la
insignia de la herramienta sobre el texto y la pregunta al salir de la app o recargarla con marcas sin guardar.

**Hecho en la 0.51** (de la lista de paridad): 17 y 18 con el visor propio (la nota, de 20 × 20 donde se hizo clic; el
cuadro, medido como en el de Apple), 24 y 25 (Comentario fuera del texto y Texto), 32 (el contorno fino al pasar por una
nota o un cuadro), 33 (elegirlos y abrirlos, como en una pizarra), 35 y 36 (moverlos y ensancharlos), 37 (también los del
PDF) y 38 (escribir encima), y de los cursores, 55 y 56, salvo la cruz de Recortar, que va con la 0.53. Distinto del de
Apple: el asa, solo en las páginas sin girar (§2).

**Hecho en la 0.52** (nuevo: el de Apple no deshace; apuntado en la lista como 62b): deshacer y rehacer los cambios de las
marcas, por pestaña, con el nombre del paso en Edición › Deshacer y Rehacer, también después de guardar.

**Deshacer y rehacer (0.52)**. El historial es de la página (mesa.js, `d.historial`: `atras` y `adelante`, hasta 500 pasos);
el visor no guarda pasos. Un paso es {nombre, id, antes, despues}: dos fotos de la marca (`foto`: todo lo suyo menos
`version` y `enPDF`, con `bandeja: true` si es un mensaje que está en la bandeja de los agentes) o null si no estaba. Se
apunta donde la página cambia una marca, después de dibujarla (las fotos llevan los renglones que contestó el visor):
`crear` (sin apuntar cuando la marca es para una ventanita: la apunta `aceptarDialogo`, como un solo paso con su comentario
o su mensaje; cancelarla no deja nada), `accion` (color o modo), `aceptarDialogo` y `quitarDesdeDialogo`, `borrar` (salvo
`callado`), `terminarTexto` y el aviso `marcaMovida`. Deshacer o rehacer pone la foto (`ponerEstado`): sin foto,
`mesaQuitarMarca`; con foto, si coincide con la del fichero (`d.fichero`, por id, en `canon`: el texto de la foto con las
claves en orden), `mesaRestaurarMarca` y deja de estar sucia; si no, `mesaMarcar` y sucia. `d.fichero` se pone al leer
cada marca del PDF (`abrir` y el aviso `marcas`, si no estaba) y al guardar (lo enviado, como estaba al enviarlo; lo
quitado, fuera), así que deshacer lo guardado vuelve a dejar cambios. `borradas` sigue a `d.fichero`: sin foto y en el
fichero, borrada; si no, no. Los mensajes: al quitarlos de la bandeja se apartan tal cual (`d.apartados`, también los ya
dados a un agente) y vuelven así. En el visor: `restaurarMarca` (fuera del diario, con su dibujo del fichero), `destacar`
(ir a lo deshecho si no se ve entero, `irHasta`, y el contorno de la elegida 1,5 s, `destacada`, solo si no es la elegida)
y, en `marcar`, la nota que ya estaba va adonde manda la página (`sitioPedido`, a más de 0,01 puntos: `Marcas.caja` redondea
a centésimas) y la del fichero borrada en el diario vale de base (si no, una nota de otro programa volvería como nueva, de
20 × 20, y una marca de otro programa no podría volver: «Esa marca no está en el documento»). El menú: `mesaHistorial`
{activo, deshacer, rehacer} (`HistorialMesa`), solo cuando cambia (`publicarHistorial`, al final de `pintar`, con el foco,
al abrir y cerrar las ventanitas y el cuadro que se escribe, y al dejar la Mesa); `Delegado.deshacerMenu` y `rehacerMenu`
preguntan a la página (`PantallaMesa.deshacer`, sincrónica: evaluateJavaScript no espera promesas) y, si no es suyo, mandan
`undo:` o `redo:` por la cadena de respuesta. Trampas: `ponerFoto` cambia la misma marca (quien la tenga a mano la sigue
teniendo) y no toca `version`, que sube para que la respuesta de un dibujo de antes no pise lo restaurado; mientras se
guarda no se deshace (`trasGuardar` daría por borrada una marca dibujada al pedir guardar y quitada del diario después).

**Hecho en la 0.53** (de la lista de paridad): 26 (Recortar con la herramienta), 43 (desde el menú, con 3 puntos de margen),
50–52 (la imagen, la zona marcada y la tarjeta, con una miniatura), 56 (la cruz de Recortar), 57 (la flecha sobre la
tarjeta) y, de 12, `mesaRecortar` y olvidar el recorte al recargar y al cerrar; de 89, la línea del recorte en `mesa.log`.

**Recortar (0.53)**. El arrastre es del visor (`arrastreRecorte`, en puntos del lienzo; el recuadro, en la capa de los controles,
`vistaArrastreRecorte`); al soltar, la página es la de su centro (`Seleccion.paginaCercana`) y la zona pasa al espacio del PDF
con su geometría (`aPDF`) y se recorta a la página (`Recorte.zona`, también para `mesaRecortar`). Todo lo del motor va en una
tarea de su cola: la geometría si aún no se sabe, la zona y `recorte(…, marcas: false, maximo:)`; el PNG, el TIFF y la
miniatura, en otra cola, para no parar el motor con una grande (`Recorte.preparar`); el portapapeles, en el hilo principal.
Lo recortado se guarda en el espacio del PDF (`recorte`: pestaña, página y zona) y se coloca en la capa como el menú
(`enCapa`, al desplazar y al hacer zoom: `movido`); la geometría de su página se queda en `geometriasMarcas` para eso. La
tarjeta es la de la app (I2: por `ControlesMesa`); como en MesaMac, sale deslizándose con el primer recorte y se va con otro
contenido en el portapapeles (`changeCount`), con su × o al recargar la página. Trampas: un clic con Recortar no se queda en
`arrastre` (no sigue enlaces ni selecciona: `clicSinEnlace` al soltar); y la tarjeta se oculta sin documento a la vista, pero
sigue «puesta» (`tarjetaVisible`) para volver con él.

Desde la 0.54, como ⇧⌘4: lo recortado ya no queda marcado (fuera `recorte`, `vistaRecortado` y `colocarZonaRecortada`) y la
tarjeta no mira el portapapeles: `PlazoTarjeta` (5 s; con el puntero encima, no se va; al salir, 1 s o lo que quede de los 5)
y su reloj (`relojTarjeta`, en el modo común del bucle, para que cuente también mientras se arrastra o se desplaza). Lo de
encima lo cuentan dos cosas: el área de seguimiento de la tarjeta (`TarjetaRecorte.alRaton`, por
`ControlesMesa.alRatonTarjeta`, también con la app detrás) y, al acabar cada plazo, dónde está el puntero
(`ratonSobreTarjeta`, con `mouseLocationOutsideOfEventStream`): una tarjeta que aparece bajo el puntero quieto no recibe
el aviso de entrar hasta que se mueve, y el de salir puede no llegar si la ventana deja de ser la de delante; con el
puntero encima se vuelve a mirar cada segundo. Sin documento a la vista (otra pestaña, la Mesa oculta) la tarjeta se va
del todo (`colocarTarjeta` llama a `olvidarRecorte`); `mostrar` la quita al cambiar de pestaña.

**Hecho en la 0.54** (los cuatro retoques de la prueba de la puerta 4): el recorte como ⇧⌘4; recargar el PDF que cambia otro
programa (nuevo; I16); rehacer, nada; y fuera la pestaña Mensajes (de 70: la lista de mensajes de la bandeja ya no está en la
Mesa; los del documento, en Marcas, 69).

**Recargar (0.54)** (`Recarga.swift`; bloque «Recargar» de MesaLectura; I16). Cada pestaña lleva su vigía (`Pestana.vigia`,
con la firma de lo abierto: al abrir, al reabrir, al recargar y al guardar). Un reloj (`relojFichero`, solo mientras hay
una pestaña a la vista: `vigilarFicheros`, desde `actualizarALaVista`) mira cada segundo la firma de la pestaña a la vista
en otra cola (`mirarFichero`: una mirada a la vez, `mirandoFichero`); `volverA` mira en el acto la que vuelve. Cuando el
vigía dice `recargar`, si el fichero parece completo (`Recarga.ultimos` y `pareceCompleto`, en otra cola), `recargar` lo abre
en la cola del motor sin cerrar el de antes (I10, como el reciclado) y vuelve a mirar la firma: si cambió mientras tanto, no
vale (y no cuenta como intento: el vigía verá la nueva). `recargado` cambia el documento si la pestaña sigue igual (misma
generación y fichero, sin guardar en marcha): sube la generación (lo pedido al viejo no vale y `enCamino` se vacía para
pedirlo otra vez), suelta lo del viejo (letras, bordes, enlaces, texto plegado, libro en disco con `vezLibro`, para que no
valga una huella que se calculaba del de antes, lo seleccionado con el aviso `seleccion` vacía, lo hallado), da el diario
al nuevo y marca las imágenes del cupo como anticuadas (se ven hasta que llegan las de ahora); si cambiaron las páginas, las
suelta y pone la disposición nueva como `reabierto`. Cierra el viejo después, en la cola, y lee las marcas
(`empezarMarcas`, con `Pestana.recarga`: las marcas del fichero de antes y sus páginas). En `marcasLeidas`, antes de poner el
diario encima, `fusionarRecarga`: `Recarga.fusionar` y, si el diario cambia (una nota que vuelve, lo que ya no hace falta),
al documento y a la pantalla (`repintarMarcas` con `paginasCambiadas`). Los avisos `marcas` (con `recarga` y
`soloComentario`) y `recargado` (§6). La regla de la fusión, marca a marca, con lo de antes y lo de ahora del fichero:
`.dibujo` se queda (choque si fuera la cambiaron o la borraron); `.comentario`, el dibujo de ahora con su comentario
(choque si fuera también cambiaron el comentario; borrada fuera, una nota vuelve como `.dibujo` y una de otro programa sale:
perdida); `.borrada` sigue (choque si fuera la cambiaron), salvo si fuera también la borraron. La página (`recargadas`) hace
lo mismo con sus marcas: las sucias se quedan (sin el fichero, `enPDF` false: al guardar se ponen otra vez), salvo las de
solo comentario y las de otro programa (el dibujo de ahora con su comentario; borrada fuera, la de otro programa se va);
las demás, como ahora en el fichero; `d.fichero`, el de ahora (deshacer y `mesaRestaurarMarca` parten de él); el aviso,
`avisoRecarga`, y lo buscado se busca otra vez. Una pestaña vaciada (R3) cuyo fichero cambió se recarga al reabrirla
(`reabierto`, con `cambio`); `guardar` mira la firma antes de copiar o de lanzar el script y, si ya había cambiado fuera,
`pasarA` deja lo leído después como recarga. Trampas: lo que escribe `mesa_guardar.py` cambia la firma, así que `pasarA`
la apunta como conocida y `mirarFichero` no mira mientras se guarda; un fichero sustituido por otro conserva el documento
de antes legible (el de antes es otro fichero en el disco: comprobado en la nube con la 8193), pero uno reescrito en su
sitio no, así que el de antes se suelta en cuanto se abre el de ahora.

**Puerta 4** (22/12/2026, con la 0.53): la lista de paridad entera, punto por punto. Hecho = está con el visor propio (la
versión); fuera = descartado por decisión del usuario; ya estaba = no necesitaba nada de F4. Para pasarla: la prueba a mano de
APP.md §21 (lo que nadie ha probado aún a mano) y el visto bueno del usuario.

| Puntos | Qué | Estado |
| --- | --- | --- |
| 1–9 | La paleta | Hecho, 0.48 |
| 10–13 | Resaltado, subrayado, tachado y mensaje | Hecho, 0.49 |
| 14, 15 | En varias páginas y su comentario | Hecho, 0.49 (en la memoria) y 0.50 (en el fichero) |
| 16 | La señal de comentario | Hecho, 0.48 |
| 17, 18 | Nota y cuadro de texto | Hecho, 0.51 |
| 19 | Las de otros programas: comentar o borrar | Hecho, 0.49 |
| 20, 28 | El recuadro sobre una figura y ⌥+arrastrar | Fuera (decisión 4 de F3); el aviso de los escaneados, cambiado en la 0.48 |
| 21, 22 | Los avisos `seleccion` y `vacia` | Hecho, 0.48 |
| 23, 24, 27 | Resaltador, Comentario y Agente sobre lo seleccionado | Hecho, 0.49 (la nota de Comentario, 0.51) |
| 25 | Texto: un clic escribe | Hecho, 0.51 |
| 26, 43 | Recortar con la herramienta y desde el menú | Hecho, 0.53 |
| 29 | «Hay texto» para las herramientas | Hecho, 0.51 (`hayLetra`, a 4 puntos, como el cursor) |
| 30 | El teclado vuelve a la página tras un clic | Ya estaba [Probable] |
| 31, 32, 34 | Pulsar una marca, su contorno y el doble clic | Hecho, 0.48 (el contorno fino, 0.51) |
| 33, 35–38 | Notas y cuadros: elegir, mover, ensanchar, los del PDF, escribir encima | Hecho, 0.51 |
| 39–41 | Modo y color, el comentario, borrar | Hecho, 0.49 |
| 42 | Copiar con la cita | Hecho, 0.48 |
| 44 | Deshacer y rehacer | Era «fuera»; hecho, 0.52, a petición del usuario (62b) |
| 45–49 | El menú | Hecho, 0.48 (el ancla en el renglón pulsado, 0.50) |
| 50–52 | El resultado de recortar y la tarjeta | Hecho, 0.53 (la tarjeta, con una miniatura) |
| 53, 54, 58 | La I, la mano con ⌘, la flecha entre páginas | Ya estaba |
| 55, 56 | Los cursores de notas, cuadros, Texto, Comentario y Recortar | Hecho, 0.51 y 0.53 (la cruz) |
| 57 | Las flechas sobre la paleta, el menú y la tarjeta | Hecho, 0.48 (la tarjeta, 0.53) |
| 58b | La insignia de la herramienta en la I | Nuevo, 0.50.1 |
| 59–61 | 1–4, Esc, ⌫ y ↩ | Hecho, 0.48–0.49 (↩, 0.51) |
| 62, 62b | ⌘S; ⌘Z y ⇧⌘Z | Hecho, 0.50; nuevo, 0.52 |
| 63 | Las órdenes de las seis herramientas | Hecho desde la 0.48 (llegan a la paleta por `mesaHerramienta`) [Probable: por probar a mano con un atajo] |
| 64 | Las teclas de las ventanitas y del texto en la página | Hecho desde la 0.49 (las prueba `ver_mesa.js`) |
| 65–67, 73, 92, 93 | Lo que ya hacía el visor propio | Ya estaba |
| 68, 71, 72 | Miniaturas al día, el punto de la pestaña, el mensaje magenta | Hecho, 0.49 |
| 69, 74, 81 | La pestaña Marcas, los mensajes de un PDF anotado, leer las marcas | Hecho, 0.48 |
| 70 | La pestaña Mensajes | Hecho desde la 0.49 (es de la página); probada en la puerta 4 y quitada en la 0.54, a petición del usuario (los mensajes del documento, en Marcas; la bandeja, en el panel del Agente del editor) |
| 75–80, 80b | Guardar y la pregunta al cerrar, salir o recargar | Hecho, 0.50 y 0.50.1 |
| 89 | El registro | Hecho lo que ha servido: lo que hace un clic (marca pulsada, nota o cuadro nuevo, nada seleccionado, enlace), las marcas, guardar y, desde la 0.53, el recorte. El de Apple apuntaba además cada clic suelto (herramienta, punto, si había texto); no ha hecho falta para ningún fallo de F4, así que no se copia |
| 90, 94 | Formularios; OCR y VoiceOver | Fuera (no hacen falta; decididos) |
| 91 | Botón derecho; clic fuerte | Hecho, 0.48; el clic fuerte, fuera |
| 12 | El contrato | Hecho (0.48–0.53) |
| 15 | Riesgos | El fallo de Apple con Miniaturas, no copiado; Ajustes, al día; los renglones de todas las páginas (0.48); las marcas tras R3 (0.49, I14); reabrir tras guardar (0.50) |

Resultado (22/12/2026): la prueba a mano de APP.md §21, de 13:53 a 14:16, y el visto bueno del usuario a las 16:11: «Todo
funciona perfectamente», con cuatro retoques (la 0.54). Puerta 4 superada: F4, hecha.

**Notas y cuadros de texto (0.51)** (I13). El icono de las notas (`IconoNota`) se dibuja en un cuadrado de lado 1 de arriba
abajo: el cuerpo, de (0,06; 0,08) a (0,94; 0,70), con las esquinas redondeadas, la cola abajo a la izquierda y dos renglones
(a 0,30 y 0,47, de 0,24 a 0,76); el filo y los renglones, de 0,06 del lado y con el color de la nota por 0,6. Va en la
esquina de arriba a la izquierda del recuadro de la nota, del lado más corto (de 10 a 32 puntos; las de la Mesa, 20), y
derecho en la pantalla aunque la página vaya girada. Sus medidas están copiadas en `casos_marcas.py` (`NOTA_CUERPO`…), que
saca de ellas el color esperado de dos píxeles: si cambia el icono, cambia allí también. La letra de los cuadros
(`CajaTexto`) es CoreText, para medir y para dibujar lo mismo (el visor de Apple mide con `NSString.boundingRect` y dibuja
con `NSString.draw`, también CoreText por debajo); la dibuja el motor en su hilo en el espacio del PDF
(`PintorMarcas.transformacion`), así que gira con la página, como la de PDFium. Lo que se arrastra o sobre lo que se escribe
está en `DiarioMarcas.ocultas`: no es un cambio (no cuenta para guardar ni para el punto de la pestaña), sigue con la
pestaña (I14) y, si se reabre o se cambia de pestaña mientras se arrastra, la marca vuelve a su sitio.

**Dibujo de subrayados y tachados (0.49)** (I13). Hasta la 0.48.1 se los dejaba a PDFium sin el dibujo de su programa
(`FPDFAnnot_SetAP(…, nil)`) y con el color de la Mesa, y PDFium les hacía uno: una raya de 1 punto de lado a lado de cada
renglón, la del subrayado de 0,5 a 1,5 puntos sobre su pie y la del tachado centrada en su mitad, opaca (medido con la
8193, a escala 3). Desde la 0.49 la pinta la Mesa igual (`PintorMarcas.trazos`), también la de los nuevos, que no tienen
anotación en PDFium: los dibuja el diario (I14). El borde suavizado lo hace CoreGraphics en vez de PDFium: puede cambiar
algún píxel del borde, no la raya.

**Dibujo de los resaltados (0.48.1)** (aprobado el 20/12/2026 a las 18:43; I13). Lo que vio el usuario en la 0.48 (tema 9 de
CECO, página 23): bandas más oscuras entre renglón y renglón. Medido en la nube con la 8193 y con su PDF:
- El resaltado (9 cuadriláteros: el título en dos trozos y 7 renglones) lo guardó Acrobat con renglones de 22,4 puntos y
  13 de uno al siguiente: cada uno pisa un 41–43 % del de arriba y del de abajo. Son las cajas holgadas de las letras del OCR
  (de 203,1 a 225,4 en un renglón cuyas letras impresas van de 210,8 a 218,1), no un error de la Mesa.
- La apariencia de Acrobat (igual en el PDF anotado con Vista Previa): `/R0 gs` (CA 0,4), `/R1 gs` (Multiply) y un
  formulario que es un grupo transparente, dentro del cual cada renglón se rellena opaco; el grupo entero se pinta una vez,
  así que donde se pisan dos renglones no se nota. La que hace PDFium al quitarle la suya (0.48) pone la opacidad y el
  Multiply al principio y rellena cada renglón aparte: donde se pisan, el color va dos veces ((242, 206, 117) en vez de
  (249, 231, 174) a escala 3).
- En el corpus: en `ceco-31-ocr-anotado`, 34 de 96 resaltados de varios renglones tienen renglones que se pisan (mediana,
  el 10 % del alto; hasta el 40 %); en `preview-anotado`, 74 de 78 (un 5 %: 0,8 de 15,8 puntos). En De Grauwe, ninguno.
- Arreglo rápido, descartado: cortar los renglones por la mitad de lo que se pisan y que los pinte PDFium. Sin bandas, pero
  PDFium rellena cada rectángulo hasta el píxel entero de fuera, y en cada junta queda una fila pintada dos veces (a escala 3,
  una raya de (242, 206, 117) entre renglones).
- Arreglo limpio, el de la 0.48.1: la Mesa los pinta ella (`PintorMarcas`, CoreGraphics sobre el mapa de PDFium, Multiply
  con la opacidad de ColorMarca): cada marca, un solo trazado con todas sus franjas y un solo relleno, como el grupo de
  Acrobat. Las franjas (`Marcas.franjas`): los trozos de un renglón (se pisan en altura al menos la mitad del más bajo) en
  una franja con la altura de todos y sus tramos unidos donde se tocan; dos renglones que se pisan, también a lo ancho, se
  parten por la mitad de lo que se pisan, primero los más cercanos. Cada renglón acaba así a mitad de camino del de al lado.
  Lo que no cambia, porque viene del OCR: el borde de arriba del primer renglón y el de abajo del último, y los escalones de
  1–2 puntos a la izquierda. Dos marcas distintas que se pisan se suman, como en Acrobat.
- Las franjas son también los renglones de la marca (pulsar, contorno, ancla del menú); el texto de debajo sale de los
  cuadriláteros del fichero. Subrayados y tachados siguen con el dibujo de PDFium (opacos: no se nota si se pisan).
- Al guardar (0.50), una marca que cambie el usuario se escribirá con sus franjas; las demás, como estaban.

**Propuesta de F4** (20/12/2026, como se hizo):
- Quién dibuja: PDFium, todas. Las del fichero, como ahora (`FPDF_ANNOT`); las nuevas o cambiadas, en el documento abierto
  en memoria (`FPDFPage_CreateAnnot`; para cambiar el color de una con apariencia, `FPDFAnnot_SetAP(…, nil)` y
  `FPDFAnnot_SetColor`; para esconderla, `FPDF_ANNOT_FLAG_HIDDEN`), repintando esa página, sus trozos, su versión pequeña
  y su miniatura (lo de `LibrosEnDisco` de esa página deja de valer hasta guardar). El visor dibuja encima solo lo
  pasajero: el contorno de la elegida, lo que se arrastra, el recuadro de recortar y la señal de comentario. Los cuadros
  de texto nuevos, con los renglones que calcula la app (como hoy, T:3674-3686), como objetos de texto Helvetica en un
  sello en memoria; al guardar, `mesa_guardar.py` escribe el FreeText de siempre y el documento se reabre.
- Versiones, una cosa cada una: 0.48, ver y elegir las marcas que ya hay (leerlas al abrir con su color; la pestaña
  Marcas y `mesaIr` con recuadro; la paleta y el menú de `MesaMac`, reutilizados; el aviso `seleccion` y el menú de lo
  seleccionado; clic, doble clic y botón derecho en una marca; crear, cambiar o borrar, «aún no está»; de paso, el fallo
  de Apple con Miniaturas y el texto de Ajustes; a mano: CECO, el de Vista Previa y copiar de una factura, lo que quedó
  de la puerta 3). 0.49, resaltar, subrayar, tachar y mensajes (crear, cambiar modo y color, comentar y borrar, en las
  nuevas y en las que ya había; las que no se han guardado siguen tras R3 y la reapertura; miniaturas al día; prueba
  fija). 0.50, guardar, primero en copias (`mesaGuardar` con `mesa_guardar.py` y un destino; un modo «copias» del
  interruptor de la página; los dos visores; la copia se abre en otra pestaña). 0.51, notas y cuadros de texto (crear,
  elegir, mover, ensanchar y escribir encima, también en los de otros programas; cursores; prueba fija). 0.52, recortar
  (recuadro, imagen sin las marcas, dibujada sin `FPDF_ANNOT`, y la tarjeta; también desde el menú), y la lista entera
  para la puerta 4.
- Para el usuario: (1) doble clic sobre una marca, su comentario (como Acrobat y la Mesa de ahora); fuera de las marcas,
  la palabra (0.46); (2) botón derecho, como el clic, con el menú de la marca o de lo seleccionado (como Vista Previa y
  PDF Expert); (3) las copias, al lado del original con «(copia Mesa)» en el nombre, o en una carpeta aparte. Fuera de
  F4: deshacer, el clic fuerte (Consultar) y los formularios; el recuadro ya estaba fuera (decisión 4 de F3).
- I4 en F4: el contrato se amplía sin cambiar lo que hay (`mesaGuardar` con destino; lo demás, órdenes y avisos que el de
  Apple ya tiene); cambian textos de `mesa.js` (`SIN_TEXTO` con el propio, Ajustes).

## 8. Pruebas

| Capa | Dónde | Cómo | Último resultado |
| --- | --- | --- | --- |
| Entorno de PDFium | Nube | `bash scripts/visor/pdfium_nube.sh <pdfium-linux-x64.tgz> [/tmp/venv-pdfium]`: el Python de ese entorno (llamado `PY` abajo) tiene la versión de la app | 160.0.8193.0 (9/12/2026) |
| Selección | Nube | Copiar el corpus del Mac (`device_stage_files` de `~/.tcee/corpus/*`) a una carpeta y `PY -I scripts/visor/seleccion.py --corpus DIR [--ver DIR2]`; con `--palabras DOC:PAG [texto]` para escribir casos | 23/23 con 160.0.8193.0 (9/12/2026); 28/28 con la regla de la app y los trozos pintados (0.40, 11/12/2026); 35/35 con la regla de columnas (0.41, 11/12/2026) |
| Selección en el Mac | Mac | La línea «Selección en el corpus» de las pruebas al instalar (`probarSeleccionCorpus`, solo informa) | — |
| Casos de coordenadas | Nube | `PY -I scripts/visor/casos_coordenadas.py`: sale con 1 y no escribe si las fórmulas no coinciden con PDFium | 224 + 96 + 32 + 10 coinciden; con la 8193, los mismos casos que con la 8149 |
| Casos del motor | Nube | `PY -I scripts/visor/casos_pdfium.py [--ver DIR]`: se para si el PDFium no es el de `pdfium.conf` | 4 casos (2 páginas × 2 escalas) |
| Casos de los documentos | Nube | `PY -I scripts/visor/casos_motor.py [--pdf RUTA]`: escribe `CasosMotor.swift`; se para si el PDF ya no tiene todos los casos (generadas, guion, error de Unicode, giradas, página vacía; desde la 0.18, 6 entradas de índice, 6 enlaces de tres clases y las búsquedas previstas) | 0.18: 3 páginas, 94 letras, 80 puntos, índice 6, enlaces 6, 12 búsquedas (9/12/2026) |
| Corpus para el Mac | Nube | Copiar el corpus del Mac (`device_stage_files`) y `PY -I scripts/visor/casos_corpus.py CARPETA --salida /mnt/user-data/outputs/…/motor.json`; después, `device_commit_files` a `~/.tcee/corpus/motor.json` | 0.18: 15 documentos, 351 KB, 3,7 s (9/12/2026) |
| Sintaxis de Swift | Nube | `python3 scripts/visor/sintaxis_swift.py --modulos` (todos los de `app/mac` y, desde el 20/12/2026, los nombres repetidos entre ficheros de la app y de las pruebas) | 0 errores y 0 nombres repetidos |
| App del iPad | Nube | `python3 scripts/visor/sintaxis_swift.py --ipad` (0.58, §13: sintaxis de `app/ipad`, nada del Mac, nombres repetidos con el núcleo, las reglas copiadas de MesaLectura iguales e Info.plist; ocho fallos metidos a propósito, los ocho vistos) | 0 problemas (23/12/2026) |
| Guion del iPad | Nube | `bash app/pruebas/ipad.sh` (0.58, §13: Xcode, simulador y PDFium falsos; 33 casos; once fallos metidos a propósito en el guion, los once vistos; los siete de la 0.58.1, con el guion de la 0.58, cinco fallos) | 33/33 (23/12/2026) |
| Instalador | Nube | `bash app/pruebas/instalador.sh` (comandos falsos de Mac y un paquete de PDFium falso; detecta cinco fallos metidos a propósito: no meter la biblioteca, sin rpath, sin arreglo 3, sin comprobar la suma, sin repetir las pruebas sin PDFium; desde la 0.36, también la marca de la prueba fija sin crear o creada sin hacer falta; desde la 0.55, que nunca la crea ni habla de ella y que, sin PDFium, el aviso dice que la Mesa no podrá abrir PDF; contra el instalador de la 0.54, 5 casos fallan) | 11/11 (22/12/2026, 0.55) |
| Prueba fija | Mac, de la 0.36 a la 0.54 (cuando se pedía, desde el 20/12/2026: Pruebas › Prueba fija del visor, o tras instalar con la petición). **Desde la 0.55 (F5), no hay** | `~/.tcee/visor/pruebas/*.json` (los de antes) y las líneas `prueba fija` de `mesa.log`; se comparan con `python3 -I scripts/visor/prueba_fija.py` (§9, «Prueba fija») | La última, con la 0.47 |
| Contrato del puente | Nube | `NODE_PATH=/opt/npm-tools/node_modules node app/pruebas/ver_mesa.js <TCEE> <salida>` | Todo bien (0.55: la Mesa pide siempre el visor propio y Ajustes › Mesa no elige nada; 283 comprobaciones con Chromium), 22/12/2026 |
| Pruebas al instalar | Mac | `scripts/instalar_app.sh`, paso 2b | 842/842 (0.14) y 860/860 (0.15), 8/12/2026; 907/907 (0.16, con PDFium), 1117/1117 (0.17) y 1199/1199 (0.18), 9/12/2026 |
| Corpus en el Mac | Mac | La línea «Corpus del usuario» de las pruebas al instalar (en `app/.instalacion.log`) | 0.17: 3012/3012 en 15 documentos, 1,1 s; 0.18: 3190/3190, 0,7 s (9/12/2026) |
| Resumen de medidas | Nube | `python3 -I scripts/visor/medidas_registro.py <mesa.log copiado> [--desde …]`; desde la 0.55 la app no escribe líneas «medida …»: solo registros de antes | Con la sesión real de la 0.15 (§9) |
| Fluidez y memoria | Mac | Líneas de `~/.tcee/mesa.log` (`medida`, `memoria`, `memoria desglose`, `nitidez`), de la 0.15 a la 0.54; **desde la 0.55 (F5), ninguna**: se miran con el Monitor de Actividad y, si hace falta medir otra vez, con una versión de prueba aparte (§9, «Lo que ya no se mide») | Línea base de Apple, 8/12/2026 (§9) |

Contrato del ejecutable de pruebas:
- Primera línea: `Pruebas del visor: A de T aciertan (casos de …; motor probado con PDFium)` o `(…; sin PDFium: el motor no
  se prueba)`.
- Después, como mucho 30 fallos, uno por línea con `✘`.
- Sale con 0 o 1.
- T = 1199 desde la 0.18: coordenadas 842 (224 × 3: tamaño, dispositivo, ida y vuelta; + 96 + 32 × 2 + 10), medidas 18,
  búsqueda 25 (sin PDFium), dibujo del motor 47 (7 sin PDFium; con él, 4 casos × 9, 2 errores, la imagen y 16 dibujos a
  la vez) y documentos 267 (5 sin PDFium; con él: 2 al abrir; por página, tamaño, 2 de geometría, 2 de texto, una por
  letra, una por punto y una por grupo de puntos, 130 + 52 + 13; índice 7 + 1; enlaces 9; tieneTexto 3; búsquedas 34
  (12 consultas y 22 hallazgos) + 2; un punto suelto, 2 páginas que no existen, 16 hilos, cerrar (2), soltar (2) y un
  fichero que no existe). Sin PDFium, T = 898 (842 + 18 + 25 + 7 + 6).
  Con la 0.17 era 1117 (873 sin PDFium).
- T = 1271 desde la 0.19 [Probable: contado a mano]: lo de la 0.18 y `PruebasLectura.swift`, 48 sin PDFium (cupo 17,
  disposición 22, ayudas de `MesaLectura` 9) y 24 con él (páginas leídas y reciclado, páginas abiertas, imagen ligera igual
  píxel a píxel que `dibujar`, fichero cambiado y cerrar con una página abierta). Sin PDFium, T = 946.
- T = 1287 desde la 0.19.1: 16 más de `probarEncaje` (I12), todas sin PDFium. Sin PDFium, T = 962.
- T = 1289 desde la 0.19.2: 2 más de `probarEncaje` (en píxeles del contexto, escala 1). Sin PDFium, T = 964.
- T = 1293 desde la 0.20: 4 más en `PruebasMedidas.swift` (el desglose, con un bloque de 64 MB en malloc). Sin PDFium,
  T = 968.
- T = 1296 desde la 0.21: 3 más en `PruebasLectura.swift` (`probarImagenSinCopia`). Sin PDFium, T = 971.
- T = 1723 desde la 0.57 [Seguro: las contó el instalador el 23/12, y 1364 sin PDFium]: 8 más, todas sin PDFium, en `PruebasGuardarMarcas.swift` (la herramienta
  en C solo con su aprobación: sin la herramienta 1, sin aprobación 1, la suma 1, aprobada 1, otra suma 1, sin permiso 1; lo
  que dice la aprobación 1; cuándo se pide Python 1). Sin PDFium, T = 1364. `--comparar-pdf` (CompararPDF.swift) no cuenta: solo lo lanza el paso 5.
  Al instalar, el paso 5 (`scripts/instalar_mupdf.sh`), aparte de T: `guardar_dos_caminos.py --visor` y
  `prueba_mesa_guardar.py --c`; si fallan, no se aprueba la herramienta y se instala igual. En la nube (`mupdf_nube.sh`, con la
  rueda de Linux de PyMuPDF 1.26.5, la misma versión de MuPDF que el Mac): `guardar_dos_caminos.py --pdfium` 24 de 24 (la C
  hizo 4 encargos y pasó 1 a Python), con el corpus de la nube (13 PDF) 89 de 89 (17 y 1); `prueba_mesa_guardar.py`, «Todo
  bien» por los dos caminos; `ida_vuelta_guardar.py`, las mismas 2 de las notas (18 × 18) por los dos caminos con 1.26.5 (§1);
  `app/pruebas/instalador.sh`, 16 de 16 (5 casos nuevos); `sintaxis_swift.py --modulos` y `--nucleo`, sin errores.
- T = 1724 desde la 0.57.1: 1 más en `PruebasMarcas.swift` (`letra(deDA:)` con renglones «\r\n» y «\r»), sin PDFium.
  Sin PDFium, T = 1365.
- T = 1715 desde la 0.56 [Probable: contado a mano]: 42 más, todas sin PDFium, en `PruebasGuardar.swift` (E1, el guardado
  del Editor: la huella 3, completo 4, el intercambio de verdad 12, sin intercambio 4, el temporal dentro de temario/.git 2,
  la firma 9 y el vigía 8; las 3 que solo cuentan si no se puede escribir el fichero de prueba, fuera). Sin PDFium, T = 1356 (las mismas
  cuentas que en la 0.54, por casualidad). La página: `ver_guardado.js` (nuevo) y, en Node, `prueba_guardado.js` (APP.md §9).
- T = 1673 desde la 0.55 [Probable: contado a mano]: 42 menos, todas sin PDFium y de lo que era de prueba (F5): 19 en
  `PruebasMedidas.swift` (percentiles 5, resúmenes 2, la racha 2, los atascos 2, la selección 1, el acumulador 6 y el
  ejemplo del desglose con las páginas vivas 1; se quedan el reloj, la memoria y el desglose, 6) y 23 en
  `PruebasLectura.swift` (`probarLineaMalloc` 1, `probarVueltas` 8, `probarSuavizado` 1, `probarRecorte` 1,
  `probarPruebaFija` 7, la cuenta de imágenes vivas 1, las líneas de la racha 3 y `lienzoPorCapas` 1); `probarVaciado`, con
  sus mismas 2, comprueba los 60 s. Sin PDFium, T = 1314. La página (`ver_mesa.js`): el bloque del motor y del lienzo,
  rehecho (6 comprobaciones del visor propio en vez de las 17 de los interruptores), y la de «Recargar ahora», por ⌘R.
- T = 1715 desde la 0.54 [Probable: contado a mano]: 15 más sin PDFium (2 en `probarRecorte`, el plazo de la tarjeta; 13 en
  `PruebasRecarga.swift`: la firma 4, el final 2, el vigía 4 y la fusión 3) y 1 con él (el PDF sustituido mientras está
  abierto). Sin PDFium, T = 1356. La página: 3 cambiadas y 7 nuevas en `ver_mesa.js`.
- T = 1699 desde la 0.53 (contado a mano y confirmado al instalar): 6 más en `PruebasMarcas.swift` sin PDFium (`probarRecorte`) y 1 con él
  (el recorte sin marcas). Sin PDFium, T = 1341.
- T = 1692 desde la 0.52 (contado a mano y confirmado al instalar): 4 más en `PruebasMarcas.swift` (`probarDeshacer`, sin
  PDFium). Sin PDFium, T = 1335. El historial de deshacer es de la página: lo prueba `ver_mesa.js` (18 más).
- T = 1688 desde la 0.51 (contado a mano y confirmado al instalar): 14 más en `PruebasMarcas.swift` (`probarNotasYCuadros`,
  sin PDFium; los casos de `CasosMarcas.swift`, rehechos con más píxeles, en las mismas pruebas). Sin PDFium, T = 1331. En
  la nube, además, `ida_vuelta_guardar.py` con notas y cuadros de texto.
- T = 1674 desde la 0.50.1 (contado a mano y confirmado al instalar con la 0.51): 5 más en `PruebasMarcas.swift`
  (`probarCursorHerramienta`, sin PDFium). Sin PDFium, T = 1317.
- T = 1669 desde la 0.50 (contado a mano y confirmado al instalar): 3 más en `PruebasMarcas.swift` (`probarGuardado`, sin PDFium). Sin
  PDFium, T = 1312. En la nube, además, `python3 -I scripts/visor/ida_vuelta_guardar.py --pdfium /tmp/venv-pdfium/bin/python`
  (guardar y volver a leer) y `python3 -I scripts/prueba_mesa_guardar.py` (el script de guardar).
- T = 1666 desde la 0.49 (contado a mano y confirmado al instalar): 10 más en `PruebasMarcas.swift` (8 sin PDFium,
  `probarDiario`, y 2 con él: la página con un diario y sin él). Sin PDFium, T = 1309.
- T = 1656 desde la 0.48.1 (contado a mano y confirmado al instalar): 4 más en `PruebasMarcas.swift` (`probarFranjas`, sin
  PDFium). Sin PDFium, T = 1301.
- T = 1652 desde la 0.48 (contado a mano y confirmado al instalar): 19 más en `PruebasMarcas.swift` (13 sin PDFium y 6 con
  él, con el PDF de `CasosMarcas.swift`). Sin PDFium, T = 1297.
- T = 1633 desde la 0.47 (contado a mano y confirmado al instalar): 10 más en `PruebasEnlaces.swift`, sin PDFium, y 5 enlaces más en los
  casos de PDFium. Sin PDFium, T = 1284.
- T = 1618 desde la 0.46 (contado a mano y confirmado al instalar): 5 más en `PruebasClics.swift`, sin PDFium. Sin PDFium, T = 1274.
- T = 1613 desde la 0.45.2 (contado a mano y confirmado al instalar): 7 más en `PruebasNotas.swift`, sin PDFium. Sin PDFium, T = 1269.
- T = 1606 desde la 0.45.1 (contado a mano y confirmado al instalar): 3 más en `PruebasRepetidos.swift`, sin PDFium. Sin PDFium, T = 1262.
- T = 1603 desde la 0.45 (contado a mano y confirmado al instalar): 10 más en `PruebasRepetidos.swift` (8 sin PDFium y 2 con él) y 1 más
  en `PruebasCopiar.swift` (de una página a otra, ahora 2). Sin PDFium, T = 1259.
- T = 1592 desde la 0.44 (contado a mano y confirmado al instalar): 13 más en `PruebasCopiar.swift` (12 sin PDFium y 1 con
  él). Sin PDFium, T = 1250.
- T = 1579 desde la 0.43.2 (contado a mano y confirmado al instalar): 5 más en `PruebasLectura.swift` sin PDFium
  (`probarSuperficies`) y 2 con él (la página y un trozo en IOSurface). Sin PDFium, T = 1238.
- T = 1572 desde la 0.43.1 (contado a mano y confirmado al instalar): 4 más en `PruebasSeleccion.swift` (`probarAlBorde`:
  `AlBorde.paso`). Sin PDFium, T = 1233.
- T = 1568 desde la 0.43 (contado a mano y confirmado al instalar): 3 más en `PruebasLectura.swift` (filas alineadas y sRGB
  de la imagen ligera; filas alineadas de los trozos), solo con PDFium. Sin PDFium, T = 1229.
- T = 1565 desde la 0.42 (contado a mano y confirmado al instalar): 12 más en `PruebasSeleccion.swift` (`probarAlBorde`).
  Sin PDFium, T = 1229.
- T = 1553 desde la 0.41 (contado a mano y confirmado al instalar): 25 más en `PruebasSeleccion.swift` (la regla de
  columnas con una tabla de 3 × 3 hecha a mano, 20; R6 con los trozos, 5). Sin PDFium, T = 1217.
- T = 1528 desde la 0.40 (contado a mano y confirmado al instalar): 134 más en `PruebasSeleccion.swift` (orden, tramos y página cercana
  16; la letra de un punto 92: los 80 de `CasosMotor.swift`, la regla v0 con 7 y 5 más; lo que se pinta 16; R6 8; con
  PDFium, 2: la rejilla de puntos frente al motor y que se compararon más de 1000). Sin PDFium, T = 1192.
- T = 1394 desde la 0.39: 1 más en `probarLienzoCapas` (`MesaLectura.lienzoPorCapas`: sin valor, `capas` o vacío, por
  capas; `ahora`, el de antes). Sin PDFium, T = 1060.
- T = 1393 desde la 0.38: 1 más en `probarVueltas` (una vuelta de 20 ms: de más de un fotograma y no larga; las partes
  sumadas y `resumenLentas`) y 1 en `probarLienzoCapas` (`sitioTrozo`: un trozo de 512 px a ×2 mide 256 pt;
  `sitioHallazgo`). La de `probarPruebaFija` comprueba además las nuevas de `MedidaFase` y su línea. Sin PDFium, T = 1059.
- T = 1391 desde la 0.37: 1 más, `probarLienzoCapas` (la zona con vistas de página: lo visible y media pantalla más arriba
  y abajo; `LienzoCapas` es un `LienzoLectura`, comprobado al compilar). Sin crear vistas: crear vistas de AppKit en el
  programa de pruebas, sin aplicación, no se había hecho nunca y podría parar la instalación. Sin PDFium, T = 1057.
- T = 1390 desde la 0.36.2: 1 más en `probarPruebaFija` (`encajar`: cabe en 1920 × 1055; en 1133 × 700, más pequeño,
  897 × 646; en una pantalla a la izquierda, en coordenadas negativas) y 1 en `probarImagenQueCabe` (al alejar, la pequeña
  y no la de 4096 px; solo la grande, ninguna; con una más pequeña, esa, estirada; al acercar, la más grande; la justa;
  ninguna sin imágenes; la versión pequeña vale siempre, también a ×1 y zoom 0,1). Sin PDFium, T = 1056.
- T = 1388 desde la 0.36.1: 1 más en `probarPruebaFija` (la pantalla: la más nítida, entre ellas la de la app, la primera
  si no es ninguna de ellas, ninguna sin pantallas) y el plan con calentar (5 pasos sin fase antes de bajar, 86,5 s, 9
  pellizcos medidos). Sin PDFium, T = 1054.
- T = 1387 desde la 0.36: fuera las 2 de `probarRetenido` (con la regla de la 0.35) y 5 en `probarPruebaFija` (el plan:
  fases en orden, 9 pellizcos, 3 de 8 a 0,1, 79,5 s y bajar hasta 0,6; el procesador del Mac, también con el contador de
  32 bits dando la vuelta; el desplazamiento y el zoom de cada instante, sin pasarse; lo medido en una fase con dos rachas
  y dos muestras; el resumen no válido y el JSON de ida y vuelta). Lo de AppKit (el panel, los relojes, el MesaLectura de
  la prueba) se ve en el Mac, en el registro. Sin PDFium, T = 1053.
- T = 1384 desde la 0.35: 3 más: 2 en `probarRetenido` (`ajustar` no saca lo protegido ni la recién llegada y no apunta
  `pasado`; `repartoAdelanto` con 100 y 200 MB retenidos de 256, y sin adelanto) y 1 en `probarRecorte` (arriba, en medio,
  con el sitio desplazado, entera y fuera). En `probarVueltas`, `usados tras recortar`. Sin PDFium, T = 1050.
- T = 1381 desde la 0.34: 1 más, `probarSuavizado` (ninguno si es exacta; bajo al encoger la de 4096 px a zoom 1,74 y la
  de 3529 px a 0,52, también con el sitio volteado; alto al agrandar la pequeña o si cabe casi igual). En `probarVueltas`,
  la vuelta cuenta las encogidas con el suavizado bajo y su línea lo dice. Sin PDFium, T = 1047.
- T = 1380 desde la 0.33: fuera las 2 de `Grises` (con las letras más negras); 1 más en `probarLibrosEnDisco` (la carpeta
  vieja de las negras se borra al preparar el libro, y nada más: quedan sus pequeñas y su texto) y 7 en `probarVueltas`
  (con un reloj de prueba: las cuatro partes de una vuelta larga, lo nuestro, lo pintado y la mayor estirada; sin racha
  o sin despertar no cuenta, y sin marcas todo es atender; la línea; el resumen; 30 líneas por racha y empezar a cero; la
  suma del cupo y la racha con lo de más). Los observadores del bucle de verdad solo se ven en el Mac, en el registro.
  Sin PDFium, T = 1046.
- T = 1374 desde la 0.32: 8 más en `probarLibrosEnDisco` (la tabla de γ 1,5: 128 → 91, 200 → 177, 0 y 255 igual, y
  creciente; su paso por un mapa BGRA, sin tocar el alfa; el orden de la preparación; la huella de «abc»; una pequeña en
  JPEG que se guarda, se lee y se encuentra; el texto guardado y leído, solo con las mismas páginas; el recorte a tres; la
  racha con las del disco), en una carpeta temporal que se borra. Sin PDFium, T = 1040.
- T = 1366 desde la 0.31: 1 más en `probarLineaMalloc` (la línea dice «=1 puesto al arrancar», «como viene» sin él y
  «no lo activa» con otro valor). Sin PDFium, T = 1032.
- T = 1365 desde la 0.30: 3 más en `probarDespacho` (las constantes: 2 en camino, 1 buena, 6 pantallas; la cola da la
  primera que vale, quita lo que sobra y guarda lo saltado; paso a paso B5, P7, nada, B6, P8, y con un trozo en camino,
  solo una pequeña). Sin PDFium, T = 1031. Con `--apartada <pdf> <ajuste>`, el programa no prueba nada: imprime una línea
  `Memoria apartada (ajuste): …` y sale con 0 (§9, «Memoria apartada: medida en el Mac»).
- T = 1362 desde la 0.29: 2 más en `probarBusqueda` (con la consulta y el plegado ya hechos, lo mismo que `buscar`; la
  cuenta, sin solaparse) y 3 en `probarBuscarLectura` (`primerHallado`, `pasoHallado`, `sinLetras`). Sin PDFium, T = 1028.
- T = 1357 desde la 0.28.2: 2 más en `probarMiniaturas` (`origenParaVerEntera`: la celda de 1000 a 1227, entera en lo
  visible desde 900, no se mueve; a medias al pie, desde 500, pasa a 631; cortada arriba, a 996; si no cabe, 996; al
  final del lienzo, 4400). Sin PDFium, T = 1023.
- T = 1355 desde la 0.28.1: 2 más en `probarMiniaturas` (`origenCentrado`: la celda de 400 a 627 en 600 puntos empieza en
  214; al principio, 0; al final de un lienzo de 5000, 4400; con el lienzo más corto que el panel, 0). Sin PDFium, T = 1021.
- T = 1353 desde la 0.28: 7 más en `probarMiniaturas` (A4, apaisada y cuadrada en 279 pt: 139 × 196 en x = 70, 150 × 106
  y 150 × 150 en x = 65, celdas seguidas, 559 pt en total; las que tocan una zona; en qué celda cae un clic; panel de 100
  pt y sin páginas; `ordenDibujos` con miniaturas, sin repetir; `sobranAlLlegar`: la buena no tira la pequeña ni los
  trozos, la pequeña no tira nada, un trozo tira el mismo trozo a otra escala). Sin PDFium, T = 1019.
- T = 1346 desde la 0.27: 3 más en `probarTrozos` (cuadrícula de 595 × 842 pt a 4: 3 × 4 trozos, el último de 332 ×
  296 px; los que tocan una zona; lo que se sale se recorta), 1 en `probarAyudasMesaLectura` (`ordenDibujos` con lejos y
  trozos) y, con PDFium, 2 en `probarTrozosMotor` (la página 1 del PDF del motor a 3, 1200 × 900 px: los trozos 1 y 2,
  de 1024 y 176 px de ancho, son la misma parte de la página entera, byte a byte). Sin PDFium, T = 1012.
- T = 1340 desde la 0.26: 3 más en `probarAyudasMesaLectura` (`escalaPequena`; `ordenDibujos`: pequeñas de las páginas
  sin nada antes que las buenas, visibles antes; `ColaDibujos.siguiente` salta lo que sobra); las dos de `lineaRacha`, con
  páginas en blanco e imágenes llegadas. Sin PDFium, T = 1008.
- T = 1337 desde la 0.25: 2 más en `PruebasMedidas.swift` (`VigiaAtascos.vuelta`: 26 y 34 ms de retraso son atascos, 16
  no; y su resumen) y 2 en `probarAyudasMesaLectura` (`lineaRacha`, con y sin pellizco). Sin PDFium, T = 1005.
- T = 1333 desde la 0.24: 4 más en `probarImagenSinCopia` (con una imagen de 64 MB de `MemoriaPagina`, la huella sube al
  menos 48 MB y malloc en uso menos de 8, y al soltarla la huella baja al menos 48 en el acto, hasta tres intentos; 12
  imágenes de 16 MB hechas y soltadas: la huella, menos de 32 MB por encima) y 1 en `PruebasMedidas.swift` (la cuenta de
  `Desglose` con páginas). Las de antes de `imagen(sinCopia:)` reservan ya con `MemoriaPagina`. Sin PDFium, T = 1001.
- T = 1328 desde la 0.23.1: 2 más en `probarAncho` (`VistaLectura.origenX`). Sin PDFium, T = 996.
- 0.23, sin pruebas nuevas (R4 es AppKit y Dispatch; se comprueba en el Mac con el menú Pruebas): T = 1326.
- 0.22.2, sin pruebas nuevas (el lienzo nuevo es AppKit; se comprueba en el Mac con el contador de imágenes vivas): T = 1326.
- T = 1326 desde la 0.22.1: 1 más en `probarImagenSinCopia` (la cuenta de imágenes vivas sube y baja; hasta tres intentos
  por si otro hilo suelta una imagen en medio). Sin PDFium, T = 994.
- T = 1325 desde la 0.22 (contadas con un script): en `PruebasLectura.swift`, 22 más sin PDFium (`probarVaciado` 15:
  las dos esperas, las cuentas con un reloj de mentira y `posicionReabierta`; `probarFoto` 7: cabe en 1 MiB y en un
  tercio, forma, no agranda, sin bytes no hay, colores) y 7 con él (`probarReabrir`). Sin PDFium, T = 993. Lo de AppKit
  (`aLaVista`, la foto en pantalla, el temporizador, reabrir de verdad) se comprueba en el Mac con el registro.
- 0.19.3, sin pruebas nuevas: el pellizco depende de AppKit (`willStartLiveMagnify`, los cambios de `bounds`) y del reloj;
  se comprueba en el Mac, a ojo y con «peticiones durante el pellizco» de la línea `nitidez`.
- Después de los fallos, desde la 0.17, la línea `Corpus del usuario (solo informa; no cuenta para instalar): A de T
  coinciden con la nube en N documentos[; apartados: …]; S s` y como mucho 15 diferencias con `≠`. No cambia el código de
  salida: una diferencia ahí pide mirarla, no fabricar la app sin PDFium. Sin `motor.json` o sin PDFium, nada. Por
  documento: páginas y tamaños de todas; por página de muestra: caja y giro, cuentas, huella de las letras, cada letra
  de ejemplo (las cajas, solo con la fuente incrustada) y cada punto con tolerancia 5 y 20. Desde la 0.18, por documento
  el índice entero y `tieneTexto`, y por página de muestra los enlaces y hasta tres búsquedas sacadas de su texto (una
  palabra con tilde escrita sin ella en mayúsculas, una palabra partida escrita entera, dos palabras a los lados de un
  salto; si no, una palabra larga): cuántos hallazgos y, de los 50 primeros, primera y última letra y cuántos recuadros.
  Los campos nuevos son opcionales: un `motor.json` de la 0.17 sigue valiendo.
- Se compila con `-Onone -parse-as-library`, el mismo SDK que la app (`SDK_USADO`) y sin `TCEE.swift`.
- Grupos nuevos: un fichero `Pruebas/PruebasX.swift` con `func probarX(_ r: inout ResultadoPruebas)`, que se llama desde
  `PruebasVisor.main()`.

Datos privados: los PDF, los textos esperados del corpus y `motor.json` no entran en git ni en el repositorio. En la nube
solo se usan en copias de trabajo.

El PDF de `CasosMotor.swift` lleva una fuente Tipo 3 (glifos rectangulares definidos en el propio PDF, con `/ToUnicode`
salvo para la «x»): con una fuente sin incrustar, las cajas dependerían de la fuente que ponga cada ordenador (§10).

## 9. Medidas y presupuestos de rendimiento

**Lo que ya no se mide (0.55, F5).** Desde la 0.55, la app no escribe ninguna línea de medida en `mesa.log`: ni `medida …`
(abrir, primer dibujo, desplazar, seleccionar, cerrar; también la del visor propio), ni `lectura vuelta larga`, ni `memoria
<evento>` (R8, con la periódica de cada 30 s) ni `memoria desglose`, ni `nitidez`, ni `pdfium` (la de `probarPDFium`, con la
imagen `~/.tcee/pdfium/ultima-pagina-1.png`), ni la de `memoria malloc`, ni las de la prueba fija. Tampoco hay modo de medida
(`~/.tcee/medir-visor`), menú Pruebas (los avisos de memoria fingidos) ni prueba fija (§8). Se quedan las líneas de lo que hace
el usuario y de lo que pasa en los documentos (`lectura abrir`, `cerrar`, `marcas`, `copiar`, `buscar`, `recorte`,
`recargada`, `volver`, `preparada`, `vaciar`, `aviso de memoria`, `motor de la Mesa`…), algunas con lo que tardó: no son de
prueba. Lo de abajo queda como registro de lo medido y de cómo: si hiciera falta medir otra vez, en una versión de prueba
aparte, desde la historia de git (la 0.54, `902b77b`, lo tiene todo). Decisión del usuario del 9/12/2026, 12:06: «Deberemos
quitarlo al acabar, no lo olvides, pues así nos aseguraremos de que sea una APP en producción».

La 0.15 apunta en `~/.tcee/mesa.log` estas líneas del visor de Apple. Las definiciones valen también para el visor propio:
se medirá igual para comparar.

| Línea | Cuándo | Qué mide | Cómo |
| --- | --- | --- | --- |
| `medida abrir doc=N páginas=P X MB: …` | Siempre, al abrir | `cargar` (`PDFDocument(url:)`, en segundo plano); `preparar` (lo que hace la Mesa con todas las páginas: marcas, texto, enlaces, avisos de PDFKit); `mostrar` (`mostrar(n)` en el hilo principal); `primera vista` (desde que se pidió abrir hasta la vuelta siguiente del bucle principal, después de la primera pasada de dibujo); memoria (phys_footprint) | `Medidas.ahora()` = `systemUptime` en ms |
| `medida primer dibujo doc=N: T ms …` | Con modo de medida | Desde que se pidió abrir hasta que termina el primer dibujo de PDFKit a escala ≥ 0,5 | `PaginaMedida.draw(with:to:)` |
| `medida desplazar doc=N: …` | Siempre | Racha de desplazamiento o zoom (cambios de la parte visible; se cierra tras 600 ms sin cambios): duración, cambios, peor hueco entre dos cambios, tirones (> 50 ms), páginas; desde la 0.25, `atascos (> 16.7 ms): A, parado P ms, peor retraso R ms` (`VigiaAtascos`); con modo de medida, los dibujos de PDFKit hechos desde la línea anterior | `NSView.boundsDidChangeNotification` del `NSClipView` |
| `medida desplazar doc=N (visor propio): …` | Siempre (0.25) | Lo mismo en el visor propio (misma regla de rachas y atascos), más `pintar el lienzo` (cada `LienzoLectura.draw`, en el hilo principal: n, p50, p95, peor), `zoom` del último cambio y `con pellizco` si lo hubo; desde la 0.26, `páginas pintadas en blanco E` (cada página pintada sin imagen) e `imágenes llegadas: pequeñas S, buenas B`; desde la 0.27, también `trozos T`; desde la 0.33, al final, `vueltas largas (> 50 ms): V, parado P ms, la peor …` (`VigiaVueltas.resumen`) e `imágenes del motor vivas fuera del cupo F (M MB)` (en la 0.33, también `lienzo preparado`, que salía vacío) | `MesaLectura.movido` (el mismo aviso del `NSClipView`) |
| `lectura vuelta larga doc=N: …` | Desde la 0.33, en cada vuelta del hilo principal de más de 50 ms durante una racha (como mucho 30 por racha) | La vuelta, de despertarse a dormirse, partida en `atender` (eventos, temporizadores, cola principal; `nuestro`: llegadas, movimiento y pellizco; `llegaron N nítidas`), `antes de Core Animation`, `Core Animation` y `después`; `pintar el lienzo` (lo que tardó `LienzoLectura.draw` en esa vuelta), las páginas pintadas y las `estiradas` (Mpx y la mayor; desde la 0.34, cuántas `con suavizado bajo`) | `VigiaVueltas`: observadores del bucle principal (`.afterWaiting` y `.beforeWaiting` con los órdenes mínimo, 1 999 999, 2 000 001 y máximo) |
| `medida seleccionar doc=N: …` | Siempre, por arrastre | `visor`: del evento de arrastre (en el monitor local, antes que PDFKit) al `PDFViewSelectionChanged` que provoca; `espera del evento`: desde `NSEvent.timestamp` hasta el monitor | Monitor de eventos de `MesaMac` |
| `medida cerrar doc=N: memoria …` | Siempre, un segundo después de cerrar | Memoria que queda; con modo de medida, los dibujos (escala ≥ 0,5) y las miniaturas desde la línea anterior | `asyncAfter` de 1 s |

**Modo de medida.** Mientras existe `~/.tcee/medir-visor`, `abrir` pone `DelegadoMedidas` como delegado del `PDFDocument`
antes de tocar ninguna página. `classForPage()` devuelve `PaginaMedida`, que mide `super.draw(with:to:)` y su escala (la de
la CTM, `hypot(a, b)`).

Limitaciones del modo de medida:
- [Probable] Altera algo el camino de dibujo de PDFKit, que con la subclase dibuja por ese método. Para comparar, las líneas
  `abrir` y `desplazar` también se apuntan sin modo de medida.
- Si `PDFDocument(url:)` crea alguna página al iniciarse, esa página es `PDFPage` y no se mide. Si no sale la línea
  `primer dibujo`, puede ser por esto.

El fichero lo pone y lo aparta Claude por el puente. Puesto el 8/12/2026 a las 23:08 y apartado a las 23:40, hora de Madrid (la VM del puente da
las horas de los ficheros en UTC).

**Protocolo con el usuario** (unos 5 minutos; texto para él en `APP.md` §21):
1. Abrir `libro-degrauwe` (el original de Bibliografía) y esperar a ver la página 1.
2. Bajar con el trackpad hasta el final y volver arriba.
3. ⌘+ dos veces, bajar unas páginas y ⌘0.
4. Seleccionar arrastrando un párrafo y unas filas de una tabla.
5. Cerrar y volver a abrir el libro, cinco veces.

**Línea base de Apple** (0.15; sesión del 8/12/2026, 23:10–23:25; MacBook Air con Apple silicon, macOS 26.5.2;
`medidas_registro.py --desde "2026-12-08 23:10"`). El usuario siguió el protocolo con `libro-degrauwe` (cinco aperturas,
una tras reabrir la app a las 23:20) y además usó el artículo del KOF (`kof-tablas`, dos aperturas) y resaltó mucho.

| Medida | Apple (0.15) | Nota |
| --- | --- | --- |
| Abrir `libro-degrauwe`: primera vista | 165–354 ms, mediana 316 ms | `preparar` (código de la Mesa, recorre las 257 páginas) se lleva 150–318 ms; `cargar`, 6–17 ms |
| Abrir `libro-degrauwe`: primer dibujo | 208–593 ms, mediana 541 ms | |
| Abrir `kof-tablas` | Primera vista 53 y 265 ms; primer dibujo 311 y 578 ms | La segunda vez, `cargar` 135 ms, con 1 GB en uso |
| Desplazar | 116 rachas, 229,6 s, 12 218 cambios; 342 «tirones», peor hueco 617,7 ms | No vale: ver abajo |
| Dibujar (PDFKit, por llamada a `draw`) | Mediana de los p50 2,7 ms; peor p95 121,8 ms; peor 214,2 ms (10 819 dibujos) | Mosaicos en segundo plano: uno lento no para el desplazamiento, deja un hueco en blanco |
| Seleccionar (63 arrastres) | Visor: mediana de los p50 16,8 ms, peor 33,5 ms. Espera del evento: 10,6 ms y 88,8 ms | Solo donde PDFKit ve texto |
| Memoria 1 s después de cerrar | 112 → 78 → 230 → 691 → 1009 → 621 → 1153 → 1128 MB | Empezó en 29 MB (61 MB tras reabrir); al final, 1128 MB sin nada abierto |

**Lo que no vale de la 0.15.** Un «tirón» es un hueco de más de 50 ms entre dos cambios de la parte visible dentro de una
racha, y la racha solo se cierra tras 600 ms quietos. Entre dos gestos del trackpad hay huecos así sin que nada se atasque: en
la racha del peor hueco (617,7 ms), los dibujos de PDFKit tuvieron p95 9,8 ms y peor 14,7 ms. Las líneas «desplazar» sirven
para contar rachas, páginas y dibujos, no atascos.

**Medidas que faltan para la puerta 2**, iguales para los dos motores (se hacen en F2, con el protocolo común):
- Atascos del hilo principal: un temporizador cada 8 ms en el bucle principal mientras dura la racha; cuenta los retrasos
  de más de un fotograma (16,7 ms; la pantalla del Air va a 60 Hz) y el peor. Hecho en la 0.25 (`VigiaAtascos`), en los dos
  visores.
- Tiempo en blanco: lo que una parte visible de una página tarda en estar dibujada a la escala de la vista. En el visor
  propio se apunta al acabar cada mosaico. **Descartado el 10/12/2026 (12:08) por el usuario**, tras la 0.25: «No sé si
  esto es necesario. Yo lo veo bien tal y como está». Se mira a ojo en la sesión de la puerta 2. En el de Apple no hay de dónde sacarlo; la alternativa común es contar
  fotogramas con página en blanco en un vídeo de pantalla con el mismo protocolo [Probable].

**Presupuestos del visor propio** (puerta 2):

| Medida | Apple (0.15) | Visor propio |
| --- | --- | --- |
| Abrir `libro-degrauwe`: primera vista | Mediana 316 ms | ≤ 316 ms |
| Abrir `libro-degrauwe`: primer dibujo | Mediana 541 ms | ≤ 541 ms |
| Desplazar: atascos del hilo principal | 0.25 (orientativo): bajando deprisa, 1 atasco (17,4 ms) en 11,9 s; despacio, 1 (21,0 ms) en 4,5 s | Igual o menos que Apple con la misma medida (`VigiaAtascos`). 0.25 (orientativo): bajando deprisa, 0 en 4,8 s; leyendo y con pellizco, 1 (68,4 ms) en 72 s |
| Desplazar: tiempo en blanco | Sin medir. En los vídeos, página en blanco o a medio dibujar en 9 de 61 fotogramas | No se mide en el registro (usuario, 10/12/2026, 12:08: «No sé si esto es necesario. Yo lo veo bien tal y como está»): se mira a ojo en la sesión de la puerta 2, bajando deprisa con los dos visores |
| Dibujar | Por mosaico: p50 2,7 ms, p95 hasta 121,8 ms | No se compara directamente (otro troceado); cuenta el tiempo en blanco |
| Memoria 1 s tras cerrar todo | 1128 MB sin nada abierto | Vuelve cerca de la de antes de abrir (margen por fijar en F2) |
| Seleccionar: visor | Mediana de los p50 16,8 ms; peor 33,5 ms | ≤ 16,8 ms; peor ≤ 33,5 ms |

[Probable] Parte del coste de Apple con `libro-degrauwe` es el análisis con Vision de las páginas 215–257 (§11). Si el visor
propio reconoce esas páginas, la comparación es justa; si no, hay que decirlo al comparar.

### Memoria (9/12/2026, antes de F2)

Encargo del usuario (§1). Lo que se le llevó, en llano y con fuentes: pestaña «Memoria del visor» del Plan. **Las cifras de
la propuesta no valen hasta que él decida.**

**Medida en la nube** con la 8193 (`scripts/visor/memoria_pdfium.py`, escala ×2): cada página se carga, se lee su texto, se
dibuja y se suelta; «retenido» es el montón de malloc en uso (`mallinfo2`) con todas las páginas ya soltadas.

| Documento | Páginas | Retenido tras leerlo entero | Por página | Página: 1.ª lectura (p90) | Con lo retenido | Reabrir |
| --- | --- | --- | --- | --- | --- | --- |
| `libro-degrauwe` | 257 | 249 MB | 1,0 MB | 26 ms (60) | 19 ms | 2 ms |
| `ceco-31-ocr-anotado` | 58 | 127 MB | 2,2 MB | 33 ms (52) | 26 ms | 1 ms |
| `preview-anotado` | 71 | 13 MB | 0,2 MB | 13 ms (19) | 12 ms | 1 ms |
| `tema-3A43` | 33 | 7 MB | 0,2 MB | 5 ms (12) | 4 ms | 0 ms |
| `kof-tablas` | 32 | 5 MB | 0,2 MB | 5 ms (6) | 4 ms | 1 ms |
| `dos-columnas-jie` | 13 | 3 MB | 0,2 MB | 8 ms (11) | 8 ms | 0 ms |

- PDFium guarda en el documento lo que lee de cada página y no lo suelta con `FPDF_ClosePage` ni `FPDFText_ClosePage`,
  solo con `FPDF_CloseDocument` (después, ≈ 0). Crece en línea recta con las páginas leídas (libro: 27 MB a las 25, 96 a
  las 100, 187 a las 200) y no vuelve a crecer al releer: está acotado por el documento, no es una fuga sin fin.
  [Probable] Son sobre todo fuentes: pasa igual sin dibujar (`ceco-31`: 120 de los 127 MB solo leyendo el texto) y estos
  escaneados con OCR llevan muchas incrustadas (`pdffonts`: 2275 en el libro, unas 9 por página; 738 en `ceco-31`, unas
  13). Es el problema 669 de PDFium (2017), al que su equipo respondió que se cerrara y reabriera el documento; el arreglo
  de 2016 «Fix fonts leaking on ClosePage» (Chrome, 660 → 100 MB con un PDF de 670 páginas) no lo evita en la 8193.
- Reabrir cuesta 0–2 ms y lo retenido acelera poco (libro: 26 → 19 ms de mediana por página). Reciclar el documento es barato.
- Una página abierta con su texto (`FPDF_PAGE` + `FPDF_TEXTPAGE`): 0,3–1,1 MB. `LetraPDF` ocupa unos 104 B [Probable:
  stride calculado a mano, sin compilador], unos 0,4 MB una página de 4000 letras.
- glibc no devuelve al sistema lo soltado: el RSS siguió en 326 MB tras cerrar el libro y bajó a 32 MB con `malloc_trim`.
  Por eso aquí se mide el montón en uso, no el RSS. En el Mac, el equivalente es `malloc_zone_pressure_relief(nil, 0)`
  [Probable]; F2 comprobará con la huella (phys_footprint) que la memoria baja de verdad.
- Las cifras del Mac serán algo distintas (otro asignador, otras fuentes de sustitución) [Probable].

**Otros visores** (fuentes en la pestaña): pdf.js guarda las 10 últimas páginas dibujadas (`DEFAULT_CACHE_SIZE`; 20 hasta
2014) y limita cada lienzo a `maxCanvasPixels` (16,7 Mpx); con escaneados acumuló memoria años (Mozilla, fallo 962351). pdfrx:
`maxImageBytesCachedOnMemory` 100 MB, sin garantía. Chrome: solo las páginas visibles cargadas (`PDFiumPage::Unload` de las
demás). MuPDF: un almacén único con límite en bytes (`FZ_STORE_DEFAULT` = 256 MB), fuera lo menos usado, y si falla una
reserva, suelta y reintenta. Okular: perfiles según la memoria libre (Greedy, hasta el 50 %), con quejas de 1 GB tras 200
páginas. Zotero: número fijo de pestañas cargadas. DevExpress 300 MB; Telerik, número de páginas; Nutrient (Android), 1/4 del
montón disponible. macOS: aviso de presión de memoria, `NSCache` y memoria purgable.

**Reglas de memoria** (aprobadas por el usuario el 9/12/2026: B2, B4, C1, E y F entre las 11:34 y las 12:06; A2 y D a
las 12:32, «Vale. Vamos a probarlo»). El texto para él, con lo que puede notar en cada una y qué sería un fallo, está en la
pestaña «Memoria del visor» del Plan con los mismos números: si cambia una regla, se cambian las dos. Las cifras son de
partida y fijas (C1: no dependen de la memoria del Mac); si las medidas de F2 piden cambiarlas, se le avisa antes.

Términos:
- *Pestaña a la vista*: la activa de la Mesa mientras la app muestra la sección Mesa; como mucho una. La ventana tapada
  por otra o con la app en segundo plano sigue contando como a la vista (el usuario lee PDF mientras escribe en VS Code).
- *Página leída*: índice distinto cargado con `FPDF_LoadPage` en ese `DocumentoPDFium` desde que se abrió o se recicló,
  por cualquier motivo (dibujo, miniatura, letras, búsqueda, enlaces). Lo lleva el documento, dentro de la cola.
- *Imagen*: entrada del cupo, con clave (documento, página, escala, recuadro en píxeles) y coste ancho × alto × 4 B.

| Regla | Contrato | Rastro en la línea `memoria` (R8) |
| --- | --- | --- |
| R1 Cupo | 256 MiB (268 435 456 B) para todas las imágenes de todos los documentos: páginas, mosaicos y miniaturas (las fotos de R3 van aparte). Protegidas: las que están en pantalla en la pestaña a la vista (páginas y miniaturas visibles); nunca salen, aunque solas pasen del cupo. Si una nueva no cabe, salen las no protegidas que llevan más tiempo sin mostrarse (LRU por última vez en pantalla). Adelanto, solo en la pestaña a la vista y después de lo visible: una altura de vista arriba y otra abajo, a la escala actual. Zoom: la imagen de la escala anterior se muestra estirada hasta que llega la nueva, y entonces se suelta (desde la 0.28, salvo la versión pequeña, que es también la miniatura: sale por LRU); durante un pellizco, desde la 0.19.3, las visibles se piden al zoom del momento como mucho cada 0,15 s, sin adelanto. Página de más de 16 777 216 px a la escala (≈ 290 % en A4 con pantalla ×2): mosaicos (tamaño por fijar en F2), solo de lo visible y del adelanto, sobre una imagen de fondo de la página entera de ≤ 2 Mpx | `cupo U/256 MB (N imágenes, P protegidas)` en cada línea; `cupo pasado por lo protegido` si ocurre |
| R2 Reciclar | Con 100 páginas leídas, en la cola y entre dos trabajos (no espera a que el usuario pare: en un desplazamiento largo no pararía): cerrar las páginas abiertas (R5), `FPDF_CloseDocument`, `FPDF_LoadDocument` del mismo camino, cuenta a cero. Solo si tamaño y fecha de modificación del fichero son los de la apertura y la reapertura da el mismo número de páginas; si no, no se recicla (se apunta) y el documento sigue así hasta cerrarse o vaciarse (R3) | `reciclar doc=N: huella A → B MB` / `reciclado omitido doc=N: motivo` |
| R3 Vaciar | Al dejar de estar a la vista: foto de lo visible (~1 MB, escala reducida), fuera del cupo, y temporizador de 60 s (desde la 0.22, hecho; en las versiones de prueba, 5 s, pedido por el usuario: §1; desde la 0.55, 60 s, no los 120 previstos: el usuario, 22/12/2026). Si vuelve antes, se cancela y la foto se tira. A los 60 s seguidos: R5, cerrar el documento en PDFium y soltar sus imágenes, sus letras (R6) y su texto (R7). Se conservan página, punto de la página, zoom, marcas y resultados de búsqueda. Al volver: foto al instante, reabrir, dibujar lo visible, soltar la foto. Si el fichero cambió, se abre el nuevo; si la página ya no existe, la última | Hasta la 0.54, `memoria vaciar pestaña doc=N (…)` / `memoria volver pestaña doc=N (T ms hasta la página nítida)`; desde la 0.55, `lectura vaciar doc=N (60 s sin verse): I imágenes fuera del cupo; foto de P páginas, K KB[; lienzo nuevo]`; además, `lectura volver doc=N: reabierta en T ms[; el fichero cambió…]` |
| R4 Avisos | (Desde la 0.23, hecho; hasta la 0.54, el menú Pruebas los fingía.) `DispatchSource.makeMemoryPressureSource(eventMask: [.warning, .critical])`. `.warning`: soltar del cupo todo lo no protegido, R2 en todos los documentos (mismas condiciones) y `malloc_zone_pressure_relief(nil, 0)`. `.critical`: además, R3 inmediato en las pestañas que no están a la vista, y soltar letras (R6) y textos (R7) salvo los de la pestaña a la vista | Hasta la 0.54, `memoria aviso` / `aviso grave`, con la huella antes y después; desde la 0.55, `lectura aviso de memoria[ grave] de macOS: I imágenes fuera del cupo[; V pestañas vaciadas]; R documentos reciclados`, sin medidas |
| R5 Páginas abiertas | Entre trabajos solo quedan abiertas (`FPDF_PAGE`, y su `FPDF_TEXTPAGE` si hace falta) las páginas visibles de la pestaña a la vista, guardadas en su `DocumentoPDFium` y usadas solo en la cola, como hace Chrome. Las demás se cargan y se cierran dentro de cada trabajo. Antes de reciclar, vaciar o cerrar, se cierran todas | `pdfium D docs (páginas abiertas …)` |
| R6 Letras | `TextoPagina` de las 10 últimas páginas usadas, en total (no por documento), LRU. En F2 las usa la búsqueda (recuadros de los hallazgos); desde F3, seleccionar y resaltar. (0.29: la búsqueda no las necesita, guarda los recuadros al buscar. Hecha en la 0.40: `LetrasRecientes`, para seleccionar; fuera las de un documento al cerrarlo o vaciarlo; con el aviso grave, solo las de la pestaña a la vista. Desde la 0.41, con sus trozos, que se calculan la primera vez que se piden y se van con sus letras. Desde la 0.45, aparte, los bordes de las páginas leídas para quitar cabeceras y pies, `bordesPaginas`: unos pocos renglones por página, 200 páginas en total, fuera con su documento como las letras) | `letras L págs. (K KB)` |
| R7 Texto para buscar | La búsqueda recorre el documento una vez, en orden; apunta los hallazgos (página y recuadros) y, si hay un reciclado por el camino, sigue por donde iba. Por documento se guarda el texto plano de las páginas ya recorridas (`libro-degrauwe` entero: 0,62 MB) para la siguiente búsqueda. Se suelta al vaciar o cerrar. (Hecha en la 0.29: el texto plegado, `Pestana.plegados`; recorre de 4 en 4 páginas y R2 entre tandas. Desde la 0.32, se prepara en los ratos libres al poner el libro en pantalla y se guarda en disco con el libro, `texto-v1.json`: la primera búsqueda solo carga las páginas con hallazgos) | `texto T KB` |
| R8 Registro | `memoria <evento>: huella H MB; cupo …; pdfium D docs (leídas a, b, …); vaciadas V; letras L págs.; texto T KB`. Eventos: `abrir`, `cerrar`, `reciclar`, `reciclado omitido`, `vaciar pestaña`, `volver pestaña`, `aviso`, `aviso grave` y `periodica` (cada 30 s con la Mesa a la vista, si algo cambió; desde la 0.20, dos más con todo quieto: `periodica, quieto`). Huella = `phys_footprint` (como `Medidas`). Desde la 0.20, tras cada una, `memoria desglose: huella H MB = anónima A (malloc en uso U, malloc retenida R, fuera de malloc F) + resto S (gráficos y cachés); cupo C; imágenes llegadas desde la línea anterior N, en camino E; alivio encontrado|no encontrado`. Desde la 0.24, `anónima A (en uso E = malloc M + páginas P; malloc retenida R; fuera de malloc F)`: las imágenes de página (P, las vivas) ya no están en malloc, y F no las cuenta. Desde la 0.43.2, tras las imágenes vivas, `en IOSurface N (M MB)`: las de ellas dibujadas en una IOSurface. Solo para probar: **se quitó en la 0.55 (F5)**, con la línea `nitidez` (§9, «Lo que ya no se mide») | — |

**R3 tal como está hecho (0.22)**:
- *A la vista* = `!vista.isHidden && vista.hayDocumento` con esa pestaña como `actual`: la Mesa en pantalla (`activa`) y
  un documento visible (`visible`). Pasar a otra sección de la app, o a otra pestaña, es dejar de verla.
- La foto se hace antes de que la vista cambie: en `mostrar`, antes de poner el otro documento, y en `marco`, antes de
  mover la vista (fuera de la Mesa el hueco mide 0 y ya no se sabría qué páginas se veían). Sale de las imágenes del cupo
  (la mejor de cada página visible), sin PDFium; si una página aún no tenía imagen, se queda la foto que tuviera. Entre
  todas, 1 MiB como mucho (cada página, su parte). En el lienzo, una página sin imagen en el cupo pinta su foto estirada.
- Cada llegada de una página quita su foto; cuando todas las visibles están a la escala buena, fuera el resto y la línea
  `volver pestaña`.
- Un solo temporizador para todas (`pedidoVaciar`, a la hora de la primera que toca, 50 ms después); no se reprograma si
  la hora no cambia (`marco` llega muchas veces).
- Si al reabrir el fichero cambió (huella distinta o tamaños de página distintos), fuera la foto; si cambió la
  disposición, la nueva, la misma posición o el principio de la última página si ya no existe, y el aviso `pagina` con
  las páginas nuevas.
- Si deja de verse mientras se reabre, vuelve a contar al acabar. Si se cierra mientras tanto, lo reabierto se cierra.

**R3: resultado de la 0.22** (10/12/2026, 10:06–10:10; libro de De Grauwe, doc=1, y KOF, doc=2; pantalla ×2):

| Hora | Qué | Detalle |
| --- | --- | --- |
| 10:08:02 | vaciar doc=1 | 0,5 s después de abrir el KOF: [Probable] llevaba sin verse desde que la Mesa enseñó la pestaña vacía de abrir (~10:07:57; `mostrar(0)` no deja línea) |
| 10:08:08 | volver doc=1 | reabierta en 44,5 ms; nítida en 70,9 ms (zoom 1,24) |
| 10:08:13 | vaciar doc=2 | 5,1 s después; 4 imágenes fuera; malloc en uso 129 → 50 |
| 10:08:19 | volver doc=2 | 5,3 ms; 18,7 ms |
| 10:08:22 | doc=1 antes de 5 s | sin vaciar, como debe |
| 10:08:27 | vaciar doc=2 | 0 imágenes fuera (ya las había echado del cupo la lectura del libro: 783 MB de huella en ese momento) |
| 10:08:38 | volver doc=2 | 5,5 ms; 32,0 ms (zoom 3,28) |
| 10:08:43 | vaciar doc=1 | 10 imágenes fuera; foto de 2 páginas, 1022 KB; en uso 322 → 149 |
| 10:09:02 | Mesa fuera | `marco activa=false` (otra sección) con doc=2 a la vista |
| 10:09:08 | vaciar doc=2 | 8 imágenes fuera (cupo 127 → 0), PDFium sin documentos, **en uso 149 → 145** |
| 10:09:29 | volver a la Mesa | 5,9 ms; 44,1 ms |
| 10:10:02–10:10:32 | quieto | huella 284, **en uso 162 con cupo 32**: ~130 MB de más |

- R3 hace lo que debe: vacía a los 5 s (también la pestaña a la vista al irse a otra sección), no vacía si se vuelve antes,
  reabre en 5–45 ms y deja la página nítida en 19–71 ms; las fotos, ≤ 1 MiB.
- **Hallazgo**: al vaciar la pestaña actual con la Mesa oculta, sus imágenes no se liberan (en uso baja 4 MB con el cupo a 0
  y sin documentos en PDFium) y un minuto después de volver siguen ocupando ~125 MB. Al vaciar una pestaña que no es la
  actual, sí se liberan (las dos veces). [Suposición] Las retiene AppKit: la vista oculta conserva lo último que se dibujó
  en ella (con lo que se prepara arriba y abajo al desplazar) y, como no se vuelve a dibujar entera, esas imágenes siguen
  vivas; al cambiar de pestaña, `vista.poner` lo redibuja todo y se sueltan. Para saberlo, contar las imágenes vivas
  (reservadas por el motor y aún no soltadas) en la línea `memoria desglose` (0.22.1, solo medida, aprobada a las 10:22).

**Las imágenes vivas: resultado de la 0.22.1** (10/12/2026, 10:29–10:32; libro de De Grauwe, doc=1; KOF, doc=3; pantalla ×2):

| Hora | Qué | Cupo | Vivas | Fuera del cupo |
| --- | --- | --- | --- | --- |
| 10:29:14 | cerrar el KOF que se abrió solo (doc=2) | 2 | 3 | 1, que se va al segundo (10:29:15: 2 y 2) |
| 10:29:22 | bajando por el libro | 14 (147 MB) | 14 | 0 |
| 10:29:37 | vaciar doc=1 con la Mesa oculta (24 imágenes fuera del cupo) | 0 | 6 (63 MB) | **6** |
| 10:29:49 | volver a la Mesa (reabierta en 48,5 ms; nítida en 79 ms) | 3 | 9 (95 MB) | 6 |
| 10:29:52–10:30:22 | quieto | 3 | 8 (84 MB) | **5 (52 MB)** |
| 10:30:51 | abrir el KOF (doc=3): la vista se redibuja entera | 5 | 5 | **0** |
| 10:30:51 | vaciar doc=1, que ya no es la actual | 2 | 2 | 0 |
| 10:30:52–10:31:52 | quieto | 2 | 2 | 0 |

- **Diagnóstico** [Seguro]: las imágenes que sobreviven al cupo las retiene la vista que pinta las páginas (lo último que
  dibujó, con lo que AppKit prepara arriba y abajo para desplazar): se sueltan todas en cuanto la vista se redibuja entera
  (10:30:51) y no antes; ni el cupo, ni PDFium (sin documentos abiertos a las 10:29:37), ni otra parte de macOS. Con la Mesa
  oculta la vista no se redibuja, y al volver solo se redibuja lo visible: las de alrededor siguen vivas.
- En la 0.22 fueron ~125 MB (8 imágenes con más zoom); hoy, 63 MB. [Probable] Lo retenido no pasa de lo que la vista
  dibujó: unas pocas pantallas.
- Hecho en la 0.22.2 (aprobado a las 10:36): al vaciar la pestaña actual con la Mesa oculta, el lienzo se cambia por uno
  nuevo (el viejo se va con lo que retenía) y, al volver, se le ponen la disposición, el zoom y la posición, como en
  `mostrar`.

**Lienzo nuevo: resultado de la 0.22.2** (10/12/2026, 10:41–10:45; la misma prueba que la 0.22.1):

| Hora | Qué | Cupo | Vivas | En uso | Huella |
| --- | --- | --- | --- | --- | --- |
| 10:42:11 | vaciar doc=1 con la Mesa oculta (17 imágenes fuera; `lienzo nuevo`) | 0 | **0** | 12 | 84 |
| 10:42:20 | volver (reabierta en 42,1 ms; nítida en 75,7 ms; mismo zoom, 2,806 px/pt antes y después) | 3 | 3 | 71 | 215 |
| 10:42:40–10:43:10 | quieto | 3 | **3** | 71 | 158 |
| 10:43:34 | vaciar doc=1, que ya no es la actual | 2 | 2 | 33 | 182 |
| 10:43:40–10:44:40 | quieto | 3 | 3 | 41 | 160 |

- Funciona [Seguro]: tras vaciar con la Mesa oculta no queda ninguna imagen viva (en la 0.22.1, 6 y 63 MB; en uso 12 MB
  frente a 76; huella 84 MB frente a 339), y al volver tampoco sobran (vivas = cupo). La página a la que se vuelve no la
  dice el registro; el usuario no vio nada raro.

**R4: resultado de la 0.23** (10/12/2026, 10:57–10:59; libro de De Grauwe a la vista; el KOF, ya vaciado por R3 al abrir el
libro; dos avisos fingidos de cada clase, bajando por el libro entre medias):

| Hora | Aviso | Fuera del cupo | Reciclados | Huella antes → después | Vivas (en el cupo) | Fuera de malloc |
| --- | --- | --- | --- | --- | --- | --- |
| 10:57:23 | normal | 19 | 1 | 536 → 257 | 12 (2) | 0 |
| 10:57:38 | normal | 11 | 1 | 381 → 381 | 18 (1) | 25 |
| 10:57:55 | grave (0 pestañas que vaciar) | 25 | 1 | 667 → 667 | 13 (1) | 403 |
| 10:58:11 | grave | 25 | 1 | 669 → 669 | 8 (1) | 454 |
| 10:58:51 | quieto | | | 669 | 9 (3) | 445 |
| 10:59:21 | quieto | | | 534 | 9 (3) | 310 |

- Hace lo que debe [Seguro]: la página a la vista no cambia (el usuario no notó nada), no se cierra ni se atasca, suelta el
  cupo salvo lo protegido y recicla el documento abierto. El vaciado grave no llegó a actuar: la otra pestaña ya estaba
  vaciada (R3 con 5 s).
- Pero la huella solo bajó con el primer aviso. Dos causas: (1) [Seguro] la vista sigue reteniendo lo que dibujó (6 a 17
  imágenes vivas fuera del cupo, 59–177 MB), como en la 0.22.1; (2) [Seguro] `Alivio.devolver()`
  (`malloc_zone_pressure_relief`) devuelve 0 MB siempre en este Mac (21 líneas «devueltos al sistema 0 MB» desde la 0.19 y
  ninguna con más), y lo soltado se queda como «fuera de malloc» (hasta 454 MB), que el Mac va recogiendo solo (310 MB a
  los 70 s). [Probable] Con un aviso de verdad, el propio asignador del Mac lo soltaría: el aviso fingido no se lo dice.
- Ideas: con un aviso, redibujar el lienzo entero (como al cambiar de documento) para que la vista suelte lo que retiene; y
  reservar las imágenes de página fuera de malloc (`mmap`/`munmap`), para que lo soltado vuelva al Mac en el acto y no quede
  como «fuera de malloc». La segunda, propuesta al usuario el 10/12 a las 11:15 (0.24), cuando preguntó si lo que queda es
  cosa del Mac: la mitad es nuestra (la vista) y la otra depende de cómo pedimos la memoria (prueba de la 0.23.1, abajo).

**Lo soltado en la 0.23.1** (10/12/2026, 11:09–11:11; R3 con 5 s: libro de De Grauwe a zoom 8 y el KOF en otra pestaña; el
mismo gesto, vaciar una pestaña, dos veces en 11 s):

| Hora | Suceso | Huella | Malloc en uso | Fuera de malloc | Cupo |
| --- | --- | --- | --- | --- | --- |
| 11:10:08 | abrir el KOF (De Grauwe a zoom 8) | 498 | 299 | 123 | 247 (18) |
| 11:10:09 | vaciar De Grauwe (15 imágenes fuera) | **516** | 54 | **336** | 28 (4) |
| 11:10:15 | volver a De Grauwe (reabierta en 42,7 ms; nítida en 100,2) | 660 | 351 | 134 | 251 (30) |
| 11:10:20 | vaciar el KOF (29 imágenes fuera) | **212** | 69 | **0** | 45 (1) |
| 11:10:33 | vaciar De Grauwe con la Mesa oculta (`lienzo nuevo`) | 123 | 14 | 6 | 0 |
| 11:10:39 | volver (reabierta en 46,3 ms; nítida en 104,6) | 178 | 70 | 0 | 45 (1) |
| 11:10:56–11:11:26 | quieto | 137 | 70 | 0 | 45 (1) |
| 11:11:56 | quieto (17 dibujos estirados, sin imágenes nuevas) | 226 | 70 | 15 | 45 (1) |

- [Seguro] El mismo gesto da resultados opuestos: a las 11:10:09 la memoria en uso baja 245 MB y «fuera de malloc» sube
  213 (la huella no baja: sube a 516); a las 11:10:20, la huella cae de 660 a 212 en el acto, con lo que quedaba apartado
  incluido. Cuándo devuelve lo soltado lo decide el asignador del Mac, no nosotros.
- [Seguro] Lo apartado se reutiliza: al volver a De Grauwe (11:10:15), «fuera de malloc» baja de 336 a 134 con 29
  imágenes nuevas (la huella sube 144 MB, no 297). No es una fuga.
- [Seguro] Sin vista que retenga: vivas = cupo en todas las líneas (la vista solo retiene con la Mesa oculta, ya resuelto,
  o con un aviso, 0.23). El lienzo nuevo vuelve a actuar (11:10:33: 14 MB en uso).
- [Probable] Lo de las 11:11:56 (+89 MB sin imágenes nuevas: resto +43, anónima +45) son gráficos del sistema al
  redibujar la ventana, no imágenes nuestras.
- [Probable] Con las imágenes reservadas con `mmap`/`munmap`, lo de las 11:10:09 habría bajado en el acto: lo que pasó a
  «fuera de malloc» fue lo que dejó la memoria en uso, es decir, imágenes de página soltadas. El precio: cada imagen
  nueva llega en memoria sin estrenar (fallos de página) en vez de reutilizar la apartada; [Suposición] unos ms por
  imagen grande. Se compara con «hasta la página nítida» de esta tabla (100–105 ms).

**El fondo de los trozos: medido en la nube** (10/12/2026, 17:2x; retoques del final, punto 1, aprobado a las 17:26:
«Genial. Vamos con ello»). PDFium 8193 con pypdfium2 sobre De Grauwe; «borrador» = malloc en uso de glibc por encima del de
antes, muestreado cada 0,5 ms mientras dibuja (como `/tmp/medir024/picos.py`); scripts de un uso en `/tmp/medir030` (no en git).

| Página | Fondo grande, 4096 px (45 MB) | 8 Mpx (31 MB) | 4 Mpx (15 MB) | 2 Mpx (8 MB) | Primer trozo a zoom 8 | 6 trozos más, con la página abierta |
| --- | --- | --- | --- | --- | --- | --- |
| 17 (escaneada, texto y trazos a mano) | 101 MB, 266 ms | 72 MB, 163 ms | 42 MB, 87 ms | 26 MB, 57 ms | 14 MB, 21 ms | 8 MB, 99 ms |
| 23 (escaneada con texto) | 21 MB, 80 ms | 18 MB, 44 ms | 15 MB, 24 ms | 12 MB, 18 ms | 7 MB, 8 ms | 0 MB, 25 ms |
| 215 (solo escaneado, ~290 ppp) | 51 MB, 206 ms | 46 MB, 136 ms | 39 MB, 93 ms | 34 MB, 60 ms | 24 MB, 38 ms | 1 MB, 132 ms |

Con la página recién abierta (lo que se descodifica, dentro). Estirado del fondo a zoom 8 en pantalla ×2: 3,3 veces el grande,
4,0 el de 8 Mpx, 5,7 el de 4 Mpx y 8,0 el de 2 Mpx. Las páginas 100 y 214 dan como la 23.
- [Seguro] Lo que cuesta es el fondo; los trozos, con la página abierta (R5), casi no piden borrador.
- [Seguro] Con el fondo de 2 Mpx, el borrador baja de 21 a 12 MB en las páginas con texto, de 51 a 34 en las solo
  escaneadas y de 101 a 26 en las de trazos a mano como la 17 (la del pico de las 16:03: 368 MB fuera de malloc); la imagen,
  de 45 a 8 MB; y el fondo llega unas cuatro veces antes.
- [Probable] El término medio (grande solo en la página que se mira) no ahorra casi nada: a zoom 8 solo se ve una página.
- [Probable] El fondo pequeño no arregla solo la huella al minuto: lo apartado sale también leyendo a zoom normal (0.28,
  16:49:30: 220 MB fuera de malloc tras bajar deprisa a 0,76, sin zoom 8). Lo que podría servir en todos los casos es que el
  Mac recoja antes lo soltado (`MallocSpaceEfficient=1` [Suposición]), y eso no se puede medir en la nube (Linux, glibc):
  se propone medirlo en el Mac en la próxima instalación (el instalador ya corre las pruebas allí), sin pedirle nada al
  usuario.

**Memoria apartada: medida en el Mac** (0.30; instalador, paso 2c; de prueba). Con las pruebas acertadas con PDFium, el
programa de pruebas con `--apartada ~/.tcee/corpus/libro-degrauwe.pdf <ajuste>` (`MedidaApartada.swift`) abre el libro en
el motor, dibuja sus 80 primeras páginas a escala 2,6 (leer en pantalla ×2 a zoom 1,3; A4 a 1547 × 2189 px, 13,5 MB) y
suelta cada imagen en el acto, como la app al bajar; cierra el libro y espera 3 s. Tres veces, cada una en un proceso
nuevo (malloc lee sus ajustes al arrancar): malloc como viene, `MallocLargeCache=0` y `MallocSpaceEfficient=1`. Cada línea:
`Memoria apartada (ajuste): N páginas a escala 2.6 en T ms (M ms por página); huella A MB antes de abrir, hasta P
dibujando, D con el documento abierto, C al cerrarlo y F a los 3 s: apartados F − A MB (malloc en uso U, retenida R, fuera
de malloc X)`. Qué mirar: si con algún ajuste «apartados» baja mucho, y a qué precio en ms por página (memoria nueva en
vez de reutilizada: en la nube, 70 frente a 55 ms en la 23 con 45 MB, §9, «Resultado de la 0.24»). Lo que no mide: lo que
retiene AppKit, las imágenes vivas de la app ni el pellizco; es solo el borrador de PDFium.

Resultado en el Mac (10/12/2026, 17:49, instalación de la 0.30; macOS 26.5.2, Apple Silicon; una medida de cada):

| Ajuste | Huella antes | Hasta, dibujando | Al cerrar | A los 3 s (apartados) | Por página |
| --- | --- | --- | --- | --- | --- |
| malloc como viene | 2 MB | 157 | 73 | 39 (37) | 62,3 ms |
| `MallocLargeCache=0` | 2 | 81 | 27 | 27 (25) | 59,4 ms |
| `MallocSpaceEfficient=1` | 2 | 53 | 7 | 7 (5) | 61,0 ms |

- [Seguro] Con `MallocSpaceEfficient=1` el borrador de PDFium vuelve al sistema casi entero y en el acto: lo apartado
  baja de 37 a 5 MB y el pico dibujando, de 157 a 53, sin tardar más por página (61,0 frente a 62,3 ms; una medida de
  cada una, ± unos ms). `MallocLargeCache=0` se queda a medio camino.
- [Seguro] En los tres casos, malloc dice tener «retenidos» 108–120 MB y «fuera de malloc» 0, con la huella en 7–39: la
  cuenta de lo reservado de malloc (`malloc_zone_statistics`) incluye memoria que ya no ocupa la huella. [Probable] Por eso
  el reparto «retenida / fuera de malloc» de las líneas `memoria desglose` no vale con este malloc (xzone): solo valen la
  huella, malloc en uso y las páginas; los «160–230 MB fuera de malloc» de antes eran huella sin explicar, no
  necesariamente fuera de malloc.
- [Probable] En la app pasaría lo mismo con su borrador (más grande: zoom alto, pellizco). Para ponérselo: `LSEnvironment`
  en Info.plist (macOS lo pone al abrir la app desde el Dock, el Finder o `open`; malloc lo lee al arrancar) y una línea en
  `mesa.log` al arrancar que diga si está puesto. Propuesto al usuario como 0.31 (17:5x) y aprobado a las 22:16; hecho en
la 0.31 (§1).

**Libros en disco: el registro** (0.32). Lo que dice cada línea nueva de `mesa.log`:
- `motor de la Mesa: PDFium (visor de prueba); letras más negras (γ 1.5)` (o `letras como las dibuja PDFium`): al cargar.
  Desde la 0.33, sin las letras: `motor de la Mesa: PDFium (visor de prueba)`, como hasta la 0.31.
- `lectura disco doc=N: huella H en T ms; ya en disco: texto sí|no, pequeñas K de P (letras …); libros en disco L, M MB[;
  borrados B …]`: al saber la huella del libro, la primera vez que se pone en pantalla (y al volver tras cambiar el fichero).
  Desde la 0.33, sin `(letras …)` y, si se borró la carpeta de las negras de la 0.32, `; borrada la carpeta vieja
  pequenas-400-negras (X MB)` al final.
- `lectura preparada doc=N: P páginas en S s (motor M s); texto: del disco A, leído ahora B[, sin poder leer C]; pequeñas:
  ya en disco D, dibujadas ahora E; pausas F[; texto guardado]; en disco X MB (libros en disco L, M MB)`: al acabar la
  preparación. S, desde que empezó (con las pausas); M, solo el trabajo del motor.
- En `medida desplazar … imágenes llegadas: pequeñas X (del disco Y), buenas …`: Y, las que llegaron del disco (si alguna).
- `lectura buscar …`: como en la 0.29; con el texto preparado, «cargadas en PDFium» son solo las páginas con hallazgos.
Qué mirar en la prueba de la 0.32: S y M de la preparación; la primera búsqueda (0.29–0.31: 1360–1399 ms para «inflation»);
las páginas en blanco por página al bajar deprisa sin disco y con él (al reabrir); los atascos; la huella y el disco.

**Sesión de la puerta 2: la guía** (dada al usuario el 10/12/2026 a las 22:3x, con la 0.31 instalada y R3 a 5 s, como
se acordó). Dos sesiones, cada una con la app recién abierta (⌘Q y abrirla): primero el visor de prueba (PDFium), luego el
de Apple (Ajustes › Mesa › Motor del visor, y ⌘Q). En las dos, con De Grauwe y sin tocar el zoom con el que se abre:
leer unas páginas despacio (letras), bajar muy deprisa hasta el final y volver arriba (páginas en blanco, a ojo; atascos,
`VigiaAtascos`), ampliar al máximo en una página de texto y alejar deprisa hasta ver varias páginas (atascos al alejar
desde 8), y buscar «inflation», la primera búsqueda de la sesión (el atasco de 272 ms de la 0.29). Solo con el de prueba:
un minuto y pico quieto (huella al minuto, líneas `memoria periodica, quieto`), cerrar la pestaña y esperar 10 s (en uso a
menos de 100 MB de antes de abrir: línea `memoria` al cerrar) y abrir y cerrar el libro 20 veces seguidas (sin crecer). La
huella al minuto de Apple no se mide de nuevo (no tiene línea periódica): se compara con lo medido (0.19: 741 MB [Probable],
y 1128 MB 1 s tras cerrar todo en la 0.15). Al final, el usuario vuelve al visor de prueba y dice las dos horas y, de cada
visor, páginas en blanco, tirones al alejar o al buscar y cómo ve las letras (la diferencia del motor: dejarla, oscurecer
los grises intermedios o, si no basta, el plan B de D11).

**Vueltas largas y memoria retenida: el registro** (0.33; aprobada por el usuario el 11/12/2026 a las 09:11: «Bien,
apruebo estas dos cosas. Vamos con ello»). Para las dos cosas que dejó la 0.32: las enganchadas al alejar con pellizco y lo
que la vista retiene fuera del cupo bajando deprisa. No cambia nada a la vista.
- `lectura vuelta larga doc=N: V ms (con pellizco, zoom Z): atender A ms (nuestro N ms, llegaron L nítidas), antes de Core
  Animation B ms, Core Animation C ms, después D ms; pintar el lienzo P ms: K páginas, E estiradas (X Mpx, la mayor W×H)`
  (desde la 0.34, `…, la mayor W×H; con suavizado bajo S)`: las encogidas con el suavizado bajo; desde la 0.35, además
  `; usados tras recortar U Mpx`: los píxeles de las estiradas usados de verdad):
  cada vuelta del hilo principal de más de 50 ms durante una racha (como mucho 30 por racha; las demás cuentan en el
  resumen). Una vuelta va de despertarse a dormirse (`VigiaVueltas`, observadores del bucle principal en los modos comunes;
  el de Core Animation va con el orden 2 000 000, y los nuestros con el mínimo, 1 999 999, 2 000 001 y el máximo).
- En `medida desplazar … (visor propio)`, al final: `vueltas largas (> 50 ms): V, parado P ms, la peor …`, `lienzo
  preparado: A pantallas arriba y B abajo, N páginas` (`preparedContentRect`: lo que AppKit deja pintado fuera de lo que se
  ve para desplazar sin esperar) e `imágenes del motor vivas fuera del cupo F (M MB)` (las vivas menos las del motor que hay
  en el cupo: las del disco no cuentan, `delDiscoEnCupo`). Las dos últimas, también en cada `memoria desglose`. El lienzo
  preparado salió vacío en la prueba (§9, «Resultado de la 0.33») y se quitó en la 0.34. Desde la 0.35, en la racha,
  `retenido fuera del cupo, como mucho R MB; sacadas del cupo por ello S; sin adelanto A veces` y, en `memoria desglose`,
  `sacadas del cupo por lo retenido S` (R1 con lo retenido, §1).
Qué se espera [Probable] y qué decide cada caso, para la 0.34:
- Si en las vueltas largas al alejar el tiempo está en `Core Animation` (o `antes de Core Animation`) con `nuestro` y
  `pintar el lienzo` pequeños y alguna estirada grande (2895×4096, 11,9 Mpx), es lo pintado encogido: arreglo, pintar las
  estiradas con menos suavizado durante el pellizco o no pintar ahí la imagen de 4096 px (o las dos cosas). Si está en
  `atender` con `nuestro` grande, es nuestro código al llegar las imágenes (soltar las viejas, el cupo): se mira cuál.
- Si las imágenes vivas fuera del cupo suben bajando deprisa (0.32: ~290 MB) y el lienzo preparado abarca varias pantallas,
  las retiene lo que AppKit tiene preparado: arreglo, contar lo retenido en el cupo o preparar menos. Si el preparado es
  pequeño y aun así hay muchas fuera, las retiene otro: se mira quién.
Qué mirar en la prueba (un minuto, De Grauwe en el visor de prueba): bajar muy deprisa hasta la página 160 y volver arriba;
ampliar al máximo y alejar hasta ver la página entera, tres veces; alejar hasta ver muchas páginas.

**Prueba fija** (desde la 0.36; `Visor/PruebaFija.swift`). Para comparar versiones (y, desde la 0.37, los dos lienzos)
con números comparables: hasta la 0.35 cada prueba era a mano y distinta (zoom 1,09, 1,40, 1,43, 1,67; bajar más o menos
deprisa), y no se podía decir si una versión mejoraba el conjunto.
- Desde la 0.37, dos pasadas seguidas: con el lienzo de ahora y con el lienzo por capas (`lienzo` en el resultado y en el
  nombre del JSON). Cada una, igual que abajo. Desde la 0.42, a petición del usuario, una sola, con el lienzo por capas
  (el de antes ya no decidía nada y doblaba el rato), y en cada una, cómo estaba el Mac al empezar y al acabar: el modo
  de bajo consumo y el calor que dice macOS (`estadoMac`; `bajoConsumoAlEmpezar`, `calorAlEmpezar`… en el JSON).
- Desde la 0.38, también las vueltas de más de un fotograma (> 16,7 ms) de cada fase y dónde se fue su tiempo (atender, de
  ello lo nuestro, pintar el lienzo, Core Animation y lo demás): en la línea de cada fase, en el resumen y en
  `prueba_fija.py`.
- Cuándo: desde el 20/12/2026, solo cuando se pide (§1): tras una instalación con PDFium y `~/.tcee/corpus/libro-degrauwe.pdf`
  si antes se dejó `~/.tcee/visor/prueba-fija-tras-instalar` (el instalador la quita y deja `~/.tcee/visor/prueba-fija-pendiente`;
  la app la quita al mirarla y la hace a los 15 s de abrirse; 6 s en la 0.36); y cuando se quiera, en Pruebas › Prueba
  fija del visor. Hasta el 20/12/2026, tras cada instalación. Una cada vez.
- Dónde: un panel propio (`NSPanel`, `.nonactivatingPanel`, nivel flotante, en todos los escritorios) de 1000 × 720 pt
  arriba a la derecha de la pantalla más nítida (desde la 0.36.1; en la 0.36, `NSScreen.main`, que fue una ×1), creado ya
  en ella, con su propio `MesaLectura` (el de la Mesa no se toca). No se queda con el
  teclado: el usuario sigue trabajando en otras apps; solo no debe moverlo ni taparlo. Durante la prueba, la app pide al
  sistema que no la duerma (`beginActivity`, `.userInitiated` y `.latencyCritical`).
- Qué hace (`PlanPrueba.pasos`, unos 80 s medidos y, desde la 0.36.1, 7 s antes de calentar, sin medir: bajar un poco y
  volver, un pellizco de 1,4 a 3 y vuelta, 2 s quieto; más la espera a que el libro esté preparado y 2 s al cerrar): abre De Grauwe,
  espera a que acabe la preparación (`alAcabarPreparacion`; como mucho 40 s) y 2 s más; a zoom 1,4, baja de arriba hasta
  0,6 de lo que se puede bajar (la página ~154) en 17 s, unas 9 páginas por segundo (lo que bajó el usuario deprisa en la
  prueba de la 0.35: 8,6), y sube igual, con 2,5 s quieto tras cada uno; después, tres veces, el pellizco de 1,4 a 8 en
  1,5 s, de 8 a 0,1 en 2,5 s y de 0,1 a 1,4 en 1,5 s (igual de deprisa en cada duplicación, centrado en lo que se ve), con
  2 s quieto tras cada uno; 6 s quieto; cierra el libro, espera 2 s y retira su `MesaLectura`.
- Qué mide, por fase (bajar, subir, acercar, alejar, volver, quieto; cada fase incluye su rato quieto, en el que se cierra
  su racha): segundos; procesador de la app (`getrusage`, todos sus hilos) y, a grandes rasgos, del Mac entero
  (`host_statistics`, con lo que hagan las demás apps y el sistema, que compone lo que se ve: con el lienzo por capas parte
  del trabajo pasa al sistema y solo así se ve); cada 0,2 s, lo más alto de la huella y de lo en uso sobre lo que había al
  empezar y de lo retenido fuera del cupo; de sus rachas (`alCerrarRacha`), atascos, vueltas largas, la peor, páginas en
  blanco e imágenes llegadas. Al final, la huella y lo en uso, quieto y 2 s después de cerrar.
- Cuándo no vale (lo dice el resultado, con el motivo): si el libro no acabó de prepararse antes de empezar (la
  preparación iría a ratos durante la prueba), si el panel dejó de verse más de 1 s (`occlusionState`) o si falta PDFium o
  el libro.
- Dónde queda: una línea por fase y una de resumen en `mesa.log` (`prueba fija · bajar: …`, `prueba fija 0.36 (lienzo de
  ahora): válida; procesador …; en uso máx +X MB (al empezar Y), …; alejar: vueltas largas V, peor P ms; atascos A, en
  blanco B; …`; las líneas del propio visor durante la prueba llevan `prueba fija · ` delante) y el JSON
  (`ResultadoPrueba`) en `~/.tcee/visor/pruebas/<fecha>-<versión>.json`. Para compararlas:
  `python3 -I scripts/visor/prueba_fija.py [--ultimas N] [--fases]` en el Mac (con `device_bash`, por el puente).
- Límites [Probable]: los pellizcos son de mentira (cambian el aumento con `setMagnification` y avisan al visor de que
  empieza y acaba, pero AppKit no sabe que hay un gesto) y el desplazamiento también (`scroll(to:)`, sin el desplazamiento
  «adelantado» de AppKit con el trackpad): sirven para comparar entre versiones y lienzos, no como cifra del gesto; lo
  que haga el usuario en otras apps entra en el procesador del Mac y puede sumar algún atasco. La prueba pone De Grauwe
  entre los tres últimos libros en disco (0.32): si el usuario tenía otros tres, el más viejo se prepara de nuevo al abrirlo.
- Metas del camino B (§1), en esta prueba: en uso ≤ 400 MB siempre y lo retenido ≈ 0; menos procesador que el lienzo de
  ahora; ninguna vuelta > 50 ms al alejar desde 8; sin empeorar atascos ni páginas en blanco.

**Atascos del lienzo por capas: lo que hacen otros** (investigado el 14/12/2026, para la 0.43; el usuario dijo que se notan,
sobre todo al alejar el zoom):
- Apple (WWDC 2014, sesión 419, citada por Ben Stiglitz en Stack Overflow): si el formato de una imagen no es uno que la
  tarjeta gráfica use tal cual, Core Animation la convierte con el procesador; y copia las imágenes con un proveedor de
  datos propio o que no se pueden pasar tal cual a otro proceso. Esa preparación puede ir en la entrega de Core Animation,
  en el hilo principal (`CA::Layer::prepare_commit`).
- WebKit (error 175898, 2017, Tim Horton, de Apple): las miniaturas de Safari las copiaba Core Animation en la primera
  entrega por tener filas mal alineadas; se arregló alineando las filas como pide IOSurface.
- Chromium (`zero_copy_raster_buffer_provider.cc`, `ca_renderer_layer_tree.mm`), Firefox (error 1696688) y GTK 4 en macOS:
  dibujan directamente en IOSurface (memoria que la tarjeta gráfica lee sin copiar) y la dan como `contents` de la capa,
  marcada sRGB; el servidor de ventanas ajusta el color al de la pantalla con la tarjeta gráfica.
- Las nuestras: BGRA premultiplicado en orden pequeño (el de Core Animation), DeviceRGB (en macOS se porta como sRGB,
  según el error 681784 de GNOME) y filas del ancho justo, `ancho × 4` (`Motor.imagen(pagina:escala:)` y la de los trozos),
  con un `CGDataProvider` sobre memoria de `mmap`. [Probable] Las filas sin alinear (y quizá DeviceRGB) hacen que Core
  Animation copie y convierta cada página nítida en el hilo principal: los 19–25 ms de cada vuelta lenta.
- Propuesta, de menos a más: 0.43, las filas alineadas (`IOSurfaceAlignProperty`) y sRGB, y medir con la prueba fija; si
  no basta, después, el motor dibuja en IOSurface y la capa la usa sin copia. Aprobada el 14/12 a las 09:30 («vamos»).
- Memoria (lo preguntó el usuario): en el MacBook Air no hay memoria de la tarjeta gráfica aparte; el procesador y la
  tarjeta gráfica comparten la misma. Hoy cada página nítida a la vista está dos veces: la nuestra y la copia que Core
  Animation hace para el servidor de ventanas (la memoria «fuera de malloc» de la 0.37, hasta 120 MB bajando con capas).
  [Probable] Sin copia, una sola: menos memoria. Con IOSurface, lo que se complica es la cuenta: esa memoria vuelve al
  sistema cuando la sueltan la app y el servidor de ventanas, y el cupo, R3 y R4 tendrían que contarla de otra forma.

**Resultado de la 0.43.2** (14/12/2026; instalada a las 10:17, 1579 de 1579, el corpus 4822 de 4822 y la selección 35 de 35;
la prueba fija, de 10:17:26 a 10:18:58, válida, en la Retina, ×2, con el Mac en bajo consumo, como las tres anteriores):

| | 0.42 | 0.43 | 0.43.1 | 0.43.2 |
| --- | --- | --- | --- | --- |
| Atascos | 298 | 312 | 285 | 0 |
| Vueltas de más de un fotograma | 318 | 319 | 318 | 0 |
| Procesador de la app | 31,2 s | 31,4 s | 31,2 s | 23,6 s |
| Procesador del Mac | 97,0 s | 179,2 s | 84,5 s | 125,0 s |
| En uso máx | 399 MB | 410 MB | 410 MB | 410 MB |
| Huella máx | 643 MB | 639 MB | 658 MB | 424 MB |
| Retenido máx | 45 MB | 27 MB | 15 MB | 15 MB |
| Quieto: huella / en uso | 298 / 230 MB | 201 / 136 MB | 295 / 227 MB | 201 / 226 MB |
| Cerrado: huella / en uso | 33 / 10 MB | 32 / 9 MB | 32 / 9 MB | 32 / 9 MB |
| Páginas en blanco | 0 | 9 | 0 | 0 |

- [Seguro] Ni un atasco ni una vuelta de más de un fotograma en ninguna fase (bajar, subir, acercar, alejar, volver); al
  acercar, las 5–6 vueltas largas de hasta 74 ms de antes, también fuera. El procesador de la app, un 24 % menos: ya no
  pierde tiempo en que Core Animation prepare las páginas. El usuario (10:21): «Todos los colores se ven bien y parece que
  hay muchos menos atascos»; las páginas, derechas.
- [Seguro] En uso, igual (410 MB máx): cada página ocupa lo mismo, ahora en una IOSurface. [Probable] La huella
  (`phys_footprint`, la del Monitor de Actividad) no cuenta entera la memoria de las IOSurface: quieto, la huella (201 MB)
  queda por debajo de lo que el visor tiene en uso (226), y a las 10:17:56, con 244 MB en IOSurface y 72 de malloc en uso,
  la huella era 284. Así que la bajada de la huella máx (658 → 424 MB) es en parte cuenta y no ahorro; el ahorro de
  verdad (las copias de Core Animation) no se puede medir desde la app. Desde la 0.43.2, la memoria del visor se compara
  con `en uso`, que sí cuenta las superficies (ImagenesVivas).
- El procesador del Mac sube y baja con otros programas: quieto, con la app parada, gastó 20,7 s (0.43.1: 0,9) [Probable:
  ruido de fuera].
- En su lectura a mano (10:21), una sola vuelta larga, de 64 ms, al alejar con pellizco hasta zoom 0,32, toda en `atender`
  con lo nuestro a cero: el caso conocido del pellizco (§9, 0.33–0.35: antes, de 0,18 a 0,47 s).

**Resultado de la 0.43** (14/12/2026; instalada a las 09:38, 1568 de 1568, el corpus 4822 de 4822 y la selección 35 de 35;
la prueba fija, de 09:38:16 a 09:39:48, válida, en la Retina, ×2, con el Mac en bajo consumo, como en la 0.42):
- [Seguro] No quita los atascos: 312 (0.42: 298). Al bajar, 146 vueltas lentas con 3556 ms (0.42: 146 y 3478); al subir,
  140 con 3381 (0.42: 140 y 3379); todas en `atender`, con lo nuestro a cero. Las filas alineadas y el sRGB no eran la
  causa (o no la única).
- [Probable] Lo que queda, según Apple (WWDC 2014, arriba): Core Animation copia las imágenes con un proveedor de datos
  propio o que no se pueden pasar tal cual a otro proceso, y las nuestras, desde la 0.24, son un `CGDataProvider` sobre
  memoria nuestra de `mmap`. Lo que lo evita es dibujar en IOSurface (abajo, «IOSurface y la memoria: lo que hacen
  otros»).
- Páginas en blanco 9, todas al alejar, justo tras un aviso de memoria de macOS de verdad a las 09:39:29 (huella de 363 a
  126 MB: R4 vació el cupo) [Probable: esa es la causa]. El procesador del Mac, 179 s (0.42: 97): algo más trabajaba en el
  Mac durante la prueba [Probable], así que esta corrida es más ruidosa; aun así, las vueltas lentas no se movieron.
- En uso máx 410 MB (0.42: 399), huella máx 639, retenido 27; cerrado, 32 / 9 MB.
- Desplazamiento al borde, probado a mano por primera vez (09:40): «Va inmediatamente demasiado deprisa, que vaya más lento
  al principio». Cinco líneas `lectura al borde`, con «815.6 s, 12492 puntos de la pantalla, lo más deprisa 6000» en la
  primera: 815,6 eran ms, así que fueron unos 15 000 puntos por segundo, y «lo más deprisa» de 1200 a 6000 desde el
  principio. [Seguro] Un error de unidades de la 0.42 (§1, 0.43.1), no los números aprobados. La regla de columnas, bien
  en las dos selecciones largas (de la página 1 a la 21 y de la 20 a la 24).

**IOSurface y la memoria: lo que hacen otros** (investigado el 14/12/2026, para proponer el paso siguiente contra los
atascos; el usuario preguntó si gastaría más memoria):
- WebKit (`IOSurfacePool`, desde 2014): guarda las superficies que ya no usa para volver a usarlas con el mismo tamaño
  (`takeSurface`, `addSurface`), marca las más viejas para que el sistema pueda quitarlas si le falta memoria
  (`markOlderSurfacesPurgeable`) y lo tira todo con un aviso de memoria; tuvo que obligar a Core Animation a soltar de
  verdad las superficies (error 132065); y en 2026, que no se marquen así las que están en uso (error 305647).
- GTK 4 en macOS: el `contents` de cada capa es una IOSurface en la que dibuja Cairo; al acabar, la desbloquea y la
  tarjeta gráfica la usa; el servidor de ventanas parece quedarse con ella un rato.
- Poner una IOSurface como `contents` de una capa no la lee ni la copia (Xenadu, «Cross-process Rendering»); Apple, en su
  guía retirada de OpenCL: con IOSurface, si no hace falta copia, no se pierde tiempo copiando.
- Wine (petición de cambio 7938, «winemac: Use IOSurface to update native window layers instead of CGImage»): sus imágenes
  eran CGImage sobre un `CGDataProvider`, como las nuestras; al dar a la capa una IOSurface, el retraso de ponerla bajó de
  50 ms a unos 1,5 ms. Puso la superficie como `contents` sin voltear nada.
- Propuesta para la 0.43.2 (enseñada a las 09:41): el motor dibuja cada página nítida y cada trozo directamente en una
  IOSurface (BGRA, sRGB, filas alineadas) y el lienzo por capas se la da a su capa como `contents`; con una reserva
  pequeña de superficies que se vuelven a usar, como WebKit, que se vacía con los avisos de memoria. El lienzo de antes
  (de reserva hasta F5) sigue con imágenes. [Probable] Cada página a la vista, una vez en memoria en vez de dos. El
  riesgo: que Core Animation o el servidor de ventanas se queden las superficies un rato tras soltarlas (le pasó a
  WebKit): se mide. Aprobada el 14/12 a las 10:01 («Vamos con el siguiente»); hecha sin la reserva (§1, 0.43.2: por qué).

**Resultado de la 0.42** (14/12/2026; instalada a las 09:22, 1565 de 1565; la prueba fija, una sola corrida, con el lienzo
por capas, de 09:24:14 a 09:25:46, válida, en la Retina, ×2):
- [Seguro] El Mac estaba en **modo de bajo consumo** al empezar y al acabar (`Mac: bajo consumo, calor: sí→sí,
  normal→normal`), la primera vez que se apunta. Atascos 298 (0.41: 303, 312), vueltas de más de un fotograma 318: al
  bajar, 146 vueltas lentas de 23,8 ms de media (3478 ms), todas en `atender`. En uso máx 399 MB, huella máx 643,
  retenido 45; cerrado, 33 / 10 MB.
- [Probable] El bajo consumo explica que cada vuelta lenta dure más que en la 0.39 (18,7 ms, con 79 atascos): con él, casi
  todas pasan de los 16,7 ms. La causa de fondo sigue siendo la copia de cada página nítida; la 0.43 se mide en el mismo
  estado del Mac.

**Resultado de la 0.41** (12/12/2026; instalada a las 00:36, 1553 de 1553; la prueba fija con los dos lienzos seguidos, en
la Retina, ×2, válidas las dos: el de antes de 00:38:39 y el por capas de 00:40:14). Sin nada seleccionado, la 0.41 tampoco
añade trabajo al desplazar.

| | De antes 0.39 → 0.40 → 0.41 | Por capas 0.39 → 0.40 → 0.41 |
| --- | --- | --- |
| Procesador de la app | 24,1 → 28,4 → 27,7 s | 25,0 → 31,2 → 31,2 s |
| Procesador del Mac | 58,6 → 110,4 → 99,1 s | 62,5 → 82,8 → 71,1 s |
| En uso / huella / retenido máx | 502 / 918 / 180 → 509 / 916 / 165 → 504 / 915 / 180 MB | 412 / 610 / 15 → 410 / 638 / 45 → 402 / 651 / 15 MB |
| Atascos | 9 → 13 → 13 | 79 → 316 → 303 |
| Vueltas de más de un fotograma | 8 → 12 → 13 | 288 → 322 → 315 |
| Páginas en blanco | 9 → 21 → 9 | 2 → 0 → 0 |

- [Seguro] Los atascos del lienzo por capas siguen cerca de 300, como se dijo que se miraría. Las vueltas de más de un
  fotograma son las mismas desde la 0.38 (288–322; la copia de cada página nítida para la tarjeta gráfica, §9 «Resultado
  de la 0.38»); lo que cambia es lo que dura cada una: al bajar, 18,7 ms de media en la 0.39 (2619 ms en 140) y 24,4 en la
  0.40 (3561 en 146); en la 0.41, 21,3 por atasco (2873 en 135). Pasan casi todas del umbral de 16,7 ms.
- [Seguro] El sistema era el mismo (macOS 26.5.2, 25F84, en las líneas `detectores de datos` de 14:46, 22:22 y 00:38), y el
  código de la 0.40 y la 0.41 no corre en la prueba (nada seleccionado). [Probable] Es el estado del Mac en esas dos
  pruebas, de noche y justo tras compilar (calor; quizá con la batería): el procesador de la app sube en los dos lienzos
  (+15 y +25 % desde la 0.39). La prueba fija no apunta si hay cargador, el modo de bajo consumo ni el calor del Mac.
- Para saberlo: repetir la prueba fija (menú Pruebas › Prueba fija del visor) con el Mac frío y el cargador puesto. Si los
  atascos vuelven a unos 80, es el Mac; si siguen cerca de 300, se busca en el código lo que cambió en la 0.40 (el
  `ponerSeleccion` de cada puesta al día y el ratón del lienzo).
- La repitió el usuario el 12/12 a las 10:57 (por la mañana; no se sabe si con cargador ni si con el modo de bajo consumo):
  312 atascos con el lienzo por capas (al bajar, 146 vueltas lentas de unos 25 ms), igual que de noche; con el de antes,
  21, una vuelta de 1,6 s al alejar y 23 páginas en blanco. El usuario dice que los atascos se notaban (sobre todo al
  alejar el zoom). En todas las vueltas largas, `nuestro` sale a 0: el tiempo se va en atender (el servidor de ventanas
  preparando cada página nítida para la tarjeta gráfica, §9, «Resultado de la 0.38»). Desde la 0.42 la prueba apunta el
  modo de bajo consumo y el calor, para saber si es el Mac. Lo que los quitaría de raíz: que el motor dibuje cada página
  en una superficie que la tarjeta gráfica lee sin copiar (IOSurface), apuntado desde la 0.38 para más adelante.

**Resultado de la 0.40** (11/12/2026; instalada a las 22:21, 1528 de 1528; la prueba fija con los dos lienzos seguidos, en
la Retina, ×2, válidas las dos: el de antes de 22:23:15 a 22:24:47 y el por capas de 22:24:50 a 22:26:22). Sin nada
seleccionado, la 0.40 no añade trabajo al desplazar (`ponerSeleccion(en:)` sale en vacío y `movido` no entra), pero:

| | De antes 0.39 → 0.40 | Por capas 0.39 → 0.40 |
| --- | --- | --- |
| Procesador de la app | 24,1 → 28,4 s | 25,0 → 31,2 s |
| Procesador del Mac | 58,6 → 110,4 s | 62,5 → 82,8 s |
| En uso / huella / retenido máx | 502 / 918 / 180 → 509 / 916 / 165 MB | 412 / 610 / 15 → 410 / 638 / 45 MB |
| Alejar: vueltas largas, peor | 7, 227 → 10, 329 ms | 0 → 0 |
| Atascos | 9 → 13 | 79 → 316 |
| Vueltas de más de un fotograma (tiempo al atender, bajar + subir) | 8 → 12 | 288 → 322 (4913 → 6955 ms) |
| Páginas en blanco | 9 → 21 | 2 → 0 |

- [Seguro] La memoria, igual. [Probable] El resto no es de la 0.40: el procesador de la app sube lo mismo en los dos
  lienzos (+18 y +25 %, y +27 y +30 % al bajar), y en el de antes la 0.40 no cambia nada al desplazar; cada vuelta lenta
  tarda más, pero hay casi las mismas. Cuadra con un Mac más lento ese rato (más calor tras compilar, o con la batería:
  el MacBook Air no tiene ventilador) y con otra cosa en marcha (quieto, 8,3 s de procesador del Mac frente a 1,0). Se
  mira en la prueba fija de la 0.41; si los atascos siguen cerca de 300, se busca la causa.

**Resultado de la 0.39** (11/12/2026; instalada a las 14:46, 1394 de 1394; la prueba fija con los dos lienzos seguidos, en
la Retina, ×2, válidas las dos: el de antes de 14:46:26 a 14:47:58 y el por capas de 14:48:01 a 14:49:33; el Mac, más
tranquilo que en la 0.38: 59 y 63 s de procesador del Mac, frente a 171 y 197).

| | De antes | Por capas | Meta |
| --- | --- | --- | --- |
| Procesador de la app | 24,1 s | 25,0 s | menos que el de antes: no (+4 %) |
| En uso máx | 502 MB | 412 MB | ≤ 400: no, por poco |
| Huella máx | 918 MB | 610 MB | — |
| Retenido máx | 180 MB | 15 MB | ≈ 0: casi |
| Alejar: vueltas largas, peor | 7, 227 ms | 0 | ninguna > 50 ms: sí |
| Atascos | 9 | 79 | — (no se notan: §9, «Resultado de la 0.38») |
| Vueltas de más de un fotograma | 8 | 288 | — |
| Páginas en blanco | 9 | 2 | sin empeorar: sí |
| Al acabar, quieto: huella / en uso | 269 / 250 MB | 301 / 233 MB | — |

- [Seguro] Lo mismo que en la 0.38, con la menor huella hasta ahora (610 MB). [Probable] Con el Mac más tranquilo, los
  atascos bajan (111 → 79) y las vueltas de más de un fotograma casi no (308 → 288): estas van con cada página que llega;
  aquellos dependen de la carga del Mac, como se vio en la 0.38.
- El camino B queda cerrado: el lienzo por capas es el de siempre. Siguiente, F3 (selección y copia).

**Resultado de la 0.38** (11/12/2026; instalada a las 13:52, 1393 de 1393; la prueba fija con los dos lienzos seguidos, en
la Retina del MacBook Air, ×2, válidas las dos: el de ahora de 13:53:06 a 13:54:38 y el por capas de 13:54:41 a 13:56:12; el
usuario siguió trabajando).

| | De ahora | Por capas | Meta |
| --- | --- | --- | --- |
| Procesador de la app | 23,3 s | 24,7 s | menos que el de ahora: no (+6 %) |
| En uso máx | 556 MB | 410 MB | ≤ 400: no, por poco |
| Huella máx | 949 MB | 700 MB | — |
| Retenido máx | 225 MB | 22 MB | ≈ 0: casi |
| Alejar: vueltas largas, peor | 7, 454 ms | 0 | ninguna > 50 ms: sí |
| Atascos | 9 (alejar) | 111 (bajar 46, subir 45, acercar 12, alejar 7, volver 1) | sin empeorar: no |
| Vueltas de más de un fotograma | 8 (alejar) | 308 (bajar 142, subir 138, acercar 12, alejar 11, volver 5) | — |
| Páginas en blanco | 41 | 1 | sin empeorar: sí |
| Al acabar, quieto: huella / en uso | 155 / 118 MB | 379 / 234 MB | — |

- [Seguro] Con el lienzo por capas, bajando y subiendo, hay casi una vuelta de más de un fotograma por cada página nítida
  que llega (bajar: 142 para 147 buenas; subir: 138 para 140), de 18,6 ms de media (2635 ms en 142), y todo su tiempo está
  en `atender`, con lo nuestro casi a cero (`nuestro` 0,2 ms y `pintar el lienzo` 0,1 ms en total). Al alejar hasta 0,1,
  con imágenes pequeñas, casi ninguna (11 para 133 buenas). Cada página nítida a zoom 1,4 son unos 8,5 MB (las vivas fuera
  del cupo: 2 imágenes, 17 MB).
- [Seguro] En la prueba fija, `antes de Core Animation` y `Core Animation` salen a 0 con los dos lienzos (también las 8
  vueltas lentas del de ahora al alejar: 1326,8 ms en `atender`). [Probable] Como la prueba mueve la vista desde un reloj
  (`scroll(to:)` y el aumento), AppKit pinta y entrega a Core Animation dentro de esa llamada, en `atender`; en la 0.33, con
  pellizcos de verdad, el tiempo salía en `Core Animation`. En la prueba, pues, `atender` incluye el pintado de AppKit y la
  entrega de Core Animation.
- [Probable] La causa: al dar a una capa una imagen nueva (`contents` = CGImage), Core Animation la prepara para el
  servidor de ventanas en el hilo principal (la copia a memoria compartida y, si el formato o el espacio de color no le
  valen tal cual, la convierte: las nuestras son DeviceRGB, con filas del ancho justo); unos 19 ms por página, justo por
  encima de los 16,7 ms de un fotograma: un fotograma tardío por página. Para una copia sola es mucho (8,5 MB en 19 ms), así
  que probablemente hay conversión. Encaja con la memoria «fuera de malloc» de la 0.37 (hasta 120 MB bajando con capas). El
  lienzo de ahora no tiene ese pico: pinta con el procesador solo la franja que aparece en cada fotograma.
- [Probable] Los atascos, 57 en la 0.37 y 111 ahora con el mismo camino (a zoom 1,4 no hay trozos ni la prueba busca nada):
  cada vuelta lenta dura unos 19 ms (bajar: 878 ms en 46 atascos), justo en el umbral de 16,7 ms, y cualquier carga del Mac
  las pasa a un lado o al otro.
- Memoria: el lienzo por capas sigue ganando (410 MB en uso frente a 556; 22 MB retenidos frente a 225) y roza la meta de
  400. El de ahora, sin cambios de código, salió peor que en la 0.37 al alejar (41 páginas en blanco y una vuelta de 454 ms):
  variación entre pasadas con el Mac ocupado.
- Prueba a mano del usuario (14:14, lienzo por capas, zoom 3,9–4,7, de la página 1 a la 50): unas diez vueltas largas de
  50–75 ms, todas en `atender` y con lo nuestro a cero, y no notó «nada diferente»; solo algo borroso al desplazar (la
  versión pequeña mientras llega la nítida, como en el de ahora), que da por normal.
- Decidido (14:16): los fotogramas tardíos no se arreglan ahora. Las superficies (`IOSurface`) que los quitarían quedan
  apuntadas para más adelante (§1, «Encargos del usuario para su momento»): el usuario solo las quiere si ahorran memoria o
  procesador, y la variante que ahorra toca el motor para un ahorro pequeño en uso normal.

**Resultado de la 0.37** (11/12/2026; instalada a las 13:09, compiló a la primera, 1391 de 1391 y el corpus 3190 de 3190;
la prueba fija con los dos lienzos seguidos, en la Retina del MacBook Air, ×2, válidas las dos: el de ahora de 13:10:43 a
13:12:15 y el por capas de 13:12:18 a 13:13:50; el usuario siguió trabajando y no vio nada raro).

| | De ahora | Por capas | Meta |
| --- | --- | --- | --- |
| Procesador de la app | 22,9 s | 24,3 s | menos que el de ahora: no (+6 %) |
| En uso máx | 520 MB | 396 MB | ≤ 400: sí, justo |
| Huella máx | 893 MB | 647 MB | — |
| Retenido máx | 180 MB | 45 MB (bajando 15, subiendo 0) | ≈ 0: casi |
| Alejar: vueltas largas, peor | 6, 250 ms | 0 | ninguna > 50 ms: sí |
| Atascos | 8 | 57 (bajar 26, subir 14, acercar 11, alejar 6) | sin empeorar: no |
| Páginas en blanco | 10 | 2 | sin empeorar: sí |
| Al acabar, quieto: huella / en uso | 314 / 249 MB | 304 / 233 MB | — |

- [Seguro] El lienzo por capas gana en memoria (124 MB menos en uso y 246 MB menos de huella) y en lo retenido por la vista
  (45 MB como mucho, frente a 180), y al alejar desde el zoom máximo no hay ninguna vuelta larga (el de ahora, 6, hasta 250
  ms). Las vistas de página existen y tienen imagen (al acabar, `vistas de página 2, con imagen 2`).
- [Seguro] Pero desplaza algo peor: bajando, 26 atascos (482,9 ms parados, el peor de 21,6 ms) y subiendo 14 (el peor, 18,0
  ms), frente a ninguno con el de ahora: fotogramas que llegan un poco tarde, no parones. Lo nuestro es barato (`pintar el
  lienzo`, que con capas es `actualizar`: p95 0,1 ms, peor 0,3 ms), así que el tiempo se va en AppKit o Core Animation.
  [Probable] Al dar a una vista de página una imagen nueva, Core Animation la copia a su propia memoria (en `memoria
  desglose`, «fuera de malloc» llegó a 120 MB bajando, que con el lienzo de ahora es 0) y lo hace en el hilo principal: una
  imagen buena a ×2 son 15,7 MB. Por confirmar con una medida del tiempo de cada vuelta por fases (no solo las largas).
- Al acercar con el pellizco, 3 vueltas de 51–55 ms a zoom 2,6–2,8 sin nada nuestro ni pintado. [Suposición] lo mismo.
- El procesador de la app, parecido (+1,4 s en 80 s); el del Mac no sirve aquí (el usuario trabajaba en otras cosas).
- Siguiente (0.38, ya aprobada en el plan): los trozos del zoom alto y lo hallado, en capas, y medir dónde se van esos
  fotogramas tardíos para arreglarlos antes de poner el lienzo por capas por defecto (0.39).

**Resultado de la 0.36.2** (11/12/2026; instalada a las 12:48, 1390 de 1390 y el corpus 3190 de 3190; la prueba, sola, de
12:49:32 a 12:51:04 en la «Pantalla Retina integrada», ×2, la única, válida; el usuario siguió trabajando: procesador del
Mac 220,8 s).

| | 0.36.1 a ×2 | 0.36.2 |
| --- | --- | --- |
| Procesador de la app | 23,9 s | 23,2 s |
| En uso máx | 551 MB | 591 MB |
| Huella máx | 985 MB | 945 MB |
| Retenido máx | 195 MB | 270 MB |
| Alejar: vueltas largas, peor | 3, 1739 ms | 6, 208 ms |
| Atascos | 22 | 8 |
| Páginas en blanco | 1 | 25 (al alejar) |
| Bajar: vueltas largas | 2 (peor 582 ms) | 0 |

- [Seguro] `mejorQueCabe` quita el parón de 1,7 s (la peor vuelta al alejar, 208 ms) y deja más páginas en blanco al
  alejar (25), como se esperaba y el usuario acepta.
- [Seguro] Quedan 6 vueltas de 114–208 ms al pellizcar entre zoom 0,9 y 1,8, todas en atender, con lo nuestro y lo
  pintado en 0–1 ms: 2–4 páginas encogidas desde 2894 × 4096 (4,9–18,3 Mpx tras recortar). [Probable] Es AppKit volviendo
  a pintar el lienzo a cada paso del pellizco: el coste no está en nuestras llamadas de dibujo (0,1 ms), sino en lo que AppKit
  hace con el lienzo al cambiar el aumento. El lienzo por capas no repinta al cambiar el aumento.
- [Seguro] La memoria sigue sin cumplir: en uso hasta 591 MB y 270 MB retenidos por la vista (subiendo). Lo de la 0.36.2 no
  era para eso.
- Las vueltas largas bajando de la 0.36.1 (582 y 87 ms) no salieron esta vez: [Suposición] eran algo de ese momento del Mac.

**Resultado de la 0.36.1 a ×2** (11/12/2026; el usuario desconectó la ZOWIE y reinstaló la 0.36.1 a las 12:36; la prueba,
sola, de 12:38:10 a 12:39:42, válida, en la «Pantalla Retina integrada» del MacBook Air, ×2, la única; el usuario siguió
trabajando: procesador del Mac 157,9 s). Es la cifra de partida del lienzo de ahora donde se notaban los problemas.

| Fase | Procesador app (Mac) | En uso máx | Huella máx | Retenido máx | Atascos | Vueltas largas | En blanco |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Bajar 1→155 en 17 s (+2,5 s) | 7,4 s (50,8) | +485 MB | +728 MB | 165 MB | 2 (658 ms, peor 575) | 2 (peor 582 ms) | 1 |
| Subir | 7,0 s (41,3) | +543 | +763 | 195 | 0 | 0 | 0 |
| Acercar 1,4→8 (×3) | 2,2 s (18,0) | +336 | +470 | 30 | 0 | 0 | 0 |
| Alejar 8→0,1 (×3) | 4,9 s (23,4) | +339 | +963 | 140 | 20 (2177 ms, peor 229) | 3 (peor 1739 ms) | 0 |
| Volver 0,1→1,4 (×3) | 2,3 s (16,2) | +323 | +372 | 114 | 0 | 0 | 0 |
| Quieto 6 s | 0,1 s (8,1) | +241 | +294 | 17 | 0 | 0 | 0 |

Al empezar: en uso 8 MB, huella 22. Lo más: en uso 551 MB, huella 985. Al acabar, quieto: en uso 249, huella 286; cerrado:
en uso 13, huella 61. Procesador de la app, 23,9 s.

- [Seguro] Ninguna meta del camino B se cumple a ×2: en uso 551 MB (≤ 400), 195 MB retenidos por la vista (≈ 0), un parón
  de 1,7 s al alejar desde 8 (ninguna vuelta > 50 ms), 1 página en blanco y dos parones bajando. Confirma el camino B.
- [Seguro] El parón de 1,7 s (12:39:17, alejando hasta 0,1): todo en atender; el lienzo pintó 61 páginas, 59 estiradas,
  362 Mpx (268,5 tras recortar), la mayor de 2894 × 4096: las imágenes pedidas a zooms intermedios del pellizco (con el
  tope de 4096 px) se encogían a miniatura. `claveMostrada` tomaba siempre la más grande. Arreglo en la 0.36.2
  (`mejorQueCabe`).
- Vueltas largas bajando (582 y 87 ms) sin nada estirado ni nuestro (0,5 ms) ni pintado (0,1 ms): [Suposición] la memoria
  del Mac (la app, hacia 700 MB de huella en ese momento, en un MacBook Air) o algo de AppKit al desplazar; se mira con el
  lienzo por capas, que pinta distinto y retiene menos.
- La ventana de 1000 × 720 cupo en la pantalla del MacBook Air.

**Resultado de la 0.36.1** (11/12/2026; instalada a las 12:13, 1388 de 1388 y el corpus 3190 de 3190; la prueba, sola, de
12:14:49 a 12:16:21, válida, tras calentar; el libro, preparado en 0,5 s; el usuario siguió trabajando: el procesador del
Mac, 154,5 s, frente a 97,8 en la primera).

| Fase | Procesador app (Mac) | En uso máx | Huella máx | Retenido máx | Atascos | Vueltas largas | En blanco |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Bajar 1→155 en 17 s (+2,5 s) | 6,6 s (56,2) | +337 MB | +387 MB | 4 MB | 0 | 0 | 0 |
| Subir | 5,8 s (40,6) | +344 | +395 | 0 | 0 | 0 | 0 |
| Acercar 1,4→8 (×3) | 2,6 s (21,0) | +318 | +383 | 22 | 0 | 0 | 0 |
| Alejar 8→0,1 (×3) | 4,1 s (19,9) | +353 | +432 | 38 | 5 (163 ms, peor 43) | 0 | 0 |
| Volver 0,1→1,4 (×3) | 2,5 s (13,7) | +268 | +261 | 8 | 0 | 0 | 0 |
| Quieto 6 s | 0,1 s (3,1) | +244 | +253 | 4 | 0 | 0 | 0 |

Al empezar: en uso 21 MB, huella 24. Al acabar, quieto: en uso 264, huella 272; cerrado: en uso 42, huella 44. Procesador
de la app, 21,8 s en 80 s medidos.

- [Seguro] Otra vez a ×1: «ZOWIE XL LCD», una de las 2 pantallas conectadas. `elegirPantalla` toma la de más píxeles por
  punto, así que [Probable] las dos eran ×1 en ese momento; pero en la primera prueba (12:00) el panel, creado en la
  pantalla principal, dijo ×2 antes de moverse, y las pruebas a mano de la mañana (09:30–10:28) fueron a ×2. El registro no
  lo aclara: no apunta qué pantallas hay ni cuál se eligió. Preguntado al usuario (en qué pantalla salió y en cuál lee).
- [Seguro] A ×1, el lienzo de ahora cumple en esta prueba las metas del camino B: en uso como mucho 374 MB (meta ≤ 400),
  lo retenido como mucho 38 MB (al alejar; bajando, 4), ninguna vuelta larga (tampoco al alejar desde 8), ninguna página en
  blanco; solo 5 atascos al alejar hasta 0,1 (peor 43 ms).
- [Seguro] Lo alto de la primera prueba (430 MB en uso, 135 retenidos, una vuelta de 195 ms) venía del cambio de pantalla
  (imágenes pedidas a ×2 y vueltas a pedir a ×1) y de no calentar: la cifra de partida a ×1 es esta.
- [Probable] Lo que llevó al camino B (926 MB y avisos de macOS bajando deprisa; enganchadas de 0,18–0,47 s al alejar desde
  8) se vio a ×2, con cuatro veces más píxeles por página. Si el usuario lee sobre todo en la ZOWIE, el lienzo por capas
  arreglaría algo que allí no pasa; si lee en una pantalla Retina, la prueba tiene que hacerse con ella conectada.

**Resultado de la primera prueba fija (0.36)** (11/12/2026; instalada a las 11:59, 1387 de 1387 y el corpus 3190 de 3190;
la prueba, sola, de 12:00:21 a 12:01:46, válida; el libro, preparado en 0,5 s con todo del disco; el usuario siguió
trabajando en otras apps).

| Fase | Procesador app (Mac) | En uso máx | Huella máx | Retenido máx | Atascos | Vueltas largas | En blanco |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Bajar 1→155 en 17 s (+2,5 s) | 7,3 s (26,9) | +414 MB | +630 MB | 135 MB | 1 (176 ms) | 1 (195,5 ms) | 0 |
| Subir | 6,2 s (21,1) | +352 | +376 | 4 | 1 (19 ms) | 0 | 0 |
| Acercar 1,4→8 (×3) | 2,7 s (10,9) | +368 | +429 | 11 | 0 | 0 | 0 |
| Alejar 8→0,1 (×3) | 4,0 s (20,3) | +298 | +444 | 30 | 4 (150 ms, peor 43) | 0 | 0 |
| Volver 0,1→1,4 (×3) | 2,5 s (14,3) | +266 | +260 | 10 | 0 | 0 | 0 |
| Quieto 6 s | 0,1 s (4,3) | +250 | +250 | 6 | 0 | 0 | 0 |

Al empezar: en uso 16 MB, huella 25. Al acabar, quieto: en uso 266, huella 274; cerrado (2 s): en uso 40, huella 47.
Total: procesador de la app 22,9 s en 80 s medidos (29 % de un núcleo de media; bajando, 37 %), del Mac 97,8 s.

- [Seguro] La prueba cayó en una pantalla de 1 píxel por punto: sus líneas `nitidez` dicen `pantalla ×1` (las de todas
  las pruebas del usuario, `×2`) y el cupo guardó 83 páginas en 255 MB (unos 3 MB cada una: ×1). El resumen dijo «×2»
  porque la escala se leyó al crear el panel, aún en la pantalla principal, antes de moverlo a la de `NSScreen.main`; al
  cambiar de pantalla, las primeras imágenes, pedidas a ×2 (1666 × 2358), se pintaron encogidas hasta llegar las de ×1.
  Con ×1, cada página nítida tiene la cuarta parte de píxeles: la prueba sale más ligera que leyendo, y alejar desde 8 no
  da vueltas largas (a ×2, en la 0.35, 179 ms). Arreglado en la 0.36.1.
- [Seguro] Aun a ×1, el lienzo de ahora no cumple la meta de memoria: en uso hasta 430 MB (meta: 400) y huella hasta 655
  MB bajando, con 135 MB de páginas retenidas por la vista; subiendo, en cambio, casi nada retenido (4 MB). Al cerrar el
  libro se suelta todo (40 MB en uso).
- Una vuelta larga de 195,5 ms a los 5 s de bajar, toda en atender, sin apenas nada nuestro (0,3 ms) ni pintado (0,1 ms;
  4 páginas encogidas de las pedidas a ×2: 8,1 Mpx, 2,4 tras recortar): [Suposición] algo que solo cuesta la primera vez
  (el panel recién cambiado de pantalla, el primer desplazamiento) o el arranque de la app, 14 s antes. La 0.35 tuvo una
  parecida al abrir (291 ms). Por eso la 0.36.1 calienta antes de medir y empieza a los 15 s; si sigue, se mira con más
  detalle.
- `prueba_fija.py` en el Mac (por el puente) da la misma tabla a partir del JSON.

**Resultado de la 0.35** (11/12/2026; instalada a las 10:25, 1384 de 1384, el corpus 3190 de 3190; prueba de 10:27 a 10:28,
De Grauwe abierto a zoom 1,34 y, tras ⌘+, 1,67). El usuario (10:28): «Parece funcionar bien».

| Racha | Atascos | Vueltas largas | Lo de más |
| --- | --- | --- | --- |
| Abrir (zoom 1,34) | 2 (306 ms parado, peor 273,2) | 1: 291,1 ms, todo en atender (nuestro 0,2; 2 pequeñas estiradas, 0,2 Mpx) | [Suposición] el primer pintado tras abrir la app |
| 1→254 en 29,5 s (zoom 1,67) | 0 (peor 14,9 ms) | 0 | **747 en blanco**; pequeñas 2662 del disco, buenas 227; retenido como mucho 725 MB; sacadas del cupo por ello 2855; sin adelanto 407 veces |
| 254→1 en 0,3 s | 0 | 0 | 0 en blanco |
| Pellizcos hacia 0,22, 0,10 y 5,27 | 0–1 (22,1 ms) | 0 | retenido como mucho 1–35 MB |
| De zoom alto a 1,01 (8,2 s) | 6 (266,7 parado, peor 90,2) | 3: 93,1 (1 dibujo de 2895×4096, usados tras recortar 4,4 Mpx), 109,9 (5,0 Mpx) y 71,9 ms (4 dibujos, 18,8 Mpx) | retenido 134 MB; sacadas 32 |
| Pellizcos hacia 7,40, 0,10 y 7,62 | 0 | 0 | buenas 86 y trozos 80 en el de 0,10 |
| De 7,62 a 1,02 (2,3 s) | 2 (169,9 parado, peor 106,5) | 1: 178,9 ms (4 dibujos, 47,4 Mpx; usados tras recortar 18,4) | — |

Memoria (`memoria desglose`): 10:27:26, a media bajada: huella 740 MB, en uso 643 (malloc 110 + páginas 533) con el cupo
en 22 MB (2 imágenes) y **24 imágenes del motor (512 MB) vivas fuera del cupo**; sacadas del cupo por lo retenido 1094
desde la línea anterior (llegadas 1108). 10:27:56: retenido 0, cupo 209 MB (111 imágenes), en uso 310. 10:28:26: en uso
343, cupo 253, retenido 0. Ningún aviso de macOS.

- [Seguro] El cupo ajustado a lo retenido (R1 con lo retenido) sale mal: la vista llegó a retener 725 MB de páginas (unas
  35 buenas de 21 MB a zoom 1,67) que el cupo no puede soltar; para dejarles sitio, el cupo se quedó casi vacío y echó
  también las pequeñas que acababan de llegar del disco: 2662 lecturas del disco para 254 páginas (0.34: 256 para 257) y
  747 páginas pintadas en blanco (0.34: 1). La huella no bajó de lo visto (740 MB, a media bajada). [Probable] Sin la regla
  habrían sido unos 230 MB más (el cupo lleno), pero sin páginas en blanco.
- [Seguro] Lo retenido no lo suelta nada nuestro y desaparece en cuanto la vista se repinta entera: a los 30 s ya no había
  nada (10:27:56), y tras cada pellizco (que repinta el lienzo entero, `zoomAcabado`) se quedó en 1–35 MB; bajando sin
  pellizco, sin repintado entero, llegó a 725. Lo mismo que se vio en la 0.22.1 («se sueltan todas en cuanto la vista se
  redibuja entera»).
- [Seguro] El recorte ayuda: al alejar desde el zoom alto, la peor vuelta pasa de 473,1 ms (0.34) a 178,9, y lo procesado
  baja a un tercio o menos (47,4 → 18,4 Mpx). Siguen vueltas de 72–179 ms. [Probable] Hay un coste por dibujo que no baja
  con el recorte: una sola página de 4096 px recortada a 4,4 Mpx tardó 93 ms.
- Al abrir, una vuelta de 291 ms con casi nada que pintar (0.34: un atasco de 42 ms). [Suposición] Lo primero que se pinta
  tras abrir la app; se mira en la siguiente prueba.
- Propuesto al usuario (10:3x) como 0.36: quitar el ajuste del cupo a lo retenido (vuelve el cupo de 256 MB de la 0.34) y,
  en su lugar, cuando la vista retenga más de 192 MB, repintar el lienzo entero (como mucho una vez por segundo) para que la
  suelte; el recorte se queda. No se hizo el repintado: a las 11:05 el usuario aprobó el lienzo por capas (§1, camino B) y
  la 0.36 solo quita la regla y añade la prueba fija.

**Resultado de la 0.34** (11/12/2026; instalada a las 09:50, 1381 de 1381, el corpus 3190 de 3190; prueba de 09:52 a 09:53,
De Grauwe abierto a zoom 1,14 y, tras ⌘+, 1,43). El usuario (09:53): «Todo bien, mejor que antes».

| Racha | Atascos | Vueltas largas | Lo de más |
| --- | --- | --- | --- |
| 1→257 en 15,1 s (zoom 1,43) | 0 (peor 14,1 ms) | 0 | 1 en blanco; pequeñas 256 del disco, buenas 180 |
| 257→86 en 6,8 s | 0 | 0 | 0 en blanco; fuera del cupo 6 (93 MB) |
| 86→2 en 7,0 s | 0 | 0 | 0 en blanco |
| Pellizco hasta 0,10 (1,6 s) | 2 (57,4 ms parado, peor 28,8) | 0 | buenas 53 |
| Pellizco hasta 8 | 0 | 0 | trozos 24 |
| De 8 a 1,72 y 0,37 (1,2 s) | 9 (705,8 parado, peor 166,7) | 3: 236,4 (6 dibujos, 71,1 Mpx), 58,4 (2, 23,7) y 473,1 ms (22, 260,8) | todas las estiradas, de 2895×4096 y con el suavizado bajo |
| Pellizco hasta 0,10 | 1 (30,4) | 0 | buenas 56 |
| Pellizcos hasta 0,85 (10,7 s) | 5 (135,4 parado, peor 30,9) | 1: 107,3 ms (6 dibujos de 2895×4096, 71,1 Mpx) | trozos 89 |

- [Seguro] Al alejar desde zooms normales, mucho mejor: hasta 0,10 sin vueltas largas y como mucho 29–30 ms (0.33: 93 y
  332 ms). Desde el zoom máximo, no: las vueltas largas siguen cuando hay en pantalla imágenes de 4096 px (las de zoom 8),
  ahora todas con el suavizado bajo: 1,5–3,3 ms por megapíxel dibujado (0.33, con el alto: 4–16).
- [Seguro] Cada dibujo de una página cuenta su imagen entera: en una vuelta se dibujaron 22 páginas de 2895×4096 (260,8
  Mpx). [Probable] AppKit pinta el lienzo por partes y en cada parte se dibuja la imagen entera recortada por la parte, y
  CoreGraphics procesa la imagen entera en cada dibujo encogido (el tiempo sube con los dibujos, no con lo que se ve; los
  dibujos exactos, al desplazar, no cuestan). Lo siguiente para esto: dibujar solo el trozo de la imagen que cae en lo que se
  pinta (`CGImage.cropping`), sin cambiar lo que se ve.
- [Seguro] Memoria a zoom 1,43, bajando deprisa: huella hasta 926 MB (reciclado de las 09:52:19: 926 → 830) y un aviso de
  macOS a las 09:52:22 (huella antes 604): R4 soltó 44 imágenes y quedaron 14 fuera del cupo (218 MB) que retenía la vista
  (en uso 250 = páginas 234 + malloc 16). Otro aviso, a las 09:47:14, con la 0.33 quieta en 185 MB (instalando: el Mac iba
  justo). [Probable] Lo mismo que en la 0.32 (zoom 1,40): las imágenes que la vista retiene van fuera del cupo y se suman a
  él. Lo siguiente para esto: que el cupo cuente lo que la vista retiene (si hay F MB fuera, el cupo guarda como mucho 256 − F).
- Páginas en blanco: 1 en 257 páginas bajando y 0 subiendo, a 17 páginas/s.

**Resultado de la 0.33** (11/12/2026; instalada a las 09:28, 1380 de 1380, el corpus 3190 de 3190; el usuario empezó a
las 09:30, De Grauwe en el visor de prueba, abierto a zoom 1,09). Al abrir: `borrada la carpeta vieja pequenas-400-negras
(10.7 MB)`; texto y 257 pequeñas del disco, preparado en 0,7 s sin motor. Línea del motor, sin letras.

| Racha | Atascos | Vueltas largas | Lo de más |
| --- | --- | --- | --- |
| 1→168 en 10,4 s (zoom 1,09) | 0 (peor 11,0 ms) | 0 | 0 en blanco; pequeñas 172 del disco, buenas 144; fuera del cupo 0 |
| 168→184 en 1,0 s | 1 (89,2 ms) | 0 | fuera del cupo 8 (73 MB) |
| 184→1 en 12,1 s | 0 (peor 8,4) | 0 | 7 en blanco; pequeñas 293 del disco, buenas 158; fuera del cupo 14 (127 MB) |
| Pellizco hasta 8 | 0 | 0 | trozos 21 |
| Pellizco hasta 0,10 (2,9 s) | 6 (417,9 ms parado, peor 156,8) | 2: 332,3 y 92,9 ms | buenas 46 |
| Pellizco 0,10 → … → 0,10 (7,2 s) | 8 (756,6 ms parado, peor 261,7) | 4: 267,6, 119,6, 246,9 y 95,2 ms | buenas 70, trozos 18 |
| Pellizco hasta 1,50 | 0 | 0 | buenas 15 |

Las seis vueltas largas, una a una (zoom al acabarla; páginas estiradas en ella: megapíxeles de las imágenes y la mayor):

| Vuelta | Zoom | Atender (nuestro) | Core Animation y demás | Pintar el lienzo | Llegaron | Estiradas |
| --- | --- | --- | --- | --- | --- | --- |
| 332,3 ms | 0,52 | 332,3 (0,1) | 0,0 | 0,4 ms, 6 páginas | 0 | 6: 40,0 Mpx, la mayor 2494×3529 |
| 92,9 | 0,52 | 92,9 (0,1) | 0,0 | 0,1, 4 | 0 | 4: 22,4 Mpx, 2494×3529 |
| 267,6 | 1,74 | 267,6 (0,1) | 0,0 | 0,2, 2 | 0 | 2: 23,7 Mpx, 2895×4096 |
| 119,6 | 1,74 | 119,6 (0,0) | 0,0 | 0,1, 1 | 0 | 1: 11,9 Mpx, 2895×4096 |
| 246,9 | 0,38 | 246,9 (0,0) | 0,0 | 0,1, 4 | 0 | 4: 33,6 Mpx, 2895×4096 |
| 95,2 | 0,42 | 95,2 (1,0) | 0,0 | 0,0, 1 | 1 | 1: 6,1 Mpx, 2075×2936 |

- [Seguro] Todo el tiempo de las enganchadas está en `atender` (lo que hace AppKit con el gesto del pellizco, que pinta en
  el acto), no en Core Animation (0,0) ni en nuestro código (≤ 1 ms) ni en `LienzoLectura.draw` (≤ 0,4 ms). En cada vuelta
  larga se pintaron páginas con imágenes grandes encogidas, con `interpolationQuality = .high`: de 6 a 40 megapíxeles.
- [Seguro] No van con las imágenes que llegan: en 5 de las 6 no llegó ninguna nítida. Lo dicho en el resultado de la 0.32
  ([Probable] «van con las buenas que llegan») era incompleto: van con lo que AppKit repinta mientras se aleja.
- [Probable] El coste es encoger con el suavizado más fino imágenes mucho mayores que su sitio, que CoreGraphics hace después
  de `draw` (lo pintado se graba y se dibuja luego: por eso `draw` tarda tan poco) y en el hilo principal: crece con los
  megapíxeles (40 → 0,33 s; 34 → 0,25; 6 → 0,1), aunque no en la misma proporción (22,4 → 0,09). Desplazando a zoom fijo
  las páginas caen píxel a píxel (`.none`) y no hay atascos: lo caro es encoger, no pintar. Incluso a zoom 1,74 (la de
  4096 px encogida solo 1,4 veces) costó 0,12–0,27 s.
- [Seguro] El lienzo preparado no sirve: `preparedContentRect` sale vacío (0 páginas; «223,2 pantallas arriba» es la
  distancia al origen), así que AppKit no dice tener nada preparado. Las imágenes del motor vivas fuera del cupo: 8 (73 MB)
  y 14 (127 MB) al acabar las bajadas y 0 en las líneas siguientes. [Probable] Son lo último que pintó la vista, que AppKit
  guarda hasta repintar (§9, «Las imágenes vivas»), y duran poco.
- [Seguro] Memoria: en uso como mucho 296 MB en las líneas `memoria` (09:31:46), huella hasta unos 490 MB (reciclados de
  las 09:31:42–59) y ningún aviso de macOS. No se compara con la 0.32: allí el zoom era 1,40 y cada buena, un 65 % mayor
  (15,7 MB frente a 9,5).
- Propuesto al usuario (09:4x) como 0.34: las imágenes que hay que encoger (más grandes que su sitio; solo pasa durante un
  zoom y hasta que llega la exacta) se pintan con el suavizado bajo (`.low`), y las que se estiran hacia arriba siguen con
  el alto; fuera la línea del lienzo preparado; la prueba, igual y además bajando deprisa a zoom ≈ 1,36 (⌘+ una vez) para
  comparar la memoria con la 0.32.

**Resultado de la 0.32** (11/12/2026; instalada en el Mac a las 00:57, 1374 de 1374 y el corpus 3190 de 3190; probada
de 00:58 a 01:02 con De Grauwe, la primera vez sin nada en disco; el usuario pasó del visor de Apple al de prueba a las
00:58:13 y cambió tres veces el interruptor de las letras, doc=4–6). El usuario (01:02): «1. Noto que hay enganchadas en
los pellizcos hacia afuera. 2. Olvidamos las letras más negras. Dejamos como las dibuja Chromium y ya está. 3. No parece
haber páginas en blanco -> Eso bien 4. La búsqueda funciona rápido -> Bien.»

| Medida | Antes (0.31 y puerta 2) | 0.32 |
| --- | --- | --- |
| Primera búsqueda de la sesión | 1360 ms («inflation»; el texto, leído de PDFium) | 494 ms («infla», 364 hallazgos; con el texto preparado solo se cargan en PDFium las 71 páginas con hallazgos); la segunda, 267 ms («inflation») |
| Huella del fichero (SHA-256 de 68,6 MB) | — | 214,9 ms la primera vez; 64–107 ms las siguientes |
| Preparar el libro, la primera vez | — | 257 páginas en 22,1 s (motor 7,5 s: 29 ms por página, texto y pequeña; 4 pausas); 11,3 MB en disco |
| Volver a abrirlo | — | texto y 257 pequeñas del disco; preparación en 0,5–1,7 s (10,2 s abierto mientras se bajaba deprisa), motor 0 s |
| Páginas en blanco bajando y subiendo | 0,85 y 0,65 por página (puerta 2, a 8 y 22 páginas/s); 0,77 (0.31, a 32 páginas/s) | Con las pequeñas en disco: 1→161 en 9,7 s (16,5 páginas/s) y 161→1 en 23,9 s, 1 cada una (la de antes de la primera imagen al abrir); 1→24 y 25→1, 0. Recién preparado y con el cupo vaciado por el aviso de macOS de las 00:59:22: 6 en 18,1 s (465 pequeñas del disco) |
| Atascos bajando y subiendo | 0 (peor 15,8 ms) | 1 (23,2 ms) y 1 (17,2 ms); en las demás, 0 |
| Atascos con pellizco | Alejando hasta zooms muy pequeños (0,10–0,57): 5–13 por racha, 349–889 ms parado, peor 146–355; hacia 3,9 y 0,47, 0 | Alejando desde zoom alto hasta 1,3–1,6: 1 (294,4 ms), 16 (3831,5 ms parado en 8,7 s, peor 358,8), 22 (3336,4 ms en 14,1 s, peor 332,5) y 2 (272,3 ms, peor 209,6). Acercando (hasta 3,3–8, cinco rachas) y alejando poco (4,69 → 2,10; 1,31 → 1,01): 0 |
| En uso, como mucho | 335 MB (puerta 2; meta ≤ 500 en todo momento) | **583 MB** (01:00:06, bajando deprisa del disco: malloc 57 + páginas 526, con el cupo en 250) |
| Huella, como mucho | 534 MB (0.31) | 704 MB (01:00:20, justo antes del segundo aviso de macOS) |
| Avisos de memoria de macOS | ninguno | 2: 00:59:22 (huella 321 MB) y 01:00:20 (704 MB); R4 soltó 49 y 43 imágenes |
| Huella quieto con el libro abierto | 311–319 MB (puerta 2); 352 al minuto (0.31) | 243 MB (01:02:06, a los 26 s de parar) |
| Huella 1 s después de cerrar | 57–60 MB | 59 y 66 MB |
| Disco | — | 11,3 MB por libro; 21,0 MB con las dos formas de dibujar las letras |

- [Seguro] La búsqueda y las páginas en blanco, como se buscaba: la primera búsqueda, de 1360 a 494 ms (y 267 la
  segunda); con las pequeñas en disco, una página en blanco por bajada larga (la del primer pintado al abrir), frente a
  0,65–0,85 por página en la puerta 2.
- [Seguro] La preparación no estorbó lo medido: se paró 4 veces, y los atascos salieron en los pellizcos hacia afuera
  igual mientras preparaba (00:58:21–00:58:29) que después (00:59:00–00:59:14). Sus 29 ms de motor por página cuadran
  con la nube (25–45).
- [Seguro] Las enganchadas al alejar no son nuevas (puerta 2, arriba) y no vienen de la memoria: las de las
  00:58:21–00:58:29 fueron con la huella por debajo de 260 MB. Salen al alejar desde zoom alto hasta 1,3–1,6; acercando
  o alejando poco, ninguna. [Probable] Van con las buenas que llegan mientras tanto (3, 20, 82 y 6 en las cuatro rachas
  con atascos; 1–4 en las demás): por encima de zoom 2,43 la buena es la de `ladoMaximo` (4096 px, 47,4 MB en A4), con
  la misma clave, y no se pide otra; por debajo, cada 0,15 s (`pausaPellizco`) llega una nueva, y cada una (y la de
  4096 px mientras sigue) se pinta encogida y no exacta, con `interpolationQuality = .high`. [Suposición] Lo que cuesta
  no está en `LienzoLectura.draw` (pintar el lienzo: peor 0,2 ms en esas rachas), sino en lo que AppKit y Core Animation
  hacen después en el hilo principal con lo pintado (rasterizarlo y mandarlo a la pantalla), lo mismo que hace que la
  vista retenga las imágenes (§9, «Las imágenes vivas»). Sin medir.
- [Seguro] Memoria: falla la meta de la puerta 2 «en uso ≤ 500 en todo momento»: 583 MB a las 01:00:06, con unos 290 MB
  de páginas vivas fuera del cupo (526 de páginas con el cupo en 250: unas 18 buenas de 15,7 MB). R4 atendió los dos
  avisos, pero lo retenido fuera del cupo no se suelta (tras el de las 01:00:20, huella 521 y páginas 391). [Probable]
  Con las pequeñas del disco el motor solo dibuja buenas y llegan casi el doble por segundo (129 en 9,7 s, 13 por
  segundo; 0.31: 50 en 7,0 s, 7 por segundo), y la vista retiene las que ha pintado. [Suposición] El Mac iba justo de
  memoria por otras apps: el primer aviso llegó con 321 MB. Quieto y al cerrar, bien (243 y 59–66 MB).
- Propuesto al usuario (01:1x): 0.33, quitar las letras más negras y medir, sin cambiar nada a la vista, las vueltas
  largas del hilo principal (cuánto se va en atender eventos y avisos, cuánto en pintar y mandar a la pantalla, lo
  nuestro de cada parte y qué imágenes se pintaron estiradas) y cuánto lienzo tiene AppKit preparado fuera de lo
  visible; el arreglo de las dos cosas, en la 0.34, con lo medido.

**Resultado de la sesión de la puerta 2** (10/12/2026, con la 0.31; el usuario reinstaló a las 22:40, sin necesidad:
1366/1366 y la medida del paso 2c, 72 / 22 / 5 MB). Visor propio de 22:42 a 22:45 (el usuario: «Empecé a las 22:43»;
hizo el paso 4 antes del 3 y cerró el libro siete veces, no veinte); Apple de 22:45:37 a 22:48:18. El usuario: «Hay
algunos tirones pero no son sustanciales. También hay páginas en blanco»; del de Apple, «llega a un zoom muy superior al
nuestro, busca más rápido y no tiene hojas en blanco. Pero tampoco veo un problema en estas cuestiones, teniendo en cuenta
lo que hemos ganado». De las letras no dijo nada.

| Medida | Visor propio | Apple |
| --- | --- | --- |
| Abrir De Grauwe: primera vista | 59,3 ms la primera vez; 35–38 ms las siguientes | 180,1 ms la primera vez; 108–128 ms las siguientes |
| Bajar y subir (sin pellizco) | 1→257 en 31,0 s y 257→1 en 11,7 s: 0 atascos (peor 15,8 ms); 0,85 y 0,65 en blanco por página | 0 atascos (peor 9,7 ms); sin páginas en blanco (a ojo) |
| Alejar el zoom con pellizco | Desde 8 a 0,57: 8 atascos (348,7 ms parado, peor 146,3); a 0,10: 6 (peor 35,6) y 7 (540,8 parado, peor 228,9); a 0,28: 5 (888,2 parado, peor 354,9); a 0,14: 13 (856,7 parado, peor 279,0). Hacia 3,9 y 0,47: 0 | 0 atascos en todas sus rachas (peor 6,2 ms) |
| Zoom máximo | 8 | «muy superior» (a ojo) |
| Primera búsqueda («inflation») | 364 hallazgos en 71 páginas en 1360 ms (texto de las 257 páginas leído de PDFium) | «más rápida» (a ojo; no se apunta) |
| Memoria en uso, como mucho | 335 MB (22:43:35; páginas 252 + malloc 83) | — |
| Huella quieto con el libro abierto | 311–319 MB a los 10–40 s de parar (22:44:05–22:44:35) | — (no tiene línea periódica) |
| Huella 1 s después de cerrar el libro | 57 MB (antes de abrirlo, 44); tras cada uno de 7 abrir y cerrar: 59–60 MB, sin crecer | 315–326 MB tras cada uno de 10 abrir y cerrar, sin crecer y sin bajar |

- [Seguro] Gana en memoria (al cerrar vuelve a 57–60 MB; Apple se queda en 315–326) y al abrir (3–5 veces antes); empata
  bajando y subiendo (0 atascos). Pierde al alejar mucho el zoom (paradas de hasta 0,35 s, Apple ninguna), en páginas en
  blanco a mucha velocidad, en la primera búsqueda (1,4 s; la segunda va en 0,3 s, §9, 0.29) y en zoom máximo (8).
- [Seguro] Las paradas al alejar salen al llegar a zooms muy pequeños (0,10–0,6: decenas de páginas a la vista); hacia
  3,9 o 0,47 no las hubo. [Suposición] Causa sin medir: el cambio de tamaño del lienzo tras el pellizco o las muchas
  imágenes que llegan a la vez (98 buenas en una racha de 2,4 s).
- Metas de memoria de la puerta 2: en uso ≤ 500 en todo momento ✓ (335); huella al minuto ≤ 500 ✓ [Probable: 319 a los
  40 s, quieta; el libro se cerró a los 52 s]; ≤ Apple ✓ [Probable: Apple, 315–326 incluso con el libro cerrado]; al
  cerrar, en uso a menos de 100 MB de antes en 1 s ✓ (15 frente a 22); 20 aperturas sin crecer: 7, sin crecer ✓ [Probable].
- Propuesto al usuario (22:5x): dar la puerta 2 por pasada, como él la ve, con cuatro retoques para F5 (las paradas al
  alejar mucho el zoom, primero medidas; leer el texto en segundo plano al abrir para la primera búsqueda; subir el zoom
  máximo si hace falta; las páginas en blanco a mucha velocidad, límite del motor), y las letras como están si no notó
  diferencia. Lo siguiente, antes de F3: el texto de las páginas escaneadas (§1, «Páginas sin texto»).

**Resultado de la 0.31** (10/12/2026, 22:22–22:24; De Grauwe con el visor propio, recién abierta la app). El usuario:
«Todo aparentemente igual»; «Ya ha pasado el minuto» (22:24).

- [Seguro] El ajuste llegó: `memoria malloc: MallocSpaceEfficient=1 puesto al arrancar (Info.plist, LSEnvironment)`
  (22:22:03). Huella al abrir De Grauwe: 45 MB (0.30: 74).
- Rachas: 1→228 en 7,0 s (32,4 páginas/s, la bajada más rápida hasta hoy), 0 atascos, 0,77 en blanco por página (175),
  pequeñas 199 / buenas 50, zoom 1,09; 226→51 en 7,6 s (23,0 páginas/s), con pellizco hasta zoom 4,20, 0 atascos, 0,67
  por página (118), pequeñas 152 / buenas 55 / trozos 9. [Seguro] Ningún atasco en toda la prueba, salvo uno de 31 ms al
  abrir (0.30: 2 y 4 con pellizco; 0.27–0.28: 8–10). [Probable] Las páginas en blanco, como en la 0.27–0.28 a esa
  velocidad (0,72 a 28,8 y a 39,1 páginas/s): esta versión no las toca.
- [Seguro] Memoria: huella hasta 534 MB bajando (reciclado de las 22:22:55: 534 → 477; 0.30: 699; 0.27: 985). Parada la
  última racha a las 22:23:13,6: 330 MB a los 20 s, 352 a los 50 s («quieto») y 352 a los 80 s. Desglose: anónima 332 ≈
  en uso 333 (malloc 83 + páginas 251) y resto 20: lo que queda es lo que el visor guarda a propósito (cupo, R1) y la
  página abierta (R5, zoom 4,2), no memoria apartada. Meta de la huella al minuto (≤ 500 MB): cumplida, sin aviso de
  macOS de por medio.
- [Seguro] La medida del instalador, repetida (22:20): apartados 72 / 24 / 4 MB (como viene / `MallocLargeCache=0` /
  `MallocSpaceEfficient=1`; hasta 160 / 81 / 51 dibujando; 61,3 / 59,4 / 61,2 ms por página). Como viene, lo apartado
  varía de una vez a otra (37 y 72); con el ajuste, 4–5.
- [Probable] Con la memoria resuelta por malloc, el fondo grande de los trozos ya no pesa en la huella al minuto; el
  pequeño solo adelantaría los trozos (van detrás del fondo en `ordenDibujos`) en las páginas pesadas, a cambio de
  verse más borroso ese rato. Propuesto al usuario dejarlo grande y pasar a la prueba de la puerta 2, con los atascos
  conocidos (pellizco desde 8, final de la primera búsqueda) a mirar en ella.

**Resultado de la 0.30** (10/12/2026, 17:51–17:53; De Grauwe con el visor propio, recién abierta la app). El usuario:
«Se ven páginas en blanco, no sé si más o menos. Pero se ven. Por lo demás, todo funciona como antes»; y «parece que el
scroll hacia abajo con el trackpad reacciona menos», sin saber si por el gesto o por atascos.

| Hora | Racha | Páginas/s | Atascos | En blanco por página | Pequeñas / buenas | Zoom |
| --- | --- | --- | --- | --- | --- | --- |
| 17:51:29 | 1→233 en 10,3 s, con pellizco | 22,5 | 2 (peor 52 ms) | 0,61 (142) | 219 / 88 | 0,72 |
| 17:51:42 | 233→38 en 12,0 s | 16,2 | 0 | 0,73 (142) | 197 / 109 | 0,72 |
| 17:51:52 | 38→251 en 9,3 s, con pellizco | 22,9 | 0 | 0,54 (114) | 185 / 56 | 1,37 |
| 17:52:02 | 251→95 en 8,1 s, con pellizco | 19,3 | 4 (peor 95 ms) | 0,47 (74) | 107 / 68 | 1,31 |

- [Probable] Algo menos de páginas en blanco, no la mitad segura. Frente a rachas parecidas de antes: 0,54 frente a 0,80
  (0.27, 16:02:22: 1→228 a 23,6 páginas/s y zoom 1,29); 0,61 frente a 1,03 (0.28, 16:48:46: 43→203 a 23,2, zoom 0,76,
  con pellizco); 0,47 frente a 1,16 (0.27, 16:02:57: 228→30 a 15,7, zoom 1,12, con pellizco); pero 0,73 frente a 0,63
  (0.28, 16:50:19: 144→21 a 28,0, zoom 0,76). La cuenta es de pintados, no de páginas: bajando más despacio, una página
  en blanco se pinta más veces, así que solo se comparan rachas a velocidad parecida.
- [Seguro] Lo que mueve la página no se paró bajando sin pellizco (0 atascos) y con pellizco, como antes (2 y 4; en la
  0.27–0.28, 8–10). [Probable] La sensación de que el desplazamiento «reacciona menos» no viene de la 0.30: no añade
  trabajo al hilo principal (decidir qué se pide son unos microsegundos). [Suposición] Puede ser el gesto, un atasco justo
  al empezar uno (los dos de las 17:51:29, con pellizco) o el Mac corto de memoria: macOS avisó a las 17:52:41 (abajo).
- [Seguro] Memoria: huella hasta 699 MB (17:51:58), en uso como mucho 358 (17:51:45); 13 s después de parar, 398 (cupo
  250). A las 17:52:41, un aviso de memoria de verdad de macOS (no fingido): R4 soltó 126 imágenes del cupo y la huella
  bajó de 398 a 159; a los 73 s de parar, 117 MB. Siete reciclados (R2) en 33 s; en dos, la huella bajó (592 → 411).

**Resultado de la 0.28** (10/12/2026, 16:47–16:51; De Grauwe con el visor propio; vídeo del usuario de 17 s, 16:50). El
usuario: «Todo va muy bien, el panel sigue a la página», pero la miniatura marcada no queda en medio, «lo que sería lo
ideal»: en el vídeo, bajando se queda pegada al borde de abajo y subiendo al de arriba (es lo que hace `scrollToVisible`,
desplazar lo justo, como Vista Previa).
- [Seguro] Instalada a las 16:46: 1353 de 1353. Panel abierto y cerrado varias veces (`se ven` con 279, 238 y 4 pt: la
  página manda el ancho mientras el panel se abre, y las miniaturas se recolocan); clics que llevan a las páginas 241, 43,
  202 y 144. Ningún `lectura dibujo` con fallo.
- [Seguro] Bajando deprisa: 0,72 pintados en blanco por página (234→58, 16:49:14) y 0,63 (144→21, 16:50:19), como en la 0.27.
- [Seguro] Atascos: con pellizco, como en la 0.27 (16:48:26: 2, peor 128 ms; 16:48:46, bajando 43→203 con pellizco y el
  panel cerrado: 10, peor 65 ms); sin pellizco y con el panel abierto, 3 (peor 61 ms) bajando 234→58. [Suposición] El panel
  siguiendo a la página a esa velocidad; en la 0.27, sin panel, 0. Para los retoques del final, con lo demás de fluidez.
- [Seguro] Memoria: en uso, como mucho 327 MB (16:49:30); un minuto después de parar, huella 710 MB (16:51:00 y 16:51:30;
  fuera de malloc 229, retenida 151): lo de siempre (retoques). Vivas fuera del cupo, 35 imágenes (17 MB) [Probable: las
  versiones pequeñas que retiene el panel de lo que pintó].

**Resultado de la 0.27** (10/12/2026, 16:01–16:06; De Grauwe con el visor propio, recién abierta la app; captura del
usuario a zoom 8 en una página con texto, nítida). El usuario: «No hay atascos y se ve bien y nítido muy rápido»; «Aún
quedan páginas en blanco cuando se mueve muy rápido»; con zoom, «no parece haber saltos»; «en las páginas donde el texto
está reconocido, se ve perfectamente».

| Hora | Racha | Atascos | Páginas pintadas en blanco | Pequeñas / buenas / trozos |
| --- | --- | --- | --- | --- |
| 16:02:23 | bajar deprisa: 1→228 en 9,6 s (24 páginas/s), zoom 1,29 | 0 | 182 (0,8 por página) | 221 / 81 / 0 |
| 16:02:31 | ampliar a 8 con el pellizco en la 228 | 0 | 0 | 0 / 6 / 59 |
| 16:02:39 | moverse a zoom 8 | 0 | 0 | 0 / 1 / 16 |
| 16:02:58 | subir 228→30 y alejar con el pellizco hasta 1,12 | **9 (parado 570 ms, peor 104,5)** | 230 | 217 / 81 / 4 |
| 16:03:09–26 | ampliar a 8 en la 17 y moverse | 0 | 0 | 4 / 3 / 49 |
| 16:03:56 | 17→242 y alejar hasta 0,61 | **8 (parado 609 ms, peor 123,5)** | 216 | 250 / 91 / 99 |
| 16:05:37 | 242→17 a 0,61 (29 páginas/s) | 0 | 162 | 97 / 80 / 0 |
| 16:05:45 | ampliar a 8 en la 17 | 0 | 0 | 0 / 3 / 42 |
| 16:06:07 | alejar con el pellizco hasta 1,14 | **10 (parado 530 ms, peor 88,0)** | 0 | 3 / 6 / 9 |

- [Seguro] Los trozos funcionan: a zoom 8, unos 170 llegados, sin páginas en blanco ni atascos al moverse; el usuario no
  ve saltos. Ningún `lectura dibujo` con fallo.
- [Seguro] Páginas en blanco bajando muy deprisa: 0,8 pintados en blanco por página pasada (0.26: 1,9 a 30 páginas/s), es
  decir, un 60 % menos, pero siguen (a 29 páginas/s, 16:05:37: 0,7 por página). [Probable] Por qué: el motor es una sola
  cola en serie (PDFium no admite dos llamadas a la vez) y `enVueloMaximo` = 2 deja una imagen dibujándose y otra
  esperando; una pequeña que se vuelve urgente espera detrás de las dos. Medido en la nube (De Grauwe, `/tmp/medir027b`):
  la buena a zoom 1,29 en pantalla ×2 (1536×2173 px, 13,4 MB), 20–28 ms en las páginas con texto, 47–49 ms en las solo
  escaneadas (215, 228) y 67 ms en la 17 (con trazos del usuario); la pequeña, 13,5 ms de mediana (400 px; 10,5 a 200
  px), porque hay que leer entero el fondo escaneado. A zoom 1,29 la página (1086 puntos) es más alta que la pantalla:
  alrededor más tres pantallas por delante son unas 3 páginas, unos 130 ms a 24 páginas/s; esperar detrás de dos buenas
  se come buena parte. Además, R2 recicló el documento dos veces en esa racha (16:02:17 y 16:02:20: cerrar y reabrir,
  con sus cachés vacías). Retoques posibles (anotados para el final): una sola buena en camino a la vez, para que una
  pequeña nunca espere detrás de dos, y las pequeñas más lejos (son de 0,5–0,9 MB). Ninguno detecta la velocidad.
- [Seguro] Atascos al alejar el zoom con el pellizco desde 8 (9, 8 y 10, de hasta 123,5 ms), no al acercarlo; el usuario
  no los nota (de media, de 53 a 76 ms cada uno). [Suposición] La causa no se sabe: las dos sospechas no cuadran con lo medido.
  Soltar la memoria: al alejar, R1 quita las páginas de zoom 8 (unos 45 MB cada una) en el hilo principal, pero `munmap`
  es barato (medido en la nube, `/tmp/medir027b/munmap.c`: 0,9 ms por 47 MB, 0,23 por 13,4 MB; lo caro, 13,2 ms por 47
  MB, es estrenar la memoria, que se hace en el hilo del motor). Pintar: pintar el lienzo no pasó de 0,8 ms. Quedan
  AppKit o Core Animation al cambiar el tamaño del documento a cada paso del pellizco, u otra parte nuestra del hilo
  principal. Para saberlo (retoque del final): medir cada parte nuestra del hilo principal durante el pellizco y, si
  ninguna da esos 50–76 ms, es de AppKit.
- [Seguro] Por qué las páginas con texto reconocido se ven perfectas a zoom 8 y las otras no: en De Grauwe, las páginas
  1–214 llevan el texto como letras visibles (modo 0, unas 375–615 por página; el OCR redibujó las letras) sobre un fondo
  escaneado a 150 ppp; las 215–257 son solo una imagen escaneada a ~290 ppp, sin letras. A zoom 8 en pantalla ×2 harían
  falta ~1150 ppp: esas se ven borrosas con cualquier visor [Probable para el de Apple].

**Trozos: comprobado en la nube antes de la 0.27** (10/12/2026; pypdfium2 con PDFium 8193; scripts de un uso en
`/tmp/medir027`, no en git). La página entera a una escala que cabe (sin tope) frente a la misma página en trozos de 1024
px con `FPDF_RenderPageBitmap` de origen negativo:

| Página | Escala | Página entera | Trozos | Iguales |
| --- | --- | --- | --- | --- |
| PDF del motor, 1 (400 × 300 pt) | 3 | 1200 × 900 px, 1 ms | 2 × 1 | Byte a byte |
| PDF del motor, 2 (160 × 280 pt) | 3,7 | 592 × 1036 px | 1 × 2 | Byte a byte |
| De Grauwe, 23 (escaneada, 375 letras) | 4,8 | 2857 × 4042 px, 81 ms | 3 × 4, 121 ms en total | Casi: diferencia máxima 2 en lo que se ve |
| De Grauwe, 17 (escaneada, 615 letras y 16 trazos) | 4,8 | 2856 × 4042 px, 228 ms | 3 × 4, 261 ms en total | En 2 de 4 trozos mirados, distinta en los trazos (subrayados a mano sobre el escaneado): hasta 198, 2,9 % de los píxeles de un trozo; sin desplazamiento (el mejor, dx = dy = 0); el texto, igual |

- [Seguro] Los trozos caen en su sitio (sin desplazar) y el texto sale igual. [Probable] Los trazos de la 17 llevan
  transparencia o fusión y PDFium los mezcla de otra forma cuando el dibujo se recorta: en un trozo pueden verse algo
  distintos que en la página entera y, en el borde entre dos trozos, un salto leve. Primera versión: se acepta (lo pidió
  así el usuario) y se mira si se nota.
- El coste de dibujar en trozos lo que se ve es parecido al de la página entera a esa escala (la 17: 261 frente a 228
  ms en total, pero solo se piden los trozos visibles).

**Resultado de la 0.26** (10/12/2026, 15:36–15:39; primero el visor de Apple con De Grauwe, abrir y bajar hasta la 257, y
luego, en la misma sesión de la app, el propio, de zoom 1,40 a 1,00 con el pellizco). El usuario: el propio «va más fluido
que el de Apple, no se atasca. Mientras que el de Apple sí»; las páginas, «en su mayoría, se pintan como has indicado, pero
sí que hay alguna que queda en blanco»; «Cuando aterrizo en una página o voy más lento, nada queda borroso, todo se limpia
adecuadamente y queda igual de nítido que antes».

| Hora | Visor | Racha | Atascos (> 16,7 ms) | Páginas pintadas en blanco | Imágenes: pequeñas / buenas |
| --- | --- | --- | --- | --- | --- |
| 15:37:21 | Apple | 18,8 s, 898 cambios, 1→1 | 1 (24,0 ms) | — | — |
| 15:37:29 | Apple | 7,2 s, 378 cambios, 1→257 | 1 (21,1 ms) | — | — |
| 15:37:37 | propio | abrir (6 cambios) | 1 (83,4 ms) | 1 | 2 / 2 |
| 15:37:44 | propio | bajar muy deprisa, con pellizco: 1→185 en 6,1 s (30 páginas/s) | 0 (peor 9,2 ms) | 350 | 159 / 54 |
| 15:38:08 | propio | 23,3 s, 1239 cambios, 185→137 | 0 (peor 8,6 ms) | 677 | 351 / 210 |
| 15:38:10 | propio | 1,6 s, 91 cambios, 137→151 (9 páginas/s) | 0 (peor 6,5 ms) | 4 | 14 / 14 |

- [Seguro] El propio, 0 atascos al desplazarse; el de Apple, 2 (24 y 21 ms), y el usuario lo nota menos fluido: lo que nota
  en Apple no son solo atascos del hilo principal (sus mosaicos se dibujan aparte).
- [Seguro] La versión pequeña llega a casi todas las páginas (159 pequeñas para 184 páginas a 30 páginas/s), pero a esa
  velocidad aún se pintan páginas sin imagen (350 veces en 6,1 s); a 9 páginas/s, casi nunca (4). Al parar, la buena
  sustituye a la pequeña (usuario).
- [Probable] Por qué quedan en blanco a 30 páginas/s: la pequeña se pide cuando la página entra en «alrededor» (una
  pantalla), poco antes de verse, y espera a las buenas que ya van de camino (hasta 2). Afinado posible, no pedido: pedir
  pequeñas más lejos en la dirección en que se baja y no pedir buenas mientras se baja muy deprisa (unos MB).
- Memoria: esta sesión no vale para el propio. Al abrirlo, malloc en uso ya era 822 MB con el cupo en 1 MB: lo dejó el
  visor de Apple, usado antes en la misma sesión (como en la 0.15, PDFKit no devuelve lo que usó); huella de 718 a 1205 MB,
  y los reciclados (R2) no la bajan. Confirma que la puerta 2 se mide con cada visor en su propia sesión.
- Atasco de 83,4 ms al abrir el propio (en la 0.25, 29,5): [Suposición] por la memoria heredada; sin seguimiento por ahora.
- El usuario preguntó (15:39) si la nitidez con mucho zoom (trozos) tiene arreglo sencillo sin problemas de memoria: [Probable]
  sí en memoria (los trozos cubren solo lo que se ve: una pantalla del Air son ~20 MB, menos que la página estirada de
  45 MB, y PDFium trabaja con menos memoria por trozo), y de tamaño mediano, como la 0.26 o algo más. Sigue «no por ahora».

**Resultado de la 0.25** (10/12/2026, 12:05–12:07; De Grauwe a zoom 1,40, pantalla ×2; primero el visor propio y, a las
12:07:18, el de Apple en la misma sesión de la app; el usuario: «Todo perfecto»):

| Hora | Visor | Racha | Atascos (> 16,7 ms) | Peor retraso (ms) | Pintar el lienzo, peor (ms) |
| --- | --- | --- | --- | --- | --- |
| 12:05:48 | propio | abrir (6 cambios) | 1 (29,5 ms) | 29,5 | 0,1 |
| 12:05:54 | propio | bajar deprisa: páginas 1→138 en 4,8 s, 242 cambios; 101 imágenes llegadas | **0** | 8,8 | 0,2 |
| 12:06:04 | propio | despacio: 6,8 s, 327 cambios, 138→139 | 0 | 3,8 | 0,4 |
| 12:06:49 | propio | despacio, con pellizco: 43,3 s, 2276 cambios, 139→145, zoom 2,21 | 0 | 6,9 | 0,3 |
| 12:07:12 | propio | con pellizco: 21,5 s, 896 cambios, 145→147, zoom 3,49 | 1 (68,4 ms) | 68,4 | 0,3 |
| 12:07:32 | Apple | bajar deprisa: páginas 1→132 en 11,9 s, 517 cambios | 1 (17,4 ms) | 17,4 | — |
| 12:07:38 | Apple | despacio: 4,5 s, 177 cambios, 132→133 | 1 (21,0 ms) | 21,0 | — |

- [Seguro] El propio no se atascó bajando deprisa ni leyendo: 2 atascos en unos 77 s de rachas, al abrir (29,5 ms) y con el
  pellizco a zoom 3,49 (68,4 ms). Pintar el lienzo le cuesta como mucho 0,4 ms: las páginas llegan ya dibujadas. Apple,
  2 atascos en 16 s (17,4 y 21,0 ms). Los «tirones» de la 0.15 en las mismas rachas (13 en la bajada del propio, con 0
  atascos; 30 en la de Apple) confirman que no miden atascos.
- Orientativo, no la puerta 2: el de Apple, en la misma sesión de la app y justo después; y el usuario bajó a distinta
  velocidad (28 páginas/s con el propio, 11 con el de Apple).
- [Probable] Bajando a 28 páginas/s llegaron 101 imágenes para 137 páginas: unas cuantas pasaron en blanco. El usuario
  descartó medir el tiempo en blanco (12:08); a las 15:19 dijo que sí lo notó («Sí, me di cuenta. Pero eso no se podría
  solucionar bien sin gastar mucha memoria, ¿no?») y que también notó los atascos del de Apple («Lo noté»). Propuesto
  (15:2x): antes de la nítida, una imagen pequeña de cada página (~0,5 MB, la misma que harán las miniaturas), estirada
  mientras llega la nítida.
- Memoria (cerrada; se mira en la puerta 2): en uso, como mucho 360 MB (12:05:53, tras la bajada: 345 de páginas, 6
  retenidas por la vista además del cupo); huella 539 tras la bajada, 460 leyendo y **622 tras el pellizco a zoom 2,21**
  (en uso 242; malloc retenida 153; fuera de malloc 163). [Seguro] Lo de PDFium que malloc guarda aparece también bajando
  deprisa a zoom normal (retenida 162 MB a las 12:05:53), no solo al ampliar páginas pesadas, como se le dijo al usuario a
  las 11:5x [Probable entonces]: corregido con él a las 12:1x. Con todo cerrado al pasar al de Apple, 278 MB (retenida
  165, fuera de malloc 82). La meta de la huella al minuto de parar (≤ 500) está en riesgo en la puerta 2. Si falla, una
  idea sin probar [Suposición]: `MallocSpaceEfficient=1` en `LSEnvironment` de Info.plist, que hace que malloc devuelva
  antes lo soltado.

**Resultado de la 0.24** (10/12/2026, 11:40–11:45; R3 con 5 s; De Grauwe ampliado con el pellizco hasta zoom 7,59 en la
página 17 y el KOF en otra pestaña; otra sección diez segundos; dos avisos fingidos; al final, todo cerrado. MB; en uso =
malloc + páginas):

| Hora | Suceso | Huella | En uso | Retenida | Fuera de malloc |
| --- | --- | --- | --- | --- | --- |
| 11:41:16 | vaciar el KOF, tras ampliar De Grauwe | 578 | 215 (19 + 196) | 53 | 247 |
| 11:41:35 | volver al KOF (reabierto en 7,1 ms; nítida en 64,1) | 571 | 266 (51 + 215) | 45 | 221 |
| 11:41:40 | vaciar De Grauwe | **86** | 29 (16 + 13) | 80 | **0** |
| 11:41:48 | volver a De Grauwe, página 17 a zoom 7,59 (reabierto en 43,4; nítida en 302,0) | 481 | 247 (29 + 217) | 73 | 101 |
| 11:42:04 | vaciar De Grauwe con la Mesa oculta (`lienzo nuevo`; ninguna página viva) | 284 | 14 (14 + 0) | 90 | 164 |
| 11:42:12 | volver (reabierto en 43,1; nítida en 363,3: dos páginas a zoom 4,7) | 468 | 126 (36 + 90) | 81 | 201 |
| 11:43:02–11:43:32 | quieto, 13 imágenes en el cupo | 564 | 314 (66 + 249) | 50 | 183 |
| 11:43:44 | aviso fingido (12 fuera del cupo; 1 reciclado) | 567 → 510 | 208 (17 + 191) | 99 | 186 |
| 11:44:00 | aviso grave fingido (10 fuera del cupo; 1 reciclado) | 558 → 367 | 62 (17 + 45) | 107 | 180 |
| 11:44:35 | vaciar De Grauwe | 613 → 367 | 67 (21 + 46) | 103 | 182 |
| 11:45:04 | todo cerrado, un segundo después | 324 | 20 (20 + 0) | 104 | 184 |

- [Seguro] Las páginas vuelven en el acto: cada vez que se sueltan, la huella baja al menos lo que ocupaban (11:41:40, 571 →
  86; 11:44:00, páginas −146 y huella −191; 11:44:35, páginas −169 y huella −246). Los dos avisos fingidos bajaron la huella
  (en la 0.23, tres de cuatro no). La vista sigue reteniendo lo dibujado con un aviso (11:43:44: 10 vivas, 1 en el cupo).
- [Seguro] Desde las 11:42 queda un apartado «fuera de malloc» de 160–220 MB, también con todo cerrado (11:45:04: 184, sin
  páginas vivas ni documentos en PDFium): no son imágenes nuestras. Y 104 MB de malloc retenida.
- [Seguro] Medido en la nube con el mismo PDFium (8193, `pdf_use_partition_alloc = false`, como el paquete del Mac:
  `~/.tcee/pdfium/chromium-8193/args.gn`) y `libro-degrauwe` a 2894 × 4096 px (45 MB, lo que pide la app a zoom 7,59 en
  pantalla ×2): la página 17 usa de paso hasta 106 MB de malloc (5 antes, 12 después) y tarda 210–250 ms; la 23, la 18 y
  la 30, unos 28 MB y la 23, 55 ms. Memoria nueva frente a reutilizada: 225 frente a 210–250 ms en la 17, 70 frente a 55
  en la 23; tocar 45 MB nuevos, 16 ms. Scripts de un uso en `/tmp/medir024` (no en git).
- [Probable] Lo apartado que queda es la memoria de trabajo de PDFium (y la del pellizco, que redibuja la página a varios
  zooms), soltada a malloc, que la guarda como antes guardaba nuestras imágenes. Los 302 y 363 ms son de la página (la 17
  pesa unas cuatro veces la 23), no de la 0.24; su precio, ~15 ms por imagen de 45 MB [Probable en el Mac], ~3 ms a zoom
  normal (10 MB): el usuario no lo nota.
- R4 recibió un aviso de verdad a las 11:39:45, aún con la 0.23.1 (mientras se fabricaba la 0.24): nada que soltar (136 MB).
- Quitar ese apartado exigiría que PDFium trabaje con menos memoria (dibujar las páginas pesadas por bandas) o fabricar
  PDFium con otro asignador: más trabajo y más riesgo. Propuesto al usuario cerrar aquí la memoria y medir la fluidez del
  visor propio (11:5x); la meta de la puerta 2 se mira en su sesión.

**Meta de la puerta 2** (memoria; cambiada el 9/12/2026 a las 20:16 con el usuario, «Bien. Probemos el resultado», tras el
diagnóstico de la 0.20): leer `libro-degrauwe` de principio a fin con la memoria en uso (malloc en uso de la línea
`memoria desglose`; desde la 0.24, su «en uso», malloc + páginas) ≤ 500 MB en todo momento y la huella ≤ 500 MB al minuto de parar; la huella al minuto, ≤ la de Apple
con la misma lectura; al cerrarlo, la memoria en uso, a menos de 100 MB de la de antes de abrirlo en 1 s, y la huella, al
minuto; 20 aperturas y cierres seguidos sin crecer. Se mide con las líneas R8 en la sesión de la puerta 2, sin pruebas
aparte (prometido al usuario). Antes era la huella en todo momento ≤ 500 MB y a 1 s del cierre: la huella cuenta también
lo ya soltado que malloc guarda un rato (diagnóstico de la 0.20), que en el Mac vuelve solo.

**Resultado de la 0.19 en el Mac** (9/12/2026, 13:25–13:29: `libro-degrauwe` bajando deprisa y `kof-tablas`, con un paso
por el visor de Apple; pantalla sin Retina, así que cada página del libro a zoom 2,29 son 10 MB):
- Pico: huella 633 MB a las 13:26:11 (cupo 245/256 MB, 92 imágenes; 35 páginas leídas desde el último reciclado), por
  encima de la meta de 500. 30 s después, sin hacer nada, 336 MB; con los dos documentos, 347–450 MB.
- R2: cuatro reciclados a las 100 páginas leídas: 513 → 416 y 489 → 402 MB (unos 90 MB), y después 588 → 587 y
  617 → 617 (nada). `Alivio` devolvió 0 MB las cuatro veces.
- Al pasar a Apple (13:28:29), `memoria reiniciar` con todo vaciado: 379 MB (al abrir el libro, 85). A las 13:29:11, ya
  otra vez con PDFium, 137 MB. La memoria vuelve, pero unos 40 s después: la meta de 1 s no se cumple.
- Por investigar después de la 0.19.1 (una cosa por versión): de dónde salen los ~270 MB del pico que no son cupo, ni la
  base, ni lo que retiene PDFium (~35 MB). Sospechas [Suposición]: la copia `Data(datos)` de cada imagen (el doble mientras
  se hace), objetos en `autorelease` en la cola del motor y memoria soltada que macOS aún no ha recogido.

**Memoria: lo que sobra, sesión a sesión** (sobra = huella − huella al abrir − cupo − 1 MB por página leída desde el
último reciclado, lo que retiene PDFium con el libro escaneado; todo de las líneas `memoria`, 9/12/2026):

| Hora | Qué se hacía | Huella | Cupo | Leídas | Sobra |
| --- | --- | --- | --- | --- | --- |
| 13:26:11 | bajar deprisa por el libro | 633 | 245 | 35 | ≈ 268 |
| 13:26:41 | 30 s quieto, cupo lleno | 336 | 253 | 8 | ≈ 0 |
| 14:41:48 | bajar deprisa | 624 | 255 | 89 | ≈ 198 |
| 14:42:18 | bajar deprisa | 719 | 255 | 36 | ≈ 346 |
| 14:58:47 | zoom y capturas | 327 | 106 | 34 | ≈ 112 |
| 15:12:06 | bajar deprisa y pellizcar (0.19.3) | 685 | 246 | 93 | ≈ 267 |

- Mientras se baja deprisa sobra casi tanto como el cupo, como si cada imagen estuviera dos veces; 30 s después, con el
  cupo lleno, no sobra nada. Lo que sobra no va con las imágenes guardadas: va con la actividad y se suelta solo, tarde.
- Sospechas [Suposición], sin medir: (a) memoria que la app suelta y el Mac aún no ha recogido (cada página son dos
  reservas de 10–20 MB: el `[UInt8]` de PDFium y la copia `Data(datos)`); (b) copias que hace CoreGraphics al convertir
  cada imagen (DeviceRGB) al espacio de color de la pantalla al pintarla; (c) memoria de pantalla de AppKit/Core
  Animation (lo que prepara de más al desplazar). `Alivio` dice 0 MB, pero devuelve 0 también si `dlsym` no encuentra
  `malloc_zone_pressure_relief`: no distingue.
- La 0.20 (aprobada, 15:24): solo medir. La línea `memoria` partiría la huella en cupo, malloc en uso, malloc
  retenido (`malloc_zone_statistics`), resto (huella menos anónima: gráficos y cachés) y si `Alivio` encontró la
  función. Con la misma prueba del usuario, se sabrá cuál de las tres es; la 0.21 lo arreglaría. Resultado: la primera
  (memoria soltada que malloc guarda), en «Memoria: diagnóstico de la 0.20».

**Memoria: diagnóstico de la 0.20** (9/12/2026, 16:08–16:11: el libro de De Grauwe bajando deprisa, un pellizco, un
minuto quieto y el paso al visor de Apple; MB, de las líneas `memoria` y `memoria desglose`):

| Hora | Momento | Huella | Anónima | malloc en uso | malloc retenida | Fuera de malloc | Resto | Cupo | Llegadas |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 16:08:39 | al abrir | 71 | 65 | 42 | 48 | 0 | 6 | 8 | 1 |
| 16:08:57 | bajando deprisa | 697 | 686 | 415 | 69 | 201 | 11 | 255 | 191 en 18 s |
| 16:09:27 | después de bajar | 450 | 446 | 347 | 137 | 0 | 4 | 236 | 42 |
| 16:09:57 | 30 s quieto | 378 | 373 | 347 | 137 | 0 | 4 | 236 | 0 |
| 16:10:27 | 60 s quieto | 378 | 373 | 347 | 137 | 0 | 4 | 236 | 0 |
| 16:10:54 | al pasar a Apple, todo soltado | 343 | 339 | 30 | 170 | 139 | 4 | 0 | 3 |

- No es ni Core Animation ni copias del sistema al pintar: «resto» se queda en 4–11 MB [Seguro].
- Lo que sobra es memoria que la app ya soltó y malloc guarda para reutilizarla: «retenida» (huecos libres en sus
  regiones) y «fuera de malloc», que aquí es sobre todo la caché de bloques grandes ya soltados, que
  `malloc_zone_statistics` no cuenta [Probable: crece al soltar muchas imágenes de golpe, 139 MB al vaciar el cupo]. Con
  30–60 s quieto, la huella es la memoria en uso más ~30 MB («retenida» sigue en 137 porque cuenta también lo libre que
  ya no está en memoria; la anónima bajó de 446 a 373).
- Lo que el visor usa de verdad llegó, como mucho, a 415 MB (cupo 255, PDFium ~1 MB por página leída y la app ~70): por
  debajo de la meta de 500. La huella de 697 MB sumaba ~270 MB ya soltados.
- Por qué tanto movimiento: 191 imágenes en 18 s al bajar deprisa (lo visible y el adelanto de R1), y cada una pide su
  memoria dos veces: el `[UInt8]` donde dibuja PDFium y la copia `Data(datos)` de `MotorPDFium.imagen` (8–16 MB cada
  una a ese zoom).
- `Alivio`: la función existe («alivio encontrado»); sus «0 MB» eran de verdad.
- Para valorar con el usuario (lo pidió a las 15:24): en el Mac, lo retenido vuelve solo en un minuto, y antes si otra app
  necesita memoria [Probable: libmalloc la suelta con los avisos de presión]; en el iPad (F6) cuenta para el límite
  hasta que vuelve. Propuesta (sin aprobar): medir la meta por la memoria en uso (≤ 500 MB) y por la huella al minuto de
  parar (≤ 500 MB), y una 0.21 barata: que PDFium dibuje directamente en la memoria de la imagen (una reserva por
  página en vez de dos y sin el relleno a ceros del `[UInt8]`), que quita la mitad del movimiento.

**Memoria: resultado de la 0.21** (9/12/2026, 20:26–20:29). El usuario hizo dos sesiones: A, con la app recién abierta en
el visor de Apple (bajar deprisa) y luego el propio; B, tras cerrar y abrir la app, el propio (bajar deprisa, pellizcar,
quieto) y luego el de Apple. Solo B vale para el visor propio: en A, lo que dejó el de Apple sin soltar (≈ 750 MB de
malloc en uso) se sumó y la huella llegó a 1463 MB.

| Hora (B) | Momento | Huella | Anónima | malloc en uso | malloc retenida | Fuera de malloc | Resto | Cupo | Llegadas |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 20:28:30 | al abrir | 73 | 64 | 48 | 44 | 0 | 8 | 10 | 1 |
| 20:28:38 | reciclado (100 leídas) | 487 → 396 | | | | | | | |
| 20:28:53 | bajando deprisa | 476 | 466 | 329 | 71 | 66 | 10 | 218 | 206 |
| 20:29:23 | 30 s quieto | 485 | 482 | 329 | 71 | 82 | 3 | 218 | 0 |
| 20:29:30 | al pasar a Apple, todo soltado | 96 | 94 | 35 | 141 | 0 | 2 | 0 | 2 |

- Frente a la 0.20, la prueba no fue igual: en la 0.21 cada imagen del cupo pesaba de media 2,2 MB (218/98) y en la 0.20,
  3,2 (255/79), porque la página se veía más pequeña al bajar; en la 0.20, además, había dos documentos abiertos. La
  lectura más alta de la 0.20 fue 776 MB (línea `reciclar` de las 16:09:01, 776 → 455, que no está en su tabla); la de la
  0.21, 487. Bajando deprisa: huella 697 → 476; en uso 415 → 329; lo soltado que se guarda, ~270 → ~137 MB. Si lo guardado
  crece con el tamaño de cada imagen [Suposición], lo que baja por la 0.21 sola es ~25 % (84 → 62 imágenes de su tamaño),
  no la mitad. Lo más claro: al soltarlo todo, 343 → 96 MB (la 0.20 guardaba ~310 MB ya soltados; la 0.21, ~60), más de
  lo que explica el tamaño de las imágenes [Probable].
- Quieto, la 0.21 no devolvió lo soltado: a los 30 s, 485 MB (153 ya soltados; «fuera de malloc» subió de 66 a 82 sin
  imágenes nuevas), cuando la 0.20 estaba en 378 en ese punto. No es comparable: en la 0.20 hubo un reciclado justo al
  acabar de bajar (776 → 455) y en la 0.21 fue a mitad de la bajada (487 → 396). Lo que la app ya soltó vuelve al sistema
  con sucesos (reciclar, cerrar, avisos de presión), no con el tiempo [Probable].
- El visor de Apple (A, app recién abierta: 53–130 MB al abrir): tras bajar 167 páginas en 23 s (37 tirones de más de
  50 ms, el peor de 468 ms), al pasar al propio la huella era 741 MB con 801 MB de malloc en uso, y tras cerrar también
  los documentos del propio (cupo 0, 20:27:51, 32 s después de dejar el de Apple; la última línea antes de cerrar la app)
  seguían 775 MB en uso. Al cambiar de motor, `mesaReiniciar` llama a `MesaMac.reiniciar`, que suelta sus documentos
  (`docs = [:]`, `pdf.document = nil`): [Probable] PDFKit no devuelve lo que usó (como en la 0.15). En B, 112 páginas en 12 s, 22 tirones, el peor de 529 ms; su memoria no quedó medida.
- La meta de memoria nueva: en uso ≤ 500 ✓ (329); huella al minuto ≤ 500: a los 30 s, 485 ✓ por 15 MB (sin la línea de
  60 s: el usuario pasó a Apple a los ~37 s); al cerrar, en uso como antes en 1 s ✓ (35 MB); ≤ Apple ✓ [Probable: 485 frente a
  741, lecturas parecidas]; 20 aperturas y cierres sin crecer: sin probar (puerta 2).
- Para medir bien en la puerta 2: cada visor en su propia sesión, con la app recién abierta, el mismo zoom al bajar y
  esperar el minuto quieto; comparar por MB por imagen del cupo (líneas `memoria`), no solo por la huella.
  Los tirones del visor propio aún no se miden (las líneas `medida desplazar` son del de Apple).

**Línea `nitidez`** (0.19.1, I12; de prueba como R8, se quita en F5): justo antes de cada línea `memoria`, si se pintó algo
desde la anterior. `nitidez: pantalla ×P; al pintar, E píxeles por punto (zoom × pantalla: Z; lo que enseña ctm: C); páginas
pintadas píxel a píxel N veces, estiradas M; peticiones durante el pellizco Q; sin encajar, lo más que se apartarían de un píxel entero: página a,
desplazamiento b, hueco c px; encajadas: página d, lienzo e px` (C, desde la 0.19.2; en la 0.19.1, E era lo que enseña `ctm`
y salió 1,000 siempre; Q, desde la 0.19.3). Cómo leerla:
- E tiene que ser Z. Si no, AppKit pinta el lienzo a otra escala y la pantalla lo estira: zoom por disposición (§2).
  C no cuenta: es lo que enseña `ctm` sin la base del contexto (1 con zoom y pantalla cualesquiera, §11).
- d y e tienen que ser 0,00. d mira la esquina de cada página pintada píxel a píxel en lo que pinta el contexto (el mosaico
  o la ventana); e, la esquina del lienzo en la ventana.
- a, b y c dicen qué caía entre píxeles sin el encaje: a, las páginas (siempre, con zooms sin redondear); b, lo desplazado
  (0,00 querría decir que AppKit ya lo encajaba); c, el hueco que da la página web.
- N y M cuentan dibujos, no páginas distintas. Mucho M con E = Z y sin hacer zoom querría decir que falla la holgura
  (1,5 px) o la escala de las imágenes.
- e (el lienzo en la ventana) sale hasta 0,50 mientras se desplaza o se hace zoom y 0,00 en reposo (0.19.1, 14:40:33 y
  14:43:48): en reposo, que es cuando se mira, encaja.

**Nitidez: resultado de la 0.19.1** (capturas del usuario, 9/12/2026, 14:39–14:42; pantalla sin Retina). Medidas con
`scripts/visor/nitidez_capturas.py` (PDFium 8193 y sus PDF, en la nube). Escala: la que mejor casa (parecido 0,93–0,95).

| Captura | Escala | medios/tinta | grad/tinta | PDFium solo a esa escala | PDFium + pasada |
| --- | --- | --- | --- | --- | --- |
| PDFium, KOF p. 1 (14:42:03) | 1,664 | 0,814 | 149 | 0,687 / 198 | 0,841 / 146 (¼ px) |
| PDFium, De Grauwe p. 1 (14:40:19) | 2,364 | 0,435 | 174 | 0,346 / 197 | 0,459 / 172 (½ px en x) |
| Apple, KOF p. 1 (14:42:46) | 1,448 | 0,609 | 244 | 0,724 / 207 | — |
| Apple, De Grauwe p. 1 (14:40:46) | 2,540 | 0,267 | 179 | 0,326 / 189 | — |
| Apple, De Grauwe p. 1 (14:41:26) | 1,356 | 0,391 | 270 | 0,511 / 241 | — |

- Las de PDFium casan con PDFium solo más una pasada lineal a un cuarto o medio píxel (la de la 0.19.1, que estiraba todo);
  dibujar a ×1 y agrandar da 0,96 / 83 y no casa: AppKit sí pinta el lienzo a la escala de la pantalla.
- Apple frente a PDFium solo, a la misma escala: letras más negras (menos grises de borde) y algo más de contraste. Es la
  parte del motor, más o menos la mitad de lo que veía el usuario; la otra mitad era la pasada de la app.
- En la nube: `FPDF_RENDER_FORCEHALFTONE` no cambia nada; el texto LCD (`FPDF_LCD_TEXT`) apenas (0,699 frente a 0,724) y
  mete color en los bordes; oscurecer los grises de PDFium con γ = 1,6 (`g' = 255 · (g/255)^γ`) deja 0,586, 0,262 y 0,385,
  como Apple, pero oscurecería también los grises de figuras y fotos.
- El usuario vio además que el visor de Apple «hace bailar» las letras al cambiar el zoom o el tamaño, «como si se
  estuviesen reajustando al instante» [Probable: PDFKit vuelve a dibujar el texto en cada paso, ajustado a la cuadrícula
  de la pantalla; el visor propio estira la imagen anterior durante el gesto y la cambia al acabar].

**Nitidez: resultado de la 0.19.2** (capturas del usuario, 9/12/2026, 14:57–14:59; las mismas medidas):

| Captura | Escala | Captura: medios/tinta, grad/tinta | PDFium solo a esa escala |
| --- | --- | --- | --- |
| PDFium, KOF p. 1 (14:57:39) | 1,592 | 0,680 / 211 | 0,680 / 212 (parecido 1,000) |
| PDFium, KOF p. 1, resumen (14:58:07) | 2,300 | 0,555 / 224 | 0,555 / 224 (parecido 1,000) |
| PDFium, De Grauwe p. 1 (14:58:37) | 1,384 | 0,476 / 248 | 0,476 / 248 (parecido 1,000) |
| Apple, KOF p. 1 (14:59:18) | 2,464 | 0,488 / 172 | 0,555 / 167 |
| Apple, De Grauwe p. 1 (14:59:06) | 1,352 | 0,387 / 271 | 0,517 / 241 |

- El visor propio enseña ya lo que dibuja PDFium, píxel a píxel. Lo que queda frente a Apple es del motor, y pesa más
  cuanto más pequeña es la letra (De Grauwe a 1,35: 0,387 frente a 0,517; KOF a 2,46: 0,488 frente a 0,555).

**Invariante** (al construir F2; sustituye a la última frase de I9): solo `DocumentoPDFium` guarda punteros de PDFium
(el documento y las páginas abiertas de R5), solo se usan en la cola, y reciclar, vaciar o cerrar cierra las páginas antes
que el documento.

**Lo que no sale de estas reglas** (dicho al usuario, para no buscar el fallo donde no está): lo que tarda PDFium en dibujar
una página pesada (escaneados, 26–60 ms) y cómo dibuja las fuentes; el panel, las pestañas y la paleta (página web);
seleccionar y las marcas (F3, F4); la memoria de la página web, que macOS cuenta en otro proceso (WebContent).

Aclaraciones que se le dieron, y que el código tiene que cumplir:
- «Página leída» = página distinta que PDFium ha tenido que cargar desde que se abrió o recicló el documento, por
  cualquier motivo: dibujarla, su miniatura, sus letras o una búsqueda. Releer una ya contada no suma.
- Vaciar una pestaña (B4) no la cierra: vuelve en la misma página, el mismo punto y el mismo zoom, con sus marcas. Si el
  fichero cambió en el disco mientras tanto, se abre la versión nueva (es lo único que se le dijo que puede cambiar).
- Las miniaturas entran en el cupo de A2 y cuentan como páginas leídas. En la nube, con `libro-degrauwe`: 240 px de ancho,
  0,31 MB cada una sin comprimir, mediana 12 ms (máx. 55).
- La búsqueda en todo el documento no guarda páginas: recorre una vez y, si toca reciclar, sigue por donde iba. En la nube
  (Python, con la llamada por letra que hace `Motor.swift`): `libro-degrauwe` entero en 1,66 s con dos reciclados; solo el
  texto plano, 0,82 s, y todo el texto ocupa 0,62 MB en UTF-8. `kof-tablas`, 0,16 s; `tema-3A43`, 0,12 s.

## 10. PDFium: versión y actualización

- **En uso (0.16):** chromium/8193, 160.0.8193.0 (`VERSION` del paquete: MAJOR=160, BUILD=8193), de
  `github.com/bblanchon/pdfium-binaries` (publicada el 30/11/2026). Todo lo fijo está en `app/mac/pdfium.conf`:
  | Paquete | Bytes | sha256 del paquete | sha256 de la biblioteca |
  | --- | --- | --- | --- |
  | `pdfium-mac-arm64.tgz` | 3 642 213 | `c300f2e2…ab22ca0` | `libpdfium.dylib` `a0d98721…8303657c` |
  | `pdfium-linux-x64.tgz` | 3 959 400 | `36c4e066…186845d3` | `libpdfium.so` `1142a56b…f0c30120` |
  El MD5 del paquete del Mac coincide con el que da el servidor de GitHub (`7xwCHCw7wB2yfqMzcjaVsQ==`). Copia local de los dos
  paquetes en la nube: `/tmp/pdfium-8193/descargas/` (se pierde al acabar la sesión; volver a bajarlos pide el visto bueno).
- **iPad (desde la 0.58, §13):** los paquetes de la misma versión, en `app/ipad/pdfium.conf`, con su tamaño y su sha256 de la
  API de GitHub de la versión (campo «digest»; con el del Mac da justo el tamaño y la suma de arriba [Seguro]), leídos el
  23/12/2026 sin descargarlos:
  | Paquete | Bytes | sha256 del paquete | Para |
  | --- | --- | --- | --- |
  | `pdfium-ios-simulator-arm64.tgz` | 6 987 000 | `1ca4caef…184f6d7e` | el simulador en un Mac con chip de Apple (0.58–0.60) |
  | `pdfium-ios-device-arm64.tgz` | 6 780 270 | `463c9e5b…6359f91d8` | el iPad de verdad (desde la 0.61; se descarga con «s» en la tarea) |
  Por dentro, PDFium como `lib/pdfium.framework` (README de bblanchon) [Probable: sin abrirlo]. La suma de su biblioteca la
  apunta `instalar_ipad.sh` la primera vez (`biblioteca.sha256`, junto al paquete en `~/.tcee/pdfium/chromium-8193-ios-simulator-arm64/`)
  y Claude la fija en `PDFIUM_SHA256_BIBLIOTECA_SIMULADOR` en cuanto se sepa. Fuera de la nube: nunca se descargó aquí.
- **Qué trae:** `lib/`, `include/` (fpdfview.h, fpdf_text.h, fpdf_edit.h… y `cpp/`; bblanchon parchea `FPDF_EXPORT` en
  fpdfview.h y deja el original como `fpdfview.h.orig`), `LICENSE` (MIT, de bblanchon), `VERSION`, `args.gn` (sin V8 ni
  XFA, sin compilación por componentes) y `licenses/` (18 ficheros: PDFium y sus dependencias, en `TERCEROS.md`).
- **La biblioteca del Mac:** arm64, nombre de instalación `@rpath/libpdfium.dylib`, solo depende de marcos del sistema (AppKit,
  CoreGraphics, CoreFoundation, Foundation, libSystem), hecha para macOS 13.0 con el SDK 26.0 y firmada por el enlazador
  (`LC_CODE_SIGNATURE`). Exporta 433 funciones `FPDF*`, entre ellas todas las que usa `Motor.swift`.
- **Instalador** (`scripts/instalar_app.sh`, paso 2a):
  1. En un Mac sin chip de Apple, sin PDFium.
  2. Si `~/.tcee/pdfium/chromium-8193/lib/libpdfium.dylib` no tiene la suma de `pdfium.conf`: saca el paquete de esa carpeta
     y, si el paquete tampoco tiene su suma, lo descarga una vez con `curl` de la URL de `pdfium.conf` y lo comprueba.
  3. Quita los atributos extendidos de la carpeta (`xattr -cr`): con la marca de cuarentena, macOS podría no dejar cargarla.
  4. Copia las cabeceras a `$TMP/CPDFium` con un `module.modulemap` (módulo `CPDFium [system]`: fpdfview.h, fpdf_edit.h,
     fpdf_text.h y, desde la 0.18, fpdf_doc.h; `link "pdfium"`).
  5. App: `-I $TMP/CPDFium -L …/lib -lpdfium -Xlinker -rpath -Xlinker @executable_path/../Frameworks`. Pruebas: lo mismo con
     el rpath a `~/.tcee/pdfium/chromium-8193/lib`.
  6. Si la app no compila con PDFium (arreglo 3), o las pruebas no compilan o fallan con él, se fabrica todo sin él y se
     repiten; si así va, se instala sin PDFium con un aviso.
  7. Con PDFium: la biblioteca a `Contents/Frameworks` (firmada con `codesign -s -` antes que la app) y `LICENSE`, `VERSION`
     y `licenses/` a `Contents/Resources/PDFium`.
  8. Info.plist, clave `TCEEPDFium`: «160.0.8193.0 (chromium/8193)» o «no: motivo». La Mesa la pone en sus líneas `pdfium`.
- **Puerta 0, superada el 9/12/2026** (`MesaMac.probarPDFium`, tras la línea `medida abrir`). En el Mac: un PDF de una
  página sin texto (612 × 792 pt, ×2 en 17,6 ms) y `libro-degrauwe` (257 páginas en los dos; página 1 de 595,2 × 842,1 pt en
  los dos; 4019 letras en PDFium, las mismas que en la nube, y 3936 en PDFKit; ×2 en 20,4 ms, tinta 24 %). La imagen de esa
  página, bien dibujada. Formato de la línea: el motor abre el mismo fichero, dibuja la página 1 a
  ×2 y apunta `pdfium doc=N: PDFium <TCEEPDFium>; páginas P (PDFKit P'); página 1: W × H pt, giro G°, letras L (PDFKit …);
  dibujada a ×2.00 (A×B px) en T ms; tinta X %; imagen en ~/.tcee/pdfium/ultima-pagina-1.png`, o el fallo
  (`FalloMotor`). Sin PDFium: `pdfium doc=N: la app se fabricó sin PDFium (no: motivo)`.
- **Línea `pdfium` desde la 0.17:** el motor abre el documento (`abrir`), lee las letras de la página 1, la dibuja y lo
  cierra: `… página 1: W × H pt, giro G°, letras L, de ellas X generadas y Y guiones, leídas en T ms (PDFKit …); dibujada
  …`. Si falla la lectura del texto, `letras L (fallo)` con la cuenta del dibujo. Desde la 0.18, después de la tinta:
  `; índice N entradas (PDFKit M); enlaces en la página 1: K, se siguen S`.
- **Fuentes sin incrustar** (9/12/2026): para una Helvetica sin incrustar, PDFium usa en la nube su sustituta interna
  («Chrom Sans OTF», ascenso 0,945 y descenso 0,224 del tamaño; `FPDFFont_GetFamilyName`), porque la nube no tiene esa
  fuente. En el Mac la busca en las carpetas de fuentes del sistema y probablemente use la Helvetica de macOS [Probable]:
  las cajas (sobre todo las holgadas, que salen del ascenso y el descenso) no coincidirían. Los anchos sí (los de la
  Helvetica estándar), así que orígenes, espacios generados y cuentas deberían coincidir. Con fuente incrustada todo sale
  del PDF. En el corpus tienen letras sin fuente incrustada `factura-obramat`, `factura-leroy`, `tinta-T26`,
  `girado-w2594` y `preview-anotado` (`casos_corpus.py` lo cuenta). En la 0.17 el Mac coincidió con la nube en todo lo que
  se compara de esas letras (códigos, marcas, orígenes, ángulos, tamaños, espacios generados y qué letra toca cada punto),
  pero sus cajas no se comparaban: queda sin saber si el Mac usa otra fuente para ellas.
- **PDFKit cuenta otras letras:** en la página 1 de `libro-degrauwe`, PDFium da 4019 letras (78 generadas: 3941 sin ellas)
  y PDFKit 3936; en la de `kof-tablas`, 2129 (329 generadas: 1800) frente a 2104. PDFKit también añade separadores
  propios, y más que PDFium en las tablas: las cuentas no sirven para comparar motores.
- **Nube:** `scripts/visor/pdfium_nube.sh` comprueba el paquete de Linux, lo abre en una carpeta nueva, hace un entorno con
  pypdfium2 5.15.2, le cambia `pypdfium2_raw/libpdfium.so` por el del paquete y su `version.json` por la versión del paquete
  (origen «pdfium-binaries», para que `PDFIUM_INFO` diga 160.0.8193.0). Los enlaces de pypdfium2 (de la 8149) cargan con la
  8193 sin quejarse. pypdfium2 sin tocar trae 159.0.8149.0, que bblanchon no publicó (404).
- **Licencias:** PDFium, BSD-3-Clause; los guiones de bblanchon, MIT; las dependencias, en `TERCEROS.md`. La app lleva las
  licencias dentro (BSD-3 pide el aviso con el binario).
- **Actualizar:**
  1. Elegir la versión (la última de bblanchon) y pedir el visto bueno del usuario: nombre, origen y tamaño.
  2. Descargar los dos paquetes, sacar las cuatro sumas y ponerlas en `pdfium.conf` con la versión y la URL.
  3. `pdfium_nube.sh` con el paquete nuevo; `seleccion.py`, `casos_coordenadas.py` y `casos_pdfium.py` con ese Python.
  4. Revisar en `args.gn`, `licenses/` y el nombre de instalación que nada cambió; si cambió, el instalador y `TERCEROS.md`.
  5. Instalar en el Mac: pruebas en verde y la línea `pdfium` en el registro.
  6. Anotarlo aquí (§10 y §12) y en `TERCEROS.md`.

## 10b. MuPDF en C: versión, cómo copia a PyMuPDF y actualización (desde la 0.57)

- **En uso (0.57):** MuPDF 1.26.10, la de PyMuPDF 1.26.5, la versión que tiene el Mac en `~/.tcee/mesa` (`app/mac/mupdf.conf`):
  | Biblioteca | Bytes | sha256 |
  | --- | --- | --- |
  | `pymupdf/libmupdf.dylib` (rueda de macOS arm64) | 31 865 120 | `f53d1420…6878aa0` |
  | `pymupdf/libmupdf.so.26.10` (rueda de Linux x86_64, la nube) | 34 255 000 | `c2761391…b3efc88` |
  Con las cabeceras de la propia rueda (`pymupdf/mupdf-devel/include`, `FZ_VERSION "1.26.10"`). No se descarga nada aparte:
  la rueda la instala `instalar_mesa.sh` (PyPI) desde la 0.9. En el Mac, la copia en `~/.tcee/mupdf/1.26.10/` (`lib`,
  `include`), la herramienta en `~/.tcee/mupdf/tcee-guardar` (enlazada a esa copia por su ruta entera: el instalador le cambia
  el nombre de la biblioteca con `install_name_tool` y la vuelve a firmar) y su aprobación en `~/.tcee/mupdf/aprobado`.
- **Cómo copia a PyMuPDF** (lo que hay que saber para no romper la igualdad; el código de cada método de PyMuPDF se lee con
  `inspect.getsource` en el entorno de `mupdf_nube.sh`):
  - Poner una clave (`/C`, `/NM`) es `Document.xref_set_key`: se pone el texto «fitz: replace me!», se imprime el objeto, se
    cambia ese texto por el valor y se lee otra vez (`pdf_parse_stm_obj` y `pdf_update_object`). Los reales enteros salen
    como enteros; los números del color, con el %g de MuPDF (`fz_snprintf`: «.9490196»). El /NM, con `get_pdf_str` (octales
    para las letras de hasta 255; si hay alguna mayor, UTF-16 en hexadecimal).
  - Antes, cada marca nueva lleva un /NM «fitz-A<n>» (`JM_add_annot_id`) y `resynth_required = 0`.
  - Resaltados, subrayados y tachados: la página, sin girar mientras se crean (/Rotate 0 en la propia página, y luego el de
    antes, también en ella, aunque fuera heredado). Notas y cuadros: igual, con `set_rotation`.
  - `Annot.update()` sin argumentos: fuera /IC (y de vuelta en una nota que lo traía), `pdf_dirty_annot` y `pdf_update_annot`;
    con /CA por debajo de 1 o un /BM (el de la apariencia de MuPDF para los resaltados, Multiply), un /ExtGState /H con CA,
    ca y BM, /BM también en la propia anotación, y la apariencia envuelta en «q / /H gs / … / Q», comprimida con zlib al
    máximo si así ocupa menos (`JM_update_stream`).
  - Cuadro de texto: el /DA con el tamaño como lo escribe Python (`str(12)` = «12» al crearlo; tras `update()`, que lo vuelve a
    leer como float, «12.0»); su alto, con `get_text_length` y su rareza: tras una letra de varios bytes en UTF-8 se salta
    tantos caracteres como bytes tenía (en Python, `pos` cuenta caracteres y `fz_chartorune` devuelve bytes).
  - Las páginas se cargan y se sueltan donde Python deja de usarlas; los fallos que PyMuPDF calla (`set_rect`, `_setAP`, el
    índice y los datos del documento al abrirlo) se callan.
  - Al guardar: `resynth_required = 0`, `JM_embedded_clean` (con ficheros adjuntos, /PageMode /UseAttachments) y, si no hay
    /ID, uno de 16 bytes al azar (pasados por Python a UTF-8 y cortados a 16, como en PyMuPDF). Al final del fichero
    (`do_incremental`, el cifrado como esté); si MuPDF no lo deja (PDF reparado), entero (`garbage=1`, comprimido, sin
    cifrar) en un temporal de `TMPDIR` comprobado con sus páginas, que sustituye al de antes.
- **Lo que va a Python** («usar-python», sin escribir nada): las marcas de clase «otra» que están en el PDF; una «nota» que
  ya está y no es una nota, o lleva /Rotate; una anotación con rayas en el borde, de otra clase o sin apariencia; un cuadro con
  relleno o con un /DA raro; los datos del encargo que Python leería de otra forma (un texto o un booleano donde va un
  número, un texto con \u0000 o un sustituto suelto, un id para quitar que no es un texto, `quitar` o `poner` que no son
  listas); un id de respaldo con cifras de otras escrituras o que `float()` no lee; y cualquier fallo de MuPDF antes de
  guardar. Lo que falla al guardar se contesta tal cual («guardar»), como el script.
- **Actualizar** (si cambia PyMuPDF en el Mac): el instalador dice «no» (otra versión) y la Mesa sigue con Python. Para la nueva:
  `mupdf.conf` (versión, bytes y sumas), volver a leer en PyMuPDF cada método que usa `mesa_guardar.py`, cambiar lo que haga
  falta en `guardar.c` y repetir en la nube `guardar_dos_caminos.py` (y con `--corpus`) hasta que salga igual.
- **iPad (desde la 0.60; §13):** MuPDF 1.26.10 desde sus fuentes (`app/ipad/mupdf.conf`: `mupdf-1.26.10-source.tar.gz` de
  mupdf.com, 64 530 548 bytes, sha256 `1653f35b…a51437`, de la ficha de FreeBSD, graphics/mupdf, commit 30be6f7c de
  freebsd-ports, 28/9/2025; el visto bueno del usuario a la descarga, el 23/12/2026), fabricado por
  `scripts/instalar_mupdf_ios.sh` en `~/.tcee/mupdf-ios/1.26.10/`: `fuente/` (con `build/mac-arm64` y `build/sim-arm64`, solo
  con sus dos bibliotecas: los objetos sueltos se borran), `fabricado.txt` (con qué se fabricó: versión, opciones, objetivos,
  SDK y compilador; si cambia, otra vez), `aprobado` (las sumas de lo fabricado, de las bibliotecas del simulador y de
  `guardar.c`; si cambia algo, se prueba otra vez) y, para la app, `simulador/` (`guardar.o`, `libmupdf.a`, `libmupdf-third.a`
  y `COPYING`). Con `make generate` y `make libs`, las opciones de `mupdf.conf` (`build=release` y sin X11, GLUT, libcrypto,
  objcopy, tesseract ni códigos de barras) y, en la orden, `CC`, `CXX`, `AR`, `RANLIB`, `XCFLAGS` y `XLDFLAGS` (§11): para el
  simulador, `-target arm64-apple-ios17.0-simulator -isysroot <SDK>`; para el Mac, `-arch arm64 -mmacosx-version-min=13.0`.
  Antes de aprobar, `tcee-guardar` hecha con las del Mac (y `-lc++`: harfbuzz es C++) tiene que pasar
  `guardar_dos_caminos.py --sin-dibujo` y `prueba_mesa_guardar.py` con el Python de la Mesa; si no, «no». La app enlaza
  `guardar.o` (el mismo `guardar.c`, compilado para el simulador), las dos bibliotecas y `-lc++`, con el módulo
  `CMuPDFGuardar` (`-I app/mac/MuPDF`), y lleva su licencia (`MuPDF/COPYING`). Sin Python: «usar-python» es un fallo
  (`RespuestaGuardar.paraElUsuario`). Actualizar: versión, nombre, tamaño y suma en `mupdf.conf` (la misma que la del Mac: si no
  coinciden, el guion avisa), con el visto bueno del usuario a la descarga.
- **Lo escrito a mano (desde la 0.61):** el séptimo tipo, «trazo», una anotación Ink, igual en `guardar.c` y en
  `mesa_guardar.py` (`Pdf.trazo`): cada punto, `Point(x, y) * page.transformation_matrix` (la matriz de los recuadros de las
  otras marcas); `Page.add_ink_annot` (la página sin girar mientras: la /InkList con cada punto por la inversa de
  `pdf_page_transform`, `pdf_update_annot` y el /NM «fitz-A<n>»), y con la página otra vez con su giro,
  `set_border(width=grosor)`, `set_colors(stroke=tinta)` y `set_opacity(opacidad)`. El encargo lleva además «trazos»
  (`[[[x, y], …], …]`, en el espacio de «lineas», de 1 a 10 000 puntos en total y cada trazo con uno por lo menos), «grosor»
  (más de 0 y hasta 200 puntos; si falta, 2,5) y «opacidad» (más de 0 y hasta 1; si falta, 1); de «lineas» solo cuenta la
  página de la primera. Se revisan antes de nada, con la misma regla en los dos (`revisar_trazos`) y números de verdad (ni
  textos ni booleanos, `numero_trazo`): si algo está mal, `{"ok": false, "codigo": "trazo"}` con un mensaje sin el comentario,
  sin tocar el PDF y nunca «usar-python» (el iPad no tiene Python). Uno que ya está (rehacer tras guardar) se quita y se hace
  otra vez, como un resaltado; uno de otro programa, igual. Pruebas: `prueba_trazos.py` (con `--c` y `--pdfium`) y los casos
  de trazos de `guardar_dos_caminos.py`. Hallazgo [Seguro: lo comprueba `prueba_trazos.py`]: en una página girada cuya caja
  no empieza en (0, 0), todas las marcas (no solo los trazos) quedan corridas por el origen de la caja, por los dos caminos,
  porque PyMuPDF lo hace así; la prueba comprueba que el trazo y un resaltado del mismo sitio van juntos. No se ha cambiado:
  lo decide el usuario.

## 11. Entorno y trampas

- **Nube:** no hay swiftc ni macOS.
  - La sintaxis se comprueba con `sintaxis_swift.py`, que necesita `pip install tree-sitter tree-sitter-swift`.
  - `download.swift.org` no está en la lista de sitios permitidos. Ubuntu 26.04 trae `swiftlang` 6.1.3 (535 MB, necesita
    glibc 2.42), pero montarlo en una carpeta aparte con debootstrap lo paró la comprobación automática (9/12/2026): no
    repetirlo sin preguntar al usuario.
  - Los tipos solo se comprueban al instalar en el Mac, así que el Swift se escribe conservador:
    - Expresiones cortas: el comprobador de tipos se atasca con cadenas de `&&` y aritmética; sacar a `let` o a funciones.
    - Una sola firma por constructor en los datos generados (`rc`, `pt`, `tm` en `CasosCoordenadas.swift`), en vez de las
      tres de `CGRect`, `CGPoint` y `CGSize`.
    - Que no haya nombres repetidos en el módulo: `sintaxis_swift.py --modulos` (desde el 20/12/2026). Un grep no basta,
      porque hay sobrecargas que sí valen (los cuatro `cerca` de las pruebas: CGFloat, CGPoint, CGRect y CGSize); choca la
      misma firma en dos ficheros, aunque una sea private (paró la primera instalación de la 0.48).
    - «\r\n» es una sola letra (Character) en Swift, que no es ni «\n» ni «\r»: para cortar renglones,
      `split(whereSeparator: { $0.isNewline })`, nunca comparar cada letra con "\n" o "\r" (paró la primera instalación de la
      0.57; §1, 0.57.1). Lo mismo `split(separator: "\n")` con texto que pueda venir de otro programa.
- **Compilador del Mac** (23/12/2026): con Xcode 27.3 instalado, el instalador fabrica con su swiftc (Swift 6.4.4, SDK de
  macOS 27.3); hasta la 0.56, con el de las CommandLineTools (Swift 6.3.3). Swift 6.4 avisa (#ImplicitStrongCapture) cuando
  un cierre de dentro captura `[weak self]` y el de fuera, sin decirlo, a `self` fuerte: cuatro en `MesaLectura.swift`
  (3585, 3609, 3641 y 4538), en cada fabricación (la app y las pruebas). Son avisos, no errores: la app se fabrica y las
  pruebas pasan. Desde la 0.57.4, quitados: `[weak self]` también en el cierre de fuera (y en el de en medio de `recargar`),
  como propone Swift.
- **Simulador de iOS (0.58; probado en el Mac desde el 23/12/2026, con Xcode 27.3 e iPadOS 27.3, solo lo que lo dice; lo
  demás, [Suposición salvo lo citado]):**
  - Xcode 27 no trae la app Simulator: la sustituye Device Hub (`com.apple.dt.Devices`), en Xcode › Open Developer Tool
    (visto en el Mac el 23/12/2026: `open -a Simulator` dice «Unable to find application named 'Simulator'» y el menú ya no la
    tiene; el identificador, de `list_apps` del puente). Las herramientas que abrían Simulator por su nombre dejaron de
    hacerlo (Expo, octubre de 2026). Un simulador concreto se pone a la vista con `open devices://device/open?id=<UDID>`, el
    enlace que usa Expo [Probable: aún no visto en este Mac]. Desde la 0.58.1, el guion lo hace así (§13).
  - El SDK del simulador solo viene con Xcode: si `xcode-select` apunta a las herramientas de la línea de órdenes,
    `instalar_ipad.sh` usa el Xcode de Aplicaciones con `DEVELOPER_DIR`, solo para la tarea (sin `sudo xcode-select -s`).
  - Con el SDK de iOS 27, una app sin escenas no se abre (TN3187). En iPadOS 26 los botones de la ventana tapan la esquina de
    arriba a la izquierda: la barra se aparta con `layoutGuide(for: .safeArea(cornerAdaptation: .horizontal))`.
  - Lo que falla antes de que arranque la app (una biblioteca que no se carga) solo se ve en lo que dice al abrirse
    (`simctl launch --stdout --stderr`, a `~/.tcee/ipad-salida.log`) y en el informe de `~/Library/Logs/DiagnosticReports`
    (`TCEE-….ips`, con la ruta del simulador dentro); el guion enseña los dos. La app del Mac también se llama TCEE: sus
    informes se distinguen porque no llevan la carpeta del simulador.
  - En el simulador, el ratón hace de un dedo y el doble clic, del doble toque. En la app Simulator (Xcode 26 o anterior), ⌥
    y arrastrar hace de dos dedos (el pellizco); en Device Hub ya no: el pellizco y el giro, con el trackpad, y sin toques ni
    arrastres de dos dedos (foro de Apple, «Device Hub multi-touch gestures»). El pellizco del trackpad, visto en el Mac el
    23/12/2026 (en `ipad.log`, zoom de 1,65 a 1,83, 1,87 y 5,33). El trackpad desplaza con dos dedos [Probable].
  - `SIMCTL_CHILD_<variable>` pasa una variable a la app al abrirla con `simctl launch`: así lleva `MallocSpaceEfficient=1`,
    como la del Mac por `LSEnvironment` (que iOS no lee).
  - Los atajos que ya tiene el menú del sistema de iPadOS (Copiar ⌘C, Buscar ⌘F, ⌘G, ⇧⌘G…) no se piden con un `UIKeyCommand`:
    se hacen las órdenes de edición en el que contesta (`copy`, `find`, `findNext`, `findPrevious` de
    `UIResponderStandardEditActions`, con `override` y `canPerformAction`), y el menú del sistema las llama (0.59). Un
    `UIKeyCommand` con el mismo atajo que una orden del menú choca («Ensure all keyboard shortcuts are unique», foro de Apple
    793039, con ⌘O y `LSSupportsOpeningDocumentsInPlace`) [Probable: sin probar aquí].
- **MuPDF desde sus fuentes, en el Mac (0.60) [Suposición salvo lo citado: sin Mac en la nube; leído en su Makefile y
  Makerules de la 1.26.10]:**
  - El `make` de macOS es GNU Make 3.81: el Makefile de MuPDF solo usa `$(file …)` con la 4.0 o más (`USE_ARGUMENT_FILE`).
  - Makerules, en Darwin, pone `CC = xcrun cc`, `AR = xcrun ar`, `RANLIB = xcrun ranlib` y `HAVE_GLUT := yes`, y busca
    libcrypto con pkg-config: las variables de la orden mandan sobre las del Makefile, así que se pasan todas (con
    `HAVE_LIBCRYPTO=no`, tampoco la de Homebrew).
  - `make generate` antes de fabricar para otro sistema: lo que se genera (letras en C, perfiles ICC, cmaps, util.js, el gperf de
    CSS) se hace con herramientas de este Mac (bash, xxd, python3, sed, gperf).
  - Harfbuzz es C++: la herramienta de prueba y la app, con `-lc++`.
- **El iPad de verdad (0.61)** [Suposición salvo lo citado: sin Mac ni iPad en la nube]:
  - Cuenta gratuita: perfil de 7 días, 3 apps tuyas a la vez, 10 identificadores cada 7 días, sin iCloud ni notificaciones.
    El identificador tiene que ser solo de tu equipo: por eso va `.<equipo>` detrás.
  - Instalar funciona con el iPad bloqueado; abrir, no (flaviocopes.com).
  - La primera vez, abrir falla con «…its profile has not been explicitly trusted by the user». Hay que confiar en la cuenta
    en Ajustes › General › VPN y gestión de dispositivos, con internet. Un perfil caducado da el mismo texto [Probable].
  - El Modo de desarrollador (Ajustes › Privacidad y seguridad) solo aparece después de conectar el iPad a Xcode, y pide
    reiniciar.
  - `-allowProvisioningUpdates` necesita la cuenta en Xcode › Settings › Apple Accounts. `-allowProvisioningDeviceRegistration`
    apunta el iPad del destino (foro 764554).
  - `-destination` va con `-scheme`, no con `-target`: el proyecto de la firma lleva su esquema en `xcshareddata` [Probable].
  - `devicectl --device` admite el identificador de CoreDevice, el ECID, el UDID o el nombre. `xcodebuild -destination id=`
    quiere el UDID (`hardwareProperties.udid`).
  - En `list devices`, `tunnelState` «disconnected» parece querer decir «al alcance, aún sin túnel»; «unavailable», fuera de
    alcance [Probable].
  - Los datos de la app van con `--domain-type appDataContainer --domain-identifier <id> --user mobile` (foros 749649, 779614 y
    775662). La única forma de saber si la app cambió un PDF es traerlo al Mac.
  - Firmar por la huella SHA-1, no por el nombre: con dos certificados «Apple Development» del mismo nombre,
    `--sign "Apple Development: …"` falla por ambiguo.
  - Los derechos del perfil llevan `keychain-access-groups` con `<equipo>.*`. Se firma con ellos tal cual, como fastlane
    [Probable].
  - Si el Mac pregunta por el llavero al firmar, es una ventana del sistema: «Permitir siempre».
  - Instalar cierra la app abierta, y lo que tenga sin guardar se pierde. El guion lo avisa al empezar.
  - Con `exec > >(tee …)` la entrada sigue siendo la terminal: `read` funciona en la tarea de VS Code y `[ -t 0 ]` dice si hay
    terminal. Por eso las órdenes que podrían leer de ella van con `< /dev/null`, para que no se coman la respuesta.
  - Un marco dentro de una app de iOS tiene que traer su Info.plist completo [Suposición]. El guion completa la copia, nunca
    el de `~/.tcee/pdfium`.
- **iCloud Drive sin contenedor propio (0.61.1)** [Probable: sin iPad en la nube]:
  - Una carpeta elegida en el selector de Archivos se puede volver a abrir con su marcador (`bookmarkData`, sin
    `.withSecurityScope`, que es del Mac); cada vez, `startAccessingSecurityScopedResource` y su `stop`, siempre a pares. Un
    marcador viejo (`bookmarkDataIsStale`) se hace otra vez con la carpeta abierta.
  - Lo de dentro, coordinado (`NSFileCoordinator`): listar con `.immediatelyAvailableMetadataOnly` (no descarga nada); leer un
    PDF que no está en el iPad lo descarga (puede tardar: en su cola, nunca en el hilo principal). Antes de iPadOS 17, iCloud
    Drive dejaba los no descargados como «.<nombre>.pdf.icloud», ocultos; desde entonces, con su nombre y
    `ubiquitousItemDownloadingStatus` = `.notDownloaded`: se miran las dos cosas.
  - Escribir la copia: al lado, en la misma carpeta, y `replaceItemAt` (si falla a medias, lo de antes sigue entero).
- **PencilKit (0.61)** [Probable salvo lo citado: sin iPad en la nube]:
  - El simulador no tiene Pencil (foro de Apple 682802): allí `drawingPolicy = .anyInput` y el ratón escribe; el Pencil Pro
    (apretar, la sombra) solo se prueba en el iPad.
  - `PKCanvasView` es una vista de desplazamiento: con `isScrollEnabled = false` no se mueve, y los dedos llegan a los gestos
    de la vista de desplazamiento de fuera (es su antepasada). Con `.pencilOnly`, solo el Pencil dibuja; para que la lectura no
    se desplace con el Pencil, sus gestos llevan `allowedTouchTypes` sin `.pencil` (el ejemplo de Apple «Leveraging touch input
    for drawing apps»).
  - PencilKit apunta lo que dibuja en el `undoManager` de la cadena de respuesta (el de la pestaña, por PantallaPrincipal):
    `CapaLapiz` contesta nil para que no se mezcle con los pasos de la Mesa.
  - Dentro del lienzo con zoom, lo que se escribe puede verse algo borroso mientras se escribe con mucho zoom (PencilKit lo
    pinta a la escala de su vista); al levantar la punta lo pinta `CapaTrazosTactil`, nítido.
  - `.monoline` y los otros tintes nuevos son de iPadOS 17 (`PKContentVersion2`); `UIPencilInteraction(delegate:)`, apretar,
    `hoverPose` y `prefersHoverToolPreview`, de iPadOS 17.5. `UIHoverGestureRecognizer.zOffset` es 0 con lo que no da altura
    (el ratón, el trackpad): así la sombra solo sale con el Pencil (documentación de Apple de `zOffset`).
- **Nube, guiones con heredoc:** un `<<'EOF'` cuyo texto lleva una línea «EOF» (otro heredoc dentro) acaba ahí y lo que sigue lo
  ejecuta bash, línea a línea. Para un guion de Python con heredocs dentro, otra palabra de cierre, o mejor un fichero aparte
  (23/12/2026: pasó con `app/pruebas/ipad.sh`; sin daños, comprobado).
- **VM del puente (`device_bash`):**
  - Es Linux: no compila Swift ni tiene PDFKit. Tiene python3 con pypdf 7.1.1 y no tiene pypdfium2.
  - Cada llamada dura como mucho 180 s; leer los 2339 PDF locales con pypdf costó 141 s.
  - Leer un fichero de iCloud no descargado da `Resource deadlock avoided` (EDEADLK) y no lo baja. Se delatan con `du` = 0
    o porque `find -printf %b` da menos bloques que tamaño. Por eso `bce-triple-t` salió de otra copia local.
  - En las carpetas conectadas no se puede borrar:
    - git deja `*.lock`; tras cada orden de git, moverlos a `.git/stale-claude-<ts>-<nombre>-<n>`, nunca bajo `.git/refs`;
    - un fichero vacío a medio copiar se sobrescribe, no se borra.
- **Despliegue al Mac (nunca push):**
  1. Commit en la nube y `git bundle create <f> <viejo>..main`.
  2. `device_commit_files` del bundle, el parche y las sumas a `~/.tcee/traslado/`.
  3. En `~/mnt/TCEE/main`:
     - `sha256sum -c` del traslado;
     - comprobar que HEAD es `<viejo>`;
     - `git fetch -q <bundle> main` y comprobar `FETCH_HEAD`;
     - `git update-ref refs/heads/main <nuevo> <viejo>`;
     - `git reset -q` (mixto: el árbol de trabajo no se toca).
  4. `device_commit_files` de los ficheros del commit, con `expectedMtimeMs` si ya existían (sacado de
     `device_stage_files`). Escribe sin el bit de ejecución: a un fichero que en git es 100755 (`scripts/instalar_app.sh`)
     hay que darle `chmod 755` en el Mac, o git lo ve cambiado (pasó en la 0.14).
  5. Si `CONTEXTO.md` tiene cambios sin guardar de otra sesión, un parche por anclas, idempotente, en vez de copiarlo.
  6. `git status` solo debe mostrar los cambios de la otra sesión.
- **PDFium en Swift y en el instalador** (0.16; escrito sin compilador y comprobado en el Mac: compiló a la primera):
  - Varias funciones se declaran en C sin prototipo, con `()` (`FPDF_GetLastError()`, `FPDF_InitLibrary()`). Swift las
    importa como funciones sin argumentos: `FPDF_GetLastError()` compiló con Swift 6.3.3 (0.16). El motor inicia con
    `FPDF_InitLibraryWithConfig` (versión 2 de la configuración, el resto a cero).
  - Las macros enteras (`FPDFBitmap_BGRA`, `FPDF_ANNOT`) llegan como `Int32`; `FPDF_DWORD` es `unsigned long` (`UInt`); los
    tipos de documento, página, mapa y página de texto, como `OpaquePointer`.
  - La biblioteca pide macOS 13: con `-target …-macos12.0` el enlazador avisa. Desde la 0.16, app, pruebas e Info.plist
    piden 13.
  - El bash del Mac es el 3.2: matrices vacías con `"${a[@]}"` valen (sin `set -u`); `local a=()` también.
  - `cp …/include/*.h` no copia `fpdfview.h.orig`. El mapa de módulo va en una carpeta temporal, nunca en `~/.tcee/pdfium`.
  - 0.17, también escrito sin compilador, compiló a la primera (Swift 6.3.3): ayudantes genéricos con cierres de tipo
    explícito (`conPagina<T>`, `conTexto<T>`), un parámetro de cierre sin escapar usado dentro de otro, `cola.sync` con un
    cierre genérico (`esperando<T>`), `deinit` que captura el puntero y el motor en un `cola.async`, `FS_SIZEF()`,
    `&Double` para `FPDFText_GetCharBox` y `_` como nombre de parámetro con tipo en un cierre.
- **PDFium:**
  - En `FPDFText_GetUnicode`, la letra 0x02 es el guion de una palabra partida; `FPDFText_GetText` la da como U+FFFE y
    junta los renglones.
  - `get_index` da None o −1 si no hay letra dentro de la tolerancia.
  - Letras generadas (0.17, PDF de `casos_motor.py`): caja vacía en el origen, que es el final del avance de la letra
    anterior, y tamaño 1. Los espacios reales tienen una caja plana (alto 0,012 a 12 pt) y la holgada entera. El guion de
    fin de renglón (0x02) no es generado y no lleva salto detrás: la palabra sigue en el renglón siguiente.
  - `FPDFText_GetCharIndexAtPos` puede dar una letra generada: a 1,5 pt a la derecha de «Celda A», con tolerancia 5 da la
    «A» y con 20, el espacio generado que viene detrás (su caja vacía está más cerca del punto que el centro de la «A»).
  - En una fuente sin `/ToUnicode`, `FPDFText_HasUnicodeMapError` vale 1 en cada letra aunque `FPDFText_GetUnicode` dé
    la buena (sacada de los nombres de los glifos). Con `/ToUnicode`, solo en las que faltan en él.
  - `FPDF_GetPageSizeByIndexF` (sin cargar la página) da lo mismo que `FPDF_GetPageWidthF`/`HeightF` con la página
    cargada: caja efectiva girada. `casos_motor.py` lo comprueba en cada página.
  - pypdfium2: `doc[k].raw` sin guardar `doc[k]` en una variable da un fallo de segmentación (pypdfium2 cierra la página en
    cuanto el objeto de Python desaparece).
  - `FPDFText_FindStart` (0.18, probado en la nube): sin `FPDF_MATCHCASE` no distingue mayúsculas, pero sí tildes
    («linea» no encuentra «línea») y no une la palabra partida («selección» no sale en «selec-» + «ción»; «selec», sí).
    Cruza los espacios generados («Celda A Celda» sí sale). Por eso la búsqueda es nuestra (§7).
  - `FPDFLink_Enumerate` da también los /Link sin acción ni destino; `FPDFBookmark_GetNextSibling` sigue los /Next aunque
    formen un ciclo (la cabecera lo avisa): quien recorre el índice tiene que llevar la cuenta. Un /Dest con nombre (en el
    /Dests del catálogo) lo resuelven `FPDFLink_GetDest` y `FPDFBookmark_GetDest`. `FPDFDest_GetLocationInPage` solo
    entiende /XYZ (con /Fit, sin punto).
  - En pypdfium2, `pdfium_c.FPDF_LINK()` es un puntero nulo que `FPDFLink_Enumerate` rellena con `ctypes.byref`.
  - Memoria (9/12/2026, 8193): lo que lee de cada página (sobre todo fuentes [Probable]) se queda en el documento hasta
    `FPDF_CloseDocument`; `FPDF_ClosePage` y `FPDFText_ClosePage` no lo sueltan. 249 MB tras leer `libro-degrauwe`
    entero; reabrir, 0–2 ms (§9, «Memoria»). Para medirlo en la nube, el montón en uso (`mallinfo2`): glibc no devuelve
    lo soltado al sistema sin `malloc_trim`, y el RSS engaña.
  - El orden de lectura es el del contenido: en `bde-smi` el pie «BANCO DE ESPAÑA 8…» sale el primero, y en dos columnas
    las notas al pie salen después de ambas.
- **AppKit (macOS 26.5.2), NSScrollView con aumento** (0.19.1):
  - En el `draw` del lienzo, `NSGraphicsContext.current.cgContext.ctm` no lleva ni el aumento ni los píxeles por punto de
    la pantalla: dio 1,000 con zoom × pantalla entre 1,369 y 2,761 (`mesa.log`, 14:39–14:43). Los lleva la base del
    contexto. La escala de verdad es la de `userSpaceToDeviceSpaceTransform`, y `convertToDeviceSpace` /
    `convertToUserSpace` la usan. Confirmado en la 0.19.2 (14:57): «al pintar, 1.593 píxeles por punto (zoom × pantalla:
    1.593; lo que enseña ctm: 1.000)», y las capturas de PDFium salen idénticas a PDFium solo.
  - Lo desplazado (`bounds.origin` del `NSClipView`) llega a `constrainBoundsRect` con medios píxeles (0,46–0,50); en reposo
    queda encajado (`ClipCentrado`), y durante el desplazamiento o el zoom el lienzo se ve hasta medio píxel fuera de sitio.
- **PDFKit 26 (macOS 26.5.2):**
  - `enableDataDetectors = false` se lee como `false`, pero los clics siguen trayendo enlaces `tel:` que no están en el
    fichero (`~/.tcee/mesa.log`, 0.13). En la 0.14 lo hizo también el número de la factura de Obramat
    («036-0012-614586», en el título); el filtro de enlaces lo paró. Esos enlaces no aparecen en `page.annotations`: la
    revisión de cada página da «enlaces añadidos=0».
  - Al seleccionar dentro de una celda de tabla aparece un marco azul redondeado alrededor de la celda que la Mesa no
    dibuja [Probable: lo pone macOS] (vídeo del 8/12/2026, 22:50). En la tabla 1 del KOF rodeó un bloque de filas.
  - Analiza con Vision las páginas sin texto: una línea por página en `fallos.log`, «addTextFromVisionDocument:
    numWordQuads = N, elapsedTime = T secs» (53 en la sesión de la 0.15, al pasar por las pp. 215–257 de
    `libro-degrauwe`). Ese texto llega tarde y no siempre a `characterIndex(at:)` y `selection(for:)`: `hayTexto` lo
    encontró en 7 de 33 pulsaciones del Resaltador, todas entre las 23:15:54 y las 23:16:21, justo después de que Vision
    analizara esas páginas, y en ninguna tras reabrir la app; las otras 26 dieron recuadro (11) o nada (15). Con Seleccionar,
    22 pulsaciones y ninguna línea «seleccionado». En iPadOS 26, con fugas de memoria.
  - Tras cerrar documentos, `fallos.log` dice «Drawing a PDFPage when its PDFDocument is nil is unsupported.»: PDFKit aún
    dibuja mosaicos de un documento ya soltado [Probable]. No se vio ningún efecto.
  - La memoria no vuelve al cerrar: 1128 MB sin nada abierto al final de la sesión de la 0.15 (empezó en 29 MB). Si es
    PDFKit, Vision o la Mesa no se puede separar desde el registro; con el visor propio se sabrá.
- **Corpus:**
  - `factura-obramat` es «Factura pedido 3036247691.pdf» y `factura-leroy`, «factura_067-0011-183588.pdf»: las dos son del
    mismo sistema de facturas («ddgb»).
  - `ceco-31-ocr-anotado` es un escaneado de Acrobat Paper Capture con resaltados y tinta de Acrobat.
  - `girado-w2594` alterna 90° y 270°.
  - `libro-degrauwe` es un escaneado de CamScanner unido en Acrobat (autor «CamScanner», título «DE GRAWE - PRIMERA
    PARTE»): cada página es una imagen; las 1–214 llevan además texto reconocido y las 215–257, nada.
  - `kof-tablas` (artículo de Springer, 32 pp.): la tabla 2 está en una página con /Rotate 90 (p. 6); la tabla 7 (pp. 28–29)
    tiene el texto girado por su matriz, sin /Rotate.

## 12. Registro

| Fecha | Versión | Cambio | Comprobado |
| --- | --- | --- | --- |
| 24/12/2026 | 0.61.1 | Los PDF de iCloud en el iPad, con copias de prueba (§1, §2, §11, §13): la carpeta, del selector de Archivos (su marcador), sus PDF en la lista, traídos coordinados a la caché de la app, y lo guardado a «(copia iPad)» junto al original, que no se toca; la pestaña pasa a ser la copia (`ICloudTactil.swift`, `abrirICloud` y `llevarAICloud`). El núcleo y el Mac no cambian (solo `VERSION`): T no cambia | Nube: `sintaxis_swift.py --ipad`, `--nucleo` y `--modulos`, 0 problemas; `ipad_dispositivo.sh` 61/61; `ipad.sh` 36/36. Sin compilar ni probar en un iPad |
| 24/12/2026 | 0.61 | El iPad de verdad y el lápiz (§1, §2, §10b, §11, §13): la tarea *Instalar la app en el iPad* (`instalar_ipad_dispositivo.sh`, la firma con la cuenta gratuita por `app/ipad/firma`, PDFium del iPad solo con «s», MuPDF del iPad); la herramienta Lápiz (`LapizTactil.swift`: PencilKit recoge cada trazo, la marca «trazo» con la versión de sus trazos, pintada por la Mesa encima de la página), apretar el Pencil Pro, su doble toque y la sombra de la punta; «trazo» en `guardar.c` y `mesa_guardar.py`; en el núcleo, `homogeneizar` esconde un Ink cambiado en el diario. T no cambia para el Mac | Nube: `sintaxis_swift.py --ipad`, `--nucleo` y `--modulos`, 0 problemas; `ipad.sh` 36/36; `ipad_dispositivo.sh` 61/61; `mupdf_ios.sh` 32/32; `prueba_trazos.py` 103/103 (C) y 102/102 (Python); `guardar_dos_caminos.py --pdfium` 49/49 y `--sin-dibujo` 33/33; `prueba_mesa_guardar.py` «Todo bien». Sin compilar ni probar en un iPad |
| 24/12/2026 | 0.60.2 | El Mac guarda en el mismo PDF (I15, §1, §2, §6): por una copia de trabajo que lo sustituye de una vez si sale bien y parece entera (`GuardarMarcas.copiaDeTrabajo`, `pareceUnPDF` y `sustituir`, en el núcleo; `MesaLectura.guardar`), sin `destinoGuardado`; en la página, «Guardado en el PDF» sin cambiar la pestaña; las copias de prueba que quedaban, a la Papelera al instalar (`scripts/papelera_copias_mesa.sh`, paso 6). Pruebas del visor al instalar: las de la copia de trabajo (`PruebasGuardarMarcas.swift`); fuera la de los nombres de las copias nuevas (`destinoGuardado`) | Nube: `sintaxis_swift.py --modulos`, `--nucleo` y `--ipad`, 0 problemas; `instalador.sh` 17/17; `ver_mesa.js` «Todo bien»; el guion de la Papelera con un Mac simulado. Sin el Mac: `replaceItemAt` en iCloud Drive |
| 24/12/2026 | 0.60.1 | La otra mitad de la 0.60 (§1, §2, §13): la paleta (`PaletaTactil.swift`), la herramienta primero (con el Resaltador o el Comentario, un dedo marca y dos desplazan), las notas, los cuadros de texto escritos encima de la página (`EditorTextoTactil.swift`), moverlos y ensanchar un cuadro, el doble toque que abre una marca y deshacer y rehacer por pestaña (UndoManager: ⌘Z, ⇧⌘Z, el menú Edición, tres dedos y la paleta), también tras guardar. `HerramientasTactil` y lo nuevo de `MarcasTactil`. El núcleo, `guardar.c` y el Mac no cambian (solo `VERSION`): T no cambia | Nube: `sintaxis_swift.py --ipad`, `--nucleo` y `--modulos`, 0 problemas; `ipad.sh` 36/36. Sin compilar: la primera vez, la de la tarea |
| 23/12/2026 | 0.60 | La cuarta de F6 (§1, §2, §10b, §13): las marcas en el iPad del simulador. MuPDF desde sus fuentes (`scripts/instalar_mupdf_ios.sh`, `app/ipad/mupdf.conf`) dentro de la app; resaltar, subrayar y tachar desde el menú de lo seleccionado; elegir una marca (contorno, color, comentario, Borrar); el diario al motor, con la versión de cada página; guardar solo en el mismo PDF (al dejar la pestaña, al cerrarla, al fondo y con ⌘S), en una copia que sustituye al fichero; `MarcasTactil.swift` y `ComentarioTactil.swift`, nuevos; la tarea no pisa los PDF con marcas; `guardar_dos_caminos.py --sin-dibujo`. El núcleo, `guardar.c` y el Mac no cambian (solo `VERSION`): T no cambia | Nube: `sintaxis_swift.py --ipad`, `--nucleo` y `--modulos`, 0 problemas; `ipad.sh` 36/36; `mupdf_ios.sh` 20/20; `guardar_dos_caminos.py --sin-dibujo` 14/14 (salida 0); `instalador.sh` 16/16. Sin compilar ni fabricar MuPDF: la primera vez, la de la tarea |
| 23/12/2026 | 0.59 | La tercera de F6 (§1, §2, §13): en el iPad del simulador, seleccionar (mantener pulsado, doble y triple toque, asas, la regla de columnas y desplazar al llegar al borde), copiar (el menú de edición con «Copiar», ⌘C, la regla de Copiar, Repetidos y Notas), los enlaces (un toque, «Volver a la página N», ⌘[ ⌘] ⌃⌘← ⌃⌘→, la vista previa al mantener pulsado, las webs preguntando) y buscar (la lupa y ⌘F, sin tildes, R7); R6 y R7 en `MesaTactil`; `app/ipad/TextoTactil.swift` (copia de lo puro de MesaLectura, comprobada), `SeleccionTactil.swift` y `BuscadorTactil.swift`, nuevos; el registro, sin lo copiado ni lo buscado. El núcleo y el Mac no cambian (solo `VERSION`): T no cambia | Nube: `sintaxis_swift.py --ipad`, `--nucleo` y `--modulos`, 0 problemas (la copia de `TextoTactil`, con tres cambios metidos a propósito, los tres vistos); `app/pruebas/ipad.sh` 33/33 (con el guion de la 0.58, 1 falla); `instalador.sh` 16/16. Sin compilar: la primera fabricación, la de la tarea |
| 23/12/2026 | 0.58.3 | Notas para el agente, `\agente{…}` (§1; ESCRITURA.md; APP.md §8; GUIA_TEMAS.md §7 y §8): `extension/notasClaude.js` reescrito, con su prueba con TeX; en la app, `latexcm.js` (el pintado entero, los avisos, el `%`), `latexhtml.js` (Limpio, en su sitio; los párrafos con listas o fórmulas, en `div`), `escritura.js` (⌃C), `latex.js`, `editor.js` y `agente.js`; en el panel 0.58.3, `notasClaudeVista.js`, `extension.js`, `parser.js` y `progreso.js` (sin `lineasTeX` ni `notasClaudeAparte`); `scripts/notas_claude_migrar.js` (la definición en los 146 preámbulos y las 216 notas antiguas, aprobado por el usuario: se aplica en el Mac tras el traslado); `compilar.sh`; `herramientas/medir_paginas_texto.py`. T no cambia | Nube: notas_claude 114/114 (33 con el mismo DVI y 4 errores avisados), notas_claude_vscode 75/75, ver_notasclaude 82, ver_formulas_renglon 11, prueba_notas_claude_migrar 17/17; las demás del editor y del panel, como antes; con los 146 temas, los títulos y los pendientes, iguales (salvo 11 títulos que llevaban la palabra «magenta» de una nota). Sin WebKit en la nube: el pintado, en el Mac |
| 23/12/2026 | 0.58.2 | Notas para Claude en comentario (§1; ESCRITURA.md; APP.md §8; GUIA_TEMAS.md §7 y §8): `extension/notasClaude.js` y su prueba con TeX; en la app, `latexcm.js` (las notas de color antiguas, calculadas en todo el tema; las nuevas; el margen; ⌘→; las fórmulas por renglón), `latexhtml.js` (Limpio), `escritura.js` (⌃C, Intro), `agente.js` y `latex.js`; en el panel 0.58.2, `notasClaudeVista.js`, `extension.js`, `parser.js` (`lineasTeX`) y `progreso.js` (`notasClaudeAparte`); `scripts/notas_claude_migrar.js` (la conversión de las 205 notas magenta, por aprobar). T no cambia | Nube: notas_claude 82/82, notas_claude_vscode 69/69, ver_notasclaude 62, ver_formulas_renglon 11 (con el código anterior fallan 3), prueba_notas_claude_migrar 49/49; las demás del editor y del panel, como antes; traslado ensayado dos veces. Sin WebKit en la nube: el pintado en el Mac, por probar |
| 23/12/2026 | 0.58.1 | El iPad, a la vista en Device Hub (§1, §11, §13): en `instalar_ipad.sh`, la app Simulator del Xcode que se usa o, con Xcode 27, Device Hub con `devices://device/open?id=<UDID>` (o por su identificador), y si no, cómo abrirlo; la biblioteca que no cumple su suma se saca otra vez del paquete; en `app/ipad/pdfium.conf`, la suma de la biblioteca del simulador, fijada; `[weak self]` en los dos `abrir` de `MesaTactil`. El Mac no cambia | Nube: `app/pruebas/ipad.sh` 33 de 33 (siete casos nuevos; con el guion de la 0.58, cinco fallos); `sintaxis_swift.py --ipad`, `--nucleo` y `--modulos` sin problemas; traslado ensayado dos veces. Mac: la 0.58, probada a las 11:25 («Todo bien») |
| 23/12/2026 | 0.58 | La segunda de F6 (§1, §13): la app del iPad en el simulador, `app/ipad/` (UIKit, escenas, lista de Documentos, pestañas, UIScrollView con zoom y lienzo de una vista por página, nítidas con `Encaje`, trozos del zoom alto; R1–R5) con el núcleo tal cual (`app/ipad/nucleo.txt`); `scripts/instalar_ipad.sh` (tarea «Probar la app en el simulador de iPad»: swiftc para el simulador, PDFium del simulador de `app/ipad/pdfium.conf`, TCEE.app firmada, un iPad del simulador, cuatro PDF de temas y abrirla); `sintaxis_swift.py --ipad`; el Mac no cambia (solo `VERSION`) | Nube: `sintaxis_swift.py --ipad` sin problemas (8 de 8 fallos metidos, vistos), `--modulos` y `--nucleo` como antes; `app/pruebas/ipad.sh` 26 de 26 (11 de 11 fallos metidos, vistos); instalador del Mac simulado 16 de 16; traslado ensayado dos veces. Sin compilar ni abrir en un simulador |
| 23/12/2026 | 0.57.6 | Notas al pie en *LaTeX* (§1; APP.md §8): `\fo` e Intro o Tab (`escritura.js`), el salto al margen (`enfocarNota`, `enfocarEn` en `latexcm.js`), el número a la vista (`editor.css`) y sin espacios sueltos (`partirNota`). Solo la página: T = 1724 | Nube: `ver_notapie.js` «Todo bien»; `ver_arrastre.js`, `ver_guardado.js`, `ver_atras.js` y `ver_seleccion.js` «Todo bien»; `ver_mesa.js` igual |
| 23/12/2026 | 0.57.5 | La nota o el cuadro movidos quedan elegidos (§1): `marcaMovida` pone `elegida` en `mesa.js`, como ya hacía la envoltura con su contorno; ⌫ los borra. Solo la página: T = 1724 | Nube: `ver_mesa.js`, 115 comprobaciones (con el código de antes, 114 y la nueva falla) |
| 23/12/2026 | 0.57.4 | Sin los cuatro avisos de Swift 6.4 en `MesaLectura.swift` (§1, §11): `[weak self]` también en los cierres de fuera de `mirarFichero`, `recargar` y `reabrir`. T = 1724 | Nube: sintaxis, nombres y núcleo; traslado ensayado dos veces |
| 23/12/2026 | 0.57.3 | Seleccionar no mueve el texto del Editor (§1; APP.md §8): en *LaTeX*, las fórmulas que la selección cubre enteras siguen dibujadas (`latexcm.js`). Solo la página: sin instalar, T = 1724 | Nube: `ver_seleccion.js` «Todo bien» (con el código de la 0.57.2, las fórmulas pasan a LaTeX a mitad del arrastre); `ver_arrastre.js`, `ver_guardado.js` y `ver_atras.js` «Todo bien» |
| 23/12/2026 | 0.57.2 | ⌫ no cambia de sección (§1; APP.md §6): `app.js` para ⌫ y ⇧⌫ fuera de los campos de texto, que WKWebView usaba para volver atrás. Solo la página: sin instalar, T = 1724 | Nube: `ver_atras.js` «Todo bien» (con WebKit imitado; con el código de la 0.57.1, ⌫ vuelve al Editor); `ver_arrastre.js` y `ver_guardado.js` «Todo bien»; `ver_mesa.js` y `ver_atajos.js`, lo mismo con y sin el cambio |
| 23/12/2026 | — | 0.57.1 instalada a las 10:02 (1724 de 1724; MuPDF en C: sí, 19 de 19 iguales) y probada a las 10:04: «Todo bien», con cuatro guardados con MuPDF en C en `mesa.log`; también la 0.56.2 (cinco saltos evitados en `editor.log`). ⌫ saltaba de sección: la 0.57.2 | El usuario, `app/.instalacion.log`, `mesa.log` y `editor.log` |
| 23/12/2026 | 0.57.1 | Los renglones de Windows (§1): `GuardarMarcas.leerAprobacion` y `Marcas.letra(deDA:)` cortan con `isNewline` («\r\n» es una sola letra en Swift; §11); 1 prueba más (T = 1724, sin PDFium 1365) | Nube: sintaxis, nombres y núcleo; instalador simulado; traslado ensayado dos veces |
| 23/12/2026 | — | 0.57 instalada a las 09:44, la primera vez con Xcode 27.3 (Swift 6.4.4): 1722 de 1723 y, sin PDFium, 1363 de 1364 (falla «la aprobación, clave=valor por línea»): no se instaló nada (la 0.57.1). Cuatro avisos nuevos de Swift 6.4 en `MesaLectura.swift` (§11) | `app/.instalacion.log` |
| 23/12/2026 | 0.57 | La primera de F6 (§1): las marcas las guarda MuPDF en C (`app/mac/MuPDF`, herramienta `tcee-guardar` con la biblioteca de PyMuPDF 1.26.5; §10b) si el instalador la aprobó (paso 5, `scripts/instalar_mupdf.sh`), y si no o si ella lo pide, Python; `Visor/GuardarMarcas.swift`, `MesaMac.ejecutarGuardado`, `MotorPDFium.dibujoTalCual` y `pruebas-visor --comparar-pdf`. El núcleo (§3): 20 ficheros sin AppKit (`#if canImport(AppKit)` en `Marcas.swift` y `Recorte.swift`, `#if os(macOS)` en `LibrosEnDisco.swift`) y `sintaxis_swift.py --nucleo`. Pruebas: `PruebasGuardarMarcas.swift` (8; T = 1723, sin PDFium 1364) | Nube: `guardar_dos_caminos.py` 24 de 24 y con el corpus 89 de 89; `prueba_mesa_guardar.py` por los dos caminos; instalador simulado 16 de 16; sintaxis, nombres y núcleo; traslado ensayado dos veces |
| 23/12/2026 | 0.56.2 | El clic que vuelve al editor (§1; APP.md §8): el foco, antes que CodeMirror y sin salto, y los saltos de esa pulsación deshechos (`latexcm.js`); el registro, con los saltos evitados y si el agente de usuario lleva «Version/». Solo la página: sin instalar, T = 1715 | Nube: `ver_arrastre.js` (con WebKit 26 imitado: sin el arreglo, 7340 caracteres seleccionados y el salto; con él, el cursor donde se pulsa) y `ver_guardado.js` «Todo bien» |
| 22/12/2026 | — | 0.56.1 trasladada (23:41) y probada (23:44): «Ha vuelto a pasar» (vídeo; en `editor.log`, ningún arrastre acabado solo): la 0.56.2 | El usuario y `editor.log` |
| 22/12/2026 | 0.56.1 | Arrastrar para seleccionar y notas de color en el Editor (§1; APP.md §8): en la página, `siguienteColor` sin seleccionar (`campoDestello`, `cm-destello`) y el arrastre de CodeMirror acabado con cualquier señal de botón suelto (`latexcm.js`, «arrastrar para seleccionar»). Solo la página: sin instalar, T = 1715 | Nube: sintaxis y nombres (`--modulos`), `ver_arrastre.js` y `ver_guardado.js` «Todo bien»; traslado ensayado dos veces |
| 22/12/2026 | — | 0.56 instalada (20:06, 1715 de 1715); al probarla (20:18), selecciones que se hacían solas en el Editor: la 0.56.1 | Mac: `app/.instalacion.log`, `editor.log` y el vídeo del usuario |
| 22/12/2026 | 0.56 | E1, el guardado del Editor (§1; APP.md §8, «Guardado»): `Visor/GuardarTemas.swift` y `TemasEditor` (TCEE.swift), con cuatro órdenes nuevas del puente y la espera al Editor antes de salir o recargar; en la página, `guardado.js`, `editor.js` y `latexcm.js` (`aplicarCambios`). Pruebas: `PruebasGuardar.swift` (42; T = 1715, sin PDFium 1356) | Nube: sintaxis y nombres (`--modulos`), instalador simulado, `ver_mesa.js` y `ver_guardado.js` «Todo bien», `prueba_guardado.js`: 10.000 historias, 0 con pérdidas; traslado ensayado dos veces |
| 22/12/2026 | — | 0.55 instalada (18:21, 1673 de 1673) y probada por el usuario (18:23): «Todo funciona perfectamente». F5, hecha | Mac: `app/.instalacion.log`; el usuario |
| 22/12/2026 | 0.55 | F5 (§1): solo el visor propio (fuera el de Apple de TCEE.swift, con PDFKit, y el lienzo de antes; el puente, todo a `MesaLectura`; sin PDFium, `sin-pdfium`), nada de prueba (las líneas `medida`, `memoria`, `memoria desglose`, `nitidez` y `pdfium`, el modo de medida, el menú Pruebas, la prueba fija, `VigiaVueltas`, `VigiaAtascos`, las rachas, `ImagenesVivas`, `--apartada`), R3 a 60 s, `moviendose` en vez de la racha, Ajustes › Mesa sin elegir nada; `PruebaFija.swift` y `MedidaApartada.swift`, vacíos; `memoriaMB` y `desglose()`, a `Pruebas/MemoriaPrueba.swift`. Pruebas: T = 1673 (sin PDFium, 1314) | Nube: sintaxis y nombres (`--modulos`), 0 y 0; instalador simulado, 11/11 (contra el de la 0.54, 5 fallan); `ver_mesa.js`, «Todo bien» (283); traslado ensayado dos veces |
| 22/12/2026 | 0.54 | Los cuatro retoques de la puerta 4 (§1): el recorte como ⇧⌘4 (`PlazoTarjeta`, `TarjetaRecorte.alRaton`, `ControlesMesa.alRatonTarjeta`; fuera la zona marcada y la vigilancia del portapapeles); recargar el PDF que cambia otro programa (`Recarga.swift`: `FirmaFichero`, `VigiaFichero`, `Recarga.fusionar`; bloque «Recargar» de MesaLectura; `reabierto` y `pasarA` también; I16; avisos `recargado` y `marcas` con `recarga`); rehacer, nada; fuera la pestaña Mensajes (mesa.js). Pruebas: 15 sin PDFium y 1 con él (T = 1715) y 10 en `ver_mesa.js` | Nube: sintaxis y nombres (`--modulos`), instalador simulado 12/12, `ver_mesa.js` «Todo bien» (con Chromium); con el PDFium de la nube, el documento sustituido se sigue leyendo y los trozos del PDF de prueba no se abren |
| 22/12/2026 | — | Prueba de la puerta 4 (13:53–14:16) y visto bueno (16:11): «Todo funciona perfectamente», con cuatro retoques (la 0.54). F4, hecha | El usuario y `mesa.log` |
| 22/12/2026 | — | 0.53 instalada (13:52, 1699 de 1699, a la primera); queda la prueba de la puerta 4 | Mac: `app/.instalacion.log` |
| 22/12/2026 | 0.53 | Recortar con el visor propio, como el de Apple (§1): la herramienta (el recuadro, `VistaZonaRecorte`, y la cruz) y `mesaRecortar`; la imagen sin marcas a 3 px por punto, hasta 40 Mpx (`DocumentoPDFium.recorte` con `marcas` y `maximo`; `Recorte.swift`), en PNG y TIFF; lo recortado marcado y la tarjeta de la app por `ControlesMesa` mientras siga en el portapapeles; la línea del recorte en `mesa.log`; Ajustes › Mesa. La lista de la puerta 4 (§7b). Pruebas: `probarRecorte` (6) y el recorte sin marcas con PDFium (1; T = 1699), y 3 en `ver_mesa.js` | Nube: sintaxis y nombres (`--modulos`), instalador simulado 12/12, `ver_mesa.js` «Todo bien» (con Chromium), la página de prueba sin anotaciones con el PDFium de la nube |
| 22/12/2026 | — | 0.52 instalada (12:49, 1692 de 1692) y probada («Todo funciona perfectamente»): deshacer y rehacer resaltados, uno del PDF de vuelta a como en el fichero y deshacer después de guardar | Mac: `app/.instalacion.log` y `mesa.log` |
| 22/12/2026 | 0.52 | Deshacer y rehacer los cambios de las marcas (§1; §7b, «Deshacer y rehacer (0.52)»): el historial de cada pestaña en mesa.js (`apuntarPaso`, `foto`, `canon`, `ponerEstado`, `deshacer`, `destacarPaso`, `publicarHistorial`; `d.historial`, `d.fichero`, `d.apartados`), ⌘Z y ⇧⌘Z en `tecla`, `PantallaMesa.deshacer` y `rehacer`; también después de guardar; la marca del PDF que vuelve a como en el fichero, como allí (`mesaRestaurarMarca`, `MesaLectura.restaurarMarca`); lo deshecho, a la vista (`mesaDestacar`, `destacar`, `irHasta`, `destacada`); la nota que vuelve a su sitio (`sitioPedido`) y la del fichero borrada, de base, en `marcar`; Edición › Deshacer y Rehacer con el nombre del paso (`mesaHistorial`, `HistorialMesa`, `Delegado.deshacerMenu`, `rehacerMenu` y `validateMenuItem`). Pruebas: `probarDeshacer` (4; T = 1692) y 18 en `ver_mesa.js` | Nube: sintaxis y nombres (`--modulos`), instalador simulado 12/12, `ver_mesa.js` «Todo bien» (con Chromium) |
| 21/12/2026 | — | 0.50.1 y 0.51 instaladas juntas (19:36, 1688 de 1688) y probadas («Todo parece funcionar perfectamente»): notas y cuadros hechos, movidos y guardados, ⌘Q preguntó; sin probar a mano, ensanchar, escribir encima y los de otros programas; prueba fija válida, 0 atascos, en uso máx 418 MB | Mac: `app/.instalacion.log`, `mesa.log` y `prueba_fija.py` |
| 21/12/2026 | 0.51 | Notas y cuadros de texto con el visor propio (§1): hacerlos (`clicNota`, `clicTexto`, `mesaMarcar` de notas y cuadros, `IconoNota.recuadroNuevo`, `CajaTexto.caja`), elegirlos y abrirlos, moverlos y ensancharlos (`ArrastreMarca`, `VistaMarcaMovida`, `marcaMovida`), escribir encima (`mesaOcultarMarca`, `DiarioMarcas.ocultas`), el dibujo de todas las notas y de los cuadros cambiados (`IconoNota`, `CajaTexto.dibujar`, `PintorMarcas.dibujar` y `transformacion`; `homogeneizar`), el contorno fino y el asa (`AdornoMarca.sobre` y `.asa`, `VistaAsa`) y los cursores (`CursorHerramienta.nota`). Con Comentario y Texto, un clic no sigue enlaces. `mesa_guardar.py`: las notas, de 20 × 20. «Recargar ahora» de Ajustes › Mesa pregunta como ⌘R. Pruebas: `probarNotasYCuadros` (14; T = 1688), `casos_marcas.py` (la nota y el diario) e `ida_vuelta_guardar.py` (notas y cuadros) | Nube: sintaxis y nombres (`--modulos`), instalador simulado 12/12, `ver_mesa.js` «Todo bien», `ida_vuelta_guardar.py` y `prueba_mesa_guardar.py` «Todo bien», casos de `casos_marcas.py` rehechos con la 8193 |
| 21/12/2026 | 0.50.1 | Preguntar antes de salir de la app, de cerrar su ventana o de recargarla con marcas sin guardar: en TCEE.swift, `Delegado` con `NSWindowDelegate` (`applicationShouldTerminate` con `.terminateLater`, `windowShouldClose`, `recargar`, `preguntarAntesDe`, `preguntarEnLaMesa`, `preguntarSinPagina`, `traerVentana`, `applicationWillTerminate`) y `RegistroMesa.esperar`; en la página, `hayCambios`, `antesDeSalir`, `preguntarAlCerrar(d, motivo)` (quitada sin contestar, como Cancelar) y `App.ir` en app.js. Los cursores de las herramientas en el visor propio: `Visor/CursorHerramienta.swift` y, en `MesaLectura`, el modo y el color de `mesaHerramienta` y el cursor en el acto. Aplazados a la fase de producción (§2): el instalador que cierra sin preguntar, el guardado automático y la recuperación tras una caída. Pruebas: `probarCursorHerramienta` (5; T = 1674) y 10 en `ver_mesa.js` | Nube: sintaxis y nombres (`--modulos`), instalador simulado 12/12, `ver_mesa.js` «Todo bien» (tres veces seguidas) |
| 21/12/2026 | — | 0.50 instalada (13:28, 1669 de 1669) y probada: guardar en la copia y el aviso al cerrar una pestaña con cambios, bien; faltaba el aviso al cerrar la app y un cursor que diga la herramienta (la 0.50.1) | Mac: `app/.instalacion.log` y el usuario |
| 21/12/2026 | 0.50 | El menú de una marca en el renglón pulsado (`punto` en `marcaPulsada`, `anclaPulsada` en mesa.js) y guardar con el visor propio, de prueba, en una copia «(copia Mesa)» (I15): `MesaLectura.destinoGuardado`, `esCopiaMesa`, `guardar` y `pasarA`; `DiarioMarcas.trasGuardar`; `MesaMac.ejecutarGuardado` (lo de MesaMac.guardar, compartido); en la página, `guardar` con lo cambiado mientras tanto, la pestaña en la copia y el aviso «marcas» sin las borradas; pruebas: `probarGuardado`, `ver_mesa.js` e `ida_vuelta_guardar.py` | Nube: sintaxis y nombres (`--modulos`), instalador simulado 12/12, `ver_mesa.js` «Todo bien», `prueba_mesa_guardar.py` e `ida_vuelta_guardar.py`, «Todo bien» |
| 21/12/2026 | — | 0.49 instalada (9:46, 1666 de 1666) y probada («El resaltado funciona perfectamente»); la prueba fija, válida: 0 atascos, en uso máx 398 MB | Mac: `mesa.log` y `prueba_fija.py` |
| 20/12/2026 | 0.49 | Hacer, cambiar y borrar marcas con el visor propio, sin guardar: en `Marcas.swift`, `FormaMarca`, `MarcaPintada`, `CambioMarca`, `DiarioMarcas`, `Marcas.claseDe`, `aplicar`, `franjasPorPagina`, `pintada` y `PintorMarcas.trazos` (subrayados y tachados, pintados por la Mesa: I13); en el motor, `homogeneizar` con el diario, `Primera`, `ponerDiario` y `pintarMarcas`; en `MesaLectura`, `marcar`, `quitarMarca`, el diario de la pestaña, las versiones de las páginas y las imágenes anticuadas (I14); mesaMarcar y mesaQuitarMarca en TCEE.swift; Ajustes › Mesa; pruebas: `probarDiario`, el diario en `CasosMarcas.swift` | Nube: sintaxis y nombres (`--modulos`), instalador simulado, `ver_mesa.js`; los casos con la 8193, y con ellos el fallo del id de los trazos a mano (arreglado: `Primera`) |
| 20/12/2026 | — | 0.48.1 instalada (19:27, 1656 de 1656) y probada («Se ve todo genial»); la prueba fija, válida: 0 atascos, en uso máx 417 MB | Mac: `mesa.log` y `prueba_fija.py` |
| 20/12/2026 | 0.48.1 | Los resaltados los pinta la Mesa (aprobado a las 18:43): `Marcas.franjas`, `ResaltadoMesa` y `PintorMarcas` en `Marcas.swift`; en el motor, `homogeneizar` (los esconde a PDFium y guarda sus franjas), `pintarResaltados` tras cada `FPDF_RenderPageBitmap` (I13) y `leer` (sus franjas como renglones); `pequenas-400-resaltados`; pruebas: `probarFranjas` y un resaltado de renglones que se pisan en `CasosMarcas.swift` | Nube: sintaxis y nombres (`--modulos`), los casos con la 8193; el dibujo, imitado con su PDF (tema 9, p. 23): sin bandas ni rayas |
| 20/12/2026 | — | 0.48 instalada (18:22, 1652 de 1652) y probada («Por lo demás, todo perfecto»); en los escaneados con OCR, bandas en los resaltados de varios renglones: medido y comparado (§7b, «Dibujo de los resaltados») | Nube: su PDF, con la 8193 |
| 11/12/2026 | 0.41 | La regla de columnas (decisión 6 de F3): dentro de una página, la franja del trozo donde empieza lo seleccionado al trozo donde acaba; con partes lado a lado, solo los trozos que la tocan; entre páginas, el orden del texto. Trozos una vez por página con los renglones enteros (`Seleccion.trozos`), guardados en R6; `SeleccionTexto.franja`, `Seleccion.pagina`, `seleccionadas`; `MesaLectura` con `CajasSeleccion` y la franja en la línea `lectura seleccionar`; `probarSeleccionCorpus` con la regla; Ajustes › Mesa, el texto del motor; `seleccion_regla.py` y `seleccion.py` con ella; 7 casos nuevos en `seleccion.json` y uno cambiado. Pruebas: T = 1553 [Probable] | Nube: `seleccion.py` 35/35 (las tres imágenes aprobadas, iguales); las pruebas nuevas simuladas con `seleccion_regla.py`; sintaxis (tree-sitter) |
| 20/12/2026 | 0.48 | F4, ver y elegir las marcas que ya hay (plan aprobado a las 16:50, con sus cambios): `Visor/Marcas.swift`, `Motor` (`AnotacionesPDFium`, `marcas(pagina:)`, el dibujo de la Mesa en `conPagina`, `leerMarcas`), `MesaLectura` (bloque «Marcas»), los adornos en los dos lienzos, `ControlesDeLaMesa` en TCEE.swift, el rojo, el aviso «marcas» en mesa.js, `pequenas-400-marcas`, `fpdf_annot.h` en el modulemap; pruebas: `PruebasMarcas.swift`, `CasosMarcas.swift` (`casos_marcas.py`), ver_mesa.js | Nube: sintaxis, instalador simulado 12/12, selección 44/44, ver_mesa.js «Todo bien»; los casos de las marcas, con la 8193 de la nube. Mac, 20/12 18:01: la app compiló, las pruebas no (`cerca` repetido); arreglado (`mismaCaja`) y `sintaxis_swift.py --modulos` |
| 20/12/2026 | — (F4) | Lista de paridad (§7b, 100 puntos), lo que hacen otros, lo medido en el corpus y la propuesta de F4 (0.48–0.52), por aprobar | Nube: color leído de la apariencia en 314 de 314 marcas; PDFium esconde, cambia de color y crea marcas en memoria; su FreeText sale con borde y en un renglón; un sello con texto, bien con tildes. Los Widget del tema no son formularios |
| 20/12/2026 | — | `motor.json` del Mac, también en el índice: la instalación de la 0.47 dio el corpus 4819 de 4822 porque solo se habían puesto al día los enlaces, y el índice de De Grauwe, la JIE y el KOF trae ahora el sitio de sus /FitH y /FitR (71 entradas; 73, igual; una diferencia por documento). Se verá en la próxima instalación | Nube: `/tmp/arnes047/motor_json.py`, sin nada raro |
| 20/12/2026 | — | 0.47 instalada (12:08, 1633 de 1633) y probada («Todo funciona bien»); la prueba fija, solo cuando se pide (`scripts/instalar_app.sh`, con `~/.tcee/visor/prueba-fija-tras-instalar`; `app/pruebas/instalador.sh`, 12 casos) | Nube: instalador simulado 12 de 12 |
| 18/12/2026 | 0.47 | Enlaces, volver y vista previa (plan aprobado a las 18:08): `Visor/Enlaces.swift`, `Visor/EnlacesVista.swift`, `MesaLectura` (bloque «Enlaces (0.47)»), `Motor` (`paginaDe` con `FPDFDest_GetView`, `recorte`), `mesaVolver` y `MesaMac.volver`, `mesa.volver` y `mesa.adelante`; `casos_motor.py` y `CasosMotor.swift`; `motor.json` del Mac; los arreglos de la revisión. Pruebas: T = 1633 [Probable] | Nube: sintaxis (tree-sitter); instalador simulado; `seleccion.py` 44/44; `ver_mesa.js`; revisión del código por un agente que no lo había visto |
| 18/12/2026 | — | 0.46 instalada (17:13, 1618 de 1618) y probada («Todo genial»); enlaces (0.47): lo que hacen otros, lo medido en el corpus y la propuesta (§7) | Nube: `/tmp/arnes047` con el PDFium de la app |
| 18/12/2026 | 0.46 | Doble y triple clic y ⇧+clic (aprobado a las 16:46): `Visor/Clics.swift`, `MesaLectura` (`pulsar` con clics y ⇧, `alargar`, `anclaHecha`, `ultimoClic`); su copia en Python; 9 casos nuevos en `seleccion.json` del Mac; `PruebasClics.swift`. Pruebas: T = 1618 [Probable] | Nube: lo esperado con la copia en Python; `seleccion.py` 44/44; sintaxis (tree-sitter); instalador simulado |
| 18/12/2026 | 0.45.2 | Notas al pie al final de lo copiado (aprobado a las 14:16): `Visor/Notas.swift` (bloques de la zona de notas con llamada), `Copiar.texto(…, notas:)`, `MesaLectura.copiar(listo:)` con las vecinas siempre; su copia en Python; «smi-nota-al-pie» con el renglón en blanco en `seleccion.json` del Mac; `PruebasNotas.swift`. Pruebas: T = 1613 [Probable] | Nube: lo esperado con la copia en Python; `seleccion.py` 35/35; sintaxis (tree-sitter); instalador simulado |
| 15/12/2026 | 0.45.1 | Cabeceras y pies también en los escaneados (aprobado a las 00:01): en `Repetidos.swift`, `clave`, `parecido`, `iguales`, `delRotulo`, y la tolerancia de altura por renglón; su copia en Python; 3 pruebas más. Pruebas: T = 1606 [Probable] | Nube: lo esperado con la copia en Python; `seleccion.py` 35/35; el corpus, como lo medido; sintaxis (tree-sitter); instalador simulado |
| 14/12/2026 | 0.45 | Cabeceras, pies y números de página fuera entre páginas (aprobado a las 23:06, sin el ajuste): `Visor/Repetidos.swift`, `artefactos` y `textoYArtefactos` en el motor, `Seleccion.pagina(…, quitar:)`, `MesaLectura` (`bordesPaginas`, `pedirBordes`, lo pintado y `copiar(listo:)`), `Copiar.saltoEntrePaginas`; la copia en Python y `seleccion.py`; «tema-entre-paginas» sin el número de página en `seleccion.json` del Mac; `PruebasRepetidos.swift`. Pruebas: T = 1603 [Probable] | Nube: lo esperado con la copia en Python; `seleccion.py` 35/35; sintaxis (tree-sitter); instalador simulado; `ver_mesa.js` |
| 14/12/2026 | 0.44 | Copiar (aprobado a las 22:35): `Visor/Copiar.swift`, `MesaLectura.copiar(listo:)` (cola del motor, portapapeles, `lectura copiar`), `mesaCopiar` asíncrono en `TCEE.swift`; `seleccion_regla.copiar`, «copia» en `seleccion.py` y en `seleccion.json` del Mac (19 casos), `probarSeleccionCorpus` con ellas; `PruebasCopiar.swift`. Investigación y medidas en §7. Pruebas: T = 1592 [Probable] | Nube: lo esperado con la copia en Python; `seleccion.py` 35/35; sintaxis (tree-sitter); instalador simulado |
| 14/12/2026 | 0.43.2 (probada) | Mac, 10:17: 1579 de 1579; la prueba fija, con bajo consumo: 0 atascos (0.43.1: 285), 0 vueltas de más de un fotograma, procesador de la app −24 %, en uso igual, huella máx 424 MB (no cuenta entera la memoria de las IOSurface: §9). Usuario (10:21): colores bien, «muchos menos atascos»; sin la reserva, «Bien» | — |
| 14/12/2026 | 0.43.2 | Las páginas nítidas en IOSurface (aprobado a las 10:01): `SuperficiePagina`, `DuenoSuperficie`, `Superficies`, `MapaMotor` y `MotorPDFium.imagen(superficie:)` en `Motor.swift`; `imagen(pagina:escala:enSuperficie:)` y la de los trozos; `VistaPagina.contenido`; `MesaLectura.encolar` (con el lienzo por capas, las buenas y los trozos); `FotoPestana.reducir` con la superficie bloqueada; `en IOSurface` en `memoria desglose`. Sin la reserva de superficies (§1). Pruebas: T = 1579 [Probable] | Nube: sintaxis (tree-sitter); instalador simulado |
| 14/12/2026 | 0.43.1 (probada) | Mac, 09:50: 1572 de 1572; a mano (10:01): «ahora sí va bien» (3,8 s, 7108 puntos, de la página 1 a la 9); la prueba fija, 285 atascos, con bajo consumo | — |
| 14/12/2026 | 0.43.1 | El desplazamiento al borde empieza despacio de verdad (pedido a las 09:38): `AlBorde.paso` (instantes en ms de `Medidas.ahora()`, pasados a segundos; `pasoMaximo`), `MesaLectura.vueltaBorde` con él y `pararBorde` en segundos; los números, sin cambiar. Pruebas: T = 1572 [Probable] | Nube: la cuenta en Python; sintaxis (tree-sitter); instalador simulado |
| 14/12/2026 | 0.43 (probada) | Mac, 09:38: 1568 de 1568; la prueba fija, con bajo consumo: 312 atascos, las mismas vueltas lentas que la 0.42 (no quita los atascos); 9 páginas en blanco tras un aviso de memoria de macOS. Investigado: IOSurface y la memoria (§9) | — |
| 14/12/2026 | 0.43 | Las páginas sin copia al enseñarlas (aprobado a las 09:30): filas alineadas (`MotorPDFium.filaAlineada`, `IOSurfaceAlignProperty`) y sRGB (`MotorPDFium.espacioColor`) en las imágenes de página y de los trozos, y sRGB en la foto de R3; `mismosPixeles` fila a fila. Pruebas: T = 1568 [Probable] | Nube: sintaxis (tree-sitter); instalador simulado |
| 14/12/2026 | 0.42 (probada en parte) | Mac, 09:22: 1565 de 1565; prueba fija con bajo consumo (por primera vez apuntado): 298 atascos (§9, «Resultado de la 0.42»). El desplazamiento al borde, sin probar a mano todavía | — |
| 12/12/2026 | 0.42 | Desplazar al llegar al borde arrastrando (aprobado a las 11:02): `AlBorde.swift` (franja de 20 puntos, solo yendo hacia el borde, velocidad que crece con el tiempo y con lo hondo), `MesaLectura` (`ratonEnVista`, `EnBorde`, `mirarBorde`, `vueltaBorde`, `pararBorde`, `moverFoco`; la línea `lectura al borde`), `VistaLectura.desplazarPor`. La prueba fija, una sola corrida (lienzo por capas) y con el bajo consumo y el calor del Mac (`estadoMac`); `prueba_fija.py`, su fila; el instalador, «unos 2 minutos». Pruebas: T = 1565 [Probable] | Nube: la cuenta simulada en Python; sintaxis (tree-sitter); instalador simulado; página de la Mesa |
| 12/12/2026 | 0.41 (probada) | Mac, 00:36–00:43: 1553 de 1553; corpus 4822 de 4822 y selección 35 de 35; a mano, «Hecho.», sin pegas: en su factura, la columna «Cantidad» sola (21 trozos fuera), filas hacia la derecha, la cabecera entera a lo largo. Prueba fija: §9, «Resultado de la 0.41» (los atascos del lienzo por capas, 303) | — |
| 11/12/2026 | 0.40 (probada) | Mac, 22:21–22:29: 1528 de 1528; corpus 4822 de 4822 y selección 28 de 28; a mano, «Selecciona perfectamente»; pedidos: desplazar al llegar al borde, cada vez más rápido, y las columnas de la tabla (0.41). Prueba fija: §9, «Resultado de la 0.40» | — |
| 11/12/2026 | 0.40 | Seleccionar arrastrando (F3): `Visor/Seleccion.swift` (regla v0, `letraEn` como `GetIndexAtPos`, lo pintado partido en los huecos con 1 y 3 veces el alto, `LetrasRecientes`: R6); el ratón en `LienzoLectura` (`alRaton`) y lo seleccionado en los dos lienzos (`seleccionDe`, `seleccionCambiada`; `VistaSeleccion` en el de capas); `MesaLectura` (pulsar, arrastrar, soltar, recuadros de la zona, letras pedidas al motor, la línea `lectura seleccionar`, `letras` en la línea `memoria`); puente: `mesaCopiar` lo dice con algo seleccionado y `mesaSeleccion` lo quita; Ajustes › Mesa, el texto del motor. `seleccion_regla.py` y `seleccion.py` con ella; 5 casos nuevos en `seleccion.json` y `trozos`. Pruebas: T = 1528 [Probable] | Nube: copia de `GetIndexAtPos` en Python frente a PDFium, 45 900 puntos, 0 distintos; `seleccion.py` 28/28; sintaxis (tree-sitter); instalador simulado 11/11; `ver_mesa.js`, «Todo bien» |
| 11/12/2026 | 0.39 | El lienzo por capas, el de siempre: `MesaLectura.lienzoPorCapas` (en `mesaReiniciar`, sin `lienzo`, por capas); `mesa.js`, `tcee.mesaLienzo` sin guardar vale `capas`; Ajustes › Mesa › Lienzo, «Por capas» y «El de antes (de reserva)»; las líneas `motor de la Mesa` y `lectura lienzo`. Pruebas: T = 1394 | Nube: sintaxis (tree-sitter); instalador simulado 11/11; `ver_mesa.js`, «Todo bien» |
| 11/12/2026 | 0.38 | Lienzo por capas: los trozos (`VistaPagina.esTrozo`, `ClaveVistaTrozo`, `sitioTrozo`, `soltarTrozo`) y lo hallado (`VistaHallazgo`, transparente, sin filtros de Core Image; `ClaveHallazgo`, `sitioHallazgo`); `cuentaVistas` con trozos y hallazgos. Medida: `VigiaVueltas` con las vueltas de más de un fotograma (`fotograma`, `lentas`, `partesLentas`, `resumenLentas`), en la línea de la racha, en `ResumenRacha`, en `MedidaFase`/`ResultadoPrueba` y en `prueba_fija.py`. Ajustes › Mesa: fuera «aún sin trozos ni resaltado». Pruebas: T = 1393 | Nube: sintaxis (tree-sitter); instalador simulado 11/11; `ver_mesa.js` |
| 11/12/2026 | 0.37 | Lienzo por capas: `Visor/LienzoCapas.swift` (`LienzoCapas`, `VistaPagina`); `LienzoLectura` sin `final`, `VistaLectura.porCapas` y `movido` → `actualizar`; `MesaLectura.ponerLienzo`; `mesaReiniciar {motor, lienzo}` y la línea `motor de la Mesa`; Ajustes › Mesa › Lienzo (`mesa.js`, `tcee.mesaLienzo`); la prueba fija, con los dos lienzos (`empezarPruebaFija`; JSON `…-ahora|capas.json`). Pruebas: T = 1391 | Nube: sintaxis (tree-sitter); instalador simulado 11/11; `ver_mesa.js`, «Todo bien» |
| 11/12/2026 | 0.36.2 | `MesaLectura.mejorQueCabe` y `encogerMaximo` (en `claveMostrada`; `sinNada` con lo que se puede pintar); prueba fija: `encajar`, `describir`, la línea de las pantallas y de dónde quedó el panel (y recolocarlo), `ancho`, `alto` y `cambioPantalla` en el resultado. Pruebas: T = 1390 | Nube: sintaxis (tree-sitter); instalador simulado 11/11 |
| 11/12/2026 | 0.36.1 | Prueba fija: el panel, creado ya en la pantalla más nítida (`elegirPantalla`, `pantallaDePrueba`); la escala y el nombre de la pantalla, medidos al empezar los pasos (`nombrePantalla`); 7 s de calentar antes de medir (fase `calentar`, sin medir); la app la lanza a los 15 s. `prueba_fija.py` enseña el nombre de la pantalla. Pruebas: T = 1388 | Nube: sintaxis (tree-sitter); instalador simulado 11/11 |
| 11/12/2026 | 0.36 | Fuera R1 con lo retenido (`CupoImagenes.ajustar`, `ajustarCupo`, `repartoAdelanto`, las cuentas de sacadas y sin adelanto); se quedan el recorte y la medida de lo retenido (`anotarRetenido`). Prueba fija: `Visor/PruebaFija.swift` (`PlanPrueba`, `MedidaFase`, `ResultadoPrueba`, `PruebaFija`), en `MesaLectura` `ResumenRacha`, `alCerrarRacha`, `alAcabarPreparacion`, `retirar` y `memoriaParaPrueba`, `VigiaVueltas.desinstalar`; en `TCEE.swift`, Pruebas › Prueba fija del visor y la prueba sola tras instalar; el instalador deja la marca (paso 5); `scripts/visor/prueba_fija.py`. Pruebas: T = 1387 | Nube: sintaxis (tree-sitter); instalador simulado 11/11 (y detecta la marca sin crear o creada sin hacer falta); `prueba_fija.py` con resultados de mentira |
| 11/12/2026 | 0.35 | R1 con lo retenido: `CupoImagenes.ajustar`, `fueraDelCupo`, `ajustarCupo` (en `llego`), `repartoAdelanto` (en `pedirDibujos`) y `lineaRetenido`; recorte de las imágenes no exactas: `LienzoLectura.recorte` + `CGImage.cropping` en `draw` (`pintado`: la zona dentro del recorte del contexto), `MedidaNitidez.usados` y `Vuelta.pixelesUsados`. Pruebas: 3 más (T = 1384) | Nube: sintaxis (tree-sitter) |
| 11/12/2026 | 0.34 | `LienzoLectura.suavizado`: ninguno si es exacta, bajo al encoger, alto al agrandar (antes, alto siempre que no fuera exacta); `MedidaNitidez.encogida` y `VigiaVueltas.Vuelta.suavizadoBajo` (`con suavizado bajo S` en la línea de la vuelta larga); fuera `lineaPreparado`. Pruebas: 1 más (T = 1381) | Nube: sintaxis (tree-sitter) |
| 11/12/2026 | 0.33 | Fuera las letras más negras (`Grises`, `grises:`, `letrasNegras`, Ajustes › Mesa › Letras, `letras` en `mesaReiniciar`; `mesa.js` como en la 0.31) y una sola carpeta de pequeñas (`borrarOtrasVariantes` borra la de las negras). Medida de prueba: `VigiaVueltas` (Medidas.swift) con la línea `lectura vuelta larga` y su resumen en la racha; en la racha y en `memoria desglose`, `lienzo preparado` e `imágenes del motor vivas fuera del cupo` (`CupoImagenes.suma`, `delDiscoEnCupo`); `MedidaNitidez` con el tamaño de la imagen. Pruebas: T = 1380 | Nube: sintaxis (tree-sitter); `ver_mesa.js`, «Todo bien»; instalador simulado 10/10 |
| 11/12/2026 | 0.32 | Libros en disco (`LibrosEnDisco.swift`: huella, pequeñas en JPEG, texto, los tres últimos) y preparación en los ratos libres (`MesaLectura`); letras más negras (`Grises`, γ 1,5) con Ajustes › Mesa › Letras (`mesaReiniciar {motor, letras}`); fuera la medida del instalador (paso 2c). Pruebas: 8 más (T = 1374) | Nube: sintaxis (tree-sitter); γ y SHA-256 de «abc» con Python; `ver_mesa.js`, «Todo bien»; instalador simulado 10/10 |
| 10/12/2026 | 0.31 | La app arranca con `MallocSpaceEfficient=1` (Info.plist, `LSEnvironment`); `Medidas.lineaMalloc` y su línea en `mesa.log` al crearse MesaMac. Pruebas: 1 más (T = 1366) | Nube: sintaxis (tree-sitter); Info.plist válido (plistlib); instalador simulado 12/12 (y detecta el ajuste a «0»). Mac (22:20): 1366/1366; arrancó con el ajuste; probada 22:22–22:24: huella al minuto 352 MB (meta ≤ 500, cumplida), 0 atascos; «Todo aparentemente igual» |
| 10/12/2026 | 0.30 | Páginas en blanco: una sola buena en camino a la vez (`buenasEnVueloMaximo`, `siguienteParaPedir`, `esVersionPequena`; `ColaDibujos.siguiente(sobra:vale:)`) y `pantallasLejos` 6. Memoria apartada: `Pruebas/MedidaApartada.swift` (`--apartada`) y el paso 2c del instalador (tres medidas). Pruebas: 3 más (T = 1365) | Nube: sintaxis (tree-sitter); instalador simulado 12/12 (y detecta una medida sin su ajuste). Mac (17:49): 1365/1365; memoria apartada 37 / 25 / 5 MB (como viene / `MallocLargeCache=0` / `MallocSpaceEfficient=1`); probada 17:51–17:53: [Probable] un 30–60 % menos de páginas en blanco en tres de cuatro rachas; «Se ven páginas en blanco» |
| 10/12/2026 | 0.29 | La búsqueda en el visor propio: `buscar(_:listo:)` por tandas en la cola del motor, `siguienteHallado`, lo hallado en el lienzo (`hallazgosDe`), R7 (`Pestana.plegados`, `texto T KB` en la línea `memoria`); `Busqueda.buscar(_:en:plegado:)` y `cuenta`; el puente contesta `mesaBuscar` al acabar; mesa.js, «Buscando…». Pruebas: 5 más (T = 1362) | Nube: sintaxis (tree-sitter); `ver_mesa.js`; el port de Python sobre De Grauwe. Mac (17:18): 1362/1362; probada 17:19–17:22: «inflation», 364 en 1,4 s (la segunda vez, 0,29 s); «Mundell», 17 en 73 ms; un atasco de 272 ms al acabar la primera |
| 10/12/2026 | 0.28.2 | Al pulsar una miniatura a medias, el panel se mueve lo justo para enseñarla entera: `VistaMiniaturas.mostrarEntera` y `origenParaVerEntera`, desde `elegirMiniatura`. Pruebas: 2 más (T = 1357) | Nube: sintaxis (tree-sitter). Mac (17:05): 1357/1357; probada 17:06–17:07: «Todo perfecto» |
| 10/12/2026 | 0.28.1 | La miniatura que se lee, en medio del panel: `VistaMiniaturas.centrar` y `origenCentrado` (sustituyen a `asegurarVisible`); `irDesdeMiniatura` en MesaLectura (al pulsar una, el panel no se mueve). Pruebas: 2 más (T = 1355) | Nube: sintaxis (tree-sitter). Mac (16:59): 1355/1355; probada 16:59–17:01: funciona y se ve natural; al pulsar una miniatura que se ve a medias, queda a medias |
| 10/12/2026 | 0.28 | Miniaturas: `Visor/Miniaturas.swift` (nuevo: `DisposicionMiniaturas`, `LienzoMiniaturas`, `VistaMiniaturas`); en MesaLectura, `miniaturas`, `colocarMiniaturas` (lado del marco), `claveMiniatura`, `imagenMiniatura`, `elegirMiniatura`, `ordenDibujos(miniaturas:)`; R1 sin tirar la pequeña (`sobranAlLlegar`, `escalaPequenaDe`; fuera `pequenasPedidas`). TCEE.swift, el fondo; mesa.js y `ver_mesa.js`. Pruebas: 7 más (T = 1353) | Nube: sintaxis (tree-sitter); `ver_mesa.js`, todo bien. Mac (16:46): 1353/1353; probada 16:47–16:51: el panel sigue a la página y los clics van; la marcada no queda en medio (§9) |
| 10/12/2026 | 0.27 | Trozos: `Visor/Trozos.swift` (nuevo), `DocumentoPDFium.imagen(pagina:escala:trozo:)`, `escalaPantalla`/`trozosVisibles`/`trozosPara` (MesaLectura), `LienzoLectura.trozosDe`; `claveMostrada` sin trozos. Pequeñas por delante: `pantallasLejos`, `direccion`, `ordenDibujos(lejos:trozos:)`. Racha: `trozos T`. Pruebas: 6 más (T = 1346) | Nube: sintaxis (tree-sitter); trozos comparados con pypdfium2 (§9). Mac (16:00): 1346/1346; probada 16:01–16:06: trozos bien; a 24 páginas/s, un 60 % menos de páginas en blanco por página; atascos al alejar el zoom desde 8 (§9) |
| 10/12/2026 | 0.26 | Versión pequeña primero: `ladoPequeno`, `escalaPequena`, `clavePequena`, `ordenDibujos`, `despachar` y `pequenasPedidas` (MesaLectura), `ColaDibujos` (Cupo.swift), `alPintarEnBlanco` (Lectura.swift) y las cuentas nuevas de la racha. Pruebas: 3 más (T = 1340) | Nube: sintaxis (tree-sitter). Mac (15:35): 1340/1340; probada 15:36–15:39: a 9 páginas/s casi sin páginas en blanco; a 30, aún muchas; 0 atascos (§9) |
| 10/12/2026 | 0.25 | `VigiaAtascos` (Medidas.swift) en las rachas de los dos visores: `MesaMac` (TCEE.swift) y, en el propio, `anotarRacha`/`cerrarRacha`/`lineaRacha` (MesaLectura) y `LienzoLectura.alPintar`. Pruebas: 4 más (T = 1337) | Nube: sintaxis (tree-sitter). Mac (12:03): 1337/1337; probada 12:05–12:07: el propio, 0 atascos bajando 137 páginas en 4,8 s; Apple, 1 bajando 131 en 11,9 s (§9) |
| 10/12/2026 | 0.24 | `MemoriaPagina` (`mmap`/`munmap`) para las imágenes de página: `imagen(pagina:escala:)` y el `releaseData` de `imagen(sinCopia:)`; `Medidas.desglose(paginas:)`, `Desglose.paginas`/`enUso` y `memoria desglose` con «en uso = malloc + páginas». Pruebas: 5 más (T = 1333) | Nube: sintaxis (tree-sitter). Mac (11:39): 1333/1333; probada 11:40–11:45: las páginas devuelven su memoria en el acto; queda un apartado de ~180 MB que es memoria de trabajo de PDFium (§9) |
| 10/12/2026 | 0.23.1 | Posición a lo ancho de cada pestaña: `Pestana.centroX`, `VistaLectura.irA(y:centroX:)` y `origenX`. Pruebas: 2 más (T = 1328) | Nube: sintaxis (tree-sitter). Mac (11:08): 1328/1328; probada 11:09–11:11: funciona (usuario); lo soltado, unas veces vuelve en el acto y otras no (§9) |
| 10/12/2026 | 0.23 | R4: `escucharAvisos` y `avisoMemoria` en `MesaLectura`; menú Pruebas en `TCEE.swift` (⌃⌥⌘M, ⌃⌥⇧⌘M). Sin pruebas nuevas (T = 1326) | Nube: sintaxis (tree-sitter). Mac (10:55): 1326/1326; hace lo que debe, pero la huella solo bajó con el primer aviso: la vista retiene lo dibujado y lo soltado se queda en el asignador (§9, «R4: resultado de la 0.23») |
| 10/12/2026 | 0.22.2 | `VistaLectura.renovarLienzo()`; `MesaLectura.vaciar` lo llama si la pestaña es la actual (Mesa oculta) y `volverA` coloca el lienzo nuevo (`lienzoRenovado`). Sin pruebas nuevas (T = 1326) | Nube: sintaxis (tree-sitter). Mac (10:40): 1326/1326; funciona: tras vaciar con la Mesa oculta, 0 imágenes vivas (antes 6) y en uso 12 MB (antes 76) (§9, «Lienzo nuevo: resultado de la 0.22.2») |
| 10/12/2026 | 0.22.1 | Solo medida: `ImagenesVivas` (Motor.swift) y `imágenes vivas N (X MB), en el cupo C` en `memoria desglose`. Pruebas: 1 más (T = 1326) | Nube: sintaxis (tree-sitter). Mac (10:27): 1326/1326; la vista retiene las imágenes que dibujó hasta redibujarse entera (6 tras vaciar con la Mesa oculta; 5 un minuto después de volver; 0 al cambiar de documento: §9) |
| 10/12/2026 | 0.22 | R3: `Visor/Vaciado.swift` (`VaciadoPestanas`, `FotoPestana`); en `MesaLectura`, pestaña a la vista, foto, vaciar, reabrir (con el fichero cambiado, el nuevo), generación de cada pestaña y `vaciadas` en la línea `memoria`. Espera de prueba, 5 s. Pruebas: 29 más (T = 1325) | Nube: sintaxis (tree-sitter). Mac (10:05): 1325/1325; R3 funciona (vacía a los 5 s; al volver, reabierta en 5–45 ms y nítida en 19–71 ms); la pestaña actual vaciada con la Mesa oculta deja ~125 MB sin soltar (§9, «R3: resultado de la 0.22») |
| 9/12/2026 | 0.21 | Una reserva de memoria por página: `MotorPDFium.imagen(sinCopia:)` y `imagen(pagina:escala:)` sin `[UInt8]` ni copia; meta de memoria nueva (§9). Pruebas: 3 más (T = 1296) | Nube: sintaxis (tree-sitter). Mac (20:25): 1296/1296; lectura más alta 776 → 487 MB, con imágenes un tercio más pequeñas; al soltarlo todo 343 → 96 MB (§9, «Memoria: resultado de la 0.21») |
| 9/12/2026 | 0.20 | Medir la memoria: `Medidas.desglose()` y la línea `memoria desglose` (malloc en uso y retenida, fuera de malloc, resto), imágenes llegadas y en camino, `Alivio.disponible`, dos líneas periódicas más con todo quieto. Pruebas: 4 más (T = 1293) | Nube: sintaxis (tree-sitter). Mac (16:05): 1293/1293; diagnóstico: lo que sobra es memoria soltada que malloc guarda; en uso, como mucho 415 MB |
| 9/12/2026 | 0.19.3 | Pellizco: durante el gesto, las páginas visibles se piden al zoom del momento como mucho cada 0,15 s (`pedirDuranteElPellizco`); Q en la línea `nitidez`. Sin pruebas nuevas (T = 1289) | Nube: sintaxis (tree-sitter). Mac (15:10): 1289/1289; «Todo perfecto»; 15 y 8 peticiones durante los pellizcos |
| 9/12/2026 | 0.19.2 | Nitidez corregida: el encaje y la escala, con la transformación entera del contexto (`convertToDeviceSpace`, `userSpaceToDeviceSpaceTransform`); la línea `nitidez` dice también lo que enseña `ctm`. `scripts/visor/nitidez_capturas.py`. Pruebas: 2 más (T = 1289) | Nube: sintaxis (tree-sitter), las 2 cuentas nuevas y las capturas de la 0.19.1 medidas con su PDF. Mac (14:56): 1289/1289; capturas idénticas a PDFium solo; el usuario nota más brusco el paso de un zoom a otro durante el pellizco |
| 9/12/2026 | 0.19.1 | Nitidez (I12): `Encaje`; lo desplazado, la vista y cada página en píxeles enteros; la imagen buena píxel a píxel, sin suavizar; `shouldInterpolate: true` en las imágenes del motor; reencajar tras el zoom y al cambiar de pantalla; línea `nitidez` (de prueba). Pruebas: 16 más (T = 1287) | Nube: sintaxis (tree-sitter) y las 15 cuentas de `probarEncaje` repetidas en Python. Mac (14:38): 1287/1287, corpus 3190/3190; no actuó (`ctm` daba 1: §11), corregida en la 0.19.2 |
| 9/12/2026 | 0.19 | F2, primera parte: visor de lectura con PDFium detrás de Ajustes › Mesa (`MesaLectura`, `VistaLectura`, `CupoImagenes`, `DisposicionPaginas`); en el motor, R2 y R5, `tamanos()` e `imagen(pagina:escala:)`; el puente elige el visor en `mesaReiniciar {motor}`. Reglas R1 (sin trozos), R2, R5 y R8 | Nube: sintaxis, instalador simulado 10/10, `ver_mesa.js` todo bien. Mac (13:23): compiló a la primera, 1271/1271, corpus 3190/3190; funciona, algo más borrosa que Apple, pico de memoria 633 MB (§9) |
| 9/12/2026 | — (antes de F2) | Memoria: medida de lo que retiene PDFium con el corpus (`scripts/visor/memoria_pdfium.py`), estudio de otros visores y propuesta (§9, «Memoria»; pestaña «Memoria del visor» del Plan) | Nube: 6 PDF del corpus con la 8193. Pendiente de la decisión del usuario |
| 9/12/2026 | 0.18 | F1, segunda parte: enlaces, índice, `tieneTexto` y búsqueda propia (`Visor/Busqueda.swift`) en `DocumentoPDFium`; `fpdf_doc.h` en el mapa de módulo. Pruebas: `PruebasBusqueda.swift` (25) y 57 más del motor (T = 1199); el corpus compara índice, enlaces y búsquedas. La línea `pdfium` cuenta índice y enlaces | Nube: sintaxis, instalador simulado 10/10, `seleccion.py` 23/23, casos regenerados (`casos_motor.py`, `casos_corpus.py`) y la búsqueda de Python contra los casos hechos a mano. Mac (9/12, 10:45): compiló a la primera, 1199/1199, corpus 3190/3190 (0,7 s); índice igual que PDFKit en 4 PDF: puerta 1 superada, F1 hecha |
| 9/12/2026 | 0.17 | F1, primera parte: `DocumentoPDFium` (documentos que duran, en la cola; tamaños sin cargar la página, geometría, letras con sus marcas, qué letra toca un punto, dibujar, cerrar y cierre al soltar), `TextoPagina`, `LetraPDF`, invariante I9. Pruebas: `PruebasMotor.swift` (210; T = 1117) y `PruebasCorpus.swift` (informa). La línea `pdfium` cuenta generadas y guiones | Nube: sintaxis, instalador simulado 10/10, casos generados con la 8193 (`casos_motor.py`, `casos_corpus.py`: 15 documentos). Mac (9/12, 10:01): compiló a la primera, 1117/1117, corpus 3012/3012 (1,1 s), línea `pdfium` igual que la nube |
| 9/12/2026 | 0.16 | PDFium chromium/8193 enlazado (puerta 0): `pdfium.conf`, `Visor/Motor.swift`, `MesaMac.probarPDFium`, pruebas del motor (47; T = 907), instalador con PDFium y salida sin él, macOS 13. Nube alineada (`pdfium_nube.sh`) | Nube: sintaxis, instalador simulado 10/10 (y 5 mutaciones detectadas), selección 23/23 y coordenadas iguales con la 8193, casos del motor generados con la 8193. Mac (9/12, 09:17): compiló con PDFium, 907/907, línea «pdfium» con dos PDF y su imagen bien: puerta 0 superada |
| 8/12/2026 | — (F0) | Línea base de Apple (§9) y hallazgos de la sesión de la 0.15 (§1, §7, §11). Corpus: `kof-tablas` (15 PDF). Modo de medida apartado | Regla v0 con las tablas 1, 2 y 6 del KOF (fuera de `seleccion.json` hasta decidir qué se espera); 23/23 sin cambios |
| 8/12/2026 | 0.15 | Medidas del visor de Apple en `mesa.log` (`Visor/Medidas.swift`, ganchos en `MesaMac`, `PaginaMedida` en modo de medida); `scripts/visor/medidas_registro.py` | Nube: sintaxis, instalador simulado 4/4, resumen con líneas de ejemplo. Mac: 860/860; la sesión de medida salió entera |
| 8/12/2026 | 0.14 | `Visor/Coordenadas.swift`. `Pruebas/` (842 comprobaciones). El instalador compila `TCEE.swift` + `Visor/*.swift` y pasa las pruebas antes de instalar; si fallan, no instala | Nube: fórmulas iguales a PDFium, sintaxis, instalador simulado 4/4. Mac: 842/842; la Mesa, como en la 0.13 |
| 8/12/2026 | — (F0) | `VISOR.md`, `TERCEROS.md`, corpus de 14 PDF y `seleccion.py` | 23/23, regla v0, PDFium 159.0.8149.0 |

## 13. La app del iPad (desde la 0.58, F6)

**Qué hace (0.58).** En el simulador del iPad, la app abre los PDF de sus Documentos en pestañas: desplazamiento continuo,
zoom (pellizco, doble toque y, con teclado, ⌘+, ⌘− y ⌘0), páginas nítidas a la escala de la pantalla (I12, `Encaje`) y los
trozos del zoom alto, dibujado todo por el motor del núcleo (PDFium), el mismo de la Mesa del Mac. Las reglas de memoria R1–R5,
como en el Mac; desde la 0.59, también R6 y R7, con seleccionar, copiar, los enlaces y buscar, y desde la 0.60, las marcas, con
MuPDF desde sus fuentes (abajo), y desde la 0.60.1, la paleta, las notas, los cuadros de texto y deshacer. Desde la 0.61, el
iPad de verdad (con la cuenta gratuita) y el lápiz, y desde la 0.61.1, los PDF de una carpeta de iCloud. Aún no: la memoria
y los conflictos de iCloud en él (0.62). Las decisiones, en §2 (filas del 23/12/2026, «(0.58)», «(0.59)» y «(0.60)», y del 24/12/2026, «(0.60.1)» y «(0.61)»);
los ficheros, en §3; las trampas del simulador, del iPad de verdad y de PencilKit, en §11.

**Seleccionar, copiar, enlaces y buscar (0.59).** Lo de la Mesa del Mac de F3 (§7) y la búsqueda (0.29), con sus reglas, las
del núcleo, tal cual; lo que en el Mac hace MesaLectura con ellas (estado, gestos, lo que se pide al motor) lo hace
`MesaTactil`, con sus funciones puras copiadas en `TextoTactil.swift` (comprobadas por `sintaxis_swift.py --ipad`). En
`VistaLecturaTactil` solo se reconocen los gestos y se dice dónde (puntos del lienzo y de la vista); qué hacen, `MesaTactil`:
- Los gestos, en la vista de desplazamiento: un toque (espera a que no sea un doble toque), el doble (espera al triple), el
  triple y mantener pulsado (0,5 s); un delegado del toque se entera de cada dedo al empezar a tocar y se piden ya las letras y
  los enlaces de esa página (`empiezaToque`), así que al reconocerse el gesto suelen estar.
- Mantener pulsado: la palabra (`Clics.palabra`; en un signo o un blanco, esa letra, y lejos del texto, nada) y, moviendo el
  dedo, por palabras (`Clics.extremos`), desplazando al llegar al borde con `AlBorde` (un reloj de 60 Hz, como en el Mac). En un
  enlace a otra página del documento, en vez de seleccionar, su vista previa (`DocumentoPDFium.recorte` de
  `Enlaces.franjaPrevia`), que se queda al soltar hasta otro toque; un toque en ella lleva al destino.
- El doble toque, la palabra; fuera del texto (la letra «más cercana» o ninguna, o fuera de las páginas), el zoom de la 0.58
  (`zoomPorDobleToque`); si las letras de la página aún no han llegado, se decide al llegar. El triple, el párrafo
  (`Clics.parrafo`).
- Las asas (`AsaTactil`, encima de la vista de desplazamiento, con su arrastre): la del principio en el borde izquierdo del
  primer recuadro de lo seleccionado; la del final, en el derecho del último (`TextoTactil.lineaAsa`). Al arrastrar una, el otro
  extremo es el ancla y el dedo lleva el suyo, por letras, con la regla de columnas (`Seleccion.franja`); el punto del texto que
  lleva va un poco hacia dentro de lo seleccionado (`puntoDeAsa`), para que no crezca una letra al empezar.
- Al acabar cada gesto, el registro (`lectura seleccionar`), las asas y el menú de edición (`UIEditMenuInteraction`, con solo
  «Copiar», apuntando a lo seleccionado que se ve); desplazar lo quita; un toque en lo seleccionado lo saca o lo quita; fuera de
  ello, quita lo seleccionado (y no hace más). Esc, también.
- Lo pintado, como en el Mac (`Seleccion.pagina` con la franja y sin las cabeceras ni los pies entre páginas, `Repetidos`):
  `RecuadroTactil` en dos capas del lienzo, siempre encima de las páginas (las vistas de página nuevas van debajo de ellas), con
  los colores del Mac. R6: `LetrasRecientes` de 10 páginas, en total, con los bordes (`pedirBordes`, 200 páginas) y los enlaces
  (200) de las páginas tocadas; fuera al cerrar o vaciar la pestaña y, con un aviso grave de memoria (R4), los de las demás.
- Copiar (el menú, o ⌘C por Edición › Copiar del sistema: `copy(_:)` en PantallaPrincipal): `TextoTactil.textoDeSeleccion` en
  la cola del motor (Copiar, Repetidos y Notas, como en el Mac) y `UIPasteboard.general`; al registro, `Copiar.linea`.
- Los enlaces: un toque en uno interno salta a su sitio (`Enlaces.altura`, con el margen del Mac) y guarda de dónde se salía
  (`HistorialSaltos` en la pestaña); «Volver a la página N», abajo a la izquierda, mientras haya adónde volver; ⌘[ y ⌘], ⌃⌘← y
  ⌃⌘→. Si los enlaces de la página no han llegado, el toque espera hasta 1,5 s. Una web (`http`, `https`): un aviso con la
  dirección, Cancelar o Abrir en Safari (`UIApplication.open`); un fichero, un aviso de que en el iPad no se puede; correo,
  teléfono y lo demás, nada (`EnlacePDF.seSigue`).
- Buscar: la lupa de la barra o ⌘F (`find(_:)`) abre `BarraBusquedaTactil` debajo de la barra de pestañas (la lectura, debajo);
  busca a los 0,35 s de dejar de escribir y con Intro (si es lo mismo, el siguiente); ⌘G y ⇧⌘G, el siguiente y el anterior. En
  `MesaTactil`, como en el Mac: por tandas de 4 páginas en la cola del motor, hasta 10 000, con R7 (`PestanaTactil.plegados`:
  de las páginas ya recorridas, solo se cargan las que tienen lo buscado); lo hallado, resaltado; se va al primero desde la
  página que se lee. Cambiar de pestaña lo deja y, con la barra abierta, se busca en la nueva; la lista de documentos la cierra.
- En el registro, solo cuentas y tiempos: ni lo copiado ni lo buscado (de esto, cuántas letras tiene).

**Las marcas (0.60).** Lo de la Mesa del Mac de F4 que trae la 0.60 (§7b: 0.48–0.50), con las reglas del núcleo tal cual
(`Marcas`, `DiarioMarcas`, `ColorMarca` y, en el motor, `AnotacionesPDFium` y `PintorMarcas`); lo de MesaLectura, en
`MesaTactil`, y lo puro, en `MarcasTactil.swift`:
- Leer: al abrir una pestaña (y tras guardar), sus marcas, por tandas de 16 páginas en la cola del motor
  (`MotorPDFium.leerMarcas`, que abre y cierra el PDF aparte), esperando si hay imágenes en camino o se pellizca; juntas por su
  id (`Marcas.juntar`), con el diario encima (`Marcas.aplicar`) y la geometría de las páginas que tienen alguna. Las pinta el
  motor desde la 0.58 (I13), como en el Mac.
- Hacer: con algo seleccionado, el menú de edición (`MarcasTactil.menuSeleccion`): Copiar, Resaltar, Subrayar y Tachar. Los
  renglones, los de copiar (`TextoTactil.textoDeSeleccion`, en el espacio del PDF; un resaltado, en franjas), en una marca nueva
  con el id de mesa.js (`tcee-<ms en base 36>-<n>`) y el color del pincel (el último elegido, en `UserDefaults`; tachar,
  siempre rojo). Lo seleccionado, fuera.
- Elegir: un toque sin enlace debajo (los enlaces, antes, como en el Mac) elige la marca de debajo (`Marcas.enPunto`, con 4
  puntos de holgura), con su contorno (1,5 puntos de la pantalla con cualquier zoom, el azul de las selecciones) y su menú
  (`MarcasTactil.menu`); otro toque en ella saca o quita el menú; uno fuera, o empezar a seleccionar, la suelta.
- Su menú: Color (un submenú con los cuatro del pincel, el suyo marcado; resaltados y subrayados), Comentar… o Comentario… (la
  hoja `ComentarioTactil`; de una nota, su texto) y Borrar (una nueva sale del diario; una del fichero queda borrada en él,
  hasta guardar). Mensajes para un agente, cuadros de texto y marcas de otros tipos: solo Borrar. Las que tienen comentario
  llevan la señal del Mac (un punto de su color al final). Tras borrar, el aviso «Marca borrada» (deshacer, en la 0.60.1).
- Pintar: cada cambio va al diario de la pestaña, y el diario, al motor (`ponerDiario`, con las páginas que hay que volver a
  preparar); si cambia el dibujo, esas páginas suben de versión (`PestanaTactil.versionMarcas`: una imagen pedida antes no
  vale y se pide otra vez), salen del cupo y, mientras llega lo nuevo, se ve la imagen de antes (como la foto de R3). Un
  documento reabierto (R3, o tras guardar) recibe el diario antes de dibujar nada.
- Guardar (`MesaTactil.guardar`): solo, al pasar a otra pestaña, al volver a la lista, al cerrarla (si no se puede, se pregunta:
  «Cerrar sin guardar» o «Dejarla abierta») y al pasar la app al fondo (todas, con `beginBackgroundTask`); con ⌘S, ya, con un
  aviso. El encargo sale del diario (`MarcasTactil.encargo`, como `guardar` de mesa.js) y lo hace `GuardadoTactil` en su cola:
  copia el PDF a la carpeta de sustituir del mismo disco, `tcee_guardar` en la copia y, si sale bien y la copia parece entera,
  `replaceItemAt`. Después, como `pasarA` en el Mac: lo guardado pasa al fichero (`DiarioMarcas.trasGuardar`: lo cambiado
  mientras, sigue sin guardar), la huella es la nueva, el documento se abre otra vez del fichero (lo que se ve no cambia) y las
  marcas se vuelven a leer; si se guardó mientras se reabría (R3), se reabre otra vez. Si cambió algo mientras y se pidió
  guardar, otra vez. La pestaña lleva « •» mientras tenga algo sin guardar. Sin MuPDF, un aviso, una vez por pestaña.
- Registro: `lectura marcas` (cuántas de cada tipo), `marcar`, `marca elegida`, `marca cambiada` (cuántos cambios sin guardar
  de cada clase), `guardar` (puestas, quitadas, al final o entero, el tiempo o el código del fallo) y `cerrar` sin guardar;
  nunca su texto ni sus comentarios.

**La paleta, las notas, los cuadros de texto y deshacer (0.60.1).** Lo que faltaba de la Mesa del Mac de F4 (§7b: 0.51–0.52),
con las reglas de mesa.js copiadas en `HerramientasTactil` y `MarcasTactil` (MarcasTactil.swift) y lo de MesaLectura y
mesa.js, en `MesaTactil`:
- La paleta (`PaletaTactil`, encima de la lectura, a la derecha y en el medio hasta que se mueva por su asa; se recuerda
  dónde se dejó, en partes del sitio que hay, en `UserDefaults`): Seleccionar, Comentario, Resaltador y Texto (los símbolos y
  la ayuda de BotonesMesa), y debajo, deshacer y rehacer, apagados sin nada que hacer. Como en el Mac: la elegida, en el
  acento; la pulsada otra vez vuelve a Seleccionar, salvo el Resaltador, que abre su menú (los cuatro colores en fila y
  Resaltar, Subrayar y Tachar; mantenerlo pulsado, también); el Resaltador lleva el icono de su modo y una rayita de su color
  (tachar, siempre rojo). El modo y el color se recuerdan; la herramienta, no. Al elegir una, su ayuda en el aviso de abajo.
- La herramienta primero: con el Resaltador o el Comentario (`HerramientasTactil.conPincel`), la vista de desplazamiento pide
  dos dedos y un dedo es el pincel (`UIPanGestureRecognizer` de un dedo): selecciona por letras desde donde empezó, con el
  desplazamiento al borde de la 0.59, y al soltarlo se aplica la herramienta (`aplicarHerramienta`, como alSeleccionar de
  mesa.js): el Resaltador resalta, subraya o tacha; el Comentario resalta con el color del pincel y abre la ventanita
  («Nuevo comentario»; cancelarla, o dejarla vacía, lo quita). Lo mismo con cualquier otro modo de seleccionar (el doble y el
  triple toque, mantener pulsado) y con lo que ya estaba seleccionado al elegir la herramienta. Con Seleccionar y el Texto,
  lo seleccionado saca el menú de edición, como en la 0.60.
- Un toque fuera de las marcas (y sin enlace): con el Comentario, una nota nueva (`MarcasTactil.nuevaNota`: 20 × 20, el color
  del pincel, la esquina de arriba a la izquierda donde se tocó) y su ventanita («Nueva nota»; cancelarla, o dejarla vacía, la
  quita); con el Texto, un cuadro de texto nuevo. Con el Comentario, un toque en una nota o en una de renglones abre su
  comentario; con el Texto, uno en un cuadro escribe en él. Comentario y Texto vuelven a Seleccionar tras usarlos
  (`trasUsar`); el Resaltador se queda. Esc, sin nada seleccionado, vuelve a Seleccionar.
- El doble toque en una marca la abre (abrirMarca de mesa.js): en un cuadro de texto, escribir; en una nota o una de
  renglones, su comentario. Fuera de las marcas, como en la 0.59 (la palabra o el zoom).
- Escribir (`EditorTextoTactil`, encima de la vista de desplazamiento, debajo de la paleta): el texto con la letra del cuadro
  (Helvetica de su tamaño por el zoom), sin fondo y con el filo discontinuo del acento, donde quedará y del tamaño que tendrá
  (`CajaTexto.caja`, lo mismo que al acabar; vacío, lo que ocupa «Introduce el texto aquí»); la barrita del Mac encima (o
  debajo, si no cabe): A− y A+ (los tamaños de mesa.js, el último recordado), el tamaño, la papelera y «Listo». Se acaba
  con Listo, tocando fuera, con Esc o con ⌘↩ (`terminarTexto`): un cuadro nuevo, el de antes cambiado o, vacío, borrado. El
  cuadro que se cambia no se pinta mientras (`DiarioMarcas.ocultas`, como mesaOcultarMarca). Un cuadro ensanchado conserva
  su ancho al escribir en él (`anchoFijo`: si no es el que daría su texto). Si el teclado de la pantalla lo tapa, la página
  sube (keyboardWillChangeFrame). Lo escrito no va a ningún sitio hasta acabar.
- Mover y ensanchar: una nota o un cuadro elegidos se arrastran con un dedo que empiece en ellos (con 12 puntos de la
  pantalla de holgura), y un cuadro se ensancha por su asa (un adorno más, `.asa`, de 12 × 18 puntos de la pantalla en su
  borde derecho, que toca un dedo de 44). Lo decide un `UIPanGestureRecognizer` antes que todos (la vista de desplazamiento
  y el pincel esperan a que falle; mantener pulsado no empieza encima de lo elegido). Lo movido pasa al espacio del PDF con
  el giro de la página y no sale de ella (`CajaTexto.movida` y `ensanchada`, del núcleo); mientras, la marca no se pinta en
  la página y se ve su imagen (`MesaTactil.imagen`, con `PintorMarcas.dibujar`, como VistaMarcaMovida), que se queda un
  momento al soltar, hasta que llega la página con ella. Sigue elegida, como en Acrobat. Las de otros programas también.
- Deshacer y rehacer: cada pestaña lleva su `UndoManager` (500 pasos), con cada cambio de una marca (hacerla, cambiar su
  color o su comentario, moverla, ensancharla, escribir en ella, borrarla) y cómo estaba antes y después
  (`apuntarPaso`, como d.historial de mesa.js, con sus nombres: «Resaltar», «Nueva nota», «Mover el cuadro»…). Al deshacer
  (`ponerPaso`), la marca queda como estaba (`ponerEstado`): justo como en el fichero, sale del diario (`comoEnFichero`, con
  lo que redondea guardar y leer otra vez); una del fichero que solo cambia su comentario, solo eso; una de otro programa
  que ya no está en el fichero, no se puede (se dice y el paso se va); las demás, al diario. UndoManager pone el contrario
  para rehacer. Lo cambiado, a la vista, con su contorno 1,5 s (`destacar`). Sigue tras guardar; se va al cerrar la pestaña.
  iPadOS lo encuentra por la cadena de respuesta (`PantallaPrincipal.undoManager`): ⌘Z, ⇧⌘Z, el menú Edición y los gestos
  de tres dedos; la paleta, igual. Escribiendo en un cuadro, otro historial (`deshacerEscritura`), y con una ventanita
  encima, otro (`deshacerAparte`): ⌘Z deshace lo escrito. Guardando o arrastrando, ninguno.
- Registro: `lectura herramienta`, `nota nueva`, `escribir`, `marca movida`, `deshacer`, `rehacer` y `marca otra vez como en
  el fichero`; nunca lo escrito ni los comentarios.

**El lápiz (0.61).** Escribir a mano con el Apple Pencil en la página, como en Acrobat y en GoodNotes, con lo de PencilKit
solo para recoger los trazos y las marcas de siempre para todo lo demás (`LapizTactil.swift`; lo de MesaLectura, en
`MesaTactil`):
- La herramienta Lápiz (`HerramientasTactil`: «lapiz», debajo del Texto, con `pencil.tip`): como el Resaltador, una rayita de
  su color y su menú, que se abre al pulsarla otra vez o mantenerla (`PaletaTactil.menuLapiz`): los colores de la tinta en fila
  (negro, la tinta de la Mesa, `ColorMarca.tinta`; azul, rojo y verde, los de las rayas) y los grosores (fino 1,5, medio 2,5 y
  grueso 4 puntos del PDF). Se recuerdan el color y el grosor; no vuelve a Seleccionar tras usarla (`trasUsar`). Esc la suelta.
- Con ella, el Pencil escribe y los dedos desplazan, amplían y eligen: un `PKCanvasView` transparente (`CapaLapiz`), dentro del
  lienzo (así el zoom lo escala con las páginas y los dedos siguen siendo de la vista de desplazamiento), sobre lo que se ve y
  un cuarto más por lado; se recoloca al desplazarse solo si lo que se ve sale de él (redimensionarlo cuesta) y nunca mientras
  se escribe (desde que empieza un trazo hasta que llega al dibujo: `CapaLapiz.escribiendo`, que se suelta solo al segundo si no
  llega), sin márgenes automáticos (`contentInsetAdjustmentBehavior = .never`) ni «subir arriba» (`scrollsToTop`). Con menos
  de 0,3 de zoom no se pone (las páginas, diminutas, y el lienzo de PencilKit, enorme) y se dice una vez. `drawingPolicy =
  .pencilOnly`; los gestos de la lectura (los toques, mantener pulsado, mover, el pincel, y el
  desplazamiento y el pellizco de la vista de desplazamiento) dejan de ver el Pencil (`allowedTouchTypes` sin `.pencil`),
  como hacen las apps de dibujo de Apple. La tinta, `PKInkingTool(.monoline)`: grosor fijo, como quedará. PencilKit no apunta
  nada en el historial de la pestaña (`CapaLapiz.undoManager` es nil: desharía su dibujo, no la marca). En el simulador no hay
  Pencil (§11): escribe el ratón (`.anyInput`), los gestos de la lectura se apagan y la página se desplaza con dos dedos del
  trackpad.
- Cada trazo, al levantar la punta (`canvasViewDrawingDidChange`): sus puntos (`interpolatedPoints`, uno cada 1,5 puntos de la
  pantalla: con mucho zoom, la letra pequeña sigue redonda; como mucho 10 000), al lienzo de la lectura (`convert`) y de allí
  al espacio del PDF de la página donde empezó (`Seleccion.paginaCercana` y `aPDF`, con su giro), y el lienzo de PencilKit, vacío. Si aún no se sabe la geometría de
  la página, se pide al motor y el trazo espera (con el Lápiz puesto, la de las páginas que se ven se pide antes).
- La marca: `tipo` «trazo», clase Ink, con un recuadro que encierra sus trazos (para elegirla y para su contorno). Los trazos
  seguidos (menos de 2 s entre uno y otro, en la misma página, con el mismo color y grosor, sin pasar de 10 000 puntos y con
  la marca como la dejó el de antes) van en la misma, como en Acrobat; si no, una nueva. Sus puntos no van en `MarcaPDF`: en
  su `texto` va la versión de sus trazos, una clave de la pestaña (`PestanaTactil.versionesTrazo`, que no cambian nunca: cada
  trazo más, otra versión), y así el diario, el historial y `mismoDibujo` valen tal cual. Cada trazo es un paso del
  historial, «Escribir a mano»; elegida, su menú solo tiene Borrar.
- Pintar: la Mesa pinta lo escrito encima de la página (`CapaTrazosTactil`, una capa de forma por trazo, con las puntas y las
  uniones redondas, como lo pinta MuPDF al guardarlo: nítida con cualquier zoom), por encima de las páginas y debajo de lo
  hallado, lo seleccionado y los adornos. Hacer o deshacer un trazo no vuelve a pedir la página (`cambiar`: la imagen no
  cambia), salvo si la marca es del fichero. Lo guardado en esta sesión también lo pinta la Mesa encima
  (`PestanaTactil.trazosGuardados`): la imagen de la página que ya se veía es de antes de guardar; al abrir otra vez el PDF,
  lo pinta PDFium (Ink es «otra» para el núcleo, como cualquier marca a mano de otro programa).
- Guardar: el encargo lleva, para cada «trazo», sus puntos, su grosor y su opacidad (`LapizTactil.paraGuardar`, desde
  `MarcasTactil.encargo` con las versiones de la pestaña) y `guardar.c` hace la anotación Ink (§10b). Deshacer y rehacer tras
  guardar: una versión que es la guardada sale del diario (`ponerEstado`, con `trazosGuardados`); otra, al diario, y el motor
  esconde la del fichero mientras (`MotorPDFium.homogeneizar`: un Ink con un «trazo» en el diario; en el Mac nunca pasa).
- El Pencil (`UIPencilInteraction`, desde iPadOS 17.5): apretar el Pencil Pro (`didReceiveSqueeze`, al acabar) y su doble
  toque (`didReceiveTap`) hacen lo que diga Ajustes › Apple Pencil, como pide Apple: cambiar entre la herramienta actual y la
  anterior (y «… y la goma», que la Mesa no tiene: igual), del Lápiz a la de antes y vuelta; las paletas (de herramientas,
  colores o tinta), la paleta de la Mesa junto a la punta (`PaletaTactil.llevar`, con `hoverPose.location`; sin la punta
  cerca, un saltito donde está); un atajo o nada, nada. La sombra de la punta la pinta PencilKit en su lienzo, como en Notas
  [Probable]; la propia (con el Lápiz y si en Ajustes está la previsualización de la herramienta, `prefersHoverToolPreview`,
  un círculo de su color y su grosor donde caería: `UIHoverGestureRecognizer`, solo con `zOffset` > 0, que el ratón y el
  trackpad dan 0) queda apagada (`VistaLecturaTactil.sombraPropia`) para que no salgan dos; si en el iPad no sale ninguna, se
  enciende.
- Registro: `lectura herramienta: lapiz (color, grosor)`, `lectura lápiz` (cuántos puntos y trazos lleva la marca, nunca
  dónde) y `lectura Pencil (apretar | doble toque)`.
- El giro del Pencil Pro (`rollAngle`) no se usa: la tinta es de grosor fijo y redonda, sin orientación. Tampoco una goma:
  lo escrito se quita deshaciendo o eligiéndolo con el dedo y Borrar (toda la marca).

**Cómo se fabrica y se prueba** (`scripts/instalar_ipad.sh`, tarea *Probar la app en el simulador de iPad*; nunca toca la
app del Mac):
1. Xcode con el SDK del simulador (si `xcode-select` apunta a las herramientas de la línea de órdenes, el Xcode de
   Aplicaciones, solo para la tarea, con `DEVELOPER_DIR`).
2. PDFium para el simulador (`app/ipad/pdfium.conf`: `pdfium-ios-simulator-arm64.tgz`, la chromium/8193 del Mac, 6 987 000
   bytes, con su sha256), en `~/.tcee/pdfium/chromium-8193-ios-simulator-arm64/`. Se descarga solo la primera vez y solo con
   el visto bueno del usuario (§10; se bajó el 23/12/2026); la suma de la biblioteca de dentro se apuntó entonces
   (`biblioteca.sha256`) y, desde la 0.58.1, está fijada en `pdfium.conf`: manda ella, y una biblioteca que no la cumpla se
   saca otra vez del paquete.
   Desde la 0.60, MuPDF para guardar las marcas (§10b): `scripts/instalar_mupdf_ios.sh`; la primera vez, la descarga (61,5 MB)
   y unos minutos de fabricar y probar; las demás, solo `guardar.c` para el simulador. Si dice que no, la app, sin guardar.
3. `swiftc -O -parse-as-library -swift-version 5 -module-name TCEE -target arm64-apple-ios17.0-simulator`, con el núcleo
   (`app/ipad/nucleo.txt`) y `app/ipad/*.swift`, en un solo módulo. Si con PDFium no compila, lo intenta sin él (I8) y el
   error de antes queda en el registro. Desde la 0.60, con `-I app/mac/MuPDF`, `guardar.o`, las dos bibliotecas y `-lc++`; si
   con MuPDF no compila, primero sin él.
4. `TCEE.app`: Info.plist (de `app/ipad/Info.plist`, con la escena), PkgInfo, PDFium y sus licencias (y, desde la 0.60, la de
   MuPDF, `MuPDF/COPYING`), firmado ad hoc.
5. El simulador: el iPad de la otra vez (`~/.tcee/ipad/simulador`) o uno nuevo, «iPad para TCEE»; lo arranca, instala la app,
   copia a sus Documentos cuatro PDF compilados de temas (solo al simulador, nunca a git; desde la 0.60, sin pisar los que la
   app ha cambiado, con marcas guardadas: `Library/tcee-copias.tsv`, en sus datos) y la abre con
   `SIMCTL_CHILD_MallocSpaceEfficient=1`. Si se cae al abrirse, enseña lo que dijo y su informe. El iPad se ve en la app
   Simulator del Xcode que se usa, si la trae (Xcode 26 o anterior), y si no, en Device Hub, con él a la vista (§11; desde la
   0.58.1).
6. Registros: el de la tarea, `app/.ipad.log` (fuera de git); el de la app, `~/.tcee/ipad.log` (solo cuentas y tiempos); lo que
   dijo al abrirse, `~/.tcee/ipad-salida.log`, y al caerse, `~/.tcee/ipad-fallos.log`. Claude los lee por el puente.

**Los PDF de iCloud (0.61.1).** Con la cuenta gratuita, la app no puede tener iCloud propio (sus contenedores); sí lo que
puede cualquier app (`ICloudTactil.swift`):
- La carpeta: la primera fila de la sección de iCloud de la lista abre el selector de carpetas de iPadOS
  (`UIDocumentPickerViewController(forOpeningContentTypes: [.folder])`); de la elegida se guarda el marcador
  (`TCEE.carpetaICloud`, en `UserDefaults`), que vale al abrir la app otra vez. Deslizando esa fila, «Olvidar».
- La lista: sus PDF y los de sus carpetas, leídos coordinados en la cola de iCloud (puede tardar: mientras, «Leyendo la
  carpeta…»), por carpeta y por nombre; los que aún no están en el iPad, con la nube («se descarga al abrirlo»). Se vuelve a
  leer con la lista, al tirar de ella y al llegar a iCloud una copia nueva.
- Abrir (`MesaTactil.abrirICloud`): el PDF se trae, coordinado, a la caché de la app (`Library/Caches/TCEE-iCloud/<ruta>/`;
  si no está en el iPad, iCloud lo descarga antes: la rueda en su fila) y se abre esa copia, con su origen en la pestaña
  (`OrigenICloud`: la carpeta, el fichero de iCloud y adónde se guarda, decidido al abrirlo: él mismo si ya es una copia del
  iPad; si no, «<nombre> (copia iPad).pdf», o «(copia iPad 2)»… si ya hay una).
- Guardar: como siempre, en la copia de la caché (`GuardadoTactil`), y después `llevarAICloud`: esa copia a su sitio en iCloud,
  coordinada, escrita al lado y sustituida de una vez. La primera vez, la pestaña pasa a ser la copia (su título) y se dice
  que el original no se toca. Si no llega, `pendienteICloud`: la pestaña sigue con « •», se intenta otra vez al guardar o al
  dejarla, y al cerrarla se pregunta (como con un fallo al guardar).
- Registro: `icloud lista` (cuántos PDF y cuántos sin descargar), `icloud traer`, `icloud llevar` (en una copia nueva o en la
  suya) y la carpeta elegida u olvidada; nunca los nombres.

**El iPad de verdad (0.61).** La tarea *Instalar la app en el iPad* (`scripts/instalar_ipad_dispositivo.sh`) fabrica la misma
app que el simulador y la pone en el iPad del usuario (iPad Pro M4, iPadOS 26), por cable o por wifi. No toca la app del Mac
ni el simulador.
1. Xcode con el SDK `iphoneos`, `xcodebuild` y `devicectl` (Xcode 15 o posterior). Si `xcode-select` apunta a las
   herramientas de la línea de órdenes, se usa el Xcode de Aplicaciones con `DEVELOPER_DIR`, como el simulador.
2. El iPad, de `xcrun devicectl list devices --json-output` (lo lee el python3 del sistema): el de la otra vez
   (`~/.tcee/ipad/dispositivo`) si está al alcance; si no, el que va por cable. Para, sin fabricar nada, si no hay iPad, si
   no se fía del Mac, si está fuera de alcance o si tiene apagado el Modo de desarrollador, y dice en llano qué hacer. Avisa
   de que, al instalar, la app abierta se cierra: conviene volver antes a la lista, que guarda.
3. PDFium del iPad (`pdfium-ios-device-arm64.tgz`, la chromium/8193, 6 780 270 bytes), en
   `~/.tcee/pdfium/chromium-8193-ios-device-arm64/`. La primera vez dice qué es, de dónde viene y cuánto ocupa, y pregunta
   «¿Lo descargo? Escribe s y pulsa Intro»; sin «s», o sin terminal (`[ -t 0 ]`), no descarga y dice cómo seguir. Comprueba
   el tamaño y el sha256; la suma de la biblioteca de dentro la apunta en `biblioteca.sha256` hasta que se fije en
   `PDFIUM_SHA256_BIBLIOTECA_IPAD`, y desde entonces manda ella. Sin PDFium no instala. Si al Info.plist del marco le faltan
   claves, las pone en la copia de la app.
4. El equipo de la cuenta: `~/.tcee/ipad/equipo`, si existe; si no, de las preferencias de Xcode (`defaults export
   com.apple.dt.Xcode`: cualquier diccionario con `teamID`; si hay varios, el personal, el gratuito, y lo dice); si no, del OU
   del certificado «Apple Development» del llavero. El identificador en el iPad: `es.oposiciontcee.ipad.<equipo en
   minúsculas>` (con la cuenta gratuita, un identificador solo puede ser de un equipo).
5. La firma: copia `app/ipad/firma` (un proyecto mínimo escrito a mano, con su esquema y un fichero Swift) a una carpeta
   temporal y lo fabrica con `xcodebuild -scheme TCEEFirma -destination id=<UDID> -allowProvisioningUpdates
   -allowProvisioningDeviceRegistration DEVELOPMENT_TEAM=… CODE_SIGN_STYLE=Automatic PRODUCT_BUNDLE_IDENTIFIER=…`: Xcode hace
   el certificado (la primera vez), apunta el iPad en la cuenta y hace el perfil (si no ve el iPad como destino, prueba con
   `generic/platform=iOS`). De esa app, que nunca se instala, saca `embedded.mobileprovision` (`security cms -D -i`) y sus
   derechos (`PlistBuddy -x -c 'Print :Entitlements'`), y comprueba que el perfil es de esta app y lleva el iPad. La
   identidad, la del llavero cuyo certificado va en el perfil, por su huella SHA-1. El perfil bueno se guarda en
   `~/.tcee/ipad/firma/<identificador>.mobileprovision`; si Xcode no puede hacer otro y ese aún vale, lo usa con un aviso.
6. MuPDF: `instalar_mupdf_ios.sh 17.0 dispositivo` (§10b); si dice que no, la app se fabrica sin guardar marcas, con aviso.
7. `swiftc` con la misma lista de fuentes y las mismas opciones que el simulador (la prueba exige que `compilar()` sea igual),
   para `arm64-apple-ios17.0` con el SDK `iphoneos`. Si con MuPDF no compila, prueba sin él.
8. `TCEE.app`: el Info.plist de siempre, para `iPhoneOS`, con el identificador del iPad (PlistBuddy) y en binario; PkgInfo,
   PDFium y sus licencias, la de MuPDF y el perfil. Se firma con `codesign --force --sign <huella> --timestamp=none
   --generate-entitlement-der` (si no lo entiende, sin ella): primero PDFium, después la app, con los derechos del perfil.
9. `devicectl device install app`; si el iPad dice que no, por qué en llano (3 apps como mucho, Modo de desarrollador,
   bloqueado, perfil, firma).
10. Los PDF de prueba del simulador: qué hay en sus Documentos (`devicectl device info files`, de `Documents` con
    `--subdirectory` o del contenedor entero) y qué tiene cada uno (trayéndolo al Mac, `device copy from`); las sumas de lo que
    pone, en `~/.tcee/ipad/dispositivo-copias.tsv`. No pisa un PDF que cambió la app, uno del mismo nombre que no puso la
    tarea ni uno que no puede leer; si no sabe qué hay, no copia nada y dice cómo pasarlos con el Finder. Los datos de la app,
    con `--domain-type appDataContainer --domain-identifier <id> --user mobile` (si no lo entiende, `--username mobile` o sin
    él).
11. `devicectl device process launch --terminate-existing`, con `MallocSpaceEfficient=1` (si no lo admite, sin ella). Si no
    abre, por qué (el iPad no se fía de la cuenta y dónde «Confiar», bloqueado, Modo de desarrollador); a los 6 s mira si
    sigue abierta (`device info processes`) y trae su registro a `~/.tcee/ipad-dispositivo.log` y
    `~/.tcee/ipad-dispositivo-fallos.log`, con su línea «app abre:».
12. Al final, hasta cuándo vale el perfil, qué probar y, si fue por cable, cómo pasar a wifi.

Con la cuenta gratuita, el perfil dura 7 días (se lanza la tarea otra vez y lo de la app se queda), caben 3 apps a la vez y se
pueden hacer 10 identificadores cada 7 días; sin iCloud propio de la app ni notificaciones. Registro de la tarea:
`app/.ipad-dispositivo.log` (fuera de git).

**Pruebas.** En la nube no hay swiftc: `python3 scripts/visor/sintaxis_swift.py --ipad` (sintaxis de `app/ipad`, nada del
Mac, nombres repetidos con el núcleo, las reglas copiadas de MesaLectura iguales —en `PedidosTactil.swift` y, desde la 0.59, en
`TextoTactil.swift`— e Info.plist), `bash app/pruebas/ipad.sh` (el guion con un Mac simulado, 36 casos; desde la 0.59, el
primero mira también lo que dice que hay que probar; desde la 0.60, MuPDF) y, desde la 0.60, `bash app/pruebas/mupdf_ios.sh`
(`instalar_mupdf_ios.sh` con un Mac simulado, 20 casos). La primera fabricación de verdad, la del usuario con la tarea el
23/12/2026, compiló a la primera: 0 errores y 2 avisos de Swift 6.4 (#ImplicitStrongCapture), quitados en la 0.58.1. La 0.59,
escrita sin compilador como la 0.58 y con las mismas formas (`[weak self]` también en los cierres de fuera), compiló y la probó
el usuario el mismo día (18:48: «todo perfecto»). La 0.60, también sin compilador, compiló con MuPDF fabricado por la tarea
y la probó el usuario (24/12/2026, 00:45: «Todo perfecto»). La 0.60.1, también sin compilador, está sin fabricar. Desde la
0.61, también `bash app/pruebas/ipad_dispositivo.sh` (la tarea del iPad de verdad con un Mac y un iPad simulados: 56 casos y 5
comprobaciones fijas, 61 en total) y, en `mupdf_ios.sh`, 12 casos del iPad (32); la 0.61 tampoco se ha fabricado.

**Pendiente.** Las reglas puras de MesaLectura copiadas en `PedidosTactil.swift` y `TextoTactil.swift`, al núcleo cuando se
toque el Mac; en el iPad de verdad, las IOSurface en la capa (§2), una goma para lo escrito a mano (borrar un trazo, no toda
la marca), fijar `PDFIUM_SHA256_BIBLIOTECA_IPAD` tras la primera descarga y los gestos con el trackpad de un teclado (`UIApplicationSupportsIndirectInputEvents`: clic y arrastre para
seleccionar, como en el Mac). Por ver en el simulador (0.60.1): que compile, el pincel con el ratón de Device Hub (y
desplazarse con dos dedos del trackpad con él puesto [Probable: los gestos del trackpad llegan como desplazamiento, no como
dedos]), el menú del Resaltador, el editor encima de la página y si Device Hub pasa ⌘Z a la app. Y, sin tocar, de la 0.58: ⌘W y ⌘O de `keyCommands` podrían chocar con Cerrar y Abrir del menú del sistema de
iPadOS 26 (el foro de Apple 793039, con `LSSupportsOpeningDocumentsInPlace`) [Suposición: sin probar].
