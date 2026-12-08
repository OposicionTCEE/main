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
| [pypdfium2](https://github.com/pypdfium2-team/pypdfium2) | Solo en la nube, para las pruebas (`scripts/visor/seleccion.py`) | BSD-3-Clause y Apache-2.0, más las licencias de PDFium y sus dependencias | Pruebas de selección con el mismo motor que el visor | Ninguno; no va en la app |

## Previsto para el visor propio

Nada de esto está todavía en la app (8/12/2026, fase F0).

| Componente | Licencia | Para qué | Cómo se usará |
| --- | --- | --- | --- |
| [PDFium](https://pdfium.googlesource.com/pdfium/), compilado por [bblanchon/pdfium-binaries](https://github.com/bblanchon/pdfium-binaries) | PDFium: BSD-3-Clause. Sus dependencias (FreeType, HarfBuzz, ICU, libjpeg-turbo, OpenJPEG, libpng, libtiff, lcms2, zlib, Abseil, AGG 2.3, fast_float, Highway, simdutf, dragonbox), cada una con la suya, que viene en el paquete. Los guiones de bblanchon: MIT | El motor del visor | Biblioteca enlazada, sin cambios; versión fija con su suma (`VISOR.md` §10). Al descargarla, sus licencias se copian junto a ella y dentro de la app |
| [Visor de PDF de Chrome](https://chromium.googlesource.com/chromium/src/+/ff0d241ac8df72ad2cb4d3105cf90d802b62cbfd/pdf/pdfium/pdfium_engine.h) (`pdf/pdfium/`) | BSD-3-Clause | La lógica de selección y de texto sobre PDFium | Leer y traducir la lógica a Swift, no copiar su código: depende de la maquinaria de Chrome |
| [pdfrx](https://github.com/espresso3389/pdfrx) | MIT | Cachés, carga por partes, selección y sus arreglos. En su 2.4.5 (pdfrx_engine 0.4.4), que los espacios generados entre trozos de texto lejanos no se dibujen como huecos seleccionables (`VISOR.md` §7) | Estudiar y traducir de Dart a Swift; ese cambio, en F3 |
| [UXReader para Mac](https://www.github.com/vfr/UXReader-macOS) | MIT | Estructura de un visor de Mac sobre PDFium | Solo de referencia, por su edad (2017) |
| [Ejemplo ZoomingPDFViewer de Apple](https://developer.apple.com/library/archive/samplecode/ZoomingPDFViewer/Listings/ReadMe_md.html) | Licencia de los ejemplos de Apple | Dibujo por mosaicos (CATiledLayer) para un zoom nítido | La técnica de dibujo de la Vista |

La lista de dependencias de PDFium sale de las licencias que trae pypdfium2 5.15.2 con su PDFium (8/12/2026); al descargar
el paquete de bblanchon se comprueba con el suyo.

## Fuera, y por qué

- **Visores con licencia GPL** (SumatraPDF, Sioyek, Evince): copiar su código obligaría a publicar la app con esa licencia
  si algún día se distribuyera.
- **MuPDF como motor del visor**: AGPL, por lo mismo (decisión 10 del Plan). Para guardar las marcas se sigue usando
  PyMuPDF, como programa aparte.
- **pdf.js**: descartado por el usuario el 8/12/2026 («lo descartamos ya»).
- **Bibliotecas de pago** (Nutrient, Apryse): descartadas por el usuario.

## Cómo se anota lo que se reutiliza

1. Una fila en «En uso» con el enlace al origen (y la versión o el commit), la licencia, el fichero nuestro donde está y
   qué se cambió.
2. En la cabecera del fichero nuestro, una línea: de dónde viene, con qué licencia y qué se cambió.
3. Si la licencia pide conservar su aviso (BSD, MIT, Apache), su texto va junto al código reutilizado y dentro de la app.
