#!/bin/bash
# MuPDF en C para guardar las marcas de la Mesa (desde la 0.57, F6; main/VISOR.md §10b). Lo llama instalar_app.sh después de
# instalar_mesa.sh; se puede repetir. Nunca hace fallar la instalación de la app: si algo no va, lo dice y la Mesa sigue
# guardando con Python (scripts/mesa_guardar.py), como hasta la 0.56.
#
# 1. La biblioteca de MuPDF que trae PyMuPDF en ~/.tcee/mesa (la misma con la que guarda mesa_guardar.py; versión y suma en
#    app/mac/mupdf.conf) se copia con sus cabeceras a ~/.tcee/mupdf/<versión>/ (solo la primera vez; no se descarga nada).
# 2. Con ella se fabrica la herramienta tcee-guardar (app/mac/MuPDF), que hace lo mismo que mesa_guardar.py.
# 3. Se prueba: los mismos encargos por los dos caminos tienen que dar el mismo PDF (scripts/visor/guardar_dos_caminos.py, con el
#    dibujo y las marcas de PDFium por el programa de las pruebas del visor) y la prueba de siempre de guardar
#    (scripts/prueba_mesa_guardar.py) tiene que acertar por el camino en C.
# 4. Solo entonces se deja la herramienta en ~/.tcee/mupdf/tcee-guardar con su aprobación (~/.tcee/mupdf/aprobado, que lleva
#    su suma: la app la comprueba antes de usarla, GuardarMarcas.enC). Mientras, y si algo falla, no hay aprobación.
# Uso: bash main/scripts/instalar_mupdf.sh [programa de las pruebas del visor, fabricado con PDFium]

MAIN="$(cd "$(dirname "$0")/.." && pwd)"
FUENTE="$MAIN/app/mac"
VISOR="${1:-}"
DIR="$HOME/.tcee/mupdf"
APROBADO="$DIR/aprobado"
PY="$HOME/.tcee/mesa/bin/python"

suma() { shasum -a 256 "$1" 2>/dev/null | cut -d' ' -f1; }
no() {
  echo "MuPDF en C: no ($1). La Mesa sigue guardando las marcas con Python (mesa_guardar.py), como hasta ahora."
  exit 0
}

echo ""
mkdir -p "$DIR" || no "no se puede crear ${DIR/#$HOME/~}"
rm -f "$APROBADO"                         # hasta que la prueba de abajo salga igual, la app guarda con Python
[ -f "$FUENTE/mupdf.conf" ] || no "falta app/mac/mupdf.conf"
# shellcheck source=../app/mac/mupdf.conf
. "$FUENTE/mupdf.conf"
[ "$(uname -m)" = "arm64" ] || no "este Mac no tiene chip de Apple ($(uname -m)) y la biblioteca es para arm64"
[ -x "$PY" ] || no "falta el Python de la Mesa (~/.tcee/mesa), que trae MuPDF"
PAQ="$("$PY" -I -c 'import os, pymupdf; print(os.path.dirname(pymupdf.__file__))' 2>/dev/null)"
VER="$("$PY" -I -c 'import pymupdf; print(pymupdf.VersionBind)' 2>/dev/null)"
[ -n "$PAQ" ] && [ -d "$PAQ" ] || no "no se encuentra PyMuPDF en ~/.tcee/mesa"
[ "$VER" = "$MUPDF_PYMUPDF" ] || no "en ~/.tcee/mesa está PyMuPDF $VER y no $MUPDF_PYMUPDF, el de app/mac/mupdf.conf"

# 1) La copia de MuPDF
V="$DIR/$MUPDF_VERSION"
if [ "$(suma "$V/lib/libmupdf.dylib")" != "$MUPDF_SHA256_DYLIB" ] || [ ! -f "$V/include/mupdf/fitz/version.h" ]; then
  [ "$(suma "$PAQ/$MUPDF_DYLIB")" = "$MUPDF_SHA256_DYLIB" ] || no "la biblioteca de PyMuPDF no coincide con su suma de app/mac/mupdf.conf"
  grep -q "FZ_VERSION \"$MUPDF_VERSION\"" "$PAQ/mupdf-devel/include/mupdf/fitz/version.h" 2>/dev/null \
    || no "las cabeceras de PyMuPDF no son las de MuPDF $MUPDF_VERSION"
  echo "Copiando MuPDF $MUPDF_VERSION (de PyMuPDF $MUPDF_PYMUPDF) a ${V/#$HOME/~} (solo la primera vez)…"
  rm -rf "$V"
  mkdir -p "$V/lib" "$V/include" || no "no se puede crear ${V/#$HOME/~}"
  cp "$PAQ/$MUPDF_DYLIB" "$V/lib/libmupdf.dylib" && cp -R "$PAQ/mupdf-devel/include/." "$V/include/" \
    || no "no se pudo copiar MuPDF a ${V/#$HOME/~}"
  [ "$(suma "$V/lib/libmupdf.dylib")" = "$MUPDF_SHA256_DYLIB" ] || no "la copia de la biblioteca no coincide con su suma"
  xattr -cr "$V" 2>/dev/null
fi

# 2) La herramienta, en una carpeta temporal
OBRA="$(mktemp -d "${TMPDIR:-/tmp}/tcee-mupdf.XXXXXX")" || no "no se pudo crear una carpeta temporal"
trap 'rm -rf "$OBRA"' EXIT
HERR="$OBRA/tcee-guardar"
CLANG="$(xcrun --find clang 2>/dev/null)"; [ -n "$CLANG" ] || CLANG="clang"
SDKP="$(xcrun --show-sdk-path 2>/dev/null)"
echo "Fabricando la herramienta de guardar las marcas con MuPDF en C…"
"$CLANG" -O2 -std=c11 -Wall ${SDKP:+-isysroot "$SDKP"} -mmacosx-version-min=13.0 -I "$V/include" \
  "$FUENTE/MuPDF/guardar.c" "$FUENTE/MuPDF/principal.c" "$V/lib/libmupdf.dylib" -Wl,-rpath,"$V/lib" -o "$HERR" \
  > "$OBRA/errores.txt" 2>&1
R=$?
cat "$OBRA/errores.txt"
[ $R -eq 0 ] || no "la herramienta no compila (el error está justo encima)"
# la herramienta carga su copia de MuPDF por la ruta entera, la diga como la diga la biblioteca de PyMuPDF
ID="$(otool -D "$V/lib/libmupdf.dylib" 2>/dev/null | sed -n 2p)"
if [ -n "$ID" ] && [ "$ID" != "$V/lib/libmupdf.dylib" ]; then
  install_name_tool -change "$ID" "$V/lib/libmupdf.dylib" "$HERR" 2>/dev/null || no "no se pudo enlazar la herramienta con su MuPDF"
fi
codesign --force --sign - "$HERR" >/dev/null 2>&1 || no "no se pudo firmar la herramienta"
DICE="$("$HERR" --version 2>&1)"
[ "$DICE" = "tcee-guardar con MuPDF $MUPDF_VERSION" ] || no "la herramienta no arranca bien: $DICE"

# 3) La prueba de los dos caminos (con PDFium) y la de siempre, por el camino en C
echo "Probando que guarda igual que Python (los dos caminos tienen que dar el mismo PDF)…"
[ -n "$VISOR" ] && [ -x "$VISOR" ] || no "sin el programa de las pruebas del visor no se puede comparar con PDFium"
"$PY" -I "$MAIN/scripts/visor/guardar_dos_caminos.py" --c "$HERR" --visor "$VISOR" --carpeta "$OBRA/dos-caminos" \
  > "$OBRA/dos-caminos.txt" 2>&1
R=$?
grep -E "✗|Guardar por" "$OBRA/dos-caminos.txt" | tail -20
[ $R -eq 0 ] || no "los dos caminos no dan el mismo PDF (justo encima)"
"$PY" -I "$MAIN/scripts/prueba_mesa_guardar.py" "$OBRA/prueba" --c "$HERR" > "$OBRA/prueba.txt" 2>&1
R=$?
grep -E "✗" "$OBRA/prueba.txt" | head -20
[ $R -eq 0 ] || no "la prueba de guardar falla por el camino en C (justo encima)"
echo "La prueba de guardar, por el camino en C: $(tail -1 "$OBRA/prueba.txt")"

# 4) La herramienta y su aprobación, en su sitio
cp "$HERR" "$DIR/tcee-guardar.nueva" && mv -f "$DIR/tcee-guardar.nueva" "$DIR/tcee-guardar" \
  || no "no se pudo dejar la herramienta en ${DIR/#$HOME/~}"
printf 'herramienta=%s\nmupdf=%s\npymupdf=%s\nfecha=%s\n' "$(suma "$DIR/tcee-guardar")" "$MUPDF_VERSION" "$MUPDF_PYMUPDF" \
  "$(date '+%d/%m/%Y %H:%M')" > "$APROBADO.nuevo" && mv -f "$APROBADO.nuevo" "$APROBADO" || no "no se pudo dejar la aprobación"
echo "MuPDF en C: sí (MuPDF $MUPDF_VERSION, de PyMuPDF $MUPDF_PYMUPDF; ${DIR/#$HOME/~}/tcee-guardar). La Mesa guarda las marcas"
echo "con él; lo que no sabe hacer igual (las marcas de otros programas), con Python."
