# VISOR.md: memoria técnica del visor propio de la Mesa (PDFium)

Para agentes. Recoge qué hay, dónde está, por qué, qué no se puede romper, cómo se prueba y qué se ha aprendido. No es una
guía para el usuario: lo que él prueba o aprueba va en `APP.md` §21 («Por comprobar») y en el documento del Plan (pestaña
«Visor propio», con fases, puertas y estado). Se actualiza en el mismo commit que el código que describe.

## 1. Estado (8/12/2026)

- **Fase F0 (preparar).** App 0.15, probada en el Mac. La Mesa sigue dibujando y seleccionando con PDFKit (`MesaMac` y
  `VistaMesa` en `TCEE.swift`). Del visor nuevo existen `Visor/Coordenadas.swift` (sin uso todavía) y `Visor/Medidas.swift`,
  con el que la Mesa mide el visor de Apple (§9).
- **Hecho:**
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
- **Siguiente:** 0.16, PDFium enlazado y dibujando una página en el registro (puerta 0). Antes, el visto bueno del usuario
  para la descarga (§10).
- **Abierto:**
  - Alinear la versión de PDFium entre la nube y la app (§10), al hacer la 0.16.
  - Páginas sin texto, antes de F3. Propuesta: reconocerlas con Vision (`VNRecognizeTextRequest`) en segundo plano al
    mostrarlas, con caché en disco por sha256 del fichero y página, y usar esas palabras como letras de la página. La otra
    vía es que el usuario les pase el OCR de Acrobat, que cambia sus PDF.
  - Medidas de fluidez de la puerta 2, en F2, con el protocolo común.
  - Nivel de accesibilidad con VoiceOver (ninguno, texto por página o como PDFKit), antes de F2.
  - Forma del protocolo común de los dos motores, en F2.

## 2. Decisiones

| Fecha | Qué | Por qué / evidencia |
| --- | --- | --- |
| 8/12/2026 | D9 (Plan): volver a la selección de PDFKit con `enableDataDetectors = false` (0.13) | La selección propia sobre PDFKit (0.12, 0.12.2) falló en tablas. Resultado: insuficiente (§11) |
| 8/12/2026 | D10: PDFium elige las letras | Frente a MuPDF, con `factura-obramat` y `bde-smi`: misma selección en 7 arrastres normales. Al pulsar en el margen, PDFium toma la letra más cercana y MuPDF salta al pie. Sin «�». BSD frente a AGPL |
| 8/12/2026 | D10 (anexo): el Resaltador solo hace recuadro con ⌥, como Seleccionar | Hoy, pulsar donde PDFKit no ve letra da recuadro (`hayTexto`). Se aplica en F3. El 9/12 el usuario pidió no depender de ⌥ («No me acordaré al utilizarlo»): propuesta en §7, por confirmar con los casos de F3 |
| 8/12/2026 | D11 («Vamos con ello»): visor propio sobre PDFium | Control total de selección, enlaces y dibujo, y la misma base para iPad y lápiz. Si la puerta 2 falla, vía intermedia (PDFKit dibuja, PDFium elige las letras) con lo hecho en F1 y F3 |
| 8/12/2026 | Proceso del visor | Un cambio por versión. Contrato del puente invariable. Interruptor Apple/PDFium en Ajustes hasta F5. Corpus fuera de git. Este documento es memoria para agentes (usuario: «Debe servir de documento para ti, no una guía para mí») |
| 8/12/2026 | Descartados | pdf.js (usuario: «lo descartamos ya»). Visores GPL (SumatraPDF, Sioyek, Evince). MuPDF como motor (AGPL). Nutrient y Apryse (de pago) |

## 3. Mapa de ficheros

| Ruta | Qué | Desde |
| --- | --- | --- |
| `app/mac/Visor/Coordenadas.swift` | `GeometriaPagina`: espacio PDF ↔ página vista ↔ dispositivo (§5) | 0.14 |
| `app/mac/Pruebas/Pruebas.swift` | Ejecutable de pruebas (`@main PruebasVisor`, `ResultadoPruebas`); contrato de salida en §8 | 0.14 |
| `app/mac/Pruebas/PruebasCoordenadas.swift` | Pruebas de `GeometriaPagina` contra PDFium y de ida y vuelta | 0.14 |
| `app/mac/Pruebas/CasosCoordenadas.swift` | Casos generados: no editar a mano | 0.14 |
| `app/mac/Visor/Medidas.swift` | `Medidas` (reloj, memoria, percentiles), `SesionDesplazamiento`, `MedidaSeleccion`, `AcumuladorDibujos` (§9) | 0.15 |
| `app/mac/Pruebas/PruebasMedidas.swift` | Pruebas de `Medidas.swift`, también el acumulador desde 2000 hilos | 0.15 |
| `scripts/visor/medidas_registro.py` | Resume las líneas «medida …» de `mesa.log` (con `--desde` y `--hasta`) | 0.15 |
| `scripts/visor/casos_coordenadas.py` | Genera esos casos con pypdfium2; antes comprueba las fórmulas (copiadas en Python) contra PDFium | 0.14 |
| `scripts/visor/seleccion.py` | Pruebas de selección sobre el corpus; es la especificación ejecutable de la regla vigente (§7) | F0 |
| `scripts/visor/sintaxis_swift.py` | Sintaxis de Swift con tree-sitter (no hay swiftc en la nube) | 0.14 |
| `scripts/instalar_app.sh` | `FUENTES` = `TCEE.swift` + `Visor/*.swift`; paso 2b, pruebas antes de tocar `/Applications` | 0.14 |
| `app/pruebas/instalador.sh` | Prueba del instalador con un Mac simulado (4 casos) | 0.14 |
| `app/mac/TCEE.swift` | `MesaMac` (puente, §6) y `VistaMesa` (PDFKit): el visor actual. Desde la 0.15, sus medidas (§9) y `PaginaMedida` / `DelegadoMedidas` | 0.8 |
| `~/.tcee/medir-visor` (Mac) | Si existe, modo de medida: las páginas de los documentos que se abren son `PaginaMedida`. Apartado como `medir-visor.apagado` (no se puede borrar); para medir otra vez, se le quita `.apagado` | 0.15 |
| `app/ui/js/mesa.js` | La página de la Mesa: el otro lado del contrato | 0.8 |
| `~/.tcee/corpus/` (Mac, fuera de git) | 15 PDF, `corpus.json` (id, origen, sha256, páginas…) y `seleccion.json` (casos) | F0 |
| `~/.tcee/pdfium/<versión>/` (Mac, fuera de git) | Biblioteca, cabeceras y licencias de PDFium | Previsto 0.16 |
| `TERCEROS.md` | Origen y licencia de lo usado o reutilizado | F0 |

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
- **I5.** `MesaMac` hablará con un protocolo común a los dos motores; el interruptor de Ajustes solo elige cuál se crea (F2).
- **I6.** No se escribe en los PDF del usuario salvo con `mesa_guardar.py` y su visto bueno (`GUARDA_EN_PDF` sigue en false).
  Las pruebas de guardado se hacen sobre copias.
- **I7.** Cada versión deja al día §1 y §12 de este fichero, `APP.md` §21, `CONTEXTO.md` y el Plan (registro y estado de las
  fases).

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
| `mesaCopiar` | — | `{n}` |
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

## 7. Selección

**Regla v0** (la de `seleccion.py`):
- El punto se resuelve con `FPDFText_GetCharIndexAtPos` y tolerancias de 5, 10 y 20 pt; si no hay letra, la más cercana
  que no sea blanco (distancia al recuadro).
- La selección es el intervalo de índices entre los dos puntos, en cualquier sentido y entre páginas (fin de una página +
  páginas enteras + principio de la otra, unidas con `\n`).
- Se dibuja con `FPDFText_CountRects` y `FPDFText_GetRect`.
- Al comparar se juntan los blancos y se quita la marca de guion.

Aciertos de la regla v0 con el corpus (8/12/2026, 23/23): filas, celdas y cabeceras de varios renglones de las facturas
(también hacia atrás), teléfonos como texto, notas al pie del BdE, una letra griega de un tema, entre páginas, páginas
giradas 90° y 270°, dos columnas, la palabra partida con guion y el texto reconocido de un escaneado.

**Por fijar en F3**, con casos nuevos antes de tocar el código:
- Doble clic, triple clic y ⇧ + clic.
- Desplazar al arrastrar fuera del borde.
- Recuadro (propuesta del 9/12, sin depender de ⌥): automático solo si no hay ninguna letra real (ni reconocida) a menos de
  un renglón del punto, como en una figura; en el texto, en sus huecos y en las tablas, siempre selección de texto. ⌥ lo
  fuerza en cualquier sitio, pero no hace falta acordarse.
- Pulsar en el hueco entre renglones o entre columnas.
- Empezar en una nota al pie: el orden de PDFium pone las notas detrás de las dos columnas (`dos-columnas-jie`).
- Números de página y cabeceras dentro de una selección entre páginas: hoy entran.
- Saltos de renglón al copiar.
- Copiar: el guion de una palabra partida se quita, como en Chrome (sin confirmar).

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
    columna de una tabla»). Hasta decidirlo, estos arrastres no entran en `seleccion.json`.
- **Páginas sin texto** (§1). Cuando haya OCR, casos con los resaltados de la conclusión de `libro-degrauwe` (p. 257).
- **«Selecciones corridas en espacios largos».** Son el dibujo que tapa los huecos (arriba): en el vídeo «Tercero», las
  bandas seguidas de las tablas de las pp. 24 y 27 del KOF. El usuario lo ligó a otros visores: pdfrx (MIT) lo arregló en
  su 2.4.5 (pdfrx_engine 0.4.4), «Text selection no longer treats generated spaces between distant text runs as huge
  selectable gaps». En F3: rectángulos propios desde las cajas de las letras, partiendo el renglón donde el hueco entre dos
  letras reales sea grande; antes, leer ese cambio de pdfrx y anotarlo en `TERCEROS.md`.
- **Páginas en blanco al desplazar deprisa.** En 9 de 61 fotogramas (uno cada 3 s) de «Primero» y «Segundo» hay una
  página en blanco o a medio dibujar. Es dibujo, no selección: se mide con el tiempo en blanco (§9).

**Enlaces:** se siguen los internos y los `http`, `https` y `file` que trae el fichero. No se usa `FPDFLink_LoadWebLinks`,
que sería otro detector.

## 8. Pruebas

| Capa | Dónde | Cómo | Último resultado |
| --- | --- | --- | --- |
| Selección | Nube | Copiar el corpus del Mac (`device_stage_files` de `~/.tcee/corpus/*`) a una carpeta y `python3 -I scripts/visor/seleccion.py --corpus DIR [--ver DIR2]`; con `--palabras DOC:PAG [texto]` para escribir casos | 23/23 (8/12/2026) |
| Casos de coordenadas | Nube | `python3 -I scripts/visor/casos_coordenadas.py`: sale con 1 y no escribe si las fórmulas no coinciden con PDFium | 224 + 96 + 32 + 10 coinciden |
| Sintaxis de Swift | Nube | `python3 scripts/visor/sintaxis_swift.py app/mac/TCEE.swift app/mac/Visor/*.swift app/mac/Pruebas/*.swift` | 0 errores |
| Instalador | Nube | `bash app/pruebas/instalador.sh` (comandos falsos de Mac; detecta un instalador que ignore pruebas fallidas: probado con una mutación) | 4/4 |
| Contrato del puente | Nube | `NODE_PATH=/opt/npm-tools/node_modules node app/pruebas/ver_mesa.js <TCEE> <salida>` | Sin cambios desde la 0.13 |
| Pruebas al instalar | Mac | `scripts/instalar_app.sh`, paso 2b | 842/842 (0.14) y 860/860 (0.15), 8/12/2026 |
| Resumen de medidas | Nube | `python3 -I scripts/visor/medidas_registro.py <mesa.log copiado> [--desde …]` | Con la sesión real de la 0.15 (§9) |
| Fluidez y memoria | Mac | Líneas de `~/.tcee/mesa.log` | Línea base de Apple, 8/12/2026 (§9) |

Contrato del ejecutable de pruebas:
- Primera línea: `Pruebas del visor: A de T aciertan (casos de …)`.
- Después, como mucho 30 fallos, uno por línea con `✘`.
- Sale con 0 o 1.
- T = 860 desde la 0.15: coordenadas 842 (224 × 3: tamaño, dispositivo, ida y vuelta; + 96 + 32 × 2 + 10) y medidas 18.
- Se compila con `-Onone -parse-as-library`, el mismo SDK que la app (`SDK_USADO`) y sin `TCEE.swift`.
- Grupos nuevos: un fichero `Pruebas/PruebasX.swift` con `func probarX(_ r: inout ResultadoPruebas)`, que se llama desde
  `PruebasVisor.main()`.

Datos privados: los PDF y los textos esperados del corpus no entran en git ni en el repositorio. En la nube solo se usan en
copias de trabajo.

## 9. Medidas y presupuestos de rendimiento

La 0.15 apunta en `~/.tcee/mesa.log` estas líneas del visor de Apple. Las definiciones valen también para el visor propio:
se medirá igual para comparar.

| Línea | Cuándo | Qué mide | Cómo |
| --- | --- | --- | --- |
| `medida abrir doc=N páginas=P X MB: …` | Siempre, al abrir | `cargar` (`PDFDocument(url:)`, en segundo plano); `preparar` (lo que hace la Mesa con todas las páginas: marcas, texto, enlaces, avisos de PDFKit); `mostrar` (`mostrar(n)` en el hilo principal); `primera vista` (desde que se pidió abrir hasta la vuelta siguiente del bucle principal, después de la primera pasada de dibujo); memoria (phys_footprint) | `Medidas.ahora()` = `systemUptime` en ms |
| `medida primer dibujo doc=N: T ms …` | Con modo de medida | Desde que se pidió abrir hasta que termina el primer dibujo de PDFKit a escala ≥ 0,5 | `PaginaMedida.draw(with:to:)` |
| `medida desplazar doc=N: …` | Siempre | Racha de desplazamiento o zoom (cambios de la parte visible; se cierra tras 600 ms sin cambios): duración, cambios, peor hueco entre dos cambios, tirones (> 50 ms), páginas; con modo de medida, los dibujos de PDFKit hechos desde la línea anterior | `NSView.boundsDidChangeNotification` del `NSClipView` |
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
  de más de un fotograma (16,7 ms; la pantalla del Air va a 60 Hz) y el peor.
- Tiempo en blanco: lo que una parte visible de una página tarda en estar dibujada a la escala de la vista. En el visor
  propio se apunta al acabar cada mosaico. En el de Apple no hay de dónde sacarlo; la alternativa común es contar
  fotogramas con página en blanco en un vídeo de pantalla con el mismo protocolo [Probable].

**Presupuestos del visor propio** (puerta 2):

| Medida | Apple (0.15) | Visor propio |
| --- | --- | --- |
| Abrir `libro-degrauwe`: primera vista | Mediana 316 ms | ≤ 316 ms |
| Abrir `libro-degrauwe`: primer dibujo | Mediana 541 ms | ≤ 541 ms |
| Desplazar: atascos del hilo principal | Sin medir | Por fijar en F2, con la misma medida en los dos |
| Desplazar: tiempo en blanco | Sin medir. En los vídeos, página en blanco o a medio dibujar en 9 de 61 fotogramas | Menos que Apple, con la misma medida |
| Dibujar | Por mosaico: p50 2,7 ms, p95 hasta 121,8 ms | No se compara directamente (otro troceado); cuenta el tiempo en blanco |
| Memoria 1 s tras cerrar todo | 1128 MB sin nada abierto | Vuelve cerca de la de antes de abrir (margen por fijar en F2) |
| Seleccionar: visor | Mediana de los p50 16,8 ms; peor 33,5 ms | ≤ 16,8 ms; peor ≤ 33,5 ms |

[Probable] Parte del coste de Apple con `libro-degrauwe` es el análisis con Vision de las páginas 215–257 (§11). Si el visor
propio reconoce esas páginas, la comparación es justa; si no, hay que decirlo al comparar.

## 10. PDFium: versión y actualización

- **Origen:** `github.com/bblanchon/pdfium-binaries`, paquete `pdfium-mac-arm64.tgz` (biblioteca, cabeceras y licencias).
  El 8/12/2026 la última es `chromium/8193` (30/11/2026), de 3 642 213 bytes. El MD5 que da el servidor de GitHub es
  `7xwCHCw7wB2yfqMzcjaVsQ==` (base64); el sha256 se calcula al descargar.
- **Licencias:** PDFium, BSD-3-Clause; los guiones de bblanchon, MIT; las dependencias, en `TERCEROS.md`.
- **Nube:** pypdfium2 5.15.2 trae PDFium 159.0.8149.0 (compilado por pypdfium2). bblanchon no publicó la 8149 (404).
  Opciones para alinear:
  - Cargar en la nube el `pdfium-linux-x64.tgz` de bblanchon de la misma versión que la app, sustituyendo el `libpdfium.so`
    de pypdfium2 o con su modo de binario propio [Probable].
  - Elegir una versión que tengan las dos.
- **Descarga:** solo con el visto bueno del usuario (nombre, origen y tamaño). Se guarda en `~/.tcee/pdfium/<versión>/`, se
  comprueba el sha256 y la versión y la suma se fijan en un fichero del repositorio que lee el instalador. Se enlaza con
  rpath a `TCEE.app/Contents/Frameworks` [Probable: se decide en la 0.16].
- **Actualizar:**
  1. Elegir la versión.
  2. Visto bueno del usuario.
  3. Descargar y comprobar la suma.
  4. `seleccion.py` con esa versión.
  5. Instalar, con las pruebas al instalar en verde.
  6. Anotarla aquí (§12) y en `TERCEROS.md`.

## 11. Entorno y trampas

- **Nube:** no hay swiftc ni macOS.
  - La sintaxis se comprueba con `sintaxis_swift.py`, que necesita `pip install tree-sitter tree-sitter-swift`.
  - Los tipos solo se comprueban al instalar en el Mac, así que el Swift se escribe conservador:
    - Expresiones cortas: el comprobador de tipos se atasca con cadenas de `&&` y aritmética; sacar a `let` o a funciones.
    - Una sola firma por constructor en los datos generados (`rc`, `pt`, `tm` en `CasosCoordenadas.swift`), en vez de las
      tres de `CGRect`, `CGPoint` y `CGSize`.
    - Comprobar con grep que no hay nombres repetidos en el módulo.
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
- **PDFium:**
  - En `FPDFText_GetUnicode`, la letra 0x02 es el guion de una palabra partida; `FPDFText_GetText` la da como U+FFFE y
    junta los renglones.
  - `get_index` da None o −1 si no hay letra dentro de la tolerancia.
  - El orden de lectura es el del contenido: en `bde-smi` el pie «BANCO DE ESPAÑA 8…» sale el primero, y en dos columnas
    las notas al pie salen después de ambas.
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
| 8/12/2026 | — (F0) | Línea base de Apple (§9) y hallazgos de la sesión de la 0.15 (§1, §7, §11). Corpus: `kof-tablas` (15 PDF). Modo de medida apartado | Regla v0 con las tablas 1, 2 y 6 del KOF (fuera de `seleccion.json` hasta decidir qué se espera); 23/23 sin cambios |
| 8/12/2026 | 0.15 | Medidas del visor de Apple en `mesa.log` (`Visor/Medidas.swift`, ganchos en `MesaMac`, `PaginaMedida` en modo de medida); `scripts/visor/medidas_registro.py` | Nube: sintaxis, instalador simulado 4/4, resumen con líneas de ejemplo. Mac: 860/860; la sesión de medida salió entera |
| 8/12/2026 | 0.14 | `Visor/Coordenadas.swift`. `Pruebas/` (842 comprobaciones). El instalador compila `TCEE.swift` + `Visor/*.swift` y pasa las pruebas antes de instalar; si fallan, no instala | Nube: fórmulas iguales a PDFium, sintaxis, instalador simulado 4/4. Mac: 842/842; la Mesa, como en la 0.13 |
| 8/12/2026 | — (F0) | `VISOR.md`, `TERCEROS.md`, corpus de 14 PDF y `seleccion.py` | 23/23, regla v0, PDFium 159.0.8149.0 |
