# Visor propio de la Mesa (PDFium)

Cómo está hecho el visor de PDF de la Mesa que sustituye al de Apple, por qué está hecho así, cómo se prueba y cómo se
actualiza PDFium. Se escribe a la vez que el código, como el resto del proyecto. El plan por fases, con sus puertas y su
estado, está en el documento del Plan (pestaña «Visor propio»); la Mesa tal como la ve el usuario, en `APP.md` §21; lo
reutilizado de otros, en `TERCEROS.md`.

**Estado (8/12/2026): fase F0, preparar.** La Mesa sigue usando el visor de Apple (PDFKit, app 0.13). Hecho en F0: este
documento, `TERCEROS.md`, el corpus de PDF y las pruebas de selección (§8). Falta en F0: medir el visor de Apple (§9), el
código partido en ficheros con pruebas al instalar (§8.3) y PDFium enlazado, dibujando una página en el registro (puerta 0).

## 1. Por qué un visor propio

- **El visor de Apple no deja controlar la selección ni los enlaces.** macOS reconoce teléfonos y correos en el texto
  (detectores de datos) y los convierte en enlaces que no están en el PDF: en las facturas los enmarcaba, no dejaba
  subrayarlos y abría Teléfono o Mail. En la 0.13 se probó el interruptor de Apple (`enableDataDetectors = false`): en
  macOS 26.5.2 dice que los detectores quedan apagados, pero los clics siguen trayendo enlaces `tel:` que el fichero no
  tiene (registro `~/.tcee/mesa.log`, 8/12/2026). El filtro de enlaces de la Mesa impide que se abra Teléfono, no que esos
  enlaces existan. Además, PDFKit 26 analiza con Vision las páginas que dibuja, con fugas de memoria conocidas en iPadOS 26.
- **La selección propia sobre PDFKit no tiene final.** La de la 0.12 y la 0.12.2 rehacía lo que PDFKit hace por dentro y
  falló en las tablas de las facturas (marcaba trozos que no eran, o nada).
- **Decisión 10 del Plan: el motor que elige las letras es PDFium.** Comparado con MuPDF en PDF del usuario (la factura de
  Obramat y un documento del BdE): seleccionan igual en los arrastres normales; al pulsar en un margen PDFium toma la letra
  más cercana y MuPDF salta al pie de página; PDFium no pone «�» en los caracteres raros; su licencia (BSD) es libre, y la
  de MuPDF (AGPL) obligaría a publicar la app con esa licencia si algún día se distribuyera.
- **Decisión 11 (8/12/2026, «Vamos con ello»): el visor entero es nuestro, sobre PDFium**, en lugar de la vía intermedia
  (Apple dibuja y PDFium elige las letras). Da el control de la selección, los enlaces y el dibujo, y la misma base para
  el iPad con el lápiz. El riesgo es no igualar la fluidez de Apple: lo vigila la puerta 2. Si no se pasa, lo hecho en F1
  y F3 (motor y selección) se monta sobre el visor de Apple, que es la vía intermedia.

## 2. Principios

1. **Lo más arriesgado, primero.** Antes de construir nada visible, una prueba demuestra que PDFium dibuja tan fluido y
   nítido como Apple con los documentos del usuario (puerta 2). Si no, se para.
2. **Un cambio por versión.** En la 0.12 se cambiaron dos cosas a la vez y no se supo cuál funcionaba.
3. **La página web no cambia.** El visor nuevo cumple el contrato del puente (§6): `mesa.js` y sus pruebas siguen valiendo.
4. **Interruptor hasta el final.** En Ajustes, «Motor del visor: Apple / PDFium (de prueba)», para volver atrás con un
   clic mientras dure el cambio.
5. **Medir con documentos reales.** El corpus (§8.1) y pruebas automáticas que se repiten en cada versión.
6. **Código y documento a la vez.**
7. **Los PDF del usuario no se tocan.** Nada se guarda sin su visto bueno, y las pruebas de guardado se hacen sobre copias.

## 3. Capas y módulos

Cinco capas apiladas; solo el motor habla con PDFium, y la página web sigue hablando con el mismo puente.

```
página web (mesa.js) ⇄ Puente (MesaMac, en TCEE.swift): mismas órdenes y avisos (§6); elige Apple o PDFium
                          │
   Interacción · Marcas · Panel lateral        Guardado: scripts/mesa_guardar.py (PyMuPDF), al lado, sin cambios
                          │
   Vista       desplazamiento continuo, zoom, mosaicos, ir a
                          │
   Modelo      páginas, tamaños, giros, cachés de texto e imágenes
                          │
   Motor       la única puerta a PDFium, en una sola cola (§5)          Coordenadas (§4): las usan todas las capas
                          │
   PDFium      libpdfium.dylib, versión fija (§10)
```

| Módulo | Fichero previsto | Qué hace | Regla | Se prueba en |
| --- | --- | --- | --- | --- |
| Motor | `app/mac/Visor/Motor.swift` | Abrir; dibujar un trozo de página; texto con sus cajas; enlaces; índice; búsqueda; anotaciones que trae el PDF | El único que llama a funciones `FPDF…`, todas en su cola | La nube (pypdfium2) y el Mac |
| Coordenadas | `Coordenadas.swift` | Pasar de un sistema a otro (§4), con giros y recortes | Sin estado: solo cuentas | El Mac, con casos fijos |
| Modelo | `Modelo.swift` | Páginas, tamaños, giros; cachés con límite | No dibuja ni sabe del ratón | El Mac |
| Vista | `Vista.swift` | Desplazamiento continuo, zoom, mosaicos, página actual, ir a | No llama a PDFium: pide al Modelo | El Mac, con medidas de fluidez (§9) |
| Interacción | `Interaccion.swift` | Ratón y cursor, selección y su dibujo, copiar, enlaces filtrados | Las reglas de §7, las mismas que `scripts/visor/seleccion.py` | La nube (§8.2) y el Mac |
| Marcas | `Marcas.swift` | Dibujar, elegir, mover y editar marcas; leer las que trae el PDF | Las marcas se guardan en el espacio PDF | El Mac, con la lista de paridad con la 0.13 |
| Panel lateral | `PanelLateral.swift` | Miniaturas, índice y resultados de búsqueda | | El Mac |
| Puente | `TCEE.swift` (`MesaMac`) | El contrato de §6 | No sabe qué motor dibuja | La nube (`app/pruebas/ver_mesa.js`) |
| Guardado | `scripts/mesa_guardar.py` | Escribe las marcas al final del PDF, como Acrobat | Sin cambios | La nube (`prueba_mesa_guardar.py`) |

[Probable] Los nombres de los ficheros se fijan al crearlos, a partir de la 0.14, cuando el instalador compile varios
ficheros. `MesaMac` hablará con el visor a través de una interfaz común (un protocolo de Swift) que cumplen el visor de
Apple y el nuevo; así el interruptor solo elige cuál se crea. Se decide en F2.

## 4. Coordenadas

| Sistema | Unidades y origen | Quién lo usa |
| --- | --- | --- |
| Espacio PDF de la página | Puntos (1/72 de pulgada), origen abajo a la izquierda, y hacia arriba, sin girar; el de MediaBox y CropBox | Las «cajas» del puente (§6), las anotaciones del fichero, PDFium (`FPDFText_GetCharBox`, `FPDFLink_GetLinkAtPoint`), PDFKit y los casos de `seleccion.py` |
| Página vista | Puntos, origen arriba a la izquierda de la página tal como se ve: recortada a su CropBox y girada por `/Rotate` | Dibujo de una página; `FPDF_PageToDevice` y `FPDF_DeviceToPage` |
| Documento | Puntos × escala; las páginas vistas apiladas en vertical, con su hueco | Desplazamiento y zoom (Vista) |
| Vista nativa | Puntos de pantalla, origen arriba a la izquierda (`isFlipped`); por `backingScaleFactor`, píxeles | Ratón y cursor; la «pantalla» del puente |
| Página web | Píxeles de CSS de la ventana; el hueco de la Mesa (`mesaMarco`) | `mesa.js` |

De un punto (x, y) del espacio PDF a la página vista (u, v), con CropBox (x0, y0, x1, y1), ancho w = x1 − x0 y alto
h = y1 − y0:

| `/Rotate` | u | v | Tamaño visto |
| --- | --- | --- | --- |
| 0 | x − x0 | y1 − y | w × h |
| 90 | y − y0 | x − x0 | h × w |
| 180 | x1 − x | y − y0 | w × h |
| 270 | y1 − y | x1 − x | h × w |

PDFium ya aplica el `/Rotate` de la página al dibujar y en `FPDF_PageToDevice`; su parámetro `rotate` es un giro añadido,
que en la Mesa es siempre 0. Así se dibujan las imágenes de `seleccion.py --ver`, que salen bien en las páginas giradas 90°
y 270° del corpus (8/12/2026). Regla: todo se convierte en el módulo Coordenadas, y una selección o una marca se guarda en
el espacio PDF y se pasa a la pantalla en el último momento.

## 5. PDFium: motor, cola y memoria

- **Qué es.** El motor de PDF de Chrome, con licencia BSD. La app usa una biblioteca ya compilada (`bblanchon/pdfium-binaries`)
  de una versión fija y comprobada con su suma (§10).
- **Una sola cola.** PDFium no admite llamadas desde varios hilos a la vez. Toda llamada `FPDF…` pasa por la cola en serie
  del Motor (`DispatchQueue(label: "tcee.pdfium")`); el resto de la app le pide cosas y recibe el resultado en el hilo
  principal. Nunca se llama a PDFium desde el hilo principal ni se espera a la cola desde dentro de ella (se bloquearía).
  Los mosaicos que salen de la pantalla antes de dibujarse se cancelan (contador de generación).
- **Ciclo de vida.** `FPDF_InitLibraryWithConfig` una vez, al abrir la app; un `FPDF_DOCUMENT` por documento abierto; las
  páginas (`FPDF_PAGE`) y su texto (`FPDF_TEXTPAGE`) se cargan al pedirlos y se guardan en cachés con límite; se cierran en
  orden inverso: texto, página, documento.
- **Lo que no hace.** PDFium no reconoce teléfonos ni correos. `FPDFLink_LoadWebLinks` sí busca direcciones web escritas
  en el texto; no se usa salvo decisión expresa, porque sería otro detector.
- **Fuentes.** Para las fuentes que el PDF no lleva dentro, PDFium busca las del sistema a su manera y puede dibujarlas
  distinto que Apple (riesgo del Plan): se mira en las capturas del corpus.
- **Errores.** `FPDF_GetLastError` va al registro de la Mesa.

Funciones previstas (se fijan en F1):

| Para qué | Funciones |
| --- | --- |
| Abrir y páginas | `FPDF_LoadDocument`, `FPDF_GetPageCount`, `FPDF_GetPageSizeByIndexF`, `FPDFPage_GetRotation`, `FPDFPage_GetCropBox` |
| Dibujar un mosaico | `FPDFBitmap_CreateEx` (BGRA), `FPDF_RenderPageBitmapWithMatrix` (matriz y recorte), con las anotaciones del fichero |
| Texto | `FPDFText_LoadPage`, `FPDFText_CountChars`, `FPDFText_GetUnicode`, `FPDFText_GetCharBox`, `FPDFText_GetCharIndexAtPos`, `FPDFText_GetText`, `FPDFText_CountRects`, `FPDFText_GetRect` |
| Enlaces | `FPDFLink_GetLinkAtPoint`, `FPDFLink_GetDest`, `FPDFLink_GetAction`, `FPDFAction_GetType`, `FPDFAction_GetURIPath` |
| Índice | `FPDFBookmark_GetFirstChild`, `FPDFBookmark_GetNextSibling`, `FPDFBookmark_GetTitle`, `FPDFBookmark_GetDest` |
| Búsqueda | `FPDFText_FindStart`, `FPDFText_FindNext`, `FPDFText_GetSchResultIndex`, `FPDFText_GetSchCount` |
| Marcas que trae el PDF | `FPDFPage_GetAnnotCount`, `FPDFPage_GetAnnot`, `FPDFAnnot_GetSubtype`, `FPDFAnnot_GetRect`, `FPDFAnnot_CountAttachmentPoints` |

## 6. Contrato del puente

Lo que el visor nuevo tiene que hacer igual que el de Apple, sacado del código de la 0.13 (`TCEE.swift`: `Puente` y
`MesaMac`; `app/ui/js/mesa.js`). La página web pide con `window.Nativo.pedir(orden, datos)` y recibe `{ok: true, …}` o
`{ok: false, codigo, error}`; los avisos de la app llegan a `evento(e)` de `mesa.js`, con `e.tipo`.

Dos clases de posición:
- **caja**: `{pagina, x, y, ancho, alto}`, con la página desde 1 y el resto en el espacio PDF de la página (§4), redondeado
  a centésimas.
- **pantalla**: `{x, y, ancho, alto}` en puntos de la vista nativa, con el origen arriba a la izquierda.

Órdenes de la página web:

| Orden | Datos | Respuesta | Qué hace |
| --- | --- | --- | --- |
| `mesaAbrir` | `{ruta}` (absoluta) o `{datos}` (dentro de la carpeta TCEE) | `{doc, ruta, titulo, conTexto, paginas, indice, marcas}` | Abre un PDF (si solo está en iCloud, el Mac lo baja antes) |
| `mesaMostrar` | `{doc}` (0: ninguno) | `{pagina, paginas}` | Pone a la vista un documento abierto |
| `mesaCerrar` | `{doc}` | | Lo cierra |
| `mesaMarco` | `{x, y, ancho, alto, visible, activa, debajo, lado}` | | Dónde está el hueco de la página web y si se ve |
| `mesaIr` | `{pagina}` o `{pagina, x, y, ancho, alto}` | `{escala, pantalla}` si lleva zona | Va a una página o a una zona |
| `mesaBuscar` | `{texto}` (vacío: limpia) | `{n, i}` | Busca en el documento |
| `mesaSiguiente` | `{paso}` (+1 o −1) | `{n, i}` | Hallazgo siguiente o anterior |
| `mesaDesplazar` | `{como}`: `abajo`, `arriba`, `bajarPantalla`, `subirPantalla`, `inicio`, `fin`, `paginaSiguiente`, `paginaAnterior` | | Teclado |
| `mesaZoom` | `{como}`: `mas`, `menos`, `ajustar` | | Zoom |
| `mesaCopiar` | | `{n}` (letras copiadas) | Copia la selección |
| `mesaReiniciar` | | | La página web se ha recargado: olvidar los documentos |
| `mesaElegir` | | `{rutas}` | Panel de abrir de macOS |
| `mesaMarcar` | `{doc, marca: {id, tipo, color, lineas: [caja], comentario, texto, tamano}}` | `{lineas}` | Dibuja o rehace una marca |
| `mesaQuitarMarca` | `{doc, marca}` | | Quita una marca |
| `mesaOcultarMarca` | `{doc, marca, ocultar}` | | La esconde mientras se edita encima |
| `mesaMenu` | `{mostrar, botones, ancla, modo, color}` | | Menú nativo de una marca o de la selección |
| `mesaHerramienta` | `{herramienta, modo, color}` | | Herramienta activa de la paleta |
| `mesaSeleccion` | | | Quita la selección |
| `mesaRecortar` | `{doc, pagina, x, y, ancho, alto}` | | Copia esa zona como imagen al portapapeles |
| `mesaPortapapeles` | `{texto}` | | Pone un texto en el portapapeles (la cita) |
| `mesaGuardar` | `{doc, poner: [marca], quitar: [id]}` | Lo que dice `mesa_guardar.py` | Escribe las marcas en el PDF |

Avisos de la app:

| Aviso | Datos | Cuándo |
| --- | --- | --- |
| `pagina` | `{doc, pagina, paginas}` | Cambia la página actual |
| `soltar` | `{rutas}` | Se sueltan ficheros sobre la Mesa |
| `seleccion` | `{doc, texto, lineas: [caja], zona, ancla: caja, pantalla}` o `{doc, vacia: true}` | Hay selección (`zona`: es un recuadro) o deja de haberla; el texto, hasta 20 000 letras |
| `menu` | `{accion, …}` | Se pulsa un botón del menú nativo |
| `herramienta` | `{boton, modo, color}` | Se pulsa un botón de la paleta nativa |
| `marcaPulsada` | `{doc, marca, escala, pantalla, caja, pantallaMarca, doble}` | Clic (o doble clic) en una marca |
| `clicTexto` | `{doc, pagina, x, y, escala, pantalla}` | Clic con la herramienta Texto (x e y en el espacio PDF) |
| `clicNota` | `{doc, pagina, x, y, pantalla}` | Clic con Comentario fuera del texto |
| `marcaMovida` | `{doc, marca, caja, ancho}` | Una nota o un cuadro de texto arrastrados, o un cuadro ensanchado |
| `recortado` | `{doc, ok}` | Se ha copiado un recorte |

Lo comprueba `app/pruebas/ver_mesa.js`, con un puente simulado, en cada versión.

## 7. Selección, copia y enlaces

**Regla v0, la de hoy** (`scripts/visor/seleccion.py`, que es su descripción ejecutable):
- La letra que toca un punto: la que hay debajo, con una tolerancia de 5, 10 y 20 puntos; si no hay ninguna (un margen,
  un hueco), la letra más cercana.
- La selección va de la letra del primer punto a la del segundo en el orden de lectura de PDFium (el índice de cada
  letra), en cualquier dirección y entre páginas; se dibuja con los rectángulos que da PDFium (`FPDFText_GetRect`).
- Con el corpus del 8/12/2026, la regla v0 acierta los 23 casos: filas, celdas, cabeceras de varios renglones y columnas
  de las tablas de las facturas (también al revés), teléfonos que se seleccionan como texto, párrafos y notas al pie del
  BdE, una fórmula de un tema, entre páginas, páginas giradas 90° y 270°, dos columnas y un escaneado con texto reconocido.

**Por fijar en F3**, cada regla con sus casos antes de tocar el código:
- Doble clic, palabra; triple clic, renglón [Probable: como Vista Previa]; ⇧ y clic, extender; arrastrar fuera del borde
  desplaza la página.
- ⌥ y arrastrar, recuadro, tanto con Seleccionar como con el Resaltador: el Resaltador solo dibuja un recuadro con ⌥
  (decisión 10 del Plan).
- Pulsar en un hueco entre renglones o entre columnas, y empezar en una nota al pie: hoy cuenta el orden de PDFium, que
  pone las notas al pie detrás de las dos columnas.
- Números de página y cabeceras dentro de una selección entre páginas: hoy entran, como en Acrobat con un PDF sin etiquetas.

**Copiar.** El texto de PDFium (`FPDFText_GetText`) de la selección, sin «�». Una palabra partida con guion a final de
renglón se junta: PDFium marca ese guion (letra 0x02; U+FFFE en el texto) [Probable: como Chrome; se confirma en F3]. Qué
se hace con los saltos de renglón se decide en F3.

**Enlaces.** Se siguen los internos (a una página) y los `http`, `https` y `file` que trae el fichero; `tel:`, `mailto:` y
los demás, no. No hay detectores: solo cuentan los enlaces que están en el PDF.

**Cursor.** La I sobre el texto, la flecha fuera y la mano sobre un enlace que se sigue, como en Acrobat y en la 0.11.

## 8. Pruebas

### 8.1 Corpus

Copias de PDF del usuario en su Mac, en `~/.tcee/corpus/`, fuera de git porque algunos llevan datos personales. Los
originales no se tocan. Allí están también `corpus.json` (de cada documento: id, fichero, origen, bytes, suma sha256,
páginas, productor, por qué está y si lleva datos personales) y `seleccion.json` (los casos de §8.2, también privados:
el texto esperado sale de esos documentos).

| Id | Páginas | MB | Por qué |
| --- | --- | --- | --- |
| `factura-obramat` | 5 | 0,3 | Tablas; la de la comparación de motores |
| `factura-leroy` | 1 | 0,2 | Tablas (fallaron en la 0.12.2) y números que el Mac toma por teléfonos |
| `bde-smi` | 47 | 1,0 | BdE: párrafos, notas al pie, pie de página |
| `bde-swaps` | 32 | 0,8 | BdE con gráficos y tablas |
| `bce-triple-t` | 21 | 0,3 | BCE (comparación de motores) |
| `tema-3A43` | 33 | 4,9 | Tema propio en LaTeX: fórmulas, figuras, índice, enlaces internos |
| `tema-3B35` | 108 | 2,1 | Tema propio largo, con anexos |
| `ceco-31-ocr-anotado` | 58 | 5,2 | Escaneado con texto reconocido (Acrobat), con resaltados y tinta de Acrobat |
| `preview-anotado` | 71 | 6,7 | Anotado con Vista Previa: resaltados, tachados, subrayados |
| `tinta-T26` | 39 | 23,3 | Muchas anotaciones de tinta de otra app |
| `girado-w2594` | 59 | 1,7 | Páginas giradas 90° y 270° |
| `libro-degrauwe` | 257 | 68,6 | El libro más grande: fluidez y memoria |
| `dos-columnas-jie` | 13 | 0,4 | Artículo a dos columnas |
| `diapositivas` | 5 | 0,3 | Diapositivas de PowerPoint |

Si la copia de un documento cambia, `seleccion.py` lo avisa (la suma no coincide) y sus casos no valen hasta rehacerlos.
Los PDF de iCloud que no están descargados en el Mac no se pueden leer desde el puente («Resource deadlock avoided»): el
corpus se hace con los que están en el disco.

### 8.2 Pruebas de selección

`scripts/visor/seleccion.py` (en git) hace cada arrastre de `seleccion.json` con PDFium, a través de pypdfium2, y lo
compara con el texto esperado. El formato de los casos y las opciones están al principio del script. En la nube:

```
python3 -I scripts/visor/seleccion.py --corpus <carpeta con una copia del corpus> [--ver <carpeta de imágenes>]
```

- Se corre con cada cambio que toque la selección y con cada versión nueva de PDFium; necesita pypdfium2 (y Pillow para
  `--ver`).
- Para escribir un caso: `--palabras DOC:PÁGINA [texto]` da las palabras con su posición; antes de dar por bueno el texto
  esperado se mira la imagen de `--ver` (verde, el punto de salida; rojo, el de llegada; azul, lo seleccionado). Un fallo
  sabido que arreglará una fase posterior lleva `"estado": "conocido"`.
- Resultado del 8/12/2026: 23 de 23 con PDFium 159.0.8149.0 (pypdfium2 5.15.2) y la regla v0.

### 8.3 Pruebas al instalar (a partir de la 0.14)

El instalador (`scripts/instalar_app.sh`) compilará, además de la app, un pequeño programa de pruebas con los módulos del
visor, y lo correrá antes de copiar la app a Aplicaciones: si algo falla, se para y se queda la versión anterior; el
resultado queda en `app/.instalacion.log`. [Probable] Sin XCTest, que no siempre viene con las herramientas de línea de
órdenes de Apple. Probará las coordenadas con casos fijos, el motor con un PDF de prueba y, desde F3, la selección con los
casos de `~/.tcee/corpus/seleccion.json`, que en el Mac están a mano.

### 8.4 Contrato del puente, fluidez y «Por comprobar»

- `app/pruebas/ver_mesa.js`: la página web y un puente simulado hablan como en §6. Cada versión.
- Fluidez y memoria (desde F2): líneas del registro de la Mesa (`~/.tcee/mesa.log`), comparadas con §9.
- Lista «Por comprobar»: corta, para el usuario, en `APP.md` §21 con cada versión.

## 9. Presupuestos de rendimiento

Las cifras se fijan midiendo el visor de Apple en el Mac del usuario con el corpus, en una versión de F0 que solo añade
esas medidas al registro; no antes.

| Medida | Cómo | Apple | Visor propio |
| --- | --- | --- | --- |
| Abrir | Tiempo hasta ver la primera página de `libro-degrauwe` | Por medir | Igual o menos |
| Desplazar | Huecos en blanco al recorrer el libro entero: cuántos y cuánto duran | Por medir | Por fijar |
| Dibujar | Tiempo de un mosaico | Por medir | Por fijar |
| Memoria | Después de 20 aperturas y cierres seguidos | Por medir | No crece |
| Seleccionar | Del movimiento del ratón al dibujo de la selección | Por medir | Por fijar |

## 10. PDFium: versión, descarga y actualización

- **De dónde.** `bblanchon/pdfium-binaries` (GitHub), paquete `pdfium-mac-arm64.tgz`: la biblioteca, sus cabeceras y sus
  licencias. El 8/12/2026 la última es `chromium/8193` (30/11/2026), de 3,6 MB (3 642 213 bytes).
- **Descarga.** Solo con el visto bueno del usuario, diciéndole el nombre, el origen y el tamaño. Se comprueba su suma
  sha256 y se guarda fuera de git, en `~/.tcee/pdfium/<versión>/`; la instalación la copia dentro de la app
  (`TCEE.app/Contents/Frameworks`). [Probable] La versión fija y su suma irán en un fichero del repositorio que lee el
  instalador.
- **La misma versión en la nube.** pypdfium2 5.15.2 trae PDFium 159.0.8149.0, y bblanchon no publicó la 8149. Antes de
  enlazar PDFium se elige una de dos: cargar en la nube la biblioteca de Linux de bblanchon de la misma versión que la
  app, o usar en la app una versión que tengan los dos. `seleccion.py` dice con qué versión corre.
- **Actualizar:** elegir la versión; pedir el visto bueno; descargar y comprobar la suma; correr `seleccion.py` con ella;
  instalar (las pruebas al instalar pasan) y probar el corpus en el Mac; anotar versión y suma en el fichero, en
  `TERCEROS.md` y en §12. [Suposición] Cada tres meses, como mínimo, por los arreglos de seguridad.

## 11. Accesibilidad

Decisión abierta de F0: qué lee VoiceOver en el visor nuevo. Niveles posibles: nada; el texto de cada página, solo para
leer; o lo mismo que PDFKit (renglones y selección). Se decide con el usuario antes de F2.

## 12. Registro del visor

| Fecha | Versión | Qué | Resultado |
| --- | --- | --- | --- |
| 8/12/2026 | — | Decisión 11; `VISOR.md` y `TERCEROS.md`; corpus de 14 PDF en el Mac; `scripts/visor/seleccion.py` con 23 casos | 23 de 23 con PDFium 159.0.8149.0 y la regla v0 |

## Fuentes

- [PDFium no admite llamadas desde varios hilos](https://pdfium.googlesource.com/pdfium/+/refs/heads/chromium/5792%5E%21)
- [PDFium ya compilado para Mac e iPad (bblanchon/pdfium-binaries)](https://github.com/bblanchon/pdfium-binaries)
- [Motor de PDF de Chrome, licencia BSD](https://chromium.googlesource.com/chromium/src/+/ff0d241ac8df72ad2cb4d3105cf90d802b62cbfd/pdf/pdfium/pdfium_engine.h)
- [pdfrx, visor sobre PDFium, licencia MIT](https://github.com/espresso3389/pdfrx)
- [Ejemplo ZoomingPDFViewer de Apple](https://developer.apple.com/library/archive/samplecode/ZoomingPDFViewer/Listings/ReadMe_md.html)
