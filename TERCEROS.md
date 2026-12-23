# Terceros: lo que la app TCEE usa o reutiliza de otros

De dónde viene cada pieza de otros que usa la app TCEE (`app/`) o que se reutilizará en el visor de la Mesa, con qué
licencia y qué se cambió. Se pone al día en el mismo commit en que se reutiliza algo. El panel de VS Code
(`extension/`) guarda las licencias de sus bibliotecas junto a ellas (`extension/lib/`, `extension/media/`).

## En uso

| Componente | Dónde | Licencia | Para qué | Cambios |
| --- | --- | --- | --- | --- |
| [CodeMirror 6](https://codemirror.net) | `app/ui/lib/codemirror/` | MIT (texto y versiones de cada paquete en su `LICENSE`) | El editor de los temas en la app | Empaquetado en un solo fichero con esbuild (6/12/2026) |
| [KaTeX](https://katex.org) | `extension/media/katex/`, que la app carga tal cual | MIT | Fórmulas | Ninguno |
| [PyMuPDF](https://pymupdf.readthedocs.io) | Instalado aparte en el Mac (`~/.tcee/mesa`), fuera de git | AGPL-3.0 o licencia comercial de Artifex | `scripts/mesa_guardar.py`: escribir las marcas de la Mesa en el PDF | Ninguno. Se usa como programa aparte en el Mac del usuario; no va dentro de la app |
| [MuPDF](https://mupdf.com) 1.26.10, la biblioteca que trae la rueda de [PyMuPDF](https://pypi.org/project/PyMuPDF/1.26.5/) 1.26.5 de PyPI (`pymupdf/libmupdf.dylib` y `pymupdf/mupdf-devel/include`; sha256 de la biblioteca del Mac `f53d1420…6878aa0`, completo en `app/mac/mupdf.conf`) | Copiada en el Mac a `~/.tcee/mupdf/1.26.10/` (fuera de git) y enlazada con `app/mac/MuPDF/guardar.c` en la herramienta `~/.tcee/mupdf/tcee-guardar` (desde la 0.57; VISOR.md §10b) | AGPL-3.0 o posterior, o licencia comercial de Artifex | Guardar las marcas de la Mesa en C, igual que `mesa_guardar.py` | Ninguno en MuPDF. `guardar.c` es nuestro y copia el orden de las llamadas de PyMuPDF (AGPL), así que se trata como obra derivada suya: AGPL. Va como programa aparte, como PyMuPDF; no va dentro de la app del Mac. Ojo, para la 0.58: en el iPad MuPDF irá dentro de la app (estático), que pasaría a ser obra derivada de un programa AGPL; para uso propio no obliga a nada, pero si algún día se distribuyera habría que publicarla con AGPL o comprar la licencia de Artifex |
| [MuPDF](https://mupdf.com) 1.26.10 desde sus fuentes (`mupdf-1.26.10-source.tar.gz` de https://mupdf.com/downloads/archive/, 64 530 548 bytes, sha256 `1653f35b…a51437`, completo en `app/ipad/mupdf.conf`), con las bibliotecas de terceros que trae en `thirdparty/` (FreeType, HarfBuzz, libjpeg, OpenJPEG, jbig2dec, lcms2, zlib, brotli, gumbo, MuJS, extract), cada una con su licencia | Descargadas y fabricadas en el Mac por `scripts/instalar_mupdf_ios.sh` (`~/.tcee/mupdf-ios/1.26.10/`, fuera de git) y, en bibliotecas estáticas, dentro de la app del iPad, con `app/mac/MuPDF/guardar.c` (desde la 0.60; VISOR.md §10b). Su licencia va en la app (`MuPDF/COPYING`) | AGPL-3.0 o posterior, o licencia comercial de Artifex; las de `thirdparty/`, las suyas (jbig2dec y extract, de Artifex, también AGPL; las demás, permisivas: FreeType, MIT, BSD, zlib, IJG, ISC, Apache 2.0) [Probable: de memoria; mirar `thirdparty/*/COPYING` en las fuentes descargadas] | Guardar las marcas en el PDF desde la app del iPad | Ninguno en MuPDF. La app del iPad pasa a ser obra derivada de un programa AGPL (lo que se avisó para la 0.58): para uso propio, en el simulador o en el iPad del usuario, no obliga a nada; si algún día se distribuyera, habría que publicarla con AGPL o comprar la licencia de Artifex |
| [pypdfium2](https://github.com/pypdfium2-team/pypdfium2) 5.15.2 | Solo en la nube, para las pruebas (`scripts/visor/seleccion.py`, `casos_coordenadas.py`, `casos_pdfium.py`) | BSD-3-Clause y Apache-2.0, más las licencias de PDFium y sus dependencias | Las pruebas con el mismo motor que el visor | Desde la 0.16, `scripts/visor/pdfium_nube.sh` le cambia la biblioteca por el `libpdfium.so` de bblanchon de la versión de la app y su `version.json` por esa versión. No va en la app |
| [PDFium](https://pdfium.googlesource.com/pdfium/), lógica de `CPDF_TextPage::GetIndexAtPos` (la de `FPDFText_GetCharIndexAtPos`, chromium/8193) | `app/mac/Visor/Seleccion.swift` (`Seleccion.letraEn`) y `scripts/visor/seleccion_regla.py` (`letra_en`), desde la 0.40 | BSD-3-Clause (la de PDFium, que ya va en la app: `Contents/Resources/PDFium/LICENSE`) | La letra que hay bajo un punto al seleccionar, en el hilo principal, sin esperar al motor | Traducida, no copiada: el mismo recorrido y las mismas cuentas en `Float`, para dar lo mismo que PDFium (45 900 puntos del corpus, 0 distintos; en el Mac, las pruebas al instalar). La cabecera de `Seleccion.swift` lo dice |
| [PDFium](https://pdfium.googlesource.com/pdfium/) chromium/8193 (160.0.8193.0), compilado por [bblanchon/pdfium-binaries](https://github.com/bblanchon/pdfium-binaries) | `~/.tcee/pdfium/chromium-8193/` en el Mac (fuera de git) y, al instalar, `TCEE.app/Contents/Frameworks/libpdfium.dylib`; en la nube, el paquete de Linux de la misma versión | PDFium: BSD-3-Clause. Sus dependencias, cada una con la suya (los 18 ficheros de `licenses/` del paquete): Abseil, AGG 2.3, dragonbox (Apache-2.0 con excepción LLVM, o Boost), fast_float, FreeType, HarfBuzz, Highway, ICU, lcms2, libjpeg-turbo (IJG y BSD), OpenJPEG, libpng, llvm-libc, simdutf y zlib. Los guiones de bblanchon: MIT (`LICENSE`) | El motor del visor propio (desde la 0.16, solo la prueba de la puerta 0) | Biblioteca enlazada, sin cambios; versión y sumas fijas en `app/mac/pdfium.conf` (`VISOR.md` §10). El instalador copia `LICENSE`, `VERSION` y `licenses/` a `TCEE.app/Contents/Resources/PDFium/`. Desde la 0.58, también el paquete del simulador del iPad de la misma versión (`pdfium-ios-simulator-arm64.tgz`, `app/ipad/pdfium.conf`), que `scripts/instalar_ipad.sh` mete en la app del iPad con sus licencias (`TCEE.app/PDFium/`) |

## Previsto para el visor propio

Nada de esto está todavía en la app (9/12/2026, fase F0).

| Componente | Licencia | Para qué | Cómo se usará |
| --- | --- | --- | --- |
| [Visor de PDF de Chrome](https://chromium.googlesource.com/chromium/src/+/ff0d241ac8df72ad2cb4d3105cf90d802b62cbfd/pdf/pdfium/pdfium_engine.h) (`pdf/pdfium/`) | BSD-3-Clause | La lógica de selección y de texto sobre PDFium | Leer y traducir la lógica a Swift, no copiar su código: depende de la maquinaria de Chrome |
| [pdfrx](https://github.com/espresso3389/pdfrx) | MIT | Cachés, carga por partes, selección y sus arreglos. En su 2.4.5 (pdfrx_engine 0.4.4), que los espacios generados entre trozos de texto lejanos no se dibujen como huecos seleccionables (`VISOR.md` §7) | Estudiar y traducir de Dart a Swift. Ese cambio, leído el 11/12/2026 (`packages/pdfrx_engine/lib/src/pdf_text_formatter.dart`, commit 37d2906): estira el espacio generado como mucho 0,25 veces el alto del renglón (el de verdad, 1,5) y deja el resto del hueco sin pintar. La 0.40 no lo copia: parte el renglón en los huecos grandes, con límites medidos en el corpus (`VISOR.md` §7, «Huecos al pintar») |
| [UXReader para Mac](https://www.github.com/vfr/UXReader-macOS) | MIT | Estructura de un visor de Mac sobre PDFium | Solo de referencia, por su edad (2017) |
| [Ejemplo ZoomingPDFViewer de Apple](https://developer.apple.com/library/archive/samplecode/ZoomingPDFViewer/Listings/ReadMe_md.html) | Licencia de los ejemplos de Apple | Dibujo por mosaicos (CATiledLayer) para un zoom nítido | La técnica de dibujo de la Vista |

La lista de dependencias de PDFium sale de `licenses/` del paquete de bblanchon (9/12/2026). No trae libtiff (la lista de la
F0, sacada de pypdfium2, la daba por supuesta): sin XFA no hace falta.

## Fuera, y por qué

- **Visores con licencia GPL** (SumatraPDF, Sioyek, Evince): copiar su código obligaría a publicar la app con esa licencia
  si algún día se distribuyera.
- **MuPDF como motor del visor**: AGPL, por lo mismo (decisión 10 del Plan). Para guardar las marcas se usa como programa
  aparte: PyMuPDF y, desde la 0.57, la herramienta `tcee-guardar` (MuPDF en C, «En uso»). En el iPad, desde la 0.60, dentro de
  la app (solo para guardar: el motor sigue siendo PDFium).
- **pdf.js**: descartado por el usuario el 8/12/2026 («lo descartamos ya»).
- **Bibliotecas de pago** (Nutrient, Apryse): descartadas por el usuario.

## Cómo se anota lo que se reutiliza

1. Una fila en «En uso» con el enlace al origen (y la versión o el commit), la licencia, el fichero nuestro donde está y
   qué se cambió.
2. En la cabecera del fichero nuestro, una línea: de dónde viene, con qué licencia y qué se cambió.
3. Si la licencia pide conservar su aviso (BSD, MIT, Apache), su texto va junto al código reutilizado y dentro de la app.
