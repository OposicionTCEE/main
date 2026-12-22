#!/bin/bash
# La herramienta en C que guarda las marcas de la Mesa (app/mac/MuPDF; main/VISOR.md §10b), en la nube, con la misma versión de
# MuPDF que en el Mac (desde la 0.57). Hace un entorno de Python con PyMuPDF de app/mac/mupdf.conf (pip, de PyPI), comprueba el
# tamaño y la suma de su biblioteca de Linux y fabrica con ella y con sus cabeceras tcee-guardar. Después, las pruebas:
#   ENTORNO/bin/python scripts/visor/guardar_dos_caminos.py --c SALIDA --pdfium /tmp/venv-pdfium/bin/python [--corpus /tmp/corpus]
#   ENTORNO/bin/python scripts/prueba_mesa_guardar.py --c SALIDA
#   ENTORNO/bin/python scripts/visor/ida_vuelta_guardar.py --pdfium /tmp/venv-pdfium/bin/python --c SALIDA
# (el Python de PDFium, de scripts/visor/pdfium_nube.sh).
# Uso: bash scripts/visor/mupdf_nube.sh [entorno, por defecto /tmp/venv-pymupdf1265] [salida, por defecto /tmp/tcee-mupdf/tcee-guardar]

set -euo pipefail
MAIN="$(cd "$(dirname "$0")/../.." && pwd)"
# shellcheck source=../../app/mac/mupdf.conf
source "$MAIN/app/mac/mupdf.conf"
VENV="${1:-/tmp/venv-pymupdf1265}"
SALIDA="${2:-/tmp/tcee-mupdf/tcee-guardar}"
[ -x "$VENV/bin/python" ] || python3 -m venv "$VENV"
"$VENV/bin/python" -I -c "import pymupdf, sys; sys.exit(pymupdf.VersionBind != '$MUPDF_PYMUPDF')" 2>/dev/null \
  || "$VENV/bin/pip" install -q "pymupdf==$MUPDF_PYMUPDF" pillow
PAQ="$("$VENV/bin/python" -I -c 'import os, pymupdf; print(os.path.dirname(pymupdf.__file__))')"
LIB="$PAQ/$MUPDF_SO_LINUX"
[ "$(stat -c %s "$LIB")" = "$MUPDF_BYTES_SO_LINUX" ] || { echo "La biblioteca no mide $MUPDF_BYTES_SO_LINUX bytes: no se usa."; exit 1; }
[ "$(sha256sum "$LIB" | cut -d' ' -f1)" = "$MUPDF_SHA256_SO_LINUX" ] || { echo "La suma de la biblioteca no coincide con mupdf.conf."; exit 1; }
grep -q "FZ_VERSION \"$MUPDF_VERSION\"" "$PAQ/mupdf-devel/include/mupdf/fitz/version.h" || { echo "Las cabeceras no son de MuPDF $MUPDF_VERSION."; exit 1; }
mkdir -p "$(dirname "$SALIDA")"
gcc -std=c11 -D_DEFAULT_SOURCE -O2 -Wall -Wextra -Wno-unused-parameter -Wno-clobbered -I "$PAQ/mupdf-devel/include" \
  "$MAIN/app/mac/MuPDF/guardar.c" "$MAIN/app/mac/MuPDF/principal.c" -L "$PAQ" -l:"$MUPDF_SO_LINUX" -Wl,-rpath,"$PAQ" -lm \
  -o "$SALIDA"
"$SALIDA" --version
