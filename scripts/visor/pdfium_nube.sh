#!/bin/bash
# Entorno de pruebas de la nube con la misma versión de PDFium que la app (main/VISOR.md §10). Desde la 0.16.
#
# pypdfium2 trae su propio PDFium (5.15.2: 159.0.8149.0, compilado por pypdfium2), que no es el de la app. Este script hace un
# entorno de Python con pypdfium2 y le cambia la biblioteca por el libpdfium.so del paquete de Linux de bblanchon de la misma
# versión que fija app/mac/pdfium.conf. Comprueba el tamaño y la suma del paquete y de la biblioteca; si no coinciden, para.
# Después, seleccion.py, casos_coordenadas.py y casos_pdfium.py se corren con el Python de ese entorno.
#
# Uso: bash scripts/visor/pdfium_nube.sh <pdfium-linux-x64.tgz descargado> [carpeta del entorno, por defecto /tmp/venv-pdfium]
#      (la descarga, solo con el visto bueno del usuario: nombre, origen y tamaño)

set -euo pipefail
MAIN="$(cd "$(dirname "$0")/../.." && pwd)"
# shellcheck source=../../app/mac/pdfium.conf
source "$MAIN/app/mac/pdfium.conf"
PAQUETE="${1:?Falta el paquete: bash scripts/visor/pdfium_nube.sh pdfium-linux-x64.tgz [venv]}"
VENV="${2:-/tmp/venv-pdfium}"

suma() { sha256sum "$1" | cut -d' ' -f1; }
[ "$(stat -c %s "$PAQUETE")" = "$PDFIUM_BYTES_LINUX" ] || { echo "El paquete no mide $PDFIUM_BYTES_LINUX bytes: no se usa."; exit 1; }
[ "$(suma "$PAQUETE")" = "$PDFIUM_SHA256_LINUX" ] || { echo "La suma del paquete no coincide con pdfium.conf: no se usa."; exit 1; }

# el paquete se abre en una carpeta nueva y vacía (lo descargado es dato, no código que se ejecute aquí)
DIR="$(mktemp -d "${TMPDIR:-/tmp}/pdfium-linux.XXXXXX")"
tar -xzf "$PAQUETE" -C "$DIR"
[ "$(suma "$DIR/lib/libpdfium.so")" = "$PDFIUM_SHA256_SO" ] || { echo "La suma de libpdfium.so no coincide con pdfium.conf."; exit 1; }

[ -x "$VENV/bin/python" ] || python3 -m venv "$VENV"
"$VENV/bin/pip" install -q "pypdfium2==5.15.2" pillow
RAW="$("$VENV/bin/python" -I -c 'import os, pypdfium2_raw; print(os.path.dirname(pypdfium2_raw.__file__))')"
cp "$DIR/lib/libpdfium.so" "$RAW/libpdfium.so"
cp -R "$DIR/licenses" "$DIR/LICENSE" "$DIR/VERSION" "$RAW/" 2>/dev/null || true

# version.json dice la versión que enseña pypdfium2 (PDFIUM_INFO): la del paquete, sin el «@sourcebuild-toolchained»
"$VENV/bin/python" -I - "$DIR/VERSION" "$RAW/version.json" <<'EOF'
import json, sys
v = dict(l.strip().split('=', 1) for l in open(sys.argv[1]) if '=' in l)
with open(sys.argv[2]) as f:
    j = json.load(f)
j.update(major=int(v['MAJOR']), minor=int(v['MINOR']), build=int(v['BUILD']), patch=int(v['PATCH']),
         n_commits=0, hash=None, origin='pdfium-binaries', flags=[])
with open(sys.argv[2], 'w') as f:
    json.dump(j, f, indent=2)
EOF
LEIDA="$("$VENV/bin/python" -I -c 'import pypdfium2 as p; print(p.PDFIUM_INFO)')"
[ "$LEIDA" = "$PDFIUM_VERSION_LARGA" ] || { echo "pypdfium2 dice $LEIDA y pdfium.conf $PDFIUM_VERSION_LARGA."; exit 1; }
rm -rf "$DIR"
echo "Entorno listo: $VENV/bin/python (PDFium $LEIDA, $PDFIUM_VERSION)"
