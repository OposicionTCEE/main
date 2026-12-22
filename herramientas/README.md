# Herramientas

Utilidades de trabajo de Claude para los temas que no forman parte de ningún tema concreto (petición del usuario,
20/10/2026). No las usa el panel ni la compilación normal.

| Fichero | Para qué sirve | Cómo se usa (desde la carpeta TCEE) |
|---|---|---|
| `medir_paginas_texto.py` | Mide las páginas de **texto** de cada bloque del cuerpo, sin figuras ni notas al pie, para los temas con un tope de páginas de texto. | `python3 main/herramientas/medir_paginas_texto.py temario/Ejercicio-3/Parte-B/3.B.3` |
| `pdf_lineas_por_pagina.swift` | Dice, para cada página de un PDF, su número impreso y cuántas líneas tiene (para saber cuánto ocupa la última página de un bloque). En el Mac no hay `pdftotext`. | `swift main/herramientas/pdf_lineas_por_pagina.swift ruta/al.pdf` |
| `pdf_paginas_a_png.swift` | Dibuja páginas de un PDF como imágenes PNG, para revisar cómo quedan figuras y páginas. En el Mac no hay `pdftoppm`. | `swift main/herramientas/pdf_paginas_a_png.swift ruta/al.pdf carpeta_salida 1.3 8 9 10` (escala y números de página del PDF) |
| `pdf_hoja_paginas.swift` | Dibuja muchas páginas de un PDF en una sola imagen, en rejilla y con su número debajo, para ver de un vistazo los huecos al pie de página. | `swift main/herramientas/pdf_hoja_paginas.swift ruta/al.pdf hoja.png 7 38 58` (columnas, primera y última página del PDF; escala opcional, 0,35 por defecto) |
| `pdf_huecos_pie.swift` | Avisa de las páginas con un hueco en blanco al pie (normalmente, una figura o un cuadro que no cabía y pasó entero a la siguiente), con su tamaño en centímetros. | `swift main/herramientas/pdf_huecos_pie.swift ruta/al.pdf 38 78 3` (primera y última página del PDF; umbral en cm, 3 por defecto) |
| `pdf_texto.swift` | Extrae el texto completo de un PDF (por ejemplo, un artículo descargado) para poder buscar en él. | `swift main/herramientas/pdf_texto.swift ruta/al.pdf > salida.txt` |
| `pdf_ocr.swift` | Lee un PDF **escaneado**, sin capa de texto, pasándole OCR con Vision, el motor del propio Mac. Es para los artículos antiguos en los que `pdf_texto.swift` devuelve páginas vacías. Tarda unos segundos por página: con muchas, lanzarlo en segundo plano. | `swift main/herramientas/pdf_ocr.swift ruta/al.pdf > salida.txt` (opcional, primera y última página: `… ruta/al.pdf 1 20`) |
| `crossref.py` | Comprueba referencias bibliográficas en Crossref: devuelve DOI, revista, volumen, número, páginas y año de los dos primeros resultados de cada consulta. Así no se inventa ningún DOI (`GUIA_TEMAS.md` §5). | `python3 -I main/herramientas/crossref.py "Solow 1956 A contribution to the theory of economic growth" "otra consulta"` |
| `xlsx_simple.py` | Escribe libros `.xlsx` sin dependencias (en el Mac no hay openpyxl y Homebrew no deja instalarlo con pip), para los libros de datos de los temas: la primera fila de cada hoja es la cabecera (negrita, fija y con filtro). | Desde un script: `sys.path.insert(0, "/Users/marceloortega/TCEE/main/herramientas")`, `from xlsx_simple import escribir_xlsx` y `escribir_xlsx(ruta, [(hoja, filas), …])`; lo usa `Code/libro_datos.py` del 3.B.23 |
