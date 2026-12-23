#!/bin/bash
# MuPDF para la app del iPad: lo que guarda las marcas en el PDF (desde la 0.60, F6; main/VISOR.md §10b y §13). Lo llama
# scripts/instalar_ipad.sh; se puede repetir. Nunca hace fallar la tarea del iPad: si algo no va, lo dice y la app del iPad se
# fabrica sin guardar las marcas (las hace igual, pero no las escribe en el PDF).
#
# 1. Las fuentes de MuPDF (app/ipad/mupdf.conf: versión, dirección, tamaño y suma), en ~/.tcee/mupdf-ios/<versión>/: se
#    descargan una vez de mupdf.com (visto bueno del usuario del 23/12/2026) y se comprueban; se descomprimen una vez.
# 2. Se fabrican en bibliotecas estáticas (libmupdf.a y libmupdf-third.a; solo la biblioteca: sin visores, libcrypto, OCR ni
#    códigos de barras), dos veces: para este Mac, para probarlas, y para el simulador del iPad (arm64). Solo la primera vez o
#    si cambian las opciones o Xcode (fabricado.txt).
# 3. Con las del Mac se fabrica tcee-guardar (app/mac/MuPDF), como scripts/instalar_mupdf.sh con la de PyMuPDF, y se prueba
#    igual que allí, menos el dibujo con PDFium (lo comprueban las pruebas de la app del Mac): los dos caminos tienen que dar
#    el mismo PDF que Python (scripts/visor/guardar_dos_caminos.py) y la prueba de guardar tiene que acertar
#    (scripts/prueba_mesa_guardar.py). Solo entonces se aprueba la del simulador (aprobado, con sus sumas).
# 4. guardar.c, para el simulador, en un objeto (simulador/guardar.o), que la tarea enlaza con la app con las dos bibliotecas.
# Uso: bash main/scripts/instalar_mupdf_ios.sh [iPadOS mínimo, el de la app: 17.0]
# La última línea dice «MuPDF del iPad: sí (…)» o «MuPDF del iPad: no (motivo)». En las pruebas (app/pruebas/mupdf_ios.sh),
# TCEE_MUPDF_IOS_CONF, TCEE_MUPDF_IOS_DIR y TCEE_PY_MESA cambian de dónde lee y dónde escribe.

MAIN="$(cd "$(dirname "$0")/.." && pwd)"
CONF="${TCEE_MUPDF_IOS_CONF:-$MAIN/app/ipad/mupdf.conf}"
BASE="${TCEE_MUPDF_IOS_DIR:-$HOME/.tcee/mupdf-ios}"
PY="${TCEE_PY_MESA:-$HOME/.tcee/mesa/bin/python}"
C="$MAIN/app/mac/MuPDF"
MINIMO="${1:-17.0}"

suma() { shasum -a 256 "$1" 2>/dev/null | cut -d' ' -f1; }
bytes() { wc -c < "$1" 2>/dev/null | tr -d ' '; }
casa() { printf '%s' "${1/#$HOME/~}"; }
no() {
  echo "MuPDF del iPad: no ($1). La app del iPad se fabrica sin guardar las marcas en el PDF."
  exit 0
}

echo ""
[ -f "$CONF" ] || no "falta app/ipad/mupdf.conf"
# shellcheck source=../app/ipad/mupdf.conf
. "$CONF"
[ -n "${MUPDF_VERSION:-}" ] && [ -n "${MUPDF_FUENTE_URL:-}" ] && [ -n "${MUPDF_FUENTE_SHA256:-}" ] \
  || no "app/ipad/mupdf.conf no dice versión, dirección o suma"
VERSION_MAC="$(. "$MAIN/app/mac/mupdf.conf" 2>/dev/null; printf '%s' "${MUPDF_VERSION:-}")"
if [ -n "$VERSION_MAC" ] && [ "$VERSION_MAC" != "$MUPDF_VERSION" ]; then
  echo "Aviso: el MuPDF del iPad ($MUPDF_VERSION) no es el del Mac ($VERSION_MAC). Funciona, pero díselo a Claude."
fi
[ "$(uname -m)" = "arm64" ] || no "este Mac no tiene chip de Apple ($(uname -m)) y la app es para el simulador arm64"
[ -x "$PY" ] || no "falta el Python de la Mesa (~/.tcee/mesa), con el que se prueba: instala antes la app del Mac"
command -v make >/dev/null 2>&1 || no "falta make, que traen las herramientas de Xcode"
SDK_SIM="$(xcrun --sdk iphonesimulator --show-sdk-path 2>/dev/null)"
CC_SIM="$(xcrun --sdk iphonesimulator --find clang 2>/dev/null)"
CXX_SIM="$(xcrun --sdk iphonesimulator --find clang++ 2>/dev/null)"
AR_SIM="$(xcrun --sdk iphonesimulator --find ar 2>/dev/null)"
RANLIB_SIM="$(xcrun --sdk iphonesimulator --find ranlib 2>/dev/null)"
[ -n "$SDK_SIM" ] && [ -n "$CC_SIM" ] && [ -n "$CXX_SIM" ] && [ -n "$AR_SIM" ] && [ -n "$RANLIB_SIM" ] \
  || no "faltan las herramientas de Xcode para el simulador del iPad"
CC_MAC="$(xcrun --find clang 2>/dev/null)"; [ -n "$CC_MAC" ] || CC_MAC="clang"
CXX_MAC="$(xcrun --find clang++ 2>/dev/null)"; [ -n "$CXX_MAC" ] || CXX_MAC="clang++"
SDK_MAC="$(xcrun --show-sdk-path 2>/dev/null)"

V="$BASE/$MUPDF_VERSION"
TAR="$V/$MUPDF_FUENTE_FICHERO"
SRC="$V/fuente"
SIMU="$V/simulador"
mkdir -p "$V" || no "no se puede crear $(casa "$V")"

# 1) Las fuentes: una vez, comprobadas
if [ ! -f "$SRC/Makefile" ]; then
  if [ "$(suma "$TAR")" != "$MUPDF_FUENTE_SHA256" ]; then
    rm -f "$TAR" "$TAR.parcial"
    echo "Descargando las fuentes de MuPDF $MUPDF_VERSION ($MUPDF_FUENTE_FICHERO, $MUPDF_FUENTE_BYTES bytes) de mupdf.com"
    echo "(solo la primera vez)…"
    if curl -fsSL --max-time 900 --retry 2 -o "$TAR.parcial" "$MUPDF_FUENTE_URL"; then
      mv -f "$TAR.parcial" "$TAR"
    else
      rm -f "$TAR.parcial"
      no "no se pudo descargar de mupdf.com (¿sin conexión?)"
    fi
    TAM="$(bytes "$TAR")"
    if [ "$TAM" != "$MUPDF_FUENTE_BYTES" ]; then
      rm -f "$TAR"
      no "lo descargado tiene $TAM bytes, y app/ipad/mupdf.conf dice $MUPDF_FUENTE_BYTES"
    fi
    if [ "$(suma "$TAR")" != "$MUPDF_FUENTE_SHA256" ]; then
      rm -f "$TAR"
      no "lo descargado no coincide con su suma de app/ipad/mupdf.conf: no se usa"
    fi
    echo "Descargado y comprobado (sha256 $MUPDF_FUENTE_SHA256)."
  fi
  echo "Descomprimiendo las fuentes en $(casa "$SRC")…"
  rm -rf "$SRC" "$V/descomprimiendo"
  mkdir -p "$V/descomprimiendo" || no "no se puede crear $(casa "$V/descomprimiendo")"
  tar -xzf "$TAR" -C "$V/descomprimiendo" 2> "$V/tar.txt" || { cat "$V/tar.txt"; no "no se pudieron descomprimir"; }
  DENTRO=""
  for d in "$V/descomprimiendo"/mupdf-*; do [ -f "$d/Makefile" ] && DENTRO="$d" && break; done
  [ -n "$DENTRO" ] || no "el paquete no trae las fuentes de MuPDF (su Makefile)"
  mv "$DENTRO" "$SRC" || no "no se pudieron poner las fuentes en $(casa "$SRC")"
  rm -rf "$V/descomprimiendo" "$V/tar.txt"
fi
grep -q "FZ_VERSION \"$MUPDF_VERSION\"" "$SRC/include/mupdf/fitz/version.h" 2>/dev/null \
  || no "las fuentes de $(casa "$SRC") no son las de MuPDF $MUPDF_VERSION"

# 2) Fabricarlas: para este Mac (para probarlas) y para el simulador, solo si cambia algo
OBJ_SIM="-target arm64-apple-ios$MINIMO-simulator -isysroot $SDK_SIM"
OBJ_MAC="-arch arm64 -mmacosx-version-min=13.0${SDK_MAC:+ -isysroot $SDK_MAC}"
FIRMA="$MUPDF_VERSION | $MUPDF_OPCIONES | $OBJ_SIM | $OBJ_MAC | $(xcrun --sdk iphonesimulator --show-sdk-version 2>/dev/null) | $("$CC_SIM" --version 2>/dev/null | head -1)"
HILOS="$(sysctl -n hw.ncpu 2>/dev/null)"; [ -n "$HILOS" ] || HILOS=4
listas() { [ -f "$SRC/build/$1/libmupdf.a" ] && [ -f "$SRC/build/$1/libmupdf-third.a" ]; }
fabricar() {   # fabricar NOMBRE VARIABLES…: las dos bibliotecas en build/NOMBRE, sin los objetos sueltos (cientos de MB)
  local nombre="$1"; shift
  rm -rf "$SRC/build/$nombre"
  # shellcheck disable=SC2086
  ( cd "$SRC" && make -j"$HILOS" OUT="build/$nombre" $MUPDF_OPCIONES "$@" libs ) > "$V/fabricar-$nombre.txt" 2>&1 || return 1
  find "$SRC/build/$nombre" \( -name '*.o' -o -name '*.d' \) -type f -exec rm -f {} + 2>/dev/null
  return 0
}
if [ "$(cat "$V/fabricado.txt" 2>/dev/null)" != "$FIRMA" ] || ! listas mac-arm64 || ! listas sim-arm64; then
  rm -f "$V/fabricado.txt" "$V/aprobado"
  # los ficheros que MuPDF genera (tipos de letra, tablas…), con las herramientas de este Mac, antes de fabricar para otro
  ( cd "$SRC" && make generate ) > "$V/generar.txt" 2>&1 || { tail -20 "$V/generar.txt"; no "no se pudieron generar sus ficheros (justo encima)"; }
  echo "Fabricando MuPDF para este Mac, para probarlo (unos minutos, solo la primera vez)…"
  fabricar mac-arm64 CC="$CC_MAC" CXX="$CXX_MAC" XCFLAGS="$OBJ_MAC" XLDFLAGS="$OBJ_MAC" \
    || { tail -25 "$V/fabricar-mac-arm64.txt"; no "MuPDF no compila para el Mac (justo encima)"; }
  listas mac-arm64 || no "tras fabricarlo para el Mac, faltan sus bibliotecas"
  echo "Fabricando MuPDF para el simulador del iPad…"
  fabricar sim-arm64 CC="$CC_SIM" CXX="$CXX_SIM" AR="$AR_SIM" RANLIB="$RANLIB_SIM" XCFLAGS="$OBJ_SIM" XLDFLAGS="$OBJ_SIM" \
    || { tail -25 "$V/fabricar-sim-arm64.txt"; no "MuPDF no compila para el simulador (justo encima)"; }
  listas sim-arm64 || no "tras fabricarlo para el simulador, faltan sus bibliotecas"
  printf '%s' "$FIRMA" > "$V/fabricado.txt"
fi

# 3) Probarlo en el Mac: tcee-guardar con esas bibliotecas tiene que guardar como Python, por los dos caminos
OBRA="$(mktemp -d "${TMPDIR:-/tmp}/tcee-mupdf-ios.XXXXXX")" || no "no se pudo crear una carpeta temporal"
trap 'rm -rf "$OBRA"' EXIT
LIB_MAC="$SRC/build/mac-arm64"
LIB_SIM="$SRC/build/sim-arm64"
APROBADA="$(printf 'mupdf=%s\nfirma=%s\nlibmupdf=%s\nlibmupdf-third=%s\nguardar.c=%s\n' "$MUPDF_VERSION" "$(suma "$V/fabricado.txt")" \
  "$(suma "$LIB_SIM/libmupdf.a")" "$(suma "$LIB_SIM/libmupdf-third.a")" "$(suma "$C/guardar.c")")"
if [ "$(sed '/^fecha=/d' "$V/aprobado" 2>/dev/null)" != "$APROBADA" ]; then
  rm -f "$V/aprobado"
  HERR="$OBRA/tcee-guardar"
  echo "Probando MuPDF fabricado desde sus fuentes: tiene que guardar como Python…"
  # shellcheck disable=SC2086
  "$CC_MAC" -O2 -std=c11 -Wall $OBJ_MAC -I "$SRC/include" "$C/guardar.c" "$C/principal.c" \
    "$LIB_MAC/libmupdf.a" "$LIB_MAC/libmupdf-third.a" -lc++ -lm -o "$HERR" > "$OBRA/errores.txt" 2>&1
  R=$?
  cat "$OBRA/errores.txt"
  [ $R -eq 0 ] || no "la herramienta de prueba no compila (el error está justo encima)"
  DICE="$("$HERR" --version 2>&1)"
  [ "$DICE" = "tcee-guardar con MuPDF $MUPDF_VERSION" ] || no "la herramienta de prueba no arranca bien: $DICE"
  "$PY" -I "$MAIN/scripts/visor/guardar_dos_caminos.py" --c "$HERR" --sin-dibujo --carpeta "$OBRA/dos-caminos" > "$OBRA/dos-caminos.txt" 2>&1
  R=$?
  grep -E "✗|Guardar por" "$OBRA/dos-caminos.txt" | tail -20
  [ $R -eq 0 ] || no "fabricado desde sus fuentes, no guarda como Python (justo encima)"
  "$PY" -I "$MAIN/scripts/prueba_mesa_guardar.py" "$OBRA/prueba" --c "$HERR" > "$OBRA/prueba.txt" 2>&1
  R=$?
  grep -E "✗" "$OBRA/prueba.txt" | head -20
  [ $R -eq 0 ] || no "fabricado desde sus fuentes, la prueba de guardar falla (justo encima)"
  echo "La prueba de guardar, con MuPDF desde sus fuentes: $(tail -1 "$OBRA/prueba.txt")"
  printf '%s\nfecha=%s\n' "$APROBADA" "$(date '+%d/%m/%Y %H:%M')" > "$V/aprobado.nuevo" && mv -f "$V/aprobado.nuevo" "$V/aprobado" \
    || no "no se pudo dejar la aprobación"
fi

# 4) Para la app: guardar.c compilado para el simulador y las dos bibliotecas, juntos
mkdir -p "$SIMU" || no "no se puede crear $(casa "$SIMU")"
# shellcheck disable=SC2086
"$CC_SIM" -c -O2 -std=c11 -Wall $OBJ_SIM -I "$SRC/include" "$C/guardar.c" -o "$OBRA/guardar.o" > "$OBRA/errores-sim.txt" 2>&1
R=$?
cat "$OBRA/errores-sim.txt"
[ $R -eq 0 ] || no "guardar.c no compila para el simulador (justo encima)"
cp "$OBRA/guardar.o" "$SIMU/guardar.o" && cp "$LIB_SIM/libmupdf.a" "$SIMU/libmupdf.a" && cp "$LIB_SIM/libmupdf-third.a" "$SIMU/libmupdf-third.a" \
  && cp "$SRC/COPYING" "$SIMU/COPYING" 2>/dev/null; [ -f "$SIMU/libmupdf-third.a" ] || no "no se pudieron dejar las bibliotecas en $(casa "$SIMU")"
echo "MuPDF del iPad: sí (MuPDF $MUPDF_VERSION desde sus fuentes, para el simulador; $(casa "$SIMU"))"
